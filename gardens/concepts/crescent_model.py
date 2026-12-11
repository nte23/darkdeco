#!/usr/bin/env python3
"""crescent_model.py -- THE GARDENS, concept D: THE CRESCENT (data + massing + checks + drawings).

    python gardens/concepts/crescent_model.py      validate() + crescent_section.(svg|png) + crescent_plan.(svg|png)

A horseshoe of hanging gardens cupping a lake of lit glass. The pyramid is hollowed into a U open
to the south (the city): stepped and battered outside, terraced like a Greek theatre inside, the
court floor at L3 filled by five glass barrel vaults (THE GLASS LAKE). A short square lift stem
stands at the centre of the horseshoe with bridges to the inner terraces; the north part of the
ring rises as a cavea (a theatre sector) to the rim at L6, where the temple looks south across
the glow to the city.

COORDINATES (binding, as cam.py): LOCAL metres, origin at the plan centre, x east, z SOUTH (+z is
the city side and the main front), y up in WORLD heights (L2 80, L3 144, L4 244, L5 316, L6 412).
Site: research option A, world centre (x 150, d 840): world x = local x + 150, world d = 840 - z.

GEOMETRY IN ONE IDEA. Everything round the court is generated from two things:
  * the U LINE uline(s): the court edge pushed out by s metres. The court is x -120..120 with
    the arms straight from the tips (z 230) to the arc centre (z 40) and a half-polygon of nine
    20-degree facets round the north (the facet on the axis faces due south). uline(s) is that
    line offset by s: every facet stays parallel, so terraces have one depth all round.
  * a PROFILE: the section as (s, y) points, from the court wall out to the plinth foot. The
    ring (both arms and the two shoulders) uses PROFILE_U, the cavea (the five facets between the
    radial cheek walls at theta 40 and 140 deg) uses PROFILE_S, which climbs on to the rim at L6.
Each profile edge swept along each U-line segment is one face; the terraces are the flat edges.
"""
from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = "C:/code/darkdeco/screenshots/gardens/_work"

# ---------------------------------------------------------------------------------------------
# city layers and the site
# ---------------------------------------------------------------------------------------------
LAYERS = {"L1": 0, "L2": 80, "L3": 144, "L4": 244, "L5": 316, "L6": 412, "L7": 480, "L8": 568}
L2, L3, L4, L5, L6 = 80.0, 144.0, 244.0, 316.0, 412.0
SITE_X, SITE_D = 150.0, 840.0          # world centre of the plan (x, d)
FOUND = -160.0                          # the solids stop here (lost in the deep haze from about -100)

CZ = 40.0          # z of the arc centre (the stem stands on it)
R0 = 120.0         # court half width = inner arc radius
ZT = 230.0         # z of the arm tips (the south mouth)
# U-line segment normals (deg, theta: 0 = east, 90 = north, 180 = west), W tip -> E tip
NORMALS = [180, 170, 150, 130, 110, 90, 70, 50, 30, 10, 0]
SEG_NAMES = ["W arm", "W facet 170", "NW facet 150", "cavea 130", "cavea 110", "cavea axis 90",
             "cavea 70", "cavea 50", "NE facet 30", "E facet 10", "E arm"]
U_SEGS = [0, 1, 2, 8, 9, 10]        # the ring: arms and shoulders, rim at L5
S_SEGS = [3, 4, 5, 6, 7]            # the cavea, between the cheeks at theta 140 and 40
CHEEK_DEG = (40.0, 140.0)


def to_world(x, z):
    return (x + SITE_X, SITE_D - z)


def uline(s):
    """the court edge offset by s: 12 points (x, z), 11 segments, W tip -> E tip"""
    r = R0 + s
    pts = [(-r, ZT)]
    for a, b in zip(NORMALS[:-1], NORMALS[1:]):
        m, half = (a + b) / 2.0, (a - b) / 2.0
        rr = r / math.cos(math.radians(half))
        pts.append((rr * math.cos(math.radians(m)), CZ - rr * math.sin(math.radians(m))))
    pts.append((r, ZT))
    return pts


def seg_normal(i):
    a = math.radians(NORMALS[i])
    return (math.cos(a), -math.sin(a))            # (x, z), outward from the court


def seg_len(s, i):
    p = uline(s)
    return math.dist(p[i], p[i + 1])


def ltot(s, segs=range(11)):
    return sum(seg_len(s, i) for i in segs)


def along(s, t):
    """point (x, z) and segment index at distance t from the W tip along uline(s)"""
    p = uline(s)
    for i in range(11):
        L = math.dist(p[i], p[i + 1])
        if t <= L or i == 10:
            k = min(max(t / L, 0.0), 1.0) if L > 0 else 0.0
            return (p[i][0] + (p[i + 1][0] - p[i][0]) * k, p[i][1] + (p[i + 1][1] - p[i][1]) * k), i
        t -= L
    return p[-1], 10


def t_of_vertex(s, k):
    """distance along uline(s) from the W tip to vertex k (0..11)"""
    p = uline(s)
    return sum(math.dist(p[i], p[i + 1]) for i in range(k))


def cheek_pt(s, deg):
    r = (R0 + s) / math.cos(math.radians(10.0))
    a = math.radians(deg)
    return (r * math.cos(a), CZ - r * math.sin(a))


# ---------------------------------------------------------------------------------------------
# the section: terraces inside, battered steps outside
# ---------------------------------------------------------------------------------------------
# inner terraces round the whole U (id, y, depth): main promenades and garden ledges
INNER = [("I244", L4, 20.0), ("I262", L4 + 18, 10.0), ("I280", L4 + 36, 16.0), ("I298", L4 + 54, 10.0),
         ("I316", L5, 16.0)]
CREST = 14.0                       # on the ring the L5 floor runs on, 14 m more, to the crest edge
CAVEA = [("I340", L5 + 24, 10.0), ("I364", L5 + 48, 14.0), ("I388", L5 + 72, 10.0), ("R412", L6, 60.0)]
OUTER_U = [("O280", L4 + 36, 20.0), ("O244", L4, 20.0), ("O194", 194.0, 20.0), ("O144", L3, 20.0),
           ("O80", L2, 20.0)]
BATTER_U = 0.20                    # outer steps of the ring: 0.2 m in per m of rise (about 79 deg)
OUTER_S = [("B364", L5 + 48, 14.0), ("B316", L5, 14.0), ("B244", L4, 14.0), ("B144", L3, 14.0),
           ("B80", L2, 14.0)]
BATTER_S = 0.12                    # the cavea's back (north) is steeper
PLINTH_BATTER = (0.10, 0.06)       # below L2 to FOUND: ring, cavea


def _profile(inner, top_extra, outer, batter, plinth_b):
    pr = [(0.0, L3)]
    s = 0.0
    floors = []
    for (fid, y, dep) in inner:
        pr.append((s, y))
        d = dep + (top_extra if fid == inner[-1][0] else 0.0)
        floors.append((fid, y, s, s + d))
        s += d
        pr.append((s, y))
    y_prev = inner[-1][1]
    for (fid, y, dep) in outer:
        s += (y_prev - y) * batter
        pr.append((s, y))
        floors.append((fid, y, s, s + dep))
        s += dep
        pr.append((s, y))
        y_prev = y
    s += (y_prev - FOUND) * plinth_b
    pr.append((s, FOUND))
    return pr, floors


PROFILE_U, FLOORS_U = _profile(INNER, CREST, OUTER_U, BATTER_U, PLINTH_BATTER[0])
PROFILE_S, FLOORS_S = _profile(INNER + CAVEA, 0.0, OUTER_S, BATTER_S, PLINTH_BATTER[1])


def prof_at(prof, s, side=+1):
    """height of the profile's top surface at offset s (side +1: just beyond s, -1: just before)"""
    se = s + 1e-6 * side
    best = None
    for (s0, y0), (s1, y1) in zip(prof[:-1], prof[1:]):
        if s1 > s0 and s0 <= se <= s1:
            best = y0 + (y1 - y0) * (se - s0) / (s1 - s0)
    return best


W_SEGS, E_SEGS = [0, 1, 2], [8, 9, 10]


def floor_s(fid):
    """(s0, s1, y, segs) of a profile floor (outer ring floors come as O280_W / O280_E ...)"""
    if fid[-2:] in ("_W", "_E") and fid.startswith("O"):
        s0, s1, y, _ = floor_s(fid[:-2])
        return s0, s1, y, (W_SEGS if fid.endswith("_W") else E_SEGS)
    for f in FLOORS_S:
        if f[0] == fid:
            if fid in ("I244", "I262", "I280", "I298"):
                return f[2], f[3], f[1], list(range(11))
            if fid == "I316":
                return f[2], f[3], f[1], list(range(11))
            return f[2], f[3], f[1], S_SEGS
    for f in FLOORS_U:
        if f[0] == fid:
            return f[2], f[3], f[1], U_SEGS
    raise KeyError(fid)


def strip_quads(s0, s1, segs):
    a, b = uline(s0), uline(s1)
    return [[a[i], a[i + 1], b[i + 1], b[i]] for i in segs]


def poly_area(q):
    return 0.5 * abs(sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in range(len(q))))


# ---------------------------------------------------------------------------------------------
# the parts that are not on the profile
# ---------------------------------------------------------------------------------------------
STEM_H = 19.0                                  # the stem is 38 x 38 m
STEM = dict(x0=-STEM_H, x1=STEM_H, z0=CZ - STEM_H, z1=CZ + STEM_H, y0=L3, ring=L5, top=L5 + 14.0,
            plinth=(L5 + 14.0, L5 + 18.0), statue_top=L5 + 36.0)
SLOT_Z = CZ - STEM_H + 9.2                     # lift slots in the north half of the E and W faces
BR_Z = (CZ + 4.0, CZ + 18.0)                   # the E/W bridges land on the south half (z 44..58)
VAULT_X = [-120.0, -72.0, -24.0, 24.0, 72.0, 120.0]
VAULT_R = 24.0                                 # half width of a vault (48 m bays)
VAULT_RISE = 60.0                              # a tall half-ellipse: springs at 168, crown at 228
VAULT_SPRING = 168.0                           # crowns at 228, 16 m under the L4 promenade


def vault_pt(xc, a, grow=0.0):
    """point (x, y) on the vault section at angle a (0 = east springing, pi/2 = crown)"""
    return (xc + (VAULT_R + grow) * math.cos(a), VAULT_SPRING + (VAULT_RISE + grow) * math.sin(a))


def vault_arc_len():
    a, b = VAULT_R, VAULT_RISE
    return math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b))) / 2.0
GLASS_S = 200.0                                # south gables


def vault_north(i):
    xa, xb = VAULT_X[i], VAULT_X[i + 1]
    xm = max(abs(xa), abs(xb))
    if xm >= R0 - 1e-6:
        return CZ                              # the outer vaults stop where the arc begins
    return CZ - math.sqrt(R0 * R0 - xm * xm) + 4.0


HALT = dict(x0=-12.0, x1=12.0, y=L4 + 18.0, z0=ZT, z_platform=ZT + 90.0, z_end=345.0,
            piers=[(256.0, 264.0, L3), (304.0, 312.0, L2)])
MOUTH = dict(x0=-(R0 + 30.0), x1=R0 + 30.0, z0=ZT - 16.0, z1=ZT, y=L4 + 18.0)   # the halt bridge across the mouth
TEMPLE = dict(x0=-40.0, x1=40.0, z0=CZ - (R0 + 106.0 + 59.0), z1=CZ - (R0 + 106.0 + 19.0), y0=L6, y1=L6 + 56.0)
HALL = dict(x0=-9.0, x1=9.0, s0=90.0, s1=112.0, y0=L5 + 48.0, y1=L6)      # the Temple Stair hall
TONGUE = dict(x0=-120.0, x1=120.0, z0=ZT, z1=ZT + 60.0, y0=L2, y1=L3)       # the L3 forecourt
L2_SOUTH = dict(x0=-(R0 + FLOORS_U[-1][3]), x1=R0 + FLOORS_U[-1][3], z0=ZT, z1=ZT + 92.0)
CITY_BRIDGE = dict(x0=122.0, x1=138.0, z0=ZT, z1=375.0, y=L4, pier=(292.0, 300.0))


# ---------------------------------------------------------------------------------------------
# stairs: runs cut half into a riser and half on the terrace below, rising along the riser
# ---------------------------------------------------------------------------------------------
TREAD_MAIN, RISER_MAX = 0.37, 0.158
STAIR_W = 7.0                                 # 1 m solid outer wall + 6 m clear, half in the riser


def flight_plan(rise, tread=TREAD_MAIN, max_risers=18, riser_cap=0.158):
    """split a rise into equal flights of <= max_risers risers of <= riser_cap m"""
    n_r = math.ceil(rise / riser_cap)
    n_f = math.ceil(n_r / max_risers)
    per = math.ceil(n_r / n_f)
    r = rise / (per * n_f)
    run = (per - 1) * tread
    return dict(flights=n_f, risers=per, riser=r, rise=rise / n_f, run=run, slope=math.degrees(math.atan2(rise / n_f, run)))


def run_layout(s_r, t_start, direction, rise, y0, landing, tread=TREAD_MAIN):
    """flights of a run along uline(s_r) starting at t_start, going +1 (eastward) or -1.
    A flight never straddles a U-line vertex: it waits on a longer landing at the vertex.
    -> list of (t_foot, t_head, y_foot, y_head, seg) and the plan dict"""
    fp = flight_plan(rise, tread)
    verts = [t_of_vertex(s_r, k) for k in range(12)]
    out = []
    t = t_start
    y = y0
    for k in range(fp["flights"]):
        a, b = sorted((t, t + direction * fp["run"]))
        for v in verts[1:-1]:
            if a + 1e-6 < v < b - 1e-6:
                t = v + (1.0 if direction > 0 else -1.0)      # start past the vertex
                break
        th = t + direction * fp["run"]
        _, seg = along(s_r, (t + th) / 2.0)
        out.append((t, th, y, y + fp["rise"], seg))
        y += fp["rise"]
        t = th + direction * landing
    return out, fp


def _tip_t(s, side, back):
    """t on uline(s) `back` metres north of the arm tip (side -1 west, +1 east)"""
    return back if side < 0 else ltot(s) - back


def make_runs():
    runs = []
    # the arm stairs: one continuous diagonal per arm, rising north from the mouth (4 runs of 18 m)
    for side, tag in ((-1, "W"), (1, "E")):
        direction = 1 if side < 0 else -1              # toward the north = toward the middle of the line
        back = 15.0
        risers = [(20.0, L4, "I244", "I262"), (30.0, L4 + 18, "I262", "I280"), (46.0, L4 + 36, "I280", "I298"),
                  (56.0, L4 + 54, "I298", "I316")]
        for k, (s_r, y0, f0, f1) in enumerate(risers):
            t0 = _tip_t(s_r, side, back)
            fl, fp = run_layout(s_r, t0, direction, 18.0, y0, 4.0)
            runs.append(dict(id="ARM_%s%d" % (tag, k + 1), group="ARM STAIR " + tag, kind="open run",
                             riser_s=s_r, frm=f0, to=f1, y0=y0, y1=y0 + 18.0, t0=t0, t1=fl[-1][1], dir=direction,
                             flights=fl, plan=fp, width=6.0, landing=4.0))
            # the next run starts where this one ends (same z on the arm)
            end_pt, _ = along(s_r, fl[-1][1])
            back = ZT - end_pt[1]
    # the cavea: a chevron (two runs per side) converging on the axis landing at L5+48
    for side, tag in ((-1, "W"), (1, "E")):
        for k, (s_r, y0, f0, f1) in enumerate([(72.0, L5, "I316", "I340"), (82.0, L5 + 24, "I340", "I364")]):
            mid = ltot(s_r) / 2.0
            fp = flight_plan(24.0, 0.38)
            L = fp["flights"] * fp["run"] + (fp["flights"] - 1) * 3.5
            if k == 0:
                t_head = mid + side * 82.0
            else:
                t_head = mid + side * 3.5
            t0 = t_head + side * L
            direction = -side
            for _ in range(6):                     # shift the run until its head lands on the target
                fl, fp = run_layout(s_r, t0, direction, 24.0, y0, 3.5, tread=0.38)
                t0 += t_head - fl[-1][1]
            runs.append(dict(id="CAVEA_%s%d" % (tag, k + 1), group="CAVEA CHEVRON " + tag, kind="open run",
                             riser_s=s_r, frm=f0, to=f1, y0=y0, y1=y0 + 24.0, t0=t0, t1=fl[-1][1], dir=direction,
                             flights=fl, plan=fp, width=6.0, landing=3.5))
    return runs


