# Cursed Gloves

A mod for g64coopdx: a hidden-role game for 2 to 16 players, in any of the game's levels. It is a pack of a script
alone. It plays best with five players or more. [docs/notes.md](docs/notes.md) has the design, what the mod found
out about the game's calls, and what is tested.

## The round

- **Ready.** Everyone walks free for the ready time. Nothing harms a glove.
- **Roles.** One glove in every four is CURSED. From five players on, one glove is the SEER. The rest are TRUE. Each
  player sees their own role alone, in the rows at the top of their screen. The cursed see who the other cursed are.
  Everyone sees who the seer is, on the board.
- **Play.** Any glove can harm any glove. A glove has 100 points. A glove at 0 is out, and so is a glove that falls.
- **Bodies.** A glove that is out leaves a body: a dark glove. Its player watches the gloves still in play. A glove
  that stands at a body and presses L searches it. The first search tells everyone whose body it is, which role it
  had and how it went out. The searcher also sees how long ago.
- **The end.** The cursed win when no true glove and no seer is left. The others win when no cursed glove is left, or
  when the time runs out. Each glove that goes out adds time to the round.

## Harm

| Move | How | Points |
| --- | --- | --- |
| Slap | B without the ball. It hits the nearest glove in reach on the side the slapper moved to last | 20 |
| Slam | Z in the air. The landing hits every glove near | 40 |
| Ball | A throw, a lob or a slap of the ball. The ball hits the first glove it passes | 30 to 70 by the ball's form |
| The level | What would take one of the game's three points | 34 |

A glove that carries its ball cannot slap. A fall soon after a hit counts for the glove that hit.

## The pouch

The cursed and the seer carry charms. L away from a body opens the pouch, D-Left and D-Right pick, A takes, B
closes. The glove stands still while the pouch is open. The cursed start with 2 charms and get 1 for every second
true glove out. The cursed glove that puts the seer out gets 1. The seer starts with 1 and gets 1 for each cursed
glove out.

| Item | Whose | Charms | What it does |
| --- | --- | --- | --- |
| VENOM | Cursed | 2 | The next slap puts its glove out |
| HEX | Cursed | 1 | Bursts after 20 seconds where it was laid. Gloves near it see its count for the last 10 |
| VANISH | Cursed | 1 | The game's vanish spell for 15 seconds |
| FROG | Cursed | 1 | The nearest glove is a frog for 10 seconds |
| WELL | Seer | 1 | Gives 150 points back to the gloves that stand at it |
| UNHEX | Seer | 1 | Removes the hexes near |
| RADAR | Both | 1 | The distance to the nearest glove of the other side, new every 15 seconds |
| ARMOR | Both | 1 | The glove takes 70 percent of other gloves' harm |

The seer's search of a body less than 2 minutes old sets a trace: for 60 seconds the seer sees the distance to the
glove that did it.

## Trust

A glove that harms its own side loses trust: 1 for every 5 points of harm, and 15 for a glove put out. Trust is the
percent of harm that the glove does in the next rounds, 40 at least. Each round gives 3 back, and a round without
such harm 5 more. Trust lasts from level to level.

## Options

| Option | Default | Range |
| --- | --- | --- |
| READY TIME | 20 s | 10 to 60 |
| ROUND TIME | 4 min | 2 to 10 |
| TIME PER OUT | 30 s | 0 to 60 |
| ONE CURSED IN | 4 | 3 to 6 |
| SEER FROM | 5 | 3 to 16 |

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name. It names no level: the script plays in the game's own levels |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `docs/notes.md` | The design, the gaps found in the game's calls, and what is tested |
| `tests/round.c` | The test: three rounds with seven players in the real game |
| `tests/round.lua` | The test's lines, which the test puts after the script |
| `tests/run.sh` | Builds and runs the test |

## Test it

```sh
export GLOVER_ROM=/path/to/your/rom.z64
sh packs/cursed-gloves/tests/run.sh
```

The test builds against the game in `game/`. It runs a host and six players in one process over a network that
delays and loses messages, and a seventh player joins during the first round. It runs on Linux, and with MinGW-w64
and Wine as a Windows program too. The two must print the same. The Windows build needs SDL2 for Windows in the
game's checkout (`sh game/g64coopdx/weemitt/tools/build_sdl_mingw.sh x86_64`).
