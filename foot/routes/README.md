# Walk routes over the foot kit's walks (openworld/tools/walk_check.py)

One "x d" pair per line, world plan coordinates (x east, d north). Start the walker on the first
point at the walk's level (L2, y 80) with --at:

    python openworld/tools/walk_check.py --route foot/routes/courier_south_west.txt --at=270,80.6,-40.9 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/courier_l2.txt --at=283,80.6,-42 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/courier_l4.txt --at=183,244.6,-43.1 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l2.txt --at=-10.8,80.6,-49 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l4_ledge.txt --at=-10.2,244.6,-59 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l1_ledge.txt --at=-10.2,0.6,-59 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l1_dock.txt --at=-139,0.6,-103 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/street_courier.txt --at=47.5,80.6,-122.4 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/street_casino.txt --at=47.5,80.6,-122.4 --no-keys

- courier_south_west.txt: THE COURIER (lot F3, centre x 225, d 105): the south walk from its east end
  past the lift housing, round the SW corner, up the west walk past the stair door.
- courier_l2.txt, courier_l4.txt: THE COURIER's south walk at L2 to the lift's door; the L4 gallery
  from the lift's ledge east to THE BRIDGE's doorstep (the station's end stop at THE BRIDGE's north
  end still blocks the last step onto the bridge: station/regions/nav.gd, not this branch's).
- casino_l2.txt: the casino (lot D3, centre x -75, d 105): the east walk at L2 from the shop at its
  south end past the lift's L2 door (d 59), the face pipe (a squeeze at x -10.1), the lamp, the stair
  door, to its north end (d 85.5). The south walk of direction B is gone (the getaway's face).
- casino_l4_ledge.txt: the lift's L4 ledge and the gallery north along the east face to the grand
  entry's doorstep stub (world d 96, at its south parapet: the opening there is a request to the
  tower's owner) and back. casino_l1_ledge.txt: the L1 ledge in the arcade bay (leads nowhere yet).
  Both are reached by the lift only; tower/tools/ride_check.gd rides it.
- casino_l1_dock.txt: the cash dock at L1 on the west face (reached by a flying car only).
- street_courier.txt, street_casino.txt: THE FIRST L2 STREET. From THE PLAZA lift's square door (world
  47.5, 122.4) across the square; street_courier.txt leaves by the east parapet's opening over the
  footbridge across the E|F canyon's mouth (world d 50..53.5) onto THE COURIER's west walk, round its SW
  corner to its lift's L2 door (183, 43.1); street_casino.txt leaves by the west parapet's opening over
  the footbridge across the D|E avenue (world d 75.5..79) onto the casino's east walk, past the face pipe
  to its lift's L2 door (-10.8, 59). The lifts' rides: press/tools/ride_check.gd, tower/tools/ride_check.gd.
- casino_l4_housing_probe.txt: a NEGATIVE check (fix round 2): from the L4 ledge straight west into
  the lift housing. It must end "WALK FAIL: stuck" (the housing is a blocker at every reachable ledge,
  foot/parts/lift.gd); a PASS, or a last position with on_floor=false, means the walker got into the
  shaft. `--route foot/routes/casino_l4_housing_probe.txt --at=-10.2,244.6,-59 --no-keys`
