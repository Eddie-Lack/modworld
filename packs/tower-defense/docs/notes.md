# Tower Defense: notes

These notes say how the mod is built, what was found in the game on the way, and which script calls a tower defense
misses. The game was g64coopdx v0.19.0 when these notes were made. All names and numbers are this mod's own.

## What it is modeled on

The custom tower defense maps of older strategy games, the kind with elements. From public descriptions of the
genre, the mod keeps these rules:

- Creeps walk one fixed path in waves. A wave is many creeps of one kind, sent one after another.
- A kill pays gold to the player whose tower made it. Gold buys towers and upgrades, and comes back in part on a
  sale. Unspent gold earns interest on a timer.
- The team shares one count of lives. A creep at the end takes a life and walks the path again.
- Players pick elements over the game. A pick unlocks or strengthens that element's tower. Bosses come between
  the picks.
- The elements form a circle. A tower does more damage to the element it beats and less to the one that beats it.
- Some waves have a trait: fast, armored, flying, many, or mending.

It differs from Swarm, the game's wave survival mode: there the gloves fight. Here the gloves only build.

## How it is built

- **The level** is Space boss 1 (level 38) with `bosses=off` in `pack.txt`. Without its boss it is flat, wide and
  empty. All six boss arenas have no enemies of their own then. The other five are small.
- **Creeps come from a pool.** A level takes 30 enemies in its whole life (see the findings). The script makes 28
  enemies once and never removes one. An enemy that is not on the path waits in a pen far away. `game.move_enemy`
  puts each creep on its place on the path every frame. Two places stay free for an enemy that the game lost.
- **A creep's health, speed, element, armor and bounty are the script's own values.** The game's enemy is only the
  creep's body.
- **Towers are pick-ups.** `before_pickup` answers false, so no glove takes one. Each tower's kind, level, owner and
  time to its next shot are in the script. A shot is the script's arithmetic. A creep that is hit hops.
- **The path's corners** are marked with one more pick-up kind.
- **The gloves are normal gloves.** The first plan was a disguise as a prop for each builder. That failed (see the
  findings). The script turns harm off with `game.no_hurt` and stops the enemies' own moves with
  `game.enemy_speed("frozen")` while a glove or a ball is within 60 units of a creep. The game decides most kills in the
  enemies' own step, which a frozen enemy skips. `on_enemy_death` catches the rest: the creep leaves the wave and a
  spare enemy joins the pool. A creep still moves, because the script places it.
- **Buttons.** `game.ball_forms(0)` frees R. L is read with `game.buttons`. A press, a release and a hold of L
  tell a build from a sale.
- **The view** is `game.view("bird")` by default. The maps fit that view: about 365 by 275 units show.
- **The screen.** `game.board` holds the lives, the wave and what comes next. `game.show` holds each player's
  tower kind and the tower under the glove. One `game.hud_text` each holds the gold. Two shared `game.hud_box`
  make the bar of the wave's health, in the wave's element's color.
- **The next game** starts through `game.set_scale`, which starts the level and the script again. Session values 0
  and 1 count the games won and lost.
- **Balance** was set with a bot that plays both players through the script's own functions. On `NORMAL` with two
  players it won wave 20 with 10 lives left after about 20 minutes. With the first numbers it lost at wave 17.

## Findings in the game

Each was seen in a running game with the ROM.

1. **A level takes 30 enemies in its whole life.** `numberOfEnemies` never goes down. `game.remove_enemy` does not
   free a place.
2. **A level takes 128 pick-ups in its whole life.** With 128 made and 64 of them removed, the next
   `game.spawn_pickup` fails. So a game has 128 builds less the path's marks, and a sold tower's place does not
   come back. The mod shows the count as `BUILDS`.
3. **A glove that is disguised while its opening still holds its control never walks.** `game.disguise` in the
   first frames of a level leaves the prop without the stick for good. A disguise after frame 110 walks.
   Fixed in v0.20.0.
4. **The camera never follows a disguised glove.** In the window program the picture stays where the glove was
   when it turned into a prop. Seen in levels 10 and 38, hosting alone. The test engine has no camera, so no test
   showed it. A mode with players as props is not playable in a wide level.
   Fixed in v0.20.0.
5. **`game.place` on a glove that holds its ball** lands between the two places for a frame. The mod places the
   glove for three more frames.
6. **`game.move_enemy` moves the enemy's home.** The enemy keeps its offset from it. The script reads the enemy's
   place and moves the home by what is missing.
7. **`game.pod_next` works only in a Glod race.** No other call starts a level again. `game.set_scale` with a
   new value does, as a side effect.
8. **A pack's `start=` did not start the window program in that level** when hosting alone from the command line.
   `--start-level 38` was needed.
9. **The game draws about 180 characters of text a frame** (found by the Three Dawns mod). The board's count of
   games shows only between games for that reason.

## Gaps in the script calls

Each is something a tower defense wants and the calls do not give. They are a result of the stress test.

1. **No way to free an enemy's place.** A long mode needs `remove_enemy` to free it or `spawn_enemy` to reuse it.
   The pool works, but it caps a wave at 28 bodies, by kind, for the whole game.
2. **Pick-ups have the same limit.** A game ends its building after 128 pick-ups, sold or not.
3. **No health for an enemy and no call to kill one with its death.** The script keeps the health. A beaten creep
   vanishes to the pen without the game's death show.
4. **No hook before an enemy is hurt.** A script cannot stop a glove from killing an enemy. Freezing every enemy
   near a glove is the way around it.
5. **No drawing in the world.** No line or mark between two places and no text over an enemy. A tower's shot, its
   range and a creep's health cannot be shown where they are. `game.line` joins two gloves only. `game.ball_text`
   follows a ball only. This is the largest loss for the feel of the mode.
6. **No call to turn an enemy.** A creep does not face the way it walks.
7. **No objects of the script's own besides enemies and pick-ups.** A tower borrows a pick-up's look, and the
   kinds depend on what the level has loaded. Level 38 gives nine pick-up kinds and eleven enemy kinds.
8. **No call to move a pick-up,** and none to turn or size one. An upgraded tower looks like a new one.
9. **The HUD's 32 items are shared by all screens.** Sixteen players cannot each have two items of their own.
10. **Few free buttons for a normal glove.** Only R is free, and only with `game.ball_forms(0)`. L works but
    belongs to the game's camera. In a disguise, A and B always raise and lower the prop.
11. **A script cannot read the stick,** only the buttons. A cursor apart from the glove is not possible.
12. **No call to start the level again or to go to another level** outside a Glod race.
13. **No camera control** besides the view kinds. The top view cannot be set higher for a larger map.
14. **No sound call.** A shot, a leak and a boss are silent.

## What is left

- Play it with two people in the window program on Windows. The tests ran under Wine only.
- More maps and a longer round of waves are numbers in `script.lua`.
