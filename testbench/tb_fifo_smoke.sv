`timescale 1ns/1ps
module tb_fifo_smoke;
    logic wclk=0,rclk=0,wrst_n=0,rrst_n=0,w_en=0,r_en=0;
    logic [7:0] wdata=0;
    wire full,empty;
    wire [7:0] rdata;
    integer i;
    always #4 wclk=~wclk;
    initial begin #1; forever #6 rclk=~rclk; end
    async_fifo #(.AW(2)) dut(.*);
    task automatic put(input [7:0] d);
        @(negedge wclk); if(full) $fatal(1,"unexpected full");
        w_en=1; wdata=d; @(negedge wclk); w_en=0;
    endtask
    task automatic get(input [7:0] expected);
        @(negedge rclk); if(empty || rdata!==expected) $fatal(1,"wrong read");
        r_en=1; @(negedge rclk); r_en=0;
    endtask
    initial begin
        $dumpfile("fifo.vcd"); $dumpvars(0,tb_fifo_smoke);
        #50; wrst_n=1; rrst_n=1;
        repeat(2) begin
            for(i=0;i<4;i=i+1) put(8'hA0+i);
            if(!full) $fatal(1,"full not asserted");
            @(negedge wclk); w_en=1; wdata=8'hFF; repeat(2) @(negedge wclk); w_en=0;
            repeat(4) @(negedge rclk);
            for(i=0;i<4;i=i+1) get(8'hA0+i);
            if(!empty) $fatal(1,"empty not asserted");
            @(negedge rclk); r_en=1; repeat(2) @(negedge rclk); r_en=0;
            repeat(4) @(negedge wclk);
        end
        $display("PASS: FIFO full/empty, blocked requests, wrap and order"); $finish;
    end
    initial #10000 $fatal(1,"timeout");
endmodule
