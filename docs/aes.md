# Sengoku 2 on the AES: level select and its hidden entries

Read from the disassembly (`src/p1.s`), then played in MAME 0.264 on the MVS driver with the AES flag
forced (tools/mame_aes_menu.lua). Tags: C = code read and seen in MAME, I = inferred.

## How the game knows it is on an AES

| Address | What | Tag |
|---|---|---|
| `$10019F` | copy of `BIOS_MVS_FLAG` ($10FD82) made at `$0010CE` and `$0011C2`; 0 = AES | C |
| `$001466` | game start: `$100090` (the frame routine) = `$031186` on MVS, `$030466` on AES (level select) | C |
| `$0014AC` | MVS: per-player credits `$1001A0/1` = 100 or 0 from `$10FD91`; AES keeps 3 continues | C |
| `$0070D0`, `$0071B6` | continue screen: the AES branch counts the per-player continues | C |
| `$0012F4` | AES only: a Select press (status bits 1 or 3) toggles `$1001A4` (pause) | I |

## Inputs as the game keeps them (`$0016CC`-`$0017FA`, C)

| P1 | P2 | Start/Select | Meaning |
|---|---|---|---|
| `$1001D4` | `$1001DF` | `$1001EA` | held (bits: 0 Up, 1 Down, 2 Left, 3 Right, 4-7 A-D; status: 0 P1 Start, 1 P1 Select, 2 P2 Start, 3 P2 Select) |
| `$1001D5` | `$1001E0` | `$1001EB` | new press, taken from the end of a 4-entry queue |
| `$1001D6` | `$1001E1` | `$1001EC` | released |
| `$1001D7` | `$1001E2` |  | OR of the 4 queued presses; queue at `$1001D8`-`DB` / `$1001E3`-`E6` |
| `$1001ED`-`EF` |  |  | P1 and P2 merged (held, pressed, released) for the players in the game |

## Level select (`$030466`, frame routine `$030604`, C)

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

![Level select: plain, VS MODE line, VS lines, cursor on VS MODE, the duel (Universe BIOS 4.0, MAME aes driver)](guide/AES_VS_mode_Unibios40.png)

## Running it in MAME

MAME's MVS driver has no Select buttons. `tools/mame_aes_menu.lua` clears bits 9 and 11 of the word read at
`$380000` (REG_STATUS_B, active low) while a Select is "held", which is what an AES pad does, and writes 0
to `$10FD82` every frame from frame 400 (writing it earlier stops the system ROM with WORK RAM ERROR).
`STEPS=2 MENU=4` gives VS MODE, `STEPS=4 MENU=1` NORMAL VS; with `BOT=aesmenu AESBOT=1` the varied bot
plays after the choice (`tools/mame_play.sh`, `tools/mame_coverage.sh`).
These runs used an MVS system ROM with one flag forced. Confirmed on 2026-12-14 on MAME's `aes` driver (real Select buttons, no flag forced) with the Universe BIOS 1.3: the four steps give `$10E1D2` = 2 and VS MODE starts the duel (`tools/mame_aes_uni.lua`, guide and pictures in docs/hidden.md).

## Memory card (C, MAME with the AES flag forced)

- Game over: `$008832` waits until neither player is playing or on the continue screen, then the frame
  routine `$008748` checks the card (`$00609A`: REG_STATUS_B bits 4-5 clear, `$10DD76` = 1) and the
  area counter `$1001F6` (1-3: from the second area on). Then the SAVE screen `$0314BA` (YES / NO,
  cursor on NO, 9-second count; YES when the count ends with the cursor moved) and `$0060FC` writes
  through the system ROM call CARD (function 3, `BIOS_CRDF`).
- With a blank card the system ROM first shows MEMORY CARD NOT FORMATTED (A = YES); the card then holds
  "SENGOKU2 SAVE DATA" (NGH $0040). After the save the system ROM shows YOUR CARD IS STILL INSERTED.
- New game with that card: the LOAD screen (`$03124E`, `$0061C8` reads the directory) after the level
  select; YES resumes in the saved area (seen: the 1938 time warp, then the city of area 2, `$1001F6` = 1).
- Losing in the first area (`$1001F6` = 0) gives no SAVE screen (seen).
- Runs: a forced-AES bot run with the lives cheat until frame 35,000 (`POKES=1001AF=3 POKES_UNTIL=35000`)
  reaches the city; `tools/mame_state_run.lua` then answers the prompts from a state
  (`TAPS="200:P1 Left,800:P1 A"`).
