# The getaway: shot list, cameras, cuts and timing (owner: shots)

Status: **BUILT v1 (2026-12-10).** `getaway/timeline.gd` and `getaway/shots.gd` are real; the
cameras run on the path owner's route (`getaway/path.gd`). Section V below is TRUE; sections 1-10
after it are the draft the storyboard was made from, kept for the reasoning. Where V and the
draft disagree, V wins (and DESIGN.md section 12 wins over both).

Files (owner shots): `getaway/timeline.gd` (beats, cuts, rate, prompts, constants),
`getaway/shots.gd` (the cameras), `getaway/mood.gd` (table mood, per-shot grade, the title; a
module), `getaway/shots_probe.gd` (test aid module: where the car lands in every shot, no render),
`getaway/tools/shots_events.py` (the time-base check), `getaway/tools/shots_board.py` (the board
and the hole test), this file.

---------------------------------------------------------------------------------------------

## V. As built (v1)

### V.1 One time base
Every cut, prompt and constant that sits on a path event was computed from `Path.EVENTS` through
the timeline's RATE (`python getaway/tools/shots_events.py` prints and checks them; tolerance
0.03 s; `--godot` also compares the director's `--gw-info`). RATE is the path owner's proposal
unchanged (nose on the glass t 26.5035, hand-over t 51.9969, rate 1 there).

### V.2 Prompts (DESIGN.md section 11)
| id | kind | key | t | shot | sits on |
|---|---|---|---|---|---|
| G1 | gate | F | 12.9 | S07 | before ignite (s 13.0) |
| G2 | gate | W | 16.9 | S08 | before launch (s 17.0); the cut to S09 is on the launch |
| T1 | tap | E | 17.40-18.55 | S09 | closes 0.06 before takeoff t 18.613 |
| T2 | tap | D | 35.60-36.75 | S21 | closes 0.02 before dodge1 t 36.772 |
| T3 | tap | D | 39.70-40.85 | S23 | closes 0.05 before dodge2 t 40.902 |
| T4 | tap | E | 41.40-42.60 | S24 | closes 0.06 before pullout t 42.658 |
Each tap opens >= 0.40 s after its shot's cut and never crosses a cut. The car is clear of the
prompt line (bottom centre, v 753-797, u 466-1206) in S07, S08, S09, S21, S23, S24 (probe).

### V.3 The gates breathe
S07 and S08 are compositions that hold while the clock waits: `_breathe()` adds a slow sway
(0.10 m / 0.04 m / 0.18 deg, periods 9 / 6.5 / 11 s of c.idle, grown in over the first 1.5 s of
waiting) times a weight that is 1 up to the gate's time and falls to 0 within 0.5 s after it.
At idle 0 (a still) it is zero; before G2 the offset of G1's wait stands still (idle does not
run between gates), so nothing drifts and nothing jumps. G1's weight is 0 at the S08 cut.

### V.4 The shot list as built
| id | t | set | space | lens | what (one line) |
|---|---|---|---|---|---|
| S01 | 0.00-3.40 | hall | hall | table view f 1950 -> 2300, pitch 8 | the casino's table pose pushing in on the felt; mood.gd draws its dark surround |
| S02 | 3.40-5.20 | hall | hall | f 1800 -> 2000 | long lens west: the house men at the head of the stairs |
| S03 | 5.20-6.20 | hall | hall | f 2400 | close under his eye line: he looks up |
| S04 | 6.20-8.60 | hall | hall | f 1250 -> 1300, pp v 40 -> 90 | the high crane: the whole chase in one frame, the car lower right |
| S05 | 8.60-10.40 | hall | hall | f 1250 | low behind the slots, a slide left |
| S06 | 10.40-12.20 | hall | hall | f 1250 -> 1300 | low hero at the car: its tail to us, he vaults in |
| S07 | 12.20-13.40 (+G1 wait) | hall | hall | f 1150 -> 1210, pp v 360 | the car close on its plinth from the right rear, the stairs and the house men behind; G1; breathes |
| S08 | 13.40-17.00 (+G2 wait) | hall | hall | f 2600 pp (1068, 450) | THE concept frame: lamps, the lift; G2; breathes only while it waits |
| S09 | 17.00-18.61 | hall | hall | f 1250, pp v 495 | the charge from behind the plinth (ease-in dolly); T1 |
| S10 | 18.61-19.70 | hall | hall | f 1250 | low by the slots: it leaps in from the left over the dais; shake 0.22 deg / 0.3 s at the cut |
| S11 | 19.70-21.20 | hall | hall | f 2000 | profile across the table in slow motion, the camera slides north 1.8 m with it; apex t 20.78 |
| S12 | 21.20-22.70 | hall | hall | f 1100 | high behind the chandelier: down and away through the arch (arch t 21.70) |
| S13 | 22.70-24.60 | hall | carh | f 1250 | chase across the far zone, heading only: the window ahead |
| S14 | 24.60-25.40 | hall | hall | f 2600 | the keyhole reverse from the window wall: the lamps come at us |
| S15 | 25.40-26.5035 | hall | win | f 1000 pp (530, 556) | MATCH A: locked 10.65 m behind the pivot on the window axis, y 4.4; ends exactly on the match pose (win 0, 4.4, 14) at T_GLASS |
| S16 | 26.5035-28.40 | city | win | f 1000 pp (530, 556) | MATCH B: (win 0, 4.4, -14) yaw 180, dolly back 2 m; shake 0.3 deg / 0.35 s from the cut |
| S17 | 28.40-30.20 | city | world style | style lens, pitch -15 -> -19 | low beside the rail: it comes over the terrace, the rail men duck |
| S18 | 30.20-32.00 | city | world style | style lens | the wide painting with the title (mood.gd); grade gain 0.92 + vignette 0.35 |
| S19 | 32.00-33.90 | city | car | f 800, pitch 15 | over his shoulder: tipping over the edge (rail 32.53, tip 33.24, dive 33.78) |
| S20 | 33.90-35.20 | city | world aim | f 760, straight down, east up | the wall left, the terrace disc, it falls away |
| S21 | 35.20-37.90 | city | car | f 950, pp v 250, (0.7, 1.9, 10) -> (-0.3, 1.7, 9.2) | the dive chase: roof side behind the nose-down car, the wall the dark mass left, the canyon right, the tooth below; T2; dodge 1 slides it right |
| S22 | 37.90-39.30 | city | world style | style lens, x -100, y 414 -> 398 | the side painting: the wall left, the car drops past the pier head y 400 (t 38.66) |
| S23 | 39.30-40.95 | city | car | as S21 | the second tooth; T3 |
| S24 | 40.95-43.30 | city | world aim | f 760, looking up the dive line, south right | from below, the red sky at the vanishing point: the car comes down, dodges, pulls out; T4 |
| S25 | 43.30-45.60 | city | car | f 950 -> 1000 | the chase through the pull-up: the world swings round it |
| S26 | 45.60-47.10 | city | world style | style:0,249.2,137 -> x 2 | SCENE 1: the car under the arcade below the train; cut as it goes behind the near tower |
| S27 | 47.10-51.9969 | city | car | f 1000 | from (-6, 1.5, 18) under the viaduct's arches into Cam.chase (smootherstep 3.4 s), then held; the director eases from 50.80 anyway |

### V.5 Changed against the draft, and why
1. **Route** (decision 1): the draft's attitude (roof south, wall at the bottom of the frame)
   and route (under the viaduct at (-1, 249, z 25)) are void. The dive cameras are new: S20 looks
   straight down with east up, S21 / S23 / S25 are car-space cameras on the roof side, so the
   wall is the dark mass on the LEFT, the canyon right, the teeth come up from below-left and
   both dodges (D) go to screen right. S24 looks up the dive line with south to the right.
2. **Cuts on the path's events**: S08 on lamps, S09 on launch, S10 on takeoff, S16 on the glass.
   The gates moved: G1 12.9 (before ignite 13.0) in S07, G2 16.9 (before launch 17.0) in S08;
   T1 moved from S10 to S09 (it must close before the take-off), the S08 cut moved from 16.0 to
   17.0. Q3 (the glass) is gone (decision 3).
3. **S07** is no longer the flank shot: the probe put the car's flank under the prompt line and
   the first render put the prompt on the plinth's GRAND PRIZE sign. Now from the right rear,
   higher: the car, the stairs and the house men in one held picture. Yaw -26 and f >= 1150 keep
   the unbuilt west wall (magenta at f 1000 / yaw -28) out of the frame.
4. **The match**: the car hits the glass ABOVE the doors (window y 5.22, not 2.0). Camera height
   4.4 (not 3.4: the car would fly through a camera at 3.4 inside), pp (530, 556), window foot
   v 870, apex v 84, impact v 497. S15 is locked to the car (z = pivot + 10.65) so it can never
   be flown through and lands exactly on the match pose at T_GLASS.
5. **S11** slides 1.8 m (not 0.6) so the car crosses the frame centre at the apex.
6. **S22** moved from x -128 to x -100 and down to the car's height: at 59 m the car was a
   20 px speck against the tower; now about 29 m, crossing top to bottom past the tooth.
7. **S24** from (-75, 266, d 36), on the dive line's foot, 15 m clear of the pull-out arc.
8. **S26** holds scene 1 only 1.5 s: opening 2 itself (x 36.7) projects at u 757, BEHIND the
   near tower of the painting; the car is seen under the visible arcade below the train (t 46.4)
   and the cut comes as it goes behind the tower. S27 then starts under the arches (47.1) and
   carries the passage of opening 2 from behind the car.
9. **RATE** is the path owner's proposal unchanged (the draft's freeze at S18 would have moved
   every later event; at 0.08 the burst already reads as frozen).
10. **No bars, no captions** (decision 5); one title in S18 (mood.gd), cap height 34 px.

