# Tools

| Tool | What it does |
|---|---|
| `romtool.py` | swap the bytes of every word (MAME order <-> 68000 order), check a SHA-1 |
| `trace.py` | recursive-descent tracer of the P ROM (Capstone): roots, tables, object state routines, speculative passes |
| `gen_source.py` | writes `src/p1.s`, `neogeo.inc`, `ram.inc` and loops assemble-compare until the image is identical (`make source`) |
| `symbols.py` | loads the names: `symbols/*.csv` (game) and `symbols/bios/*.csv` (registers, BIOS RAM, BIOS calls, header) |
| `stats.py` | the counts behind the level table (`make stats`) |
| `missed.py` | code that ran in MAME but is not in the static trace (`make missed`): candidates for `entry` hints |
| `hints.txt` | hand corrections for the tracer, each with its reason |
| `mame_coverage.sh` | traced MAME run: unique executed P ROM addresses to `coverage/NAME.txt` (`BOT=1` plays with the bot) |
| `mame_trace.lua`, `mame_inputs.lua`, `mame_run.lua`, `mame_bot_sengoku2.lua` | MAME autoboot scripts (inputs, DIPs, memory card, bot) |
| `ngcd_extract.py` | extracts the ISO 9660 files of a raw MODE1/2352 Neo Geo CD data track, with a listing (LBA, size, SHA-1) |
| `spr_match.py` | converts a C ROM pair to the `.SPR` byte order, and maps every `.SPR` tile to its MVS tile number |

Most tools are adapted from the [SP-S2 BIOS disassembly](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly)
(commit `60864c8`, GPLv3, same author); `sp-s2/` keeps the unmodified copies for reference.
`include/neogeo.inc` and `symbols/bios/` come from the same commit (BIOS RAM: only the NeoGeoDev
wiki names, tag W).

MAME runs need `mame/roms/neogeo/` (`sp-s2.sp1`, `sfix.sfix`, `sm1.sm1`, `000-lo.lo`) and
`mame/roms/sengoku2/` (git-ignored); `MAME=/usr/games/mame` on Ubuntu. A traced run is slow
(about 4 frames per second alone, 2.7 with three in parallel).
