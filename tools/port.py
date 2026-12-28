#!/usr/bin/env python3
"""Source of the other versions of a game (AES program, older revision, prototype) from the names of the main one.

Usage: port.py NAME [out_dir]       NAME = a key of "builds" in game.json, out_dir = builds/NAME by default (needs the dumps)
       port.py NAME --names DIR     only carries the names to a version that has its own folder (GAME_DIR, see config.py): adds to
                                    DIR/symbols/*.csv the rows for addresses that have none there. The tags become I until seen there
       port.py all                  every version of game.json
       port.py check                assembles builds/*/src and compares the P ROMs with the SHA-1s of roms.sha1

game.json: "builds": {"aes": {"title": "AES version", "set": "maglordh", "suffix": "h", "program": [["maglordh/005-p1.p1", "80000"]]}}
(written by `intake.py SET ZIP --build NAME`; files under roms/mvs). "settings" may hold keys of game.json that differ in this version.
1. Aligns the 16-bit words of both programs (address words masked) and writes <out_dir>/map.csv: the parts that correspond, with their shift.
2. Moves every address of symbols/*.csv and tools/hints.txt through that map, into build/port/NAME/symbols. builds/NAME/own_names.csv and
   builds/NAME/own_hints.txt, written by hand, hold what exists only in this version (addresses of this version).
3. Compares the traced instructions of both versions at the corresponding places (a check of the map): build/port/NAME/report.txt.
4. Runs tools/gen_source.py, which stops unless the source rebuilds the dump byte for byte. Files equal to those of src/ are not kept.
5. Writes <out_dir>/changes.diff: the two sources compared without comments.
Labels keep the address of the main version in their name (loc_00A7F2 is the same place in every source); a label without counterpart
there ends with the suffix. Nothing else is written by hand in builds/: names go in symbols/, then `make source builds-source`.
"""
import bisect
import csv
import difflib
import filecmp
import hashlib
import importlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import config              # noqa: E402
import gen_source as G      # noqa: E402

ROOT = config.ROOT
SETS = config.C['builds']
BASE_CONFIG = dict(config.C)
SIZE = sum(config.number(n) for _, n in config.C['program'])
GRAM = 8


def masked(b):
    """Words of the program; the low word of a ROM address (after a word of 0 to $F) is replaced, since every address moves."""
    w = struct.unpack(f'>{len(b) // 2}H', b)
    return [-1 if i and w[i - 1] <= 0xF and v > 0x1F else v for i, v in enumerate(w)]


def anchors(a, b):
    """Longest increasing chain of groups of 8 words found once in each program."""
    def groups(x):
        seen = {}
        for i in range(len(x) - GRAM + 1):
            k = tuple(x[i:i + GRAM])
            seen[k] = -1 if k in seen else i
        return seen
    ga, gb = groups(a), groups(b)
    pairs = sorted((i, gb[k]) for k, i in ga.items() if i >= 0 and gb.get(k, -1) >= 0)
    tails, at, before = [], [], []
    for n, (_, j) in enumerate(pairs):
        k = bisect.bisect_left(tails, j)
        tails[k:k + 1] = [j]
        at[k:k + 1] = [n]
        before.append(at[k - 1] if k else None)
    n, chain = at[-1], []
    while n is not None:
        chain.append(pairs[n])
        n = before[n]
    return chain[::-1]


def align(retail, other):
    """[(retail start, retail end, other start)] in bytes: the parts that correspond."""
    a, b = masked(retail), masked(other)
    match = {}
    for i, j in anchors(a, b):
        for q in range(GRAM):
            match[i + q] = j + q
    last = -1
    for i in sorted(match):                     # overlapping groups around an insertion: keep the order
        if match[i] <= last:
            del match[i]
        else:
            last = match[i]
    known = sorted(match)
    pi = pj = 0
    for i in known + [len(a)]:
        j = match.get(i, len(b))
        n = i - pi
        if n > 0 and j > pj and (max(n, j - pj) < 4000 or a[pi:i] == b[pj:j]):     # longer gaps are the free areas, or equal data full of repeats
            if n == j - pj:
                match.update((pi + q, pj + q) for q in range(n))
            else:
                for x, y, size in difflib.SequenceMatcher(None, a[pi:i], b[pj:j], autojunk=False).get_matching_blocks():
                    match.update((pi + x + q, pj + y + q) for q in range(size))
        pi, pj = i + 1, j + 1
    parts = []
    for i in sorted(match):
        if parts and parts[-1][1] == i and match[i] - i == parts[-1][2] - parts[-1][0]:
            parts[-1][1] = i + 1
        else:
            parts.append([i, i + 1, match[i]])
    return [(2 * x, 2 * y, 2 * z) for x, y, z in parts]


