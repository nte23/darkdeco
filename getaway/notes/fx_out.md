# The getaway: outside effects (owner: fx outside)

Three effects, one file each, plus helpers. Every one is a module of the director's shape
(`setup(d)`, `update(c)`, `restart(d)` where it caches) and a pure function of `(c.s, c.q)` (and
of `c.car`, `c.car_v`, `c.car_k`, `c.cam`, which the director computes for the same s and q; a
`--gw-cam` override is resolved the same way the director does, from `d.cam_override`).
Nothing builds up from frame to frame. Seeds are fixed. Layouts are cached per quick-time result.

| file | what |
|---|---|
| `getaway/fx/streaks.gd` | SPEED: pale lines fixed in the air along the route, dive to viaduct, only in views along the route |
| `getaway/fx/sparks.gd` | SPARKS of the four miss scrapes (T1 hall, T2 / T3 pier heads, T4 soffit), a directed fan |
| `getaway/fx/spill.gd` | the lamps' light: short crisp fans on the tower face and the viaduct, a lit edge line on pier heads, the opening |
| `getaway/fx/streaks_lines.gd` | helper: one mesh rebuilt per frame; screen-px lines, triangles, soft patches, crisp strips (`strip`) |
| `getaway/fx/streaks_geo.gd` | helper: the stone near the route (tower south face by ring and pier head, viaduct opening 2) |

Load for renders (`fx.gd` is the glass owner's dispatcher; the lead adds these names to its list):
`--extra=--gw-mods=car,res://getaway/fx/streaks.gd,res://getaway/fx/sparks.gd,res://getaway/fx/spill.gd`

## v2 (after the art review of fxout_02)
- streaks: drawn only when the camera's forward is within 30 deg of the route at the car (either
  way), gone at 45 deg, so side views show none (no rain, no wires). The tube is 3-6.5 m off the
  route, a line every 2.2-3.6 m, each 8-15 m long, alpha up to 0.85, 2 px, fog 0.12. Each line is
  cut in 8 pieces and faded within 5.5-9.5 % of the frame width of the vanishing point. The warm
  tint near the lamps is gone.
- sparks: a fan thrown BACK along the surface, against the travel: a 25 deg cone (T4: 30 deg)
  that hugs the surface (lift 2-12 deg). Each spark is born at the contact as it is at its birth
  and stays fixed in the world. The contact window comes from the path, so a contact of a few
  hundredths of a second (the soffit) still gets its fan. 18 sparks for T2 / T3, 14 for T4, 16
  for T1; about 6-10 in flight at once.
