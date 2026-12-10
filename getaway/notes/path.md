# The getaway: the hero car's path (owner: path)

Status: **BUILT (2026-12-09); the tail re-laid over the planned high line (2026-12-10, A.8).**
`getaway/path.gd` is the real path; section A below says what
was built, where it leaves the draft (sections 0-12, kept for the reasoning and the obstacle
numbers) and what the check measured in Godot. Where A and a later section disagree, A is
true. The plan drawing `C:/code/darkdeco/screenshots/getaway/path_plan_01.png` shows the draft
(the hall part is now a straight diagonal, section A.2).

Files: `getaway/path.gd` (the path), `getaway/path_check.gd` (the collision check, a module),
`getaway/tools/path_check.py` (runs it), `getaway/tools/path_times.py` (events in s and t),
`getaway/tools/path_sheet.py` (the strip with plain check cameras).

---------------------------------------------------------------------------------------------

## A. As built

### A.1 The contract
`Path.car(s, q) -> {space, xf, v, k}` (DESIGN.md section 5). Space "hall" (hall-local) while
s < EVENTS.glass (the NOSE on the glass), "world" from then on: between the nose and the pivot
on the glass (0.11 story s) the hall keys are evaluated and carried through the window with the
fixed map hall (x, y, z) -> world (-75 - x, 480 + y, -241.94 - z) (`Path.WIN_MAP`), so the car is
already in the city when the picture cuts outside at T_GLASS. q accepts the ctx form
(`{id: {state}}`) or plain strings; only `state == "miss"` changes anything; "pending" and "hit"
give the clean line; G1 / G2 never change the route. `Path.world_xf(s, q)`, `Path.world_v`,
`Path.samples(q, s0, s1, ds)`, `Path.state(q, id)`, `Path.EVENTS`, `Path.RATE_PROPOSAL`.
k: `engine` (ramps 1.2 s from ignite), `lamps` (0.5 s from 13.4), `lamp_l` / `lamp_r` (the left
lamp dies at the T2 miss scrape), `hover` (smoothstep 14.0..15.0, the lift), `boost` (on from
launch, off over the terrace brake, on again from the pull-out), `damage` (T1 0.25, T2 0.15,
T3 0.15, T4 0.2, each rising over 0.15 s from its scrape), `scrape` (1 at a miss's contact,
falling to 0 in 0.4 s).

### A.2 Where the build leaves the draft, and why
1. **Display spot and heading** (decision 4): pivot at rest (4.0, 1.35, -26.5) (plinth top 0.30,
   skids 0.12, underside 0.42), **heading 350.22**: the nose points at the apex point (0, d 49.7).
   Why: the launch is then ONE straight charge from the plinth over the table (no turn on the
   spot, no 1.26 m pass at the east pier), the beams look up the hall (the concept frame S08
   wants that), and from behind (S06, S09) the car's tail faces the camera. The draft's 205
   (nose toward the entry camera) is void. The hall set's plinth (`getaway/hall/plinth.gd`)
   already uses 350.22.
2. **The hall line is a diagonal**: rest -> take-off (1.98, d 38.2) -> apex (0, 3.81, d 49.7) ->
   landing (-2.24, d 62.7) are on one straight line (9.8 degrees left of the axis), constant
   15 m/s along the axis after a 1.56 s charge at 9.8 m/s2; the far zone brings it back onto the
   axis by d 120 (Hermite, lateral swing to x about -3) and accelerates 3.4 m/s2 to 30.3 m/s at
   the glass as before. The arch is passed at x about -2.4 (1.76 m to the west plinth).
3. **Ignition and launch timing**: ignite s 13.0 (G1 at or before), lamps 13.4, the lift 14.0-15.0
   (pivot 1.35 -> 1.83, hover), the car idles until launch s 17.0 (G2 at or before; the
   car leaves the plinth = DESIGN beat HALL at 17). Everything after the landing is the draft
   shifted by +0.11 s.
4. **Prompt ids**: Q2 -> T1 (the hop), Q4 -> T2, Q5 -> T3 (both dodges D, away from the wall),
   Q6 -> T4. Q1 and **Q3 (the glass variant) are gone** (decision: nothing is asked at the glass).
5. **The players leave the table** (decision 8): the heads are no longer obstacles; chairs,
   table, dais and chandelier are.
6. **Misses deepened after the Godot check**: the draft's T2 / T3 offsets (-4.94 / -5.67 m) did
   NOT touch the real pier heads (0.58 / 0.51 m clear): their faces at x -75 are at d 55.7 and
   45.9, not 55.5 / 45.5. Now -6.2 / -6.85 m (velocities scaled): 0.26 / 0.18 m deep.
7. **Pitch from the speed along the heading** (not the whole horizontal speed), so the sideways
   dodges do not tip the nose; the T1 miss belly kisses the dais edge (0.04 m) and is accepted.
8. **The RATE ends at 1.0** (the draft's 0.725 would make the car jump in speed at the hand-over:
   the director cruises with v * rate, the speeder flies in real seconds).
9. **Hand-over and cruise**: the director keeps the car on `pose + v * rate(T_HANDOVER) * u`
   after T_HANDOVER: that is the path's own extension past its last key when the rate is 1.

### A.3 Events (story s; t under Path.RATE_PROPOSAL; `python getaway/tools/path_times.py`)
| event | s | t (proposal) | place |
|---|---|---|---|
| ignite | 13.0 | 13.0 | on the plinth |
| lamps | 13.4 | 13.4 | |
| lift / hover | 14.0 / 15.0 | 14.0 / 15.0 | pivot 1.35 -> 1.83 |
| launch | 17.0 | 17.0 | |
| takeoff | 18.56 | 18.61 | (1.98, 1.83, d 38.2) |
| scrape_T1 | 18.92 | 19.78 | T1 miss: chairs, table rim |
| apex | 19.327 | 20.78 | (0, 3.81, d 49.7) |
| landing / arch | 20.193 / 20.247 | 21.65 / 21.70 | (-2.24, 1.83, d 62.7) / d 63.5 |
| climb | 23.073 | 24.53 | (0, 1.83, d 120) |
| **glass** (nose on the glass) | 24.5954 | 26.50 | window (0, 5.22, 0), 30.3 m/s |
| pivot_glass | 24.7057 | 27.64 | world (-75, 485.23, -76.94) |
| rail | 25.496 | 32.53 | (-75, 485.38, d 61), 10 m/s |
| tip | 25.916 | 33.24 | (-75, 482.9, d 58.3) |
| dive | 26.296 | 33.78 | (-75, 477.5, d 57), nose -82 |
| dodge1 / done | 27.980 / 28.920 | 36.77 / 38.53 | y 440 -> 407, d 57 -> 50.5 |
| head400 = scrape_T2 | 29.011 | 38.66 | |
| cap | 29.558 | 39.68 | 46 m/s |
| dodge2 / done | 29.985 / 31.050 | 40.90 / 42.34 | y 360 -> 311, d 50.5 -> 40.5, heading 90 -> 109 |
| head304 = scrape_T3 | 31.13 | 42.44 | |
| pullout | 31.289 | 42.66 | (-75, 300, d 40.5) |
| lowest | 33.104 | 45.42 | (-25.83, 247, d 23.57) |
| scrape_T4 / viaduct | 34.577 / 34.607 | 47.67 / 47.70 | opening 2 (36.69, 251, d 2.10) |
| clear_pier | 35.258 | 48.64 | x 62, y 258, past the planned line's first pier (A.8) |
| n2 | 36.103 | 49.63 | N2's north-west corner, y 275 (was 35.81) |
| over_line / off_line | 36.281 / 36.625 | 49.82 / 50.17 | over the planned line's centre at x 98.5 / back off it at x 114.8 |
| handover | 38.457 | 52.00 | (196, 276, d 20), v (40, 3, 0) |
| cruise_end | 42.457 | 56.00 | (356, 288, d 20) |

### A.4 Attitude per stretch (for the cameras)
- Plinth to landing: nose heading 350.2 (up the hall, 9.8 degrees left), roof up; pitch half the
  path angle in the hop (about +-7, nose up on the way up), no roll.
- Far zone: heading swings from 350 through about 345 back to 0 (north, toward the window), roof
  up; in the climb the nose rises a degree or two.
- Glass to rail: heading 180 in world (south, out of the window), roof up, nose dipping to -6.
- Tip-over (rail to dive): the nose drops to -82 while the car yaws a quarter turn LEFT (heading
  180 -> 90): at the end the nose points down, the ROOF faces EAST, the belly WEST, the car's
  LEFT side faces north (the wall), its right side south (away from the wall).
- Dive: nose down (-82, so the nose leans 8 degrees east), roof east, wall on the car's left.
  Dodges slide south (the car's right) without tipping. Dodge 2 twists the heading 90 -> 109:
  seen from the nose the world turns 19 degrees.
- Pull-out: a pure pitch-up in the vertical plane of bearing 109: the roof comes from east to
  up; level at the lowest point.
- Viaduct to hand-over (A.8, the tail over the planned line): heading 109 through opening 2,
  then a hard climbing LEFT turn: the nose comes up to +35 (s 35.4), the car banks left to -70
  and swings to heading 55 (s 35.9); it rolls through level to bank RIGHT +70 within 0.3 s over
  N2's north-west corner (s 35.9..36.2), turns right back to heading 86 and rolls out (bank
  +13 by s 37.0, +4 at 38.2), nose level to -4 over the line (s 36.4..37.0), then up to +7.3
  at the hand-over, roll 0, heading 90.

### A.5 The check (Godot, `python getaway/tools/path_check.py`, full city, 2026-12-09)
How: `getaway/path_check.gd` as a module; the open world's flight colliders
(`openworld/speeder/collisions.gd`, refreshed); a capsule along the nose (segment 6.7, radius
1.31 + margin) at every 0.02 story s, clearance by bisection to 2 cm; contacts in the window's
own volume (x -78.6..-71.4, y 479.8..491.3, z <= -76.5: the glass, the doors, the wall right
behind them) do not count. The hall: the hull box against point sets of the obstacles above
(every 0.01 s). The capsule is rounder than the box: on the roof it overstates contact by
0.64 m (the T4 scrape reads 1.26 deep with the capsule, about 0.1 with the box).

