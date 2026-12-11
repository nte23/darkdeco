#!/usr/bin/env python3
"""cleft_hero.py -- THE CLEFT (concept B), the far view from the city: the postcard of the whole ridge.

    python gardens/concepts/cleft_hero.py            full quality -> screenshots/gardens/_work/cleft_hero.png
    python gardens/concepts/cleft_hero.py --fast     ss=1 preview  -> screenshots/gardens/_work/clh_fast.png
    add --out NAME to write screenshots/gardens/_work/NAME.png instead

The solids come from cleft_model.build_massing (the single source of truth), through a small filter
that leaves out the parts this picture paints itself: the palm house glass (gable glass with bars and
palm silhouettes), the Temple Gate (darker, with door, fret relief and the sign), the high-line viaduct
(carried on to the camera's side of the canyon, with the streamliner) and the city bridge CB (left out:
from the city it only stacked on the halt and B4S, and the block E1 it lands on would hide the slit).
On top: the painted warm bounce up the gorge, veranda shop light on the east gorge wall, the terrace
fringes (beds, vines, palms, clustered uplights), shop clusters, a few tall lit windows, bollards on
the stair bands, the far city, the dark viewing roof and the near tower slab.
"""
import math
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
for _p in (os.path.join(ROOT, "tools"), HERE):
    if _p not in sys.path:
        sys.path.insert(0, _p)

import numpy as np                                     # noqa: E402
from layerkit import Kit, radial, mix                  # noqa: E402
from cam import Cam                                    # noqa: E402
import gk3d                                            # noqa: E402
from gk3d import (Scene, Mat, backdrop, CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, PARAPET, NEAR)  # noqa: E402
import gkflora as gf                                   # noqa: E402
import cleft_model as cm                               # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
M = cm.MODEL
LY = cm.LY
HX, HZ, GX = cm.HX, cm.HZ, cm.GX

CAM = dict(pos=(-100.0, 285.0, 920.0), yaw_deg=4.5, f=1000.0, u0=836.0, v0=390.0)
HAZE_W = 0.32

# a darker concrete for the gate bar (it must read as a dark bar against the sky)
GATE_MAT = CONCRETE_DARK.tinted("gate", 0.8)
# the east gorge wall (the camera looks along it): a darker, browner concrete, so the painted bounce
# reads as warm light on stone and not as pale peach on grey
GORGE_MAT = Mat("gorge", lit=("#2a2b2b", "#262524"), shade=("#1c2226", "#181d20"), top=("#323331", "#2d2e2d"),
                under="#15191b", slope="#2f2e2c")
# the high line: darker still, so its deck reads as a dark band in the haze and not as a pale ramp
HL_MAT = Mat("hl", lit=("#1a1f22", "#171c1f"), shade=("#111619", "#0f1417"), top=("#1d2224", "#1a1f21"),
             under="#0c1013", slope="#1d2224")
# the bridges, the halt and the lift balconies: dark bands across the slit
BRIDGE_MAT = Mat("bridge", lit=("#2b3032", "#25292b"), shade=("#1a2024", "#161b1f"), top=("#2e3133", "#292c2e"),
                 under="#121619", slope="#33373a")


# ---------------------------------------------------------------------------------------------
# camera frame helpers
# ---------------------------------------------------------------------------------------------
def cam_pt(cam, s, t, y):
    """world point s metres to the right of the camera axis, t metres ahead, at height y"""
    R, F = cam.right, cam.fwd
    return (cam.pos[0] + R[0] * s + F[0] * t, y, cam.pos[2] + R[2] * s + F[2] * t)


class Filter:
    """forwards Scene calls to sc, dropping those the predicate rejects (by name and args)"""

    def __init__(self, sc, drop, subst=None):
        self._sc, self._drop, self._subst = sc, drop, subst
        self.cam = sc.cam

    def __getattr__(self, k):
        f = getattr(self._sc, k)
        if not callable(f):
            return f

        def g(*a, **kw):
            if self._drop(k, kw.get("name"), a):
                return None
            if self._subst:
                a, kw = self._subst(k, kw.get("name"), a, kw)
            return f(*a, **kw)
        return g


def drop_rule(method, name, args):
    if name in ("vault", "gable", "gable_lune", "mullion", "viaduct", "viaduct_pier", "gate", "gate_door",
                "gate_relief", "bridge_CB", "halt_canopy", "lift_slot", "lift_cab"):
        return True
    if name == "parapet" and method == "box" and args and args[0] in (-36.0, -12.5):   # CB's parapets
        return True
    return False


# the painted bounce of the palm market on the east gorge wall, by world height: hottest at the glass,
# lantern-warm at the L2 market, fading to dark slate above L5 (the colours before the city haze)
WARM_Y = [(-150.0, "#121516"), (40.0, "#1c1b1a"), (84.0, "#5e432e"), (120.0, "#6e4b30"), (150.0, "#a8703e"),
          (190.0, "#a87240"), (228.0, "#86593a"), (262.0, "#5e4532"), (300.0, "#423830"), (340.0, "#2e2e2d"),
          (412.0, "#262a2c"), (500.0, "#24292b")]


def warm_y(y, k=1.0):
    for (y0, c0), (y1, c1) in zip(WARM_Y, WARM_Y[1:]):
        if y <= y1:
            c = mix(c0, c1, max(0.0, (y - y0) / (y1 - y0)))
            return gf.mul(c, k) if k != 1.0 else c
    return WARM_Y[-1][1]


_WMATS = {}


def warm_mat(ytop, yfoot, k=1.0):
    key = (round(ytop, 1), round(yfoot, 1), k)
    if key not in _WMATS:
        a, b = warm_y(ytop, k), warm_y(yfoot, k)
        _WMATS[key] = Mat("gorge%d" % len(_WMATS), lit=(a, b), shade=(a, b), top=(b, b), under=gf.mul(a, 0.55),
                          slope=a, foot_dark=1.0)
    return _WMATS[key]


STAIR_DARK = Mat("stair_dark", lit=("#38393a", "#333536"), shade=("#262d32", "#22292e"), top=("#3a3d3e", "#36393a"),
                 under="#161c20", slope="#36393a")
TIER_MAT = Mat("tier", lit=("#3c3b3b", "#343536"), shade=("#232b31", "#1d252b"), top=("#3c3f41", "#35393c"),
               under="#161c20", slope="#4a4846")
TIER_DARK = Mat("tier_d", lit=("#363636", "#2f3132"), shade=("#1f272d", "#1a2227"), top=("#36393b", "#303436"),
                under="#13191c", slope="#403f3f")
STAIR_RISERS = Mat("stair_risers", lit=("#3a3b3a", "#343534"), shade=("#283036", "#232a30"), top=("#3e3f3e", "#393a39"),
                   under="#161c20", slope="#383a3a")


def subst_rule(method, name, args, kw):
    """the east gorge wall, its recesses and floors take the painted bounce; bridges go dark; stair bands
    above the eye show their risers (dark), below it their treads (pale)"""
    if method == "quad" and name == "stairband" and len(args) > 1:
        args = (args[0], STAIR_DARK) + tuple(args[2:])
    if method == "tier" and len(args) > 4:
        args = tuple(args[:4]) + (TIER_DARK if args[4] is CONCRETE_DARK else TIER_MAT,) + tuple(args[5:])
    if method == "quad" and len(args) > 1 and name in ("gorge_wall_E", "recess_end", "recess_back", "recess_floor",
                                                        "recess_soffit", "recess_parapet"):
        pts = args[0]
        if name == "gorge_wall_E" or pts[0][0] > 0:
            ys = [p[1] for p in pts]
            k = {"recess_back": 0.8, "recess_end": 0.7, "recess_soffit": 0.9, "recess_parapet": 1.15}.get(name, 1.0)
            if name == "recess_floor":
                m = warm_mat(max(ys) + 2.0, max(ys) + 2.0, 0.55 if args[1] is gk3d.STAIR else 0.85)
            else:
                m = warm_mat(max(ys), min(ys), k)
            args = (args[0], m) + tuple(args[2:])
    if method == "box" and len(args) > 6 and name and (name.startswith("bridge_") or name.startswith("halt_")
                                                       or name.startswith("lift_balcony") or name == "parapet"):
        args = tuple(args[:6]) + (BRIDGE_MAT,) + tuple(args[7:])
    return args, kw


