#!/usr/bin/env python3
"""gkflora.py -- THE GARDENS paint kit, planting-and-life half (everything that is not concrete).

Sister module: gk3d.py (the concrete solids). Shared camera contract: cam.py. Painter: the
frozen tools/layerkit.py Kit. Every function takes (kit, cam, ...) and WORLD points in metres
(x east, y up, z south); it projects them with the cam, so the same call sits right in any view.

Plants are flat camera-facing cut-outs (like stage flats) built from polygons: a plant's whole
shape lives in the vertical plane through its base point that faces the camera, measured in
metres there and scaled by f/d. Planters, awnings, floor washes and the glass house are true
3D polygons (cam.poly). Colours are FINAL screen colours (kit fog weight 0); depth haze is this
module's own small aerial perspective, hz(colour, d), toward the canyon haze #3d5361.

LIGHT MODEL (painted): a concealed uplight at a plant's foot lights the lower fronds and leaf
undersides olive-yellow (#636129 .. #867f2d); upper / outer leaves stay shadow green (#252c1f ..
#343924); lit=0 gives a dark silhouette (against the sky or a lit glass wall). Lit panes are
brighter at the bottom. Halos are small additive radials; washes are soft, never hard pools.

PAINTER'S ORDER: every part sorts at its own depth z (far first). A plant sorts at the depth of
its base; tiny offsets (1e-4 m) order its own pieces. In a garden bed the planter's front face
sorts just in front of the plants, so the trunks and stems vanish into the trough. Long beds
are cut into segments and the palm house into bays, each sorting at its own depth. In a gk3d
Scene, light floors with Scene.wash and call shopfront(..., wash=False) (README.md, section 6).

API (all lengths metres, points world (x, y, z))
    palm(kit, cam, p_base, height_m, kind="feather"|"fan"|"banana", lit=0.0, seed=0, lean=0.0)
    bush(kit, cam, p_base, w_m, h_m, lit=0.0, seed=0)
    fern(kit, cam, p_base, r_m, lit=0.0, seed=0)
    vines(kit, cam, p0, p1, drop_m=(1.5, 5.0), seed=0, density=1.0, lit=0.55)
    flowers(kit, cam, p, w_m, seed=0)
    planter(kit, cam, p0, p1, h_m=0.8, depth_m=1.2, ends=(True, True), facing=None)  -> dict
        facing=(x, z): outward normal of the front (a terrace edge); right from any camera
    uplight(kit, cam, p, reach_m=2.5, strength=1.0)
    garden_bed(kit, cam, p0, p1, depth_m=2.0, seed=0, palms=1, lit=0.7, vines=True, h_m=0.8,
               palm_h=(4.5, 7.0), flowers_n=None, palm_kinds=..., vine_drop=(1.5, 4.5), seg_m=4.5,
               facing=None)    long beds are built as seg_m segments, each sorting at its own depth
    shopfront(kit, cam, p_bl, p_br, height_m=3.6, awning="maroon"|"slate"|None, lamp=True,
              door=True, inside="display"|"cafe"|"figures"|"empty", seed=0)
    window(kit, cam, p_bl, right, w_m=1.4, h_m=3.2, lit=True, seed=0)
    lantern(kit, cam, p, h_m=0.9) / bollard(kit, cam, p, h_m=1.0)
    umbrella(kit, cam, p, r_m=1.6) / cafe_table(kit, cam, p, seats=2, seed=0)
    glasshouse(kit, cam, x0, x1, z0, z1, y0, wall_h=9.0, vault_r=None, axis="x", bays=8,
               palms_inside=True, seed=0)
    person(kit, cam, p_feet, kind="walker", flip=False, h_m=None)
helpers
    hz(colour, d, k=1) / set_haze(colour, length_m)    aerial perspective used by every function
        (the same curve as gk3d.Scene: counted from 60 m, ~4 % at 100 m, ~0.4 at 500 m)
    stroke3d(kit, cam, pts3, w_m, colour, ...)          a thin bar / rail along a world polyline
    quad3d(kit, cam, pts3, fill, ...)                   any world polygon as one flat part
    leaf_ramp(b)                                         foliage colour for brightness b in 0..1
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np


def _rng(seed):
    """a seeded generator; any int works (negative seeds wrap)"""
    return np.random.RandomState(int(seed) % (2 ** 32))

_HERE = os.path.dirname(os.path.abspath(__file__))
_TOOLS = os.path.join(os.path.dirname(os.path.dirname(_HERE)), "tools")
for _p in (_TOOLS, _HERE):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from layerkit import rgb, hexc, mix, mul, radial, linear, ellipse_pts  # noqa: E402

# ---------------------------------------------------------------------------------------------
# palette (measured on the owner's reference, see the task brief)
# ---------------------------------------------------------------------------------------------
HAZE = "#3d5361"
INK = "#0a0f13"
LEAF = [(0.00, "#1f2622"), (0.14, "#252c1f"), (0.28, "#2c3221"), (0.42, "#343924"),
        (0.58, "#494b27"), (0.76, "#636129"), (1.00, "#867f2d")]
LEAF_BACK = "#1f2726"                     # fronds seen against light
CONC = {"shadow": "#2a2c2c", "shadow2": "#3a3c3d", "lit": "#454546", "lit2": "#53504f",
        "wash": "#5a5049", "wash2": "#6e5e50", "wash3": "#745d4e", "fascia": "#2d3535",
        "deep": "#10191e"}
WARM = {"dim": "#825c37", "mid": "#ab7442", "lamp": "#e59949", "hot": "#eba04c", "core": "#fcd16f",
        "shop": "#dd873f", "glass": "#a57844", "floor": "#69573b"}
AWNING = {"maroon": ("#6a3d39", "#4b2a28", "#58302d"), "slate": ("#5d514b", "#3f3733", "#4a403b")}
FLOWER = ("#904846", "#553127", "#a5554f")
UMBRELLA = ("#d6c2a2", "#b9a284", "#e3b277")

# the same curve as gk3d.Scene (city fog counted from haze_from = 60 m): ~4 % at 100 m, ~0.4 at 500 m
_H = {"color": HAZE, "d0": 60.0, "len": 900.0, "max": 0.82}


def set_haze(color=None, length_m=None, d0=None, max_amount=None):
    """Change the aerial perspective all functions use (keep it equal to gk3d's)."""
    if color:
        _H["color"] = color
    if length_m:
        _H["len"] = float(length_m)
    if d0 is not None:
        _H["d0"] = float(d0)
    if max_amount is not None:
        _H["max"] = float(max_amount)


def haze_amount(d):
    return min(_H["max"], 1.0 - math.exp(-max(0.0, d - _H["d0"]) / _H["len"]))


def hz(c, d, k=1.0):
    """colour c seen at depth d (k < 1 for self-lit things: they cut through the haze)."""
    return mix(c, _H["color"], haze_amount(d) * k)


def leaf_ramp(b):
    """foliage colour for brightness b (0 = shadow / silhouette, 1 = hot uplit olive-yellow)."""
    b = min(1.0, max(0.0, float(b)))
    for (p0, c0), (p1, c1) in zip(LEAF[:-1], LEAF[1:]):
        if b <= p1:
            return mix(c0, c1, (b - p0) / (p1 - p0))
    return LEAF[-1][1]


# ---------------------------------------------------------------------------------------------
# geometry helpers
# ---------------------------------------------------------------------------------------------
def _v3(a):
    return np.asarray(a, np.float64)


def _ok(u, v, d):
    return d > 0.5 and math.isfinite(u) and math.isfinite(v)


class _Loc:
    """A camera-facing plane through a world point: local metres (x right, y up) -> screen px."""

    def __init__(self, cam, p):
        self.u, self.v, self.d = cam.project(p)
        self.ok = _ok(self.u, self.v, self.d)
        self.s = cam.px(1.0, self.d) if self.ok else 0.0

    def __call__(self, x, y):
        return (self.u + x * self.s, self.v - y * self.s)

    def pts(self, xy):
        return [(self.u + x * self.s, self.v - y * self.s) for x, y in xy]


def quad3d(kit, cam, pts3, fill, *, z=None, zoff=0.0, at="mean", **kw):
    """Project a world polygon (near-clipped) and add it as one flat part. Returns the part."""
    r = cam.poly([tuple(map(float, p)) for p in pts3])
    if r is None:
        return None
    pts, dmin, dmax, dmean = r
    dd = {"mean": dmean, "min": dmin, "max": dmax}[at]
    return kit.add(pts, dmean, fill, z=(dd if z is None else z) + zoff, **kw)


def _band(pts, w):
    """screen polygon of a polyline pts with width w px (list per vertex or scalar)."""
    n = len(pts)
    if n < 2:
        return []
    P = np.asarray(pts, np.float64)
    W = np.full(n, float(w)) if np.isscalar(w) else np.asarray(w, np.float64)
    T = np.zeros_like(P)
    T[1:-1] = P[2:] - P[:-2]
    T[0] = P[1] - P[0]
    T[-1] = P[-1] - P[-2]
    T /= np.maximum(np.linalg.norm(T, axis=1)[:, None], 1e-9)
    N = np.stack([-T[:, 1], T[:, 0]], 1)
    L = P + N * (W[:, None] / 2)
    R = P - N * (W[:, None] / 2)
    return [tuple(p) for p in L] + [tuple(p) for p in R[::-1]]


def stroke3d(kit, cam, pts3, w_m, color, *, min_px=0.7, z=None, zoff=0.0, alpha=1.0, emissive=False, name=""):
    """A thin bar along a world polyline: w_m metres wide (at least min_px; thinner bars fade)."""
    pr = [cam.project(tuple(map(float, p))) for p in pts3]
    pr = [q for q in pr if _ok(*q)]
    if len(pr) < 2:
        return None
    ws = [cam.px(w_m, q[2]) for q in pr]
    a = alpha
    mw = max(ws)
    if mw < min_px:
        a = alpha * max(0.25, mw / min_px)
        ws = [min_px] * len(ws)
    else:
        ws = [max(min_px, w) for w in ws]
    dm = sum(q[2] for q in pr) / len(pr)
    poly = _band([(q[0], q[1]) for q in pr], ws)
    return kit.add(poly, dm, color, z=(dm if z is None else z) + zoff, alpha=a, emissive=emissive, name=name)


def _right_of(cam):
    return _v3(cam.right)


def _toward_cam(cam, p, r):
    """horizontal unit normal to wall direction r that points to the camera side."""
    n = _v3((r[2], 0.0, -r[0]))
    n /= max(np.linalg.norm(n), 1e-9)
    if not cam.faces(tuple(p), tuple(n)):
        n = -n
    return n


# ---------------------------------------------------------------------------------------------
# leaves
# ---------------------------------------------------------------------------------------------
def _curve(ox, oy, ang, L, droop, n):
    """rachis: a quadratic arc from (ox, oy) in direction ang (rad), length L, sagging by droop*L."""
    t = np.linspace(0.0, 1.0, n)
    x = ox + math.cos(ang) * L * t
    y = oy + math.sin(ang) * L * t - droop * L * t * t
    dx = np.full(n, math.cos(ang) * L)
    dy = math.sin(ang) * L - 2 * droop * L * t
    nn = np.hypot(dx, dy)
    return x, y, dx / nn, dy / nn


def _frond_sides(ox, oy, ang, L, droop, leaflet, n, rs, sweep=0.75, rach=0.03, grav=1.1, ragged=0.22,
                 up_len=0.55, tooth=0.5):
    """One feather frond as two comb polygons (side +1 = left of the rachis direction, -1 = right).
    Leaflets are teeth that sweep toward the tip and hang under gravity: the side facing down
    carries a long hanging curtain, the side facing up short leaflets swept along the rachis (the
    keeled V of a real frond seen side-on). Each side's teeth stay on their own side, so each
    side is one simple polygon that returns along the rachis. Local metres."""
    m = max(8, n * 2 + 2)
    X, Y, TX, TY = _curve(ox, oy, ang, L, droop, m)

    def at(t):
        i = t * (m - 1)
        i0 = min(int(i), m - 2)
        f = i - i0
        return (X[i0] * (1 - f) + X[i0 + 1] * f, Y[i0] * (1 - f) + Y[i0 + 1] * f,
                TX[i0] * (1 - f) + TX[i0 + 1] * f, TY[i0] * (1 - f) + TY[i0 + 1] * f)

    out = {}
    t0 = 0.1
    ts = np.linspace(t0, 0.97, n)
    dt = (0.97 - t0) / max(1, n - 1)
    for side in (1, -1):
        poly = []
        x, y, tx, ty = at(0.0)
        nx, ny = -ty * side, tx * side
        upside = ny > 0.15
        poly.append((x + nx * rach, y + ny * rach))
        for t in ts:
            x, y, tx, ty = at(t)
            nx, ny = -ty * side, tx * side
            prof = math.sin(math.pi * min(1.0, 0.12 + 0.9 * (t - t0) / (1 - t0))) ** 0.55
            ln = leaflet * (0.25 + 0.8 * prof) * (1 + rs.uniform(-ragged, ragged))
            sw = sweep * (0.6 if upside else 1.0)
            ca, sa = math.cos(sw), math.sin(sw)
            dx, dy = tx * ca + nx * sa, ty * ca + ny * sa         # rotate tangent toward the side
            dy -= grav * (0.6 + 0.5 * t) * (0.35 if upside else 1.0)
            # keep the tooth on its own side of the rachis (angle to the tangent in [0.12, 2.7])
            rel = math.atan2(tx * dy - ty * dx, tx * dx + ty * dy) * side
            rel = min(2.7, max(0.12, rel))
            c, s = math.cos(rel * side), math.sin(rel * side)
            dx, dy = tx * c - ty * s, tx * s + ty * c
            if upside:
                ln *= up_len
            tip = (x + dx * ln, y + dy * ln)
            x2, y2, _, _ = at(min(1.0, t + dt * tooth))
            poly += [(x + nx * rach, y + ny * rach), tip, (x2 + nx * rach * 0.5, y2 + ny * rach * 0.5)]
        x, y, _, _ = at(1.0)
        poly.append((x, y))
        # back along the rachis on the far side (gives the rachis its width)
        for t in np.linspace(1.0, 0.0, 10):
            x, y, tx, ty = at(t)
            nx, ny = -ty * side, tx * side
            poly.append((x - nx * rach * 0.3, y - ny * rach * 0.3))
        out[side] = poly
    return out


def _lance(ox, oy, ang, L, W, droop, n=10, notches=0, rs=None):
    """A pointed strap / paddle leaf along an arc: polygon (local metres)."""
    X, Y, TX, TY = _curve(ox, oy, ang, L, droop, n)
    t = np.linspace(0, 1, n)
    w = W * np.sin(np.pi * np.clip(t * 0.92 + 0.04, 0, 1)) ** 0.75
    NX, NY = -TY, TX
    left = [(X[i] + NX[i] * w[i] / 2, Y[i] + NY[i] * w[i] / 2) for i in range(n)]
    right = [(X[i] - NX[i] * w[i] / 2, Y[i] - NY[i] * w[i] / 2) for i in range(n)]
    if notches and rs is not None:
        # banana tears: cut a few wedges to the midrib on one side
        for _ in range(notches):
            i = rs.randint(2, n - 2)
            side = left if rs.rand() < 0.5 else right
            side[i] = (X[i] * 0.85 + side[i][0] * 0.15, Y[i] * 0.85 + side[i][1] * 0.15)
    return left + right[::-1]


def _leaf_blob(cx, cy, ang, l, w):
    """a small pointed oval leaf (vine / bush leaf) centred at (cx, cy), axis ang."""
    ca, sa = math.cos(ang), math.sin(ang)
    pts = []
    for k in range(8):
        a = 2 * math.pi * k / 8
        px = math.cos(a) * l / 2
        py = math.sin(a) * w / 2 * (0.55 if px > 0 else 1.0)    # pointed end forward
        pts.append((cx + px * ca - py * sa, cy + px * sa + py * ca))
    return pts


# ---------------------------------------------------------------------------------------------
# palms
# ---------------------------------------------------------------------------------------------
def palm(kit, cam, p_base, height_m, kind="feather", lit=0.0, seed=0, lean=0.0, z=None, crown_scale=1.0):
    """A palm as a flat cut-out at p_base (the foot of the trunk). kind: feather | fan | banana.
    lit: strength of the concealed uplight at its foot (0 = dark silhouette). lean: metres the
    crown sits sideways from the foot (a gentle curve)."""
    loc = _Loc(cam, p_base)
    if not loc.ok:
        return None
    rs = _rng(seed)
    d = loc.d
    zz = d if z is None else z
    H = float(height_m)
    out = {"d": d, "u": loc.u, "v": loc.v}
    eps = 1e-4
    if kind == "banana":
        return _banana(kit, loc, H, lit, rs, zz, lean, out)
    # --- trunk ---------------------------------------------------------------------------------
    top_y = H * (0.66 if kind == "feather" else 0.74)
    wb = max(0.28, H * 0.04)
    wt = wb * 0.62
    ns = 14
    ys = np.linspace(0, top_y, ns)
    xs = lean * (ys / top_y) ** 2
    wv = wb + (wt - wb) * (ys / top_y) ** 0.7
    wv[0] = wb * 1.35                                         # flared foot
    left = [(xs[i] - wv[i] / 2, ys[i]) for i in range(ns)]
    right = [(xs[i] + wv[i] / 2, ys[i]) for i in range(ns)][::-1]
    tpoly = loc.pts(left + right)
    vb, vt = loc.v, loc.v - top_y * loc.s
    dark_t = "#2a2a22"
    # an uplit trunk glows warm at the foot and again just under the crown
    kit.add(tpoly, d, [(vt, hz(mix(dark_t, "#a87436", lit * 0.85), d)),
                       (vt + (vb - vt) * 0.5, hz(mix(dark_t, "#7a5630", lit * 0.8), d)),
                       (vb, hz(mix(dark_t, "#c98a44", lit), d))], z=zz, name="palm.trunk")
    # trunk rings: a few faint darker bands (only when large enough to read)
    if loc.s * wb > 6:
        rings = []
        for i in range(2, ns - 1, 1):
            y = ys[i]
            rings.append(loc.pts([(xs[i] - wv[i] / 2, y), (xs[i] + wv[i] / 2, y + 0.06 * H / 12),
                                  (xs[i] + wv[i] / 2, y + 0.13 * H / 12), (xs[i] - wv[i] / 2, y + 0.07 * H / 12)]))
        kit.add(rings, d, hz("#1d1e18", d), z=zz - eps * 0.5, alpha=0.45, name="palm.rings")
    cx, cy = xs[-1], top_y
    out["crown"] = loc(cx, cy)
    cs = crown_scale
    if kind == "feather":
        L0 = H * 0.4 * cs
        nf = 17 + rs.randint(0, 5)
        fronds = []
        # a dome: a few upright, most arching sideways, some hanging (the lit undersides)
        base_angles = [78, 102, 62, 118, 46, 134, 30, 150, 14, 166, 0, 180, -16, 196, 90, 70, 110, 38, 142, -30, 210]
        for i in range(nf):
            a = math.radians(base_angles[i % len(base_angles)] + rs.uniform(-9, 9))
            up = math.sin(a)
            L = L0 * rs.uniform(0.85, 1.08) * (0.78 if up > 0.85 else 1.0)
            droop = 0.3 + 0.12 * (1 - max(0.0, up)) ** 1.3 + rs.uniform(-0.04, 0.07)
            if up < 0:
                L *= 0.85
            fronds.append((a, L, droop, rs.rand()))
        n_leaf = int(np.clip(L0 * loc.s / 5.0, 7, 26))
        # draw order: upright / back fronds first, drooping front fronds last
        fronds.sort(key=lambda f: -math.sin(f[0]) + 0.9 * (f[3] - 0.5))
        for k, (a, L, droop, r) in enumerate(fronds):
            up = math.sin(a)
            tipy_rel = up - droop                                   # where the frond ends (rel. crown)
            face = float(np.clip(0.55 - 0.6 * tipy_rel, 0.25, 1.0))  # low / hanging fronds show lit undersides
            b = lit * face * (0.8 + 0.35 * r)
            back = k < len(fronds) * 0.3
            if back:
                b *= 0.5
            sides = _frond_sides(cx, cy, a, L, droop, L * 0.33, n_leaf, rs, sweep=0.65 + 0.25 * r,
                                 grav=0.9 + 0.5 * r, tooth=0.85, up_len=0.45)
            base = loc(cx, cy)
            tip = loc(cx + math.cos(a) * L, cy + math.sin(a) * L - droop * L)
            for side in (1, -1):
                # the side whose normal points down hangs its curtain: the lit underside
                ny = math.cos(a) * side
                bb = b if ny < 0 else b * 0.6
                f = linear(base, tip, [(0.0, hz(leaf_ramp(bb * 1.1 + 0.08), d)),
                                       (0.35, hz(leaf_ramp(bb * 0.85 + 0.05), d)),
                                       (0.7, hz(leaf_ramp(bb * 0.5 + 0.04), d)),
                                       (1.0, hz(leaf_ramp(bb * 0.3 + 0.02), d))])
                kit.add(loc.pts(sides[side]), d, f, z=zz - eps * (2 + k), name="palm.frond")
        # crownshaft: the fibrous boot under the crown, warm where the uplight hits it
        sh = H / 12
        hp = [(cx - wt * 0.6, cy - 0.7 * sh), (cx - wt * 1.15, cy - 0.15 * sh), (cx - wt * 0.6, cy + 0.2 * sh),
              (cx + wt * 0.6, cy + 0.2 * sh), (cx + wt * 1.15, cy - 0.15 * sh), (cx + wt * 0.6, cy - 0.7 * sh)]
        hv = loc.pts(hp)
        kit.add(hv, d, [(hv[2][1], hz(mix("#2a2a1e", "#7a5428", lit), d)), (hv[0][1], hz(mix("#2a2a1e", "#d08a3e", lit), d))],
                z=zz - eps * 1.5, name="palm.heart")
        if lit > 0.3:
            u, v = loc(cx, cy - 0.5 * sh)
            kit.glow(u, v, d, max(3.0, 1.3 * sh * loc.s), hz("#e0a04a", d, 0.5), 0.3 * lit,
                     z=zz - eps * 40)
    else:  # fan palm: a round ball of pleated fans on short stalks
        nl = 9 + rs.randint(0, 4)
        R0 = H * 0.19 * cs
        leaves = []
        base_angles = [90, 55, 125, 20, 160, -10, 190, 75, 105, -35, 215, 40, 140]
        for i in range(nl):
            a = math.radians(base_angles[i % len(base_angles)] + rs.uniform(-10, 10))
            leaves.append((a, rs.rand()))
        leaves.sort(key=lambda f: -math.sin(f[0]) + 0.9 * (f[1] - 0.5))
        nb = int(np.clip(R0 * loc.s / 3.0, 9, 22))
        for k, (a, r) in enumerate(leaves):
            up = math.sin(a)
            pet = R0 * (0.18 + 0.15 * r)
            px_, py_ = cx + math.cos(a) * pet, cy + math.sin(a) * pet - 0.25 * pet * (1 - up)
            kit.add(loc.pts(_band([(cx, cy), (px_, py_)], 0.05 * H / 12)), d,
                    hz(leaf_ramp(lit * 0.4), d), z=zz - eps * (2 + 2 * k))
            # the fan: segments radiating round the stalk direction, tips sagging
            R = R0 * (0.9 + 0.25 * r)
            span = math.radians(150 + 50 * r)
            poly = [(px_ - math.cos(a) * R * 0.1, py_ - math.sin(a) * R * 0.1)]
            for j in range(nb + 1):
                th = a - span / 2 + span * j / nb
                rr = R * (0.82 + 0.18 * math.sin(math.pi * j / nb)) * (1 + rs.uniform(-0.07, 0.07))
                sag = 0.3 * rr * (1 - math.sin(th)) * 0.5
                poly.append((px_ + math.cos(th) * rr, py_ + math.sin(th) * rr - sag))
                if j < nb:
                    th2 = th + span / nb * 0.5
                    r2 = rr * rs.uniform(0.55, 0.72)
                    poly.append((px_ + math.cos(th2) * r2, py_ + math.sin(th2) * r2 - sag * 0.5))
            face = float(np.clip(0.6 - 0.55 * up, 0.25, 1.0))
            b = lit * face * (0.8 + 0.35 * r) * (0.55 if k < nl * 0.3 else 1.0)
            f = radial(*loc(px_, py_ - R * 0.2), R * 1.1 * loc.s, R * 1.1 * loc.s,
                       [(0.0, hz(leaf_ramp(b * 1.1 + 0.06), d)), (0.55, hz(leaf_ramp(b * 0.85 + 0.03), d)),
                        (1.0, hz(leaf_ramp(b * 0.45), d))])
            kit.add(loc.pts(poly), d, f, z=zz - eps * (3 + 2 * k), name="palm.fan")
        # dark core of the crown (fills the hollow between the fans)
        core = [(cx + math.cos(t) * R0 * 0.55, cy + 0.1 * R0 + math.sin(t) * R0 * 0.5) for t in np.linspace(0, 2 * math.pi, 14, endpoint=False)]
        kit.add(loc.pts(core), d, hz(leaf_ramp(0.15 + 0.2 * lit), d), z=zz - eps * 1.8)
        # old dead leaves hanging under the crown (dark skirt)
        sk = [(cx - wt * 1.4, cy), (cx + wt * 1.4, cy), (cx + wt * 0.9, cy - H * 0.08), (cx, cy - H * 0.1),
              (cx - wt * 0.9, cy - H * 0.08)]
        kit.add(loc.pts(sk), d, hz(mix("#2a2a20", "#7a5a2e", lit * 0.7), d), z=zz - eps * 1.5)
        if lit > 0.3:
            u, v = loc(cx, cy - 0.5)
            kit.glow(u, v, d, max(3.0, 1.3 * H / 12 * loc.s), hz("#e0a04a", d, 0.5), 0.28 * lit, z=zz - eps * 40)
    return out


def _band_local(pts, w):
    return _band(pts, w)


def _banana(kit, loc, H, lit, rs, zz, lean, out):
    """banana / bird-of-paradise: broad paddle leaves on stalks from a short clump."""
    d = loc.d
    eps = 1e-4
    nl = 8 + rs.randint(0, 4)
    leaves = []
    for i in range(nl):
        a = math.radians(rs.uniform(25, 155))
        leaves.append((a, rs.rand()))
    leaves.sort(key=lambda f: f[1])
    for k, (a, r) in enumerate(leaves):
        stalk = H * (0.25 + 0.35 * r) * (0.6 + 0.4 * math.sin(a))
        ox = lean * 0.2 + math.cos(a) * stalk * 0.35
        oy = stalk
        # stalk
        sp = [(lean * 0.2 * 0.3 + (ox - lean * 0.06) * 0.1, 0), (ox, oy)]
        kit.add(loc.pts(_band(sp, H * 0.025)), d, hz(leaf_ramp(lit * 0.55), d), z=zz - eps * (2 * k + 1))
        L = H * (0.42 + 0.2 * rs.rand())
        W = L * (0.24 + 0.08 * rs.rand())
        droop = 0.05 + 0.35 * abs(math.cos(a)) + 0.1 * r
        poly = _lance(ox, oy, a, L, W, droop, n=14, notches=rs.randint(1, 4), rs=rs)
        b = lit * (0.6 + 0.45 * r)
        base = loc(ox, oy)
        tip = loc(ox + math.cos(a) * L, oy + math.sin(a) * L - droop * L)
        f = linear(base, tip, [(0.0, hz(leaf_ramp(b + 0.08), d)), (0.6, hz(leaf_ramp(b * 0.85), d)),
                               (1.0, hz(leaf_ramp(b * 0.5), d))])
        kit.add(loc.pts(poly), d, f, z=zz - eps * (2 * k + 2), name="banana.leaf")
        # midrib: a thin line a shade darker / lighter
        X, Y, _, _ = _curve(ox, oy, a, L * 0.95, droop, 10)
        if L * loc.s > 25:
            kit.add(loc.pts(_band(list(zip(X, Y)), max(0.02, 0.6 / loc.s))), d,
                    hz(leaf_ramp(b * 0.4), d), z=zz - eps * (2 * k + 2.5), alpha=0.7)
    if lit > 0.3:
        kit.glow(loc.u, loc.v - 0.25 * H * loc.s, d, max(3.0, 0.5 * H * loc.s), hz(WARM["lamp"], d, 0.5),
                 0.3 * lit, z=zz - eps * 60, sy=1.2)
    return out


# ---------------------------------------------------------------------------------------------
# low planting
# ---------------------------------------------------------------------------------------------
def bush(kit, cam, p_base, w_m, h_m, lit=0.0, seed=0, z=None):
    """A low leafy mass: clumps of arching strap leaves (heliconia, aspidistra, philodendron)
    over a dark core; lit from the foot (radial olive glow), dark at the outer leaves."""
    loc = _Loc(cam, p_base)
    if not loc.ok:
        return None
    rs = _rng(seed)
    d = loc.d
    zz = d if z is None else z
    eps = 1e-4
    # dark core
    core = []
    for k in range(18):
        t = math.pi * k / 17
        rr = 1 + rs.uniform(-0.12, 0.12)
        core.append((-math.cos(t) * w_m * 0.46 * rr, math.sin(t) * h_m * 0.72 * rr))
    kit.add(loc.pts(core), d, hz(leaf_ramp(0.08 + lit * 0.12), d), z=zz + eps * 3)
    # leaves in two layers: back (darker) then front (lit)
    cu, cv = loc(0, 0)
    rx, ry = w_m * 0.75 * loc.s, h_m * 1.15 * loc.s
    for layer, n, kb in ((0, 12, 0.45), (1, 16, 1.0)):
        polys = []
        for i in range(n):
            ox = rs.uniform(-0.3, 0.3) * w_m
            a = math.radians(np.clip(90 - ox / w_m * 170 + rs.uniform(-45, 45), 5, 175))
            L = h_m * rs.uniform(0.6, 1.0) * (1.0 if abs(math.cos(a)) < 0.6 else 0.8) * (w_m / h_m) ** 0.3
            Wd = L * rs.uniform(0.11, 0.18)
            droop = 0.15 + 0.45 * abs(math.cos(a))
            polys.append(_lance(ox, 0.0, a, L, Wd, droop, n=9))
        b = lit * kb
        f = radial(cu, cv, rx, ry, [(0.0, hz(leaf_ramp(b * 1.05 + 0.1), d)), (0.45, hz(leaf_ramp(b * 0.75 + 0.06), d)),
                                    (1.0, hz(leaf_ramp(b * 0.25), d))])
        kit.add([loc.pts(p) for p in polys], d, f, z=zz + eps * (2 - layer))
    return {"d": d}


def fern(kit, cam, p_base, r_m, lit=0.0, seed=0, z=None):
    """A fern / cycad rosette: arching combed fronds from one point, spreading wide and low."""
    loc = _Loc(cam, p_base)
    if not loc.ok:
        return None
    rs = _rng(seed)
    d = loc.d
    zz = d if z is None else z
    eps = 1e-4
    nf = 9 + rs.randint(0, 5)
    fr = []
    for i in range(nf):
        a = math.radians(rs.uniform(15, 165))
        fr.append((a, rs.rand()))
    fr.sort(key=lambda f: -math.sin(f[0]))
    n_leaf = int(np.clip(r_m * loc.s / 3.0, 6, 22))
    for k, (a, r) in enumerate(fr):
        L = r_m * (0.75 + 0.35 * r) * (0.8 + 0.2 * math.sin(a))
        droop = 0.25 + 0.45 * abs(math.cos(a))
        sides = _frond_sides(0, 0, a, L, droop, L * 0.28, n_leaf, rs, sweep=1.0, grav=0.25, rach=0.015)
        b = lit * (0.55 + 0.5 * r) * (0.6 if k < nf * 0.3 else 1.0)
        base = loc(0, 0)
        tip = loc(math.cos(a) * L, math.sin(a) * L - droop * L)
        f = linear(base, tip, [(0.0, hz(leaf_ramp(b + 0.1), d)), (0.55, hz(leaf_ramp(b * 0.8), d)),
                               (1.0, hz(leaf_ramp(b * 0.4), d))])
        kit.add([loc.pts(sides[1]), loc.pts(sides[-1])], d, f, z=zz - eps * k)
    return {"d": d}


def flowers(kit, cam, p, w_m, seed=0, z=None):
    """A small cluster of red flowers (dots #904846, dim #553127) among a few dark leaves."""
    loc = _Loc(cam, p)
    if not loc.ok:
        return None
    rs = _rng(seed)
    d = loc.d
    zz = d if z is None else z
    eps = 1e-4
    leaves = []
    for i in range(6):
        a = math.radians(rs.uniform(20, 160))
        leaves.append(_lance(rs.uniform(-0.3, 0.3) * w_m, 0, a, w_m * rs.uniform(0.35, 0.6), w_m * 0.16, 0.3, n=7))
    kit.add([loc.pts(q) for q in leaves], d, hz(leaf_ramp(0.3), d), z=zz + eps)
    dots = {0: [], 1: [], 2: []}
    n = int(10 + 14 * rs.rand())
    for i in range(n):
        x = rs.normal(0, 0.27) * w_m
        y = w_m * (0.32 + 0.3 * math.exp(-(x / w_m) ** 2 * 6)) + rs.normal(0, 0.1) * w_m
        r = w_m * rs.uniform(0.05, 0.085)
        c = 0 if rs.rand() < 0.55 else (1 if rs.rand() < 0.65 else 2)
        dots[c].append(loc.pts([(x + r * math.cos(t), y + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 7, endpoint=False)]))
    for c, polys in dots.items():
        if polys:
            kit.add(polys, d, hz(FLOWER[c], d), z=zz - eps * (1 + c))
    return {"d": d}


# ---------------------------------------------------------------------------------------------
# vines
# ---------------------------------------------------------------------------------------------
def vines(kit, cam, p0, p1, drop_m=(1.5, 5.0), seed=0, density=1.0, lit=0.55, z=None):
    """A ragged curtain hanging over the edge p0-p1 (world points on the edge): clumps of
    strands of different lengths, each clump starting as a leafy mass over the edge and running
    out into strands of small leaves; olive where light catches them, dark between."""
    rs = _rng(seed)
    p0, p1 = _v3(p0), _v3(p1)
    length = float(np.linalg.norm(p1 - p0))
    if length < 1e-6:
        return None
    eps = 1e-5
    t = rs.uniform(0.0, 0.4)
    k = 0
    while t < length:
        cw = min(length - t, rs.uniform(0.8, 2.2))
        if cw < 0.25:
            break
        drop = rs.uniform(drop_m[0], drop_m[1])
        qa = p0 + (p1 - p0) * (t / length)
        qb = p0 + (p1 - p0) * ((t + cw) / length)
        _clump(kit, cam, qa, qb, drop, rs, lit, density, z, k)
        k += 1
        t += cw + rs.uniform(0.0, 0.6) / density
    return {"len": length}


def _clump(kit, cam, qa, qb, drop, rs, lit, density, z, k):
    loc = _Loc(cam, (qa + qb) / 2)
    if not loc.ok:
        return
    zz = (loc.d if z is None else z) - 1e-4 * (k % 50)
    ua = cam.project(tuple(qa))
    ub = cam.project(tuple(qb))
    if not (_ok(*ua) and _ok(*ub)):
        return
    half = abs(ub[0] - ua[0]) / 2 / max(loc.s, 1e-6)
    # the drape over the lip: a low rounded mass
    mh = rs.uniform(0.3, 0.55)
    nn = 16
    top = [(-half + 2 * half * i / nn, 0.06 + 0.16 * abs(math.sin(i * 1.7 + k))) for i in range(nn + 1)]
    bot = [(half - 2 * half * i / nn, -mh * (0.5 + 0.5 * math.sin(math.pi * i / nn)) + rs.uniform(-0.05, 0.05))
           for i in range(nn + 1)]
    kit.add(loc.pts(top + bot), loc.d, hz(leaf_ramp(0.14), loc.d), z=zz + 5e-5)
    ns = max(2, int(2 * half / 0.12 * density))
    for j in range(ns):
        f = (j + rs.uniform(0.2, 0.8)) / ns
        q = qa + (qb - qa) * f
        env = math.sin(math.pi * f)
        L = max(0.3, drop * (0.15 + 0.85 * env) * rs.uniform(0.3, 1.1) * (1.3 if rs.rand() < 0.15 else 1.0))
        sl = _Loc(cam, q)
        if sl.ok:
            _strand(kit, sl, L, rs, lit, zz - 1e-6 * j)
    _leafmass(kit, loc, half, mh, rs, lit, zz - 2e-5)


def _leafmass(kit, loc, half, mh, rs, lit, zz):
    d = loc.d
    if loc.s * 0.16 < 2.0:
        return
    cls = {0: [], 1: [], 2: []}
    n = min(60, int(2 * half / 0.09))
    for i in range(n):
        x = -half + 2 * half * (i + rs.uniform(0, 1)) / n
        y = rs.uniform(-mh * 0.8, 0.12)
        sz = rs.uniform(0.15, 0.22)
        a = -math.pi / 2 + (0.7 if x > 0 else -0.7) + rs.uniform(-0.6, 0.6)
        r = rs.rand()
        c = 2 if r < 0.18 + 0.25 * lit else (1 if r < 0.6 else 0)
        cls[c].append(loc.pts(_leaf_blob(x, y, a, sz, sz * 0.6)))
    cols = {0: leaf_ramp(0.08), 1: leaf_ramp(0.36 + 0.1 * lit), 2: leaf_ramp(0.66 + 0.25 * lit)}
    for c in (0, 1, 2):
        if cls[c]:
            kit.add(cls[c], d, hz(cols[c], d), z=zz - 1e-6 * c)


def _strand(kit, loc, L, rs, lit, zz):
    """one hanging strand: a braid of pointed leaves alternating left / right, pointing down-out."""
    d = loc.d
    s = loc.s
    step = 0.08
    n = max(3, int(L / step))
    ph = rs.uniform(0, 6.28)
    amp = rs.uniform(0.015, 0.05)
    ys = -np.linspace(0.05, L, n)
    xs = amp * np.sin(ph + ys * 2.0) + rs.uniform(-0.04, 0.04) * (-ys) * 0.25
    leafw = 0.36 * rs.uniform(0.85, 1.15)
    fr_ = np.linspace(0, 1, n)
    wv = leafw * 0.9 * (1 - 0.6 * fr_ ** 1.5)
    pts = loc.pts(list(zip(xs, ys)))
    kit.add(_band(pts, list(np.maximum(wv * s, 0.7))), d, hz(leaf_ramp(0.1), d), z=zz + 2e-6)
    if s * leafw < 2.4:      # far away: the band and a lit centre streak
        kit.add(_band(pts, list(np.maximum(wv * s * 0.5, 0.5))), d,
                [(pts[0][1], hz(leaf_ramp(0.45 + 0.45 * lit), d)), (pts[-1][1], hz(leaf_ramp(0.3 + 0.25 * lit), d))],
                z=zz + 1e-6)
        return
    cls = {0: [], 1: [], 2: []}
    lit_side = 1 if rs.rand() < 0.5 else -1
    for i in range(n):
        fr = i / max(1, n - 1)
        side = 1 if i % 2 else -1
        sz = leafw * (1 - 0.45 * fr) * rs.uniform(0.85, 1.15)
        a = -math.pi / 2 + side * rs.uniform(0.5, 0.85)
        cx = xs[i] + side * sz * 0.32
        cy = ys[i] - sz * 0.25
        r = rs.rand()
        pl = (0.15 + 0.35 * lit) * (1.25 if side == lit_side else 0.55) * (1 - 0.5 * fr)
        c = 2 if r < pl else (1 if r < pl + 0.45 else 0)
        cls[c].append(loc.pts(_leaf_blob(cx, cy, a, sz, sz * 0.58)))
    v0, v1 = pts[0][1], pts[-1][1]
    cols = {0: (leaf_ramp(0.12), leaf_ramp(0.04)), 1: (leaf_ramp(0.42 + 0.1 * lit), leaf_ramp(0.22)),
            2: (leaf_ramp(0.72 + 0.25 * lit), leaf_ramp(0.58 + 0.15 * lit))}
    for c in (0, 1, 2):
        if cls[c]:
            kit.add(cls[c], d, [(v0, hz(cols[c][0], d)), (v1 + 1, hz(cols[c][1], d))], z=zz - 1e-7 * c)


# ---------------------------------------------------------------------------------------------
# planters, light
# ---------------------------------------------------------------------------------------------
def planter(kit, cam, p0, p1, h_m=0.8, depth_m=1.2, z=None, lit_top=0.6, ends=(True, True), facing=None):
    """A concrete trough: p0-p1 is its front bottom edge; it extends depth_m away from the camera,
    or, with facing=(x, z) (the outward normal of the front, e.g. a terrace edge's), away from
    that side: then the same trough is right from any camera (seen from behind, its back face
    is drawn). Draws the visible faces (front, top rim with dark soil, ends). Returns geometry
    handles; "edge" is the true front top edge and "out" its outward normal (for vines)."""
    p0, p1 = _v3(p0), _v3(p1)
    r = (p1 - p0)
    r /= max(np.linalg.norm(r), 1e-9)
    edge_n = None
    if facing is not None:
        fn = _v3((facing[0], 0.0, facing[1]))
        fn /= max(np.linalg.norm(fn), 1e-9)
        edge_n = fn
        if cam.faces(tuple((p0 + p1) / 2 + _v3((0, h_m / 2, 0))), tuple(fn)):
            n = fn
        else:                                   # seen from behind: draw it from its back edge
            p0, p1 = p0 - fn * depth_m, p1 - fn * depth_m
            n = -fn
    else:
        n = _toward_cam(cam, (p0 + p1) / 2, r)     # front normal (toward the camera)
    back = -n * depth_m
    up = _v3((0, h_m, 0))
    rim = 0.16
    out = {"n": n, "back": back, "up": up}
    if edge_n is None or np.dot(edge_n, n) > 0:
        out["edge"], out["out"] = (p0 + up, p1 + up), n
    else:
        out["edge"], out["out"] = (p0 + back + up, p1 + back + up), -n
    f0, f1, b0, b1 = p0, p1, p0 + back, p1 + back
    dmin = min(cam.depth(tuple(f0)), cam.depth(tuple(f1)))
    out["z_front"] = dmin - 0.002
    out["axis"] = (p0 + back / 2 + _v3((0, h_m - 0.12, 0)), p1 + back / 2 + _v3((0, h_m - 0.12, 0)))
    zt = None if z is None else z
    # top: rim ring + soil
    if cam.pos[1] > p0[1] + h_m:
        ti = r * rim
        quad3d(kit, cam, [f0 + up, f1 + up, b1 + up, b0 + up],
               (hz(CONC["lit2"], cam.depth(tuple(b0))), hz(mix(CONC["lit2"], CONC["wash2"], lit_top), dmin)),
               z=zt, at="max", zoff=0.004)
        nb = n * rim
        quad3d(kit, cam, [f0 + up + ti - nb, f1 + up - ti - nb, b1 + up - ti + nb, b0 + up + ti + nb],
               "#15170f", z=zt, at="max", zoff=0.003)
    # ends
    for pa, pb, rn, keep in ((f0, b0, -r, ends[0]), (f1, b1, r, ends[1])):
        if keep and cam.faces(tuple(pa), tuple(rn)):
            quad3d(kit, cam, [pa, pb, pb + up, pa + up], (hz(CONC["shadow2"], dmin), hz(CONC["shadow"], dmin)),
                   z=zt if zt is not None else dmin, zoff=0.0015)
    # front face: lit lip at the top, falling to shadow
    quad3d(kit, cam, [f0, f1, f1 + up, f0 + up],
           (hz(mix(CONC["lit"], CONC["wash"], 0.35 * lit_top), dmin), hz(CONC["shadow"], dmin)),
           z=out["z_front"] if zt is None else zt)
    # lip line
    stroke3d(kit, cam, [f0 + up, f1 + up], 0.05, hz(CONC["lit2"], dmin), z=out["z_front"] - 0.0005, min_px=0.6)
    return out


def uplight(kit, cam, p, reach_m=2.5, strength=1.0, z=None, core=True):
    """The concealed warm light at a planter's foot: a small hot core and a soft upward halo."""
    u, v, d = cam.project(tuple(map(float, p)))
    if not _ok(u, v, d):
        return None
    zz = d if z is None else z
    R = max(2.5, cam.px(reach_m, d))
    kit.glow(u, v - R * 0.45, d, R * 0.8, hz("#d8a84c", d, 0.5), 0.3 * strength, z=zz, sy=1.35)
    kit.glow(u, v - R * 0.08, d, R * 0.3, hz(WARM["hot"], d, 0.5), 0.45 * strength, z=zz)
    if core:
        rc = max(0.9, cam.px(0.1, d))
        kit.add(ellipse_pts(u, v, rc * 1.6, rc, 12), d, hz(WARM["core"], d, 0.3), z=zz - 1e-4, emissive=True)
    return {"d": d, "u": u, "v": v}


def garden_bed(kit, cam, p0, p1, depth_m=2.0, seed=0, palms=1, lit=0.7, vines=True, h_m=0.8,
               palm_h=(4.5, 7.0), flowers_n=None, palm_kinds=("feather", "feather", "fan", "banana"),
               vine_drop=(1.5, 4.5), seg_m=4.5, facing=None):
    """A composed bed: planter, mixed bushes and ferns, palms, red flowers, uplights at the foot
    of the plants, vines over the front edge. p0-p1 = the front bottom edge of the trough.
    A long bed is built as seg_m long segments (one continuous trough on screen), each sorting at
    its own depth: so a long bed seen at an angle interleaves right with what stands near it
    (palm house, walls, people). palms / flowers_n are totals for the whole bed."""
    p0, p1 = _v3(p0), _v3(p1)
    L = float(np.linalg.norm(p1 - p0))
    n = max(1, int(math.ceil(L / max(1.0, seg_m))))
    if n == 1:
        return _bed_one(kit, cam, p0, p1, depth_m, seed, palms, lit, vines, h_m, palm_h, flowers_n, palm_kinds,
                        vine_drop, (True, True), facing)
    rs = _rng(seed + 7919)
    pc = [0] * n
    for _ in range(int(palms)):
        pc[rs.randint(n)] += 1
    if flowers_n is None:
        flowers_n = max(1, int(L / 7.0)) if rs.rand() < 0.85 else 0
    fc = [0] * n
    for _ in range(int(flowers_n)):
        fc[rs.randint(n)] += 1
    out = None
    for i in range(n):
        q0 = p0 + (p1 - p0) * (i / n)
        q1 = p0 + (p1 - p0) * ((i + 1) / n)
        r = _bed_one(kit, cam, q0, q1, depth_m, seed * 13 + i, pc[i], lit, vines, h_m, palm_h, fc[i], palm_kinds,
                     vine_drop, (i == 0, i == n - 1), facing)
        out = out or r
    return out


def _bed_one(kit, cam, p0, p1, depth_m, seed, palms, lit, vines, h_m, palm_h, flowers_n, palm_kinds, vine_drop,
             ends, facing=None):
    rs = _rng(seed)
    pl = planter(kit, cam, p0, p1, h_m=h_m, depth_m=depth_m, ends=ends, facing=facing)
    a0, a1 = pl["axis"]
    L = float(np.linalg.norm(a1 - a0))
    n = pl["n"]
    zf = pl["z_front"]
    soil = h_m - 0.12

    def pt(f, back):  # along the bed (0..1), back = metres behind the axis (+ away from camera)
        q = a0 + (a1 - a0) * f - n * back
        return q

    # palms
    fs = sorted(rs.uniform(0.15, 0.85, palms)) if palms else []
    for i, f in enumerate(fs):
        kind = palm_kinds[rs.randint(len(palm_kinds))]
        hgt = rs.uniform(*palm_h) * (0.55 if kind == "banana" else 1.0)
        q = pt(f, depth_m * 0.1)
        palm(kit, cam, q, hgt, kind=kind, lit=lit, seed=seed * 31 + i, lean=rs.uniform(-0.5, 0.5))
        uplight(kit, cam, pt(f, -depth_m * 0.25), reach_m=1.6 + hgt * 0.2, strength=0.7 + 0.3 * lit,
                z=zf + 0.001, core=False)
    # back bushes, front ferns
    nb = max(2, int(L / 1.4))
    for i in range(nb):
        f = (i + rs.uniform(0.1, 0.9)) / nb
        bush(kit, cam, pt(f, depth_m * 0.25), rs.uniform(1.3, 2.2), rs.uniform(1.0, 1.8), lit=lit * rs.uniform(0.7, 1.05),
             seed=seed * 101 + i)
    nfn = max(2, int(L / 1.4))
    for i in range(nfn):
        f = (i + rs.uniform(0.0, 1.0)) / nfn
        fern(kit, cam, pt(f, -depth_m * 0.15), rs.uniform(0.9, 1.5), lit=lit * rs.uniform(0.8, 1.1), seed=seed * 7 + i)
    nfl = flowers_n if flowers_n is not None else (1 if L > 3 else 0) + (1 if rs.rand() < 0.4 else 0)
    for i in range(nfl):
        flowers(kit, cam, pt(rs.uniform(0.1, 0.9), -depth_m * 0.2), rs.uniform(0.7, 1.1), seed=seed * 13 + i)
    # uplights along the soil line (cores hidden behind the planter lip, only their glow shows)
    nu = max(1, int(L / 2.6))
    for i in range(nu):
        f = (i + 0.5) / nu
        uplight(kit, cam, pt(f, -depth_m * 0.3), reach_m=2.4, strength=0.7 * lit + 0.2, z=zf + 0.001, core=False)
    if vines:
        e0 = pl["edge"][0] + pl["out"] * 0.05
        e1 = pl["edge"][1] + pl["out"] * 0.05
        zv = (zf - 0.003) if float(np.dot(pl["out"], n)) > 0 else None     # seen from behind: own depth
        globals()["vines"](kit, cam, e0, e1, drop_m=vine_drop, seed=seed + 5, lit=lit * 0.8, z=zv)
    return pl


# ---------------------------------------------------------------------------------------------
# lights
# ---------------------------------------------------------------------------------------------
def lantern(kit, cam, p, h_m=0.9, z=None, spill=True):
    """A boxy wall lantern centred at p: dark cap and base, glowing body brighter at the bottom,
    a tight halo and a soft spill down the wall."""
    loc = _Loc(cam, p)
    if not loc.ok:
        return None
    d = loc.d
    zz = d if z is None else z
    w = h_m * 0.42
    hb = h_m * 0.62
    body = loc.pts([(-w / 2, -hb / 2), (w / 2, -hb / 2), (w / 2, hb / 2), (-w / 2, hb / 2)])
    vt, vb = body[2][1], body[0][1]
    if spill:
        kit.glow(loc.u, loc.v + 0.9 * h_m * loc.s, d, max(3.0, 1.1 * h_m * loc.s), hz(WARM["mid"], d, 0.5), 0.22,
                 z=zz + 2e-4, sy=1.9)
    kit.glow(loc.u, loc.v, d, max(3.0, 1.15 * h_m * loc.s), hz(WARM["lamp"], d, 0.5), 0.4, z=zz + 1e-4)
    kit.add(body, d, [(vt, hz("#e8b062", d, 0.4)), (vb, hz("#ffe39a", d, 0.4))], z=zz, emissive=True)
    dark = hz("#17191a", d)
    cap = loc.pts([(-w * 0.72, hb / 2), (w * 0.72, hb / 2), (w * 0.4, hb / 2 + h_m * 0.16), (-w * 0.4, hb / 2 + h_m * 0.16)])
    base = loc.pts([(-w * 0.6, -hb / 2), (w * 0.6, -hb / 2), (w * 0.3, -hb / 2 - h_m * 0.14), (-w * 0.3, -hb / 2 - h_m * 0.14)])
    mull = []
    if w * loc.s > 5:
        for x in (-w / 2, 0.0, w / 2):
            mull.append(loc.pts([(x - 0.012, -hb / 2), (x + 0.012, -hb / 2), (x + 0.012, hb / 2), (x - 0.012, hb / 2)]))
    kit.add([cap, base] + mull, d, dark, z=zz - 1e-4)
    return {"d": d}


def bollard(kit, cam, p, h_m=1.0, z=None):
    """A lit stair bollard standing at p: dark post, glowing head, tight halo, a soft spill on the floor."""
    p = _v3(p)
    loc = _Loc(cam, p)
    if not loc.ok:
        return None
    d = loc.d
    zz = d if z is None else z
    w = 0.24
    # floor spill: an ellipse on the ground plane
    circ = [p + _v3((math.cos(t) * 1.3, 0.01, math.sin(t) * 1.3)) for t in np.linspace(0, 2 * math.pi, 20, endpoint=False)]
    r = cam.poly([tuple(c) for c in circ])
    if r:
        pts = r[0]
        us = [q[0] for q in pts]
        vs = [q[1] for q in pts]
        cu, cv = (min(us) + max(us)) / 2, (min(vs) + max(vs)) / 2
        kit.add(pts, d, radial(cu, cv, (max(us) - min(us)) / 2, max(1.0, (max(vs) - min(vs)) / 2),
                               [(0.0, hz(WARM["mid"], d, 0.5), 0.5), (0.5, hz(WARM["dim"], d, 0.5), 0.2),
                                (1.0, hz(WARM["dim"], d), 0.0)]), z=zz + 3e-4)
    post = loc.pts([(-w / 2, 0), (w / 2, 0), (w / 2, h_m), (-w / 2, h_m)])
    kit.add(post, d, (hz("#2c2d2c", d), hz("#1b1d1d", d)), z=zz)
    head = loc.pts([(-w / 2 + 0.03, h_m * 0.62), (w / 2 - 0.03, h_m * 0.62), (w / 2 - 0.03, h_m * 0.9),
                    (-w / 2 + 0.03, h_m * 0.9)])
    kit.add(head, d, [(head[2][1], hz("#eba04c", d, 0.4)), (head[0][1], hz("#ffdc8a", d, 0.4))], z=zz - 1e-4,
            emissive=True)
    u, v = loc(0, h_m * 0.76)
    kit.glow(u, v, d, max(3.0, 0.75 * loc.s), hz(WARM["lamp"], d, 0.5), 0.45, z=zz - 2e-4)
    return {"d": d}


# ---------------------------------------------------------------------------------------------
# shops, windows
# ---------------------------------------------------------------------------------------------
def _wallpt(p_bl, r, x, y, n=None, out=0.0):
    q = p_bl + r * x + _v3((0, y, 0))
    if n is not None:
        q = q + n * out
    return q


def _wquad(p_bl, r, x0, y0, x1, y1, n=None, out=0.0):
    return [_wallpt(p_bl, r, x0, y0, n, out), _wallpt(p_bl, r, x1, y0, n, out),
            _wallpt(p_bl, r, x1, y1, n, out), _wallpt(p_bl, r, x0, y1, n, out)]


def shopfront(kit, cam, p_bl, p_br, height_m=3.6, awning="maroon", lamp=True, door=True, inside="display",
              seed=0, wash=True):
    """A shop on the wall from p_bl to p_br (world points on the floor line): a recessed glowing
    window (brighter low, thin mullions, dark displays or figures inside), a sloping awning, a
    door, a wall lantern and the soft warm wash on the floor in front."""
    rs = _rng(seed)
    p_bl, p_br = _v3(p_bl), _v3(p_br)
    r = p_br - p_bl
    Lw = float(np.linalg.norm(r))
    r /= max(Lw, 1e-9)
    n = _toward_cam(cam, (p_bl + p_br) / 2, r)
    dm = cam.depth(tuple((p_bl + p_br) / 2))
    zw = min(cam.depth(tuple(p_bl)), cam.depth(tuple(p_br)))
    H = height_m
    x0, x1 = 0.3, Lw - 0.3
    dx0, dx1 = None, None
    if door:
        dw = 1.1
        dx1 = x1
        dx0 = x1 - dw
        x1 = dx0 - 0.25
    gy0, gy1 = 0.35, H - 0.55
    z0 = zw - 0.01
    # floor wash (in front of the shop)
    if wash:
        fl = [p_bl + r * (x0 - 0.8) + n * 0.02, p_bl + r * (Lw + 0.5) + n * 0.02,
              p_bl + r * (Lw + 0.5) + n * 4.0, p_bl + r * (x0 - 0.8) + n * 4.0]
        fl = [q + _v3((0, 0.01, 0)) for q in fl]
        pr = cam.poly([tuple(q) for q in fl])
        if pr:
            a = cam.project(tuple(p_bl + r * (x0 + x1) / 2 + n * 0.1))
            b = cam.project(tuple(p_bl + r * (x0 + x1) / 2 + n * 4.0))
            ua = cam.project(tuple(p_bl + r * x0))
            ub = cam.project(tuple(p_bl + r * (Lw + 0.3)))
            rx = max(4.0, abs(ub[0] - ua[0]) * 0.62)
            ry = max(3.0, abs(b[1] - a[1]) * 1.0)
            kit.add(pr[0], dm, radial(a[0], a[1], rx, ry, [(0.0, hz("#a87246", dm, 0.5), 0.62),
                                                          (0.4, hz("#7d5f42", dm, 0.5), 0.38),
                                                          (1.0, hz(WARM["floor"], dm), 0.0)]),
                    z=z0 - 0.0005, name="shop.wash")
    # wall glow round the window
    c = cam.project(tuple(_wallpt(p_bl, r, (x0 + x1) / 2, gy0 + 0.7)))
    if _ok(*c):
        kit.glow(c[0], c[1], dm, max(4.0, cam.px((x1 - x0) * 0.75 + 1.0, dm)), hz(WARM["mid"], dm, 0.5), 0.22,
                 z=z0 + 0.01, sy=0.8)
    # recess frame (dark reveal), then the lit interior
    quad3d(kit, cam, _wquad(p_bl, r, x0 - 0.18, gy0 - 0.15, x1 + 0.18, gy1 + 0.18), hz("#1a1c1c", dm), z=z0)
    gl = _wquad(p_bl, r, x0, gy0, x1, gy1)
    pr = cam.poly([tuple(q) for q in gl])
    if pr:
        vs = [q[1] for q in pr[0]]
        vt, vb = min(vs), max(vs)
        kit.add(pr[0], dm, [(vt, hz("#8a5a30", dm, 0.4)), (vt + (vb - vt) * 0.45, hz("#c27c3e", dm, 0.4)),
                            (vb, hz("#e3964a", dm, 0.4))], z=z0 - 0.001, emissive=True, name="shop.glass")
    # inside
    zi = z0 - 0.002
    if inside == "display":
        # shelves at the back, a few dark goods and a mannequin or two
        for yy in (1.45, 2.15):
            quad3d(kit, cam, _wquad(p_bl, r, x0 + 0.2, yy, x1 - 0.2, yy + 0.05), hz("#6a4426", dm, 0.4), z=zi)
        k = 0
        x = x0 + 0.35
        while x < x1 - 0.4:
            w = rs.uniform(0.18, 0.4)
            yy = 1.5 if rs.rand() < 0.5 else 2.2
            h = rs.uniform(0.18, 0.42)
            quad3d(kit, cam, _wquad(p_bl, r, x, yy, x + w, yy + h), hz(mix("#5e3c22", "#3a2817", rs.rand()), dm, 0.4), z=zi)
            x += w + rs.uniform(0.25, 0.7)
            k += 1
        for m in range(1 + int((x1 - x0) > 3.0)):
            xm = x0 + (x1 - x0) * (0.3 + 0.4 * m) + rs.uniform(-0.2, 0.2)
            person(kit, cam, _wallpt(p_bl, r, xm, gy0 - 0.05), kind="stairs", h_m=1.75, color=hz("#4a2f1c", dm, 0.4),
                   z=zi - 0.0005, flip=bool(rs.rand() < 0.5))
        # a counter
        quad3d(kit, cam, _wquad(p_bl, r, x0 + 0.1, gy0, x0 + (x1 - x0) * 0.4, gy0 + 0.75), hz("#4a301c", dm, 0.4), z=zi - 0.001)
    elif inside in ("cafe", "figures"):
        if inside == "cafe":
            np_ = max(2, int((x1 - x0) / 1.4))
            for i in range(np_):
                xp = x0 + (x1 - x0) * (i + 0.5) / np_
                stroke3d(kit, cam, [_wallpt(p_bl, r, xp, gy1), _wallpt(p_bl, r, xp, gy1 - 0.85)], 0.02, hz("#3a2a1c", dm), z=zi)
                lp = _wallpt(p_bl, r, xp, gy1 - 0.9)
                u, v, d = cam.project(tuple(lp))
                if _ok(u, v, d):
                    rr = cam.px(0.3, d)
                    kit.add(ellipse_pts(u, v + rr * 0.12, rr, max(0.8, rr * 0.28), 16, 0, math.pi), d,
                            hz("#ffe2b0", d, 0.3), z=zi - 0.001, emissive=True)
                    kit.glow(u, v, d, rr * 2.6, hz(WARM["hot"], d, 0.5), 0.3, z=zi - 0.0012)
        nfig = max(2, int((x1 - x0) / 1.1))
        for i in range(nfig):
            xm = x0 + (x1 - x0) * (i + rs.uniform(0.2, 0.8)) / nfig
            seated = inside == "cafe" and rs.rand() < 0.7
            person(kit, cam, _wallpt(p_bl, r, xm, gy0 - 0.05), kind="counter" if seated else "stairs",
                   h_m=1.25 if seated else 1.75, color=hz("#3d2818", dm, 0.4), z=zi - 0.002, flip=bool(rs.rand() < 0.5))
    # mullions and a transom
    bar = hz("#221c17", dm)
    nm = max(1, int((x1 - x0) / 1.5))
    for i in range(1, nm + 1):
        xm = x0 + (x1 - x0) * i / (nm + 1)
        stroke3d(kit, cam, [_wallpt(p_bl, r, xm, gy0), _wallpt(p_bl, r, xm, gy1)], 0.06, bar, z=zi - 0.003)
    stroke3d(kit, cam, [_wallpt(p_bl, r, x0, gy1 - 0.5), _wallpt(p_bl, r, x1, gy1 - 0.5)], 0.05, bar, z=zi - 0.003)
    stroke3d(kit, cam, [_wallpt(p_bl, r, x0, gy0 + 0.02), _wallpt(p_bl, r, x1, gy0 + 0.02)], 0.08, bar, z=zi - 0.003)
    # door
    if door:
        quad3d(kit, cam, _wquad(p_bl, r, dx0 - 0.12, 0.0, dx1 + 0.12, 2.55), hz("#161818", dm), z=z0)
        dq = cam.poly([tuple(q) for q in _wquad(p_bl, r, dx0, 0.02, dx1, 2.4)])
        if dq:
            vs = [q[1] for q in dq[0]]
            kit.add(dq[0], dm, [(min(vs), hz("#6e4a2a", dm, 0.4)), (max(vs), hz("#c68442", dm, 0.4))], z=z0 - 0.001,
                    emissive=True)
        stroke3d(kit, cam, [_wallpt(p_bl, r, (dx0 + dx1) / 2, 0.02), _wallpt(p_bl, r, (dx0 + dx1) / 2, 2.4)], 0.05, bar,
                 z=z0 - 0.002)
        stroke3d(kit, cam, [_wallpt(p_bl, r, dx0, 1.7), _wallpt(p_bl, r, dx1, 1.7)], 0.05, bar, z=z0 - 0.002)
    # awning
    if awning:
        top_c, wall_c, val_c = AWNING.get(awning, AWNING["maroon"])
        ya = H - 0.15
        ax0, ax1 = x0 - 0.35, (dx1 if door else x1) + 0.35
        out_m, drop = 1.35, 0.6
        A = _wallpt(p_bl, r, ax0, ya)
        B = _wallpt(p_bl, r, ax1, ya)
        C = _wallpt(p_bl, r, ax1, ya - drop, n, out_m)
        D = _wallpt(p_bl, r, ax0, ya - drop, n, out_m)
        zA = min(cam.depth(tuple(C)), cam.depth(tuple(D))) - 0.01
        nrm = np.cross(B - A, D - A)
        seen_top = cam.faces(tuple(A), tuple(nrm if nrm[1] > 0 else -nrm))
        pa, pb = cam.project(tuple((A + B) / 2)), cam.project(tuple((C + D) / 2))
        if seen_top:
            f = linear(pa[:2], pb[:2], [(0.0, hz(wall_c, dm)), (1.0, hz(top_c, dm))])
        else:
            f = linear(pa[:2], pb[:2], [(0.0, hz("#5a2a22", dm)), (1.0, hz("#8a4a38", dm))])
        quad3d(kit, cam, [A, B, C, D], f, z=zA)
        # side cheeks
        for E, F in ((A, D), (B, C)):
            G = F - _v3((0, 0.3, 0))
            quad3d(kit, cam, [E, F, G], hz(val_c, dm), z=zA + 0.001)
        # valance
        quad3d(kit, cam, [D, C, C - _v3((0, 0.3, 0)), D - _v3((0, 0.3, 0))],
               (hz(val_c, dm), hz(mix(val_c, "#000000", 0.25), dm)), z=zA - 0.001)
    if lamp:
        lantern(kit, cam, _wallpt(p_bl, r, max(0.05, x0 - 0.55), 2.65, n, 0.25), h_m=0.6, z=z0 - 0.004)
    return {"n": n, "z": z0}


def window(kit, cam, p_bl, right, w_m=1.4, h_m=3.2, lit=True, seed=0, glow=True):
    """A tall residential window: two panes and a transom, brighter at the bottom, a soft warm
    falloff on the wall round it. lit=False: dark glass. p_bl = bottom-left corner on the wall."""
    rs = _rng(seed)
    p_bl = _v3(p_bl)
    r = _v3(right)
    r /= max(np.linalg.norm(r), 1e-9)
    dm = cam.depth(tuple(p_bl + r * w_m / 2))
    if dm <= 0.5:
        return None
    zz = min(cam.depth(tuple(p_bl)), cam.depth(tuple(p_bl + r * w_m))) - 0.005
    fr = 0.09
    tr = h_m * 0.74
    if lit and glow:
        c = cam.project(tuple(_wallpt(p_bl, r, w_m / 2, h_m * 0.4)))
        if _ok(*c):
            kit.glow(c[0], c[1], dm, cam.px(h_m * 0.85, dm), hz(WARM["mid"], dm, 0.5), 0.2, z=zz + 0.002, sy=1.0)
    quad3d(kit, cam, _wquad(p_bl, r, -0.06, -0.08, w_m + 0.06, h_m + 0.06), hz("#141617", dm), z=zz + 0.001)
    pw = (w_m - 3 * fr) / 2
    k = rs.uniform(0.85, 1.1)
    for i in range(2):
        xa = fr + i * (pw + fr)
        for (ya, yb, lo) in ((fr, tr - fr / 2, True), (tr + fr / 2, h_m - fr, False)):
            q = cam.poly([tuple(p) for p in _wquad(p_bl, r, xa, ya, xa + pw, yb)])
            if not q:
                continue
            vs = [p[1] for p in q[0]]
            vt, vb = min(vs), max(vs)
            if lit:
                if lo:
                    f = [(vt, hz(mul("#8c5c36", k), dm, 0.4)), (vt + (vb - vt) * 0.5, hz(mul("#b37742", k), dm, 0.4)),
                         (vb, hz(mul("#dc9750", k), dm, 0.4))]
                else:
                    f = [(vt, hz(mul("#7a4f30", k), dm, 0.4)), (vb, hz(mul("#a16f42", k), dm, 0.4))]
                kit.add(q[0], dm, f, z=zz, emissive=True)
            else:
                kit.add(q[0], dm, [(vt, hz("#273035", dm)), (vb, hz("#1a2125", dm))], z=zz)
    return {"d": dm}


# ---------------------------------------------------------------------------------------------
# cafe
# ---------------------------------------------------------------------------------------------
def _hull(pts):
    pts = sorted(set((round(p[0], 4), round(p[1], 4)) for p in pts))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def umbrella(kit, cam, p, r_m=1.6, z=None, pole_h=2.5):
    """A pale cafe umbrella standing at p (foot of its pole): a shallow cone, a thin valance, a dark pole."""
    p = _v3(p)
    d = cam.depth(tuple(p))
    if d <= 0.5:
        return None
    zz = d if z is None else z
    yr = pole_h - 0.35
    apex = p + _v3((0, pole_h, 0))
    rim = [p + _v3((math.cos(t) * r_m, yr, math.sin(t) * r_m)) for t in np.linspace(0, 2 * math.pi, 24, endpoint=False)]
    prim = [cam.project(tuple(q)) for q in rim]
    pa = cam.project(tuple(apex))
    if not all(_ok(*q) for q in prim + [pa]):
        return None
    stroke3d(kit, cam, [p, apex], 0.05, hz("#1c1d1d", d), z=zz + 1e-3)
    above = cam.pos[1] > yr + p[1] + 0.05
    if above:
        # the cone in gores: each panel between two ribs, lit on the side facing the shop light
        ts = np.linspace(0, 2 * math.pi, 24, endpoint=False)
        segs = []
        for i in range(24):
            j = (i + 1) % 24
            tm = (ts[i] + ts[j] + (2 * math.pi if j == 0 else 0)) / 2
            mid = p + _v3((math.cos(tm) * r_m * 0.6, (yr + pole_h) / 2, math.sin(tm) * r_m * 0.6))
            segs.append((cam.depth(tuple(mid)), i, j, tm))
        segs.sort(key=lambda x: -x[0])
        rgt = _right_of(cam)
        for k, (dd, i, j, tm) in enumerate(segs):
            facing = math.cos(tm) * rgt[0] + math.sin(tm) * rgt[2]          # +1: toward screen right
            c = mix(UMBRELLA[0], UMBRELLA[1], 0.5 + 0.5 * facing) if i % 2 == 0 else \
                mix(UMBRELLA[0], UMBRELLA[1], 0.42 + 0.5 * facing)
            tri = [(pa[0], pa[1]), (prim[i][0], prim[i][1]), (prim[j][0], prim[j][1])]
            kit.add(tri, d, hz(c, d), z=zz - 1e-3 - 1e-6 * k)
    else:
        hull = _hull([(q[0], q[1]) for q in prim] + [(pa[0], pa[1])])
        vs = [q[1] for q in hull]
        kit.add(hull, d, [(min(vs), hz(UMBRELLA[2], d, 0.6)), (max(vs), hz("#f0c88a", d, 0.6))], z=zz - 1e-3)
    # valance: the near half of the rim, a band hanging 0.14 m
    front = [q for q, t in zip(rim, np.linspace(0, 2 * math.pi, 24, endpoint=False))
             if cam.depth(tuple(q)) <= d + 0.05]
    if len(front) >= 2:
        fr = sorted(front, key=lambda q: cam.project(tuple(q))[0])
        top = [cam.project(tuple(q))[:2] for q in fr]
        bot = [cam.project(tuple(q - _v3((0, 0.17 if k % 2 else 0.09, 0))))[:2] for k, q in enumerate(fr)]
        kit.add(top + bot[::-1], d, hz(UMBRELLA[1], d), z=zz - 1.2e-3)
    return {"d": d}


def _chair(kit, loc, x, flip, col, zz):
    sgn = -1 if flip else 1
    pts = [[(x, 0), (x + 0.04, 0), (x + 0.04, 0.45), (x - 0.04 * sgn * 0, 0.45)],
           [(x + sgn * 0.38, 0), (x + sgn * 0.38 + 0.04, 0), (x + sgn * 0.38 + 0.04, 0.47), (x + sgn * 0.38, 0.47)],
           [(x - 0.02, 0.43), (x + sgn * 0.42, 0.43), (x + sgn * 0.42, 0.49), (x - 0.02, 0.49)],
           [(x - 0.03, 0.45), (x + 0.03, 0.45), (x + 0.02 - sgn * 0.06, 0.95), (x - 0.04 - sgn * 0.06, 0.95)]]
    kit.add([loc.pts(q) for q in pts], loc.d, col, z=zz)


def cafe_table(kit, cam, p, seats=2, seed=0, z=None, occupied=0.7):
    """A small round cafe table at p (floor), dark chairs, seated silhouettes."""
    rs = _rng(seed)
    p = _v3(p)
    loc = _Loc(cam, p)
    if not loc.ok:
        return None
    d = loc.d
    zz = d if z is None else z
    col = hz("#16191a", d)
    # table top (an ellipse on the plane y=0.75) + pedestal
    top = [p + _v3((math.cos(t) * 0.38, 0.75, math.sin(t) * 0.38)) for t in np.linspace(0, 2 * math.pi, 18, endpoint=False)]
    tp = cam.poly([tuple(q) for q in top])
    kit.add(loc.pts([(-0.03, 0), (0.03, 0), (0.03, 0.75), (-0.03, 0.75)]) , d, col, z=zz - 2e-4)
    kit.add(loc.pts([(-0.22, 0), (0.22, 0), (0.15, 0.04), (-0.15, 0.04)]), d, col, z=zz - 2e-4)
    if tp:
        kit.add(tp[0], d, hz("#232526", d), z=zz - 3e-4)
    for i in range(seats):
        side = 1 if i % 2 == 0 else -1
        x = side * 0.55
        flip = side > 0
        if rs.rand() < occupied:
            u, v = loc(x + side * 0.05, 0)
            kit.person(u, v, d, "counter", height_px=1.3 * loc.s, flip=flip, color=hz(INK, d), z=zz - 1e-4 * (side + 2))
        _chair(kit, loc, x, flip, col, zz - 1e-4 * (side + 2.5))
    return {"d": d}


# ---------------------------------------------------------------------------------------------
# people
# ---------------------------------------------------------------------------------------------
_PERSON_H = {"walker": 1.8, "bridge": 1.8, "stairs": 1.8, "counter": 1.3}


def person(kit, cam, p_feet, kind="walker", flip=False, h_m=None, color=None, z=None):
    """One of the city painting's figures with its feet at p_feet, 1.8 m tall (seated 1.3)."""
    u, v, d = cam.project(tuple(map(float, p_feet)))
    if not _ok(u, v, d):
        return None
    h = h_m if h_m is not None else _PERSON_H.get(kind, 1.8)
    return kit.person(u, v, d, kind, height_px=cam.px(h, d), flip=flip, color=color or hz(INK, d, 0.8),
                      z=d if z is None else z)


# ---------------------------------------------------------------------------------------------
# the palm house
# ---------------------------------------------------------------------------------------------
def glasshouse(kit, cam, x0, x1, z0, z1, y0, wall_h=9.0, vault_r=None, axis="x", bays=8, palms_inside=True,
               seed=0, plinth_h=0.9, halo=True, glow=1.0):
    """A steel-and-glass palm house in world space: glass walls on a low concrete plinth, a barrel
    vault along `axis`, end gables with a fan of glazing bars; thin dark bars over a warm glowing
    interior (brighter low), palm silhouettes inside. Reads as glass from 40 m to 600 m.
    Painter's order: everything is cut per bay and sorts at its own depth (the glowing body at
    each bay's far edge, the front bars at its near edge, the plants at their feet), so solids
    behind the house never show through it and plants in front of it stay in front, even for a
    long house seen at an angle."""
    rs = _rng(seed)
    if axis == "x":
        a0, a1, b0, b1 = float(x0), float(x1), float(z0), float(z1)

        def W(a, b, y):
            return _v3((a, y, b))
    else:
        a0, a1, b0, b1 = float(z0), float(z1), float(x0), float(x1)

        def W(a, b, y):
            return _v3((b, y, a))
    if a1 < a0:
        a0, a1 = a1, a0
    if b1 < b0:
        b0, b1 = b1, b0
    hw = (b1 - b0) / 2
    bc = (b0 + b1) / 2
    vr = hw if vault_r is None else float(vault_r)
    yp = y0 + plinth_h
    yt = y0 + wall_h
    NT = 16
    ths = np.linspace(0, math.pi, NT + 1)

    def V(a, th):
        return W(a, bc - hw * math.cos(th), yt + vr * math.sin(th))

    def dep(pts):
        return [cam.depth(tuple(p)) for p in pts]

    corners = [W(a, b, y) for a in (a0, a1) for b in (b0, b1) for y in (y0, yt + vr)]
    ds = dep(corners)
    dmin, dmax = min(ds), max(ds)
    dc = cam.depth(tuple(W((a0 + a1) / 2, bc, yt)))
    if dmax <= 0.5:
        return None
    bay = (a1 - a0) / bays
    acuts = [a0 + bay * i for i in range(bays + 1)]
    s_c = cam.px(1.0, max(dc, 0.5))

    def row(y):
        return cam.project(tuple(W((a0 + a1) / 2, bc, y)))[1]
    vtop, vwall, vbot = row(yt + vr), row(yt), row(yp)
    g = glow
    f_glow = [(vtop, hz(mix("#3e3a36", "#7a6040", g), dc, 0.6)), (vwall, hz(mix("#5a4632", "#a57844", g), dc, 0.6)),
              (vwall + (vbot - vwall) * 0.5, hz(mix("#6a4e32", "#cf9a4c", g), dc, 0.6)),
              (vbot, hz(mix("#7a5634", "#e9aa52", g), dc, 0.6))]
    # faces, cut per bay: (pts3, normal, kind, bay index or -1)
    faces = []
    for i in range(bays):
        aa, ab = acuts[i], acuts[i + 1]
        faces.append(([W(aa, b0, yp), W(ab, b0, yp), W(ab, b0, yt), W(aa, b0, yt)], W(0, -1, 0) - W(0, 0, 0), "side", i))
        faces.append(([W(aa, b1, yp), W(ab, b1, yp), W(ab, b1, yt), W(aa, b1, yt)], W(0, 1, 0) - W(0, 0, 0), "side", i))
        for j in range(NT):
            tm = (ths[j] + ths[j + 1]) / 2
            nrm = W(0, -math.cos(tm), math.sin(tm)) - W(0, 0, 0)
            faces.append(([V(aa, ths[j]), V(ab, ths[j]), V(ab, ths[j + 1]), V(aa, ths[j + 1])], nrm, "vault", i))
    faces.append(([W(a0, b0, yp), W(a0, b1, yp)] + [V(a0, th) for th in ths][::-1], W(-1, 0, 0) - W(0, 0, 0), "gable", -1))
    faces.append(([W(a1, b0, yp), W(a1, b1, yp)] + [V(a1, th) for th in ths][::-1], W(1, 0, 0) - W(0, 0, 0), "gable", -1))
    seen = [cam.faces(tuple(np.mean(f[0], 0)), tuple(f[1])) for f in faces]
    # 1) the glowing body: every face (front and back) behind everything inside its bay
    bay_far = []
    for i in range(bays):
        bay_far.append(max(dep([W(a, b, y) for a in (acuts[i], acuts[i + 1]) for b in (b0, b1) for y in (y0, yt + vr)])))
    for pts, nrm, kind, bi in faces:
        zg = bay_far[bi] if bi >= 0 else bay_far[0 if np.allclose(pts[0], W(a0, b0, yp)) else -1]
        quad3d(kit, cam, pts, f_glow, z=zg + 0.06, name="gh.glow")
    far_sign = 1 if not cam.faces(tuple(W((a0 + a1) / 2, b1, yp + 1)), tuple(W(0, 1, 0) - W(0, 0, 0))) else -1
    if s_c * (a1 - a0) > 30:
        for i in range(max(2, bays // 2)):
            a = a0 + (a1 - a0) * (i + rs.uniform(0.25, 0.75)) / max(2, bays // 2)
            q = W(a, bc + far_sign * 0.6 * hw, yp + 1.2)
            u, v, d = cam.project(tuple(q))
            if _ok(u, v, d):
                kit.glow(u, v, d, cam.px(wall_h * 0.55, d), hz("#e08a3c", d, 0.5), 0.22 * g, z=d + 0.05, sy=0.8)
    bar_dark = hz("#1e2223", dc)
    bar_back = hz(mix("#1e2223", "#a57844", 0.5), dc, 0.6)
    main_w, minor_w = 0.15, 0.055
    nsub = int(np.clip(cam.px(bay, dc) / 14.0, 1, 5))       # mullions per bay, by on-screen size
    minor_ok = nsub >= 2 and cam.px(bay / nsub, dc) > 3.5
    ntr = int(np.clip(cam.px(wall_h, dc) / 45.0, 0, 4))
    transoms = [yp + (yt - yp) * (k + 1) / (ntr + 1) for k in range(ntr)]

    def zof(pts, back):
        dd = dep(pts)
        return (max(dd) + 0.04) if back else (min(dd) - 0.02)

    def bar(pts, w, color, back, alpha=1.0):
        stroke3d(kit, cam, pts, w, color, z=zof(pts, back), alpha=alpha)

    def side_bars(bpos, color, back, wmul=1.0, alpha=1.0):
        for i in range(bays + 1):
            a = acuts[i]
            bar([W(a, bpos, yp), W(a, bpos, yt)], main_w * wmul, color, back, alpha)
            if minor_ok and i < bays:
                for k in range(1, nsub):
                    aa = a + bay * k / nsub
                    bar([W(aa, bpos, yp), W(aa, bpos, yt)], minor_w * wmul, color, back, alpha * 0.9)
        for y in [yp, yt] + transoms:
            for i in range(bays):
                bar([W(acuts[i], bpos, y), W(acuts[i + 1], bpos, y)], (main_w if y in (yp, yt) else minor_w * 1.3) * wmul,
                    color, back, alpha)

    def gable_bars(apos, color, back, wmul=1.0, alpha=1.0):
        bar([V(apos, th) for th in ths], main_w * 1.3 * wmul, color, back, alpha)
        for bpos in (b0, b1):
            bar([W(apos, bpos, yp), W(apos, bpos, yt)], main_w * wmul, color, back, alpha)
        bar([W(apos, b0, yt), W(apos, b1, yt)], main_w * wmul, color, back, alpha)
        nfan = 10 if cam.px(hw, dc) > 40 else 6
        cc = W(apos, bc, yt)
        for k in range(1, nfan):
            bar([cc, V(apos, math.pi * k / nfan)], minor_w * 1.2 * wmul, color, back, alpha)
        if cam.px(hw, dc) > 40:
            bar([W(apos, bc - hw * 0.45 * math.cos(th), yt + vr * 0.45 * math.sin(th)) for th in ths],
                minor_w * 1.2 * wmul, color, back, alpha)
        nv = 6 if cam.px(hw, dc) > 30 else 3
        for k in range(1, nv):
            bb = b0 + (b1 - b0) * k / nv
            bar([W(apos, bb, yp), W(apos, bb, yt)], minor_w * wmul, color, back, alpha)
        for y in transoms:
            bar([W(apos, b0, y), W(apos, b1, y)], minor_w * wmul, color, back, alpha)

    def vis(a, th):
        return cam.faces(tuple(V(a, th)), tuple(W(0, -math.cos(th), math.sin(th)) - W(0, 0, 0)))

    def vault_bars(color, front, wmul=1.0, alpha=1.0):
        back = not front
        for i in range(bays + 1):
            a = acuts[i]
            pts = [V(a, th) for th in ths if vis(a, th) == front]
            if len(pts) >= 2:
                bar(pts, main_w * wmul, color, back, alpha)
            if minor_ok and i < bays:
                for k in range(1, nsub):
                    aa = a + bay * k / nsub
                    pts = [V(aa, th) for th in ths if vis(aa, th) == front]
                    if len(pts) >= 2:
                        bar(pts, minor_w * wmul, color, back, alpha * 0.9)
        npur = 12 if cam.px(vr, dc) > 60 else (8 if cam.px(vr, dc) > 25 else 4)
        lines = [(math.pi * k / npur, minor_w * 1.2) for k in range(1, npur)] + [(math.pi / 2, main_w * 1.4)]
        for th, w in lines:
            for i in range(bays):
                am = (acuts[i] + acuts[i + 1]) / 2
                if vis(am, th) == front:
                    bar([V(acuts[i], th), V(acuts[i + 1], th)], w * wmul, color, back, alpha)

    # 2) the far faces' bars, seen through the glass (low contrast)
    if not cam.faces(tuple(W((a0 + a1) / 2, b0, yp + 1)), tuple(W(0, -1, 0) - W(0, 0, 0))):
        side_bars(b0, bar_back, True, 0.8, 0.8)
    if not cam.faces(tuple(W((a0 + a1) / 2, b1, yp + 1)), tuple(W(0, 1, 0) - W(0, 0, 0))):
        side_bars(b1, bar_back, True, 0.8, 0.8)
    for apos, nx in ((a0, -1), (a1, 1)):
        if not cam.faces(tuple(W(apos, bc, yp + 1)), tuple(W(nx, 0, 0) - W(0, 0, 0))):
            gable_bars(apos, bar_back, True, 0.8, 0.8)
    vault_bars(bar_back, front=False, wmul=0.8, alpha=0.7)

    # 3) interior planting: back row (sinks into the glow), a warm veil, mid row, dense uplit front row
    if palms_inside:
        tallest = wall_h + vr * 0.8
        n_in = max(3, int((a1 - a0) / 3.2))
        big = cam.px(1.0, dc) > 2.0
        for ri, (boff, lt) in enumerate(((0.5, 0.25), (0.05, 0.55))):
            bpos = bc + far_sign * boff * hw
            for i in range(n_in):
                a = a0 + (a1 - a0) * (i + rs.uniform(0.2, 0.8)) / n_in
                kind = "feather" if rs.rand() < 0.6 else ("fan" if rs.rand() < 0.5 else "banana")
                hgt = rs.uniform(0.65, 1.0) * tallest * (0.5 if kind == "banana" else 1.0)
                palm(kit, cam, W(a, bpos, yp), hgt, kind=kind, lit=lt, seed=seed * 17 + i + 50 * ri,
                     lean=rs.uniform(-1, 1))
            if ri == 0:
                # the warm veil: just in front of the back row, per bay
                for pts, nrm, kind, bi in faces:
                    if bi < 0:
                        am = a0 + 0.3 if nrm[0 if axis == "x" else 2] < 0 else a1 - 0.3
                    else:
                        am = (acuts[bi] + acuts[bi + 1]) / 2
                    zv = cam.depth(tuple(W(am, bpos, yp))) - 0.3
                    quad3d(kit, cam, pts, f_glow, z=zv, alpha=0.3, name="gh.veil")
        if big:
            bpos = bc - far_sign * 0.55 * hw
            a = a0 + rs.uniform(0.3, 1.0)
            k = 0
            while a < a1 - 0.5:
                q = W(a, bpos + rs.uniform(-0.5, 0.5), yp)
                c = rs.rand()
                if c < 0.4:
                    fern(kit, cam, q, rs.uniform(1.4, 2.4), lit=0.7, seed=seed + 7 * k)
                elif c < 0.7:
                    bush(kit, cam, q, rs.uniform(1.8, 3.0), rs.uniform(1.6, 2.6), lit=0.7, seed=seed + 3 * k)
                else:
                    palm(kit, cam, q, rs.uniform(3.0, 4.5), kind="banana", lit=0.7, seed=seed + 11 * k)
                if k % 2 == 0:
                    uq = W(a, bpos - far_sign * 0.8, yp + 0.1)
                    uplight(kit, cam, uq, reach_m=2.0, strength=0.45, core=False, z=cam.depth(tuple(uq)) - 0.01)
                a += rs.uniform(1.0, 1.8)
                k += 1
        for i in range(max(2, bays // 2)):
            a = a0 + (a1 - a0) * (i + rs.uniform(0.25, 0.75)) / max(2, bays // 2)
            q = W(a, bc - far_sign * 0.3 * hw, yp + 0.8)
            u, v, d = cam.project(tuple(q))
            if _ok(u, v, d):
                kit.glow(u, v, d, cam.px(wall_h * 0.55, d), hz("#e0943f", d, 0.5), 0.22 * g, z=d, sy=0.9)
    # 4) front glass: a pale sheen on the upper vault panes, then the dark bars
    for i, (pts, nrm, kind, bi) in enumerate(faces):
        if kind == "vault" and seen[i]:
            quad3d(kit, cam, pts, hz("#e0b070", dc, 0.6), at="min", zoff=-0.01, alpha=0.035 * g, blend="add")
    if cam.faces(tuple(W((a0 + a1) / 2, b0, yp + 1)), tuple(W(0, -1, 0) - W(0, 0, 0))):
        side_bars(b0, bar_dark, False)
    if cam.faces(tuple(W((a0 + a1) / 2, b1, yp + 1)), tuple(W(0, 1, 0) - W(0, 0, 0))):
        side_bars(b1, bar_dark, False)
    for apos, nx in ((a0, -1), (a1, 1)):
        if cam.faces(tuple(W(apos, bc, yp + 1)), tuple(W(nx, 0, 0) - W(0, 0, 0))):
            gable_bars(apos, bar_dark, False)
    vault_bars(bar_dark, front=True)
    # plinth (concrete), front faces only, per bay
    for i in range(bays):
        aa, ab = acuts[i], acuts[i + 1]
        for bpos, nb in ((b0, -1), (b1, 1)):
            pts = [W(aa, bpos, y0), W(ab, bpos, y0), W(ab, bpos, yp), W(aa, bpos, yp)]
            if cam.faces(tuple(np.mean(pts, 0)), tuple(W(0, nb, 0) - W(0, 0, 0))):
                quad3d(kit, cam, pts, (hz(CONC["wash2"], dc), hz(CONC["shadow"], dc)), at="min", zoff=-0.03)
    for apos, nx in ((a0, -1), (a1, 1)):
        pts = [W(apos, b0, y0), W(apos, b1, y0), W(apos, b1, yp), W(apos, b0, yp)]
        if cam.faces(tuple(np.mean(pts, 0)), tuple(W(nx, 0, 0) - W(0, 0, 0))):
            quad3d(kit, cam, pts, (hz(CONC["wash2"], dc), hz(CONC["shadow"], dc)), at="min", zoff=-0.03)
    if halo:
        u, v, d = cam.project(tuple(W((a0 + a1) / 2, bc, yp + wall_h * 0.4)))
        if _ok(u, v, d):
            kit.glow(u, v, d, cam.px((a1 - a0) * 0.6 + 4, d), hz(WARM["glass"], d, 0.5), 0.06 * g, z=dmin - 0.05, sy=0.6)
    return {"dmin": dmin, "dmax": dmax, "z_front": dmin - 0.02}
