`timescale 1ns/1ps
`default_nettype none
module pc (
    input wire clk, rst,
    input wire [31:0] pc_in,
    input wire pc_wr, stall,
    output reg [31:0] pc_out
);
    always @(posedge clk or posedge rst) begin
        if (rst) pc_out <= 0;
        else if (pc_wr) pc_out <= pc_in;
        else if (!stall) pc_out <= pc_out + 32'd4;
    end
endmodule
`default_nettype wire
