#!/usr/bin/env python3
"""Recursive-descent code tracer for the Sengoku 2 P ROM (adapted from the SP-S2 BIOS tracer).

Usage: trace.py <p1 in 68000 order (romtool.py swap)> [hints.txt]

Marks every byte as CODE (part of a traced instruction), FREE (long $FF fill)
or DATA (everything else) and prints a region summary.  Used as a library by
gen_source.py.
"""
import glob
import os
import re
import struct
import sys

import capstone as cs
from capstone import m68k as m

BASE = 0x000000
SIZE = 0x100000           # 1 MB P1, mapped at $000000 (no P2 bank: docs/intake.md)

COND_BRANCH = re.compile(r'^b(hi|ls|cc|hs|cs|lo|ne|eq|vc|vs|pl|mi|ge|lt|gt|le)(\.[sbw])?$')
DBCC = re.compile(r'^db(t|f|ra|hi|ls|cc|hs|cs|lo|ne|eq|vc|vs|pl|mi|ge|lt|gt|le)$')
STOPPERS = {'rts', 'rte', 'rtr', 'illegal', 'jmp'}
ABS_RE = re.compile(r'\$([0-9a-f]+)\.([lw])')
PCREL_RE = re.compile(r'\$([0-9a-f]+)\(pc')


VECTOR_BYTES = 0x80       # 32 vectors; $080-$0FF is $FF in Sengoku 2
HEADER_ENTRIES = (0x122, 0x128, 0x12E, 0x134)   # USER, PLAYER_START, DEMO_END, COIN_SOUND jumps


def in_rom(a):
    return BASE <= a < BASE + SIZE


# Where a `move.l #imm` stores a ROM pointer. The other long fields of an object (+$24, +$50, +$54, +$5C,
# +$60, +$64, +$6A, +$80) are positions and speeds in 16.16: $28000 there is 2.5 pixels, not an address.
# Moving the code (make relocate) shows any mistake: a speed written as a label changes with the move.
PTR_FIELDS = {'', '$c', '$26', '$38', '$98', '$a0', '$a4', '$ea', '$f2', '$100'}
PTR_OR_NUMBER = {'$bc', '$b8', '$40'}        # script or text pointers in some objects, speeds in others
SPEEDS = {0x1000, 0x20000, 0x26666, 0x40000, 0x4CCCC, 0x4CCCD}


def imm_is_pointer(ins, v):
    """Is the long immediate v of this instruction a ROM address (True) or a plain number (False)?"""
    mn, op = ins.mnemonic, ins.op_str
    if mn.split('.')[0] in ('addi', 'subi', 'andi', 'ori', 'eori'):
        return False
    if mn != 'move.l':
        return True
    dest = op.split(', ', 1)[1]
    if re.match(r'^d[0-7]$', dest):
        return v & 0xFFF != 0 and v in DATA_REG_POINTERS
    m = re.match(r'^(-?\$[0-9a-f]+)?\(a([0-7])\)$', dest)
    if m and m.group(2) != '5':
        f = m.group(1) or ''
        return f in PTR_FIELDS or (f in PTR_OR_NUMBER and v not in SPEEDS)
    if m:
        return v & 0xFFF != 0 and v != 0xFFFE and v != 0x4CCCD   # a5: work RAM variables
    return not dest.endswith('+')


# routines loaded in a data register before being stored: $008FD6, $009194 ($00011A7C at $004CFE is a scale, 1.10 in 16.16)
DATA_REG_POINTERS = {0x442E, 0x43EE}


