# Enemies and bosses

Every enemy, boss, bystander and prop of the game starts from one table, `Enemy_SpawnTable` (`$0435FA`):
110 long pointers. The top byte of each pointer is a type tag that the 68000 ignores (it only uses 24 address
bits), so the routine runs with that byte still in the program counter; tools that keep only 6-digit
addresses miss all of this code (fixed in `tools/mame_coverage.sh`, 2026-12-21).

The areas place them with enemy scripts (`dat_0437B2`, one per area): command 4 is a 13-byte spawn record
(players needed, difficulty mask, wave, table entry, position, three setup bytes). A record is read when the
camera reaches its block, and the enemy then waits for its wave (`Obj_IsCurrentWave`).

## The table

| Entries | Who | Code (+$72) |
|---|---|---|
| 0-1 | no sprite: an ambient sound loop | - |
| 2-6 | bystanders: a woman in red, a woman in blue, a rat, two crows | $00 |
| 8-18 | Ninka Monk, 11 ways of entering (walk, smoke, drop, hidden, under the cloak, as the flying cloak, circling) | |
| 19-27 | fish creatures with legs (red; 26 a small one on the ground; 27 a golden one that blows don't hurt) | $13 |
| 28 | blue lion beast (8 moves: curls into a ball, leaps, bounces) | $09 |
| 29 | red demon face in green flames (area 2) | $0E |
| 30-31 | armoured samurai with two swords; in 31 he carries a blond woman, who runs off when he is beaten | $08 / $12 |
| 32-33 | golden demon, Kojiro's second form (33 as a wave enemy) | $14 |
| 34-38 | green soldier with a rifle (38 arrives with the army truck) | $1B |
| 39-43 | blue spirit lantern | $15 |
| 44-48, 105-109 | sword guard in white | $0B |
| 49-50 | Kojiro, area 1 boss (50 as a wave enemy) | $0C |
| 51-53 | grey lion dog | $1D |
| 54 | the area 4 dragon | $19 |
| 55-58 | armoured warrior (dark grey, blue, brown) | $0A |
| 59-62 | giant (59 on a wheeled cart, 60 and 62 crouching) | $27 |
| 63-67 | axeman (64 throws his axe) | $0D |
| 68-70 | samurai on horseback | $21 |
| 71-74 | area bosses: Kitsune and her red lion dog (area 2), Yoshitsune (area 3), the area 4 boss controller | |
| 75-77 | spearman (red, green, blue) | $0F |
| 78-86 | kunoichi | $10 / $23 |
| 87-92 | hannya masks (area 3 only; 88 and 92 are in no script) | $31 |
| 93-98 | General, Dark Monarch, their two puppets, the blue dragon | |
| 99-104 | props that can be hit (stone lantern, street lamp, rock), the spiked wall on wheels | $00 |

Every entry was spawned on its own in MAME and looked at (2026-12-21 and 22, `tools/mame_force.lua`).

## How they think

- **The armoured warrior reads the player's form.** When it closes in, it takes the target's form byte (+$8E)
  and one more flag (+$BD) and picks one of 8 tactics (`ArmourWarrior_FormTactics`): switching persona
  with D changes how it fights you. Against the base form, a random roll plus the difficulty and the area
  number sets how aggressive it is.
- **The axeman, the spearman and the giant react to what the player is doing:** they read the player's
  current action (+$F0) and the distance, then look up their next move (the axeman has 16 moves in four
  distance tables, the spearman 18, plus a picker for two players on both sides).
- **The soldier, the blue lion beast, the demon face and the kunoichi** pick from move tables indexed by a
  byte of the object (+$F9); the demon face chooses by how many hits it has left.
- **The sword guard and the lantern** circle the middle of the screen, then charge or dash at player 1 when
  level with him.
- Hits are handled the same way by most of them: a hit without damage is ignored, a stagger restarts the
  current move, and a damaging hit picks one of six reactions by whether the enemy is in the air (+$24,
  its height) and the kind of hit.

## Unused content

- Complete moves that nothing in the ROM reaches: the grey lion dog pacing beside player 1, two rush
  attacks of the armoured warrior, the demon face's fixed-script variant (its only spawn record picks the
  AI variant), and about 25 blocks of the axeman, spearman, giant and horse samurai (spare poses, hit
  slides, walk-offs).
- 13 blocks found after a return with no label and no pointer (spare frame-end routines and move entries
  of the soldier, lion dog, kunoichi and hannya masks).
- They are named `<Owner>_Unused*` in `symbols/rom_names.csv` (tag I, "nothing reaches it, ROM searched").
- What these characters still never showed on screen is in [the unreached tiles](unreached/README.md).

The routines of each character, their states and the evidence for each name are in
`symbols/rom_names.csv`; the method is in [SKILL.md](../SKILL.md).
