# Flick Fight

A mod for g64coopdx: a pack of a script alone. It is a first-person match of gloves against gloves, for 2 players
or more. Its model is the multiplayer of a first-person shooter of the N64's time: scenarios, flicks and armor on
pads, respawns and a score table. It takes that game's ideas only. The names, numbers and code are its own.

It is made for the game after v0.19.0, which has `game.look` and `game.input("no_z")`. On v0.19.0 it plays with a
weaker aim (`docs/design.md`). `docs/handoff.md` says what is tested and what is next.

| File | What |
| --- | --- |
| `pack.txt` | The pack's name. It starts in level 13, with the boss arenas free of their bosses |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `docs/design.md` | The rules and the numbers |
| `docs/gaps.md` | What the game's calls could not do |
| `docs/handoff.md` | The state of the work and the next steps |
| `tests/` | `run.sh` plays scripted matches with the real game and checks them. `match.c` is the program, `cases/` has each match's test lines and inputs, `prelude.lua` the lines every case shares |

## Controls

Z flicks. B slaps. R picks the next flick. A jumps. L held shows the controls.

## Options

`SCENARIO`, `FLICKS`, `LENGTH`, `LIVES`, `HEALTH`, `TEAMS`, `RADAR`, `VIEW` and `AIM HELP`.

## Tests

```sh
sh tools/game.sh
(cd game/g64coopdx && make savestates)
GLOVER_ROM=/path/to/rom.z64 sh packs/flick-fight/tests/run.sh
```

`GAME_DIR` names another checkout of g64coopdx for `tests/build.sh`. `run.sh aim slap` plays only those cases.
