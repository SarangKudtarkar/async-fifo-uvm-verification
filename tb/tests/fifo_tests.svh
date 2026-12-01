`define FIFO_TEST_NEW(T) \
  `uvm_component_utils(T) \
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
`define FIFO_VSEQ(S) \
  virtual function fifo_base_vseq create_vseq(); return S::type_id::create("vseq"); endfunction

class fifo_smoke_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_smoke_test)
  virtual function void check_test();
    if (env.scb.b2b_writes == 0) `uvm_error("B2B", "no back-to-back writes seen")
  endfunction
endclass

// Report catcher: blocked writes are intentional here, so demote the warning and count it.
class fifo_blocked_catcher extends uvm_report_catcher;
  `uvm_object_utils(fifo_blocked_catcher)
  int unsigned caught;
  function new(string name = "fifo_blocked_catcher"); super.new(name); endfunction
  virtual function action_e catch();
    if (get_id() == "WR_BLOCKED" && get_severity() == UVM_WARNING) begin
      caught++;
      set_severity(UVM_INFO);
      set_verbosity(UVM_HIGH);
    end
    return THROW;
  endfunction
endclass

class fifo_full_empty_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_full_empty_test)
  `FIFO_VSEQ(fifo_full_empty_vseq)
  fifo_blocked_catcher catcher;
  function void start_of_simulation_phase(uvm_phase phase);
    catcher = fifo_blocked_catcher::type_id::create("catcher");
    uvm_report_cb::add(null, catcher);
  endfunction
  virtual function void check_test();
    if (catcher.caught == 0) `uvm_error("OVF", "no blocked writes were exercised")
  endfunction
endclass

class fifo_random_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_random_test)
  `FIFO_VSEQ(fifo_random_vseq)
endclass

class fifo_reset_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_reset_test)
  `FIFO_VSEQ(fifo_reset_vseq)
  virtual function void check_test();
    if (env.scb.resets < 4) `uvm_error("RST", "mid-traffic resets not observed")
  endfunction
endclass

class fifo_type_override_test extends fifo_random_test;
  `FIFO_TEST_NEW(fifo_type_override_test)
  function void build_phase(uvm_phase phase);
    fifo_wr_item::type_id::set_type_override(fifo_wr_corner_item::get_type());
    super.build_phase(phase);
  endfunction
  virtual function void check_test();
    fifo_wr_item probe = fifo_wr_item::type_id::create("probe");
    if (probe.get_type_name() != "fifo_wr_corner_item")
      `uvm_error("FACT", "type override not applied")
  endfunction
endclass

class fifo_inst_override_test extends fifo_smoke_test;
  `FIFO_TEST_NEW(fifo_inst_override_test)
  function void build_phase(uvm_phase phase);
    fifo_wr_driver::type_id::set_inst_override(fifo_wr_slow_driver::get_type(), "env.wr_agt.drv", this);
    super.build_phase(phase);
  endfunction
  virtual function void check_test();     // slow driver: back-to-back must NOT happen
    if (env.wr_agt.drv.get_type_name() != "fifo_wr_slow_driver")
      `uvm_error("FACT", "instance override not applied")
    if (env.scb.b2b_writes != 0) `uvm_error("FACT", "slow driver produced back-to-back writes")
  endfunction
endclass

class fifo_invert_cb extends fifo_wr_driver_cb;
  `uvm_object_utils(fifo_invert_cb)
  int unsigned calls;
  function new(string name = "fifo_invert_cb"); super.new(name); endfunction
  virtual task pre_drive(fifo_wr_driver drv, fifo_wr_item tr);
    tr.data = ~tr.data;      // alters stimulus; scoreboard still checks what was driven
    calls++;
  endtask
endclass

class fifo_callback_test extends fifo_random_test;
  `FIFO_TEST_NEW(fifo_callback_test)
  fifo_invert_cb cb;
  function void connect_phase(uvm_phase phase);
    cb = fifo_invert_cb::type_id::create("cb");
    uvm_callbacks#(fifo_wr_driver, fifo_wr_driver_cb)::add(env.wr_agt.drv, cb);
  endfunction
  virtual function void check_test();
    if (cb.calls == 0) `uvm_error("CB", "callback never ran")
  endfunction
endclass

class fifo_rsp_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_rsp_test)
  `FIFO_VSEQ(fifo_rsp_vseq)
endclass

class fifo_arb_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_arb_test)
  `FIFO_VSEQ(fifo_arb_vseq)
  // Writes from a lock() or grab() sequence must not be interleaved.
  virtual function void check_test();
    bit [7:0] tags[2] = '{8'h33, 8'h44};
    foreach (tags[i]) begin
      int first = -1, last = -1, n = 0;
      foreach (env.scb.history[j])
        if (env.scb.history[j] == tags[i]) begin
          if (first < 0) first = j;
          last = j;
          n++;
        end
      if (n != 4 || last - first != 3)
        `uvm_error("ARB", $sformatf("tag 0x%02h: count=%0d first=%0d last=%0d", tags[i], n, first, last))
    end
  endfunction
endclass

// Passive read agent: monitor only, so 16 words stay in the FIFO.
class fifo_passive_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_passive_test)
  `FIFO_VSEQ(fifo_fill_only_vseq)
  virtual function void configure();
    cfg.rd_cfg.is_active = UVM_PASSIVE;
    cfg.expected_residual = 16;
  endfunction
  virtual function void check_test();
    if (env.rd_agt.drv != null) `uvm_error("PASSIVE", "passive agent built a driver")
  endfunction
endclass

class fifo_ral_test extends fifo_base_test;
  `FIFO_TEST_NEW(fifo_ral_test)
  `FIFO_VSEQ(fifo_ral_vseq)
endclass
