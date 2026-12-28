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
  keys from the frame wArea changes (tools/mame_bot_search.lua). Areas count from 0: "Fourth Area" is
  wArea 3, wArea 4 is the ending.

## Verifying routines by forcing them in MAME (owner's method since 2026-12-19, all C)

- **No long random bot runs.** For each routine, find in the code what reaches it (pointer
  tables, `move.l #X,(a6)` state stores, `Obj_NextState` scripts, a pick by +$F9). If something
  reaches it, force it in MAME by poking memory or registers and watch it run; if nothing does
  (ROM searched for its address as a long and as a branch target), name it `<Owner>_Unused*`, tag I,
  note "nothing reaches it (ROM searched)".
- **Tool:** `tools/mame_force.lua`, run with `-debug -debugger none` from a save state (area 1 state:
  `SAVE=1 UPS=0 SAVEAT=6500`). `FORCE` = debugger commands separated by `|` (no `|` inside a
  command); `WATCH` = hex addresses, each logged once ("BP addr frame") in `seen.txt` with a
  `bp_<addr>_<frame>.png`; `SNAPS` = frames to save; `TILELOG` = tile log for the unreached lists.
  Run several in parallel, about 30 s each.
- **Many names at once:** `tools/mame_blockcov.lua` with the list of names not seen yet (about 5 s per 2,500 frames). Start
  the area script at each of its blocks (`d@100B44=<block>;w@100B40=0` at $2B34) from a 2-player state with `BOT=mix`, remove what
  ran from the list, repeat. Code entered from the spawn table keeps its type byte in PC along every `bra`: list each address
  with the types of its neighbours too. `mame_force.lua` ignores `FORCE` while `SAVE=1`: save a state first.
- **Screens:** write the routine in `$100090` (lFrameRoutine) from a state; for the pictures between areas write `GameStart_Run`, `$1001F6`
  = next area and +$14 = 1, with `BOT=idle` (any button skips them). On the `aes` driver the inputs are
  `:ctrl1:joy:START_SELECT` / `JOY` (`tools/mame_aes_uni.lua`).
- **Play every form with every button** (`BOT=mix`, no force) before calling a player's tile unreached: 378 tiles came out this way.
- **Forcing recipes.** A spawn-table entry: `bpset 5506,temp1==0,{temp1=1;d0=<index*4>;g}` (fires at
  frame ~478). A move picked by +$F9: break on the `<Char>_ChooseMove` and write `b@(a6+F9)`. Keep an
  enemy alive with `w@(a6+86)=9` at its hit routine; kill it on the first hit with `=1`. Leave a state
  that never ends by writing the next routine into +$40, +$0C or (a6) at a point where nothing
  overwrites it afterwards (setting `pc=` in an action does not work). Force a flag with a
  conditional bp (`bpset A,(b@(a0+B7)&20)==0,{b@(a0+B7)=b@(a0+B7)+20;g}`).
- **Debugger traps (each one cost a pass):** numbers are hex, and `A0` is register a0, so write `0A0`;
  but `0B...` is a binary literal, so write `0xB`; a `bpset` on an address that already has one is
  ignored; routines entered through `Enemy_SpawnTable` ($0435FA) carry the table's top byte in PC
  (watch `401A266`), while the states they move to run untagged (watch `1A266`); `printf` only reaches
  `seen.txt` through a `BP ` prefix. The coverage logger keeps the low 24 bits of PC for the same
  reason (tagged code was missing from every trace before 874dcb3).
- **Force a move from the AI entry, not from the move picker:** the AI entry sets fields the moves
  read later (the $0E face's `SkullFace_AIPick` sets +$90; entering at `SkullFace_ChooseMove` crashed
  moves 1, 4, 5). Variants of one enemy can also be chosen by a spawn-record byte (+$BA for the face).
