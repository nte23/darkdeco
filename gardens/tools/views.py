#!/usr/bin/env python3
"""Render named views of THE GARDENS from the plan data and read their logs.

usage:
  python gardens/tools/views.py [--name RUN] [--only front,hero,place,corner_sw] [--inside-check]
                                [--preset compact|mid|broad] [--railway 0|1] [--verbose]
                                [--sheet] [--match] [--compare] [--post "caption" [--agent WHO]]
                                [--scene gardens|openworld] [--timeout 600] [--list] [--separate]
                                [--extra=--game-arg ...]

Every render goes through gardens/tools/render.py (the Gardens' render queue, a hidden desktop).
Never call tools/shot.py directly from here.
ONE RUN (the default for more than one view): all views come from one run of the game. The views go
to the game as a JSON list (<RUN>[_inside]_run_start_shots.json) through --gardens-shots=FILE;
gardens/actors/shots.gd shoots every pose with its own camera (the scene camera's lens) and prints
"[gardens] shot NAME saved PATH" per view and "[gardens] shots: N saved" at the end. The scene's own
camera starts at the first view's pose, and scripts/main.gd saves that start view as
<RUN>[_inside]_run_start.png when the actor is done (render.py --frames is set high enough). The run's
log is <RUN>[_inside]_run_start.log. If a view's file or its log line is missing, views.py says so and
renders those views one at a time (the old form) by itself. --separate forces the old form.

Every camera comes from gardens/data/plan_<preset>.json (the same file gardens/plan.gd loads), so
the views follow each export of the model:
  front, hero, place, place_alt   the concept painter's cameras, from the key "cameras"
  corner_sw                       three-quarter view from the south-west, fitted to the footprint
  foot_up                         from the city edge at L2 on the city face's axis, looking up
  top                             from above, south-south-west (free lens), fitted to the footprint
  street_s4                       a walker's eye on the street of the lowest hall (lap 2 of the city
                                  face today), looking along it toward that hall
  street_city                     a walker's eye on a city street south of the foot, on the axis, looking
                                  up the city face (free lens): the hall fronts and the sign together. The
                                  nearest spot from which the sight line to the sign's foot clears every
                                  hall crest and street edge in front of it by SIGHT_CLEAR (the sign is
                                  hidden behind the halls from every street of the mountain itself)

The game's lens is fixed (scripts/builder.gd: f 1000 px, principal point (U0, V0) on a 1672 x 941
frame; openworld/fly_cam.gd: vertical lens shift up to LENS_MAX frame heights, free lens FREE_FOV).
A concept camera (cam.py: f px, principal point (u0, v0)) is converted like this:
  - the horizon row v0 becomes the game's lens shift (--pose pitch), exact while it is in range;
  - the focal length: when f is not 1000 the camera moves along its own view axis until the
    mountain's axis (the plinth centre) keeps the size it has in the painting; exact at that depth
    only, nearer things come out smaller (f < 1000) or larger;
  - the principal point: the game's lies 306 px left of the frame's middle and cannot move
    sideways, so the camera turns about its vertical axis until both frames are centred on the same
    field. Same eye point, so the same things are seen and hidden; only horizontal lines converge
    a little differently and the frame edges differ by a few degrees (printed per view).
  --match also writes <view>_match.png: the game frame warped exactly onto the painting's image
  plane (a pure turn is a homography), with the parts the game frame did not cover in dark grey.
  --compare writes <view>_compare.png: the painting and the matched frame side by side.

Output: C:/code/darkdeco/screenshots/gardens/_work/game/views/<RUN>[_inside]_<view>.png, the full
log beside it as .log, the sheet as <RUN>[_inside]_sheet.png. Per view the script prints the errors
and warnings, the [gardens] plan lines, the [world] built region lines (and [buildings] / [speeder
collision] in the open world) and, with --inside-check, the magenta pixels (back faces painted by
tower/regions/env.gd; pass = 0). At the end: one line per budget row of DESIGN.md section 7 that
the logs contain.
--railway defaults to 0 (the railway is off in the owner's frames). --preset and --railway may also
come as --extra=--gardens-preset=NAME / --extra=--gardens-railway=N; the cameras then follow that
preset's data. --list prints the poses without rendering.
Exit code 1 if a view failed to render, 3 if the render queue gave up (machine full).
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RENDER = os.path.join(HERE, "render.py")
POST = os.path.join(ROOT, "gardens", "concepts", "post.py")
DATA_DIR = os.path.join(ROOT, "gardens", "data")
OUT_DIR = os.path.normpath("C:/code/darkdeco/screenshots/gardens/_work/game/views")
CONCEPT_DIR = os.path.normpath("C:/code/darkdeco/screenshots/gardens/_work")
PRESETS = ("compact", "mid", "broad")
VIEWS = ("front", "hero", "place", "place_alt", "corner_sw", "foot_up", "top", "street_s4", "street_city", "roof_sw")
CONCEPT_VIEWS = ("front", "hero", "place", "place_alt")
# the painter's files for the cameras that have one ({preset} filled in); the place pictures were
# painted for mid only
PAINTINGS = {"front": "spiral2_front_{preset}.png", "hero": "spiral2_hero_{preset}.png",
             "place": "spiral2_place_cand1.png", "place_alt": "spiral2_place_cand2.png"}
MARGIN = 0.06          # fitted views: free border, as a share of the frame
FIT_FAR = 20000.0      # fitted views: farthest distance tried (m)
SIGHT_CLEAR = 5.0      # street_city: the sight line to the sign's foot passes this far above every crest (m)
CITY_BELOW = 10.0      # street_city: the frame reaches this many degrees below the lowest hall's floor edge
CITY_ABOVE = 4.0       # ... and this many above the sign's top
ROOF_EAST = 40.0       # roof_sw: the city roof stands this far east of the corner block's outer wall ...
ROOF_SOUTH = 120.0     # ... this far south of the street's outer edge ...
ROOF_EYE = 24.0        # ... with the eye this high above the street (the concept painter's close view)
ROOF_FIN_U = 0.94      # roof_sw: the lowest hall's east fin lands at this share of the frame width
ROOF_EDGE_V = 0.80     # ... and the street's outer edge below the camera at this share of its height


# -------------------------------------------------------------------------------------------
# the game's lens, read from the game's own files (no hand copies)

def gd_consts(path, names):
    """The numeric `const NAME := value` lines of a GDScript file, for the names asked."""
    out = {}
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        for line in f:
            m = re.match(r"\s*const\s+([A-Z_][A-Z0-9_]*)\s*(?::\s*\w+\s*)?:?=\s*(-?[0-9.]+)\b", line)
            if m and m.group(1) in names:
                out[m.group(1)] = float(m.group(2))
    missing = [n for n in names if n not in out]
    if missing:
        sys.exit("views.py: %s has no constant %s" % (path, ", ".join(missing)))
    return out


L = {}
L.update(gd_consts("scripts/builder.gd", ("W", "H", "F", "U0", "V0")))
L.update(gd_consts("gardens/actors/shots.gd", ("START_FRAMES", "SETTLE_FRAMES")))
L.update(gd_consts("openworld/fly_cam.gd", ("LENS_MAX", "FREE_FOV")))
L.update(gd_consts("openworld/plan.gd", ("EYE",)))
W, H, F, U0, V0 = L["W"], L["H"], L["F"], L["U0"], L["V0"]
VH_MIN, VH_MAX = V0 - L["LENS_MAX"] * H, V0 + L["LENS_MAX"] * H   # horizon rows the shift reaches
F_FREE = (H * 0.5) / math.tan(math.radians(L["FREE_FOV"] * 0.5))   # free lens, px (vertical fov)


def fwd_of(yaw):
    a = math.radians(yaw)
    return (math.sin(a), 0.0, -math.cos(a))


def right_of(yaw):
    a = math.radians(yaw)
    return (math.cos(a), 0.0, math.sin(a))


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def pitch_for_row(vh):
    """--pose pitch (degrees down) that puts the horizon on row vh in the style lens
    (fly_cam: lens_shift = tan(pitch) F / H, horizon row = V0 + lens_shift H)."""
    return math.degrees(math.atan((V0 - vh) / F))


def style_project(pos, yaw, vh, p):
    """Game style lens: (u, v, depth) of point p; the camera never pitches."""
    r = sub(p, pos)
    d = dot(r, fwd_of(yaw))
    if d <= 0.5:
        return None
    return (U0 + F * dot(r, right_of(yaw)) / d, vh - F * r[1] / d, d)


def free_basis(yaw, pitch):
    """Free lens: forward, right, up for yaw (deg right of north) and pitch (deg down)."""
    a, q = math.radians(yaw), math.radians(pitch)
    fwd = (math.sin(a) * math.cos(q), -math.sin(q), -math.cos(a) * math.cos(q))
    right = right_of(yaw)
    up = (math.sin(a) * math.sin(q), math.cos(q), -math.cos(a) * math.sin(q))
    return fwd, right, up


def free_project(pos, yaw, pitch, p):
    fwd, right, up = free_basis(yaw, pitch)
    r = sub(p, pos)
    d = dot(r, fwd)
    if d <= 0.5:
        return None
    return (W * 0.5 + F_FREE * dot(r, right) / d, H * 0.5 - F_FREE * dot(r, up) / d, d)


# -------------------------------------------------------------------------------------------
# the plan data

def load_plan(preset):
    path = os.path.join(DATA_DIR, "plan_%s.json" % preset)
    if not os.path.exists(path):
        sys.exit("views.py: %s is missing (python gardens/tools/export_plan.py --preset all --verify)" % path)
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def face_vecs(d, face):
    """(walk, normal) plan vectors (x, z) of a face: a plan point is a * walk + r * normal."""
    ff = d.get("face_frame", {})
    return tuple(ff.get("walk", {}).get(face, (0, 0))), tuple(ff.get("normal", {}).get(face, (0, 0)))


def face_point(d, face, a, r, y):
    w, n = face_vecs(d, face)
    return (a * w[0] + r * n[0], y, a * w[1] + r * n[1])


def face_ar(d, face, x, z):
    ff = d.get("face_frame", {})
    ax, rx = ff["a_of_xz"][face], ff["r_of_xz"][face]
    return ax[0] * x + ax[1] * z, rx[0] * x + rx[1] * z


def rect_corners(rect, y):
    x0, x1, z0, z1 = rect
    return [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]


def level0(d):
    """L2: the ring and the plinth top (levels.lv[0])."""
    lv = d.get("levels", {}).get("lv") or [d.get("plinth", {}).get("y1", 80.0)]
    return float(lv[0])


def top_y(d):
    """The highest drawn height the data names: crown temple roof, sign tops, tower tops."""
    ys = [float(d.get("levels", {}).get("lv", [0.0])[-1])]
    t = d.get("crown", {}).get("temple", {})
    if "y1" in t:
        ys.append(float(t["y1"]))
    for s in d.get("signs", []):
        if isinstance(s, dict):
            ys += [float(s[k]) for k in ("top_y",) if s.get(k) is not None]
            if isinstance(s.get("y"), list) and s["y"]:
                ys.append(float(max(s["y"])))
    for t in d.get("towers", []):
        if t.get("top") is not None:
            ys.append(float(t["top"]))
    return max(ys)


def bound_points(d):
    """Points that must stay in a whole-mountain frame: the plinth at L2, the summit rect and the
    crown at the top, the towers from L2 to their tops."""
    fp = d.get("footprint", {})
    y0, y1 = level0(d), top_y(d)
    pts = rect_corners(fp.get("plinth_L2") or d["plinth"]["top"], y0)
    summit = fp.get("summit_L8") or d.get("crown", {}).get("summit_rect")
    if summit:
        pts += rect_corners(summit, y1)
    for t in d.get("towers", []):
        if t.get("rect") and t.get("top") is not None:
            pts += rect_corners(t["rect"], y0) + rect_corners(t["rect"], float(t["top"]))
    return pts


def lowest_hall(d):
    halls = [h for h in d.get("halls", []) if isinstance(h, dict) and "y0" in h]
    return min(halls, key=lambda h: float(h["y0"])) if halls else None


# -------------------------------------------------------------------------------------------
# fitting

def bisect(fn, lo, hi, n=60):
    """Smallest x in [lo, hi] with fn(x) true, fn monotone (false then true). hi if never."""
    if fn(lo):
        return lo
    for _ in range(n):
        mid = 0.5 * (lo + hi)
        if fn(mid):
            hi = mid
        else:
            lo = mid
    return hi


def fit_style(pts, yaw, target, cam_y):
    """Style lens from yaw at height cam_y: the nearest camera (slid sideways and lens-shifted) that
    holds every point inside the frame with MARGIN. -> (pos, vh)."""
    fwd, right = fwd_of(yaw), right_of(yaw)
    tx, tz = target

    def solve(dist):
        base = (tx - fwd[0] * dist, cam_y, tz - fwd[2] * dist)
        rel = [(dot(sub(p, base), right), dot(sub(p, base), fwd), p[1] - cam_y) for p in pts]
        if min(r[1] for r in rel) <= 1.0:
            return None

        def u_centre(s):
            us = [U0 + F * (xr - s) / dd for xr, dd, _ in rel]
            return 0.5 * (min(us) + max(us))
        lo, hi = -5.0 * dist - 5000.0, 5.0 * dist + 5000.0
        for _ in range(80):       # u_centre falls as s grows
            s = 0.5 * (lo + hi)
            if u_centre(s) > W * 0.5:
                lo = s
            else:
                hi = s
        s = 0.5 * (lo + hi)
        us = [U0 + F * (xr - s) / dd for xr, dd, _ in rel]
        ts = [F * yr / dd for _, dd, yr in rel]
        vh = min(max(H * 0.5 + 0.5 * (max(ts) + min(ts)), VH_MIN), VH_MAX)
        vs = [vh - t for t in ts]
        fits = min(us) >= W * MARGIN and max(us) <= W * (1 - MARGIN) \
            and min(vs) >= H * MARGIN and max(vs) <= H * (1 - MARGIN)
        pos = (base[0] + right[0] * s, cam_y, base[2] + right[2] * s)
        return pos, vh, fits

    dist = bisect(lambda x: (solve(x) or (None, None, False))[2], 1.0, FIT_FAR)
    pos, vh, fits = solve(dist)
    return pos, vh, fits


def fit_free(pts, yaw, pitch, target):
    """Free lens at yaw / pitch looking at target: the nearest distance holding every point."""
    fwd, _, _ = free_basis(yaw, pitch)

    def ok(dist):
        pos = (target[0] - fwd[0] * dist, target[1] - fwd[1] * dist, target[2] - fwd[2] * dist)
        for p in pts:
            q = free_project(pos, yaw, pitch, p)
            if q is None or not (W * MARGIN <= q[0] <= W * (1 - MARGIN) and H * MARGIN <= q[1] <= H * (1 - MARGIN)):
                return False
        return True
    dist = bisect(ok, 1.0, FIT_FAR)
    return (target[0] - fwd[0] * dist, target[1] - fwd[1] * dist, target[2] - fwd[2] * dist), ok(dist)


# -------------------------------------------------------------------------------------------
# concept cameras

def concept_frame(cam):
    """(width, height) of the painter's frame, then everything scaled to the game's 941 rows."""
    fr = cam.get("frame") or [W, H]
    return float(fr[0]), float(fr[1])


def concept_convert(cam):
    """The game pose closest to a concept camera. -> dict with pose, the turn, the dolly, and the
    pieces needed for --match."""
    wc, hc = concept_frame(cam)
    k = H / hc                                 # concept px -> game px
    fc = float(cam["f"]) * k
    u0c = float(cam.get("u0", wc * 0.5)) * k
    v0c = float(cam.get("v0", hc * 0.5)) * k
    wc *= k
    yaw_c = float(cam.get("yaw_deg", cam.get("yaw", 0.0)))
    pos = tuple(float(v) for v in cam["pos"])
    notes = []
    # focal length: move along the concept's view axis so the plinth centre keeps its size
    fwd = fwd_of(yaw_c)
    ref = dot(sub((0.0, pos[1], 0.0), pos), fwd)
    if ref < 50.0:
        ref = 1000.0
        notes.append("the plinth centre is not ahead of this camera: focal length matched at 1000 m")
    dolly = ref * (F / fc - 1.0)
    pos_g = (pos[0] - fwd[0] * dolly, pos[1], pos[2] - fwd[2] * dolly)
    if abs(dolly) > 0.01:
        notes.append("f %.0f px is not the game's %.0f: camera moved %.1f m %s along its view axis "
                     "(sizes match at the plinth centre, %.0f m ahead)"
                     % (fc, F, abs(dolly), "back" if dolly > 0 else "forward", ref))
    # principal point: turn so both frames are centred on the same field (the dolly makes f = F)
    phi_c = 0.5 * (math.degrees(math.atan((wc - u0c) / F)) - math.degrees(math.atan(u0c / F)))
    phi_g = 0.5 * (math.degrees(math.atan((W - U0) / F)) - math.degrees(math.atan(U0 / F)))
    yaw_g = yaw_c + phi_c - phi_g
    # horizon row -> lens shift
    vh = v0c
    if not (VH_MIN <= vh <= VH_MAX):
        notes.append("horizon row %.0f is past the lens shift's reach: clamped" % vh)
        vh = min(max(vh, VH_MIN), VH_MAX)
    conv = {"pos": pos_g, "yaw": yaw_g, "vh": vh, "yaw_c": yaw_c, "u0c": u0c, "wc": wc,
            "turn": yaw_g - yaw_c, "dolly": dolly}
    out_share = uncovered_share(conv)
    notes.append("turned %.2f deg (game principal point %.0f px, painting's %.0f px); about %.1f %% of the "
                 "painting's frame lies outside the game frame" % (yaw_g - yaw_c, U0, u0c, 100.0 * out_share))
    return {"pose": (pos_g[0], pos_g[1], pos_g[2], yaw_g, pitch_for_row(vh)), "free": False,
            "notes": notes, "conv": conv}


def c2g(conv, u, v):
    """Painting pixel (u, v) -> game pixel, for a pure turn about the eye (f = F after the dolly)."""
    dl = math.radians(conv["turn"])
    xc = (u - conv["u0c"]) / F
    yc = (conv["vh"] - v) / F
    zg = xc * math.sin(dl) + math.cos(dl)
    xg = xc * math.cos(dl) - math.sin(dl)
    return U0 + F * xg / zg, conv["vh"] - F * yc / zg


def uncovered_share(conv, nu=84, nv=48):
    out = 0
    for i in range(nu):
        for j in range(nv):
            ug, vg = c2g(conv, (i + 0.5) * conv["wc"] / nu, (j + 0.5) * H / nv)
            out += 0 if (0 <= ug <= W and 0 <= vg <= H) else 1
    return out / float(nu * nv)


def match_image(path, conv, out):
    """Warp the game frame onto the painting's image plane (exact for a pure turn)."""
    import numpy as np
    from PIL import Image
    src = [(0.0, 0.0), (conv["wc"], 0.0), (conv["wc"], H), (0.0, H)]
    dst = [c2g(conv, u, v) for u, v in src]
    a, b = [], []
    for (u, v), (x, y) in zip(src, dst):       # output (painting) px -> input (game) px
        a.append([u, v, 1, 0, 0, 0, -u * x, -v * x]); b.append(x)
        a.append([0, 0, 0, u, v, 1, -u * y, -v * y]); b.append(y)
    coef = np.linalg.solve(np.array(a, float), np.array(b, float))
    img = Image.open(path).convert("RGB")
    size = (int(round(conv["wc"])), int(round(H)))
    img.transform(size, Image.PERSPECTIVE, tuple(coef), Image.BICUBIC, fillcolor=(40, 40, 40)).save(out)
    return out


