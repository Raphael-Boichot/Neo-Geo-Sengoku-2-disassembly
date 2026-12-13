# Sengoku 2 disassembly (MVS, then Neo Geo CD)
# Put your own dumps in roms/ (git-ignored):
#   roms/mvs/040-*.*        the MAME `sengoku2` set, unzipped
#   roms/ngcd/track01.bin   the data track of the CUE + BIN image (MODE1/2352)
PY ?= python3

.PHONY: roms-check ngcd-files spr-map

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
