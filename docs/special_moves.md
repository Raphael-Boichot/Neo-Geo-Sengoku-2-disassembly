# The players' moves and orbs

What the buttons do in each form, read in the code of the four forms (`src/player.s`) and checked in MAME on
2026-12-27 (C). A 1999 player FAQ by Dan GC (GameFAQs) served as the list of things to check; where it and the
code disagree, the code is given and the difference is noted. The official names of the moves, from the Japanese manual, are in
[game_terms.md](game_terms.md#attacks-and-orbs); it calls the purple orb red.

## Buttons

| Buttons | Hero (Claude, Jack) | Mike, Crow Tengu God, Kirimaru | On horseback |
|---|---|---|---|
| stick | 8 directions | 8 directions | left and right only |
| A, B | two attacks | two attacks | slash to one side or the other |
| C | jump | jump | - |
| B+C | - | special move of the form | - |
| A+B held | guard | guard | guard |
| A+B+C held, then released | charge attack | charge attack | - |
| D | form menu: left / right, then any button | same | - |

- **Charge:** the three buttons are A, B and C (mask `$70`), held for more than 18 frames by the hero and 10 by Mike.
  The FAQ says B+C+D.
- **Guard:** a blocked blow pushes the player back for 12 frames, then the guard comes back if A+B are still held.

| Form | B+C | Charge attack | Blue orb | Purple orb |
|---|---|---|---|---|
| Hero | - | two turning balls: forward for player 1, one to each side for player 2 | crescent wave | column of five sparks |
| Mike Walsh | flip kick from a handstand | a disc slides along the ground; at an enemy a blue ghost of Mike rises and strikes (`MikeCharge_GhostStrike`) | three ninja stars that spread | crouches in a blue bubble; four balls turn round it, fly up and bounce |
| Crow Tengu God | flying side kick on his planted staff (`Tengu_StaffKick`) | throws his staff, which comes back | fan in hand, throws three small copies of himself | breathes three tall gusts of wind |
| Kirimaru | flaming charge | a small pale pup runs at the nearest enemy for up to 3 seconds (`KirimaruPup_Chase`) | two ghosts of himself close in from above and below, then rings of light | explosions on the ground on both sides |

![Rows: hero, Mike, Crow Tengu God, Kirimaru. Columns: charge attack, blue orb, purple orb](screens/Player_forms_charge_and_orbs.png)

The **yellow orb** works the same in all four forms, once (`SuperAttack_Init`): the first attack makes lightning
strike around the player, and a second press of A, B, C or D sends eight bolts spiralling out.

![Yellow orb: lightning around the player, then the spiral](screens/Yellow_orb_lightning.png)

## Time limits

A form has 60 units of time, but a unit is a real second only at level 5 (`Player_PowerDrainRates`). A form left aside
wins back one unit every 4 seconds at every level, and one with 5 units or less cannot be chosen. At 0 the player is
the hero again. The orbs' time also shrinks with the difficulty (`PowerUp_Durations`); the yellow one has no limit.
Seconds, at 60 frames each:

| Difficulty level | 1 | 2 | 3 | 4 (default) | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Full form | 120 | 100 | 80 | 70 | 60 | 55 | 50 | 45 |
| Blue orb | 32 | 28 | 24 | 20 | 18 | 16 | 14 | 12 |
| Purple orb | 30 | 26 | 22 | 18 | 16 | 14 | 12 | 10 |

An orb stays on the ground for 6 seconds.

## Bosses worth a note

- **Golden demon (area 1):** a sword blow only pushes it back. In four MAME fights (hero and Crow Tengu God, slashing
  or guarding) all its lost hits came from its own orbs, sent back with a slash or a guard (`GoldenDemonOrb_Reflected`).
  Charge attacks and orb powers were not tried on it.
- **Yoshitsune (area 3):** every 4th hit, so twice in his 9 hits, he jumps to the boat behind the roof, rides it for
  one or two seconds and leaps back. The boat leaves when he is beaten.

![Yoshitsune jumps up, rides his boat and leaps back](screens/Yoshitsune_boat.png)

- **Blue dragon (area 3):** its fireball bursts on the roof and sweeps left as a ring of fire (`BlueDragon_Fireball`).
  Its flying fish can be struck back.

![The blue dragon's fireball, its burst and the ring of fire](screens/Blue_dragon_fireball.png)

- **General and Dark Monarch (area 4):** one after the other with one player, together with two.