class Tracer:
    def __init__(self, rom, hints=None):
        self.rom = rom
        self.md = cs.Cs(cs.CS_ARCH_M68K, cs.CS_MODE_M68K_000 | cs.CS_MODE_BIG_ENDIAN)
        self.md.detail = True
        self.insn = {}            # addr -> capstone insn
        self.owner = [None] * SIZE  # byte offset -> insn start addr
        self.refs = {}            # target addr -> set of (from, kind)
        self.tables = {}          # table addr -> (entry_size, count, kind)
        self.queue = []
        self.conflicts = []
        self.hints = hints or {}
        self.speculative = []
        self.resolved = {}        # computed jmp/jsr address -> how it was resolved
        self.state_ptrs = set()
        self.state_machines = set()   # move.l #X,$F2(aN): Obj_NextState scripts (see state_machine)
        self.spawned = set()      # routines handed to a task spawner   # move.l #routine,(a6): object state routines

    # ---------------------------------------------------------------
    def decode(self, addr):
        off = addr - BASE
        for ins in self.md.disasm(self.rom[off:off + 10], addr, 1):
            # id 0 = undecodable word; Capstone also prints 'invalid' for illegal addressing modes
            return ins if ins.id != 0 and 'invalid' not in ins.op_str else None
        return None

    def add_ref(self, target, src, kind):
        self.refs.setdefault(target, set()).add((src, kind))

    def push(self, addr, src=None, kind='code'):
        if src is not None:
            self.add_ref(addr, src, kind)
        if in_rom(addr) and addr % 2 == 0:
            self.queue.append(addr)

    @staticmethod
    def branch_target(ins):
        op = ins.operands[-1]
        if op.type == m.M68K_OP_BR_DISP:
            return ins.address + 2 + op.br_disp.disp
        return None

    @staticmethod
    def ea_target(ins):
        """Absolute or PC-relative address mentioned in the operand string."""
        mm = PCREL_RE.search(ins.op_str)
        if mm:
            return int(mm.group(1), 16), 'pc'
        mm = ABS_RE.search(ins.op_str)
        if mm:
            v = int(mm.group(1), 16)
            if mm.group(2) == 'w' and v >= 0x8000:
                v |= 0xFF0000  # sign-extended absolute short
            return v, 'abs'
        return None, None

    # ---------------------------------------------------------------
    def run(self):
        while self.queue:
            addr = self.queue.pop()
            if addr in self.hints.get('data', ()):
                continue
            prev = []                  # last instructions of this run, newest last
            last_lea = None            # last lea (tbl,pc),a0 of this run (move pickers)
            while True:
                if not in_rom(addr):
                    break
                if addr in self.insn:
                    break
                off = addr - BASE
                if self.owner[off] is not None:
                    self.conflicts.append(addr)
                    break
                ins = self.decode(addr)
                if ins is None:
                    self.conflicts.append(addr)
                    break
                # refuse to overlap already-traced code
                if any(self.owner[off + k] is not None for k in range(ins.size)):
                    self.conflicts.append(addr)
                    break
                self.insn[addr] = ins
                for k in range(ins.size):
                    self.owner[off + k] = addr
                mn = ins.mnemonic
                nxt = addr + ins.size

                # references held in operands (lea/pea/move #imm etc.)
                t, kind = self.ea_target(ins)
                if t is not None and in_rom(t):
                    if mn.startswith('pea') and kind == 'pc':
                        self.push(t, addr, 'code')   # pushed return address, reached by rts
                    else:
                        self.add_ref(t, addr, 'data')
                for mm in re.finditer(r'#\$([0-9a-f]+)', ins.op_str):
                    v = int(mm.group(1), 16)
                    if in_rom(v) and v % 2 == 0 and mn.endswith('.l') and addr not in self.hints.get('number', ()) \
                            and imm_is_pointer(ins, v):
                        self.add_ref(v, addr, 'imm')
                        if mn == 'move.l' and re.match(r'^#\$[0-9a-f]+, (\$[0-9a-f]+)?\(a6\)$', ins.op_str) \
                                and v >= 0x200:
                            self.state_ptrs.add(v)
                        if mn == 'move.l' and re.match(r'^#\$[0-9a-f]+, \$f2\(a[0-6]\)$', ins.op_str):
                            self.state_machines.add(v)

                # move pickers: lea (tbl,pc),a0 ... move.l (a0,d0.w),$f2(a6) loads an Obj_NextState
                # script from a table of script pointers indexed by +$F9 (Soldier_ChooseMove and kin)
                if mn.startswith('lea') and kind == 'pc' and ins.op_str.endswith('a0'):
                    last_lea = t
                if mn == 'move.l' and re.match(r'^\(a0, d0\.w\), \$f2\(a[0-6]\)$', ins.op_str) and last_lea:
                    a = last_lea
                    while in_rom(a) and (a - BASE) + 4 <= SIZE:
                        v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
                        if not in_rom(v) or v % 2 or v < 0x200:
                            break
                        self.state_machines.add(v)
                        a += 4

                if mn in ('bra', 'bra.s', 'bra.b', 'bra.w'):
                    self.push(self.branch_target(ins), addr, 'code')
                    break
                if mn.startswith('bsr') or COND_BRANCH.match(mn) or DBCC.match(mn):
                    self.push(self.branch_target(ins), addr, 'code')
                    if mn.startswith('bsr') and self.branch_target(ins) in self.hints.get('spawner', ()):
                        self.spawn_arg(prev)
                elif mn in ('jsr', 'jmp'):
                    t, kind = self.ea_target(ins)
                    if t is not None and '(pc,' not in ins.op_str.replace(' ', '') \
                            and ',' not in ins.op_str:
                        self.push(t, addr, 'code')
                        if mn == 'jsr' and t in self.hints.get('spawner', ()):
                            self.spawn_arg(prev)
                    else:
                        self.indirect_jump(ins, prev)
                if mn in STOPPERS:
                    break
                if addr in self.hints.get('noreturn', ()):
                    break
                prev = (prev + [ins])[-16:]
                addr = nxt

    # ---------------------------------------------------------------
    def indirect_jump(self, ins, prev):
        """Resolve a computed jmp/jsr from the instructions just before it (same linear run).

        Idioms of Sengoku 2 (tools/README.md):
          movea.l tbl(pc,dN.w),aJ ; ... ; jmp (aJ)              long table, pc-relative
          lea tbl(pc),aT ; ... ; movea.l (aT,dN.w),aJ ; jmp (aJ) long table through a base register
          jmp tbl(pc,dN.w)                                     table of bra.w / jmp entries
          movea.l (a6),a0 ; jmp (a0)                           object state slot: targets are the
                                                               move.l #routine,(a6) immediates"""
        op = ins.op_str.replace(' ', '')
        mm = re.match(r'^\$([0-9a-f]+)\(pc,d\d\.w\)$', op)
        if mm:
            self.branch_table(int(mm.group(1), 16), ins.address)
            self.resolved[ins.address] = 'branch table'
            return
        reg = re.match(r'^\((a\d)\)$', op)
        if not reg:
            return
        jr = reg.group(1)
        for i in range(len(prev) - 1, -1, -1):
            p = prev[i]
            po = p.op_str.replace(' ', '')
            if not re.search(r',' + jr + r'$', po):
                continue
            if p.mnemonic not in ('movea.l', 'move.l'):
                return                          # jump register set by something else
            if re.match(r'^(-?\$[0-9a-f]+)?\((a[0-6])\),a\d$', po) or po.startswith('(a7)+,'):
                # routine pointer read from RAM (object state slot, callback) or popped from the stack:
                # its targets are the routine addresses stored there (move.l #routine,...), traced as roots
                self.resolved[ins.address] = 'ram slot'
                return
            m1 = re.match(r'^\$([0-9a-f]+)\(pc,d\d\.w\),a\d$', po)
            if m1:
                self.long_table(int(m1.group(1), 16), p.address)
                self.resolved[ins.address] = 'long table'
                return
            m2 = re.match(r'^\((a\d),d\d\.w\),a\d$', po)
            if m2:
                base = m2.group(1)
                for q in reversed(prev[:i]):
                    qo = q.op_str.replace(' ', '')
                    if re.search(r',' + base + r'$', qo):
                        m3 = re.match(r'^\$([0-9a-f]+)(?:\(pc\)|\.l),a\d$', qo)
                        if q.mnemonic.startswith('lea') and m3:
                            self.long_table(int(m3.group(1), 16), q.address)
                            self.resolved[ins.address] = 'long table'
                        return
            return

    def spawn_arg(self, prev):
        """Call to a task spawner (hint `spawner`): the routine address it receives in a0, loaded by a
        `lea routine(pc),a0` or `lea routine.l,a0` a few instructions before, is code."""
        for p in reversed(prev):
            po = p.op_str.replace(' ', '')
            if re.search(r',a0$', po):
                mm = re.match(r'^\$([0-9a-f]+)(?:\(pc\)|\.l|\.w),a0$', po)
                if p.mnemonic.startswith('lea') and mm:
                    self.push(int(mm.group(1), 16), p.address, 'code')
                    self.spawned.add(int(mm.group(1), 16))
                return

    def branch_table(self, tbl, src):
        """`jmp tbl(pc,dN.w)`: consecutive bra.w / jmp entries of one size from tbl."""
        a, size, n = tbl, None, 0
        while in_rom(a) and self.owner[a - BASE] is None:
            e = self.decode(a)
            if e is None or not (e.mnemonic in ('bra.w', 'jmp') or e.mnemonic == 'bra.s' and size is None):
                break
            if size is not None and e.size != size:
                break
            if n and a in self.refs and any(k not in ('table', 'code') for _, k in self.refs[a]):
                break
            size = e.size
            self.push(a, src if n == 0 else None, 'code')
            n += 1
            a += size
            if n and self.refs.get(a):
                if any(k == 'code' and s not in range(tbl, a) for s, k in self.refs[a]):
                    break
        if n:
            self.tables[tbl] = (size, n, 'branch')
            self.add_ref(tbl, src, 'table')

    def state_machine(self, sm):
        """Obj_NextState script at sm (pointer stored at +$F2): a long to the transition table (16 bytes
        per state, each byte the next state's index), then one routine pointer per state. The number
        of states is the closure of the indices reachable from state 0."""
        def long(a):
            return struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
        if not in_rom(sm) or sm % 2 or (sm - BASE) + 8 > SIZE:
            return
        tt = long(sm)
        if not in_rom(tt):
            return
        n, rows = 1, 0
        while rows < n and n <= 64:
            row = self.rom[tt - BASE + 16 * rows:tt - BASE + 16 * rows + 16]
            n = max(n, max([b for b in row if b < 0x80] or [0]) + 1)   # $FF and up: end of script
            rows += 1
        if n > 64:
            return
        ptrs = [long(sm + 4 + 4 * i) for i in range(n)]
        if not all(in_rom(v) and v % 2 == 0 and v >= 0x200 for v in ptrs):
            return
        for i, v in enumerate(ptrs):
            self.push(v, sm + 4 + 4 * i, 'code')
        self.tables[sm + 4] = (4, n, 'code_ptr')
        self.add_ref(sm + 4, sm, 'table')

    def long_table24(self, tbl, src):
        """Table of longs whose top byte is a tag and whose low 24 bits are a routine (the 68000 ignores
        the top address byte): the enemy spawn table at $0435FA (tag -> +$FA, routine -> Task_Spawn).
        The bytes stay data in the listing; only the routines are traced."""
        a = tbl
        while (a - BASE) + 4 <= SIZE:
            if a != tbl and a in self.refs:
                break
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0] & 0xFFFFFF
            if not in_rom(v) or v % 2 or v < 0x200:
                break
            self.push(v, a, 'code')
            a += 4

    def long_table(self, tbl, src):
        n = 0
        a = tbl
        while in_rom(a) and (a - BASE) + 4 <= SIZE:
            if n and a in self.refs and any(k != 'table' for _, k in self.refs[a]):
                break
            if self.owner[a - BASE] is not None:
                break
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
            if not in_rom(v) or v % 2:
                break
            self.push(v, a, 'code')
            n += 1
            a += 4
        if n:
            self.tables[tbl] = (4, n, 'code_ptr')
            self.add_ref(tbl, src, 'table')


