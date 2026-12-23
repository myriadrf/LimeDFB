# my_module

One-line description of the module.

Full documentation: [docs/docs/my_module/README.rst](../../docs/docs/my_module/README.rst)

## Layout

| Path             | Contents                                                     |
|------------------|--------------------------------------------------------------|
| `src/`           | Synthesizable RTL only                                       |
| `tb/`            | Self-checking testbenches, simulation models, test vectors   |
| `sim/tests.toml` | Simulation manifest: test runs                               |
| `sim/run.sh`     | Runs this module's tests (same script in every module)       |
| `ip/`            | Vendor IP (`.xci`, `.qip`), only if needed                   |
| `file_list.tcl`  | File list for Vivado and simulation (`SYNTH_SRC`, `SIM_SRC`) |
| `add_module.tcl` | Adds `file_list.tcl` contents to a Vivado project            |

## Simulation

```bash
sim/run.sh                 # all tests of this module
sim/run.sh -t width_1      # one test
sim/run.sh -t default --wave   # dump waveform to build/sim/<module>/
```

Requires GHDL, tclsh (`sudo apt install ghdl tcl`) and Python 3.11+.
