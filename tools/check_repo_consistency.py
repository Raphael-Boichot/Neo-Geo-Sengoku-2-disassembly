#!/usr/bin/env python3
"""Repository consistency check: the figures and names that the docs repeat must agree with the files
they come from, and the generated source must be fresh.

usage: tools/check_repo_consistency.py [--rom build/prom.mame] [--roundtrip] [-q]
  Run it from anywhere; it works on the repository that holds it. Exit status 1 when a check fails.
  The ROM defaults to build/prom.mame (made by `make build/prom.mame`); without it, the checks that need it are skipped and said so.

Checks (one report line each)
  symbols   symbols/*.csv and symbols/bios/*.csv: columns addr,name,tag,note; hex addresses; tags W / C / I / ?;
            no address or name twice in a file; no name used both for ROM and for RAM
  facts     every figure tagged <!--f:KEY--> in the Markdown files equals what facts() computes
            (the tag goes right after the figure: `39,421<!--f:instructions--> instructions`)
  untagged  figures that the facts know, quoted without a tag next to a word that names them
            (warning only: tag them or reword)
  docnames  every `Name_Like_This` / `UPPER_NAME` in backticks that looks like a symbol is a symbol
            (ROM name, RAM name, BIOS name) or is listed in NOT_SYMBOLS
  links     every relative Markdown link and image points to a file that exists
  private   nothing of SNK's data goes in the repository, which is public: no tracked file and no file of an older commit is a ROM,
            a CD file, a card image, music or samples (extension, a binary over 1 MB, SHA-1 of a dump listed in roms.sha1, or a piece
            of a graphics, sound or sample ROM inside a file that is not text), and no picture is a whole tile sheet of gfx.py
  pictures  owner rules for the screenshots (docs/screens/, docs/guide/, docs/characters/sheets/): MAME frames at full 320x224,
            merged with 4-pixel gaps (tools/merge_shots.py), at most 3 side by side, and no frame
            black or blank (under 1 % of pixels brighter than 40, or fewer than 20 distinct 8x8 tiles).
  source    (--roundtrip) tools/gen_source.py regenerates src/ identically into a temporary folder,
            and `make check` rebuilds the P ROMs byte for byte
  game      figures, areas and checks of one game: tools/check_game.py, when it exists (see `GAME` below)

Add a tag when a doc starts quoting a new figure, and a fact here when the figure is new: the point is
that a changed count fails here instead of staying stale in three files.
"""
import argparse
import csv
import filecmp
import glob
import hashlib
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import config    # noqa: E402

ROOT = config.ROOT        # GAME_DIR=<folder> checks another version of the game
ap = argparse.ArgumentParser()
ap.add_argument('--rom', default=os.path.join(ROOT, 'build', 'prom.mame'))
ap.add_argument('--roundtrip', action='store_true')
ap.add_argument('-q', action='store_true')
A = ap.parse_args()
os.chdir(ROOT)
FAIL, WARN = [], []
# tools/check_game.py may define AREAS {key: [(first, end)]} (more rows of "Names by tag"), NOT_SYMBOLS (a set), facts(F) (adds figures to F)
# and check(ok, bad, roundtrip) (more checks)
GAME = None
if os.path.exists(os.path.join(HERE, 'check_game.py')):
    import check_game as GAME    # noqa: E402


def ok(name, msg=''):
    if not A.q:
        print('ok    %-9s %s' % (name, msg))


def bad(name, msg):
    FAIL.append(f'{name}: {msg}')
    print('FAIL  %-9s %s' % (name, msg))


def warn(name, msg):
    WARN.append(f'{name}: {msg}')
    print('warn  %-9s %s' % (name, msg))


def fmt(n):
    return '{:,}'.format(n) if isinstance(n, int) else str(n)


def table(path):
    return list(csv.DictReader(open(path, newline=''))) if os.path.exists(path) else []


def tracked():
    out = subprocess.run(['git', 'ls-files', '-z'], capture_output=True, text=True).stdout
    return [p for p in out.split('\0') if p]


