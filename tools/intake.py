#!/usr/bin/env python3
"""Stage 0 of a new game: identify the dumps, unpack them, write game.json, roms.sha1 and docs/intake.md.

Usage: intake.py <mame set> <cartridge zip or folder> [track01.bin] [--title "Name"]
       intake.py <mame set> <zip or folder> --build NAME [--title "AES version"]     another version of the game (AES program, older revision,
                 prototype), after the main one: only the ROMs that differ go in roms/mvs/<mame set>/, and game.json gets its entry in "builds"

The reference is the list of MAME itself (`mame -listxml <set>`, W): names, sizes, SHA-1s and places of the ROMs. A file is found by its
SHA-1, whatever its name in the archive. Nothing is written when a ROM is missing. game.json is not overwritten when it exists.
"""
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET
import zipfile

import config

ROOT = config.ROOT        # GAME_DIR=<folder> for another version of the same game

MAME = os.environ.get('MAME') or shutil.which('mame') or '/usr/games/mame'


def contents(path):
    """name -> bytes of every file of a zip or a folder"""
    if os.path.isdir(path):
        return {f: open(os.path.join(path, f), 'rb').read() for f in sorted(os.listdir(path)) if os.path.isfile(os.path.join(path, f))}
    with zipfile.ZipFile(path) as z:
        return {i.filename: z.read(i) for i in z.infolist() if not i.is_dir() and i.file_size <= 0x1000000}


def sprites(roms):
    """[first tile, odd ROM, even ROM, start, size] in tile order. A pair too long for the place before the next one goes on after it."""
    pairs = sorted(((int(r['offset'], 16), r) for r in roms), key=lambda x: x[0])
    odd, even = [p for p in pairs if p[0] % 2 == 0], [p for p in pairs if p[0] % 2]
    if len(odd) != len(even) or any(a[0] + 1 != b[0] or a[1]['size'] != b[1]['size'] for a, b in zip(odd, even)):
        return None, ['the C ROMs are not simple pairs: write graphics.sprites by hand']
    out, warn = [], []
    for i, ((at, o), (_, e)) in enumerate(zip(odd, even)):
        size = int(o['size'])
        room = (odd[i + 1][0] - at) // 2 if i + 1 < len(odd) else size
        out.append([f'{at // 128:X}', o['name'], e['name'], '0', f'{min(size, room):X}'])
        if size > room:
            rest = 2 * at + 4 * room
            out.append([f'{rest // 128:X}', o['name'], e['name'], f'{room:X}', f'{size - room:X}'])
            warn.append(f'{o["name"]} / {e["name"]} are cut in two: compare the tile numbers with a dump of MAME\'s :cslot1:sprites')
    return sorted(out, key=lambda r: int(r[0], 16)), warn


def add_build(name, build, title, wanted, files):
    """ROMs of another version that the main one does not have, its line in game.json and its SHA-1s."""
    path, sums = os.path.join(ROOT, 'game.json'), os.path.join(ROOT, 'roms.sha1')
    if not os.path.exists(path) or not os.path.exists(sums):
        sys.exit('run intake.py for the main version first')
    conf = json.load(open(path))
    lines = [x for x in open(sums).read().splitlines() if x and f' roms/mvs/{name}/' not in x]
    known = {x.split()[0]: x.split()[1][len('roms/mvs/'):] for x in lines if 'roms/mvs/' in x}
    by_sha = {hashlib.sha1(d).hexdigest(): d for d in files.values()}
    new = [r for r in wanted if r['sha1'] not in known]
    missing = [r['name'] for r in new if r['sha1'] not in by_sha]
    if missing:
        sys.exit('missing or different from MAME: ' + ', '.join(missing) + '\nfiles given: ' + ', '.join(files))
    os.makedirs(os.path.join(ROOT, 'roms', 'mvs', name), exist_ok=True)
    for r in new:
        open(os.path.join(ROOT, 'roms', 'mvs', name, r['name']), 'wb').write(by_sha[r['sha1']])
        lines.append(f'{r["sha1"]}  roms/mvs/{name}/{r["name"]}')
        known[r['sha1']] = f'{name}/{r["name"]}'
    prog = sorted((r for r in wanted if r['region'] == 'cslot1:maincpu' and int(r['offset'], 16) < 0x100000), key=lambda r: int(r['offset'], 16))
    entry = {'title': title, 'set': name, 'suffix': build[0], 'program': [[known[r['sha1']], f'{int(r["size"]):X}'] for r in prog]}
    conf.setdefault('builds', {})[build] = {**conf.get('builds', {}).get(build, {}), **entry}
    json.dump(conf, open(path, 'w'), indent=1)
    open(sums, 'w').write('\n'.join(lines) + '\n')
    print(f'{title}: {len(new)} ROMs differ from the main version: ' + ', '.join(r['name'] for r in new))


