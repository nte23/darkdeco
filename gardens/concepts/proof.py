#!/usr/bin/env python3
"""proof.py -- THE GARDENS kit proof: the owner's reference re-staged with gk3d + gkflora.

    python gardens/concepts/proof.py            close 3/4 view from the neighbouring balcony -> _work/proof.png
    python gardens/concepts/proof.py --far      the same world from about 300 m             -> _work/proof_far.png
    add --fast for a quick 1x-supersampled preview (_fast in the name)

ONE world, built only from kit calls in world metres (x east, y up, z south); the two cameras
only differ in Cam(...). The pyramid's main face looks south (+z): five tiers 7 m high stepping
back 11 m and in 9 m per side, the promenade (y 0) along the foot of tier 1, a lower terrace
(y -14) under it, the axial stair (x -5..5) climbing north in five flights, the temple on top.
The palm house stands on terrace 2 east, the cafe on terrace 1 east, the big shops on the
promenade east; a bridge runs west from the promenade into the canyon; the near-black tower
of the neighbouring block stands south-east, between the camera and the canyon.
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
from gk3d import (Scene, backdrop, CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, PARAPET, NEAR)  # noqa: E402
import gkflora as gf                                 # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"

TH, D, NT = 6.0, 9.0, 8           # tier height, terrace depth, number of tiers
HW0, IN = 100.0, 7.0               # half width of tier 1, step in per tier and side
BACK = -150.0                      # back of the pyramid piece
SW = 5.0                           # half width of the axial stair
RUN = 7.0                          # run of one flight
# the near tower of the neighbouring block: its own frame (origin, along-face, out-of-face), chosen
# so its broad face is square to the close view; NEAR_FOOT is its footprint (x, z)
NO, NR, NF = (69.5, 49.9), (0.7157, -0.6984), (-0.6984, -0.7157)
NEAR_FOOT = [(29.0, 65.67), (49.75, 45.42), (33.37, 40.44), (18.52, 54.93)]
NEAR_LEDGES = (3.9, 9.4)


def near_pt(s, t, y):
    """a world point in the near tower's frame: s along its face (m), t out of the face plane (m)"""
    return (NO[0] + NR[0] * s + NF[0] * t, y, NO[1] + NR[1] * s + NF[1] * t)


def hw(k):
    return HW0 - (k - 1) * IN


def zf(k):
    """front wall line of tier k (1..NT)"""
    return -(k - 1) * D


CLOSE = dict(pos=(69.5, 12.4, 49.9), yaw_deg=-44.3, f=1000.0, u0=836.0, v0=462.0)
FAR = dict(pos=(-160.0, 52.0, 200.0), yaw_deg=22.0, f=1000.0, u0=836.0, v0=370.0)

# the viewing roof and a dark tower 300 m south-west of the pyramid, where the far view stands
FO, FR, FF = (-160.0, 200.0), (0.9272, 0.3746), (0.3746, -0.9272)


def far_pt(s, t, y):
    """a world point in the viewing roof's frame: s across (m, + = east-north-east), t ahead (m)"""
    return (FO[0] + FR[0] * s + FF[0] * t, y, FO[1] + FR[1] * s + FF[1] * t)


