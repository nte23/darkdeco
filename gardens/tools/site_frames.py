#!/usr/bin/env python3
"""Site test of THE GARDENS (the real shell) in the open world: one candidate site, all views in
ONE run of the game (gardens/actors/shots.gd through gardens/tools/views.py render_run).

usage:
  python gardens/tools/site_frames.py --cand A|B|C|base [--preset mid|broad] [--site-test]
                                      [--views V1,V2,...] [--poses FILE] [--labels] [--railway 0|1]
                                      [--name TAG] [--timeout 900] [--verbose] [--list]
                                      [--extra=--game-arg ...]
  python gardens/tools/site_frames.py --sheet --preset broad [--site-test]  (contact sheet of the frames)

Candidates (the mountain's axis x; in d the south foot always keeps its place at d 501, so the
centre moves north as the width grows): A x 150 (the E|F canyon axis), B x 0 (the D|E avenue
axis), C x 450 (the G|H canyon axis). Note: on another branch the police headquarters has moved to
x 765..885, d 45..465; this branch still has it on H1-H2-H3.
"base" is today's city without the Gardens: the site is moved far out of the world (x 0, d 99999;
the Gardens' scene must stay loaded, its actor shoots the frames), so no outer lot is cleared and
the mountain stands about 100 km away, beyond the camera's far plane (20 km).

--site-test passes the game argument --gardens-site-test=1 (gardens/plan.gd site_offset()): the
mountain's axis stands on GARDENS_CENTRE.x and the foot keeps the data's d. Without it the
mountain stays at the data's site.world_centre whatever GARDENS_CENTRE says (only the cleared
ground moves). Candidates A, B and C need it to move the mountain; base always uses it.

For the length of the render, openworld/plan.gd gets two lines changed, both marked "## SITE TEST":
  const GARDENS_CENTRE := Vector2(X, 795.0)
  const GARDENS_RECT := Rect2(...)   the preset's footprint.plinth_foot plus RECT_MARGIN m all round,
                                     centred where the mountain then stands
The file's exact bytes are saved first (beside the frames, plan.gd.saved) and written back after the
render, also on an error or Ctrl+C. A file that already holds a "## SITE TEST" line is refused.

Views (world coordinates, x, y, z = -d, yaw degrees right of north, pitch degrees down; style lens
unless "free"):
  V1      the start view: scene 1's place (x 0, d -137, L4 + 5.2), looking north up the D|E avenue
  V2      the approach canyon at L4 + 5.2 on the candidate's x, d 250, looking north
  V2_x0   the same on the avenue axis (x 0), when the candidate is not on it
  V3      from the air: free lens, 900 m south-south-west of the site centre, 1300 m up, aimed at
          the centre at 250 m (steep, over the outer city's giants; at 700 m up a giant filled the frame)
  V4      the plaza deck at x 150, d 25, L4 + 5.2, looking north
  V6      high over the city from the south (free lens, x of the site, d -1500, 1400 m up), aimed at
          the site centre at 300 m: the grid and the site in one frame
  base adds V2_x0, V2_x150, V2_x450 and V3_A, V3_B, V3_C (the aerial poses of each site, empty).
--poses FILE adds views: a JSON list of {"name", "pose": "x,y,z,yaw[,pitch]" or a list, "free": bool}.
The lot name labels are off (--ow-labels=0) unless --labels.
Frames: C:/code/darkdeco/screenshots/gardens/_work/game/site2/<preset>_<cand>[_st]_<view>.png,
base: base_<preset>_<view>.png; the run's log <...>_run_start.log. Per run the script prints the
[gardens] and [buildings] gardens lines, the errors and warnings, and for V1 the pixels that differ
from the base frame of the same preset (whole frame and the avenue's sky notch, x 330..886, y 0..313).
"""
import argparse
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import views as V  # noqa: E402  (the lens, the plan loader, render_run and the log parser)

ROOT = V.ROOT
OUT = os.path.normpath("C:/code/darkdeco/screenshots/gardens/_work/game/site2")
PLAN = os.path.join(ROOT, "openworld", "plan.gd")
MARK = "## SITE TEST"
SITE_D = 795.0          # GARDENS_CENTRE.y; the site test keeps the foot's d whatever this is
RECT_MARGIN = 30.0      # m round footprint.plinth_foot
BASE_X, BASE_D = 0.0, 99999.0
EYE = 249.2             # L4 (244) + 5.2, scene 1's camera height
NOTCH = (330, 0, 886, 313)
CANDS = {
    "A": (150.0, "on the E|F canyon axis"),
    "B": (0.0, "on the D|E avenue axis"),
    "C": (450.0, "on the G|H canyon axis"),
    "base": (BASE_X, "today's city, the Gardens far out of the world"),
}
DIFF_LEVEL = 8          # a pixel counts as changed when a channel differs by more than this


