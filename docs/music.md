# The format of the music

Tags: C read in the code or seen in MAME, I inferred. The player is `PlayMusic` and `Track_ReadByte` in [m1/m1.asm](../m1/m1.asm). The list of the tunes and who asks for
each is in [music_table.md](music_table.md) (`make music`). No note is stored in this repository; `python3 tools/music.py roms/mvs/040-m1.m1 --dump 21` prints a tune from your dump.
The sound driver is the one of [King of the Monsters 2](https://github.com/Raphael-Boichot/Neo-Geo-King-of-the-Monsters-2-disassembly), where the format was decoded first: 5,118 of the
5,293 instructions traced here have the same counterpart there.

**How it was checked (C):** all the tunes can be walked to their end without one byte that the format does not explain. The 33 tunes other than the silence `$20` were then
played in MAME for 25 seconds each, alone after a reset: all of the 12,936 notes that the sound chip received fall at the computed time (within 0.03 s), and all of the 4,701
drum samples are the computed ones.

## Another sound program in the ROM

From `$18000` to the end of the M1 ROM lies **most of a second sound program with its own music (C)**, with the bytes swapped two by two, so the Z80 could not run it as it is.

- **What it is:** another version of the same MAKOTO driver. Its calls and jumps fit together when its address 0 is put at `$17F30` of the ROM. Its start (`$0000-$00CF`) and everything
  from its address `$80D0` on are missing.
- **Its music:** its table lists 35 codes, `$20` to `$5F`. Twelve can still be read to their end: the silence and 11 that sound, among them three long pieces (`$29`, 32 s;
  `$2A`, 51 s; `$2D`, 69 s). Two more are damaged, the others are gone ([list](music_table.md#tunes-of-the-other-sound-program)). They are none of the tunes the game can play: no track starts like one of the current tunes.
- **Not known:** which game or which stage of the work it comes from. The bytes from `$1698D` to `$17FFF` look like music in the same swapped order, but no table entry was matched with them.
- Nobody has heard them yet: the lengths and notes are computed, and their samples may not be in the V ROMs of this game.

The unused space at the end of the ROM was probably never cleared before the game's own data was written over it (I).

## The hidden check, and its mistake

At start, `Protection_Jump` (`$0183`) tests if two ROM windows of the Z80 show the same bytes, which happens when the bank switching does not do what the game expects. If they do, it
jumps into code hidden at `$1EEDC`, in the middle of that leftover music (it overwrites part of its tune `$2C`). The hidden code should compare 13 bytes of the caller, then go on at `$0195` (C).

It reads its two addresses at `$00CC` and `$00CE`, but in this version they are at `$00AC` and `$00AE`. In the leftover program the start routine is at `$00D0`, exactly behind `$00CC-$00CF`:
the check was written for that layout and not corrected (I). In MAME, where the test is true, the Z80 therefore runs a few bytes of instrument data as code and comes back by luck; the game works (C).

## What is unused

- **Tune `$30`**, a jingle of 6.4 seconds: no request was found in the 68000 program (I). Codes `$24`, `$25`, `$28`, `$29`, `$37`, `$45`, `$46` and `$48-$5E` have no tune.
- A **leftover text, `ABCDEFGHOJKLMNOPQRSTU`** (with an O for the I), at `$FE9B`, the same as in King of the Monsters 2.
- **4 of the 20 FM instruments** (`FmPatches`, `$2D50`): 0, 4, 5 and 15.
- **30 of the 42 commands** below are in no tune. Some serve the effects, which are written in the same language and were not counted.
- The sound program answers every command of the 68000 with a code (`ReplyTable`), but the 68000 never reads it (C).

## A tune

`MusicTable` (`$3160`) gives the address for code `$20` + n. `MusicBanks` (`$2D10`) says which half of the ROM is behind `$8000-$FFFF`: 0 for file offsets `$8000-$FFFF`,
1 for `$10000-$17FFF`. The header has 49 bytes:

| Offset | Meaning |
|---:|---|
| 0 | not read |
| 1 to 22 | addresses of the 11 tracks, low byte first: FM 1 to 4, ADPCM-A 1 to 6 (drums and short samples), ADPCM-B (one sample played at different pitches) |
| 23 | tempo: timer B of the YM2610. One tick lasts (256 - tempo) x 0.288 ms |
| 24, 26 | levels of ADPCM-B and FM (I for which is which) |
| 25 | level of ADPCM-A (register `$101`) |
| 27, 29 ... 47 | one byte per track: bit 0 = the track is used |

## A track

| First byte | Meaning |
|---|---|
| `$01` to `$30` | a note: the byte is its length in ticks; `$00` puts a longer length in the next byte. Then two bytes, volume and note |
| `$31` to `$5F` | a command |
| `$60` to `$7F` | never used |
| `$80` and up | instrument number + `$80`, then up to three bytes from `$80`: volume, detune, fine tuning |

Volume byte: bits 0 to 5 are the volume, bit 6 makes a rest, bit 7 starts a new note (when it is 0 the note before goes on). Note byte: octave in the high half and
semitone in the low half for FM and ADPCM-B; number of a sample in `EffectBank18` for ADPCM-A.

## The commands

`MusicOpcodeTable` (`$2502`), byte - `$30`. "Uses" counts the places in the data of the tunes.

| Byte | Bytes after it | What it does | Uses |
|---|---:|---|---:|
| `$31` | 1 | start of a passage played n times | 418 |
| `$32` | 1 | same | 4 |
| `$33` | 1 | tempo | 0 |
| `$34` | 0 | end of the passage | 418 |
| `$35` | 2 | play the passage at this address | 103 |
| `$36` | 0 | back from it | 62 |
| `$37` | 2 | timer A of the chip | 0 |
| `$38` | 0 | end of a passage started with `$32` | 4 |
| `$39` | 2 | jump to this address (how most tunes loop) | 111 |
| `$3A` | 1 | transpose | 0 |
| `$3B` | 1 | play an effect of `EffectBank18` | 0 |
| `$3D` | 1 | row of `GateTable`: how early notes are cut | 0 |
| `$3F` | 1 | fade out | 0 |
| `$40` | 0 | end of the tune | 234 |
| `$41` | 0 | stop the Z80 (`di`, `halt`): the sound is dead until a reset | 0 |
| `$42` | 0 | start the track again | 29 |
| `$43` | 1 | play a voice of `VoiceBank19` | 0 |
| `$44` | 1 | side: left, right or both | 428 |
| `$45` | 0 | clears a flag of the player | 0 |
| `$46` | 1 | sample used by the ADPCM-B notes | 83 |
| `$47` | 1 | start another tune | 0 |
| `$4B` | 8 | vibrato of ADPCM-B | 0 |
| `$4C` | 1 | switch it on for the music | 0 |
| `$4D` | 0 | clear the six effect blocks | 0 |
| `$4E` | 1 | FM vibrato (register `$22`) | 1 |
| `$4F` | 1 | switch of the track | 0 |
| `$50` | 2 | write a register of the chip | 0 |
| `$51` | 1 | mixer value of the SSG | 0 |
| `$52` | 1 | switch the ADPCM-B vibrato on for the effects | 0 |
| `$53` | 3 | envelope of the SSG | 0 |
| `$54` | 1 | play an SSG effect | 0 |
| `$55` | 0 | end of an SSG effect | 0 |
| `$56` | 1 | volume of the instrument | 0 |
| `$57` | 5 | volume slide of ADPCM-B | 0 |
| `$58` | 1 | its mode | 0 |
| `$59` | 0 | stop ADPCM-B | 0 |
| `$5A` | 0 | end of an ADPCM-A sequence | 0 |
| `$5B` | 1 | switch the slide on for the music | 0 |
| `$5C` | 1 | same for the effects | 0 |
| `$5D` | 1 | same as `$52` | 0 |
| `$5E` | 1 | speed of the fade | 0 |
| `$5F` | 1 | pitch slide of an SSG track | 0 |

`$30`, `$3C`, `$3E`, `$48`, `$49` and `$4A` do nothing.
