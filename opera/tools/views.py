#!/usr/bin/env python3
"""Render a building scene's standard views and tile them into one contact sheet.

usage:
  python blank/tools/views.py [--only front_full,top] [--name run1] [--inside-check]
                              [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                              [--layer-gap 80] [--depth 450] [--size 1672x941]

The template copy of press/tools/views.py. The scene name is the name of the folder this tools/
folder sits in (SCENE below), so a copied building folder works without edits as long as its
folder name is also its scene name in scripts/main.gd SCENES. Keep the size constants below in
step with that folder's plan.gd (they only aim the cameras).

Rendering: on Windows every view goes through tools/shot.py (hidden desktop), so nothing
appears on screen. Anywhere else (macOS, Linux) it runs Godot directly from the GODOT
environment variable (default /Applications/Godot.app/Contents/MacOS/Godot); a window opens
for each frame. That branch is UNTESTED (written on Windows).
Frames land in screenshots/<scene>_work/views/<name>_<view>.png, the sheet in <name>_sheet.png.
--inside-check renders every selected view with the back faces painted magenta (game arg
--inside-check, handled by tower/regions/env.gd): any magenta pixel is an open shell or an
inside-out face; the magenta count per view is printed.
--post posts the sheet to screenshots/<scene>/ through post.py next to this file.
"""
import argparse
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = os.path.basename(os.path.dirname(HERE))   # "blank"; change if the scene name differs
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = opera/plan.gd (only used to aim the cameras)
HALF = 58.0                 # face plane
TERRACE_OUT = 12.0          # the carriage terrace d -70 .. -58
FLY_D0, FLY_D1 = 14.0, 58.0
TOP = 561.0                 # the statue's head (fly top 520 + 6 + 35; pass 5: the arm is lowered)
LIFT_X = 39.0               # the lift slot's centre on the FRONT (south) face, east bay
DOCK_D = 32.0               # the scenery dock's centre on the west face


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
    ground = -depth
    l1, l2, l4, l5, l6 = (layer_y(i, gap) for i in (0, 1, 3, 4, 5))
    mid = 0.5 * (ground + TOP)
    far = (TOP - ground) * 1.12
    tp = pose_for((0, TOP - 40, FLY_D0 + 20), 38, 260)
    tp = (tp[0], TOP - 70, tp[2], tp[3], -9)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        # the axial views keep the camera on x = 0 (centre=False) so the symmetric front reads as built
        ("front_full", pose_for((0, mid, 0), 0, far, centre=False), "the whole building from far south (camera on the axis)"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east (the casino side)"),
        ("north_full", pose_for((0, mid, 0), 180, far, centre=False), "from the north (camera on the axis)"),
        ("mid_front", pose_for((0, l5 + 40, 0), 0, HALF + 300), "the arch front from ~300 m"),
        ("corner_mid", pose_for((0, l5 + 40, 0), 45, HALF + 340), "screen, drum and fly tower from the south-west, ~340 m"),
        ("east_mid", pose_for((0, l5 + 40, 0), -90, HALF + 340), "the east side (casino side), ~340 m"),
        ("top", tp, "fly tower and statue from the south-west"),
        ("foot", pose_for((0, l1 + 10, 0), 30, HALF + 260), "podium and trunk, ~260 m"),
        ("down", (0.0, l6 + 40 + EYE, HALF + 130.0, 0, 34), "above the screen, lens down the front"),
        ("up", (0.0, l2 + EYE, HALF + 60.0, 0, -40), "from L2 across the canyon looking up"),
        # the human-scale places
        ("entry", pose_for((0, l4 + 24, -HALF), 0, 150, 4), "THE RICH DOOR at L4: arch foot, marquee, terrace"),
        ("landing", pose_for((0, l4 + 4, -HALF - 6), 35, 110, 10), "the carriage terrace (landing) from the south-west"),
        ("stage_door", pose_for((0, l2 + 10, -HALF), 0, 110, 2), "the stage door at L2 on the front"),
        ("dock", pose_for((-HALF, l1 + 18, DOCK_D), 90, 120, 4), "the scenery dock at L1, west face"),
        ("lift", pose_for((LIFT_X - 10, 0.5 * (l2 + l4), -HALF), -32, 300, 0), "the lift slot (front, east bay): L1 landing, L2 walk, L4 arm and portal"),
        ("apollo", pose_for((0, TOP - 25, FLY_D0 + 7), 0, 180, 0), "APOLLO from the south, ~180 m, level with his chest"),
        ("apollo_sw", pose_for((0, TOP - 25, FLY_D0 + 7), 40, 180, 0), "APOLLO from the south-west, ~180 m"),
        ("apollo_e", pose_for((0, TOP - 25, FLY_D0 + 7), -90, 400, 0), "APOLLO from the east, 400 m (pass 5)"),
        ("apollo_s4", pose_for((0, TOP - 25, FLY_D0 + 7), 0, 400, 0), "APOLLO from the south, 400 m (pass 5)"),
        ("porch", (-15.0, l4 + EYE + 1.3, HALF + 11.0, 15, -8), "THE RICH DOOR from the terrace (the city's door pose)"),
        ("lid", (-80.0, 640.0, 190.0, 24, 40), "the drum's lid and the screen roof from the air"),
        ("street_600", (0.0, l4 + EYE, HALF + 600.0, 0, -8), "from the street at L4, 600 m south (the far read)"),
    ]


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
    a = ap.parse_args()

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