- Each spark is a 2 px line, 0.5-1.9 m long, hot `#f6c27a` at the root and amber at the tip,
  fading with age. The flame core is gone. T1 and T4 get a tight ~10 px hot point at the live
  contact. On stone there is a 2.6 m crisp smear at alpha 0.3. The T4 root is kept on the
  soffit (its width and the opening's length).
- spill: the long soft column is replaced by one fan per lamp on the face:
  - 2.8 m long, half width 0.12 m to 0.95 m, crisp side edges, fading along its length only;
    `#d08e4d` at peak alpha 0.3, cooling to `#636a66`; it follows the beam's direction on the
    face and breaks at a pier head's edge.
  - The pier-head top: no oval, only a thin lit line (2 px, 3.6 m) along its front edge.
  - The viaduct face gets the same kind of fan.
  - The opening's patches are flat with a narrow rim.
  - Lamp points are from the car's `car_body.gd` LAMP through the mount: (+-0.86, -0.07, -3.18).

## Spans (story seconds, Path.EVENTS)
- streaks: s 26.1 .. 35.9, city only, hidden in free flight and whenever the view is not along the route.
- sparks: each miss from `scrape_<id>` - 0.07 to + 0.62.
- spill: s 25.9 .. 35.2, city only.

## Checks (v2)
- purity: `sheet.py --times 38.6856,38.7428,38.8571` (T2 miss, style:-88,402,-30,27,0, tower)
  tile t038.74 vs `at.py 38.7428` alone (`pure2_still_t038.74.png`): max difference 0.
- spans: t 5 (hall) and t 52 (hand-over), T2 miss, with and without the three modules: max
  difference 0 (`span_mine_*`, `span_none_*`).
- no SCRIPT ERROR / Parse Error from these files in hall and city frames.

## Weak
- The car's own head-lamp beam (`car_body.gd` Glow.beam, 17 m) hangs down from the nose in the
  dive and still reads a little like exhaust; the spill fan now sits beside it.
- T1 sparks are mostly hidden by the car's body from the hall cameras.
- The shot cameras S24 / S26 at present show the car small or out of frame; streaks were judged
  with a car-space check camera `car:0,1.6,11,0,0,800,836,470`.

## Wanted from other owners
- lead: add `streaks`, `sparks`, `spill` to the list in `getaway/fx/fx.gd`.
- car: in the dive (s 26.1-31.3) shorten the head-lamp beam, or fade it, so it does not read as exhaust.
  During a scrape (k.scrape > 0) halve the lift-pad glows so the spark root is the only hot point.
- shots: speed reads in shots that look along the route (within 30 deg); a pure side view shows no streaks by design.

## Round 4 (owner: outside): ext and the misses

### ext (getaway/ext/)
- `ext.gd`: the module. DIVE_T0 32.0, DIVE_T1 43.55 (camout's cut). Down-shot veils (haze sheets at
  y 452..124) only in S20/S22/S24 inside t 32-43.55 on the city. The old lip strips, crest bands and
  LEDGE car halos are gone. It loads three parts once under stage.city (`--gw-ext=0` skips them):
- `ext_world.gd` (static, always shown with the city, also after the hand-over):
  - the teeth: the centre pier heads (x -84.5..-65.5, crests 400 / 304) get a two-band stone cornice
    (fronts 0.75 / 0.38 m out) and two lanterns each, on posts at the cornice corners, always lit;
  - the foot: four bridges across the main canyon, deck tops 236 / 196 / 150 / 100, from the ring-2
    pier fronts (d 46.1) south into row 3, keel and solid parapets, fog weight 0.7 so each reads a
    shade darker than what lies under it; walk + flight colliders;
  - the ONE warm place: on bridge 1 (x -64.4..-55.6) a lit door in the pier, a fan of light on the
    deck, a lantern on the east parapet, a kiosk (d 29.8-39.8) whose roof is a lit skylight.
- `ext_train.gd`: a stand-in copy of the shared train's body (lights stripped) drawn on the stretch
  before s 48 where the shared train is hidden, so it rolls in instead of popping in whole. Same
  timetable (SPEED 12.5, PERIOD 32), a function of Sim.t. The shared train is not edited.
- `ext_dim.gd`: dark washes (alpha 0.82, spread 2.5 m) over the tower's lit south slits and slots
  below y 402 (16 found), plus the slots' side walls 9.5 m deep, for t 39.3-43.55 (camout's ask).
- `ext_paint.gd`: `lamp_halo` (a small depth-tested fogged billboard) added.

### misses (fx/sparks.gd, fx/spill.gd)
- T2 / T3 contacts sit on the new cornice fronts (planes d 54.95 / 45.15, tops 395.55 / 299.55); fan
  60 deg wide, 4-24 deg off the stone, 40 sparks; a hot-to-amber smear on the stone and a gouge along
  the band's top edge. No flash, no white, nothing round. spill.gd: the lamp amount is lamp² (the car
  asked for it); the head line sits on the cornice top.
- streaks.gd: each line also fades by its own direction against the view, so on the curved
  pull-out no line crosses the frame as a scratch.

### checks (round 4, screenshots/getaway_work/outside/)
- live all-hit h1_*/h2_* (36.2-51.9), all-miss m2_*/m3_*/m4_*; hall parse_t008.00; a still at 40.0
  is pixel-identical to live h2_t040.00; check cam trainchk_t044.00; no SCRIPT ERROR in any log
  (hand-over at 51.9 included); selftest PASS (25/0).
- posted: outside_01 (LEDGE, T2), outside_02 (FALL2, the bridges), outside_03 (the train check).

### weak (round 4)
- T3's scrape is hidden behind the car's body in S24 (42.47): only a short line by the nose.
- The bridges below the first one are faint in the haze; the kiosk skylight is small from above.
- The ring-1 slots still read warm at 43.0 (S25) at the frame edge, at reduced brightness.
