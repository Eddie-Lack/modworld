#!/bin/sh
# Runs this pack's tests with the ROM: sh packs/short-fuse/tests/run.sh [NAME ...]. It needs GLOVER_ROM.
# Each test is a driver, NAME.lua, with its level, its players and its frames in the list below. The tests of the
# three arenas share the driver place.lua.
# With WINDOWS=1 each test also runs as a Windows program under Wine (needs MinGW-w64 and Wine), and both programs
# must print the same lines: the same checks and the same hash of the game's memory.
set -e
cd "$(dirname "$0")/../../.."
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
sh packs/short-fuse/tests/build.sh arena >/dev/null
[ -z "$WINDOWS" ] || sh packs/short-fuse/tests/build.sh arena windows >/dev/null
T=packs/short-fuse/tests
B=build/short-fuse
failed=0
run() {
    name=$1
    if [ -n "$only" ] && ! echo " $only " | grep -q " $name "; then return; fi
    echo "== $name"
    cat $T/head.lua $T/${5:-$name}.lua > $B/$name.lua
    $B/arena "$GLOVER_ROM" packs/short-fuse/script.lua $B/$name.lua "$2" "$3" "$4" > $B/$name.linux || failed=1
    cat $B/$name.linux
    if [ -n "$WINDOWS" ]; then
        cp "$GLOVER_ROM" $B/rom.z64
        (cd $B && WINEDEBUG=-all ${WINE:-wine} arena.exe rom.z64 ../../packs/short-fuse/script.lua $name.lua "$2" "$3" \
            "$4" | tr -d '\r' > $name.windows) || failed=1
        rm -f $B/rom.z64
        if cmp -s $B/$name.linux $B/$name.windows; then
            echo "ok: the Windows program printed the same"
        else
            echo "FAILED: the Windows program printed other lines"
            diff $B/$name.linux $B/$name.windows | head -20
            failed=1
        fi
    fi
}
only="$*"
run basic 18 2 270
run chain 18 2 190
run kick 18 2 225
run throw 18 2 225
run items 18 2 290
run teams 18 4 320
run cpu 23 1 350
run ring 18 2 200 place
run island 23 2 200 place
run temple 13 2 200 place
run sea 23 3 260
run sudden 18 2 2500
run lobby 38 2 150
run alone 18 1 160
run lobby1 38 1 150
[ $failed = 0 ] && echo "ok: every test passed" || { echo "FAILED"; exit 1; }
