# Code that ran in MAME

One address per line: every traced instruction that ran at least once in one run
(`tools/mame_coverage.sh NAME`, MAME debugger trace). The number at the end of a name is the run length in frames.

| File | Run |
|---|---|
| `attract_3000.txt`, `attract_12000.txt` | attract mode |
| `bot_1p_20000.txt`, `bot_nocont_12000.txt`, `varied_s1_12000.txt` | one player, bot (`tools/mame_bot_sengoku2.lua`, `mame_bot_varied.lua`), with or without continues |
| `p2_s5_12000.txt` | two players, bot |
| `bot_area1_s3.txt` ... `bot_area4_s1.txt`, `bot_ending_s3.txt` | each area from a saved state, then the ending (search bot, `tools/mame_bot_search.lua`) |
| `bot_tagpc_6000.txt` | area 1 after the fix that keeps the tagged program counters of the spawn-table routines (2026-12-21) |
| `aes_nocont_12000.txt`, `aes_vs_2400.txt`, `aes_vsdiff_2400.txt` | home console (AES): limited continues, VS mode, VS difficulties |
| `aes_card_save.txt`, `aes_card_load.txt` | AES memory card save and load |

Runs older than 2026-12-21 miss the spawn-table routines (their program counter carries a type byte).
Forced runs (`tools/mame_force.lua`) are not in these files: their evidence is in the notes of `symbols/rom_names.csv`. `forced/step6_names.txt` holds the named
addresses that ran in the final check of 2026-12-22 (about 400 short runs: area scripts started at every block, all spawn-table
entries, forced hits, menus); a name confirmed there ends with "ran in MAME, step 6".
Code that is in no file has not been seen, which does not mean it is unused.
