#!/usr/bin/env python3
"""LimeDFB testbench runner.

Discovers every ``<module>/sim/tests.toml`` in the repository, compiles the
module with GHDL, runs each listed test and writes a report.

Examples (from the repository root):
    ./run_tests.sh                       # every module
    ./run_tests.sh cdc rx_path_top       # selected modules (name or path)
    ./run_tests.sh -t 'width_*'          # tests matching a glob
    ./run_tests.sh --list                # list tests, run nothing
    templates/my_module/sim/run.sh --wave

Reports are written to build/sim/:
    results.xml   JUnit XML (for CI dashboards)
    summary.md    Markdown table with the status of every test
    <module>/     compile log, one log per test, optional waveforms

A test passes only if the simulator exits with status 0, the testbench
printed "LIMEDFB_TB: PASSED" (limedfb_tb_pkg.tb_finish) and no error or
failure severity message was reported.

Only the Python standard library is needed (Python 3.11+ for tomllib).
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
MANIFEST = Path("sim") / "tests.toml"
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


@dataclass
class Module:
    path: Path       # module directory
    rel: str         # path relative to repository root, used as the id
    name: str
    std: str
    sources: list[Path]
    tb_sources: list[Path]
    deps: list[str]
    ghdl_flags: list[str]
    tests: list[Test]


@dataclass
class Result:
    module: str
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


def load_module(mod_dir: Path) -> Module:
    manifest = mod_dir / MANIFEST
    with open(manifest, "rb") as f:
        data = tomllib.load(f)
    base = manifest.parent
    meta = data.get("module", {})
    rel = mod_dir.relative_to(ROOT).as_posix()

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
            ))
        except KeyError as e:
            raise ValueError(f"{manifest}: [[test]] is missing {e}") from None
    names = [t.name for t in tests]
    dupes = {n for n in names if names.count(n) > 1}
    if dupes:
        raise ValueError(f"{manifest}: duplicate test names {sorted(dupes)}")

    return Module(
        path=mod_dir,
        rel=rel,
        name=meta.get("name", mod_dir.name),
        std=str(meta.get("std", "08")),
        sources=[(base / s).resolve() for s in meta.get("sources", [])],
        tb_sources=[(base / s).resolve() for s in meta.get("tb_sources", [])],
        deps=list(meta.get("deps", [])),
        ghdl_flags=list(meta.get("ghdl_flags", [])),
        tests=tests,
    )


def dep_sources(mod: Module, seen: set[str] | None = None) -> list[Path]:
    """Synthesis sources of all (transitive) dependencies."""
    seen = set() if seen is None else seen
    files: list[Path] = []
    for dep in mod.deps:
        if dep in seen:
            continue
        seen.add(dep)
        dep_dir = ROOT / dep
        if not (dep_dir / MANIFEST).is_file():
            raise ValueError(f"{mod.rel}: dependency '{dep}' has no {MANIFEST}")
        dmod = load_module(dep_dir)
        files += dep_sources(dmod, seen) + dmod.sources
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
    selected = [t for t in mod.tests if not test_glob or fnmatch.fnmatch(t.name, test_glob)]
    results: list[Result] = []
    out_dir = build / mod.rel
    workdir = out_dir / "work"
    if out_dir.exists():
        shutil.rmtree(out_dir)
    workdir.mkdir(parents=True)

    runnable = [t for t in selected if not t.skip]
    results += [Result(mod.rel, t.name, "SKIP", t.skip) for t in selected if t.skip]
    if not runnable:
        return results

    def fail_all(reason: str, log_path: Path, output: str) -> list[Result]:
        return results + [Result(mod.rel, t.name, "FAIL", reason, 0.0, log_path, output)
                          for t in runnable]

    # Compile -----------------------------------------------------------------
    compile_log = out_dir / "compile.log"
    try:
        files = unique([TB_PKG, *dep_sources(mod), *mod.sources, *mod.tb_sources])
    except ValueError as e:
        compile_log.write_text(str(e) + "\n")
        return fail_all(f"manifest: {e}", compile_log, str(e))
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
            results.append(Result(mod.rel, t.name, "FAIL", tops_ok[t.top], 0.0, compile_log, text))
            continue
        run_opts = ["--ieee-asserts=disable-at-0"]
        run_opts.append("--stop-time=" + t.stop_time.replace(" ", ""))
        if wave:
            run_opts.append(f"--wave={out_dir / (t.name + '.ghw')}")
        run_opts += [f"-g{k}={generic_value(v)}" for k, v in t.generics.items()]
        cmd = ["ghdl", "-r", *common, t.top, *run_opts]

        start = time.monotonic()
        rc, out = run_cmd(cmd, workdir, t.timeout_s)
        secs = time.monotonic() - start
        log_path = out_dir / f"{t.name}.log"
        log_path.write_text("$ " + " ".join(cmd) + "\n" + out)
        reason = evaluate(rc, out)
        results.append(Result(mod.rel, t.name, "FAIL" if reason else "PASS",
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
            case = ET.SubElement(suite, "testcase", classname=mod.replace("/", "."),
                                 name=r.test, time=f"{r.seconds:.3f}")
            if r.status == "FAIL":
                ET.SubElement(case, "failure", message=r.reason).text = r.output[-20000:]
            elif r.status == "SKIP":
                ET.SubElement(case, "skipped", message=r.reason)
            if r.output:
                ET.SubElement(case, "system-out").text = r.output[-20000:]
    ET.indent(suites)
    ET.ElementTree(suites).write(path, encoding="utf-8", xml_declaration=True)


def write_summary(results: list[Result], path: Path, elapsed: float) -> None:
    counts = {s: sum(r.status == s for r in results) for s in ("PASS", "FAIL", "SKIP")}
    lines = [
        "# LimeDFB simulation report",
        "",
        f"- Date: {time.strftime('%Y-%m-%d %H:%M:%S')}",
        f"- Simulator: {ghdl_version()}",
        f"- Result: **{'FAILED' if counts['FAIL'] else 'PASSED'}** - "
        f"{counts['PASS']} passed, {counts['FAIL']} failed, {counts['SKIP']} skipped "
        f"({elapsed:.1f} s)",
        "",
        "| Module | Test | Status | Time [s] | Details | Log |",
        "|---|---|---|---:|---|---|",
    ]
    for r in results:
        detail = r.reason.replace("|", "\\|")
        lines.append(f"| {r.module} | {r.test} | {r.status} | {r.seconds:.2f} | "
                     f"{detail} | {rel(r.log_path)} |")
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
            for t in m.tests:
                if not args.test or fnmatch.fnmatch(t.name, args.test):
                    extra = f"  [skip: {t.skip}]" if t.skip else ""
                    print(f"{m.rel}:{t.name}  (top {t.top}){extra}")
        return 0

    if shutil.which("ghdl") is None:
        sys.exit("limedfb_sim: ghdl not found. Install with: sudo apt install ghdl")

    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    n_sel = sum(1 for m in modules for t in m.tests
                if not args.test or fnmatch.fnmatch(t.name, args.test))
    log(f"Running {n_sel} test(s) in {len(modules)} "
        f"module(s) with {ghdl_version()}")

    def job(m: Module) -> list[Result]:
        res = run_module(m, args.test, args.wave, out)
        for r in res:
            line = f"  {r.status:4}  {r.module}:{r.test}"
            if r.status == "PASS":
                line += f"  ({r.seconds:.2f} s)"
            elif r.reason:
                line += f"  - {r.reason}"
            if r.status == "FAIL" and r.log_path:
                line += f"\n        log: {rel(r.log_path)}"
                if args.verbose:
                    line += "\n" + r.output
            log(line)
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
