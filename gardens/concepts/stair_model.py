#!/usr/bin/env python3
"""stair_model.py -- concept A, THE GREAT STAIR: the megastructure as DATA plus a massing builder.

    python gardens/concepts/stair_model.py        validate() + the two drawings (section, plan)

One square talud-tablero pyramid on the city layers, climbed by one broad stair band on its
south (city) face, with a Kew-type palm house, THE GLASS GATE, standing across the axis on a
deep L4 shelf. The model is the single source of truth: the spec (stair_spec.md), the drawings
and the massing render (stair_massing.py) all read MODEL.

Coordinates (binding, as cam.py): LOCAL metres, origin at the plinth's plan centre;
x = east, z = SOUTH (the city side, +z), y = up in WORLD heights (L2 80 ... L7 480).
Site centre in the world plan: x 150, d 868 (local z = -(d - 868), local x = x - 150).

    from stair_model import MODEL, validate, build_massing
    build_massing(scene, lod="far")                     # gk3d Scene: solids only
    build_massing(scene, lod="near", near=(x, z, r))   # + true flights, planters, rails, arcades
"""
from __future__ import annotations

import math
import os
import sys
from collections import defaultdict, deque

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = "C:/code/darkdeco/screenshots/gardens/_work"

# ---------------------------------------------------------------------------------------------
# the city layers and the site
# ---------------------------------------------------------------------------------------------
LY = {"L1": 0.0, "L2": 80.0, "L3": 144.0, "L4": 244.0, "L5": 316.0, "L6": 412.0, "L7": 480.0, "L8": 568.0}
SITE_X, SITE_D = 150.0, 868.0          # world plan position of the local origin (option A, axis x 150)


def to_local(x, d):
    return (x - SITE_X, -(d - SITE_D))


def to_world(x, z):
    return (x + SITE_X, SITE_D - z)


# ---------------------------------------------------------------------------------------------
# the dimensions everything is generated from
# ---------------------------------------------------------------------------------------------
PROM = 14.0           # exposed promenade: 4 planter edge + 6 walk + 4 cafe band
ARCADE = 4.0          # shop arcade recessed under the riser behind every promenade (6 m clear)
TREAD = 7.2           # garden ledge: 1.2 planter (the tablero, on the parapet line) + 6.0 clear walk
LEDGE_PLANTER = 1.2
BATTER = 1.0          # the talud: every riser leans back 1 m (about 86 deg)
SHELF = 54.0          # the L4 tier is this much deeper on the south face: the Gate shelf
HALF = 320.0          # plinth half width (E, W, N) from the summit axis
ZC = -27.0            # z of the summit axis; the plinth (640 x 694) is centred on z 0
PLINTH_FOOT = -150.0  # the battered plinth falls into the haze to here
PLINTH_BATTER = math.tan(math.radians(10.0))       # 80 deg
GAPS = (("L2", "L3", 3), ("L3", "L4", 6), ("L4", "L5", 4), ("L5", "L6", 6), ("L6", "L7", 4))
APRON = (-60.0, 60.0, 347.0, 373.0)                # the forecourt apron on the axis, at L2

BAND_HALF = 30.0      # the stair band: 60 m clear between two 4 m alfarda walls
BAND_OUT = 34.0
TREAD_STEP = 0.34     # band treads (risers are h / (18 x flights))
RISERS = 18
FLIGHT_MAX = 2.9      # m of rise per flight at most (18 risers)
WELL = (74.0, 104.0)  # |x| of the lift wells (L2-L4) and lift courts (L4-L6)

GATE = dict(x0=-75.0, x1=75.0, central=22.0)       # the palm house across the axis


def rect_at(d, lower):
    """outer rect (x0, x1, z0, z1) of a level whose edge is d metres in from the plinth edge
    (E, W, N). Levels at or below the L4 edge carry the shelf on the south face."""
    a = HALF - d
    return (-a, a, ZC - a, ZC + a + (SHELF if lower else 0.0))


def _levels():
    lv = []
    lv.append(dict(id="L2", kind="promenade", layer="L2", y=LY["L2"], d_out=0.0, depth=PROM, gap=None, j=0,
                   h=None))
    foot = PROM
    for g, (lo, hi, n) in enumerate(GAPS):
        h = (LY[hi] - LY[lo]) / (n + 1)
        for j in range(1, n + 1):
            out = foot + BATTER
            lv.append(dict(id="G%d.%d" % (g + 1, j), kind="ledge", layer=None, y=LY[lo] + j * h, d_out=out,
                           depth=TREAD, gap=g, j=j, h=h))
            foot = out + TREAD
        out = foot + BATTER
        summit = hi == "L7"
        depth = (HALF - out) if summit else PROM
        lv.append(dict(id=hi, kind="summit" if summit else "promenade", layer=hi, y=LY[hi], d_out=out,
                       depth=depth, gap=g, j=n + 1, h=h))
        foot = out + depth
    for L in lv:
        L["outer"] = rect_at(L["d_out"], L["y"] <= LY["L4"])
        L["inner"] = None if L["kind"] == "summit" else rect_at(L["d_out"] + L["depth"], L["y"] < LY["L4"])
        L["foot"] = rect_at(L["d_out"] - BATTER, L["y"] <= LY["L4"]) if L["id"] != "L2" else L["outer"]
    return lv


LEVELS = _levels()
LV = {L["id"]: L for L in LEVELS}
SUMMIT_HALF = HALF - LV["L7"]["d_out"]                  # 56.4


def S(lid, which="outer"):
    """south edge z of a level (outer edge, inner back line, or riser foot)"""
    return LV[lid][which][3]


# key lines on the south face
Z_L4_EDGE = S("L4")                     # 243.2: the shelf edge
Z_GATE_S = Z_L4_EDGE - PROM             # 229.2: the Gate's south gable (back of the Gate Walk)
Z_GATE_N = Z_GATE_S - 40.0              # 189.2
Z_L4_BACK = S("L4", "inner")            # 175.2: back line of the boutique promenade
Z_L6_BACK = S("L6", "inner")            # 63.2:  back line of the L6 promenade = lift court back wall
Z_SUMMIT_S = S("L7")                    # 29.4
Z_TEMPLE_S = Z_SUMMIT_S - 30.0          # -0.6
X_E7 = SUMMIT_HALF - 8.0                # 48.4: back wall of the summit lift court (east face)

# ---------------------------------------------------------------------------------------------
# voids: open air cut out of the stepped mass (for y in (y0, y1]); bridges close them where a
# promenade crosses. kind band = the stair band's own zone (ledges end at its alfarda walls).
# ---------------------------------------------------------------------------------------------
VOIDS = [
    dict(id="BAND", kind="band", x0=-BAND_OUT, x1=BAND_OUT, z0=ZC, z1=1e4, y0=LY["L2"], y1=LY["L7"]),
    dict(id="WELL_W", kind="well", x0=-WELL[1], x1=-WELL[0], z0=Z_GATE_S, z1=1e4, y0=LY["L2"], y1=LY["L4"]),
    dict(id="WELL_E", kind="well", x0=WELL[0], x1=WELL[1], z0=Z_GATE_S, z1=1e4, y0=LY["L2"], y1=LY["L4"]),
    dict(id="COURT_W", kind="court", x0=-WELL[1], x1=-WELL[0], z0=Z_L6_BACK, z1=1e4, y0=LY["L4"], y1=LY["L6"]),
    dict(id="COURT_E", kind="court", x0=WELL[0], x1=WELL[1], z0=Z_L6_BACK, z1=1e4, y0=LY["L4"], y1=LY["L6"]),
    dict(id="COURT_E7", kind="court", x0=X_E7, x1=1e4, z0=-5.0, z1=25.0, y0=LY["L6"], y1=LY["L7"]),
    dict(id="RAIL_CUT", kind="rail", x0=-158.0, x1=-142.0, z0=150.0, z1=1e4, y0=LY["L4"], y1=262.0),
]


def in_void(x, z, y, kinds=None):
    for v in VOIDS:
        if kinds and v["kind"] not in kinds:
            continue
        if v["x0"] <= x <= v["x1"] and v["z0"] <= z <= v["z1"] and v["y0"] < y <= v["y1"]:
            return v["id"]
    return None


# ---------------------------------------------------------------------------------------------
# ring sampling: ledges are rings broken by the voids into segments
# ---------------------------------------------------------------------------------------------
def ring_points(rect, step=1.0):
    """(s, x, z, face) samples along the centreline of a ring, starting on the S face at x 0
    going east (S -> E -> N -> W -> S)."""
    x0, x1, z0, z1 = rect
    legs = [((0.0, z1), (x1, z1), "S"), ((x1, z1), (x1, z0), "E"), ((x1, z0), (x0, z0), "N"),
            ((x0, z0), (x0, z1), "W"), ((x0, z1), (0.0, z1), "S")]
    out = []
    s = 0.0
    for (a, b, f) in legs:
        L = math.dist(a, b)
        n = max(1, int(round(L / step)))
        for i in range(n):
            t = i / n
            out.append((s + t * L, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, f))
        s += L
    return out, s


def centreline(L):
    x0, x1, z0, z1 = L["outer"]
    k = L["depth"] / 2.0
    return (x0 + k, x1 - k, z0 + k, z1 - k)


def ledge_segments(L):
    pts, per = ring_points(centreline(L))
    cut = [in_void(x, z, L["y"]) is not None for (_, x, z, _) in pts]
    n = len(pts)
    if not any(cut):
        return [dict(i0=0, i1=n - 1, length=per, closed=True, pts=pts)], pts
    # rotate so we start on a cut sample
    k0 = cut.index(True)
    order = list(range(k0, n)) + list(range(0, k0))
    segs = []
    cur = []
    for i in order:
        if cut[i]:
            if cur:
                segs.append(cur)
                cur = []
        else:
            cur.append(i)
    if cur:
        segs.append(cur)
    out = []
    for sg in segs:
        out.append(dict(idx=sg, length=len(sg) * per / n, closed=False, pts=pts))
    return out, pts


# ---------------------------------------------------------------------------------------------
# the model
# ---------------------------------------------------------------------------------------------
def _band_rows():
    """the scissor rows of the stair band: per gap n + 1 rows; row j climbs one ledge rise across
    the 60 m band (odd rows east, even rows west), its high end opens onto ledge j."""
    rows = []
    for g, (lo, hi, n) in enumerate(GAPS):
        h = (LY[hi] - LY[lo]) / (n + 1)
        nf = int(math.ceil(h / FLIGHT_MAX - 1e-9))
        riser = h / (nf * RISERS)
        slope = math.degrees(math.atan(riser / TREAD_STEP))
        run = RISERS * TREAD_STEP
        mid = 3.0 if nf >= 6 else 3.5
        ends = (2 * BAND_HALF - nf * run - (nf - 1) * mid) / 2.0
        lo_lv = LV[lo]
        prev_back = S(lo, "inner")                  # riser foot of row 1
        for j in range(1, n + 2):
            if j <= n:
                ledge = LV["G%d.%d" % (g + 1, j)]
                zs, zn = prev_back, S(ledge["id"], "inner")
                prev_back = zn
                opens = ledge["id"]
            else:
                zs, zn = prev_back, S(hi) - 6.0
                opens = hi
            east = (j % 2 == 1)
            rows.append(dict(gap=g + 1, j=j, z_s=zs, z_n=zn, depth=zs - zn, y_lo=LY[lo] + (j - 1) * h,
                             y_hi=LY[lo] + j * h, climbs="east" if east else "west", flights=nf, riser=riser,
                             tread=TREAD_STEP, run=run, slope=slope, landing=mid, ends=ends,
                             flight_width=zs - zn - 0.6, opens_onto=opens,
                             opening_x=(BAND_OUT + 3.0) if east else -(BAND_OUT + 3.0)))
        rows.append(dict(gap=g + 1, j="X", crossing=hi, z_s=S(hi) - 6.0, z_n=S(hi) - 14.0, y=LY[hi]))
    return rows


def _stairhouse_positions(g, n):
    """plan positions of the residents' stair houses of one gap: corners, then every <= 130 m"""
    L1 = LV["G%d.1" % (g + 1)]
    x0, x1, z0, z1 = centreline(L1)
    pos = [("S", -1e4), ("S", 1e4), ("N", -1e4), ("N", 1e4)]
    for face, a, b in (("E", z0, z1), ("W", z0, z1), ("N", x0, x1)):
        k = int(math.ceil((b - a) / 130.0))
        for i in range(1, k):
            lat = a + (b - a) * i / k
            if face == "N" and abs(lat) < 20:
                lat = 40.0 if lat >= 0 else -40.0
            pos.append((face, lat))
    # south face: between band and wells/courts, and the outer runs
    if g <= 3:
        pos += [("S", -54.0), ("S", 54.0)]
        edge = WELL[1]
        k = int(math.ceil((x1 - edge) / 130.0))
        for i in range(k):
            lat = edge + 19.0 + i * 130.0
            if lat < x1 - 20:
                pos += [("S", lat), ("S", -lat)]
    return pos


