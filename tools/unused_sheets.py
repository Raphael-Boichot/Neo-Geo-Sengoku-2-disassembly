#!/usr/bin/env python3
"""Two sheets of the graphics that the game never shows: raw tiles in grey, and pictures assembled in colour, drawn outside the game.

Usage: unused_sheets.py                        symbols/unused_graphics.csv -> docs/pictures/unused_raw.png and unused_colour.png  (make unused)
       unused_sheets.py palettes NAME LIST     the picture NAME in every palette of LIST -> build/palettes_NAME.png, to choose one
                                               LIST: ADDRESS*COUNT[,ADDRESS*COUNT...], hexadecimal ROM address of 16 colour words, number of palettes

One row for each picture:
  name         a few words; tag: C, I or ? for what it shows
  tiles        numbers in hexadecimal, `5DC0-5DFF` and `5E02` separated by spaces; `-` is an empty place. Empty when `map` is given
  width        tiles in a row of the assembled picture; frames: pictures of the same size, one after the other, drawn side by side
  order        rows (row by row), columns (column by column), or sheet (a rectangle of the raw sheet of 32 tiles a row: `tiles` is then its first tile)
  height       tiles in a column
  map          hexadecimal address of the tilemap in the P ROM, when one exists: one word for each tile, in `order`
  map_format   MASK+ADD of the tile number, then hBIT and vBIT for the flips, for example `3FFF+3000 h4000 v8000`; default FFFF+0
  palette      hexadecimal address of the 16 colour words in the P ROM; empty: drawn in grey
  palette_tag  C: the map, the object or a used picture with the same tiles gives this palette. I: chosen, for example from a used neighbour. ?: a guess
  note         where the palette comes from

A picture whose map or tiles need the game's own format: write `pictures(rom)` in tools/unused_game.py, a generator of
(row as above, [(x, y, tile, horizontal flip, vertical flip, palette address or None), ...]) with x and y in pixels.
Colour 0 is transparent and shown as a flat blue-grey, so no background or other sprite hides anything. On the colour sheet each title ends with the
palette and its tag, and a picture without a certain palette also says "palette inferred".
"""
import csv
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

TABLE = 'symbols/unused_graphics.csv'
BACK, PAPER, INK = (72, 80, 104), (28, 30, 38), (235, 235, 235)
GREY = [BACK] + [(v * 17,) * 3 for v in range(1, 16)]
WIDTH = 1024


def tiles():
    """every sprite tile, as an array indexed by the number that the video chip uses"""
    from gfx import BANKS, decode, read
    top = max(first + count for first, _, _, count in BANKS)
    t = np.zeros((top, 16, 16), np.uint8)
    for first, pair, start, count in BANKS:
        t[first:first + count] = decode(*(read('roms/mvs', p)[start:start + count * 64] for p in pair))
    return t


def program():
    b = b''.join(open(os.path.join('roms/mvs', f), 'rb').read() for f, _ in config.C['program'])
    return bytes(b[i ^ 1] for i in range(len(b)))


def colours(rom, at):
    """16 colour words: bit 15 darker, bits 14 to 12 the low bits of red, green, blue, then 4 bits for each"""
    if at is None:
        return GREY
    out = []
    for n in range(16):
        v = rom[at + 2 * n] << 8 | rom[at + 2 * n + 1]
        dark = 0 if v & 0x8000 else 1
        out.append(tuple((((v >> s & 15) << 2 | (v >> b & 1) << 1 | dark) * 255) // 63 for s, b in ((8, 14), (4, 13), (0, 12))))
    return [BACK] + out[1:]


def numbers(text):
    for part in text.split():
        if part == '-':
            yield None
            continue
        a, _, b = part.partition('-')
        yield from range(int(a, 16), int(b or a, 16) + 1)


def cells(row, rom):
    """[(x, y, tile, flip h, flip v, palette)] of one row of the table"""
    w, h, frames = int(row['width']), int(row['height']), int(row['frames'] or 1)
    flips = {'h': 0, 'v': 0}
    mask, add = 0xFFFF, 0
    if row['map']:
        for k in (row['map_format'] or 'FFFF+0').split():
            if k[0] in flips:
                flips[k[0]] = int(k[1:], 16)
            else:
                m, _, a = k.partition('+')
                mask, add = int(m, 16), int(a or '0', 16)
        at = int(row['map'], 16)
        words = [rom[at + 2 * i] << 8 | rom[at + 2 * i + 1] for i in range(w * h * frames)]
    elif row['order'] == 'sheet':
        first = int(row['tiles'], 16)
        words = [first + 32 * y + x + w * f for f in range(frames) for y in range(h) for x in range(w)]
    else:
        words = list(numbers(row['tiles']))
    if not row['map']:
        mask = 0xFFFFF
    pal = int(row['palette'], 16) if row['palette'] else None
    out = []
    for i, v in enumerate(words):
        if v is None:
            continue
        f, k = divmod(i, w * h)
        y, x = divmod(k, w) if row['order'] != 'columns' else reversed(divmod(k, h))
        out.append(((x + f * (w + 1)) * 16, y * 16, (v & mask) + add, bool(v & flips['h']), bool(v & flips['v']), pal))
    return out


def load(rom):
    if os.path.exists(TABLE):
        with open(TABLE, newline='', encoding='utf-8') as f:
            for r in csv.DictReader(f):
                yield r, cells(r, rom)
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'unused_game.py')):
        import unused_game
        yield from unused_game.pictures(rom)


