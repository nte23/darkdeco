#!/usr/bin/env python3
"""crescent_massing.py -- bare massing check of THE CRESCENT (no plants, no shops, no painted light
beyond the glass glow, the cabs, the loggia, the halt and the sign).

    python gardens/concepts/crescent_massing.py            HERO  -> screenshots/gardens/_work/crescent_massing.png
    python gardens/concepts/crescent_massing.py --place    PLACE -> .../crescent_massing_place.png (near LOD)
    python gardens/concepts/crescent_massing.py --fast     1x supersampling (quick look)
gk3d failures are retried twice after a 2 minute wait.
"""
import os
import sys
import time
import traceback

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

from layerkit import Kit                              # noqa: E402
from cam import Cam                                   # noqa: E402
import gk3d                                           # noqa: E402
import crescent_model as cm                           # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"


def run(which="hero", fast=False):
    t0 = time.time()
    c = cm.CAMERAS[which]
    kit = Kit("city", ss=1 if fast else 3)
    cam = Cam(c["pos"], yaw_deg=c["yaw_deg"], f=c["f"], u0=c["u0"], v0=c["v0"])
    if which == "hero":
        gk3d.backdrop(kit, cam, seed=5, viaduct_d=1700.0, viaduct_span=(-200.0, 2000.0), viaduct_row=cam.v0 + 40,
                      scale=c.get("backdrop_scale", 0.45), floor_fog=0.7)
        sc = gk3d.Scene(kit, cam, haze=0.7, split_m=22.0, lit_y=cm.L4 - 10.0, black_y=cm.L2 - 40.0)
        cm.build_massing(sc, "far")
    else:
        gk3d.backdrop(kit, cam, seed=5, viaduct=False, scale=0.6, floor_fog=0.8)
        sc = gk3d.Scene(kit, cam, haze=0.5, split_m=9.0, lit_y=cm.L3 + 20.0, black_y=cm.L3 - 30.0)
        p = c["target"]
        cm.build_massing(sc, "near", near=(p[0], p[2], 140.0))
    st = sc.flush()
    if which == "hero":
        gk3d.near_slab(kit, "right", 190, windows=3)
    path = os.path.join(OUT, "crescent_massing%s%s.png" % ("" if which == "hero" else "_" + which, "_fast" if fast else ""))
    kit.render(path)
    print(path, st, "%.1fs" % (time.time() - t0))
    return path


def main():
    which = "place" if "--place" in sys.argv else "hero"
    for attempt in range(3):
        try:
            return run(which, "--fast" in sys.argv)
        except Exception:
            traceback.print_exc()
            if attempt < 2:
                print("gk3d failed; retrying in 2 minutes")
                time.sleep(120)
    print("gk3d failed three times; massing render skipped")


if __name__ == "__main__":
    main()
