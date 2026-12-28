"""Sengoku 2 only, called by tools/music.py: the tunes of the other sound program left at the end of the M1 ROM (docs/music.md)."""
from music import CHANNELS, Tune, seconds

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


def sections(rom):
    """lines for docs/music_table.md"""
    out = ['', '## Tunes of the other sound program', '',
           'Left at the end of the ROM, see [music.md](music.md#another-sound-program-in-the-rom). "Notes" counts the tracks that can be read.', '',
           '| Code | Address in that program | Length | Notes | State |', '|---|---|---:|---:|---|']
    for code, address, length, notes, broken in leftover(rom):
        if address is None:
            out.append(f'| `${code:02X}` | | | | not in the ROM any more |')
        else:
            state = 'complete' if not broken else 'cut: ' + ', '.join(broken)
            out.append(f'| `${code:02X}` | `${address:04X}` | {length:.1f} s | {notes} | {state} |')
    return out