# -------------------------------------------------------------------------------------------
# the views

def views(d):
    """{name: {"pose": (x, y, z, yaw deg right of north, pitch deg down), "free": bool, "label",
    "notes"}} for every view the data can give; a view whose data is missing is left out with a
    note in "missing"."""
    out, missing = {}, {}
    cams = d.get("cameras", {})
    labels = {
        "front": "the painter's front camera: a city roof south of the foot, almost head-on",
        "hero": "the painter's hero camera: a city roof south-south-west, 30 deg off the axis",
        "place": "the painter's place camera: south-east, over the lap-2 street, toward hall A",
        "place_alt": "the painter's second place camera: south-west, along the lap-2 street",
    }
    for name in CONCEPT_VIEWS:
        c = cams.get(name)
        if isinstance(c, dict) and "pos" in c and "f" in c:
            v = concept_convert(c)
            v["label"] = labels[name]
            out[name] = v
        else:
            missing[name] = "no camera %s under \"cameras\"" % name

    y0, y1 = level0(d), top_y(d)
    pts = bound_points(d)
    eye = L["EYE"]

    # corner_sw: from the south-west at half height, the whole mountain fitted
    pos, vh, fits = fit_style(pts, 45.0, (0.0, 0.0), 0.5 * (y0 + y1))
    out["corner_sw"] = {"pose": (pos[0], pos[1], pos[2], 45.0, pitch_for_row(vh)), "free": False,
                        "label": "three-quarter view from the south-west, the whole mountain",
                        "notes": [] if fits else ["does not fit with the lens shift's reach"]}

    # top: free lens from the south-south-west, looking down, the whole footprint fitted
    fp = d.get("footprint", {})
    foot = fp.get("plinth_foot") or d["plinth"]["foot"]
    top_pts = pts + rect_corners(foot, y0)
    tgt = (0.5 * (foot[0] + foot[1]), 0.5 * (y0 + y1), 0.5 * (foot[2] + foot[3]))
    pos, fits = fit_free(top_pts, 20.0, 55.0, tgt)
    out["top"] = {"pose": (pos[0], pos[1], pos[2], 20.0, 55.0), "free": True,
                  "label": "from above, south-south-west, looking 55 deg down (free lens)",
                  "notes": [] if fits else ["does not fit at %.0f m" % FIT_FAR]}

    # foot_up: the city edge at L2 on the axis of the lowest hall, looking north and up as far as
    # the lens shift reaches toward the crown
    hall = lowest_hall(d)
    ax = 0.5 * (hall["x"][0] + hall["x"][1]) if hall and isinstance(hall.get("x"), list) else 0.0
    edge = d.get("site", {}).get("city_edge_local_z")
    if edge is None:
        edge = float(foot[3]) + 30.0
    cam = (ax, y0 + eye, float(edge))
    crown_z = float(d.get("crown", {}).get("temple_front", 0.0))
    depth = max(cam[2] - crown_z, 1.0)
    want = H * MARGIN + F * (y1 - cam[1]) / depth
    vh = min(max(want, V0), VH_MAX)
    out["foot_up"] = {"pose": (cam[0], cam[1], cam[2], 0.0, pitch_for_row(vh)), "free": False,
                      "label": "from the city edge at L2 on the axis, looking up the city face",
                      "notes": [] if vh >= want - 0.5 else
                      ["the crown (%.0f deg up) is above the lens shift's reach; top row %.0f deg up"
                       % (math.degrees(math.atan2(y1 - cam[1], depth)), math.degrees(math.atan(vh / F)))]}

    # street_s4: the walker's eye on the street the lowest hall stands on, at the far end of the
    # longer level run beside the hall, looking along the street toward the hall's front
    strip = None
    if hall:
        strip = next((s for s in d.get("strips", []) if s.get("id") == hall.get("strip")), None)
    if strip and hall:
        face = strip["face"]
        a_lo, a_hi = float(strip.get("a_level", strip["a"][0])), float(strip["a"][1])
        ends = sorted(face_ar(d, face, float(x), float(hall["z_front"])) for x in hall["x"])
        ha = [e[0] for e in ends]
        before, after = ha[0] - a_lo, a_hi - ha[1]
        stand_off = 8.0                       # m in from the end of the level run
        a_cam = a_lo + stand_off if before >= after else a_hi - stand_off
        p = d.get("params", {})
        r_in, r_out = float(strip["r"][0]), float(strip["r"][1])
        r_cam = 0.5 * (r_in + float(p.get("arcade", 0.0)) + r_out - float(p.get("edge_planter", 0.0)))
        cam = face_point(d, face, a_cam, r_cam, float(strip["y"]) + eye)
        hx = 0.5 * (hall["x"][0] + hall["x"][1])
        tgt = (hx, float(hall["z_front"]))
        yaw_t = math.degrees(math.atan2(tgt[0] - cam[0], -(tgt[1] - cam[2])))
        yaw = yaw_t - math.degrees(math.atan((W * 0.5 - U0) / F))   # the hall at the frame's middle
        near_a, near_r = ends[0] if before >= after else ends[1]   # the hall front's nearer end
        near = face_point(d, face, near_a, near_r, 0.0)
        dep = max(math.hypot(near[0] - cam[0], near[2] - cam[2]), 1.0)
        hall_top = float(hall.get("gable", {}).get("crest_y", hall.get("y1", strip["y"])))
        want = H * MARGIN + F * (hall_top - cam[1]) / dep
        vh = min(max(want, V0), H * 0.8)       # keep the street floor in the frame
        notes = ["standing on %s at a %.1f, r %.2f; hall %s front %.0f m ahead" % (strip["id"], a_cam, r_cam,
                                                                                   hall.get("id"), dep)]
        if vh < want - 0.5:
            notes.append("hall %s's crest is above the frame (the street floor kept in view)" % hall.get("id"))
        out["street_s4"] = {"pose": (cam[0], cam[1], cam[2], yaw, pitch_for_row(vh)), "free": False,
                            "label": "walker's eye on %s, looking along it toward hall %s"
                            % (strip["id"], hall.get("id")), "notes": notes}
    else:
        missing["street_s4"] = "no hall with a strip in the data"

    # street_city: on the axis (x of the lowest hall), at L2 + eye, south of the foot; the nearest z from
    # which the line to the sign's foot clears every hall crest and every city-face street edge in front
    sg = next((s for s in d.get("signs", []) if isinstance(s, dict) and isinstance(s.get("lines"), list)
               and s.get("lines") and s.get("z") is not None), None)
    strips_s = [s for s in d.get("strips", []) if hall and s.get("face") == next(
        (t["face"] for t in d.get("strips", []) if t.get("id") == hall.get("strip")), None)]
    if sg and hall:
        ys = [float(v) for ln in sg["lines"] if isinstance(ln.get("y"), list) for v in ln["y"]]
        zs, y_foot, y_top = float(sg["z"]), min(ys), max(ys)
        crests = [(float(h["z_front"]), float(h.get("gable", {}).get("crest_y", h.get("y1", 0.0))))
                  for h in d.get("halls", []) if isinstance(h, dict) and "z_front" in h]
        crests += [(float(s["r"][1]), float(s["y"])) for s in strips_s]
        crests = [(z, y) for z, y in crests if z > zs + 1.0]
        cy = y0 + eye
        slope = min((y_foot - (y + SIGHT_CLEAR)) / (z - zs) for z, y in crests) if crests else 1.0
        z_cam = max(float(foot[3]), zs + (y_foot - cy) / max(slope, 1e-3))
        cam = (ax, cy, z_cam)
        up_lo = math.degrees(math.atan2(float(hall["y0"]) - cy, z_cam - float(hall["z_front"]))) - CITY_BELOW
        up_hi = math.degrees(math.atan2(y_top - cy, z_cam - zs)) + CITY_ABOVE
        pitch = -0.5 * (up_lo + up_hi)                  # degrees down: negative looks up
        fits = up_hi - up_lo <= L["FREE_FOV"]
        out["street_city"] = {"pose": (cam[0], cam[1], cam[2], 0.0, pitch), "free": True,
                              "label": "walker's eye on a city street south of the foot, looking up: the hall "
                                       "fronts and the sign",
                              "notes": ["standing %.0f m south of the plinth foot at L2; the sign's foot %.0f deg up"
                                        % (z_cam - float(foot[3]), math.degrees(math.atan2(y_foot - cy, z_cam - zs)))]
                              + ([] if fits else ["the halls and the sign do not fit the free lens' %.0f deg"
                                                  % L["FREE_FOV"]])}
    else:
        missing["street_city"] = "no sign with lines or no hall in the data"

    # roof_sw: the concept painter's close view (spiral2_place.png): a city roof terrace ROOF_EAST m east
    # of the outer wall of the corner block at the west end of the lowest hall's street (the block of
    # the flight that climbs from that street), ROOF_SOUTH m south of the street's outer edge, the eye
    # ROOF_EYE m above the street; turned so the hall's east fin lands at ROOF_FIN_U of the frame width
    cf = next((c for c in d.get("corner_flights", []) if strip and c.get("from") == strip.get("id")), None)
    fins = [s for s in d.get("solids", []) if hall and str(s.get("id", "")).startswith("FIN_" + str(hall.get("id")))
            and isinstance(s.get("rect"), list)]
    if strip and hall and cf and fins:
        wall = face_point(d, cf["face"], float(cf["a"][0]), float(cf["r_out"]), 0.0)
        edge = face_point(d, strip["face"], 0.0, float(strip["r"][1]) + ROOF_SOUTH, 0.0)
        cam = (wall[0] + ROOF_EAST, float(strip["y"]) + ROOF_EYE, edge[2])
        fr = max(fins, key=lambda s: float(s["rect"][1]))["rect"]
        fin = (float(fr[1]), float(hall["y0"]), float(fr[3]))
        u_want = ROOF_FIN_U * W
        yaw = bisect(lambda y: (style_project(cam, y, V0, fin) or (W * 9, 0, 0))[0] <= u_want, -80.0, 80.0)
        near = face_point(d, strip["face"], 0.0, float(strip["r"][1]), float(strip["y"]))
        dep = max(abs(cam[2] - near[2]), 1.0)
        vh = min(max(ROOF_EDGE_V * H + F * (float(strip["y"]) - cam[1]) / dep, VH_MIN), VH_MAX)
        out["roof_sw"] = {"pose": (cam[0], cam[1], cam[2], yaw, pitch_for_row(vh)), "free": False,
                          "label": "the concept painter's close view: a city roof south-west of %s, hall %s's east fin at the right"
                                   % (strip["id"], hall.get("id")),
                          "notes": ["%.0f m east of corner block %s's outer wall, %.0f m south of %s's edge, eye %.0f m over it"
                                    % (ROOF_EAST, cf.get("k"), ROOF_SOUTH, strip["id"], ROOF_EYE)]}
    else:
        missing["roof_sw"] = "no corner flight from the lowest hall's street or no fins in the data"
    return out, missing


