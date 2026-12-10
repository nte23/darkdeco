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

# = hotel/plan.gd (only used to aim the cameras)
HALF_PODIUM = 58.0
HALF_A = HALF_PODIUM
TOP_Y = 676.0          # Plan.tank_y1() at the default layer stack (L8 + 108)
HOLE_MID = 592.0       # the middle of the sky hole (556 .. 628)
BLADE_DC = -31.0       # the blade's mid depth (d -46 .. -16)
STAFF_X = 30.0
DOCK_D = -6.0          # the dock composition's middle (apron d -28 .. 17)
LIFT_D = -22.0         # the lift slot on the local west face
DECK_D = -65.0         # the landing deck's mid depth (d -72 .. -58)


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
    top = layer_y(7, gap) + (TOP_Y - 568.0)
    hole = layer_y(7, gap) + (HOLE_MID - 568.0)
    l1, l2, l4, l6 = layer_y(0, gap), layer_y(1, gap), layer_y(3, gap), layer_y(5, gap)
    mid = 0.5 * (ground + top) + 50.0
    far = (top - ground) * 1.22
    tp = pose_for((0, hole, BLADE_DC), 30, 300)
    tp = (tp[0], hole - 20, tp[2], tp[3], -5)
    land = pose_for((0, l4 + 6, DECK_D), 35, 95)
    land = (land[0], l4 + 22, land[2], land[3], 10)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south (local front)"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east (local; world west)"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north (the back)"),
        ("west_full", pose_for((0, mid, 0), 90, far), "from the west (local; world east: lift, dock, west panel)"),
        ("mid_front", pose_for((0, layer_y(6, gap), 0), 0, HALF_A + 250), "the blade's front from ~250 m at L7"),
        ("top", tp, "the hole, the Starlight Room and the cap from the south-west"),
        ("hole", pose_for((0, hole, BLADE_DC), 0, 200), "the sky hole, straight on, ~180 m"),
        ("entry", pose_for((0, l4 + 36, -58), 0, 150), "the rich door at L4: arch, wings, canopy, deck"),
        ("landing", land, "the landing deck under the canopy, from the south-west, above"),
        ("staff", pose_for((STAFF_X, l2 + 8, -62), -20, 90), "the staff entrance at L2 on its ledge"),
        ("dock", pose_for((-64, l1 + 25, DOCK_D), 90, 150), "the L1 kitchen and laundry dock, local west face"),
        ("lift", pose_for((-58, l1 + 140, LIFT_D), 90, 330), "the lift slot on the local west face, L1 .. L4: apron, staff landing, gallery"),
        ("gallery", pose_for((-40, l4 + 12, -50), 40, 130), "the west gallery at L4 round the west wing into the court"),
        ("balcony", pose_for((-56, hole + 36, LIFT_D), 70, 170), "the sky balcony at the Starlight Room's floor, the lift's top stop"),
        ("front600", pose_for((0, l6 + 48, 0), 0, 600), "the front from 600 m"),
        ("side600", pose_for((0, l6 + 48, 0), -90, 600), "from along the canyon (local east), 600 m"),
        ("corner600", pose_for((0, l6 + 48, 0), 45, 600), "from the south-west, 45 deg, 600 m"),
        ("foot", pose_for((0, l1 + 10, 0), 30, HALF_PODIUM + 220), "the trunk and L1 base course, ~220 m"),
        ("down", (0.0, l6 + EYE, HALF_A + 110.0, 0, 38), "L6 height, lens down the front"),
        ("up", (0.0, l2 + EYE, HALF_PODIUM + 45.0, 0, -42), "from L2 looking up the front"),
        ("roof", (-150.0, top + 120.0, 170.0, 40, 30), "the cap roof from the flying car: parapet, lantern, machine house, cooling houses"),
        ("arcade", pose_for((40, l4 + 14, -58), 20, 70), "the east wing's lit arcade at L4 (the restaurant), canopy corbel and hanger"),
        ("door", pose_for((0, l4 + 9, -46), 0, 70), "pass 3: the rich door in the arch from the canyon at L4 + 9: drums, transom, lobby slot, lamps, lit floor"),
        ("deck", (-20.0, l4 + 1.7, 61.0, 40, -4), "pass 3: standing on the gallery's front leg by the deck: rails, pylons, canopy soffit, the door"),
        ("liftdoor", pose_for((-56, l4 + 5, -22), 90, 40), "pass 3: the lift's lit door at its L4 stop on the west gallery"),
        ("blocktop", (150.0, layer_y(5, gap) + 60.0, -120.0, 230, 28), "the base block's top at 340 from above the back: wing tops, lean-tos, wedge seams"),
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
