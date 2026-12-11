#!/usr/bin/env python3
"""cleft_place.py -- THE CLEFT (concept B), the CLOSE VIEW: down the gorge over the BRIDGE CAFE.

    python gardens/concepts/cleft_place.py            full quality -> screenshots/gardens/_work/cleft_place.png
    python gardens/concepts/cleft_place.py --fast     ss=1 preview  -> screenshots/gardens/_work/cleft_place_fast.png
    python gardens/concepts/cleft_place.py --study    bare massing + vaults only (camera study)

Revision 1 (after the art director's review): the eye is a speeder hovering in the south mouth,
under the L5 bridge B5S and 38 m above the NORTH HILL halt (pos (-22, 300, 150), yaw 11, v0 440),
looking north down the gorge. B5S's soffit is the dark bar across the top with its vine fringe;
B5N, B4N and the BRIDGE CAFE (B4M) cross the slot as bands at three further depths; the twin glass
vaults of THE PALM MARKET glow below between them; the lit east wall recedes on the right (the
gorge promenade's shops, THE LONG STAIR as real flights with bollards, the LE-A / LE-B lift piers
with their warm strips, the gorge clock on the LE-A pier, a few tall lit loggias); the near-black
west wall crops the left edge; the north mouth opens onto haze, far towers and the red sky.
All solids come from cleft_model.build_massing (the model is the truth); this script repairs two
massing faults locally (see massing()) and adds the painted layers at the model's positions.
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

import numpy as np                                    # noqa: E402
from layerkit import Kit                              # noqa: E402
from cam import Cam                                   # noqa: E402
from gk3d import (Mat, Scene, backdrop, CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, PARAPET, NEAR)  # noqa: E402
import gkflora as gf                                  # noqa: E402
import cleft_model as cm                              # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
M = cm.MODEL
GX = cm.GX
L3, L4, L5, L6 = cm.LY["L3"], cm.LY["L4"], cm.LY["L5"], cm.LY["L6"]
VD = cm.VER_D

CAM = dict(pos=(-22.0, 300.0, 150.0), yaw_deg=11.0, f=1000.0, u0=836.0, v0=440.0)
DROP = ("vault", "gable", "gable_lune", "mullion", "recess_back", "recess_soffit", "lift_cab")
TWO = ("gorge_wall", "recess_", "lift_slot")
WEST = Mat("west_wall", lit=("#0e1519", "#0b1115"), shade=("#0b1115", "#080d10"), top=("#121a1e", "#0f161a"),
           under="#080c0f")
WEST_LIP = Mat("west_lip", lit=("#151d22", "#121a1e"), shade=("#121a1e", "#0e1519"), top=("#1a2328", "#161e23"),
               under="#0b1115")
B5S_MAT = Mat("b5s", lit=("#1c2429", "#192126"), shade=("#161e23", "#131b20"), top=("#22292d", "#1e2529"),
              under="#11181c")


# ---------------------------------------------------------------------------------------------
# solids
# ---------------------------------------------------------------------------------------------
def massing(sc):
    """the model's solids. Two local repairs (reported, the model is untouched):
    1. the gorge walls and the recess faces are wound with their normals into the hill, so a camera
       inside the gorge culls them: they are made two-sided here;
    2. a recess's back wall and soffit are single quads clipped to the hill top only at their two
       ends, which turns every veranda that ends where the wall steps down into a thin sliver: they
       are dropped and rebuilt below in 8 m pieces, clipped per piece.
    The plain glowing vaults are dropped too (painted as real glass in vaults())."""
    q0, b0, s0 = sc.quad, sc.box, sc.stair

    def quad(pts, mat=CONCRETE, kind="wall", *a, **kw):
        nm = kw.get("name") or ""
        if nm in DROP:
            return None
        if nm.startswith(TWO):
            kw["two_sided"] = True
        # everything on the west wall belongs to the one near-black slab (the review's stray pale
        # wedges were the west diagonal's parapet and floor seen edge-on)
        if nm.startswith(("gorge_wall_W", "recess", "lift_slot")) and all(p[0] < -39.0 for p in pts):
            mat = WEST
        return q0(pts, mat, kind, *a, **kw)

    def box(x0, x1, y0, y1, z0, z1, mat=CONCRETE, name=None, skip=""):
        if name == "bridge_B5S":
            mat = B5S_MAT
        elif name and name.startswith("lift_balcony") and max(x0, x1) < -30.0:
            mat = WEST_LIP
        elif name == "halt_canopy":
            mat = CONCRETE_DARK
        return b0(x0, x1, y0, y1, z0, z1, mat, name=name, skip=skip)

    def stair(foot_a, foot_b, *a, **kw):
        if foot_a[0] < 0:          # the west diagonal: seen from below, it stays in the dark slab
            return None
        return s0(foot_a, foot_b, *a, **kw)
    sc.quad, sc.box, sc.stair = quad, box, stair
    try:
        cm.build_massing(sc, "near", near=(0.0, -20.0, 170.0))
    finally:
        sc.quad, sc.box, sc.stair = q0, b0, s0
    for side in ("W", "E"):
        _, recs, top = cm._wall_pieces(side)
        s = -1 if side == "W" else 1
        x = s * GX
        for r in recs:
            xb = s * (GX + r["depth"])
            n = max(1, int(math.ceil((r["z1"] - r["z0"]) / 8.0)))
            for k in range(n):
                za = r["z0"] + (r["z1"] - r["z0"]) * k / n
                zb = r["z0"] + (r["z1"] - r["z0"]) * (k + 1) / n
                fa = r["y0a"] + (r["y0b"] - r["y0a"]) * (za - r["z0"]) / (r["z1"] - r["z0"])
                fb = r["y0a"] + (r["y0b"] - r["y0a"]) * (zb - r["z0"]) / (r["z1"] - r["z0"])
                ha, hb = min(fa + r["h"], top(za)), min(fb + r["h"], top(zb))
                if ha <= fa + 0.3 or hb <= fb + 0.3:
                    continue
                sc.quad([(xb, fa, za), (xb, fb, zb), (xb, hb, zb), (xb, ha, za)], CONCRETE_DARK if s > 0 else WEST, kind="wall",
                        two_sided=True, name="rback")
                if fa + r["h"] <= top(za) + 0.1 and fb + r["h"] <= top(zb) + 0.1:
                    sc.quad([(x, ha, za), (xb, ha, za), (xb, hb, zb), (x, hb, zb)], CONCRETE_DARK.tinted("sof", 0.8),
                            kind="under", two_sided=True, name="rsoffit")


def _mixc(a, b, t):
    a, b = a.lstrip("#"), b.lstrip("#")
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return "#%02x%02x%02x" % tuple(int(round(x + (y - x) * t)) for x, y in zip(ca, cb))


def vaults(kit, cam, rs):
    """THE PALM MARKET: two semi-elliptic glass barrels (half width 19, rise 32, spring 196) on the
    gorge floor. Painted here (not gf.glasshouse: its glow ramp is keyed to screen rows at the house
    centre, which for a camera above an 84 m vault leaves the whole roof in its dull top colour).
    The warm body sorts at each bay's far edge, the palms inside at their feet, the few ribs and
    purlins at the near side: glass you look into."""
    ph = M["palm_house"]
    NF = 18
    bay = 16.0
    zs = np.arange(ph["z0"], ph["z1"] + 0.1, bay)
    for v in ph["vaults"]:
        xc, r, rise = v["xc"], v["half_width"], v["rise"]
        ys = ph["spring_y"]

        def P(th, z):
            return (xc - r * math.cos(th), ys + rise * math.sin(th), z)
        ths = np.linspace(0, math.pi, NF + 1)
        for za, zb in zip(zs[:-1], zs[1:]):
            far = max(cam.depth(P(t, z)) for t in (0, math.pi / 2, math.pi) for z in (za, zb))
            dm = cam.depth(P(math.pi / 2, (za + zb) / 2))
            for j in range(NF):
                t0, t1 = ths[j], ths[j + 1]
                tm = (t0 + t1) / 2
                q = [P(t0, zb), P(t1, zb), P(t1, za), P(t0, za)]
                # one soft ramp per vault: glass glow at the flanks to the warm crest (fine facets,
                # no visible steps); haze per bay only
                c = _mixc("#a57844", "#e59949", math.sin(tm) ** 1.6)
                gf.quad3d(kit, cam, q, gf.hz(c, dm, 0.45), z=far + 0.06, name="ph.body")
            # palms inside (z -40..-200): 25-30 m silhouettes whose crowns fill the upper third of
            # the barrel. Licence: from 70 m above, palms standing on the market floor (y 144) would
            # project below the vault outline and behind B4M, so their feet are set on the springing.
            if -200.0 <= (za + zb) / 2 <= -40.0:
                for k in range(2):
                    if rs.rand() < 0.25:
                        continue
                    x = xc + rs.uniform(-9, 9)
                    z = rs.uniform(za + 2, zb - 2)
                    gf.palm(kit, cam, (x, 190.0, z), rs.uniform(25, 30) * 0.92,
                            kind="feather" if rs.rand() < 0.65 else "fan", lit=rs.uniform(0.1, 0.25),
                            seed=int(rs.randint(1, 9999)), lean=rs.uniform(-1.5, 1.5), crown_scale=1.1,
                            z=far + 0.03)
        # every second rib (16 m) as a thin arc; seven longitudinal bars, thin; the eaves
        dark = "#2e241c"
        for z in zs:
            pts = [P(t, z) for t in np.linspace(0, math.pi, 25)]
            d = cam.depth(P(math.pi / 2, z))
            gf.stroke3d(kit, cam, pts, 0.16, gf.hz(dark, d, 0.8), z=min(cam.depth(p) for p in pts) - 0.05)
        for t in np.arange(1, 8) * math.pi / 8:
            for za, zb in zip(zs[:-1], zs[1:]):
                pts = [P(t, za), P(t, zb)]
                d = cam.depth(P(t, (za + zb) / 2))
                gf.stroke3d(kit, cam, pts, 0.06, gf.hz("#3a2a1e", d, 0.8), z=min(cam.depth(p) for p in pts) - 0.04,
                            alpha=0.85)
        for t in (0.0, math.pi):
            for za, zb in zip(zs[:-1], zs[1:]):
                pts = [P(t, za), P(t, zb)]
                d = cam.depth(P(t, (za + zb) / 2))
                gf.stroke3d(kit, cam, pts, 0.45, gf.hz(dark, d, 0.8), z=min(cam.depth(p) for p in pts) - 0.05)
    # the glass's breath on the gorge air round it (a few soft halos, kept under 400 px)
    for z in (-150.0, -90.0, -30.0, 20.0):
        q = (0.0, 214.0, z)
        u, v, d = cam.project(q)
        if d > 1:
            kit.glow(u, v, d, min(cam.px(34.0, d), 380.0), gf.hz("#e08a3c", d, 0.5), 0.14, z=d + 30.0, sy=0.6)
    # the south gable: glazed lunes over the glowing wall, facing the halt
    zg = ph["z1"]
    for v in ph["vaults"]:
        xc, r, rise = v["xc"], v["half_width"], v["rise"]
        lune = [(xc - r * math.cos(t), ph["spring_y"] + rise * math.sin(t), zg) for t in np.linspace(0, math.pi, 13)]
        d = cam.depth((xc, 200.0, zg))
        gf.quad3d(kit, cam, lune, gf.hz("#e9aa52", d, 0.4), at="min", zoff=0.1)
        gf.quad3d(kit, cam, [(xc - r, ph["y0"], zg), (xc + r, ph["y0"], zg), (xc + r, ph["spring_y"], zg),
                             (xc - r, ph["spring_y"], zg)], gf.hz("#cf9a4c", d, 0.4), at="min", zoff=0.1)


def kiosk(sc):
    """the BRIDGE CAFE's kiosk: a low glazed pavilion on the middle of B4M (its counter faces south)"""
    sc.box(-7.0, 7.0, L4, L4 + 3.9, -7.0, -1.0, CONCRETE, name="kiosk")
    sc.box(-7.8, 7.8, L4 + 3.9, L4 + 4.6, -7.8, 0.2, FASCIA, name="kiosk_roof")
    sc.box(-7.8, 7.8, L4 + 4.6, L4 + 5.0, -0.1, 0.2, PARAPET, name="kiosk_lip", skip="b")


