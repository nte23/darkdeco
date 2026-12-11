#!/usr/bin/env python3
"""stair_massing.py -- bare massing check of THE GREAT STAIR from the HERO camera (no plants,
shops, people or painted light beyond the Gate's glow and the temple door).

usage (from the worktree root):
  python gardens/concepts/stair_massing.py                 hero  -> screenshots/gardens/_work/stair_massing.png
  python gardens/concepts/stair_massing.py --place         place -> screenshots/gardens/_work/stair_massing_place.png
  python gardens/concepts/stair_massing.py --cam x y z yaw v0   any camera (scratch)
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
from gk3d import Scene, backdrop, near_slab   # noqa: E402
from stair_model import MODEL, build_massing  # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"


def run(which="hero", cam_override=None, out=None, seed=1):
    t0 = time.time()
    c = MODEL["cameras"]["place" if which == "place" else "hero"]
    if cam_override:
        x, y, z, yaw, v0 = cam_override
        c = dict(pos=(x, y, z), yaw_deg=yaw, f=1000.0, v0=v0)
    cam = Cam(c["pos"], yaw_deg=c["yaw_deg"], f=c["f"], v0=c["v0"])
    kit = Kit("city")
    backdrop(kit, cam, seed=seed, viaduct=False)
    if which == "place":
        sc = Scene(kit, cam, haze=1.0, split_m=9.0, lit_y=230.0, black_y=150.0)
        build_massing(sc, "near", near=(-40.0, 215.0, 140.0))
    else:
        sc = Scene(kit, cam, haze=1.0, split_m=40.0, lit_y=225.0, black_y=60.0, lips=True, lip_px=1.1)
        build_massing(sc, "far")
    st = sc.flush()
    if which == "hero":
        near_slab(kit, "left", 170, windows=3)
    path = out or os.path.join(OUT, "stair_massing_place.png" if which == "place" else "stair_massing.png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    if "--cam" in sys.argv:
        i = sys.argv.index("--cam")
        vals = [float(v) for v in sys.argv[i + 1:i + 6]]
        out = sys.argv[i + 6] if len(sys.argv) > i + 6 else os.path.join(OUT, "stair_massing_try.png")
        seed = int(sys.argv[sys.argv.index("--seed") + 1]) if "--seed" in sys.argv else 1
        run("hero", vals, out, seed)
    else:
        run("place" if "--place" in sys.argv else "hero")
