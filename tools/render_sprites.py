"""Draw the whole sprite set of a VRAM dump (VIEW_VRAM in tools/mame_viewer.lua: words $0000-$85FF
then the 8 KB palette RAM) on the 512x512 sprite plane, off-screen parts included, unshrunk.
SCB1 (2 words per tile: tile low 16 bits; palette, tile bits 16-19, auto-animation, flips), SCB3
(Y = 496 - bits 15-7, sticky bit 6, height bits 5-0), SCB4 (X = bits 15-7); a sticky sprite takes
Y and height from the one before it and X + 16. Unreached tiles (CSV of tile_sheet.py) are framed in
red; the visible 320x224 screen is outlined in white and centred on the plane (sprites wrap round).
Usage: render_sprites.py DUMP.vram OUT.png [--unreached CSV]"""
import sys
import csv
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, 'tools')
import tile_sheet as T
from render_picture import colours


def main():
    a = sys.argv[1:]
    raw = open(a[0], 'rb').read()
    v = np.frombuffer(raw[:0x8600 * 2], '>u2')
    open('/tmp/_pal.bin', 'wb').write(raw[0x8600 * 2:])
    pal = colours('/tmp/_pal.bin')
    unreached = set()
    if len(a) > 3 and a[2] == '--unreached':
        for r in list(csv.reader(open(a[3])))[1:]:
            unreached |= {int(x, 16) for x in r[3].split()}
    parts = []
    for pair, start, length in T.LAYOUT:
        if pair is None: parts.append(np.zeros((length // 64, 16, 16), np.uint8))
        else: parts.append(T.decode(open(pair[0], 'rb').read()[start:start + length], open(pair[1], 'rb').read()[start:start + length]))
    tiles = np.concatenate(parts)
    im = np.zeros((512, 512, 3), np.uint8); im[:] = (40, 40, 48)
    marks = []
    x = y = h = 0
    for i in range(1, 381):
        s3, s4 = int(v[0x8200 + i]), int(v[0x8400 + i])
        if s3 & 0x40:
            x = (x + 16) & 0x1FF
        else:
            y = (496 - (s3 >> 7)) & 0x1FF; h = s3 & 0x3F; x = (s4 >> 7) & 0x1FF
        for j in range(min(h, 32)):
            e, o = int(v[i * 64 + 2 * j]), int(v[i * 64 + 2 * j + 1])
            t = e | ((o & 0xF0) << 12)
            if t == 0 or t >= len(tiles): continue
            px = tiles[t]
            if o & 1: px = px[:, ::-1]
            if o & 2: px = px[::-1, :]
            p = pal[(o >> 8) & 0xFF]
            ty = (y + 16 * j) & 0x1FF
            for r in range(16):
                row = px[r]; yy = (ty + r) & 0x1FF
                for c in range(16):
                    if row[c]: im[yy, (x + c) & 0x1FF] = p[row[c]]
            if t in unreached: marks.append(((x) & 0x1FF, ty))
    # centre the visible screen on the 512x512 plane (sprites wrap around), then crop to what is drawn
    dx, dy = (512 - 320) // 2, (512 - 224) // 2
    im = np.roll(im, (dy, dx), (0, 1))
    drawn = np.any(im != (40, 40, 48), 2)
    ys, xs = np.where(drawn)
    x0, x1 = min(xs.min(), dx) - 4, max(xs.max(), dx + 319) + 5
    y0, y1 = min(ys.min(), dy) - 4, max(ys.max(), dy + 223) + 5
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, 512), min(y1, 512)
    img = Image.fromarray(im); d = ImageDraw.Draw(img)
    d.rectangle((dx, dy, dx + 319, dy + 223), outline=(255, 255, 255))
    for mx, my in marks:
        mx, my = (mx + dx) & 0x1FF, (my + dy) & 0x1FF
        d.rectangle((mx, my, mx + 15, my + 15), outline=(255, 0, 0))
    img.crop((x0, y0, x1, y1)).save(a[1])
    print(len(marks), 'unreached tiles framed')


if __name__ == '__main__':
    main()
