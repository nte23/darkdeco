#!/usr/bin/env python3
"""gkflora_test.py -- the test sheet of gkflora.py on plain concrete (no gk3d needed).

    python gardens/concepts/gkflora_test.py [OUT.png]

A terrace (floor y 0, d 40-62) under a wall (d 62) with shops and windows, a stair with
bollards, a garden bed with vines over the terrace edge, a row of 12 m palms (feather, fan,
banana) at d 58, the same row at d 150 on an upper terrace, dark palm silhouettes against the
sky, a cafe, people, a palm house at about 50 m and one at 600 m.
"""
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

from layerkit import Kit, mix  # noqa: E402
from cam import Cam  # noqa: E402
import gkflora as gf  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else "C:/code/darkdeco/screenshots/gardens/_work/gkflora_test.png"


def box_front(kit, cam, x0, x1, y0, y1, z, fill, zoff=0.0):
    return gf.quad3d(kit, cam, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], fill, zoff=zoff)


def floor(kit, cam, x0, x1, z0, z1, y, fill, at="max"):
    return gf.quad3d(kit, cam, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], fill, at=at)


def stair(kit, cam, x0, x1, za, zb, ya, yb, n):
    """steps climbing from (za, ya) to (zb, yb) (zb < za: away from the camera)."""
    run = (za - zb) / n
    rise = (yb - ya) / n
    for i in range(n):
        z = za - i * run
        y = ya + i * rise
        d = cam.depth((0, 0, z))
        gf.quad3d(kit, cam, [(x0, y, z), (x1, y, z), (x1, y + rise, z), (x0, y + rise, z)],
                  (gf.hz("#3c3d3d", d), gf.hz("#2e3030", d)), z=d - 0.001)
        gf.quad3d(kit, cam, [(x0, y + rise, z), (x1, y + rise, z), (x1, y + rise, z - run), (x0, y + rise, z - run)],
                  (gf.hz("#4c4a48", d), gf.hz("#5a5049", d)), z=d - 0.0005)
    # cheek walls
    for xc in (x0 - 0.5, x1):
        pts = [(xc, ya, za), (xc, yb, zb), (xc, yb + 1.0, zb), (xc, ya + 1.0, za)]
        gf.quad3d(kit, cam, [(xc, ya + 1.0, za), (xc + 0.5, ya + 1.0, za), (xc + 0.5, yb + 1.0, zb), (xc, yb + 1.0, zb)],
                  gf.hz("#4a4847", 50), at="min", zoff=-0.01)
        gf.quad3d(kit, cam, [(xc, ya, za), (xc + 0.5, ya, za), (xc + 0.5, ya + 1.0, za), (xc, ya + 1.0, za)],
                  "#2a2c2c", at="min", zoff=-0.012)
        if xc > x0:
            gf.quad3d(kit, cam, [(xc + 0.5, ya, za), (xc + 0.5, yb, zb), (xc + 0.5, yb + 1, zb), (xc + 0.5, ya + 1, za)],
                      ("#3a3c3d", "#2a2c2c"), at="min", zoff=-0.011)


