# Sengoku 2 only, included by the Makefile
.PHONY: rom-map dead-code pictures roms-rebuild moved-roms ngcd-check spr-map

# P ROM byte map from the trace, coverage/ and build/romreads/*.csv (fast runs with ROMREADS=)
rom-map:
	$(PY) tools/rom_map.py docs/rom_map.png --csv build/rom_map.csv

# code that nothing reaches, names that no run confirmed
dead-code:
	$(PY) tools/dead_code.py docs/dead_code.md docs/not_seen.md

# pictures of the sprites: groups, pictures and frames that no script shows
pictures: check
	$(PY) tools/pictures.py build/p1.bin

# every other ROM from its source, compared with roms.sha1
roms-rebuild: m1-check gfx-source gfx-check samples-source samples-check

# the moved build in its own ROM folder, for tools/reloc_compare.sh
moved-roms: relocate
	@mkdir -p build/reloc/roms/sengoku2
	cp roms/mvs/040-* build/reloc/roms/sengoku2/
	cp build/reloc/040-p1.p1 build/reloc/roms/sengoku2/
	ln -sfn $(CURDIR)/mame/roms/neogeo build/reloc/roms/neogeo
	@[ ! -e mame/roms/aes ] || ln -sfn $(CURDIR)/mame/roms/aes build/reloc/roms/aes

# the files of the CD data track against ngcd/files.csv
ngcd-check: ngcd-files
	diff ngcd/files.csv build/ngcd/files.csv && echo "OK ngcd files"

# which MVS sprite tile every .SPR tile is (build/ngcd/spr_map.csv)
spr-map: ngcd-check
	$(PY) tools/spr_match.py match build/ngcd/spr_map.csv roms/mvs/040-c1.c1 roms/mvs/040-c2.c2 \
		roms/mvs/040-c3.c3 roms/mvs/040-c4.c4 -- build/ngcd/files/*.SPR
