# Debug switches and hidden programs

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

## Object viewer (`$0336B0`, forced)

`POKES=100001=10` (tools/mame_inputs.lua) then C on the title screen. The screen shows CH CODE,
ACT CODE, ACT SUB, CENTER X/Y, RANGE X/Y over a background. P2 A/B step the background number (drawn by
`$0045B4`), P1 A steps ACT CODE (object offset `$72`), P1 B steps ACT SUB (offset `$74`), P1 Select
reverses the step, the P2 stick scrolls, P1 D toggles the range box. `tools/mame_viewer.lua` (`BOT=viewer`)
steps through 256 backgrounds and 160 x 24 animation codes; the tiles it shows are counted apart from the
played runs in the tile sheets because the entry is forced.

## Program card copy (`$033518`, read only)

Text at `$04CBEC`: PROGRAM CARD COPY, PLEASE INSERT CARD 1 TO FRONT SLOT, CARD 1 COPY NOW, CARD 2 ...
It unlocks the card (`REG_CRDUNLOCK1/2`) and copies the program from `$000000` (card 1) and then from
`$080000` (card 2) to `$800000`, 512 KB each with a compare (`$033682`): a development tool that writes
the 1 MB program onto two large RAM cards. Not run.

## Unreferenced card code

`$0060B6` calls the system ROM CARD with `BIOS_CRDF` = 4 after the card check `$00609A`; no
branch, call or pointer reaches it (traced only by the speculative pass).

## Ending text by region (C, forced region in MAME)

The ending task at `$033D04` picks its text from the table `dat_04D0C0` indexed by `$10019E` (the
region byte): 0 Japan (`dat_04D0D0`, Japanese text drawn as tiles), 1 USA and 2 Europe (the same
English text, `dat_04D0E4` / `dat_04D0F8`), 3 a Spanish text (`dat_04D10C`: "GRACIAS, GUERREROS!").
Seen by replaying the search bot's ending from its state with `POKES=10019E=0/1/3` (forced). After
the texts sits a build date, `TUE DEC 01 09:17:49 1992` (`dat_04D816`), printed on the fix layer
only by `$0334F0`, next to the hex monitor (`$0334E6`, debug switch bit 7): never shown in normal play.
No branch on a continue count was found in the ending task itself (?): the owner's "no credit lost"
ending is still being looked for with no-continue bot runs.

## Area select (`$009348`, read only)

With bit 4 set and `AREA` 0, the routine at `$009348` (reached from `GameStart_Run`) lets the
merged inputs `$1001EE` step `AREA` up (mask `$09`) or down (mask `$06`) through 0-8, wrapping, and
shows the stage picked from `dat_048F92` (C, read in the code; not run). `GameStart_Run` then sends
`AREA` 4 to `Ending_Init`, 5 straight to `StaffRoll_Init` (the staff roll without the ending scene),
6 and 7 are the attract demo stages, 8 the VS stage (C).

## Ending without losing a credit: not found

The owner remembered an alternative ending for a game finished without losing a credit. Both cheat
runs finished the game without losing a life (two players, then one player, MVS, health held at 6 by
`POKES=102CF3=6,102DF3=6`, no continue). Read in the code (C):

- `GameStart_Run` chooses the ending only from `AREA` (4: `Ending_Init`, 5: `StaffRoll_Init`).
- The ending (`$033AB6`-`$034800`) and the staff roll (`$009E96`-`$00A320`) read `REGION` (the text,
  `Ending_Text`), `PAL_TIMING` (shorter waits on a 50 Hz system), `PLAYERS_JOINED` bits 0 and 1 (which
  heroes appear) and `ENDING_FORMS` (next section); nothing that counts lives, continues or credits.

So the ending differs by region and by which players took part, not by credits (C for this build).
The 2P run drew 29 tiles never seen before (`$3893`-`$38AF`, palette `$67`, 12 frames), and a tile
watch (`TILEWATCH=3893-38AF`) from the start of area 4 to the next game did not see them: they come
from a fight earlier in the run, not from the ending.

## Row of monks under END: set by the players' forms

The owner remembered a row of monks bowing ("thank you") just before the last GAME OVER. It is a
branch in `StaffRoll_End` (C, code read and forced run):

- `Ending_SetForms` (`$009D66`) runs when the last fight is won. It stores
  `(P1 form + P2 form) & 3` (block field +$8E: 0 hero, 1 Mike Walsh, 2 Crow Tengu God, 3 Kirimaru;
  a player who is not playing counts 0) in `ENDING_FORMS` (`$10E1D0`, word; the low byte is `$10E1D1`).
- `StaffRoll_End` (`$00A294`) tests bit 1: if set, `EndMonks_Spawn` (`$00A2BC`) adds two objects
  (`EndMonks_Obj54` / `EndMonks_Obj53`, sub-actions `$54` / `$53`, X `$38`, Y `$E0`) that draw the
  row of monks under END.
