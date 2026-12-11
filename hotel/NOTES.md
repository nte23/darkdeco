# HOTEL VESPER: working notes (pass 3 of 6: the rich door, the landing and the name)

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


## Pass 2 (body, side faces and top), 2026-12-09/10
### What exists now
- `regions/massing.gd` is gone. The parts, each closed top and bottom, listed in `scene.gd` REGIONS:
  `podium.gd` (ground .. L4, as massed), `front.gd` (deck, canopy and what carries it), `block.gd`
  (L4 .. L6 and the wedge roof), `blade.gd` (L6 .. 652, the hole), `top.gd` (the room, the cap,
  the roof gear). Shared helpers in `hotel/solids.gd` (not a region; every part extends it).
- FRONT (world north): the blade is ONE composition, the window of sky in a frame: frame piers
  (x +-24 .. +-28.5, 1 m proud) beside the hole running from L6 to the cap, corner piers (x +-50.5
  .. +-56) with light edges, two deep channels a side (x +-35, +-44; were +-34, +-46) between three
  broad flutes (0.6 m proud) that stop at channel_y1() (560): above that the pylons are calm stone
  round the hole. Centre panel calm with the centre channel. Window runs in every channel
  (dark glass, 2.2 m in 5 m channels); lit groups: front 3 short stretches in 2 places (x -44/-35
  low, x +35 high), each end 1, back 1. Wings: an ARCADE of three lit round-headed openings 4 x 22 m
  at L4 on each wing front (the bar, the restaurant), one dark channel above; parapets and a low
  pitched skylight on the wing tops.
- LOCAL WEST (world east, seen from the start): the base block carries ONE arched panel (d -12 ..
  16, 276 .. 336, 1.5 m deep) with three deep slots, the middle one lit; the blade end has one
  channel at d -38 with a lit stretch near the top, beside the lift slot.
- LOCAL EAST (world west): the one channel in the base block and in the blade, one lit group each.
- BACK (world south): pilasters on the base block's back, the wedge roof with standing seams, the
  blade's three back channels with one lit group.
- SIDE STRIPS at 340 (x +-46 .. +-56): lean-to roofs falling to a parapet, no flat deck.
- TOP: the Starlight Room is now FIVE TALL LIGHTS between six 2.6 m mullions under a 4 m lintel
  (no transoms), bottom boost 0.7 / top dim 0.6 so it reads brighter low, darker high; its glow
  paints the mullions' sides. The cap roof (110 x 34 m) carries a 2.2 m parapet, a pitched glass
  LANTERN (44 x 14 m, dim warm, on ribs) over the room, the MACHINE HOUSE (84 x 9 x 9 m, louvred)
  with a motor room (52 x 5 x 5) on the back half, and two COOLING HOUSES (16 x 14 x 9) at the
  front ends.
- CANOPY CARRIED: stepped corbels (four steps, x +-24.5 .. +-28) from the wing/podium face out to
  the canopy's front edge, plus two hanger rods a side from the canopy's front edge up to the wing
  front at L4 + 60; a 2.5 m fascia on its open edges.

### Decisions in pass 2
16. LETTERS RULE: the VESPER column on the blade's local-west end is REMOVED (the street's rule:
    VESPER once large, on the cap; 11 m). The cap letters are the only large name. The small door
    name (HOTEL VESPER, <= 1.6 m) is pass 3.
17. The deck reaches d -72 (was -70) so its outer edge is world d -33, where the opera's PROMENADE
    meets it; the canopy also reaches d -72.
18. Arcades moved from the wings' court faces (only 12 m wide) to the wings' fronts.

### THE PROMENADE (for the opera's builder)
- The deck's outer edge: local d -72 = **world d -33**, at y L4 (244, walking surface), deck slab
  2.5 m thick (241.5 .. 244). The deck spans local x -15 .. 15 = world x -240 .. -210.
- The opening for the 14 m bridge: local x -7 .. 7 = **world x -232 .. -218** (`Plan.promenade_gap()`).
  The deck rails (pass 5) end in posts at local x +-7; nothing else stands in that opening.
- The canopy over the deck: underside y 260, front edge also at world d -33, x -253 .. -197.

