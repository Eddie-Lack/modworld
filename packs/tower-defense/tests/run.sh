#!/bin/sh
# Builds the runner tdrun against the game's checkout and plays the tests of the rules and of the buttons.
# It needs GLOVER_ROM and the game's test engine: in the game's folder g64coopdx,
# "make -C weemitt/bruteforce BITS=64".
# With the engine for Windows ("make -C weemitt/bruteforce windows64"), MinGW-w64 and Wine, it also plays each
# test with the Windows program under Wine. The two programs must print the same.
# Usage: sh packs/tower-defense/tests/run.sh [GAME], where GAME is the game's folder g64coopdx
# (game/g64coopdx when left out).
set -e
here=$(cd "$(dirname "$0")" && pwd)
game=${1:-$here/../../../game/g64coopdx}
[ -n "$GLOVER_ROM" ] || { echo "skipped: set GLOVER_ROM to your ROM's path"; exit 0; }
src="tests/rom/tdrun.c src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c
    src/client/podpick.c src/client/forge.c src/client/bossfree.c src/client/canvas.c src/client/levcheck.c
    src/client/pack.c src/client/packzip.c src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c
    src/client/fla2.c src/client/bankranges.c src/client/bankranges_table.c src/client/rombanks_game.c
    third_party/monocypher/monocypher.c src/rollback/engine_game.c src/rollback/rollback.c
    weemitt/src/port/statehash.c"
mkdir -p "$game/build/tests"
cp "$here/tdrun.c" "$game/tests/rom/tdrun.c"
# shellcheck disable=SC2086
(cd "$game" && cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -no-pie -o build/tests/tdrun $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread)
windows=0
if [ -f "$game/weemitt/bruteforce/build/windows64/libglover.a" ] && command -v x86_64-w64-mingw32-gcc > /dev/null &&
    { command -v wine64 > /dev/null || command -v wine > /dev/null; }; then
    windows=1
    # shellcheck disable=SC2086
    (cd "$game" && x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -static -Wl,--disable-dynamicbase \
        -Wl,--disable-reloc-section -o build/tests/tdrun.exe $src \
        weemitt/bruteforce/build/windows64/libglover.a -lm)
fi
rm -f "$game/tests/rom/tdrun.c"
failed=0
play() {
    name=$1
    shift
    out=$game/build/tests/tdrun.out
    (cd "$here" && "$game/build/tests/tdrun" "$GLOVER_ROM" ../script.lua "$@" > "$out") || failed=1
    tail -n 2 "$out"
    if [ $windows = 1 ]; then
        (cd "$here" && WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine64} sh "$game/tools/wine.sh" \
            "$game/build/tests/tdrun.exe" "$GLOVER_ROM" ../script.lua "$@" | tr -d '\r' > "$out.windows") || true
        if cmp -s "$out" "$out.windows"; then
            echo "ok   $name: the Windows program under Wine prints the same"
        else
            echo "FAIL $name: the Windows program under Wine prints something else"
            failed=1
        fi
    fi
}
play rules 38 5700 rules.lua
play buttons 38 320 buttons.lua buttons.txt
play join 38 900 join.lua
play walk 38 1290 walk.lua walk.txt
[ $windows = 1 ] || echo "The Windows program was not played: it needs the engine for Windows, MinGW-w64 and Wine."
exit $failed
