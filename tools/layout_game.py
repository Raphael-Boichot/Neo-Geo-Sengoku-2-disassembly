import symbols as S
SIZES = {'t': 1, 'b': 1, 'B': 1, 'w': 2, 'W': 2, 'l': 4, 'p': 4, 'q': 4}


class Records:
    # area enemy scripts (sub_00539C, table tbl_0053B2): opcode -> (bytes after it, name)
    ENEMY_OPS = {0: (0, 'end of block'), 1: (4, 'layer settings'), 2: (3, 'vertical camera move'), 3: (6, 'area event'),
                 4: (12, 'spawn'), 5: (1, 'script byte'), 6: (1, 'end of block, returns a flag'), 7: (2, 'sounds'), 8: (1, 'script argument'),
                 9: (1, 'player mode'), 10: (3, 'shake the layers')}

    def enemyscript(self, a, end, row=None):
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

    # animation script commands (Anim_CommandTable): number -> (argument cells, name)
    ANIM_OPS = {0: ('bbbb bbbb bbbb', 'three boxes'), 1: ('bbbb', 'wait'), 2: ('bbbb', 'box +$D4'), 3: ('bbbb', 'box +$E0'),
                4: ('bbbb', 'box +$C8'), 5: ('ww', 'sound, panned'), 6: ('w', 'go to entry'), 7: ('', 'end: stay on the last frame'),
                8: ('ww', 'sound'), 9: ('ww', 'sound, panned'), 10: ('ww', 'sound')}

    def anim(self, a, end, row=None):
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

    def frame(self, a, end, row=None):
        """sprite frames: a piece is group, x, y, picture ($8000 = mirrored) and 1 when another piece follows, 0 at the end"""
        while a < end:
            g, n = (int.from_bytes(self.rom[a + k:a + k + 2], 'big') for k in (0, 6))
            yield 'wwwww', f'group {g:02X} picture {n & 0x7FFF}' + (', mirrored' if n & 0x8000 else '')
            a += 10

    def picture(self, a, end, row=None):
        """columns, rows, x, y, then one line a column: tile and attributes of each row"""
        rows = int.from_bytes(self.rom[a + 2:a + 4], 'big')
        yield 'wwww', 'columns, rows, x, y'
        a += 8
        while a < end:
            yield 'w' * min(2 * rows, (end - a) // 2), ''
            a += 4 * rows

    def fixblock(self, a, end, row=None):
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

    def fixtext(self, a, end, row=None):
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

    def letters(self, a, end, row=None):
        """page of TextWriter_Letters: column, row, frames per letter, high byte of the tiles; $0D = next line, 0 = end"""
        yield 'wwww', 'column, row, frames per letter, high byte of the tiles'
        a += 8
        while a < end:
            text = self.characters(a, end, b'\x0D\x00')
            yield text, ''
            a += len(text)

    def blocks(self, a, end, row=None):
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

    def rolltext(self, a, end, row=None):
        """staff roll (StaffRoll_WriteLine): high byte and attributes of the tiles, one line of text; $FE = next line, $FF = end"""
        while a < end:
            yield 'bb', ''
            text = self.characters(a + 2, end, b'\xFE\xFF')
            yield text, ''
            a += 2 + len(text)

    def screenmap(self, a, end, row=None):
        """background map (BgLayer_LoadPictureAtY): columns, rows, first row, then a picture number for each screen, one
        line a column, from top to bottom; some maps hold one column more than their first byte says"""
        yield 'bbb', 'columns, rows, first row; one line a column'
        rows, a = self.rom[a + 1], a + 3
        while a < end:
            yield 'b' * rows, ''
            a += rows
