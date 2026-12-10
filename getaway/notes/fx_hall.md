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
- lead: add `"cards"` to `EFFECTS` in `getaway/fx/fx.gd`: `const EFFECTS := ["glass", "cards"]`.
- hall set / casino: the static cards and chips on the felt stay in place while the flying ones
  lift off, so the board doubles.
- cast: decision 8 says the players leave the table. In renders without cast the casino's seated
  players are still at the table, and the cards fly around them.
- shots: S12 (from s 19.75) looks past the chandelier and shows only a few cards at the bottom
  edge. If the arc is to carry into S12, its frame needs the area below and behind the chandelier
  at y 2 to 4. The miss slivers are seen only if a shot holds the lowest tier at about s 19.4.
- The thin vertical line under the car / chandelier in S11 is NOT drawn by cards.gd (it is there in
  `nofx_t020.91.png` with no modules loaded). It belongs to the hall set or the stand-in car.
