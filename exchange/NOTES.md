# BOURSE (scene `exchange`): notes for the passes

Brief (a proposal; the owner has not decided it): `screenshots/citypass/_data/street/exchange.md` and
the row's `BIBLE.md` (main checkout). Every dimension is in `plan.gd` (DESIGN block + constants).
The views are in `tools/views.py` (full views, mid_front, top, foot, down, up, and one per place:
`entry_l4`, `landing`, `l2_door`, `l1_service`).

## Pass 1 (plan and massing), first round (SUPERSEDED where the fix round below differs)
- `plan.gd`: DESIGN block, tiers, layers, all shared sizes, seam and keep-out functions.
- `regions/massing.gd`: one file with marked sections (TRUNK, BLOCK, FRONT, LID):
  - trunk: core +-55 from the ground to L1 - 6, a base course +-59 at L1 - 6 .. L1, two buttresses
    per face under the main piers, the pylons running on to the ground.
  - block: L1 .. 418. The core is +-56.5, the piers stand 1.5 proud (58), the 12 x 12 corner pylons
    reach 60. Each pylon has one 2 m slot, full height, on its south or north face. The pylons lean
    a little toward the haze teal (`PYLON_LIFT`), so four light shafts frame the darker box. A
    plain 14 m head band runs under the parapet between the pylons.
  - front: the L2 office opening (24 x 20, 3 deep) with a ledge on stepped corbels. The L4 recess
    (64 wide, 12 deep behind the pier fronts, to 400) between two full-height jamb piers. The
    square portal (26 x 40, 5 deep, dark doors). THE BOARD's frame and dark field with three static
    dot lines. BOURSE 9 m on the lintel. The brokers' dock (32 x 13.5 off the recess floor to
    d = -70, three-step brackets at x +-11). Kerbs stand in for the rails.
  - east: a recessed panel (L3 .. 404) between the piers at d +-(10..16), with BOURSE as a
    vertical column of 11 m lit letters.
  - west: the lift slot (8 wide, ~3.9 deep, d +-4) from L1 up through a lift head on the lid
    (to 438), and the roof walk (6 x 10, floor 430) between the head and the attic.
  - north: the works bay (40 x 14, 4.5 deep, x +-20) under a hood (to d = 60). The bond-van deck
    is 16 wide, reaches d = 66, and stands on two stepped brackets. The three octagonal ducts
    (r 1.75, at x -9 / 0 / 9) run from the hood to the parapet between the piers at x +-(24..30).
  - lid: a pitched DEEP skirt from +-58 at 418 to the attic outline at 430. The attic is +-44 x
    +-40, 418 .. 458, with BOURSE in 10 m lit letters on all four faces.
- Checks: 13 views, log errors/warnings 0; inside check 0 magenta pixels on all 13 views.

## Pass 1 fix round (after the two judges): what changed
- THE OUTLINE: the box's walls moved back to +-54 (piers and jambs +-55.5); each corner pylon (12 x 12,
  front +-60, 6 m proud) is parted from the box by a full-height dark REVEAL 3.5 m wide, back plane
  +-50, on both faces it meets. The brief's "one slot per pylon" is replaced by these reveals (fewer,
  stronger verticals). Pylons lean 0.32 toward TEAL with the strongest edge strips (0.6 to EDGE);
  the box's walls lean 0.12 toward DEEP. Edge strips now only on the pylons, the front jambs and
  the attic corners (the side and north piers lost theirs).
