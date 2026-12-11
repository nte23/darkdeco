# Hall effects (fx owner, hall): notes

## getaway/fx/cards.gd: THE HOP (cards over the poker table), v2 after the art director's review
Load for renders (until the lead adds "cards" to `getaway/fx/fx.gd` EFFECTS):
`--extra=--gw-mods=res://getaway/fx/cards.gd` (add `car,cast,...` before it as needed).
Once it is in EFFECTS it runs inside the fx dispatcher unchanged (same module shape).

### What it draws
- **T1 hit / pending** (19 pieces):
  - 14 cards: the ones nearest the car's track. Four of them are hero cards (15 x 21 cm), sitting in
    birth slots 2, 5, 8 and 11; the other ten are about 11 x 15.6 cm.
  - 5 chips (r 5 cm).
  - While the car's nose (3 m ahead of the pivot) passes over them, the cards skid flat on the felt.
  - When the point 1.5 m ahead of the pivot passes, they rise. The rise is pushed later in 0.03 s
    steps until no piece comes within 12 cm of the hull box.
  - The rise is ONE diagonal arc: strength w = rnd^1.5 (mostly low), up 2.6 + 4.4 w m/s,
    forward 1.2 + 7 w m/s. The strongest go highest and furthest, so the swarm is densest low and
    thins toward the car's tail.
  - Hero cards go toward +x, the side the cameras stand on, at 2.6 to 3.4 m/s.
- **T1 miss** (29 pieces):
  - The same cards and chips plus 3 whisky glasses, born when the front ploughs the near rim
    (never before `scrape_T1`).
  - The burst is low and sideways: 2.5 to 5 m/s across the track, -1 to 2.5 m/s forward,
    1.3 to 3.2 m/s up. It stays mid-frame in S11.
  - 7 amber slivers fall from the lowest tier at the closest roof pass, gone within 1.4 s.
- **Card look:**
  - Faces are `#d9c59a` lit and `#a8936e` in shade (by how much they face the chandelier). They
    darken to `#6f6250` outside the chandelier's cone (radius 0.9 m at y 5, widening 0.5 m per metre
    down).
  - Backs are ONE oxblood `#6b2a26`, `#4a1f1c` out of the light.
  - A face never turns more than 38 degrees from `SHOW = (0.75, 0.25, 0.6)`: the cards rock and
    precess around it and spin in their own plane.
  - 70 % of the cards (all hero cards) show their face to SHOW, the rest their back. From S11 no
    card is ever edge-on.
  - **Retune SHOW if the hop's cameras move** (today S10 is south-east low, S11 east in profile,
    S12 south high).
- **Dust veil:** one warm `#534237` ellipse (overlay material, 0.25 alpha at the centre, 0 at the
  rim), 0.7 m behind the airborne cards along -SHOW. Its size and turn come from their weighted
  spread, and the weights fade in and out, so it moves smoothly.
- **Landed pieces:**
  - On the felt they stay as cards and chips, until `EVENTS.climb` (23.07).
  - On the floor they dim to `#1e2226` within 0.45 story s.
  - The node hides outside [first birth, s1]: s1 is `climb` if anything lies on the felt, otherwise
    the last settle.

### Purity
- Horizontal: skid `p0 + vs (1 - e^(-6u))/6`, then from u_a `+ vh (1 - e^(-kh u'))/kh + sway`.
- Vertical: `y0 + vt u' + (vy - vt)(1 - e^(-kv u'))/kv`.
- Orientation: a closed form of u (slerp from flat on the felt into flight, and back to flat over
  the last 0.15 s before landing).
- Everything is solved in setup with seeds 7311 (hit) and 9127 (miss). `update(c)` reads only
  `c.s` and `c.q["T1"]`.

### Checks done (2026-12-10, v2)
- Purity: `chk_t021.05.png` (rendered alone) against `sheet_v2b_hit_shot/t021.05.png`: 0 px differ.
- Off outside its span: at t 5 (s 5), `chk_t005.00.png` against `nofx2_t005.00.png` (no modules):
  0 px differ.
- At the hand-over (t 51.997) the hall is not built: the log says "cards: no hall set, effect off".
- No SCRIPT ERROR or Parse Error in the hall frames (t 5, 21.05) or the city frames (t 51.997,
  full and `--gw-city=tower`).
- Comparison v1 / v2: `cmp_v1_v2.png`, posted as `fxhall_03`.

### Wanted from others
- (done: cards is in `fx/fx.gd` EFFECTS; the board no longer doubles, see round 3 below.)
- cast: decision 8 says the players leave the table. In renders without cast the casino's seated
  players are still at the table, and the cards fly around them.
- shots: S12 (from s 19.75) looks past the chandelier and shows only a few cards at the bottom
  edge. If the arc is to carry into S12, its frame needs the area below and behind the chandelier
  at y 2 to 4. The miss slivers are seen only if a shot holds the lowest tier at about s 19.4.
