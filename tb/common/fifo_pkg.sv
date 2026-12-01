package fifo_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "fifo_cfg.svh"
  `include "fifo_wr_item.svh"
  `include "fifo_wr_driver.svh"
  `include "fifo_wr_monitor.svh"
  `include "fifo_wr_agent.svh"
  `include "fifo_rd_agent.svh"
  `include "fifo_rst_agent.svh"
  `include "fifo_reg_agent.svh"
  `include "fifo_ral.svh"
  `include "fifo_scoreboard.svh"
  `include "fifo_coverage.svh"
  `include "fifo_vsequencer.svh"
  `include "fifo_env.svh"
  `include "fifo_base_seqs.svh"
  `include "fifo_vseqs.svh"
  `include "fifo_base_test.svh"
  `include "fifo_tests.svh"
  `include "adv/fifo_adv_tests.svh"
endpackage
