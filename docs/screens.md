# Screen flow (frame routine `$100090`)

The screen task is the block at `$100090` (`FRAME_ROUTINE`): +$00 is the routine run each frame,
+$0C the routine to run after a fade, +$B8 the fade step. Every screen change goes through
`Fade_Slow` (16 steps) or `Fade_Fast` (8 steps) and `Fade_Step`, which then jumps to +$0C.

Logged with `FRAMELOG=file tools/mame_play.sh NAME` (each change of `$100090`, with a snapshot):
an attract run of 60,000 frames with no input, the start of a game, and the search bot from the
state at the start of area 3 to the next game (health held, `POKES=102CF3=6,102DF3=6`).
Frame counts are from those runs (C).

Snapshots at each change: [attract](screens/Attract_flow.png), [game start](screens/Game_start_flow.png),
[ending](screens/Ending_flow.png) (each picture is the last frame of the routine before the change).
Other screens: [ending](screens/Ending.png), [ending texts by region](screens/Ending_regions.png),
[Japanese attract](screens/Attract_japan.png), [AES intro](screens/AES_intro.png),
[AES continues](screens/AES_continues.png).

## Attract (USER request 2)

| Routine | Screen | Frames |
|---|---|---|
| `Demo_Start` | entry | 7 |
| `SnkLogo_Init` / `SnkLogo_Show` / `SnkLogo_Wait` | SNK CORPORATION (c)1993 | 256 |
| `TitleFlash_Run` | SENGOKU 2 logo flashing white | 206 |
| `Ranking_Init` / `Ranking_Show` / `Ranking_Scroll` | RANKING over the boss picture | 361 |
| `Ranking_End` | fade out | 1 |
| `DemoArea_Init` / `DemoArea_Show` | demo stage set-up (`AREA` = 7, then 6, alternately) | 21 |
| `Game_Frame` | demo play | 2,041 |
| BIOS `$C00444` | the BIOS's own attract screens, then back to `Demo_Start` | 470 |

The demo stages use `AREA` values 6 and 7, which the game never uses: two demo loops alternate (C).

## Game (USER request 3, then Start)

| Routine | Screen | Frames |
|---|---|---|
| `Title_Init` / `Title_Show` / `Title_Wait` | title (moon and castle) until Start | 569 in the run |
| `HowToPlay_Init` / `HowToPlay_Show` / `HowToPlay_Run` | how-to-play animation (joystick, A-D) | 889 |
| `GameStart_Init` / `GameStart_Show` / `GameStart_Run` | start of the game and of each area | 3 |
| `AreaChange_Run` (areas 2-4 only) | between areas | 5 |
| `Area_Init` / `Area_Show` | area set-up, fade in | 21 |
| `Area_FirstStart` / `Area_FirstStart2` (area 1 only) | two frames | 2 |
| `Game_Frame` | play | |

## Ending (after the area 4 boss)

| Routine | Screen | Frames |
|---|---|---|
| `GameStart_Init` / `GameStart_Show` / `GameStart_Run` | `AREA` becomes 4 | 3 |
| `Ending_Init` / `Ending_Show` / `Ending_Scene` | ending scene, region text (`Ending_Text`) | about 3,000 |
| `StaffRoll_Init` / `StaffRoll_Show` / `StaffRoll_Start` | | 2 |
| `StaffRoll_Scroll` | staff roll, first part | about 2,000 |
| `StaffRoll_Crew` | THE CREW over the clouds | about 1,300 |
| `StaffRoll_End` / `End_Show` / `End_Fade` | END | 61 |
| `GameOver_Init` / `GameOver_Show` / `GameOver_Wait` | GAME OVER | 35 |
| BIOS, then `Title_Init` | | |

Frame counts here are approximate: the search bot reloads states, so the log repeats some spans.

## Background pictures (`BgLayer_LoadPicture`)

MAME log of every call (an execution tap at `$0045B4`, d0 and a1) over 9,000 frames of attract mode,
with a snapshot 20 frames after each call (C):

| Picture (d0) | Layer (a1) | Screen |
|---|---|---|
| `$12` | `BG_LAYER_0` and `BG_LAYER_1` | SNK logo (black background) |
| `$44` | `BG_LAYER_0` | title (SENGOKU 2 logo) |
| `$30` | `BG_LAYER_0` | ranking (the General) |
| `$10` + `$38` | `BG_LAYER_0` + `BG_LAYER_1` | demo, area 1 (city street) |
| `$3F` + `$29` | `BG_LAYER_0` + `BG_LAYER_1` | demo, second loop (ruins) |
| `$95` + `$92` | `BG_LAYER_1` | staff roll, green field (`StaffRoll_Start`) |
| `$76` + `$77` | `BG_LAYER_1` | staff roll, cherry blossoms (`StaffRoll_StartBlossoms`) |

The last two rows come from the forced ending runs (docs/undocumented.md). Snapshots:
`docs/screens/BgLayer_pictures_attract.png`.
