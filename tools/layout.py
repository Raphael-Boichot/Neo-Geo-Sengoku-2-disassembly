"""Rows of the data tables: symbols/data_layout.csv says how the bytes of a table are read, gen_source.py writes them that way.

Ported from the King of the Monsters 2 disassembly (tools/layout.py), fixed rows only.

Columns: start, end (excluded), row, index, tag, fields (what a row holds, written above the table).
row    cells of one source line: b, w, l = hexadecimal byte, word, long; B, W = signed decimal; t = character;
       a number repeats (`2b 3w`). The last row may be shorter.
index  records per line, `@` first number: writes `#n` (hexadecimal) at the end of the line
A long that points into the ROM (a pointer the tracer found) is still written as a label.
"""
import csv
import os

import symbols as S

PATH = os.path.join(S.ROOT, 'data_layout.csv')
SIZES = {'t': 1, 'b': 1, 'B': 1, 'w': 2, 'W': 2, 'l': 4}


def cells(text):
    out = ''
    for part in text.split():
        out += part[-1] * int(part[:-1] or 1)
    return out


class Layout:
    """rows: address of the first byte -> (cells, comment); order: the addresses; heads: start -> (tag, fields)"""

    def __init__(self, rom):
        self.rom, self.rows, self.heads = rom, {}, {}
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
            for text, note in self.fixed(start, end, cells(r['row']), r['index']):
                self.rows[a] = (text, note)
                a += sum(SIZES[c] for c in text)
            if a != end:
                raise SystemExit(f'data_layout.csv: the rows of {r["start"]} end at {a:06X}, not {end:06X}')
        self.order = sorted(self.rows)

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
