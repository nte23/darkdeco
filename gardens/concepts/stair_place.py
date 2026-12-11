#!/usr/bin/env python3
"""stair_place.py -- concept A, THE GREAT STAIR: the close view ("place") of THE GLASS GATE.

    python gardens/concepts/stair_place.py           full quality -> screenshots/gardens/_work/stair_place.png
    python gardens/concepts/stair_place.py --fast    ss=1 preview -> screenshots/gardens/_work/stair_place_fast.png
    add --out PATH for another output file

Revision 1 (after the art director's review): the camera looks UP THE AXIS. It stands on the roof
garden of a neighbouring block south-west of the Gate's south gable, 74 m above the Gate Walk and
about 250 m out, looking north-east (yaw only): the stair band climbs out of the bottom of the frame
onto the shelf, runs into the Gate's bronze portal, comes out above the glass and climbs the whole
face to the temple door against the red sky. THE GLASS GATE (one big central vault, lower wings on a
boutique arcade) glows at the waist; the garden ledges step up all round it; the neighbour's roof
garden (cafe, palms, people) is the near layer bottom left, a near-black neighbouring tower crops the
right edge, the city, the haze and the red sky open on the left.

World = stair_model.py local metres (x east, y up, z south). The massing comes from
stair_model.build_massing (far LOD: one sloped flight per scissor row, so each row reads as one
continuous parapet-capped diagonal) plus the model's near detail (planters, arcades, rails); this
script replaces the plain glass with the kit's palm houses and dresses everything.

Additions of this painting (not in the model; see the report):
  - the Gate's two wings stand on a 6 m boutique arcade (the Gate Walk's shops); glass to the
    model's crests (wings 30 m, central vault 40 m);
  - the temple gets a bronze portal, ONE fret frieze and the statue in the door;
  - the neighbour's roof garden and tower in the foreground (outside the model, in the city);
  - the massing's lift-slot quads and the rail on the north side of the L4 well bridges are left out.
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

import numpy as np                                                              # noqa: E402
from layerkit import Kit                                                        # noqa: E402
from cam import Cam                                                             # noqa: E402
from gk3d import (Scene, Mat, backdrop, CONCRETE, CONCRETE_DARK, PARAPET, NEAR)  # noqa: E402
import gkflora as gf                                                            # noqa: E402
import stair_model as SM                                                        # noqa: E402
from stair_model import MODEL as M, LV, LEVELS, BAND_HALF, BAND_OUT, VOIDS      # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
W_, H_ = 1672, 941

CAM = dict(pos=(-136.4, 342.0, 473.9), yaw_deg=22.0, f=1000.0, u0=836.0, v0=466.0)
CY = CAM["pos"][1]
Y4 = 244.0
Z_EDGE = SM.Z_L4_EDGE            # 243.2
Z_GS = SM.Z_GATE_S               # 229.2
Z_GN = SM.Z_GATE_N               # 189.2

BRONZE = Mat("bronze", lit=("#5e4a34", "#54422f"), shade=("#2e2620", "#28211b"), top=("#6a5238", "#5e4a34"),
             under="#161412", slope="#6a5238")
# the band's masonry a step darker than the model's (reads lighter than the terraces, not white)
BAND = Mat("band_p", lit=("#6a655d", "#625d56"), shade=("#4a4b4a", "#434444"), top=("#6e685f", "#67625b"),
           under="#1c2124", slope="#6e685f")
ALFARDA = Mat("alfarda_p", lit=("#55524f", "#4b4948"), shade=("#2f3539", "#2a3034"), top=("#57544f", "#504d4a"),
              under="#1c2124", slope="#57544f")
ROOF = NEAR.tinted("roof_p", 0.9)


# ---------------------------------------------------------------------------------------------
# painter's sort with an earlier cycle break (see the report: the kit releases a stuck piece only
# when nothing else is left, which draws cyclic far pieces over the near ground)
# ---------------------------------------------------------------------------------------------
class PScene(Scene):
    BREAK_M = 15.0

    def _order(self, pieces):
        import heapq
        from gk3d import _sat_overlap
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
        sides = [(1.0 if np.dot(p.n, np.subtract(cpos, p.p0)) >= 0 else -1.0) for p in pieces]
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
                if r > 0:
                    succ[i].append(j)
                    indeg[j] += 1
                elif r < 0:
                    succ[j].append(i)
                    indeg[i] += 1
        key = lambda p: (-p.zb, p.face.seq, p.idx)       # noqa: E731
        heap = [key(pieces[i]) + (i,) for i in range(n) if indeg[i] == 0]
        heapq.heapify(heap)
        byfar = sorted(range(n), key=lambda i: -pieces[i].zb)
        ptr = 0
        done = [False] * n
        out = []
        left = n
        cycles = 0
        while left:
            while ptr < n and done[byfar[ptr]]:
                ptr += 1
            top = -heap[0][0] if heap else -1e18
            if ptr < n:
                f = byfar[ptr]
                if indeg[f] > 0 and (not heap or pieces[f].zb > top + self.BREAK_M):
                    indeg[f] = 0
                    heapq.heappush(heap, key(pieces[f]) + (f,))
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


# ---------------------------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------------------------
def inframe(cam, p, m=60.0):
    u, v, d = cam.project(p)
    return d > 1.0 and -m < u < W_ + m and -m < v < H_ + m


def seg_inframe(cam, a, b, m=60.0, n=6):
    for i in range(n + 1):
        t = i / n
        if inframe(cam, tuple(a[k] + (b[k] - a[k]) * t for k in range(3)), m):
            return True
    return False


def cut_runs(a, b, cuts, min_len=1.5):
    """the interval [a, b] minus the intervals in cuts"""
    runs = [(a, b)]
    for c0, c1 in cuts:
        nxt = []
        for r0, r1 in runs:
            if c1 <= r0 or c0 >= r1:
                nxt.append((r0, r1))
                continue
            if c0 > r0:
                nxt.append((r0, c0))
            if c1 < r1:
                nxt.append((c1, r1))
        runs = nxt
    return [r for r in runs if r[1] - r[0] > min_len]


def x_cuts(y, z):
    """x intervals cut out of a south edge at height y, line z (band, wells, courts)"""
    cuts = [(-BAND_OUT, BAND_OUT)]
    for v in VOIDS:
        if v["kind"] in ("well", "court", "rail") and v["y0"] < y <= v["y1"] + 1e-6 and v["z0"] <= z:
            cuts.append((v["x0"], v["x1"]))
    return cuts


def npt(cam, s, t, y):
    """a world point in the camera's own frame: s to the right, t ahead (m), y absolute"""
    p = cam.pos
    return (p[0] + cam.right[0] * s + cam.fwd[0] * t, y, p[2] + cam.right[2] * s + cam.fwd[2] * t)


# ---------------------------------------------------------------------------------------------
# solids
# ---------------------------------------------------------------------------------------------
DROP_QUADS = {"lift_slot", "gate_vault", "gate_gable_s", "gate_wing", "gate_wing_end"}