RUNS = make_runs()


def hall(id_, where, levels, width, kind="stair hall", tread=0.30, max_risers=18, note=""):
    """a stair hall (dog-leg flights inside a solid hall, a door at every level)"""
    fl = []
    total = 0
    for a, b in zip(levels[:-1], levels[1:]):
        fp = flight_plan(b[1] - a[1], tread, max_risers)
        fl.append(dict(frm=a[0], to=b[0], y0=a[1], y1=b[1], **fp))
        total += fp["flights"]
    return dict(id=id_, kind=kind, where=where, width=width, legs=fl, flights=total, note=note)


HALLS = [
    hall("TEMPLE_STAIR", "cavea axis, x -9..9, s 90..112 (z -170..-192): opens on the axis landing at L5+48, "
         "on the L5+72 ledge to both sides, and through the rim floor at L6", [("I364", L5 + 48), ("I388", L5 + 72),
                                                                              ("R412", L6)], 6.0, tread=0.38,
         note="main flights, 23.7 deg"),
    hall("TIP_STAIR_W", "west arm tip, x -136..-120, z 200..230: doors on the L2 market, the mouth court, the L4 promenade, "
         "a corridor to the 262 lane", [("L2S", L2), ("P144", L3), ("I244", L4), ("I262", L4 + 18)], 5.0),
    hall("TIP_STAIR_E", "east arm tip, x 120..136, z 200..230 (mirror)", [("L2S", L2), ("P144", L3), ("I244", L4), ("I262", L4 + 18)], 5.0),
    hall("OUTER_STAIR_W", "inside the west arm at z 100..118, corridors to each outer step and up to the crest",
         [("L2S", L2), ("O144_W", L3), ("O194_W", 194.0), ("O244_W", L4), ("O280_W", L4 + 36), ("I316", L5)], 4.0),
    hall("OUTER_STAIR_E", "inside the east arm at z 100..118 (mirror)",
         [("L2S", L2), ("O144_E", L3), ("O194_E", 194.0), ("O244_E", L4), ("O280_E", L4 + 36), ("I316", L5)], 4.0),
]

# ---------------------------------------------------------------------------------------------
# lifts (all two-stop expresses on plain vertical faces; the level-link module's spec keys)
# ---------------------------------------------------------------------------------------------
LIFT_V = 10.0


def _lift(id_, name, at, normal, stops, face, face_plain, ramp, cam_side, note):
    dist = abs(stops[1][1] - stops[0][1])
    v = LIFT_V if dist >= LIFT_V * ramp else dist / ramp
    return dict(id=id_, name=name, at=at, normal=normal, stops=[dict(floor=f, y=y, front=d) for (f, y, d) in stops],
                face=face, face_plain_m=face_plain, slot=(3.4, 2.8), cab=(2.6, 3.1, 2.3), speed=LIFT_V, ramp=ramp,
                travel_s=round(dist / v + ramp, 1), camera=dict(out=26.0, side=cam_side, rise=0.8, lag=0.8), note=note)


_cheek_e = cheek_pt(130.0, 40.0)
_cheek_w = cheek_pt(130.0, 140.0)
_cn_e = (math.sin(math.radians(40.0)), math.cos(math.radians(40.0)))
_cn_w = (-math.sin(math.radians(140.0)), -math.cos(math.radians(140.0)))
LIFTS = [
    _lift("STEM_W", "PALM LIFT", (-STEM_H, SLOT_Z), (-1, 0), [("P144", L3, 30.0), ("STEM244", L4, 6.0)],
          "stem west face, north half (z %.0f..%.0f)" % (CZ - STEM_H, CZ - STEM_H + 18.4), 18.4, 3.0, -9.0,
          "from the stem garden on the palm floor to the west gallery of the stem at L4"),
    _lift("STEM_S", "STEM EXPRESS", (0.0, CZ + STEM_H), (0, 1), [("P144", L3, 100.0), ("STEM316", L5, 6.5)],
          "stem south face, on the axis (faces the city)", 2 * STEM_H, 3.0, 9.0,
          "rises past the palm crowns and out through the glass to the L5 ring under the clock; the cab is seen "
          "from the city through the mouth"),
    _lift("TIP_W", "WEST HORN LIFT", (-(R0 + 71.0), ZT), (0, 1), [("L2S", L2, 32.0), ("HORN_W", L5, 6.5)],
          "west arm tip face (z 230), the crest column x -206..-176, plain from L2 to L5", 30.0, 4.0, -9.0,
          "from the Lower Market to the West Horn"),
    _lift("TIP_E", "EAST HORN LIFT", (R0 + 71.0, ZT), (0, 1), [("L2S", L2, 32.0), ("HORN_E", L5, 6.5)],
          "east arm tip face (mirror)", 30.0, 4.0, 9.0, "from the Lower Market to the East Horn"),
    _lift("CHEEK_W", "WEST CHEEK LIFT", _cheek_w, _cn_w, [("O244_W", L4, 40.0), ("CHEEKBAL_W", L6, 6.5)],
          "west cheek wall (theta 140), s 120..140, plain from L4 to L6", 20.0, 3.0, -9.0,
          "from the outer L4 step (via the West Arcade) to a balcony gate on the rim"),
    _lift("CHEEK_E", "EAST CHEEK LIFT", _cheek_e, _cn_e, [("O244_E", L4, 40.0), ("CHEEKBAL_E", L6, 6.5)],
          "east cheek wall (theta 40), mirror", 20.0, 3.0, 9.0, "the quick way from the city bridge to the temple"),
    _lift("MARKET", "MARKET LIFT", (-40.0, TONGUE["z1"]), (0, 1), [("L2S", L2, 32.0), ("F144", L3, 8.0)],
          "south face of the forecourt tongue (z 290), x -40", 64.0, 3.0, -9.0,
          "Lower Market (L2) to the forecourt (L3)"),
]

# ---------------------------------------------------------------------------------------------
# bridges
# ---------------------------------------------------------------------------------------------
BRIDGES = [
    dict(id="CITY", name="NORTH HILL BRIDGE", y=L4, x0=CITY_BRIDGE["x0"], x1=CITY_BRIDGE["x1"], z0=ZT, z1=375.0,
         width=16.0, frm="CITY (F1, world d 465)", to="I244", note="arrival on foot; lands on the east tip of the Glass Promenade"),
    dict(id="W4", name="WEST STEM BRIDGE", y=L4, x0=-R0, x1=-STEM_H - 6.0, z0=BR_Z[0], z1=BR_Z[1], width=14.0,
         frm="I244", to="STEM244", note=""),
    dict(id="E4", name="EAST STEM BRIDGE", y=L4, x0=STEM_H + 6.0, x1=R0, z0=BR_Z[0], z1=BR_Z[1], width=14.0,
         frm="I244", to="STEM244", note=""),
    dict(id="N4", name="NORTH STEM BRIDGE", y=L4, x0=-7.0, x1=7.0, z0=CZ - R0, z1=CZ - STEM_H, width=14.0,
         frm="STEM244", to="I244", note="on the axis, from the stem hall to the cavea foot"),
    dict(id="W5", name="WEST HIGH BRIDGE", y=L5, x0=-(R0 + 56.0), x1=-STEM_H - 6.5, z0=BR_Z[0], z1=BR_Z[1],
         width=14.0, frm="I316", to="STEM316", note=""),
    dict(id="E5", name="EAST HIGH BRIDGE", y=L5, x0=STEM_H + 6.5, x1=R0 + 56.0, z0=BR_Z[0], z1=BR_Z[1], width=14.0,
         frm="I316", to="STEM316", note=""),
    dict(id="HALT", name="NORTH HILL HALT (high line, y 262)", y=L4 + 18, x0=HALT["x0"], x1=HALT["x1"],
         z0=HALT["z0"], z1=HALT["z_end"], width=24.0, frm="CITY (rail)", to="HALT262",
         note="terminus in the mouth: one track between two platforms, 90 m under a low canopy, on piers over the forecourt"),
    dict(id="MOUTH", name="THE MOUTH BRIDGE (halt concourse, y 262)", y=L4 + 18, x0=MOUTH["x0"], x1=MOUTH["x1"],
         z0=MOUTH["z0"], z1=MOUTH["z1"], width=16.0, frm="I262", to="HALT262",
         note="spans the mouth from the west to the east 262 lane; the halt platform meets it in the middle"),
]


def bridge_len(b):
    return max(b["x1"] - b["x0"], b["z1"] - b["z0"])


# ---------------------------------------------------------------------------------------------
# floors (every public walkable floor)
# ---------------------------------------------------------------------------------------------
def _hall_floor(id_, name, y, quads, use, depth, kind="floor"):
    return dict(id=id_, name=name, y=y, quads=quads, use=use, depth=depth, kind=kind)


def make_floors():
    F = []
    names = {"I244": ("THE GLASS PROMENADE", "shops and cafes over the glass; the main street; bridges to the stem"),
             "I262": ("the 262 garden lane", "ledge: garden flats with private planters, kiosks at the stair landings"),
             "I280": ("THE UPPER PROMENADE", "cafes, bookshop, florist, gallery; flats above"),
             "I298": ("the 298 garden lane", "ledge: garden flats"),
             "I316": ("THE GARDEN WALK", "apartments with deep planted loggias; on the ring the crest walk to the Horns; berths"),
             "I340": ("the 340 cavea lane", "ledge: cavea flats"),
             "I364": ("THE CAVEA TERRACE", "the axis landing, wine bar, doctor, benches under pergolas"),
             "I388": ("the 388 cavea lane", "ledge: cavea flats"),
             "R412": ("THE RIM", "the temple, its terrace restaurant, fan-palm lawns, pergola walks, two berths"),
             "O280": ("outer 280 step", "quiet garden flats, private gardens"),
             "O244": ("outer L4 step", "the school, garden flats, the cheek lifts, the arcade mouths"),
             "O194": ("outer 194 step", "garden flats, allotments"),
             "O144": ("outer L3 step", "service yard, workshops, allotments"),
             "O80": ("outer L2 step", "joins the Lower Market at the tips")}
    for fid, (nm, use) in names.items():
        for sub in ((fid + "_W", fid + "_E") if fid.startswith("O") else (fid,)):
            s0, s1, y, segs = floor_s(sub)
            quads = strip_quads(s0, s1, segs)
            nm2 = nm + (" (west)" if sub.endswith("_W") else " (east)" if sub.endswith("_E") else "")
            f = _hall_floor(sub, nm2, y, quads, use, s1 - s0 if fid != "I316" else 16.0)
            f["s"] = (s0, s1)
            F.append(f)
    # palm floor (court floor under the glass and the open fern courts), forecourt, L2 south
    arc = uline(0.0)
    court = [[(-R0, ZT), (-R0, CZ), (R0, CZ), (R0, ZT)], [arc[1], arc[2], arc[3], arc[4], arc[5], arc[6], arc[7],
                                                          arc[8], arc[9], arc[10]]]
    F.append(_hall_floor("P144", "THE PALM FLOOR", L3, court, "the jungle under the glass, the lake, the tea pavilion, "
                         "the stem garden, the fern courts, the gable market", 240.0))
    T = TONGUE
    F.append(_hall_floor("F144", "THE FORECOURT", L3, [[(T["x0"], T["z0"]), (T["x1"], T["z0"]), (T["x1"], T["z1"]),
                                                       (T["x0"], T["z1"])]], "newsstand, flower kiosks, the gable doors",
                         60.0))
    S = L2_SOUTH
    F.append(_hall_floor("L2S", "THE LOWER MARKET", L2,
                         [[(S["x0"], S["z0"]), (T["x0"], S["z0"]), (T["x0"], S["z1"]), (S["x0"], S["z1"])],
                          [(T["x1"], S["z0"]), (S["x1"], S["z0"]), (S["x1"], S["z1"]), (T["x1"], S["z1"])],
                          [(T["x0"], T["z1"]), (T["x1"], T["z1"]), (T["x1"], S["z1"]), (T["x0"], S["z1"])]],
                         "awning stalls, the low-line stop (optional), lifts up", 32.0))
    st = STEM
    g = 6.0
    F.append(_hall_floor("STEM244", "the stem hall and galleries (L4)", L4,
                         [[(st["x0"] - g, st["z0"]), (st["x0"], st["z0"]), (st["x0"], st["z1"]), (st["x0"] - g, st["z1"])],
                          [(st["x0"] + 4, st["z0"] + 8), (st["x1"] - 4, st["z0"] + 8), (st["x1"] - 4, st["z1"] - 8), (st["x0"] + 4, st["z1"] - 8)],
                          [(st["x1"], BR_Z[0] - 3), (st["x1"] + g, BR_Z[0] - 3), (st["x1"] + g, st["z1"]), (st["x1"], st["z1"])]],
                         "palm-lift landing on the west gallery, the stem hall (a lit crossing of the three L4 bridges)", 6.0))
    g5 = 6.5
    F.append(_hall_floor("STEM316", "the stem ring (L5)", L5,
                         [[(st["x0"] - g5, st["z0"] - g5), (st["x1"] + g5, st["z0"] - g5), (st["x1"] + g5, st["z0"]), (st["x0"] - g5, st["z0"])],
                          [(st["x0"] - g5, st["z1"]), (st["x1"] + g5, st["z1"]), (st["x1"] + g5, st["z1"] + g5), (st["x0"] - g5, st["z1"] + g5)],
                          [(st["x0"] - g5, st["z0"]), (st["x0"], st["z0"]), (st["x0"], st["z1"]), (st["x0"] - g5, st["z1"])],
                          [(st["x1"], st["z0"]), (st["x1"] + g5, st["z0"]), (st["x1"] + g5, st["z1"]), (st["x1"], st["z1"])]],
                         "lift landing, a ring walk round the stem under the clock, bridge heads", 6.5))
    F.append(_hall_floor("HALT262", "NORTH HILL HALT", L4 + 18, [[(HALT["x0"], HALT["z0"]), (HALT["x1"], HALT["z0"]),
                                                                 (HALT["x1"], HALT["z_platform"]), (HALT["x0"], HALT["z_platform"])]],
                         "two side platforms under a low canopy, kiosk, the Mouth Bridge concourse", 9.0))
    for side, tag in ((-1, "W"), (1, "E")):
        x = side * (R0 + 71.0)
        F.append(_hall_floor("HORN_" + tag, "%s HORN balcony" % ("WEST" if side < 0 else "EAST"), L5,
                             [[(x - 10, ZT), (x + 10, ZT), (x + 10, ZT + 6.5), (x - 10, ZT + 6.5)]],
                             "lift landing on the tip face, opens on the Horn garden", 6.5))
        c = _cheek_w if side < 0 else _cheek_e
        n = _cn_w if side < 0 else _cn_e
        tvec = (-n[1], n[0])
        q = [(c[0] + tvec[0] * k1 + n[0] * k2, c[1] + tvec[1] * k1 + n[1] * k2) for (k1, k2) in
             ((-10, 0), (10, 0), (10, 6.5), (-10, 6.5))]
        F.append(_hall_floor("CHEEKBAL_" + tag, "%s CHEEK GATE balcony" % ("WEST" if side < 0 else "EAST"), L6, [q],
                             "lift landing; a gate through the cheek wall on to the rim", 6.5))
        ax = side * (R0 + 20.0)
        F.append(_hall_floor("ARCADE_" + tag, "%s ARCADE" % ("WEST" if side < 0 else "EAST"), L4, [],
                             "covered shopping arcade 12 m wide, 8 m high, through the shoulder from the Glass "
                             "Promenade to the outer L4 step (theta %d)" % (150 if side < 0 else 30), 12.0, kind="arcade"))
    T_ = TEMPLE
    F.append(_hall_floor("TEMPLE", "THE TEMPLE (garden hall, loggia restaurant)", L6,
                         [[(T_["x0"], T_["z0"]), (T_["x1"], T_["z0"]), (T_["x1"], T_["z1"]), (T_["x0"], T_["z1"])]],
                         "public garden hall of rare plants, the loggia restaurant facing south", 40.0, kind="hall"))
    return F


