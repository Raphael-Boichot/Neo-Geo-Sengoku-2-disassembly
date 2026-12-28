#!/usr/bin/env python3
"""Generate reassemblable 68000 source (GNU as, Motorola syntax) for the 68000 program of a
Neo Geo game and check that it rebuilds byte for byte (shared kit, merged from King of the Monsters 2 and Sengoku 2).

Usage: gen_source.py <build/prom.mame (P ROMs joined, MAME word-swapped)> <out_dir> [hints.txt]

Writes <out_dir>/p1.s (or one file per module and p1.s including them), neogeo.inc and ram.inc.  Any instruction that the
assembler would encode differently from the original (e.g. it silently picks
MOVEQ for MOVE.L #imm) is kept as raw words with the instruction in a comment.
"""
import bisect
import collections
import os
import re
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config         # noqa: E402
import layout as D    # noqa: E402
import symbols as S  # noqa: E402
import trace as T    # noqa: E402

BASE, SIZE = T.BASE, T.SIZE
AS = ['m68k-linux-gnu-as', '-m68000', '--register-prefix-optional']
LD = ['m68k-linux-gnu-ld', '-Ttext=0x000000', '-e', '0x000122', '--oformat', 'binary']
MAIN = 'p1.s'

COND = re.compile(r'^(b(hi|ls|cc|hs|cs|lo|ne|eq|vc|vs|pl|mi|ge|lt|gt|le|ra|sr)|db\w+)')
_TEXT_CAND = re.compile(rb'[ -!#-\[\]-~]{5,}')
_LETTERS = re.compile(rb'[A-Za-z ]')


class _TextRun:
    """Printable run that reads as text: at least 60 % letters or spaces and
    3 letters, so numeric tables in the $20-$7E range are not taken as text."""
    @staticmethod
    def _ok(m):
        g = m.group()
        letters = len(_LETTERS.findall(g))
        if any(all(g[i + k + 1] - g[i + k] == 1 for k in range(10)) for i in range(len(g) - 10)):
            return False                    # long counting run (ramp table), not text ("12345678" stays)
        return letters >= 0.6 * len(g) and sum(c.isalpha() for c in g.decode()) >= 3

    def match(self, b):
        m = _TEXT_CAND.match(b)
        return m if m and self._ok(m) else None

    def search(self, b):
        for m in _TEXT_CAND.finditer(b):
            if self._ok(m):
                return m
        return None


TEXT_RUN = _TextRun()


def swap(b):
    return bytes(b[i ^ 1] for i in range(len(b)))


FOREIGN_A5 = [(config.number(a), config.number(b)) for a, b in config.C['foreign_a5']]     # code with another a5
A5_BASE = config.number(config.C['a5_base'])      # found by setup() when game.json does not give it
A4_BASE = None
REG = config.C['base_register']     # the register that holds A5_BASE
LAST_USED = config.number(config.C['last_used'])            # first byte of the final fill, found by setup()
PTR_END = config.number(config.C['pointer_scan_end'])
FILL_BELOW = config.C['fill_below']
BY_FIELD = T.BY_FIELD
MIN_PTR = 0x200         # ROM pointers below the header end are not taken as labels (small numbers)

# instructions whose immediate long can be the address of a routine; in and, add, sub it is a mask or a number
ADDRESS_MOVES = ('move.l', 'movea.l', 'cmpi.l', 'cmpa.l')


def setup(rom, t):
    """Values that game.json leaves out: base of a5 and end of the used part of the ROM."""
    global A5_BASE, LAST_USED, PTR_END
    if A5_BASE is None:
        found = collections.Counter()
        for ins in t.insn.values():
            mm = re.match(r'^(?:#)?\$(1[0-9a-f]{5})(?:\.l)?, ' + REG + '$', ins.op_str)
            if mm and ins.mnemonic in ('lea.l', 'lea', 'movea.l'):
                found[int(mm.group(1), 16)] += 1
        if found:
            print(REG + ' bases:', ', '.join(f'${a:06X} x{n}' for a, n in found.most_common()))
            if 2 * found.most_common(1)[0][1] > sum(found.values()):
                A5_BASE = found.most_common(1)[0][0]
            else:
                print(f'{REG} is an ordinary register in this game: no RAM base (set base_register or a5_base in game.json if that is wrong)')
    if LAST_USED is None:
        n = len(rom)
        while n and rom[n - 1] == rom[-1] and rom[-1] in (0x00, 0xFF):
            n -= 1
        LAST_USED = BASE + n
    if PTR_END is None:
        PTR_END = LAST_USED


