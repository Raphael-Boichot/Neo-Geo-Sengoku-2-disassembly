# Codes that a player can enter

Tags: C = code read and seen in MAME, I = inferred. Menus that need no code are in [menus.md](menus.md), what no player can
reach in [undocumented.md](undocumented.md).

| Code | Where and when | Effect | Table and reader | Tag |
|---|---|---|---|---|
| P1 Start, P2 Select + Up, P1 Down, then P2 Up | AES level select, both players in | a fifth line, VS MODE: a duel of the two players | `VsCommand_Step3` (`$030738`), task `$0306EE` | C |
| then both Start, P1 Up + Left; both Select, P2 Down + Right | the same screen, after the first code | VS on the four other lines: the normal game where the players can hit each other | `VsCommand_Done` (`$03078A`) | C (the hits: I) |

Where we looked: every routine that reads the variables of the pads (`bHeldP1`, `bPressedP1`, `bStatusHeld` and the others). Only
`VsCommand_Start` to `VsCommand_Step4` wait for one press after another; the others test single buttons.

## VS mode (AES level select)

On an AES the game starts with a LEVEL SELECT (`$030466`, frame routine `$030604`, C). Two button
codes, entered with both players in, add a fifth line **VS MODE** (a P1 against P2 duel in its own
stage) and then **VS** on every line (a normal game where the players can hit each other).

### In the code

Lines EASY / NORMAL / HARD / MVS; the chosen line sets `$1001A3` from the table at `$04A33C`.
The menu text comes from the table at `$04A3B0`, indexed by `$10E1D2`.

A task spawned at `$0305C8` (`$0306EE`) watches for a sequence while both players are in
(`BIOS_PLAYER_MOD1` and `$10FDB7` both non-zero):

1. P1 holds Start and P2 holds Select (status nibble 9), P2 holds Up, P1 presses Down.
2. P2 presses Up. `$10E1D2` = 1: a fifth line **VS MODE** appears.
3. P1 and P2 hold Start (nibble 5); P1 presses Up and Left in the same frame.
4. P1 and P2 hold Select (nibble A); P2 presses Down and Right in the same frame. `$10E1D2` = 2: the
   lines read **EASY VS / NORMAL VS / HARD VS / MVS VS / VS MODE**.

Choices:
- VS MODE (line 4): area counter `$1001F6` = 8, then the game start routine `$008B58` (the same one the
  MVS start takes after its instruction screen): a P1 against P2 duel in its own stage (seen in MAME).
- Lines 0-3 with `$10E1D2` = 2: the normal game (`$031186`) with bit 3 of `$100000` set (`$0306D0`).
  The same bit is set by the VS MODE setup (`$0083B0`); with it each player object calls `$005792`
  (`$0063FE`), and the start positions change (`$00EAE4`, `$00EB4C`). Reading: players can hit each
  other (I).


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

### Scripts

Button entries on the `aes` driver: `tools/mame_aes_uni.lua`. MAME's MVS driver has no Select buttons. `tools/mame_aes_menu.lua` clears bits 9 and 11 of the word read at
`$380000` (REG_STATUS_B, active low) while a Select is "held", which is what an AES pad does, and writes 0
to `$10FD82` every frame from frame 400 (writing it earlier stops the system ROM with WORK RAM ERROR).
`STEPS=2 MENU=4` gives VS MODE, `STEPS=4 MENU=1` NORMAL VS; with `BOT=aesmenu AESBOT=1` the varied bot
plays after the choice (`tools/mame_play.sh`, `tools/mame_coverage.sh`).
These runs used an MVS system ROM with one flag forced. Confirmed on MAME's `aes` driver (real Select buttons, no flag forced) with the Universe BIOS 1.3 and 4.0 (`tools/mame_aes_uni.lua`).


### Permanently

The `vs` [hex patch](undocumented.md#hex-patches-of-the-p-rom): the level select shows VS on every line and the VS MODE line without the
codes; Up twice from NORMAL puts the cursor on VS MODE, A starts the duel. These pictures come from the
MVS driver, where the level select was let through for the test.

![Patch vs: VS lines, cursor on VS MODE, duel](guide/Patch_vs.png)