def _point_on_ring(rect, face, lat):
    x0, x1, z0, z1 = rect
    if face in ("S", "N"):
        x = min(max(lat, x0 + 4.0), x1 - 4.0)
        return (x, z1 if face == "S" else z0)
    z = min(max(lat, z0 + 4.0), z1 - 4.0)
    return (x1 if face == "E" else x0, z)


def _segment_of(L, segs, pts, p):
    """index of the ledge segment containing the ring sample nearest to plan point p (or None)"""
    best, bi = 1e18, None
    for i, (_, x, z, _) in enumerate(pts):
        dd = (x - p[0]) ** 2 + (z - p[1]) ** 2
        if dd < best:
            best, bi = dd, i
    if best > 36.0:
        return None
    for k, sg in enumerate(segs):
        if sg["closed"] or bi in sg["idx"]:
            return k
    return None


def _shop_runs():
    """shopfront runs on the promenade back lines (inside the 4 m arcade): (floor, p0, p1, kind).
    Clusters of 3-4 shops of 9-12 m with garden or house-door runs between them."""
    plan = {
        "L2": {"S": ["florist", "newsstand", "tobacconist", "bank", "grocer", "florist", "post office", "fishmonger",
                     "butcher", "hardware"],
               "E": ["grocer", "cafe", "chemist"], "W": ["grocer", "cafe", "dry cleaner"]},
        "L3": {"S": ["baker", "grocer", "cafe", "cheesemonger", "deli", "baker", "cafe", "chemist", "hairdresser",
                     "greengrocer", "stationer", "florist"],
               "E": ["grocer", "baker", "cafe", "shoe repair"], "W": ["chemist", "baker", "cafe", "grocer"],
               "N": ["school", "clinic"]},
        "L4": {"S": ["tailor", "hatter", "jeweller", "cafe", "records", "gallery", "cinema", "cafe", "perfumer",
                     "glover", "bookshop", "watchmaker", "cafe", "shoe shop", "travel agent", "photographer"],
               "E": ["bookshop", "cafe", "florist", "tailor"], "W": ["cafe", "jeweller", "stationer", "bakery cafe"],
               "N": ["kindergarten", "grocer"]},
        "L5": {"S": ["wine merchant", "bookshop", "doctor", "cafe", "bathhouse", "florist", "dentist", "music school",
                     "tea room", "chemist"],
               "E": ["wine merchant", "cafe", "hairdresser"], "W": ["bookshop", "cafe", "grocer"]},
        "L6": {"S": ["grocer", "cafe", "florist", "chemist"], "E": ["cafe"], "W": ["cafe"]},
    }
    unit = {"cinema": 24.0, "bathhouse": 40.0, "school": 30.0, "clinic": 24.0, "kindergarten": 20.0, "bank": 14.0,
            "post office": 14.0}
    runs = []
    for fid, faces in plan.items():
        L = LV[fid]
        x0, x1, z0, z1 = L["inner"]
        for face, kinds in faces.items():
            if face in ("S", "N"):
                a, b = x0 + 12.0, x1 - 12.0
                zz = z1 if face == "S" else z0
            else:
                a, b = z0 + 12.0, z1 - 12.0
                xx = x1 if face == "E" else x0
            # walk the face in clusters from the axis outwards (S/N) or from the south (E/W)
            if face in ("S", "N"):
                starts = [BAND_OUT + 6.0, -(BAND_OUT + 6.0)]
            else:
                starts = [b]
            k = 0
            for st in starts:
                sgn = 1.0 if (face in ("S", "N") and st > 0) else -1.0
                p = st
                cl = 0
                while k < len(kinds) and a <= p <= b:
                    kind = kinds[k]
                    w = unit.get(kind, 10.0 + 2.0 * ((k * 7) % 3) / 2.0)
                    q = p + sgn * w
                    if not (a <= q <= b):
                        break
                    # skip voids (wells, courts, the Gate's wings on the shelf front are not shops)
                    if face in ("S", "N"):
                        mid = (p + q) / 2.0
                        if in_void(mid, zz - 1.0, L["y"] - 0.5, ("well", "court")) or \
                                in_void(mid, zz + 1.0, L["y"] + 0.5, ("well", "court")):
                            p = q + sgn * 8.0
                            continue
                        P0, P1 = (p, zz), (q, zz)
                    else:
                        P0, P1 = (xx, p), (xx, q)
                    runs.append(dict(floor=fid, face=face, p0=P0, p1=P1, kind=kind, width=abs(q - p)))
                    k += 1
                    cl += 1
                    p = q
                    if cl % 4 == 0:
                        p += sgn * 26.0           # a garden run between clusters
                if face not in ("S", "N"):
                    break
                if k >= len(kinds):
                    break
                if face in ("S", "N") and st > 0:
                    # alternate sides: east half takes the even kinds, west half the rest
                    continue
    return runs


def _gardens():
    G = []
    # planter edges of the promenades (4 m) and ledges (1.2 m): rings on the outer edge
    for L in LEVELS:
        if L["kind"] == "summit":
            continue
        w = 4.0 if L["kind"] == "promenade" else LEDGE_PLANTER
        x0, x1, z0, z1 = L["outer"]
        kind = "planter edge" if L["kind"] == "promenade" else "ledge planter"
        for r in ((x0, x1, z1 - w, z1), (x0, x1, z0, z0 + w), (x0, x0 + w, z0 + w, z1 - w),
                  (x1 - w, x1, z0 + w, z1 - w)):
            G.append(dict(floor=L["id"], rect=r, kind=kind))
        if L["kind"] == "ledge":
            # private garden plots in front of each house: 2 m of the 6 m walk is beds
            per = 2 * (x1 - x0 + z1 - z0)
            G.append(dict(floor=L["id"], rect=None, area=per * 2.0 * 0.85, kind="private plots"))
    # the shelf gardens either side of the Gate (between the Gate Walk and the boutique promenade)
    zs, zn = Z_GATE_S, Z_GATE_N
    for sgn in (-1, 1):
        xs = sorted((sgn * 75.0, sgn * 216.2))
        G.append(dict(floor="L4", rect=(xs[0] + (8 if sgn > 0 else 0), xs[1] - (8 if sgn < 0 else 0),
                                         zn + 4.0, zs - 4.0), kind="palm grove and lawn rooms"))
        G.append(dict(floor="L4", rect=(sgn * 95.0 - 10, sgn * 95.0 + 10, zn + 14.0, zs - 14.0), kind="basin"))
        G.append(dict(floor="L4", rect=(sgn * 150.0 - 16, sgn * 150.0 + 16, zn + 6.0, zn + 12.0), kind="pergola"))
    # inside the Gate
    G.append(dict(floor="GATE_FLOOR", rect=(-9.0, 9.0, 204.0, 214.0), kind="basin"))
    G.append(dict(floor="GATE_FLOOR", rect=(-22.0, -7.0, Z_GATE_N + 4.0, Z_GATE_S - 4.0), kind="palm beds"))
    G.append(dict(floor="GATE_FLOOR", rect=(7.0, 22.0, Z_GATE_N + 4.0, Z_GATE_S - 4.0), kind="palm beds"))
    G.append(dict(floor="GATE_FLOOR", rect=(-75.0, -40.0, Z_GATE_N + 3.0, Z_GATE_S - 3.0), kind="fern banks"))
    G.append(dict(floor="GATE_FLOOR", rect=(40.0, 75.0, Z_GATE_N + 3.0, Z_GATE_S - 3.0), kind="orchid and fern house"))
    # lift courts: palm groves round a basin
    for sgn, cid in ((-1, "COURT_W"), (1, "COURT_E")):
        xs = sorted((sgn * WELL[0], sgn * WELL[1]))
        G.append(dict(floor=cid, rect=(xs[0] + 6, xs[1] - 6, Z_L6_BACK + 14, Z_L4_BACK - 8), kind="palm grove"))
        G.append(dict(floor=cid, rect=(xs[0] + 9, xs[1] - 9, 112.0, 126.0), kind="basin"))
    # L6: the residents' lawn and pergola (west and north), L5 garden lanes beds
    L6 = LV["L6"]
    x0, x1, z0, z1 = L6["outer"]
    G.append(dict(floor="L6", rect=(x0 + 4, x0 + 14, z0 + 20, z1 - 20), kind="residents' lawn"))
    G.append(dict(floor="L6", rect=(x0 + 20, x1 - 20, z0 + 4, z0 + 14), kind="residents' lawn"))
    G.append(dict(floor="L6", rect=(x0 + 4, x0 + 14, -60.0, 0.0), kind="pergola"))
    L5 = LV["L5"]
    x0, x1, z0, z1 = L5["outer"]
    G.append(dict(floor="L5", rect=(x0 + 4, x0 + 10, z0 + 20, z1 - 20), kind="garden lane beds"))
    G.append(dict(floor="L5", rect=(x1 - 10, x1 - 4, z0 + 20, z1 - 20), kind="garden lane beds"))
    # summit: the fan-palm lawn round the temple
    a = SUMMIT_HALF
    G.append(dict(floor="L7", rect=(-a + 3, -40.0, ZC - a + 3, Z_SUMMIT_S - 3), kind="fan-palm lawn"))
    G.append(dict(floor="L7", rect=(40.0, X_E7 - 1, ZC - a + 3, -8.0), kind="fan-palm lawn"))
    G.append(dict(floor="L7", rect=(-40.0, 40.0, ZC - a + 3, -55.0), kind="fan-palm lawn"))
    G.append(dict(floor="L7", rect=(-30.0, -14.0, 6.0, 22.0), kind="beds"))
    G.append(dict(floor="L7", rect=(14.0, 30.0, 6.0, 22.0), kind="beds"))
    # forecourt
    G.append(dict(floor="L2", rect=(-58.0, -36.0, APRON[2] + 4, APRON[3] - 4), kind="beds"))
    G.append(dict(floor="L2", rect=(36.0, 58.0, APRON[2] + 4, APRON[3] - 4), kind="beds"))
    G.append(dict(floor="L2", rect=(-12.0, 12.0, APRON[2] + 8, APRON[3] - 6), kind="basin"))
    for sgn in (-1, 1):
        xs = sorted((sgn * WELL[0], sgn * WELL[1]))
        G.append(dict(floor="L2", rect=(xs[0] + 5, xs[1] - 5, Z_GATE_S + 10, S("L2", "inner") - 10),
                      kind="fern gully (well floor)"))
    return G


def _area(g):
    if g.get("rect") is None:
        return g["area"]
    x0, x1, z0, z1 = g["rect"]
    return max(0.0, x1 - x0) * max(0.0, z1 - z0)


def _palms(gardens):
    dens = {"planter edge": 15.0, "ledge planter": 30.0}          # one palm per this many m of edge
    per_area = {"palm grove and lawn rooms": 110.0, "palm grove": 90.0, "palm beds": 45.0, "fan-palm lawn": 140.0,
                "residents' lawn": 300.0, "garden lane beds": 60.0, "beds": 120.0, "fern gully (well floor)": 400.0,
                "orchid and fern house": 200.0, "fern banks": 250.0}
    n = 0.0
    for g in gardens:
        if g["kind"] in dens:
            x0, x1, z0, z1 = g["rect"]
            n += max(x1 - x0, z1 - z0) / dens[g["kind"]]
        elif g["kind"] in per_area:
            n += _area(g) / per_area[g["kind"]]
    return int(round(n))


def _floors_rects():
    """walkable rects per public floor id (for stop checks and drawings)"""
    F = {}
    for L in LEVELS:
        if L["kind"] in ("promenade", "summit"):
            x0, x1, z0, z1 = L["outer"]
            if L["inner"] is None:
                F[L["id"]] = [L["outer"]]
            else:
                ix0, ix1, iz0, iz1 = L["inner"]
                iz1a = iz1 + 0.0
                F[L["id"]] = [(x0, x1, iz1a, z1), (x0, x1, z0, iz0), (x0, ix0, iz0, iz1a), (ix1, x1, iz0, iz1a)]
    F["L2"] = F["L2"] + [APRON] + [(-WELL[1], -WELL[0], Z_GATE_S, S("L2", "inner")),
                                 (WELL[0], WELL[1], Z_GATE_S, S("L2", "inner"))]
    F["COURT_W"] = [(-WELL[1], -WELL[0], Z_L6_BACK, Z_L4_BACK)]
    F["COURT_E"] = [(WELL[0], WELL[1], Z_L6_BACK, Z_L4_BACK)]
    F["COURT_E7"] = [(X_E7, HALF - LV["L6"]["d_out"], -5.0, 25.0)]
    F["GATE_FLOOR"] = [(GATE["x0"], GATE["x1"], Z_GATE_N, Z_GATE_S)]
    F["GATE_GALLERY"] = [(-22.0, -16.0, Z_GATE_N, Z_GATE_S - 8.0), (16.0, 22.0, Z_GATE_N, Z_GATE_S - 8.0),
                         (-22.0, 22.0, Z_GATE_N, Z_GATE_N + 6.0)]
    F["CITY_BRIDGE"] = [(118.0, 142.0, Z_L4_EDGE, 410.0)]
    F["HALT"] = [(-160.0, -140.0, 55.0, 175.0)]
    F["VAULT_MARKET"] = [(-200.0, 200.0, 327.0, 347.0)]
    F["TEMPLE_CLUB"] = [(-33.0, 33.0, -48.6, -2.6)]
    F["TEMPLE_ROOF"] = [(-34.0, 34.0, -49.6, -1.6)]
    F["BERTH_W"] = [(-216.2, -186.0, Z_GATE_N + 4, Z_GATE_S - 4)]
    F["BERTH_E"] = [(186.0, 216.2, Z_GATE_N + 4, Z_GATE_S - 4)]
    return F


