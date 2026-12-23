`timescale 1ns/1ps
// Power-of-two asynchronous FIFO; independent clocks, Gray pointer synchronization.
// AW must be >=2; simultaneous reset of both domains required before traffic.
module async_fifo #(parameter integer DW=8, AW=4)(
    input logic wclk,wrst_n,w_en,
    input logic [DW-1:0] wdata,
    output logic full,
    input logic rclk,rrst_n,r_en,
    output logic [DW-1:0] rdata,
    output logic empty
);
    localparam DEPTH=1<<AW;
    logic [DW-1:0] mem[0:DEPTH-1];
    logic [AW:0] wbin,rbin,wgray,rgray,wb_next,rb_next,wg_next,rg_next;
    (* ASYNC_REG = "TRUE" *) logic [AW:0] rgray_w1,rgray_w2,wgray_r1,wgray_r2;
    logic full_next,empty_next;
    assign wb_next=wbin+((w_en && !full)?1'b1:1'b0);
    assign rb_next=rbin+((r_en && !empty)?1'b1:1'b0);
    assign wg_next=(wb_next>>1)^wb_next;
    assign rg_next=(rb_next>>1)^rb_next;
    assign full_next=(wg_next=={~rgray_w2[AW:AW-1],rgray_w2[AW-2:0]});
    assign empty_next=(rg_next==wgray_r2);
    // First-word fall-through: read word is valid when empty=0.
    assign rdata=mem[rbin[AW-1:0]];
    always_ff @(posedge wclk or negedge wrst_n)
        if(!wrst_n) begin wbin<=0; wgray<=0; full<=0; rgray_w1<=0; rgray_w2<=0; end
        else begin
            rgray_w1<=rgray; rgray_w2<=rgray_w1;
            wbin<=wb_next; wgray<=wg_next; full<=full_next;
            if(w_en && !full) mem[wbin[AW-1:0]]<=wdata;
        end
    always_ff @(posedge rclk or negedge rrst_n)
        if(!rrst_n) begin rbin<=0; rgray<=0; empty<=1; wgray_r1<=0; wgray_r2<=0; end
        else begin
            wgray_r1<=wgray; wgray_r2<=wgray_r1;
            rbin<=rb_next; rgray<=rg_next; empty<=empty_next;
        end
endmodule
