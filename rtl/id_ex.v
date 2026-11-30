`timescale 1ns/1ps
`default_nettype none
module id_ex (
    input wire clk, rst,
    input wire stall, flush,
    input wire [31:0] pc_in,
    output reg [31:0] pc_out,
    input wire [4:0] rs1_in,
    output reg [4:0] rs1_out,
    input wire [4:0] rs2_in,
    output reg [4:0] rs2_out,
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
    input wire arith_in,
    output reg arith_out,
    input wire alu_src_in,
    output reg alu_src_out,
    input wire [1:0] alu_a_sel_in,
    output reg [1:0] alu_a_sel_out,
    input wire [2:0] alu_funct3_in,
    output reg [2:0] alu_funct3_out,
    input wire link_in,
    output reg link_out,
    input wire mem_to_reg_in,
    output reg mem_to_reg_out,
    input wire [31:0] rs1_data_in,
    output reg [31:0] rs1_data_out,
    input wire [31:0] rs2_data_in,
    output reg [31:0] rs2_data_out,
    input wire [31:0] imm_in,
    output reg [31:0] imm_out
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out <= 0;
            rs1_out <= 0;
            rs2_out <= 0;
            rd_out <= 0;
            funct3_out <= 0;
            mem_rd_out <= 0;
            mem_wr_out <= 0;
            reg_wr_out <= 0;
            branch_out <= 0;
            jal_out <= 0;
            jalr_out <= 0;
            arith_out <= 0;
            alu_src_out <= 0;
            alu_a_sel_out <= 0;
            alu_funct3_out <= 0;
            link_out <= 0;
            mem_to_reg_out <= 0;
            rs1_data_out <= 0;
            rs2_data_out <= 0;
            imm_out <= 0;
        end else if (stall || flush) begin
            pc_out <= 0;
            rs1_out <= 0;
            rs2_out <= 0;
            rd_out <= 0;
            funct3_out <= 0;
            mem_rd_out <= 0;
            mem_wr_out <= 0;
            reg_wr_out <= 0;
            branch_out <= 0;
            jal_out <= 0;
            jalr_out <= 0;
            arith_out <= 0;
            alu_src_out <= 0;
            alu_a_sel_out <= 0;
            alu_funct3_out <= 0;
            link_out <= 0;
            mem_to_reg_out <= 0;
            rs1_data_out <= 0;
            rs2_data_out <= 0;
            imm_out <= 0;
        end else begin
            pc_out <= pc_in;
            rs1_out <= rs1_in;
            rs2_out <= rs2_in;
            rd_out <= rd_in;
            funct3_out <= funct3_in;
            mem_rd_out <= mem_rd_in;
            mem_wr_out <= mem_wr_in;
            reg_wr_out <= reg_wr_in;
            branch_out <= branch_in;
            jal_out <= jal_in;
            jalr_out <= jalr_in;
            arith_out <= arith_in;
            alu_src_out <= alu_src_in;
            alu_a_sel_out <= alu_a_sel_in;
            alu_funct3_out <= alu_funct3_in;
            link_out <= link_in;
            mem_to_reg_out <= mem_to_reg_in;
            rs1_data_out <= rs1_data_in;
            rs2_data_out <= rs2_data_in;
            imm_out <= imm_in;
        end
    end
endmodule
`default_nettype wire