def free_mask(rom, minrun=32):
    free = [False] * len(rom)
    i = 0
    while i < len(rom):
        j = i
        while j < len(rom) and rom[j] == 0xFF:
            j += 1
        if j - i >= minrun:
            for k in range(i, j):
                free[k] = True
        i = max(j, i + 1)
    return free


def load_hints(path):
    hints = {'entry': [], 'noreturn': set(), 'longtable': [], 'longtable24': [], 'number': set(), 'a4': set(), 'spawner': set(), 'data': set()}
    if not path:
        return hints
    for line in open(path):
        line = line.split(';')[0].strip()
        if not line:
            continue
        parts = line.split()
        key, val = parts[0], int(parts[1].lstrip('$'), 16)
        if key == 'entry':
            hints['entry'].append(val)
        elif key == 'noreturn':
            hints['noreturn'].add(val)
        elif key == 'longtable':
            hints['longtable'].append(val)
        elif key == 'longtable24':
            hints['longtable24'].append(val)
        elif key == 'number':
            hints['number'].add(val)
        elif key == 'data':
            hints['data'].add(val)
        elif key == 'a4':
            hints['a4'].add(val)
        elif key == 'spawner':
            hints['spawner'].add(val)
    return hints


def trace(rom, hints):
    t = Tracer(rom, hints)
    # exception vectors: most point to the system ROM ($C004xx) or to RAM; trace those in the P ROM
    vec = struct.unpack('>32I', rom[:VECTOR_BYTES])
    for i, v in enumerate(vec[1:], 1):
        if in_rom(v) and v >= 0x100:
            t.push(v, BASE + 4 * i, 'vector')
    # cartridge header entry points: one jmp each, called by the system ROM
    for a in HEADER_ENTRIES:
        t.push(BASE + a)
    for e in hints['entry']:
        t.push(e)
    t.run()
    # every P ROM address executed in a MAME coverage run (coverage/*.txt) is an instruction start (C):
    # trace from them before the tables and the speculative passes, so that they win any overlap
    for a in sorted(mame_addresses()):
        if t.owner[a - BASE] is None:
            t.push(a, None, 'mame')
            t.run()
    for tbl in hints['longtable']:
        t.long_table(tbl, None)
    for tbl in hints['longtable24']:
        t.long_table24(tbl, None)
    t.run()
    # object state routines: every move.l #routine,(a6) found so far, until no new one appears
    done, sm_done = set(), set()
    while t.state_ptrs - done or t.state_machines - sm_done:
        for v in sorted(t.state_machines - sm_done):
            sm_done.add(v)
            t.state_machine(v)
        for v in sorted(t.state_ptrs - done):
            done.add(v)
            if t.owner[v - BASE] is None and speculative_ok(t, v):
                t.push(v)
        t.run()
    # speculative: code pointers stored as immediates (move.l #$C1xxxx,...)
    changed = True
    while changed:
        changed = False
        for tgt, srcs in sorted(t.refs.items()):
            if not any(k == 'imm' for _, k in srcs):
                continue
            if not in_rom(tgt) or tgt % 2 or t.owner[tgt - BASE] is not None:
                continue
            if speculative_ok(t, tgt):
                t.speculative.append((tgt, 'pointer'))
                t.push(tgt)
                t.run()
                changed = True
    # orphan code: untraced region that starts right after a code stopper
    changed = True
    while changed:
        changed = False
        for off in range(2, SIZE, 2):
            if t.owner[off] is not None or t.owner[off - 1] is None:
                continue
            last = t.insn[t.owner[off - 1]]
            if not (last.mnemonic in STOPPERS or last.mnemonic.startswith('bra')):
                continue
            a = BASE + off
            if speculative_ok(t, a, strict=True):
                t.speculative.append((a, 'orphan'))
                t.push(a)
                t.run()
                changed = True
    return t


