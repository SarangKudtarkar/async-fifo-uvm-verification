class fifo_wr_monitor extends uvm_monitor;
  `uvm_component_utils(fifo_wr_monitor)
  virtual fifo_wr_if vif;
  uvm_analysis_port #(fifo_wr_item) ap;
  uvm_event full_ev;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    full_ev = uvm_event_pool::get_global("fifo_full");
  endfunction

  task run_phase(uvm_phase phase);
    bit prev_full;
    forever begin
      fifo_wr_item tr;
      @(vif.mon_cb);
      if (!vif.rst_n) begin prev_full = 0; continue; end
      tr = fifo_wr_item::type_id::create("wr_obs");
      tr.en = vif.mon_cb.wr_en;
      tr.data = vif.mon_cb.wdata;
      tr.full = vif.mon_cb.full;
      tr.accepted = tr.en && !tr.full;
      if (tr.full && !prev_full) full_ev.trigger();
      prev_full = tr.full;
      if (tr.en && tr.full) `uvm_warning("WR_BLOCKED", "write requested while full")
      ap.write(tr);
    end
  endtask
endclass
