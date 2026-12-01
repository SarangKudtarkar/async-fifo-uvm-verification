// Separate uvm_subscriber per clock domain: no shared sampling variables.
class fifo_wr_coverage extends uvm_subscriber #(fifo_wr_item);
  `uvm_component_utils(fifo_wr_coverage)
  fifo_wr_item tr;
  covergroup cg;
    option.per_instance = 1;
    cp_en:   coverpoint tr.en;
    cp_full: coverpoint tr.full;
    x_req_full: cross cp_en, cp_full;
    cp_b2b:  coverpoint tr.accepted { bins burst = (1 => 1 => 1 => 1); }
    cp_data: coverpoint tr.data iff (tr.accepted) {
      bins zero = {8'h00}; bins ones = {8'hFF}; bins aa = {8'hAA}; bins five = {8'h55};
      bins other = {[8'h01:8'h54], [8'h56:8'hA9], [8'hAB:8'hFE]};
    }
  endgroup
  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new();
  endfunction
  virtual function void write(fifo_wr_item t);
    tr = t;
    cg.sample();
  endfunction
  function void report_phase(uvm_phase phase);
    `uvm_info("WCOV", $sformatf("write coverage %0.1f%%", cg.get_inst_coverage()), UVM_NONE)
  endfunction
endclass

class fifo_rd_coverage extends uvm_subscriber #(fifo_rd_item);
  `uvm_component_utils(fifo_rd_coverage)
  fifo_rd_item tr;
  covergroup cg;
    option.per_instance = 1;
    cp_en:    coverpoint tr.en;
    cp_empty: coverpoint tr.empty;
    x_req_empty: cross cp_en, cp_empty;
    cp_b2b:   coverpoint tr.accepted { bins burst = (1 => 1 => 1 => 1); }
  endgroup
  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new();
  endfunction
  virtual function void write(fifo_rd_item t);
    tr = t;
    cg.sample();
  endfunction
  function void report_phase(uvm_phase phase);
    `uvm_info("RCOV", $sformatf("read coverage %0.1f%%", cg.get_inst_coverage()), UVM_NONE)
  endfunction
endclass
