#!/usr/bin/env python3
"""cleft_massing.py -- bare massing check of THE CLEFT from the HERO camera (no plants, shops or light).

usage (from the worktree root):
  python gardens/concepts/cleft_massing.py            -> screenshots/gardens/_work/cleft_massing.png
  python gardens/concepts/cleft_massing.py --place    -> screenshots/gardens/_work/cleft_massing_place.png

Builds cleft_model.build_massing(scene, "far") with gk3d on Kit("city") with the backdrop and a near
slab. Everything comes from cleft_model.MODEL, including the camera.
"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
for _p in (os.path.join(ROOT, "tools"), HERE):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from layerkit import Kit                      # noqa: E402
from cam import Cam                           # noqa: E402
from gk3d import Scene, backdrop, near_slab  # noqa: E402
import cleft_model as cm                      # noqa: E402

OUT = cm.OUT


def run(which="hero"):
    t0 = time.time()
    c = cm.MODEL["cameras"][which]
    cam = Cam(c["pos"], yaw_deg=c["yaw_deg"], f=c["f"], u0=836.0, v0=c["v0"])
    kit = Kit("city")
    if which == "hero":
        backdrop(kit, cam, seed=4, viaduct_d=1700.0, viaduct_span=(-200.0, 700.0), viaduct_row=cam.v0 + 40)
        sc = Scene(kit, cam, haze=0.7, split_m=30.0, lit_y=200.0, black_y=20.0)
        cm.build_massing(sc, "far")
    else:
        backdrop(kit, cam, seed=4, viaduct=False)
        sc = Scene(kit, cam, haze=1.0, split_m=12.0, lit_y=230.0, black_y=120.0)
        cm.build_massing(sc, "near", near=(0.0, 60.0, 160.0))
    st = sc.flush()
    if which == "hero":
        near_slab(kit, "left", 170, windows=3)
    path = os.path.join(OUT, "cleft_massing.png" if which == "hero" else "cleft_massing_place.png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    run("place" if "--place" in sys.argv else "hero")
