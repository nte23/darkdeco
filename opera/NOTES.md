# THE ORPHEON: working notes (opera/)

The building's design is in the DESIGN block of `opera/plan.gd`; every shared number is a
constant or function there. The brief this follows is `screenshots/citypass/_data/street/opera.md`
(outside the repo, in the main checkout) and the row bible `BIBLE.md` next to it. Read
`.agents/skills/darkdeco-style/SKILL.md` and `docs/BUILDING_GUIDE.md` before any pass.

## State after pass 1 (plan and massing)

One region, `regions/massing.gd`, with four marked sections (FOOT / HOUSE / FLY / FRONT). Built:
- trunk ground..L1: core +-52, a heavy head band +-57 under L1, buttresses under the podium piers
  (stepped back 2 m above y -260), corner pylons;
- podium L1..L4: wall plane +-55 with piers to +-58 (S/N at x +-12, +-30; E/W at d -38, -12 and
  flanking the lift / dock), 10 x 10 corner pylons; three real recesses with dark backs: the stage
  door (12 x 20, L2, south, on the axis), the scenery dock (24 x 36, 6 m deep, L1, west, d 20..44),
  the lift slot (8 m wide, 6 m deep, east, d 22..30, L1 to the stage wing's roof);
- screen L4..L6: four rings (three 4 m reveals and the screen body), each reveal face darker
  (RING_DARKEN), round head springing at L4+104; the screen's back roof pitched 6 m to the drum;
  front pylons x +-48..58, 1.5 m proud, ground to L6+12;
- glass at d -45: dark solid behind, the lit lower third painted on horizontal strips
  (Plan.glass_col), 6 mullions and 3 transoms (0.9 m); one Light.area source lights the reveals,
  threshold floor, terrace and marquee; it is switched off below the terrace slab (`_s(p)`);
- drum r 40 (centre d -7), lid pitched 372 -> 392 (DEEP), a proud 8 m cornice band; steep taluses
  (69 deg, they read as stone) on each flank where the plan had a bare podium roof;
- fly tower +-34 x d 14..58 to 520, blunt 2 m parapet, a low winch house on the roof, the one deep
  north channel (x +-4, 3 m), the lit fly slit 4 x 90 m from L6 with its light on the south face;
- stage-house wings x 34..58 behind the drum, eave L5+16, lean-to roofs rising to the tower (DEEP);
- APOLLO as a block sketch: plinth 6, robe, torso, head, raised right arm (-x), lyre in the left,
  rim-lit from a slim LIT strip in the front parapet (statue top ~563);
- front: terrace 48 x 12 at L4 (slab 3 m, lit floor grid), plain 1.2 m parapets with the 14 m
  promenade opening on the axis, two stepped brackets; marquee x +-32 from d -68 back to the glass,
  ORPHEON 10 m (press/letters.gd, depth 0.35), lit underside edge; stage-door ledge 18 x 8 at L2;
  the dock's steel deck 24 x 8 at L1.

Checks (2026-12-09): log 0 errors / warnings; build of the region 298 ms (31 476 verts); inside
check 0 magenta pixels over 13 views. Frames: `screenshots/opera_work/views/m3_*.png`.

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
4. Lift: the slot sits on the east face of the podium and of the east stage wing (one vertical
   slot), stops L1, L2, L4, L5 (the flymen's door into the fly tower at L5). The brief's L6 stop is
   on the fly tower's own east face, 24 m further in: not reachable with one straight slot.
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
- THE PROMENADE (bridge to HOTEL VESPER, owner decision): not built; the terrace's south rail
  leaves the 14 m opening for it (Plan.PROMENADE_HALF).
- The far views (front_full etc.) are framed by the template's off-axis camera, so the fly tower
  looks off-centre behind the screen; it is on the axis (see `down`, `mid_front`).
- The trunk (450 m) dominates the far views as with every building here; in the open world it
  stands in fog.

## What each later pass must do

- PASS 2, body and side faces: split massing.gd into foot / house / fly / front (plan.gd PARTS);
  one composition per side face: east = the drum flank with its slits and the lift slot, west =
  the dock below + drum slits, north = the fly tower's sheer back with its channel only. Drum:
  five tall box-corridor slits 3 x 80 m round the curve, two lit (seen from both sides). Screen
  front: calm stone; at most one big feature on the attic above the arch (no repeated relief).
  Podium bays: calm; maybe broad flutes as press/regions/body.gd, NOT on every bay.
- PASS 3, entrance and signs: seven glass doors 6 x 12 at the arch's foot under the marquee; the
  marquee's dot-matrix line (Letters.dots, e.g. TONIGHT LA NOTTE NERA); railings from the real
  walkable edges with the promenade opening; car bay markings (dark, never red); kiosk; lamp
  pylons (see open points); light on the reveals checked from `entry` and `landing`.
- PASS 4, lower levels: stage door (lit 3 x 6 door, hood slab, one lamp, STAGE DOOR 3 m letters,
  notice case, rails and coved corbels on the ledge); scenery dock (roller door 24 x 30, hoist
  beam, caged lamps, truss brackets under the deck, crates as plain dark shapes); lift: lit
  surround at each stop of Plan.lift_stops(), a cab slot for the shared lift module; trunk cove
  under L1.
- PASS 5, light and figures: lit-share check against the casino (tools/lit_share.py); statue rim
  light (a crossed-plane halo, tower/regions/crown.gd `_halo`); figures with the game's rig on the
  terrace and at the stage door (press/actors/entry_people.gd).
- PASS 6, polish: the statue's forms (keep it a few big planes, one raised arm, legible against
  the sky; no globe or orb on the lyre), open-world install check (build time under 3 s).
