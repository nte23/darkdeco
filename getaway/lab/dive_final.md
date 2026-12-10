# THE DIVE, final cut (t 32.0 - 43.3): notes for the camera owner

Module: `getaway/lab/dive_final.gd` + `getaway/lab/dive_final_paint.gd` (painted cards).
Load: `--extra=--gw-mods=car,cast,fx,mood,ui,res://getaway/lab/dive_final.gd`.
Board: `screenshots/getaway_work/dive/board_final.png` (16 stills, `--gw-city=lite`, all hit; posted as
`C:/code/darkdeco/screenshots/getaway/dive_01.png`). Frames: `screenshots/getaway_work/dive_final/b_t*.png`.

## Where it comes from
- **Base: board 3 ("the driver").** Both judges picked it (play 7-8, fall 7). Its rhythm is kept: shoulder, then
  nose, then shoulder, then nose. The car stays big where the player must act.
- **From board 2 ("the wall"):** BRINK (32.0-33.3) and DROP (33.3-34.25) unchanged. Both judges chose them as
  the strongest painting frames, and they link to S16-S18. LEDGE (37.85-39.3) comes from board 2 too, but the
  camera is lower and closer, and lamp halos are added so the car reads as a car.
- **From board 1 ("the abyss"):** the flat haze veils at fixed heights and the thinner city fog in the shots
  that look down. The lit strip on the tooth follows the painting judge's note on board 1's lit-strip diagonal.
- **Board 3's profile pair (C4) and the HANDS close-up (C5) are cut.** Both judges disliked them: the fall
  turned into sideways flight, and the hat sat under the prompt. They are replaced by board 2's LEDGE and a
  wider shoulder shot.

## Shot table (cuts 33.30, 34.25, 35.20, 37.85, 39.30, 40.92; S19's 32.0 and S25's 43.3 unchanged)
Car pivot frame (path.gd): -Z nose (down), +Y roof (east), +X right (south). Lens: f px, pp / pinned point in the
1672 x 941 frame.

| shot | t | pose | lens | for |
|---|---|---|---|---|
| BRINK | 32.00-33.30 | `Cam.mix(Cam.look((-99,487,-47) -> (-75,484,-60), 1300, (760,470)), Cam.look((-99,487.5,-46) -> (-75,483,-58), 1400, (800,470)), smoothstep(u))` | 1300 -> 1400, pitch 0 | side-on from the west: rail, tip, the broken arch window, shards, the beam out over THE COURIER |
| DROP | 33.30-34.25 | `Cam.look((-84,489,-47), car.origin, 950, (900,470), pitch 50)` | 950 | held over the terrace edge: it falls away down the face, the terrace a dark-framed overhang |
| NOSE1 | 34.25-35.20 | car space: eye (1.0,2.1,-9.5) -> (0.9,2.0,-8.2) smoothstep, looking at HEAD + (0,0.15,0) = (-0.44,0.77,0.85), up = car +Y | 1250, head at (836,400) | he comes at us: lamps, the round window, the red sky |
| FALL1 | 35.20-37.85 | WORLD: `ze = Z_LINE1 (-57)` (the camera does NOT follow the dodge); eye = (car.x+2.2, car.y + lerp(9.0,7.8,sm(u)), ze+0.3); fwd = norm(0,-1,0.10); up hint +X (east up, south right); pp solved so (car.x, car.y, ze) lands on (560,430) | 760 | T2: over his shoulder down the fall, the wall a near-black slab on the left, the lit lip of tooth 1 straight under the nose; dodge 1 moves the car to screen right past it (37.75) |
| LEDGE | 37.85-39.30 | `Cam.look((-114,372,-30), car.lerp((-78,404,-52),0.40), 1500, (800,400), pitch -14)` (a pan from a fixed place) | 1500 | the stepped heads in profile, the lit lip, the clock tower and the red sky; the car comes down at us with its lamps and slides past y 400 (38.66) |
| FALL2 | 39.30-40.92 | as FALL1 with Z_LINE2 (-50.5), follow 0.15 (`ze = lerp(-50.5, car.z, 0.15)`), pinned at (640,420) | 760 | T3: the same picture as T2 on purpose (same threat, same key), the lit slit of the ring-2 pier streaming past on the left |
| NOSE2 | 40.92-43.30 | car space: eye (1.4,2.3,-8.8) -> (1.0,2.0,-7.6) smoothstep, at HEAD + (0,0.15,0), head at (600,250); then origin.z -= 0.35 * (car.z - Z_LINE2) * (1 - smoothstep(41.5, 42.4, t)) | 1150 | dodge 2 with the camera lagging the slide, so the car jinks across the frame away from the wall (screen left in this reverse), then catches up; T4 E; the pull-out swings the world |

No cut inside a tap window or in the 0.40 s before one. T2 opens 0.40 s after the 35.20 cut, T3 0.40 s after 39.30,
and T4 0.48 s after 40.92. The shortest shots are DROP and NOSE1 (0.95 s each). The only free gap between T3 and
T4 is 40.85-41.00, so dodge 2 (40.90) always plays in NOSE2.
Screen direction: when the camera looks down the fall (FALL1/2), the wall is on the left and the dodge goes
right. BRINK, DROP and LEDGE look from the west: wall left, void and city right. The two nose shots are reverses
(wall right). Their sky sits at the top, so they read as looking back up at him.
Prompt band (u 466-1206, v 740-800): in FALL1 and FALL2 it lies over the open haze to the west (bottom of frame).
In NOSE2 the car sits upper left, so the band lies over the tower's dark face. One beam end touches the band's
left end.

