#!/usr/bin/env python3
"""Work-RAM access database of the P ROM, from the generated source (src/*.s).

Usage: ram_access.py SRC.s OUT_access.csv OUT_map.csv

Every instruction whose operand names a work-RAM address ($100000-$10FFFF: `ram_XXXXXX`, a name
from symbols/ram.csv or symbols/bios/ram.csv, absolute or a5-relative) gives one row:
  addr, size (b/w/l), kind, pc, routine, instruction
kind: R read, W write, RW read-modify-write, P address taken (lea / pea / move of #address).
Accesses through an address register (d16(aN), (aN)+ ...) are not seen: they are the task and
object blocks, counted apart by the struct work.

The map has one row per address: first / last access size, counts of R / W / RW / P, the number
of routines, the first writer and first reader, and the name if there is one.
"""
import collections
import csv
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import symbols as S  # noqa: E402

READ_ONLY = {'tst', 'cmp', 'cmpi', 'cmpa', 'btst', 'chk'}
WRITE_ONLY = {'clr', 'move', 'movea', 'moveq', 'movem', 'st', 'sf', 'seq', 'sne', 'scc', 'scs',
              'smi', 'spl', 'shi', 'sls', 'sge', 'slt', 'sgt', 'sle', 'svc', 'svs', 'scs'}
RMW_DEST = {'add', 'adda', 'addi', 'addq', 'addx', 'sub', 'suba', 'subi', 'subq', 'subx', 'and',
            'andi', 'or', 'ori', 'eor', 'eori', 'neg', 'negx', 'not', 'bset', 'bclr', 'bchg',
            'asl', 'asr', 'lsl', 'lsr', 'rol', 'ror', 'roxl', 'roxr', 'abcd', 'sbcd', 'nbcd'}
ADDR_TAKEN = {'lea', 'pea'}


def build_names():
    names = {}
    for table in (S.RAM, S.load('bios/ram.csv')):
        for a, n in table.items():
            names[n] = a
    return names


def split_operands(ops):
    """Split '(ram_1-A5_BASE,a5),d0' at the top-level comma."""
    out, depth, cur = [], 0, ''
    for ch in ops:
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur)
            cur = ''
        else:
            cur += ch
    out.append(cur)
    return [o.strip() for o in out if o.strip()]


def main():
    src, out_acc, out_map = sys.argv[1:4]
    names = build_names()
    sym = re.compile(r'\b(ram_[0-9A-F]{6}|' + '|'.join(re.escape(n) for n in sorted(names, key=len, reverse=True)) + r')\b') \
        if names else re.compile(r'\b(ram_[0-9A-F]{6})\b')
    rows = []
    routine = '?'
    files = [src] if src.endswith('.s') else [os.path.join(src, f) for f in sorted(os.listdir(src)) if f.endswith('.s')]
    for line in (x for f in files for x in open(f)):
        if re.match(r'^(sub_|loc_|ent_|spawn_)?[A-Za-z_][\w]*:', line) and not line.startswith('\t'):
            lab = line.split(':')[0]
            if lab.startswith('sub_') or not lab.startswith(('loc_', 'dat_')):
                routine = lab
            continue
        if not line.startswith('\t') or '|' not in line:
            continue
        body, _, pc = line.partition('|')
        pc = pc.strip().split()[0] if pc.strip() else ''
        parts = body.strip().split(None, 1)
        if len(parts) < 2 or parts[0].startswith('.') or parts[0].startswith('dc'):
            continue
        mnem, ops = parts
        base, _, size = mnem.partition('.')
        size = size[:1] or '?'
        opl = split_operands(ops)
        for i, op in enumerate(opl):
            for m in sym.finditer(op):
                n = m.group(1)
                addr = int(n[4:], 16) if n.startswith('ram_') else names[n]
                if not 0x100000 <= addr <= 0x10FFFF:
                    continue
                if op.startswith('#'):
                    kind = 'P'
                elif base in ADDR_TAKEN:
                    kind = 'P'
                elif base in READ_ONLY:
                    kind = 'R'
                elif len(opl) == 1:
                    kind = 'RW' if base in RMW_DEST else ('W' if base in WRITE_ONLY else 'R')
                elif i == 0:
                    kind = 'R'
                else:
                    kind = 'RW' if base in RMW_DEST else ('W' if base in WRITE_ONLY else 'R')
                rows.append((addr, size, kind, pc, routine, body.strip()))
    with open(out_acc, 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['addr', 'size', 'kind', 'pc', 'routine', 'instruction'])
        for r in sorted(rows):
            w.writerow(['%06X' % r[0]] + list(r[1:]))
    by = collections.defaultdict(list)
    for r in rows:
        by[r[0]].append(r)
    rev = {a: n for n, a in names.items()}
    with open(out_map, 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['addr', 'name', 'sizes', 'R', 'W', 'RW', 'P', 'routines', 'first_writer', 'first_reader'])
        for a in sorted(by):
            rs = by[a]
            c = collections.Counter(r[2] for r in rs)
            sizes = ''.join(sorted(set(r[1] for r in rs)))
            wr = next((r[4] for r in rs if r[2] in ('W', 'RW')), '')
            rd = next((r[4] for r in rs if r[2] in ('R', 'RW')), '')
            w.writerow(['%06X' % a, rev.get(a, ''), sizes, c['R'], c['W'], c['RW'], c['P'],
                        len(set(r[4] for r in rs)), wr, rd])
    print(f'{len(rows)} accesses, {len(by)} addresses')


if __name__ == '__main__':
    main()
