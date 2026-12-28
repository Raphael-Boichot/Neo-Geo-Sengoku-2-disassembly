# Endings

Reached by playing normally, so nothing here is hidden. The ending depends on the region and on the players' forms at the last fight.

## Text by region (C, forced region in MAME)

The ending task at `$033D04` picks its text from the table `dat_04D0C0` indexed by `$10019E` (the
region byte): 0 Japan (`dat_04D0D0`, Japanese text drawn as tiles), 1 USA and 2 Europe (the same
English text, `dat_04D0E4` / `dat_04D0F8`), 3 a Spanish text (`dat_04D10C`: "GRACIAS, GUERREROS!").
Seen by replaying the search bot's ending from its state with `POKES=10019E=0/1/3` (forced).
Pictures: [ending texts by region](screens/Ending_regions.png).

## Blossom staff roll and row of monks (set by the players' forms)

The owner remembered a row of monks bowing ("thank you") just before the last GAME OVER. It is a
branch in `StaffRoll_End` (C, code read and forced run):

- `Ending_SetForms` (`$009D66`) runs when the last fight is won. It stores
  `(P1 form + P2 form) & 3` (block field +$8E: 0 hero, 1 Mike Walsh, 2 Crow Tengu God, 3 Kirimaru;
  a player who is not playing counts 0) in `wEndingForms` (`$10E1D0`, word; the low byte is `$10E1D1`).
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

![Staff roll and END: `$10E1D1` = 0 (top row) and 3 (bottom row)](screens/StaffRoll_variants.png)

## Forcing both variants

Checked on 2026-12-15 in MAME. `wEndingForms` has only two writers: `Ending_SetForms` at the last
clear, and the area select (debug switch bit 4). After the last fight, nothing writes it again, so one
write during the ending scene is enough.

- **Universe BIOS 4.0:** once the last boss is beaten, during the ending scene (the princess's
  speech), open the In Game Menu (hold Start, press A+B+C), PATCH MEMORY, and write `0x03` (both
  variants; `0x01` blossoms only, `0x02` monks only) to `0x10E1D1`. Keys on the Patch Memory screen:
  WR high digit stays 0, Right, A three times (WR `0x03`); Right (MEMORY, first digit); then for the
  digits 1, 0, E, 1, D, 1 press A that many times, with Right between digits (`0x10E1D1`); Right twice
  (PATCH writes, it shows `0x03`); C twice to leave. Then let the ending run without pressing a button:
  the staff roll comes over the cherry blossoms and the monks bow under END. MAME script:
  `tools/mame_uni40_patch.lua` (from a saved state in the ending scene; `VAL`, `ADDR`).
- **Hex patch:** `endings` ([Hex patches](undocumented.md#hex-patches-of-the-p-rom)) makes `Ending_SetForms` store 3 whatever the forms; checked by replaying the last fight with the patched ROM (staff roll pictures `$76`/`$77`, `EndMonks_Spawn` run).

![Universe BIOS 4.0: In Game Menu, Patch Memory, $10E1D1 = $03; then the princess, the blossom staff roll, the monks under END](guide/Ending_forced_Unibios40.png)
