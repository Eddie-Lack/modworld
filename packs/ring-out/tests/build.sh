#!/bin/sh
# Builds the runner tests/brawlrun.c against the game's checkout: sh packs/ring-out/tests/build.sh
# Run it from modworld's root, after sh tools/game.sh. It builds the game's engine library the first time. With
# MinGW it also builds the runner for Windows, which tests/test.sh runs under Wine.
set -e
here=$(cd "$(dirname "$0")" && pwd)
cd game/g64coopdx
[ -f weemitt/bruteforce/build/linux64/libglover.a ] || make -s -C weemitt/bruteforce -j3 BITS=64
mkdir -p build/tests
src="$here/brawlrun.c src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c src/client/forge.c src/client/bossfree.c src/client/canvas.c src/client/levcheck.c src/client/pack.c src/client/packzip.c src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c src/client/fla2.c src/client/bankranges.c src/client/bankranges_table.c src/client/rombanks_game.c third_party/monocypher/monocypher.c src/rollback/engine_game.c src/rollback/rollback.c weemitt/src/port/statehash.c"
gcc -m64 -std=gnu99 -O2 -g -no-pie -I. -o build/tests/brawlrun $src weemitt/bruteforce/build/linux64/libglover.a \
  -lm -lrt -lpthread
# The Windows program, when MinGW is there. It needs SDL2 for MinGW: weemitt/tools/build_sdl_mingw.sh x86_64.
if command -v x86_64-w64-mingw32-gcc > /dev/null; then
  [ -f weemitt/bruteforce/build/windows64/libglover.a ] || make -s -C weemitt/bruteforce -j3 windows64
  x86_64-w64-mingw32-gcc -std=gnu99 -O2 -static -Wl,--disable-dynamicbase -Wl,--disable-reloc-section -I. \
    -o build/tests/brawlrun.exe $src weemitt/bruteforce/build/windows64/libglover.a -lm -lws2_32 -lbcrypt
fi
