class fifo_vsequencer extends uvm_sequencer;
  `uvm_component_utils(fifo_vsequencer)
  fifo_wr_sequencer  wr_sqr;
  fifo_rd_sequencer  rd_sqr;
  fifo_rst_sequencer rst_sqr;
  virtual fifo_wr_if wr_vif;
  virtual fifo_rd_if rd_vif;
  fifo_reg_block     ral;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
endclass
