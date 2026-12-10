# THE FOOT KIT: open points after fix round 1 (2026-12-10)

What the judges of round 1 found that this round did NOT fix, and why. The fixed findings are in the
commit message "Foot kit: fix round 1".

## Requests to other files' owners (not this branch's files)

- `station/regions/nav.gd:55`: the end stop `_wall_box(-BRIDGE_HW-0.3, BRIDGE_HW+0.3, BRIDGE_END,
  BRIDGE_END+0.4)` at THE BRIDGE's north end blocks the step from the bridge onto THE COURIER's
  doorstep. Remove or narrow it when the branches meet; then walk bridge -> doorstep -> gallery ->
  lift -> L2 -> footbridge -> square in one route.
- `tower/regions/entry_east.gd` (the stub's south parapet, drawn) and `plaza/regions/nav.gd` (its
  collider): open the casino doorstep stub's SOUTH parapet over x 62.6 .. 66.0 (local), d -8 .. -7.3,
  where the foot's L4 gallery (tower/plan.gd FOOT_GALLERY) meets it. Today the gallery ends there,
  railed and blocked by the parapet (the foot marks it "solid"); open both together, then drop the
  last rect of FOOT_GALLERY_SOLID and add a ledge_open there.
- `press/regions/front.gd`: the doorstep's rail beside the gallery reads pale khaki (#45443c) from
  the gallery; the kit's rails are #0c1417. Give the doorstep's rail the dark rail colour.
- `openworld/lift/lift.gd`: the cab's light (a 7 m spill 7.5 m either side of the slot, a crossed
  halo) washed a walk-level housing orange. `foot/lift_actor.gd` overrides `_build_carriage` and
  `_build_gate` with toned numbers for every foot lift; the module could take them as options.
- `openworld/tools/walk_check.py`: a route whose last waypoint is reached while falling
  (on_floor false) reports PASS. Fail it, or wait a short settle and check on_floor.
- `tools/holes.py`: knows only the drift scenes; `--scene press` dies with PermissionError (it opens
  `press` as a config file). The hole test cannot run on the two hosts.

## Minor findings left open

- The casino shop stands right against the lift housing (t 51.5): the walk ends at t 57.4 (the SE
  trunk pipe), so it cannot move 3 m south. With the cab light toned and the pane's light sent out of
  its front (ep 1.0, reach 1.9) the housing beside it stays slate in the frames of this round.
- The casino lift's L1 ledge stands in the arcade bay and leads nowhere. It is kept because
  `tower/tools/ride_check.gd` (not this branch's) rides three stops; drop the stop when the check is
  changed, or open the ledge onto something walkable at L1.
- Keep-outs still bind only some parts: shop, stair, lamps, bridge, piers and tiers do not call
  `in_keepout` / `runs`. The lift's new frame does.
- The doorstep's colliders in `press/regions/foot_shared.gd` (`_doorstep`) are literals copied from
  front.gd's private numbers (pylons, kiosk, drum, bridge gap); they drift if front.gd changes.
- The machine nose in a lit bay can read as a hooded figure; THE COURIER's arches now use a gantry
  and pipes, the casino's host-mode bay still has the nose.
- The hall's great window seen close from THE COURIER's walk is a large flat lit pane (host's).
- The walk's front band crosses THE COURIER's great windows at L2 (they read cut at the walk).
- One magenta pixel at a pier edge in the fog (a judge's inside check); not reproduced or isolated.
- The real speeder-boom camera on the narrow walks, bridges and ledges (lead's note 2) is not
  probed in this round.
