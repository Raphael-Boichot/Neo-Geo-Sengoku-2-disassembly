"""Static caller scan for the unreached action groups (code:sub) and pictures (BG:nn).

For each unreached group in docs/unreached/unreached_labels.csv, list the
instructions in src/*.s that can select it:
  - action CC:SS: every `move.w #0xSS,0x74(aN)` whose latest preceding
    `move.w #0xCC,0x72(aN)` in the same routine names CC ("direct"), and
    every +$74 store of SS with no code seen in the routine ("sub only").
  - picture BG:nn: every `moveq #N,d0` / `move.w #N,d0` within 6 lines
    before a call of BgLayer_LoadPicture.
  - picture BG:nn in a scroll list: the layer definitions at $0402E8 (pointer
    table read by BgLayer_Init $00451E) hold 3 header bytes, then the picture
    numbers that BgLayer_LoadNextPicture loads as the layer scrolls; the list
    numbers holding nn are given as "list:N".
  - the area-change pictures in dat_009334 (two words per AREA, read at
    $008D70) are given as "area:N".
Each site is marked executed when its address is in any coverage/*.txt file.
The code tracking is a heuristic (a routine label resets it); a "sub only"
site may belong to another object. Output: docs/unreached/callers.csv.
"""
import csv, glob, re, collections, os

src = '\n'.join(open(f).read() for f in sorted(glob.glob('src/*.s'))).split('\n')
cov = set()
for f in glob.glob('coverage/*.txt'):
    for l in open(f):
        l = l.strip()
        if l:
            cov.add(int(l.split(',')[0], 16))

groups = collections.Counter(r['label'] for r in csv.DictReader(open('docs/unreached/unreached_labels.csv')) if r['label'] != '-')

ins = re.compile(r'^\t(\S+)\t(.*?)\t\| ([0-9A-F]{6})')
direct = collections.defaultdict(list); subonly = collections.defaultdict(list); bg = collections.defaultdict(list)
code = {}; routine = ''
recent = []
for line in src:
    if re.match(r'^[A-Za-z_][A-Za-z_0-9]*:', line):
        lab = line.split(':')[0]
        if not lab.startswith('loc_'):
            code = {}; routine = lab
        recent = []
        continue
    m = ins.match(line)
    if not m:
        continue
    op, args, a = m.group(1), m.group(2), int(m.group(3), 16)
    mc = re.match(r'#0x([0-9A-Fa-f]+),0x72\((a\d)\)$', args)
    if op == 'move.w' and mc:
        code[mc.group(2)] = int(mc.group(1), 16)
    ms = re.match(r'#0x([0-9A-Fa-f]+),0x74\((a\d)\)$', args)
    if op == 'move.w' and ms:
        s = int(ms.group(1), 16); r = ms.group(2)
        site = (a, routine)
        if r in code:
            direct['%02X:%02X' % (code[r], s)].append(site)
        else:
            subonly['%02X' % s].append(site)
    if 'BgLayer_LoadPicture' in args:
        for (pa, pop, pargs) in recent[-6:]:
            mp = re.match(r'#(0x)?([0-9A-Fa-f]+),d0$', pargs)
            if pop in ('moveq', 'move.w', 'move.b') and mp:
                n = int(mp.group(2), 16 if mp.group(1) else 10)
                bg['BG:%02X' % n].append((pa, routine))
    recent.append((a, op, args))

import sys
sys.path.insert(0, 'tools')
import gen_source as G
rom = G.swap(open('roms/mvs/040-p1.p1', 'rb').read())
ptrs, a, end = [], 0x0402E8, None
while end is None or a < end:
    q = int.from_bytes(rom[a:a + 4], 'big'); ptrs.append(q); end = q if end is None else min(end, q); a += 4
starts = sorted(set(ptrs))
inlist = collections.defaultdict(list)
for i, q in enumerate(ptrs):
    nx = min([x for x in starts if x > q] or [q + 40])
    for b in set(rom[q + 3:nx]):
        inlist['BG:%02X' % b].append(i)
for ar in range(5):
    for k in range(2):
        n = int.from_bytes(rom[0x009334 + 4 * ar + 2 * k:0x009336 + 4 * ar + 2 * k], 'big')
        if n:
            inlist['BG:%02X' % n].append('area%d' % ar)

def fmt(sites):
    return ' '.join('%06X%s' % (a, '' if a in cov else '*') for a, _ in sites)

rows = []
for g, n in sorted(groups.items(), key=lambda x: -x[1]):
    if g.startswith('BG:'):
        s = bg.get(g, [])
        lists = ' '.join(('list:%d' % x) if isinstance(x, int) else x.replace('area', 'area:') for x in inlist.get(g, []))
        rows.append([g, n, (fmt(s) + ' ' + lists).strip(), '', sum(a in cov for a, _ in s), len(s)])
    else:
        d = direct.get(g, []); so = subonly.get(g.split(':')[1], [])
        rows.append([g, n, fmt(d), len(so), sum(a in cov for a, _ in d), len(d)])
os.makedirs('docs/unreached', exist_ok=True)
with open('docs/unreached/callers.csv', 'w', newline='') as f:
    w = csv.writer(f)
    w.writerow(['group', 'unreached_tiles', 'direct_sites (* = never executed)', 'sub_only_sites', 'direct_executed', 'direct_total'])
    w.writerows(rows)
for r in rows:
    print(*r[:2], r[2][:90], r[3], '%d/%d' % (r[4], r[5]))
