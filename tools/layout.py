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
       `frame`, `picture` (sprites, see docs/objects.md), `fixblock` (Fix_DrawBlock), `fixtext` (Fix_PrintText and
       Fix_DrawRegionBlock), `letters` and `blocks` (pages of TextWriter_Letters and TextWriter_Blocks),
       `rolltext` (staff roll), `screenmap` (pictures of a background, screen by screen)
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
                getattr(self, kind)(start, end) if kind in self.RECORDS else self.fixed(start, end, cells(r['row']), r['index'])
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

    RECORDS = ('anim', 'frame', 'picture', 'fixblock', 'fixtext', 'letters', 'blocks', 'rolltext', 'screenmap')

    # area enemy scripts (sub_00539C, table tbl_0053B2): opcode -> (bytes after it, name)
    ENEMY_OPS = {0: (0, 'end of block'), 1: (4, 'layer settings'), 2: (3, 'vertical camera move'), 3: (6, 'area event'),
                 4: (12, 'spawn'), 5: (1, 'script byte'), 6: (1, 'end of block, returns a flag'), 7: (2, 'sounds'), 8: (1, 'script argument'),
                 9: (1, 'player mode'), 10: (3, 'shake the layers')}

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

    def frame(self, a, end):
        """sprite frames: a piece is group, x, y, picture ($8000 = mirrored) and 1 when another piece follows, 0 at the end"""
        while a < end:
            g, n = (int.from_bytes(self.rom[a + k:a + k + 2], 'big') for k in (0, 6))
            yield 'wwwww', f'group {g:02X} picture {n & 0x7FFF}' + (', mirrored' if n & 0x8000 else '')
            a += 10

    def picture(self, a, end):
        """columns, rows, x, y, then one line a column: tile and attributes of each row"""
        rows = int.from_bytes(self.rom[a + 2:a + 4], 'big')
        yield 'wwww', 'columns, rows, x, y'
        a += 8
        while a < end:
            yield 'w' * min(2 * rows, (end - a) // 2), ''
            a += 4 * rows

    def pointer_list(self, a, end):
        while a < end:
            v = int.from_bytes(self.rom[a:a + 4], 'big')
            yield ('p', '') if 0x200 <= v < len(self.rom) else ('l', '')
            a += 4

    def word(self, a):
        return int.from_bytes(self.rom[a:a + 2], 'big')

    def fixblock(self, a, end):
        """fix layer block (Fix_DrawBlock): VRAM address, columns - 1, rows - 1, then one line of tiles a row"""
        while a < end:
            columns, rows = self.rom[a + 2] + 1, self.rom[a + 3] + 1
            yield 'wbb', f'VRAM address, {columns} columns, {rows} rows'
            for _ in range(rows):
                yield 'w' * columns, ''
            a += 4 + 2 * columns * rows

    def characters(self, a, end, stops):
        """cells of a text up to and with the next control byte of stops, or up to end"""
        text = ''
        while a < end:
            c = self.rom[a]
            text += 't' if 0x20 <= c < 0x7F and c not in b'"\\' else 'b'
            a += 1
            if c in stops:
                break
        return text

    def fixtext(self, a, end):
        """texts (Fix_PrintText): VRAM address, high byte of the tiles, characters; $0D = next line, $FE = another text
        follows, $FF = end. A text drawn by Fix_DrawRegionBlock has $FFFF after its address, and a second $FF there or
        after a character string selects the tall letters or the end of an odd-sized text."""
        start = True
        while a < end:
            if start:
                if end - a < 4:                                 # filler up to an even address
                    yield 'b' * (end - a), 'filler'
                    return
                region = self.word(a + 2) == 0xFFFF
                tall = region and self.rom[a + 4] == 0xFF
                head = 'wwb' if region else 'wb'
                yield head, 'VRAM address' + (', block of the region' if region else '') + \
                    (', tall letters' if tall else ', high byte of the tiles')
                a += sum(SIZES[c] for c in head)
            text = self.characters(a, end, b'\x0D\xFE\xFF')
            yield text, ''
            a += len(text)
            start = self.rom[a - 1] in (0xFE, 0xFF)

    def letters(self, a, end):
        """page of TextWriter_Letters: column, row, frames per letter, high byte of the tiles; $0D = next line, 0 = end"""
        yield 'wwww', 'column, row, frames per letter, high byte of the tiles'
        a += 8
        while a < end:
            text = self.characters(a, end, b'\x0D\x00')
            yield text, ''
            a += len(text)

    def blocks(self, a, end):
        """page of TextWriter_Blocks: size of a block, column, row, frames per block; one line of tiles a block;
        $000D = next line, 0 = end"""
        size = self.rom[a] * self.rom[a + 1]
        yield 'bbwww', 'columns and rows of a block, column, row, frames per block'
        a += 8
        while a < end:
            v = self.word(a)
            if v in (0, 0x0D):
                yield 'w', 'end' if v == 0 else 'next line'
                a += 2
            else:
                yield 'w' * size, ''
                a += 2 * size

    def rolltext(self, a, end):
        """staff roll (StaffRoll_WriteLine): high byte and attributes of the tiles, one line of text; $FE = next line, $FF = end"""
        while a < end:
            yield 'bb', ''
            text = self.characters(a + 2, end, b'\xFE\xFF')
            yield text, ''
            a += 2 + len(text)

    def screenmap(self, a, end):
        """background map (BgLayer_LoadPictureAtY): columns, rows, first row, then a picture number for each screen, one
        line a column, from top to bottom; some maps hold one column more than their first byte says"""
        yield 'bbb', 'columns, rows, first row; one line a column'
        rows, a = self.rom[a + 1], a + 3
        while a < end:
            yield 'b' * rows, ''
            a += rows
