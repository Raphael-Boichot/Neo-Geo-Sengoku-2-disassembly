#!/usr/bin/env python3
"""Re-lay a contact sheet of equal cells with at most COLS cells per row (owner: 3 side by side at
most). Empty cells (one colour) are dropped; the order is kept (left to right, top to bottom).

Usage: regrid_sheet.py IN.png OUT.png W H [--cols N] [--rowblocks]
  W H: cell size in IN. --rowblocks: each row of IN starts a new block (rows that mean different
  cases, e.g. two variants); blocks are separated by a wider gap.
"""
import sys
import numpy as np
from PIL import Image

def main():
    a = sys.argv[1:]
    cols, blocks = 3, '--rowblocks' in a
    if blocks:
        a.remove('--rowblocks')
    if '--cols' in a:
        i = a.index('--cols'); cols = int(a[i + 1]); del a[i:i + 2]
    src, out, w, h = a[0], a[1], int(a[2]), int(a[3])
    im = Image.open(src).convert('RGB')
    groups = []
    for r in range(im.height // h):
        row = []
        for c in range(im.width // w):
            cell = im.crop((c * w, r * h, c * w + w, r * h + h))
            if np.asarray(cell).reshape(-1, 3).std(axis=0).max() > 0:
                row.append(cell)
        if blocks or not groups:
            groups.append(row)
        else:
            groups[-1].extend(row)
    gap, bgap = 4, 16
    rows = [g[i:i + cols] for g in groups for i in range(0, len(g), cols)]
    starts = {sum((len(g) + cols - 1) // cols for g in groups[:k]) for k in range(1, len(groups))}
    width = min(cols, max(len(g) for g in groups)) * (w + gap) - gap
    height = len(rows) * (h + gap) - gap + (bgap - gap) * len(starts)
    o = Image.new('RGB', (width, height), (255, 255, 255))
    y = 0
    for k, row in enumerate(rows):
        if k in starts:
            y += bgap - gap
        for j, cell in enumerate(row):
            o.paste(cell, (j * (w + gap), y))
        y += h + gap
    o.save(out)
    print(out, o.size, sum(len(g) for g in groups), 'cells')

if __name__ == '__main__':
    main()
