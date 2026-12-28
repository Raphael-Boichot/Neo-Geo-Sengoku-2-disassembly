#!/usr/bin/env python3
"""Graphics ROMs as PNG tile sheets that can be edited, and back to the same ROM files.

Usage: gfx.py extract ROM_DIR OUT_DIR   (the fix and sprite ROMs of game.json -> fix.png, sprites_0000.png ...)
       gfx.py build   IN_DIR OUT_DIR    (the PNG files -> the five ROM files)

The PNG files are indexed, 16 grey levels: the index is the 4-bit colour number of the pixel. Keep them indexed when editing.
  fix.png             4,096 tiles of 8 x 8 pixels, 32 per row (S1)
  sprites_XXXX.png    4,096 tiles of 16 x 16 pixels each, 32 per row; XXXX is the hexadecimal number of the first tile, as the
                      sprite hardware counts them (numbers $6000 to $7FFF do not exist on this board)
Formats: NeoGeoDev wiki. Fix tile: 32 bytes, 4 columns of 2 pixels stored in the order 2, 3, 0, 1, low nibble on the left.
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config  # noqa: E402
from tile_sheet import decode, sheet  # noqa: E402

MB = 0x100000
GRAPHICS = config.game('graphics', 'gfx.py')
FIX = GRAPHICS['fix']
# first tile, ROM pair, start byte in each ROM of the pair, tiles
BANKS = [(config.number(f), (odd, even), config.number(start), config.number(size) // 64) for f, odd, even, start, size in GRAPHICS['sprites']]
PER_PNG = 0x1000
COLUMNS = (2, 3, 0, 1)


def rom(folder, part):
    return os.path.join(folder, part)


def read(folder, part):
    with open(rom(folder, part), 'rb') as f:
        return f.read()


def save(path, pixels):
    im = Image.fromarray(pixels, 'P')
    im.putpalette([v * 17 for v in range(16) for _ in range(3)])
    im.save(path)


def load(path, size):
    im = Image.open(path)
    if im.mode != 'P':
        sys.exit(f'{path}: mode {im.mode}, expected an indexed PNG')
    a = np.array(im)
    if a.max() > 15:
        sys.exit(f'{path}: colour index {a.max()}, the limit is 15')
    h, w = a.shape
    return a.reshape(h // size, size, w // size, size).transpose(0, 2, 1, 3).reshape(-1, size, size)


def fix_decode(data):
    d = np.frombuffer(data, np.uint8).reshape(-1, 4, 8)[:, COLUMNS, :].transpose(0, 2, 1)   # tile, row, column
    return np.stack([d & 15, d >> 4], -1).reshape(-1, 8, 8)


def fix_encode(tiles):
    d = (tiles[:, :, 0::2] | tiles[:, :, 1::2] << 4).transpose(0, 2, 1)                     # tile, column, row
    return d[:, COLUMNS, :].astype(np.uint8).tobytes()


def sprite_encode(tiles):
    half = np.stack([tiles[:, :, 8:], tiles[:, :, :8]], 1)                                  # tile, half (0 right), row, x
    planes = [(((half >> p) & 1) << np.arange(8)).sum(-1).astype(np.uint8) for p in range(4)]
    return np.stack(planes[:2], -1).tobytes(), np.stack(planes[2:], -1).tobytes()


def extract(src, out):
    os.makedirs(out, exist_ok=True)
    save(f'{out}/fix.png', fix_sheet(fix_decode(read(src, FIX))))
    for first, pair, start, count in BANKS:
        t = decode(*(read(src, p)[start:start + count * 64] for p in pair))
        for i in range(0, count, PER_PNG):
            save(f'{out}/sprites_{first + i:04X}.png', sheet(t[i:i + PER_PNG]))


def fix_sheet(tiles):
    return tiles.reshape(-1, 32, 8, 8).transpose(0, 2, 1, 3).reshape(-1, 256)


def build(src, out):
    os.makedirs(out, exist_ok=True)
    parts = {FIX: fix_encode(load(f'{src}/fix.png', 8))}
    parts.update({p: b'' for _, pair, _, _ in BANKS for p in pair})
    for first, pair, _, count in BANKS:
        for i in range(0, count, PER_PNG):
            for p, data in zip(pair, sprite_encode(load(f'{src}/sprites_{first + i:04X}.png', 16))):
                parts[p] += data
    for p, data in parts.items():
        with open(rom(out, p), 'wb') as f:
            f.write(data)


if __name__ == '__main__':
    if len(sys.argv) != 4 or sys.argv[1] not in ('extract', 'build'):
        sys.exit(__doc__)
    {'extract': extract, 'build': build}[sys.argv[1]](sys.argv[2], sys.argv[3])
