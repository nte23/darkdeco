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

## Fix round after the public-face gate (2026-12-10)
- DOOR (majors 1 and 4): the doorway is DOOR_W 6 x DOOR_H 4.6 (was 8 x 12), a vestibule DOOR_DEEP 2.4 deep
  with the lobby glass at its back (3 lights, bronze mullions, a 5-light transom; body.gd). Leaves 4.2 m,
  rail at 1.0..1.22 m (nav.gd follows DOOR_W). Over it, up to the name plate, THE STEPPED GRILLE (door.gd
  _grille, Plan.GRILLE*): a dark bronze field with five lights whose tops step up to the axis (9.0 /
  10.2 / 11.3 m), bronze caps, two transoms: the stepped frame's motif carried up to the name.
- WARM STONE (majors 2 and 5): door source reach 5.5 -> 3.5 (sized to the new doorway), canopy soffit
  0.35/6 -> 0.28/4, lamps: frame-side face dropped, pylon side 0.9/3.2 -> 0.45/2.8; floor pool alpha
  0.34 -> 0.2, 16 m -> 7.5 m; salon source 0.55/6 -> 0.4/4. In the city door view the reveals and pylons
  are slate again, the warmth stays at the jamb, the threshold and the lamps' halos.
- SALON (minor): no lit 5 m box: a 2.2 m lit strip at the sill (mostly behind the canopy) and a painted
  gradient overlay fading into the dark glass by SALON_GLOW (11 m).
- SLITS (major 3): the 14 m reveals are a dark stone ("niche" kind, sides and back) with a painted
  falloff ring round each slit (kit.glow_ring, 4.2 m sideways, 3 m above / below, alpha 0.4).
- CANYON SIDE (major 4): FLUTED FIELDS on the box front below L4 outside its two piers (three 3.4 m
  flutes per side, 1 m deep, Plan.FLUTE_*), two giant piers beside each box chamfer channel
  (CHANNEL_PIER_*). Vitrines: a lit inner case (6.8 x 2.2 m, 3 lights, falloff ring) instead of the
  glow strip; lid 2 -> 0.9 m. NOTE: in the official canyon view most of the "plain wall" on the right
  half is THE COURIER's west face (the camera is in F3's stretch of the canyon), not ESTREL; ESTREL's
  front is edge-on there, so the flutes read mainly from the plaza deck, the landing and the design views.
- PLANTERS (minor): PLANTER d1 -45.5 -> -47.2: a 0.8 m gap to the lamp plinths.
- FIGURES (minor): the two clients now stand at d -41.5 before the first reveal, the walker at -39.6,
  the doorman inside the inner reveal beside the 6 m doorway; none on landing_rect() any more.
- DOOR VIEW: pose pitch -14 -> -10 (168,247,-255,90,-10): the figures are whole, the name plate in
  frame. door2 (146,256,-255,90,-10) stays the best frame of the whole composition.
- Numbers: city renders g4_* (screenshots/auction_work/city/), 0 ERROR lines in all 7 logs; build in the
  open world 2005-2230 ms (was 1794-1995; the flutes and chamfer piers add faces). Design views gf2: 20
  views, 0 log errors/warnings, inside check 0 magenta. Lit share mid_front 2.65 % (6632 px), front_full
  0.66 % (casino 2.70 / 1.26). Tallest letter 2.2 m (ESTREL on the plate), unchanged.

## Minors for the polish pass (from the public-face gate)
- At 400 m the lantern reads as a small lit kiosk: consider taller glass (brief: 24 m drum, built 15 m),
  broad and blunt; re-check the 600 m skyline against THE QUORUM.
- The lid seen from above is a bare flat octagon (50 m, a 40 m step): pitch it shallowly to a small
  cap, or a low dark ventilator / oculus drum (8-10 m) with one lit ring. No point, no ball.
- The low view shows only THE COURIER's flank: find a low pose for the stem and the L2 shop once pass 4
  builds it, and update VIEWS_auction.md.
- The grille's bronze field is one flat brown plate at 21 m; a thin stone or bronze bead round it, or a
  darker bronze, may help. The ampersand glyph still reads weakly.
