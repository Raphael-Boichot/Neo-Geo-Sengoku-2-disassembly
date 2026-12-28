# Roadmap

Plan for the disassembly of **Sengoku 2** (SNK 1993, NGH 040, MAME set `sengoku2`): first the MVS
cartridge, then the Neo Geo CD release, then (optional) a guide to convert any MVS game to NGCD.
Written 2026-12-13 from the owner's reference list (below). Stage 0 is done, Stage 1 mostly done
(see "Next steps, by payoff"). The practical guide is [`HOW_TO_DISASSEMBLE.md`](HOW_TO_DISASSEMBLE.md). Every fact about the game here is tagged. The levels L0-L6 and the working rules are in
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

Measured at intake (2026-12-13): [docs/intake.md](docs/intake.md) has the sizes, CRC32s, the
header fields and the CD file list; `roms.sha1` and `ngcd/files.csv` hold the SHA-1s. In short (C):

- MVS: P1 1 MB (no P2 bank switch), S1 128 KB, M1 128 KB, V1 2 MB + V2 1 MB, C1/C2 2 MB and C3/C4
  512 KB. Header: NGH `$0040`, eyecatcher by the system ROM with tile bank `$AF`, soft DIP tables for
  Japan, USA and Europe, entries USER `$105C`, PLAYER_START `$0F72`, DEMO_END `$1048`, COIN_SOUND `$1054`.
- NGCD track 1: 26 files. `P040.PRG` (1 MB, 68000 order) is a relinked build of the P ROM, not a
  patch: 17.9 % of its bytes equal at the same address. `P040.FIX` is `040-s1.s1` byte for byte.
  `P040.Z80` is a reworked M1. The six `.PCM` come mostly from the V ROMs. Every tile of the seven
  `.SPR` is an MVS C ROM tile (fixed byte order, `tools/spr_match.py`); 928 distinct MVS tiles are
  not on the CD. Music is on 32 CD audio tracks.

## Stages

Each stage ends with a measurable result and a status line in the README. Levels are per component
(P ROM, M1, S1, C, V, then each NGCD file): never one percentage for the whole game.

### Stage 0. Intake and skeleton: done (2026-12-13)

- [x] ROMs from the owner (never committed): the MAME `sengoku2` set, the NGCD CUE + 33 BINs,
      `neogeo.zip` (system ROMs, `sfix.sfix`, `sm1.sm1`, `000-lo.lo`)
- [x] Size, CRC32, SHA-1 of every file: `roms.sha1` (`make roms-check`), [docs/intake.md](docs/intake.md);
      `.gitignore` covers `roms/`, `build/` and every ROM / CD file extension
- [x] Questions settled: sizes, no P2 bank, PRG byte order (68000 order), `.SPR` byte order, FIX = S1
- [x] CD data track extracted (`tools/ngcd_extract.py`, `make ngcd-check` checks it against
      `ngcd/files.csv`) and every `.SPR` tile mapped to its C ROM tile (`make spr-map`)
- [x] Copied the SP-S2 toolchain (`tools/sp-s2/`, unmodified, commit `60864c8`) as the starting point: `romtool.py` (swap, hash, check), `trace.py`,
      `gen_source.py`, `stats.py`, `symbols.py`, `mame_coverage.sh`, `coverage.py`, `mame_inputs.lua`,
      the bot `mame_bot_sengoku2.lua`; `neogeo.inc` and the BIOS RAM names (`symbols/ram.csv`, W from
      the wiki + C from SP-S2) as the game's include (`include/neogeo.inc`, `symbols/bios/`).
- [x] Layout started: the MVS work at the top level (P ROM `src/`, `symbols/`, `coverage/`, later `m1/`, `gfx/`), `ngcd/`,
      `tools/`, `docs/`, `ROADMAP.md`, `SKILL.md`, `HOWTO.md`.

### Stage 1. MVS P ROM: rebuild and trace (L0-L2): mostly done (2026-12-13)

- [x] L0: `make source` + `make check` rebuild `040-p1.p1` byte for byte (SHA-1 `e432e63f...`)
- [x] Tracer taught the game's idioms: pointer tables, `pea` returns, the task spawner `sub_0028C2`
      (routine in `a0`), MAME addresses as roots, the `Obj_NextState` scripts (pointer at +$F2), and the
      enemy spawn table at `$0435FA`, whose 110 longs carry a type byte above a 24-bit routine address
      (2026-12-15: it hid the area 4 boss family, dragon included, and added 4,761 instructions); the 44 tasks of the enemy-script op 3 table `dat_00E76A` (2026-12-19: 14 were untraced, among them the boss arrivals of areas 2-4, 561 instructions). 45,341<!--f:instructions--> instructions, 0<!--f:unresolved--> unresolved
      computed jumps, 0<!--f:raw_words--> raw words, 14,753<!--f:labels--> labels; 145 spawned routines,
      119<!--f:speculative--> speculative entries kept apart.
