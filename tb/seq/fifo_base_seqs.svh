class fifo_wr_seq extends uvm_sequence #(fifo_wr_item);
  `uvm_object_utils(fifo_wr_seq)
  int unsigned count = 16;
  bit burst;                      // every item enabled, no idle cycles
  function new(string name = "fifo_wr_seq"); super.new(name); endfunction
  virtual task body();
    repeat (count) begin
      req = fifo_wr_item::type_id::create("req");
      start_item(req);
      if (!req.randomize() with { local::burst -> (en == 1 && idle == 0); })
        `uvm_fatal("RAND", "write item")
      finish_item(req);
    end
  endtask
endclass

class fifo_rd_seq extends uvm_sequence #(fifo_rd_item);
  `uvm_object_utils(fifo_rd_seq)
  int unsigned count = 16;
  bit burst;
  function new(string name = "fifo_rd_seq"); super.new(name); endfunction
  virtual task body();
    repeat (count) begin
      req = fifo_rd_item::type_id::create("req");
      start_item(req);
      if (!req.randomize() with { local::burst -> (en == 1 && idle == 0); })
        `uvm_fatal("RAND", "read item")
      finish_item(req);
    end
  endtask
endclass

// Driver responses: send_request / get_response.
class fifo_wr_rsp_seq extends uvm_sequence #(fifo_wr_item);
  `uvm_object_utils(fifo_wr_rsp_seq)
  int unsigned accepted, rejected, count = 20;
  function new(string name = "fifo_wr_rsp_seq"); super.new(name); endfunction
  task body();
    repeat (count) begin
      req = fifo_wr_item::type_id::create("req");
      start_item(req);
      if (!req.randomize() with { en == 1; idle == 0; }) `uvm_fatal("RAND", "rsp item")
      req.need_rsp = 1;
      finish_item(req);
      get_response(rsp);
      if (rsp.accepted) accepted++; else rejected++;
    end
  endtask
endclass

// `uvm_do_with, plus optional lock() / grab(). Priority is given to start().
class fifo_wr_tagged_seq extends uvm_sequence #(fifo_wr_item);
  `uvm_object_utils(fifo_wr_tagged_seq)
  bit [7:0] tag;
  bit use_lock, use_grab;
  int unsigned count = 4;
  function new(string name = "fifo_wr_tagged_seq"); super.new(name); endfunction
  task body();
    if (use_lock) lock(m_sequencer);
    if (use_grab) grab(m_sequencer);
    repeat (count) begin
      `uvm_do_with(req, { en == 1; data == local::tag; idle == 0; })
    end
    if (use_lock) unlock(m_sequencer);
    if (use_grab) ungrab(m_sequencer);
  endtask
endclass

class fifo_rst_seq extends uvm_sequence #(fifo_rst_item);
  `uvm_object_utils(fifo_rst_seq)
  function new(string name = "fifo_rst_seq"); super.new(name); endfunction
  task body();
    req = fifo_rst_item::type_id::create("req");
    start_item(req);
    if (!req.randomize()) `uvm_fatal("RAND", "reset item")
    finish_item(req);
  endtask
endclass