# ---------------------------------------------------------------------------------------------
# solids
# ---------------------------------------------------------------------------------------------
def solids(sc):
    # promenade (y 0) and the wall under it, the lower terrace (y -14) and its drop into the dark
    sc.floor(-150, 105, 0, 12, 0, name="promenade")
    sc.box(-150, 105, -14, -1.3, 11.6, 12.0, mat=FASCIA, skip="tbn", name="prom_wall")
    sc.box(-150, 105, -1.3, 0, 11.2, 12.25, mat=CONCRETE_DARK, skip="bn", name="prom_edge")
    sc.floor(-150, 105, 12, 26, -14, name="lower")
    sc.box(-150, 105, -28, -15.2, 25.6, 26.0, mat=FASCIA, skip="tbn", name="lower_wall")
    sc.floor(-150, 105, 26, 40, -28, name="lower2")
    sc.box(-150, 105, -70, -29.2, 39.6, 40.0, mat=FASCIA, skip="tbn", name="lower2_wall")
    sc.box(-150, 105, -29.2, -28, 39.2, 40.25, mat=CONCRETE_DARK, skip="bn", name="lower2_edge")
    sc.stair((-40, -28, 26.4), (-40, -28, 30.4), 14.0, 17.0, side_walls=False, direction=(1, 0))
    sc.floor(-23, -16, 26, 30.4, -14, name="landing2")
    sc.box(-150, 105, -15.2, -14, 25.2, 26.25, mat=CONCRETE_DARK, skip="bn", name="lower_edge")
    # pilasters on the wall under the promenade (the reference's big piers)
    for x in np.arange(-146.0, 104.0, 12.5):
        sc.box(x - 0.7, x + 0.7, -28.0, -1.4, 12.0, 12.7, mat=CONCRETE_DARK, skip="bn", name="pier")
    # the tiers
    for k in range(1, NT + 1):
        y0, y1 = (k - 1) * TH, k * TH
        sc.box(-hw(k), hw(k), y0, y1, BACK, zf(k), mat=CONCRETE, skip="tbn", name="tier%d" % k)
        # terrace k: the strip in front of tier k+1, plus the side strips where it steps in
        if k < NT:
            sc.floor(-hw(k), hw(k), zf(k + 1), zf(k), y1, name="terrace%d" % k)
            for s in (-1, 1):
                xa, xb = sorted((s * hw(k + 1), s * hw(k)))
                sc.floor(xa, xb, BACK, zf(k + 1), y1, name="terrace%d_side" % k)
        else:
            sc.floor(-hw(k), hw(k), BACK, zf(k), y1, name="summit")
    # piers on the tier walls: vertical breaks with a lit and a dark side (not on every bay)
    for k in range(1, NT + 1):
        y0, y1 = (k - 1) * TH, k * TH
        for x in np.arange(-hw(k) + 4.0, hw(k) - 3.0, 23.0 - k):
            if abs(x) < SW + 4 or any(a - 1.5 < x < b + 1.5 and kk == k for a, b, kk in SHOPS):
                continue
            sc.box(x - 0.8, x + 0.8, y0, y1 - 0.4, zf(k) - 0.1, zf(k) + 0.9, mat=CONCRETE, skip="bn", name="pier")
    # the axial stair: one flight per tier, landings are the terrace floors
    for k in range(1, NT + 1):
        y0 = (k - 1) * TH
        foot = zf(k) + RUN
        sc.stair((-SW, y0, foot), (SW, y0, foot), TH, RUN, side_walls=True, wall_w=1.6, wall_h=1.0, wall_mat=PARAPET)
    # the temple on the summit: a broad blunt base, a narrower block, the lit door, one fret relief
    ys = NT * TH
    zt = zf(NT) - 8.0
    sc.tier((-18, 18, zt - 26, zt), (-16.5, 16.5, zt - 24.5, zt - 1.5), ys, ys + 8.5, mat=CONCRETE, skip="b",
            name="temple")
    sc.box(-10, 10, ys + 8.5, ys + 15.5, zt - 20, zt - 4, mat=CONCRETE, skip="b", name="temple_top")
    sc.box(-4.2, 4.2, ys, ys + 9.6, zt, zt + 1.6, mat=PARAPET, skip="b", name="portal")
    sc.quad([(-1.9, ys, zt + 1.62), (1.9, ys, zt + 1.62), (1.9, ys + 4.8, zt + 1.62), (-1.9, ys + 4.8, zt + 1.62)],
            ("#c57d3f", "#f3ab52"), kind="glow", name="temple_door")
    sc.wash((0.0, ys + 2.0, zt + 3.5), 9.0, 1.2)
    fret(sc, 0.0, ys + 12.0, zt - 4 + 0.04, 11.0, 5.0)
    # the short flight from the summit floor up to the portal sill is the floor itself; side
    # stairs: down from the promenade to the lower terrace (west), open profile against the wall
    sc.stair((-104, -14, 12.4), (-104, -14, 16.4), 14.0, 17.0, side_walls=False, direction=(1, 0))
    sc.floor(-87, -80, 12, 16.4, 0, name="landing")
    sc.box(-87, -80, -1.3, 0, 12, 16.4, mat=CONCRETE_DARK, skip="t", name="landing_slab")
    viewing_roof(sc)
    # the bridge west into the canyon
    sc.floor(-235, -150, 3, 8, 0, name="bridge")
    sc.box(-235, -150, -1.6, 0, 3, 8, mat=FASCIA, skip="t", name="bridge_slab")
    for x in (-205, -175):                       # two slim piers falling into the haze
        sc.box(x - 2, x + 2, -120, -1.6, 3.5, 7.5, mat=FASCIA, skip="t", name="bridge_pier")
    # the near-black tower of the neighbouring block (crops the left edge in the close view)
    sc.prism([(x, -120.0, z) for x, z in NEAR_FOOT], 215.0, mat=NEAR, name="near_tower")
    for yl in NEAR_LEDGES:                       # planter ledges on its face (hanging plants)
        sc.prism([near_pt(-40, 17.0, yl - 0.7), near_pt(-11.4, 17.0, yl - 0.7), near_pt(-11.4, 16.2, yl - 0.7),
                  near_pt(-40, 16.2, yl - 0.7)], 0.7, mat=NEAR, name="near_ledge")


