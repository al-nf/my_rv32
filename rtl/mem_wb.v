`timescale 1ns/1ps
`default_nettype none
module mem_wb (
    input wire clk, rst,
    input wire [31:0] pc_in,
    output reg [31:0] pc_out,
    input wire [4:0] rd_in,
    output reg [4:0] rd_out,
    input wire reg_wr_in,
    output reg reg_wr_out,
    input wire mem_to_reg_in,
    output reg mem_to_reg_out,
    input wire [31:0] alu_result_in,
    output reg [31:0] alu_result_out,
    input wire [31:0] mem_data_in,
    output reg [31:0] mem_data_out
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out <= 0;
            rd_out <= 0;
            reg_wr_out <= 0;
            mem_to_reg_out <= 0;
            alu_result_out <= 0;
            mem_data_out <= 0;
        end else begin
            pc_out <= pc_in;
            rd_out <= rd_in;
            reg_wr_out <= reg_wr_in;
            mem_to_reg_out <= mem_to_reg_in;
            alu_result_out <= alu_result_in;
            mem_data_out <= mem_data_in;
        end
    end
endmodule
`default_nettype wire