- `StaffRoll_Start` tests bit 0: if set, `StaffRoll_StartBlossoms` (`$00A136`) draws the staff roll
  over a dark sky with falling cherry blossoms (background pictures `$76` / `$77`) instead of the
  scrolling green field (pictures `$95` / `$92`). Same text, same length (3,333 frames from
  `StaffRoll_Start` to END in both forced runs). Picture: top row bit 0 clear, bottom row bit 0 set,
  `docs/screens/StaffRoll_variants.png`.

So both bits give an ending variant: an odd sum of forms (1 or 3) gives the blossom staff roll, a sum
of 2 or 3 gives the monks. A sum of 3 (for one player: finish as Kirimaru) gives both.
- `End_Fade` ends on any button press, so a player (or a bot) who presses a button right after END
  sees the monks for about one second only.

So the monks appear when the forms add up to 2 or 3 (modulo 4) at the end: for one player, finish
in the Crow Tengu God or Kirimaru form; for two players, for example Mike Walsh + Mike Walsh, Mike
Walsh + Crow Tengu God, or hero + Kirimaru. Not a score. The forced run (`$10E1D1` held at 2 from a
saved state in the staff roll, no input) shows them: `docs/screens/Ending_monks.png`. The way the
forms are read is C; that the owner's "monks" are these objects is I (picture match).

![Monks under END](screens/Ending_monks.png)

![Staff roll, bit 0 clear (top) and set (bottom)](screens/StaffRoll_variants.png)

## Guide: AES level select and VS mode with the Universe BIOS (MAME)

Checked on 2026-12-14 with MAME 0.264, driver `aes` (a real AES: its pads have Select buttons, no
flag forced) and the Universe BIOS 1.3 (`uni-bios_1_3.rom`, CRC `b24b44a0`, which MAME's `aes` and
`neogeo` drivers list as `-bios unibios13`). The BIOS file is not in this repository. Script:
`tools/mame_aes_uni.lua` (same steps, with the snapshots below).

```
mame aes -bios unibios13 -cart sengoku2
```

1. At power-on the BIOS reports a backup RAM error: an AES has no backup RAM. Press A (resume).
   ![](guide/AES_1_Selftest_backup_RAM.png)
2. The Universe BIOS screen shows the region and mode (here EUROPE, CONSOLE). On the `neogeo` (MVS)
   driver, its first-run setup asks for both: A/B/C = Japan/USA/Europe, then B = CONSOLE-AES.
   ![](guide/AES_2_Universe_BIOS_Europe_console.png)
3. At the title, press Start on both pads (P2 then P1): the AES game opens the LEVEL SELECT.
   ![](guide/AES_3_Level_select.png)
4. Both players must be in. Enter the steps of the level select table above:
   - P1 holds Start, P2 holds Select and Up, P1 presses Down;
   - P2 presses Up: a fifth line **VS MODE** appears.
   ![](guide/AES_4_VS_MODE_line.png)
   - P1 and P2 hold Start, P1 presses Up and Left together;
   - P1 and P2 hold Select, P2 presses Down and Right together: every line gets **VS**
     (normal game where the players can hit each other, `GAME_FLAGS` bit 3).
   ![](guide/AES_5_VS_lines.png)
5. Move the cursor to VS MODE and press A: a P1 against P2 duel in its own stage.
   ![](guide/AES_6_Cursor_on_VS_MODE.png) ![](guide/AES_7_VS_duel.png)

On an MVS (`neogeo` driver, or a real MVS with the Universe BIOS set to CONSOLE-AES) the game takes
the same AES paths; MAME's MVS driver has no Select buttons, which is why the earlier runs injected
them (`tools/mame_aes_menu.lua`; `NOFORCE=1` there leaves the AES flag to the system ROM).

## Guide: the hidden object viewer (MAME)

The Universe BIOS 1.3 has no RAM editor in game (4.0 has one: see the next section) (its MemView is only offered on the self-test error
screen), so the viewer is reached with MAME:

1. Start the game normally and let it boot past the SNK logo (setting the bit at power-on stops the
   boot).
2. Set bit 4 of `$100001`: in the debugger `b@100001 = b@100001 | 10`, or a cheat whose `run` action
   is `maincpu.pb@100001=maincpu.pb@100001|10`.
   ![](guide/Viewer_0_title.png)
3. On the title screen press P1 C. The viewer shows CH CODE / ACT CODE / ACT SUB / CENTER / RANGE.
   ![](guide/Viewer_1_opened.png)
4. P1 A: next character code (`+$72`); P1 B: next sub-action (`+$74`); P1 Select with A or B steps
   back; P2 A/B: next or previous background picture (`BgLayer_LoadPicture`); P2 stick: scrolls the
   view (a sprite cut by the screen edge comes into view).
   ![](guide/Viewer_2_code_02.png) ![](guide/Viewer_3_code_16.png)

