#!/usr/bin/env python3
"""First step of the sound program (step 9): puts the driver's addresses in game.json and its names in m1/names.csv.

Usage: sound_setup.py        then: make m1-source m1-check music

The files sound/<mame set>.json and .csv come with the kit. They were made by comparing each sound program with the one of King of the Monsters 2:
"Ver 2.0a by MAKOTO" (Robo Army, Last Resort, Mutation Nation) and "Ver 2.0 by Mr.Pac" (Pulstar, Cyber Lip) are earlier versions of its driver,
95 to 97 % the same instructions, with the same 48 music commands. A name tagged C there was carried over because the instructions are the same.
Magician Lord has another driver (Alpha Denshi, Ver. 1.2), whose music is text: see tools/music_text.py.
Names already in m1/names.csv are kept, except the two that the kit first gave wrongly (OLD).
"""
import csv
import json
import os

import config

OLD = {'Cmd02_StopMusic', 'Cmd02_LogoMusic', 'Cmd15_StopEffect'}     # now Cmd02_LogoTune and Cmd15_RandomOn


def main():
    game = config.C['set']
    base = os.path.join(config.REPO, 'sound', game)
    if not os.path.exists(base + '.json'):
        raise SystemExit(f'no sound/{game}.json in the kit: the driver of this game is not described yet')
    path = os.path.join(config.ROOT, 'game.json')
    conf = json.load(open(path))
    conf['sound'] = json.load(open(base + '.json'))
    json.dump(conf, open(path, 'w'), indent=1)
    names = os.path.join(config.ROOT, 'm1', 'names.csv')
    os.makedirs(os.path.dirname(names), exist_ok=True)
    mine = list(csv.DictReader(open(names, newline=''))) if os.path.exists(names) else []
    mine = [r for r in mine if r['name'] not in OLD]
    addresses, used = {r['addr'].upper() for r in mine}, {r['name'] for r in mine}
    kit = [r for r in csv.DictReader(open(base + '.csv', newline='')) if r['addr'] not in addresses and r['name'] not in used]
    with open(names, 'w', newline='') as f:
        w = csv.DictWriter(f, ['addr', 'name', 'tag', 'note'], lineterminator='\n')
        w.writeheader()
        w.writerows(sorted(mine + kit, key=lambda r: int(r['addr'], 16)))
    print(f'game.json: sound settings of {game}; m1/names.csv: {len(kit)} names added, {len(mine)} kept')


if __name__ == '__main__':
    main()