def main():
    t0 = time.time()
    import numpy as np
    kit = Kit("city")
    cam = Cam((0.0, 12.0, -18.0), 0.0, 1000.0, 836.0, 300.0)
    D = lambda z: -z - 18.0
    # sky, far city
    kit.sky([(-50, "#6a3638"), (60, "#7e4244"), (170, "#7a4648"), (240, "#5a4c55"), (300, "#3d5361"), (941, "#394f5e")])
    rs = np.random.RandomState(3)
    u = -40.0
    while u < 1720:
        w = rs.uniform(40, 110)
        top = rs.uniform(60, 190)
        kit.rect(u, top, u + w, 520, 2000, [(top, "#22323e"), (520, "#2c404d")])
        u += w * rs.uniform(0.8, 1.3)
    # far ledge + far palm house (600 m), right side
    box_front(kit, cam, 30, 400, -40, 28, -618, ("#3a4a52", "#33454f"))
    gf.glasshouse(kit, cam, 150, 210, -633, -618, 28, wall_h=8, bays=8, seed=2)
    for x in (120, 130, 225, 240):
        gf.palm(kit, cam, (x, 28, -620), 12, "feather", lit=0.6, seed=x)
    # far wall (d 170) on the left, dark palm silhouettes on its top against the sky
    box_front(kit, cam, -150, 4, -10, 22, -188, (gf.hz("#3a3c3d", 170), gf.hz("#2a2c2c", 170)))
    for i, x in enumerate((-50, -36, -22)):
        gf.palm(kit, cam, (x, 22, -189), 12, ["feather", "fan", "banana"][i], lit=0.0, seed=20 + i)
    # ledge at d 150: 12 m palms, lit
    box_front(kit, cam, -150, 4, -10, 6, -170, (gf.hz("#454546", 150), gf.hz("#2a2c2c", 150)))
    for i, x in enumerate((-70, -55, -40)):
        gf.palm(kit, cam, (x, 6, -171), 12, ["feather", "fan", "banana"][i], lit=0.9, seed=10 + i)
        gf.uplight(kit, cam, (x, 6.2, -170.5), 3.0, 0.8)
    # W2: the terrace wall at d 38, 9 m tall
    zW = -56
    box_front(kit, cam, -70, 70, 0, 9, zW, [(cam.project((0, 9, zW))[1], "#3e3f40"), (cam.project((0, 0, zW))[1], "#454546")])
    floor(kit, cam, -70, 70, -40, zW, 0, (gf.hz("#3b3d3e", 38), "#474644"))
    box_front(kit, cam, -70, 70, -14, 0, -40, ("#2d3535", "#10191e"), zoff=-0.01)
    # windows on W2 above the shops
    for i, x in enumerate((-22, -19, -4.5, -1.5, 1.5, 4.5)):
        gf.window(kit, cam, (x, 4.6, zW), (1, 0, 0), w_m=1.3, h_m=3.0, lit=[1, 0, 1, 0, 1, 1][i], seed=i)
    # shops
    gf.shopfront(kit, cam, (-5.5, 0, zW), (0.5, 0, zW), awning="maroon", inside="display", seed=1)
    gf.shopfront(kit, cam, (0.8, 0, zW), (8.0, 0, zW), awning="slate", inside="cafe", seed=2, door=False)
    # cafe set on the terrace
    for x, z in ((2.5, -51.5), (6.3, -51.0)):
        gf.cafe_table(kit, cam, (x, 0, z), seats=2, seed=int(x))
        gf.umbrella(kit, cam, (x, 0, z), 1.4)
    # 12 m palm row at d 36 (lit): feather, fan, banana
    for i, x in enumerate((-27, -19.5, -12.5)):
        gf.palm(kit, cam, (x, 0, -54), 12 if i < 2 else 6, ["feather", "fan", "banana"][i], lit=0.85, seed=i)
        gf.uplight(kit, cam, (x, 0.1, -53.5), 3.0, 0.9)
    # stair up the wall with bollards
    stair(kit, cam, -9, -6, -44, zW, 0, 9, 16)
    for k in range(0, 17, 4):
        z = -44 - (12 / 16) * k
        y = 9 * k / 16
        gf.bollard(kit, cam, (-9.25, y + 1.0, z), 0.9)
        gf.bollard(kit, cam, (-5.75, y + 1.0, z), 0.9)
    # garden bed on the terrace edge with vines over it
    gf.garden_bed(kit, cam, (-24, 0, -41), (-12, 0, -41), depth_m=2.0, seed=3, palms=2, lit=0.8, palm_h=(4.5, 5.5))
    gf.garden_bed(kit, cam, (-3, 0, -46), (3, 0, -46), depth_m=1.4, seed=8, palms=1, lit=0.8, vines=False,
                  palm_kinds=("banana",), palm_h=(5, 5.5))
    # bare vines along the right part of the edge
    gf.vines(kit, cam, (-11, 0, -39.9), (14, 0, -39.9), drop_m=(2.0, 6.0), seed=4)
    # lanterns on the wall
    gf.lantern(kit, cam, (-6.8, 2.6, zW + 0.3), 0.7)
    # palm house, near (d 26-36)
    gf.glasshouse(kit, cam, 9, 27, -54, -44.5, 0, wall_h=6, bays=8, seed=1)
    # people
    gf.person(kit, cam, (-4, 0, -49), "walker")
    gf.person(kit, cam, (3.0, 0, -48.5), "walker", flip=True)
    gf.person(kit, cam, (6.5, 0, -42.5), "bridge")
    gf.person(kit, cam, (-7.5, 9 * 8 / 16, -44 - 12 * 8 / 16), "stairs")
    gf.person(kit, cam, (-14, 0, -44), "walker", flip=True)
    kit.render(OUT)
    print("parts", len(kit.parts), "time %.1f s" % (time.time() - t0), OUT)


if __name__ == "__main__":
    main()