def to_world(d, pose):
    """Model coordinates -> the open world's (site.world_centre: world x = x + c.x, Godot z = z - c.d)."""
    c = d.get("site", {}).get("world_centre", {})
    return (pose[0] + float(c.get("x", 0.0)), pose[1], pose[2] - float(c.get("d", 0.0)), pose[3], pose[4])


# -------------------------------------------------------------------------------------------
# logs

ERR_RE = re.compile(r"ERROR|Parse Error|WARNING|\[gardens\] warning")
BUDGETS = [
    # (row, budget, unit, regex on one log line, how the value is read)
    ("plan load", 50.0, "ms", re.compile(r"\[gardens\] plan \w+ loaded in (\d+) ms"), None),
    ("shell, including tone", 150.0, "ms", re.compile(r"\[world\] built region shell\s.*\((\d+) ms\)"), None),
    ("nav", 50.0, "ms", re.compile(r"\[world\] built region nav\s.*\((\d+) ms\)"), None),
    ("collision copy (with Gardens, not a difference)", 50.0, "ms",
     re.compile(r"\[speeder collision\] .*?(\d+) ms"), None),
    ("worker, one FULL piece (max)", 40.0, "ms", re.compile(r"\[gardens\] piece \S+ pass \S+:.*worker ([\d.]+) ms"), None),
    ("detail vertices resident", 2.0e6, "verts", re.compile(r"\[gardens\] detail:.*?([\d,]+) verts"), None),
    ("plant instances built", 120000.0, "plants", re.compile(r"\[gardens\] detail:.*?([\d,]+) plants"), None),
    ("actor main-thread time per frame", 4.0, "ms", re.compile(r"\[gardens\] detail:.*actor frame max ([\d.]+) ms"), None),
    ("detail video memory", 160.0, "MB", re.compile(r"\[gardens\] detail:.*MB ([\d.]+)"), None),
]
START_BUDGET = 320.0
ACTOR_BUDGET = 20.0
BUILT_RE = re.compile(r"\[buildings\] gardens built in (\d+) ms \(([^)]*)\).*?:\s*(\{.*\})")


