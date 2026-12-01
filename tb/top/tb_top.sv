`timescale 1ns/1ps
module tb_top;
  import uvm_pkg::*;
  import fifo_pkg::*;

  logic wr_clk = 0, rd_clk = 0;
  int wr_half = 5, rd_half = 7;
  initial begin
    void'($value$plusargs("WR_HALF=%d", wr_half));
    void'($value$plusargs("RD_HALF=%d", rd_half));
    fork
      forever #(wr_half) wr_clk = ~wr_clk;
      forever #(rd_half) rd_clk = ~rd_clk;
    join
  end

  fifo_rst_if rst_if(wr_clk);
  fifo_wr_if  wr_if(wr_clk, rst_if.rst_n);
  fifo_rd_if  rd_if(rd_clk, rst_if.rst_n);
  fifo_reg_if reg_if(wr_clk, rst_if.rst_n);

  async_fifo #(.DATA_WIDTH(8), .ADDR_WIDTH(4)) dut (
    .wr_clk(wr_clk), .rd_clk(rd_clk), .rst_n(rst_if.rst_n),
    .wr_en(wr_if.wr_en), .wdata(wr_if.wdata), .full(wr_if.full),
    .rd_en(rd_if.rd_en), .rdata(rd_if.rdata), .empty(rd_if.empty));

  fifo_csr csr (
    .clk(wr_clk), .rst_n(rst_if.rst_n),
    .valid(reg_if.valid), .write(reg_if.write), .addr(reg_if.addr),
    .wdata(reg_if.wdata), .rdata(reg_if.rdata),
    .full(wr_if.full), .empty_async(rd_if.empty),
    .wr_accept(wr_if.wr_en && !wr_if.full));

  bind async_fifo fifo_sva #(.AW(ADDR_WIDTH)) u_sva (.*);

  initial begin
    rst_if.rst_n = 0;
    wr_if.wr_en = 0; wr_if.wdata = '0;
    rd_if.rd_en = 0;
    reg_if.valid = 0; reg_if.write = 0; reg_if.addr = '0; reg_if.wdata = '0;
  end

  initial begin
    uvm_config_db#(virtual fifo_wr_if)::set(null, "uvm_test_top", "wr_vif", wr_if);
    uvm_config_db#(virtual fifo_rd_if)::set(null, "uvm_test_top", "rd_vif", rd_if);
    uvm_config_db#(virtual fifo_rst_if)::set(null, "uvm_test_top.env.rst_agt", "vif", rst_if);
    uvm_config_db#(virtual fifo_reg_if)::set(null, "uvm_test_top.env.reg_agt", "vif", reg_if);
    run_test();
  end

  initial begin
    #2ms;
    $fatal(1, "watchdog timeout");
  end
endmodule
