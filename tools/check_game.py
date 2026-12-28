"""Sengoku 2 only, called by tools/check_repo_consistency.py: the figures and the checks that the other games do not have."""
import csv
import filecmp
import os
import re
import subprocess
import sys
import tempfile

AREAS = {'eng': [(0x000000, 0x00AC66)], 'ply': [(0x00AC66, 0x0119F8)], 'ene': [(0x0119F8, 0x0304A0)], 'scr': [(0x0304A0, 0x1000000)]}
NOT_SYMBOLS = {'Crom_to_png',          # MATLAB tool of the Neo-Geo-Sengoku-2-Red-Blood repository
               'OBJ_X'}                # planned name in the roadmap


def table(path):
    return list(csv.DictReader(open(path, newline='')))


def facts(F):
    lay = table('symbols/data_layout.csv')
    F['layout_tables'] = len(lay)
    F['layout_bytes'] = sum(int(r['end'], 16) - int(r['start'], 16) for r in lay)
    for kind in ('enemyscript', 'anim', 'counted', 'frame', 'picture'):
        F[f'layout_{kind}'] = sum(r['row'] == kind for r in lay)
    F['layout_states'] = sum(r['fields'].startswith('state transitions') for r in lay)
    F['m1_insns'] = sum(1 for line in open('m1/m1.asm') if line.startswith('\t') and not line.startswith(('\tdefb', '\torg', '\tincbin')) and '; ' in line)
    F['m1_names'] = len(table('m1/names.csv'))
    F['unused_pictures'] = len(table('docs/unreached/unused_pictures.csv'))
    samples = table('m1/samples.csv')
    F['samples'] = sum(1 for r in samples if r['codec'])
    F['sample_pieces'] = sum(1 for r in samples if not r['inside'])
    F['modules'] = len(table('symbols/modules.csv'))
    F['pointer_cells'] = sum(int(r['count']) for r in table('symbols/pointers.csv'))
    # a step of a dead routine names that routine in its note: it is part of its block
    F['dead_blocks'] = sum('_Unused' in r['name'] and not re.search(r'(?<!same as )\b\w+_Unused\w+', r['note']) for r in table('symbols/rom_names.csv'))
    F['sound_commands'] = len(table('docs/sound_commands.csv'))


def check(ok, bad, roundtrip):
    numbers = {int(h, 16) for h in re.findall(r'^number \$([0-9A-F]+)', open('tools/hints.txt').read(), re.M)}
    both = [a for r in table('symbols/pointers.csv')
            for a in range(int(r['start'], 16), int(r['start'], 16) + int(r['count']) * int(r['step']), int(r['step'])) if a in numbers]
    if both:
        bad('pointers', 'an address in symbols/pointers.csv and a number in tools/hints.txt: ' + ', '.join(f'${a:06X}' for a in both[:8]))
    else:
        ok('pointers', 'no long is both an address and a number')
    if not roundtrip:
        return
    with tempfile.TemporaryDirectory() as tmp:
        r = subprocess.run([sys.executable, 'tools/relocate.py', 'src', tmp], capture_output=True, text=True)
        if r.returncode:
            bad('relocate', 'tools/relocate.py failed: ' + r.stderr[-300:])
        else:
            ok('relocate', 'every module can be moved (the MAME comparison is tools/reloc_compare.sh)')
        for name, tool in (('m1/m1.asm', ['gen_m1.py', 'roms/mvs/040-m1.m1', 'm1/names.csv', 'm1.asm']),
                           ('docs/dead_code.md', ['dead_code.py', 'dead_code.md', 'not_seen.md']), ('docs/not_seen.md', None),
                           ('docs/music_table.md', ['music.py', 'roms/mvs/040-m1.m1', 'music_table.md'])):
            out = os.path.join(tmp, os.path.basename(name))
            if tool:
                subprocess.run([sys.executable, 'tools/' + tool[0], *(a if '/' in a else os.path.join(tmp, a) for a in tool[1:])], capture_output=True)
            if os.path.exists(out) and filecmp.cmp(out, name, shallow=False):
                ok('fresh', name)
            else:
                bad('fresh', f'{name} is not what its tool writes (make m1-source, dead-code, music)')
    r = subprocess.run(['make', '-s', 'roms-rebuild'], capture_output=True, text=True)
    if r.returncode or r.stdout.count('OK') != 8 or 'DIFF' in r.stdout:
        bad('roms', 'make roms-rebuild: ' + (r.stdout + r.stderr)[-300:])
    else:
        ok('roms', 'M1, S1, C1-C4, V1-V2 rebuilt from their sources, SHA-1 as roms.sha1')
