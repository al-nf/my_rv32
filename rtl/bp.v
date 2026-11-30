`timescale 1ns/1ps
`default_nettype none
// Standalone two-bit saturating predictor, retained from the original project.
// The CPU resolves control transfers in EX and does not use this predictor.
module bp (
    input wire clk, rst, taken,
    output wire predict
);
    reg [1:0] counter;
    always @(posedge clk or posedge rst) begin
        if (rst) counter <= 0;
        else if (taken && counter != 3) counter <= counter + 1'b1;
        else if (!taken && counter != 0) counter <= counter - 1'b1;
    end
    assign predict = counter[1];
endmodule
`default_nettype wire
