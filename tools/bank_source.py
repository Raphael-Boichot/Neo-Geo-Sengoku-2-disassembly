#!/usr/bin/env python3
"""Program ROMs seen through the window at $200000 (Pulstar's P2): writes their source, and builds the ROM back from it.

Usage: bank_source.py source      roms/mvs -> src/bank<N>.s, one file for each half of 1 MB      (make bank-source)
       bank_source.py check       src/bank<N>.s -> build/<rom>, compared with the original       (make bank-check)

These banks hold no code but sprite frames. "bank_frames" in game.json gives, for each half, the frame tables: [address, number of the sprite bank].
A frame table is one pointer a frame, up to the first frame. A frame: width and height in tiles, offsets Y and X, hit box (4 bytes), then one long
for each tile (tile number, palette, flips). A byte in no table and no frame is written as it is, with the comment "no table".
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

ORG, HALF = 0x200000, 0x100000


def halves(data):
    return [data[a:a + HALF] for a in range(0, len(data), HALF)]


def load(folder):
    data = b''.join(open(os.path.join(folder, f), 'rb').read() for f, _ in config.C['banks'])
    return bytes(data[i ^ 1] for i in range(len(data)))


def raw(b, a, z, out):
    """bytes in no table and no frame; a long run of one value becomes one line"""
    if z - a >= 16 and len(set(b[a:z])) == 1:
        out.append(f'\t.fill\t{z - a},1,0x{b[a]:02X}\t| {ORG + a:06X}')
        return
    for p in range(a, z, 16):
        out.append('\tdc.b\t' + ','.join(f'0x{v:02X}' for v in b[p:min(p + 16, z)]) + f'\t| {ORG + p:06X}' + ('  no table' if p == a else ''))


def half_source(b, number, tables):
    word = lambda a: b[a] << 8 | b[a + 1]
    long = lambda a: word(a) << 16 | word(a + 2)
    names, blocks = {}, []
    for at, bank in tables:
        at = config.number(at) - ORG
        end, n = HALF, 0
        while at + 4 * n < end:
            p = long(at + 4 * n) - ORG
            if not 0 <= p < HALF:
                break
            end = min(end, p) if p > at else end
            names.setdefault(p, f'Bank{bank}_Frame{n}')
            n += 1
        names[at] = f'Bank{bank}_Frames'
        blocks.append((at, at + 4 * n, 'table'))
    for p, name in names.items():
        if '_Frames' not in name:
            blocks.append((p, p + 8 + 4 * b[p] * b[p + 1], 'frame'))
    out, at = [f'| Half {number} of the banked program ROM, seen at $200000. Written by tools/bank_source.py: do not edit.', f'\t.org\t0'], 0
    for a, z, kind in sorted(blocks):
        if a < at:
            sys.exit(f'half {number}: the {kind} at {ORG + a:06X} overlaps the block before it')
        if a > at:
            raw(b, at, a, out)
        out.append(f'{names[a]}:')
        if kind == 'table':
            for p in range(a, z, 4):
                out.append(f'\tdc.l\t{names[long(p) - ORG]}+0x{ORG:X}\t| {ORG + p:06X}')
        else:
            signed = [v - 256 if v > 127 else v for v in b[a + 2:a + 8]]
            out.append(f'\tdc.b\t{b[a]},{b[a + 1]},' + ','.join(map(str, signed)) + f'\t| {ORG + a:06X}  {b[a]} x {b[a + 1]}')
            for p in range(a + 8, z, 32):
                out.append('\tdc.l\t' + ','.join(f'0x{long(q):X}' for q in range(p, min(p + 32, z), 4)))
        at = z
    if at < HALF:
        raw(b, at, HALF, out)
    frames = sum(1 for x in blocks if x[2] == 'frame')
    return '\n'.join(out) + '\n', frames


def source():
    for n, (b, tables) in enumerate(zip(halves(load('roms/mvs')), config.game('bank_frames', 'bank_source.py'))):
        text, frames = half_source(b, n, tables)
        with open(f'src/bank{n}.s', 'w') as f:
            f.write(text)
        print(f'src/bank{n}.s: {len(tables)} frame tables, {frames} frames, {text.count("no table")} pieces in no table')


def check():
    os.makedirs('build', exist_ok=True)
    data = b''
    for n in range(len(config.game('bank_frames', 'bank_source.py'))):
        o, out = f'build/bank{n}.o', f'build/bank{n}.bin'
        subprocess.run(['m68k-linux-gnu-as', '-m68000', '--register-prefix-optional', '-o', o, f'src/bank{n}.s'], check=True)
        subprocess.run(['m68k-linux-gnu-ld', '-e', '0', '--oformat', 'binary', '-Ttext', '0', '-o', out, o], check=True)
        data += open(out, 'rb').read()
    swapped, at, bad = bytes(data[i ^ 1] for i in range(len(data))), 0, 0
    for name, size in config.C['banks']:
        size = config.number(size)
        part = swapped[at:at + size]
        same = part == open(os.path.join('roms/mvs', name), 'rb').read()
        with open(os.path.join('build', name), 'wb') as f:
            f.write(part)
        print(('OK  ' if same else 'DIFFERENT'), name)
        bad += not same
        at += size
    sys.exit(bad)


if __name__ == '__main__':
    if len(sys.argv) != 2 or sys.argv[1] not in ('source', 'check'):
        sys.exit(__doc__)
    {'source': source, 'check': check}[sys.argv[1]]()
