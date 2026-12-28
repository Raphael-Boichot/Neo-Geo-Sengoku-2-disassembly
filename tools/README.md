# Tools

Most of these tools, the `Makefile` and `game.json` come from the shared kit of the owner's Neo Geo disassemblies: they are the same in every game,
and what belongs to Sengoku 2 is in `game.json`, `symbols/`, `hints.txt`, `m1/`, `game.mk` and the files named `*_game.py`.

| Shared with the other games | What it does |
|---|---|
| `config.py`, `intake.py`, `adopt.py`, `sound_setup.py` | `game.json`: the settings of the game, how they were found and how to read them |
| `build.py` | joins the dumps, rebuilds the program and the sound ROM and compares them with `roms.sha1` |
| `hidden.py` | candidates for debug switches, hidden menus and button codes, from the trace (`make hidden`) |
| `doubtful_labels.py` | labels that may be plain numbers (`make doubtful`) |
| `unused_sheets.py` | the two sheets of unused graphics from `symbols/unused_graphics.csv` (`make unused`) |
| `unused_game.py` | Sengoku 2: the sprite pictures that no script shows, given to `unused_sheets.py` with their palettes in the ROM |
| `common_names.py`, `shared_code.py` | names and routines that several games share |
| `sample_table.py`, `music_text.py`, `bank_source.py`, `port.py` | for sound drivers, banked programs and other versions that Sengoku 2 does not have |
| `mame.py`, `mame_bot.lua`, `mame_trace.lua` | long unattended coverage jobs, simple bot, trace of a run |

| Sengoku 2 only | What it does |
|---|---|
| `check_game.py` | figures and checks that only this repository has, called by `check_repo_consistency.py` |
| `layout_game.py` | its variable records: enemy scripts, animations, frames, pictures |
| `music_game.py` | the tunes of the other sound program left in the M1 ROM, for `docs/music_table.md` |
| `mame_trace_bots.lua` | `mame_trace.lua` with the bots of this game (`BOT=1`, `search`, `varied`, `viewer`, `aesmenu`): `SCRIPT=mame_trace_bots.lua tools/mame_coverage.sh ...` |

