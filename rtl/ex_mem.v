`timescale 1ns/1ps
`default_nettype none
module ex_mem (
    input wire clk, rst,
    input wire [31:0] pc_in,
    output reg [31:0] pc_out,
    input wire [4:0] rd_in,
    output reg [4:0] rd_out,
    input wire [2:0] funct3_in,
    output reg [2:0] funct3_out,
    input wire mem_rd_in,
    output reg mem_rd_out,
    input wire mem_wr_in,
    output reg mem_wr_out,
    input wire reg_wr_in,
    output reg reg_wr_out,
    input wire branch_in,
    output reg branch_out,
    input wire jal_in,
    output reg jal_out,
    input wire jalr_in,
    output reg jalr_out,
    input wire mem_to_reg_in,
    output reg mem_to_reg_out,
    input wire [31:0] alu_result_in,
    output reg [31:0] alu_result_out,
    input wire [31:0] rs2_data_in,
    output reg [31:0] rs2_data_out
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out <= 0;
            rd_out <= 0;
            funct3_out <= 0;
            mem_rd_out <= 0;
            mem_wr_out <= 0;
            reg_wr_out <= 0;
            branch_out <= 0;
            jal_out <= 0;
            jalr_out <= 0;
            mem_to_reg_out <= 0;
            alu_result_out <= 0;
            rs2_data_out <= 0;
        end else begin
            pc_out <= pc_in;
            rd_out <= rd_in;
            funct3_out <= funct3_in;
            mem_rd_out <= mem_rd_in;
            mem_wr_out <= mem_wr_in;
            reg_wr_out <= reg_wr_in;
            branch_out <= branch_in;
            jal_out <= jal_in;
            jalr_out <= jalr_in;
            mem_to_reg_out <= mem_to_reg_in;
            alu_result_out <= alu_result_in;
            rs2_data_out <= rs2_data_in;
        end
    end
endmodule
`default_nettype wire
