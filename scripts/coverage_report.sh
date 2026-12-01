#!/usr/bin/env bash
# Merge all runs and write an IMC summary. Command options can differ by IMC release.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v imc >/dev/null 2>&1 || { echo "ERROR: imc not found (load vManager/IMC)"; exit 1; }
ROOT="$PWD"
rm -f coverage/summary.txt coverage/covergroups.txt
cat > coverage/merge.tcl <<TCL
merge -overwrite $ROOT/coverage/work/scope/* -out $ROOT/coverage/merged
load -run $ROOT/coverage/merged
report -summary -out $ROOT/coverage/summary.txt
report -detail -metrics covergroup -out $ROOT/coverage/covergroups.txt
exit
TCL
imc -exec coverage/merge.tcl 2>&1 | tee coverage/imc.log || true
if grep -q '\*E,' coverage/imc.log || [[ ! -s coverage/summary.txt || ! -s coverage/covergroups.txt ]]; then
  echo "Coverage report FAILED (see coverage/imc.log)"
  exit 1
fi
echo "See coverage/summary.txt and coverage/covergroups.txt"
