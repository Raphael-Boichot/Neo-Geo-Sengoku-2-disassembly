#!/usr/bin/env python3
"""Join, rebuild and check the ROMs of game.json (called by the Makefile).

  build.py prom      the program dumps joined in build/prom.mame (MAME order)
  build.py program   assemble src/, cut it into the P ROMs, compare each with roms.sha1
  build.py sound     assemble m1/m1.asm with the music data of the dump, compare
  build.py compare DIR FILE...   compare rebuilt files with roms.sha1
"""
import hashlib
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

ROMS = 'roms/mvs'


def swap(b):
    return bytes(b[i ^ 1] for i in range(len(b)))


def compare(folder, names):
    want = {os.path.basename(p): s for s, p in (line.split() for line in open('roms.sha1')) if p.startswith(ROMS)}
    bad = 0
    for n in names:
        same = hashlib.sha1(open(os.path.join(folder, n), 'rb').read()).hexdigest() == want[n]
        print(('OK   ' if same else 'DIFF ') + n)
        bad += not same
    return bad


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ''
    os.makedirs('build/roms', exist_ok=True)
    program = [(n, config.number(s)) for n, s in config.C['program']]
    if cmd == 'prom':
        open('build/prom.mame', 'wb').write(b''.join(open(f'{ROMS}/{n}', 'rb').read() for n, _ in program))
    elif cmd == 'program':
        subprocess.run('m68k-linux-gnu-as -m68000 --register-prefix-optional -I src -al=build/p1.lst -o build/p1.o src/p1.s'.split(), check=True)
        subprocess.run('m68k-linux-gnu-ld -Ttext=0 -e 0x122 --oformat binary -o build/p1.bin build/p1.o'.split(), check=True)
        image, at = swap(open('build/p1.bin', 'rb').read()), 0
        for n, size in program:
            open(f'build/roms/{n}', 'wb').write(image[at:at + size])
            at += size
        if len(image) != at:
            sys.exit(f'the program is {len(image)} bytes, the P ROMs {at}')
        sys.exit(compare('build/roms', [n for n, _ in program]))
    elif cmd == 'sound':
        sound = config.game('sound', 'build.py')
        rom = open(f'{ROMS}/{sound["rom"]}', 'rb').read()
        for n, (first, end) in enumerate(config.sound_data(sound)):
            open(f'build/m1_music{n or ""}.bin', 'wb').write(rom[first:end])
        subprocess.run(['z80asm', '-o', f'build/roms/{sound["rom"]}', 'm1/m1.asm'], check=True)
        sys.exit(compare('build/roms', [sound['rom']]))
    elif cmd == 'compare':
        sys.exit(compare(sys.argv[2], sys.argv[3:]))
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