FLOORS = make_floors()
FLOOR_BY = {f["id"]: f for f in FLOORS}


def arcade_len():
    # through the shoulder at theta 30/150: from the I244 riser (s 20) to the outer L4 step (s 120.4)
    return FLOORS_U[1][2] - 20.0


# ---------------------------------------------------------------------------------------------
# shops, homes, gardens
# ---------------------------------------------------------------------------------------------
SHOP_W = {"cafe": 14, "baker": 8, "florist": 8, "bookshop": 10, "tailor": 8, "chemist": 8, "grocer": 12,
          "hatter": 6, "records": 8, "stationer": 6, "wine": 8, "haberdasher": 8, "barber": 6, "bank": 14,
          "post office": 12, "doctor": 8, "dentist": 8, "toys": 8, "delicatessen": 10, "tea room": 12, "shoes": 8,
          "gallery": 12, "travel agent": 8, "cinema": 26, "watchmaker": 6, "photographer": 8, "music school": 12}
CYCLE_244 = ["cafe", "baker", "florist", "chemist", "tailor", "bookshop", "grocer", "hatter", "wine", "cafe",
             "delicatessen", "shoes", "stationer", "records", "haberdasher", "barber", "toys", "cafe", "watchmaker",
             "photographer", "post office", "bank", "dentist", "doctor"]
CYCLE_280 = ["cafe", "bookshop", "florist", "gallery", "tea room", "travel agent", "cafe", "music school", "wine",
             "records", "cafe", "photographer"]


def _shop_runs(fid, s_back, cycle, cluster=(3, 4), gap=(14, 22), keep_out=(), extra_first=None, seed=0):
    """shopfronts along the riser behind floor fid (at offset s_back): clusters of shops with
    gaps (flat entrances, gardens). keep_out: (t0, t1) along uline(s_back) with no shops."""
    import random
    rs = random.Random(seed)
    Ltot = ltot(s_back)
    t = 8.0
    ci = 0
    shops = []
    first = list(extra_first or [])
    while t < Ltot - 8.0:
        n = rs.randint(*cluster)
        for _ in range(n):
            kind = first.pop(0) if first else cycle[ci % len(cycle)]
            if not first:
                ci += 1
            w = SHOP_W[kind]
            if t + w > Ltot - 8.0:
                break
            if any(a - 2 < t + w and t < b + 2 for a, b in keep_out):
                t = max(b for a, b in keep_out if a - 2 < t + w and t < b + 2) + 4.0
                continue
            p0, seg0 = along(s_back, t)
            p1, seg1 = along(s_back, t + w)
            shops.append(dict(floor=fid, kind=kind, t0=round(t, 1), t1=round(t + w, 1), p0=p0, p1=p1, seg=seg0, w=w))
            t += w
        t += rs.uniform(*gap)
    return shops


def _keep_out_runs(s_back):
    ko = []
    for r in RUNS:
        if abs(r["riser_s"] - s_back) < 1e-6:
            a, b = sorted((r["t0"], r["t1"]))
            ko.append((a, b))
    # arcade mouths at theta 30 / 150 (centre of the shoulder facets), 14 m
    for k in (2, 8):
        p = uline(s_back)
        tm = t_of_vertex(s_back, k) + math.dist(p[k], p[k + 1]) / 2.0
        ko.append((tm - 7.0, tm + 7.0))
    return ko


def make_shops():
    shops = []
    shops += _shop_runs("I244", 20.0, CYCLE_244, keep_out=_keep_out_runs(20.0), seed=4,
                        extra_first=["cafe", "florist", "cinema"])
    shops += _shop_runs("I280", 46.0, CYCLE_280, cluster=(2, 3), gap=(30, 46), keep_out=_keep_out_runs(46.0), seed=9)
    # the two shoulder arcades: both sides, 80 m of the 100 m each side
    for tag in ("W", "E"):
        kinds = ["cafe", "grocer", "baker", "chemist", "shoes", "haberdasher", "stationer", "barber", "delicatessen",
                 "photographer", "wine", "florist"]
        t = 0.0
        k = 0
        for side in (0, 1):
            t = 6.0
            while t < 80.0:
                kind = kinds[(k + side * 5) % len(kinds)]
                w = SHOP_W[kind]
                shops.append(dict(floor="ARCADE_" + tag, kind=kind, t0=t, t1=t + w, p0=None, p1=None, seg=None, w=w))
                t += w + 1.0
                k += 1
    # small places
    for fid, kind in (("P144", "tea room"), ("P144", "florist"), ("P144", "cafe"), ("F144", "stationer"),
                      ("F144", "florist"), ("HALT262", "stationer"), ("R412", "cafe"), ("I364", "wine"),
                      ("I364", "doctor"), ("I316", "cafe"), ("I316", "cafe")):
        shops.append(dict(floor=fid, kind=kind, t0=0, t1=SHOP_W[kind], p0=None, p1=None, seg=None, w=SHOP_W[kind]))
    return shops


SHOPS = make_shops()
STALLS = {"P144": 24, "L2S": 60}                    # market stalls (awning stalls, not shopfronts)