FILES = tracked()
if not FILES:
    bad('files', 'git lists no file here: the checks of the documents and of SNK data would pass without looking at anything')
VERSIONS = tuple(os.path.dirname(p) + '/' for p in FILES if os.path.basename(p) == 'game.json' and os.path.dirname(p))   # checked by their own run
DOCS = sorted(p for p in FILES if p.endswith('.md') and not p.startswith(VERSIONS))
HAVE_ROM = os.path.exists(A.rom)

# ------------------------------------------------------------------ symbols
SYMS = {}          # file -> {name: addr}
LAYOUTS = {        # files with other columns: first address column, columns
    'symbols/modules.csv': ('start', ['start', 'file', 'description']),
    'symbols/pointers.csv': ('start', ['start', 'count', 'step', 'reader', 'tag']),
    'symbols/data_layout.csv': ('start', ['start', 'end', 'row', 'index', 'tag', 'fields'])}
for path in sorted(glob.glob('symbols/*.csv') + glob.glob('symbols/bios/*.csv')):
    rows = list(csv.DictReader(open(path, newline='')))
    names, addrs, errs = {}, set(), []
    if path == 'symbols/unused_graphics.csv':       # pictures for tools/unused_sheets.py
        cols = ['name', 'tag', 'tiles', 'width', 'height', 'frames', 'order', 'map', 'map_format', 'palette', 'palette_tag', 'note']
        if any(list(r) != cols or r['tag'] not in ('C', 'W', 'I', '?') or r['palette_tag'] not in ('', 'C', 'W', 'I', '?') for r in rows):
            bad('symbols', f'{path}: columns or tags')
        else:
            ok('symbols', f'{path}: {len(rows)} pictures')
        continue
    if path == 'symbols/constants.csv':
        if any(list(r) != ['name', 'value', 'note'] or not re.fullmatch(r'[0-9A-F]{6}', r['value'] or '') for r in rows):
            bad('symbols', f'{path}: columns or value')
        continue
    if path == 'symbols/shared_names.csv':          # names for several games (tools/common_names.py): unique inside each set only
        keys = [(r['set'], k, (r[k] or '').upper()) for r in rows for k in ('addr', 'name')]
        if any(list(r) != ['set', 'addr', 'name', 'tag', 'note'] or not re.fullmatch(r'[0-9A-F]{6}', r['addr'] or '') or r['tag'] not in ('W', 'C', 'I', '?')
               for r in rows) or len(set(keys)) != len(keys):
            bad('symbols', f'{path}: columns, address, tag, or an address or name twice in a set')
        else:
            ok('symbols', f'{path}: {len(rows)} rows')
        continue
    if path in LAYOUTS:
        key, cols = LAYOUTS[path]
        last = -1
        for i, r in enumerate(rows, 2):
            if None in r or list(r) != cols or not re.fullmatch(r'[0-9A-F]{6}', r[key] or ''):
                errs.append(f'line {i}: columns or address'); continue
            if int(r[key], 16) <= last:
                errs.append(f'line {i}: not in address order or overlaps the line before')
            last = int(r[key], 16)
            if 'count' in r:
                if not (r['count'].isdigit() and r['step'].isdigit() and int(r['count']) > 0 and int(r['step']) >= 4):
                    errs.append(f'line {i}: count or step'); continue
                last += int(r['step']) * (int(r['count']) - 1) + 3
                if r['tag'] not in ('C', 'I'):
                    errs.append(f'line {i}: tag')
            elif 'end' in r:
                if not re.fullmatch(r'[0-9A-F]{6}', r['end']) or int(r['end'], 16) <= last or not r['row'] or not r['fields']:
                    errs.append(f'line {i}: end, row or fields'); continue
                last = int(r['end'], 16) - 1
                if r['tag'] not in ('C', 'W', 'I', '?'):
                    errs.append(f'line {i}: tag')
            elif not os.path.exists('src/' + r['file']):
                errs.append(f'line {i}: no src/{r["file"]}')
        if errs:
            bad('symbols', f'{path}: ' + '; '.join(errs[:5]) + (f' (+{len(errs) - 5})' if len(errs) > 5 else ''))
        else:
            ok('symbols', f'{path}: {len(rows)} rows')
        continue
    for i, r in enumerate(rows, 2):
        if None in r or not {'addr', 'name', 'tag'} <= set(r):
            errs.append(f'line {i}: columns'); continue
        if not re.fullmatch(r'[0-9A-Fa-f]+', r['addr'] or ''):
            errs.append(f'line {i}: address {r["addr"]!r}')
        elif r['addr'].upper() in addrs:
            errs.append(f'line {i}: address {r["addr"]} twice')
        if r['name'] in names:
            errs.append(f'line {i}: name {r["name"]} twice')
        if r['tag'] not in ('W', 'C', 'I', '?'):
            errs.append(f'line {i}: tag {r["tag"]!r}')
        addrs.add((r['addr'] or '').upper())
        names[r['name']] = r['addr']
    SYMS[path] = names
    if errs:
        bad('symbols', f'{path}: ' + '; '.join(errs[:5]) + (f' (+{len(errs) - 5})' if len(errs) > 5 else ''))