- THE LID, a stepped cap that reads at 600 m: the box and pylons end flush at L6 (412, the seam
  block_y1()); a dark SHADOW JOINT 412 .. 420 (box stepped in to +-50: a notch at every corner); a
  heavy dark RIM 420 .. 432 at +-59 (inside the pylon line: not an oversailing cornice, that is
  THE QUORUM's); a steep DEEP SKIRT 432 .. 452 to the attic (+-42 x, +-36 d); the ATTIC to L7 = 480
  with BOURSE 12 m on four faces. The top rose from 458 to 480 (L7) so the attic shows 28 m above the
  skirt, as the judges asked (lid 20 m, attic ~30 m). Still well under THE COURIER and the ORPHEON.
- THE LIFT moved from the west face into the front's EAST JAMB (x 34.25 .. 42.25, 4 deep), from
  L2 - 4 to the recess head (400). Stops: L2 on the office ledge (now x -12 .. 44.5) and L4 on the new
  BROKERS' APRON (x +-44.5, d -62 .. -54), which also joins the recess floor and the dock. No lift
  head, no roof walk, nothing on the skirt. plan.gd lift_spec() returns the SPEC of
  openworld/lift/lift.gd (stops, stand, look; module lives on the level-link branch).
- THE DOCK: deck edge 5 m; two broad stepped corbels (8 wide, x +-(5..13), three steps reaching 15,
  10 and 5 m, each running back into the wall). The office ledge has two such corbels (under the
  office axis and under the lift); the works deck one stepped keel on the axis.
- THE BOARD: frame 3 m, 2 m proud, leaning 0.3 to EDGE so the framed field reads.
- KEEP-OUTS in plan.gd: entry_clear, lift_clear, office_clear, west_windows_rect, east_panel_rect,
  north_bundle_rect; FRONT_BACK, PANEL_SILL, PANEL_LETTER_RAISE are named constants.
- The east panel is now a real 2 m recess (sill at the pier plane under L3, head = the head band).
- Frames: screenshots/exchange_work/views/m3_*.png (m2 kept as the judged state). 0 magenta, 0 log errors.

## Pass 2 (body, side faces, top), 2026-12-10
- SPLIT: `regions/massing.gd` is gone. scene.gd REGIONS = env, block, front, lid. Shared helpers live in
  `exchange/solid.gd` (box, box_c, frustum, prism, wedge_south, edge posts, stone colours, lit_run); every
  part extends it. Seams and keep-outs are in plan.gd's PARTS AND SEAMS.
- LETTERS (owner's rule): BOURSE 10 m (LID_LETTER) on the attic's SOUTH and WEST faces only. The 9 m
  lintel BOURSE and the east face's vertical column of 11 m letters are removed. Tallest letter now: 10 m.
  Pass 3 may add one small BOURSE (<= 1.6 m) at the door. PANEL_LETTER / PANEL_GAP / PANEL_LETTER_RAISE /
  LINTEL_* in plan.gd are now unused (kept for now; remove them in pass 6).
- WEST (block.gd `_west`): a channel d +-9, 4 m deep, from L3 to 400, with three 4 m glass runs and two
  3 m fins, and a spandrel 8 m tall at L5. One lit group (three stretches high on the upper lengths at
  330..384, one dim lower). The falloff goes on the channel back and the fin sides (solid.gd `lit_run`).
- EAST (`_east`): the panel d +-10 is sunk 2 m, then a niche d +-5 sunk 2.5 m more. In it one glass slit
  d +-1.6, with a lit stretch at 336..376 and a dim one at 262..276. No letters.
- NORTH (`_north`): the ducts carry collars (r 2.5, 2 m tall) every 40 m and end in a collector box
  (x +-13, 16 m tall, on a dark 2 m drip band) under the head band.
- LID (lid.gd): the skirt has standing seams (5 on the north and south faces, 4 on the east and west).
  The attic's top is now a low HIPPED ROOF (ridge 12 m above the eaves, x +-10), with seams and ONE
  ridge vent (x +-16, 7 m tall + a 1.2 m cap). The letters' falloff is an opaque vertex-coloured skin
  6 cm in front of the attic face (in-plane falloff, reach 4 m). The first try used alpha overlays,
  which read as a brown panel in the city fog, so they were replaced.
- DOCK (front.gd `_dock`): ONE heavy sloped corbel on the axis (x +-10, 34 m drop, runs 4 m into the
  wall) replaces the two stepped legs. The office ledge's two corbels are now sloped wedges too.
- Checks: 14 design views, log errors/warnings 0; inside check 0 magenta on all 14. Build time in the
  open world 166-183 ms (5 renders). Lit share: mid_front 0.19 %, front_full 0.37 % (casino 2.70 % /
  1.26 %). That is far below the casino: the front carries only the board until pass 3 lights the door,
  its glass column and the dock lamps.
- City views: `screenshots/citypass/_data/street/VIEWS_exchange.md` (main checkout). BEFORE frames:
  `screenshots/exchange_work/city/b_*.png`; after this pass: `a_*.png`.

## Pass 3 (the rich door, the landing and the name), 2026-12-10
- NEW PARTS (scene.gd REGIONS = env, block, front, door, landing, nav, lid; ACTORS = door_people):
  - `regions/door.gd`: inside the recess from L4 to the board's foot (board_y0, the new seam with
    front.gd on the back wall). The portal's opening is now 22 x 42 (PORTAL_HW 11, PORTAL_H 42, doors at
    d -40), framed by FOUR STEPPED REVEALS 2 m wide, each 1 m prouder than the next (outer step x +-19,
    head L4 + 50, front d -48; Plan.portal_step(k)). THREE DOORS 6 x 10: the middle one OPEN (two dark
    leaves swung out against the reveal, the lobby's warm pane), the side ones SHUT (dark leaves, a lit
    slit, a lit transom). A CANOPY x +-12.5 out to d -51 (L4 + 12 .. + 14.4) on TWO BRONZE POSTS, a warm
    soffit with three lit strips, a stepped crest, BOURSE 1.5 m on its fascia. THE GLASS COLUMN x +-5,
    glass at d -45, from the canopy's top (L4 + 14.4) through the portal and the steps' heads up into the
    board's frame (L4 + 70); two bars, seven transoms (a first try with a 3 x 16 grid read as a stack
    of windows). A dark bronze SCREEN with two fins each side in the portal above the canopy. TWO 20 m
    LAMP PYLONS at the recess mouth (x +-29, d -57): stepped base, shaft, a lantern with dark corner
    posts, a cap, a small crossed halo. THE LIFT'S L4 DOOR: a bronze surround on the east jamb round the
    slot's mouth (8 x 4.35, the module's gate height), the east post only 0.35 wide so the module's call
    lamp (0.55 m right of the slot, 1.45 up) stays clear; a lit underside strip; LIFT in 0.9 m letters.
  - LIGHT: door.gd `_sources()` = Light.area sources (the open door, two transoms, two slits, the column
    as a long slot, the canopy soffit facing down, four faces per lantern (pylons and dock standards),
    the lift lintel). Solids in door.gd take Light.lit per vertex; the region adds y cuts every 2 m from
    L4 to the board so the falloff shows. The flat faces (the back wall either side and over the steps,
    the jambs' inner and front faces) and the floors (recess, portal, apron, dock) take additive wash
    grids of the same sources (`_wash`, glow_poly, fog weight 0.5).
  - `regions/landing.gd`: THE RAILS on Plan.rail_line() (landing_edge() pulled 0.3 m in): one run from
    the west jamb's face along the apron's south edge, round the dock, back to the east jamb's face; a
    0.3 m stone kerb, bronze bars at 0.62 and 1.1 m, posts every ~2.4 m; corners joined (bars run past
    the corner by half their width), both ends die into the jamb faces (no floating ends); open to the
    recess (the routes). TWO 14 m LAMP STANDARDS on the dock's outer corners (x +-14, d -68), outside the
    car bay (x +-9, d -70 .. -60, kept clear). It reuses door.gd's sources so the rails warm near lamps.
  - `regions/nav.gd`: walk colliders (b.solid_box) at L4: floors apron, dock, recess, portal; blockers
    on the rail line (1.3 m), the jambs' fronts (also closes the lift slot's mouth: the module carries
    the walker), the recess's side walls, the back wall beside the steps, the four steps, the doors, the
    open door's two leaves, the canopy posts, the lamp pylons and standards. `--nav-show` draws them.
  - `actors/door_people.gd`: four figures from the rig (door.gd FIGURES): one coming out of the open door
    (in front of the lit pane, not behind glass), two talking under the canopy, one on the dock by the
    east standard; each rimmed by the light behind it.