def massing(sc):
    """the model's massing (far LOD band rows) plus its near detail, without the plain glass"""
    q0, r0 = sc.quad, sc.rail
    s0, b0 = sc.stair, sc.box

    def quad(pts, *a, **kw):
        if kw.get("name") in DROP_QUADS:
            return None
        return q0(pts, *a, **kw)

    def rail(p0, p1, *a, **kw):
        # the L4 well bridges' north rails stand across the route into the shelf: leave them out
        if abs(p0[1] - Y4) < 0.01 and abs(p0[2] - (Z_GS + 0.3)) < 0.01 and abs(p1[2] - (Z_GS + 0.3)) < 0.01:
            return None
        return r0(p0, p1, *a, **kw)

    def stair(*a, **kw):
        if kw.get("name") == "band":
            kw["mat"] = BAND
        return s0(*a, **kw)

    def box(*a, **kw):
        if kw.get("name") == "alfarda":
            kw["mat"] = ALFARDA
        return b0(*a, **kw)
    sc.quad, sc.rail, sc.stair, sc.box = quad, rail, stair, box
    SM.build_massing(sc, "far")
    SM._near_detail(sc, M, lambda x0, x1, z0, z1: z1 > -40.0 or x0 < -40.0)
    del sc.quad
    del sc.rail
    del sc.stair
    del sc.box
    prune_buried_tops(sc)


def level_footprint(L, prev):
    zb = SM.S(L["id"], "inner") if L["kind"] == "ledge" else SM.S(L["id"]) - 6.0
    cuts = [(-BAND_OUT, BAND_OUT, zb, 1e4)]
    y0, y1 = prev["y"], L["y"]
    for v in VOIDS:
        if v["kind"] in ("well", "court") and v["y0"] < y1 <= v["y1"] + 1e-6 and y0 >= v["y0"] - 1e-6:
            cuts.append((v["x0"], v["x1"], v["z0"], v["z1"]))
    return SM._rect_minus(L["outer"], cuts)


def prune_buried_tops(sc):
    """each level box's top runs on under the next level's box: keep only the exposed ring"""
    nxt = {}
    for i, L in enumerate(LEVELS[:-1]):
        nxt["T_" + L["id"]] = (LEVELS[i + 1], L)
    nxt["L2"] = (LEVELS[1], LEVELS[0])
    faces = []
    for f in sc.faces:
        if f.name in nxt and f.n[1] > 0.99:
            Ln, L = nxt[f.name]
            foot = level_footprint(Ln, L)
            xs = [p[0] for p in f.pts]
            zs = [p[2] for p in f.pts]
            y = f.pts[0][1]
            rect = (min(xs), max(xs), min(zs), max(zs))
            for q in SM._rect_minus(rect, foot):
                poly = [(q[0], y, q[2]), (q[1], y, q[2]), (q[1], y, q[3]), (q[0], y, q[3])]
                faces.append(type(f)(poly, f.n, f.kind, f.mat, f.fill, f.z_bias, f.name, f.seq, f.two_sided,
                                     f.emissive, f.receive))
            continue
        faces.append(f)
    sc.faces = faces


def gate_solids(sc):
    """the concrete of the Gate: the boutique arcade under each wing, the bronze south portal"""
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 22.4, sgn * 75.0))
        sc.box(xa, xb, Y4, 250.5, Z_GN, 224.2, mat=CONCRETE_DARK, skip="bt", name="arcade_core")
        sc.box(xa, xb, 249.0, 250.5, 224.2, 229.6, mat=CONCRETE_DARK, skip="b", name="arcade_beam")
        for k in range(9):
            x = xa + (xb - xa) * k / 8.0
            sc.box(x - 0.6, x + 0.6, Y4, 249.0, 228.3, 229.6, mat=CONCRETE, skip="b", name="arcade_pier")
        sc.box(xa, xb, 250.5, 251.0, Z_GN - 0.3, 229.9, mat=CONCRETE_DARK, skip="b", name="wing_cornice")
    # the central portal: two bronze jambs and a lintel framing the open door
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 6.2, sgn * 7.8))
        sc.box(xa, xb, Y4, 256.0, Z_GS - 0.4, Z_GS + 1.2, mat=BRONZE, skip="b", name="portal_jamb")
    sc.box(-7.8, 7.8, 254.0, 256.0, Z_GS - 0.4, Z_GS + 1.2, mat=BRONZE, skip="b", name="portal_lintel")
    sc.quad([(-6.2, Y4, Z_GS + 0.05), (6.2, Y4, Z_GS + 0.05), (6.2, 254.0, Z_GS + 0.05), (-6.2, 254.0, Z_GS + 0.05)],
            ("#d38c42", "#fbc865"), kind="glow", name="portal_door")


def temple_solids(sc):
    """the temple's door: a bronze portal, the lit door (model), ONE fret frieze above the clock"""
    t = M["temple"]
    z1 = t["rect"][3]
    y0 = t["y0"]
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 3.0, sgn * 5.2))
        sc.box(xa, xb, y0, y0 + 22.5, z1 - 0.2, z1 + 1.6, mat=BRONZE, skip="b", name="t_jamb")
    sc.box(-5.2, 5.2, y0 + 20.0, y0 + 22.5, z1 - 0.2, z1 + 1.6, mat=BRONZE, skip="b", name="t_lintel")
    fret(sc, 0.0, y0 + 38.0, z1 + 0.04, 30.0, 6.0)
    sc.wash((0.0, y0 + 1.5, z1 + 4.0), 16.0, 1.4)
    sc.wash((0.0, y0 + 12.0, z1 + 3.0), 10.0, 0.7)


def fret(sc, xc, yc, z, w, h):
    """ONE stepped-fret frieze: a dark recessed band with a repeated hook, in a frame"""
    dark, lip = "#25292b", "#5b5754"
    t = 0.7
    x0, x1, y0, y1 = xc - w / 2, xc + w / 2, yc - h / 2, yc + h / 2

    def q(a, b, c, d_, col, off):
        sc.quad([(a, c, z + off), (b, c, z + off), (b, d_, z + off), (a, d_, z + off)], col, kind="wall",
                two_sided=False, name="fret")
    q(x0, x1, y0, y1, dark, 0.02)
    q(x0 + t, x1 - t, y0 + t, y1 - t, "#3d3e3e", 0.05)
    n = 5
    cw = (w - 2 * t) / n
    for k in range(n):
        a = x0 + t + k * cw
        q(a + 0.15 * cw, a + 0.25 * cw, y0 + t, y1 - t - 1.0, dark, 0.08)
        q(a + 0.15 * cw, a + 0.75 * cw, y1 - t - 1.0, y1 - t - 0.5, dark, 0.08)
        q(a + 0.65 * cw, a + 0.75 * cw, y0 + t + 1.4, y1 - t - 1.0, dark, 0.08)
        q(a + 0.42 * cw, a + 0.75 * cw, y0 + t + 1.4, y0 + t + 1.9, dark, 0.08)
    q(x0 - 0.3, x1 + 0.3, y1, y1 + 0.45, lip, 0.12)