rom_n = set(SYMS.get('symbols/rom_names.csv', {}))
ram_n = set(SYMS.get('symbols/ram.csv', {})) | set(SYMS.get('symbols/bios/ram.csv', {}))
clash = rom_n & ram_n
if clash:
    bad('symbols', 'names used for ROM and RAM: ' + ', '.join(sorted(clash)))
if not any(f.startswith('symbols:') for f in FAIL):
    ok('symbols', ', '.join(f'{os.path.relpath(p, "symbols")} {len(n)}' for p, n in SYMS.items()))
ALL_NAMES = set().union(*SYMS.values()) if SYMS else set()


# ------------------------------------------------------------------ facts
def facts():
    F = {}
    F['rom_names'] = len(SYMS.get('symbols/rom_names.csv', {}))
    F['ram_names'] = len(SYMS.get('symbols/ram.csv', {}))
    covs = sorted(glob.glob('coverage/*.txt'))
    seen = set()
    for c in covs:
        seen |= {ln.strip() for ln in open(c) if ln.strip()}
    F['coverage_runs'] = len(covs)
    F['covered'] = len(seen)
    # names by tag: whole program, and one row per area of the ROM when tools/check_game.py gives them
    areas = {'all': [(0, 0x1000000)], **getattr(GAME, 'AREAS', {})}
    rows = [(int(r['addr'], 16), r['tag']) for r in table('symbols/rom_names.csv')]
    for k, parts in areas.items():
        here = [(a, t) for a, t in rows if any(lo <= a < hi for lo, hi in parts)]
        F[f'tag_{k}_c'] = sum(t == 'C' for _, t in here)
        F[f'tag_{k}_i'] = sum(t in 'WI' for _, t in here)
        F[f'tag_{k}_q'] = sum(t == '?' for _, t in here)
        F[f'tag_{k}_n'] = len(here)
        F[f'tag_{k}_r'] = sum(f'{a:06X}' in seen for a, _ in here)
    # the work RAM and the sound program have their own rows
    for k, path in (('ram', 'symbols/ram.csv'), ('snd', 'm1/names.csv')):
        tags = [r['tag'] for r in table(path)]
        F[f'tag_{k}_c'] = tags.count('C')
        F[f'tag_{k}_i'] = sum(t in 'WI' for t in tags)
        F[f'tag_{k}_q'] = tags.count('?')
        F[f'tag_{k}_n'] = len(tags)
    if os.path.exists('docs/unreached/unreached_labels.csv'):
        lists = [open(f'docs/unreached/{n}.csv').read().split('\n')[1:-1] for n in ('unreached_labels', 'forced_only')]
        F['tiles_never'], F['tiles_forced'] = map(len, lists)
        if {r[:5] for r in lists[0]} & {r[:5] for r in lists[1]}:
            bad('facts', 'docs/unreached: a tile is in both lists')
    if HAVE_ROM:
        out = subprocess.run([sys.executable, os.path.join(HERE, 'stats.py'), A.rom], capture_output=True, text=True).stdout
        pats = {'instructions': r'instructions (\d+), tables',
                'speculative': r'speculative entries (\d+)',
                'labels': r'L3 labels (\d+)',
                'labels_named': r'L3 labels \d+: named (\d+)',
                'labels_auto': r'automatic (\d+)',
                'raw_words': r'raw words: (\d+)',
                'computed_jumps': r'computed jmp/jsr (\d+)',
                'bytes_code': r'code (\d+), data',
                'bytes_data': r'data (\d+), free',
                'bytes_free': r'free (\d+)\n'}
        for k, p in pats.items():
            m = re.search(p, out)
            F[k] = int(m.group(1)) if m else None
        m = re.search(r'unresolved: *(.*)', out)
        F['unresolved'] = len(m.group(1).split()) if m else None
        m = re.search(r'\(([\d.]+) %\)', out)
        F['coverage_pct'] = m.group(1) if m else None
    if hasattr(GAME, 'facts'):
        GAME.facts(F)
    return F


