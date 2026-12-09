# THE QUORUM (scene `club`): working notes

Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/club.md` (row: `BIBLE.md` beside it).
Design and every shared number: `club/plan.gd` (DESIGN block at the top). Style rules:
`.agents/skills/darkdeco-style/SKILL.md`. Builder guide: `docs/BUILDING_GUIDE.md`.

## State after pass 1 of 6 (plan and massing)

- `plan.gd`: the design, all dimensions, the seams (`foot_y1()` = L1, `loggia_y0()` = 332),
  the rich door at `gate_y()` = L4, the arch / reveals / court functions, the loggia openings,
  the stone ramp (`stone_lift()` + `teal_mix()`, the strongest of the row: it is the monolith's
  only ornament).
- `solid.gd`: a small cell-grid solid builder (ordered boxes, air boxes cut recesses, the outer
  skin emitted with explicit normals; always closed). Use it for every new box-made part.
  `KEEP` (255) reserves cells that a hand-built solid fills (the arch spandrels).
  `light_zone()` subdivides faces only near the light sources (build-time budget).
- `regions/massing.gd`: all parts as three sections (FOOT / BLOCK / TOP), the arch by hand,
  the inward roof by hand; two lit signature elements: the loggia's glowing back walls and the
  court's door + glass column, each with painted falloff (`tower/light.gd` area sources).
- `tools/views.py`: aimed at a 396 m top; place views `gate`, `landing`, `shop_l2`, `dock_l1`,
  `lift_east`, `roof` added.
- Checks of the m5 run: 15 views ok, log errors/warnings 0, inside check 0 magenta pixels,
  `massing` built in 851 ms (42 855 verts).

## Decisions taken where the brief was open or had to bend

1. CORNICE 16 m (380..396), not 12 (384..396): at 12 m the cap vanished at 600 m. Top stays 396.
2. NO SEPARATE CORBELS: five 6 m teeth a face under the cornice read as machicolations (the
   rejected "castle"). Replaced by a continuous two-step bed (out 3.5 / ~6 m) over the loggia
   beam, in the cornice's painted shadow (`_shadow()`: stone darkens toward the cornice over
   24 m). Later passes: do not bring back rows of teeth.
3. CORNER PYLONS 12 m wide, 3 m proud, L1 .. cornice, with lighter edge strips at both edges:
   the monolith's strong verticals (the brief's "edge strips doing all the work" was not enough;
   the block read as a grey box). The loggia's free corner pier is the south-west pylon.
4. LOGGIA openings 6 m wide (brief 4), piers 5 m, pier depth 2.5 m (brief implied 4+) so the
   glow shows from 45 deg. Five on the front (x -40..10), three on the west face (d -40..-12).
5. GATE PYLONS: two 8 m pylons 1.5 m proud flanking the arch, L2 .. the seam (the contract's
   "pylons" in the giant composition).
6. BASE COURSE: a 10 m band 1.5 m proud at L1 (the block's foot over the trunk's ledge).
7. The reveals share one spring line (300); crowns 320 / 317 / 314. The court ceiling is at
   L4 + 60 = 304, so a lunette (304 .. 314) closes the inner arch over the court: the place for
   the lit fanlight / grille head and the medallion's glow.
8. The tobacconist sits WEST of the gate (local x -48..-36), seen first from the Kreuzung place
   (world south). The L2 ledge is x -50..-30.
9. Lift slot on the east face at d -24..-16 (toward the front, so the street corner sees the cab),
   L1 .. the loggia floor (338).

## Open points (for the owner / the judges)

- Corner pylons and gate pylons are an addition to the brief's "blind monolith"; if the owner
  wants it purer, reduce CORNER_OUT to 1.5 first.
- The landing is the court (roofed). Whether the speeder can fly in under a 60 m soffit is
  untested (brief risk c); fallback: the apron (44 x 8).
- The roof hopper and skylight are only seen from above (the roof view); the skylight is dim.

## What each later pass must do

- PASS 2 (body and side faces): split `massing.gd` into `regions/foot.gd`, `block.gd`, `top.gd`
  (+ `front.gd` for add-ons); list them in `scene.gd` REGIONS. Calm stone stays calm: ONE
  composition per face: front = gate + loggia; back = dock + flue (give the flue broad flutes
  and a blunt head, it is only a plain box now); east = lift slot + ONE pair of library window
  runs (one dimly lit) near d +20; west = nothing but the loggia return. Maybe a very shallow
  rusticated base course; no relief repeated on every bay.
- PASS 3 (entrance and signs): in the gate: the three reveals' fronts, two bronze grille leaves
  24 m tall folded open against the reveals (thin bars, lit from behind), the coffered court
  soffit, the members' door 6 x 12 and the glass column 6 x 30 as real glass (`b.window`), the
  Q medallion 10 m in the keystone (uplit; no name anywhere), two torcheres 14 m on the apron's
  corners, rails on the apron's side edges joined to the reveals (open front edge with a kerb
  and two marker lamps). No lit name sign: this building has none by design.
- PASS 4 (lower levels): tobacconist shop front (awning, lit window, `place_kit` shop() scale),
  the unmarked speakeasy door with one wall lamp beside it; rails on the L2 ledge, a one-storey
  stair; the coal dock (hooded bay door, coal chute, hoist beam, two ribbed tanks, caged lamp,
  van) on the deck at L1 with rails; the lift's lit surrounds at L1, L2, L4 (court service
  door), 338 (loggia); the trunk stays plain.
- PASS 5 (light and figures): the loggia as glass doors behind the openings with balustrades
  and members' silhouettes (rig figures in front of the glow); chauffeur, doorman, a car in the
  court; the doorman at the speakeasy; lit share well UNDER the casino's (casino mid_front
  2.71 %, front_full 1.27 %): run `python club/tools/lit_share.py --views mid_front,front_full`.
- PASS 6 (polish): open-world tone check, build time (< 3 s), railings vs colliders, nav.