class Map:
    def __init__(self, parts):
        self.parts, self.starts, self.extra = parts, [p[0] for p in parts], {}

    def __call__(self, a):
        """Address in the other program, or None"""
        if a >= SIZE or a < 0:
            return a
        if a in self.extra:
            return self.extra[a]
        k = bisect.bisect_right(self.starts, a) - 1
        if k < 0 or a >= self.parts[k][1]:
            return None
        return a - self.parts[k][0] + self.parts[k][2]

    def back(self, b):
        """Main address of an address of the other program, or None."""
        k = bisect.bisect_right([p[2] for p in self.parts], b) - 1
        a = b - self.parts[k][2] + self.parts[k][0]
        return a if k >= 0 and a < self.parts[k][1] else None

    def text(self, s):
        def one(m):
            v = int(m.group(1), 16)
            new = self(v) if 0x400 <= v < SIZE else v
            return m.group(0) + ' of the main version' if new is None else f'${new:06X}'
        return re.sub(r'\$([0-9A-F]{6})\b', one, s)


def references(t, g, rom):
    """{address of an instruction or of a long of the data: ROM address that it holds}"""
    held = {o: int.from_bytes(rom[o:o + 4], 'big') for o in g.ptr_longs}
    for a, ins in t.insn.items():
        v = t.branch_target(ins) if ins.operands and ins.operands[-1].type == G.T.m.M68K_OP_BR_DISP else t.ea_target(ins)[0]
        if v is not None and G.T.in_rom(v):
            held[a] = v
    return held


def add_targets(m, t, held, other):
    """Labels follow the addresses that point to them: this finds the routines whose first words changed."""
    u, votes, targets = G.T.Tracer(other), {}, set(held.values())
    for a, v in held.items():
        b = m(a)
        if b is None or v >= SIZE:
            continue
        if a in t.insn:
            ins = u.decode(b)
            if ins is None or ins.mnemonic != t.insn[a].mnemonic or not ins.operands:
                continue
            new = u.branch_target(ins) if ins.operands[-1].type == G.T.m.M68K_OP_BR_DISP else u.ea_target(ins)[0]
        else:
            new = int.from_bytes(other[b:b + 4], 'big')
        if new is not None and 0x400 <= new < SIZE:
            votes.setdefault(v, []).append(new)
    for v, found in votes.items():
        best = max(set(found), key=found.count)
        old = m.back(best)
        if old != v and old in targets and m(old) == best:    # taken by another label: a row less in a table
            continue
        if 2 * found.count(best) > len(found) and m(v) != best:
            m.extra[v] = best


def ram_held(ins, base):
    """RAM addresses in the operands of an instruction: absolute, or offset from the register that holds the RAM base."""
    pattern = r'#?\$([0-9a-f]+)(?:\((%s)\)|\.l)?' % G.REG
    out = []
    for m in re.finditer(pattern, ins.op_str):
        v = int(m.group(1), 16)
        out.append(base + v if m.group(2) else v)
    return out


