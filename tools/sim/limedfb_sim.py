#!/usr/bin/env python3
"""LimeDFB testbench runner.

Discovers every ``<module>/sim/tests.toml`` in the repository, compiles the
module with GHDL, runs each listed test and writes a report.

Source files come from the module's ``file_list.tcl`` (the same file Vivado
uses), read with tclsh: SYNTH_SRC, SIM_SRC, DEP_FILES, and SYNTH_SRC and
DEP_FILES of every DEP_MODULES entry (recursively). tests.toml only lists the
test runs.

Examples (from the repository root):
    ./run_tests.sh                       # every module
    ./run_tests.sh cdc rx_path_top       # selected modules (name or path)
    ./run_tests.sh -t 'width_*'          # tests matching a glob
    ./run_tests.sh -t 'counter64/*'      # every test of one group
    ./run_tests.sh --list                # list tests, run nothing
    templates/my_module/sim/run.sh --wave

Reports are written to build/sim/:
    results.xml   JUnit XML (for CI dashboards)
    summary.md    Markdown report: module > group > test, one level per tab
    <module>/     compile log, <group>/<test>.log, optional waveforms

Tests are grouped by testbench: the group is the test's ``group`` key in
tests.toml, or its ``top`` entity without the ``_tb`` suffix. A group may
contain "/" for deeper levels.

A test passes only if the simulator exits with status 0, the testbench
printed "LIMEDFB_TB: PASSED" (limedfb_tb_pkg.tb_finish) and no error or
failure severity message was reported.

Needs ghdl, tclsh and Python 3.11+ (standard library only).
"""

from __future__ import annotations

import argparse
import fnmatch
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

try:
    import tomllib
except ModuleNotFoundError:  # Python < 3.11
    try:
        import tomli as tomllib  # type: ignore[no-redef]
    except ModuleNotFoundError:
        sys.exit("limedfb_sim: needs Python 3.11+ (or 'pip install tomli')")

TOOLS_DIR = Path(__file__).resolve().parent
ROOT = TOOLS_DIR.parent.parent
TB_PKG = TOOLS_DIR / "vhdl" / "limedfb_tb_pkg.vhd"
READ_FILE_LIST = TOOLS_DIR / "read_file_list.tcl"
MANIFEST = Path("sim") / "tests.toml"
FILE_LIST = "file_list.tcl"
FILE_LIST_VARS = ("SYNTH_SRC", "SIM_SRC", "DEP_MODULES", "DEP_FILES", "IP")
SKIP_DIRS = {".git", "build", "venv", "_build", "node_modules", "__pycache__"}

PASS_MARKER = "LIMEDFB_TB: PASSED"
# GHDL prints e.g. "tb.vhd:12:7:@40ns:(assertion error): ..." or "(report failure)".
GHDL_ERROR_RE = re.compile(r"\((?:assertion|report) (?:error|failure)\)")

DEFAULT_TIMEOUT_S = 300          # wall-clock limit per test
DEFAULT_STOP_TIME = "10 ms"      # simulation-time limit per test

print_lock = threading.Lock()


def log(msg: str = "") -> None:
    with print_lock:
        print(msg, flush=True)


# ----------------------------------------------------------------------------
# Data model
# ----------------------------------------------------------------------------
@dataclass
class Test:
    name: str
    top: str
    generics: dict = field(default_factory=dict)
    stop_time: str = DEFAULT_STOP_TIME
    timeout_s: int = DEFAULT_TIMEOUT_S
    skip: str | None = None
    group: str = ""

    @property
    def id(self) -> str:
        return f"{self.group}/{self.name}" if self.group else self.name


@dataclass
class Module:
    path: Path       # module directory
    rel: str         # path relative to repository root, used as the id
    name: str
    std: str
    ghdl_flags: list[str]
    tests: list[Test]


