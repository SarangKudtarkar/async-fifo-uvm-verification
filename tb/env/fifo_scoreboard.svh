`uvm_analysis_imp_decl(_wr)
`uvm_analysis_imp_decl(_rd)

class fifo_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(fifo_scoreboard)
  uvm_analysis_imp_wr #(fifo_wr_item, fifo_scoreboard) wr_imp;
  uvm_analysis_imp_rd #(fifo_rd_item, fifo_scoreboard) rd_imp;
  uvm_tlm_analysis_fifo #(fifo_rst_item) rst_fifo;
  fifo_env_cfg cfg;

  bit [7:0] model[$];
  bit [7:0] history[$];           // accepted write data, in order
  int unsigned writes, reads, mismatches, resets, b2b_writes;
  bit prev_wr_accept;
  int unsigned occ;

  covergroup occ_cg;
    option.per_instance = 1;
    cp_occ: coverpoint occ {
      bins empty = {0}; bins low = {[1:4]}; bins middle = {[5:11]};
      bins high = {[12:15]}; bins full = {16};
      illegal_bins over = {[17:$]};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    wr_imp = new("wr_imp", this);
    rd_imp = new("rd_imp", this);
    rst_fifo = new("rst_fifo", this);
    occ_cg = new();
  endfunction

  function void sample_occ();
    occ = model.size();
    occ_cg.sample();
  endfunction

  function void write_wr(fifo_wr_item t);
    if (t.accepted) begin
      model.push_back(t.data);
      history.push_back(t.data);
      writes++;
      if (prev_wr_accept) b2b_writes++;
      sample_occ();
    end
    prev_wr_accept = t.accepted;
  endfunction

  function void write_rd(fifo_rd_item t);
    bit [7:0] exp;
    if (!t.accepted) return;
    reads++;
    if (model.size() == 0) begin
      mismatches++;
      `uvm_error("SCB", "read accepted while reference model is empty")
      return;
    end
    exp = model.pop_front();
    if (exp !== t.data) begin
      mismatches++;
      `uvm_error("SCB", $sformatf("expected 0x%02h got 0x%02h", exp, t.data))
    end
    sample_occ();
  endfunction

  task run_phase(uvm_phase phase);
    fifo_rst_item r;
    forever begin
      rst_fifo.get(r);
      model.delete();
      prev_wr_accept = 0;
      resets++;
    end
  endtask

  function void check_phase(uvm_phase phase);
    if (model.size() != cfg.expected_residual)
      `uvm_error("SCB", $sformatf("residual=%0d expected=%0d", model.size(), cfg.expected_residual))
    if (writes < cfg.min_writes)
      `uvm_error("SCB", $sformatf("only %0d writes; test did not exercise the FIFO", writes))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("SCB", $sformatf("writes=%0d reads=%0d mismatches=%0d residual=%0d resets=%0d b2b_writes=%0d occ_cov=%0.1f%%",
      writes, reads, mismatches, model.size(), resets, b2b_writes, occ_cg.get_inst_coverage()), UVM_NONE)
  endfunction
endclass
