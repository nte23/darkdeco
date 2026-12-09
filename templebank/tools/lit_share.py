#!/usr/bin/env python3
"""Share of warm lit pixels on the building: this scene against the casino tower (scene "tower").

usage:
  python templebank/tools/lit_share.py [--views mid_front,front_full] [--against tower] [--tag now]

The few-windows check (docs/BUILDING_GUIDE.md): the user found THE COURIER's first window grid
"more sparkly than the casino", so a new building should not be clearly more lit than the casino
tower at the same views. The same measure as press/tools/lit_share.py: each view is rendered
twice, the whole scene and only its env region (--only=env); the building mask is every pixel
that differs from the env-only frame; a pixel is "warm lit" when it is bright and amber
(R > 150, G > 95, R - B > 60; the red sky fails G). This scene's poses come from views.py next
to this file, the other scene's from <other>/tools/views.py (same view names: front_full,
corner_full, east_full, north_full, mid_front). Frames: screenshots/<scene>_work/lit_share/.
Renders through views.render(): tools/shot.py on Windows, Godot from $GODOT elsewhere (macOS validated).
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


def _poses(scene):
    if scene == V.SCENE:
        return {n: p for n, p, _ in V.views(80.0, 450.0)}
    path = os.path.join(V.ROOT, scene, "tools", "views.py")
    spec = importlib.util.spec_from_file_location(scene + "_views", path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return {n: p for n, p, _ in m.views(80.0, 450.0)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--views", default="mid_front,front_full")
    ap.add_argument("--against", default="tower")
    ap.add_argument("--tag", default="now")
    a = ap.parse_args()
    out_dir = os.path.join(V.ROOT, "screenshots", V.SCENE + "_work", "lit_share")
    os.makedirs(out_dir, exist_ok=True)
    errors = 0
    for scene in [V.SCENE] + [s for s in a.against.split(",") if s]:
        poses = _poses(scene)
        for v in a.views.split(","):
            if v not in poses:
                print("%-8s %-11s (no such view)" % (scene, v))
                errors += 1
                continue
            full_p, full_errors = V.render(os.path.join(out_dir, "%s_%s_%s.png" % (a.tag, scene, v)), poses[v], scene=scene)
            env_p, env_errors = V.render(os.path.join(out_dir, "%s_%s_%s_env.png" % (a.tag, scene, v)), poses[v], ["--only=env"], scene=scene)
            if not full_p or not env_p or full_errors or env_errors:
                errors += 1
                for error in full_errors + env_errors:
                    print(error)
                print("%-8s %-11s render FAILED" % (scene, v))
                continue
            full = np.asarray(Image.open(full_p).convert("RGB")).astype(int)
            env = np.asarray(Image.open(env_p).convert("RGB")).astype(int)
            bld = np.abs(full - env).sum(axis=2) > 12
            r, g, b = full[..., 0], full[..., 1], full[..., 2]
            lit = bld & (r > 150) & (g > 95) & (r - b > 60)
            nb, nl = int(bld.sum()), int(lit.sum())
            print("%-8s %-11s building %8d px   warm lit %7d px   share %.2f%%" % (scene, v, nb, nl, 100.0 * nl / max(nb, 1)))

    return int(errors > 0)


if __name__ == "__main__":
    sys.exit(main())
