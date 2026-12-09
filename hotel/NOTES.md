# HOTEL VESPER: working notes (pass 1 of 6: plan and massing)

Read first: `hotel/plan.gd` (the DESIGN block and every shared dimension), the style skill
`.agents/skills/darkdeco-style/SKILL.md`, `docs/BUILDING_GUIDE.md`. The original brief (a proposal to
the owner) is `C:/code/darkdeco/screenshots/citypass/_data/street/hotel.md`, the row's bible
`BIBLE.md` beside it. This file says what pass 1 decided, what is open, and what each later pass does.

## What exists after pass 1
- `regions/massing.gd`: the whole building, one marked section per part (PODIUM / FRONT / BLOCK /
  BLADE / TOP). Closed solids, explicit normals, the plan's stone ramp, DEEP on faces looking up or
  down, lighter strips on the main corners.
  - Trunk (ground .. L1): core +-54, four buttresses a face (8 wide, 4 proud), cove under L1.
  - Podium (L1 .. L4, +-58): base course at L1, pilasters on the buttress lines (front, back, local
    east), the staff door surround recess (x +30, L2, 14 x 24) with its ledge and two corbels, the
    lift slot (local west, d -18, back plane x -50), the arched dock bay (30 x 70, 3 m deep, d +23)
    with the dock deck on two stepped brackets, the two steam vent ducts with hooded heads.
  - Front add-ons: the landing deck 30 x 12 (d -70 .. -58) on two three-step brackets, the canopy
    56 x 14 at L4 + 16.
  - Block (L4 .. L6): x +-56, d -46 .. 56; the door arch as three nested round-headed recesses
    (36 / 30 / 24 wide, crowns 316 / 313 / 310, 3 / 6 / 9 m deep); the glass column slot (8 m, 319 ..
    412) above it; the lift slot; the local-east channel; two forward wings (to 340) with lean-to
    roofs falling toward the court; the lean-to back roof.
  - Blade (L6 .. 652): x +-54, d -46 .. -6; five front channels (x 0, +-34, +-46; the centre one
    from L6 to under the hole), the back's three channels, the lift slot (to 640), the east channel.
  - The hole (x +-24, 556 .. 628, through the full depth): reveals and floor are opaque grids lit by
    `Plan.soffit_source()` (Light.area facing down, reach 30).
  - Top: the Starlight Room (dark core, glass on both long faces between six piers, `b.window`), its
    glowing soffit, the cap (652 .. 668, 1 m proud), VESPER 11 m on the cap front with a painted
    falloff on the cap, VESPER 10 m column on the local-west end (world east), the tank house.
- `tools/views.py`: standard views + west_full, hole, entry, landing, staff, dock (one per place).

## Decisions taken in pass 1 (the brief was a proposal)
1. THE HOLE IS BIGGER: 48 x 72 m at 556 .. 628 (brief 40 x 56 at 572 .. 628). At 40 x 56 it read as
   a small lit window in front_full; at 48 x 72 the red notch reads. The room and cap heights are
   unchanged (top still 668, tank 674). The side channels moved from x +-30 to +-34 to keep a pier
   between them and the hole's reveals.
2. The lift slot sits at d -18 on the local-west face (behind the blade's mid depth), the VESPER
   column at d -34 in front of it, both on the blade's 40 m end; the slot's back plane is constant
   (x -50) from L1 to 640 so the cab runs straight: 8 m deep in the podium, 6 in the block, 4 in
   the blade. Stops: L1, L2, L4, 628 (`Plan.lift_stops()`).
3. Dock layout on the local-west podium face (d): lift -22 .. -14, vent 1 at -1 .. 5, bay 8 .. 38,
   vent 2 at 41 .. 47. The vents stand outside the bay (they are taller than it: L1 .. L3).
4. Canopy 56 x 14 (brief 50 x 14) so it bites 4 m into each wing ("carried back into the wings");
   it covers the deck, not the whole court (the court is 10 m open between canopy and arch).
5. The staff door at x +30, between the pilasters at x 15 and 45.
6. Podium pilasters on the trunk's buttress lines, on front, back and local east (not on the
   local west: that face is the dock composition).

## Open points
- The blade's broad front is still flat from 600 m apart from the channels: pass 2 must carry it
  (window runs in the channels, the head band at L8 - 8, the 2 m step at L6, lighter edges).
- The wing roofs (lean-to toward the court) read as two dark flaps from above (`down` view); pass 2
  may give them standing seams or a parapet line, or flip the pitch outward. Owner not asked.
- THE PROMENADE (opera to hotel at L4) is an owner decision; the deck's rail opening on the axis
  waits for it.
- Silhouette at 600 m: a broad slab with a lit notch of red sky under a lettered cap. It is the
  only flat-topped slab with a hole on the row; it still reads as a tall slim shaft in front_full
  because of the 450 m trunk below L1 (true of every hero building).

## What each later pass must do
- PASS 2 (body and side faces): split `massing.gd` into `podium.gd`, `block.gd`, `blade.gd`,
  `top.gd`, `front.gd` (headers FORM / LIGHT / KEEP-OUTS), list them in `scene.gd` REGIONS. Window
  runs only in the channels (front 2 lit groups, back 1, local east 1); the head band at L8 - 8;
  the wings' arcades (three tall arched openings 6 x 22 per wing, lit) on the wings' court faces;
  quiet stone everywhere else (no small relief on every pier).
- PASS 3 (entrance and signs): the door: revolving-door group (three lit drums 3 m, 4.5 tall) at
  the back of the innermost reveal, lit transom, the lit glass column in its slot (319 .. 412),
  lamp pylons 24 m at the canopy corners, the canopy's lit soffit edge, VESPER letters' falloff on
  the local-west end, the lit door surrounds at the four lift stops.
- PASS 4 (lower levels): staff door (4 x 8 in the stepped surround, wall lamp, EMPLOYEES 3 m, the
  time-office window, a one-storey stair); the dock (two roller shutters 8 x 9, one lit, caged
  lamps, linen carts, a van berth, warm glow at the vent louvres); the trunk stays plain.
- PASS 5 (light and figures): `actors/entry_people.gd` (deck and court), `dock_people.gd`,
  `room_people.gd` (silhouettes at the Starlight rail, never behind the glass); the lift cab
  (shared lift module, `openworld/lift/`); `regions/nav.gd` walkable floors and rails (deck: three
  open edges with an axis opening; staff ledge; dock deck); lit-share check.
- PASS 6 (polish): seams, edges, the far read, build time (subdivide for light only near sources).

## Checks after pass 1
- `python hotel/tools/views.py --name m3`: all 15 views ok, log errors/warnings 0.
- `--inside-check`: 0 magenta pixels (fixed one: the trunk's top was left open under the lift slot).
- Build: region massing 16320 surf verts, 60 window verts, 80 ms (design scene log).
