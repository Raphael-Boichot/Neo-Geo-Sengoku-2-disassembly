# Objects (task blocks)

Every object of the game (players, enemies, shots, effects, screen tasks) is a
256-byte block in work RAM, run once per frame from a linked list.
Tags: C = read in the code or seen in MAME RAM dumps, I = inferred.

## The list

- Blocks start at `$100000 + offset` with offsets ending in `$6C`
  (P1 `$102C6C`, P2 `$102D6C`, list head `$102E6C`). C
- `Task_Spawn` (`$0028C2`) takes a free block offset from `tTaskFreeList`
  (`$102B6A`, ring indexes `bTaskFreeTake` / `bTaskFreePut`), writes the
  routine (a0) and the priority (d0), and inserts it before the first block of
  higher or equal priority. It returns d7 = -1 when no block is free. C

## Fields

Uses = instructions in the source that name `N(a6)` (any object, any size).

| Offset | Size | Field | Uses | Evidence |
|---|---|---|---|---|
| +$00 | long | routine run each frame | 3 | written by Task_Spawn; P1 holds `$00AC66`-`$00AFC0` in play (C) |
| +$04 | word | next block (low word of the address) | 4 | Task_Spawn (C) |
| +$06 | word | previous block | 4 | Task_Spawn (C) |
| +$08 | word | priority | 8 | Task_Spawn (C) |
| +$0A | word | depth key: tDrawList is kept ordered by it (`DrawList_Add`) | 48 | C |
| +$10 / +$12 | word,word | sprite shrink, horizontal / vertical (`Obj_SetShrink`; $FF = full size) | 46 / 22 | I |
| +$14 / +$16 | word,word | screen X, screen Y, from `Obj_UpdateScreenPos` | 122 / 42 | P1 screen X falls as the camera scrolls while +$50 rises (C) |
| +$1E | byte | draw flags: bit 1 = shadow when in the air (`DrawList_Run`) | 143 | C (bit 1) |
| +$20 / +$21 | byte,byte | palette of the sprite pieces (high byte of the SCB1 attribute word, `Sprite_BuildPiece`) / second palette; the `Obj_SwapPalettes_*` copies swap them (flash) | 209 / 85 | C (palette), I (flash) |
| +$22 | byte | flags: bit 0 = facing left (`Obj_FaceTarget`) | 272 | C |
| +$24 | long 16.16 | height above the ground (`Obj_ApplyGravity`, subtracted from Y on screen) | 315 | I |
| +$38 | long | draw routine (`Obj_Draw` by default; `DrawList_Run`) | 168 | C |
| +$3C | long | current animation frame entry (`Anim_FrameOfAction`) | 190 | C |
| +$50 | long 16.16 | world X | 818 | `wPosXP1` = `$102CBC`; compared with `wCameraX` (C) |
| +$54 | long 16.16 | world Y (ground at 200) | 583 | P1 stays at `$00C8` when standing, falls when jumping (C) |
| +$5C | long 16.16 | X speed | 959 | non-zero while P1 walks (C) |
| +$64 | long 16.16 | Y speed | 326 | negative at the start of a jump (C) |
| +$6A | long | gravity (`Obj_ApplyGravity`) | 161 | I |
| +$70 / +$71 | byte,byte | current action, sub-action | 27 / 58 | `Anim_SetAction` copies +$72/+$74 here (C) |
| +$72 | word | requested action | 232 | `Anim_SetAction`; the object viewer's ACT CODE (C) |
| +$74 | word | requested sub-action | 1132 | `Anim_SetAction`; the viewer's ACT SUB (C) |
| +$76 | word | animation frame index | 27 | cleared on an action change (C) |
| +$78 / +$79 | byte | animation: frame / wait (`AnimCmd_Wait`), bit 7 of +$79 = script ended (`AnimCmd_End`) | 6 / 803 | cleared on an action change (C, use I) |
| +$8D | byte | player index (0 P1, 1 P2): start X $5A or $9A | - | C |
| +$8E | byte | player form (0 hero, 1-3 the forms that D cycles: Mike Walsh $11, Crow Tengu God $16, Kirimaru $22; `Player_FormActions`) | 32 | C (pictures I) |
| +$90 | long | target object (`Obj_FaceTarget`, `Obj_AimAtTarget`) | 294 | C |
| +$AC / +$AE | word,word | aim angle and distance to the target or P1 (`Obj_AimAtP1`) | 133 / 179 | C (meaning of each word I) |
| +$C8, +$D4, +$E0 | 4 bytes each | three boxes set by the animation script (`AnimCmd_Box*`): collision boxes (I) | - | C (writers) |
| +$E4 | byte | depth half-size for the Y overlap test (`Obj_TargetInDepth`) | 76 | I |
| +$86 | word | player health (6 per life, -2 per hit; low byte +$87) | - | `bHealthP1` `$102CF3`, `bHealthP2` `$102DF3` (C) |
| +$F9 | byte | player: forms already used (bit per form, `Player_ChangeForm`) | 321 | C for players |
| +$FC | byte | player: form chosen by D (0-3, wraps) | 9 | C |
| +$C0 | byte | player power | - | `bPowerP1` `$102D2C` (I) |

