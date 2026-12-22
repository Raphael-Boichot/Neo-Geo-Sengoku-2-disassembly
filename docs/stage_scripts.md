# Area scripts, events and timers

Each area is driven by one enemy script (`EnemyScript_Area1` to `EnemyScript_Area4`, written one command a line in
`src/data_main.s`). A command is read when the camera reaches its block. Command 4 spawns an enemy
([enemies](enemies.md)); command 3 starts one of the 44 **area events** below.

Tags: the names come from reading the code (I), unless the text says "seen in MAME".

## Horse rides

![Horse rides of areas 2, 3 and 4](screens/Horse_ride.png)

*Areas 2, 3 and 4 (events 17, 12 and 20), forced in MAME from saved states.*

Events 12, 17 and 20 warp the players to a ride on horseback: `Ride_Start` sets `PLAYER_MODE` (`$10DF73`) to 1 and the
players run a routine family of their own (`Rider_*`), with their own characters in the graphics: code `$1F` for Claude and `$26`
for Jack. There is no form change during a ride. Seen in MAME.

## The other world

Events 7, 9, 11, 16 and 19 are the warps: a column of light, the palettes and layers of the other world, a fight, and the
same way back. One routine runs all of them (`Warp_*`); a table per event (`WarpData_*`) holds the positions, palettes and
pictures. The players are always put back to their first form before the light comes.

## When the players do not advance

`GoSign_Run` (`$005256`) watches the scrolling:

| Condition | What comes |
|---|---|
| 180 frames (3 s) without a scroll lock | the GO sign blinks |
| 600 frames (10 s) more | the spiked wall (spawn-table entry 103) comes in from the left |
| scroll locked for 10,800 frames (3 min) without a kill | spawn-table entry 104 |
| the same waits with `PLAYER_MODE` 3 | the golden fish (entry 27) instead |

## The events

`AreaEventTable` (`$00E76A`). The record is the first script command found that starts the event.

| Event | Routine | Record | What it does |
|---|---|---|---|
| 0 | `Event00_Static01` (`$00FE1E`) | `$043A28` | still object on layer 0, animation 1 |
| 1 | `Event01_Static05` (`$00FE40`) | none found | still object on layer 0, animation 5 |
| 2 | `Event02_Static02` (`$00FE62`) | `$043A2F` | object on layer 1, animation 2 |
| 3 | `Event03_Drift` (`$00FE86`) | `$043A65` | animation 0, small, drifts right |
| 4 | `Event04_Rise` (`$00FEE2`) | none found | animation 6, waits for the end of the camera move |
| 5 | `Event05_Break` (`$00FF76`) | `$043A94` | area 1: animated scenery object, scroll locked |
| 6 | `Event06_KojiroStage` (`$0102AA`) | `$0444FA` | area 1: a flying object passes, then the boss stage is loaded |
| 7 | `Event07_Warp` (`$00EC54`) | `$043D12` | area 1: first warp to the other world and back |
| 8 | `Event08_AreaExit` (`$00E9E6`) | none found | end of an area: walks the players off |
| 9 | `Event09_Warp` (`$00EC5E`) | `$044221` | area 1: second warp |
| 10 | `Event10_Anim18` (`$010670`) | `$044DC2` | object on layer 0, animation $18 |
| 11 | `Event11_Warp` (`$00EC3A`) | `$0454E9` | area 3: warp to the other world and back, with a scrolling layer |
| 12 | `Event12_Ride` (`$00F2D4`) | `$04576A` | area 3: warp to the horse ride |
| 13 | `Event13_LayerScroll` (`$01069C`) | `$044BFB` | layer 1 scrolls by itself at 4 pixels per frame |
| 14 | `Event14_CrossObject` (`$00EA8E`) | `$043C67` | object that crosses the screen, starts when its wave comes |
| 15 | `Event15_SoundLoop` (`$0106BE`) | `$044C05` | sound $FB again and again |
| 16 | `Event16_Warp` (`$00EC30`) | `$044906` | area 2: warp to the other world and back |
| 17 | `Event17_Ride` (`$00F2BA`) | `$044B50` | area 2: warp to the horse ride |
| 18 | - | - | empty entry |
| 19 | `Event19_Warp` (`$00EC26`) | `$045CC4` | area 4: warp to the other world and back |
| 20 | `Event20_Ride` (`$00F2A0`) | `$046376` | area 4: warp to the horse ride |
| 21 | `Event21_Opening` (`$0106FA`) | `$043A36` | area 1: the opening, both players come out |
| 22 | `Event22_KitsuneStage` (`$010A00`) | `$045067` | area 2 boss stage |
| 23 | `Event23_YoshitsuneStage` (`$010AD2`) | `$045A09` | area 3 boss stage |
| 24 | `Event24_Area4Boss` (`$010C18`) | `$046680` | starts Area4Boss_Start |
| 25 | `Event25_PaletteCycle` (`$010C32`) | `$046600` | colour cycling |
| 26 | `Event26_Anim40` (`$010C52`) | `$046636` | animation $40 with its own colour cycling, blinks |
| 27 | `Event27_Anim54` (`$00E83E`) | `$043A43` | animation $54 until SCENE_STEP 13 |
| 28 | `Event28_Anim53` (`$00E836`) | `$043A4A` | animation $53 until SCENE_STEP 13 |
| 29 | `Event29_Launch` (`$00FC70`) | `$043C60` | small object from the right, animation 9 |
| 30 | `Event30_Rise` (`$00FD38`) | none found | small object from below, sound $E3 and the layers shake |
| 31 | `Event31_Falling` (`$00F8E4`) | `$044698` | animation $2F, falls across the screen |
| 32 | `Event32_Falling` (`$00F98E`) | `$044C1C` | animation $3D, sound $79, falls from either side |
| 33 | `Event33_Flying` (`$00FA42`) | `$044CEF` | animation $37, flies on a curve for 480 frames |
| 34 | `Event34_FlyIn` (`$00FADC`) | `$044C12` | animation $37, flies in, hovers, then falls |
| 35 | `Event35_Flying` (`$00FB76`) | `$044CD1` | animation $37, slows down, then falls |
| 36 | `Event36_Anim4A` (`$00F872`) | `$044DB9` | animated object on layer 0 |
| 37 | `Event37_Static46` (`$00E81A`) | `$044690` | still object on layer 0 (code of the block, animation $46) |
| 38 | `Event38_FlyAway` (`$00F7E8`) | `$04646F` | dragon head (seen in MAME), animation 7, flies up and to the right, sound $1AA6 |
| 39 | `Event39_Anim41` (`$00F7AC`) | `$04647E` | animation $41, passes by |
| 40 | `Event40_Anim42` (`$00F7A4`) | `$0465B0` | column of red light (seen in MAME), animation $42, passes by |
| 41 | `Event41_Anim55` (`$00F88E`) | `$04469F` | animated object on layer 0 |
| 42 | `Event42_Anim56` (`$00F8AA`) | `$04485A` | animated object on layer 0 |
| 43 | `Event43_Anim57` (`$00F8C6`) | `$04495D` | animated object on layer 0, half drawn |

39 of the 43 routines were started in MAME from their script record (saved states of areas 1 to 3, 1,100 frames each). The runs show
the warps, rides, boss stages, the dragon head of event 38 and the red light of event 40; for the others the screen was too
crowded to tell which object is theirs, so their text only says what the code does.
