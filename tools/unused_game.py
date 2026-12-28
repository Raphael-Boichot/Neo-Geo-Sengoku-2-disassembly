"""Sengoku 2: the sprite pictures that no animation script shows, for tools/unused_sheets.py (make unused).

Only the pictures with tiles that no shown picture has are drawn; the others arrange known tiles in another way
(docs/unreached/unused_pictures.csv has them all). The number of the palette is the one seen in MAME on tiles of the
picture (C) or on those of the nearest picture of its group (I): docs/unreached/picture_palettes.csv. Its colours are
read in the ROM: palette N of the first fade step is at $050040 + 32 N, plus 2 bytes for the end mark of each 32 palettes.
"""
import csv

import pictures as P

PALETTES = 'docs/unreached/picture_palettes.csv'


def palette_address(n):
    return 0x050040 + 32 * n + 2 * (n // 32)


def pictures(rom):
    from unused_sheets import tiles
    pixels = tiles()
    p = P.Pictures(rom)
    with open(PALETTES, newline='') as f:
        known = {(int(r['group'], 16), int(r['picture'])): r for r in csv.DictReader(f)}
    for g, n, a in p.unused():
        cells = [(c, r, t, attr) for c, r, t, attr in p.tiles(a) if t]
        if not p.own_tiles(a) or not any(pixels[t].any() for _, _, t, _ in cells):
            continue
        k = known.get((g, n), {'palette': '', 'taken_from': ''})
        at = palette_address(int(k['palette'], 16)) if k['palette'] else None
        if at is not None and rom[at] << 8 | rom[at + 1] != int(k['palette'], 16):
            raise SystemExit(f'palette {k["palette"]}: its number is not at {at:06X}')
        row = {'name': f'{g:02X}:{n}', 'tag': '', 'palette': f'{at:06X}' if at else '',
               'palette_tag': 'C' if k['taken_from'] == 'own tiles' else 'I'}
        yield row, [(16 * c, 16 * r, t, bool(attr & 1), bool(attr & 2), at) for c, r, t, attr in cells]
