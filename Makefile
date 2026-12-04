# Build Ultima: Runes of Virtue (USA) from source with RGBDS 1.0 and compare it with the original.
#   make            assemble and link build/rov1.gb
#   make compare    ...and check it is byte-identical to the original (SHA-1)
#   make check      round-trip the disassembler's output with the in-repo encoder (no RGBDS needed)
#   make disasm     regenerate src/bank_*.asm and assets/ from baserom.gb (until the source is edited by hand)
#   make assets     extract assets/ (data regions) from baserom.gb; needed once after cloning
ROM  := build/rov1.gb
SHA1 := 8d911cbbc6bd1518a85282def7f01d3add16e596
SRCS := $(wildcard src/bank_*.asm)
OBJS := $(patsubst src/%.asm,build/%.o,$(SRCS))
PYTHON ?= python3

all: $(ROM)

compare: $(ROM)
	@$(PYTHON) tools/check_rom.py $(ROM)

$(ROM): $(OBJS)
	rgblink -p 0xFF -n build/rov1.sym -m build/rov1.map -o $@ $(OBJS)

build/%.o: src/%.asm src/hardware.inc src/constants.inc | build
	rgbasm -o $@ $<

build:
	mkdir -p build

check:
	$(PYTHON) -I tools/gb_dis.py --check

disasm:
	$(PYTHON) -I tools/gb_dis.py --write

assets:
	$(PYTHON) -I tools/extract_assets.py

clean:
	rm -rf build

.PHONY: all compare check disasm assets clean
