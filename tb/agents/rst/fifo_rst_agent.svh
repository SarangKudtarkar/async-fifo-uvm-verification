class fifo_rst_item extends uvm_sequence_item;
  `uvm_object_utils(fifo_rst_item)
  rand int unsigned cycles;
  constraint c_cycles { cycles inside {[3:8]}; }
  function new(string name = "fifo_rst_item"); super.new(name); endfunction
endclass

typedef uvm_sequencer #(fifo_rst_item) fifo_rst_sequencer;

class fifo_rst_driver extends uvm_driver #(fifo_rst_item);
  `uvm_component_utils(fifo_rst_driver)
  virtual fifo_rst_if vif;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task run_phase(uvm_phase phase);
    forever begin
      seq_item_port.get_next_item(req);
      @(negedge vif.clk); vif.rst_n <= 0;
      repeat (req.cycles) @(negedge vif.clk);
      vif.rst_n <= 1;
      seq_item_port.item_done();
    end
  endtask
endclass

class fifo_rst_monitor extends uvm_monitor;
  `uvm_component_utils(fifo_rst_monitor)
  virtual fifo_rst_if vif;
  uvm_analysis_port #(fifo_rst_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction
  task run_phase(uvm_phase phase);
    forever begin
      @(negedge vif.rst_n);
      ap.write(fifo_rst_item::type_id::create("rst_obs"));
    end
  endtask
endclass

class fifo_rst_agent extends uvm_agent;
  `uvm_component_utils(fifo_rst_agent)
  virtual fifo_rst_if vif;
  fifo_rst_driver    drv;
  fifo_rst_sequencer sqr;
  fifo_rst_monitor   mon;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual fifo_rst_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "reset interface missing")
    drv = fifo_rst_driver::type_id::create("drv", this);
    sqr = fifo_rst_sequencer::type_id::create("sqr", this);
    mon = fifo_rst_monitor::type_id::create("mon", this);
  endfunction
  function void connect_phase(uvm_phase phase);
    drv.vif = vif;
    mon.vif = vif;
    drv.seq_item_port.connect(sqr.seq_item_export);
  endfunction
endclass