def piers(sc):
    """the four lift slots as plain 20 m piers proud of the gorge walls, each with a narrow tall warm
    strip (the glazed shaft) and a hot cab; LE-A's pier runs up to a blunt top that carries the gorge
    clock. The NORTH HILL train stands at the halt."""
    for L in M["lifts"]:
        s = -1 if L["at"][0] < 0 else 1
        zc = L["at"][1]
        top = L["top"] + (24.0 if L["id"] == "LE-A" else 0.0)
        x0, x1 = sorted((s * GX, s * (GX - 1.0)))
        sc.box(x0, x1, L["bottom"], top, zc - 10.0, zc + 10.0, CONCRETE if s > 0 else WEST_LIP, name="lift_pier",
               skip="b")
        xf = s * (GX - 1.03)
        warm = ("#8a5e36", "#c78a4a") if s > 0 else ("#5a3e26", "#8a5e36")
        sc.quad([(xf, L["bottom"], zc + 1.5 * s), (xf, L["bottom"], zc - 1.5 * s), (xf, L["top"], zc - 1.5 * s),
                 (xf, L["top"], zc + 1.5 * s)], warm, kind="glow", two_sided=True, name="lift_strip")
        ym = L["stops"][0]["y"] + 0.62 * (L["stops"][1]["y"] - L["stops"][0]["y"])
        xg = s * (GX - 1.06)
        sc.quad([(xg, ym, zc + 1.3 * s), (xg, ym, zc - 1.3 * s), (xg, ym + 3.1, zc - 1.3 * s), (xg, ym + 3.1, zc + 1.3 * s)],
                ("#f0b868", "#fbd690"), kind="glow", two_sided=True, name="lift_cab2")
    # the streamliner at the halt (nose north, under and beyond the canopy)
    sc.box(-2.4, 2.4, 262.4, 266.8, 80.0, 150.0, NEAR.tinted("train", 1.35), name="train", skip="b")