def band_solids(sc, cam):
    """each scissor row as ONE continuous diagonal: a sloped parapet with a light cap along the
    flight's open south edge (the band's balustrade), so the row reads as a solid band"""
    cap = Mat("cap_p", lit=("#5d5954", "#57544f"), shade=("#3a3e40", "#34383a"), top=("#5f5b55", "#57544f"),
              under="#1c2124", slope="#5f5b55")
    for r in band_rows():
        zs = r["z_s"]
        if not inframe(cam, (0.0, r["y_hi"], zs), 120):
            continue
        east = r["climbs"] == "east"
        xa, xb = (-BAND_HALF, BAND_HALF) if east else (BAND_HALF, -BAND_HALF)
        ya, yb = r["y_lo"], r["y_hi"]
        h, t = 1.1, 0.5
        sc.quad([(xa, ya, zs + 0.02), (xb, yb, zs + 0.02), (xb, yb + h, zs + 0.02), (xa, ya + h, zs + 0.02)],
                PARAPET, kind="wall", name="band_par")
        sc.quad([(xa, ya + h, zs + 0.02), (xb, yb + h, zs + 0.02), (xb, yb + h, zs - t), (xa, ya + h, zs - t)],
                cap, kind="top", name="band_cap")


def lift_courts(sc):
    """the two lift courts above the shelf (L4 to L6): a dark lift slot with one lit cab each"""
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 87.0, sgn * 91.0))
        z = SM.Z_L6_BACK + 0.06
        sc.quad([(xa, Y4, z), (xb, Y4, z), (xb, 415.5, z), (xa, 415.5, z)], "#11181d", kind="wall", name="lslot")
        yc = 300.0 if sgn > 0 else 352.0
        sc.quad([(xa + 0.3, yc, z + 0.02), (xb - 0.3, yc, z + 0.02), (xb - 0.3, yc + 3.4, z + 0.02),
                 (xa + 0.3, yc + 3.4, z + 0.02)], ("#c98a45", "#f6c27a"), kind="glow", name="lcab")
        sc.wash(((xa + xb) / 2, yc + 1.5, z + 2.0), 6.0, 0.6)


# ---------------------------------------------------------------------------------------------
# the near layer: the neighbour's roof garden (bottom left) and its tower (right edge)
# ---------------------------------------------------------------------------------------------
TERR_Y = CY - 14.0
TERR_S = (-70.0, -9.0)
TERR_T = (18.0, 46.0)
TOWER_S = (13.0, 70.0)
TOWER_T = (21.0, 22.5)


def near_solids(sc, cam):
    s0, s1 = TERR_S
    t0, t1 = TERR_T
    base = [npt(cam, s0, t0, 230.0), npt(cam, s1, t0, 230.0), npt(cam, s1, t1, 230.0), npt(cam, s0, t1, 230.0)]
    sc.prism(base, TERR_Y - 230.0, mat=ROOF, name="terrace")
    # the tower: broad face square to the view
    tb = [npt(cam, TOWER_S[0], TOWER_T[0], 120.0), npt(cam, TOWER_S[1], TOWER_T[0], 120.0),
          npt(cam, TOWER_S[1], TOWER_T[1], 120.0), npt(cam, TOWER_S[0], TOWER_T[1], 120.0)]
    sc.prism(tb, 480.0, mat=NEAR, name="ntower")
    for yl in (CY - 7.0, CY + 8.5):
        lb = [npt(cam, TOWER_S[0] - 0.3, TOWER_T[0] - 1.0, yl - 0.7), npt(cam, TOWER_S[1], TOWER_T[0] - 1.0, yl - 0.7),
              npt(cam, TOWER_S[1], TOWER_T[0], yl - 0.7), npt(cam, TOWER_S[0] - 0.3, TOWER_T[0], yl - 0.7)]
        sc.prism(lb, 0.7, mat=NEAR, name="nledge")
    # a flower kiosk on the roof garden (its front faces the camera)
    kb = [npt(cam, -33.0, 41.0, TERR_Y), npt(cam, -25.5, 41.0, TERR_Y), npt(cam, -25.5, 44.6, TERR_Y),
          npt(cam, -33.0, 44.6, TERR_Y)]
    sc.prism(kb, 3.6, mat=ROOF, name="kiosk")
    # the roof garden's rail on its open east end (the far edge carries a bed)
    sc.rail(npt(cam, s1 + 0.3, t0, TERR_Y), npt(cam, s1 + 0.3, t1 - 1.8, TERR_Y))
    # warm pools of the cafe and the bed uplights on the roof floor
    for s, t, r, k in ((-29.0, 39.5, 4.0, 0.7), (-22.0, 41.0, 5.5, 0.75), (-13.0, 42.5, 4.5, 0.6), (-29.0, 44.5, 4.5, 0.6),
                       (-17.0, 45.0, 4.0, 0.5)):
        sc.wash(npt(cam, s, t, TERR_Y + 1.2), r, k)


def near_dress(kit, cam, rs):
    s0, s1 = TERR_S
    t1 = TERR_T[1]
    out = (cam.fwd[0], cam.fwd[2])
    # the bed on the far edge: palms in front of the view, vines down the far side
    bed(kit, cam, npt(cam, -46.0, t1 - 0.15, TERR_Y), npt(cam, s1 - 0.4, t1 - 0.15, TERR_Y), depth=1.8, seed=3301,
        palms=[(0.18, 9.5, "feather"), (0.45, 7.0, "fan"), (0.78, 10.5, "feather")], lit=0.75, facing=out,
        vines=False, flowers_n=4, h=1.0)
    # a planter of ferns and a banana by the rail
    bed(kit, cam, npt(cam, s1 - 1.6, 30.0, TERR_Y), npt(cam, s1 - 1.6, 37.0, TERR_Y), depth=1.4, seed=3302,
        palms=[(0.5, 5.0, "banana")], lit=0.8, facing=(cam.right[0], cam.right[2]), vines=False, flowers_n=2, h=0.9)
    # the flower kiosk: a maroon awning, lit inside, buckets of red flowers
    gf.shopfront(kit, cam, npt(cam, -32.8, 40.98, TERR_Y), npt(cam, -25.7, 40.98, TERR_Y), height_m=3.2, awning="maroon",
                 inside="display", door=False, lamp=True, seed=77, wash=False)
    for j, s in enumerate((-32.0, -30.2, -28.4, -26.6)):
        gf.flowers(kit, cam, npt(cam, s, 40.4, TERR_Y + 0.5), 0.9, seed=90 + j)
    # the cafe: tables, pale umbrellas, people
    for j, (s, t) in enumerate(((-21.0, 40.5), (-15.5, 42.5), (-11.5, 39.5), (-19.0, 44.4))):
        p = npt(cam, s, t, TERR_Y)
        gf.cafe_table(kit, cam, p, seats=2, seed=500 + j, occupied=0.8)
        if j < 4:
            gf.umbrella(kit, cam, p, 1.7)
    for j, (s, t, fl) in enumerate(((-7.5, 39.0, 1), (-24.5, 39.4, 0), (-28.0, 39.0, 1))):
        gf.person(kit, cam, npt(cam, s, t, TERR_Y), "walker", flip=bool(fl))
    for s, t in ((-26.5, 44.8), (-14.0, 44.8)):
        gf.lantern(kit, cam, npt(cam, s, t, TERR_Y + 2.6), 0.8)
    # the tower: tall lit window pairs (few), vines on its ledges, one lit loggia door
    fr = (cam.right[0], 0.0, cam.right[2])
    for i, (s, y, lit) in enumerate(((14.6, CY - 5.5, True), (16.1, CY - 5.5, True), (14.6, CY + 2.6, False),
                                     (16.1, CY + 2.6, True))):
        gf.window(kit, cam, npt(cam, s, TOWER_T[0] - 0.03, y), fr, w_m=1.0, h_m=4.6, lit=lit, seed=600 + i)
    for i, yl in enumerate((CY - 7.0, CY + 8.5)):
        gf.vines(kit, cam, npt(cam, TOWER_S[0] - 0.3, TOWER_T[0] - 1.05, yl), npt(cam, 30.0, TOWER_T[0] - 1.05, yl),
                 drop_m=(1.0, 4.5), seed=610 + i, density=1.6, lit=0.35)
        for j in range(5):
            gf.fern(kit, cam, npt(cam, TOWER_S[0] + 0.6 + j * 2.6, TOWER_T[0] - 0.6, yl), 0.8, lit=0.35, seed=620 + 7 * i + j)


