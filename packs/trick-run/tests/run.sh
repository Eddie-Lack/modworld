#!/bin/sh
# Builds the rig against the game's checkout and plays every tape in tests/. It needs GLOVER_ROM and the game's
# test engine: in the game's folder g64coopdx, "make -C weemitt/bruteforce BITS=64".
# Usage: sh packs/trick-run/tests/run.sh [GAME], where GAME is the game's folder g64coopdx (game/g64coopdx when
# left out). More arguments are tapes to play in place of all.
set -e
here=$(cd "$(dirname "$0")" && pwd)
game=${1:-$here/../../../game/g64coopdx}
[ $# -gt 0 ] && shift
[ -n "$GLOVER_ROM" ] || { echo "skipped: set GLOVER_ROM to your ROM's path"; exit 0; }
mkdir -p "$game/build/tests"
cp "$here/rig.c" "$game/tests/rom/trick_rig.c"
(cd "$game" && cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -o build/tests/trick_rig tests/rom/trick_rig.c \
    src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c \
    src/client/forge.c src/rollback/engine_game.c src/rollback/rollback.c weemitt/src/port/statehash.c \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread)
rm -f "$game/tests/rom/trick_rig.c"
failed=0
[ $# -gt 0 ] || set -- "$here"/*.tape
for tape in "$@"; do
    "$game/build/tests/trick_rig" "$GLOVER_ROM" "$here/../script.lua" "$tape" || failed=1
done
exit $failed
