#!/usr/bin/env python3
"""Render the foot kit's bench (scene footbench) at its named views and tile them into one sheet.

usage:
  python foot/tools/views.py [--only far,walk] [--name run1] [--inside-check] [--bench street]
                             [--extra=--ow-layer_gap=90 ...] [--layer-gap 80] [--depth 450] [--size 1672x941]

A copy of blank/tools/views.py (render() and the sheet are unchanged) with the bench's own views:
  far    the three fronts from 300 m south, at L2 + 10
  mid    the fronts from 120 m (hosts a and b)
  walk   eye height 1.7 m on host a's south walk, looking west along it (a figure, the shop)
  low    from L1 in front of host a, looking up at the walk (pitch up)
  trunk  from y -150, the trunks into the haze
  top    from above the hosts, looking down at the walks and corners
  side   from the east: host c's and b's east faces (b's east walk, its stair and stub)
--bench <recipe> passes --bench=<recipe> (foot/bench/recipes/<recipe>.gd; default street).
Rendering: on Windows every view goes through tools/shot.py (hidden desktop); frames land in
screenshots/footbench_work/views/<name>_<view>.png, the sheet in <name>_sheet.png.
--inside-check: back faces magenta (foot/bench/regions/env.gd); the magenta count per view is printed.
"""
import argparse
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = "footbench"
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = foot/bench/regions/hosts.gd (only used to aim the cameras)
HOST_X = {"a": -170.0, "b": 0.0, "c": 170.0}
HALF_D = 50.0
FRONT_D = -HALF_D


def layer_y(i, gap):
    return sum(LAYER_STEPS[:i]) * gap


def pose_for(target, yaw, dist, pitch=0.0, centre=True):
    """Camera pose looking at target (x, y, d) from dist metres along yaw (deg right of north).
    The camera keeps the target's height; the pitch (deg down) becomes a lens shift. The camera
    slides sideways so the target sits mid-frame (the style lens' principal point is at U0)."""
    tx, ty, td = target
    a = math.radians(yaw)
    fx, fz = math.sin(a), -math.cos(a)
    rx, rz = math.cos(a), math.sin(a)
    side = (W * 0.5 - U0) * dist / F if centre else 0.0
    x = tx - fx * dist - rx * side
    z = -td - fz * dist - rz * side
    return (x, ty, z, yaw, pitch)


def views(gap, depth):
    l1 = layer_y(0, gap)
    l2 = layer_y(1, gap)
    ax = HOST_X["a"]
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("far", pose_for((0.0, l2 + 10.0, FRONT_D), 0, 300), "the three fronts from 300 m, L2 + 10"),
        ("mid", pose_for((-85.0, l2 + 6.0, FRONT_D), 0, 120), "hosts a and b from 120 m"),
        ("walk", (ax + 40.0, l2 + EYE, HALF_D + 2.6, 270, 0), "eye 1.7 m on host a's south walk, looking west"),
        ("low", (ax + 10.0, l1 + EYE, HALF_D + 45.0, 0, -38), "from L1 in front of host a, looking up"),
        ("trunk", pose_for((0.0, -150.0, FRONT_D), 15, 260), "the trunks from y -150"),
        ("top", (-85.0, l2 + 210.0, HALF_D + 190.0, 0, 42), "from above, looking down at the walks"),
        ("side", pose_for((100.0, l2, 0.0), 270, 260), "from the east: b's east walk, c's side"),
    ]


def wait_godot(limit=8, wait_s=300):
    """Many agents render: wait while more than `limit` Godot processes run (at most wait_s)."""
    if sys.platform != "win32":
        return
    import time
    t0 = time.time()
    while time.time() - t0 < wait_s:
        n = subprocess.run("tasklist", capture_output=True, text=True).stdout.lower().count("godot")
        if n <= limit:
            return
        time.sleep(20)


def render(out, pose, extra=(), size="1672x941", gap=80.0, depth=450.0, scene=SCENE):
    """One frame of a scene (default SCENE) at pose. Returns (path or None, list of error / warning lines)."""
    if os.path.exists(out):
        os.remove(out)
    game = ["--pose=%s" % ",".join("%.2f" % v for v in pose),
            "--ow-layer_gap=%g" % gap, "--ow-depth=%g" % depth] + list(extra)
    if sys.platform == "win32":
        cmd = [sys.executable, SHOT, out, "--scene", scene, "--size", size] + ["--extra=" + g for g in game]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        log = p.stdout or ""
    else:
        # macOS / Linux (untested): Godot directly, same game args as tools/shot.py passes
        godot = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
        cmd = [godot, "--path", ROOT, "--resolution", size, "--",
               "--shot=" + os.path.abspath(out), "--shot-time=0", "--shot-frames=8", "--size=" + size,
               "--scene=" + scene] + game
        try:
            p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=180)
            log = (p.stdout or "") + "\n" + (p.stderr or "")
        except subprocess.TimeoutExpired:
            log = "ERROR: Godot timed out"
    bad = [l for l in log.splitlines() if "ERROR" in l or "Parse Error" in l or "WARNING" in l]
    return (out if os.path.exists(out) else None), bad


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer-gap", type=float, default=80.0)
    ap.add_argument("--depth", type=float, default=450.0)
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--post", default="", help="caption: post the sheet to screenshots/<scene>/")
    ap.add_argument("--agent", default="views")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    ap.add_argument("--bench", default="")
    a = ap.parse_args()
    if a.bench:
        a.extra.append("--bench=" + a.bench)

    out_dir = os.path.join(ROOT, "screenshots", SCENE + "_work", "views")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    tag = a.name + ("_inside" if a.inside_check else "")
    done = []
    errors = 0
    for name, pose, label in views(a.layer_gap, a.depth):
        if only and name not in only:
            continue
        extra = list(a.extra) + (["--inside-check"] if a.inside_check else [])
        wait_godot()
        out, bad = render(os.path.join(out_dir, "%s_%s.png" % (tag, name)), pose, extra, a.size, a.layer_gap, a.depth)
        errors += len(bad)
        print("%-12s %s%s" % (name, "ok" if out else "FAILED", "  " + bad[0] if bad else ""))
        if out:
            done.append((name, out, label))

    try:
        import numpy as np
        from PIL import Image, ImageDraw
    except ImportError:
        print("Pillow/NumPy missing: frames rendered, no sheet and no pixel counts")
        return

    if a.inside_check:
        total = 0
        for name, path, _ in done:
            rgb = np.asarray(Image.open(path).convert("RGB")).astype(int)
            r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
            n = int(((r > 200) & (g < 70) & (b > 200)).sum())
            total += n
            print("inside check %-12s %6d magenta pixels %s" % (name, n, "(ok)" if n == 0 else "(OPEN SHELL / BACK FACES)"))
        print("inside check total: %d magenta pixels" % total)
    print("log errors/warnings: %d" % errors)

    if not done:
        return
    tw, th, cols = 836, 470, 3
    rows = (len(done) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * (th + 26)), (14, 21, 27))
    draw = ImageDraw.Draw(sheet)
    for i, (name, path, label) in enumerate(done):
        x, y = (i % cols) * tw, (i // cols) * (th + 26)
        sheet.paste(Image.open(path).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y + 26))
        draw.text((x + 8, y + 7), "%s: %s" % (name, label), fill=(198, 207, 207))
    out = os.path.join(out_dir, "%s_sheet.png" % tag)
    sheet.save(out)
    print(out)
    if a.post:
        subprocess.run([sys.executable, POST, out, a.agent, a.post])


if __name__ == "__main__":
    main()
