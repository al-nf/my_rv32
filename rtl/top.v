`timescale 1ns/1ps
`default_nettype none
module top #(
    parameter ISIZE = 1024,
    parameter DSIZE = 1024,
    parameter PROGRAM_FILE = "test/program.hex"
) (
    input wire clk, rst,
    output wire [31:0] pc, branch_target_w,
    output wire actual_taken_w,
    output wire [4:0] wb_rd,
    output wire [31:0] wb_data,
    output wire wb_reg_wr
);
    wire [31:0] fetch_pc, fetch_instr, decode_pc, decode_instr;
    wire stall;
    pc u_pc (.clk(clk), .rst(rst), .pc_in(branch_target_w),
        .pc_wr(actual_taken_w), .stall(stall), .pc_out(fetch_pc));
    imem #(.SIZE(ISIZE), .PROGRAM_FILE(PROGRAM_FILE)) u_imem (
        .address(fetch_pc), .data_out(fetch_instr));
    if_id u_if_id (.clk(clk), .rst(rst), .stall(stall), .flush(actual_taken_w),
        .pc_in(fetch_pc), .instr_in(fetch_instr), .pc_out(decode_pc), .instr_out(decode_instr));

    wire [4:0] d_rs1, d_rs2, d_rd;
    wire [2:0] d_funct3, d_alu_funct3;
    wire [6:0] d_opcode;
    wire d_mem_rd, d_mem_wr, d_reg_wr, d_branch, d_jal, d_jalr;
    wire d_arith, d_alu_src, d_link, d_mem_to_reg;
    wire [1:0] d_alu_a_sel;
    id u_id (.instr(decode_instr), .rs1(d_rs1), .rs2(d_rs2), .rd(d_rd),
        .funct3(d_funct3), .alu_funct3(d_alu_funct3), .opcode(d_opcode),
        .mem_rd(d_mem_rd), .mem_wr(d_mem_wr), .reg_wr(d_reg_wr),
        .branch(d_branch), .jal(d_jal), .jalr(d_jalr), .arith(d_arith),
        .alu_src(d_alu_src), .link(d_link), .mem_to_reg(d_mem_to_reg), .alu_a_sel(d_alu_a_sel));
    wire [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;
    se u_se (.instr(decode_instr), .imm_i(imm_i), .imm_s(imm_s),
        .imm_b(imm_b), .imm_u(imm_u), .imm_j(imm_j));
    wire [31:0] d_imm = d_opcode == 7'b0100011 ? imm_s :
                       d_opcode == 7'b1100011 ? imm_b :
                       (d_opcode == 7'b0110111 || d_opcode == 7'b0010111) ? imm_u :
                       d_opcode == 7'b1101111 ? imm_j : imm_i;
    wire [31:0] d_rs1_data, d_rs2_data;
    wire w_reg_wr;
    rf u_rf (.clk(clk), .rs1(d_rs1), .rs2(d_rs2), .rd(wb_rd),
        .data_in(wb_data), .reg_wr(w_reg_wr), .data_out1(d_rs1_data), .data_out2(d_rs2_data));

    wire [31:0] e_pc, e_rs1_data, e_rs2_data, e_imm;
    wire [4:0] e_rs1, e_rs2, e_rd;
    wire [2:0] e_funct3, e_alu_funct3;
    wire e_mem_rd, e_mem_wr, e_reg_wr, e_branch, e_jal, e_jalr;
    wire e_arith, e_alu_src, e_link, e_mem_to_reg;
    wire [1:0] e_alu_a_sel;
    hdu u_hdu (.id_ex_mem_rd(e_mem_rd), .id_ex_rd(e_rd),
        .if_id_rs1(d_rs1), .if_id_rs2(d_rs2), .stall(stall));
    id_ex u_id_ex (.clk(clk), .rst(rst), .stall(stall), .flush(actual_taken_w),
        .pc_in(decode_pc), .pc_out(e_pc), .rs1_in(d_rs1), .rs1_out(e_rs1),
        .rs2_in(d_rs2), .rs2_out(e_rs2), .rd_in(d_rd), .rd_out(e_rd),
        .funct3_in(d_funct3), .funct3_out(e_funct3),
        .mem_rd_in(d_mem_rd), .mem_rd_out(e_mem_rd), .mem_wr_in(d_mem_wr), .mem_wr_out(e_mem_wr),
        .reg_wr_in(d_reg_wr), .reg_wr_out(e_reg_wr), .branch_in(d_branch), .branch_out(e_branch),
        .jal_in(d_jal), .jal_out(e_jal), .jalr_in(d_jalr), .jalr_out(e_jalr),
        .arith_in(d_arith), .arith_out(e_arith), .alu_src_in(d_alu_src), .alu_src_out(e_alu_src),
        .alu_a_sel_in(d_alu_a_sel), .alu_a_sel_out(e_alu_a_sel),
        .alu_funct3_in(d_alu_funct3), .alu_funct3_out(e_alu_funct3),
        .link_in(d_link), .link_out(e_link), .mem_to_reg_in(d_mem_to_reg), .mem_to_reg_out(e_mem_to_reg),
        .rs1_data_in(d_rs1_data), .rs1_data_out(e_rs1_data),
        .rs2_data_in(d_rs2_data), .rs2_data_out(e_rs2_data), .imm_in(d_imm), .imm_out(e_imm));

    wire [4:0] m_rd;
    wire m_reg_wr, m_mem_rd, m_mem_wr, m_mem_to_reg;
    wire [31:0] m_pc, m_alu_result, m_rs2_data;
    wire [1:0] forward_a, forward_b;
    fwd u_fwd (.ex_mem_rd(m_rd), .ex_mem_reg_wr(m_reg_wr),
        .mem_wb_rd(wb_rd), .mem_wb_reg_wr(w_reg_wr), .id_ex_rs1(e_rs1), .id_ex_rs2(e_rs2),
        .forward_a(forward_a), .forward_b(forward_b));
    wire [31:0] rs1_fwd = forward_a == 2'b10 ? m_alu_result :
                          forward_a == 2'b01 ? wb_data : e_rs1_data;
    wire [31:0] rs2_fwd = forward_b == 2'b10 ? m_alu_result :
                          forward_b == 2'b01 ? wb_data : e_rs2_data;
    wire [31:0] alu_a = e_alu_a_sel == 0 ? rs1_fwd : (e_alu_a_sel == 1 ? e_pc : 32'b0);
    wire [31:0] alu_b = e_alu_src ? e_imm : rs2_fwd;
    wire [31:0] alu_result;
    alu u_alu (.a(alu_a), .b(alu_b), .funct3(e_alu_funct3), .arith(e_arith),
        .result(alu_result), .is_zero());
    wire branch_taken;
    branch_cmp u_branch_cmp (.rs1_data(rs1_fwd), .rs2_data(rs2_fwd),
        .funct3(e_funct3), .taken(branch_taken));
    assign actual_taken_w = (e_branch && branch_taken) || e_jal || e_jalr;
    assign branch_target_w = e_jalr ? ((rs1_fwd + e_imm) & 32'hfffffffe) : e_pc + e_imm;
    wire [31:0] result_to_mem = e_link ? e_pc + 32'd4 : alu_result;
    ex_mem u_ex_mem (.clk(clk), .rst(rst), .pc_in(e_pc), .pc_out(m_pc),
        .rd_in(e_rd), .rd_out(m_rd), .funct3_in(e_funct3), .funct3_out(),
        .mem_rd_in(e_mem_rd), .mem_rd_out(m_mem_rd), .mem_wr_in(e_mem_wr), .mem_wr_out(m_mem_wr),
        .reg_wr_in(e_reg_wr), .reg_wr_out(m_reg_wr), .branch_in(e_branch), .branch_out(),
        .jal_in(e_jal), .jal_out(), .jalr_in(e_jalr), .jalr_out(),
        .mem_to_reg_in(e_mem_to_reg), .mem_to_reg_out(m_mem_to_reg),
        .alu_result_in(result_to_mem), .alu_result_out(m_alu_result),
        .rs2_data_in(rs2_fwd), .rs2_data_out(m_rs2_data));

    wire [31:0] mem_data, w_alu_result, w_mem_data;
    wire w_mem_to_reg;
    dmem #(.SIZE(DSIZE)) u_dmem (.clk(clk), .address(m_alu_result),
        .data_in(m_rs2_data), .mem_rd(m_mem_rd), .mem_wr(m_mem_wr), .data_out(mem_data));
    mem_wb u_mem_wb (.clk(clk), .rst(rst), .pc_in(m_pc), .pc_out(pc),
        .rd_in(m_rd), .rd_out(wb_rd), .reg_wr_in(m_reg_wr), .reg_wr_out(w_reg_wr),
        .mem_to_reg_in(m_mem_to_reg), .mem_to_reg_out(w_mem_to_reg),
        .alu_result_in(m_alu_result), .alu_result_out(w_alu_result),
        .mem_data_in(mem_data), .mem_data_out(w_mem_data));
    assign wb_data = w_mem_to_reg ? w_mem_data : w_alu_result;
    assign wb_reg_wr = w_reg_wr && wb_rd != 0;
endmodule
`default_nettype wire
