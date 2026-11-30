`timescale 1ns/1ps
`default_nettype none
module alu (
    input wire [31:0] a, b,
    input wire [2:0] funct3,
    input wire arith,
    output reg [31:0] result,
    output wire is_zero
);
    always @* begin
        case (funct3)
            3'b000: result = arith ? a - b : a + b;
            3'b001: result = a << b[4:0];
            3'b010: result = {31'b0, $signed(a) < $signed(b)};
            3'b011: result = {31'b0, a < b};
            3'b100: result = a ^ b;
            3'b101: begin
                if (arith) result = $signed(a) >>> b[4:0];
                else result = a >> b[4:0];
            end
            3'b110: result = a | b;
            3'b111: result = a & b;
            default: result = 0;
        endcase
    end
    assign is_zero = result == 0;
endmodule
`default_nettype wire
