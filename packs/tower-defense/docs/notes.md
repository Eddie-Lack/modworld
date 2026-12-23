# Tower Defense: design notes

These notes are for whoever continues the mod. Nothing here is final. The script is not written yet.

## The goal

A co-op tower defense that plays as the custom tower defense maps of older strategy games do, the kind where each
tower and each wave has an element. A player will compare it with such a map side by side. So the rules, the pacing
and the ways to win and lose must match. It must be clearly different from Swarm, the game's wave survival mode: in
Swarm the gloves fight. Here the gloves only build.

The game is g64coopdx at the commit in `GAME` (v0.19.0). Use no names, numbers, art or code from another game.

## How the original plays

From public descriptions and common knowledge of the genre. One fact was checked on the web: interest is 2 percent of
unspent gold every 15 seconds, and a leaked creep starts the path again.

- Creeps walk one fixed path in waves. A wave is many creeps of one kind, sent one after another.
- A kill pays gold to the player whose tower made it. Gold buys towers, upgrades them, and comes back in part on a
  sale.
- Unspent gold earns interest on a timer. Saving and spending are a real choice.
- The team shares one count of lives. A creep that reaches the end takes a life and walks the path again.
- Every few waves the team picks an element. The pick unlocks or strengthens towers of that element. A boss comes
  with the pick.
- Elements form a circle. A tower's element does double damage to the element it beats and half to the one that
  beats it.
- Some waves have a trait: fast, tough, or healing. Each calls for other towers.
- The team wins when the last wave is beaten, and loses when the lives are gone.

## The plan for this mod

Own names and own numbers, set in Glover's world. "Not full length" is fine: about 20 waves by default.

- **Players are builders.** `game.disguise(p, k)` turns each glove into a prop. A disguised glove is a ghost: nothing
  hurts it, it touches nothing, it cannot slap or jump, and it does not fall. That keeps gloves from killing creeps,
  which matters for the enemy pool below. The basic props every level has are a signpost, two buttons, a lift and a
  box.
- **Buttons.** In a disguise the stick walks, A and B raise and lower the prop, Z turns it, and three C buttons move
  the camera. L, R and C-up are free. Plan: R steps through the tower kinds, C-up builds here or upgrades the tower
  here, L held for a second sells. `game.buttons(p)` reads them. `game.legend` shows them.
- **Creeps** are the level's plain enemies from a pool (see the findings). The script walks each one along a list of
  path points with `game.move_enemy` every frame. Each creep's health, speed, element and bounty are the script's
  own numbers.
- **Towers** are pick-ups placed with `game.spawn_pickup`. A ghost takes no pick-up, so a tower stays. Each tower
  has a kind, a level, a range, a rate and an owner in the script. A tower shoots by the script alone: the nearest
  creep in range loses health.
- **Tower kinds**, first idea: a fast single shot, a slow splash, a slowing one, and one tower for each element.
  Three levels each.
- **Elements**, first idea: a circle of four with own names. Each wave's creeps have one element or none.
- **Income.** Gold for a kill goes to the tower's owner. Interest every 15 seconds on unspent gold. A bonus for
  every player at a wave's end.
- **Element picks** after waves 5, 10 and 15, with a boss wave. A boss is one creep with much health.
- **Traits** by wave: fast, tough, and healing.
- **Lives** are shared, 30 by default. A creep at the end takes one and starts again at the first point.
- **Options** for the host with `game.option`: lives, the number of waves, the time between waves, the difficulty.
- **The screen.** `game.board` (8 lines, every player) for lives, the wave, its kind and the time to the next.
  `game.show(p, ...)` for each player's own gold and the tower under them, because the HUD holds only 32 items for
  all screens together. `game.legend` for the buttons. All text is labels and numbers only.
- **Hit feedback** with the calls there are: a creep that is hit hops a little, because the script sets its place
  every frame. A slowed creep walks slower. A dead creep goes to the pen.

