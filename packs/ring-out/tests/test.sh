#!/bin/sh
# Runs the mod's tests in the real game without a window: sh packs/ring-out/tests/test.sh [CASE ...]
# Run it from modworld's root, after sh packs/ring-out/tests/build.sh. It needs GLOVER_ROM.
# A case is a file in tests/cases. Its lines "-- run:" give the players, the level, the frames and the options
# (number=value, with commas). Its lines "-- in:" are inputs: player, from, to, x, y, buttons in hex. A line
# "-- random: SEED FROM" makes every player press buttons at random from that frame on.
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
runner=game/g64coopdx/build/tests/brawlrun
tmp=${TMPDIR:-/tmp}/ringout.$$
mkdir -p "$tmp"
failed=0
[ $# -gt 0 ] || set -- $(cd "$here/cases" && ls *.lua | grep -v '^_' | sed 's/\.lua$//')
for case in "$@"; do
    file=$here/cases/$case.lua
    sed -n 's/^-- run: *//p' "$file" | tr ' ' '\n' > "$tmp/run"
    players=$(sed -n 's/^players=//p' "$tmp/run")
    levels=$(sed -n 's/^level=//p' "$tmp/run" | tr ',' ' ')
    frames=$(sed -n 's/^frames=//p' "$tmp/run")
    options=$(sed -n 's/^options=//p' "$tmp/run" | tr ',' ' ')
    sed -n 's/^-- in: *//p' "$file" > "$tmp/in"
    sed -n 's/^-- random: */R /p' "$file" >> "$tmp/in"
    cat "$here/cases/_lib.lua" "$file" > "$tmp/extra.lua"
    for level in $levels; do
        if BRAWL_LOG=1 "$runner" "$GLOVER_ROM" "$here/../script.lua" "$tmp/extra.lua" "$players" "$level" "$frames" \
            "$tmp/in" $options > "$tmp/out" 2> "$tmp/log"; then
            echo "ok     $case, level $level: $(grep '^T_PASS' "$tmp/out"), $(grep -o 'desyncs.*' "$tmp/out")"
        else
            failed=1
            echo "FAILED $case, level $level: $(grep '^T_PASS' "$tmp/out"), $(grep -o 'active.*' "$tmp/out")"
            grep '^script' "$tmp/log" | grep -v 'script: ok ' | awk '!seen[$0]++' | head -20
        fi
        [ -z "$RINGOUT_LOG" ] || grep '^script' "$tmp/log" | awk '!seen[$0]++'
    done
done
rm -rf "$tmp"
[ "$failed" = 0 ] && echo "ok: every case passed"
exit "$failed"
