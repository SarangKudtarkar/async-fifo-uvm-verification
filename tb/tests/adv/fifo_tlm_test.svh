// producer --put_port--> uvm_tlm_fifo (size 2) --get_port--> consumer --> write sequencer
class fifo_tlm_producer extends uvm_component;
  `uvm_component_utils(fifo_tlm_producer)
  uvm_blocking_put_port #(fifo_wr_item) put_port;
  int unsigned count = 12;
  bit [7:0] sent[$];
  function new(string name, uvm_component parent);
    super.new(name, parent);
    put_port = new("put_port", this);
  endfunction
  task main_phase(uvm_phase phase);
    phase.raise_objection(this);
    repeat (count) begin
      fifo_wr_item tr = fifo_wr_item::type_id::create("tlm_tr");
      if (!tr.randomize()) `uvm_fatal("RAND", "tlm item")
      sent.push_back(tr.data);
      put_port.put(tr);              // blocks while the TLM FIFO is full
    end
    phase.drop_objection(this);
  endtask
endclass

class fifo_tlm_consumer extends uvm_component;
  `uvm_component_utils(fifo_tlm_consumer)
  uvm_blocking_get_port #(fifo_wr_item) get_port;
  fifo_wr_sequencer sqr;
  int unsigned count = 12, received;
  function new(string name, uvm_component parent);
    super.new(name, parent);
    get_port = new("get_port", this);
  endfunction
  task main_phase(uvm_phase phase);
    phase.raise_objection(this);
    repeat (count) begin
      fifo_wr_item tr;
      fifo_wr_tagged_seq s = fifo_wr_tagged_seq::type_id::create("s");
      get_port.get(tr);
      received++;
      s.count = 1;
      s.tag = tr.data;
      s.start(sqr);
    end
    repeat (4) @(posedge wr_vif.clk);
    phase.drop_objection(this);
  endtask
  virtual fifo_wr_if wr_vif;
endclass

class fifo_tlm_test extends fifo_phased_test;
  `uvm_component_utils(fifo_tlm_test)
  fifo_tlm_producer producer;
  fifo_tlm_consumer consumer;
  uvm_tlm_fifo #(fifo_wr_item) link;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    producer = fifo_tlm_producer::type_id::create("producer", this);
    consumer = fifo_tlm_consumer::type_id::create("consumer", this);
    link = new("link", this, 2);
  endfunction

  function void connect_phase(uvm_phase phase);
    producer.put_port.connect(link.put_export);
    consumer.get_port.connect(link.get_export);
    consumer.sqr = env.wr_agt.sqr;
    consumer.wr_vif = cfg.wr_cfg.wr_vif;
  endfunction

  task reset_phase(uvm_phase phase);
    fifo_reset_only_vseq s = fifo_reset_only_vseq::type_id::create("rst_s");
    phase.raise_objection(this);
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  task shutdown_phase(uvm_phase phase);
    fifo_drain_vseq s = fifo_drain_vseq::type_id::create("drain_s");
    phase.raise_objection(this);
    phase.phase_done.set_drain_time(this, 200ns);
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  virtual function void check_test();
    if (consumer.received != 12 || producer.sent != env.scb.history)
      `uvm_error("TLM", "data lost or reordered between producer and DUT")
  endfunction
endclass
