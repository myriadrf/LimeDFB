#!/usr/bin/env bash
# Run this module's testbenches (identical in every module, do not edit).
# Usage: sim/run.sh [-t TEST] [--wave] [-v] ...   (see --help)
set -euo pipefail
module_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
root=$module_dir
until [[ -f $root/tools/sim/limedfb_sim.py ]]; do
   [[ $root == / ]] && { echo "LimeDFB root not found" >&2; exit 2; }
   root=$(dirname "$root")
done
exec python3 "$root/tools/sim/limedfb_sim.py" "$module_dir" "$@"