@dataclass
class Result:
    module: str
    group: str
    test: str
    status: str      # PASS, FAIL, SKIP
    reason: str = ""
    seconds: float = 0.0
    log_path: Path | None = None
    output: str = ""


# ----------------------------------------------------------------------------
# Manifest handling
# ----------------------------------------------------------------------------
def discover(root: Path) -> list[Path]:
    found = []
    for dirpath, dirnames, _ in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
        if (Path(dirpath) / MANIFEST).is_file():
            found.append(Path(dirpath))
    return found


def default_group(top: str) -> str:
    """Testbench entity name without the _tb suffix."""
    return top[:-3] if top.lower().endswith("_tb") else top


def test_selected(t: Test, test_glob: str | None) -> bool:
    """-t GLOB matches the test name, group/name or the group."""
    if not test_glob:
        return True
    return any(fnmatch.fnmatch(x, test_glob) for x in (t.name, t.id, t.group))


def load_module(mod_dir: Path) -> Module:
    manifest = mod_dir / MANIFEST
    with open(manifest, "rb") as f:
        data = tomllib.load(f)
    meta = data.get("module", {})
    rel = mod_dir.relative_to(ROOT).as_posix()
    moved = [k for k in ("sources", "tb_sources", "deps") if k in meta]
    if moved:
        raise ValueError(f"{manifest}: {', '.join(moved)} moved to ../{FILE_LIST} "
                         "(SYNTH_SRC, SIM_SRC, DEP_MODULES); remove them from tests.toml")

    tests = []
    for t in data.get("test", []):
        try:
            tests.append(Test(
                name=t["name"],
                top=t["top"],
                generics=t.get("generics", {}),
                stop_time=t.get("stop_time", meta.get("stop_time", DEFAULT_STOP_TIME)),
                timeout_s=int(t.get("timeout_s", DEFAULT_TIMEOUT_S)),
                skip=t.get("skip"),
                group=str(t.get("group", default_group(t["top"]))).strip("/"),
            ))
        except KeyError as e:
            raise ValueError(f"{manifest}: [[test]] is missing {e}") from None
    names = [t.id for t in tests]
    dupes = {n for n in names if names.count(n) > 1}
    if dupes:
        raise ValueError(f"{manifest}: duplicate test names {sorted(dupes)}")

    return Module(
        path=mod_dir,
        rel=rel,
        name=meta.get("name", mod_dir.name),
        std=str(meta.get("std", "08")),
        ghdl_flags=list(meta.get("ghdl_flags", [])),
        tests=tests,
    )


def read_file_list(mod_dir: Path) -> dict[str, list[str]]:
    """Lists set by <mod_dir>/file_list.tcl, evaluated by tclsh."""
    fl = mod_dir / FILE_LIST
    if not fl.is_file():
        raise ValueError(f"{fl.relative_to(ROOT)} not found")
    try:
        p = subprocess.run(["tclsh", str(READ_FILE_LIST), str(fl)], cwd=mod_dir,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           text=True, timeout=60)
    except FileNotFoundError:
        raise ValueError("tclsh not found. Install with: sudo apt install tcl") from None
    lines = p.stdout.splitlines()
    if p.returncode != 0 or "LIMEDFB_FILE_LIST" not in lines:
        raise ValueError(f"tclsh could not read {fl.relative_to(ROOT)}:\n{p.stdout.strip()}")
    lists: dict[str, list[str]] = {v: [] for v in FILE_LIST_VARS}
    for line in lines[lines.index("LIMEDFB_FILE_LIST") + 1:]:
        var, _, entry = line.partition("\t")
        if var in lists and entry:
            lists[var].append(entry)
    return lists


