# Ring Out

A mod for g64coopdx: a platform brawl for 1 to 8 players.

Each hit adds damage, shown as a number. More damage makes each hit launch a glove further. A glove that leaves the
stage is out and comes back at the middle. A match runs on a timer or on stocks (lives). A player alone fights
shadows: dark gloves that the game moves.

The pack is a script alone. It plays in five of the game's boss arenas, without their bosses.

## Play it

Copy this folder into the game's `packs` folder and choose `Ring Out` on `MODS` or in `HOST GAME`. From the hub, the
mod sends the players to the first stage.

| Input | Move |
| --- | --- |
| B | A quick hit |
| B held, then let go | A smash. A longer hold hits harder |
| B in the air | A hit in the air |
| Z on the ground | A cartwheel that hits what it touches |
| A, then A | A double jump that hits gloves above |
| A, then Z | A slam. It sends a glove under it down. Its landing sends the gloves near it up |
| R held | A guard. It takes a quarter of the damage and no launch. A guard that is held too long, or hit too much, breaks |
| With the ball: B, then A | A slap that sends the ball away. A fast ball hits the gloves in its way |
| L held | The list of the moves |

A glove that holds its ball has the game's own ball moves and none of the mod's hits. Z lets go of the ball.

## Stages

| Level | Arena | The way out |
| --- | --- | --- |
| 38 | Space | A flat floor. Bottles mark a ring. A glove that touches the ground outside the ring is out. A glove in the air outside it may still come back |
| 18 | Carnival | A small round floor over a drop |
| 13 | Atlantis | A wide bowl over a drop |
| 33 | Fear | A very small floor over a drop |
| 23 | Pirates | An island. The sea is out |

In another level, the mod makes a ring round the first player's start.

## Options

| Option | Values | Default |
| --- | --- | --- |
| `MODE` | `TIME`, `STOCK` | `TIME` |
| `TIME` | 1 to 10 minutes | 3 |
| `STOCKS` | 1 to 9 | 3 |
| `ITEMS` | `OFF`, `LOW`, `MEDIUM`, `HIGH` | `MEDIUM` |
| `LAUNCH` | 50 to 200 percent | 100 |
| `SHADOWS` | 0 to 3 | 1 |
| `SHADOW LEVEL` | 1 to 6 | 3 |
| `NEXT STAGE` | `SAME`, `NEXT`, `RANDOM` | `SAME` |

- `TIME`: a ring-out is one point for the glove that hit last, and one point less for the glove that is out. The best
  score wins when the time is up. A tie goes on as a sudden death: the tied gloves fight with 300 damage and one
  stock.
- `STOCK`: a ring-out takes a stock. A glove with none watches. The last glove in wins.

## Items

| The game's pick-up | In this mod |
| --- | --- |
| `sticky` | Takes 40 damage away |
| `death` | A mine: 25 damage and a launch |
| `hercules` | The game's big glove. Its hits are 30 percent stronger, and it is launched 40 percent less |
| `fast` | The game's speed |
| `vanish` | The game's vanish spell |
| `rblades` | The game's rotor blades |

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name and start level. It names no level of its own |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The mod |
| `docs/notes.md` | The design, what was measured in the game, and what a script could not do |
| `tests/brawlrun.c` | A runner: a host and up to 8 players in one process, with the real game and no window |
| `tests/build.sh` | Builds the runner, for Linux and, with MinGW, for Windows |
| `tests/test.sh` | Runs the cases in `tests/cases` |
| `tests/run.sh` | Runs one script in the runner |
| `tests/probe1.lua` | A script that logs what a level holds |

## Tests

```sh
export GLOVER_ROM=/path/to/your/rom.z64
sh tools/game.sh
sh packs/ring-out/tests/build.sh
sh packs/ring-out/tests/test.sh
```

Each case plays the mod in the real game over a network that loses packets. A case fails when a check fails, when the
script stops, or when two machines do not have the same game. With Wine, each case also runs as a Windows program,
and the two must print the same, with the state's hash.

| Case | What it checks |
| --- | --- |
| `hits` | Each move's damage and launch, the charge, the guard and its break |
| `ball` | A slapped ball's hit, and a launched glove that lets go of its ball |
| `ringout` | In all five stages: a launch out of the stage, the point, the way back, a glove that leaves by itself |
| `stock` | Stocks, a glove that watches, the winner, the next match |
| `time` | A match on time, the tie, the sudden death |
| `shadow` | Shadows that hit, are launched and are out |
| `items` | Items inside the stage, the mod's own two items, an item that goes away, the ring's marks |
| `next` | The move to the next stage |
| `again` | The move to the next stage when a level has no room for more items |
| `alone` | A player alone, also in a level that is no stage |
| `crowd` | 8 players who press buttons at random, 2 shadows and many items, in all five stages |

Not tested by a program: a player who joins or leaves during a match, a death by the game during a match, and how
the fight feels. No one has played it on a real Windows computer.