def viewing_roof(sc):
    """a roof garden on a neighbouring block, and a dark tower beside it (the far view's frame)"""
    dark = NEAR.tinted("roof", 0.75)
    sc.prism([far_pt(-90, 8, -60), far_pt(90, 8, -60), far_pt(90, 18, -60), far_pt(-90, 18, -60)], 104.0, mat=dark,
             name="roof")
    sc.prism([far_pt(-90, 17.6, 44), far_pt(90, 17.6, 44), far_pt(90, 18.0, 44), far_pt(-90, 18.0, 44)], 1.1, mat=dark,
             name="roof_parapet")
    sc.prism([far_pt(-60, 34, -80), far_pt(-36, 34, -80), far_pt(-36, 58, -80), far_pt(-60, 58, -80)], 200.0, mat=NEAR,
             name="far_tower")


def fret(sc, xc, yc, z, w, h):
    """one Mesoamerican stepped fret (xicalcoliuhqui) relief: a dark recessed band in a frame"""
    dark, lip = "#2b2d2e", "#5b5754"
    t = 0.55
    x0, x1, y0, y1 = xc - w / 2, xc + w / 2, yc - h / 2, yc + h / 2

    def q(a, b, c, d_, col, off):
        sc.quad([(a, c, z + off), (b, c, z + off), (b, d_, z + off), (a, d_, z + off)], col, kind="wall",
                two_sided=False, name="fret")
    q(x0, x1, y0, y1, dark, 0.02)                                  # recessed field
    q(x0 + t, x1 - t, y0 + t, y1 - t, "#3d3e3e", 0.05)              # raised panel
    # the key: a hook from the left (spiral) and a stepped hook from the right
    m = (y0 + y1) / 2
    q(x0 + t, xc - 0.3, m - 0.3, m + 0.3, dark, 0.08)
    q(xc - 0.9, xc - 0.3, m - 0.3, y1 - t - 0.6, dark, 0.08)
    q(xc - 2.6, xc - 0.3, y1 - t - 1.2, y1 - t - 0.6, dark, 0.08)
    q(xc + 0.3, x1 - t, m - 0.3, m + 0.3, dark, 0.08)
    q(xc + 0.3, xc + 0.9, y0 + t + 0.6, m + 0.3, dark, 0.08)
    q(xc + 0.3, xc + 2.6, y0 + t + 0.6, y0 + t + 1.2, dark, 0.08)
    q(x0 - 0.2, x1 + 0.2, y1, y1 + 0.35, lip, 0.12)                # lit cornice line


