# Sound: the M1 driver and the command map

The 68000 talks to the Z80 through one byte at `$320000`. Everything below was measured on
2026-12-13 with MAME 0.264: the game's own writes to `$320000` were blocked, each command was sent
alone after the reset command `$07`, and every YM2610 register write was logged
(`tools/mame_sound_test.lua`). The full table is [`sound_commands.csv`](sound_commands.csv)
(441<!--f:sound_commands--> commands, with the channels used and the length heard). Audio clips are not in the repository
(SNK's sound); they are made again by the same script.

## The 68000 side (C)

- `sub_00263C` queues a sound request word into the ring at `$10D78C`: a word above `$FF` is sent
  as two bytes, the high byte first, one byte per frame.
- `sub_00260C` takes a 3-word entry from the table at `dat_040000` and picks the left, centre or
  right variant from the object's X position: many sound effects exist as L / C / R triplets.

## The Z80 driver (C, from the M1 code)

The routines have names in [m1/names.csv](../m1/names.csv). The M1 starts with the string `Ver 3.0 by MAKOTO.04/03/10`.

- The NMI handler (`$0066`) reads port 0. Commands `$01` and `$03` (driver resets) and `$10` are
  handled at once; every other byte goes to a ring buffer at `$FE4A`.
- The main loop (`$0126`) takes bytes from the ring. A 256-byte type table at `$596E` gives each
  command its kind:

| Type | Commands | Count | What it is |
|---|---|---|---|
| 1 | `$00-$1E` | | system commands, jump table at `$0C3A` (3-byte `jp` entries) |
| 2 | `$20-$5F` | 34 | music and jingles (FM + ADPCM, `$20` = silence) |
| 5 | `$60-$68`, `$7F` | 10 | SSG effects (table at `$31E0`) |
| 4 | `$87-$98` | 12 | ADPCM-B voices (1.2-5.9 s: speech and long effects) |
| 3 | `$C0-$FF` | 53 | ADPCM-A effects, mostly L / C / R triplets |

### Two-byte commands

Some system commands read the next byte from the ring as their argument (`sub_01F4`). An argument
below `$10` is ignored; above it, a bitmap selects which arguments are allowed.

| First byte | Handler | Argument | Heard |
|---|---|---|---|
| `$18` | `$0D4B` | effect number, bitmap `$3BBA`, played through `$0296` | 122 of 136 tested arguments sound, all on ADPCM-A |
| `$1A` | `$0D66` | effect number, bitmap `$3BDA`, played through `$02BF` | 190 of 191 sound, all on ADPCM-A |
| `$14` | `$0DD9` | effect number (bitmap `$3BBA`) | nothing: it stops that effect on the channels playing it (I, from the code) |
| `$15` | `$0E20` | same, bitmap `$3BDA` | stop (I, not tested) |
| `$19`, `$1B` | `$0D9F`, `$0DB5` | bitmaps `$50AE`, `$50CE` | nothing: both bitmaps are empty, so no argument is allowed (C) |
| `$0A` | `$0EF8` | stored in the channel block at `$FABE` | `$0A20` sounded, `$0A30` did not: effect not identified (?) |

`$18` and `$1A` are the effect banks the game uses most: in a 20-minute play session the bytes
`$18` and `$1A` were sent 91 and 69 times. The arguments tested are the 332 two-byte requests found
as immediates in the P ROM (`$18`, `$1A`, `$14` and `$0A` followed by a code).

## Music and jingles heard (single commands)

29 music tracks (still playing after 9.5 s: they loop) and 4 jingles (`$30`, `$31`, `$35`, `$42`,
3.8-5.9 s). Which area or screen asks for each one is in [music_table.md](music_table.md), and the
format of the music in [music.md](music.md).

## Open points

- Names for the tracks and effects (listening, with the owner).
- The 14 `$18 xx` and the one `$1A xx` requests that stayed silent: gated by the bitmap or need a
  playing sound (?).
- `$15` not tested; the NGCD `.Z80` driver differs and plays music from CD audio.