# ---------------------------------------------------------------------------------------------
# beds (the kit's garden_bed with uplights only under the palms; see review item 4)
# ---------------------------------------------------------------------------------------------
def bed(kit, cam, p0, p1, depth=1.6, seed=0, palms=(), lit=0.8, facing=None, vines=True, flowers_n=None, h=0.9,
        vine_drop=(2.0, 6.0), density=1.2, seg=4.5, sparse=False):
    """a planter bed along p0-p1 (front bottom edge): bushes, ferns, red flowers, palms at the
    fractions given [(f, height, kind)], ONE uplight at each palm's foot, vines over the edge."""
    rs = np.random.RandomState(seed % (2 ** 31))
    p0, p1 = np.array(p0, float), np.array(p1, float)
    L = float(np.linalg.norm(p1 - p0))
    if L < 0.8:
        return
    n = max(1, int(math.ceil(L / seg)))
    nflow = flowers_n if flowers_n is not None else (max(1, int(L / 8.0)) if rs.rand() < 0.85 else 0)
    fl_at = set(rs.randint(0, n, nflow)) if nflow else set()
    for i in range(n):
        q0 = p0 + (p1 - p0) * (i / n)
        q1 = p0 + (p1 - p0) * ((i + 1) / n)
        pl = gf.planter(kit, cam, tuple(q0), tuple(q1), h_m=h, depth_m=depth, ends=(i == 0, i == n - 1),
                        facing=facing)
        a0, a1 = pl["axis"]
        nn = pl["n"]
        ln = float(np.linalg.norm(a1 - a0))

        def pt(f, back):
            return tuple(a0 + (a1 - a0) * f - nn * back)
        nb = max(1, int(ln / (2.6 if sparse else 1.5)))
        for k in range(nb):
            f = (k + rs.uniform(0.1, 0.9)) / nb
            gf.bush(kit, cam, pt(f, depth * 0.25), rs.uniform(1.3, 2.2), rs.uniform(1.0, 1.8),
                    lit=lit * rs.uniform(0.7, 1.05), seed=seed * 101 + i * 7 + k)
        nf = max(1, int(ln / (2.6 if sparse else 1.5)))
        for k in range(nf):
            f = (k + rs.uniform(0.0, 1.0)) / nf
            gf.fern(kit, cam, pt(f, -depth * 0.15), rs.uniform(0.9, 1.5), lit=lit * rs.uniform(0.8, 1.1),
                    seed=seed * 7 + i * 5 + k)
        if i in fl_at:
            gf.flowers(kit, cam, pt(rs.uniform(0.2, 0.8), -depth * 0.2), rs.uniform(0.8, 1.2), seed=seed * 13 + i)
        if vines:
            e0 = pl["edge"][0] + pl["out"] * 0.05
            e1 = pl["edge"][1] + pl["out"] * 0.05
            zv = (pl["z_front"] - 0.003) if float(np.dot(pl["out"], nn)) > 0 else None
            gf.vines(kit, cam, tuple(e0), tuple(e1), drop_m=vine_drop, seed=seed + 5 + i, lit=lit * 0.8, z=zv,
                     density=density)
        for f, hgt, kind in palms:
            if i / n <= f < (i + 1) / n or (i == n - 1 and f >= 1.0):
                ff = (f - i / n) * n
                q = pt(ff, depth * 0.1)
                gf.palm(kit, cam, (q[0], q[1] + h - 0.1, q[2]), hgt, kind=kind, lit=lit, seed=seed * 31 + int(f * 97),
                        lean=rs.uniform(-0.5, 0.5))
                gf.uplight(kit, cam, pt(ff, -depth * 0.25), reach_m=2.0 + hgt * 0.22, strength=0.9,
                           z=pl["z_front"] + 0.001, core=False)


def palm_spec(rs, L, per_m, hmin=6.0, hmax=10.0):
    """palm positions along a bed: about one per per_m metres, never evenly spaced"""
    n = int(L / per_m + rs.uniform(0, 1))
    out = []
    for _ in range(n):
        k = rs.rand()
        kind = "feather" if k < 0.55 else ("fan" if k < 0.85 else "banana")
        out.append((rs.uniform(0.08, 0.92), rs.uniform(hmin, hmax), kind))
    return out


# ---------------------------------------------------------------------------------------------
# the Glass Gate (light, plants, the roof's glazing)
# ---------------------------------------------------------------------------------------------
def vault_facets(axis, a0, a1, b0, b1, yt, vr, bays, nt=16):
    """front facets of a barrel vault: (bay, [pts]) for every bay and strip"""
    bc, hw = (b0 + b1) / 2, (b1 - b0) / 2

    def W(a, b, y):
        return (a, y, b) if axis == "x" else (b, y, a)

    def V(a, th):
        return W(a, bc - hw * math.cos(th), yt + vr * math.sin(th))
    ths = np.linspace(0, math.pi, nt + 1)
    out = []
    for i in range(bays):
        aa = a0 + (a1 - a0) * i / bays
        ab = a0 + (a1 - a0) * (i + 1) / bays
        for j in range(nt):
            out.append((i, [V(aa, ths[j]), V(ab, ths[j]), V(ab, ths[j + 1]), V(aa, ths[j + 1])], (ths[j] + ths[j + 1]) / 2))
    return out, V, W, ths


