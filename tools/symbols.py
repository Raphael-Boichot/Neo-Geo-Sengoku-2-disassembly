"""Load the name tables in symbols/*.csv (adapted from the SP-S2 disassembly).

Files (one row per address, `addr,name,tag,note`, addr in hex without `$`):
  symbols/rom_names.csv        routines, tables and data of the P ROM
  symbols/ram.csv              game work RAM ($100000-$10F2FF)
  symbols/bios/ram.csv         BIOS RAM read or written by games (NeoGeoDev wiki names, W)
  symbols/bios/registers.csv   memory-mapped registers
  symbols/bios/register_aliases.csv  write names of registers (REG_WATCHDOG)
  symbols/bios/cart_header.csv cartridge program header fields read by the BIOS
  symbols/bios/bios_calls.csv  BIOS call slots at $C00402-$C004D4 (absolute symbols here)
Tags: W = public documentation (NeoGeoDev wiki), C = confirmed: read in the code or seen in
MAME (the docs say MAME when it ran), I = inferred, ? = doubt.
"""
import csv
import os

import config

# GAME_SYMBOLS: names of another build of the same game (older revision, prototype)
ROOT = os.environ.get('GAME_SYMBOLS') or os.path.join(config.ROOT, 'symbols')
SHARED = os.path.join(config.REPO, 'symbols')     # bios/ is the same for every version of the game


NOTES = {}      # address -> (tag, note) of every loaded name


def load(name):
    rows = {}
    path = os.path.join(ROOT, name)
    if not os.path.exists(path) and name.startswith('bios/'):
        path = os.path.join(SHARED, name)
    if not os.path.exists(path):
        return rows
    names = set()
    with open(path, newline='') as f:
        for r in csv.DictReader(f):
            a = int(r['addr'], 16)
            if a in rows:
                raise SystemExit(f'{name}: address {a:06X} named twice')
            if r['name'] in names:
                raise SystemExit(f'{name}: name {r["name"]} used twice')
            if r['tag'] not in ('W', 'C', 'I', '?'):
                raise SystemExit(f'{name}: bad tag {r["tag"]!r} at {a:06X}')
            names.add(r['name'])
            rows[a] = r['name']
            NOTES[a] = (r['tag'], r.get('note', ''))
    return rows



ROM_NAMES = load('rom_names.csv')
REGISTERS = load('bios/registers.csv')
RAM = load('ram.csv')
for _a, _n in load('bios/ram.csv').items():
    if _a in RAM:
        raise SystemExit(f'ram.csv: {_a:06X} is a BIOS RAM address (symbols/bios/ram.csv)')
    RAM[_a] = _n
CART = load('bios/cart_header.csv')
BIOS_CALLS = load('bios/bios_calls.csv')


def load_scoped(name):
    """symbols/ram_scoped.csv: RAM shared by several subsystems (the BIOS reuses its work areas per
    screen): addr,name,tag,first,last,note - the name applies to instructions from first to last."""
    rows = []
    path = os.path.join(ROOT, name)
    if not os.path.exists(path):
        return rows
    with open(path, newline='') as f:
        for r in csv.DictReader(f):
            if r['tag'] not in ('W', 'C', 'I', '?'):
                raise SystemExit(f'{name}: bad tag {r["tag"]!r} at {r["addr"]}')
            rows.append((int(r['addr'], 16), int(r['first'], 16), int(r['last'], 16), r['name']))
    for i, (a, f1, l1, n1) in enumerate(rows):
        if a in RAM:
            raise SystemExit(f'{name}: {a:06X} has a global name in ram.csv')
        for a2, f2, l2, n2 in rows[i + 1:]:
            if n1 == n2 and a != a2:
                raise SystemExit(f'{name}: name {n1} used for two addresses')
            if a == a2 and f1 <= l2 and f2 <= l1:
                raise SystemExit(f'{name}: {a:06X} scopes {n1} and {n2} overlap')
    return rows


def load_write_aliases(name):
    """symbols/register_aliases.csv: addr,name,tag,use,note - a second name for a register, used for
    the instructions that write it (use = write): $300001 reads the DIP switches, a write kicks the
    watchdog. The address must already have a name in registers.csv."""
    rows = {}
    path = os.path.join(ROOT, name)
    if not os.path.exists(path):
        return rows
    with open(path, newline='') as f:
        for r in csv.DictReader(f):
            a = int(r['addr'], 16)
            if a not in REGISTERS or r['use'] != 'write' or a in rows:
                raise SystemExit(f'{name}: bad alias {r["name"]} at {a:06X}')
            if r['tag'] not in ('W', 'C', 'I', '?'):
                raise SystemExit(f'{name}: bad tag {r["tag"]!r} at {a:06X}')
            rows[a] = r['name']
    return rows


