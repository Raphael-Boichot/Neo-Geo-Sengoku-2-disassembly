#!/usr/bin/env python3
"""For the two games that were disassembled before the kit (King of the Monsters 2, Sengoku 2): adds their settings to the game.json that
tools/intake.py wrote, and puts their record formats in tools/layout_game.py.

Usage: adopt.py        after intake.py and before sound_setup.py; see ALIGNMENT.md
"""
import json
import os
import shutil

import config

here = os.path.join(config.REPO, 'aligned', config.C['set'])
if not os.path.isdir(here):
    raise SystemExit(f'no aligned/{config.C["set"]}/ in the kit: this game started with the kit and needs nothing')
path = os.path.join(config.ROOT, 'game.json')
conf = json.load(open(path))
conf.update(json.load(open(os.path.join(here, 'game_settings.json'))))
json.dump(conf, open(path, 'w'), indent=1)
target = os.path.join(config.REPO, 'tools', 'layout_game.py')
if os.path.exists(target):
    print('tools/layout_game.py is there already: kept')
else:
    shutil.copy(os.path.join(here, 'layout_game.py'), target)
print(f'game.json: settings of {config.C["title"]} added')