# ---------------------------------------------------------------------------------------------
# rails and lights that belong to the solids' painter's order
# ---------------------------------------------------------------------------------------------
def rails_and_washes(sc):
    # promenade edge: open at the stair landing (x -87..-80)
    sc.rail((-150, 0, 11.9), (-87, 0, 11.9))
    sc.rail((-80, 0, 11.9), (105, 0, 11.9))
    sc.rail((-87, 0, 16.3), (-80, 0, 16.3))
    sc.rail((-80, 0, 11.9), (-80, 0, 16.3))
    sc.rail((-104, -14, 25.9), (-23, -14, 25.9))
    sc.rail((-16, -14, 25.9), (105, -14, 25.9))
    sc.rail((-150, -28, 39.9), (105, -28, 39.9))
    sc.rail((-235, 0, 3.1), (-150, 0, 3.1))
    sc.rail((-235, 0, 7.9), (-150, 0, 7.9))
    # the cafe terrace (terrace 1 east) has a thin rail instead of beds
    sc.rail((10, TH, -0.3), (38, TH, -0.3))
    # shop light on the floors in front of the promenade shops and terrace shops
    for x0, x1, k in SHOPS:
        y = (k - 1) * TH
        sc.wash(((x0 + x1) / 2, y + 1.4, zf(k) + 1.6), 4.5 + 0.35 * (x1 - x0), 1.4)
    for k in range(1, NT + 1):
        y0 = (k - 1) * TH
        for sx in (-SW - 0.65, SW + 0.65):
            sc.wash((sx, y0 + 1.5, zf(k) + RUN + 0.6), 3.2, 0.8)


# shops: (x0, x1, tier) -- each sits at the foot of tier k's wall
SHOPS = [(-96, -88, 1), (-74, -66, 1), (-52, -44, 1), (-30, -22, 1), (-17, -9, 1),
         (10, 17, 1), (20, 28, 1), (31, 38, 1), (41, 58, 1),
         (-78, -71, 2), (-62, -56, 2), (-46, -39, 2), (-24, -16, 2), (10, 16, 2),
         (-50, -44, 3), (-30, -24, 3), (-14, -8, 3), (56, 62, 3), (-38, -32, 4), (-14, -8, 4), (10, 16, 4),
         (44, 50, 4), (-22, -16, 5), (12, 18, 5), (-12, -7, 6), (24, 29, 6)]