E_LEDGES = (L4 + 20.0, L4 + 38.0, L5 + 18.0, L5 + 34.0, L5 + 52.0, L5 + 74.0)


def ledge_runs(y, z0=-150.0, z1=48.0):
    """z intervals where a gallery ledge at height y fits on the east wall: under the hill top, clear
    of the Long Stair's recess, the L5 veranda and the speeder bay"""
    _, recs, top = _EPIECES
    ok = []
    for z in np.arange(z0, z1, 1.0):
        good = top(z) > y + 6.0
        for r in recs:
            if r["z0"] - 1.5 <= z <= r["z1"] + 1.5:
                f = r["y0a"] + (r["y0b"] - r["y0a"]) * (z - r["z0"]) / max(r["z1"] - r["z0"], 1e-6)
                if f - 3.0 < y < f + r["h"] + 3.0:
                    good = False
        for L in M["lifts"]:
            if L["at"][0] > 0 and abs(z - L["at"][1]) < 11 and L["bottom"] - 2 < y < L["top"] + 2:
                good = False
        ok.append((z, good))
    runs, a = [], None
    for z, g in ok:
        if g and a is None:
            a = z
        if not g and a is not None:
            if z - a > 6:
                runs.append((a, z - 1.0))
            a = None
    if a is not None and z1 - a > 6:
        runs.append((a, z1))
    return runs


_EPIECES = cm._wall_pieces("E")


def storeys(sc):
    """the gorge flats' galleries on the east wall: thin slabs with a planted lip, between calm concrete"""
    for y in E_LEDGES:
        for a, b in ledge_runs(y):
            sc.box(GX - 1.6, GX, y - 0.8, y, a, b, FASCIA, name="gallery")
            sc.box(GX - 1.6, GX - 1.3, y, y + 1.0, a, b, PARAPET, name="gallery_lip", skip="b")


def pilasters(sc):
    """plain shallow piers on the calm east wall, one every 24 m between the galleries (no relief)"""
    for z in np.arange(-132.0, 48.0, 24.0):
        for y0, y1 in ((L4 + 9.0, L4 + 19.2), (L4 + 20.0, L4 + 37.2), (L5 + 9.0, L5 + 17.2), (L5 + 18.0, L5 + 33.2),
                       (L5 + 34.0, L5 + 51.2), (L5 + 52.0, L5 + 73.2)):
            if _wall_ok(y0, y1, z - 1.6) and _wall_ok(y0, y1, z + 1.6):
                sc.box(GX - 1.1, GX, y0, y1, z - 1.6, z + 1.6, CONCRETE, name="pilaster", skip="b")


def washes(sc):
    # the palm house's bounce: warm on both walls just above the springing, fading to teal-dark by L5
    for z in np.arange(-195.0, 40.0, 45.0):
        sc.wash((GX - 0.5, 200.0, z), 60.0, 1.0)
        sc.wash((-GX + 0.5, 200.0, z + 20.0), 60.0, 0.8)
    # lamps under the B5S soffit (the dark bar over the frame) and on the halt platforms
    for x in (-22.0, 0.0, 22.0):
        sc.wash((x, 311.0, 109.0), 7.0, 0.5, kinds=("under", "wall"))
    for x in (-10.0, 10.0):
        sc.wash((x, 263.0, 80.0), 8.0, 0.7)
    # shop light on the gorge promenade floors and under the verandas
    for z in np.arange(-150.0, 42.0, 11.0):
        sc.wash((GX + VD - 2.0, L4 + 1.2, z + 5.5), 6.5, 0.7)
    for z in np.arange(-100.0, 40.0, 14.0):
        sc.wash((GX + VD - 2.0, L5 + 1.2, z + 7), 6.5, 0.6)
    for z in np.arange(-28.0, 40.0, 11.0):
        sc.wash((-GX - VD + 2.0, L4 + 1.2, z + 5.5), 6.5, 0.6)
    # the bridge cafe
    sc.wash((0.0, L4 + 1.0, 1.5), 9.0, 0.9)
    for x in (-27.0, 27.0):
        sc.wash((x, L4 + 1.0, 6.0), 5.0, 0.6)
    # the Long Stair: bollard pools on the flights
    for z in np.arange(-110.0, 60.0, 22.0):
        y = diag_y(z)
        sc.wash((GX + 2.0, y + 1.0, z), 3.5, 0.6)
        sc.wash((GX + VD - 2.5, y + 3.0, z + 5.5), 7.5, 1.0, kinds=("under", "wall"))
    # bridges far up the gorge
    for zc, y in ((-162.0, L4), (-115.0, L5)):
        for x in (-20.0, 20.0):
            sc.wash((x, y + 1.0, zc), 5.0, 0.6)