def centre(d, cx):
    """Where the site test puts the mountain's axis: (x, d) in world plan coordinates."""
    c = d.get("site", {}).get("world_centre", {})
    return cx, SITE_D + (float(c.get("d", SITE_D)) - SITE_D)


def foot_rect(d, cx, cd):
    """GARDENS_RECT (x, d, w, h): footprint.plinth_foot (local x0, x1, z0, z1) + RECT_MARGIN, at (cx, cd)."""
    f = [float(v) for v in d["footprint"]["plinth_foot"]]
    return (cx + f[0] - RECT_MARGIN, cd - f[3] - RECT_MARGIN, f[1] - f[0] + 2 * RECT_MARGIN, f[3] - f[2] + 2 * RECT_MARGIN)


def aerial(cx, cd, dist=900.0, up=1300.0, aim=250.0, yaw=20.0):
    a = math.radians(yaw)
    x, dd = cx - math.sin(a) * dist, cd - math.cos(a) * dist
    return ((x, up, -dd, yaw, math.degrees(math.atan2(up - aim, dist))), True)


def high(cx, cd, d_cam=-1500.0, up=1400.0, aim=300.0):
    return ((cx, up, -d_cam, 0.0, math.degrees(math.atan2(up - aim, cd - d_cam))), True)


def view_list(cand, d):
    """[(name, pose, free, label)] for a candidate."""
    out = [("V1", (0.0, EYE, 137.0, 0.0, 0.0), False, "the start view, up the D|E avenue")]
    if cand == "base":
        for x in (0.0, 150.0, 450.0):
            out.append(("V2_x%g" % x, (x, EYE, -250.0, 0.0, 0.0), False, "approach canyon at L4, x %g" % x))
        out.append(("V4", (150.0, EYE, -25.0, 0.0, 0.0), False, "the plaza deck"))
        for k in ("A", "B", "C"):
            cx, cd = centre(d, CANDS[k][0])
            p, fr = aerial(cx, cd)
            out.append(("V3_" + k, p, fr, "from the air toward site %s (empty)" % k))
        cx, cd = centre(d, 150.0)
        p, fr = high(cx, cd)
        out.append(("V6", p, fr, "high over the city toward site A (empty)"))
        return out
    cx, cd = centre(d, CANDS[cand][0])
    out.append(("V2", (cx, EYE, -250.0, 0.0, 0.0), False, "approach canyon at L4 on the site's x"))
    if cx != 0.0:
        out.append(("V2_x0", (0.0, EYE, -250.0, 0.0, 0.0), False, "approach on the avenue axis"))
    p, fr = aerial(cx, cd)
    out.append(("V3", p, fr, "from the air, south-south-west"))
    out.append(("V4", (150.0, EYE, -25.0, 0.0, 0.0), False, "the plaza deck"))
    p, fr = high(cx, cd)
    out.append(("V6", p, fr, "high over the city from the south"))
    return out


def edit_plan(cx, cy, rect):
    """Rewrite the two lines (marked); -> the original text (to write back)."""
    with open(PLAN, "rb") as f:
        raw = f.read()
    src = raw.decode("utf-8")
    if MARK in src:
        sys.exit("site_frames.py: openworld/plan.gd already holds a '%s' line: restore it first "
                 "(a copy from before the last test: %s)" % (MARK, os.path.join(OUT, "plan.gd.saved")))
    lines = src.split("\n")
    ic = [i for i, l in enumerate(lines) if l.startswith("const GARDENS_CENTRE :=")]
    ir = [i for i, l in enumerate(lines) if l.startswith("const GARDENS_RECT :=")]
    if len(ic) != 1 or len(ir) != 1:
        sys.exit("site_frames.py: GARDENS_CENTRE or GARDENS_RECT line not found once in openworld/plan.gd")
    lines[ic[0]] = "const GARDENS_CENTRE := Vector2(%.1f, %.1f)   %s" % (cx, cy, MARK)
    lines[ir[0]] = "const GARDENS_RECT := Rect2(%.2f, %.2f, %.2f, %.2f)   %s" % (rect + (MARK,))
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "plan.gd.saved"), "wb") as f:
        f.write(raw)
    with open(PLAN, "wb") as f:
        f.write("\n".join(lines).encode("utf-8"))
    print("openworld/plan.gd for the render (restored afterwards):")
    print("  " + lines[ic[0]])
    print("  " + lines[ir[0]])
    return raw