- front.gd: the portal pieces and the kerbs are gone (door.gd / landing.gd); the recess back wall there
  now starts at the board's foot. THE CORBEL got a 9 m vertical NOSE under the deck (3 m in from the edge)
  before its slope (pass 2: "a thin blade from the side").
- LETTERS: large BOURSE 10 m on the attic (south and west, pass 2), small BOURSE 1.5 m on the canopy's
  fascia, LIFT 0.9 m. Tallest letter: 10 m. Board dot lines 4 m (dots, not letters).
- views.py: new views `door` (eye height on the dock) and `lift_door`; `landing` moved back to 110 m.
- City door pose re-aimed (VIEWS_exchange.md): 381,245.7,-37,335,-22.
- Checks: 16 design views (p3c), log errors/warnings 0; inside check 0 magenta on all 16 (p3i). Open-world
  build 534-597 ms (7 renders; door.gd 240-285 ms of it). Lit share mid_front 2.02 %, front_full 0.79 %
  (casino 2.71 / 1.27; pass 2 had 0.19 / 0.37). Tallest letter 10 m. City frames c_*/d_*.png; sheet
  screenshots/citypass/street_exchange_03_door.png (main checkout).
- Still weak (judge it): the door composition (x +-19, 70 m) is small in the 64 x 156 m recess, with plain
  dark back wall either side; the door shows in the canyon and door views only (not far, sky, side); the
  floor wash reads as a uniform brown; the board's static dots carry much of the lit share, so pass 5's
  thinner board will lower it (more door light, the dock kiosk, may be needed then). The dock's kiosk,
  call boxes and bench from the brief are not built.

## Fix round after the public-face gate (passes 2 + 3 judged in the city), 2026-12-10
Two judges compared BOURSE in the open world's fog with the casino and THE COURIER (their frames:
`screenshots/exchange_judge/`). Four majors fixed at their cause:
- EAST IDENTITY (sky view, 500 m: "a pale grey box with a hat"): the unlettered attic faces (east,
  north) are no longer leaned toward TEAL (lid.gd attic_col: only the lettered south and west faces
  are), and each carries ONE calm framed panel (lid.gd `_attic_panels`: a stone frame 1.6 m wide,
  0.7 proud, round a darker field). The EAST panel holds TWO TALL LIT SLITS (3.2 x ~17 m at d +-8) with
  their falloff painted in the field's plane (opaque vertex colours, as the letters' glow). No letters
  (the rule stays: BOURSE large on south and west only). The east niche's lit stretch now runs from 326
  up to the slit's head (390) under the head band. In the sky view the two slits are the warm mark.
