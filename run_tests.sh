#!/usr/bin/env bash
# Run all LimeDFB self-checking testbenches (or selected modules).
# Usage: ./run_tests.sh [MODULE ...] [-t GLOB] [-j N] [--wave] [--list] [-v]
# Reports: build/sim/summary.md, build/sim/results.xml (JUnit)
exec python3 "$(dirname "${BASH_SOURCE[0]}")/tools/sim/limedfb_sim.py" "$@"