def port_ram(m, t, other, folder, lost):
    """RAM can move between two versions: each name follows the address held by the same instructions of the other program.
    A name that no common instruction uses is left out; one that no instruction holds at all (a field, a table) follows the name before it."""
    path, u, votes, base = os.path.join(folder, 'ram.csv'), G.T.Tracer(other), {}, G.A5_BASE or 0
    with open(path, newline='') as f:
        reader = csv.DictReader(f)
        rows, columns = list(reader), reader.fieldnames
    named = {int(r['addr'], 16) for r in rows}
    for a, ins in t.insn.items():
        held = ram_held(ins, base)
        if not named.intersection(held):
            continue
        for v in named.intersection(held):
            votes.setdefault(v, [])
        b = m(a)
        new = u.decode(b) if b is not None else None
        if new is None or new.mnemonic != ins.mnemonic or len(ram_held(new, base)) != len(held):
            continue
        for v, w in zip(held, ram_held(new, base)):
            if v in named:
                votes[v].append(w)
    kept, near = {}, (0, 0)
    for r in sorted(rows, key=lambda r: int(r['addr'], 16)):
        v = int(r['addr'], 16)
        found = votes.get(v)
        if found == []:
            lost.append(f'ram.csv {v:06X} {r["name"]}: no common instruction uses it')
            continue
        if found:
            w = max(set(found), key=found.count)
            near = v, w
        else:                                   # held by no instruction: follows the closest name before it, within a block
            w = v + near[1] - near[0] if v - near[0] < 0x80 else v
        if w in kept:
            lost.append(f'ram.csv {v:06X} {r["name"]}: ${w:06X} is already {kept[w]["name"]}')
            continue
        if w != v:
            print(f'  RAM moved: {r["name"]} ${v:06X} -> ${w:06X}')
        kept[w] = dict(r, addr=f'{w:06X}')
    with open(path, 'w', newline='') as f:
        w = csv.DictWriter(f, columns, lineterminator='\n')
        w.writeheader()
        w.writerows(kept[k] for k in sorted(kept))


def port_symbols(m, folder, labels, lost):
    """Write the moved copies of symbols/ and tools/hints.txt."""
    shutil.rmtree(folder, ignore_errors=True)
    shutil.copytree(os.path.join(config.REPO, 'symbols', 'bios'), os.path.join(folder, 'bios'))
    shutil.copy(os.path.join(ROOT, 'symbols', 'ram.csv'), folder)

    def rewrite(name, change):
        if not os.path.exists(os.path.join(ROOT, 'symbols', name)):
            return
        with open(os.path.join(ROOT, 'symbols', name), newline='') as f:
            reader = csv.DictReader(f)
            rows, columns = list(reader), reader.fieldnames
        out = [r for r in (change(dict(r)) for r in rows) if r]
        with open(os.path.join(folder, name), 'w', newline='') as f:
            w = csv.DictWriter(f, columns, lineterminator='\n')
            w.writeheader()
            w.writerows(out)

    def move(r, name, *keys):
        for k in keys:
            new = m(int(r[k], 16))
            if new is None:
                lost.append(f'{name} {r[k]} {r.get("name") or r.get("fields") or r.get("file") or ""}')
                return None
            r[k] = f'{new:06X}'
        for k in ('note', 'fields'):
            if k in r:
                r[k] = m.text(r[k] or '')
        return r

    def table(r):
        a = int(r['start'], 16)
        if any(m(a + int(r['step']) * i) != (m(a) or 0) + int(r['step']) * i for i in range(int(r['count']))):
            lost.append(f'pointers.csv {r["start"]}: the table is not in one piece')
            return None
        r['reader'] = r['reader'] and f'{m(int(r["reader"], 16)) or 0:06X}'
        return move(r, 'pointers.csv', 'start')

    def layout(r):
        r['end'] = f'{(m(int(r["end"], 16) - 1) or -1) + 1:06X}'
        if r['end'] == '000000':
            lost.append(f'data_layout.csv {r["start"]}: no counterpart for its end')
            return None
        if r['row'].startswith('lists'):
            kind, tbl, n = r['row'].split()
            r['row'] = f'{kind} {m(int(tbl, 16)) or 0:06X} {n}'
        return move(r, 'data_layout.csv', 'start')
    rewrite('rom_names.csv', lambda r: move(r, 'rom_names.csv', 'addr'))
    rewrite('modules.csv', lambda r: move(r, 'modules.csv', 'start'))
    rewrite('constants.csv', lambda r: move(r, 'constants.csv', 'value'))
    rewrite('pointers.csv', table)
    rewrite('data_layout.csv', layout)
    with open(os.path.join(folder, 'auto_names.csv'), 'w') as f:
        f.write('addr,name\n')
        for a, name in sorted(labels.items()):
            if re.fullmatch(r'(sub|loc|tbl|dat)_[0-9A-F]{6}', name) and m(a) is not None:
                f.write(f'{m(a):06X},{name}\n')
    with open(config.HINTS) as f, open(os.path.join(folder, 'hints.txt'), 'w') as g:
        for line in f:
            code, sep, note = line.partition(';')
            words = code.split()
            if words:
                new = m(int(words[1].lstrip('$'), 16))
                if new is None:
                    lost.append(f'hints.txt {code.strip()}')
                    continue
                words[1] = f'${new:06X}'
            g.write((' '.join(words) + ' ' if words else '') + sep + (m.text(note) if sep else '\n'))