def parse_log(log):
    """What a render's log says: errors and warnings, the lines to show, and the budget values."""
    lines = log.splitlines()
    bad = [l.strip() for l in lines if ERR_RE.search(l) and not l.startswith("render.py:")]
    show = [l.strip() for l in lines if l.startswith("[gardens] plan") or l.startswith("[world] built region")
            or l.startswith("[buildings] gardens") or l.startswith("[speeder collision]")
            or l.startswith("SHOT_SAVED")]
    vals = {}
    for row, _, _, rx, _ in BUDGETS:
        for l in lines:
            m = rx.search(l)
            if m:
                v = float(m.group(1).replace(",", ""))
                vals[row] = max(vals.get(row, v), v)
    for l in lines:
        m = BUILT_RE.search(l)
        if m and m.group(2) == "start":
            reg = {k: int(v) for k, v in re.findall(r"\"?(\w+)\"?\s*:\s*(\d+)", m.group(3))}
            regions = sum(reg.values())
            vals["actor setup (built minus regions)"] = float(int(m.group(1)) - regions)
            vals["[buildings] gardens built"] = float(m.group(1))
            if "shell" in reg:
                vals["open world: shell region (plan parse inside)"] = float(reg["shell"])
                if "plan load" in vals:
                    vals["open world: shell region minus plan load"] = float(reg["shell"]) - vals["plan load"]
            if "nav" in reg:
                vals["open world: nav region"] = float(reg["nav"])
    if "[buildings] gardens built" not in vals:
        parts = [vals.get(r) for r in ("plan load", "shell, including tone", "nav")]
        if parts[1] is not None:          # only once the shell region exists
            vals["start total (stand-alone: plan + shell + nav)"] = sum(p or 0.0 for p in parts)
    return bad, show, vals


