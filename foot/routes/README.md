# Walk routes over the foot kit's walks (openworld/tools/walk_check.py)

One "x d" pair per line, world plan coordinates (x east, d north). Start the walker on the first
point at the walk's level (L2, y 80) with --at:

    python openworld/tools/walk_check.py --route foot/routes/courier_south_west.txt --at=270,80.6,-40.9 --no-keys
    python openworld/tools/walk_check.py --route foot/routes/casino_south_east.txt --at=-125,80.6,-40.0 --no-keys

- courier_south_west.txt: THE COURIER (lot F3, centre x 225, d 105): the south walk from its east end
  past the lift housing, round the SW corner, up the west walk past the stair door and the stub.
- casino_south_east.txt: the casino (lot D3, centre x -75, d 105): the south walk past the face
  pipes, round the SE corner outside the trunk pipe (the corner and the east bulge), up the east walk
  past the lift housing and the east face pipe.
