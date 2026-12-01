// Base for tests that use run-time phases: the inherited run_phase stimulus is disabled.
class fifo_phased_test extends fifo_base_test;
  `uvm_component_utils(fifo_phased_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task run_phase(uvm_phase phase); endtask
endclass

class fifo_reset_only_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_reset_only_vseq)
  function new(string name = "fifo_reset_only_vseq"); super.new(name); endfunction
  task body(); reset_dut(); endtask
endclass

class fifo_drain_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_drain_vseq)
  function new(string name = "fifo_drain_vseq"); super.new(name); endfunction
  task body(); drain(); endtask
endclass

class fifo_write_only_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_write_only_vseq)
  int unsigned n = 6;
  function new(string name = "fifo_write_only_vseq"); super.new(name); endfunction
  task body();
    writes(n, 1);
    repeat (4) @(posedge p_sequencer.wr_vif.clk);
  endtask
endclass
