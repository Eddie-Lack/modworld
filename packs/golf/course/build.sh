#!/bin/sh
# Makes the pack's level from scratch: course/build.sh GBTOOL HOME.
#   GBTOOL  the level tool of Glovebox (cargo build --release -p glovebox-core --example gbtool)
#   HOME    an empty folder outside the repository, for the level tool's imported models
# It needs GLOVER_ROM. It writes the models' sources, holes.lua and level.xml here, and script.lua, pack.txt,
# level.lev and models.bin into the pack's folder.
set -e
cd "$(dirname "$0")"
tool=$1
home=$2
[ -n "$GLOVER_ROM" ] && [ -x "$tool" ] && [ -n "$home" ] || { echo "usage: GLOVER_ROM=rom.z64 build.sh GBTOOL HOME"; exit 1; }
rm -rf "$home/custom" "$home/out"
python3 make_course.py
for model in course pin mark ring0 ring1 ring2 ring3; do
    "$tool" import "$GLOVER_ROM" "$model.gltf" --home "$home" > /dev/null
done
python3 make_level.py "$home"
mkdir -p "$home/out"
# The script is the course's rows, then the game's part.
cat holes.lua ../src/golf.lua > ../script.lua
cp ../script.lua "$home/out/"
"$tool" pack "$GLOVER_ROM" 0a level.xml "$home/out" "Golf" --home "$home"
cp "$home/out/pack.txt" "$home/out/level.lev" "$home/out/models.bin" ..
