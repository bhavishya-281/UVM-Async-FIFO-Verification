package fifo_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  `uvm_analysis_imp_decl(_wr)
  `uvm_analysis_imp_decl(_rd)

  class fifo_item extends uvm_sequence_item;
    rand bit enable;
    rand logic [7:0] data;
    bit blocked;
    constraint traffic { enable dist {1:=75,0:=25}; }
    `uvm_object_utils(fifo_item)
    function new(string name="fifo_item"); super.new(name); endfunction
  endclass

  class fifo_seq extends uvm_sequence #(fifo_item);
    `uvm_object_utils(fifo_seq)
    int cycles=64;
    int force_enable=-1;
    function new(string name="fifo_seq"); super.new(name); endfunction
    task body();
      fifo_item t;
      repeat(cycles) begin
        t=fifo_item::type_id::create("t");
        start_item(t);
        if(!t.randomize()) `uvm_fatal("RAND","randomization failed")
        if(force_enable>=0) t.enable=bit'(force_enable);
        finish_item(t);
      end
    endtask
  endclass

  class fifo_driver extends uvm_driver #(fifo_item);
    `uvm_component_utils(fifo_driver)
    virtual fifo_if vif;
    bit writer;
    function new(string n,uvm_component p); super.new(n,p); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if(!uvm_config_db#(virtual fifo_if)::get(this,"","vif",vif)) `uvm_fatal("CFG","no interface")
      if(!uvm_config_db#(bit)::get(this,"","writer",writer)) `uvm_fatal("CFG","no direction")
    endfunction
    task run_phase(uvm_phase phase);
      fifo_item t;
      if(writer) begin
        vif.w_en=0; wait(vif.wrst_n);
        forever begin
          @(negedge vif.wclk);
          seq_item_port.try_next_item(t);
          if(t==null) vif.w_en=0;
          else begin
            vif.w_en=t.enable; vif.wdata=t.data;
            @(posedge vif.wclk);
            seq_item_port.item_done();
          end
        end
      end else begin
        vif.r_en=0; wait(vif.rrst_n);
        forever begin
          @(negedge vif.rclk);
          seq_item_port.try_next_item(t);
          if(t==null) vif.r_en=0;
          else begin
            vif.r_en=t.enable;
            @(posedge vif.rclk);
            seq_item_port.item_done();
          end
        end
      end
    endtask
  endclass

  class fifo_monitor extends uvm_monitor;
    `uvm_component_utils(fifo_monitor)
    virtual fifo_if vif;
    bit writer;
    uvm_analysis_port #(fifo_item) ap;
    function new(string n,uvm_component p); super.new(n,p); ap=new("ap",this); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if(!uvm_config_db#(virtual fifo_if)::get(this,"","vif",vif)) `uvm_fatal("CFG","no interface")
      if(!uvm_config_db#(bit)::get(this,"","writer",writer)) `uvm_fatal("CFG","no direction")
    endfunction
    task run_phase(uvm_phase phase);
      fifo_item t;
      if(writer) forever begin
        @(vif.wmon);
        if(vif.wmon.wrst_n) begin
          t=fifo_item::type_id::create("wr");
          t.enable=vif.wmon.w_en; t.blocked=vif.wmon.full; t.data=vif.wmon.wdata; ap.write(t);
        end
      end else forever begin
        @(vif.rmon);
        if(vif.rmon.rrst_n) begin
          t=fifo_item::type_id::create("rd");
          t.enable=vif.rmon.r_en; t.blocked=vif.rmon.empty; t.data=vif.rmon.rdata; ap.write(t);
        end
      end
    endtask
  endclass

  class fifo_agent extends uvm_agent;
    `uvm_component_utils(fifo_agent)
    uvm_sequencer #(fifo_item) seqr;
    fifo_driver drv;
    fifo_monitor mon;
    function new(string n,uvm_component p); super.new(n,p); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      seqr=uvm_sequencer#(fifo_item)::type_id::create("seqr",this);
      drv=fifo_driver::type_id::create("drv",this);
      mon=fifo_monitor::type_id::create("mon",this);
    endfunction
    function void connect_phase(uvm_phase phase);
      drv.seq_item_port.connect(seqr.seq_item_export);
    endfunction
  endclass

  class fifo_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(fifo_scoreboard)
    uvm_analysis_imp_wr #(fifo_item,fifo_scoreboard) wr;
    uvm_analysis_imp_rd #(fifo_item,fifo_scoreboard) rd;
    logic [7:0] model[$];
    int writes=0,reads=0;
    int full_attempts=0,empty_attempts=0;
    bit enable,blocked;
    covergroup wr_cov;
      option.per_instance=1;
      en:coverpoint enable;
      flag:coverpoint blocked;
      cross en,flag;
    endgroup
    covergroup rd_cov;
      option.per_instance=1;
      en:coverpoint enable;
      flag:coverpoint blocked;
      cross en,flag;
    endgroup
    function new(string n,uvm_component p);
      super.new(n,p); wr=new("wr",this); rd=new("rd",this); wr_cov=new; rd_cov=new;
    endfunction
    function void write_wr(fifo_item t);
      enable=t.enable; blocked=t.blocked; wr_cov.sample();
      if(t.enable && t.blocked) full_attempts++;
      if(t.enable && !t.blocked) begin
        if(model.size()>=16) `uvm_error("OVERFLOW","accepted write beyond depth")
        model.push_back(t.data); writes++;
      end
    endfunction
    function void write_rd(fifo_item t);
      logic [7:0] expected;
      enable=t.enable; blocked=t.blocked; rd_cov.sample();
      if(t.enable && t.blocked) empty_attempts++;
      if(t.enable && !t.blocked) begin
        if(model.size()==0) `uvm_error("UNDERFLOW","accepted read with empty reference queue")
        else begin
          expected=model.pop_front();
          if(t.data!==expected) `uvm_error("MISMATCH",$sformatf("expected %02x got %02x",expected,t.data))
        end
        reads++;
      end
    endfunction
    function void check_phase(uvm_phase phase);
      if(model.size()!=0 || writes!=reads) `uvm_error("DRAIN","FIFO not drained")
      if(full_attempts==0 || empty_attempts==0) `uvm_error("CORNERS","missing blocked full/empty attempts")
      if(writes<32) `uvm_error("WRAP","insufficient accepted writes to exercise wrap")
      `uvm_info("SUMMARY",$sformatf("writes=%0d reads=%0d full attempts=%0d empty attempts=%0d coverage w=%0.1f r=%0.1f",writes,reads,full_attempts,empty_attempts,wr_cov.get_inst_coverage(),rd_cov.get_inst_coverage()),UVM_LOW)
    endfunction
  endclass

  class fifo_env extends uvm_env;
    `uvm_component_utils(fifo_env)
    fifo_agent wa,ra;
    fifo_scoreboard sb;
    function new(string n,uvm_component p); super.new(n,p); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      uvm_config_db#(bit)::set(this,"wa.*","writer",1);
      uvm_config_db#(bit)::set(this,"ra.*","writer",0);
      wa=fifo_agent::type_id::create("wa",this);
      ra=fifo_agent::type_id::create("ra",this);
      sb=fifo_scoreboard::type_id::create("sb",this);
    endfunction
    function void connect_phase(uvm_phase phase);
      wa.mon.ap.connect(sb.wr); ra.mon.ap.connect(sb.rd);
    endfunction
  endclass

  class fifo_test extends uvm_test;
    `uvm_component_utils(fifo_test)
    fifo_env env;
    virtual fifo_if vif;
    function new(string n,uvm_component p); super.new(n,p); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      env=fifo_env::type_id::create("env",this);
      if(!uvm_config_db#(virtual fifo_if)::get(this,"","vif",vif)) `uvm_fatal("CFG","no interface")
    endfunction
    task run_on(input uvm_sequencer #(fifo_item) seqr,input int cycles,input int forced);
      fifo_seq s;
      s=fifo_seq::type_id::create("s");
      s.cycles=cycles; s.force_enable=forced; s.start(seqr);
    endtask
    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      wait(vif.wrst_n && vif.rrst_n);
      run_on(env.wa.seqr,25,1); // fill, then overflow attempts
      run_on(env.ra.seqr,30,1); // drain, then underflow attempts
      run_on(env.wa.seqr,25,1); // wrap around
      run_on(env.ra.seqr,30,1);
      fork
        run_on(env.wa.seqr,180,-1);
        run_on(env.ra.seqr,180,-1);
      join
      run_on(env.ra.seqr,40,1); // drain reference model
      repeat(6) @(posedge vif.rclk);
      phase.drop_objection(this);
    endtask
  endclass
endpackage
