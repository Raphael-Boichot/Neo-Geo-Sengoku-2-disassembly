"""Unreached sprite tiles in context: for each viewer label (code:sub or BG:nn, from the labelled
VIEW_ALL / VIEW_BG tile logs) the viewer snapshots of a VIEW_LIST run next to the unreached tiles of
that group; the tiles no viewer step draws go to a sheet with row labels. Inputs: build/play/viewall,
viewbg, viewlist. Usage: unreached_context.py UNREACHED_CSV OUT_DIR (CSV from tile_sheet.py)."""
import sys, csv, collections, glob, re
sys.path.insert(0, 'tools')
import numpy as np
from PIL import Image, ImageDraw
import tile_sheet as T
parts = []
for pair, start, length in T.LAYOUT:
    if pair is None: parts.append(np.zeros((length // 64, 16, 16), np.uint8))
    else: parts.append(T.decode(open(pair[0], 'rb').read()[start:start + length], open(pair[1], 'rb').read()[start:start + length]))
tiles = np.concatenate(parts); grey = (tiles.astype(np.uint16) * 17).astype(np.uint8)
lab = {}
for fn in ('build/play/viewall/tiles.txt', 'build/play/viewbg/tiles.txt'):
    for l in open(fn):
        p = l.strip().split(',')
        if len(p) > 3 and int(p[0], 16) not in lab: lab[int(p[0], 16)] = p[3]
un = []
for r in list(csv.reader(open(sys.argv[1])))[1:]:
    un += [int(x, 16) for x in r[3].split()]
grp = collections.defaultdict(list)
for t in un: grp[lab.get(t, '-')].append(t)
names = {}
for l in open('docs/characters.md'):
    m = re.match(r"\| `\$([0-9A-F]{2})` \| ([^|]*)\| ([^|]*)\|", l)
    if m: names[m.group(1)] = (m.group(2).strip() + ' / ' + m.group(3).strip()).replace('- / ', '')
D = 'build/play/viewlist/'
rows = []
for g, ts in sorted(grp.items(), key=lambda x: -len(x[1])):
    if g == '-': continue
    if g.startswith('BG'):
        shots = glob.glob(D + 'view_BG_%s.png' % g[3:]); title = 'background picture $%s' % g[3:]
    else:
        c, s = g.split(':'); shots = sorted(glob.glob(D + 'view_%s_%s_*.png' % (c, s)), key=lambda f: int(f.split('_')[-1][:-4]))
        title = 'code $%s sub $%s  %s' % (c, s, names.get(c, ''))
    if not shots: continue
    rows.append((g, title, shots, ts))
W = 320 * 3 + 16 + 32 * 16
img_rows = []
for g, title, shots, ts in rows:
    strip = T.sheet(grey[ts], 32)
    h = max(224, strip.shape[0]) + 18
    im = Image.new('RGB', (W, h), (20, 20, 30)); d = ImageDraw.Draw(im)
    d.text((4, 2), '%s   -  %d unreached tiles (right, grey, in tile order: $%05X-$%05X)' % (title, len(ts), ts[0], ts[-1]), fill=(255, 255, 0))
    for k, f in enumerate(shots[:3]): im.paste(Image.open(f).convert('RGB'), (k * 320, 18))
    im.paste(Image.fromarray(strip).convert('RGB'), (320 * 3 + 16, 18))
    img_rows.append(im)
# split into pages of ~10 rows
out = sys.argv[2]
import os; os.makedirs(out, exist_ok=True)
for p in range(0, len(img_rows), 8):
    page = img_rows[p:p + 8]; H = sum(i.height for i in page)
    o = Image.new('RGB', (W, H)); y = 0
    for i in page: o.paste(i, (0, y)); y += i.height
    o.save('%s/unreached_in_context_%d.png' % (out, p // 8 + 1))
print(len(rows), 'groups,', sum(len(r[3]) for r in rows), 'tiles shown;', len(grp.get('-', [])), 'in neither')
# tiles in neither: sheet with row labels (first tile of each row)
ts = grp.get('-', [])
st = T.sheet(grey[ts], 32)
im = Image.new('RGB', (32 * 16 + 60, st.shape[0]), (20, 20, 30)); im.paste(Image.fromarray(st).convert('RGB'), (60, 0))
d = ImageDraw.Draw(im)
for r in range((len(ts) + 31) // 32): d.text((2, r * 16 + 3), '%d $%05X' % (r, ts[r * 32]), fill=(255, 255, 0))
im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
im.save(out + '/unreached_no_owner_rows.png')
with open(out + '/unreached_labels.csv', 'w') as f:
    f.write('tile,label\n')
    for t in un: f.write('%05X,%s\n' % (t, lab.get(t, '-')))
print(im.size)