### V.6 What the other owners must build or fix for these shots
- **hall set**: nothing blocking: every hall tile passes the hole test (0.00 % magenta, board
  `board_hole.png`). The S15 window wall reads grey and flat (low contrast against the haze):
  a darker reveal / ring tone around the glass would make the match read as strongly as S16.
  The GRAND PRIZE sign sits in the foreground of S06 / S09 (fine), keep it out of the bottom
  centre band v 740-800 of S08.
- **cast**: the detective must be SEATED in the car from S07 (in S07 he stands behind it today);
  house men on the stairs visible above the car in S07; the players leave the table in S08.
- **glass / fx**: the outside card must cover the window from T_GLASS (S16 shows the car's nose
  inside the solid wall for 1.1 s: the car's body behind the glass must not show through).
- **outside**: S26: the train is on the viaduct at t 46.4 above the car (good). Nothing else.
- **car**: the lamp beams read in S14, S17, S22, S24; in S20 and S24 (far) the car is a dark
  speck: a slightly hotter lamp core would carry it.
- **spine**: add `res://getaway/mood.gd` to the director's MODULES (id "mood", after "ui" or
  before it); the board renders with `--gw-mods=car,cast,fx,ext,ui,res://getaway/mood.gd`.


---------------------------------------------------------------------------------------------

# DRAFT (superseded where V says otherwise)

Contents: 1 rules, 2 the event table the path must hit, 3 the shot list, 4 the glass beat (P0
and P1), 5 the hand-over, 6 timeline data, 7 bars, captions, title, prompt zones, 8 what must be
built (per owner), 9 corrections to DESIGN.md, 10 questions only the user can answer.

---------------------------------------------------------------------------------------------

## 1. Rules I design by

1. **Every frame is a painting first.** Each shot names its near-black mass (the proscenium),
   its ONE warm focus and its layers. A shot that cannot have all three is an insert of at most
   1.2 s, between two shots that do.
2. **The hall is only built for cameras that look north**, up to about 40 degrees right
   (`screenshots/getaway_work/recon/scout_hall.md`). Looking west is fine where the door wall
   stands behind the subject (stair frame r 6.2, built d 33.5..56.3): S02, S03 and S11 look west
   and pass the hole test (`--gap-color=#ff00ff` + `--hide=backstop`, renders `cine/*_hole.png`).
   No hall shot looks south except S14, which needs one new wall (section 8).
3. **Verticals stay vertical in the hall.** Look down or up only by the principal point (pitch 0
   in every hall key). The one exception is inherited and approved: the table view (S01) keeps
   the casino's TABLE_VIEW pitch of 8 degrees (`casino/camera_rail.gd:101`).
   Car-space cameras in the hall use the car's position and HEADING only (space `carh`, below),
   never its pitch or roll, so the hall never tilts.
4. **Outside, the wide paintings use the open world's style lens** (f 1000, pp u 530, pitch
   becomes a lens shift of at most 1.3 frame heights = +-50.7 degrees, `openworld/fly_cam.gd:37,
   281-283, 384-388`). The free perspective camera is used only where the fall needs it: the POV
   over the edge (S19), straight down (S20), the chase in the dive (S21, S23, S25) and the look up
   (S24). Those frames break the vertical rule on purpose and are judged by eye: ONE vanishing
   point, no roll during a hold, the haze at the vanishing point the lightest value, the wall a
   dark mass at one edge, the car's lamps the warm focus.