def draw(picture, t, rom, palette='own'):
    w, h = max(c[0] for c in picture) + 16, max(c[1] for c in picture) + 16
    im = np.zeros((h, w, 3), np.uint8)
    im[:] = BACK
    for x, y, n, fh, fv, pal in picture:
        if n >= len(t):
            sys.exit(f'tile {n:X}: not in the ROMs')
        p = t[n][::-1 if fv else 1, ::-1 if fh else 1]
        c = np.array(GREY if palette == 'grey' else colours(rom, pal if palette == 'own' else palette), np.uint8)
        im[y:y + 16, x:x + 16][p > 0] = c[p][p > 0]
    return Image.fromarray(im)


def place(images, path):
    """[(title, image)] from left to right, then down"""
    pen = ImageDraw.Draw(Image.new('RGB', (1, 1)))
    x = y = 8
    line, spots, wide = 0, [], 0
    for title, im in images:
        w, h = max(im.width, int(pen.textlength(title)) + 1), im.height + 16
        if x > 8 and x + w > WIDTH:
            x, y, line = 8, y + line + 12, 0
        spots.append((x, y))
        x, line, wide = x + w + 16, max(line, h), max(wide, x + w + 8)
    page = Image.new('RGB', (wide, y + line + 8), PAPER)
    pen = ImageDraw.Draw(page)
    for (title, im), (x, y) in zip(images, spots):
        pen.text((x, y), title, fill=INK)
        page.paste(im, (x, y + 16))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    page.save(path)
    print(f'{path}: {page.width} x {page.height}, {len(images)} pictures')


def main():
    rom, t = program(), tiles()
    rows = list(load(rom))
    if not rows:
        sys.exit(f'{TABLE} is empty: one row for each unused picture, see the top of tools/unused_sheets.py')
    raw, colour = [], []
    for r, p in rows:
        used = sorted({c[2] for c in p})
        sheet = [((i % 16) * 16, i // 16 * 16, n, False, False, None) for i, n in enumerate(used)]
        raw.append((f'{r["name"]}  {used[0]:04X}-{used[-1]:04X}', draw(sheet, t, rom, 'grey')))
        tag = r['palette_tag']
        title = r['name'] + (f'  [{r["tag"]}]' if r['tag'] else '')
        if r['palette'] or any(c[5] is not None for c in p):
            title += f'  palette {r["palette"] or "of its map"}' + ('' if tag == 'C' else ' inferred' if tag == 'I' else ' guessed')
        else:
            title += '  palette unknown'
        colour.append((title, draw(p, t, rom)))
    place(raw, 'docs/pictures/unused_raw.png')
    place(colour, 'docs/pictures/unused_colour.png')


def palettes(name, text):
    rom, t = program(), tiles()
    picture = next((p for r, p in load(rom) if r['name'] == name), None) or sys.exit(f'{name}: not in {TABLE}')
    out, seen = [], set()
    for part in text.split(','):
        at, _, n = part.partition('*')
        for k in range(int(n or 1)):
            a = int(at, 16) + 32 * k
            if rom[a:a + 32] not in seen:                        # the same colours only once
                seen.add(rom[a:a + 32])
                out.append((f'{a:06X}', draw(picture, t, rom, a)))
    place(out, 'build/palettes_' + ''.join(c if c.isalnum() else '_' for c in name) + '.png')


if __name__ == '__main__':
    if len(sys.argv) == 1:
        main()
    elif len(sys.argv) == 4 and sys.argv[1] == 'palettes':
        palettes(*sys.argv[2:])
    else:
        sys.exit(__doc__)