- (done, round 3: the thin vertical line in S11 was the casino's cone-of-haze sheet seen edge-on.)

## Round 3 (owner: inside, 2026-12-10): the hall set's defects and the cards

### The table in parts: `getaway/hall/table.gd` (region gw_table)
- The casino's centerpiece is one mesh per material, so nothing of it could be hidden alone. The
  region builds the centerpiece again from casino/regions/centerpiece.gd itself (inner class
  `Copy extends` it, same calls) in nodes, and hides the casino's own `centerpiece` node:
  `base` (dais, table, chairs), `chandelier` (meta "pivot" = stem head (0, 20, -48.8)),
  `light` (chair shadows + both haze sheets, as the casino draws them), `shadows` (chair shadows
  alone), `dress_keep`, `dress_h`, `dress_m`, `dress_hm` (the felt dressing by which T1 case makes
  it fly; keys board0..4, deck, pot0..4, sc<seat>_<0|1>, sx<seat>, gl<seat>).
- Pixel-equal to the casino's table where nothing flies: t 5 (S02) with and without
  `--hide=gw_table`, no modules: 0 px differ (`nomod_t005.00` / `nomodorig_t005.00`).
- `haze_switch` (process_priority 1001, after the camera): `light` shown while |cos(view, sheet
  normal)| >= 0.45, else `shadows` alone. This removed the thin warm vertical line of S11 (the
  frontal haze sheets seen edge-on): `nocp_t020.91` (centerpiece hidden: no line), `v1_t020.91`.
- Built only when the casino's centerpiece is (`--hide=centerpiece` / `--only`).

### cards.gd changes
- `_places` rows carry a 5th element, the casino item key. `_picked(miss)` (static, cached) is the
  old pick (14 cards, 5 chips, glasses); `pick_keys(miss)` gives the keys for table.gd. The rng
  sequence is unchanged, so the flight is the same as v2.
- `_table_items(miss, s)`: the dressing group of this case is hidden from the case's first birth
  (hit s 18.996, miss s 19.053); until its own birth a picked piece lies drawn at its place.
  Pure in s and T1; release() shows the groups again.
- `_sway(miss, s)`: THE ROOM ANSWERS. The chandelier node swings about its stem head after the
  apex (s 19.3267): 0.010 rad (hit) / 0.024 rad (miss, the roof ticked it), period 2.4 s, damping
  0.55 /s, eased in over 0.25 s. Closed form; identity before the apex and on release.
- SHOW kept at (0.75, 0.25, 0.6): camin's new S10 (dais east rim), S11 (east, z -47.6 to -50.4)
  and S12 (behind the chandelier, south) all lie on that side.

### Hall regions
- window_wall.gd: the side slabs run the recess's full height (SLAB_TOP = Y_TOP, ramp near-black
  to #10171d at the head): no more diagonal "wings" in S13 / S08 (`L2_t023.65`). Held-down tones
  (rings, pier) turn to the stone's hue (l x 0.74 / 1.09 / 1.24) with COOL 0.85: rings measured
  #182126 / #131b20 in S15 (were #1c1f22 / #161a1c, brownish).
- plinth.gd: lit strip #c98547..#93582f (was #ee9b4f..#ba6e36), tread spill 0.4 (0.55), sign letters
  0.085 m #b47643 (0.115 m #e0914b). New display light: a closed elliptical cone from the car's
  footprint (y 1.0, alpha 0) to y 9 (alpha 0), at most 0.13 at y 2.3, colour #754e33, own small
  shader (alpha x |n.v|^1.6) so its outline is soft from every side (`L5_*`). The car owner has a
  short `display_cone` of its own (car_body.gd, 4.9 m down to the roof): together they read as one
  light; either may go.
- south_wall.gd, two hole patches for S11 (camin's lens, long, looking west): a near-black wall at
  x -20.9 from z -36 to the south end (past the door wall's south end, seen at S11's start) and one
  in the entry camera's ray plane past the door wall's north end (-12.0, z -56.3), k 1..1.16 (seen
  at S11's end, z -50.4). Both lie outside the entry frame.
- glass.gd (hall pass only): crazed_mix 0.35 (0.45), crazed_a 0.34 (0.4), tone_hi #4b636d (#5a737d).
  The break's motion and the outside view untouched.

### Checks (frames in screenshots/getaway_work/inside/)
- Hole test, one live run from 0.5 with `--gap-color=#ff00ff --hide=backstop`, 31 frames over
  S01..S15 (t 1.0 .. 26.45): 0 magenta (`HF_*`); before the patches S11 showed a strip at its left
  edge (`H1_t019.80`) and, after the shots owner's new S11, at its right edge (`H2_t020.50`).
- Purity: still `pure_t022.30` against live `L4_t022.30`: 18 px differ by at most 7 (not mine).
- No SCRIPT ERROR / Parse Error in hall frames (t 5, 8, 20.91, 23.65, 26.45), live runs, the
  hand-over `ho_t051.90` (tower city); selftest PASS.

### Still open
- The dark blob low in S13 is the car's reflection in the mirror floor (car owner, board).
- The arc of cards is still small in S11 (most of it rises after S11's frame has passed); S12 sees
  it as specks. Camera work is camin's (board).
- The palest shards round the hole at the break still read a little milky.
