#!/usr/bin/env python3
"""Share of warm lit pixels on THE GARDENS against the casino tower (scene "tower").

usage:
  python gardens/tools/lit_share.py [--views front_full,corner_sw] [--against tower] [--tag now]
                                    [--against-view front_full]

The few-windows check (docs/BUILDING_GUIDE.md, the style skill): a place should not be clearly
more lit than the casino tower (casino reference 2.71 % mid_front / 1.27 % front_full). The same
measure as blank/tools/lit_share.py: each view is rendered twice, the whole scene and only its
env region (--only=env); the place mask is every pixel that differs from the env-only frame; a
pixel is "warm lit" when it is bright and amber (R > 150, G > 95, R - B > 60; the red sky fails G).
This scene's poses come from views.py next to this file; the other scene's from
<other>/tools/views.py (--against-view picks its view, default front_full).
Every render goes through gardens/tools/render.py (views.render). Frames:
C:/code/darkdeco/screenshots/gardens/_work/game/lit_share/.
Note: the Gardens' reference has about 12 % warm light against the rule's 3 % (README section 5);
a higher share than the casino is expected later, but it must still not sparkle.
"""
import argparse
import importlib.util
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import views as V  # noqa: E402

OUT_DIR = "C:/code/darkdeco/screenshots/gardens/_work/game/lit_share"


def _poses(scene):
    if scene == V.SCENE:
        return {v[0]: (v[1], v[3]) for v in V.views(80.0, 450.0)}
    path = os.path.join(V.ROOT, scene, "tools", "views.py")
    spec = importlib.util.spec_from_file_location(scene + "_views", path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return {v[0]: (v[1], list(v[3]) if len(v) > 3 else []) for v in m.views(80.0, 450.0)}


def measure(full_p, env_p):
    full = np.asarray(Image.open(full_p).convert("RGB")).astype(int)
    env = np.asarray(Image.open(env_p).convert("RGB")).astype(int)
    bld = np.abs(full - env).sum(axis=2) > 12
    r, g, b = full[..., 0], full[..., 1], full[..., 2]
    lit = bld & (r > 150) & (g > 95) & (r - b > 60)
    return int(bld.sum()), int(lit.sum())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--views", default="front_full,corner_sw")
    ap.add_argument("--against", default="tower")
    ap.add_argument("--against-view", default="front_full")
    ap.add_argument("--tag", default="now")
    a = ap.parse_args()
    os.makedirs(OUT_DIR, exist_ok=True)
    jobs = [(V.SCENE, v) for v in a.views.split(",") if v]
    jobs += [(s, a.against_view) for s in a.against.split(",") if s]
    for scene, v in jobs:
        poses = _poses(scene)
        if v not in poses:
            print("%-8s %-11s (no such view)" % (scene, v))
            continue
        pose, extra = poses[v]
        full_p, _, _ = V.render(os.path.join(OUT_DIR, "%s_%s_%s.png" % (a.tag, scene, v)), pose, extra, scene=scene)
        env_p, _, _ = V.render(os.path.join(OUT_DIR, "%s_%s_%s_env.png" % (a.tag, scene, v)), pose, extra + ["--only=env"], scene=scene)
        if not full_p or not env_p:
            print("%-8s %-11s render FAILED" % (scene, v))
            continue
        nb, nl = measure(full_p, env_p)
        print("%-8s %-11s place %8d px   warm lit %7d px   share %.2f%%" % (scene, v, nb, nl, 100.0 * nl / max(nb, 1)))


if __name__ == "__main__":
    main()
