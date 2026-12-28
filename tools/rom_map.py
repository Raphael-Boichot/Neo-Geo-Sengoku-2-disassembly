#!/usr/bin/env python3
"""Byte map of the Sengoku 2 P ROM: one pixel per byte, 1024 bytes per row (1 MB = 1024 rows).

Usage: rom_map.py OUT.png [--csv OUT.csv]
  Reads roms/mvs/040-p1.p1, coverage/*.txt (code run in traced MAME runs) and build/romreads/*.csv
  (data words the 68000 read in fast MAME runs, with the reader's PC: tools/mame_romreads.lua).
Colour = what the byte is; brightness follows the byte value so that the texture stays visible
(the SP-S2 rom_map.py convention). Data is typed by the routine that read it in MAME:
  palettes        read by the palette loaders ($0023D8-$0024D8, $002580-$0025F0)
  sprite maps     read by the object / animation / sprite list code ($002B34-$0035FF)
  tile maps       read by the background and picture drawers ($0045B4-$0049FF)
  text            read by the fix-layer printers ($0020DE-$002236, $002706-$0027C6), or ASCII runs
  sound tables    read by the sound request code ($00260C-$00268A)
  other data      read by any other routine
  never read      data bytes no run read (unreached data, or read only in scenarios not run)
Code: run (in a traced run), traced but never run, speculative only (orphan/pointer passes) never run.
"""
import bisect
import csv
import glob
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..')
sys.path.insert(0, HERE)
import gen_source as G  # noqa: E402
import trace as T       # noqa: E402

ROW = 1024
READERS = [  # (first pc, last pc, class) - reader routines, from the code (C)
    (0x0023D8, 0x0024D8, 'palette'), (0x002580, 0x0025F0, 'palette'),
    (0x002B34, 0x0035FF, 'sprite'),
    (0x0045B4, 0x0049FF, 'tilemap'),
    (0x0020DE, 0x002236, 'text'), (0x002706, 0x0027C6, 'text'),
    (0x00260C, 0x00268A, 'sound'),
]
COLORS = {
    'header':   (220, 60, 60),
    'run':      (90, 200, 255),
    'code':     (40, 90, 200),
    'spec':     (120, 90, 200),
    'palette':  (240, 90, 170),
    'sprite':   (255, 150, 40),
    'tilemap':  (60, 200, 100),
    'text':     (245, 215, 60),
    'sound':    (60, 220, 210),
    'other':    (190, 190, 150),
    'unread':   (105, 105, 105),
    'free':     (40, 40, 45),
}
LEGEND = [('header', 'Vectors and cartridge header'), ('run', 'Code run in MAME (traced runs)'),
          ('code', 'Code traced, never run in the traced runs'),
          ('spec', 'Code from the speculative passes only, never run'),
          ('palette', 'Palettes (read by the palette loaders)'),
          ('sprite', 'Sprite maps and animations (object code)'),
          ('tilemap', 'Background tile maps (picture drawers)'),
          ('text', 'Text (fix-layer printers, ASCII)'), ('sound', 'Sound request tables'),
          ('other', 'Other data read in MAME'), ('unread', 'Data never read in the MAME runs'),
          ('free', 'Free ($FF fill)')]


def reader_class(pc):
    for a, b, c in READERS:
        if a <= pc <= b:
            return c
    return 'other'


