#!/usr/bin/env python3
"""V ROM samples: cut the two ROMs along m1/samples.csv, and join the pieces back.

Usage: samples.py extract ROM_DIR m1/samples.csv OUT_DIR   (one .adpcm per piece, and a .wav of each sample to listen to)
       samples.py build   m1/samples.csv IN_DIR OUT_DIR    (the .adpcm pieces -> the V ROMs of game.json)

The .adpcm files are the source: they hold the ROM bytes. The .wav files are only decoded copies (4-bit ADPCM loses detail, so a
WAV encoded again would not give the same bytes).
samples.csv: start,end in units of 256 bytes, counted through the V ROMs in order; codec A (ADPCM-A, 18.5 kHz) or B (ADPCM-B, `rate` in Hz, the
most used in the tunes); `inside` = the sample is a part of this larger one, so it makes no piece of its own.
"""
import csv
import os
import struct
import sys
import wave

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

ROMS = [(f, config.number(n)) for f, n in config.game('samples', 'samples.py')]
RATE_A = 18519
STEPS = [16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230,
         253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552]
INDEX_A = (-1, -1, -1, -1, 2, 5, 7, 9)
FACTOR_B = (57, 57, 57, 57, 77, 102, 128, 153)


def nibbles(data):
    for b in data:
        yield b >> 4
        yield b & 15


def decode_a(data):
    acc = step = 0
    out = []
    for n in nibbles(data):
        d = STEPS[step] * (2 * (n & 7) + 1) // 8
        acc = (acc - d if n & 8 else acc + d) & 0xFFF          # 12-bit accumulator that wraps
        step = max(0, min(48, step + INDEX_A[n & 7]))
        out.append((acc - 0x1000 if acc & 0x800 else acc) * 16)
    return out


def decode_b(data):
    acc, step = 0, 127
    out = []
    for n in nibbles(data):
        d = (2 * (n & 7) + 1) * step // 8
        acc = max(-32768, min(32767, acc - d if n & 8 else acc + d))
        step = max(127, min(24576, step * FACTOR_B[n & 7] // 64))
        out.append(acc)
    return out


def pieces(table):
    with open(table, newline='') as f:
        rows = [r for r in csv.DictReader(f) if not r['inside']]
    at = 0
    for r in rows:
        a, e = int(r['start'], 16), int(r['end'], 16)
        if a != at:
            sys.exit(f'{table}: hole or overlap at {at:04X}')
        at = e + 1
        yield a, e, r, f"{r['start']}-{r['end']}"
    if at * 256 != sum(size for _, size in ROMS):
        sys.exit(f'{table}: ends at {at:04X}')


def extract(rom_dir, table, out):
    data = b''.join(open(os.path.join(rom_dir, name), 'rb').read() for name, _ in ROMS)
    os.makedirs(out, exist_ok=True)
    for a, e, r, name in pieces(table):
        part = data[a * 256:(e + 1) * 256]
        with open(f'{out}/{name}.adpcm', 'wb') as f:
            f.write(part)
        if r['codec']:
            pcm = decode_a(part) if r['codec'] == 'A' else decode_b(part)
            with wave.open(f'{out}/{name}.wav', 'wb') as w:
                w.setparams((1, 2, int(r['rate'] or RATE_A), 0, 'NONE', ''))
                w.writeframes(struct.pack(f'<{len(pcm)}h', *pcm))


def build(table, src, out):
    data = b''
    for a, e, _, name in pieces(table):
        part = open(f'{src}/{name}.adpcm', 'rb').read()
        if len(part) != (e + 1 - a) * 256:
            sys.exit(f'{name}.adpcm: {len(part)} bytes, expected {(e + 1 - a) * 256}')
        data += part
    os.makedirs(out, exist_ok=True)
    at = 0
    for name, size in ROMS:
        with open(os.path.join(out, name), 'wb') as f:
            f.write(data[at:at + size])
        at += size


if __name__ == '__main__':
    if len(sys.argv) != 5 or sys.argv[1] not in ('extract', 'build'):
        sys.exit(__doc__)
    {'extract': extract, 'build': build}[sys.argv[1]](*sys.argv[2:])