# ---------------------------------------------------------------------------------------------
# solids
# ---------------------------------------------------------------------------------------------
def palm_house_glass(sc):
    """the south gable of the twin vaults (the city sees it end-on) and the vault tops: glowing glass,
    brighter low; the north gable and the vault sides stay as the massing's slab geometry is dropped."""
    ph = M["palm_house"]
    y0, ys, rise = ph["y0"], ph["spring_y"], ph["crest_y"] - ph["spring_y"]
    NF = 10
    for v in ph["vaults"]:
        xc, r = v["xc"], v["half_width"]
        prof = [(xc - r * math.cos(math.pi * k / NF), ys + rise * math.sin(math.pi * k / NF)) for k in range(NF + 1)]
        # vault roof facets (seen as a glowing sliver from above the crest line)
        for (xa, ya), (xb, yb) in zip(prof, prof[1:]):
            t = 0.5 * (ya + yb - 2 * ys) / rise
            col = (mix("#8d6238", "#d8a25e", t), mix("#7a5430", "#c38a4c", t))
            sc.quad([(xa, ya, ph["z1"]), (xb, yb, ph["z1"]), (xb, yb, ph["z0"]), (xa, ya, ph["z0"])], col, kind="glow",
                    name="ph_roof")
        for zg in (ph["z1"], ph["z0"]):
            rect = [(xc - r, y0, zg), (xc + r, y0, zg), (xc + r, ys, zg), (xc - r, ys, zg)]
            sc.quad(rect, ("#b98048", "#f2b45e"), kind="glow", name="ph_gable")
            sc.quad([(x, y, zg) for x, y in prof], ("#9a6a3c", "#c48a4a"), kind="glow", name="ph_lune")


def gable_dress(kit, cam, rs):
    """the south gable glass: a few dark bars and palm silhouettes against the glow"""
    ph = M["palm_house"]
    zg = ph["z1"] + 0.15
    ys, rise, y0 = ph["spring_y"], ph["crest_y"] - ph["spring_y"], ph["y0"]
    dg = min(cam.depth((-40.0, y0, zg)), cam.depth((40.0, y0, zg))) - 0.1
    bar = gf.hz("#2a2520", dg, 0.6)
    for v in ph["vaults"]:
        xc, r = v["xc"], v["half_width"]
        arc = [(xc - r * math.cos(math.pi * k / 16), ys + rise * math.sin(math.pi * k / 16), zg) for k in range(17)]
        # palms inside, seen through the glass (dark crowns, a warm edge low)
        for i in range(2):
            x = xc + rs.uniform(-r * 0.6, r * 0.6)
            gf.palm(kit, cam, (x, y0 + 2.0, zg - 0.1), rs.uniform(24.0, 32.0), kind="feather" if i else "fan", lit=0.12,
                    seed=int(rs.randint(1 << 20)), z=dg - 0.01)
        gf.stroke3d(kit, cam, arc, 0.9, bar, min_px=1.2, z=dg - 0.03)
        for k in (-2, -1, 0, 1, 2):
            x = xc + k * r / 3.0
            yt = ys + rise * math.sqrt(max(0.0, 1 - (k / 3.0) ** 2))
            gf.stroke3d(kit, cam, [(x, y0, zg), (x, yt, zg)], 0.55, bar, min_px=1.0, z=dg - 0.03)
        for y in (y0 + 18.0, ys):
            gf.stroke3d(kit, cam, [(xc - r, y, zg), (xc + r, y, zg)], 0.55, bar, min_px=1.0, z=dg - 0.03)
    # the cast-iron spine between the vaults and the gable's plinth
    gf.stroke3d(kit, cam, [(0.0, y0, zg), (0.0, ys + 4, zg)], 1.6, bar, min_px=1.5, z=dg - 0.03)
    gf.stroke3d(kit, cam, [(-40.0, y0 + 1.0, zg), (40.0, y0 + 1.0, zg)], 2.0, gf.hz("#24292c", dg), min_px=1.5, z=dg - 0.04)


def gate(sc):
    g = M["temple"]
    x0, x1, z0, z1, y0, yt = g["x0"], g["x1"], g["z0"], g["z1"], g["y0"], g["parapet_top"]
    sc.box(x0, x1, y0, yt, z0, z1, GATE_MAT, name="gate_bar")
    zf = z1 + 0.05
    # the bronze door, a deep reveal round it
    sc.quad([(-5.0, y0, zf), (5.0, y0, zf), (5.0, y0 + 24.0, zf), (-5.0, y0 + 24.0, zf)], "#1a1f22", kind="wall",
            name="door_reveal", two_sided=False)
    sc.quad([(-3.0, y0, zf + 0.03), (3.0, y0, zf + 0.03), (3.0, y0 + 20.0, zf + 0.03), (-3.0, y0 + 20.0, zf + 0.03)],
            ("#d08c48", "#ffcf7a"), kind="glow", name="gate_door_lit")
    sc.wash((0.0, y0 + 3.0, z1 + 6.0), 26.0, 1.4)
    # one fret relief panel over the door
    fret(sc, 0.0, y0 + 37.0, zf, 20.0, 24.0)
    # a lit cornice line under the parapet
    sc.quad([(x0, yt - 3.2, zf + 0.02), (x1, yt - 3.2, zf + 0.02), (x1, yt - 2.4, zf + 0.02), (x0, yt - 2.4, zf + 0.02)],
            "#4a4642", kind="wall", name="gate_cornice", two_sided=False)


def fret(sc, xc, yc, z, w, h):
    """one stepped fret (xicalcoliuhqui) panel, scaled for 900 m: a dark field, a raised panel, the key"""
    dark, lip = "#22282b", "#56524e"
    t = w * 0.06
    x0, x1, y0, y1 = xc - w / 2, xc + w / 2, yc - h / 2, yc + h / 2

    def q(a, b, c, d_, col, off):
        sc.quad([(a, c, z + off), (b, c, z + off), (b, d_, z + off), (a, d_, z + off)], col, kind="wall",
                two_sided=False, name="fret")
    q(x0, x1, y0, y1, dark, 0.02)
    q(x0 + t, x1 - t, y0 + t, y1 - t, "#3b3d3e", 0.05)
    m = (y0 + y1) / 2
    k = w / 11.0
    bw = 0.9 * k
    q(x0 + t, xc - 0.3 * k, m - bw / 2, m + bw / 2, dark, 0.08)
    q(xc - 1.2 * k, xc - 0.3 * k, m - bw / 2, y1 - t - 1.6 * k, dark, 0.08)
    q(xc - 3.2 * k, xc - 0.3 * k, y1 - t - 2.5 * k, y1 - t - 1.6 * k, dark, 0.08)
    q(xc + 0.3 * k, x1 - t, m - bw / 2, m + bw / 2, dark, 0.08)
    q(xc + 0.3 * k, xc + 1.2 * k, y0 + t + 1.6 * k, m + bw / 2, dark, 0.08)
    q(xc + 0.3 * k, xc + 3.2 * k, y0 + t + 1.6 * k, y0 + t + 2.5 * k, dark, 0.08)
    q(x0 - 0.5, x1 + 0.5, y1, y1 + 0.9, lip, 0.12)


# block letters on a 3 x 5 grid (1 = stroke cell)
FONT = {
    "T": ["111", "010", "010", "010", "010"], "H": ["101", "101", "111", "101", "101"],
    "E": ["111", "100", "110", "100", "111"], "G": ["111", "100", "101", "101", "111"],
    "A": ["111", "101", "111", "101", "101"], "R": ["110", "101", "110", "101", "101"],
    "D": ["110", "101", "101", "101", "110"], "N": ["101", "111", "111", "111", "101"],
    "S": ["111", "100", "111", "001", "111"], " ": ["000", "000", "000", "000", "000"],
}


def sign(kit, cam, text, xc, yb, z, h, col=("#f3c27a", "#ffd88f")):
    """a lit sign of block letters on a south wall (z), centred at xc, baseline yb, letters h m tall"""
    cw = h / 5.0
    adv = cw * 4.0
    x = xc - adv * len(text) / 2 + cw * 0.5
    # sort in front of the whole wall (its left end is nearer the camera than the sign's centre)
    d = min(cam.depth((x - cw, yb, z)), cam.depth((x + adv * len(text), yb, z))) - 0.5
    # a soft warm halo behind the letters
    u0, v0, _ = cam.project((xc, yb + h / 2, z))
    kit.glow(u0, v0, d, cam.px(adv * len(text) * 0.55, d), "#e59949", 0.25, z=d - 0.2, sy=0.22)
    for ch in text:
        rows = FONT.get(ch, FONT[" "])
        for r, row in enumerate(rows):
            for c, bit in enumerate(row):
                if bit != "1":
                    continue
                xa, ya = x + c * cw, yb + (4 - r) * cw
                gf.quad3d(kit, cam, [(xa, ya, z), (xa + cw, ya, z), (xa + cw, ya + cw, z), (xa, ya + cw, z)],
                          col[0], z=d - 0.25, emissive=True)
        x += adv


VIA_R, VIA_ZC = 170.0, 330.0          # the high line leaves the mouth on x 0, then bends east into the city


def via_path(n_arc=12):
    """the rail's centre line from the halt to beyond the frame's right edge: straight south out of the
    mouth, a curve of 170 m radius turning east at z 330, then straight east (seen broadside: a thin band)"""
    pts = [(0.0, 144.0), (0.0, VIA_ZC)]
    for k in range(1, n_arc + 1):
        t = math.radians(90.0 * k / n_arc)
        pts.append((VIA_R - VIA_R * math.cos(t), VIA_ZC + VIA_R * math.sin(t)))
    pts.append((1100.0, VIA_ZC + VIA_R))
    return pts


