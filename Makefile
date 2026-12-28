# Neo Geo disassembly, shared kit. The game is described in game.json (written by tools/intake.py).
# Put your own dumps in roms/ (git-ignored); see HOW_TO_DISASSEMBLE.md.
PY ?= python3
# another version of the same game has its own folder and Makefile, which sets these two (see tools/config.py)
T ?= tools
HINTS ?= $(T)/hints.txt

.PHONY: all roms-check source check hidden stats missed ram-access relocate doubtful cover m1-source m1-check music \
	gfx-source gfx-check bank-source bank-check unused samples-table samples-source samples-check ngcd-files consistency builds-source builds-check

all: check

# SHA-1 of every input file
roms-check:
	sha1sum -c roms.sha1

build/prom.mame: game.json $(wildcard roms/mvs/*)
	$(PY) $(T)/build.py prom

# regenerate src/ from the dump and symbols/ (OVERWRITES src/)
source: build/prom.mame
	$(PY) $(T)/gen_source.py $< src $(HINTS)

# rebuild the P ROMs and compare them with the dumps
check:
	$(PY) $(T)/build.py program

# the other versions of the game ("builds" in game.json), with the names of the main one: run it after `make source`
builds-source: build/prom.mame
	$(PY) tools/port.py all
builds-check:
	$(PY) tools/port.py check

# candidates for debug switches, hidden menus and button codes
hidden: build/prom.mame
	$(PY) $(T)/hidden.py $< build/hidden.md

stats: build/prom.mame
	$(PY) $(T)/stats.py $< src coverage

# code that ran in MAME and that the tracer missed
missed: build/prom.mame
	$(PY) $(T)/missed.py $< coverage

ram-access:
	$(PY) $(T)/ram_access.py src build/ram_access.csv build/ram_map.csv

# test build with every module moved
relocate:
	$(PY) $(T)/relocate.py src build/reloc

# long MAME job, no attention needed
cover: build/prom.mame
	$(PY) $(T)/mame.py cover

m1-source:
	$(PY) $(T)/gen_m1.py $$($(PY) $(T)/config.py sound.rom roms/mvs/) m1/names.csv m1/m1.asm
m1-check:
	$(PY) $(T)/build.py sound
music:
	$(PY) $(T)/music.py $$($(PY) $(T)/config.py sound.rom roms/mvs/) docs/music_table.md

gfx-source:
	$(PY) $(T)/gfx.py extract roms/mvs build/gfx
gfx-check:
	$(PY) $(T)/gfx.py build build/gfx build/gfx_rom
	$(PY) $(T)/build.py compare build/gfx_rom $$(ls build/gfx_rom)

doubtful:
	$(PY) $(T)/doubtful_labels.py src

# program ROMs switched at $200000 (Pulstar)
bank-source:
	$(PY) $(T)/bank_source.py source
bank-check:
	$(PY) $(T)/bank_source.py check

unused:
	$(PY) $(T)/unused_sheets.py

samples-table:
	$(PY) $(T)/sample_table.py $$($(PY) $(T)/config.py sound.rom roms/mvs/) roms/mvs m1/names.csv m1/samples.csv
samples-source:
	$(PY) $(T)/samples.py extract roms/mvs m1/samples.csv build/samples
samples-check:
	$(PY) $(T)/samples.py build m1/samples.csv build/samples build/samples_rom
	$(PY) $(T)/build.py compare build/samples_rom $$(ls build/samples_rom)

# Neo Geo CD part: wait for the owner's go (all games start it together)
ngcd-files: roms/ngcd/track01.bin
	$(PY) $(T)/ngcd_extract.py $< build/ngcd/files build/ngcd/files.csv

consistency: build/prom.mame
	$(PY) $(T)/check_repo_consistency.py --roundtrip

# targets of this game only
-include game.mk
