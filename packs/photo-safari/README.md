# Photo Safari

A ride on a set path through a level, with a camera and a roll of film. The players take pictures of the level's
creatures. A report scores the best picture of each kind, and an album keeps the best scores for the session. The
album opens more courses and three items.

The mode plays from the menu to the album. "State" below says what is tested and what is weak.

## How it plays

- Every level starts with a menu: six courses and the album. A course is one of the game's levels. R and L move the
  choice, and A takes it. An open course shows its record: the best ride's score.
- A chosen course in another level moves every player there. A chosen course starts a ride. The path follows the
  level's garibs, in the air above them. Each player has a seat on it, one behind the other.
- On the ride a player is a prop: the other players see an object in the seat.
- The view is first person. C-left, C-right and the mouse look around. Z turns every player's view to look ahead
  along the path.
- A held stick up (or D-pad up) raises the camera: a frame shows. A takes a picture while the camera is up. The
  picture's subject and score show for a moment.
- A roll has 24 pictures (the option FILM). The ride lasts 100 seconds (the option RIDE TIME).
- At the ride's end, a report shows the best picture of each kind: SIZE, POSE, CENTER and SAME KIND. Its last page
  has the ride's score.
- The album keeps the best score of each kind. Kinds in the album open courses. The album's score opens the items.
- Items: BAIT (B throws it, creatures come and feed), POPPER (B throws it, creatures jump and run, and hidden ones
  come out), WHISTLE (L, creatures dance). R changes the thrown item.
- The dark glove shows once in a ride's last third, to players who have whistled.

## A picture's score

| Part | Points |
| --- | --- |
| SIZE | 90000 divided by the distance, in tens, 1000 at most |
| POSE | idle 200, curious 300, running 400, feeding 500, dancing 700, jumping 1000; the dark glove 2000 |
| CENTER | size plus pose count twice when the subject is in the middle of the frame |
| SAME KIND | 150 for each other creature of the kind in the frame, 450 at most |

The subject is the creature nearest the frame's middle.

## How the script knows where a player looks

No call reads a player's view. In first person, the view's direction is each machine's own, and the game gets it
only through the stick: a held stick walks the glove where the view looks. The script puts each glove back on the
path in every frame. The step a glove took since then is the view's direction. So the camera is up only while the
stick is held up.

A plain glove that the script holds in the air does not work for this. It falls at 15 units a frame, and after a
while it stops answering the stick: in a run of Atlantis 1 its step fell to 0.4 units. A prop's glove
(`game.disguise`) is a ghost. It sinks 8 units a frame, steps 6.4 units with the stick held, and can't die. So the
ride makes every player a prop.

Probes in the real game (tests/probes) gave these numbers:

- A glove on the ground steps 5.1 units a frame with the stick held up.
- The step's direction turns with C-right, as the view does.
- In first person, `game.buttons` shows A, B, Z, L and R. It never shows the D-pad, C-left or C-right.
- `game.move_enemy` in every frame moves a creature smoothly.
- The screen drops text past a count of characters. A board of 8 long lines leaves no room for the legend.
- A player's own prop doesn't show in their first-person view.
- `game.view("no_hud")` hides the game's own counts and keeps the script's texts.

## Gaps in the game's calls

Each one cost a workaround, or a part of the design. The game is g64coopdx v0.19.0.

1. **No call reads a player's view direction.** The stick workaround above stands in. A call that gives the view's
   yaw and pitch would give the camera its own button. Another mod's thread is making this call.
2. **No call reads the stick.** `game.buttons` gives buttons only.
3. **No call turns one player's view.** The view doesn't follow the path's turns. The Z button stands in: the script
   turns first person off for one frame, and every player's view starts again where the game's own camera looks.
   One player's press turns every player's view.
4. **The view's pitch is unknown.** The mouse tilts the Steady view. The score takes the view as level.
5. **No call tells what is in a player's sight.** The script uses `game.ground` between the eye and the subject.
   Walls don't hide a subject.
6. **A creature's facing and action can't be read or set.** POSE comes from what the script makes a creature do.
7. **No call draws an object of the script's own.** Bait is one of the game's pick-ups, and a flying item has no
   picture.