def main():
    args = sys.argv[1:]
    title = build = None
    if '--build' in args:
        i = args.index('--build')
        build = args[i + 1]
        del args[i:i + 2]
    if '--title' in args:
        i = args.index('--title')
        title = args[i + 1]
        del args[i:i + 2]
    if len(args) not in (2, 3):
        sys.exit(__doc__)
    name, source = args[0], args[1]
    xml = subprocess.run([MAME, '-listxml', name], capture_output=True, text=True).stdout
    machine = next((m for m in ET.fromstring(xml).iter('machine') if m.get('name') == name), None)
    if machine is None:
        sys.exit(f'{name}: not a MAME set')
    title = title or machine.findtext('description').split('(')[0].strip()
    wanted = [r.attrib for r in machine.iter('rom') if r.get('region', '').startswith('cslot1:')]
    if build:
        return add_build(name, build, title or f'{build} version', wanted, contents(source))
    by_region = {}
    for r in wanted:
        by_region.setdefault(r['region'].split(':', 1)[1], []).append(r)
    files = contents(source)
    found, missing = {}, []
    by_sha = {hashlib.sha1(d).hexdigest(): n for n, d in files.items()}
    for r in wanted:
        if r['sha1'] in by_sha:
            found[r['name']] = files[by_sha[r['sha1']]]
        else:
            same = [n for n, d in files.items() if len(d) == int(r['size']) and os.path.basename(n).lower() == r['name'].lower()]
            missing.append(r['name'] + (' (a file of that name has another SHA-1)' if same else ''))
    if missing:
        sys.exit('missing or different from MAME: ' + ', '.join(missing) + '\nfiles given: ' + ', '.join(files))
    os.makedirs(os.path.join(ROOT, 'roms', 'mvs'), exist_ok=True)
    for n, d in found.items():
        open(os.path.join(ROOT, 'roms', 'mvs', n), 'wb').write(d)
    sums = [f'{r["sha1"]}  roms/mvs/{r["name"]}' for r in wanted]
    if len(args) == 3:
        os.makedirs(os.path.join(ROOT, 'roms', 'ngcd'), exist_ok=True)
        dst = os.path.join(ROOT, 'roms', 'ngcd', 'track01.bin')
        if os.path.abspath(args[2]) != os.path.abspath(dst):
            shutil.copyfile(args[2], dst)
        sums.append(hashlib.sha1(open(dst, 'rb').read()).hexdigest() + '  roms/ngcd/track01.bin')
    open(os.path.join(ROOT, 'roms.sha1'), 'w').write('\n'.join(sums) + '\n')

    prog = sorted(by_region['maincpu'], key=lambda r: int(r['offset'], 16))
    linear = [r for r in prog if int(r['offset'], 16) < 0x100000 and int(r['size']) <= 0x100000]
    banks = [r for r in prog if r not in linear]
    tiles, warnings = sprites(by_region.get('sprites', []))
    voices = [r for k in ('ymsnd:adpcma', 'ymsnd:adpcmb') for r in sorted(by_region.get(k, []), key=lambda r: int(r['offset'], 16))]
    conf = {'title': title, 'set': name,
            'program': [[r['name'], f'{int(r["size"]):X}'] for r in linear],
            'banks': [[r['name'], f'{int(r["size"]):X}'] for r in banks],
            'graphics': {'fix': by_region['fixed'][0]['name'], 'sprites': tiles or []},
            'samples': [[r['name'], f'{int(r["size"]):X}'] for r in voices]}
    if banks:
        warnings.append('part of the program is banked at $200000: the tracer reads the linear part only')
    rom = b''.join(found[r['name']] for r in linear)
    rom = bytes(rom[i ^ 1] for i in range(len(rom)))
    ngh = struct.unpack('>H', rom[0x108:0x10A])[0]
    conf['ngh'] = f'{ngh:04X}'
    if rom[0x100:0x107] != b'NEO-GEO':
        warnings.append('no NEO-GEO text at $100: check the byte order')
    path = os.path.join(ROOT, 'game.json')
    if os.path.exists(path):
        warnings.append('game.json exists and was not changed')
    else:
        json.dump(conf, open(path, 'w'), indent=1)
    m1 = found[by_region['audiocpu'][0]['name']]
    text = re.search(rb'Ver ?[0-9][ -~]{0,8}by [ -~]{3,40}', m1) or re.search(rb'[ -~]{0,80}Ver[. ]+[0-9][ -~]{0,120}', m1)
    driver = ' '.join(text.group().decode().split()) if text else 'no "Ver" text: unknown driver'    # "Ver 3.0 by MAKOTO", "Ver 2.0 by Mr.Pac"
    if not re.search('by MAKOTO|by Mr.Pac|ALPHA DENSHI', driver):
        warnings.append('unknown sound driver: gen_m1.py and music.py do not read it')

    def entry(a):
        op = struct.unpack('>H', rom[a:a + 2])[0]
        return f'${struct.unpack(">I", rom[a + 2:a + 6])[0]:06X}' if op == 0x4EF9 else f'opcode ${op:04X}'
    longs = {k: struct.unpack('>I', rom[a:a + 4])[0] for k, a in (('size', 0x10A), ('backup', 0x10E), ('jp', 0x116), ('us', 0x11A), ('eu', 0x11E))}
    used = len(rom)
    while used and rom[used - 1] == rom[-1]:
        used -= 1
    doc = [f'# Intake of {title}', '', 'Written by `tools/intake.py`. SHA-1 of every input: `roms.sha1` (`make roms-check`). The dumps match the list of MAME (W).', '',
           f'## Cartridge (MAME `{name}`)', '', '| ROM | Size | SHA-1 |', '|---|---|---|']
    doc += [f'| `{r["name"]}` | {int(r["size"]) // 1024} KB | `{r["sha1"]}` |' for r in wanted]
    doc += ['', f'- Header: NGH `${ngh:04X}`, backup RAM at `${longs["backup"]:06X}`, soft DIPs Japan `${longs["jp"]:06X}`, USA `${longs["us"]:06X}`, Europe `${longs["eu"]:06X}`.',
            f'- Entries: USER {entry(0x122)}, PLAYER_START {entry(0x128)}, DEMO_END {entry(0x12E)}, COIN_SOUND {entry(0x134)}.',
            f'- The program is used up to `${used - 1:06X}`, then filled with `${rom[-1]:02X}`.' if len(rom) - used >= 16 else '- The program is used up to its last bytes.',
            f'- Sound driver: {driver}.', '', '## To check', ''] + [f'- {w}' for w in warnings or ['nothing']]
    os.makedirs(os.path.join(ROOT, 'docs'), exist_ok=True)
    open(os.path.join(ROOT, 'docs', 'intake.md'), 'w').write('\n'.join(doc) + '\n')
    print('\n'.join([f'{title}: {len(found)} ROMs identified', f'sound driver: {driver}'] + [f'CHECK: {w}' for w in warnings]))


if __name__ == '__main__':
    main()
