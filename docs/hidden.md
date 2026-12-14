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
| 4 | `$009350`, `$032F66` | title screen: C opens the object viewer `$0336B0`, D the program card copy `$033518` |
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
