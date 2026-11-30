`timescale 1ns/1ps
`default_nettype none
module rf (
    input wire clk,
    input wire [4:0] rs1, rs2, rd,
    input wire [31:0] data_in,
    input wire reg_wr,
    output wire [31:0] data_out1, data_out2
);
    reg [31:0] regs [0:31];
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) regs[i] = 0;
    end
    wire write_enable = reg_wr && rd != 0;
    always @(posedge clk) begin
        if (write_enable) regs[rd] <= data_in;
    end
    // WB-to-ID bypass handles a read in the same cycle as writeback.
    assign data_out1 = rs1 == 0 ? 32'b0 :
                     ((write_enable && rs1 == rd) ? data_in : regs[rs1]);
    assign data_out2 = rs2 == 0 ? 32'b0 :
                     ((write_enable && rs2 == rd) ? data_in : regs[rs2]);
endmodule
`default_nettype wire
