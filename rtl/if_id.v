`timescale 1ns/1ps
`default_nettype none
module if_id (
    input wire clk, rst,
    input wire stall, flush,
    input wire [31:0] instr_in,
    output reg [31:0] instr_out,
    input wire [31:0] pc_in,
    output reg [31:0] pc_out
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            instr_out <= 0;
            pc_out <= 0;
        end else if (flush) begin
            instr_out <= 0;
            pc_out <= 0;
        end else if (!stall) begin
            instr_out <= instr_in;
            pc_out <= pc_in;
        end
    end
endmodule
`default_nettype wire