8. **Nothing lasts after the session.** The album and the records are in the session's values and are empty in the
   next session.
9. **No call moves the players to a level by itself.** `game.pod_next` does, but the host takes it only while a pod
   race is on. The script calls `game.pod(true)` in the same frames. The race never starts: the players leave first.
10. **No call holds a glove in the air.** A glove that the script places every frame falls, and then stops answering
    the stick. The prop's ghost glove stands in. Its side effects: A also raises the prop that the other players
    see, and Z would turn it.
11. **In first person the D-pad and C-left and C-right never reach `game.buttons`.** The menu uses R and L.
12. **No sound call.** The camera has no shutter sound.
13. **The path is made from the garibs' places.** A script can't read the level's walls, so a path may pass through
    one. A level's own path would need a level file or numbers written by hand.
14. **The test engine has no first-person stick.** The window program turns the stick to the view on each machine.
    The test engine doesn't, so the two-player test can't check where a camera points. `game.log` prints nothing
    there: the test counts the script's log lines through its own lines.

## Files

| File | What |
| --- | --- |
| `pack.txt`, `about.txt` | The pack's name and its line on the MODS page |
| `script.lua` | The mode |
| `tests/safari.c`, `tests/run.sh` | The two-player test in the game's test engine, on Linux and under Wine |
| `tests/make-test-pack.sh` | Makes a test copy: a short ride, every item and course open, debug lines in the log |
| `tests/window.sh` | Plays a pack in the Linux window program on a virtual display, and takes pictures |
| `tests/run.ps1` | The same in the Windows game |
| `tests/probes/` | The probe scripts behind the numbers above. Put one in a folder as `script.lua` with a `pack.txt` |

## State

`sh packs/photo-safari/tests/run.sh` with `GLOVER_ROM` passes on Linux and under Wine, with equal output. It plays
two players over a network that loses messages:

- Two rides in Atlantis 1 with pictures by both players, bait, a popper and the whistle. Creatures come, feed and
  dance. The dark glove shows.
- The report, the album's values in the session, the album's page and the way back to the menu.
- The move to Carnival with the album kept, and a ride there.
- The pack as it is: a closed course moves no one, and no item is open.
- 0 desyncs and 0 hash mismatches.

Seen in the Linux window program (v0.19.0) with the ROM, one player:

- The menu, the countdown, the ride, the camera's frame, pictures with scores, bait, the report's pages and the
  menu after it, in Atlantis 1.
- A ride along the path in each of the six courses (levels 10, 15, 20, 25, 30 and 35), and Z in Carnival.

`sh tools/check.sh` with `GLOVER_ROM` passes.

Not tested:

- The Windows window program since the ride became a prop's ride. An earlier version ran there.
- A popper that makes a creature jump: in the test no creature was near enough.
- More than two players, and a player who joins during a ride.
- A whole ride of 100 seconds by hand, with a controller.

Known weak points:

- The view doesn't turn with the path (gap 3). With a controller the player turns with C-left and C-right or Z. With
  the mouse it is easy.
- A path can pass through a wall or a floor (gap 13).
- The level's own enemies don't see a prop's glove. They stay where the level put them.

## New strings

`PHOTO SAFARI`, `ATLANTIS`, `CARNIVAL`, `PIRATES`, `PREHISTORIC`, `FORTRESS`, `SPACE`, `KINDS`, `ALBUM`, `SCORE`,
`ITEMS`, `BAIT`, `POPPER`, `WHISTLE`, `REPORT`, `SIZE`, `POSE`, `CENTER`, `SAME KIND`, `NEW BEST`, `NEW COURSE`,
`NEW ITEM`, `NEW RECORD`, `RIDE`, `AHEAD`, `FILM`, `RIDE TIME`, `CURIOUS`, `FEEDING`, `RUNNING`, `DANCING`,
`JUMPING`, `DARK GLOVE`, the legend's `NEXT`, `OK`, `BACK`, `CAMERA`, `PICTURE`, `THROW`, `ITEM`, `LOOK`, and the
creatures' names as the level editor lists them.
