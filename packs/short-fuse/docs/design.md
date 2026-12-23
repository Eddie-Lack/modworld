# Short Fuse: design and findings

Short Fuse follows the battle mode of a bomb game for the N64, which the project thread names. This page says how
each rule is made with the game's script calls at v0.19.0, and what the game lacked. The gaps are a result of this
mod: it was made to find them.

## The rules that were matched

These come from the reference game's manual and public pages. The numbers here are this mod's own.

| The reference game | Short Fuse |
| --- | --- |
| A bomb burns for a few seconds. Its blast is a sphere | The same. 2.5 seconds, radius 60 |
| A bomb in a blast goes off | The same, two frames later |
| Every player can kick, throw and pump from the start | The same |
| A thrown bomb that hits a player stuns them. Fast presses end the stun sooner | The same |
| Items make the blast wider and give more bombs. There are remote bombs, power bombs and a harmful item | `FIRE`, `BOMB`, `REMOTE`, `POWER`, `CURSE`, and also `SPEED` and `HEART` |
| One hit and a player is out. A match is first to 1 to 5 round wins | The same |
| A player who is out comes back as a ghost that bothers the others | They watch a player and can shove them |
| When the time is short, the arena becomes dangerous | Bombs fall from above |
| Team battle | Two teams, last team in. The reference game's gems are not made |
| Arenas with blocks that a blast breaks, with items inside | Not made: see gap 2. Items fall at random places |
| A stunned player can be lifted and thrown | Not made |
| Computer players | The game's hunters with the script's bombs. They can't flee a blast: see gap 14 |

## How it is made

- **A bomb** is one of the game's enemies from a pool of 28 that the script adds when the arena starts: 13 of kind
  44 (a small black ball with a fuse), 3 of kind 49 (a black block with red dots, the big bomb) and 12 of kind 47
  (a yellow dart, a blast's shard). `game.enemy_speed("frozen")` keeps them still, and `game.move_enemy` puts each
  where the script's own physics says, every frame. An enemy that is not in use waits 2500 units under the arena.
- **The physics** of a throw, a bounce, a slide and a fall are the script's. `game.ground` gives the floor.
- **A blast** has no object. Up to six shards fly from its middle to its edge in six frames, the picture shakes
  (`game.view("shake")`), and players near it see a flash (`game.hud_box`).
- **Hits** are the script's. `game.no_hurt` and the hook `before_hurt` stop the game's own, and `game.set_out`
  marks a player who is out.
- **Items** are the game's pick-ups (`game.spawn_pickup`). The hook `before_pickup` stops the game's effect. The
  script sees the touch by distance, removes the pick-up and gives its own effect.
- **Buttons:** `game.input("no_b")` takes B from the game for everyone, and `game.buttons` still reads it. R and L do
  nothing in the game for a glove without its ball.
- **A glove's facing** is the way it last walked, from its place in two frames.
- **A round's start:** the level's opening holds a glove for about 80 frames and undoes a `game.place` before that.
  The script places the gloves from frame 84 and starts the round at frame 110.
- **Rounds:** each round is a new start of a level, which gives a new pool. The wins are in the session's values.
  A script can't start its own level again, so the players go to the lobby and from there to the next arena (gap 11).
- **The arena's edge** is a circle that the script knows: the middle and radius of each arena are in `ARENAS`.
- **Teams** are marked by lines between teammates (`game.line`).
- **A computer glove** is a hunter (`game.hunter`). The game moves it. The script lays a bomb at its place when a
  player is within 75 units, and the hunter then stands for 1.5 seconds.

## What the probe found

- Kinds 43, 44, 47, 49, 51 and 52 can be added in every boss arena. Kind 43 looks different in each world. The
  others look the same everywhere.
- A frozen enemy can be moved every frame, and its touch does not hurt.
- An enemy 3000 units under the level stays alive.
- Pick-up kinds 0 to 6, 13 and 14 can be added in every boss arena.

## Gaps in the game's script calls

Each line is something this mod needed and v0.19.0 did not give, with what the mod does about it.

1. **`tools/game.sh` can't run in a checkout on Windows.** The file `GAME` and the folder `game/` are the same name
   on a file system that ignores case. The tools work inside WSL's own file system.
2. **A script can't add an object of its own.** It can add only the game's enemies and pick-ups. There is no call
   that adds a platform, so the arenas have no blocks. A level of one's own with one's own models would give
   blocks, with Glovebox's tools.
3. **Enemies and pick-ups keep their slot when they are removed.** A level takes 30 enemies and 128 pick-ups in its
   whole life. The mod makes its pool once and never removes from it, and each round is a new level start.
4. **A script can't scale, turn, tint or animate an enemy.** A bomb can't swell as its fuse runs down. It bobs.
5. **A script can't place or park a player's ball.** The basketball and hide-and-seek modes park it in the game's
   own code. Here each glove's ball stays where the level starts. A ball that hits a bomb's enemy kills it. The
   script hears of the death, sets the bomb off and adds a new enemy.
6. **A script can't color a glove.** Teams are marked by lines.
7. **A script can't read a player's stick,** only the buttons and the D-pad. A player who is out can't steer.
8. **A script can't play a sound, and can't show an effect at a place** (a flash, smoke, a ring). A blast is shards,
   a shake and a HUD flash. `game.hud_box` draws in the tips' pane, which has a pattern: a white flash looks gray.
9. **A script can't ask about walls.** `game.ground` gives the floor only. Each arena has a play circle.
10. **Only one `game.view` and one `game.input` at a time, and both are for every player.** The shake can't be
    for the players near a blast alone, and B is taken from everyone.
11. **A script can't start its level again or move the players,** except with `game.pod_next`, which works only
    while a race runs, and only to another level. The mod starts a race for the few frames the move takes, with
    every screen black, and goes through the lobby between rounds.
12. **`start=` in `pack.txt` is not used by `--host`.** `tools/run.sh` hosts in the hub unless `--start-level` is
    given. The script sends a session that starts elsewhere to the lobby. The menu's `PLAY` uses `levels=start`.
13. **A hook does not say which pick-up was touched.** The script finds it by distance.
14. **A script can't steer a hunter or give it a target.** A computer glove can't flee a blast, so no computer
    glove's blast hurts a computer glove.
15. **No event says that an enemy was hit without dying, and no hook stops an enemy's death.**
16. **The enum of enemy kinds in the game's code does not say what a kind looks like in a level.** The kinds here
    were found by pictures.
17. **modworld has no place for a mod's tests that need the game's engine.** `tests/build.sh` builds one against
    the game's checkout, with the sources of the game's own hide test.
18. **`game.place` in the first 80 frames of a level is undone, and nothing tells a script when the opening is
    over.** A glove that holds its ball is pulled aside on its first move. The mod repeats the move.

19. **The D-pad never reaches a script in the window program, and the game draws about 180 characters of text in a
    frame.** The mod three-dawns found both (its docs/design.md, gaps 13 and 14). A player who is out changes the
    watched player with L and R. The legend shows in the lobby and before a round only, and the arena's board
    lists the wins for up to six players.

## What could come next

- Blocks that a blast breaks, in a level of the mod's own.
- Lifting and throwing a stunned glove.
- A computer glove that flees its bomb, once a script can steer a hunter.
- Play beside the reference game to tune the numbers: the fuse, the blast, the throw's reach and the kick's speed.
