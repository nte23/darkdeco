#!/usr/bin/env python3
"""Render scene "station"'s standard views and tile them into one contact sheet.

usage:
  python station/tools/views.py [--only front_full,mouth_west] [--name run1] [--inside-check]
                                [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                                [--layer-gap 80] [--depth 450] [--size 1672x941]

A copy of blank/tools/views.py (see there) with this building's views. Each view may carry its
own game args (the train's placement): every view stands the train at --train-x (DEFAULT_TRAIN,
in the hall) unless it names its own; with --inside-check the train is left out (--no-train),
because only the building's shells are checked.

Rendering: on Windows every view goes through tools/shot.py (hidden desktop), so nothing
appears on screen. Anywhere else (macOS, Linux) it runs Godot directly from the GODOT
environment variable (default /Applications/Godot.app/Contents/MacOS/Godot); UNTESTED.
Frames land in screenshots/station_work/views/<name>_<view>.png, the sheet in <name>_sheet.png.
--post posts the sheet to screenshots/station/ through post.py next to this file.
"""
import argparse
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = os.path.basename(os.path.dirname(HERE))   # "station"
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = station/plan.gd (only used to aim the cameras)
HALF_X = 57.0
HALF_D = 57.0
DECK_LAYER = 1
STORE_LAYER = 3
TOP_LAYER = 5           # the eaves
TOWER_ABOVE = 65.0      # the towers' caps above the eaves
TOWER_C = (-52.25, -52.25)    # the west tower's centre (x, d)
WALK_D = -48.5          # the arcade walk's middle (d)
LINK_END = -154.0       # the bridge's far end (d): the Courier's doorstep edge
COURIER_D = -148.0      # standing on the Courier's doorstep (d)
TUN_D = 0.0
TUN_H = 30.0
FRONT_OUT = -59.0
STUB_X = 75.0
PLAT_H = 1.1
TRAIN_STAND = -33.0     # south train's nose, standing centred in the hall (65.7 m long)
TRAIN2_STAND = 33.0     # north train's nose, standing centred in the hall
DEFAULT_TRAIN = ["--train-x=%g" % TRAIN_STAND, "--train2-x=%g" % TRAIN2_STAND]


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
    deck = layer_y(DECK_LAYER, gap)
    store = layer_y(STORE_LAYER, gap)
    eaves = layer_y(TOP_LAYER, gap)
    roof = eaves + TOWER_ABOVE
    mid = 0.5 * (ground + roof)
    far = (roof - ground) * 1.35
    plat = deck + PLAT_H
    tx, td = TOWER_C
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label[, game args]
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("west_full", pose_for((0, mid, 0), 90, far), "from the west (the west mouth)"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east (the east mouth)"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north"),
        ("courier_eye", (0.0, store + EYE, -COURIER_D, 0, 0), "from the Courier's doorstep at eye height (d -148), looking at the store"),
        ("courier_down", (-13.0, store + EYE, 153.6, 0, 80), "on the Courier's doorstep beside the bridge, the style lens at its greatest downward shift: the station far below",
         DEFAULT_TRAIN),
        ("plaza_stand", (39.0, store + EYE, 81.0, 20, 0), "on the plaza by the stand, looking at the arcade"),
        ("bridge_mid", (3.0, store + EYE, 120.0, 0, 0), "mid-bridge at eye height, looking at the store"),
        ("store_front", pose_for((0, store + 80, FRONT_OUT), 0, 240), "the store front, tower to tower, from ~240 m"),
        ("arcade", pose_for((0, store + 18, FRONT_OUT), 0, 150), "the arcade at L4 from ~150 m"),
        ("walk_inside", (-40.0, store + EYE + 3.0, -WALK_D, 90, 0), "inside the arcade walk, looking east along it"),
        ("tower_arch", pose_for((-HALF_X - 6, store + 10, WALK_D), 60, 80), "the west tower's archway and its walkway stub"),
        ("gable", pose_for((0, eaves + 40, FRONT_OUT), 0, 170, pitch=-6), "the centre gable"),
        ("bridge_far", pose_for((0, store - 20, -100), 90, 420), "far side view: plaza and bridge as thin bands, the store behind"),
        ("l4_far", pose_for((0, store, -60), 30, 420), "far view at L4: plaza, brackets, bridge and side stubs"),
        ("station_front", pose_for((0, deck + 18, FRONT_OUT), 0, 200), "the station front at L2 from ~200 m"),
        ("mouth_west", (-HALF_X - 200.0, deck + 15.0, -TUN_D, 90, 0), "from the west along the tunnel axis"),
        ("stub_se", pose_for((HALF_X + 15, deck + 4, TUN_D), -28, 160), "the east stub from the south-east at L2, a train on it",
         ["--train-x=%g" % TRAIN_STAND, "--train2-x=74"]),
        ("hall_both", (-33.0, plat + 14.0, 49.0, 22, 14), "inside the hall: both trains standing"),
        ("train_mouth", pose_for((-HALF_X, deck + 10, TUN_D), 55, 150), "the south train leaving by the west mouth",
         ["--train-x=-70", "--train2-x=%g" % TRAIN2_STAND]),
        # the walk-in (lift, terrace, gate, hall): station-local, o = z
        ("lift_l4", (-40.0, store + EYE, 80.0, -29.7, 0), "on the plaza: the lift's lit door at the west tower's foot"),
        ("terrace", pose_for((-42.0, deck + 4.0, -61.0), -17, 45), "the terrace at L2 from the canyon, ~45 m"),
        ("lift_l2", (-34.0, plat + EYE + 0.4, 62.5, -77.6, 0), "on the terrace, looking west at the lift's lower door"),
        ("gate", (-31.2, plat + EYE + 0.4, 63.5, 0, 0), "on the terrace before the gate, looking into the hall"),
        ("hall_watch", (-8.0, plat + EYE + 1.0, 13.5, 0, 0), "the watching spot on the south platform: the south train at the edge railing"),
        ("hall_back", (-14.0, plat + EYE + 1.0, 30.0, 180, 0), "in the hall looking back south at the gate and the colonnade"),
        ("bracket", pose_for((-52.25, store - 40.0, -60.0), 0, 160), "the west bracket from the canyon: the channel over the lift's slot"),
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
    ap.add_argument("--verbose", action="store_true", help="print every error / warning line")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", SCENE + "_work", "views")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    tag = a.name + ("_inside" if a.inside_check else "")
    done = []
    errors = 0
    for v in views(a.layer_gap, a.depth):
        name, pose, label = v[0], v[1], v[2]
        own = list(v[3]) if len(v) > 3 else list(DEFAULT_TRAIN)
        if only and name not in only:
            continue
        extra = list(a.extra) + (["--inside-check", "--no-train"] if a.inside_check else own)
        out, bad = render(os.path.join(out_dir, "%s_%s.png" % (tag, name)), pose, extra, a.size, a.layer_gap, a.depth)
        errors += len(bad)
        print("%-12s %s%s" % (name, "ok" if out else "FAILED", "  " + bad[0] if bad else ""))
        if a.verbose:
            for l in bad[1:]:
                print("             " + l)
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
            n = int(((r > 150) & (g < 90) & (b > 150)).sum())   # also the anti-aliased magenta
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
