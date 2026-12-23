# Tests

`tdrun.c` runs a script with the real game: a host and two players in one process, over a network that delays and
loses messages. It follows the game's own `tests/rom/mods.c`. It needs the ROM.

Build it inside the game's checkout (`game/g64coopdx`, made by `tools/game.sh`):

```sh
make -s -C weemitt/bruteforce -j3 BITS=64
cp ../../packs/tower-defense/tests/tdrun.c tests/rom/tdrun.c
gcc -m64 -std=gnu99 -O2 -g -Wall -Wextra -no-pie -o build/tests/tdrun tests/rom/tdrun.c src/client/instances.c \
    src/client/imsg.c src/client/cheats.c src/client/scale.c src/client/podpick.c src/client/forge.c \
    src/rollback/engine_game.c src/rollback/rollback.c weemitt/src/port/statehash.c \
    weemitt/bruteforce/build/linux64/libglover.a -lm -lrt -lpthread
```

Run it:

```sh
build/tests/tdrun "$GLOVER_ROM" SCRIPT LEVEL FRAMES [EXTRA [INPUTS]]
```

- `EXTRA` is a file of Lua lines added after the script. `-` is none.
- `INPUTS` is a file of lines `PLAYER FROM TO BUTTONS X Y`. The player holds the buttons (hex) and the stick from
  frame `FROM` up to frame `TO`.
- Every 20 frames it prints the text global `tdLine` when it changed. At the end it prints the text globals `tdOut1`
  to `tdOut9` of both machines, each cut to 127 characters. It fails when a script stopped, when the global `tdFail`
  is not 0, or when the machines differ.

`probe-level.lua` is an `EXTRA` file. With an empty script it lists a level's enemies, the kinds `game.spawn_enemy`
takes there, the pick-up kinds, the props and the first player's place. The runner was built and the probe was
started over levels 10 to 38, but no result came back before the work moved. Run it first.

The runner does not make the boss arenas without their bosses (`bosses=off`). The client does that. A test of an
arena needs the window program.
