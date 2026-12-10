# The cast (owner: cast)

Files: `getaway/cast/cast.gd` (the module "cast", EARLY), `getaway/cast/poses.gd` (poses for the
game's rig `scripts/actors/person_rig.gd`, which is never edited). Every figure is a pure function
of (c.s, c.idle, c.q) plus `Sim.t`; nothing builds up from frame to frame. Story seconds (s) come
from `Path.EVENTS`; gate and tap times from `timeline.gd` QTES through the clock.

## Who does what, when (story s; screen t in brackets where it differs)
| figure | when | what |
|---|---|---|
| the detective (casino `people.gd` player rig) | 0 .. 5.4 | seated at chair 2, two cards up; looks up at the stairs 3.2-3.65; cards down 4.4-5.0 |
| | 5.4 .. 5.9 | rises, the chair kicked back |
| | 5.85 .. 10.7 | runs (mocap) round the car to its left door |
| | 10.7 .. 11.6 | the vault: hands planted on the left sill (z 0.62), bowed over them, legs drawn up over the door, down into the seat |
| the driver (cast rigs under `d.car_mount`, hall look / city look) | 11.6 .. hand-over | the speeder driver's rest pose plus: the right hand on the starter 12.0-12.5 (presses at G1), idle breathing and glances at the gates, the lean of the path's acceleration, the duck at the glass, hanging nose down in the dive |
| | dodge 1 / dodge 2 | from the tap window's open (T2 35.60, T3 39.70) to the dodge's start (36.77, 40.90): leans 27 deg to his right (the open side, the car's +X), head turned 48 deg right, the wheel turned right 18 deg; in the slide the wheel goes to 55 deg more; lets go 0.6 s after the slide is done (38.53, 42.34) |
| | pull-out (E) | from T4's window close (42.60) over the pull-out to the lowest point: leans back 16 deg, sinks 3.5 cm into the seat, head pressed down, hands pulled back 7 cm toward him |
| | a missed tap | a shove that rings out in about a second from the scrape: T2 at 38.66, T3 at 42.44 sideways; T4 (scrape s 34.577) forward |
| | the hand-over | the cast rigs are only on while `c.phase == "script"`; `release(d)` hides them. One hat after 51.997 |
| two house men | 1.4 .. | appear on the landing; A points at him 4.5-6.3; walk down 6.2 / 6.45 .. G1 - 0.2 / - 0.35; wait at the foot while the scene waits for F and W (idle sway); at launch + 1.1 / + 1.25 (s 18.1 / 18.25) they dive up the bottom steps and apart across the flight (the first toward the near wall, the second away), body first, and lie there |
| five players (casino `players.gd`) | 5.3 .. | heads follow him; at ignite + 0.25 (+ 0.08 each) they rise, run (mocap, trapezoid speed) to FLEE_TO at the dais' rim, crouch facing the car, hands on their hats from takeoff - 0.7 to landing + 1.2 |
| gambler, balcony watchers | 6.9 / 5.8 .. | turn to him, then to the car |
| terrace figures (tower) | glass - 0.1 .. | the doorway pair dives aside, the two rail men duck as the car comes over the rail |

## The dark face
The detective is faceless and dark in every getaway frame. Done without new rigs or edits of
other files: each rig's own material is copied once into a tinted shader (the rig shader's code
with `COLOR.rgb` passed through `cast_tone()`): a vertex colour with luma above a threshold is
scaled down and keeps 35 % of its colour.
- hall look (casino palette): everything above luma 0.115 (skin, shirt, sweater, tie) x 0.75; the
  hands stay, one small step lighter than the face. Applied to the casino detective (the run) and
  the hall driver, so the swap at the vault's end does not change.
- city look (speeder palette): skin and shirt (above 0.20) x 0.19 (= the coat), sweater and tie
  (above 0.15) x 0.75; the hands x 0.44 (one step lighter, they read on the wheel), the cuff x 0.19.
- the speeder's own seated driver gets the same tinted material in `release(d)` (no edit of
  `speeder/`), and back its own in `restart(d)`. The cast's city driver and the speeder's driver
  have the same palette and the same tinted material, so the hand-over frame does not change.
Constants: `TINT_*`, `TINT_SAT` in cast.gd.

## Constants another owner may need (car model space: nose -X, +Y up, the left side +Z)
| what | value |
|---|---|
| driver rig (speeder/driver.gd) | `DRV_POS` (1.17, 0.368, 0.44), turned -90 deg |
| wheel | `WHEEL_C` (0.784, 1.216, 0.44), r 0.224, top toward him (`WHEEL_UP` (0.4695, 0.8829, 0)); `grip_at(i, phi, pull)` |
| door / sill | `DOOR_Z` 0.80 (flank), `DOOR_TOP` 0.85 (sill), `SILL_Z` 0.62 (hands) |
| starter | `STARTER` (0.55, 1.03, 0.12) |
| the dive moves | `dive_moves(s, q)` -> {dodge, wheel, pull, jolt_side, jolt_fwd} |

## Checked (frames in `screenshots/getaway_work/cast/`)
- one driver over the hand-over: `hats_t051.90`, `hats_t052.10`, `hats_t054.00` (live, flight city).
- dark face: `face_t014.50` (hall close), `dive1_t041.30`, `dive1_t042.90` (nose shots), `s11_t020.90`.
- hard points: `vault_t010.95`, `vault2_t011.20`, `vault_t011.45`, `starter_t012.45`.
- the dodges: `dive2_t036.50` / `t037.60` (S22), `dive2_t040.60` (S24), `dive2_t041.40` (S25), `dive2_t032.80` (S19).
- misses: `miss_t042.50`, `miss_t042.62` (jolt at the ring-2 head).
- hall strips: `hall2_sheet` (players leave the table, men wait at the foot), `hall4_*` (the men's dive).

## Still weak
- In LEDGE (S23) the car is about 80 px: his lean cannot be read there.
- The players' palette keeps its pale faces (the silver-haired player reads as a light head in S11);
  only the detective is faceless by the brief.
- From the nose (S21, S25) the hands sit behind the windscreen frame; the pull at E reads mostly
  in the torso and the head.
