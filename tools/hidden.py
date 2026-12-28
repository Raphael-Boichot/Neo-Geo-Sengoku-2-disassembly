#!/usr/bin/env python3
"""Candidates for hidden features, straight from the trace: run it as soon as the program is traced (`make hidden`).

Usage: hidden.py <build/prom.mame> [report.md]

1. Switches nobody turns on: work RAM that the program tests but only ever clears. Development switches are of this kind
   ($100000 and $100001 in King of the Monsters 2 and Sengoku 2). Writes through a register are not seen: check each candidate.
2. Reads of the DIP switches of the board ($300001) and of the settings kept by the system ROM.
3. Button codes: tables of single buttons or directions, such as the 99 credits code of King of the Monsters 2.
4. Texts that name a tool or a test.
5. Code that nothing calls: whole routines left in the ROM, such as the stage select of Mutation Nation. Until the trace is complete, many are
   only entries that the tracer missed: the first lines (text, buttons) are the ones to read.
6. Tests of the buttons, for codes written as instructions and not as tables. Copies of the pads that the game keeps in RAM are followed once.
7. Bytes of the program ROM's first 512 bytes that the code tests by absolute address: a switch that only a development board could change, as the
   $DB at $0000FF of Magician Lord. Try it with ROMPOKES of mame_run.lua.
8. Code in bytes that the trace took for data: tools of the developers that nothing calls and nothing points to, such as the palette editor and the
   sound test of Cyber-Lip. Read each block, then add its entries to tools/hints.txt.
9. The same for single routines that call only known code.

Everything here is a candidate, tag ?. In the documentation, keep three separate lists: debug switches (RAM or DIP switches that the
game never sets), genuine menus, and codes that a player can enter. What is reached normally in one mode, AES or MVS, is genuine: hidden means
reachable in neither (Magician Lord has two programs: judge each on its own).
"""
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config    # noqa: E402
import gen_source as G  # noqa: E402
import symbols as S     # noqa: E402
import trace as T       # noqa: E402

SETTINGS = {0x300001: 'DIP switches of the board', 0x10FD82: 'BIOS_MVS_FLAG (0 = AES)', 0x10FD83: 'BIOS_COUNTRY_CODE'}
SETTINGS.update({0x10FD84 + i: f'soft DIP byte {i}' for i in range(16)})
SETTINGS.update({0x380000: 'REG_STATUS_B (Start, Select, card, AES or MVS)'})
BUTTONS = {0x01: 'Up', 0x02: 'Down', 0x04: 'Left', 0x08: 'Right', 0x10: 'A', 0x20: 'B', 0x40: 'C', 0x80: 'D'}
WORDS = re.compile(rb'DEBUG|TEST|EDIT|VIEWER|SELECT|SOUND|CODE|PALET|COLOR|CHECK|OBJECT|CREDIT|MUTEKI|INVINC|STAGE|AREA|ROUND|WARP|VERSION|(?:19|20)[89][0-9]')
SIZE = {'b': 1, 'w': 2, 'l': 4}


def ram_accesses(t):
    """(address, size, kind, instruction): kind = read, clear (0 written, or a bit cleared), write (anything else), address (lea, pea)"""
    for a in sorted(t.insn):
        ins = t.insn[a]
        mn, op = ins.mnemonic, ins.op_str.replace(' ', '')
        base = mn.split('.')[0]
        size = SIZE.get(mn.rsplit('.', 1)[-1], 1 if base in ('btst', 'bclr', 'bset', 'bchg', 'st', 'sf', 'tas') else 2)
        parts = re.split(r',(?![^(]*\))', op)
        for i, p in enumerate(parts):
            k = re.match(r'^\$([0-9a-f]+)\.[lw]$', p)
            if k:
                v = int(k.group(1), 16)
            else:
                k = re.match(r'^(-?)\$([0-9a-f]+)\(' + G.REG + r'\)$', p)
                if not k and p != f'({G.REG})' or G.A5_BASE is None or any(f <= a < e for f, e in G.FOREIGN_A5):
                    continue
                v = G.A5_BASE + (int(k.group(2), 16) * (-1 if k.group(1) else 1) if k else 0)
            dest = i == len(parts) - 1
            if base in ('lea', 'pea', 'jsr', 'jmp'):
                kind = 'address'
            elif base in ('clr', 'sf', 'bclr'):
                kind = 'clear'
            elif base in ('tst', 'btst', 'cmp', 'cmpi') or not dest:
                kind = 'read'
            elif base == 'move' and re.match(r'^#\$0+$', parts[0]):
                kind = 'clear'
            elif base == 'andi':
                kind = 'clear'
            else:
                kind = 'write'
            yield v, size, kind, ins


