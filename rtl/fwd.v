`timescale 1ns/1ps
`default_nettype none
module fwd (
    input wire [4:0] ex_mem_rd, mem_wb_rd, id_ex_rs1, id_ex_rs2,
    input wire ex_mem_reg_wr, mem_wb_reg_wr,
    output wire [1:0] forward_a, forward_b
);
    // 00: register, 01: MEM/WB, 10: EX/MEM. Newest producer wins.
    function [1:0] pick;
        input [4:0] rs;
        input [4:0] ex_rd, wb_rd;
        input ex_wr, wb_wr;
        begin
            if (ex_wr && ex_rd != 0 && ex_rd == rs)
                pick = 2'b10;
            else if (wb_wr && wb_rd != 0 && wb_rd == rs)
                pick = 2'b01;
            else pick = 2'b00;
        end
    endfunction
    assign forward_a = pick(id_ex_rs1, ex_mem_rd, mem_wb_rd, ex_mem_reg_wr, mem_wb_reg_wr);
    assign forward_b = pick(id_ex_rs2, ex_mem_rd, mem_wb_rd, ex_mem_reg_wr, mem_wb_reg_wr);
endmodule
`default_nettype wire
