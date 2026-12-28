#!/usr/bin/env python3
"""Routines shared by several disassembled games: every pair at once, and two levels of likeness.

Usage: shared_code.py GAME=FOLDER GAME=FOLDER [...]        FOLDER holds src/*.s; TOP=n lists the n longest blocks of a pair (default 12)

exact   the same instructions with addresses and labels masked (10 in a row)
loose   the same instructions with registers and numbers masked too (16 in a row): rewritten copies

A pair is a lead: read both routines before carrying a name over
"""
import glob
import itertools
import os
import re
import sys


def load(repo):
    out, label = [], ''
    for f in sorted(glob.glob(repo + '/src/*.s')):
        for line in open(f, errors='replace'):
            m = re.match(r'^([A-Za-z_]\w*):', line)
            if m:
                label, line = m.group(1), line[m.end():]
            code, _, com = line.partition('|')
            code = '' if code.lstrip().startswith('*') else code.strip()
            if not code or code[0] in '*#/':
                continue
            op, _, args = code.partition('\t') if '\t' in code else code.partition(' ')
            if op.startswith(('dc.', '.', 'ds.')):
                if op != '.include': out.append((None, None, label, None))
                continue
            am = re.match(r'\s*([0-9A-F]{6})\b', com)
            a = re.sub(r'\b(?!(?:[ad][0-7]|sp|pc|sr|ccr|usp)\b)[A-Za-z_]\w*', 'X', args)
            a = re.sub(r'\((?:X-X|[^(),]+),(a[0-6])\)', r'D(\1)', a); a = re.sub(r'(?:-?0x[0-9A-F]+|-?\d+|X-X)\((a[56])\)', r'D(\1)', a)     # same field, written with or without a name
            x = op + ' ' + re.sub(r'(?:0x|\$)[0-9a-fA-F]{5,}', 'X', a)
            y = re.sub(r'\b([ad])[0-7]\b', r'\1', a); y = re.sub(r'X(?:-X)+', 'X', y).replace('D(', 'N('); y = re.sub(r'-?(?:0x|\$)?\b[0-9][0-9a-fA-F]*\b|\bX\b', 'N', y)
            y = re.sub(r'\(N,a\)|N\(a\)|\(N\)\.[lw]|\bN\.[lw]\b', 'M', y)
            out.append((x, re.sub(r'^(b\w\w|bra|bsr|db\w+)\.[bswl]', r'\1', op) + ' ' + y, label, am.group(1) if am else '?'))
    return out

def grams(code, n, k, need):
    g = {}
    for i in range(len(code) - n + 1):
        w = tuple(c[k] for c in code[i:i + n])
        if None not in w and len(set(w)) >= need: g.setdefault(w, []).append(i)
    return g

def main():
    if len(sys.argv) < 3 or not all('=' in a for a in sys.argv[1:]):
        sys.exit(__doc__)
    games = dict(a.split('=', 1) for a in sys.argv[1:])
    code = {g: load(d) for g, d in games.items()}
    print({g: sum(c[0] is not None for c in v) for g, v in code.items()})
    for k, n, need, name in ((0, 10, 6, 'exact'), (1, 16, 9, 'loose')):
        G = {g: grams(c, n, k, need) for g, c in code.items()}
        print('\n==', name, n)
        for a, b in itertools.combinations(games, 2):
            seen, blocks = set(), []
            for w in sorted(G[a].keys() & G[b].keys(), key=lambda w: G[a][w][0]):
                if len(G[a][w]) > 4 or len(G[b][w]) > 4: continue
                for i in G[a][w]:
                    for j in G[b][w]:
                        if (i, j) in seen: continue
                        e = 0
                        while i + e < len(code[a]) and j + e < len(code[b]) and code[a][i + e][k] is not None and code[a][i + e][k] == code[b][j + e][k]:
                            seen.add((i + e, j + e)); e += 1
                        blocks.append((e, i, j))
            blocks.sort(reverse=True)
            used = {i + t for e, i, j in blocks for t in range(e)}
            if blocks:
                print(f'{a} / {b}: {len(blocks)} blocks, {len(used)} instructions')
                for e, i, j in blocks[:int(os.environ.get("TOP", 12))]:
                    A, B = code[a][i], code[b][j]
                    print(f'   {e:3} {A[3]} {A[2]:32} {B[3]} {B[2]}')


if __name__ == '__main__':
    main()