- SIDE FACES: (1) solid.gd `side_grade`: the east and north faces of the body (walls, piers, pylon
  faces) take a stronger height ramp (DEEP 0.55 low, TEAL 0.35 in the upper part). MEASURED: in the
  city at 220 m the fog flattens it to 1-2 levels per channel (pixels on the east wall at four heights
  before #3c515c / #314751 / #324a54 / #344b56, after #39505c / #334955 / #334b56 / #344b56); it shows
  in the design scene and nearer views only. Stone gradients do not carry at that distance; light does.
  (2) the stepped niche: lighter edge strips on the panel's mouth (pier plane, d +-10) and the niche's
  mouth (d +-5), the niche back near DEEP (`niche_back_col`). (3) the attic panels (above).
- THE DOOR: the side doors are lit through (warm glass, bronze stiles, meeting stile, push rail, kick
  plate, a bronze grille over each lit transom), dimmer than the open door, which stays the hottest
  point; their area sources replace the old slit sources. A LANTERN on each canopy post (6.2 .. 8.3 m,
  bronze cap and foot, a small halo, four-face sources) brings light down to the floor in the door view.
  The floor washes fall off from the open door (FLOOR_FOCUS_R 16 m, edges at 0.4). The four figures
  cast painted floor shadows away from their light (door_people.gd `_shadow`, as the casino's
  entry_people.gd). At the door pose the figures stand 15-30 m away, so the shadows are small.
- THE CANYON (150 m): TWO TALL LIT JAMB SLOTS, one on each jamb's inner face (x +-32, d -49.75, 2.5 m
  wide, L4 + 23 .. + 66) in a proud stone frame (two fins, sill, head), with their falloff painted on
  the jamb face. A first try put the slots in the recess back wall at x +-25.5 (the judges' first
  option): from the canyon and the start place (south-west) the portal's 4 m stepped reveals hid them
  but for their heads, so they moved to the jambs, where the east one stands full height beside the
  door from the south-west and the west one from the south-east. The jambs' inner-face washes now run
  up to the board's foot. Canyon pose re-aimed to pitch -20 (VIEWS_exchange.md) so the whole board is in.
- Checks (this round): design views g5i (16), log errors/warnings 0, inside check 0 magenta on all 16.
  Lit share mid_front 2.39 %, front_full 0.79 % (casino 2.70 / 1.26; before 2.02 / 0.79). Open-world
  build 710-910 ms over 12 renders (door.gd 396-511 ms of it; it was 534-597 ms in total before).
  Tallest letter 10 m (unchanged). City frames `screenshots/exchange_work/city/h_*.png`.

## Pass 5 (the public face brought to the casino's level), 2026-12-10
- THE STONE PORTAL (door.gd; the row judge: BOURSE, ESTREL and THE MONTFORT shared one door formula):
  the flat lettered CANOPY, its two bronze posts and their lanterns are gone. In their place a heavy
  STONE LINTEL across the portal opening (L4 + 12 .. + 18; a beam x +-11 from the doors to the inner
  step and a face slab x +-13, 1.5 m proud of it, Plan.LINTEL_*), the small BOURSE (1.5 m) on a bronze
  plate on its face, and two BRONZE TORCH BRACKETS on the outer step's fronts (x +-18, d -48: back
  plate, stepped arm, a lit bowl with dark posts, a small halo; Plan.TORCH_*). The glass column now
  starts on the lintel's top (GLASS_Y0 14.4 -> 18).
