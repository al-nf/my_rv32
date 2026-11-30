# my_rv32

An educational five-stage RISC-V processor written in Verilog-2005. The RTL,
simulation runner, and regression testbenches are native Verilog.

## Build and simulate

Install Icarus Verilog (`iverilog` and `vvp`), then run from the repository root:

```sh
make build
make test
make run
make run PROG=test/program_hazards.hex CYCLES=100 VCD=build/hazards.vcd
```

`make run` prints register writebacks, including the instruction PC and cycle.
Programs contain one eight-digit hexadecimal instruction per nonempty line.
Leading/trailing whitespace, CRLF, and a missing final newline are accepted.
Malformed words, missing files, and programs larger than instruction memory
cause simulation to fail. Empty programs and unused instruction words execute
NOP (`00000013`). The runner defaults to 100 cycles; a self-loop does not stop it.

`make test` runs all nine original program regressions, component checks, and
positive/negative program loader tests. Failures return a nonzero status.
Component checks cover ALU operations, signed/unsigned branches, immediates,
decode, forwarding priority, load-use hazards, register bypass, memory bounds,
pipeline stalls/flushes, PC redirects, and the standalone branch predictor.

With Yosys installed, `make synth` checks and synthesizes `top`, writing
`build/top_synth.v` and `build/synth.log`. It uses the hazard regression ROM
to exercise the datapath; override it with `make synth SYNTH_PROG=path.hex`.
`make clean` removes build outputs.
Tool executables can be overridden with `IVERILOG`, `VVP`, and `YOSYS`.

## RTL interface and pipeline

`rtl/top.v` exposes `clk`, active-high asynchronous `rst`, and the original
writeback/debug outputs:

| Port | Meaning |
| --- | --- |
| `pc` | Instruction PC at the WB stage |
| `wb_rd`, `wb_data`, `wb_reg_wr` | Register writeback transaction; writes to x0 are suppressed |
| `branch_target_w`, `actual_taken_w` | EX-stage control-transfer target and redirect enable |

The `ISIZE` and `DSIZE` parameters set instruction/data memory capacity in
32-bit words (default 1024 each). `PROGRAM_FILE` selects the ROM initialization
file (default `test/program.hex`). In simulation, `+PROG=path` overrides the file.
`make synth` validates and pads `SYNTH_PROG` into `build/program.hex` and sets
`PROGRAM_FILE` to that image. When integrating with another synthesis flow,
set `PROGRAM_FILE` to a file containing exactly `ISIZE` words, padding unused
words with `00000013`; synthesis uses `$readmemh` directly.

The datapath has IF, ID, EX, MEM, and WB stages with separate pipeline-register
modules. EX/MEM forwarding takes priority over MEM/WB forwarding. Stores,
branches, and JALR use forwarded operands; the register file also bypasses WB
to ID. A load-use dependency holds PC and IF/ID and inserts an ID/EX bubble.
Taken branches and jumps resolve in EX and flush both younger stages. A redirect
takes priority over a stall. `rtl/bp.v` retains the original two-bit saturating
predictor as a standalone component; the CPU does not use prediction.

Supported operations match the original implementation: base integer register
and immediate ALU operations, the six conditional branches, LUI, AUIPC, JAL,
JALR, and word loads/stores. This is a teaching CPU, not a complete RV32I
implementation: it has no byte/halfword access handling, traps, CSRs, interrupts,
or system instructions. Decode recognizes load/store opcodes without validating
their width field. Memory addresses discard bits 1:0; out-of-range fetches yield
NOP, data reads yield zero, and data writes are ignored. Unsupported opcodes
have no register or memory side effects.

Pipeline registers and PC reset to zero. Register-file and data-memory arrays
initialize to zero at startup and retain their contents across `rst`, matching
the original simulator's behavior. FPGA support for initial memory contents is
target dependent; an ASIC integration needs its own memory initialization.

`reference/` contains the original ECEN122 lab skeleton used as a design guide.
It is historical material, excluded from the build. `rtl/` is the implementation;
`test/` contains the Verilog testbenches and preserved program images.
