#!/bin/sh
# Fetches the game at the commit that the file GAME names, into game/, and builds what the checks need: the pack
# tool and the reader of a script's options. With "client" it also builds the window program, and with "headless"
# the game without a window. game/ is not committed.
set -e
cd "$(dirname "$0")/.."
repo=$(sed -n 's/^repo=//p' GAME)
commit=$(sed -n 's/^commit=//p' GAME)
if [ "$(git -C game rev-parse HEAD 2>/dev/null)" != "$commit" ]; then
    mkdir -p game
    git -C game init -q
    git -C game fetch -q --depth 1 "$repo" "$commit"
    git -C game checkout -q FETCH_HEAD
fi
make -s -C game/g64coopdx build/g64pack build/tests/packopts_test
for what in "$@"; do
    make -s -C game/g64coopdx "$what"
done