## Findings in the game's code

- **A removed enemy's place is never free again.** `G64ForgeCanAdd` refuses a new enemy when `numberOfEnemies` is 30,
  and nothing lowers that count. `game.remove_enemy` only marks the enemy deleted. A new enemy always gets the next
  number. The level's own enemies count too. So a level takes at most 30 minus its own enemies in a whole game.
  (`weemitt/src/game/g64forge.c`, `forge_add`, `G64ForgeCanAdd`, `G64ScriptRemoveEnemy`.)
- **The way around it: a pool.** Spawn the creeps once, never remove them, and never let them die. A creep that is
  beaten or not yet sent waits in a pen, a place out of sight. `game.move_enemy` brings it back. A wave of more
  creeps than the pool sends a beaten creep again as a later creep of the same wave.
- **A creep that a glove kills is lost for the game.** There is no call that brings a dead enemy back. The disguise
  keeps gloves from killing.
- **`game.move_enemy` moves the enemy's home.** The enemy keeps its offset from its home. With the enemies' own code
  running, a creep wanders around the point the script sets. With `game.enemy_speed("frozen")` it stays exactly on
  the point but may not animate. Try both. Read the creep's true place with `game.enemy(k)`.
- **Plain enemy kinds only**, and only kinds whose model the level has loaded. The plain kinds are listed in
  `enemy_plain` in `g64forge.c`. The probe lists which ones each level takes.
- **Pick-ups** allow 128 at once in a level. The limit counts the list, so a removed pick-up should free its place.
  Not yet tried. There is no call that moves a pick-up.
- **The HUD** (`game.hud_text`, `game.hud_box`) holds 32 items for all players' screens together.
- **The pack's level.** A flat, open level with no enemies of its own is best. Space boss 1 (level 38) with
  `bosses=off` is the level editor's empty canvas. Which enemy and pick-up kinds it has loaded is not known yet. A
  pack's `models.bin` can name retail banks of the ROM by number (`docs/discovery/model-banks.md`), which may bring
  enemy models into a level. A script-only pack may not have a `models.bin`, so that would need a level of its own.

## Gaps in the script calls so far

Each is something a tower defense wants and the calls do not give. They are a result of the stress test.

1. No way to free an enemy's place. Long modes need `remove_enemy` to free it, or `spawn_enemy` to reuse it.
2. No call to kill an enemy with its death, and no health for an enemy. The script keeps health itself and cannot
   show a death.
3. No hook before an enemy is hurt. A script cannot stop a glove from killing an enemy.
4. No drawing in the world: no line or mark between two places, no text over an enemy. A tower's shot and a creep's
   health cannot be shown where they are. `game.line` joins two gloves only. `game.ball_text` follows a ball only.
5. No call to turn an enemy. A creep cannot face the way it walks.
6. No objects of the script's own besides enemies and pick-ups. A tower must borrow a pick-up's look, and the kinds
   depend on the level's banks.
7. No call to move a pick-up.
8. The HUD's 32 items are shared by all screens. Sixteen players cannot each have two items of their own.
9. In a disguise, A and B always raise and lower the prop. A mode cannot use them for its own actions.
10. A script cannot read the stick, only the buttons.

## Next steps

1. Build the runner (`tests/README.md`) and run `tests/probe-level.lua` over levels 10 to 38. Pick the level: few
   own enemies, two or more plain kinds, at least one pick-up kind, flat ground for a path.
2. Try the pool in that level: spawn 20 or more, move them every frame for some minutes, with the enemies frozen and
   not frozen. Check that none dies or falls, and that the two machines agree.
3. Try the disguise with a pick-up tower: the ghost does not take it, and L, R and C-up read.
4. Find path points with `game.ground` around the start.
5. Write the script, then tests of its rules with the runner: income, interest, leaks, lives, a win and a loss.
6. Play it in the window program, alone and with two players.
7. List every string in the pull request, and the gaps above.