- [x] L2 observed, organic: attract, the SP-S2 bot, the varied bot (4 seeds, P2, no-continue), AES
      level select, both VS modes, memory card save and load (`coverage/`, 17<!--f:coverage_runs--> runs, 24,809<!--f:covered--> addresses, 54.7<!--f:coverage_pct--> % of the traced instructions).
- [x] L2 observed, forced (listed apart): AES flag forced on MVS, the debug object viewer
      (`$100001` bit 4). Hidden content: [docs/undocumented.md](docs/undocumented.md); what a player can reach: [docs/menus.md](docs/menus.md), [docs/codes.md](docs/codes.md), [docs/endings.md](docs/endings.md).
- [x] Tools, names and documents aligned with the shared kit of the eight games (2026-12-28).
- [x] Maps: P ROM byte map ([docs/rom_map.png](docs/rom_map.png)), C ROM tile sheets (played /
      never seen), sound command map ([docs/sound.md](docs/sound.md)).
- [x] Reach the late areas: the search bot (`BOT=search`, save / reload segments, two players)
      cleared areas 1-3 with three seeds and plays area 4; a state is kept at every area; traced
      coverage of areas 2 and 3 from those states.
- [ ] The end of area 4, the final boss and the ending; the one-credit ending (owner: no credit lost).
- [ ] Feed every run back to the tracer (`make missed`), regenerate, and measure: instructions
      traced / run / never run by routine.
- [ ] Stage 1 level table in the README.

## Next steps, by payoff

