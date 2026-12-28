# Graphics

- **Sprites** (C ROMs): 16 x 16 tiles, assembled into 2,669 pictures by tables in the P ROM. Format in
  [objects.md](objects.md#frames-and-pictures), groups in [pictures.md](pictures.md), every character in [characters.md](characters.md).
- **Backgrounds**: 640-byte pictures from `$056A30`, 20 columns of 16 words, with one palette number for each tile at `$040582`
  (`BgLayer_LoadPicture`, [screens.md](screens.md#background-pictures-bglayer_loadpicture)).
- **Fix layer** (S1 ROM): 8 x 8 tiles for the texts and the energy bars.
- **Palettes**: palette N of an area is at `$050040` + 32 N, plus 2 for each 32 palettes before it: its number, then colours 1 to 15.
- `make gfx-source` writes the S1 and C ROMs as PNG sheets that can be edited; `make gfx-check` rebuilds them.

Tiles that no MAME run showed, whether the game can show them or not, are in [unreached](unreached/README.md).

## Pictures that no script shows

138 of the 2,669 pictures are in no frame of any animation script, so the game cannot show them ([list](unreached/unused_pictures.csv)).
75 only arrange tiles that other pictures show; the 63 with tiles of their own are drawn here from the ROM by `make unused`.
A title gives the group, the picture and the address of the palette. The palette is the one seen in MAME on the same tiles (C), or
where the title says "inferred" that of a neighbouring picture (I), so those colours can be wrong.

![Unused pictures in colour](pictures/unused_colour.png)

Their tiles as they are in the ROM, without palette:

![Tiles of the unused pictures](pictures/unused_raw.png)

The 11 pictures of group `$3E` are copies of group `$39`, which the game uses. The planes 722 and 730 of group `$01` look like victims
of a typing mistake: two frames ask for pictures 17106 and 17114, which is 722 and 730 with `$4000` added instead of the `$8000` that
means "mirrored" (I).

Animations that the scripts hold but no routine selects, forced in MAME: [list](unreached/unused_subactions.csv), [captures](unreached/unused/).
