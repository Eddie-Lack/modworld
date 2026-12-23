#!/bin/sh
# Plays a script in the real game without a window. It needs GLOVER_ROM.
# sh packs/ring-out/tests/run.sh SCRIPT EXTRA PLAYERS LEVEL FRAMES INPUTS [option=value ...]
# EXTRA is Lua text added after the script. INPUTS has lines "player from to x y buttonsHex".
[ -n "$GLOVER_ROM" ] || { echo "set GLOVER_ROM to your ROM's path"; exit 1; }
exec game/g64coopdx/build/tests/brawlrun "$GLOVER_ROM" "$@"
