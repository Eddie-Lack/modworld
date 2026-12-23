# Photo Safari

A ride on a set path through a level, with a camera and a roll of film. The players take pictures of the level's
creatures. A report scores the best picture of each kind, and an album keeps the best scores for the session. The
album opens more courses and three items.

**This is work in progress.** "State" below says what works and what is left.

## How it plays

- Every level starts with a menu: six courses and the album. A course is one of the game's levels.
- A chosen course starts a ride. The path follows the level's garibs, in the air above them. Each player has a seat
  on it, one behind the other.
- The view is first person. C-left, C-right and the mouse look around.
- A held stick up (or D-pad up) raises the camera: a frame shows. A takes a picture while the camera is up.
- A roll has 24 pictures (the option FILM). The ride lasts 100 seconds (the option RIDE TIME).
- At the ride's end, a report shows the best picture of each kind: SIZE, POSE, CENTER and SAME KIND.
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

Probes in the real game (tests/probes) gave these numbers:

- A glove on the ground steps 5.1 units a frame with the stick held up. In the air it steps 6.9, and falls 15.
- The step's direction turns with C-right, as the view does.
- In first person, `game.buttons` shows A, B, L and R. It never shows the D-pad, C-left or C-right.
- `game.move_enemy` in every frame moves a creature smoothly.
- The screen drops text past a count of characters. A board of 8 long lines leaves no room for the legend.

## Gaps in the game's calls

Each one cost a workaround, or a part of the design.

1. **No call reads a player's view direction.** The stick workaround above stands in. A call that gives the view's
   yaw and pitch, or a camera that the script sets with a call that reads the stick, would give the camera its own
   button.
2. **No call reads the stick.** `game.buttons` gives buttons only.
3. **No call turns the view.** The view doesn't follow the path's turns: the player turns by hand.
4. **The view's pitch is unknown.** The mouse tilts the Steady view. The score takes the view as level.
5. **No call tells what is in a player's sight.** The script uses `game.ground` between the eye and the subject.
   Walls don't hide a subject.
6. **A creature's facing and action can't be read or set.** POSE comes from what the script makes a creature do.
7. **No call draws an object of the script's own.** Bait is one of the game's pick-ups, and a flying item has no
   picture.
8. **Nothing lasts after the session.** The album is in the session's values and is empty in the next session.
9. **`game.pod_next` is the only call that moves the players to a level.** It is listed with the pod racing calls.
10. **The game's own counts can't be hidden** without hiding the script's texts (`game.view("no_hud")` wasn't
    tried yet).
11. **No sound call.** The camera has no shutter sound.

## Files

| File | What |
| --- | --- |
| `pack.txt`, `about.txt` | The pack's name and its line on the MODS page |
| `script.lua` | The mode |
| `tests/run.ps1` | Plays a pack in the Windows game for some frames with given inputs, and takes pictures |
| `tests/make-test-pack.sh` | Makes a test copy: a short ride, every item open, debug lines in the log |
| `tests/probes/` | The probe scripts behind the numbers above. Put one in a folder as `script.lua` with a `pack.txt` |

## State

Tested in the Windows game (v0.19.0) with the ROM, in Atlantis 1 alone:

- The menu, the countdown, the ride along the path, the camera's frame, the film count and the legend work.
- Pictures score: the log shows `photo-safari: player 1 LIONFISH size 490 pose 200 *1 same kind 0 score 690`.
- Bait lands and spawns a pick-up.

Not tested yet:

- The last change: creatures kept 120 units from every seat (`keepAway`), and the shorter menu text.
- The popper, the whistle, the dark glove, hidden creatures.
- The report's pages, the album, the session's values, a course's unlock, the move to another level.
- The paths of the other five courses (levels 15, 20, 25, 30 and 35). Each needs a look for walls in the way.
- Two players or more.
- `sh tools/check.sh` with `GLOVER_ROM`.

Ideas that are open:

- A button that turns the view to the path's direction: first person off for a frame, then on again, starts the
  view where the game's camera looks.
- A sound or a flash that is clearer for the shutter.

## New strings

`PHOTO SAFARI`, `ATLANTIS`, `CARNIVAL`, `PIRATES`, `PREHISTORIC`, `FORTRESS`, `SPACE`, `KINDS`, `ALBUM`, `SCORE`,
`ITEMS`, `BAIT`, `POPPER`, `WHISTLE`, `REPORT`, `SIZE`, `POSE`, `CENTER`, `SAME KIND`, `NEW BEST`, `NEW COURSE`,
`NEW ITEM`, `FILM`, `RIDE TIME`, `CURIOUS`, `FEEDING`, `RUNNING`, `DANCING`, `JUMPING`, `DARK GLOVE`, the legend's
`NEXT`, `OK`, `BACK`, `CAMERA`, `PICTURE`, `THROW`, `ITEM`, `LOOK`, and the creatures' names as the level editor
lists them.
