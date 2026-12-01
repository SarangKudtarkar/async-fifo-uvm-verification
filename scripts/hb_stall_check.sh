#!/usr/bin/env bash
# Stop all reads: the heartbeat MUST raise a fatal.
set -uo pipefail
cd "$(dirname "$0")/.."
command -v xrun >/dev/null 2>&1 || { echo "ERROR: xrun not found"; exit 1; }
source scripts/xlib.sh
mkdir -p logs
log=logs/hb_stall.log
rm -f "$log"
xrun -64bit -sv -uvm -access +rwc -f filelist.f -top tb_top \
  +UVM_TESTNAME=fifo_heartbeat_test +HB_STALL_READS -xmlibdirname "$XLIB" -l "$log" >/dev/null 2>&1
if grep -Eq 'UVM_FATAL .*\[HBFAIL\]' "$log"; then
  echo "HEARTBEAT CHECK OK: stall detected"
else
  echo "HEARTBEAT CHECK FAILED: no HBFAIL fatal (see $log)"; show_first_error "$log"; exit 1
fi
