class fifo_base_vseq extends uvm_sequence;
  `uvm_object_utils(fifo_base_vseq)
  `uvm_declare_p_sequencer(fifo_vsequencer)
  function new(string name = "fifo_base_vseq"); super.new(name); endfunction

  task reset_dut();
    fifo_rst_seq s = fifo_rst_seq::type_id::create("rst");
    s.start(p_sequencer.rst_sqr, this);
    repeat (5) @(posedge p_sequencer.rd_vif.clk);
  endtask

  task writes(int unsigned n, bit burst = 0);
    fifo_wr_seq s = fifo_wr_seq::type_id::create("wr");
    s.count = n; s.burst = burst;
    s.start(p_sequencer.wr_sqr, this);
  endtask

  task reads(int unsigned n, bit burst = 0);
    fifo_rd_seq s = fifo_rd_seq::type_id::create("rd");
    s.count = n; s.burst = burst;
    s.start(p_sequencer.rd_sqr, this);
  endtask

  // Read until empty, after the write pointer has crossed into the read domain.
  task drain();
    int unsigned guard = 0;
    repeat (8) @(posedge p_sequencer.rd_vif.clk);
    while (p_sequencer.rd_vif.empty !== 1'b1) begin
      reads(8, 1);
      repeat (4) @(posedge p_sequencer.rd_vif.clk);
      if (++guard > 100) `uvm_fatal("DRAIN", "FIFO never became empty")
    end
  endtask
endclass

class fifo_smoke_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_smoke_vseq)
  function new(string name = "fifo_smoke_vseq"); super.new(name); endfunction
  task body();
    reset_dut();
    writes(8, 1);
    drain();
  endtask
endclass

class fifo_full_empty_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_full_empty_vseq)
  function new(string name = "fifo_full_empty_vseq"); super.new(name); endfunction
  task body();
    uvm_event full_ev = uvm_event_pool::get_global("fifo_full");
    reset_dut();
    repeat (3) begin
      fork
        full_ev.wait_ptrigger();
        writes(24, 1);          // 16 accepted, the rest blocked
      join
      drain();
      reads(4, 1);              // underflow attempts
    end
  endtask
endclass

class fifo_random_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_random_vseq)
  int unsigned count = 600;
  function new(string name = "fifo_random_vseq"); super.new(name); endfunction
  task body();
    uvm_barrier start_line = new("start_line", 2);
    reset_dut();
    fork
      begin start_line.wait_for(); writes(count); end
      begin start_line.wait_for(); reads(count);  end
    join
    drain();
    // write-heavy, then read-heavy
    fork writes(100, 1); reads(30); join
    drain();
    fork writes(40); reads(150, 1); join
    drain();
  endtask
endclass

class fifo_reset_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_reset_vseq)
  function new(string name = "fifo_reset_vseq"); super.new(name); endfunction
  task body();
    reset_dut();
    repeat (4) begin
      fork
        writes(80);
        reads(60);
        begin
          repeat ($urandom_range(30, 10)) @(posedge p_sequencer.wr_vif.clk);
          reset_dut();
        end
      join
    end
    drain();
  endtask
endclass

class fifo_rsp_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_rsp_vseq)
  function new(string name = "fifo_rsp_vseq"); super.new(name); endfunction
  task body();
    fifo_wr_rsp_seq s = fifo_wr_rsp_seq::type_id::create("rsp");
    reset_dut();
    s.start(p_sequencer.wr_sqr, this);
    if (s.accepted != 16 || s.rejected != 4)
      `uvm_error("RSP", $sformatf("accepted=%0d rejected=%0d, expected 16/4", s.accepted, s.rejected))
    drain();
  endtask
endclass

class fifo_arb_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_arb_vseq)
  function new(string name = "fifo_arb_vseq"); super.new(name); endfunction
  task body();
    fifo_wr_tagged_seq lo = fifo_wr_tagged_seq::type_id::create("lo");
    fifo_wr_tagged_seq hi = fifo_wr_tagged_seq::type_id::create("hi");
    fifo_wr_tagged_seq lk = fifo_wr_tagged_seq::type_id::create("lk");
    fifo_wr_tagged_seq gb = fifo_wr_tagged_seq::type_id::create("gb");
    reset_dut();
    p_sequencer.wr_sqr.set_arbitration(SEQ_ARB_STRICT_FIFO);
    lo.tag = 8'h11; hi.tag = 8'h22; lk.tag = 8'h33; gb.tag = 8'h44;
    lk.use_lock = 1; gb.use_grab = 1;
    fork
      lo.start(p_sequencer.wr_sqr, this, 100);
      hi.start(p_sequencer.wr_sqr, this, 500);
      lk.start(p_sequencer.wr_sqr, this, 200);
      gb.start(p_sequencer.wr_sqr, this, 100);
    join
    drain();
  endtask
endclass

class fifo_fill_only_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_fill_only_vseq)
  function new(string name = "fifo_fill_only_vseq"); super.new(name); endfunction
  task body();
    reset_dut();
    writes(20, 1);
    repeat (4) @(posedge p_sequencer.wr_vif.clk);
    if (p_sequencer.wr_vif.full !== 1'b1) `uvm_error("FILL", "FIFO did not become full")
  endtask
endclass

class fifo_ral_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_ral_vseq)
  function new(string name = "fifo_ral_vseq"); super.new(name); endfunction

  task expect_reg(uvm_reg r, uvm_reg_data_t exp);
    uvm_status_e st;
    uvm_reg_data_t val;
    r.read(st, val, .parent(this));
    if (st != UVM_IS_OK || val != exp)
      `uvm_error("RAL", $sformatf("%s read 0x%0h expected 0x%0h", r.get_name(), val, exp))
  endtask

  task body();
    uvm_reg_hw_reset_seq hw_rst;
    uvm_status_e st;
    fifo_reg_block ral = p_sequencer.ral;
    reset_dut();
    ral.reset();
    hw_rst = uvm_reg_hw_reset_seq::type_id::create("hw_rst");   // built-in RAL test
    hw_rst.model = ral;
    hw_rst.start(null, this);
    repeat (5) begin
      uvm_reg_data_t v = $urandom();
      ral.scratch.write(st, v, .parent(this));
      ral.scratch.mirror(st, UVM_CHECK, .parent(this));
      expect_reg(ral.scratch, v);
    end
    writes(5, 1);
    repeat (8) @(posedge p_sequencer.wr_vif.clk);
    expect_reg(ral.wr_count, 5);
    expect_reg(ral.status, 0);
    drain();
    repeat (8) @(posedge p_sequencer.wr_vif.clk);
    expect_reg(ral.status, 2);
  endtask
endclass
