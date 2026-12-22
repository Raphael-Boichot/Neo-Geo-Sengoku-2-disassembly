# How to disassemble a Neo Geo game (worked example: Sengoku 2)

This is the practical guide: what to install, where the dumps go, which command does what, and the
traps that cost time on Sengoku 2. The method itself (levels L0-L6, evidence tags) is in
[`SKILL.md`](SKILL.md), the plan and status in [`ROADMAP.md`](ROADMAP.md). Everything here was run on
Ubuntu 24.04 (no GPU, 4 cores) on 2026-12-13.

## 1. Install

```sh
sudo apt-get install -y binutils-m68k-linux-gnu z80dasm mame ffmpeg python3-pil python3-numpy
pip install capstone            # 5.x; the 68000 disassembler behind the tracer
```

- `binutils-m68k-linux-gnu` gives `m68k-linux-gnu-as` / `-ld`: the source is GNU as syntax
  (`-m68000 --register-prefix-optional`).
- `mame` (0.264 on Ubuntu) installs to `/usr/games/mame`: export `MAME=/usr/games/mame` for the
  scripts. It runs headless with `-video none -sound none -nothrottle` and needs no display.
- `z80dasm` is for the M1 sound driver; `ffmpeg` only cuts the sound clips (never committed).

## 2. Dumps (never in git)

Use your own dumps. `roms/`, `build/` and `mame/` are git-ignored, and `make roms-check` compares
every file with the SHA-1s in `roms.sha1`.

| Where | What |
|---|---|
| `roms/mvs/` | the MAME `sengoku2` set unzipped (`040-p1.p1`, `040-s1.s1`, `040-m1.m1`, `040-v1/v2`, `040-c1..c4`) |
| `roms/ngcd/track01.bin` | the data track of the CD image (MODE1/2352) |
| `mame/roms/sengoku2/`, `mame/roms/neogeo/` | the same set and the system ROMs for MAME (`sp-s2.sp1`, `sfix.sfix`, `sm1.sm1`, `000-lo.lo`) |
| `mame/roms/neocdz/` | `neocd.bin` (CDZ BIOS) and `000-lo.lo`, for the CD version |

Check the zip contents before you trust a file name: an old `neogeo.zip` can hold the MVS BIOS
under old names (`neo-geo.rom` = `sp-s2.sp1` by CRC). MAME's `aes` driver needs an AES system ROM
(`neo-po.bin` / `neo-epo.bin`); without one, the AES code paths are reached on MVS by forcing the
BIOS flag (section 5).

## 3. Rebuild the P ROM (L0)

```sh
make source     # trace + labels + assemble-compare loop -> src/*.s (overwrites src/)
make check      # assemble, link at $000000, swap to MAME order, compare the SHA-1
```

- The MAME P file is **word-byteswapped**: swap it to 68000 order before Capstone and swap back
  after linking (`tools/romtool.py swap`).
- Never edit `src/` by hand: names live in `symbols/*.csv`, tracer corrections in `tools/hints.txt`
  (one reason per line), and `make source` writes everything again.
- `src/` is one file per module (`symbols/modules.csv`), included by `src/p1.s`. `make relocate` tests that they can move: it puts
  16 bytes in front of every file after `header.s`, and `tools/reloc_compare.sh attract|area N|state|spawn I` plays both builds with
  the same inputs and compares the frames. A difference is an address left as a number, or a number written as an address.
- GNU as silently shortens some instructions (`move.l #imm,dN` -> `moveq`, absolute long -> short):
  the generator keeps those as `dc.w` with the instruction in a comment and loops until the image
  is identical. After a size change, look at the listing, not at the first differing byte.

## 4. Trace (L2 static)

`tools/trace.py` is a recursive descent from the vectors and the header entries, then:

- pointer tables (`movea.l tbl(pc,dN.w),aN` + `jmp (aN)`), `pea (label,pc)` returns;
- **the task spawner**: Sengoku 2 starts most routines through `sub_0028C2` with the routine in
  `a0`; teaching the tracer that one idiom gave 145 routines. Find your game's spawner early;
- addresses seen running in MAME as extra roots (`tools/missed.py` lists what ran but was not
  traced: each one is a hint to explain);
- speculative passes (orphan code, pointer-looking longs), kept apart and counted.

Sengoku 2 today: 45,309<!--f:instructions--> instructions, 0<!--f:unresolved--> unresolved computed jumps,
8<!--f:raw_words--> raw words, 14,633<!--f:labels--> labels.

Run `tools/check_repo_consistency.py` before every commit: it recomputes every figure tagged
`<!--f:KEY-->` in the Markdown files, checks the symbol tables, the links, the names quoted in the
docs, that no SNK file is tracked, and with `--roundtrip` that `src/` is fresh and rebuilds byte for byte.

## 5. MAME harness (L2 observed)

Two kinds of run, both driven by Lua autoboot scripts in `tools/`:

| Run | Speed | Gives |
|---|---|---|
| traced (`tools/mame_coverage.sh NAME`) | about 4 frames/s | every executed P ROM address -> `coverage/NAME.txt` |
| fast (`tools/mame_play.sh NAME`) | about 600 % | bot, snapshots, states, sprite tile log, ROM read log |

Use the fast run to find a scenario and save a state, then trace only that stretch
(`tools/mame_state_run.lua` with `ST=`). Run 2-3 in parallel at most on 4 cores.

Environment switches (all scripts): `BOT=varied|aesmenu|viewer`, `SEED`, `P2=1`, `NOCONT=1`,
`LAST` (frames), `SNAP_EVERY`, `FORCE_AES=1`, `POKES=addr=value,...` (from frame 400),
`TAPS="frame:Input,..."`, `TILELOG`, `ROMREADS`, `RAMDUMP`.