- **Spawn an enemy from its real record, not by changing the index of another one:** the other
  bytes of the record (+$B8-$BB, position) choose its variant (the $0E face's +$BA). Find the records
  (op 4, 13 bytes, index at +4) and point the script at one:
  `bpset 2B34,temp0==0,{temp0=1;d@100B44=<record>;w@100B40=0;g}` (the rest of that script follows).
- **Many states at once:** list every state target of a character (`#loc_x,(a6)`, `+$0C`, `+$A4`, `+$40`,
  `+$EA` writes, local branches and `dc.l` script entries) that has no name, WATCH them all in its forced
  spawns (about 95 addresses per run), then name the ones that ran after their owner routine and what they
  call: `End` (Task_Kill), `TakeHit`, `Spawn`, `Sound`, `Enter`, `Pick` (Rand_Byte), `Fall`, `Aim`, `Move`,
  `CheckEdge`, `Dispatch`, plus `AnimNN` for the sub-action they set. A state that only waits keeps its
  `loc_` label: a name such as `_Wait_5` tells nothing. A state that ran under an `_Unused` label is
  shared code, so its name drops `Unused`.
- **Dead blocks without labels:** the listing labels every referenced address, so decoded code that follows
  an `rts`, `bra` or `jmp` and carries no label is a candidate. Search the ROM for its address, check
  `coverage/` and the forced runs; if none has it, name it `<Owner>_Unused*` (tag I). Most are spare
  frame-end routines.
- **Enemies that wait for the screen:** some (hannya masks) check their own screen X each frame; spawning
  their area record elsewhere works, but most of their states need their area (here area 3) and its waves.
  Make an area save state with the area select (`SAVE=1 UPS=n SAVEAT=6500 STNAME=a3`, add `P2=1` for two
  players; UPS=0 is area 1, UPS=2 area 3), then set the script pointer to the first record of the group
  (`d@100B44=<record>` at $2B34): the script then runs on by itself, waves included.
- **Rerun in other contexts:** a state that never ran in area 1 often runs in another area or with two
  players. Rerun the character's spawns in each saved area and player count before forcing states one by one.
- **Move tables and tactic tables:** force every entry in turn with one bp at the instruction that scales
  the index (`bpset <add.w d0,d0 address>,1,{d0=0xK;g}`) and keep the enemy alive; for a table chosen by the
  player's form, set d0/d1 right after `Obj_TargetFormInfo`. Stay inside the table length (read it from the
  listing), or the game jumps into garbage.
- **Retag after each pass:** a name tagged I whose address appears in `coverage/*.txt` or in a forced run's
  `seen.txt` has run: tag it C and say so in its note. The README table "Names by tag" (C / I / ? per ROM
  area) is checked by the consistency checker (facts `tag_<area>_<c|i|q|n>`).
- **Tile logs:** run each forced configuration with `TILELOG=`; a tile of
  `docs/unreached/unreached_labels.csv` seen there moves to `forced_only.csv`; rebuild both sheets
  with `tile_sheet.py X --unreached <csv>` and the README counts.
- **Two players:** `SAVE=1 P2=1 UPS=0 SAVEAT=6500 STNAME=a2` makes an area 1 state with both
  players in (then `STNAME=a2`).
- **A crash after a forced path:** trace it (`bpset <entry>,temp3==0,{temp3=1;trace f,0,noloop;g}`), find
  the BIOS exception vector in the trace (illegal instruction: `$C00414`) and read the lines before
  it; then log the object that jumps (`bpset 13A6,a0==0,{printf "BP %X",a6;...}`): a breakpoint action
  applies to every object that runs that address, children and copies included.
- **Forcing from the wrong place can crash the game** (the $0E face's moves 1, 4 and 5 from its
  waiting state): that is the forcing, not a game bug. Find the normal path first.
- **Name from snapshots, not from code alone.** Look at the `bp_*.png` and `SNAPS` frames before
  describing what an object looks like or does (a "horse" and a "blond warrior" were invented once).
  Tag C only for what ran (forced or in `coverage/*.txt`), say "forced" in the note.
- **A player FAQ is a list of leads, not a source.** Compare each claim with the names and the pictures, then settle
  it in MAME: one from 1999 showed that a boss's "shadow" was a boat and a "water wave" a fireball, both named from
  the code alone; it was itself wrong on the charge buttons. State facts in your own words and credit it.
- **Jump a live object to one of its states:** a `bpset ...{pc=...}` does nothing here; from Lua, find its task block
  (126 x $100 from `$10306C`) by its routine and write the new routine at +0.
- **Per character, always look for unused content:** dead code, unreached tiles, sub-actions that
  no code sets.
- **Unreached tiles are two lists:** `docs/unreached/unreached_labels.csv` (never seen) and
  `docs/unreached/forced_only.csv` (seen only in forced runs). Update both after each forcing pass.
- **The static trace misses code reached only through data tables** (scripts, move tables): such code
  shows as `dc.b` in the listing, so a name there gets no label. `tools/trace.py` now reads move
  pickers (`lea (tbl,pc),a0` then `move.l (a0,d0.w),$F2(a6)`) and stops an `Obj_NextState`
  transition row at $FF; that found the $0E face's moves 1, 4, 5 (+193 instructions, 2026-12-22).
  Check a forced address that crashes or never shows a label against the listing first.

## Naming routines from the code in batches (L3)

1. Print each routine on one line (label, what refers to it: call, state, table or `lea`, then its instructions without `nop`): 28 KB of
   player code fits in a few pages, and copies of the same routine per form show up at once.
2. Find the dispatch tables first (state scripts, action tables, event tables) and name their targets `<Owner>_<State>`. Leave
   branch targets inside a routine as `loc_`.
