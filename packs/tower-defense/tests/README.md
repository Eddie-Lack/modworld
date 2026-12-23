# Tests

```sh
GLOVER_ROM=/path/to/rom sh packs/tower-defense/tests/run.sh
```

`run.sh` builds the runner against the game's checkout (`game/g64coopdx`, made by `tools/game.sh`) and plays three
tests. It needs the ROM and the game's test engine: in `game/g64coopdx`, `make -C weemitt/bruteforce BITS=64`. With
the engine for Windows (`sh weemitt/tools/build_sdl_mingw.sh x86_64`, then `make -C weemitt/bruteforce windows64`),
MinGW-w64 and Wine, it plays each test again with the Windows program. Both programs must print the same.

| Test | What it checks |
| --- | --- |
| `rules.lua` | Three games in a row. The build rules, a leak, a boss's leak and a defeat. A wave beaten by towers, its gold and a victory. The session's counts of both. 284 checks |
| `buttons.lua` with `buttons.txt` | Two players press R and L: a pick, a step through the kinds, a build, a refused upgrade, a sale by holding L |
| `join.lua` | A player who joins in a wave, and a creep that the game lost |

## The runner

`tdrun.c` runs a script with the real game: a host and two players in one process, over a network that delays and
loses messages. It follows the game's own `tests/rom/mods.c`. It makes the boss arenas without their bosses, as the
game does for a pack with `bosses=off`.

```sh
build/tests/tdrun "$GLOVER_ROM" SCRIPT LEVEL FRAMES [EXTRA [INPUTS]]
```

- `EXTRA` is a file of Lua lines added after the script, so they see the script's values. `-` is none.
- `INPUTS` is a file of lines `PLAYER FROM TO BUTTONS X Y`. The player holds the buttons (hex) and the stick from
  frame `FROM` up to frame `TO`.
- Every 20 frames it prints the text global `tdLine` when it changed. At the end it prints the text globals `tdOut1`
  to `tdOut40` of both machines. It fails when a script stopped (it prints why), when the global `tdFail` is not 0,
  or when the machines differ.

`probe-level.lua` is an `EXTRA` file. With an empty script it lists a level's enemies, the kinds `game.spawn_enemy`
takes there, the pick-up kinds, the props and the first player's place.

## What the tests do not show

The runner has no screen. The mod was also played in the window program with scripted buttons and a bot, and its
screen was looked at. Pictures of the game are not kept in the repository.
