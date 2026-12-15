#!/usr/bin/env python3
"""Make a 2x2 panel of 4 frames from a contact sheet of equal cells (owner: 4 frames, never a black
screen). Cells that are almost black (under 4 % of pixels brighter than 40) are dropped, then
near-duplicates of the previous kept cell; 4 cells are taken evenly from what is left, in order.

Usage: pick_panel.py IN.png OUT.png W H [--rowblocks] [--pick i,j,k,l]
  W H: cell size in IN. --rowblocks: take frames from every row of IN in turn (rows that mean
  different cases). --pick: indices among the kept cells instead of the even choice.
"""
import sys
import numpy as np
from PIL import Image

def lit(c):
    a = np.asarray(c.convert('L'))
    return (a > 40).mean()

def main():
    a = sys.argv[1:]
    blocks = '--rowblocks' in a
    if blocks:
        a.remove('--rowblocks')
    pick = None
    if '--pick' in a:
        i = a.index('--pick'); pick = [int(x) for x in a[i + 1].split(',')]; del a[i:i + 2]
    src, out, w, h = a[0], a[1], int(a[2]), int(a[3])
    im = Image.open(src).convert('RGB')
    rows = []
    for r in range(im.height // h):
        kept, prev = [], None
        for c in range(im.width // w):
            cell = im.crop((c * w, r * h, c * w + w, r * h + h))
            if lit(cell) < 0.04:
                continue
            arr = np.asarray(cell).astype(int)
            if prev is not None and np.abs(arr - prev).mean() < 6:
                continue
            kept.append(cell); prev = arr
        rows.append(kept)
    if blocks:
        n = len([r for r in rows if r])
        share = [4 // n + (1 if k < 4 % n else 0) for k in range(n)]
        cells = []
        for r, s in zip([r for r in rows if r], share):
            cells += [r[round(k * (len(r) - 1) / max(1, s - 1))] for k in range(s)] if s > 1 else [r[len(r) // 2]]
    else:
        allc = [c for r in rows for c in r]
        if pick:
            cells = [allc[k] for k in pick]
        else:
            cells = [allc[round(k * (len(allc) - 1) / 3)] for k in range(4)] if len(allc) >= 4 else allc
    gap = 4
    o = Image.new('RGB', (2 * w + gap, 2 * h + gap), (255, 255, 255))
    for k, c in enumerate(cells[:4]):
        o.paste(c, ((k % 2) * (w + gap), (k // 2) * (h + gap)))
    o.save(out)
    print(out, len([c for r in rows for c in r]), 'kept cells')

if __name__ == '__main__':
    main()
