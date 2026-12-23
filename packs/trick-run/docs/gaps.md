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

## Things found in modworld

- **`tools/game.sh` fails in a checkout on Windows.** It makes the folder `game` next to the file `GAME`. On a file
  system that ignores case these are one name, and `mkdir` fails. The mod was built and tested with the game's
  checkout outside the repository, and `tests/run.sh` takes the game's folder as its first argument.
- **The test tools need Linux.** The game's test engine builds with GCC under Linux. The tapes were played under WSL.
