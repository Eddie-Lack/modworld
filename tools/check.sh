#!/bin/sh
# Checks the template and every pack in packs/ as the game reads them. It needs no ROM. With GLOVER_ROM set, the
# pack tool also checks that a pack holds none of the ROM's levels, models or pictures.
set -e
cd "$(dirname "$0")/.."
sh tools/game.sh
mkdir -p build
tool=game/g64coopdx/build/g64pack
opts=game/g64coopdx/build/tests/packopts_test
failed=0
for dir in template packs/*/; do
    dir=${dir%/}
    [ -d "$dir" ] || continue
    if [ ! -f "$dir/pack.txt" ]; then
        echo "FAILED: $dir has no pack.txt"
        failed=1
        continue
    fi
    if [ -n "$GLOVER_ROM" ]; then
        "$tool" check "$dir" --rom "$GLOVER_ROM" || failed=1
    else
        "$tool" check "$dir" || failed=1
    fi
    if [ -f "$dir/script.lua" ]; then
        "$opts" "$dir/script.lua" > build/check.out 2>&1 || { cat build/check.out; failed=1; }
        rm -f build/check.out
    fi
done
[ "$failed" = 0 ] && echo "ok: every pack reads"
exit "$failed"
