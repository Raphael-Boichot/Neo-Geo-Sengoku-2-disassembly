#!/usr/bin/env python3
"""Tunes of the Alpha Denshi sound driver "Ver. 1.2" (Magician Lord): the music is text, one line of letters per channel.

Usage: music_text.py <M1 ROM> docs/music_table.md     (make music)
       music_text.py <M1 ROM> --dump CODE             prints the text of one tune (hexadecimal code, 04 to 1F); not for the repository

The words at $0200 point to the tune table, the FM instruments, the ADPCM-A samples and, at $020C, the effects. A tune is 11 addresses: FM 1 to 4,
ADPCM-A 1 to 6, ADPCM-B. Each channel is read until $FF. Letters read in the code: C D E F G A B notes (# sharp), R rest, < and > change of octave,
[ ] { } ( ) repeats, V volume, l / s / r left, both, right. The other letters are named in m1/names.csv.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

CHANNELS = ['FM 1', 'FM 2', 'FM 3', 'FM 4'] + [f'ADPCM-A {n}' for n in range(1, 7)] + ['ADPCM-B']


def word(rom, a):
    return rom[a] | rom[a + 1] << 8


def tune(rom, code):
    """[(address, bytes up to $FF)] of the 11 channels"""
    at = word(rom, 0x200) + 24 * code
    starts = [word(rom, at + 2 * k) for k in range(11)]
    return [(a, rom[a:rom.index(b'\xff', a)]) for a in starts]


def page(rom):
    out = ['# Tunes of the sound ROM', '',
           'Written by `tools/music_text.py` (`make music`) from the M1 ROM. The driver keeps its music as text, one string of letters per channel;',
           'no note is copied here. The sizes are in bytes.', '',
           '| Code | Address | Channels used | FM | ADPCM-A | ADPCM-B |', '|---|---|---|---:|---:|---:|']
    empty = []
    for code in range(4, 0x20):
        parts = tune(rom, code)
        used = [k for k, (_, b) in enumerate(parts) if b]
        if not used:
            empty.append(f'`${code:02X}`')
            continue
        size = [sum(len(parts[k][1]) for k in ks) for ks in (range(4), range(4, 10), (10,))]
        names = ', '.join(x for x in (f'FM {sum(k < 4 for k in used)}' if used[0] < 4 else '', f'A {sum(4 <= k < 10 for k in used)}' if any(4 <= k < 10 for k in used)
                                      else '', 'B' if 10 in used else '') if x)
        out.append(f'| `${code:02X}` | `${parts[used[0]][0]:04X}` | {names} | {size[0]} | {size[1]} | {size[2]} |')
    out += ['', 'Codes with an empty tune (they silence the music): ' + (', '.join(empty) or 'none') + '.']
    return '\n'.join(out) + '\n'


if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    with open(sys.argv[1], 'rb') as f:
        data = f.read()
    if sys.argv[2] == '--dump':
        for name, (a, b) in zip(CHANNELS, tune(data, int(sys.argv[3], 16))):
            print(f'{name:10} ${a:04X} ' + ''.join(chr(c) if 32 <= c < 127 else f'<{c:02X}>' for c in b))
    else:
        with open(sys.argv[2], 'w') as f:
            f.write(page(data))