# ---------------------------------------------------------------------------------------------
# life: shops, windows, beds, palms, vines, the palm house, the cafe, people
# ---------------------------------------------------------------------------------------------
def life(kit, cam, rs):
    # -- shops ------------------------------------------------------------------------------
    for i, (x0, x1, k) in enumerate(SHOPS):
        y, z = (k - 1) * TH, zf(k) + 0.02
        big = x1 - x0 > 12
        inside = "cafe" if (i % 3 == 1 or big) else ("figures" if i % 3 == 2 else "display")
        awning = "maroon" if (big or i % 4 == 0) else ("slate" if i % 4 == 2 else None)
        gf.shopfront(kit, cam, (x0, y, z), (x1, y, z), height_m=4.2 if big else 3.6, awning=awning,
                     inside=inside, seed=i, door=not big, wash=False)
    # -- residents' windows: a few tall lit pairs in the upper part of the tier walls ------------
    for k in range(1, NT + 1):
        y, z = (k - 1) * TH + 4.0, zf(k) + 0.02
        xs = np.arange(-hw(k) + 6, hw(k) - 6, 9.5)
        for j, x in enumerate(xs):
            if abs(x) < SW + 3 or rs.rand() < 0.3:
                continue
            if any(a - 1 < x < b + 1 and kk == k for a, b, kk in SHOPS) and rs.rand() < 0.6:
                continue
            gf.window(kit, cam, (x, y, z), (1, 0, 0), w_m=1.3, h_m=2.6, lit=rs.rand() < 0.75, seed=k * 50 + j)
    # lower terrace homes (in the wall under the promenade, between the piers)
    for j, x in enumerate(np.arange(-146.0 + 6.25, 100, 12.5)):
        for row, yw in enumerate((-12.6, -6.6)):
            if rs.rand() < 0.4:
                continue
            gf.window(kit, cam, (x - 0.75 + (row * 2 - 1) * 2.2 * (j % 2), yw, 12.02), (1, 0, 0), w_m=1.5, h_m=3.4,
                      lit=rs.rand() < 0.8, seed=900 + 2 * j + row)
    # -- garden beds on the terrace edges (vines over the wall below), leaving the stair open -----
    for k in range(1, NT):
        y, z = k * TH, zf(k) - 0.15
        x = -hw(k) + 2.0
        while x < hw(k) - 4:
            L = rs.uniform(9, 17)
            a, b = x, min(x + L, hw(k) - 2)
            if a < SW + 2.2 and b > -SW - 2.2:          # the stair opening
                if a < -SW - 2.2:
                    b = -SW - 2.2
                else:
                    x = SW + 2.2
                    continue
            if k == 1 and b > 10 and a < 38:            # the cafe terrace
                x = 38
                continue
            if (k == 2 and b > 14 and a < 54) or (k == 3 and b > 36 and a < 56):   # palm house frontage
                gf.garden_bed(kit, cam, (a, y, z), (b, y, z), depth_m=1.4, seed=k * 100 + int(a), palms=0,
                              lit=0.8, h_m=0.6, vine_drop=(1.5, 5.0))
            elif b - a > 3:
                gf.garden_bed(kit, cam, (a, y, z), (b, y, z), depth_m=1.8, seed=k * 100 + int(a),
                              palms=int(rs.rand() < 0.7) + int(rs.rand() < 0.3), lit=0.8,
                              palm_h=(6.0, 9.5), vine_drop=(1.0, 3.2))
            x = b + rs.uniform(2.5, 6.0)
    # beds along the side terraces where the pyramid steps in (west and east ends), facing out
    for k in range(1, NT):
        y = k * TH
        for sgn in (-1, 1):
            xe = sgn * (hw(k) - 0.15)
            z = zf(k + 1) - 1.5
            while z > zf(k + 1) - 46:
                L = rs.uniform(8, 13)
                gf.garden_bed(kit, cam, (xe, y, z), (xe, y, z - L), depth_m=1.6, seed=1200 + 31 * k + int(z) * sgn,
                              palms=int(rs.rand() < 0.5), lit=0.75, palm_h=(6.0, 9.0), facing=(sgn, 0),
                              vine_drop=(1.0, 3.0))
                z -= L + rs.uniform(3, 7)
    # promenade edge: beds at intervals, vines all along the fascia under the rail
    for a, b in ((-140, -126), (-112, -100), (-60, -48), (-34, -22), (14, 22), (66, 76), (84, 96)):
        gf.garden_bed(kit, cam, (a, 0, 11.2), (b, 0, 11.2), depth_m=1.6, seed=500 + a, palms=1 + int(a > 60), lit=0.85,
                      palm_h=(6.5, 9.0), vines=False, flowers_n=1 if a > 0 else None)
    for a, b in ((-150, -88), (-79, 105)):
        gf.vines(kit, cam, (a, 0.0, 12.3), (b, 0.0, 12.3), drop_m=(1.2, 5.0), seed=a + 7, density=0.45, lit=0.55)
    # lower terrace edge beds (the reference's bottom row) and vines down into the dark
    for a, b in ((-128, -112), (-80, -64), (-40, -24), (6, 20), (42, 58), (76, 92)):
        gf.garden_bed(kit, cam, (a, -14, 25.4), (b, -14, 25.4), depth_m=1.8, seed=700 + a, palms=1, lit=0.85,
                      palm_h=(5.0, 7.5), vine_drop=(1.5, 4.5), flowers_n=1)
    for j, x in enumerate(np.arange(-140, 100, 11.0)):
        if rs.rand() < 0.4:
            continue
        gf.window(kit, cam, (x + rs.uniform(-2, 2), -26.4, 26.02), (1, 0, 0), w_m=1.5, h_m=3.4,
                  lit=rs.rand() < 0.8, seed=950 + j)
    for a, b in ((-110, -96), (-70, -56), (-8, 8), (30, 44), (62, 80)):
        gf.garden_bed(kit, cam, (a, -28, 39.4), (b, -28, 39.4), depth_m=1.8, seed=800 + a, palms=1, lit=0.85,
                      palm_h=(5.0, 7.5), vine_drop=(1.5, 4.5), flowers_n=1)
    # palms standing free on the upper terraces and the summit
    for k in range(2, NT + 1):
        for j in range(3):
            x = rs.uniform(-hw(k) + 8, hw(k) - 8)
            if abs(x) < SW + 4 or (k in (2, 3, 4) and 12 < x < 56):
                continue
            z = zf(k) - rs.uniform(3, 8) if k < NT else zf(k) - rs.uniform(2, 6)
            gf.palm(kit, cam, (x, k * TH, z), rs.uniform(8, 12), kind="feather" if rs.rand() < 0.7 else "fan", lit=0.7,
                    seed=k * 9 + j)
            gf.uplight(kit, cam, (x, k * TH + 0.1, z + 0.5), 3.0, 0.7)
    for x in (-22, 22, -30, 30):
        gf.palm(kit, cam, (x, NT * TH, zf(NT) - 6), rs.uniform(8, 11), "feather", lit=0.75, seed=int(x) + 300)
        gf.uplight(kit, cam, (x, NT * TH + 0.1, zf(NT) - 5.4), 3.0, 0.8)
    # -- the palm house on terrace 2 east ---------------------------------------------------
    gf.glasshouse(kit, cam, 16, 52, zf(3) + 0.6, zf(2) - 1.0, 2 * TH, wall_h=12.0, vault_r=None, axis="x", bays=9,
                  seed=4)
    gf.glasshouse(kit, cam, 38, 54, zf(4) + 0.6, zf(3) - 0.6, 3 * TH, wall_h=13.0, vault_r=None, axis="x", bays=4,
                  seed=5, halo=False)
    # -- the cafe on terrace 1 east ----------------------------------------------------------
    for j, x in enumerate((13, 18.5, 24, 29.5, 35)):
        z = -4.5 + (j % 2) * 1.2
        gf.cafe_table(kit, cam, (x, TH, z), seats=2, seed=j)
        gf.umbrella(kit, cam, (x, TH, z), 1.5)
    # -- the big cafe's tables out on the promenade, a potted palm at its corner ----------------
    for j, x in enumerate((43.5, 47.5, 51.5, 55.5)):
        gf.cafe_table(kit, cam, (x, 0, 2.6 + 0.7 * (j % 2)), seats=2, seed=20 + j, occupied=0.8)
    gf.planter(kit, cam, (59.2, 0, 1.9), (60.6, 0, 1.9), h_m=1.0, depth_m=1.4)
    gf.palm(kit, cam, (59.9, 1.0, 1.2), 3.2, "banana", lit=0.9, seed=31)
    gf.uplight(kit, cam, (59.9, 1.1, 1.6), 1.6, 0.9)
    gf.planter(kit, cam, (38.6, 0, 1.6), (39.9, 0, 1.6), h_m=1.0, depth_m=1.3)
    gf.fern(kit, cam, (39.25, 1.0, 1.0), 1.1, lit=0.9, seed=32)
    gf.uplight(kit, cam, (39.25, 1.1, 1.3), 1.4, 0.8)
    # -- lights on the stair: bollards on the alfarda heads ------------------------------------
    for k in range(1, NT + 1):
        y0 = (k - 1) * TH
        for sx in (-SW - 0.65, SW + 0.65):
            gf.bollard(kit, cam, (sx, y0 + 1.25, zf(k) + RUN + 0.3), 0.9)
    # lanterns on the portal
    for sx in (-3.4, 3.4):
        gf.lantern(kit, cam, (sx, NT * TH + 3.2, zf(NT) - 8.0 + 1.9), 0.9)
    # -- the near tower: lit windows and hanging plants on its ledges ---------------------------
    rgt = (NR[0], 0.0, NR[1])
    for i, (y, sx) in enumerate(((4.6, -15.4), (4.6, -14.0), (10.1, -15.4), (10.1, -14.0), (15.6, -15.4),
                                 (15.6, -14.0))):
        gf.window(kit, cam, near_pt(sx, 16.97, y), rgt, w_m=1.0, h_m=3.6, lit=(i not in (3,)), seed=40 + i,
                  glow=False)
    for i, yl in enumerate(NEAR_LEDGES):
        gf.vines(kit, cam, near_pt(-18.5, 16.15, yl), near_pt(-11.5, 16.15, yl), drop_m=(0.8, 2.6), seed=60 + i,
                 density=0.9, lit=0.35)
        for j, sx in enumerate((-17.6, -16.4, -13.0, -12.0)):
            gf.fern(kit, cam, near_pt(sx, 16.6, yl), 0.7, lit=0.35, seed=80 + 10 * i + j)
    # -- the viewing roof: planters with palms against the haze, people at the parapet ------------
    for i, sx in enumerate((-30, -14, 9, 24)):
        gf.garden_bed(kit, cam, far_pt(sx, 15.6, 44), far_pt(sx + 7, 15.6, 44), depth_m=1.4, seed=1500 + i, palms=1,
                      lit=0.4, palm_h=(4.0, 5.5), vines=False, facing=(-FF[0], -FF[1]))
    for sx, fl in ((-3.0, 0), (-2.0, 1), (17.5, 0)):
        gf.person(kit, cam, far_pt(sx, 17.0, 44), "bridge", flip=bool(fl))
    for sx in (-8.0, 7.0):
        gf.lantern(kit, cam, far_pt(sx, 17.5, 45.6), 0.5)
    rt = (FF[0], 0.0, FF[1])
    for i, (y, t) in enumerate(((44.0, 50.0), (44.0, 52.0), (52.0, 54.0), (60.0, 50.0), (60.0, 52.0), (68.0, 54.0),
                                (76.0, 50.0))):
        gf.window(kit, cam, far_pt(-35.95, t, y), rt, w_m=1.4, h_m=4.0, lit=True, seed=1600 + i)
    # -- people --------------------------------------------------------------------------------
    prom = [(-120, 6, 0), (-95, 8, 1), (-58, 4, 0), (-40, 7, 1), (-12, 10, 0), (-2, 7.5, 1), (8, 5, 0),
            (18, 8, 1), (30, 6.5, 0), (44, 5.5, 1), (52, 9.5, 0), (70, 7, 1), (64, 4.2, 0)]
    for x, z, fl in prom:
        gf.person(kit, cam, (x, 0, z), "walker" if (x + z) % 3 else "bridge", flip=bool(fl))
    for x, fl in ((-200, 0), (-180, 1), (-162, 0)):
        gf.person(kit, cam, (x, 0, 5.5), "bridge", flip=bool(fl))
    for k, x, s, fl in ((1, -2.5, 0.45, 0), (2, 2.0, 0.6, 1), (3, -1.0, 0.3, 0), (4, 3.0, 0.7, 1), (5, -2.0, 0.5, 0)):
        y = (k - 1) * TH + s * TH
        z = zf(k) + RUN * (1 - s)
        gf.person(kit, cam, (x, y, z), "stairs", flip=bool(fl))
    for k, x, fl in ((1, -70, 0), (1, -35, 1), (2, -60, 1), (2, -20, 0), (3, -45, 0), (3, 25, 1), (4, -25, 1),
                     (5, 6, 0), (1, 75, 1)):
        gf.person(kit, cam, (x, k * TH, zf(k + 1) + 4.5 if k < NT else zf(k) - 4), "walker", flip=bool(fl))
    for x, fl in ((-90, 0), (-30, 1), (30, 0), (60, 1), (-50, 0), (5, 1)):
        gf.person(kit, cam, (x, -14, 18), "walker", flip=bool(fl))
    for x, fl in ((-60, 1), (-10, 0), (20, 1), (50, 0)):
        gf.person(kit, cam, (x, -28, 33), "walker", flip=bool(fl))
    gf.person(kit, cam, (-95, -14 + 14 * 0.4, 14.4), "stairs", flip=False)