def port_coverage(m, folder):
    """The addresses that ran in MAME (main version), moved: they only tell the tracer what is code."""
    os.makedirs(folder, exist_ok=True)
    moved = {m(a) for a in G.T.mame_addresses()} - {None}
    with open(os.path.join(folder, 'moved.txt'), 'w') as f:
        f.write(''.join(f'{a:06X}\n' for a in sorted(moved)))


def immediate(t, ins):
    """Does the generator write the immediate of this move as a label?"""
    v = int(re.search(r'#\$([0-9a-f]+)', ins.op_str).group(1), 16)
    return G.routine_ptr(t, v)


def compare(t, u, m):
    """Instructions of the main trace t against those of the other trace u, through the map: (same, changed, missing, new)."""
    changed, missing, hit = [], [], set()
    same = 0
    for a, ins in t.insn.items():
        b = m(a)
        other = u.insn.get(b) if b is not None else None
        if other is None:
            missing.append(a)
            continue
        hit.add(b)

        def plain(i):                           # operands with the ROM addresses taken out
            return i.mnemonic, re.sub(r'\$([0-9a-f]+)', lambda x: 'ROM' if 0x400 <= int(x.group(1), 16) < SIZE and
                                      len(x.group(1)) >= 3 and '(' not in i.op_str[x.end():x.end() + 1] else x.group(0), i.op_str)
        if plain(ins) == plain(other):
            same += 1
        else:
            changed.append((a, b))
    return same, changed, missing, sorted(set(u.insn) - hit)


def check():
    good = True
    for name, build in SETS.items():
        work = os.path.join(ROOT, 'build', 'port', name)
        os.makedirs(work, exist_ok=True)
        obj, image = os.path.join(work, 'p1.o'), os.path.join(work, 'p1.bin')
        folder = os.path.join(ROOT, 'builds', name, 'src')
        subprocess.run([*G.AS, '-I', folder, '-I', os.path.join(ROOT, 'src'), '-o', obj, os.path.join(folder, G.MAIN)], check=True)
        subprocess.run([*G.LD, '-o', image, obj], check=True)
        with open(image, 'rb') as f:
            b = G.swap(f.read())
        with open(os.path.join(ROOT, 'roms.sha1')) as f:
            want = {path: sha for sha, path in (line.split() for line in f if line.strip())}
        at = 0
        for path, size in build['program']:
            ok = hashlib.sha1(b[at:at + config.number(size)]).hexdigest() == want['roms/mvs/' + path]
            at += config.number(size)
            good &= ok
            print('OK  ' if ok else 'DIFF', name, os.path.basename(path))
    sys.exit(not good)


def own(name, file):
    path = os.path.join(ROOT, 'builds', name, file)
    if not os.path.exists(path):
        return ''
    with open(path) as f:
        return f.read()


