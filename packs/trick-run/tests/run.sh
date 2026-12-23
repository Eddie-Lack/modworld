#!/bin/sh
# Builds the rig against the game's checkout and plays every tape in tests/. It needs GLOVER_ROM and the game's
# test engine: in the game's folder g64coopdx, "make -C weemitt/bruteforce BITS=64".
# With the engine for Windows ("make -C weemitt/bruteforce windows64"), MinGW-w64 and Wine, it also plays every tape
# with the Windows program under Wine. The two programs must print the same.
# Usage: sh packs/trick-run/tests/run.sh [GAME], where GAME is the game's folder g64coopdx (game/g64coopdx when
# left out). More arguments are tapes to play in place of all.
set -e
here=$(cd "$(dirname "$0")" && pwd)
game=${1:-$here/../../../game/g64coopdx}
[ $# -gt 0 ] && shift
[ -n "$GLOVER_ROM" ] || { echo "skipped: set GLOVER_ROM to your ROM's path"; exit 0; }
src="tests/rom/trick_rig.c src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c
    src/client/podpick.c src/client/forge.c src/rollback/engine_game.c src/rollback/rollback.c
    weemitt/src/port/statehash.c"
mkdir -p "$game/build/tests"
cp "$here/rig.c" "$game/tests/rom/trick_rig.c"
(cd "$game" && cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -o build/tests/trick_rig $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread)
windows=0
if [ -f "$game/weemitt/bruteforce/build/windows64/libglover.a" ] && command -v x86_64-w64-mingw32-gcc > /dev/null &&
    { command -v wine64 > /dev/null || command -v wine > /dev/null; }; then
    windows=1
    (cd "$game" && x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -Werror -static -Wl,--disable-dynamicbase \
        -Wl,--disable-reloc-section -o build/tests/trick_rig.exe $src \
        weemitt/bruteforce/build/windows64/libglover.a -lm)
fi
rm -f "$game/tests/rom/trick_rig.c"
failed=0
[ $# -gt 0 ] || set -- "$here"/*.tape
for tape in "$@"; do
    out=$game/build/tests/trick_rig.out
    (cd "$here" && "$game/build/tests/trick_rig" "$GLOVER_ROM" ../script.lua "$tape" > "$out") || failed=1
    cat "$out"
    if [ $windows = 1 ]; then
        (cd "$here" && WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine64} sh "$game/tools/wine.sh" \
            "$game/build/tests/trick_rig.exe" "$GLOVER_ROM" ../script.lua "$tape" | tr -d '\r' > "$out.windows") || true
        if cmp -s "$out" "$out.windows"; then
            echo "ok   the Windows program under Wine prints the same"
        else
            echo "FAIL the Windows program under Wine prints something else"
            failed=1
        fi
    fi
done
[ $windows = 1 ] || echo "The Windows program was not played: it needs the engine for Windows, MinGW-w64 and Wine."
exit $failed
