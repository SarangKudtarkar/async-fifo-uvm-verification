interface fifo_reg_if(input logic clk, input logic rst_n);
  logic        valid, write;
  logic [3:0]  addr;
  logic [31:0] wdata, rdata;
  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output valid, write, addr, wdata;
    input  rdata;
  endclocking
  clocking mon_cb @(posedge clk);
    default input #1step;
    input valid, write, addr, wdata, rdata;
  endclocking
endinterface
