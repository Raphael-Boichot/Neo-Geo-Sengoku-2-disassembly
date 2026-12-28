#!/usr/bin/env python3
"""Long MAME jobs that need nobody: start them in the background and read one short summary at the end.

  mame.py cover [SECONDS] [RUN...]
                             coverage by breakpoints: the attract mode and bots with several seeds, one and two players, in parallel.
                             Writes coverage/<run>.txt and prints the count. SECONDS of game time per run (default 300).
                             The runs of `cover_runs` (game.json) are added. More arguments: only the runs whose name starts with one of them.
  mame.py probe ADDR[=V,V...] [FRAME] [run]
                             hidden switches: sets each bit of the byte ADDR (hex) in its own run, the other bits kept, from FRAME on (default 2600: the RAM test of the
                             system ROM must be over), takes the same pictures as a run without it, and writes build/probe/<ADDR>.png
                             (one row per bit) with the share of changed pixels. `run`: attract or play (default both).
                             ADDR=FF,01 tries these whole values (hex) instead of the bits, for a program that compares the byte.

Needs MAME (variable MAME) and MAME_ROMS (default mame/roms) with neogeo.zip and the game set. JOBS: runs at a time (default: CPU cores).
A picture that changes is a lead, not a proof: a bot run can diverge by timing alone. The row "again" is a second run without any bit:
when it differs from the first, the pictures of that run cannot be compared. Every result of `probe` is "forced".
ROMPOKES (see mame_run.lua) is passed on: ROMPOKES=FF=DB mame.py probe 103988 tries the bits with a switch of the ROM turned on.
"""
import concurrent.futures as cf
import glob
import os
import shutil
import struct
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import config    # noqa: E402

MAME = os.environ.get('MAME') or shutil.which('mame') or '/usr/games/mame'
ROMS = os.path.abspath(os.environ.get('MAME_ROMS') or ('mame/roms' if os.path.isdir('mame/roms') else os.path.join(config.REPO, 'mame', 'roms')))
JOBS = int(os.environ.get('JOBS') or os.cpu_count() or 1)


