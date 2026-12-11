#!/usr/bin/env python3
"""gk3d_test.py -- a piece of the GARDENS pyramid built with gk3d (solids only, no plants).

usage (from the worktree root):
  python gardens/concepts/gk3d_test.py            close view  -> screenshots/gardens/_work/gk3d_test.png
  python gardens/concepts/gk3d_test.py --far      from 500 m  -> screenshots/gardens/_work/gk3d_test_far.png

Four terraces stepping back (8 m high, 14 m deep), a battered lowest tier, an axial stair of three
flights with solid side walls and landings (the terrace floors), parapets, one railing run along the
promenade, a promenade floor with shop light washing it, the backdrop and the near slab.
"""
import math
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

from layerkit import Kit, mix                     # noqa: E402
from cam import Cam                                # noqa: E402
from gk3d import (Scene, backdrop, near_slab, CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, STAIR,  # noqa: E402
                  PARAPET)

OUT = "C:/code/darkdeco/screenshots/gardens/_work"


def build(sc, far=False):
    HW = 62.0          # half width of the lowest tier
    STEP_IN = 8.0      # each tier is this much narrower per side
    DEEP = 14.0        # terrace depth
    TH = 8.0           # tier height
    BACK = -130.0
    SW = 5.0           # half width of the stair
    # promenade: a deep slab in front of the pyramid, its front wall dropping into the dark
    sc.floor(-95.0, 70.0, 0.0, 26.0, 0.0, name="promenade")
    sc.box(-95.0, 70.0, -400.0, 0.0, 26.0, 27.2, mat=FASCIA, skip="tb", name="promenade_front")
    sc.box(-95.0, 70.0, -1.4, 0.0, 26.0, 27.2, mat=CONCRETE_DARK, skip="b", name="promenade_edge")
    # lowest tier: battered walls (talud), 1.6 m of batter
    sc.tier((-HW - 1.6, HW + 1.6, BACK, 1.6), (-HW, HW, BACK, 0.0), 0.0, TH, name="tier0", skip="tb")
    for k in range(4):
        y1 = (k + 1) * TH
        hw = HW - STEP_IN * k
        zf = -DEEP * k
        if k > 0:
            sc.box(-hw, hw, k * TH, y1, BACK, zf, mat=CONCRETE, skip="tb", name="tier%d" % k)
        # the terrace floor on top of this tier (in front of the next tier)
        hw_next = HW - STEP_IN * (k + 1)
        sc.floor(-hw, hw, BACK if k == 3 else zf - DEEP, zf, y1, name="terrace%d" % (k + 1))
        if k < 3:
            # parapets on the front edge, open at the stair
            sc.parapet((-hw + 0.2, y1, zf - 0.2), (-SW - 1.3, y1, zf - 0.2), h=1.0, t=0.4)
            sc.parapet((SW + 1.3, y1, zf - 0.2), (hw - 0.2, y1, zf - 0.2), h=1.0, t=0.4)
            # parapet on the open west end of the terrace
            sc.parapet((-hw + 0.2, y1, zf - DEEP), (-hw + 0.2, y1, zf - 0.2), h=1.0, t=0.4)
    # the temple top: a blunt block with a lit door
    sc.box(-14.0, 14.0, 4 * TH, 4 * TH + 11.0, -112.0, -88.0, mat=CONCRETE, skip="b", name="temple")
    sc.quad([(-2.2, 4 * TH, -87.98), (2.2, 4 * TH, -87.98), (2.2, 4 * TH + 5.2, -87.98), (-2.2, 4 * TH + 5.2, -87.98)],
            ("#c57d3f", "#f0a750"), kind="glow", name="temple_door")
    sc.wash((0.0, 4 * TH + 2.5, -86.5), 9.0, 1.0)
    # the axial stair: three flights, each from a terrace floor to the next (12 m run, 2 m landing)
    for k in range(3):
        y0 = k * TH
        zf = -DEEP * k
        foot_z = zf + 12.0 if k > 0 else 12.0 + 1.6
        run = 12.0 if k > 0 else 13.6
        sc.stair((-SW, y0, foot_z), (SW, y0, foot_z), TH, run, side_walls=True, wall_w=1.2, wall_h=0.9)
        # lanterns on the alfarda heads, washing the treads and the walls round them
        for sx in (-SW - 0.6, SW + 0.6):
            sc.quad([(sx - 0.18, y0 + 1.6, foot_z + 0.45), (sx + 0.18, y0 + 1.6, foot_z + 0.45),
                     (sx + 0.18, y0 + 2.2, foot_z + 0.45), (sx - 0.18, y0 + 2.2, foot_z + 0.45)],
                    ("#e09548", "#fcd16f"), kind="glow", name="bollard")
            sc.wash((sx, y0 + 1.9, foot_z + 0.9), 3.5, 0.8)
    # a stair from the promenade down the cliff on the left (no walls: open profile test)
    # shop fronts on tier 1 (glow quads on the wall) with their light on terrace 1
    for i, xs in enumerate((-46.0, -34.0, 16.0, 30.0)):
        z = -DEEP * 1 + 0.05
        y0 = TH
        sc.quad([(xs, y0, z), (xs + 7.0, y0, z), (xs + 7.0, y0 + 3.6, z), (xs, y0 + 3.6, z)],
                ("#a86a37", "#e5994a"), kind="glow", name="shop")
        sc.wash((xs + 3.5, y0 + 1.6, z + 1.2), 7.5, 1.0)
    # promenade shops in the battered tier (a lit band), and their wash on the promenade floor
    for xs in (-40.0, -26.0, 18.0):
        z = 1.62
        sc.quad([(xs, 0.0, z), (xs + 9.0, 0.0, z), (xs + 9.0, 3.4, z - 3.4 * 1.6 / TH), (xs, 3.4, z - 3.4 * 1.6 / TH)],
                ("#b8763b", "#ef9d4c"), kind="glow", name="shop0")
        sc.wash((xs + 4.5, 1.5, z + 1.0), 9.0, 1.1)
    # one railing run along the promenade's front edge
    sc.rail((-95.0, 0.0, 25.6), (29.6, 0.0, 25.6), h=1.1, post_m=2.15)   # open at the side stair
    sc.rail((35.4, 0.0, 25.6), (70.0, 0.0, 25.6), h=1.1, post_m=2.15)
    sc.rail((29.6, 0.0, 25.6), (29.6, 0.0, 27.2), h=1.1)
    sc.rail((35.4, 0.0, 25.6), (35.4, 0.0, 27.2), h=1.1)
    # a bridge out to the left (the reference's walkway into the canyon)
    sc.floor(-140.0, -95.0, 8.0, 13.0, 0.0, name="bridge")
    sc.box(-140.0, -95.0, -1.6, 0.0, 8.0, 13.0, mat=FASCIA, skip="t", name="bridge_slab")
    sc.rail((-140.0, 0.0, 13.0), (-95.0, 0.0, 13.0))
    sc.rail((-140.0, 0.0, 8.0), (-95.0, 0.0, 8.0))
    # a lower terrace below the promenade (walls falling to near-black under the lights)
    sc.floor(-95.0, 70.0, 27.2, 40.0, -12.0, name="lower")
    sc.box(-95.0, 70.0, -400.0, -12.0, 40.0, 41.2, mat=FASCIA, skip="tb", name="lower_front")
    sc.box(-95.0, 70.0, -13.2, -12.0, 40.0, 41.2, mat=CONCRETE_DARK, skip="b", name="lower_edge")
    sc.rail((-95.0, -12.0, 39.6), (70.0, -12.0, 39.6), h=1.1)
    for xs in (-60.0, -44.0, 8.0):
        z = 27.25
        sc.quad([(xs, -9.0, z), (xs + 2.2, -9.0, z), (xs + 2.2, -4.0, z), (xs, -4.0, z)],
                ("#a86a37", "#e09548"), kind="glow", name="lower_window")
        sc.wash((xs + 1.1, -7.0, z + 0.8), 5.0, 0.7)
    # a side stair down from the promenade to the lower terrace (open profile, no walls)
    sc.stair((30.0, -12.0, 38.5), (35.0, -12.0, 38.5), 12.0, 11.3, side_walls=False)
    # people on the promenade and the stair
    return sc


