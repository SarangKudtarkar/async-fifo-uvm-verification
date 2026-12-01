interface fifo_wr_if(input logic clk, input logic rst_n);
  logic       wr_en;
  logic [7:0] wdata;
  logic       full;
  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output wr_en, wdata;
    input  full;
  endclocking
  clocking mon_cb @(posedge clk);
    default input #1step;
    input wr_en, wdata, full;
  endclocking
  modport DRV (clocking drv_cb, input clk, rst_n);
  modport MON (clocking mon_cb, input clk, rst_n);
endinterface
