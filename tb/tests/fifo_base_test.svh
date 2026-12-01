class fifo_base_test extends uvm_test;
  `uvm_component_utils(fifo_base_test)
  fifo_env     env;
  fifo_env_cfg cfg;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  virtual function void configure(); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg = fifo_env_cfg::type_id::create("cfg");
    cfg.wr_cfg = fifo_agent_cfg::type_id::create("wr_cfg");
    cfg.rd_cfg = fifo_agent_cfg::type_id::create("rd_cfg");
    if (!uvm_config_db#(virtual fifo_wr_if)::get(this, "", "wr_vif", cfg.wr_cfg.wr_vif))
      `uvm_fatal("NOVIF", "wr_vif")
    if (!uvm_config_db#(virtual fifo_rd_if)::get(this, "", "rd_vif", cfg.rd_cfg.rd_vif))
      `uvm_fatal("NOVIF", "rd_vif")
    configure();
    uvm_config_db#(fifo_env_cfg)::set(this, "env", "cfg", cfg);
    env = fifo_env::type_id::create("env", this);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    uvm_top.print_topology();
    uvm_factory::get().print();
  endfunction

  virtual function fifo_base_vseq create_vseq();
    return fifo_smoke_vseq::type_id::create("vseq");
  endfunction

  virtual function void check_test(); endfunction

  task run_phase(uvm_phase phase);
    fifo_base_vseq vseq = create_vseq();
    phase.raise_objection(this);
    phase.phase_done.set_drain_time(this, 200ns);
    vseq.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  function void check_phase(uvm_phase phase);
    check_test();
  endfunction

  function void final_phase(uvm_phase phase);
    `uvm_info("TEST", "TEST_DONE", UVM_NONE)
  endfunction
endclass
