#!/bin/sh
# Makes a test copy of the pack in DIR: a ride of FRAMES frames, every item and course open, the debug lines on.
#   sh tests/make-test-pack.sh DIR [FRAMES]
src=$(cd "$(dirname "$0")/.." && pwd)
dst=$1
frames=${2:-1000}
mkdir -p "$dst"
cp "$src/pack.txt" "$src/about.txt" "$dst/"
sed -e "s|return game.option(1, \"RIDE TIME\", 100, 60, 240, 20, \"S\") \* 20|return $frames|" \
    -e 's|local ITEM_SCORE = {3000, 8000, 15000}|local ITEM_SCORE = {0, 0, 0}|' \
    -e 's|need = [0-9]*}|need = 0}|' \
    -e 's|local DEBUG = false|local DEBUG = true|' "$src/script.lua" > "$dst/script.lua"
