class fifo_runtime_phase_test extends fifo_phased_test;
  `uvm_component_utils(fifo_runtime_phase_test)
  string order;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  task reset_phase(uvm_phase phase);
    fifo_reset_only_vseq s = fifo_reset_only_vseq::type_id::create("rst_s");
    phase.raise_objection(this);
    order = {order, "R"};
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  task configure_phase(uvm_phase phase);
    uvm_status_e st;
    uvm_reg_data_t val;
    phase.raise_objection(this);
    order = {order, "C"};
    env.ral.reset();
    env.ral.scratch.write(st, 32'hC0F1_600D);
    env.ral.scratch.read(st, val);
    if (val != 32'hC0F1_600D) `uvm_error("PHASE", "configure_phase register readback failed")
    phase.drop_objection(this);
  endtask

  task main_phase(uvm_phase phase);
    fifo_write_only_vseq s = fifo_write_only_vseq::type_id::create("main_s");
    phase.raise_objection(this);
    order = {order, "M"};
    s.n = 10;
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  task shutdown_phase(uvm_phase phase);
    fifo_drain_vseq s = fifo_drain_vseq::type_id::create("drain_s");
    phase.raise_objection(this);
    order = {order, "S"};
    phase.phase_done.set_drain_time(this, 200ns);
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  virtual function void check_test();
    if (order != "RCMS") `uvm_error("PHASE", {"unexpected phase order: ", order})
    if (env.scb.writes != 10 || env.scb.reads != 10) `uvm_error("PHASE", "expected 10 writes and 10 reads")
  endfunction
endclass
