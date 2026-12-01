# Learnings

## UVM concepts: where and how

### Structure and factory

| Concept | How it is used | File |
|---|---|---|
| Sequence item | Write transaction with random fields and constraints | `tb/agents/wr/fifo_wr_item.svh` |
| `do_copy`, `do_compare`, `convert2string` | Written by hand instead of field macros. `do_copy` runs when a response is cloned; no test calls `do_compare` or checks `convert2string` | `tb/agents/wr/fifo_wr_item.svh` |
| Driver and sequencer handshake | `try_next_item` / `item_done`, one loop per clock so items can be back-to-back | `tb/agents/wr/fifo_wr_driver.svh` |
| `uvm_monitor` | Publishes each sampled cycle on an analysis port | `tb/agents/wr/fifo_wr_monitor.svh` |
| `uvm_agent` | Builds driver and sequencer only when active | `tb/agents/wr/fifo_wr_agent.svh` |
| Separate agents per interface | Read, reset and register traffic are independent | `tb/agents/rd/fifo_rd_agent.svh`, `tb/agents/rst/fifo_rst_agent.svh`, `tb/agents/reg/fifo_reg_agent.svh` |
| Environment | Builds and connects components | `tb/env/fifo_env.svh` |
| Factory creation | `type_id::create` makes objects replaceable | `tb/env/fifo_env.svh` |
| Type override | Every write item becomes the corner-data item | `tb/tests/fifo_tests.svh`, `tb/agents/wr/fifo_wr_item.svh` |
| Instance override | Only `env.wr_agt.drv` becomes the slow driver | `tb/tests/fifo_tests.svh`, `tb/agents/wr/fifo_wr_driver.svh` |

### Configuration and connections

| Concept | How it is used | File |
|---|---|---|
| `uvm_config_db` | Passes virtual interfaces and config objects | `tb/top/tb_top.sv`, `tb/tests/fifo_base_test.svh`, `tb/env/fifo_env.svh` |
| Config objects | Hold active/passive setting, interfaces and expected results | `tb/env/fifo_cfg.svh` |
| Active and passive agents | Read agent is monitor-only in the passive test | `tb/tests/fifo_tests.svh`, `tb/agents/rd/fifo_rd_agent.svh` |
| Analysis ports and `analysis_imp_decl` | Separate write and read streams into one scoreboard | `tb/env/fifo_scoreboard.svh` |
| `uvm_tlm_analysis_fifo` | Reset events are consumed by a scoreboard task, which flushes the model | `tb/env/fifo_scoreboard.svh` |
| `uvm_scoreboard` | Queue reference model with end-of-test checks | `tb/env/fifo_scoreboard.svh` |
| `uvm_subscriber` | One coverage collector per clock domain | `tb/env/fifo_coverage.svh` |
| TLM put/get and `uvm_tlm_fifo` | A 2-entry FIFO applies back-pressure between producer and consumer | `tb/tests/adv/fifo_tlm_test.svh` |

### Sequences

| Concept | How it is used | File |
|---|---|---|
| `start_item` / `finish_item` | Basic write and read sequences | `tb/seq/fifo_base_seqs.svh` |
| `uvm_do_with` | Tagged writes for arbitration | `tb/seq/fifo_base_seqs.svh` |
| Driver responses | `put_response`, `set_id_info`, `get_response` report accept or reject | `tb/agents/wr/fifo_wr_driver.svh`, `tb/seq/fifo_base_seqs.svh` |
| Arbitration, priority, `lock`, `grab` | Four sequences compete for one sequencer | `tb/seq/fifo_vseqs.svh`, `tb/seq/fifo_base_seqs.svh` |
| Virtual sequencer | Holds handles to the write, read and reset sequencers | `tb/env/fifo_vsequencer.svh` |
| Virtual sequence and `p_sequencer` | Coordinates agents from one scenario | `tb/seq/fifo_vseqs.svh` |
| `default_sequence` | Starts a virtual sequence in `main_phase` through `config_db` | `tb/tests/adv/fifo_default_seq_test.svh` |
| Layered sequences | A translation sequence turns packets into FIFO words and retries | `tb/tests/adv/fifo_layered_test.svh` |

### Phasing and synchronisation

