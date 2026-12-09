# THE MONTFORT (scene `apartments`): working notes

Read `apartments/plan.gd` (DESIGN block and every shared number) first, then this file.
Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/apartments.md` (a proposal to the owner),
the row: `BIBLE.md` beside it. Style: `.agents/skills/darkdeco-style/SKILL.md`, `docs/BUILDING_GUIDE.md`.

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
8. **(fix round) The mansard is the silhouette's step: ONE steep pitch, 72 m high** (from the cornice top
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

**Pass 2: body and side faces.** Split `massing.gd` into `base.gd`, `block.gd`, `tower.gd`,
`crown.gd`, `front.gd`, and later `nav.gd` (see PARTS in plan.gd: floors and colliders for the terrace,
the ledge, the apron, the court floor, each gallery and the garden, from the same rects as the rails) (list them in `scene.gd` REGIONS, delete massing). Tower: the oriels' cant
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
a parked car. The lift: the lit surrounds at each stop (`Plan.lift_stop_ys()`), the galleries'
rails and the doorways (`Plan.gallery_rects()`), the gate in the garden parapet at L8, the cab (shared
lift module `openworld/lift/lift.gd`, spec `Plan.lift_spec()`, slot `Plan.lift_slot()`). The trunk stays plain.

**Pass 5: light and figures.** The murder pane with its drawn shade, the warm falloff onto the
oriel's sides (needs the source slightly in front of the glass plane), the garden glow and three
garden lamps, the terrace lamps; figures from `scripts/actors/person_rig.gd` only (the doorman,
a chauffeur, a maid, a delivery boy), never behind glass.

**Pass 6: polish.** Lit share check, inside check 0, log 0, the open-world tone (`--apartments-tone`
after install), build time under 3 s, the views sheet.
