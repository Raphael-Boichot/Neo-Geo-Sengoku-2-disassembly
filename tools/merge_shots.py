#!/usr/bin/env python3
"""Merge screenshots into one picture for the docs: at most COLS per row (default 3, owner), each with
its step number in the top-left corner.

Usage: merge_shots.py OUT.png [--cols N] [--nonum] IN.png [IN.png ...]
"""
import sys
from PIL import Image, ImageDraw

def main():
    a = sys.argv[1:]
    out, cols, num = a.pop(0), 3, True
    if '--cols' in a:
        i = a.index('--cols'); cols = int(a[i + 1]); del a[i:i + 2]
    if '--nonum' in a:
        a.remove('--nonum'); num = False
    ims = [Image.open(f).convert('RGB') for f in a]
    w, h = max(i.width for i in ims), max(i.height for i in ims)
    cols = min(cols, len(ims)); rows = (len(ims) + cols - 1) // cols
    gap = 4
    o = Image.new('RGB', (cols * w + (cols - 1) * gap, rows * h + (rows - 1) * gap), (255, 255, 255))
    d = ImageDraw.Draw(o)
    for k, im in enumerate(ims):
        x, y = (k % cols) * (w + gap), (k // cols) * (h + gap)
        o.paste(im, (x, y))
        if num:
            d.rectangle([x, y, x + 17, y + 13], fill=(255, 255, 255))
            d.text((x + 5, y + 1), str(k + 1), fill=(0, 0, 0))
    o.save(out)

if __name__ == '__main__':
    main()
