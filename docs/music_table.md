# Tunes of the sound ROM

Written by `tools/music.py` (`make music`) from the M1 ROM; the format is explained in [music.md](music.md). No note is copied here.

"Asked by" says who requests the tune: from the 68000 program ([music_requests.csv](music_requests.csv)).
The length is that of one pass, and "loops to" is the time where the tune starts again. Notes count one pass, tied notes left out.

| Code | Address | Asked by | Length | Ends with | Channels | FM notes | Drum hits | ADPCM-B notes | Instruments | Samples |
|---|---|---|---:|---|---|---:|---:|---:|---:|---:|
| `$20` | `$05B6F` | silence | 0 s | silence | none | 0 | 0 | 0 | 0 | 0 |
| `$21` | `$05BE4` | area 1 | 168.8 s | loops to 15.7 s | FM 4, A 3, B | 1945 | 1373 | 283 | 2 | 19 |
| `$22` | `$0832B` | area 3, second demo | 82.6 s | loops to 4.1 s | FM 4, A 3, B | 1310 | 1226 | 114 | 4 | 18 |
| `$23` | `$09B83` | arrival of Kojiro (area 1 boss) | 96.7 s | loops to 2.9 s | FM 4, A 3, B | 1226 | 913 | 179 | 1 | 6 |
| `$26` | `$0ACF3` | area 2, first demo | 55.1 s | loops to 1.7 s | FM 4, A 3, B | 755 | 616 | 317 | 2 | 6 |
| `$27` | `$0B422` | end of area 2 | 39.3 s | loops to 0.0 s | FM 4, A 3, B | 224 | 379 | 103 | 2 | 4 |
| `$2A` | `$0BD41` | Kitsune (area 2 boss) | 54.0 s | loops to 0.1 s | FM 4, A 3, B | 334 | 536 | 101 | 2 | 5 |
| `$2B` | `$10000` | Yoshitsune (area 3 boss) | 73.1 s | loops to 0.1 s | FM 4, A 3, B | 595 | 781 | 101 | 2 | 8 |
| `$2C` | `$11001` | area 4 | 61.3 s | loops to 3.9 s | FM 4, A 3, B | 512 | 642 | 56 | 2 | 4 |
| `$2D` | `$11B66` | area 4 boss | 69.7 s | loops to 7.0 s | FM 4, A 3, B | 1897 | 601 | 115 | 3 | 8 |
| `$2E` | `$12CCC` | final boss | 60.6 s | loops to 7.4 s | FM 4, A 3, B | 591 | 348 | 168 | 2 | 4 |
| `$2F` | `$0CB9E` | warps and boss fades (area events 6, 22, 23, 24) | 1005.1 s | end of tune | A 3 | 0 | 3617 | 0 | 0 | 4 |
| `$30` | `$0CCDF` | nothing found in the 68000 program | 6.4 s | end of tune | FM 4, A 3, B | 12 | 43 | 4 | 2 | 4 |
| `$31` | `$0CE82` | `Ending_Wait1` | 7.4 s | end of tune | FM 4, A 3, B | 37 | 35 | 8 | 2 | 5 |
| `$32` | `$13D04` | `Intro_Show`, `Title_Show` | 27.6 s | end of tune | FM 4, A 3, B | 165 | 175 | 45 | 2 | 4 |
| `$33` | `$0D034` | `AreaChange_Run` | 15.2 s | end of tune | FM 4, A 3, B | 79 | 132 | 9 | 1 | 4 |
| `$34` | `$0D3E0` | `AreaChange4_Init` | 13.9 s | end of tune | FM 4, A 3, B | 106 | 126 | 13 | 1 | 4 |
| `$35` | `$0D831` | start of area 1 | 6.3 s | end of tune | FM 4 | 120 | 0 | 0 | 1 | 0 |
| `$36` | `$0D970` | areas 1 and 4 | 31.9 s | loops to 0.5 s | FM 4, A 2, B | 256 | 168 | 28 | 1 | 1 |
| `$38` | `$0DD83` | area 1 | 33.4 s | loops to 2.0 s | FM 4, A 2, B | 431 | 275 | 103 | 1 | 3 |
| `$39` | `$142A5` | area 2 | 31.9 s | loops to 0.5 s | FM 4, A 2, B | 208 | 115 | 33 | 1 | 3 |
| `$3A` | `$145CF` | area 2 | 69.3 s | loops to 6.3 s | FM 4, A 3, B | 863 | 861 | 78 | 4 | 7 |
| `$3B` | `$15148` | area 3 | 31.7 s | loops to 0.2 s | FM 4, A 3, B | 216 | 33 | 27 | 1 | 2 |
| `$3C` | `$0E384` | `Intro_Run` | 12.8 s | end of tune | FM 4, A 3, B | 102 | 86 | 15 | 2 | 4 |
| `$3D` | `$0E700` | area 4 | 28.4 s | loops to 0.0 s | A 3 | 0 | 271 | 0 | 0 | 5 |
| `$3E` | `$153DE` | `Story_Start` | 16.0 s | loops to 0.3 s | FM 4 | 512 | 0 | 0 | 1 | 0 |
| `$3F` | `$0E98E` | area 3 | 43.3 s | loops to 0.0 s | A 3, B | 0 | 104 | 19 | 0 | 13 |
| `$40` | `$0ED6A` | form changes and horse rides | 15.8 s | end of tune | A 3 | 0 | 3 | 0 | 0 | 1 |
| `$41` | `$155E0` | `StaffRoll_Show` | 69.0 s | loops to 0.0 s | FM 4, A 6, B | 772 | 465 | 92 | 2 | 5 |
| `$42` | `$0EE56` | `GameOver_SaveCard` | 4.0 s | end of tune | A 6 | 0 | 6 | 0 | 0 | 3 |
| `$43` | `$0EF0A` | `Intro_Show`, other version | 31.5 s | end of tune | FM 4, A 3, B | 181 | 199 | 48 | 2 | 4 |
| `$44` | `$162DB` | `Ending_Picture1` | 42.7 s | end of tune | FM 4, A 3, B | 1216 | 237 | 30 | 1 | 2 |
| `$47` | `$16672` | `EndingCastle_Init` | 16.1 s | end of tune | A 6 | 0 | 91 | 0 | 0 | 4 |
| `$5F` | `$0F511` | the system ROM, for its NEO-GEO logo screen (command `$02`, `Cmd02_LogoTune`) | 7.1 s | end of tune | FM 4 | 144 | 0 | 0 | 2 | 0 |

