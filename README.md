# Async FIFO UVM Verification

A UVM testbench for a dual-clock (asynchronous) FIFO with Gray-coded pointers,
plus a small register block used to exercise the UVM register layer (RAL).
It is a learning project; see [Learnings.md](Learnings.md) for the concept map.

## Design under test

| Item | Value |
|---|---|
| FIFO | 8-bit data, depth 16, two-flop pointer synchronizers, combinational read data |
| Clocks | write period 10 ns, read period 14 ns by default |
| Registers | `0x0` SCRATCH (RW), `0x4` STATUS (RO: bit 0 full, bit 1 empty), `0x8` WR_COUNT (RO) |

## Testbench architecture

```
tb_top: DUT + register block + 4 interfaces + bound SVA checker
  |
  test
   +-- env
        +-- wr_agt   (sequencer, driver, monitor) --+--> scoreboard
        +-- rd_agt   (sequencer, driver, monitor) --+      ^
        +-- rst_agt  (sequencer, driver, monitor) ---------+  (flush on reset)
        +-- reg_agt  (sequencer, driver, monitor) --> predictor --> RAL model
        +-- wr_cov, rd_cov   (subscribers on the write and read monitors)
        +-- vsqr             (virtual sequencer)
```

Some tests add their own components: a packet sequencer, a TLM producer and
consumer, or heartbeat watchers.

## Repository layout

| Path | Contents |
|---|---|
| `rtl/` | FIFO and register block |
| `tb/if/` | Interfaces with clocking blocks |
| `tb/agents/` | Write, read, reset and register agents |
| `tb/env/` | Config objects, environment, scoreboard, coverage, virtual sequencer |
| `tb/ral/` | Register model and adapter |
| `tb/seq/` | Sequences and virtual sequences |
| `tb/tests/`, `tb/tests/adv/` | Base test, core tests, advanced-concept tests |
| `tb/common/` | Package and SVA checker |
| `tb/top/` | Testbench top |
| `scripts/` | Regression, checks and coverage |

## Requirements

- Cadence Xcelium with its UVM library. Written for the UVM 1.1d API
  (`SEQ_ARB_STRICT_FIFO`, `starting_phase`); other versions need changes.
- Cadence IMC for coverage reports.

## Quick start

```bash
bash scripts/selfcheck.sh          # breaks an assertion; expect SELFCHECK OK
bash scripts/run_regression.sh     # 18 tests x 3 seeds = 54 runs
bash scripts/hb_stall_check.sh     # stalls reads; expect HEARTBEAT CHECK OK
bash scripts/coverage_report.sh    # merge and report with IMC
```

Run selected tests (`env` also works in csh/tcsh):

```bash
env TESTS="fifo_ral_test fifo_reset_test" SEEDS="5 9" bash scripts/run_regression.sh
```

The regression deletes old `logs/` and `coverage/` first. For coverage of the
whole suite, run the full regression before the report.

Each script builds in a new temporary directory under `/tmp` and removes it on exit
(`XLIB_ROOT` selects another location).

## How a run is judged

A run passes only if `xrun` exits with 0, the `TEST_DONE` marker is present, the
UVM summary shows 0 errors and 0 fatals, and the log has no tool error or
assertion failure. SVA failures are reported through `uvm_error`.

## Tests

| Test | What it checks |
|---|---|
| `fifo_smoke_test` | Basic data flow and back-to-back writes |
| `fifo_full_empty_test` | Fill, overflow attempts, drain, underflow attempts |
| `fifo_random_test` | Random, write-heavy and read-heavy traffic |
| `fifo_reset_test` | Reset during traffic |
| `fifo_type_override_test` | Factory type override of the write item |
| `fifo_inst_override_test` | Factory instance override of the write driver |
| `fifo_callback_test` | Driver callback that modifies data |
| `fifo_rsp_test` | Driver responses: 16 accepted and 4 rejected writes |
| `fifo_arb_test` | Locked and grabbed writes stay together (priority order not checked) |
| `fifo_passive_test` | Passive read agent; 16 words remain |
| `fifo_ral_test` | Register reset values and frontdoor access |
| `fifo_runtime_phase_test` | reset, configure, main and shutdown phase order |
| `fifo_default_seq_test` | Sequence started through `default_sequence` |
| `fifo_layered_test` | Packets translated into words, with retry when full |
| `fifo_tlm_test` | Producer to consumer through put/get ports and a TLM FIFO |
| `fifo_phase_jump_test` | One jump from main phase back to reset phase |
| `fifo_heartbeat_test` | Write and read progress in every monitored window |
| `fifo_ral_backdoor_test` | peek, poke, backdoor read, counter rollover |

## Results

Fill this in from your own run before publishing.

| Item | Result |
|---|---|
| UVM version |1.1d|
| Regression (passed / total) |54/54|
| Assertion self-check |PASS|
| Heartbeat stall check |PASS |
| Covergroup coverage | 98.63%|
| Known coverage holes | |

![Coverage metrics](Coverage_metrics.png)
![Regression](Regression.png)
![Run coverage](Run_coverage.png)

```
mkdir -p logs

xrun -64bit -sv -uvm \
-access +rwc \
-f filelist.f \
-top tb_top \
+UVM_TESTNAME=fifo_smoke_test \
-gui \
-input waves.tcl \
-l logs/fifo_smoke_wave.log
```
![Waveforms](Async_FIFO_waveforms.png)

## Limits and next steps

- Simulation does not model metastability; this is not CDC sign-off.
- Reset is asynchronous with no per-domain release synchronizer. The testbench
  releases it on a write-clock falling edge.
- Only 8-bit data and depth 16 are set up. The regression does not sweep clock ratios
  (`+WR_HALF=` and `+RD_HALF=` are available).
- To add: scoreboard bug-injection test, flag-release, reset-value and unknown-value
  assertions, arbitration priority check, register access-error and bit-bash tests,
  register coverage, and a verification plan.