def make_homes():
    """bands of flats in the riser walls: (where, storeys, frontage per flat, share)"""
    bands = []

    def add(where, s_line, segs, rise, shop_ground, frontage, share, note):
        L = sum(seg_len(s_line, i) for i in segs)
        storeys = int(rise // 3.6) - (1 if shop_ground else 0)
        n = int(L * storeys / frontage * share)
        bands.append(dict(where=where, length_m=round(L), storeys=storeys, homes=n, note=note))

    allsegs = list(range(11))
    add("inner riser 244-262 (behind the Glass Promenade)", 20.0, allsegs, 18, True, 12.0, 0.8, "flats over the shops")
    add("inner riser 262-280 (on the 262 lane)", 30.0, allsegs, 18, False, 12.0, 0.8, "garden flats, a planter each")
    add("inner riser 280-298 (behind the Upper Promenade)", 46.0, allsegs, 18, True, 12.0, 0.8, "flats over cafes")
    add("inner riser 298-316 (on the 298 lane)", 56.0, allsegs, 18, False, 12.0, 0.8, "garden flats")
    for s_line, lo in ((72.0, 316), (82.0, 340), (96.0, 364), (106.0, 388)):
        add("cavea riser %d-%d" % (lo, lo + 24), s_line, S_SEGS, 24, s_line == 82.0, 14.0, 0.8,
            "cavea flats with deep planted loggias")
    # outer battered steps (the ring only; the cavea's back is service and private gardens)
    o = FLOORS_U
    add("outer step 316-280", o[0][2], U_SEGS, 36, False, 16.0, 0.6, "quiet flats with private gardens")
    add("outer step 280-244", o[1][2], U_SEGS, 36, False, 16.0, 0.6, "quiet flats, the school (west)")
    add("outer step 244-194", o[2][2], U_SEGS, 50, False, 16.0, 0.4, "flats in the upper half, stores below")
    return bands


HOMES = make_homes()


def make_gardens():
    G = []

    def planter(fid, s_edge, segs, w, kind, note=""):
        L = sum(seg_len(s_edge, i) for i in segs)
        G.append(dict(floor=fid, kind=kind, length_m=round(L), width=w, area=round(L * w), note=note))

    allsegs = list(range(11))
    planter("I244", 0.0, allsegs, 3.0, "parapet planter: fan palms, ferns, vines over the glass")
    planter("I262", 20.0, allsegs, 2.0, "private planters of the garden flats")
    planter("I280", 30.0, allsegs, 3.0, "parapet planter: palms, red flowers, vines")
    planter("I298", 46.0, allsegs, 2.0, "private planters")
    planter("I316", 56.0, allsegs, 3.0, "parapet planter")
    G.append(dict(floor="I316", kind="loggia beds and pergolas", length_m=round(ltot(60.0)), width=5.0,
                  area=round(ltot(60.0) * 5.0), note="beds before the loggias, pergolas every 40 m"))
    for fid, s_edge in (("I340", 72.0), ("I388", 96.0)):
        planter(fid, s_edge, S_SEGS, 2.0, "private planters")
    planter("I364", 82.0, S_SEGS, 4.0, "parapet planter and benches")
    for tag in ("W", "E"):
        G.append(dict(floor="I316", kind="grove: THE %s HORN" % ("WEST" if tag == "W" else "EAST"), length_m=60,
                      width=30.0, area=1800, note="the biggest palms (28-34 m), lookout over the haze canyon"))
    rim = sum(poly_area(q) for q in FLOOR_BY["R412"]["quads"]) - 80 * 60
    G.append(dict(floor="R412", kind="fan-palm lawns, pergola walks, two basins", length_m=0, width=0,
                  area=round(rim * 0.6), note="the rim either side of the temple"))
    glass = sum((VAULT_X[i + 1] - VAULT_X[i]) * (GLASS_S - vault_north(i)) for i in range(5)) - 38 * 38
    G.append(dict(floor="P144", kind="jungle beds under the glass", length_m=0, width=0, area=round(glass * 0.55),
                  note="palms to 30 m, fern banks, cycads, the botanical walk"))
    G.append(dict(floor="P144", kind="lake", length_m=120, width=70, area=8400, note="static painted water; the tea pavilion on its island", water=True))
    fern = sum(poly_area(q) for q in FLOOR_BY["P144"]["quads"]) - (glass + 38 * 38) - 30 * 240
    G.append(dict(floor="P144", kind="open fern courts (north)", length_m=0, width=0, area=round(max(fern, 0) * 0.7),
                  note="tree ferns and cycads under open sky in the corners of the horseshoe"))
    G.append(dict(floor="P144", kind="the stem garden", length_m=0, width=0, area=round(80 * 30 - 38 * 38 * 0.0),
                  note="a basin and four palm squares round the stem foot"))
    for fid, s_edge, w in (("O280", FLOORS_U[0][2], 8.0), ("O244", FLOORS_U[1][2], 6.0), ("O194", FLOORS_U[2][2], 10.0),
                           ("O144", FLOORS_U[3][2], 8.0), ("O80", FLOORS_U[4][2], 6.0)):
        for tag, segs in (("_W", W_SEGS), ("_E", E_SEGS)):
            planter(fid + tag, s_edge, segs, w, "private gardens and allotments")
    G.append(dict(floor="F144", kind="flower beds and two palm squares", length_m=0, width=0, area=3000, note=""))
    G.append(dict(floor="L2S", kind="market garden beds", length_m=0, width=0, area=4000, note=""))
    return G


GARDENS = make_gardens()


def palm_estimate():
    n = 0
    for g in GARDENS:
        k = g["kind"]
        if k.startswith("parapet planter"):
            n += g["length_m"] / (12.0 if g["floor"] in ("I244", "I280") else 18.0)
        elif k.startswith("grove"):
            n += g["area"] / 60.0
        elif "jungle" in k:
            n += g["area"] / 120.0
        elif "fan-palm" in k:
            n += g["area"] / 150.0
        elif "fern courts" in k:
            n += g["area"] / 200.0
        elif "stem garden" in k or "palm squares" in k:
            n += 16
        elif k.startswith("private") and g["floor"].startswith("I"):
            n += g["length_m"] / 40.0
    return int(round(n))


# ---------------------------------------------------------------------------------------------
# signs, landmarks, cameras
# ---------------------------------------------------------------------------------------------
SIGNS = [
    dict(text="THE GARDENS", where="cavea axis riser 316-340 (facet 90, s 72), facing south through the mouth",
         centre=(0.0, L5 + 13.0, CZ - (R0 + 72.0) * 1.0 + 0.3), letter_h=9.0, length=60.0, lit="warm, steady"),
    dict(text="NORTH HILL", where="south fascia of the Mouth Bridge, over the halt", centre=(0.0, L4 + 14.5, MOUTH["z1"] + 0.3),
         letter_h=3.0, length=40.0, lit="warm"),
    dict(text="(clock)", where="stem crown storey, south face, 10 m dial", centre=(0.0, L5 + 9.0, STEM["z1"] + 0.3),
         letter_h=8.0, length=8.0, lit="pale dial, dark hands"),
    dict(text="EAST ARCADE / WEST ARCADE", where="over the arcade mouths on the Glass Promenade", centre=None,
         letter_h=1.6, length=12.0, lit="warm"),
]

LANDMARKS = [
    dict(n=1, name="THE GLASS LAKE (from the Glass Promenade cafes)", p=(-130.0, L4, 60.0)),
    dict(n=2, name="THE PALM FLOOR: the lake and the TEA PAVILION", p=(0.0, L3, 140.0)),
    dict(n=3, name="THE STEM (stem garden, cabs, clock, the Gardener)", p=(0.0, L3, CZ)),
    dict(n=4, name="NORTH HILL HALT and the Mouth Bridge", p=(0.0, L4 + 18, 262.0)),
    dict(n=5, name="THE UPPER PROMENADE (walk shot)", p=(-(R0 + 38.0), L4 + 36, 100.0)),
    dict(n=6, name="THE WEST HORN", p=(-(R0 + 71.0), L5, 205.0)),
    dict(n=7, name="THE EAST HORN", p=(R0 + 71.0, L5, 205.0)),
    dict(n=8, name="THE CAVEA STEPS (the chevron meets the axis)", p=(0.0, L5 + 48, CZ - (R0 + 86.0))),
    dict(n=9, name="THE TEMPLE LOGGIA", p=(0.0, L6, TEMPLE["z1"])),
    dict(n=10, name="THE LOWER MARKET", p=(0.0, L2, 306.0)),
    dict(n=11, name="THE ARCADES (shoulder passages)", p=(-(R0 + 70.0) * 0.87, L4, CZ - (R0 + 70.0) * 0.5)),
]

CAMERAS = {
    "hero": dict(pos=(-300.0, 300.0, 775.0), yaw_deg=19.0, f=1000.0, u0=836.0, v0=470.0, backdrop_scale=0.45,
                 note="vantage balcony on an outer-city tower SSW of the mouth, eye 300 (L5 316 is just above), 453 m "
                      "from the plinth south face (z 322) and 560 m from the west tip; frame: the west arm as a dark "
                      "stepped flank, the warm glass gables in the mouth under the halt and the Mouth Bridge, the stem "
                      "with its clock, the cavea rising in bands to the rim, the temple against the red sky, the foot "
                      "in haze, the near slab on the right"),
    "place": dict(pos=(-66.0, 272.0, 132.0), yaw_deg=-8.0, f=1000.0, u0=836.0, v0=380.0, target=(-120.0, L4, 100.0),
                  note="hovering 3/4 vantage over the glass, 63 m from the Glass Promenade cafe terrace on the west "
                       "arm (landmark 1), eye 22 m above L4: the west arm's terraces stepping up with the arm-stair "
                       "diagonal, the vault crowns glowing below, the west stem bridge as a band, the cavea and the "
                       "temple above"),
}

MODEL = dict(
    name="THE CRESCENT",
    key="crescent",
    site=dict(option="A", world_centre=(SITE_X, SITE_D), front="south", local="x east, z south, y world",
              to_world="world x = x + 150, world d = 840 - z", extent_local=dict(x=(-377, 377), z=(-370, 346))),
    footprint=dict(u_at_L4=(2 * (R0 + FLOORS_U[1][3]), None), court=(240.0, ZT - (CZ - R0)),
                   notes="U open south; ring arms x +-120..+-260 at L4; the cavea sector theta 40..140"),
    tiers=[], floors=FLOORS, stairs=[], lifts=LIFTS, bridges=BRIDGES, palm_house={}, temple={}, rail={},
    berths=[], shops=SHOPS, homes=HOMES, gardens=GARDENS, signs=SIGNS, landmarks=LANDMARKS, cameras=CAMERAS,
)


def _fill_model():
    M = MODEL
    T = M["tiers"]
    for i in U_SEGS:
        T.append(dict(id="RING_%d" % i, kind="main", seg=SEG_NAMES[i], profile="PROFILE_U", y0=FOUND, y1=L5,
                      use="inner terraces 244..316, outer battered steps, flats"))
    for i in S_SEGS:
        T.append(dict(id="CAVEA_%d" % i, kind="main", seg=SEG_NAMES[i], profile="PROFILE_S", y0=FOUND, y1=L6,
                      use="cavea terraces 316..412, rim"))
    st = STEM
    T.append(dict(id="STEM", kind="pylon", rect=(st["x0"], st["x1"], st["z0"], st["z1"]), y0=st["y0"], y1=st["top"],
                  use="two lifts, the stem stair, L4 hall, L5 ring, clock; the Gardener statue to %.0f" % st["statue_top"]))
    T.append(dict(id="TEMPLE", kind="temple", rect=(TEMPLE["x0"], TEMPLE["x1"], TEMPLE["z0"], TEMPLE["z1"]),
                  y0=TEMPLE["y0"], y1=TEMPLE["y1"], use="garden hall, loggia restaurant"))
    T.append(dict(id="TONGUE", kind="plinth", rect=(TONGUE["x0"], TONGUE["x1"], TONGUE["z0"], TONGUE["z1"]),
                  y0=L2, y1=L3, use="the forecourt"))
    S = L2_SOUTH
    T.append(dict(id="SOUTH_PLINTH", kind="plinth", rect=(S["x0"], S["x1"], S["z0"], S["z1"]),
                  top_rect=(S["x0"], S["x1"], S["z0"], S["z1"]), bottom_rect=(S["x0"] - 24, S["x1"] + 24, S["z0"], S["z1"] + 24),
                  y0=FOUND, y1=L2, use="the Lower Market on top, battered into the haze"))
    T.append(dict(id="TEMPLE_STAIR_HALL", kind="stairband", rect=(HALL["x0"], HALL["x1"], CZ - (R0 + HALL["s1"]),
                                                                    CZ - (R0 + HALL["s0"])), y0=HALL["y0"], y1=HALL["y1"],
                  use="scissor stair, tall openings to the south"))
    for b in BRIDGES:
        T.append(dict(id="BR_" + b["id"], kind="bridge", rect=(b["x0"], b["x1"], b["z0"], b["z1"]), y0=b["y"] - 6.0,
                      y1=b["y"], use=b["name"]))
    # stairs
    for r in RUNS:
        M["stairs"].append(dict(id=r["id"], group=r["group"], kind=r["kind"], frm=r["frm"], to=r["to"],
                                where="riser s %.0f, %s" % (r["riser_s"], SEG_NAMES[r["flights"][0][4]]),
                                width=r["width"], rise_per_flight=round(r["plan"]["rise"], 3),
                                risers=r["plan"]["risers"], slope_deg=round(r["plan"]["slope"], 1),
                                flights=len(r["flights"]), landing=r["landing"],
                                length_m=round(abs(r["t1"] - r["t0"]), 1)))
    for h in HALLS:
        for leg in h["legs"]:
            M["stairs"].append(dict(id=h["id"], group=h["id"], kind=h["kind"], frm=leg["frm"], to=leg["to"],
                                    where=h["where"], width=h["width"], rise_per_flight=round(leg["rise"], 3),
                                    risers=leg["risers"], slope_deg=round(leg["slope"], 1), flights=leg["flights"],
                                    landing=3.5, length_m=round(leg["flights"] * (leg["run"] + 3.5), 1)))
    M["palm_house"] = dict(x0=-R0, x1=R0, z0=min(vault_north(i) for i in range(5)), z1=GLASS_S, y0=L3,
                           wall_h=VAULT_SPRING - L3, vault_half_width=VAULT_R, vault_rise=VAULT_RISE,
                           crest=VAULT_SPRING + VAULT_RISE, profile="half-ellipse 48 m wide, 60 m rise on 24 m walls",
                           axis="north-south",
                           vaults=[dict(x0=VAULT_X[i], x1=VAULT_X[i + 1], z0=vault_north(i), z1=GLASS_S) for i in range(5)],
                           bays=12.0, ribs="main arched ribs every 12 m, two glazing bars between; valley beams at y 204 on piers every 24 m",
                           inside="jungle beds, the lake 120 x 70 with the tea pavilion on an island, lit gravel paths, the stem garden, a gable market of 24 stalls",
                           walk="enter by the five gable doors from the forecourt, the tip stairs or the stem lifts; a 1.1 km botanical loop")
    M["temple"] = dict(rect=(TEMPLE["x0"], TEMPLE["x1"], TEMPLE["z0"], TEMPLE["z1"]), y0=TEMPLE["y0"], roof=TEMPLE["y1"],
                       loggia=dict(bays=7, h=20.0, faces="south"), relief="one fret relief 40 x 16 m above the loggia",
                       parapet="solid, 1.5 m", use="public garden hall of rare plants + the LOGGIA restaurant")
    M["rail"] = dict(line="high line (Line 2, y 262)", polyline=[(0.0, 400.0), (0.0, HALT["z0"])], y=L4 + 18,
                     halt=dict(z=(HALT["z0"], HALT["z_platform"]), name="NORTH HILL"),
                     world="runs up the E|F canyon on world x 150 and ends in the mouth against the Mouth Bridge")
    M["berths"] = [dict(id="RIM_W", floor="R412", at=(-70.0, CZ - (R0 + 146.0))), dict(id="RIM_E", floor="R412", at=(70.0, CZ - (R0 + 146.0))),
                   dict(id="CREST_W", floor="I316", at=(-(R0 + 76.0), 105.0)), dict(id="CREST_E", floor="I316", at=(R0 + 76.0, 105.0))]


_fill_model()


# ---------------------------------------------------------------------------------------------
# validate
# ---------------------------------------------------------------------------------------------
def _t_on(s, pt):
    """distance along uline(s) from the W tip to the point of the line nearest pt"""
    p = uline(s)
    best, tb, t = 1e18, 0.0, 0.0
    for i in range(11):
        a, b = p[i], p[i + 1]
        L = math.dist(a, b)
        k = ((pt[0] - a[0]) * (b[0] - a[0]) + (pt[1] - a[1]) * (b[1] - a[1])) / (L * L)
        k = min(1.0, max(0.0, k))
        q = (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)
        d = math.dist(q, pt)
        if d < best:
            best, tb = d, t + k * L
        t += L
    return tb


def floor_walk(fid, pa, pb):
    """walking distance between two points on one floor: along the horseshoe on the U strips,
    straight elsewhere"""
    f = FLOOR_BY.get(fid)
    if f is not None and f.get("s"):
        sm = (f["s"][0] + f["s"][1]) / 2.0
        return abs(_t_on(sm, pa) - _t_on(sm, pb)) + 0.3 * abs(math.dist(pa, pb) - abs(_t_on(sm, pa) - _t_on(sm, pb))) * 0
    return math.dist(pa, pb)


def _side_x(side, fid):
    f = FLOOR_BY[fid]
    return side * (R0 + (f["s"][0] + f["s"][1]) / 2.0) if f.get("s") else 0.0


def graph_edges():
    """edges between PORTALS: (floor_a, point_a, floor_b, point_b, kind, id, metres or seconds)"""
    E = []
    for r in RUNS:
        L = sum(math.hypot(abs(f[1] - f[0]), f[3] - f[2]) for f in r["flights"]) + (len(r["flights"]) - 1) * r["landing"]
        pa, _ = along(r["riser_s"], r["t0"])
        pb, _ = along(r["riser_s"], r["t1"])
        E.append((r["frm"], pa, r["to"], pb, "stair", r["id"], L))
    hall_pt = {"TEMPLE_STAIR": lambda fid: (0.0, CZ - (R0 + 95.0)),
               "TIP_STAIR_W": lambda fid: (-128.0, 215.0), "TIP_STAIR_E": lambda fid: (128.0, 215.0),
               "OUTER_STAIR_W": lambda fid: (_side_x(-1, fid) if fid in FLOOR_BY and FLOOR_BY[fid].get("s") else -300.0, 109.0),
               "OUTER_STAIR_E": lambda fid: (_side_x(1, fid) if fid in FLOOR_BY and FLOOR_BY[fid].get("s") else 300.0, 109.0)}
    for h in HALLS:
        for leg in h["legs"]:
            L = leg["flights"] * (math.hypot(leg["run"], leg["rise"]) + 3.5) + 10.0
            E.append((leg["frm"], hall_pt[h["id"]](leg["frm"]), leg["to"], hall_pt[h["id"]](leg["to"]), "stair", h["id"], L))
    for b in BRIDGES:
        if b["id"] == "CITY":
            E.append(("CITY", (130.0, 375.0), "I244", (130.0, ZT), "bridge", b["id"], bridge_len(b)))
        elif b["id"] == "HALT":
            E.append(("RAIL", (0.0, 345.0), "HALT262", (0.0, HALT["z_platform"]), "bridge", b["id"], 0.0))
        elif b["id"] == "MOUTH":
            zc = (b["z0"] + b["z1"]) / 2.0
            for xe in (b["x0"], b["x1"]):
                E.append(("I262", (xe, zc), "HALT262", (0.0, HALT["z0"] + 2.0), "bridge", b["id"], abs(xe)))
        elif b["z1"] - b["z0"] > b["x1"] - b["x0"]:
            E.append((b["frm"], (0.0, b["z0"]), b["to"], (0.0, b["z1"]), "bridge", b["id"], bridge_len(b)))
        else:
            zc = (b["z0"] + b["z1"]) / 2.0
            xo, xi = (b["x0"], b["x1"]) if b["x0"] < 0 else (b["x1"], b["x0"])
            E.append((b["frm"], (xo, zc), b["to"], (xi, zc), "bridge", b["id"], bridge_len(b)))
    for l in LIFTS:
        E.append((l["stops"][0]["floor"], l["at"], l["stops"][1]["floor"], l["at"], "lift", l["id"], l["travel_s"]))
    arc_w = along(10.0, t_of_vertex(10.0, 2) + seg_len(10.0, 2) / 2)[0]
    arc_e = along(10.0, t_of_vertex(10.0, 8) + seg_len(10.0, 8) / 2)[0]
    ow = along(130.0, t_of_vertex(130.0, 2) + seg_len(130.0, 2) / 2)[0]
    oe = along(130.0, t_of_vertex(130.0, 8) + seg_len(130.0, 8) / 2)[0]
    same = [("P144", (0.0, 200.0), "F144", (0.0, 235.0), 35.0),
            ("HORN_W", (-(R0 + 71.0), ZT + 3), "I316", (-(R0 + 71.0), ZT - 3), 6.0),
            ("HORN_E", (R0 + 71.0, ZT + 3), "I316", (R0 + 71.0, ZT - 3), 6.0),
            ("CHEEKBAL_W", _cheek_w, "R412", cheek_pt(130.0, 141.0), 12.0),
            ("CHEEKBAL_E", _cheek_e, "R412", cheek_pt(130.0, 39.0), 12.0),
            ("R412", (0.0, TEMPLE["z1"] + 4), "TEMPLE", (0.0, TEMPLE["z1"]), 4.0),
            ("I244", arc_w, "ARCADE_W", arc_w, 0.0), ("I244", arc_e, "ARCADE_E", arc_e, 0.0),
            ("ARCADE_W", arc_w, "O244_W", ow, arcade_len()), ("ARCADE_E", arc_e, "O244_E", oe, arcade_len()),
            ("O80_W", (-(R0 + 223.0), ZT - 4), "L2S", (-(R0 + 223.0), ZT + 4), 8.0),
            ("O80_E", (R0 + 223.0, ZT - 4), "L2S", (R0 + 223.0, ZT + 4), 8.0)]
    for a, pa, b, pb, L in same:
        E.append((a, pa, b, pb, "level", "%s-%s" % (a, b), L))
    return E


def reachable(start, edges):
    adj = {}
    for a, _, b, _, *_ in edges:
        adj.setdefault(a, set()).add(b)
        adj.setdefault(b, set()).add(a)
    seen = {start}
    todo = [start]
    while todo:
        n = todo.pop()
        for m in adj.get(n, ()):
            if m not in seen:
                seen.add(m)
                todo.append(m)
    return seen


def shortest(start, goal, edges, speed=1.3, lifts=True, start_pt=None, goal_pt=None):
    """fastest route between floors, walking along floors between portals. -> (seconds, edge ids, metres on foot)"""
    import heapq
    nodes = []
    adj = {}
    by_floor = {}

    def node(f, p):
        nodes.append((f, p))
        k = len(nodes) - 1
        by_floor.setdefault(f, []).append(k)
        return k

    for a, pa, b, pb, kind, id_, L in edges:
        if kind == "lift" and not lifts:
            continue
        ka, kb = node(a, pa), node(b, pb)
        cost, metres = (L + 6.0, 0.0) if kind == "lift" else (L / speed, L)
        adj.setdefault(ka, []).append((kb, cost, id_, metres))
        adj.setdefault(kb, []).append((ka, cost, id_, metres))
    ks = node(start, start_pt) if start_pt else None
    kg = node(goal, goal_pt) if goal_pt else None
    for f, ks_ in by_floor.items():
        for i in ks_:
            for j in ks_:
                if i < j:
                    d = floor_walk(f, nodes[i][1], nodes[j][1])
                    adj.setdefault(i, []).append((j, d / speed, "walk " + f, d))
                    adj.setdefault(j, []).append((i, d / speed, "walk " + f, d))
    starts = [ks] if ks is not None else by_floor.get(start, [])
    goals = set([kg] if kg is not None else by_floor.get(goal, []))
    dist = {k: 0.0 for k in starts}
    met = {k: 0.0 for k in starts}
    prev = {}
    h = [(0.0, k) for k in starts]
    heapq.heapify(h)
    end = None
    while h:
        d, n = heapq.heappop(h)
        if n in goals:
            end = n
            break
        if d > dist.get(n, 1e18):
            continue
        for m, c, id_, mt in adj.get(n, ()):
            nd = d + c
            if nd < dist.get(m, 1e18):
                dist[m] = nd
                met[m] = met[n] + mt
                prev[m] = (n, id_)
                heapq.heappush(h, (nd, m))
    if end is None:
        return None, [], 0.0
    path = []
    n = end
    while n in prev:
        if not prev[n][1].startswith("walk"):
            path.append(prev[n][1])
        n = prev[n][0]
    return dist[end], path[::-1], met[end]


ROUTES = {}


def validate(verbose=True):
    ok = True
    pr = print if verbose else (lambda *a, **k: None)
    pr("=" * 78)
    pr("THE CRESCENT  -- validate()")
    pr("=" * 78)
    E = graph_edges()
    public = [f["id"] for f in FLOORS]
    seen = reachable("I244", E)
    missing = [f for f in public if f not in seen]
    if "CITY" not in seen:
        missing.append("CITY")
    pr("reachability from the arrival floor I244 (city bridge landing): %d / %d public floors%s" %
       (len(public) - len(missing), len(public), "" if not missing else "  MISSING: %s" % missing))
    ok &= not missing
    # flights
    bad = []
    nfl = 0
    for st in MODEL["stairs"]:
        nfl += st["flights"]
        if st["slope_deg"] > 28.0 + 1e-6 and st["kind"] == "open run":
            bad.append((st["id"], "slope %.1f" % st["slope_deg"]))
        if st["slope_deg"] > 30.0 + 1e-6:
            bad.append((st["id"], "slope %.1f" % st["slope_deg"]))
        if st["risers"] > 18 or st["rise_per_flight"] > 2.86:
            bad.append((st["id"], "%d risers, %.2f m" % (st["risers"], st["rise_per_flight"])))
        if st["kind"] == "open run" and st["landing"] < 3.0:
            bad.append((st["id"], "landing"))
    pr("flights: %d in %d stair legs; open runs at %s deg, halls at %s deg; max %d risers, max %.2f m between landings%s" %
       (nfl, len(MODEL["stairs"]),
        "/".join(sorted({"%.1f" % s["slope_deg"] for s in MODEL["stairs"] if s["kind"] == "open run"})),
        "/".join(sorted({"%.1f" % s["slope_deg"] for s in MODEL["stairs"] if s["kind"] != "open run"})),
        max(s["risers"] for s in MODEL["stairs"]), max(s["rise_per_flight"] for s in MODEL["stairs"]),
        "" if not bad else "  BAD: %s" % bad))
    ok &= not bad
    # lifts
    badl = []
    for l in LIFTS:
        if len(l["stops"]) != 2:
            badl.append((l["id"], "stops"))
        if l["face_plain_m"] < 18.4 - 1e-6:
            badl.append((l["id"], "face %.1f" % l["face_plain_m"]))
        for s in l["stops"]:
            if s["front"] < 5.5:
                badl.append((l["id"], s["floor"], "front %.1f" % s["front"]))
            if s["floor"] not in FLOOR_BY:
                badl.append((l["id"], s["floor"], "no floor"))
            elif abs(FLOOR_BY[s["floor"]]["y"] - s["y"]) > 0.01:
                badl.append((l["id"], s["floor"], "y"))
    pr("lifts: %d, all two-stop on vertical faces (plain face >= 18.4 m, floor >= 5.5 m at each stop)%s" %
       (len(LIFTS), "" if not badl else "  BAD: %s" % badl))
    ok &= not badl
    # promenades
    badp = []
    for f in FLOORS:
        if f["kind"] not in ("floor", "arcade"):
            continue
        edge = 3.0 if f["id"] in ("I244", "I280", "I316", "I364") else (2.0 if f["id"].startswith("I") else 0.0)
        clear = f["depth"] - edge
        if f["id"].startswith("I") and f["id"] not in ("I244", "I280", "I316", "I364"):
            # ledges: where a stair cuts in (3.5 m) the planter gives way to the stair's own wall
            clear = min(clear, f["depth"] - STAIR_W / 2.0 - 0.35)
        if f["id"] in ("I244", "I280", "I316"):
            clear = min(clear, f["depth"] - STAIR_W / 2.0 - 0.35)
        f["clear"] = round(clear, 2)
        if clear < 6.0 - 1e-6:
            badp.append((f["id"], clear))
    for b in BRIDGES:
        if b["width"] - 0.8 < 6.0:
            badp.append((b["id"], b["width"] - 0.8))
    pr("clear depth: every walkable floor and bridge >= 6 m (min %.2f m on %s)%s" %
       (min(f.get("clear", 99) for f in FLOORS), min(FLOORS, key=lambda f: f.get("clear", 99))["id"],
        "" if not badp else "  BAD: %s" % badp))
    ok &= not badp
    # no bare deck
    uses = {}
    for g in GARDENS:
        uses.setdefault(g["floor"], []).append(g["kind"])
    for s in SHOPS:
        uses.setdefault(s["floor"], []).append(s["kind"])
    bare = [f["id"] for f in FLOORS if not uses.get(f["id"]) and not f["use"]]
    pr("bare decks: %s" % ("none (every floor has gardens, shops, a stair or a named use)" if not bare else bare))
    ok &= not bare
    # ---- counts
    pr("-" * 78)
    pr("COUNTS")
    pub = [f for f in FLOORS]
    pr("  public floors: %d (%s)" % (len(pub), ", ".join(f["id"] for f in pub)))
    pr("  terraces on the profile: ring %d levels, cavea %d levels; tiers in the model: %d" %
       (len(FLOORS_U), len(FLOORS_S), len(MODEL["tiers"])))
    open_fl = sum(s["flights"] for s in MODEL["stairs"] if s["kind"] == "open run")
    pr("  flights: %d total (%d in the open runs, %d in stair halls)" % (nfl, open_fl, nfl - open_fl))
    pr("  lifts: %d (%s)" % (len(LIFTS), ", ".join("%s %s->%s %.1fs" % (l["id"], l["stops"][0]["floor"], l["stops"][1]["floor"],
                                                                         l["travel_s"]) for l in LIFTS)))
    pr("  bridges: %d (%s)" % (len(BRIDGES), ", ".join("%s %.0fm" % (b["id"], bridge_len(b)) for b in BRIDGES)))
    sf = sum(s["w"] for s in SHOPS)
    kinds = {}
    for s in SHOPS:
        kinds[s["kind"]] = kinds.get(s["kind"], 0) + 1
    pr("  shopfront: %.0f m in %d shops (+ %d market stalls)" % (sf, len(SHOPS), sum(STALLS.values())))
    by_floor = {}
    for s in SHOPS:
        by_floor[s["floor"]] = by_floor.get(s["floor"], 0) + 1
    pr("    by floor: " + ", ".join("%s %d" % kv for kv in sorted(by_floor.items(), key=lambda kv: -kv[1])))
    pr("    by kind:  " + ", ".join("%s %d" % kv for kv in sorted(kinds.items(), key=lambda kv: -kv[1])))
    nh = sum(b["homes"] for b in HOMES)
    pr("  homes: %d  (%s)" % (nh, "; ".join("%s: %d" % (b["where"], b["homes"]) for b in HOMES)))
    ga = sum(g["area"] for g in GARDENS if not g.get("water"))
    wa = sum(g["area"] for g in GARDENS if g.get("water"))
    pr("  garden area: %.1f ha planted (+ %.2f ha water); palms (estimate): %d" % (ga / 1e4, wa / 1e4, palm_estimate()))
    glass_roof = sum((GLASS_S - vault_north(i)) * vault_arc_len() for i in range(5)) - 2 * STEM_H * vault_arc_len()
    pr("  palm house: %d vaults, %.0f x %.0f m, floor L3 %.0f, crown %.0f, glass roof %.1f ha" %
       (5, 240, GLASS_S - min(vault_north(i) for i in range(5)), L3, VAULT_SPRING + VAULT_RISE, glass_roof / 1e4))
    # loops
    pr("-" * 78)
    pr("LOOPS AND TIMES (walk 1.3 m/s, run 3.4 m/s along the path; lifts dist/10 + ramp + 6 s boarding)")
    t_e4 = ltot(0.0) - (ZT - (BR_Z[0] + BR_Z[1]) / 2)
    t_w4 = ZT - (BR_Z[0] + BR_Z[1]) / 2
    glass_loop = (t_e4 - t_w4) * (ltot(10.0) / ltot(0.0)) + bridge_len(BRIDGES[1]) + bridge_len(BRIDGES[2]) + 2 * STEM_H + 12
    l5_loop = (ltot(64.0) - 2 * (ZT - 51.0)) + bridge_len(BRIDGES[4]) + bridge_len(BRIDGES[5]) + 2 * STEM_H + 13
    loops = [("GLASS LOOP: Glass Promenade round the horseshoe, back across both L4 stem bridges", glass_loop),
             ("GARDEN WALK LOOP: L5 round the horseshoe, back across both high bridges", l5_loop),
             ("HORN TO HORN: the whole Glass Promenade, tip to tip", ltot(10.0))]
    for nm, L in loops:
        pr("  %-82s %5.0f m  %4.1f min walk  %4.1f min run" % (nm, L, L / 1.3 / 60, L / 3.4 / 60))
    tdoor = (0.0, TEMPLE["z1"])
    for mode, sp in (("walk", 1.3), ("run", 3.4)):
        d, path, mt = shortest("CITY", "TEMPLE", E, speed=sp, lifts=False, goal_pt=tdoor)
        pr("  arrival -> temple door on foot (%s): %.1f min, %.0f m  via %s" % (mode, d / 60, mt, " > ".join(path)))
    d, path, mt = shortest("CITY", "TEMPLE", E, speed=1.3, lifts=True, goal_pt=tdoor)
    pr("  arrival -> temple door, walking + lifts: %.1f min (%.0f m on foot)  via %s" % (d / 60, mt, " > ".join(path)))
    d, path, mt = shortest("CITY", "TEMPLE", E, speed=3.4, lifts=True, goal_pt=tdoor)
    pr("  arrival -> temple door, running + lifts: %.1f min  via %s" % (d / 60, " > ".join(path)))
    d, path, mt = shortest("CITY", "P144", E, speed=1.3, lifts=True, goal_pt=(0.0, 140.0))
    pr("  arrival -> tea pavilion on the palm floor, walking + lifts: %.1f min  via %s" % (d / 60, " > ".join(path)))
    d, path, mt = shortest("HALT262", "P144", E, speed=1.3, lifts=True, start_pt=(0.0, 280.0), goal_pt=(0.0, 140.0))
    pr("  halt platform -> tea pavilion, walking + lifts: %.1f min  via %s" % (d / 60, " > ".join(path)))
    d, path, mt = shortest("L2S", "TEMPLE", E, speed=1.3, lifts=True, start_pt=(0.0, 306.0), goal_pt=tdoor)
    pr("  Lower Market -> temple door, walking + lifts: %.1f min  via %s" % (d / 60, " > ".join(path)))
    ROUTES.clear()
    for nm, a, b, sp, lf, spt, gpt in (("arrival->temple walk", "CITY", "TEMPLE", 1.3, False, None, tdoor),
                                         ("arrival->temple run", "CITY", "TEMPLE", 3.4, False, None, tdoor),
                                         ("arrival->temple lift", "CITY", "TEMPLE", 1.3, True, None, tdoor),
                                         ("arrival->palm floor lift", "CITY", "P144", 1.3, True, None, (0.0, 140.0))):
        d, path, mt = shortest(a, b, E, speed=sp, lifts=lf, start_pt=spt, goal_pt=gpt)
        ROUTES[nm] = (round(d / 60, 1), path, round(mt))
    pr("-" * 78)
    pr("VALIDATE: %s" % ("PASS" if ok else "FAIL"))
    return ok


# ---------------------------------------------------------------------------------------------
# massing through gk3d
# ---------------------------------------------------------------------------------------------
def _gk():
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(HERE)), "tools"))
    sys.path.insert(0, HERE)
    import gk3d
    return gk3d


