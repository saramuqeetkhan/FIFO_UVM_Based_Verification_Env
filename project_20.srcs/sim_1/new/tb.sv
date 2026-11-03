//////////////module D-Flip Flop
module dff(
    input clk,
    input rst,
    input din,
    output reg dout
);

always @(posedge clk) begin
    if(rst)
    dout <= 1'b0;
    else
    dout <= din;
end

endmodule

/////////////////////interface
interface dff_inf;
logic clk;
logic rst;
logic din;
logic dout;

endinterface

/////////////////Verification Environment

`include "uvm_macros.svh"
import uvm_pkg::*;

///////////////////////Configuration

class configuration1 extends uvm_object;
    `uvm_object_utils(configuration1)

    uvm_active_passive_enum agent_type = UVM_ACTIVE;

    function new(string name="configuration");
        super.new(name);
    endfunction
endclass

//////////////////Transaction

class transaction extends uvm_sequence_item;
`uvm_object_utils(transaction)

    rand bit rst;
    rand bit din;
    bit dout;

    function new (string name="transaction");
        super.new(name);
    endfunction
endclass

/////////////////Sequence1 (TESTING FIFO OPERATION WHEN RST=0)
class sequence1 extends uvm_sequence #(transaction); 
    `uvm_object_utils(sequence1)

    transaction t;

    function new(string name="sequence1");
        super.new(name);
    endfunction

    virtual task body();
   
    repeat (10) begin
        t= transaction::type_id::create("t");
        start_item(t);
        assert(t.randomize());
        t.rst= 1'b0;
        `uvm_info("[SEQ1]", $sformatf("value of rst: %0d, din: %0d, dout: %0d", t.rst, t.din, t.dout), UVM_NONE);
        finish_item(t);
    end
    endtask
endclass


/////////////////Sequence2- RESETTING FIFO (APPLYING RESET =1)
class sequence2 extends uvm_sequence #(transaction); 
    `uvm_object_utils(sequence2)

    transaction t;

    function new(string name="sequence2");
        super.new(name);
    endfunction

    virtual task body();
   
    repeat (10) begin
        t= transaction::type_id::create("t");
        start_item(t);
        assert(t.randomize());
        t.rst= 1'b1;
        `uvm_info("[SEQ2]", $sformatf("value of rst: %0d, din: %0d, dout: %0d", t.rst, t.din, t.dout), UVM_NONE);
        finish_item(t);
    end
    endtask
endclass

/////////////////Sequence3 (TESTING FIFO OPERATION WITH RANDOM RST VALUES)
class sequence3 extends uvm_sequence #(transaction); 
    `uvm_object_utils(sequence3)

    transaction t;

    function new(string name="sequence3");
        super.new(name);
    endfunction

    virtual task body();
   
    repeat (10) begin
        t= transaction::type_id::create("t");
        start_item(t);
        assert(t.randomize());
        `uvm_info("[SEQ3]", $sformatf("value of rst: %0d, din: %0d, dout: %0d", t.rst, t.din, t.dout), UVM_NONE);
        finish_item(t);
    end
    endtask
endclass

class driver extends uvm_driver #(transaction);
    `uvm_component_utils(driver)

    virtual dff_inf inf;

    transaction t;
    
    function new(string name= "driver", uvm_component parent= null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if(!uvm_config_db#(virtual dff_inf)::get(this, "", "dff_inf", inf))
        `uvm_error("[DRV]", "Error accessing virtual interface");
         t= transaction::type_id::create("t");
    endfunction

    virtual task run_phase(uvm_phase phase);

        forever begin
            seq_item_port.get_next_item(t);
            inf.rst <= t.rst;
            inf.din <= t.din;
            `uvm_info("[DRV]", $sformatf("value of rst: %0d, din: %0d, dout: %0d", t.rst, t.din, t.dout), UVM_NONE);
            seq_item_port.item_done();
            repeat(2) @(posedge inf.clk);  
        end
    endtask
endclass

///////////////////////////////MONITOR

class monitor extends uvm_monitor;
    `uvm_component_utils(monitor)

    transaction t;
    virtual dff_inf inf;

    uvm_analysis_port#(transaction) send;

    function new(string name="monitor", uvm_component parent= null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        t=transaction::type_id::create("t");
        send= new("send", this);
        if(!uvm_config_db#(virtual dff_inf)::get(this, "", "dff_inf", inf))
        `uvm_error("[MON]", "Error accessing virtual interface");

    endfunction

    virtual task run_phase(uvm_phase phase);
    
        forever begin
            repeat(2) @(posedge inf.clk);
            t.rst = inf.rst;
            t.din= inf.din;
            t.dout= inf.dout;
            `uvm_info("[MON]", $sformatf("value of rst: %0d, din: %0d, dout: %0d", t.rst, t.din, t.dout), UVM_NONE);
            send.write(t);
        end
    endtask
endclass

////////////////////////SCOREBOARD

class scoreboard extends uvm_scoreboard;
    `uvm_component_utils(scoreboard)

    uvm_analysis_imp #(transaction, scoreboard) rec;

    function new(string name="scoreboard", uvm_component parent= null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    rec= new("rec", this);
    endfunction

    virtual function void write(transaction t);
    `uvm_info("[SCO]", $sformatf("value of rst: %0d, din: %0d, dout: %0d", t.rst, t.din, t.dout), UVM_NONE);


    if(t.rst==1'b1) begin
        if (t.dout==1'b0)
         `uvm_info("[SCO]", "FLIP FLOP RESET SUCCESSFUL", UVM_NONE)
         else
         `uvm_info("[SCO]", "FLIP FLOP RESET UNSUCCESSFUL", UVM_NONE)
    end

    else begin 
        if(t.dout==t.din)
         `uvm_info("[SCO]", "TEST PASSED", UVM_NONE)
        else
         `uvm_info("[SCO]", "TEST FAILED", UVM_NONE)
    end

    $display("--------------------------------------");
    endfunction
endclass

/////////////////////////////AGENT

class agent extends uvm_agent;
    `uvm_component_utils(agent)

    uvm_sequencer #(transaction) seqr;
    driver drv;
    monitor mon;
    configuration1 config_dff;

    function new(string name="agent", uvm_component parent= null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon= monitor::type_id::create("mon", this);
    config_dff= configuration1::type_id::create("config_dff");

    if(!uvm_config_db#(configuration1)::get(this,"", "config_dff", config_dff)) //this: test.env.agent
    `uvm_error("[AGT]", "Failed to access COnfiguration");
    
    if(config_dff.agent_type== UVM_ACTIVE) begin
        drv= driver::type_id::create("drv", this);
        seqr= uvm_sequencer#(transaction)::type_id::create("seqr", this);
    end 

    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        drv.seq_item_port.connect(seqr.seq_item_export);
    endfunction

endclass


//////////////////////  ENVIRONMENT

class environment extends uvm_env;
    `uvm_component_utils(environment)

    agent agt;
    scoreboard sco;
    configuration1 config_dff;


    function new(string name="environment", uvm_component parent= null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agt= agent::type_id::create("agt", this);
        sco= scoreboard::type_id::create("sco", this);
        config_dff= configuration1::type_id::create("config_dff");
        uvm_config_db#(configuration1)::set(this, "agt", "config_dff", config_dff); //this: test.env
        
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agt.mon.send.connect(sco.rec);
    endfunction

endclass


class test extends uvm_test;
    `uvm_component_utils(test)

    environment env;
    sequence1 seq1;       //Applying RESET=1
    sequence2 seq2;       //Applying Random Din with Reset=0
    sequence3 seq3;       //Applying Random values for both Din and Reset

    function new(string name="test", uvm_component parent= null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env= environment::type_id::create("env", this);
        seq1= sequence1::type_id::create("seq1");
        seq2= sequence2::type_id::create("seq2");
        seq3= sequence3::type_id::create("seq3");
    endfunction

    virtual task run_phase(uvm_phase phase);

        phase.raise_objection(this);
        seq1.start(env.agt.seqr);
        seq2.start(env.agt.seqr);
        seq3.start(env.agt.seqr);
        #50;
        phase.drop_objection(this);
    endtask

endclass


///////////////////TESTBENCH
module tb;

    dff_inf inf();
    dff dut (.clk(inf.clk), .rst(inf.rst), .din(inf.din), .dout(inf.dout));
    
        initial begin
            uvm_config_db #(virtual dff_inf):: set(null, "*", "dff_inf", inf);
            run_test("test");  
        end

        initial begin
            inf.clk = 0;
        end

        always #10 inf.clk = ~inf.clk;


        initial begin
            $dumpfile("dump.vcd");
            $dumpvars;
        end
endmodule