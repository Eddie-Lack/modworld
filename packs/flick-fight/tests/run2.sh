#!/bin/bash
# run2.sh NAME PACKDIR LEVEL SECONDS  (env IN1, IN2: test inputs of host and joiner; SHOT1, SHOT2: shot specs)
name=$1; pack=$2; level=$3; secs=$4; port=${PORT:-27164}
ROM="$GLOVER_ROM"
cd "$(dirname "$0")"
rm -f logs/$name-h.log logs/$name-j.log
G64_TEST_INPUT="$IN1" G64_TEST_SHOTS="$SHOT1" SDL_VIDEO_WINDOW_POS="40,40" "$GAME_EXE" --rom "$ROM" --host $port --players 2 --name HOSTY --pack "$pack" --start-level $level --no-sound --skip-intro --log logs/$name-h.log > logs/$name-h.out 2>&1 &
hp=$!
sleep 4
G64_TEST_INPUT="$IN2" G64_TEST_SHOTS="$SHOT2" SDL_VIDEO_WINDOW_POS="700,40" "$GAME_EXE" --rom "$ROM" --join 127.0.0.1:$port --name BUDDY --accept-pack --no-sound --skip-intro --log logs/$name-j.log > logs/$name-j.out 2>&1 &
jp=$!
sleep $secs; kill -0 $hp 2>/dev/null && echo "host alive" || echo "host DEAD"; kill -0 $jp 2>/dev/null && echo "joiner alive" || echo "joiner DEAD"
kill $jp $hp 2>/dev/null
wait $jp $hp 2>/dev/null
echo "host log $(wc -l < logs/$name-h.log) joiner log $(wc -l < logs/$name-j.log)"
