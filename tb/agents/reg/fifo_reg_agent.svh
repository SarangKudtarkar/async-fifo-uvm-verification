class fifo_reg_item extends uvm_sequence_item;
  `uvm_object_utils(fifo_reg_item)
  rand bit        write;
  rand bit [3:0]  addr;
  rand bit [31:0] data;
  function new(string name = "fifo_reg_item"); super.new(name); endfunction
endclass

typedef uvm_sequencer #(fifo_reg_item) fifo_reg_sequencer;

class fifo_reg_driver extends uvm_driver #(fifo_reg_item);
  `uvm_component_utils(fifo_reg_driver)
  virtual fifo_reg_if vif;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task run_phase(uvm_phase phase);
    vif.drv_cb.valid <= 0;
    forever begin
      seq_item_port.get_next_item(req);
      wait (vif.rst_n === 1'b1);
      @(vif.drv_cb);
      vif.drv_cb.valid <= 1;
      vif.drv_cb.write <= req.write;
      vif.drv_cb.addr  <= req.addr;
      vif.drv_cb.wdata <= req.data;
      @(vif.drv_cb);                 // transfer edge; inputs show pre-edge values
      if (!req.write) req.data = vif.drv_cb.rdata;
      vif.drv_cb.valid <= 0;
      seq_item_port.item_done();
    end
  endtask
endclass

class fifo_reg_monitor extends uvm_monitor;
  `uvm_component_utils(fifo_reg_monitor)
  virtual fifo_reg_if vif;
  uvm_analysis_port #(fifo_reg_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction
  task run_phase(uvm_phase phase);
    forever begin
      fifo_reg_item tr;
      @(vif.mon_cb);
      if (vif.rst_n !== 1'b1 || vif.mon_cb.valid !== 1'b1) continue;
      tr = fifo_reg_item::type_id::create("reg_obs");
      tr.write = vif.mon_cb.write;
      tr.addr  = vif.mon_cb.addr;
      tr.data  = tr.write ? vif.mon_cb.wdata : vif.mon_cb.rdata;
      ap.write(tr);
    end
  endtask
endclass

class fifo_reg_agent extends uvm_agent;
  `uvm_component_utils(fifo_reg_agent)
  virtual fifo_reg_if vif;
  fifo_reg_driver    drv;
  fifo_reg_sequencer sqr;
  fifo_reg_monitor   mon;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual fifo_reg_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "register interface missing")
    drv = fifo_reg_driver::type_id::create("drv", this);
    sqr = fifo_reg_sequencer::type_id::create("sqr", this);
    mon = fifo_reg_monitor::type_id::create("mon", this);
  endfunction
  function void connect_phase(uvm_phase phase);
    drv.vif = vif;
    mon.vif = vif;
    drv.seq_item_port.connect(sqr.seq_item_export);
  endfunction
endclass
