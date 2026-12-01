interface fifo_rd_if(input logic clk, input logic rst_n);
  logic       rd_en;
  logic [7:0] rdata;
  logic       empty;
  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output rd_en;
    input  empty;
  endclocking
  clocking mon_cb @(posedge clk);
    default input #1step;
    input rd_en, rdata, empty;
  endclocking
  modport DRV (clocking drv_cb, input clk, rst_n);
  modport MON (clocking mon_cb, input clk, rst_n);
endinterface
