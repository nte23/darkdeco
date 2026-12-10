# Walk routes over the foot kit's walks (openworld/tools/walk_check.py)

One "x d" pair per line, world plan coordinates (x east, d north). Start the walker on the first
point at the walk's level (L2, y 80) with --at:

    python openworld/tools/walk_check.py --route foot/routes/courier_south_west.txt --at=270,80.6,-40.9 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l2.txt --at=-10.8,80.6,-49 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l4_ledge.txt --at=-10.2,244.6,-59 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l1_ledge.txt --at=-10.2,0.6,-59 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_l1_dock.txt --at=-139,0.6,-103 --no-keys

- courier_south_west.txt: THE COURIER (lot F3, centre x 225, d 105): the south walk from its east end
  past the lift housing, round the SW corner, up the west walk past the stair door and the stub.
- casino_l2.txt: the casino (lot D3, centre x -75, d 105): the east walk at L2 from the shop at its
  south end past the lift's L2 door (d 59), the face pipe (a squeeze at x -10.1), the lamp, the stair
  door, to its north end (d 85.5). The south walk of direction B is gone (the getaway's face).
- casino_l4_ledge.txt, casino_l1_ledge.txt: the lift's L4 and L1 ledges in front of its doors (reached
  by the lift only; tower/tools/ride_check.gd rides it).
- casino_l1_dock.txt: the cash dock at L1 on the west face (reached by a flying car only).