def budget_lines(all_vals):
    rows = [(r, b, u) for r, b, u, _, _ in BUDGETS] + [
        ("open world: shell region (plan parse inside)", 150.0, "ms"),
        ("open world: shell region minus plan load", 150.0, "ms"),
        ("open world: nav region", 50.0, "ms"),
        ("actor setup (built minus regions)", ACTOR_BUDGET, "ms"),
        ("[buildings] gardens built", START_BUDGET, "ms"),
        ("start total (stand-alone: plan + shell + nav)", START_BUDGET, "ms")]
    out = []
    for row, budget, unit in rows:
        seen = [v[row] for v in all_vals if row in v]
        if not seen:
            continue
        hi = max(seen)
        out.append("budget %-48s %10.0f %s (min %.0f over %d logs) against %.0f: %s"
                   % (row, hi, unit, min(seen), len(seen), budget, "ok" if hi <= budget else "OVER"))
    return out


def magenta(path):
    import numpy as np
    from PIL import Image
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(int)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return int(((r > 200) & (g < 70) & (b > 200)).sum())


# -------------------------------------------------------------------------------------------
# render

def pose_arg(pose):
    return "--pose=%s" % ",".join("%.4f" % v for v in pose)


def render(out, view, a, extra, d):
    """One frame through gardens/tools/render.py. -> (path or None, full log, exit code)."""
    if os.path.exists(out):
        os.remove(out)
    pose = view["pose"] if a.scene != "openworld" else to_world(d, view["pose"])
    game = [pose_arg(pose)] + (["--free"] if view["free"] else []) + extra
    cmd = [sys.executable, RENDER, out, "--scene", a.scene, "--timeout", str(a.timeout), "--verbose"] \
        + ["--extra=" + g for g in game]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    log = (p.stdout or "") + "\n" + (p.stderr or "")
    with open(os.path.splitext(out)[0] + ".log", "w", encoding="utf-8") as f:
        f.write(" ".join(cmd) + "\n\n" + log)
    return (out if os.path.exists(out) else None), log, p.returncode