| segment | min clearance | at | against | needs |
|---|---|---|---|---|
| hall chairs | 0.51 | s 18.90 | chair 1 | 0.30 |
| hall chandelier | 0.38 | s 19.47 | lowest pendant | 0.30 |
| hall table / dais | 0.74 / 0.77 | 18.93 / 18.70 | | 0.30 |
| hall east piers / slots / arch | 2.83 / 2.28 / 1.76 | | | 1.0 |
| hall recess / window frame / floor | 4.79 / 2.20 / 0.42 | | | 1.0 / 1.0 / 0.3 |
| window (relaxed) | 3.00 | s 25.00 | portal | 1.0 |
| terrace, tip-over (relaxed) | 2.11 | s 26.02 | portal (terrace edge) | 1.0 |
| dive line 1, dodge 1 | 5.29 | s 26.87 | portal (corbel) | 3.2 |
| dive line 2, dodge 2 | 3.70 | s 30.00 | shaft (ring 1, d 55.5) | 3.2 |
| pull-out | 3.51 | s 31.37 | shaft (ring 2 head) | 3.2 |
| viaduct opening 2 (to clear_pier, A.8) | 6.64 | s 34.86 | train_bridge | 3.2 |
| the pull-up, past N2 (A.8) | 3.97 | s 36.10 | east_street (N2) | 3.2 |
| planned high line: opening / pull-up / cruise | 4.58 (pier 1) / 5.25 (deck c62..66) / >= 12 | s 34.88 / 36.00 | | 3.2 / 5.0 / 5.0 |
| cruise 4 s | >= 12 | | | 3.2 |
| T1 miss | chairs -0.44, table -0.23, pendant -0.07, dais 0.04 | | meant | |
| T2 / T3 miss scrape | -0.26 / -0.18 | s 29.08 / 31.18 | shaft | meant |
| T4 miss scrape | <= -1.26 (capsule) | s 34.75 | train_bridge soffit | meant |
| misses elsewhere | >= 2.35 | | | 1.0 |
| T4 miss vs the planned line: after the scrape / pull-up | 2.64 / 5.25 | s 34.93 / 35.98 | | 1.0 / 5.0 |
Result: **GETAWAY PATH PASS** (re-run 2026-12-10 with the new tail and the planned-line model,
log `screenshots/getaway_work/path2/check.log`).

### A.6 For the other owners
- **shots**: events above; T_GLASS = t_of(24.5954), T_HANDOVER = t_of(38.4568); the proposal puts
  them at 26.50 and 52.00 with rate 1 at the hand-over. Gates: G1 at or before s 13.0, G2 at or
  before s 17.0 (the placeholder G2 at 15.3 leaves the car hovering 1.7 s after W). Taps must
  close before takeoff 18.56 (T1), dodge1 27.98 (T2), dodge2 29.98 (T3), pullout 31.29 (T4).
  The proposal's dips put 0.35 rate in front of both dodges.
- **outside / train**: the car is in opening 2 at s 34.607 (the draft said 34.497): SIM_T0 for
  s_tip 30 at the passage = 30.902 - 34.607 = -3.705 = **28.295** (mod 32).
- **cast**: at rest the pivot is (4.0, 1.35, -26.5) heading 350.22, from s 15 (1.83 high).
  The driver's head, estimated from the speeder's seat (driver left of centre, about 0.75 m
  behind the pivot, eye about 0.45 above it): pivot frame (-0.55, +0.45, +0.75), i.e. hall about
  (3.6, 1.8, -25.7) on the plinth, (3.6, 2.28, -25.7) hovering. The car owner's seat is the truth.
- **glass**: the nose meets the glass at s 24.5954 at window (0, 5.22, 0), moving -Z (outward)
  at 30.25 m/s, pitch about +0.7 (still climbing 0.1 m/s), no roll, heading straight. The hull
  section is x -1.30..1.30, y 4.29..5.89 (the hub of the sunburst and the rays above the
  transom 3.96; the doors and the verticals at +-2.17 are not touched). The pivot (3.35 m behind
  the nose) is on the glass 0.110 s later; the tail clears it at s 24.82. Story rate at the glass
  under the proposal: 0.1 (so the 0.11 s take 1.1 screen s).

### A.7 Seen, and what is weak or unchecked
- Strip: `screenshots/getaway_work/path/path_strip.png`, posted as
  `C:/code/darkdeco/screenshots/getaway/path_01.png` (18 tiles, plain check cameras,
  `python getaway/tools/path_sheet.py [--reuse]`). Every tile shows the car where the keys say,
  nose leading; the s 18.0 tile misses the car (left of the frame).
