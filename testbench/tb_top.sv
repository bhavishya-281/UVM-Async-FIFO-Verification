`timescale 1ns/1ps
module tb_top;
    import uvm_pkg::*;
    import fifo_pkg::*;
    logic wclk=0,rclk=0;
    // Different periods; offset yields noncoincident positive edges.
    always #4 wclk=~wclk;
    initial begin #1; forever #6 rclk=~rclk; end
    fifo_if vif(wclk,rclk);
    async_fifo dut(.wclk(wclk),.wrst_n(vif.wrst_n),.w_en(vif.w_en),.wdata(vif.wdata),.full(vif.full),
                   .rclk(rclk),.rrst_n(vif.rrst_n),.r_en(vif.r_en),.rdata(vif.rdata),.empty(vif.empty));
    fifo_assertions checks(.wclk(wclk),.wrst_n(vif.wrst_n),.w_en(vif.w_en),.full(vif.full),
                           .rclk(rclk),.rrst_n(vif.rrst_n),.r_en(vif.r_en),.empty(vif.empty),
                           .wbin(dut.wbin),.rbin(dut.rbin),.wgray(dut.wgray),.rgray(dut.rgray));
    initial begin
        uvm_config_db#(virtual fifo_if)::set(null,"*","vif",vif);
        run_test("fifo_test");
    end
    initial begin #50; vif.wrst_n=1; vif.rrst_n=1; end
    initial #100000 $fatal(1,"UVM timeout");
endmodule