def roof_glaze(kit, cam, axis, a0, a1, b0, b1, y0, yt, vr, bays):
    """the roof panes lit to 55-65 % of the wall glow, heavy ribs every bay, purlins every 3 m"""
    facets, V, W, ths = vault_facets(axis, a0, a1, b0, b1, yt, vr, bays)
    bay_far = []
    for i in range(bays):
        aa = a0 + (a1 - a0) * i / bays
        ab = a0 + (a1 - a0) * (i + 1) / bays
        bay_far.append(max(cam.depth(W(a, b, y)) for a in (aa, ab) for b in (b0, b1) for y in (y0, yt + vr)))
    dc = cam.depth(W((a0 + a1) / 2, (b0 + b1) / 2, yt))
    for i, pts, th in facets:
        # light falls off toward the crest, but stays a lit amber pane
        k = math.sin(th)
        c = gf.hz(gf.mix("#b98549", "#9d703f", k), dc, 0.4) if hasattr(gf, "mix") else gf.hz("#a57844", dc, 0.4)
        gf.quad3d(kit, cam, pts, c, z=bay_far[i] + 0.055, alpha=0.62)
    rib = gf.hz("#1f2224", dc, 0.6)
    for i in range(bays + 1):
        a = a0 + (a1 - a0) * i / bays
        pts = [V(a, th) for th in ths]
        zr = min(cam.depth(p) for p in pts) - 0.02
        gf.stroke3d(kit, cam, pts, 0.35, rib, z=zr)
    arc = math.pi * vr
    npur = max(4, int(arc / 3.0))
    for k in range(1, npur):
        th = math.pi * k / npur
        for i in range(bays):
            aa = a0 + (a1 - a0) * i / bays
            ab = a0 + (a1 - a0) * (i + 1) / bays
            p, q = V(aa, th), V(ab, th)
            gf.stroke3d(kit, cam, [p, q], 0.07, rib, z=min(cam.depth(p), cam.depth(q)) - 0.02, alpha=0.8)


def glass_gate(kit, cam, rs):
    # the wings: glass vaults on the arcade (glass from 250.5, walls 3.5 m, vault r 20: crest 274)
    for sgn, sd in ((-1, 21), (1, 22)):
        xa, xb = sorted((sgn * 22.0, sgn * 75.0))
        gf.glasshouse(kit, cam, xa, xb, Z_GN, Z_GS, 250.5, wall_h=3.5, vault_r=20.0, axis="x", bays=8, seed=sd,
                      plinth_h=0.5, halo=False)
        roof_glaze(kit, cam, "x", xa, xb, Z_GN, Z_GS, 250.5, 254.0, 20.0, 8)
    # the central pavilion: glass to the floor, 18 m walls, vault r 22: crest 284 (40 m); ridge N-S
    gf.glasshouse(kit, cam, -22.0, 22.0, Z_GN, Z_GS, Y4, wall_h=18.0, vault_r=None, axis="z", bays=6, seed=23,
                  plinth_h=1.2)
    roof_glaze(kit, cam, "z", Z_GN, Z_GS, -22.0, 22.0, Y4, Y4 + 18.0, 22.0, 6)
    # warm lift on the low glass (the reference's palm house is brightest low)
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 22.0, sgn * 75.0))
        for k in range(8):
            a = xa + (xb - xa) * k / 8.0
            b = xa + (xb - xa) * (k + 1) / 8.0
            far = max(cam.depth((x, 250.0, z)) for x in (a, b) for z in (Z_GN, Z_GS))
            pts = [(a, 251.0, Z_GS), (b, 251.0, Z_GS), (b, 256.0, Z_GS), (a, 256.0, Z_GS)]
            gf.quad3d(kit, cam, pts, "#f0a048", z=far + 0.03, alpha=0.40, blend="add")
    for k in range(6):
        z0_, z1_ = Z_GN + 40.0 * k / 6.0, Z_GN + 40.0 * (k + 1) / 6.0
        far = max(cam.depth((x, 250.0, z)) for x in (-22.0, 22.0) for z in (z0_, z1_))
        pts = [(-22.0, Y4 + 1.2, z0_), (-22.0, Y4 + 1.2, z1_), (-22.0, Y4 + 14.0, z1_), (-22.0, Y4 + 14.0, z0_)]
        gf.quad3d(kit, cam, pts, "#f0a048", z=far + 0.03, alpha=0.36, blend="add")
    far = max(cam.depth((x, 250.0, z)) for x in (-22.0, 22.0) for z in (Z_GS - 6.7, Z_GS))
    gable = [(-22.0, Y4 + 1.2, Z_GS), (22.0, Y4 + 1.2, Z_GS), (22.0, Y4 + 18.0, Z_GS)] + \
        [(22.0 * math.cos(t), Y4 + 18.0 + 22.0 * math.sin(t), Z_GS) for t in np.linspace(0.1, math.pi - 0.1, 9)] + \
        [(-22.0, Y4 + 18.0, Z_GS)]
    gf.quad3d(kit, cam, gable, "#f0a048", z=far + 0.03, alpha=0.30, blend="add")
    # the big dark crowns under the roof: tall palms on the central beds, fronds up in the vault
    for x, z, hgt, kind in ((-11.0, 222.0, 30.0, "fan"), (10.5, 219.0, 32.0, "feather"), (-9.0, 203.0, 33.0, "feather"),
                            (12.0, 199.0, 29.0, "fan"), (0.5, 211.0, 26.0, "feather")):
        gf.palm(kit, cam, (x, Y4 + 1.2, z), hgt, kind=kind, lit=0.12, seed=int(x * 3 + z), lean=rs.uniform(-0.4, 0.4))
    for sgn in (-1, 1):
        for k, (dx, dz, hgt) in enumerate(((10.0, 214.0, 17.0), (24.0, 204.0, 15.5), (38.0, 216.0, 17.5),
                                           (47.0, 199.0, 14.0))):
            x = sgn * (22.0 + dx)
            gf.palm(kit, cam, (x, 250.6, dz), hgt, kind="feather" if k % 2 == 0 else "fan", lit=0.15,
                    seed=300 + k + (0 if sgn > 0 else 20), lean=rs.uniform(-0.5, 0.5))
    # inside the south gable: the canopy walk at L4 + 10 and the twin stairs up the side walls
    zc = Z_GS - 3.0
    ink = gf.hz("#2a2419", cam.depth((0, Y4, zc)), 0.6)
    zz = cam.depth((0, 254, zc)) - 0.5
    gf.stroke3d(kit, cam, [(-21.0, 254.0, zc), (21.0, 254.0, zc)], 0.9, ink, z=zz)
    for sgn in (-1, 1):
        gf.stroke3d(kit, cam, [(sgn * 20.5, Y4 + 1.2, zc), (sgn * 9.0, 254.0, zc)], 1.1, ink, z=zz)
    # the axis path inside: a lit floor strip to the north door
    gf.quad3d(kit, cam, [(-6.0, Y4 + 1.25, Z_GS - 1.0), (6.0, Y4 + 1.25, Z_GS - 1.0), (6.0, Y4 + 1.25, Z_GN + 1.0),
                         (-6.0, Y4 + 1.25, Z_GN + 1.0)], gf.hz("#e6a356", 280.0, 0.5),
              z=max(cam.depth((x, 250.0, z)) for x in (-22.0, 22.0) for z in (Z_GN, Z_GS)) + 0.02, alpha=0.5)


