# What the script calls could not do

Trick Run was written against g64coopdx v0.19.0. This page lists what the mod wanted and the script calls did not
give. Each entry says what the mod does in its place. The list is ordered by how much the gap costs the mod.

## Gaps in the game

1. **No sound.** A script can play no sound. A trick, a paid combo, a fall and a goal reached are silent. The mod
   shows text only. A call such as `game.sound(p, name)` with a short list of the game's own effects would close it.

2. **No way to start a level again.** A run ends and the next one starts, but the level stays as the run left it:
   taken garibs and dead enemies stay gone. `game.pod_next` moves every player to a level, but only while a pod race
   runs. The mod picks each run's letters from the garibs that are left, and counts knockouts over all runs of a
   level. A level with fewer than 6 garibs left has no letters until the players leave it and come back. A call that
   starts the level again for everyone, or one that puts the garibs and enemies back, would close it.

3. **No marker of the script's own in the level.** A script can't put an object, a letter or a colored spot at a
   place. Pick-ups depend on the level's banks. The mod uses garibs with a tint for the letters and the secret
   garib, and for a square's holder in Turf. So a letter is always where a garib already is, and a square without
   garibs shows no holder.

4. **The stick, the facing and the speed can't be read.** `game.buttons` gives the buttons and `game.pos` the place.
   There is no stick, no heading and no speed. The mod has no spins and no tricks that depend on a direction.

5. **Only 13 moves are reported, and no state.** `on_action` reports a move's start. A script hears nothing of a
   move's end, of a landing, of a hurt, of the start of a walk on the ball, or of a grab of the ball. The mod finds
   these by reading each frame:
   - a landing: `game.on_ground` changes
   - a hurt: `game.health` drops
   - a walk on the ball: `game.has_ball`, `game.on_ground`, and the glove more than 14 units above the ball
   - how long a cartwheel holds the glove: a number measured in a test (30 frames)
   An `on_hurt(p)` event and a call that gives the glove's current move would replace all four.

6. **The screens share 32 drawn items.** `game.hud_text` and `game.hud_box` share 32 items over every player's
   screen in a level. The mod draws 4 items for each player and 1 for the clock, so it drops the note line with 8
   players, the meter's back with 11, and the meter with 16. A limit for each player would close it.

7. **The board is the same for every player.** `game.board` has 8 lines for the whole level. The mod can't show each
   player their own list. It shows the goals between runs and the ranking in the other modes.

8. **Nothing lasts after the session.** The session's 16 values last from level to level and end with the session.
   They can only be added to. The mod keeps each level's 8 goals as bits in values 0 to 10, three levels to a value.
   It keeps no best scores: a best score would need a value for each level. Goals and scores are gone when the
   session ends.

9. **No name of the level.** `game.level` gives a number. The mod has its own table of names.

10. **A hook can't call most of the game.** `before_hurt` could tell the mod of a hurt at once, but a hook may not
    read a player. The mod does not use hooks.

11. **Some moves are reported under another name, or not at all.** Found in tests of each move:
    - A grab of a ledge from a jump, and the climb up from it, make no call. `on_action` gives `"climb"` only for the
      climb back up after the glove let itself down over an edge. No test found such an edge in Atlantis 1, so
      `LEDGE GRAB` was never started.
    - `"frog_jump"` never came. `game.spell(p, "frog", frames)` gave `true` in 18 levels, and its timer showed, but
      the glove stayed a glove and its jump came as `"jump"`. `FROG LEAP` was never started.
    - B away from the ball (the glove looks for its ball) and B in the air without the ball make no call.
    - A dribble lifts the glove at each bounce: `game.on_ground` goes off and on. For some frames after a catch or a
      pick-up it does the same. The mod takes a glove that has its ball as standing.

12. **`game.place` with the ball in the glove puts the glove somewhere else.** The glove ends between the old place
    and the new one. A test moved a glove that held its ball, and it fell into a pit.

13. **`game.show` has one place on the screen.** Its pane covers the rows 42 to 68 of 240, across the middle. The mod
    wanted the open combo at the bottom, as the original has it. The clock, the score and the meter sit above the
    pane, and the note below it. The pane also covers items that `game.hud_text` and `game.hud_box` draw there.

14. **The ball is far from the glove at a level's start.** In Atlantis 1 it is 686 units away. A script can't bring
    the ball to the glove. The first run of a level starts with the walk to the ball, or with the four tricks that
    need none. `game.to_start` brings the ball along, so the later runs start with it. Before the first run it did
    not: the call changed nothing at frames 1 and 61.

15. **A fall needs more than the game gives.** The original loses a combo on a bad landing. The glove has no bad
    landing: every move ends on its feet. The mod's falls are a hurt, a death, and a landing in the first frames
    after a trick in the air, which flat ground does not allow. A combo is hard to lose.

## Things found in modworld

- **`tools/game.sh` fails in a checkout on Windows.** It makes the folder `game` next to the file `GAME`. On a file
  system that ignores case these are one name, and `mkdir` fails. The mod was built and tested with the game's
  checkout outside the repository, and `tests/run.sh` takes the game's folder as its first argument.
- **The test tools need Linux.** The game's test engine builds with GCC under Linux. The tapes were played under WSL,
  then in a cloud container, where the rig also runs as a Windows program under Wine.
- **`tools/run.sh` starts in level 0.** It passes no start level, and the pack's `start=10` does not apply to
  `--host`. `sh tools/run.sh packs/trick-run --start-level 10` starts in Atlantis 1.
