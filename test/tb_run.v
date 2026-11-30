`timescale 1ns/1ps
`default_nettype none
module tb_run;
    reg clk = 0;
    reg rst = 0;
    always #5 clk = ~clk;
    wire [31:0] pc, wb_data, branch_target;
    wire [4:0] wb_rd;
    wire wb_reg_wr, taken;
    top dut (.clk(clk), .rst(rst), .pc(pc), .wb_rd(wb_rd), .wb_data(wb_data),
        .wb_reg_wr(wb_reg_wr), .branch_target_w(branch_target), .actual_taken_w(taken));
    integer cycles, i;
    reg [4095:0] vcd_path;
    initial begin
        cycles = 100;
        if ($value$plusargs("CYCLES=%d", cycles)) begin end
        if (cycles <= 0) $fatal(1, "CYCLES must be positive");
        if ($value$plusargs("VCD=%s", vcd_path)) begin
            $dumpfile(vcd_path);
            $dumpvars(0, tb_run);
        end
        rst = 1;
        repeat (2) @(negedge clk);
        rst = 0;
        for (i = 0; i < cycles; i = i + 1) begin
            @(posedge clk);
            if (wb_reg_wr) $display("cycle=%0d pc=%08h x%0d=%08h", i, pc, wb_rd, wb_data);
        end
        @(negedge clk);
        $finish;
    end
endmodule
`default_nettype wire
