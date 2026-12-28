"""Rows of the data tables: symbols/data_layout.csv says how the bytes of a table are read, gen_source.py writes them that way.
Shared kit: identical in every game. The records of one game only go in tools/layout_game.py.

Columns: start, end (excluded), row, index, tag, fields (what a row holds, written above the table).
row    cells of one source line: b, w, l = hexadecimal byte, word, long; B, W = signed decimal; t = character;
       p = long that points into the ROM, written as a label of its target (even an odd one);
       q = tagged pointer: top byte a number, low 24 bits a ROM address, written `label+0xNN000000`;
       a number repeats (`2b 3w`). The last row may be shorter.
index  records per line, `@` first number: writes `#n` (hexadecimal) at the end of the line
       or a record kind: `counted` (a word, the last index, then one pointer a line), `pointers` (longs: a pointer where the
       value is a ROM address, else a number), or a kind of tools/layout_game.py: a class Records whose public methods
       (self, start, end, row) yield (cells, comment) for each line.
"""
import csv
import os

import symbols as S

try:
    from layout_game import Records
except ModuleNotFoundError as e:
    if e.name != 'layout_game':
        raise

    class Records:
        """no record kind of its own"""

PATH = os.path.join(S.ROOT, 'data_layout.csv')
SIZES = {'t': 1, 'b': 1, 'B': 1, 'w': 2, 'W': 2, 'l': 4, 'p': 4, 'q': 4}


def cells(text):
    out = ''
    for part in text.split():
        out += part[-1] * int(part[:-1] or 1)
    return out


class Layout(Records):
    """rows: address of the first byte -> (cells, comment); order: the addresses; heads: start -> (tag, fields)"""

    def __init__(self, rom):
        self.rom, self.rows, self.heads = rom, {}, {}
        self.pointers, self.tagged, self.longs, self.no_long = [], [], [], set()
        last = 0
        if not os.path.exists(PATH):
            self.order = []
            return
        for r in csv.DictReader(open(PATH, newline='')):
            start, end = int(r['start'], 16), int(r['end'], 16)
            if start < last or end <= start or r['tag'] not in ('C', 'W', 'I', '?'):
                raise SystemExit(f'data_layout.csv: bad row at {r["start"]}')
            last = end
            self.heads[start] = (r['tag'], r['fields'])
            a = start
            kind = r['row'].split()[0]
            if kind == 'counted':
                rows = self.counted(start, end)
            elif kind == 'pointers':
                rows = self.pointer_list(start, end)
            elif not kind.startswith('_') and callable(vars(Records).get(kind)):
                rows = getattr(self, kind)(start, end, r['row'])
            else:
                rows = self.fixed(start, end, cells(r['row']), r['index'])
            for text, note in rows:
                self.rows[a] = (text, note)
                a += sum(SIZES[c] for c in text)
            if a != end:
                raise SystemExit(f'data_layout.csv: the rows of {r["start"]} end at {a:06X}, not {end:06X}')
        self.order = sorted(self.rows)
        for a, (text, _) in self.rows.items():
            self.no_long.update(range(a, a + sum(SIZES[c] for c in text)))      # nothing else in a described row is an address
            for c in text:
                if c in 'lpq':
                    self.no_long.discard(a)
                if c == 'p':
                    self.pointers.append(a)
                if c == 'q':
                    self.tagged.append(a)
                if c == 'l':
                    self.longs.append(a)
                a += SIZES[c]

    def fixed(self, a, end, row, index):
        step, _, first = index.partition('@')
        n = int(first or '0', 16)
        while a < end:
            text = ''
            for c in row:                                       # the last row can be shorter
                if a < end:
                    text += c
                    a += SIZES[c]
            yield text, f'#{n:02X}' if step else ''
            n += int(step or 0)

    def counted(self, a, end):
        yield 'w', f'last index {int.from_bytes(self.rom[a:a + 2], "big")}'
        a += 2
        while a < end:
            yield 'p', ''
            a += 4

    def pointer_list(self, a, end):
        while a < end:
            v = int.from_bytes(self.rom[a:a + 4], 'big')
            yield ('p', '') if 0x200 <= v < len(self.rom) else ('l', '')
            a += 4

    def word(self, a):
        return int.from_bytes(self.rom[a:a + 2], 'big')

    def long(self, a):
        return int.from_bytes(self.rom[a:a + 4], 'big')