3. Tag I, date the note ("code read"), and describe only what the code does. For what it looks like, start it in MAME from its
   script record and look at the snapshots; if the screen is too crowded to tell, keep the behaviour.
4. A flag guessed from two compares is a doubt: `bPlayerMode` 1 looked like the VS mode and is the horse ride (one forced event showed it).
5. Reread every "nothing reaches it" claim when the neighbouring code gets named: a `lea` in a routine that was read later
   reached one (`MikePower2_PieceInit`).
6. For hundreds of small states, build the name from the parent state and what the code does (`<Parent><Fall|Wait|Aim|...>`), and put
   both in the note. Read a random sample against the code before applying. Two traps found that way: code after a `bra` or `rts`
   that only other routines branch to is a shared tail, not part of the state above it (137 cases: it made live code look unused),
   and every character has its own frame end (animation, collision lists, draw list), named `<Owner>_FrameAndCollide` / `_FrameNoCollide`.
7. Look for blocks with no label after an `rts`, `bra` or `jmp`: they are the dead code that a list of labels misses.
8. Forcing dead code in MAME: assigning `pc` in a breakpoint does nothing, write the routine pointer instead (`d@(a6)=ADDR`) at the
   object's frame end; `|` separates commands, so it cannot be an OR inside one.

## Names (kit style, applied to every name on 2026-12-28)

- Program: `Subject_WhatItDoes`, British spelling. The subject is the character, screen or part of the engine (`Obj`, `Sprite`, `Fix`, `Tile`,
  `Player`, `EnemyScript`, `Anim`, `Camera`, `Math`...); no name without an underscore. The four header entries are `Game_User`,
  `Game_PlayerStart`, `Game_DemoEnd`, `Game_CoinSound`, as in the other games.
- RAM: a letter for the size, then the name: `b` byte, `w` word, `l` long, `t` table or block (`bLivesP1`, `wCameraX`, `lScoreP1`, `tDrawList`).
  Take the letter from the instructions that use the address, not from its note. The word that holds a byte variable has the same name with
  another letter (`wLivesP1` and `bLivesP1`).
- Rename in one batch, from one table `old,new` applied by a script to `symbols/`, `tools/hints.txt` and the documents, then rebuild.
  Words that are both a name and plain text (`AREA SELECT`, the header entry USER) need an exception.

## Naming the RAM (L4)

- `python3 tools/ram_access.py src build/ram_access.csv build/ram_map.csv` lists every work RAM
  address the code uses by its absolute address (or `a5`-relative), with its readers and writers.
- Name each from what reads and writes it (tag I); fields of the fixed object blocks take the block's
  name and the field (`tObjP1` $102C6C + $14 = `wScreenXP1`, layer 0 $10AE6C + $73 = `bBg0Flags`).
  BIOS addresses keep their `symbols/bios/ram.csv` names. Run `make source` and check that no `ram_`
  label is left in `build/ram_map.csv`.

## Data as tables (L1)

- `symbols/data_layout.csv` (start, end, row, index, tag, fields) gives the row of each data table;
  `tools/layout.py` cuts it and `gen_source.py` writes `dc.b` / `dc.w` / `dc.l` rows, with the fields as a
  comment above the table. A pointer long inside a table stays a label. `make check` must stay identical.
- Find the row size from the reader: `lea table,aN` then the first `(aN,dX)` access gives b / w / l; for
  the rest, the MAME ROM-read logs (`build/romreads/*.csv`, address and reader PC) give the size of the
  instruction that read each word: type a block between two labels when 90 % of its read words agree.
- Variable records get a row kind in `layout.py` (one record a line, with what it is as a comment), decoded
  from the interpreter: count each command's argument bytes from its handler (`(aN)+` reads, `addq` to the
  pointer, skip tables like `dat_002CBC`), and check that every script decodes exactly to the next
  one. Pitfalls found here: a count word can be the LAST INDEX, not the number of entries (the animation
  tables hold count + 1 pointers: the extra entries showed up as "unreferenced" scripts whose pointer sits
  just after the counted ones); records can start at any even address, not on a long; scripts share tails.
- Sprite data: walk it from the root (code -> sub-action -> script -> frame -> picture) and require that the walk explains
  the whole range with no gap and no overlap; what is left over is unused content. Compare an unused group with
  the used ones before calling it cut content: group `$3E` here is a copy of `$39`.
- Pointer lists that lie one after the other are read too long: a page of text after a list of routines was traced as code.
  Give it a `data` hint (`tools/hints.txt`). The reverse also happens: code whose first bytes are printable was written as text,
  so read every short text run of the code area.
