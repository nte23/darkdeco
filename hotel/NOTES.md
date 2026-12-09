# HOTEL VESPER: working notes (pass 1 of 6: plan and massing)

Read first: `hotel/plan.gd` (the DESIGN block and every shared dimension), the style skill
`.agents/skills/darkdeco-style/SKILL.md`, `docs/BUILDING_GUIDE.md`. The original brief (a proposal to
the owner) is `C:/code/darkdeco/screenshots/citypass/_data/street/hotel.md`, the row's bible
`BIBLE.md` beside it. This file says what pass 1 decided, what is open, and what each later pass does.

## What exists after pass 1 (fix round: m4)
- `regions/massing.gd`: the whole building, one marked section per part (PODIUM / FRONT / BLOCK /
  BLADE / TOP). Closed solids, explicit normals, the plan's stone ramp, DEEP on faces looking up or
  down, lighter strips on the main corners; skin faces darken toward DEEP with their depth behind the
  face (`Plan.LAYER_DARK`, `pier_col(..., o)`, `core_col`), so nested reveals step darker inward.
  - Trunk (ground .. L1): core +-54, four buttresses a face (8 wide, 4 proud), cove under L1.
  - Podium (L1 .. L4, +-58): base course at L1, pilasters on the buttress lines (front, back, local
    east), the staff door surround recess (x +30, L2, 14 x 24) with its ledge on ONE stepped corbel
    course, the lift slot (local west, d -26 .. -18, face plane x -56, back plane x -42; in the
    podium a 2 m deeper mouth with sill floors at L1, L2, L4), the arched dock bay (30 x 70,
    3 m deep, d -13 .. 17), the dock apron (L1, d -28 .. 17, 12 out) on three stepped brackets, the
    two steam vents (d -40, 24) with hooded heads, the staff landing (L2, at the slot).
  - Front add-ons: the landing deck 30 x 12 (d -70 .. -58) on two three-step brackets, the canopy
    56 x 24 at L4 + 16 from d -70 back to the block front (over deck and court, 12 m on each wing).
  - Base block (L4 .. 340): x +-56, d -46 .. 56; the door arch as three nested round-headed recesses
    (36 / 30 / 24 wide, crowns 316 / 313 / 310, 3 / 6 / 9 m deep); the glass column slot (8 m wide,
    6 m deep, 319 .. 412, continuing up the neck); the lift slot; the local-east channel; two forward
    wings (x +-24 .. +-56, d -58 .. -46) FLAT-TOPPED at 340, one level cornice with the base block.
  - Neck (340 .. L6 412): x +-46, d -46 .. -16, under the blade's 8 m cantilever: a 10 m slit of sky
    each side under the blade's 10 m cantilever. The WEDGE ROOF: one slope from (d 56, 340) to (d -16, 480 = L7), x +-46, painted dark.
  - West gallery (L4): 6 m wide on a corbel course, d -64 .. -16 along the west face and x -64 .. -15
    along the front, meeting the landing deck and the court's west edge.
  - Blade (L6 .. 652): x +-56 (= the base block, was +-54), d -46 .. -16 (30 deep), closed soffit over the neck; five front
    channels (x 0, +-34, +-46; the centre one from L6 to under the hole), the back's three channels
    (490 .. 546), the lift slot (to 640), the east channel (d -31), the sky balcony at 628 (west end).
  - The hole (x +-24, 556 .. 628, through the full 30 m): reveals and floor are opaque grids lit by
    `Plan.soffit_source()` (Light.area facing down, reach 30). Visible through at 45 degrees now.
  - Top: the Starlight Room (dark core, glass on both long faces between six piers, `b.window`), its
    glowing soffit, the cap (652 .. 668, 1 m proud), VESPER 11 m on the cap front with a painted
    falloff on the cap, VESPER 10 m column on the local-west end (d -36, world east), the machine
    house 60 x 14 x 8 on the cap's back half.
- `plan.gd` now carries the lift stops as data (`lift_stops()`, `lift_stop_rect(i)`, `lift_stand(i)`,
  `lift_span()`, `gallery_rects()`) and the KEEP-OUTS (`landing_clear()`, `court_rect()`,
  `arch_clear()`, `staff_clear()`, `dock_clear()`, `lift_face_clear()`).
- `tools/views.py`: standard views + west_full, hole, entry, landing, staff, dock, lift, gallery,
  balcony, and front600 / side600 / corner600 (the 600 m silhouette check).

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

## Fix round of pass 1 (two judges; what changed and why)
7. SIDE PROFILE IS A WEDGE (major): the blade is 30 m deep (BLADE_D1 -16, was -6) and the back is
   ONE long slope from the base block's back edge at 340 to the blade's back at L7 (480), rise 140 m
   (was a 36 m lean-to on a block to L6). From along the canyon: a deep block, a steep wedge, the
   sheer blade edge from L4 to the cap. The thinner blade lets the hole read through at 45 degrees.
8. FRONT IS A BROAD SLAB ON A BASE (major, judge option a): base block +-56 to 340, a neck +-46 from
   340 to L6, the blade +-56 cantilevering 10 m over it. Option (b) (dark outer channels) not taken.
9. WINGS FLAT-TOPPED at 340, one level cornice with the base block (the pitched wing roofs read as
   flaps / horns: majors and minors from both judges). No parapet modelled yet (pass 2, 2 m).