def _in_rects(rects, x, z, tol=1e-6):
    return any(r[0] - tol <= x <= r[1] + tol and r[2] - tol <= z <= r[3] + tol for r in rects)


def _lifts():
    def spec(lid, at, normal, stops, face, note, ramp=6.0):
        dist = abs(stops[1][1] - stops[0][1])
        v = 10.0
        t = dist / v + ramp if dist >= v * ramp else ramp
        return dict(id=lid, at=at, normal=normal, slot=(3.4, 2.8), cab=(2.6, 3.1, 2.3), speed=v, ramp=ramp,
                    stops=[dict(floor=f, y=y, name=nm) for (f, y, nm) in stops], travel_s=round(t, 1),
                    face=face, camera=dict(out=26.0, side=9.0, rise=0.8, lag=0.8), note=note)
    L = []
    for sgn, side in ((-1, "W"), (1, "E")):
        x = sgn * (WELL[0] + WELL[1]) / 2.0
        L.append(spec("WELL_" + side, (x, Z_GATE_S), (0, 0, 1),
                      [("L2", LY["L2"], "FORECOURT"), ("L4", LY["L4"], "GATE WALK")],
                      dict(plane="z", at=Z_GATE_S, span=(sgn * WELL[0], sgn * WELL[1]), y=(LY["L2"], LY["L4"])),
                      "two-stop express in the back wall of the lift well beside the band; the top stop is the "
                      "Gate Walk bridging the well"))
        L.append(spec("COURT_" + side, (x, Z_L6_BACK), (0, 0, 1),
                      [("COURT_" + side, LY["L4"], "LIFT GARDEN"), ("L6", LY["L6"], "L6 TERRACE")],
                      dict(plane="z", at=Z_L6_BACK, span=(sgn * WELL[0], sgn * WELL[1]), y=(LY["L4"], LY["L6"])),
                      "two-stop express in the back wall of the lift court (a 30 m slot cut into the face, its "
                      "top closed by the L6 terrace bridge)"))
    L.append(spec("SUMMIT", (X_E7, 10.0), (1, 0, 0),
                  [("COURT_E7", LY["L6"], "L6 EAST"), ("L7", LY["L7"], "TEMPLE TERRACE")],
                  dict(plane="x", at=X_E7, span=(-5.0, 25.0), y=(LY["L6"], LY["L7"])),
                  "two-stop express in the summit court on the east face (hidden from the city); the summit's "
                  "edge strip bridges the court's top", ramp=3.0))
    return L


