#!/bin/sh
# Builds the round test against the game in game/ and runs it with the ROM in GLOVER_ROM: tests/run.sh. With MinGW
# and Wine it also builds and runs the Windows program, and the two must print the same.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
rom=$(cd "$(dirname "$GLOVER_ROM")" && pwd)/$(basename "$GLOVER_ROM")
sh "$root/tools/game.sh"
game=$root/game/g64coopdx
out=$root/build/cursed-gloves
mkdir -p "$out"
make -s -C "$game/weemitt/bruteforce" BITS=64
cd "$game"
src="src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c
    src/client/forge.c src/client/bossfree.c src/client/canvas.c src/client/levcheck.c src/client/pack.c
    src/client/packzip.c src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c src/client/fla2.c
    src/client/bankranges.c src/client/bankranges_table.c src/client/rombanks_game.c
    third_party/monocypher/monocypher.c src/rollback/engine_game.c src/rollback/rollback.c
    weemitt/src/port/statehash.c"
cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -I. -o "$out/round" "$here/round.c" $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread
cd "$here/.."
"$out/round" "$rom" script.lua tests/round.lua > "$out/round.out" || { cat "$out/round.out"; exit 1; }
cat "$out/round.out"
if command -v x86_64-w64-mingw32-gcc > /dev/null && { command -v wine64 > /dev/null || command -v wine > /dev/null; }; then
    make -s -C "$game/weemitt/bruteforce" windows64
    (cd "$game" && x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -Werror -static -Wl,--disable-dynamicbase \
        -Wl,--disable-reloc-section -I. -o "$out/round.exe" "$here/round.c" $src \
        weemitt/bruteforce/build/windows64/libglover.a -lm)
    WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine64} "$game/tools/wine.sh" "$out/round.exe" "$rom" script.lua \
        tests/round.lua | tr -d '\r' > "$out/round-windows.out"
    cmp "$out/round.out" "$out/round-windows.out"
    echo "ok   the Windows program under Wine prints the same"
else
    echo "skipped: the Windows program (needs MinGW-w64 and Wine)"
fi
