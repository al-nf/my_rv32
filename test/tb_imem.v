`timescale 1ns/1ps
`default_nettype none
module tb_imem;
    parameter SIZE = 3;
    reg [31:0] address = 0;
    wire [31:0] data;
    reg [31:0] expected0, expected1;
    imem #(.SIZE(SIZE), .PROGRAM_FILE("")) dut(address, data);
    initial begin
        expected0 = 32'h13; expected1 = 32'h13;
        if ($value$plusargs("EXPECT0=%h", expected0)) begin end
        if ($value$plusargs("EXPECT1=%h", expected1)) begin end
        #1;
        if (data !== expected0) $fatal(1,"instruction 0: got %h expected %h",data,expected0);
        address = 4; #1;
        if (data !== expected1) $fatal(1,"instruction 1: got %h expected %h",data,expected1);
        address = SIZE * 4; #1;
        if (data !== 32'h13) $fatal(1,"instruction bounds");
        address = 32'hfffffffc; #1;
        if (data !== 32'h13) $fatal(1,"high instruction bounds");
        $display("[instruction memory] PASS (SIZE=%0d)",SIZE);
        $finish;
    end
endmodule
`default_nettype wire
