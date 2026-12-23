#!/bin/sh
# Builds tests/match.c against the game's checkout, for Linux and for Windows.
# Usage, from modworld's root, after sh tools/game.sh: sh packs/flick-fight/tests/build.sh
# GAME_DIR names another checkout of g64coopdx. The game's `make savestates` must have run there.
set -e
here=$(cd "$(dirname "$0")" && pwd)
cd "${GAME_DIR:-game/g64coopdx}"
[ -f weemitt/bruteforce/build/linux64/libglover.a ] || make savestates
look=
grep -q look_yaw src/rollback/rollback.h && look=-DMATCH_LOOK
src="src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c
  src/client/forge.c src/client/bossfree.c src/client/canvas.c src/client/levcheck.c src/client/pack.c
  src/client/packzip.c src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c src/client/fla2.c
  src/client/bankranges.c src/client/bankranges_table.c src/client/rombanks_game.c
  third_party/monocypher/monocypher.c src/rollback/engine_game.c src/rollback/rollback.c
  weemitt/src/port/statehash.c"
mkdir -p "$here/build"
gcc -m64 -std=gnu99 -O2 -g -Wall -no-pie $look -I. -o "$here/build/match" "$here/match.c" $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread
if command -v x86_64-w64-mingw32-gcc > /dev/null && [ -f weemitt/bruteforce/build/windows64/libglover.a ]; then
    x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -static -Wl,--disable-dynamicbase -Wl,--disable-reloc-section \
        $look -I. -o "$here/build/match.exe" "$here/match.c" $src weemitt/bruteforce/build/windows64/libglover.a -lm
fi
