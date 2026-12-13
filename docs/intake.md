# Intake (Stage 0, 2026-12-13)

What the dumps are, measured with the tools of this repository. SHA-1 of every input: `roms.sha1`
(`make roms-check`); the CD files: `ngcd/files.csv` (`make ngcd-files`). Tags as in `ROADMAP.md`.

## MVS cartridge (MAME `sengoku2`)

| File | Size | CRC32 | Content |
|---|---|---|---|
| `040-p1.p1` | 1,048,576 | `6DDE02C2` | 68000 program, MAME order (words byte-swapped) |
| `040-s1.s1` | 131,072 | `CD9802A3` | fix tiles |
| `040-m1.m1` | 131,072 | `D4DE4BCA` | Z80 sound program |
| `040-v1.v1` | 2,097,152 | `71CB4B5D` | ADPCM samples |
| `040-v2.v2` | 1,048,576 | `C5CECE01` | ADPCM samples |
| `040-c1.c1` / `c2.c2` | 2,097,152 each | `FAA8EA99` / `87D0EC65` | sprite tiles, first bank |
| `040-c3.c3` / `c4.c4` | 524,288 each | `24B5BA80` / `1C9E9930` | sprite tiles, second bank |

- P ROM: 1 MB, used up to `$0EE12F` (the rest `$FF`); no reference to the P2 bank register
  `$2FFFF0` (the long never appears in the image), so no bank switching (C for the immediate, I for
  code that would build the address).
- Header (C, bytes read; field names W from `symbols/bios/cart_header.csv`): `NEO-GEO` + system
  version `$01`, NGH `$0040`, P ROM size `$00100000`, backup RAM at `$00100000`, `$0100` bytes saved,
  eyecatcher byte `$114` = 0 (the system ROM draws it), tile bank `$115` = `$AF`, soft DIP tables
  Japan `$000800`, USA `$0009AC`, Europe `$000B58`, entries USER `$00105C`, PLAYER_START `$000F72`,
  DEMO_END `$001048`, COIN_SOUND `$001054`; security code word at `$182` = `$00000EF8`.
- Vectors: SSP `$0010F300`, then vectors into the system ROM (`$C00402`, `$C00408`, ...), like
  every cartridge (C for the first four).

## Neo Geo CD (Sengoku Denshou 2, Japan (En,Ja))

CUE + 33 BIN files: track 1 MODE1/2352 data (13,592,208 bytes, 5,779 sectors, CRC32 `6EFBFA46`,
the same dump as Red Blood), tracks 2-33 audio (CD music). Only track 1 is used here.
Volume `SENGOKU2`, 26 files (`tools/ngcd_extract.py`, C):

| File | Size | What it is (tag) |
|---|---|---|
| `P040.PRG` | 1,048,576 | 68000 program (C: same header as the P ROM) |
| `P040.FIX` | 131,072 | fix tiles: **identical to `040-s1.s1`** (C) |
| `P040.Z80` | 65,200 | Z80 sound program: 707 of 937 32-byte windows found in `040-m1.m1` (C), a reworked driver (I) |
| `TITLE.SPR`, `AREA1-4.SPR`, `JOUCHU.SPR`, `STAFF.SPR` | 51,968 to 3,677,056 | sprite tiles (C, below) |
| `1ST`-`4ST`, `DEMO`, `JYOU` `.PCM` | 524,288 each | ADPCM samples: most 256-byte windows found in the V ROMs (556 of 679 sampled, C); the rest to explain (I: CD-only or re-cut samples) |
| `.PAT` (same six names) | 1,088-1,648 | sample patch / address tables for the matching `.PCM` (I) |
| `IPL.TXT` | 132 | boot load list (W: NeoGeoDev wiki, Making an ISO file) |
| `ABS.TXT`, `BIB.TXT`, `CPY.TXT` | ~30 | ISO 9660 abstract / bibliographic / copyright files: "... by SNK corporation" |

`IPL.TXT` (C, the file): `P040.FIX,0,0` / `JOUCHU.SPR,0,0` / `TITLE.SPR,3,84000` / `P040.Z80,0,0` /
`JYOU.PCM,0,0` / `JYOU.PAT,0,0` / `3ST.PCM,1,0` / `3ST.PAT,1,0` / `P040.PRG,0,0` (file, bank,
offset). `JOUCHU` ("resident", I from the Japanese) is loaded once; `TITLE` goes on top of it at bank 3,
`$84000`; the `AREAn.SPR` and the other `.PCM` are loaded by the program between areas (I).

### Program: `P040.PRG` against the P ROM

- Byte order settled: `P040.PRG` is in 68000 order; it equals the **byte-swapped** P ROM in its
  header (`$100-$13F`) except three of the four entry jumps (C). Red Blood's README calls `.PRG` little-endian;
  its own injector reads it big-endian, which is right.
- Same size (1 MB) but a different layout: only 17.9 % of the bytes are equal at the same address
  and 14.7 % of the 32-byte windows of the PRG are found anywhere in the P ROM (C). The commonest
  shifts between matching windows are 0, +12,212 and about -65,536 bytes (C). Entry points moved:
  USER `$105C` -> `$1040`, DEMO_END `$1048` -> `$102C`, COIN_SOUND `$1054` -> `$1038`; PLAYER_START
  stays `$0F72` (C). So the port is a relinked build, not a patch: names must be ported by aligning
  traced instructions with address operands masked (Stage 4), not by byte offsets.

### Sprites: `.SPR` against the C ROMs

- Format (C, `tools/spr_match.py`): for each 16-bit word index i, a `.SPR` holds the 4 bytes
  `c_odd[2i+1], c_odd[2i], c_even[2i+1], c_even[2i]` (c1/c2 for the first bank, c3/c4 for the second).
  With that conversion **every one of the 45,595 `.SPR` tiles is an MVS tile** (0 missing).
- The C ROMs hold 40,960 tiles (39,226 distinct); the CD files use 38,298 distinct ones, so 928
  distinct MVS tiles are not on the CD (C for the count; I: unused tiles, or tiles of the cartridge
  eyecatcher bank `$AF` and other cartridge-only screens: to check in Stage 3).
- Tiles appear in several files (45,595 tile slots for 38,298 distinct tiles): the per-area loads
  repeat what each area needs (C for the count).