def restore_plan(raw):
    with open(PLAN, "wb") as f:
        f.write(raw)
    with open(PLAN, "rb") as f:
        ok = f.read() == raw
    print("openworld/plan.gd restored: %s" % ("byte-identical to before" if ok else "DIFFERS, check it"))


def tag_of(cand, preset, site_test):
    return "base_%s" % preset if cand == "base" else "%s_%s%s" % (preset, cand, "_st" if site_test else "")


def changed(a, b, box=None):
    import numpy as np
    from PIL import Image
    x = np.asarray(Image.open(a).convert("RGB")).astype(int)
    y = np.asarray(Image.open(b).convert("RGB")).astype(int)
    if box:
        x, y = x[box[1]:box[3], box[0]:box[2]], y[box[1]:box[3], box[0]:box[2]]
    m = np.abs(x - y).max(axis=2)
    return int((m > DIFF_LEVEL).sum()), int(m.size)


def sheet(preset, site_test):
    from PIL import Image, ImageDraw, ImageFont
    try:
        font = ImageFont.truetype("arial.ttf", 20)
    except OSError:
        font = ImageFont.load_default()
    rows = [("base", "TODAY'S CITY (no Gardens)")] + [(k, "SITE %s, x %g, %s (%s)" % (k, CANDS[k][0], CANDS[k][1], preset))
                                                    for k in ("A", "B", "C")]
    cols = [("V1", None, "V1 the start view"), ("V1", NOTCH, "V1 close-up: the avenue's sky notch"),
            ("V2", None, "V2 the approach canyon at L4"), ("V3", None, "V3 from the air"), ("V6", None, "V6 high over the city")]
    tw, th, lab = 556, 313, 34
    img = Image.new("RGB", (tw * len(cols), lab + len(rows) * (th + lab)), (18, 22, 26))
    dr = ImageDraw.Draw(img)
    for j, (_, _, h) in enumerate(cols):
        dr.text((j * tw + 8, 7), h, fill=(230, 220, 200), font=font)
    for i, (k, t) in enumerate(rows):
        y = lab + i * (th + lab)
        dr.text((8, y + 7), t, fill=(240, 180, 110), font=font)
        for j, (v, box, _) in enumerate(cols):
            if k == "base":
                v = {"V2": "V2_x150", "V3": "V3_A"}.get(v, v)
            p = os.path.join(OUT, "%s_%s.png" % (tag_of(k, preset, site_test or k == "base"), v))
            if os.path.exists(p):
                src = Image.open(p).convert("RGB")
                if box:
                    src = src.crop(box)
                img.paste(src.resize((tw, th), Image.LANCZOS), (j * tw, y + lab))
            else:
                dr.text((j * tw + 20, y + lab + 140), "(not rendered)", fill=(150, 150, 150), font=font)
    out = os.path.join(OUT, "site_sheet_%s%s.png" % (preset, "_st" if site_test else ""))
    img.save(out)
    print(out)