RUN_MARGIN = 12          # frames past the last pose before scripts/main.gd saves its own shot and quits
SHOT_RE = re.compile(r"^\[gardens\] shot (\S+) saved (.+?) \d+x\d+\s*$")
SHOTS_RE = re.compile(r"^\[gardens\] shots: (\d+) saved")


def render_run(entries, start_out, scene, extra, timeout, cwd=None):
    """Many poses in ONE run of the game (gardens/actors/shots.gd, game argument --gardens-shots).
    entries: [{"name", "pose": (x, y, z, yaw, pitch) in the scene's coordinates, "free": bool, "out"}].
    The scene's own camera starts at the first entry's pose (so the run is set up exactly as a
    single render of that view: in the open world --pose also selects the inspection camera), and
    scripts/main.gd saves that start view as start_out once the actor is done.
    -> (paths {name: path or None}, full log, exit code, saved count from the log or None)."""
    base = os.path.splitext(start_out)[0]
    spec = base + "_shots.json"
    for e in entries:
        if os.path.exists(e["out"]):
            os.remove(e["out"])
    if os.path.exists(start_out):
        os.remove(start_out)
    with open(spec, "w", encoding="utf-8") as f:
        json.dump([{"name": e["name"], "pose": ",".join("%.4f" % v for v in e["pose"]), "free": bool(e["free"]),
                    "out": e["out"].replace("\\", "/")} for e in entries], f, indent=1)
    frames = int(L["START_FRAMES"] + len(entries) * (L["SETTLE_FRAMES"] + 1)) + RUN_MARGIN
    first = entries[0]
    game = [pose_arg(first["pose"])] + (["--free"] if first["free"] else []) \
        + ["--gardens-shots=" + spec.replace("\\", "/")] + extra
    # the run is longer than one render: 4 s more per pose on top of the single render's timeout
    cmd = [sys.executable, RENDER, start_out, "--scene", scene, "--frames", str(frames),
           "--timeout", str(int(timeout + 4 * len(entries))), "--verbose"] + ["--extra=" + g for g in game]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", cwd=cwd)
    log = (p.stdout or "") + "\n" + (p.stderr or "")
    with open(base + ".log", "w", encoding="utf-8") as f:
        f.write(" ".join(cmd) + "\n\n" + log)
    seen, saved = {}, None
    for l in log.splitlines():
        m = SHOT_RE.match(l.strip())
        if m:
            seen[m.group(1)] = os.path.normpath(m.group(2))
        m = SHOTS_RE.match(l.strip())
        if m:
            saved = int(m.group(1))
    paths = {}
    for e in entries:
        ok = e["name"] in seen and os.path.exists(e["out"])
        paths[e["name"]] = e["out"] if ok else None
    return paths, log, p.returncode, saved