### THE TRAIN (RESERVATIONS.md, a proposal)
- Needed in every variant: the low tube (local x +-58, d -7 .. 7, y 78 .. 92, portal rings d -10 ..
  10, y 75 .. 95 on both side faces) and the low station (x +-36, d -14 .. 14, y 78 .. 108):
  `Plan.rail_keep()`. Nothing stands there: the two vent ducts (d -43 .. -37 and 21 .. 27) and the
  dock bay (to y 70) are clear of it; the only clash was the keep-out `dock_clear()`, now split:
  it ends at y 74 (TUBE_Y0 - 4). No vent duct had to move (the reservation says both are clear;
  the task text expected one in the tube's mouth: checked against the numbers, none is).
- Only if the high line is built: the terminus hall inside the base block (x -56 .. 10, d 1 .. 15,
  y 262 .. 275), its portal in the local-west face (d 5 .. 11, y 262 .. 270), a lift stop at 263.5
  with a gallery outside that face (x -62 .. -56, d -28 .. 1): `Plan.rail_keep_high()`. Pass 2 keeps
  that face plain there (the arched panel starts at 276; nothing proud below it).

## Open points (from pass 1; see the pass-2 list at the end)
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

## Checks after pass 2
- Design scene: `python hotel/tools/views.py --name p2c` (24 views incl. new roof, arcade, blocktop):
  all ok, log errors/warnings 0. `--inside-check` (run p2ic, before the lit-stretch change, which
  adds only glass and overlays): 0 magenta pixels in all 21 views then present.
- Lit share (`hotel/tools/lit_share.py`): mid_front 0.98 % (casino 2.70 %), front_full 1.32 %
  (casino 1.26 %). The mid view is clearly under the casino's; front_full matches.
- Open world: `[buildings] hotel built in 204 .. 244 ms` (podium 14, front 5, block 37, blade 30,
  top 16 ms). Log ERROR lines 0 in all city frames.
- Largest letter: VESPER on the cap, 11 m. No other letters now.
- City views (VIEWS_hotel.md): BEFORE frames `screenshots/hotel_work/city/before_*.png`, AFTER
  `a2_far/sky/canyon/side`, `a1_door/low` (door and low parts unchanged by the last edit).

## What is still weak (for the judges and pass 3)
- From the places the player really stands the hotel is seen EDGE-ON: its world-east end (local
  west, 30 m) and head. With the VESPER column gone that end is calm stone with one lit stretch and
  the lift slot: the far / sky / side frames read weaker than the BEFORE set. Pass 3 should give
  that end its warm accent inside the letters rule: the lit lift cab and the four lit stop
  surrounds, the sky balcony's lit door at 628, perhaps a tall lit glass strip in the end channel
  (d -38) running into the balcony.
- The sky view (camera 530 m east, L6) barely finds the building between neighbours; no 500 m+ pose
  that shows the hole face-on was found (the opera and the north row are in the way).
- The canopy still reads slim from the front; its lit soffit edge (pass 3) should carry it.
- The door view is a dark court (pass 3). The low view is the untouched podium (pass 4).
- mid_front lit share below the casino's.

## Pass 3 (the rich door, the landing and the name), 2026-12-10
### What exists now
- `regions/door.gd` (new, in REGIONS): THE DOOR GROUP on the back plane of the innermost arch reveal
  (`Plan.door_d()` = d -37): a stone frame 17 x 7.5 m (jambs 1.6, head 1.8, 1.4 proud), in it three
  lit REVOLVING DRUMS (3.2 m, 4.5 m tall, half cylinders of warm glass with two dark leaf edges and
  a dark canopy ring), dark bronze DOOR LEAVES in the two outer bays, slim bronze piers between the
  drums, a hot TRANSOM over all. Over it the LOBBY SLOT (6 m wide, 254.7 .. 303, two stone fins, a
  sill) up into the arch head; the GLASS COLUMN (block.gd's 8 m slot, 319 .. 412) is now lit
  (three lights, five spandrels, brighter low, fading up) with a warm falloff on its cheeks: the axis
  reads door, slot, column, centre channel, hole, room. Two bronze LAMP STANDARDS (7 m) at the
  arch's jambs (x +-20.5, d -49) with small crossed halos.
- Painted light (model B, `tower/paint.gd`; the sources once in `door.gd door_sources()`: the door,
  the lobby slot, the canopy's soffit edge, the two lamps, the two pylon lanterns): the FLOOR of
  deck, court and arch floor is a 1.5 m paving grid lit by them (warm wedge from the door, pools at
  the lamps); additive spill grids on the back plane round the door, every reveal's jamb and step
  front (below the springing, 296), the block front beside the arch, the wings' court faces and the
  canopy's soffit.
- `regions/front.gd`: the canopy's front now stands on two LAMP PYLONS on the deck's outer corners
  (x +-12.2 .. +-15, d -72 .. -69.2; from the first bracket step to a lantern at L4 + 22 .. 25.4,
  cap to L4 + 27, a halo, a lit strip on the front face); the canopy's LIT SOFFIT EDGE (a hot strip
  under the front edge, warm under both ends, a lit lip on the fascia's foot); the small name
  HOTEL VESPER on the fascia front. The WEST canopy corbel is pierced by the gallery's PASSAGE
  (d -63.4 .. -58, 6 m high): pass 2's corbel stood across the gallery's route from the lift to the
  court (a wall across a route) and now the walk runs through it. The RAILS of the L4 walk.
- `regions/nav.gd` (new, in REGIONS): the walk colliders at L4 from the same plan functions.
- `actors/entry_people.gd` (new, in ACTORS): four rig figures (doorman at the right leaves, a guest
  crossing the court, two men talking on the deck beside the clear bay); their key light is turned
  into world space after install (the open world turns the building to face north).
- The lift's lit DOOR SURROUNDS at stop 2 (L4, west gallery) and stop 3 (the sky balcony, 628):
  two proud jambs with a lit strip each, a hood with a lit edge over the gates (in front of the face:
  the cab runs behind it, the slot stays open above), warm spill on the floor in front. Stop 3 was
  pass 4's, done now because the world-east end face had lost its warm accent near the top.

### THE WALK AT L4 (rails derived from the walkable boundary; `Plan.l4_floors()`, `Plan.l4_rails()`)
- Floors: the deck (x +-15, d -72 .. -58), the court (x +-24, d -58 .. -46), the arch floor (x +-18,
  d -46 .. -37, narrowed by the reveal steps), the gallery's front leg (x -64 .. -15, d -64 .. -58),
  its west leg with the podium ledge up to the base block's face (x -64 .. -56, d -64 .. -16).
- Rails (0.3 m inside the edge, 1.1 m, posts every 2.2 m, two flat rails): the deck's outer edge
  from each pylon to the promenade opening (heavy posts at x +-7); the deck's east side from the
  pylon, turning along the court's front edge to the east wing's corner; the deck's west side from
  the pylon to the gallery's outer line, along the front leg (ending in the west corbel's outer post
  on both sides of the passage), down the west leg, and across the gallery's end (d -16.3) to the
  base block's face. Open: deck | court, deck | gallery, the court's west mouth, the lift's door,
  the promenade opening. No free rail end except the two promenade posts.
- Colliders (`nav.gd`): the floors; the rails (as drawn, 0.3 m thicker, 1.3 m); the wings, the block
  front beside the arch, the base block's west face along the gallery (the lift slot is a wall to
  the walker: the ride moves him, as the plaza's lift), the reveal steps, the door group and drums,
  the lamps, the pylons, the promenade posts, the corbel's outer post, the lift jambs.

### THE PROMENADE (unchanged): the deck's outer edge local d -72 = world d -33, walking surface y 244;
  the opening local x -7 .. 7 = world x -232 .. -218, rails end in heavy posts (0.6 m square,
  1.45 m) at local x +-7. The canopy's front edge is also at world d -33 (underside 260); the lamp
  pylons stand at local x +-12.2 .. +-15 (world x -240 .. -237.2 and -212.8 .. -210), outside the
  opening.

### Letters
- VESPER on the cap: 11 m (unchanged, the one large name). HOTEL VESPER on the canopy fascia:
  1.5 m (Plan.SMALL_NAME_H; the street's rule <= 1.6 m). Nothing else.

### Checks after pass 3
- Design scene `python hotel/tools/views.py --name p3b` (27 views, new: door, deck, liftdoor): all ok,
  log errors/warnings 0. Inside check (p3c: 13 views, then p3d deck + door after closing the drums'
  floor rings): 0 magenta pixels.
- Lit share: mid_front 1.73 % (casino 2.70 %; pass 2 0.98 %), front_full 1.71 % (casino 1.26 %).
- Open world (`bash hotel/tools/city.sh p3c ...`, six views): ERROR lines 0; `[buildings] hotel built in
  364 .. 410 ms` (door 46-54, front 27-34 ms).
- Letters: VESPER 11 m (cap), HOTEL VESPER 1.5 m (fascia); the letter height passed to press/letters.gd.
- Not run: the hole test (tools/holes.py); no walk test of the colliders with the walker (only built:
  nav.gd builds without errors in the open world, `--nav-show` not rendered).

### What is still weak (for the judges and pass 4)
- Far / sky / side frames are nearly unchanged: the end face's only new warm accent is the small lit
  lift door at the sky balcony (628). The lit lift cab (pass 4) is the next big help there.
- From the canyon the arch above the canopy reads dark except the lobby slot's edge; the canopy is
  still a plain slab between its pylons (no relief on the fascia besides the name and lip).
- The court's paving is plain (no joints); the arch floor's light dies quickly toward the deck.

### For pass 4
- The lift module's call lamp sits 0.55 m beyond the slot's edge: the jambs of the lit surrounds keep
  LIFT_JAMB_GAP (1.2 m) clear for it. Stops 0 / 1 (L1, L2) still need their surrounds (copy
  door.gd `_lift_surround(y, floor_rect)`), and nav colliders for L1, L2, the balcony, the staff ledge.
- The sky balcony (628) has its surround and light but no rail yet (pass 5 rails: derive them as
  l4_rails() does).

## Fix round after the public-face gate (gate 3), 2026-12-10
### What changed (majors fixed at their cause)
- SKY HOLE (major): `solids.gd hole_col()` paints the reveals with a warm gradient (dark stone at
  556, LIT high, LIT_HOT under the room); the floor is warm. `blade.gd _hole_glow()`: warm spill on
  the frame piers' inner 4.5 m on the front (6 m on the back), strongest high; a lit LIP on the hole
  floor's edge with a 12 m falloff down the centre panel (front and back); a soft warm haze in the
  void (one glow at the blade's mid depth, clipped by the pylons). Face-on from the judge's pose
  (-225,470,-420) the hole is now framed warm on three sides with the room on top.
- WORLD-EAST END (two majors): the end channel moved to d -35 (`Plan.END_CH_D`) and carries ONE tall
  lit strip from L7 (480) to 622 (transoms every 18 m, warm falloff on the cheeks, `lit_strip()`),
  dark runs below with one small group. On the cap's two END FACES a glowing CLOCK DIAL (radius
  6.2 m, chamfered plaque, bronze ring, twelve bars, hands at twenty past eleven, an x-facing halo;
  `top.gd _dial()`; no letters): the local-west one sits over the strip. The lift slot is edged
  with lighter stone strips (0.45 m, block and blade). Sky view now finds the hotel (strip + dial).
- DOOR (two majors + minors): ONE composition, the FAN-LIGHT: a half disc of lit glass (r 7 m) on
  the door's inner head, eleven bronze rays from a hot hub, a bronze rim, a small halo; the frame in
  two steps round door and fan; the hot transom is now seven lights between heavy bronze bars (real
  boxes); the glass behind the drums falls darker toward the transom (top_dim 0.5). The LOBBY SLOT is
  a narrow light (3.2 m) above the fan (265 .. 293) with bronze transoms every 5.5 m, bright low and
  dark high: no tall flat pane. Lamp standards are bronze with a stepped base and a three-step cap.
  The canopy soffit is COFFERED: 200 small lit squares on a 2.4 m grid between the corbels,
  hottest on the axis. The floor takes the coffers' light and a wedge along the axis to the deck's
  edge (`door.gd floor_srcs`). Six figures (two doormen at the leaves, a guest under the canopy).
- CANYON (major): hanger rods removed (and HANGER_* / hanger_y()); a stone collar round each pylon
  where the canopy bears on it; canopy corbels in three big steps (were four), deck brackets two
  6 m wide steps (were three 4 m); light edge strips (capped) on every step's front corner. The
  canopy soffit's spill and the court faces' spill are stronger (gain 1.3 / 1.5).
- Minors done now: wedge roof ribs 1.6 m wide, 2 m proud, every 18.4 m with a lighter top (were
  0.7 m every 9.2 m); arcade lights fall to dark under their heads (top_dim 0.75, head darker);
  VESPER warmer (LIT_HOT toward LIT 0.42) and its falloff on the cap stronger (0.95, reach 8);
  plain-number heights replaced (`rail_keep()` staff_y() + 28, `rail_keep_high()` door_y() + 14 ..
  34, nav.gd default 0); dead COLUMN_* constants and the stale comment removed; the room's ledge
  between blade face and glass closed on top (was an open back face seen from the roof view).

### Checks after the fix round
- Design scene `views.py --name r6 --inside-check` (27 views): all ok, 0 log errors/warnings; inside
  check 641 px (roof 639: the room ledge; arcade 1 / door 1: open tops of the new edge strips), all
  three fixed and re-checked (r7, roof/arcade/door/deck/top/balcony/entry): 0 magenta.
- Lit share: mid_front 2.04 % (casino 2.70 %), front_full 1.77 % (casino 1.26 %).
- City (`city.sh g4`, seven poses incl. the judge's front pose): ERROR lines 0 in all; hotel built in
  399 .. 441 ms (door 61-71, front 31-39, blade 34-54 ms).
- Letters: VESPER 11 m (cap), HOTEL VESPER 1.5 m; the dials carry no letters.
- HOLE TEST: not runnable for this scene: `tools/holes.py --scene hotel` fails (its CONFIGS map has no
  hotel entry and the fallback opens the folder: PermissionError); the scene's drift box is zero
  anyway. The inside check is the closed-shell proof. See REQUESTS.
- Sheet: C:/code/darkdeco/screenshots/citypass/street_hotel_03_gate.png.

### Still weak / minors for the polish pass
- From the canyon pose (L4 + 10, 150 m) the court under the canopy is still dim: the coffers are
  seen edge-on from there; the west canopy corbel's outer face reads as a dark slab.
- VESPER on the cap still reads pale in the fog (the casino's letters read hotter).
- The wedge ribs read from above / behind, not from the side poses (they are seen end-on there).
- Canopy fascia: still one plain band with the name and a lit lip (judge: a stepped fascia or a
  row of small lamps; one band).
- Sky balcony (628): lit, no rail, no colliders: derive its rails from lift_stop_rect(3) as
  l4_rails() does, three open sides, open at the lift door; colliders in nav.gd (pass 4 / 5).
- The lift module's call lamp sits 0.55 m beyond the slot edge; the new edge strips are 0.45 m:
  check against openworld/lift/ when the module is in this worktree.
- The low view is the untouched podium (pass 4).

### THE PROMENADE (unchanged)
- Deck outer edge: local d -72 = world d -33, walking surface y L4 (244); opening local x -7 .. 7 =
  world x -232 .. -218, rails end in heavy posts at local x +-7. The canopy front edge is also at
  world d -33 (underside 260); the pylons (with their new collars, 0.6 m wider each side) stand at
  local |x| 11.6 .. 15.6, outside the opening.

## REQUESTS (shared files)
- tools/holes.py: add `"hotel": "hotel/scene.gd"` (and the other street buildings) to CONFIGS, or
  let `--scene` take a folder name; today it cannot run for any of the six (not changed by me).

## Pass 5 (the public face brought to the casino's level), 2026-12-10
### What changed
- DOOR SCALE: the outer bays' door leaves are 4.2 m (`Plan.LEAF_H`; were 5.0 m), each with a lighter
  bronze push bar at 1.05 m (`PUSH_Y`); the revolving drums 3.6 m (`DRUM_H`, were 4.5); a heavy bronze
  head beam over leaves and drums at 4.2 m, so the walked door ends there and the glass above it
  (to the seven-light transom at 7.5 m) belongs to the portal. The local-east bay's outer leaf stands
  OPEN beside the doorman (figure at x 7.2).
- THE PORTAL (`door.gd _portal()`, `Plan.PORTAL_STEPS`): the court between the wings is now ONE giant
  portal from L4 to the cornice (96 m): two nested stepped frames above the canopy (|x| 21.5 / 19.5,
  front d -55 / -52, heads at 332 / 324) with light edge strips on their corners and head edges; the
  glass column rises through a notch in both heads. A thin lit bronze RIM round the outer arch (hot
  low, dimming toward the crown) with a 2.5 m warm falloff on the stone outside it. A soft warm air
  glow under the canopy over the court.
- LIGHT AT EYE HEIGHT: every door source's reach cut (door 38 -> 14 m, lamps 13 -> 8, canopy edge
  13 -> 8, pylon lanterns 16 -> 9, lobby 22 -> 10); the two 70 m "coffer" sources that washed the
  whole floor one even orange are removed; the floor takes a short axis wedge (9 m) and a pool at
  each lamp (7 m). A low WASH on the court's back wall and the wings' court faces (hottest at the foot,
  gone ~5 m up).
- COFFERS: only a warm path along the axis glows; the rest fall to dark bronze within ~8 m of the
  axis (from 40 m the whole grid read as rows of lit dots).
- CANYON: the corbels' OUTER faces and the canopy's ends take the wing arcade's warm spill and the
  canopy end's light (`front.gd _corbel_spill`); the fascia is STEPPED (a set-back second course with
  a lighter top edge, a lighter drip course under it), painted by the pylon lanterns near the pylons
  only (no lamp row).
- VESPER (cap): hotter (LIT_HOT toward LIT 0.12, was 0.42), its fall onto the cap stronger (1.3,
  reach 10, a finer grid) and one low wide glow behind the word. Still 11 m.
- FIGURES: painted floor shadows (a dark tapering strip away from the door) under all six; their key
  light was already turned into world space after install (`entry_people.gd _apply_keys`), checked in
  the city door frame: dark silhouettes, the rim on the door side.
- STONE: the sky-side lift stronger (`Plan.SKY_K` 0.30, was 0.22) and a steeper height ramp (cap
  +0.9, ground -0.4): planes that face different ways step in value, high stone lighter.
- SKY BALCONY (628): rails from `Plan.balcony_rails()` (derived from `lift_stop_rect(3)`: front end,
  outer edge, back end, ending in the lift surround's jambs / the face), drawn in `door.gd`, blocked in
  `nav.gd` (floor, rails, blade face, jambs).
- LIFT SLOT EDGES: the blade's 0.45 m edge strips now stop under the sky balcony's stop and resume
  above its surround (`blade.gd`), so the lift module's call lamp (0.44 .. 0.66 m beyond the slot edge,
  1.45 m above a stop: openworld/lift/lift.gd line 279) sits on plain stone. At L4 the block's strips
  already start at the surround's top (L4 + 9). The lift module is not installed for the hotel yet.

### Lore at the door (letters <= 1.2 m; nothing large)
- THE CAB RANK: a bronze post with a small lit plate TAXIS (0.5 m letters) at the deck's east side
  beside the car rectangle: visiting money arrives and leaves by car, at any hour.
- THE LUGGAGE CART: a brass porter's cart with three dark trunks by the open leaf and the doorman:
  guests who come to stay, with trunks (shipping heirs, envoys, film people).

### Letters (all, pass 5)
- VESPER, cap front (world north): 11 m (the one large name).
- HOTEL VESPER, canopy fascia front (world north): 1.5 m.
- TAXIS, cab-rank plate on the deck (faces the axis, world east): 0.5 m.
- Nothing else; the end dials carry no letters.

### Checks after pass 5
- Design scene `views.py --name p5c --inside-check` (27 views): 0 log errors/warnings; inside check 98 px
  (entry 23, down 75: the portal's corner strips and head edge lines left open at their ends), fixed
  (capped) and re-checked `p5d` (entry, down, door, deck, landing, balcony, top, roof): 0 magenta.
- Lit share: mid_front 2.06 % (casino 2.70 %), front_full 1.79 % (casino 1.26 %).
- Walk (`openworld/tools/walk_check.py --at=-225,246,39`, other five street buildings off):
  `routes/l4_walk.txt` (car rectangle -> door -> court -> deck -> the corbel's passage -> gallery ->
  the lift's door -> the gallery's end): WALK PASS, 13 waypoints, falls 0. Push tests (one run each;
  "stuck" = held, on_floor true): deck outer edge held at world d -33.7; gallery west leg held at
  local x -63.3; court front edge held at local d -57.3 (from the first combined run). Not run:
  `push_gallery_end.txt`, `push_court_front.txt` on their own; the sky balcony (the lift module is not
  installed for the hotel, so the walker cannot reach 628).
- Door leaf: 4.2 m in the code (`LEAF_H`); in the city door frame (p5e_door) the leaves stand about
  2.3 x the 1.8 m doorman beside them (~4.1 m).
- Light at eye height (city door frame p5f_door, `screenshots/hotel_work/hotel_light_samples.py`): floor
  2 / 6 / 12 / 20 m from the door #9d6f46 / #4b3b30 / #181f22 / #151d22 (before: #c88c54 / #9f7047 /
  #6d5038 / #5b4434); 30 m is behind the camera in this pose.
- Open world: ERROR lines 0 in all city frames; `hotel built in` 422 / 431 / 434 / 439 / 440 / 458 /
  470 / 475 ms over eight renders (p5e, p5f), median 440 ms (budget 1200; pass 3 fix round 399 .. 441).
  No light-subdivision rework this pass (well under budget).
- Sheet: C:/code/darkdeco/screenshots/citypass/street_hotel_05_face.png.

### Still weak (for pass 6)
- From the canyon pose the portal reads mainly as the thin lit arch rim; its stepped head is at the
  frame's top edge and the court under the canopy is only slightly warmer (soft glow). A canyon pose
  that sees the whole portal (L4 + 40 or more) would judge it fairly.
- Under the canopy from 40 m the coffers still read as a grid near the axis.
- Far, sky and side frames barely changed in pass 5: the world-east end (local west) is calm stone with
  the one lit strip; the stronger sky lift barely shows in fog. VESPER is seen edge-on from the far pose.
- The sky balcony's rails and colliders are built but untested by walking (no lift installed).
- Light samples on walls beyond ~15 m fall outside the door frame; the casino comparison is by screen
  position (its pose is not recorded), so its distances are estimates.

## Fix round 1 after the pass-5 gate, 2026-12-10
### Majors (checked in the city first, fixed at the cause)
- CANOPY END / CORBELS hotter than the court (major): `front.gd _corbel_spill` keeps only the wing
  arcade's spill (reach 7, strength 0.32, gain 0.8); the canopy end's own soffit strip no longer
  paints the end face. Canyon pixel at the canopy end #826148 -> #203038 (court #5c4c42 is now the
  warmest thing there besides the arcades). Frame `city/f7_canyon.png`.
- COFFERS = rows of lit dots (major): the coffers are unlit dark bronze relief; ONE LAYLIGHT (4 m wide,
  from the canopy's front to the court) in a bronze frame with two cross bars, dim toward the canyon,
  hot toward the door (`front.gd _coffers`, `_laylight_col`). `city/f5_door40.png`, `f5_door.png`.
- FLOOR dead beyond 10 m (two majors): FLOOR base #1c262b -> #243139 (slate, not near-black); the
  axis wedge is 12 m long (reach 11, 0.9 -> 0.22); a pool under each court lamp and each pylon lantern
  (reach 9-10, 1.5 m high, ~4-5 m pools); a weak wash from the laylight. Near the axis (x -1), city
  door pose: 2 / 6 / 12 / 20 m = #ce935e / #816148 / #4a3f39 / #21292f (before #c28853 / #674c38 /
  #1c2023 / #151e23). Off axis (x -4, the old sampler): #a0734e / #53443d / #252a2f / #1e282f.
- PORTAL does not read from the canyon (two majors): new `arch_srcs` (door.gd): a segment over the
  fan-light (reach 36) and a fall up each reveal's jamb from the canopy top (reach 40); every arch
  spill is split at the canopy's top: below it only the door's short-reach light (eye height stays
  local), above it the portal's light, gain 1.8. Canyon-high frame (`f4_canyonhi.png`): the arch's
  back plane over the canopy #1f2f36 -> #8f6849, slate by about the arch's middle. The two nested
  portal frames step in value (outer toward EDGE 0.22, inner toward DEEP 0.28, `portal_col`); from
  the canyon poses that step is still faint. From the BIBLE canyon pose (150 m, L4 + 10) the arch is
  warmer low (#23343c -> #635044) but it does NOT yet read as one big motif like the casino's: open.
- STONE AND SIDE FACES (two majors, partly): stone ramp steeper (`stone_lift` door 0.02, L6 0.5, cap
  1.3); the WEDGE's two triangular end faces darken toward their foot (`block.gd wedge_col`) and carry
  a lighter COPING line along the slope (the profile reads as a drawn line, `f6_side.png`); the slope
  itself ramps (`roof_col` 0.75 -> 0.18 DEEP). The WORLD-EAST blade end has ONE big form: a recessed
  panel in two steps (d -44.5 .. -31.2 / -43 .. -32.4, 0.8 / 2 m deep, head 6 m under the end clock)
  with lighter edge strips on its jambs, the end channel and its lit strip inside (`blade.gd EP_*`).
  NOT reached: the measured wall gradient in the canyon frame is unchanged (#2b3d45 at y 100, #2a3c44
  at y 300): the fog eats the ramp over that height; no extra edge strips on the base block.
- FAR SMEAR (major): `Plan.soffit_source()` reach 30 -> 12; `hole_col` warm only in the top 8 m under
  the room; the frame-pier spill 2 m wide and only the top 10 m; the lip's fall 6 m; the void haze
  smaller. Far frame on the blade below VESPER: #74655d / #685d58 -> #3c505a / #39505c (the warm lip at
  the top stays). `f7_far.png`.

### Minors
- Done: lobby slot one light with two transoms, no centre mullion; wing court-face wash clamped to
  8 m grids, reach 5.5 (the even warm band to the frame top is gone; a lamp's halo on the stone near
  it stays); TAXIS plate turned to face the axis approach (reads in `f5_door40.png`); luggage cart:
  dark leather trunks with a brass band, the frame a warm bronze (`rim_col`, `trunk_col`).
- Walked: `push_court_front.txt` on its own: held at world d -47.7 (rail line -47.3), on_floor true
  (the run reports "stuck" = held). `l4_walk.txt`: WALK PASS, 13 waypoints, falls 0.
- Open: VESPER pale edge-on from the far pose (judge: accept as fog or raise cap_src a little); the
  hanging slabs under deck and canopy (merge pylon feet into two brackets ending on one line); the
  sky balcony at 628 unwalked until the lift module is installed.

### Lore at the door (unchanged)
- THE CAB RANK (TAXIS, 0.5 m, now facing the approach): visiting money arrives and leaves by car.
- THE LUGGAGE CART: guests who come to stay, with trunks.

### Checks
- City: ERROR lines 0 in all 16 renders; `hotel built in` 430-560 ms, median 461 ms (budget 1200).
- Design scene `views.py --name fr1 --inside-check` (10 views incl. west_full, side600, door, deck,
  roof, top, balcony): 0 magenta, log errors/warnings 0.
- Lit share: mid_front 1.92 %, front_full 1.57 % (casino 2.70 / 1.26).
- Letters: VESPER 11 m (cap, world north), HOTEL VESPER 1.5 m (canopy fascia), TAXIS 0.5 m. Nothing else.
- Door leaf: 4.2 m in code (LEAF_H), push bar 1.05 m; in `f5_door.png` the leaf is ~125 px beside a
  ~55 px doorman (1.8 m): ~4.1 m.
- Sheet: C:/code/darkdeco/screenshots/citypass/street_hotel_05_gate.png.
