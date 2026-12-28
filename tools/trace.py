#!/usr/bin/env python3
"""Recursive-descent code tracer for the 68000 program of a Neo Geo game
(shared kit, merged from the King of the Monsters 2 and Sengoku 2 tracers).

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

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402

BASE = 0x000000
SIZE = config.number(config.C['size']) or sum(config.number(s) for _, s in config.C['program']) or 0x80000   # linear program

COND_BRANCH = re.compile(r'^b(hi|ls|cc|hs|cs|lo|ne|eq|vc|vs|pl|mi|ge|lt|gt|le)(\.[sbw])?$')
DBCC = re.compile(r'^db(t|f|ra|hi|ls|cc|hs|cs|lo|ne|eq|vc|vs|pl|mi|ge|lt|gt|le)$')
STOPPERS = {'rts', 'rte', 'rtr', 'illegal', 'jmp'}
ABS_RE = re.compile(r'\$([0-9a-f]+)\.([lw])')
PCREL_RE = re.compile(r'\$([0-9a-f]+)\(pc')


VECTOR_BYTES = 0x80       # 32 vectors; $080 is an entry into the system ROM, $084-$0FF is $FF
HEADER_ENTRIES = (0x122, 0x128, 0x12E, 0x134)   # USER, PLAYER_START, DEMO_END, COIN_SOUND jumps


def in_rom(a):
    return BASE <= a < BASE + SIZE


def in_bios(a):
    """System ROM call slot ($C00402-$C004FF): allowed as an entry of a routine table."""
    return 0xC00402 <= a < 0xC00500 and a % 2 == 0


PTR_FIELDS = set(config.C['pointer_fields'])
PTR_OR_NUMBER = set(config.C['pointer_or_number_fields'])
SPEEDS = {config.number(v) for v in config.C['speeds']}
DATA_REG_POINTERS = {config.number(v) for v in config.C['data_register_pointers']}
BASE_REG = config.C['base_register'][1]      # number of the register that holds the RAM base
STATE_FIELD = re.compile(r'^#\$[0-9a-f]+, (' + config.C['state_field'] + r')$')     # move.l #routine to this place: a state routine
BY_FIELD = config.C['immediates'] == 'fields'


def imm_is_pointer(ins, v):
    """'fields' mode: is the long immediate v of this instruction a ROM address (True) or a plain number (False)?
    Objects hold positions and speeds in 16.16 next to pointers: $28000 is then 2.5 pixels, not an address. The field that
    receives the value, or is compared with it, decides. Moving the code (make relocate) shows any mistake."""
    if not BY_FIELD:
        return True
    mn, op = ins.mnemonic, ins.op_str
    if mn.split('.')[0] in ('addi', 'subi', 'andi', 'ori', 'eori'):
        return False
    if mn not in ('move.l', 'cmpi.l'):
        return True
    dest = op.split(', ', 1)[1]
    if dest.endswith('(a7)'):
        return True                          # a return address on the stack
    if re.match(r'^d[0-7]$', dest):
        return v & 0xFFF != 0 and v in DATA_REG_POINTERS
    k = re.match(r'^(-?\$[0-9a-f]+)?\(a([0-7])\)$', dest)
    if k and k.group(2) != BASE_REG:
        f = k.group(1) or ''
        return f in PTR_FIELDS or (f in PTR_OR_NUMBER and v not in SPEEDS)
    if k:
        return v & 0xFFF != 0 and v != 0xFFFE and v not in SPEEDS   # work RAM variables
    return not dest.endswith('+')


def slot_key(op):
    """Name of a memory place: `$100090`, or the offset of a field whatever its register ($40(a6) and $40(a0) are one field)."""
    k = re.match(r'^(-?\$[0-9a-f]+)?\(a([0-7])\)$', op)
    if k:
        return (k.group(1) or '$0') + ('(a5)' if k.group(2) == BASE_REG else '(aN)')
    return op.split('.')[0]


class Tracer:
    def __init__(self, rom, hints=None):
        self.rom = rom
        self.md = cs.Cs(cs.CS_ARCH_M68K, cs.CS_MODE_M68K_000 | cs.CS_MODE_BIG_ENDIAN)
        self.md.detail = True
        self.insn = {}            # addr -> capstone insn
        self.owner = [None] * SIZE  # byte offset -> insn start addr
        self.refs = {}            # target addr -> set of (from, kind)
        self.ptr_tables = {}      # table of pointers to tables -> count
        self.tables = {}          # table addr -> (entry_size, count, kind)
        self.queue = []
        self.pending_tables = []  # base+index tables, scanned once every reference around them is known
        self.conflicts = []
        self.hints = hints or {}
        self.speculative = []
        self.dispatch = set()   # (address where a computed jump reads aN, 'aN', table or routine, the jump): see other_paths
        self.paths_done = set()
        self.pushed = set()     # absolute addresses pushed by pea
        self.resolved = {}        # computed jmp/jsr address -> how it was resolved
        self.state_ptrs = set()
        self.state_machines = set()   # move.l #X,$F2(aN): Obj_NextState scripts (see state_machine)
        self.slots = set()            # memory places that a computed jump reads its routine from (slot_key)
        self.found_tables = {}        # tables of routine addresses found by find_tables -> number of entries
        self.auto_spawners = {}       # task spawners found by find_spawners -> number of routines
        self.spawned = set()      # routines handed to a task spawner   # move.l #routine,(a6): object state routines

    # ---------------------------------------------------------------
    def decode(self, addr):
        off = addr - BASE
        code = self.rom[off:off + 10]
        if code[:1] in (b'\x00', b'\x02', b'\x0a') and code[1:3] == b'\x3c\xff':
            code = code[:2] + b'\0' + code[3:]      # ori, andi, eori #$FFxx,ccr: the high byte is ignored, but Capstone refuses it
        for ins in self.md.disasm(code, addr, 1):
            # id 0 = undecodable word; Capstone also prints 'invalid' for illegal addressing modes
            if ins.id != 0 and 'invalid' not in ins.op_str:
                return ins
        # A byte immediate is a word whose high byte the 68000 ignores. Capstone refuses `andi.b #$ef,ccr` written $023C $FFEF (Cyber-Lip):
        # read it again with that byte cleared. The generator keeps such an instruction as raw words, because it cannot be assembled the same.
        code = self.rom[off:off + 10]
        if len(code) >= 4 and code[2] and (code[0] in (0x00, 0x02, 0x04, 0x06, 0x0A, 0x0C) and code[1] < 0x40 or code[0] & 0xF0 == 0x10 and code[1] & 0x3F == 0x3C):
            for ins in self.md.disasm(code[:2] + b'\0' + code[3:], addr, 1):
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
        while self.queue or self.pending_tables:
            if not self.queue:
                for tbl, src in self.pending_tables:
                    self.add_ref(tbl, src, 'table')
                todo, self.pending_tables = sorted(set(self.pending_tables)), []
                for tbl, src in todo:
                    if tbl not in self.tables:
                        self.long_table(tbl, src)
                continue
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
                        if mn.startswith('pea'):
                            self.pushed.add(t)       # pea.l ADDR: a return address too when it decodes as code (a text or a table does not)
                        self.add_ref(t, addr, 'data')
                for mm in re.finditer(r'#\$([0-9a-f]+)', ins.op_str):
                    v = int(mm.group(1), 16)
                    if in_rom(v) and v % 2 == 0 and mn.endswith('.l') and addr not in self.hints.get('number', ()) \
                            and imm_is_pointer(ins, v):
                        self.add_ref(v, addr, 'imm')
                        if mn == 'move.l' and STATE_FIELD.match(ins.op_str) \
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
                        self.spawn_arg(prev, self.branch_target(ins))
                elif mn in ('jsr', 'jmp'):
                    t, kind = self.ea_target(ins)
                    if t is not None and '(pc,' not in ins.op_str.replace(' ', '') \
                            and ',' not in ins.op_str:
                        self.push(t, addr, 'code')
                        if mn == 'jsr' and t in self.hints.get('spawner', ()):
                            self.spawn_arg(prev, t)
                    else:
                        self.indirect_jump(ins, prev)
                if mn in STOPPERS:
                    break
                if addr in self.hints.get('noreturn', ()):
                    break
                if mn == 'jsr' or mn.startswith('bsr'):
                    nxt = self.after_inline(nxt, self.branch_target(ins) if mn.startswith('bsr') else self.ea_target(ins)[0])
                prev = (prev + [ins])[-16:]
                addr = nxt

    def after_inline(self, addr, target):
        """Where the program goes on after a call to a routine that reads its arguments behind the call (hints inline, inlinetext)"""
        o = addr - BASE
        if target in self.hints.get('inline', ()):
            size, routines = self.hints['inline'][target]
            for k in routines:
                v = struct.unpack('>I', self.rom[o + k:o + k + 4])[0]
                if in_rom(v) and v % 2 == 0 and v >= 0x200:
                    self.push(v, addr + k, 'code')
            return addr + size
        if target in self.hints.get('inlinetext', ()):
            skip, end, codes = self.hints['inlinetext'][target]
            o += skip
            while o < SIZE and self.rom[o] != end:
                o += 1 + codes.get(self.rom[o], 0)
            return BASE + (o + 2 & ~1)
        return addr

    # ---------------------------------------------------------------
    def indirect_jump(self, ins, prev):
        """Resolve a computed jmp/jsr from the instructions just before it (same linear run).

        Idioms (tools/README.md):
          movea.l tbl(pc,dN.w),aJ ; ... ; jmp (aJ)              long table, pc-relative
          lea tbl(pc),aT ; ... ; movea.l (aT,dN.w),aJ ; jmp (aJ) long table through a base register (or movea.l #tbl,aT)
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
        if not any(re.search(r',' + jr + r'$', p.op_str.replace(' ', '')) for p in prev):
            self.dispatch.add((ins.address, jr, 'routine', ins.address))     # the register is loaded before a branch: other_paths
            return
        for i in range(len(prev) - 1, -1, -1):
            p = prev[i]
            po = p.op_str.replace(' ', '')
            if not re.search(r',' + jr + r'$', po):
                continue
            if p.mnemonic.startswith('lea'):
                # lea A,aJ ; test ; bcc ; lea B,aJ ; jsr (aJ): every lea of aJ in this run is a target
                for q in prev[:i + 1]:
                    m0 = re.match(r'^\$([0-9a-f]+)(?:\(pc\)|\.l|\.w),' + jr + r'$', q.op_str.replace(' ', ''))
                    if q.mnemonic.startswith('lea') and m0:
                        self.push(int(m0.group(1), 16), q.address, 'code')
                        self.resolved[ins.address] = 'lea'
                self.dispatch.add((ins.address, jr, 'routine', ins.address))
                return
            if p.mnemonic == 'movea.l' and po.startswith('#$'):
                # the same with movea.l #A,aJ
                for q in prev[:i + 1]:
                    m0 = re.match(r'^#\$([0-9a-f]+),' + jr + r'$', q.op_str.replace(' ', ''))
                    if q.mnemonic == 'movea.l' and m0 and in_rom(int(m0.group(1), 16)):
                        self.push(int(m0.group(1), 16), q.address, 'code')
                        self.resolved[ins.address] = 'lea'
                self.dispatch.add((ins.address, jr, 'routine', ins.address))
                return
            if p.mnemonic not in ('movea.l', 'move.l'):
                return                          # jump register set by something else
            if re.match(r'^(-?\$[0-9a-f]+)?\((a[0-6])\),a\d$', po) or re.match(r'^\$[0-9a-f]+\.[lw],a\d$', po) \
                    or po.startswith('(a7)+,'):
                # routine pointer read from RAM (object state slot, callback) or popped from the stack:
                # its targets are the routine addresses stored there (move.l #routine,...), traced as roots
                self.resolved[ins.address] = 'ram slot'
                if not po.startswith('(a7)'):
                    self.slots.add(slot_key(po.rsplit(',', 1)[0]))
                return
            m1 = re.match(r'^\$([0-9a-f]+)\(pc,d\d\.w\),a\d$', po)
            if m1:
                self.long_table(int(m1.group(1), 16), p.address)
                self.resolved[ins.address] = 'long table'
                self.dispatch.add((ins.address, jr, 'routine', ins.address))
                return
            m2 = re.match(r'^\((a\d),d\d\.w\),a\d$', po)
            if m2:
                base = m2.group(1)
                for q in reversed(prev[:i]):
                    qo = q.op_str.replace(' ', '')
                    if re.search(r',' + base + r'$', qo):
                        m3 = re.match(r'^\$([0-9a-f]+)(?:\(pc\)|\.l),a\d$', qo) if q.mnemonic.startswith('lea') else \
                            re.match(r'^#\$([0-9a-f]+),a\d$', qo) if q.mnemonic == 'movea.l' else None
                        if not m3 or not in_rom(int(m3.group(1), 16)):
                            break
                        # several leas in a row (lea A ; test ; bcc ; lea B): each one is a table
                        self.pending_tables.append((int(m3.group(1), 16), q.address))
                        self.resolved[ins.address] = 'long table'
                self.dispatch.add((p.address, base, 'table', ins.address))
            return

    def other_paths(self):
        """A computed jump can be reached by several branches that load different addresses (lea A ; bra L ; lea B ; L: movea.l (a0,d0.w),a1 ; jsr (a1)),
        while indirect_jump() only sees the instructions just before it. This follows every way back to the jump, up to 60 instructions, and
        takes the table (or the routine) loaded on each one. Returns True when something new was found."""
        new = False
        for start, reg, kind, jump in sorted(self.dispatch):
            todo, seen = [start], {start}
            while todo and len(seen) < 60:
                a = todo.pop()
                before = {s for s, k in self.refs.get(a, ()) if k == 'code' and s in self.insn and self.insn[s].mnemonic[0] in 'bd'
                          and not self.insn[s].mnemonic.startswith('bsr')}
                o = a - 1 - BASE
                p = self.owner[o] if o >= 0 else None
                if p is not None and p in self.insn and p + self.insn[p].size == a \
                        and self.insn[p].mnemonic not in STOPPERS and not self.insn[p].mnemonic.startswith('bra'):
                    before.add(p)
                for s in before - seen:
                    seen.add(s)
                    ins = self.insn[s]
                    if not re.search(r'(^|,)' + reg + r'$|\(' + reg + r'\)\+|-\(' + reg + r'\)', ins.op_str.replace(' ', '')) \
                            or ins.mnemonic[:3] in ('cmp', 'tst'):
                        todo.append(s)
                        continue
                    m2 = re.match(r'^\((a\d),d\d\.w\),a\d$', ins.op_str.replace(' ', '')) if kind == 'routine' and ins.mnemonic == 'movea.l' else None
                    if m2 and (s, m2.group(1), 'table', jump) not in self.dispatch:
                        self.dispatch.add((s, m2.group(1), 'table', jump))
                        new = True
                    m1 = re.match(r'^\$([0-9a-f]+)\(pc,d\d\.w\),a\d$', ins.op_str.replace(' ', '')) if kind == 'routine' and ins.mnemonic == 'movea.l' else None
                    if m1 and int(m1.group(1), 16) not in self.tables and (s, 'pc table') not in self.paths_done:
                        self.paths_done.add((s, 'pc table'))     # movea.l A(pc,d0.w),a0 ; test ; bcc ; movea.l B(pc,d0.w),a0 ; jmp (a0)
                        self.long_table(int(m1.group(1), 16), s)
                        self.resolved.setdefault(jump, 'long table')
                        new = True
                    v = self.address_loaded(ins)             # reg is set here: a constant address, or the end of this way
                    if v is None or not in_rom(v) or v < 0x200 or v % 2 or (s, kind) in self.paths_done or v in self.hints.get('data', ()):
                        continue
                    self.paths_done.add((s, kind))
                    if kind == 'routine' or v in self.tables:
                        self.resolved.setdefault(jump, 'lea' if kind == 'routine' else 'long table')
                    if kind == 'table' and v not in self.tables:
                        first = struct.unpack('>I', self.rom[v - BASE:v - BASE + 4])[0]
                        if first in self.insn or in_rom(first) and first >= 0x200 and first % 2 == 0 and speculative_ok(self, first):
                            self.long_table(v, s)
                            self.resolved.setdefault(jump, 'long table')
                            new = True
                    elif kind == 'routine' and v not in self.insn and self.owner[v - BASE] is None and speculative_ok(self, v):
                        self.push(v, s, 'code')
                        new = True
        return new

    @staticmethod
    def address_loaded(ins):
        """Address that `lea ADDR,aN` or `movea.l #ADDR,aN` loads, else None"""
        op = ins.op_str.replace(' ', '')
        mm = re.match(r'^\$([0-9a-f]+)(?:\(pc\)|\.l|\.w),a\d$', op) if ins.mnemonic.startswith('lea') else \
            re.match(r'^#\$([0-9a-f]+),a\d$', op) if ins.mnemonic == 'movea.l' else None
        return int(mm.group(1), 16) if mm else None

    def find_spawners(self):
        """Task spawners found without a hint: a routine called right after `lea routine,a0` or `movea.l #routine,a0`, that stores a0 in memory (the
        routine slot of the task), where every address loaded reads as code. Returns the new ones; their arguments are traced as code."""
        order = sorted(self.insn)
        at = {a: i for i, a in enumerate(order)}
        calls = {}
        for i, a in enumerate(order):
            ins = self.insn[a]
            if ins.mnemonic != 'jsr' and not ins.mnemonic.startswith('bsr'):
                continue
            tgt = self.branch_target(ins) if ins.mnemonic.startswith('bsr') else \
                (None if ',' in ins.op_str or ins.op_str.startswith('(') else self.ea_target(ins)[0])
            if tgt is None or not in_rom(tgt) or tgt in self.hints['spawner'] or tgt in self.auto_spawners:
                continue
            arg = None
            for k in range(1, 7):
                p = self.insn[order[i - k]] if i >= k else None
                if p is None or p.address + p.size != order[i - k + 1] or p.mnemonic[:3] in ('jsr', 'bsr', 'rts', 'bra', 'jmp'):
                    break
                po = p.op_str.replace(' ', '')
                if po.endswith(',a0'):
                    arg = self.address_loaded(p)
                    break
            if arg is not None:
                calls.setdefault(tgt, set()).add(arg)
        new = []
        for tgt, args in sorted(calls.items()):
            if self.stores_a0(tgt) and all(in_rom(v) and v % 2 == 0 and (v in self.insn or speculative_ok(self, v, strict=True))
                                      for v in args):
                new.append(tgt)
                self.auto_spawners[tgt] = len(args)
                self.hints['spawner'].add(tgt)
                for v in sorted(args):
                    self.push(v, None, 'code')
                    self.spawned.add(v)
        return new

    def find_tables(self, least=4):
        """Tables of routine addresses that no instruction pattern gave: at least `least` longs in a row in untraced bytes, each one
        a known instruction or an address that reads as code just after the end of a routine, 3 of them different. The top
        byte may hold a number (the 68000 ignores it), the same rule as the `longtable24` hint."""
        good = {}

        def routine(o):
            if o + 4 > SIZE or any(self.owner[o + k] is not None for k in range(4)):
                return None
            v = struct.unpack('>I', self.rom[o:o + 4])[0]
            v = v & 0xFFFFFF if v >> 24 < 0x80 else 0
            if not in_rom(v) or v < 0x200 or v % 2:
                return None
            if v in self.hints['data']:
                return None
            if v not in good:
                good[v] = (v in self.insn or self.owner[v - BASE] is None and speculative_ok(self, v, strict=True)) \
                    and self.after_end(v)
            return v if good[v] else None
        new, o = False, 0x200
        while o < SIZE - 4 * least:
            run = []
            while (v := routine(o + 4 * len(run))) is not None:
                run.append(v)
            if len(run) < least or len(set(run)) < 3:
                o += 2
                continue
            for i, v in enumerate(run):
                if v not in self.insn:
                    self.push(v, BASE + o + 4 * i, 'code')
                    new = True
            if new:
                self.found_tables[BASE + o] = len(run)
                self.run()
                good.clear()
            o += 4 * len(run)
        return new

    def after_end(self, v):
        """Does the word before v end a routine (rts, rte, jmp (aN)), or a jmp / bra.w of two or three words?"""
        o = v - BASE
        w = [struct.unpack('>H', self.rom[o - k:o - k + 2])[0] for k in (2, 4, 6)]
        return w[0] in (0x4E75, 0x4E73) or 0x4ED0 <= w[0] <= 0x4ED7 or w[1] in (0x6000, 0x4EFA, 0x4EF8) or w[2] == 0x4EF9

    def slot_routines(self):
        """Routines written as `move.l #routine,<place>`, where a computed jump reads <place>, or where the address reads as code
        just after the end of another routine. Traces them; True when new."""
        new = False
        for a in sorted(self.insn):
            ins = self.insn[a]
            if ins.mnemonic != 'move.l' or a in self.hints['number']:
                continue
            mm = re.match(r'^#\$([0-9a-f]+),(.+)$', ins.op_str.replace(' ', ''))
            if not mm or not re.search(r'\(a[0-7]\)$|^\$[0-9a-f]+\.[lw]$', mm.group(2)):
                continue
            v = int(mm.group(1), 16)
            if v in self.hints['data']:
                continue
            if slot_key(mm.group(2)) not in self.slots and not (in_rom(v) and v >= 0x200 and self.after_end(v)):
                continue
            # written in a known slot and just after the end of a routine: two proofs, the strict reading is not needed
            strict = slot_key(mm.group(2)) not in self.slots or not (in_rom(v) and v >= 0x200 and self.after_end(v))
            if in_rom(v) and v >= 0x200 and v % 2 == 0 and self.owner[v - BASE] is None and speculative_ok(self, v, strict=strict):
                self.push(v, a, 'code')
                self.run()
                new = True
        return new

    def stores_a0(self, start):
        """Does the routine keep a0 as a long at (aN) or x(aN), before any change of a0 and within its first 40 instructions?"""
        a = start
        for _ in range(40):
            ins = self.insn.get(a)
            if ins is None:
                return False
            op = ins.op_str.replace(' ', '')
            if ins.mnemonic == 'move.l' and re.match(r'^a0,(-?\$[0-9a-f]+)?\(a[1-6]\)$', op):
                return True
            if op.endswith(',a0') or ins.mnemonic in STOPPERS:
                return False
            a += ins.size
        return False

    def spawn_arg(self, prev, spawner=None):
        """Call to a task spawner (hint `spawner`): the routine address it receives in a0 (or in the register of the hint), loaded by a
        `lea routine(pc),a0`, `lea routine.l,a0` or `movea.l #routine,a0` a few instructions before, is code."""
        reg = self.hints.get('spawner_reg', {}).get(spawner, 'a0')
        for p in reversed(prev):
            po = p.op_str.replace(' ', '')
            if po.endswith(',' + reg):
                v = self.address_loaded(p)
                if v is not None and in_rom(v):
                    self.push(v, p.address, 'code')
                    self.spawned.add(v)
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

    def records(self, tbl, count, step):
        """Spawn list: `count` records of `step` bytes that each start with the address of a routine; any other first long ends a group."""
        for a in range(tbl, tbl + count * step, step):
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
            if in_rom(v) and v >= 0x200 and v % 2 == 0:
                self.push(v, a, 'code')

    def long_table2(self, tbl):
        """Table of pointers to routine tables (two-level dispatch: jsr table[a][b])."""
        a, subs = tbl, []
        while in_rom(a) and (a - BASE) + 4 <= SIZE and a not in subs:
            if a != tbl and a in self.refs and any(k != 'table' for _, k in self.refs[a]):
                break
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
            if not in_rom(v) or v % 2 or v < 0x200:
                break
            subs.append(v)
            self.add_ref(v, a, 'table')
            a += 4
        for v in subs:                          # sub-tables end where the next one starts
            self.add_ref(v, tbl, 'subtable')
        for v in sorted(set(subs)):
            self.long_table(v, None)
        self.ptr_tables[tbl] = len(subs)

    def null_run(self, a, end, left):
        """Number of zero longs at a when they are unused slots of a routine table: the next long must be the address of something that
        reads as code. Pulstar starts its twelve object tables with such a slot. 0 when the zeros are something else."""
        k = 0
        while a + 4 * k < end and (a - BASE) + 4 * k + 8 <= SIZE and (left is None or k < left):
            o = a - BASE + 4 * k
            if self.owner[o] is not None:
                return 0
            v = struct.unpack('>I', self.rom[o:o + 4])[0]
            if v:
                ok = in_rom(v) and v % 2 == 0 and v >= 0x200 and (v in self.insn or speculative_ok(self, v))
                return k if ok else 0
            k += 1
        return 0

    def long_table(self, tbl, src, limit=None):
        n = 0
        a = tbl
        end = BASE + SIZE
        while in_rom(a) and (a - BASE) + 4 <= SIZE:
            if n and a in self.refs and any(k != 'table' for _, k in self.refs[a]):
                break
            if self.owner[a - BASE] is not None or n == limit:
                break
            v = struct.unpack('>I', self.rom[a - BASE:a - BASE + 4])[0]
            if v == 0 and (k := self.null_run(a, end, None if limit is None else limit - n)):
                n += k                          # unused slots inside the table
                a += 4 * k
                continue
            if not in_bios(v):
                if not in_rom(v) or v % 2 or v < 0x200:
                    break
                self.push(v, a, 'code')
                if v > tbl:
                    end = min(end, v)
            n += 1
            a += 4
            if a >= end:                        # the first routine of the table starts here
                break
        if n:
            self.tables[tbl] = (4, n, 'code_ptr')
            self.add_ref(tbl, src, 'table')


def free_mask(rom, minrun=config.C['free_run']):
    """Runs of $FF long enough to be free space. Shorter ones can be entries of tables (52 to 64 bytes in King of the Monsters 2)."""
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
    hints = {'entry': [], 'noreturn': set(), 'longtable': [], 'longtable24': [], 'longtable2': [], 'records': [], 'resolved': set(), 'number': set(), 'address': set(), 'a4': set(), 'spawner': set(), 'spawner_reg': {}, 'data': set(), 'inline': {}, 'inlinetext': {}}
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
            hints['longtable'].append((val, int(parts[2]) if len(parts) > 2 else None))   # optional entry count
        elif key == 'records':          # records ADDR COUNT STEP, COUNT decimal and STEP hexadecimal
            hints['records'].append((val, int(parts[2]), int(parts[3], 16)))
        elif key == 'longtable2':
            hints['longtable2'].append(val)
        elif key == 'resolved':
            hints['resolved'].add(val)
        elif key == 'longtable24':
            hints['longtable24'].append(val)
        elif key == 'number':
            hints['number'].add(val)
        elif key == 'address':          # instruction whose immediate long is a data address
            hints['address'].add(val)
        elif key == 'a4':
            hints['a4'].add(val)
        elif key == 'data':             # never trace this address as code
            end = int(parts[2].lstrip('$'), 16) if len(parts) > 2 else val + 1      # data ADDR [END]: END is the first address after the data
            hints['data'].update(range(val, end, 2))
        elif key == 'spawner':
            hints['spawner'].add(val)          # spawner ADDR [REGISTER]: the routine is received in a0, or in this register
            if len(parts) > 2:
                hints['spawner_reg'][val] = parts[2]
        elif key == 'inline':           # inline ADDR BYTES [OFFSET ...]: this routine reads BYTES bytes after its call and returns past them;
            hints['inline'][val] = (int(parts[2]), [int(p) for p in parts[3:]])      # at each OFFSET (decimal) is the address of a routine
        elif key == 'inlinetext':       # inlinetext ADDR SKIP END [CODE=EXTRA ...]: SKIP bytes, then a text closed by the byte END, then even;
            hints['inlinetext'][val] = (int(parts[2]), int(parts[3], 16),            # a CODE byte is followed by EXTRA bytes
                                        {int(p.split('=')[0], 16): int(p.split('=')[1]) for p in parts[4:]})
        else:
            raise SystemExit(f'{path}: unknown hint {key}')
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
    # security code of the cartridge, called by the system ROM through the address at $182 (its a5 is not the one of the game: foreign_a5)
    v = struct.unpack('>I', rom[0x182:0x186])[0]
    if in_rom(v) and v % 2 == 0 and v >= 0x200:
        t.push(v, BASE + 0x182, 'code')
    for e in hints['entry']:
        t.push(e)
    t.run()
    # every P ROM address executed in a MAME coverage run (coverage/*.txt) is an instruction start (C):
    # trace from them before the tables and the speculative passes, so that they win any overlap
    for a in sorted(mame_addresses()):
        if t.owner[a - BASE] is None:
            t.push(a, None, 'mame')
            t.run()
    for tbl, limit in hints['longtable']:
        t.long_table(tbl, None, limit)
    for tbl in hints['longtable2']:
        t.long_table2(tbl)
    for a in hints['resolved']:
        t.resolved[a] = 'hint'
    for tbl in hints['longtable24']:
        t.long_table24(tbl, None)
    for tbl, count, step in hints['records']:
        t.records(tbl, count, step)
    t.run()
    done, sm_done, pea_done = set(), set(), set()
    before = None
    while before != len(t.insn):      # the speculative pass finds routines that store others: go round until nothing is new
        before = len(t.insn)
        # object state routines: every move.l #routine,(a6) found so far, until no new one appears
        while t.other_paths() or t.pushed - pea_done or t.state_ptrs - done or t.state_machines - sm_done or (config.C['find_spawners'] and (t.find_spawners() or t.slot_routines() or t.find_tables())):
            t.run()
            for v in sorted(t.state_machines - sm_done):
                sm_done.add(v)
                t.state_machine(v)
            for v in sorted(t.pushed - pea_done):
                pea_done.add(v)
                if v >= 0x200 and v % 2 == 0 and t.owner[v - BASE] is None and speculative_ok(t, v, strict=True):
                    t.push(v, None, 'code')
            for v in sorted(t.state_ptrs - done):
                done.add(v)
                if t.owner[v - BASE] is None and speculative_ok(t, v):
                    t.push(v)
            t.run()
        speculate(t)
    return t


def speculate(t):
    # speculative: code pointers stored as immediates (move.l #$C1xxxx,...)
    changed = True
    while changed:
        changed = False
        for tgt, srcs in sorted(t.refs.items()):
            # only a pointer load counts: addi / subi / andi / move.l #n,x(aN) longs are speeds and masks here
            if not any(k == 'imm' and (config.C['speculative_pointers'] == 'all' or t.insn[s].mnemonic == 'movea.l') for s, k in srcs):
                continue
            if not in_rom(tgt) or tgt % 2 or t.owner[tgt - BASE] is not None or tgt in t.hints['data']:
                continue              # (a `data` hint is never traced: without this test the loop does not end)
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
            if t.refs.get(a) or a in t.hints['data']:
                continue          # something loads this address: a table, or code found another way
            if speculative_ok(t, a, strict=True):
                t.speculative.append((a, 'orphan'))
                t.push(a)
                t.run()
                changed = True


COVERAGE_DIR = os.path.join(config.ROOT, 'coverage')


def mame_addresses():
    """GAME_COVERAGE: the same addresses moved to another build."""
    cov_dir = os.environ.get('GAME_COVERAGE') or COVERAGE_DIR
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
        if ins.mnemonic.endswith('.b') and '#$' in ins.op_str and ins.size >= 4 and ins.mnemonic[:4] not in ('addq', 'subq') and ins.mnemonic[:3] in \
                ('ori', 'and', 'sub', 'add', 'eor', 'cmp', 'mov') and t.rom[off + 2] not in (0x00, 0xFF):
            return False      # byte immediate with a stray high byte: data
        if w[0] == 0 and w[1] < 8 and ins.mnemonic == 'ori.b':
            return False      # $000N xxxx: a long pointer table ($0N0000-$0NFFFF), not ori.b #x,dN
        # text test: up to the end of the routine only (`movea.l (a7)+,a4 ; rts ; movea.l #` reads as "(_Nu |")
        ahead = next((k for k in range(0, 8, 2) if t.rom[off + k:off + k + 2] in (b'\x4e\x75', b'\x4e\x73')), 8)
        if strict and (w in (b'\x00\x00', b'\xff\xff') or TEXTY.match(t.rom[off:off + ahead])):
            return False
        n += 1
        if ins.mnemonic in STOPPERS or ins.mnemonic.startswith('bra'):
            thunk = n == 2 and t.rom[start - BASE:start - BASE + 2] == b'\x4e\xb9' \
                and struct.unpack('>I', t.rom[start - BASE + 2:start - BASE + 6])[0] in t.insn   # jsr known ; rts
            return n >= 3 or thunk or not strict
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
    for a, i in sorted(t.insn.items()):
        if i.mnemonic in ('jmp', 'jsr') and '(' in i.op_str and a not in t.resolved \
                and not re.match(r'^\$[0-9a-f]+\(pc\)$', i.op_str):
            print(f"  unresolved ${a:06X} {i.mnemonic} {i.op_str}")
    tot = {k: kinds.count(k) for k in 'CDF'}
    for a, why in t.speculative:
        print(f"  speculative ${a:06X} ({why})")
    print(f"code {tot['C']}  data {tot['D']}  free {tot['F']}  insns {len(t.insn)}  conflicts {len(t.conflicts)}")
    for s, e, k in runs:
        if k == 'D' and e - s >= 16:
            print(f"  DATA ${BASE + s:06X}-${BASE + e - 1:06X} {e - s:6d}")
