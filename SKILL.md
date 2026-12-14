---
name: neogeo-game-disassembly
description: Disassemble a Neo Geo game (MVS cartridge first, then its Neo Geo CD release) to a byte-exact, named, editable source - levels L0-L6 per ROM, 68000 tracer and MAME coverage, porting names to the CD build. Use in Neo-Geo-Sengoku-2-disassembly or on any Neo Geo game ROM.
---

# Neo Geo game disassembly (prototype, from Sengoku 2)

Prototype written 2026-12-13 from three earlier projects of the owner: the
SP-S2 system ROM disassembly (same CPU, same toolchain, same machine), Sengoku 2 Red Blood (this
game's file formats, MVS and NGCD) and the Game Boy Camera disassembly (levels, evidence, porting
between builds), then updated the same day with what Stage 1 taught. The plan and status are in
`ROADMAP.md`; install steps, commands and traps for people are in `HOW_TO_DISASSEMBLE.md`.

## Inputs (ask for them, never commit them)

- MVS: the MAME set (`sengoku2`): `P` (68000), `S1` (fix tiles), `M1` (Z80), `V` (ADPCM), `C` pairs
  (sprites). Record size, CRC32, SHA-1 of each in `roms/README.md`.
- NGCD: the CUE + BIN dump (NeoGeo SD Loader format: one BIN per track); track 1 is the data track.
- `neogeo.zip` (system ROMs, board fix ROM and sound driver) for MAME runs and comparisons.
- `roms/` and `build/` are git-ignored; `make check` works from the SHA-1s alone. The instructions,
  data and graphics in `src/` stay SNK's (say so in the licence section).

## Levels: one table per component (P, M1, S1, C, V, each NGCD file)

| Level | Meaning | Test |
|---|---|---|
| L0 | source rebuilds the file byte for byte | `make check` prints the SHA-1 |
| L1 | every byte typed: code, data (with row width), text, free | `tools/stats.py` |
| L2 | code proven by recursive descent (0 unresolved indirect jumps) and run in MAME | trace + `coverage/*.txt` |
| L3 | every routine, table and asset named, tagged C / W / I / ?, doubts listed | `symbols/*.csv`, `doubts.csv` |
| L4 | RAM, registers, BIOS RAM and object fields named in the source, no raw operand | stats: raw operand counts |
| L5 | editable tree: modules, no numeric ROM address, relocation run in MAME | relocation test |
| L6 | understanding: written reference per subsystem, region and CD differences | `docs/` |

Status words: `done` only when the test holds in full, else `partial: <what is left, with a count>`
or `not started`. Never one percentage for the game. Start L4 and L5 as soon as L2 exists.

## MVS facts to start from (W until checked here)

- MAME P files are word-swapped: swap to 68000 order before Capstone, swap back after the build.
  P1 maps at `$000000-$0FFFFF`; a P larger than 1 MB banks its upper part at `$200000` (write to
  `$2FFFF0`). A 2 MB P1 is loaded by MAME second half first (SP-S2 pitfall).
- `$000-$0FF` are the game's vectors (VBlank `$64`, timer `$68`); the cartridge header at `$100`
  (`NEO-GEO`, NGH, backup RAM, eyecatcher `$114`/`$115`, soft DIPs, USER / PLAYER_START / DEMO_END /
  COIN_SOUND entries `$122-$134`, security code `$182`): SP-S2 `symbols/cart_header.csv`.
- Work RAM `$100000-$10FFFF`, BIOS part from `$10F300` (names in SP-S2 `symbols/ram.csv`); palette RAM
  `$400000`; video registers `$3C0000`; the BIOS calls at `$C00402+` (SP-S2 `docs/game_contract.md`).
- Palettes are 16-word blocks in the P ROM (Sengoku 2: one palette per character, word 0 = palette
  number). Search them big-endian in the swapped image, little-endian in the MAME file.
- C ROMs come in pairs (odd/even planes); S1 has the board `sfix.sfix` format.

## NGCD facts (C on Sengoku 2, `docs/intake.md`)

- The data track is MODE1/2352: user data at +16 of each 2,352-byte sector, ISO 9660 from sector 16.
  `IPL.TXT` lists the boot loads (`file,bank,offset`).
