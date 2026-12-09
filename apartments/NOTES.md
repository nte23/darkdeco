# THE MONTFORT (scene `apartments`): working notes

Read `apartments/plan.gd` (DESIGN block and every shared number) first, then this file.
Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/apartments.md` (a proposal to the owner),
the row: `BIBLE.md` beside it. Style: `.agents/skills/darkdeco-style/SKILL.md`, `docs/BUILDING_GUIDE.md`.

## State after pass 1 (plan and massing)

- Everything is in ONE region, `regions/massing.gd`, with one marked section per part
  (BASE / BLOCK / TOWER / CROWN / FRONT) and its helpers at the bottom (`box`, `box_hole_s`,
  `box_hole_w`, `prism`, `frustum`, `_floor`, `_lit_quad_s`, `_glass_s`, `_halo`, the shadow
  sheets). Build time in the design scene: about 0.2 s (log line `[world] built region massing`).
- Views: `python apartments/tools/views.py --name X` renders 15 views, including one per place:
  `entry_l4`, `landing`, `l2_door`, `garage`, `lift_east`, `murder`. The size constants at the top
  of `tools/views.py` must follow `plan.gd`.
- Frames: `screenshots/apartments_work/views/m3_*.png` (worktree). Posted sheet:
  `C:/code/darkdeco/screenshots/citypass/street_apartments_01_massing.png`.

## Decisions taken in pass 1 (where the brief was open or contradicted itself)

1. **Oriels on a pitch of 11 m (x 0, +-11, +-22), not 14.** With 8 m oriels at +-28 the outer ones
   would stand outside the L6 tower (+-29). Tower B is +-30, so the front corner piers keep 4 m.
2. **Oriels start at L5 + 4 (on the block's cornice), not L4 + 20.** The 30 x 66 door frame at L4
   would collide with the oriels' feet. The L4..L5 plinth is now one continuous storey 112 wide
   (block and tower front flush at d -42) holding the door; the oriels spring from the cornice. The
   "lit glass stair column" is the centre oriel's glass from L5 + 12 to L6 - 4.
3. **The tower starts at L5** (inside the block below it). Only a modelling detail.
4. **The lift: a LIFT COURT** cut into the east side, x 35..56, d -34..-6, open from L1 to the sky
   through base, block, cornice and mansard; on its back wall a SPINE (x 29..37, d -28..-12) from L1
   to L8 + 8 carries the dark SLOT (x 33..37, d -24..-16). One straight vertical shaft serves L1, L2,
   L4, L7 + 12 and L8 and stays visible from the east top to bottom (the east face's one composition).
   Below L6 the slot's back is the court's back wall (x 35), painted DEEP.
5. **Pergola readability:** the brief's five 2 m beams alone read as teeth from 600 m. The oriel
   heads above the parapet are slimmed to 4 m posts, joined by a 4 m front LINTEL and a back lintel
   (the brief's fallback "flat lid" in a lighter form), the 2 x 2 beams on top. Back posts behind
   each oriel, corner posts at the four corners, the tank house 16 x 14 x 32 in the back half.
6. **Canopy 48 x 10 (not 8 x 30)** so MONTFORT in 8 m letters fits on its front edge; the landing
   pad 16 x 10 is EAST of the canopy (centre x 36, d -56..-46), so a car descends clear of the canopy.
7. **Side canyon limits (30 m):** the L2 ledge reaches 8 m, the garage apron 8 m (BIBLE: at most 8 m
   into a side canyon), not the brief's 12.
8. **Mansard:** a steep lower pitch (34 m, 9 m in) all round, the court cut out, and a shallow
   upper pitch (12 m, 14 m in) behind the tower. Slate darker than any wall.
9. **Stone:** `Plan.stone_col` adds a lean toward the city teal with height on top of the shared
   gradient (as THE COURIER's body does), so the tall plain base is not one flat value.
10. Side piers: the base's west face has two piers (d +-34, the garage between), the east one
    (d +30, the court is its composition), the back two (x +-14); they run L1..L5 unbroken. The
    front piers (x +-14) stop under the terrace fascia.

## Open points (for the owner or a later pass)

- The upper mansard's top (about 69 x 34 m at 356 behind the tower) and the lower pitch's tops in
  front of the wings (13 x 28 m each side at 344) are flat and DEEP. Not seen from street level;
  from the air they read as dark roof. A later pass may fill them (dormers, chimney stacks sized to
  the building, a skylight) but must not make a pyramid.
- From 600 m the tall plain base (L1..L5, 316 m) dominates; the identity is carried by the dark
  mansard shoulders, the oriel stripes, the flat open crown, the murder window. Judges should check
  whether the tower needs to read slimmer (an option: HALF_TOWER_B 28 and the outer oriels at +-21).
- Lot B2 and the canyon widths round it were taken from the brief; not checked in the open world.

## What each later pass must do

**Pass 2: body and side faces.** Split `massing.gd` into `base.gd`, `block.gd`, `tower.gd`,
`crown.gd`, `front.gd` (list them in `scene.gd` REGIONS, delete massing). Tower: the oriels' cant
faces with one or two vertical glass slits each, a few transoms on the dark glass (no grid), 3-4
dim panes in the oriels (LIT, low), the side faces' composition (west: the servants' stair as one
tall stack of deep slots, dim; east: the spine's lit surrounds at each stop), the back's light well.
Block and base: calm stone; one composition per face (no relief repeated on every pier). Keep the
lit share well under the casino's (`tools/lit_share.py`).

**Pass 3: the entrance and signs.** The door frame's reveals as real stepped stone (bronze edges),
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
a parked car. The lift: the lit surrounds at each stop (`Plan.lift_stop_ys()`), the cab (shared
lift module; slot `Plan.lift_slot()`). The trunk stays plain.

**Pass 5: light and figures.** The murder pane with its drawn shade, the warm falloff onto the
oriel's sides (needs the source slightly in front of the glass plane), the garden glow and three
garden lamps, the terrace lamps; figures from `scripts/actors/person_rig.gd` only (the doorman,
a chauffeur, a maid, a delivery boy), never behind glass.

**Pass 6: polish.** Lit share check, inside check 0, log 0, the open-world tone (`--apartments-tone`
after install), build time under 3 s, the views sheet.