def carry(source, folder, tables=('rom_names.csv', 'ram.csv')):
    """Add the moved rows to the tables of another folder. A row already there for the address, or the same name, stays as it is."""
    for file in tables:
        with open(os.path.join(source, file), newline='') as f:
            reader = csv.DictReader(f)
            moved, columns = list(reader), reader.fieldnames
        path, rows = os.path.join(folder, 'symbols', file), []
        if os.path.exists(path):
            with open(path, newline='') as f:
                rows = list(csv.DictReader(f))
        addresses, names = {int(r['addr'], 16) for r in rows}, {r['name'] for r in rows}
        new = [r for r in moved if int(r['addr'], 16) not in addresses and r['name'] not in names]
        for r in new:
            r['tag'] = 'I' if r['tag'] == 'C' else r['tag']
            r['note'] = (r.get('note') or '') + ' (name carried by port.py)'
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', newline='') as f:
            w = csv.DictWriter(f, columns, lineterminator='\n', extrasaction='ignore')
            w.writeheader()
            w.writerows(sorted(rows + new, key=lambda r: int(r['addr'], 16)))
        print(f'{path}: {len(new)} rows added, {len(rows)} kept')


def main():
    if len(sys.argv) < 2 or not SETS:
        sys.exit(__doc__ if SETS else 'game.json has no "builds"')
    if sys.argv[1] == 'check':
        check()
    if sys.argv[1] == 'all':
        sys.exit(max(subprocess.run([sys.executable, os.path.abspath(__file__), n]).returncode for n in SETS))
    names_only = None
    if '--names' in sys.argv:
        i = sys.argv.index('--names')
        names_only = sys.argv[i + 1]
        del sys.argv[i:i + 2]
    name = sys.argv[1]
    build, suffix, program = SETS[name]['title'], SETS[name].get('suffix') or name[0], SETS[name]['program']
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'builds', name)
    work = os.path.join(ROOT, 'build', 'port', name)
    os.makedirs(work, exist_ok=True)
    if not names_only:
        os.makedirs(out, exist_ok=True)
    retail = G.swap(open(os.path.join(ROOT, 'build', 'prom.mame'), 'rb').read())
    other = G.swap(b''.join(open(os.path.join(ROOT, 'roms', 'mvs', f), 'rb').read() for f, _ in program))
    if len(other) != len(retail):
        sys.exit(f'{name}: {len(other)} bytes, the main version {len(retail)}: port.py needs programs of one size')
    image = os.path.join(work, 'prom.mame')
    open(image, 'wb').write(G.swap(other))
    m = Map(align(retail, other))
    with open(os.path.join(work if names_only else out, 'map.csv'), 'w') as f:
        f.write('start,end,other,shift\n')
        for a, b, c in m.parts:
            f.write(f'{a:06X},{b:06X},{c:06X},{c - a}\n')
    t = G.T.trace(retail, G.T.load_hints(config.HINTS))
    G.setup(retail, t)
    g = G.Gen(retail, t)
    held = references(t, g, retail)
    number_moves = [a for a, i in t.insn.items() if i.mnemonic in G.ADDRESS_MOVES and re.search('#\\$[0-9a-f]+', i.op_str)
                    and a not in t.hints['address'] and not immediate(t, i)]
    add_targets(m, t, held, other)
    lost, symbols = [], os.path.join(work, 'symbols')
    port_symbols(m, symbols, g.labels, lost)
    port_ram(m, t, other, symbols, lost)
    if names_only:
        print('\n'.join(f'  no counterpart: {x}' for x in lost))
        return carry(symbols, names_only)
    with open(os.path.join(symbols, 'rom_names.csv'), 'a') as f:
        f.write('\n'.join(own(name, 'own_names.csv').split('\n')[1:]))
    hints, coverage = os.path.join(symbols, 'hints.txt'), os.path.join(work, 'coverage')
    with open(hints, 'a') as f:
        f.write(own(name, 'own_hints.txt'))
    port_coverage(m, coverage)
    settings = {k: v for k, v in BASE_CONFIG.items() if k != 'builds'}
    settings.update(SETS[name].get('settings', {}), title=f'{BASE_CONFIG["title"]}, {build}', set=SETS[name]['set'], program=program)
    with open(os.path.join(work, 'game.json'), 'w') as f:
        json.dump(settings, f, indent=1)
    os.environ.update(GAME_JSON=os.path.join(work, 'game.json'), GAME_SYMBOLS=symbols, GAME_SUFFIX=suffix, GAME_COVERAGE=coverage)
    for module in (config, G.T, G.S, *([sys.modules['layout_game']] if 'layout_game' in sys.modules else []), G.D, G):   # the same tools again, with the settings and the tables of the other version
        importlib.reload(module)
    u = G.T.trace(other, G.T.load_hints(hints))
    G.setup(other, u)
    h = G.Gen(other, u)
    old = {m(a) for a in g.ptr_longs}           # numbers that look like the address of a routine in this version only
    plain = [a for a in h.ptr_longs - old if m.back(a) is not None]
    plain += [m(a) for a in number_moves if m(a) in u.insn]
    with open(hints, 'a') as f:
        f.write('; numbers here because the same place holds a number in the main version\n')
        f.writelines(f'number ${a:06X}\n' for a in sorted(plain))
    same, changed, missing, new = compare(t, u, m)
    there = references(u, h, other)
    moved = [(a, v, there[m(a)]) for a, v in held.items() if m(a) in there and m(v) != there[m(a)]]
    print(f'{name}: {len(m.parts)} parts; instructions: {same} the same, {len(changed)} changed, {len(missing)} only in the main version, '
          f'{len(new)} only here; {len(moved)} of {len(held)} addresses held lead to another place')
    for x in lost[:40]:
        print('  no counterpart:', x)
    if len(lost) > 40:
        print(f'  ... {len(lost)} in all')
    with open(os.path.join(work, 'report.txt'), 'w') as f:
        for a, b in changed:
            f.write(f'{a:06X} {b:06X}  {t.insn[a].mnemonic} {t.insn[a].op_str}  ->  {u.insn[b].mnemonic} {u.insn[b].op_str}\n')
        for a, v, w in sorted(moved):
            f.write(f'{a:06X} {m(a):06X}  refers to {v:06X} -> {w:06X}, not the same place\n')
        f.write(''.join(f'no counterpart: {x}\n' for x in lost))
        f.write('only in the main version: ' + ' '.join(f'{a:06X}' for a in sorted(missing)) + '\nonly here: ' + ' '.join(f'{a:06X}' for a in new) + '\n')
    src = os.path.join(out, 'src')
    shutil.rmtree(src, ignore_errors=True)
    r = subprocess.run([sys.executable, os.path.join(HERE, 'gen_source.py'), image, src, hints], capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stdout + r.stderr)
    print('  ' + next((x for x in r.stdout.split('\n') if 'rebuild' in x), ''))
    for file in sorted(os.listdir(src)):        # the assembler takes the missing files in src/
        main_file = os.path.join(ROOT, 'src', file)
        if file != G.MAIN and os.path.exists(main_file) and filecmp.cmp(os.path.join(src, file), main_file, False):
            os.remove(os.path.join(src, file))
            print('  same as src/:', file)
    with open(os.path.join(out, 'changes.diff'), 'w') as f:
        f.write(f'Main version (-) to {build} (+), without comments: made by tools/port.py from src/ and builds/{name}/src/\n')
        for file in sorted(x for x in os.listdir(src) if x.endswith('.s')):
            if os.path.exists(os.path.join(ROOT, 'src', file)):
                f.write(differences(os.path.join(ROOT, 'src', file), os.path.join(src, file), work, f'builds/{name}/src/{file}'))


def differences(old, new, work, label):
    """diff of two sources with the comments taken out."""
    names = []
    for path, side in ((old, 'retail'), (new, 'other')):
        names.append(os.path.join(work, side + '.s'))
        with open(path) as f, open(names[-1], 'w') as g:
            g.writelines(re.sub(r'\t?\|(?=(?:[^"]*"[^"]*")*[^"]*$).*', '', line.rstrip('\n')).rstrip() + '\n' for line in f if not line.startswith('|'))
    text = subprocess.run(['diff', '-U2', '--label', 'src/' + os.path.basename(old), '--label', label,
                           *names], capture_output=True, text=True).stdout
    return text


if __name__ == '__main__':
    main()