# ---------------------------------------------------------------------------------------------
# the Gate Walk and the shelf gardens
# ---------------------------------------------------------------------------------------------
SHOP_KINDS = ["display", "figures", "display", "cafe", "display", "figures", "display", "display"]


def shelf_plan(rs):
    """palms and beds of the L4 shelf beside the Gate (groves, lawns, beds), as data"""
    items = []
    for sgn in (-1, 1):
        xa, xb = (104.0, 214.0)
        for k in range(14):
            x = sgn * rs.uniform(xa + 3, xb - 3)
            z = rs.uniform(182.0, 236.0)
            items.append(("palm", (x, Y4, z), rs.uniform(9.0, 14.0), "feather" if rs.rand() < 0.6 else "fan"))
        for z in (188.0, 206.0, 224.0):
            items.append(("bed", (sgn * 108.0, Y4, z), (sgn * 210.0, Y4, z)))
    return items


def shelf_washes(sc, items, cam):
    for it in items:
        if it[0] == "palm" and inframe(cam, it[1], 20):
            x, y, z = it[1]
            sc.wash((x, y + 1.0, z + 1.0), 7.0, 0.8)
    # the Gate's glow on the walk, the planters and the arcade piers
    for x, r, s in ((0.0, 20.0, 1.4), (-14.0, 11.0, 0.6), (14.0, 11.0, 0.6), (40.0, 9.0, 0.5), (62.0, 9.0, 0.5),
                    (-40.0, 9.0, 0.5), (-62.0, 9.0, 0.5)):
        sc.wash((x, Y4 + 3.0, Z_GS + 2.5), r, s)
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 22.4, sgn * 75.0))
        for k in range(8):
            x = xa + (xb - xa) * (k + 0.5) / 8.0
            sc.wash((x, Y4 + 1.4, 227.0), 6.0, 1.2)


def gate_walk(kit, cam, rs, items):
    # the arcade boutiques under the wings, maroon awnings, lanterns
    for sgn in (-1, 1):
        xa, xb = sorted((sgn * 22.4, sgn * 75.0))
        for k in range(8):
            a = xa + (xb - xa) * k / 8.0 + 0.75
            b = xa + (xb - xa) * (k + 1) / 8.0 - 0.75
            kk = k if sgn > 0 else 7 - k
            gf.shopfront(kit, cam, (a, Y4, 224.22), (b, Y4, 224.22), height_m=4.3, awning="maroon" if kk != 4 else "slate",
                         inside=SHOP_KINDS[kk], seed=40 + kk + (0 if sgn > 0 else 20), door=kk % 2 == 1, lamp=False,
                         wash=False)
        for k in range(8):
            if (k if sgn > 0 else 7 - k) == 4:
                continue
            a = xa + (xb - xa) * k / 8.0 + 0.75
            b = xa + (xb - xa) * (k + 1) / 8.0 - 0.75
            pts = [(a, 248.9, 229.7), (b, 248.9, 229.7), (b, 247.5, 231.6), (a, 247.5, 231.6)]
            d = cam.depth(((a + b) / 2, 248.0, 230.5))
            gf.quad3d(kit, cam, pts, [(cam.project(pts[0])[1], gf.hz("#5a3431", d)),
                                      (cam.project(pts[2])[1], gf.hz("#7a4440", d))], z=d - 0.3)
    # the planter edge of the Walk (the massing's 4 m planter box): beds, palms, vines down the riser
    L4 = LV["L4"]
    for a, b in cut_runs(L4["outer"][0], L4["outer"][1], x_cuts(Y4, Z_EDGE)):
        if not seg_inframe(cam, (a, Y4, Z_EDGE), (b, Y4, Z_EDGE)):
            continue
        x = a + 0.3
        while x < b - 2:
            Lb = min(rs.uniform(9.0, 14.0), b - 0.3 - x)
            bed(kit, cam, (x, Y4 + 0.9, Z_EDGE - 0.1), (x + Lb, Y4 + 0.9, Z_EDGE - 0.1), depth=3.4, h=0.3,
                seed=int(x * 7) + 900, palms=palm_spec(rs, Lb, 9.0, 8.0, 12.0), lit=0.85, vine_drop=(3.0, 10.0),
                density=1.3, flowers_n=2)
            x += Lb + rs.uniform(0.6, 1.6)
    # the cafe band in front of the wings: tables and pale umbrellas
    for sgn in (-1, 1):
        for j, x in enumerate(np.arange(27.0, 73.0, 4.8)):
            z = 232.0 + (j % 2) * 1.2
            gf.cafe_table(kit, cam, (sgn * x, Y4, z), seats=2, seed=60 + j + (0 if sgn > 0 else 30), occupied=0.7)
            if j % 2 == 0:
                gf.umbrella(kit, cam, (sgn * x, Y4, z), 1.7)
    # people on the Walk and the crossing in front of the portal
    for x, z, fl in ((-8.0, 235.6, 0), (-4.5, 236.6, 1), (3.0, 233.5, 1), (9.0, 238.0, 0), (17.0, 236.8, 0),
                     (-17.0, 237.5, 1), (30.0, 236.0, 0), (44.0, 237.2, 1), (58.0, 236.0, 0), (-36.0, 236.5, 1),
                     (-52.0, 235.5, 0), (-66.0, 237.0, 1), (88.0, 236.0, 1), (-90.0, 237.0, 0), (1.0, 230.0, 0)):
        gf.person(kit, cam, (x, Y4, z), "walker", flip=bool(fl))
    # the shelf gardens beside the Gate: groves of palms and beds with paths between
    for it in items:
        if it[0] == "palm":
            if inframe(cam, it[1], 40):
                p = it[1]
                gf.palm(kit, cam, p, it[2], kind=it[3], lit=0.7, seed=int(p[0] * 3 + p[2]), lean=rs.uniform(-0.5, 0.5))
                gf.uplight(kit, cam, (p[0], p[1] + 0.1, p[2] + 0.6), 3.5, 0.9)
        else:
            a, b = it[1], it[2]
            if seg_inframe(cam, a, b, 30):
                L = abs(b[0] - a[0])
                bed(kit, cam, a, b, depth=2.4, seed=int(a[0] + a[2] * 3), palms=[], lit=0.75, vines=False, flowers_n=3,
                    h=0.6, sparse=True)
    for x, z in ((130.0, 214.0), (160.0, 196.0), (190.0, 231.0), (-130.0, 214.0), (-165.0, 231.0), (-190.0, 196.0),
                 (115.0, 236.0), (-118.0, 236.0)):
        gf.person(kit, cam, (x, Y4, z), "walker", flip=x < 0)


