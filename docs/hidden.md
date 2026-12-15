# Hidden content: debug switches, object viewer, VS mode, ending variants

1. [Debug switches](#debug-switches)
2. [Object viewer](#object-viewer)
3. [VS mode (AES level select)](#vs-mode-aes-level-select)
4. [Hex patches of the P ROM](#hex-patches-of-the-p-rom)
5. [Area select](#area-select)
6. [Ending variants](#ending-variants)
7. [Development code never run](#development-code-never-run)

Checked in MAME 0.264. The Universe BIOS 4.0 (`uni-bios_4_0.rom`, CRC `a7aab458`, `-bios unibios40`
on MAME's `aes` and `neogeo` drivers) is not in this repository.

## Debug switches

Byte `$100001` is read bit by bit in many places, but no instruction of the game sets a bit of it: its
writers are `clr.w $100000` (`$0010B2`, `$00111A`, `$00113E`) and `bclr` of bits 1 and 5. In MAME it
stays 0 from frame 25 on through the attract loop and play (C). The bits look like development switches
(I); every use below was read in the code (C), and only bit 4 was tried, by forcing it.

| Bit | Read at | What the code does when the bit is set |
|---|---|---|
| 0 | `$0012FE`, `$001328`, `$001360` | pause (`$1001A4`) on Select even when `$100192` bit 1 forbids it; prints the text at `$001FC3`; while paused calls `$001E68` |
| 1 | `$00134E`, `$00159E`, `$034902` | branches to `$00129A` instead of the pause handling; another path in `$034902` |
| 2 | `$001F3E` | draws the values of `$10D78C`- on the fix layer (a RAM monitor) |
| 3 | `$005256` | the task routine `$005256` returns at once |
| 4 | `$009350`, `$032F66` | area select at the start of a game (below); title screen: C opens the object viewer `$0336B0`, D the program card copy `$033518` |
| 5 | `$007B74` | the attract demo with the input recording at `$046F1C` |
| 6 | `$0063B8` | copies the byte at (a4) to (a4)+1, +3 and +7 |
| 7 | `$0334E6`, `$030792` | writes a column of hex digits to the fix layer (`$04D816`), a value monitor (`$0307A0`) |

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
2. The cursor is on the low digit of WR. Press Left, then A once: WR = `0x10`.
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

The `viewer` hex patch below: P1 C on the title opens it, with no RAM change.

### Scripts

`BOT=viewer` in `tools/mame_viewer.lua` (`VIEW_GALLERY`, `VIEW_CODE`, `VIEW_ALL`) steps through 256
backgrounds and 160 x 24 animation codes; the tiles it shows are counted apart from the played runs in
the tile sheets because the entry is forced.

## VS mode (AES level select)

On an AES the game starts with a LEVEL SELECT (EASY / NORMAL / HARD / MVS). Two button codes, entered
with both players in, add a fifth line **VS MODE** (a P1 against P2 duel in its own stage) and then
**VS** on every line (a normal game where the players can hit each other, `GAME_FLAGS` bit 3). The
code is described in [aes.md](aes.md).

### Button entries (MAME `aes` driver, Universe BIOS 4.0)

```
mame aes -bios unibios40 -cart sengoku2
```

1. The Universe BIOS splash shows the region and mode (here EUROPE, CONSOLE). On the `neogeo` (MVS)
   driver, set the mode to CONSOLE-AES in its setup first.
2. At the title, press Start on P2, then on P1 (both players must be in): the LEVEL SELECT opens.
3. P1 holds Start, P2 holds Select and Up, P1 presses Down; then P2 presses Up: **VS MODE** appears.
4. P1 and P2 hold Start, P1 presses Up and Left together; then P1 and P2 hold Select, P2 presses Down
   and Right together: every line gets **VS**.
5. Move the cursor to VS MODE.
6. Press A: the duel.

![AES VS mode with the Universe BIOS 4.0, steps 1 to 6](guide/AES_VS_mode_Unibios40.png)

Script: `tools/mame_aes_uni.lua`. On an MVS (`neogeo` driver, or a real MVS with the Universe BIOS
set to CONSOLE-AES) the game takes the same AES paths; MAME's MVS driver has no Select buttons, which
is why the earlier runs injected them (`tools/mame_aes_menu.lua`; `NOFORCE=1` there leaves the AES
flag to the system ROM).

### Permanently

The `vs` hex patch below: the level select shows VS on every line and the VS MODE line without the
codes; Up twice from NORMAL puts the cursor on VS MODE, A starts the duel. These pictures come from the
MVS driver, where the level select was let through for the test.

![Patch vs: VS lines, cursor on VS MODE, duel](guide/Patch_vs.png)

## Hex patches of the P ROM

`tools/patch_p1.py IN OUT viewer vs` (either or both) writes a patched copy of `040-p1.p1`; it checks
the original bytes first. By hand, with a hex editor: the MAME file `040-p1.p1` stores each 68000 word
with its two bytes swapped, so the bytes in the file are the reverse pair of the CPU word.

| Patch | CPU address | Instruction | CPU bytes | File offset | File bytes |
|---|---|---|---|---|---|
| viewer | `$032F6C` | `bne.b` → `bra.b` (title C test of bit 4) | `66 02` → `60 02` | `0x032F6C` | `02 66` → `02 60` |
| vs | `$03060C` | `move.w AES_MENU_LINE,d0` → `moveq #2,d0; nop` | `30 2D 61 D2` → `70 02 4E 71` | `0x03060C` | `2D 30 D2 61` → `02 70 71 4E` |
| vs | `$030668` | `bne.b` → `bra.b` (VS MODE line shown) | `66 06` → `60 06` | `0x030668` | `06 66` → `06 60` |
| vs | `$0306CE` | `bne.b` → `nop` (VS on every line, `GAME_FLAGS` bit 3) | `66 06` → `4E 71` | `0x0306CE` | `06 66` → `71 4E` |

MAME prints `WRONG CHECKSUMS` (its own ROM database) and runs; the European MVS BIOS and the game ran
normally with each patched file.

![Patch viewer: title, viewer](guide/Patch_viewer.png)

## Area select

Read in the code (C), not run. With debug switch bit 4 set and `AREA` 0, the routine at `$009348`
(reached from `GameStart_Run`) lets the merged inputs `$1001EE` step `AREA` up (mask `$09`) or down
(mask `$06`) through 0-8, wrapping, and shows the stage picked from `dat_048F92`. `GameStart_Run` then
sends `AREA` 4 to `Ending_Init`, 5 straight to `StaffRoll_Init` (the staff roll without the ending
scene), 6 and 7 are the attract demo stages, 8 the VS stage.

## Ending variants

The ending depends on the region and on the players' forms at the last fight, not on credits.

### Text by region (C, forced region in MAME)

The ending task at `$033D04` picks its text from the table `dat_04D0C0` indexed by `$10019E` (the
region byte): 0 Japan (`dat_04D0D0`, Japanese text drawn as tiles), 1 USA and 2 Europe (the same
English text, `dat_04D0E4` / `dat_04D0F8`), 3 a Spanish text (`dat_04D10C`: "GRACIAS, GUERREROS!").
Seen by replaying the search bot's ending from its state with `POKES=10019E=0/1/3` (forced).
Pictures: [ending texts by region](screens/Ending_regions.png).

### Blossom staff roll and row of monks (set by the players' forms)

The owner remembered a row of monks bowing ("thank you") just before the last GAME OVER. It is a
branch in `StaffRoll_End` (C, code read and forced run):

- `Ending_SetForms` (`$009D66`) runs when the last fight is won. It stores
  `(P1 form + P2 form) & 3` (block field +$8E: 0 hero, 1 Mike Walsh, 2 Crow Tengu God, 3 Kirimaru;
  a player who is not playing counts 0) in `ENDING_FORMS` (`$10E1D0`, word; the low byte is `$10E1D1`).
- Bit 0 set: `StaffRoll_Start` calls `StaffRoll_StartBlossoms` (`$00A136`), the staff roll over a dark
  sky with falling cherry blossoms (background pictures `$76` / `$77`) instead of the scrolling green
  field (pictures `$95` / `$92`). Same text, same length (3,333 frames from `StaffRoll_Start` to END in
  both forced runs).
- Bit 1 set: `StaffRoll_End` (`$00A294`) calls `EndMonks_Spawn` (`$00A2BC`), two objects
  (`EndMonks_Obj54` / `EndMonks_Obj53`, sub-actions `$54` / `$53`, X `$38`, Y `$E0`) that draw the row
  of monks under END. `End_Fade` ends on any button press, so a player who presses a button right
  after END sees them for about one second only.

So a sum of forms of 1 or 3 gives the blossoms, 2 or 3 the monks, 3 both. For one player: finish as
Crow Tengu God (monks) or Kirimaru (both); for two players, for example Mike Walsh + Mike Walsh, Mike
Walsh + Crow Tengu God, or hero + Kirimaru. Not a score. The forced run (`$10E1D1` held at 2 from a
saved state in the staff roll, no input) shows the monks. How the forms are read is C; that the
owner's "monks" are these objects is I (picture match).

![Monks under END](screens/Ending_monks.png)

![Staff roll, bit 0 clear (top row) and set (bottom row)](screens/StaffRoll_variants.png)

### Ending without losing a credit: not found

The owner remembered an alternative ending for a game finished without losing a credit. Both cheat
runs finished the game without losing a life (two players, then one player, MVS, health held at 6 by
`POKES=102CF3=6,102DF3=6`, no continue). Read in the code (C): `GameStart_Run` chooses the ending
only from `AREA` (4: `Ending_Init`, 5: `StaffRoll_Init`); the ending (`$033AB6`-`$034800`) and the
staff roll (`$009E96`-`$00A320`) read `REGION` (the text), `PAL_TIMING` (shorter waits on a 50 Hz
system), `PLAYERS_JOINED` bits 0 and 1 (which heroes appear) and `ENDING_FORMS`; nothing counts lives,
continues or credits. The 29 tiles first seen in the 2P run (`$3893`-`$38AF`, palette `$67`) come from
a fight earlier in the run, not from the ending (a tile watch from the start of area 4 did not see
them).

## Development code never run

- **Program card copy** (`$033518`, debug switch bit 4, title screen D; read only). Text at `$04CBEC`:
  PROGRAM CARD COPY, PLEASE INSERT CARD 1 TO FRONT SLOT, CARD 1 COPY NOW, CARD 2 ... It unlocks the
  card (`REG_CRDUNLOCK1/2`) and copies the program from `$000000` (card 1) and then from `$080000`
  (card 2) to `$800000`, 512 KB each with a compare (`$033682`): a tool that writes the 1 MB program
  onto two large RAM cards.
- **Build date** `TUE DEC 01 09:17:49 1992` (`dat_04D816`), printed on the fix layer only by
  `$0334F0`, next to the hex monitor (`$0334E6`, debug switch bit 7).
- **Unreferenced card code**: `$0060B6` calls the system ROM CARD with `BIOS_CRDF` = 4 after the card
  check `$00609A`; no branch, call or pointer reaches it (traced only by the speculative pass).
