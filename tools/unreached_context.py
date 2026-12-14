"""Unreached sprite tiles in context.
For each character action (code:sub label from the labelled viewer tile logs, VIEW_ALL) that holds
unreached tiles: the whole sprite set the viewer had in VRAM for it, off-screen parts included, with
the unreached tiles framed in red and the screen outlined in white (VIEW_VRAM dumps in
build/play/viewvram, tools/render_sprites.py; the viewer shows the first frame of an action and does
not animate it, so screenshots repeat one picture and miss what lies off screen). For each background picture with unreached tiles: the picture drawn from the
ROM at full size (tools/render_picture.py), clean and with the unreached tiles framed in red.
Tiles no viewer step draws go to a sheet with row labels.
Inputs: build/play/viewall, viewbg, viewvram, a palette dump (PALDUMP). Usage:
unreached_context.py UNREACHED_CSV PALETTE.bin OUT_DIR"""
import sys, csv, collections, glob, re, os, hashlib, subprocess
sys.path.insert(0, 'tools')
import numpy as np
from PIL import Image, ImageDraw
import tile_sheet as T

un_csv, pal_bin, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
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
for r in list(csv.reader(open(un_csv)))[1:]:
    un += [int(x, 16) for x in r[3].split()]
grp = collections.defaultdict(list)
for t in un: grp[lab.get(t, '-')].append(t)
names = {}
for l in open('docs/characters.md'):
    m = re.match(r"\| `\$([0-9A-F]{2})` \| ([^|]*)\| ([^|]*)\|", l)
    if m: names[m.group(1)] = (m.group(2).strip() + ' / ' + m.group(3).strip()).replace('- / ', '')
D = 'build/play/viewlist/'
W = 1488
tmp = '/tmp/unreached_pics'
os.makedirs(tmp, exist_ok=True)


def frames_of(c, s):
    fs = sorted(glob.glob(D + 'view_%s_%s_*.png' % (c, s)), key=lambda f: int(f.split('_')[-1][:-4]))
    seen, keep = set(), []
    for f in fs:
        a = np.array(Image.open(f).convert('RGB'))
        a2 = a.copy(); a2[150:, :140] = 0; a2[210:, :] = 0; a2[:16, 200:] = 0   # viewer text, credit, number
        h = hashlib.md5(a2.tobytes()).hexdigest()
        if h not in seen: seen.add(h); keep.append(a)
    if not keep: return []
    bg = keep[0][100, 2]
    m = np.zeros(keep[0].shape[:2], bool)
    for a in keep: m |= (np.abs(a.astype(int) - bg).sum(2) > 24)
    m[150:, :140] = False; m[210:, :] = False; m[:16, 200:] = False
    ys, xs = np.where(m)
    if len(ys) == 0: return []
    y0, y1, x0, x1 = max(ys.min() - 4, 0), min(ys.max() + 5, 224), max(xs.min() - 4, 0), min(xs.max() + 5, 320)
    return [Image.fromarray(a[y0:y1, x0:x1]) for a in keep]


blocks = []
for g, ts in sorted(grp.items(), key=lambda x: -len(x[1])):
    if g == '-': continue
    strip = Image.fromarray(T.sheet(grey[ts], 32)).convert('RGB')
    if g.startswith('BG'):
        n = g[3:]
        subprocess.run([sys.executable, 'tools/render_picture.py', pal_bin, tmp + '/p', '--unreached', un_csv, n], check=True, capture_output=True)
        marked = Image.open(tmp + '/p_%s.png' % n)
        subprocess.run([sys.executable, 'tools/render_picture.py', pal_bin, tmp + '/c', n], check=True, capture_output=True)
        imgs = [Image.open(tmp + '/c_%s.png' % n), marked]
        title = 'background picture $%s (drawn from the ROM, 320x256; right: unreached tiles framed)' % n
    else:
        c, s = g.split(':')
        vr = 'build/play/viewvram/view_%s_%s.vram' % (c, s)
        if not os.path.exists(vr): continue
        subprocess.run([sys.executable, 'tools/render_sprites.py', vr, tmp + '/s.png', '--unreached', un_csv], check=True, capture_output=True)
        imgs = [Image.open(tmp + '/s.png').copy()]
        title = 'code $%s sub $%s  %s  (sprite plane, white = screen, red = unreached)' % (c, s, names.get(c, ''))
    if not imgs: continue
    # lay the pictures out in rows within W - strip width
    avail = W - 16 - 32 * 16 - 8
    rows, cur, cw = [], [], 0
    for im in imgs:
        if cur and cw + im.width + 4 > avail: rows.append(cur); cur, cw = [], 0
        cur.append(im); cw += im.width + 4
    rows.append(cur)
    h = max(sum(max(i.height for i in r) + 4 for r in rows), strip.height) + 18
    b = Image.new('RGB', (W, h), (20, 20, 30)); d = ImageDraw.Draw(b)
    d.text((4, 2), '%s   -  %d unreached tiles (right, grey, tile order $%05X-$%05X)' % (title, len(ts), ts[0], ts[-1]), fill=(255, 255, 0))
    y = 18
    for r in rows:
        x = 0
        for im in r: b.paste(im, (x, y)); x += im.width + 4
        y += max(i.height for i in r) + 4
    b.paste(strip, (W - 32 * 16, 18))
    blocks.append(b)
for f in glob.glob(out + '/unreached_in_context_*.png'): os.remove(f)
page, ph, pn = [], 0, 1
def flush(page, pn):
    H = sum(i.height for i in page); o = Image.new('RGB', (W, H)); y = 0
    for i in page: o.paste(i, (0, y)); y += i.height
    o.save('%s/unreached_in_context_%d.png' % (out, pn))
for b in blocks:
    if page and ph + b.height > 2400: flush(page, pn); pn += 1; page, ph = [], 0
    page.append(b); ph += b.height
if page: flush(page, pn)
print(len(blocks), 'groups on', pn, 'pages;', len(grp.get('-', [])), 'tiles in no viewer step')
# tiles in neither: sheet with row labels (first tile of each row)
ts = grp.get('-', [])
st = T.sheet(grey[ts], 32)
im = Image.new('RGB', (32 * 16 + 60, st.shape[0]), (20, 20, 30)); im.paste(Image.fromarray(st).convert('RGB'), (60, 0))
d = ImageDraw.Draw(im)
for r in range((len(ts) + 31) // 32): d.text((2, r * 16 + 3), '%d $%05X' % (r, ts[r * 32]), fill=(255, 255, 0))
im.resize((im.width * 2, im.height * 2), Image.NEAREST).save(out + '/unreached_no_owner_rows.png')
with open(out + '/unreached_labels.csv', 'w') as f:
    f.write('tile,label\n')
    for t in un: f.write('%05X,%s\n' % (t, lab.get(t, '-')))
