// Needs DPI (included with -uvm) and signal access (-access +rwc).
class fifo_ral_bkdr_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_ral_bkdr_vseq)
  function new(string name = "fifo_ral_bkdr_vseq"); super.new(name); endfunction

  task check_val(string what, uvm_status_e st, uvm_reg_data_t got, uvm_reg_data_t exp);
    if (st != UVM_IS_OK || got != exp)
      `uvm_error("BKDR", $sformatf("%s: status=%s got=0x%0h expected=0x%0h", what, st.name(), got, exp))
  endtask

  task body();
    uvm_status_e st;
    uvm_reg_data_t val;
    fifo_reg_block ral = p_sequencer.ral;
    reset_dut();
    ral.reset();

    // frontdoor write, backdoor peek
    ral.scratch.write(st, 32'hA5A5_1234, .parent(this));
    repeat (2) @(posedge p_sequencer.wr_vif.clk);
    ral.scratch.peek(st, val, .parent(this));
    check_val("peek after frontdoor write", st, val, 32'hA5A5_1234);

    // backdoor poke, frontdoor read
    @(negedge p_sequencer.wr_vif.clk);
    ral.scratch.poke(st, 32'h5A5A_8765, .parent(this));
    ral.scratch.read(st, val, .parent(this));
    check_val("frontdoor read after poke", st, val, 32'h5A5A_8765);

    // backdoor read through read()
    ral.scratch.read(st, val, .path(UVM_BACKDOOR), .parent(this));
    check_val("read(UVM_BACKDOOR)", st, val, 32'h5A5A_8765);

    // preload a read-only counter to reach rollover quickly
    @(negedge p_sequencer.wr_vif.clk);
    ral.wr_count.poke(st, 32'hFFFF_FFFE, .parent(this));
    writes(3, 1);
    repeat (4) @(posedge p_sequencer.wr_vif.clk);
    ral.wr_count.read(st, val, .parent(this));
    check_val("wr_count rollover", st, val, 32'h1);
    drain();
  endtask
endclass

class fifo_ral_backdoor_test extends fifo_base_test;
  `uvm_component_utils(fifo_ral_backdoor_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  virtual function fifo_base_vseq create_vseq();
    return fifo_ral_bkdr_vseq::type_id::create("vseq");
  endfunction
  function void connect_phase(uvm_phase phase);
    env.ral.add_hdl_path("tb_top.csr");
    env.ral.scratch.add_hdl_path_slice("scratch", 0, 32);
    env.ral.wr_count.add_hdl_path_slice("wr_count", 0, 32);
  endfunction
endclass