def ram_kind(v):
    if 0x100000 <= v < 0x110000:
        return 'ram'
    return None


def code_ptr(t, v):
    """A ROM value written as a label: an instruction start past the header."""
    return MIN_PTR <= v < LAST_USED and v in t.insn


def routine_ptr(t, v):
    """Same for a value found in data or in an immediate: it must also start a routine (nothing falls into it),
    or numbers such as the speed $00020000 would be written as labels."""
    if not code_ptr(t, v):
        return False
    prev = t.owner[v - BASE - 1]
    return prev is None or t.insn[prev].mnemonic in T.STOPPERS or t.insn[prev].mnemonic.startswith('bra')


class Gen:
    def __init__(self, rom, t):
        self.rom = rom
        self.t = t
        self.kinds, _ = T.summary(rom, t)
        self.labels = {}
        self.ptr_longs = set()     # data offsets holding a ROM pointer
        self.ram_used = {}         # RAM address -> name used in the source
        self.comments_used = set()  # addresses of symbols/comments.csv placed on an instruction
        self.ram_scoped_used = {}  # scoped RAM name -> address (symbols/ram_scoped.csv)
        self.layout = D.Layout(rom)
        self.collect()
        self.a4_known = set()

    def track_a4(self):
        """Instructions where a4 = A4_BASE: from `lea $D08000,a4` until a4 is
        written again or the flow ends. A routine entry starts with a4 known
        only when every call or jump to it comes from a known point."""
        seeds = set(self.t.hints.get('a4', ()))   # entries proven by reading the code (tools/hints.txt)
        while True:
            known, on = set(), False
            for a in sorted(self.t.insn):
                ins = self.t.insn[a]
                lab = self.labels.get(a, '')
                if lab:
                    srcs = [x for x, _ in self.t.refs.get(a, ()) if x in self.t.insn]
                    if lab.startswith('loc_') and on:
                        pass                       # fall-through into a local label
                    else:
                        on = a in seeds
                if on:
                    known.add(a)
                op = ins.op_str.replace(' ', '')
                writes_a4 = op.endswith(',a4') or (ins.mnemonic.startswith('movem') and op.startswith('(a7)+')
                                                   and 'a4' in op) or (ins.mnemonic.startswith('exg') and 'a4' in op)
                if writes_a4:
                    on = ins.mnemonic.startswith('lea') and '$d08000.l' in op
                if ins.mnemonic in ('rts', 'rte', 'rtr', 'jmp') or ins.mnemonic.startswith('bra'):
                    on = False
            new = set()
            for a in self.labels:
                srcs = [x for x, k in self.t.refs.get(a, ()) if x in self.t.insn and k == 'code']
                refs = self.t.refs.get(a, set())
                # a jsr/jmp (label,pc) is also recorded as a data reference: ignore that one
                others = [x for x, k in refs if k != 'code' and (x, 'code') not in refs]
                if srcs and not others and all(x in known for x in srcs):
                    new.add(a)
            if new <= seeds:
                return known
            seeds |= new

    # ------------------------------------------------------------ labels
    def want(self, addr, kind):
        if not T.in_rom(addr) or (addr < MIN_PTR and addr not in self.t.insn):
            return
        off = addr - BASE
        own = self.t.owner[off]
        if own is not None and own != addr:
            addr, kind = own, 'code'          # mid-instruction: label owner
        if addr in self.labels:
            return
        if addr in S.ROM_NAMES:
            name = S.ROM_NAMES[addr]
        elif addr in S.AUTO_NAMES:
            name = S.AUTO_NAMES[addr]
        elif own is not None:
            name = ('sub_' if kind == 'call' else 'loc_') + f'{addr:06X}' + S.AUTO_SUFFIX
        elif kind == 'table':
            name = f'tbl_{addr:06X}{S.AUTO_SUFFIX}'
        else:
            name = f'dat_{addr:06X}{S.AUTO_SUFFIX}'
        self.labels[addr] = name

    def collect(self):
        t = self.t
        vec = struct.unpack('>32I', self.rom[:0x80])
        for v in vec[1:]:
            if v < LAST_USED and v in t.insn:
                self.want(v, 'code')
        for a, ins in t.insn.items():
            mn = ins.mnemonic
            if ins.operands and ins.operands[-1].type == T.m.M68K_OP_BR_DISP:
                self.want(t.branch_target(ins), 'call' if mn.startswith('bsr') else 'code')
            v, kind = t.ea_target(ins)
            if v is not None and T.in_rom(v):
                self.want(v, 'call' if mn == 'jsr' else
                          ('table' if '(pc, d' in ins.op_str else 'data'))
            for mm in re.finditer(r'#\$([0-9a-f]+)', ins.op_str):
                v = int(mm.group(1), 16)
                if BY_FIELD:
                    if a not in t.hints.get('number', ()) and mn.endswith('.l') and T.in_rom(v) and T.imm_is_pointer(ins, v) and v >= MIN_PTR:
                        if code_ptr(t, v):
                            self.want(v, 'code')
                        elif v % 2 == 0 and v < LAST_USED and self.kinds[v - BASE] in 'DF' and t.owner[v - BASE] is None:
                            self.want(v, 'data')
                elif mn in ADDRESS_MOVES and routine_ptr(t, v) and a not in t.hints.get('number', ()):
                    self.want(v, 'code')
                elif a in t.hints.get('address', ()):
                    self.want(v, 'data')
        for tbl, (_, n, _) in t.tables.items():
            self.want(tbl, 'table')
            for i in range(n):
                self.ptr_longs.add(tbl - BASE + 4 * i)
                self.want(struct.unpack('>I', self.rom[tbl - BASE + 4 * i:tbl - BASE + 4 * i + 4])[0], 'code')
        for start, n, step in S.POINTERS:             # tables of data addresses (symbols/pointers.csv)
            for off in range(start - BASE, start - BASE + step * n, step):
                self.ptr_longs.add(off)
                v = struct.unpack('>I', self.rom[off:off + 4])[0]
                self.want(v, 'code' if v in t.insn else 'data')
        # longs inside data that hold the address of a traced routine (code pointers, I); $0000FFxx are pairs of
        # words (0, small negative number), not the few routines of that page
        for off in range(0x200, PTR_END - 3, 2):
            if any(self.kinds[off + k] != 'D' for k in range(4)) or off in self.ptr_longs or \
                    off + BASE in t.hints.get('number', ()) or off + BASE in self.layout.no_long:
                continue
            v = struct.unpack('>I', self.rom[off:off + 4])[0]
            if routine_ptr(t, v) and not 0xFF00 <= v < 0x10000 and (off - 2) not in self.ptr_longs:
                self.ptr_longs.add(off)
                self.want(v, 'code')
        # cells of the layout: p = pointer, q = pointer with a number in its top byte; in 'fields' mode, l cells that hold an address
        for a in self.layout.longs if BY_FIELD else ():
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
            if 0x200 <= v < BASE + SIZE and v % 2 == 0 and v & 0xFFFF and a not in t.hints.get('number', ()) and \
                    (v in t.insn or (self.kinds[v - BASE] == 'D' and t.owner[v - BASE] is None)) and a - BASE not in self.ptr_longs:
                self.ptr_longs.add(a - BASE)
                self.want(v, 'code' if v in t.insn else 'data')
        self.tagged = {}
        for a in self.layout.tagged:
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
            self.tagged[a - BASE] = v
            self.ptr_longs.add(a - BASE)
            self.want(v & 0xFFFFFF, 'data')
        for a in self.layout.pointers:
            self.ptr_longs.add(a - BASE)
            self.want(struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0], 'data')
        # named instructions that nothing references (dead code, entries reached only from tables) still get their label
        for a in S.ROM_NAMES:
            if T.in_rom(a) and a in self.t.insn and self.t.owner[a - BASE] == a:
                self.want(a, 'code')
        for a in self.layout.heads:                   # tables of symbols/data_layout.csv
            self.want(a, 'data')
        self.ptr_sorted = sorted(self.ptr_longs)

    def ram(self, v):
        name = S.RAM.get(v)
        if name is None:
            here = getattr(self, 'cur_addr', None)
            for a, first, last, n in S.RAM_SCOPED:
                if a == v and here is not None and first <= here <= last:
                    self.ram_scoped_used[n] = v
                    return n
            name = f'{ram_kind(v)}_{v:06X}'
        self.ram_used[v] = name
        return name

    def ref(self, addr):
        """Symbolic expression for a ROM address."""
        if addr in self.labels:
            return self.labels[addr]
        off = addr - BASE
        own = self.t.owner[off] if 0 <= off < SIZE else None
        if own is not None and own in self.labels:
            return f'{self.labels[own]}+{addr - own}'
        return f'0x{addr:06X}'

    # ------------------------------------------------------- instructions
    def conv(self, ins):
        self.cur_addr = ins.address
        mn, op = ins.mnemonic, ins.op_str
        t = self.t
        if ins.operands and ins.operands[-1].type == T.m.M68K_OP_BR_DISP:
            tgt = t.branch_target(ins)
            op = re.sub(r'\$[0-9a-f]+$', self.ref(tgt), op)

        def pcrel(mm):
            idx = mm.group(2)
            return f'({self.ref(int(mm.group(1), 16))},pc' + (f',{idx})' if idx else ')')
        op = re.sub(r'\$([0-9a-f]+)\(pc(?:, ([ad][0-7]\.[wl]))?\)', pcrel, op)

        def absol(mm):
            v = int(mm.group(1), 16)
            if mm.group(2) == 'w':
                if (v & 0xFFFF) in S.CART:
                    return f'({S.CART[v & 0xFFFF]}).w'
                if MIN_PTR <= v < 0x8000 and (code_ptr(t, v) or v in self.labels) and ins.address not in t.hints.get('number', ()):
                    return f'({self.ref(v)}).w'
                return f'(0x{v & 0xFFFF:04X}).w'
            if T.in_rom(v) and (code_ptr(t, v) or v in self.labels):
                return f'({self.ref(v)}).l'
            if v in S.BIOS_CALLS:
                return f'({S.BIOS_CALLS[v]}).l'
            if v in S.REGISTERS:
                return f'({S.REGISTERS[v]}).l'
            if ram_kind(v):
                return f'({self.ram(v)}).l'
            return f'(0x{v:06X}).l'
        op = re.sub(r'\$([0-9a-f]+)\.([lw])', absol, op)
        # a write to a register with a write name (register_aliases.csv): the destination operand of a
        # move, or the only operand of clr / st / sf / tas
        for v, alias in S.REGISTER_WRITE_ALIASES.items():
            rd = f'({S.REGISTERS[v]}).l'
            if mn.startswith('move') and re.search(r',\s*' + re.escape(rd) + '$', op):
                op = op[:-len(rd)] + f'({alias}).l'
            elif mn.split('.')[0] in ('clr', 'st', 'sf', 'tas') and op == rd:
                op = f'({alias}).l'
            elif mn.startswith('lea') and op.startswith(rd + ','):
                # every lea of $300001 in SP-S2 loads a pointer that is only written (watchdog kicks)
                op = f'({alias}).l' + op[len(rd):]

        def imm(mm):
            neg, v = mm.group(1), int(mm.group(2), 16)
            if BY_FIELD and not neg and mn.endswith('.l') and ins.address not in t.hints.get('number', ()) and \
                    T.imm_is_pointer(ins, v) and T.in_rom(v) and (code_ptr(t, v) or v in self.labels):
                return '#' + self.ref(v)
            if not neg and (not BY_FIELD and mn in ADDRESS_MOVES and routine_ptr(t, v) and ins.address not in t.hints.get('number', ()) or ins.address in t.hints.get('address', ())):
                return '#' + self.ref(v)
            if not neg and mn.endswith('.l') and v in S.BIOS_CALLS:
                return '#' + S.BIOS_CALLS[v]
            if not neg and mn.endswith('.l') and ram_kind(v) and v >= 0x100100:
                return '#' + self.ram(v)
            return f'#{neg}0x{v:X}'
        op = re.sub(r'#(-?)\$([0-9a-f]+)', imm, op)
        op = re.sub(r'(-?)\$([0-9a-f]+)(?=\()', lambda mm: f'{mm.group(1)}0x{mm.group(2).upper()}', op)
        op = op.replace('$', '0x').replace(', ', ',')
        # this game keeps zero displacements (0(aN) as d16): GNU drops them unless the size is written
        op = re.sub(r'(?<![0-9A-Fa-fx])0x0\((a[0-7])\)', r'(0.w,\1)', op)

        def a5rel(mm):                      # x(a5) -> (NAME-A5_BASE,a5)
            d = int(mm.group(2), 16) * (-1 if mm.group(1) else 1)
            if A5_BASE is None or not ram_kind(A5_BASE + d) or any(a <= ins.address < b for a, b in FOREIGN_A5):
                return mm.group(0)
            return f'({self.ram(A5_BASE + d)}-A5_BASE,{REG}{mm.group(3) or ""})'
        op = re.sub(r'(-?)0x([0-9A-Fa-f]+)\(' + REG + r'(,[ad][0-7]\.[wl])?\)', a5rel, op)

        def a4rel(mm):                      # x(a4) with a4 = $D08000 -> (NAME-A4_BASE,a4)
            d = int(mm.group(2), 16) * (-1 if mm.group(1) else 1)
            return f'({self.ram(A4_BASE + d)}-A4_BASE,a4{mm.group(3) or ""})'
        if ins.address in self.a4_known:
            op = re.sub(r'(-?)0x([0-9A-Fa-f]+)\(a4(,[ad][0-7]\.[wl])?\)', a4rel, op)
        if mn == 'moveq':                   # GNU wants the signed value
            mm = re.match(r'#0x([0-9A-F]+),', op)
            v = int(mm.group(1), 16)
            if v >= 0x80:
                op = f'#-0x{0x100 - v:X},' + op.split(',', 1)[1]
        if mn in ('abcd.b', 'sbcd.b', 'exg.l'):  # GNU has no size suffix here
            mn = mn[:-2]
        return f'{mn}\t{op}' if op else mn

    # ----------------------------------------------------------- emitting
    def layout_line(self, addr, end):
        """Source line of the table row that holds addr, up to a label or an address (symbols/data_layout.csv)"""
        rows = self.layout
        k = bisect.bisect_right(rows.order, addr) - 1
        if k < 0:
            return None, 0
        a, (cells, note) = rows.order[k], rows.rows[rows.order[k]]
        parts, at = [], addr
        for c in cells:
            size = D.SIZES[c]
            if a >= addr and a == at and at + size <= end and not (at - BASE) in self.ptr_longs:
                v = int.from_bytes(self.rom[at - BASE:at - BASE + size], 'big', signed=c.isupper())
                text = chr(v) if c == 't' else str(v) if c.isupper() else f'0x{v:0{2 * size}X}'
                if c == 't' and not (0x20 <= v < 0x7F and text not in '"\\'):
                    c, text = 'b', f'0x{v:02X}'      # the assembler does not take this character in a string
                if parts and parts[-1][0] == c.lower():
                    parts[-1][1].append(text)
                else:
                    parts.append((c.lower(), [text]))
                at += size
            elif a >= addr:
                break
            a += size
        if not parts:
            return None, 0
        return ''.join((' ; ' if i else '\t') + ('.ascii\t"' + ''.join(v) + '"' if c == 't' else f'dc.{c}\t{",".join(v)}')
                       for i, (c, v) in enumerate(parts)) + \
            (f'\t| {note}' if note and addr == rows.order[k] else ''), at - addr

    def data_lines(self, start, end):
        out = []
        off = start
        while off < end:
            if off in self.tagged and off + 4 <= end:
                v = self.tagged[off]
                note = self.layout.rows.get(BASE + off, ('', ''))[1]
                out.append(f'\tdc.l\t{self.ref(v & 0xFFFFFF)}' + (f'+0x{v >> 24:02X}000000' if v >> 24 else '') +
                           (f'\t| {note}' if note else ''))
                off += 4
                continue
            if off in self.ptr_longs and off + 4 <= end:
                v = struct.unpack('>I', self.rom[off:off + 4])[0]
                out.append(f'\tdc.l\t{self.ref(v)}')
                off += 4
                continue
            if off < 0x80 and off % 4 == 0 and off + 4 <= end:
                v = struct.unpack('>I', self.rom[off:off + 4])[0]
                name = S.BIOS_CALLS.get(v) or (self.ref(v) if v < LAST_USED and v in self.labels else None)
                out.append(f'\tdc.l\t{name or f"0x{v:08X}"}')
                off += 4
                continue
            line, n = self.layout_line(BASE + off, BASE + end)
            if line:
                out.append(line)
                off += n
                continue
            # next pointer long limits the byte run
            k = bisect.bisect_right(self.ptr_sorted, off)
            stop = min(end, self.ptr_sorted[k]) if k < len(self.ptr_sorted) else end
            chunk = self.rom[off:min(stop, off + 4096)]   # one line needs no more: the text search was quadratic on P2
            in_table = any(a <= BASE + off <= b for a, b in S.TABLE_RANGES)
            mm = None if in_table else TEXT_RUN.match(chunk)
            if mm:
                out.append(f'\t.ascii\t"{mm.group().decode()}"')
                off += len(mm.group())
                continue
            # bytes up to the next text run (max 16 per line)
            mt = None if in_table else TEXT_RUN.search(chunk)
            n = min(16, mt.start() if mt else len(chunk), len(chunk))
            out.append('\tdc.b\t' + ','.join(f'0x{b:02X}' for b in chunk[:n]))
            off += n
        return out

    def generate(self, fallback):
        L = [f'| {config.C["title"]} (MVS / AES) P ROM disassembly - generated by tools/gen_source.py',
             '| Assemble with GNU as (m68k), Motorola syntax: see Makefile and HOW_TO_DISASSEMBLE.md',
             '',
             '\t.include\t"neogeo.inc"',
             '\t.include\t"ram.inc"',
             '\t.text',
             '']
        off = 0
        kinds = self.kinds
        bounds = {a - BASE: (f, d) for a, f, d in S.MODULES}
        while off < SIZE:
            addr = BASE + off
            if off in bounds:
                L.append(f'|@@MODULE {bounds[off][0]}|{bounds[off][1]}')
            if addr in self.labels:
                if addr in S.ROM_NAMES and addr in S.NOTES:
                    tag, note = S.NOTES[addr]
                    L.append(f'| {S.ROM_NAMES[addr]} [{tag}] {note}')
                if addr in self.layout.heads:
                    tag, fields = self.layout.heads[addr]
                    L.append(f'| row [{tag}]: {fields}')
                L.append(f'{self.labels[addr]}:')
            if kinds[off] == 'C':
                ins = self.t.insn[addr]
                if addr in fallback:
                    raw = self.rom[off:off + ins.size]     # not ins.bytes: decode() may have read a cleaned copy
                    words = ','.join(f'0x{raw[i]:02X}{raw[i + 1]:02X}'
                                     for i in range(0, ins.size, 2))
                    c = S.COMMENTS.get(addr)
                    L.append(f'\tdc.w\t{words}\t| {addr:06X}: {ins.mnemonic} {ins.op_str}' + (f'  {c}' if c else ''))
                    self.comments_used.add(addr)
                else:
                    c = S.COMMENTS.get(addr)
                    L.append(f'\t{self.conv(ins)}\t| {addr:06X}' + (f'  {c}' if c else ''))
                    self.comments_used.add(addr)
                off += ins.size
                continue
            # data or free run until a kind change / label / code
            end = off + 1
            while end < SIZE and kinds[end] == kinds[off] and BASE + end not in self.labels \
                    and end not in bounds:
                end += 1
            if kinds[off] == 'F' and end - off < FILL_BELOW:
                # a short free run is filler inside a block: it moves with the block
                L.append(f'\t.fill\t{end - off},1,0xFF\t| {addr:06X}-{BASE + end - 1:06X} free ({end - off} bytes)')
            elif kinds[off] == 'F':
                # .org pads to the next block's address: code added before a free
                # block uses it up, and overflowing into the next block is an error
                L.append(f'\t.org\t0x{end:05X},0xFF\t| {addr:06X}-{BASE + end - 1:06X} free ({end - off} bytes)')
            else:
                lines = self.data_lines(off, end)
                c = S.COMMENTS.get(addr)
                if c:                       # a comment on a data block goes on its first line
                    lines[0] += f'\t| {addr:06X}  {c}'
                    self.comments_used.add(addr)
                L.extend(lines)
            off = end
        return '\n'.join(L) + '\n'