5. **Screen direction.** In the hall the car always travels INTO the picture (north) or
   LEFT TO RIGHT (north seen from the east bay = right). The single deliberate reversal is the
   cut on the glass: inside it goes away from us, outside it comes AT us (the smash). Outside
   every shot keeps: the fall goes into the picture; in all look-down shots the tower wall is
   the BOTTOM edge and the screen's right is the car's right, so D moves the car right on screen
   and A left (the chase frame of a nose-down car has its up vector = the car's roof = south);
   the side painting S22 looks east, wall on the left; after the pull-out the car travels
   left to right (east, seen looking north) or into the picture (chase). No shot crosses the
   line.
6. **Clocks.** Cameras run on screen time t (they keep moving while the world crawls); the car,
   people, shards, cards, sparks and the train run on story time s. That is the whole trick of
   the slow motion: in the glass beat the camera moves at full speed through a crawling world.
7. **Durations.** No shot under 0.8 s; paintings (wide or concept frames) hold at least 1.5 s.
   Shortest: S14 and S15 (0.8 / 0.9 s, both mid-action), S03 (1.0 s insert).
8. **Cuts.** Every cut is either on action (the car crossing a frame edge, an impact, a vault)
   or a graphic match. A quick-time window never opens within 0.4 s after a cut and never
   straddles one.
9. **Shake** only twice, closed form (sum of two sines of t, no noise state): S10 at the pass
   (amplitude 3 px, 0.3 s) and S16 at the impact (4 px, 0.35 s). Nowhere else; the concept frame
   S08 is never shaken.
10. **No roll anywhere.** `apply_pose` has none and the painting has none; dutch angles are out.

### Camera key formats
DESIGN.md section 5 has `hall:`, `style:` and `free:`. The shot list needs three more spaces;
I propose them to the spine owner with exactly the casino's pose semantics:

| format | position in | yaw / pitch | lens |
|---|---|---|---|
| `hall:x,y,z,yaw,pitch,f,ppu,ppv` | hall-local | yaw right, pitch down, degrees | f, pp in frame px |
| `style:x,y,z,yaw,pitch` | world (z = -d) | yaw right of north; pitch down -> lens shift pp v = 440 - 1000 tan(pitch) | f 1000, pp u 530 |
| `free:x,y,z,yaw,pitch,vfov[,roll]` | world | Godot sense (yaw 0 north, +90 west; pitch + up) | vfov degrees |
| **`win:x,y,z,yaw,pitch,f,ppu,ppv`** (new) | window frame (origin on the glass at the foot's middle, +Y up, -Z outward) | yaw right of the outward direction (0 = looking out, 180 = looking back at the glass), pitch down | f, pp px |
| **`car:x,y,z,yaw,pitch,f,ppu,ppv`** (new) | the car's pivot frame (+X right, +Y roof, -Z nose; full attitude) | relative to the nose | f, pp px |
| **`carh:x,y,z,yaw,pitch,f,ppu,ppv`** (new) | the car's pivot with HEADING only (+Y world up) | relative to the heading | f, pp px |

`car:0,3.1,10.8,0,0,1000,836,183.46` is exactly the speeder's chase camera (section 5).
A storyboard still of a car-space shot is rendered with the equivalent `--cam` (listed per shot).

---------------------------------------------------------------------------------------------

## 2. The events the cuts sit on (the path owner's targets)

s(t) from the RATE keys of section 6 (piecewise-linear rate, trapezoid integral). Positions
are hall-local in the hall, world outside.

| t (screen) | s (story) | event | where (nominal) |
|---|---|---|---|
| 5.2 | 5.2 | he lays the cards down, looks up | chair 2 (-1.42, 0.6, -47.36) |
| 6.4 | 6.4 | he is up and running | toward the plinth |
| 11.2 | 11.2 | the vault: his hands on the left door top | car's left side |
| 12.2 | 12.2 | seated; turbines start | |
| 15.8 | 15.8 | latest Q1 hit: lamps full, beams on | |
| 17.0 | 17.0 | the car leaves the plinth | plinth (4.0, 0, -26.5), see 9.1 |
| 18.9 | 18.9 | it passes camera S10 on its left | (1.0, 2.8, -45.5) climbing |
| 19.9 | 19.75 | takeoff over the table rim (slow motion starts at 19.5) | |
| 20.5 | 19.9 | apex over the table, under the chandelier: belly about y 2.8, roof about 4.3 | (0, 3.55, -48.8) |
| 21.6 | 20.33 | back to full speed, descending | (0, 3.0, -55) |
| 22.4 | 21.13 | through the great arch | (0, 2.4, -63.5) |
| 26.5 | 24.82 | **T_GLASS**: the nose touches the glass | win (0, 2.0, 0) |
| 32.6 | 25.27 | the front wheels-equivalent over the terrace edge, nose starts down | world (-75, 481, -61) |
| 37.4 | 29.79 | pier head y 400 passed (Q4 dodge resolved) | |
| 40.8 | 33.19 | pier head y 304 passed (Q5 resolved) | |
| 43.6 | 35.99 | bottom of the dive, about y 240, nose coming up | |
| 46.6 | 38.99 | under the viaduct deck, through an opening, while the train crosses above | about (-1, 249, z 25), heading about 125 deg |
| 52.0 | 44.39 | **T_HANDOVER** | about (110, 284, z 12), heading about 95, pitch 0..8, roll 0 (climbing from the viaduct pass) |

Implied speeds (for the path owner to check, not my call): plinth to glass 137 m in s 17.0..24.8;
glass to terrace edge 15.9 m in 0.45 story s = about 35 m/s; the viaduct to the hand-over about
117 m in 5.4 s (about 22 m/s, climbing 35 m).

---------------------------------------------------------------------------------------------

## 3. The shot list (27 shots, 52 s)

Columns: id, screen time, set, space of the keys, lens, keys (start -> end; one key = a hold),
move and easing. Then per shot: the frame (car and people in px), the painting, the cut, what
is missing. "smooth" = smoothstep 3u^2-2u^3 of the shot progress su; "smoother" = 6u^5-15u^4+10u^3.

### TABLE (0 - 6.2)

**S01 0.0-3.4, hall, hall, the table view.** Caption 1 (0.5-3.0).
- `hall:-4.2,6.2,-41.2,28.93,8,1950,900,-286.06` -> `hall:-4,6,-41.8,29.74,8,2300,900,-433.15`, smooth.
  These are `pose_of(TABLE_VIEW)` and `pose_of([-4.0, 6.0, -41.8, 8, 2300, 900, 470])`
  (`camera_rail.gd:294-304`): a slow push in on the felt, the table centre drifting from v 450 to 470.
- Frame: table centre (899, 449); the detective's seat, head about (754, 691). Today's render is
  `--pose=table --stage=table`.
- Painting: the casino's own table stage, unchanged: the foreground balustrade (layer 20, stage_b
  1) and the dark mood frame are the proscenium; the felt is the warm focus.
  The director must show the table stage with stage_b = 1 from frame 0 (no 3 s glide).
- Cut: on his head coming up (cast: a 0.3 s head lift starting at t 3.2).
- Needs: the detective seated in chair 2 from t 0 (`seat.gd` SEATED state, or a cast pose).

**S02 3.4-5.2, hall, hall, long lens west.** Caption 2 (3.7-5.0).
- `hall:0.6,2.3,-46.6,-88,0,1800,836,760` -> `hall:0.6,2.3,-46.6,-88,0,2000,836,790`, smooth (a creeping push).
- Frame: the head of the grand staircase under the sunburst fan; house man A feet (881, 615),
  head (881, 398); house man B feet (679, 619). Landing at y 3.5, stair frame r 5.2..6.2.
- Painting: the dark door wall and pilasters fill the upper half; the lit steps are a warm band,
  the two black silhouettes on top of it are the focus. Hole test clean (`cine/S02b_hole.png`).
- Cut: when the second man stops (cast), match his stillness with the detective's.
- Needs: two house men (rig, dark suits, hats) at about (-14.3, 3.5, -47.5) and (-14.8, 3.5, -45.8), standing, still.

**S03 5.2-6.2, hall, hall, close.** Insert.
- `hall:1.6,1.3,-46.2,-78,0,2400,836,850` -> `hall:1.6,1.3,-46.2,-78,0,2400,836,810`, smooth (the lens follows his look up).
- Frame: low, just under his eye line: his hat and shoulders a dark silhouette in the right
  third, the lit top of the staircase behind his head, the dark door wall filling the upper
  half. Hole test clean. A first version at eye height (`hall:1.6,2.1,...,470`) was all lit
  steps (median luma 0.22, a third of the frame warm): too bright for the look.
- Painting: the near-black chair back and his coat on the right; the stair's lit top edge is the warm focus behind his head.
- Cut: on the cards touching the felt (the action ends, the run begins).
- Needs: cast pose "cards down, head up" (0.6 s).

### RUN (6.2 - 12.2)

**S04 6.2-8.6, hall, hall, high crane by lens shift.**
- `hall:0,14,-2,0,0,1250,836,40` -> `hall:0.6,12.5,-5,0,0,1300,836,90`, smooth.
- Frame: the table at (836, 375), his seat (796, 383); the house men at the landing (443, 328) and
  (413, 339) start down the stairs; the plinth (1080, 800 at the old spot; the car at u 963..1138,
  v 585..824 on the proposed spot); the gambler (1060, 518). He runs from the dais down-screen to
  the car: the whole chase is readable in one frame.
- Painting: the best high view of the scout (scout_hall e_high_shift): the stair mass left and the
  east piers right are the dark frame, the chandelier the warm focus, verticals vertical.
- Cut: as he passes the slot machines (run_mid about (909, 554)).
- Needs: cast: kick the chair back (0.4 s, no 4.2 s stand-up), run; house men walk down.

**S05 8.6-10.4, hall, hall, low behind the slots.**
- `hall:8.6,1.3,-34,-35,0,1250,836,470` -> `hall:8.0,1.3,-33.5,-35,0,1250,836,470`, linear (a slide left, no pan).
- Frame: he enters from the dais side (about (795, 520)) and runs toward camera-left, exiting the
  left edge at about v 700; the gambler (1075, 342..801) turns his head after him.
- Painting: the slot machines and the gambler are the near-black mass (right), the stairs and
  sunburst behind; the lit slot screens are warm but the frame's focus is the chandelier behind.
  The scout's strongest frame (`hall/f_behind_slots.png`).
- Cut: on him leaving the left edge.
- Needs: nothing new (the gambler's head turn: cast).

**S06 10.4-12.2, hall, hall, low hero at the car.**
- `hall:0,0.8,-15.5,22,0,1250,836,470` -> `hall:0.2,0.8,-16,22,0,1300,836,470`, smooth.
- Frame: the car on its plinth at u 600..1079, v 292..514 (tail toward us, nose to the arch); he
  comes from the left background and vaults over the left door (screen-left side of the car).
- Painting: the east wall is the dark mass right, the car itself near-black in the middle, the
  arch with the chandelier behind; the beam-less lamps are off yet.
- Cut: on the vault (his body over the door).
- Needs: the plinth (hall set), the car, cast "vault in" (0.8 s, ends seated).

### IGNITION (12.2 - 17.0)

**S07 12.2-13.4, hall, carh, along the flank.**
- `carh:-2,-0.15,6,6,0,1100,836,520` -> `carh:-2,-0.25,5.2,6,0,1150,836,530`, smooth.
  On the board: `hall:2,1.1,-20.5,6,0,1100,836,520`.
- Frame: the car's left flank fills the right half (u 818..1672, v 197..735), the turbine and the
  lamp at its far end; the arch and chandelier at about (651, 189..373) beyond.
- Painting: the flank is the near-black mass; the turbine glow spinning up is the one warm focus.
- Cut: on the lamps flaring (the first full frame of lamp light).
- Needs: car: turbine spin, lamp flare states driven by s (`car_k.engine`, `.lamps`).
- (render `cine/S07b.png`)

**S08 13.4-16.0, hall, hall, THE concept frame.** Q1 hold SPACE.
- `hall:0,3.1,0,0,0,2600,1068,450`, hold. Never shaken, never moved.
- Frame: the car lower right (u 1314..1643, v 546..737 on the proposed spot), its beams sweeping
  north up the hall; players at the table (990, 535) stand; the house men at the stair foot
  (about (285, 428) on the landing, lower by now); guests scatter.
- Painting: the user's frame as it is; the car becomes the right-hand near-black mass, the beams
  the new warm accents. The beams must fall on the floor and the dais as painted spill and end
  within 20 m, not pool.
- Cut: on the car's first lift (end of Q1).
- Needs: beams (car), people scattering (cast: 3-5 extras + the players standing).

**S09 16.0-18.2, hall, hall, chase from behind the plinth.**
- `hall:4.4,2.3,-15.5,-6,0,1250,836,540` -> `hall:4.2,2.1,-19.5,-6,0,1250,836,540`, ease-in (u^2).
- Frame: the car's rear at u 795..1082, v 528..725 at launch, pulling away up the axis toward the
  dais; the arch centred (852, 232), chandelier (802, 442).
- Painting: the car's tail is the near-black mass bottom-centre; the chandelier and the beams
  ahead are the warm focus. Hole test clean.
- Cut: on the car's nose crossing the dais' first step.

### HALL (17.0 - 23.0)

**S10 18.2-19.8, hall, hall, low by the slots.** Q2 tap SPACE.
- `hall:6.5,1.1,-36.5,-25,0,1250,836,470`, hold; shake 3 px for 0.3 s at t 18.9.
- Frame: the car enters from the left edge behind the camera's shoulder and climbs INTO the
  picture over the dais: at t 18.9 about u 333..909, v 155..417. The gambler (right edge, his
  head off top) and the slots are the foreground.
- Painting: the gambler and the slot cabinet are the dark mass right; the table under the
  chandelier is the warm focus. One known speck of unbuilt floor at the dais' left foot (about
  u 420..540, v 380, `cine/S10a_hole.png`): the hall set must close it.
- Cut: on the car's nose rising above the table rim (takeoff).

**S11 19.8-21.6, hall, hall, profile across the table (SLOW).**
- `hall:9.2,2.7,-48.8,-94.7,0,2000,836,596` -> `hall:9.2,2.7,-48.2,-94.7,0,2000,836,596`, linear (slides north with the car).
- Frame: the car passes left to right as a near-black band from v 189 to 576 (it is wider than the
  frame at the apex: u 270..1779), cards and chips in the air between it and the felt (v 868);
  the players duck under it; the house men stand on the landing behind (889, 374..527); the
  chandelier's lowest tier hangs into the top (1000, 111). Camera 0.5 m off the bay wall x 9.7.
- Painting: a comic panel: the car itself is the near-black mass, the felt and the flying cards
  the warm focus (cards catch amber rims), the stair and door wall the far layer.
  The frame's width of built wall is only about 48 degrees: f below 1950 or yaw off -94.7 shows
  holes on both edges (checked, `cine/S11c_hole.png` clean).
- Rates: car and cards at rate 0.25 (s advances 0.43 in 1.8 s); camera on t.
- Cut: on the car's tail leaving the right edge (left-to-right exit -> next shot, it goes into the picture).

**S12 21.6-23.0, hall, hall, high behind the chandelier.**
- `hall:-3.5,5.5,-40,5,0,1100,836,600` -> `hall:-3,5.2,-43,5,0,1100,836,600`, ease-out.
- Frame: the car descends under the chandelier (chandelier bottom at (1165, 670), the car at
  u 879..1161, v 717..876 at 21.6) and dives away through the arch (apex (902, 198), feet
  (618, 860) / (1189, 849)).
- Painting: the arch is the frame, its jambs and the far-left pier the dark masses; the
  chandelier is the warm focus; the far zone's cold windows the far layer.
  One small hole left of the west jamb (about u 140..260, v 610..650, `cine/S12c_hole.png`).
- Cut: as the car's lamps pass through the arch opening.

### VESTIBULE (23.0 - 26.5)

**S13 23.0-24.8, hall, carh, chase across the far zone.** Q3 tap SPACE.
- `carh:0.8,1.6,13,0,0,1250,836,430` -> `carh:0.6,1.4,10,0,0,1250,836,440`, smooth.
  Board: `hall:0.8,3.6,-99,0,0,1250,836,430` with the car at (0, 2, -112).
- Frame: the car's rear at u 586..886, v 496..723; the recess and the new window ahead at
  (820, 289..498) growing; the far wall's pointed windows and balconies beside it.
- Painting: today this frame is hazy and empty; it becomes a painting only with the new window
  (lit city behind it) and the beams on the floor. The car's rear is the dark mass.
- Cut: on Q3's press (or the window's limit if missed): the car surges.

