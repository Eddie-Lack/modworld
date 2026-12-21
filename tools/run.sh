#!/bin/sh
# Hosts a game alone with one pack, in the window: tools/run.sh packs/NAME [more options of the game].
# It needs GLOVER_ROM.
set -e
cd "$(dirname "$0")/.."
pack=$1
shift
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
sh tools/game.sh client
exec game/g64coopdx/weemitt/build/studio64/weemitt-studio --rom "$GLOVER_ROM" --host 27064 --start-alone \
    --pack "$pack" "$@"