- The build time grew to ~2.1 s; pass 4 should watch the stem (still the largest part).

## Pass 5: the public face brought to the casino's level (2026-12-10)
- BUILD TIME (kit.rect, same pixels: frames before / after diffed, max channel difference 0-1):
  (1) a lit face is cut in blocks of about PIECE 8 m (breaking at the gradient stops); a block no
  source reaches is one quad, runs of such blocks along a band merge into one quad; (2) per block
  only the sources that reach IT shade it (tight bound: distance from the source rectangle to the
  block centre minus its radius, exact as police/regions/foot.gd _reach); (3) a block that only the
  faint tail (beyond CUT_A reaches) of its sources reaches is one quad; (4) a per-face colour cache
  (b.quad shades six corners per quad; each grid point is now shaded once). 2.0-2.2 s -> about 0.73-0.76 s.
- DOOR SCALE: unchanged since the gate fix (doorway 6 x 4.6 m, leaves DOOR_H - 0.4 = 4.2 m, rail at
  1.0..1.22 m); the giant part is the stepped frame and the grille above.
- THE GRILLE (row judge: "close to a small lit grid"): ONE stepped opening (GRILLE_STEPS, its head
  steps up to the axis) with ONE warm depth at its back, brighter low, fading up; seven dark bronze
  bars proud of a darker bronze field ("bronze_field", light gain 0.15); no transoms; a stone bead
  round the field. Still reads as warm stepped slots between bars at 21 m (see "still weak").
