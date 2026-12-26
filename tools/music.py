#!/usr/bin/env python3
"""Music data of the M1 ROM: walks every tune and writes a table without the notes (docs/music_table.md).

Usage: music.py roms/mvs/040-m1.m1 docs/music_table.md     (make music)
       music.py roms/mvs/040-m1.m1 --dump CODE             prints one tune, event by event (hexadecimal code, e.g. 28)
       music.py roms/mvs/040-m1.m1 --compare CODE=LOG ...  compares with the key ons logged by tools/mame_music_log.lua
The format is explained in docs/music.md. The walk is also a check: it stops on a byte that the format does not allow, and says which bytes
of the music area no tune reads.
"""
import csv
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC_TABLE, MUSIC_BANKS, DATA, EFFECT_BANK = 0x3160, 0x2D10, 0x5B6F, 0x3BFA
CHANNELS = ['FM 1', 'FM 2', 'FM 3', 'FM 4'] + [f'ADPCM-A {n}' for n in range(1, 7)] + ['ADPCM-B']
# opcode: (name, bytes that follow). Names are those of docs/music.md; opcodes that are absent do nothing.
OPCODES = {
    0x31: ('repeat', 1), 0x32: ('repeat', 1), 0x33: ('tempo', 1), 0x34: ('end of repeat', 0), 0x35: ('call', 2), 0x36: ('return', 0),
    0x37: ('timer A', 2), 0x38: ('end of repeat', 0), 0x39: ('jump', 2), 0x3A: ('transpose', 1), 0x3B: ('ADPCM-A effect', 1),
    0x3D: ('gate', 1), 0x3F: ('fade', 1), 0x40: ('end of tune', 0), 0x41: ('halt', 0), 0x42: ('restart track', 0),
    0x43: ('ADPCM-B effect', 1), 0x44: ('side', 1), 0x45: ('clear $FC41', 0), 0x46: ('ADPCM-B sample', 1), 0x47: ('other tune', 1),
    0x4B: ('ADPCM-B vibrato', 8), 0x4C: ('ADPCM-B vibrato on', 1), 0x4D: ('clear effect channels', 0), 0x4E: ('LFO', 1),
    0x4F: ('vibrato off', 1), 0x50: ('chip register', 2), 0x51: ('SSG mixer', 1), 0x52: ('ADPCM-B vibrato on, effects', 1),
    0x53: ('SSG envelope', 3), 0x54: ('SSG effect', 1), 0x55: ('end of SSG effect', 0), 0x56: ('volume', 1),
    0x57: ('ADPCM-B volume slide', 5), 0x58: ('ADPCM-B mode', 1), 0x59: ('stop ADPCM-B', 0), 0x5A: ('end of small sequence', 0),
    0x5B: ('ADPCM-B slide on', 1), 0x5C: ('ADPCM-B slide on, effects', 1), 0x5D: ('ADPCM-B vibrato on, effects', 1),
    0x5E: ('fade speed', 1), 0x5F: ('SSG slide', 1)}


