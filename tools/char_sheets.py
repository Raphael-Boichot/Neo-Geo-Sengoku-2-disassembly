#!/usr/bin/env python3
"""One contact sheet per character code from the object viewer snapshots (tools/mame_viewer.lua,
VIEW_CODE=CC VIEW_GALLERY=n: codeCC_subSS.png, one still frame per sub-action, ACT SUB printed on it).
Frames at full 320x224, 3 per row (tools/merge_shots.py --nonum); a frame whose picture area (above the
viewer text, rows 0-139) is one colour is left out (nothing drawn). The name of each code comes from
docs/characters/CC_Name.png.

Usage: char_sheets.py BUILD_PLAY_DIR    (reads vs_CC/ folders, writes docs/characters/sheets/CC_Name.png)
"""
import glob
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def drawn(path):
    a = np.asarray(Image.open(path).convert('RGB'))[:140]
    return len(np.unique(a.reshape(-1, 3), axis=0)) > 1


def main():
    play = sys.argv[1]
    names = {os.path.basename(p)[:2]: os.path.basename(p)[:-4]
             for p in glob.glob(os.path.join(ROOT, 'docs', 'characters', '??_*.png'))}
    out_dir = os.path.join(ROOT, 'docs', 'characters', 'sheets')
    os.makedirs(out_dir, exist_ok=True)
    for d in sorted(glob.glob(os.path.join(play, 'vs_??'))):
        cc = d[-2:]
        frames = [f for f in sorted(glob.glob(os.path.join(d, 'code%s_sub??.png' % cc))) if drawn(f)]
        if not frames or cc not in names:
            print(cc, 'skipped', len(frames))
            continue
        out = os.path.join(out_dir, names[cc] + '.png')
        subprocess.run([sys.executable, os.path.join(HERE, 'merge_shots.py'), out, '--cols', '3', '--nonum'] + frames,
                       check=True)
        print(cc, names[cc], len(frames))


if __name__ == '__main__':
    main()