def _newell(pts):
    nx = ny = nz = 0.0
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        nx += (a[1] - b[1]) * (a[2] + b[2])
        ny += (a[2] - b[2]) * (a[0] + b[0])
        nz += (a[0] - b[0]) * (a[1] + b[1])
    return (nx, ny, nz)


def _face(sc, pts, want, mat, kind=None, z_bias=0.0, name=None, lip=False):
    """a planar polygon with its outward normal pointing along `want`"""
    n = _newell(pts)
    if n[0] * want[0] + n[1] * want[1] + n[2] * want[2] < 0:
        pts = pts[::-1]
    if kind is None:
        L = math.sqrt(sum(c * c for c in want)) or 1.0
        kind = "top" if want[1] / L > 0.7 else "wall"
    sc.quad(pts, mat, kind=kind, z_bias=z_bias, name=name)
    if lip and hasattr(sc, "_lip"):
        sc._lip(pts, mat)


def _near_ok(near, pts):
    if near is None:
        return False
    x, z, r = near
    return any(math.hypot(p[0] - x, p[-1] - z) < r for p in pts)


def build_massing(scene, lod="far", near=None):
    """emit THE CRESCENT's solids into a gk3d Scene. lod 'far': terraces, risers, battered steps,
    tips and cheeks, the glass vaults as glowing quads, stem, bridges, halt, temple, stair bands.
    lod 'near' with near=(x, z, radius): also flights, parapets, planters and shop recesses there."""
    gk = _gk()
    sc = scene
    C, CD, FL, ST, PA, FA = gk.CONCRETE, gk.CONCRETE_DARK, gk.FLOOR, gk.STAIR, gk.PARAPET, gk.FASCIA
    # ---- the ring and the cavea from the two profiles
    for prof, segs in ((PROFILE_U, U_SEGS), (PROFILE_S, S_SEGS)):
        lines = {}
        for (s0, y0), (s1, y1) in zip(prof[:-1], prof[1:]):
            for s in (s0, s1):
                if s not in lines:
                    lines[s] = uline(s)
            A, B = lines[s0], lines[s1]
            ds, dy = s1 - s0, y1 - y0
            for i in segs:
                nh = seg_normal(i)
                want = (-dy * nh[0], ds, -dy * nh[1])
                pts = [(A[i][0], y0, A[i][1]), (A[i + 1][0], y0, A[i + 1][1]), (B[i + 1][0], y1, B[i + 1][1]),
                       (B[i][0], y1, B[i][1])]
                flat = abs(dy) < 1e-6
                mat = FL if flat else (C if ds < 1e-6 else C)
                if flat and y0 <= L2 + 1e-6 and False:
                    continue
                _face(sc, pts, want, mat, lip=flat, name="terrace" if flat else "riser")
    # ---- the tip faces (z = ZT) of both arms: from L2 up to the ring profile
    for side in (-1, 1):
        for (s0, y0), (s1, y1) in zip(PROFILE_U[:-1], PROFILE_U[1:]):
            if s1 - s0 < 1e-6:
                continue
            ya, yb = max(y0, L2), max(y1, L2)
            if ya <= L2 + 1e-6 and yb <= L2 + 1e-6:
                continue
            xa, xb = side * (R0 + s0), side * (R0 + s1)
            pts = [(xa, L2, ZT), (xb, L2, ZT), (xb, yb, ZT), (xa, ya, ZT)]
            _face(sc, pts, (0, 0, 1), C, kind="wall", name="tip")
    # ---- the cheek walls: between the ring and the cavea, on the radial planes at 40 / 140 deg
    bps = sorted({p[0] for p in PROFILE_U} | {p[0] for p in PROFILE_S})
    for deg, nrm in ((40.0, _cn_e), (140.0, _cn_w)):
        for sa, sb in zip(bps[:-1], bps[1:]):
            if sb - sa < 1e-6:
                continue
            ua, ub = prof_at(PROFILE_U, sa, +1), prof_at(PROFILE_U, sb, -1)
            ta, tb = prof_at(PROFILE_S, sa, +1), prof_at(PROFILE_S, sb, -1)
            if ta is None or tb is None:
                continue
            ua = FOUND if ua is None else ua
            ub = FOUND if ub is None else ub
            if ta - ua < 0.05 and tb - ub < 0.05:
                continue
            pa, pb = cheek_pt(sa, deg), cheek_pt(sb, deg)
            pts = [(pa[0], ua, pa[1]), (pb[0], ub, pb[1]), (pb[0], tb, pb[1]), (pa[0], ta, pa[1])]
            _face(sc, pts, (nrm[0], 0, nrm[1]), C, kind="wall", name="cheek")
    # ---- the court floor (only the open parts read; the glass covers the rest)
    arc = uline(0.0)
    _face(sc, [(-R0, L3, ZT), (R0, L3, ZT), (R0, L3, CZ), (-R0, L3, CZ)], (0, 1, 0), FL, name="court")
    _face(sc, [(p[0], L3, p[1]) for p in arc[1:11]], (0, 1, 0), FL, name="court")
    # ---- forecourt tongue, the L2 market, the south plinth
    T = TONGUE
    sc.box(T["x0"], T["x1"], T["y0"], T["y1"], T["z0"], T["z1"], mat=C, skip="bn", name="tongue")
    S = L2_SOUTH
    for q in FLOOR_BY["L2S"]["quads"]:
        _face(sc, [(p[0], L2, p[1]) for p in q], (0, 1, 0), FL, lip=True, name="l2")
    sc.tier((S["x0"] - 24.0, S["x1"] + 24.0, S["z0"], S["z1"] + 24.0 * 0.9), (S["x0"], S["x1"], S["z0"], S["z1"]),
            FOUND, L2, mat=CD, skip="tbn", name="plinth_s")
    # ---- the glass lake: five tall half-elliptic vaults (glowing), valley beams, mullioned gables
    glass = ("#c98b4c", "#f2b866")
    glass_top = ("#d79c58", "#b07444")
    gable_fill = ("#a8703e", "#f2b866")          # bright low, darker toward the crown
    bar = "#2a2621"
    nfac = 8
    for i in range(5):
        xa, xb = VAULT_X[i], VAULT_X[i + 1]
        xc = (xa + xb) / 2.0
        zn = vault_north(i)
        spans = [(zn, GLASS_S)]
        if i == 2:
            spans = [(zn, STEM["z0"]), (STEM["z1"], GLASS_S)]
        for (z0, z1) in spans:
            for k in range(nfac):
                a0, a1 = math.pi * k / nfac, math.pi * (k + 1) / nfac
                p0, p1 = vault_pt(xc, a0), vault_pt(xc, a1)
                pts = [(p0[0], p0[1], z0), (p1[0], p1[1], z0), (p1[0], p1[1], z1), (p0[0], p0[1], z1)]
                fill = glass_top if math.sin((a0 + a1) / 2) > 0.7 else glass
                sc.quad(pts, fill, kind="glow", name="glass")
            for zg, sgn in ((z1, 1), (z0, -1)):
                if i == 2 and ((sgn > 0 and zg == STEM["z0"]) or (sgn < 0 and zg == STEM["z1"])):
                    continue
                gpts = [(xa, L3, zg), (xb, L3, zg)]
                for k in range(nfac + 1):
                    q = vault_pt(xc, math.pi * k / nfac)
                    gpts.append((q[0], q[1], zg))
                sc.quad(gpts, gable_fill, kind="glow", name="gable")
                if sgn < 0 and lod == "far":
                    continue
                # mullions every 8 m and transoms, a little in front of the gable glass
                e = 0.35 * sgn
                for kx in range(1, 6):
                    x = xa + 8.0 * kx
                    u = (x - xc) / VAULT_R
                    ytop = VAULT_SPRING + VAULT_RISE * math.sqrt(max(0.0, 1.0 - u * u))
                    sc.quad([(x - 0.35, L3, zg + e), (x + 0.35, L3, zg + e), (x + 0.35, ytop, zg + e), (x - 0.35, ytop, zg + e)],
                            bar, kind="wall", two_sided=True, name="mullion")
                for yt in (L3 + 6.0, VAULT_SPRING, VAULT_SPRING + 18.0, VAULT_SPRING + 36.0, VAULT_SPRING + 50.0):
                    hw = VAULT_R if yt <= VAULT_SPRING else VAULT_R * math.sqrt(max(0.0, 1 - ((yt - VAULT_SPRING) / VAULT_RISE) ** 2))
                    sc.quad([(xc - hw, yt - 0.35, zg + e), (xc + hw, yt - 0.35, zg + e), (xc + hw, yt + 0.35, zg + e),
                             (xc - hw, yt + 0.35, zg + e)], bar, kind="wall", two_sided=True, name="transom")
                # the gable door (south gables only)
                if sgn > 0:
                    sc.quad([(xc - 3.0, L3, zg + 2 * e), (xc + 3.0, L3, zg + 2 * e), (xc + 3.0, L3 + 7.0, zg + 2 * e),
                             (xc - 3.0, L3 + 7.0, zg + 2 * e)], "#fff0c8", kind="glow", name="gable_door")
        # ribs every 24 m (far) / 12 m (near), a little proud of the glass
        step = 24.0 if lod == "far" else 12.0
        z = GLASS_S - step
        while z > zn + 1.0:
            if not (i == 2 and STEM["z0"] - 1 < z < STEM["z1"] + 1):
                for k in range(nfac):
                    a0, a1 = math.pi * k / nfac, math.pi * (k + 1) / nfac
                    p0, p1 = vault_pt(xc, a0, 0.3), vault_pt(xc, a1, 0.3)
                    sc.quad([(p0[0], p0[1], z - 0.5), (p1[0], p1[1], z - 0.5), (p1[0], p1[1], z + 0.5), (p0[0], p0[1], z + 0.5)],
                            bar, kind="wall", two_sided=True, name="rib")
            z -= step
    for k, xv in enumerate(VAULT_X[1:-1]):
        zn = max(vault_north(k), vault_north(k + 1))
        sc.box(xv - 1.5, xv + 1.5, VAULT_SPRING - 3.0, VAULT_SPRING + 0.5, zn, GLASS_S, mat=CD, name="valley")
    # ---- the stem: palm lift slot (west face, north half), express slot (south face, axis)
    st = STEM
    sc.box(st["x0"], st["x1"], st["y0"], st["top"], st["z0"], st["z1"], mat=C, skip="b", name="stem")
    for l in LIFTS:
        if not l["id"].startswith("STEM"):
            continue
        (ax_, az), (nx, nz) = l["at"], l["normal"]
        tx, tz = -nz, nx
        y0, y1 = l["stops"][0]["y"], l["stops"][1]["y"]
        e = 0.06
        pts = [(ax_ - tx * 1.7 + nx * e, y0, az - tz * 1.7 + nz * e), (ax_ + tx * 1.7 + nx * e, y0, az + tz * 1.7 + nz * e),
               (ax_ + tx * 1.7 + nx * e, y1 + 4.0, az + tz * 1.7 + nz * e), (ax_ - tx * 1.7 + nx * e, y1 + 4.0, az - tz * 1.7 + nz * e)]
        _face(sc, pts, (nx, 0, nz), gk.CONCRETE_DARK.tinted("slot", 0.45), kind="wall", name="slot")
        cy = y0 + (y1 - y0) * (0.66 if l["id"] == "STEM_S" else 0.4)
        e2 = 0.1
        sc.quad([(ax_ - tx * 1.3 + nx * e2, cy, az - tz * 1.3 + nz * e2), (ax_ + tx * 1.3 + nx * e2, cy, az + tz * 1.3 + nz * e2),
                 (ax_ + tx * 1.3 + nx * e2, cy + 3.1, az + tz * 1.3 + nz * e2), (ax_ - tx * 1.3 + nx * e2, cy + 3.1, az - tz * 1.3 + nz * e2)],
                ("#f0b768", "#c9893f"), kind="glow", name="cab")
    # the L4 west gallery and east landing, the L5 ring
    g = 6.0
    sc.box(st["x0"] - g, st["x0"], L4 - 2.0, L4, st["z0"], st["z1"], mat=FA, name="gallery4")
    sc.box(st["x1"], st["x1"] + g, L4 - 2.0, L4, BR_Z[0] - 3.0, st["z1"], mat=FA, name="gallery4")
    g5 = 6.5
    for (x0, x1, z0, z1) in ((st["x0"] - g5, st["x1"] + g5, st["z0"] - g5, st["z0"]),
                             (st["x0"] - g5, st["x1"] + g5, st["z1"], st["z1"] + g5),
                             (st["x0"] - g5, st["x0"], st["z0"], st["z1"]), (st["x1"], st["x1"] + g5, st["z0"], st["z1"])):
        sc.box(x0, x1, L5 - 2.5, L5, z0, z1, mat=FA, name="ring5")
    # crown: plinth and the Gardener (a blunt robed figure holding a palm sheaf; massing only)
    bronze = gk.CONCRETE_DARK.tinted("bronze", 0.8)
    sc.box(-8.0, 8.0, st["plinth"][0], st["plinth"][1], CZ - 8.0, CZ + 8.0, mat=PA, skip="b", name="statue_plinth")
    sc.box(-3.2, 3.2, st["plinth"][1], st["plinth"][1] + 12.0, CZ - 2.6, CZ + 2.6, mat=bronze, skip="b", name="statue")
    sc.box(-2.0, 2.0, st["plinth"][1] + 12.0, st["statue_top"], CZ - 1.8, CZ + 1.8, mat=bronze, skip="b", name="statue")
    # the clock (south face of the crown storey, above the express slot)
    cx, cy, cz = 0.0, L5 + 9.0, st["z1"] + 0.08
    clock = [(cx + 4.0 * math.cos(2 * math.pi * k / 16), cy + 4.0 * math.sin(2 * math.pi * k / 16), cz) for k in range(16)]
    sc.quad(clock, ("#d8c9a0", "#c2b089"), kind="glow", name="clock")
    # ---- bridges (deck + solid parapets both sides)
    for b in BRIDGES:
        y = b["y"]
        if b["id"] == "HALT":
            sc.box(b["x0"], b["x1"], y - 7.0, y, b["z0"], b["z1"], mat=FA, skip="", name="halt_deck")
            sc.box(b["x0"] + 1.0, b["x1"] - 1.0, y + 6.0, y + 7.0, b["z0"] + 1.0, HALT["z_platform"], mat=CD, name="halt_canopy")
            for (z0, z1, yb) in HALT["piers"]:
                sc.box(-5.0, 5.0, yb, y - 7.0, z0, z1, mat=C, skip="b", name="halt_pier")
            for x in (b["x0"], b["x1"]):
                sc.parapet((x, y, b["z0"]), (x, y, b["z1"]), h=1.2, t=0.4, mat=PA)
            # the streamliner standing at the platform, nose to the Mouth Bridge
            sc.box(-1.6, 1.6, y + 0.6, y + 4.6, b["z0"] + 5.0, b["z0"] + 75.0, mat=gk.CONCRETE_DARK.tinted("train", 0.75),
                   name="train")
            for k in range(9):
                zz = b["z0"] + 9.0 + k * 7.2
                for xs in (-1.62, 1.62):
                    sc.quad([(xs, y + 2.4, zz), (xs, y + 2.4, zz + 4.2), (xs, y + 3.6, zz + 4.2), (xs, y + 3.6, zz)],
                            ("#e0a25a", "#c58646"), kind="glow", name="train_window")
            continue
        sc.box(b["x0"], b["x1"], y - 6.0, y, b["z0"], b["z1"], mat=FA, name="bridge_" + b["id"])
        if b["z1"] - b["z0"] > b["x1"] - b["x0"]:
            for x in (b["x0"], b["x1"]):
                sc.parapet((x, y, b["z0"]), (x, y, b["z1"]), h=1.2, t=0.4, mat=PA)
        elif b["id"] == "MOUTH":
            sc.parapet((b["x0"], y, b["z0"]), (b["x1"], y, b["z0"]), h=1.2, t=0.4, mat=PA)
            for (xa_, xb_) in ((b["x0"], HALT["x0"]), (HALT["x1"], b["x1"])):
                sc.parapet((xa_, y, b["z1"]), (xb_, y, b["z1"]), h=1.2, t=0.4, mat=PA)
            # NORTH HILL lettering on the south fascia
            sc.quad([(-20.0, y - 5.0, b["z1"] + 0.08), (20.0, y - 5.0, b["z1"] + 0.08), (20.0, y - 2.0, b["z1"] + 0.08),
                     (-20.0, y - 2.0, b["z1"] + 0.08)], ("#f6c27a", "#e09548"), kind="glow", name="sign_halt")
        else:
            for z in (b["z0"], b["z1"]):
                sc.parapet((b["x0"], y, z), (b["x1"], y, z), h=1.2, t=0.4, mat=PA)
    cb = CITY_BRIDGE
    sc.box(cb["x0"] + 3, cb["x1"] - 3, L2, L4 - 6.0, cb["pier"][0], cb["pier"][1], mat=C, skip="b", name="city_pier")
    # ---- the temple, its loggia, relief and parapet
    Tm = TEMPLE
    sc.box(Tm["x0"], Tm["x1"], Tm["y0"], Tm["y1"], Tm["z0"], Tm["z1"], mat=C, skip="b", name="temple")
    zf = Tm["z1"] + 0.06
    for k in range(7):
        bx0 = Tm["x0"] + 6.0 + k * 10.0
        sc.quad([(bx0, L6, zf), (bx0 + 6.4, L6, zf), (bx0 + 6.4, L6 + 18.0, zf), (bx0, L6 + 18.0, zf)],
                ("#d9984f", "#f4c27a"), kind="glow", name="loggia")
    sc.quad([(-20.0, L6 + 26.0, zf), (20.0, L6 + 26.0, zf), (20.0, L6 + 44.0, zf), (-20.0, L6 + 44.0, zf)],
            C.tinted("relief", 1.12), kind="wall", name="relief")
    for (a, b_) in (((Tm["x0"], Tm["y1"], Tm["z1"] - 0.2), (Tm["x1"], Tm["y1"], Tm["z1"] - 0.2)),
                    ((Tm["x0"], Tm["y1"], Tm["z0"] + 0.2), (Tm["x1"], Tm["y1"], Tm["z0"] + 0.2))):
        sc.parapet(a, b_, h=1.5, t=0.4, mat=PA)
    # ---- the Temple Stair hall (axis) with its tall openings
    H_ = HALL
    hz0, hz1 = CZ - (R0 + H_["s1"]), CZ - (R0 + H_["s0"])
    sc.box(H_["x0"], H_["x1"], H_["y0"], H_["y1"], hz0, hz1, mat=C, skip="b", name="temple_stair")
    for (ya, yb) in ((H_["y0"] + 2.0, H_["y0"] + 14.0), (H_["y0"] + 26.0, H_["y0"] + 38.0)):
        sc.quad([(-4.0, ya, hz1 + 0.06), (4.0, ya, hz1 + 0.06), (4.0, yb, hz1 + 0.06), (-4.0, yb, hz1 + 0.06)],
                "#141c21", kind="wall", name="hall_slot")
    # ---- the sign on the cavea axis riser
    s_sign = 72.0
    zs = CZ - (R0 + s_sign) + 0.15
    sc.quad([(-30.0, L5 + 8.5, zs), (30.0, L5 + 8.5, zs), (30.0, L5 + 17.5, zs), (-30.0, L5 + 17.5, zs)],
            ("#f6c27a", "#e09548"), kind="glow", name="sign")
    # ---- lift slots on the tips, cheeks and the tongue (dark recesses with a cab)
    for l in LIFTS:
        if l["id"].startswith("STEM"):
            continue
        (ax, az), (nx, nz) = l["at"], l["normal"]
        tx, tz = -nz, nx
        y0, y1 = l["stops"][0]["y"], l["stops"][1]["y"]
        e = 0.08
        pts = [(ax + tx * -1.7 + nx * e, y0, az + tz * -1.7 + nz * e), (ax + tx * 1.7 + nx * e, y0, az + tz * 1.7 + nz * e),
               (ax + tx * 1.7 + nx * e, y1 + 4.0, az + tz * 1.7 + nz * e), (ax + tx * -1.7 + nx * e, y1 + 4.0, az + tz * -1.7 + nz * e)]
        _face(sc, pts, (nx, 0, nz), gk.CONCRETE_DARK.tinted("slot", 0.45), kind="wall", name="slot")
        cy = y0 + (y1 - y0) * 0.55
        e2 = 0.12
        cab = [(ax + tx * -1.3 + nx * e2, cy, az + tz * -1.3 + nz * e2), (ax + tx * 1.3 + nx * e2, cy, az + tz * 1.3 + nz * e2),
               (ax + tx * 1.3 + nx * e2, cy + 3.1, az + tz * 1.3 + nz * e2), (ax + tx * -1.3 + nx * e2, cy + 3.1, az + tz * -1.3 + nz * e2)]
        sc.quad(cab, ("#f0b768", "#c9893f"), kind="glow", name="cab")
        # the top landing balcony (horns, cheek gates)
        if l["stops"][1]["floor"].startswith(("HORN", "CHEEKBAL")):
            q = FLOOR_BY[l["stops"][1]["floor"]]["quads"][0]
            yb = l["stops"][1]["y"]
            pts = [(p[0], yb, p[1]) for p in q]
            _face(sc, pts, (0, 1, 0), FL, name="balcony")
            pts2 = [(p[0], yb - 2.0, p[1]) for p in q]
            for k in range(4):
                a, b_ = q[k], q[(k + 1) % 4]
                quad = [(a[0], yb - 2.0, a[1]), (b_[0], yb - 2.0, b_[1]), (b_[0], yb, b_[1]), (a[0], yb, a[1])]
                cxq = sum(p[0] for p in q) / 4
                czq = sum(p[1] for p in q) / 4
                mx, mz = (a[0] + b_[0]) / 2 - cxq, (a[1] + b_[1]) / 2 - czq
                _face(sc, quad, (mx, 0, mz), FA, kind="wall", name="balcony")
    # ---- the stair runs: pale bands half in the riser (far), true flights (near)
    for r in RUNS:
        s_r = r["riser_s"]
        for (ta, tb, ya, yb, seg) in r["flights"]:
            pa, _ = along(s_r, ta)
            pb, _ = along(s_r, tb)
            nh = seg_normal(seg)
            lo, hi = -STAIR_W / 2.0, STAIR_W / 2.0
            band = [(pa[0] + nh[0] * lo, ya, pa[1] + nh[1] * lo), (pb[0] + nh[0] * lo, yb, pb[1] + nh[1] * lo),
                    (pb[0] + nh[0] * hi, yb, pb[1] + nh[1] * hi), (pa[0] + nh[0] * hi, ya, pa[1] + nh[1] * hi)]
            if lod == "near" and _near_ok(near, [(pa[0], 0, pa[1]), (pb[0], 0, pb[1])]):
                d = (pb[0] - pa[0], pb[1] - pa[1])
                Ld = math.hypot(*d)
                d = (d[0] / Ld, d[1] / Ld)
                fa = (pa[0] + nh[0] * (lo + 1.0), ya, pa[1] + nh[1] * (lo + 1.0))
                fb = (pa[0] + nh[0] * hi, ya, pa[1] + nh[1] * hi)
                sc.stair(fa, fb, yb - ya, Ld, side_walls=True, wall_w=1.0, wall_h=1.1, direction=d, end_block=False)
            else:
                _face(sc, band, (0, 1, 0), ST, kind="top", z_bias=-4.0, name="stairband")
                # the outer side wall of the run (a solid sloping parapet, the only barrier it needs)
                wall = [(pa[0] + nh[0] * lo, ya - 0.2, pa[1] + nh[1] * lo), (pb[0] + nh[0] * lo, yb - 0.2, pb[1] + nh[1] * lo),
                        (pb[0] + nh[0] * lo, yb + 1.1, pb[1] + nh[1] * lo), (pa[0] + nh[0] * lo, ya + 1.1, pa[1] + nh[1] * lo)]
                _face(sc, wall, (-nh[0], 0, -nh[1]), PA, kind="wall", z_bias=-4.5, name="stairwall")
    # ---- near: parapets along the drop edges, planters, shop recesses
    if lod == "near" and near is not None:
        for prof, segs in ((PROFILE_U, U_SEGS), (PROFILE_S, S_SEGS)):
            for (s0, y0), (s1, y1) in zip(prof[:-1], prof[1:]):
                if abs(y1 - y0) > 1e-6 or y0 < L3:
                    continue
                L = uline(s0)
                for i in segs:
                    a, b_ = L[i], L[i + 1]
                    if not _near_ok(near, [(a[0], 0, a[1]), (b_[0], 0, b_[1]), ((a[0] + b_[0]) / 2, 0, (a[1] + b_[1]) / 2)]):
                        continue
                    nh = seg_normal(i)
                    # the drop edge of terrace (s0..s1) is at s0 for inner terraces (toward the court)
                    inner = y0 >= L4 - 1e-6 and s0 < (86.0 if prof is PROFILE_U else 166.0)
                    se = s0 if inner else s1
                    E_ = uline(se)
                    a, b_ = E_[i], E_[i + 1]
                    off = 0.2 if inner else -0.2
                    pa = (a[0] + nh[0] * off, y0, a[1] + nh[1] * off)
                    pb = (b_[0] + nh[0] * off, y0, b_[1] + nh[1] * off)
                    sc.parapet(pa, pb, h=1.1, t=0.35, mat=PA)
                    # a planter tub row on the parapet line (2.5 m wide, 0.9 m high)
                    inn = 1.6 if inner else -1.6
                    qa = (a[0] + nh[0] * (off + inn), y0, a[1] + nh[1] * (off + inn))
                    qb = (b_[0] + nh[0] * (off + inn), y0, b_[1] + nh[1] * (off + inn))
                    sc.parapet(qa, qb, h=0.9, t=2.4, mat=CD)
        for s in SHOPS:
            if s["p0"] is None or not _near_ok(near, [(s["p0"][0], 0, s["p0"][1])]):
                continue
            s_back = 20.0 if s["floor"] == "I244" else 46.0
            y = FLOOR_BY[s["floor"]]["y"]
            nh = seg_normal(s["seg"])
            e = -0.06
            a, b_ = s["p0"], s["p1"]
            pts = [(a[0] + nh[0] * e, y, a[1] + nh[1] * e), (b_[0] + nh[0] * e, y, b_[1] + nh[1] * e),
                   (b_[0] + nh[0] * e, y + 4.2, b_[1] + nh[1] * e), (a[0] + nh[0] * e, y + 4.2, a[1] + nh[1] * e)]
            _face(sc, pts, (-nh[0], 0, -nh[1]), CD.tinted("recess", 0.55), kind="wall", name="shop_recess")
    return sc


