"""Settings of the game being disassembled, read from game.json at the root of the repository.

Every tool of the shared kit takes its game-specific values from here, so that the tools stay identical in all the repositories.
GAME_JSON=<file> selects another file (tests, other builds of the same game).

A game with two different programs (AES and MVS dumps, revisions) keeps one folder per extra version, with its own game.json, roms.sha1,
hints.txt, symbols/, src/, docs/ and coverage/. Its Makefile has these lines, and `make -C <folder> check` works as in the root:
  export GAME_DIR := $(CURDIR)
  T := ../tools
  HINTS := hints.txt
  include ../Makefile
GAME_DIR is that folder; without it everything is read at the root of the repository. The tools and symbols/bios/ are shared, never copied.
"""
import json
import os

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.abspath(os.environ.get('GAME_DIR') or REPO)      # folder of the version being worked on
HINTS = os.path.join(ROOT, 'hints.txt') if ROOT != REPO else os.path.join(REPO, 'tools', 'hints.txt')
PATH = os.environ.get('GAME_JSON') or os.path.join(ROOT, 'game.json')
DEFAULTS = {
    'title': 'Neo Geo game',
    'set': '',                      # MAME set name
    'program': [],                  # [file, size] of the P ROMs, in the order they are joined (linear, up to 1 MB)
    'banks': [],                    # P ROMs switched at $200000: not traced, tools/bank_source.py writes their source
    'bank_frames': [],              # for each 1 MB half of them, its tables of sprite frames: [address, number of the sprite bank]
    'builds': {},                   # other versions of the game (AES program, revision, prototype): tools/port.py
    'size': None,                   # bytes of the joined program; default: the size of the file given to the tool
    'base_register': 'a5',          # register that holds the base of the work RAM for the whole program ('a6' in Magician Lord)
    'a5_base': None,                # address held in it; default: the `lea $10xxxx,a5` that makes more than half of them, else none
    'foreign_a5': [],               # [first, end] ranges of code that use this register for something else (security code of the cartridge)
    'last_used': None,              # first byte of the final $FF fill; default: found in the ROM
    'pointer_scan_end': None,       # the scan for code pointers hidden in data stops here; default: last_used
    'find_spawners': True,          # look for task spawners (routines that receive the address of a routine in a0)
    'free_run': 72,                 # shortest run of $FF taken as free space
    'fill_below': 1024,             # free runs shorter than this move with their block (.fill), the others absorb moves (.org)
    'unused_tail': None,            # first byte of the leftover bytes at the end of the program that nothing reads: `make relocate` may push them out
    'immediates': 'routines',       # 'routines': move.l #n is an address only when a routine starts there
                                    # 'fields': decided by the object field that receives it (pointer_fields)
    'state_field': r'(\$[0-9a-f]+)?\(a6\)',   # regular expression: where `move.l #routine` stores the next routine of an object
    'pointer_fields': [], 'pointer_or_number_fields': [], 'speeds': [], 'data_register_pointers': [],
    'cover_runs': {},               # more runs for `mame.py cover`: {name: {variable of mame_run.lua: value}}, for instance a forced start on each stage;
                                    # LAST = its length in frames. A run that writes in memory is forced: name it forced_...
    'speculative_pointers': 'movea',  # 'movea' or 'all': immediates followed by the speculative pass
}


def load(path=PATH):
    c = dict(DEFAULTS)
    if os.path.exists(path):
        given = json.load(open(path))
        unknown = [k for k in given if k not in DEFAULTS and k not in ('graphics', 'samples', 'sound', 'ngh', 'comment')]
        if unknown:
            raise SystemExit(f'game.json: unknown key {", ".join(unknown)}')
        c.update(given)
    return c


def game(key, tool):
    """A part of game.json that a tool cannot work without."""
    if not C.get(key):
        raise SystemExit(f'{tool}: game.json has no "{key}" yet')
    return C[key]


def number(v):
    return int(v, 16) if isinstance(v, str) else v


def sound_data(sound):
    """[(first byte, end)] of the parts of the sound ROM that hold music: "data" is one address (music up to the end) or a list of [first, end]"""
    d = sound['data']
    return [(number(a), number(b)) for a, b in d] if isinstance(d, list) else [(number(d), 0x1000000)]


C = load()

if __name__ == '__main__':          # config.py sound.rom [prefix]: one value, for the Makefile
    import sys
    value = C
    for part in sys.argv[1].split('.'):
        value = value.get(part) if isinstance(value, dict) else None
    if value is None:
        sys.exit(f'game.json has no {sys.argv[1]} yet')
    print((sys.argv[2] if len(sys.argv) > 2 else '') + str(value))
