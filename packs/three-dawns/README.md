# Three Dawns

A mod for g64coopdx: a pack of a script alone. It is a time-loop adventure for 1 to 16 players.

The sky falls after three days. The players win four crystals, climb the tower on the last night and beat what
waits there. One loop is too short for all of it. A return to the first dawn starts the three days again. It takes
the garibs the players carry and the loop's own progress. It keeps the crystals, the charms and the bank.

## Play it

`MODS`, `THREE DAWNS`, `PLAY`, or choose it on `PACK` in `HOST GAME`. It starts in the hub, which is the town.

- **The clock** is at the bottom of the screen: the day or night, the hour, and a bar of the three days. A day
  lasts 6 minutes. The clock runs in every level.
- **Hold L** for the menu and the notes. The D-pad moves, A chooses.

| Row | What it does |
| --- | --- |
| `DAWN` | Chosen twice: back to the first dawn, in the town |
| `TIME: NORMAL`, `TIME: SLOW` | Slow time runs at half speed |
| `SKIP` | To the next dawn or dusk. Not on the last night |
| `CHARM` | Wears the next charm the players hold. One charm at a time, for everyone |
| `BANK` | In the town: puts the carried garibs in the bank |
| `GO` and a region | In the town: to the region's path. `*` marks a crystal held |
| `LANTERN` | In the town, with the lantern: gives the charm CALM |
| `TOWER` | In the town, on the last night, with enough crystals |
| `TOWN` | Outside the town: back to the town |

## The regions

A region is a path and a lair. The path is the world's first level. Its end leads to the lair, the world's boss.
The lair's end gives the crystal and leads back to the town.

| Region | Path | Lair |
| --- | --- | --- |
| Atlantis | Atlantis 1 | Atlantis boss |
| Carnival | Carnival 1 | Carnival boss |
| Pirates | Pirates 1 | Pirates boss |
| Prehistoric | Prehistoric 1 | Prehistoric boss |

A path walked in this loop stays walked until the next return: `GO` then leads straight to the lair. A crystal is
kept for good.

## Day and night

- At night the town and the paths are in fog.
- At night a stalker hunts on a path. Its touch hurts. It is stronger each night.
- On the last night the ground shakes, and the screen counts the play time that is left.
- When the three days run out, the sky falls: the screen goes black and the loop starts again. This counts as a
  fall.

## The notes

Each note names a place and a half day. It gives a charm, which is kept.

| When | Where | What | Charm | What the charm does |
| --- | --- | --- | --- | --- |
| Night 1 | Atlantis 1 | Take the blue garib | SWIFT | A faster glove |
| Day 2 | Carnival 1 | Beat the prowler, an extra enemy | LEAP | A higher jump |
| Day 3 | Pirates 1 | Reach a checkpoint | MIGHT | More power in the ball |
| Any time | Town | 60 garibs in the bank | LUCK | A garib counts twice |
| Night 2 | Prehistoric 1 | Take the blue garib, then choose `LANTERN` in the town in the same loop | CALM | No stalker |

The blue garib and the prowler are in the middle of the level, counted from its start. They are there only in
their half day.

## The tower

On the last night, with the crystals the host's option asks for, `TOWER` shows in the town. Choosing it stops the
clock and leads to the tower, the Fortress of Fear's boss. Its end wins the game: the screen shows `NEW DAY`.
`DAWN` after that starts a new loop with everything kept.

## Options

| Option | Default | Range |
| --- | --- | --- |
| `DAY LENGTH` | 6 minutes | 2 to 18 |
| `CRYSTALS` | 4 | 1 to 4, the crystals the tower asks for |
| `NIGHT STALKER` | ON | OFF, ON |

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name and its start level, the hub |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `docs/design.md` | How the mod is made, and what the game lacked |
| `tests/three_dawns_test.c` | The test: the pack in the real game with two players |
| `tests/build.sh` | Builds the test against the game's engine |

## How it is tested

`sh tools/check.sh` reads the pack as the game does.

The test needs the ROM and a Linux machine with a C compiler. It follows the game's own `tests/rom/mods.c`: a host
and two players in one process, over a network that delays and loses messages.

```sh
sh tools/game.sh
make -C game/g64coopdx/weemitt/bruteforce BITS=64
sh packs/three-dawns/tests/build.sh "$PWD/game/g64coopdx" build/three_dawns_test
build/three_dawns_test "$GLOVER_ROM" packs/three-dawns/script.lua
```

It checks the clock, the menu, each way to travel, a path's and a lair's end, slow and skipped time, the bank, the
return, each note, the stalker, the tower, the fall, and that both machines keep the same game: 0 desyncs and 0
hash mismatches.

The test has run on Linux only. Nobody has played the mod in the window yet: the screen's layout, the fog and the
black screen of a move are untested by eye. The test ends the levels with the game's test exits. No boss was
beaten in a test.
