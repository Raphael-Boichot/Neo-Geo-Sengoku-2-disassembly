# Roadmap

Plan for the disassembly of **Sengoku 2** (SNK 1993, NGH 040, MAME set `sengoku2`): first the MVS
cartridge, then the Neo Geo CD release, then (optional) a guide to convert any MVS game to NGCD.
Written 2026-12-13 from the owner's reference list (below) before any ROM work: every fact about
the game here is tagged, and nothing is measured yet. The levels L0-L6 and the working rules are in
[`SKILL.md`](SKILL.md).

Tags: **C** confirmed (read in code or seen in an emulator), **W** public reference (NeoGeoDev wiki,
MAME, data sheets) or one of the owner's repositories below, **I** inferred, **?** doubt / to check.

## Sources this plan is built on

| Repository | What it gives this project |
|---|---|
| [Neo-Geo-sp-s2-bios-disassembly](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly) | The model: a 68000 Neo Geo disassembly taken to L6 with Capstone + GNU as, MAME coverage, symbols as CSV, a generator that rebuilds byte for byte. Sengoku 2 was its main test game (boot, soft DIPs, card save / load by a bot `tools/mame_bot_sengoku2.lua`, eyecatcher bank `$AF`). Its `src/neogeo.inc` and `symbols/ram.csv` name the BIOS RAM and registers the game uses; `docs/game_contract.md` lists what a cartridge may expect from the BIOS. |
| [Neo-Geo-Sengoku-2-Red-Blood](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-Red-Blood) | Hands-on knowledge of both releases: MVS file list and CRC32s, palettes stored as 16-word tables in the P ROM (one palette per character, entry 0 holds the palette number), C ROM and NGCD `.SPR` tile converters, the NGCD track 1 layout (2,352-byte raw sectors, EDC/ECC rebuild, ISO 9660 extraction and rebuild), the NGCD file names (`P040.PRG`, `TITLE.SPR`, `AREA1-4.SPR`, `JOUCHU.SPR`, `STAFF.SPR`), Lua palette monitor for MAME. Matlab / Octave. |
| [Game-Boy-Camera-disassembly](https://github.com/Raphael-Boichot/Game-Boy-Camera-disassembly) | The method at scale: levels L0-L6 with a measurable test each, evidence tags, doubts list, a consistency checker for every quoted number, and **porting names between two builds by instruction alignment** (`tools/port_build.py`: 99 % of the instructions paired between two ROMs that differ in 44 % of their bytes). That is the tool shape for MVS -> NGCD. |

The owner's `References.txt` (uploaded to the project, not in git) sets the order: MVS first, NGCD
second, a generic MVS -> NGCD guide third and optional.

## What Sengoku 2 is made of

### MVS cartridge (MAME `sengoku2`)

| File | Size | Content | Chip side | Tag |
|---|---|---|---|---|
| `040-p1.p1` | 1 MB | 68000 program and data, MAME order (each 16-bit word byte-swapped), mapped `$000000-$0FFFFF` | PROG | W (CRC32 `6DDE02C2`, Red Blood) |
| `040-s1.s1` | 128 KB | fix layer tiles (8x8, 4 bpp), same format as the board `sfix.sfix` | CHA | W |
| `040-m1.m1` | 128 KB ? | Z80 sound program | PROG | W, size ? |
| `040-v1.v1`, `040-v2.v2` | ? | YM2610 ADPCM-A / ADPCM-B samples | PROG | W, sizes ? |
| `040-c1.c1` / `c2.c2` | 2 MB each | sprite tiles 16x16 4 bpp, bit planes split over the odd / even pair | CHA | W (Red Blood) |
| `040-c3.c3` / `c4.c4` | 512 KB each | second sprite bank, same pairing | CHA | W (Red Blood) |

At 1 MB the P ROM needs no P2 bank switch (I: check for writes to `$2FFFF0`). The cartridge header
at `$100` (`NEO-GEO`, NGH, backup RAM pointer, eyecatcher byte `$114` and bank `$115`, soft DIP
tables, entry points USER / PLAYER_START / DEMO_END / COIN_SOUND at `$122-$134`, security code at
`$182`) is documented by the SP-S2 project (`symbols/cart_header.csv`, W).

### Neo Geo CD (track 1 of the CUE + BIN image)

The data track holds ISO 9660 files loaded by the CD BIOS into RAM. Known from Red Blood (W):
`P040.PRG` (program, the CD counterpart of the P ROM), `TITLE.SPR`, `AREA1.SPR`-`AREA4.SPR`,
`JOUCHU.SPR`, `STAFF.SPR` (sprite tiles split in "chapters" loaded between areas, sorted per
character, not in the MVS order). Expected but not listed yet (I): `IPL.TXT` (load list), a `.FIX`,
a `.Z80`, `.PCM` files, the title / logo files, and CD audio tracks for the music. Track 1 CRC32
`6EFBFA46` (the NeoGeo SD Loader dump, W).

Red Blood notes that need checking at intake (?): the text says `.PRG` / `.SPR` are little-endian
16-bit, while `PRG_Palette_injector.m` searches the palettes big-endian in `P040.PRG` and
`Prom_Palette_injector.m` little-endian in the MAME P ROM (which is word-swapped). Most likely the
`.PRG` is plain 68000 order (I); settle it on the first dump. The NGCD port seems to carry code from
Cyber Lip (I, Red Blood) and has sound differences (slash sound, missing scream, missing laugh in EU/US
attract).

## Stages

Each stage ends with a measurable result and a status line in the README. Levels are per component
(P ROM, M1, S1, C, V, then each NGCD file): never one percentage for the whole game.

### Stage 0. Intake and skeleton (small, first)

- [ ] Get the ROMs from the owner (never committed): the MAME `sengoku2` set, the NGCD track 1
      `.bin` + `.cue` (+ audio tracks), and `neogeo.zip` (already uploaded: it has `sp-s2.sp1`,
      `sfix.sfix`, `sm1.sm1`, `000-lo.lo` among other system ROMs).
- [ ] Record size, CRC32, SHA-1 of every file in `roms/README.md`; `.gitignore` `roms/` and `build/`.
- [ ] Settle the questions of "What Sengoku 2 is made of" (sizes, P2 bank, PRG byte order).
- [ ] Copy the SP-S2 toolchain as the starting point: `romtool.py` (swap, hash, check), `trace.py`,
      `gen_source.py`, `stats.py`, `symbols.py`, `mame_coverage.sh`, `coverage.py`, `mame_inputs.lua`,
      the bot `mame_bot_sengoku2.lua`; `neogeo.inc` and the BIOS RAM names (`symbols/ram.csv`, W from
      the wiki + C from SP-S2) as the game's include.
- [ ] Layout: `mvs/` (P ROM `src/`, `symbols/`, `coverage/`, `sm1/`-style `m1/`, `gfx/`), `ngcd/`,
      `tools/`, `docs/`, `ROADMAP.md`, `SKILL.md`, `HOWTO.md`.

### Stage 1. MVS P ROM: rebuild and trace (L0-L2)

- [ ] L0 with no names: Capstone listing -> GNU as (`-m68000 --register-prefix-optional`), link at
      `$000000`, swap back, SHA-1 equal. Keep the SP-S2 raw-word rule for `move.l #imm,dN` -> `moveq`.
- [ ] Tracer seeds: the 64 vectors at `$000-$0FF` (the game's own: VBlank `$64`, timer `$68`), the
      header entry points `$122-$134`, the soft DIP / eyecatcher pointers as data.
- [ ] Teach the tracer Sengoku 2's dispatch idioms (object state machines, `jmp (aN)` through
      pointer tables, `pea`-return, `jsr (d16,pc,dN)`); list every unresolved indirect jump until 0.
- [ ] L1: every byte typed. Expect large data: palettes (16-word blocks, Red Blood lists them by
      character), sprite maps and animations (tile numbers into the C ROMs), level layouts, text.
- [ ] L2 observed: MAME coverage runs on the game CPU (the SP-S2 `mame_coverage.sh` pipe), first
      attract, then the bot through all levels with states every 1,200 frames, 1 and 2 players, each
      character form (human, dog, ninja, tengu), soft DIPs, card save / load, the three country codes.
- [ ] Measure: instructions traced, run, never run (by routine); forced runs kept apart.

### Stage 2. MVS P ROM: names, RAM, editable tree (L3-L5)

- [ ] L4 early (lesson of the Game Boy Camera): work RAM `$100000-$10F2FF` map from the access
      database; BIOS RAM `$10F300+` and registers from SP-S2 names; objects as structs (`OBJ_X` offsets)
      once the object loop is found.
- [ ] L3: name the engine first (main loop, VBlank, sprite list builder, palette upload, fix-layer
      text, sound command queue to the Z80, input, collision), then the game (players, transformations,
      enemies, bosses, areas, time warps). Doubts list per I name.
- [ ] L5: modules per subsystem, no numeric ROM address, relocation test in MAME (insert NOPs early,
      play attract and the first area).
- [ ] Data as editable sources: palettes as text / PNG strips (Red Blood format), sprite maps as
      tables, text in a charmap.

### Stage 3. MVS other ROMs and understanding (L0-L3 for M1, S1, C, V; L6)

- [ ] `040-m1.m1`: Z80 disassembly rebuilt with z80asm, compared with the board `sm1.sm1` driver
      (same SNK driver family? I); sound command list, linked to the 68000 code that sends them.
- [ ] `040-s1.s1` as tile sheets (the SP-S2 `sfix.py`), rebuilt by `make check`.
- [ ] C ROMs: tile sheets rebuilt byte for byte (Red Blood `Crom_to_png` / `png_to_Crom` ported to
      Python), and a sprite atlas cross-referenced with the P ROM sprite maps (which object uses
      which tiles). Eyecatcher bank `$AF` (W, SP-S2).
- [ ] V ROMs: sample table from the M1 driver; samples exported as WAV for identification only.
- [ ] L6: written reference in `docs/` (boot and BIOS contract, engine, object system, each area,
      palettes, sound, unused content, region differences, a ROM map picture).

### Stage 4. NGCD: extract, rebuild, port the names

- [ ] Extract the track 1 files (Red Blood `extract_NGCD_files_from_Bin.m`, ported to Python),
      list every file with its load address from `IPL.TXT` (or the CD BIOS load calls).
- [ ] Rebuild track 1 byte for byte from the files (ISO 9660 + sector headers + EDC/ECC, Red Blood
      `build_Raw_Bin_from_Folder.m` / `edcre_*`): L0 of the container.
- [ ] `P040.PRG` L0: disassemble at its load address, rebuild byte for byte.
- [ ] Port the MVS work: byte map with address operands masked, then instruction alignment of the
      two traces (the Game Boy Camera `port_build.py` method); a name keeps its tag only where the
      bytes match, the rest is CD-specific code to trace and name.
- [ ] Each `.SPR` mapped back to C ROM tiles (Red Blood: every tile is unique, so a hash match is
      enough); `.FIX`, `.Z80`, `.PCM` compared with S1, M1, V.
- [ ] Coverage in MAME `neocdz` (or another CD driver: check which runs the game headless).
- [ ] L6 for the port: loading per area, CD BIOS calls, CD audio, the Cyber Lip leftovers, the
      sound differences noted by Red Blood (explain each from the code).

### Stage 5 (optional). MVS -> NGCD conversion guide

Written from the measured differences of Stage 4, then checked on a second game that exists on both
(a small one first). Chapters planned:

- [ ] Memory: what fits in CD RAM and must be split in loads; where Sengoku 2 cut its chapters.
- [ ] Program: cartridge-only code to replace (P2 bank switch, memory card -> CD backup, BIOS calls
      that differ, the header fields the CD BIOS reads), loading screens and load calls.
- [ ] Graphics: C ROM pair -> `.SPR` (byte order, no plane split), S1 -> `.FIX`, re-sorting tiles
      per load and fixing the tile numbers in the program.
- [ ] Sound: M1 -> `.Z80`, V -> `.PCM`, music to CD audio (or kept on the YM2610).
- [ ] Disc: `IPL.TXT`, title files, ISO 9660, raw sectors, EDC/ECC, CUE; a reference builder.
- [ ] A checklist a person can follow for any game, each item with its Sengoku 2 example.

## Open questions for the owner

- Which ROM files to use (the `neogeo.zip` upload has the BIOS only): the MAME `sengoku2` set and
  the NGCD CUE + BIN, as for Red Blood.
- Tooling language: the SP-S2 project is Python + GNU binutils; Red Blood is Matlab / Octave. Plan
  here: Python for the disassembly pipeline, Red Blood converters ported or called as they are.
- Copy the SP-S2 tools into this repository (simple, diverges) or share them (submodule)? Plan: copy.

## Rules

- No ROM, no extracted file, no rebuilt image in git (SNK's); `make check` works from the SHA-1s.
- Every claim tagged C / W / I / ?; forced runs said to be forced; recompute a number before quoting it.
- Regenerate, rebuild and `make check` before every commit; this file and the README status table move
  together.
- Public references only (SNK ROMs, NeoGeoDev wiki, MAME, the owner's repositories).
