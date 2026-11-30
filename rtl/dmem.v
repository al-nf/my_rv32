`timescale 1ns/1ps
`default_nettype none
module dmem #(parameter SIZE = 1024) (
    input wire clk,
    input wire [31:0] address, data_in,
    input wire mem_rd, mem_wr,
    output wire [31:0] data_out
);
    reg [31:0] cells [0:SIZE-1];
    wire [29:0] word_address = address[31:2];
    integer i;
    initial begin
`ifndef SYNTHESIS
        if (SIZE <= 0) $fatal(1, "dmem: SIZE must be positive");
`endif
        for (i = 0; i < SIZE; i = i + 1) cells[i] = 0;
    end
    always @(posedge clk) begin
        if (mem_wr && word_address < SIZE) cells[word_address] <= data_in;
    end
    assign data_out = (mem_rd && word_address < SIZE) ? cells[word_address] : 32'b0;
endmodule
`default_nettype wire
