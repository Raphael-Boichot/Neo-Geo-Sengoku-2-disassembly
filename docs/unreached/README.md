# Unreached tiles

Sprite tiles of the C ROMs that no MAME run displayed.

Unreached tiles in context (to be updated during disassembly): [page 1](unreached_in_context_1.png), [page 2](unreached_in_context_2.png), [page 3](unreached_in_context_3.png), [page 4](unreached_in_context_4.png), [page 5](unreached_in_context_5.png) and [full list](../Unreached_tiles.png).

Seen in no unforced MAME run so far: 1,694 non-blank tiles of 49,152, from 120 runs (including the no-death cheat runs, the cutscenes before the second and fourth areas, and a long dragon fight) and the boss fights of 2026-12-19. Two categories:

- **never seen (no run, forced or not):** 1,651<!--f:tiles_never--> tiles, [full list](../Unreached_tiles.png) ([labels](unreached_labels.csv));
- **seen only in forced runs** (`tools/mame_force.lua`, breakpoints from saved states): 41<!--f:tiles_forced--> tiles, the dragon's air-hit pose 19:10, 3 tiles of its unused sub-action 19:14, 18 tiles of the kunoichi's unused sub-actions (codes $10 / $23) 8 tiles of the small fish of spawn entry 26 (13:0B) and 3 tiles of the axeman's move 3 (no viewer owner) ([sheet](../Unreached_tiles_forced_only.png), [list](forced_only.csv)).

The 38 tiles of the dragon's leap (19:05) were reached by an unforced bot fight (2026-12-19). The in-context pages are from 2026-12-14 and still frame those 52 tiles (2 more, $05BB8 and $05BC0, palette $79, were drawn in an unforced run of the area 4 boss fight, 2026-12-20). On 2026-12-22, 40 unforced runs with both players using every button and every form reached 378 more tiles: moves of Mike Walsh (11:0B, 11:1A, 11:21, 11:29), Crow Tengu God (16:15, 16:1F, 17:14, 17:15), Kirimaru (22:0C), 6 tiles of 06:02 and 252 tiles that no viewer step draws; the in-context pages still show them. The never-seen tiles, sorted with the object viewer (forced, I):

- 200 belong to character actions never played, and 63 to background pictures never shown ([in context](unreached_in_context_1.png));
- 1,388 are drawn by no viewer step ([sheet with row numbers](unreached_no_owner_rows.png), sheet from before 2026-12-22);
- unused animations: action-table entries of the bosses, the kunoichi and the hannya masks that no routine selects and no MAME run logged, each forced in MAME and captured ([unused_subactions.csv](unused_subactions.csv), [sheets](unused/), 2026-12-20);
- [who can show them](callers.md), and the owner's verdicts in [owner_verdicts.csv](owner_verdicts.csv).

## Pictures that no script shows

138 of the 2,669 pictures are in no frame of any animation script, so the game cannot show them ([list](unused_pictures.csv), [groups](../pictures.md)). They explain 349 of
the never-seen tiles. 75 only arrange tiles that other pictures show; 63 have tiles of their own; these are drawn here from the ROM, the smallest left out. The palettes are those of
neighbouring pictures in MAME runs, so some colours can be wrong (I).

![Unused pictures](unused/pictures_1.png)

The 11 pictures of group `$3E` are copies of group `$39`, which the game uses. The planes 722 and 730 of group `$01` look like victims of a typing mistake: two frames ask for
pictures 17106 and 17114, which is 722 and 730 with `$4000` added instead of the `$8000` that means "mirrored" (I).
