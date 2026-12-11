#!/usr/bin/env python3
"""gk3d.py -- the SOLID-GEOMETRY half of THE GARDENS paint kit.

Describe a megastructure in world metres (boxes, battered tiers, stairs, parapets, railings,
floors), pick a camera (cam.py), and get flat painted polygons on a layerkit Kit in the look of
the owner's reference (gardens/reference/concept_user.png): neutral warm-grey concrete with one
lit side and one shadow side, calm floors, walls falling to near-black far below the lit levels,
the game's teal fog with distance, and painted warm washes round the lights.

    import sys
    sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
    sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")
    from layerkit import Kit
    from cam import Cam
    from gk3d import Scene, backdrop, near_slab, CONCRETE, CONCRETE_DARK, FLOOR, STAIR

    kit = Kit("city")
    cam = Cam((-40, 16, 70), yaw_deg=28, v0=350)
    backdrop(kit, cam)
    sc = Scene(kit, cam)
    sc.tier((-61.5, 61.5, -120, 1.5), (-60, 60, -120, 0), 0, 8)      # battered (talud) tier
    sc.box(-52, 52, 8, 16, -120, -14)                                  # a terrace block
    sc.floor(-80, 60, 0, 24, 0)                                        # the promenade
    sc.stair((-5, 0, 12), (5, 0, 12), 8, 12)                           # climbs north (-z) from z 12
    sc.parapet((-60, 8, 0), (-6, 8, 0)); sc.rail((-70, 0, 24), (20, 0, 24))
    sc.wash((-20, 1.5, 1.0), 7.0)                                      # a shop door's light
    sc.flush()                                                          # sort + emit
    near_slab(kit, "left", 200, windows=3)
    kit.render(path)

WORLD: x east, y up, z south (metres), as in the game and cam.py.

API
  Scene(kit, cam, haze=1.0, light_yaw=None, lit_y=None, black_y=None, split_m=7.0, haze_from=60.0)
      haze      weight of the game's distance fog on face colours (0 = none)
      haze_from the fog counts from this distance (the measured colours already are on-screen
                colours at the reference's 40-80 m): a few percent at 100 m, about 0.4 at 600 m
      light_yaw world yaw (deg, like Cam.yaw) of the horizontal direction the light comes FROM;
                default: from the picture's left and a little from the scene (cam.yaw + 315):
                faces turned strongly to the left are the lit warm-grey side, faces turned to
                the camera are mid slate (they get their warmth from washes), faces turned
                right are the dark slate side
      lit_y     faces are fully lit down to this height; default: the lowest floor
      black_y   ... and reach DEEP (#10191e) at this height; default lit_y - 20
      split_m   long faces are cut into pieces about this long (painter's order + interleaving)
      lips      paint a thin light lip (lip_px on screen) on every visible top edge of boxes,
                tiers, prisms, parapets and floors: the reference's terrace edges catching light
      step_px   stairs are stylised: never more steps than keep each riser this many px tall
  .box(x0, x1, y0, y1, z0, z1, mat, name, skip)    skip: letters of faces to leave out:
                                                    t b n s e w (n = -z, s = +z, e = +x, w = -x)
  .tier(bottom_rect, top_rect, y0, y1, mat, skip)  frustum (x0, x1, z0, z1) at y0 -> at y1
  .prism(base_pts, height, mat, skip_top=False)     vertical prism over any convex footprint
  .quad(pts3d, mat_or_fill, kind="wall", z_bias=0, two_sided=None, emissive=None, name=None)
      any planar convex polygon. kind: wall | top | under | glow. A Mat is shaded by the normal;
      a fill ("#hex", (top, bottom), any layerkit fill) is used as is (hazed if it is a colour).
      glow = emissive, never washed, two-sided.
  .stair(foot_a, foot_b, rise_m, run_m, side_walls=True, mat=STAIR, wall_mat=CONCRETE,
         wall_w=1.1, wall_h=0.9, direction=None, end_block=True)
      foot_a -> foot_b is the lower nosing line on the floor; the flight climbs to the LEFT of
      a -> b seen from above (a west, b east: it climbs north), or along `direction` (x, z).
      Returns dict(top_a, top_b, dir, n_steps).
  .parapet(p0, p1, h=1.1, t=0.35, mat=CONCRETE, side=0)   side -1/0/+1: to the left / centred /
      to the right of p0 -> p1
  .rail(p0, p1, h=1.1, post_m=2.15, color=RAIL)            thin dark railing
  .floor(x0, x1, z0, z1, y, mat=FLOOR)                     a walkable top face
  .wash(p, reach_m, strength=1.0, color="#e59949", kinds=("wall", "top"))
  .flush()                    sort far to near and emit kit.slab(...) calls, then the washes
  .at(p) -> (u, v, d)        screen point and depth of a world point
  .person(p, kind="walker", flip=False)   one of the painting's figures standing at p

  backdrop(kit, cam, seed=1, viaduct=True, train=True, viaduct_d=300.0, viaduct_span=(-120, 900),
           viaduct_row=None, behind=True, lift=0.0, scale=1.0, floor_fog=0.0)
                                                screen space, always behind the solids; lift raises
                                                the tower tops (px), scale shrinks the towers for far
                                                views (0.55 from 300 m), floor_fog dissolves their feet
  materials: CONCRETE CONCRETE_DARK FASCIA FLOOR STAIR PARAPET NEAR (the near-black neighbour)
  near_slab(kit, side="left", width_px=200, windows=3, d=16.0)

PAINTER'S ORDER. Faces turned away are culled (cam.faces). The rest are cut into pieces (split_m),
clipped at the near plane and projected. Every pair of pieces whose screen polygons overlap is
ordered by a plane test (which one lies on the camera side of the other's plane, exact for
convex non-intersecting pieces); the pieces are then sorted topologically, farthest first, and
cycles are broken by depth. The order becomes each part's layerkit z: the true mean depth of
the piece, nudged only where the order needs it, so other parts (plants, people from gkflora)
interleave by their own depth. Walkable tops sort at their FAR edge instead, so whatever stands on
a floor (plants, planters, people, tables, sorted by gkflora at their feet) draws over it. Coplanar pieces keep (z_bias, call order): a door quad added after
its wall lies on the wall.

WASH. A warm painted light: on every receiving face within reach the light's foot point on the
face's plane is the centre of a soft additive radial fill (clipped to that face piece, drawn right
after it), weaker the farther the source stands off the plane. A light 1.5 m above a floor and
0.5 m off a wall paints both the trapezoid on the floor and the glow on the wall.
"""
from __future__ import annotations

import heapq
import math
import os
import sys

import numpy as np


def _rng(seed):
    """a seeded generator; any int works (negative seeds wrap)"""
    return np.random.RandomState(int(seed) % (2 ** 32))

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
for _p in (os.path.join(ROOT, "tools"), HERE):
    if _p not in sys.path:
        sys.path.insert(0, _p)

import layerkit as lk                       # noqa: E402
from layerkit import W, H, V, radial, mix, mul, rgb, hexc   # noqa: E402
from cam import Cam                          # noqa: E402,F401

DEEP = "#10191e"          # walls far below the lit levels
RAIL = "#16191b"          # thin railings (dark, like the city painting's)


# ---------------------------------------------------------------------------------------------
# materials
# ---------------------------------------------------------------------------------------------
class Mat:
    """Colours of a surface by face orientation, measured on the owner's reference.
    lit / shade: (top, foot) of a vertical face turned fully to / away from the light;
    top: (far, near) of a horizontal face seen from above; under: faces seen from below;
    slope_lift: how much a battered (upward-tilted) face lightens toward `top_lit`."""

    def __init__(self, name, lit, shade, top, under, slope=None, foot_dark=1.0):
        self.name = name
        self.lit = lit
        self.shade = shade
        self.top = top
        self.under = under
        self.slope = slope or mix(lit[0], "#5e5a56", 0.5)
        self.foot_dark = foot_dark

    def tinted(self, name, k):
        """the same material, every colour times k"""
        f = lambda c: mul(c, k)
        return Mat(name, tuple(map(f, self.lit)), tuple(map(f, self.shade)), tuple(map(f, self.top)),
                   f(self.under), f(self.slope))


