class fifo_env extends uvm_env;
  `uvm_component_utils(fifo_env)
  fifo_env_cfg     cfg;
  fifo_wr_agent    wr_agt;
  fifo_rd_agent    rd_agt;
  fifo_rst_agent   rst_agt;
  fifo_reg_agent   reg_agt;
  fifo_scoreboard  scb;
  fifo_wr_coverage wr_cov;
  fifo_rd_coverage rd_cov;
  fifo_vsequencer  vsqr;
  fifo_reg_block   ral;
  fifo_reg_adapter adapter;
  uvm_reg_predictor #(fifo_reg_item) predictor;

  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(fifo_env_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("NOCFG", "env config missing")
    uvm_config_db#(fifo_agent_cfg)::set(this, "wr_agt", "cfg", cfg.wr_cfg);
    uvm_config_db#(fifo_agent_cfg)::set(this, "rd_agt", "cfg", cfg.rd_cfg);
    wr_agt  = fifo_wr_agent::type_id::create("wr_agt", this);
    rd_agt  = fifo_rd_agent::type_id::create("rd_agt", this);
    rst_agt = fifo_rst_agent::type_id::create("rst_agt", this);
    reg_agt = fifo_reg_agent::type_id::create("reg_agt", this);
    scb     = fifo_scoreboard::type_id::create("scb", this);
    vsqr    = fifo_vsequencer::type_id::create("vsqr", this);
    if (cfg.has_coverage) begin
      wr_cov = fifo_wr_coverage::type_id::create("wr_cov", this);
      rd_cov = fifo_rd_coverage::type_id::create("rd_cov", this);
    end
    ral = fifo_reg_block::type_id::create("ral");
    ral.build();
    ral.reset();
    adapter = fifo_reg_adapter::type_id::create("adapter");
    predictor = uvm_reg_predictor#(fifo_reg_item)::type_id::create("predictor", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    scb.cfg = cfg;
    wr_agt.mon.ap.connect(scb.wr_imp);
    rd_agt.mon.ap.connect(scb.rd_imp);
    rst_agt.mon.ap.connect(scb.rst_fifo.analysis_export);
    if (cfg.has_coverage) begin
      wr_agt.mon.ap.connect(wr_cov.analysis_export);
      rd_agt.mon.ap.connect(rd_cov.analysis_export);
    end
    if (wr_agt.get_is_active() == UVM_ACTIVE) vsqr.wr_sqr = wr_agt.sqr;
    if (rd_agt.get_is_active() == UVM_ACTIVE) vsqr.rd_sqr = rd_agt.sqr;
    vsqr.rst_sqr = rst_agt.sqr;
    vsqr.wr_vif = cfg.wr_cfg.wr_vif;
    vsqr.rd_vif = cfg.rd_cfg.rd_vif;
    vsqr.ral = ral;
    ral.default_map.set_sequencer(reg_agt.sqr, adapter);
    ral.default_map.set_auto_predict(0);      // explicit prediction
    predictor.map = ral.default_map;
    predictor.adapter = adapter;
    reg_agt.mon.ap.connect(predictor.bus_in);
  endfunction
endclass
