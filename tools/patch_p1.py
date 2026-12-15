#!/usr/bin/env python3
"""Hex patches for the MVS P ROM (040-p1.p1, MAME byte order: every 16-bit word byte-swapped).
Usage: patch_p1.py IN.p1 OUT.p1 PATCH [PATCH ...]   (PATCH = viewer, vs)
       patch_p1.py --list
Each patch lists (CPU address, original bytes, new bytes) in 68000 order; the tool checks the
original bytes, swaps each word for the file, and prints the file offsets and bytes as a hex editor
shows them. docs/undocumented.md explains each patch.
"""
import sys

PATCHES = {
    # title screen: open the debug keys (C = object viewer, D = program card copy) without DEBUG_SWITCHES bit 4
    'viewer': [(0x032F6C, '6602', '6002')],              # bne.b loc_032F70 -> bra.b
    # the level select shows the VS lines and VS MODE without the button codes
    'vs': [(0x03060C, '302D', '7002'), (0x03060E, '61D2', '4E71'),   # move.w (AES_MENU_LINE),d0 -> moveq #2,d0; nop
           (0x030668, '6606', '6006'),                   # bne.b loc_030670 -> bra.b (cursor reaches VS MODE)
           (0x0306CE, '6606', '4E71')],                  # VS difficulties: GAME_FLAGS bit 3 always set
    # Ending_SetForms: ENDING_FORMS = 3 whatever the forms (blossom staff roll and row of monks)
    'endings': [(0x009D78, '102D', '7003'), (0x009D7A, 'ACFA', '4E71'),  # move.b (P1 form),d0 -> moveq #3,d0; nop
                (0x009D7C, 'D02D', '4E71'), (0x009D7E, 'ADFA', '4E71')],  # add.b (P2 form),d0 -> nop; nop
}

def swap(b):
    return bytes(x for i in range(0, len(b), 2) for x in (b[i + 1], b[i]))

def main():
    if sys.argv[1:2] == ['--list']:
        for k, v in PATCHES.items():
            for a, o, n in v:
                print(f'{k:12s} CPU ${a:06X}: {o or "????"} -> {n}   file offset {a:06X}: {swap(bytes.fromhex(n)).hex().upper()}')
        return
    src, dst, names = sys.argv[1], sys.argv[2], sys.argv[3:]
    rom = bytearray(swap(open(src, 'rb').read()))
    for name in names:
        for a, o, n in PATCHES[name]:
            if o and rom[a:a + len(o) // 2].hex().upper() != o:
                raise SystemExit(f'{name}: ${a:06X} holds {rom[a:a + 2].hex().upper()}, expected {o}')
            rom[a:a + len(n) // 2] = bytes.fromhex(n)
            print(f'{name}: CPU ${a:06X} = {n}; in the .p1 file at offset 0x{a:06X}: {swap(bytes.fromhex(n)).hex().upper()}')
    open(dst, 'wb').write(swap(bytes(rom)))

if __name__ == '__main__':
    main()
