// ps2_top with PS2_AUX, 60 MHz, 5 us timebase 300 clocks, no device on either port. Sends one
// byte on the keyboard port (data write) and one on the auxiliary port (0xD4), and prints how
// long each holds CLK low for the request-to-send. The keyboard port lets CLK go after its
// 60 us; the auxiliary port never does: its prescaler `timer_5usec` is one bit wide.
`timescale 1ns/1ps
`define PS2_AUX
module tb;
  reg clk=0, rst=1, cyc=0, stb=0, we=0; reg [3:0] adr=0; reg [31:0] dat=0;
  wire [31:0] q; wire ack, inta, intb;
  wire kc_oe, kd_oe, ac_oe, ad_oe;
  always #8.333 clk = ~clk;
  ps2_top dut(.wb_clk_i(clk), .wb_rst_i(rst), .wb_cyc_i(cyc), .wb_stb_i(stb), .wb_we_i(we),
    .wb_sel_i(4'hC), .wb_adr_i(adr), .wb_dat_i(dat), .wb_dat_o(q), .wb_ack_o(ack), .wb_int_o(inta),
    .ps2_kbd_clk_pad_i(!kc_oe), .ps2_kbd_data_pad_i(!kd_oe), .ps2_kbd_clk_pad_o(), .ps2_kbd_data_pad_o(),
    .ps2_kbd_clk_pad_oe_o(kc_oe), .ps2_kbd_data_pad_oe_o(kd_oe), .wb_intb_o(intb),
    .ps2_aux_clk_pad_i(!ac_oe), .ps2_aux_data_pad_i(!ad_oe), .ps2_aux_clk_pad_o(), .ps2_aux_data_pad_o(),
    .ps2_aux_clk_pad_oe_o(ac_oe), .ps2_aux_data_pad_oe_o(ad_oe));
  task wbw(input [3:0] a, input [31:0] d); begin
    @(posedge clk) begin adr<=a; dat<=d; we<=1; cyc<=1; stb<=1; end
    @(posedge clk); while(!ack) @(posedge clk);
    cyc<=0; stb<=0; we<=0; repeat(4) @(posedge clk); end endtask
  time t;
  task held(input [8*3:1] name, input which); begin
    t = $time;
    while ((which ? ac_oe : kc_oe) == 0 && $time - t < 1000000) @(posedge clk);   // CLK pulled low
    t = $time;
    while ((which ? ac_oe : kc_oe) == 1 && $time - t < 2000000) @(posedge clk);   // and let go
    if ((which ? ac_oe : kc_oe) == 1) $display("%s: CLK still held low after %0d us", name, ($time - t) / 1000);
    else $display("%s: CLK held low %0d us", name, ($time - t) / 1000);
  end endtask
  initial begin
    repeat(4) @(posedge clk); rst=0; repeat(4) @(posedge clk);
    wbw(8, 300 << 16);                            // 5 us = 300 clocks
    wbw(4, 32'hAE << 24); wbw(4, 32'hA8 << 24);   // both ports on
    fork held("kbd", 0); wbw(0, 32'hFF << 24); join
    fork held("aux", 1); begin wbw(4, 32'hD4 << 24); wbw(0, 32'hFF << 24); end join
    $finish;
  end
endmodule