### Getting through the game

The bot (`mame_bot_varied.lua`) follows the owner's advice: mostly walk right, sometimes turn and
slash, jump-slash, hold A+B+C and release (charged shot), press D (change persona), stand still now
and then (the finishing animations), and play a second player. One seed = one reproducible run.

### A bot that clears the game: search from saved states

Random play stalls in area 1. Sengoku 2 has no RNG (owner), so the search bot
(`BOT=search`, `tools/mame_bot_search.lua`) plays like a person with save / reload: save a state,
try 6 plans of 3 s, reload, keep the try that scores best (area `$1001F6`, X `$102CBC`, score
`$1001B2`, lives `$1001AF` / `$1001B1`), repeat. The kept inputs replay the run exactly
(`REPLAY=replay.txt`). Three seeds in parallel cleared area 1 in about 175 segments each.

- Every try must start with a **load**, the first one too, and a save and a load must not be
  asked in the same frame (MAME keeps only the last request): otherwise the replay drifts.
- Release every key at each save / load, so that keys of a discarded try do not leak.
- **Do not skip waiting scenes** (owner): they run code too. The bot releases a player's keys when
  no game code (only the input handler `$0016F0-$0017FF`) read that player's input bytes in the
  last frame. Attract mode alone (60,000 frames, no input) shows two or three demo loops.
- Read the area counter as a **word**: its high byte is always 0.

### AES content on an MVS driver

- The game copies the BIOS's AES/MVS flag to `$10019F`. Force it to 0 **from frame 400 only**:
  earlier, the BIOS RAM test fails (WORK RAM ERROR).
- AES start leads to the level select (`$030466`); its hidden VS modes need Select, which the
  MVS input ports do not have. Inject it with a read tap on `$380000` (REG_STATUS_B, active low:
  clear bits 9 / 11). Full sequence: [`docs/undocumented.md`](docs/undocumented.md#vs-mode-aes-level-select).
- Memory card: MAME creates a blank card; the BIOS asks to format it first (A = yes). Lose in
  areas 1-3 to reach the SAVE screen, restart with the card to reach LOAD.

### Hidden content

Debug switches in `$100001` (never set by the game) open an object viewer and a card copy tool:
[`docs/undocumented.md`](docs/undocumented.md). Set them with `POKES=100001=10`; a run made this way is
"forced" and listed apart.

## 6. Maps for people

| Command | Output |
|---|---|
| `python3 tools/tile_sheet.py OUT build/play/*/tiles.txt` | every C ROM tile (logged ones tinted) and the never-logged ones 32 per row |
| `python3 tools/rom_map.py OUT.png --csv OUT.csv` | P ROM byte map ([`docs/rom_map.png`](docs/rom_map.png)): code run / traced / speculative, palettes, sprite maps, tile maps, text, sound tables, unread data, free |
| `tools/mame_sound_test.lua` | plays every sound command and logs what the YM2610 did: [`docs/sound.md`](docs/sound.md) |

Data is typed by **which routine read it** in MAME (`ROMREADS`: the first reader PC of every word),
not by its look. A block nobody read stays "never read" until a scenario reaches it.

## 7. Neo Geo CD

- `tools/ngcd_extract.py` reads the ISO 9660 files from the raw track (user data at +16 of each
  2,352-byte sector) and lists LBA, size and SHA-1 (`make ngcd-files`).
- `make spr-map` maps every `.SPR` tile to its C ROM tile.
- MAME `neocdz` runs the game from a cue that lists only the data track:

```sh
printf 'FILE "track01.bin" BINARY\n  TRACK 01 MODE1/2352\n    INDEX 01 00:00:00\n' > data.cue
$MAME neocdz -rompath mame/roms -cdrom data.cue -video none -sound none -nothrottle
```

## 8. Traps (each one cost time here)

| Trap | Fix |
|---|---|
| C ROM tile numbers in MAME are not "C1/C2 then C3/C4" | MAME's `:cslot1:sprites` region is 6 MB: tiles 0-16383 = first MB of C1/C2, 16384-24575 = C3/C4, 24576-32767 empty, 32768-49151 = second MB of C1/C2. Check any layout against a region dump |
| A MAME read tap on ROM does not see opcode fetches | use the debugger trace for code, taps only for data |
| Lua: the PC is `cpu.state["CURPC"]` | `state["PC"]` does not exist in 0.264 |
| Lua: `local io = ...` | shadows the `io` library: the script dies at its first file write |
| A state load makes `frame_number()` jump | count frames yourself from the load |
| Two taps on the same input field in the same frame cancel out | merge the taps per field before writing the port |
| P1 Start before frame 900 is ignored | coin at 700, start at 900+ |
| The sound driver stays silent after command `$03` | reset it with `$07` (what the game sends before music) |
| `stats.py` on the full source: 27 minutes | the trace alone takes 1 s; quote its numbers |
| Each MAME run needs its own `-cfg_directory` and `-nvram_directory` | otherwise runs share coins, DIPs and card |
| Never `pkill -f` a pattern that is in your own command line | kill by PID |
| An even long `$0000xxxx` in data is not always a pointer | check the reader before labelling it |

## 9. What not to publish

No ROM, no extracted CD file, no card image, no audio: they are SNK's. Commit the tools, the
symbols, the coverage lists, the documents and pictures made from them (maps, tables).

Pictures in the docs (owner rules, enforced by the `pictures` check of
`tools/check_repo_consistency.py`): MAME frames at full 320x224, never scaled; at most 3 side by side
(`tools/merge_shots.py`); never a black or blank frame; between candidate captures, the one with the
most tiles and colours (`tools/best_frames.py`); a Universe BIOS procedure always comes with a
screenshot of each step. The checker runs before every push (`git config core.hooksPath tools/hooks`).
