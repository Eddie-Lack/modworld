# Golf

A mod for g64coopdx: golf with Glover's ball, for 1 to 16 players. It is modeled on how Mario Golf (N64) plays. The
course, the numbers and the names are the mod's own.

The pack is a level pack. It puts its own course of nine holes in the place of Atlantis 1. The course is an island:
fairways, rough, bunkers, ponds, greens with a real cup, and the sea all round.

## Play it

`MODS`, `GOLF`, `PLAY`, or choose it on `PACK` in `HOST GAME`. The round starts by itself.

The players take turns. The ball farthest from the cup plays next. Everyone sees the same camera.

A shot has three presses of A on the bar at the bottom of the screen:

1. The first press starts the cursor.
2. The second press sets the power.
3. The cursor comes back. The third press, on the line at the bar's left end, sets how true the shot is. A late
   press sends the ball left and an early one sends it right. With no third press the shot is poor.

| Control | What it does |
| --- | --- |
| Stick or D-pad, left and right | Turns the aim. A long push turns faster |
| R, held | The aim turns slowly |
| Stick or D-pad, up and down | The next longer or shorter club |
| Z, held, with the stick | Where the club meets the ball. Low lifts the shot and stops it sooner. High flies low and rolls on. Left and right bend the flight |
| L, held | The view from above, and the list of controls |
| B | The club and the aim the turn started with. During the first run of the cursor: back to the aim |
| A | The swing |

The yellow marker on the course shows where a full shot with the club in hand lands. The map on the right shows the
tee (blue), the fairway's line (green), the cup (red), the ball (white) and the marker (yellow).

## The clubs

| Club | Full carry from a good lie |
| --- | --- |
| `1W` | 250 yards. From the tee alone |
| `3W` | 220 |
| `3I` | 195 |
| `5I` | 170 |
| `7I` | 145 |
| `9I` | 118 |
| `PW` | 90 |
| `SW` | 60. It loses almost nothing in a bunker |
| `PT` | The putter rolls the ball: up to 120 yards on a flat green |

The rough and the bunkers shorten a shot and make a mistimed shot go wider. The woods lose the most. The wind pushes
a ball in the air, and more the higher it flies. On the ground, rough slows a ball and sand stops it.

A ball that comes down from its flight onto the cup hops over it. Only a rolling ball drops in, and only when it is
slow enough.

## The rules

- A ball in the sea or a pond costs one stroke. The next shot is from where the last one was played.
- A hole ends for a player at three times its par.
- A player who joins during a hole plays from the next hole. They get two over par for each hole they missed.

## The formats

| `FORMAT` | How it is won |
| --- | --- |
| `STROKE` | The fewest strokes over the round |
| `MATCH` | A hole goes to the player with the lowest score on it alone. The most holes win. A player who can no longer tie the best ball in the cup picks up |
| `SKINS` | Each hole is worth one skin. A tied hole's skin goes on to the next hole |
| `RINGS` | Rings stand over each hole. A player clears a hole with a ball through every ring and a score of par or better. The most holes cleared win |

The host's other options: `HOLES` (3, 6 or 9), `WIND` (`CALM`, `BREEZE`, `GUSTY`, `GALE`), `SHOT TIME` (`OFF`, 30, 60
or 90 seconds; the clock plays the shot when it runs out) and `FIRST HOLE` (1 to 9).

## The course

| Hole | Par | Yards | What waits there |
| --- | --- | --- | --- |
| 1 | 4 | 401 | A straight opener with a bunker on each side of the landing place |
| 2 | 3 | 210 | Over a pond to a green with sand behind it |
| 3 | 5 | 552 | A long bend to the right around a pond |
| 4 | 4 | 452 | A bend to the left with sand on the far side of the corner |
| 5 | 3 | 175 | An island green |
| 6 | 4 | 355 | A pond across the fairway |
| 7 | 5 | 493 | An S through sand on both sides |
| 8 | 3 | 179 | A green that leans hard, with sand all round |
| 9 | 4 | 377 | The sea on the left of the green |

Two units of the game are one yard on the screen.

## The files

| File | What |
| --- | --- |
| `pack.txt`, `level.lev`, `models.bin`, `script.lua` | The pack as the game reads it. `course/build.sh` makes all four |
| `about.txt` | The line the game's `MODS` page shows |
| `src/golf.lua` | The script's own part: the rules, the swing, the flight, the screen |
| `course/make_course.py` | Makes the course from its rows of numbers: the ground, the pin, the aim marker, the rings and `holes.lua` |
| `course/make_level.py` | Writes `level.xml` for Glovebox's level tool |
| `course/build.sh` | Runs both, imports the models and makes the pack |
| `tests/` | The tests. `tests/run.sh` plays six rounds with the ROM, on Linux and under Wine |
| `docs/design.md` | How the mod works, what the game lacked, and how it is tested |

## Change the course

Everything on the course comes from the rows at the top of `course/make_course.py`. To build the pack again:

```sh
cargo build --release -p glovebox-core --example gbtool    # in Glovebox-360/glovebox
GLOVER_ROM=/path/to/glover.z64 sh course/build.sh /path/to/gbtool /an/empty/folder/outside/the/repository
```

The level tool reads the ROM for the game's own tables. Nothing from the ROM goes into the pack: `tools/check.sh`
with `GLOVER_ROM` set checks that.

## Test it

```sh
GLOVER_ROM=/path/to/glover.z64 sh tests/run.sh
```