## The look per shot (post filter; all put back outside the stretch)
| shot | contrast | vignette | gain | haze |
|---|---|---|---|---|
| BRINK | 1.06 | 0.32 | 1.00 | the city's own fog |
| DROP | 1.10 | 0.40 | 0.96 | thinned fog + veils |
| NOSE1 | 1.12 | 0.42 | 0.95 | city fog |
| FALL1 | 1.12 | 0.42 | 0.84 | thinned fog + veils |
| LEDGE | 1.06 | 0.35 | 1.00 | city fog |
| FALL2 | 1.12 | 0.42 | 0.84 | thinned fog + veils |
| NOSE2 | 1.12 | 0.42 | 0.95 | city fog |

Thinned fog in the shots that look down: globals `fog_density` 0.0010, `fog_below` (0.0020, 30, 260, 0) and
`fog_max` 0.55. In the other shots and outside the stretch the module calls `Haze._set_fog(Haze._out_t)`, which
restores exactly what the city had.

## Dressing (all under `d.stage.fx_world` or one canvas layer; built once, moved as a pure function of c)
| piece | what | where it should live |
|---|---|---|
| veils | 6 flat teal planes (#3c5764), 1400 m square, centred (-30, y, 20), at y 452 / 404 / 352 / 306 / 262 / 222, alpha 0.18 -> 0.40; each fades in once the eye and the car are 4-30 m above it; DROP / FALL only | `getaway/ext/` (outside owner) or mood.gd |
| lip lamps (the teeth) | a thin amber (#d08e4d) line on each pier head's front: x -85..-65, at y 400 / z -55.55 and at y 304 / z -45.75. Vertical 0.35 m strips in the side views, flat 0.45 m bands on the crest (y + 4.5) in the shots that look down. Each lights up 95 -> 55 m above its head and goes out 6 m below it | `getaway/ext/`. Better still, a real lamp line on the tower's pier heads (tower owner) |
| lamp halos | two small billboard halos (core #ffecb6, rim #dd933e, 1.5 m) at the lamps, pivot frame (+-0.60, -0.13, -3.40), driven by `car_k.lamp_l` / `lamp_r`; LEDGE only (the car seen from the belly side) | the car module (a halo visible from behind and below) |
| proscenium | near-black #0d141a canvas polygons, layer 89 (under the post filter): DROP corner wedge bottom left; FALL1/2 a slab down the left edge and one down the right; LEDGE a left band; NOSE1/2 a right band. Never in the prompt band | mood.gd (its frame layer 90 already exists) |

## What I ask of the others
- **route (path):** nothing is blocking. If dodge 1 began about 0.3 s earlier in screen time, more of the jink
  would play inside FALL1 before the cut. Today 37.75 shows it clearly, but only at the shot's end.
- **rate keys:** a dip to about 0.3 at 38.5-38.8 (head 400 passing) would hold LEDGE's beat. Room between T3 and
  T4 (T3 closing at 40.75) would let the cut sit before dodge 2, so the dodge could be shown from behind.
- **car:** a halo visible from the belly side (LEDGE); see the table above. In the down shots the car's near-end
  orange marks read as lamps on the wrong end. A dimmer tail light would fix that.
- **cast:** a lean right and the head turned toward the tooth before each D, and the arms pulling back at E.
- **fx (streaks):** the streaks are drawn from shots.gd's camera (fx runs before this module). Once the cameras
  are ported they will match. Sparks at a miss scrape (T2 / T3) are what shows a missed tap on screen. They were
  not checked here: the board is all hit.
- **tower:** the ring-2 lit slit panels fill a third of NOSE2's end frame (43.0), which is over the 6 % warm
  budget. A dimmer slit below L6 would fix it.

## Purity
Live fixed-step run from 35.4 (`live.py --at 36.2,38.6,40.2,41.9,43.5`, frames `pure_t*.png`):
- 36.2 is identical to the still, pixel for pixel.
- 38.6 is identical (0.004 % of pixels over 8) to the still with `--gw-q=all-miss`. In the live run the ui left
  T2 unpressed, so it counted as a miss and the car scraped.
- 43.5 (outside the stretch, after the module switched off) differs from the miss still only in the fx streak
  lines. The fog and grade are fully restored.

## What is still weak
- Tooth 2 is hidden under the car in FALL2. Its lip comes on only within 95 m, and the car's body covers it. Only
  the ring-2 lit slit tells the threat.
- The ground never really rushes up, and the viaduct is not shown inside the stretch. The down shots show the
  generated blocks under teal haze. The veils add steps but still read as mostly one teal.
- Dodge 2 is seen only from the nose (reverse), so its screen direction is the mirror of dodge 1.
- No miss frames were judged, so there is nothing yet on what a missed tap looks like.
- LEDGE's car is still small (about 80 px).