**S14 24.8-25.6, hall, hall, the keyhole reverse (NEEDS A WALL).**
- `hall:0,2.2,-162,180,0,2600,836,470`, hold.
- Frame: through the great arch (apex (836, 154)) the chandelier and the table; the car's lamps
  come straight at us down the far zone, u 751..920, v 431..536 at 25.0.
- Painting: everything dark except the keyhole of warm light; the lamps are the focus.
- Needs: the far zone's SOUTH wall (unbuilt area 3 of the scout): the arch wall's back face at
  d 65.1, x -22..52, y 0..34, with the arch opening, one flat tone (`K.SLATE`). Without it the
  frame still looks right (the backstop is dark) but fails the hole test.
- Cut: on the lamps flaring as they fill the lens (cut before the car reaches the camera).

**S15 25.6-26.5, hall, win, MATCH A (behind the car, at the glass).**
- `win:0,3.4,15.5,0,0,1000,530,620` -> `win:0,3.4,14,0,0,1000,530,620`, ease-out.
  Hall-local: `hall:0,3.4,-149.5,0,0,1000,530,620` -> `hall:0,3.4,-151,0,0,1000,530,620`.
- Frame: the glass 7 x 11 m: u 280..780, apex v 77, foot v 863; the car's rear lower centre
  (u 380..680, v 666..888 when the nose touches); the impact point win (0, 2.0, 0) at (530, 720),
  hidden by the car: cracks spread out from behind its silhouette.
- Rates: rate 1 -> 0.1 across the shot; the first crack at T_GLASS 26.5 = the cut.
- Cut: HARD CUT on the first crack (section 4).

### GLASS (26.5 - 34.0): section 4 has the detail

**S16 26.5-28.4, city, win, MATCH B (outside, looking back at the glass).**
- `win:0,3.4,-14,180,0,1000,530,620` -> `win:0,3.6,-16,180,0,1000,530,620`, smooth.
  Style lens: `style:-75,483.4,-62.94,0,-10.204` -> `style:-75,483.6,-60.94,0,-10.204`.
- Frame: the window exactly where it was in S15 (u 280..780, v 77..863); the burst at (530, 720);
  the car's nose comes through at us: at 27.4 u 415..644, v 659..824. The two figures in the
  doorway (win z about -1.9) throw themselves aside; the palm's fronds whip.
