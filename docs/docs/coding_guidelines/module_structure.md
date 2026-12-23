# Module Structure and Verification

Every LimeDFB module follows the same layout, has self-checking testbenches
and a documentation page. Ready-to-copy examples:

* `templates/my_module/` for the module folder,
* `templates/docs/my_module/README.rst` for the documentation page.

## 1. Folder layout

```text
LimeDFB/
├── run_tests.sh                  Run every module's tests, write reports
├── .github/workflows/tests.yml   CI: runs run_tests.sh on every push and pull request
├── tools/sim/
│   ├── limedfb_sim.py            Test runner (GHDL, Python standard library only)
│   ├── read_file_list.tcl        Reads a module's file_list.tcl for the runner
│   └── vhdl/limedfb_tb_pkg.vhd   check / check_equal / tb_finish helpers
├── docs/docs/<module>/           Module documentation (Sphinx), the only place for it
│   ├── README.rst
│   └── *.drawio.svg, *.svg, wavedrom ...
└── <module>/
    ├── README.md                 Short summary + link to docs/docs/<module>/README.rst
    ├── file_list.tcl             SYNTH_SRC, SIM_SRC, DEP_MODULES, IP (Vivado and GHDL)
    ├── add_module.tcl            Adds file_list.tcl to a Vivado project
    ├── src/                      Synthesizable RTL only
    ├── tb/                       Testbenches (*_tb.vhd), models, test vectors
    ├── ip/                       Vendor IP (.xci, .qip), only if needed
    ├── <module>.py               LiteX wrapper, only if needed
    └── sim/
        ├── tests.toml            Simulation manifest: test runs
        └── run.sh                Runs this module's tests (identical everywhere)
```

Rules:

* `src/` contains only synthesizable code. Testbenches go to `tb/`.
* Generated files are never committed. This includes Vivado projects,
  `xsim.dir`, waveforms, logs and test reports. Simulation output goes to
  `build/`, which git ignores.
* Larger modules may contain sub-blocks (e.g. `dsp/decimate_4ch/`). Each
  sub-block that has its own testbench gets its own `sim/tests.toml`; the
  runner finds manifests at any depth.

Documentation:

* All documentation lives in `docs/docs/`, in a folder that mirrors the
  module path: `rx_path_top/` → `docs/docs/rx_path_top/`,
  `dsp/decimate_4ch/` → `docs/docs/dsp/decimate_4ch/`.
* Diagrams, wavedrom sources and images go next to the page that uses them.
  Editable sources (`.drawio.svg`, `.odg`) are committed together with the
  exported images.
* Module folders have no `doc/` folder. Their `README.md` only gives a
  one-line description and links to the documentation page.
* A change to a module's ports, generics, registers, timing or behaviour must
  update its documentation page in the same pull request.

## 2. What a testbench must verify

A testbench must decide by itself whether the module works. Waveforms are for
debugging, never for sign-off. Each module's tests together must cover the
items below. If an item does not apply, say why in the Verification section
of the module documentation.

