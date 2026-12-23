#!/bin/sh
# Builds a test program of this pack against the game's engine: sh packs/short-fuse/tests/build.sh [NAME] [windows].
# NAME.c is in this folder. The program goes to build/short-fuse/NAME, or NAME.exe with "windows" (needs MinGW-w64).
# Run tools/game.sh first.
set -e
cd "$(dirname "$0")/../../.."
name=${1:-arena}
G=game/g64coopdx
mkdir -p build/short-fuse
# The test includes the game's headers by paths from tests/rom.
cp packs/short-fuse/tests/$name.c $G/tests/rom/zz_$name.c
# The sources of the game's hide test, without the test itself.
SRC=$(make -s -C $G --eval='pv: ; @echo $(filter-out tests/rom/hide.c,$(HIDE_ROM_SRC))' pv)
if [ "$2" = windows ]; then
    [ -f $G/weemitt/bruteforce/build/windows64/libglover.a ] || make -s -C $G/weemitt/bruteforce -j"$(nproc)" windows64
    (cd $G && x86_64-w64-mingw32-gcc -std=gnu99 -O2 -Wall -Wextra -static -Wl,--disable-dynamicbase \
        -Wl,--disable-reloc-section -o ../../build/short-fuse/$name.exe tests/rom/zz_$name.c $SRC \
        weemitt/bruteforce/build/windows64/libglover.a -lm)
    echo "built build/short-fuse/$name.exe"
else
    [ -f $G/weemitt/bruteforce/build/linux64/libglover.a ] || make -s -C $G/weemitt/bruteforce -j"$(nproc)" BITS=64
    (cd $G && gcc -m64 -std=gnu99 -O2 -g -Wall -Wextra -no-pie -o ../../build/short-fuse/$name tests/rom/zz_$name.c \
        $SRC weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread)
    echo "built build/short-fuse/$name"
fi
rm -f $G/tests/rom/zz_$name.c
