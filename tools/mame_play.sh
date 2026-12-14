#!/bin/bash
# Fast MAME run (no debugger trace): bot, inputs and the sprite tile log.
# usage: tools/mame_play.sh NAME [VAR=value ...]   e.g. BOT=varied SEED=3 LAST=40000
# Writes build/play/NAME/: tiles.txt (sprite tiles sent to VRAM), NAME_FRAME.png snapshots, states, bot.log.
set -e
R=$(cd "$(dirname "$0")/.." && pwd)
name=$1; shift
D="$R/build/play/$name"; mkdir -p "$D"
( cd "$D" && env TILELOG="$D/tiles.txt" BOTLOG="$D/bot.log" TAG="$name" "$@" ${MAME:-mame} sengoku2 -bios ${BIOS:-euro} \
  -rompath "${MAME_ROMS:-$R/mame/roms}" -cfg_directory "$D/cfg" -nvram_directory "$D/nvram" -video none -sound none \
  -nothrottle -snapshot_directory "$D" -state_directory "$D" -autoboot_script "$R/tools/${PLAYLUA:-mame_play.lua}" \
  -skip_gameinfo >"$D/mame.log" 2>&1 )
grep tilelog "$D/mame.log"