# ---------------------------------------------------------------------------------------------
# the stair band: bollards on the side walls, warm pools on the treads, people
# ---------------------------------------------------------------------------------------------
def band_rows():
    return [r for r in M["band_rows"] if r["j"] != "X"]


def band_washes(sc, cam):
    for r in band_rows():
        zm = (r["z_s"] + r["z_n"]) / 2
        if not inframe(cam, (0.0, r["y_hi"], zm), 80):
            continue
        east = r["climbs"] == "east"
        x_lo, x_hi = (-BAND_HALF, BAND_HALF) if east else (BAND_HALF, -BAND_HALF)
        sc.wash((x_lo * 0.9, r["y_lo"] + 1.2, zm), 7.0, 0.7)
        sc.wash((x_hi * 0.9, r["y_hi"] + 1.2, zm), 7.0, 0.7)


def band_life(kit, cam, rs):
    for r in band_rows():
        zm = (r["z_s"] + r["z_n"]) / 2
        if not inframe(cam, (0.0, r["y_hi"], zm), 40):
            continue
        # one lit bollard on each side wall head per row (the rows are 7-8 m deep: about every 8-12 m)
        for sx in (-32.0, 32.0):
            gf.bollard(kit, cam, (sx, r["y_hi"] + 1.1, zm), 1.2)
        # people on the row (the flight is one diagonal across the band)
        n = 1 + int(rs.rand() < 0.7) + int(rs.rand() < 0.4)
        east = r["climbs"] == "east"
        for k in range(n):
            s = rs.uniform(0.1, 0.9)
            x = (-BAND_HALF + 2 * BAND_HALF * s) if east else (BAND_HALF - 2 * BAND_HALF * s)
            y = r["y_lo"] + (r["y_hi"] - r["y_lo"]) * s
            gf.person(kit, cam, (x, y, zm + rs.uniform(-2.0, 2.0)), "stairs", flip=not east)


# ---------------------------------------------------------------------------------------------
# the garden ledges and promenades of the face
# ---------------------------------------------------------------------------------------------
def face_plan(cam, rs):
    """beds, windows and doors of every visible edge as data (so the palms' pools can be washed
    into the concrete before the solids are painted)"""
    beds, wins, palms_free = [], [], []
    prev = None
    for L in LEVELS:
        if prev is None or L["kind"] == "summit":
            prev = L
            continue
        y = L["y"]
        x0, x1, z0, ze = L["outer"]
        if L["id"] == "L4" or y < 200.0:
            prev = L
            continue
        hgt = y - prev["y"]
        on_box = L["kind"] == "ledge"
        yb = y + (1.1 if on_box else 0.9)
        # the south edge
        for a, b in cut_runs(x0, x1, x_cuts(y, ze)):
            if not seg_inframe(cam, (a, y, ze), (b, y, ze), 40):
                continue
            x = a + 0.4
            while x < b - 2.0:
                Lb = min(rs.uniform(12.0, 20.0), b - 0.4 - x)
                pa, pb = (x, yb, ze - 0.15), (x + Lb, yb, ze - 0.15)
                if seg_inframe(cam, pa, pb, 30):
                    beds.append(dict(p0=pa, p1=pb, depth=1.1 if on_box else 3.4, h=0.25, seed=int(x * 3 + y * 7),
                                     palms=palm_spec(rs, Lb, 11.0 if on_box else 8.0, 6.0, 10.0), facing=None))
                x += Lb + rs.uniform(0.8, 2.5)
            # the riser below this edge: garden flats, a few tall lit windows in pairs, doors
            x = a + rs.uniform(4, 14)
            while x < b - 4:
                if inframe(cam, (x, prev["y"], ze), 20) and rs.rand() < 0.7:
                    st = rs.randint(0, 3)
                    yw = prev["y"] + 1.2 + st * hgt / 3.0
                    hw_ = min(3.4, hgt / 3.0 - 1.4)
                    for k in range(2):
                        wins.append(((x + k * 1.9, yw, ze + 0.02), (1, 0, 0), hw_, rs.rand() < 0.75, int(x * 5 + y) + k))
                x += rs.uniform(24.0, 42.0)
            # free palms on the ledge walk (the private plots)
            x = a + rs.uniform(3, 10)
            while x < b - 3:
                p = (x, prev["y"], ze + rs.uniform(2.0, 4.5))
                if inframe(cam, p, 30) and rs.rand() < 0.3:
                    palms_free.append((p, rs.uniform(7, 11), "feather" if rs.rand() < 0.6 else "fan"))
                x += rs.uniform(14, 26)
        # the west edge, where the camera sees it (the upper levels, west of the camera's line)
        if x0 > cam.pos[0] + 2.0:
            for za, zb in cut_runs(z0, ze, []):
                if not seg_inframe(cam, (x0, y, za), (x0, y, zb), 40):
                    continue
                z = zb - 0.4
                while z > za + 2.0:
                    Lb = min(rs.uniform(14.0, 22.0), z - za - 0.4)
                    pa, pb = (x0 + 0.15, yb, z), (x0 + 0.15, yb, z - Lb)
                    if seg_inframe(cam, pa, pb, 30):
                        beds.append(dict(p0=pa, p1=pb, depth=1.1 if on_box else 3.4, h=0.25, seed=int(z * 3 + y * 5),
                                         palms=palm_spec(rs, Lb, 12.0, 6.0, 10.0), facing=(-1.0, 0.0)))
                    z -= Lb + rs.uniform(1.0, 3.0)
                zz = ze - rs.uniform(4, 12)
                while zz > z0 + 4:
                    if inframe(cam, (x0, prev["y"], zz), 20) and rs.rand() < 0.6:
                        st = rs.randint(0, 3)
                        yw = prev["y"] + 1.2 + st * hgt / 3.0
                        for k in range(2):
                            wins.append(((x0 - 0.02, yw, zz - k * 1.9), (0, 0, -1), min(3.4, hgt / 3.0 - 1.4),
                                         rs.rand() < 0.75, int(zz * 5 + y) + k))
                    zz -= rs.uniform(26.0, 44.0)
        prev = L
    return beds, wins, palms_free


def face_washes(sc, cam, beds, palms_free):
    for b in beds:
        p0, p1 = np.array(b["p0"]), np.array(b["p1"])
        for f, hgt, kind in b["palms"]:
            q = p0 + (p1 - p0) * f
            if cam.depth(tuple(q)) < 420:
                sc.wash((q[0], q[1] + 0.6, q[2] + (0.0 if b["facing"] else 1.2)), 6.5, 0.6)
    for p, hgt, kind in palms_free:
        sc.wash((p[0], p[1] + 1.0, p[2] + 1.0), 7.0, 0.7)


