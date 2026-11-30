IVERILOG ?= iverilog
VVP ?= vvp
YOSYS ?= yosys
VFLAGS ?= -g2005 -Wall

RTL := $(sort $(wildcard rtl/*.v))
PROGRAMS := $(wildcard test/*.hex)
PROG ?= test/program.hex
SYNTH_PROG ?= test/program_hazards.hex
CYCLES ?= 100
VCD ?=

.PHONY: all build test run synth clean
all: build
build: build/tb_run

build/tb_run: $(RTL) test/tb_run.v
	@mkdir -p build
	$(IVERILOG) $(VFLAGS) -s tb_run -o $@ $(RTL) test/tb_run.v

build/tb_cpu: $(RTL) test/tb_cpu.v $(PROGRAMS)
	@mkdir -p build
	$(IVERILOG) $(VFLAGS) -s tb_cpu -o $@ $(RTL) test/tb_cpu.v

build/tb_components: $(RTL) test/tb_components.v
	@mkdir -p build
	$(IVERILOG) $(VFLAGS) -s tb_components -o $@ $(RTL) test/tb_components.v

build/tb_imem: rtl/imem.v test/tb_imem.v
	@mkdir -p build
	$(IVERILOG) $(VFLAGS) -s tb_imem -o $@ $^

build/tb_imem_single: rtl/imem.v test/tb_imem.v
	@mkdir -p build
	$(IVERILOG) $(VFLAGS) -s tb_imem -Ptb_imem.SIZE=1 -o $@ $^

build/tb_imem_zero: rtl/imem.v test/tb_imem.v
	@mkdir -p build
	$(IVERILOG) $(VFLAGS) -s tb_imem -Ptb_imem.SIZE=0 -o $@ $^

test: build/tb_cpu build/tb_components build/tb_imem build/tb_imem_single build/tb_imem_zero
	$(VVP) build/tb_cpu
	$(VVP) build/tb_components
	VVP="$(VVP)" sh test/test_loader.sh

run: build/tb_run
	$(VVP) build/tb_run +PROG="$(PROG)" +CYCLES=$(CYCLES) $(if $(VCD),+VCD="$(VCD)")

# Use a nontrivial ROM image so synthesis exercises the full datapath.
synth: $(RTL) $(PROGRAMS)
	@mkdir -p build
	@awk -f scripts/pad_rom.awk "$(SYNTH_PROG)" > build/program.hex
	$(YOSYS) -Q -T -p 'read_verilog $(RTL); chparam -set PROGRAM_FILE "build/program.hex" top; hierarchy -check -top top; synth -top top; check -assert; write_verilog -noattr build/top_synth.v' > build/synth.log
	@tail -n 20 build/synth.log

clean:
	rm -rf build
