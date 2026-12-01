# Pass only on positive evidence: marker present, zero-count lines present, no tool errors.
check_log() {
  local log="$1" rc="$2"
  [[ -f "$log" ]]                                   || { echo "no log"; return 1; }
  [[ "$rc" -eq 0 ]]                                 || { echo "xrun exit $rc"; return 1; }
  grep -q 'TEST_DONE' "$log"                        || { echo "no TEST_DONE"; return 1; }
  grep -Eq '^UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log" || { echo "UVM_ERROR"; return 1; }
  grep -Eq '^UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log" || { echo "UVM_FATAL"; return 1; }
  if grep -Eq '\*(E|F),|ASRTST' "$log"; then echo "tool or assertion error"; return 1; fi
  return 0
}
