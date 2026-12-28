#!/usr/bin/env python3
"""Write m1/m1.asm (z80asm) from the sound program ROM: recursive trace, names of m1/names.csv, tables as bytes.

Usage: gen_m1.py <M1 ROM> m1/names.csv m1/m1.asm
For the drivers "Ver 3.0 by MAKOTO" (King of the Monsters 2, Sengoku 2), "Ver 2.0a by MAKOTO" (Robo Army, Last Resort, Mutation Nation) and
"Ver 2.0 by Mr.Pac" (Pulstar, Cyber Lip), which are versions of one program, and for the Alpha Denshi driver of Magician Lord. The addresses are in game.json (sound): see tools/sound_setup.py.
The music data is not copied: the source includes it from the dump (see the Makefile).
"""
import csv
import sys

import config
import z80dis

SOUND = config.game('sound', 'gen_m1.py')
JUMPS = [(config.number(a), n) for a, n in (SOUND[k] for k in ('system_commands', 'music_opcodes') if k in SOUND)]     # tables of 3-byte jp instructions
MORE = [config.number(SOUND['checksum_return'])] if 'checksum_return' in SOUND else []     # loaded in IX, reached by jp (ix)
DEAD = [config.number(a) for a in SOUND.get('dead', [])]             # code that nothing refers to, found by reading the gaps
DATA = config.sound_data(SOUND)                                      # parts of the ROM that hold music
MUSIC = DATA[-1][0]                                                  # the program and its tables end here


def trace(rom, roots):
    code, targets, todo = {}, set(), list(roots)
    while todo:
        a = todo.pop()
        while a not in code:
            i = z80dis.decode(rom, a)
            if i is None:
                sys.exit(f'unknown instruction at {a:04X}')
            code[a] = i
            if i.target is not None and i.target < MUSIC:   # one jump goes to RAM ($FFFD)
                targets.add(i.target)
                todo.append(i.target)
            if i.kind == 'jpind' or (i.kind in ('ret', 'jp', 'jr') and not i.cond):
                break
            a += i.size
    return code, targets


def incbin(part, names):
    r, name = names.get(DATA[part][0]), f'build/m1_music{part or ""}.bin'
    return ([f'; {r["name"]} [{r["tag"]}] {r["note"]}'] if r else []) + [f'; the bytes come from the dump ({name})', f'\tincbin "{name}"']


def main(rom_name, names_csv, out_name):
    rom = open(rom_name, 'rb').read()
    names = {int(r['addr'], 16): r for r in csv.DictReader(open(names_csv))}
    tables = [t + 3 * n for t, count in JUMPS for n in range(count)]
    code, targets = trace(rom, [0, 8, 0x10, 0x18, 0x20, 0x28, 0x38, 0x66] + MORE + tables)
    live = set(code)
    more, more_targets = trace(rom, [a for a in DEAD if a not in code])
    for a, i in more.items():
        code.setdefault(a, i)
    targets |= more_targets
    inside = {a + k for a, i in code.items() for k in range(1, i.size)}
    if inside & (set(code) | targets | set(names)):
        sys.exit('label or instruction inside an instruction: ' + ' '.join(f'{a:04X}' for a in sorted(inside & (set(code) | targets | set(names)))))
    starts = {first for first, _ in DATA}
    refs = {v for i in code.values() for kind, v in i.refs if kind != 'addr' and 0x2000 <= v < MUSIC and v not in inside and not any(first <= v < end for first, end in DATA)}
    labels = {a: f'loc_{a:04X}' for a in targets if a < MUSIC}
    labels.update({a: f'dat_{a:04X}' for a in refs if a not in labels and a not in code})
    labels.update({a: r['name'] for a, r in names.items()})

    def value(v):
        return labels[v] if v in refs and v in labels else z80dis.h16(v)

    out = [f'; {config.C["title"]}, sound program ({SOUND["rom"]}), Z80. Written by tools/gen_m1.py: do not edit, change m1/names.csv.',
           '; "not referenced": code that nothing in the program reaches.', '\torg 0']
    a = 0
    while a < MUSIC:
        part = next((n for n, (first, _) in enumerate(DATA) if first == a), None)
        if part is not None:
            out += incbin(part, names)
            a = DATA[part][1]
            continue
        if a in labels:
            r = names.get(a)
            if r:
                out.append(f'; {r["name"]} [{r["tag"]}] {r["note"]}'.rstrip())
            out.append(f'{labels[a]}:')
        if a in code:
            i = code[a]
            text = i.text.replace('{T}', labels.get(i.target, z80dis.h16(i.target or 0))).replace('{N}', value(i.refs[0][1]) if i.refs else '')
            out.append(f'\t{text}\t; {a:04X}' + ('' if a in live else ' not referenced'))
            a += i.size
            continue
        end = a + 1
        while end < MUSIC and end not in labels and end not in code and end - a < 16 and end not in starts:
            end += 1
        out.append('\tdefb ' + ','.join(z80dis.h8(v) for v in rom[a:end]) + f'\t; {a:04X}')
        a = end
    out += incbin(len(DATA) - 1, names) + ['']
    open(out_name, 'w').write('\n'.join(out))
    print(f'{len(code)} instructions ({len(code) - len(live)} not referenced), {sum(i.size for i in code.values())} bytes of code, '
          f'{len(names)} names, {len(labels)} labels')


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
