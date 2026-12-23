# Three Dawns

A mod for g64coopdx: a pack of a script alone. It is a time-loop adventure for 1 to 16 players.
It needs g64coopdx v0.19.0 or later. An older game refuses to start it.

The sky falls after three days. The players win four crystals, climb the tower on the last night and beat what
waits there. One loop is too short for all of it. A return to the first dawn starts the three days again. It takes
the garibs the players carry and the loop's own progress. It keeps the crystals, the charms and the bank.

## Play it

`MODS`, `THREE DAWNS`, `PLAY`, or choose it on `PACK` in `HOST GAME`. It starts in the hub, which is the town.

- **The clock** is at the bottom of the screen: the day or night, the hour, and a bar of the three days with a mark
  at each dawn and dusk. A day lasts 6 minutes. The clock runs in every level.
- **L** opens the menu and closes it. C-up and C-down move, A chooses, B goes back. The glove stands still while its
  menu is open. One player's menu is open at a time.

| Row | What it does |
| --- | --- |
| `DAWN` | Chosen twice: back to the first dawn, in the town |
| `TIME: NORMAL`, `TIME: SLOW` | Slow time runs at a third of the speed |
| `SKIP` | To the next dawn or dusk. Not on the last night |
| `CHARM` | Wears the next charm the players hold. One charm at a time, for everyone |
| `NOTES` | Shows the notes |
| `BANK` | In the town: puts the carried garibs in the bank |
| `GO` and a region | In the town: to the region's path. `*` marks a crystal held |
| `LANTERN` | In the town, with the lantern: gives the charm CALM |
| `TOWER` | In the town, in the last 6 hours, with enough crystals |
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

- At night the town and the paths are in a dark fog.
- At night a stalker hunts on a path. Its touch hurts. It is stronger each night.
- In the last 6 hours the fog is red everywhere, the ground shakes, and the screen counts the play time that is
  left.
- When the three days run out, the sky falls: the screen goes black and the loop starts again. This counts as a
  fall.

## Against the original

The mod follows a time-loop adventure for the N64. A player who knows it can compare these.

| The original | Three Dawns |
| --- | --- |
| Three days of 18 minutes | Three days of 6 minutes. `DAY LENGTH` 18 gives the original's length |
| Slow time at a third of the speed | The same |
| A skip to the next dawn or dusk | The same |
| A return keeps what the bosses left, the masks and the bank, and takes money and stock | It keeps the crystals, the charms and the bank, and takes the garibs carried and the paths walked |
| The tower opens at midnight of the last night, with 6 hours left | The same |
| The last 6 hours: a count on the screen and tremors | The same |
| A notebook of people with a time and a place | Five notes with a half day and a place |
| A region is a walk to a temple, then the temple and its boss | A region is a path level, then its boss |
| The game is saved at a return | Nothing is saved: the adventure lasts one session |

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

In the last 6 hours, with the crystals the host's option asks for, `TOWER` shows in the town. Choosing it stops the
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

It checks the clock, the menu, the notes, each way to travel, a path's and a lair's end, slow and skipped time, the
bank, the return, each note, the stalker, the tower, the fall, and that both machines keep the same game: 0
desyncs and 0 hash mismatches.

The window program was run on Linux on a virtual screen, with the controller's input from a list, and pictures were
looked at: the clock, the menu, the notes, night in the town and on a path with the stalker, a lair, the last
hours, the sky's fall and a move. The pictures are not in the repository.

What is not tested:

- No boss was beaten. The test ends the levels with the game's test exits. It checks that each lair it enters
  holds the game's own exit of that kind, the one that a beaten boss brings down. A fight played to its end by a
  person is still needed.
- The test and the window program have run on Linux only, not on Windows or under Wine.
