// main (pass 1) leaves data in the FIFO and jumps back to reset; pass 2 finishes normally.
class fifo_phase_jump_test extends fifo_phased_test;
  `uvm_component_utils(fifo_phase_jump_test)
  int unsigned reset_runs, main_runs;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  task reset_phase(uvm_phase phase);
    fifo_reset_only_vseq s = fifo_reset_only_vseq::type_id::create("rst_s");
    phase.raise_objection(this);
    reset_runs++;
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  task main_phase(uvm_phase phase);
    fifo_write_only_vseq s = fifo_write_only_vseq::type_id::create("main_s");
    phase.raise_objection(this);
    main_runs++;
    s.start(env.vsqr);          // all sequences have finished before any jump
    if (main_runs == 1) begin
      `uvm_info("JUMP", "jumping back to reset_phase", UVM_LOW)
      phase.jump(uvm_reset_phase::get());
    end
    else phase.drop_objection(this);
  endtask

  task shutdown_phase(uvm_phase phase);
    fifo_drain_vseq s = fifo_drain_vseq::type_id::create("drain_s");
    phase.raise_objection(this);
    phase.phase_done.set_drain_time(this, 200ns);
    s.start(env.vsqr);
    phase.drop_objection(this);
  endtask

  virtual function void check_test();
    if (reset_runs != 2 || main_runs != 2)
      `uvm_error("JUMP", $sformatf("reset_runs=%0d main_runs=%0d, expected 2/2", reset_runs, main_runs))
    if (env.scb.writes != 12 || env.scb.reads != 6)    // first 6 words flushed by reset
      `uvm_error("JUMP", $sformatf("writes=%0d reads=%0d, expected 12/6", env.scb.writes, env.scb.reads))
  endfunction
endclass
