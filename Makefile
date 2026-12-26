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

.PHONY: check source relocate stats missed rom-map consistency dead-code pictures music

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

# test build with every module moved, in its own ROM folder build/reloc/roms ("Moved build" in SKILL.md)
relocate:
	$(PY) tools/relocate.py src build/reloc
	@mkdir -p build/reloc/roms/sengoku2
	cp roms/mvs/040-* build/reloc/roms/sengoku2/
	cp build/reloc/040-p1.p1 build/reloc/roms/sengoku2/
	ln -sfn $(CURDIR)/mame/roms/neogeo build/reloc/roms/neogeo
	@[ ! -e mame/roms/aes ] || ln -sfn $(CURDIR)/mame/roms/aes build/reloc/roms/aes

stats: roms/mvs/040-p1.p1
	$(PY) tools/stats.py $< src coverage

missed: roms/mvs/040-p1.p1
	$(PY) tools/missed.py $< coverage

# P ROM byte map from the trace, coverage/ and build/romreads/*.csv (fast runs with ROMREADS=)
rom-map: roms/mvs/040-p1.p1
	$(PY) tools/rom_map.py docs/rom_map.png --csv build/rom_map.csv

dead-code: $(wildcard src/*.s)
	$(PY) tools/dead_code.py docs/dead_code.md docs/not_seen.md

# pictures of the sprites: groups, pictures and frames that no script shows
pictures: build/p1.bin
	$(PY) tools/pictures.py $<

# tunes of the sound ROM (no note is copied)
music: roms/mvs/040-m1.m1
	$(PY) tools/music.py $< docs/music_table.md

# ---------------------------------------------------------------- M1, S1, C, V
.PHONY: m1-source m1-check gfx-source gfx-check samples-source samples-check roms-rebuild

# Z80 sound program: m1/m1.asm from the dump and m1/names.csv (OVERWRITES m1/m1.asm)
m1-source: roms/mvs/040-m1.m1
	$(PY) tools/gen_m1.py $< m1/names.csv m1/m1.asm

# rebuild the sound program with z80asm; the music data ($5B6F on) is taken from the dump
m1-check: roms/mvs/040-m1.m1 m1/m1.asm
	@mkdir -p build
	tail -c +23408 $< > build/m1_music.bin
	z80asm -o build/040-m1.m1 m1/m1.asm
	$(PY) tools/romtool.py check build/040-m1.m1 ecf604d06f01d40b04e285facef66a6ae2d35661

# graphics (S1, C1-C4) as indexed PNG tile sheets in build/gfx, and back
gfx-source:
	$(PY) tools/gfx.py extract roms/mvs build/gfx

gfx-check:
	$(PY) tools/gfx.py build build/gfx build/gfx_rom
	for f in s1.s1 c1.c1 c2.c2 c3.c3 c4.c4; do grep " roms/mvs/040-$$f$$" roms.sha1; done | sed 's|roms/mvs|build/gfx_rom|' | sha1sum -c

# V ROM samples cut along m1/samples.csv in build/samples (.adpcm pieces, .wav to listen to), and back
samples-source:
	$(PY) tools/samples.py extract roms/mvs m1/samples.csv build/samples

samples-check:
	$(PY) tools/samples.py build m1/samples.csv build/samples build/samples_rom
	for f in v1.v1 v2.v2; do grep " roms/mvs/040-$$f$$" roms.sha1; done | sed 's|roms/mvs|build/samples_rom|' | sha1sum -c

# every other ROM from its source, compared with roms.sha1
roms-rebuild: m1-check gfx-source gfx-check samples-source samples-check