| Concept | How it is used | File |
|---|---|---|
| Base test and derived tests | Hooks: `configure`, `create_vseq`, `check_test` | `tb/tests/fifo_base_test.svh` |
| Objections and drain time | Keep the phase alive and allow trailing activity | `tb/tests/fifo_base_test.svh` |
| `end_of_elaboration`, `check`, `final` phases | Topology print, result checks, completion marker | `tb/tests/fifo_base_test.svh` |
| `report_phase` | Scoreboard and coverage summaries | `tb/env/fifo_scoreboard.svh`, `tb/env/fifo_coverage.svh` |
| Run-time phases | Reset, register setup, traffic and drain in separate phases | `tb/tests/adv/fifo_runtime_phase_test.svh` |
| Phase jumping | One jump to `reset_phase`, made only after sequences finish | `tb/tests/adv/fifo_phase_jump_test.svh` |
| Heartbeat | Fatal if writes or reads make no progress in a window | `tb/tests/adv/fifo_heartbeat_test.svh` |
| `uvm_event` | Monitor signals when the FIFO becomes full | `tb/agents/wr/fifo_wr_monitor.svh`, `tb/seq/fifo_vseqs.svh` |
| `uvm_barrier` | Write and read traffic start together | `tb/seq/fifo_vseqs.svh` |

### Reporting and extension

| Concept | How it is used | File |
|---|---|---|
| Report macros | `uvm_info`, `uvm_warning`, `uvm_error`, `uvm_fatal` | `tb/env/fifo_scoreboard.svh`, `tb/agents/wr/fifo_wr_monitor.svh` |
| Report catcher | Demotes expected blocked-write warnings and counts them | `tb/tests/fifo_tests.svh` |
| Callbacks | A test changes driven data without editing the driver | `tb/agents/wr/fifo_wr_driver.svh`, `tb/tests/fifo_tests.svh` |

### Register layer (RAL)

| Concept | How it is used | File |
|---|---|---|
| Register model and map | Three 32-bit registers | `tb/ral/fifo_ral.svh` |
| Adapter | Converts register operations to bus items and back | `tb/ral/fifo_ral.svh` |
| Explicit predictor | Updates the mirror from observed bus traffic | `tb/env/fifo_env.svh` |
| Built-in `uvm_reg_hw_reset_seq` | Checks reset values; volatile fields are also checked explicitly | `tb/seq/fifo_vseqs.svh` |
| Frontdoor `read`, `write`, `mirror` | Register checks over the bus | `tb/seq/fifo_vseqs.svh` |
| Backdoor `peek`, `poke`, `UVM_BACKDOOR` | HDL paths added by the test; counter preloaded to test rollover | `tb/tests/adv/fifo_ral_backdoor_test.svh` |

## SystemVerilog techniques

| Technique | Why | File |
|---|---|---|
| Clocking blocks | Define drive and sample timing | `tb/if/` |
| Bound SVA reporting via `uvm_error` | Assertion failures count in the UVM summary | `tb/common/fifo_sva.sv`, `tb/top/tb_top.sv` |
| Separate covergroups per domain | Avoids two clock processes sharing sample variables | `tb/env/fifo_coverage.svh` |

## Challenges and resolutions

### Design review of the earlier testbench

| Challenge | Resolution |
|---|---|
| Drivers left a gap after every transfer, so back-to-back traffic was never tested | Drive one item per clock using `try_next_item`; smoke test checks back-to-back writes |
| A plain SVA `$error` does not add to UVM error counts, so a regression could miss it | Report through `uvm_error`, scan logs for assertion errors, and add a self-check script |
| Scripts called `urg`, a Synopsys tool, in a Cadence flow | Use IMC |
| One agent covered both clock sides | Separate write and read agents with a virtual sequencer |
| Several overlapping testbench versions and outdated README text | Rebuilt as one version |

### Bring-up on the tools

| Challenge | Cause | Resolution |
|---|---|---|
| `*E,UNDIDN` for `UVM_SEQ_ARB_STRICT_FIFO` | UVM 1.2 style name; the code compiled with a newer library but not with 1.1d | Use `SEQ_ARB_STRICT_FIFO`; check against the target UVM version |
| All runs failed and the self-check said the assertion did not fire | The simulation had not run; the message hid the real failure | Read the first tool error; the self-check now reports "NOT RUN" |
| `*F,DLNFS` corrupt or inconsistent `worklib` | Root cause not identified | Removed the generated `xcelium.d` and rebuilt; scripts now use a fresh temporary library each time |
| `TESTS=...: Command not found` | The csh-style shell rejected `VAR=value command` | Prefix with `env` |
| IMC rejected `-batch -exec` | This IMC release does not accept both options together | Use `imc -exec` |
| IMC merge failed under `cov_work/coverage/...` | IMC placed the relative output path under `cov_work/` | Use absolute paths |
| Coverage script printed success after IMC errors | It did not check the log or report files | Fail on `*E,` or missing reports |

### Takeaways

- A compile on one tool or UVM version does not guarantee another.
- Debug the first error; later errors often follow from it.
- A checker needs proof that it can fail.
- Passing tests and coverage answer different questions.