def main():
    ap = argparse.ArgumentParser(description="site test of THE GARDENS in the open world, one run per candidate")
    ap.add_argument("--cand", default="", choices=("",) + tuple(CANDS))
    ap.add_argument("--preset", default="broad", choices=("mid", "broad"))
    ap.add_argument("--site-test", action="store_true", help="add --gardens-site-test=1: the mountain moves with GARDENS_CENTRE.x")
    ap.add_argument("--railway", default="0", choices=("0", "1"))
    ap.add_argument("--views", default="", help="only these views (names as printed by --list)")
    ap.add_argument("--poses", default="", help="JSON file with more views")
    ap.add_argument("--labels", action="store_true", help="keep the lot name labels (off by default)")
    ap.add_argument("--name", default="", help="output tag instead of <preset>_<cand>[_st]")
    ap.add_argument("--timeout", type=float, default=900)
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--sheet", action="store_true")
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    if a.sheet:
        sheet(a.preset, a.site_test)
        return
    if not a.cand:
        sys.exit("site_frames.py: --cand A|B|C|base is needed")
    d = V.load_plan(a.preset)
    site_test = a.site_test or a.cand == "base"
    if a.cand == "base":
        cx, cd = centre(d, BASE_X)
        cd = BASE_D + (cd - SITE_D)
        gx = BASE_X
        gy = BASE_D
    else:
        gx, gy = CANDS[a.cand][0], SITE_D
        if site_test:
            cx, cd = centre(d, gx)
        else:
            c = d.get("site", {}).get("world_centre", {})
            cx, cd = float(c.get("x", 150.0)), float(c.get("d", SITE_D))
            if cx != gx:
                print("NOTE: without --site-test the mountain stays at the data's x %g, not at site %s's x %g; "
                      "only the cleared ground follows" % (cx, a.cand, gx))
    rect = foot_rect(d, cx, cd)
    vl = view_list(a.cand, d)
    if a.poses:
        with open(a.poses, encoding="utf-8") as f:
            for e in json.load(f):
                p = e["pose"] if isinstance(e["pose"], list) else [float(v) for v in str(e["pose"]).split(",")]
                p = [float(v) for v in p] + [0.0] * (5 - len(p))
                vl.append((e["name"], tuple(p[:5]), bool(e.get("free", False)), e.get("label", "from " + a.poses)))
    if a.views:
        want = a.views.split(",")
        unknown = [w for w in want if w not in [v[0] for v in vl]]
        if unknown:
            sys.exit("site_frames.py: unknown view %s (views: %s)" % (", ".join(unknown), ", ".join(v[0] for v in vl)))
        vl = [v for v in vl if v[0] in want]
    tag = a.name or tag_of(a.cand, a.preset, site_test)
    print("site %s (%s), preset %s (export %s), site test %s, railway %s" % (
        a.cand, CANDS[a.cand][1], a.preset, d.get("about", {}).get("export_time", "?"), "on" if site_test else "off", a.railway))
    print("mountain axis at world x %.1f, d %.1f; GARDENS_CENTRE (%.1f, %.1f); GARDENS_RECT x %.1f..%.1f, d %.1f..%.1f"
          % (cx, cd, gx, gy, rect[0], rect[0] + rect[2], rect[1], rect[1] + rect[3]))
    for n, p, fr, lab in vl:
        print("  %-8s --pose=%s%s  %s" % (n, ",".join("%.2f" % v for v in p), " --free" if fr else "", lab))
    if a.list:
        return
    extra = ["--gardens-preset=" + a.preset, "--gardens-railway=" + a.railway] \
        + (["--gardens-site-test=1"] if site_test else []) + ([] if a.labels else ["--ow-labels=0"]) + a.extra
    entries = [{"name": n, "pose": p, "free": fr, "out": os.path.join(OUT, "%s_%s.png" % (tag, n))} for n, p, fr, _ in vl]
    raw = edit_plan(gx, gy, rect)
    try:
        paths, log, code, saved = V.render_run(entries, os.path.join(OUT, "%s_run_start.png" % tag), "openworld",
                                               extra, a.timeout, cwd=ROOT)
    finally:
        restore_plan(raw)
    bad, show, vals = V.parse_log(log)
    print("\nrun: exit %s, %s; log %s" % (code, "'shots: %d saved'" % saved if saved is not None else "NO 'shots: N saved' line",
                                         os.path.join(OUT, "%s_run_start.log" % tag)))
    keep = ("[gardens]", "[buildings] gardens", "SHOT_SAVED", "render.py", "render:")
    for l in log.splitlines():
        if a.verbose or l.startswith(keep):
            print("  " + l.strip())
    import re
    m = re.search(r"\[gardens\] site test: the axis at world x (-?[\d.]+), d (-?[\d.]+)", log)
    if site_test:
        if m and abs(float(m.group(1)) - cx) < 0.1 and abs(float(m.group(2)) - cd) < 0.1:
            print("the game put the axis where asked: x %s, d %s" % m.groups())
        else:
            print("MISMATCH: the game's site test line %s, asked for x %.1f, d %.1f" % (m.group(0) if m else "is missing", cx, cd))
    print("errors and warnings: %d" % len(bad))
    for l in bad:
        print("  " + l)
    for line in V.budget_lines([vals]):
        print(line)
    for n, p, fr, lab in vl:
        print("%-8s %s  %s" % (n, paths.get(n) or "MISSING", lab))
    base_v1 = os.path.join(OUT, "%s_V1.png" % tag_of("base", a.preset, True))
    if a.cand != "base" and paths.get("V1") and os.path.exists(base_v1):
        c, t = changed(paths["V1"], base_v1)
        cn, tn = changed(paths["V1"], base_v1, NOTCH)
        print("V1 against %s: %d of %d pixels changed (%.2f %%), in the sky notch %d of %d (%.2f %%) (a channel over %d levels)"
              % (os.path.basename(base_v1), c, t, 100.0 * c / t, cn, tn, 100.0 * cn / tn, DIFF_LEVEL))
    if code == 3:
        sys.exit(3)
    if any(not paths.get(n) for n, _, _, _ in vl):
        print("some views are missing: rerun, or render them one by one with gardens/tools/render.py")
        sys.exit(1)


if __name__ == "__main__":
    main()