- NOT THE BOURSE / MONTFORT DOOR: the two lamp standards are gone; on their spots stand TWO DOOR
  VITRINES (CASE_*: stone plinth, dark glass in a thin bronze frame, one object on a small bronze
  plinth lit low and deep, a tight halo; their light falls on the paving and the pylon's side).
- LORE at the door (letters <= 0.39 m: LOT 14; far under 1.2 m):
  * THE SALE EASEL on the threshold, "TONIGHT / LOT 14 / MIDNIGHT": an auction house whose sales are
    at midnight under the lantern, and lot 14 is the one the detective has come for (the sapphire).
  * THE DOOR VITRINES: one jewel each on a bust, lit low in a dark case: a court jeweller shows a
    single piece to the street, never a shop window full of stock.
- LIGHT AT EYE HEIGHT: door, canopy, case sources unchanged in reach; the floor is warm at the
  threshold and slate by ~10 m, the walls warm only at the jambs and leaves (numbers below).
- FIGURES: key_dir is now turned into world space once in the tree, deferred (THE CLUB's finding,
  club/actors/gate_people.gd _apply_keys); painted floor shadows (door.gd _figure_shadows, FIG_SHADOW 3 m).
- THE CAR'S OPENING: a low stone kerb (KERB_H 0.35) between the newels, drawn and blocking (as THE
  QUORUM's apron), so the landing's open edge holds the walker.
- THE LANTERN: glass 15 -> 22 m (brief: 24); broad and blunt as before. THE LID: its step pitches up
  in lead (LID_PITCH, 8 small hip ribs) to a low dark louvred VENTILATOR DRUM (VENT_*), flat cap;
  top 367.3 (brief's 356 was a proposal; the owner's list asked for taller glass).
- THE SALON: glow overlay alpha 0.5 -> 0.24, SALON_GLOW 11 -> 8 m, its lit sill strip 0.55 -> 0.45:
  the glass above the canopy is mostly dark, the light low and deep.
- SIDE FACE (world south, local east): two giant piers (PIER_T, as north / west) frame the lift's
  cheeks from the sill to the cornice: a value step on what was one flat plane.
- Walk route: routes/landing_door.txt (landing -> door -> both side terraces by the parapet lane and
  the inner lanes): WALK PASS, 28 waypoints, 0 falls. Push tests (each must end "stuck" = held):
  push_canyon, push_chamfer, push_side (bridge socket), push_kerb, push_chamfer_n: all held, on_floor,
  no fall. The lift's L4 door is an interior stop (pass 1): not reachable from the terrace (pass 4).
  PLANTER d -55.5..-47.2 -> -54.6..-48.2: the lanes past the newel and past the door vitrine were
  ~1 m and the walker stuck there.

## Pass 5 numbers
- City frames f5_* (screenshots/auction_work/city/), 0 ERROR lines in all 8 logs. Build in the open
  world: 761, 802, 694, 740, 733, 726, 728, 1245 ms (last under machine load): median 734 ms (was
  2005-2230). Speed-up frames diffed before/after: max channel difference 0-1.
- Design views p5: 20 views, 0 log errors/warnings, inside check 0 magenta (the kerb and planter
  change landed during that run: later views include them, the first ones may not).
- Lit share: mid_front 3.52 % (8999 px), front_full 0.89 % (casino 2.70 / 1.26; pass 3: 2.65 / 0.66):
  the 22 m lantern is the rise.
- Door: leaves 4.2 m in code; in the city door frame the open leaf measures ~4.1 m against a 1.8 m
  figure (97 px). Letters: ESTREL 2.2 m (door plate, front), "& CIE" 1.0 m, easel "LOT 14" 0.39 m,
  "TONIGHT" / "MIDNIGHT" 0.28 m (threshold). No other letters.
- Light samples, door at eye height (f5_door; 20 / 30 m wall from f5_door2, floor 20 / 30 m is behind
  the camera / beyond the terrace): wall 2 m #1e1f1a (jamb/leaf #4d3928), 6 m #111a20, 12 m #213035,
  20 m #223239, 30 m #22323a; floor 2 m #6d4c2e, 6 m #3c2c21, 12 m #0f161b, 15 m #0e161a. Casino
  tower_door.png (positions by eye): wall #a0704a, #976b48, #72543e, #775842, #725641; floor #7e5738,
  #7c5637, #6c4c34, #5f4531, #584130 (its own door frame is warm edge to edge).
- Still weak: lit share 0.8 points over the casino at mid_front; the grille reads as warm stepped slots
  between bars at 21 m; the side / canyon poses are grazing (the new east piers hardly show); easel
  letters crude at 21 m; the walls beyond the light are near-black slate (#111a20) at eye height.

## Pass-5 gate, fix round 1 (2026-12-10)
Judges' frames: screenshots/auction_work/judge5/; mine: screenshots/auction_work/fix1/ and city/r1_*, r2_*, r3_*.
- LANDING (major): the paving has form without a warm wash: PAVING JOINTS (door.gd _joints, Plan.JOINT_X,
  kind "joint" = DEEP lerp PIER 0.65) run along the axis from the canyon edge into every reveal to the
  door plane, a lighter stone line across the frame's front edge; the floor base DEEP lerp WALL 0.25 -> 0.4.
  THREE PAIRS OF MARKER BOLLARDS (Plan.BOLLARD_*, x +-8.7 beside the car rectangle, d -53.2 / -48.6 / -44):
  dark bronze posts 0.95 m with a small lit head, a 0.55 m halo and a painted pool of 1.4 m on the paving
  (alpha 0.26 -> 0): the paving between the pools stays slate. A BRONZE HAND RAIL (door.gd _rails) on every
  terrace parapet, 0.32 m over the stone on posts every ~2.4 m, joined at the chamfer corners, ending in the
  newels (same plan line as the parapets' blockers, which stay at 1.3 m). A FIFTH FIGURE walks in on the
  axis ~10 m out (Plan.FIGURES[4], d -46.4, outside landing_rect). nav.gd blocks the bollards.
- STONE PAINT (majors, point 9): plane value steps (plan.gd wall_base / pier_base): FRONT #2e424b (pier
  #354a54) > the side faces #223238 / #1e2c32 (pier #283840) > CHAMFERS #151f24 (pier #202e35); the height
  ramp (stone_lift) steeper: box sill 0.3 -> -0.1, cornice 0.75 -> 1.3; the edge strips on every convex
  corner wider and lighter (kit EDGE_W 0.9 -> 1.3, EDGE_MIX 0.42 -> 0.62). Paint only, no new relief.
- SIDE POSE: the world-south (lift) face stands 14 m from THE COURIER's L4-L5 body (d 183 vs 197) and
  20 m from its L5-L7 body, which is taller than ESTREL: there is no pose a player reaches that sees it
  square-on (tried 150,282,-192,68,0: the slit fills the frame). The official side pose (140,290,-175,75,0)
  now shows the piers, cheeks and edge strips as value steps (r2_side).
- GRILLE (minor): 7 bars of 0.3 m -> 5 bars of 0.55 m (GRILLE_BARS / GRILLE_BAR_W).
- LANTERN (minor): glass in 2 tall lights per face, no transom (was 3 x 2), intensity 0.85 -> 0.74,
  top_dim 0.35 -> 0.85 (the light low and deep). Lit share mid_front 3.52 -> 2.86 %.
- DOOR VITRINES (minor): no lit cube: a dark bust on a tall plinth seen against a small dim glow, one bright
  jewel facet on it with a 0.32 m halo; no lit band at the case foot.
- SALON (minor): the lit sill strip 2.2 -> 1.3 m, the glow overlay to SALON_GLOW 3.6 m (was 8), alpha 0.2.
- FIGURES (minor): faceless (skin and hands the coat's dark), rim wider (key_edge 0.25 -> 0.2, lit_add up);
  the painted shadows are soft overlays (alpha 0.85 at the feet -> 0).
- NAME (minor): "& CIE" 1.0 -> 1.2 m (the ampersand's loops open up), the plate's lit line moved under it
  (it crossed the letters' feet), the plate's foot 12.4 -> 12.15. Tallest letter still ESTREL 2.2 m.
- LID (minor): VENT_H 4.2 -> 3.0, LID_PITCH 2.6 -> 2.0: top 367.3 -> 365.5 m. The brief's 356 m would need
  a shorter lantern, which the owner's list asked to make taller: kept, for the session lead to confirm.

## Fix round 1 numbers
- City frames r3_* (far, plaza, door, door25, door2, side, canyon, top; other five off): 0 ERROR lines in all 8
  logs; build 720, 742, 760, 774, 806, 812, 812, 836 ms: median 790 ms (was ~734-760).
- Design views f1: 20 views, 0 log errors/warnings, inside check 0 magenta pixels.
- Lit share: mid_front 2.86 % (7245 px), front_full 0.72 % (casino 2.70 / 1.26).
- Walk: routes/landing_door.txt WALK PASS, 28 waypoints, 0 falls (bollards in place); the push tests were not
  re-run (no open edge changed).
- Door leaves 4.2 m in code; in r3_door the open leaf spans ~216 px, about 4.15 m against a 1.8 m figure.
- Letters: ESTREL 2.2 m, "& CIE" 1.2 m (door plate, front); easel LOT 14 0.39 m, TONIGHT / MIDNIGHT 0.28 m.
- Light samples (r3_door, positions by eye, eye height): wall 2 m #3a2e23, 6 m #1a2328, 12 m #212629, 20 m
  #1b2529; floor 2 m #6d4c31, 6 m #252120, 12 m #10191e (20 / 30 m behind the camera); a bollard pool #583f27.
  Casino tower_door: wall #8f6647, #a1714b, #1c272d, #825f44, #705441; floor #674a33 .. #7f5939.

## Minors still open after fix round 1
- The grille still reads as stepped warm slots between bars at 25 m, fewer and calmer (5 bars).
- The ampersand is the same glyph, only larger; a cleaner deco "&" in press/letters.gd would be better.
- Lit share mid_front 2.86 % vs the casino's 2.70 %.
- The world-south face can only be seen grazing (see SIDE POSE above).

## Pass-5 gate, fix round 2 (2026-12-10)
The judges' frames (judge5/, 05:00-05:26) predate fix round 1 (commit aaa9578, 06:29): their landing,
stone-paint, lantern, vitrine, figure and lid findings were already worked in round 1. I re-rendered every
named view (city r5_*, r6_*) and checked each finding against the current build; what still showed is fixed here.
- LANDING (major): still read as one dark slab from 25 m (floor #0f181d from 6 m on, the round-1 joints only
  ~+10). Now laid slabs: CROSS JOINTS every JOINT_CROSS 3 m across the landing, JOINT_W 0.06 -> 0.08, the
  joint stone DEEP lerp PIER 0.65 -> 0.78. No light added; the floor between the bollard pools stays slate.
- STONE PAINT (majors): checked in r5_far: the front plane #3a5460 against the chamfer #2a3e47 (a step of
  ~16), the box lighter high (#2d414b at the cornice line -> #2a3d47 lower), edge strips visible: round 1's
  paint holds; the stem below the box is fog-driven. No further change.
- GRILLE (minors): every bar now runs the full field height, over the stepped head too: one bronze screen
  before one stepped light, no slots capped at their own heights (the organ pipes are gone in r5_door25).
- LANTERN (minors): the four diagonal faces' glass at intensity 0.22 (the four main faces 0.74): four tall lit
  faces between dark ones, no lit ring. Lit share mid_front 2.86 -> 1.69 %, front_full 0.72 -> 0.48 %.
- AMPERSAND (minor): redrawn (AMP): an open top loop (its counter shows at 1.2 m), a down stroke into an open
  bowl, a straight leg, a short tail; was a closed pinhole loop.
- EASEL (found here): MIDNIGHT ran past the 1.6 m board under the left leg: EASEL_W 2.0, legs at the
  board's edges (nav follows EASEL_W).
- Lore at the door, unchanged: THE SALE EASEL says the house sells at midnight and tonight's lot is 14 (the
  sapphire the detective has come for); THE DOOR VITRINES, one jewel on a dark bust per case, say a court
  jeweller shows one piece to the street, never a shop window of stock.

## Fix round 2 numbers
- City frames r5_* (door25, door, door2, far, plaza, side, canyon, top), r6_* (door, door12) and r7_door
  (after the easel legs moved), other five off: 0 ERROR lines in all 11 logs. Build 774, 774, 783, 792, 794,
  804, 813, 824, 841, 865, 869 ms: median 804 ms. (r5_* and r6_* predate the easel fix.)
- Design views f2: 0 log errors/warnings, inside check 0 magenta pixels in all 12 inside views.
- Walk: routes/landing_door.txt WALK PASS, 28 waypoints, 0 falls (fix1/walk_r2.log); push tests not re-run
  (no open edge changed; the easel stands on the threshold, not an edge).
- Door leaves 4.2 m in code; in r7_door the open leaf spans ~225 px against a ~102 px (1.8 m) figure,
  about 4.0 m (the figure stands a little nearer the camera). Letters: ESTREL 2.2 m, "& CIE" 1.2 m (door
  plate, front, the only name); easel LOT 14 0.39 m, TONIGHT / MIDNIGHT 0.28 m (threshold).
- Light samples (positions by eye): r6_door12 floor threshold #95653b, ~4 m #533c2a, ~7 m #36302f, ~10 m
  #1a1c1e; wall at the jamb #413226, beyond #162127 / #22262a. r5_door25 floor 6-25 m #10181e .. #0f181d
  between lighter joint lines; walls #192328 .. #212629. Casino tower_door: wall #10181d .. #efa853, floor
  #121518 .. #4d3929 (warm across the frame).
- Lit share: mid_front 1.69 % (4297 px), front_full 0.48 % (casino 2.70 / 1.26).

## Minors still open after fix round 2
- The world-south face can only be seen grazing (THE COURIER stands 14-20 m off it): no square-on pose exists.
- The lid top 365.5 m against the brief's 356: for the session lead to confirm.
- The stem below the box is fog-flat from the far view (as the casino's lower canyon walls).
- The landing joints are a regular slab grid: if the owner reads it as a "grid", drop the cross joints.

## REQUESTS (shared files)
- None in pass 2.
- None in the gate fix round.
- None in pass 3 (press/letters.gd has no "&": drawn locally in door.gd rather than asking for it; an "&"
  in letters.gd would be the cleaner fix if the owner of press/ wants it).
- None in pass 5.
- None in the pass-5 fix round 1.
