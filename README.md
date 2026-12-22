# Neo Geo Sengoku 2 disassembly, MVS and (maybe) NGCD versions
## Work in progress

## Because if it's not public, it does not exist
I [like this game](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-Red-Blood) and I just wanted to verify that:
- Recently (2026) leaked "hidden" features can be found in about 5 minutes by Claude
- Other undocumented features exist like object viewer, level select or alternative credit staff roll (which took me about 5 more minutes to find with an oriented prompt)
- Unused material is still present in the ROM as I like finding this kind of cryptic thing

Other secondary (and optional) goals, apart from a full disassembly, are:
- Finding key differences between the MVS and NGCD versions (some bugs introduced during code porting in particular)
- Restoring the sound effects of the MVS versions in the NGCD version because they are crap (maybe one day)
- Elaborating an universal automatic workflow to convert any MVS games to NGCD and the inverse (maybe one day)
- Learning enough to port other arcade games to the Neo Geo (In The Hunt my love for example 💕, maybe one day)

As I work on it on my free time on rest of tokens and as it is a very huge work, It will maybe never be finished and I don't care. I started Neo Geo disassembly by this game for two simple reasons: the gameplay is poor enough to be played from the begining to the end by stupid A.I. bots and I know very well the game following my blood hack.

This ends my human contribution, everything else is machine generated.

## Summary
The plan is in [ROADMAP.md](ROADMAP.md): the MVS cartridge first, then the Neo Geo CD release, then
an optional MVS to NGCD conversion guide. [SKILL.md](SKILL.md) is the working method (levels L0-L6,
toolchain, pitfalls), adapted from the SP-S2 BIOS disassembly, the Sengoku 2 Red Blood hack and the
Game Boy Camera disassembly.

The practical guide (install, dumps, commands, MAME harness, traps) is
[HOW_TO_DISASSEMBLE.md](HOW_TO_DISASSEMBLE.md).

Findings so far:
- [Undocumented contents](docs/undocumented.md): object viewer, VS mode, ending variants
- [MVS and AES paths](docs/mvs_aes.md): what the AES flag changes, how the game keeps the inputs, the AES memory card save
- [Debug switches](docs/debug_switches.md): the bits of `$100001` the code reads and what each one does
- [Lots of Engrish](docs/engrish.md): spelling mistakes in the game's English and Spanish texts, because I like that
- Unreached tiles in context (to be updated during disassembly): [page 1](docs/unreached/unreached_in_context_1.png), [page 2](docs/unreached/unreached_in_context_2.png), [page 3](docs/unreached/unreached_in_context_3.png), [page 4](docs/unreached/unreached_in_context_4.png), [page 5](docs/unreached/unreached_in_context_5.png) and [full list](docs/Unreached_tiles.png) in any unforced MAME run so far: 2,072 non-blank tiles of 49,152, from 80 runs (including the no-death cheat runs, the cutscenes before the second and fourth areas, and a long dragon fight) and the boss fights of 2026-12-19. Two categories:
  - **never seen (no run, forced or not):** 2,029 tiles, [full list](docs/Unreached_tiles.png) ([labels](docs/unreached/unreached_labels.csv));
  - **seen only in forced runs** (`tools/mame_force.lua`, breakpoints from saved states): 41 tiles, the dragon's air-hit pose 19:10, 3 tiles of its unused sub-action 19:14, 18 tiles of the kunoichi's unused sub-actions (codes $10 / $23) 8 tiles of the small fish of spawn entry 26 (13:0B) and 3 tiles of the axeman's move 3 (no viewer owner) ([sheet](docs/Unreached_tiles_forced_only.png), [list](docs/unreached/forced_only.csv)).
  The 38 tiles of the dragon's leap (19:05) were reached by an unforced bot fight (2026-12-19). The in-context pages are from 2026-12-14 and still frame those 52 tiles (2 more, $05BB8 and $05BC0, palette $79, were drawn in an unforced run of the area 4 boss fight, 2026-12-20). The never-seen tiles, sorted with the object viewer (forced, I):
  - 326 belong to character actions never played, and 63 to background pictures never shown ([in context](docs/unreached/));
  - 1,640 are drawn by no viewer step ([sheet with row numbers](docs/unreached/unreached_no_owner_rows.png), sheet from before 2026-12-22);
  - unused animations: action-table entries of the bosses, the kunoichi and the hannya masks that no routine selects and no MAME run logged, each forced in MAME and captured ([unused_subactions.csv](docs/unreached/unused_subactions.csv), [sheets](docs/unreached/unused/), 2026-12-20);
  - [who can show them](docs/unreached/callers.md), and the owner's verdicts in [owner_verdicts.csv](docs/unreached/owner_verdicts.csv).

