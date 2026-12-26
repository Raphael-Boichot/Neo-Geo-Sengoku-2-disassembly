#!/usr/bin/env python3
"""Sprite frames and pictures of the P ROM: walks every animation script and says what no script shows.

Usage: pictures.py PROGRAM_IN_68000_ORDER                      writes docs/pictures.md and docs/unreached/unused_pictures.csv (make pictures)
       pictures.py PROGRAM_IN_68000_ORDER --layout             adds the tables, frames and pictures to symbols/data_layout.csv
       pictures.py PROGRAM_IN_68000_ORDER --sheets PALETTE.bin draws the unused pictures with tiles of their own in
                                                               docs/unreached/unused (palette RAM dump,
                                                               PALDUMP of tools/mame_bglog.lua; C ROMs in roms/mvs)
The format is explained in docs/objects.md, "Frames and pictures".
"""
import collections
import csv
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import layout  # noqa: E402

GROUPS, GROUPS_END, TREE, REGION_END = 0x080008, 0x080104, 0x080104, 0x0EE130
FIRST_GROUP = 0x091B1C
LAYOUT = 'symbols/data_layout.csv'
ARGS = {n: sum(layout.SIZES[c] for c in cells.replace(' ', '')) for n, (cells, _) in layout.Layout.ANIM_OPS.items()}
# palettes seen in MAME on the tiles of a picture, or on those of the nearest picture of the group; empty = none, drawn in grey
PALETTES = 'docs/unreached/picture_palettes.csv'


class Pictures:
    def __init__(self, rom):
        self.rom = rom
        self.groups = [self.long(a) for a in range(GROUPS, GROUPS_END, 4)]
        starts = sorted(g for g in self.groups if g != 0xFFFFFFFF)
        self.count, self.picture, self.end = {}, {}, {}             # a table ends where its first picture starts
        for start in starts:
            a = start
            low = self.long(a)
            while a < low:
                low = min(low, self.long(a))
                a += 4
            n = (a - start) // 4
            while n and self.long(start + 4 * n - 4) in starts + [REGION_END]:
                n -= 1                                               # the spare entries hold the end of the group
            self.count[start], self.end[start] = n, a
            for k in range(n):
                p = self.long(start + 4 * k)
                self.picture[p] = p + 8 + 4 * self.word(p) * self.word(p + 2)
        self.scripts()

    def word(self, a):
        return struct.unpack_from('>H', self.rom, a)[0]

    def long(self, a):
        return struct.unpack_from('>I', self.rom, a)[0]

    def table(self, a):
        return [self.long(a + 2 + 4 * k) for k in range(self.word(a) + 1)]

    def frame(self, a):
        """[(group, x, y, picture)] and the end address, or nothing when the bytes are not a frame"""
        out = []
        while len(out) < 32:
            g, x, y, p, more = struct.unpack_from('>HhhHH', self.rom, a)
            if g >= len(self.groups) or more > 1:
                return None, a
            out.append((g, x, y, p))
            a += 10
            if not more:
                return out, a
        return None, a

    def scripts(self):
        self.shown = collections.defaultdict(set)                    # frame -> {(code, sub-action)}
        self.wrong = []                                              # (script, entry address, frame address) that is no frame
        for code, sub in enumerate(self.table(TREE)):
            for action, a in enumerate(self.table(sub)):
                at = a
                while True:
                    v = self.long(a)
                    if v >= 0xFFFF0000:
                        a += 4 + ARGS[v & 0xFFFF]
                        if v & 0xFFFF in (6, 7):
                            break
                        continue
                    f = v & 0x1FFFFF                                 # the bits above are flips
                    if self.frame(f)[0]:
                        self.shown[f].add((code, action))
                    else:
                        self.wrong.append((code, action, at, a, f))
                    a += 4
        self.used = collections.defaultdict(set)                     # (group, picture) -> codes
        for f, who in self.shown.items():
            for g, _, _, p in self.frame(f)[0]:
                self.used[g, p & 0x7FFF] |= {c for c, _ in who}

    def valid(self, g, p):
        start = self.groups[g]
        return start in self.count and p < self.count[start]

    def address(self, g, p):
        return self.long(self.groups[g] + 4 * p)

    def unused(self):
        """[(group, picture, address)]: pictures that no frame of a script shows, under any number"""
        seen = {self.address(g, p) for g, p in self.used if self.valid(g, p)}
        out = {}
        for g, start in enumerate(self.groups):
            for p in range(self.count.get(start, 0)):
                a = self.address(g, p)
                if a not in seen:
                    out.setdefault(a, (g, p, a))
        return [out[a] for a in sorted(out)]

    def own_tiles(self, a):
        """tiles of a picture that no shown picture has"""
        if not hasattr(self, 'shown_tiles'):
            self.shown_tiles = {t for g, n in self.used if self.valid(g, n) for _, _, t, _ in self.tiles(self.address(g, n))}
        return {t for _, _, t, _ in self.tiles(a) if t} - self.shown_tiles

    def tiles(self, a):
        """[(column, row, tile, attributes)]"""
        columns, rows = self.word(a), self.word(a + 2)
        for k in range(columns * rows):
            t, attr = self.word(a + 8 + 4 * k), self.word(a + 10 + 4 * k)
            yield k // rows, k % rows, t | (attr & 0xF0) << 12, attr

    def spare_frames(self, typed):
        """frames between the scripts that no script shows"""
        a, out = TREE, []
        while a < FIRST_GROUP:
            if typed[a]:
                a += 1
                continue
            f, end = self.frame(a)
            if f and end <= FIRST_GROUP and not any(typed[a:end]):
                out.append((a, end))
                a = end
            else:
                a += 2
        return out


