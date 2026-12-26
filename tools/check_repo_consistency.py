#!/usr/bin/env python3
"""Repository consistency check: the figures and names that the docs repeat must agree with the files
they come from, and the generated source must be fresh.

usage: tools/check_repo_consistency.py [--rom roms/mvs/040-p1.p1] [--roundtrip] [-q]
  Run it from anywhere; it works on the repository that holds it. Exit status 1 when a check fails.
  The ROM defaults to roms/mvs/040-p1.p1; without it, the checks that need it are skipped and said so.
  Model: tools/check_repo_consistency.py of the Game-Boy-Camera-disassembly repository.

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
  private   no tracked file is a ROM, a CD file, a card image or audio (extension, a binary over 1 MB,
            or SHA-1 of a dump listed in roms.sha1): SNK's data never goes in the repository
  pictures  owner rules for the screenshots (docs/screens/, docs/guide/, docs/characters/sheets/): MAME frames at full 320x224,
            merged with 4-pixel gaps (tools/merge_shots.py), at most 3 side by side, and no frame
            black or blank (under 1 % of pixels brighter than 40, or fewer than 20 distinct 8x8 tiles).
            Choosing between captures: take the one with the most tiles and colours (tools/best_frames.py).
  makefile  the P ROM SHA-1 that the Makefile checks is the one the docs quote
  source    (--roundtrip) tools/gen_source.py regenerates src/ identically into a temporary folder,
            and `make check` rebuilds 040-p1.p1 byte for byte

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
ROOT = os.path.dirname(HERE)
ap = argparse.ArgumentParser()
ap.add_argument('--rom', default=os.path.join(ROOT, 'roms', 'mvs', '040-p1.p1'))
ap.add_argument('--roundtrip', action='store_true')
ap.add_argument('-q', action='store_true')
A = ap.parse_args()
os.chdir(ROOT)
FAIL, WARN = [], []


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


def tracked():
    out = subprocess.run(['git', 'ls-files', '-z'], capture_output=True, text=True).stdout
    return [p for p in out.split('\0') if p]


DOCS = sorted(p for p in tracked() if p.endswith('.md'))
HAVE_ROM = os.path.exists(A.rom)

# ------------------------------------------------------------------ symbols
SYMS = {}          # file -> {name: addr}
for path in ['symbols/data_layout.csv']:          # table rows (tools/layout.py): ordered, no overlap, known tags
    if not os.path.exists(path):
        continue
    rows = list(csv.DictReader(open(path, newline='')))
    errs, last = [], 0
    for i, r in enumerate(rows, 2):
        if None in r or list(r) != ['start', 'end', 'row', 'index', 'tag', 'fields']:
            errs.append(f'line {i}: columns'); continue
        s, e = int(r['start'], 16), int(r['end'], 16)
        if s < last or e <= s or r['tag'] not in ('C', 'W', 'I', '?'):
            errs.append(f'line {i}: order, range or tag')
        last = e
    if errs:
        bad('symbols', f'{path}: ' + '; '.join(errs[:5]))
    else:
        ok('layout', f'{path}: {len(rows)} tables, {sum(int(r["end"], 16) - int(r["start"], 16) for r in rows):,} bytes')
for path, cols in (('symbols/modules.csv', ['start', 'file', 'description']),          # one source file per module
                   ('symbols/pointers.csv', ['start', 'count', 'step', 'reader', 'tag'])):    # tables of ROM addresses
    rows = list(csv.DictReader(open(path, newline='')))
    errs, last = [], -1
    for i, r in enumerate(rows, 2):
        if None in r or list(r) != cols or not re.fullmatch(r'[0-9A-F]{6}', r['start'] or ''):
            errs.append(f'line {i}: columns or address'); continue
        if int(r['start'], 16) <= last:
            errs.append(f'line {i}: not in address order or overlaps the line before')
        last = int(r['start'], 16)
        if path.endswith('pointers.csv'):         # a long cannot be both an address and a number
            errs += [f'line {i}: ${a:06X} is a number in tools/hints.txt' for a in range(last, last + int(r['count']) * int(r['step']), int(r['step']))
                     if a in {int(h, 16) for h in re.findall(r'^number \$([0-9A-F]+)', open('tools/hints.txt').read(), re.M)}]
        if 'count' in r:
            if not (r['count'].isdigit() and r['step'].isdigit() and int(r['count']) > 0 and int(r['step']) >= 4):
                errs.append(f'line {i}: count or step'); continue
            last += int(r['step']) * (int(r['count']) - 1) + 3
            if r['tag'] not in ('C', 'I'):
                errs.append(f'line {i}: tag')
        elif not os.path.exists('src/' + r['file']):
            errs.append(f'line {i}: no src/{r["file"]}')
    if errs:
        bad('symbols', f'{path}: ' + '; '.join(errs[:5]))
    else:
        ok('symbols', f'{path}: {len(rows)} rows')
for path in sorted(p for p in glob.glob('symbols/*.csv') + glob.glob('symbols/bios/*.csv') if os.path.basename(p) not in ('data_layout.csv', 'modules.csv', 'pointers.csv')):
    rows = list(csv.DictReader(open(path, newline='')))
    names, addrs, errs = {}, set(), []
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
    lay = list(csv.DictReader(open('symbols/data_layout.csv', newline='')))
    F['layout_tables'] = len(lay)
    F['layout_bytes'] = sum(int(r['end'], 16) - int(r['start'], 16) for r in lay)
    for kind in ('enemyscript', 'anim', 'counted', 'frame', 'picture'):
        F[f'layout_{kind}'] = sum(r['row'] == kind for r in lay)
    F['layout_states'] = sum(r['fields'].startswith('state transitions') for r in lay)
    F['m1_insns'] = sum(1 for line in open('m1/m1.asm') if line.startswith('\t') and not line.startswith('\tdefb')
                        and '; ' in line and not line.startswith('\torg') and not line.startswith('\tincbin'))
    F['m1_names'] = sum(1 for _ in csv.DictReader(open('m1/names.csv', newline='')))
    F['unused_pictures'] = sum(1 for _ in csv.DictReader(open('docs/unreached/unused_pictures.csv', newline='')))
    smp = list(csv.DictReader(open('m1/samples.csv', newline='')))
    F['samples'] = sum(1 for r in smp if r['codec'])
    F['sample_pieces'] = sum(1 for r in smp if not r['inside'])
    F['tiles_never'] = sum(1 for _ in csv.DictReader(open('docs/unreached/unreached_labels.csv', newline='')))
    F['tiles_forced'] = sum(1 for _ in csv.DictReader(open('docs/unreached/forced_only.csv', newline='')))
    # names by tag (C / I / ?) per ROM area, quoted in the README table "Names by tag"
    areas = {'eng': (0x000000, 0x00AC66), 'ply': (0x00AC66, 0x0119F8),
             'ene': (0x0119F8, 0x0304A0), 'scr': (0x0304A0, 0x1000000), 'all': (0, 0x1000000)}
    tags = {'C': 'c', 'I': 'i', '?': 'q'}
    for k in areas:
        for t in tags.values():
            F[f'tag_{k}_{t}'] = 0
        F[f'tag_{k}_n'] = 0
    F['modules'] = sum(1 for _ in csv.DictReader(open('symbols/modules.csv', newline='')))
    F['pointer_cells'] = sum(int(r['count']) for r in csv.DictReader(open('symbols/pointers.csv', newline='')))
    F['dead_blocks'] = sum('_Unused' in r['name'] and not re.search(r'(?<!same as )\b\w+_Unused\w+', r['note'])
                           for r in csv.DictReader(open('symbols/rom_names.csv', newline='')))
    ran = set()                          # addresses run in the traced MAME runs (coverage/*.txt)
    for c in glob.glob('coverage/*.txt'):
        ran |= {int(x, 16) for x in open(c).read().split()}
    for k in areas:
        F[f'tag_{k}_r'] = 0
    for r in csv.DictReader(open('symbols/rom_names.csv', newline='')):
        a = int(r['addr'], 16)
        for k, (lo, hi) in areas.items():
            if lo <= a < hi and r['tag'] in tags:
                F[f'tag_{k}_{tags[r["tag"]]}'] += 1
                F[f'tag_{k}_n'] += 1
                F[f'tag_{k}_r'] += a in ran
    F['sound_commands'] = sum(1 for _ in csv.DictReader(open('docs/sound_commands.csv', newline='')))
    covs = sorted(glob.glob('coverage/*.txt'))
    seen = set()
    for c in covs:
        seen |= {ln.strip() for ln in open(c) if ln.strip()}
    F['coverage_runs'] = len(covs)
    F['covered'] = len(seen)
    m = re.search(r'^P1_SHA1\s*:=\s*([0-9a-f]{40})', open('Makefile').read(), re.M)
    F['p1_sha1'] = m.group(1)[:8] if m else None
    if HAVE_ROM:
        out = subprocess.run([sys.executable, 'tools/stats.py', A.rom], capture_output=True, text=True).stdout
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
         'sound_commands': 'commands', 'coverage_runs': 'runs'}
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
# names that are not symbols: tool parameters (any word that tools/ itself uses) and file names of other repositories
TOOL_WORDS = set()
for t in glob.glob('tools/*.lua') + glob.glob('tools/*.sh') + glob.glob('tools/*.py') + ['Makefile']:
    TOOL_WORDS |= set(re.findall(r'[A-Za-z][A-Za-z0-9_]+', open(t, encoding='utf-8', errors='replace').read()))
NOT_SYMBOLS = {'Crom_to_png',          # MATLAB tool of the Neo-Geo-Sengoku-2-Red-Blood repository
               'OBJ_X'}                # planned name in the roadmap
ALL_NAMES |= {r['name'] for r in csv.DictReader(open('m1/names.csv', newline=''))}      # Z80 names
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
BAD_EXT = ('.p1', '.s1', '.m1', '.v1', '.v2', '.c1', '.c2', '.c3', '.c4', '.bin', '.cue', '.iso', '.prg', '.spr',
           '.fix', '.z80', '.pcm', '.pat', '.wav', '.ogg', '.mp3', '.zip', '.rom', '.sta', '.nv')
leaks = []
for p in tracked():
    if not os.path.isfile(p):
        continue
    low = p.lower()
    size = os.path.getsize(p)
    text_kind = low.endswith(('.s', '.inc', '.md', '.csv', '.txt', '.py', '.lua', '.sh', '.png'))
    if low.endswith(BAD_EXT) or (size > 1 << 20 and not text_kind):
        leaks.append(f'{p} ({size} bytes)')
    elif dump_sha1 and size >= 4096 and hashlib.sha1(open(p, 'rb').read()).hexdigest() in dump_sha1:
        leaks.append(f'{p} (a dump)')
if leaks:
    bad('private', 'tracked files that look like SNK data: ' + ', '.join(leaks))
else:
    ok('private', 'no ROM, CD, card or audio file is tracked')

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

# ------------------------------------------------------------------ makefile
quoted = set()
for doc in DOCS:
    quoted |= set(re.findall(r'SHA-1 `([0-9a-f]{8})', open(doc, encoding='utf-8').read()))
if FACTS['p1_sha1'] and quoted and quoted != {FACTS['p1_sha1']}:
    bad('makefile', f'docs quote SHA-1 {sorted(quoted)}, the Makefile checks {FACTS["p1_sha1"]}')
else:
    ok('makefile', f'P ROM SHA-1 {FACTS["p1_sha1"]}...')

# ------------------------------------------------------------------ source
if A.roundtrip:
    if not HAVE_ROM:
        bad('source', f'--roundtrip needs the ROM ({A.rom})')
    else:
        with tempfile.TemporaryDirectory() as tmp:
            r = subprocess.run([sys.executable, 'tools/gen_source.py', A.rom, tmp, 'tools/hints.txt'],
                               capture_output=True, text=True)
            diff = [os.path.basename(p) for p in glob.glob('src/*')
                    if not os.path.exists(os.path.join(tmp, os.path.basename(p)))
                    or not filecmp.cmp(p, os.path.join(tmp, os.path.basename(p)), shallow=False)]
            if r.returncode:
                bad('source', 'gen_source.py failed: ' + r.stderr[-300:])
            elif diff:
                bad('source', 'src/ is not what gen_source.py writes: ' + ', '.join(sorted(diff)))
            else:
                ok('source', 'src/ is fresh')
        with tempfile.TemporaryDirectory() as tmp:          # the moved build assembles and really differs
            r = subprocess.run([sys.executable, 'tools/relocate.py', 'src', tmp], capture_output=True, text=True)
            if r.returncode:
                bad('relocate', 'tools/relocate.py failed: ' + r.stderr[-300:])
            else:
                ok('relocate', 'every module can be moved (the MAME comparison is tools/reloc_compare.sh)')
        with tempfile.TemporaryDirectory() as tmp:          # the other ROMs: sound program source fresh, all rebuilt
            out = os.path.join(tmp, 'm1.asm')
            subprocess.run([sys.executable, 'tools/gen_m1.py', 'roms/mvs/040-m1.m1', 'm1/names.csv', out], capture_output=True)
            if not (os.path.exists(out) and filecmp.cmp(out, 'm1/m1.asm', shallow=False)):
                bad('m1', 'm1/m1.asm is not what tools/gen_m1.py writes (make m1-source)')
            r = subprocess.run(['make', '-s', 'roms-rebuild'], capture_output=True, text=True)
            if r.returncode or r.stdout.count('OK') != 8:
                bad('roms', 'make roms-rebuild: ' + (r.stdout + r.stderr)[-300:])
            else:
                ok('roms', 'M1, S1, C1-C4, V1-V2 rebuilt from their sources, SHA-1 as roms.sha1')
        with tempfile.TemporaryDirectory() as tmp:
            out = os.path.join(tmp, 'dead_code.md')
            out2 = os.path.join(tmp, 'not_seen.md')
            subprocess.run([sys.executable, 'tools/dead_code.py', out, out2], capture_output=True, text=True)
            out3 = os.path.join(tmp, 'music_table.md')
            subprocess.run([sys.executable, 'tools/music.py', 'roms/mvs/040-m1.m1', out3], capture_output=True, text=True)
            for o, d in ((out, 'docs/dead_code.md'), (out2, 'docs/not_seen.md'), (out3, 'docs/music_table.md')):
                if os.path.exists(o) and filecmp.cmp(o, d, shallow=False):
                    ok('dead_code', f'{d} is fresh')
                else:
                    bad('dead_code', f'{d} is not what its tool writes (make dead-code, make music)')
        r = subprocess.run(['make', '-s', 'check'], capture_output=True, text=True)
        if r.returncode or 'OK' not in r.stdout:
            bad('source', 'make check: ' + (r.stdout + r.stderr)[-300:])
        else:
            ok('source', r.stdout.strip().splitlines()[-1])

print(f'\n{len(FAIL)} failed, {len(WARN)} warnings' + ('' if HAVE_ROM else ' (no ROM: ROM checks skipped)'))
sys.exit(1 if FAIL else 0)
