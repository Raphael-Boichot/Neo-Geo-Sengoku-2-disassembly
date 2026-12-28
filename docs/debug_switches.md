# Debug switches

Read from the disassembly (`src/`) and checked in MAME 0.264. Tags: C = code read and seen in MAME, I = inferred. What bits 1 and 4 open (the palette editor, the object viewer, the area select) is in [undocumented.md](undocumented.md); menus that a player can reach are in [menus.md](menus.md), button codes in [codes.md](codes.md).

Byte `$100001` is read bit by bit in many places, but no instruction of the game sets a bit of it: its
writers are `clr.w $100000` (`$0010B2`, `$00111A`, `$00113E`) and `bclr` of bits 1 and 5. In MAME it
stays 0 from frame 25 on through the attract loop and play (C). The bits look like development switches
(I); every use below was read in the code (C), and only bits 1 and 4 were tried, by forcing them.

| Bit | Read at | What the code does when the bit is set |
|---|---|---|
| 0 | `$0012FE`, `$001328`, `$001360` | pause (`$1001A4`) on Select even when `$100192` bit 1 forbids it; prints the text at `$001FC3`; while paused runs a sound test (`SoundTest_Run`, `$001E68`): it shows CODE and a kind (NORMAL CODE, PCM A - 1, PCM A - 2, FADE OUT, MUSIC STOP), and the stick of player 1 changes the code (I: read, not run) |
| 1 | `$00134E`, `$00159E`, `$034902` | a [live palette editor](undocumented.md#palette-editor) (`Debug_PaletteEditor`, `$034902`) opens over the game, which stays paused until the bit is cleared (seen in MAME) |
| 2 | `$001F3E` | draws the values of `$10D78C`- on the fix layer (a RAM monitor) |
| 3 | `$005256` | the task routine `$005256` returns at once |
| 4 | `$009350`, `$032F66` | [area select](undocumented.md#area-select) at the start of a game; title screen: C opens the object viewer `$0336B0`, D the program card copy `$033518` |
| 5 | `$007B74` | the attract demo with the input recording at `$046F1C` |
| 6 | `$0063B8` | copies the byte at (a4) to (a4)+1, +3 and +7 |
| 7 | `$0334E6`, `$030792` | prints the build date (`$04D816`) on the fix layer; `$030792` is an older palette editor (PALETTE CODE / PALETTE DATA) that nothing calls any more |
