#!/usr/bin/env python3
"""Sheets of the C ROM sprite tiles, marking the tiles a set of MAME runs sent to the display.

Usage: tile_sheet.py OUT_PREFIX TILELOG [TILELOG ...]
       tile_sheet.py OUT_PREFIX --unreached LABELS_CSV [TILELOG ...]
  (--unreached: every tile is taken as logged except those of LABELS_CSV, first column, e.g.
  docs/unreached/unreached_labels.csv: updates the sheets from new runs without the old tile logs)
  ROMs from roms/mvs, in the order of game.json (graphics). Writes:
    OUT_PREFIX_unreached.png  only the tiles never logged, in ROM order, 32 tiles per row; every row
                              starts with a 4-pixel strip whose colour cycles every 8 rows; the tile
                              numbers of each row are in OUT_PREFIX_unreached.csv
    OUT_PREFIX_all.png        every tile, 32 per row (tile n at row n / 32): logged tiles dimmed and
                              tinted blue, never-logged tiles in full grey levels; blank tiles dark red
  Pixels are the 4-bit colour numbers as grey levels (palettes are not known for unreached tiles).
Tile format (NeoGeoDev wiki, Sprite graphics format; Red Blood Crom_to_png.m): per tile, 64 bytes in
each ROM of the pair; bytes 0-31 are the right half, 32-63 the left half; rows of 2 bytes in the odd
ROM (planes 0, 1) and 2 bytes in the even ROM (planes 2, 3); bit 0 is the leftmost pixel.
"""
import csv
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

# Tile numbers as the hardware sees them (MAME region :cslot1:sprites): compare once with a dump of the region before publishing a
# sheet. King of the Monsters 2 and Sengoku 2 have a hole at 24576-32767, because C1/C2 are cut in two around C3/C4.
MB = 0x100000



def layout():
    """game.json, graphics.sprites: [first tile, odd ROM, even ROM, start byte in each, bytes of each]; holes become None"""
    out, at = [], 0
    for first, odd, even, start, size in config.game('graphics', 'tile_sheet.py')['sprites']:
        first, start, size = (config.number(v) for v in (first, start, size))
        if first * 64 > at:
            out.append((None, 0, first * 64 - at))
        out.append((('roms/mvs/' + odd, 'roms/mvs/' + even), start, size))
        at = first * 64 + size
    return out


LAYOUT = layout()
PER_ROW = 32


def decode(odd, even):
    o = np.frombuffer(odd, np.uint8).reshape(-1, 2, 16, 2)     # tile, half (0 right, 1 left), row, plane
    e = np.frombuffer(even, np.uint8).reshape(-1, 2, 16, 2)
    planes = np.stack([o[..., 0], o[..., 1], e[..., 0], e[..., 1]], -1)   # tile, half, row, plane(4)
    bits = (planes[..., None] >> np.arange(8)) & 1                       # tile, half, row, plane, x
    val = (bits * (1 << np.arange(4))[:, None]).sum(-2).astype(np.uint8)  # tile, half, row, x
    return np.concatenate([val[:, 1], val[:, 0]], axis=2)               # tile, 16 rows, 16 px (left|right)


def sheet(tiles, per_row=PER_ROW):
    n = len(tiles)
    rows = (n + per_row - 1) // per_row
    pad = np.zeros((rows * per_row - n, 16, 16), np.uint8)
    t = np.concatenate([tiles, pad]).reshape(rows, per_row, 16, 16)
    return t.transpose(0, 2, 1, 3).reshape(rows * 16, per_row * 16)


def main():
    prefix, logs = sys.argv[1], sys.argv[2:]
    parts = []
    for pair, start, length in LAYOUT:
        if pair is None:
            parts.append(np.zeros((length // 64, 16, 16), np.uint8))
        else:
            parts.append(decode(open(pair[0], 'rb').read()[start:start + length],
                                open(pair[1], 'rb').read()[start:start + length]))
    tiles = np.concatenate(parts)
    seen = set()
    n = len(tiles)
    if logs and logs[0] == '--unreached':
        keep = {int(r[0], 16) for r in list(csv.reader(open(logs[1])))[1:]}
        seen = set(range(n)) - keep
        logs = logs[2:]
    for log in logs:
        for line in open(log):
            seen.add(int(line.split(',')[0], 16))
    n = len(tiles)
    blank = tiles.reshape(n, -1).max(1) == 0
    reached = np.array([i in seen for i in range(n)])
    grey = (tiles.astype(np.uint16) * 17).astype(np.uint8)
    # overview
    g = sheet(grey)
    r = np.repeat(np.repeat(reached.astype(np.uint8), 1)[:, None, None], 1, 0)
    mask_r = sheet(np.broadcast_to(reached[:, None, None], (n, 16, 16)).astype(np.uint8)) == 1
    mask_b = sheet(np.broadcast_to(blank[:, None, None], (n, 16, 16)).astype(np.uint8)) == 1
    rgb = np.stack([g, g, g], -1)
    rgb[mask_r] = (np.stack([g, g, g], -1)[mask_r] * np.array([0.15, 0.2, 0.45]) + np.array([0, 10, 60])).astype(np.uint8)
    rgb[mask_b & ~mask_r] = (90, 0, 0)
    Image.fromarray(rgb).save(f'{prefix}_all.png')
    # unreached only (blank tiles left out)
    idx = [i for i in range(n) if not reached[i] and not blank[i]]
    u = sheet(grey[idx]) if idx else np.zeros((16, PER_ROW * 16), np.uint8)
    strip = np.zeros((u.shape[0], 4, 3), np.uint8)
    for row in range(u.shape[0] // 16):
        strip[row * 16:(row + 1) * 16] = (200, 60, 60) if (row // 8) % 2 == 0 else (60, 120, 200)
    Image.fromarray(np.concatenate([strip, np.stack([u, u, u], -1)], 1)).save(f'{prefix}_unreached.png')
    with open(f'{prefix}_unreached.csv', 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['row', 'first_tile', 'last_tile', 'tiles'])
        for row in range(0, len(idx), PER_ROW):
            part = idx[row:row + PER_ROW]
            w.writerow([row // PER_ROW, f'{part[0]:05X}', f'{part[-1]:05X}', ' '.join(f'{i:05X}' for i in part)])
    print(f'tiles {n}, blank {int(blank.sum())}, logged {int(reached.sum())}, '
          f'never logged (not blank) {len(idx)}')


if __name__ == '__main__':
    main()