Scripts: `BOT=viewer` in `tools/mame_viewer.lua` (`VIEW_GALLERY`, `VIEW_CODE`, `VIEW_ALL`).

## Making the modes permanent: three routes

Checked on 2026-12-14 in MAME 0.264. The VS mode is an AES level-select feature, and the viewer needs
bit 4 of `DEBUG_SWITCHES` (`$100001`), which no code of the game sets.

| | Button entries | Universe BIOS 4.0 | Hex patch of the P ROM |
|---|---|---|---|
| Level select | press Start on both pads at the title on an AES, or any system set to CONSOLE-AES | set the BIOS mode to CONSOLE-AES | `levelselect`: shown on MVS too |
| VS lines and VS MODE | the 4 steps of the AES guide above | (not needed: use the button entries) | `vs`: shown without any entry |
| Object viewer | none (needs bit 4 of `$100001`) | Patch Memory `$100001` = `$10`, then C at the title | `viewer`: C at the title, no RAM change |

### Universe BIOS 4.0 (Patch Memory)

`uni-bios_4_0.rom` (CRC `a7aab458`, `-bios unibios40` on MAME's `aes` and `neogeo` drivers; the
file is not in this repository). Let the game reach its intro or title first.

1. Hold Start and press A+B+C: the In Game Menu. Press Down twice to PATCH MEMORY, then A.
   ![](guide/Unibios40_1_In_game_menu.png)
2. The cursor is on the low digit of WR. Press Left, then A once: WR = `0x10`.
3. Press Right twice to reach MEMORY, then A once: `0x100000`. Press Right five times to its last
   digit, then A once: `0x100001`.
4. Press Right twice (past the `-` separator): PATCH is highlighted and writes the value; it now shows
   `0x10`. Press C twice to leave.
   ![](guide/Unibios40_2_Patch_100001_10.png)
5. On the title screen press P1 C: the object viewer opens (the guide above lists its buttons).
   ![](guide/Unibios40_3_Viewer.png)

The bit stays set until the next reset. Frames of the MAME check (`aes` driver, 60 per second):
300 A (dismiss), 1500 Start+A+B+C, 1560 Down, 1600 Down, 1640 A, 1700 Left, 1730 A, 1760 Right,
1790 Right, 1820 A, 1850-1970 Right x5, 2000 A, 2030 Right, 2070 Right, 2120 C, 2180 C, then C.

### Hex patch (permanent)

`tools/patch_p1.py IN OUT viewer levelselect vs` (any subset) writes a patched copy of `040-p1.p1`;
it checks the original bytes first. By hand, with a hex editor: the MAME file `040-p1.p1` stores each
68000 word with its two bytes swapped, so the bytes in the file are the reverse pair of the CPU word.

| Patch | CPU address | Instruction | CPU bytes | File offset | File bytes |
|---|---|---|---|---|---|
| viewer | `$032F6C` | `bne.b` → `bra.b` (title C test of bit 4) | `66 02` → `60 02` | `0x032F6C` | `02 66` → `02 60` |
| levelselect | `$00146A` | `bne.b` → `nop` (AES test before the title) | `66 08` → `4E 71` | `0x00146A` | `08 66` → `71 4E` |
| vs | `$03060C` | `move.w AES_MENU_LINE,d0` → `moveq #2,d0; nop` | `30 2D 61 D2` → `70 02 4E 71` | `0x03060C` | `2D 30 D2 61` → `02 70 71 4E` |
| vs | `$030668` | `bne.b` → `bra.b` (VS MODE line shown) | `66 06` → `60 06` | `0x030668` | `06 66` → `06 60` |
| vs | `$0306CE` | `bne.b` → `nop` (VS on every line, `GAME_FLAGS` bit 3) | `66 06` → `4E 71` | `0x0306CE` | `06 66` → `71 4E` |

MAME prints `WRONG CHECKSUMS` (its own ROM database) and runs; the European BIOS and the game ran
normally with each patched file. Each patch alone, on the European MVS BIOS (MAME 0.264):

- `levelselect`: coin and Start show the AES level select on an MVS (no VS without the codes).
  ![](guide/Patch_levelselect_1_MVS_level_select.png)
- `levelselect vs` (the VS lines live in the level select, so an MVS needs both): VS on every line
  and the VS MODE line; Up twice from NORMAL puts the cursor on VS MODE, A starts the P1 against P2
  duel.
  ![](guide/Patch_vs_1_VS_lines.png) ![](guide/Patch_vs_2_Cursor_on_VS_MODE.png)
  ![](guide/Patch_vs_3_VS_duel.png)
- `viewer`: P1 C on the title screen opens the object viewer, with no RAM change.
  ![](guide/Patch_viewer_1_Title.png) ![](guide/Patch_viewer_2_Viewer.png)