def module_sources(mod_dir: Path, seen: set[Path] | None = None, with_sim: bool = True) -> list[Path]:
    """VHDL files to compile for a module, from file_list.tcl.

    The module itself contributes SYNTH_SRC, DEP_FILES and SIM_SRC.
    Each DEP_MODULES entry (a path relative to the module's parent folder,
    as in add_module.tcl) contributes its SYNTH_SRC and DEP_FILES, and those
    of its own dependencies. IP entries are Vivado scripts and are ignored.
    """
    seen = set() if seen is None else seen
    seen.add(mod_dir.resolve())
    lists = read_file_list(mod_dir)
    files: list[Path] = []
    for dep in lists["DEP_MODULES"]:
        dep_dir = (mod_dir.parent / dep).resolve()
        if dep_dir in seen:
            continue
        if not dep_dir.is_dir():
            raise ValueError(f"{mod_dir.relative_to(ROOT)}/{FILE_LIST}: "
                             f"DEP_MODULES entry '{dep}' not found ({dep_dir})")
        files += module_sources(dep_dir, seen, with_sim=False)
    names = ["DEP_FILES", "SYNTH_SRC"] + (["SIM_SRC"] if with_sim else [])
    files += [(mod_dir / f).resolve() for n in names for f in lists[n]]
    return files


def unique(paths: list[Path]) -> list[Path]:
    return list(dict.fromkeys(paths))


# ----------------------------------------------------------------------------
# GHDL backend
# ----------------------------------------------------------------------------
def ghdl_common(mod: Module, workdir: Path) -> list[str]:
    return ["--std=" + mod.std, "--workdir=" + str(workdir), *mod.ghdl_flags]