def sheet(done, out, cols=2):
    from PIL import Image, ImageDraw, ImageFont
    try:
        font = ImageFont.truetype("arial.ttf", 16)
    except Exception:
        font = ImageFont.load_default()
    tw, th = 836, 470
    rows = (len(done) + cols - 1) // cols
    img = Image.new("RGB", (cols * tw, rows * (th + 26)), (14, 21, 27))
    draw = ImageDraw.Draw(img)
    for i, (name, path, label) in enumerate(done):
        x, y = (i % cols) * tw, (i // cols) * (th + 26)
        img.paste(Image.open(path).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y + 26))
        draw.text((x + 8, y + 4), "%s: %s" % (name, label), fill=(198, 207, 207), font=font)
    img.save(out)
    return out


def compare(painting, matched, out, label):
    from PIL import Image, ImageDraw, ImageFont
    try:
        font = ImageFont.truetype("arial.ttf", 16)
    except Exception:
        font = ImageFont.load_default()
    a, b = Image.open(painting).convert("RGB"), Image.open(matched).convert("RGB")
    tw, th = 836, 470
    img = Image.new("RGB", (2 * tw, th + 26), (14, 21, 27))
    img.paste(a.resize((tw, th), Image.LANCZOS), (0, 26))
    img.paste(b.resize((tw, th), Image.LANCZOS), (tw, 26))
    draw = ImageDraw.Draw(img)
    draw.text((8, 4), "concept painting: %s" % os.path.basename(painting), fill=(198, 207, 207), font=font)
    draw.text((tw + 8, 4), "game, matched to the painting's lens: %s" % label, fill=(198, 207, 207), font=font)
    img.save(out)
    return out


