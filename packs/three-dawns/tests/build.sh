#!/bin/sh
# Builds the pack's test against the game's engine: sh tests/build.sh GAME OUT
#   GAME: the folder g64coopdx of a Glovebox-360 checkout at the commit that modworld's GAME names
#   OUT:  the test program to write
# The engine comes first: make -C GAME/weemitt/bruteforce BITS=64
set -e
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
cc -m64 -std=gnu99 -O1 -g -Wall -Wextra -no-pie -I. -o "$2" "$here/three_dawns_test.c" src/client/instances.c \
    src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c src/client/forge.c \
    src/rollback/engine_game.c src/rollback/rollback.c weemitt/src/port/statehash.c \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread -lstdc++
