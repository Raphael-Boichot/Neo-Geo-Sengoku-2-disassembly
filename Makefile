# Sengoku 2 disassembly (MVS, then Neo Geo CD)
# Put your own dumps in roms/ (git-ignored):
#   roms/mvs/040-*.*        the MAME `sengoku2` set, unzipped
#   roms/ngcd/track01.bin   the data track of the CUE + BIN image (MODE1/2352)
PY ?= python3

.PHONY: roms-check ngcd-files spr-map

all: check

# SHA-1 of every input file (roms.sha1)
roms-check:
	sha1sum -c roms.sha1

# extract the files of the CD data track to build/ngcd/files and check them against ngcd/files.csv
ngcd-files: roms/ngcd/track01.bin
	$(PY) tools/ngcd_extract.py $< build/ngcd/files build/ngcd/files.csv
	diff ngcd/files.csv build/ngcd/files.csv && echo "OK ngcd files"

# which MVS sprite tile every .SPR tile is (build/ngcd/spr_map.csv)
spr-map: ngcd-files
	$(PY) tools/spr_match.py match build/ngcd/spr_map.csv roms/mvs/040-c1.c1 roms/mvs/040-c2.c2 \
		roms/mvs/040-c3.c3 roms/mvs/040-c4.c4 -- build/ngcd/files/*.SPR

# ---------------------------------------------------------------- P ROM (68000)
AS := m68k-linux-gnu-as -m68000 --register-prefix-optional
LD := m68k-linux-gnu-ld -Ttext=0x000000 -e 0x000122 --oformat binary
P1_SHA1 := e432e63feb88c71629ec96aa84650dcfe356a551

.PHONY: check source stats missed rom-map consistency dead-code

# figures in the docs, symbols, links, no SNK file tracked, src/ fresh and identical rebuild
consistency:
	$(PY) tools/check_repo_consistency.py --roundtrip

check: build/040-p1.p1
	$(PY) tools/romtool.py check $< $(P1_SHA1)

build/p1.o: $(wildcard src/*.s src/*.inc)
	@mkdir -p build
	$(AS) -I src -al=build/p1.lst -o $@ src/p1.s

build/p1.bin: build/p1.o
	$(LD) -o $@ $<

# MAME order (16-bit words byte-swapped)
build/040-p1.p1: build/p1.bin
	$(PY) tools/romtool.py swap $< $@

# regenerate src/ from the dump (OVERWRITES src/): trace, labels, assemble-compare loop
source: roms/mvs/040-p1.p1
	$(PY) tools/gen_source.py $< src tools/hints.txt

stats: roms/mvs/040-p1.p1
	$(PY) tools/stats.py $< src coverage

missed: roms/mvs/040-p1.p1
	$(PY) tools/missed.py $< coverage

# P ROM byte map from the trace, coverage/ and build/romreads/*.csv (fast runs with ROMREADS=)
rom-map: roms/mvs/040-p1.p1
	$(PY) tools/rom_map.py docs/rom_map.png --csv build/rom_map.csv

dead-code: src/p1.s
	$(PY) tools/dead_code.py docs/dead_code.md
