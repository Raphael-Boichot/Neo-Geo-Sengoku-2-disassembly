#!/bin/bash
# Moved build (make relocate) against the original in MAME: same inputs on both, hashes of the frames compared.
# usage: reloc_compare.sh attract [LAST] | area N [LAST] | state | spawn I [I...]
#   attract  power-on to frame LAST (18000), one frame in 20
#   area N   area select to area N (1-4), then the bot slashes to frame LAST (26000), one frame in 20
#   state    save the area 1 state of each build (needed once by spawn: a state holds ROM addresses, so each build has its own)
#   spawn I  entry I (0-109) of EnemySpawnTable forced from that state, one frame in 10 to frame 1400
# Needs make relocate and mame/roms (sengoku2 and neogeo sets). Output in build/reloc/cmp.
R=$(cd "$(dirname "$0")/.." && pwd); W=$R/build/reloc/cmp; mkdir -p "$W"
MODE=$1; shift
one() {   # one NAME BUILD [env...]: a run of the build, in its own folder
  local O=$W/$1_$2 P=$R/mame/roms; [ "$2" = moved ] && P=$R/build/reloc/roms
  local B=$2; shift 2
  rm -rf "$O"; mkdir -p "$O"
  (cd "$O" && env HASHLOG=hash.txt OUT=. "$@" timeout 1500 /usr/games/mame sengoku2 -rompath "$P" -cfg_directory cfg \
    -nvram_directory nv -snapshot_directory . -state_directory "$W/state_$B" -video none -sound none -nothrottle -debug \
    -debugger none -autoboot_script "$R/tools/mame_framehash.lua" -skip_gameinfo > log 2>&1)
}
cmp_() {
  python3 - "$W/$1" <<'PY'
import os, sys
a, b = [[l.split() for l in open(f'{sys.argv[1]}_{x}/hash.txt')] for x in ('orig', 'moved')]
d = [x[0] for x, y in zip(a, b) if x != y]
print(f'{os.path.basename(sys.argv[1])}: {len(a)} and {len(b)} frames compared, {len({x[1] for x in a})} different pictures, '
      f'{len(d)} differ' + (f' (first: frame {d[0]})' if d else ''))
sys.exit(bool(d) or len(a) != len(b) or not a)
PY
}
PLAY=PLAY=$R/tools/mame_force.lua
case $MODE in
attract) for b in orig moved; do one attract $b LAST="${1:-18000}" & done; wait; cmp_ attract ;;
area) for b in orig moved; do one "area$1" $b LAST="${2:-26000}" "$PLAY" SAVE=1 UPS=$(($1 - 1)) SAVEAT=99999999 & done; wait; cmp_ "area$1" ;;
state) for b in orig moved; do one state $b LAST=6600 "$PLAY" SAVE=1 UPS=0 SAVEAT=6500 STNAME=a1 & done; wait; ls "$W"/state_*/sengoku2 ;;
spawn) # the breakpoint is on the table read of the enemy script op 4 ($005506; engine.s moves by 16 bytes)
  rc=0
  for i in "$@"; do
    d=$(printf '0x%X' $((i * 4)))
    one "spawn$i" orig LAST=1400 EVERY=10 "$PLAY" STNAME=a1 FORCE="bpset 5506,temp1==0,{temp1=1;d0=$d;g}" &
    one "spawn$i" moved LAST=1400 EVERY=10 "$PLAY" STNAME=a1 FORCE="bpset 5516,temp1==0,{temp1=1;d0=$d;g}" & wait
    cmp_ "spawn$i" || rc=1
  done; exit $rc ;;
*) sed -n 2,9p "$0"; exit 2 ;;
esac
