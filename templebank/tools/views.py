#!/usr/bin/env python3
"""Render a building scene's standard views and tile them into one contact sheet.

usage:
  python templebank/tools/views.py [--only front_full,hero] [--name run1] [--inside-check]
                              [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                              [--layer-gap 80] [--depth 450] [--size 1672x941]

The template copy of press/tools/views.py. The scene name is the name of the folder this tools/
folder sits in (SCENE below), so a copied building folder works without edits as long as its
folder name is also its scene name in scripts/main.gd SCENES. Keep the size constants below in
step with that folder's plan.gd (they only aim the cameras).

Rendering: on Windows every view goes through tools/shot.py (hidden desktop), so nothing
appears on screen. Anywhere else (macOS, Linux) it runs Godot directly from the GODOT
environment variable (default /Applications/Godot.app/Contents/MacOS/Godot); a window opens
for each frame. The macOS path is validated with Godot 4.7.2 / Metal.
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
SCENE = os.path.basename(os.path.dirname(HERE))
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = templebank/plan.gd: dimensions only aim the cameras.
STREET_LAYER = 1
GARDEN_LAYER = 2
CROWN_ABOVE_GARDEN = 102.0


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
    street = layer_y(STREET_LAYER, gap)
    garden = layer_y(GARDEN_LAYER, gap)
    crown = garden + CROWN_ABOVE_GARDEN
    ground = -depth
    mid = 0.5 * (ground + crown)
    far = (crown - ground) * 1.35  # the continuous vertical base stays within the L2 footprint
    public_mid = 0.5 * crown
    occupied_mid = 0.5 * (ground * 2.0 / 9.0 + crown)
    return [
        ("front_full", pose_for((0, mid, 0), 0, far), "south / inhabited vertical base and stepped garden crown"),
        ("corner_full", pose_for((0, mid, 0), 35, far), "southwest / galleries carved into the continuous base"),
        ("east_full", pose_for((0, mid, 0), -90, far), "east / straight lower walls and inclined upper tiers"),
        ("north_full", pose_for((0, mid, 0), 180, far), "north / recessed base streets beneath the garden crown"),
        ("massing", pose_for((0, occupied_mid, 0), 22, 600), "continuous base rising to the occupied garden crown"),
        ("hero", pose_for((0, public_mid, 0), 22, 430), "upper pyramid / gardens, passage and temple crown"),
        ("mid_front", pose_for((0, public_mid, 0), 0, 420), "inclined public crown above the straight supporting base"),
        ("entry", pose_for((0, garden + 20, -29), 8, 130), "bank portal within the sloping sanctuary face"),
        ("passage", pose_for((0, street + 7, -56), 12, 170), "wide inset east-west shopping passage"),
        ("passage_east", pose_for((78, street + 7, -55), -90, 85), "arcade side exit and lower garden walk"),
        ("gardens", pose_for((0, garden + 10, -39), 18, 145), "upper planted setback in front of the bank"),
        ("garden_east", pose_for((52, garden + 5, -6), -65, 80), "east planted terrace alongside the battered wall"),
        ("glass_corner", pose_for((60, street + 39, -48), -35, 145), "southeast corner / glass wrapping two inclined faces"),
        ("east", pose_for((0, public_mid, 0), -90, 430), "east / two supported garden levels and temple"),
        ("west", pose_for((0, public_mid, 0), 90, 430), "west / upper sloping faces and straight lower base"),
        ("rear", pose_for((0, public_mid, 0), 165, 460), "north / broad planted setbacks within the pyramid"),
        ("service", pose_for((0, 15, -64), 8, 62), "middle street / varied shopfronts, signs and painted light"),
        ("base_front", pose_for((0, 15, -76), 0, 215), "five inset streets and their connecting stair halls"),
        ("base_corner", pose_for((0, 15, -76), 12, 205), "inhabited base close overview / K camera"),
        ("round_corner", pose_for((82, 15, -62), -45, 145), "rounded southeast base corner and two faces of inset shops"),
        ("base_east", pose_for((96, 15, 0), -90, 205), "east base galleries and closed side returns"),
        ("base_rear", pose_for((0, 15, 76), 180, 215), "north base galleries and inset shopfronts"),
        ("base_stairs", pose_for((-66, -20, -68), 8, 80), "lower switchback stair hall and two gallery landings"),
        ("base_lower", pose_for((-27, -242, -70), 8, 135), "lower south pocket street at y -250 m"),
        ("base_deep", pose_for((20, -350, -70), -10, 140), "deep south pocket street at y -358 m"),
        ("temple", pose_for((0, garden + 91, 0), 16, 75), "small classical temple above the tall crown window"),
        ("roof", pose_for((0, crown + 24, 0), 30, 150, 20), "dark closed temple roof and pediment"),
        ("down", pose_for((0, crown + 85, 0), 32, 370, 27), "dark garden setbacks and continuous outer parapets"),
        ("up", pose_for((0, street - 18, 0), 30, 430, -17), "inclined flanks and closed arcade undersides"),
    ]


def render(out, pose, extra=(), size="1672x941", gap=80.0, depth=450.0, scene=SCENE):
    """Render once, retaining a raw .log beside the image; return (image or None, errors)."""
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    if os.path.exists(out):
        os.remove(out)
    game = ["--pose=%s" % ",".join("%.2f" % v for v in pose),
            "--ow-layer_gap=%g" % gap, "--ow-depth=%g" % depth] + list(extra)
    if sys.platform == "win32":
        cmd = [sys.executable, SHOT, out, "--scene", scene, "--size", size] + ["--extra=" + g for g in game]
    else:
        godot = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
        cmd = [godot, "--path", ROOT, "--resolution", size, "--",
               "--shot=" + os.path.abspath(out), "--shot-time=0", "--shot-frames=8", "--size=" + size,
               "--scene=" + scene] + game
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=180)
        log = (p.stdout or "") + "\n" + (p.stderr or "")
        if p.returncode != 0:
            log += "\nERROR: render exit code %s" % p.returncode
    except subprocess.TimeoutExpired as exc:
        def decoded(value):
            return value.decode("utf-8", errors="replace") if isinstance(value, bytes) else (value or "")
        log = decoded(exc.stdout) + "\n" + decoded(exc.stderr) + "\nERROR: Godot timed out"
    except OSError as exc:
        log = "ERROR: cannot run renderer: %s" % exc
    if not os.path.exists(out):
        log += "\nERROR: screenshot was not saved"
    with open(os.path.splitext(out)[0] + ".log", "w", encoding="utf-8") as handle:
        handle.write(log)
    bad = [line for line in log.splitlines() if "ERROR" in line or "Parse Error" in line or "WARNING" in line]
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
    available = {name for name, _, _ in views(a.layer_gap, a.depth)}
    unknown = set(only) - available
    if unknown:
        ap.error("unknown views: " + ", ".join(sorted(unknown)))
    tag = a.name + ("_inside" if a.inside_check else "")
    done = []
    errors = 0
    for name, pose, label in views(a.layer_gap, a.depth):
        if only and name not in only:
            continue
        extra = list(a.extra) + (["--inside-check"] if a.inside_check else [])
        out, bad = render(os.path.join(out_dir, "%s_%s.png" % (tag, name)), pose, extra, a.size, a.layer_gap, a.depth)
        errors += len(bad)
        print("%-12s %s%s" % (name, "ok" if out and not bad else "FAILED", "  " + bad[0] if bad else ""))
        if out:
            done.append((name, out, label))

    try:
        import numpy as np
        from PIL import Image, ImageDraw
    except ImportError:
        print("Pillow/NumPy missing: frames rendered, no sheet and no pixel counts")
        return 2

    total = 0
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
        return 1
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
    failed = bool(errors or total)
    if a.post and not failed:
        if subprocess.run([sys.executable, POST, out, a.agent, a.post]).returncode:
            return 1
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
