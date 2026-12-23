# LimeDFB

[![Testbenches](https://github.com/myriadrf/LimeDFB/actions/workflows/tests.yml/badge.svg)](https://github.com/myriadrf/LimeDFB/actions/workflows/tests.yml)

This project provides a set of reusable digital function blocks (IP cores), which were created to support the development of [FPGA gateware for the LimeSDR family of boards](https://myriadrf.org/projects/limesdr-gw/). However, they may also prove useful in other applications.

Detailed documentation is available in [https://myriadrf.org/projects/limedfb/](https://myriadrf.org/projects/limedfb/)

## Running the testbenches

Every module has self-checking testbenches run with [GHDL](https://github.com/ghdl/ghdl) (free, `sudo apt install ghdl tcl`):

```bash
./run_tests.sh                  # all modules, report in build/sim/summary.md and results.xml
<module>/sim/run.sh             # one module
```

CI runs the same command on every push and pull request; results are shown on the [Actions page](https://github.com/myriadrf/LimeDFB/actions/workflows/tests.yml) and are never committed. See [docs/docs/coding_guidelines/module_structure.md](docs/docs/coding_guidelines/module_structure.md) for the module layout and testbench rules. New modules start from [templates/](templates/).
