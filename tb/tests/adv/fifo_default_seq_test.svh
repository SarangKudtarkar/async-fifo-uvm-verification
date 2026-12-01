// UVM 1.1d: a default sequence uses starting_phase for its objection.
class fifo_default_vseq extends fifo_base_vseq;
  `uvm_object_utils(fifo_default_vseq)
  function new(string name = "fifo_default_vseq"); super.new(name); endfunction
  task body();
    if (starting_phase != null) starting_phase.raise_objection(this);
    reset_dut();
    writes(10, 1);
    drain();
    if (starting_phase != null) starting_phase.drop_objection(this);
  endtask
endclass

class fifo_default_seq_test extends fifo_phased_test;
  `uvm_component_utils(fifo_default_seq_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    uvm_config_db#(uvm_object_wrapper)::set(this, "env.vsqr.main_phase",
      "default_sequence", fifo_default_vseq::type_id::get());
  endfunction

  virtual function void check_test();   // nothing calls start(), so writes prove it ran
    if (env.scb.writes != 10) `uvm_error("DEFSEQ", "default_sequence did not run")
  endfunction
endclass