def diag_y(z):
    d = [q for q in M["diagonals"] if q["wall"] == "E"][0]
    return d["y_foot"] + (d["y_head"] - d["y_foot"]) * (z - d["z_foot"]) / (d["z_head"] - d["z_foot"])



# ---------------------------------------------------------------------------------------------
# wall cover: gk3d nudges its pieces' painter's z so the exact order holds, and on the long gorge
# walls that pushes a piece's z far in front of its true depth. Things fixed on a wall (windows,
# loggias, vines, lamps, the clock) therefore take their z from the wall piece that covers them.
# ---------------------------------------------------------------------------------------------
_COVER = []
COVER_NAMES = ("gorge_wall_W", "gorge_wall_E", "rback", "rsoffit", "recess_end", "recess_floor", "recess_parapet",
               "pilaster", "gallery", "gallery_lip", "lift_slot", "lift_balcony", "lift_balcony_parapet", "lift_pier",
               "bridge_B4M")


def onwall(kit, zt, fn, *a, **kw):
    """call a gkflora painter that has no z parameter and move what it painted to painter's z zt
    (keeping its own internal order)"""
    n0 = len(kit.parts)
    r = fn(*a, **kw)
    new = kit.parts[n0:]
    if new:
        zmax = max(p["z"] for p in new)
        for p in new:
            p["z"] = zt - (zmax - p["z"])
    return r


def set_cover(kit):
    from matplotlib.path import Path
    _COVER.clear()
    for part in kit.parts:
        nm = str(part.get("name") or "")
        if nm.startswith(COVER_NAMES):
            for poly in part["polys"]:
                if len(poly) > 2:
                    us = [q[0] for q in poly]
                    vs = [q[1] for q in poly]
                    _COVER.append((min(us), min(vs), max(us), max(vs), Path(poly), part["z"]))


def wz(cam, p, z):
    """painter's z for a thing fixed on a gorge wall at world point p (default z)"""
    u, v, d = cam.project(p)
    if not (d > 0.5 and math.isfinite(u)):
        return z
    zc = [c[5] for c in _COVER if c[0] <= u <= c[2] and c[1] <= v <= c[3] and c[4].contains_point((u, v))]
    return min(z, min(zc) - 0.05) if zc else z

# ---------------------------------------------------------------------------------------------
# life
# ---------------------------------------------------------------------------------------------
GE4_SHOPS = [(-150, -140), (-136, -126), (-122, -111), (-107, -97), (-93, -82), (-78, -68), (-64, -53), (-49, -38),
             (-34, -23), (-19, -8), (-4, 8), (12, 23), (27, 38)]


def shops(kit, cam, rs):
    xb = GX + VD - 0.02
    for i, (za, zb) in enumerate(GE4_SHOPS):
        big = (zb - za) > 11
        awn = "maroon" if i % 3 == 0 else ("slate" if i % 3 == 1 else None)
        gf.shopfront(kit, cam, (xb, L4, zb), (xb, L4, za), height_m=4.4 if big else 4.0, awning=awn,
                     inside=("cafe", "display", "figures")[i % 3], seed=100 + i, door=not big, wash=False)
    for i, za in enumerate(np.arange(-104.0, 40.0, 14.0)):
        if -60 < za < -30:
            continue
        gf.shopfront(kit, cam, (xb, L5, za + 11), (xb, L5, za), height_m=4.0, awning="maroon" if i % 2 else "slate",
                     inside=("display", "cafe")[i % 2], seed=200 + i, wash=False)
    xw = -GX - VD + 0.02
    for i, (za, zb) in enumerate(((-28, -18), (-14, -4), (0, 11))):
        gf.shopfront(kit, cam, (xw, L4, za), (xw, L4, zb), height_m=4.0, awning="maroon" if i % 2 else None,
                     inside="display", seed=300 + i, wash=False)
    # lanterns on the veranda piers between shops
    for za, zb in GE4_SHOPS[::2]:
        gf.lantern(kit, cam, (xb - 0.15, L4 + 3.4, zb + 1.8), 0.7)


def deck_joints(kit, cam):
    """the bridge deck's paving: faint joints every 3 m across, every 8 m along (the flat floor needs a grain)"""
    for z in ():
        d = cam.depth((0.0, L4, z))
        gf.stroke3d(kit, cam, [(-39.5, L4 + 0.01, z), (39.5, L4 + 0.01, z)], 0.07, gf.hz("#2a2e30", d),
                    z=cam.depth((-39.5, L4, z)) + 0.3, min_px=0.8)
    for x in np.arange(-38.0, 39.0, 4.0):
        d = cam.depth((x, L4, 0.0))
        gf.stroke3d(kit, cam, [(x, L4 + 0.01, -11.5), (x, L4 + 0.01, 11.5)], 0.07, gf.hz("#2a2e30", d),
                    z=cam.depth((x, L4, -11.5)) + 0.3, min_px=0.8)


def kiosk_life(kit, cam):
    """the BRIDGE CAFE: the kiosk with its maroon awning facing south, one 20 m cluster of tables and
    umbrellas in front of it, two potted palms, lanterns (the deck is a band, not a plaza)"""
    gf.shopfront(kit, cam, (-6.6, L4, -0.98), (6.6, L4, -0.98), height_m=3.4, awning="maroon", inside="cafe",
                 door=False, lamp=True, seed=7, wash=False)
    k = 0
    for x in np.arange(-9.0, 10.0, 4.4):
        for z in (3.0, 6.6):
            xx = x + (2.2 if z > 5 else 0.0)
            if xx > 10.5:
                continue
            gf.cafe_table(kit, cam, (xx, L4, z), seats=2, seed=k, occupied=0.75)
            if k % 2 == 0:
                gf.umbrella(kit, cam, (xx, L4, z), 1.4)
            k += 1
    for x in (-16.0, 16.0):
        gf.planter(kit, cam, (x - 0.8, L4, 4.0), (x + 0.8, L4, 4.0), h_m=0.9, depth_m=1.4)
        gf.palm(kit, cam, (x, L4 + 0.9, 3.3), 5.5, "feather" if x < 0 else "fan", lit=0.8, seed=int(x) + 90)
        gf.uplight(kit, cam, (x, L4 + 1.0, 3.8), 2.0, 0.8)
    for x in (-7.3, 7.3):
        gf.lantern(kit, cam, (x, L4 + 2.8, -0.6), 0.6)


