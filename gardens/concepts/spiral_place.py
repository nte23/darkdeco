#!/usr/bin/env python3
"""spiral_place.py -- THE SPIRAL (concept C), the close view: the lap-2 street S4 at L4 244 on the
south (city) face, seen from the high line's approach 27 m above it, looking west-north-west.

    python gardens/concepts/spiral_place.py           full quality -> screenshots/gardens/_work/spiral_place.png
    python gardens/concepts/spiral_place.py --fast    ss=1 preview  -> spiral_place_fast.png

What is in the frame (all positions come from spiral_model.py; this script only paints them):
  - corner 4: the broad flight block (16 m, 10 flights) climbing west from the east face (L3 219)
    up onto the S4 street, solid side walls, bollards, people climbing (bottom right)
  - the S4 street: hatter, florist, bookshop and the big cafe in the riser's shop band, the
    forecourt with cafe tables and beds, the 10 m walk, the planter edge with palms and vines
  - the riser above: hanging-garden ledges (model), a few groups of tall residents' windows and
    one loggia stack (one composition), all calm concrete between
  - hall A of the Glass Cascade: its glazed east end and the arched south gable, palms inside
  - the NORTH HILL halt bridge with the streamliner at the platform (left), the drop, the haze,
    the far city and the red sky
The massing is the architect's build_massing (near LOD) through a small filter: hall A's plain glow
boxes, its piers and the shop recesses are left out and painted here instead.
"""
import math
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

import numpy as np                                   # noqa: E402
from layerkit import Kit                             # noqa: E402
from cam import Cam                                  # noqa: E402
from gk3d import (Scene, backdrop, CONCRETE, CONCRETE_DARK, FASCIA, PARAPET, NEAR)  # noqa: E402
import gkflora as gf                                 # noqa: E402
from spiral_model import (build_massing, STRIPS, LEDGES, stair_height)  # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
CAM = dict(pos=(130.0, 285.0, 310.0), yaw_deg=-25.0, f=1000.0, u0=836.0, v0=345.0)
LIGHT_YAW = 310.0             # from the west-north-west: the south risers turn to the dark slate side
NEAR_LOD = (40.0, 160.0, 140.0)

Y4 = 244.0                     # the S4 street
ZR = 148.0                     # the riser line behind S4 (shop band, homes)
ZE = 172.0                     # the outer edge of S4
HX0, HX1, HXC, HR = -48.0, 12.0, -18.0, 30.0
HYS = 298.0                    # hall A springing; crest 328
FL = STRIPS[4]["stair"]        # corner 4's flight block (219 -> 244, climbing west)
FX0 = 154.0                    # its foot (x), it climbs to x 66.35
BAR = "#1d2122"
PLANTER_MAT = PARAPET.tinted("planter_dark", 0.7)     # tops about #3c3a37
HB_Z = 148.0 - 0.3             # hall B's glazed gable (on S8, the lap above)
HB_Y0, HB_YS = 316.0, 394.0    # hall B: floor and springing (crest 424, above the frame)


# ---------------------------------------------------------------------------------------------
# the architect's massing, filtered
# ---------------------------------------------------------------------------------------------
class Filtered:
    """forwards to a gk3d Scene; drops hall A's plain glow boxes, the hall piers and the shop
    recesses (painted by this script)"""
    DROP = {"hall_pier", "shop_recess", "stairband4", "lift_slot"}
    HALL = {"hall_front", "hall_gable", "hall_side", "hall_vault", "hall_rib", "hall_transom", "hall_springing"}

    def __init__(self, sc):
        self.sc = sc

    def __getattr__(self, k):
        return getattr(self.sc, k)

    def _drop(self, name, ys):
        return name in self.DROP or name in self.HALL     # halls A and B are painted here

    def box(self, x0, x1, y0, y1, z0, z1, mat=CONCRETE, name=None, skip=""):
        if name == "ledge" and abs(min(z0, z1) - ZR) < 0.01 and min(x0, x1) > 0:
            return []                                   # S4's east ledges: repainted in extra_solids
        if name == "planter":
            mat = PLANTER_MAT                           # darker troughs: the leaves carry the band
        if self._drop(name, (y0, y1)):
            return []
        return self.sc.box(x0, x1, y0, y1, z0, z1, mat=mat, name=name, skip=skip)

    def quad(self, pts, *a, name=None, **kw):
        if self._drop(name, [p[1] for p in pts]):
            return None
        return self.sc.quad(pts, *a, name=name, **kw)


def flight_y(x):
    """walking surface of corner 4's flight block at x (west of the foot)"""
    return stair_height(FL, 219.0, FX0 - x)


def flight_feet():
    """(x, y) of each flight's foot"""
    out = []
    a, y = 0.0, 219.0
    for i in range(FL["flights"]):
        out.append((FX0 - a, y))
        a += FL["run_per_flight"] + FL["landing"]
        y += FL["rise_per_flight"]
    return out


# ---------------------------------------------------------------------------------------------
# hall A: glow body (gk3d, sorted with the concrete), bars and plants (gkflora)
# ---------------------------------------------------------------------------------------------
def arc(n=18, r=HR, ys=HYS):
    return [(HXC + r * math.cos(math.pi * i / n), ys + r * math.sin(math.pi * i / n)) for i in range(n + 1)]


def hall_solids(sc):
    """hall A's concrete (plinth, corner pier, springing beam) and the light it throws; the glass
    body itself is painted in hall_glass() with explicit depths (outside gk3d's sort)"""
    # concrete: the low plinth along the east end and the gable, a corner pier, the springing beam
    sc.box(HX1 - 0.2, HX1 + 0.5, Y4, Y4 + 1.1, ZR, ZE, mat=PARAPET, name="hA_plinth", skip="b")
    sc.box(HX0, HX1 + 0.5, Y4, Y4 + 1.1, ZE - 0.5, ZE, mat=PARAPET, name="hA_plinth", skip="b")
    sc.box(HX1 - 0.4, HX1 + 0.8, Y4, HYS + 1.2, ZE - 1.2, ZE, mat=CONCRETE, name="hA_pier", skip="b")
    sc.box(HX1 - 0.4, HX1 + 0.8, HYS - 0.6, HYS + 1.2, ZR, ZE, mat=CONCRETE, name="hA_beam", skip="b")
    # the light it throws
    sc.wash((HX1 + 3.0, Y4 + 1.0, 162.0), 16.0, 1.4)
    sc.wash((HX1 + 2.0, Y4 + 8.0, ZR + 1.0), 14.0, 0.8)
    sc.wash((0.0, Y4 + 1.0, ZE + 4.0), 14.0, 1.0)
    sc.wash((HXC, Y4 + 1.0, 160.0), 26.0, 0.9)


def _yarc(x):
    return HYS + math.sqrt(max(0.0, HR * HR - (x - HXC) ** 2))


def _glow_piece(kit, cam, pts, ctop, cbot, ya, yb, zoff=-0.05, at="min"):
    """one glowing glass piece, vertical gradient by world height (ya bottom .. yb top)"""
    r = cam.poly(pts)
    if r is None:
        return
    poly, dmin, dmax, dmean = r
    vs = [q[1] for q in poly]
    ys = [p[1] for p in pts]
    k0 = (min(ys) - ya) / (yb - ya)
    k1 = (max(ys) - ya) / (yb - ya)
    c0, c1 = gf.mix(cbot, ctop, max(0.0, min(1.0, k0))), gf.mix(cbot, ctop, max(0.0, min(1.0, k1)))
    fill = [(min(vs), gf.hz(c1, dmean, 0.5)), (max(vs), gf.hz(c0, dmean, 0.5))]
    d = {"min": dmin, "max": dmax, "mean": dmean}[at]
    kit.add(poly, dmean, fill, z=d + zoff, emissive=True, name="hA_glass")


