# Tools

| Tool | What it does |
|---|---|
| `ngcd_extract.py` | extracts the ISO 9660 files of a raw MODE1/2352 Neo Geo CD data track, with a listing (LBA, size, SHA-1) |
| `spr_match.py` | converts a C ROM pair to the `.SPR` byte order, and maps every `.SPR` tile to its MVS tile number |

`sp-s2/` holds unmodified copies of the tools of the
[SP-S2 BIOS disassembly](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly)
(commit `60864c8`, GPLv3, same author), the starting point of Stage 1. They are still written for the
system ROM (`$C00000`, BIOS call table, SP-S2 paths): each one moves to `tools/` once it is adapted
to the game (load address `$000000`, game vectors and header entry points as roots, game paths).
`include/neogeo.inc` and `symbols/bios/` (registers, BIOS RAM, cartridge header names) come from the
same commit.