def tiles():
    """Size of the sprite ROMs and their first hole, for mame_tiles.lua"""
    rows = [(config.number(r[0]), config.number(r[4]) // 64) for r in (config.C.get('graphics') or {}).get('sprites', [])]
    if not rows:
        return {}
    end = max(f + n for f, n in rows)
    hole = next(((a + n, b - 1) for (a, n), (b, _) in zip(rows, rows[1:]) if a + n < b), (end, end))
    return {'TILES_IN_ROM': str(end), 'TILES_HOLE_LO': str(hole[0]), 'TILES_HOLE_HI': str(hole[1])}


def run(script, env, snaps=None, debug=False, limit=7200):
    """One MAME run in its own folders. Returns '' or the error."""
    with tempfile.TemporaryDirectory() as w:
        args = [MAME, config.C['set'], '-bios', 'euro', '-rompath', ROMS, '-cfg_directory', w + '/cfg', '-nvram_directory', w + '/nv',
                '-snapshot_directory', snaps or w + '/snap', '-video', 'none', '-sound', 'none', '-nothrottle', '-skip_gameinfo',
                '-autoboot_script', os.path.join(HERE, script)] + (['-debug', '-debugger', 'none'] if debug else [])
        try:
            r = subprocess.run(args, env=dict(os.environ, **tiles(), **env), capture_output=True, text=True, timeout=limit)
        except subprocess.TimeoutExpired:
            return 'stopped: too long'
        return '' if r.returncode == 0 else f'MAME exit status {r.returncode} ' + (r.stdout + r.stderr)[-300:]


def cover(seconds, only=()):
    import trace as T
    raw = open('build/prom.mame', 'rb').read()
    rom = bytes(raw[i ^ 1] for i in range(len(raw)))
    t = T.trace(rom, T.load_hints(config.HINTS))
    starts = set(t.insn)
    inside = {a + k for a, i in t.insn.items() for k in range(2, i.size, 2)}
    # even longs anywhere that point into the code area at a place the tracer did not reach: code that it may have missed
    top = max(starts)
    more = {v for a in range(0, len(rom) - 3, 2) for v in [struct.unpack_from('>I', rom, a)[0] & 0xFFFFFF]
            if v % 2 == 0 and 0x400 <= v <= top and v not in starts and v not in inside}
    os.makedirs('build', exist_ok=True)
    os.makedirs('coverage', exist_ok=True)
    open('build/covlist.txt', 'w').write('\n'.join(f'{a:X}' for a in sorted(starts | more)))
    base = {'COVLIST': os.path.abspath('build/covlist.txt'), 'BASE': os.path.join(HERE, 'mame_run.lua'), 'LAST': str(seconds * 60), 'STEP': '100000000'}
    runs = {'attract': {}, **{f'bot{s}': {'BOT': '1', 'SEED': str(s)} for s in (1, 2, 3)},
            **{f'bot{s}_2p': {'BOT': '1', 'SEED': str(s), 'P2': '1'} for s in (4, 5)},
            **config.C['cover_runs']}
    runs = {n: e for n, e in runs.items() if not only or n.startswith(tuple(only))}
    if not runs:
        sys.exit('no such run: see cover_runs in game.json')

    def one(name):
        out = os.path.abspath(f'build/cov_{name}.txt')
        if os.path.exists(out):
            os.remove(out)
        return run('mame_blockcov.lua', dict(base, COVOUT=out, **runs[name]), debug=True), out
    ran = set()
    with cf.ThreadPoolExecutor(JOBS) as ex:
        for name, (err, out) in zip(runs, ex.map(one, runs)):
            seen = set(open(out).read().split()) if os.path.exists(out) else set()
            if err or len(seen) < 100:
                print(f'{name}: FAILED, {len(seen)} addresses, not kept. {err}')
                continue
            shutil.copyfile(out, f'coverage/{name}.txt')
            ran |= {int(a, 16) for a in seen}
            print(f'{name}: {len(seen)} addresses')
    print(f'{len(ran & starts)} of {len(starts)} traced instructions ran; {len(ran - starts)} outside the trace (make missed)')


def probe(addr, frame, modes, values=()):
    from PIL import Image, ImageChops, ImageDraw
    shots = [frame + n for n in (60, 300, 900, 1800)]
    out = f'build/probe/{addr:06X}'
    shutil.rmtree(out, ignore_errors=True)
    jobs = {(m, b): None for m in modes for b in ['none', 'again'] + (list(range(8)) if not values else [f'={v:02X}' for v in values])}

    def one(job):
        mode, bit = job
        env = {'SHOTS': ','.join(map(str, shots)), 'LAST': str(shots[-1] + 5)}
        if mode == 'play':
            env['BOT'] = '1'
        if bit not in ('none', 'again'):
            env.update(POKES=f'{addr:X}|{1 << bit:X}' if isinstance(bit, int) else f'{addr:X}{bit}', POKES_AT=str(frame))
        return run('mame_run.lua', env, os.path.abspath(f'{out}/{mode}_{bit}'))
    with cf.ThreadPoolExecutor(JOBS) as ex:
        errors = dict(zip(jobs, ex.map(one, jobs)))

    def pictures(job):
        found = [glob.glob(f'{out}/{job[0]}_{job[1]}/**/boot_{f:05d}.png', recursive=True) for f in shots]
        return [Image.open(p[0]).convert('RGB') if p else None for p in found]
    w, h, left = 320, 224, 70
    sheet = Image.new('RGB', (left + len(shots) * (w + 4), len(jobs) * (h + 4)), 'white')
    draw = ImageDraw.Draw(sheet)
    base = {m: pictures((m, 'none')) for m in modes}
    for y, job in enumerate(jobs):
        cells, line = pictures(job), []
        draw.text((4, y * (h + 4) + 8), f'{job[0]}\n{job[1] if isinstance(job[1], str) else "bit %d" % job[1]}', fill='black')
        for x, (p, q) in enumerate(zip(cells, base[job[0]])):
            if p is None:
                line.append('no picture')
                continue
            sheet.paste(p.resize((w, h)) if p.size != (w, h) else p, (left + x * (w + 4), y * (h + 4)))
            if q is None or p.size != q.size:
                line.append('?')
                continue
            d = ImageChops.difference(p, q).convert('L').point(lambda v: 255 if v else 0)
            line.append(f'{100 * d.histogram()[255] / (p.size[0] * p.size[1]):.0f} %')
        print(f'{job[0]:8}{str(job[1]):6}' + ' '.join(f'{c:>10}' for c in line) + (f'  FAILED: {errors[job]}' if errors[job] else ''))
    sheet.save(f'{out}.png')
    print(f'{out}.png')


def main():
    a = sys.argv[1:]
    if a[:1] == ['cover']:
        cover(next((int(x) for x in a[1:] if x.isdigit()), 300), [x for x in a[1:] if not x.isdigit()])
    elif a[:1] == ['probe'] and len(a) > 1:
        modes = [m for m in a[2:] if m in ('attract', 'play')] or ['attract', 'play']
        frame = next((int(x) for x in a[2:] if x.isdigit()), 2600)
        where, _, values = a[1].partition('=')
        probe(int(where, 16), frame, modes, [int(v, 16) for v in values.split(',') if v])
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
