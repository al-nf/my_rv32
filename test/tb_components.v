`timescale 1ns/1ps
`default_nettype none
module tb_components;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 0;
    task tick;
        begin @(posedge clk); #1; end
    endtask
    task check;
        input [31:0] actual, expected;
        input [511:0] label;
        begin
            if (actual !== expected)
                $fatal(1, "%0s: got %08h expected %08h", label, actual, expected);
        end
    endtask

    reg [31:0] a = 0, b = 0;
    reg [2:0] funct3 = 0;
    reg arith = 0;
    wire [31:0] result;
    wire is_zero, taken;
    alu u_alu(a, b, funct3, arith, result, is_zero);
    branch_cmp u_cmp(a, b, funct3, taken);
    task alu_check;
        input [2:0] f;
        input ar;
        input [31:0] lhs, rhs, expected;
        begin
            funct3 = f; arith = ar; a = lhs; b = rhs; #1;
            check(result, expected, "ALU");
            check(is_zero, expected == 0, "ALU zero flag");
        end
    endtask

    reg [31:0] instr = 0;
    wire [4:0] rs1, rs2, rd;
    wire [2:0] dec_funct3, alu_funct3;
    wire [6:0] opcode;
    wire mem_rd, mem_wr, reg_wr, branch, jal, jalr, dec_arith, alu_src, link, mem_to_reg;
    wire [1:0] alu_a_sel;
    id u_id(instr, rs1, rs2, rd, dec_funct3, alu_funct3, opcode,
        mem_rd, mem_wr, reg_wr, branch, jal, jalr, dec_arith, alu_src, link, mem_to_reg, alu_a_sel);
    wire [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;
    se u_se(instr, imm_i, imm_s, imm_b, imm_u, imm_j);
    task sources;
        input [31:0] instruction;
        input [4:0] s1, s2;
        begin
            instr = instruction; #1;
            check(rs1, s1, "decode rs1"); check(rs2, s2, "decode rs2");
        end
    endtask

    reg [4:0] ex_rd = 0, wb_rd = 0, src1 = 0, src2 = 0;
    reg ex_wr = 0, wb_wr = 0, load = 0;
    wire [1:0] forward_a, forward_b;
    wire stall;
    fwd u_fwd(ex_rd, wb_rd, src1, src2, ex_wr, wb_wr, forward_a, forward_b);
    hdu u_hdu(load, ex_rd, src1, src2, stall);

    reg [4:0] rf_rd = 0, rf_rs1 = 0, rf_rs2 = 0;
    reg [31:0] rf_data = 0;
    reg rf_wr = 0;
    wire [31:0] rf_out1, rf_out2;
    rf u_rf(clk, rf_rs1, rf_rs2, rf_rd, rf_data, rf_wr, rf_out1, rf_out2);

    reg [31:0] address = 0, data_in = 0;
    reg dm_rd = 0, dm_wr = 0;
    wire [31:0] data_out, single_out;
    dmem #(.SIZE(1025)) u_dmem(clk, address, data_in, dm_rd, dm_wr, data_out);
    dmem #(.SIZE(1)) u_single(clk, address, data_in, dm_rd, dm_wr, single_out);
    task store;
        input [31:0] addr, value;
        begin
            @(negedge clk); address = addr; data_in = value; dm_wr = 1;
            tick; @(negedge clk); dm_wr = 0;
        end
    endtask
    task read;
        input [31:0] addr, expected;
        begin address = addr; dm_rd = 1; #1; check(data_out, expected, "data memory"); end
    endtask

    reg pc_wr = 0, pc_stall = 0, flush = 0;
    reg [31:0] pc_in = 0, pipe_instr = 0;
    wire [31:0] pc_out, pipe_pc_out, pipe_instr_out;
    pc u_pc(clk, rst, pc_in, pc_wr, pc_stall, pc_out);
    if_id u_if_id (.clk(clk), .rst(rst), .stall(pc_stall), .flush(flush),
        .pc_in(pc_in), .instr_in(pipe_instr), .pc_out(pipe_pc_out), .instr_out(pipe_instr_out));
    wire [31:0] ex_pc;
    wire ex_reg_wr;
    id_ex u_id_ex (.clk(clk), .rst(rst), .stall(pc_stall), .flush(flush),
        .pc_in(pc_in), .pc_out(ex_pc), .rs1_in(5'd1), .rs1_out(),
        .rs2_in(5'd2), .rs2_out(), .rd_in(5'd3), .rd_out(),
        .funct3_in(3'd7), .funct3_out(), .mem_rd_in(1'b1), .mem_rd_out(),
        .mem_wr_in(1'b1), .mem_wr_out(), .reg_wr_in(1'b1), .reg_wr_out(ex_reg_wr),
        .branch_in(1'b1), .branch_out(), .jal_in(1'b1), .jal_out(), .jalr_in(1'b1), .jalr_out(),
        .arith_in(1'b1), .arith_out(), .alu_src_in(1'b1), .alu_src_out(),
        .alu_a_sel_in(2'd2), .alu_a_sel_out(), .alu_funct3_in(3'd7), .alu_funct3_out(),
        .link_in(1'b1), .link_out(), .mem_to_reg_in(1'b1), .mem_to_reg_out(),
        .rs1_data_in(32'd11), .rs1_data_out(), .rs2_data_in(32'd22), .rs2_data_out(),
        .imm_in(32'd33), .imm_out());

    reg bp_taken = 0;
    wire predict;
    bp u_bp(clk, rst, bp_taken, predict);
    integer f;
    initial begin
        rst = 1; #1;
        check(pc_out, 0, "asynchronous PC reset");
        check(pipe_instr_out, 0, "IF/ID reset");
        check(ex_reg_wr, 0, "ID/EX reset");
        @(negedge clk); rst = 0;

        alu_check(0,0,32'hffffffff,1,0);
        alu_check(0,1,5,7,32'hfffffffe);
        alu_check(1,0,1,33,2);
        alu_check(2,0,32'h80000000,1,1);
        alu_check(3,0,32'h80000000,1,0);
        alu_check(4,0,32'h55aa55aa,32'hff00ff00,32'haaaaAAAA);
        alu_check(5,0,32'h80000000,31,1);
        alu_check(5,1,32'h80000000,31,32'hffffffff);
        alu_check(6,0,32'h55aa55aa,32'hff00ff00,32'hffaaFFaa);
        alu_check(7,0,32'h55aa55aa,32'hff00ff00,32'h55005500);
        a = 32'hffffffff; b = 1;
        for (f = 0; f < 8; f = f + 1) begin
            funct3 = f; #1;
            case (f)
                1, 4, 7: check(taken, 1, "branch true");
                default: check(taken, 0, "branch false/reserved");
            endcase
        end
        a = 7; b = 7; funct3 = 0; #1; check(taken, 1, "BEQ");
        funct3 = 1; #1; check(taken, 0, "BNE equal");
        funct3 = 5; #1; check(taken, 1, "BGE equal");
        funct3 = 7; #1; check(taken, 1, "BGEU equal");

        sources(32'h00708113,1,0);
        check(dec_arith,0,"ADDI ignores bit 30");
        sources(32'h123450b7,0,0); check(alu_a_sel,2,"LUI selects zero");
        sources(32'h12345097,0,0); check(alu_a_sel,1,"AUIPC selects PC");
        sources(32'h008000ef,0,0); check(link,1,"JAL link");
        sources(32'h00708167,1,0); check(jalr,1,"JALR decode");
        sources(32'h002081b3,1,2); check(alu_src,0,"register ALU source");
        sources(32'h0020a023,1,2); check(mem_wr,1,"store decode");
        check(alu_funct3,0,"store address uses ADD");
        sources(32'h00208463,1,2); check(branch,1,"branch decode");
        instr = 32'hfff00093; #1; check(imm_i,32'hffffffff,"I immediate");
        check(dec_arith,0,"negative ADDI ignores bit 30");
        instr = 32'hfe112e23; #1; check(imm_s,32'hfffffffc,"S immediate");
        instr = 32'hfe049ee3; #1; check(imm_b,32'hfffffffc,"B immediate");
        instr = 32'hfffff0b7; #1; check(imm_u,32'hfffff000,"U immediate");
        instr = 32'hffdff0ef; #1; check(imm_j,32'hfffffffc,"J immediate");
        instr = 32'h4010d113; #1; check(dec_arith,1,"SRAI decode");
        instr = 0; #1; check(reg_wr,0,"unknown opcode has no side effects");

        load = 1; #1; check(stall,0,"load x0 does not stall");
        ex_rd = 7; src2 = 7; #1; check(stall,1,"load-use rs2");
        src2 = 0; src1 = 7; #1; check(stall,1,"load-use rs1");
        load = 0; #1; check(stall,0,"non-load does not stall");
        wb_rd = 7; ex_wr = 1; wb_wr = 1; #1;
        check(forward_a,2,"EX/MEM forwarding priority");
        ex_wr = 0; #1; check(forward_a,1,"MEM/WB forwarding");
        wb_rd = 0; src1 = 0; ex_rd = 0; ex_wr = 1; #1;
        check(forward_a,0,"x0 never forwarded");
        src2 = 9; ex_rd = 9; #1; check(forward_b,2,"store operand forwarding");

        @(negedge clk); rf_wr = 1; rf_rd = 0; rf_data = 99;
        tick; check(rf_out1,0,"x0 ignores writes");
        @(negedge clk); rf_rd = 5; rf_rs1 = 5; #1;
        check(rf_out1,99,"WB-to-ID bypass before edge");
        tick; @(negedge clk); rf_wr = 0; #1;
        check(rf_out1,99,"stored register"); check(rf_out2,0,"x0 stays zero");

        store(0,11); read(0,11); check(single_out,11,"single word memory");
        store(4096,22); read(4096,22); check(single_out,0,"single memory bounds");
        read(0,11); store(8192,99); read(0,11); read(8192,0); read(4100,0);
        read(3,11); // Low address bits are ignored, matching the original.
        dm_rd = 0; #1; check(data_out,0,"disabled memory read");

        @(negedge clk); rst = 1; #1; rst = 0; pc_in = 100; pipe_instr = 32'h123;
        tick; check(pc_out,4,"PC increments"); check(pipe_instr_out,32'h123,"IF/ID captures");
        check(ex_reg_wr,1,"ID/EX captures");
        @(negedge clk); pc_stall = 1; pipe_instr = 32'h456;
        tick; check(pc_out,4,"PC stalls"); check(pipe_instr_out,32'h123,"IF/ID holds");
        check(ex_reg_wr,0,"load-use inserts bubble"); check(ex_pc,0,"bubble clears payload");
        @(negedge clk); pc_wr = 1; flush = 1;
        tick; check(pc_out,100,"redirect wins over stall");
        check(pipe_instr_out,0,"flush wins over stall"); check(ex_reg_wr,0,"EX flush");
        @(negedge clk); pc_stall = 0; pc_wr = 0; flush = 0;

        rst = 1; #1; rst = 0; bp_taken = 1;
        tick; check(predict,0,"weakly not taken");
        tick; check(predict,1,"weakly taken");
        repeat (5) tick; check(predict,1,"predictor saturates high");
        @(negedge clk); bp_taken = 0;
        tick; check(predict,1,"strongly taken decrements");
        tick; check(predict,0,"weakly taken decrements");
        repeat (5) tick; check(predict,0,"predictor saturates low");
        $display("[components] PASS");
        $finish;
    end
    initial begin #20000; $fatal(1,"component regression timed out"); end
endmodule
`default_nettype wire
