#!/bin/sh
# Builds tests/safari.c against the game's test engine and runs it on Linux and under Wine. The two outputs must be
# equal. It needs GLOVER_ROM, the game in game/ (tools/game.sh) and its test engine (make savestates in
# game/g64coopdx, which needs MinGW-w64 and Wine).
#   sh packs/photo-safari/tests/run.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
g=${GAME_DIR:-$root/game/g64coopdx}
out=$g/build/tests
[ -n "$GLOVER_ROM" ] || { echo "skipped: set GLOVER_ROM to your ROM's path"; exit 0; }
mkdir -p "$out/safari-pack"
sh "$here/make-test-pack.sh" "$out/safari-pack" 300
src="$here/safari.c src/client/instances.c src/client/imsg.c src/client/cheats.c src/client/scale.c
     src/client/podpick.c src/client/forge.c src/rollback/engine_game.c src/rollback/rollback.c
     weemitt/src/port/statehash.c"
cd "$g"
cc -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -I. -Itests/rom -o build/tests/safari $src \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread
x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -Werror -static -Wl,--disable-dynamicbase \
    -Wl,--disable-reloc-section -I. -Itests/rom -o build/tests/safari.exe $src \
    weemitt/bruteforce/build/windows64/libglover.a -lm
build/tests/safari "$GLOVER_ROM" build/tests/safari-pack/script.lua "$here/../script.lua" > build/tests/safari.out ||
    { cat build/tests/safari.out; exit 1; }
cat build/tests/safari.out
WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine64} sh tools/wine.sh build/tests/safari.exe "$GLOVER_ROM" \
    build/tests/safari-pack/script.lua "$here/../script.lua" | tr -d '\r' > build/tests/safari-windows.out
cmp build/tests/safari.out build/tests/safari-windows.out
echo "ok   Linux and Wine print the same"
