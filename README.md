# Neo Geo Sengoku 2 disassembly, MVS and NGCD version
Disassembly of Sengoku 2 Neo Geo game

The plan is in [ROADMAP.md](ROADMAP.md): the MVS cartridge first, then the Neo Geo CD release, then
an optional MVS to NGCD conversion guide. [SKILL.md](SKILL.md) is the working method (levels L0-L6,
toolchain, pitfalls), adapted from the SP-S2 BIOS disassembly, the Sengoku 2 Red Blood hack and the
Game Boy Camera disassembly.

The practical guide (install, dumps, commands, MAME harness, traps) is
[HOW_TO_DISASSEMBLE.md](HOW_TO_DISASSEMBLE.md). Findings so far: [AES level select, VS modes and
memory card](docs/aes.md), [debug switches and the hidden object viewer](docs/hidden.md),
[sound driver and command map](docs/sound.md), the [screen flow](docs/screens.md), the
[object block layout](docs/objects.md), the [character codes](docs/characters.md), and the
[P ROM byte map](docs/rom_map.png), and the [sprite tiles never displayed](docs/Unreached_tiles.png) in any MAME run so far (2,970 non-blank tiles of 49,152, from 63 runs including the two no-death cheat runs).

## Status (2026-12-13)

| Component | L0 | L1 | L2 | L3-L6 |
|---|---|---|---|---|
| P ROM (`040-p1.p1`) | done (`make check`) | partial: data typed by reader in the ROM map, not yet in the source | partial: trace complete (0<!--f:unresolved--> unresolved jumps), 24,705<!--f:covered--> addresses run in 16<!--f:coverage_runs--> MAME runs: whole game to the ending, AES menus, VS, card | L3 partial: 155<!--f:rom_names--> routines named; L4 partial: 66<!--f:ram_names--> RAM names, object layout ([docs/objects.md](docs/objects.md)) |
| M1, S1, C, V | not started | not started | sound commands mapped by playing | not started |
| NGCD files | extracted, `.SPR` tiles mapped | not started | `neocdz` boots the game | not started |
