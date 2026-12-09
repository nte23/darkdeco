# THE ORPHEON: working notes (opera/)

The building's design is in the DESIGN block of `opera/plan.gd`; every shared number is a
constant or function there. The brief this follows is `screenshots/citypass/_data/street/opera.md`
(outside the repo, in the main checkout) and the row bible `BIBLE.md` next to it. Read
`.agents/skills/darkdeco-style/SKILL.md` and `docs/BUILDING_GUIDE.md` before any pass.

## State after pass 2 (body, side faces and top), 2026-12-10

The massing region is gone; the building is four part regions listed in `scene.gd` REGIONS
(`foot`, `house`, `fly`, `front`), each `extends "res://opera/part.gd"` and builds only its own
section (`_part()`). `opera/part.gd` (not a region) holds the helpers (box, _pylon, _edges,
_tbox, _run_on), the colours and the painted sources that several parts share. The pass-1 massing
is in git (commit 601b52c, `regions/massing.gd`) for the BEFORE frames.

Built in pass 2:
- THE DRUM, made to read (the gate's finding): a LOWER drum (L4 .. 392, clipped at the screen's
  back d -28, hidden behind the arch glass) and an UPPER drum (392 .. 440, the full circle,
  clipped only by the fly tower), whose front bulges out over the screen's roof: its curved wall
  stands 28 m clear of the screen from the front and more from the corners and sides; proud 8 m
  cornice; the lid rises 440 -> 454 at the fly tower in a slate ROOF tone (`lid_col`, lighter
  toward the tower), not DEEP: the first render of this pass showed a black disc from above.
  Three box-corridor SLITS on each flank (angles -21, 0, 21 deg from due east / west), 3 x 80 m
  (338 .. 418), each between two proud piers; the middle one of each side lit 344 .. 384 with its
  falloff on the sill and the piers' inner sides. (The brief said five; six keep the two sides
  symmetric.)
- The FLY SLIT moved up over the drum's lid: 458 .. 508 (was 412 .. 502).
- FLY TOWER: four corner piers 5 m wide, 1.2 m proud on both faces, L4 .. 512, a head band 8 m
  (512 .. 520) 1 m proud with edge strips; the parapet as before. ROOF GEAR: the winch house
  40 x 20 x 10 with a 3 m upper block, and two pitched SMOKE HATCHES 8 x 25 m either side of it.
- APOLLO re-cut in broad masses (the gate: spindly): plinth 20 x 13.5 m with a step, robe and cloak
  12 m at the hem, shoulders 13 m, head 4 m, the raised right arm a 3.6 m beam with a block hand
  (top ~565), the left arm 3.2 m down to a LYRE 8 x 10 m held clear of the body (base 2 m, horns
  2.5 m flaring, a crossbar), the glow strip in the parapet 24 m.
- SIDE FACES, one composition each:
  east / west = the screen's side face (behind the front pylon) with ONE tall run (the foyer
  stair, d -38, L4+30 .. +150) between two proud piers, lit L4+56..92 east / +40..70 west; above
  and behind it the drum's flank with its three slits; then the stage-house wing's wall with two
  tall runs (d 24, 44; L4+20 .. +80), one stretch lit (east d 44 at +30..52, west d 24 at +22..46).
  north = the fly tower's sheer back with its channel, now framed by the corner piers.
- WINDOWS: every lit stretch is a clean glowing strip (one pane, brighter at the bottom), no
  transoms (the first render had 5 m rungs and read as a ladder of dots).
- The ledges below L4 (stage-door ledge, L2 walk, porters' landing, dock deck) moved from FRONT
  to FOOT (they are below the seam).
- Not touched (other passes): the arch, glass, marquee, terrace, portals, the podium and trunk.

Checks (2026-12-10): design-scene views 0 log errors / warnings; inside check 0 magenta pixels
(front_full, corner_full, east_full, north_full, corner_mid, east_mid, top); open-world build
529 ms (foot 70, house 197, fly 93, front 37); tallest letter 10 m (ORPHEON, unchanged).
LIT SHARE: mid_front 5.67 %, front_full 1.19 % (casino 2.71 / 1.27). mid_front is too high; the
warm pixels are the arch's foot under and round the marquee, the letters, the reveals and the
terrace floor (the slits and runs of this pass are not in that view; the fly slit adds ~0.4 %).
The arch glass's warm part was already made to fade sooner (10 .. 40 m). PASS 3 (the door
composition) must bring mid_front toward ~3 %: e.g. dim the reveal light (srcs[0]), a darker
glass band right behind the marquee, a less bright terrace floor.

