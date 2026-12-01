module async_fifo #(parameter int DATA_WIDTH = 8, parameter int ADDR_WIDTH = 4) (
  input  logic                  wr_clk, rd_clk, rst_n,
  input  logic                  wr_en,
  input  logic [DATA_WIDTH-1:0] wdata,
  output logic                  full,
  input  logic                  rd_en,
  output logic [DATA_WIDTH-1:0] rdata,
  output logic                  empty
);
  logic [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];
  logic [ADDR_WIDTH:0] wbin, wgray, rbin, rgray;
  logic [ADDR_WIDTH:0] wbin_next, wgray_next, rbin_next, rgray_next;
  (* ASYNC_REG = "TRUE" *) logic [ADDR_WIDTH:0] rgray_w1, rgray_w2, wgray_r1, wgray_r2;

  initial if (ADDR_WIDTH < 2) $fatal(1, "ADDR_WIDTH must be >= 2");

  always_comb begin
    wbin_next  = wbin + (ADDR_WIDTH+1)'(wr_en && !full);
    rbin_next  = rbin + (ADDR_WIDTH+1)'(rd_en && !empty);
    wgray_next = (wbin_next >> 1) ^ wbin_next;
    rgray_next = (rbin_next >> 1) ^ rbin_next;
  end

  always_ff @(posedge wr_clk or negedge rst_n)
    if (!rst_n) begin
      wbin <= '0; wgray <= '0; full <= 1'b0;
    end else begin
      wbin <= wbin_next; wgray <= wgray_next;
      full <= (wgray_next == {~rgray_w2[ADDR_WIDTH:ADDR_WIDTH-1], rgray_w2[ADDR_WIDTH-2:0]});
    end

  always_ff @(posedge wr_clk)
    if (rst_n && wr_en && !full) mem[wbin[ADDR_WIDTH-1:0]] <= wdata;

  always_ff @(posedge rd_clk or negedge rst_n)
    if (!rst_n) begin
      rbin <= '0; rgray <= '0; empty <= 1'b1;
    end else begin
      rbin <= rbin_next; rgray <= rgray_next;
      empty <= (rgray_next == wgray_r2);
    end

  always_ff @(posedge wr_clk or negedge rst_n)
    if (!rst_n) {rgray_w2, rgray_w1} <= '0;
    else        {rgray_w2, rgray_w1} <= {rgray_w1, rgray};

  always_ff @(posedge rd_clk or negedge rst_n)
    if (!rst_n) {wgray_r2, wgray_r1} <= '0;
    else        {wgray_r2, wgray_r1} <= {wgray_r1, wgray};

  assign rdata = mem[rbin[ADDR_WIDTH-1:0]];
endmodule
