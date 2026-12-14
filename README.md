# Neo Geo Sengoku 2 disassembly, MVS and NGCD versions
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
[P ROM byte map](docs/rom_map.png), and the [sprite tiles never displayed](docs/Unreached_tiles.png) in any MAME run so far (2,110 non-blank tiles of 49,152, from 80 runs including the no-death cheat runs, the cutscenes before the second and fourth areas and a long dragon fight). Sorted with the object viewer (forced, I): 397 belong to character actions never played and 63 to background pictures never shown, [in context](docs/unreached/); 1,650 are drawn by no viewer step ([sheet with row numbers](docs/unreached/unreached_no_owner_rows.png)); [who can show them](docs/unreached/callers.md); the owner's verdicts are in [owner_verdicts.csv](docs/unreached/owner_verdicts.csv).

## Status (2026-12-13)

| Component | L0 | L1 | L2 | L3-L6 |
|---|---|---|---|---|
| P ROM (`040-p1.p1`) | done (`make check`) | partial: data typed by reader in the ROM map, not yet in the source | partial: trace complete (0<!--f:unresolved--> unresolved jumps), 24,705<!--f:covered--> addresses run in 16<!--f:coverage_runs--> MAME runs: whole game to the ending, AES menus, VS, card | L3 partial: 155<!--f:rom_names--> routines named; L4 partial: 66<!--f:ram_names--> RAM names, object layout ([docs/objects.md](docs/objects.md)) |
| M1, S1, C, V | not started | not started | sound commands mapped by playing | not started |
| NGCD files | extracted, `.SPR` tiles mapped | not started | `neocdz` boots the game | not started |

### Levels by version (2026-12-14)

The MVS cartridge and the AES home system run the same P ROM (the BIOS mode flag selects the AES
paths: level select, limited continues, memory card), so they share one column.

| Level | MVS / AES cartridge (P ROM `040-p1.p1`) | NGCD (`P040.PRG` and files) |
|---|---|---|
| L0 identical rebuild | done: `make check` gives the ROM's SHA-1 | not started (files extracted from track 1) |
| L1 every byte typed | partial: data typed by reader in the ROM map, not yet in the source | not started |
| L2 trace + observed | partial: 0<!--f:unresolved--> unresolved jumps; 24,705<!--f:covered--> addresses run in 16<!--f:coverage_runs--> MAME runs (whole game to the ending, AES menus, VS, card) | not started (`neocdz` boots the game in MAME) |
| L3 names | partial: 155<!--f:rom_names--> routines named, tagged C / I / ? | not started (names to carry over from MVS by trace alignment) |
| L4 RAM names applied | partial: 66<!--f:ram_names--> RAM names, object block layout | not started |
| L5 editable tree | not started (single `src/p1.s`) | not started |
| L6 understanding | partial: hidden content (area select, VS, ending variants by form), sound command map, characters, screen flow | not started |
