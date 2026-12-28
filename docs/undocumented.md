# Undocumented content

What the finished game never shows, in home (AES) and in arcade (MVS) mode.

1. [Object viewer](#object-viewer)
2. [Palette editor](#palette-editor)
3. [Area select](#area-select)
4. [Hex patches of the P ROM](#hex-patches-of-the-p-rom)
5. [Development code never run](#development-code-never-run)

On other pages: [debug switches](debug_switches.md), the bits of `$100001` that open the first three;
[unused graphics](graphics.md#pictures-that-no-script-shows); [dead code](dead_code.md);
[eleven tunes of another game](music.md#another-sound-program-in-the-rom); [unused enemy moves](enemies.md).

Not hidden, because a player reaches them in one of the two modes: the [VS mode](codes.md) of the AES, the
[menus](menus.md), the [memory card](memory_card.md) and the [endings](endings.md).

Read from the disassembly (`src/`) and checked in MAME 0.264. Tags: C = code read and seen in
MAME, I = inferred, ? = doubt. The Universe BIOS 4.0 (`uni-bios_4_0.rom`, CRC `a7aab458`, `-bios unibios40`
on MAME's `aes` and `neogeo` drivers) is not in this repository.

## Object viewer

A screen that shows every character animation (`$0336B0`) and every background picture. It needs bit 4
of `$100001` (forced: no code of the game sets it), then P1 C on the title screen. It shows CH CODE,
ACT CODE, ACT SUB, CENTER X/Y and RANGE X/Y over a background.

Buttons: P1 A next character code (`+$72`), P1 B next sub-action (`+$74`), P1 Select with A or B
steps back; P2 A/B next or previous background picture (`BgLayer_LoadPicture`, `$0045B4`); P2 stick
scrolls the view (a sprite cut by the screen edge comes into view); P1 D toggles the range box.

### Opening it in MAME

1. Let the game boot past the SNK logo (setting the bit at power-on stops the boot).
2. Set bit 4 of `$100001`: in the debugger `b@100001 = b@100001 | 10`, or a cheat whose `run` action
   is `maincpu.pb@100001=maincpu.pb@100001|10` (`POKES=100001=10` in `tools/mame_inputs.lua`).
3. On the title screen press P1 C.

![Object viewer: title, viewer opened, codes $02 and $16](guide/Viewer_MAME_steps.png)

### Opening it with the Universe BIOS 4.0 (Patch Memory)

Let the game reach its intro or title first.

1. Hold Start and press A+B+C: the In Game Menu. Press Down twice to PATCH MEMORY, then A.
2. The cursor starts on the high digit of WR (A adds 1, B takes 1, Right moves to the low digit).
   Press A once: WR = `0x10`.
3. Press Right twice to reach MEMORY, then A once: `0x100000`. Press Right five times to its last
   digit, then A once: `0x100001`.
4. Press Right twice (past the `-` separator): PATCH is highlighted and writes the value; it now shows
   `0x10`. Press C twice to leave.
5. On the title screen press P1 C.

![Universe BIOS 4.0: In Game Menu, Patch Memory $100001 = $10, the viewer](guide/Viewer_Unibios40_steps.png)

The bit stays set until the next reset. Frames of the MAME check (`aes` driver, 60 per second):
300 A (dismiss), 1500 Start+A+B+C, 1560 Down, 1600 Down, 1640 A, 1700 Left, 1730 A, 1760 Right,
1790 Right, 1820 A, 1850-1970 Right x5, 2000 A, 2030 Right, 2070 Right, 2120 C, 2180 C, then C.

### Permanently

The `viewer` [hex patch](#hex-patches-of-the-p-rom): P1 C on the title opens it, with no RAM change.

### Scripts

`BOT=viewer` in `tools/mame_viewer.lua` (`VIEW_GALLERY`, `VIEW_CODE`, `VIEW_ALL`) steps through 256
backgrounds and 160 x 24 animation codes; the tiles it shows are counted apart from the played runs in
the tile sheets because the entry is forced.

## Palette editor

A window that edits the palettes on screen while the game is paused (`Debug_PaletteEditor`, `$034902`, C). It opens as soon
as bit 1 of `$100001` is set during play and closes when the bit is cleared; no code of the game sets the bit. It shows
PAL_NO (palette 0 to 255, decimal) and the red, green and blue of its 16 colours (0 to F), each from `00` to `1F` in
hexadecimal. A change shows at once.

### Opening it with the Universe BIOS 4.0 (Patch Memory)

Start a game first. The numbers are those of the pictures.

1. Hold Start and press A+B+C: the In Game Menu. Press Down twice to PATCH MEMORY, then A.
2. Set the address and the value, then patch:
   - WR: the cursor starts on the high digit. Press Right, then A twice: `0x02`.
   - MEMORY: press Right, then A once: `0x100000`. Press Right five times to the last digit, then A once: `0x100001`.
   - Press Right twice: PATCH is highlighted and shows `0x02`.
3. Press C twice: the game comes back paused, with the window open.
4. Hold Select and push the stick to move the window off the character.
5. Release Select, then press Right until PAL_NO is 016, the palette of Claude in area 1.
6. Edit. Here colour 6 has A twice (`1E` wraps to `00`) and C once (`1F` to `00`), and colour 5 has C once and Select+B once:
   the purple vest is now green.
7. Select+D turns the keep flag on: PAL_NO is red, and changes are no longer put back.
8. To close, open the In Game Menu again and patch the same address with WR = `0x00`.
9. The game goes on with the new colours, until it loads that palette again.

![Universe BIOS 4.0 palette editor: menu, patch $100001 = $02, window, window moved, palette 16, vest edited, keep flag, patch $00, game resumed](guide/Palette_editor_Unibios40.png)

### Buttons (player 1, all tested in MAME)

| | Alone | With Select held |
|---|---|---|
| Left / Right | previous / next palette (0 and 255 are neighbours); hold to repeat | moves the window |
| Up / Down | previous / next colour; hold to repeat | moves the window |
| A / B / C | red / green / blue +1 (`1F` goes to `00`) | red / green / blue -1 (`00` goes to `1F`) |
| D | keeps the changes made so far to this palette | keep flag on or off |

Leaving a palette puts its old colours back, unless D was pressed after the change, the keep flag is on, or the window
was moved after the change (moving it saves the palette again).

Palettes to try at the start of area 1: 10 (portrait of player 1), 16 (Claude), 139 (green dragon), 144 (stone wall).

### In MAME's debugger, and scripts

`b@100001=2` opens it and `b@100001=0` closes it. `tools/mame_uni40_patch.lua` repeats the pictures above from a saved state
(`ADDR=100001 VAL=02`, then `KEYS`, `SNAPS` and `READ`).

## Area select

A menu that starts a game in any area, or straight on the ending, the staff roll or the VS stage. It is
gated by bit 4 of the debug byte `$100001` ([debug_switches.md](debug_switches.md)), which nothing in the
game sets. Seen in MAME 0.264 (`neogeo` driver, Universe BIOS 4.0, MVS mode), C.

The game clears `$100001` when the title screen opens (`User_Title`, `$00111A`) and when the attract demo
starts, so the bit must be set **after the coin is inserted** and before Start.

1. Insert a coin: the title screen.
2. Hold Start and press A+B+C: the In Game Menu. Press Down twice to PATCH MEMORY, then A.
3. Write `0x10` to `0x100001` as for the object viewer: A once (WR = `0x10`), Right twice, A once
   (`0x100000`), Right five times, A once (`0x100001`), Right twice (PATCH). Press C twice to leave.
4. Press Start. After the opening scene (about 45 seconds, let it run) the AREA SELECT screen shows `1`.
5. Up or Right adds 1, Down or Left takes 1 (1 to 9, wrapping); A, B, C or D starts.

| Shown | `wArea` | Starts |
|---|---|---|
| 1-4 | 0-3 | that area (4, the dragon's area, seen; 1-3 read in the code) |
| 5 | 4 | the ending: the dragon's castle falls, the princess's speech |
| 6 | 5 | the staff roll alone (here over the cherry blossoms) |
| 7-8 | 6-7 | the attract demo stages (read in the code, not run) |
| 9 | 8 | the VS stage |

![Universe BIOS 4.0 area select: In Game Menu, Patch Memory $100001 = $10, AREA SELECT 1 and 4, area 4, ending (5), staff roll (6), VS stage (9)](guide/Area_select_Unibios40.png)

In the code: `$009348` (a task spawned at `$008C58` when the game starts) runs only when `wArea` is 0 and
bit 4 is set; it also copies the low two bits of `$100198` to `wEndingForms`. The digit comes from
`dat_048F92`; `$1001EE` masks `$09` (Up, Right) and `$06` (Down, Left) step `wArea`, `$F0` (A-D) leaves.
`GameStart_Run` then sends `wArea` 4 to `Ending_Init` and 5 to `StaffRoll_Init`.

MAME run (`tools/mame_sched.lua`, frames at 60 per second): 1900 Coin 1, 1960 Start+A+B+C, 1990 Down,
2020 Down, 2050 A, 2110 A, 2140 Right, 2170 Right, 2200 A, 2230-2350 Right x5, 2380 A, 2410 Right,
2440 Right, 2470 C, 2500 C, 2560 Start; the menu appears at frame 5327, then Up every 30 frames and A.

## Hex patches of the P ROM

`tools/patch_p1.py IN OUT viewer vs endings` (any of them) writes a patched copy of `040-p1.p1`; it checks
the original bytes first. By hand, with a hex editor: the MAME file `040-p1.p1` stores each 68000 word
with its two bytes swapped, so the bytes in the file are the reverse pair of the CPU word.

| Patch | CPU address | Instruction | CPU bytes | File offset | File bytes |
|---|---|---|---|---|---|
| viewer | `$032F6C` | `bne.b` → `bra.b` (title C test of bit 4) | `66 02` → `60 02` | `0x032F6C` | `02 66` → `02 60` |
| vs | `$03060C` | `move.w wAesMenuLine,d0` → `moveq #2,d0; nop` | `30 2D 61 D2` → `70 02 4E 71` | `0x03060C` | `2D 30 D2 61` → `02 70 71 4E` |
| vs | `$030668` | `bne.b` → `bra.b` (VS MODE line shown) | `66 06` → `60 06` | `0x030668` | `06 66` → `06 60` |
| vs | `$0306CE` | `bne.b` → `nop` (VS on every line, `bGameFlags` bit 3) | `66 06` → `4E 71` | `0x0306CE` | `06 66` → `71 4E` |
| endings | `$009D78` | `move.b P1 form,d0; add.b P2 form,d0` → `moveq #3,d0; nop; nop; nop` | `10 2D AC FA D0 2D AD FA` → `70 03 4E 71 4E 71 4E 71` | `0x009D78` | `2D 10 FA AC 2D D0 FA AD` → `03 70 71 4E 71 4E 71 4E` |

MAME prints `WRONG CHECKSUMS` (its own ROM database) and runs; the European MVS BIOS and the game ran
normally with each patched file.

![Patch viewer: title, viewer](guide/Patch_viewer.png)

## Development code never run

- **Program card copy** (`$033518`, debug switch bit 4, title screen D; read only). Text at `$04CBEC`:
  PROGRAM CARD COPY, PLEASE INSERT CARD 1 TO FRONT SLOT, CARD 1 COPY NOW, CARD 2 ... It unlocks the
  card (`REG_CRDUNLOCK1/2`) and copies the program from `$000000` (card 1) and then from `$080000`
  (card 2) to `$800000`, 512 KB each with a compare (`$033682`): a tool that writes the 1 MB program
  onto two large RAM cards.
- **Build date** `TUE DEC 01 09:17:49 1992` (`Game_BuildDate`), printed on the fix layer only by
  `$0334F0` (`$0334E6`, debug switch bit 7).
- **Unreferenced card code**: `$0060B6` calls the system ROM CARD with `BIOS_CRDF` = 4 after the card
  check `$00609A`; no branch, call or pointer reaches it (traced only by the speculative pass).
- **First object viewer** (`ObjectViewer_UnusedStart`, `$00894E`): a smaller one that runs inside the game and shows CH CODE,
  ACT CODE, ZOOM SIZE and POS (text at `$046C96`). No branch or pointer reaches it. Forced in MAME it still works, with
  Start of player 1 held: P1 A/B change the character code, C/D the sub-action; the player 2 stick moves the object, and P2 A
  sets the shadow flag, B flips it, C/D change its size.
- **Another sound program, with music** (M1 ROM, `$18000` to the end): most of a second version of the sound driver, bytes swapped
  two by two, with 11 tunes that can still be read to their end and are not those of this game. See [music.md](music.md#another-sound-program-in-the-rom).
- **138 pictures that no animation shows**, among them poses of the heroes and a wartime plane: [drawn here](graphics.md#pictures-that-no-script-shows).
- **Third hit of the how-to-play demo** (`HowToPlayEnemy_UnusedHit3`, `$0321AA`): an extra step with its own text (number 5);
  the demo never calls it.

![First object viewer, forced in area 1](screens/Unused_object_viewer.png)
