"""Draw background pictures from the P ROM, as BgLayer_LoadPicture ($0045B4) writes them: picture N
is 640 bytes at $056A30 + 640*N, 20 columns of 16 words, column by column; a word holds the tile
(bits 0-13, + $8000; 0 = empty) and the flips (bits 14-15 -> attribute bits 0-1); the palette of a
tile is the byte at $040582 + (word & $3FFF). Colours come from a palette RAM dump (PALDUMP in
tools/mame_bglog.lua). Unreached tiles (CSV from tile_sheet.py) can be framed in red.
Usage: render_picture.py PALETTE.bin OUT_PREFIX [--unreached CSV] N [N ...] (hex picture numbers)"""
import sys
import csv
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, 'tools')
import gen_source as G
import tile_sheet as T

PIC, PALIDX = 0x056A30, 0x040582


def colours(path):
    w = np.frombuffer(open(path, 'rb').read(), '>u2').astype(np.int32)
    r = ((w >> 8) & 0xF) << 1 | ((w >> 14) & 1)
    g = ((w >> 4) & 0xF) << 1 | ((w >> 13) & 1)
    b = (w & 0xF) << 1 | ((w >> 12) & 1)
    rgb = np.stack([r, g, b], -1) * 255 // 31
    dark = (w >> 15) & 1
    rgb = np.where(dark[:, None] == 1, rgb * 7 // 8, rgb)       # the dark bit dims slightly
    return rgb.reshape(256, 16, 3).astype(np.uint8)


def main():
    a = sys.argv[1:]
    pal_path, prefix = a[0], a[1]
    a = a[2:]
    unreached = set()
    if a and a[0] == '--unreached':
        for r in list(csv.reader(open(a[1])))[1:]:
            unreached |= {int(x, 16) for x in r[3].split()}
        a = a[2:]
    rom = G.swap(open('roms/mvs/040-p1.p1', 'rb').read())
    pal = colours(pal_path)
    c1, c2 = open('roms/mvs/040-c1.c1', 'rb').read(), open('roms/mvs/040-c2.c2', 'rb').read()
    for n in [int(x, 16) for x in a]:
        im = np.zeros((256, 320, 3), np.uint8)
        im[:] = pal[0][0]
        marks = []
        for col in range(20):
            for row in range(16):
                w = int.from_bytes(rom[PIC + 640 * n + 2 * (16 * col + row):][:2], 'big')
                t = w & 0x3FFF
                if t == 0:
                    continue
                tile = t + 0x8000
                off = 0x100000 + (tile - 0x8000) * 64
                px = T.decode(c1[off:off + 64], c2[off:off + 64])[0]
                if w & 0x4000: px = px[:, ::-1]
                if w & 0x8000: px = px[::-1, :]
                p = pal[rom[PALIDX + t]]
                blk = im[16 * row:16 * row + 16, 16 * col:16 * col + 16]
                blk[px != 0] = p[px[px != 0]]
                if tile in unreached:
                    marks.append((16 * col, 16 * row))
        img = Image.fromarray(im)
        d = ImageDraw.Draw(img)
        for x, y in marks:
            d.rectangle((x, y, x + 15, y + 15), outline=(255, 0, 0))
        img.save('%s_%02X.png' % (prefix, n))
        print('%02X: %d unreached tiles framed' % (n, len(marks)))


if __name__ == '__main__':
    main()