- `.PRG` is plain 68000 order (byte-swap the MAME P ROM to compare). Sengoku 2's PRG is a relinked
  build (18 % of bytes equal at the same address): port names by aligned traces, not offsets.
- `.SPR` = for each word i: `c_odd[2i+1], c_odd[2i], c_even[2i+1], c_even[2i]`; tiles stay 128 bytes.
- `.FIX` can be the S1 byte for byte; `.Z80` is a reworked M1; `.PCM` mostly cut from the V ROMs.

## Pipeline (reuse the SP-S2 tools, adapted)

1. `tools/romtool.py`: swap, hash, check; first L0 with no names (Capstone -> GNU as
   `-m68000 --register-prefix-optional`, `ld -Ttext=0`, `--oformat binary`).
2. `tools/trace.py`: recursive descent from the vectors and the header entries, pointer tables
   (`movea.l tbl(pc,dN.w),aN` + `jmp (aN)`, up to 3 instructions apart), `pea (label,pc)` returns,
   speculative passes listed one by one; hints with a reason in `tools/hints.txt`.
3. `tools/gen_source.py`: labels, `dc.l label` for ROM pointers in data, assemble-compare loop until
   identical, modules from `symbols/modules.csv`. Names only in `symbols/*.csv` (`addr,name,tag,note`),
   comments in `symbols/comments.csv`; never edit `src/` by hand.
4. Coverage: `tools/mame_coverage.sh NAME sengoku2 [KEYS=... DEBUG_CMDS=...]`, debugger trace through
   a FIFO, unique PCs kept; `tools/coverage.py` against the static trace. Bot + states every 1,200
   frames to reach late areas, replay only the stretch to trace.
5. Other ROMs: M1 with z80asm (as SP-S2 `sm1/`), S1 and C as indexed-PNG tile sheets rebuilt by
   `make`, V as a sample table read from the M1 driver.
6. NGCD: extract track 1 (2,352-byte raw sectors, ISO 9660), rebuild it byte for byte (sector
   headers, EDC/ECC), disassemble each `.PRG` at its load address, then **port** the MVS names:
   byte map with address operands masked, instruction alignment of the two traces, a name keeps its
   tag only where the bytes match (Game Boy Camera `tools/port_build.py`). Map `.SPR` tiles back to
   C ROM tiles by hash (Sengoku 2 tiles are unique).

## Pitfalls carried over (all hit once in the source projects)

- GNU as turns `move.l #imm,dN` into `moveq` silently: keep such lines as `dc.w` with the
  instruction in a comment. Capstone prints `moveq #$ff` unsigned, sizes on `abcd`/`sbcd`/`exg` that
  GNU refuses, and `id 0` for invalid words (invalid, not code).
- After a size change, blame the listing (location counter vs original address), not the first
  differing byte.
- `x(pc,dN.w)` reads data: never trace its target as code. Code also hides in data blocks (look for
  `4E75`, `4EBA`, `4E71` runs, `movem.l` prologues) and behind tables nothing references.
- An even long `$0000xxxx` in data is not always a pointer: mark numbers with `number ADDR`.
- Printable bytes are not text; a name used twice across symbol files breaks the build.
- MAME: opcode fetches are not seen by read taps (use the debugger trace); give each run its own
  `-cfg_directory`; the program counter in debugger actions is `curpc`; keep the
  `add_machine_stop_notifier` object; reinstall memory taps after a bank or vector switch; split
  `DEBUG_CMDS` on `||`.
- Region and country code gate code paths (credits, screens): run the three codes.
- Red Blood: the NGCD tiles are re-sorted per chapter and some `.SPR` overlap (`AREA2` / `TITLE`);
  the stated `.PRG` byte order disagrees with its own injector: check on the dump.
- Never `pkill -f` a pattern that is in your own command line; long jobs in the background.

## Lessons from Sengoku 2 Stage 1 (2026-12-13, all C)

- **Two kinds of MAME run.** Traced runs (debugger trace, about 4 frames/s) only for coverage; fast
  runs (about 600 %) for the bot, states, snapshots, the sprite tile log (`TILELOG`) and the ROM read
  log (`ROMREADS`: first reader PC of every data word). Find a scenario fast, save a state, trace
  only that stretch.