def build_model():
    rows = _band_rows()
    lifts = _lifts()
    floors_rects = _floors_rects()
    # ---- tiers (every solid) -----------------------------------------------------------------
    tiers = []
    p = LV["L2"]["outer"]
    pb = (p[0] - 230 * PLINTH_BATTER, p[1] + 230 * PLINTH_BATTER, p[2] - 230 * PLINTH_BATTER,
          p[3] + 230 * PLINTH_BATTER)
    tiers.append(dict(id="PLINTH", kind="plinth", bottom=pb, top=p, y0=PLINTH_FOOT, y1=LY["L2"],
                      use="battered plinth into the haze; on the south face the Vaults: three storeys of 24 m arches"))
    tiers.append(dict(id="APRON", kind="plinth", bottom=APRON, top=APRON, y0=PLINTH_FOOT, y1=LY["L2"],
                      use="forecourt apron on the axis"))
    prev = LV["L2"]
    for L in LEVELS[1:]:
        tiers.append(dict(id="T_" + L["id"], kind="main" if L["kind"] != "ledge" else "ledge",
                          bottom=L["foot"], top=L["outer"], y0=prev["y"], y1=L["y"],
                          use=("riser with a shop arcade and flats over it" if L["kind"] != "ledge" else
                               "riser with garden houses; the tablero planter on its top edge")))
        prev = L
    tiers.append(dict(id="TEMPLE", kind="temple", bottom=(-35.0, 35.0, -50.6, Z_TEMPLE_S),
                      top=(-35.0, 35.0, -50.6, Z_TEMPLE_S), y0=LY["L7"], y1=LY["L7"] + 44.0,
                      use="residents' club; observatory bar on the roof behind a solid 1.2 m parapet"))
    tiers.append(dict(id="GATE", kind="palm house", bottom=(GATE["x0"], GATE["x1"], Z_GATE_N, Z_GATE_S),
                      top=None, y0=LY["L4"], y1=LY["L4"] + 40.0, use="THE GLASS GATE"))
    for r in rows:
        if r["j"] == "X":
            continue
    tiers.append(dict(id="BAND", kind="stairband", bottom=(-BAND_OUT, BAND_OUT, Z_SUMMIT_S - 6, S("L2", "inner")),
                      top=None, y0=LY["L2"], y1=LY["L7"], use="the Great Stair band: 60 m clear, 4 m alfarda walls"))
    # ---- floors --------------------------------------------------------------------------------
    floors = []
    named = {"L2": "the forecourt ring and the forecourt apron; lift-well floors (fern gullies)",
             "L3": "THE MARKET TERRACE (south) and the everyday promenade",
             "L4": "THE GATE WALK, the shelf gardens and THE BOUTIQUE PROMENADE",
             "L5": "the garden lanes (wine, books, doctor, the bathhouse)",
             "L6": "the residents' terrace: lawn, pergola, corner shops",
             "L7": "the temple terrace and the fan-palm lawn"}
    for L in LEVELS:
        if L["kind"] in ("promenade", "summit"):
            dep = L["depth"] + (ARCADE if L["kind"] == "promenade" else 0.0)
            floors.append(dict(id=L["id"], y=L["y"], kind=L["kind"], rects=floors_rects[L["id"]], use=named[L["id"]],
                               depth=dep, clear=(dep - 4.0) if L["kind"] == "promenade" else None,
                               shelf_depth=(PROM + SHELF + ARCADE) if L["id"] == "L4" else None))
    extra = [("COURT_W", LY["L4"], "court", "lift garden of the west lift court", 30.0, 30.0),
             ("COURT_E", LY["L4"], "court", "lift garden of the east lift court", 30.0, 30.0),
             ("COURT_E7", LY["L6"], "court", "summit lift court (east face)", 30.0, 30.0),
             ("GATE_FLOOR", LY["L4"], "hall", "THE GLASS GATE palm floor: beds, basin, cafe, fern house", 40.0, 12.0),
             ("GATE_GALLERY", LY["L4"] + 10.0, "gallery", "the canopy walk inside the central pavilion", 6.0, 6.0),
             ("CITY_BRIDGE", LY["L4"], "bridge", "the L4 bridge from F1", 24.0, 20.0),
             ("HALT", 262.0, "platform", "NORTH HILL halt (high line)", 20.0, 10.0),
             ("VAULT_MARKET", LY["L2"] - 24.0, "arcade", "THE VAULT MARKET in the top vault storey", 20.0, 16.0),
             ("TEMPLE_CLUB", LY["L7"], "hall", "the residents' club in the temple", 46.0, 20.0),
             ("TEMPLE_ROOF", LY["L7"] + 44.0, "roof", "the observatory bar behind the solid parapet", 48.0, 20.0),
             ("BERTH_W", LY["L4"], "berth", "west speeder berth on the shelf", 30.0, 30.0),
             ("BERTH_E", LY["L4"], "berth", "east speeder berth on the shelf", 30.0, 30.0)]
    for fid, y, kind, use, depth, clear in extra:
        floors.append(dict(id=fid, y=y, kind=kind, rects=floors_rects[fid], use=use, depth=depth, clear=clear))
    # ledge segments
    seg_index = {}
    for L in LEVELS:
        if L["kind"] != "ledge":
            continue
        segs, pts = ledge_segments(L)
        seg_index[L["id"]] = (segs, pts)
        for k, sg in enumerate(segs):
            if sg["closed"]:
                ends = None
            else:
                a, b = pts[sg["idx"][0]], pts[sg["idx"][-1]]
                ends = ((round(a[1], 1), round(a[2], 1)), (round(b[1], 1), round(b[2], 1)))
            floors.append(dict(id="%s.s%d" % (L["id"], k), y=round(L["y"], 2), kind="ledge", ledge=L["id"],
                               length=round(sg["length"], 1), ends=ends, depth=TREAD, clear=TREAD - LEDGE_PLANTER,
                               use="garden ledge: house doors, private plots, the tablero planter"))
    # ---- stairs -------------------------------------------------------------------------------
    stairs = []
    for g, (lo, hi, n) in enumerate(GAPS):
        grows = [r for r in rows if r["gap"] == g + 1 and r["j"] != "X"]
        r0 = grows[0]
        stairs.append(dict(id="BAND.G%d" % (g + 1), kind="main", frm=lo, to=hi, where="south face, x -30..30",
                           width=60.0, flight_width=min(r["flight_width"] for r in grows), rows=len(grows),
                           flights=sum(r["flights"] for r in grows), rise_per_flight=round(r0["riser"] * RISERS, 3),
                           risers=RISERS, slope=round(max(r["slope"] for r in grows), 1),
                           row_detail=grows))
    stairs.append(dict(id="GATE.TWIN", kind="main", frm="GATE_FLOOR", to="GATE_GALLERY",
                       where="inside the central pavilion, x +-19, climbing north along the side walls",
                       width=6.0, flights=8, rise_per_flight=2.5, risers=16, slope=round(math.degrees(math.atan(
                           2.5 / 16 / 0.32)), 1), rows=2))
    stairs.append(dict(id="HALT.STAIR", kind="secondary", frm="HALT", to="L4", where="stair hall x -130, z 176..190",
                       width=8.0, flights=7, rise_per_flight=round(18.0 / 7, 3), risers=16,
                       slope=round(math.degrees(math.atan(18.0 / 7 / 16 / 0.30)), 1), rows=1))
    for sgn in (-1, 1):
        stairs.append(dict(id="VAULT.%s" % ("W" if sgn < 0 else "E"), kind="secondary", frm="VAULT_MARKET", to="L2",
                           where="stair hall x %d, z 330..346" % (sgn * 140), width=6.0, flights=9,
                           rise_per_flight=round(24.0 / 9, 3), risers=17,
                           slope=round(math.degrees(math.atan(24.0 / 9 / 17 / 0.30)), 1), rows=1))
    stairs.append(dict(id="TEMPLE.STAIR", kind="secondary", frm="TEMPLE_CLUB", to="TEMPLE_ROOF",
                       where="inside the temple, west end", width=4.0, flights=16, rise_per_flight=2.75, risers=17,
                       slope=round(math.degrees(math.atan(2.75 / 17 / 0.30)), 1), rows=1))
    stairs.append(dict(id="TEMPLE.DOOR", kind="walk", frm="L7", to="TEMPLE_CLUB", where="the bronze door",
                       width=6.0, flights=0, rise_per_flight=0, risers=0, slope=0, rows=0))
    # residents' stair houses
    houses = []
    for g, (lo, hi, n) in enumerate(GAPS):
        h = (LY[hi] - LY[lo]) / (n + 1)
        nf = int(math.ceil(h / 2.85 - 1e-9))
        riser = h / (nf * RISERS)
        slope = math.degrees(math.atan(riser / 0.30))
        for (face, lat) in _stairhouse_positions(g, n):
            serves = []
            for j in range(1, n + 1):
                L = LV["G%d.%d" % (g + 1, j)]
                segs, pts = seg_index[L["id"]]
                pnt = _point_on_ring(centreline(L), face, lat)
                if in_void(pnt[0], pnt[1], L["y"]):
                    continue
                k = _segment_of(L, segs, pts, pnt)
                if k is not None:
                    serves.append("%s.s%d" % (L["id"], k))
            p0 = _point_on_ring(centreline(LV["G%d.1" % (g + 1)]), face, lat)
            hid = "SH.G%d.%s%+d" % (g + 1, face, int(max(-9999, min(9999, lat))))
            houses.append(hid)
            stairs.append(dict(id=hid, kind="secondary", frm=lo, to=hi, where="stair house at %s face, (%.0f, %.0f)"
                               % (face, p0[0], p0[1]), width=4.0, flights=nf * (n + 1),
                               rise_per_flight=round(riser * RISERS, 3), risers=RISERS, slope=round(slope, 1),
                               rows=n + 1, serves=serves, at=p0))
    # ---- lifts, bridges, rail, berths -----------------------------------------------------------
    bridges = [dict(id="CITY_BRIDGE", y=LY["L4"], rect=(118.0, 142.0, Z_L4_EDGE, 410.0), width=24.0,
                    length=round(410.0 - Z_L4_EDGE, 1), joins=("L4", "grid lot F1 north face (world d 465)"),
                    note="the Gardens' own L4 bridge across the d 465..495 canyon and down the plinth; railed both "
                         "sides, planter bays every 24 m, lamp standards")]
    for sgn, s in ((-1, "W"), (1, "E")):
        xs = (sgn * WELL[0], sgn * WELL[1])
        bridges.append(dict(id="B_L3_" + s, y=LY["L3"], rect=(min(xs), max(xs), S("L3", "inner"), S("L3")),
                            width=PROM, length=30.0, joins=("L3", "L3"), note="the L3 promenade across the lift well"))
        bridges.append(dict(id="B_L4_" + s, y=LY["L4"], rect=(min(xs), max(xs), Z_GATE_S, Z_L4_EDGE),
                            width=PROM, length=30.0, joins=("L4", "L4"),
                            note="the Gate Walk across the lift well; top stop of lift WELL_" + s))
        bridges.append(dict(id="B_L5_" + s, y=LY["L5"], rect=(min(xs), max(xs), S("L5", "inner"), S("L5")),
                            width=PROM, length=30.0, joins=("L5", "L5"), note="the L5 promenade across the lift court"))
        bridges.append(dict(id="B_L6_" + s, y=LY["L6"], rect=(min(xs), max(xs), Z_L6_BACK, S("L6")),
                            width=PROM, length=30.0, joins=("L6", "L6"),
                            note="the L6 terrace across the lift court; top stop of lift COURT_" + s))
    bridges.append(dict(id="B_L7_E", y=LY["L7"], rect=(X_E7, SUMMIT_HALF, -5.0, 25.0), width=8.0, length=30.0,
                        joins=("L7", "L7"), note="the summit's edge strip over the summit lift court"))
    rail = dict(kind="high line", y=262.0,
                polyline=[(0.0, 262.0, 700.0), (0.0, 262.0, 450.0), (-30.0, 262.0, 415.0), (-100.0, 262.0, 372.0),
                          (-140.0, 262.0, 345.0), (-150.0, 262.0, 318.0), (-150.0, 262.0, Z_L4_BACK)],
                portal=(-150.0, 262.0, Z_L4_BACK - 1.0),
                halt=dict(id="NORTH HILL", platform=(-160.0, -140.0, 55.0, 175.0), y=262.0, length=120.0,
                          stair_down_to="L4 boutique promenade at x -130 (18 m, 7 flights)"),
                note="Line 2 (high, y 262 = L4 + 18) comes up the E|F canyon on x 0 (world x 150), swings west over "
                     "the forecourt and climbs the face on piers at x -150, crosses the shelf 18 m up and enters the "
                     "face through a portal in the riser behind the boutique promenade; ledge G3.1 is cut for it.",
                low_line=dict(optional=True, y=LY["L2"] - 24.0, platform=(-100.0, 100.0, 352.0, 366.0),
                              note="VAULT HALT, only if line 1 is extended: track E-W through the top vault storey "
                                   "under the forecourt, stairs 24 m up to the forecourt"))
    berths = [dict(id="BERTH_W", floor="BERTH_W", rect=floors_rects["BERTH_W"][0], y=LY["L4"],
                   note="the pilot sets down at the west end of the shelf and looks along it at the Gate"),
              dict(id="BERTH_E", floor="BERTH_E", rect=floors_rects["BERTH_E"][0], y=LY["L4"],
                   note="east end of the shelf, next to the city bridge landing")]
    # ---- the palm house -------------------------------------------------------------------------
    palm_house = dict(name="THE GLASS GATE", x0=GATE["x0"], x1=GATE["x1"], z0=Z_GATE_N, z1=Z_GATE_S, y0=LY["L4"],
                      central=dict(x0=-22.0, x1=22.0, axis="N-S", span=44.0, wall=18.0, vault_radius=22.0,
                                   crest=40.0, bays=6, rib_m=6.67),
                      wings=dict(x=(22.0, 75.0), axis="E-W", span=40.0, wall=10.0, vault_radius=20.0, crest=30.0,
                                 bays=8, rib_m=6.6),
                      doors=dict(south=(0.0, Z_GATE_S, 12.0), north=(0.0, Z_GATE_N, 12.0),
                                 wing_ends=((-75.0, 209.2), (75.0, 209.2))),
                      inside="palm floor at L4: axis path 12 m from the south door to the north door, a round basin "
                             "with a low fountain at the crossing, 36 tall palms (25-30 m) in the central beds, the "
                             "CAFE PALMIER in the west wing, the orchid and fern house in the east wing; twin "
                             "scissor stairs climb the central pavilion's side walls to the canopy walk at L4 + 10",
                      structure="steel ribs every 6.6 m (few, thin), broad glass panes, a solid concrete plinth "
                                "1.2 m high all round, the south gable a full semicircle of glass over a bronze door")
    temple = dict(name="THE TEMPLE", rect=(-35.0, 35.0, -50.6, Z_TEMPLE_S), y0=LY["L7"], y1=LY["L7"] + 44.0,
                  parapet=1.2, door=dict(w=6.0, h=20.0, recess=4.0, at=(0.0, LY["L7"], Z_TEMPLE_S)),
                  statue=dict(name="THE GARDENER", h=12.0, at=(0.0, LY["L7"], Z_TEMPLE_S - 2.0),
                              note="bronze, inside the door recess, under the lintel"),
                  clock=dict(d=8.0, at=(0.0, LY["L7"] + 30.0, Z_TEMPLE_S + 0.2)),
                  relief=dict(w=30.0, h=40.0, note="ONE fret composition framing the door, south face only"),
                  use="residents' club (ground), observatory bar on the roof, the summit forecourt for evening "
                      "promenades; the lit door is the end of the axis seen from the whole city")
    # ---- shops, homes, gardens ------------------------------------------------------------------
    shops = _shop_runs()
    gardens = _gardens()
    homes = []
    for f in floors:
        if f["kind"] == "ledge":
            Lid = f["ledge"]
            bays = int(f["length"] // 12.0)
            per_bay = 2
            homes.append(dict(where=f["id"], bays=bays, homes=bays * per_bay,
                              note="12 m bays: a garden flat on the ledge + a maisonette above (3 storeys per riser)"))
    for L in LEVELS:
        if L["kind"] == "promenade":
            x0, x1, z0, z1 = L["inner"]
            per = 2 * (x1 - x0 + z1 - z0)
            shopm = sum(s["width"] for s in shops if s["floor"] == L["id"])
            n = int(max(0.0, per - shopm) // 14.0) + int(shopm // 12.0)
            homes.append(dict(where=L["id"] + " riser", bays=None, homes=n,
                              note="flats over the arcade (one per 12 m of shops, one per 14 m elsewhere)"))
    # ---- signs, landmarks, cameras ----------------------------------------------------------------
    signs = [dict(text="THE GARDENS", where="bronze letters on the riser under the shelf edge, east of the city "
                                            "bridge landing, x 146..214, y 231..240, facing south",
                  letter_h=9.0, p0=(146.0, 231.0, Z_L4_EDGE + 0.6), p1=(214.0, 240.0, Z_L4_EDGE + 0.6)),
             dict(text="NORTH HILL", where="over the rail portal, x -158..-142, y 268", letter_h=2.6,
                  p0=(-158.0, 268.0, Z_L4_BACK), p1=(-142.0, 270.6, Z_L4_BACK)),
             dict(text="LUMEN", where="cinema marquee on the boutique promenade", letter_h=2.4,
                  p0=(70.0, 249.0, Z_L4_BACK), p1=(80.0, 251.4, Z_L4_BACK)),
             dict(text="BATHS", where="the bathhouse on L5 (south, east of the band)", letter_h=2.4,
                  p0=(100.0, 322.0, S("L5", "inner")), p1=(110.0, 324.4, S("L5", "inner")))]
    landmarks = [
        dict(key="A", name="THE FORECOURT", at=(0.0, LY["L2"], 360.0), floor="L2",
             note="the foot of the band; basin, beds, the whole climb ahead"),
        dict(key="B", name="THE VAULT MARKET", at=(0.0, LY["L2"] - 24.0, 337.0), floor="VAULT_MARKET",
             note="a market gallery behind the 24 m arches under the forecourt"),
        dict(key="C", name="THE MARKET TERRACE", at=(-160.0, LY["L3"], 296.0), floor="L3",
             note="awning stalls, bakers, two cafes with umbrellas (the reference's middle ground)"),
        dict(key="D", name="THE GATE WALK", at=(-110.0, LY["L4"], 236.0), floor="L4",
             note="the shelf's front promenade in front of the glass, over the lift wells"),
        dict(key="E", name="THE GLASS GATE", at=(0.0, LY["L4"], 209.2), floor="GATE_FLOOR",
             note="the palm house across the axis; the stair goes through it"),
        dict(key="F", name="THE BOUTIQUE PROMENADE", at=(110.0, LY["L4"], 182.0), floor="L4",
             note="tailor, hatter, jeweller, records, the LUMEN cinema"),
        dict(key="G", name="NORTH HILL HALT", at=(-150.0, 262.0, 120.0), floor="HALT",
             note="the high line's terminus inside the face"),
        dict(key="H", name="THE BATHHOUSE", at=(110.0, LY["L5"], 136.0), floor="L5",
             note="garden lanes of L5; wine, books, the doctor"),
        dict(key="I", name="THE RESIDENTS' LAWN", at=(LV["L6"]["outer"][0] + 9.0, LY["L6"], -30.0), floor="L6",
             note="lawn and pergola on the west L6 terrace"),
        dict(key="J", name="THE TEMPLE DOOR", at=(0.0, LY["L7"], 12.0), floor="L7",
             note="fret relief, the Gardener in the door, the clock, the city below"),
    ]
    cameras = {
        "hero": dict(pos=(-600.0, 285.0, 740.0), yaw_deg=34.0, f=1000.0, v0=440.0, backdrop_seed=1,
                     frame="the south and west faces in 3/4 from a balcony on an outer tower SSW of the site: the "
                           "band climbing the axis, the Gate glowing at the L4 waist, the temple and clock against "
                           "the red sky, the viaduct coming up the E|F canyon, foot in the haze, near slab left"),
        "place": dict(pos=(-128.0, 266.0, 268.0), yaw_deg=64.0, f=1000.0, v0=360.0,
                      frame="THE GLASS GATE in 3/4 from the speeder's approach 18 m off the shelf edge: the west "
                            "wing gable and the south gable glowing, the band arriving on the Gate Walk, cafe "
                            "umbrellas and awnings of the boutique promenade behind, the band climbing on to L5"),
    }
    model = dict(
        name="THE GREAT STAIR", key="stair",
        site=dict(option="A", world_centre=(SITE_X, SITE_D), front="south",
                  local="x = world x - 150, z = -(world d - 868)",
                  extent_world=dict(x=(SITE_X - HALF, SITE_X + HALF), d=(SITE_D - APRON[3], SITE_D + 347.0)),
                  note="north of the grid at the head of the E|F canyon; outer lots x -170..470, d 495..1215 cleared"),
        footprint=dict(plinth=LV["L2"]["outer"], apron=APRON, size=(640.0, 694.0),
                       height=dict(L2_to_summit=LY["L7"] - LY["L2"], temple_roof=LY["L7"] + 44.0,
                                   parapet_top=LY["L7"] + 45.2)),
        levels=LEVELS, tiers=tiers, voids=VOIDS, floors=floors, stairs=stairs, band_rows=rows, lifts=lifts,
        bridges=bridges, palm_house=palm_house, temple=temple, rail=rail, berths=berths, shops=shops, homes=homes,
        gardens=gardens, signs=signs, landmarks=landmarks, cameras=cameras, stairhouses=houses,
        constants=dict(PROM=PROM, ARCADE=ARCADE, TREAD=TREAD, BATTER=BATTER, SHELF=SHELF, HALF=HALF, ZC=ZC,
                       BAND=(BAND_HALF, BAND_OUT), WELL=WELL, SUMMIT_HALF=SUMMIT_HALF))
    return model


MODEL = build_model()


# ---------------------------------------------------------------------------------------------
# validation
# ---------------------------------------------------------------------------------------------
def _graph(M):
    E = defaultdict(set)

    def link(a, b, how):
        E[a].add((b, how))
        E[b].add((a, how))
    for st in M["stairs"]:
        if st["id"].startswith("BAND."):
            link(st["frm"], st["to"], st["id"])
            for r in st["row_detail"]:
                if r["opens_onto"].startswith("G"):
                    L = LV[r["opens_onto"]]
                    segs, pts = ledge_segments(L)
                    # the opening: on the ledge's south face just outside the band wall
                    p = (r["opening_x"], centreline(L)[3])
                    k = _segment_of(L, segs, pts, p)
                    if k is not None:
                        link(st["frm"], "%s.s%d" % (L["id"], k), st["id"])
        elif st["id"].startswith("SH."):
            link(st["frm"], st["to"], st["id"])
            for s in st["serves"]:
                link(st["frm"], s, st["id"])
        else:
            link(st["frm"], st["to"], st["id"])
    for lf in M["lifts"]:
        a, b = lf["stops"]
        link(a["floor"], b["floor"], "lift " + lf["id"])
    for b in M["bridges"]:
        if b["id"] == "CITY_BRIDGE":
            link("CITY_BRIDGE", "L4", "bridge")
    link("L4", "GATE_FLOOR", "gate doors")
    link("L4", "COURT_W", "walk")
    link("L4", "COURT_E", "walk")
    link("L6", "COURT_E7", "walk")
    link("L4", "BERTH_W", "walk")
    link("L4", "BERTH_E", "walk")
    return E


def _bfs(E, start):
    seen = {start: None}
    q = deque([start])
    while q:
        a = q.popleft()
        for b, how in E[a]:
            if b not in seen:
                seen[b] = a
                q.append(b)
    return seen


def _row_path(r):
    """walked length of one band row: from the low-end landing to the high-end landing, then the
    turn into the next row (flights along the slope)"""
    flights = r["flights"] * r["run"] / math.cos(math.radians(r["slope"]))
    return flights + (r["flights"] - 1) * r["landing"] + r["ends"] + r["depth"]


def validate(M=MODEL, verbose=True):
    pr = print if verbose else (lambda *a, **k: None)
    ok = True
    floors = {f["id"]: f for f in M["floors"]}
    E = _graph(M)
    arrival = "CITY_BRIDGE"
    seen = _bfs(E, arrival)
    public = [f["id"] for f in M["floors"]]
    missing = [f for f in public if f not in seen]
    pr("== THE GREAT STAIR: validate ==")
    pr("reachability from %s: %d of %d public floors" % (arrival, len(public) - len(missing), len(public)))
    if missing:
        ok = False
        pr("  UNREACHABLE:", ", ".join(missing))
    # flights
    bad = []
    nfl = 0
    for st in M["stairs"]:
        if st["kind"] == "walk":
            continue
        nfl += st["flights"]
        lim = 28.0 if st["kind"] == "main" else 30.0
        if st["slope"] > lim + 1e-9 or st["risers"] > 18 or st["rise_per_flight"] > 2.9 + 1e-9:
            bad.append((st["id"], st["slope"], st["risers"], st["rise_per_flight"]))
        if st["kind"] == "main" and st.get("row_detail"):
            for r in st["row_detail"]:
                if r["ends"] < 3.0 or r["flight_width"] < 6.0:
                    bad.append((st["id"] + ".row%s" % r["j"], "ends %.1f" % r["ends"], "width %.1f" % r["flight_width"]))
    pr("flights: %d in %d groups; main max slope %.1f deg; violations: %s" % (
        nfl, len(M["stairs"]), max(s["slope"] for s in M["stairs"] if s["kind"] == "main"), bad or "none"))
    ok &= not bad
    # lifts
    F = {f["id"]: (f.get("rects") or []) for f in M["floors"]}
    lift_bad = []
    for lf in M["lifts"]:
        if len(lf["stops"]) != 2:
            lift_bad.append((lf["id"], "not two-stop"))
        face = lf["face"]
        w = abs(face["span"][1] - face["span"][0])
        if w < 18.5:
            lift_bad.append((lf["id"], "face %.1f m < 18.5" % w))
        if lf["normal"][1] != 0:
            lift_bad.append((lf["id"], "face not vertical"))
        nx, _, nz = lf["normal"]
        ax, az = lf["at"]
        tx, tz = -nz, nx
        for stp in lf["stops"]:
            rects = F[stp["floor"]]
            pts = []
            for dd in (0.3, 2.0, 4.0, 5.5):
                for side in (-3.7, 0.0, 3.7):
                    pts.append((ax + nx * dd + tx * side, az + nz * dd + tz * side))
            # all floors at this stop's height count (bridges belong to their promenade)
            extra = [r for f in M["floors"] if abs(f["y"] - stp["y"]) < 0.5 for r in (f.get("rects") or [])]
            extra += [b["rect"] for b in M["bridges"] if abs(b["y"] - stp["y"]) < 0.5]
            if not all(_in_rects(rects + extra, x, z) for (x, z) in pts):
                lift_bad.append((lf["id"], "stop %s: no 5.5 m floor in front" % stp["name"]))
        # the slot is inside the face's flat span with 7.5 m either side
        lat = ax if face["plane"] == "z" else az
        lo, hi = sorted(face["span"])
        if not (lo + 9.2 <= lat <= hi - 9.2):
            lift_bad.append((lf["id"], "slot not 7.5 m clear of the face edges"))
    pr("lifts: %d, all two-stop expresses on vertical faces; problems: %s" % (len(M["lifts"]), lift_bad or "none"))
    ok &= not lift_bad
    # promenade depth
    shallow = [(f["id"], f["clear"]) for f in M["floors"] if f.get("clear") is not None and f["clear"] < 6.0]
    pr("promenades and walks >= 6 m clear: %s" % ("yes" if not shallow else shallow))
    ok &= not shallow
    # bare decks
    content = defaultdict(int)
    for g in M["gardens"]:
        content[g["floor"]] += 1
    for s in M["shops"]:
        content[s["floor"]] += 1
    for a, nb in E.items():
        content[a] += len(nb)
    for lm in M["landmarks"]:
        content[lm["floor"]] += 1
    for f in M["floors"]:
        if f["kind"] == "ledge":
            content[f["id"]] += 1          # house doors + private plots on every ledge by definition
    bare = [f["id"] for f in M["floors"] if not f.get("use") or content[f["id"]] == 0]
    pr("bare decks (no garden, shop, stair or named use): %s" % (bare or "none"))
    ok &= not bare
    # ---- counts ----
    nf = len(M["floors"])
    n_ledge = sum(1 for f in M["floors"] if f["kind"] == "ledge")
    pr("\n== counts ==")
    pr("floors (public walkable): %d  (%d promenades/summit, %d ledge segments on %d ledges, %d others)" % (
        nf, sum(1 for f in M["floors"] if f["kind"] in ("promenade", "summit")), n_ledge,
        sum(1 for L in LEVELS if L["kind"] == "ledge"), nf - n_ledge - 6))
    band_fl = sum(s["flights"] for s in M["stairs"] if s["id"].startswith("BAND."))
    sh = [s for s in M["stairs"] if s["id"].startswith("SH.")]
    pr("flights: %d total; the band %d (in %d rows); %d stair houses with %d flights; others %d" % (
        nfl, band_fl, sum(s["rows"] for s in M["stairs"] if s["id"].startswith("BAND.")), len(sh),
        sum(s["flights"] for s in sh), nfl - band_fl - sum(s["flights"] for s in sh)))
    pr("lifts: %d  (%s)" % (len(M["lifts"]), ", ".join("%s %s-%s %.1f s" % (l["id"], l["stops"][0]["name"],
                                                                          l["stops"][1]["name"], l["travel_s"])
                                                     for l in M["lifts"])))
    shop_m = sum(s["width"] for s in M["shops"])
    kinds = defaultdict(int)
    for s in M["shops"]:
        kinds[s["kind"]] += 1
    pr("shopfront: %.0f m, %d shops: %s" % (shop_m, len(M["shops"]),
                                            ", ".join("%s %d" % (k, v) for k, v in sorted(kinds.items(), key=lambda kv: -kv[1]))))
    homes = sum(h["homes"] for h in M["homes"])
    pr("homes: %d  (ledges %d, over the arcades %d)" % (
        homes, sum(h["homes"] for h in M["homes"] if h["bays"] is not None),
        sum(h["homes"] for h in M["homes"] if h["bays"] is None)))
    garea = sum(_area(g) for g in M["gardens"])
    pr("garden area: %.0f m2 (%.1f ha); palms (estimate): %d" % (garea, garea / 1e4, _palms(M["gardens"])))
    # loops
    rows3 = [r for r in M["band_rows"] if r["gap"] == 3 and r["j"] != "X"]
    gate_loop = 75.0 + 40.0 + 14.0 + 75.0 + (Z_GATE_S - Z_GATE_N + 14.0) + 75.0
    up3 = sum(_row_path(r) for r in rows3) + 8.0
    sh3 = [s for s in M["stairs"] if s["id"] == "SH.G3.S+54"][0]
    sh3_len = sh3["flights"] * (RISERS * 0.30 / math.cos(math.radians(sh3["slope"])) + 3.0)
    south_loop = up3 + (54.0 - 0.0) + sh3_len + 54.0
    pr("loops: THE GATE LOOP (Gate Walk, through the Gate, boutique promenade, back by the west shelf) %.0f m: "
       "%.1f min walking, %.1f min running" % (gate_loop, gate_loop / 78.0, gate_loop / 204.0))
    pr("       SOUTH FACE LOOP (up the band to L5, east to x 54, down the stair house, back on L4) %.0f m: "
       "%.1f min walking, %.1f min running" % (south_loop, south_loop / 78.0, south_loop / 204.0))
    # climb times from the bridge landing to the temple door
    walk_in = abs(130.0 - 0.0) + (Z_L4_EDGE - Z_GATE_S)
    gate_through = Z_GATE_S - Z_GATE_N + PROM
    band_up = sum(_row_path(r) for r in M["band_rows"] if r["j"] != "X" and r["gap"] >= 3) + 3 * 8.0
    to_door = 22.0
    stair_route = walk_in + gate_through + band_up + to_door
    pr("on foot, bridge landing -> temple door by the Great Stair: %.0f m, %.1f min walking, %.1f min running" % (
        stair_route, stair_route / 78.0, stair_route / 204.0))
    lw = {l["id"]: l for l in M["lifts"]}
    to_court = abs(130.0 - 89.0) + (Z_L4_EDGE - Z_L4_BACK) + (Z_L4_BACK - Z_L6_BACK - 1.6)
    l6_walk = (104.2 - 89.0) + (Z_L6_BACK + 7.0 - 10.0) + (104.2 - X_E7)
    l7_walk = X_E7 + 12.0
    board = 6.0
    t_run = (to_court + l6_walk + l7_walk) / 3.4 + lw["COURT_E"]["travel_s"] + lw["SUMMIT"]["travel_s"] + 2 * board
    t_walk = (to_court + l6_walk + l7_walk) / 1.3 + lw["COURT_E"]["travel_s"] + lw["SUMMIT"]["travel_s"] + 2 * board
    pr("by lift, bridge landing -> COURT_E -> L6 -> SUMMIT -> temple door: %.0f m on foot + %.1f s riding: "
       "%.1f min walking, %.1f min running" % (to_court + l6_walk + l7_walk,
                                               lw["COURT_E"]["travel_s"] + lw["SUMMIT"]["travel_s"],
                                               t_walk / 60.0, t_run / 60.0))
    up_l2 = sum(_row_path(r) for r in M["band_rows"] if r["j"] != "X" and r["gap"] <= 2) + 8.0
    pr("forecourt (L2) -> Gate Walk (L4) by the band: %.0f m, %.1f min walking, %.1f min running; by lift WELL_E "
       "%.1f s + boarding" % (up_l2, up_l2 / 78.0, up_l2 / 204.0, lw["WELL_E"]["travel_s"]))
    pr("\nvalidate: %s" % ("OK" if ok else "PROBLEMS"))
    return ok


# ---------------------------------------------------------------------------------------------
# massing (gk3d)
# ---------------------------------------------------------------------------------------------
def _rect_minus(r, cuts):
    """axis-aligned rect minus rects -> list of disjoint rects"""
    out = [r]
    for c in cuts:
        nxt = []
        for (x0, x1, z0, z1) in out:
            cx0, cx1, cz0, cz1 = c
            if cx0 >= x1 or cx1 <= x0 or cz0 >= z1 or cz1 <= z0:
                nxt.append((x0, x1, z0, z1))
                continue
            if cx0 > x0:
                nxt.append((x0, cx0, z0, z1))
            if cx1 < x1:
                nxt.append((cx1, x1, z0, z1))
            ix0, ix1 = max(x0, cx0), min(x1, cx1)
            if cz0 > z0:
                nxt.append((ix0, ix1, z0, cz0))
            if cz1 < z1:
                nxt.append((ix0, ix1, cz1, z1))
        out = [q for q in nxt if q[1] - q[0] > 0.05 and q[3] - q[2] > 0.05]
    return out


def _vault_polys(axis, a0, a1, b0, b1, y0, wall, crest, n=6):
    """glass vault: walls to `wall` and a half-ellipse roof to `crest`. axis N-S: a = x span, b = z
    length; axis E-W: a = z span, b = x length. Returns (sides, roof facets, gables) as 3D polys."""
    R = (a1 - a0) / 2.0
    c = (a0 + a1) / 2.0
    rise = crest - wall
    prof = [(a0, y0), (a0, y0 + wall)]
    for i in range(1, n):
        t = math.pi - math.pi * i / n
        prof.append((c + R * math.cos(t), y0 + wall + rise * math.sin(t)))
    prof += [(a1, y0 + wall), (a1, y0)]

    def P(a, y, b):
        return (a, y, b) if axis == "N-S" else (b, y, a)
    facets = []
    for i in range(len(prof) - 1):
        (pa, ya), (pb, yb) = prof[i], prof[i + 1]
        facets.append([P(pa, ya, b1), P(pb, yb, b1), P(pb, yb, b0), P(pa, ya, b0)])
    gable0 = [P(a, y, b0) for (a, y) in prof]
    gable1 = [P(a, y, b1) for (a, y) in prof][::-1]
    return facets, gable0, gable1


def build_massing(scene, lod="far", near=None, M=MODEL):
    """Emit the megastructure's solids into a gk3d Scene. lod 'far': tiers, ledges as bands, the
    stair band (one sloped band per scissor row), the palm house as a plain glowing vault, temple,
    bridges, viaduct. lod 'near' + near=(x, z, radius): additionally the true flights of the rows
    within the radius, ledge planters, promenade planter edges, rails, arcade recesses."""
    from gk3d import CONCRETE, CONCRETE_DARK, FASCIA, STAIR, PARAPET, FLOOR, Mat     # noqa: F401
    # the band's pale masonry (the reference's broad stairs read lighter than the terraces)
    BANDM = Mat("band", lit=("#706a62", "#6a645d"), shade=("#625e58", "#5c5853"), top=("#7a746b", "#736d65"),
                under="#1c2124", slope="#7a746b")
    WALLM = Mat("alfarda", lit=("#5d5954", "#55524e"), shade=("#41423f", "#393a39"), top=("#66625b", "#5e5a54"),
                under="#1c2124", slope="#66625b")
    sc = scene
    nx, nz, nr = near if (lod == "near" and near) else (0.0, 0.0, -1.0)

    def is_near(x0, x1, z0, z1):
        dx = max(x0 - nx, 0.0, nx - x1)
        dz = max(z0 - nz, 0.0, nz - z1)
        return dx * dx + dz * dz <= nr * nr

    voids = {v["id"]: v for v in VOIDS}
    # ---- plinth and apron ----
    p = LV["L2"]["outer"]
    k = (LY["L2"] - PLINTH_FOOT) * PLINTH_BATTER
    sc.tier((p[0] - k, p[1] + k, p[2] - k, p[3] + k), p, PLINTH_FOOT, LY["L2"], mat=FASCIA, name="plinth", skip="bt")
    sc.box(APRON[0], APRON[1], PLINTH_FOOT, LY["L2"], APRON[2], APRON[3], mat=FASCIA, name="apron", skip="b")
    # plinth top as floor pieces round the band foot / wells (the wells' floors are the plinth top)
    sc.floor(p[0], p[1], p[2], p[3], LY["L2"], name="L2")
    # ---- the stepped levels ----
    prev = LV["L2"]
    for L in LEVELS[1:]:
        y0, y1 = prev["y"], L["y"]
        r = L["outer"]
        cuts = []
        # band: cut this level's own exposed strip (ledges) or the last row's 6 m (promenades)
        zb = S(L["id"], "inner") if L["kind"] == "ledge" else S(L["id"]) - 6.0
        cuts.append((-BAND_OUT, BAND_OUT, zb, 1e4))
        for v in VOIDS:
            if v["kind"] in ("well", "court") and v["y0"] < y1 <= v["y1"] + 1e-6 and y0 >= v["y0"] - 1e-6:
                cuts.append((v["x0"], v["x1"], v["z0"], v["z1"]))
        for q in _rect_minus(r, cuts):
            sc.box(q[0], q[1], y0, y1, q[2], q[3], mat=CONCRETE if L["kind"] != "ledge" else CONCRETE,
                   name="T_" + L["id"], skip="b")
        prev = L
    # bridges over the wells and courts (thin decks with a fascia), and the summit edge strip
    for b in M["bridges"]:
        if b["id"] == "CITY_BRIDGE":
            continue
        x0, x1, z0, z1 = b["rect"]
        sc.box(x0, x1, b["y"] - 2.2, b["y"], z0, z1, mat=CONCRETE_DARK, name=b["id"], skip="")
        for zz in (z1 - 0.3,):
            if b["id"] != "B_L7_E":
                sc.parapet((x0, b["y"], zz), (x1, b["y"], zz), h=1.1, t=0.5)
    # ---- the stair band ----
    for r in M["band_rows"]:
        if r["j"] == "X":
            continue
        zs, zn = r["z_s"], r["z_n"]
        east = r["climbs"] == "east"
        x_foot = -BAND_HALF if east else BAND_HALF
        d = (1.0, 0.0) if east else (-1.0, 0.0)
        if lod == "near" and is_near(-BAND_HALF, BAND_HALF, zn, zs):
            # true flights and landings along the row
            x = x_foot + (r["ends"] if east else -r["ends"])
            y = r["y_lo"]
            sgn = 1.0 if east else -1.0
            sc.floor(min(x_foot, x), max(x_foot, x), zn, zs - 0.6, y, mat=STAIR, name="landing")
            for i in range(r["flights"]):
                rise = r["riser"] * RISERS
                res = sc.stair((x, y, zs - 0.6), (x, y, zn), rise, r["run"], side_walls=False, direction=d,
                               name="band", mat=BANDM)
                x += sgn * r["run"]
                y += rise
                xe = x + sgn * (r["landing"] if i < r["flights"] - 1 else r["ends"])
                sc.box(min(x, xe), max(x, xe), r["y_lo"] - 0.1 if i == 0 else y - rise, y, zn, zs - 0.6,
                       mat=STAIR, name="landing", skip="b")
                x = xe
            sc.parapet((-BAND_HALF, r["y_hi"], zs - 0.3), (BAND_HALF, r["y_hi"], zs - 0.3), h=1.0, t=0.6)
        else:
            sc.stair((x_foot, r["y_lo"], zs), (x_foot, r["y_lo"], zn), r["y_hi"] - r["y_lo"], 2 * BAND_HALF,
                     side_walls=False, direction=d, name="band", mat=BANDM)
        # the alfarda walls either side of the row
        for sx0, sx1 in ((-BAND_OUT, -BAND_HALF), (BAND_HALF, BAND_OUT)):
            sc.box(sx0, sx1, r["y_lo"] - 14.0, r["y_hi"] + 1.1, zn, zs, mat=WALLM, name="alfarda", skip="b")
    for r in M["band_rows"]:
        if r["j"] != "X":
            continue
        # crossing landings are the promenade solids themselves (kept); walls continue as parapet heads
        pass
    # ---- the Glass Gate (far: plain glowing vault) ----
    ph = M["palm_house"]
    y0 = ph["y0"]
    glow_lo, glow_hi = "#f0b25e", "#9a6a3c"

    def glass(poly, name):
        ys = [q[1] for q in poly]
        top, bot = max(ys), min(ys)
        sc.quad(poly, (glow_hi, glow_lo) if top - bot > 0.5 else glow_lo, kind="glow", name=name)
    c = ph["central"]
    facets, g0, g1 = _vault_polys("N-S", c["x0"], c["x1"], ph["z0"], ph["z1"], y0, c["wall"], c["crest"])
    for f in facets:
        glass(f, "gate_vault")
    glass(g1, "gate_gable_s")
    for sgn in (-1, 1):
        w = ph["wings"]
        xa, xb = sorted((sgn * w["x"][0], sgn * w["x"][1]))
        facets, g0, g1 = _vault_polys("E-W", ph["z0"], ph["z1"], xa, xb, y0, w["wall"], w["crest"])
        for f in facets:
            glass(f, "gate_wing")
        glass(g0 if sgn < 0 else g1, "gate_wing_end")
    # the Gate's concrete plinth course
    sc.box(ph["x0"], ph["x1"], y0, y0 + 1.2, ph["z0"], ph["z1"], mat=CONCRETE_DARK, name="gate_plinth", skip="b")
    # ---- the temple ----
    t = M["temple"]
    x0, x1, z0, z1 = t["rect"]
    sc.box(x0, x1, t["y0"], t["y1"], z0, z1, mat=CONCRETE, name="temple", skip="b")
    sc.parapet((x0, t["y1"], z1 - 0.3), (x1, t["y1"], z1 - 0.3), h=t["parapet"], t=0.6)
    dw, dh = t["door"]["w"], t["door"]["h"]
    sc.quad([(-dw / 2, t["y0"], z1 + 0.05), (dw / 2, t["y0"], z1 + 0.05), (dw / 2, t["y0"] + dh, z1 + 0.05),
             (-dw / 2, t["y0"] + dh, z1 + 0.05)], ("#f6c27a", "#c98a45"), kind="glow", name="temple_door")
    cy = t["clock"]["at"][1]
    r_ = t["clock"]["d"] / 2
    sc.quad([(r_ * math.cos(a), cy + r_ * math.sin(a), z1 + 0.06) for a in
             [2 * math.pi * i / 12 for i in range(12)]], "#d9b98a", kind="glow", name="clock")
    # ---- city bridge ----
    b = [q for q in M["bridges"] if q["id"] == "CITY_BRIDGE"][0]
    x0, x1, z0, z1 = b["rect"]
    sc.box(x0, x1, b["y"] - 3.0, b["y"], z0, z1, mat=CONCRETE_DARK, name="city_bridge", skip="")
    sc.rail((x0 + 0.3, b["y"], z0), (x0 + 0.3, b["y"], z1))
    sc.rail((x1 - 0.3, b["y"], z0), (x1 - 0.3, b["y"], z1))
    # ---- the high-line viaduct (deck + piers) ----
    pl = M["rail"]["polyline"]
    for (a, bq) in zip(pl[:-1], pl[1:]):
        L = math.dist((a[0], a[2]), (bq[0], bq[2]))
        n = max(1, int(L // 30.0))
        for i in range(n):
            pa = (a[0] + (bq[0] - a[0]) * i / n, a[2] + (bq[2] - a[2]) * i / n)
            pb = (a[0] + (bq[0] - a[0]) * (i + 1) / n, a[2] + (bq[2] - a[2]) * (i + 1) / n)
            dx, dz = pb[0] - pa[0], pb[1] - pa[1]
            ll = math.hypot(dx, dz)
            ox, oz = -dz / ll * 6.0, dx / ll * 6.0
            ya, yb = a[1] - 4.5, a[1]
            quad = [(pa[0] + ox, yb, pa[1] + oz), (pb[0] + ox, yb, pb[1] + oz), (pb[0] - ox, yb, pb[1] - oz),
                    (pa[0] - ox, yb, pa[1] - oz)]
            base = [(q[0], ya, q[2]) for q in quad]
            sc.prism(base, 4.5, mat=CONCRETE_DARK, name="viaduct")
            if i % 2 == 0:
                # a pier down to whatever is below (the face, or the haze)
                px, pz = pa
                ground = _top_at(px, pz)
                if ground < ya - 2.0:
                    sc.box(px - 4.0, px + 4.0, max(ground, -120.0), ya, pz - 4.0, pz + 4.0, mat=CONCRETE_DARK,
                           name="pier", skip="b")
    # portal of the halt
    sc.quad([(-158.0, 258.0, Z_L4_BACK + 0.05), (-142.0, 258.0, Z_L4_BACK + 0.05),
             (-142.0, 268.0, Z_L4_BACK + 0.05), (-158.0, 268.0, Z_L4_BACK + 0.05)], "#0d1317", kind="wall",
            name="portal")
    # ---- lift slots (dark recesses on their faces) ----
    for lf in M["lifts"]:
        ax, az = lf["at"]
        ya, yb = lf["stops"][0]["y"], lf["stops"][1]["y"] + 3.5
        if lf["face"]["plane"] == "z":
            q = [(ax - 1.7, ya, az + 0.05), (ax + 1.7, ya, az + 0.05), (ax + 1.7, yb, az + 0.05),
                 (ax - 1.7, yb, az + 0.05)]
        else:
            q = [(ax + 0.05, ya, az + 1.7), (ax + 0.05, ya, az - 1.7), (ax + 0.05, yb, az - 1.7),
                 (ax + 0.05, yb, az + 1.7)]
        sc.quad(q, "#11181d", kind="wall", name="lift_slot")
    # ---- near detail ----
    if lod == "near" and nr > 0:
        _near_detail(sc, M, is_near)
    return sc


def _top_at(x, z):
    """height of the stepped mass's top at plan point (x, z) (ignores voids except the wells)"""
    y = PLINTH_FOOT
    if p_in(LV["L2"]["outer"], x, z) or (APRON[0] <= x <= APRON[1] and APRON[2] <= z <= APRON[3]):
        y = LY["L2"]
    for L in LEVELS[1:]:
        if p_in(L["outer"], x, z):
            y = L["y"]
    v = in_void(x, z, y)
    return y if v is None or v == "BAND" else LY["L2"]


def p_in(r, x, z):
    return r[0] <= x <= r[1] and r[2] <= z <= r[3]


def _near_detail(sc, M, is_near):
    from gk3d import CONCRETE_DARK, PARAPET   # noqa: F401
    # planters on ledge edges and promenade edges (south face and the near corners only)
    for L in LEVELS:
        if L["kind"] == "summit":
            continue
        x0, x1, z0, z1 = L["outer"]
        w = 4.0 if L["kind"] == "promenade" else LEDGE_PLANTER
        hgt = 0.9 if L["kind"] == "promenade" else 1.1
        for (a, b) in (((x0, z1), (x1, z1)), ((x0, z0), (x0, z1)), ((x1, z0), (x1, z1))):
            seg = (min(a[0], b[0]), max(a[0], b[0]), min(a[1], b[1]), max(a[1], b[1]))
            if not is_near(*seg):
                continue
            if a[1] == b[1]:
                pieces = _rect_minus((seg[0], seg[1], z1 - w, z1), [(-BAND_OUT, BAND_OUT, -1e4, 1e4)] +
                                     [(v["x0"], v["x1"], v["z0"], v["z1"]) for v in VOIDS
                                      if v["kind"] in ("well", "court") and v["y0"] < L["y"] <= v["y1"]])
            else:
                xx = seg[0]
                pieces = [(xx, xx + w, seg[2], seg[3])] if xx < 0 else [(xx - w, xx, seg[2], seg[3])]
            for q in pieces:
                sc.box(q[0], q[1], L["y"], L["y"] + hgt, q[2], q[3], mat=PARAPET, name="planter", skip="b")
        # the shop arcade: a dark recess band on the riser behind each promenade (south face)
        if L["kind"] == "promenade" and L["inner"] is not None:
            ix0, ix1, iz0, iz1 = L["inner"]
            if is_near(ix0, ix1, iz1 - 1, iz1 + 1):
                for q in _rect_minus((ix0 + 10, ix1 - 10, iz1, iz1 + 0.1), [(-BAND_OUT - 2, BAND_OUT + 2, -1e4, 1e4)]):
                    sc.quad([(q[0], L["y"], iz1 + 0.05), (q[1], L["y"], iz1 + 0.05), (q[1], L["y"] + 6.0, iz1 + 0.05),
                             (q[0], L["y"] + 6.0, iz1 + 0.05)], "#151c20", kind="wall", name="arcade")
                    x = q[0]
                    while x < q[1] - 1:
                        sc.box(x, x + 1.2, L["y"], L["y"] + 6.0, iz1, iz1 + 1.0, mat=CONCRETE_DARK, name="arcade_pier",
                               skip="b")
                        x += 8.0
    # rails on the bridges (both sides)
    for b in M["bridges"]:
        x0, x1, z0, z1 = b["rect"]
        if not is_near(x0, x1, z0, z1):
            continue
        if b["id"] == "CITY_BRIDGE":
            continue
        sc.rail((x0, b["y"], z1 - 0.3), (x1, b["y"], z1 - 0.3))
        sc.rail((x0, b["y"], z0 + 0.3), (x1, b["y"], z0 + 0.3))


# ---------------------------------------------------------------------------------------------
# drawings
# ---------------------------------------------------------------------------------------------
C_BG = "#0c1014"
C_CON = "#26323a"
C_EDGE = "#6f8b93"
C_GARDEN = "#6b6a2a"
C_GLASS = "#a57844"
C_GLASS_E = "#f6c27a"
C_SHOP = "#d08e4d"
C_HOME = "#34444c"
C_LIFT = "#f6c27a"
C_STAIR = "#c9d3d4"
C_WATER = "#3d5361"
C_LAYER = "#34505c"
C_TXT = "#c9d3d4"
C_NOTE = "#8fa3a8"


def _mpl():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    matplotlib.rcParams["svg.fonttype"] = "none"
    matplotlib.rcParams["font.family"] = "sans-serif"
    matplotlib.rcParams["font.sans-serif"] = ["Arial", "DejaVu Sans"]
    return plt


def _save(fig, name):
    for ext in ("svg", "png"):
        fig.savefig(os.path.join(OUT, "%s.%s" % (name, ext)), facecolor=fig.get_facecolor(), bbox_inches="tight",
                    dpi=100 if ext == "png" else None)


def _scalebar(ax, x, y, txt_dy=6):
    ax.plot([x, x + 100], [y, y], color=C_TXT, lw=1.2)
    for xx in (x, x + 50, x + 100):
        ax.plot([xx, xx], [y - 3, y + 3], color=C_TXT, lw=1.0)
    ax.text(x + 50, y + txt_dy, "100 m", color=C_TXT, fontsize=8, ha="center", va="bottom")


def draw_section(M=MODEL):
    """north-south section on the axis x 0, looking east (south, the city, to the right)"""
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle
    fig = plt.figure(figsize=(15.0, 11.2), facecolor=C_BG)
    ax = fig.add_axes([0.02, 0.02, 0.96, 0.96])
    ax.set_facecolor(C_BG)
    ax.set_aspect("equal")
    ax.axis("off")
    # the profile on the plane x 0 (general face; the band is drawn over the south face)
    north, south = [], []
    for L in LEVELS:
        on, os_ = L["outer"][2], L["outer"][3]
        fn, fs = L["foot"][2], L["foot"][3]
        north.append((fn, L["y"] - (L["h"] or 0)))
        north.append((on, L["y"]))
        if L["inner"] is not None:
            north.append((L["inner"][2], L["y"]))
        south.append((fs, L["y"] - (L["h"] or 0)))
        south.append((os_, L["y"]))
        if L["inner"] is not None:
            south.append((L["inner"][3], L["y"]))
    p = LV["L2"]["outer"]
    k = (LY["L2"] - PLINTH_FOOT) * PLINTH_BATTER
    poly = [(p[2] - k, PLINTH_FOOT), (p[2], LY["L2"])] + north[2:] + south[::-1][:-2] + \
           [(APRON[3], LY["L2"]), (APRON[3], PLINTH_FOOT)]
    # summit top: connect north to south at L7
    ax.add_patch(Polygon(poly, closed=True, fc=C_CON, ec=C_EDGE, lw=0.8, zorder=2))
    # vault arches on the south (apron) face, three storeys
    for s_ in range(3):
        yb = LY["L2"] - 24.0 * (s_ + 1)
        ax.add_patch(Rectangle((APRON[3] - 8, yb + 2), 8, 18, fc="#1a2329", ec=C_EDGE, lw=0.4, zorder=3))
    ax.text(APRON[3] + 6, LY["L2"] - 40, "THE VAULTS: 3 storeys of 24 m arches\nB: the vault market (top storey, y 56)",
            color=C_NOTE, fontsize=8, va="center")
    # the band: rows drawn by their end heights along z (elevation of the scissor rows on the axis)
    for r in M["band_rows"]:
        if r["j"] == "X":
            ax.plot([r["z_n"], r["z_s"]], [r["y"], r["y"]], color=C_STAIR, lw=1.6, zorder=5)
            continue
        ax.plot([r["z_s"], r["z_s"], r["z_n"]], [r["y_lo"], r["y_hi"], r["y_hi"]], color=C_STAIR, lw=0.9,
                zorder=5)
        ax.plot([r["z_s"], r["z_n"]], [r["y_lo"], r["y_hi"]], color=C_STAIR, lw=0.5, alpha=0.6, zorder=5)
    # the alfarda wall tops (dashed) and a label
    ax.annotate("THE GREAT STAIR band on the axis (x -30..30):\n28 scissor rows, each climbing one ledge "
                "across the band;\n144 flights of 18 risers, 23.5-25.2 deg, landings on every ledge",
                xy=(300, 110), xytext=(395, 175), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6))
    # homes: risers carry garden houses (mark a few riser bands on the north face)
    for L in LEVELS:
        if L["kind"] == "ledge":
            zz = L["outer"][2]
            ax.plot([zz + 0.6, zz + 0.6], [L["y"] - L["h"] + 1.5, L["y"] - 1.5], color=C_HOME, lw=2.2, zorder=3)
    # gardens: planter edges (tiny marks on each level's outer edge)
    for L in LEVELS:
        if L["kind"] == "summit":
            continue
        w = 4.0 if L["kind"] == "promenade" else LEDGE_PLANTER
        for zz, sg in ((L["outer"][3], -1), (L["outer"][2], 1)):
            ax.add_patch(Rectangle((min(zz, zz + sg * w), L["y"]), w, 1.6, fc=C_GARDEN, ec="none", zorder=4))
    # shops: on promenade back lines
    for L in LEVELS:
        if L["kind"] == "promenade":
            for zz in (L["inner"][3], L["inner"][2]):
                ax.plot([zz, zz], [L["y"], L["y"] + 6.0], color=C_SHOP, lw=2.0, zorder=6)
    # the Glass Gate
    ph = M["palm_house"]
    ax.add_patch(Rectangle((ph["z0"], ph["y0"]), ph["z1"] - ph["z0"], ph["central"]["crest"], fc=C_GLASS,
                           alpha=0.55, ec=C_GLASS_E, lw=0.8, zorder=6))
    ax.plot([ph["z0"], ph["z1"]], [ph["y0"] + ph["central"]["wall"]] * 2, color=C_GLASS_E, lw=0.5, ls=":", zorder=6)
    ax.plot([ph["z0"], ph["z1"] - 8], [LY["L4"] + 10] * 2, color=C_STAIR, lw=1.0, zorder=7)
    ax.add_patch(Rectangle((204.0, LY["L4"]), 10, 1.2, fc=C_WATER, ec="none", zorder=7))
    ax.text((ph["z0"] + ph["z1"]) / 2, LY["L4"] + 46, "E  THE GLASS GATE\ncrest 40 m, ridge N-S", color=C_TXT,
            fontsize=8, ha="center")
    # the temple
    t = M["temple"]
    ax.add_patch(Rectangle((t["rect"][2], t["y0"]), t["rect"][3] - t["rect"][2], t["y1"] - t["y0"] + t["parapet"],
                           fc=C_CON, ec=C_EDGE, lw=0.8, zorder=6))
    ax.add_patch(Rectangle((t["rect"][3] - 4.0, t["y0"]), 4.0, 20.0, fc=C_GLASS_E, ec="none", alpha=0.9, zorder=7))
    ax.plot([t["rect"][3]], [t["clock"]["at"][1]], "o", color=C_GLASS_E, ms=4, zorder=8)
    ax.text((t["rect"][2] + t["rect"][3]) / 2, t["y1"] + 12, "J  THE TEMPLE  70 x 50 m, roof 524\nlit door 6 x 20 m, "
            "clock, the Gardener", color=C_TXT, fontsize=8, ha="center")
    # lifts (projected onto the section; they stand at x +-89 and on the east face)
    for lf in M["lifts"]:
        if lf["id"].endswith("_W"):
            continue
        z = lf["at"][1] if lf["face"]["plane"] == "z" else lf["at"][1]
        ya, yb = lf["stops"][0]["y"], lf["stops"][1]["y"]
        ax.plot([z, z], [ya, yb], color=C_LIFT, lw=1.6, zorder=9)
        ax.plot([z, z], [ya, yb], "o", color=C_LIFT, ms=4, zorder=9)
        lab = {"WELL_E": "lift WELL (x +-89)\nL2-L4  22.4 s", "COURT_E": "lift COURT (x +-89)\nL4-L6  22.8 s",
               "SUMMIT": "lift SUMMIT (east face)\nL6-L7  9.8 s"}[lf["id"]]
        ax.text(z - 4, (ya + yb) / 2, lab, color=C_LIFT, fontsize=7.5, ha="right", va="center", zorder=9)
    # lift wells and courts beyond (dashed outlines)
    ax.add_patch(Rectangle((Z_GATE_S, LY["L2"]), S("L2", "inner") - Z_GATE_S, LY["L4"] - LY["L2"], fc="none",
                           ec=C_NOTE, lw=0.6, ls="--", zorder=8))
    ax.add_patch(Rectangle((Z_L6_BACK, LY["L4"]), Z_L4_BACK - Z_L6_BACK, LY["L6"] - LY["L4"], fc="none", ec=C_NOTE,
                           lw=0.6, ls="--", zorder=8))
    # the high line and the halt (beyond, x -150), the city bridge (beyond, x 118..142)
    pl = M["rail"]["polyline"]
    ax.plot([q[2] for q in pl], [q[1] for q in pl], color=C_NOTE, lw=1.0, ls=(0, (6, 3)), zorder=8)
    ax.add_patch(Rectangle((55.0, 262.0), 120.0, 6.0, fc="none", ec=C_GLASS_E, lw=0.8, ls="--", zorder=8))
    ax.text(115.0, 271.0, "G  NORTH HILL HALT (x -150, y 262)", color=C_TXT, fontsize=7.5, ha="center", zorder=9)
    ax.text(520, 266, "the high line, y 262 (beyond, x -150 .. 0)", color=C_NOTE, fontsize=8, ha="center")
    ax.plot([Z_L4_EDGE, 410.0], [LY["L4"], LY["L4"]], color=C_EDGE, lw=2.0, zorder=8)
    ax.text(330, 249, "city bridge to F1 (beyond, x 118..142)", color=C_NOTE, fontsize=7.5, ha="center")
    # a 120 m city lot (grid row 1, F1) and the casino ghost
    ax.add_patch(Rectangle((410.0, PLINTH_FOOT), 120.0, LY["L6"] - PLINTH_FOOT, fc="none", ec=C_NOTE, lw=0.6,
                           ls=":", zorder=1))
    ax.text(470, LY["L6"] + 8, "a 120 m city lot\n(F1, generic tower to L6)", color=C_NOTE, fontsize=8, ha="center")
    ax.add_patch(Rectangle((600.0, PLINTH_FOOT), 60.0, 721.0 - PLINTH_FOOT, fc="none", ec=C_NOTE, lw=0.6, ls=":"))
    ax.text(630, 728, "casino tower 721\n(ghost, for scale)", color=C_NOTE, fontsize=8, ha="center")
    # layers
    for k_, y in LY.items():
        if k_ in ("L1",):
            continue
        ax.plot([-420, 680], [y, y], color=C_LAYER, lw=0.7, ls=(0, (5, 4)), zorder=1)
        ax.text(-425, y, "%s %d" % (k_, y), color=C_TXT, fontsize=8, ha="right", va="center")
    # labels
    for key, (z, y, txt) in {"A": (360.0, LY["L2"] + 6, "A  FORECOURT"),
                             "C": (292.0, LY["L3"] + 8, "C  MARKET TERRACE"),
                             "D": (236.0, LY["L4"] + 3, ""),
                             "F": (182.0, LY["L4"] + 8, "F  BOUTIQUE PROM."),
                             "H": (134.0, LY["L5"] + 8, "H  BATHHOUSE / L5 LANES"),
                             "I": (70.0, LY["L6"] + 8, "L6 TERRACE")}.items():
        if txt:
            ax.text(z, y, txt, color=C_TXT, fontsize=7.5, ha="left" if key in ("A",) else "center")
    ax.text(-345, 360, "north face: promenades and garden ledges,\nresidents' stair houses inside the risers",
            color=C_NOTE, fontsize=8, ha="left")
    ax.text(-345, -120, "plinth (80 deg) falls into the haze, y -150", color=C_NOTE, fontsize=8, ha="left")
    ax.text(-345, 690, "A-A  north-south section on the axis x 0, looking east (south, the city, to the right)",
            color=C_TXT, fontsize=11, ha="left")
    ax.text(-345, 668, "solid: the stepped profile; pale: the stair band's rows; dashed: lift wells, courts, rail "
            "and halt beyond the cut", color=C_NOTE, fontsize=8, ha="left")
    _scalebar(ax, 440, 640)
    ax.text(250, 60, "lift well (beyond)", color=C_NOTE, fontsize=7.5, ha="center")
    ax.text(119, 380, "lift court (beyond)", color=C_NOTE, fontsize=7.5, ha="center")
    ax.set_xlim(-470, 700)
    ax.set_ylim(-170, 760)
    _save(fig, "stair_section")
    plt.close(fig)


def draw_plan(M=MODEL):
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle, Circle
    fig = plt.figure(figsize=(15.0, 15.6), facecolor=C_BG)
    ax = fig.add_axes([0.02, 0.02, 0.96, 0.96])
    ax.set_facecolor(C_BG)
    ax.set_aspect("equal")
    ax.axis("off")
    # plan: x right = east, z down = south (the city at the bottom)

    def R(r, **kw):
        x0, x1, z0, z1 = r
        ax.add_patch(Rectangle((x0, z0), x1 - x0, z1 - z0, **kw))
    p = LV["L2"]["outer"]
    k = (LY["L2"] - PLINTH_FOOT) * PLINTH_BATTER
    R(p, fc=C_CON, ec=C_EDGE, lw=0.8, zorder=1)
    R(APRON, fc=C_CON, ec=C_EDGE, lw=0.8, zorder=1)
    # levels: ledges thin, promenades with their back line
    for L in LEVELS[1:]:
        x0, x1, z0, z1 = L["outer"]
        lw = 0.8 if L["kind"] != "ledge" else 0.35
        R(L["outer"], fc=C_CON if L["kind"] != "ledge" else "none", ec=C_EDGE, lw=lw, zorder=2,
          alpha=1.0 if L["kind"] != "ledge" else 0.7)
    # voids (wells, courts, summit court, rail cut) over the levels
    for v in VOIDS:
        if v["kind"] in ("well",):
            R((v["x0"], v["x1"], v["z0"], S("L2", "inner")), fc="#0f1519", ec=C_EDGE, lw=0.8, zorder=3)
        if v["kind"] == "court" and v["id"] != "COURT_E7":
            R((v["x0"], v["x1"], v["z0"], Z_L4_BACK), fc="#121a1f", ec=C_EDGE, lw=0.8, zorder=3)
        if v["id"] == "COURT_E7":
            R((v["x0"], HALF - LV["L6"]["d_out"], v["z0"], v["z1"]), fc="#121a1f", ec=C_EDGE, lw=0.8, zorder=3)
    # bridges over voids
    for b in M["bridges"]:
        R(b["rect"], fc=C_CON, ec=C_EDGE, lw=0.8, zorder=4)
    # gardens
    for g in M["gardens"]:
        if g.get("rect") is None:
            continue
        if g["kind"] in ("ledge planter",):
            continue
        col = C_WATER if g["kind"] == "basin" else C_GARDEN
        a = 0.9 if g["kind"] != "planter edge" else 0.75
        R(g["rect"], fc=col, ec="none", alpha=a, zorder=5)
    # the band and its rows
    zs_band, zn_band = S("L2", "inner"), Z_SUMMIT_S - 14.0
    for r in M["band_rows"]:
        if r["j"] == "X":
            R((-BAND_HALF, BAND_HALF, r["z_n"], r["z_s"]), fc="#4a5456", ec="none", zorder=6)
            continue
        R((-BAND_HALF, BAND_HALF, r["z_n"], r["z_s"]), fc="#3a4447", ec="none", zorder=6)
        x = -BAND_HALF + r["ends"] if r["climbs"] == "east" else BAND_HALF - r["ends"]
        sg = 1.0 if r["climbs"] == "east" else -1.0
        for i in range(r["flights"]):
            xa, xb = x, x + sg * r["run"]
            for kk in range(0, 18, 3):
                xx = xa + sg * r["run"] * kk / 18.0
                ax.plot([xx, xx], [r["z_n"] + 0.4, r["z_s"] - 0.8], color=C_STAIR, lw=0.35, zorder=7)
            x = xb + sg * r["landing"]
        ax.plot([-BAND_HALF, BAND_HALF], [r["z_s"] - 0.3, r["z_s"] - 0.3], color=C_STAIR, lw=0.4, zorder=7)
    for sx in (-BAND_OUT, BAND_HALF):
        R((sx, sx + BAND_OUT - BAND_HALF, zn_band, zs_band), fc="#55605f", ec="none", zorder=7)
    # the Gate
    ph = M["palm_house"]
    R((ph["x0"], ph["x1"], ph["z0"], ph["z1"]), fc=C_GLASS, ec=C_GLASS_E, lw=0.9, alpha=0.55, zorder=8)
    R((-22, 22, ph["z0"], ph["z1"]), fc=C_GLASS, ec=C_GLASS_E, lw=0.9, alpha=0.55, zorder=8)
    for x in [ph["x0"] + 6.6 * i for i in range(1, 23)]:
        ax.plot([x, x], [ph["z0"], ph["z1"]], color=C_GLASS_E, lw=0.25, alpha=0.6, zorder=8)
    ax.add_patch(Circle((0, 209.2), 6.0, fc=C_WATER, ec=C_GLASS_E, lw=0.4, zorder=9))
    # temple
    t = M["temple"]
    R(t["rect"], fc="#33424a", ec=C_EDGE, lw=1.0, zorder=8)
    ax.plot([-3, 3], [t["rect"][3] + 0.8] * 2, color=C_GLASS_E, lw=3, zorder=9)
    # shops
    for s in M["shops"]:
        ax.plot([s["p0"][0], s["p1"][0]], [s["p0"][1], s["p1"][1]], color=C_SHOP, lw=2.0, zorder=9,
                solid_capstyle="butt")
    # stair houses
    for st in M["stairs"]:
        if st["id"].startswith("SH."):
            ax.add_patch(Rectangle((st["at"][0] - 2.5, st["at"][1] - 2.5), 5, 5, fc="none", ec=C_STAIR, lw=0.6,
                                   zorder=9))
    # lifts
    for lf in M["lifts"]:
        ax.plot([lf["at"][0]], [lf["at"][1]], "s", color=C_LIFT, ms=5, zorder=10)
    # rail and halt
    pl = M["rail"]["polyline"]
    ax.plot([q[0] for q in pl], [q[2] for q in pl], color="#9fb2b6", lw=2.2, zorder=10)
    ax.plot([q[0] for q in pl], [q[2] for q in pl], color=C_BG, lw=0.8, ls=(0, (2, 3)), zorder=10)
    R(M["rail"]["halt"]["platform"], fc="none", ec=C_GLASS_E, lw=0.9, ls="--", zorder=10)
    # berths
    for b in M["berths"]:
        R(b["rect"], fc="none", ec=C_LIFT, lw=0.8, ls=":", zorder=10)
    # grid lots row 1 (E1, F1) and the canyon
    for cx in (-75.0, 75.0):
        R((cx - 60, cx + 60, 410.0, 530.0), fc="none", ec=C_NOTE, lw=0.6, ls=":", zorder=1)
    ax.text(-75, 470, "E1\n(120 m lot)", color=C_NOTE, fontsize=8, ha="center", va="center")
    ax.text(75, 470, "F1", color=C_NOTE, fontsize=8, ha="center", va="center")
    ax.text(0, 520, "E|F canyon\n(x 150 world)", color=C_NOTE, fontsize=7.5, ha="center")
    # letters
    lab = {"A": (0, 362), "B": (-150, 352), "C": (-200, 300), "D": (-115, 238), "E": (0, 200), "F": (60, 180),
           "G": (-150, 100), "H": (110, 136), "I": (LV["L6"]["outer"][0] + 7, -30), "J": (0, -25)}
    for lm in M["landmarks"]:
        x, z = lab[lm["key"]]
        ax.text(x, z, lm["key"], color=C_GLASS_E, fontsize=10, fontweight="bold", ha="center", va="center", zorder=12)
    # legend / notes
    ly0 = -420
    ax.text(-330, ly0 - 16, "THE GREAT STAIR  plan of the public levels (north up, the city south)", color=C_TXT,
            fontsize=11, ha="left")
    notes = ["A forecourt (L2)   B vault market (y 56, under A)   C market terrace (L3)   D Gate Walk (L4)",
             "E THE GLASS GATE (L4)   F boutique promenade (L4)   G North Hill halt (y 262)   H bathhouse (L5)",
             "I residents' lawn (L6)   J temple door (L7)        squares: lifts   small boxes: stair houses",
             "levels L2 / L3 / L4 shelf / L5 / L6 / summit L7 filled; thin outlines: the 23 garden ledges"]
    for i, n_ in enumerate(notes):
        ax.text(-330, ly0 + 2 + 13 * i, n_, color=C_NOTE, fontsize=8, ha="left")
    _scalebar(ax, 260, ly0 + 30, txt_dy=-12)
    ax.annotate("lift well L2-L4", xy=(-89, 300), xytext=(-260, 395), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("lift court L4-L6", xy=(89, 100), xytext=(250, 80), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("summit lift court L6-L7", xy=(70, 10), xytext=(250, 10), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("city bridge (L4) from F1", xy=(130, 330), xytext=(250, 380), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("high line, y 262", xy=(-120, 362), xytext=(-330, 440), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("THE GARDENS sign", xy=(180, 244), xytext=(250, 300), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("west berth", xy=(-200, 209), xytext=(-420, 200), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.annotate("stair band 60 m (scissor rows)", xy=(-20, 270), xytext=(-420, 255), color=C_TXT, fontsize=8,
                arrowprops=dict(arrowstyle="-", color=C_NOTE, lw=0.6), zorder=12)
    ax.text(0, -372, "N", color=C_TXT, fontsize=10, ha="center", fontweight="bold")
    ax.annotate("", xy=(0, -385), xytext=(0, -355), arrowprops=dict(arrowstyle="->", color=C_TXT, lw=1.0))
    ax.set_xlim(-440, 440)
    ax.set_ylim(545, -440)
    _save(fig, "stair_plan")
    plt.close(fig)


if __name__ == "__main__":
    ok = validate()
    draw_section()
    draw_plan()
    print("drawings:", os.path.join(OUT, "stair_section.png"), os.path.join(OUT, "stair_plan.png"))
    sys.exit(0 if ok else 1)
