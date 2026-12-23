#!/bin/sh
# Runs the mod's tests in the real game without a window: sh packs/ring-out/tests/test.sh [CASE ...]
# Run it from modworld's root, after sh packs/ring-out/tests/build.sh. It needs GLOVER_ROM. With Wine and the
# runner for Windows, each case also runs as a Windows program, and the two must print the same.
# A case is a file in tests/cases. Its lines "-- run:" give the players, the level, the frames and the options
# (number=value, with commas). Its lines "-- in:" are inputs: player, from, to, x, y, buttons in hex. A line
# "-- random: SEED FROM" makes every player press buttons at random from that frame on.
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
runner=game/g64coopdx/build/tests/brawlrun
tmp=/tmp/ringout.$$
wine=
if [ -f "$runner.exe" ] && { command -v wine64 || command -v wine; } > /dev/null; then
    wine="sh game/g64coopdx/tools/wine.sh"
    export WINEDEBUG=-all WINEPREFIX="${WINEPREFIX:-$HOME/.wine64}"
fi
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
            "$tmp/in" $options > "$tmp/out" 2> "$tmp/log" && ! grep -q '^T_PASS 0 ' "$tmp/out"; then
            echo "ok     $case, level $level: $(grep '^T_PASS' "$tmp/out"), $(grep -o 'desyncs.*' "$tmp/out")"
        else
            failed=1
            echo "FAILED $case, level $level: $(grep '^T_PASS' "$tmp/out"), $(grep -o 'active.*' "$tmp/out")"
            grep '^script' "$tmp/log" | grep -v 'script: ok ' | awk '!seen[$0]++' | head -20
        fi
        if [ -n "$wine" ]; then
            $wine "$runner.exe" "$GLOVER_ROM" "$here/../script.lua" "$tmp/extra.lua" "$players" "$level" "$frames" \
                "$tmp/in" $options 2> /dev/null | tr -d '\r' > "$tmp/out.windows"
            if cmp -s "$tmp/out" "$tmp/out.windows"; then
                echo "       the Windows program under Wine prints the same"
            else
                failed=1
                echo "FAILED $case, level $level: the Windows program under Wine prints: $(tail -1 "$tmp/out.windows")"
            fi
        fi
        [ -z "$RINGOUT_LOG" ] || grep '^script' "$tmp/log" | awk '!seen[$0]++'
    done
done
rm -rf "$tmp"
[ "$failed" = 0 ] && echo "ok: every case passed${wine:+, on Linux and under Wine}"
exit "$failed"
