#!/usr/bin/env python3
"""cleft_model.py -- THE GARDENS, direction B "THE CLEFT": the megastructure as DATA.

    python gardens/concepts/cleft_model.py        validate() + the two drawings (section, plan)

A stepped concrete ridge split by a vertical gorge 80 m wide on the axis of the E|F canyon.
The two hills (WEST HILL to L7, EAST HILL to L6) step down on their outer faces as battered
garden terraces; the gorge walls are sheer, cut with verandas, two long stair diagonals and the
lifts; bridges cross at L3, L4, L5 and L6; the twin glass vaults of the Palm Market fill the
gorge floor at L3; the Temple Gate lies across the gap at L6-L7; the high line ends in the
NORTH HILL halt inside the south mouth.

COORDINATES (as cam.py and gk3d.py): LOCAL metres, origin at the plan centre, x = east,
z = SOUTH (+z is the city side and the main front), y = WORLD height (L2 80 ... L7 480).
World position of the local origin: SITE["world_centre"] = (x 150, d 820); world x = x + 150,
world d = 820 - z.

MODEL is a plain dict (no kit import needed to read it). validate() checks and counts.
build_massing(scene, lod, near) emits the solids through gk3d's Scene API.
draw_section() / draw_plan() make the two matplotlib drawings from MODEL.
"""
from __future__ import annotations

import heapq
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = "C:/code/darkdeco/screenshots/gardens/_work"

# ---------------------------------------------------------------------------------------------
# constants (every number below is derived from these)
# ---------------------------------------------------------------------------------------------
LY = {"L1": 0.0, "L2": 80.0, "L3": 144.0, "L4": 244.0, "L5": 316.0, "L6": 412.0, "L7": 480.0, "L8": 568.0}
SITE_X, SITE_D = 150.0, 820.0        # world x, d of the local origin (site option A)
HX, HZ = 380.0, 270.0                # half extents of the L2 plinth top (760 x 540)
GX = 40.0                            # gorge half width (gorge x -40..40, world x 110..190)
PLINTH_Y0, PLINTH_OUT = -150.0, 25.0  # plinth foot (lost in haze) and its batter on outer sides
RING, PROM, LEDGE, BATTER = 16.0, 18.0, 6.0, 1.0   # south / north faces: L2 ring, layer promenade, ledge, riser batter
O_RING, O_PROM, O_LEDGE = 16.0, 16.0, 3.0           # outer (east / west) faces: steeper, 3 m planted cornices
GAPS = [("L2", "L3", 4), ("L3", "L4", 7), ("L4", "L5", 5), ("L5", "L6", 6), ("L6", "L7", 5)]
TOP = {"W": "L7", "E": "L6"}
VER_D, VER_H = 14.0, 9.0             # gorge verandas: depth into the wall, clear height
DIAG_H = 8.0                         # clear height over the stair diagonals
SLOPE_DEG = 24.0                     # main flights (rule 7.1: 21-24 deg keeps the boom on descent)
RISER = 0.156                        # 18 risers = 2.81 m per flight at most
FLIGHT_RISE = 18 * RISER
LANDING = 4.0
WALK, RUN = 1.3, 3.4
LIFT_V, LIFT_RAMP, LIFT_BOARD = 10.0, 3.0, 6.0
BAND_W = 30.0                        # outer stair band width (two 12 m flights + walls)
FLAT_BAY = 12.0                      # frontage of one garden flat (duplex)

# palm house
PH = {"x0": -40.0, "x1": 40.0, "z0": -206.0, "z1": 34.0, "y0": 144.0, "spring": 196.0, "crest": 228.0}
# lift piers (wall, z centre, from, to)
PIER_W = 20.0


def _r(*v):
    return tuple(round(float(a), 2) for a in v)


# ---------------------------------------------------------------------------------------------
# the hill profile: levels with their floor bands (inset measured from the L2 plinth edge)
# ---------------------------------------------------------------------------------------------
def profile(top):
    lv = [{"name": "L2", "y": LY["L2"], "main": True, "i0": 0.0, "i1": RING, "o0": 0.0, "o1": O_RING}]
    for a, b, n in GAPS:
        if LY[a] >= LY[top]:
            break
        for k in range(1, n + 1):
            y = LY[a] + (LY[b] - LY[a]) * k / n
            main = k == n
            i0 = lv[-1]["i1"] + BATTER
            o0 = lv[-1]["o1"] + BATTER
            name = b if main else "%s+%d" % (a, round(y - LY[a]))
            lv.append({"name": name, "y": round(y, 2), "main": main, "i0": i0, "i1": i0 + (PROM if main else LEDGE),
                       "o0": o0, "o1": o0 + (O_PROM if main else O_LEDGE)})
    lv[-1]["i1"] = None          # the summit: the whole top
    lv[-1]["o1"] = None
    lv[-1]["summit"] = True
    return lv


PROF = {"W": profile("L7"), "E": profile("L6")}


def hill_rect(h, i, o=None):
    """inset i on the south and north sides, o on the outer side; the gorge side stays at +-GX"""
    o = i if o is None else o
    if h == "W":
        return (-HX + o, -GX, -HZ + i, HZ - i)
    return (GX, HX - o, -HZ + i, HZ - i)


def lrect(h, l, top=True):
    """the hill rect at a level's floor edge (top=True) or at the foot of the next riser"""
    return hill_rect(h, l["i0"], l["o0"]) if top else hill_rect(h, l["i1"], l["o1"])


def ring_rects(h, l):
    """the U-shaped floor band of level l: S strip, outer strip, N strip"""
    i0, i1, o0, o1 = l["i0"], l["i1"], l["o0"], l["o1"]
    if h == "W":
        xo0, xo1 = -HX + o0, -HX + o1
        return [(xo0, -GX, HZ - i1, HZ - i0), (xo0, xo1, -(HZ - i1), HZ - i1), (xo0, -GX, -(HZ - i0), -(HZ - i1))]
    xo1, xo0 = HX - o0, HX - o1
    return [(GX, xo1, HZ - i1, HZ - i0), (xo0, xo1, -(HZ - i1), HZ - i1), (GX, xo1, -(HZ - i0), -(HZ - i1))]


def hill_top_at_gorge(z):
    """height of the hill solid at the gorge edge (same for both hills up to L6), piecewise linear in z"""
    return _profile_line("W")(abs(z))


def _profile_line(h):
    """y(t) along the S face cut at the gorge, t = |z|: vertices from the summit out to the plinth foot"""
    lv = PROF[h]
    pts = []
    for j in range(len(lv) - 1, -1, -1):
        l = lv[j]
        zt = HZ - l["i0"]
        if l.get("summit"):
            pts.append((0.0, l["y"]))
            pts.append((zt, l["y"]))
        else:
            pts.append((HZ - l["i1"], l["y"]))       # riser top of the level above lands... (foot of next riser)
            pts.append((zt, l["y"]))
    pts.append((HZ + PLINTH_OUT, PLINTH_Y0))
    # pts run from t=0 (summit) outward; between consecutive levels the riser is the battered segment
    pts.sort(key=lambda p: p[0])

    def f(t):
        if t <= pts[0][0]:
            return pts[0][1]
        for (t0, y0), (t1, y1) in zip(pts, pts[1:]):
            if t0 <= t <= t1:
                if t1 - t0 < 1e-9:
                    return max(y0, y1)
                return y0 + (y1 - y0) * (t - t0) / (t1 - t0)
        return PLINTH_Y0
    f.pts = pts
    return f


def gorge_profile(h):
    """(z, y) outline of a hill's section in the gorge plane, south to north, for walls and drawings"""
    f = _profile_line(h)
    ts = [p[0] for p in f.pts]
    out = [(t, f(t)) for t in sorted(ts, reverse=True)]           # south half, z from far south to 0
    out = out + [(-t, f(t)) for t in sorted(ts) if t > 0]
    return out


# ---------------------------------------------------------------------------------------------
# flights
# ---------------------------------------------------------------------------------------------
def flights_for(rise):
    n = max(1, int(math.ceil(rise / FLIGHT_RISE - 1e-9)))
    r = rise / n
    risers = int(math.ceil(r / 0.17 - 1e-9))
    risers = max(risers, int(round(r / RISER)))
    run = r / math.tan(math.radians(SLOPE_DEG))
    return n, r, risers, run


def path_len(rise, n=None):
    """walked length of a flight group: slopes plus the landings between flights"""
    n0, r, _, run = flights_for(rise)
    n = n or n0
    return n * math.hypot(r, run) + max(0, n - 1) * LANDING


