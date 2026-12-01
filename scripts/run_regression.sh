#!/usr/bin/env bash
# Usage: bash scripts/run_regression.sh            all tests
#        TESTS=fifo_ral_test SEEDS=7 bash scripts/run_regression.sh
set -uo pipefail
cd "$(dirname "$0")/.."
command -v xrun >/dev/null 2>&1 || { echo "ERROR: xrun not found"; exit 1; }

ALL="fifo_smoke_test fifo_full_empty_test fifo_random_test fifo_reset_test
     fifo_type_override_test fifo_inst_override_test fifo_callback_test
     fifo_rsp_test fifo_arb_test fifo_passive_test fifo_ral_test
     fifo_runtime_phase_test fifo_default_seq_test fifo_layered_test fifo_tlm_test
     fifo_phase_jump_test fifo_heartbeat_test fifo_ral_backdoor_test"
TESTS="${TESTS:-$ALL}"
SEEDS="${SEEDS:-1 2 3}"
rm -rf logs coverage; mkdir -p logs coverage
source scripts/check_log.sh
source scripts/xlib.sh
fail=0; total=0; shown=0

for t in $TESTS; do
  for s in $SEEDS; do
    total=$((total+1))
    log="logs/${t}_${s}.log"
    xrun -64bit -sv -uvm -access +rwc -f filelist.f -top tb_top \
      -coverage all -covworkdir coverage/work -covtest "${t}_${s}" -covoverwrite \
      -seed "$s" +UVM_TESTNAME="$t" -xmlibdirname "$XLIB" -l "$log" >/dev/null 2>&1
    rc=$?
    if why=$(check_log "$log" "$rc"); then
      echo "PASS  $t seed=$s"
    else
      echo "FAIL  $t seed=$s ($why)"; fail=$((fail+1))
      if [[ $shown -eq 0 ]]; then
        echo "----- first error ($log) -----"; show_first_error "$log"; echo "-----"; shown=1
      fi
    fi
  done
done
echo "Total=$total Failed=$fail"
[[ $fail -eq 0 ]]