# ---------------------------------------------------------------------------------------------
# drawings
# ---------------------------------------------------------------------------------------------
STY = dict(bg="#0c1014", solid="#26323a", edge="#6f8b93", garden="#6b6a2a", glass="#a57844", glass_edge="#f6c27a",
           shop="#d08e4d", home="#34444c", lift="#f6c27a", stair="#c9d3d4", water="#3d5361", layer="#34505c",
           label="#c9d3d4", note="#8fa3a8")


def _mpl():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    matplotlib.rcParams["svg.fonttype"] = "none"
    matplotlib.rcParams["font.family"] = "DejaVu Sans"
    return plt


def _save(fig, name):
    for ext in ("svg", "png"):
        p = os.path.join(OUT, "%s.%s" % (name, ext))
        dpi = None
        if ext == "png":                       # about 1500 px wide after the tight crop
            fig.canvas.draw()
            w_in = fig.get_tightbbox(fig.canvas.get_renderer()).width
            dpi = 1500.0 / (w_in + 0.2)
        fig.savefig(p, facecolor=fig.get_facecolor(), bbox_inches="tight", dpi=dpi)
    return os.path.join(OUT, name + ".png")


def draw_section():
    """north-south section on the axis (x = 0), seen from the west: south (the city) on the LEFT"""
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle
    fig = plt.figure(figsize=(10.4, 7.2), facecolor=STY["bg"])
    ax = fig.add_axes([0.06, 0.06, 0.9, 0.88])
    ax.set_facecolor(STY["bg"])
    H = lambda z: -z                         # plot x = north (z negative) to the right
    sol = dict(facecolor=STY["solid"], edgecolor=STY["edge"], linewidth=0.8)
    # beyond the cut: the east arm in elevation (ghost) -- its stepped crest silhouette
    gx = [H(ZT), H(ZT), H(CZ), H(CZ - (R0 + 86) * math.sin(math.radians(40)) / math.cos(math.radians(10)))]
    ghost = [(H(ZT), L2), (H(ZT), L5)]
    ghost += [(H(CZ - 30.0), L5)]
    ax.add_patch(Polygon([(H(ZT), FOUND), (H(ZT), L5), (H(CZ - 120.0), L5), (H(CZ - 120.0), FOUND)], closed=True,
                         facecolor="#1a2328", edgecolor="#3d4f56", linewidth=0.6, linestyle=(0, (3, 2)), zorder=1))
    ax.text(H(130.0), L5 - 22, "east arm beyond the cut\n(crest L5 316)", color=STY["note"], fontsize=7.5, ha="center",
            zorder=9)
    # cut: the cavea profile on the axis (z = CZ - (R0 + s))
    pts = [(H(CZ - (R0 + s)), y) for (s, y) in PROFILE_S]
    pts = [(H(CZ - R0), FOUND)] + pts
    ax.add_patch(Polygon(pts, closed=True, zorder=3, **sol))
    # cut: the court floor slab and plinth under it, the forecourt tongue, the south plinth
    ax.add_patch(Polygon([(H(CZ - R0), L3), (H(TONGUE["z1"]), L3), (H(TONGUE["z1"]), L2), (H(L2_SOUTH["z1"]), L2),
                          (H(L2_SOUTH["z1"] + 22), FOUND), (H(CZ - R0), FOUND)], closed=True, zorder=3, **sol))
    # palm house (central vault in long section) and gables
    zn = vault_north(2)
    for (z0, z1) in ((zn, STEM["z0"]), (STEM["z1"], GLASS_S)):
        ax.add_patch(Rectangle((H(z1), L3), z1 - z0, VAULT_SPRING + VAULT_RISE - L3, facecolor=STY["glass"], alpha=0.55,
                               edgecolor=STY["glass_edge"], linewidth=0.8, zorder=2))
    for k in range(1, 12):
        z = GLASS_S - k * 24.0
        if z > zn and not (STEM["z0"] - 2 < z < STEM["z1"] + 2):
            ax.plot([H(z), H(z)], [L3, VAULT_SPRING + VAULT_RISE], color=STY["glass_edge"], lw=0.35, alpha=0.6, zorder=2)
    # lake + palms (gardens) inside
    ax.add_patch(Rectangle((H(180.0), L3), 70, 1.6, facecolor=STY["water"], edgecolor="none", zorder=4))
    for z in (-60, -30, 0, 80, 100, 190):
        ax.plot([H(z), H(z)], [L3, L3 + 26], color=STY["garden"], lw=1.2, zorder=4)
        ax.add_patch(Polygon([(H(z) - 6, L3 + 24), (H(z), L3 + 30), (H(z) + 6, L3 + 24)], closed=True,
                             facecolor=STY["garden"], edgecolor="none", zorder=4))
    # the stem
    st = STEM
    ax.add_patch(Rectangle((H(st["z1"]), L3), 2 * STEM_H, st["top"] - L3, zorder=5, **sol))
    ax.add_patch(Rectangle((H(CZ + 8), st["plinth"][0]), 16, 4, zorder=5, **sol))
    ax.add_patch(Polygon([(H(CZ + 3.2), st["plinth"][1]), (H(CZ - 3.2), st["plinth"][1]), (H(CZ - 2), st["statue_top"]),
                          (H(CZ + 2), st["statue_top"])], closed=True, facecolor="#4a3f33", edgecolor=STY["edge"], lw=0.6, zorder=5))
    # bridges in section: N4 (cut), E/W bridges beyond (thin bands)
    for b in BRIDGES:
        if b["id"] == "N4":
            ax.add_patch(Rectangle((H(b["z1"]), b["y"] - 6), b["z1"] - b["z0"], 6, zorder=5, **sol))
        elif b["id"] in ("W4", "E4", "W5", "E5"):
            ax.add_patch(Rectangle((H(b["z1"]), b["y"] - 6), b["z1"] - b["z0"], 6, facecolor="#1f2a30",
                                   edgecolor=STY["edge"], lw=0.5, zorder=4))
        elif b["id"] == "HALT":
            ax.add_patch(Rectangle((H(b["z1"]), b["y"] - 7), b["z1"] - b["z0"], 7, zorder=5, **sol))
            ax.add_patch(Rectangle((H(HALT["z_platform"]), b["y"] + 6), HALT["z_platform"] - b["z0"], 1, zorder=5, **sol))
            for (z0, z1, yb) in HALT["piers"]:
                ax.add_patch(Rectangle((H(z1), yb), z1 - z0, b["y"] - 7 - yb, zorder=5, **sol))
            ax.add_patch(Rectangle((H(b["z0"] + 75), b["y"] + 0.6), 70, 4, facecolor="#3a4248", edgecolor=STY["glass_edge"],
                                   lw=0.6, zorder=6))
        elif b["id"] == "MOUTH":
            ax.add_patch(Rectangle((H(b["z1"]), b["y"] - 6), b["z1"] - b["z0"], 6, zorder=6, **sol))
    # galleries/ring
    ax.add_patch(Rectangle((H(st["z1"] + 6.5), L5 - 2.5), 2 * STEM_H + 13, 2.5, zorder=6, **sol))
    ax.add_patch(Rectangle((H(st["z1"] + 6), L4 - 2), 6, 2, zorder=6, **sol))
    # temple
    Tm = TEMPLE
    ax.add_patch(Rectangle((H(Tm["z1"]), Tm["y0"]), Tm["z1"] - Tm["z0"], Tm["y1"] - Tm["y0"], zorder=5, **sol))
    ax.add_patch(Rectangle((H(Tm["z1"]) - 0.5, L6), 3.0, 18, facecolor=STY["glass_edge"], edgecolor="none", zorder=6))
    # temple stair hall
    hz0, hz1 = CZ - (R0 + HALL["s1"]), CZ - (R0 + HALL["s0"])
    ax.add_patch(Rectangle((H(hz1), HALL["y0"]), hz1 - hz0, HALL["y1"] - HALL["y0"], zorder=5, **sol))
    n = 18
    for k in range(n):
        ya = HALL["y0"] + k * 48.0 / n
        xa, xb = (H(hz1) + 2, H(hz0) - 2) if k % 2 == 0 else (H(hz0) - 2, H(hz1) + 2)
        ax.plot([xa, xb], [ya, ya + 48.0 / n], color=STY["stair"], lw=0.5, zorder=6)
    # homes (bands in the cavea risers) and shops (I244/I280 fronts on the cut)
    for s_line, lo, hi in ((20.0, L4 + 4.2, L4 + 18), (30.0, L4 + 18, L4 + 36), (46.0, L4 + 40, L4 + 54),
                           (56.0, L4 + 54, L5), (72.0, L5, L5 + 24), (82.0, L5 + 28, L5 + 48), (96.0, L5 + 48, L5 + 72),
                           (106.0, L5 + 72, L6)):
        x = H(CZ - (R0 + s_line))
        ax.add_patch(Rectangle((x, lo), 8.0, hi - lo - 1.0, facecolor=STY["home"], edgecolor="none", zorder=6))
    for s_line, y in ((20.0, L4), (46.0, L4 + 36), (82.0, L5 + 24)):
        x = H(CZ - (R0 + s_line))
        ax.plot([x - 0.2, x - 0.2], [y, y + 4.5], color=STY["shop"], lw=2, zorder=7)
    # gardens: parapet planters on the cut terraces
    for (fid, y, s0, s1) in FLOORS_S:
        if y >= L4 and s0 < 170:
            ax.add_patch(Rectangle((H(CZ - (R0 + s0)), y), 3.0, 1.6, facecolor=STY["garden"], edgecolor="none", zorder=7))
    # lifts (projected on the section)
    for l in LIFTS:
        (ax_, az), (nx, nz) = l["at"], l["normal"]
        if l["id"].startswith("CHEEK"):
            if l["id"].endswith("W"):
                continue
            z = az
        elif l["id"].startswith("TIP"):
            if l["id"].endswith("W"):
                continue
            z = az + 1.5
        elif l["id"] == "STEM_W":
            z = SLOT_Z - 3
        else:
            z = az
        y0, y1 = l["stops"][0]["y"], l["stops"][1]["y"]
        ax.plot([H(z), H(z)], [y0, y1], color=STY["lift"], lw=1.6, zorder=8)
        ax.plot([H(z), H(z)], [y0, y1], "o", color=STY["lift"], ms=3.2, zorder=8)
    # arm stairs projected: the E arm diagonal (beyond the cut) as a hatched band
    for r in RUNS:
        if not r["id"].startswith("ARM_E"):
            continue
        for (ta, tb, ya, yb, seg) in r["flights"]:
            pa, _ = along(r["riser_s"], ta)
            pb, _ = along(r["riser_s"], tb)
            ax.plot([H(pa[1]), H(pb[1])], [ya, yb], color=STY["stair"], lw=1.0, alpha=0.55, zorder=2)
    # city layers
    xl0, xl1 = H(400.0), H(-480.0)
    for k, y in LAYERS.items():
        if y > 600:
            continue
        ax.plot([xl0, xl1], [y, y], color=STY["layer"], lw=0.7, ls=(0, (6, 4)), zorder=0)
        ax.text(xl0 - 8, y, "%s %d" % (k, y), color=STY["note"], fontsize=7.5, ha="right", va="center")
    # ghosts: a 120 m city lot and the casino's height
    gx0 = H(-400.0)
    ax.add_patch(Rectangle((gx0, -40), 120, 721 + 40, facecolor="none", edgecolor="#4a5a60", lw=0.7, ls=(0, (2, 2)), zorder=0))
    ax.text(gx0 + 60, 700, "casino\n721 m\n(ghost on a\n120 m lot)", color=STY["note"], fontsize=7.5, ha="center", va="top")
    # labels
    box = dict(boxstyle="square,pad=0.15", facecolor=STY["bg"], edgecolor="none", alpha=0.85)

    def lab(n, x, y, txt, ha="left", lead=None):
        ax.text(x, y, "%s %s" % (n, txt) if n else txt, color=STY["label"], fontsize=8.5, ha=ha, va="center", zorder=10,
                bbox=box)
        if lead:
            ax.plot([x if ha == "left" else lead[0], lead[0]], [y, lead[1]], color=STY["note"], lw=0.5, zorder=9)
    lab("2", H(130.0), L3 + 52, "PALM FLOOR 144\nglass to 228", ha="center")
    lab("3", H(CZ) - 30, L5 + 52, "THE STEM, clock,\nthe Gardener (352)", ha="right", lead=(H(CZ) - 2, 350))
    lab("4", H(290.0), L4 + 40, "NORTH HILL HALT 262", ha="center")
    lab("", H(222.0), L4 + 6, "Mouth Bridge", ha="right")
    lab("8", H(CZ - (R0 + 86)) - 30, L5 + 84, "CAVEA STEPS 364", ha="right", lead=(H(CZ - (R0 + 86)) + 2, L5 + 50))
    lab("9", H(TEMPLE["z1"]) - 4, TEMPLE["y1"] + 14, "TEMPLE 412-468", ha="left")
    lab("1", H(CZ - R0) + 4, L4 + 9, "GLASS PROMENADE 244")
    lab("", H(TONGUE["z0"]) - 44, L3 + 9, "FORECOURT 144", ha="center")
    lab("10", H(L2_SOUTH["z1"]) + 2, L2 + 12, "LOWER MARKET 80")
    lab("", H(CZ - (R0 + 72)) - 40, L5 + 30, "sign THE GARDENS", ha="center", lead=(H(CZ - (R0 + 72)) - 1, L5 + 13))
    ax.text(H(330.0), FOUND - 18, "S  (city)", color=STY["note"], fontsize=8)
    ax.text(H(-360.0), FOUND - 18, "N", color=STY["note"], fontsize=8, ha="right")
    ax.text(H(-150.0), FOUND + 40, "back of the cavea: private\ngardens and service", color=STY["note"], fontsize=7.5,
            ha="center")
    ax.text(H(400.0), FOUND - 52, "lifts (gold): stem S express L3-L5 on the axis, stem W L3-L4 (behind), cheek L4-L6 and "
            "tip L2-L5 (projected),\nmarket L2-L3.  Faint diagonal: the east arm stair, projected.",
            color=STY["note"], fontsize=7.5, ha="left")
    # scale bar
    sx, sy = H(-230.0), 640
    ax.plot([sx, sx + 100], [sy, sy], color=STY["label"], lw=1.5)
    ax.text(sx + 50, sy + 8, "100 m", color=STY["label"], fontsize=8, ha="center")
    ax.text(H(400.0), 770, "THE CRESCENT  section on the axis (x 0), looking east; south and the city on the left",
            color=STY["label"], fontsize=11)
    ax.set_xlim(H(420.0) - 60, H(-480.0))
    ax.set_ylim(FOUND - 60, 800)
    ax.set_aspect("equal")
    ax.axis("off")
    return _save(fig, "crescent_section")