def typed_bytes(skip=()):
    typed = bytearray(0x100000)
    for r in csv.DictReader(open(LAYOUT, newline='')):
        if r['row'] not in skip:
            a, b = int(r['start'], 16), int(r['end'], 16)
            typed[a:b] = b'\1' * (b - a)
    return typed


def write_layout(p):
    rows = [r for r in csv.DictReader(open(LAYOUT, newline='')) if r['row'] not in ('frame', 'picture') and not (GROUPS <= int(r['start'], 16) < GROUPS_END)
            and not (FIRST_GROUP <= int(r['start'], 16) < REGION_END)]
    new = [(GROUPS, GROUPS_END, 'pointers', '1', 'picture group: table of its pictures; $FFFFFFFF = no such group')]
    for start, n in p.count.items():
        new.append((start, p.end[start], 'pointers', '1', f'pictures of group ${p.groups.index(start):02X}'))
    typed = typed_bytes(('frame', 'picture'))
    frames = [(f, p.frame(f)[1]) for f in p.shown] + p.spare_frames(typed_all(p, typed))
    runs = []
    for a, b in sorted(frames):
        if runs and runs[-1][1] == a:
            runs[-1][1] = b
        else:
            runs.append([a, b])
    new += [(a, b, 'frame', '', 'sprite frames: one piece a line (group, x, y, picture, 1 = another piece follows)') for a, b in runs]
    new += [(a, b, 'picture', '', 'picture: columns, rows, x, y, then one line a column (tile, attributes)') for a, b in p.picture.items()]
    keep = [(int(r['start'], 16), int(r['end'], 16), r['row'], r['index'], r['tag'], r['fields']) for r in rows]
    everything = sorted(keep + [(a, b, row, i, 'C', text) for a, b, row, i, text in new])
    for x, y in zip(everything, everything[1:]):
        if x[1] > y[0]:
            sys.exit(f'overlap at {y[0]:06X}: {x[2]} and {y[2]}')
    with open(LAYOUT, 'w', newline='') as f:
        w = csv.writer(f, lineterminator='\n')
        w.writerow(['start', 'end', 'row', 'index', 'tag', 'fields'])
        w.writerows([f'{a:06X}', f'{b:06X}', *rest] for a, b, *rest in everything)
    print(f'{len(runs)} runs of frames, {len(p.picture)} pictures, {len(p.count)} picture tables')


def typed_all(p, typed):
    typed = bytearray(typed)
    for f in p.shown:
        end = p.frame(f)[1]
        typed[f:end] = b'\1' * (end - f)
    return typed


def never_seen():
    return {int(r['tile'], 16) for r in csv.DictReader(open('docs/unreached/unreached_labels.csv', newline=''))}


