#!/usr/bin/env python3
"""Names that are the same in every game, added to symbols/rom_names.csv. Run once at step 7, before the first batch.

Usage: common_names.py        (GAME_DIR=<folder> for another version of the game)

  entries every cartridge has: USER, PLAYER_START, DEMO_END and COIN_SOUND of the header, the security code, the interrupt handlers
                               (names of King of the Monsters 2; meaning: NeoGeoDev wiki, tag W)
  symbols/shared_names.csv     routines found in several games by the comparison of the eight games

An address or a name that the game already has is left alone, so the script can be run again.
"""
import csv
import json
import os

import config

ENTRIES = [(0x122, 'Game_User', 'USER entry of the header: the system ROM asks for init, demo or title in BIOS_USER_REQUEST'),
           (0x128, 'Game_PlayerStart', 'PLAYER_START entry of the header: a start button was accepted'),
           (0x12E, 'Game_DemoEnd', 'DEMO_END entry of the header: the system ROM is about to end the demo'),
           (0x134, 'Game_CoinSound', 'COIN_SOUND entry of the header: a coin was inserted'),
           (0x064, 'VBlank_Handler', 'level 1 interrupt: vertical blank'),
           (0x068, 'Timer_Handler', 'level 2 interrupt: timer'),
           (0x182, 'Header_SecurityCode', 'security code that every cartridge holds: the system ROM compares its 122 bytes with its own copy ($C146A2 in the '
                                          'SP-S2) and the game never runs it')]


def program():
    raw = open(os.path.join(config.ROOT, 'build', 'prom.mame'), 'rb').read()
    return raw if raw[0x100:0x107] == b'NEO-GEO' else bytes(x for i in range(0, len(raw), 2) for x in (raw[i + 1], raw[i]))


def main():
    rom = program()
    if rom[0x100:0x107] != b'NEO-GEO':
        raise SystemExit('no NEO-GEO text at $100: is build/prom.mame there (make source)?')
    path = os.path.join(config.ROOT, 'symbols', 'rom_names.csv')
    with open(path, newline='') as f:
        rows = list(csv.reader(f))
    head, rows = rows[0], rows[1:]
    addrs, names = {int(r[0], 16) for r in rows}, {r[1] for r in rows}
    new = []
    for at, name, note in ENTRIES:
        jump = at in (0x122, 0x128, 0x12E, 0x134)
        if jump and rom[at:at + 2] != b'\x4e\xf9':
            print(f'${at:06X} is not a jmp: {name} left out')
            continue
        v = int.from_bytes(rom[at + 2 * jump:at + 2 * jump + 4], 'big')
        if 0x186 <= v < len(rom) and v % 2 == 0:
            new.append((v, name, 'W', note))
    game = json.load(open(os.path.join(config.ROOT, 'game.json')))['set']
    with open(os.path.join(config.REPO, 'symbols', 'shared_names.csv'), newline='') as f:
        new += [(int(r['addr'], 16), r['name'], r['tag'], r['note']) for r in csv.DictReader(f) if r['set'] == game]
    added = 0
    for a, name, tag, note in new:
        if a in addrs or name in names:
            print(f'{a:06X} {name}: address or name already there, left alone')
            continue
        addrs.add(a)
        names.add(name)
        rows.append([f'{a:06X}', name, tag, note])
        added += 1
    rows.sort(key=lambda r: int(r[0], 16))
    with open(path, 'w', newline='') as f:
        csv.writer(f, lineterminator='\n').writerows([head] + rows)
    print(f'{added} common names added to {os.path.relpath(path)}')


if __name__ == '__main__':
    main()
