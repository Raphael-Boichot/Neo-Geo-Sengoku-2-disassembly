#!/usr/bin/env python3
"""Measured counts behind the level table (README / ROADMAP).

Usage: stats.py <build/prom.mame> [src_dir] [coverage_dir]
"""
import collections
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config            # noqa: E402
import gen_source as G  # noqa: E402
import trace as T       # noqa: E402

rom = G.swap(open(sys.argv[1], 'rb').read())
SRC_DIR = sys.argv[2] if len(sys.argv) > 2 else 'src'
COV_DIR = sys.argv[3] if len(sys.argv) > 3 else 'coverage'
t = T.trace(rom, T.load_hints(config.HINTS))
kinds, _ = T.summary(rom, t)

print('L1 bytes: code %d, data %d, free %d' % tuple(kinds.count(k) for k in 'CDF'))
spec = collections.Counter(k for _, k in t.speculative)
print(f'   instructions {len(t.insn)}, tables {len(t.tables)}, state routines (state_field) {len(t.state_ptrs)}, '
      f'speculative entries {len(t.speculative)} ({", ".join(f"{k} {n}" for k, n in sorted(spec.items()))}), '
      f'conflicts {len(t.conflicts)}')
comp = [a for a, i in t.insn.items() if i.mnemonic in ('jmp', 'jsr') and re.search(r'\(a\d|\(pc, d', i.op_str)]
how = collections.Counter(t.resolved.get(a, 'unresolved') for a in comp)
print(f'L2 computed jmp/jsr {len(comp)}: ' + ', '.join(f'{k} {n}' for k, n in sorted(how.items())))
print('   unresolved: ' + ' '.join(f'{a:06X}' for a in sorted(a for a in comp if a not in t.resolved)))

ran = set()
for f in glob.glob(os.path.join(COV_DIR, '*.txt')):
    ran |= {int(x, 16) for x in open(f).read().split()}
if ran:
    starts = set(t.insn)
    outside = sorted(a for a in ran if a < T.SIZE and a not in starts)
    print(f'L2 observed: {len(ran & starts)} of {len(starts)} traced instructions ran '
          f'({100 * len(ran & starts) / len(starts):.1f} %) in {len(glob.glob(os.path.join(COV_DIR, "*.txt")))} runs; '
          f'{len(outside)} executed addresses outside the static trace')
    sroots = {a for a, _ in t.speculative}
    print(f'   speculative entries that ran: {len(sroots & ran)} of {len(sroots)}')

if os.path.isdir(SRC_DIR):
    src = '\n'.join(open(os.path.join(SRC_DIR, f)).read() for f in sorted(os.listdir(SRC_DIR)) if f.endswith('.s'))
    labels = re.findall(r'^(\w+):', src, re.M)
    auto = [n for n in labels if re.match(r'(loc|sub|dat|tbl)_[0-9A-F]{6}$', n)]
    print(f'L3 labels {len(labels)}: named {len(labels) - len(auto)}, automatic {len(auto)}')
    raw = len(re.findall(r'^\tdc\.w\t.*\| [0-9A-F]{6}: ', src, re.M))
    print(f'L0 instructions kept as raw words: {raw}')
