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
