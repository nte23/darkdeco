#!/usr/bin/env python3
"""spiral_massing.py -- bare massing check of THE SPIRAL from its HERO camera (no plants, shops or
light beyond the glass cascade's plain glow and the temple door).

    python gardens/concepts/spiral_massing.py            -> screenshots/gardens/_work/spiral_massing.png
    python gardens/concepts/spiral_massing.py --place    -> spiral_massing_place.png (the place camera, near LOD)
"""
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

from layerkit import Kit                             # noqa: E402
from cam import Cam                                  # noqa: E402
from gk3d import Scene, backdrop, near_slab          # noqa: E402
from spiral_model import MODEL, build_massing        # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"


def run(which="hero"):
    t0 = time.time()
    c = MODEL["cameras"][which]
    cam = Cam(c["pos"], yaw_deg=c["yaw_deg"], f=c["f"], u0=836.0, v0=c["v0"])
    kit = Kit("city")
    if which == "hero":
        backdrop(kit, cam, seed=5, viaduct_d=1500.0, viaduct_span=(-120.0, 1900.0), viaduct_row=cam.v0 - 10)
        sc = Scene(kit, cam, haze=0.85, split_m=24.0)
        build_massing(sc, "far")
    else:
        backdrop(kit, cam, seed=5, viaduct_d=900.0, viaduct_span=(-120.0, 1900.0))
        sc = Scene(kit, cam, haze=1.0, split_m=9.0)
        build_massing(sc, "near", near=(-18.0, 150.0, 120.0))
    st = sc.flush()
    if which == "hero":
        near_slab(kit, "left", 170, windows=3)
    path = os.path.join(OUT, "spiral_massing.png" if which == "hero" else "spiral_massing_place.png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    run("place" if "--place" in sys.argv else "hero")
