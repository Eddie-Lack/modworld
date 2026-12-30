#!/bin/sh
# Builds the round test against the game in game/ and plays the pack with the ROM in GLOVER_ROM: tests/run.sh.
# With MinGW-w64 and Wine it also builds and runs the Windows program, and the two must print the same.
# One test alone: ONLY=NAME tests/run.sh (stroke, match, skins, rings, water, clock, again or putt).
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
rom=$(cd "$(dirname "$GLOVER_ROM")" && pwd)/$(basename "$GLOVER_ROM")
sh "$root/tools/game.sh"
game=$root/game/g64coopdx
out=$root/build/golf
mkdir -p "$out"
make -s -C "$game/weemitt/bruteforce" BITS=64
src="src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c
    src/client/forge.c src/client/canvas.c src/client/levcheck.c src/client/pack.c src/client/packzip.c
    src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c src/client/fla2.c src/client/bankranges.c
    src/client/bankranges_table.c src/client/rombanks_game.c src/client/freecam.c
    third_party/monocypher/monocypher.c src/rollback/engine_game.c src/rollback/rollback.c
    weemitt/src/port/statehash.c"
(cd "$game" && cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -I. -o "$out/round" "$here/round.c" $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread)
windows=0
if command -v x86_64-w64-mingw32-gcc > /dev/null && { command -v wine64 > /dev/null || command -v wine > /dev/null; }; then
    windows=1
    make -s -C "$game/weemitt/bruteforce" windows64
    (cd "$game" && x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -Werror -static -Wl,--disable-dynamicbase \
        -Wl,--disable-reloc-section -I. -o "$out/round.exe" "$here/round.c" $src \
        weemitt/bruteforce/build/windows64/libglover.a -lm)
fi
failed=0
# Each test: its name, its players and its frames.
for row in "stroke 2 9000" "match 2 9000" "skins 3 12000" "rings 1 1400" "water 1 1600" "clock 2 2600" \
    "again 1 2400" "putt 1 1400"; do
    set -- $row
    [ -z "$ONLY" ] || [ "$ONLY" = "$1" ] || continue
    pack=$out/$1
    rm -rf "$pack"
    mkdir -p "$pack"
    cp "$here/../pack.txt" "$here/../level.lev" "$here/../models.bin" "$pack/"
    cat "$here/../script.lua" "$here/card.lua" "$here/$1.lua" "$here/bot.lua" > "$pack/script.lua"
    (cd "$out" && ./round "$rom" "$1" "$2" "$3" "$1") > "$out/$1.out" || failed=1
    cat "$out/$1.out"
    if [ "$windows" = 1 ]; then
        (cd "$out" && WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine64} "$game/tools/wine.sh" ./round.exe "$rom" \
            "$1" "$2" "$3" "$1") | tr -d '\r' > "$out/$1-windows.out" || failed=1
        if cmp -s "$out/$1.out" "$out/$1-windows.out"; then
            echo "ok   $1: the Windows program under Wine prints the same"
        else
            echo "FAIL $1: the Windows program under Wine prints something else"
            cat "$out/$1-windows.out"
            failed=1
        fi
    fi
done
[ "$windows" = 1 ] || echo "skipped: the Windows program (needs MinGW-w64 and Wine)"
exit "$failed"
