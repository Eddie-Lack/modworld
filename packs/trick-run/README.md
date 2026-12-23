# Trick Run

A mod for g64coopdx: timed runs for points, where the glove's own moves are the tricks. It is a pack of a script
alone and plays in the game's own levels. It starts in Atlantis 1.

## How it plays

A run lasts two minutes. A count of three comes first. When the clock ends, an open combo may still finish. Then the
results show, and the next run starts at the level's start.

### Tricks

A trick is a move of the glove. Each has a value.

| Trick | Value | How |
| --- | --- | --- |
| DRIBBLE | 60 | bounce the ball |
| SLAP | 80 | slap |
| DOUBLE JUMP | 100 | jump again in the air |
| THROW | 120 | throw the ball |
| CARTWHEEL | 150 | cartwheel |
| FROG LEAP | 150 | jump as a frog |
| LOB | 180 | lob the ball |
| AIR SLAP | 200 | slap in the air |
| LEDGE GRAB | 200 | climb up a ledge |
| CATCH | 220 | catch the ball |
| FIST SLAM | 250 | slam down from the air |
| BALL SPELL | 300 | change the ball's form |
| KNOCKOUT | 400 | knock out an enemy |
| BALL WALK | 100, then 4 a frame | stand on the ball for half a second |
| BIG AIR | 300 | rise 100 units above the take-off |
| LONG JUMP | 300 | land 260 units from the take-off |
| BIG DROP | 350 | land 140 units below the take-off |
| GARIB LINE | 300 | take 5 garibs in one combo |

### Combos

- Tricks that follow each other make a combo. The combo is worth the sum of its tricks times the number of its
  tricks.
- The combo is paid when the glove has been on the ground for 1.3 seconds with no new trick.
- A walk on the ball keeps the combo open, for 6 seconds in one combo at most.
- A garib taken in a combo adds 25 and keeps the combo open.
- The same trick raises the number of tricks twice in one combo. After that it adds only its value.
- A trick is worth less each time a player uses it in a run: 100, 80, 60, 40, 25, then 15 percent.

### Falls

A fall loses the open combo and empties the special meter. The glove is held for a moment. A fall is:

- a hurt or a death
- a touch of the ground too soon after a trick in the air: 3 frames after a double jump, 5 after an air slap. A fist
  slam is the safe way down.

### The special meter

Paid combos fill the meter under the score: 8000 points fill it. A full meter is lit. While it is lit:

- the glove runs 15 percent faster and jumps 12 percent higher, and the ball glows gold
- three orders of moves in one combo are special tricks

| Special trick | Value | Moves, one after another |
| --- | --- | --- |
| COMET | 1500 | cartwheel, double jump, fist slam |
| METEOR | 2000 | dribble, lob, double jump, fist slam |
| ORBIT | 2500 | ball spell, lob, cartwheel, double jump, fist slam |

The meter runs down while no combo is open. A lit meter goes out below 40 percent.

## The modes

The host picks the mode with the option `MODE`.

| Mode | What |
| --- | --- |
| `GOALS` | Each level has up to 8 goals. The session keeps the goals reached, for every player |
| `SCORE RUN` | The highest score of the run wins |
| `TURF` | The level is cut into squares of 300 units. A paid combo takes the squares its tricks were done in, when it is worth more than the combo that holds them. The garibs in a square take the holder's color. The most squares win |
| `SPELL OUT` | Players take turns of one combo. The others watch. After each round, the lowest score gets a letter of the word. A player with the whole word is out. The last player in wins |
| `FREE PLAY` | No clock and no goals |

### The goals

| Goal | What |
| --- | --- |
| `SCORE` | a run of 8000 points |
| `HIGH SCORE` | a run of 20000 points |
| `TOP SCORE` | a run of 45000 points |
| `COMBO` | one combo of 6000 points |
| `LETTERS` | the garibs that carry G, L, O, V and E, all in one run. They are green |
| `SECRET GARIB` | the level's highest garib. It is blue |
| `KNOCKOUTS` | 5 enemies knocked out, or all of them in a level with fewer |
| `SPECIAL TRICK` | one special trick |

A level with fewer than 6 garibs has no letters. A level without enemies has no knockouts. The board shows the goals
before and after each run, with `*` for a goal reached.

## Options

| Option | Values | Default |
| --- | --- | --- |
| `MODE` | `GOALS`, `SCORE RUN`, `TURF`, `SPELL OUT`, `FREE PLAY` | `GOALS` |
| `RUN TIME` | 1 to 5 minutes | 2 |
| `WORD` | `BALL`, `GLOVE`, `CRYSTAL`: the word of `SPELL OUT` | `GLOVE` |

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name, its start level and `bosses=off`. It names no level of its own |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `tests/rig.c` | A test program: it plays the real game with the script and reads a tape |
| `tests/*.tape` | The tapes: each player's buttons frame by frame, and what the script must hold then |
| `tests/run.sh` | Builds the rig against the game's checkout and plays every tape |
| `docs/gaps.md` | What the script calls could not do for this mod |

## How it is tested

```sh
export GLOVER_ROM=/path/to/your/rom.z64
sh tools/game.sh
make -C game/g64coopdx/weemitt/bruteforce BITS=64
sh packs/trick-run/tests/run.sh
```

The rig runs a host and up to 4 players in one process, over a network that delays and loses messages. Each tape
ends with a check that the script never stopped, that no machine saw a desync, and that every hash check matched.