def bridge_band(kit, cam, rs, y, zs, sd, palms=(), vine_d=(2.0, 6.0), lamps=(-20.0, 20.0), lit=0.4, gap=None):
    """a bridge's south parapet: a planter trough of ferns and bushes on the deck behind it, a few
    palms, sparse vines over the south fascia (none across the sign gap)"""
    for j, x in enumerate(np.arange(-37.5, 38.0, 2.6)):
        if rs.rand() < 0.3:
            continue
        if rs.rand() < 0.5:
            gf.bush(kit, cam, (x, y + 1.0, zs - 1.0), 2.2, 1.4, lit=lit, seed=sd + j)
        else:
            gf.fern(kit, cam, (x, y + 1.0, zs - 1.0), 1.2, lit=lit, seed=sd + j)
        if rs.rand() < 0.15:
            gf.flowers(kit, cam, (x, y + 1.5, zs - 0.8), 0.8, seed=sd + 50 + j)
    for x, h in palms:
        gf.palm(kit, cam, (x, y + 1.0, zs - 1.2), h, "feather" if x < 0 else "fan", lit=lit, seed=sd + int(x))
        gf.uplight(kit, cam, (x, y + 1.1, zs - 0.8), 2.5, 0.8)
    for x in lamps:
        gf.lantern(kit, cam, (x, y + 2.0, zs + 0.3), 0.8)
    runs = [(-40.0, 40.0)] if gap is None else [(-40.0, -gap), (gap, 40.0)]
    for a, b in runs:
        for xa in np.arange(a, b - 0.1, 10.0):
            if rs.rand() < 0.35:
                continue
            xb = min(xa + rs.uniform(4.0, 8.0), b)
            gf.vines(kit, cam, (xa, y + 1.1, zs + 0.08), (xb, y + 1.1, zs + 0.08), drop_m=vine_d, seed=sd + int(xa) + 300,
                     density=0.6, lit=lit + 0.15)


def gardens(kit, cam, rs):
    # the bridges, near to far: B5S (overhead: its vine fringe and pendant lamps), B4M (the cafe:
    # its south trough, vines only clear of the sign), B5N and B4N (troughs, palms, sparse vines)
    for xa in np.arange(-40.0, 40.0, 8.0):
        if rs.rand() < 0.2:
            continue
        gf.vines(kit, cam, (xa, 313.0, 105.9), (xa + rs.uniform(4.0, 8.0), 313.0, 105.9), drop_m=(2.0, 7.0),
                 seed=2000 + int(xa), density=0.8, lit=0.3)
    for x in (-22.0, 0.0, 22.0):
        gf.stroke3d(kit, cam, [(x, 313.0, 109.0), (x, 310.6, 109.0)], 0.05, "#16191b")
        gf.lantern(kit, cam, (x, 310.0, 109.0), 0.9)
    bridge_band(kit, cam, rs, L4, 12.0, 500, palms=((-30.0, 7.0), (28.0, 6.5)), lit=0.75, gap=15.0,
                vine_d=(1.5, 5.0))
    bridge_band(kit, cam, rs, L5, -106.0, 40, palms=((-31.0, 8.5), (-4.0, 7.0), (24.0, 9.0)), lit=0.35)
    bridge_band(kit, cam, rs, L4, -153.0, 30, palms=((-26.0, 7.0), (12.0, 7.5)), lit=0.45)
    # east wall veranda lips: the lip planter on the parapet line, the vine curtain over the wall below
    for y, z0, z1, sd in ((L4, -152.0, 42.0, 600), (L5, -105.0, 105.0, 700)):
        z = z0
        k = 0
        while z < z1 - 3:
            zb = min(z + rs.uniform(10, 18), z1)
            gf.garden_bed(kit, cam, (GX + 0.15, y + 1.1, zb), (GX + 0.15, y + 1.1, z), depth_m=1.2, seed=sd + k,
                          palms=int(rs.rand() < 0.55), lit=0.85, palm_h=(4.5, 7.5), vines=False, facing=(-1, 0),
                          h_m=0.6, flowers_n=int(rs.rand() < 0.6))
            z = zb + rs.uniform(1.0, 3.0)
            k += 1
        for za in np.arange(z0, z1, 12.0):
            zb = min(za + 12.0, z1)
            q = (GX - 0.05, y - 2.0, (za + zb) / 2)
            gf.vines(kit, cam, (GX - 0.05, y - 0.1, za), (GX - 0.05, y - 0.1, zb), drop_m=(3.0, 14.0), seed=sd + 50 + int(za),
                     density=0.75, lit=0.6, z=wz(cam, q, cam.depth(q)))
    # the long curtains down the sheer wall below the gorge promenade (into the palm house glow)
    for za, zb, sd in ((-140.0, -112.0, 1), (-92.0, -70.0, 2), (-30.0, -8.0, 3), (16.0, 40.0, 4)):
        q = (GX - 0.06, L4 - 5.0, (za + zb) / 2)
        gf.vines(kit, cam, (GX - 0.06, L4 - 3.0, za), (GX - 0.06, L4 - 3.0, zb), drop_m=(10.0, 26.0), seed=800 + sd,
                 density=0.7, lit=0.55, z=wz(cam, q, cam.depth(q)))
    # Long Stair: planters along its parapet line and a curtain below it
    for z in np.arange(-100.0, 50.0, 30.0):
        y = diag_y(z)
        gf.vines(kit, cam, (GX - 0.05, y - 0.1, z - 12), (GX - 0.05, diag_y(z + 10), z + 10), drop_m=(2.0, 7.0),
                 seed=900 + int(z), density=0.6, lit=0.6)
    # the gorge flats' galleries: short planted runs on the lip, long curtains, calm gaps between
    k = 0
    for y in E_LEDGES:
        for a, b in ledge_runs(y):
            z = a + rs.uniform(0, 6)
            while z < b - 6:
                zb = min(z + rs.uniform(8, 16), b)
                if rs.rand() < 0.75:
                    q = (GX, y - 2.0, (z + zb) / 2)
                    gf.vines(kit, cam, (GX - 1.65, y - 0.4, z), (GX - 1.65, y - 0.4, zb), drop_m=(3.0, 11.0),
                             seed=1200 + k, density=0.8, lit=0.45, z=wz(cam, q, cam.depth(q)))
                    for zz in np.arange(z + 1.0, zb, 2.6):
                        if rs.rand() < 0.6:
                            gf.fern(kit, cam, (GX - 1.0, y + 1.0, zz), 1.0, lit=0.25, seed=1300 + k + int(zz))
                z = zb + rs.uniform(6, 16)
                k += 1
    # west wall (the dark slab at the left edge): vines over its veranda lips, dim; the near curtains
    # from the L5 veranda frame the left edge of the picture
    for za, zb, y, dr, sd in ((-70.0, -50.0, L5 - 0.1, (14.0, 34.0), 43), (-30.0, -12.0, L5 - 0.1, (10.0, 30.0), 45),
                              (-40.0, -22.0, L4 + 34.0, (6.0, 18.0), 44)):
        zz = wz(cam, (-GX, y - 1.0, (za + zb) / 2), cam.depth((-GX, y, zb)) - 5.0)
        gf.vines(kit, cam, (-GX + 0.3, y, za), (-GX + 0.3, y, zb), drop_m=dr, seed=sd, density=1.5, lit=0.3, z=zz)
    for y, z0, z1, sd in ((L4 - 0.1, -30.0, 42.0, 41), (L5 - 0.1, -30.0, 60.0, 42)):
        for za in np.arange(z0, z1, 12.0):
            q = (-GX, y - 2.0, za + 6.0)
            gf.vines(kit, cam, (-GX + 0.3, y, za), (-GX + 0.3, y, min(za + 12.0, z1)), drop_m=(3.0, 12.0),
                     seed=sd + int(za), density=0.9, lit=0.33, z=wz(cam, q, cam.depth(q)))
    for z0, z1, sd in ((-28.0, -8.0, 1), (0.0, 20.0, 2), (26.0, 40.0, 3)):
        gf.garden_bed(kit, cam, (-GX - 0.15, L4 + 1.1, z0), (-GX - 0.15, L4 + 1.1, z1), depth_m=1.2, seed=1000 + sd,
                      palms=1, lit=0.6, palm_h=(4.5, 6.5), vines=False, facing=(1, 0), h_m=0.6)