def dress_face(kit, cam, beds, wins, palms_free):
    for b in beds:
        far = cam.depth(b["p0"]) > 380
        bed(kit, cam, b["p0"], b["p1"], depth=b["depth"], h=b["h"], seed=b["seed"], palms=b["palms"], lit=0.8,
            facing=b["facing"], vine_drop=(3.0, 9.0), density=1.2, sparse=far, flowers_n=None)
    for p, r, hw_, lit, seed in wins:
        gf.window(kit, cam, p, r, w_m=1.2, h_m=hw_, lit=lit, seed=seed, glow=True)
    for p, hgt, kind in palms_free:
        gf.palm(kit, cam, p, hgt, kind=kind, lit=0.7, seed=int(p[0] + p[1]))
        gf.uplight(kit, cam, (p[0], p[1] + 0.1, p[2] + 0.5), 3.0, 0.8)


ARCADE_FLOORS = ("L5", "L6")


def arcade_bays(cam):
    """the shop bays of the arcades behind the L5 and L6 promenades (piers every 8 m, as the model
    builds them): (x0, x1, y, z, kind) -- most bays are shops, some are house doors"""
    out = []
    for lid in ARCADE_FLOORS:
        L = LV[lid]
        ix0, ix1, iz0, iz1 = L["inner"]
        for q0, q1 in ((ix0 + 10, -BAND_OUT - 2), (BAND_OUT + 2, ix1 - 10)):
            x = q0
            k = 0
            while x + 8.0 <= q1 + 0.5:
                a, b = x + 1.2, x + 8.0
                x += 8.0
                k += 1
                if any(74.0 - 1 < abs(c) < 104.0 + 1 for c in (a, b)):
                    continue
                if not seg_inframe(cam, (a, L["y"], iz1), (b, L["y"], iz1), 10):
                    continue
                h = (int(abs(a) * 7) + k) % 7
                out.append((a, b, L["y"], iz1 + 0.08, "door" if h == 3 else "shop", h))
    return out


def arcade_shops(kit, cam, bays):
    for a, b, y, z, kind, h in bays:
        if kind == "shop":
            gf.shopfront(kit, cam, (a + 0.3, y, z), (b - 0.3, y, z), height_m=4.6,
                         awning="maroon" if h in (0, 2, 4, 5) else ("slate" if h == 1 else None),
                         inside="cafe" if h == 5 else ("figures" if h == 1 else "display"),
                         seed=int(a * 3 + y), door=h % 2 == 0, lamp=h in (0, 4), wash=False)
        else:
            gf.window(kit, cam, ((a + b) / 2 - 0.8, y, z), (1, 0, 0), w_m=1.6, h_m=3.0, lit=True, seed=int(a), glow=True)
        if h in (1, 4):
            gf.person(kit, cam, ((a + b) / 2 + 1.0, y, z + 3.0 + h * 0.6), "walker", flip=h == 4)


def shop_washes(sc, cam, bays):
    for a, b, y, z, kind, h in bays:
        sc.wash(((a + b) / 2, y + 1.4, z + 2.5), 6.5 if kind == "shop" else 3.5, 1.3 if kind == "shop" else 0.7)


def summit_dress(kit, cam, rs):
    """the temple terrace: a fan-palm lawn round the temple, beds on the summit edge, the statue"""
    t = M["temple"]
    z1 = t["rect"][3]
    zs = SM.Z_SUMMIT_S
    for a, b in ((-55.8, -BAND_OUT - 0.5), (BAND_OUT + 0.5, 55.8)):
        bed(kit, cam, (a, 481.1, zs - 0.15), (b, 481.1, zs - 0.15), depth=1.2, h=0.3, seed=int(a * 11) + 4000,
            palms=palm_spec(rs, b - a, 8.0, 7.0, 11.0), lit=0.7, vine_drop=(3.0, 9.0), density=1.2)
    for x, z, hgt, kind in ((-46.0, 18.0, 13.0, "fan"), (-44.0, -10.0, 15.0, "feather"), (-47.0, -40.0, 12.0, "fan"),
                            (44.0, 16.0, 14.0, "feather"), (46.0, -14.0, 12.0, "fan"), (-22.0, 12.0, 10.0, "fan"),
                            (23.0, 10.0, 11.0, "feather")):
        gf.palm(kit, cam, (x, 480.0, z), hgt, kind=kind, lit=0.35, seed=int(x * 7 + z))
        gf.uplight(kit, cam, (x, 480.1, z + 0.6), 3.5, 0.9)
    # THE GARDENER: the 12 m bronze in the door recess, dark against the lit door
    gf.person(kit, cam, (0.0, 480.0, z1 + 0.6), "walker", h_m=12.0, color=gf.hz("#241c15", cam.depth((0, 480, z1)), 0.4))
    for x, fl in ((-9.0, 0), (6.0, 1), (12.0, 0), (-15.0, 1)):
        gf.person(kit, cam, (x, 480.0, z1 + 8.0 + abs(x) * 0.3), "walker", flip=bool(fl))


# ---------------------------------------------------------------------------------------------
def build(kit, cam, fast):
    rs = np.random.RandomState(7)
    items = shelf_plan(rs)
    beds, wins, palms_free = face_plan(cam, rs)
    sc = PScene(kit, cam, split_m=8.0, lit_y=200.0, black_y=110.0)
    massing(sc)
    gate_solids(sc)
    temple_solids(sc)
    lift_courts(sc)
    band_solids(sc, cam)
    shelf_washes(sc, items, cam)
    band_washes(sc, cam)
    face_washes(sc, cam, beds, palms_free)
    bays = arcade_bays(cam)
    shop_washes(sc, cam, bays)
    st = sc.flush()
    # the near layer sorts on its own (it stands in front of everything it overlaps)
    sc2 = PScene(kit, cam, split_m=7.0, lit_y=CY - 60.0, black_y=CY - 120.0)
    near_solids(sc2, cam)
    sc2.flush()
    glass_gate(kit, cam, rs)
    gate_walk(kit, cam, rs, items)
    band_life(kit, cam, rs)
    dress_face(kit, cam, beds, wins, palms_free)
    arcade_shops(kit, cam, bays)
    summit_dress(kit, cam, rs)
    near_dress(kit, cam, rs)
    return sc, st


def run(fast=False, out=None, cam_kw=None):
    t0 = time.time()
    kit = Kit("city", ss=1) if fast else Kit("city")
    cam = Cam(**(cam_kw or CAM))
    backdrop(kit, cam, seed=2, viaduct_d=520.0, viaduct_span=(-200.0, 700.0), lift=130.0)
    sc, st = build(kit, cam, fast)
    path = out or os.path.join(OUT, "stair_place%s.png" % ("_fast" if fast else ""))
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    out = None
    if "--out" in sys.argv:
        out = sys.argv[sys.argv.index("--out") + 1]
    run("--fast" in sys.argv, out)