def hall_glass(kit, cam):
    """hall A's glowing body: the back wall and the inner west wall (far surfaces), the vault;
    galleries and the lift inside; every piece sorts at its own depth"""
    zb, zg = ZR + 0.05, ZE - 0.3
    top, bot = "#3a291d", "#eaa75a"
    xs = list(np.arange(HX0, HX1 + 0.01, 3.0))
    for xa, xb in zip(xs[:-1], xs[1:]):
        yts = (_yarc(xa), _yarc(xb))
        ycut = list(np.arange(Y4, max(yts) + 0.01, 6.0))
        for ya, yb in zip(ycut[:-1], ycut[1:] + [max(yts)]):
            if ya >= max(yts) - 0.01:
                break
            ta, tb = min(yb, yts[0]), min(yb, yts[1])
            pts = [(xa, ya, zb), (xb, ya, zb), (xb, tb, zb), (xa, ta, zb)]
            _glow_piece(kit, cam, pts, top, bot, Y4, HYS + HR, zoff=-1.5)
    zs = list(np.arange(ZR, zg + 0.01, (zg - ZR) / 4))
    for za, zc in zip(zs[:-1], zs[1:]):
        for ya in np.arange(Y4, HYS - 0.01, 6.0):
            yb = min(HYS, ya + 6.0)
            pts = [(HX0 + 0.3, ya, za), (HX0 + 0.3, ya, zc), (HX0 + 0.3, yb, zc), (HX0 + 0.3, yb, za)]
            _glow_piece(kit, cam, pts, "#4a3322", "#cf8e4c", Y4, HYS + HR, zoff=-0.05)
        A = arc(18)
        for i in range(len(A) - 1):
            (xa, ya), (xb, yb) = A[i], A[i + 1]
            pts = [(xa, ya, za), (xb, yb, za), (xb, yb, zc), (xa, ya, zc)]
            k = 1.0 - ((ya + yb) / 2 - HYS) / HR
            c = gf.mix("#3a291d", "#80583a", k)
            _glow_piece(kit, cam, pts, c, c, Y4, HYS + HR, zoff=-0.05, at="min")
    # inside: one gallery along the back wall (a thin warm-brown edge band and its rail); no lift
    # shaft (it read as a black cross against the glow)
    for yg in (292.0,):
        for xa in np.arange(HX0 + 0.4, HX1 - 7.0, 4.0):
            xb = min(HX1 - 7.0, xa + 4.0)
            gf.quad3d(kit, cam, [(xa, yg - 0.9, ZR + 6.5), (xb, yg - 0.9, ZR + 6.5), (xb, yg, ZR + 6.5), (xa, yg, ZR + 6.5)],
                      gf.hz("#3a3029", cam.depth((xa, yg, ZR + 6.5)), 0.5), at="min", zoff=-0.02)
            gf.stroke3d(kit, cam, [(xa, yg + 1.05, ZR + 6.4), (xb, yg + 1.05, ZR + 6.4)], 0.08, "#3a3029", zoff=-0.03)


def hall_b(kit, cam, rs):
    """hall B, the next hall up the cascade (on S8): its glazed gable wall from S8 to the frame top,
    glowing a little dimmer than A, few heavy mullions, palm crowns inside, uplights at their feet"""
    top, bot = "#4a3322", "#d99650"
    for xa in np.arange(HX0, HX1 - 0.01, 6.0):
        for ya in np.arange(HB_Y0, HB_YS - 0.01, 8.0):
            yb = min(HB_YS, ya + 8.0)
            pts = [(xa, ya, HB_Z - 6.0), (xa + 6.0, ya, HB_Z - 6.0), (xa + 6.0, yb, HB_Z - 6.0), (xa, yb, HB_Z - 6.0)]
            _glow_piece(kit, cam, pts, top, bot, HB_Y0, HB_Y0 + 60.0, zoff=-0.05)
    for i, (x, h, kind) in enumerate(((-42, 28, "feather"), (-31, 24, "fan"), (-22, 30, "feather"), (-12, 22, "feather"),
                                      (-3, 27, "feather"), (6, 20, "fan"))):
        gf.palm(kit, cam, (x, HB_Y0, HB_Z - 4.0), h, kind=kind, lit=0.12 + 0.05 * (i % 3), seed=1500 + i,
                lean=rs.uniform(-0.5, 0.5))
        gf.uplight(kit, cam, (x, HB_Y0 + 0.2, HB_Z - 3.0), 3.0, 0.9)
    for i, x in enumerate(np.arange(-46.0, 11.0, 2.6)):
        gf.fern(kit, cam, (x, HB_Y0 + 0.2, HB_Z - 2.0), rs.uniform(1.4, 2.2), lit=0.55, seed=1520 + i)
    dg = cam.depth((HXC, 340.0, HB_Z))
    bg = gf.hz(BAR, dg)
    for x in np.arange(HX0, HX1 + 0.1, 6.0):
        gf.stroke3d(kit, cam, [(x, HB_Y0, HB_Z + 0.05), (x, HB_YS + 2.0, HB_Z + 0.05)], 0.6 if abs(x - HXC) % 12 < 0.1 else 0.22,
                    bg, zoff=-0.3)
    for y in (HB_Y0 + 1.0, HB_Y0 + 26.0, HB_Y0 + 52.0):
        seg_stroke(kit, cam, [(HX0, y, HB_Z + 0.05), (HX1, y, HB_Z + 0.05)], 0.35, bg)
    for xs in (HX0 - 0.6, HX1 + 0.6):
        gf.stroke3d(kit, cam, [(xs, HB_Y0, HB_Z + 0.1), (xs, HB_YS + 2.0, HB_Z + 0.1)], 1.2, gf.hz("#20272c", dg), zoff=-0.35)
    gf.quad3d(kit, cam, [(HX0, HB_Y0, HB_Z + 0.04), (HX1, HB_Y0, HB_Z + 0.04), (HX1, HB_YS, HB_Z + 0.04),
                         (HX0, HB_YS, HB_Z + 0.04)], gf.hz("#e7b070", dg, 0.5), at="min", zoff=-0.02, alpha=0.05,
              blend="add")


def seg_stroke(kit, cam, pts, w, col, zoff=-0.1, step=3.0):
    """a bar along a world polyline, cut into short pieces that each sort at their own depth"""
    fine = [pts[0]]
    for p, q in zip(pts[:-1], pts[1:]):
        n = max(1, int(math.ceil(math.dist(p, q) / step)))
        for k in range(1, n + 1):
            t = k / n
            fine.append(tuple(p[i] + (q[i] - p[i]) * t for i in range(3)))
    for p, q in zip(fine[:-1], fine[1:]):
        gf.stroke3d(kit, cam, [p, q], w, col, zoff=zoff)