def flag_bits(t):
    """(address, bit) -> (cleared by bclr, [tests]) for the bits of RAM bytes that are tested by btst and never set by an instruction that is seen.
    A byte written from a register or from memory is left out: any bit may come from there. So is a byte that is part of a larger write."""
    test, setby, clear, opaque = {}, {}, set(), set()
    for v, size, kind, ins in ram_accesses(t):
        if not 0x100000 <= v < 0x10F300:
            continue
        mn = ins.mnemonic.split('.')[0]
        k = re.match(r'^#\$([0-9a-f]+), ', ins.op_str)
        n = int(k.group(1), 16) if k else None
        if mn == 'btst' and n is not None:
            test.setdefault((v, n & 7), []).append(ins.address)
        elif mn == 'bclr' and n is not None:
            clear.add((v, n & 7))
        elif mn in ('bset', 'bchg') and n is not None:
            setby.setdefault(v, set()).add(n & 7)
        elif kind == 'write':
            for b in range(size):
                if n is None or mn in ('addq', 'addi', 'subq', 'subi'):
                    opaque.add(v + b)
                else:
                    value = n >> 8 * (size - 1 - b) & 0xFF
                    setby.setdefault(v + b, set()).update(i for i in range(8) if value >> i & 1)
    return {(v, b): ((v, b) in clear, a) for (v, b), a in test.items() if v not in opaque and b not in setby.get(v, ())}


PADS = set(range(0x10FD94, 0x10FDAE))      # the four pads and the Start / Select bytes of the system ROM
PADS |= {0x300000, 0x340000}               # the pads themselves (REG_P1CNT, REG_P2CNT): Pulstar reads the ship controls there


def absolute(ins):
    """Operands of an instruction, with the RAM addressed through the base register (a5, or base_register of game.json) written as absolute addresses: `-$3fe6(a5)` becomes `$10401a.l`"""
    if G.A5_BASE is None or any(f <= ins.address < e for f, e in G.FOREIGN_A5):
        return ins.op_str
    return re.sub(r'(?<![\w$])(-?)(?:\$([0-9a-f]+))?\(' + G.REG + r'\)(?!\+)',
                  lambda k: f'${G.A5_BASE + int(k.group(2) or "0", 16) * (-1 if k.group(1) else 1):x}.l' if k.group(2) or not k.group(1) else k.group(0),
                  ins.op_str)


def operands(ins):
    """Absolute addresses of an instruction"""
    return [int(x, 16) for x in re.findall(r'(?<!#)\$([0-9a-f]{5,6})', absolute(ins))]


def bytes_read(ins):
    """Bytes of absolute addresses that an instruction reads: `move.w $101074,d0` reads $101074 and $101075"""
    a = operands(ins)
    if ins.mnemonic.startswith('move') and re.search(r', \$[0-9a-f]+(\.[lw])?$', absolute(ins)):
        a = a[:-1]
    n = SIZE.get(ins.mnemonic.rsplit('.', 1)[-1], 1)
    return {v + k for v in a for k in range(n)}


def pad_copies(t):
    """The pads of the system ROM and the RAM words where the game copies them (move pad,dN ... move dN,RAM), followed once more."""
    found, order = set(PADS), sorted(t.insn)
    for _ in range(2):
        for n, a in enumerate(order):
            i = t.insn[a]
            if not i.mnemonic.startswith('move') or not bytes_read(i) & found:
                continue
            dest = absolute(i).rsplit(', ', 1)[-1]
            if re.match(r'^\$10[0-9a-f]{4}', dest):
                found.add(int(dest[1:7], 16))
            elif re.match(r'^d[0-7]$', dest):
                for b in order[n + 1:n + 16]:
                    j = t.insn[b]
                    if j.mnemonic in T.STOPPERS:
                        break
                    if j.mnemonic.startswith('move') and absolute(j).startswith(dest + ', $10'):
                        found.add(operands(j)[0])
                    elif j.mnemonic.startswith('move') and absolute(j).endswith(', ' + dest):
                        break
    return {v for v in found if v in PADS or 0x100000 <= v < 0x10F300}


def orphan_body(t, start, limit=400):
    """Instructions reached from an entry by falling through and by branches, without entering calls"""
    seen, todo = {}, [start]
    while todo and len(seen) < limit:
        a = todo.pop()
        while a in t.insn and a not in seen and len(seen) < limit:
            i = seen[a] = t.insn[a]
            mn = i.mnemonic
            if mn.startswith('b') and not mn.startswith(('bs', 'btst', 'bclr', 'bchg')) or mn.startswith('db'):
                mm = re.search(r'\$([0-9a-f]+)$', i.op_str)
                if mm:
                    todo.append(int(mm.group(1), 16))
            if mn in T.STOPPERS or mn.startswith('bra'):
                break
            a += i.size
    return [seen[a] for a in sorted(seen)]