LOGGIA_ROWS = ((L4 + 22.0, 11.0), (L4 + 40.0, 11.0), (L5 + 20.0, 11.0), (L5 + 36.0, 12.0), (L5 + 54.0, 13.0),
               (L4 + 22.0, 7.5))


def _wall_ok(y0, y1, z):
    _, recs, top = _EPIECES
    if top(z) < y1 + 3:
        return False
    for r in recs:
        if r["z0"] - 2 <= z <= r["z1"] + 2:
            f = r["y0a"] + (r["y0b"] - r["y0a"]) * (z - r["z0"]) / max(r["z1"] - r["z0"], 1e-6)
            if f - 2.0 < y1 and y0 < f + r["h"] + 2.0:
                return False
    for L in M["lifts"]:
        if L["at"][0] > 0 and abs(z - L["at"][1]) < 12 and L["bottom"] - 2 < y1 and y0 < L["top"] + 2:
            return False
    return True


def _west_ok(y0, y1, z):
    _, recs, top = cm._wall_pieces("W")
    if top(z) < y1 + 3:
        return False
    for r in recs:
        if r["z0"] - 2 <= z <= r["z1"] + 2:
            f = r["y0a"] + (r["y0b"] - r["y0a"]) * (z - r["z0"]) / max(r["z1"] - r["z0"], 1e-6)
            if f - 2.0 < y1 and y0 < f + r["h"] + 2.0:
                return False
    for L in M["lifts"]:
        if L["at"][0] < 0 and abs(z - L["at"][1]) < 12 and L["bottom"] - 2 < y1 and y0 < L["top"] + 2:
            return False
    return True


def windows(kit, cam, rs):
    """the gorge flats: tall lit loggia slots in three loose groups on the calm east wall (no frames, no
    dark screens, no hanging slabs: plain concrete between), and four on the dark west slab.
    gf.window has no z: each one is moved onto its wall piece's painter's z (onwall / wz)."""
    groups = [(L4 + 22.0, (-104.0, -101.6, -92.0)), (L4 + 40.0, (-12.0, -9.6, 2.0, 4.4)),
              (L5 + 22.0, (-24.0, -21.6, -12.0)), (L5 + 40.0, (24.0, 26.4))]
    i = 0
    for y0, zs in groups:
        for z in zs:
            h = 5.2 if (i % 3) else 4.4
            w = 1.4
            if not (_wall_ok(y0, y0 + h, z) and _wall_ok(y0, y0 + h, z + w)):
                continue
            x = GX - 0.03
            p = (x, y0 + h / 2, z + w / 2)
            zz = wz(cam, p, cam.depth(p) - 5.0)
            onwall(kit, zz, gf.window, kit, cam, (x, y0, z), (0, 0, 1), w_m=w, h_m=h, lit=(i % 4 != 3), seed=40 + i)
            i += 1
    k = 0
    for y0, zs in ((L4 + 26.0, (70.0, 67.6)), (L5 + 30.0, (20.0, 17.6))):
        for z in zs:
            h, w = 5.0, 1.4
            if not (_west_ok(y0, y0 + h, z) and _west_ok(y0, y0 + h, z - w)):
                continue
            x = -GX + 0.03
            p = (x, y0 + h / 2, z - w / 2)
            zz = wz(cam, p, cam.depth(p) - 5.0)
            onwall(kit, zz, gf.window, kit, cam, (x, y0, z), (0, 0, -1), w_m=w, h_m=h, lit=True, seed=80 + k)
            k += 1


