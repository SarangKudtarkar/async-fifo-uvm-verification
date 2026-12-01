// Bound into the DUT. Failures go through uvm_error, so they reach the UVM error count.
module fifo_sva #(parameter int AW = 4) (
  input logic wr_clk, rd_clk, rst_n, wr_en, rd_en, full, empty,
  input logic [AW:0] wbin, rbin, wgray, rgray
);
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  bit break_assert;
  initial break_assert = $test$plusargs("BREAK_ASSERT");

  a_wgray: assert property (@(posedge wr_clk) disable iff (!rst_n)
      $past(rst_n) |-> $onehot0(wgray ^ $past(wgray)))
    else `uvm_error("SVA", "write Gray pointer changed by more than one bit")
  a_rgray: assert property (@(posedge rd_clk) disable iff (!rst_n)
      $past(rst_n) |-> $onehot0(rgray ^ $past(rgray)))
    else `uvm_error("SVA", "read Gray pointer changed by more than one bit")
  a_full_hold: assert property (@(posedge wr_clk) disable iff (!rst_n)
      (wr_en && full) |=> $stable(wbin))
    else `uvm_error("SVA", "write pointer advanced while full")
  a_empty_hold: assert property (@(posedge rd_clk) disable iff (!rst_n)
      (rd_en && empty) |=> $stable(rbin))
    else `uvm_error("SVA", "read pointer advanced while empty")
  // Deliberately false; proves the regression catches assertion failures.
  a_selfcheck: assert property (@(posedge wr_clk) disable iff (!rst_n || !break_assert)
      !wr_en)
    else `uvm_error("SVA", "intentional self-check failure")

  c_full:  cover property (@(posedge wr_clk) disable iff (!rst_n) $rose(full));
  c_empty: cover property (@(posedge rd_clk) disable iff (!rst_n) $rose(empty));
endmodule
