# tx_path_top

TX path: buffers stream packets, aligns them to the RX sample counter, pads 12-bit samples to 16 bits and unpacks them for the LMS7002 TX interface.

Full documentation: [docs/docs/tx_path_top/README.rst](../docs/docs/tx_path_top/README.rst)

## Layout

| Path             | Contents                                                     |
|------------------|--------------------------------------------------------------|
| `src/`           | Synthesizable RTL and the LiteX wrappers `tx_path_top.py`, `sample_unpack128.py` |
| `tb/`            | Self-checking testbenches, one per VHDL entity used by LimeSDR_GW |
| `sim/tests.toml` | Simulation manifest: test runs                               |
| `sim/run.sh`     | Runs this module's tests (same script in every module)       |
| `file_list.tcl`  | File list for Vivado and simulation (`SYNTH_SRC`, `SIM_SRC`) |
| `add_module.tcl` | Adds `file_list.tcl` contents to a Vivado project            |

## Simulation

```bash
sim/run.sh                              # all tests of this module
sim/run.sh -t 'sample_unpack/*'         # all tests of one testbench
sim/run.sh -t 'sample_padder/bypass' --wave   # waveform in build/sim/tx_path_top/sample_padder/
```

Requires GHDL, tclsh (`sudo apt install ghdl tcl`) and Python 3.11+.