def hall_life(kit, cam, rs):
    zg = ZE - 0.3
    dm = cam.depth((HX1, 270.0, 160.0))
    bar = gf.hz(BAR, dm)
    # the halo of the whole hall
    u, v, d = cam.project((HX1 - 6, 268.0, 160.0))
    kit.glow(u, v, d, cam.px(40.0, d), gf.hz("#e0943f", d, 0.5), 0.12, z=d - 30.0, sy=1.1)
    # interior: palms 18-30 m in the back beds, a fern bank, the Halt Buffet's lit pavilion
    for i, (x, z, h, kind) in enumerate(((-44, 156, 26, "feather"), (-36, 155.5, 30, "feather"), (-29, 157, 22, "fan"),
                                         (-21, 156, 28, "feather"), (-12, 157.5, 24, "feather"), (-5, 155.5, 29, "feather"),
                                         (3, 157, 22, "fan"), (8, 156, 17, "banana"), (-40, 169.5, 14, "fan"),
                                         (-26, 170, 16, "feather"), (-8, 169.5, 14, "fan"), (-16, 156.5, 13, "fan"),
                                         (-33, 157.5, 12, "banana"))):
        gf.palm(kit, cam, (x, Y4, z), h, kind=kind, lit=0.15 + 0.05 * (i % 3), seed=300 + i,
                lean=rs.uniform(-0.6, 0.6))
        gf.uplight(kit, cam, (x, Y4 + 0.2, z + 1.0), 3.0, 0.9)
    for i, x in enumerate(np.arange(-46.0, 10.0, 3.1)):
        c = rs.rand()
        p = (x + rs.uniform(-0.6, 0.6), Y4, 156.2 + rs.uniform(-0.4, 0.4))
        if c < 0.45:
            gf.fern(kit, cam, p, rs.uniform(1.6, 2.6), lit=0.6, seed=320 + i)
        elif c < 0.8:
            gf.bush(kit, cam, p, rs.uniform(2.4, 3.6), rs.uniform(1.8, 3.0), lit=0.55, seed=340 + i)
        else:
            gf.palm(kit, cam, p, rs.uniform(4.0, 6.0), kind="banana", lit=0.6, seed=360 + i)
    # gallery life: hanging plants over the gallery edges, a few figures at the rails
    for i, yg in enumerate((292.0,)):
        gf.vines(kit, cam, (HX0 + 0.6, yg - 0.9, ZR + 6.55), (HX1 - 7.2, yg - 0.9, ZR + 6.55), drop_m=(1.0, 5.5),
                 seed=380 + i, density=1.1, lit=0.3)
        for j, x in enumerate((-38.0 + 9 * i, -20.0, -7.0 - 5 * i)):
            gf.person(kit, cam, (x, yg, ZR + 5.6), "bridge", flip=bool((i + j) % 2))
    # people walking through the hall (the street passes through its front half)
    for x, z, fl in ((-30, 162, 0), (-14, 164.5, 1), (2, 161, 0), (7, 165, 1)):
        gf.person(kit, cam, (x, Y4, z), "walker", flip=bool(fl))
    # east end: the street door (lit portal), bars
    door = [(HX1 + 0.55, Y4 + 1.1, 158.5), (HX1 + 0.55, Y4 + 1.1, 166.5), (HX1 + 0.55, Y4 + 8.5, 166.5),
            (HX1 + 0.55, Y4 + 8.5, 158.5)]
    zd = cam.depth((HX1 + 0.5, 270.0, ZE - 0.3)) - 0.6 + 0.005
    vd = [cam.project(q)[1] for q in door]
    gf.quad3d(kit, cam, door, [(min(vd), gf.hz("#d39048", dm, 0.4)), (max(vd), gf.hz("#f6bb66", dm, 0.4))], z=zd,
              emissive=True)
    xs = HX1 + 0.5
    ze = cam.depth((xs, 270.0, zg)) - 0.6          # the east end's nearest depth: its bars draw over the inside
    for z in np.arange(ZR + 0.5, zg, 23.2 / 4):
        gf.stroke3d(kit, cam, [(xs, Y4 + 1.1, z), (xs, HYS, z)], 0.42, bar, z=ze)
    for y in (Y4 + 9.2, Y4 + 28.5, HYS - 0.4):
        gf.stroke3d(kit, cam, [(xs, y, ZR), (xs, y, zg)], 0.3, bar, z=ze)
    gf.quad3d(kit, cam, [(xs, Y4 + 1.1, ZR), (xs, Y4 + 1.1, zg), (xs, HYS, zg), (xs, HYS, ZR)],
              gf.hz("#e7b070", dm, 0.5), z=ze + 0.01, alpha=0.06, blend="add")
    # vault ribs (only the faces turned to the camera) and purlins
    A = arc(36)
    for z in np.arange(ZR, zg + 0.1, (zg - ZR) / 4):
        for i in range(len(A) - 1):
            gf.stroke3d(kit, cam, [(A[i][0], A[i][1], z), (A[i + 1][0], A[i + 1][1], z)], 0.34, bar, zoff=-2.0)
    for th in (0.12, 0.3, 0.5, 0.75, 1.0, 1.3, 1.57, 1.85, 2.2, 2.6):
        x, y = HXC + HR * math.cos(th), HYS + HR * math.sin(th)
        for za in np.arange(ZR, zg - 0.1, (zg - ZR) / 4):
            gf.stroke3d(kit, cam, [(x, y, za), (x, y, za + (zg - ZR) / 4)], 0.16, bar, zoff=-2.0)
    # gable (south, seen at a slant): arched rib, mullions, transoms, a fan in the arch
    dg = cam.depth((HXC, 270.0, zg))
    bg = gf.hz(BAR, dg)
    seg_stroke(kit, cam, [(x, y, zg + 0.05) for (x, y) in A], 0.6, bg)
    seg_stroke(kit, cam, [(x, y, zg + 0.05) for (x, y) in arc(36, HR - 3.0)], 0.2, bg)
    for x in np.arange(HX0 + 6.0, HX1 - 0.1, 6.0):
        yt = HYS + math.sqrt(max(0.0, HR * HR - (x - HXC) ** 2))
        gf.stroke3d(kit, cam, [(x, Y4 + 1.1, zg + 0.05), (x, HYS, zg + 0.05)], 0.2, bg, zoff=-0.3)
    for xs in (HX0, HX1):
        gf.stroke3d(kit, cam, [(xs, Y4, zg + 0.05), (xs, HYS + 0.5, zg + 0.05)], 0.6, bg, zoff=-0.3)
    for y in (Y4 + 9.2, Y4 + 28.5, HYS):
        seg_stroke(kit, cam, [(HX0, y, zg + 0.05), (HX1, y, zg + 0.05)], 0.3 if y == HYS else 0.2, bg)
    for k in range(1, 8):
        th = math.pi * k / 8
        seg_stroke(kit, cam, [(HXC, HYS, zg + 0.05), (HXC + HR * math.cos(th), HYS + HR * math.sin(th), zg + 0.05)],
                   0.18, bg)
    gf.quad3d(kit, cam, [(HX0, Y4 + 1.1, zg + 0.04), (HX1, Y4 + 1.1, zg + 0.04), (HX1, HYS, zg + 0.04),
                         (HX0, HYS, zg + 0.04)], gf.hz("#e7b070", dg, 0.5), at="min", zoff=-0.02, alpha=0.05,
              blend="add")


# ---------------------------------------------------------------------------------------------
# solids added to the massing: cornice, loggias, halt furniture, the train body
# ---------------------------------------------------------------------------------------------
LOGGIA_X = (67.0, 80.0)
MY_LEDGES = [(14.5, 61.0, 266.0), (14.5, 61.0, 284.0), (84.0, 128.0, 274.0), (84.0, 128.0, 292.0),
             (88.0, 128.0, 257.0)]   # (x0, x1, top y); all end at x 128, before the flight head
LOGGIA_Y = (256.0, 274.0, 292.0)
FRET = (14.5, 61.0, 306.0, 312.0)    # the one fret relief band of the face (x0, x1, y0, y1), over the shops
SHOPS = [(59.35, 51.35, "hatter", "display", "slate"), (51.35, 43.35, "florist", "figures", "maroon"),
         (43.35, 35.35, "bookshop", "display", None), (35.35, 21.35, "cafe", "cafe", "maroon")]


WEST_SHOPS = [(-140.0, -131.0), (-122.0, -113.0), (-104.0, -92.0), (-80.0, -71.0), (-64.0, -55.0)]


def west_street(kit, cam, rs):
    """S4 west of hall A (x -166..-48): a few lit shops, planter palms, walkers (seen far, past the hall)"""
    for i, (x0, x1) in enumerate(WEST_SHOPS):
        gf.shopfront(kit, cam, (x0, Y4, ZR + 0.02), (x1, Y4, ZR + 0.02), height_m=5.8,
                     awning="maroon" if i % 2 == 0 else "slate", inside=("display", "figures", "cafe")[i % 3],
                     seed=60 + i, door=True, wash=False)
    x = -150.0
    k = 0
    while x < -50.0:
        if k % 8 == 3:
            gf.palm(kit, cam, (x, Y4, 169.5), rs.uniform(9.0, 12.0), kind="feather" if k % 2 else "fan", lit=0.6,
                    seed=2200 + k, lean=rs.uniform(-0.5, 0.5))
            gf.uplight(kit, cam, (x, Y4 + 0.2, 170.2), 3.0, 0.9)
        else:
            gf.bush(kit, cam, (x, Y4 + 1.15, 169.4), rs.uniform(1.6, 2.6), rs.uniform(1.2, 2.0), lit=0.7, seed=2250 + k)
        x += rs.uniform(1.4, 2.2)
        k += 1
    gf.vines(kit, cam, (-150.0, Y4 + 1.15, ZE + 0.08), (-50.0, Y4 + 1.15, ZE + 0.08), drop_m=(2.0, 8.0), seed=2300,
             density=0.9, lit=0.45)
    for x, z, fl in ((-136.0, 160.0, 0), (-118.0, 163.0, 1), (-97.0, 158.0, 0), (-84.0, 165.0, 1), (-66.0, 160.0, 0),
                     (-58.0, 163.5, 1)):
        gf.person(kit, cam, (x, Y4, z), "walker", flip=bool(fl))


