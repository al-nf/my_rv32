`timescale 1ns/1ps
`default_nettype none
// Each test gets its own CPU and memory, just as in the original Cyclesim suite.
module cpu_case #(parameter PROGRAM = "test/program.hex", parameter CYCLES = 50) (
    input wire clk,
    output reg done = 0
);
    reg rst = 0;
    wire [4:0] rd;
    wire [31:0] data;
    wire wr;
    reg [31:0] observed [0:31];
    reg [31:0] expected [0:31];
    reg [31:0] checked = 0;
    integer i, stalls, redirects;
    top #(.PROGRAM_FILE(PROGRAM)) dut (.clk(clk), .rst(rst), .pc(),
        .branch_target_w(), .actual_taken_w(), .wb_rd(rd), .wb_data(data), .wb_reg_wr(wr));

    task want;
        input integer r;
        input [31:0] value;
        begin expected[r] = value; checked[r] = 1; end
    endtask

    initial begin
        for (i = 0; i < 32; i = i + 1) observed[i] = 0;
        case (PROGRAM)
            "test/program_beq.hex": begin
                want(1,0); want(2,0); want(3,0); want(4,7); want(5,0);
            end
            "test/program_blt.hex": begin
                want(1,32'hffffffff); want(2,1); want(3,0); want(4,7);
            end
            "test/program_fwd.hex": begin want(1,5); want(2,8); want(3,9); end
            "test/program_ls.hex": begin want(1,7); want(2,7); want(3,8); end
            "test/program_ls_off.hex": begin want(1,42); want(2,42); want(3,43); end
            "test/program_alu.hex": begin
                want(1,5); want(2,32'hfffffffe); want(3,7); want(4,32'ha0);
                want(5,32'h07ffffff); want(6,32'hffffffff); want(7,32'hfffffffb);
                want(8,32'hffffffff); want(9,4); want(10,1);
            end
            "test/program_lui.hex": begin want(1,32'h12345000); want(2,4); want(3,32'h1008); end
            "test/program_jump.hex": begin
                want(1,4); want(2,16); want(3,4); want(4,16); want(6,20); want(10,0); want(11,0);
            end
            "test/program_hazards.hex": begin
                want(0,0); want(1,42); want(2,1); want(3,42); want(4,43); want(5,43);
                want(6,7); want(7,42); want(8,42); want(9,0); want(10,9);
            end
            default: $fatal(1, "missing expectations for %0s", PROGRAM);
        endcase
        stalls = 0; redirects = 0;
        rst = 1;
        repeat (2) @(negedge clk);
        rst = 0;
        repeat (CYCLES) begin
            // Sample the WB transaction consumed on this edge, before NBA updates.
            @(posedge clk);
            if (wr) begin
                if ((^rd === 1'bx) || (^data === 1'bx))
                    $fatal(1, "%0s: unknown writeback", PROGRAM);
                observed[rd] = data;
            end
            if (dut.stall) stalls = stalls + 1;
            if (dut.actual_taken_w) redirects = redirects + 1;
        end
        @(negedge clk);
        for (i = 0; i < 32; i = i + 1) begin
            if (checked[i] && observed[i] !== expected[i])
                $fatal(1, "%0s x%0d: got %08h expected %08h", PROGRAM, i, observed[i], expected[i]);
        end
        if (dut.u_rf.regs[0] !== 0) $fatal(1, "%0s: x0 modified", PROGRAM);
        if (PROGRAM == "test/program_hazards.hex") begin
            if (stalls == 0 || redirects == 0) $fatal(1, "hazard regression did not exercise stalls/redirects");
            if (dut.u_dmem.cells[1] !== 43 || dut.u_dmem.cells[2] !== 42)
                $fatal(1, "hazard regression: incorrect stores");
        end
        $display("[%0s] PASS", PROGRAM);
        done = 1;
    end
endmodule

module tb_cpu;
    reg clk = 0;
    always #5 clk = ~clk;
    wire [8:0] done;
    cpu_case #("test/program_beq.hex") c0(clk, done[0]);
    cpu_case #("test/program_blt.hex") c1(clk, done[1]);
    cpu_case #("test/program_fwd.hex") c2(clk, done[2]);
    cpu_case #("test/program_ls.hex") c3(clk, done[3]);
    cpu_case #("test/program_ls_off.hex") c4(clk, done[4]);
    cpu_case #("test/program_alu.hex", 60) c5(clk, done[5]);
    cpu_case #("test/program_lui.hex") c6(clk, done[6]);
    cpu_case #("test/program_jump.hex") c7(clk, done[7]);
    cpu_case #("test/program_hazards.hex", 100) c8(clk, done[8]);
    initial begin
        wait (&done);
        $display("[cpu] PASS (all nine program regressions)");
        $finish;
    end
    initial begin #20000; $fatal(1, "CPU regression timed out"); end
endmodule
`default_nettype wire