- Mark the bytes of byte-only rows so the code-pointer scan skips them: transition rows full of small
  numbers looked like pointers (`loc_010200`). A `p` cell forces a pointer, also to an odd address.

## Moved build (L5)

An identical rebuild proves nothing about the labels: `dc.l dat_068040` and `dc.l 0x00068040` give the same bytes. Only a build with
the code moved shows which numbers are addresses. Order that worked on Sengoku 2 (2026-12-22, all C):

1. Split `src/` by `symbols/modules.csv`; long `$FF` runs are `.org` (they absorb the move), short ones `.fill`.
2. `make moved-roms`, then `tools/reloc_compare.sh attract`. Same inputs on both builds, one frame hash in 20. Check first that two runs of
   the original give the same hashes, or a difference means nothing.
3. A crash: log the exceptions (breakpoints on the BIOS vectors) or trace the last frames. A wrong picture: look at both snapshots.
   Same picture, later difference: dump `$100000-$10F2FF` of both builds frame by frame and ignore the longs that differ by the shift
   (16 bytes per module moved): the first other difference names the variable, and its writer names the table.
4. Never load a save state of one build in the other: RAM is full of ROM addresses.

Addresses that were still numbers:
- tables of data addresses: list every long read by a `move(a).l` in the ROM-read logs that holds a ROM address, grow each one to the
  whole table, write it to `symbols/pointers.csv`; then, for what never ran, every `lea table` followed by `movea.l (aN,dM.w)`;
- longs with a type in the top byte (`Enemy_SpawnTable`, animation frames): `q` cells of the layout (`label+0x09000000`);
- the cartridge header (DIP settings, security code), `p` rows of the layout;
- script heads that only `move.l #script,$F2(a6)` names, demo inputs that start inside a `$FF` run;
- code left as bytes: its own addresses do not move (SkullFace move 2 crashed this way). Look for data that a pointer table points to
  and that decodes cleanly.

Numbers that looked like addresses:
- speeds and positions in 16.16: `#$28000` in +$5C is 2.5 pixels. The destination decides (`imm_is_pointer` in `tools/trace.py`), not the value;
- BCD scores (`$00068040` is 68,040 points), colours, pairs of bytes such as `$0001,$0200`;
- fix layer addresses: `lea ($7218).w,a0` is VRAM (`$7000-$74FF`), not the code at `$007218`. Hint `number` on the instruction.

## The other ROMs (M1, S1, C, V)

- Compare the sound driver with the other repositories first: Sengoku 2 and King of the Monsters 2 run
  the same "Ver 3.0 by MAKOTO" driver, so `gen_m1.py` needed only its table addresses (system commands,
  music opcodes, the IX return, the start of the music data from the music table).
- The V sample map comes from MAME, not from a table in the M1: play every sound command
  (`mame_sound_test.lua` with `RESETCMD=07` for this game: with `$03` nothing plays) and log the ADPCM-A
  start and end registers at each key-on and the ADPCM-B ones at each start (`SAMPLES=`). Nested samples
  are `inside` rows; the gaps between samples are pieces without a codec.
- Names: match the two drivers instruction by instruction with the absolute addresses masked, then carry the names over.
  Music: `tools/music.py` walks every track to its end, then `--compare` checks the key-ons logged in MAME; accept the format
  only when both are complete.
- Look at the unused end of the ROM both as it is and with the bytes swapped two by two. To find the base of a leftover program, take
  the targets of its `call` instructions and vote for the base that puts most of them just after a `ret`; its tables
  then read like those of the current one.
- Each rebuild compares with `roms.sha1`; the checker runs `make roms-rebuild`.

## The shared kit

`tools/`, the `Makefile` and the names of the documents are the same in the eight games of the series. What is Sengoku 2 only is in
`game.json` (keys explained in `tools/config.py`), `game.mk`, `tools/*_game.py`, `tools/hints.txt` and `symbols/`. When a tool has to change, change it
so that it works for every game.
- **Hidden or genuine:** what a player reaches in at least one mode, AES or MVS, is genuine (`menus.md`, `codes.md`, `endings.md`); only what
  neither mode shows is in `undocumented.md` and `debug_switches.md`.
- **Unused graphics:** `make unused` draws the raw and the colour sheet from the ROM, outside the game. A palette is C only when the same tiles were seen
  with it; say "inferred" otherwise.
- **MAME scripts:** the autoboot script has its own globals; a value for a file it loads with `dofile` must be set as `_G.NAME`. After a change in
  `tools/*.lua`, start one short run of each launcher (`mame_play.sh`, `mame_coverage.sh`).
- **`make doubtful`:** each listed value gets the hint `number` or `address` with its reason, until none is left.
- **`docs/gameplay_and_trivia.md`** holds the owner's entries: check each one against the code, write none. README.md has no gameplay and no trivia.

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