def fret(sc):
    """the face's one relief composition: a stepped-key fret band 0.3 m proud over the shop band"""
    x0, x1, y0, y1 = FRET
    zf = ZR + 0.3
    sc.box(x0, x1, y0, y0 + 0.6, ZR, zf, mat=PARAPET, name="fret", skip="bn")
    sc.box(x0, x1, y1 - 0.6, y1, ZR, zf, mat=PARAPET, name="fret", skip="bn")
    n = int((x1 - x0) // 4.0)
    xs = x0 + ((x1 - x0) - n * 4.0) / 2
    for i in range(n):
        a = xs + 4.0 * i
        # one key: a hook rising from the bottom bar, turning over and back down
        sc.box(a + 0.4, a + 0.9, y0 + 0.6, y1 - 1.4, ZR, zf, mat=PARAPET, name="fret", skip="bn")
        sc.box(a + 0.4, a + 3.0, y1 - 1.9, y1 - 1.4, ZR, zf, mat=PARAPET, name="fret", skip="bn")
        sc.box(a + 2.5, a + 3.0, y0 + 1.6, y1 - 1.9, ZR, zf, mat=PARAPET, name="fret", skip="bn")
        sc.box(a + 1.6, a + 2.5, y0 + 1.6, y0 + 2.1, ZR, zf, mat=PARAPET, name="fret", skip="bn")


def flight_inner_wall(sc):
    """corner 4: the riser-side wall of the flight block (1.6 m wide, 1.2 m over the treads), with
    a light sloped top over each flight and a flat top over each landing"""
    from spiral_model import _oriented
    z0, z1 = ZR, ZR + 1.6
    run, lg, rf = FL["run_per_flight"], FL["landing"], FL["rise_per_flight"]
    for i, (x, y) in enumerate(flight_feet()):
        xa = x - run
        xl = xa - (lg if i < FL["flights"] - 1 else 0.0)
        yb = 219.0 - 0.5
        front = [(x, yb, z1), (x, y + 1.2, z1), (xa, y + rf + 1.2, z1), (xl, y + rf + 1.2, z1), (xl, yb, z1)]
        if xl == xa:
            front = [front[0], front[1], front[2], front[4]]
        sc.quad(_oriented(front, (0.0, 0.0, 1.0)), PARAPET, kind="wall", name="flight_inner")
        top = [(x, y + 1.2, z0), (x, y + 1.2, z1), (xa, y + rf + 1.2, z1), (xa, y + rf + 1.2, z0)]
        sc.quad(_oriented(top, (0.0, 1.0, 0.0)), PARAPET, kind="top", name="flight_inner_top")
        if xl < xa:
            sc.quad(_oriented([(xa, y + rf + 1.2, z0), (xa, y + rf + 1.2, z1), (xl, y + rf + 1.2, z1),
                               (xl, y + rf + 1.2, z0)], (0.0, 1.0, 0.0)), PARAPET, kind="top", name="flight_inner_top")


def near_pt(s, t, y):
    """a world point in the camera's own frame: s to the right, t straight ahead (m)"""
    c = CAM["pos"]
    yw = math.radians(CAM["yaw_deg"])
    fx, fz = math.sin(yw), -math.cos(yw)
    rx, rz = math.cos(yw), math.sin(yw)
    return (c[0] + rx * s + fx * t, y, c[2] + rz * s + fz * t)


NEAR_S, NEAR_T = 27.0, 40.0     # the near tower's left edge (m right of the axis) and its broad face's depth


def near_tower(sc):
    """a near-black city tower at the plinth's foot that crops the right edge of the frame"""
    s0, t0 = NEAR_S, NEAR_T
    t1 = t0 + 30.0                 # its left side lies along the line of sight (edge-on)
    sc.prism([near_pt(s0, t0, 60.0), near_pt(s0 + 40.0, t0, 60.0), near_pt(s0 + 60.0, t1, 60.0),
              near_pt(s0 * t1 / t0, t1, 60.0)], 400.0, mat=NEAR, name="near_tower")
    for yl in (262.0, 281.5):
        sc.prism([near_pt(s0 - 1.6, t0 - 1.6, yl - 0.7), near_pt(s0 + 40.0, t0 - 1.6, yl - 0.7),
                  near_pt(s0 + 40.0, t0, yl - 0.7), near_pt(s0 - 1.6, t0, yl - 0.7)], 0.7, mat=NEAR, name="near_ledge")


def extra_solids(sc):
    # the shop band's planted cornice (a 1.4 m ledge over the fronts, lap-2 street east of the hall)
    sc.box(HX1 + 1.0, 64.0, 251.2, 252.4, ZR, ZR + 1.5, mat=CONCRETE_DARK, name="cornice", skip="bn")
    # residents' lobby portal at the head of the flight (x 60..65)
    sc.box(59.8, 65.6, Y4, 252.4, ZR, ZR + 0.6, mat=PARAPET, name="lobby", skip="bn")
    # hanging-garden ledges (the model's S4 ledges, shortened to end before the loggia stack)
    for i, (x0, x1, y) in enumerate(MY_LEDGES):
        sc.box(x0, x1, y - 1.4, y, ZR, ZR + 2.5, mat=CONCRETE_DARK, name="my_ledge", skip="bn")
        for x in np.arange(x0 + 4.0 + 2.5 * (i % 2), x1 - 2.0, 9.5):
            sc.wash((x, y + 1.0, ZR + 2.2), 4.2, 0.55)              # the ledge's uplit plants on the riser
    for y in LOGGIA_Y:
        sc.wash((LOGGIA_X[0] + 1.2, y + 5.0, ZR + 0.6), 3.5, 0.6)
    # the loggia stack: five deep openings with planter sills
    for y in LOGGIA_Y:
        x0, x1 = LOGGIA_X
        sc.quad([(x0, y, ZR + 0.05), (x1, y, ZR + 0.05), (x1, y + 8.0, ZR + 0.05), (x0, y + 8.0, ZR + 0.05)],
                "#090d0f", kind="wall", name="loggia")
        sc.box(x0 - 0.4, x1 + 0.4, y - 0.3, y + 1.2, ZR, ZR + 1.3, mat=CONCRETE_DARK, name="loggia_sill", skip="bn")
    # brutalist piers: a calm vertical rhythm on the riser over the street and over the flight head,
    # and on the lap-1 riser under the S4 edge
    for x in (13.4, 30.6, 46.8, 63.4, 82.2):
        sc.box(x - 0.7, x + 0.7, 252.4 if x < 64 else 246.0, FRET[2] - 0.6 if x < 64 else 316.0, ZR, ZR + 0.7,
               mat=CONCRETE, name="pier", skip="bn")
    fret(sc)
    for x0, x1 in WEST_SHOPS:
        sc.wash(((x0 + x1) / 2, Y4 + 1.4, ZR + 1.8), 7.0, 1.4)
    for x in np.arange(-147.0, -50.0, 14.0):
        sc.wash((x, Y4 + 1.2, 169.0), 4.0, 0.7)
    flight_inner_wall(sc)
    near_tower(sc)
    for (x0, x1, y) in ((16.0, 96.4, 202.0), (16.0, 96.4, 220.0)):
        for x in np.arange(x0 + 5.0, x1, 11.0):
            sc.wash((x, y + 1.0, ZE + 2.6), 4.5, 0.6)              # lap-1 ledges: uplit plants
    for x in (-14.0, 2.0, 21.0, 38.0, 55.0):
        sc.box(x - 0.8, x + 0.8, 190.0, Y4 - 0.6, ZE, ZE + 0.8, mat=CONCRETE_DARK, name="pier_low", skip="bn")
    # corner 4: a planted step band on the riser side of the flight (2.6 m above each flight's head)
    for (x, y) in flight_feet():
        xa = x - FL["run_per_flight"] - FL["landing"]
        sc.box(xa, x, y + FL["rise_per_flight"] + 2.4, y + FL["rise_per_flight"] + 3.2, ZR, ZR + 1.1,
               mat=CONCRETE_DARK, name="stepband", skip="bn")
    # the halt: canopy posts, the platform edge kerbs
    for z in np.arange(186.0, 250.0, 12.0):
        for x in (-14.2, 14.2):
            sc.box(x - 0.3, x + 0.3, Y4, 251.0, z - 0.3, z + 0.3, mat=CONCRETE_DARK, name="canopy_post")
    # the streamliner standing at the platform (track x -6..6)
    sc.box(-3.0, 3.0, Y4 + 0.6, Y4 + 5.0, 176.0, 246.0, mat=NEAR.tinted("train", 1.25), name="train", skip="b")
    # washes: shops, the lobby, the flight, the halt lamps
    for x0, x1, kind, _, _ in SHOPS:
        xm = (x0 + x1) / 2
        sc.wash((xm, Y4 + 1.4, ZR + 1.8), 4.5 + 0.35 * abs(x1 - x0), 1.5)
    sc.wash((62.7, Y4 + 1.4, ZR + 1.6), 5.0, 1.0)
    for (x, y) in flight_feet():
        xl = x - FL["run_per_flight"] - FL["landing"] / 2          # each landing: a lit pool
        yl = y + FL["rise_per_flight"]
        sc.wash((xl, yl + 0.8, 156.0), 5.0, 1.1)
        sc.wash((x, y + 1.2, 163.0), 4.2, 0.85)
        sc.wash((x, y + 1.6, ZR + 1.6), 3.5, 0.8)
    for z in np.arange(186.0, 250.0, 12.0):
        sc.wash((11.0, Y4 + 1.0, z + 6), 5.0, 0.7)
    for x in (24.0, 46.0, 63.0):
        sc.wash((x, Y4 + 1.2, 169.0), 4.0, 0.7)          # uplit palms on the planter edge



# ---------------------------------------------------------------------------------------------
# lit signs: a small stroke font (deco block capitals on a 4 x 6 grid)
# ---------------------------------------------------------------------------------------------
FONT = {
    "N": [[(0, 0), (0, 6), (4, 0), (4, 6)]], "O": [[(0, 0), (4, 0), (4, 6), (0, 6), (0, 0)]],
    "R": [[(0, 0), (0, 6), (3.4, 6), (4, 5.3), (4, 3.7), (3.4, 3), (0, 3)], [(2.2, 3), (4, 0)]],
    "T": [[(0, 6), (4, 6)], [(2, 6), (2, 0)]], "H": [[(0, 0), (0, 6)], [(4, 0), (4, 6)], [(0, 3), (4, 3)]],
    "I": [[(1, 0), (1, 6)]], "L": [[(0, 6), (0, 0), (4, 0)]], "C": [[(4, 6), (0, 6), (0, 0), (4, 0)]],
    "A": [[(0, 0), (0, 6), (4, 6), (4, 0)], [(0, 3), (4, 3)]], "F": [[(0, 0), (0, 6), (4, 6)], [(0, 3), (3, 3)]],
    "E": [[(4, 6), (0, 6), (0, 0), (4, 0)], [(0, 3), (3, 3)]], "S": [[(4, 6), (0, 6), (0, 3), (4, 3), (4, 0), (0, 0)]],
    "G": [[(4, 6), (0, 6), (0, 0), (4, 0), (4, 3), (2, 3)]], "D": [[(0, 0), (0, 6), (3, 6), (4, 5), (4, 1), (3, 0), (0, 0)]],
    "P": [[(0, 0), (0, 6), (4, 6), (4, 3), (0, 3)]], " ": [],
}


def sign(kit, cam, p0, right, h_m, text, color="#f6c47a", board=True, zfix=None):
    """a lit sign: letters h_m tall standing on p0 (bottom-left), running along `right` (unit, world)"""
    r = np.asarray(right, float)
    r /= np.linalg.norm(r)
    s = h_m / 6.0
    x = 0.0
    p0 = np.asarray(p0, float)
    dm = cam.depth(tuple(p0 + r * len(text) * 2.6 * s))
    if dm <= 1:
        return
    if board:
        L = sum((2.0 if ch == "I" else 4.0) + 1.6 for ch in text) * s
        pts = [p0 - r * 0.6 * s + np.array([0, -0.8 * s, 0]), p0 + r * (L + 0.6 * s) + np.array([0, -0.8 * s, 0]),
               p0 + r * (L + 0.6 * s) + np.array([0, 6.8 * s, 0]), p0 - r * 0.6 * s + np.array([0, 6.8 * s, 0])]
        gf.quad3d(kit, cam, [tuple(q) for q in pts], gf.hz("#141a1d", dm), zoff=0.02,
                  z=None if zfix is None else zfix + 0.02)
    for ch in text:
        for line in FONT.get(ch, []):
            pts = [tuple(p0 + r * (x + gx * s) + np.array([0.0, gy * s, 0.0])) for gx, gy in line]
            gf.stroke3d(kit, cam, pts, 0.75 * s, gf.hz(color, dm, 0.3), emissive=True, zoff=-0.01,
                        z=None if zfix is None else zfix)
        x += ((2.0 if ch == "I" else 4.0) + 1.6) * s
    u, v, d = cam.project(tuple(p0 + r * x / 2 + np.array([0, 3 * s, 0])))
    if d > 1:
        kit.glow(u, v, d, cam.px(x * 0.6, d), gf.hz("#e0943f", d, 0.5), 0.12, z=d + 0.05, sy=0.45)


# ---------------------------------------------------------------------------------------------
# life
# ---------------------------------------------------------------------------------------------
def shops(kit, cam):
    for i, (x0, x1, kind, inside, awning) in enumerate(SHOPS):
        big = kind == "cafe"
        gf.shopfront(kit, cam, (x0, Y4, ZR + 0.02), (x1, Y4, ZR + 0.02), height_m=6.2 if big else 5.8,
                     awning=awning, inside=inside, seed=11 + i, door=not big, wash=False)
    # the lobby: a tall lit door, a lantern either side
    gf.quad3d(kit, cam, [(61.0, Y4, ZR + 0.65), (64.4, Y4, ZR + 0.65), (64.4, Y4 + 5.2, ZR + 0.65), (61.0, Y4 + 5.2, ZR + 0.65)],
              [(0, gf.hz("#c98a48", 90, 0.4)), (2000, gf.hz("#f0b060", 90, 0.4))], at="min", zoff=-0.02, emissive=True)
    for x in (60.4, 65.0):
        gf.lantern(kit, cam, (x, Y4 + 3.4, ZR + 0.9), 0.7)
    for x in (20.6, 36.0, 44.0, 52.0):
        gf.lantern(kit, cam, (x, Y4 + 4.4, ZR + 0.3), 0.6)


def riser_homes(kit, cam, rs):
    """the riser above the shops: ledges (model) with gardens and vines, tall windows in small
    groups, the loggia stack"""
    for i, (x0, x1, y) in enumerate(MY_LEDGES):
        z1 = ZR + 2.5
        gf.vines(kit, cam, (x0, y, z1 + 0.05), (x1, y, z1 + 0.05), drop_m=(2.0, 9.0), seed=400 + i, density=1.5,
                 lit=0.45)
        x = x0 + 1.0
        k = 0
        while x < x1 - 1:
            if k % 7 == 3:
                gf.palm(kit, cam, (x, y, z1 - 1.2), rs.uniform(3.5, 5.0), kind="fan" if k % 2 else "banana", lit=0.55,
                        seed=410 + k + 13 * i)
                gf.uplight(kit, cam, (x, y + 0.1, z1 - 0.6), 2.0, 0.7)
            elif k % 3 == 0:
                gf.bush(kit, cam, (x, y, z1 - 0.9), rs.uniform(1.8, 2.8), rs.uniform(1.2, 2.0), lit=0.7, seed=420 + k + i)
                gf.uplight(kit, cam, (x, y + 0.1, z1 - 0.5), 1.6, 0.6)
            else:
                gf.fern(kit, cam, (x, y, z1 - 0.9), rs.uniform(1.0, 1.5), lit=0.55, seed=440 + k + i)
            if k % 5 == 1:
                gf.flowers(kit, cam, (x + 0.5, y + 0.4, z1 - 0.4), 0.8, seed=450 + k + i)
            x += rs.uniform(1.6, 2.8)
            k += 1
    # tall residents' windows, a few small groups (between the ledges, never a grid)
    groups = [(22.0, 255.0, 2, (True, False)), (50.0, 255.0, 2, (False, False)), (34.0, 270.0, 2, (True, True)),
              (24.0, 288.0, 2, (False, True)), (54.0, 288.0, 2, (False, False)), (44.0, 306.0, 2, (True, False)),
              (16.0, 270.0, 1, (False,)), (54.0, 270.5, 2, (False, False)), (90.0, 278.0, 2, (False, True)),
              (108.0, 278.0, 2, (False, False)), (96.0, 296.0, 2, (True, False)), (118.0, 296.0, 1, (False,)),
              (100.0, 262.0, 1, (False,)), (14.0, 306.0, 1, (False,))]
    for gi, (x, y, n, lits) in enumerate(groups):
        for j in range(n):
            gf.window(kit, cam, (x + j * 2.1, y, ZR + 0.03), (1, 0, 0), w_m=1.4, h_m=3.8, lit=lits[j], seed=500 + gi * 3 + j)
    # the loggia stack: each opening a tall window (2 of 5 lit), a sill planter, plants hanging
    x0, x1 = LOGGIA_X
    for i, y in enumerate(LOGGIA_Y):
        lit = i in (1, 3)
        gf.window(kit, cam, (x0 + 3.0, y + 1.3, ZR + 0.07), (1, 0, 0), w_m=1.6, h_m=5.6, lit=lit, seed=560 + i)
        gf.window(kit, cam, (x1 - 4.6, y + 1.3, ZR + 0.07), (1, 0, 0), w_m=1.6, h_m=5.6, lit=False, seed=570 + i)
        gf.vines(kit, cam, (x0 - 0.3, y + 1.2, ZR + 1.35), (x1 + 0.3, y + 1.2, ZR + 1.35), drop_m=(0.8, 3.8),
                 seed=580 + i, density=1.4, lit=0.4)
        gf.lantern(kit, cam, (x0 + 1.2, y + 5.2, ZR + 0.3), 0.5)
        for j, xx in enumerate(np.arange(x0 + 0.6, x1, 1.6)):
            if j % 3 == 1:
                gf.fern(kit, cam, (xx, y + 1.2, ZR + 0.8), 1.0, lit=0.6, seed=600 + 7 * i + j)
            else:
                gf.bush(kit, cam, (xx, y + 1.2, ZR + 0.8), rs.uniform(1.4, 2.0), rs.uniform(1.1, 1.8), lit=0.7,
                        seed=610 + 7 * i + j)
            if j % 3 == 2:
                gf.flowers(kit, cam, (xx + 0.3, y + 1.8, ZR + 1.0), 0.7, seed=640 + 7 * i + j)
        gf.uplight(kit, cam, ((x0 + x1) / 2, y + 1.3, ZR + 1.1), 2.6, 0.8)
    # the cornice over the shops: trailing plants
    gf.vines(kit, cam, (HX1 + 1.2, 252.4, ZR + 1.55), (59.0, 252.4, ZR + 1.55), drop_m=(0.6, 2.2), seed=620,
             density=0.7, lit=0.55)
    for j, xx in enumerate(np.arange(HX1 + 2.0, 63.0, 2.4)):
        gf.fern(kit, cam, (xx, 252.4, ZR + 0.8), 0.85, lit=0.5, seed=630 + j)


def street(kit, cam, rs):
    # the forecourt: cafe tables before the cafe, a bed with a fan palm at the hall's door, benches
    for j, (x, z) in enumerate(((23.0, 151.6), (26.0, 154.8), (29.0, 151.6), (32.0, 154.8), (34.6, 151.8),
                                (24.6, 158.0), (30.4, 158.2))):
        gf.cafe_table(kit, cam, (x, Y4, z), seats=2, seed=40 + j, occupied=0.8)
        if j in (1, 3, 5, 6):
            gf.umbrella(kit, cam, (x, Y4, z), 2.0)
    gf.planter(kit, cam, (13.4, Y4, 153.5), (19.6, Y4, 153.5), h_m=0.9, depth_m=3.6, facing=(0, 1))
    gf.palm(kit, cam, (16.5, Y4 + 0.9, 152.0), 9.0, kind="fan", lit=0.8, seed=50)
    gf.uplight(kit, cam, (16.5, Y4 + 1.0, 153.0), 2.6, 0.9)
    gf.fern(kit, cam, (14.5, Y4 + 0.9, 153.6), 1.1, lit=0.85, seed=51)
    gf.fern(kit, cam, (18.6, Y4 + 0.9, 153.4), 1.0, lit=0.85, seed=52)
    gf.flowers(kit, cam, (15.6, Y4 + 1.1, 154.6), 1.0, seed=53)
    # long fern-and-flower beds in the forecourt before the shop cluster and the lobby
    for (xa, xb) in ((37.5, 41.5), (45.5, 49.5), (53.5, 57.5)):
        gf.planter(kit, cam, (xa, Y4, 156.4), (xb, Y4, 156.4), h_m=0.7, depth_m=1.6, facing=(0, 1))
        for j, xx in enumerate(np.arange(xa + 0.5, xb, 1.0)):
            if j % 3 == 1:
                gf.bush(kit, cam, (xx, Y4 + 0.7, 155.6), 1.3, 1.1, lit=0.85, seed=int(xx * 11))
            else:
                gf.fern(kit, cam, (xx, Y4 + 0.7, 155.6), 0.8, lit=0.85, seed=int(xx * 13))
        gf.flowers(kit, cam, ((xa + xb) / 2, Y4 + 1.2, 156.0), 1.2, seed=int(xa * 5))
        gf.uplight(kit, cam, ((xa + xb) / 2, Y4 + 0.8, 156.2), 2.0, 0.8)
    for x in (42.6, 51.0, 59.6):
        gf.lantern(kit, cam, (x, Y4 + 3.6, 156.0), 0.55)
        gf.stroke3d(kit, cam, [(x, Y4, 156.0), (x, Y4 + 3.3, 156.0)], 0.12, gf.hz("#1a1d1e", 70.0))
    for x in (39.0, 47.0, 55.0):
        gf.planter(kit, cam, (x - 0.7, Y4, 151.6), (x + 0.7, Y4, 151.6), h_m=0.9, depth_m=1.3, facing=(0, 1))
        gf.fern(kit, cam, (x, Y4 + 0.9, 151.0), 1.0, lit=0.85, seed=int(x))
        gf.uplight(kit, cam, (x, Y4 + 1.0, 151.6), 1.4, 0.7)
    # walkers on the 10 m walk and the forecourt
    for x, z, kind, fl in ((20.0, 160.5, "walker", 1), (27.5, 163.5, "walker", 0), (33.0, 158.8, "bridge", 1),
                           (40.5, 165.0, "walker", 1), (45.0, 161.0, "walker", 0), (49.6, 156.0, "bridge", 0),
                           (56.0, 163.2, "walker", 0), (62.4, 159.5, "walker", 1), (14.5, 166.0, "walker", 1),
                           (37.2, 153.0, "bridge", 0), (23.5, 165.5, "walker", 0), (24.3, 165.9, "walker", 0),
                           (52.5, 166.0, "walker", 1), (58.8, 165.0, "bridge", 0), (43.0, 159.0, "walker", 1)):
        gf.person(kit, cam, (x, Y4, z), kind, flip=bool(fl))


def planter_edge(kit, cam, rs):
    """the S4 outer edge east of the halt (x 18..66): model planters, palms in the gaps, beds, vines"""
    x = 18.0
    k = 0
    while x < 66.0:
        b = min(66.35, x + 12.5)
        # bed planting on the planter top (y 245.15)
        xx = x + 0.6
        while xx < b - 0.5:
            c = rs.rand()
            p = (xx, Y4 + 1.15, 169.4 + rs.uniform(-0.6, 0.6))
            if c < 0.45:
                gf.fern(kit, cam, p, rs.uniform(0.9, 1.4), lit=0.8, seed=700 + k)
            elif c < 0.85:
                gf.bush(kit, cam, p, rs.uniform(1.6, 2.6), rs.uniform(1.4, 2.2), lit=0.75, seed=720 + k)
            else:
                gf.flowers(kit, cam, (p[0], p[1] + 0.5, p[2] + 0.3), 0.9, seed=740 + k)
            xx += rs.uniform(0.8, 1.2)
            k += 1
        # a palm in the gap
        if b < 66.0:
            gp = (b + 0.75, Y4, 169.5)
            gf.palm(kit, cam, gp, rs.uniform(9.0, 12.0), kind="feather" if k % 3 else "fan", lit=0.75, seed=760 + k,
                    lean=rs.uniform(-0.5, 0.5))
            gf.uplight(kit, cam, (gp[0], Y4 + 0.1, gp[2] + 0.8), 3.0, 0.9)
        gf.vines(kit, cam, (x, Y4 + 1.15, ZE + 0.08), (b, Y4 + 1.15, ZE + 0.08), drop_m=(2.5, 9.0), seed=780 + k,
                 density=0.9, lit=0.5)
        x = b + 1.5


def flight_life(kit, cam, rs):
    """corner 4: bollards on the outer side wall, lanterns on the riser, the stepped planter's
    palms and vines, people climbing"""
    feet = flight_feet()
    for xb in np.arange(FX0 - 0.5, 66.5, -8.0):             # bollards every 8 m on both side walls
        yb = flight_y(xb) + 1.25
        gf.bollard(kit, cam, (xb, yb, 164.55), 0.9)
        gf.bollard(kit, cam, (xb, yb, ZR + 1.6 + 0.05), 0.9)
    for i, (x, y) in enumerate(feet):
        gf.lantern(kit, cam, (x - 1.0, y + 2.6, ZR + 0.3), 0.6)
        if i % 2 == 1 and i < len(feet) - 1:
            # a residents' door on the landing, a tall window above it (some lit)
            xl = x - FL["run_per_flight"] - 2.6
            yl = y + FL["rise_per_flight"]
            d = cam.depth((xl, yl, ZR))
            gf.quad3d(kit, cam, [(xl, yl, ZR + 0.03), (xl + 1.6, yl, ZR + 0.03), (xl + 1.6, yl + 3.0, ZR + 0.03),
                                 (xl, yl + 3.0, ZR + 0.03)], gf.hz("#e0a058", d, 0.4), at="min", zoff=-0.01,
                      emissive=True)
            gf.window(kit, cam, (xl + 0.1, yl + 6.0, ZR + 0.03), (1, 0, 0), w_m=1.4, h_m=4.0, lit=(i % 4 == 1),
                      seed=650 + i)
    # the stepped planter (z 165..172, top 1.2 above the flights): palms, ferns, vines over the edge
    x = 70.0
    k = 0
    while x < FX0 - 1.0:
        y = flight_y(x) + 1.2
        c = rs.rand()
        if k % 6 == 2:
            gf.palm(kit, cam, (x, y, 168.5), rs.uniform(8.0, 11.0), kind="feather", lit=0.75, seed=800 + k,
                    lean=rs.uniform(-0.4, 0.4))
            gf.uplight(kit, cam, (x, y + 0.1, 169.4), 2.8, 0.9)
        elif c < 0.5:
            gf.bush(kit, cam, (x, y, 168.2 + rs.uniform(-1, 1)), rs.uniform(1.8, 2.8), rs.uniform(1.0, 1.8), lit=0.7,
                    seed=820 + k)
        else:
            gf.fern(kit, cam, (x, y, 168.2 + rs.uniform(-1, 1)), rs.uniform(1.0, 1.5), lit=0.75, seed=840 + k)
        if k % 5 == 4:
            gf.flowers(kit, cam, (x + 0.4, y + 0.5, 169.3), 0.8, seed=860 + k)
        x += rs.uniform(1.6, 2.6)
        k += 1
    for i in range(0, 9):
        xa = 66.5 + i * 9.6
        gf.vines(kit, cam, (xa, flight_y(xa) + 1.2, ZE + 0.08), (xa + 9.6, flight_y(xa + 9.6) + 1.2, ZE + 0.08),
                 drop_m=(2.0, 7.0), seed=880 + i, density=0.9, lit=0.5)
    # the riser-side step band: ferns, trailing plants, a small uplight per flight
    for i, (x, y) in enumerate(feet):
        xa = x - FL["run_per_flight"] - FL["landing"]
        yb = y + FL["rise_per_flight"] + 3.2
        gf.vines(kit, cam, (xa, yb, ZR + 1.15), (x, yb, ZR + 1.15), drop_m=(0.8, 3.0), seed=1200 + i, density=1.3, lit=0.5)
        for j, xx in enumerate(np.arange(xa + 0.6, x, 1.5)):
            gf.fern(kit, cam, (xx, yb, ZR + 0.6), rs.uniform(0.7, 1.0), lit=0.6, seed=1220 + 9 * i + j)
    # a big palm in the stepped planter (now mid-ground, whole crown in frame)
    gf.palm(kit, cam, (93.0, flight_y(93.0) + 1.2, 169.6), 12.0, kind="feather", lit=0.6, seed=899, lean=-0.3)
    gf.uplight(kit, cam, (93.0, flight_y(93.0) + 1.3, 170.2), 3.0, 0.9)
    # people on the flights (climbing west, a few coming down)
    for x, z, fl in ((67.5, 153.0, 0), (69.5, 158.5, 1), (72.0, 156.5, 0), (75.5, 152.0, 1), (78.6, 160.0, 0),
                     (81.0, 155.0, 0), (84.5, 151.5, 1), (88.0, 158.5, 0), (101.0, 154.0, 0), (99.0, 160.5, 1),
                     (106.0, 157.0, 0), (110.5, 153.0, 0), (115.0, 160.0, 1), (121.0, 155.5, 0), (127.5, 158.0, 0),
                     (133.0, 153.5, 1), (139.0, 157.5, 0), (146.0, 155.0, 0), (150.5, 160.0, 1)):
        gf.person(kit, cam, (x, flight_y(x), z), "stairs", flip=bool(fl))


def halt(kit, cam, rs):
    """the NORTH HILL halt: lamps under the canopy, the train's windows, people on the footway"""
    d0 = cam.depth((14.0, 247.0, 210.0))
    for z in np.arange(192.0, 250.0, 12.0):
        u, v, d = cam.project((13.0, 250.6, z))
        kit.lamp(u, v, d, r_px=max(1.5, cam.px(0.25, d)), color="#e8b070", core="#fff0c8", halo=4.0, halo_alpha=0.5,
                 spill=None)
    # the streamliner's lit windows on its east side (x 3.0)
    for z in np.arange(180.0, 244.0, 3.4):
        gf.quad3d(kit, cam, [(3.05, Y4 + 2.4, z), (3.05, Y4 + 2.4, z + 2.2), (3.05, Y4 + 3.7, z + 2.2), (3.05, Y4 + 3.7, z)],
                  gf.hz("#d39656", d0, 0.4), at="min", zoff=-0.02, emissive=True)
    gf.stroke3d(kit, cam, [(3.06, Y4 + 4.4, 176.5), (3.06, Y4 + 4.4, 245.5)], 0.12, gf.hz("#5d6a72", d0), zoff=-0.03)
    for x, z, kind, fl in ((10.0, 182.0, "walker", 0), (12.5, 190.0, "walker", 0), (8.5, 198.0, "bridge", 1),
                           (15.0, 205.0, "walker", 0), (11.0, 220.0, "walker", 1), (9.5, 176.5, "walker", 0)):
        gf.person(kit, cam, (x, Y4, z), kind, flip=bool(fl))


def signs(kit, cam):
    sign(kit, cam, (15.0, 252.5, 203.0), (0, 0, -1), 2.3, "NORTH HILL", zfix=cam.depth((15.0, 252.5, 192.0)) - 4.0)
    # on the cornice, straight over the cafe's awning (x 21.35..35.35)
    sign(kit, cam, (23.2, 252.75, ZR + 1.6), (1, 0, 0), 2.6, "CAFE", board=True,
         zfix=cam.depth((28.0, 254.0, ZR + 1.6)) - 3.0)


def upper_shelves(kit, cam, rs):
    """S8 (the next south shelf, L5 316) and the end of S7 (east face, 298): planter edges with palms,
    beds and vines over the edge; the S8 corner flight's stepped planter; palms against the sky"""
    from spiral_model import STRIPS as SS
    # S8 planters: model troughs at z 143.4..148, y 316..317.15, cut every 14 m with palm gaps
    for (xa, xb) in ((12.5, 68.5), (-142.0, -48.5)):
        x = xa
        k = 0
        while x < xb - 0.5:
            c = rs.rand()
            p = (x, 317.15, 145.6 + rs.uniform(-0.8, 0.8))
            if c < 0.5:
                gf.bush(kit, cam, p, rs.uniform(1.8, 2.8), rs.uniform(1.4, 2.4), lit=0.7, seed=1600 + k)
            elif c < 0.85:
                gf.fern(kit, cam, p, rs.uniform(1.0, 1.6), lit=0.75, seed=1650 + k)
            else:
                gf.flowers(kit, cam, (p[0], p[1] + 0.6, p[2] + 0.5), 0.9, seed=1700 + k)
            if k % 9 == 4:
                gf.palm(kit, cam, (x, 316.0, 145.0), rs.uniform(9.0, 12.5), kind="feather" if k % 2 else "fan",
                        lit=0.6, seed=1720 + k, lean=rs.uniform(-0.5, 0.5))
                gf.uplight(kit, cam, (x, 316.2, 146.2), 3.0, 0.9)
            x += rs.uniform(1.0, 1.6)
            k += 1
        gf.vines(kit, cam, (xa, 317.1, ZR + 0.08), (xb, 317.1, ZR + 0.08), drop_m=(1.2, 4.2), seed=1750 + int(xa),
                 density=1.0, lit=0.45)
    # the S8 corner flight (x 130 -> 68.6, climbing west from S7 298): its stepped planter z 140..148
    fb = SS[8]["stair"]
    x = 70.0
    k = 0
    while x < 129.0:
        y = stair_height(fb, 298.0, 130.0 - x) + 1.2
        if k % 5 == 2:
            gf.palm(kit, cam, (x, y, 145.0), rs.uniform(9.0, 12.0), kind="feather", lit=0.55, seed=1780 + k,
                    lean=rs.uniform(-0.4, 0.4))
            gf.uplight(kit, cam, (x, y + 0.1, 146.0), 3.0, 0.9)
        else:
            gf.bush(kit, cam, (x, y, 145.0 + rs.uniform(-1, 1)), rs.uniform(1.8, 2.8), rs.uniform(1.2, 2.0), lit=0.65,
                    seed=1800 + k)
        x += rs.uniform(1.6, 2.4)
        k += 1
    for i in range(7):
        xa = 69.0 + i * 8.7
        ya, yb = stair_height(fb, 298.0, 130.0 - xa) + 1.2, stair_height(fb, 298.0, 130.0 - xa - 8.7) + 1.2
        gf.vines(kit, cam, (xa, ya, ZR + 0.08), (xa + 8.7, yb, ZR + 0.08), drop_m=(1.5, 5.0), seed=1830 + i,
                 density=0.9, lit=0.45)
        gf.bollard(kit, cam, (xa + 4.0, stair_height(fb, 298.0, 130.0 - xa - 4.0) + 1.25, 140.4), 0.9)
    # S7 (east face, 298): the outer planter edge at x 151.5, palms against the sky
    for i, z in enumerate(np.arange(60.0, 147.0, 7.0)):
        if i % 2 == 0:
            gf.palm(kit, cam, (151.5, 298.0, z), rs.uniform(9.0, 13.0), kind="feather" if i % 4 else "fan", lit=0.4,
                    seed=1860 + i, lean=rs.uniform(-0.5, 0.5))
            gf.uplight(kit, cam, (151.0, 298.2, z + 0.5), 3.0, 0.8)
        gf.bush(kit, cam, (151.5, 299.15, z + 3.5), rs.uniform(2.0, 3.0), rs.uniform(1.4, 2.2), lit=0.6, seed=1880 + i)
    # people on S8 and its flight
    for x, z, kind, fl in ((30.0, 136.0, "walker", 0), (44.0, 133.0, "walker", 1), (55.0, 137.0, "bridge", 0),
                           (-60.0, 135.0, "walker", 1), (-80.0, 136.0, "walker", 0)):
        gf.person(kit, cam, (x, 316.0, z), kind, flip=bool(fl))
    for x, z, fl in ((80.0, 131.0, 0), (92.0, 134.0, 1), (104.0, 130.0, 0), (117.0, 133.0, 0)):
        gf.person(kit, cam, (x, stair_height(fb, 298.0, 130.0 - x), z), "stairs", flip=bool(fl))


def lap3_riser(kit, cam, rs):
    """the lap-3 riser over S8 (z 124, 316 -> 412): a few tall residents' windows, ledge vines"""
    for gi, (x, y, n, lits) in enumerate(((22.0, 322.0, 2, (True, False)), (46.0, 322.5, 2, (False, False)),
                                          (-70.0, 323.0, 2, (False, True)), (34.0, 342.0, 1, (True,)),
                                          (58.0, 341.0, 2, (False, False)))):
        for j in range(n):
            gf.window(kit, cam, (x + j * 2.1, y, 124.03), (1, 0, 0), w_m=1.4, h_m=3.8, lit=lits[j], seed=1900 + 3 * gi + j)
    for i, (xa, xb) in enumerate(((16.0, 65.68), (-77.68, -52.0))):
        for y in (338.0, 356.0):
            gf.vines(kit, cam, (xa, y, 126.55), (xb, y, 126.55), drop_m=(1.5, 6.0), seed=1950 + i + int(y), density=1.4,
                     lit=0.45)
            for x in np.arange(xa + 1.0, xb, 2.2):
                gf.bush(kit, cam, (x, y, 125.6), rs.uniform(1.4, 2.2), rs.uniform(1.0, 1.6), lit=0.6, seed=int(x * 7 + y))


def lap1_ledges(kit, cam, rs):
    """the lap-1 riser under the S4 edge (z 172): its hanging-garden ledges at 202 and 220, planted"""
    for i, y in enumerate((220.0, 202.0, 184.0)):
        gf.garden_bed(kit, cam, (16.2, y, 174.35), (96.2, y, 174.35), depth_m=1.6, seed=2000 + i, palms=4,
                      lit=0.7 - 0.12 * i, palm_h=(5.0, 8.0), vine_drop=(2.0, 8.0), facing=(0, 1))
        gf.garden_bed(kit, cam, (-108.2, y, 174.35), (-52.2, y, 174.35), depth_m=1.6, seed=2010 + i, palms=3,
                      lit=0.6 - 0.12 * i, palm_h=(5.0, 8.0), vine_drop=(2.0, 8.0), facing=(0, 1))


def near_life(kit, cam, rs):
    """the near tower: tall windows, vines from its ledges, a palm silhouette rising in front of it"""
    from math import radians
    yw = radians(CAM["yaw_deg"])
    right = (math.cos(yw), 0.0, math.sin(yw))
    for j, (s, y, lit) in enumerate(((NEAR_S + 3.0, 266.0, True), (NEAR_S + 3.0, 285.0, False),
                                     (NEAR_S + 3.0, 247.0, True), (NEAR_S + 3.0, 228.0, False))):
        p = near_pt(s, NEAR_T - 0.02, y)
        gf.window(kit, cam, p, right, w_m=1.5, h_m=6.5, lit=lit, seed=2100 + j)
    for yl in (262.0, 281.5):
        gf.vines(kit, cam, near_pt(NEAR_S - 1.5, NEAR_T - 1.62, yl), near_pt(NEAR_S + 12.0, NEAR_T - 1.62, yl),
                 drop_m=(0.8, 4.0), seed=2120 + int(yl), density=1.6, lit=0.3)
        for k, s in enumerate(np.arange(NEAR_S - 1.0, NEAR_S + 12.0, 1.3)):
            gf.fern(kit, cam, near_pt(s, NEAR_T - 0.9, yl), 0.9, lit=0.35, seed=2140 + k + int(yl))
    # a palm on a lower balcony of the near tower: its crown rises into the bottom right
    gf.palm(kit, cam, near_pt(NEAR_S - 4.0, NEAR_T - 4.0, 255.0), 12.0, kind="feather", lit=0.12, seed=2160, lean=-0.6)


def halt_edge(kit, cam, rs):
    """the halt bridge's east edge: flower troughs inside the rail, vines over the deep beam,
    panel joints and small lamps under the deck edge"""
    for i, z in enumerate(np.arange(176.0, 300.0, 9.0)):
        gf.planter(kit, cam, (16.6, Y4, z), (16.6, Y4, z + 6.5), h_m=0.6, depth_m=1.0, facing=(1, 0))
        xx = z + 0.5
        while xx < z + 6.2:
            gf.fern(kit, cam, (16.9, Y4 + 0.6, xx), rs.uniform(0.6, 0.9), lit=0.6, seed=1000 + int(xx * 7))
            xx += rs.uniform(0.9, 1.4)
        gf.vines(kit, cam, (18.08, Y4 - 0.1, z), (18.08, Y4 - 0.1, z + 6.5), drop_m=(1.0, 4.5), seed=1100 + i,
                 density=0.8, lit=0.4)
        d = cam.depth((18.1, 240.0, z))
        if d > 1:
            gf.stroke3d(kit, cam, [(18.1, 238.0, z - 1.25), (18.1, 244.0, z - 1.25)], 0.18, gf.hz("#1a2328", d), zoff=-0.02)
            u, v, dd = cam.project((18.2, 238.6, z + 3.2))
            if dd > 1:
                kit.lamp(u, v, dd, r_px=max(1.2, cam.px(0.18, dd)), color="#e8b070", core="#fff0c8", halo=3.0,
                         halo_alpha=0.4, spill=None)


def lower_wall(kit, cam, rs):
    """the lap-1 riser under the S4 edge (z 172, falling to S0 at 144): a few tall lit windows of
    the lap-1 loggia flats and vines from the planter edge (the reference's dark lower walls)"""
    for gi, (x, y, n, lits) in enumerate(((22.0, 233.0, 2, (True, True)), (40.0, 233.5, 1, (False,)),
                                          (52.0, 226.0, 2, (True, False)), (30.0, 219.0, 2, (False, True)),
                                          (8.0, 224.0, 1, (True,)), (-6.0, 230.0, 2, (False, True)),
                                          (-14.0, 214.0, 1, (True,)), (2.0, 206.0, 2, (False, False)),
                                          (14.0, 208.0, 1, (True,)), (-30.0, 224.0, 2, (True, False)))):
        for j in range(n):
            gf.window(kit, cam, (x + j * 2.2, y, ZE + 0.03), (1, 0, 0), w_m=1.4, h_m=4.0, lit=lits[j], seed=980 + 3 * gi + j)


def lower_laps(kit, cam, rs):
    """S0 (lap 1, y 144) and the market ring under the halt bridge: a few dim palms and lights"""
    for x in np.arange(-150.0, 10.0, 13.0):
        gf.palm(kit, cam, (x + rs.uniform(-3, 3), 144.0, 193.5), rs.uniform(9, 12), kind="feather", lit=0.4,
                seed=900 + int(x))
        gf.uplight(kit, cam, (x, 144.1, 194.0), 3.0, 0.6)


FLOOR_NAMES = {"strip4", "HALT_BRIDGE", "BRIDGEHEAD"}


def unnudge_floors(kit, n0):
    """gk3d keeps its order monotone by nudging z; a few walkable tops of S4 and the halt get pushed
    far in front of where they stand and then cover the cafe tables and beds on them. Put those
    tops back at their own depth (nothing gk3d draws stands on them in front)."""
    k = 0
    for p in kit.parts[n0:]:
        if p["name"] in FLOOR_NAMES and p["z"] < p["d"] - 1.5:
            p["z"] = p["d"]
            k += 1
    return k


def build(kit, cam, seed=7):
    rs = np.random.RandomState(seed)
    sc = Scene(kit, cam, split_m=7.0, lit_y=216.0, black_y=180.0, light_yaw=LIGHT_YAW)
    build_massing(Filtered(sc), "near", near=NEAR_LOD)
    hall_solids(sc)
    extra_solids(sc)
    n0 = len(kit.parts)
    st = sc.flush()
    unnudge_floors(kit, n0)
    hall_glass(kit, cam)
    hall_life(kit, cam, rs)
    shops(kit, cam)
    riser_homes(kit, cam, rs)
    street(kit, cam, rs)
    planter_edge(kit, cam, rs)
    flight_life(kit, cam, rs)
    halt(kit, cam, rs)
    lower_wall(kit, cam, rs)
    halt_edge(kit, cam, rs)
    signs(kit, cam)
    hall_b(kit, cam, rs)
    west_street(kit, cam, rs)
    upper_shelves(kit, cam, rs)
    lap3_riser(kit, cam, rs)
    lap1_ledges(kit, cam, rs)
    near_life(kit, cam, rs)
    return sc, st


def run(fast=False):
    t0 = time.time()
    kit = Kit("city", ss=1) if fast else Kit("city")
    cam = Cam(**CAM)
    backdrop(kit, cam, seed=5, viaduct_d=900.0, viaduct_span=(-200.0, 700.0), lift=35.0)
    sc, st = build(kit, cam)
    path = os.path.join(OUT, "spiral_place" + ("_fast" if fast else "") + ".png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    run("--fast" in sys.argv)
