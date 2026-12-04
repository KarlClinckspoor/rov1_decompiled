# Build Ultima: Runes of Virtue (USA) from source with RGBDS 1.0 and compare it with the original.
#   make            assemble and link build/rov1.gb
#   make compare    ...and check it is byte-identical to the original (SHA-1)
#   make check      round-trip the disassembler's output with the in-repo encoder (no RGBDS needed)
#   make disasm     regenerate src/bank_*.asm and assets/ from baserom.gb (until the source is edited by hand)
#   make assets     extract assets/ (data regions) from baserom.gb, plus the editable forms: maps
#                   (assets/maps/*.txt), talk text (assets/text/talk.txt), graphics (assets/gfx/*.png).
#                   Needed once after cloning; `make` turns edits back into the pieces
ROM  := build/rov1.gb
SHA1 := 8d911cbbc6bd1518a85282def7f01d3add16e596
SRCS := $(wildcard src/bank_*.asm)
OBJS := $(patsubst src/%.asm,build/%.o,$(SRCS))
PYTHON ?= python3
EDITABLE := $(wildcard assets/maps/*.txt assets/text/*.txt assets/gfx/*.png)

all: $(ROM)

compare: $(ROM)
	@$(PYTHON) tools/check_rom.py $(ROM)

$(ROM): $(OBJS)
	rgblink -p 0xFF -n build/rov1.sym -m build/rov1.map -o $@ $(OBJS)

build/%.o: src/%.asm src/hardware.inc src/constants.inc build/assets.stamp | build
	rgbasm -o $@ $<

# rebuild the INCBINed pieces from the editable maps and graphics (rewrites only what changed)
build/assets.stamp: $(EDITABLE) tools/assets_build.py gfx.csv | build
	$(PYTHON) -I tools/assets_build.py build
	touch $@

build:
	mkdir -p build

check:
	$(PYTHON) -I tools/gb_dis.py --check
	$(PYTHON) -I tools/assets_build.py check

disasm:
	$(PYTHON) -I tools/gb_dis.py --write

assets:
	$(PYTHON) -I tools/extract_assets.py
	$(PYTHON) -I tools/assets_build.py extract

clean:
	rm -rf build

.PHONY: all compare check disasm assets clean
