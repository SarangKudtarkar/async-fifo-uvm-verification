class fifo_reg32 extends uvm_reg;
  `uvm_object_utils(fifo_reg32)
  uvm_reg_field value;
  function new(string name = "fifo_reg32"); super.new(name, 32, UVM_NO_COVERAGE); endfunction
  function void build(string access, bit is_volatile, uvm_reg_data_t rst);
    value = uvm_reg_field::type_id::create("value");
    value.configure(this, 32, 0, access, is_volatile, rst, 1, 0, 1);
  endfunction
endclass

class fifo_reg_block extends uvm_reg_block;
  `uvm_object_utils(fifo_reg_block)
  fifo_reg32 scratch, status, wr_count;
  function new(string name = "fifo_reg_block"); super.new(name, UVM_NO_COVERAGE); endfunction

  function fifo_reg32 add(string n, int ofs, string acc, bit vol, uvm_reg_data_t rst);
    fifo_reg32 r = fifo_reg32::type_id::create(n);
    r.configure(this);
    r.build(acc, vol, rst);
    default_map.add_reg(r, ofs, (acc == "RO") ? "RO" : "RW");
    return r;
  endfunction

  function void build();
    default_map = create_map("map", 0, 4, UVM_LITTLE_ENDIAN);
    scratch  = add("scratch",  'h0, "RW", 0, 32'h0);
    status   = add("status",   'h4, "RO", 1, 32'h2);
    wr_count = add("wr_count", 'h8, "RO", 1, 32'h0);
    lock_model();
  endfunction
endclass

class fifo_reg_adapter extends uvm_reg_adapter;
  `uvm_object_utils(fifo_reg_adapter)
  function new(string name = "fifo_reg_adapter");
    super.new(name);
    supports_byte_enable = 0;
    provides_responses = 0;
  endfunction
  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    fifo_reg_item t = fifo_reg_item::type_id::create("bus");
    t.write = (rw.kind == UVM_WRITE);
    t.addr = rw.addr[3:0];
    t.data = rw.data[31:0];
    return t;
  endfunction
  virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
    fifo_reg_item t;
    if (!$cast(t, bus_item)) `uvm_fatal("ADAPT", "wrong bus item")
    rw.kind = t.write ? UVM_WRITE : UVM_READ;
    rw.addr = t.addr;
    rw.data = t.data;
    rw.status = UVM_IS_OK;
  endfunction
endclass
