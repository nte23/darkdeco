# THE MONTFORT (scene `apartments`): working notes

Read `apartments/plan.gd` (DESIGN block and every shared number) first, then this file.
Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/apartments.md` (a proposal to the owner),
the row: `BIBLE.md` beside it. Style: `.agents/skills/darkdeco-style/SKILL.md`, `docs/BUILDING_GUIDE.md`.

## Pass 5 gate, fix round 2, 2026-12-10

Round 2 received the same findings list as round 1. The judges' frames (`judge5/`) date from before
commit 09ac1d9. I re-rendered every named view on today's state (worktree `screenshots/apartments_work/r6/`,
other five street buildings off) and checked each finding there. Already fixed by round 1 and confirmed
in r6: portal falloff (eye12), the canopy coffer field and its floor pool (door2, eye25), the step front
in the floor's value (eye12), dark glass with bars (canyon330, side), the lid fascia (head470), and the
trestle clear of the column with its lamp (door2). Changed in round 2:
- STONE: `Plan.stone_lift` now ramps the block's storey too: -0.34 just above L4, rising to -0.08 at L5.
  It was one flat value and now reads darker by the canopy. The tower's foot is a step darker
  (L6 0.1) and its head a step lighter (top 1.25). In the city fog the ramp still shows only as about
  10 levels in G (head470: 58 at the foot to 73 up the core).
- THE STAIR-HALL GLASS COLUMN (front.gd `sheen_col`): before this round it was dark glass with 6 light
  bars, which read as a ladder from the cross street. It is now unlit glass with a cool sky sheen (dark
  foot, pale-teal head) in three lights with near-DEEP bars (`Parts.dark_glass_bars`).
Rejected or left:
- Figure shadows on the threshold step: the figures stand in front of the step and their shadows point
  away from the doorway, so no shadow can fall on the step. Rejected on geometry.
- Canyon door pose and B1 behind the lid: REQUESTS 3 and 4 (the session lead's), unchanged.
- The two belvedere bays against 14B: kept. 14B is 211,167,105, the bays 96,81,73.
- The generated needle above the lid: not this building's.
Checks (r6): design views 22/22, log errors 0, inside check 0 magenta. Lit share is 0.11 % mid_front
and 0.05 % front_full. City build times from 21 renders were 515-660 ms (median ~547 ms). Door leaves
are 4.2 m in code and ~3.95 m visible in eye12 (332 px; scale taken from the 1.8 m figure at 7.4 m:
245 px). Letters: THE MONTFORT 1.6 m and POLICE 0.4 m. landing.txt: WALK PASS, 19 waypoints,
falls 0. push_east_clear: held at local x 55.72 against the parapet at 56 (that run's log showed 6
script errors from opera/, not this folder). Light samples: wall (door2, from the jamb) 2/6/12/20/30 m
= 108,77,52 | 26,32,36 | 63,53,47 (east lantern) | 25,38,44 | 24,37,42. Floor on the axis (eye25)
2/6/12/20 m = 99,66,41 | 65,47,35 | 132,92,55 (canopy pool) | 58,44,33; 30 m is past the parapet.
Casino tower_door: lit pier 117,87,66, reveals 9-17, floor 95-124 R.

## Pass 5 gate, fix round 1, 2026-12-10

Two judges, the building in the city beside the casino and THE COURIER. Each finding checked in my own
city frame first (worktree `screenshots/apartments_work/r5/`, other five street buildings off; the
judges' frames are in `screenshots/apartments_work/judge5/`). What changed:
- THE DOOR PLACE AT EYE HEIGHT (major, both judges): the portal stone never took the door's light.
  `Parts.src_portal`: two short vertical sources just in front of the leaves' jambs (r 8, s 1.5), laid
  as additive spill grids (front.gd `_portal_spill`) on the hole's back wall either side of the bronze
  surround and on the three reveals' fronts and inner sides: hot at the jamb, slate within ~5 m. The
  bronze takes a weak copy (`src_portal_soft`). The door's side lights are glass in the doorway's
  falloff (warm at the leaves' edge, dark glass at the outer edge) with a mullion and two transoms.
- THE CANOPY AND THE LANDING (major): the coffers are a 12 x 3 grid, every cell a light, in a falloff
  from the door's axis (hot on the axis, dark-warm at the ends); a painted FLOOR POOL under them
  (`Parts.src_pool`, two low segments from the axis outward, s 1.1 falling to 0.3, used by terrace_col
  only, so it really ends) and a 3-4 m pool under each wall lantern (s 1.6, r 5). Beyond the canopy the
  terrace stays slate.
- THE THRESHOLD STEP (minor): eight pieces, its top the floor's value, its front the floor's value a
  half step darker (`Parts.step_col`); no longer a cool teal slab.
- DIM GLASS (major): every "low warm depth" pane is now dark glass with bars (`Parts.dark_glass`): the
  stair column, the glass column over the door, the L2/L4/14B gallery doorways (under their lit
  transoms); the oriel 0/4 panes and the wings' two dim stretches are gone. Warm on the front now: 14B,
  the fan, the leaves, the lanterns, the canopy, the transoms. The garden light on the belvedere's side
  walls and on the posts' straight sides is down to ~1/3 (the dull warm block in the side bay).
- STONE AND SIDE FACES (major, both judges, item 9): `Plan.stone_lift` steeper over the tower (L5
  -0.1, L6 0.2, L7 0.55, L8 1.0, top 1.15); faces turned away from the front step toward DEEP
  (`Plan.TURN_DARK`: east 0.16, west 0.24, north 0.3); oriel fronts lightest (PIER + a touch of EDGE),
  cants 0.2 to DEEP, straight sides 0.35; edge strips wider and lighter (`Parts.EDGE_W` 1.3, mix 0.52)
  and a 0.55 m lit EDGE strip down both front arrises of every oriel (tower.gd `_arrises`, on up the
  three posts in crown.gd); the east face's one big form: the east oriel a step lighter than its face
  (`east_oriel_col`) with a lit edge on both arrises.
- THE HEAD (major): the lid's fascia in a lighter fog-edge stone (crown.gd `lid_col`), so the blunt lid
  line separates from B1 behind it; the band glow 0.09 -> 0.11. 14B stays the one bright window.
- LORE (minor): the POLICE trestle moved to x 27.6 (clear of the east canopy column's line from the
  cross street) and carries a small dim warm lamp with a halo on its top bar.
- CODE (minor): nav.gd `var Y := 0.0` (set from Plan.entry_y() in `_l4`).

Checks (2026-12-10, this round): design views 22/22, log errors 0, inside check 0 magenta (all 22 views);
city frames 0 errors; lit share 0.11 % mid_front / 0.05 % front_full (casino 2.70 / 1.26); open-world
build 509, 539, 549, 578 ms (median ~544 ms, was ~480; the spill grids and the finer coffers); door
leaves 4.2 m in code, ~4.0 m visible in the city eye12 frame (scaled by the 1.8 m figure 3.5 m in front);
letters: THE MONTFORT 1.6 m (canopy fascia, the only name), POLICE 0.4 m (trestle). WALK: landing.txt
WALK PASS, 19 waypoints, falls 0; new east-end push test `routes/push_east_clear.txt` from
-320,244,-210 (clear of the planter): held at x -319.28 (local 55.72, parapet 56), on the floor.
Light samples (city): wall in door2 at 2/6/12/20/30 m from the jamb 126,89,57 | 27,33,37 | 20,30,34 |
61,55,51 (east lantern's spill) | 28,42,48; floor on the axis in eye25 at 2/6/12 m 145,98,55 | 89,61,38 |
87,61,41 (under the canopy pool); 20 and 30 m are past the parapet. Casino door frame: lit piers
115-129 R, floor 94-111 R, dark reveals 12-27.
Stone in the city (head470, G channel down the oriel corner strip): 101 at the head to 92 at the foot
(was 78 to 76); the fog compresses the ramp, the edge strips carry most of the read.

Minors written down, not done (public face):
- Shadows of the figures on the threshold step (the floor shadows stop under the step).
- The two lit belvedere bays against 14B (judge: optional): kept, the head needs them as its lantern
  (the other judge asked for a little more glow); 14B stays far brighter (211,167,105 vs 96,81,73).
- The generated needle spire above and behind the lid in the side and far views: not this building's.
- The glass column's transoms read a little like a ladder from the cross street (bars at 0.26 EDGE).

## Pass 5 of 6: the public face, 2026-12-10

What changed (frames `screenshots/apartments_work/p5/`, city frames with the other five switched off):
- DOOR SCALE: the leaves stay `Plan.DOOR_LEAF_H` 4.2 m (push bars at 1.0-1.12 m) under the bronze fan in
  the 14 m portal. Measured in the city door frame (`f_eye20.png`, camera 20 m from the door, 1.7 m up):
  the visible leaf (step top to transom bar) is 201 px at 19.65 m = 3.95 m (4.2 m opening less the 0.2 m
  gap and the 0.05 m head); the figure beside it at 15.4 m is 117 px = 1.80 m.
- NOT BOURSE'S OR ESTREL'S DOOR: the two lantern POSTS are gone. Two bronze WALL LANTERNS hang on the
  portal's jambs (block front just outside the hole, `Plan.LAMPS` x +-16.6, `LAMP_H` 4.4: back plate,
  bracket, lantern 0.9 x 1.5, stepped cap, halo 1.9 m) with their own point sources (reach 7). The canopy's
  soffit light is soft (`Parts.src_canopy` 0.22, reach 5) and its four lit coffers are LIT, not LIT_HOT.
  The DOORMAN now stands at the door (`door_people.gd` FIGURES[0]) by his LECTERN; the lantern posts'
  colliders went with them (nav.gd).
- LIGHT AT EYE HEIGHT: `Parts.src_door` reach 13 -> 5 (intensity 1.2 -> 1.5): the floor is hot at the
  threshold and slate within ~10 m; the hole's reveal walls no longer warm out to the mouth. Samples
  (sRGB, city door frame, floor on the axis): BEFORE 2.5 m 152,102,55 | 6 m 129,87,48 | 12 m 80,55,37 |
  16.6 m 58,42,33; AFTER 143,96,53 | 76,54,36 | 24,23,24 | 16,20,23. Reveal side walls ~7 m from the door:
  before 96,75,54 / 116,84,57, after 58,52,47 / 67,55,47.
- THE ONE WINDOW is THE light: the stair column (tower.gd) 0.25 -> a low warm depth (LIT.lerp(DEEP, 0.55),
  0.16); the oriel 0 and 4 panes, the west wing's lit run and the glass column over the door likewise
  darkened (LIT.lerp(DEEP, ...)); in the canyon frame over B3 (`f_canyon.png`) 14B is now the only bright
  light on the tower.
- MINORS done: the east wing's lit run (the warm patch right of the canopy end) moved up 20 m, dim and
  tight; the hole's reveal walls fall off (src_door); the crown's band glow is front-only (b.glow, no
  crossed side plane); the L2 gallery doorway (and every gallery doorway): dim glass under a bronze bar, a
  LIT TRANSOM, jambs and head in edge stone (spine.gd `_doorway`). NOT done: shadows on the threshold step;
  the dim warm block in the crown's side bay from the east is still there (it is the garden-lit inner wall
  seen through the 10 m open bay, not the halo).
- LORE (letters at most 0.4 m): the doorman's LECTERN with the callers' book (a warm page on a bronze
  stand): callers are announced at THE MONTFORT, so the doorman knows who went up to 14B that night.
  A POLICE trestle against the block front beside the passage to the lift (POLICE, 0.4 m, dim): the police
  are in the house tonight, at the lift the murderer took.
- FIGURES: the building is installed unturned (front south, local = world), so the rig's key direction
  needs no world turn (the club's bug does not apply); in the door frame the figures are dark with the
  rim toward the doorway.
- WALK (`apartments/routes/landing.txt`, start on the pad's car rectangle): pad -> the door's threshold ->
  back -> the lift passage -> the L4 gallery -> the lift door -> back -> along the terrace to both ends:
  WALK PASS, 19 waypoints, falls 0 (one waypoint added to pass the canopy column at x 9). Push tests, one
  run each (`routes/push_*.txt`; the walker stops "stuck" = held): gallery east held at x 39.5 (rail 40),
  gallery north at d -16.5 (rail -16), terrace south at d -55.7 (parapet -56), west end x -55.7, east end
  x 55.7, all on the floor.
- LETTERS: THE MONTFORT 1.6 m on the canopy's front fascia (the only name); POLICE 0.4 m on the trestle.
- Build time in the open world (`[buildings] apartments`, six renders of this state): 659, 484, 410, 437,
  413, 433 ms, median 435 ms (budget 1.2 s; no subdivision work needed).

- Checks (2026-12-10): design views 22/22 ok, log errors 0; full inside check 3 magenta px in door_close
  (the lectern's top was open), fixed, re-run on door_close, landing, pad_walk, entry_l4, lift_door: 0
  (the other 16 views were 0 in the full run); lit share 0.10 % mid_front / 0.05 % front_full (casino
  2.70 / 1.26; was 0.36 / 0.10): far under the casino by design (one lit window); build 435 ms median.

Still weak after pass 5:
- Stone and side faces (item 9) not reworked: next to the casino and THE COURIER the tower's faces lack the
  broad lit verticals and the fluted planes; the east face reads as one flat slate plane with the spine.
- From the far east pose a generated needle spire stands right behind the lid (not mine; another branch
  blunts the generated tops). The over-B3 head pose shows B1 standing behind the lid.
- The terrace in front of the canopy is now dark at eye height: the door reads, the landing does not glow.

## Fix round after the public-face gate (pass 3 of 6), 2026-12-10

What changed (findings of the two gate judges, checked against my own city frames first):
- THE DOOR at human scale (front.gd `_door`, `_fan`): bronze leaves `Plan.DOOR_LEAF_H` 4.2 (were
  13.5), slits 2.3 m, a push bar each; the side lights door high (3.6 m, were 12). The 14 m portal
  keeps its surround (now a stepped bronze crest instead of the 3.2 m lit transom over the head);
  the ~9 m above the leaves is a dark bronze FAN: a lit half-disc hub on the transom bar, seven
  cells (three lit), rays to an arc, a grille of three bars to a stepped head band with two small
  lights. The lobby light (Parts.src_door) now comes from the leaves' doorway only.
- THE DOOR PLACE: the broad mouth wash source is gone, the canopy's area source is small and weak,
  so the floor is warmest at the threshold and falls off toward the hole's mouth; the hole's floor
  grid is finer (20 x 9). Canopy underside COFFERED (front.gd `_coffers`: bronze rib grid 8 x 2,
  the four cells over the way to the door lit; the two long lit strips are gone). Painted floor
  SHADOWS for the four figures (front.gd `_shadows`, from actors/door_people.gd FIGURES, away from
  the nearest of the doorway and the lanterns). Canopy columns moved to x +-23.2 (the slab ends on
  them); the block-front spill stops at |x| 23.
- THE ROOF: `ROOF_FALL` 0 (level), `ATTIC_IN_SIDE` 0 (vertical attic ends); front and back keep the
  80 deg lean. The roof is filled (block.gd `_roof_gear`): four glazed MONITOR ridges (7 wide, 6.5
  high, N-S, two on each side strip), a PLANT HOUSE behind the tower (34 x 22 x 11, four louvres),
  two big WATER TANKS between the stacks, the chimney stacks bigger (14 x 10, 24 m).
- THE HEAD: `LID_OVER` 4.5 (was 2): the lid clearly overhangs; four blunt clipped TREE masses in
  the two open bays (crown.gd `_trees`) stand dark against the soffit; the garden and soffit
  sources halved, the band halo 18 m at 0.09 (was 26 m at 0.2).
- THE ORIELS 8 m proud of the core (`ORIEL_OUT` 6, was 4); the stone between them 0.9 to DEEP.
- THE ONE WINDOW: its 12 m crossed halo replaced by a 4.2 m front-facing glow (no side plane, so
  it never sticks out past the tower from the east), and a narrow LIT slit on oriel 3's east cant
  (tower.gd `_cant_slit`).
- THE EAST FACE (spine.gd): the lift door's lit bronze surround at EVERY stop above L1 (L2, L4,
  14B, L8); each gallery doorway framed in bronze, glazed with bars (lit_pane, dim, with falloff)
  and spilling on its arm; the machine head rises `HEAD_UP` 7 m more and carries the lift's FLOOR
  DIAL (`DIAL_R` 3.6: warm disc, bronze ring, quarter ticks, one hand at 14B, small halo).
- City poses re-picked (VIEWS_apartments.md, "gate 4 poses"): far `0,450,-290,268,-4`, sky
  `-10,420,-295,264,-20` (the generated needle spire no longer stands on the lid, it is beside
  it), side `-195,480,-215,270,-24` (the whole head with the dial against the sky; a thin far
  needle still shows above the lid's middle from there).

Minors for the polish pass (not done now):
- The canopy's east end: a warm falloff patch high on the block front right of the canopy (the
  east wing reveal's lit pane, whose glass is above the frame in door2): reduce its spread or
  move that lit stretch.
- The doorway reveal walls inside the hole are warmly lit all the way out (door_col with
  src_door): could fall off faster toward the mouth.
- The garden's side open bay still shows as a dim warm block from the east (93,84,80 in far).
- The lift cab: openworld/lift/lift.gd (shared) draws it once the lift is installed; not done.
- The figures' shadows are on the floor only (no shadow on the step).
- The L2 gallery doorway (city `low`) still reads as a plain lit square: its bronze frame is dark on
  dark; dim it further or give it a lit head.
- Checks (2026-12-10, gate-4 round): design views 21/21, log errors 0; inside check 0 magenta (21
  views); lit share 0.36 % mid_front / 0.10 % front_full (casino 2.70 / 1.26); open-world build
  429-447 ms; tallest letter 1.6 m. Frames `screenshots/apartments_work/gate4/`, sheet
  `C:/code/darkdeco/screenshots/citypass/street_apartments_03_gate.png`. South 300 / 600 m (design
  scene, fog on): a broad block, a level cornice, a dark attic band with vertical ends, the tower
  sheer out of it, the lid with two warm bays: no pyramid, no hip from the front.
- .uid files: none are created by the hidden renders (as tower/ and press/); commit them when the
  editor makes them.

## State after pass 3 (the rich door, the landing, the name), 2026-12-10

- THE DOOR (front.gd `_door`): at the back of the 30 x 66 hole (d -33): a doorway 6 x 14 full of
  the lobby's light, two dark bronze LEAVES just parted (0.6 m lit gap, a lit glass slit in each), a
  bronze surround (jambs 1.2, head 1.2) with a lit transom (3.2 m) and a top bar, two dim side
  lights (1.6 wide), a stone threshold step 0.3. Over it the stair hall: TWO tall dim glass strips
  (Plan.GLASS_COL 2.4 x 34, at x +-2.8, 6 transoms, intensity 0.38) on a bronze sill band. (First
  try was one 14 x 34 three-light window: it read as a giant lit grid, replaced.) The door, the
  surround and the glass moved from block.gd to front.gd.
- THE CANOPY: carried on FOUR bronze columns (x -22, -9, 9, 22 at d -51.2; plinths, capitals), a
  bronze lip under the fascia, the underside dark-warm with two long lit strips (d -49, -45).
  THE MONTFORT 1.6 m on its front fascia: the only letters (tallest letter 1.6 m).
- THE LANDING: lamp pair at the hole's mouth (x +-13, d -44.6: plinth, post, lantern 1.2 x 1.9 at
  L4 + 6.6, cap, small halo, Paint point sources lighting floor, stone, figures); the pad marked by
  a thin line and four flush amber corner lamps (the pad stays clear); the doorman's box (x -20,
  one dim pane); the parked car (plaza/car.gd, variant 1, crooked, lamps off) at x -36; two square
  planters with blunt clipped masses (x -50.5 and 51). Stone PARAPET 1.2 m on the south edge and
  both ends, just outside the floor (x +-56..56.8, d -56.8), joined at the corners, each end running
  into the block's corner pylon. No opening: the pad is reached from the air.
- THE WAY TO THE LIFT (new): a LIFT PASSAGE (Plan.PASS, 6 x 8, 9 high) cut through the east wing's
  foot (block.gd `_cut_box`) from the terrace just north of the pad into the lift court's L4
  gallery; dim lit strip on its ceiling and its spill (spine.gd `_passage_light`). The L4 gallery's
  bronze RAIL on its two open edges (east over the court, north), joined at the corner, ends on the
  court's south wall and on the spine's face (Plan.gallery_rails()).
- THE LIFT'S DOOR at L4 (spine.gd `_surround(y)`): bronze jambs and head 0.6-0.7 proud of the
  spine's east face round the slot's mouth (d -24..-16), lit inner edges, a lit dial plate on the
  head, small halo, spill on the gallery floor and the spine's face either side. Nothing inside the
  slot: openworld/lift/lift.gd draws the gates, call lamp and cab there in pass 4.
- NAV (regions/nav.gd, new, listed in scene.gd): floors (terrace, hole, passage, L4 gallery front
  slab and arm) and blockers (parapet, block front and pylons, hole sides, reveals, door, passage
  sides, court wall, arm's lobby door, spine face incl. the slot's mouth, gallery rails, columns,
  lamps, box, car, planters). The building has no other colliders. `--nav-show` draws them.
  Note: `Plan.gallery_rects()[0]` is the L2 gallery, not L4: use `Plan.gallery_at(y)`.
- FIGURES (actors/door_people.gd, new, listed in scene.gd ACTORS): four from the rig (doorman by his
  box, one leaving, one going in at the threshold, the chauffeur by the car), each rim-lit from the
  nearest of the doorway and the lanterns. None behind glass.
- New design views: `door_close`, `pad_walk`, `lift_door`. A better city door pose (from the cross
  street, 32 m, sees the canopy and the name): `-375,249,-181,0,-4` ("door2").

- Checks (2026-12-10): design views ok, log errors 0; inside check 0 magenta (9 views incl. the
  door place); lit share 0.58 % mid_front / 0.24 % front_full (casino 2.70 / 1.26); open-world build
  370-430 ms (`[buildings] apartments`, front 27-36 ms, nav 0-1 ms); tallest letter 1.6 m. City
  frames `screenshots/apartments_work/city/p3f_*.png`; sheet
  `C:/code/darkdeco/screenshots/citypass/street_apartments_03_door.png`. City pose for the L4 lift
  door from the B|C side canyon: `-300,250,-232,262,2` ("gallery").

### Still weak after pass 3
- In the city the door can be seen only from the cross street and the terrace; B3 still hides it
  from everywhere else (REQUESTS 1). From the far, sky and side poses pass 3 does not show at all.
- The floor under the canopy is a broad warm pool (canopy + strips + lobby); toned down once, still
  the brightest floor of the row near the door.
- The planters' clipped masses read as plain dark boxes; the car is small at canopy scale.
- The colliders were not walked (no walk test with the detective); the passage + gallery route,
  the 0.3 m threshold step (no collider of its own) and the speeder landing on the pad are untried.
- Lift: the L4 surround only; the slot is open and blocked by a collider until pass 4 installs the lift.

## State after pass 2 (body, side faces, top), 2026-12-10

- PARTS (one file each, listed in `scene.gd` REGIONS; shared helpers, colours and light sources in
  `apartments/parts.gd`, `var k = Parts.new(b)`): `base` (ground..L4), `block` (L4..attic, with the
  cornice, attic, roof and chimneys), `tower` (L5..L8), `spine` (the lift, L1..L8 + 14, crosses
  every seam), `crown` (L8..lid + tank house), `front` (canopy and the small name). `massing.gd`
  is gone. Seams and keep-outs: the PARTS block in `plan.gd`.
- THE ROOF RISK, fixed: the mansard shoulders and hip are gone. The block ends in ONE LEVEL cornice
  (320); on it a dark slate ATTIC (`ATTIC_H` 26, front and back lean 4.5 m = 80 deg, the ends 2 m =
  86 deg), level along the front at `attic_top()` 346; its roof falls 14 m to the north
  (`Plan.roof_y()`, 9 deg: a pitched roof from the air, invisible from the street); two chimney
  stacks (12 x 8, 16 m) at the back corners. The tower rises sheer. From the south at 300 m and
  600 m (design scene with `--tw-fog=1`, frames `screenshots/apartments_work/city/design_s300/600.png`)
  it reads as a broad block with a dark level attic band and a slim sheer tower. It CANNOT be seen
  from the south in the open world (B3 is an 843 m tower right in front of it).
- Body: block front = the door's hole (now lit again: the front layer's hole had a back face that
  closed it) framed by ONE tall deep reveal per wing (10 x 50, 3 deep, two dark runs, one lit
  stretch each side). West: one canted BAY (30 wide, 3 proud) on the block, the SERVANTS' STAIR
  (two proud piers, a channel with a stack of tall slots, one dim) on the tower. East: the spine,
  a dark run south of it and ONE canted EAST ORIEL (8 wide, 4 proud, attic..L8) north of it, lit at
  14B's floor (the corridor): not THE QUORUM's single slot. North: the light well from the attic up,
  a run either side, one stretch dim. Oriels: one dark glass run each, stone transoms at L6 and L7,
  a slit on each cant. Trunk buttresses toned down (`Parts.trunk_pier_col`).
- Light: the one window (oriel 3, L7 + 12, hot, shade a quarter down, halo, falloff overlay) is the
  tower's light; the stair column is now DIM and short (L5 + 14 .. L5 + 50, 0.25); two dim panes
  (oriels 0, 4). Lit share 0.54 % mid_front, 0.28 % front_full (casino 2.70 / 1.26): well under,
  as the brief wants. `lit_pane()` in parts.gd = press-style lit window with its overlay falloff.
- Crown: tank house now rises through the lid (10 m, cap, edges); a low glazed ROOF LANTERN
  (24 x 12 x 4, dim warm glass, mullions) on the lid's front half; the spine's machine head capped.
- Letters: THE MONTFORT, 1.6 m, on the canopy's front fascia only (was MONTFORT 8 m on top of it).
  Tallest letter of the building: 1.6 m.
- Checks (2026-12-10): design views 19/19 ok, log errors 0; inside check 0 magenta (12 views; the
  last 6 px were the side/back piers' open tops sticking 0.5 m out past the cornice, pass-1 bug,
  fixed); open-world build 250-310 ms (`[buildings] apartments`).
- City views: `C:/code/darkdeco/screenshots/citypass/_data/street/VIEWS_apartments.md` (six poses,
  with why the brief's view places do not exist). Frames: `screenshots/apartments_work/city/`
  `before_canyon.png` + `before2_*.png` (pass-1 massing) and `final_*.png` (pass 2).

### Still weak after pass 2 (for the judges and the next passes)
- In the city the building is barely visible: B3 (843) in front, B1 (832) behind, A2 (680) west.
  The pass-2 changes hardly show in the six city frames (before and after look alike). See REQUESTS.
- The tower's faces are still plain next to the casino and THE COURIER (no setbacks on the tower,
  little relief); the east face (the face the city actually sees) needs pass 4's lit stops.
- From high behind (`back_high`) the attic roof falling north is a broad dark plane whose outline
  converges in perspective; it reads as a roof, but a judge may see a low hip. If so: make the roof
  level and fill it (e.g. more stacks or a low skylight row) instead of pitching it.
- The door view (city) shows the lit door and the hole's reveals only; door, canopy columns,
  furniture, rails are pass 3.

## REQUESTS (shared files; not changed by me)
1. `openworld/plan.gd` `LAYER_CAPS`: cap B3 (the lot in front of THE MONTFORT across the cross
   street, now a stepped tower to 843 m) to about L4, as done round D3 and F3. The brief and the
   BIBLE assume B3 is low ("seen over B3 from the main canyon"); today the front and the one window
   are hidden from every place a player stands. Possibly also A2 (680) for the west.
   STILL OPEN at the public-face gate (both judges: blocker for the session lead). Until it is done
   the front, the door and the one window can be seen only from the cross street.
3. (pass-5 gate) The canyon flying views over B3: B3's cut crown still covers the canopy and the door from
   `-375,330,40,0,-14`; lower (`-375,290,40,0,-6`) is worse (the crown fills more of the frame) and
   close over B3's north edge (`-375,290,-150,0,4`) shows only the block front above the canopy. The
   public face reads from the cross street (`door2`) and the terrace only. For the session lead: lower
   B3's crown at its north edge, or pick the canyon door pose in the cross street itself.
4. (pass-5 gate) B1's generated tower stands right behind the lid in the over-B3 head view
   (`-375,470,40,0,-14`); the lid now has a lighter fascia that separates it, but open sky behind the
   lid needs B1 lower than THE MONTFORT's lid (597 + 10) or a head pose a few degrees off axis.
2. The generated tower WEST of B2 (behind it from the east) carries a needle spire that stood on
   THE MONTFORT's lid in the far and sky views (re-picked poses avoid it). If the lot's generator
   can cap or strip that spire, the head stands clean against the sky from every eastern view.

## State after pass 1 (plan and massing)

- Everything is in ONE region, `regions/massing.gd`, with one marked section per part
  (BASE / BLOCK / TOWER / CROWN / FRONT) and its helpers at the bottom (`box`, `box_hole_s`,
  `box_hole_w`, `prism`, `frustum`, `_floor`, `_lit_quad_s`, `_glass_s`, `_halo`, the shadow
  sheets). Build time in the design scene: about 0.2 s (log line `[world] built region massing`).
- Views: `python apartments/tools/views.py --name X` renders 17 views, including one per place:
  `entry_l4`, `landing`, `l2_door`, `garage`, `lift_east`, `gallery` (the L4 lift landing),
  `murder`, and `back_high` (the mansard's hip from the air). The size constants at the top
  of `tools/views.py` must follow `plan.gd`.
- Frames: `screenshots/apartments_work/views/m2_*.png` (worktree; the FIX ROUND frames. The
  first round's final frames were m5_*, older m1..m4 are superseded). Posted sheet:
  `C:/code/darkdeco/screenshots/citypass/street_apartments_01_massing.png`.

## Decisions taken in pass 1 (where the brief was open or contradicted itself)

1. **(fix round) A slim tower of ONE width, +-24 (48 m) from L5 to L8**, against the block's 112 m.
   The earlier tower A (+-35) / B (+-30) read as one long prism (judges). Five oriels 7 m wide on a
   9.5 m pitch (x 0, +-9.5, +-19), with 1.5 m corner piers. The stone between them is painted near
   DEEP (`core_col`), so the oriels are the strongest verticals.
2. **Oriels start at L5 + 4 (on the block's cornice), not L4 + 20.** The 30 x 66 door frame at L4
   would collide with the oriels' feet. The L4..L5 plinth is now one continuous storey 112 wide
   (block and tower front flush at d -42) holding the door; the oriels spring from the cornice. The
   "lit glass stair column" is the centre oriel's glass from L5 + 12 to L6 - 4.
3. **The tower starts at L5** (inside the block below it). Only a modelling detail.
4. **The lift: a LIFT COURT** cut into the east side, x 30..56, d -34..-6, open from L1 to the sky
   through base, block, cornice and the mansard's east shoulder. On its back wall a SPINE (x 24..32,
   against the tower's east wall, d -28..-12) runs from L1 to L8 + 14 and carries the dark SLOT
   (x 28..32, d -24..-16, `Plan.lift_slot()`, up to `Plan.slot_top()`). The slot is cut cleanly out
   of the base, block and cornice (each is split at the slot's back x 28), so it is really 4 m deep
   from L1 up. Stops: L1 (the court floor, a slab at L1), L2, L4, L7 + 12, L8. Each stop above L1 has
   a LANDING GALLERY (`Plan.gallery_rects()`): 8 x 18 in front of the slot (x 32..40, d -34..-16) and
   an arm along the court's south wall to a doorway: at x 30 (the court's back wall) at L2 and L4,
   and at x 24 (the tower's east wall) at 14B. At L8 the arm meets the garden's open side bay, where
   a gate in the parapet goes (later). `Plan.lift_spec()` gives the spec for
   `openworld/lift/lift.gd`. Its stand points are at x 35, in front of the slot, on the galleries.
5. **(fix round) The crown is a BELVEDERE, not a pergola.** The thin posts, lintels and beams read
   as scaffolding (judges). Now oriels 0, 2 and 4 run on above the parapet at full width as three
   posts, with two 12 m open bays between them. Oriels 1 and 3 end at the parapet. The posts carry ONE
   flat LID slab, 6 thick, overhanging 2 m all round (`lid_y0()` 591, `top_y()` 597). The open band is
   20 m tall. The back wall and the sides are closed, except a 10 m open front bay on each side, so
   the lantern lights the FRONT only. Its warm soffit is a gridded quad lit by the garden source
   (`soffit_col`), with a crossed halo in the band. The tank house (16 x 14) stands against the back
   wall up to the lid.
6. **Canopy 48 x 10 (not 8 x 30)** so MONTFORT in 8 m letters fits on its front edge; the landing
   pad 16 x 10 is EAST of the canopy (centre x 36, d -56..-46), so a car descends clear of the canopy.
7. **Side canyon limits (30 m):** the L2 ledge reaches 8 m, the garage apron 8 m (BIBLE: at most 8 m
   into a side canyon), not the brief's 12.
8. **(SUPERSEDED in pass 2 by the level attic, see above) The mansard was the silhouette's step: ONE steep pitch, 72 m high** (from the cornice top
   320 up to `mansard_top()` 392), running from the eaves (x +-57.5) up against the tower's flanks
   (x +-24), about 65 deg. Its fronts are VERTICAL at d -40 (`MANSARD_FRONT`, the core plane), so
   no slate shows between the oriels. Two dark trapezoid shoulders face the street, with the
   cornice's 3.5 m ledge in front. Behind the tower a HIP: its ridge IS the tower's back wall at 392,
   north slope about 51 deg, side slopes in the same planes as the shoulders. No flat top anywhere,
   no steps, no teeth, so not the rejected pyramid. All pieces are slices of the same planes
   (`frustum` with a zero-width top). The east shoulder is cut by the court; the court's back wall
   above the cornice rises steeply (6 m run) to the tower beside the spine. The light well on the
   tower's back starts above the hip (392).
9. **Stone:** `Plan.stone_col` leans toward the city teal with height (0.05 + 0.10 k) on top of the
   shared gradient, which tops out at 0.8. Fix round: the top of the tower measures #334751 in
   front_full, against the casino's #344852 (it was #415762, chalky). The oriel fronts are plain PIER
   (the extra lightening is gone).
11. **(fix round) The MONTFORT letters stand free on the canopy.** A thin DEEP board (0.4 m)
    behind them closes the open backs of press/letters.gd's extrusions. It was magenta in the inside
    check from the court.
12. Named numbers: `GARAGE_STRIP_X` (-40), `L2_REVEAL` (3), `MANSARD_FRONT`, `GALLERY_*`,
    `LIFT_CAB`, `POST_ORIELS`, `OPEN_H`, `LID_H`, `LID_OVER`, `SIDE_OPEN_D`, `WALL_T`.
10. Side piers: the base's west face has two piers (d +-34, the garage between), the east one
    (d +30, the court is its composition), the back two (x +-14); they run L1..L5 unbroken. The
    front piers (x +-14) stop under the terrace fascia.

## Open points (for the owner or a later pass)

- The belvedere's glow is small at 600 m: two warm squares under the lid. Pass 5 may raise the
  soffit's gain or the halo (`_crown`, intensity 0.2), but must NOT light it all round.
- The east face: the court notch, the spine with the machine head beside the lid, and the
  galleries. The judges warned it could look like THE QUORUM's single dark slot. Pass 4 must give
  the five stops lit surrounds and keep the galleries' slabs visible as horizontal punctuation.
- Minor: the trunk's buttress piers are about as strong as the oriels in front_full. Keep their
  contrast LOW in later passes (no lighter edges on the trunk).
- The `up` view (from L2 up the front) shows only the plain base wall. Re-aim it in pass 2.
- Lot B2 (world centre x -375, d 255 per the brief) and the canyon widths round it: not checked
  in the open world.
- KEEP-OUTS for pass 3 (also in the DESIGN block): `pad_rect()` stays clear (x 28..44, d -56..-46).
  Keep a clear route 6 m wide from the door (x +-15) east along d -50..-44 to the pad. Canopy
  columns only at |x| <= 24 and d -52..-42.

## What each later pass must do

**Pass 2: body and side faces (done, see the top of this file).** Split `massing.gd` into `base.gd`, `block.gd`, `tower.gd`,
`crown.gd`, `front.gd`, and later `nav.gd` (see PARTS in plan.gd: floors and colliders for the terrace,
the ledge, the apron, the court floor, each gallery and the garden, from the same rects as the rails) (list them in `scene.gd` REGIONS, delete massing). Tower: the oriels' cant
faces with one or two vertical glass slits each, a few transoms on the dark glass (no grid), 3-4
dim panes in the oriels (LIT, low), the side faces' composition (west: the servants' stair as one
tall stack of deep slots, dim; east: the spine's lit surrounds at each stop), the back's light well.
Block and base: calm stone; one composition per face (no relief repeated on every pier). Keep the
lit share well under the casino's (`tools/lit_share.py`).

**Pass 3: the entrance and signs (done, see the top of this file).** (Pass 2 already: the name is THE MONTFORT 1.6 m on the canopy's
fascia (`front.gd`), the stair column dim and short in `tower.gd` `_oriels()`: retune both with the
door.) The door frame's reveals as real stepped stone (bronze edges),
the door with a few bars, the glass over the door with mullions, the canopy on four thin columns
with its lit underside throwing light onto the terrace and the plinth (subdivide the plinth face
near it), MONTFORT with its halo, the stair column's glass with bars and its warm spill onto the
neighbouring oriels' sides. The terrace: rails on all open edges (front, both ends), joined at the
corners, an opening on the pad's side only if a route needs it; two big square planters with blunt
square tree masses, a lamp pair, the doorman's box, one parked car. The pad stays clear
(`Plan.pad_rect()`).

**Pass 4: the lower levels.** L2 tradesmen's door: the ledge on coved corbels, a one-storey stair,
a bell board, a wall lamp, rails. L1 garage (west): two hangar bays inside the mouth (plaza
`garage.gd` `_bays()` vocabulary), one dim, a lit attendant's office, the apron on truss brackets,
a parked car. The lift: the lit surrounds at each stop (`Plan.lift_stop_ys()`), the galleries'
rails and the doorways (`Plan.gallery_rects()`), the gate in the garden parapet at L8, the cab (shared
lift module `openworld/lift/lift.gd`, spec `Plan.lift_spec()`, slot `Plan.lift_slot()`). The trunk stays plain.

**Pass 5: light and figures.** The murder pane with its drawn shade, the warm falloff onto the
oriel's sides (needs the source slightly in front of the glass plane), the garden glow and three
garden lamps, the terrace lamps; figures from `scripts/actors/person_rig.gd` only (the doorman,
a chauffeur, a maid, a delivery boy), never behind glass.

**Pass 6: polish.** Lit share check, inside check 0, log 0, the open-world tone (`--apartments-tone`
after install), build time under 3 s, the views sheet.
