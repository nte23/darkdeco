# ESTREL & CIE (scene `auction`): working notes

Brief: `C:/code/darkdeco/screenshots/citypass/_data/street/auction.md` (row: `BIBLE.md` there).
Every dimension lives in `plan.gd` (DESIGN block at the top). This file holds decisions, open points
and the job of each later pass. Six passes: 1 plan + massing (done), 2 body and side faces,
3 entrance and signs, 4 lower levels, 5 light and figures, 6 polish.

## State after pass 1 (massing)
- One region `regions/massing.gd`, marked PODIUM / BODY / ROOF / FRONT. It already has: chamfered
  trunk (ground..L1) with two shallow buttress piers per face and a sloped-head buttress per chamfer;
  chamfered podium (L1..L4) with two giant piers per face, a dark channel on each chamfer face, the
  L2 shop recess (lit shopfront), the L1 dock mouth (glowing back), the lift notch; the body
  (L4..L5) set back 16 m in front / 8 m elsewhere, door frame as three nested 2 m reveals with the
  door and salon window lit at the back, four lit chamfer slits in reveals, front pylons, two piers on
  each other face; rim skirts (lead lean-tos, DEEP) round sides and back ending in gables at the
  terrace and inside the lift tower; the lift tower (east, d -10..10) with the slot up to L5 + 8 and
  a solid head to L5 + 14; lead roofs pitched 12 m up to the plinth; lantern (octagon 34 m across,
  glass 22 m, eight stone corner piers) and lid, top 360; terrace parapet with the 16 m car opening;
  two lit vitrines closing the terrace ends; shop ledge slab; dock deck and hood; ESTREL 9 m letters.
- Painted light: `_lights()` builds Light.area sources (slits, salon, door, sign band, shop, dock
  mouth, eight lantern faces, vitrines). `rect()` cuts a face into cells only where a source reaches
  (that keeps build time at ~1.5 s, 150 k verts). Keep that rule when adding sources.
- Checks pass 1: log errors/warnings 0 on all 14 views; inside check 0 magenta pixels (all views);
  `[world] built region massing ... (1500 ms)` in the design scene.

## Decisions taken where the brief was open
- Lantern 34 m across, 22 m of glass (brief 30 / 24): 30 read too small at front_full. Top = 360
  (brief "lid 356").
- Roof: the brief's "four lean-tos" are eight planar planes (the body is chamfered), a 12 m rise:
  a low hip that reads as lead from above and is invisible from the street (not a pyramid: it ends
  at a 40 m plinth, the lantern dominates).
- Vitrines run from the parapet back to the body's front (x +-28..40, 12 x 16 x 16), so the
  terrace ends are closed by glass, no rail needed there; walkable terrace = x +-28, 16 deep.
- The lift could not run in one plane through the setback, so a LIFT TOWER fills the east setback
  from L4 (flush with the podium face); the slot is a notch in the plan outline (continuous L1 to
  L5 + 8, floored at L1).
- Front pylons stop 2 m under the sign band (the letters are 49 m wide, wider than the pylons'
  spacing); the band runs plain across the front.
- Two giant piers per podium face at +-16 (6 wide, 2.5 proud) and a dark channel per chamfer: the
  strong verticals of the long podium wall, calm stone between.

## Open points / risks (for the judges and the owner)
- From front_full (ground -450) the whole thing still reads as a slim fluted shaft with a lit
  jewel-box head; the "broad low" character only shows from the street levels and above. The
  distinguishing read at 600 m is the top 120 m: chamfered box, lit corner slits, ESTREL, lantern.
- The lift slot hardly reads in `lift_east` (dark on dark at 420 m); pass 4 must give it lit stop
  surrounds and a lit cab.
- The brief's bridge socket on the terrace's local-east end is blocked by the east vitrine. If the
  flight-deck bridge is ever wanted, shorten that vitrine.
- Small strip x 34..40 between the vitrine's back corner and the skirt gable: inside the vitrine
  solid now; check when the terrace gets its nav floor.
- The east and west body faces carry only two piers; the north (world east) face still needs its one
  composition (the three cutters' window runs).

## What each later pass must do
- PASS 2 body and side faces: split massing.gd into `podium.gd`, `body.gd`, `roof.gd`, `front.gd`
  (same helpers, shared `_lights`) and list them in `scene.gd`. One composition per side face:
  local north = three tall window runs (cutters' workshop, one lit); local east = one tall blind
  recessed panel over the lift tower; local west = blind above the dock. Lead roof: a few standing
  seams (big, not many), a cornice/eave line at L5. Lantern: proper corner piers proud, thin bars,
  the lid's soffit lit by the glass.
- PASS 3 entrance and signs: bronze canopy (CANOPY_*) over the landing, two lamp standards, bronze
  door leaves, reveals stepped in stone, salon window two thin bars, ESTREL with its glow on the
  band (press/regions/top.gd `_sign` style), marker lamps of the landing, terrace parapet as rails
  per AGENTS.md (opening on the axis, joined to the vitrines), vitrine lids.
- PASS 4 lower levels: shop (awning, grille, gooseneck lamp, ledge rails, coved corbels, a one-storey
  stair); armoured dock (sally-port hood detail, the round strongroom door VAULT_D in a square stone
  frame, six parts at most, guard lamps, armoured van, deck rails); lift: lit surround at each stop
  in LIFT_STOPS, the roof walk 10 x 6 at L5 beside the head house, the shared lift module's cab.
- PASS 5 light and figures: falloff round every lit thing (terrace floor, vitrine light on the
  parapet, slit light on the chamfer faces), doorman + clients + guards from `person_rig.gd`
  (`press/actors/entry_people.gd`), lit-share check (`tools/lit_share.py`) against the casino.
- PASS 6 polish: 600 m read, open-world tone check (`--auction-tone`), build time, views.
