# Who can show the unreached tiles

`tools/unreached_callers.py` lists, for each group of `unreached_labels.csv`, the code and tables that can select it; the result is [callers.csv](callers.csv) (`*` after an address = never executed in the traced runs of `coverage/`).

- **Actions `CC:SS`:** a `move.w #SS,0x74(aN)` after a `move.w #CC,0x72(aN)` in the same routine ("direct"), else the count of stores of SS with no code in sight ("sub only"). The code tracking is a heuristic (I): routines such as the one at $0290xx set code $19 on one branch and other sub-actions on others, so a "direct" site is a lead to check in MAME, not a proof.
- **Pictures `BG:nn`:** a literal picture number before a call of `BgLayer_LoadPicture`; the scroll lists of the layer definitions at $0402E8 (`list:N`, pictures loaded by `BgLayer_LoadNextPicture` as the layer scrolls); the area-change table `dat_009334` (`area:N`, read at $008D70).

## Results (2026-12-14)

- **Screen before the second area (C, MAME):** `AreaChange_Run` ($008CFC) shows 1941 / 194X, the palace, the crystal ball and the general ([screenshots](../screens/Cutscene_area2_194X_and_General.png)) only while no button is pressed: any button jumps to `Area_Init` ($0092CC). The bots pressed buttons there, so its tiles were all counted as unreached. One input-free run from the end of the first area (search bot, area change with zero inputs) reached 649 of the 2,759 unreached tiles: pictures $27 $28 (area table), $45 $4C $47 $48 $46 (scroll lists 51-55), $17, and the sprite groups 00:29, 00:0D and 00:0E.
- **Cutscene before the fourth area (C, MAME):** same rule (`$0098C2`), pictures $51 and $50.
- **Pictures left:** $2C $19 $54 $5D $53 $1D $61 $69 (63 tiles) have no literal load, no scroll list and no area-table entry: either referenced by a table this scan does not know, or unused (I).
- **Actions left:** most groups have no direct site; the dragon's subs $03 $05 $0B $10 were not chosen in a 6-minute locked fight (owner: "let the dragon attack long enough, maybe in highest difficulty"); 2026-12-19: $05 (`Dragon_Leap`) and $10 (air hit reactions) forced from a saved state, all their tiles logged; $03 and $0B are set only by dead code in the dragon (`Dragon_UnusedPose3`, `Dragon_UnusedRoar`); sites never executed: $02404A (0D:11), $018258 (08:16), $00FE46 (00:05), $00D9FC (06:02).