- **Find the task spawner first.** Sengoku 2 starts routines through `sub_0028C2` with the routine
  in `a0`; one tracer hint for it gave 145 routines. Then feed MAME addresses back (`make missed`).
- **Type data by its reader, not its look.** The ROM read log plus the reader PC ranges (palette
  loaders, sprite builder, picture drawers, text printers, sound table) type most data blocks in
  one pass (`tools/rom_map.py`); whatever no run read stays "never read", not "unused".
- **MAME's C ROM tile numbering** is its region layout, not the file order: for Sengoku 2 the 6 MB
  region holds C1/C2 first MB, C3/C4, an empty 1 MB hole, then C1/C2 second MB. Verify any tile
  numbering against a dump of `:cslot1:sprites` before publishing a tile sheet (one wrong sheet
  was sent before this was checked).
- **AES paths on an MVS driver:** force the copy of the BIOS flag (`$10019F`) from frame 400, not
  before (BIOS RAM test fails); inject Select by a read tap on `$380000` (active low). Without an AES
  system ROM this is the only way; tag every result "forced".
- **Hidden content sits behind RAM switches nobody sets** (`$100001`, cleared only): list every bit
  test on such a byte, poke it in a forced run, document what opens.
- **Inputs:** coin at frame 700, Start at 900+; merge taps per input field (two taps on one field in
  one frame cancel); the bot must vary moves (owner's advice: walk right, turn and slash, jump-slash,
  charge A+B+C, D morph, idle for finishing moves, second player).
- **Sound map by playing:** block the game's `$320000` writes, reset with `$07` (not `$03`), send one
  command per slot, log YM2610 writes by port (FM key-on reg `$28`, SSG volumes, ADPCM-A/B starts)
  and cut the WAV by slot. Two-byte requests (prefix + argument) need their own pass.
- **Lua in MAME 0.264:** PC is `state["CURPC"]`; a local named `io` kills file output; frame numbers
  jump after a state load; ROM read taps miss opcode fetches; in an I/O tap `offset & 0xFF` is the port.
- **Long numbers:** `stats.py` on the full source took 27 minutes: quote the tracer's counts (1 s).
- **NGCD in MAME:** `neocdz` with `neocd.bin` + `000-lo.lo`, a cue that lists only the data track.

- To confirm what a routine does, log its calls in MAME: `install_read_tap` on the routine's first
  word also fires on the 68000 opcode fetch, so the tap callback can read `cpu.state["D0"]` etc. and
  take a snapshot a few frames later (`BgLayer_LoadPicture`, docs/screens.md). Upgrade the tag to C
  only after the picture matches.
- In such a tap `CURPC` is not the tapped address yet (prefetch): test nothing on it, the fetch of
  that word is the only read anyway (tools/mame_bglog.lua).
- **Tile labels in a driver script:** the game writes the sprites of a new step in the same frame as
  the step change, before the driver's `frame_done` runs: label the tiles of a frame at its end
  (`TILE_FLUSH()` in tools/mame_tiles.lua), or every group gets the next step's tiles. A forced
  viewer pass over pictures must move the viewer's own character off screen.
- **Cutscenes are skipped by any button** (`$0098C2`, before the fourth area): a search bot whose
  tries press keys skips them inside a try, before any rest that starts at the segment end. Zero the
  keys from the frame AREA changes (tools/mame_bot_search.lua). Areas count from 0: "Fourth Area" is
  AREA 3, AREA 4 is the ending.

## Discipline

- Tags: C (code read or seen in MAME; say "forced" for a forced run), W (public reference or the
  owner's repositories), I (inferred), ? (doubt). Never guess an address; say what was not checked.
- Public references only (SNK ROMs, NeoGeoDev wiki, MAME); never copy third-party BIOS replacements
  or hacks other than the owner's.
- Regenerate, rebuild and `make check` before every commit; recompute numbers before quoting;
  README status table and `ROADMAP.md` move together. Push to `main` (owner's rule for this project).
- Answer "how far are we?" with the level table per component and the next step with the best payoff.
- Write the consistency checker as soon as a figure is quoted twice: tag each quoted figure
  `<!--f:KEY-->` and let `tools/check_repo_consistency.py` recompute it (on its first run it found the
  instruction and label counts stale in two files: the trace had grown since they were written).