## Bytes that no tune reads

The tunes read 67,012 different bytes from `$5B6F`. The rest of the ROM is:

- 0 endings of 4 bytes (a rest and "end of tune") behind a jump, that the player never reaches
- `$0F7AA-$0FE9A`: empty ($00)
- `$0FE9B-$0FEAF`: the text `ABCDEFGHOJKLMNOPQRSTU`
- `$0FEB0-$0FFFF`: empty ($FF)
- `$15B88-$15B88`: the text `B`
- `$15BAA-$15BAA`: the text `B`
- `$160EC-$160EC`: the text `B`
- `$160FA-$160FA`: the text `B`
- `$1698D-$1AA0D`: 1f 1f 00 80 18 0c 1f 1f 80 84 0c 0c 20 4a 80 84
- `$1AA0E-$1AAAF`: empty ($00)
- `$1AAB0-$1FFFF`: 05 07 fd 03 00 00 08 03 01 01 00 1b 12 12 00 00

## Tunes of the other sound program

Left at the end of the ROM, see [music.md](music.md#another-sound-program-in-the-rom). "Notes" counts the tracks that can be read.

| Code | Address in that program | Length | Notes | State |
|---|---|---:|---:|---|
| `$20` | `$56D5` | 0.3 s | 0 | complete |
| `$21` | `$5742` | 13.3 s | 4 | complete |
| `$22` | `$57FB` | 6.8 s | 77 | complete |
| `$23` | `$5947` | 6.7 s | 10 | complete |
| `$24` | `$5A87` | 9.3 s | 11 | complete |
| `$25` | `$5BD9` | 4.7 s | 15 | complete |
| `$26` | `$5C6C` | 17.7 s | 3 | complete |
| `$27` | `$5D75` | 8.7 s | 4 | complete |
| `$28` | `$5E73` | 6.0 s | 57 | complete |
| `$29` | `$5F8E` | 31.7 s | 1042 | complete |
| `$2A` | `$64D0` | 50.8 s | 1201 | complete |
| `$2C` | `$6E57` | 23.9 s | 775 | cut: FM 1 |
| `$2D` | `$752E` | 69.0 s | 867 | complete |
| `$2E` | `$7C68` | 50.3 s | 422 | cut: FM 4, ADPCM-A 1, ADPCM-A 2, ADPCM-A 3, ADPCM-B |
| `$2F` | | | | not in the ROM any more |
| `$30` | | | | not in the ROM any more |
| `$31` | | | | not in the ROM any more |
| `$32` | | | | not in the ROM any more |
| `$33` | | | | not in the ROM any more |
| `$34` | | | | not in the ROM any more |
| `$36` | | | | not in the ROM any more |
| `$37` | | | | not in the ROM any more |
| `$38` | | | | not in the ROM any more |
| `$39` | | | | not in the ROM any more |
| `$3A` | | | | not in the ROM any more |
| `$3B` | | | | not in the ROM any more |
| `$3C` | | | | not in the ROM any more |
| `$3D` | | | | not in the ROM any more |
| `$3E` | | | | not in the ROM any more |
| `$3F` | | | | not in the ROM any more |
| `$40` | | | | not in the ROM any more |
| `$41` | | | | not in the ROM any more |
| `$42` | | | | not in the ROM any more |
| `$50` | | | | not in the ROM any more |
| `$5F` | | | | not in the ROM any more |
