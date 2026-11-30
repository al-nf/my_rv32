`timescale 1ns/1ps
`default_nettype none
module id (
    input wire [31:0] instr,
    output wire [4:0] rs1, rs2, rd,
    output wire [2:0] funct3, alu_funct3,
    output wire [6:0] opcode,
    output wire mem_rd, mem_wr, reg_wr, branch, jal, jalr,
    output wire arith, alu_src, link, mem_to_reg,
    output wire [1:0] alu_a_sel
);
    wire r_type = opcode == 7'b0110011;
    wire i_alu = opcode == 7'b0010011;
    wire lui = opcode == 7'b0110111;
    wire auipc = opcode == 7'b0010111;
    assign opcode = instr[6:0];
    assign funct3 = instr[14:12];
    assign rs1 = (r_type | i_alu | mem_rd | mem_wr | branch | jalr)
               ? instr[19:15] : 5'b0;
    assign rs2 = (r_type | mem_wr | branch) ? instr[24:20] : 5'b0;
    assign rd = instr[11:7];
    assign mem_rd = opcode == 7'b0000011;
    assign mem_wr = opcode == 7'b0100011;
    assign branch = opcode == 7'b1100011;
    assign jal = opcode == 7'b1101111;
    assign jalr = opcode == 7'b1100111;
    assign reg_wr = r_type | i_alu | mem_rd | jal | jalr | lui | auipc;
    assign arith = instr[30] & (r_type | (i_alu & (funct3 == 3'b101)));
    assign alu_src = ~r_type;
    assign alu_a_sel = lui ? 2'b10 : (auipc ? 2'b01 : 2'b00);
    assign alu_funct3 = (r_type | i_alu) ? funct3 : 3'b000;
    assign link = jal | jalr;
    assign mem_to_reg = mem_rd;
endmodule
`default_nettype wire
