`timescale 1ns/1ps
`default_nettype none
module branch_cmp (
    input wire [31:0] rs1_data, rs2_data,
    input wire [2:0] funct3,
    output reg taken
);
    always @* begin
        case (funct3)
            3'b000: taken = rs1_data == rs2_data;
            3'b001: taken = rs1_data != rs2_data;
            3'b100: taken = $signed(rs1_data) < $signed(rs2_data);
            3'b101: taken = $signed(rs1_data) >= $signed(rs2_data);
            3'b110: taken = rs1_data < rs2_data;
            3'b111: taken = rs1_data >= rs2_data;
            default: taken = 0;
        endcase
    end
endmodule
`default_nettype wire
