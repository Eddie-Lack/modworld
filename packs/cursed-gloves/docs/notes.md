# Cursed Gloves: design, findings and what is tested

## What the mod is

A hidden-role game in the manner of a well-known mode for a sandbox game: a few secret attackers among a larger
group, a public investigator, bodies that are searched for evidence, equipment bought with credits, a timer that
grows with each death, and a cost for harming the own side. Everything here has its own names and numbers.

| Idea | In this mod |
| --- | --- |
| The secret attackers | CURSED gloves, one in every four players (option `ONE CURSED IN`), at least one |
| The investigator | The SEER, from five players on (option `SEER FROM`). Everyone sees who it is |
| Everyone else | TRUE gloves |
| The time before the roles | The ready time (option `READY TIME`, 20 s). Nothing harms a glove |
| Attacks | A slap, a slam's landing, a thrown or slapped ball |
| A body | A dark copy of the glove where it went out (`game.clone`). Its player watches the others (`game.watch`) |
| The search | L at a body. The first search names the body, its role and the cause on the board |
| The investigator's lead | The seer's search of a fresh body sets a trace: the distance to the glove that did it |
| Credits | Charms. The cursed start with 2, the seer with 1 |
| The shop | The pouch: L away from a body |
| The growing timer | Option `ROUND TIME` (4 min) plus option `TIME PER OUT` (30 s) for each glove out |
| The reputation cost | Trust, 0 to 100. Harm to the own side costs trust. Trust is the percent of harm a glove does |
| The win | Cursed: no true glove and no seer left. True: no cursed glove left, or the time is up |

The README has the numbers.

## How the script uses the game

- **Private text.** `game.show(p, ...)` is each player's own two rows: the role and the points, then what the
  player carries and what is near. It costs none of the 32 HUD items. `game.hud_text(p, ...)` is used only for the
  role in large letters and for a search's result.
- **Public text.** `game.board` has the round, the time, the seer, and the bodies found.
- **Harm.** The script keeps its own 100 points. `before_hurt` stops the level's own hurts and counts them as
  points. `before_death` stops every death but a fall. `on_action` tells of slams and of balls thrown or slapped.
  `game.buttons` tells of B, which is the slap.
- **A body.** `game.set_out` takes the player's input. `game.clone(p, p, 1)` leaves a dark glove. `game.watch` shows
  the player the others. A watcher's own glove is not drawn on any machine, so the clone is what the others see.
- **A fall.** `on_death` puts the glove out. When it is back at its checkpoint, the script places it at its last
  place on the ground, and the body lies there.
- **Trust from level to level.** The session's values 0 to 3 hold a byte for each player: the trust the player lacks.

## Gaps found in the game's calls

These are the stress test's findings. None stopped the mod. Each has the way the mod works without the call.

1. **No computer players for a script's mode.** The original needs several players. The game's only bots belong to
   Basketball and Glod. A round needs two players, and five for every role.
2. **No player's name in a private text.** `{N}` shows a name on the board only. `game.show` and `game.hud_text`
   cannot name a player. The script writes `P3` for the third player of the list.
3. **Nothing in the world for one viewer alone.** Lines, ball colors and name tags are the same for every player. The
   cursed cannot see a mark over each other, and a radar cannot mark places. Both are text here.
4. **No object a script can leave in the world.** A hex and a well have no picture. A glove near one sees a row of
   text. The body is a clone, which works well: it keeps the glove's pose.
5. **No facing of a glove.** The script takes the way the glove moved last.
6. **No event for B without the ball.** `on_action` gives `"slap"` only when the glove slaps its ball. The script
   reads `game.buttons`. The glove plays no move of its own for such a slap, so a slap has no picture.
7. **`game.on_ground` is false for a glove that stands on its ball.** The script asks `game.ground` too.
8. **No sound call.** A hit, a hex's count and a round's end are silent.
9. **No chat rule.** In the original, players who are out cannot talk to those in play. A script cannot limit chat.
10. **No way to hide one name tag.** A glove with the vanish spell keeps its name tag. `game.hide_names` hides all.
11. **32 HUD items for all screens together.** With 16 players a private panel of a few lines each does not fit. The
    pouch is one row of `game.show` for that reason.
12. **`game.show` is 60 characters in all,** and a script cannot ask where it sits. Large texts were first drawn
    over it. A cursed glove with three partners and a full second row is cut.
13. **A script cannot read what it shows.** A test reads `G64LuaShown` and `G64HideBoardLine` from C.

## Gaps found in the tools for mods

1. **No test harness for a mod.** The game's tests for its own packs are C programs that link the game. A mod here
   must copy that program's network and its list of source files (`tests/round.c`, `tests/run.sh`). The calls that
   read a script's state (`G64LuaGlobal`, `G64LuaShown`) are in no header.
2. **`tools/run.sh` hosts alone.** A mode that needs two players shows only its waiting text. A look at this mod
   took the game's lobby server and three window programs under Xvfb.
3. **The Windows engine needs SDL2 for Windows,** though the test draws nothing. `tools/game.sh` does not build it.
4. **A script's random numbers start from its text.** Any change to the script deals other roles. A test must read
   the roles and cannot expect them.

## What is tested

`tests/run.sh` plays three rounds in Atlantis 1 with a host, six players and a late joiner, on Linux and as a
Windows program under Wine. Both print the same 25 lines, with 0 desyncs and 0 hash mismatches. It covers the roles
and what each screen shows, the slap, the slam, every item of both pouches, a body, the views of a player who is
out, both kinds of search, the trace, a fall, the late joiner, the three ways a round ends, the charms, and trust
with its session value.

The mod was also played in three window programs under Xvfb, with pictures of each stage: the roles, the pouch with
its legend, a body with its player's view, and a search's result.

## What is not tested

- A ball's hit is not in the test. A lob that took 30 points was seen in a trial run.
- The level's own hurts (`HAZARD`) and a fall that counts for the glove that hit.
- A player who leaves during a round.
- Levels other than Atlantis 1.
- Play by people. The numbers (reach, harm, times, costs) are first values.
