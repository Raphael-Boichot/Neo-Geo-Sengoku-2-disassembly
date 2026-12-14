# Characters (object code +$72)

The object viewer (debug switch bit 4, forced: `BOT=viewer POKES=100001=10 POKES_AT=300
VIEW_GALLERY=56`) draws the first animation of each code written to +$72 (`Anim_FrameOfAction`).
Codes `$00`-`$32` are used; from `$33` on, the viewer wraps. The flying castle is what the viewer
shows for a code whose first animation is that picture or has none (I).

Descriptions are what the picture shows (I): names from the game itself are to be added from its
texts or from the owner. Sites = instructions `move.w #code,$72(a6)` in the source (direct writes;
many objects take their code from spawn tables instead, so a code with few or no sites can still be
common), and how many of them ran in the 16 traced runs.

| Code | Picture | Direct sites |
|---|---|---|
| `$00` | flying castle (also shown for codes with no picture) | 47 (`$004EE2`-`$033440`), 29 run |
| `$01` | flying castle | - |
| `$02` | small kunoichi in purple | 2 (`$009A0C`-`$031E92`), 0 run |
| `$03` | flying castle | - |
| `$04` | blond swordsman (player hero) | 3 (`$0069D2`-`$009A2A`), 0 run |
| `$05` | GO arrow | 4 (`$00520C`-`$033086`), 4 run |
| `$06` | light pillar (effect) | 42 (`$004F9C`-`$0338D8`), 32 run |
| `$07` | red-haired samurai | 4 (`$011E2A`-`$012FC0`), 3 run |
| `$08` | armoured samurai with sword | 1 (`$017D58`-`$017D58`), 1 run |
| `$09` | yellow lion beast | - |
| `$0A` | blue armoured soldier | - |
| `$0B` | swordsman in white | 2 (`$00EB2E`-`$01B348`), 1 run |
| `$0C` | green dragon rider | 5 (`$01BCB8`-`$0285AA`), 3 run |
| `$0D` | modern soldier with an axe | 1 (`$023FD8`-`$023FD8`), 1 run |
| `$0E` | giant skull face | - |
| `$0F` | skeleton spearman | 3 (`$0287EC`-`$0288A0`), 0 run |
| `$10` | kunoichi in purple | 23 (`$02B4D2`-`$02C30A`), 9 run |
| `$11` | small green ninja | 2 (`$00BDB0`-`$031E44`), 1 run |
| `$12` | blond warrior in armour | 1 (`$018448`-`$018448`), 1 run |
| `$13` | red fish creature | 8 (`$0136B8`-`$013A70`), 0 run |
| `$14` | golden demon | 7 (`$01856C`-`$0286F8`), 2 run |
| `$15` | blue spirit lantern | - |
| `$16` | warrior with a red mane and a spear | - |
| `$17` | warrior with a red mane | - |
| `$18` | swarm of small figures | - |
| `$19` | orange dragon head | 12 (`$012AFA`-`$02B44C`), 7 run |
| `$1A` | purple armoured warrior | 4 (`$026914`-`$027952`), 0 run |
| `$1B` | green soldier | 4 (`$01918A`-`$01929E`), 0 run |
| `$1C` | flying castle | - |
| `$1D` | red lion dog | 1 (`$02684E`-`$02684E`), 0 run |
| `$1E` | ghost in white | 2 (`$0260EA`-`$02680C`), 0 run |
| `$1F` | kunoichi diving | 1 (`$00BD7E`-`$00BD7E`), 0 run |
| `$20` | flying castle | - |
| `$21` | samurai on horseback | - |
| `$22` | small fox | 2 (`$00E34C`-`$00E464`), 2 run |
| `$23` | kunoichi with a sword | 12 (`$02C436`-`$02C98E`), 0 run |
| `$24` | ninja diving | - |
| `$25` | flying castle | - |
| `$26` | blond swordsman jumping | 1 (`$00BD96`-`$00BD96`), 0 run |
| `$27` | muscular barbarian | 3 (`$0216F6`-`$0217E2`), 0 run |
| `$28` | flying castle | - |
| `$29` | flying castle | - |
| `$2A` | green-robed sorcerer with a staff | - |
| `$2B` | demon woman on a snake, red | - |
| `$2C` | demon woman on a snake, blue | - |
| `$2D` | purple demon face | 1 (`$02F75E`-`$02F75E`), 0 run |
| `$2E` | green snake | 3 (`$028018`-`$0282BA`), 3 run |
| `$2F` | green samurai | 2 (`$009786`-`$0097B6`), 0 run |
| `$30` | flying castle | - |
| `$31` | hannya mask | - |
| `$32` | blue dragon | 3 (`$02F88C`-`$02FE28`), 0 run |