FACTS = facts()
TAG = re.compile(r'([0-9][0-9,.]*|[0-9a-f]{8})(?:\s*%)?\s*<!--f:([a-z_0-9]+)-->')
n_tags = 0
for doc in DOCS:
    text = open(doc, encoding='utf-8').read()
    for m in TAG.finditer(text):
        n_tags += 1
        val, key = m.group(1), m.group(2)
        line = text.count('\n', 0, m.start()) + 1
        if key not in FACTS:
            bad('facts', f'{doc}:{line}: unknown fact {key}'); continue
        want = FACTS[key]
        if want is None:
            continue                     # needs the ROM
        if val.replace(',', '') != str(want) and val != fmt(want):
            bad('facts', f'{doc}:{line}: {key} says {val}, the files say {fmt(want)}')
if not any(f.startswith('facts:') for f in FAIL):
    ok('facts', f'{n_tags} tagged figures' + ('' if HAVE_ROM else ' (ROM figures skipped: no ROM)'))

# figures the facts know, quoted untagged next to their word
WORDS = {'instructions': 'instructions', 'labels': 'labels', 'covered': 'addresses|of .* traced',
         'coverage_runs': 'runs'}
for doc in DOCS:
    text = TAG.sub('', open(doc, encoding='utf-8').read())
    for key, w in WORDS.items():
        v = FACTS.get(key)
        if not isinstance(v, int):
            continue
        for m in re.finditer(r'\b([0-9]{1,3}(?:,[0-9]{3})+|[0-9]+) (' + w + r')\b', text):
            n = int(m.group(1).replace(',', ''))
            if n != v and v / 2 < n < v * 2:      # same order of magnitude: a stale copy, probably
                line = text.count('\n', 0, m.start()) + 1
                warn('untagged', f'{doc}:{line}: "{m.group(0)}" (the files say {fmt(v)} {key})')

# ------------------------------------------------------------------ docnames
ALL_NAMES = set(ALL_NAMES) | {r['name'] for r in table('m1/names.csv')}     # routines of the sound program
# names that are not symbols: tool parameters (any word that tools/ itself uses) and file names of other repositories
TOOL_WORDS = set()
for t in [p for kind in ('lua', 'sh', 'py') for p in glob.glob(f'{HERE}/*.{kind}')] + [os.path.join(config.REPO, 'Makefile')]:
    TOOL_WORDS |= set(re.findall(r'[A-Za-z][A-Za-z0-9_]+', open(t, encoding='utf-8', errors='replace').read()))
NOT_SYMBOLS = {'Object_MoveLeft', 'Subject_WhatItDoes', 'Player_Jump', 'Boss3_Setup', 'Stage_LoadPalette', 'Maxima_Punch'} | getattr(GAME, 'NOT_SYMBOLS', set())      # examples of SKILL.md
cand = re.compile(r'`([A-Z][A-Za-z0-9]*_[A-Za-z0-9_]+)`')
missing = {}
for doc in DOCS:
    for m in cand.finditer(open(doc, encoding='utf-8').read()):
        n = m.group(1)
        if re.match(r'(sub|loc|dat|tbl|jt|ram)_[0-9A-F]{6}$', n) or n in ALL_NAMES or n in NOT_SYMBOLS or n in TOOL_WORDS:
            continue
        if n.startswith(('REG_', 'BIOS_', 'SYSTEM_')):
            continue                          # hardware and BIOS names from neogeo.inc
        missing.setdefault(n, doc)
