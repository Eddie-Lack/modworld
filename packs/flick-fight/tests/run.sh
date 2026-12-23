#!/bin/bash
# run.sh NAME PACKDIR LEVEL SECONDS [PORT]  (env G64_TEST_INPUT / G64_TEST_SHOTS pass through)
name=$1; pack=$2; level=$3; secs=$4; port=${5:-27164}
ROM="$GLOVER_ROM"
cd "$(dirname "$0")"
rm -f logs/$name.log
SDL_VIDEO_WINDOW_POS="40,40" "$GAME_EXE" --rom "$ROM" --host $port --start-alone --pack "$pack" --start-level $level --no-sound --skip-intro --log logs/$name.log > logs/$name.out 2>&1 &
pid=$!
sleep $secs
kill $pid 2>/dev/null
wait $pid 2>/dev/null
echo "exit; log lines: $(wc -l < logs/$name.log 2>/dev/null)"
