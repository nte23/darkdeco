# BOURSE (scene `exchange`): notes for the passes

Brief (a proposal; the owner has not decided it): `screenshots/citypass/_data/street/exchange.md` and
the row's `BIBLE.md` (main checkout). Every dimension is in `plan.gd` (DESIGN block + constants).
The views are in `tools/views.py` (full views, mid_front, top, foot, down, up, and one per place:
`entry_l4`, `landing`, `l2_door`, `l1_service`).

## Pass 1 (plan and massing): done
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

## Decisions taken where the brief was open
- The recess head is at L6 - 12 = 400 (the brief said "L4 .. L6"), so a plain 18 m head band
  closes the front under the parapet.
- The pylon slots are on the faces toward the street and toward the back (south pylons south,
  north pylons north). They are not on the side faces, which keep their one composition each.
- The lift goes on the west face at d = 0, centred between the two west piers. To reach the roof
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
  - west: a group of three tall window runs beside the lift slot;
  - east: the panel's reveal;
  - north: collars on the ducts about every 40 m, and the relay louvre and cable-vault door in
    the works bay.
  Add the skirt's standing seams. No repeated small relief.
- Pass 3, entrance and signs: the portal's four stepped reveals (2 m each) and three bronze doors
  6 x 10. The lit glass column 10 x 14 at L4 + 56 .. 70, running up into the board frame. Two
  20 m lamp pylons at the recess edges. On the dock: the quotation kiosk, two lamp standards of
  14 m, the telegraph call boxes and a bench. The car bay (18 x 10 on the axis) stays clear.
- Pass 4, lower levels: on the L2 office, the shopfront (16 x 8, lit), TELEGRAMS in 3 m
  letters, the doorway and the awning; the ledge's coved corbels. At L1 north, the works detail,
  the deck's truss brackets and a caged lamp. A lit surround at each lift stop (L1, L2, L4, L6,
  430); the lift cab from the shared module. Replace the kerbs with rails in `nav.gd`: the
  dock's three open edges, the recess floor's open edge either side of the dock (x 16 .. 32),
  the office ledge, the works deck and the roof walk, all joined at the corners and open where
  routes meet.
- Pass 5, light and figures: painted falloff round every lit thing (the attic letters on the
  skirt and attic, the board's light on the recess, the portal on the floor and reveals, the
  office, the louvre). The board as an actor from `press/actors/ticker.gd` with three lines at
  different speeds and under 15 % of dots lit. Two or three window runs per side face, one lit
  group each, then the lit-share check. Brokers and runners from the game's figure rig.
- Pass 6, polish: compare against the casino and THE COURIER at every view; run the inside
  check; the build time; the open-world test (`--buildings-test=res://exchange/scene.gd`).