COVERAGE_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'coverage')


def mame_addresses(cov_dir=COVERAGE_DIR):
    ran = set()
    for f in sorted(glob.glob(os.path.join(cov_dir, '*.txt'))):
        ran |= {int(x, 16) for x in open(f).read().split()}
    return {a for a in ran if in_rom(a) and a % 2 == 0}


TEXTY = re.compile(rb'[ -~]{6,}')


def speculative_ok(t, start, limit=400, strict=False):
    """Accept start as code if linear decoding reaches rts/rte/jmp/bra
    without invalid opcodes, overlaps or running into free space."""
    for src, kind in t.refs.get(start, ()):
        if kind == 'data' and src in t.insn and '(pc, d' in t.insn[src].op_str:
            return False      # indexed table read: data, not code
    a = start
    n = 0
    for _ in range(limit):
        off = a - BASE
        if not in_rom(a) or t.owner[off] is not None:
            return a in t.insn   # falls into known code at a boundary
        if t.rom[off:off + 4] == b'\xff\xff\xff\xff':
            return False
        ins = t.decode(a)
        if ins is None:
            return False
        w = t.rom[off:off + 2]
        if w[0] == 0 and w[1] < 8 and ins.mnemonic == 'ori.b':
            return False      # $000N xxxx: a long pointer table ($0N0000-$0NFFFF), not ori.b #x,dN
        if strict and (w in (b'\x00\x00', b'\xff\xff') or TEXTY.match(t.rom[off:off + 8])):
            return False
        n += 1
        if ins.mnemonic in STOPPERS or ins.mnemonic.startswith('bra'):
            return n >= 3 or not strict
        a += ins.size
    return False


def summary(rom, t):
    free = free_mask(rom)
    kinds = []
    for off in range(len(rom)):
        kinds.append('C' if t.owner[off] is not None else ('F' if free[off] else 'D'))
    runs = []
    s = 0
    for i in range(1, len(kinds) + 1):
        if i == len(kinds) or kinds[i] != kinds[s]:
            runs.append((s, i, kinds[s]))
            s = i
    return kinds, runs


if __name__ == '__main__':
    rom = open(sys.argv[1], 'rb').read()
    hints = load_hints(sys.argv[2] if len(sys.argv) > 2 else None)
    t = trace(rom, hints)
    kinds, runs = summary(rom, t)
    tot = {k: kinds.count(k) for k in 'CDF'}
    for a, why in t.speculative:
        print(f"  speculative ${a:06X} ({why})")
    print(f"code {tot['C']}  data {tot['D']}  free {tot['F']}  insns {len(t.insn)}  conflicts {len(t.conflicts)}")
    for s, e, k in runs:
        if k == 'D' and e - s >= 16:
            print(f"  DATA ${BASE + s:06X}-${BASE + e - 1:06X} {e - s:6d}")
