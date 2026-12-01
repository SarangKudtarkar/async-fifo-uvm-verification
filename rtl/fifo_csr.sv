// Small write-clock-domain register block, added so RAL has something real to model.
// 0x0 SCRATCH (RW)   0x4 STATUS (RO: [0] full, [1] empty)   0x8 WR_COUNT (RO)
module fifo_csr (
  input  logic        clk, rst_n,
  input  logic        valid, write,
  input  logic [3:0]  addr,
  input  logic [31:0] wdata,
  output logic [31:0] rdata,
  input  logic        full, empty_async, wr_accept
);
  logic [31:0] scratch, wr_count;
  logic empty_s1, empty_s2;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      scratch <= '0; wr_count <= '0; empty_s1 <= 1'b1; empty_s2 <= 1'b1;
    end else begin
      empty_s1 <= empty_async; empty_s2 <= empty_s1;
      if (wr_accept) wr_count <= wr_count + 32'd1;
      if (valid && write && addr == 4'h0) scratch <= wdata;
    end

  always_comb
    case (addr)
      4'h0:    rdata = scratch;
      4'h4:    rdata = {30'b0, empty_s2, full};
      4'h8:    rdata = wr_count;
      default: rdata = '0;
    endcase
endmodule