REGISTER_WRITE_ALIASES = load_write_aliases('bios/register_aliases.csv')
RAM_SCOPED = load_scoped('ram_scoped.csv')
_seen = {}
for _file, _table in (('rom_names.csv', ROM_NAMES), ('bios/bios_calls.csv', BIOS_CALLS), ('registers.csv', REGISTERS),
                      ('register_aliases.csv', REGISTER_WRITE_ALIASES), ('ram.csv', RAM),
                      ('cart_header.csv', CART), ('ram_scoped.csv', {a: n for a, _, _, n in RAM_SCOPED})):
    for _name in _table.values():
        if _name in _seen:   # one assembler symbol: a clash makes the generator fall back to raw words
            raise SystemExit(f'name {_name} is in both {_seen[_name]} and {_file}')
        _seen[_name] = _file
ABS_SYMBOLS = dict(REGISTERS)
ABS_SYMBOLS.update(RAM)


def load_regions():
    """symbols/regions.csv: (start, end, name, tag) for named blocks (tables, call table)."""
    path = os.path.join(ROOT, 'regions.csv')
    if not os.path.exists(path):
        return []
    with open(path, newline='') as f:
        return [(int(r['start'], 16), int(r['end'], 16), r['name'], r['tag']) for r in csv.DictReader(f)]


REGIONS = load_regions()
# blocks whose bytes are a table: never shown as text
TABLE_RANGES = [(s, e) for s, e, n, _ in REGIONS if 'Table' in n and 'call' not in n]


def load_modules():
    """symbols/modules.csv: (start address, file, description), in address order."""
    path = os.path.join(ROOT, 'modules.csv')
    if not os.path.exists(path):
        return []
    with open(path, newline='') as f:
        return sorted((int(r['start'], 16), r['file'], r['description']) for r in csv.DictReader(f))


MODULES = load_modules()


def load_pointers():
    """symbols/pointers.csv: (start, count, step) of the tables of ROM addresses in the data, beyond the code pointers
    the generator finds alone; reader = the instruction that loads them;
    step = bytes from one address to the next (more than 4 in tables of records)."""
    path = os.path.join(ROOT, 'pointers.csv')
    if not os.path.exists(path):
        return []
    with open(path, newline='') as f:
        return [(int(r['start'], 16), int(r['count']), int(r['step'])) for r in csv.DictReader(f)]


POINTERS = load_pointers()


def load_comments(name):
    """symbols/comments.csv: addr,comment - a line comment for the instruction (or data line) that
    starts at addr, or for the first line of a data block. The generator puts it after the address comment;
    it changes no byte."""
    rows = {}
    path = os.path.join(ROOT, name)
    if not os.path.exists(path):
        return rows
    with open(path, newline='') as f:
        for r in csv.DictReader(f):
            a = int(r['addr'], 16)
            if a in rows:
                raise SystemExit(f'{name}: address {a:06X} commented twice')
            if '|' in r['comment'] or '\n' in r['comment'] or not r['comment'].strip():
                raise SystemExit(f'{name}: bad comment at {a:06X}')
            rows[a] = r['comment'].strip()
    return rows


COMMENTS = load_comments('comments.csv')


def load_constants(name):
    """symbols/constants.csv: name,value,note - the few ROM addresses that the tools themselves need."""
    path = os.path.join(ROOT, name)
    if not os.path.exists(path):
        return {}
    with open(path, newline='') as f:
        return {r['name']: int(r['value'], 16) for r in csv.DictReader(f)}


CONSTANTS = load_constants('constants.csv')


def load_auto(name):
    """auto_names.csv (other builds only, written by tools/port.py): addr,name - the automatic label (loc_ADDR...) that
    the same place has in the retail source, so that the sources can be compared line by line."""
    path = os.path.join(ROOT, name)
    if not os.path.exists(path):
        return {}
    with open(path, newline='') as f:
        return {int(r['addr'], 16): r['name'] for r in csv.DictReader(f)}


AUTO_NAMES = load_auto('auto_names.csv')
AUTO_SUFFIX = os.environ.get('GAME_SUFFIX', '')       # end of the automatic labels that have no retail counterpart