# ---------------------------------------------------------------------------------------------
# MODEL
# ---------------------------------------------------------------------------------------------
def build_model():
    M = {
        "name": "THE CLEFT",
        "key": "cleft",
        "site": {"option": "A", "world_centre": (SITE_X, SITE_D), "front": "south",
                 "local_to_world": "x_w = x + 150, d_w = 820 - z",
                 "extent_world": {"x": (SITE_X - HX, SITE_X + HX), "d": (SITE_D - HZ, SITE_D + HZ)},
                 "grid_north_edge_z": SITE_D - 465.0,
                 "note": "head of the E|F canyon: the gorge continues the canyon (world x 150) into the hill"},
        "footprint": {"L2": (-HX, HX, -HZ, HZ), "plinth_foot": (-HX - PLINTH_OUT, HX + PLINTH_OUT,
                                                               -HZ - PLINTH_OUT, HZ + PLINTH_OUT, PLINTH_Y0),
                      "gorge": (-GX, GX, -HZ - PLINTH_OUT, HZ + PLINTH_OUT)},
        "layers": dict(LY),
        "profile": {h: [dict(l) for l in PROF[h]] for h in PROF},
        "tiers": [], "floors": [], "ledges": [], "stairs": [], "lifts": [], "bridges": [], "joins": [],
        "recesses": [], "shops": [], "homes": [], "gardens": [], "signs": [], "landmarks": [],
        "berths": [], "cameras": {},
    }
    T, F = M["tiers"], M["floors"]

    # ---- solids ------------------------------------------------------------------------------
    for h, hn in (("W", "WEST HILL"), ("E", "EAST HILL")):
        lv = PROF[h]
        bot = hill_rect(h, -PLINTH_OUT)
        T.append({"id": h + "_plinth", "kind": "plinth", "hill": h, "bottom": _r(*bot), "top": _r(*hill_rect(h, 0)),
                  "y0": PLINTH_Y0, "y1": LY["L2"], "use": "service, parking, plant (into the haze)"})
        for j in range(1, len(lv)):
            a, b = lv[j - 1], lv[j]
            T.append({"id": "%s_%s" % (h, b["name"]), "kind": "main" if b["main"] else "ledge", "hill": h,
                      "bottom": _r(*lrect(h, a, False)), "top": _r(*lrect(h, b)),
                      "y0": a["y"], "y1": b["y"],
                      "use": ("garden flats, " if not b["main"] else "") + "%s %s riser" % (hn, b["name"])})

    # gate (the Temple Gate lintel), lift house, east club
    gate = {"id": "GATE", "kind": "temple", "bottom": (-42.0, 60.0, -23.0, 23.0), "top": (-42.0, 60.0, -23.0, 23.0),
            "y0": LY["L6"], "y1": LY["L7"] + 1.4,
            "use": "THE TEMPLE GATE: gate hall at L6 (public passage + observatory club foyer), club floors, "
                   "roof garden at L7 behind a 1.4 m solid parapet"}
    T.append(gate)
    T.append({"id": "E_LIFTHOUSE", "kind": "pylon", "bottom": (GX, GX + 12.0, -55.0, -35.0), "top": (GX, GX + 12.0, -55.0, -35.0),
              "y0": LY["L6"], "y1": LY["L6"] + 12.0, "use": "head of lift LE-B, flat roof, 12 m (under the gate)"})
    T.append({"id": "E_CLUB", "kind": "pavilion", "bottom": (96.0, 160.0, -44.0, 8.0), "top": (96.0, 160.0, -44.0, 8.0),
              "y0": LY["L6"], "y1": LY["L6"] + 10.0, "use": "THE EAST CLUB: low glass-fronted pavilion, flat roof"})

    # ---- public floors: outer promenades -----------------------------------------------------
    uses = {"L2": ("lower ring", "service yards on the outer ends, a lantern market at the mouths"),
            "L3": ("market terrace", "everyday shops in clusters, garden runs"),
            "L4": ("step-garden promenade", "the reference's promenade: cafes, everyday shops, uplit beds"),
            "L5": ("garden promenade", "corner shops, tea house, clinic, school, homes"),
            "L6": ("upper terrace", "residents' lawns and pergolas"),
            "L7": ("summit", "fan-palm lawn")}
    for h in ("W", "E"):
        for l in PROF[h]:
            if not l["main"]:
                continue
            fid = "%s_%s" % (h, l["name"])
            if l.get("summit"):
                rects = [lrect(h, l)]
                kind, use = "summit", ("WEST SUMMIT: fan-palm lawn, pergola, the gate roof's west end" if h == "W"
                                       else "EAST SUMMIT: lawns, the East Club, a speeder pad, the lift house")
                depth = None
            else:
                rects = ring_rects(h, l)
                kind, use = "promenade", uses[l["name"]][0] + ": " + uses[l["name"]][1]
                depth = l["i1"] - l["i0"]
            F.append({"id": fid, "y": l["y"], "rects": [_r(*r) for r in rects], "use": use, "kind": kind,
                      "depth": depth, "hill": h, "public": True})
    # ledges: residential galleries (not public promenades)
    for h in ("W", "E"):
        for l in PROF[h]:
            if l["main"]:
                continue
            rects = ring_rects(h, l)
            M["ledges"].append({"id": "%s_%s" % (h, l["name"]), "y": l["y"], "rects": [_r(*r) for r in rects],
                                "depth": LEDGE, "use": "garden-flat gallery with a 1.5 m private planter on the edge"})

    # ---- gorge verandas (recessed under the wall above) --------------------------------------
    def wall_rect(side, z0, z1, d=VER_D):
        return (-GX - d, -GX, z0, z1) if side == "W" else (GX, GX + d, z0, z1)

    def ver(fid, side, y, z0, z1, use, extra=()):
        F.append({"id": fid, "y": y, "rects": [_r(*wall_rect(side, z0, z1))] + [_r(*e) for e in extra],
                  "use": use, "kind": "veranda", "depth": VER_D, "wall": side, "public": True,
                  "clear_h": VER_H})

    # lift balconies: 6 m deep, 20 m long, in front of the pier face (rule 8: >= 5.5 m)
    def balcony(side, zc):
        return (-GX, -GX + 6.0, zc - 10, zc + 10) if side == "W" else (GX - 6.0, GX, zc - 10, zc + 10)

    LIFTS = [  # id, wall, z, from floor, to floor
        ("LW-A", "W", 52.0, "GW2S", "GW4"),
        ("LE-A", "E", 52.0, "GE3S", "GE4"),
        ("LW-B", "W", -40.0, "GW4", "GW6"),
        ("LE-B", "E", -45.0, "GE5", "E_L6"),
    ]
    bal = {}
    for lid, side, zc, fa, fb in LIFTS:
        bal.setdefault(fa, []).append(balcony(side, zc))
        bal.setdefault(fb, []).append(balcony(side, zc))

    def inner(h, name):
        return HZ - [l for l in PROF[h] if l["name"] == name][0]["i1"]
    e2, e3, e4, e5, e6 = inner("W", "L2"), inner("W", "L3"), inner("W", "L4"), inner("W", "L5"), inner("W", "L6")
    ver("GW2S", "W", LY["L2"], 34.0, e2, "LOWER MARKET SOUTH: lantern-lit stalls under the wall", bal.get("GW2S", ()))
    ver("GE2S", "E", LY["L2"], 34.0, e2, "LOWER MARKET SOUTH (east side): stalls, a noodle bar, cobbler", bal.get("GE2S", ()))
    ver("GW2N", "W", LY["L2"], -e2, -150.0, "LOWER MARKET NORTH: stalls, a bicycle and speeder workshop")
    ver("GE2N", "E", LY["L2"], -e2, -150.0, "LOWER MARKET NORTH (east): stalls, ironmonger")
    ver("GW3S", "W", LY["L3"], 34.0, e3, "south mouth arcade at L3: grocer, cafe, the palm house's south door", bal.get("GW3S", ()))
    ver("GE3S", "E", LY["L3"], 34.0, e3, "south mouth arcade at L3: baker, chemist, cafe", bal.get("GE3S", ()))
    ver("GW4", "W", LY["L4"], -e4, e4, "THE GORGE PROMENADE (west wall): boutiques and cafes", bal.get("GW4", ()))
    ver("GE4", "E", LY["L4"], -e4, e4, "THE GORGE PROMENADE (east wall): boutiques, cafes, the little cinema", bal.get("GE4", ()))
    ver("GW5", "W", LY["L5"], -e5, e5, "gorge veranda L5 (west): gorge flats' street, a few shops, speeder bay", bal.get("GW5", ()))
    ver("GE5", "E", LY["L5"], -e5, e5, "gorge veranda L5 (east): gorge flats' street, florist, speeder bay", bal.get("GE5", ()))
    ver("GW6", "W", LY["L6"], -e6, e6, "gorge veranda L6 (west): the gate's west door, wine bar, homes", bal.get("GW6", ()))
    # the East Hill's summit carries the LE-B top balcony
    for f in F:
        if f["id"] == "E_L6":
            f["rects"] += [_r(*b) for b in bal.get("E_L6", ())]

    # palm house floor (and its north and south terraces outside the glass)
    F.append({"id": "PH", "y": PH["y0"], "rects": [_r(-GX, GX, PH["z0"], PH["z1"])], "kind": "hall", "depth": 80.0,
              "use": "THE PALM MARKET: twin glass vaults; 40 shopfronts in the wall arcades, flower market, "
                     "three cafes under 25-30 m palms, the basin court", "public": True})
    F.append({"id": "PHS", "y": PH["y0"], "rects": [_r(-GX, GX, PH["z1"], 42.0)], "kind": "terrace", "depth": 8.0,
              "use": "south gable terrace: the palm house's south doors, kiosk, benches", "public": True})

    # ---- bridges -----------------------------------------------------------------------------
    s_l4 = HZ - [l for l in PROF["E"] if l["name"] == "L4"][0]["i0"]
    s_l4i = HZ - [l for l in PROF["E"] if l["name"] == "L4"][0]["i1"]
    s_l5 = HZ - [l for l in PROF["E"] if l["name"] == "L5"][0]["i0"]
    s_l5i = HZ - [l for l in PROF["E"] if l["name"] == "L5"][0]["i1"]
    s_l6 = HZ - [l for l in PROF["W"] if l["name"] == "L6"][0]["i0"]
    s_l6i = HZ - [l for l in PROF["W"] if l["name"] == "L6"][0]["i1"]
    s_l3 = HZ - [l for l in PROF["W"] if l["name"] == "L3"][0]["i0"]
    s_l3i = HZ - [l for l in PROF["W"] if l["name"] == "L3"][0]["i1"]

    def bridge(bid, y, z0, z1, use, name=None, x0=-GX, x1=GX, parapet="solid 1.2 m, planter troughs on both"):
        F.append({"id": bid, "y": y, "rects": [_r(x0, x1, z0, z1)], "kind": "bridge", "depth": min(abs(z1 - z0), abs(x1 - x0)),
                  "use": use, "public": True})
        M["bridges"].append({"id": bid, "name": name or bid, "y": y, "x0": x0, "x1": x1, "z0": _r(z0)[0],
                             "z1": _r(z1)[0], "width": round(min(abs(z1 - z0), abs(x1 - x0)), 1),
                             "span": round(max(abs(z1 - z0), abs(x1 - x0)), 1),
                             "slab": 3.0, "parapet": parapet, "railed": "both sides, joined to the veranda / promenade rails",
                             "use": use})

    bridge("B3N", LY["L3"], -s_l3, PH["z0"], "north gable terrace across the gorge at L3: the palm house's north doors",
           "NORTH GABLE TERRACE")
    bridge("B4S", LY["L4"], s_l4i, s_l4, "the L4 south promenade carried across the gorge mouth; the city bridge lands on it",
           "SOUTH GATE BRIDGE")
    bridge("B4M", LY["L4"], -12.0, 12.0, "THE BRIDGE CAFE: tables, umbrellas, the glass vaults 16 m below", "BRIDGE CAFE")
    bridge("B4N", LY["L4"], -s_l4, -s_l4i, "the L4 north promenade carried across the gorge", "NORTH BRIDGE")
    bridge("B5S", LY["L5"], s_l5i, s_l5, "the L5 south promenade across the gorge: the view down the gorge", "GORGE BRIDGE SOUTH")
    bridge("B5N", LY["L5"], -s_l5, -s_l5i, "the L5 north promenade across the gorge", "GORGE BRIDGE NORTH")
    bridge("B6S", LY["L6"], 23.0, 39.0, "THE DOOR GALLERY: along the gate's south face, under the lit door", "DOOR GALLERY")
    bridge("B6N", LY["L6"], -s_l6, -s_l6i, "the L6 north terrace across the gorge", "NORTH TERRACE BRIDGE")
    zc_grid = SITE_D - 465.0
    bridge("CB", LY["L4"], s_l4, zc_grid, "the city bridge from E1 (row 1) to the south mouth", "CITY BRIDGE",
           x0=-36.0, x1=-12.0, parapet="solid 1.2 m")
    # temple gate floors
    F.append({"id": "GATE_HALL", "y": LY["L6"], "rects": [(-GX, 60.0, -23.0, 23.0)], "kind": "hall", "depth": 46.0,
              "use": "THE GATE HALL: public passage across the gorge inside the lintel, the club foyer, the gate stair",
              "public": True})
    F.append({"id": "GATE_ROOF", "y": LY["L7"], "rects": [(-GX, 60.0, -23.0, 23.0)], "kind": "summit", "depth": 46.0,
              "use": "THE GATE ROOF: roof garden over the gorge, telescopes on the north edge, continuous with the west summit",
              "public": True})
    # the halt
    hz0, hz1 = 72.0, 144.0
    F.append({"id": "HALT", "y": LY["L4"] + 18.0,
              "rects": [(-16.0, -4.0, hz0, hz1), (4.0, 16.0, hz0, hz1), (-GX, -16.0, 126.0, hz1), (16.0, GX, 126.0, hz1)],
              "kind": "halt", "depth": 12.0, "public": True,
              "use": "NORTH HILL HALT: two 12 m side platforms either side of the track, cross decks to the stair halls "
                     "in both walls, station clock"})
    M["rail"] = {"line": "high line (Line 2, KREUZUNG - COURIER BRIDGE - NORTH HILL)", "y": LY["L4"] + 18.0,
                 "polyline": [(0.0, LY["L4"] + 18.0, 900.0), (0.0, LY["L4"] + 18.0, zc_grid), (0.0, LY["L4"] + 18.0, hz0)],
                 "width": 10.0, "halt": {"id": "HALT", "z0": hz0, "z1": hz1, "x": (-16.0, 16.0), "platform_len": hz1 - hz0},
                 "end": "buffer stop at z 72, facing the palm house's south gable",
                 "piers": [(0.0, z) for z in (200.0, 250.0, 300.0, 350.0, 400.0, 460.0, 520.0)],
                 "draw_to": 420.0,
                 "low_line": "optional L2 halt in the south mouth (z 150-250 between GW2S and GE2S), not modelled"}

    # ---- joins (floor to floor at the same level) --------------------------------------------
    J = M["joins"]

    def join(a, b, p):
        J.append({"a": a, "b": b, "at": _r(*p)})
    e2, e3, e4, e5, e6 = inner("W", "L2"), inner("W", "L3"), inner("W", "L4"), inner("W", "L5"), inner("W", "L6")
    for h, s in (("W", -1), ("E", 1)):
        g = "G" + h
        xv = s * (GX + VER_D / 2)
        join(h + "_L2", g + "2S", (xv, e2))
        join(h + "_L2", g + "2N", (xv, -e2))
        join(h + "_L3", g + "3S", (xv, e3))
        join(h + "_L3", "B3N", (s * GX, -(s_l3 + s_l3i) / 2))
        join(g + "3S", "PHS", (s * GX, 38.0))
        join(h + "_L4", g + "4", (xv, e4))
        join(h + "_L4", g + "4", (xv, -e4))
        join(h + "_L4", "B4S", (s * GX, (s_l4 + s_l4i) / 2))
        join(h + "_L4", "B4N", (s * GX, -(s_l4 + s_l4i) / 2))
        join(g + "4", "B4M", (s * GX, 0.0))
        join(h + "_L5", g + "5", (xv, e5))
        join(h + "_L5", g + "5", (xv, -e5))
        join(h + "_L5", "B5S", (s * GX, (s_l5 + s_l5i) / 2))
        join(h + "_L5", "B5N", (s * GX, -(s_l5 + s_l5i) / 2))
        join(h + "_L6", "B6N", (s * GX, -(s_l6 + s_l6i) / 2))
    join("W_L6", "GW6", (-GX - VER_D / 2, e6))
    join("W_L6", "GW6", (-GX - VER_D / 2, -e6))
    join("GW6", "B6S", (-GX, 31.0))
    join("E_L6", "B6S", (GX, 31.0))
    join("GW6", "GATE_HALL", (-GX, 0.0))
    join("E_L6", "GATE_HALL", (60.0, 0.0))
    join("B6S", "GATE_HALL", (0.0, 23.0))
    join("W_L7", "GATE_ROOF", (-GX, 0.0))
    join("PH", "PHS", (0.0, PH["z1"]))
    join("PH", "B3N", (0.0, PH["z0"]))
    join("CB", "B4S", (-24.0, s_l4))

    # ---- stairs ------------------------------------------------------------------------------
    S = M["stairs"]

    def stair(sid, kind, fa, fb, pa, pb, rise, where, width, n=None, horiz=None, note=""):
        n0, r, risers, run = flights_for(rise)
        n = n or n0
        S.append({"id": sid, "kind": kind, "from": fa, "to": fb, "pa": _r(*pa), "pb": _r(*pb), "where": where,
                  "width": width, "rise": round(rise, 2), "flights": n, "rise_per_flight": round(rise / n, 3),
                  "risers_per_flight": int(math.ceil((rise / n) / RISER - 1e-6)),
                  "slope_deg": round(math.degrees(math.atan((rise / n) / run)), 2), "run_per_flight": round(run, 2),
                  "landing": LANDING, "walk_len": round(path_len(rise, n), 1),
                  "horizontal": round(horiz if horiz is not None else n * run + (n - 1) * LANDING, 1), "note": note})

    # outer stair bands: recessed scissor flights, one landing onto every ledge they pass
    bands = []
    for h, s in (("W", -1), ("E", 1)):
        for xb in (100.0, 240.0):
            bands.append((h, "S", s * xb))
            bands.append((h, "N", s * xb))
        for zb in (0.0, 150.0, -150.0):
            bands.append((h, "O", zb))
    for h, face, c in bands:
        lv = PROF[h]
        mains = [l for l in lv if l["main"]]
        for a, b in zip(mains, mains[1:]):
            # the band must lie inside both floors (half band width + 6 m margin)
            ok = True
            for l in (a, b):
                ext = (HX - l["o0"]) if face in "SN" else (HZ - (l["i1"] if l["i1"] is not None else l["i0"]))
                if l.get("summit"):
                    ext = (HX - l["o0"]) if face in "SN" else (HZ - l["i0"])
                if abs(c) + BAND_W / 2 + 6.0 > ext or (face in "SN" and abs(c) - BAND_W / 2 < GX + 6.0):
                    ok = False
            if not ok:
                continue
            steps = [l for l in lv if a["y"] < l["y"] <= b["y"]]
            nfl, prev = 0, a["y"]
            for l in steps:
                nfl += flights_for(l["y"] - prev)[0]
                prev = l["y"]
            rise = b["y"] - a["y"]
            if face == "S":
                pa, pb = (c, a["y"], HZ - (a["i0"] + a["i1"]) / 2), (c, b["y"], HZ - (b["i0"] + (b["i1"] or b["i0"])) / 2)
            elif face == "N":
                pa, pb = (c, a["y"], -(HZ - (a["i0"] + a["i1"]) / 2)), (c, b["y"], -(HZ - (b["i0"] + (b["i1"] or b["i0"])) / 2))
            else:
                xo = lambda l: (HX - (l["o0"] + (l["o1"] or l["o0"] + 2 * O_PROM)) / 2)
                pa, pb = (s * xo(a) if False else (-1 if h == "W" else 1) * xo(a), a["y"], c), \
                         ((-1 if h == "W" else 1) * xo(b), b["y"], c)
            stair("SB-%s%s%+d-%s" % (h, face, int(c), b["name"]), "stair band (scissor, recessed)",
                  "%s_%s" % (h, a["name"]), "%s_%s" % (h, b["name"]), pa, pb, rise,
                  "%s hill, %s face at %s %d" % ({"W": "west", "E": "east"}[h],
                                                 {"S": "south", "N": "north", "O": "outer"}[face],
                                                 "x" if face in "SN" else "z", c),
                  12.0, n=nfl, horiz=abs(pb[2] - pa[2]) if face in "SN" else abs(pb[0] - pa[0]),
                  note="%d m band, two 12 m flights scissor in a 15 m deep recess; landing on each of %d ledges"
                       % (BAND_W, len(steps) - 1))
            S[-1]["band"] = (h, face, c)
    # gorge diagonals: one straight run of flights along each wall, recessed, L4 -> L5
    d_rise = LY["L5"] - LY["L4"]
    nd, rd, _, rund = flights_for(d_rise)
    d_len = nd * rund + (nd - 1) * LANDING
    M["diagonals"] = []
    for sid, side, z_foot, z_dir, fa, fb in (("DIAG-E", "E", 141.0, -1, "GE4", "E_L5"),
                                             ("DIAG-W", "W", -141.0, 1, "GW4", "W_L5")):
        s = -1 if side == "W" else 1
        z_head = z_foot + z_dir * d_len
        xv = s * (GX + 6.0)
        stair(sid, "gorge diagonal (straight flights along the wall, recessed)", fa, fb, (xv, LY["L4"], z_foot),
              (xv, LY["L5"], z_head), d_rise, "%s gorge wall, z %d -> %d" % ({"W": "west", "E": "east"}[side], z_foot, z_head),
              12.0, horiz=d_len, note="passes the gorge flats' gallery at L4+36 and runs behind two lift piers")
        M["diagonals"].append({"id": sid, "wall": side, "z_foot": z_foot, "z_head": round(z_head, 1),
                               "y_foot": LY["L4"], "y_head": LY["L5"], "depth": 14.0, "clear": DIAG_H})
    # halt stairs (scissor, in stair halls in both walls) and the gate stair
    for side, s in (("W", -1), ("E", 1)):
        stair("HS-" + side, "stair hall (scissor, in the wall)", "G%s4" % side, "HALT", (s * (GX + 7), LY["L4"], 135.0),
              (s * 28.0, LY["L4"] + 18.0, 135.0), 18.0, "%s wall, z 126-144" % ({"W": "west", "E": "east"}[side]), 8.0,
              horiz=14.0, note="the halt's flights down to the gorge promenade")
    stair("GS", "stair hall (scissor, inside the gate)", "GATE_HALL", "GATE_ROOF", (40.0, LY["L6"], 0.0),
          (40.0, LY["L7"], 0.0), LY["L7"] - LY["L6"], "inside the gate's east bay", 6.0, horiz=16.0,
          note="also the residents' way up from the East Hill to the roof garden")

    # ---- lifts -------------------------------------------------------------------------------
    fy = {f["id"]: f["y"] for f in F}
    for lid, side, zc, fa, fb in LIFTS:
        s = -1 if side == "W" else 1
        ya, yb = fy[fa], fy[fb]
        dist = yb - ya
        t = dist / LIFT_V + LIFT_RAMP if dist >= LIFT_V * LIFT_RAMP else LIFT_RAMP * 2
        M["lifts"].append({"id": lid, "at": (s * GX, round(zc, 1)), "normal": (-s * 1.0, 0.0),
                           "slot": (3.4, 2.8), "cab": (2.6, 3.1, 2.3), "bottom": ya - 6.0, "top": yb + 8.5,
                           "face": "%s gorge wall, a plain pier %d m wide (z %d..%d), verandas pass behind it"
                                   % ({"W": "west", "E": "east"}[side], PIER_W, zc - 10, zc + 10),
                           "stops": [{"floor": fa, "y": ya, "stand": (s * (GX - 1.6), zc)},
                                     {"floor": fb, "y": yb, "stand": (s * (GX - 1.6), zc)}],
                           "travel_s": round(t, 1), "ramp": LIFT_RAMP, "speed": LIFT_V,
                           "camera": {"out": 26.0, "side": 9.0 if lid != "LE-A" else -9.0, "rise": 0.8, "lag": 0.8},
                           "air": "the gorge, 80 m wide"})

    # ---- recesses on the gorge walls (for the massing and the drawings) ----------------------
    R = M["recesses"]
    piers = {"W": [], "E": []}
    for L in M["lifts"]:
        side = "W" if L["at"][0] < 0 else "E"
        piers[side].append((L["at"][1] - PIER_W / 2, L["at"][1] + PIER_W / 2, L["bottom"], L["top"]))

    def rec(side, kind, z0, z1, y0, y1, depth=VER_D, slope=None, fid=None):
        """split a recess round the lift piers it crosses; slope: (z_a, y_a, z_b, y_b) for diagonals"""
        def ylo(z):
            if slope is None:
                return y0
            za, ya, zb, yb = slope
            return ya + (yb - ya) * (z - za) / (zb - za)
        cuts = [(z0, z1)]
        for pz0, pz1, pb, pt in piers[side]:
            nxt = []
            for a, b in cuts:
                if pz1 <= a or pz0 >= b:
                    nxt.append((a, b))
                    continue
                zm = (max(a, pz0) + min(b, pz1)) / 2
                yl = ylo(zm)
                if yl + (y1 - y0) < pb or yl > pt:      # the pier does not reach this recess
                    nxt.append((a, b))
                    continue
                if a < pz0:
                    nxt.append((a, pz0))
                if b > pz1:
                    nxt.append((pz1, b))
            cuts = nxt
        for a, b in cuts:
            if b - a < 2.0:
                continue
            R.append({"wall": side, "kind": kind, "z0": round(a, 2), "z1": round(b, 2),
                      "y0a": round(ylo(a), 2), "y0b": round(ylo(b), 2), "h": round(y1 - y0, 2), "depth": depth,
                      "floor": fid})

    for f in F:
        if f.get("kind") == "veranda":
            r0 = f["rects"][0]
            rec(f["wall"], "veranda", r0[2], r0[3], f["y"], f["y"] + VER_H, fid=f["id"])
    for side in ("W", "E"):
        rec(side, "arcade", PH["z0"], PH["z1"], PH["y0"], PH["y0"] + 12.0, depth=8.0, fid="PH")
        rec(side, "stairhall", 126.0, 144.0, LY["L4"], LY["L4"] + 18.0 + VER_H, depth=VER_D)
    for d in M["diagonals"]:
        za, zb = sorted((d["z_foot"], d["z_head"]))
        sl = (d["z_foot"], d["y_foot"], d["z_head"], d["y_head"])
        rec(d["wall"], "diagonal", za, zb, 0.0, DIAG_H, depth=14.0, slope=sl, fid=d["id"])

    # ---- berths ------------------------------------------------------------------------------
    M["berths"] = [
        {"id": "BAY-W5", "floor": "GW5", "rect": (-GX - 16.0, -GX, -100.0, -76.0), "y": LY["L5"],
         "entry": "from the open north mouth at about y 322, over B5N"},
        {"id": "BAY-E5", "floor": "GE5", "rect": (GX, GX + 16.0, 64.0, 88.0), "y": LY["L5"],
         "entry": "from the north mouth along the gorge at y 322, under the gate"},
        {"id": "PAD-E6", "floor": "E_L6", "rect": (140.0, 170.0, 40.0, 64.0), "y": LY["L6"],
         "entry": "open sky, the east summit"},
    ]
    for b in M["berths"][:2]:
        rec("W" if b["rect"][0] < 0 else "E", "berth", b["rect"][2], b["rect"][3], b["y"], b["y"] + 14.0, depth=16.0)

    # ---- palm house, temple ------------------------------------------------------------------
    M["palm_house"] = {
        "x0": PH["x0"] + 1, "x1": PH["x1"] - 1, "z0": PH["z0"], "z1": PH["z1"], "y0": PH["y0"],
        "wall_height": PH["spring"] - PH["y0"], "spring_y": PH["spring"], "crest_y": PH["crest"],
        "vaults": [{"xc": -20.0, "half_width": 19.0, "rise": PH["crest"] - PH["spring"]},
                   {"xc": 20.0, "half_width": 19.0, "rise": PH["crest"] - PH["spring"]}],
        "profile": "semi-elliptic barrel (half width 19, rise 32) on the gorge walls and a central spine of "
                   "cast-iron columns at x 0 (52 m, paired, every 8 m)",
        "axis": "north-south (along the gorge)", "length": PH["z1"] - PH["z0"], "bay": 8.0,
        "bays": int((PH["z1"] - PH["z0"]) / 8.0), "ribs_drawn": "every second rib (16 m), few thin bars",
        "gables": "south at z 34 (faces the halt and the city), north at z -206; glazed, 84 m tall",
        "inside": "beds at 0-8 m: fern banks, 25-30 m palms (Washingtonia, royal, date) in 14 beds, the flower "
                  "market on the spine, the basin court (40 x 20 m) under the B4M bridge, three cafes, lit paths; "
                  "40 shopfronts in the wall arcades (8 m deep, 12 m tall) along both aisles",
        "walk": "in by the south gable terrace (PHS, from GW3S / GE3S and lifts LE-A) or the north gable terrace "
                "(B3N), 240 m along either aisle or the central flower walk",
        "glass": "panes in overlays, invisible layer-8 shell for the camera and the speeder",
    }
    M["temple"] = {
        "id": "GATE", "name": "THE TEMPLE GATE", "x0": -42.0, "x1": 60.0, "z0": -23.0, "z1": 23.0,
        "y0": LY["L6"], "roof": LY["L7"], "parapet_top": LY["L7"] + 1.4,
        "bears_on": "west end engaged in the West Hill (which stands at L7 for |z| <= 23); east end 20 m on the "
                    "East Hill's L6 summit",
        "door": {"face": "south (z 23)", "x": (-3.0, 3.0), "y": (LY["L6"], LY["L6"] + 20.0), "lit": True},
        "relief": {"face": "south", "x": (-10.0, 10.0), "y": (LY["L6"] + 25.0, LY["L6"] + 49.0),
                   "motif": "one stepped fret (xicalcoliuhqui) panel over the door"},
        "sign": "THE GARDENS on the south face, one line above the relief",
        "use": "gate hall (L6), observatory club (L6+12 .. L6+56), roof garden (L7)",
    }

    # ---- shops -------------------------------------------------------------------------------
    BOUT = ["tailor", "bookshop", "cafe", "hatter", "florist", "jeweller", "records", "stationer", "cafe", "shoes",
            "watchmaker", "gallery", "perfumery", "chocolatier", "cafe", "photographer", "gloves", "wine"]
    MARKET = ["florist", "fruiterer", "baker", "cafe", "cheese", "tea merchant", "seeds and plants", "delicatessen",
              "fishmonger", "flower stall", "cafe", "confectioner", "spice merchant", "butcher"]
    EVERY = ["baker", "grocer", "cafe", "chemist", "newsagent", "hairdresser", "cafe", "laundry", "butcher",
             "post office", "hardware", "cafe", "toy shop", "dry cleaner"]
    LOWER = ["noodle bar", "lantern stall", "cobbler", "cafe", "ironmonger", "key cutter", "radio repair",
             "tobacconist", "flower stall", "cafe"]
    UPPER = ["cafe", "wine", "bookshop", "tea house", "chemist", "florist"]
    sh = M["shops"]

    def shop_run(fid, p0, p1, kinds, bay=11.0, offset=0, special=None):
        L = math.dist(p0, p1)
        n = max(1, int(L // bay))
        names = [kinds[(i + offset) % len(kinds)] for i in range(n)]
        if special:
            for i, k in special.items():
                if i < n:
                    names[i] = k
        sh.append({"floor": fid, "p0": _r(*p0), "p1": _r(*p1), "length": round(L, 1), "count": n, "bay": bay,
                   "kinds": names})

    def wall_runs(side, z0, z1, avoid):
        """shopfront runs at the back of a veranda between the piers / stair halls in `avoid`"""
        cuts = [(z0, z1)]
        for a, b in avoid:
            nxt = []
            for c0, c1 in cuts:
                if b <= c0 or a >= c1:
                    nxt.append((c0, c1))
                    continue
                if c0 < a:
                    nxt.append((c0, a))
                if c1 > b:
                    nxt.append((b, c1))
            cuts = nxt
        return [(a, b) for a, b in cuts if b - a > 8]
    xw = {"W": -(GX + VER_D), "E": GX + VER_D}
    # L4 gorge promenade: piers at the lifts (+-10), halt stair halls, diagonal feet
    for side, off in (("W", 0), ("E", 7)):
        av = [(z - 10, z + 10) for (lid, sd, z, a, b) in LIFTS if sd == side] + [(126.0, 144.0)]
        av += [(-145.0, -135.0)] if side == "W" else [(135.0, 145.0)]
        for i, (a, b) in enumerate(wall_runs(side, -152.0, 152.0, av)):
            spec = {2: "little cinema"} if (side == "E" and i == 1) else None
            shop_run("G%s4" % side, (xw[side], a), (xw[side], b), BOUT, bay=11.0, offset=off + 5 * i, special=spec)
    # palm market arcades (40 shopfronts): both walls, z -206..34
    for side, off in (("W", 0), ("E", 6)):
        shop_run("PH", (xw[side] * 0 + (-GX if side == "W" else GX), PH["z0"] + 6), ((-GX if side == "W" else GX), PH["z1"] - 6),
                 MARKET, bay=11.4, offset=off)
    # south mouth L3 arcades, lower markets
    for side, off in (("W", 0), ("E", 3)):
        shop_run("G%s3S" % side, (xw[side], 70.0), (xw[side], 205.0), EVERY, bay=13.0, offset=off)
        shop_run("G%s2S" % side, (xw[side], 66.0), (xw[side], 250.0), LOWER, bay=9.0, offset=off)
        shop_run("G%s2N" % side, (xw[side], -250.0), (xw[side], -155.0), LOWER, bay=9.0, offset=off + 4)
        shop_run("G%s5" % side, (xw[side], -40.0 if side == "E" else -25.0), (xw[side], 40.0), UPPER, bay=14.0, offset=off)
    shop_run("GW6", (xw["W"], -28.0), (xw["W"], 48.0), ["wine bar", "bookshop", "cafe", "florist", "gallery"], bay=15.0)
    # outer faces: the south face L4 and L3 promenades carry the everyday shops in clusters
    for h, s in (("W", -1), ("E", 1)):
        for lname, kinds, off in (("L4", EVERY, 2), ("L3", EVERY, 6), ("L5", UPPER, 1)):
            l = [q for q in PROF[h] if q["name"] == lname][0]
            zb = HZ - l["i1"]
            xa, xb2 = s * (GX + 14.0), s * (HX - l["o1"] - 4.0)
            # clusters of 3-4 fronts with garden runs between, skipping the stair bands
            xs = sorted([xa, xb2])
            x = xs[0]
            k = 0
            while x + 44 < xs[1]:
                if all(abs(abs(x + 22) - b) > 30 for b in (100.0, 240.0)):
                    shop_run("%s_%s" % (h, lname), (x, zb), (x + 44, zb), kinds, bay=11.0, offset=off + 4 * k)
                    k += 1
                x += 74
    shop_run("B4M", (-30.0, 0.0), (30.0, 0.0), ["bridge cafe"], bay=60.0)
    shop_run("HALT", (-16.0, 100.0), (-16.0, 122.0), ["newsstand", "flower kiosk"], bay=11.0)
    shop_run("E_L6", (96.0, -44.0), (160.0, -44.0), ["club"], bay=64.0)
    shop_run("W_L5", (-GX - 30, HZ - 155), (-GX - 52, HZ - 155), ["clinic", "school"], bay=11.0)

    # ---- homes -------------------------------------------------------------------------------
    H = M["homes"]
    band_cut = {}
    for st in S:
        if st["kind"].startswith("stair band"):
            band_cut[st["from"][0]] = band_cut.get(st["from"][0], 0) + 1
    for lg in M["ledges"]:
        h = lg["id"][0]
        lq = [l for l in PROF[h] if "%s_%s" % (h, l["name"]) == lg["id"]][0]
        i1, o1 = lq["i1"], lq["o1"]
        frontage = 2 * ((HX - o1) - GX) + 2 * (HZ - i1)
        nb = sum(1 for st in S if st["kind"].startswith("stair band") and st["from"][0] == h
                 and st["pa"][1] < lg["y"] < st["pb"][1])
        frontage -= nb * BAND_W
        H.append({"where": lg["id"] + " gallery", "y": lg["y"], "frontage_m": round(frontage, 1),
                  "count": int(frontage // FLAT_BAY), "kind": "garden flats (duplex, 12 m front, private planter)"})
    for side in ("W", "E"):
        # four bands of tall loggia duplexes (8 m, 16 m front) in the wall between the verandas
        for y0b, y1b, zr in ((LY["L4"] + VER_H, LY["L4"] + 36.0, e4), (LY["L4"] + 36.0, LY["L5"], e4),
                             (LY["L5"] + VER_H, LY["L5"] + 48.0, e5), (LY["L5"] + 48.0, LY["L6"], 84.0)):
            front = 2 * zr - 2 * PIER_W - 60.0            # less the piers, the diagonal's crossing and the stair halls
            n = int(front // 16.0) * int((y1b - y0b) // 8.0)
            H.append({"where": "%s gorge wall, y %d-%d" % ({"W": "west", "E": "east"}[side], y0b, y1b), "y": y0b,
                      "frontage_m": round(front, 1), "count": n,
                      "kind": "gorge flats: tall loggia duplexes with hanging balconies and vine curtains"})

    # ---- gardens -----------------------------------------------------------------------------
    G = M["gardens"]
    for f in F:
        if not f.get("public"):
            continue
        k = f["kind"]
        if k == "promenade":
            for r in f["rects"]:
                L = max(r[1] - r[0], r[3] - r[2])
                G.append({"floor": f["id"], "kind": "edge planter with palms and ferns, uplights", "rect": r,
                          "area": round(L * 3.0, 1), "palms": int(L // 12.0)})
            if f["y"] in (LY["L4"], LY["L5"]):
                G.append({"floor": f["id"], "kind": "pergola runs over the cafe band (5.5 m clear)",
                          "rect": f["rects"][0], "area": round((f["rects"][0][1] - f["rects"][0][0]) * 4.0 * 0.4, 1),
                          "palms": 0})
        elif k == "veranda":
            r = f["rects"][0]
            L = r[3] - r[2]
            G.append({"floor": f["id"], "kind": "lip planter with vine curtain over the wall below", "rect": r,
                      "area": round(L * 2.0, 1), "palms": int(L // 24.0)})
        elif k == "bridge":
            r = f["rects"][0]
            L = r[1] - r[0]
            G.append({"floor": f["id"], "kind": "planter troughs on both parapets", "rect": r,
                      "area": round(2 * L * 1.5, 1), "palms": 4 if f["id"] in ("B4M", "B5S", "B5N") else 2})
        elif k == "summit":
            r = f["rects"][0]
            A = (r[1] - r[0]) * (r[3] - r[2])
            G.append({"floor": f["id"], "kind": "fan-palm lawn, grove, pergola, basin", "rect": r,
                      "area": round(A * 0.6, 1), "palms": int(A * 0.6 // 120.0)})
        elif k == "hall" and f["id"] == "PH":
            r = f["rects"][0]
            A = (r[1] - r[0]) * (r[3] - r[2])
            G.append({"floor": "PH", "kind": "palm beds, fern banks, the basin court (40 x 20)", "rect": r,
                      "area": round(A * 0.55, 1), "palms": int(A * 0.55 // 150.0)})
        elif k == "halt":
            G.append({"floor": "HALT", "kind": "platform planters", "rect": f["rects"][0], "area": 2 * 72.0 * 1.5,
                      "palms": 6})
        elif k == "terrace":
            G.append({"floor": f["id"], "kind": "beds either side of the doors", "rect": f["rects"][0],
                      "area": 2 * 20.0 * 3.0, "palms": 4})
        elif k == "hall":
            G.append({"floor": f["id"], "kind": "potted palms in the hall", "rect": f["rects"][0], "area": 60.0,
                      "palms": 6})
    for lg in M["ledges"]:
        h = lg["id"][0]
        L = sum(max(r[1] - r[0], r[3] - r[2]) for r in lg["rects"])
        G.append({"floor": lg["id"], "kind": "private ledge planter (1.5 m) with vines over the riser below",
                  "rect": lg["rects"][0], "area": round(L * 1.5, 1), "palms": int(L // 30.0), "private": True})

    # ---- signs, landmarks, cameras -----------------------------------------------------------
    M["signs"] = [
        {"text": "THE GARDENS", "where": "Temple Gate south face, one line x -45..45, y 474.5", "letter_h": 6.5, "lit": "warm, steady"},
        {"text": "NORTH HILL", "where": "halt canopy fascia, south end, z 144, y 271", "letter_h": 2.6, "lit": "warm"},
        {"text": "PALM MARKET", "where": "south gable transom of the palm house, y 200", "letter_h": 4.0, "lit": "backlit by the glass"},
        {"text": "BRIDGE CAFE", "where": "awning valance on B4M", "letter_h": 0.9, "lit": "no"},
        {"text": "(clock)", "where": "station clock on the halt's south gable, dial 4 m", "letter_h": 4.0, "lit": "dial lit"},
    ]
    M["landmarks"] = [
        {"key": "A", "name": "THE GORGE (from the L5 bridge)", "point": (0.0, LY["L5"], 115.0)},
        {"key": "B", "name": "NORTH HILL HALT (the train in the gorge)", "point": (0.0, LY["L4"] + 18.0, 108.0)},
        {"key": "C", "name": "THE PALM MARKET", "point": (0.0, LY["L3"], -86.0)},
        {"key": "D", "name": "THE BRIDGE CAFE", "point": (0.0, LY["L4"], 0.0)},
        {"key": "E", "name": "THE TEMPLE GATE (door gallery)", "point": (0.0, LY["L6"], 31.0)},
        {"key": "F", "name": "THE GATE ROOF", "point": (0.0, LY["L7"], 0.0)},
        {"key": "G", "name": "THE LONG STAIR (east diagonal)", "point": (GX, 280.0, 10.0)},
        {"key": "H", "name": "THE STEP GARDENS (east L4 promenade)", "point": (200.0, LY["L4"], 162.0)},
        {"key": "I", "name": "THE LOWER MARKET (south mouth, L2)", "point": (0.0, LY["L2"], 180.0)},
        {"key": "J", "name": "THE EAST CLUB", "point": (128.0, LY["L6"], -18.0)},
    ]
    M["cameras"] = {
        "hero": {"pos": (-100.0, 280.0, 920.0), "yaw_deg": 6.0, "f": 1000.0, "v0": 470.0,
                 "note": "vantage balcony on a tower west of the E|F canyon head, ~635 m from the south face, eye "
                         "between L4 and L5; the gorge mouth left of centre with the warm slit, the halt bridge and "
                         "the city bridge in it, the East Hill's south terraces filling the right half, the West "
                         "Hill's west flank on the left, the lintel and the summits against the red sky, the foot in haze; "
                         "near-black slab cropping the left edge"},
        "place": {"pos": (-8.0, 330.0, 188.0), "yaw_deg": 4.0, "f": 1000.0, "v0": 350.0,
                  "note": "from the speeder hovering in the south mouth, 73 m from the centre of the L5 bridge B5S and "
                          "14 m above its deck: B5S across the lower middle, below it the halt with the train, the "
                          "palm house's south gable and vault tops glowing further down, the east wall with verandas, "
                          "vine curtains, the long diagonal and two lift slots on the right, the B4M cafe bridge and "
                          "the north bridges stacked beyond, the slot of red sky at the far north mouth"},
    }
    return M


MODEL = build_model()


# ---------------------------------------------------------------------------------------------
# validation and counts
# ---------------------------------------------------------------------------------------------
def _floor(fid):
    for f in MODEL["floors"]:
        if f["id"] == fid:
            return f
    raise KeyError(fid)


def _in_rect(p, r, tol=0.6):
    return r[0] - tol <= p[0] <= r[1] + tol and r[2] - tol <= p[1] <= r[3] + tol


def _floor_dist_graph(f, pts):
    """shortest walking distances between points on one floor (union of axis rects): nodes are the points
    plus the midpoints of every pairwise rect overlap; edges join nodes that share a rect (convex)"""
    rects = f["rects"]
    nodes = list(pts)
    for i in range(len(rects)):
        for j in range(i + 1, len(rects)):
            a, b = rects[i], rects[j]
            x0, x1 = max(a[0], b[0]), min(a[1], b[1])
            z0, z1 = max(a[2], b[2]), min(a[3], b[3])
            if x0 <= x1 + 0.01 and z0 <= z1 + 0.01:
                nodes.append(((x0 + x1) / 2, (z0 + z1) / 2))
    n = len(nodes)
    adj = [[] for _ in range(n)]
    for i in range(n):
        for j in range(i + 1, n):
            for r in rects:
                if _in_rect(nodes[i], r) and _in_rect(nodes[j], r):
                    d = math.dist(nodes[i], nodes[j])
                    adj[i].append((j, d))
                    adj[j].append((i, d))
                    break
    out = {}
    for s in range(len(pts)):
        dist = [math.inf] * n
        dist[s] = 0.0
        pq = [(0.0, s)]
        while pq:
            d, u = heapq.heappop(pq)
            if d > dist[u]:
                continue
            for v, w in adj[u]:
                if d + w < dist[v]:
                    dist[v] = d + w
                    heapq.heappush(pq, (dist[v], v))
        for t in range(len(pts)):
            out[(s, t)] = dist[t]
    return out


def route_graph(speed=WALK, lifts=True):
    """nodes: (floor, point index); edges: walking on a floor, joins, stairs (walked slope length), lifts"""
    M = MODEL
    pts = {f["id"]: [] for f in M["floors"]}
    links = []

    def pt(fid, p):
        p = (round(p[0], 2), round(p[-1], 2))
        lst = pts[fid]
        if p not in lst:
            lst.append(p)
        return (fid, lst.index(p))
    for j in M["joins"]:
        a, b = pt(j["a"], j["at"]), pt(j["b"], j["at"])
        links.append((a, b, 0.0, "join"))
    for s in M["stairs"]:
        a = pt(s["from"], (s["pa"][0], s["pa"][2]))
        b = pt(s["to"], (s["pb"][0], s["pb"][2]))
        links.append((a, b, s["walk_len"] / speed, s["id"]))
    if lifts:
        for L in M["lifts"]:
            a = pt(L["stops"][0]["floor"], L["stops"][0]["stand"])
            b = pt(L["stops"][1]["floor"], L["stops"][1]["stand"])
            links.append((a, b, L["travel_s"] + LIFT_BOARD, L["id"]))
    for lm in M["landmarks"]:
        pass
    return pts, links


def shortest(src, dst_floor, speed=WALK, lifts=True):
    M = MODEL
    pts, links = route_graph(speed, lifts)
    sf, sp = src
    if sp not in pts[sf]:
        pts[sf].append(sp)
    s_node = (sf, pts[sf].index(sp))
    adj = {}
    for a, b, w, name in links:
        adj.setdefault(a, []).append((b, w, name))
        adj.setdefault(b, []).append((a, w, name))
    for f in M["floors"]:
        P = pts[f["id"]]
        if len(P) < 2:
            continue
        D = _floor_dist_graph(f, P)
        for i in range(len(P)):
            for j in range(len(P)):
                if i != j and D[(i, j)] < math.inf:
                    adj.setdefault((f["id"], i), []).append(((f["id"], j), D[(i, j)] / speed, "walk"))
    dist = {s_node: 0.0}
    prev = {}
    pq = [(0.0, s_node)]
    while pq:
        d, u = heapq.heappop(pq)
        if d > dist.get(u, math.inf):
            continue
        if u[0] == dst_floor:
            path = []
            while u in prev:
                u, name = prev[u]
                if name not in ("walk", "join"):
                    path.append(name)
            return d, path[::-1]
        for v, w, name in adj.get(u, []):
            nd = d + w
            if nd < dist.get(v, math.inf):
                dist[v] = nd
                prev[v] = (u, name)
                heapq.heappush(pq, (nd, v))
    return math.inf, []


def validate(verbose=True):
    M = MODEL
    ok = True
    lines = []

    def say(s):
        lines.append(s)
        if verbose:
            print(s)
    floors = {f["id"]: f for f in M["floors"]}
    # 1. reachability
    adj = {f: set() for f in floors}
    for j in M["joins"]:
        adj[j["a"]].add(j["b"]); adj[j["b"]].add(j["a"])
    for s in M["stairs"]:
        adj[s["from"]].add(s["to"]); adj[s["to"]].add(s["from"])
    for L in M["lifts"]:
        a, b = L["stops"][0]["floor"], L["stops"][1]["floor"]
        adj[a].add(b); adj[b].add(a)
    seen, todo = {"CB"}, ["CB"]
    while todo:
        u = todo.pop()
        for v in adj[u]:
            if v not in seen:
                seen.add(v); todo.append(v)
    missing = sorted(set(floors) - seen)
    say("[reach] %d public floors, %d reachable from the arrival floor CB (city bridge) %s"
        % (len(floors), len(seen), "OK" if not missing else "MISSING " + ", ".join(missing)))
    ok &= not missing
    # stair-only reachability (lifts off)
    seen2, todo = {"CB"}, ["CB"]
    adj2 = {f: set() for f in floors}
    for j in M["joins"]:
        adj2[j["a"]].add(j["b"]); adj2[j["b"]].add(j["a"])
    for s in M["stairs"]:
        adj2[s["from"]].add(s["to"]); adj2[s["to"]].add(s["from"])
    while todo:
        u = todo.pop()
        for v in adj2[u]:
            if v not in seen2:
                seen2.add(v); todo.append(v)
    miss2 = sorted(set(floors) - seen2)
    say("[reach] without lifts: %s" % ("every floor reachable on foot" if not miss2 else "not on foot: " + ", ".join(miss2)))
    # 1b. every connection really touches its floors
    off = []
    for j in M["joins"]:
        for fid in (j["a"], j["b"]):
            if not any(_in_rect((j["at"][0], j["at"][1]), r, 0.6) for r in floors[fid]["rects"]):
                off.append("join %s-%s at %s" % (j["a"], j["b"], j["at"]))
    for st in M["stairs"]:
        for fid, p in ((st["from"], st["pa"]), (st["to"], st["pb"])):
            if not any(_in_rect((p[0], p[2]), r, 0.6) for r in floors[fid]["rects"]):
                off.append("stair %s end on %s at %s" % (st["id"], fid, (p[0], p[2])))
    say("[ends] %d joins, %d stair ends, %d lift stops lie on their floors: %s"
        % (len(M["joins"]), 2 * len(M["stairs"]), 2 * len(M["lifts"]), "OK" if not off else "OFF " + "; ".join(off)))
    ok &= not off
    # 2. flights
    bad = [s["id"] for s in M["stairs"] if s["slope_deg"] > 28.0 + 1e-6 or s["risers_per_flight"] > 18
           or s["rise_per_flight"] > 2.85 + 1e-6]
    say("[flights] %d flight groups, %d flights; slope %.1f-%.1f deg, at most %d risers / %.2f m per flight: %s"
        % (len(M["stairs"]), sum(s["flights"] for s in M["stairs"]),
           min(s["slope_deg"] for s in M["stairs"]), max(s["slope_deg"] for s in M["stairs"]),
           max(s["risers_per_flight"] for s in M["stairs"]), max(s["rise_per_flight"] for s in M["stairs"]),
           "OK" if not bad else "BAD " + ", ".join(bad)))
    ok &= not bad
    # 3. lifts
    for L in M["lifts"]:
        errs = []
        if len(L["stops"]) != 2:
            errs.append("not two-stop")
        nx, nz = L["normal"]
        for st in L["stops"]:
            f = floors[st["floor"]]
            p = st["stand"]
            rr = [r for r in f["rects"] if _in_rect(p, r, 0.01)]
            if not rr:
                errs.append("stand of %s not on %s" % (L["id"], st["floor"]))
                continue
            r = rr[0]
            dep = (r[1] - r[0]) if abs(nx) > 0.5 else (r[3] - r[2])
            if dep < 5.5:
                errs.append("floor at %s only %.1f m deep" % (st["floor"], dep))
            if abs(f["y"] - st["y"]) > 0.01:
                errs.append("stop y mismatch")
        # vertical face: on a gorge wall (x = +-40) or nothing else
        if abs(abs(L["at"][0]) - GX) > 0.01:
            errs.append("not on a gorge wall")
        say("[lift] %s %s -> %s (%.0f -> %.0f m), %.1f s travel, vertical gorge wall at z %.0f, 6 m balconies: %s"
            % (L["id"], L["stops"][0]["floor"], L["stops"][1]["floor"], L["stops"][0]["y"], L["stops"][1]["y"],
               L["travel_s"], L["at"][1], "OK" if not errs else "; ".join(errs)))
        ok &= not errs
    # ride-shot air: camera column out 26 m, side 9 m must not hit bridges, halt, palm house
    solids = [(b["x0"], b["x1"], b["z0"], b["z1"], b["y"] - 3.0, b["y"] + 1.2, b["id"]) for b in M["bridges"]]
    solids.append((-16.0, 16.0, 72.0, 144.0, 256.0, 263.2, "HALT"))
    solids.append((-40.0, 40.0, PH["z0"], PH["z1"], 140.0, PH["crest"], "PALM HOUSE"))
    solids.append((-42.0, 60.0, -23.0, 23.0, LY["L6"], LY["L7"] + 1.4, "GATE"))
    for L in M["lifts"]:
        s = 1 if L["at"][0] < 0 else -1      # out of the wall into the gorge
        cx = L["at"][0] + s * L["camera"]["out"]
        hits = []
        for side in (L["camera"]["side"],):
            cz = L["at"][1] + side
            for x0, x1, z0, z1, y0, y1, nm in solids:
                if x0 - 2 <= cx <= x1 + 2 and z0 - 2 <= cz <= z1 + 2 and y1 >= L["stops"][0]["y"] and y0 <= L["stops"][1]["y"] + 4:
                    hits.append(nm)
        say("[lift air] %s ride camera column at x %.0f z %.0f: %s" % (L["id"], cx, L["at"][1] + L["camera"]["side"],
                                                                     "clear" if not hits else "HITS " + ", ".join(hits)))
        ok &= not hits
    # 4. promenades >= 6 m clear
    thin = []
    for f in M["floors"]:
        if f["kind"] in ("promenade", "veranda", "bridge", "halt", "terrace"):
            planter = {"promenade": 3.0, "veranda": 2.0, "bridge": 3.0, "halt": 1.5, "terrace": 0.0}[f["kind"]]
            cafe = 4.0 if any(sr["floor"] == f["id"] and "cafe" in " ".join(sr["kinds"]) for sr in M["shops"]) else 0.0
            dep = f["depth"] if f["kind"] != "bridge" else f["depth"]
            clear = dep - planter - cafe
            if f["kind"] == "bridge":
                clear = dep - planter - (4.0 if f["id"] == "B4M" else 0.0)
            if clear < 6.0:
                thin.append("%s %.1f" % (f["id"], clear))
    say("[promenades] clear depth >= 6 m behind planters and cafe bands on every promenade, veranda, bridge, "
        "platform: %s" % ("OK" if not thin else "THIN " + ", ".join(thin)))
    ok &= not thin
    # 5. no bare deck
    used = set(sr["floor"] for sr in M["shops"]) | set(g["floor"] for g in M["gardens"])
    used |= set(s["from"] for s in M["stairs"]) | set(s["to"] for s in M["stairs"])
    bare = [f["id"] for f in M["floors"] if f["id"] not in used and not f.get("use")]
    nog = [f["id"] for f in M["floors"] if f["id"] not in set(g["floor"] for g in M["gardens"]) | set(sr["floor"] for sr in M["shops"])]
    say("[decks] no bare deck (every floor has gardens, shops, a stair or a named use): %s%s"
        % ("OK" if not bare else "BARE " + ", ".join(bare), "" if not nog else "  (no beds or shops, named use only: %s)" % ", ".join(nog)))
    ok &= not bare
    # 6. vertical connections every <= 150 m along each long floor
    # (stair band spacing on outer faces; diagonals, lifts, halt stairs and bridges in the gorge)
    # counts
    say("")
    say("COUNTS")
    nfl = len(M["floors"])
    say("  public floors: %d  (%d promenades / summits, %d verandas, %d bridges incl. city bridge, halt, palm house, "
        "gate hall, gate roof, gable terrace)" % (nfl, sum(1 for f in M["floors"] if f["kind"] in ("promenade", "summit")),
                                                  sum(1 for f in M["floors"] if f["kind"] == "veranda"),
                                                  sum(1 for f in M["floors"] if f["kind"] == "bridge")))
    say("  residential ledges (galleries): %d" % len(M["ledges"]))
    nb = sum(1 for s in M["stairs"] if s["kind"].startswith("stair band"))
    say("  flight groups: %d (%d outer stair-band legs, 2 gorge diagonals of %d flights / %.0f m each, 2 halt stairs, "
        "1 gate stair); flights in all: %d"
        % (len(M["stairs"]), nb, [s for s in M["stairs"] if s["id"] == "DIAG-E"][0]["flights"],
           [s for s in M["stairs"] if s["id"] == "DIAG-E"][0]["horizontal"], sum(s["flights"] for s in M["stairs"])))
    say("  lifts: %d two-stop expresses (%s)" % (len(M["lifts"]), ", ".join("%s %s-%s %.0fs" % (L["id"], L["stops"][0]["floor"],
                                                                                              L["stops"][1]["floor"], L["travel_s"]) for L in M["lifts"])))
    say("  bridges: %d (%s)" % (len(M["bridges"]), ", ".join("%s %d x %d m at %d" % (b["id"], b["span"], b["width"], b["y"]) for b in M["bridges"])))
    sm = sum(sr["length"] for sr in M["shops"])
    ns = sum(sr["count"] for sr in M["shops"])
    kinds = {}
    for sr in M["shops"]:
        for k in sr["kinds"]:
            kinds[k] = kinds.get(k, 0) + 1
    say("  shopfront: %.0f m, %d shops" % (sm, ns))
    say("    by kind: " + ", ".join("%s %d" % (k, v) for k, v in sorted(kinds.items(), key=lambda kv: -kv[1])))
    by_floor = {}
    for sr in M["shops"]:
        by_floor[sr["floor"]] = by_floor.get(sr["floor"], 0) + sr["count"]
    say("    by floor: " + ", ".join("%s %d" % kv for kv in sorted(by_floor.items(), key=lambda kv: -kv[1])))
    hm = sum(h["count"] for h in M["homes"])
    hg = sum(h["count"] for h in M["homes"] if "gorge" in h["kind"])
    say("  homes: %d  (%d garden flats on %d ledge galleries, %d gorge flats)" % (hm, hm - hg, len(M["ledges"]), hg))
    ga = sum(g["area"] for g in M["gardens"] if not g.get("private"))
    gp = sum(g["area"] for g in M["gardens"] if g.get("private"))
    palms = sum(g["palms"] for g in M["gardens"])
    say("  garden area: %.0f m2 public beds / lawns / groves, %.0f m2 private ledge planters; palms (estimate): %d"
        % (ga, gp, palms))
    ph = M["palm_house"]
    say("  palm house: %d x %d m, floor %d, crest %d, %d bays of 8 m"
        % (ph["x1"] - ph["x0"], ph["length"], ph["y0"], ph["crest_y"], ph["bays"]))
    # loops
    def floor_len(fid, z0, z1):
        return abs(z1 - z0)
    l4_loop = 2 * (152 + 0) + 2 * (2 * GX + VER_D)
    say("  loops:")
    say("    BRIDGE LOOP (B4M - east L4 veranda - B4S - west L4 veranda - B4M): %.0f m, %.1f min walking, %.1f running"
        % (2 * 162 + 2 * (2 * GX + VER_D), (2 * 162 + 2 * (2 * GX + VER_D)) / WALK / 60, (2 * 162 + 2 * (2 * GX + VER_D)) / RUN / 60))
    dg = [s for s in M["stairs"] if s["id"] == "DIAG-E"][0]
    gl = (GX + 7) + (141 - 0) + dg["walk_len"] + 6 + 2 * GX + 14 + (121 - (-115)) + dg["walk_len"] + 141 + (GX + 7)
    say("    GORGE LOOP (B4M - east L4 - LONG STAIR up - B5N - west L5 - west diagonal down - B4M): %.0f m, %.1f min "
        "walking, %.1f running" % (gl, gl / WALK / 60, gl / RUN / 60))
    # figure eight: L4 promenade round both hills
    l4 = [l for l in PROF["E"] if l["name"] == "L4"][0]
    zmid = HZ - (l4["i0"] + l4["i1"]) / 2
    xmid = HX - (l4["o0"] + l4["o1"]) / 2
    f8 = 2 * (2 * (xmid - GX) + 2 * zmid) + 2 * 2 * GX
    say("    FIGURE EIGHT (L4 round both hills, crossing B4S and B4N twice): %.0f m, %.1f min walking, %.1f running"
        % (f8, f8 / WALK / 60, f8 / RUN / 60))
    # times to the top
    say("  arrival to the top (CB landing on B4S -> GATE ROOF, L7 480):")
    src = ("CB", (-24.0, MODEL["site"]["grid_north_edge_z"]))
    for lifts in (False, True):
        for sp, nm in ((WALK, "walking"), (RUN, "running")):
            t, path = shortest(src, "GATE_ROOF", sp, lifts)
            say("    %s, %s: %.1f min  via %s" % ("stairs only" if not lifts else "with lifts", nm, t / 60, " > ".join(path)))
    t, path = shortest(("HALT", (10.0, 108.0)), "GATE_ROOF", WALK, True)
    say("    from the NORTH HILL halt, walking with lifts: %.1f min via %s" % (t / 60, " > ".join(path)))
    t, path = shortest(("CB", (-24.0, MODEL["site"]["grid_north_edge_z"])), "PH", WALK, True)
    say("    city bridge to the palm market, walking with lifts: %.1f min via %s" % (t / 60, " > ".join(path)))
    say("")
    say("validate: %s" % ("ALL CHECKS PASS" if ok else "SOME CHECKS FAIL"))
    return ok, lines


# ---------------------------------------------------------------------------------------------
# massing: gk3d Scene API
# ---------------------------------------------------------------------------------------------
def _wall_pieces(side):
    """the gorge wall face of one hill as convex pieces in the (z, y) plane, with recesses cut out.
    Returns (pieces, recesses) where pieces are lists of (z, y)."""
    prof = gorge_profile(side)
    # top(z) piecewise linear
    zs = sorted(set([p[0] for p in prof]))

    def top(z):
        for (za, ya), (zb, yb) in zip(prof, prof[1:]):
            lo, hi = min(za, zb), max(za, zb)
            if lo - 1e-9 <= z <= hi + 1e-9:
                if abs(zb - za) < 1e-9:
                    return max(ya, yb)
                return ya + (yb - ya) * (z - za) / (zb - za)
        return PLINTH_Y0
    if side == "W":
        # the west hill's wall over |z| <= 23 continues as the gate's west end up to the parapet
        pass
    recs = [r for r in MODEL["recesses"] if r["wall"] == side]
    # boundary lines: (z0, z1, y(z0), y(z1)) for recess floors and soffits, clipped later
    lines = []
    for r in recs:
        lines.append((r["z0"], r["z1"], r["y0a"], r["y0b"]))
        lines.append((r["z0"], r["z1"], r["y0a"] + r["h"], r["y0b"] + r["h"]))
    cuts = set(zs)
    for r in recs:
        cuts.add(r["z0"]); cuts.add(r["z1"])
    zmin, zmax = -HZ - PLINTH_OUT, HZ + PLINTH_OUT
    cuts = sorted(c for c in cuts if zmin <= c <= zmax)
    # add crossings of recess lines with the top profile
    extra = set()
    for (za, zb, ya, yb) in lines:
        for (pa, qa), (pb, qb) in zip(prof, prof[1:]):
            lo, hi = max(za, min(pa, pb)), min(zb, max(pa, pb))
            if hi - lo < 1e-6 or abs(pb - pa) < 1e-9:
                continue
            # line1: y = ya + (yb-ya)(z-za)/(zb-za); line2: y = qa + (qb-qa)(z-pa)/(pb-pa)
            k1 = (yb - ya) / (zb - za); k2 = (qb - qa) / (pb - pa)
            if abs(k1 - k2) < 1e-12:
                continue
            z = (qa - k2 * pa - ya + k1 * za) / (k1 - k2)
            if lo < z < hi:
                extra.add(round(z, 4))
    cuts = sorted(set(cuts) | extra)
    pieces = []
    for z0, z1 in zip(cuts, cuts[1:]):
        if z1 - z0 < 1e-4:
            continue
        zm = (z0 + z1) / 2
        # intervals to remove at zm (lo, hi as functions)
        holes = []
        for r in recs:
            if r["z0"] - 1e-6 <= zm <= r["z1"] + 1e-6:
                f0 = lambda z, r=r: r["y0a"] + (r["y0b"] - r["y0a"]) * (z - r["z0"]) / (r["z1"] - r["z0"])
                holes.append((f0, lambda z, f0=f0, h=r["h"]: f0(z) + h))
        holes.sort(key=lambda hh: hh[0](zm))
        # walk up from the bottom
        cur = lambda z: PLINTH_Y0
        T = top
        for lo, hi in holes:
            if lo(zm) > cur(zm) + 0.05:
                top_f = (lambda z, lo=lo, T=T: min(lo(z), T(z)))
                pieces.append([(z0, cur(z0)), (z1, cur(z1)), (z1, top_f(z1)), (z0, top_f(z0))])
            if hi(zm) > cur(zm):
                cur = hi
        if T(zm) > cur(zm) + 0.05:
            pieces.append([(z0, cur(z0)), (z1, cur(z1)), (z1, T(z1)), (z0, T(z0))])
    clean = []
    for p in pieces:
        if max(q[1] for q in p) - min(q[1] for q in p) > 0.05 and p[2][1] >= p[1][1] - 1e-6 and p[3][1] >= p[0][1] - 1e-6:
            clean.append(p)
    return clean, recs, top


def build_massing(sc, lod="far", near=None, skip=()):
    """Emit THE CLEFT through a gk3d Scene. lod "far": tiers, ledges, gorge walls with their recesses, stair
    bands, diagonals, palm house as a plain glowing vault, the gate, the lift slots, bridges, halt, viaduct,
    the city bridge. lod "near" with near=(x, z, radius): additionally the true flights, parapets, rails and
    planters within that radius. Returns a dict of a few anchor points for painters."""
    import gk3d
    from gk3d import CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, STAIR, PARAPET
    M = MODEL
    cam = sc.cam

    def nearok(x, z, pad=0.0):
        if lod != "near" or near is None:
            return False
        return math.hypot(x - near[0], z - near[1]) <= near[2] + pad

    # 1. hills: plinth and tiers, gorge side faces left out (the wall is built separately)
    for t in M["tiers"]:
        if t["kind"] in ("plinth", "main", "ledge"):
            gside = "e" if t["hill"] == "W" else "w"
            sc.tier(t["bottom"], t["top"], t["y0"], t["y1"], CONCRETE if t["kind"] != "plinth" else CONCRETE_DARK,
                    name=t["id"], skip="b" + gside)
    # 2. the gorge walls with recesses
    for side in ("W", "E"):
        s = -1 if side == "W" else 1
        x = s * GX
        pieces, recs, top = _wall_pieces(side)
        for p in pieces:
            pts = [(x, y, z) for z, y in p]
            if side == "E":
                pts = pts[::-1]
            sc.quad(pts, CONCRETE, kind="wall", name="gorge_wall_" + side)
        for r in recs:
            xb = s * (GX + r["depth"])
            z0, z1 = r["z0"], r["z1"]
            ya, yb = r["y0a"], r["y0b"]
            ha, hb = ya + r["h"], yb + r["h"]
            ha, hb = min(ha, top(z0)), min(hb, top(z1))
            if ha <= ya + 0.2 and hb <= yb + 0.2:
                continue
            back = [(xb, ya, z0), (xb, yb, z1), (xb, hb, z1), (xb, ha, z0)]
            sc.quad(back if side == "W" else back[::-1], CONCRETE_DARK, kind="wall", name="recess_back")
            fl = [(x, ya, z0), (x, yb, z1), (xb, yb, z1), (xb, ya, z0)]
            sc.quad(fl, STAIR if r["kind"] == "diagonal" else FLOOR, kind="top", name="recess_floor")
            so = [(x, ha, z0), (xb, ha, z0), (xb, hb, z1), (x, hb, z1)]
            sc.quad(so, CONCRETE_DARK, kind="under", name="recess_soffit")
            for zz, yy, hh, sg in ((z0, ya, ha, -1), (z1, yb, hb, 1)):
                sc.quad([(x, yy, zz), (xb, yy, zz), (xb, hh, zz), (x, hh, zz)], CONCRETE_DARK, kind="wall",
                        name="recess_end")
            # the parapet lip of the recess (solid 1.1 m on the floor edge)
            sc.quad([(x + s * 0.02, ya, z0), (x + s * 0.02, yb, z1), (x + s * 0.02, yb + 1.1, z1), (x + s * 0.02, ya + 1.1, z0)],
                    PARAPET, kind="wall", name="recess_parapet")
        # lift slots and cabs (dark slot, small lit cab at mid ride)
        for L in M["lifts"]:
            if (L["at"][0] < 0) != (side == "W"):
                continue
            zc = L["at"][1]
            xs = x - s * 0.05
            sc.quad([(xs, L["bottom"], zc - 1.7), (xs, L["bottom"], zc + 1.7), (xs, L["top"], zc + 1.7), (xs, L["top"], zc - 1.7)],
                    "#151b1f", kind="wall", name="lift_slot")
            ym = L["stops"][0]["y"] + 0.55 * (L["stops"][1]["y"] - L["stops"][0]["y"])
            sc.quad([(xs - s * 0.03, ym, zc - 1.3), (xs - s * 0.03, ym, zc + 1.3), (xs - s * 0.03, ym + 3.1, zc + 1.3),
                     (xs - s * 0.03, ym + 3.1, zc - 1.3)], ("#d9a066", "#f0be7c"), kind="glow", name="lift_cab")
            for st in L["stops"]:
                y = st["y"]
                bx0, bx1 = sorted((x, x - s * 6.0))
                if L["id"] == "LE-B" and st["floor"] == "E_L6":
                    continue
                sc.box(bx0, bx1, y - 1.2, y, zc - 10, zc + 10, FASCIA, name="lift_balcony")
                sc.box(bx0, bx1, y, y + 1.1, zc - 10, zc + 10, PARAPET, name="lift_balcony_parapet", skip="b")
    # 3. outer stair bands: pale bands on the risers and ledges inside the band
    for st in M["stairs"]:
        if not st["kind"].startswith("stair band"):
            continue
        h, face, c = st["band"]
        lv = PROF[h]
        ya, yb = st["pa"][1], st["pb"][1]
        for j in range(1, len(lv)):
            a, b = lv[j - 1], lv[j]
            if not (ya <= a["y"] < yb):
                continue
            if face in "SN":
                sg = 1 if face == "S" else -1
                za, zb2 = sg * (HZ - a["i1"]), sg * (HZ - b["i0"])
                x0, x1 = c - BAND_W / 2, c + BAND_W / 2
                pts = [(x0, a["y"], za), (x1, a["y"], za), (x1, b["y"], zb2), (x0, b["y"], zb2)]
                if face == "N":
                    pts = pts[::-1]
                sc.quad(pts, STAIR, kind="wall", name="stairband")
            else:
                sg = -1 if h == "W" else 1
                xa, xb2 = sg * (HX - a["o1"]), sg * (HX - b["o0"])
                z0, z1 = c - BAND_W / 2, c + BAND_W / 2
                pts = [(xa, a["y"], z1), (xa, a["y"], z0), (xb2, b["y"], z0), (xb2, b["y"], z1)]
                if h == "W":
                    pts = pts[::-1]
                sc.quad(pts, STAIR, kind="wall", name="stairband")
    # 4. palm house: twin vaults as glowing facets, gables
    ph = M["palm_house"]
    NF = 7
    for v in ph["vaults"]:
        xc, r, rise = v["xc"], v["half_width"], v["rise"]
        prof = [(xc - r * math.cos(math.pi * k / NF), ph["spring_y"] + rise * math.sin(math.pi * k / NF)) for k in range(NF + 1)]
        for (xa, ya), (xb, yb) in zip(prof, prof[1:]):
            lit_t = 0.5 * (ya + yb - 2 * ph["spring_y"]) / rise
            col = (gk3d.mix("#c98a4c", "#f2c07a", lit_t), gk3d.mix("#b0703a", "#e7a95f", lit_t))
            sc.quad([(xa, ya, ph["z1"]), (xb, yb, ph["z1"]), (xb, yb, ph["z0"]), (xa, ya, ph["z0"])], col, kind="glow",
                    name="vault")
        for zg, sg in ((ph["z1"], 1), (ph["z0"], -1)):
            poly = [(xc - r, ph["y0"], zg), (xc + r, ph["y0"], zg)] + [(x, y, zg) for x, y in prof[::-1]]
            # split the gable in two convex parts: the wall rectangle and the vault lune
            rect = [(xc - r, ph["y0"], zg), (xc + r, ph["y0"], zg), (xc + r, ph["spring_y"], zg), (xc - r, ph["spring_y"], zg)]
            sc.quad(rect, ("#f0b46c", "#c8803f"), kind="glow", name="gable")
            lune = [(x, y, zg) for x, y in prof]
            sc.quad(lune, ("#f6c682", "#e9a85f"), kind="glow", name="gable_lune")
            # transom sign band and mullions as dark bars on the gable (few, thin)
            for kx in (-0.5, 0.0, 0.5):
                xm = xc + kx * r
                sc.quad([(xm - 0.35, ph["y0"], zg + sg * 0.05), (xm + 0.35, ph["y0"], zg + sg * 0.05),
                         (xm + 0.35, ph["spring_y"] + rise * math.sqrt(max(0, 1 - kx * kx)) - 1, zg + sg * 0.05),
                         (xm - 0.35, ph["spring_y"] + rise * math.sqrt(max(0, 1 - kx * kx)) - 1, zg + sg * 0.05)],
                        "#3a2a1e", kind="glow", name="mullion")
    # palm house floor slab and the gable terraces
    sc.box(-GX, GX, PH["y0"] - 4.0, PH["y0"], -232.0 + 0.0, 42.0, FASCIA, name="ph_slab", skip="t")
    sc.floor(-GX, GX, PH["z1"], 42.0, PH["y0"], name="PHS")
    b3n = [b for b in M["bridges"] if b["id"] == "B3N"][0]
    sc.floor(-GX, GX, b3n["z0"], b3n["z1"], PH["y0"], name="B3N")
    # 5. bridges
    for b in M["bridges"]:
        if b["id"] == "B3N":
            continue
        x0, x1, z0, z1, y = b["x0"], b["x1"], b["z0"], b["z1"], b["y"]
        sc.box(x0, x1, y - b["slab"], y, z0, z1, FASCIA, name="bridge_" + b["id"])
        if b["id"] == "CB":
            for zz in (z0 + 0.3, z1 - 0.3):
                pass
            sc.box(x0, x0 + 0.5, y, y + 1.2, z0, z1, PARAPET, name="parapet", skip="b")
            sc.box(x1 - 0.5, x1, y, y + 1.2, z0, z1, PARAPET, name="parapet", skip="b")
        else:
            sc.box(x0, x1, y, y + 1.2, z0, z0 + 0.5, PARAPET, name="parapet", skip="b")
            sc.box(x0, x1, y, y + 1.2, z1 - 0.5, z1, PARAPET, name="parapet", skip="b")
    # 6. the halt and the viaduct
    rail = M["rail"]
    yh = rail["y"]
    sc.box(-16.0, 16.0, yh - 4.0, yh, 72.0, 144.0, FASCIA, name="halt_deck")
    sc.box(-GX, -16.0, yh - 3.0, yh, 126.0, 144.0, FASCIA, name="halt_cross")
    sc.box(16.0, GX, yh - 3.0, yh, 126.0, 144.0, FASCIA, name="halt_cross")
    sc.box(-16.0, 16.0, yh + 7.5, yh + 9.0, 96.0, 144.0, CONCRETE_DARK, name="halt_canopy")
    z_end = rail.get("draw_to", 420.0)
    sc.box(-5.0, 5.0, yh - 6.0, yh, 144.0, z_end, FASCIA, name="viaduct")
    for (px, pz) in [p for p in rail["piers"] if p[1] < z_end]:
        sc.box(-3.5, 3.5, PLINTH_Y0, yh - 6.0, pz - 3.0, pz + 3.0, CONCRETE_DARK, name="viaduct_pier")
    # 7. the temple gate, lift house, east club
    g = M["temple"]
    sc.box(g["x0"], g["x1"], g["y0"], g["parapet_top"], g["z0"], g["z1"], CONCRETE, name="gate")
    d = g["door"]
    sc.quad([(d["x"][0], d["y"][0], g["z1"] + 0.05), (d["x"][1], d["y"][0], g["z1"] + 0.05),
             (d["x"][1], d["y"][1], g["z1"] + 0.05), (d["x"][0], d["y"][1], g["z1"] + 0.05)],
            ("#f6c27a", "#e0974e"), kind="glow", name="gate_door")
    rl = g["relief"]
    sc.quad([(rl["x"][0], rl["y"][0], g["z1"] + 0.04), (rl["x"][1], rl["y"][0], g["z1"] + 0.04),
             (rl["x"][1], rl["y"][1], g["z1"] + 0.04), (rl["x"][0], rl["y"][1], g["z1"] + 0.04)],
            PARAPET, kind="wall", name="gate_relief")
    for t in M["tiers"]:
        if t["kind"] in ("pylon", "pavilion"):
            b = t["bottom"]
            sc.box(b[0], b[1], t["y0"], t["y1"], b[2], b[3], CONCRETE if t["kind"] == "pylon" else CONCRETE_DARK, name=t["id"])
    # 8. near detail
    if lod == "near" and near is not None:
        _near_detail(sc, near)
    return {"gate_door": (0.0, LY["L6"] + 10.0, 23.0), "halt": (0.0, yh, 108.0)}


def _near_detail(sc, near):
    """true flights, parapets, rails and planters within the radius (for close cameras)"""
    from gk3d import STAIR, PARAPET, CONCRETE
    M = MODEL
    nx, nz, rad = near

    def inside(x, z, pad=0.0):
        return math.hypot(x - nx, z - nz) <= rad + pad
    # gorge diagonals: real flights along the wall inside the recess
    for d in M["diagonals"]:
        s = -1 if d["wall"] == "W" else 1
        n, r, _, run = flights_for(d["y_head"] - d["y_foot"])
        dz = 1.0 if d["z_head"] > d["z_foot"] else -1.0
        z = d["z_foot"]
        y = d["y_foot"]
        for k in range(n):
            if inside(s * (GX + 6), z, 20):
                xa, xb = s * (GX + 1.0), s * (GX + 13.0)
                fa, fb = (min(xa, xb), y, z), (max(xa, xb), y, z)
                sc.stair(fa, fb, r, run, side_walls=False, direction=(0.0, dz))
            z += dz * (run + LANDING)
            y += r
    # parapets on promenade edges and veranda lips, bridge rails
    for f in M["floors"]:
        if f["kind"] == "bridge":
            r = f["rects"][0]
            for zz in (r[2], r[3]):
                if inside((r[0] + r[1]) / 2, zz, 60):
                    sc.rail((r[0], f["y"] + 1.2, zz), (r[1], f["y"] + 1.2, zz), h=0.4)
    return True


# ---------------------------------------------------------------------------------------------
# drawings
# ---------------------------------------------------------------------------------------------
BG, SOLID, EDGE = "#0c1014", "#26323a", "#6f8b93"
GARDEN, GLASS, GLASS_E, SHOP, HOME, LIFT, STAIRC, WATER, LAYER = (
    "#6b6a2a", "#a57844", "#f6c27a", "#d08e4d", "#34444c", "#f6c27a", "#c9d3d4", "#3d5361", "#34505c")
TXT, NOTE = "#c9d3d4", "#8fa3a8"


def _mpl():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    matplotlib.rcParams["svg.fonttype"] = "none"
    matplotlib.rcParams["font.family"] = "sans-serif"
    matplotlib.rcParams["font.sans-serif"] = ["Arial", "DejaVu Sans"]
    return plt


def _layers(ax, x0, x1, labels_x):
    for k, y in LY.items():
        if k in ("L1", "L8"):
            continue
        ax.plot([x0, x1], [y, y], ls=(0, (4, 4)), color=LAYER, lw=0.8, zorder=0)
        ax.text(labels_x, y + 3, "%s %d" % (k, y), color=NOTE, fontsize=7.5, ha="left", va="bottom", zorder=9)


def _scalebar(ax, x, y):
    ax.plot([x, x + 100], [y, y], color=TXT, lw=1.6, solid_capstyle="butt", zorder=9)
    for t in (0, 50, 100):
        ax.plot([x + t, x + t], [y - 4, y + 4], color=TXT, lw=0.8, zorder=9)
    ax.text(x + 50, y + 8, "100 m", color=TXT, fontsize=8, ha="center", va="bottom", zorder=9)


def _poly(ax, pts, fc=SOLID, ec=EDGE, lw=0.8, alpha=1.0, z=2, hatch=None):
    from matplotlib.patches import Polygon
    ax.add_patch(Polygon(pts, closed=True, fc=fc, ec=ec, lw=lw, alpha=alpha, zorder=z, hatch=hatch, joinstyle="miter"))


def _zig(ax, p0, p1, n, color=STAIRC, lw=0.7, z=6):
    """a thin pale zigzag from p0 to p1 (stairs in section)"""
    (xa, ya), (xb, yb) = p0, p1
    xs, ys = [], []
    for k in range(n + 1):
        t = k / n
        xs.append(xa + (xb - xa) * t)
        ys.append(ya + (yb - ya) * t)
    pts = []
    for k in range(n):
        pts.append((xs[k], ys[k]))
        pts.append((xs[k], ys[k + 1]))
    pts.append((xs[-1], ys[-1]))
    ax.plot([p[0] for p in pts], [p[1] for p in pts], color=color, lw=lw, zorder=z)


def draw_section(path_base):
    """two cuts at one scale: A-A across the gorge (x, at z 0) and B-B along the gorge axis (z, at x 0) with the
    east wall in elevation beyond."""
    plt = _mpl()
    M = MODEL
    fig = plt.figure(figsize=(15.6, 17.2), dpi=100, facecolor=BG)
    # A-A occupies the top, B-B the bottom; same scale (1 m = same length)
    axA = fig.add_axes([0.03, 0.535, 0.94, 0.445], facecolor=BG)
    axB = fig.add_axes([0.03, 0.03, 0.94, 0.47], facecolor=BG)
    for ax in (axA, axB):
        ax.set_aspect("equal")
        ax.axis("off")

    # ---------- A-A: across the gorge at z = 0 ----------
    ax = axA
    xl, xr = -560.0, 640.0
    ax.set_xlim(xl, xr)
    ax.set_ylim(-170.0, 800.0)
    _layers(ax, xl + 60, xr - 20, xl + 2)
    # plinth + tiers cut at z 0 (the full hill; batter only on outer sides)
    for t in M["tiers"]:
        if t["kind"] in ("plinth", "main", "ledge"):
            b, tp = t["bottom"], t["top"]
            _poly(ax, [(b[0], t["y0"]), (b[1], t["y0"]), (tp[1], t["y1"]), (tp[0], t["y1"])], lw=0.5)
    # gorge verandas at z 0 cut (holes in the walls), arcades, diagonals
    for r in M["recesses"]:
        if not (r["z0"] <= 0.0 <= r["z1"]):
            continue
        s = -1 if r["wall"] == "W" else 1
        y0 = r["y0a"] + (r["y0b"] - r["y0a"]) * (0.0 - r["z0"]) / (r["z1"] - r["z0"])
        xa, xb = sorted((s * GX, s * (GX + r["depth"])))
        _poly(ax, [(xa, y0), (xb, y0), (xb, y0 + r["h"]), (xa, y0 + r["h"])], fc=BG, ec=EDGE, lw=0.6, z=3)
        if r["kind"] in ("veranda", "arcade"):
            xs_ = s * (GX + r["depth"])
            ax.plot([xs_, xs_], [y0 + 0.5, y0 + min(r["h"], 6.0)], color=SHOP, lw=2, zorder=5, solid_capstyle="butt")
            # lip planter
            ax.add_patch(plt.Rectangle((s * GX - (2 if s > 0 else 0), y0), 2, 1.6, fc=GARDEN, ec="none", zorder=5))
        if r["kind"] == "diagonal":
            ax.plot([xa, xb], [y0, y0], color=STAIRC, lw=1.0, zorder=5)
    # palm house vaults (cut)
    ph = M["palm_house"]
    for v in ph["vaults"]:
        xc, r, rise = v["xc"], v["half_width"], v["rise"]
        pts = [(xc - r, ph["y0"])] + [(xc - r * math.cos(math.pi * k / 24), ph["spring_y"] + rise * math.sin(math.pi * k / 24))
                                      for k in range(25)] + [(xc + r, ph["y0"])]
        _poly(ax, pts, fc=GLASS, ec=GLASS_E, lw=0.9, alpha=0.55, z=4)
        # palms inside
        for px in (xc - 9, xc + 8):
            ax.plot([px, px], [ph["y0"], ph["y0"] + 27], color=GARDEN, lw=1.2, zorder=5)
            ax.add_patch(plt.Circle((px, ph["y0"] + 28), 4.5, fc=GARDEN, ec="none", zorder=5))
    ax.plot([0, 0], [ph["y0"], ph["spring_y"]], color=GLASS_E, lw=0.6, zorder=5)
    ax.add_patch(plt.Rectangle((-GX, ph["y0"] - 4), 2 * GX, 4, fc=SOLID, ec=EDGE, lw=0.6, zorder=4))
    ax.add_patch(plt.Rectangle((-20, ph["y0"]), 40, 1.4, fc=WATER, ec="none", zorder=5))
    # B4M cut at z 0 (the bridge cafe)
    for b in M["bridges"]:
        if b["z0"] <= 0.0 <= b["z1"] and b["id"] != "CB":
            ax.add_patch(plt.Rectangle((b["x0"], b["y"] - 3), b["x1"] - b["x0"], 3, fc=SOLID, ec=EDGE, lw=0.8, zorder=6))
            for xp in (b["x0"] + 8, 0, b["x1"] - 8):
                ax.plot([xp, xp], [b["y"], b["y"] + 3], color=SHOP, lw=0.8, zorder=6)
                ax.add_patch(plt.Polygon([(xp - 2.5, b["y"] + 3), (xp + 2.5, b["y"] + 3), (xp, b["y"] + 4.4)], fc=SHOP, ec="none", zorder=6))
    # bridges beyond (elevation outlines, dashed)
    for b in M["bridges"]:
        if b["id"] in ("CB", "B4M"):
            continue
        ax.add_patch(plt.Rectangle((b["x0"], b["y"] - 3), b["x1"] - b["x0"], 4.2, fc="none", ec=NOTE, lw=0.6, ls="--", zorder=3))
        ax.text(b["x1"] + 46 if b["id"].endswith("N") else b["x0"] - 46, b["y"] - 1.5, b["id"], color=NOTE, fontsize=6.8,
                ha="left" if b["id"].endswith("N") else "right", va="center", zorder=9)
    # gate (cut at z 0)
    g = M["temple"]
    _poly(ax, [(g["x0"], g["y0"]), (g["x1"], g["y0"]), (g["x1"], g["parapet_top"]), (g["x0"], g["parapet_top"])], z=5)
    ax.plot([g["x0"] + 4, g["x1"] - 4], [g["y0"], g["y0"]], color=SHOP, lw=0.0)
    ax.add_patch(plt.Rectangle((-GX, LY["L7"] - 0.5), 100, 1.0, fc=GARDEN, ec="none", zorder=6))
    _zig(ax, (36, LY["L6"]), (52, LY["L7"]), 12)
    # summit things: east club and lift house
    for t in M["tiers"]:
        if t["kind"] in ("pylon", "pavilion") and t["bottom"][2] <= 0 <= t["bottom"][3] or t["id"] == "E_LIFTHOUSE":
            b = t["bottom"]
            _poly(ax, [(b[0], t["y0"]), (b[1], t["y0"]), (b[1], t["y1"]), (b[0], t["y1"])], fc=SOLID, ec=NOTE if t["id"] == "E_LIFTHOUSE" else EDGE,
                  lw=0.6, z=5)
    # lifts (projected onto the cut)
    for L in M["lifts"]:
        x = L["at"][0]
        y0, y1 = L["stops"][0]["y"], L["stops"][1]["y"]
        ax.plot([x, x], [y0, y1], color=LIFT, lw=1.6, zorder=8)
        for yy in (y0, y1):
            ax.plot([x], [yy], "o", color=LIFT, ms=3.6, zorder=8)
        dx = -12 if x < 0 else 12
        ax.text(x + (-16 if x < 0 else 16) * (2 if L["id"].endswith("B") else 1), (y0 + y1) / 2,
                "%s z %+d" % (L["id"], L["at"][1]), color=LIFT, fontsize=7, ha="center", va="center", zorder=11,
                rotation=90, bbox=dict(fc=SOLID, ec="none", pad=0.6))
    # gardens on the outer terraces (edge planters) at z 0: outer strips
    for f in M["floors"]:
        if f["kind"] in ("promenade",):
            for r in f["rects"]:
                if r[2] <= 0 <= r[3] and (r[1] - r[0]) < 30:
                    xe = r[0] if f["hill"] == "W" else r[1] - 3
                    ax.add_patch(plt.Rectangle((xe, f["y"]), 3, 1.8, fc=GARDEN, ec="none", zorder=6))
                    ax.plot([xe + 1.5, xe + 1.5], [f["y"] + 1.8, f["y"] + 11], color=GARDEN, lw=0.9, zorder=6)
                    xs_ = r[1] if f["hill"] == "W" else r[0]
                    ax.plot([xs_, xs_], [f["y"] + 0.5, f["y"] + 5.5], color=SHOP if f["y"] in (LY["L3"], LY["L4"], LY["L5"]) else HOME,
                            lw=2, zorder=6, solid_capstyle="butt")
        if f["kind"] == "summit":
            r = f["rects"][0]
            ax.add_patch(plt.Rectangle((r[0] + 4, f["y"]), (r[1] - r[0]) * 0.5, 1.2, fc=GARDEN, ec="none", zorder=6))
    # homes on ledges: thin bands at the riser feet
    for lg in M["ledges"]:
        for r in lg["rects"]:
            if r[2] <= 0 <= r[3] and (r[1] - r[0]) < 10:
                h = lg["id"][0]
                xr_ = r[1] if h == "W" else r[0]
                ax.plot([xr_, xr_], [lg["y"] + 0.5, lg["y"] + 6], color=HOME, lw=2.2, zorder=5, solid_capstyle="butt")
                xe = r[0] if h == "W" else r[1] - 1.5
                ax.add_patch(plt.Rectangle((xe, lg["y"]), 1.5, 1.3, fc=GARDEN, ec="none", zorder=6))
    # outer stair band (beyond, west face at z 0) hatched on the profile
    # 120 m lot and casino ghost
    _poly(ax, [(470, LY["L1"] - 160), (590, LY["L1"] - 160), (590, 412), (470, 412)], fc="none", ec=NOTE, lw=0.7, z=1)
    ax.text(530, 418, "a 120 m city lot\n(generic tower to L6)", color=NOTE, fontsize=7, ha="center", va="bottom")
    ax.plot([-540, -540, -470, -470], [-150, 721, 721, -150], color=NOTE, lw=0.7, ls=(0, (2, 3)), zorder=1)
    ax.text(-505, 728, "casino lantern 721\n(ghost, for scale)", color=NOTE, fontsize=7, ha="center", va="bottom")
    # labels
    def lab(x, y, s, ha="center", c=TXT, fs=8, va="center"):
        ax.text(x, y, s, color=c, fontsize=fs, ha=ha, va=va, zorder=10)
    lab(-150, 505, "WEST HILL  (summit L7 480)", fs=8.5)
    lab(170, 440, "EAST HILL  (summit L6 412)", fs=8.5)
    lab(0, 548, "THE TEMPLE GATE  x -42..60, y 412-481", fs=8)
    ax.annotate("", xy=(9, 481), xytext=(0, 540), arrowprops=dict(arrowstyle="-", color=NOTE, lw=0.6))
    lab(0, 186, "PALM\nMARKET", fs=7.5)
    lab(0, 250, "D  bridge cafe B4M", fs=7.5, va="bottom")
    lab(0, -60, "THE GORGE  80 m\n(open to the haze)", fs=7.5, c=NOTE)
    lab(-140, 372, "L5 gorge veranda", fs=7, c=NOTE, ha="right")
    ax.annotate("", xy=(-50, 320), xytext=(-140, 372), arrowprops=dict(arrowstyle="-", color=NOTE, lw=0.5))
    lab(160, 300, "L4 gorge promenade:\nboutiques behind 14 m verandas", fs=7, c=NOTE, ha="left")
    ax.annotate("", xy=(50, 248), xytext=(158, 300), arrowprops=dict(arrowstyle="-", color=NOTE, lw=0.5))
    lab(-440, 640, "outer faces (east, west): 16 m promenades on the\nlayers, 3 m planted cornices every 13-16 m between,\nbattered risers (south and north faces: 18 m and 6 m)", fs=7, c=NOTE, ha="left")
    lab(300, -110, "plinth falls into the haze", fs=7, c=NOTE, ha="left")
    lab(xl + 2, 790, "A-A  section across the gorge at z 0 (looking north)", fs=10, ha="left", c=TXT, va="top")
    _scalebar(ax, 360, 690)

    # ---------- B-B: along the gorge at x 0 (looking east: south on the right) ----------
    ax = axB
    # horizontal axis: u = z (south to the right)
    zl, zr = -330.0, 900.0
    ax.set_xlim(zl, zr)
    ax.set_ylim(-170.0, 820.0)
    _layers(ax, zl + 60, zr - 10, zl + 2)
    # the east wall beyond: hill profile (elevation, solid) with recesses as dark shapes
    prof = gorge_profile("E")
    _poly(ax, [(z, y) for z, y in prof] + [(-HZ - PLINTH_OUT, PLINTH_Y0), (HZ + PLINTH_OUT, PLINTH_Y0)], lw=0.6, z=1)
    profW = gorge_profile("W")
    ax.plot([z for z, y in profW], [y for z, y in profW], color=NOTE, lw=0.6, ls=(0, (3, 2)), zorder=1)
    for r in M["recesses"]:
        if r["wall"] != "E":
            continue
        pts = [(r["z0"], r["y0a"]), (r["z1"], r["y0b"]), (r["z1"], r["y0b"] + r["h"]), (r["z0"], r["y0a"] + r["h"])]
        _poly(ax, pts, fc="#151c21", ec=EDGE, lw=0.4, z=2)
        if r["kind"] in ("veranda", "arcade"):
            ax.plot([r["z0"] + 1, r["z1"] - 1], [r["y0a"] + 2.5, r["y0b"] + 2.5], color=SHOP, lw=2, zorder=3, solid_capstyle="butt")
        if r["kind"] == "diagonal":
            n = int(abs(r["z1"] - r["z0"]) / 10.2)
            _zig(ax, (r["z0"], r["y0a"]), (r["z1"], r["y0b"]), max(1, n), lw=0.7, z=3)
    # gorge flats: tall loggia slots (homes) between L4 and L6 at a few places
    for zc in (-90, -60, 20, 80, 100):
        for y in (262, 340, 370):
            if hill_top_at_gorge(zc) > y + 14 and not any(r["wall"] == "E" and r["z0"] <= zc <= r["z1"] and
                                                          min(r["y0a"], r["y0b"]) - 2 <= y <= max(r["y0a"], r["y0b"]) + r["h"] + 2
                                                          for r in M["recesses"]):
                ax.add_patch(plt.Rectangle((zc - 2, y), 4, 11, fc=HOME, ec="none", zorder=3))
    # lifts (east wall) in elevation, the west ones dashed
    for L in M["lifts"]:
        zc = L["at"][1]
        y0, y1 = L["stops"][0]["y"], L["stops"][1]["y"]
        east = L["at"][0] > 0
        ax.plot([zc, zc], [y0, y1], color=LIFT, lw=1.6, zorder=8, ls="-" if east else (0, (2, 2)))
        for yy in (y0, y1):
            ax.plot([zc], [yy], "o", color=LIFT, ms=3.6, zorder=8)
        ax.text(zc + (4 if east else -4), y1 + (10 if east else 26), L["id"] + ("" if east else " (west)"),
                color=TXT if east else NOTE, fontsize=7, ha="left" if east else "right", va="bottom", zorder=9)
    # palm house long section
    _poly(ax, [(ph["z0"], ph["y0"]), (ph["z1"], ph["y0"]), (ph["z1"], ph["crest_y"]), (ph["z0"], ph["crest_y"])],
          fc=GLASS, ec=GLASS_E, lw=0.9, alpha=0.55, z=4)
    for zz in range(int(ph["z0"]) + 16, int(ph["z1"]), 16):
        ax.plot([zz, zz], [ph["y0"], ph["crest_y"]], color=GLASS_E, lw=0.35, alpha=0.8, zorder=4)
    for k, zz in enumerate(range(int(ph["z0"]) + 12, int(ph["z1"]) - 6, 19)):
        hgt = 25 + (k * 7) % 6
        ax.plot([zz, zz], [ph["y0"], ph["y0"] + hgt], color=GARDEN, lw=1.1, zorder=5)
        ax.add_patch(plt.Circle((zz, ph["y0"] + hgt + 1), 4.2, fc=GARDEN, ec="none", zorder=5))
    ax.add_patch(plt.Rectangle((-20, ph["y0"]), 40, 1.6, fc=WATER, ec="none", zorder=5))
    ax.add_patch(plt.Rectangle((-232, ph["y0"] - 4), 274, 4, fc=SOLID, ec=EDGE, lw=0.6, zorder=4))
    # bridges cut (on the axis)
    for b in M["bridges"]:
        if b["id"] == "CB":
            continue
        ax.add_patch(plt.Rectangle((b["z0"], b["y"] - 3), b["z1"] - b["z0"], 3, fc=SOLID, ec=EDGE, lw=0.8, zorder=6))
        for zz in (b["z0"], b["z1"] - 0.6):
            ax.add_patch(plt.Rectangle((zz, b["y"]), 0.6, 1.2, fc=SOLID, ec=EDGE, lw=0.4, zorder=6))
        ax.add_patch(plt.Rectangle((b["z0"] + 0.6, b["y"]), 1.5, 1.4, fc=GARDEN, ec="none", zorder=6))
        ax.add_patch(plt.Rectangle((b["z1"] - 2.1, b["y"]), 1.5, 1.4, fc=GARDEN, ec="none", zorder=6))
        ax.text((b["z0"] + b["z1"]) / 2, b["y"] + (-6 if b["id"] != "B4S" else 8), b["id"], color=TXT, fontsize=6.8,
                ha="center", va="top" if b["id"] != "B4S" else "bottom", zorder=9)
    # city bridge (beyond, at x -36..-12) and the viaduct with the halt
    cb = [b for b in M["bridges"] if b["id"] == "CB"][0]
    ax.add_patch(plt.Rectangle((cb["z0"], cb["y"] - 3), cb["z1"] - cb["z0"], 3, fc="none", ec=TXT, lw=0.7, zorder=5))
    ax.text((cb["z0"] + cb["z1"]) / 2 + 20, cb["y"] - 12, "CITY BRIDGE to E1, %d m (beyond, x -36..-12)" % (cb["z1"] - cb["z0"]),
            color=NOTE, fontsize=6.8, ha="center", va="top")
    yh = M["rail"]["y"]
    ax.add_patch(plt.Rectangle((72, yh - 4), 72, 4, fc=SOLID, ec=EDGE, lw=0.8, zorder=6))
    ax.add_patch(plt.Rectangle((144, yh - 6), 760 - 144, 6, fc=SOLID, ec=EDGE, lw=0.6, zorder=5))
    ax.add_patch(plt.Rectangle((96, yh + 7.5), 48, 1.5, fc=SOLID, ec=EDGE, lw=0.5, zorder=6))
    for (px, pz) in M["rail"]["piers"]:
        ax.add_patch(plt.Rectangle((pz - 3, -150), 6, yh - 6 + 150, fc=SOLID, ec=EDGE, lw=0.4, zorder=1))
    # the train at the halt
    ax.add_patch(plt.Rectangle((74, yh), 68, 4.2, fc="#1b262d", ec=GLASS_E, lw=0.5, zorder=7))
    _zig(ax, (126, LY["L4"]), (144, yh), 7, lw=0.6)
    # the grid's row 1 lot (E1, beyond) and the casino ghost
    zg = M["site"]["grid_north_edge_z"]
    _poly(ax, [(zg, -160), (zg + 120, -160), (zg + 120, 412), (zg, 412)], fc="none", ec=NOTE, lw=0.7, z=1)
    ax.text(zg + 60, 418, "E1 (row 1), a 120 m city lot", color=NOTE, fontsize=7, ha="center", va="bottom")
    ax.plot([zg + 165, zg + 165, zg + 285, zg + 285], [-150, 721, 721, -150], color=NOTE, lw=0.7, ls=(0, (2, 3)), zorder=1)
    ax.text(zg + 225, 728, "casino tower 721 (ghost,\nfor scale, not at its place)", color=NOTE, fontsize=7, ha="center", va="bottom")
    # gate in elevation (cut on the axis)
    _poly(ax, [(g["z0"], g["y0"]), (g["z1"], g["y0"]), (g["z1"], g["parapet_top"]), (g["z0"], g["parapet_top"])], z=7)
    ax.add_patch(plt.Rectangle((g["z1"] - 0.2, g["y0"]), 1.2, 20, fc=GLASS_E, ec="none", zorder=8))
    ax.add_patch(plt.Rectangle((g["z0"], LY["L7"] - 0.5), 46, 1.0, fc=GARDEN, ec="none", zorder=8))
    # landmarks lettered
    for lm in M["landmarks"]:
        z, y = lm["point"][2], lm["point"][1]
        if lm["key"] in ("H", "J"):
            continue
        dy = {"A": 18, "B": 16, "C": -24, "D": 14, "E": 26, "F": 16, "G": 12, "I": 12}[lm["key"]]
        if lm["key"] == "E":
            z = z + 26
        ax.text(z, y + dy, lm["key"], color=GLASS_E, fontsize=9, ha="center", va="bottom", zorder=11, fontweight="bold")

    def lab2(z, y, s, ha="center", c=TXT, fs=7.5, va="center"):
        ax.text(z, y, s, color=c, fontsize=fs, ha=ha, va=va, zorder=10)
    lab2(250, 300, "NORTH HILL HALT  y 262, 72 m platforms", ha="left", fs=7.5)
    ax.annotate("", xy=(140, yh + 3), xytext=(248, 300), arrowprops=dict(arrowstyle="-", color=NOTE, lw=0.5))
    lab2(-86, 186, "THE PALM MARKET\ntwin vaults 2 x 38 m, crest 228", fs=7.5)
    lab2(-300, 580, "east gorge wall in elevation beyond (solid);\nwest hill outline dashed. Recesses: verandas\n"
                    "(shop line orange), arcades, stair halls,\nLONG STAIR diagonal (zigzag), speeder bay",
         ha="left", c=NOTE, fs=7)
    lab2(430, 286, "high line from the E|F canyon, y 262 ->", ha="left", c=NOTE, fs=7)
    lab2(zl + 2, 800, "B-B  long section on the gorge axis x 0 (looking east, south to the right)", ha="left", fs=10)
    lab2(-300, -100, "north mouth\n(open to the haze)", ha="left", c=NOTE, fs=7)
    _scalebar(ax, 700, 720)
    # legend
    lg_items = [("concrete (cut / beyond)", SOLID, EDGE), ("gardens", GARDEN, None), ("glass (palm house)", GLASS, GLASS_E),
                ("shopfronts", SHOP, None), ("homes", HOME, None), ("lifts, stops", LIFT, None), ("stairs", STAIRC, None),
                ("water", WATER, None)]
    for i, (t, c, e) in enumerate(lg_items):
        y = 680 - i * 22
        ax.add_patch(plt.Rectangle((700, y), 20, 9, fc=c, ec=e or "none", lw=0.6, alpha=0.55 if c == GLASS else 1, zorder=9))
        ax.text(728, y + 4.5, t, color=TXT, fontsize=7.5, va="center", zorder=9)
    for ext in ("svg", "png"):
        fig.savefig(path_base + "." + ext, facecolor=BG, bbox_inches="tight", pad_inches=0.15, dpi=150)
    plt.close(fig)


def draw_plan(path_base):
    plt = _mpl()
    M = MODEL
    fig = plt.figure(figsize=(15.6, 13.4), dpi=100, facecolor=BG)
    ax = fig.add_axes([0.02, 0.02, 0.96, 0.96], facecolor=BG)
    ax.set_aspect("equal")
    ax.axis("off")
    # plan: x right, z down (south at the bottom, as the city lies south)
    X = lambda x: x
    Z = lambda z: -z
    ax.set_xlim(-560, 560)
    ax.set_ylim(-500, 330)
    from matplotlib.patches import Rectangle, Polygon

    def R(r, fc, ec=EDGE, lw=0.6, alpha=1.0, z=2, hatch=None, ls="-"):
        ax.add_patch(Rectangle((r[0], -r[3]), r[1] - r[0], r[3] - r[2], fc=fc, ec=ec, lw=lw, alpha=alpha, zorder=z,
                               hatch=hatch, ls=ls))
    # tier outlines (contour lines of the steps)
    for h in ("W", "E"):
        R(hill_rect(h, -PLINTH_OUT), "none", ec=LAYER, lw=0.5, ls="--", z=1)
        for l in PROF[h]:
            r = lrect(h, l)
            tone = 0.0
            R(r, SOLID if l["main"] else "none", ec=EDGE if l["main"] else "#3b4c54", lw=0.7 if l["main"] else 0.35, z=2)
    # public floors coloured by level (lighter = higher), with their level
    lvl_col = {80.0: "#263038", 144.0: "#2b3740", 244.0: "#34434c", 316.0: "#3a4a53", 412.0: "#41525b", 480.0: "#4a5c65"}
    for f in M["floors"]:
        if f["kind"] in ("promenade", "summit", "veranda", "terrace", "halt", "hall") and f["id"] not in ("PH",):
            for r in f["rects"]:
                R(r, lvl_col.get(f["y"], "#3a4a53"), ec=EDGE, lw=0.5, z=3 if f["kind"] != "veranda" else 4)
    # palm house glass
    ph = M["palm_house"]
    for v in ph["vaults"]:
        R((v["xc"] - v["half_width"], v["xc"] + v["half_width"], ph["z0"], ph["z1"]), GLASS, ec=GLASS_E, lw=0.9, alpha=0.55, z=5)
        for zz in range(int(ph["z0"]) + 16, int(ph["z1"]), 16):
            ax.plot([v["xc"] - v["half_width"], v["xc"] + v["half_width"]], [-zz, -zz], color=GLASS_E, lw=0.3, alpha=0.7, zorder=5)
    R((-20, 20, -10, 10), WATER, ec="none", z=6)
    # bridges (on top), the halt, viaduct
    ax.add_patch(Rectangle((-5, -560), 10, 560 - 144, fc="#1b262d", ec=EDGE, lw=0.6, zorder=7))
    items = [(b["y"], "b", b) for b in M["bridges"]] + [(M["rail"]["y"], "h", None)]
    for k, (y, kind, b) in enumerate(sorted(items, key=lambda t: t[0])):
        zo = 7.2 + 0.1 * k
        if kind == "h":
            for r in [f for f in M["floors"] if f["id"] == "HALT"][0]["rects"]:
                R(r, lvl_col[244.0], ec=TXT, lw=0.7, z=zo)
            ax.add_patch(Rectangle((-2.1, -142), 4.2, 68, fc="#1b262d", ec=GLASS_E, lw=0.6, zorder=zo + 0.05))
        else:
            R((b["x0"], b["x1"], b["z0"], b["z1"]), lvl_col.get(b["y"], "#3a4a53"), ec=TXT, lw=0.8, z=zo)
    for b in M["bridges"]:
        if b["id"] == "B4M":
            continue
        ax.text((b["x0"] + b["x1"]) / 2 if b["id"] != "CB" else b["x0"] - 4, -(b["z0"] + b["z1"]) / 2 if b["id"] != "CB" else -280,
                "%s %d" % (b["id"], b["y"]), color=TXT, fontsize=6.6, ha="center" if b["id"] != "CB" else "right", va="center",
                zorder=12, bbox=dict(fc=BG, ec="none", pad=0.4, alpha=0.7))
    # gate
    g = M["temple"]
    R((g["x0"], g["x1"], g["z0"], g["z1"]), "none", ec=TXT, lw=1.4, z=9.5, ls="--")
    ax.text(10, 15, "GATE above (412-481, roof garden L7)", color=TXT, fontsize=6.3, ha="center", va="bottom", zorder=12,
            bbox=dict(fc=BG, ec="none", pad=0.3, alpha=0.75))
    ax.text(0, -6, "B4M 244 bridge cafe", color=TXT, fontsize=6.3, ha="center", va="top", zorder=12,
            bbox=dict(fc=BG, ec="none", pad=0.3, alpha=0.75))
    for t in M["tiers"]:
        if t["kind"] in ("pylon", "pavilion"):
            R(t["bottom"], SOLID, ec=TXT, lw=0.6, z=9)
    # shops
    for sr in M["shops"]:
        (x0, z0), (x1, z1) = sr["p0"], sr["p1"]
        ax.plot([x0, x1], [-z0, -z1], color=SHOP, lw=2.0, zorder=10, solid_capstyle="butt")
    # gardens: planters as olive strips along the floor edges, summit lawns as blocks
    for gd in M["gardens"]:
        r = gd["rect"]
        k = gd["kind"]
        if gd.get("private"):
            continue
        if k.startswith("edge planter"):
            f = _floor(gd["floor"])
            h = f["hill"]
            # outer edge of the strip
            if r[1] - r[0] > r[3] - r[2]:
                zz = r[3] - 2.4 if r[3] > 0 else r[2]
                R((r[0], r[1], zz, zz + 2.4), GARDEN, ec="none", z=6)
            else:
                xx = r[0] if h == "W" else r[1] - 2.4
                R((xx, xx + 2.4, r[2], r[3]), GARDEN, ec="none", z=6)
        elif k.startswith("lip planter"):
            f = _floor(gd["floor"])
            xx = -GX - 2 if f["wall"] == "W" else GX
            R((xx, xx + 2, r[2], r[3]), GARDEN, ec="none", z=6)
        elif "lawn" in k:
            R((r[0] + 4, r[1] - 4, r[2] + 4, r[3] - 4), GARDEN, ec="none", alpha=0.75, z=6)
        elif k.startswith("palm beds"):
            for zz in range(int(r[2]) + 14, int(r[3]) - 10, 30):
                for xx in (-34, -14, 6, 26):
                    if abs(zz) < 18 and -20 < xx < 20:
                        continue
                    R((xx, xx + 8, zz, zz + 16), GARDEN, ec="none", alpha=0.9, z=6)
        elif k.startswith("planter troughs"):
            R((r[0], r[1], r[2], r[2] + 1.5), GARDEN, ec="none", z=9)
            R((r[0], r[1], r[3] - 1.5, r[3]), GARDEN, ec="none", z=9)
    # stairs: hatched bands
    for st in M["stairs"]:
        if st["kind"].startswith("stair band"):
            (xa, ya, za), (xb, yb, zb) = st["pa"], st["pb"]
            face = st["band"][1]
            if face in "SN":
                R((xa - BAND_W / 2, xa + BAND_W / 2, min(za, zb) - 9, max(za, zb) + 9), "none", ec=STAIRC, lw=0.6, z=11, hatch="////")
            else:
                R((min(xa, xb) - 9, max(xa, xb) + 9, za - BAND_W / 2, za + BAND_W / 2), "none", ec=STAIRC, lw=0.6, z=11, hatch="////")
    for d in M["diagonals"]:
        s = -1 if d["wall"] == "W" else 1
        za, zb = sorted((d["z_foot"], d["z_head"]))
        R((min(s * GX, s * (GX + 14)), max(s * GX, s * (GX + 14)), za, zb), "none", ec=STAIRC, lw=0.6, z=11, hatch="---")
        ax.annotate("", xy=(s * (GX + 7), -d["z_head"]), xytext=(s * (GX + 7), -d["z_foot"]),
                    arrowprops=dict(arrowstyle="->", color=STAIRC, lw=0.8), zorder=12)
    for side, s in (("W", -1), ("E", 1)):
        R((min(s * GX, s * (GX + 14)), max(s * GX, s * (GX + 14)), 126, 144), "none", ec=STAIRC, lw=0.6, z=11, hatch="xxx")
    # lifts
    for L in M["lifts"]:
        x, z = L["at"]
        ax.plot([x], [-z], "s", color=LIFT, ms=6, zorder=13)
        ax.text(x + (-62 if x < 0 else 62), -z, "lift %s\n%s-%s" % (L["id"], L["stops"][0]["floor"], L["stops"][1]["floor"]),
                color=LIFT, fontsize=6.3, ha="right" if x < 0 else "left", va="center", zorder=13,
                bbox=dict(fc=BG, ec="none", pad=0.4, alpha=0.85))
        ax.plot([x, x + (-60 if x < 0 else 60)], [-z, -z], color=LIFT, lw=0.5, zorder=13)
    # berths
    for b in M["berths"]:
        R(b["rect"], "none", ec=GLASS_E, lw=0.8, z=12, ls=":")
        r = b["rect"]
        ax.text((r[0] + r[1]) / 2, -(r[2] + r[3]) / 2, "P", color=GLASS_E, fontsize=7, ha="center", va="center", zorder=12)
    # level labels on the south face
    for h, s in (("W", -1), ("E", 1)):
        for l in PROF[h]:
            if l["main"] and not l.get("summit"):
                zc = HZ - (l["i0"] + l["i1"]) / 2
                ax.text(s * (HX - l["o0"] - 4), -(zc), l["name"], color=NOTE, fontsize=6.3,
                        ha="right" if s > 0 else "left", va="center", zorder=12)
    # landmarks
    for lm in M["landmarks"]:
        x, y, z = lm["point"]
        off = {"A": (-62, 0), "B": (30, -8), "C": (-62, 30), "D": (-58, 10), "E": (-62, -6), "F": (75, 20), "G": (62, 0),
               "H": (0, -14), "I": (52, 20), "J": (0, -14)}[lm["key"]]
        ax.text(x + off[0], -z + off[1], lm["key"], color=GLASS_E, fontsize=10, fontweight="bold", ha="center", va="center", zorder=14)
    # the grid edge, E1/F1 lots
    zg = M["site"]["grid_north_edge_z"]
    for x0, nm in ((-135, "E1"), (15, "F1")):
        R((x0, x0 + 120, zg, zg + 120), "none", ec=NOTE, lw=0.6, z=1)
        ax.text(x0 + 60, -(zg + 60), nm + " (city lot, 120 m)", color=NOTE, fontsize=7, ha="center", va="center")
    ax.text(0, -(zg + 6), "grid north edge (world d 465)", color=NOTE, fontsize=6.8, ha="center", va="bottom")
    ax.text(10, -(zg + 132), "E|F canyon: high line y 262 ->", color=NOTE, fontsize=6.8, ha="left", va="center")
    # legend + title + key
    ax.text(-555, 318, "THE CLEFT  plan of the public levels (south = city side at the bottom; floors lighter with height)",
            color=TXT, fontsize=10.5, ha="left", va="top")
    keys = ["%s  %s" % (lm["key"], lm["name"]) for lm in M["landmarks"]]
    for i, t in enumerate(keys):
        ax.text(400, 300 - i * 15, t, color=TXT, fontsize=7.2, ha="left", va="top")
    notes = ["bridges: B3N L3, B4S/B4M/B4N L4, B5S/B5N L5, B6S door gallery / B6N L6, CB city bridge",
             "hatched: outer stair bands (30 m, scissor flights, recessed); dashes + arrow: gorge diagonals L4->L5;",
             "crossed: halt stair halls; squares: lifts (two-stop); P: speeder berths; orange: shopfronts; olive: beds",
             "site: world centre x 150, d 820 (option A); local z = 820 - d"]
    for i, t in enumerate(notes):
        ax.text(-555, -478 + (3 - i) * 13 - 12, t, color=NOTE, fontsize=7.2, ha="left", va="bottom")
    _scalebar_plan = lambda: None
    ax.plot([380, 480], [-470, -470], color=TXT, lw=1.6, solid_capstyle="butt")
    for t in (0, 50, 100):
        ax.plot([380 + t, 380 + t], [-474, -466], color=TXT, lw=0.8)
    ax.text(430, -462, "100 m", color=TXT, fontsize=8, ha="center", va="bottom")
    ax.annotate("N", xy=(520, -420), xytext=(520, -460), color=TXT, fontsize=9, ha="center",
                arrowprops=dict(arrowstyle="->", color=TXT, lw=0.9))
    for ext in ("svg", "png"):
        fig.savefig(path_base + "." + ext, facecolor=BG, bbox_inches="tight", pad_inches=0.15, dpi=100)
    plt.close(fig)


if __name__ == "__main__":
    ok, _ = validate()
    os.makedirs(OUT, exist_ok=True)
    draw_section(os.path.join(OUT, "cleft_section"))
    draw_plan(os.path.join(OUT, "cleft_plan"))
    print("wrote", os.path.join(OUT, "cleft_section.png"), os.path.join(OUT, "cleft_plan.png"))
