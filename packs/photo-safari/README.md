# Photo Safari

A ride on a set path through a level, with a camera and a roll of film. The players take pictures of the level's
creatures. A report scores the best picture of each kind, and an album keeps the best scores for the session. The
album opens more courses and three items.

The mode plays from the menu to the album. "State" below says what is tested and what is weak.

The mod needs the game's calls `game.camera` and `game.stick`. They are in Glovebox-360's pull request 21, after
v0.19.0. `GAME` must name a commit that has them.

## How it plays

- Every level starts with a menu: six courses and the album. A course is one of the game's levels. R and L move the
  choice, and A takes it. An open course shows its record: the best ride's score.
- A chosen course in another level moves every player there. A chosen course starts a ride. The path follows the
  level's garibs, in the air above them. Each player has a seat on it, one behind the other.
- The camera rides on the path and turns with it. The stick turns and tilts it. C-down looks ahead again.
- Z raises the viewfinder: a frame shows, and the stick turns the camera slower. A takes a picture while the
  viewfinder is up. The picture's subject and score show for a moment.
- On the ride a player is a prop under the camera: the other players see an object in the seat.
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

## The camera

The script holds each player's camera with `game.camera` and reads the stick with `game.stick`. Both calls came to
the game after v0.19.0, for the golf mod. The view's direction is the script's own, so the score knows the
camera's turn and tilt exactly, and every machine has the same.

The first version had neither call. It used the first-person view and read the glove's step with the stick held
up. Its view didn't turn with the path. `tests/probes` has the probe scripts from that version.

Facts from probes in the real game:

- A plain glove that a script holds in the air falls at 15 units a frame, and after a while it stops answering the
  stick. A prop's glove (`game.disguise`) is a ghost: it sinks 8 units a frame and can't die. So the ride makes
  every player a prop, 35 units under the camera.
- In first person, `game.buttons` never shows the D-pad, C-left or C-right. In the window program the D-pad never
  reaches a script.
- `game.move_enemy` in every frame moves a creature smoothly.
- The screen drops text past a count of characters. A board of 8 long lines leaves no room for the legend.
- `game.view("no_hud")` hides the game's own counts and keeps the script's texts.

## Gaps in the game's calls

Each one cost a workaround, or a part of the design.

1. **The camera's field of view is the game's own.** A script can't zoom the viewfinder.
2. **No call tells what is in a player's sight.** The script uses `game.ground` between the eye and the subject.
   Walls don't hide a subject.
3. **A creature's facing and action can't be read or set.** POSE comes from what the script makes a creature do.
4. **No call draws an object of the script's own.** Bait is one of the game's pick-ups, and a flying item has no
   picture.
5. **Nothing lasts after the session.** The album and the records are in the session's values and are empty in the
   next session.
6. **No call moves the players to a level by itself.** `game.pod_next` does, but the host takes it only while a pod
   race is on. The script calls `game.pod(true)` in the same frames. The race never starts: the players leave first.
7. **No call takes a glove out of play.** The prop's ghost glove stands in.
8. **No sound call.** The camera has no shutter sound.
9. **The path is made from the garibs' places.** A script can't read the level's walls, so a path may pass through
   one. A level's own path would need a level file or numbers written by hand.
10. **The mouse doesn't turn a camera that a script holds.** Only the stick does.
11. **`game.log` prints nothing in the test engine.** The test counts the script's log lines through its own lines.

Gaps of v0.19.0 that the new calls closed: no call read or turned a player's view, and no call read the stick.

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
  dance. The dark glove shows. A player's stick turns that player's camera alone.
- The report, the album's values in the session, the album's page and the way back to the menu.
- The move to Carnival with the album kept, and a ride there.
- The pack as it is: a closed course moves no one, and no item is open.
- 0 desyncs and 0 hash mismatches.

Seen in the Linux window program with the ROM, one player:

- The menu, the countdown, the ride, the viewfinder, pictures with scores, the report's pages and the menu after
  it.
- A ride in Atlantis 1, Carnival 1 and Prehistoric 1 with the script's camera: it turns with the path, and the
  stick turns and tilts it.

`sh tools/check.sh` with `GLOVER_ROM` passes.

Not tested:

- The Windows window program. The first version ran there.
- A popper that makes a creature jump: in the test no creature was near enough.
- More than two players, and a player who joins during a ride.
- A whole ride of 100 seconds by hand, with a controller.

Known weak points:

- A path can pass through a wall or a floor (gap 9).
- The level's own enemies don't see a prop's glove. They stay where the level put them.

## New strings

`PHOTO SAFARI`, `ATLANTIS`, `CARNIVAL`, `PIRATES`, `PREHISTORIC`, `FORTRESS`, `SPACE`, `KINDS`, `ALBUM`, `SCORE`,
`ITEMS`, `BAIT`, `POPPER`, `WHISTLE`, `REPORT`, `SIZE`, `POSE`, `CENTER`, `SAME KIND`, `NEW BEST`, `NEW COURSE`,
`NEW ITEM`, `NEW RECORD`, `RIDE`, `AHEAD`, `FILM`, `RIDE TIME`, `CURIOUS`, `FEEDING`, `RUNNING`, `DANCING`,
`JUMPING`, `DARK GLOVE`, the legend's `NEXT`, `OK`, `BACK`, `CAMERA`, `PICTURE`, `THROW`, `ITEM`, and the
creatures' names as the level editor lists them.