## State after pass 1 (plan and massing)

One region, `regions/massing.gd`, with four marked sections (FOOT / HOUSE / FLY / FRONT). Built:
- trunk ground..L1: core +-52, a heavy head band +-57 under L1, buttresses under the podium piers
  (stepped back 2 m above y -260), corner pylons;
- podium L1..L4: wall plane +-55 with piers to +-58 (S/N at x +-12, +-30; E/W at d -38, -12 and
  E also d 17, 33; W flanking the dock), 10 x 10 corner pylons; three real recesses with dark backs: the stage
  door (12 x 20, L2, south, on the axis), the scenery dock (24 x 36, 6 m deep, L1, west, d 20..44),
  the lift slot (8 m wide, 6 m deep, FRONT east bay x 35..43, L1 to the portal's lintel at L4+26);
- screen L4..L6: four rings (three 4 m reveals and the screen body), each reveal face darker
  (RING_DARKEN), round head springing at L4+104; the screen's back flat to d -40, then a 61 deg
  stone slope down to 390 at the drum (fix round: was a shallow DEEP pitch);
  front pylons x +-48..58, 1.5 m proud, ground to L6+12;
- glass at d -45: dark solid behind, the lit lower third painted on horizontal strips
  (Plan.glass_col), 6 mullions and 3 transoms (0.9 m); one Light.area source lights the reveals,
  threshold floor, terrace and marquee; it is switched off below the terrace slab (`_s(p)`), and
  every face is cut at that level (y_cut and the slab's foot are in `cuts`; the consoles use
  `low_col`), so no warm light bleeds down the podium;
- drum r 40 (centre d -7), lid pitched 372 -> 392 (DEEP), a proud 8 m cornice band; steep taluses
  (69 deg, they read as stone) on each flank where the plan had a bare podium roof;
- fly tower +-34 x d 14..58 to 520, blunt 2 m parapet, a low winch house on the roof, the one deep
  north channel (x +-4, 3 m), the lit fly slit 4 x 90 m from L6: a 1.5 m recess with the lit panel
  on its back plane; its glow on the face round it is a tower/paint.gd segment with wrap
  (`slit_spill`, `fly_face_col`): a Light.area flush with the face cannot light it (Lambert);
- stage-house wings x 34..58 behind the drum, a wall to L5+16, then a steep 61 deg stone slope to
  376 at the tower (fix round: was a shallow DEEP lean-to that read as a black lid);
- APOLLO as a block sketch: plinth 6, robe, torso, head, raised right arm (-x), lyre in the left,
  rim-lit from a slim LIT strip in the front parapet (statue top ~563);
- front: terrace 48 x 12 at L4 (slab 3 m, lit floor grid) with two 5 m arms to the portals at
  x +-45; plain 1.2 m rails on every open edge, joined, with the 14 m promenade opening on the
  axis; two QUADRANT CONSOLES (quarter ellipse 13 out x 44 down) under it; marquee x +-32 only
  2 m proud (d -60) back to the glass, so the terrace is open to the sky; ORPHEON 10 m
  (press/letters.gd, depth 0.35), lit underside edge; the two PORTALS x +-(33..45) to L4+30
  (east = the lift's head, west = the box office niche); stage-door ledge 18 x 8 at L2 and a 4 m
  walk east to the lift; the porters' landing 12 x 6 at L1 at the slot's foot; the dock's steel
  deck 24 x 8 at L1 (west).

Checks after the fix round (2026-12-09): log 0 errors / warnings; build of the region 328 ms
(37 038 verts); inside check 0 magenta pixels over 17 views. Frames:
`screenshots/opera_work/views/m2_*.png` (the first round's were m3_*).

## Decisions taken where the brief was open

1. Drum geometry: a circle r 40 centred d -7, clipped by the screen (d -28) and the fly tower
   (d +14); it meets the fly tower's +-34 exactly at d 14 and bulges to +-40. The brief's
   "half disc from d -28 to +14" would touch the fly tower in a point.
2. The podium roof beside the drum and the fly tower would have been bare decks: filled by steep
   taluses (drum flanks) and stage-house wings with lean-to roofs (behind the drum). The first
   try with shallow lean-tos on the drum flanks read as black holes from canyon level (DEEP slope
   seen from the side), so they were made steep (stone colour).
3. Fly tower d 14..58 (44 deep, flush with the back) instead of 14..56: the sheer back is one
   plane from the trunk up.
4. Lift (fix round): MOVED to the FRONT, the east podium bay x 35..43 (between the pier at x 30
   and the front pylon), 6 m deep, from L1 to a stone portal at the arch's foot (lintel L4+26,
   top L4+30 = the marquee's top line). Stops L1 (porters' landing 12 x 6), L2 (the stage door's
   walk), L4 (the terrace's east arm). The first round had it on the east stage wing 80 m behind
   the front, where no stop had anywhere to stand (judge finding). The brief's flymen's stop at
   L6 is dropped; a twin portal on the west is the BOX OFFICE niche, so the arch's foot stays
   symmetric. Spec: Plan.lift_spec() (exchange format), Plan.lift_slot().
10. Landing (fix round): the car bay 15 x 10 (x 8..23, d -69..-59) lies EAST of the axis; the
   axis x +-7 is the pedestrians' walk from THE PROMENADE's opening to the doors. The marquee is
   only 2 m proud, so the whole terrace is open to the sky. Brackets became quadrant consoles
   (BOURSE has stepped corbels).
11. Keep-outs: Plan.keepouts() (arch_clear, car_bay, walk_axis, terrace_arms, stage_door_clear,
   walk_l2, dock_clear, lift_clear, fly_slit_clear), each with its owning part.
12. views.py: front_full and north_full put the camera on the axis (centre=False), so the frame
   is symmetric about the building (its axis sits at the lens' principal point, left of the
   frame's centre). A `street_600` view from 600 m at L4 for the far read.
5. Scenery dock: the deck reaches only 8 m into the 30 m west side canyon (bible contract), the
   door is recessed 6 m instead (brief: 20 x 12 deck).
6. Arch springing at L4+104 (348), crown 384 (clear 140 m tall), outer ring top 400, so 12 m of
   stone remain under the screen top at L6.
7. The marquee runs from the canyon edge back to the glass (it must hang from something inside
   the arch); its back half is inside the reveals.
8. The front pylons (the 10 m of stone each side of the arch) are continuous from the ground to
   L6+12, proud 1.5 m: the strongest verticals on the front.
9. Stone colour: as press/regions/body.gd, the walls lean toward the haze teal with height
   (Plan.teal_ramp), plus the sky-side lift; faces looking up or down DEEP.

## Open points (for the owner or the later passes)

- The brief's 36 m LAMP PYLONS at the terrace's outer corners would pierce the marquee (x +-32,
  from L4+16). Suggestion: lamp standards on the terrace stay under 14 m, and two tall lamp
  pylons stand on their own corbels in front of the front pylons (x +-52), above the marquee.
- THE PROMENADE (pass 3, mine): not built; the terrace's south rail leaves the 14 m opening for it
  (Plan.PROMENADE_HALF). The install's checker: the opening today leads out over the open canyon;
  harmless until the terrace gets walk colliders. Pass 3 meets it with the promenade or closes it.
  The hotel's landing deck edge: build to world d -33 unless hotel/NOTES.md states otherwise.
- DONE in pass 2 (broad masses; the lyre's gap still to be checked against the sky from a city
  view: no city view shows the head against open sky). Was: APOLLO is spindly at 600 m (9.6 m robe, 2.2 m arm, 1.4 m
  lyre horns) and with the raised arm reads close to a Liberty figure. Pass 6: shoulders and cloak
  12-14 m, arm 3.5-4 m thick, the lyre 8 x 10 m with 2.5 m horns held clear of the body at chest
  height (its gap must show against the sky), a plinth about 20 m wide; check from `street_600`.
- DONE in pass 2 (the drum rises clear of the screen; see above). Was: the DRUM barely shows: from the front not at all (its lid 372..392 is under the
  412 screen), from the corners only as a small bulge, and its lid (DEEP) shows as a dark wedge
  between screen and fly tower in corner_mid / east_mid. Lowering the taluses (FLANK_IN_H) would
  make them shallower than 60 deg and DEEP again. Pass 2: either run the talus round the drum's
  base as a continuous plinth course, or lift the drum's back edge; the two lit drum slits will
  mark the curve from far away. Owner call whether three parts must read.
- The lift slot reads only as a dark cut at massing: pass 4 gives it the lit surround at each stop
  and the cab; pass 3 the portal's lit frame and the box office's lit window.
- The trunk (450 m) dominates the far views as with every building here; in the open world it
  stands in fog.

## What each later pass must do

- PASS 2 (DONE 2026-12-10, see "State after pass 2"), body and side faces: split massing.gd into foot / house / fly / front (plan.gd PARTS);
  one composition per side face: east = the drum flank with its slits (the lift is on the front now), west =
  the dock below + drum slits, north = the fly tower's sheer back with its channel only. Drum:
  five tall box-corridor slits 3 x 80 m round the curve, two lit (seen from both sides). Screen
  front: calm stone; at most one big feature on the attic above the arch (no repeated relief).
  Podium bays: calm; maybe broad flutes as press/regions/body.gd, NOT on every bay.
- PASS 3, entrance and signs: seven glass doors 6 x 12 at the arch's foot under the marquee
  (keep them inside x +-30: the portals stand at x +-33..45 in front of the outer bays); the
  marquee's dot-matrix line (Letters.dots, e.g. TONIGHT LA NOTTE NERA); railings from the real
  walkable edges (terrace, arms, the arms' ends at the portals) with the promenade opening; car bay
  markings (dark, never red) on Plan.car_bay(), nothing on walk_axis; the box office (west portal);
  lamp
  pylons (see open points); light on the reveals checked from `entry` and `landing`.
- PASS 4, lower levels: stage door (lit 3 x 6 door, hood slab, one lamp, STAGE DOOR 3 m letters,
  notice case, rails and coved corbels on the ledge and the L2 walk); the porters' landing at L1
  (rails, corbels); scenery dock (roller door 24 x 30, hoist
  beam, caged lamps, truss brackets under the deck, crates as plain dark shapes); lift: lit
  surround at each stop of Plan.lift_stops(), wire Plan.lift_spec() to the shared lift module; trunk cove
  under L1.
- PASS 5, light and figures: lit-share check against the casino (tools/lit_share.py); statue rim
  light (a crossed-plane halo, tower/regions/crown.gd `_halo`); figures with the game's rig on the
  terrace and at the stage door (press/actors/entry_people.gd).
- PASS 6, polish: the statue's forms (keep it a few big planes, one raised arm, legible against
  the sky; no globe or orb on the lyre), open-world install check (build time under 3 s).

## CITY VIEWS (pass 2)

Six poses in the open world: `screenshots/citypass/_data/street/VIEWS_opera.md` (outside the repo).
BEFORE (massing) frames `screenshots/opera_work/city/b3_far, b3_canyon, b2_sky, b2_side, b2_door,
b2_low`; AFTER frames `a_*` with the same poses. There is no 500-700 m view of the building from a
place the player stands: the casino is right east on the same front line, the hotel right across
the 90 m canyon, the canyon closed west at about x -600. The far / sky views look east from the
west end of the main canyon, so the opera stands against the casino, not the sky.

## REQUESTS (shared files)

- none in pass 2.
