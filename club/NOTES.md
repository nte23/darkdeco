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

## State after pass 2 of 6 (body, side faces, top), 2026-12-10

- Split: `regions/massing.gd` is gone; `regions/foot.gd`, `block.gd`, `top.gd` (listed in
  `scene.gd` REGIONS) all extend `club/stone.gd` (materials, ALL painted sources, stone colour,
  cornice shadow, recess darkening, `_edges` / `_fbox` / `_flue`). Seams in `plan.gd` PARTS.
- FOOT: heavier base so the trunk is not the shaft continued: +-60 to ground + 60, +-58 to
  ground + 170, buttresses from the base up, a +-58 cap course (L1 - 8 .. L1) under the ledge.
- BLOCK, one composition a face: front = the gate (unchanged rectangle) + stepped pylons (8 m pier
  to the loggia sill, a 4 m blade 1.5 m further out to the band's top); local west (world south) =
  THE BLIND PORTAL, three square-headed steps (40 / 30 / 20 m wide, L3 .. the band), unlit;
  local east (world north) = the lift slot + THE LIBRARY frame (d 12..30, 258..308) with two dark
  glass runs, transoms every 7 m, one 20 m stretch dimly lit (`library_lit()`); back = the dock
  bay + the flue as three flutes (two 1 m grooves). A second base course (6 m, 0.8 proud).
- TOP: the loggia is deep and DARK: GALLERY lining (DEEP-ish, lit by the glow), the back wall
  glows only behind the lit openings (all five on the front, the three nearest the corner on the
  west, `loggia_lit_spans()`) and only LOW (warm over 8 m, dark warm brown by 13.6 m, the upper
  18 m and the soffit dark); one dark square column (1.8 m) per opening, 2.2 m back. Cornice: a
  recessed 2.5 m drip course under the slab, a light 1.4 m lip at its top. Roof: the four inward
  planes, the lantern raised to 8 m on a curb with a lidded top, THE CHIMNEY STACK at the back
  (22 x 12 m, three flutes, cap; top 414 = cornice + 18, behind the cornice seen from the avenue).
- Stone: the ramp and teal lean were lowered (QUORUM is the dark one of the row): stone_lift
  [-0.35, -0.12 at L1, 0.08 at L4, 0.5 under the cornice, 0.6], teal_mix up to 0.3 / 0.36.
- Door composition, grilles, medallion, rails, lamps, figures, lift, colliders: NOT in pass 2.
- City views: `C:/code/darkdeco/screenshots/citypass/_data/street/VIEWS_club.md` (sight lines:
  VALMONT hides the building from MERIDIAN's forecourt, the casino from the Kreuzung place; the
  one long view is the 45-degree diagonal through the avenue crossing).

- Checks (pass 2, final code): design-scene view set p2c, 18 views, log errors/warnings 0;
  inside check 0 magenta pixels after the hip-strip fix (p2c had 15 px at the cornice corner, p2d
  on loggia / top / roof / corner_full: 0; the full 18-view inside run was not repeated after the
  fix). Lit share: club mid_front 1.47 %, front_full 0.40 % (casino 2.70 / 1.26): the least-lit
  hero, as the brief asks. City build "[buildings] club" 2453-3003 ms over 7 renders (foot ~70,
  block 1380-1730, top 940-1100): AT the 3 s limit. Tallest letter: none (no letters yet; the Q
  medallion is pass 3).
- Weak / still to do (for the judges and pass 3+): the canyon city view does not read (the
  avenue only allows a raking view); the "sky" view has towers behind it, not sky; the blind
  portal and the library read as plain panels at mid range; the faces between the compositions are
  very plain; the trunk's base is only seen from below L1 (fog); the block's build time (the cell
  grid has many cuts: merge stone_lift cut_y in block.gd or drop the shadow cuts there to win time).
- REQUESTS: none (no shared file touched).

## State after pass 3 of 6 (the rich door, the landing and the name), 2026-12-10

- New `regions/gate.gd` (add-ons at L4), `regions/nav.gd` (colliders), `actors/gate_people.gd`
  (four rig figures); REGIONS = env, foot, block, top, gate, nav; ACTORS = gate_people.
- THE MEMBERS' DOOR: plan DOOR became 6 x 9.5 (was 12: the 1.8 m figures made a 12 m door read
  as a giant's door); dark bronze leaves 6 x 6.2 with a seam, push bars and kick plate, a lit
  transom (6.5..9.5) and two narrow lit sidelights = the lobby's light; a stone lintel; the glass
  column 6 x 30 is now real glass (b.window, 2 x 6 panes, brighter low) over a sill; the door and
  column sit in a stepped frame (inner step 0.8 proud, outer pilasters 1.6 proud, to L4 + 46.5,
  a three-step blunt head). THE CANOPY 13 x 5 over the threshold (bronze fascia with a lit lower
  lip, a lit soffit) hangs on two tie rods from the pilasters (rosettes). TWO DOOR LAMPS
  (bronze standards, lanterns, small crossed halos) at x +-9.5.
- THE GRILLES: two bronze leaves 11 x 24 standing open against the court's side walls (not
  against the reveals as the brief said: the reveals are only 3 m deep), bars every 0.9 m before a
  low warm glow on the wall (the loggia's language: warm low, dark by ~20 m).
- THE LANDING: the court bay (16 x 10) stays clear (keepouts court_lane); the lobby's light is one
  painted fan (additive wash grid, gate.gd _wash) from the door across the court and onto the
  apron; floor, pylons, jambs and walls take the sources' light (stone.gd _sources).
- RAILS from the walkable edge: the apron's side edges from each pylon's front face (d -52.5), round
  the front corners, along the front edge to the MARKER LAMPS (bollards with a lit lens) at |x| 14;
  between them only a 0.35 m KERB (the car's way in, the 28 m inner arch's width). The old stone
  side kerbs of the apron are gone (block.gd). L4 lift landing: rails on its three open edges,
  both ends on the face. Colliders on the same lines (nav.gd); the walker's fall guard covers the
  open kerb edge.
- TWO TORCHERES 14 m on the apron's front corners (x +-19.4): stepped stone bases, bronze shafts,
  lanterns 1.2 x 2.6, crossed halos; their light falls back on the portal and the apron.
- THE NAME: none, by the building's rule. THE Q MEDALLION: a bronze disc 10.4 m on the L5 band over
  the gate, a raised rim, a gilt Q (Letters.emit, height Q_H = 5.6 m: the building's tallest and
  only letter), lit from a hidden uplight under it with a faint halo.
- THE LIFT'S DOOR at L4: stone jambs 2 m, a lintel, a lit fanlight over the slot's mouth (the
  slot, the leaves, the cab and the call lamp stay openworld/lift/lift.gd's; pass 4 must check
  that the module's call lamp is not hidden by the jambs at d -26..-24 / -16..-14).
- FIGURES (rig): doorman beside the door, a member walking in, a chauffeur by the bay, a man on the
  apron looking out; each rim-lit from the door or the nearer torchere. No painted floor shadows.
- BUILD TIME: block.gd and top.gd now emit their cell solids as slabs along d
  (`Solid.clipped_d`): block 1.4-1.6 s -> 0.53-0.63 s, top 0.95-1.0 s -> 0.68-0.79 s; stone.gd
  `_lit` skips sources out of reach. City "[buildings] club" 1641-1878 ms over 8 renders (was
  2.4-3.06 s). Useless cut_y above / below a part dropped.
- Checks: design views p3b inside check 22 views 0 magenta px, log 0; lit share mid_front 1.77 %,
  front_full 0.40 % (casino 2.70 / 1.26).
- City views: the new CANYON pose (10, 258, d 215, yaw 319, pitch -4) shows the apron, rails,
  torcheres, court and grille; added to VIEWS_club.md with a door-at-eye-height pose.
- Weak / open after pass 3: the court's side wall beside the door still takes a broad brown-amber
  wash (reduced twice; a warm wall); the canopy soffit is one flat bright panel; the grilles read a
  little like cage bars from the landing view; no coffered soffit (the court ceiling is plain DEEP);
  no floor shadows of the figures; the far view barely shows the gate (VALMONT and the casino hide
  the front); the speeder's landing in the court is still untested; walk colliders not walked
  (no walk test run).
- REQUESTS: none (no shared file touched).

## Fix round after the public-face gate (pass 3 of 6), 2026-12-10

Each finding was checked in the city first (judge frames screenshots/club_judge2/, my renders
screenshots/club_work/fix/). What changed, at the cause:
- THE DARK ONE: stone ramp (plan.gd stone_lift) gate 0.08 -> -0.1, cornice_y0 0.5 -> 0.08,
  top 0.6 -> 0.14; teal_mix to the cornice 0.3 / 0.36 -> 0.07 / 0.09. The cornice slab and its
  upper band are STONE (was PIER, the palest surface), the drip course under it DARK; the painted
  shadow under the cornice 0.85 -> 0.95 (walls) and 0.6 -> 0.9 (piers, the loggia beam). In the
  far view (pose 200,250,0,313,-10) the world-south face samples about (43,64,74) at (420,300)
  next to the casino (47,66,75) and VALMONT (45..48,67,77): no longer the palest block, but the
  fog at 375 m flattens everything to one value step; it is at, not clearly under, the casino.
- VERTICALS on the world-south face (block.gd _west): the blind portal's steps 1.5 -> 3 m deep
  (NICHE_DEPTH) with a thin light EDGE strip on each step's jambs and head; two PILASTER strips
  (the loggia's two outer piers carried down, 5.25 m wide, 0.9 proud, L1 base .. loggia) with
  light edge strips on their corners. Only two, not on every bay.
- LOGGIA: each lit opening has its own strength (plan.gd LOGGIA_FRONT_K 0.25/0.6/1/0.6/0.25,
  LOGGIA_WEST_K 0.6/0.3/0.15, used by the sources and the GLOW colour); the glow rises softly over
  the lowest quarter and is near-black above (the openings read as deep slots); gallery lining and
  columns darker. Hip lines on the roof 0.22 -> 0.06 toward EDGE (the roof reads as a dark well).
- THE DOOR (gate.gd _door / _fan / _canopy): leaves 6.2 -> 4.2 m; a heavy bronze transom bar; over
  the leaves THE FAN: seven heavy bronze rays and a stepped boss over dim glass (the club's own
  sunburst); the sidelights only to the leaves' height, dark bronze panels with two fillets above
  them; the glass column top_dim 0.4 -> 0.85 (lit low, fading into the frame); the canopy soffit
  is dark bronze with 3 x 8 small lit coffers (was one flat lit panel).
- PAINTED LIGHT in the court (stone.gd _sources, gate.gd _wash / _grilles): the column source
  1.0 / reach 8 / ep 1.6 -> 0.55 / 5 / 2.6 (ep is the emission EXPONENT: higher = less sideways;
  the judge's "wrap 1.6 -> 0.6" would have widened it); the transom 0.85 -> 0.45; the sidelights
  to the leaf height, ep 2; the door lamps reach 4.5 -> 2.8 (they washed the court's side wall);
  the grille glow face only the lower 12 m, gone to DEEP by 9 m; the wash fan ends by 21 m from
  the door (was 44: the whole apron) with a steeper lateral edge.
- FIGURES (actors/gate_people.gd): the CAUSE of the tan figures was the rig shader's key_dir, a
  WORLD direction, set in the building's local frame: installed front east the key pointed 90 deg
  off, so the backs were lit. The key is now turned by the node's global basis (deferred, after
  the open world turns the building). All four use MAN; rim RIM_MUL 2.3/1.7/1.15 -> 1.8/1.4/1.05,
  RIM_ADD 0.26/.. -> 0.08/0.04/0.01, edge 0.25 -> 0.14. Painted floor shadows (gate.gd
  _figure_shadows): a dark tapering strip from each figure's feet away from its light.
- GRILLES: heavy stiles, bars in three groups of three, a mid-height band with a stepped boss, a
  stepped crest over the leaf's middle, a warm lit edge on the free stile.

- THE GLASS COLUMN: lit only its lower 11 m (gate.gd COLUMN_LIT), dark glass behind bronze bars
  above; its source shrunk to the lit part.
- Checks after the round: design views fx2 / fx4 inside check 0 magenta px, log 0; city renders
  0 error / warning lines, "[buildings] club" 1942-2440 ms; lit share mid_front 0.57 %,
  front_full 0.17 % (casino 2.70 / 1.26); tallest letter the Q, 5.6 m. Sheet:
  C:/code/darkdeco/screenshots/citypass/street_club_03_gate.png (frames screenshots/club_work/fix/).

Minors for the polish pass (pass 6), not done in this round:
- The near figure (chauffeur) in door2 still shows a broad tan lit side toward the door: lower
  RIM_MUL further or raise the key edge's sharpness if it still reads tan.
- The apron's and the court floor's slab edge under L4 is still plain (no coves; the two stepped
  brackets exist): step the underside back in two coves or align corbels with the pylons.
- The loggia from the side view is now very dim (west strengths 0.6/0.3/0.15): if the owner wants
  more warm depth round the corner, raise LOGGIA_WEST_K[0] to ~0.8; watch for "lit dots".
- The pilaster edge strips and the portal's outer jamb strips run through the L5 band course
  (they override it in the cell grid): cut them at the band if it shows close up.
- The apron's front edge is a 0.35 m kerb collider: walk it with --nav-show (pass 6); the L4 lift
  landing gets its route with the lift (pass 4).
- Build time rose with the new strips (city 2.0-2.4 s, was 1.6-1.9): under 3 s, look at it in
  pass 6 (the strips cut the middle slab's grid).
- Not taken: "bring the glass column down into one continuous lit field with the door" (judge 1)
  conflicts with judge 2's "no giant window"; the column now fades upward and the fan over the
  door carries the light at eye level instead. The 4 m stone lintel between them stays.

## Pass 5 of 6: the public face brought toward the casino's level, 2026-12-10

What changed (frames screenshots/club_work/p5f/, BEFORE frames p5/b_*.png):
- BUILD TIME (solid.gd): the cell scan is one flat integer-stride loop (no arrays per cell) and
  the shade of a point shared by neighbouring tiles is computed once (Solid._memo; gate.gd
  _memo_g for its tiled boxes); the loggia's light zones cover only the faces INSIDE the galleries
  up to the glow's reach (tile 3.2 -> 4 m); the gate zone's tile 2 -> 2.5 m. City "[buildings] club"
  2008 ms before; after: 1135 / 1061 / 1016 ms (median 1061) over the last three --verbose renders
  (1183-1253 ms in three renders just before the last two changes, machine under load).
- LIGHT AT EYE HEIGHT (stone.gd _k): the painted light now ENDS near its source (cut between 1.2 and
  2.3 reaches, was Light's 2.5 .. 4.5); transom and sidelights reach 6 -> 4.5; the wash fan on the
  floor ends by 12 m (was 21); the walked L4 floors are dark SLATE (FLOOR_COL #1b262c), not DEEP.
  Samples in the city door frames (pose door2 -35,245.7,-258,270,-14 and door40 -17,245.7,-258,270,-8),
  floor on the axis / the court's north wall at 1.5 m, at 2, 6, 12, 20, 30 m from the door:
  floor (134,95,62) (85,63,47) (21,30,35) (21,30,35) (21,30,35); wall (29,38,41) (22,29,32)
  (47,39,31: the grille's own glow) (20,18,16: the bronze grille) (off frame). BEFORE (door2): floor
  (148,101,57) (118,80,48) (63,45,31).
- DOOR SCALE: leaves 4.2 m (Plan.LEAF_H) with a horizontal PUSH BAR at 0.98-1.12 m on two standoffs
  (the vertical pulls are gone); in the city door frame the leaves are 183 px at 23 m (4.2 m), the
  doorman 86 px at 20.6 m (1.77 m). The leaves are shut (members only): the doorman stands beside.
- LORE at the door (gate.gd _lore, Plan.CAR / CARD_PLATE):
  * a member's car parked in the court beside the landing lane, nose to the door, its chauffeur
    waiting by it: cars drive in through the gate so nobody sees who arrives (plaza/car.gd, the
    game's one car, used read-only; its rotor rings reach 0.15 m into court_lane's edge; a 2.2 m
    collider in nav.gd).
  * the CARD SLOT: a small dark bronze plate on the door frame's right inner step with a thin lit
    slit: members only, and the detective will need a member's card to come in by the front.
  No letters added (the Q medallion stays the only letter, 5.6 m).
- FIGURES: rim edge 0.14 -> 0.45 and RIM_MUL 1.8/1.4/1.05 -> 1.6/1.3/1.02: the chauffeur (moved
  next to the car, x 8.3 d -24.4) is a dark silhouette with a rim, no broad warm side.
- STONE AND SIDE FACES (paint, no new forms on the faces): FACE_STEP 1.16 -> 1.3 (the world-south
  face reads as its own plane beside the front); the ramp steeper over the seen part (L4 -0.22,
  L5 0, cornice 0.24 / 0.3: darker low, fog-lighter high); recesses darker (0.3 + 0.035 per m,
  max 0.68: the blind portal's steps and the gate's reveals stay dark); corner and jamb edge strips
  0.9 -> 1.3 m and a little lighter (EDGE_MIX 0.55); the loggia's ends warmer (front K 0.4/0.7/1/
  0.7/0.4, west 0.85/0.45/0.2) and the glow 8 -> 11 m tall (warm low, dark above).
- MINORS: the reveal-0 edge strips stop under the L5 band, and the band is laid again over the
  face's strips (lift slot cut through it again); the apron's underside steps back in two coves
  (1.5 m each).
- WALK (openworld/tools/walk_check.py, other five off; routes club/routes/): court_apron.txt (court
  bay -> members' door -> court mouth -> apron -> along the front rail past both marker lamps ->
  side rail corner -> apron) WALK PASS, 9 waypoints, falls 0. Push tests, each held ("stuck"):
  push_front (front rail, held at local d -57.1, rail -57.85), push_side (side rail, held at x
  21.4, rail 21.85), push_kerb (the open kerb, held at d -57.1 by the 0.35 m kerb), push_lift (the
  L4 lift landing: along it end to end, held at the outer rail, x 53.5 vs 53.85). Falls 0.
- Checks: inside check 0 magenta pixels on all 22 design views (runs p5a: 17, p5b: 5); log errors 0
  (p5b, city renders); lit share mid_front 0.75 %, front_full 0.19 % (casino 2.70 / 1.26).

REQUESTS: none (no shared file touched; plaza/car.gd is only preloaded, read-only).

Still weak after pass 5 (honest):
- From the far and sky views the block is still a quiet mid-grey box between two lettered, lit
  neighbours: the plane step, the gradient and the corner lines read now, the loggia's warm depth
  is still faint at 375 m (the sill hides the lowest metres from below).
- The court's north wall takes the grille's glow over 12 m (a warm strip by design).
- The front face from the avenue (row frame f) is still mostly flat between the pylons and the
  corners: no new big form was added there (the brief's rule: form and paint only, calm stone).

## Fix round 1 after the pass-5 gate, 2026-12-10

Each finding checked first on the judges' own city frames (screenshots/club_judge5/,
screenshots/club_work/judge5/); after-frames in screenshots/club_work/fx5/. What changed, at the cause:
- THE LOGGIA FROM 375 M (both majors). Cause: the city haze, not the paint: at 375 m the fog
  amount is ~0.5 (linear), which lifts even near-black stone to about the fog's own value, so the
  dark gallery came out within 8-10 levels of its piers. Fix: a per-face FOG WEIGHT in club/solid.gd
  (Solid.fog_fn, set by block.gd and top.gd to stone.gd _fogw): the gallery lining and columns 0.5,
  the glow 0.4, stone set back from the face 0.8 .. 0.55 with depth (the blind portal, the reveals,
  the court), the block's own stone 0.8 (FOG_STONE). The casino paints its light with fog 0.45 the
  same way. Front openings now LOGGIA_FRONT_K 0.5/0.9/1/0.9/0.5, west 1.0/0.65/0.3; the glow goes
  near-black by ~21 m over the floor (was 29). Far pose (200,250,0,313,-10) along y 310: openings G
  42-48 against piers G 67-74 (before 61-67 against 72-78); sky pose along y 540: openings 42-50
  against piers 68-75 (before 63-66 against 73-78). Warm shows as one soft low band in four openings.
- THE DARK ONE: stone_lift L5 0 -> -0.06, cornice_y0 0.24 -> 0.03, top 0.3 -> 0.08. 7x7 samples, far
  pose: front face (560,400) (45,65,75) [before (47,69,79)], world-south face (420,400) (48,70,80)
  [(50,74,84); the FACE_STEP plane], loggia zone (400,250) (40,59,68) [(44,64,75)]; casino (60,450)
  (47,66,75), (320,200) (44,66,75); VALMONT (49,70,80). The loggia band and the front face sit at or
  1-7 levels under the casino; the world-south face, the lit plane of the face step, is still 2-4
  above it (kept: the judges asked to keep FACE_STEP 1.3).
- PUSH BAR: the bar and standoffs a lighter brass (#6b5235) with a warm top (#c08a50), kick plate
  faint brass: reads in door12 / door2.
- GRILLE GLOW: the wall glow face only 6 m tall, half as strong, gone by 5 m; its painted source at
  the foot (y + 0.5 .. 4.5, 0.1); the lit free stile only its lowest 4 m; bars in three groups of
  two. door40 samples low (1000,600) (94,72,48) [was (127,93,56)], mid (1000,400) (12,19,24)
  [(43,39,32)].
- CANYON: the grille is no longer the warm field of the court (canyon frame): the torcheres are.
  The members' door still shows only as a slit from that raking pose (the avenue is 30 m wide; not
  fixable without moving the pose).
- BLIND PORTAL (side face): only the outer step keeps its light edge strip; the inner steps read by
  their dark (the recess darkening plus the lower fog weight).
- GLASS COLUMN: lit only its lowest 4.5 m (one pane row, gate.gd COLUMN_LIT 11 -> 4.5), dark glass
  behind bronze bars above; its painted source shrunk with it.
- THE MEMBERS' DOOR STANDS AJAR: the right leaf is swung 69 degrees into a shallow lit lobby pocket
  (block.gd, LOBBY material, Plan.LEAF_AJAR / LOBBY_D) and the DOORMAN stands in the doorway,
  silhouetted against the lobby, his shadow falling out into the court (key from the lobby behind
  him, gate_people.gd). The walker still stops at the door plane (nav.gd unchanged: members only;
  the doorman bars the way). door2: leaves 183 px at 23 m = 4.2 m; doorman 74 px at 24 m = 1.8 m.
- ROOF: hip lines 0.06 -> 0.2 toward EDGE, the fall 10 -> 12 m (design roof view: the four planes
  and hips read).
- BUILD TIME: the block's front slab is cut once more just before the court's back wall, so the
  lobby pocket's breaks stay out of its grid. City "[buildings] club" 1074 / 1119 / 1159 ms, median
  1119 ms. (A cut exactly ON the back wall plane, d = court_d1, shaded that wall as one untiled warm
  quad: a slab's first plane must not be a visible face. Noted for later passes.)

Findings rejected (reasons):
- "An extra light strip on the right gate pylon only" (gate5_inside_medallion.png): not an emitted
  strip. views.py pose_for slides the camera sideways (lens principal point at U0 530), so the
  medallion view sees the right blade's inner side face (an x-facing face, FACE_STEP lighter); the
  left blade's matching face looks away from the camera. The geometry is symmetric (block.gd _front).
- "Move the car 0.3 m off the lane and 0.2 m off the wall": the car is 6.3 m across its rotor rings
  (plaza/car.gd, CAR_HALF_W 1.15 + rings), the court's side strip between court_lane and the wall is
  6.0 m. It cannot clear both; it stays at x 11 (rings 0.15 m into the lane's edge at 0.5-0.95 m
  height, 0.15 m at the wall plane behind the grille line). Alternatives for pass 6: a narrower BAY
  (15.4 m) or the car moved to the apron's side. Landing a speeder in the court: still untested.

Minors left for pass 6:
- The loggia's return on the world-south face still shows little warmth from the side pose (the
  sill and the piers hide the low glow at 45 degrees from below); LOGGIA_WEST_K is up a step.
- The world-south face is 2-4 levels above the casino at the far pose (the face step).
- The lobby pocket is one flat warm colour (no figure or furniture inside, by design: never a figure
  behind glass; the doorman stands in the doorway, not behind it).

REQUESTS: plaza/car.gd is preloaded read-only from the plaza's folder (gate.gd); if the plaza's
builder changes or moves it, THE QUORUM's court car changes with it. A shared place for the car
(e.g. scripts/actors/) would remove the cross-folder dependency. No shared file touched.

## Fix round 2 after the pass-5 gate, 2026-12-10

The judges' frames (club_judge5/, club_work/judge5/) predate fix round 1; each finding was checked
again on fresh city renders of the round-1 state (fx5/) and the new state (club_work/fx6/).
- LOGGIA FROM 375 M (both majors): after round 1 the openings were dark, but the PIERS between them
  still read as a row of pale columns (G 67-74, a temple front). New material LPIER (stone.gd) for
  the loggia piers (top.gd): the whole pier in the cornice's shadow, 0.5 .. 0.7 toward DEEP with
  height, fog weight 0.62. Far pose along y 310: piers G 56-60, openings G 42-49, block face 66-70:
  the gallery reads as one dark band under the cornice (fx6/far_crop.png vs far_crop_before.png).
  The warm base on the back wall holds over its lowest ~6.5 m (GLOW smoothstep 0.3/1.4 -> 0.6/1.6,
  black 1.1/1.9 -> 1.3/2.0), so it clears the sill seen from below: one soft low band per opening.
- THE DARK ONE: stone_lift L5 -0.06 -> -0.1, cornice_y0 0.03 -> -0.03, top 0.08 -> 0.02. 7x7 at the far
  pose: world-south face (420,400) (47,69,80), front (560,400) (45,65,75), loggia zone (40,59,68);
  casino (47,66,75) / (44,66,75). The world-south face (the FACE_STEP plane) is still 3-5 levels
  above the casino in G/B at that one sample point (kept: FACE_STEP 1.3 stays, as the judges asked).
- Already fixed in round 1 and checked again on fx6 frames: push bar (brass, reads in door12), grille
  glow (foot only, door2), glass column lit only low, door ajar with the doorman in it, blind portal
  inner steps dark (side), roof hips.
- Light at eye height (door2, club_sample.py), floor / court wall at 1.5 m, 2, 6, 12 m from the door:
  floor (125,89,59) (85,63,47) (21,30,35); wall (29,38,41) (22,29,32) (20,18,16 the bronze grille);
  20 / 30 m behind the camera in that pose (door40 of pass 5: slate (21,30,35)).
- Checks: inside check 0 magenta px (fx6, 22 views), log 0; city "[buildings] club" 1087 / 1196 /
  1089 / 1098 / 1057 ms (median 1089); lit share mid_front 0.95 %, front_full 0.23 % (casino 2.70 /
  1.26); court_apron WALK PASS falls 0 (nav unchanged, push tests of pass 5 stand).

Rejected again (reasons as in round 1): the canyon pose sees the members' door only as a slit (40
degree rake into a 10 m deep court behind a 3 m reveal; it is a pose limit, the torcheres are the
warm focus there); the pylon strip (camera side offset, geometry symmetric); the car (6.3 m across
its rings in a 6.0 m strip).

Minors for pass 6: the grille from the canyon still reads a little as bars (warm foot behind three
groups of two); the world-south face a few levels above the casino at the far pose.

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
- (pass 2) The members' door is now DARK bronze (6 x 12) under a 4 m stone lintel, the lit glass
  column (6 x 30) above it; pass 3 makes both real (bronze leaves, `b.window` glass).

## What each later pass must do

- PASS 2: done (see the pass-2 section above).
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
