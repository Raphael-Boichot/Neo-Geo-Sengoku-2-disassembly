"""Rows of the data tables: symbols/data_layout.csv says how the bytes of a table are read, gen_source.py writes them that way.

Ported from the King of the Monsters 2 disassembly (tools/layout.py): fixed rows, plus the variable records of this game.

Columns: start, end (excluded), row, index, tag, fields (what a row holds, written above the table).
row    cells of one source line: b, w, l = hexadecimal byte, word, long; B, W = signed decimal; t = character;
       p = long that points into the ROM, written as a label of its target (even an odd one);
       q = tagged pointer: top byte a number, low 24 bits a ROM address, written `label+0xNN000000`;
       a number repeats (`2b 3w`). The last row may be shorter.
index  records per line, `@` first number: writes `#n` (hexadecimal) at the end of the line
       or a record kind: `enemyscript` (area enemy scripts read by sub_00539C, one command a line), `counted` (a word, the
       last index, then one pointer a line: the animation tables of dat_080004), `anim` (animation scripts read by
       Anim_Step: one entry a line, a frame or a command and its arguments), `pointers` (longs: a pointer where the
       value is a ROM address, else a number, such as $FFFFFFFF for an empty entry).
A long that points into the ROM (a pointer the tracer found) is still written as a label.
"""
import csv
import os

import symbols as S

PATH = os.path.join(S.ROOT, 'data_layout.csv')
SIZES = {'t': 1, 'b': 1, 'B': 1, 'w': 2, 'W': 2, 'l': 4, 'p': 4, 'q': 4}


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
            kind = r['row'].split()[0]
            rows = self.enemyscript(start, end) if kind == 'enemyscript' else self.counted(start, end) if kind == 'counted' else \
                self.pointer_list(start, end) if kind == 'pointers' else \
                self.anim(start, end) if kind == 'anim' else self.fixed(start, end, cells(r['row']), r['index'])
            for text, note in rows:
                self.rows[a] = (text, note)
                a += sum(SIZES[c] for c in text)
            if a != end:
                raise SystemExit(f'data_layout.csv: the rows of {r["start"]} end at {a:06X}, not {end:06X}')
        self.order = sorted(self.rows)
        self.pointers = []                              # addresses of the p cells
        self.tagged = []                                # addresses of the q cells
        self.longs = []                                 # addresses of the l cells
        self.no_long = set()                            # bytes of rows without a long: no pointer hides there
        for a, (text, _) in self.rows.items():
            if 'l' not in text and 'p' not in text and 'q' not in text:
                self.no_long.update(range(a, a + sum(SIZES[c] for c in text)))
            for c in text:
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

    # area enemy scripts (sub_00539C, table tbl_0053B2): opcode -> (bytes after it, name)
    ENEMY_OPS = {0: (0, 'end of block'), 1: (4, 'layer settings'), 2: (3, 'ambient sound task'), 3: (6, 'area event'),
                 4: (12, 'spawn'), 5: (1, 'script byte'), 6: (1, 'stop'), 7: (2, 'sounds'), 8: (1, 'script argument'),
                 9: (1, 'player mode'), 10: (3, 'scene task')}

    def enemyscript(self, a, end):
        """one command a line; a run of end-of-block bytes is one line"""
        while a < end:
            op = self.rom[a]
            if op not in self.ENEMY_OPS:
                raise SystemExit(f'data_layout.csv: unknown enemy script command {op:02X} at {a:06X}')
            if op == 0:
                n = 1
                while a + n < end and self.rom[a + n] == 0 and n < 16:
                    n += 1
                yield 'b' * n, 'end of block' if n == 1 else f'{n} ends of block'
                a += n
                continue
            size, name = self.ENEMY_OPS[op]
            if op == 4:
                name = f'spawn entry {self.rom[a + 4]}'
            yield 'b' * (1 + size), name
            a += 1 + size

    def counted(self, a, end):
        yield 'w', f'last index {int.from_bytes(self.rom[a:a + 2], "big")}'
        a += 2
        while a < end:
            yield 'p', ''
            a += 4

    # animation script commands (AnimCommandTable): number -> (argument cells, name)
    ANIM_OPS = {0: ('bbbb bbbb bbbb', 'three boxes'), 1: ('bbbb', 'wait'), 2: ('bbbb', 'box +$D4'), 3: ('bbbb', 'box +$E0'),
                4: ('bbbb', 'box +$C8'), 5: ('ww', 'sound, panned'), 6: ('w', 'go to entry'), 7: ('', 'end: stay on the last frame'),
                8: ('ww', 'sound'), 9: ('ww', 'sound, panned'), 10: ('ww', 'sound')}

    def anim(self, a, end):
        """one entry a line: frame = duration byte and frame address; command = $FFFF00nn, then its arguments"""
        while a < end:
            v = int.from_bytes(self.rom[a:a + 4], 'big')
            if v >= 0xFFFF0000 and (v & 0xFFFF) in self.ANIM_OPS:
                args, name = self.ANIM_OPS[v & 0xFFFF]
                if v & 0xFFFF == 6:
                    name += f' {int.from_bytes(self.rom[a + 4:a + 6], "big")}'
                yield 'l', f'command {v & 0xFFFF}: {name}'
                a += 4
                for part in args.split():
                    if a < end:
                        yield part[:max(1, min(len(part), (end - a) // SIZES[part[0]]))], ''
                        a += SIZES[part[0]] * len(part)
            else:
                yield 'q', f'{v >> 24} ticks'
                a += 4

    def pointer_list(self, a, end):
        while a < end:
            v = int.from_bytes(self.rom[a:a + 4], 'big')
            yield ('p', '') if 0x200 <= v < len(self.rom) else ('l', '')
            a += 4
