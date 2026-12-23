# lime_txpct_fifo

TX packet FIFO: stores stream packets in RAM and outputs each one when the timestamp logic says so (`pct_rd`), discards late ones (`pct_clr`), or outputs `sync_dis` packets automatically.

Full documentation: [docs/docs/lime_txpct_fifo/README.rst](../docs/docs/lime_txpct_fifo/README.rst)

## Layout

| Path             | Contents                                                     |
|------------------|--------------------------------------------------------------|
| `src/`           | Synthesizable RTL                                            |
| `tb/`            | Self-checking testbenches: directed cases and random scoreboard |
| `sim/tests.toml` | Simulation manifest: test runs                               |
| `sim/run.sh`     | Runs this module's tests (same script in every module)       |
| `file_list.tcl`  | File list for Vivado and simulation (`SYNTH_SRC`, `SIM_SRC`, `DEP_FILES`) |
| `add_module.tcl` | Adds `file_list.tcl` contents to a Vivado project            |

## Simulation

```bash
sim/run.sh                                      # all tests of this module
sim/run.sh -t 'lime_txpct_fifo_random/*'        # random runs only
sim/run.sh -t 'lime_txpct_fifo/cases_16w_4p' --wave
```

Requires GHDL, tclsh (`sudo apt install ghdl tcl`) and Python 3.11+.
