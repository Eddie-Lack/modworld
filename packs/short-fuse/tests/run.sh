#!/bin/sh
# Runs this pack's tests with the ROM: sh packs/short-fuse/tests/run.sh [NAME ...]. It needs GLOVER_ROM.
# Each test is a driver, NAME.lua, with its level, its players and its frames in the list below.
set -e
cd "$(dirname "$0")/../../.."
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
sh packs/short-fuse/tests/build.sh arena >/dev/null
T=packs/short-fuse/tests
failed=0
run() {
    name=$1
    if [ -n "$only" ] && ! echo " $only " | grep -q " $name "; then return; fi
    echo "== $name"
    cat $T/head.lua $T/$name.lua > build/short-fuse/$name.lua
    build/short-fuse/arena "$GLOVER_ROM" packs/short-fuse/script.lua build/short-fuse/$name.lua "$2" "$3" "$4" || failed=1
}
only="$*"
run basic 18 2 300
run chain 18 2 190
run kick 18 2 210
run throw 18 2 225
run items 18 2 280
run teams 18 4 320
run sudden 18 2 2500
run lobby 38 2 150
[ $failed = 0 ] && echo "ok: every test passed" || { echo "FAILED"; exit 1; }
