# Debug switches

Read from the disassembly (`src/p1.s`) and checked in MAME 0.264. Tags: C = code read and seen in MAME, I = inferred. What bit 4 opens (the object viewer, the area select) is in [undocumented.md](undocumented.md).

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