## P ROM byte map
![P ROM byte map: code, data, palettes, tile maps, text and never-run code](docs/rom_map.png)

There is plenty of room for adding additional code ^_^

## Status (2026-12-15)
The MVS cartridge and the AES home system run the same P ROM (the BIOS mode flag selects the AES
paths: level select, limited continues, memory card), so they share one column.

| Level | MVS / AES P ROM (`040-p1.p1`) | M1, S1, C, V ROMs | NGCD (`P040.PRG` and files) |
|---|---|---|---|
| L0 identical rebuild | done: `make check` gives the ROM's SHA-1 | not started | not started (files extracted from track 1, `.SPR` tiles mapped) |
| L1 every byte typed | partial: data typed by reader in the ROM map, not yet in the source | not started | not started |
| L2 trace + observed | partial: 0<!--f:unresolved--> unresolved jumps; 24,809<!--f:covered--> addresses run in 17<!--f:coverage_runs--> MAME runs (whole game to the ending, AES menus, VS, card) | sound commands mapped by playing | not started (`neocdz` boots the game in MAME) |
| L3 names | partial: 1,787<!--f:rom_names--> routines named, tagged C / I / ? | not started | not started (names to carry over from MVS by trace alignment) |
| L4 RAM names applied | partial: 294<!--f:ram_names--> RAM names, [object block layout](docs/objects.md) | not started | not started |
| L5 editable tree | not started (single `src/p1.s`) | not started | not started |
| L6 understanding | partial: hidden content (area select, VS, ending variants by form), sound command map, characters, screen flow | not started | not started |

### Names by tag

C: confirmed (code read with MAME evidence, or seen running). I: inferred from the code alone. ?: doubt.

| ROM area | Addresses | C | I | ? | Total |
|---|---|---|---|---|---|
| Engine: boot, objects, sprites, sound, areas | $000000-$00AC65 | 145<!--f:tag_eng_c--> | 1<!--f:tag_eng_i--> | 1<!--f:tag_eng_q--> | 147<!--f:tag_eng_n--> |
| Players (four forms) | $00AC66-$0119F7 | 5<!--f:tag_ply_c--> | 0<!--f:tag_ply_i--> | 0<!--f:tag_ply_q--> | 5<!--f:tag_ply_n--> |
| Enemies and bosses | $0119F8-$03049F | 1,462<!--f:tag_ene_c--> | 144<!--f:tag_ene_i--> | 0<!--f:tag_ene_q--> | 1,606<!--f:tag_ene_n--> |
| Screens (title, demo, ending, ranking) and data | $0304A0-$0FFFFF | 26<!--f:tag_scr_c--> | 3<!--f:tag_scr_i--> | 0<!--f:tag_scr_q--> | 29<!--f:tag_scr_n--> |
| **All** | | 1,638<!--f:tag_all_c--> | 148<!--f:tag_all_i--> | 1<!--f:tag_all_q--> | 1,787<!--f:tag_all_n--> |

## Sources and thanks

- [NeoGeoDev wiki](https://wiki.neogeodev.org/): thanks to its authors. The hardware registers, BIOS calls, sprite format and RAM names used here follow its documentation.
- [Neo Geo SP-S2 BIOS disassembly](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly): the BIOS side, the MAME coverage tools and the method this project started from.
- [Sengoku 2 Red Blood hack](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-Red-Blood): image naming and C ROM tile format.
- [Game Boy Camera disassembly](https://github.com/Raphael-Boichot/Game-Boy-Camera-disassembly): the levels L0-L6 and the repository consistency checker.
- [MAME](https://www.mamedev.org/): emulation, debugger and Lua scripting used for every run.
