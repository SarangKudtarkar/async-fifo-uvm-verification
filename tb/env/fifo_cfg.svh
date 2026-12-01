class fifo_agent_cfg extends uvm_object;
  `uvm_object_utils(fifo_agent_cfg)
  uvm_active_passive_enum is_active = UVM_ACTIVE;
  virtual fifo_wr_if wr_vif;
  virtual fifo_rd_if rd_vif;
  function new(string name = "fifo_agent_cfg"); super.new(name); endfunction
endclass

class fifo_env_cfg extends uvm_object;
  `uvm_object_utils(fifo_env_cfg)
  fifo_agent_cfg wr_cfg, rd_cfg;
  bit has_coverage = 1;
  int unsigned expected_residual = 0;   // words left in the FIFO at end of test
  int unsigned min_writes = 1;
  function new(string name = "fifo_env_cfg"); super.new(name); endfunction
endclass