def classify(rom):
    t = T.trace(rom, T.load_hints(os.path.join(HERE, 'hints.txt')))
    kinds, _ = T.summary(rom, t)
    ran = set()
    for p in glob.glob(os.path.join(ROOT, 'coverage', '*.txt')):
        ran |= {int(x, 16) for x in open(p).read().split()}
    spec_roots = {a for a, _ in t.speculative}
    reads = {}
    for p in glob.glob(os.path.join(ROOT, 'build', 'romreads', '*.csv')):
        for line in open(p):
            a, pc = line.strip().split(',')[:2]
            a, pc = int(a, 16), int(pc, 16)
            reads.setdefault(a, set()).add(reader_class(pc))
    # code reached only from a speculative root: walk owner chains is costly, so mark instructions
    # whose routine start (nearest preceding speculative root or traced label) is speculative
    roots = sorted(spec_roots)
    cls = ['unread'] * len(rom)
    for off in range(len(rom)):
        k = kinds[off]
        if k == 'C':
            ins = t.owner[off]
            cls[off] = 'run' if ins in ran else 'code'
        elif k == 'F':
            cls[off] = 'free'
    # speculative code never run: from each speculative root, follow the instructions until a
    # stopper (the run the orphan / pointer pass accepted)
    for r in roots:
        a = r
        while a in t.insn:
            ins = t.insn[a]
            for k in range(ins.size):
                if cls[a - T.BASE + k] == 'code':
                    cls[a - T.BASE + k] = 'spec'
            if ins.mnemonic in T.STOPPERS or ins.mnemonic.startswith('bra'):
                break
            a += ins.size
    prio = ['palette', 'tilemap', 'sprite', 'text', 'sound', 'other']
    for a, cs in reads.items():
        off = a - T.BASE
        if 0 <= off < len(rom) - 1:
            c = next(p for p in prio if p in cs)
            for k in (0, 1):
                if kinds[off + k] == 'D':
                    cls[off + k] = c
    # ASCII runs in data never read: text by look (I)
    for m in re.finditer(rb'[ -~]{8,}', rom):
        if all(cls[i] == 'unread' for i in range(m.start(), m.end())):
            for i in range(m.start(), m.end()):
                cls[i] = 'text'
    for off in range(0x200):
        if kinds[off] != 'C':
            cls[off] = 'header'
    return cls


def main():
    out = sys.argv[1]
    rom = G.swap(open(os.path.join(ROOT, 'roms/mvs/040-p1.p1'), 'rb').read())
    cls = classify(rom)
    rows = len(rom) // ROW
    img = Image.new('RGB', (ROW, rows))
    px = img.load()
    for off, b in enumerate(rom):
        c = COLORS[cls[off]]
        f = 1.0 if cls[off] == 'free' else 0.45 + 0.55 * b / 255
        px[off % ROW, off // ROW] = tuple(int(v * f) for v in c)
    left, right, top, bottom = 90, 470, 50, 30
    W, H = left + ROW + right, top + rows + bottom
    canvas = Image.new('RGB', (W, H), (250, 250, 248))
    canvas.paste(img, (left, top))
    d = ImageDraw.Draw(canvas)
    fdir = '/usr/share/fonts/truetype/dejavu/'
    try:
        font = ImageFont.truetype(fdir + 'DejaVuSansMono.ttf', 13)
        bold = ImageFont.truetype(fdir + 'DejaVuSans-Bold.ttf', 18)
    except OSError:
        font = bold = ImageFont.load_default()
    d.text((left, 14), 'Sengoku 2 P ROM byte map  ($000000-$0FFFFF, 1 pixel = 1 byte, 1024 bytes per row)',
           fill=(20, 20, 20), font=bold)
    for r in range(0, rows + 1, 64):
        y = top + r
        d.line([(left - 6, y), (left, y)], fill=(80, 80, 80))
        d.text((6, y - 7), f'${r * ROW:06X}', fill=(60, 60, 60), font=font)
    counts = {}
    for c in cls:
        counts[c] = counts.get(c, 0) + 1
    x, y = left + ROW + 20, top
    for key, label in LEGEND:
        d.rectangle([x, y, x + 18, y + 14], fill=COLORS[key], outline=(40, 40, 40))
        d.text((x + 26, y), label, fill=(20, 20, 20), font=font)
        d.text((x + 26, y + 16), f'{counts.get(key, 0):,} bytes ({100 * counts.get(key, 0) / len(rom):.1f} %)',
               fill=(90, 90, 90), font=font)
        y += 40
    canvas.save(out)
    if '--csv' in sys.argv:
        with open(sys.argv[sys.argv.index('--csv') + 1], 'w', newline='') as f:
            w = csv.writer(f)
            w.writerow(['start', 'end', 'class'])
            s = 0
            for i in range(1, len(cls) + 1):
                if i == len(cls) or cls[i] != cls[s]:
                    w.writerow([f'{s:06X}', f'{i - 1:06X}', cls[s]])
                    s = i
    for key, _ in LEGEND:
        print(f'{key:8s} {counts.get(key, 0):8,d}')


if __name__ == '__main__':
    main()
