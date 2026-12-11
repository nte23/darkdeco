# THE ORPHEON: working notes (opera/)

The building's design is in the DESIGN block of `opera/plan.gd`; every shared number is a
constant or function there. The brief this follows is `screenshots/citypass/_data/street/opera.md`
(outside the repo, in the main checkout) and the row bible `BIBLE.md` next to it. Read
`.agents/skills/darkdeco-style/SKILL.md` and `docs/BUILDING_GUIDE.md` before any pass.

## Pass 5, fix round 1 after the gate (two judges, city frames), 2026-12-10

Fixed (code: front.gd, part.gd, plan.gd, actors/entry_people.gd; DESIGN block "pass 5 fix round 1"):
- SOFFIT (major): the coffers are dark sunken squares (#0b1115, a step under the ribs); the only light
  is one soft wash over each open door (front.gd soffit_wash: gone 2 m past the jambs, 4 m out from
  the screen). City eye frame f5/h_eye.png: no lit grid; one warm band over the three doors.
- JAMBS AND POSTS (major + minor): the screen's FRONT face takes each open door's light within 1.1 m of
  its edge, hottest at leaf height, gone 5 m above (jamb_k); posts next to open doors are cut 4 columns
  wide. Post 0.3 m from door 1's edge: #181f23 -> #5e4431; post middle stays slate; 2 m out #191e22.
  The lamps add a faint broad glow (k 0.07, 4.5 m) on the screen behind them (lamp_spill).
- RUNNER (minor): the middle door's pool on it, deep red-brown, warm at the threshold, dark by ~10 m.
- ARCH GLASS (minor + part of the far major): over the marquee the glow is hot for 4 m, LIT_LOW by
  10 m, dark by L4 + 46 (GLASS_GLOW_H); the bars' warm edge ends at L4 + 46; the arch light source sits
  at L4 + 37. LIT SHARE mid_front 2.57 % (was 3.19; casino 2.70), front_full 0.64 % (was 0.77; casino 1.26).
- FAR FOCAL (major, NOT reached): fly slit 6 m wide (was 4) and hot over its lower half; a hot
  PLINTH_GLOW panel (10 x 1.4 m) with a halo in the plinth's face under APOLLO. front_full fell anyway
  (the trimmed glass glow outweighs them). In the city 'far' pose the opera's WEST side is what shows
  (the judge read it as the B3 neighbour; the diff of my frames shows those pixels change with my
  side-face edits): its tall lit stair strip in the new channel and the drum slit carry the far read
  there now (f5/g_far.png). A real fix of front_full needs more lit area than the judges allowed
  (e.g. two tall strips on the front pylons, as the casino flanks its portal): owner / gate call.
- SIDE FACES (two majors): each screen side face is cut by ONE full-height CHANNEL (SIDE_CH d -41.5 ..
  -34.5, 5 m deep, from a 10 m sill to the screen's back roof at 390), its back painted dark
  (side_back_col), its walls dark (side_ch_col), the stair run moved onto its back in its north half
  (SIDE_RUN_D -36.6, visible from the south-west) and lit 62 m tall (SIDE_LIT west 36..98, east 50..104);
  the two flanking piers broad and full height with edge strips; east / west faces lean to DEEP by
  0.5 at L4, none at L6 (SIDE_LOW_DARK in Plan.stone_col). City f5/g_sideH.png.
- APOLLO (two majors, PARTLY): the kithara is a LYRE outline (part.gd _lyre, LYRE_*): a broad sound box
  with a dipping top, two horns bowing out and flaring at the tips, a yoke: sky through a U. Its plane
  faces SOUTH-EAST (the city's views of him come from 35 .. 55 deg east of his axis), held out at his
  left side (APOLLO_LYRE x 16.5, foot 3.5 m over the plinth) so the head stands clear above it. Head: a
  chamfered octagon tapering and leaning forward; cloak a trapezoid onto the lower plinth step (+-9.8);
  statue darker (BRONZE toward DEEP 0.45) with a cool lift on sky-facing faces. City 'apollo' pose:
  robed figure, head, lyre with a U. Design apollo_s4 / apollo_e: the U shows from the south beside the
  body; from the east the lyre stands in front of the body (the U frame reads, the sky through it only
  partly). NOT SOLVED: in the 'head' pose the statue still stands against a fog-lit tower far behind
  (not ours), so the U shows that tower, not sky; it is darker than it now, the outline reads weakly.
- LIFT PORTAL (minor): a gate at the slot's mouth: two shut bronze leaves 4.4 m, lit seam, push rails,
  transom bar; the lit portal round it stays the giant part. The lift module replaces it later.
- DOORMAN (minor): turned three-quarters to the middle door (yaw -0.45), his key from the door behind
  him (FIGURES 4th value, key x 3.2): dark silhouette, thin rim (f5/h_fig_crop.png). Keys are turned
  into world space after install (entry_people.gd _apply_keys, the club's fix; the opera stands
  unturned, so no change today).
- BUILD TIME (minor): the porch floor fine only where a source reaches (part.gd _porch_grid); points
  above L4 + 40 / + 104 evaluate only the sources that reach them (srcs_mid / srcs_high; the near
  sources are exactly 0 there, Light.CUT_B): frames before / after identical (max 3/255 in canyonH);
  the side channel and piers use the few side cuts (_side_cuts). City builds this round: 1059 .. 1204 ms,
  median 1091 ms over 10 renders (house ~301 ms, was 331 .. 376).

LIGHT SAMPLES, city eye frame f5/h_eye.png (36 m from the doors; floor on door 1's axis; wall at L4 + 2
on the screen, measured from the outermost open door's edge). Casino values as in the pass-5 table.
| from the door | floor before | floor after | wall after | casino floor | casino wall |
|---|---|---|---|---|---|
| 0.3 m (jamb) | - | - | #5e4431 (before #181f23) | - | - |
| 2 m | #ce8a48 | #cf8a48 | #191e22 | #735135 | #9c6e47 (lit pier) |
| 6 m | #77502f | #77512f | #121a1f | #664933 | #0c1317 |
| 12 m | #231c19 | #231c1a | #131b20 | #5d4432 | #11191d |
| 20 m | #141110 | #15100e | #182126 | #5a4331 | #11181e |
| 30 m | #131517 | #131517 | off-frame | (n/a) | #765842 |
(The floor was already fixed in pass 5; this round changed the soffit, jambs and runner.)

LETTERS (unchanged, all south face): ORPHEON 9 m (marquee, the one large name); dot line 2.9 m;
LIFT 1.0 m; BOX OFFICE 0.9 m; SOLD OUT 0.36 m, TUTTO ESAURITO 0.2 m. DOOR LEAVES: code LEAF_H 4.4 m
(open doors, shut doors, and now the lift gate); city frame (pass-5 measure) 4.35 m.

Checks: design views run f5r (25 views) 0 log errors, inside check 0 magenta pixels; city renders 0
error lines; WALK opera/routes/p5_walk.txt (other five off): WALK PASS, 25 waypoints, falls 0 (nav.gd
and the rail runs unchanged, so the 11 push tests of pass 5 were not re-run). Frames:
screenshots/opera_work/f5/ (a_ .. h_), views f1a_*, f5r_*; sheet street_opera_05_gate.png.

Minors left: the post middle reads mid-brown at 25 m where the doorman's shadow lies; the head pose's
background tower; front_full (above); the east view of the lyre.

## Pass 5 of 6: the public face brought toward the casino's level, 2026-12-10

Done (code: front.gd, part.gd, plan.gd, nav.gd; DESIGN block "pass 5"):
- DOOR SCALE: every door leaf is Plan.LEAF_H = 4.4 m (were 9.5 m: about four figures). Open doors:
  two leaves (centre mullion), a push rail across each at 1.05 m, a bronze transom bar 0.5 m, a
  glass column with two slim bars up to the fan's transom at L4 + 9.5, the sunburst fan above (the
  door's one motif, unchanged). Shut doors: 4.4 m leaves with a dim seam, a transom bar, push rails,
  dark glass above. Measured in the city eye-height frame (p5/c2_eye.png): the leaf is 133 px at
  30.6 px/m = 4.35 m, about 2.4 figure heights (a figure 61 px at its own depth).
- LIGHT AT EYE HEIGHT: the porch (under the marquee, on the terrace and arms) takes only the near
  sources (part.gd srcs_porch: the three doors at leaf height with reach 3.4, the lamps, the box
  office, the lift, the marquee edge now 0.35 / reach 4.5): the arch light 30 m up and the old
  marquee edge (0.8 / reach 12) painted the whole porch and the door screen one even orange.
  The painted pools are narrower and die within ~10 m; the coffers glow only over the open doors.
  Samples (city eye frame, floor in front of door +1; wall on the door screen at L4 + 2): see the
  table below.
- THE ARCH GLASS: over the marquee ONE WARM DEPTH (Plan.glass_col(y, x)): hot right over the
  marquee on the axis, LIT_LOW by L4 + 46, dark by L4 + 56, darker toward the jambs; the bars there
  are warm-edged (bar_col), so no row of tall lit panes. Lit share mid_front 3.19 % (was 2.36),
  front_full 0.77 % (was 0.52); casino 2.70 / 1.26.
- THE FLY TOWER: each face a composition of broad piers 1.4 m proud between 3 m channels whose
  backs are painted dark (channel_col), N from L4, E / W from under the wings' slope, S from under
  the drum lid (the slit in the middle, the piers take its glow); a heavy blunt head band 14 m,
  2.2 m proud (slit now 465 .. 502). No setbacks, no lit band.
- APOLLO: the raised arm is gone. A robed mass with a CLOAK falling from the shoulders to the plinth,
  a head 5.4 x 6.5 m, and a KITHARA 11 x 19 m held upright against his left side, its plane facing
  south (its U and the sky through it show from the south beside the body; from the east it lies
  edge-on inside his outline); the right forearm crosses to the strings. Design views apollo_s4 /
  apollo_e (400 m) and the city 'head' frame: a robed figure with a lyre from the south, a robed
  figure from the east; no fingers.
- STONE: a stronger height ramp (teal_ramp 0 / 0.06 / 0.16 / 0.36 at L6 / 0.56 at the fly top) and
  wider, lighter corner strips (EDGE_W 1.2, EDGE_MIX 0.55). A small change in the city frames.
- THE BENCH moved against the terrace's south rail (x -15.5 .. -11, d -69.5 .. -68.3): the walk
  terrace -> west arm -> box office passes (walk check).
- LORE at the door (letters under 1.2 m, figures from the rig only):
  - THE DOORMAN, a rig figure on the post beside the middle door: the Orpheon is a subscribers'
    house with a guarded door (and he gives the leaves their scale).
  - THE EASEL at the box office on the west arm: SOLD OUT (0.36 m) / TUTTO ESAURITO (0.2 m): first
    nights here sell out; the street comes for the boxes, not the music.
- THE PROMENADE with the hotel on (city frame p5/c1_prom.png): both rails run to the hotel deck's
  stone posts at its edge, no gap seen; walked to world d -31.5 (hotel off in the walk run).
- The screen's parapet and slate roof seen from above the front (p5/c1_roof.png): a calm pitched
  slope between the parapet and the drum's segmented lid, no black band.

LETTERS (all on the south face): ORPHEON 9 m (marquee, the one large name); the dot line 2.9 m
(7 dots x 0.42, a programme line, not a name); LIFT 1.0 m (east portal); BOX OFFICE 0.9 m (west
portal); SOLD OUT 0.36 m and TUTTO ESAURITO 0.2 m (easel, west arm). No small ORPHEON at the door.

LIGHT SAMPLES (sRGB):
| from the door | floor, ORPHEON before | floor, ORPHEON after | wall, after | casino floor | casino wall |
|---|---|---|---|---|---|
| 2 m | #f4a95e | #f4a95e | #191f24 (post by the door) | #735135 | #9c6e47 (lit pier) |
| 6 m | #c68446 | #966537 | #172128 | #664933 | #0c1317 |
| 12 m | #6a472b | #402d22 | #19242b | #5d4432 | #11191d |
| 20 m | #533a28 | #241f1d | #1c272e | #5a4331 | #11181e |
| 30 m | (n/a) | #161c1f (eyefar) | #2f3d45 (arch foot) | (n/a) | #765842 (lit pier) |
Wall before (before_eye, 2 m from the door): #3c312b. Casino positions are estimated by eye in
tower_door.png (no pose known); its floor stays a warm brown to the frame's foot.

Checks (2026-12-10, pass 5): design views (25, run p5f) 0 log errors / warnings; inside check 0
magenta pixels over all 25 views; LIT SHARE mid_front 3.19 %, front_full 0.77 % (casino 2.70 / 1.26);
open-world build 1086 / 1092 / 1115 ms in the last three city renders (median 1092 ms; budget 1.2 s;
was 929 .. 1060); city renders 0 error lines. WALK (opera/routes/p5_walk.txt, the other five off):
car bay -> door -> lift door -> east arm -> terrace -> promenade to world d -31.5 and back -> west
arm -> box office -> past the moved bench -> door: WALK PASS, 25 waypoints, falls 0. PUSH TESTS
(opera/routes/p5_push_*.txt, each ends beyond a rail; stuck = held): lift slot mouth, both arms'
south rails, both arms' ends on the pylons, the terrace's south rail east and west, both terrace
ends, the promenade's east and west rails: all 11 held (stuck 0.4 .. 0.6 m inside the rail line).
Frames: screenshots/opera_work/p5/ (before_eye, c1_*, c2_*), views p5a_* / p5f_*.

Still weak / not done in pass 5:
- mid_front lit share 3.19 % is above the casino's 2.70 (the warm depth over the marquee); the far
  read front_full 0.77 % is still below the casino's 1.26.
- The side faces changed only in paint (gradient, edges): the screen's side face is still one big
  calm plane with one run; no new big form there.
- The floor at 12 m (the marquee's front edge) still carries some warmth (#402d22).
- The doorman stands with his back to the light, his rim is faint.
- The easel stands in the terrace_arms keep-out (3.4 m of the 5 m arm stay free).
- No BEFORE frame of the far-back door view (c2_eyefar) exists; BEFORE | AFTER is the eye-height pair.

## Fix round after the public-face gate (passes 2 + 3 judged in the city), 2026-12-10

Fixed at the cause:
- THE DOOR (major): the black patches on the porch floor were Z-FIGHTING, not the grid: the
  podium's top faces (foot.gd) lie exactly at L4 under the porch. The porch floor now lies
  Plan.PORCH_LIFT (4 cm) above them, as a fine grid (92 x 14) with a painted POOL fanning out of each
  open door (part.gd porch_col); the runner and the figures' shadows sit above it. The pale slab at
  the west lamp was the lamp's 1.4 m STONE base (unlit teal on a warm floor): the lamps are now all
  dark bronze (stepped foot, slim shaft, collar, slim lantern, an overhanging cap, a finial; also
  the promenade's). Each open door: a slim bronze frame, a centre mullion (two leaves), a push rail,
  a transom at L4 + 9.5 and over it THE DOOR'S ONE MOTIF, a lit SUNBURST FAN (9 dark rays from a
  hot half hub) up to L4 + 15.2 (front.gd _open_door). The marquee soffit is a dark ceiling with
  lit COFFERS (1.7 m squares on its 3 m grid, hottest over the open doors). Figure shadows are soft
  wedges (dark only along the middle).
- THE NAV (major): nav.gd now blocks both portals' back walls (d -52 .. -50: the lift slot from the
  porch pocket behind the east portal; the box office niche's stone at both ends of the counter),
  and the floor behind the lift portal starts at d -50, not under the wall.
- THE DRUM LID (major): ten lean-to segments fanned from the fly tower's face, every other one a
  step lighter, broad standing seams between them, and the auditorium's VENT HOUSE (a blunt half
  drum r 16, 8 m, louvred, slate top) against the fly tower, from which the fly slit now rises
  (slit 465 .. 508). The flat screen top (the black band from the air) has a proud PARAPET with a
  coping and behind it a low pitched slate roof rising 5.5 m to d -40.
- APOLLO (major, PARTLY): the raised right arm is long (shoulder to hand ~17 m), 17 deg off
  vertical, with a broad flat palm as its continuation; head 4.8 x 6 m; shoulders 14.4 m; the LYRE
  a broad low U (9 x 9 m, 3 m horns flaring out to 14 m across, a yoke) held LOW at the hip; the rim
  strip 10 m (was 24) and dimmer (source 1.0, was 1.6), the robe's gain 0.22 (was 1.0), the
  plinth's 0.3: no lit goblet any more. From the south (design 'apollo') he reads as a robed figure
  with a raised arm and a lyre. NOT SOLVED: from the east (city 'head' and 'apollo') the raised arm
  and the lyre's near horn still read as two fingers of a raised hand. Next try: turn the lyre's
  plane to face south-east, add a cloak fall from the left shoulder so the body is the big mass,
  or hold the lyre against the body (then its gap only shows from the south).
- THE HEAD POSE (major): see VIEWS_opera.md "head" (from the main canyon in front of the casino,
  looking west-north-west up at the fly tower: the only pose found where the head and APOLLO stand
  against open sky; from the west every high pose ends inside or behind the towers of B3 / B4).
- Minors done now: the marquee has a stepped top fascia and one thin lit rim (on that step over the
  name and down both ends of its front); the tie rods are 0.32 m and DEEP; the arch glass's bars
  fade to dark on dark above L4 + 46 .. 66 (bar_col); the drum's heights come from the screen's top
  (Plan.drum_upper_y(), drum_slit_y(); no more 392 - 244).

Checks (2026-12-10, fix round): design views 0 log errors; inside check 0 magenta pixels (corner_full,
corner_mid, entry, landing, lift, porch, lid, apollo; runs f4 / f5); city renders 0 error lines;
open-world build of the opera 948 .. 1060 ms (house 320 .. 387); LIT SHARE mid_front 2.36 %,
front_full 0.52 % (casino 2.70 / 1.26); tallest letter 9 m (ORPHEON). WALK CHECKS (openworld/tools/
walk_check.py, other five street buildings off): terrace -> porch -> the pocket behind the lift
portal -> toward the slot: stuck at the back wall (local d -49.7), on the floor, no fall (as meant);
terrace -> promenade to world d -29 and back -> porch: all reached, falls 0; porch -> west arm ->
box office niche: PASS. City frames: screenshots/opera_work/city/f3_*.png (head, apollo, far, sky,
canyon, door, side, low).

Minors written down for the polish pass (not done):
- The stone BENCH (x -22.6 .. -21.4, d -63.4 .. -59.2) closes the terrace's west end toward the west
  arm (walk check: stuck there); the arm and the box office are reached only over the porch. Move
  the bench off the line terrace -> arm (e.g. against the terrace's south rail).
- The screen's new parapet and pitched slate roof are not yet seen in a frame from above the front.
- The arch glass's warm band above the marquee reads as a row of tall warm panes between the
  mullions (judge: let it die within ~15 m over the marquee, warm-edged mullions in the warm zone).
  It pulls against the other minor (the far read is weak: front_full 0.59 % vs the casino's 1.26 %).
  Pass 5 has to settle both together: a softer, lower glow behind the letters, plus a brighter
  but smaller focal point.
- The promenade's meeting with the hotel's deck is still unseen in a frame (hotel switched off in
  every city view). Render canyon and side with the hotel on once its deck exists; rails at world
  x -231.85 / -218.15 must join without a gap.
- Apollo from a 40 deg oblique still reads more as a raised arm on a column than a robed figure;
  a cloak fall from the left shoulder would help (pass 6).

## State after pass 3 (the rich door, the landing and the name), 2026-12-10

New regions: `promenade` and `nav` (scene.gd REGIONS); actor `entry_people` (scene.gd ACTORS). The
FRONT section moved out of part.gd into `regions/front.gd`; part.gd now also holds `_rail()`,
`_lamp()`, `_halo()`, `rail_col`, `lantern_col` (shared with the promenade).

Built:
- THE DOOR SCREEN in the arch's foot: dark bronze (BRONZE), L4 .. the marquee's underside, in front
  of the glass (d -46.1 .. -45.1, x +-36), seven doors 6 x 12 between 2.25 m posts
  (Plan.door_x()). The middle three stand OPEN: a painted lit lobby panel (LIT_HOT low, LIT high)
  with a slim transom bar; three Light.area sources there (srcs[4..6]) light the porch floor, the
  posts' sides, the reveals' foot and the marquee's soffit. The outer four are SHUT: dark leaves
  0.5 m inside the screen's face with a 0.22 m lit seam.
- THE MARQUEE: x +-33, so its ends rest on the two portals' inner jambs; two pairs of tie rods from
  its top edge up to the outer reveal's inner side (anchor plates at L4 + 58); the soffit is a lit
  grid (the doors light it), the front 1.6 m of the underside a lit edge.
- THE NAME: ORPHEON once, 9 m (Plan.LETTER_H; was 10 m) at the marquee's underside + 4.4, and ONE
  dot line under it (Plan.DOTS "TONIGHT  LA NOTTE NERA", pitch 0.42 m, 2.9 m tall, ~55 m wide).
  Plates: LIFT 1.0 m (east lintel), BOX OFFICE 0.9 m (west lintel). Tallest letter: 9 m.
- THE DOOR LAMPS: two 9 m lamp standards at x +-10, d -59.6 (either side of the walk axis, right
  under the marquee's front edge), lanterns LIT_HOT, a down-facing source each and a crossed halo.
- THE LIFT'S DOOR at L4 (east portal x 33 .. 45): a 0.6 m LIT_HOT frame round the slot's mouth on
  the jambs' face (in front of their edge strips), a warm overlay fading out over the jambs and the
  lintel, a call lamp with a small halo on the east jamb, LIFT plate. The slot, cab and gates are the
  lift module's (pass 4); the nav blocks the slot's mouth (the module's gate).
- THE BOX OFFICE (west portal niche): a lit window 4.8 x 2.4 over a dark counter, its own small
  source, BOX OFFICE plate.
- THE LANDING: the car bay is now 13 x 8 (x 9.5 .. 22.5, d -69 .. -61; was 15 x 10, the east door
  lamp stands at its inner corner), marked by a dark outline only. A dark RUNNER (x +-2.4) on the
  axis from the terrace's edge to the door screen. The west terrace is filled by a programme
  PILLAR (r 1.6, 7 m, lit poster band on its canyon half only) at x -19.5, d -66 and a stone bench
  along the west end. The arms now run to the arch's outer jamb (x +-48, Plan.arm_x1()), where their
  end rails meet the front pylons' south face (d -59.5): no open gap at x 45 .. 48 any more.
- RAILINGS (front.gd rail_runs(), 0.15 m inside each edge): kerb, middle and top rail (1.2 m), posts
  at most 3 m apart and at every end; terrace south edge with the 14 m opening (rails end at
  x +-6.85), its two ends, the arms' south edges, the arms' ends on the pylons. The promenade's
  rails (x +-6.85) start at the same points, so the corners are joined.
- THE PROMENADE (regions/promenade.gd): deck x +-7, d -70 .. -138 (world d 35 .. -33), a 2.2 m
  slab, its top a floor grid lit by four 7 m lamps (x +-6, d -92 / -116); ONE flat arch: a 10 m
  rib 2.6 m deep, a circular segment springing 34 m under L4 at the opera's podium bay (d -55) and at
  the hotel's face (d -152, built to -154), meeting the deck underside at the middle (d -105,
  world d 0); three slim cross walls a side between rib and deck.
  HOTEL'S DECK EDGE: hotel/NOTES.md says world d -33, opening x -232 .. -218, deck rails end in
  posts at its local x +-7. Built to that. NOTE: my terrace's outer edge is local d -70 = world d
  35 (not 33 as the task text said); the bridge spans 68 m from there.
- NAV (regions/nav.gd): floors: terrace, both arms, the porch (to the door screen; split round the
  lift slot), the promenade to world d -33 and 0.5 m on into the hotel's deck. Blockers: every rail
  run (0.4 m thick, 1.3 m), the door screen, the arch's four stepped jambs each side, the front
  pylons' foot, the portals' jambs, the lift slot's mouth, the box office counter, six lamps, the
  pillar, the bench. Not walked with the detective (no walk check run).
- FIGURES (actors/entry_people.gd, feet in front.gd FIGURES): one walking in through the middle
  door, two talking on the porch, one at the west door lamp; warm rim from the doors; painted floor
  shadows (front.gd _shadows). All in front of the door screen.
- LIGHT: srcs[0] (the arch glass) now sits above the marquee (centre L4 + 42, half height 12,
  intensity 1.0, reach 13; was L4 + 22 / 22 / 2.2 / 20): the door screen covers the glass below.

Checks (2026-12-10): design-scene views (17, run p3c) 0 log errors / warnings; inside check 0
magenta pixels (corner_full, east_full, corner_mid, entry, landing, lift; run p3ic); open-world build
of the opera 800 .. 873 ms over six city renders (foot 64, house 266, fly 118, front 129, promenade
56, nav 0 in one); LIT SHARE mid_front 2.56 % (pass 2: 5.67 %), front_full 0.59 % (casino 2.70 /
1.26). Tallest letter 9 m. City frames: screenshots/opera_work/city/p3_{far,sky,canyon,door,side,low}.png.

Weak / not done (for pass 4 and later):
- The porch floor shows jagged dark patches at the door screen's foot in the door view (vertex
  interpolation of the floor grid where the door sources' plane cuts it): a finer grid in the 3 m
  in front of the screen, or a Paint.spill grid, would smooth it.
- The lanterns are blocky boxes up close (door view); a slimmer lantern with a cap is pass 5 / 6.
- Figures are only a few pixels tall from the canyon view (~95 m); more of them or a group near
  the runner's foot would help the far read.
- The slot above the lift door is a 26 m tall dark void up to the lintel: pass 4 (the lift module's
  cab and gates).
- The promenade was only seen with the hotel switched off (or under construction): its meeting
  with the hotel's deck, rails and brackets (x +-13) is unchecked in a frame.
- The front_full lit share (0.59 %) is half the casino's: from 600 m the arch's lit third reads
  weaker than in pass 2. Pass 5 may lift the glass above the marquee a little.
- No walk check with the detective; colliders only checked by reading the code.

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

- none in pass 5.
- none in pass 2.
- none in pass 3. (For the hotel builder, not a shared file: the promenade meets the deck edge at
  world d -33 with rails at world x -231.85 / -218.15; the hotel deck needs its own walk collider,
  the opera's ends 0.5 m inside it.)