- Painting: the arch's dark reveal and the pier slabs either side are the proscenium; the lit
  sunburst glass is the one warm focus, but it covers a quarter of the frame (the render today:
  median luma 0.15, p95 0.61, far over the 6 % warm rule). That is the one deliberately hot
  frame (the impact), and it cools within the shot: the glass breaks into dark-toned shards
  (#283a46 / #364c57 with amber rims) and the car's near-black nose fills the middle. If the
  user finds it too hot, the outside owner dims the pane's paint while the burst runs.
- Cut: when the car's nose reaches the lower third (it comes at us; next: from beside the rail).

**S17 28.4-30.2, city, world, the low hero beside the rail (style lens, shifted up).**
- `style:-68.5,480.5,-62,325,-15` -> `style:-68.0,480.3,-61.2,325,-19`, smooth (sinks and
  shifts up a little as the car comes over: it is about to pass above the camera).
- Frame: the camera floats just off the terrace's east rim at floor height, looking
  north-west and up: the nested arch rings tower up, the burst window right of centre, the car
  a big near-black silhouette coming over the terrace toward the upper left (at 28.9, win z -5:
  u 296..756, v 387..641); the two rail men duck in the foreground; shards hang in the air.
- Painting: the car is the near-black mass, the broken window the one warm focus, the arch rings
  the layers. A first version from under the terrace (`style:-80,462,-47,5,-40`) only saw the
  corbel's underside: the terrace slab hides the window from anywhere lower than about y 467.
- Cut: on the car's nose crossing the top edge (it leaves upward; next: the wide, where it is a speck).

**S18 30.2-32.0, city, world, the wide painting: FREEZE and the title.**
- `style:-12,480,200,345,-14`, hold. (scout f8)
- Frame: the whole casino silhouette and crown, the window a warm point at about (560, 680) with
  the car a 15 px speck in a halo of glass just in front of it. Rate 0 from 30.4 to 31.6. Title
  card 30.4-31.8.

**S19 32.0-34.0, city, car, over his shoulder: tipping over the edge.**
- `car:0,2.3,1.8,0,15,800,836,470`, hold (the car's own pitch does the move).
  Board: `free:-75,483.85,-62.16,180,-40,62`.
- Frame: the hood and his hat are the near-black mass at the bottom (u 649..1022, v 510..716 is
  the car body); the balustrade slides under; the horizon falls out of the top of the frame as
  the nose tips; the canyon opens.
- Rate 0.1 -> 1 from 32.0 to 33.6 (time returns).

### DIVE (34.0 - 43.0)

**S20 34.0-35.8, city, world, straight down from above the terrace.** 
- `free:-75,528,-52,180,-89,60`, hold.
- Frame: up = south, the wall the bottom edge; the lit terrace half-disc in the lower half; the car
  falls away from us toward the vanishing point (821..850, 535..569 at 35.0, shrinking).
- Painting: the wall's slab is the dark mass along the bottom; the terrace lamps fade, the car's
  lamps become the focus as they recede; teal abyss at the vanishing point.
- Cut: when the car has shrunk to about 20 px (it becomes a point: cut to it big).

**S21 35.8-37.6, city, car, the chase in the dive.** Q4 dodge D.
- `car:0,3.1,10.8,0,0,1000,836,183.46`, hold (= `Cam.chase`). Board: `free:-75,422.8,-54.92,0,-74,50.4` rotated 180.
- Frame: the car at the frame centre (u 688..983, v 357..649), the vanishing point straight down
  at (836, 183); the wall along the bottom, its lit slits streaming toward the vanishing point;
  the pier head (y 400) comes up from the vanishing point as a dark block in the car's path.
- Painting: the wall and the pier head are the near-black masses, the abyss the lightest value,
  the car's lamps (pointing down, ahead) the warm focus. Speed streaks (#6f8b93) along the rays.
- Cut: on the dodge (D) as the car clears the pier head (or the sparks of the miss).

**S22 37.6-39.2, city, world, the dive's painting (style lens, side view).** Caption 3.
- `style:-128,392,-30,62,5` -> `style:-128,380,-30,62,5`, linear (the camera sinks with the fall at a quarter speed).
- Frame: looking east-north-east across the face: the wall and its pier rhythm on the left (north),
  the open canyon and the far towers right; the car drops through the frame centre-left
  (about u 599..648, v 672..809 at 38.4), lamps first.
- Painting: verticals vertical, layers in haze; the tower's flank is the near-black mass left; the
  car's lamps the one warm focus.
- Cut: on the car leaving the bottom edge.

**S23 39.2-41.0, city, car, the chase again: the second tooth.** Q5 dodge A.
- `car:0,3.1,10.8,0,0,1000,836,183.46`, hold. Board: `free:-70,328.8,-44.92,0,-74,50.4` rotated 180.
- Frame: as S21; the pier head at y 304 rises in the path; ring 2's face (d 45.5) now along the bottom.
- Cut: on the dodge (A).

**S24 41.0-43.0, city, world, from below: the lamps come down at us.**
- `free:-70,228,-22,0,72,65` -> `free:-70,232,-22,0,66,65`, smooth (tilts down a little as he levels).
  (A first version at d 34, 11 m off the face, filled half the frame with the lit slit panels; at d 22 they shrink.)
- Frame: up = south, the wall the bottom edge; the face's lit slits converge up to the red sky;
  the car's lamps dive at the camera from the vanishing point (about 768..821, 578..624 at 42.0) and
  the car starts to flatten out over us.
- Painting: the only shot with the light at the vanishing point (the sky); red stays in the sky;
  the car is a black silhouette against it with two lamps.
- Cut: on the car's belly filling the top of the frame.

### PULL-OUT (43.0 - 49.0)

**S25 43.0-45.4, city, car, the chase through the pull-up.** Q6 hold E.
- `car:0,3.1,10.8,0,0,1000,836,183.46`, hold. Board (nose 35 deg down, heading 125):
  `free:-60.79,253.73,-32.05,-125,-51.02,50.4`.
- Frame: the car centred (u 688..983, v 359..651); as the nose comes up the world swings 90
  degrees around it, from the abyss to the canyon and the viaduct ahead.
- Cut: when the viaduct's arcade fills the upper third (the car points at an opening).

**S26 45.4-47.8, city, world, SCENE 1.**
- `style:0,249.2,137,0,0` -> `style:6,249.2,137,0,0`, smooth (scene 1's camera only slides).
- Frame: the reference painting itself; the car shoots through the arcade opening under the deck
  while the train crosses above, then comes toward and right of the camera: under the deck at
  about (521, 442) (u 492..549), leaving to the right.
- Painting: scene 1's own near-black slabs (about 23 % of the frame), its lit shop; the car's
  lamps are the second warm point and must win (they come at us); the train's lamp is off-frame
  by then or dimmed.
- Cut: on the car crossing the right third, moving right (next: from behind, into the picture).

### HAND-OVER (47.8 - 52.0)

**S27 47.8-52.0, city, car, into the chase camera.** Bars out 49.4-50.2; hint 49.6.
- `car:-6,1.5,18,0,0,1000,836,300` -> (smoother, 47.8-50.6) `car:0,3.1,10.8,0,0,1000,836,183.46`, then hold to 52.0.
  Board: `free:98.98,285.95,11.04,-95,-10.02,50.4` (the end key, car at (110, 284, z 12) heading 95, nose up 6).
  The board shows the canyon walls as near-black slabs either side and MERIDIAN's sign right, but
  also a dark mass dead ahead: the path owner must check that the line east of the hand-over is
  open for at least 3 s of flight (a first try at (55, 258, z 28) put the camera inside a
  building's mass).
- Frame: from a wider left-rear view (the car at about (1169, 383)) the camera settles behind
  and above the car, the car arriving at the frame centre (836, 470.5).
- Painting: the canyon walls left and right are the dark masses; MERIDIAN ahead; the car's rear
  light bar the warm focus.

---------------------------------------------------------------------------------------------

## 4. The glass beat in detail

### Shared: the window in both spaces
The match needs the hall's new window to be the SAME window as the tower's, in window space:
glass x -3.5..3.5, y 0..11 (`tower/regions/portal.gd` GLASS_W 7, GLASS_H 11), springing of the
round head at y 7.5 (half-circle r 3.5), transom y 3.96, doors x -1.45..1.45 up to y 3, mullions
at x -1.45, 0, 1.45. The hall-set owner builds it at the recess back wall d 165 with its foot on
the floor (win y 0 = hall y 0). Around it, the hall may echo the tower's inner rings 5..8 (half
widths 8.4 / 6.2 / 4.45 / 3.5, crowns 28.2 / 20.4 / 14.3 / 11 above the floor): they fit the
recess (x -9..10) and make S13 and S15 read as the tower's window from inside.

### P0: the hard cut (S15 -> S16)
| | S15 last frame (inside) | S16 first frame (outside) |
|---|---|---|
| key | `win:0,3.4,14,0,0,1000,530,620` | `win:0,3.4,-14,180,0,1000,530,620` |
| as set key | `hall:0,3.4,-151,0,0,1000,530,620` | `style:-75,483.4,-62.94,0,-10.204` |
| window outline | u 280..780, apex v 77, foot v 863 | identical (the window is symmetric, the camera is its mirror image) |
| impact point | win (0, 2.0, 0) at (530, 720), behind the car | (530, 720): the flare is born here |
| car | its rear, going away, u 380..680, v 666..888 | its nose comes out at us from the same pixels |

What the match is: a graphic match of the window outline plus a match on the impact point,
with the direction reversed (the comic "smash" panel). The style lens has pp u fixed at 530, so
the hall shot puts its pp at u 530 too; both use f 1000, so nothing changes size across the cut.
Bars cover v 0..64 and 877..941: the apex (v 77) and the foot (v 863) stay just inside.

Rates and motion (what moves at which rate), P0:
| shot | t | rate | camera (t) | glass, shards (s) | car (s) | people (s) |
|---|---|---|---|---|---|---|
| S15 | 25.6-26.5 | 1 -> 0.1 | push in 1.5 m, ease-out | first crack at 26.5 | about 35 m/s story = 35 -> 3.5 m/s on screen | |
| S16 | 26.5-28.4 | 0.1 -> 0.06 | dolly back 2 m, rise 0.2 m, smooth; shake 4 px for 0.35 s | the flare (t-based: peak at 26.5, gone by 27.1, so it is seen); the pane bursts outward: a few large shards along the sunburst's rays, many small; story speeds 20-40 m/s = 1.5-3 m/s on screen | nose to win z about -4 at 28.4 (s 24.97) | the doorway pair starts to fall aside (s) |
| S17 | 28.4-30.2 | 0.06 | lens shift follows up 4 deg, slide back 2 m | shards fan out and fall past the camera (g on s: they barely sink) | from win z -4 to -8 | the rail men duck |
| S18 | 30.2-32.0 | 0.06 -> 0 (30.4) -> 0 (31.6) -> 0.1 (32.0) | hold | frozen 1.2 s, then crawl | frozen | frozen |
| S19 | 32.0-34.0 | 0.1 -> 1 (33.6) | locked to the car | shards fall away below and ahead | over the edge at 32.6, nose down by 34 | |

The freeze in S18: values crushed slightly toward the proscenium (post `gain` 0.92, vignette on
for the 1.2 s, eased in and out over 0.2 s); never a white flash.

### P1: one continuous shot through the glass (hall placed on the tower)
With `stage.place_hall("tower")` the window frame is the same object on both sides, so the camera
is keyed in window space alone. P1 replaces S15 and S16 by ONE shot, P1G, 25.6-28.4; S17 follows.

| key | t | `win:` key | what |
|---|---|---|---|
| K0 | 25.6 | `win:0,3.4,15.5,0,0,1000,530,620` | = S15's start: behind the car, the window ahead |
| K1 | 26.5 | `win:0,3.3,7.5,0,0,1000,530,620` | T_GLASS: 1.5 m behind the tail, just above the roof |
| K2 | 27.2 | `win:0.6,3.5,0,-20,0,1000,600,600` | the camera crosses the glass plane through the shard cloud, over the car's right shoulder |
| K3 | 27.8 | `win:4,3.6,-5,-110,0,1000,836,580` | beside the car's right flank, turning; the car in profile with the bursting window behind it |
| K4 | 28.4 | `win:0,3.6,-16,180,0,1000,530,620` | = S16's end: in front, looking back; the car comes at us |

Interpolation: position by a centripetal Catmull-Rom spline through K0..K4 (duplicated end
points), timed by arc length with a smootherstep on t; yaw unwrapped as 0, 0, -20, -110, -180
(always turning left, i.e. the camera orbits round the car's right side), spline like the
position; f constant; pp linear between keys; pitch 0 everywhere (verticals stay vertical).
Peak camera speed about 20 m/s on screen while the car crawls at 2-3 m/s: bullet time, made
only by the two clocks. Hall hidden the frame the camera's z_win goes below -0.3 (t about 27.25);
the window opening then shows the outside owner's painted hole (the glow of the room). The
mirror floor must be off (it mirrors about world y 0 only), so K0..K2 show a matte hall floor:
acceptable for P1, or `reflection.gd` learns another plane (not mine).
The shards must not cross the camera's near plane (0.1 m): the fx owner keeps a 0.5 m clear tube
around the K1..K3 spline, or shards that would enter it are culled (pure: a test on the shard's
closed-form position against the camera's closed-form path).

---------------------------------------------------------------------------------------------

## 5. The hand-over

What the player's camera will be (`speeder/camera.gd`, verified):
- `_update_view(0, true)` (:148) with snap: `_distance = FLIGHT_DISTANCE` 10.8 (:14, :206), focus =
  `to_global(BODY_PIVOT)` (vehicle.gd:585-588, BODY_PIVOT (0.3428, 0.93, 0) :10), frame =
  `_flight_frame` because the roadster flies upright (:210, roadster.gd:20-29), times the bank
  follow `_chase_roll.angle`, which a snap resets to `roll.angle + _visual_bank` (:184-186).
- position = focus + F.z * 10.8 + F.y * 3.1 (:220), clamped to `minimum_height() - 0.126` (:221)
  and swept toward the focus against flight colliders (:222, :231).
- basis = F; projection FRUSTUM, size = 941 * near / 1000 (:203-205); frustum offset =
  (local.x, local.y) * near / depth for local = F^-1 (focus - position) = (0, -3.1, -10.8)
  (:225-227). In pixels: f 1000, the focus at the frame centre (836, 470.5), the optical axis at
  pp (836, 470.5 - 1000 * 3.1 / 10.8) = **(836, 183.46)**.

So the chase pose in my format is `car:0,3.1,10.8,0,0,1000,836,183.46`, with `car` = the frame
F at the pivot `to_global(BODY_PIVOT)`. The spine's `Cam.chase(car_xf)` must produce exactly that
(and use the same near plane as the speeder camera: `_chase_near` = the camera's near at setup).

The blend (S27):
1. 47.8-50.6: car-space keys from `car:-6,1.5,18,0,0,1000,836,300` to the chase key, smootherstep
   (zero velocity and acceleration at the end). Orientation = F throughout (yaw 0, pitch 0 in car
   space), f constant 1000; only the offset and pp v move. The car never leaves the frame.
2. 50.6-52.0: the exact chase pose every frame (1.4 s of identity, so the eye settles).
3. Conditions the path must meet at t 52.0 (else the snap jumps): roll 0 and `_visual_bank` 0;
   `aim_yaw` = heading and `aim_pitch` = the nose pitch so `reset_attitude` does not tilt the
   frame; nothing within 12 m of the boom (the sweep would pull the camera in: the hand-over
   point must be in open canyon air, I propose about (110, 284, z 12), 40 m above the L4 deck, which also clears the viaduct deck (262.4) by 20 m; to be checked against the flight colliders);
   the car's pitch at most 8 degrees and nearly constant over the last 1.4 s (the self-righting
   with idle 10 levels a pitched car within about 1 s: set `_steering_idle = 0` for the 0.65 s grace).
4. The bars slide out 49.4-50.2 (eased); the hint "W  throttle    MOUSE  steer" fades in at 49.6,
   stays until the first W press or 4 s; the speeder HUD (`cam.hud`) appears at 52.0.
5. Sim.t: frozen at SIM_T0 + s while scripted; at 52.0 it is SIM_T0 + 44.386 and runs free.
   The speed at 52 is the path's derivative; with W not held the car brakes at 32.5 m/s2, which
   the hint covers.

---------------------------------------------------------------------------------------------

## 6. Timeline data (draft, not run)

```gdscript
# getaway/timeline.gd -- DRAFT, NOT RUN (owner: shots). Times in screen seconds t.
const BEATS := [
	["TABLE", 0.0, 6.2], ["RUN", 6.2, 12.2], ["IGNITION", 12.2, 17.0], ["HALL", 17.0, 23.0],
	["VESTIBULE", 23.0, 26.5], ["GLASS", 26.5, 34.0], ["DIVE", 34.0, 43.0],
	["PULL_OUT", 43.0, 49.0], ["HANDOVER", 49.0, 52.0],
]
const SHOTS := [   # [id, t0, set]; a shot ends where the next begins
	["S01", 0.0, "hall"], ["S02", 3.4, "hall"], ["S03", 5.2, "hall"], ["S04", 6.2, "hall"],
	["S05", 8.6, "hall"], ["S06", 10.4, "hall"], ["S07", 12.2, "hall"], ["S08", 13.4, "hall"],
	["S09", 16.0, "hall"], ["S10", 18.2, "hall"], ["S11", 19.8, "hall"], ["S12", 21.6, "hall"],
	["S13", 23.0, "hall"], ["S14", 24.8, "hall"], ["S15", 25.6, "hall"], ["S16", 26.5, "city"],
	["S17", 28.4, "city"], ["S18", 30.2, "city"], ["S19", 32.0, "city"], ["S20", 34.0, "city"],
	["S21", 35.8, "city"], ["S22", 37.6, "city"], ["S23", 39.2, "city"], ["S24", 41.0, "city"],
	["S25", 43.0, "city"], ["S26", 45.4, "city"], ["S27", 47.8, "city"],
]
# P1 variant: replace S15 and S16 by ["P1G", 25.6, "hall"] (the hall placed on the tower; the
# set switch to "city" happens inside the shot when the camera crosses the glass, t about 27.25).
const RATE := [    # [t, rate], piecewise linear; s(52) = 44.386
	[0.0, 1.0], [19.5, 1.0], [19.9, 0.25], [21.2, 0.25], [21.6, 1.0],
	[25.6, 1.0], [26.5, 0.1], [28.4, 0.06], [30.2, 0.06], [30.4, 0.0], [31.6, 0.0],
	[32.0, 0.1], [33.6, 1.0], [52.0, 1.0],
]
const QTES := [    # [id, kind, key, t_open, t_close, hold_seconds, label]
	["Q1", "hold", KEY_SPACE, 13.8, 15.8, 1.0, "HOLD  SPACE"],
	["Q2", "tap", KEY_SPACE, 18.6, 19.7, 0.0, "SPACE  LIFT"],
	["Q3", "tap", KEY_SPACE, 23.4, 24.7, 0.0, "SPACE  PUNCH IT"],
	["Q4", "dodge", KEY_D, 36.2, 37.4, 0.0, "D"],
	["Q5", "dodge", KEY_A, 39.6, 40.8, 0.0, "A"],
	["Q6", "hold", KEY_E, 43.4, 45.2, 1.0, "HOLD  E  PULL UP"],
]
const T_GLASS := 26.5
const T_HANDOVER := 52.0
const SIM_T0 := 0.0   # TO BE SET by the outside owner: the Kreuzung train (scripts/actors/train.gd,
                      # PERIOD 32, SPEED 12.5, visible only while s_tip is in 48 .. -4 - length)
                      # must have its locomotive over the car's arcade opening at t 46.6, i.e. at
                      # Sim.t = SIM_T0 + 38.986.
const CAPTIONS := [ # [t0, t1, text]; lower left
	[0.5, 3.0, "THE HIGH TABLE. TEN TO MIDNIGHT."],
	[3.7, 5.0, "THE HOUSE HAS NOTICED."],
	[37.8, 39.0, "FOUR HUNDRED METRES. ONE WAY DOWN."],
]
const TITLE := [30.4, 31.8, "THE GETAWAY"]
const BARS := [0.0, 49.4, 50.2]   # on from t 0; slide out 49.4 .. 50.2
const HINT := [49.6, "W  throttle    MOUSE  steer"]
```

Every QTE window: S08 13.4-16.0 holds Q1 (opens 0.4 after the cut, closes 0.2 before the next);
S10 18.2-19.8 holds Q2; S13 23.0-24.8 holds Q3; S21 35.8-37.6 holds Q4; S23 39.2-41.0 holds Q5;
S25 43.0-45.4 holds Q6. A hold window of 2.0 s with 1.0 s to hold leaves 1.0 s of reaction.

The camera of each shot as a pure function (for `getaway/shots.gd`, draft, not run):

```gdscript
# DRAFT, NOT RUN. Cam.* as specified in DESIGN.md section 5 plus Cam.win / Cam.car / Cam.carh.
static func pose(c) -> Dictionary:
	var u: float = c.su
	match c.shot:
		"S01": return Cam.mix(Cam.hall(-4.2, 6.2, -41.2, 28.93, 8, 1950, 900, -286.06), Cam.hall(-4.0, 6.0, -41.8, 29.74, 8, 2300, 900, -433.15), smooth(u))
		"S02": return Cam.mix(Cam.hall(0.6, 2.3, -46.6, -88, 0, 1800, 836, 760), Cam.hall(0.6, 2.3, -46.6, -88, 0, 2000, 836, 790), smooth(u))
		"S03": return Cam.mix(Cam.hall(1.6, 1.3, -46.2, -78, 0, 2400, 836, 850), Cam.hall(1.6, 1.3, -46.2, -78, 0, 2400, 836, 810), smooth(u))
		"S04": return Cam.mix(Cam.hall(0, 14, -2, 0, 0, 1250, 836, 40), Cam.hall(0.6, 12.5, -5, 0, 0, 1300, 836, 90), smooth(u))
		"S05": return Cam.mix(Cam.hall(8.6, 1.3, -34, -35, 0, 1250, 836, 470), Cam.hall(8.0, 1.3, -33.5, -35, 0, 1250, 836, 470), u)
		"S06": return Cam.mix(Cam.hall(0, 0.8, -15.5, 22, 0, 1250, 836, 470), Cam.hall(0.2, 0.8, -16, 22, 0, 1300, 836, 470), smooth(u))
		"S07": return Cam.mix(Cam.carh(c.car, -2, -0.15, 6, 6, 0, 1100, 836, 520), Cam.carh(c.car, -2, -0.25, 5.2, 6, 0, 1150, 836, 530), smooth(u))
		"S08": return Cam.hall(0, 3.1, 0, 0, 0, 2600, 1068, 450)
		"S09": return Cam.mix(Cam.hall(4.4, 2.3, -15.5, -6, 0, 1250, 836, 540), Cam.hall(4.2, 2.1, -19.5, -6, 0, 1250, 836, 540), u * u)
		"S10": return Cam.shake(Cam.hall(6.5, 1.1, -36.5, -25, 0, 1250, 836, 470), c.t, bump(c.t, 18.9, 0.3) * 3.0)
		"S11": return Cam.mix(Cam.hall(9.2, 2.7, -48.8, -94.7, 0, 2000, 836, 596), Cam.hall(9.2, 2.7, -48.2, -94.7, 0, 2000, 836, 596), u)
		"S12": return Cam.mix(Cam.hall(-3.5, 5.5, -40, 5, 0, 1100, 836, 600), Cam.hall(-3.0, 5.2, -43, 5, 0, 1100, 836, 600), 1.0 - (1.0 - u) * (1.0 - u))
		"S13": return Cam.mix(Cam.carh(c.car, 0.8, 1.6, 13, 0, 0, 1250, 836, 430), Cam.carh(c.car, 0.6, 1.4, 10, 0, 0, 1250, 836, 440), smooth(u))
		"S14": return Cam.hall(0, 2.2, -162, 180, 0, 2600, 836, 470)
		"S15": return Cam.mix(Cam.win(0, 3.4, 15.5, 0, 0, 1000, 530, 620), Cam.win(0, 3.4, 14, 0, 0, 1000, 530, 620), 1.0 - (1.0 - u) * (1.0 - u))
		"S16": return Cam.shake(Cam.mix(Cam.win(0, 3.4, -14, 180, 0, 1000, 530, 620), Cam.win(0, 3.6, -16, 180, 0, 1000, 530, 620), smooth(u)), c.t, bump(c.t, 26.5, 0.35) * 4.0)
		"S17": return Cam.mix(Cam.style(-68.5, 480.5, -62, 325, -15), Cam.style(-68.0, 480.3, -61.2, 325, -19), smooth(u))
		"S18": return Cam.style(-12, 480, 200, 345, -14)
		"S19": return Cam.car(c.car, 0, 2.3, 1.8, 0, 15, 800, 836, 470)
		"S20": return Cam.free(-75, 528, -52, 180, -89, 60)
		"S21", "S23", "S25": return Cam.chase(c.car)
		"S22": return Cam.mix(Cam.style(-128, 392, -30, 62, 5), Cam.style(-128, 380, -30, 62, 5), u)
		"S24": return Cam.mix(Cam.free(-70, 228, -22, 0, 72, 65), Cam.free(-70, 232, -22, 0, 66, 65), smooth(u))
		"S26": return Cam.mix(Cam.style(0, 249.2, 137, 0, 0), Cam.style(6, 249.2, 137, 0, 0), smooth(u))
		"S27":
			var k: float = smoother(clampf((c.t - 47.8) / 2.8, 0.0, 1.0))
			return Cam.mix(Cam.car(c.car, -6, 1.5, 18, 0, 0, 1000, 836, 300), Cam.chase(c.car), k)
	return Cam.chase(c.car)
# smooth(u) = u*u*(3-2u); smoother(u) = u*u*u*(u*(6u-15)+10)
# bump(t, t0, w) = 1 - smoothstep(0, w, t - t0) for t >= t0, else 0
# Cam.mix of two poses: positions and pp linear, yaw/pitch linear in degrees, f in log space
# (as camera_rail.gd:289); Cam.chase(c.car) == Cam.car(c.car, 0, 3.1, 10.8, 0, 0, 1000, 836, 183.46)
```

S20 and S22's world keys assume the car falls near x -75, d 50..58. If the path moves the fall
line by more than about 8 m, shift those two keys by the same vector (they are world keys on
purpose: the camera must not follow the car there, the car must leave it).

---------------------------------------------------------------------------------------------

## 7. Bars, captions, title, prompt zones

- **Cinema bars:** 64 px top and bottom (active frame 1672 x 813, about 2.06:1), colour #070b0e,
  on from frame 0, slide out 49.4-50.2 (smooth). Every composition above keeps its focus in
  v 64..877. The bars are the "comic panel" edge; no panel borders inside the frame.
- **Caption boxes** (at most three; scene-menu font Bahnschrift, 15 px caps, text #b9c7c9 on
  panel #0b1116 at 95 %, 1 px frame #3c5764, 10 px padding), lower left, 24 px from the left
  edge, bottom of the box 12 px above the lower bar:
  1. S01, 0.5-3.0: `THE HIGH TABLE. TEN TO MIDNIGHT.`
  2. S02, 3.7-5.0: `THE HOUSE HAS NOTICED.`
  3. S22, 37.8-39.0: `FOUR HUNDRED METRES. ONE WAY DOWN.`
  (each fades in 0.15 s, out 0.2 s; never across a cut)
- **Title card** (one): S18, 30.4-31.8, `THE GETAWAY` in the deco capitals of
  `press/letters.gd shapes()`, amber #f2a04e, cap height about 46 px (5 % of the frame: not
  "overly large"), letter-spaced, centred in the sky above the crown (v about 120), fade 0.2 s.
- **Quick-time prompts** live IN the lower bar (y 877..941), so they never cover the action; a
  small panel (#0b1116, 1 px amber frame, the key glyph in amber #f2a04e, label #b9c7c9), placed
  by shot away from where the car moves:
  | QTE | shot | prompt position in the bar | the action is |
  |---|---|---|---|
  | Q1 hold SPACE | S08 | centre (u 836) | car lower right, beams up the middle above the bar |
  | Q2 tap SPACE | S10 | left third (u 280) | car in the upper left-centre, gambler right |
  | Q3 tap SPACE | S13 | centre | car's rear centre above the bar (it rises away) |
  | Q4 D | S21 | right third (u 1390): the way he must go | car centre, wall along the bottom |
  | Q5 A | S23 | left third (u 280) | same |
  | Q6 hold E | S25 | centre | car centre |
  A hold shows a thin amber fill bar under the glyph; a miss greys the panel (#3c5764) for 0.3 s.

---------------------------------------------------------------------------------------------

## 8. What has to be built for these shots (per owner)

**hall set (`getaway/hall/*`):**
1. The window in the recess back wall at d 165: exactly the tower window in window space
   (section 4), foot on the floor, the city behind it lit like `outside.gd` (P0). Needed by
   S13, S14 (seen from behind: no), S15.
2. Optional, strongly wanted: the inner rings 5..8 of the tower's nested arch echoed in the recess.
3. The far zone's south wall: the arch wall's back face at d 65.1, x -22..52, y 0..34, with the
   arch opening (x -6.05..6.38, apex 14.15) (S14).
4. The plinth at (4.0, 0, -26.5) (see 9.1), x 2.6..5.4, d 23..30, height 0.4, `layers = 1 << 19`
   for any painted floor ring.
5. Patch the two specks: the dais' left foot seen from S10 (frame about u 420..540, v 380) and
   left of the arch's west jamb seen from S12 (about u 140..260, v 610..650). Exact poses above.

**cast:** detective seated (S01), head lift (S01-S03), cards down, kick-back stand-up 0.4 s,
run, vault (0.8 s), seated driving; house men A and B at the landing then walking down;
players standing and ducking (S08, S11); 3-5 scattering guests in the entry frame (S08);
the gambler's head turn (S05); the terrace doorway pair falling aside (S16) and the rail men
ducking (S17).

**car:** lamps flare and beams (S07, S08, S09), turbine spin (S07), rear light bar (S27), the
car readable from behind (S09, S13, S15), from the side (S11) and from below (S17, S24).

**fx:** cards and chips (S11), crack pattern and burst (S15, S16), shards (S16-S19), flare
(S16, t-based), speed streaks (S21, S23, S25), sparks for Q4/Q5 misses, a 0.5 m clear tube
around the P1 camera path.

**outside:** the hole in the tower glass (S16 on), the terrace figures driven by s, SIM_T0,
VALMONT's lit door dimmed in S18 (it competes with the window as a second warm focus), and
checking that nothing stands at the S20/S22/S24 camera points and on the S26 line.

**spine:** `win:`, `car:`, `carh:` spaces; `Cam.chase` identical to speeder/camera.gd:203-227;
the table stage at stage_b 1 for S01; mirror on in the hall, off outside.

---------------------------------------------------------------------------------------------

## 9. Corrections to DESIGN.md

1. **The car display spot (section 3, "about (4.5, 0, -25)")** puts a 2.4 m wide car partly
   outside the entry frame: its right side projects to u 1741 > 1672 (`project()` of the entry
   pose). Proposed (4.0, 0, -26.5): the car stays inside (u 1314..1643, v 546..737), still on the
   empty floor right of the medallion. A proposal, the lead decides.
2. **"VESTIBULE ... climbing to window height"**: with the window frame of section 4 the glass
   foot is the hall floor (win y 0 = hall y 0 = terrace y 480). The car needs no climb; it
   descends from the table hop (about y 3.5) to the impact height (y about 2).
3. **The chase camera (section 3, vehicle):** verified at `speeder/camera.gd:203-227`; to add:
   the frame is `_flight_frame` only while flying upright (`roadster.gd:28-29`), the boom is
   `_distance` lerped (exact only on a snap), the view frame carries the bank follow
   (`roll.angle + _visual_bank`), and the frustum offset puts the pivot at the frame CENTRE: the
   chase is f 1000 with pp (836, 183.46), NOT scene 1's off-centre (530, 440).
4. **The train (section 3, the Kreuzung viaduct):** it does not cross the whole viaduct. It is
   shown only while its nose is between s 48 and -4 - length on the track (`scripts/actors/
   train.gd:20-26, 83-100`), i.e. inside scene 1's frame, and hidden the rest of its 32 s period.
   "Threads an opening while the train crosses above" is only possible in that stretch, which by
   the brief's own numbers lies at about x -20..10, d -38..-18 (my projection of the concept
   anchors, not measured). The pull-out therefore goes SOUTH-EAST from the tower's foot to about
   (-1, 249, d -25) (where the viaduct line d = 0.667 (x - 37) meets the line from the dive), and
   through scene 1's own picture (S26).
5. **The table pose** is keyed values `[x, y, z, pitch, f, uT, vT]` (`camera_rail.gd:101`), not a
   pose; resolved by `pose_of` (:294) it is `hall:-4.2,6.2,-41.2,28.93,8,1950,900,-286.06`, and it
   PITCHES 8 degrees (the only hall view that does).
6. **Lantern:** not mine; read_hall already notes `stairs.gd:56-59` (d 49.85, not 42.5).
7. **The style lens** (section 5, `style:`): verified: f 1000, pp (530, 440 - 1000 tan(pitch)),
   capped at 1.3 frame heights = +-50.7 degrees (`openworld/fly_cam.gd:37, 111-121, 281-283,
   384-388`; `scripts/builder.gd:37-41`).
8. **`--gw-cam` formats** (section 5) need `win:`, `car:` and `carh:` for this shot list (section 1).

---------------------------------------------------------------------------------------------

## 10. Questions only the user can answer

1. "Scene 1" = the Kreuzung painting (the lead's call). The pull-out flies THROUGH that exact
   picture (S26). Is that the reference they meant, and do they like seeing it?
2. The glass: the hard match cut (P0, built first) or the bullet-time orbit through the glass
   (P1)? Both are specified.
3. The freeze with the title card on the wide painting: yes, and is "THE GETAWAY" the title?
4. The three captions (English, dry): keep, change, or none?
5. The dive's look-down chase shots (S21, S23) and S24 break the "verticals vertical" rule on
   purpose. Acceptable as the one exception?
6. Cinema bars at about 2.06:1 (64 px): wanted, thinner, or none?

---------------------------------------------------------------------------------------------

## Storyboard

`C:/code/darkdeco/screenshots/getaway/storyboard_01.png` (S01-S15, the hall) and
`storyboard_02.png` (S16-S27, outside). Every tile is my chosen camera on today's geometry
(new renders in `screenshots/getaway_work/cine/`, reused scout renders where the camera is the
same: `hall/a_table`, `e_high_shift`, `f_behind_slots`, `a_entry`, `g_recess_reverse_long`,
`f8_DE_wall_s200`, `f_scene1`), with the bars, the caption boxes, the title and the prompt
panels drawn where they will be, a thin amber outline where the car will be (nominal path,
6.0 x 2.4 x 1.5 m), and the planned window drawn on S15 / S16. Scratch scripts:
`C:/Users/slein/AppData/Local/Temp/claude/s/551461333158/scratchpad/getaway/cine/` (`cine.py`
lens math, `shots.py` the table, `board.py` the sheets, `run.py` the renderer).

What I saw on the sheets (my own review, before any judge):
- Read as the painting today: S01, S02, S04, S05, S06, S08, S09, S10, S11, S12, S16, S17, S18,
  S20, S22, S26. S17 is a strong panel already: the two rail men are black silhouettes against
  the lit window.
- Only a placeholder today (they need the new geometry to become paintings): S13 and S15 (the
  recess is plain haze until the window exists), S14 (needs the south wall), S19 (no near-black
  until the car's hood and his hat are in the bottom of the frame).
- Flat on purpose but weak in values: S19, S20, S22 have no near-black at all (median luma
  0.23-0.27, 0 % under 0.09), the open-world haze lifting everything at these distances. The
  car's own silhouette is the only planned dark mass there; if that is not enough, the outside
  owner adds a dark foreground slab (a corner of the tier) rather than me moving the camera.
- S03's seated figure on the board is a player (chair 3, he has the drawn face of the existing
  players); in the scene the detective sits there, faceless.
- S27: the hand-over view must be re-checked once the path exists (see S27).
- S21 / S23 are rendered with a free camera aimed at the car and the sheet rotates them 180 deg;
  the real chase frame has its optical axis straight down the car's nose with the principal
  point at (836, 183): the same picture within a few pixels at the centre.

---------------------------------------------------------------------------------------------

# R3. Round 3, t 32.0 to the hand-over (owner: camout; the older text above stays)

RATE, the tap windows T2..T4, T_GLASS, T_HANDOVER and SIM_T0 are UNCHANGED (shots_events.py: 0
flags). Only cuts moved: S23 37.85 -> 38.15, S25 40.92 -> 42.62, S26 43.30 -> 43.55. mood.gd
DIVE_T1 43.3 -> 43.55 (the dive's proscenium lasts to S25's end).

| id | t | space / lens | what | changed this round |
|---|---|---|---|---|
| S19 BRINK | 32.00-33.30 | world look, f 1300 -> 1400 | side-on from the west: rail, tip | - |
| S20 DROP | 33.30-34.25 | world look, f 950 | it falls away down the face | - |
| S21 NOSE1 | 34.25-35.20 | world from car frame (_carlook), f 1250 | back up at him: lamps, red sky | - |
| S22 FALL1 | 35.20-38.15 | world down (_fall), f 760, car pinned (560, 380) | T2; tooth 1's lip under the nose; dodge 1 jinks right past it (37.0-38.1) | pinned 50 px higher (band clear); 0.3 s longer so the jink plays out |
| S23 LEDGE | 38.15-39.30 | world look, f 1500 | head 400 passes at 38.66; a T2 miss scrapes there: shake 0.35 deg, 0.22 story s | cut later; miss shake |
| S24 FALL2 | 39.30-42.62 | world down (_fall_out), f 760, eye 3.2 m out on the open (south) side, follows 0.6 of the slide, car pinned (600, 330) | T3, dodge 2 jinking right past tooth 2 (the tooth beside the car, not under it), T4; a T3 miss scrapes at 42.44: shake 0.5 | new camera; now carries T3 + dodge 2 + T4 (no cut 40.92) |
| S25 NOSE2 | 42.62-43.55 | _carlook f 1150, head at (880, 250) | the pull-out from the nose, the world turns | short (0.93 s); head moved right to match S24's last car position and push the slit panels off the right edge |
| S26 | 43.55-45.60 | car, f 950 -> 1000 | the chase through the bottom of the pull-out | starts later |
| S27 scene 1 | 45.60-47.10 | Cam.style(0, 249.2, 137) sliding 2 m, f 1000 -> 1700 (smoothstep) zoomed about frame (620, 440) | the car under the arcade below the train | the push-in (S27_F, S27_ZOOM) |
| S28 | 47.10-51.997 | _climb: level (yaw only) camera 15 -> 12 m behind, 2.2 left, 3 up, on a bearing half way between the car's and a slow reference (108 -> 78 -> 88); trails the car's height by up to 5 m in the climb; the car held at (836, 560..600); smootherstep from 49.85 to 50.80 into Cam.chase(carh_xf(car)) (the speeder's chase of the LEVEL car) | opening 2 (47.70), the climb banked left, the roll right over N2, the run east; a T4 miss: the eye keeps the hit line's height (the car rises into the soffit in frame), shake 0.5 | new |

Facts the cameras rest on:
- Opening 2 (36.7, 251, d 2.1) is NOT visible from scene 1's pose: it projects at u ~794, behind
  the near tower with the stairs. S27 therefore shows the car under the visible arcade below the
  train and cuts at 47.10 as it reaches that tower; S28 carries the passage from behind. Moving the
  painting's camera ~16 m west would reveal it; the brief forbids another place.
- The director eases S28 into Cam.chase(c.car) from 50.80; S28 already IS the chase of the level
  car there, so the ease only adds the car's own pitch and roll (roll +12 at 50.8, 0 at 52.0).
- Misses (`_scrape`): a bump on c.s from Path.EVENTS scrape_T2 / scrape_T3 / scrape_T4, zero on a
  hit: pure.
- Prompt band (u 466..1206, v 740..800): probe and frames: the car is clear of it in S22 (pinned
  380) and S24 (pinned 330). In S24 the tower's ring-2 lit slit runs under the band (asked the
  outside owner on the board to dim it).

---------------------------------------------------------------------------------------------

## R3-IN. Round 3, the hall and the glass beat (owner camin, 2026-12-10)
Story time is unchanged before t 32 (RATE untouched): every event keeps its t; `shots_events.py`
ends with 0 flags. New shot ids: S07B and S16B. MATCH_PP is now (836, 556) (the window centred
in S15 and S16; the match stays exact because both use it).

| id | t | camera (shots.gd) | why |
|---|---|---|---|
| S07 | 11.90-13.00 (+G1 wait) | Cam.look from (8.0, 1.9, -21.5) -> (7.6, 1.85, -22.0) at the house men (-8.5, 1, -42), f 1500 -> 1560, men at u 1060 | seated close from the right rear, his hat mid-frame, the house men on the stair foot behind him; the car's dark tail fills the prompt band (calm). Starts 11.9: he is seated from s 11.6 |
| S07B | 13.00-14.50 | Cam.look from (5.6, 0.95, -34) -> (5.45, 1.25, -34.3) at the lamps' middle (3.45, 1.22, -29.7) (+0.3 m as it lifts), f 1400 -> 1520 on the flare, lamps at (836, 450); shake 0.12 deg for 0.35 s at 13.42 | THE ANSWER TO F: cut on ignite (0.1 s after the key), low ahead of the nose; the lamps flare in the middle third (peak 13.82), the lift glows, it rises at us. Behind it the hall's black south end wall (south_wall.gd): a natural dark surround |
| S08 | 14.50-17.00 (+G2 wait) | the concept frame, unchanged | the lift ends, beams up the hall; G2 |
| S09 | 17.00-18.613 | unchanged | the launch; the house men dive at s 18.1 / 18.25 on the stair foot, left (small) |
| S10 | 18.613-19.70 | Cam.look from (-1.4, 0.7, -36.0) at (0.6, 2.6, -47.0), f 1100, at (836, 430); shake as before | low left of the line looking north: it leaps in over our right shoulder and climbs INTO the picture toward the table and the chandelier; the slot machines are behind the camera (the warm 14 % is gone) |
| S11 | 19.70-21.20 | hall (9.2, 2.7, z -47.6 -> -50.4), yaw -94.7, f 1850, pp v 596 | slides with the car so the cards' arc (from s 18.996) is in the right half |
| S12 | 21.20-22.70 | hall (-3.2, 4.3, -40.5) -> (-2.8, 4.1, -43.0), yaw 6, f 1100, pp v 520 | lower: the space under and behind the chandelier (y 2..4) is in the frame |
| S13 | 22.70-24.50 | carh (0.4, 1.0, 18) -> (0.3, 1.1, 15), f 1900, pp v 500; mood GRADE gain 0.9, contrast 1.08, vignette 0.3 | long lens: the window large behind the car; starts in the great arch's opening |
| S14 | 24.50-25.40 | as before, pp v 620 | less floor; now 0.9 s (rule: no shot under 0.9) |
| S15 | 25.40-26.5035 | as before with MATCH_PP (836, 556) | centred, ends on the match pose |
| S16 | 26.5035-27.75 | win (0, 4.4, -14) -> (0, 4.8, -10.5), yaw 180, f 1000 -> 1150; shake as before | first frame = the match; then a push IN on the burst |
| S16B | 27.75-28.85 | Cam.look in "win" from (3.3, 6.5, -6.6) -> (3.7, 6.7, -7.6) at (-0.1, 5.6, -2.0) -> (-0.1, 5.5, -3.2), f 1150, at (800, 470); GRADE gain 0.88, vignette 0.3 | the close panel inside the shard cloud: the nose, both lamps, the shards with their rims, his hat, the broken window lit behind |
| S17 | 28.85-30.20 | unchanged | over the rail |
| S18 | 30.20-32.00 | unchanged; mood VEILS: a soft haze ellipse (#3c5764, 0.62) over VALMONT's lit door at (1018, 752) r (105, 175) | the casino's window stays the warm point; the title as before |

Checks: hole test (gap colour, backstop hidden) of S07, S07B, S08, S10, S11, S12, S13, S14, S15:
0.00 % magenta (`screenshots/getaway_work/camin/hole_*.png`, `hole15_*.png`). Still against live
at t 13.85: 0 px differ. Strips: `ign_strip.png`, `hophit_sheet.png`, `hopmiss2_sheet.png`,
`glass2_sheet.png`, `board_final.png` (posted camin_01..06).
Still weak: S16 / S16B are hot (the lit pane is a large warm area); S12's cards are specks; the
house men's dive is small and far left in S09; the T1 miss's clipped tier shows only at the top
edge of S11; S13's floor is still a grey band.

Checked (frames in screenshots/getaway_work/camout/): probe_t008.00 (hall, shots_probe), hit1 / hit2
(live, all hit, t 32-52.5, lite city), miss1 / miss2 (live, all miss), pure_t047.55 / pure_t051.90
(stills = live: 0.000 % over 8). No SCRIPT ERROR from getaway files in any of them; selftest PASS
(25/0); shots_events 0 flags. Posted: camout_01 (first S28 strip), camout_02 (all hit), camout_03
(the hand-over strip), camout_04 (all missed).

Still weak:
- S27: the car under the arcade is a dark 50 px shape; its lamps do not carry at 150 m (car owner).
- S24 / S25: the tower's ring-2 lit slit runs under the prompt band in S24 and fills about a quarter
  of S25 (asked the outside owner to dim it, board). Tooth 2 reads as a small dark block with two
  lamp dots near the vanishing point, not yet as a deco form.
- S23 LEDGE: the car is still small at 50 m (f 1800 now), so a T2 miss is a small spark.
- The ground never rushes up; no frame holds tower, car and street together (judges' (b)).
- RATE untouched (no dip at the LEDGE, no earlier dodge 1): every cut that needed room was moved
  instead, so nobody else's times changed.