class Tune:
    def __init__(self, rom, code):
        self.code, i = code, code - 0x20
        a = rom[MUSIC_TABLE + 2 * i] | rom[MUSIC_TABLE + 2 * i + 1] << 8
        self.shift = 0x8000 if rom[MUSIC_BANKS + i] else 0       # second position of the ROM windows
        self.rom, self.address = rom, a
        self.read = set()
        head = self.bytes(a, 49)
        self.tracks = [head[1 + 2 * k] | head[2 + 2 * k] << 8 for k in range(11)]
        self.tempo, self.fm_level, self.a_level, self.b_level = head[23:27]
        self.on = [head[27 + 2 * k] & 1 for k in range(11)]

    def offset(self, a):
        return a + (self.shift if a >= 0x8000 else 0)

    def bytes(self, a, n):
        o = self.offset(a)
        self.read.update(range(o, o + n))
        return self.rom[o:o + n]

    def walk(self, k, limit=400000):
        """(time in ticks, address, text, values) of each event of track k, until it stops, or comes back to a place in the same state"""
        pc, start, t = self.tracks[k], self.tracks[k], 0
        loops, calls, seen = [], [], {}
        while True:
            state = (pc, tuple(map(tuple, loops)), tuple(calls))
            if state in seen:
                yield t, pc, 'loops', (seen[state],)
                return
            seen[state] = t
            if t > limit:
                raise ValueError(f'${self.code:02X} {CHANNELS[k]}: no end')
            at, op = pc, self.bytes(pc, 1)[0]
            pc += 1
            if op < 0x31:                                       # a length, then a note or a rest
                if op == 0:
                    op = self.bytes(pc, 1)[0]
                    pc += 1
                vol, note = self.bytes(pc, 2)
                pc += 2
                kind = 'rest' if vol & 0x40 else 'note' if vol & 0x80 else 'tied note'
                yield t, at, kind, (op, vol & 0x3F, note)
                t += op
            elif op >= 0x80:                                    # instrument, then up to three bytes with bit 7
                extra = []
                while len(extra) < 3 and self.bytes(pc, 1)[0] & 0x80:
                    extra.append(self.bytes(pc, 1)[0])
                    pc += 1
                yield t, at, 'instrument', (op & 0x7F, *extra)
            elif op >= 0x60:
                raise ValueError(f'${self.code:02X} {CHANNELS[k]}: byte ${op:02X} at ${at:04X}')
            else:
                name, n = OPCODES.get(op, ('nothing', 0))
                v = tuple(self.bytes(pc, n))
                pc += n
                yield t, at, name, v
                if name == 'repeat':
                    loops.append([v[0], pc])
                elif name == 'end of repeat':
                    if not loops:
                        raise ValueError(f'${self.code:02X} {CHANNELS[k]}: end of repeat without a start at ${at:04X}')
                    loops[-1][0] -= 1
                    if loops[-1][0] & 0xFF:
                        pc = loops[-1][1]
                    else:
                        loops.pop()
                elif name == 'call':
                    calls.append(pc)
                    pc = v[0] | v[1] << 8
                elif name == 'return' and calls:
                    pc = calls.pop()
                elif name == 'jump':
                    pc = v[0] | v[1] << 8
                elif name == 'restart track':
                    pc = start
                elif name in ('end of tune', 'halt', 'other tune', 'end of small sequence', 'end of SSG effect'):
                    return


def seconds(tune, ticks):
    return ticks * (256 - tune.tempo) * 16 * 144 / 8e6            # timer B of the YM2610 at 8 MHz


def tunes(rom):
    for code in range(0x20, 0x60):
        i = code - 0x20
        if rom[MUSIC_TABLE + 2 * i] | rom[MUSIC_TABLE + 2 * i + 1]:
            yield Tune(rom, code)


def record(rom, number, field=1):
    """first sample unit (256 bytes) of record `number` of EffectBank18; field 6: start of the part that repeats by itself"""
    o = EFFECT_BANK + 11 * number + field
    return rom[o] | rom[o + 1] << 8


def compare(rom, tune, path):
    """key ons logged by tools/mame_music_log.lua against the walk: (channel, logged, at the right time, samples checked, samples equal).
    A long sample repeats part of itself without the music (record in EffectBank18): these key ons are left out."""
    log = list(csv.DictReader(open(path)))
    # the tempo can change on the way: only the events before the first change of tempo are compared
    change = min([e[0] for c in range(11) if tune.on[c] for e in tune.walk(c) if e[2] == 'tempo' and e[0] > 0] or [10 ** 9])
    logged, times, notes = {}, {}, {}
    for k in range(11):
        unit = 'B' if k == 10 else str(k + 1) if k < 4 else f'A{k - 3}'
        logged[k] = [(float(r['seconds']), int(r['value'], 16)) for r in log if r['unit'] == unit]
        notes[k] = [e for e in tune.walk(k) if e[0] < change and (e[2] == 'note' or (e[2] == 'tied note' and k < 4))] if tune.on[k] else []
        times[k] = [seconds(tune, e[0]) for e in notes[k]]
    # one start time for the whole tune: the one that explains the most key ons
    starts = {round(logged[k][i][0] - times[k][0], 2) for k in range(11) if times[k] for i in range(min(2, len(logged[k])))}

    def score(zero):
        return sum(1 for k in range(11) for t, _ in logged[k][:60] if any(abs(zero + x - t) <= 0.03 for x in times[k][:80]))
    if not starts:
        return
    zero = max(sorted(starts), key=score)
    for k in range(11):
        end = zero + (times[k][-1] if times[k] else 0) + 0.02
        inside = [x for x in logged[k] if zero - 0.03 <= x[0] <= end and times[k]]
        good = same = checked = repeats = 0
        for when, value in inside:
            near = min(range(len(times[k])), key=lambda n: abs(zero + times[k][n] - when))
            before = [n for n in range(len(times[k])) if zero + times[k][n] <= when + 0.03]
            if 4 <= k < 10 and before and value != record(rom, notes[k][before[-1]][3][2]) and value == record(rom, notes[k][before[-1]][3][2], 6):
                repeats += 1
                continue
            if abs(zero + times[k][near] - when) <= 0.03:
                good += 1
                if 4 <= k < 10:
                    checked += 1
                    same += value == record(rom, notes[k][near][3][2])
        yield k, len(inside) - repeats, good, checked, same