def build(kit, cam, seed=3):
    rs = np.random.RandomState(seed)
    # lit down to just under the promenade: the walls below it fall to near-black, as in the reference
    sc = Scene(kit, cam, split_m=6.0, lit_y=-1.5, black_y=-24.0)
    solids(sc)
    rails_and_washes(sc)
    st = sc.flush()
    life(kit, cam, rs)
    return sc, st


def run(far=False, fast=False):
    t0 = time.time()
    kit = Kit("city", ss=1 if fast else 3)
    if far:
        cam = Cam(**FAR)
        backdrop(kit, cam, seed=2, viaduct_d=1100.0, viaduct_span=(-200.0, 560.0), viaduct_row=cam.v0 - 12,
                 scale=0.55, floor_fog=0.8)
    else:
        cam = Cam(**CLOSE)
        backdrop(kit, cam, seed=2, viaduct_d=300.0, viaduct_span=(-120.0, 760.0), lift=110.0)
    sc, st = build(kit, cam)
    name = ("proof_far" if far else "proof") + ("_fast" if fast else "")
    path = os.path.join(OUT, name + ".png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


def compare(render, out=os.path.join(OUT, "proof_vs_reference.png")):
    """the reference and the render: stacked at full size, then side by side at 836 px each"""
    from PIL import Image, ImageDraw
    ref = Image.open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "reference",
                                  "concept_user.png")).convert("RGB").resize((1672, 941), Image.LANCZOS)
    ren = Image.open(render).convert("RGB").resize((1672, 941), Image.LANCZOS)
    half = (836, 470)
    im = Image.new("RGB", (1672, 941 * 2 + 470 + 3 * 22), (8, 10, 12))
    d = ImageDraw.Draw(im)
    d.text((6, 4), "owner's reference", fill=(220, 180, 120))
    im.paste(ref, (0, 22))
    d.text((6, 941 + 26), "kit proof: " + os.path.basename(render), fill=(220, 180, 120))
    im.paste(ren, (0, 941 + 44))
    y = 2 * 941 + 66
    d.text((6, y - 18), "side by side at 836 px: reference | proof", fill=(220, 180, 120))
    im.paste(ref.resize(half, Image.LANCZOS), (0, y))
    im.paste(ren.resize(half, Image.LANCZOS), (836, y))
    im.save(out)
    print(out)
    return out


if __name__ == "__main__":
    if "--compare" in sys.argv:
        compare(sys.argv[sys.argv.index("--compare") + 1])
    else:
        run("--far" in sys.argv, "--fast" in sys.argv)
