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

# = club/plan.gd (only used to aim the cameras)
HALF_FOOT = 56.0
HALF_A = 50.0
HALF_CORNICE = 60.0
CORNICE_ABOVE = 80.0     # cornice top = L5 + 80
REVEAL_STEP = 3.0
REVEALS = 3
COURT_D = 24.0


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
    top = layer_y(4, gap) + CORNICE_ABOVE           # the cornice's top
    gate = layer_y(3, gap)                          # THE RICH DOOR (L4)
    # the style lens' horizon sits above the frame's middle: aim a little high so the cornice fits
    mid = ground + 0.535 * (top - ground)
    far = (top - ground) * 1.16
    tp = pose_for((0, top - 30, 0), 38, 300)
    tp = (tp[0], top - 50, tp[2], tp[3], -9)
    court_mid = -HALF_A + REVEAL_STEP * REVEALS + COURT_D * 0.5
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south (world east, the avenue)"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg (the Kreuzung place side)"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east (world north: the lift slot)"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north (world west: dock and flue)"),
        ("mid_front", pose_for((0, gate + 60, 0), 0, HALF_A + 250), "the front from ~250 m: gate, pylons, loggia"),
        ("top", tp, "the cornice and loggia from the south-west, slightly below"),
        ("gate", pose_for((0, gate + 30, -HALF_A), 0, 120), "THE GATE at L4 from 120 m: arch, reveals, court glow"),
        ("landing", (14.0, gate + 9.0, HALF_A + 40.0, -12, 6), "the landing: apron and court floor from a car's approach"),
        ("door", (3.0, gate + EYE, -(-HALF_A + REVEAL_STEP * REVEALS + 1.0), -4, -14), "pass 3: the members' door from the court's mouth, eye height"),
        ("apron", (-30.0, gate + 6.0, HALF_A + 30.0, 45, 4), "pass 3: the apron, rails, torcheres and kerb from the avenue, L4 + 6"),
        ("medallion", pose_for((0, gate + 72, -HALF_A), 0, 90), "pass 3: the Q medallion on the band over the gate"),
        ("lift_l4", (HALF_A + 26.0, gate + 4.0, 20.0 + 14.0, -62, 2), "pass 3: the lift's door at L4 (surround, fanlight, landing rails)"),
        ("shop_l2", pose_for((-30, layer_y(1, gap) + 10, -HALF_A), 12, 80), "L2: the tobacconist and the speakeasy door west of the gate"),
        ("dock_l1", pose_for((0, layer_y(0, gap) + 20, HALF_A), 160, 110), "L1: the coal dock and the flue on the back"),
        ("lift_east", pose_for((HALF_A, gate, -20), -70, 200), "the lift slot on the east face"),
        ("library", pose_for((HALF_A, gate + 40, 21), -90, 170), "the east face (world north): the library frame, one dim lit stretch"),
        ("west_face", pose_for((-HALF_A, gate + 20, 0), 90, 330), "the local-west face (world south): the blind portal, the loggia return"),
        ("loggia", pose_for((-20, top - 40, -HALF_A), 20, 140), "the loggia close: columns dark before the low glow"),
        ("foot", pose_for((0, layer_y(0, gap) - 60, 0), 30, HALF_FOOT + 260), "the trunk and buttresses from ~260 m"),
        ("roof", (lambda q: (q[0], top + 130, q[2], q[3], 22))(pose_for((0, top, 0), 40, 330)), "the roof from above the south-west: planes falling inward, skylight"),
        ("down", (0.0, layer_y(5, gap) + EYE, HALF_A + 110.0, 0, 38), "L6 height, lens down the front"),
        ("up", (0.0, layer_y(1, gap) + EYE, HALF_A + 45.0, 0, -42), "from L2 looking up the front"),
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
