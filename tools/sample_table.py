#!/usr/bin/env python3
"""Write m1/samples.csv from the sample records of the sound program: the cut that samples.py follows.

Usage: sample_table.py M1_ROM ROM_DIR m1/names.csv m1/samples.csv

The records are found by the names of their tables in names.csv (tools/sound_setup.py puts them there):
  drivers "by MAKOTO" and "by Mr.Pac": EffectBank18, EffectBank1A (11 bytes, ADPCM-A) and VoiceBank19, VoiceBank1B (26 bytes, ADPCM-B);
  Alpha Denshi driver ("format": "text" in game.json): the tables at the addresses held at $0204 (6 bytes, ADPCM-A) and $0206 (8, ADPCM-B).
Units are 256 bytes, counted through the V ROMs in order. When the ADPCM-B samples have their own ROMs, "samples_b" in the sound
settings of game.json is the size of the ADPCM-A ROMs in front of them.
Column played_by: the records that hold the sample (A12 = ADPCM-A record 12; "part" = the piece it repeats by itself).
A table of the MAKOTO and Mr.Pac drivers is read up to its first impossible record: what follows it is other data. Records that cut the ROM in equal blocks of 128 KB
are the developers' test of the whole ROM: they are listed by the tool and kept out of the cut.
A codec set by hand in a row without record is kept when the table is written again.
What no record holds becomes a row without codec: listen to these, a sample nobody plays is an undocumented find.
"""
import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

CLOCK_B = 8000000 / 144 / 65536                                  # Hz per unit of the ADPCM-B frequency register


def word(rom, at):
    return rom[at] | rom[at + 1] << 8


def records(rom, names):
    """(codec, number, start, end, rate or None, is a part) of every record"""
    if config.game('sound', 'sample_table.py').get('format') == 'text':
        first_a, first_b, first_fm = word(rom, 0x204), word(rom, 0x206), word(rom, 0x202)
        for n in range((first_b - first_a) // 6):
            yield 'A', n, word(rom, first_a + 6 * n), word(rom, first_a + 6 * n + 2), None, False
        for n in range((first_fm - first_b) // 8):
            o = first_b + 8 * n
            yield 'B', n, word(rom, o), word(rom, o + 2), word(rom, o + 4), False
        return
    order = sorted(names.values())
    for table, codec, size, letter in (('EffectBank18', 'A', 11, ''), ('EffectBank1A', 'A', 11, 'x'),
                                       ('VoiceBank19', 'B', 26, ''), ('VoiceBank1B', 'B', 26, 'x')):
        if table not in names:
            continue
        end = min([a for a in order if a > names[table]] or [len(rom)])
        for n in range((end - names[table]) // size):
            o = names[table] + size * n
            rate = word(rom, o + 10) if codec == 'B' else None
            yield codec, letter + str(n), word(rom, o + 1), word(rom, o + 3), rate, False
            if rom[o + 5]:
                yield codec, letter + str(n), word(rom, o + 6), word(rom, o + 8), rate, True


def main(m1, rom_dir, names_csv, out):
    rom = open(m1, 'rb').read()
    names = {}
    with open(names_csv, newline='', encoding='utf-8') as f:
        for r in csv.DictReader(f):
            names[r['name']] = int(r['addr'], 16)
    roms = [(f, config.number(n)) for f, n in config.game('samples', 'sample_table.py')]
    total = sum(size for _, size in roms) // 256
    shift = config.number(config.game('sound', 'sample_table.py').get('samples_b', 0)) // 256
    limit = {'A': shift or total, 'B': total - shift}
    text = config.game('sound', 'sample_table.py').get('format') == 'text'      # the size of these tables is known
    found, over, tests = {}, set(), []
    for codec, n, a, e, rate, part in records(rom, names):
        table = codec + str(n)[:1] * (str(n)[:1] == 'x')
        if table in over:
            continue
        if e < a or e >= limit[codec]:
            if text:
                print(f'  record {codec}{n} is impossible: {a:04X}-{e:04X}')
            elif not part:
                over.add(table)
                print(f'  table {table} read up to record {n}, which is {a:04X}-{e:04X}')
            continue
        if e == a:
            continue
        if a % 512 == 0 and e == a + 511:
            tests.append(codec + str(n))
            continue
        at = shift if codec == 'B' else 0
        users, rates = found.setdefault((a + at, e + at, codec), ([], []))
        users.append(f'{codec}{n}' + (' part' if part else ''))
        if rate:
            rates.append(rate)
    rows, at, cuts = [], 0, 0
    keep = None
    for a, e, codec in sorted(found, key=lambda k: (k[0], -k[1])):
        users, rates = found[a, e, codec]
        rate = str(round(max(sorted(set(rates)), key=rates.count) * CLOCK_B)) if rates else ''
        inside = ''
        if e < at:
            inside = keep
        elif a < at:                                             # starts in one sample and ends after it: the piece is what is left
            users = users + [f'from {a:04X}']
            a, cuts = at, cuts + 1
        if a > at:
            rows.append([f'{at:04X}', f'{a - 1:04X}', '', '', '', ''])
        if not inside:
            keep, at = f'{a:04X}-{e:04X}', e + 1
        rows.append([f'{a:04X}', f'{e:04X}', codec, rate, inside, ' '.join(users) if len(users) < 9 else ' '.join(users[:8]) + ' ...'])
    if at < total:
        rows.append([f'{at:04X}', f'{total - 1:04X}', '', '', '', ''])
    data = b''.join(open(os.path.join(rom_dir, f), 'rb').read() for f, _ in roms)
    unused = 0
    for r in rows:
        if not r[2]:
            piece = data[int(r[0], 16) * 256:(int(r[1], 16) + 1) * 256]
            empty = len(set(piece)) < 3
            r[5] = 'empty' if empty else 'no record' if len(piece) > 256 else 'one block between two samples'
            unused += 0 if empty else len(piece)
    if os.path.exists(out):
        with open(out, newline='', encoding='utf-8') as f:
            hand = {(r['start'], r['end']): r for r in csv.DictReader(f) if r['codec']}
        for r in rows:
            if not r[2] and (r[0], r[1]) in hand:
                r[2:] = [hand[r[0], r[1]][k] for k in ('codec', 'rate', 'inside', 'played_by')]
    with open(out, 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f, lineterminator='\n')
        w.writerow(['start', 'end', 'codec', 'rate', 'inside', 'played_by'])
        w.writerows(rows)
    print(f'{out}: {sum(1 for r in rows if r[2])} samples ({sum(1 for r in rows if r[4])} inside another, {cuts} overlapping), '
          f'{unused:,} bytes that are not empty and in no record')
    if tests:
        print(f'  {len(tests)} records of 128 KB blocks, a test of the whole ROM: {tests[0]} to {tests[-1]}')


if __name__ == '__main__':
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])
