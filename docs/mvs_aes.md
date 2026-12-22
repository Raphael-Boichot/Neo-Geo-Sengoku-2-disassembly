# MVS and AES paths

1. [AES flag](#aes-flag)
2. [Inputs](#inputs)
3. [Memory card (AES)](memory_card.md) (own page)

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

The memory card (save and load at the end of an AES game) has its own page: [memory_card.md](memory_card.md).
