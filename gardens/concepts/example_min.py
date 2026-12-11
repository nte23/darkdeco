#!/usr/bin/env python3
"""example_min.py -- the smallest GARDENS frame: a terrace with a shop, a garden bed, a stair, the backdrop.
Run from the worktree root: python gardens/concepts/example_min.py   (about 15 s)"""
import sys
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")
from layerkit import Kit
from cam import Cam
from gk3d import Scene, backdrop, CONCRETE, FASCIA, PARAPET
import gkflora as gf

kit = Kit("city")
cam = Cam((30.0, 9.0, 40.0), yaw_deg=-35.0, v0=430.0)        # 9 m above the terrace, looking north-west
backdrop(kit, cam, seed=2, lift=60.0)                        # sky, far towers, viaduct (always behind)

sc = Scene(kit, cam, lit_y=-1.0, black_y=-20.0)               # walls below the terrace fall to near-black
sc.floor(-40, 40, 0, 10, 0)                                  # the terrace (y 0), its front edge at z 10
sc.box(-40, 40, -30, 0, 9.6, 10, mat=FASCIA, skip="tbn")     # the wall under it
sc.box(-40, 40, 0, 7, -60, 0, mat=CONCRETE, skip="tbn")      # the next tier: its south wall at z 0
sc.floor(-40, 40, -60, 0, 7)                                 # ... and its roof terrace
sc.stair((-3, 0, 7), (3, 0, 7), 7.0, 7.0, wall_mat=PARAPET)  # climbs north from z 7 to the wall line
sc.rail((-6, 0, 9.85), (40, 0, 9.85))                        # thin railing where no bed guards the edge
sc.wash((14, 1.4, 1.6), 9.0, 1.4)                            # the shop's warm light on floor and wall
sc.flush()                                                   # sort and paint the solids

gf.shopfront(kit, cam, (8, 0, 0.02), (20, 0, 0.02), awning="maroon", inside="cafe", door=False, wash=False)
gf.window(kit, cam, (24, 3.6, 0.02), (1, 0, 0), w_m=1.3, h_m=2.6)
gf.garden_bed(kit, cam, (-30, 0, 9.85), (-8, 0, 9.85), depth_m=1.6, palms=2, lit=0.85, seed=4,
              palm_h=(6.0, 8.0), vine_drop=(1.5, 4.0))                    # vines hang over the terrace edge
gf.garden_bed(kit, cam, (-30, 7, -0.15), (-6, 7, -0.15), depth_m=1.6, palms=1, lit=0.8, seed=9)
for k in range(2):
    gf.bollard(kit, cam, (-3.8 + 7.6 * k, 1.2, 7.3), 0.9)
gf.person(kit, cam, (2, 0, 5), "walker")
gf.person(kit, cam, (-1, 3.5, 3.5), "stairs", flip=True)
gf.person(kit, cam, (12, 0, 3), "walker", flip=True)
kit.render("C:/code/darkdeco/screenshots/gardens/_work/example_min.png")
