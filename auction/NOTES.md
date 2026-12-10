# ESTREL & CIE (scene `auction`): working notes

Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/auction.md` (row: `BIBLE.md` there).
Every dimension lives in `plan.gd` (DESIGN block at the top). This file holds decisions, open points
and the job of each later pass. Six passes: 1 plan + massing (done, fix round done), 2 body and side
faces, 3 entrance and signs, 4 lower levels, 5 light and figures, 6 polish.

## State after pass 1 (massing, after the judges' fix round)
- The silhouette is now A CUT JEWEL BOX ON A STEM: the box (+-58, chamfers 18) is the widest mass,
  from its sill at box_y0() = L2 + 26 = 106 to the cornice at L5 (316), flush on north, east and
  west; only its front is set back 16 m above L4 (the terrace is a loggia cut into the box). Under it
  a 5 m sill band 1.5 proud and a 13 m overhang (one shadow line). THE STEM (+-45, chamfers 14) runs
  from the ground to the box on two giant piers per face (to +-50) and a buttress per chamfer.
- One region `regions/massing.gd`, marked STEM / BOX / ROOF / FRONT. Stem: piers, chamfer
  buttresses, shop recess (L2, under the overhang), dock mouth (L1, west), the lift spine (lighter
  "frame" stone, ground to box, slot from L1). Box: sill, channels on the four box chamfers under L4,
  two piers on front (below L4), north and west faces, the lift's two lighter cheeks on east, the
  body above L4 (door frame of three reveals with door + salon lit, four chamfer slits in 14 m DEEP
  reveals 3 m deep, front pylons, the slot's head under the cornice), a 3 m cornice band. Roof: lead
  planes from the eaves up 12 m to a plinth (+-27), the pavilion (42 m across, 15 m glass, two tall
  lights per face) and a 5 m lid overhanging 4 m (top 351). Front: parapets on every open terrace
  edge (opening on the axis), two 12 x 12 vitrines against the body (canyon face lit at 0.45, axis
  face dark glass, stone sides), shop ledge, dock deck and hood, ESTREL 9 m letters.
- Nothing of the lift stands above the eaves (the old lift tower and its head house are gone).
- Painted light: `_lights()` builds Light.area sources; `rect()` cuts a face into cells only where a
  source reaches. Keep that rule when adding sources.

## State after pass 2 (body, side faces, top) -- see the end of this file for numbers
- SPLIT: `regions/massing.gd` is gone. Parts: `stem.gd` (ground..box_y0, as massed), `box.gd`
  (box_y0..L4), `body.gd` (L4..L5), `roof.gd` (L5..lid), `front.gd` (add-ons). All extend
  `auction/kit.gd` (shared light sources, colours, helpers: prism with holes, clip_hole for fields
  that cross a seam, window_run with its painted falloff). scene.gd REGIONS lists them.
- LETTERS RULE (session brief 23:40): no large name. The 9 m ESTREL on the front band is removed;
  pass 3 puts ESTREL & CIE small (letters <= 2.5 m) on the door frame. The pylons now run from L4
  into the cornice (no sign band between).
- FACES: front = the door frame between the pylons (entry_clear() kept clear, door is pass 3);
  chamfers = the slits (painted light SLIT_LIGHT 1.1, glass 0.95); local north (world east) = THE
  CUTTERS' PANEL (recessed field between the piers, three tall dark runs broken round L4, two lit
  stretches); local west (world north) = THE VAULT FACE (the same field blind, a deeper field in
  it); local east (world south) = the lift cheeks and slot (unchanged).
- BANDS: sill in two steps (lower 1.5 proud, upper 0.75), cornice in two steps (lower 0.6, upper
  1.2). Nothing beyond +-59.5.
- CROWN: lead roofs with 8 hip ribs and 3 standing seams per main plane (lead-grey rib sides,
  DEEP tops); pavilion glass with 3 x 2 bars, eight proud corner piers (edge stone), lid + a
  second smaller flat step (top lid_y1() + 1.6 = 352.6).
- LIT SHARE: the salon is dark glass with only its lowest 7 m glowing (source low and weak); the
  vitrines are dark glass with a 3.2 m glow at the foot; the slits a little dimmer. The pavilion
  stays the bright thing.

## Rail reservation (rail/RESERVATIONS.md, ESTREL entry) -- proposals only, nothing built
- Nothing for ESTREL is marked "needed in every variant": the entry applies only if the high line
  goes north up the E|F canyon (owner question 1).
- If it does (way out 1): the car's opening moves from the axis to the terrace's south-west chamfer
  edge (local x 43.3..54.7 / d -54.7..-43.3), and a 4 m footbridge from the halt lands on a door in
  the body's front face at local x -20..-24, L4 + 19.5..23. Pass 2 keeps that patch of the front
  face plain stone (no window run, no relief there). The deck would pass 18.4 m above the terrace,
  31 m in front of the body: it crosses the salon window's view; judge in pass 3.

## Decisions taken where the brief was open (and in the fix round)
- Judges' round 1: the old massing (trunk +-56, podium +-58, body +-50) read as a lighthouse at
  600 m. Now the box is widest and the stem pulled in to +-45: the brief's "podium +-58 to L4" is
  replaced by stem + box; the shop and dock stay on the stem's narrower faces.
- No rim skirts any more: the box runs flush to the eaves on three sides, so the terrace ends are
  clean (box chamfer edge + short side edge, both railed), no lean-to wedges.
- Pavilion 42 m across, 15 m of glass, lid +-25 (4 m overhang), top 351 (brief 356 max).
- Vitrines back to 12 x 12 (x +-26..38, d -54..-42), 4 m back from the canyon edge so a walk passes
  in front of them to the bridge socket.
- Lift: the slot is one plane (back at x 54) from L1 to lift_slot_y1() = L5 - 7, cut into a
  lighter spine below the box and between two lighter cheeks on the box. L4 stop = INTERIOR (the
  sale rooms' back hall; the route to the terrace is through the building to the front door). L5
  stop = interior under the roof; a stair and hatch lead to the ROOF WALK = the plinth's ring on the
  pavilion's local-east side (roof_walk_rect(), 6 x 10 at roof_walk_y()). lift_stop_rect(layer)
  gives each stop's landing floor in front of the cab door.
- Bridge socket: bridge_socket_rect() on the local-east short edge of the terrace (x = +58,
  d -34..-30); a parapet runs across it now.
- Street contract: every solid but the named add-ons inside +-59.5 (sill 1.5 proud, piers 1.5,
  cheeks 1.5, cornice 1.2); add-ons: shop ledge to -53, dock deck to -53, hood to -50.

## Open points / minors for later passes (from the judges, not fixed in pass 1)
- Lit share (`tools/lit_share.py`, end of the fix round): mid_front 6.31% (15724 warm px of 249k)
  vs the casino 2.70% (14767 of 546k); front_full 1.45% vs 1.26% (before the last dimming). The
  absolute lit pixels match the casino, the share is high because this building is small in that
  frame. Main contributors: the salon + door (~6k px) and the pavilion glass (~5k px). Pass 3 / 5:
  give the salon window two real bars and a darker top, and consider dimming the pavilion's lower
  third; re-measure.
- The stem's west face: the dock hood (30 wide) runs across the two west stem piers (+-16); pass 4
  should either narrow the hood to sit between the piers or make it the piers' lintel deliberately.
- The box's front below L4 is plain with two piers: pass 2 decides whether it carries the cutters'
  windows or stays blind (one composition per face: the front's is the door).
- The lift slot is dark on a lighter frame now; pass 4 adds the lit stop surrounds and the cab.

## What each later pass must do
- PASS 2 (done, see "State after pass 2"; the original plan was:) split massing.gd into `stem.gd`, `box.gd`, `roof.gd`, `front.gd`
  (same helpers, shared `_lights`) and list them in `scene.gd`. One composition per side face:
  local north = three tall window runs (cutters' workshop, one lit) on the box between its piers;
  local east = the lift frame (spine + cheeks) is the composition; local west = blind above the
  dock. Sill and cornice: profile them (two steps, not ornament). Lead roof: a few standing seams
  (big, not many). Pavilion: corner piers proud, thin bars, the lid's soffit lit by the glass.
- PASS 3 entrance and signs: bronze canopy (CANOPY_*) over the landing, two lamp standards, bronze
  door leaves, reveals stepped in stone, salon window bars, ESTREL with its glow on the band
  (press/regions/top.gd `_sign` style), marker lamps of the landing, the parapets as rails per
  AGENTS.md (joined corners, opening on the axis, joined to the vitrines), vitrine lids.
- PASS 4 lower levels: shop (awning, grille, gooseneck lamp, ledge rails, a one-storey stair) under
  the box's overhang; armoured dock (hood, the round strongroom door VAULT_D in a square stone
  frame, six parts at most, guard lamps, armoured van, deck rails); lift: lit surround at each stop
  (LIFT_STOPS, lift_stop_rect), the shared lift module's cab in the slot, the roof walk's rail and
  hatch (roof_walk_rect).
- PASS 5 light and figures: falloff round every lit thing (terrace floor, vitrine light on the
  parapet, slit light on the chamfer faces), doorman + clients + guards from `person_rig.gd`
  (`press/actors/entry_people.gd`), lit-share check (`tools/lit_share.py`) against the casino.
- PASS 6 polish: 600 m read, open-world tone check, build time, views.

## Pass 2 numbers and what the next pass must know (2026-12-10)
- City views: `C:/code/darkdeco/screenshots/citypass/_data/street/VIEWS_auction.md` (six poses; the
  lot's limits are written there: the front faces VALMONT 30 m away, no open sky behind the head
  at L4, the long lens makes the canyon grazing). BEFORE frames b_*.png, AFTER a2_*.png in
  `screenshots/auction_work/city/` (worktree).
- Lit share (tools/lit_share.py): mid_front 2.93 % (7345 px) vs casino 2.70 %; front_full 0.60 %
  vs 1.26 %. Before pass 2: 6.31 % / 1.45 %.
- Design views p2b: 17 views, 0 log errors; inside check 0 magenta after closing the pier and cheek
  bottoms under the sill (p2c, p2d, p2e re-checks).
- Build time in the open world: about 1.5-1.8 s (stem ~0.56-0.72 s is the biggest part: the shop
  and dock sources subdivide the stem; pass 4 should keep that in mind).
- Largest letter: none on the building now (0 m). Pass 3: ESTREL & CIE at most 2.5 m on the frame.
- Door view (VIEWS door): at 21 m the long lens shows only the door; pass 3 should judge the salon
  and the frame from the canyon and entry_l4 views as well.
- Open: the canyon face of the body between the pylons and the chamfers is plain stone (on
  purpose: the footbridge door reservation sits there); the cutters' panel (world east) and the
  vault face (world north) are hardly seen from any player place (F1 and G2 lots stand in front);
  the low view is weak (mostly THE COURIER's lit flank). The east (world south) face is unchanged
  from the massing (cheeks + slot): pass 4 gives it the lit stop surrounds.

## State after pass 3 (the rich door, the landing, the name) -- 2026-12-10
- NEW PART `regions/door.gd` (extends kit.gd) and `regions/nav.gd`; actor `actors/door_people.gd`.
  scene.gd: REGIONS + "door", "nav"; ACTORS = ["door_people"].
- THE DOOR: the doorway is now DOOR_W 8 x DOOR_H 12 (was 18), lit by the lobby (body.gd pane,
  brighter low, darker high); two dark bronze leaves stand open outward at 65 deg (rail at hand
  height, bead on the free edge) and a bronze sill. Bronze shades with a light gain of 0.4
  (kit._col "bronze"): a warm sheen, not a lit wall. First try at full gain washed the leaves orange.
- THE NAME (letters rule): one bronze plate over the doorway, at the back of the frame, under the
  canopy: ESTREL 2.2 m (the building's TALLEST LETTER, 2.2 m) over "& CIE" 1.0 m, LIT_HOT, a thin lit
  line at the plate's foot. press/letters.gd has no "&": door.gd draws its own ampersand on the
  same stroke grid (AMP). It reads weakly at 21 m; a better glyph is a polish item.
- THE CANOPY: bronze slab 15.2 wide at L4 + 17.4, from the door plane 6 m out of the front face
  (12 m deep), a fascia 1.8 m, a lit soffit (3 x 2 bays), a lit line under the fascia; CARRIED by two
  bronze tie rods from the fascia's top corners to anchor plates at L4 + 31 beside the salon window.
- THE SALON: two thin bronze bars (x +-2) over its whole height. Its light is unchanged (lowest 5 m
  glow); seen from the canyon the lit low band reads a little like a lit box above the canopy.
- LIGHT SOURCES ADDED in kit._lights(): door 0.6 / reach 5.5 (was 0.75 / 7), canopy soffit facing down
  (0.35 / 6), three small faces per lamp (pylon side, floor/front, frame side), one per lift-cheek
  lamp. The paving (door.gd _floor: inside the three reveals and x +-11 from the front face to the
  canyon parapet) is a kit.rect() floor, so it takes the light (model A); plus one soft overlay pool
  out of the doorway. The old pass-2 floor overlay in front.gd is removed.
- THE LANDING: landing_rect() x +-8, d -58..-48 stays clear of solids (16 x 10 >= 12 x 8). The car's
  opening in the canyon parapet (x +-8) now ends in two NEWELS (1.4 m square, 1.9 m, marker lamps
  with small halos) that the parapet runs into: no floating ends. TWO PLANTERS (x +-11..23,
  d -55..-47; stone kerb 1 m, a dark clipped mass to 2.1 m) fill the deck between the landing and
  the vitrines; 3 m lanes stay beside them and a 2.4 m lane along the parapet.
- RAILS / ROUTES: every open edge of the terrace keeps its parapet (front with the car opening, both
  box chamfers, both short side edges; the east one across the bridge socket because no bridge is
  built). The parapets are joined at every corner (they meet at the edges' vertices). The door is the
  only walk route off the terrace; it has no rail across it.
- NAV (`regions/nav.gd`, as plaza/station): floors = terrace (x +-58, d -58..-42 plus both chamfer
  bands to d -24) and the threshold inside the three reveals; blockers = parapets (1.3 m, oriented
  segments on the chamfers), newels, body front and chamfer faces, the frame's stepped jambs, the
  door plane (no interior), both open leaves, pylons, vitrines, planters, lamp plinths. The floor
  boxes reach into the air outside the box chamfers; the chamfer parapet blockers close that.
  NOT WALK-TESTED: no walk_check run (the walker does not spawn here); `--nav-show` draws them.
- FIGURES (Plan.FIGURES, the rig as press/actors/entry_people.gd): the doorman beside the doorway,
  two clients talking on the landing, one walking in. The rim key is turned with the building
  (global basis) so it comes from the door in the open world too. They stand on landing_rect():
  if a parked car is placed there (pass 5), move the two clients to the threshold.
- THE LIFT'S L4 STOP: on the two lighter cheeks beside the slot, a bronze head plate at L4 +
  LIFT_DOOR_H (3.6) with a lit line under it, and a small lamp on each cheek's front at L4 + 1.85..2.95.
  The slot stays clear for the module's cab (LIFT_CAB 3.2 x 3.2 x 3 noted in plan.gd).
  FOR PASS 4: openworld/lift/lift.gd's cab is OPEN TO THE FACE'S NORMAL and the rider walks out onto an
  authored floor IN FRONT of the slot ("stand"), but pass 1 made the L4 stop an interior stop. With the
  module as it is, the L4 stop needs an outside floor on local east (world south) in front of the slot,
  e.g. a gallery along the east face from the terrace's east short edge (x 58, d -24) to d +6. That
  collides with two things: the bridge socket on the same short edge, and the street contract (the
  cheeks stand to 59.5, a gallery in front of them goes past LIMIT 60). Decide in pass 4.
- RAIL PLAN: the high line's deck (y 262.4, world x 147..152, 15 m out) passes level with the
  canopy (y 261..263) but 25 m in front of it; nothing of pass 3 is in the footbridge patch (local
  x -20..-24, L4 + 19.5..23; the nearest new thing, the west planter, is on the floor below it). The
  car-opening move of way out 1 would put the newels on the south-west chamfer edge instead.

## Pass 3 numbers
- City views (VIEWS_auction.md poses, other five off): p3_far, p3_sky, p3_canyon, p3_door, p3_low,
  p3_side, plus p3_door2 (146, 256, -255, yaw 90, pitch -10: hovering 40 m out on the axis, the best
  frame of the door) and p3_landing in screenshots/auction_work/city/. 0 ERROR lines in each log.
- Build time in the open world ("[buildings] auction built in"): 1794-1995 ms over 8 renders
  (door part ~110 ms, nav ~1 ms; stem still the biggest at ~0.6 s).
- Design views p3 (20 views incl. new door, landing_walk, lift_l4): 0 log errors/warnings; inside
  check 0 magenta pixels in all 20.
- Lit share: mid_front 3.04 % (7597 px), front_full 0.63 % (casino 2.70 / 1.26; pass 2: 2.93 / 0.60).
- Tallest letter: 2.2 m (ESTREL on the door plate); "& CIE" 1.0 m.
- Weak / for later passes: the door is hardly seen from the far and sky views (a small lit notch
  beside the SW slit) and is hidden behind the south vitrine in the canyon view; the vitrines read
  as big dark boxes (pass 5: give them a lit inner case or a lower lid); the stone round the door is
  still warm at 21 m; the ampersand glyph; the lift surround is small and has no floor (pass 4); the
  salon's low lit band reads a little as a lit box; lit share 0.3 points over the casino (dim the salon
  glow if it must come down).

## REQUESTS (shared files)
- None in pass 2.
- None in pass 3 (press/letters.gd has no "&": drawn locally in door.gd rather than asking for it; an "&"
  in letters.gd would be the cleaner fix if the owner of press/ wants it).