def draw_plan():
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle, Circle
    fig = plt.figure(figsize=(10.4, 9.6), facecolor=STY["bg"])
    ax = fig.add_axes([0.03, 0.03, 0.94, 0.92])
    ax.set_facecolor(STY["bg"])
    P = lambda p: (p[0], -p[1])               # plot: north up
    # level shading of the terraces (darker = lower)
    shade = {80: "#1b2429", 144: "#1e282e", 194: "#202b31", 244: "#26323a", 262: "#29363e", 280: "#2c3a42",
             298: "#2f3e46", 316: "#33434b", 340: "#374851", 364: "#3b4d56", 388: "#3f525b", 412: "#45596a"}
    shade[412] = "#46596 2".replace(" ", "")
    shade[412] = "#465962"
    allf = [(f, U_SEGS) for f in FLOORS_U] + [(f, S_SEGS) for f in FLOORS_S]
    for (fid, y, s0, s1), segs in allf:
        if fid in ("I244", "I262", "I280", "I298", "I316") and segs is S_SEGS:
            continue
        if fid in ("I244", "I262", "I280", "I298"):
            segs = range(11)
        if fid == "I316" and segs is U_SEGS:
            pass
        for q in strip_quads(s0, s1, segs):
            ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor=shade.get(int(y), "#26323a"),
                                 edgecolor=STY["edge"], lw=0.4, zorder=2))
        if fid == "I316" and segs is U_SEGS:
            for q in strip_quads(56.0, 72.0, S_SEGS):
                ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor=shade[316], edgecolor=STY["edge"], lw=0.4, zorder=2))
    # plinth outline and south parts
    base_u, base_s = PROFILE_U[-1][0], PROFILE_S[-1][0]
    for q in strip_quads(FLOORS_U[-1][3], base_u, U_SEGS) + strip_quads(FLOORS_S[-1][3], base_s, S_SEGS):
        ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor="#141b20", edgecolor="#3a4a50", lw=0.4, zorder=1))
    for q in FLOOR_BY["L2S"]["quads"]:
        ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor=shade[80], edgecolor=STY["edge"], lw=0.6, zorder=2))
    T = TONGUE
    ax.add_patch(Polygon([P((T["x0"], T["z0"])), P((T["x1"], T["z0"])), P((T["x1"], T["z1"])), P((T["x0"], T["z1"]))],
                         closed=True, facecolor=shade[144], edgecolor=STY["edge"], lw=0.8, zorder=2))
    # court floor
    arc = uline(0.0)
    court = [(-R0, ZT), (-R0, CZ)] + arc[1:11] + [(R0, CZ), (R0, ZT)]
    ax.add_patch(Polygon([P(p) for p in court], closed=True, facecolor="#1a2226", edgecolor=STY["edge"], lw=0.8, zorder=2))
    # gardens: parapet planters
    for g in GARDENS:
        pass
    for fid, s_edge, w in (("I244", 0.0, 3.0), ("I280", 30.0, 3.0), ("I316", 56.0, 3.0), ("I364", 82.0, 4.0),
                           ("I262", 20.0, 2.0), ("I298", 46.0, 2.0)):
        segs = range(11) if fid in ("I244", "I280", "I262", "I298", "I316") else S_SEGS
        for q in strip_quads(s_edge, s_edge + w, segs):
            ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor=STY["garden"], edgecolor="none", zorder=3))
    for side in (-1, 1):
        x0 = side * (R0 + 56.0)
        ax.add_patch(Polygon([P((x0, 170.0)), P((x0 + side * 30, 170.0)), P((x0 + side * 30, ZT)), P((x0, ZT))], closed=True,
                             facecolor=STY["garden"], edgecolor="none", alpha=0.9, zorder=3))
    # rim lawns either side of the temple
    for q in strip_quads(116.0, 160.0, [3, 4, 6, 7]):
        ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor=STY["garden"], edgecolor="none", alpha=0.75, zorder=3))
    # glass vaults
    for i in range(5):
        xa, xb = VAULT_X[i], VAULT_X[i + 1]
        zn = vault_north(i)
        ax.add_patch(Rectangle((xa + 0.6, -GLASS_S), xb - xa - 1.2, GLASS_S - zn, facecolor=STY["glass"], alpha=0.55,
                               edgecolor=STY["glass_edge"], lw=0.8, zorder=4))
        z = GLASS_S
        while z > zn:
            ax.plot([xa + 1, xb - 1], [-z, -z], color=STY["glass_edge"], lw=0.25, alpha=0.5, zorder=4)
            z -= 12.0
    ax.add_patch(Rectangle((-60, -180), 120, 70, facecolor=STY["water"], edgecolor="none", zorder=5))
    ax.add_patch(Rectangle((-12, -154), 24, 24, facecolor=STY["solid"], edgecolor=STY["edge"], lw=0.6, zorder=6))
    # stem, galleries
    st = STEM
    ax.add_patch(Rectangle((st["x0"] - 6.5, -(st["z1"] + 6.5)), 2 * STEM_H + 13, 2 * STEM_H + 13, facecolor="#2b3840",
                           edgecolor=STY["edge"], lw=0.5, zorder=6))
    ax.add_patch(Rectangle((st["x0"], -st["z1"]), 2 * STEM_H, 2 * STEM_H, facecolor=STY["solid"], edgecolor=STY["edge"], lw=0.8, zorder=7))
    ax.add_patch(Circle((0, -CZ), 4, facecolor="#4a3f33", edgecolor=STY["edge"], lw=0.6, zorder=8))
    # bridges
    for b in BRIDGES:
        ax.add_patch(Rectangle((b["x0"], -b["z1"]), b["x1"] - b["x0"], b["z1"] - b["z0"],
                               facecolor="#3a4a52" if b["y"] > L4 + 1 else "#33424a", edgecolor=STY["edge"], lw=0.8,
                               zorder=6 if b["id"] != "HALT" else 5))
    ax.add_patch(Rectangle((-1.5, -(HALT["z_platform"])), 3, HALT["z_platform"] - HALT["z0"], facecolor="#1a2226",
                           edgecolor="none", zorder=6))
    # temple + hall
    Tm = TEMPLE
    ax.add_patch(Rectangle((Tm["x0"], -Tm["z1"]), Tm["x1"] - Tm["x0"], Tm["z1"] - Tm["z0"], facecolor=STY["solid"],
                           edgecolor=STY["edge"], lw=1.0, zorder=7))
    ax.plot([Tm["x0"] + 5, Tm["x1"] - 5], [-Tm["z1"] - 1, -Tm["z1"] - 1], color=STY["glass_edge"], lw=2, zorder=8)
    hz0, hz1 = CZ - (R0 + HALL["s1"]), CZ - (R0 + HALL["s0"])
    ax.add_patch(Rectangle((HALL["x0"], -hz1), HALL["x1"] - HALL["x0"], hz1 - hz0, facecolor=STY["solid"],
                           edgecolor=STY["stair"], lw=0.8, hatch="////", zorder=7))
    # stair runs
    for r in RUNS:
        for (ta, tb, ya, yb, seg) in r["flights"]:
            pa, _ = along(r["riser_s"], ta)
            pb, _ = along(r["riser_s"], tb)
            nh = seg_normal(seg)
            q = [(pa[0] - nh[0] * 3.5, pa[1] - nh[1] * 3.5), (pb[0] - nh[0] * 3.5, pb[1] - nh[1] * 3.5),
                 (pb[0] + nh[0] * 3.5, pb[1] + nh[1] * 3.5), (pa[0] + nh[0] * 3.5, pa[1] + nh[1] * 3.5)]
            ax.add_patch(Polygon([P(p) for p in q], closed=True, facecolor="#5c6669", edgecolor=STY["stair"], lw=0.5,
                                 hatch="||||", zorder=5))
    # shops
    for s in SHOPS:
        if s["p0"] is None:
            continue
        nh = seg_normal(s["seg"])
        a = (s["p0"][0] - nh[0] * 0.8, s["p0"][1] - nh[1] * 0.8)
        b = (s["p1"][0] - nh[0] * 0.8, s["p1"][1] - nh[1] * 0.8)
        ax.plot([a[0], b[0]], [-a[1], -b[1]], color=STY["shop"], lw=2, solid_capstyle="butt", zorder=6)
    # arcades
    for k in (2, 8):
        for s0, s1 in ((20.0, FLOORS_U[1][2]),):
            a = uline(s0)
            b = uline(s1)
            pa = ((a[k][0] + a[k + 1][0]) / 2, (a[k][1] + a[k + 1][1]) / 2)
            pb = ((b[k][0] + b[k + 1][0]) / 2, (b[k][1] + b[k + 1][1]) / 2)
            ax.plot([pa[0], pb[0]], [-pa[1], -pb[1]], color=STY["shop"], lw=5, alpha=0.6, zorder=6)
            ax.plot([pa[0], pb[0]], [-pa[1], -pb[1]], color=STY["bg"], lw=1.2, zorder=6)
    # lifts
    for l in LIFTS:
        (x, z) = l["at"]
        ax.add_patch(Circle((x, -z), 4.0, facecolor=STY["lift"], edgecolor=STY["bg"], lw=0.6, zorder=9))
    # berths
    for b in MODEL["berths"]:
        x, z = b["at"]
        ax.add_patch(Rectangle((x - 9, -z - 12), 18, 24, facecolor="none", edgecolor=STY["note"], lw=0.8, ls=(0, (2, 1.5)), zorder=8))
    # labels (numbers at the landmarks, legend list at the side)
    for lm in LANDMARKS:
        x, y, z = lm["p"]
        ax.add_patch(Circle((x, -z), 7.5, facecolor=STY["bg"], edgecolor=STY["label"], lw=0.8, zorder=10))
        ax.text(x, -z, str(lm["n"]), color=STY["label"], fontsize=7.5, ha="center", va="center", zorder=11)
    leg_x, leg_y = 395.0, 330.0
    ax.text(leg_x, leg_y + 22, "named places", color=STY["label"], fontsize=9)
    for k, lm in enumerate(LANDMARKS):
        ax.text(leg_x, leg_y - k * 17, "%d  %s" % (lm["n"], lm["name"]), color=STY["note"], fontsize=7.5, va="center")
    ly = leg_y - len(LANDMARKS) * 17 - 22
    items = [("terraces (darker = lower; L2 80 ... rim 412)", "#33434b", "box"), ("gardens / planters", STY["garden"], "box"),
             ("glass vaults (palm house), crown 228", STY["glass"], "box"), ("water", STY["water"], "box"),
             ("shopfronts", STY["shop"], "line"), ("open stair runs (23-24 deg)", "#5c6669", "box"),
             ("lift slots (two-stop)", STY["lift"], "dot"), ("speeder berths", STY["note"], "dash")]
    for k, (t, c, kind) in enumerate(items):
        yy = ly - k * 16
        if kind == "box":
            ax.add_patch(Rectangle((leg_x, yy - 5), 16, 10, facecolor=c, edgecolor=STY["edge"], lw=0.4))
        elif kind == "line":
            ax.plot([leg_x, leg_x + 16], [yy, yy], color=c, lw=2)
        elif kind == "dot":
            ax.add_patch(Circle((leg_x + 8, yy), 4, facecolor=c))
        else:
            ax.add_patch(Rectangle((leg_x, yy - 5), 16, 10, facecolor="none", edgecolor=c, ls=(0, (2, 1.5))))
        ax.text(leg_x + 22, yy, t, color=STY["note"], fontsize=7.5, va="center")
    # site, lot, scale, north
    ax.add_patch(Rectangle((-435, -345), 870, 720, facecolor="none", edgecolor="#3a4a50", lw=0.6, ls=(0, (5, 4)), zorder=0))
    ax.text(-430, -338, "site A (cleared outer lots), world x -285..585, d 495..1215", color=STY["note"], fontsize=7.5)
    ax.add_patch(Rectangle((-435, -495), 120, 120, facecolor="none", edgecolor="#4a5a60", lw=0.7, ls=(0, (2, 2))))
    ax.text(-375, -435, "120 m\ncity lot", color=STY["note"], fontsize=7.5, ha="center", va="center")
    ax.plot([-200, -100], [-470, -470], color=STY["label"], lw=1.5)
    ax.text(-150, -460, "100 m", color=STY["label"], fontsize=8, ha="center")
    ax.annotate("N", xy=(-200, -400), xytext=(-200, -455), color=STY["label"], fontsize=9, ha="center",
                arrowprops=dict(arrowstyle="->", color=STY["label"], lw=1))
    ax.text(130, -385, "to the city: NORTH HILL BRIDGE (L4) from F1", color=STY["note"], fontsize=7.5, ha="center")
    ax.text(0, -415, "high line up the E|F canyon (y 262)", color=STY["note"], fontsize=7.5, ha="center")
    ax.text(-430, 460, "THE CRESCENT  plan of the public levels (L2 80 to the rim 412)", color=STY["label"], fontsize=11)
    ax.set_xlim(-445, 700)
    ax.set_ylim(-500, 480)
    ax.set_aspect("equal")
    ax.axis("off")
    return _save(fig, "crescent_plan")


if __name__ == "__main__":
    validate()
    print(draw_section())
    print(draw_plan())
