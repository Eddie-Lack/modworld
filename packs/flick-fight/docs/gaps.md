# Gaps in the game's calls

Found while making this mod on g64coopdx v0.19.0. Each has what the mod does today.

1. **No call read where a player looks.** Closed by Glovebox-360 pull request 22: `game.look(p)` gives the yaw
   and the pitch of the first-person view. The mod uses it when the game has it. On v0.19.0 the mod aims along
   the glove's travel, so a shot while walking sideways or back goes the wrong way.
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
11. **Z makes the glove cartwheel.** A script could read Z but not keep it from the game, so every shot moved the
    glove. Closed by the same pull request: `game.input("no_z")`. On v0.19.0 the glove still cartwheels.
12. **`on_action` tells of a slap only when the glove slaps its ball.** A slap at nothing, or at another glove,
    gives no event. The mod reads B with `game.buttons`.
13. **A frame's call may only run so long, and the script can't ask how much is left.** The arena's scan stopped
    the script in four boss arenas (levels 23, 38, 39 and 40). The mod now spreads the work over frames. Wanted: a
    call that gives the work left in this frame.
14. **No call reads the stick.** The mod doesn't need it today. Other mods here do.
15. **`game.ground` gives a height and not what the ground is.** The scan can't tell water or ground that kills
    from safe ground. The mod marks a spawn point as bad when a glove dies there by itself right after it came
    back.
16. **No call sets or turns a player's view.** A glove that comes back looks the way it looked before.