def write_split(out_dir, text):
    """Write one file per module (markers from generate) and a main file
    that includes them in address order."""
    parts = text.split('\n|@@MODULE ')
    head, files = parts[0], []
    for part in parts[1:]:
        first, body = part.split('\n', 1)
        name, desc = first.split('|', 1)
        files.append(name)
        with open(os.path.join(out_dir, name), 'w') as f:
            f.write(f'| {name}: {desc}\n| generated by tools/gen_source.py from symbols/ - edit names there\n\n'
                    + body.rstrip('\n') + '\n')
    with open(os.path.join(out_dir, MAIN), 'w') as f:
        f.write(head.rstrip('\n') + '\n\n')
        for name in files:
            f.write(f'\t.include\t"{name}"\n')


def write_inc(path):
    with open(path, 'w') as f:
        f.write('| Neo Geo hardware registers (symbols/registers.csv)\n\n')
        for v, n in sorted(S.REGISTERS.items()):
            f.write(f'\t.equ\t{n},0x{v:06X}\n')
        f.write('\n| write names of registers (symbols/register_aliases.csv)\n\n')
        for v, n in sorted(S.REGISTER_WRITE_ALIASES.items()):
            f.write(f'\t.equ\t{n},0x{v:06X}\n')
        f.write('\n| BIOS calls (symbols/bios/bios_calls.csv)\n\n')
        for v, n in sorted(S.BIOS_CALLS.items()):
            f.write(f'\t.equ\t{n},0x{v:06X}\n')
        f.write('\n| Cartridge program header (symbols/cart_header.csv)\n\n')
        for v, n in sorted(S.CART.items()):
            f.write(f'\t.equ\t{n},0x{v:06X}\n')
        if A5_BASE is not None:
            f.write(f'\n| BIOS work RAM base, held in {REG} by the program\n\t.equ\tA5_BASE,0x{A5_BASE:06X}\n')



