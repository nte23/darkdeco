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

## What pass 3 must know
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
