# rx_path_top

RX path: packs IQ samples from the LMS7002 interface into stream packets with a header and sample counter.

Full documentation: [docs/docs/rx_path_top/README.rst](../docs/docs/rx_path_top/README.rst)

## Layout

| Path             | Contents                                                     |
|------------------|--------------------------------------------------------------|
| `src/`           | Synthesizable RTL and the LiteX wrapper `rx_path_top.py`     |
| `tb/`            | Self-checking testbenches, one per VHDL entity               |
| `sim/tests.toml` | Simulation manifest: test runs                               |
| `sim/run.sh`     | Runs this module's tests (same script in every module)       |
| `file_list.tcl`  | File list for Vivado and simulation (`SYNTH_SRC`, `SIM_SRC`) |
| `add_module.tcl` | Adds `file_list.tcl` contents to a Vivado project            |

## Simulation

```bash
sim/run.sh                       # all tests of this module
sim/run.sh -t 'data2packets_fsm/*'   # all tests of one testbench
sim/run.sh -t 'axis_chnl_combiner/stalls' --wave   # waveform in build/sim/rx_path_top/axis_chnl_combiner/
```

Requires GHDL, tclsh (`sudo apt install ghdl tcl`) and Python 3.11+.
