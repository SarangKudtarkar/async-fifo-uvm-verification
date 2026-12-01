typedef class fifo_wr_driver;

class fifo_wr_driver_cb extends uvm_callback;
  `uvm_object_utils(fifo_wr_driver_cb)
  function new(string name = "fifo_wr_driver_cb"); super.new(name); endfunction
  virtual task pre_drive(fifo_wr_driver drv, fifo_wr_item tr); endtask
endclass

class fifo_wr_driver extends uvm_driver #(fifo_wr_item);
  `uvm_component_utils(fifo_wr_driver)
  `uvm_register_cb(fifo_wr_driver, fifo_wr_driver_cb)
  virtual fifo_wr_if vif;

  function new(string name, uvm_component parent); super.new(name, parent); endfunction

  virtual function int unsigned extra_idle(); return 0; endfunction

  // One loop iteration per clock, so consecutive items drive on consecutive cycles.
  virtual task run_phase(uvm_phase phase);
    fifo_wr_item tr, pend;
    int unsigned wait_left;
    bit loaded;
    vif.drv_cb.wr_en <= 0;
    vif.drv_cb.wdata <= '0;
    forever begin
      @(vif.drv_cb);
      if (pend != null) begin            // DUT has now sampled the previous item
        fifo_wr_item rsp;
        $cast(rsp, pend.clone());
        rsp.set_id_info(pend);
        rsp.accepted = vif.rst_n && pend.en && !vif.drv_cb.full;
        seq_item_port.put_response(rsp);
        pend = null;
      end
      if (!vif.rst_n) begin vif.drv_cb.wr_en <= 0; continue; end
      if (!loaded) begin
        seq_item_port.try_next_item(tr);
        if (tr == null) begin vif.drv_cb.wr_en <= 0; continue; end
        loaded = 1;
        wait_left = tr.idle + extra_idle();
      end
      if (wait_left > 0) begin wait_left--; vif.drv_cb.wr_en <= 0; continue; end
      `uvm_do_callbacks(fifo_wr_driver, fifo_wr_driver_cb, pre_drive(this, tr))
      vif.drv_cb.wr_en <= tr.en;
      vif.drv_cb.wdata <= tr.data;
      if (tr.need_rsp) pend = tr;
      loaded = 0;
      seq_item_port.item_done();
    end
  endtask
endclass

// Used by the factory INSTANCE override test.
class fifo_wr_slow_driver extends fifo_wr_driver;
  `uvm_component_utils(fifo_wr_slow_driver)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  virtual function int unsigned extra_idle(); return 2; endfunction
endclass