| Tool | What it does |
|---|---|
| `romtool.py` | swap the bytes of every word (MAME order <-> 68000 order), check a SHA-1 |
| `trace.py` | recursive-descent tracer of the P ROM (Capstone): roots, tables, object state routines, speculative passes |
| `layout.py` | rows of the data tables for `gen_source.py`, from `symbols/data_layout.csv` (from King of the Monsters 2) |
| `gen_m1.py`, `z80dis.py` | `m1/m1.asm` (z80asm) from the sound program and `m1/names.csv` (`make m1-source`, `m1-check`) |
| `music.py`, `mame_music_log.lua` | walks the tunes of the M1 ROM: `docs/music_table.md` (`make music`), `--dump`, and `--compare` with the key-ons logged in MAME |
| `pictures.py` | walks the animation tree, frames and pictures of the sprites: `docs/pictures.md` and the unused ones (`make pictures`) |
| `gfx.py` | S1 and C ROMs as indexed PNG tile sheets, and back (`make gfx-source`, `gfx-check`) |
| `samples.py` | V ROMs cut along `m1/samples.csv` into `.adpcm` pieces (with `.wav` copies), and back (`make samples-source`, `samples-check`) |
| `dead_code.py` | `docs/dead_code.md` from the `_Unused` names of `symbols/rom_names.csv`, and `docs/not_seen.md` from its other names tagged I (`make dead-code`) |
| `gen_source.py` | writes `src/*.s` (one file per module of `symbols/modules.csv`), `neogeo.inc`, `ram.inc` and loops assemble-compare until the image is identical (`make source`) |
| `symbols.py` | loads the names: `symbols/*.csv` (game) and `symbols/bios/*.csv` (registers, BIOS RAM, BIOS calls, header) |
| `relocate.py` | test build with every module moved, to find addresses left as numbers (`make relocate`; `make moved-roms` puts it in a ROM folder for MAME) |
| `reloc_compare.sh`, `mame_framehash.lua` | plays the moved build and the original with the same inputs in MAME and compares hashes of their frames: attract, areas, ending, AES menu lines, memory card, forced fights (`@hex` addresses follow the moved code) |
| `mame_blockcov.lua` | fast coverage: one breakpoint per instruction, removed at its first hit (`COVLIST`, `COVOUT`, `BASE`; from King of the Monsters 2) |
| `stats.py` | the counts behind the level table (`make stats`) |
| `check_repo_consistency.py` | figures tagged `<!--f:KEY-->` in the docs against the files, symbol tables, quoted names, links, no SNK file tracked, picture rules (full 320x224 frames, 3 per row at most, none black); `--roundtrip`: `src/` fresh and identical rebuild (`make consistency`). Run before every push by `hooks/pre-push` (enable once: `git config core.hooksPath tools/hooks`) |
| `merge_shots.py` | merges MAME frames at full size, 3 per row by default, step numbers in the corner (`--nonum` without) |
| `mame_wwatch.lua` | `WWATCH=addr,...`: every CPU write to those RAM addresses with frame and pc, into `WWATCH_OUT` (loaded by `mame_play.lua`) |
| `char_sheets.py` | one contact sheet per character code from the viewer snapshots (`docs/characters/sheets/`) |
| `best_frames.py` | picks the N frames with the most distinct tiles and colours from MAME snapshots, none black, and merges them |
| `mame_uni40_patch.lua` | Universe BIOS 4.0 Patch Memory driven from a saved state, snapshot of each step (`VAL`, `ADDR`, `STATE`), then inputs and pictures at chosen frames (`KEYS`, `SNAPS`, `READ`) |
| `mame_sched.lua` | key presses and snapshots at set frames from boot (`SCHED`, `SNAPS`, `EVERY`, `LAST`, `POKE`, `WATCH`, `EXTRA`): the area select guide |
| `ram_access.py` | every instruction that names work RAM, and a per-address map (`build/ram_access.csv`, `build/ram_map.csv`) |
| `missed.py` | code that ran in MAME but is not in the static trace (`make missed`): candidates for `entry` hints |
| `hints.txt` | hand corrections for the tracer, each with its reason |
| `mame_coverage.sh` | traced MAME run: unique executed P ROM addresses to `coverage/NAME.txt` (`BOT=1` plays with the bot) |
| `mame_trace_bots.lua`, `mame_inputs.lua`, `mame_run.lua`, `mame_bot_sengoku2.lua` | MAME autoboot scripts (inputs, DIPs, memory card, `FORCE_AES`, `POKES`/`POKES_UNTIL`, `RAMDUMP`, the SP-S2 bot) |
| `mame_play.sh`, `mame_play.lua` | fast MAME run without the trace (about 600 % speed): bot, inputs, sprite tile log, snapshots and states to `build/play/NAME/` |
| `mame_bot_varied.lua` | seeded bot: walk, slash both ways, jump-slash, charge (A+B+C held then released), morph (D), crouch, waits; `P2=1`, `NOCONT=1`, `SNAP_EVERY` |
| `mame_bot_search.lua` | `BOT=search`: plays in segments from saved states (save, try `TRIES` calm plans of `SEG` frames, reload, keep the best by area / X / score / lives / power), two players by default, keys released in waiting scenes; writes `replay.txt` (`REPLAY=` replays it frame for frame), `areaNN_*` and `ckpt_*` states (`START_STATE=` goes on from one) |
| `mame_aes_menu.lua` | AES level select with the AES flag forced and Select injected: plays the hidden sequence (`STEPS`, `MENU`; `BOT=aesmenu`, `AESBOT=1` then the varied bot) - see `docs/codes.md` |
| `mame_tiles.lua` | `TILELOG`: sprite tiles written to the tile maps (SCB1) during a run |
| `tile_sheet.py` | sheets of the C ROM tiles: all tiles with the logged ones tinted, and the never-logged ones 32 per row |
| `mame_state_run.lua` | run from a saved state (`ST=`) or power-on with timed taps (`TAPS="frame:Input,..."`), `POKES`, `FORCE_AES`, snapshots |
| `mame_viewer.lua` | `BOT=viewer` (with `POKES=100001=10`, forced): opens the debug object viewer and steps through every background, ACT CODE and ACT SUB |
| `mame_force.lua` | needs `-debug -debugger none`: `SAVE=1` saves a state before a fight (area select route); then from that state `FORCE` (debugger commands, `\|\|`-separated, e.g. `bpset 1EA06,1,{b@(a6+b6)=3;g}`) forces a path (a command cannot contain `|`, and conditions do not take `!`: flip a flag with `bpset 264A0,(sr&8)==0,{sr=sr+8;g}`) `SNAPS=f1,f2,..` takes snapshots at those frames, `RESAVE=addr:name` saves a new state the first time a watched address runs (to chain fights), and `WATCH` (hex addresses) logs which routines ran, with a snapshot at the first hit of each (`seen.txt`); `SAVEON=addr` saves the state when that address first runs, `SCRIPTPTR=hex` (+ `SCRIPTAT`, `WAVEPOKE`) points the area's enemy script (`$100B44`) at a record, e.g. its end to reach the boss at once; `UPS` = area select steps; `BOT=mix` (+ `SEED`) plays every direction, button and form with both players, `MORTAL=1` lets them die; `TILELOG` logs the sprite tiles |
| `mame_romreads.lua` | `ROMREADS=file`: every P ROM word the 68000 read as data, with the first reader PC, a count and the size of the reads |
| `mame_sound_test.lua` | blocks the game's sound writes and plays a list of commands one per slot, logging the YM2610 (`SOUNDLOG`, `SAMPLES`, `CMDS`, `TYPES`, `RESETCMD`, `SLOT`); `docs/sound.md` |
| `rom_map.py` | P ROM byte map PNG (and CSV) from the trace, `coverage/` and the ROM read logs (`make rom-map`) |
| `ngcd_extract.py` | extracts the ISO 9660 files of a raw MODE1/2352 Neo Geo CD data track, with a listing (LBA, size, SHA-1) |
| `spr_match.py` | converts a C ROM pair to the `.SPR` byte order, and maps every `.SPR` tile to its MVS tile number |

Most tools are adapted from the [SP-S2 BIOS disassembly](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly)
(commit `60864c8`, GPLv3, same author); `sp-s2/` keeps the unmodified copies for reference.
`include/neogeo.inc` and `symbols/bios/` come from the same commit (BIOS RAM: only the NeoGeoDev
wiki names, tag W).

MAME runs need `mame/roms/neogeo/` (`sp-s2.sp1`, `sfix.sfix`, `sm1.sm1`, `000-lo.lo`) and
`mame/roms/sengoku2/` (git-ignored); `MAME=/usr/games/mame` on Ubuntu. A traced run is slow
(about 4 frames per second alone, 2.7 with three in parallel).