- The hall check is a model (point sets from the casino's own numbers), not the real meshes;
  the plinth, the hall set's new walls and the people are not in it.
- The capsule overstates the roof (radius 1.31 vs roof 0.67): T4's depth reads as 1.26 m.
- The cruise was checked for 4 s at the proposal's rate 1; with the current placeholder timeline
  (s(52) = 45.3) the director's hand-over happens past the path's end: the timeline must be
  retimed before the hand-over is right.
- Not checked: the train itself (it is not a flight collider), the cast's figures on the terrace,
  any glass shards. The draft's open questions 3 (the train pop-in) and 4 (the route east) stand.

### A.8 The tail over the planned high line (path2, 2026-12-10)
**Why.** The city pass plans a high line (`C:/code/darkdeco/screenshots/citypass/_data/rail/
PLAN.md` v2, `RESERVATIONS.md` last section; a proposal, nothing built) that keeps the arcade
to pier 2 and then curves east: R 125 from (25.3, d -8.3) to (94.6, d 12.7) (centre (94.6,
-112.3)), then R 55 north into the E|F canyon (centre (94.6, 67.7), to (149.6, 67.7)); deck
262.4, a train's roof about 267, agreed ceiling y 268. The old tail ran at y 258..265 straight
through it (x 64..110). DESIGN.md section 12 item 12.

**What held.** Everything up to and including the viaduct key (s 34.6068) is unchanged, bit for
bit: the segment lowest -> viaduct depends only on its two keys (its heading, trim and roll are
flat, so no Catmull-Rom slope reaches back). The misses' keys are unchanged. The hand-over is
unchanged: s 38.4568, (196, 276, d 20), v (40, 3, 0), heading 90, trim 3 (pitch 7.3), roll 0.
So T_HANDOVER 52.0, the RATE and every cut and prompt stay (`shots_events.py`: 0 flags).
New events: clear_pier, over_line, off_line; n2 moved 35.81 -> 36.10 (nothing keys on it).

**The geometry that decides it.** N2 (x 93.7..118.3, d -21..5.3, top 392) and the line leave a
gap of 5..7 m between N2's north face and the line's south edge (x 94..118). The car (capsule
r 1.31, 3.2 m from N2) cannot pass there beside the line, so it must be OVER it from about x 86
(pivot y >= 274.3 for 5 m from the envelope's top) and it must reach that from y 251 at x 37:
24 m up in about 50 m, at 42..44 m/s, while turning from bearing 109 (the opening) to bearing
55 and back to 86. That is a fighter's pull: the best found (a numeric search over C2 splines,
peak load against clearances; `scratchpad/getaway/path2/`) peaks at **6.1 g** (s 35.40) and
pushes to -2.6 g along the car's up while it levels. Allowing a crest at 278 did not help (5.9 g).
No gentler line exists inside these clearances: the only ways out are a lower clearance to the
planned line or a route south of N2 (a different scene).

**The line flown** (a C2 cubic spline: curvature continuous, also into the viaduct key (jump
0.03 m/s2 from rounding) and into the cruise (acceleration 0 at the hand-over); keyed every
0.1 s to s 37.0, then every 0.3 s):
| s | pivot (x, y, d) | speed | heading | pitch | roll | what |
|---|---|---|---|---|---|---|
| 34.607 | (36.7, 251.0, 2.1) | 44.0 | 109 | 2.6 | 0 | opening 2 (unchanged) |
| 34.95 | (50.6, 252.7, -2.3) | 41 | 104 | 16 | -21 | the pull starts past the planned pier |
| 35.258 | (62.0, 258.1, -4.0) | 42 | 91 | 32 | -51 | clear_pier; 6 g from 34.86 to 35.41 |
| 35.5 | (70.5, 264.0, -2.7) | 45 | 71 | 34 | -69 | the hardest of the climbing left turn |
| 35.9 | (84.2, 272.5, 4.9) | 44 | 55 | 21 | -15 | rolling from left to right (35.6..36.3, at most 300 deg/s) |
| 36.103 | (91.3, 274.9, 9.5) | 44 | 60 | 11 | +43 | n2: past N2's north-west corner, 3.97 m |
| 36.281 | (98.5, 275.9, 12.8) | 46 | 70 | 3.5 | +69 | over_line |
| 36.40 | (103.9, 276.1, 14.5) | 48 | 76 | 0 | +69 | the crest |
| 36.625 | (114.8, 275.7, 16.6) | 51 | 82 | -4 | +58 | off_line |
| 37.0 | (133.6, 274.3, 18.3) | 48.6 | 86 | -3 | +15 | rolled out |
| 37.3..37.6 | (148..161, 273.9, 19.2..19.7) | 45..43 | 87..88 | 0..1 | +11 | the low point of the run, y 273.9 |
| 38.457 | (196.0, 276.0, 20.0) | 40.1 | 90 | 7.3 | 0 | the hand-over (unchanged) |

Heights: x 60 y 256.8 (beside the line, d -4, 12 m south of it); x 90 y 274.6; x 125 y 274.9.
Speed 40.1..51.2 m/s (the climb costs speed, the dive off the crest gives it back: the boost
channel is on). Heading follows the velocity (w_hd 1) as everywhere in the world; pitch follows
the path angle plus the trim (0, then 0 -> 3 from s 37.0 to the hand-over); roll is keyed:
the bank a coordinated turn would want, atan2(lateral g, max(up g, 1)), clamped to 70 and
smoothed, with the reversal from left to right as one smoothstep from s 35.6 (-70) to 36.3 (+70)
(at most 300 deg/s at s 35.95). It never rolls inverted; the push over the crest is left to the
turbines.

**Clearances** (Godot, `python getaway/tools/path_check.py`, full city; the planned line is a
model in `path_check.gd`, its own lines in the output):
- built: opening 6.64 (train_bridge, s 34.86); the pull-up 3.97 (N2, s 36.10); cruise >= 12.
- planned high line, the envelope = deck and train from the underside (259.9 over the opening,
  258 elsewhere, assumed) to y 268, band 2.3 m right .. 4.6 m left of PLAN's line (both readings
  of the plan; over the opening 0 .. 4.6, today's arcade continued), plus the one pier the plan
  places (front face on the curve, chainage 27.1..33.9 from pier 2): all-hit 4.58 m to that pier
  in the opening (needs 3.2, as the arcade), **5.25 m** to the deck over the climb (s 36.00, x 87,
  needs 5.0), >= 12 in the cruise. T4 miss: 2.64 right after its scrape (needs 1.0), 5.25 after.
- Python model (same geometry, `scratchpad/getaway/path2/evalk.py`): N2 3.56 (Godot 3.97).

**What the camera owner must re-fit (shots.md V.4)**: S25 (43.30-45.60, the chase through the
pull-up, s 31.72..33.23) and S26 (45.60-47.10, scene 1, s 33.23..34.21) end before the viaduct:
their route is unchanged (S26's note "climbing about twice as steeply" now means: the car leaves
scene 1's frame upward-right after 47.7). **S27 (47.10-52.00, s 34.21..38.46) carries the whole
new tail**:
from (-6, 1.5, 18) under the arches the car now climbs 25 m at up to 35 degrees nose up with a
70-degree left bank, snaps to a 70-degree right bank and runs east above the line at y 274..276.
A car-space camera keyed at roof height will roll and pitch with it (the car frame rolls 140
degrees in 0.7 s at s 35.6..36.3; `parse_t049.80.png` in `screenshots/getaway_work/path2/`
shows today's S27 with the world tilted by the right bank): key S27 in `carh` (heading only) or damp the roll, and
leave room above the car in frame (it rises 25 m in 1.1 s). The director's ease into Cam.chase
from 50.80 (s 37.26): the car is then at y 273.9, roll +12, pitch 0, heading 87, so the chase
camera starts on a nearly level car; by 52.0 the roll is 0. Proposed: start the S27 move after
s 36.2 (t 49.7), i.e. hold a wide car-relative framing through the roll, then ease in.

**Tell the city pass**: (1) keep the first span and its pier as today's arcade continued, front
face ON the R 125 line and the deck to its north-west: a deck centred on the line puts the pier
2.77 m from the car (hit line; under 3.2) and the T4 miss into the deck's south-east strip; (2) nothing above
y 268 from pier 2 to the R 55 arc's chainage 40 (x 94..125) still holds: the car passes 5.25 m
above (hull) at x 87..115 and crosses the line's centre at x 98.5 (y 275.9) and back at x 114.8;
(3) no mast, signal, gantry or catenary over x 80..125 at all.

**Told and accepted (2026-12-10, the lead, messages with session darkdeco-8c)**: the city pass
recorded both asks as its conditions 7 and 8 (`screenshots/citypass/_data/rail/RESERVATIONS.md`
in the main checkout). Its real numbers, across the line (0 = the R 125 line = the FRONT face,
+ = north-west): wall and deck 0..4.6, deck top y 262.4, soffit over the opening y 259.9, one
fence at 4.45 (top y 264.06), train body 1.0..4.2 with its roof at most y 267.0. So the real
envelope is 0 right and 4.6 left of the line, inside the check's model (2.3 right, 4.6 left).
East of x 94.6 the R 55 arc is the TRACK CENTRE (centre moved to (94.6, d 70.3)), the deck
there lies about 0.5 m right to 4.2 m left of PLAN.md's line: still inside the model. The
soffit of the new spans is not designed; y 258 is the agreed floor. The line is not built and
not approved by the user; the city pass sends final numbers before it builds there.

**The lift on the tower's east face** (city pass, branch `foot-kit` c961170, 2026-12-10):
housing world d 53.5..64.5, x -20..-12.2, y -20..258; railed ledges at L1 and L4 (y 244),
d 53.8..67.5, x -12.5..-8.4. Nearest to the route (lowest point region, about (-15, 247.5,
d 20)): 33.5 m. Not in the check, not needed.

**Final numbers of the corrected high line** (city pass, branch `rail` 253c141, not pushed,
folder `openworld/rail/`, data only; sent 2026-12-10; the line is still NOT built and NOT
approved by the user, the viaduct carries today's painted train):
- All pairs are (x, d). The R 125 arc is the deck's FRONT face, centre (94.59, d -112.29); the
  track runs on R 127.60 from (23.85, d -6.09) to (94.59, d 15.31); the joining arc R 55.01,
  centre (94.59, d 70.32), ends at the COURIER south switch (149.60, d 70.32).
- First pier east of pier 2: corners (49.50, d 4.29), (55.88, d 6.57), (54.46, d 10.94),
  (47.84, d 8.59); 5.95 m in plan from the car's line, 4.65 m clear of the hull (3.2 needed).
- The span east of pier 2 is open: no pier, no soffit below y 259.9.
- Nothing above y 268 at the car's crossing (x 80..125), with 0.05 m to spare, IF the train is at
  most 5.30 m above the rail (rail top 262.65, roof 267.95). Today's locomotive is 5.70 m: its
  roof would be at 268.35 and the car's 5.25 m over the envelope would shrink to 4.90 m (5.0
  wanted). The city pass knows: the world train has to be lower.
- Deck over x 80..125: 0.39 m right to 4.61 m left of the check's line (the model allows 4.6).
- The clock: `Timetable.getaway_span_windows(t_from, t_to)` in `openworld/rail/timetable.gd`
  returns the windows of `Sim.t` in which a train's nose is over the span east of pier 2
  (`{"east": [[t_in, t_out], ...], "west": [...]}`; the pattern repeats every 80 real seconds,
  one constant `H_STEP`, not final). When that line replaces the painted train, SIM_T0 is to
  be chosen again with it (section 6 and A.6: a train over opening 2 as the car passes at story
  second 34.607).


Contents:
0. Conventions and the envelope
1. The hall
2. The glass
3. Outside: terrace, tip-over, dive, dodges
4. Pull-out and the viaduct
5. Climb and hand-over
6. The train and SIM_T0
7. Obstacles I verified, and what I saw
8. Time table and RATE
9. `path.gd` (draft, not run)
10. The collision check
11. Corrections to DESIGN.md
12. Open questions

---------------------------------------------------------------------------------------------

## 0. Conventions and the envelope

**Spaces**
- **hall** is hall-local: floor y 0, the entry camera at (0, 3.1, 0), d = -z into the picture.
  The glass is at d 165.
- **world** is the open world: tower-local (x - 75, y, z - 105), and d = -z, so d grows to the
  NORTH. The casino tower's south face is at d 65. The canyon in front of it runs from d 45
  down to d -45.
- The cut from hall to world happens at S_GLASS. A pose maps across by a 180-degree turn about
  Y (a rotation, not a mirror):

  ```
  world = (-75 - x, 480 + y, -76.94 - (z + 165))      velocity: (-vx, vy, -vz)
  ```

  The window frame (shots' `win:`) has its origin on the glass at the middle of the door foot:
  hall (0, 0, -165) = world (-75, 480, -76.94). Window y = world y - 480.

**Heading, pitch, roll** (both spaces)
- Heading is a compass heading in degrees: 0 = -Z (north in both spaces), 90 = +X (east),
  180 = +Z.
- Pitch is positive with the nose up. Roll is positive with the right wing down.
- The basis is `Basis.from_euler(Vector3(pitch, -heading, -roll) in radians, YXZ)`, the
  Godot default order.

**Pivot** = the speeder's BODY_PIVOT (`speeder/actors/vehicle.gd:10`, (0.3428, 0.93, 0)), which
sits 0.93 m above the car's floor line. The spine placeholder uses the same pivot
(`getaway/path.gd` header).

**Hero car envelope** in the pivot frame (-Z nose, +Y roof, +X right):

| | value |
|---|---|
| half width HX | 1.30 (2.6 wide) |
| underside HY0 | -0.93 |
| roof HY1 | +0.67 (1.6 high) |
| half length HZ | 3.35 (6.7 long, pivot centred) |
| flight collider (speeder) | cylinder r 1.31, length 6.7, along the nose axis (recon `read_vehicles.md`) |
| hover height at rest | HOVER_HEIGHT = 0.72 * Model.SCALE = 0.576 (`speeder/actors/vehicle.gd:12`) |
| flight mask | `Collisions.FLIGHT_LAYER = 1 << 3` (`openworld/speeder/collisions.gd:11`), used by the vehicle at `openworld/speeder/vehicle.gd:35, 283` |

- `CLEARANCE 3.2` in `openworld/speeder/vehicle.gd:7` is the docking height clearance
  (used at :139 and :204). The **3.2 m pass rule** of this path is the brief's rule; I apply it
  to the outside path with the collider above (section 10).
- Velocity is in metres per story second, `v = dp/ds`.

---------------------------------------------------------------------------------------------

## 1. The hall (hall-local)

Measured obstacles:
- dais r 5.9 / 5.6 / 5.3 / 5.0, tops 0.15..0.6; table top 1.45 (`casino/regions/kit.gd`);
  dressing up to 1.55.
- Table ellipse 2.06 x 1.5 around (0, d 48.8).
- Chair backs reach 1.64 (`casino/regions/centerpiece.gd`, CHAIR_H 1.04 above the platform
  0.6). The chair ring is at `chair_xform` :464, (cos a * 2.36, 0.6, -48.8 + sin a * 1.8).
- Seated heads reach about 2.10 (`casino/actors/players.gd`, chairs 0, 3, 5, 7, 8).
- Chandelier (`centerpiece.gd` TIERS): lowest pendant r 0.194 bottom 4.92; tier 2 r 0.488 at
  5.577; tier 1 bowl r 0.933 at 6.216; tier 0 bowl r 1.416 at 6.817; stem r 0.78.
- East piers at x 8.1, d 15.31..19.76, 27.01..31.46, 38.71..43.16, 50.63..58.83; bay wall x 9.7
  (`casino/regions/right_wall.gd`).
- Great arch: wall d 63.5..65.1. Clear x -5.76..6.08 below 1.6 (the plinths); -6.06..6.39
  above; springs 9.48 (left) / 8.55 (right); apex 14.17 (`casino/regions/arch.gd`).
- Recess walls x -6.09 and 7.21, d 143.2..165 (`arch.gd:457-459`).

**Plinth and heading.** (SUPERSEDED by A.2: rest (4.0, 1.35, -26.5), heading 350.22, a straight diagonal charge; the keys below are the draft's) The pivot rests at (3.4, 1.35, -26.3), heading 205: the nose points
toward the entry camera and to the left. With the plinth top at 0.30 and skids at 0.12, the
underside is at 0.42. The rest position is the hall-set owner's; if the plinth moves, move
REST and the 15.4 / 16.2 keys with it.

### The hall keys (s = story seconds; one row = one Hermite key)

| s | pivot (x, y, z) | v | hd | pitch trim | roll | w_hd | g_pitch | what |
|---|---|---|---|---|---|---|---|---|
| 0.00 | (3.4, 1.35, -26.3) | 0 | 205 | 0 | 0 | 0 | 0 | on the plinth |
| 15.40 | (3.4, 1.35, -26.3) | 0 | 205 | 0 | 0 | 0 | 0 | lift-off starts |
| 16.20 | (3.4, 1.83, -26.3) | 0 | 212 | 1.5 | 0 | 0 | 0 | hovering at cruise height (underside 0.90) |
| 17.50 | (2.2, 1.83, -29.2) | (-1, 0, -4) | 348 | 0 | 6 | 0 | 0 | the turn: clockwise 205 -> 348 through west, right wing down 6 |
| 18.45 | (0, 1.83, -38.2) | (0, 0, -15) | 0 | 0 | 0 | 0 | 0.5 | **charge done, take-off** at d 38.2 (just short of the dais edge 42.9) |
| 19.217 | (0, 3.81, -49.7) | (0, 0, -15) | 0 | 0 | 0 | 0 | 0.5 | **apex**: underside 2.88, roof 4.48 |
| 20.083 | (0, 1.83, -62.7) | (0, 0, -15) | 0 | 0 | 0 | 0 | 0.5 | back on cruise height, 0.8 m before the arch |
| 22.963 | (0, 1.83, -120.0) | (0, 0, -24.79) | 0 | 0 | 0 | 0 | 1 | far zone: accelerating 3.4 m/s2 from 15 m/s since 20.083 |
| 24.362 | (0, 5.18, -158.0) | (0, 0.35, -29.55) | 0 | 0 | 0 | 0 | 1 | climbing into the recess |
| 24.596 | (0, 5.23, -165.0) | (0, 0, -30.34) | 0 | 0 | 0 | 0 | 1 | **S_GLASS**: pivot on the glass plane |

- From 20.083 the d-motion is constant acceleration:
  `d(s) = 62.7 + 15 u + 1.7 u^2` with `u = s - 20.083`.
- The keys 22.963 / 24.362 / 24.596 sit on that curve with exact velocities, so the Hermite
  reproduces it.
- The great arch (d 63.5) is passed at s 20.136. The nose reaches the glass at
  S_GLASS - 3.35 / 30.34 = **s 24.485**.

**The turn** sweeps r 3.59 around the pivot. Margins: 1.26 m to the east pier corner
(8.1, d 27.01) and 2.86 m to the bay wall.

### The hop (over the poker table, under the chandelier)

- Take-off at d 38.2, apex at d 49.7, landing at d 62.7. The axis speed is a constant 15 m/s.
- y is a Hermite bump with zero vertical velocity at all three keys.
- g_pitch 0.5: the car pitches with half the path angle (about +-7 degrees), so the tail
  sweeps less near the pendant.
- The apex is 0.9 m north of the table centre. It sits between the pendant (d 48.8) and the far
  players' heads (d 50.4..50.7), the best gap.
- **Clear air under the chandelier:** heads at 2.10 to the pendant's bottom at 4.92 = 2.82 m.
  The car is 1.60 high, so 1.22 m is left to share.

**Minimum margins on the hit path** (hull box against each obstacle, sampled every 0.01 s):

| obstacle | margin | at s |
|---|---|---|
| lowest pendant (roof) | 0.38 | 19.37 |
| seated head, chair 7 (underside) | 0.57 | 19.52 |
| chair backs 1 and 2 (near side, underside) | 0.59 | 18.81 |
| seated head, chair 8 | 0.62 | 19.50 |
| table with dressing 1.55 | 0.76 | 18.83 |
| dais | 0.77 | 18.60 |
| chair backs 5..8 | 1.00..1.13 | 19.5 |
| tier 2 | 1.03 | 19.35 |
| east pier (the turn) | 1.26 | 16.51 |
| tier 1 bowl / tier 0 bowl / stem | 1.65 / 2.25 / 3.89 | 19.3 |
| great-arch jambs (lateral) | 4.46 | 20.4 |
| recess walls (lateral) | 4.79 | 24.4 |

These margins are tight on purpose: it is a hop in a room. The 3.2 m rule is impossible in
here; the hall is checked against the hull itself (section 10).

**What a Q2 (now T1) miss looks like** (offset keys "Q2", section 9). The lift comes late and low:
- The pivot drops 1.05 m below the hit path by s 18.85. The underside ploughs through **chair
  backs 1 and 2** (0.62 m deep at s 18.81) and the **table rim and dressing** (0.39 m deep at
  18.83). Cards and chips go.
- The car then over-corrects upward (+0.62 at 19.45). The roof clips the **lowest pendant**
  (0.11 m into it at 19.39), so the chandelier swings.
- The car is back on the hit path by 20.05.
- It passes over the far players' heads with 0.54 m.
- The damage channel k.damage rises to 0.25.
- The red curve in the drawing (top right) shows the miss.

### The far zone and the recess
- The car stays at cruise height through the great arch (s 20.136; underside 0.90, roof 2.50,
  well inside the 1.6 m plinths and the 8.55 spring).
- It accelerates north to 30.3 m/s and starts to climb at d 120.
- It enters the recess (x -6.09..7.21, from d 143.2) at pivot y 4.4..5.2 on x 0, with 4.79 m to
  the walls on each side.

---------------------------------------------------------------------------------------------

## 2. The glass (S_GLASS = 24.596; nose on the glass at s 24.485)

Window numbers (`tower/regions/portal.gd`):
- glass x -78.5..-71.5 (7 m) at world z -76.94;
- door head 483.0 (window y 3.00); transom 483.96 (3.96);
- sunburst centre (0, 3.96), hub arc r 0.55, outer arc r 4.365, 9 rays at 18-degree steps;
- verticals at +-2.17; door mullions at -1.45 / 0 / 1.45; arch apex 491 (11.0).

The car meets the glass **above the doors**:
- pivot at window (0, 5.23); hull section x -1.30..1.30, y 4.30..5.90;
- the underside is 1.30 m above the door head and 0.34 m above the transom bar.
- The cross-section covers the sunburst hub (the hub arc's top at 4.51), the lower part of the
  vertical ray, rays 1..8 between r 0.6 and about 1.6 (all but the two horizontal rays
  0 and 9), and the verticals' tops are not touched (|x| 2.17 > 1.30).
- The burst therefore starts at the hub and runs out along the rays: shards along the
  sunburst, as the shots owner wants.
- Speed at the glass: 30.3 m/s.

**Q3 miss: VOID** (no prompt at the glass any more, A.2.4). The draft's offset keys "Q3" / "Q3w":
- The car comes in 1.55 m lower, nose slightly down (offset velocity -0.6 m/s).
- The underside is at window y 2.75, so the car takes the **door head (3.0) and the transom
  bar (3.96)** with it. The doors burst instead of the sunburst.
- The world offset closes by the rail (s 25.386): the car is 0.70 lower at s 25.04 and recovers
  with +1.8 m/s.
- The damage channel rises to 0.2.

---------------------------------------------------------------------------------------------

## 3. Outside: terrace, tip-over, dive, dodges (world)

Tower numbers:
- terrace slab 478.5..480, balustrade top 481.05, edge d 61, half disc r 8 around
  (x -75, d 69); corbel 469.5..478.5 (r 7.6 -> 4); pier under the corbel x -79..-71,
  d 65..69.3, y 440..469.5 (`portal.gd`);
- core face d 65 (`tower/regions/shaft.gd`);
- ring 1 front d 55.5..64.5, centre pier x -84.5..-65.5 **head 400**;
- ring 2 front d 45.5..54.5, centre pier **head 304**;
- side pairs as in `shaft.gd` (ring 1: 384 / 360 / 330 / corners 292; ring 2: 276 / 242 / 200 /
  150 / 96).

| s | pivot (world) | v | hd | pitch trim | g_pitch | what |
|---|---|---|---|---|---|---|
| 24.596 | (-75, 485.23, -76.94) | (0, 0, 30.34) | 180 | 0 | 1 | out through the glass, going south |
| 25.386 | (-75, 485.38, -61.0) | (0, -1, 10) | 180 | 0 | 1 | over the balustrade, braked at 25.7 m/s2 to 10 m/s |
| 25.806 | (-75, 482.9, -58.3) | (0, -8.5, 3.6) | 135 | 0 | 0.85 | **tip-over**: nose dropping (-57 deg), yawing left |
| 26.186 | (-75, 477.5, -57.0) | (0, -14, 0) | 90 | 8 | 1 | dive line 1 (d 57): nose down -82, roof to the EAST |
| 27.870 | (-75, 440.0, -57.0) | (0, -30.53, 0) | 90 | 8 | 1 | dodge 1 starts |
| 28.810 | (-75, 407.0, -50.5) | (0, -39.74, 0) | 90 | 8 | 1 | dodge 1 done: dive line 2 (d 50.5) |
| 29.448 | (-75, 379.64, -50.5) | (0, -46, 0) | 90 | 8 | 1 | speed cap 46 m/s reached |
| 29.875 | (-75, 360.0, -50.5) | (0, -46, 0) | 90 | 8 | 1 | dodge 2 starts |
| 30.940 | (-75, 311.0, -40.5) | (0, -46, 0) | 109 | 8 | 1 | dodge 2 done: dive line 3 (d 40.5); twisted to the pull-out bearing |
| 31.179 | (-75, 300.0, -40.5) | (0, -46, 0) | 109 | 8 | 1 | **pull-out starts** |

**Over the terrace**
- At the balustrade the underside is at 484.45, 3.4 m above the rail top 481.05.
- The doorway figures' heads are at about 481.8 (2.6 below the car), the palm fronds at about
  482.5 (1.9 below).
- The four figures stand to the sides of the 7 m passage. The car passes on x -75 with 2.2 m
  to the passage's sides at x +-3.5 (the shots owner places the pair; keep them out of
  |x + 75| < 2.4).

**The tip-over**
- The car leaves the terrace edge (d 61) at 10 m/s.
- Between 25.386 and 26.186 it pitches from 0 to -82 and yaws a quarter turn LEFT (heading
  180 -> 90).
- When the nose points down, the roof faces east, the belly faces west, and the car's right
  side faces south, away from the wall. Every later move away from the wall is therefore a move
  to the car's RIGHT.
- Margins: corbel 6.00 m, pier under the corbel 6.69 m, core 6.69 m. Near the terrace I relax
  the pass rule to 1.0 m: the car leaves through a door, and the terrace and corbel are within
  3.2 m by design.

**The speed profile in the dive**
- It is constant gravity, with an exact closed form:
  - `y(u) = 477.5 - 14 u - 4.905 u^2`, where `u = s - 26.186`;
  - it reaches the cap of 46 m/s at u 3.262 (y 379.64);
  - after that, `y = 379.64 - 46 (u - 3.262)`.
- The keys carry these exact velocities. Inside one regime the Hermite differs from the
  parabola by under 0.05 m.

**Dodge 1** (Q4, now T2; miss offset now -6.2 m, A.2.6): from d 57.0 to d 50.5, a smoothstep over s 27.870..28.810 (y 440 -> 407).
- The car moves 6.5 m south: to the car's right, which is screen RIGHT in the chase frame with
  the wall on the left.
- Hit: the wall side of the cylinder passes the ring-1 centre pier head (y 400) at
  **3.69 m** (pivot d 50.5; face d 55.5; minus r 1.31).
- Miss (Q4 late by 0.64 s): the wall side is still 0.34 m inside the pier head's south face
  as it passes y 403. **The car scrapes the y-400 head** at s 28.90 (pivot (-75, 403.3, d 54.6)).
  Sparks and the left flank; damage +0.15. Then the car rejoins dive line 2 by s 29.45.

**Dodge 2** (Q5, now T3; miss offset now -6.85 m, A.2.6): from d 50.5 to d 40.5, over s 29.875..30.940 (y 360 -> 311).
- 10 m south: car's right, screen RIGHT again.
- Hit: it passes the ring-2 centre pier head (y 304) at **3.51 m** (pivot d 40.5; face 45.5).
  The heading twists 90 -> 109 during this dodge (a roll about the vertical nose axis, so on
  screen the world rotates 19 degrees), which lines the roof up with the pull-out.
- Miss (late by 0.58 s): 0.35 m into the y-304 head at s 31.02 (pivot (-75, 307.4, d 45.1)).
  It scrapes, then rejoins by s 31.52.

**All-hit margins in the dive**
- ring-1 head 400: 3.69
- ring-2 head 304: 3.51
- ring-2 pair 276 (x -64.5..-55.5) during the pull-out: 7.15
- core: 6.69
- pipes and trunks: > 15

The side pairs and corner piers stay at least 10 m off the x -75 line.

---------------------------------------------------------------------------------------------

## 4. Pull-out and the viaduct (world)

**The viaduct** (`cornertest/regions/train_bridge.gd`; placed in the open world at
(0, +244, z +137), `openworld/lots/handbuilt.gd:93-94, 322`):
- direction (x, z) = (0.8323, -0.5544), i.e. compass bearing 56.3 (33.7 degrees north of
  east);
- span 23.753, pier 6.776, wall 4.6 thick (the back face lies to the north-west);
- soffit (arch crown) **y 259.94**, deck **262.4**, fence top 264.06;
- piers run down to y -356.

Openings and piers (x, d; front = south-east face, back = north-west face):

| | s along the track | front face | back face |
|---|---|---|---|
| opening 0 | 1.99..25.74 | (-22.74, -40.25) -> (-2.97, -27.08) | (-25.29, -36.42) -> (-5.52, -23.25) |
| pier | 25.74..32.52 | (-2.97, -27.08) -> (2.67, -23.32) | (-5.52, -23.25) -> (0.12, -19.49) |
| opening 1 | 32.52..56.27 | (2.67, -23.32) -> (22.44, -10.15) | (0.12, -19.49) -> (19.89, -6.33) |
| pier | 56.27..63.05 | (22.44, -10.15) -> (28.08, -6.40) | (19.89, -6.33) -> (25.53, -2.57) |
| **opening 2** | **63.05..86.80** | **(28.08, -6.40) -> (47.85, 6.77)** | **(25.53, -2.57) -> (45.30, 10.60)** |
| pier | 86.80..93.57 | (47.85, 6.77) -> (53.49, 10.52) | (45.30, 10.60) -> (50.94, 14.35) |
| opening 3 | 93.57..117.33 | (53.49, 10.52) -> (73.26, 23.69) | (50.94, 14.35) -> (70.71, 27.52) |
| pier | 117.33..124.10 | (73.26, 23.69) -> (78.90, 27.45) | (70.71, 27.52) -> (76.35, 31.28) |
| opening 4 | 124.10..147.86 | (78.90, 27.45) -> (98.67, 40.62) | (76.35, 31.28) -> (96.12, 44.44) |

**Why opening 2**
- Opening 1 exits straight into the right_upper tower (x 14..36, north face d -21, top about
  374; `cornertest/regions/right_upper.gd` + the offset).
- Opening 3 is where the train shows up (it pops in at track s 48, inside opening 1's span
  and moving toward -s, so 3 and 4 never get the train over them).
- Opening 2 has the whole train over it for 3.3 s around the passage.

**The pull-out**
- A quarter turn in the vertical plane of bearing 109.
- From (-75, 300, d 40.5), going straight down at 46 m/s, to the **lowest point
  (-25.83, 247.0, d 23.57)**, level, at 44 m/s on bearing 109.
- Radius about 52 m, about 3.8 g.
- The underside's lowest point is 246.1. The free towers under it (cap 218) are 27.7 m below.
- Then the car goes straight on bearing 109, climbing at 2 m/s, to the middle of opening 2 at
  **(36.69, 251.0, d 2.10)**, s 34.497.

**The passage through opening 2**
- The track bearing is 56.3 and the car's bearing 109: a crossing angle of 52.7 degrees.
- Free width square to the car's path: 23.753 sin 52.7 - 4.6 cos 52.7 = **16.1 m**. The hull is
  2.6 wide, so the side margin is **6.75 m** each side.
- Height: the roof is at about 251.9 under the soffit at 259.94, so **8.0 m** above.
- The underside is at 250.3. The ground is far below (the city is a pit).
- The minimum distance from the collider to any part of the viaduct on the hit path is
  **4.87 m** (s 34.76, on the exit side near the arch fillet as the car starts its left turn).

**Q6** (now T4, a tap E). A miss pulls out late and low:
- The lowest point drops 5 m (242). The car then climbs steeply (pitch +10) to make the
  opening, about 8.6 m above the hit path at the passage.
- The roof **scrapes the soffit** (1.31 m into it at s 34.46, pivot (35.3, 259.35, d -2.6)).
  The fence and the dust fall; damage +0.2.
- The car is back on the hit path by s 35.4.

---------------------------------------------------------------------------------------------

## 5. Climb and hand-over (world)

| s | pivot | v | hd | trim | roll | w_hd | what |
|---|---|---|---|---|---|---|---|
| 32.994 | (-25.83, 247.0, -23.57) | (41.60, 0, 14.33) | 109 | 0 | 0 | 1 | lowest point |
| 34.497 | (36.69, 251.0, -2.10) | (41.60, 2, 14.33) | 109 | 0 | 0 | 1 | opening 2 |
| 35.117 | (64.0, 258.5, -4.2) | (40.80, 4, -16.48) | 68 | 0 | -18 | 1 | banking left, past N2's north face |
| 36.047 | (104.0, 264.5, -16.5) | (41.72, 4, -10.40) | 76 | 0 | 6 | 1 | straightening east |
| **38.347** | **(196.0, 276.0, -20.0)** | **(40, 3, 0)** | **90** | **3** | **0** | 1 | **T_HANDOVER** |

- With w_hd 1 the heading follows the velocity (keyed heading only as fallback), so the yaw
  matches the path.
- After the viaduct the car turns left to clear **N2** (east_street, x 93.7..118.3,
  d -21..5.3, top 392 = 148 m above the car). The closest pass is **6.93 m** at s 35.70
  (pivot (91.5, 262.8, d 13.2)).
- It then runs east along d 16..20, between N2 (south side) and the north-row free towers
  (cap 218, 50 m below). The canyon's north wall (the E3 plaza lot, d >= 45, top <= 251) is
  more than 31 m away.

**The hand-over pose (t 52.0, s 38.347), world**
- position (196.0, 276.0, -20.0), i.e. x 196, y 276, d 20: over the F column's canyon, west of
  MERIDIAN's bridge;
- velocity (40, 3, 0) m/s: east, climbing slowly;
- heading 90, pitch +7.3 (trim 3 + the path angle 4.3), roll 0, no bank;
- the shots owner's conditions (roll 0, pitch 0..8, aim = heading) are met.

**What lies within 400 m ahead** (x 196..596, around d 20, y 276):
- **MERIDIAN's bridge**: x about 215..235, from d -19 to the COURIER, deck y 242.2..244
  (`station/plan.gd`). It is 32 m below the car; the car passes over it 0.5 s after the
  hand-over.
- **THE COURIER** (F3): its south face is at d 57+, 37 m to the car's left.
- **MERIDIAN**: its north face is at d -45 and its L4 plaza at d up to about -19 (y 245), 39 m
  to the right and 31 m below.
- **The plaza deck** (E3, L4): behind the car, d >= 45, more than 31 m away.
- **G column** (x 315..435, generated): free-tower caps and possible crossings are not
  readable from the code alone. The render `handover_ahead.png` (from (190, 285, d 18) looking
  east) shows no crossing at the car's height in the centre. The low roofs and terraces ahead
  sit at about y 250..270, left of centre, i.e. north of the d 20 line.
- **3 s of no input**: the speeder brakes at 32.5 m/s2 (recon `read_vehicles.md`; the roadster
  has BRAKE_ACCEL 50, `speeder/actors/roadster.gd:8`). From 40 m/s it stops in **24.6 m**
  (1.23 s), at x about 221, hovering about 31 m above MERIDIAN's bridge. The vertical 3 m/s
  stops in 0.2 m. It hits nothing.

---------------------------------------------------------------------------------------------

## 6. The train and SIM_T0

`scripts/actors/train.gd` (cornertest's train extends it unchanged):
- SPEED 12.5 toward -s (:20), PERIOD 32 (:21), S_TIP_IN 48 (:25), S_TAIL_OUT -4 (:26);
- `s_tip_at(t)` (:83-90): `tau = fposmod(t + tau0, 32)`; hidden while tau > t_move; else
  `s_tip = 48 - 12.5 tau`;
- the pose is a pure function of Sim.t (:96).

From the cornertest data: length L 65.72, tau0 2.538, t_move 9.418. The tip moves toward -s
(south-west), and the body covers s_tip .. s_tip + 65.72.

**Requirement**: the whole train over opening 2 (s 63.05..86.80) when the car passes:
s_tip <= 63.05 and s_tip + 65.72 >= 86.80, so s_tip is in [21.1, 48]. I choose **s_tip 30.0**
at the passage, i.e. tau 1.44:

```
Sim.t at passage = tau - tau0 = 1.44 - 2.538 = -1.098  (mod 32) = 30.902
S_VIA = 34.497
SIM_T0 = 30.902 - 34.497 = -3.595   ==  28.405 (mod 32)
```

**SIM_T0 = 28.405** (Sim.t = SIM_T0 + s while scripted). AS BUILT the passage is s 34.607: **SIM_T0 = 28.295** (A.6).

| s | t | tau | s_tip | |
|---|---|---|---|---|
| < 33.06 | < 45.04 | > 9.418 | hidden | |
| 33.06 | 45.04 | 0.00 | 48.0 | **pops in** (whole train at once, behind the right building in the cornertest frame only) |
| 34.00 | 46.36 | 0.94 | 36.2 | |
| 34.50 | 46.87 | 1.44 | 30.0 | **the car under opening 2** |
| 35.00 | 47.4 | 1.94 | 23.7 | the tail leaves opening 2 at about s 35.1 |
| 38.35 | 52.0 | 5.29 | -18.2 | at the hand-over |

The pop-in at t 45.0 happens in plain view from the pull-out shots (the train's S_TIP_IN was
tuned for the cornertest frame, not for a camera south-west of the viaduct). See section 11.

---------------------------------------------------------------------------------------------

## 7. Obstacles I verified, and what I saw (renders in `screenshots/getaway_work/path/`)

7 renders, all through `tools/shot.py`, scene openworld:

1. `east_from_dive.png` (`--cam=-75,300,-40,-112,-12,60`, from the pull-out looking east)
   - The canyon between the dive line and the viaduct is clear. The train is on the viaduct.
   - MERIDIAN is on the right and the COURIER on the left; MERIDIAN's bridge is a thin band at
     L4.
2. `east_from_viaduct.png` (`--cam=20,285,10,-90,-6,55`)
   - A large dark mass ahead to the right: the Kreuzung's N1 / N2 / right_upper towers. This
     is what forced the route change (section 11).
3. `east_labels.png` (`--cam=-40,300,0,-90,-10,60`): the same composition from further
   back; COURIER left, dark towers right of centre.
4. `top_canyon.png`: a perspective from above; not readable, discarded.
5. `top_ortho.png` / `top_ortho_grid.png` (`--cam=150,900,0,0,-89.9,30`)
   - The tall block at x about 100..137, d 3..-20 is N2. MERIDIAN's bridge hole is lit at
     x about 200..215.
6. `down_north_half.png` / `_grid` (`--cam=60,330,-20,0,-89.9,70`)
   - The viaduct diagonal with the train; the N1 and N2 tops.
   - The canyon's north half below is haze; nothing visible above y 218.
7. `handover_ahead.png` (`--cam=190,285,-18,-90,-3,50`, from the hand-over looking east)
   - COURIER wall left (lit strip), MERIDIAN dark right.
   - The canyon recedes in the centre; low roof blocks and terraces at about y 250..270
     left-centre.
   - No crossing at the car's height.

**From the code:**
- **Free towers in the canyon, x -135..200**
  (`openworld/gen/backdrop_depth.gd` `_free_towers`):
  - only the north row exists in the hand-built columns D / E / F, centred at d 22..31;
  - capped at the lowest common layer minus DEPTH_UNDER 26 = **218**;
  - the path is never below 246 there, so the margin is at least 27.7 m.
- **Kreuzung buildings in the canyon** (`cornertest/regions/east_street.gd`, `right_upper.gd`;
  offset y +244, d -137; `far_towers` is false in the open world, `handbuilt.gd:171`):
  - N1 x 54..70, d -41..-15, top 384..408; nearest pass more than 15 m;
  - N2 x 94..118, d -21..5.3, top 340..392; 6.93 m;
  - right_upper tower x 14..36, d <= -21; more than 20 m;
  - street bridge x 100..105.2, d -46.8..-21, deck 246.85; more than 35 m.
- **The plaza's edge**: the E3 lot is north of the canyon (d >= 45); the path stays at
  d <= 24, so more than 31 m.
- **MERIDIAN's bridge** (`station/plan.gd`): x about 215..235, deck 244. The path crosses over
  it at y about 277 after the hand-over, 32 m above.
- **Not verified**: the G column's generated free towers and crossings (x 315..435). Only the
  render covers them.

---------------------------------------------------------------------------------------------

## 8. Time table and RATE (SUPERSEDED: A.3 and Path.RATE_PROPOSAL)

RATE `[t, rate]`, piecewise linear (the clock integrates by trapezoids):

```
const RATE := [
	[0.0, 1.0],
	[18.5, 1.0], [18.8, 0.3], [20.69, 0.3], [21.09, 1.0],   # HALL: the hop, slow from take-off to past the apex
	[25.5, 1.0], [26.5, 0.1],                               # VESTIBULE: slows onto the glass
	[30.0, 0.08], [32.0, 0.3], [33.2, 0.7],                 # GLASS: the burst, the terrace, the tip-over
	[35.6, 0.7], [36.0, 0.35], [37.6, 0.35], [38.0, 0.7],   # DIVE: dip for dodge 1 (Q4)
	[38.9, 0.7], [39.3, 0.35], [40.9, 0.35], [41.3, 0.8],   # DIVE: dip for dodge 2 (Q5)
	[44.5, 0.8], [52.0, 0.725],                             # PULL-OUT, viaduct, climb
]
```

| beat (DESIGN.md) | screen t | story s | the car |
|---|---|---|---|
| TABLE | 0-6 | 0-6 | on the plinth |
| RUN | 6-12 | 6-12 | on the plinth |
| IGNITION | 12-17 | 12-17 | lift 15.4-16.2, turn 16.2-17.5 |
| HALL | 17-23 | 17-21.43 | charge 17.5-18.45 (t 18.45); take-off 18.45; **apex t 20.54**; arch t 21.70 |
| VESTIBULE | 23-26.5 | 21.43-24.48 | far zone, climb from t 23.0 |
| GLASS | 26.5-34 | 24.48-26.34 | **nose on the glass t 26.53**; balustrade t 32.54; nose down (dive line 1) t 33.78 |
| DIVE | 34-43 | 26.34-31.43 | dodge 1 t 36.58-38.53 (head 400 passed t 38.89); cap 46 m/s at t 39.79; dodge 2 t 40.99-42.39 (head 304 passed t 42.67); pull-out starts t 42.69 |
| PULL-OUT | 43-49 | 31.43-36.13 | lowest point t 44.96; train pops in t 45.04; **opening 2 t 46.87** |
| HAND-OVER | 49-52 | 36.13-38.35 | **T_HANDOVER t 52.00, s 38.347** |

- T_GLASS = 26.5 (the nose reaches the glass at t 26.53, s 24.485).
- T_HANDOVER = 52.0.
- SIM_T0 = 28.405.
- **Sensitivity:** the rate at the glass is about 0.1, so every 0.01 s moved in the hall's
  slow segment moves the nose-on-glass time by about 0.045 s. If the hall RATE keys change,
  re-solve the end of the hop's slow hold (20.69 / 21.09) so that s(26.5) = 24.485.

**Proposed quick-time windows** (to sit before the path events; shots owner to place them
against the cuts):

| id | window t | reason |
|---|---|---|
| Q1 | 12.6-15.2 (hold 1.2) | must resolve before the lift at 15.4 |
| Q2 | 17.6-18.4 | before take-off at 18.45 (the placeholder's 19.2 closes after take-off) |
| Q3 | 24.6-26.3 | as now |
| Q4 | 35.0-36.4, key **D** | before dodge 1 (36.58) |
| Q5 | 39.4-40.8, key **D** (see section 11) | before dodge 2 (40.99) |
| Q6 | 41.2-42.6 (hold 0.8) | before the pull-out at 42.69 |

---------------------------------------------------------------------------------------------

## 9. `path.gd` (draft, not run; BUILT from it, see getaway/path.gd and A)

Interpolation scheme:
- **Position**: cubic Hermite between keys with explicit velocity keys. It reproduces
  constant-velocity segments exactly, matches constant acceleration and smoothstep curves to
  within cm, and gives a C1 velocity.
- **Heading, pitch trim, roll** (keyed): Hermite with Catmull-Rom slopes. Angles are unwrapped
  along the keys, and a segment with equal end values stays flat.
- **w_hd and g_pitch**: smoothstep between keys.
- **Attitude**: `heading = lerp_angle(keyed, heading of v, w_hd)` (only when the horizontal
  speed is above 1), and `pitch = trim + g_pitch * atan2(vy, |v_h|)`.
- **Miss variants**: Hermite offset keys per Q-id, added to the position and the velocity
  (zero outside their keys), so the attitude follows the miss.
- **Before the first key**: hold. **After the last key**: constant velocity.

```gdscript
extends RefCounted
## getaway/path.gd (owner: path). DRAFT, NOT RUN. Numbers: getaway/notes/path.md.
## car(s, q) -> {space, xf, v, k}: the hero car's pivot (speeder BODY_PIVOT) at story time s.
##   space "hall" (hall-local) for s < S_GLASS, else "world". v in m per story second.
##   q: {"Q2": "hit"|"miss", ...}; missing ids count as hit.

const HX := 1.30
const HY0 := -0.93
const HY1 := 0.67
const HZ := 3.35
const CYL_R := 1.31
const PASS := 3.2

const S_GLASS := 24.5957
const S_NOSE_GLASS := 24.4853
const S_VIA := 34.4968
const S_HANDOVER := 38.3468

## [s, p, v, heading, pitch_trim, roll, w_hd, g_pitch]
const HALL := [
	[0.0,     Vector3(3.4, 1.35, -26.3),  Vector3.ZERO,                 205.0, 0.0, 0.0, 0.0, 0.0],
	[15.4,    Vector3(3.4, 1.35, -26.3),  Vector3.ZERO,                 205.0, 0.0, 0.0, 0.0, 0.0],
	[16.2,    Vector3(3.4, 1.83, -26.3),  Vector3.ZERO,                 212.0, 1.5, 0.0, 0.0, 0.0],
	[17.5,    Vector3(2.2, 1.83, -29.2),  Vector3(-1.0, 0.0, -4.0),     348.0, 0.0, 6.0, 0.0, 0.0],
	[18.45,   Vector3(0.0, 1.83, -38.2),  Vector3(0.0, 0.0, -15.0),       0.0, 0.0, 0.0, 0.0, 0.5],
	[19.2167, Vector3(0.0, 3.81, -49.7),  Vector3(0.0, 0.0, -15.0),       0.0, 0.0, 0.0, 0.0, 0.5],
	[20.0833, Vector3(0.0, 1.83, -62.7),  Vector3(0.0, 0.0, -15.0),       0.0, 0.0, 0.0, 0.0, 0.5],
	[22.9633, Vector3(0.0, 1.83, -120.0), Vector3(0.0, 0.0, -24.792),     0.0, 0.0, 0.0, 0.0, 1.0],
	[24.3619, Vector3(0.0, 5.18, -158.0), Vector3(0.0, 0.35, -29.547),    0.0, 0.0, 0.0, 0.0, 1.0],
	[24.5957, Vector3(0.0, 5.23, -165.0), Vector3(0.0, 0.0, -30.342),     0.0, 0.0, 0.0, 0.0, 1.0],
]

const WORLD := [
	[24.5957, Vector3(-75.0, 485.23, -76.94), Vector3(0.0, 0.0, 30.342),    180.0, 0.0, 0.0, 0.0, 1.0],
	[25.3859, Vector3(-75.0, 485.38, -61.0),  Vector3(0.0, -1.0, 10.0),     180.0, 0.0, 0.0, 0.0, 1.0],
	[25.8059, Vector3(-75.0, 482.9, -58.3),   Vector3(0.0, -8.5, 3.6),      135.0, 0.0, 0.0, 0.0, 0.85],
	[26.1859, Vector3(-75.0, 477.5, -57.0),   Vector3(0.0, -14.0, 0.0),      90.0, 8.0, 0.0, 0.0, 1.0],
	[27.8704, Vector3(-75.0, 440.0, -57.0),   Vector3(0.0, -30.525, 0.0),    90.0, 8.0, 0.0, 0.0, 1.0],
	[28.8097, Vector3(-75.0, 407.0, -50.5),   Vector3(0.0, -39.739, 0.0),    90.0, 8.0, 0.0, 0.0, 1.0],
	[29.4479, Vector3(-75.0, 379.641, -50.5), Vector3(0.0, -46.0, 0.0),      90.0, 8.0, 0.0, 0.0, 1.0],
	[29.8749, Vector3(-75.0, 360.0, -50.5),   Vector3(0.0, -46.0, 0.0),      90.0, 8.0, 0.0, 0.0, 1.0],
	[30.9401, Vector3(-75.0, 311.0, -40.5),   Vector3(0.0, -46.0, 0.0),     109.0, 8.0, 0.0, 0.0, 1.0],
	[31.1792, Vector3(-75.0, 300.0, -40.5),   Vector3(0.0, -46.0, 0.0),     109.0, 8.0, 0.0, 0.0, 1.0],
	[32.9944, Vector3(-25.833, 247.0, -23.57), Vector3(41.603, 0.0, 14.325), 109.0, 0.0, 0.0, 1.0, 1.0],
	[34.4968, Vector3(36.69, 251.0, -2.099),  Vector3(41.603, 2.0, 14.325), 109.0, 0.0, 0.0, 1.0, 1.0],
	[35.1168, Vector3(64.0, 258.5, -4.2),     Vector3(40.796, 4.0, -16.483), 68.0, 0.0, -18.0, 1.0, 1.0],
	[36.0468, Vector3(104.0, 264.5, -16.5),   Vector3(41.723, 4.0, -10.403), 76.0, 0.0, 6.0, 1.0, 1.0],
	[38.3468, Vector3(196.0, 276.0, -20.0),   Vector3(40.0, 3.0, 0.0),       90.0, 3.0, 0.0, 1.0, 1.0],
]

## miss offsets: id -> [[space, [[s, dp, dv], ...], damage], ...]; zero outside the keys
const MISS := {
	"Q2": [["hall", [
		[18.50, Vector3.ZERO, Vector3.ZERO],
		[18.85, Vector3(0, -1.05, 0), Vector3.ZERO],
		[19.04, Vector3(0, -0.62, 0), Vector3(0, 4.0, 0)],
		[19.30, Vector3(0, 0.35, 0), Vector3(0, 5.5, 0)],
		[19.45, Vector3(0, 0.62, 0), Vector3.ZERO],
		[19.75, Vector3(0, 0.25, 0), Vector3(0, -2.0, 0)],
		[20.05, Vector3.ZERO, Vector3.ZERO]], 0.25]],
	"Q3": [["hall", [
		[23.162, Vector3.ZERO, Vector3.ZERO],
		[24.5957, Vector3(0, -1.55, 0), Vector3(0, -0.6, 0)]], 0.2],
		["world", [
		[24.5957, Vector3(0, -1.55, 0), Vector3(0, -0.6, 0)],
		[25.0457, Vector3(0, -0.70, 0), Vector3(0, 1.8, 0)],
		[25.3859, Vector3.ZERO, Vector3.ZERO]], 0.0]],
	"Q4": [["world", [
		[27.8704, Vector3.ZERO, Vector3.ZERO],
		[28.5104, Vector3(0, 0, -4.941), Vector3(0, 0, -9.014)],
		[28.8097, Vector3(0, 0, -4.941), Vector3(0, 0, 9.014)],
		[29.4497, Vector3.ZERO, Vector3.ZERO]], 0.15]],
	"Q5": [["world", [
		[29.8749, Vector3.ZERO, Vector3.ZERO],
		[30.4549, Vector3(0, 0, -5.666), Vector3(0, 0, -13.97)],
		[30.9401, Vector3(0, 0, -5.666), Vector3(0, 0, 13.97)],
		[31.5201, Vector3.ZERO, Vector3.ZERO]], 0.15]],
	"Q6": [["world", [
		[31.1792, Vector3.ZERO, Vector3.ZERO],
		[32.9944, Vector3(0, -5.0, 0), Vector3.ZERO],
		[34.4968, Vector3(0, 8.6, 0), Vector3(0, 5.0, 0)],
		[35.3968, Vector3.ZERO, Vector3.ZERO]], 0.2]],
}


static func car(s: float, q: Dictionary = {}) -> Dictionary:
	var space := "hall" if s < S_GLASS else "world"
	var keys: Array = HALL if space == "hall" else WORLD
	var pv := _hermite(keys, s, true)
	var p: Vector3 = pv[0]
	var v: Vector3 = pv[1]
	var damage := 0.0
	for id in MISS:
		if String(q.get(id, "hit")) != "miss":
			continue
		for part in MISS[id]:
			if s >= float(part[1][0][0]):
				damage += float(part[2])
			if part[0] != space:
				continue
			var o := _hermite(part[1], s, false)
			p += o[0]
			v += o[1]
	var b := _basis(keys, s, v)
	return {"space": space, "xf": Transform3D(b, p), "v": v, "k": _k(s, minf(damage, 1.0))}


## Hermite with explicit velocities; hold before the first key; after the last key,
## constant velocity (extend) or zero (offsets).
static func _hermite(keys: Array, s: float, extend: bool) -> Array:
	var n := keys.size()
	if s <= float(keys[0][0]):
		return [keys[0][1] if extend else Vector3.ZERO, Vector3.ZERO]
	if s >= float(keys[n - 1][0]):
		if not extend:
			return [Vector3.ZERO, Vector3.ZERO]
		return [keys[n - 1][1] + keys[n - 1][2] * (s - float(keys[n - 1][0])), keys[n - 1][2]]
	var i := 0
	while float(keys[i + 1][0]) < s:
		i += 1
	var a: Array = keys[i]
	var c: Array = keys[i + 1]
	var h := float(c[0]) - float(a[0])
	var t := (s - float(a[0])) / h
	var t2 := t * t
	var t3 := t2 * t
	var p: Vector3 = (2*t3 - 3*t2 + 1) * a[1] + (t3 - 2*t2 + t) * h * a[2] + (-2*t3 + 3*t2) * c[1] + (t3 - t2) * h * c[2]
	var v: Vector3 = (6*t2 - 6*t) / h * a[1] + (3*t2 - 4*t + 1) * a[2] + (-6*t2 + 6*t) / h * c[1] + (3*t2 - 2*t) * c[2]
	return [p, v]


## keyed channel (3 heading, 4 pitch trim, 5 roll): Hermite, Catmull-Rom slopes, angles unwrapped
static func _chan(keys: Array, s: float, col: int) -> float:
	var n := keys.size()
	var vals := PackedFloat64Array([float(keys[0][col])])
	for j in range(1, n):
		var d := float(keys[j][col]) - vals[j - 1]
		if col == 3:
			d = wrapf(d, -180.0, 180.0)
		vals.append(vals[j - 1] + d)
	if s <= float(keys[0][0]):
		return vals[0]
	if s >= float(keys[n - 1][0]):
		return vals[n - 1]
	var i := 0
	while float(keys[i + 1][0]) < s:
		i += 1
	var s0 := float(keys[i][0])
	var s1 := float(keys[i + 1][0])
	var h := s1 - s0
	var t := (s - s0) / h
	var flat := absf(vals[i + 1] - vals[i]) < 1e-6
	var m0 := 0.0 if (flat or i == 0) else (vals[i + 1] - vals[i - 1]) / (s1 - float(keys[i - 1][0]))
	var m1 := 0.0 if (flat or i + 1 == n - 1) else (vals[i + 2] - vals[i]) / (float(keys[i + 2][0]) - s0)
	var t2 := t * t
	var t3 := t2 * t
	return (2*t3 - 3*t2 + 1) * vals[i] + (t3 - 2*t2 + t) * h * m0 + (-2*t3 + 3*t2) * vals[i + 1] + (t3 - t2) * h * m1


## w_hd (6), g_pitch (7): smoothstep between keys
static func _lin(keys: Array, s: float, col: int) -> float:
	var n := keys.size()
	if s <= float(keys[0][0]):
		return float(keys[0][col])
	if s >= float(keys[n - 1][0]):
		return float(keys[n - 1][col])
	var i := 0
	while float(keys[i + 1][0]) < s:
		i += 1
	var t := smoothstep(float(keys[i][0]), float(keys[i + 1][0]), s)
	return lerpf(float(keys[i][col]), float(keys[i + 1][col]), t)


static func _basis(keys: Array, s: float, v: Vector3) -> Basis:
	var hd := _chan(keys, s, 3)
	var vh := Vector2(v.x, v.z).length()
	if vh > 1.0:
		var hd_v := rad_to_deg(atan2(v.x, -v.z))
		hd += wrapf(hd_v - hd, -180.0, 180.0) * _lin(keys, s, 6)
	var pitch_v := rad_to_deg(atan2(v.y, maxf(vh, 1e-6))) if (vh > 0.3 or absf(v.y) > 0.3) else 0.0
	var pt := _chan(keys, s, 4) + _lin(keys, s, 7) * pitch_v
	var rl := _chan(keys, s, 5)
	return Basis.from_euler(Vector3(deg_to_rad(pt), deg_to_rad(-hd), deg_to_rad(-rl)))   # YXZ


## engine, lamps, hover, boost: closed-form ramps on s; damage summed from the misses
static func _k(s: float, damage: float) -> Dictionary:
	return {
		"engine": clampf((s - 12.2) / 2.0, 0.0, 1.0),
		"lamps": clampf((s - 13.0) / 1.0, 0.0, 1.0),
		"hover": clampf((s - 15.4) / 0.8, 0.0, 1.0),
		"boost": clampf((s - 17.5) / 0.6, 0.0, 1.0) * (1.0 - clampf((s - 24.6) / 0.8, 0.0, 1.0))
			+ clampf((s - 31.2) / 1.0, 0.0, 1.0),
		"damage": damage,
	}


## sample frames for the collision check: [{s, space, xf}], every ds story seconds
static func samples(q: Dictionary, s0: float, s1: float, ds: float = 0.01) -> Array:
	var out := []
	var s := s0
	while s <= s1 + 1e-9:
		var c := car(s, q)
		out.append({"s": s, "space": c["space"], "xf": c["xf"]})
		s += ds
	return out


## required margin at s on the outside path (section 10): 1.0 near the window, else PASS
static func margin_at(s: float, y: float) -> float:
	return 1.0 if (s < 26.6 and y > 468.0) else PASS
```

Notes for the builder:
- The Hermite in GDScript multiplies `float * Vector3`; GDScript accepts that order.
- `smoothstep(from, to, x)` is the Godot built-in.
- `Basis.from_euler` defaults to YXZ, and that is the order assumed here.
- k.damage counts a miss as soon as its first offset key is passed. The QTE owner may prefer
  to key the damage at the impact s, which is given per miss above (Q2 18.81, Q3 24.49,
  Q4 28.90, Q5 31.02, Q6 34.46).

---------------------------------------------------------------------------------------------

## 10. The collision check (outside, all hits)

- **Shape**: a CapsuleShape3D, radius `CYL_R + PASS` = 4.51 and height `2 * HZ + 2 * 4.51`
  = 15.72. Its axis runs along the car's nose: shape transform =
  `xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)`.
  - "No contact with the capsule" is exactly "the speeder's flight cylinder (r 1.31, length
    6.7) keeps at least 3.2 m from everything".
  - This is the same test my Python check ran: segment distance >= 4.51.
- **Where**: the open world with the casino tower, the Kreuzung, MERIDIAN and the plaza
  loaded. Call the speeder's `Collisions.refresh()` (`openworld/speeder/collisions.gd:43`)
  first, because the copies are otherwise rescanned only every SCAN_SECONDS 1.0.
- **Query**: `PhysicsDirectSpaceState3D.intersect_shape` with a
  `PhysicsShapeQueryParameters3D`, `collision_mask = Collisions.FLIGHT_LAYER` (1 << 3). Run it
  at each of `samples({}, S_GLASS, S_HANDOVER, 0.01)`. A ShapeCast3D swept between
  consecutive samples is equivalent; the step at 46 m/s is 0.46 m, well under the radius.
- **Pass rule**:
  - no hit with radius `CYL_R + margin_at(s, y)`;
  - from the glass until the pivot is below y 468 (s < 26.6), margin 1.0, because the terrace,
    balustrade, corbel and the window itself are close by design;
  - exclude the glass pane and the portal's door leaves (they break).
- **Expected minimum margins** (my Python model, boxes from the code):

  | obstacle | margin | at s |
  |---|---|---|
  | ring-2 head 304 | 3.51 | 31.25 |
  | ring-1 head 400 | 3.69 | 29.88 |
  | viaduct | 4.87 | 34.76 |
  | terrace + balustrade (relaxed zone, the tip-over) | 1.88 | 25.88 |
  | corbel | 6.00 (relaxed zone) | |
  | core / pier under the corbel | 6.69 | |
  | N2 | 6.93 | 35.76 |
  | ring-2 pair 276 | 7.15 | |
  | free towers | 27.7 | |
  | plaza lot | 31.1 | |
  | MERIDIAN bridge | 32.9 | |

  If Godot finds less than 3.2 anywhere, my box model of that obstacle was too small; the
  pier heads are the ones to look at first (their crowns may carry ornament above the round
  numbers 400 / 304).
- **Misses**: run the same samples with each Q-id set to "miss". The expected first contacts
  are those named in sections 1-4 (Q4 at 28.90, Q5 at 31.02, Q6 at 34.46, each about 0.35 /
  0.35 / 1.31 m deep). These contacts are meant to happen: they are the scrape.
- **The hall** is not on the flight layer. Check it against the hull box itself (margin 0)
  with the hall-set colliders, or with the table of section 1.

---------------------------------------------------------------------------------------------

## 11. Corrections to DESIGN.md (and to the placeholders)

1. **The canyon east of the tower is NOT empty.**
   - The Kreuzung (cornertest, installed with DROP_D -137, y +244) stands in its south half:
     N1 (x 54..70, d -41..-15, top 384..408), N2 (x 94..118, d -21..5.3, top 340..392), and
     the right_upper tower (x 14..36, d <= -21, top about 374).
   - Any route that leaves the viaduct on its south side heading east hits them.
   - The path uses **opening 2**, then turns left to run east at d 16..20.
2. **The E column is x 15..135, not -15..105.** The D|E side canyon is x -15..15
   (`openworld/plan.gd`, x = -585 + 150c).
3. **Hall facts.**
   - The great arch's right spring is about 8.55, not 9.5.
   - The arch's clear width below 1.6 is x -5.76..6.08 (the plinths).
   - The recess is x -6.09..7.21 (`arch.gd:457-459`), not -9..10.
4. **"Dodge right then left" (Q4 D, Q5 A) does not fit the tower.**
   - Both pier heads stand on the same x -75 line, one ring further out each time, so both
     dodges move the car AWAY from the wall: the same direction.
   - With the attitude of this path (nose down, roof east, the wall on the car's left), that is
     the car's right, so **screen RIGHT, key D, for both**.
   - **Q5 should be D**, unless a cut flips the screen.
5. **The shots draft (`notes/shots.md` rule 5) assumes the roof faces south.** On this path it
   faces east (heading 90 in the dive, 109 after dodge 2), so the wall is on the screen's LEFT
   in the chase frame, not at the bottom.
   - I chose the east roof so the pull-out is a pure pitch-up toward the viaduct, and so that
     "away from the wall" is a lateral move on screen.
   - If the shots owner wants the wall at the bottom, the car must roll 90 degrees during
     the tip-over, and the dodges become screen-UP moves with no D/A meaning.
6. **Event times differ from the shots draft's event table** (`notes/shots.md` section 2):

   | event | shots draft t | this path t |
   |---|---|---|
   | leaves the plinth | 17.0 | lift 15.4, moves at 16.2 |
   | take-off | 19.9 | 18.45 |
   | apex | | 20.54 (matches) |
   | arch | 22.4 | 21.70 |
   | glass | | 26.53 (matches) |
   | balustrade | 32.6 | 32.54 (matches) |
   | head 400 passed | 37.4 | 38.89 |
   | head 304 passed | 40.8 | 42.67 |
   | lowest point | 43.6 | 44.96 |
   | viaduct | 46.6 | 46.87 (matches) |
   | hand-over pose | (150, 262, z 30) | (196, 276, z -20), heading 90 |

   The cuts should move to these. The RATE of section 8 replaces the placeholder's.
7. **Q2's placeholder window (17.8-19.2) closes after take-off (18.45).** Use 17.6-18.4.
8. **The train pops in in plain view.**
   - `scripts/actors/train.gd` shows the whole train at once when tau wraps to 0 (s_tip 48).
     S_TIP_IN was tuned so the pop hides behind a building in the cornertest frame.
   - Seen from the pull-out (south-west of the viaduct), it appears at t 45.0, 1.8 s before
     the passage.
   - Fix it in the getaway's own module, not in the shared train: while scripted, pose the
     train for s_tip > 48 too (an extension of the same closed form, run after the train's
     `_process`), or hide the pop with the cut at 45.0.
9. **The hall hop is tighter than "clear air" suggests**: 2.82 m of air for a 1.60 m car.
   - The margins are 0.38 m (pendant) and 0.57 m (heads).
   - If the players stand up (RUN beat), the heads rise to about 2.9 and the hop does not fit:
     the players must stay seated, or duck.
10. **The far zone needs only 3.4 m/s2.**
    - Glass at 30.3 m/s. The terrace brake after the glass is 25.7 m/s2, to 10 m/s at the
      balustrade.
    - Without that brake the car would overfly the terrace and the tip-over would happen 30 m
      out, away from the wall the dive needs.

---------------------------------------------------------------------------------------------

## 12. Open questions (only the user can answer)

1. **Q5's key.** Both dodges go away from the wall, so on screen both go right.
   - Should Q5 be D too (my proposal)?
   - Or should the second dodge be shot from the other side (wall on the right), so it reads
     as A?
2. **The players at the table.**
   - Seated through the hop (it fits by 0.57 m), or
   - standing and ducking (then the hop must go higher, and the chandelier's lowest pendant
     must be raised or swing away)?
3. **The train.** Pop in on a cut, or be extended so it rolls in from off-frame?
4. **The route east.** The Kreuzung towers stand in the canyon. Is the left swerve past N2
   wanted as a beat (it is the last close pass before the hand-over), or should the route go
   higher, over the Kreuzung (roofs at 384..408), and lose the viaduct?