def write_ram_inc(path, used, scoped=None):
    """Every RAM address the source uses: names from symbols/ram.csv, else
    ram_XXXXXX (work RAM) / bram_XXXXXX (backup RAM)."""
    with open(path, 'w') as f:
        f.write('| RAM used by the P ROM - generated; names come from symbols/ram.csv and symbols/bios/ram.csv\n\n')
        for v in sorted(set(used) | set(S.RAM)):
            if v in S.RAM or v in used:
                n = S.RAM.get(v) or used[v]
                f.write(f'\t.equ\t{n},0x{v:06X}\n')
        if scoped:
            f.write('\n| names valid in one part of the code only (symbols/ram_scoped.csv)\n')
            for n, v in sorted(scoped.items(), key=lambda x: (x[1], x[0])):
                f.write(f'\t.equ\t{n},0x{v:06X}\n')


LIST_RE = re.compile(r'^\s*\d+\s+([0-9a-f]{4,5})\s.*\|\s([0-9A-F]{6})(?::|\s|$)')


def assemble(src_dir, src_name, want_listing=False):
    with tempfile.TemporaryDirectory() as tmp:
        obj, out = os.path.join(tmp, 'o.o'), os.path.join(tmp, 'o.bin')
        lst = os.path.join(tmp, 'o.lst')
        extra = [f'-al={lst}'] if want_listing else []
        r = subprocess.run(AS + extra + ['-I', src_dir, '-o', obj, os.path.join(src_dir, src_name)],
                           capture_output=True, text=True)
        if r.returncode:
            return None, r.stderr, None
        r = subprocess.run(LD + ['-o', out, obj], capture_output=True, text=True)
        if r.returncode:
            return None, r.stderr, None
        return open(out, 'rb').read(), '', (open(lst).read() if want_listing else None)


