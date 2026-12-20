# Characters (object code +$72)

The object viewer (debug switch bit 4, forced: `BOT=viewer POKES=100001=10 POKES_AT=300
VIEW_GALLERY=56`) draws the first animation of each code written to +$72 (`Anim_FrameOfAction`).
Codes `$00`-`$32` are used; from `$33` on, the viewer wraps. The pictures of the flying castle are frames of the
Dragon castle animation (owner, 2026-12-14).

Names come from the palettes of the owner's [Sengoku 2 Red Blood](https://github.com/Raphael-Boichot/Neo-Geo-Sengoku-2-Red-Blood)
hack (`Palettes/*.png`): each viewer picture is matched to the nearest of those 16-colour palettes
(mean RGB distance both ways, in brackets; under 30 is a clear match, 30-50 a likely one; I).
The three forms that D cycles are Mike Walsh (`$11`), Crow Tengu God (`$16`) and Kirimaru (`$22`), as
the Red Blood README lists them with a P1 and a P2 palette. The General is called Adolfo Ramirez in the Red Blood
conversion scripts: a pun, the game's own name is the General (owner, 2026-12-14). Pictures: `docs/characters/CODE_Name.png`
(viewer screenshots, forced run). Descriptions are what the picture shows (I). Sites = instructions `move.w #code,$72(a6)` in the source (direct writes;
many objects take their code from spawn tables instead, so a code with few or no sites can still be
common), and how many of them ran in the 16 traced runs.

