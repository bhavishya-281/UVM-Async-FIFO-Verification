`timescale 1ns/1ps
interface fifo_if(input logic wclk,rclk);
    logic wrst_n=0,rrst_n=0;
    logic w_en=0,r_en=0;
    logic [7:0] wdata=0,rdata;
    logic full,empty;
    // Drivers drive at falling edges; monitors sample the accepting rising edge.
    clocking wmon @(posedge wclk);
        default input #1step;
        input wrst_n,w_en,wdata,full;
    endclocking
    clocking rmon @(posedge rclk);
        default input #1step;
        input rrst_n,r_en,rdata,empty;
    endclocking
endinterface