| # | Item | Expected coverage |
|---|------|-------------------|
| 1 | **Function** | Outputs compared against a reference model or scoreboard for every transferred word, not against hand-picked samples. |
| 2 | **Reset** | Output and status values during and after reset. Reset in the middle of traffic, if the module can be reset during operation. |
| 3 | **Configuration** | Every generic value and every run-time mode used by any LimeSDR gateware, plus the minimum and maximum supported values. |
| 4 | **Random stimulus** | Seeded random data, gaps and modes. At least one long run (≥ 10 000 transfers or the module's full sequence length). |
| 5 | **Handshake / back-pressure** | AXI-Stream and FIFO style interfaces: random `tvalid` gaps at the input and random `tready` low at the output. No data loss, duplication or reordering. |
| 6 | **Corner cases** | Full/empty FIFOs, counter wrap-around, minimum and maximum packet sizes, first and last sample, boundary values of arithmetic. |
| 7 | **Clock domains** | Multi-clock modules: run with unrelated clock periods, with both the faster and the slower domain on each side. |
| 8 | **End of test** | Check that every expected output was received (no pending data in the scoreboard) before calling `tb_finish`. |

A test that only drives inputs without checking outputs is not a testbench.
The runner rejects it: `tb_finish` fails when zero checks were executed.

## 3. Writing a self-checking testbench

Use `limedfb_tb_pkg` (`tools/sim/vhdl/limedfb_tb_pkg.vhd`):

| Procedure                     | Purpose                                                |
|-------------------------------|--------------------------------------------------------|
| `check(cond, msg)`            | Count a check; report `error` when `cond` is false     |
| `check_equal(got, exp, msg)`  | For `std_logic(_vector)`, `(un)signed`, `integer`, `boolean`; `'-'` in `exp` is don't-care |
| `tb_info(msg)`                | Informational message                                  |
| `wait_clk(clk, n)`            | Wait `n` rising edges                                  |
| `tb_finish`                   | Print `LIMEDFB_TB: PASSED/FAILED` and stop the simulation |

A test **passes** only if all of the following hold:

1. the simulator exits with status 0,
2. `tb_finish` printed `LIMEDFB_TB: PASSED`, which needs at least one check and zero failed checks,
3. no `error` or `failure` severity message was reported anywhere (DUT assertions included).

A testbench that hangs, reaches `stop_time` or never calls `tb_finish` fails.

Guidelines:

* Structure: generics, clock/reset, DUT, stimulus process, checker process,
  main process that ends with `tb_finish`. See the
  [testbench template](./my_module_tb.rst).
* Put everything a test run may vary into generics (`g_SEED`, widths, lengths,
  modes). `tests.toml` runs the same testbench with different generics, so one
  testbench usually covers several items of section 2.
* Generics set from `tests.toml` must be `integer`, `natural`, `positive`,
  `boolean`, `std_logic` or `std_logic_vector`. GHDL cannot override `real`
  or `time` generics, so use an integer instead, e.g. `g_RATE_PCT` or `g_PERIOD_PS`.
* Seed all randomness from a `g_SEED` generic so any failure can be reproduced.
* Give each check a message that identifies what failed (`"sample 42, channel B"`).
* Use plain VHDL-2008 so the testbench also runs in Vivado xsim, NVC or Questa.
  Add `tools/sim/vhdl/limedfb_tb_pkg.vhd` to `SIM_SRC` in `file_list.tcl`.

## 4. Simulation manifest `sim/tests.toml`

Source files are not listed in `tests.toml`. The runner reads them from the
module's `file_list.tcl`, the same file `add_module.tcl` gives to Vivado, so
there is only one file list per module:

| `file_list.tcl` | Compiled for simulation |
|-----------------|-------------------------|
| `SYNTH_SRC`     | yes |
| `SIM_SRC`       | yes (testbenches, models, `limedfb_tb_pkg.vhd`) |
| `DEP_FILES`     | yes |
| `DEP_MODULES`   | `SYNTH_SRC` and `DEP_FILES` of each listed module and of its own dependencies. Paths are relative to the module's parent folder, as in `add_module.tcl` |
| `IP`            | no. GHDL cannot simulate vendor IP; mark such tests with `skip` |

The runner evaluates `file_list.tcl` with `tclsh` (`tools/sim/read_file_list.tcl`),
so any valid Tcl works. File order does not matter: GHDL finds the analysis
order itself. A file missing from the lists fails the module's tests, which
keeps the Vivado file list complete.

```toml
[module]
name       = "my_module"
# Optional: std = "08", ghdl_flags = ["-frelaxed"], stop_time = "10 ms"

[[test]]
name     = "default"
top      = "my_module_tb"                     # group defaults to "my_module"

[[test]]
name      = "width_64_long"
top       = "my_module_tb"
generics  = { g_DATA_WIDTH = 64, g_SEED = 42 }
stop_time = "1 ms"                           # default 10 ms

[[test]]
name  = "with_xilinx_ip"
top   = "my_module_ip_tb"
group = "my_module/xilinx"                   # optional, "/" adds a level
skip  = "needs Xilinx unisim library"        # reported as skipped
```

Tests are grouped by testbench: the group is the `top` entity without the
`_tb` suffix, unless `group` is set. Test names must be unique within their
group, so they do not repeat the testbench name (`mask_0`, not
`combiner_mask_0`).

## 5. Running tests

Requirements: Ubuntu packages `ghdl`, `tcl` (for `tclsh`) and `python3` (3.11+), all free:

```bash
sudo apt install ghdl tcl python3
```

```bash
./run_tests.sh                      # all modules
./run_tests.sh rx_path_top cdc      # selected modules (name or path)
./run_tests.sh -t 'width_*'         # tests matching a glob (name or group/name)
./run_tests.sh -t 'counter64/*'     # every test of one testbench
./run_tests.sh --list               # list tests only
<module>/sim/run.sh                 # one module, from anywhere
<module>/sim/run.sh -t default --wave   # waveform: build/sim/<module>/<group>/default.ghw
```

Results are shown as a tree, one level per tab: module, testbench (group),
test. Each module and testbench line shows its own pass/fail count:

```text
rx_path_top  [PASSED: 37 passed, 1 skipped]
	axis_chnl_combiner  [PASSED: 20 passed]
		PASS  mask_0  (0.04 s)
		...
	data2packets_fsm  [PASSED: 9 passed, 1 skipped]
		PASS  size256_16bit  (0.17 s)
		SKIP  size_2  - known bug: ...
```

The exit status is non-zero if any test failed.

## 6. Test results and CI

Test results are never committed. They change on every run and only mean
something together with the exact code version, which CI records. They are
kept in three places:

| Where | What | Purpose |
|-------|------|---------|
| Local `build/sim/` (git-ignored) | `summary.md`, `results.xml`, `<module>/compile.log`, `<module>/<group>/<test>.log`, waveforms | Check before committing; debugging |
| GitHub Actions run, workflow **Testbenches** | Result table on the run page, downloadable `sim-reports` artifact (logs and JUnit XML, kept 30 days) | Official result for every push and pull request |
| `docs/docs/<module>/README.rst`, section *Verification* | List of tests and what each one checks | Describes what is verified, not the latest outcome |

Report files in `build/sim/`:

* `summary.md` has the same tree as nested lists: status, time, failure reason and log path of every test.
* `results.xml` is JUnit XML that CI systems can read. The test class is `<module>.<group>`.
* `<module>/compile.log` and `<module>/<group>/<test>.log` hold the full simulator output.

Workflow:

1. Before committing, run the tests of the modules you changed:
   `<module>/sim/run.sh`. Before opening a pull request, run `./run_tests.sh`.
2. CI runs `./run_tests.sh` on every push and pull request using the same GHDL
   version as Ubuntu 24.04 (`apt install ghdl`).
3. A pull request is merged only when the **Testbenches** check is green.
4. If CI fails but the tests pass locally, download the `sim-reports`
   artifact from the workflow run and compare the logs.

## 7. Module status

`docs/docs/dfb_list/available_modules.csv` lists the status of each module:

* **dev**: the module is under development, or does not meet all
  requirements for **prod** yet.
* **prod**: all of the following hold:
  * the module follows the folder layout in section 1,
  * its testbenches cover section 2, with any exceptions explained in the documentation,
  * all its tests pass in CI,
  * its documentation page is complete (all sections of the template filled in),
  * it is used in at least one released LimeSDR gateware.

A module goes back to **dev** if a change makes it stop meeting these requirements.

## 8. Adding a new module

1. Copy `templates/my_module/` to `<module>/` and rename files and entities.
2. Copy `templates/docs/my_module/README.rst` (see
   [Documentation Guidelines](../documentation/documentation_guidelines.rst)) to `docs/docs/<module>/README.rst`,
   add it to the toctree in `docs/docs/dfb_list.rst` and a row with status
   **dev** to `docs/docs/dfb_list/available_modules.csv`.
3. List the sources in `file_list.tcl` and the test runs in `sim/tests.toml`.
4. Write testbenches covering section 2 and list them in the *Verification*
   section of the documentation.
5. Run `<module>/sim/run.sh` until it passes, then `./run_tests.sh`.
6. Open a pull request; it is merged when the **Testbenches** check is green
   and the documentation page matches the code.
