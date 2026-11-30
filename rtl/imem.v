`timescale 1ns/1ps
`default_nettype none
module imem #(parameter SIZE = 1024, parameter PROGRAM_FILE = "test/program.hex") (
    input wire [31:0] address,
    output wire [31:0] data_out
);
    reg [31:0] words [0:SIZE-1];
    wire [29:0] word_address = address[31:2];
    integer i;
`ifndef SYNTHESIS
    reg [4095:0] program_path;
    integer fd, ch, digit, digits, count, line_number, trailing_space;
    reg [31:0] word_value;
    // Strict simulation loader: one eight-digit word per nonempty line.
    // Leading/trailing whitespace, CRLF and a missing final newline are OK.
    task finish_line;
        begin
            if (digits != 0) begin
                if (digits != 8)
                    $fatal(1, "%0s:%0d: expected an 8-digit hexadecimal instruction", program_path, line_number);
                if (count >= SIZE)
                    $fatal(1, "imem: program exceeds configured memory size (%0d)", SIZE);
                words[count] = word_value;
                count = count + 1;
            end
            digits = 0;
            trailing_space = 0;
            word_value = 0;
            line_number = line_number + 1;
        end
    endtask
`endif
    initial begin
`ifdef SYNTHESIS
        // Supply a full SIZE-word image for synthesis. make synth pads it.
        // Mixing procedural defaults and $readmemh can overwrite loaded
        // words in synthesis tools, even when simulation preserves them.
        if (PROGRAM_FILE != "") $readmemh(PROGRAM_FILE, words);
`else
        for (i = 0; i < SIZE; i = i + 1) words[i] = 32'h00000013;
        if (SIZE <= 0) $fatal(1, "imem: SIZE must be positive");
        program_path = PROGRAM_FILE;
        if ($value$plusargs("PROG=%s", program_path)) begin end
        if (program_path != "") begin
            fd = $fopen(program_path, "r");
            if (fd == 0) $fatal(1, "imem: cannot open %0s", program_path);
            digits = 0; count = 0; line_number = 1;
            trailing_space = 0; word_value = 0;
            ch = $fgetc(fd);
            while (ch != -1) begin
                if (ch == 10) finish_line;
                else if (ch == 32 || ch == 9 || ch == 13 || ch == 11 || ch == 12) begin
                    if (digits != 0) trailing_space = 1;
                end else begin
                    digit = -1;
                    if (ch >= 48 && ch <= 57) digit = ch - 48;
                    else if (ch >= 65 && ch <= 70) digit = ch - 65 + 10;
                    else if (ch >= 97 && ch <= 102) digit = ch - 97 + 10;
                    if (digit < 0 || digits >= 8 || trailing_space)
                        $fatal(1, "%0s:%0d: expected an 8-digit hexadecimal instruction", program_path, line_number);
                    word_value = (word_value << 4) | digit;
                    digits = digits + 1;
                end
                ch = $fgetc(fd);
            end
            finish_line;
            $fclose(fd);
        end
`endif
    end
    assign data_out = word_address < SIZE ? words[word_address] : 32'h00000013;
endmodule
`default_nettype wire
