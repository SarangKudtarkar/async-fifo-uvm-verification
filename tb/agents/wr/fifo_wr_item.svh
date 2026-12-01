// Manual do_copy / do_compare / convert2string instead of field macros.
class fifo_wr_item extends uvm_sequence_item;
  `uvm_object_utils(fifo_wr_item)
  rand bit       en;
  rand bit [7:0] data;
  rand int unsigned idle;        // idle cycles before this item
  bit need_rsp;                  // sequence wants a response
  bit accepted, full;            // filled by driver (response) or monitor

  constraint c_en   { soft en dist {1 := 90, 0 := 10}; }
  constraint c_idle { soft idle dist {0 := 80, [1:3] := 20}; }
  constraint c_data { data dist {8'h00 := 5, 8'hFF := 5, 8'hAA := 5, 8'h55 := 5, [8'h01:8'hFE] :/ 80}; }

  function new(string name = "fifo_wr_item"); super.new(name); endfunction

  virtual function void do_copy(uvm_object rhs);
    fifo_wr_item t;
    if (!$cast(t, rhs)) `uvm_fatal("COPY", "type mismatch")
    super.do_copy(rhs);
    en = t.en; data = t.data; idle = t.idle; need_rsp = t.need_rsp;
    accepted = t.accepted; full = t.full;
  endfunction

  virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    fifo_wr_item t;
    if (!$cast(t, rhs)) return 0;
    return super.do_compare(rhs, comparer) && en == t.en && data == t.data;
  endfunction

  virtual function string convert2string();
    return $sformatf("en=%0b data=0x%02h idle=%0d accepted=%0b full=%0b", en, data, idle, accepted, full);
  endfunction
endclass

// Used by the factory TYPE override test.
class fifo_wr_corner_item extends fifo_wr_item;
  `uvm_object_utils(fifo_wr_corner_item)
  constraint c_corner { data inside {8'h00, 8'hFF, 8'hAA, 8'h55}; }
  function new(string name = "fifo_wr_corner_item"); super.new(name); endfunction
endclass