def size_culprits(listing):
    """Instructions whose encoded size differs from the original: the
    location counter drifts from the original address right after them."""
    bad = set()
    prev_addr, prev_delta = None, 0
    for line in listing.split('\n'):
        mm = LIST_RE.match(line)
        if not mm:
            continue
        loc, orig = int(mm.group(1), 16), int(mm.group(2), 16)
        delta = loc - (orig - BASE)
        if delta != prev_delta and prev_addr is not None:
            bad.add(prev_addr)
        prev_addr, prev_delta = orig, delta
    return bad


def main():
    rom = swap(open(sys.argv[1], 'rb').read())
    out_dir = sys.argv[2]
    hints = T.load_hints(sys.argv[3] if len(sys.argv) > 3 else None)
    os.makedirs(out_dir, exist_ok=True)
    if len(rom) != SIZE:
        sys.exit(f'{sys.argv[1]}: {len(rom)} bytes, game.json says {SIZE}')
    t = T.trace(rom, hints)
    setup(rom, t)
    write_inc(os.path.join(out_dir, 'neogeo.inc'))
    g = Gen(rom, t)
    fallback = set()
    src_path = os.path.join(out_dir, MAIN)
    for it in range(5000):
        open(src_path, 'w').write(g.generate(fallback))
        write_ram_inc(os.path.join(out_dir, 'ram.inc'), g.ram_used, g.ram_scoped_used)
        img, err, lst = assemble(out_dir, MAIN, want_listing=True)
        if img is None:
            # assembler rejected lines: fall back on every instruction it names
            bad = set()
            lines = open(src_path).read().split('\n')
            for mm in re.finditer(r':(\d+): Error', err):
                ln = lines[int(mm.group(1)) - 1]
                ma = re.search(r'\| ([0-9A-F]{6})(?:  .*)?$', ln)
                if ma:
                    bad.add(int(ma.group(1), 16))
            if not bad - fallback:
                sys.exit('assembler error not tied to an instruction:\n' + err[:2000])
            fallback |= bad
            continue
        if img == rom:
            break
        drift = size_culprits(lst) - fallback
        if drift:
            fallback |= drift
            continue
        n = min(len(img), len(rom))
        # sizes agree now: every instruction whose bytes differ, in one pass
        own = {t.owner[k] for k in range(n) if img[k] != rom[k]}
        if None in own or not own - fallback:
            i = next((k for k in range(n) if img[k] != rom[k]), n)
            sys.exit(f'mismatch at ${BASE + i:06X} not fixable by fallback (sizes {len(img)} / {len(rom)})')
        fallback |= own
    else:
        sys.exit('did not converge')
    stray = sorted(set(S.COMMENTS) - g.comments_used)
    if stray:
        sys.exit('symbols/comments.csv: not the start of an instruction: ' +
                 ' '.join(f'{a:06X}' for a in stray))
    final = g.generate(fallback)
    if S.MODULES:
        write_split(out_dir, final)
    else:
        open(src_path, 'w').write(final.replace('\n|@@MODULE ', '\n| module '))
    img, err, _ = assemble(out_dir, MAIN)
    if img != rom:
        sys.exit('split source does not rebuild the ROM:\n' + err[:2000])
    print(f'identical rebuild: {len(t.insn)} instructions, {len(fallback)} kept as raw words, '
          f'{len(g.labels)} labels, {it + 1} passes')
    for a in sorted(fallback)[:50]:
        ins = t.insn[a]
        print(f'  raw {a:06X}: {ins.mnemonic} {ins.op_str}')
    if len(fallback) > 50:
        print(f'  ... {len(fallback)} in all')


if __name__ == '__main__':
    main()