def run(far=False):
    t0 = time.time()
    kit = Kit("city")
    if far:
        cam = Cam((-235.0, 60.0, 440.0), yaw_deg=28.0, f=1000.0, u0=836.0, v0=380.0)
        haze = 1.0
    else:
        cam = Cam((-52.0, 15.0, 84.0), yaw_deg=27.0, f=1000.0, u0=836.0, v0=345.0)
        haze = 1.0
    if far:
        backdrop(kit, cam, seed=2, viaduct_d=1100.0, viaduct_span=(-120.0, 1900.0), viaduct_row=cam.v0 - 20)
    else:
        backdrop(kit, cam, seed=2, viaduct_d=300.0, viaduct_span=(-120.0, 760.0))
    sc = Scene(kit, cam, haze=haze)
    build(sc, far)
    st = sc.flush()
    if not far:
        for p, kind, flip in (((-30.0, 0.0, 9.0), "walker", False), ((-12.0, 0.0, 16.0), "bridge", True),
                              ((-2.0, 2.6, 9.0), "stairs", False), ((22.0, 0.0, 6.0), "walker", True),
                              ((-40.0, 8.0, -6.0), "stairs", False), ((1.5, 13.0, -8.0), "stairs", True),
                              ((-120.0, 0.0, 10.5), "bridge", False)):
            sc.person(p, kind, flip)
        near_slab(kit, "left", 190, windows=3)
    path = os.path.join(OUT, "gk3d_test_far.png" if far else "gk3d_test.png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "%.1fs" % (time.time() - t0))


if __name__ == "__main__":
    run("--far" in sys.argv)