def buried_code(rom, t, kinds):
    """Blocks of routines that call each other inside untraced bytes: [(calls, entries that are called, starts after an rts that nobody calls)]"""
    word = lambda o: int.from_bytes(rom[o:o + 2], 'big')    # noqa: E731
    calls = []
    for o in range(0x200, T.SIZE - 6, 2):
        if kinds[o] != 'D' or T.BASE + o in t.insn:
            continue
        if word(o) in (0x4EB9, 0x4EF9):
            v = int.from_bytes(rom[o + 2:o + 6], 'big')
        elif word(o) == 0x6100:                              # bsr.w
            v = T.BASE + o + 2 + (word(o + 2) ^ 0x8000) - 0x8000
        else:
            continue
        if T.in_rom(v) and v % 2 == 0 and v - T.BASE >= 0x200 and kinds[v - T.BASE] == 'D' and T.speculative_ok(t, v, strict=True):
            calls.append((T.BASE + o, v))
    blocks = []
    for a in sorted({x for c in calls for x in c}):
        if blocks and a - blocks[-1][-1] < 0x400:
            blocks[-1].append(a)
        else:
            blocks.append([a])
    out = []
    for b in blocks:
        mine = [(a, v) for a, v in calls if b[0] <= a <= b[-1]]
        if len(mine) < 3:
            continue
        called = sorted({v for _, v in mine})
        after = [a + 2 for a in range(b[0] - 0x100, b[-1] + 0x100, 2) if kinds[a - T.BASE] == 'D' and word(a - T.BASE) in (0x4E75, 0x4E73)]
        out.append((mine, called, [a for a in after if a not in called and kinds[a - T.BASE] == 'D' and T.speculative_ok(t, a, strict=True)]))
    return out


def leftovers(rom, t, kinds, last=400):
    """Untraced routines that only call known code, so that nothing in buried_code shows them (the stage skip of Cyber-Lip at $0032BC):
    [(start, rts, instructions, calls)]. From each rts in untraced bytes, the longest stretch before it that reads as code down to that rts."""
    found, floor = [], 0
    for o in range(0x200, T.SIZE - 1, 2):
        if kinds[o] != 'D' or rom[o:o + 2] != b'\x4e\x75':
            continue
        low = o
        while low - 2 >= max(floor, 0x200) and o - low < 2 * last and kinds[low - 2] == 'D':
            low -= 2
        best = None
        for start in range(low, o, 2):
            a, body = T.BASE + start, []
            while a < T.BASE + o:
                i = t.decode(a)
                if i is None:
                    break
                body.append(i)
                a += i.size
            if a != T.BASE + o or len(body) < 4:
                continue
            inside, good, calls = {i.address for i in body} | {a}, True, []
            for i in body:
                mn, v = i.mnemonic, t.branch_target(i) if i.mnemonic[0] in 'bd' and i.op_str and i.operands else None
                if mn in ('jsr', 'jmp') or mn.startswith('bsr'):
                    v = v if v is not None else t.ea_target(i)[0]
                    if v is not None:
                        calls.append(v)
                        good &= v in t.insn or 0xC00000 <= v < 0xC20000 or v in inside
                elif v is not None:
                    good &= v in inside or v in t.insn
            ram = any(re.search(r'\$10[0-9a-f]{4}\.l', absolute(i)) for i in body)
            plain = body[0].mnemonic.startswith(('lea', 'move', 'tst', 'cmpi', 'btst', 'clr', 'jsr', 'bsr'))
            if good and plain and (calls or ram) and not (body[0].mnemonic == 'move.b' and body[0].op_str == 'd0, d0'):
                best = (T.BASE + start, T.BASE + o, len(body), calls)
                break
        if best:
            found.append(best)
        floor = o + 2
    return found