if missing:
    bad('docnames', ', '.join(f'{n} ({d})' for n, d in sorted(missing.items())))
else:
    ok('docnames', 'every symbol quoted in the docs exists')

# ------------------------------------------------------------------ links
dead = []
for doc in DOCS:
    text = open(doc, encoding='utf-8').read()
    for m in re.finditer(r'!?\[[^\]]*\]\(([^)\s]+)\)', text):
        t = m.group(1).split('#')[0]
        if not t or re.match(r'[a-z]+:', t):
            continue
        if not os.path.exists(os.path.normpath(os.path.join(os.path.dirname(doc), t))):
            dead.append(f'{doc} -> {t}')
if dead:
    bad('links', '; '.join(dead))
else:
    ok('links', f'{len(DOCS)} Markdown files')

# ------------------------------------------------------------------ private
dump_sha1 = set()
if os.path.exists('roms.sha1'):
    dump_sha1 = {ln.split()[0] for ln in open('roms.sha1') if ln.strip()}
BAD_EXT = re.compile(r'\.((p|s|m|c|v|sp|pg)\d{1,2}|bin|cue|iso|prg|spr|fix|z80|pcm|adpcm|pat|wav|ogg|mp3|flac|vgm|vgz|zip|7z|rom|sta|nv|o)$')


def rom_pieces():
    """32 bytes of the graphics, sound and sample ROMs, every 32 bytes, where they are not filling"""
    out = set()
    for p in glob.glob('roms/mvs/*'):
        if os.path.isfile(p) and re.search(r'\.[cvsm]\d+$', p.lower()):
            b = open(p, 'rb').read()
            out.update(x for x in (b[i:i + 32] for i in range(0, len(b), 32 if len(b) < 1 << 20 else 256)) if len(set(x)) > 8)
    return out


def whole_sheet(p):
    """a picture written by gfx.py: 4,096 tiles, 32 in a row"""
    if re.fullmatch(r'(sprites_[0-9A-F]{4}|fix)\.png', os.path.basename(p)):
        return True
    b = open(p, 'rb').read(24)
    w, h = int.from_bytes(b[16:20], 'big'), int.from_bytes(b[20:24], 'big')
    return (w, h) in ((512, 2048), (256, 1024))


PIECES = None
leaks = []
for p in tracked():
    if not os.path.isfile(p):
        continue
    low = p.lower()
    size = os.path.getsize(p)
    text_kind = low.endswith(('.s', '.inc', '.md', '.csv', '.txt', '.py', '.lua', '.sh', '.png'))
    if low.endswith('.png') and whole_sheet(p):
        leaks.append(f'{p} (a whole tile sheet)')
    elif BAD_EXT.search(low) or (size > 1 << 20 and not text_kind):
        leaks.append(f'{p} ({size} bytes)')
    elif dump_sha1 and size >= 4096 and hashlib.sha1(open(p, 'rb').read()).hexdigest() in dump_sha1:
        leaks.append(f'{p} (a dump)')
    elif not text_kind and size >= 32:
        b = open(p, 'rb').read()
        if b'\0' in b:                                         # not text: look for pieces of the ROMs
            PIECES = rom_pieces() if PIECES is None else PIECES
            if sum(b[i:i + 32] in PIECES for i in range(len(b) - 31)) > 3:
                leaks.append(f'{p} (holds pieces of a ROM)')
old = subprocess.run(['git', 'rev-list', '--objects', '--all'], capture_output=True, text=True).stdout
for ln in old.splitlines():
    p = ln.partition(' ')[2]
    if BAD_EXT.search(p.lower()) and not any(x.startswith(p + ' ') for x in leaks):
        leaks.append(f'{p} (in an older commit: a push would publish it)')
