`timescale 1ns/1ps
`default_nettype none
module hdu (
    input wire id_ex_mem_rd,
    input wire [4:0] id_ex_rd, if_id_rs1, if_id_rs2,
    output wire stall
);
    assign stall = id_ex_mem_rd && id_ex_rd != 0 &&
                   (id_ex_rd == if_id_rs1 || id_ex_rd == if_id_rs2);
endmodule
`default_nettype wire
