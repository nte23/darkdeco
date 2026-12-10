# The hero car (owner: car)

## Files
- `getaway/car/car.gd`: the director's module "car". `setup(d)` builds the body once under
  `d.car_mount` and registers it (`d.set_car_body`), and the beams' floor spill under
  `d.stage.fx_hall` (layer 1 << 19); `update(c)` sets the states and the spill as a pure function
  of the frame; `restart(d)` puts it on display; `warm(d)` lights every piece once; `release`
  hides the spill.
- `getaway/car/car_body.gd`: the body (draws, keeps no state). `build(world, parent, fogw)`.
  Only this file changes if the user picks another body.
- `getaway/car/car_glow.gd`: the painted light: one shader (flat glow, camera-facing halo, axial
  beam that turns toward the camera or lies flat, lens disc (round or oval), painted strip/pane),
  one material per light so a state is one uniform per light.
- `getaway/car/car_state.gd`: the states: `from_k(k, s, q, idle, gate_w, city)`, `after(...)`,
  `preset(name)` (display, ignite, idle, drive, boost, damaged, warm), `apply(root, st)`.
- `getaway/car/car_prop.gd`: the car as a `--gw-prop` for sheets, look
  `"<set>-<state>[-nodriver]"`, with the detective on the speeder's seat in a dark faceless look.
- `getaway/car/selftest_car.gd`: the car's self-test lines.
- `concept_a.gd`, `concept_b.gd`, `concept_c.gd`: the three concepts (frozen).

## Round 3 (2026-12-10): the sides the dive sees, and the light
The hard points did not move (table below). What was added, all in `car_body.gd` / `car_state.gd` /
`car_glow.gd`:
- From behind: the tail's centre seam drawn one cool step lighter (SWEEP, a ridge down the tail);
  ONE slim cool bumper blade (`#2c4349`) wrapped round the tail at the rear fenders' foot (y 0.615,
  |z| <= 0.70, x up to 3.49); tail lenses smaller (TAIL_R 0.042 -> 0.032) and deeper (core and halos
  `#b0663a`, gains 0.38 / 0.16 / 0.03: never brighter than the head lamps).
- From below: a lift POD under each fender (4 closed small lofts, half length 0.48, half height
  0.075, half width 0.17, hanging 0.05 below the duct; equator `#2a4046` draws their outline); the
  lift glows now sit on the pods' bottoms; a KEEL down the belly's centre (`#24393f`, x -2.55..3.15);
  a skid-plate band on each fender's lower flank at -34 deg (`#2e464c`): the lighter rim lines that
  split the belly into hull and two fenders.
- Front: the grille is one flat tone (`#1b2c32`) with three thin dark bars; no rim, no light bars.
- Lamps: halo_core r 0.10, halo_soft r 0.20 (tighter); a hot core `hot_L/R` (`#ffd08a`, r 0.06,
  full in the city, 0.35 in the hall); `back_L/R` + `back_core_L/R`: the lamp's light past the nose
  (0.62 / 0.32 m ahead of the lens), view-gated in the shader (`Glow.face_gate`): on while the cosine
  between the nose axis and the direction to the camera is under 0.62, gone above 0.86, so it carries
  the warm point from behind, above and below (S20, S22, S23, S24) and leaves the nose shots to the
  lens. The lab's LEDGE halos (dive_final.gd HALO_SHOTS; the port's ext) can go.
- Beam: in the hall unchanged (15 m, soft). In the city (`BEAM_OUT`): 6.5 m, w1 0.95, crisp sides
  (side_pow 0.55, end_pow 1.25), gain x1.3; and the shader shortens it to 0.3 of its length and
  fades it to 0.5 as the view lines up with the beam (|cos| 0.45 -> 0.93; `view_w`), from the nose
  and from behind. Pure: it reads only the camera of the frame being drawn (it also follows the
  lab's camera and `--gw-cam`).
- Scrapes: while k.scrape > 0 the lift glows halve; the lift glows are 0.55 in the city anyway; a
  hot skid-plate strip `plate_T2` (left front fender) / `plate_T3` (left rear) at the contact, 1 ->
  0 over 0.5 s after `scrape_<id>`. T2 also dents the left front fender's crest (`_dent_pod`, a
  darker patch with a lighter crease) so it reads from above.
- `car.gd` declares `const EARLY := true` (its setup needs no city).
- Frames: `screenshots/getaway_work/car/d4_*` (live, lab cameras, T2 miss, tower city: 26.45 ...
  51.9), `oldledge_t038.60.png`, `pure_t036.20.png` (the still equals the live frame on the car:
  max difference 0); posted `car_07.png`.