def viaduct(sc):
    """the high line: a dark deck (BRIDGE_MAT on every face) with a low dark parapet, on piers"""
    yh = M["rail"]["y"]
    par = HL_MAT
    path = via_path()
    for (xa, za), (xb, zb) in zip(path, path[1:]):
        dx, dz = xb - xa, zb - za
        L = math.hypot(dx, dz)
        nx, nz = -dz / L * 5.0, dx / L * 5.0          # half width 5 m
        for (y0, y1, w, mat, nm) in ((yh - 6.0, yh, 1.0, HL_MAT, "hl_deck"), (yh, yh + 1.1, 1.08, par, "hl_par")):
            if abs(dz) < 1e-6 or abs(dx) < 1e-6:
                sc.box(min(xa, xb) - (5.0 * w if abs(dx) < 1e-6 else 0.0), max(xa, xb) + (5.0 * w if abs(dx) < 1e-6 else 0.0),
                       y0, y1, min(za, zb) - (5.0 * w if abs(dz) < 1e-6 else 0.0),
                       max(za, zb) + (5.0 * w if abs(dz) < 1e-6 else 0.0), mat, name=nm, skip="b" if nm == "hl_par" else "")
            else:
                # a curved segment: its camera-facing side and its top as quads
                a0 = (xa + nx * w, za + nz * w)
                a1 = (xb + nx * w, zb + nz * w)
                b0 = (xa - nx * w, za - nz * w)
                b1 = (xb - nx * w, zb - nz * w)
                side = a0 if a0[1] > b0[1] else b0
                side1 = a1 if a0[1] > b0[1] else b1
                sc.quad([(side[0], y0, side[1]), (side1[0], y0, side1[1]), (side1[0], y1, side1[1]), (side[0], y1, side[1])],
                        mat, kind="wall", name=nm)
                sc.quad([(a0[0], y1, a0[1]), (a1[0], y1, a1[1]), (b1[0], y1, b1[1]), (b0[0], y1, b0[1])], mat, kind="top",
                        name=nm + "_top")
    # piers every 60 m along the path, outside the mouth
    pm = CONCRETE_DARK.tinted("hl_pier", 0.85)
    s0 = 0.0
    for (xa, za), (xb, zb) in zip(path, path[1:]):
        L = math.hypot(xb - xa, zb - za)
        for sp in np.arange(math.ceil(s0 / 60.0) * 60.0, s0 + L, 60.0):
            t = (sp - s0) / L
            x, z = xa + (xb - xa) * t, za + (zb - za) * t
            if z > 290.0 and 430.0 < x < 900.0:
                sc.box(x - 3.0, x + 3.0, -150.0, yh - 6.0, z - 3.0, z + 3.0, pm, name="hl_pier")
        s0 += L
    # the halt canopy, dark, with a lit fascia strip under it
    sc.box(-16.0, 16.0, yh + 7.5, yh + 9.0, 96.0, 144.0, CONCRETE_DARK, name="halt_roof")
    sc.quad([(-16.0, yh + 6.0, 144.05), (16.0, yh + 6.0, 144.05), (16.0, yh + 7.5, 144.05), (-16.0, yh + 7.5, 144.05)],
            ("#b77d45", "#e9ad60"), kind="glow", name="halt_fascia")
    sc.wash((0.0, yh + 3.0, 120.0), 30.0, 1.3)


def train(kit, cam, z_nose=150.0, length=150.0):
    """the streamliner on the high line, heading north into the mouth (nose at z_nose)"""
    yh = M["rail"]["y"] + 1.0
    z0, z1 = z_nose, z_nose + length
    dark, roof = "#1c262c", "#46525a"
    # body: the camera sees its west side and its roof (eye above the rail)
    side = [(-2.2, yh, z1), (-2.2, yh, z0 + 6), (-2.2, yh + 4.2, z0 + 9), (-2.2, yh + 4.2, z1)]
    top = [(-2.2, yh + 4.2, z1), (-2.2, yh + 4.2, z0 + 9), (2.2, yh + 4.2, z0 + 9), (2.2, yh + 4.2, z1)]
    nose = [(-2.2, yh, z0 + 6), (2.2, yh, z0 + 6), (1.4, yh + 1.6, z0), (-1.4, yh + 1.6, z0)]
    d = cam.depth((0.0, yh, (z0 + z1) / 2))
    gf.quad3d(kit, cam, side, [(0, gf.hz(dark, d)), (2000, gf.hz(dark, d))], z=d - 7.0)
    gf.quad3d(kit, cam, top, gf.hz(roof, d), z=d - 7.1)
    gf.quad3d(kit, cam, nose, gf.hz("#2a3439", d), z=cam.depth((0, yh, z0)) - 6.5)
    # a band of lit windows along the side
    zz = z0 + 12.0
    while zz + 3.0 < z1 - 2.0:
        gf.quad3d(kit, cam, [(-2.25, yh + 1.7, zz + 2.6), (-2.25, yh + 1.7, zz), (-2.25, yh + 3.1, zz),
                             (-2.25, yh + 3.1, zz + 2.6)], gf.hz("#e2a45a", d, 0.4), z=d - 7.2, emissive=True)
        zz += 4.2
    u, v, dd = cam.project((0.0, yh + 1.2, z0 + 0.5))
    kit.lamp(u, v, dd, r_px=1.8, color="#e8c890", core="#fff2d0", halo=4.0, halo_alpha=0.5, spill=None, z=dd - 7.3)


# ---------------------------------------------------------------------------------------------
# the warm slit: bounce light up the gorge
# ---------------------------------------------------------------------------------------------
LOW_WALL = [(205.0, "#8a5a36"), (180.0, "#7d5334"), (150.0, "#6c4a32"), (118.0, "#5c4432"), (88.0, "#4e4036"),
            (50.0, "#363a3c"), (0.0, "#2d3a43"), (-60.0, "#2a3a45")]


def low_wall_decal(sc):
    """the lower east gorge wall in the south mouth, under the glass: the city fog would wash it pale,
    so it is painted (emissive, unhazed) as lantern-warm stone fading down into the canyon haze"""
    cam = sc.cam
    x = GX - 0.1
    for za in np.arange(-240.0, 272.0, 24.0):
        zb = min(272.0, za + 24.0)
        zm = (za + zb) / 2
        stops = sorted((cam.project((x, y, zm))[1], c) for y, c in LOW_WALL)
        ytop = LOW_WALL[0][0] if za >= 16.0 else 139.0      # under the palm house only below its floor
        pts = [(x, LOW_WALL[-1][0], zb), (x, LOW_WALL[-1][0], za), (x, ytop, za), (x, ytop, zb)]
        sc.quad(pts, stops, kind="glow", two_sided=True, name="low_wall")


def gorge_floor(sc):
    """THE LOWER MARKET: the gorge floor at L2, lantern-lit (painted, unhazed), hottest just under the
    palm house's floor, fading to the canyon dusk at the mouth; the mouth's front face closes the foot"""
    cam = sc.cam
    y = LY["L2"] + 0.02

    def col(z):
        stops = [(-240.0, "#30282a"), (-120.0, "#4e3a2e"), (-20.0, "#7e5434"), (40.0, "#8e5e36"), (80.0, "#5c4232"),
                 (140.0, "#3e3430"), (200.0, "#2e2e2e"), (270.0, "#263036")]
        for (z0, c0), (z1, c1) in zip(stops, stops[1:]):
            if z <= z1:
                return mix(c0, c1, max(0.0, (z - z0) / (z1 - z0)))
        return stops[-1][1]
    for za in np.arange(-232.0, 270.0, 18.0):
        zb = min(270.0, za + 18.0)
        va, vb = cam.project((0.0, y, za))[1], cam.project((0.0, y, zb))[1]
        sc.quad([(-GX, y, zb), (GX, y, zb), (GX, y, za), (-GX, y, za)], [(va, col(za)), (vb, col(zb))], kind="glow",
                name="market_floor")
    # the lower east gorge wall above the veranda, under L3: dark warm stone (painted, the fog would wash it)
    x = GX - 0.1
    for za in np.arange(34.0, 270.0, 24.0):
        zb = min(270.0, za + 24.0)
        zm = (za + zb) / 2
        k = max(0.0, 1.0 - (zm - 34.0) / 236.0)
        stops = sorted((cam.project((x, yy, zm))[1], c) for yy, c in
                       ((LY["L3"] - 0.5, mix("#2c2e30", "#7a5232", k)), (110.0, mix("#262a2d", "#5a4030", k)),
                        (90.0, mix("#22282b", "#3e342e", k))))
        sc.quad([(x, 89.5, zb), (x, 89.5, za), (x, LY["L3"] - 0.5, za), (x, LY["L3"] - 0.5, zb)], stops, kind="glow",
                two_sided=True, name="low_wall")
    # the mouth's front: the plinth face under the market's edge, down into the canyon
    sc.box(-GX, GX, -150.0, LY["L2"], 262.0, 270.0, BRIDGE_MAT, name="mouth_front", skip="t")


