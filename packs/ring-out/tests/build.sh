#!/bin/sh
# Builds the runner tests/brawlrun.c against the game's checkout: sh packs/ring-out/tests/build.sh
# Run it from modworld's root, after sh tools/game.sh. It builds the game's engine library the first time.
set -e
here=$(cd "$(dirname "$0")" && pwd)
cd game/g64coopdx
[ -f weemitt/bruteforce/build/linux64/libglover.a ] || make -s -C weemitt/bruteforce -j3 BITS=64
mkdir -p build/tests
gcc -m64 -std=gnu99 -O2 -g -no-pie -I. -o build/tests/brawlrun "$here/brawlrun.c" src/client/instances.c \
  src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c src/client/forge.c \
  src/client/bossfree.c src/client/canvas.c src/client/levcheck.c src/client/pack.c src/client/packzip.c \
  src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c src/client/fla2.c src/client/bankranges.c \
  src/client/bankranges_table.c src/client/rombanks_game.c third_party/monocypher/monocypher.c \
  src/rollback/engine_game.c src/rollback/rollback.c weemitt/src/port/statehash.c \
  weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread
