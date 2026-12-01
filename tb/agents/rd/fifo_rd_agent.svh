class fifo_rd_item extends uvm_sequence_item;
  `uvm_object_utils(fifo_rd_item)
  rand bit en;
  rand int unsigned idle;
  bit [7:0] data;
  bit empty, accepted;
  constraint c_en   { soft en dist {1 := 85, 0 := 15}; }
  constraint c_idle { soft idle dist {0 := 80, [1:3] := 20}; }
  function new(string name = "fifo_rd_item"); super.new(name); endfunction
  virtual function string convert2string();
    return $sformatf("en=%0b data=0x%02h empty=%0b accepted=%0b", en, data, empty, accepted);
  endfunction
endclass

typedef uvm_sequencer #(fifo_rd_item) fifo_rd_sequencer;

class fifo_rd_driver extends uvm_driver #(fifo_rd_item);
  `uvm_component_utils(fifo_rd_driver)
  virtual fifo_rd_if vif;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  task run_phase(uvm_phase phase);
    fifo_rd_item tr;
    int unsigned wait_left;
    bit loaded;
    vif.drv_cb.rd_en <= 0;
    forever begin
      @(vif.drv_cb);
      if (!vif.rst_n) begin vif.drv_cb.rd_en <= 0; continue; end
      if (!loaded) begin
        seq_item_port.try_next_item(tr);
        if (tr == null) begin vif.drv_cb.rd_en <= 0; continue; end
        loaded = 1;
        wait_left = tr.idle;
      end
      if (wait_left > 0) begin wait_left--; vif.drv_cb.rd_en <= 0; continue; end
      vif.drv_cb.rd_en <= tr.en;
      loaded = 0;
      seq_item_port.item_done();
    end
  endtask
endclass

class fifo_rd_monitor extends uvm_monitor;
  `uvm_component_utils(fifo_rd_monitor)
  virtual fifo_rd_if vif;
  uvm_analysis_port #(fifo_rd_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      fifo_rd_item tr;
      @(vif.mon_cb);
      if (!vif.rst_n) continue;
      tr = fifo_rd_item::type_id::create("rd_obs");
      tr.en = vif.mon_cb.rd_en;
      tr.data = vif.mon_cb.rdata;
      tr.empty = vif.mon_cb.empty;
      tr.accepted = tr.en && !tr.empty;
      ap.write(tr);
    end
  endtask
endclass

class fifo_rd_agent extends uvm_agent;
  `uvm_component_utils(fifo_rd_agent)
  fifo_agent_cfg    cfg;
  fifo_rd_driver    drv;
  fifo_rd_sequencer sqr;
  fifo_rd_monitor   mon;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(fifo_agent_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("NOCFG", "read agent config missing")
    is_active = cfg.is_active;
    mon = fifo_rd_monitor::type_id::create("mon", this);
    if (get_is_active() == UVM_ACTIVE) begin
      drv = fifo_rd_driver::type_id::create("drv", this);
      sqr = fifo_rd_sequencer::type_id::create("sqr", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    mon.vif = cfg.rd_vif;
    if (get_is_active() == UVM_ACTIVE) begin
      drv.vif = cfg.rd_vif;
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
  endfunction
endclass
