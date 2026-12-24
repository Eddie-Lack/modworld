#!/bin/sh
# Plays the pack's scripted matches with the real game and checks what happened.
# Usage, from modworld's root: GLOVER_ROM=/path/rom.z64 sh packs/flick-fight/tests/run.sh [CASE ...]
# It needs the game's checkout with its test engine built (tests/build.sh). With Wine and the Windows build, each
# case also runs as a Windows program, and both must print the same.
here=$(cd "$(dirname "$0")" && pwd)
[ -n "$GLOVER_ROM" ] || { echo "skipped: set GLOVER_ROM"; exit 0; }
[ -x "$here/build/match" ] || sh "$here/build.sh" || exit 1
cd "$here"
sed -f globals.sed ../script.lua > build/script.lua
failed=0
wine=
if [ -f build/match.exe ] && command -v wine > /dev/null; then wine=wine; fi
only="$*"
# The levels the level case plays in. LEVELS names others.
LEVELS=${LEVELS:-"10 13 18 22 23 28 33 38"}

# run NAME PLAYERS LEVEL FRAMES OPTIONS: plays cases/NAME.lua with cases/NAME.plan.
run() {
    name=$1
    if [ -n "$only" ]; then case " $only " in *" $name "*) ;; *) return 1 ;; esac; fi
    cat prelude.lua "cases/$name.lua" > "build/$name.lua"
    ./build/match "$GLOVER_ROM" build/script.lua "build/$name.lua" "$2" "$3" "$4" "cases/$name.plan" $5 \
        > "build/$name.out" 2>&1
    code=$?
    if [ "$code" != 0 ]; then
        echo "FAIL $name: the match"
        grep -E "FAIL|ERROR|END" "build/$name.out"
        failed=1
    fi
    if [ -n "$wine" ]; then
        (unset TMPDIR; WINEDEBUG=-all wine build/match.exe "$GLOVER_ROM" build/script.lua "build/$name.lua" "$2" "$3" \
            "$4" "cases/$name.plan" $5 2> /dev/null | tr -d '\r' > "build/$name-windows.out")
        cmp -s "build/$name.out" "build/$name-windows.out" || { echo "FAIL $name: Windows prints other lines"; failed=1; }
    fi
    return 0
}

# want NAME WHAT: WHAT is an awk condition on the numbers T1 to T24 of the case.
want() {
    if awk -F= '/^T[0-9]+=/ { v[$1] = $2 } END { '"$(echo "$2" | sed 's/T\([0-9][0-9]*\)/v["T\1"]/g; s/^/exit !(/; s/$/)/')"' }' \
        "build/$1.out"; then
        echo "ok   $1: $3"
    else
        echo "FAIL $1: $3 ($2)"
        grep "^T[0-9]*=" "build/$1.out" | tr '\n' ' '
        echo
        failed=1
    fi
}

run aim 2 13 900 "1=1" && {
    want aim "T1 >= 3 && T2 >= 1" "a glove that looks at its foe hits it while it walks sideways"
    want aim "T5 > 40" "the shooter did walk sideways"
}
run away 2 13 700 "1=1" && want away "T1 == 0 && T4 >= 5" "a glove that looks away shoots and hits nothing"
run still 2 13 700 "1=1" && want still "T5 < 3 && T1 >= 1" "Z shoots and the glove stays where it is"
run travel 2 13 700 "1=1 7=1" && want travel "T1 >= 1 && T6 == 0" "GLOVE CAM has no look: the aim is the glove's travel"
run teams 4 13 900 "1=1 5=1" && want teams "T1 == 0 && T2 >= 3 && T3 >= 1" "TEAMS: a friend takes no hit, a foe does, and the team gets the point"
run crystal 2 13 800 "0=3" && want crystal "T1 >= 1 && T1 == T2 && T3 == 1 && T4 == 1 && T5 == 1" "CRYSTAL SHOT: the crystal's one shot knocks out, and with its last shot the crystal goes away from the glove"
run glass 2 13 800 "0=4 1=1" && want glass "T1 >= 1 && T1 == T2" "GLASS GLOVES: every hit knocks out"
run back 2 13 900 "0=4 1=1" && want back "T1 >= 2 && T2 <= 70 && T3 == 1" "a knocked out glove is back at a spawn point in 3.5 seconds"
run pads 2 13 700 "1=6" && want pads "T1 == 5 && T2 == 1 && T3 == 1 && T4 == 16" "MIXED: every flick lies on a pad, an empty pad shows no object, and 16 gloves get 16 spawn points"
run slap 2 13 700 "1=0" && want slap "T1 >= 1 && T2 == 22" "a slap takes 22 points from the foe in front"
run counted 2 13 1300 "0=1 1=1 3=1" && want counted "T1 == 1 && T2 == 1 && T3 == 1 && T4 == 1" "COUNTED OUT: the last life ends the match, the winner is marked, the clock stops, the next match starts"
run keeper 2 13 1000 "0=2 1=1" && want keeper "T1 > 100 && T2 >= 1 && T3 == 1" "GARIB KEEPER: the keeper's time counts, and a knockout drops the garib"
run mines 2 13 800 "1=5" && want mines "T1 >= 1 && T2 >= 1 && T3 >= 1 && T4 == T2" "MINES: a mine trips, and its blast hurts both gloves near it and knocks out the one that trips it"
run eight 8 13 1500 "1=2" && want eight "T1 >= 8 && T2 >= 1 && T3 == 8" "8 players: hits and knockouts, every glove in the match"
run sixteen 16 13 1200 "1=2" && want sixteen "T1 >= 8 && T3 == 16" "16 players: hits, every glove in the match"
run join 3 13 1500 "1=1" && want join "T1 == 1 && T2 >= 1 && T3 == 1" "a player who joins late comes into the match and can be hit; a player who leaves is gone"
for level in $LEVELS; do
    cp cases/level.lua "cases/level$level.lua"; cp cases/level.plan "cases/level$level.plan"
    run "level$level" 2 "$level" 900 "1=1" && want "level$level" "T1 >= 2 && (T2 >= 1 || T5 == 1) && T3 == 0 && T4 == 1" "level $level: spawn points, pads or a kit, a match, no glove dies at its spawn point"
    rm -f "cases/level$level.lua" "cases/level$level.plan"
done
[ "$failed" = 0 ] && echo "ok: every match" || echo "FAILED"
exit "$failed"
