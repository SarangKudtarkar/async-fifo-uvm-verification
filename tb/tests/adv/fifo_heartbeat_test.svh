// Each watcher "beats" only on an accepted transfer, so a stall on either side is fatal.
// +HB_STALL_READS stops read traffic to prove that the heartbeat fires (run must FAIL).
class fifo_wr_beat extends uvm_subscriber #(fifo_wr_item);
  `uvm_component_utils(fifo_wr_beat)
  uvm_callbacks_objection hb_obj;
  int unsigned beats;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  virtual function void write(fifo_wr_item t);
    if (t.accepted) begin beats++; hb_obj.raise_objection(this); end
  endfunction
endclass

class fifo_rd_beat extends uvm_subscriber #(fifo_rd_item);
  `uvm_component_utils(fifo_rd_beat)
  uvm_callbacks_objection hb_obj;
  int unsigned beats;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  virtual function void write(fifo_rd_item t);
    if (t.accepted) begin beats++; hb_obj.raise_objection(this); end
  endfunction
endclass

class fifo_hb_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_hb_vseq)
  uvm_event hb_event;
  int unsigned windows;
  uvm_heartbeat hb;
  uvm_component watched[$];
  function new(string name = "fifo_hb_vseq"); super.new(name); endfunction
  task body();
    bit stall = $test$plusargs("HB_STALL_READS");
    reset_dut();
    fork
      writes(1500);
      if (!stall) reads(1100);
      begin
        #500ns;
        hb.set_heartbeat(hb_event, watched);   // starts monitoring
        #1ns;
        hb_event.trigger();                    // opens the first window
        repeat (5) begin
          #1us;
          hb_event.trigger();                  // checks the window just ended
          windows++;
        end
        #1ns;
        hb.stop();
      end
    join
    drain();
  endtask
endclass

class fifo_heartbeat_test extends fifo_base_test;
  `uvm_component_utils(fifo_heartbeat_test)
  fifo_wr_beat wr_beat;
  fifo_rd_beat rd_beat;
  uvm_callbacks_objection hb_obj;
  fifo_hb_vseq hseq;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    wr_beat = fifo_wr_beat::type_id::create("wr_beat", this);
    rd_beat = fifo_rd_beat::type_id::create("rd_beat", this);
    hb_obj = new("hb_obj");
    wr_beat.hb_obj = hb_obj;
    rd_beat.hb_obj = hb_obj;
  endfunction

  function void connect_phase(uvm_phase phase);
    env.wr_agt.mon.ap.connect(wr_beat.analysis_export);
    env.rd_agt.mon.ap.connect(rd_beat.analysis_export);
  endfunction

  virtual function fifo_base_vseq create_vseq();
    hseq = fifo_hb_vseq::type_id::create("hseq");
    hseq.hb = new("hb", this, hb_obj);
    void'(hseq.hb.set_mode(UVM_ALL_ACTIVE));
    hseq.hb_event = new("hb_event");
    hseq.watched.push_back(wr_beat);
    hseq.watched.push_back(rd_beat);
    return hseq;
  endfunction

  virtual function void check_test();
    if (hseq.windows != 5 || wr_beat.beats == 0 || rd_beat.beats == 0)
      `uvm_error("HB", "heartbeat windows or beats missing")
  endfunction
endclass