- DOOR SCALE: the three 6 x 10 bays stay (the portal's giant part), but every door a person walks
  through is now a pair of LEAVES 2.4 x 4.4 m (Plan.LEAF_W / LEAF_H) with a push bar at 1.05 m
  (PUSH_BAR_Y), bronze side panels, a solid bronze TRANSOM 4.4 .. 5.1 m, and above it a lit GRILLE to the
  bay's head (10 m): a bronze FAN of nine rays and a half hub over the open middle bay, five upright
  bars over the two shut bays (a first try with cross bars read as a grid of small panes and went).
  The open bay's opening is 4.8 x 4.4 m. Measured in the city eye frame: a figure (1.8 m) at the open
  door is 69 px tall, the opening 168 px: 4.4 m. Leaves were 10 m before this pass.
- LETTERS (counted): BOURSE 10 m on the attic's SOUTH face (the only large name); BOURSE 1.5 m on the
  lintel plate (the door's one small name); LIFT 0.9 m on the lift surround; the closing slate's chalk
  0.20-0.26 m; THE BOARD carries quotes only (dot lines 4 m, never the name). The west attic BOURSE is
  REMOVED: the session lead's call from the owner's words on large letters ("I don't want these like
  overly large letters everywhere"); the west attic face now carries one calm framed panel like the
  east one, without letters or slits (lid.gd `_attic_panels`, faces east / north / west), and is no
  longer leaned toward TEAL (only the lettered south face is).
- LIGHT AT EYE HEIGHT: the floor washes fall off from the open door (FLOOR_FOCUS_R 16 -> 7 m, edge
  factor 0.4 -> 0) and from the torches' feet (4.5 m); the canopy soffit's big down-light is gone; the
  door sources are shorter (lobby reach 9 -> 5.5 m, the side bays 6 -> 4 m). Beyond about 10 m the
  floor is slate. Samples: see the report table below.
- WALL GRAZERS: a bronze trough with a lit lip at the foot of the recess back wall either side of the
  portal (x +-(19.7 .. 31.3)), two area sources tilted up at the wall: a warm wash low in the recess,
  gone within a few metres (door.gd `_grazers`, GRAZE_*).
- LORE at the door: THE CLOSING SLATE, a chalked slate on a bronze easel beside the west bay with the
  day's close (GOLD 112, AUREL 41, STEEL 9): the exchange posts the close for the street before THE
  COURIER prints it. THE DOORMAN, a fifth rig figure beside the open bay, facing out: the floor is
  members only. THE QUOTATION KIOSK on the dock west of the car bay (landing.gd `_kiosk`, 3 x 3 m lit
  booth on a stone base, bronze roof): a clerk chalks the board's prices for brokers coming off the cars.
- FIGURES: five (door.gd FIGURES); keys (door_people.gd KEYS) moved from the canopy to the west torch
  for the two talkers, the door for the doorman. BOURSE is installed front south, not turned, so the
  key direction in node space is the world direction (the club's bug does not apply); checked in the
  city eye frame: the figures are dark with the warm side toward the door / torch.
- THE BOARD (actors/board.gd, new): three lines of quotes scroll left at 0.24 / 0.31 / 0.27 s per dot
  column inside a window of 14 cells (83 dot columns, 47.4 m) centred in the 54 m field: 3.3 m of dark
  field between the window and the frame on both sides, so no letter is cut by the frame. front.gd
  draws only the window's unlit dots. The lines carry quotes, never the name. In oblique canyon views
  the west jamb (11 m proud) hides the lines' first letters: that is the jamb, not the frame.
- THE LID (plan.gd): shadow joint 8 -> 3 m, rim course 12 -> 17 m at +-58 (was 59), attic 42 x 36 ->
  48 x 42, so the skirt is steeper and the lid sits as a heavy attic, not a hat with eaves.
- THE DOCK CORBEL: CORBEL_DROP 34 -> 20 m and the slope ends on a 3.5 m course 23 m wide against the
  wall (front.gd `_dock`): a bracket's foot, not a dagger point.
- EAST FACE: two narrower glass strips (1.8 m) in the panel's back either side of the niche (d +-7.5),
  one lit stretch each at its own height: the face reads as one loose lit group of three strips.
- BUILD TIME (door.gd, as police/regions/foot.gd): door.gd overrides box(): each box is shaded only with
  the sources whose cut sphere reaches it, and cut every 2 m only over the height band they reach; each
  wash grid takes only its reaching sources and is skipped when none does.
- WALK (exchange/routes/): door_walk.txt (car bay -> the open door -> the lift's L4 stand -> along the
  apron and the dock) WALK PASS, 0 falls; six push tests, one file each (dock south, west, east; apron
  east end, west end, south-west edge): all held 0.6 m inside the rail line, on the floor.
- CHECKS (this pass): design views p5v (16), log errors/warnings 0; inside check p5i, 0 magenta on all 16.
  Lit share mid_front 2.23 %, front_full 0.69 % (casino 2.70 / 1.26; before 2.39 / 0.79: the canopy's
  three lit strips and lanterns went; the grazers and kiosk do not register at 600 m). Open-world build
  677-749 ms over 8 renders, median ~704 ms (door.gd 311-356 ms; was 710-910 / 396-511 before).
  Tallest letter 10 m, south face only. City frames `screenshots/exchange_work/p5/f_*.png` (BEFORE:
  `before_door.png`); sheet `screenshots/citypass/street_exchange_05_face.png` (main checkout).
- LIGHT SAMPLES (eye frame pose 381,245.7,-37,328,-12, floor on the line x -5 from the door; walls at
  3 m): floor 2 m #885930, 6 m #3d2b1e, 12 m #0b1217, 20 m #0b1217 (30 m is behind the camera); wall:
  2 m bronze side panel #332c26, 6 m bronze stile #2f2a24, 12 m inner step #3d474d, 20 m back wall
  #3a4d56, 30 m back wall over the west grazer #4e3c31. Casino tower_door.png at estimated distances:
  floor #383129 / #7c5638 / #7d5838 / #5a4331; walls (lit pilaster faces) #9b6d48 / #0c1317 / #1c272d /
  #866145 / #755742: the casino's floor stays warm to ~20 m and its pilaster faces are lit in bands.
- New city pose: `eye` 381,245.7,-37,328,-12 (same spot on the dock as `door`, more level, yaw west
  so the west torch, the slate and the talkers are in); `door40` 375,250,-25,343,-14 (flying 40 m off
  the doors at L4 + 6: the whole portal, both torches, the kiosk).

## Pass 5 gate, fix round 1 (two judges in the city beside the casino and THE COURIER), 2026-12-10
Frames: `screenshots/exchange_work/r1/` (a_* first try, b_* floor / paint retry, c_* and d_* final);
the judges' frames `screenshots/exchange_judge5/`. Render script `screenshots/exchange_work/exchange_r1_city.sh`.
- FLOOR (major, near landing a black void #0b1217): door.gd `_floors()` lays an opaque slate skin 2 cm over
  the recess, portal, apron and dock decks (`floor_col`: the recess wall stone half way to TEAL, a step
  darker within 3 m of the rail line). The door's falloff stays; beyond it the floor is slate #23343c
  (eye and d25 frames), not black. `POOLS`: painted floor pools (r 3-3.6 m) at the two dock standards
  and the kiosk, so the walk from the car bay goes through light (door40 frame).
- LID (major x2, "a hat / pagoda"): plan.gd SKIRT_H 20 -> 6 (a 45 deg chamfer), the attic 48 x 42 -> 52 x 50
  (taller by 14 m), a 3 m PARAPET round the attic top; the hipped roof (rise 12 -> 7) and the ridge vent
  (7 -> 5 m) sit behind it, hidden from the street and the side pose; the skirt's standing seams went.
  The cap now reads as rim + attic, two stacked blocks (far, side frames). Not yet checked against THE
  QUORUM in one frame (auction was off in every render).
- SIDE FACES (major): solid.gd: the body's darkening now comes AFTER the height grade (the grade's teal
  lift at the top used to pull the walls up to the pylons' value), BODY_DARK 0.12 -> 0.38, pylons
  lean 0.45 to TEAL and 0.18 to EDGE, pylon edge strips 1.6 m wide at 0.85, reveals 0.92 to DEEP, GRADE
  0.7 / 0.45. MEASURED (side pose, 220 m): pylon #3e5661 / wall #39505c at the top (before #384f5b /
  #3a505c, i.e. none), wall top-to-L4 #39505c -> #334a56. The fog at 220 m eats most of any stone
  change (a 0.18 lerp to DEEP moves the pixel 1 level); the step is visible but still modest.
- BOARD CUT (major): actors/board.gd: the quote window is 10 cells, x -10 .. +23.7 (WINDOW_X 6.85), so from
  the start place, bridge and canyon (south-west) the west jamb no longer hides its west end; each line
  fades over its first and last cell (dots shrink, FADE_COLS 7); a divider in the frame's stone closes
  the dark index panel west of it (front.gd). Dots 0.72 -> 0.86 of the pitch. bridge/canyon frames: lines
  enter and leave inside the field.
- LIT SHARE (major x2): jamb slots 2.5 -> 3.2 m wide with a 5 m falloff (K 0.75), the column's source
  reach 6 -> 9 m on the back wall, the grazers aimed up the wall (reach 3.2 -> 6.5 m). Design-scene
  lit share mid_front 2.42 %, front_full 0.72 % (casino 2.70 / 1.26; before 2.23 / 0.69). The 1.0 %
  aim is NOT reached; the next lever without windows is the L2 telegraph office (pass 4).
- MINORS FIXED: the lintel is one stepped profile (three courses 1.5 / 1.0 / 0.5 m proud) a step toward
  DEEP (`lintel_col`); the side bays' lower panes dark above the threshold (#8a5a32 -> #3a2a1e), their
  grilles 0.7 -> 0.5; the glass column 2 x 3 panes (was 2 x 7) with its top dimmer; the two 20 m lamp
  pylons at the recess mouth went (door.gd, their nav blockers in nav.gd): the torches are the door's
  lamps, the standards the landing's; figures' faces and hands at the coat value; shadows #0a0e10,
  alpha 0.95, at least 2.6 m, drawn after the floor wash (sorting_offset 40); the two talkers keyed
  from the portal step behind them (north), so their shadows fall toward the start-side camera.
- MINORS OPEN: the side pose's attic slits still read as a pair of eyes from the east (judge); the rim
  still shows as a lighter band over the dark joint; the glass column is a big lit pane in door40
  (10 x 52 m, kept for the lit share); the 1.0 % lit share; THE QUORUM comparison frame.
- LETTERS (unchanged this round): BOURSE 10 m on the attic's south face (the only large name; the west
  BOURSE went in pass 5 at the session lead's call from the owner's words on large letters), BOURSE 1.5 m
  on the lintel plate, LIFT 0.9 m, CLOSE slate chalk 0.20-0.26 m, board quotes only.
- CHECKS: city renders 0 errors; open-world build over 13 renders this round 644-780 ms, median 690 ms;
  design views r1i (16): log 0, inside check 0 magenta; WALK PASS door_walk.txt (14 waypoints, 0 falls);
  push_dock_south held at d 35.9 (rail 35.3). Door leaf 4.4 m (plan.gd LEAF_H), push bar 1.05 m.

## Still weak after pass 5 (for pass 6)
- The lintel face reads as a plain pale stone slab in the eye and door40 frames; give it one calm
  stepped profile or tone it a step toward DEEP (it is the lightest stone at the door).
- The eye frame is far darker than the casino's door frame: our floor goes to slate by 12 m as
  briefed, the casino's stays warm-brown to ~20 m and its pilasters carry warm bands. If the judges
  want the casino's warmth, raise the torches' reach a little and wash the outer steps' fronts.
- front_full 0.69 % against 1.26 %: at 600 m only the lid letters, the column, the jamb slots and the
  board register. The L2 telegraph office (pass 4 / later) is the planned lever; no front windows.
- The lid still reads a little like a pavilion roof from the east (side frame): the skirt is a
  sloped band between rim and attic. A next try: skirt 20 -> 12 m and the attic taller, or the skirt
  faced vertical with only a chamfer.
- Far view (300 m, start side) still shows only the lid: MERIDIAN's lantern hides the front.
- The east face's two new strips show in the side frame; their lower ends are hidden by H3.

## Minor findings of the public-face gate, for the polish pass (pass 5 status in [brackets])
[done in pass 5: the lid hat (joint, rim, attic), the canopy (replaced by the stone portal), the board
lines cut by the frame (window 3.3 m inside), the dagger corbel. Open: the lit share, the far pose,
the plain back wall either side of the portal (the grazers help low only), the lantern wash colour,
the housekeeping item.]
- LID reads as a pavilion hat from the east (dark 8 m shadow joint under an eave-like rim, the skirt
  flaring like eaves). Try: joint 8 -> ~3 m or toned toward the wall, the rim's face flush with the pier
  plane; check it against THE QUORUM in one frame.
- No city view shows the front and the lid together: MERIDIAN's lantern covers the front in "far". A
  second far pose was tried this round, `255,400,230,17,15` (h_far2.png): it FAILS, the towers of the
  F|G canyon hide all but a sliver (the column, BOURSE on the canopy, half the board). Still open.
- The canopy (fascia + three soffit strips) is plain beside THE COURIER's marquee: a thin bronze line
  on the fascia's top and bottom, the soffit split into a few coffers by bronze ribs. No bulbs.
- Lit share still below the casino (mid_front 2.39 / front_full 0.79 against 2.70 / 1.26). Pass 5:
  measure again after the board becomes the moving actor (thinner), then close it with warm wash on
  the recess floor, the dock's lit quotation kiosk and the L2 telegraph office. No front windows.
- The back wall either side of the portal and between the board's head and the recess head is still
  large and plain (the jamb slots help from the side; square-on it stays). Options: carry the outer
  reveal step up the recess sides as two dark fins framing the board, or a wash from the column and
  lanterns up the recess's side walls, or a wider canopy.
- THE BOARD's lines (95 dot columns, 54.3 m) are wider than the field (54 m): their first and last
  letters are cut by the frame in oblique views. Pass 5: a 3 m margin, or clip the moving text to the
  field as the ticker actor does.
- The lantern wash on the jamb and pier faces comes out mauve-brown (#7e695e, #836c5e), not amber
  (#8a5834 / #a16f4d): raise the amber or lower the teal base under the falloff's peak in door.gd.
- The dock corbel, square-on, ends in a long thin point 34 m below the deck (a dagger, not a bracket;
  visible in g5i_inside_landing.png): CORBEL_DROP 34 -> ~20, or end the slope on a short course.
- Housekeeping (pass 6): plan.gd LINTEL_LETTER, PANEL_LETTER, PANEL_LETTER_RAISE (and LINTEL_Y,
  PANEL_GAP) unused; door.gd, landing.gd, nav.gd `var Y := 244.0` literal (build() overwrites it from
  Plan.entry_y()): initialise from Plan.entry_y() or 0 with a comment.

## What pass 4 must know
- The L2 door, the L1 service face and the lift are yours. The lift's L4 surround is door.gd
  `_lift_door()`: when the module draws the gates (lift.gd `_build_gate`: leaves 8 x 4.35 in the slot's
  mouth, call lamp at x +4.55, y 1.45 on the face) check the lamp against the surround's east post
  (x 42.25 .. 42.6) in a frame. front.gd still builds the slot as boxes; replace with lift.draw_slot().
- nav.gd blocks the L4 slot mouth with the jamb wall; the lift module carries the walker. The L2 ledge
  and the works deck need floors and rails in nav.gd / landing-style rails (same rail_line idea).
- The two L2 office corbels are still the pass-2 wedges.

## What pass 3 had to know (kept for the record)
- The front's lit share has to come up (door, glass column 10 x 14, lamp pylons, kiosk). Do not add
  windows to the front to fix it.
- The door view (dock tip) is filled by the recess; give the portal its reveals and light, and re-aim
  the pose if needed.
- The corbel reads as a blade from the side (landing view). If it stays weak, make it broader or give it
  a vertical nose before the slope.
- From the east the attic carries no name (that is the rule). If the owner misses it there, raise it
  with him; it is not a fix to make on our own.

## REQUESTS (shared files)
- None.

## Minor points for the later passes (from the judges)
- The full views still read tall (908 m from the ground, 480 above L1). The outline now changes only
  at the top (notch, rim, skirt, attic). Compare against THE QUORUM and ESTREL once installed with
  fog; if it still reads as a prism, a plinth step at L1 is the next lever (not done: the brief wants
  the pylons sheer into the haze).
- The apron's two end faces (x +-44.5) take the reveal's dark shade; the nav pass should end the
  apron with a rail post there.
- The landing view camera sits too close; pass 3 may re-aim it.
- Lift pass: the stand points are 3 m in front of the jamb face on the ledge and the apron; check
  the cab size (6 x 4 x 3.2) against the 8 x 4 slot and the camera side (-10 m, toward the recess).

## Decisions taken where the brief was open (first round; see above for what the fix round changed)
- The recess head is at L6 - 12 = 400 (the brief said "L4 .. L6"), so a plain 18 m head band
  closes the front under the parapet.
- The pylon slots are on the faces toward the street and toward the back (south pylons south,
  north pylons north). They are not on the side faces, which keep their one composition each.
- (superseded: the lift is now in the east jamb) The lift went on the west face at d = 0, centred between the two west piers. To reach the roof
  walk at 430 it needs a lift head on the lid (x -56.5 .. -50, d +-7, to 438). This was not
  briefed. Check that it does not read as a tooth; if it does, lower it.
- The works deck reaches 6 m past the lot edge (d = 66), inside the bible's 8 m side-canyon
  limit. The hood reaches d = 60.
- The east panel runs from L3 to 404 (260 m, as briefed). The letter column sits high on it
  (about 274 .. 355), so it reads over the neighbours.
- The board text is a placeholder, three lines of 16 characters with the unlit dots drawn. At
  about 35 % of dots lit it is too lit; the brief wants under 15 % (see the board actor pass).

## Open points / risks (judge them)
- Far views: from 600 m the building still reads as a tall prism (908 m from the ground, 120 m
  wide), like every tower here. What sets it apart: the flat parapet, the low lettered lid, the
  full-lot width with no setbacks, and the lit board. In the open world the fog hides the trunk,
  and what shows above L1 is a 418 m block. Compare it in the city once it is installed.
- The pylons only just read as separate shafts. Later passes can strengthen them, for example
  with a deeper slot, a darker shadow gap where pylon meets wall, or light on the pylon edges. Do
  not raise the pylons above the parapet (that would make "teeth").
- The DEEP skirt reads as a dark cap; the standing seams (a few broad ribs, not many) belong to
  the lid pass.
- Not yet checked: the open-world tone, the build time in the open world, the lit share.

## What each later pass must do
- Pass 2, body and side faces: split massing.gd into `block.gd` / `front.gd` / `lid.gd`
  (+ `nav.gd`) and list them in scene.gd. Give each face its one composition at full strength:
  - west: one group of three tall window runs in west_windows_rect() (the lift is no longer here);
  - east: the panel's reveal;
  - north: collars on the ducts about every 40 m, and the relay louvre and cable-vault door in
    the works bay.
  Add the skirt's standing seams (a few broad ones). No repeated small relief.
- Pass 3, entrance and signs: the portal's four stepped reveals (2 m each) and three bronze doors
  6 x 10. The lit glass column 10 x 14 at L4 + 56 .. 70, running up into the board frame. Two
  20 m lamp pylons at the recess edges. On the dock: the quotation kiosk, two lamp standards of
  14 m, the telegraph call boxes and a bench. The car bay (18 x 10 on the axis) stays clear.
- Pass 4, lower levels: on the L2 office, the shopfront (16 x 8, lit), TELEGRAMS in 3 m
  letters, the doorway and the awning; the ledge's coved corbels. At L1 north, the works detail,
  the deck's truss brackets and a caged lamp. A lit surround at each lift stop (L2, L4); the lift cab
  from the shared module via plan.lift_spec(). Replace the kerbs with rails in `nav.gd`: the
  dock's three open edges, the apron's open edge either side of the dock (x 16 .. 44.5) and its
  two ends, the office ledge and the works deck, all joined at the corners and open where
  routes meet.
- Pass 5, light and figures: painted falloff round every lit thing (the attic letters on the
  skirt and attic, the board's light on the recess, the portal on the floor and reveals, the
  office, the louvre). The board as an actor from `press/actors/ticker.gd` with three lines at
  different speeds and under 15 % of dots lit. Two or three window runs per side face, one lit
  group each, then the lit-share check. Brokers and runners from the game's figure rig.
- Pass 6, polish: compare against the casino and THE COURIER at every view; run the inside
  check; the build time; the open-world test (`--buildings-test=res://exchange/scene.gd`).
