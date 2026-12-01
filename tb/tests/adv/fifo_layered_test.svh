// Upper layer: packets.  Lower layer: FIFO words, retried while the FIFO is full.
class fifo_pkt_item extends uvm_sequence_item;
  `uvm_object_utils(fifo_pkt_item)
  rand bit [7:0] payload[];
  constraint c_len { payload.size() inside {[2:24]}; }
  function new(string name = "fifo_pkt_item"); super.new(name); endfunction
endclass

typedef uvm_sequencer #(fifo_pkt_item) fifo_pkt_sequencer;

class fifo_pkt_seq extends uvm_sequence #(fifo_pkt_item);
  `uvm_object_utils(fifo_pkt_seq)
  int unsigned num_pkts = 8;
  bit [7:0] sent[$];
  function new(string name = "fifo_pkt_seq"); super.new(name); endfunction
  task body();
    repeat (num_pkts) begin
      req = fifo_pkt_item::type_id::create("pkt");
      start_item(req);
      if (!req.randomize()) `uvm_fatal("RAND", "packet")
      foreach (req.payload[i]) sent.push_back(req.payload[i]);
      finish_item(req);
    end
  endtask
endclass

// Translation sequence: runs on the write sequencer, pulls from the packet sequencer.
class fifo_pkt2wr_seq extends uvm_sequence #(fifo_wr_item);
  `uvm_object_utils(fifo_pkt2wr_seq)
  fifo_pkt_sequencer up_sqr;
  int unsigned num_pkts, retries;
  function new(string name = "fifo_pkt2wr_seq"); super.new(name); endfunction
  task body();
    repeat (num_pkts) begin
      fifo_pkt_item pkt;
      up_sqr.get_next_item(pkt);
      foreach (pkt.payload[i]) begin
        bit [7:0] d = pkt.payload[i];
        bit done = 0;
        while (!done) begin
          req = fifo_wr_item::type_id::create("word");
          start_item(req);
          if (!req.randomize() with { en == 1; idle == 0; data == local::d; })
            `uvm_fatal("RAND", "word")
          req.need_rsp = 1;
          finish_item(req);
          get_response(rsp);
          done = rsp.accepted;
          if (!done) retries++;
        end
      end
      up_sqr.item_done();
    end
  endtask
endclass

class fifo_layered_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_layered_vseq)
  fifo_pkt_sequencer pkt_sqr;
  bit [7:0] sent[$];
  function new(string name = "fifo_layered_vseq"); super.new(name); endfunction
  task body();
    fifo_pkt_seq    up = fifo_pkt_seq::type_id::create("up");
    fifo_pkt2wr_seq tr = fifo_pkt2wr_seq::type_id::create("tr");
    bit done;
    reset_dut();
    tr.up_sqr = pkt_sqr;
    tr.num_pkts = up.num_pkts;
    fork
      begin
        fork
          tr.start(p_sequencer.wr_sqr, this);
          up.start(pkt_sqr, this);
        join
        done = 1;
      end
      while (!done) reads(4);
    join
    drain();
    sent = up.sent;
  endtask
endclass

class fifo_layered_test extends fifo_base_test;
  `uvm_component_utils(fifo_layered_test)
  fifo_pkt_sequencer pkt_sqr;
  fifo_layered_vseq  lseq;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    pkt_sqr = fifo_pkt_sequencer::type_id::create("pkt_sqr", this);
  endfunction

  virtual function fifo_base_vseq create_vseq();
    lseq = fifo_layered_vseq::type_id::create("lseq");
    lseq.pkt_sqr = pkt_sqr;
    return lseq;
  endfunction

  virtual function void check_test();
    if (lseq.sent.size() == 0 || lseq.sent != env.scb.history)
      `uvm_error("LAYER", $sformatf("payload bytes=%0d accepted=%0d or order differs",
        lseq.sent.size(), env.scb.history.size()))
  endfunction
endclass