def main():
    ap = argparse.ArgumentParser(description="named views of THE GARDENS from the plan data")
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--scene", default="gardens", choices=("gardens", "openworld"))
    ap.add_argument("--preset", default="", choices=("",) + PRESETS)
    ap.add_argument("--railway", default="0", choices=("0", "1"))
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--verbose", action="store_true", help="print every log line of every render")
    ap.add_argument("--sheet", action="store_true")
    ap.add_argument("--match", action="store_true", help="concept views: also the frame warped onto the painting's lens")
    ap.add_argument("--compare", action="store_true", help="concept views: the painting beside the matched frame")
    ap.add_argument("--post", default="", help="caption: post the sheet (or the one frame) with post.py")
    ap.add_argument("--agent", default="views", help="WHO for post.py")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=600)
    ap.add_argument("--list", action="store_true", help="print the poses and exit")
    ap.add_argument("--separate", action="store_true", help="one render per view (the old form) instead of one run")
    a = ap.parse_args()

    # the preset and the railway: --extra wins over the flags, as the game reads the last one
    preset = a.preset or "mid"
    railway = a.railway
    for e in a.extra:
        if e.startswith("--gardens-preset="):
            preset = e.split("=", 1)[1]
        if e.startswith("--gardens-railway="):
            railway = e.split("=", 1)[1]
    if preset not in PRESETS:
        print("views.py: unknown preset %s, the game falls back to mid" % preset)
        preset = "mid"
    d = load_plan(preset)
    extra = ["--gardens-preset=" + preset, "--gardens-railway=" + railway] \
        + [e for e in a.extra if not e.startswith(("--gardens-preset=", "--gardens-railway="))] \
        + (["--inside-check"] if a.inside_check else [])

    vs, missing = views(d)
    only = [s for s in a.only.split(",") if s]
    for s in only:
        if s not in VIEWS:
            sys.exit("views.py: unknown view %s (views: %s)" % (s, ", ".join(VIEWS)))
    names = [n for n in VIEWS if not only or n in only]
    print("plan %s (export %s), railway %s, scene %s" % (preset, d.get("about", {}).get("export_time", "?"),
                                                         railway, a.scene))
    for n in names:
        if n in missing:
            print("%-10s MISSING: %s" % (n, missing[n]))
            continue
        v = vs[n]
        print("%-10s pose %s%s  %s" % (n, ",".join("%.2f" % x for x in v["pose"]), " --free" if v["free"] else "",
                                       v["label"]))
        for note in v["notes"]:
            print("           " + note)
    if a.list:
        return

    os.makedirs(OUT_DIR, exist_ok=True)
    tag = a.name + ("_inside" if a.inside_check else "")
    done, all_vals = [], []
    failed, errors, queue_full, total_magenta = 0, 0, False, 0
    todo = [n for n in names if n not in missing]
    failed += len(names) - len(todo)
    got = {}                        # view -> path, from the one run
    runs = 0                        # game runs whose logs went into the budget lines
    if len(todo) > 1 and not a.separate:
        start_out = os.path.join(OUT_DIR, "%s_run_start.png" % tag)
        entries = [{"name": n, "pose": vs[n]["pose"] if a.scene != "openworld" else to_world(d, vs[n]["pose"]),
                    "free": vs[n]["free"], "out": os.path.join(OUT_DIR, "%s_%s.png" % (tag, n))} for n in todo]
        print("\nmode: ONE run for %d views (gardens/actors/shots.gd, --gardens-shots); the scene's own camera "
              "starts at %s's pose" % (len(todo), todo[0]))
        got, log, code, saved = render_run(entries, start_out, a.scene, extra, a.timeout)
        bad, show, vals = parse_log(log)
        all_vals.append(vals)
        runs += 1
        errors += len(bad)
        queue_full = queue_full or code == 3
        print("\n== the run: exit %s, %s" % (code, "'shots: %d saved'" % saved if saved is not None
                                              else "NO 'shots: N saved' line"))
        print("   log: %s" % (os.path.splitext(start_out)[0] + ".log"))
        for l in (log.splitlines() if a.verbose else show + [l.strip() for l in log.splitlines()
                                                              if l.startswith("[gardens] shot")]):
            print("   " + l.strip())
        print("   errors and warnings: %d" % len(bad))
        for l in bad:
            print("     " + l)
        lost = [n for n in todo if not got.get(n)]
        if lost:
            print("   the one run FAILED for %s (%s): falling back to one render per view for those"
                  % (", ".join(lost), "no 'shots: N saved' line" if saved is None else "file or log line missing"))
    elif len(todo) > 1:
        print("\nmode: one render per view (--separate)")
    else:
        print("\nmode: one render (a single view)")
    for n in todo:
        v = vs[n]
        out = os.path.join(OUT_DIR, "%s_%s.png" % (tag, n))
        if got.get(n):
            path = got[n]
            print("\n== %s: ok, from the one run  (%s)" % (n, v["label"]))
        else:
            path, log, code = render(out, v, a, extra, d)
            bad, show, vals = parse_log(log)
            all_vals.append(vals)
            runs += 1
            errors += len(bad)
            queue_full = queue_full or code == 3
            print("\n== %s: %s  (%s)" % (n, "ok" if path else "FAILED (exit %s)" % code, v["label"]))
            print("   log: %s" % (os.path.splitext(out)[0] + ".log"))
            for l in (log.splitlines() if a.verbose else show):
                print("   " + l.strip())
            print("   errors and warnings: %d" % len(bad))
            for l in bad:
                print("     " + l)
        failed += 0 if path else 1
        if path and a.inside_check:
            m = magenta(path)
            total_magenta += m
            print("   inside check: %d magenta pixels %s" % (m, "(ok)" if m == 0 else "(OPEN SHELL OR BACK FACES)"))
        if path:
            done.append((n, path, v["label"]))
            if (a.match or a.compare) and "conv" in v:
                mp = match_image(path, v["conv"], os.path.join(OUT_DIR, "%s_%s_match.png" % (tag, n)))
                print("   matched to the painting's lens: %s" % mp)
                if a.compare and n in PAINTINGS:
                    pp = os.path.join(CONCEPT_DIR, PAINTINGS[n].format(preset=preset))
                    if os.path.exists(pp):
                        print("   compare: %s" % compare(pp, mp, os.path.join(OUT_DIR, "%s_%s_compare.png" % (tag, n)),
                                                         v["label"]))
                    else:
                        print("   compare: no painting %s" % pp)

    print("\n== summary (%s)" % tag)
    print("views rendered %d of %d in %d game run%s, errors and warnings %d" % (
        len(done), len(names), runs, "" if runs == 1 else "s", errors))
    print("(the budget lines below count game runs, not views: a run builds the Gardens once, so a "
          "one-run render gives one timing per row)")
    if a.inside_check:
        print("inside check total: %d magenta pixels" % total_magenta)
    for l in budget_lines(all_vals):
        print(l)

    post_img = None
    if done and (a.sheet or (a.post and len(done) > 1)):
        post_img = sheet(done, os.path.join(OUT_DIR, "%s_sheet.png" % tag))
        print("sheet: %s" % post_img)
    elif done:
        post_img = done[0][1]
    if a.post and post_img:
        subprocess.run([sys.executable, POST, post_img, a.agent, a.post])
    if queue_full:
        sys.exit(3)
    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main()