def ph_terrace(sc):
    """the palm house's south gable terrace (PHS) at L3: a dark slab the glass stands on"""
    y = LY["L3"]
    sc.box(-GX, GX, y - 5.0, y, 34.2, 50.0, BRIDGE_MAT, name="phs_slab")
    sc.box(-GX, GX, y, y + 1.2, 49.4, 50.0, BRIDGE_MAT, name="phs_parapet", skip="b")


def gorge_light(sc):
    ph = M["palm_house"]
    # the glass's bounce on both walls: strong low, fading up to about L5
    # the L4 promenade (verandas): shop light on the veranda floors and the wall round them
    for z in np.arange(-140.0, 150.0, 36.0):
        sc.wash((44.0, 247.0, float(z)), 22.0, 1.3)
        sc.wash((44.0, 319.0, float(z)), 16.0, 0.9)


def north_curtain(kit, cam):
    """the gorge's own light in the haze beyond the north mouth: what the slit shows above the far,
    lower wall tops is warm air low, dusk teal high (it replaces the far city seen through the pass)"""
    z = -HZ - 30.0
    pts = [(-120.0, -150.0, z), (280.0, -150.0, z), (280.0, 425.0, z), (55.0, 425.0, z), (55.0, 520.0, z),
           (-120.0, 520.0, z)]
    q = cam.poly(pts)
    if q is None:
        return
    d = q[3]
    row = lambda y: cam.project((0.0, y, z))[1]
    f = [(row(520.0), "#26343d"), (row(470.0), "#2a3a44"), (row(400.0), "#33404a"), (row(330.0), "#544840"),
         (row(260.0), "#5e4834"), (row(230.0), "#7a5434"), (row(190.0), "#9a6638"), (row(150.0), "#8a5c36"),
         (row(100.0), "#4e4038"), (row(60.0), "#33383a")]
    kit.add(q[0], d, sorted(f), z=d + 1.0)


def mouth_veil(kit, cam, rs):
    """the lower gorge seen through the south mouth, under the glass: lantern-warm air under the palm
    market fading down into the canyon haze, a few market lanterns in two loose groups"""
    z = HZ + 2.0
    ytop = 190.0
    pts = [(-GX, -150.0, z), (GX, -150.0, z), (GX, ytop, z), (-GX, ytop, z)]
    q = cam.poly(pts)
    if q is None:
        return
    d = q[3]
    row = lambda y: cam.project((0.0, y, z))[1]
    f = [(row(ytop), "#7c5234"), (row(150.0), "#6a4a33"), (row(95.0), "#4b3d33"), (row(40.0), "#33393b"),
         (row(-60.0), "#2c3c46")]
    kit.add(q[0], d, sorted(f), z=d + 0.5)
    for zc, yc in ((150.0, 86.0), (95.0, 86.0)):
        for k in range(5):
            x = rs.uniform(-34, 34)
            gf.lantern(kit, cam, (x, yc + rs.uniform(1.5, 4.0), z - 1.0), 1.4, spill=False)


def gorge_dress(kit, cam, rs):
    """the slit's dark bands and the market: the bridges B4S, B5S, B6S as unhazed near-black bands with a
    planter trough and vines over the glow, figures on B4S, the PHS bed, the gorge rims, the lower market"""
    dark = "#13191d"
    for b in M["bridges"]:
        if b["id"] not in ("B4S", "B5S", "B6S", "B4M"):
            continue
        y, z1 = b["y"], b["z1"]
        y0 = y - b["slab"]
        xs = np.linspace(-GX, GX, 9)
        for xa, xb in zip(xs, xs[1:]):
            d = min(cam.depth((xa, y, z1)), cam.depth((xb, y, z1)))
            gf.quad3d(kit, cam, [(xa, y0, z1 + 0.05), (xb, y0, z1 + 0.05), (xb, y + 1.2, z1 + 0.05), (xa, y + 1.2, z1 + 0.05)],
                      dark if b["id"] != "B4M" else gf.hz(dark, d, 0.5), z=d - 0.05)
        if b["id"] == "B4M":
            continue
        gf.garden_bed(kit, cam, (-GX + 2.0, y + 1.2, z1 + 0.3), (GX - 2.0, y + 1.2, z1 + 0.3), depth_m=1.2,
                      seed=int(rs.randint(1 << 20)), palms=0, lit=0.5, vines=True, vine_drop=(2.0, 7.0), h_m=0.4,
                      flowers_n=1)
    b4 = [b for b in M["bridges"] if b["id"] == "B4S"][0]
    for x, fl in ((-14.0, 0), (-11.5, 1), (9.0, 0)):
        gf.person(kit, cam, (x, b4["y"] + 1.2, b4["z1"] - 0.2), "bridge", flip=bool(fl))
    # the PHS terrace bed: the glass stands on a green line
    gf.garden_bed(kit, cam, (-GX + 1.0, LY["L3"] + 1.2, 50.3), (GX - 1.0, LY["L3"] + 1.2, 50.3), depth_m=1.4,
                  seed=4411, palms=2, lit=0.7, vines=True, vine_drop=(2.5, 8.0), palm_h=(7.0, 10.0), flowers_n=2)
    # the gorge rims: the front edge of each gorge wall, a near-black stepped line from L3 to the gate
    for h, sx in (("W", -GX), ("E", GX)):
        lv = cm.PROF[h]
        pts = []
        for i, l in enumerate(lv):
            if l["y"] < LY["L3"] - 1:
                continue
            pts.append((sx, l["y"], HZ - l["i0"]))
            if l.get("i1") is not None:
                pts.append((sx, l["y"] + 0.5, HZ - l["i1"]))
        xo = sx - 2.5 if h == "W" else sx + 1.5
        for a, b2 in zip(pts, pts[1:]):
            if b2[1] > LY["L6"] + 0.5 and h == "W":
                break
            d = min(cam.depth(a), cam.depth(b2))
            gf.stroke3d(kit, cam, [(xo, a[1], a[2] + 0.4), (xo, b2[1], b2[2] + 0.4)], 4.5, gf.hz("#0e1418", d, 0.25),
                        min_px=3.0, z=d - 0.6)
    # market stalls: two rows of small maroon awnings over lit counters, in two clusters
    for zc0, n in ((60.0, 5), (150.0, 3)):
        for k in range(n):
            for xr in (-24.0, 12.0):
                xa = xr + rs.uniform(-3, 3)
                za_ = zc0 + k * 11.0 + rs.uniform(-2, 2)
                d = cam.depth((xa, LY["L2"], za_))
                gf.quad3d(kit, cam, [(xa, LY["L2"] + 0.3, za_ + 3.0), (xa + 7.0, LY["L2"] + 0.3, za_ + 3.0),
                                     (xa + 7.0, LY["L2"] + 2.4, za_ + 3.0), (xa, LY["L2"] + 2.4, za_ + 3.0)],
                          [(0, gf.hz("#e39a4e", d, 0.3)), (2000, gf.hz("#a8683a", d, 0.3))], z=d - 3.1, emissive=True)
                gf.quad3d(kit, cam, [(xa - 0.4, LY["L2"] + 2.4, za_ + 3.4), (xa + 7.4, LY["L2"] + 2.4, za_ + 3.4),
                                     (xa + 7.4, LY["L2"] + 3.4, za_), (xa - 0.4, LY["L2"] + 3.4, za_)],
                          gf.hz("#5e3532", d, 0.5), z=d - 3.2)
    # THE LOWER MARKET: lanterns in two groups on the gorge floor, warm points under the glass
    for zc, xc in ((112.0, -8.0), (196.0, 14.0)):
        for k in range(5):
            gf.lantern(kit, cam, (xc + rs.uniform(-16, 16), LY["L2"] + rs.uniform(3.0, 4.5), zc + rs.uniform(-12, 12)),
                       1.4, spill=False)
    for k in range(6):
        gf.person(kit, cam, (rs.uniform(-30, 30), LY["L2"], rs.uniform(90, 230)), "walker", flip=bool(k % 2))