def unread(rom):
    """runs of bytes between the first tune and the end of the ROM that no tune reads"""
    used = set()
    for tune in tunes(rom):
        for k in range(11):                                       # a track that is off still has a short dummy
            for _ in tune.walk(k):
                pass
        used |= tune.read
    runs, start = [], None
    for o in range(DATA, len(rom) + 1):
        free = o < len(rom) and o not in used
        if free and start is None:
            start = o
        if not free and start is not None:
            runs.append((start, rom[start:o]))
            start = None
    return used, runs


LEFTOVER = 0x17F30                                                # file offset of address 0 of the other sound program
LEFT_BANKS, LEFT_TABLE, LEFT_END = 0x2B40, 0x3950, 0x80D0        # its MusicBanks and MusicTable; first address cut off


class LeftoverTune(Tune):
    """tune of the other sound program left at the end of the ROM, bytes swapped two by two (docs/music.md)"""

    def __init__(self, rom, code):
        swapped = bytearray(len(rom))
        swapped[0::2], swapped[1::2] = rom[1::2], rom[0::2]
        self.code, self.shift, self.rom, self.read = code, 0, bytes(swapped), set()
        o = LEFTOVER + LEFT_TABLE + 2 * (code - 0x20)
        self.address = self.rom[o] | self.rom[o + 1] << 8
        if not self.address:
            raise KeyError(code)
        head = self.bytes(self.address, 49)
        self.tracks = [head[1 + 2 * k] | head[2 + 2 * k] << 8 for k in range(11)]
        self.tempo = head[23]
        self.on = [head[27 + 2 * k] & 1 for k in range(11)]

    def bytes(self, a, n):
        if not 0xD0 <= a <= LEFT_END - n:
            raise ValueError(f'${a:04X} is not in the ROM any more')
        return self.rom[LEFTOVER + a:LEFTOVER + a + n]


def leftover(rom):
    """(code, address, seconds, notes, tracks that cannot be read to their end) of each tune of the other program"""
    for code in range(0x20, 0x60):
        try:
            tune = LeftoverTune(rom, code)
        except KeyError:
            continue
        except ValueError:
            yield code, None, 0, 0, None
            continue
        length, notes, broken = 0, 0, []
        for k in range(11):
            if tune.on[k]:
                try:
                    events = list(tune.walk(k))
                    length = max(length, seconds(tune, events[-1][0]))
                    notes += sum(e[2] == 'note' for e in events)
                except ValueError:
                    broken.append(CHANNELS[k])
        yield code, tune.address, length, notes, broken


