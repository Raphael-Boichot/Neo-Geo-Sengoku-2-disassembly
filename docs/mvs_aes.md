# MVS and AES paths

1. [AES flag](#aes-flag)
2. [Inputs](#inputs)
3. [Memory card (AES)](#memory-card-aes)

How the one P ROM behaves on the MVS (arcade) and on the AES (home console), and how the game keeps the inputs. Read from the disassembly (`src/p1.s`) and checked in MAME 0.264. Tags: C = code read and seen in MAME, I = inferred. The undocumented content is in [undocumented.md](undocumented.md).

The same P ROM runs on the MVS and the AES; a flag copied from the system ROM selects the AES paths.

## AES flag

| Address | What | Tag |
|---|---|---|
| `$10019F` | copy of `BIOS_MVS_FLAG` ($10FD82) made at `$0010CE` and `$0011C2`; 0 = AES | C |
| `$001466` | game start: `$100090` (the frame routine) = `$031186` on MVS, `$030466` on AES (level select) | C |
| `$0014AC` | MVS: per-player credits `$1001A0/1` = 100 or 0 from `$10FD91`; AES keeps 3 continues | C |
| `$0070D0`, `$0071B6` | continue screen: the AES branch counts the per-player continues | C |
| `$0012F4` | AES only: a Select press (status bits 1 or 3) toggles `$1001A4` (pause) | I |

## Inputs

Inputs as the game keeps them (`$0016CC`-`$0017FA`, C):

| P1 | P2 | Start/Select | Meaning |
|---|---|---|---|
| `$1001D4` | `$1001DF` | `$1001EA` | held (bits: 0 Up, 1 Down, 2 Left, 3 Right, 4-7 A-D; status: 0 P1 Start, 1 P1 Select, 2 P2 Start, 3 P2 Select) |
| `$1001D5` | `$1001E0` | `$1001EB` | new press, taken from the end of a 4-entry queue |
| `$1001D6` | `$1001E1` | `$1001EC` | released |
| `$1001D7` | `$1001E2` |  | OR of the 4 queued presses; queue at `$1001D8`-`DB` / `$1001E3`-`E6` |
| `$1001ED`-`EF` |  |  | P1 and P2 merged (held, pressed, released) for the players in the game |

## Memory card (AES)

C, MAME with the AES flag forced.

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
