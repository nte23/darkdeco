# THE FOOT KIT: open points after fix round 2 (2026-12-10)

What the judges of round 1 found that rounds 1 and 2 did NOT fix, and why. The fixed findings are in
the commit messages "Foot kit: fix round 1" and "Foot kit: fix round 2". Frames of round 2:
`screenshots/fix2/` (b_*/c_* after the round's changes, the plain names before them).

## Requests to other files' owners (not this branch's files)

- `station/regions/nav.gd:55`: the end stop `_wall_box(-BRIDGE_HW-0.3, BRIDGE_HW+0.3, BRIDGE_END,
  BRIDGE_END+0.4)` at THE BRIDGE's north end blocks the step from the bridge onto THE COURIER's
  doorstep. Remove or narrow it when the branches meet; then walk bridge -> doorstep -> gallery ->
  lift -> L2 -> footbridge -> square in one route.
- `tower/regions/entry_east.gd` (the stub's south parapet, drawn) and `plaza/regions/nav.gd` (its
  collider): open the casino doorstep stub's SOUTH parapet over x 62.6 .. 66.0 (local), d -8 .. -7.3,
  where the foot's L4 gallery (tower/plan.gd FOOT_GALLERY) meets it. Today the gallery ends there,
  railed and blocked by the parapet (the foot marks it "solid"); open both together, then drop the
  last rect of FOOT_GALLERY_SOLID and add a ledge_open there. Until then the casino lift's L4 stop
  leads along the gallery to the parapet and no further (the owner judge's "can he get there?": not
  yet, at the top). Opening only the collider in plaza/ would leave a drawn parapet he walks through.
- `press/regions/front.gd`: the doorstep's rail beside the gallery reads pale khaki (#45443c) from
  the gallery; the kit's rails are #0c1417. Give the doorstep's rail the dark rail colour.
- `openworld/lift/lift.gd`: `foot/lift_actor.gd` overrides `_build_carriage` and `_build_gate` with
  toned numbers for every foot lift (round 2: the cab's back and side walls darker toward the head);
  the module could take them as options.
- `openworld/tools/walk_check.py`: a route whose last waypoint is reached while falling
  (on_floor false) reports PASS. Fail it, or wait a short settle and check on_floor. Until then read
  the last waypoint's on_floor yourself; foot/routes/casino_l4_housing_probe.txt is a negative check
  that must end stuck.
- `tools/holes.py`: knows only the drift scenes; `--scene press` dies with PermissionError (it opens
  `press` as a config file). The hole test cannot run on the two hosts.

## Minor findings left open

- The casino lift's L1 ledge stands in the arcade bay and leads nowhere. It is kept because
  `tower/tools/ride_check.gd` (not this branch's) rides three stops; drop the stop when the check is
  changed, or open the ledge onto something walkable at L1.
- Keep-outs: stair, lamps, bridge, the lift itself, piers and tiers still do not call `in_keepout` /
  `runs` (the manual now says so). Round 2: a shop on a keep-out is skipped whole (light and figures
  too) and reported.
- The doorstep's colliders in `press/regions/foot_shared.gd` (`_doorstep`) are literals copied from
  front.gd's private numbers (pylons, kiosk, drum, bridge gap); they drift if front.gd changes.
- The hall's great window seen close from THE COURIER's walk is a large flat lit pane (host's).
- The walk's front band crosses THE COURIER's great windows at L2 (they read cut at the walk).
- THE COURIER's west mouth (under the west walk at the footbridge) is below the square's parapet: from
  the square at L2 the face's giant form is the hall's own great windows; the mouth reads from the
  E|F canyon below L2 only.
- The bench arch recipe: heads are flat by default now and the surrounds run down as buttresses
  ("base"), but each arch still stands in a block of mass; from 300 m the bench's upper two read
  as blocks with a mouth. On a host, prefer "base" to the root (THE COURIER's south arch).
- One magenta pixel at a pier edge in the fog (a judge's inside check); not reproduced or isolated.
- The real speeder-boom camera on the narrow walks, bridges and ledges (lead's note 2) is not
  probed in rounds 1 and 2.
