# THE QUORUM (scene `club`): working notes

Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/club.md` (row: `BIBLE.md` beside it).
Design and every shared number: `club/plan.gd` (DESIGN block at the top). Style rules:
`.agents/skills/darkdeco-style/SKILL.md`. Builder guide: `docs/BUILDING_GUIDE.md`.

## State after pass 1 of 6 (plan and massing, after the judges' fix round)

- `plan.gd`: the design, all dimensions, the seams (`foot_y1()` = L1, `loggia_y0()` = 332),
  the rich door at `gate_y()` = L4, the band course at L5 (`band_y0()`), the portal / court
  functions, the loggia openings (spread over a span), the stone ramp (`stone_lift()` +
  `teal_mix()` + `FACE_STEP`), `lift_slot()`, `lift_stop_ys()`, `lift_spec()` (shape of
  exchange/plan.gd), `lift_landings()`, `keepouts()`.
- `solid.gd`: a small cell-grid solid builder (ordered boxes, air boxes cut recesses, the outer
  skin emitted with explicit normals; always closed). `KEEP` (255) reserves cells that a
  hand-built solid fills (the round inner arch). `light_zone()` subdivides faces only near light.
- `regions/massing.gd`: all parts as three sections (FOOT / BLOCK / TOP), the inner arch by hand,
  the inward roof and its lantern by hand; two lit signature elements: the loggia's glowing back
  walls and the court's door + glass column, with painted falloff (`tower/light.gd`).
- `tools/views.py`: aimed at HALF_A 50 and a 396 m top; place views `gate`, `landing`,
  `shop_l2`, `dock_l1`, `lift_east`, `roof`.
- Checks of the m6 run: 15 views ok, log errors/warnings 0, inside check 0 magenta pixels,
  `massing` built in 1049 ms (73 422 verts). Face step measured on m6_corner_full (west face vs
  front, plain wall): y300 (48,70,79) vs (41,58,67); y420 (42,62,70) vs (35,51,58); y600
  (38,56,63) vs (32,47,53); y800 (33,49,55) vs (28,42,47): 5-12 levels.

## Decisions taken where the brief was open or had to bend

1. CORNICE 16 m (380..396), not 12: at 12 m the cap vanished at 600 m. Top stays 396.
   Overhang 10 m from the block (+-50 to +-60), bed steps 3 / 6 m, its soffit DEEP and the 24 m
   painted shadow under it at 85 % toward DEEP.
2. NO SEPARATE CORBELS: five teeth a face read as machicolations (the rejected "castle"). A
   continuous two-step bed instead. Later passes: do not bring back rows of teeth.
3. NO CORNER PYLONS (fix round): proud light corner pylons parted from the box are BOURSE's
   vocabulary; THE QUORUM keeps FLUSH corners with thin edge strips only (the brief's "edge
   strips doing all the work"), and the face step (FACE_STEP 1.16 on E/W faces, after the teal
   lerp) carries the depth. Do not add corner pylons or full-height reveals in later passes.
4. LOGGIA (fix round): five openings 11 m wide (brief 4: belfry slots read as a campanile) on
   5.25 m piers, corner pier to corner pier (+-38), on BOTH street faces (brief: 3 on the west;
   five so the belt reads all round the corner from the Kreuzung place), symmetric about the gate.
   A balcony course (1.5 proud, 2 m) at the loggia floor along both faces.
5. GATE (fix round): a deco portal, not a church portal: reveal 0 square-headed 40 x 72 (L4 ..
   the L5 band), reveal 1 square 34 x 66, ONE round inner arch 28 wide, crown L4 + 60 = the court
   soffit (spring L4 + 46). The brief's 76 m arch became 72 to sit under the L5 band.
6. BAND COURSE at L5 (316 .. 322, 1.5 proud) round all four faces: the gate's lintel line and the
   one strong horizontal that stops the shaft reading as one belfry tower.
7. GATE PYLONS: 8 m, 2.5 proud, from L3 (not L2, so the shop is free) up through the band to the
   loggia sill.
8. TOBACCONIST at x -38..-26 (12 m, brief 14), speakeasy door x -24..-21, ledge x -40..-20 at L2.
9. LIFT on the east face at d -24..-16, L1 .. loggia floor + 8. Stops L1 (the trunk's 4.5 m top
   ledge, reached from the dock round the north-east corner), L2, L4, the loggia floor, each on a
   12 x 4 landing ledge. Inside routes are NAV NOTES only (L4: a staff corridor west along d -20
   to a service door in the court's east wall at x +14).
10. ROOF: four inward planes in two DEEP tones (N/S DEEP, E/W DEEP 12 % toward teal), thin lighter
    hip lines, and a low flat-topped glass lantern 30 x 30 x 4 with dark mullions every 5 m (seen
    only from above, e.g. from VALMONT's L6 terrace).
11. FOOT: plinth +-58 (ground .. ground + 100), trunk +-56, buttresses 14 m wide, to +-60 up to
    BUTTRESS_STEP_F, then half as proud to BUTTRESS_END_F. The dock deck projects 8 m from the
    trunk face (to 64: 4 m into the canyon).

## Open points (for the owner / the judges)

- From the ground-to-top views THE QUORUM and BOURSE are both tall square shafts (the 450 m
  trunk dominates both); they now differ in the cap (10 m cornice vs stepped lettered lid), the
  lit belt, the band at L5, flush corners vs pylons, and the top (396 vs 480). In the open world
  (fog below L1) the difference should be larger; not yet checked there. The exchange builder was
  not contacted (no channel from this pass): decision 3 says THE QUORUM gave the pylons up.
- The landing is the court (roofed, 28 wide inside the inner arch). Whether the speeder can fly
  in is untested; fallback: the apron (44 x 8, exactly the minimum). Decide in pass 3 before the
  grille leaves (folded within 1.5 m of the reveals, outside keepouts()["arch_approach"]).
- The members' door and the glass column are one lit bar (6 x 42 m): split in pass 3.

## What each later pass must do

- PASS 2 (body and side faces): (minor from the judges) the trunk may get a battered face or a
  second plinth step if it still reads as the shaft continued. split `massing.gd` into `regions/foot.gd`, `block.gd`, `top.gd`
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
