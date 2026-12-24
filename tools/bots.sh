#!/bin/sh
# Plays packs with the computer as every player and checks that nothing breaks: tools/bots.sh [NAME...]. Without a
# name it plays every pack in packs/. It needs GLOVER_ROM. A pack's tests/bots.lua is added to the end of its script:
# its first line may give the players and the frames ("-- bots PLAYERS FRAMES"), and its lines check what the bots
# did. With MinGW-w64 and Wine the Windows program plays too, and the two must print the same.
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
rom=$(cd "$(dirname "$GLOVER_ROM")" && pwd)/$(basename "$GLOVER_ROM")
sh "$root/tools/game.sh"
game=$root/game/g64coopdx
out=$root/build/bots
mkdir -p "$out"
make -s -C "$game/weemitt/bruteforce" BITS=64
src="src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c
    src/client/forge.c src/client/bossfree.c src/client/canvas.c src/client/levcheck.c src/client/pack.c
    src/client/packzip.c src/client/packrom.c src/client/bankcheck.c src/client/rombanks.c src/client/fla2.c
    src/client/bankranges.c src/client/bankranges_table.c src/client/rombanks_game.c
    third_party/monocypher/monocypher.c src/rollback/engine_game.c src/rollback/rollback.c
    weemitt/src/port/statehash.c"
# The program includes the game's headers by paths from tests/rom.
cp "$root/tools/bots.c" "$game/tests/rom/zz_bots.c"
(cd "$game" && cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -o "$out/bots" tests/rom/zz_bots.c $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread)
windows=0
if [ -z "$NO_WINDOWS" ] && command -v x86_64-w64-mingw32-gcc > /dev/null &&
    { command -v wine64 > /dev/null || command -v wine > /dev/null; }; then
    windows=1
    make -s -C "$game/weemitt/bruteforce" windows64
    (cd "$game" && x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -Werror -static -Wl,--disable-dynamicbase \
        -Wl,--disable-reloc-section -o "$out/bots.exe" tests/rom/zz_bots.c $src \
        weemitt/bruteforce/build/windows64/libglover.a -lm)
fi
rm -f "$game/tests/rom/zz_bots.c"
[ $# -gt 0 ] || set -- $(cd "$root/packs" && ls)
failed=0
for name in "$@"; do
    dir=$root/packs/$name
    pack=$out/$name
    players=4
    frames=${FRAMES:-6000}
    rm -rf "$pack"
    mkdir -p "$pack"
    cp "$dir/pack.txt" "$pack/"
    for f in level.lev models.bin; do
        [ ! -f "$dir/$f" ] || cp "$dir/$f" "$pack/"
    done
    cp "$dir/script.lua" "$pack/script.lua"
    if [ -f "$dir/tests/bots.lua" ]; then
        set_line=$(sed -n '1s/^-- bots \([0-9]*\) \([0-9]*\).*/\1 \2/p' "$dir/tests/bots.lua")
        if [ -n "$set_line" ]; then
            players=${set_line% *}
            [ -n "$FRAMES" ] || frames=${set_line#* }
        fi
        cat "$dir/tests/bots.lua" >> "$pack/script.lua"
    fi
    echo "$name: $players players, $frames frames"
    (cd "$out" && ./bots "$rom" "$name" "$players" "$frames") > "$out/$name.out" || failed=1
    cat "$out/$name.out"
    if [ "$windows" = 1 ]; then
        (cd "$out" && WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine64} "$game/tools/wine.sh" ./bots.exe "$rom" \
            "$name" "$players" "$frames") | tr -d '\r' > "$out/$name-windows.out" || failed=1
        if cmp -s "$out/$name.out" "$out/$name-windows.out"; then
            echo "ok   $name: the Windows program under Wine prints the same"
        else
            echo "FAIL $name: the Windows program under Wine prints something else"
            cat "$out/$name-windows.out"
            failed=1
        fi
    fi
done
[ "$windows" = 1 ] || echo "skipped: the Windows program (needs MinGW-w64 and Wine)"
exit "$failed"
