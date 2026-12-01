#!/usr/bin/env bash
# Break an assertion on purpose: the checker MUST report FAIL.
set -uo pipefail
cd "$(dirname "$0")/.."
command -v xrun >/dev/null 2>&1 || { echo "ERROR: xrun not found"; exit 1; }
source scripts/check_log.sh
source scripts/xlib.sh
mkdir -p logs
log=logs/selfcheck.log
rm -f "$log"
xrun -64bit -sv -uvm -f filelist.f -top tb_top +UVM_TESTNAME=fifo_smoke_test \
  +BREAK_ASSERT -xmlibdirname "$XLIB" -l "$log" >/dev/null 2>&1
rc=$?
if grep -Eq '\*(E|F),' "$log" && ! grep -q 'intentional self-check failure' "$log"; then
  echo "SELFCHECK NOT RUN: xrun reported an error (exit $rc)"
  grep -m5 -A3 -E '\*(E|F),' "$log"
  exit 1
fi
grep -q 'intentional self-check failure' "$log" || { echo "SELFCHECK BROKEN: assertion did not fire"; show_first_error "$log"; exit 1; }
if check_log "$log" "$rc" >/dev/null; then
  echo "SELFCHECK BROKEN: failing assertion was reported as PASS"; exit 1
fi
echo "SELFCHECK OK: assertion failure is detected"
