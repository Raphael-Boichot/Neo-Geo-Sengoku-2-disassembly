#!/usr/bin/env python3
"""Choose the N most detailed frames among MAME snapshots and merge them (owner rules: frames at
full 320x224, at most 3 side by side, never a black frame; when choosing between captures, take the
one that shows the most tiles and colours).

Score of a frame: distinct 8x8 tiles on screen x 1000 + distinct colours (a blank, faded or
one-colour screen has few distinct tiles). A frame under 4 % lit or with fewer than 60 distinct tiles
is never taken; a frame too close to one already taken (mean square difference at
40x28 under SIM) is skipped. Kept frames come out in input order. Layout: 2x2 for 4 frames,
otherwise 3 per row (tools/merge_shots.py).

Usage: best_frames.py OUT.png N [--sim 400] [--nonum] FRAME.png ...
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image


def score(path):
    a = np.asarray(Image.open(path).convert('RGB'))
    lit = a.max(2) > 40
    h, w = lit.shape
    t = a[:h - h % 8, :w - w % 8].reshape(h // 8, 8, w // 8, 8, 3).transpose(0, 2, 1, 3, 4)
    tiles = len({b.tobytes() for b in t.reshape(-1, 192)})
    cols = len(np.unique(a.reshape(-1, 3).astype(np.int32) @ np.array([65536, 256, 1])))
    return int(tiles) * 1000 + cols, lit.mean() if tiles >= 60 else 0.0


def small(path):
    return np.asarray(Image.open(path).convert('RGB').resize((40, 28), Image.BILINEAR), dtype=np.int32)


def main():
    a = sys.argv[1:]
    sim = 400
    if '--sim' in a:
        i = a.index('--sim'); sim = float(a[i + 1]); del a[i:i + 2]
    nonum = '--nonum' in a
    if nonum:
        a.remove('--nonum')
    out, n, frames = a[0], int(a[1]), a[2:]
    ranked = []
    for f in frames:
        s, lit = score(f)
        if lit >= 0.04:
            ranked.append((s, f))
    ranked.sort(reverse=True)
    taken, thumbs = [], []
    for s, f in ranked:
        t = small(f)
        if any(((t - u) ** 2).mean() < sim for u in thumbs):
            continue
        taken.append(f); thumbs.append(t)
        if len(taken) == n:
            break
    taken.sort(key=frames.index)
    cols = 2 if len(taken) == 4 else 3
    cmd = [sys.executable, os.path.join(os.path.dirname(__file__), 'merge_shots.py'), out, '--cols', str(cols)]
    if nonum:
        cmd.append('--nonum')
    subprocess.run(cmd + taken, check=True)
    for f in taken:
        print(f)


if __name__ == '__main__':
    main()
