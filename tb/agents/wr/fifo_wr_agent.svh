typedef uvm_sequencer #(fifo_wr_item) fifo_wr_sequencer;

class fifo_wr_agent extends uvm_agent;
  `uvm_component_utils(fifo_wr_agent)
  fifo_agent_cfg    cfg;
  fifo_wr_driver    drv;
  fifo_wr_sequencer sqr;
  fifo_wr_monitor   mon;

  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(fifo_agent_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("NOCFG", "write agent config missing")
    is_active = cfg.is_active;
    mon = fifo_wr_monitor::type_id::create("mon", this);
    if (get_is_active() == UVM_ACTIVE) begin
      drv = fifo_wr_driver::type_id::create("drv", this);
      sqr = fifo_wr_sequencer::type_id::create("sqr", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    mon.vif = cfg.wr_vif;
    if (get_is_active() == UVM_ACTIVE) begin
      drv.vif = cfg.wr_vif;
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
  endfunction
endclass