def page(p):
    unused, never = p.unused(), never_seen()
    by_group = collections.Counter(g for g, _, _ in unused)
    new = [(g, n, a, len({t for _, _, t, _ in p.tiles(a)} & never)) for g, n, a in unused]
    with open('docs/unreached/unused_pictures.csv', 'w', newline='') as f:
        w = csv.writer(f, lineterminator='\n')
        w.writerow(['group', 'picture', 'address', 'columns', 'rows', 'own_tiles', 'never_seen_tiles'])
        w.writerows([f'{g:02X}', n, f'{a:06X}', p.word(a), p.word(a + 2), len(p.own_tiles(a)), t] for g, n, a, t in new)
    all_tiles = {t for _, _, a in unused for _, _, t, _ in p.tiles(a)} & never
    spare = p.spare_frames(typed_all(p, typed_bytes(('frame', 'picture'))))
    empty = [g for g, s in enumerate(p.groups) if s == 0xFFFFFFFF]
    out = ['# Pictures of the sprites', '',
           'Written by `tools/pictures.py` (`make pictures`) from the P ROM. The format is explained in [objects.md](objects.md#frames-and-pictures).', '',
           f'- **{len(p.picture):,}** pictures in **{len(p.count)}** groups, shown by **{len(p.shown):,}** frames of the animation scripts.',
           f'- **{len(unused)}** pictures are in no frame of any script: [list](unreached/unused_pictures.csv), [drawn from the ROM](unreached/README.md#pictures-that-no-script-shows). '
           f'{sum(1 for _, _, a in unused if p.own_tiles(a))} of them have tiles that no shown picture has; the others arrange known tiles in another way. '
           f'Together they explain {len(all_tiles)} of the tiles that no MAME run showed.',
           f'- **{len(spare)}** frames are in no script: ' + ', '.join(f'`${a:06X}`' for a, _ in spare) + '.',
           f'- **{len(empty)}** group numbers are empty (`$FFFFFFFF`): ' + ', '.join(f'`${g:02X}`' for g in empty) + '.', '',
           '## Mistakes in the data', '',
           'Frames that ask for something that does not exist, found by walking the scripts:', '']
    for code, action, at, a, f in p.wrong:
        out.append(f'- code `${code:02X}`, sub-action `${action:02X}` (script `${at:06X}`): the entry at `${a:06X}` points to `${f:06X}`, which is not a frame.')
    over = collections.defaultdict(list)
    for f, who in sorted(p.shown.items()):
        for g, _, _, n in p.frame(f)[0]:
            if not p.valid(g, n & 0x7FFF):
                over[g].append((f, n & 0x7FFF, sorted(who)))
    for g, items in sorted(over.items()):
        who = sorted({w for _, _, ws in items for w in ws})
        out.append(f'- group `${g:02X}` has {p.count.get(p.groups[g], 0)} pictures, but frames ' + ', '.join(f'`${f:06X}` (picture {n})' for f, n, _ in items)
                   + ' ask for more; used by ' + ', '.join(f'`${c:02X}`:`${s:02X}`' for c, s in who) + '.')
    out += ['', '## Groups', '', '| Group | Table | Pictures | In no frame | Shown by codes |', '|---|---|---:|---:|---|']
    for g, start in enumerate(p.groups):
        if start == 0xFFFFFFFF:
            continue
        codes = sorted({c for (g2, _), cs in p.used.items() if g2 == g for c in cs})
        out.append(f'| `${g:02X}` | `${start:06X}` | {p.count[start]} | {by_group[g]} | {", ".join(f"`${c:02X}`" for c in codes) or "none"} |')
    open('docs/pictures.md', 'w').write('\n'.join(out) + '\n')
    print(f'{len(unused)} unused pictures, {len(spare)} spare frames, {len(p.wrong)} wrong entries, {len(all_tiles)} never-seen tiles explained')


def sheets(p, palette_file):
    import numpy as np
    from PIL import Image, ImageDraw
    import render_picture
    import tile_sheet
    parts = []
    for pair, start, length in tile_sheet.LAYOUT:
        if pair is None:
            parts.append(np.zeros((length // 64, 16, 16), np.uint8))
        else:
            parts.append(tile_sheet.decode(*(open(name, 'rb').read()[start:start + length] for name in pair)))
    tiles = np.concatenate(parts)
    colours = render_picture.colours(palette_file)
    palette = {(int(r['group'], 16), int(r['picture'])): r['palette'] for r in csv.DictReader(open(PALETTES, newline=''))}
    cells = []
    grey = np.repeat(np.arange(16, dtype=np.uint8)[:, None] * 17, 3, 1)
    for g, n, a in p.unused():
        if not p.own_tiles(a):                                       # other arrangements of tiles that the game shows
            continue
        number = palette.get((g, n), '')
        paint = colours[int(number, 16)] if number else grey
        im = np.full((16 * p.word(a + 2), 16 * p.word(a), 3), (60, 66, 84), np.uint8)
        blank = True
        for c, r, t, attr in p.tiles(a):
            px = tiles[t] if t < len(tiles) else np.zeros((16, 16), np.uint8)
            px = px[:, ::-1] if attr & 1 else px
            px = px[::-1] if attr & 2 else px
            block = im[16 * r:16 * r + 16, 16 * c:16 * c + 16]
            block[px != 0] = paint[px[px != 0]]
            blank = blank and not px.any()
        if not blank:
            cells.append((f'{g:02X}:{n}', Image.fromarray(im)))
    width, limit, pages, x, y, line = 1280, 1200, [], 4, 4, 0
    sheet = Image.new('RGB', (width, limit), (30, 32, 42))
    draw = ImageDraw.Draw(sheet)
    for text, im in cells:
        w = max(im.width, 6 * len(text)) + 6
        if x + w > width:
            x, y, line = 4, y + line + 18, 0
        if y + im.height + 18 > limit:
            pages.append(sheet.crop((0, 0, width, y)))
            sheet = Image.new('RGB', (width, limit), (30, 32, 42))
            draw, x, y, line = ImageDraw.Draw(sheet), 4, 4, 0
        draw.text((x, y), text, fill=(255, 255, 0))
        sheet.paste(im, (x, y + 12))
        x, line = x + w, max(line, im.height)
    pages.append(sheet.crop((0, 0, width, y + line + 18)))
    for k, im in enumerate(pages, 1):
        im.save(f'docs/unreached/unused/pictures_{k}.png')
    print(f'{len(cells)} pictures on {len(pages)} sheets')


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    p = Pictures(open(sys.argv[1], 'rb').read())
    if sys.argv[2:3] == ['--layout']:
        write_layout(p)
    elif sys.argv[2:3] == ['--sheets']:
        sheets(p, sys.argv[3])
    else:
        page(p)


if __name__ == '__main__':
    main()