Owner's order (2026-12-22, from the King of the Monsters 2 project): stop confirming enemy names one by one
in MAME; first finish the work that makes the whole program readable and movable, then name the remaining
routines from the code in batches (tag I) and check them in MAME together at the end. The tools come from
the [King of the Monsters 2 disassembly](https://github.com/Raphael-Boichot/Neo-Geo-King-of-the-Monsters-2-disassembly)
(itself adapted from this repository).

1. **RAM names (L4): pass 1 done (2026-12-22).** Every work RAM address that the code uses by its
   absolute address has a name (`symbols/ram.csv`; only `$108000`, the `a5` base, and a BIOS buffer are
   left). Next: object fields per routine family ([docs/objects.md](docs/objects.md)), checks of the I names.
2. **Data as readable tables (L1): passes 1 and 2 done (2026-12-22).** `tools/layout.py` (ported from King
   of the Monsters 2) and `symbols/data_layout.csv`: 5,429<!--f:layout_tables--> tables, 665,105<!--f:layout_bytes--> of the
   668,463<!--f:bytes_data--> data bytes. Pass 1: fixed rows typed by their reader (the `lea table` + read in the code, or the
   words the 68000 read in the MAME runs, `build/romreads/`). Pass 2: the variable records, each with its own
   row kind: the area enemy scripts (`enemyscript`, 1 command a line, in 1<!--f:layout_enemyscript--> block for the 6 scripts),
   the Obj_NextState transition tables (16 bytes a state, 138<!--f:layout_states--> tables) with their
   script heads as pointers, and the animation tree of `dat_080004` (`counted` tables of
   pointers, 44<!--f:layout_counted--> of them, and `anim` scripts, 992<!--f:layout_anim--> runs, one frame or command a line;
   3 scripts that no table points to). Pass 3 (2026-12-26): the sprite frames and
   pictures, 541<!--f:layout_frame--> runs and 2,669<!--f:layout_picture--> pictures ([docs/pictures.md](docs/pictures.md)), the texts and blocks of the
   fix layer, the pages of the text writers, the palettes, the background maps and the demo inputs. Left: short values in the enemy code.
3. **Other ROMs rebuilt (L0-L1 for M1, S1, C, V): done (2026-12-22).** `make roms-rebuild` gives the
   SHA-1 of all 8 files. M1: `tools/gen_m1.py` and `z80dis.py` (ported, same MAKOTO driver as King of the
   Monsters 2 at other addresses) write `m1/m1.asm`, 5,391<!--f:m1_insns--> instructions, rebuilt with z80asm; the music
   data from `$5B6F` on comes from the dump. S1 and C: `tools/gfx.py` (same board layout as King of the
   Monsters 2) writes indexed PNG sheets and back. V: `tools/samples.py` cuts the V ROMs along
   `m1/samples.csv`, made by playing every sound command in MAME and logging the YM2610 address registers
   (`tools/mame_sound_test.lua SAMPLES=`): 176<!--f:samples--> samples, the gaps as pieces of their own. The M1 names
   (107<!--f:m1_names-->, carried over by matching code) and the music format ([docs/music.md](docs/music.md)) followed on 2026-12-26. Next: play the
   tunes of the other sound program left in the ROM.
4. **Source split into movable files (L5): done (2026-12-22).** `src/` has one file per module
   (`symbols/modules.csv`, 8<!--f:modules--> files). `make relocate` builds the program with every file after `header.s` moved,
   and `tools/reloc_compare.sh` compares it with the original in MAME by frame hashes: no difference in attract
   mode (18,000 frames), in areas 1-4 (26,000 frames each from power-on) and in the 110 spawn-table entries forced
   in area 1. Then the boss of each area, the ending, the
   AES level select, the VS mode and the card save and load screens: no difference either, once the scale 1.10 of `Obj_DepthScale`
   ($011A7C, taken for an address) was a number again.
5. **Remaining routines named from the code (L3):** in batches, tagged I. Batch 1 done (2026-12-22): the engine, the four
   player forms, the horse rides and the 44 area events ([docs/stage_scripts.md](docs/stage_scripts.md)), 846 names; every
   routine below $0119F8 has one. Batch 2 done (2026-12-22): the screens module and the states, tables and shared tails
   of the enemies, about 2,200 names. The enemy names of this batch are built from what the state does and what leads to it
   (`Fish_EmergeMove`: moves, after `Fish_Emerge`), so they say less than the ones checked by eye. Labels still called `loc_`
   are branch targets inside a named routine, or data shown as instructions.
6. **One MAME check at the end: done (2026-12-22).** About 400 short runs with fast coverage (`mame_blockcov.lua`): every
   block of the area scripts, the bosses and their deaths, the 110 spawn entries, forced hits, continue and game over, the
   screens between areas, the ending, the viewer and the card copy. 2,167 routines ran and 558 tables were read: tagged C. What is left is in
   [docs/not_seen.md](docs/not_seen.md). The generated enemy names are confirmed as running code, not each one as the best name.

Done before this order: the game finished by the bot (2026-12-14); the 110 spawn-table entries and
their states named with forced MAME runs (2026-12-21/22, [SKILL.md](SKILL.md)). Later: the NGCD
`P040.PRG` port and the MVS -> NGCD guide (stages 4-5).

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

- [x] Extract the track 1 files (`tools/ngcd_extract.py`, done in Stage 0: `ngcd/files.csv`)
- [ ] Load address of every file: `IPL.TXT` for the boot set, the program's CD BIOS load calls for the rest.
- [ ] Rebuild track 1 byte for byte from the files (ISO 9660 + sector headers + EDC/ECC, Red Blood
      `build_Raw_Bin_from_Folder.m` / `edcre_*`): L0 of the container.
- [ ] `P040.PRG` L0: disassemble at its load address, rebuild byte for byte.
- [ ] Port the MVS work: byte map with address operands masked, then instruction alignment of the
      two traces (the Game Boy Camera `port_build.py` method); a name keeps its tag only where the
      bytes match, the rest is CD-specific code to trace and name.
- [x] Each `.SPR` mapped back to C ROM tiles (`make spr-map`: all 45,595 found); `.FIX` = S1
- [ ] `.Z80` against M1 and `.PCM` / `.PAT` against V: what changed and why (the slash sound).
- [ ] Coverage in MAME `neocdz` (boots and plays headless with the CDZ BIOS: checked 2026-12-13).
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

- Tooling language: the SP-S2 project is Python + GNU binutils; Red Blood is Matlab / Octave. Plan
  here: Python for the disassembly pipeline, Red Blood converters ported or called as they are.
- Copy the SP-S2 tools into this repository (simple, diverges) or share them (submodule)? Plan: copy.

## Rules

- No ROM, no extracted file, no rebuilt image in git (SNK's); `make check` works from the SHA-1s.
- Every claim tagged C / W / I / ?; forced runs said to be forced; recompute a number before quoting it.
- Regenerate, rebuild and `make check` before every commit; this file and the README status table move
  together.
- Public references only (SNK ROMs, NeoGeoDev wiki, MAME, the owner's repositories).