def main():
    rom = G.swap(open(sys.argv[1], 'rb').read())
    t = T.trace(rom, T.load_hints(config.HINTS))
    G.setup(rom, t)
    kinds, _ = T.summary(rom, t)
    out = ['# Hidden features: candidates', '', 'Written by `tools/hidden.py`. Every line is a candidate (?) until it is read in the code and tried in MAME.', '']

    touched, reads, loaded, settings = {}, {}, set(), {}
    for v, size, kind, ins in ram_accesses(t):
        if v in SETTINGS and kind == 'read':
            settings.setdefault(v, []).append(ins)
        if not 0x100000 <= v < 0x10F300:
            continue
        for b in range(v, v + size):
            if kind == 'address':
                loaded.add(b)
            else:
                touched.setdefault(b, set()).add(kind)
        if kind == 'read' and ins.mnemonic.split('.')[0] in ('btst', 'tst', 'cmpi', 'move'):
            reads.setdefault(v, []).append(ins)
    out += ['## 1. Tested, never set', '',
            '`cleared`: the program clears it at least once, the strongest sign. `address taken`: a pointer to it exists, so it may be written through a register.', '',
            '| Address | Name | Cleared | Address taken | Tests |', '|---|---|---|---|---|']
    rows = []
    for v, tests in reads.items():
        width = max(SIZE.get(i.mnemonic.rsplit('.', 1)[-1], 1) for i in tests)
        if any('write' in touched.get(v + k, ()) for k in range(width)):       # a word read whose low byte is written is set
            continue
        cleared = 'clear' in touched[v]
        rows.append((v not in (0x100000, 0x100001), not cleared, v in loaded, v, tests))
    for _, unclear, taken, v, tests in sorted(rows, key=lambda r: r[:4]):
        text = ', '.join(f'`{i.address:06X}` {i.mnemonic} {i.op_str.split(",")[0] if i.op_str.startswith("#") else ""}'.strip() for i in tests[:12])
        out.append(f'| `${v:06X}` | {S.RAM.get(v, "")} | {"no" if unclear else "yes"} | {"yes" if taken else "no"} | {text}{" ..." if len(tests) > 12 else ""} |')
    out += ['', '## 1b. Bits of flag bytes, tested and never set', '',
            'Bytes of RAM whose bits are handled one by one: a bit that is tested by btst and that no bset, ori, eori, bchg or move of a constant turns on.', '',
            '| Address | Bit | Cleared one by one | Tests |', '|---|---|---|---|']
    for (v, bit), (unset, tests) in sorted(flag_bits(t).items()):
        out.append(f'| `${v:06X}` | {bit} | {"yes" if unset else "no"} | {", ".join(f"`{a:06X}`" for a in tests[:12])}{" ..." if len(tests) > 12 else ""} |')
    out += ['', '## 2. Board and system settings read by the game', '', '| Address | What | Read at |', '|---|---|---|']
    for v, users in sorted(settings.items()):
        out.append(f'| `${v:06X}` | {SETTINGS[v]} | {", ".join(f"`{i.address:06X}`" for i in users[:16])}{" ..." if len(users) > 16 else ""} |')

    out += ['', '## 3. Tables that look like button codes', '',
            'Runs of 6 to 24 single buttons with an instruction that loads their address. `read near input`: that code also reads the pads.', '',
            '| Table | Loaded at | Read near input | Buttons |', '|---|---|---|---|']
    pad_ram = pad_copies(t)
    pads = {a for a, i in t.insn.items() if bytes_read(i) & pad_ram}
    order = sorted(t.insn)
    for v in sorted(t.refs):
        o = v - T.BASE
        if not T.in_rom(v) or o < 0x200 or kinds[o] != 'D':
            continue
        users = sorted(s for s, k in t.refs[v] if s in t.insn)
        for step in (1, 2):                     # bytes, or words
            run = []
            while len(run) < 40 and o + step * (len(run) + 1) <= T.SIZE:
                b = int.from_bytes(rom[o + step * len(run):o + step * (len(run) + 1)], 'big')
                if b not in BUTTONS:
                    break
                run.append(b)
            if users and 6 <= len(run) <= 24 and len(set(run)) >= 2 and (len(set(run)) < len(run) or run not in (sorted(run), sorted(run, reverse=True))):
                near = any(abs(p - u) < 0x100 for u in users for p in pads)
                out.append(f'| `${v:06X}` | {", ".join(f"`{u:06X}`" for u in users[:4])} | {"yes" if near else "no"} | {" ".join(BUTTONS[b] for b in run)} |')
                break

    out += ['', '## 4. Texts', '', '| Address | Text |', '|---|---|']
    for mm in re.finditer(rb'[ -~]{4,60}', rom):
        if kinds[mm.start()] == 'D' and WORDS.search(mm.group().upper()) and sum(65 <= c <= 90 or 97 <= c <= 122 or c == 32 for c in mm.group()) >= 0.6 * len(mm.group()):
            out.append(f'| `${T.BASE + mm.start():06X}` | {mm.group().decode().replace("|", " ").strip()} |')
    out += ['', '## 5. Code that nothing calls', '', '| Entry | Instructions | Buttons read | Texts |', '|---|---|---|---|']
    rows5 = []
    # an entry whose address stands somewhere in the data is the member of a table that the tracer did not follow: it can be called
    loose = sorted({a for a, _ in t.speculative if a in t.insn})
    named = {v for o in range(0x200, len(rom) - 3, 2) if t.owner[o] is None for v in (int.from_bytes(rom[o:o + 4], 'big'),)} & set(loose)
    for a in [a for a in loose if a not in named]:
        body = orphan_body(t, a)
        texts = []
        for i in body:
            tgt, _ = t.ea_target(i)
            for v in {tgt, *(int(x, 16) for x in re.findall(r'^#\$([0-9a-f]{3,6}), a[0-6]$', i.op_str))} - {None}:
                mm = re.match(rb'[ -~]{5,40}', rom[v - T.BASE:v - T.BASE + 40]) if T.in_rom(v) and kinds[v - T.BASE] == 'D' else None
                if mm and G.TEXT_RUN.match(mm.group()):
                    texts.append(mm.group().decode().replace('|', ' ').strip())
        pads5 = any(bytes_read(i) & pad_ram for i in body)
        rows5.append((-(bool(texts) * 2 + pads5), -len(body), a, pads5, texts))
    for _, n, a, pads5, texts in sorted(rows5)[:40]:
        out.append(f'| `{a:06X}` | {-n} | {"yes" if pads5 else "no"} | {", ".join(dict.fromkeys(texts))[:120]} |')
    out += ['', f'{len(rows5)} entries in all, the 40 most promising above. {len(named)} more have their address in a table and are left out.', '', '## 6. Tests of the buttons', '',
            'Pads and copies: ' + ', '.join(f'`${v:06X}`' for v in sorted(pad_ram - PADS)) + ' and those of the system ROM' + '.', '', '| Address | Test |', '|---|---|']
    for a in sorted(t.insn):
        i = t.insn[a]
        if bytes_read(i) & pad_ram and not re.search(r', \$10[0-9a-f]{4}\.l$', absolute(i)) or i.mnemonic[:4] in ('btst', 'cmpi') and bytes_read(i) & pad_ram:
            out.append(f'| `{a:06X}` | `{i.mnemonic} {absolute(i)}` |')
    out += ['', '## 7. Tests of a fixed byte of the ROM', '', '| Address read | Value in this ROM | Test |', '|---|---|---|']
    for a in sorted(t.insn):
        i = t.insn[a]
        k = re.search(r'(?<!#)\$([0-9a-f]{1,3})\.[wl]', i.op_str)
        if k and int(k.group(1), 16) < 0x200 and i.mnemonic.split('.')[0] in ('cmpi', 'tst', 'btst', 'move', 'cmp') and not i.op_str.endswith(k.group(0)[-6:]) \
                or k and int(k.group(1), 16) < 0x200 and i.mnemonic.split('.')[0] in ('cmpi', 'tst', 'btst'):
            out.append(f'| `${int(k.group(1), 16):06X}` | `${rom[int(k.group(1), 16)]:02X}` | `{a:06X}` `{i.mnemonic} {i.op_str}` |')
    buried = buried_code(rom, t, kinds)
    out += ['', '## 8. Code in untraced bytes', '', 'Routines that call each other and that the trace does not reach.', '',
            '| From | To | Calls | Routines called | Other starts after an rts |', '|---|---|---|---|---|']
    for mine, called, starts in buried:
        ends = [x for c in mine for x in c]
        show = lambda v: ', '.join(f'`{a:06X}`' for a in v[:16]) + (' ...' if len(v) > 16 else '')    # noqa: E731
        out.append(f'| `{min(ends):06X}` | `{max(ends):06X}` | {len(mine)} | {show(called)} | {show(starts)} |')
    left = leftovers(rom, t, kinds)
    out += ['', '## 9. Uncalled routines in untraced bytes that call or use known things', '',
            'The start is a guess: data just before the routine can read as code. Add the right start to tools/hints.txt.', '',
            '| Start | rts | Instructions | Calls |', '|---|---|---|---|']
    for a, e, n, calls in left:
        out.append(f'| `{a:06X}` | `{e:06X}` | {n} | {", ".join(f"`{v:06X}`" for v in calls[:10])}{" ..." if len(calls) > 10 else ""} |')
    text = '\n'.join(out) + '\n'
    if len(sys.argv) > 2:
        open(sys.argv[2], 'w').write(text)
        print(f'{sys.argv[2]}: {len(rows)} RAM candidates, {len(settings)} settings read, {len(buried)} blocks of code and {len(left)} uncalled routines in untraced bytes')
    else:
        print(text)


if __name__ == '__main__':
    main()