Fields with many uses and no meaning yet: +$0C (379, the screen task: routine after a fade),
+$60 (333), +$79 (803),
+$B0 (807), +$B7 (225), +$E8 (222), +$F9 (321). +$EA (272) is the routine run when the object is hit (`Monk_OnHit`, I).
They differ per object kind (the block is shared by unrelated routines), so
each needs reading per routine family before it gets a name.

## Player fields

Read in the code of the four forms (2026-12-22, I unless noted). a4 points to the player's pad block: byte 0 held,
1 new attack press (bit 4 A, 5 B, 6 C), 3 copy of held, 7 new press with D.

| Offset | Field |
|---|---|
| +$7A / +$7B | own attack connected / guard flags |
| +$A8 | opponent |
| +$B2 | frames left of a power-up |
| +$B8 / +$BF | side / stage of the slash combo |
| +$BC | orb held: 1 blue, 2 purple, 3 yellow, $FF none |
| +$BD | power level of the energy shot (1, 2 or 3) |
| +$BE | charge counter of the energy shot |
| +$F0 / +$F1 | current action and its variant (read by the axeman, spearman and giant to choose their move) |
| +$F2 to +$F5 | power left of each form, drained in use and recovered by the others (`Player_DrainPower`) |
| +$F6 / +$F8 | recovery timer / drain timer |
| +$FB | bit 0 form menu open, bit 1 changing form |
| +$FD | direction chosen in the form menu |

While `wSceneStep` (`$1001CC`) is not 0, `Player_SceneStep` moves the players instead of the pad (`PlayerScene_Steps`, 14 steps:
stand, walk to a mark, rise, leave...). Players on horseback run `Rider_*` ([area scripts](stage_scripts.md)).

## Frames and pictures

Read in the code of `Obj_Draw` and `Sprite_BuildPiece`, then checked by walking the whole range `$091B1C-$0EE130`: every byte is explained, with no gap and no overlap (C).
The list of the groups, the unused pictures and the mistakes in the data are in [pictures.md](pictures.md) (`make pictures`).

1. **Script** (`Anim_Tree`, `$080104`): object code, then sub-action, then the script. An entry is one long: the top byte is the time in frames, bits 21 to 23 are flips, the
   rest is the address of a frame. A long `$FFFF00nn` is a command.
2. **Frame**: pieces of 5 words: picture group, x, y, picture number (`$8000` added = mirrored), then 1 if another piece follows, 0 at the end.
3. **Group** (`Sprite_PictureGroups`, `$080008`): 63 pointers to tables of pictures; `$FFFFFFFF` is an empty group.
4. **Picture**: columns, rows, x, y (words), then column after column two words per tile: the low 16 bits of the tile number, and its attributes (bits 4 to 7 are the
   top bits of the tile number).