# Measured on the reference: the faces turned toward the viewer are dark SLATE (#21272d .. #2c3337,
# #263037), only faces turned to the light (and battered faces looking up) are the warm-grey
# #454546 .. #5b5754; floors are calm #34383b .. #3e4142 and warm up under the washes.
CONCRETE = Mat("concrete", lit=("#4c4a48", "#42413f"), shade=("#232b31", "#1d252b"),
               top=("#3c3f41", "#35393c"), under="#161c20", slope="#5a5753")
CONCRETE_DARK = Mat("concrete_dark", lit=("#403f3f", "#363839"), shade=("#1f272d", "#1a2227"),
                    top=("#36393b", "#303436"), under="#13191c", slope="#4c4a48")
FASCIA = Mat("fascia", lit=("#353d3f", "#2e3638"), shade=("#243036", "#1d282e"),
             top=("#3b3c3a", "#363737"), under="#161c1f", slope="#44484a")
FLOOR = Mat("floor", lit=("#4a4846", "#42413f"), shade=("#2c3338", "#252c31"),
            top=("#3e4142", "#373b3d"), under="#161c20", slope="#55524e")
STAIR = Mat("stair", lit=("#43423f", "#3c3c3a"), shade=("#2b3135", "#262c30"),
            top=("#67625b", "#5f5a54"), under="#161c20", slope="#5a5651")
PARAPET = Mat("parapet", lit=("#55524f", "#4b4948"), shade=("#2c3338", "#262d32"),
              top=("#57544f", "#504d4a"), under="#161c20", slope="#5b5754")
# the neighbouring near-black tower that crops a frame edge (the reference's left slab)
NEAR = Mat("near", lit=("#18242b", "#141e24"), shade=("#0f161b", "#0c1317"),
           top=("#1a2328", "#161e23"), under="#0a0f12", slope="#1c272d")
MATS = {m.name: m for m in (CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, STAIR, PARAPET, NEAR)}