10. LIFT STOPS ON REAL FLOORS (blocker): slot moved to d -22 (blade's back half), back plane x -42;
    L1 on the dock apron (lengthened to reach the slot; bay moved to d -13 .. 17, vents to -40 / 24),
    L2 a staff landing 12 x 6, L4 the west gallery round the wing into the court, 628 a sky balcony
    on the blade's end (the room's terrace). All as plan functions with stand points, and
    `lift_spec()` returns the openworld/lift/ SPEC fields. The module wants ONE face plane for the
    slot (gates and spill are painted at "at"), so the blade was widened to +-56 to share x -56 with
    the base block; the podium (face -58) gets a 2 m deeper mouth with sill floors. Across the neck
    slit (340 .. 412) the cab runs in the open between base block and blade: pass 3 adds two steel
    guide rails there (nothing else, the slit must stay open from the front).
11. KEEP-OUTS as plan functions (major).
12. CANOPY carried back to the block front over the court (minor x2): 56 x 24, bears on both wings.
13. STAFF LEDGE on one full-width stepped corbel course (minor), not two "table legs".
14. NESTED REVEALS STEP DARKER (minor): skin faces darken by 0.05 per metre of depth (cap 0.6); the
    glass column slot is 6 m deep so it reads dark until pass 3 lights it.
15. ROOF PLANT sized to the building (minor): machine house 60 x 14 x 8 (was 24 x 16 x 6).

## Open points
- The blade's broad front is still flat from 600 m apart from the channels: pass 2 must carry it
  (window runs in the channels, the head band at L8 - 8, the 2 m step at L6, lighter edges).
- The wing tops and the base block's side setbacks (x +-46 .. +-56 at 340, 10 m wide) are flat:
  pass 2 gives them a 2 m parapet and roof plant / skylights so no flat area reads bare from the car.
- The cap roof (108 x 32) still has open area round the machine house: pass 6 may let it fall
  gently from a front parapet to the back (blunt, no mast).
- End faces (the canyon approach): the hole shows only edge-on; pass 2/3 should light the room's end
  glass / let the cap overhang the ends, and give the VESPER column its painted falloff so the edge
  view carries a warm accent near the top (judge minor).
- Hole share at 600 m: check once windows arrive that the hole stays >= 40 % of the blade's width
  (it is 48 / 108 = 44 % now).
- openworld/lift/ is not in this worktree yet (read from the level-link branch); `lift_spec()`
  follows its SPEC header but is untested against the module.
- THE PROMENADE (opera to hotel at L4) is an owner decision; the deck's rail opening on the axis
  waits for it.
- Silhouette at 600 m: from the front a broad slab with a lit notch of red sky on a narrower neck
  over a deep base; from the sides a wedge. It still reads as a tall slim shaft in front_full because
  of the 450 m trunk below L1 (true of every hero building).

## What each later pass must do
- EVERY PASS: respect the KEEP-OUTS in plan.gd (no window run, band or relief inside them).
- PASS 2 (body and side faces): split `massing.gd` into `podium.gd`, `block.gd`, `blade.gd`,
  `top.gd`, `front.gd` (headers FORM / LIGHT / KEEP-OUTS), list them in `scene.gd` REGIONS. Window
  runs only in the channels (front 2 lit groups, back 1, local east 1); the head band at L8 - 8;
  the wings' arcades (three tall arched openings 6 x 22 per wing, lit) on the wings' court faces;
  quiet stone everywhere else (no small relief on every pier).
- PASS 3 (entrance and signs): the door: revolving-door group (three lit drums 3 m, 4.5 tall) at
  the back of the innermost reveal, lit transom, the lit glass column in its slot (319 .. 412),
  lamp pylons 24 m at the canopy corners, the canopy's lit soffit edge, VESPER letters' falloff on
  the local-west end, the lit door surrounds at the four lift stops (`lift_stop_rect(i)`), the canopy's
  pylons at its outer corners (x +-28, d -70).
- PASS 4 (lower levels): staff door (4 x 8 in the stepped surround, wall lamp, EMPLOYEES 3 m, the
  time-office window, a one-storey stair); the dock (two roller shutters 8 x 9, one lit, caged
  lamps, linen carts, a van berth, warm glow at the vent louvres); the trunk stays plain.
- PASS 5 (light and figures): `actors/entry_people.gd` (deck and court), `dock_people.gd`,
  `room_people.gd` (silhouettes at the Starlight rail, never behind the glass); the lift cab
  (shared lift module, `openworld/lift/`); `regions/nav.gd` walkable floors and rails (deck: three
  open edges with an axis opening; staff ledge; dock apron; staff landing; west gallery, open where
  it meets the deck and the court; sky balcony; `gallery_rects()`, `lift_stop_rect(i)`); lit-share check.
- PASS 6 (polish): seams, edges, the far read, build time (subdivide for light only near sources).

## Checks after pass 1
- `python hotel/tools/views.py --name m3`: all 15 views ok, log errors/warnings 0.
- `--inside-check`: 0 magenta pixels (fixed one: the trunk's top was left open under the lift slot).
- Build: region massing 16320 surf verts, 60 window verts, 80 ms (design scene log).