def page(rom):
    asked = {r['code']: r['asked_by'] for r in csv.DictReader(open(os.path.join(ROOT, 'docs', 'music_requests.csv')))}
    out = ['# Tunes of the sound ROM', '',
           'Written by `tools/music.py` (`make music`) from the M1 ROM; the format is explained in [music.md](music.md). No note is copied here.', '',
           '"Asked by" says who requests the tune, from the 68000 program ([music_requests.csv](music_requests.csv)).',
           'The length is that of one pass, and "loops to" is the time where the tune starts again. Notes count one pass, tied notes left out.', '',
           '| Code | Address | Asked by | Length | Ends with | Channels | FM notes | Drum hits | ADPCM-B notes | Instruments | Samples |',
           '|---|---|---|---:|---|---|---:|---:|---:|---:|---:|']
    for tune in tunes(rom):
        instruments, samples, notes, last, channels = set(), set(), [0, 0, 0], [], []
        for k in range(11):
            if not tune.on[k]:
                continue
            events = list(tune.walk(k))
            mine = [e for e in events if e[2] == 'note']
            if not mine:
                continue
            channels.append(k)
            notes[0 if k < 4 else 2 if k == 10 else 1] += len(mine)
            if k < 4:
                instruments |= {e[3][0] for e in events if e[2] == 'instrument'}
            elif k < 10:
                samples |= {e[3][2] for e in mine}
            last.append(events[-1])
        if last:
            t, _, how, v = max(last, key=lambda e: e[0])
            if how == 'loops':
                how = f'loops to {seconds(tune, v[0]):.1f} s'
            elif how == 'other tune':
                how = f'starts tune `${v[0]:02X}`'
            length = f'{seconds(tune, t):.1f} s'
        else:
            how, length = 'silence', '0 s'
        text = ', '.join(x for x in (f"FM {sum(k < 4 for k in channels)}" if any(k < 4 for k in channels) else '',
                                     f"A {sum(4 <= k < 10 for k in channels)}" if any(4 <= k < 10 for k in channels) else '',
                                     'B' if 10 in channels else '') if x)
        out.append(f"| `${tune.code:02X}` | `${tune.offset(tune.address):05X}` | {asked.get(f'{tune.code:02X}', '?')} | {length} | {how} "
                   f"| {text or 'none'} | {notes[0]} | {notes[1]} | {notes[2]} | {len(instruments)} | {len(samples)} |")
    used, runs = unread(rom)
    tails = [r for r in runs if len(r[1]) == 4 and r[1][1:] == bytes((0x40, 0, 0x40))]
    rest = [r for r in runs if r not in tails]
    out += ['', '## Bytes that no tune reads', '',
            f'The tunes read {len(used):,} different bytes from `${DATA:04X}`. The rest of the ROM is:', '',
            f'- {len(tails)} endings of 4 bytes (a rest and "end of tune") behind a jump, that the player never reaches']
    for o, b in rest:
        pieces = [(m.start() + o, m.end() + o - 1, m.group()) for m in re.finditer(rb'\x00{64,}|\xff{64,}|(?:(?!\x00{64}|\xff{64}).)+', b, re.S)]
        for first, last, piece in pieces:
            what = f'empty (${piece[0]:02X})' if len(set(piece)) == 1 and len(piece) > 1 else f'the text `{piece.decode()}`' if piece.isalnum() and piece.isascii() else piece[:16].hex(' ')
            out.append(f'- `${first:05X}-${last:05X}`: {what}')
    out += ['', '## Tunes of the other sound program', '',
            'Left at the end of the ROM, see [music.md](music.md#another-sound-program-in-the-rom). "Notes" counts the tracks that can be read.', '',
            '| Code | Address in that program | Length | Notes | State |', '|---|---|---:|---:|---|']
    for code, address, length, notes, broken in leftover(rom):
        if address is None:
            out.append(f'| `${code:02X}` | | | | not in the ROM any more |')
        else:
            state = 'complete' if not broken else 'cut: ' + ', '.join(broken)
            out.append(f'| `${code:02X}` | `${address:04X}` | {length:.1f} s | {notes} | {state} |')
    return '\n'.join(out) + '\n'


if __name__ == '__main__':
    rom = open(sys.argv[1], 'rb').read()
    if sys.argv[2] == '--dump':
        tune = Tune(rom, int(sys.argv[3], 16))
        for k in range(11):
            print(f'-- {CHANNELS[k]}{"" if tune.on[k] else " (off)"}')
            for t, a, name, v in tune.walk(k):
                print(f'{t:6d} ${a:04X} {name}', *(f'{x}' if name in ('note', 'rest', 'tied note', 'loops') else f'${x:02X}' for x in v))
    elif sys.argv[2] == '--compare':
        total = [0, 0, 0, 0]
        for arg in sys.argv[3:]:                                  # CODE=log.csv
            code, path = arg.split('=')
            rows = list(compare(rom, Tune(rom, int(code, 16)), path))
            for k in range(4):
                total[k] += sum(r[k + 1] for r in rows)
            print(f'${code}', *(f'{CHANNELS[k]}: {good}/{n}' + (f' (samples {same}/{checked})' if checked else '') for k, n, good, checked, same in rows if n))
        print(f'{total[1]} of {total[0]} key ons at the right time, {total[3]} of {total[2]} samples right')
    else:
        with open(sys.argv[2], 'w') as f:
            f.write(page(rom))
