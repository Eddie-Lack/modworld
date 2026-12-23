# Gaps in the game's calls

Found while making this mod on g64coopdx v0.19.0 (the Windows release). Each has what the mod does today.

1. **No call reads where a player looks.** The first-person heading stays on each machine
   (`src/client/firstperson.h`). The game gets only the turned stick. C-left, C-right and the d-pad are taken out
   of the buttons. No call gives the glove's facing either. A shooter needs it. The mod aims along the glove's
   travel, so a shot while walking sideways or back goes the wrong way. Wanted: `game.look(p)`, the yaw and the
   pitch, sent with the input. A smaller step: `game.facing(p)`, the glove's own facing, which is game state.
2. **Pick-up objects are used up.** A level takes 128 pick-ups. One that was removed or taken still counts
   (118 spawn and remove cycles, then `game.spawn_pickup` gives `false`). No call moves a pick-up or makes a taken
   one come back. So pads stay in view while empty, and mines and the garib's drops stop showing after about 110.
   Wanted: free the slot on removal, or `game.move_pickup`.
3. **No call puts a script's own object in the level.** A shot, a blast and a mine have no picture. A hit shows
   as a line between two gloves (`game.line`). Wanted: a marker or effect at a place.
4. **`game.place` stops at walls.** It sets the glove's place, and the game's next step moves the glove there in
   a straight line, where a wall or ceiling stops it. A move across the arena ended 70 percent of the way. The
   mod moves a glove only while it is dying. Wanted: a place that also sets the glove's last place.
5. **A script error stops the Windows program's log, with no line that says why.** `error("x")` in `on_frame`, or
   `game.hud_box` with a place that is not a whole number, ended the log at once. docs/scripts.md says the game
   goes on and logs `script: on_frame failed`. Check whether the program hangs.
6. **No call moves everyone to another level** outside Glod. `game.pod_next` gave `true` and did nothing. A
   rotation of arenas between matches isn't possible.
7. **The HUD holds 32 items for all screens together.** With 5 players or more there is no room for a radar.
   There is no call for a sound, for a glove's color (teams), or for a text at a place in the level.
8. **A new player is held at the level's start for about 60 frames.** A glove placed in that time is pulled
   back. `game.dying` and `game.big_glove` hint at it, but no call says the opening is over.
9. **modworld's tools don't run on Windows.** The folder `game/` and the file `GAME` have the same name there.
   With Git's line ending change on, `pack.txt` gets carriage returns and the game refuses it.
10. **`G64_TEST_SHOTS` splits at the first colon.** A Windows path with a drive letter breaks it.
