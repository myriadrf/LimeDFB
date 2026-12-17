#!/usr/bin/env bash
# Run the standalone AXI Stream channel combiner tests with GHDL.
set -euo pipefail

usage() {
    cat <<'HELP'
Usage: run_combiner.sh [all|fixed|0..15|random|stalls] [GHDL run options]
  all       All fixed masks, random masks, then random masks with stalls (default)
  fixed     All 16 fixed masks at full throughput
  0..15     One fixed mask at full throughput
  random    Random masks and input gaps, output always ready
  stalls    Random masks, input gaps and output backpressure

Extra GHDL options are accepted for single tests. Examples:
  ./run_combiner.sh 15 --wave=mask15.ghw
  ./run_combiner.sh stalls -gg_RANDOM_SEED=294 --wave=stalls.ghw
HELP
}

mode=${1:-all}
if (( $# )); then shift; fi
case "$mode" in
    -h|--help) usage; exit 0 ;;
    all|fixed) if (( $# )); then usage >&2; exit 2; fi ;;
    [0-9]|1[0-5]|random|stalls) ;;
    *) usage >&2; exit 2 ;;
esac

src=$(cd "$(dirname "$0")/../src" && pwd)
tb=axis_chnl_combiner_selfcheck_tb
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

ghdl -a --std=08 --workdir="$work" "$src/axis_chnl_combiner.vhd" "$src/$tb.vhd"

# Run the entire suite even if a case fails, then propagate failure to CI.
status=0
run_test() {
    local mask=$1 backpressure=$2
    shift 2
    if ! ghdl --elab-run --std=08 --workdir="$work" "$tb" \
        -gg_FIXED_MASK="$mask" -gg_BACKPRESSURE="$backpressure" \
        --assert-level=error --ieee-asserts=disable-at-0 "$@"; then
        echo "FAIL mask $mask, backpressure $backpressure" >&2
        status=1
    fi
}

case "$mode" in
    all|fixed)
        for mask in {0..15}; do
            run_test "$mask" false
        done
        if [[ $mode == all ]]; then
            run_test -1 false
            run_test -1 true
        fi
        ;;
    random) run_test -1 false "$@" ;;
    stalls) run_test -1 true "$@" ;;
    *)      run_test "$mode" false "$@" ;;
esac
exit "$status"
