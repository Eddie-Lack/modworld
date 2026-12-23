# Cursed Gloves: design, findings and next steps

This page is the hand-over note of the work so far. The script is a first full draft. It has not run in the game
yet: the pack check, the test and a look in the window are all still to do.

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
| Attacks | A slap (20 of 100 points), a slam's landing (40, every glove near), a thrown or slapped ball (30 to 70 by its form) |
| A body | A dark copy of the glove where it went out (`game.clone`). Its player watches the others (`game.watch`) |
| The search | L at a body. The first search names the body and its role on the board. The searcher sees the cause and the time |
| The investigator's lead | The seer's search of a body under 2 minutes old sets a trace: the distance to the glove that did it, for 60 s |
| Credits | Charms. The cursed start with 2, the seer with 1 |
| The shop | The pouch: L away from a body. D-Left and D-Right pick, A takes, B closes. The glove stands still while it is open |
| The growing timer | Option `ROUND TIME` (4 min) plus option `TIME PER OUT` (30 s) for each glove out |
| The reputation cost | Trust, 0 to 100. Harm to the own side costs trust. Trust is the percent of harm a glove does, 40 at least |
| The win | Cursed: no true glove and no seer left. True: no cursed glove left, or the time is up |

The pouch of the cursed: VENOM (2, the next slap puts its glove out), HEX (1, bursts after 20 s where it was laid),
VANISH (1, the game's vanish spell for 15 s), FROG (1, the nearest glove is a frog for 10 s), RADAR (1, the distance
to the nearest glove of the other side every 15 s), ARMOR (1, 70 percent of other gloves' harm).

The seer's pouch: WELL (1, gives back 150 points to gloves that stand at it), UNHEX (1, removes the hexes near),
RADAR, ARMOR.

## How the script uses the game

- **Private text.** `game.show(p, ...)` is each player's own two rows: the role, the points, the trust, and what the
  player carries. It costs none of the 32 HUD items. `game.hud_text(p, ...)` is used only for the role in large
  letters and for a search's result.
- **Public text.** `game.board` has the round, the time, the seer, and the bodies found.
- **Harm.** The script keeps its own 100 points. `before_hurt` stops the level's own hurts and counts them as
  points. `before_death` stops every death but a fall. `on_action` tells of slaps, slams and throws.
- **A body.** `game.set_out` takes the player's input. `game.clone(p, p, 1)` leaves a dark glove. `game.watch` shows
  the player the others. A watcher's own glove is not drawn on any machine, so the clone is what the others see.
- **A fall.** `on_death` puts the glove out. When it is back at its checkpoint, the script places it at its last
  place on the ground, and the body lies there.
- **Trust from level to level.** The session's values 0 to 3 hold a byte for each player: the trust the player lacks.

## Gaps found in the game's calls

These are the stress test's findings so far. None stopped the draft.

1. **No computer players for a script's mode.** The original needs several players. The game's only bots belong to
   Basketball and Glod. A round needs two windows or more players.
2. **No player's name in a private text.** `{N}` shows a name on the board only. `game.show` and `game.hud_text`
   cannot name a player, so the script writes `P3` for the third player of the list.
3. **Nothing in the world for one viewer alone.** Lines, ball colors and name tags are the same for every player. The
   cursed cannot see a mark over each other, and a radar cannot mark places. Both are distances in text here.
4. **No object a script can leave in the world.** A hex, a well and a body have no model of their own. The body uses
   a clone. The hex and the well have no picture at all.
5. **No facing of a glove.** A slap hits the nearest glove in reach, on any side of the slapper.
6. **No sound call.** A hit, a hex's count and a round's end are silent.
7. **No chat rule.** In the original, players who are out cannot talk to those in play. A script cannot limit chat.
8. **32 HUD items for all screens together.** With 16 players a private panel of a few lines each does not fit. The
   pouch is one row of `game.show` for that reason.
9. **`game.show` is 60 characters in all.** Two rows of status are tight.

## What is not verified

- Whether B without the ball gives the action `"slap"`, and how far a slap should reach.
- Whether a clone of a glove that is out and watched is drawn, and whether it looks like a body.
- Where `game.show`, the board and the HUD texts sit on the screen together.
- The numbers: reach, harm, times. They are first guesses.

## Next steps

1. Run `sh tools/check.sh` and fix what the pack tool says.
2. Write `tests/round.c` after the game's `tests/rom/hide.c`: a host and six players in one process over a lossy
   network, with lines added to the script's end that place gloves and copy the state out. The plan:
   - Round 1: a slap takes 20 points. The cursed buys VENOM in the pouch, and the next slap puts a true glove out. The
     body lies, its player watches, the time grows. The seer searches the body: found on every machine, trace set.
     `game.kill` of a true glove gives a body with the cause FALL. A HEX from the pouch puts a third glove out. A
     player who joins late has no role. The cursed win, and the board names the roles.
   - Round 2: a true glove slaps a true glove, loses trust, and the session's value holds it. The time runs out, and
     the true gloves win.
   - No desync and no hash mismatch on any machine.
   - The test spreads the gloves over places that `game.ground` finds, because every glove starts at the same place.
3. Add `tests/run.sh` that builds the test against `game/` and runs it with `GLOVER_ROM`, on Linux and under Wine.
4. Play it in the window with two machines and look at the three open points above.
5. List every string of the script in the pull request, with the gaps.