Contact sheet of every code: [Character_codes.png](Character_codes.png). Per character, every sub-action in the viewer (one still frame each, ACT SUB printed on it), in
`characters/sheets/CODE_Name.png`: [02](characters/sheets/02_Claude_Yamamoto.png), [04](characters/sheets/04_Jack_Stone.png), [05](characters/sheets/05_Go_arrow.png), [06](characters/sheets/06_Light_pillar.png), [07](characters/sheets/07_Ninka_Monk.png), [08](characters/sheets/08_Puppet_Warrior.png), [09](characters/sheets/09_Big_fish.png), [0A](characters/sheets/0A_Puppet_Warrior.png), [0B](characters/sheets/0B_Sword_Guard.png), [0C](characters/sheets/0C_Kojiro.png), [0D](characters/sheets/0D_Axeman.png), [0E](characters/sheets/0E_Giant_skull_face.png), [0F](characters/sheets/0F_Skeleton_spearman.png), [10](characters/sheets/10_Kunoichi.png), [11](characters/sheets/11_Mike_Walsh.png), [12](characters/sheets/12_Puppet_Warrior.png), [13](characters/sheets/13_Small_fish.png), [14](characters/sheets/14_Golden_demon.png), [15](characters/sheets/15_Blue_spirit_lantern.png), [16](characters/sheets/16_Crow_Tengu_God.png), [17](characters/sheets/17_Crow_Tengu_God.png), [18](characters/sheets/18_Swarm_of_small_figures.png), [19](characters/sheets/19_Dragon.png), [1A](characters/sheets/1A_Yoshitsune.png), [1B](characters/sheets/1B_Soldier.png), [1D](characters/sheets/1D_Red_lion_dog.png), [1E](characters/sheets/1E_Kitsune.png), [1F](characters/sheets/1F_Claude_Yamamoto.png), [21](characters/sheets/21_Puppet_Warrior.png), [22](characters/sheets/22_Kirimaru.png), [23](characters/sheets/23_Kunoichi.png), [24](characters/sheets/24_Kunoichi.png), [26](characters/sheets/26_Jack_Stone.png), [27](characters/sheets/27_Giant.png), [2A](characters/sheets/2A_General.png), [2B](characters/sheets/2B_Puppet_1.png), [2C](characters/sheets/2C_Puppet_2.png), [2D](characters/sheets/2D_Purple_demon_face.png), [2E](characters/sheets/2E_Green_snake.png), [2F](characters/sheets/2F_Dark_Monarch.png), [31](characters/sheets/31_Hannya_mask.png). Made by one viewer run per code (`BOT=viewer
POKES=100001=10 POKES_AT=300 VIEW_CODE=CC VIEW_GALLERY=n`, n = first word of the code's table) and
`tools/char_sheets.py build/play`. The nine Dragon castle codes have no sheet: their table entry does
not point to a sub-action table (the viewer wraps).

| Code | Name (palette distance) | Picture | Direct sites | Viewer |
|---|---|---|---|---|
| `$00` | Dragon castle (owner) | animation frame | 47 (`$004EE2`-`$033440`), 29 run | ![](characters/00_Dragon_castle.png) |
| `$01` | Dragon castle (owner) | animation frame | - | ![](characters/01_Dragon_castle.png) |
| `$02` | Claude Yamamoto (22) | hero in purple (player 1) | 2 (`$009A0C`-`$031E92`), 0 run | ![](characters/02_Claude_Yamamoto.png) |
| `$03` | Dragon castle (owner) | animation frame | - | ![](characters/03_Dragon_castle.png) |
| `$04` | Jack Stone (28) | blond swordsman (player 2) | 3 (`$0069D2`-`$009A2A`), 0 run | ![](characters/04_Jack_Stone.png) |
| `$05` | - | GO arrow | 4 (`$00520C`-`$033086`), 4 run | ![](characters/05_Go_arrow.png) |
| `$06` | - | light pillar (effect) | 42 (`$004F9C`-`$0338D8`), 32 run | ![](characters/06_Light_pillar.png) |
| `$07` | Ninka Monk (19) | red-haired samurai | 4 (`$011E2A`-`$012FC0`), 3 run | ![](characters/07_Ninka_Monk.png) |
| `$08` | Puppet Warrior (18) | armoured samurai with sword | 1 (`$017D58`-`$017D58`), 1 run | ![](characters/08_Puppet_Warrior.png) |
| `$09` | Big fish (24) | yellow lion beast | - | ![](characters/09_Big_fish.png) |
| `$0A` | Puppet Warrior (18) | blue armoured soldier | - | ![](characters/0A_Puppet_Warrior.png) |
| `$0B` | Sword Guard (18) | swordsman in white | 2 (`$00EB2E`-`$01B348`), 1 run | ![](characters/0B_Sword_Guard.png) |
| `$0C` | Kojiro (18) | green dragon rider; area 1 boss (`Kojiro_SetDefaults`, 10 hits), turns into the golden demon (`Kojiro_BecomeDemon`); also a wave enemy in areas 2 and 4 (`Kojiro_SetDefaultsWave`). Every routine seen in MAME, most forced from a saved state (2026-12-19) | 5 (`$01BCB8`-`$0285AA`), 3 run | ![](characters/0C_Kojiro.png) |
| `$0D` | Axeman (17) | modern soldier with an axe | 1 (`$023FD8`-`$023FD8`), 1 run | ![](characters/0D_Axeman.png) |
| `$0E` | - | giant skull face | - | ![](characters/0E_Giant_skull_face.png) |
| `$0F` | - | skeleton spearman | 3 (`$0287EC`-`$0288A0`), 0 run | ![](characters/0F_Skeleton_spearman.png) |
| `$10` | Kunoichi (41) | kunoichi in purple; EnemySpawnTable entries 78-86 share one engine (`Kunoichi_*`, $02A1D8-$02D056) with code `$23`: each entry waits for its wave, enters (`Kunoichi_Start79`...), then an idle routine (`Kunoichi_IdleA`/`B`/`C`) picks a move script by distance and the player's state (`Kunoichi_PickScriptA`/`B`). Entries 81-83 switch to code `$23` (`Kunoichi_BecomeCode23`). Never used: entries 78 and 82 (no script record), move script A6 (`Kunoichi_UnusedMoveA6`), 4 orphan fragments; unused sub-actions `$0C`, `$0D`, `$17`, `$22`, `$23` ([unused_subactions.csv](unreached/unused_subactions.csv)). Every live routine seen in MAME, some forced (2026-12-20) | 23 (`$02B4D2`-`$02C30A`), 9 run | ![](characters/10_Kunoichi.png) |
| `$11` | Mike Walsh (26) | small green ninja | 2 (`$00BDB0`-`$031E44`), 1 run | ![](characters/11_Mike_Walsh.png) |
| `$12` | Puppet Warrior (41) | blond warrior in armour | 1 (`$018448`-`$018448`), 1 run | ![](characters/12_Puppet_Warrior.png) |
| `$13` | Small fish (25) | red fish creature | 8 (`$0136B8`-`$013A70`), 0 run | ![](characters/13_Small_fish.png) |
| `$14` | - | golden demon; Kojiro's second form in area 1 (`GoldenDemon_SetDefaults`, 10 hits), also a wave enemy in area 3 (`GoldenDemon_SetDefaultsWave`); floats, swipes, and launches rings of orbs that can be struck back (`GoldenDemonOrb_Reflected`). Every routine seen in MAME, two forced (2026-12-19) | 7 (`$01856C`-`$0286F8`), 2 run | ![](characters/14_Golden_demon.png) |
| `$15` | - | blue spirit lantern | - | ![](characters/15_Blue_spirit_lantern.png) |
| `$16` | Crow Tengu God (21) | warrior with a red mane and a spear | - | ![](characters/16_Crow_Tengu_God.png) |
| `$17` | Crow Tengu God (21) | warrior with a red mane | - | ![](characters/17_Crow_Tengu_God.png) |
| `$18` | - | pieces of other sprites drawn as unrelated 16x16 blocks: the area 2 soldier and the monks of the start or end of the game (owner, 2026-12-14, from the viewer pictures); no object took this code in the ACTWATCH runs. Owner verdict: "broken entry targeting unrelated tiles" | - | ![](characters/18_Swarm_of_small_figures.png) |
| `$19` | Dragon (20) | orange dragon head; the same code also holds the puff of smoke (sub-action `$0F`, palette `$53`) that the Ninka Monk vanishes and reappears in (`Monk_Teleport`, MAME 2026-12-15). Moves (`Dragon_ScriptTable`): `Dragon_Idle` (0), `Dragon_Rush` (1, then $0C), `Dragon_Leap` (4-6), `Dragon_FireBreath` (9, spawns a flame jet, code $06 sub-actions $29-$2B), `Dragon_Claw` ($0A), `Dragon_Walk` ($0D); death after 8 hits: `Dragon_DropHead` ($11, the head falls as $12-$13, then turns purple, $15). Five fights in MAME 2026-12-19 (area select, area 4), then every remaining routine forced from a saved state with a debugger breakpoint (`Dragon_Walk`: +$B6 = 3; the air and ground hit reactions: +$B0 and the height). Eight dragon fragments that nothing reaches are named `Dragon_Unused*` (dead code): [19_Dragon_fight.png](characters/19_Dragon_fight.png), rising out of the floor, fire breath, rush, head dropped | 12 (`$012AFA`-`$02B44C`), 7 run | ![](characters/19_Dragon.png) |
| `$1A` | Yoshitsune (19) | purple armoured warrior; area 3 boss (`Yoshitsune_Start`, 9 hits, spawned by the area event task `$010C06`), followed by his shadow (`Yoshitsune_Shadow`). His move is picked from the player's action (`Yoshitsune_PickByPlayer`): hops back, leaps, low and high slashes, sword waves, guard; every 4th hit he vanishes upward and drops onto his shadow (`Yoshitsune_Vanish`). When he dies the screen quakes, the scene changes and he becomes the blue dragon (`Yoshitsune_Transform`). Every routine seen in MAME, most of the hit and death paths forced (2026-12-20) | 4 (`$026914`-`$027952`), 0 run | ![](characters/1A_Yoshitsune.png) |
| `$1B` | Soldier (29) | green soldier | 4 (`$01918A`-`$01929E`), 0 run | ![](characters/1B_Soldier.png) |
| `$1C` | Dragon castle (owner) | animation frame | - | ![](characters/1C_Dragon_castle.png) |
| `$1D` | - | red lion dog; area 2 boss, Kitsune's mount (`LionDog_Start`, 10 hits): bites, pounces, growls and spits fireballs (`LionDog_Breath`); when it dies Kitsune dismounts (`LionDog_Die`). Every routine seen in MAME, three forced (2026-12-19) | 1 (`$02684E`-`$02684E`), 0 run | ![](characters/1D_Red_lion_dog.png) |
| `$1E` | - | Kitsune (fox spirit in white); area 2 boss (`Kitsune_Start`, 10 hits, spawned by the area event task `$010AC0`), rides the red lion dog, then fights on foot: its move is picked from the player's action (`Kitsune_PickByPlayer`): slashes, sword wave, spin and guard, dash, hop, glide, orbit; bursts into 9 pieces when it dies, then `Ending_SetForms`. Every routine seen in MAME, ten forced (2026-12-19) | 2 (`$0260EA`-`$02680C`), 0 run | ![](characters/1E_Kitsune.png) |
| `$1F` | Claude Yamamoto (22) | kunoichi diving | 1 (`$00BD7E`-`$00BD7E`), 0 run | ![](characters/1F_Claude_Yamamoto.png) |
| `$20` | Dragon castle (owner) | animation frame | - | ![](characters/20_Dragon_castle.png) |
| `$21` | Puppet Warrior (49) | samurai on horseback | - | ![](characters/21_Puppet_Warrior.png) |
| `$22` | Kirimaru (20) | small fox | 2 (`$00E34C`-`$00E464`), 2 run | ![](characters/22_Kirimaru.png) |
| `$23` | Kunoichi (23) | kunoichi with a sword; same engine as code `$10` (entries 81-85: `Kunoichi_Start84`, `Kunoichi_Start85`, `Kunoichi_BecomeCode23`, scripts `Kunoichi_MoveB1`-`B8`); unused sub-actions `$0C`, `$0D`, `$17`, `$22`, `$23` | 12 (`$02C436`-`$02C98E`), 0 run | ![](characters/23_Kunoichi.png) |
| `$24` | Kunoichi (23) | ninja diving | - | ![](characters/24_Kunoichi.png) |
| `$25` | Dragon castle (owner) | animation frame | - | ![](characters/25_Dragon_castle.png) |
| `$26` | Jack Stone (28) | blond swordsman jumping | 1 (`$00BD96`-`$00BD96`), 0 run | ![](characters/26_Jack_Stone.png) |
| `$27` | Giant (26) | muscular barbarian | 3 (`$0216F6`-`$0217E2`), 0 run | ![](characters/27_Giant.png) |
| `$28` | Dragon castle (owner) | animation frame | - | ![](characters/28_Dragon_castle.png) |
| `$29` | Dragon castle (owner) | animation frame | - | ![](characters/29_Dragon_castle.png) |
| `$2A` | General (29) | green-robed sorcerer with a staff; area 4 boss, fought before the Dark Monarch in a 1-player game and together with him in a 2-player game (`General_Start`, 15 hits, spawned by the boss controller `Area4Boss_Start`): walks in, backs off, casts spell sequences (`General_SpellTable`); when beaten in a 1-player game he floats to the centre and the controller becomes the Dark Monarch. Also a wave enemy in area 2 (`General_SetDefaultsWave`). Every routine seen in MAME, five forced (2026-12-20) | - | ![](characters/2A_General.png) |
| `$2B` | Puppet 1 (37) | demon woman on a snake, red; the General's puppet form on an arm of the final boss (spawned by `General_WaitMonarch`; owner) | - | ![](characters/2B_Puppet_1.png) |
| `$2C` | Puppet 2 (49) | demon woman on a snake, blue; the Dark Monarch's puppet form on an arm of the final boss (spawned by `Monarch_BecomePuppet`) | - | ![](characters/2C_Puppet_2.png) |
| `$2D` | - | purple demon face; the final boss, a giant head (the area 4 boss controller, `FinalHead_Start`). First form: the two puppets on green necks (`PuppetNeck_Start`, sub-action 5) share its 10 hits; second form: the bare head opens its mouth and a green snake (`$2E`) spits fireballs that burst into rings and orbs that drop whirlwinds; 10 hits, then it burns away (`FinalHead_Die`) and the ending starts. Sub-action $06 is never used. Every routine seen in MAME, six forced (2026-12-20) | 1 (`$02F75E`-`$02F75E`), 0 run | ![](characters/2D_Purple_demon_face.png) |
| `$2E` | - | green snake in the final boss's mouth (`FinalSnake_Start`): comes out, spits `FinalSnake_Fireball` or `FinalSnake_Orb`, goes back in; one command (`FinalSnake_UnusedWait`) is dead code | 3 (`$028018`-`$0282BA`), 3 run | ![](characters/2E_Green_snake.png) |
| `$2F` | Dark Monarch (19) | green samurai; area 4 boss after the General in a 1-player game, with him in a 2-player game (`Monarch_Start`, 15 hits): arrives standing on the giant head of the final boss (the boss controller, `Area4Boss_HeadArrive`), says "DON'T STAND IN MY WAY!" and throws off his red cloak (`Monarch_Cloak`) while the head slides away; then approaches, leaps, slashes and backs off; when beaten he floats to the centre and becomes his puppet form (`$2C`) on an arm of the final boss. Every routine seen in MAME, three forced (2026-12-20) | 2 (`$009786`-`$0097B6`), 0 run | ![](characters/2F_Dark_Monarch.png) |
| `$30` | Dragon castle (owner) | animation frame | - | ![](characters/30_Dragon_castle.png) |
| `$31` | - | hannya mask | - | ![](characters/31_Hannya_mask.png) |
| `$32` | - | blue dragon (sea dragon); Yoshitsune's second form at the end of area 3 (`BlueDragon_Start`, 15 hits, spawned by `Yoshitsune_Transform`): spits a water wave that sweeps the ground (`BlueDragon_Breath`) and throws flying fish that can be struck back (`BlueDragon_Rain`). A descent with a rain of fish (`BlueDragon_UnusedDescend`) is dead code. Every other routine seen in MAME, three forced (2026-12-20) | 3 (`$02F88C`-`$02FE28`), 0 run | ![](characters/32_Blue_dragon.png) |
