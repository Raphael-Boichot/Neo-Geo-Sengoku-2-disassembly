# Neo Geo Sengoku 2 disassembly, MVS and NGCD versions
## Work in progress

_Disclaimer: No original SNK copyrighted material is included in this repository. The GNU General Public License v3.0 applies exclusively to the disassembly methods, tools, and original interpretations or reconstructions of the code logic provided for explanatory and educational purposes. It does not grant any rights over the original SNK intellectual property._

This is part of a disassembly series of games I've been grinding for years on AES, MVS or NGCD. I know them sufficiently to guide the disassembly. The entry point was the [disassembly of the Neo Geo sp-s2 MVS bios](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly), which is generic enough to understand low level interactions of game with the various bioses of the system. All the games disassembled here have a special significance for me, the list is closed, there won't be any other game I will put effort on. The series comprises:
- [disassembly of NGH-005 Magician Lord](https://github.com/Raphael-Boichot/Neo-Geo-Magician-Lord-disassembly) (my beloved first AES game, punish me more!)
- [disassembly of NGH-010 Cyber Lip](https://github.com/Raphael-Boichot/Neo-Geo-Cyber-Lip-disassembly) (the first Neo Geo AES game I ever played)
- [disassembly of NGH-014 Mutation Nation](https://github.com/Raphael-Boichot/Neo-Geo-Mutation-Nation-disassembly) (my first NGCD game)
- [disassembly of NGH-024 Last Resort](https://github.com/Raphael-Boichot/Neo-Geo-Last-Resort-disassembly) (game that I consider as one on the best shmup of all times, grinded on MVS and NGCD)
- [disassembly of NGH-032 Robo Army](https://github.com/Raphael-Boichot/Neo-Geo-Robo-Army-disassembly) (my second AES game, grinded on AES and arcade)
- [disassembly of NGH-037 Crossed Swords](https://github.com/Raphael-Boichot/Neo-Geo-Crossed-Swords-disassembly) (grinded on NGCD and MVS late after SNK's fall)
- [disassembly of NGH-039 King of the Monsters 2](https://github.com/Raphael-Boichot/Neo-Geo-King-of-the-Monsters-2-disassembly) (my guilty pleasure grinded in arcade with sister)
- [disassembly of NGH-040 Sengoku 2](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-disassembly) (my prefered game of the series, grinded on all existing supports)
- [disassembly of NGH-089 Pulstar](https://github.com/Raphael-Boichot/Neo-Geo-Pulstar-disassembly) (my second NGCG game, finished in hard mode)

That's it. As you can see, most are early releases prior to the VS fighting mania and some may have not aged very well from a 2026 gameplay point of view. But I still consider these games as very representative of the golden era of video games / 2D pixel art.

## Concerning Sengoku 2 specifically
I [like this game](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-Red-Blood) and I just wanted to verify that:
- Recently (2026) leaked "hidden" features can be found in about 5 minutes by Claude (in the country of the blind, the one-eyed man is king).
- Other undocumented features exist like object viewer, level select or alternative credit staff roll (which took me about 5 more minutes to find with an oriented prompt)
- Unused material is still present in the ROM as I like finding this kind of cryptic thing

Other secondary (and optional) goals, apart from a full disassembly, are:
- Finding key differences between the MVS and NGCD versions (some bugs introduced during code porting in particular)
- Restoring the sound effects of the MVS versions in the NGCD version because they are crap (maybe one day)
- Elaborating an universal automatic workflow to convert any MVS games to NGCD and the inverse (maybe one day)

## Summary
The plan is in [ROADMAP.md](ROADMAP.md): the MVS cartridge first, then the Neo Geo CD release, then
an optional MVS to NGCD conversion guide. The working notes are in [SKILL.md](SKILL.md) (levels L0-L6,
toolchain, pitfalls, adapted from the SP-S2 BIOS disassembly, the Sengoku 2 Red Blood hack and the
Game Boy Camera disassembly), the practical guide (install, dumps, commands, MAME harness, traps) in
[HOW_TO_DISASSEMBLE.md](HOW_TO_DISASSEMBLE.md), what the dumps are in [docs/intake.md](docs/intake.md).
The [King of the Monsters 2 disassembly](https://github.com/Raphael-Boichot/Neo-Geo-King-of-the-Monsters-2-disassembly)
uses the same layout and tools.

## Status
The MVS cartridge and the AES home system run the same P ROM (the BIOS mode flag selects the AES
paths: level select, limited continues, memory card), so they share one column.

| Level | MVS / AES P ROM (`040-p1.p1`) | M1, S1, C, V ROMs | NGCD (`P040.PRG` and files) |
|---|---|---|---|
| L0 identical rebuild | done: `make check` gives the ROM's SHA-1 | done: `make roms-rebuild` gives the SHA-1 of all 8 files | not started (files extracted from track 1, `.SPR` tiles mapped) |
| L1 every byte typed | partial: code, data, free split; 5,429<!--f:layout_tables--> data tables written as rows by their reader ([data_layout.csv](symbols/data_layout.csv)), 665,105<!--f:layout_bytes--> bytes, among them the enemy scripts, the state-machine transitions, the animation scripts, frames and pictures, the texts and the palettes; a few hundred short values are still plain bytes | partial: M1 driver code traced ([m1/m1.asm](m1/m1.asm), 5,391<!--f:m1_insns--> Z80 instructions, the music data taken from the dump, its [format](docs/music.md) decoded); S1 and C as editable PNG tile sheets; V cut into 176<!--f:samples--> samples heard in MAME ([samples.csv](m1/samples.csv), 200<!--f:sample_pieces--> pieces with the gaps) | not started |
| L2 trace + observed | partial: 0<!--f:unresolved--> unresolved jumps; 24,809<!--f:covered--> addresses run in 17<!--f:coverage_runs--> [MAME runs](coverage/README.md) (whole game to the ending, AES menus, VS, card) | sound commands mapped by playing | not started (`neocdz` boots the game in MAME) |
| L3 names | partial: 4,938<!--f:rom_names--> routines named, tagged C / I / ? | partial: 107<!--f:m1_names--> M1 names ([m1/names.csv](m1/names.csv)) | not started (names to carry over from MVS by trace alignment) |
| L4 RAM names applied | partial: 294<!--f:ram_names--> names, every address the code uses except `$108000`, the base of a5; [object blocks](docs/objects.md) | not started | not started |
| L5 editable tree | done: `src/` in 8<!--f:modules--> files, 4,111<!--f:pointer_cells--> more ROM addresses in the data written as labels ([pointers.csv](symbols/pointers.csv)); with every file moved (`make relocate`) the game gives the same frames as the original in MAME: attract mode, areas 1 to 4 for the first 26,000 frames from power-on, the 110 spawn-table entries | not started | not started |
| L6 understanding | partial: undocumented content, menus, codes and endings, sound command map, characters, screen flow | not started | not started |

The program is 45,341<!--f:instructions--> instructions with 14,753<!--f:labels--> labels.
Each byte is code (195,784<!--f:bytes_code-->), data (668,463<!--f:bytes_data-->) or free `$FF` fill
(184,329<!--f:bytes_free-->).

### Names by tag

C: confirmed (code read with MAME evidence, or seen running). I: inferred from the code alone. ?: doubt. "Ran in MAME": the address is in a traced run (`coverage/`); data, and code seen only in forced runs, do not count.

| ROM area | Addresses | C | I | ? | Ran in MAME | Total |
|---|---|---|---|---|---|---|
| Engine: boot, objects, sprites, sound, areas | $000000-$00AC65 | 455<!--f:tag_eng_c--> | 68<!--f:tag_eng_i--> | 1<!--f:tag_eng_q--> | 344<!--f:tag_eng_r--> | 524<!--f:tag_eng_n--> |
| Players (four forms) | $00AC66-$0119F7 | 479<!--f:tag_ply_c--> | 19<!--f:tag_ply_i--> | 0<!--f:tag_ply_q--> | 275<!--f:tag_ply_r--> | 498<!--f:tag_ply_n--> |
| Enemies and bosses | $0119F8-$03049F | 3,124<!--f:tag_ene_c--> | 341<!--f:tag_ene_i--> | 0<!--f:tag_ene_q--> | 1,311<!--f:tag_ene_r--> | 3,465<!--f:tag_ene_n--> |
| Screens (title, demo, ending, ranking) and data | $0304A0-$0FFFFF | 409<!--f:tag_scr_c--> | 42<!--f:tag_scr_i--> | 0<!--f:tag_scr_q--> | 227<!--f:tag_scr_r--> | 451<!--f:tag_scr_n--> |
| **All** | | 4,467<!--f:tag_all_c--> | 470<!--f:tag_all_i--> | 1<!--f:tag_all_q--> | 2,157<!--f:tag_all_r--> | 4,938<!--f:tag_all_n--> |

### Findings

What the finished game never shows, in home (AES) and in arcade (MVS) mode:
- [Undocumented content](docs/undocumented.md): an object viewer, a live palette editor and an area select, with the way to open each one
- [Debug switches](docs/debug_switches.md): the bits of `$100001` that the code reads and never sets, and what each one does
- [Unused graphics](docs/graphics.md#pictures-that-no-script-shows): 138<!--f:unused_pictures--> of the 2,669<!--f:layout_picture--> pictures of the sprites are shown by nothing, drawn there from the ROM
- [Unreached tiles](docs/unreached/README.md): 1,651<!--f:tiles_never--> sprite tiles [never seen](docs/Unreached_tiles.png) and 41<!--f:tiles_forced--> [seen only in forced runs](docs/Unreached_tiles_forced_only.png), with [frames in context](docs/unreached/unreached_in_context_1.png)
- [Dead code](docs/dead_code.md): 108<!--f:dead_blocks--> blocks that nothing in the ROM reaches, and what no run has reached [yet](docs/not_seen.md)
- [Another sound program](docs/music.md#another-sound-program-in-the-rom) at the end of the sound ROM, with 11 tunes that are none of the game's own

What a player can reach:
- [Menus and screens](docs/menus.md), [codes](docs/codes.md) (the VS mode of the AES), [endings](docs/endings.md) and the [memory card](docs/memory_card.md)
- [Players' moves and orbs](docs/special_moves.md), and the [names](docs/game_terms.md) that the game's manual uses
- [Elements of gameplay and trivia](docs/gameplay_and_trivia.md)
- [Lots of Engrish](docs/engrish.md): spelling mistakes in the game's English and Spanish texts, because I like that

How the program works:
- [Enemies and bosses](docs/enemies.md), [area scripts](docs/stage_scripts.md), [characters](docs/characters.md) and [objects](docs/objects.md)
- [Screen flow](docs/screens.md), [MVS and AES paths](docs/mvs_aes.md), [graphics](docs/graphics.md) and [pictures](docs/pictures.md)
- [Sound](docs/sound.md), [music](docs/music.md) and [who asks for each tune](docs/music_table.md)

### Rebuild it

Put your own dump in `roms/mvs/` ([docs/intake.md](docs/intake.md) lists the files and their hashes), then:

```
make source check                  # P ROM: writes src/ and rebuilds the same file
make m1-source m1-check            # sound program
make gfx-source gfx-check          # tiles, as PNG
make samples-source samples-check  # samples
make consistency                   # checks the whole repository
```

### What is not done

The Neo Geo CD version is not started. On the cartridge, some short data are still plain bytes, 1,651<!--f:tiles_never--> tiles were never seen in a run,
and the names tagged I in the table above still need a run to confirm them.

## Program byte map
![Program byte map: code, data, palettes, tile maps, text and never-run code](docs/rom_map.png)

There is plenty of room for adding additional code ^_^

No ROM, CD file or extracted asset is in this repository: they are SNK's. Use your own dumps.

## Sources and thanks

- [NeoGeoDev wiki](https://wiki.neogeodev.org/): thanks to its authors. The hardware registers, BIOS calls, sprite format and RAM names used here follow its documentation.
- [Neo Geo SP-S2 BIOS disassembly](https://github.com/Raphael-Boichot/Neo-Geo-sp-s2-bios-disassembly): the BIOS side, the MAME coverage tools and the method this project started from.
- [Sengoku 2 Red Blood hack](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-Red-Blood): image naming and C ROM tile format.
- [Game Boy Camera disassembly](https://github.com/Raphael-Boichot/Game-Boy-Camera-disassembly): the levels L0-L6 and the repository consistency checker.
- Sengoku 2 FAQ by Dan GC (GameFAQs, 1999): a player's view of the moves and bosses, checked against the code in [special_moves.md](docs/special_moves.md).
- Sengoku Denshō 2, Japanese user's manual of the AES cartridge (SNK, NGH-040, 1993): the official names and controls, in [game_terms.md](docs/game_terms.md).
- [MAME](https://www.mamedev.org/): emulation, debugger and Lua scripting used for every run.