# ---------------------------------------------------------------------------------------------
# small vector helpers
# ---------------------------------------------------------------------------------------------
def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _scl(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _norm(a):
    L = math.sqrt(_dot(a, a))
    return (a[0] / L, a[1] / L, a[2] / L) if L > 1e-12 else (0.0, 0.0, 0.0)


def _centroid(pts):
    n = float(len(pts))
    return (sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n, sum(p[2] for p in pts) / n)


def _newell(pts):
    nx = ny = nz = 0.0
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        nx += (a[1] - b[1]) * (a[2] + b[2])
        ny += (a[2] - b[2]) * (a[0] + b[0])
        nz += (a[0] - b[0]) * (a[1] + b[1])
    return _norm((nx, ny, nz))


def _smooth(e0, e1, x):
    if e1 == e0:
        return 0.0
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def _lerp3(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def _sat_overlap(A, B, tol):
    """True if convex screen polygons A and B overlap by more than tol px (separating axes)."""
    for P in (A, B):
        n = len(P)
        for i in range(n):
            x0, y0 = P[i]
            x1, y1 = P[(i + 1) % n]
            ax, ay = y0 - y1, x1 - x0
            L = math.hypot(ax, ay)
            if L < 1e-9:
                continue
            ax /= L
            ay /= L
            pa = [ax * p[0] + ay * p[1] for p in A]
            pb = [ax * p[0] + ay * p[1] for p in B]
            if min(max(pa), max(pb)) - max(min(pa), min(pb)) <= tol:
                return False
    return True


# ---------------------------------------------------------------------------------------------
# faces
# ---------------------------------------------------------------------------------------------
class _Face:
    __slots__ = ("pts", "n", "kind", "mat", "fill", "z_bias", "name", "seq", "two_sided", "emissive",
                 "rail", "receive", "parent", "solid_c", "color")

    def __init__(self, pts, n, kind, mat, fill, z_bias, name, seq, two_sided, emissive, receive=True):
        self.pts = [tuple(float(c) for c in p) for p in pts]
        self.n = n
        self.kind = kind
        self.mat = mat
        self.fill = fill
        self.z_bias = float(z_bias)
        self.name = name
        self.seq = seq
        self.two_sided = two_sided
        self.emissive = emissive
        self.rail = None           # (p0, p1, h, post_m) for railings
        self.receive = receive
        self.color = None


class _Piece:
    __slots__ = ("face", "pts", "poly", "dmin", "dmax", "dmean", "n", "p0", "bbox", "z", "idx", "fill", "zb")


class Scene:
    def __init__(self, kit, cam, haze=1.0, light_yaw=None, lit_y=None, black_y=None, split_m=7.0, haze_from=60.0, lips=True, lip_px=1.3, step_px=3.4):
        self.kit = kit
        self.haze_from = float(haze_from)
        self.lips = bool(lips)
        self.lip_px = float(lip_px)
        self.step_px = float(step_px)
        self.cam = cam
        self.haze_w = float(haze)
        ly = (cam.yaw + 315.0) if light_yaw is None else float(light_yaw)
        a = math.radians(ly)
        # light_yaw is a heading like the camera's: the direction the light comes FROM
        self.L = (math.sin(a), 0.0, -math.cos(a))
        self.lit_y = lit_y
        self.black_y = black_y
        self.split_m = float(split_m)
        self.faces: list = []
        self.washes: list = []
        self.floors_y: list = []
        self._seq = 0
        self.stats = {}

    # ---- helpers ----------------------------------------------------------------------------
    def at(self, p):
        return self.cam.project(p)

    def depth(self, p):
        return self.cam.depth(p)

    def _next(self):
        self._seq += 1
        return self._seq

    def _face(self, pts, mat, kind=None, n=None, fill=None, z_bias=0.0, name=None, two_sided=False,
              emissive=False, receive=True):
        if n is None:
            n = _newell(pts)
        if kind is None:
            kind = "top" if n[1] > 0.7 else ("under" if n[1] < -0.7 else "wall")
        f = _Face(pts, n, kind, mat, fill, z_bias, name, self._next(), two_sided, emissive, receive)
        self.faces.append(f)
        return f

    def _solid(self, polys, mat, name=None, keep=None):
        """a convex solid from its face polygons: outward normals point away from its centre."""
        allp = [p for poly in polys for p in poly]
        c = _centroid(allp)
        out = []
        for i, poly in enumerate(polys):
            if keep is not None and not keep[i]:
                continue
            n = _newell(poly)
            if _dot(n, _sub(_centroid(poly), c)) < 0:
                n = _scl(n, -1.0)
            f = self._face(poly, mat, n=n, name=name)
            out.append(f)
            if n[1] > 0.99:
                self._lip(poly, mat)
        return out

    # ---- solids -----------------------------------------------------------------------------
    def box(self, x0, x1, y0, y1, z0, z1, mat=CONCRETE, name=None, skip=""):
        x0, x1 = min(x0, x1), max(x0, x1)
        y0, y1 = min(y0, y1), max(y0, y1)
        z0, z1 = min(z0, z1), max(z0, z1)
        faces = {
            "t": [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
            "b": [(x0, y0, z0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0)],
            "n": [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
            "s": [(x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1)],
            "e": [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
            "w": [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)],
        }
        normals = {"t": (0, 1, 0), "b": (0, -1, 0), "n": (0, 0, -1), "s": (0, 0, 1), "e": (1, 0, 0), "w": (-1, 0, 0)}
        out = []
        for k, poly in faces.items():
            if k in skip:
                continue
            out.append(self._face(poly, mat, n=tuple(float(c) for c in normals[k]), name=name))
            if k == "t":
                self._lip(poly, mat)
        return out

    def tier(self, bottom_rect, top_rect, y0, y1, mat=CONCRETE, name=None, skip=""):
        """frustum: battered (talud) walls from bottom rect (x0, x1, z0, z1) at y0 to top rect at y1"""
        bx0, bx1, bz0, bz1 = bottom_rect
        tx0, tx1, tz0, tz1 = top_rect
        B = [(bx0, y0, bz0), (bx1, y0, bz0), (bx1, y0, bz1), (bx0, y0, bz1)]
        T = [(tx0, y1, tz0), (tx1, y1, tz0), (tx1, y1, tz1), (tx0, y1, tz1)]
        polys = {"t": T[::-1], "b": B,
                 "n": [B[0], T[0], T[1], B[1]], "e": [B[1], T[1], T[2], B[2]],
                 "s": [B[2], T[2], T[3], B[3]], "w": [B[3], T[3], T[0], B[0]]}
        keys = list(polys)
        return self._solid([polys[k] for k in keys], mat, name, keep=[k not in skip for k in keys])

    def prism(self, base_pts, height, mat=CONCRETE, name=None, skip_top=False, skip_bottom=True):
        """vertical prism over a convex footprint [(x, y, z), ...] (all at the same y)"""
        base = [tuple(p) for p in base_pts]
        top = [(p[0], p[1] + height, p[2]) for p in base]
        polys, keep = [base, top[::-1]], [not skip_bottom, not skip_top]
        for i in range(len(base)):
            j = (i + 1) % len(base)
            polys.append([base[i], base[j], top[j], top[i]])
            keep.append(True)
        return self._solid(polys, mat, name, keep=keep)

    def quad(self, pts3d, mat_or_fill=CONCRETE, kind="wall", z_bias=0.0, two_sided=None, emissive=None,
             name=None, receive=None):
        pts = [tuple(float(c) for c in p) for p in pts3d]
        n = _newell(pts)
        glow = kind == "glow"
        mat = mat_or_fill if isinstance(mat_or_fill, Mat) else None
        fill = None if mat is not None else mat_or_fill
        ts = (glow or mat is None) if two_sided is None else two_sided
        em = glow if emissive is None else emissive
        rc = (not glow) if receive is None else receive
        return self._face(pts, mat, kind=kind, n=n, fill=fill, z_bias=z_bias, name=name, two_sided=ts,
                          emissive=em, receive=rc)

    def floor(self, x0, x1, z0, z1, y, mat=FLOOR, name=None):
        x0, x1 = min(x0, x1), max(x0, x1)
        z0, z1 = min(z0, z1), max(z0, z1)
        self.floors_y.append(float(y))
        pts = [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]
        f = self._face(pts, mat, kind="top", n=(0.0, 1.0, 0.0), name=name)
        self._lip(pts, mat)
        return f

    def _lip(self, top_pts, mat):
        """thin light lips on the visible edges of a horizontal top (seen from above)"""
        if not self.lips or mat is None:
            return
        cam = self.cam
        y = top_pts[0][1]
        if cam.pos[1] <= y + 0.05:
            return
        c = _centroid(top_pts)
        for i in range(len(top_pts)):
            p, q = top_pts[i], top_pts[(i + 1) % len(top_pts)]
            e = _norm((q[2] - p[2], 0.0, -(q[0] - p[0])))
            mid = _lerp3(p, q, 0.5)
            if _dot(e, _sub(mid, c)) < 0:
                e = _scl(e, -1.0)
            if not cam.faces(mid, e):
                continue
            dm = max(min(cam.depth(p), cam.depth(q)), 0.6)
            m = min(0.6, max(0.04, self.lip_px * dm / cam.f))
            o = _scl(e, 0.03)
            pa, pb = _add(p, o), _add(q, o)
            t = 0.5 + 0.5 * _dot(e, self.L)
            col = mix(mix(mat.shade[0], mat.top[0], 0.5), mix(mat.lit[0], "#6a655e", 0.55), t)
            self.quad([pa, pb, (pb[0], y - m, pb[2]), (pa[0], y - m, pa[2])], col, kind="wall", two_sided=False,
                      name="lip")

    def parapet(self, p0, p1, h=1.1, t=0.35, mat=PARAPET, side=0, name=None):
        d = _sub(p1, p0)
        dh = _norm((d[0], 0.0, d[2]))
        left = (dh[2], 0.0, -dh[0])            # left of p0 -> p1 seen from above (x east, z south)
        off = {-1: (0.0, t), 0: (-t / 2.0, t / 2.0), 1: (-t, 0.0)}[side]
        # side -1 = to the left: the band spans [0, t] along `left`; +1: [-t, 0]
        a0, a1 = _add(p0, _scl(left, off[0])), _add(p0, _scl(left, off[1]))
        b0, b1 = _add(p1, _scl(left, off[0])), _add(p1, _scl(left, off[1]))
        return self.prism([a0, b0, b1, a1], h, mat, name=name)

    def rail(self, p0, p1, h=1.1, post_m=2.15, color=RAIL, name=None):
        """a thin railing: top rail, mid rail, posts. Cut into pieces for the painter's order."""
        L = math.dist(p0, p1)
        n = max(1, int(math.ceil(L / self.split_m)))
        out = []
        for i in range(n):
            a = _lerp3(p0, p1, i / n)
            b = _lerp3(p0, p1, (i + 1) / n)
            pts = [a, b, (b[0], b[1] + h, b[2]), (a[0], a[1] + h, a[2])]
            f = self._face(pts, None, kind="rail", n=_newell(pts), fill=color, name=name or "rail",
                           two_sided=True, receive=False)
            f.rail = (a, b, h, post_m, i == 0, L * i / n, L)
            out.append(f)
        return out

    # ---- stairs -----------------------------------------------------------------------------
    def stair(self, foot_a, foot_b, rise_m, run_m, side_walls=True, mat=STAIR, wall_mat=CONCRETE, wall_w=1.1,
              wall_h=0.9, direction=None, end_block=True, name=None):
        a = tuple(float(c) for c in foot_a)
        b = (float(foot_b[0]), a[1], float(foot_b[2]))
        w = _sub(b, a)
        wu = _norm(w)
        if direction is None:
            dr = _norm((w[2], 0.0, -w[0]))
        else:
            dr = _norm((float(direction[0]), 0.0, float(direction[1])))
        y0 = a[1]
        up = (0.0, 1.0, 0.0)
        nm = name or "stair"
        mid = _add(_lerp3(a, b, 0.5), _scl(dr, run_m / 2))
        dm = max(self.cam.depth(mid), 1.0)
        # stylised steps: real 16.5 cm risers, but never finer than step_px on screen (no moire)
        n = max(1, int(round(rise_m / 0.165)))
        n = max(1, min(n, int(self.cam.px(rise_m, dm) / self.step_px)))
        r, t = rise_m / n, run_m / n
        # how big a riser is on screen: collapse to a sloped band when the steps are sub-pixel
        if self.cam.px(r, dm) < 1.4:
            top_a = _add(_add(a, _scl(dr, run_m)), (0, rise_m, 0))
            top_b = _add(_add(b, _scl(dr, run_m)), (0, rise_m, 0))
            k = mix(mat.top[0], mat.lit[0], 0.35)
            band = Mat(mat.name + "_far", (k, k), (k, k), (k, k), mat.under, slope=k)
            self._face([a, b, top_b, top_a], band, kind="top", name=nm)
            # the solid under the flight (side triangles) when no walls hide it
            if not side_walls:
                for p, q in ((a, top_a), (b, top_b)):
                    tri = [p, (q[0], y0, q[2]), q]
                    self.quad(tri, mat, kind="wall", two_sided=True, name=nm)
        else:
            for k in range(n):
                s0, s1 = k * t, (k + 1) * t
                ya, yb = y0 + k * r, y0 + (k + 1) * r
                pa, pb = _add(a, _scl(dr, s0)), _add(b, _scl(dr, s0))
                riser = [(pa[0], ya, pa[2]), (pb[0], ya, pb[2]), (pb[0], yb, pb[2]), (pa[0], yb, pa[2])]
                self._face(riser, mat, kind="wall", n=_scl(dr, -1.0), name=nm)
                qa, qb = _add(a, _scl(dr, s1)), _add(b, _scl(dr, s1))
                tread = [(pa[0], yb, pa[2]), (qa[0], yb, qa[2]), (qb[0], yb, qb[2]), (pb[0], yb, pb[2])]
                self._face(tread, mat, kind="top", n=up, name=nm)
            if not side_walls:
                for p, sgn in ((a, -1.0), (b, 1.0)):
                    for k in range(n):
                        s0, s1 = k * t, (k + 1) * t
                        q0, q1 = _add(p, _scl(dr, s0)), _add(p, _scl(dr, s1))
                        yt = y0 + (k + 1) * r
                        col = [(q0[0], y0, q0[2]), (q1[0], y0, q1[2]), (q1[0], yt, q1[2]), (q0[0], yt, q0[2])]
                        self._face(col, mat, kind="wall", n=_scl(wu, sgn), name=nm)
        if side_walls:
            for p, sgn in ((a, -1.0), (b, 1.0)):
                o = p if sgn < 0 else p
                inner = o
                outer = _add(o, _scl(wu, sgn * wall_w))
                hb = wall_h + 0.25

                def P(base, s, y):
                    q = _add(base, _scl(dr, s))
                    return (q[0], y, q[2])
                # side profile: foot (s=0) .. head (s=run): bottom at y0, top sloping with the flight
                ext = 0.0
                prof = [(-ext, y0), (run_m, y0), (run_m, y0 + rise_m + wall_h), (-ext, y0 + hb)]
                outer_f = [P(outer, s, y) for s, y in prof]
                inner_f = [P(inner, s, y) for s, y in prof]
                polys = [outer_f, inner_f[::-1]]
                for i in range(4):
                    j = (i + 1) % 4
                    polys.append([outer_f[i], outer_f[j], inner_f[j], inner_f[i]])
                keep = [True, True, False, True, True, True]   # no bottom
                self._solid(polys, wall_mat, nm + "_wall", keep=keep)
                if end_block:
                    # a low blunt block at the foot of each side wall (the reference's alfarda heads)
                    ob = _add(outer, _scl(dr, -0.5))
                    ib = _add(inner, _scl(dr, -0.5))
                    base = [ob, _add(ob, _scl(dr, 1.4)), _add(ib, _scl(dr, 1.4)), ib]
                    self.prism([(q[0], y0, q[2]) for q in base], hb + 0.35, wall_mat, name=nm + "_head")
        top_a = _add(_add(a, _scl(dr, run_m)), (0, rise_m, 0))
        top_b = _add(_add(b, _scl(dr, run_m)), (0, rise_m, 0))
        return {"top_a": top_a, "top_b": top_b, "dir": dr, "n_steps": n}

    # ---- light ------------------------------------------------------------------------------
    def wash(self, p, reach_m, strength=1.0, color="#e59949", kinds=("wall", "top")):
        self.washes.append((tuple(float(c) for c in p), float(reach_m), float(strength), color, tuple(kinds)))

    def person(self, p, kind="walker", flip=False, **kw):
        u, v, d = self.cam.project(p)
        if d <= 0.5:
            return None
        return self.kit.person(u, v, d, kind, flip=flip, z=d - 0.05, **kw)

    # ---- colours ----------------------------------------------------------------------------
    def _haze(self, c, p):
        """the game's fog on colour c at world point p, counted from `haze_from` metres: the
        measured reference colours are on-screen colours at about that distance already."""
        if self.haze_w <= 0:
            return np.asarray(rgb(c))
        cam = self.cam
        rx, rz = p[0] - cam.pos[0], p[2] - cam.pos[2]
        d = rx * cam.fwd[0] + rz * cam.fwd[2]
        xc = rx * cam.right[0] + rz * cam.right[2]
        y = p[1] - cam.pos[1] + lk.CAM_Y
        fog = self.kit.fog
        a = float(fog.amount(np.array(xc), np.array(y), np.array(-d)))
        dist = math.sqrt(xc * xc + d * d + (y - lk.CAM_Y) ** 2)
        if dist > 1e-6 and self.haze_from > 0:
            k = min(1.0, self.haze_from / dist)
            a0 = float(fog.amount(np.array(xc * k), np.array(lk.CAM_Y + (y - lk.CAM_Y) * k), np.array(-d * k)))
            a = max(0.0, (a - a0) / max(1e-6, 1.0 - a0))
        a = min(0.97, a * self.haze_w)
        lin = lk.s2l(rgb(c)) * (1.0 - a) + fog.color_lin(np.array(y)) * a
        return lk.l2s(lin)

    def _deep(self, y):
        return _smooth(self._lit_y, self._black_y, y)

    def _shade_color(self, face, p, s):
        """colour of a Mat face at world point p; s = 0 at the face's top .. 1 at its foot"""
        m, n = face.mat, face.n
        if face.kind == "top" or n[1] > 0.7:
            c = mix(m.top[0], m.top[1], s)
        elif face.kind == "under" or n[1] < -0.5:
            c = m.under
        else:
            nh = _norm((n[0], 0.0, n[2]))
            k = _dot(nh, self.L)
            t = 0.5 + 0.5 * k
            t = t * t * (3 - 2 * t)
            ctop = mix(m.shade[0], m.lit[0], t)
            cfoot = mix(m.shade[1], m.lit[1], t)
            c = mix(ctop, cfoot, s * m.foot_dark)
            if n[1] > 0.05:                       # battered faces look up a little: lighter
                c = mix(c, m.slope, min(1.0, n[1] * 2.2) * (0.35 + 0.65 * t))
        c = mix(c, DEEP, self._deep(p[1]))
        return self._haze(c, p)

    def _fill_for(self, face):
        cam = self.cam
        pts = face.pts
        c = _centroid(pts)
        n = face.n
        if face.fill is not None and not lk.is_color(face.fill):
            return face.fill                     # a layerkit fill: used as given
        # sample direction in the face: up the slope, or for flat faces toward the camera
        upv = _sub((0.0, 1.0, 0.0), _scl(n, n[1]))
        if _dot(upv, upv) < 0.02:
            tw = (-cam.fwd[0], 0.0, -cam.fwd[2])
            upv = _sub(tw, _scl(n, _dot(tw, n)))
            flat = True
        else:
            flat = False
        upv = _norm(upv)
        proj = [_dot(_sub(p, c), upv) for p in pts]
        lo, hi = min(proj), max(proj)
        stops = []
        K = 6
        fs = [i / (K - 1) for i in range(K)]
        if not flat and hi - lo > 1e-6 and abs(upv[1]) > 1e-3:
            # extra samples where the fall to DEEP happens, so tall faces get it right
            for yy in np.linspace(self._lit_y, self._black_y, 6):
                sp = (yy - c[1]) / upv[1]
                if lo < sp < hi:
                    fs.append(1.0 - (sp - lo) / (hi - lo))
            # and near the face's top (the part usually on screen)
            fs += [0.04, 0.1, 0.2]
        for f in sorted(set(round(x, 5) for x in fs)):
            sp = lo + (hi - lo) * (1.0 - f)            # f 0 = top (or far edge) .. 1 = foot (near)
            q = _add(c, _scl(upv, sp))
            if flat:
                q = _add(c, _scl(upv, lo + (hi - lo) * f))    # far edge first
            u, v, d = cam.project(q)
            if d <= 0.3:
                continue
            if face.fill is not None:
                col = self._haze(face.fill, q) if not face.emissive else rgb(face.fill)
            else:
                col = self._shade_color(face, q, f)
            stops.append((v, hexc(col)))
        if not stops:
            return hexc(self._shade_color(face, c, 0.5)) if face.mat else face.fill
        stops.sort(key=lambda s: s[0])
        if len(stops) == 1 or abs(stops[-1][0] - stops[0][0]) < 0.5:
            return stops[len(stops) // 2][1]
        return V(stops)

    # ---- pieces -----------------------------------------------------------------------------
    def _split(self, pts):
        if len(pts) != 4:
            return [pts]
        a, b, c, d = pts
        lu = max(math.dist(a, b), math.dist(d, c))
        lv = max(math.dist(a, d), math.dist(b, c))
        nu = min(16, max(1, int(math.ceil(lu / self.split_m))))
        nv = min(16, max(1, int(math.ceil(lv / self.split_m))))
        if nu == 1 and nv == 1:
            return [pts]

        def at(s, t):
            return _lerp3(_lerp3(a, b, s), _lerp3(d, c, s), t)
        out = []
        for i in range(nu):
            for j in range(nv):
                s0, s1, t0, t1 = i / nu, (i + 1) / nu, j / nv, (j + 1) / nv
                out.append([at(s0, t0), at(s1, t0), at(s1, t1), at(s0, t1)])
        return out

    def flush(self):
        kit, cam = self.kit, self.cam
        fy = self.floors_y or [min((min(p[1] for p in f.pts) for f in self.faces), default=0.0)]
        self._lit_y = (min(fy) - 0.5) if self.lit_y is None else float(self.lit_y)
        self._black_y = (self._lit_y - 20.0) if self.black_y is None else float(self.black_y)
        pieces = []
        margin = 60.0
        for f in self.faces:
            c = _centroid(f.pts)
            seen = cam.faces(c, f.n)
            if not seen:
                if not f.two_sided:
                    continue
                f.n = _scl(f.n, -1.0)
            fill = self._fill_for(f)
            for sp in ([f.pts] if f.rail else self._split(f.pts)):
                pr = cam.poly(sp)
                if pr is None:
                    continue
                poly, dmin, dmax, dmean = pr
                us = [q[0] for q in poly]
                vs = [q[1] for q in poly]
                if max(us) < -margin or min(us) > W + margin or max(vs) < -margin or min(vs) > H + margin:
                    continue
                pc = _Piece()
                pc.face = f
                pc.pts = cam.clip_near(sp)
                pc.poly = poly
                pc.dmin, pc.dmax, pc.dmean = dmin, dmax, dmean
                pc.n = f.n
                pc.p0 = _centroid(pc.pts)
                pc.bbox = (min(us), min(vs), max(us), max(vs))
                pc.fill = fill
                pc.idx = len(pieces)
                pieces.append(pc)
        for pc in pieces:
            # a walkable top sorts at its far edge: plants, planters, people and washes standing
            # on it (sorted at their own depth by gkflora) then always draw over it
            far = pc.face.kind == "top" and pc.n[1] > 0.7
            pc.zb = (pc.dmax - 0.05 if far else pc.dmean) + pc.face.z_bias
        order = self._order(pieces)
        # z: the true mean depth, nudged so the order holds
        z_prev = float("inf")
        for pc in order:
            z = pc.zb
            if z >= z_prev - 1e-4:
                z = z_prev - 1e-4
            pc.z = z
            z_prev = z
        for pc in order:
            self._emit(pc)
        self.stats = {"faces": len(self.faces), "pieces": len(pieces)}
        return self.stats

    def _order(self, pieces):
        n = len(pieces)
        if n == 0:
            return []
        cam = self.cam
        bb = np.array([p.bbox for p in pieces], np.float64)
        par = np.array([p.face.seq for p in pieces])
        tol = 0.6
        succ = [[] for _ in range(n)]
        indeg = [0] * n
        cpos = cam.pos
        sides = [(1.0 if _dot(p.n, _sub(cpos, p.p0)) >= 0 else -1.0) for p in pieces]
        eps = 1e-3
        pairs = 0
        for i in range(n):
            ov = ((bb[i + 1:, 0] < bb[i, 2] - tol) & (bb[i + 1:, 2] > bb[i, 0] + tol) &
                  (bb[i + 1:, 1] < bb[i, 3] - tol) & (bb[i + 1:, 3] > bb[i, 1] + tol) &
                  (par[i + 1:] != par[i]))
            js = np.nonzero(ov)[0] + i + 1
            A = pieces[i]
            for j in js:
                B = pieces[j]
                if not _sat_overlap(A.poly, B.poly, tol):
                    continue
                pairs += 1
                r = self._cmp(A, B, sides[i], sides[j], eps)
                if r > 0:           # A first
                    succ[i].append(j)
                    indeg[j] += 1
                elif r < 0:
                    succ[j].append(i)
                    indeg[i] += 1
        key = lambda p: (-p.zb, p.face.seq, p.idx)
        heap = [key(pieces[i]) + (i,) for i in range(n) if indeg[i] == 0]
        heapq.heapify(heap)
        done = [False] * n
        out = []
        left = n
        cycles = 0
        while left:
            if not heap:
                # a cycle: release the farthest remaining piece
                cand = max((i for i in range(n) if not done[i]), key=lambda i: pieces[i].zb)
                indeg[cand] = 0
                heap.append(key(pieces[cand]) + (cand,))
                cycles += 1
            i = heapq.heappop(heap)[-1]
            if done[i]:
                continue
            done[i] = True
            left -= 1
            out.append(pieces[i])
            for j in succ[i]:
                if done[j]:
                    continue
                indeg[j] -= 1
                if indeg[j] == 0:
                    heapq.heappush(heap, key(pieces[j]) + (j,))
        self.stats_order = {"pairs": pairs, "cycles": cycles}
        return out

    @staticmethod
    def _cmp(A, B, sa, sb, eps):
        """+1: draw A before B (B in front); -1: B before A; by planes, then depth."""
        sB = [sa * _dot(A.n, _sub(q, A.p0)) for q in B.pts]
        sA = [sb * _dot(B.n, _sub(q, B.p0)) for q in A.pts]
        cop = max(abs(x) for x in sB) < eps * 10 and max(abs(x) for x in sA) < eps * 10
        if cop:
            ka = (A.face.z_bias, A.face.seq)
            kb = (B.face.z_bias, B.face.seq)
            # larger z_bias = farther = drawn first; equal bias: call order
            if ka[0] != kb[0]:
                return 1 if ka[0] > kb[0] else -1
            return 1 if ka[1] < kb[1] else -1
        if min(sB) >= -eps:
            return 1
        if max(sB) <= eps:
            return -1
        if min(sA) >= -eps:
            return -1
        if max(sA) <= eps:
            return 1
        return 1 if A.dmean + A.face.z_bias > B.dmean + B.face.z_bias else -1

    # ---- emit -------------------------------------------------------------------------------
    def _emit(self, pc):
        kit, cam, f = self.kit, self.cam, pc.face
        name = f.name or (f.mat.name if f.mat else f.kind)
        if f.rail:
            self._emit_rail(pc)
            return
        kit.slab(pc.poly, pc.dmean, pc.fill, z=pc.z, name=name, emissive=f.emissive)
        if f.receive and self.washes and f.kind in ("wall", "top"):
            self._emit_washes(pc)

    def _emit_rail(self, pc):
        kit, cam, f = self.kit, self.cam, pc.face
        a, b, h, post_m, first, s0, L = f.rail
        col = hexc(self._haze(f.fill, _lerp3(a, b, 0.5)))

        def band(p, q, y, th_m, mn):
            pa = cam.project((p[0], p[1] + y, p[2]))
            pb = cam.project((q[0], q[1] + y, q[2]))
            if pa[2] <= 0.5 or pb[2] <= 0.5:
                return None
            ta = max(mn, cam.px(th_m, pa[2])) / 2
            tb = max(mn, cam.px(th_m, pb[2])) / 2
            return [(pa[0], pa[1] - ta), (pb[0], pb[1] - tb), (pb[0], pb[1] + tb), (pa[0], pa[1] + ta)]
        c = cam.clip_near([a, b, b, a])
        if len(c) < 2:
            return
        polys = []
        for y, th, mn in ((h, 0.07, 1.15), (h * 0.5, 0.045, 0.85)):
            q = band(a, b, y, th, mn)
            if q:
                polys.append(q)
        # posts at multiples of post_m along the whole run
        k0 = int(math.ceil(s0 / post_m - 1e-6))
        seg = math.dist(a, b)
        k = k0
        while k * post_m <= s0 + seg + 1e-6:
            t = (k * post_m - s0) / seg if seg > 0 else 0.0
            p = _lerp3(a, b, min(1.0, max(0.0, t)))
            pf = cam.project(p)
            pt = cam.project((p[0], p[1] + h, p[2]))
            if pf[2] > 0.5:
                wpx = max(0.9, cam.px(0.055, pf[2])) / 2
                polys.append([(pt[0] - wpx, pt[1]), (pt[0] + wpx, pt[1]), (pf[0] + wpx, pf[1]), (pf[0] - wpx, pf[1])])
            k += 1
        if polys:
            kit.slab(polys, pc.dmean, col, z=pc.z, name="rail")

    def _emit_washes(self, pc):
        kit, cam, f = self.kit, self.cam, pc.face
        n = pc.n
        k = 0
        for (p, reach, strength, color, kinds) in self.washes:
            if f.kind not in kinds:
                continue
            off = _dot(n, _sub(p, pc.p0))
            if off < -0.05 or off >= reach:
                continue
            r_eff = math.sqrt(max(reach * reach - off * off, 0.0))
            cfoot = _sub(p, _scl(n, off))
            # quick reject: piece too far from the foot point
            dmin = min(math.dist(cfoot, q) for q in pc.pts)
            span = max(math.dist(pc.p0, q) for q in pc.pts)
            if dmin > r_eff + span:
                continue
            gain = strength * (1.0 - off / reach) ** 1.3
            if gain <= 0.01:
                continue
            # axes of the light's footprint on the plane
            if abs(n[1]) > 0.7:
                t1 = (cam.right[0], 0.0, cam.right[2])
                t2 = (cam.fwd[0], 0.0, cam.fwd[2])
            else:
                t1 = _norm(_cross((0.0, 1.0, 0.0), n))
                t2 = _norm(_cross(n, t1))
            pts = []
            for tv, sg in ((t1, 1), (t1, -1), (t2, 1), (t2, -1)):
                q = _add(cfoot, _scl(tv, sg * r_eff))
                if cam.depth(q) <= 0.5:
                    q = _add(cfoot, _scl(tv, sg * 0.3 * r_eff))
                pts.append(cam.project(q))
            if any(q[2] <= 0.5 for q in pts):
                continue
            cu = (pts[0][0] + pts[1][0]) / 2
            cv = (pts[2][1] + pts[3][1]) / 2
            if abs(n[1]) <= 0.7:
                cv = cam.project(cfoot)[1]
                cu = cam.project(cfoot)[0]
            rx = max(abs(pts[0][0] - pts[1][0]) / 2, 2.0)
            ry = max(abs(pts[2][1] - pts[3][1]) / 2, 2.0)
            if abs(n[1]) > 0.7:
                rx = max(rx, max(abs(pts[2][0] - pts[3][0]) / 2, 2.0))
            col = hexc(self._haze(color, cfoot))
            fill = radial(cu, cv, rx, ry, [(0.0, col, 1.0), (0.22, col, 0.7), (0.5, col, 0.3), (0.78, col, 0.08),
                                           (1.0, col, 0.0)])
            k += 1
            kit.slab(pc.poly, pc.dmean, fill, z=pc.z - 1e-6 * k, name="wash", alpha=min(1.0, 0.55 * gain),
                     blend="add", glow=True)


# ---------------------------------------------------------------------------------------------
# backdrop: everything behind the place (screen space)
# ---------------------------------------------------------------------------------------------
def _far_layer(kit, rs, d, v_top, v_jit, widths, c_top, c_bot, tip, lit_p=0.3, u0=-250.0, u1=W + 250.0,
               slit=("#526470", "#5e707a"), gap=(0.8, 1.15)):
    u = u0
    while u < u1:
        w = rs.uniform(*widths)
        top = v_top + rs.uniform(0, v_jit)
        crown = []
        r = rs.rand()
        if r < 0.65:
            crown = [(w * 0.16, w * 0.32)]
            if rs.rand() < 0.55:
                crown.append((w * 0.14, w * 0.28))
            if rs.rand() < 0.3:
                crown.append((w * 0.18, w * 0.22))
        spire = (w * rs.uniform(0.35, 0.7), max(1.1, w * 0.05), "mast") if rs.rand() < 0.18 else None
        kit.tower(u, u + w, top, d, [(top - 30, c_top), (H, c_bot)], crown=crown, spire=spire, tip=tip,
                  tip_to=top + 6, facet=(u + w * rs.uniform(0.55, 0.75), 0.94))
        if rs.rand() < lit_p:
            su = u + w * rs.uniform(0.3, 0.7)
            v = top + rs.uniform(6, 30)
            v_end = v + rs.uniform(25, 90)
            pw = max(1.3, w * 0.06)
            while v + 4 < v_end:
                if rs.rand() < 0.75:
                    kit.rect(su, v, su + pw, v + 4.0, d - 0.1, [(v, slit[0]), (v + 4, slit[1])], emissive=True)
                v += 8.0
        u += w * rs.uniform(*gap)


# the far city for far views (scale < 0.8): a few clustered towers of varied width per haze layer.
# Each layer: (depth, height share of the envelope (lo, hi), shaft top colour, colour at the horizon,
# clusters across the frame (lo, hi), lit-strip chance). Far = pale, near the haze; nearer = darker.
_FAR_CITY = (
    (2600, (0.45, 0.70), "#46535f", "#3f5562", (4, 6), 0.0),
    (1700, (0.50, 0.80), "#3b4955", "#3a5260", (4, 5), 0.0),
    (1000, (0.55, 0.90), "#313f4a", "#354c5a", (3, 5), 0.25),
    (600, (0.60, 1.00), "#28363f", "#2f4451", (2, 4), 0.35),
)
_FAR_BACK = "#3d5361"     # the haze backstop's colour below the horizon (tower feet melt into it)


def _far_tower(kit, rs, u, w, top, d, c_top, c_hor, hv, sc, tip, crown_h, lit):
    """one far tower: shaft u..u+w whose crown ends at row `top`; setback tiers worth crown_h px"""
    unit = max(5.0, 22.0 * sc)
    crown = []
    if crown_h > 0:
        if w > 3.5 * unit:
            # a broad slab: one shallow setback and a blunt block on top
            crown = [(w * rs.uniform(0.08, 0.14), crown_h * 0.4), (w * rs.uniform(0.14, 0.22), crown_h * 0.6)]
        else:
            # two or three clear setbacks, each at least a few px wide and tall
            n = 3 if (w > 1.8 * unit and rs.rand() < 0.5) else 2
            left = w
            for i in range(n):
                inset = max(1.5, left * rs.uniform(0.14, 0.2))
                if left - 2 * inset < max(4.0, 0.3 * w):
                    break
                crown.append((inset, crown_h / n))
                left -= 2 * inset
    shaft = top + sum(t[1] for t in crown)
    fill = [(top - 4, c_top), (hv, c_hor), (hv + 220 * sc + 40, _FAR_BACK), (H + 300, _FAR_BACK)]
    kit.tower(u, u + w, shaft, d, fill, crown=crown, tip=tip, tip_to=top + 5,
              facet=(u + w * rs.uniform(0.58, 0.72), 0.93))
    if lit:
        # one thin group of pale strips high on the shaft (as on the hero towers)
        n = 2 if w < 4.0 * unit else 3
        sw = max(1.2, w * 0.05)
        step = max(sw * 2.2, w * 0.1)
        a0 = u + w * 0.5 - (n * step - (step - sw)) / 2
        v0 = shaft + rs.uniform(0.15, 0.3) * (hv - shaft)
        v1 = v0 + rs.uniform(0.35, 0.6) * (hv - shaft)
        for i in range(n):
            a = a0 + i * step
            kit.rect(a, v0, a + sw, v1, d - 0.1, [(v0, "#4c5c66"), (v0 + 0.6 * (v1 - v0), "#5b6468"), (v1, "#6f6c66")],
                     emissive=True)


def _far_city(kit, seed, hv, lift, sc, env):
    """the far-view skyline: per haze layer a few loose clusters of towers of clearly different
    widths, with haze gaps between the clusters; no tower crown rises above row `env`"""
    rs = _rng(int(seed) * 7919 + 1013)
    tips = ("#5b4148", "#55393f", "#4d3238", "#472c32")
    reach = hv - lift - env                    # px from the lifted horizon up to the envelope
    unit = max(5.0, 22.0 * sc)                 # a thin tower's width
    veils = {1000: (hv - 60, 1500, 0.22), 600: (hv - 30, 800, 0.2)}
    # melt the haze backstop's flat top edge into the sky (it shows in the gaps between clusters)
    kit.veil(hv - 160, hv - 69, 3000, color="#3f5563", a0=0.0, a1=1.0)
    for li, (d, (h_lo, h_hi), c_top, c_hor, (k_lo, k_hi), lit_p) in enumerate(_FAR_CITY):
        if d in veils:
            v, vd, a = veils[d]
            kit.veil(v, H, vd, color="#3c5764", a0=0.0, a1=a)
        k = rs.randint(k_lo, k_hi + 1)
        # cluster centres spread over the frame with jitter (stratified, so the gaps stay open)
        span = W + 160.0
        cents = [-80.0 + span * (i + rs.uniform(0.2, 0.8)) / k for i in range(k)]
        for cu in cents:
            n = rs.randint(2, 5)
            widths = []
            for i in range(n):
                r = rs.rand()
                if r < 0.4:
                    widths.append(unit * rs.uniform(1.0, 1.6))        # thin
                elif r < 0.75:
                    widths.append(unit * rs.uniform(2.0, 3.2))        # middle
                else:
                    widths.append(unit * rs.uniform(4.0, 6.0))        # broad slab
            gaps = [unit * rs.uniform(-0.3, 0.6) for _ in range(n - 1)]
            total = sum(widths) + sum(gaps)
            u = cu - total / 2
            peak = rs.uniform(h_lo, h_hi)
            hi_i = rs.randint(n)                                     # the cluster's tallest tower
            for i in range(n):
                w = widths[i]
                fall = 1.0 - 0.22 * abs(i - hi_i) - rs.uniform(0.0, 0.12)
                if w > 3.5 * unit:
                    fall = min(fall, rs.uniform(0.55, 0.75))          # slabs stay lower
                h = reach * peak * max(0.35, fall)
                top = hv - lift - h
                crown_h = min(h * 0.3, w * rs.uniform(0.9, 1.4)) if (i == hi_i or rs.rand() < 0.5) else 0.0
                lit = lit_p > 0 and w > 1.8 * unit and rs.rand() < lit_p
                _far_tower(kit, rs, u, w, top, d, c_top, c_hor, hv, sc, tips[li] if i == hi_i else None, crown_h, lit)
                u += w + (gaps[i] if i < n - 1 else 0.0)
    kit.veil(hv, H, 420, color="#3c5764", a0=0.0, a1=0.18)


def backdrop(kit, cam, seed=1, viaduct=True, train=True, viaduct_d=300.0, viaduct_span=(-120.0, 900.0),
             viaduct_row=None, behind=True, lift=0.0, scale=1.0, floor_fog=0.0):
    """The reference's background: red sky with dark streaks, haze backstop, five layers of far
    deco towers (lighter and bluer with distance, maroon tips, a few pale slits), a far viaduct
    with tall arches carrying the streamliner. All screen space. behind=True (default) pushes every
    part's painter's z back by BEHIND (10 km), so the backdrop never covers the place, whatever the
    nominal layer depths (which set only the haze colours and sizes). lift (px) raises every tower
    top (more city, less sky: the reference's sky is only a band above the towers). scale shrinks
    the towers (widths and heights above the horizon) for far views, where the place itself is
    small: about 0.5 from 300 m; below 0.8 the far city is drawn as a few clusters of towers of varied
    width in four haze layers (_far_city) instead of the dense layers. floor_fog (0..1) dissolves the tower feet into the canyon haze
    below the horizon (far views look down into it; 0.8 works from 300 m). Returns the parts."""
    rs = _rng(seed)
    hv = cam.v0
    n0 = len(kit.parts)
    _backdrop(kit, cam, rs, hv, seed, viaduct, train, viaduct_d, viaduct_span, viaduct_row, float(lift), float(scale),
              float(floor_fog))
    if behind:
        # everything here stands behind the place, whatever the nominal depths of its layers
        for part in kit.parts[n0:]:
            part["z"] += BEHIND
    return kit.parts[n0:]


BEHIND = 10000.0


def _backdrop(kit, cam, rs, hv, seed, viaduct, train, viaduct_d, viaduct_span, viaduct_row, lift=0.0, sc=1.0,
              floor_fog=0.0):
    def ws(a, b):
        return (a * sc, b * sc)

    kit.sky([(-500, "#4a2629"), (0, "#5c3034"), (90, "#713a3d"), (190, "#7e4244"), (hv - 40, "#874847"),
             (hv + 60, "#8a4b49"), (1500, "#8a4b49")])
    kit.clouds(seed=seed + 3, rows=[(-20, 56), (40, 20), (78, 16), (120, 13), (165, 10), (215, 7), (260, 5)],
               colors=["#4e272b", "#6a383b"], density=1.1, slope=-0.1)
    kit.rect(-500, hv - 70, W + 500, H + 500, 3000, [(hv - 70, "#3f5563"), (hv + 120, "#3d5361"), (H, "#394f5e")])
    if sc < 0.8:
        _backdrop_far(kit, cam, rs, hv, seed, viaduct, train, viaduct_d, viaduct_span, viaduct_row, lift, sc,
                      floor_fog)
        return
    _far_layer(kit, rs, 2600, hv - lift - 170 * sc, 80 * sc, ws(14, 32), "#3f4c59", "#3e5462", "#5b4148", lit_p=0.12, gap=(0.9, 1.6))
    _far_layer(kit, rs, 1700, hv - lift - 215 * sc, 100 * sc, ws(18, 42), "#37454f", "#3b5260", "#55393f", lit_p=0.18, gap=(1.0, 1.9))
    kit.veil(hv - 60, H, 1500, color="#3c5764", a0=0.0, a1=0.22)
    _far_layer(kit, rs, 1000, hv - lift - 255 * sc, 120 * sc, ws(22, 52), "#2e3d49", "#364c5a", "#4d3238", lit_p=0.3, gap=(1.2, 2.4))
    kit.veil(hv - 30, H, 800, color="#3c5764", a0=0.0, a1=0.2)
    _far_layer(kit, rs, 600, hv - lift - 290 * sc, 140 * sc, ws(30, 64), "#26353f", "#2f4452", "#472c32", lit_p=0.35,
               slit=("#6a6a64", "#8a7663"), gap=(1.6, 3.4))
    kit.veil(hv, H, 420, color="#3c5764", a0=0.0, a1=0.18)
    # two hero towers (blunt setback crowns, lit strips with warm feet), like the reference's left pair
    for (uc, w, top, d) in ((0.17, 120 * sc, hv - 330 * sc - lift, 380), (0.40, 84 * sc, hv - 285 * sc - lift, 470)):
        u = W * uc
        kit.tower(u, u + w, top, d, [(top - 60, "#3e2a30"), (top, "#23323d"), (hv, "#22323e"), (H, "#2c4250")],
                  crown=[(w * 0.12, 30 * sc), (w * 0.12, 26 * sc), (w * 0.16, 22 * sc)], spire=(22 * sc, 2.0, "mast"),
                  fins=[(u + w * 0.18, u + w * 0.24, 1.15), (u + w * 0.76, u + w * 0.82, 1.15)],
                  facet=(u + w * 0.5, 0.9), tip="#43292f", tip_to=top - 40)
        for i in range(3):
            a = u + w * 0.38 + i * w * 0.09
            v0s, v1s = top + 20 * sc, top + 20 * sc + w * 1.1
            kit.rect(a, v0s, a + w * 0.045, v1s, d - 0.1, [(v0s, "#3f4d55"), (v0s + 0.55 * (v1s - v0s), "#5b5d5c"),
                                                           (v1s - 8, "#8a7663"), (v1s, "#a08066")], emissive=True)
    kit.veil(hv + 20, H, 360, color="#3c5764", a0=0.0, a1=0.16)
    if floor_fog > 0:
        kit.veil(hv - 30, H, 340, color="#3d5361", a0=0.0, a1=min(1.0, floor_fog))
    if viaduct:
        _viaduct(kit, cam, viaduct_d, viaduct_span, train, rs, viaduct_row)


def _backdrop_far(kit, cam, rs, hv, seed, viaduct, train, viaduct_d, viaduct_span, viaduct_row, lift, sc, floor_fog):
    """_backdrop's towers for far views (scale < 0.8), after the sky and the backstop: clustered towers
    of varied width in four haze layers, then the two hero towers (blunt, no mast), fog, viaduct"""
    _far_city(kit, seed, hv, lift, sc, hv - lift - 400 * sc)
    for (uc, w, top, d) in ((0.17, 120 * sc, hv - 330 * sc - lift, 380), (0.40, 84 * sc, hv - 285 * sc - lift, 470)):
        u = W * uc
        kit.tower(u, u + w, top, d, [(top - 60, "#3e2a30"), (top, "#23323d"), (hv, "#22323e"),
                                     (hv + 220 * sc + 40, "#2c4250"), (H, "#2c4250")],
                  crown=[(w * 0.12, 30 * sc), (w * 0.12, 26 * sc), (w * 0.16, 22 * sc)],
                  fins=[(u + w * 0.18, u + w * 0.24, 1.15), (u + w * 0.76, u + w * 0.82, 1.15)],
                  facet=(u + w * 0.5, 0.9), tip="#43292f", tip_to=top - 40)
        for i in range(3):
            a = u + w * 0.38 + i * w * 0.09
            v0s, v1s = top + 20 * sc, top + 20 * sc + w * 1.1
            kit.rect(a, v0s, a + max(1.2, w * 0.045), v1s, d - 0.1,
                     [(v0s, "#3f4d55"), (v0s + 0.55 * (v1s - v0s), "#5b5d5c"), (v1s - 8, "#8a7663"), (v1s, "#a08066")],
                     emissive=True)
    kit.veil(hv + 20, H, 360, color="#3c5764", a0=0.0, a1=0.16)
    if floor_fog > 0:
        kit.veil(hv - 30, H, 340, color="#3d5361", a0=0.0, a1=min(1.0, floor_fog))
    if viaduct:
        _viaduct(kit, cam, viaduct_d, viaduct_span, train, rs, viaduct_row)


def _viaduct(kit, cam, d, span, train, rs, row=None):
    hv = cam.v0
    vt = (hv - 35.0) if row is None else float(row)       # top of the deck band
    u0, u1 = span
    deck = cam.px(1.0, d)
    fascia = cam.px(2.2, d)
    rail_h = cam.px(1.0, d)
    vb = vt + deck + fascia
    kit.rect(u0, vt, u1, vt + deck, d, [(vt, "#4a5357"), (vt + deck, "#434b4f")], name="viaduct_deck")
    kit.rect(u0, vt + deck, u1, vb, d, [(vt + deck, "#1b2a33"), (vb, "#22333d")], name="viaduct_fascia")
    kit.rect(u0, vt - rail_h, u1, vt - rail_h + 1.0, d - 0.01, "#22313a", name="viaduct_rail")
    # spandrel wall with tall arches: piers and round-cornered openings
    period = cam.px(26.0, d)
    pier = period * 0.24
    pts = [(u0, vb), (u1, vb), (u1, H + 300), (u0, H + 300)]
    kit.slab(pts, d + 0.01, [(vb, "#22343f"), (H, "#2b404d")], name="viaduct_wall")
    u = u0 + pier
    crown = vb + cam.px(1.6, d)
    while u + period - pier < u1:
        a, b = u, u + period - pier
        rr = (b - a) * 0.34
        arc_l = lk.ellipse_pts(a + rr, crown + rr, rr, rr, 8, math.pi, 1.5 * math.pi)
        arc_r = lk.ellipse_pts(b - rr, crown + rr, rr, rr, 8, 1.5 * math.pi, 2 * math.pi)
        hole = [(a, H + 300)] + arc_l + arc_r + [(b, H + 300)]
        kit.slab(hole, d - 0.005, [(crown, "#324a57"), (hv + 120, "#3a5260"), (H, "#3b5462")], name="viaduct_arch")
        u += period
    if train:
        L = cam.px(70.0, d)
        th = cam.px(4.2, d)
        ut = u0 + (u1 - u0) * 0.42
        vbase = vt - 0.4
        body = [(ut, vbase), (ut + L, vbase), (ut + L, vbase - th * 0.8)]
        body += lk.ellipse_pts(ut + L - th * 0.2, vbase - th * 0.8, th * 0.2, th * 0.2, 4, 0.0, -math.pi / 2)[::-1][:0]
        body += [(ut + L * 0.97, vbase - th), (ut + th * 1.4, vbase - th)]
        body += lk.ellipse_pts(ut + th * 1.4, vbase, th * 1.4, th, 10, 1.5 * math.pi, math.pi)[1:]
        kit.slab(body, d - 0.2, [(vbase - th, "#36424a"), (vbase - th * 0.55, "#1e2a31"), (vbase, "#18232a")],
                 name="train")
        kit.rect(ut + th * 1.2, vbase - th * 0.98, ut + L * 0.97, vbase - th * 0.9, d - 0.21, "#55606a",
                 name="train_roofline")
        # the row of lit windows
        wv0, wv1 = vbase - th * 0.72, vbase - th * 0.45
        n = int(L / max(4.0, th * 0.9))
        for i in range(2, n):
            a = ut + th * 1.6 + i * (L - th * 2.2) / n
            if a + th * 0.55 > ut + L * 0.96:
                break
            kit.rect(a, wv0, a + th * 0.55, wv1, d - 0.22, [(wv0, "#b07a4a"), (wv1, "#d79a5c")], emissive=True,
                     name="train_window")
        kit.lamp(ut + th * 0.25, vbase - th * 0.35, d - 0.25, r_px=max(1.5, th * 0.13), color="#e8c890",
                 core="#fff2d0", halo=3.6, halo_alpha=0.55, spill=None, name="train_headlight")


# ---------------------------------------------------------------------------------------------
# near proscenium slab
# ---------------------------------------------------------------------------------------------
def near_slab(kit, side="left", width_px=200, windows=3, d=16.0, seed=0):
    """The near-black slab cropping a frame edge: flat front (#0e151b..#10171d), one lighter strip
    where it turns toward the picture, tall lit window pairs (brighter at the bottom)."""
    rs = _rng(seed)
    strip = max(18.0, width_px * 0.2)
    if side == "left":
        fu0, fu1 = -300.0, float(width_px) - strip
        su0, su1 = fu1, float(width_px)
    else:
        fu0, fu1 = W - float(width_px) + strip, W + 300.0
        su0, su1 = W - float(width_px), fu0
    kit.rect(fu0, -300, fu1, H + 300, d, [(0, "#10171d"), (H, "#0e151b")], name="near_slab")
    kit.rect(su0, -300, su1, H + 300, d - 0.02, [(0, "#16232b"), (H, "#18252d")], name="near_slab_side")
    # a sloped facet band near the top of the turn (the one allowed diagonal)
    pw = max(10.0, width_px * 0.11)
    gap = max(6.0, pw * 0.55)
    tr = 5.0
    fw = fu1 - max(fu0, 0.0) if side == "left" else min(fu1, W) - fu0
    rows = [(60, 220), (380, 190), (640, 210)][:max(0, windows)]
    for i, (v0, h) in enumerate(rows):
        if side == "left":
            u = max(fu0, 0) + fw * (0.25 + 0.2 * (i % 2)) - pw
        else:
            u = fu0 + fw * (0.25 + 0.2 * (i % 2))
        lit = "".join("1" if rs.rand() < 0.85 else "0" for _ in range(4))
        if "1" not in lit:
            lit = "1011"
        kit.windows(u, v0, u + 2 * pw + gap, v0 + h, d - 0.05, cols=2, rows=2, gap=(gap, tr), lit=lit,
                    warm=("#8a5834", "#d08e4d"), haze=0.0, unlit="#141c21", name="near_window")
        # a dark sill line under the pair
        kit.rect(u - 3, v0 + h, u + 2 * pw + gap + 3, v0 + h + 4, d - 0.06, "#0b1115", name="near_sill")