- Weak: from straight below the body still reads as one long dark mass (the pods and lines help,
  the outline does not split); the fx spill draws a cone under the dead left lamp (not the car's);
  the hat reads brown in some frames (cast); the long warm streak beside the car in S21 / S25 / S24
  is the tower's own lit slit (present with `--gw-mods` without fx and without the car's beams):
  that is the "warm wedge".

## The body, round 2 (after the art review of car_01..03)
A 1930s teardrop ROADSTER (Figoni / Talbot-Lago) grown from concept B: a long narrow hood with an
upright grille in the middle of its nose (1.6 : 1, cool rim), the head lamps in the front
fender noses either side of it; front fenders joined to the body (an apron under the grille joins
them), sweeping down and back into the door; an upright framed windscreen (additive glass);
the open cockpit; the hood folded behind the seats as ONE low roll (replaces A's two headrest
humps); rear fenders ending in upright oval amber tail lenses; a short rounded tail. 7 closed
lofts in 5 shapes (hull, apron, fold, 2 front + 2 rear fenders). Tones: one smooth ramp per
solid by the height on its cross-section (no bands, no facets). The one warm chrome spear per
side runs under the fenders' widest line (hidden from behind and above), ends tapering in the
rear fender. Box: x -2.995..3.455, y 0.33..1.43 (windscreen top), |z| <= 0.92; skids at rest
y -0.12 (fold away with k.hover).

## Hard points (for the cast owner)
| what | model space |
|---|---|
| the driver rig (speeder/driver.gd) | (1.17, 0.368, 0.44), turned -90 deg; unchanged |
| grips (wheel centre (0.784, 1.216, 0.44), r 0.224, tilted 28 deg) | (0.784, 1.216, 0.216) / (0.784, 1.216, 0.664) |
| cockpit opening (ellipse on the hull top) | centre x 1.12, half length 0.50, half width 0.62 |
| left door sill (where the hands go) | z 0.62, y about 0.85 (car.gd prints the exact value at setup) |
| left flank outer face at the seat | z about 0.80 at y 0.62 (hull flank plus the rear fender's start) |
| starter | (0.55, 1.03, 0.12): on the dash top just behind the windscreen's foot |
| windscreen | foot x 0.34..0.44 on the cowl, top x 0.50..0.58, y 1.38..1.43, z +-0.60 |
| pivot | BODY_PIVOT (0.3428, 0.93, 0) |

Asked of the cast (getaway/cast/cast.gd): `DOOR_Z 0.82 -> 0.80`, `DOOR_TOP 0.99 -> 0.85`, the
vault hands at z 0.62 (the sill) not `DOOR_Z - 0.02`; `STARTER -> (0.55, 1.03, 0.12)`; in
`_driver(c, s)` also require `String(c.phase) == "script"` (after the hand-over the cast driver
stays visible on the mount next to the speeder's own driver: two hats); DET_CITY skin / hand to
the coat's value (`#1a1f22` / `#1c2226`): no pale face.

Asked of fx (getaway/fx/spill.gd `LAMPS`): the lamps moved: pivot frame
`lamp_l (-0.60, -0.13, -3.248)`, `lamp_r (0.60, -0.13, -3.248)`.

## States (car_state.gd)
- display (s before the lamps event): every lamp off, lift off, skids down; the display light on
  (a tight warm cone from 4 m above that ends on the car, and painted lit strips on the fender
  crests and the hood's shoulders), going out over the lamps event.
- ignition: the four lift glows come up one after another (0 / 0.07 / 0.16 / 0.25 s), flicker
  until k.engine is full; lamps by k.lamps; a flare halo (r 0.75 m) about 0.3 s wide peaking 0.42 s
  after the lamps event; beams by lamp^1.5; skids fold with k.hover; at G2 the lift glows breathe
  +-14 % with c.idle (weight 1 at the gate, 0 half a second either side).
- driving: beams 15 m, alpha 0.20 at the lens, soft sides and end (0.85 in the city); lift = a flat
  disc under each fender (0.6 x 0.3 m, peak 0.35) and a 0.12 m halo below (0.20 under boost).
- hall: the beams' spill on the floor (a flat fan 14 m, peak 0.11, fading as the car rises).
- damage: per missed tap a few short scratches at varied angles (#4a6168) from its contact on;
  T2 adds a dented darker panel (#10181d) on the left front fender; the left lamp dies with k.lamp_l.
- after the hand-over: lamps on (each as at the hand-over), damage kept, lift from |c.car_v|.
