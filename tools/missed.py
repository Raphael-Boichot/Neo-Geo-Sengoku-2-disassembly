#!/usr/bin/env python3
"""Code that ran in MAME but is not in the static trace: one line per run of executed addresses.

Usage: missed.py <build/prom.mame> [coverage_dir]   (prints the first address of each run, to check and add
as `entry` lines in tools/hints.txt with the reason)
"""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config            # noqa: E402
import gen_source as G  # noqa: E402
import trace as T       # noqa: E402

rom = G.swap(open(sys.argv[1], 'rb').read())
cov = sys.argv[2] if len(sys.argv) > 2 else 'coverage'
t = T.trace(rom, T.load_hints(config.HINTS))
ran = set()
for f in glob.glob(os.path.join(cov, '*.txt')):
    ran |= {int(x, 16) for x in open(f).read().split()}
out = sorted(a for a in ran if a < T.SIZE and a not in t.insn)
runs, start, prev = [], None, None
for a in out:
    if start is None or a - prev > 16:
        if start is not None:
            runs.append((start, prev))
        start = a
    prev = a
if start is not None:
    runs.append((start, prev))
for s, e in runs:
    own = t.owner[s]
    where = f'inside the instruction at {own:06X}' if own is not None else 'untraced bytes'
    n = sum(1 for a in out if s <= a <= e)
    print(f'{s:06X}-{e:06X} {n:4d} addresses, {where}')
