#!/bin/bash
# Moved build (make relocate) against the original in MAME: same inputs on both, hashes of the frames compared.
# usage: reloc_compare.sh attract [LAST] | area N [LAST] | state | spawn I [I...]
#   attract  power-on to frame LAST (18000), one frame in 20
#   area N   area select to area N (1-4), then the bot slashes to frame LAST (26000), one frame in 20
#            (N = 5: the ending, N = 6: the staff roll)
#   state    save the area 1 state of each build (needed once by spawn: a state holds ROM addresses, so each build has its own)
#   aes MENU the AES driver with the Universe BIOS 4.0: secret codes, line MENU of the level select (4 = VS MODE), 5,000 frames
#   card     the same with the memory card image CARD=<file> in the slot (a saved game: the load question)
#   astate N save an area N state of each build, two players (needed by force)
#   force NAME N LAST FORCE   debugger commands (mame_force.lua) from the area N state; write ROM addresses as @hex:
#            they are shifted for the moved build. CARD=<file> puts a memory card in the slot
#   spawn I  entry I (0-109) of Enemy_SpawnTable forced from that state, one frame in 10 to frame 1400
# Needs make moved-roms and mame/roms (sengoku2 and neogeo sets). Output in build/reloc/cmp.
R=$(cd "$(dirname "$0")/.." && pwd); W=$R/build/reloc/cmp; mkdir -p "$W"
MODE=$1; shift
one() {   # one NAME BUILD [env...]: a run of the build, in its own folder
  local O=$W/$1_$2 P=$R/mame/roms; [ "$2" = moved ] && P=$R/build/reloc/roms
  local B=$2; shift 2
  rm -rf "$O"; mkdir -p "$O"
  local G=(${DRV:-sengoku2})
  [ -n "$CARD" ] && { cp "$CARD" "$O/card.bin"; G+=(-memc "$O/card.bin"); }
  (cd "$O" && env HASHLOG=hash.txt OUT=. "$@" timeout 1500 /usr/games/mame "${G[@]}" -rompath "$P" -cfg_directory cfg \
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
at() {   # at BUILD TEXT: @hex -> the address in that build, found from the nearest label before it
  python3 - "$1" "$2" "$R" <<'PY'
import bisect, re, subprocess, sys
def labels(f):
    o = subprocess.run(['m68k-linux-gnu-nm', f], capture_output=True, text=True, check=True).stdout
    return {x[2]: int(x[0], 16) for x in map(str.split, o.splitlines()) if len(x) == 3 and x[1] in 'tT'}
a, b = labels(sys.argv[3] + '/build/p1.o'), labels(sys.argv[3] + '/build/reloc/p1.o')
s = sorted((v, k) for k, v in a.items() if k in b)
def new(m):
    x = int(m[1], 16)
    v, k = s[bisect.bisect_right(s, (x, '~')) - 1]
    return '0%X' % (x if sys.argv[1] == 'orig' else b[k] + x - v)
print(re.sub('(?<![bwd])@([0-9A-Fa-f]+)', new, sys.argv[2]))
PY
}
case $MODE in
attract) for b in orig moved; do one attract $b LAST="${1:-18000}" & done; wait; cmp_ attract ;;
area) for b in orig moved; do one "area$1" $b LAST="${2:-26000}" "$PLAY" SAVE=1 UPS=$(($1 - 1)) SAVEAT=99999999 & done; wait; cmp_ "area$1" ;;
state) for b in orig moved; do one state $b LAST=6600 "$PLAY" SAVE=1 UPS=0 SAVEAT=6500 STNAME=a1 & done; wait; ls "$W"/state_*/sengoku2 ;;
aes|card)
  m=${1:-1}; n=$MODE$m
  for b in orig moved; do
    DRV="aes -cart sengoku2 -bios unibios40" one "$n" $b LAST=7000 "PLAY=$R/tools/mame_aes_uni.lua" MENU="$m" STEPS="${STEPS:-4}" \
      AFTER=99999 LEVELSEL="$(at $b @30604)" &
  done; wait; cmp_ "$n" ;;
astate) for b in orig moved; do one "astate$1" $b LAST=6600 "$PLAY" SAVE=1 P2=1 UPS=$(($1 - 1)) SAVEAT=6500 STNAME="n$1" & done; wait
  ls "$W"/state_*/sengoku2 ;;
force)
  for b in orig moved; do one "force_$1" $b LAST="$3" EVERY="${EVERY:-10}" "$PLAY" STNAME="n$2" BOT="${BOT:-mix}" FORCE="$(at $b "$4")" & done; wait
  cmp_ "force_$1" ;;
spawn) # the breakpoint is on the table read of the enemy script op 4 ($005506; engine.s moves by 16 bytes)
  rc=0
  for i in "$@"; do
    d=$(printf '0x%X' $((i * 4)))
    one "spawn$i" orig LAST=1400 EVERY=10 "$PLAY" STNAME=a1 FORCE="bpset 5506,temp1==0,{temp1=1;d0=$d;g}" &
    one "spawn$i" moved LAST=1400 EVERY=10 "$PLAY" STNAME=a1 FORCE="bpset $(at moved @5506),temp1==0,{temp1=1;d0=$d;g}" & wait
    cmp_ "spawn$i" || rc=1
  done; exit $rc ;;
*) sed -n 2,17p "$0"; exit 2 ;;
esac