def veranda_shops(kit, cam, rs):
    """warm shop glass at the back of the east wall's verandas (the camera looks into them)"""
    for r in M["recesses"]:
        if r["wall"] != "E" or r["kind"] not in ("veranda", "arcade"):
            continue
        y = r["y0a"]
        xb = GX + r["depth"] - 0.05
        z0, z1 = r["z0"], r["z1"]
        n = max(1, int((z1 - z0) // 11.0))
        for i in range(n):
            if rs.rand() < 0.22:
                continue
            za = z0 + (z1 - z0) * i / n + 1.0
            zb = z0 + (z1 - z0) * (i + 1) / n - 1.0
            d = min(cam.depth((xb, y, za)), cam.depth((xb, y, zb)))
            hgt = 4.4 if r["kind"] == "veranda" else 7.0
            f = [(0, gf.hz("#9a6236", d, 0.45)), (1, gf.hz("#e39a4e", d, 0.45))]
            pts = [(xb, y + hgt, zb), (xb, y + hgt, za), (xb, y + 0.2, za), (xb, y + 0.2, zb)]
            q = cam.poly(pts)
            if q is None:
                continue
            vs = [p[1] for p in q[0]]
            kit.add(q[0], d, [(min(vs), f[0][1]), (max(vs), f[1][1])], z=d - 0.02, emissive=True)
            if rs.rand() < 0.5:     # a maroon awning over some
                aw = [(xb - 0.1, y + hgt + 0.2, zb), (xb - 0.1, y + hgt + 0.2, za), (xb - 2.4, y + hgt - 0.8, za),
                      (xb - 2.4, y + hgt - 0.8, zb)]
                gf.quad3d(kit, cam, aw, gf.hz("#5a3431", d), z=d - 0.03)


# ---------------------------------------------------------------------------------------------
# the outer terraces: fringes, palms, clustered lights, windows, shops, stairs
# ---------------------------------------------------------------------------------------------
BANDS = {"W": [-100.0, -240.0], "E": [100.0, 240.0]}


def band_top(h, xb):
    """the highest level the stair band at x xb reaches"""
    return LY["L4"] if abs(xb) > 200 else 1e9


def in_band(h, x, y, pad=2.0):
    for xb in BANDS[h]:
        if abs(x - xb) < cm.BAND_W / 2 + pad and y <= band_top(h, xb) + 1:
            return True
    return False


def south_rows():
    """every level edge on the south face: (hill, level dict, x0, x1, z_edge, y)"""
    rows = []
    for h in ("W", "E"):
        for l in cm.PROF[h]:
            if h == "W":
                x0, x1 = -HX + l["o0"], -GX
            else:
                x0, x1 = GX, HX - l["o0"]
            rows.append((h, l, x0, x1, HZ - l["i0"], l["y"]))
    return rows


def project_strip(cam, pts):
    q = cam.poly(pts)
    return q


def fringe(kit, cam, h, x0, x1, ze, y, rs, lights, top_only=False):
    """vine curtain under the edge and a bed of bushes above it, coloured by the nearby uplights.
    lights: list of x of lit clusters on this row (centre, half width)."""
    step = 1.15
    xs = np.arange(x0 + 1.0, x1 - 1.0, step)
    if len(xs) < 2:
        return
    d = cam.depth(((x0 + x1) / 2, y, ze))

    def lit_at(x):
        b = 0.0
        for c, w in lights:
            b = max(b, 1.0 - abs(x - c) / (w + 6.0))
        return max(0.0, b)
    # segments split at the stair bands
    seg, segs = [], []
    for x in xs:
        if in_band(h, x, y - 1.0):
            if len(seg) > 1:
                segs.append(seg)
            seg = []
        else:
            seg.append(x)
    if len(seg) > 1:
        segs.append(seg)
    noise = rs.uniform(0, 1, len(xs) + 8)
    for sg in segs:
        # vines: hang from the edge down the riser below (plane slightly in front of the riser)
        if not top_only:
            zf = ze + 1.15
            k = 0
            while k < len(sg) - 1:
                n = rs.randint(4, 12)
                part = sg[k:k + n + 1]
                k += n
                if len(part) < 2 or rs.rand() < 0.1:
                    continue
                top = [(part[0] - 0.4, y + 0.6, zf)] + [(x, y + 0.6, zf) for x in part[1:-1]] + [(part[-1] + 0.4, y + 0.6, zf)]
                bot = []
                for j, x in enumerate(part):
                    dr = rs.uniform(2.5, 5.5) + (7.0 * rs.rand() ** 2 if rs.rand() < 0.4 else 0.0)
                    bot.append((x + rs.uniform(-0.6, 0.6), y - dr, zf))
                bot[0] = (part[0], y - 0.8, zf)
                bot[-1] = (part[-1], y - 0.8, zf)
                poly = top + bot[::-1]
                q = cam.poly(poly)
                if q is None:
                    continue
                b = max(lit_at(x) for x in part)
                c_top = gf.hz(gf.leaf_ramp(0.18 + 0.6 * b), d, 0.6)
                c_bot = gf.hz(gf.leaf_ramp(0.05 + 0.35 * b), d, 0.6)
                vs = [p[1] for p in q[0]]
                kit.add(q[0], d, [(min(vs), c_top), (max(vs), c_bot)], z=q[3] - 0.6)
        # leafy strands where a light cluster reaches the edge
        if not top_only:
            for c, w in lights:
                a_, b_ = max(sg[0], c - w - 4.0), min(sg[-1], c + w + 4.0)
                if b_ - a_ > 3.0:
                    gf.vines(kit, cam, (a_, y + 0.5, ze + 1.3), (b_, y + 0.5, ze + 1.3), drop_m=(2.0, 7.5),
                             seed=int(rs.randint(1 << 20)), density=0.9, lit=0.6)
        # the bed above the edge: a bumpy band of bushes and ferns
        zb = ze - 0.9
        top = []
        for j, x in enumerate(sg):
            hh = 1.0 + 1.6 * noise[j % len(noise)] + (0.8 if rs.rand() < 0.25 else 0.0)
            top.append((x, y + hh, zb))
        poly = [(sg[0], y + 0.4, zb)] + top + [(sg[-1], y + 0.4, zb)]
        q = cam.poly(poly)
        if q is None:
            continue
        b = max(lit_at(x) for x in sg)
        vs = [p[1] for p in q[0]]
        kit.add(q[0], d, [(min(vs), gf.hz(gf.leaf_ramp(0.1 + 0.3 * b), d, 0.65)), (max(vs), gf.hz(gf.leaf_ramp(0.22 + 0.5 * b), d, 0.65))],
                z=q[3] - 0.2)
        # a planter lip line (light) on the edge
        gf.stroke3d(kit, cam, [(sg[0], y + 0.5, ze + 0.2), (sg[-1], y + 0.5, ze + 0.2)], 0.55, gf.hz("#4d4b48", d),
                    min_px=1.0, z=d - 0.5)


# light clusters on the south faces: (hill, x centre, half width, from y, to y); dark rests between
ZONES = [("W", -200.0, 22.0, 90.0, 150.0), ("E", 196.0, 22.0, 90.0, 150.0), ("W", -330.0, 14.0, 90.0, 130.0),
         ("W", -128.0, 20.0, 140.0, 262.0), ("W", -72.0, 18.0, 244.0, 330.0), ("W", -296.0, 24.0, 150.0, 250.0),
         ("W", -196.0, 22.0, 300.0, 420.0), ("W", -66.0, 16.0, 400.0, 481.0),
         ("E", 128.0, 20.0, 140.0, 250.0), ("E", 72.0, 18.0, 250.0, 330.0), ("E", 282.0, 24.0, 175.0, 262.0),
         ("E", 196.0, 22.0, 320.0, 412.0)]


def plinth_dress(kit, cam, h, x0, x1, ze, y, rs):
    """the L2 edge over the plinth: the longest vine curtains of the place (the hanging gardens seen from
    the city), a bed with a few palms, two light clusters, and the plinth's few tall lit windows"""
    xs = x0 + 4.0
    while xs < x1 - 10.0:
        L = rs.uniform(14.0, 34.0)
        xe = min(x1 - 3.0, xs + L)
        if rs.rand() < 0.75:
            gf.vines(kit, cam, (xs, y + 0.4, ze + 3.6), (xe, y + 0.4, ze + 3.6), drop_m=(5.0, 24.0),
                     seed=int(rs.randint(1 << 20)), density=1.1, lit=0.45)
        xs = xe + rs.uniform(4.0, 16.0)
    d = cam.depth(((x0 + x1) / 2, y, ze))
    # the bed band over the edge
    pts = [(x0 + 2, y + 0.3, ze - 0.8)] + [(x, y + 1.0 + 1.8 * rs.rand(), ze - 0.8) for x in np.arange(x0 + 3, x1 - 2, 1.6)] \
        + [(x1 - 2, y + 0.3, ze - 0.8)]
    q = cam.poly(pts)
    if q:
        vs = [p_[1] for p_ in q[0]]
        kit.add(q[0], d, [(min(vs), gf.hz(gf.leaf_ramp(0.3), d, 0.6)), (max(vs), gf.hz(gf.leaf_ramp(0.12), d, 0.6))],
                z=q[3] - 0.3)
    # the plinth's face needs its own rhythm: a few calm dark pier lines down into the haze
    for xp in np.arange(x0 + rs.uniform(20, 40), x1 - 10, rs.uniform(55, 75)):
        if in_band(h, xp, y - 2.0, pad=4.0):
            continue
        gf.stroke3d(kit, cam, [(xp, y - 1.0, ze + 0.5), (xp, y - 70.0, ze + 8.5)], 1.6, gf.hz("#1c2328", d, 0.7),
                    min_px=1.2, z=d - 4.5)
    for c in ((x0 + x1) / 2 + rs.uniform(-60, -20), (x0 + x1) / 2 + rs.uniform(30, 90)):
        for k in range(4):
            xp = c + rs.uniform(-12, 12)
            gf.uplight(kit, cam, (xp, y + 0.8, ze - 0.3), 3.2, 0.85)
            if k < 2:
                gf.palm(kit, cam, (xp, y + 0.6, ze - 3.0), rs.uniform(12, 16), kind="feather", lit=0.7,
                        seed=int(rs.randint(1 << 30)), lean=rs.uniform(-0.4, 0.4))
    # tall lit windows in the plinth face, three small groups
    for g in range(3):
        xg = rs.uniform(x0 + 20, x1 - 30)
        if in_band(h, xg, y - 2.0, pad=8.0):
            continue
        for k in range(rs.randint(2, 4)):
            gf.window(kit, cam, (xg + k * 4.2, y - 26.0, ze + 4.0), (1, 0, 0), w_m=1.8, h_m=6.0, lit=rs.rand() < 0.8,
                      seed=int(rs.randint(1 << 30)))


def far_city(kit, cam, rs):
    """an irregular far skyline in a few clusters (so the haze backstop never shows as a flat line),
    blunt tops, a few maroon tips and pale slits; all behind the place"""
    hv = cam.v0
    n0 = len(kit.parts)
    u = 200.0
    while u < 1700.0:
        cl = rs.randint(4, 11)
        for i in range(cl):
            w = rs.uniform(12.0, 34.0)
            top = hv - rs.uniform(70.0, 125.0) - (rs.uniform(20, 55) if rs.rand() < 0.15 else 0.0)
            if 540.0 < u < 1200.0:
                top = max(top, hv - 50.0)          # never above the ridge's shoulders
            d = rs.uniform(1500.0, 2600.0)
            k = (d - 1500.0) / 1100.0
            c_top = mix("#2c3a45", "#3a4a56", k)
            kit.tower(u, u + w, top, d, [(top - 30, "#3b2e35"), (top, c_top), (hv - 20, mix("#34444f", "#3c5260", k)),
                                         (hv + 60, "#3d5361"), (941, "#3d5361")],
                      crown=[(w * 0.15, rs.uniform(6, 14))] if rs.rand() < 0.6 else (),
                      facet=(u + w * 0.6, 0.93), tip="#4a3036", tip_to=top + 6)
            if rs.rand() < 0.45:
                a = u + w * 0.45
                kit.rect(a, top + 18, a + 1.6, top + 18 + w * 1.4, d - 0.1,
                         [(top + 18, "#4a5258"), (top + 18 + w * 1.4, "#8a7663")], emissive=True)
            u += w * rs.uniform(0.55, 1.05)
        u += rs.uniform(10.0, 90.0)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND + 900.0


def terraces(kit, cam, sc, rs):
    """dress the south faces of both hills"""
    eye = cam.pos[1]
    shop_rows = {}
    for s in M["shops"]:
        if s["floor"][:2] in ("W_", "E_") and s["floor"][2:] in ("L3", "L4", "L5"):
            shop_rows.setdefault(s["floor"], []).append(s)
    for h, l, x0, x1, ze, y in south_rows():
        if l["name"] == "L2":
            plinth_dress(kit, cam, h, x0, x1, ze, y, rs)
            continue
        fid = "%s_%s" % (h, l["name"])
        summit = bool(l.get("summit"))
        # light clusters on this row: near the stair bands, near shops, a few at random
        lights = [(xc, w) for (hh, xc, w, ylo, yhi) in ZONES if hh == h and ylo <= y <= yhi]
        for s in shop_rows.get(fid, []):
            lights.append(((s["p0"][0] + s["p1"][0]) / 2, abs(s["p1"][0] - s["p0"][0]) / 2))
        fringe(kit, cam, h, x0, x1, ze, y, rs, lights)
        d = cam.depth(((x0 + x1) / 2, y, ze))
        # palms: groups on main levels, singles on ledges; lit only inside light clusters
        n_p = int((x1 - x0) / 40.0) if not l["main"] else 0
        if summit:
            n_p = int((x1 - x0) / 6.0)
        if l["main"] and not summit:
            xp = x0 + rs.uniform(6, 20)
            while xp < x1 - 6:
                if not in_band(h, xp, y - 1.0, pad=4.0):
                    hgt = rs.uniform(12.0, 16.0)
                    zp = ze - rs.uniform(2.0, 4.0)
                    gf.palm(kit, cam, (xp, y + 0.6, zp), hgt, kind="feather" if rs.rand() < 0.75 else "fan", lit=0.7,
                            seed=int(rs.randint(1 << 30)), lean=rs.uniform(-0.4, 0.4))
                    gf.uplight(kit, cam, (xp, y + 0.8, ze - 0.3), 3.0 + hgt * 0.15, 0.85)
                    if rs.rand() < 0.4:
                        xq = xp + rs.uniform(4.0, 7.0)
                        gf.palm(kit, cam, (xq, y + 0.6, zp - 1.0), hgt * 0.8, kind="feather", lit=0.6,
                                seed=int(rs.randint(1 << 30)), lean=rs.uniform(-0.4, 0.4))
                xp += rs.uniform(16.0, 28.0)
        # the outer end of every row: a palm or two on the flank's silhouette
        xo = x0 if h == "W" else x1
        for k in range(1 + int(rs.rand() < 0.5)):
            xe = xo + (1 if h == "W" else -1) * rs.uniform(2.0, 9.0)
            gf.palm(kit, cam, (xe, y + 0.6, ze - rs.uniform(2, 8)), rs.uniform(13.0, 19.0),
                    kind="fan" if rs.rand() < 0.4 else "feather", lit=0.1, seed=int(rs.randint(1 << 30)),
                    lean=rs.uniform(-0.5, 0.5))
        for i in range(n_p):
            x = rs.uniform(x0 + 6, x1 - 6)
            if in_band(h, x, y - 1.0, pad=4.0):
                continue
            lit_b = max([1.0 - abs(x - c) / (w + 6.0) for c, w in lights] + [0.0])
            hgt = rs.uniform(9.0, 14.0) if not summit else rs.uniform(10.0, 15.0)
            zp = ze - (rs.uniform(2.0, 5.0) if not summit else rs.uniform(3.0, 9.0))
            kind = "fan" if (summit or rs.rand() < 0.3) else "feather"
            gf.palm(kit, cam, (x, y + 0.6, zp), hgt, kind=kind, lit=0.15 + 0.6 * lit_b, seed=int(rs.randint(1 << 30)),
                    lean=rs.uniform(-0.4, 0.4))
            if lit_b > 0.3:
                gf.uplight(kit, cam, (x, y + 0.8, ze - 0.3), 3.0 + hgt * 0.15, 0.6 + 0.4 * lit_b)
        # ledge palms inside the light clusters only: groups of two or three, lit from below
        if not l["main"] and not summit:
            for c, w in lights:
                if rs.rand() < 0.2:
                    continue
                for j in range(rs.randint(2, 5)):
                    x = c + rs.uniform(-w, w)
                    if not (x0 + 3 < x < x1 - 3) or in_band(h, x, y - 1.0, pad=3.0):
                        continue
                    hgt = rs.uniform(9.0, 13.0)
                    gf.palm(kit, cam, (x, y + 0.6, ze - 2.0), hgt, kind="feather" if rs.rand() < 0.7 else "fan", lit=0.75,
                            seed=int(rs.randint(1 << 30)), lean=rs.uniform(-0.5, 0.5))
        # uplights in the clusters (the hot points), a dark rest between
        for c, w in lights:
            m = max(2, int(w / 3.0))
            for j in range(m):
                x = c + rs.uniform(-w, w)
                if not (x0 + 2 < x < x1 - 2) or in_band(h, x, y - 1.0):
                    continue
                gf.uplight(kit, cam, (x, y + 0.8, ze - 0.2), 2.6, 0.75, core=rs.rand() < 0.6)
        # piers on the riser above this level: a lit edge and a shadow edge, irregular spacing
        if not summit and l["main"]:
            nxt = cm.PROF[h][cm.PROF[h].index(l) + 1]
            zf_, zt_ = HZ - l["i1"] + 0.35, HZ - nxt["i0"] + 0.35
            dpr = cam.depth(((x0 + x1) / 2, y, zf_))
            c_lit = gf.hz("#4a4846", dpr, 0.9 * HAZE_W / 0.7)
            c_dk = gf.hz("#1b2227", dpr, 0.9 * HAZE_W / 0.7)
            xp = x0 + rs.uniform(4, 16)
            while xp < x1 - 4:
                if not in_band(h, xp, y + 2, pad=3.0):
                    gf.stroke3d(kit, cam, [(xp, y + 0.2, zf_), (xp, nxt["y"] - 0.6, zt_)], 0.8, c_lit, min_px=1.0,
                                z=dpr - 0.3)
                    gf.stroke3d(kit, cam, [(xp + 1.0, y + 0.2, zf_), (xp + 1.0, nxt["y"] - 0.6, zt_)], 1.1, c_dk,
                                min_px=1.0, z=dpr - 0.3)
                xp += rs.uniform(18, 34)
        # a few tall lit windows in the riser above this level (garden flats), in small groups
        if not summit:
            nxt = cm.PROF[h][cm.PROF[h].index(l) + 1]
            zr = HZ - l["i1"] + 0.06
            ng = int(rs.rand() < 0.5) + int(rs.rand() < 0.15)
            for g in range(ng):
                xg = rs.uniform(x0 + 12, x1 - 18)
                if in_band(h, xg, y + 2, pad=6.0):
                    continue
                for k in range(rs.randint(2, 4)):
                    xw = xg + k * rs.uniform(3.4, 5.0)
                    gf.window(kit, cam, (xw, y + 3.0, zr), (1, 0, 0), w_m=1.7, h_m=min(5.0, nxt["y"] - y - 5.0),
                              lit=rs.rand() < 0.85, seed=int(rs.randint(1 << 30)))
            # the garden flats' dark loggias: loose groups of tall openings, calm wall between
            hh = min(6.0, nxt["y"] - y - 4.5)
            dlo = cam.depth(((x0 + x1) / 2, y, zr))
            c_open = gf.hz("#161c20", dlo, 0.8 * HAZE_W / 0.7)
            c_jamb = gf.hz("#3f403f", dlo, 0.8 * HAZE_W / 0.7)
            xg = x0 + rs.uniform(3, 14)
            while xg < x1 - 8:
                n = rs.randint(2, 5)
                for k in range(n if rs.rand() < 0.3 else 0):
                    xw = xg + k * 5.2
                    if xw > x1 - 4 or in_band(h, xw, y + 2, pad=4.0):
                        continue
                    gf.quad3d(kit, cam, [(xw, y + 1.2, zr + 0.05), (xw + 2.2, y + 1.2, zr + 0.05),
                                         (xw + 2.2, y + 1.2 + hh, zr + 0.05), (xw, y + 1.2 + hh, zr + 0.05)],
                              c_open, z=dlo - 0.25)
                    gf.quad3d(kit, cam, [(xw - 0.7, y + 1.2, zr + 0.06), (xw, y + 1.2, zr + 0.06),
                                         (xw, y + 1.2 + hh, zr + 0.06), (xw - 0.7, y + 1.2 + hh, zr + 0.06)],
                              c_jamb, z=dlo - 0.26)
                xg += n * 5.2 + rs.uniform(12, 34)
        # shops at the foot of the riser above the main promenades
        for s in shop_rows.get(fid, []):
            xa, xb = sorted((s["p0"][0], s["p1"][0]))
            zs = s["p0"][1] + 0.08
            nb = max(1, int((xb - xa) // 11.0))
            for i in range(nb):
                a = xa + (xb - xa) * i / nb
                b = xa + (xb - xa) * (i + 1) / nb - 0.8
                gf.shopfront(kit, cam, (a, y, zs), (b, y, zs), height_m=4.6,
                             awning="maroon" if rs.rand() < 0.5 else "slate",
                             inside="cafe" if rs.rand() < 0.4 else "display", door=False, lamp=False,
                             seed=int(rs.randint(1 << 30)), wash=False)
            sc.wash(((xa + xb) / 2, y + 1.5, zs + 3.0), 12.0 + 0.35 * (xb - xa), 1.3)


def promenade_shops(kit, cam, rs):
    """two lit shop bands per south promenade (L3, L4, L5) beside the stair bands, maroon awnings, and a
    cafe with umbrellas on the East Hill's L4 step garden"""
    for h in ("W", "E"):
        for l in cm.PROF[h]:
            if l["name"] not in ("L3", "L4", "L5"):
                continue
            y, zs = l["y"], HZ - l["i1"] + 0.1
            ze = HZ - l["i0"]
            cands = []
            for xb in BANDS[h]:
                if l["y"] > band_top(h, xb):
                    continue
                cands += [xb - cm.BAND_W / 2 - 3.0 - 9.0, xb + cm.BAND_W / 2 + 3.0]
            rs.shuffle(cands)
            for xa in cands[:2]:
                gf.shopfront(kit, cam, (xa, y, zs), (xa + 9.0, y, zs), height_m=4.8, awning="maroon",
                             inside="cafe" if rs.rand() < 0.4 else "display", door=False, lamp=True,
                             seed=int(rs.randint(1 << 30)), wash=False)
                for k in range(2):
                    gf.uplight(kit, cam, (xa + 2.0 + 5.0 * k, y + 0.8, ze - 0.4), 3.0, 0.7)
    l4 = [l for l in cm.PROF["E"] if l["name"] == "L4"][0]
    zc = HZ - l4["i0"] - 6.0
    for k in range(4):
        x = 158.0 + k * 6.5
        gf.umbrella(kit, cam, (x, l4["y"], zc + (k % 2) * 2.0), 1.8)
        gf.cafe_table(kit, cam, (x, l4["y"], zc + (k % 2) * 2.0 + 0.1), seats=2, seed=k)
    gf.shopfront(kit, cam, (154.0, l4["y"], HZ - l4["i1"] + 0.1), (171.0, l4["y"], HZ - l4["i1"] + 0.1), height_m=5.0,
                 awning="maroon", inside="cafe", door=False, lamp=True, seed=77, wash=False)


def stair_bands(kit, cam, sc, rs):
    """bollard pairs on the stair bands of the south faces, in groups (every other ledge)"""
    for st in M["stairs"]:
        if not st["kind"].startswith("stair band"):
            continue
        h, face, c = st["band"]
        if face != "S":
            continue
        lv = cm.PROF[h]
        ya, yb = st["pa"][1], st["pb"][1]
        k = 0
        for l in lv:
            if not (ya < l["y"] <= yb):
                continue
            k += 1
            ze = HZ - l["i0"]
            # side walls of the band as dark lines down the riser below
            prev = lv[lv.index(l) - 1]
            zp = HZ - prev["i1"]
            for sx in (c - cm.BAND_W / 2, c + cm.BAND_W / 2):
                gf.stroke3d(kit, cam, [(sx, prev["y"] + 1.0, zp + 0.3), (sx, l["y"] + 1.0, ze + 0.3)], 1.4,
                            gf.hz("#2c3236", cam.depth((sx, l["y"], ze))), min_px=1.2)
            if l["main"] and rs.rand() < 0.85:
                side = c - cm.BAND_W / 2 + 1.0 if rs.rand() < 0.5 else c + cm.BAND_W / 2 - 4.6
                for j in range(rs.randint(3, 5)):
                    gf.bollard(kit, cam, (side + j * 1.2, l["y"] + 1.2, ze + 0.4), 1.2)


def gorge_life(kit, cam, rs):
    """vine curtains under the east wall's verandas, bridge planters, a few figures"""
    for r in M["recesses"]:
        if r["wall"] != "E" or r["kind"] != "veranda":
            continue
        y = r["y0a"]
        z0, z1 = r["z0"], r["z1"]
        za = z0
        while za < z1 - 6:
            L = rs.uniform(12, 30)
            zb = min(z1, za + L)
            if rs.rand() < 0.6:
                gf.vines(kit, cam, (GX - 0.3, y, za), (GX - 0.3, y, zb), drop_m=(2.0, 9.0), seed=int(rs.randint(1 << 20)),
                         density=0.5, lit=0.45)
            za = zb + rs.uniform(6, 20)
    for b in M["bridges"]:
        if b["id"] in ("CB", "B3N"):
            continue
        for zz in (b["z1"] - 0.3, ):
            d = cam.depth((0.0, b["y"], zz))
            # a planter trough's greenery on the near parapet
            pts = [(-38.0, b["y"] + 1.2, zz)]
            for x in np.arange(-36.0, 38.0, 3.0):
                pts.append((x, b["y"] + 1.2 + rs.uniform(0.6, 1.8), zz))
            pts.append((38.0, b["y"] + 1.2, zz))
            q = cam.poly(pts)
            if q:
                kit.add(q[0], d, gf.hz(gf.leaf_ramp(0.3), d), z=d - 0.4)


# ---------------------------------------------------------------------------------------------
# the frame: viewing roof, near tower
# ---------------------------------------------------------------------------------------------
ROOF_T = 35.0
ROOF_Y = CAM["pos"][1] - 15.5


def frame_solids(sc, cam):
    P = lambda s, t, y: cam_pt(cam, s, t, y)
    dark = NEAR.tinted("roof", 0.8)
    # the roof terrace and its parapet (square to the view)
    # the near tower slab cropping the left edge
    sc.prism([P(-60, 24, 120), P(-16, 24, 120), P(-16, 25.6, 120), P(-60, 25.6, 120)], 600.0, mat=NEAR, name="near_tower")


def roof(kit, cam):
    """the viewing roof as flat parts sorting just behind everything standing on it"""
    P = lambda s, t, y: cam_pt(cam, s, t, y)
    zr = ROOF_T + 3.0
    top = [P(-80, 4, ROOF_Y), P(120, 4, ROOF_Y), P(120, ROOF_T - 0.5, ROOF_Y), P(-80, ROOF_T - 0.5, ROOF_Y)]
    gf.quad3d(kit, cam, top, [(380, "#141c21"), (941, "#0c1216")], z=zr)
    inner = [P(-80, ROOF_T - 0.5, ROOF_Y), P(120, ROOF_T - 0.5, ROOF_Y), P(120, ROOF_T - 0.5, ROOF_Y + 1.15),
             P(-80, ROOF_T - 0.5, ROOF_Y + 1.15)]
    gf.quad3d(kit, cam, inner, "#0f161a", z=zr - 0.5)
    for sj in np.arange(-60.0, 100.0, 2.0):
        gf.stroke3d(kit, cam, [P(sj, 4.0, ROOF_Y + 0.01), P(sj, ROOF_T - 0.6, ROOF_Y + 0.01)], 0.07, "#1e282e",
                    min_px=1.5, z=zr - 0.1)
    cap = [P(-80, ROOF_T - 0.5, ROOF_Y + 1.15), P(120, ROOF_T - 0.5, ROOF_Y + 1.15), P(120, ROOF_T, ROOF_Y + 1.15),
           P(-80, ROOF_T, ROOF_Y + 1.15)]
    gf.quad3d(kit, cam, cap, "#2a3236", z=zr - 0.6)


def frame_life(kit, cam, rs):
    P = lambda s, t, y: cam_pt(cam, s, t, y)
    roof(kit, cam)
    F = cam.fwd
    face_out = (-F[0], -F[2])
    for i, (s, L) in enumerate(((-14.0, 10.0), (8.5, 9.0))):
        gf.garden_bed(kit, cam, P(s, ROOF_T - 0.6, ROOF_Y), P(s + L, ROOF_T - 0.6, ROOF_Y), depth_m=1.4,
                      seed=2100 + i, palms=1 + i, lit=0.55, palm_h=(4.0, 5.6), vines=False, facing=face_out,
                      flowers_n=1)
    for s, fl in ((1.6, 0), (2.5, 1)):
        gf.person(kit, cam, P(s, ROOF_T - 1.0, ROOF_Y), "bridge", flip=bool(fl))
    rc = "#0c1114"
    gf.stroke3d(kit, cam, [P(-80, ROOF_T - 0.25, ROOF_Y + 1.95), P(120, ROOF_T - 0.25, ROOF_Y + 1.95)], 0.06, rc,
                min_px=1.5, z=ROOF_T - 1.0)
    for sp in np.arange(-40.0, 60.0, 4.8):
        gf.stroke3d(kit, cam, [P(sp, ROOF_T - 0.25, ROOF_Y + 1.15), P(sp, ROOF_T - 0.25, ROOF_Y + 1.95)], 0.05, rc,
                    min_px=1.2, z=ROOF_T - 1.0)
    gf.lantern(kit, cam, P(-2.5, ROOF_T - 0.3, ROOF_Y + 1.6), 0.45)
    gf.lantern(kit, cam, P(16.5, ROOF_T - 0.3, ROOF_Y + 1.6), 0.45)
    R = (cam.right[0], 0.0, cam.right[2])
    ey, v0 = cam.pos[1], cam.v0
    for i, v in enumerate((205.0, 505.0)):
        y = ey + 0.024 * (v0 - v)
        gf.stroke3d(kit, cam, [P(-60, 23.9, y), P(-16.2, 23.9, y)], 0.35, "#222c31", min_px=2.0, z=22.0)
        gf.vines(kit, cam, P(-30, 23.8, y), P(-16.4, 23.8, y), drop_m=(0.6, 2.6), seed=900 + i, density=1.4, lit=0.3,
                 z=21.9)
    for i, (s, v) in enumerate(((-19.3, 250.0), (-17.9, 250.0), (-19.3, 560.0), (-17.9, 560.0), (-18.6, 20.0))):
        y = ey + 0.024 * (v0 - v) - 3.6
        gf.window(kit, cam, P(s, 23.97, y), R, w_m=1.0, h_m=3.6, lit=i != 3, seed=60 + i, glow=False)


# ---------------------------------------------------------------------------------------------
def side_towers(kit, cam):
    """a few taller far towers beside the ridge (never behind its top), so the city is not one flat comb"""
    hv = cam.v0
    n0 = len(kit.parts)
    for (u, w, top, d, slit) in ((1528.0, 50.0, 292.0, 1300.0, True), ):
        kit.tower(u, u + w, top, d, [(top - 40, "#3b2e35"), (top, "#2c3a45"), (hv, "#30434f"), (941, "#3a5160")],
                  crown=[(w * 0.14, 18.0), (w * 0.14, 14.0)], facet=(u + w * 0.6, 0.93), tip="#4a3036", tip_to=top + 8)
        if slit:
            for i in range(2):
                a = u + w * (0.4 + 0.14 * i)
                kit.rect(a, top + 30, a + 2.2, top + 30 + w * 1.6, d - 0.1,
                         [(top + 30, "#4a5258"), (top + 30 + w * 1.6, "#8a7663")], emissive=True)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND + 500.0


def band_walls(kit, cam):
    """the stair bands' recess side walls: the one turned to the light reads as a lit strip down the face"""
    for st in M["stairs"]:
        if not st["kind"].startswith("stair band") or st["band"][1] != "S":
            continue
        h, face, c = st["band"]
        lv = cm.PROF[h]
        ya, yb = st["pa"][1], st["pb"][1]
        for j in range(1, len(lv)):
            a, b = lv[j - 1], lv[j]
            if not (ya <= a["y"] < yb):
                continue
            z_lo, z_hi = HZ - a["i1"], HZ - b["i0"]          # riser foot and top lines
            for xw, lit in ((c + cm.BAND_W / 2, True), (c - cm.BAND_W / 2, False)):
                if (xw > cam.pos[0]) != lit:
                    continue                                  # only the wall that faces the camera
                d = cam.depth((xw, a["y"], z_lo))
                col = gf.hz("#4a4846" if lit else "#1e2529", d, 0.75 * HAZE_W / 0.7)
                pts = [(xw, a["y"], z_lo + 0.2), (xw, b["y"], z_hi + 0.2), (xw, b["y"], z_hi - 12.0), (xw, a["y"], z_lo - 12.0)]
                gf.quad3d(kit, cam, pts, col, z=d - 0.4)


def build(kit, cam, seed=7):
    rs = np.random.RandomState(seed)
    gf.set_haze(length_m=900.0 / HAZE_W)
    backdrop(kit, cam, seed=13, viaduct=False, scale=0.42, lift=10.0, floor_fog=0.9)
    # soften the haze backstop's flat top edge into the sky (it shows above the low towers)
    hv = cam.v0
    n0 = len(kit.parts)
    kit.clouds(seed=11, rows=[(20, 26), (66, 14), (104, 12), (146, 10), (188, 8), (228, 6), (268, 4)],
               colors=["#5a2e32", "#713c3f"], density=1.3, slope=-0.1, soft=0.0)
    # a second crisp streak field in the high sky (the reference's sky is full of thin dark tongues)
    kit.clouds(seed=23, rows=[(6, 10), (30, 8), (52, 7), (78, 6), (100, 5), (124, 5), (150, 4)],
               colors=["#3f1f25", "#4f272c"], density=1.6, slope=-0.1, soft=0.0)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND
    far_city(kit, cam, np.random.RandomState(31))
    side_towers(kit, cam)
    sc = Scene(kit, cam, haze=HAZE_W, split_m=30.0, lit_y=230.0, black_y=-40.0)
    cm.build_massing(Filter(sc, drop_rule, subst_rule), "far")
    palm_house_glass(sc)
    gate(sc)
    viaduct(sc)
    gorge_light(sc)
    gorge_floor(sc)
    ph_terrace(sc)
    frame_solids(sc, cam)
    st = sc.flush()
    # the air in the slit: a tall warm glow at the depth of the glass, clipped by everything nearer
    ph = M["palm_house"]
    u, v, d = cam.project((0.0, 175.0, ph["z1"] - 2))
    kit.glow(u, v, d, cam.px(62.0, d), "#e8a050", 0.8, z=d + 1.0, sy=2.2)
    # the bounce up the slit: a tall narrow glow sorting at the mouth, under every nearer solid
    um, vm, dm = cam.project((20.0, 200.0, 250.0))
    ut, vt, dt = cam.project((20.0, 150.0, 34.0))
    kit.glow(ut, vt - cam.px(20.0, dt), dm, cam.px(50.0, dt), "#d89048", 0.25, z=dm + 0.5, sy=2.2)
    gable_dress(kit, cam, rs)
    u3, v3, d3 = cam.project((20.0, 112.0, 120.0))
    kit.glow(u3, v3, dm, cam.px(40.0, d3), "#c9853f", 0.45, z=dm + 0.4, sy=2.2)
    north_curtain(kit, cam)
    veranda_shops(kit, cam, rs)
    gorge_dress(kit, cam, rs)
    gorge_life(kit, cam, rs)
    terraces(kit, cam, sc, rs)
    band_walls(kit, cam)
    promenade_shops(kit, cam, rs)
    stair_bands(kit, cam, sc, rs)
    sign(kit, cam, "THE GARDENS", 9.0, 468.8, 23.12, 8.0)
    train(kit, cam)
    frame_life(kit, cam, rs)
    return sc, st


def run(fast=False, out=None):
    t0 = time.time()
    kit = Kit("city", ss=1) if fast else Kit("city")
    cam = Cam(**CAM)
    sc, st = build(kit, cam)
    name = out or ("clh_fast" if fast else "cleft_hero")
    path = os.path.join(OUT, name + ".png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else None
    run("--fast" in sys.argv, out)
