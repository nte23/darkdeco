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

# = apartments/plan.gd (only used to aim the cameras)
HALF_FOOT = 56.0       # HALF_BASE
HALF_A = 56.0
HALF_TOWER = 24.0
BODY_LAYER = 1         # L2
TOP_LAYER = 7          # L8: the tower's roof, the garden
TOP_SPAN = 29.0        # the belvedere lid above L8 (top_y = L8 + 29)
BLOCK_FRONT = -42.0    # d of the block / tower front (the terrace in front of it)
PAD_X = 36.0           # the landing pad's centre x
L2_DOOR_X = -30.0
COURT_X = 43.0         # the lift court's middle, x
COURT_D = -20.0        # ... and d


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
    body0 = layer_y(BODY_LAYER, gap)
    top0 = layer_y(TOP_LAYER, gap)
    mast = top0 + TOP_SPAN
    mid = 0.5 * (ground + mast) + 40.0   # the style lens' horizon sits a little above mid-frame
    far = (mast - ground) * 1.22
    l1, l2, l4, l7 = layer_y(0, gap), layer_y(1, gap), layer_y(3, gap), layer_y(6, gap)
    tp = pose_for((0, top0, -20), 38, 260)
    tp = (tp[0], top0 - 10, tp[2], tp[3], -6)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east (the lift court)"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north"),
        ("mid_front", pose_for((0, l4 + 80, 0), 0, HALF_A + 250), "the block and the oriels from ~250 m"),
        ("top", tp, "the belvedere crown from the south-west, slightly below"),
        ("foot", pose_for((0, body0 + 10, 0), 30, HALF_FOOT + 220), "the base at L2, ~220 m"),
        ("down", (0.0, layer_y(5, gap) + EYE, HALF_A + 110.0, 0, 38), "L6 height, lens down the front"),
        ("up", (0.0, l4 + EYE, HALF_FOOT + 45.0, 0, -42), "from L4 (the street) looking up the front"),
        ("attic_side", pose_for((0, l4 + 120, 0), 70, 420), "the attic and the tower's foot from the west-south-west, 420 m"),
        ("west", pose_for((-56, l4 + 200, 0), 90, 330), "the west face: the bay and the servants' stair"),
        ("entry_l4", pose_for((0, l4 + 30, BLOCK_FRONT), 0, 150), "THE RICH DOOR at L4 from 150 m south"),
        ("landing", pose_for((PAD_X, l4 + 8, -51), -35, 95), "the drop-off terrace and pad at L4, from the south-east"),
        ("l2_door", pose_for((L2_DOOR_X, l2 + 12, -56), 15, 110), "the tradesmen's door at L2"),
        ("garage", pose_for((-56, l1 + 10, 0), 60, 150), "the residents' garage at L1, west face"),
        ("lift_east", pose_for((COURT_X, 0.5 * (l1 + top0), COURT_D), -90, 760), "the lift court and spine, east face L1..L8"),
        ("gallery", pose_for((36, l4 + 4, -25), -100, 80), "the L4 lift gallery in the court, from the east"),
        ("door_close", (0.0, l4 + 5.0, 74.0, 0, -4), "pass 3: THE RICH DOOR from the street's edge, 32 m"),
        ("pad_walk", (40.0, l4 + EYE, 54.0, -12, 2), "pass 3: from the pad toward the passage and the door (eye height)"),
        ("lift_door", (47.0, l4 + EYE + 1.0, 26.0, -70, 0), "pass 3: the L4 lift door's lit surround from the gallery's corner"),
        ("back_high", (0.0, 520.0, -260.0, 180, 30), "from high at the back (the attic roof, the chimneys)"),
        ("murder", pose_for((9.5, l7 + 17, -46), -10, 180), "flat 14B, the one window, from ~180 m"),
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
