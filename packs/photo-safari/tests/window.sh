#!/bin/sh
# Plays a pack alone in the Linux window program on a virtual display for a number of frames, then quits. It writes
# the game's log, and pictures of the window at the frames asked for. Keep the pictures out of the repository.
#   sh tests/window.sh OUT PACK FRAMES [SHOTS [INPUT [LEVEL]]]
# SHOTS is a list of frames, such as "100,200". INPUT is "FROM-TO:BUTTONS:X:Y;...", with BUTTONS in hex.
# It needs GLOVER_ROM, the window program (sh tools/game.sh client) and xvfb-run.
out=$1; pack=$2; frames=$3; shots=$4; input=$5; level=${6:-10}
root=$(cd "$(dirname "$0")/../../.." && pwd)
mkdir -p "$out"
out=$(cd "$out" && pwd)
pack=$(cd "$pack" && pwd)
export WEEMITT_QUIT_FRAMES=$((frames * 3 + 300)) SDL_AUDIODRIVER=dummy
[ -n "$shots" ] && export G64_TEST_SHOTS="$out/shot:$shots"
[ -n "$input" ] && export G64_TEST_INPUT="$input"
cd "${GAME_DIR:-$root/game/g64coopdx}/weemitt/build/studio64" || exit 1
xvfb-run -a -s "-screen 0 1280x960x24" ./weemitt-studio --rom "$GLOVER_ROM" --host $((27000 + $$ % 500)) \
    --start-alone --pack "$pack" --start-level "$level" --skip-intro --log "$out/game.log" > "$out/stdout.txt" 2>&1
