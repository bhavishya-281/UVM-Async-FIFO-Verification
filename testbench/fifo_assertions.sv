module fifo_assertions #(parameter AW=4)(
    input logic wclk,wrst_n,w_en,full,
    input logic rclk,rrst_n,r_en,empty,
    input logic [AW:0] wbin,rbin,wgray,rgray
);
    // Local source pointers may change by at most one bit per local clock.
    // A destination synchronized pointer can legally skip Gray states.
    assert property (@(posedge wclk) disable iff(!wrst_n)
        $past(wrst_n) |-> $onehot0(wgray ^ $past(wgray)));
    assert property (@(posedge rclk) disable iff(!rrst_n)
        $past(rrst_n) |-> $onehot0(rgray ^ $past(rgray)));
    assert property (@(posedge wclk) disable iff(!wrst_n)
        w_en && full |=> $stable(wbin));
    assert property (@(posedge rclk) disable iff(!rrst_n)
        r_en && empty |=> $stable(rbin));
    assert property (@(posedge wclk) disable iff(!wrst_n)
        w_en && !full |=> wbin == ($past(wbin)+{{AW{1'b0}},1'b1}));
    assert property (@(posedge rclk) disable iff(!rrst_n)
        r_en && !empty |=> rbin == ($past(rbin)+{{AW{1'b0}},1'b1}));
endmodule