if leaks:
    bad('private', 'tracked files that look like SNK data: ' + ', '.join(leaks))
else:
    ok('private', 'no ROM, CD, card, music, sample or whole tile sheet, in the files or in the older commits')

# ------------------------------------------------------------------ pictures
def pictures():
    try:
        import numpy as np
        from PIL import Image
    except ImportError:
        warn('pictures', 'skipped: numpy and Pillow are needed')
        return
    errs, n = [], 0
    for p in tracked():
        if not (p.startswith(('docs/screens/', 'docs/guide/', 'docs/characters/sheets/')) and p.endswith('.png') and os.path.isfile(p)):
            continue
        n += 1
        a = np.asarray(Image.open(p).convert('RGB'))
        h, w = a.shape[:2]
        if (w + 4) % 324 or (h + 4) % 228:
            errs.append(f'{p} is {w}x{h}: not whole 320x224 frames (scaled or cropped)')
            continue
        cols, rows = (w + 4) // 324, (h + 4) // 228
        if cols > 3:
            errs.append(f'{p}: {cols} frames side by side (3 at most)')
        for r in range(rows):
            for c in range(cols):
                f = a[r * 228:r * 228 + 224, c * 324:c * 324 + 320]
                if r == rows - 1 and c > 0 and (f == f[0, 0]).all() \
                        and (a[r * 228:, c * 324:] == f[0, 0]).all():
                    continue   # empty filler after the last frame of the last row
                if p.startswith('docs/characters/sheets/'):      # one object on a plain backdrop, above the numbers of the viewer
                    if (f[:184] == f[0, 0]).all():
                        errs.append(f'{p}: frame row {r + 1} column {c + 1} shows nothing')
                    continue
                lit = (f.max(2) > 40).mean()
                t = f.reshape(28, 8, 40, 8, 3).transpose(0, 2, 1, 3, 4).reshape(-1, 192)
                tiles = len({b.tobytes() for b in t})
                if lit < 0.01 or tiles < 20:
                    errs.append(f'{p}: frame row {r + 1} column {c + 1} is black or blank ({lit:.0%} lit, {tiles} tiles)')
    if errs:
        bad('pictures', '; '.join(errs))
    else:
        ok('pictures', f'{n} pictures: full-size frames, 3 per row at most, none black')


pictures()

# ------------------------------------------------------------------ source
if A.roundtrip:
    if not HAVE_ROM:
        bad('source', f'--roundtrip needs the ROM ({A.rom})')
    else:
        with tempfile.TemporaryDirectory() as tmp:
            r = subprocess.run([sys.executable, os.path.join(HERE, 'gen_source.py'), A.rom, tmp, config.HINTS],
                               capture_output=True, text=True)
            banks = {f'src/bank{n}.s' for n in range(len(config.C['bank_frames']))}      # written by bank_source.py
            diff = [os.path.basename(p) for p in glob.glob('src/*') if p.replace(os.sep, '/') not in banks
                    if not os.path.exists(os.path.join(tmp, os.path.basename(p)))
                    or not filecmp.cmp(p, os.path.join(tmp, os.path.basename(p)), shallow=False)]
            if r.returncode:
                bad('source', 'gen_source.py failed: ' + r.stderr[-300:])
            elif diff:
                bad('source', 'src/ is not what gen_source.py writes: ' + ', '.join(sorted(diff)))
            else:
                ok('source', 'src/ is fresh')
        r = subprocess.run([sys.executable, os.path.join(HERE, 'build.py'), 'program'], capture_output=True, text=True)
        if r.returncode or 'OK' not in r.stdout or 'DIFF' in r.stdout:
            bad('source', 'make check: ' + (r.stdout + r.stderr)[-300:])
        else:
            ok('source', r.stdout.strip().splitlines()[-1])

if hasattr(GAME, 'check'):
    GAME.check(ok, bad, A.roundtrip and HAVE_ROM)

print(f'\n{len(FAIL)} failed, {len(WARN)} warnings' + ('' if HAVE_ROM else ' (no ROM: ROM checks skipped)'))
sys.exit(1 if FAIL else 0)