def clock(kit, cam):
    """the gorge clock on the blunt top of the LE-A lift pier (east wall, z 52), over the gorge
    promenade: a dark backing panel 1.3 x the dial, a bronze ring, a lit dial, a lantern each side"""
    L = [q for q in M["lifts"] if q["id"] == "LE-A"][0]
    zc0 = L["at"][1]
    x = GX - 1.05
    c = (x, L["top"] + 12.5, zc0)
    d = cam.depth(c)
    zz = wz(cam, c, d - 5.2)
    R = 4.0
    P = R * 1.3

    def ring(r, n=40):
        return [(c[0], c[1] + r * math.sin(t), c[2] + r * math.cos(t)) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    gf.quad3d(kit, cam, [(x, c[1] - P, zc0 - P), (x, c[1] - P, zc0 + P), (x, c[1] + P, zc0 + P), (x, c[1] + P, zc0 - P)],
              gf.hz("#1e262b", d), z=zz)
    gf.quad3d(kit, cam, ring(R + 0.55), gf.hz("#8a6a3e", d, 0.7), z=zz - 0.005)
    gf.quad3d(kit, cam, ring(R), gf.hz("#ecd39a", d, 0.4), z=zz - 0.01, emissive=True)
    for k in range(12):
        t = 2 * math.pi * k / 12
        a = (c[0] - 0.01, c[1] + (R - 0.3) * math.sin(t), c[2] + (R - 0.3) * math.cos(t))
        b = (c[0] - 0.01, c[1] + (R - 0.9) * math.sin(t), c[2] + (R - 0.9) * math.cos(t))
        gf.stroke3d(kit, cam, [a, b], 0.2, gf.hz("#2a2420", d), z=zz - 0.02)
    for ang, Lh, w in ((math.radians(62), 2.4, 0.32), (math.radians(-28), 3.4, 0.2)):
        gf.stroke3d(kit, cam, [(c[0] - 0.02, c[1], c[2]), (c[0] - 0.02, c[1] + Lh * math.sin(ang), c[2] - Lh * math.cos(ang))],
                    w, gf.hz("#2a2420", d), z=zz - 0.03)
    u, v, _ = cam.project(c)
    kit.glow(u, v, d, cam.px(7.0, d), gf.hz("#e59949", d, 0.5), 0.22, z=zz + 0.02)
    for dz in (-P - 1.4, P + 1.4):
        p = (x - 0.3, c[1] - 1.0, zc0 + dz)
        gf.lantern(kit, cam, p, 1.1, z=zz - 0.04)


# block letters on a 3 x 5 grid (1 = stroke cell), after cleft_hero.sign
FONT = {
    "B": ["110", "101", "110", "101", "110"], "R": ["110", "101", "110", "101", "101"],
    "I": ["111", "010", "010", "010", "111"], "D": ["110", "101", "101", "101", "110"],
    "G": ["111", "100", "101", "101", "111"], "E": ["111", "100", "110", "100", "111"],
    "C": ["111", "100", "100", "100", "111"], "A": ["111", "101", "111", "101", "101"],
    "F": ["111", "100", "110", "100", "100"], " ": ["000", "000", "000", "000", "000"],
}


def sign(kit, cam, text, xc, yb, z, h, col="#ffd48a"):
    """a lit sign of block letters on a south face (z), centred at xc, baseline yb, letters h m tall"""
    cw = h / 5.0
    adv = cw * 4.0
    x = xc - adv * len(text) / 2 + cw * 0.5
    pc = (xc, yb + h / 2, z)
    d = cam.depth(pc)
    zz = wz(cam, pc, d - 3.0)
    u0, v0, _ = cam.project(pc)
    kit.glow(u0, v0, d, cam.px(adv * len(text) * 0.55, d), "#e59949", 0.3, z=zz + 0.01, sy=0.25)
    for ch in text:
        for r, row in enumerate(FONT.get(ch, FONT[" "])):
            for cc, bit in enumerate(row):
                if bit != "1":
                    continue
                xa, ya = x + cc * cw, yb + (4 - r) * cw
                gf.quad3d(kit, cam, [(xa, ya, z), (xa + cw, ya, z), (xa + cw, ya + cw, z), (xa, ya + cw, z)],
                          col, z=zz - 0.01, emissive=True)
        x += adv


def halt_life(kit, cam):
    """the NORTH HILL halt's open north end at the foot of the frame: the train's lit window band,
    lamps and planters on the platform ends, waiting figures"""
    d = cam.depth((-2.45, 265.0, 88.0))
    for za in np.arange(81.0, 150.0, 3.2):
        q = [(-2.45, 264.0, za + 2.6), (-2.45, 264.0, za), (-2.45, 265.6, za), (-2.45, 265.6, za + 2.6)]
        gf.quad3d(kit, cam, q, gf.hz("#e8a85a", d, 0.4), z=cam.depth((-2.45, 265.0, za + 2.6)) - 0.1, emissive=True)
    for x in (-13.0, -6.0, 6.0, 13.0):
        gf.lantern(kit, cam, (x, 265.0, 74.0), 0.9)
    for x0, x1, fx in ((-15.5, -7.0, -1), (7.0, 15.5, 1)):
        gf.garden_bed(kit, cam, (x0, 262.0, 72.6), (x1, 262.0, 72.6), depth_m=1.4, seed=int(x0) + 700, palms=1, lit=0.8,
                      palm_h=(4.0, 5.5), vines=False, facing=(0, -1), flowers_n=1)
    for x, z, fl in ((-11.0, 78.0, 0), (-9.0, 84.0, 1), (-5.0, 80.0, 0), (9.5, 79.0, 1), (12.0, 86.0, 0), (5.0, 90.0, 1)):
        gf.person(kit, cam, (x, 262.0, z), "walker", flip=bool(fl))


def pendants(kit, cam):
    """lamps hung under the L5 veranda's soffit, one per shop bay"""
    for z in np.arange(-100.0, 104.0, 14.0):
        if -58 < z < -32:
            continue
        p = (GX + 3.0, L5 + 7.6, z)
        gf.stroke3d(kit, cam, [(GX + 3.0, L5 + 9.0, z), (GX + 3.0, L5 + 8.0, z)], 0.05, "#16191b")
        gf.lantern(kit, cam, p, 0.7, z=wz(cam, p, cam.depth(p)))


def west_life(kit, cam, rs):
    """the dark west slab: vine curtains from its L4 lip and two short galleries (its lift strips and
    its four lit slots are painted in piers() and windows())"""
    for za, zb, y, dr, sd in ((-150.0, -118.0, L4 - 0.1, (4.0, 16.0), 51), (-100.0, -62.0, L4 - 0.1, (4.0, 18.0), 52),
                              (-26.0, 0.0, L4 - 0.1, (6.0, 20.0), 53), (-140.0, -104.0, L4 + 26.0, (3.0, 12.0), 54),
                              (-84.0, -58.0, L4 + 48.0, (4.0, 16.0), 55), (-130.0, -110.0, L5 + 14.0, (4.0, 14.0), 56),
                              (-34.0, -8.0, L4 + 30.0, (4.0, 14.0), 57), (30.0, 62.0, L4 + 34.0, (4.0, 16.0), 58),
                              (76.0, 100.0, L5 - 0.1, (6.0, 22.0), 59)):
        zz = wz(cam, (-GX, y - 1.0, (za + zb) / 2), cam.depth((-GX, y, zb)) - 5.0)
        gf.vines(kit, cam, (-GX + 0.3, y, za), (-GX + 0.3, y, zb), drop_m=dr, seed=sd, density=1.4, lit=0.32, z=zz)
        if y > L4:
            d = cam.depth((-GX, y, (za + zb) / 2))
            gf.quad3d(kit, cam, [(-GX + 1.2, y - 0.6, za), (-GX + 1.2, y - 0.6, zb), (-GX + 1.2, y, zb), (-GX + 1.2, y, za)],
                      gf.hz("#1c2327", d), z=zz + 0.05)


def stair_lamps(kit, cam):
    for z in np.arange(-115.0, 60.0, 10.0):
        if -52 < z < -38:
            continue
        y = diag_y(z)
        p = (GX + VD - 0.2, y + 4.2, z)
        gf.lantern(kit, cam, p, 0.9, z=wz(cam, p, cam.depth(p)))


def landings():
    """the east Long Stair's landings: (z_far_end, y) for each landing between its flights"""
    d = [q for q in M["diagonals"] if q["wall"] == "E"][0]
    n, r, _, run = cm.flights_for(d["y_head"] - d["y_foot"])
    out = []
    z, y = d["z_foot"], d["y_foot"]
    for k in range(n - 1):
        z -= run
        y += r
        out.append((z, y))
        z -= cm.LANDING
    return out


def bollards(kit, cam):
    """lit bollards in pairs on every third landing of THE LONG STAIR (groups, never a ribbon)"""
    for k, (z, y) in enumerate(landings()):
        if k % 3 != 1:
            continue
        for x in (GX + 1.3, GX + 12.7):
            gf.bollard(kit, cam, (x, y, z - 1.0), 0.9)
            gf.bollard(kit, cam, (x, y, z - 3.0), 0.9)


def people(kit, cam, rs):
    # the bridge cafe: seated (cafe_table) and a few walkers; standing at the south parapet
    for x, z, fl, kind in ((-13.0, 5.0, 0, "walker"), (12.5, 8.0, 1, "walker"), (-24.0, 10.6, 1, "bridge"),
                           (-21.5, 10.7, 0, "bridge"), (22.0, 10.6, 1, "bridge"), (30.0, 6.0, 0, "walker"),
                           (-32.0, 3.0, 1, "walker"), (3.0, 0.6, 0, "walker")):
        gf.person(kit, cam, (x, L4, z), kind, flip=bool(fl))
    # the gorge promenade (east), its upper veranda, the Long Stair
    for z, fl in ((-140, 0), (-118, 1), (-95, 0), (-71, 1), (-55, 0), (-32, 1), (-12, 0), (6, 1), (20, 0), (33, 1)):
        gf.person(kit, cam, (GX + 4.0 + rs.uniform(0, 5), L4, z), "walker", flip=bool(fl))
    for z, fl in ((-90, 1), (-40, 0), (-10, 1), (30, 0), (62, 1), (84, 0)):
        gf.person(kit, cam, (GX + 5.0, L5, z), "walker", flip=bool(fl))
    for z, fl in ((-96, 0), (-70, 1), (-30, 1), (-21, 0), (-8, 0), (9, 0), (25, 1), (44, 0), (70, 1), (96, 0)):
        gf.person(kit, cam, (GX + 6.0, diag_y(z), z), "stairs", flip=bool(fl))
    # the bridges: B5N (heads and shoulders over the parapet), B4N
    for x, fl in ((-26, 0), (-23.5, 1), (8, 0), (29, 1)):
        gf.person(kit, cam, (x, L5, -106.9), "bridge", flip=bool(fl))
    for x, fl in ((-18, 1), (-4, 0), (12, 0), (14, 1)):
        gf.person(kit, cam, (x, L4, -154.0), "bridge", flip=bool(fl))
    # west veranda
    for z, fl in ((-20, 0), (5, 1), (30, 0)):
        gf.person(kit, cam, (-GX - 5.0, L4, z), "walker", flip=bool(fl))


def run(fast=False, study=False):
    t0 = time.time()
    kit = Kit("city", ss=1 if (fast or study) else 3)
    cam = Cam(**CAM)
    backdrop(kit, cam, seed=4, viaduct=True, viaduct_d=1400.0, viaduct_span=(120.0, 760.0), viaduct_row=cam.v0 + 70,
             lift=-70.0)
    sc = Scene(kit, cam, haze=1.0, split_m=10.0, lit_y=200.0, black_y=130.0, light_yaw=10.0)
    massing(sc)
    if not study:
        kiosk(sc)
        piers(sc)
        storeys(sc)
        pilasters(sc)
        washes(sc)
    st = sc.flush()
    set_cover(kit)
    vaults(kit, cam, np.random.RandomState(9))
    if not study:
        rs = np.random.RandomState(5)
        shops(kit, cam, rs)
        deck_joints(kit, cam)
        kiosk_life(kit, cam)
        gardens(kit, cam, rs)
        windows(kit, cam, rs)
        clock(kit, cam)
        sign(kit, cam, "BRIDGE CAFE", 0.0, L4 - 2.55, 12.03, 2.0)
        halt_life(kit, cam)
        bollards(kit, cam)
        stair_lamps(kit, cam)
        pendants(kit, cam)
        west_life(kit, cam, rs)
        people(kit, cam, rs)
    # guard: a light whose centre sits almost in the camera plane paints a frame-wide halo
    keep = []
    for part in kit.parts:
        if part.get("blend") == "add" and part.get("polys"):
            us = [q[0] for poly in part["polys"] for q in poly]
            if max(us) - min(us) > 2600:
                continue
        keep.append(part)
    kit.parts = keep
    name = "cleft_place" + ("_study" if study else ("_fast" if fast else ""))
    path = os.path.join(OUT, name + ".png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    run(fast="--fast" in sys.argv, study="--study" in sys.argv)