def run_cmd(cmd: list[str], cwd: Path, timeout: int) -> tuple[int, str]:
    try:
        p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, text=True, timeout=timeout)
        return p.returncode, p.stdout
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode(errors="replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        return -1, out + f"\nlimedfb_sim: wall-clock timeout after {timeout} s\n"


def generic_value(v) -> str:
    if isinstance(v, bool):
        return "true" if v else "false"
    return str(v)


def evaluate(rc: int, out: str) -> str:
    """Return '' when passed, otherwise the failure reason."""
    if rc == -1:
        return "timeout"
    for line in out.splitlines():
        m = GHDL_ERROR_RE.search(line)
        if m:
            # Keep time and message, drop the (long) source location.
            t = re.search(r"@[^:]+", line)
            return f"{t.group(0) if t else ''} {line[m.start():]}".strip()[:200]
    for line in out.splitlines():
        if "LIMEDFB_TB: FAILED" in line:
            return line[line.index("LIMEDFB_TB: FAILED"):]
    if rc != 0:
        return f"simulator exit status {rc}"
    if PASS_MARKER not in out:
        return "no PASSED marker (tb_finish not reached: hang or stop_time hit?)"
    return ""


def run_module(mod: Module, test_glob: str | None, wave: bool, build: Path) -> list[Result]:
    """Run the selected tests; results keep the order of tests.toml."""
    order = {t.id: i for i, t in enumerate(mod.tests)}
    results = _run_module(mod, test_glob, wave, build)
    return sorted(results, key=lambda r: order.get(f"{r.group}/{r.test}" if r.group else r.test, 0))


def _run_module(mod: Module, test_glob: str | None, wave: bool, build: Path) -> list[Result]:
    selected = [t for t in mod.tests if test_selected(t, test_glob)]
    results: list[Result] = []
    out_dir = build / mod.rel
    workdir = out_dir / "work"
    if out_dir.exists():
        shutil.rmtree(out_dir)
    workdir.mkdir(parents=True)

    runnable = [t for t in selected if not t.skip]
    results += [Result(mod.rel, t.group, t.name, "SKIP", t.skip) for t in selected if t.skip]
    if not runnable:
        return results

    def fail_all(reason: str, log_path: Path, output: str) -> list[Result]:
        return results + [Result(mod.rel, t.group, t.name, "FAIL", reason, 0.0, log_path, output)
                          for t in runnable]

    # Compile -----------------------------------------------------------------
    compile_log = out_dir / "compile.log"
    try:
        files = unique([TB_PKG, *module_sources(mod.path)])
    except ValueError as e:
        compile_log.write_text(str(e) + "\n")
        return fail_all(f"file list: {str(e).splitlines()[0]}", compile_log, str(e))
    missing = [f for f in files if not f.is_file()]
    if missing:
        msg = "missing source files:\n" + "\n".join(f"  {f}" for f in missing)
        compile_log.write_text(msg + "\n")
        return fail_all("missing source file " + str(missing[0].relative_to(ROOT)),
                        compile_log, msg)

    common = ghdl_common(mod, workdir)
    rc, out = run_cmd(["ghdl", "-i", *common, *map(str, files)], workdir, DEFAULT_TIMEOUT_S)
    text = out
    tops_ok: dict[str, str] = {}
    if rc == 0:
        for top in dict.fromkeys(t.top for t in runnable):
            rc_m, out_m = run_cmd(["ghdl", "-m", *common, top], workdir, DEFAULT_TIMEOUT_S)
            text += out_m
            tops_ok[top] = "" if rc_m == 0 else f"compile/elaboration of {top} failed"
    compile_log.write_text(text)
    if rc != 0:
        return fail_all("compile (ghdl -i) failed", compile_log, text)

    # Run ---------------------------------------------------------------------
    for t in runnable:
        if tops_ok[t.top]:
            results.append(Result(mod.rel, t.group, t.name, "FAIL", tops_ok[t.top], 0.0,
                                  compile_log, text))
            continue
        test_out = out_dir / t.group if t.group else out_dir
        test_out.mkdir(parents=True, exist_ok=True)
        run_opts = ["--ieee-asserts=disable-at-0"]
        run_opts.append("--stop-time=" + t.stop_time.replace(" ", ""))
        if wave:
            run_opts.append(f"--wave={test_out / (t.name + '.ghw')}")
        run_opts += [f"-g{k}={generic_value(v)}" for k, v in t.generics.items()]
        cmd = ["ghdl", "-r", *common, t.top, *run_opts]

        start = time.monotonic()
        rc, out = run_cmd(cmd, workdir, t.timeout_s)
        secs = time.monotonic() - start
        log_path = test_out / f"{t.name}.log"
        log_path.write_text("$ " + " ".join(cmd) + "\n" + out)
        reason = evaluate(rc, out)
        results.append(Result(mod.rel, t.group, t.name, "FAIL" if reason else "PASS",
                              reason, secs, log_path, out))
    return results


# ----------------------------------------------------------------------------
# Reporting
# ----------------------------------------------------------------------------
def rel(p: Path | None) -> str:
    if p is None:
        return ""
    try:
        return p.relative_to(ROOT).as_posix()
    except ValueError:
        return str(p)


def write_junit(results: list[Result], path: Path) -> None:
    suites = ET.Element("testsuites", name="LimeDFB")
    by_mod: dict[str, list[Result]] = {}
    for r in results:
        by_mod.setdefault(r.module, []).append(r)
    for mod, rs in by_mod.items():
        suite = ET.SubElement(
            suites, "testsuite", name=mod, tests=str(len(rs)),
            failures=str(sum(r.status == "FAIL" for r in rs)),
            skipped=str(sum(r.status == "SKIP" for r in rs)),
            time=f"{sum(r.seconds for r in rs):.3f}")
        for r in rs:
            classname = ".".join(x for x in (mod, r.group) if x).replace("/", ".")
            case = ET.SubElement(suite, "testcase", classname=classname,
                                 name=r.test, time=f"{r.seconds:.3f}")
            if r.status == "FAIL":
                ET.SubElement(case, "failure", message=r.reason).text = r.output[-20000:]
            elif r.status == "SKIP":
                ET.SubElement(case, "skipped", message=r.reason)
            if r.output:
                ET.SubElement(case, "system-out").text = r.output[-20000:]
    ET.indent(suites)
    ET.ElementTree(suites).write(path, encoding="utf-8", xml_declaration=True)


# Tree: module > group levels > tests. Each level is indented by one tab.
@dataclass
class Node:
    name: str
    children: dict[str, "Node"] = field(default_factory=dict)
    results: list[Result] = field(default_factory=list)

    def all_results(self) -> list[Result]:
        out = list(self.results)
        for c in self.children.values():
            out += c.all_results()
        return out


def build_tree(results: list[Result]) -> list[Node]:
    roots: dict[str, Node] = {}
    for r in results:
        node = roots.setdefault(r.module, Node(r.module))
        for part in (r.group.split("/") if r.group else []):
            node = node.children.setdefault(part, Node(part))
        node.results.append(r)
    return list(roots.values())


def counts_text(results: list[Result]) -> str:
    c = {s: sum(r.status == s for r in results) for s in ("PASS", "FAIL", "SKIP")}
    parts = [f"{c['PASS']} passed"]
    if c["FAIL"]:
        parts.append(f"{c['FAIL']} failed")
    if c["SKIP"]:
        parts.append(f"{c['SKIP']} skipped")
    return ("FAILED" if c["FAIL"] else "PASSED") + ": " + ", ".join(parts)


def render_console(node: Node, verbose: bool, depth: int = 0) -> list[str]:
    ind = "\t" * depth
    lines = [f"{ind}{node.name}  [{counts_text(node.all_results())}]"]
    for c in node.children.values():
        lines += render_console(c, verbose, depth + 1)
    for r in node.results:
        line = f"{ind}\t{r.status:4}  {r.test}"
        if r.status == "PASS":
            line += f"  ({r.seconds:.2f} s)"
        elif r.reason:
            line += f"  - {r.reason}"
        if r.status == "FAIL" and r.log_path:
            line += f"\n{ind}\t      log: {rel(r.log_path)}"
            if verbose:
                line += "\n" + r.output
        lines.append(line)
    return lines


def render_markdown(node: Node, depth: int = 0) -> list[str]:
    ind = "\t" * depth
    rs = node.all_results()
    secs = sum(r.seconds for r in rs)
    lines = [f"{ind}- **{node.name}** - {counts_text(rs)} ({secs:.1f} s)"]
    for c in node.children.values():
        lines += render_markdown(c, depth + 1)
    for r in node.results:
        line = f"{ind}\t- {r.status} `{r.test}`"
        if r.status == "PASS":
            line += f" - {r.seconds:.2f} s"
        else:
            if r.reason:
                line += f" - {r.reason}"
            if r.status == "FAIL" and r.log_path:
                line += f" - log: `{rel(r.log_path)}`"
        lines.append(line)
    return lines


def write_summary(results: list[Result], path: Path, elapsed: float) -> None:
    lines = [
        "# LimeDFB simulation report",
        "",
        f"- Date: {time.strftime('%Y-%m-%d %H:%M:%S')}",
        f"- Simulator: {ghdl_version()}",
        f"- Result: **{counts_text(results)}** ({elapsed:.1f} s)",
        "",
        "## Tests (module > testbench > test)",
        "",
    ]
    for root in build_tree(results):
        lines += render_markdown(root)
    path.write_text("\n".join(lines) + "\n")


def ghdl_version() -> str:
    try:
        out = subprocess.run(["ghdl", "--version"], stdout=subprocess.PIPE, text=True).stdout
        return out.splitlines()[0].strip()
    except (OSError, IndexError):
        return "ghdl (unknown version)"


# ----------------------------------------------------------------------------
# CLI
# ----------------------------------------------------------------------------
def select_modules(all_dirs: list[Path], wanted: list[str]) -> list[Path]:
    if not wanted:
        return all_dirs
    chosen = []
    for w in wanted:
        p = Path(w).resolve()
        if p.is_dir() and (p / MANIFEST).is_file():
            chosen.append(p)
            continue
        hits = [d for d in all_dirs
                if d.relative_to(ROOT).as_posix() == w.strip("/") or d.name == w]
        if not hits:
            sys.exit(f"limedfb_sim: no module '{w}' with {MANIFEST} found")
        chosen += hits
    return list(dict.fromkeys(chosen))


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Run LimeDFB self-checking testbenches with GHDL.",
        formatter_class=argparse.RawDescriptionHelpFormatter, epilog=__doc__)
    ap.add_argument("modules", nargs="*",
                    help="module name or path (default: all modules with sim/tests.toml)")
    ap.add_argument("-t", "--test", metavar="GLOB", help="only run tests matching GLOB")
    ap.add_argument("-l", "--list", action="store_true", help="list tests and exit")
    ap.add_argument("-j", "--jobs", type=int, default=os.cpu_count() or 1,
                    help="modules simulated in parallel (default: CPU count)")
    ap.add_argument("--wave", action="store_true", help="write GHW waveforms next to the logs")
    ap.add_argument("-v", "--verbose", action="store_true", help="print full log of failed tests")
    ap.add_argument("-o", "--out", type=Path, default=ROOT / "build" / "sim",
                    help="report directory (default: build/sim)")
    args = ap.parse_args()

    mod_dirs = select_modules(discover(ROOT), args.modules)
    try:
        modules = [load_module(d) for d in mod_dirs]
    except (ValueError, tomllib.TOMLDecodeError) as e:
        sys.exit(f"limedfb_sim: {e}")

    if args.list:
        for m in modules:
            sel = [t for t in m.tests if test_selected(t, args.test)]
            if not sel:
                continue
            print(m.rel)
            shown: list[str] = []
            for t in sel:
                parts = t.group.split("/") if t.group else []
                for d in range(len(parts)):
                    key = "/".join(parts[:d + 1])
                    if key not in shown:
                        shown.append(key)
                        print("\t" * (d + 1) + parts[d])
                extra = f"  [skip: {t.skip}]" if t.skip else ""
                print("\t" * (len(parts) + 1) + f"{t.name}  (top {t.top}){extra}")
        return 0

    if shutil.which("ghdl") is None:
        sys.exit("limedfb_sim: ghdl not found. Install with: sudo apt install ghdl")
    if shutil.which("tclsh") is None:
        sys.exit("limedfb_sim: tclsh not found. Install with: sudo apt install tcl")

    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    n_sel = sum(1 for m in modules for t in m.tests if test_selected(t, args.test))
    modules = [m for m in modules if any(test_selected(t, args.test) for t in m.tests)]
    log(f"Running {n_sel} test(s) in {len(modules)} "
        f"module(s) with {ghdl_version()}")

    def job(m: Module) -> list[Result]:
        res = run_module(m, args.test, args.wave, out)
        # Print one module at a time so parallel modules do not interleave.
        for root in build_tree(res):
            log("\n".join(render_console(root, args.verbose)))
        return res

    start = time.monotonic()
    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        results = [r for rs in pool.map(job, modules) for r in rs]
    elapsed = time.monotonic() - start

    write_junit(results, out / "results.xml")
    write_summary(results, out / "summary.md", elapsed)

    n_fail = sum(r.status == "FAIL" for r in results)
    n_pass = sum(r.status == "PASS" for r in results)
    n_skip = sum(r.status == "SKIP" for r in results)
    log(f"\n{'FAILED' if n_fail else 'PASSED'}: {n_pass} passed, {n_fail} failed, "
        f"{n_skip} skipped in {elapsed:.1f} s")
    log(f"Reports: {rel(out / 'summary.md')}, {rel(out / 'results.xml')}")
    if not results:
        log("No tests selected.")
        return 1
    return 1 if n_fail else 0


if __name__ == "__main__":
    sys.exit(main())
