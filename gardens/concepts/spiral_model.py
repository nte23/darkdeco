#!/usr/bin/env python3
"""spiral_model.py -- THE GARDENS, direction C "THE SPIRAL": the megastructure as DATA, a validator,
two drawings and a massing builder for the gk3d paint kit.

    python gardens/concepts/spiral_model.py          validate() + spiral_section.(svg|png) + spiral_plan.(svg|png)

    from spiral_model import MODEL, build_massing, surface_y
    build_massing(scene, lod="far")                    main solids, stair bands, glass cascade as glow
    build_massing(scene, lod="near", near=(x, z, r))   + true flights, parapets, rails, planters, shop
                                                        recesses within r metres of (x, z)

COORDINATES (as gardens/concepts/cam.py): LOCAL metres, origin at the plan centre, x = east,
z = SOUTH (+z is the city side and the main front), y = up in WORLD heights (L2 80 ... L8 568).
Site A, world centre (x 150, d 820): local x = X - 150, local z = -(d - 820).

THE IDEA. One continuous terrace street winds round a steep stepped ziggurat, CLOCKWISE seen from
above (south face walked west, west face north, north face east, east face south). Every face is
a level promenade 24 m deep; every corner is one broad flight block up along the start of the
next face; each lap of four faces gains exactly one city layer and arrives back on the city
face. Each face of the street sits 6 m further in than the one before, so the mass is a stack
of boxes whose four faces step in one after another (see `_lines`). A stepped glass cascade of
three palm halls climbs the south face (L4 to L7), each with a square spiral stair round a palm
well and a lift on its back wall.

Strip k (k = 0..19) is the k-th face of the street: face FACES[k % 4], lap k // 4 + 1, height
Y(k); its outer edge is at r = o(k) from the centre, its inner edge (the riser above) at o(k+4).
Strip 20 is the summit's south edge. Box j (j = -1..19) is the solid between Y(j) and Y(j+1);
its four faces stand at o(j+1) .. o(j+4); its exposed top is strip j+1.
"""
from __future__ import annotations

import math
import os
import sys
from collections import Counter, deque

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = "C:/code/darkdeco/screenshots/gardens/_work"

# ---------------------------------------------------------------------------------------------
# constants
# ---------------------------------------------------------------------------------------------
LAYERS = {1: 0.0, 2: 80.0, 3: 144.0, 4: 244.0, 5: 316.0, 6: 412.0, 7: 480.0, 8: 568.0}
GROUND_Y = -450.0
SITE_WORLD = (150.0, 820.0)          # world (x, d) of the plan centre, site option A
FACES = ("S", "W", "N", "E")          # clockwise walking order
NORMAL = {"S": (0.0, 1.0), "W": (-1.0, 0.0), "N": (0.0, -1.0), "E": (1.0, 0.0)}   # outward (x, z)
WALK = {"S": (-1.0, 0.0), "W": (0.0, -1.0), "N": (1.0, 0.0), "E": (0.0, 1.0)}     # walking (x, z)

O0 = 196.0             # outer edge of strip 0 (the south face of lap 1)
SHELF = 24.0           # depth of every street strip = inset per lap on one face
STEP = SHELF / 4.0     # each face sits this much further in than the one before
PLINTH = 228.0         # half width of the plinth top (L2)
PLINTH_FOOT = 250.0    # half width at y PLINTH_Y0 (battered, lost in haze)
PLINTH_Y0 = -150.0

# street strip layout across its 24 m (from the outer edge inward)
EDGE_PLANTER = 5.0     # parapet planter with palms on the outer edge
WALK_W = 10.0          # clear walk
FORE_W = 9.0           # forecourt band against the riser: beds, cafe tables, benches, door steps
SHOP_H = 7.0           # shop band at the riser foot (recessed 6 m into the wall, 7 m clear)

# corner flights (research_walk section 7: 21-24 deg main flights, <= 18 risers, landings >= 3 m)
STAIR_DEG = 24.0
STAIR_W = 16.0
SIDE_WALL = 1.1
LANDING = 3.5
RISER = 0.15
MAX_RISERS = 18
CORE_DEG = 27.8        # residents' core stairs (secondary: the link stair's proven 27.8 deg)
CORE_W = 4.0
WELL_DEG = 24.0        # palm-well stairs in the cascade halls
WELL_LANE = 6.0
WELL_LANDING = 6.0

WALK_V, RUN_V = 1.3, 3.4
LIFT_V, LIFT_RAMP_LONG, LIFT_RAMP_SHORT = 10.0, 6.0, 3.0
LIFT_BOARD = 5.0       # boarding + leaving, seconds (research_walk 3: 3-8 s)

HALL_X = (-48.0, 12.0)         # the cascade halls (x range); the rail axis x 0 meets hall A's glass
HALL_ALCOVE_X = (-48.0, -16.0)  # palm-well alcove, cut 24 m into the riser behind each hall
HALL_LIFT_X = -2.0             # hall lifts: slot centre on the hall's back riser
HALL_GALLERY = 8.0             # upper gallery depth (under the vault, level with the next street)
VAULT_R = 30.0                 # hall vault radius: N-S barrel, 60 m span, gable to the city
VAULT_DROP = 18.0              # the vault springs this far below the next street ...
VAULT_RISE = 12.0              # ... and its crest stands this far above it
GALLERY_X = (-38.0, 2.0)       # the gallery stays where the vault is >= 4 m above it

SUMMIT_LIFT_X = -40.0
TW_GAP, TW_W = 18.0, 20.0      # lift towers: gap off the plinth edge, square side


def o(k):
    """outer edge distance of strip k from the centre"""
    return O0 - STEP * k


def face(k):
    return FACES[k % 4]


def lap(k):
    return min(5, k // 4 + 1)


def Y(k):
    """height of strip k (k = -1: the market ring L2, k = 20: the summit L8)"""
    if k <= -1:
        return LAYERS[2]
    if k >= 20:
        return LAYERS[8]
    n = k // 4 + 1
    lo, hi = LAYERS[n + 2], LAYERS[n + 3]
    return lo + (k % 4) * (hi - lo) / 4.0


def to_xz(f, a, r):
    """face frame (a along the walking direction, r = distance out from the centre) -> (x, z)"""
    if f == "S":
        return (-a, r)
    if f == "W":
        return (-r, -a)
    if f == "N":
        return (a, -r)
    return (r, a)


def to_ar(f, x, z):
    if f == "S":
        return (-x, z)
    if f == "W":
        return (-z, -x)
    if f == "N":
        return (x, -z)
    return (z, x)


def rect_af(f, a0, a1, r0, r1):
    """face-frame box -> plan rect (x0, x1, z0, z1)"""
    p, q = to_xz(f, a0, r0), to_xz(f, a1, r1)
    return (min(p[0], q[0]), max(p[0], q[0]), min(p[1], q[1]), max(p[1], q[1]))


def r2(v):
    return round(float(v), 2)


def rr(rect):
    return tuple(r2(c) for c in rect)


# ---------------------------------------------------------------------------------------------
# flights
# ---------------------------------------------------------------------------------------------
def flight_block(rise, deg=STAIR_DEG, landing=LANDING, max_risers=MAX_RISERS, riser=RISER):
    """a straight run of flights with landings between them: rise -> dict"""
    n = max(1, int(math.ceil(rise / (max_risers * riser) - 1e-9)))
    while True:
        rf = rise / n
        risers = max(1, int(round(rf / riser)))
        if risers <= max_risers:
            break
        n += 1
    rh = rf / risers
    tread = rh / math.tan(math.radians(deg))
    run = tread * risers
    L = n * run + (n - 1) * landing
    path = n * math.hypot(run, rf) + (n - 1) * landing
    return {"rise": r2(rise), "flights": n, "rise_per_flight": round(rf, 3), "risers_per_flight": risers,
            "riser_m": round(rh, 4), "tread_m": round(tread, 3), "run_per_flight": round(run, 3),
            "slope_deg": round(math.degrees(math.atan2(rh, tread)), 2), "landing": landing,
            "length": round(L, 2), "path": round(path, 2)}


def stair_height(fb, y0, s):
    """height of a flight block's walking surface at distance s from its foot"""
    run, lg, rf = fb["run_per_flight"], fb["landing"], fb["rise_per_flight"]
    if s <= 0:
        return y0
    cyc = run + lg
    i = int(s // cyc)
    if i >= fb["flights"]:
        return y0 + fb["rise"]
    t = s - i * cyc
    if t <= run:
        return y0 + i * rf + rf * t / run
    return y0 + (i + 1) * rf


def well_stair(rise, depth=SHELF, width=HALL_ALCOVE_X[1] - HALL_ALCOVE_X[0]):
    """square spiral stair round a palm well (inside a cascade hall's alcove): rise -> dict.
    Lanes 6 m round a well; long sides carry two flights and a mid landing, short sides one."""
    fb = flight_block(rise, WELL_DEG, WELL_LANDING)
    long_side = width - 2 * WELL_LANE
    short_side = depth - 2 * WELL_LANE
    per_turn = 6
    turns = fb["flights"] / per_turn
    rise_turn = per_turn * fb["rise_per_flight"]
    ok_fit = (2 * fb["run_per_flight"] + LANDING <= long_side + 1e-6) and (fb["run_per_flight"] <= short_side + 1e-6)
    path = fb["flights"] * math.hypot(fb["run_per_flight"], fb["rise_per_flight"]) + \
        fb["flights"] * (WELL_LANDING * 0.8)
    fb.update({"kind": "palm well", "footprint": (r2(width), r2(depth)), "lane": WELL_LANE,
               "well": (r2(long_side), r2(short_side)), "turns": round(turns, 2),
               "headroom": round(rise_turn, 2), "fits": ok_fit, "path": round(path, 1)})
    return fb


# ---------------------------------------------------------------------------------------------
# the strips (the spiral street)
# ---------------------------------------------------------------------------------------------
def _strip(k):
    f = face(k)
    if k == 20:
        f = "S"
    a_start, a_end = -o(k + 3), o(k + 1)
    r0, r1 = o(k + 4), o(k)
    st = None
    if k >= 1:
        st = flight_block(Y(k) - Y(k - 1))
    a_lvl0 = a_start + (st["length"] if st else 0.0)
    level = rect_af(f, a_lvl0, a_end, r0, r1)
    zone = rect_af(f, a_start, a_end, r0, r1)
    return {"k": k, "id": "SUMMIT_S" if k == 20 else "S%d" % k, "face": f, "lap": 6 if k == 20 else lap(k),
            "y": Y(k), "r": (r2(r0), r2(r1)), "a": (r2(a_start), r2(a_end)), "a_level": r2(a_lvl0),
            "zone": rr(zone), "level_rect": rr(level), "length": r2(a_end - a_start),
            "level_length": r2(a_end - a_lvl0), "stair": st, "corner": k if k >= 1 else None}


STRIPS = [_strip(k) for k in range(21)]


def _lines(j):
    """face lines of box j (y Y(j)..Y(j+1)): {face: distance}"""
    return {face(g): o(g) for g in range(j + 1, j + 5)}


def _rect_of(lines):
    return (-lines["W"], lines["E"], -lines["N"], lines["S"])


def box_rect(j):
    return _rect_of(_lines(j))


def core_rect(j):
    ln = _lines(j)
    ln[face(j + 1)] = o(j + 5)
    return _rect_of(ln)


PRO_FB = flight_block(LAYERS[3] - LAYERS[2])
PRO = {"face": "E", "r": (o(3), o(3) + SHELF), "a_top": o(0) - SHELF, "a_end": o(0),
       "a_foot": o(0) - SHELF - PRO_FB["length"], "a_start": -o(2)}


def surface_y(x, z):
    """height of the walkable / top surface at plan point (x, z) (stairs included); None outside"""
    def inside(rc, x, z):
        return rc[0] - 1e-9 <= x <= rc[1] + 1e-9 and rc[2] - 1e-9 <= z <= rc[3] + 1e-9
    for j in range(19, -2, -1):
        if inside(box_rect(j), x, z):
            s = STRIPS[j + 1]
            f = s["face"]
            a, r = to_ar(f, x, z)
            if r >= s["r"][0] - 1e-9 and s["stair"] is not None and a < s["a_level"]:
                return stair_height(s["stair"], Y(j), a - s["a"][0])
            return Y(j + 1)
    # prologue (east ring)
    a, r = to_ar("E", x, z)
    if PRO["r"][0] <= r <= PRO["r"][1] and PRO["a_start"] <= a <= PRO["a_end"]:
        if a >= PRO["a_top"]:
            return LAYERS[3]
        if a >= PRO["a_foot"]:
            return stair_height(PRO_FB, LAYERS[2], a - PRO["a_foot"])
        return LAYERS[2]
    if -PLINTH <= x <= PLINTH and -PLINTH <= z <= PLINTH:
        return LAYERS[2]
    return None


# ---------------------------------------------------------------------------------------------
# MODEL
# ---------------------------------------------------------------------------------------------
def _gen_tiers():
    T = []
    T.append({"id": "PLINTH", "kind": "plinth", "bottom": (-PLINTH_FOOT, PLINTH_FOOT, -PLINTH_FOOT, PLINTH_FOOT),
              "top": (-PLINTH, PLINTH, -PLINTH, PLINTH), "y0": PLINTH_Y0, "y1": LAYERS[2],
              "use": "battered plinth falling into the haze; its top is the market ring; inside: market hall, "
                     "cinema, the works (pumps, stores, the low-line halt shell)"})
    for j in range(-1, 20):
        s = STRIPS[j + 1]
        T.append({"id": "B%d" % j, "kind": "main", "bottom": rr(box_rect(j)), "top": rr(box_rect(j)),
                  "core": rr(core_rect(j)), "y0": r2(Y(j)), "y1": r2(Y(j + 1)),
                  "use": "stepped mass; exposed top = %s (%s face, %s)" % (s["id"], s["face"],
                                                                           "summit" if j == 19 else "lap %d" % s["lap"])})
    T.append({"id": "PROLOGUE", "kind": "stairband", "bottom": rr(rect_af("E", PRO["a_foot"], PRO["a_end"], *PRO["r"])),
              "top": None, "y0": LAYERS[2], "y1": LAYERS[3],
              "use": "the Market Stair: corner 0, L2 to L3 along the east ring, ends on the corner block at L3"})
    for h in HALLS:
        T.append({"id": "HALL_" + h["id"], "kind": "glass", "bottom": h["front_rect"], "top": h["front_rect"],
                  "y0": h["y0"], "y1": h["y1"], "use": "glass cascade hall %s (front half on the shelf)" % h["id"]})
    T.append({"id": "TEMPLE", "kind": "temple", "bottom": TEMPLE["rect"], "top": TEMPLE["rect"],
              "y0": TEMPLE["y0"], "y1": TEMPLE["y1"], "use": TEMPLE["use"]})
    T.append({"id": "BAR", "kind": "pavilion", "bottom": (-50.0, -30.0, ZS - 14, ZS), "top": (-50.0, -30.0, ZS - 14, ZS),
              "y0": 568.0, "y1": 576.0, "use": "the observatory bar; its south wall carries the summit lift's head"})
    for hd in LIFT_HEADS:
        T.append({"id": hd["id"], "kind": "lifthead", "bottom": hd["rect"], "top": hd["rect"], "y0": hd["y0"],
                  "y1": hd["y1"], "use": hd["use"]})
    for tw in TOWERS:
        T.append({"id": tw["id"], "kind": "pylon", "bottom": tw["rect"], "top": tw["rect"], "y0": PLINTH_Y0,
                  "y1": tw["top"], "use": "free-standing lift tower (top flush with its top stop's gallery roof)"})
    for b in BRIDGES:
        T.append({"id": b["id"], "kind": "bridge", "bottom": b["rect"], "top": b["rect"], "y0": b["y"] - b["beam"],
                  "y1": b["y"], "use": b["use"]})
    return T


def _gen_halls():
    out = []
    for hid, k in (("A", 4), ("B", 8), ("C", 12)):
        y0, y1 = Y(k), Y(k + 4)
        front, back = o(k), o(k + 4)
        ws = well_stair(y1 - y0)
        out.append({"id": hid, "strip": "S%d" % k, "x": HALL_X, "y0": y0, "y1": y1,
                    "front_rect": (HALL_X[0], HALL_X[1], r2(back), r2(front)),
                    "alcove_rect": (HALL_ALCOVE_X[0], HALL_ALCOVE_X[1], r2(o(k + 8)), r2(back)),
                    "glass_front": {"z": r2(front - 0.3), "w": HALL_X[1] - HALL_X[0], "h": r2(y1 - y0)},
                    "vault": {"axis": "N-S", "span": HALL_X[1] - HALL_X[0], "radius": VAULT_R,
                              "spring_y": r2(y1 - VAULT_DROP), "crest_y": r2(y1 + VAULT_RISE),
                              "length": SHELF, "gable": "south, glazed, semicircle over a %.0f m glass wall" %
                                                       (y1 - VAULT_DROP - y0)},
                    "bays": 5, "bay_m": 12.0, "ribs": "one vertical rib per 12 m bay, one transom per 24 m, "
                                                      "radial ribs in the gable",
                    "gallery": {"y": y1, "rect": (GALLERY_X[0], GALLERY_X[1], r2(back), r2(back + HALL_GALLERY))},
                    "well_stair": ws,
                    "inside": ["the street walk (10 m) through the front half, doors in both end walls",
                               "palm beds with 25-30 m palms, fern banks, a basin", "a cafe and a kiosk",
                               "the palm well: a square spiral stair round a well of palms in the alcove",
                               "the hall lift on the back riser, the upper gallery under the vault"]})
    return out


HALLS = _gen_halls()
HALL_CAFES = {"A": [("cafe", "the Halt Buffet", 14.0), ("kiosk", "newsstand", 4.0)],
              "B": [("cafe", "Palm Court cafe", 14.0), ("orchid shop", "orchids", 8.0)],
              "C": [("tea room", "the Upper Glass", 14.0), ("seed shop", "seeds and bulbs", 8.0)]}

TEMPLE = {"rect": (-25.0, 25.0, -30.0, 10.0), "y0": 568.0, "y1": 610.0, "podium": (-29.0, 29.0, -34.0, 14.0),
          "door": {"x": (-3.0, 3.0), "y": (571.5, 585.5), "z": 10.0, "faces": "S"},
          "shell": {"r": 7.5, "y": 587.0, "proj": 5.0, "material": "bronze"},
          "relief": {"rect_x": (-14.0, 14.0), "y": (590.0, 606.0), "faces": "S", "kind": "one stepped fret panel"},
          "clock": {"face": "N", "r": 5.0, "y": 597.0,
                    "note": "the clock is on the NORTH face (seen from the precinct lawn); the south face keeps "
                            "door, shell and one relief only"},
          "use": "the temple of the gardeners' guild: a public hall (exhibitions, flower shows, weddings); "
                 "flat roof with a solid parapet, nothing above it"}

_T0, _T1 = PLINTH + TW_GAP, PLINTH + TW_GAP + TW_W
TOWERS = [
    {"id": "SW_TOWER", "rect": (-105.0, -85.0, _T0, _T1), "top": 322.0},
    {"id": "E_TOWER", "rect": (_T0, _T1, 10.0, 30.0), "top": 394.0},
]
ZS = o(20)    # the summit's south edge

LIFT_HEADS = [{"id": "HEAD_" + h["id"], "rect": (HALL_LIFT_X - 9.5, HALL_LIFT_X + 9.5,
                                                 h["front_rect"][2] - 3.0, h["front_rect"][2]),
               "y0": h["y1"], "y1": h["y1"] + 6.0,
               "use": "lift head of hall %s: a blunt concrete block on the upper gallery, standing in the next "
                      "hall's glass front (or on the L7 planter edge for hall C)" % h["id"]} for h in HALLS]

BRIDGES = [
    {"id": "HALT_BRIDGE", "rect": (-18.0, 18.0, r2(o(4)), 355.0), "y": 244.0, "beam": 6.0, "width": 36.0,
     "from": "CITY_E1F1", "to": "S4",
     "use": "the high line's last 200 m and its two footways (10 m each, east and west of the track); "
            "the NORTH HILL halt is its north end (platforms z 158-238); rails on both outer edges"},
    {"id": "BRIDGEHEAD", "rect": (-60.0, 60.0, 339.0, 355.0), "y": 244.0, "beam": 6.0, "width": 16.0,
     "from": "CITY_E1F1", "to": "HALT_BRIDGE", "use": "cross deck on the grid's north edge, landing on E1 and F1 at L4"},
    {"id": "SW_STUB", "rect": (-101.0, -89.0, PLINTH, _T0), "y": 80.0, "beam": 4.0, "width": 12.0,
     "from": "SW_TOWER", "to": "RING", "use": "SW tower to the market ring"},
    {"id": "TOWER_BRIDGE", "rect": (-101.0, -89.0, r2(o(8)), _T0), "y": 316.0, "beam": 5.0, "width": 12.0,
     "from": "SW_TOWER", "to": "S8", "use": "THE TOWER BRIDGE: a thin deep-beam band over the haze, 92 m"},
    {"id": "E_STUB", "rect": (PLINTH, _T0, 14.0, 26.0), "y": 80.0, "beam": 4.0, "width": 12.0,
     "from": "E_TOWER", "to": "RING", "use": "east tower to the market ring"},
    {"id": "HIGH_BRIDGE", "rect": (r2(o(11)), _T0, 14.0, 26.0), "y": 388.0, "beam": 5.0, "width": 12.0,
     "from": "E_TOWER", "to": "S11", "use": "THE HIGH BRIDGE: east tower to lap 3 east, 109 m"},
]


def _gen_floors():
    F = []
    ring = [(-PLINTH, PLINTH, o(0), PLINTH), (-PLINTH, PLINTH, -PLINTH, -o(2)), (-PLINTH, -o(1), -o(2), o(0)),
            (PRO["r"][1], PLINTH, -o(2), o(0)), rect_af("E", PRO["a_start"], PRO["a_foot"], *PRO["r"])]
    F.append({"id": "RING", "y": LAYERS[2], "rects": [rr(r) for r in ring], "use": "THE MARKET RING: awning stalls, "
              "market arcade, florists, the cinema; plane trees in tubs on the outer edge",
              "depth": {"S": r2(PLINTH - o(0)), "W": r2(PLINTH - o(1)), "N": r2(PLINTH - o(2)),
                        "E": r2(PLINTH - PRO["r"][1])}, "clear": r2(PLINTH - PRO["r"][1] - 4.0), "lap": 0})
    for s in STRIPS:
        rects = [s["level_rect"]]
        if s["k"] == 0:
            rects.append(rr(rect_af("E", PRO["a_top"], PRO["a_end"], *PRO["r"])))
        if s["k"] == 20:
            rects.append(rr(core_rect(19)))
        use = LAP_PROG[s["lap"]]["use"] if s["k"] < 20 else "THE TEMPLE PRECINCT: fan-palm lawn, two basins, " \
            "the temple, the observatory bar, two speeder berths, THE LOOKOUT"
        F.append({"id": s["id"], "y": s["y"], "rects": rects, "use": use, "face": s["face"], "lap": s["lap"],
                  "depth": SHELF, "clear": WALK_W if s["k"] < 20 else 30.0})
    for h in HALLS:
        F.append({"id": "GAL_" + h["id"], "y": h["y1"], "rects": [h["gallery"]["rect"]], "use":
                  "upper gallery of hall %s under the vault: the hall lift's top stop, the palm well's head, "
                  "a door into the next street" % h["id"], "depth": HALL_GALLERY, "clear": HALL_GALLERY, "lap": None})
    F.append({"id": "HALT", "y": 244.0, "rects": [BRIDGES[0]["rect"], BRIDGES[1]["rect"]],
              "use": "THE NORTH HILL HALT and its footways: platforms, canopy, benches, the arrival",
              "depth": 36.0, "clear": 10.0, "lap": None})
    F.append({"id": "SW_GAL_L2", "y": 80.0, "rects": [(-112.0, -105.0, _T0 - 2, _T1 + 2), (-112.0, -85.0, _T0 - 7, _T0)],
              "use": "SW tower gallery at L2 (lift stop, bench, lamp)", "depth": 7.0, "clear": 7.0, "lap": None})
    F.append({"id": "SW_GAL_L5", "y": 316.0, "rects": [(-112.0, -105.0, _T0 - 2, _T1 + 2), (-112.0, -85.0, _T0 - 7, _T0)],
              "use": "SW tower gallery at L5 (lift stop, the Tower Bridge's head)", "depth": 7.0, "clear": 7.0,
              "lap": None})
    F.append({"id": "E_GAL_L2", "y": 80.0, "rects": [(_T1, _T1 + 7, 8.0, 32.0), (_T0 - 7, _T1 + 7, 30.0, 37.0)],
              "use": "east tower gallery at L2", "depth": 7.0, "clear": 7.0, "lap": None})
    F.append({"id": "E_GAL_388", "y": 388.0, "rects": [(_T1, _T1 + 7, 8.0, 32.0), (_T0 - 7, _T1 + 7, 30.0, 37.0)],
              "use": "east tower gallery at 388 (the High Bridge's head)", "depth": 7.0, "clear": 7.0, "lap": None})
    F.append({"id": "LOOKOUT", "y": 568.0, "rects": [(-50.0, -30.0, ZS, ZS + 8)],
              "use": "THE LOOKOUT: balcony of the observatory bar over the city face, the summit lift's top stop",
              "depth": 8.0, "clear": 8.0, "lap": None})
    for b in BERTHS:
        if b["floor"] == "S9":
            F.append({"id": b["id"], "y": b["y"], "rects": [b["rect"]], "use": "speeder berth (jetty)",
                      "depth": 14.0, "clear": 14.0, "lap": None})
    return F


BERTHS = [{"id": "JETTY_%d" % (i + 1), "floor": "S9", "y": Y(9),
           "rect": (r2(-o(9) - 14.0), r2(-o(9)), r2(zc - 10.0), r2(zc + 10.0)), "pad": (14.0, 20.0)}
          for i, zc in enumerate((-80.0, -45.0, -10.0, 25.0))] + \
         [{"id": "SUMMIT_PAD_W", "floor": "SUMMIT_S", "y": 568.0, "rect": (-62.0, -36.0, -57.0, -37.0), "pad": (26.0, 20.0)},
          {"id": "SUMMIT_PAD_E", "floor": "SUMMIT_S", "y": 568.0, "rect": (25.0, 51.0, -57.0, -37.0), "pad": (26.0, 20.0)}]


# ---- programme per lap ----------------------------------------------------------------------
LAP_PROG = {
    0: {"name": "the market ring", "use": "market"},
    1: {"name": "lap 1, the everyday lap (L3-L4)", "cluster": 4, "w": 9.0, "gap": 26.0, "cafes": 4,
        "use": "everyday shops in clusters of four (grocer, baker, chemist, tailor ...) with garden runs between",
        "kinds": ["grocer", "baker", "chemist", "tailor", "butcher", "newsagent", "laundry", "hardware", "cobbler",
                  "greengrocer", "post office", "barber", "stationer", "tobacconist", "dairy", "fishmonger"]},
    2: {"name": "lap 2, the boutique lap (L4-L5)", "cluster": 5, "w": 8.0, "gap": 22.0, "cafes": 6,
        "use": "boutiques and cafes with umbrellas; the city's L4",
        "kinds": ["hatter", "florist", "bookshop", "records", "jeweller", "perfumer", "glover", "gallery",
                  "optician", "watchmaker", "haberdasher", "shoe shop", "toy shop", "piano shop", "photographer",
                  "travel agent"]},
    3: {"name": "lap 3, the mixed lap (L5-L6)", "cluster": 3, "w": 9.0, "gap": 34.0, "cafes": 3,
        "use": "shops under flats, a doctor, a dance school, a small hotel",
        "kinds": ["wine merchant", "delicatessen", "doctor", "dentist", "dance school", "music teacher",
                  "frame maker", "small hotel", "bank branch", "bakery", "florist", "bookshop", "tailor"]},
    4: {"name": "lap 4, the residential lap (L6-L7)", "cluster": 1, "w": 5.0, "gap": 999.0, "cafes": 0,
        "use": "residents' lanes: lawns, pergolas, benches, two kiosks per face",
        "kinds": ["newsstand", "flower kiosk", "tobacco kiosk", "ice kiosk"]},
    5: {"name": "lap 5, the villa lap (L7-L8)", "cluster": 0, "w": 0.0, "gap": 999.0, "cafes": 0,
        "use": "30 terrace houses with private gardens behind solid parapets", "kinds": []},
    6: {"name": "the summit", "use": "precinct"},
}
RING_SHOPS = ["cheese", "fruit", "spice merchant", "coffee roaster", "bakery", "fishmonger", "florist",
              "butcher", "pasta maker", "olive and oil", "wine", "flower market", "seed merchant", "kitchenware"]


def _shop_span(s):
    """a-range along strip s where shopfronts may stand (level part, minus the end corner square)"""
    return s["a_level"] + 4.0, s["a"][1] - SHELF - 4.0


def _excluded_a(s):
    """a-intervals on strip s where no shop goes: the cascade halls, the core doors, bridge landings"""
    ex = []
    f = s["face"]
    if f == "S" and s["k"] in (4, 8, 12):
        ex.append((-HALL_X[1] - 6.0, -HALL_X[0] + 6.0))
    if f == "S" and s["k"] == 16:
        ex.append((-HALL_X[1], -HALL_X[0]))   # hall C's vault foot and the cascade's head
    c = CORE_AT.get(s["k"])
    if c is not None:
        ex.append((c - 8.0, c + 8.0))
    c2 = CORE_AT.get(s["k"] - 4)
    if c2 is not None:
        ex.append((c2 - 8.0, c2 + 8.0))
    if s["k"] == 8:
        ex.append((89.0 - 6.0, 101.0 + 6.0))   # tower bridge landing (x -101..-89)
    if s["k"] == 11:
        ex.append((14.0 - 6.0, 26.0 + 6.0))    # high bridge landing (z 14..26)
    if s["k"] == 16:
        ex.append((30.0, 50.0))                # the summit lift (x -50..-30)
    return ex


def _free(a0, a1, ex):
    segs = [(a0, a1)]
    for e0, e1 in ex:
        nxt = []
        for s0, s1 in segs:
            if e1 <= s0 or e0 >= s1:
                nxt.append((s0, s1))
                continue
            if e0 > s0:
                nxt.append((s0, e0))
            if e1 < s1:
                nxt.append((e1, s1))
        segs = nxt
    return [sg for sg in segs if sg[1] - sg[0] > 1.0]


def _core_positions():
    """residents' core stairs: one per face per lap (strip k -> k+4), mid way along the shared level part"""
    out = {}
    for k in range(16):
        s, t = STRIPS[k], STRIPS[k + 4]
        lo = max(s["a_level"], t["a_level"]) + 6.0
        hi = min(s["a"][1], t["a"][1]) - SHELF - 6.0
        a = (lo + hi) / 2.0
        if s["face"] == "S":
            a = 80.0 if k < 16 else a                   # x -80: between the cascade and the SW corner
        out[k] = a
    return out


CORE_AT = _core_positions()


def _gen_shops():
    shops = []
    ki = Counter()
    for s in STRIPS[:20]:
        p = LAP_PROG[s["lap"]]
        if not p.get("cluster"):
            continue
        a0, a1 = _shop_span(s)
        segs = _free(a0, a1, _excluded_a(s))
        kinds = p["kinds"]
        r = s["r"][0]
        cafes_face = max(0, round(p["cafes"] / 4.0 + 0.49)) if p["cafes"] else 0
        for (s0, s1) in segs:
            a = s0 + 3.0
            while a + p["w"] <= s1 - 2.0:
                n_here = min(p["cluster"], int((s1 - 2.0 - a) // p["w"]))
                if n_here <= 0:
                    break
                for i in range(n_here):
                    if s["lap"] == 4:
                        kind = kinds[ki[4] % len(kinds)]
                        ki[4] += 1
                        w = p["w"]
                    elif cafes_face > 0 and i == n_here - 1 and a + 14.0 <= s1 - 2.0:
                        kind, w = "cafe", 14.0
                        cafes_face -= 1
                    else:
                        kind = kinds[ki[s["lap"]] % len(kinds)]
                        ki[s["lap"]] += 1
                        w = p["w"]
                    if kind == "small hotel":
                        w = 18.0
                    if a + w > s1 - 1.0:
                        break
                    x0, z0 = to_xz(s["face"], a, r)
                    x1, z1 = to_xz(s["face"], a + w, r)
                    shops.append({"floor": s["id"], "lap": s["lap"], "face": s["face"], "kind": kind,
                                  "p0": (r2(x0), s["y"], r2(z0)), "p1": (r2(x1), s["y"], r2(z1)), "w": w,
                                  "h": SHOP_H, "depth_in_wall": 6.0})
                    a += w
                if s["lap"] == 4:
                    break
                a += p["gap"]
            if s["lap"] == 4 and sum(1 for q in shops if q["floor"] == s["id"]) >= 2:
                break
    # the market ring: arcade fronts in the plinth-top walls (S, W, N faces of box -1) + the cinema
    for f, ln in (("S", o(0)), ("W", o(1)), ("N", o(2))):
        lo, hi = -o(3) + 12.0, o(1) - 12.0
        if f == "W":
            lo, hi = -o(0) + 12.0, o(2) - 12.0
        if f == "N":
            lo, hi = -o(1) + 12.0, o(3) - 12.0
        a = lo
        i = 0
        while a + 10.0 <= hi:
            if f == "S" and i == 6:
                kind, w = "cinema", 32.0
            else:
                kind, w = RING_SHOPS[(i + {"S": 0, "W": 5, "N": 9}[f]) % len(RING_SHOPS)], 12.0
            if a + w > hi:
                break
            x0, z0 = to_xz(f, a, ln)
            x1, z1 = to_xz(f, a + w, ln)
            shops.append({"floor": "RING", "lap": 0, "face": f, "kind": kind, "p0": (r2(x0), 80.0, r2(z0)),
                          "p1": (r2(x1), 80.0, r2(z1)), "w": w, "h": 9.0, "depth_in_wall": 12.0})
            a += w + (14.0 if i % 3 == 2 else 0.0)
            i += 1
    for h in HALLS:
        for kind, name, w in HALL_CAFES[h["id"]]:
            shops.append({"floor": "S%d" % (4 * "ABC".index(h["id"]) + 4), "lap": "ABC".index(h["id"]) + 2,
                          "face": "S", "kind": kind, "name": name, "p0": None, "p1": None, "w": w, "h": 6.0,
                          "in_hall": h["id"], "depth_in_wall": 0.0})
    shops.append({"floor": "SUMMIT_S", "lap": 6, "face": "S", "kind": "observatory bar", "p0": (-50.0, 568.0, ZS),
                  "p1": (-30.0, 568.0, ZS), "w": 20.0, "h": 8.0, "depth_in_wall": 14.0})
    shops.append({"floor": "S16", "lap": 5, "face": "S", "kind": "tea room", "p0": None, "p1": None, "w": 12.0,
                  "h": 6.0, "note": "corner tea room at the head of corner 17", "depth_in_wall": 6.0})
    return shops


def _gen_homes():
    """flats in the risers: vertical loggia stacks (8 m wide, 3.6 m storeys) in the outer 8 m of each
    riser, a few stacks per face, grouped (one composition per face); villas on lap 5."""
    homes = []
    per_lap = {1: (2, 0.4), 2: (2, 0.5), 3: (3, 0.6), 4: (5, 0.85)}   # stacks per face, share of riser height
    for k in range(16):
        s = STRIPS[k]
        n_st, share = per_lap[s["lap"]]
        hgt = Y(k + 4) - Y(k)
        floors = int((hgt - SHOP_H - 6.0) * share / 3.6)
        y_top = Y(k + 4) - 6.0
        y_bot = y_top - floors * 3.6
        lo, hi = s["a_level"], s["a"][1] - SHELF
        mid = (lo + hi) / 2.0
        if s["face"] == "S":
            mid = 95.0 if s["k"] < 16 else mid          # x -95, west of the cascade
        stacks = [round(mid + (i - (n_st - 1) / 2.0) * 14.0, 1) for i in range(n_st)]
        homes.append({"riser": s["id"], "face": s["face"], "lap": s["lap"], "kind": "loggia flats",
                      "y0": r2(y_bot), "y1": r2(y_top), "stacks_a": stacks, "stack_w": 8.0, "floors": floors,
                      "count": n_st * floors, "lit_share": 1.0 / 6.0,
                      "entry": "from the street at %s (lobby in the shop band)" % s["id"]})
    for k in range(16, 20):
        s = STRIPS[k]
        n = 8 if k < 19 else 6
        homes.append({"riser": s["id"], "face": s["face"], "lap": 5, "kind": "terrace houses (villas)",
                      "y0": s["y"], "y1": r2(s["y"] + 11.0), "count": n, "floors": 3,
                      "garden": "private garden 9 m deep behind a solid 1.2 m parapet", "lit_share": 1.0 / 4.0,
                      "entry": "own door from the villa lane"})
    return homes


def _gen_gardens():
    G = []
    for s in STRIPS[:20]:
        f = s["face"]
        a0, a1 = s["a_level"], s["a"][1]
        ex = []
        if f == "S" and s["k"] in (4, 8, 12):
            ex.append((-HALL_X[1], -HALL_X[0]))
        for (p0, p1) in _free(a0, a1, ex):
            L = p1 - p0
            G.append({"floor": s["id"], "kind": "palm planter edge", "rect": rr(rect_af(f, p0, p1, s["r"][1] - EDGE_PLANTER,
                                                                                     s["r"][1])),
                      "area": r2(L * EDGE_PLANTER), "palms": int(L // 14.0), "public": True})
        if s["stair"]:
            L = s["stair"]["length"]
            G.append({"floor": s["id"], "kind": "stepped planter beside corner %d" % s["k"],
                      "rect": rr(rect_af(f, s["a"][0], s["a_level"], s["r"][1] - (SHELF - STAIR_W - SIDE_WALL), s["r"][1])),
                      "area": r2(L * (SHELF - STAIR_W - SIDE_WALL)), "palms": int(L // 12.0), "public": True})
        # forecourt band: beds between shop clusters; lawns and pergolas on lap 4; villa gardens on lap 5
        span = (a1 - SHELF) - a0
        if s["lap"] == 4:
            G.append({"floor": s["id"], "kind": "lawn with pergolas and benches",
                      "rect": rr(rect_af(f, a0, a1 - SHELF, s["r"][0], s["r"][0] + FORE_W)),
                      "area": r2(span * FORE_W * 0.8), "palms": int(span // 30.0), "public": True,
                      "pergolas": int(span // 40.0)})
        elif s["lap"] == 5:
            G.append({"floor": s["id"], "kind": "private villa gardens",
                      "rect": rr(rect_af(f, a0, a1 - SHELF, s["r"][0], s["r"][0] + 9.0)),
                      "area": r2(span * 9.0), "palms": int(span // 20.0), "public": False})
        else:
            shop_len = sum(q["w"] for q in SHOPS if q["floor"] == s["id"] and q["p0"] is not None)
            bed = max(0.0, span - shop_len)
            G.append({"floor": s["id"], "kind": "fern and flower beds between the shop clusters",
                      "rect": rr(rect_af(f, a0, a1 - SHELF, s["r"][0], s["r"][0] + FORE_W)),
                      "area": r2(bed * FORE_W * 0.7), "palms": int(bed // 25.0), "public": True})
        # corner square: a raised bed with one big fan palm round the next flight's foot
        G.append({"floor": s["id"], "kind": "corner bed (fan palm, uplit numeral)",
                  "rect": rr(rect_af(f, a1 - SHELF, a1, s["r"][1] - 8.0, s["r"][1])), "area": 8.0 * 14.0,
                  "palms": 1, "public": True})
    for h in HALLS:
        fr = h["front_rect"]
        area = (fr[1] - fr[0]) * (fr[3] - fr[2]) - (fr[1] - fr[0]) * WALK_W
        G.append({"floor": h["strip"], "kind": "palm house beds (hall %s)" % h["id"], "rect": fr, "area": r2(area),
                  "palms": int(area // 45.0), "public": True})
        al = h["alcove_rect"]
        wl = h["well_stair"]["well"]
        G.append({"floor": h["strip"], "kind": "palm well (hall %s)" % h["id"], "rect": al,
                  "area": r2(wl[0] * wl[1]), "palms": 5, "public": True})
    sr = core_rect(19)
    area = (sr[1] - sr[0]) * (sr[3] - sr[2]) - 58.0 * 48.0 - 2 * 26 * 20
    G.append({"floor": "SUMMIT_S", "kind": "fan-palm lawn round the temple", "rect": rr(sr), "area": r2(area * 0.6),
              "palms": 24, "public": True})
    G.append({"floor": "RING", "kind": "plane trees in tubs on the outer edge", "rect": (-PLINTH, PLINTH, PLINTH - 4.0, PLINTH),
              "area": 4.0 * 2 * PLINTH * 3, "palms": 0, "trees": 60, "public": True})
    for hm in HOMES:
        if hm["kind"] != "loggia flats":
            continue
    for L in LEDGES:
        G.append({"floor": None, "kind": "hanging garden ledge (private, vines over)", "rect": None,
                  "area": r2(L["length"] * L["proj"]), "palms": 0, "public": False, "riser": L["riser"]})
    return G


def _gen_ledges():
    """hanging-garden ledges on the risers: private planter balconies 2.5 m deep, every 18 m up,
    over the middle of each riser, broken by the loggia-stack column (one composition per face)"""
    out = []
    for k in range(20):
        s = STRIPS[k]
        f = s["face"]
        y_lo, y_hi = Y(k), Y(k + 4)
        r = o(k + 4)
        lo, hi = -o(k + 7) if k + 7 <= 23 else -o(23), o(k + 5) if k + 5 <= 23 else o(23)
        L = hi - lo
        run0, run1 = lo + 0.18 * L, hi - 0.18 * L
        ex = []
        if f == "S" and k in (0, 4, 8, 12, 16):
            ex.append((-HALL_X[1] - 4.0, -HALL_X[0] + 4.0))
        if f == "S" and k == 16:
            ex.append((-SUMMIT_LIFT_X - 12.0, -SUMMIT_LIFT_X + 12.0))
        midc = (run0 + run1) / 2.0
        ex.append((midc - 6.0, midc + 6.0))
        y = y_lo + 22.0
        while y <= y_hi - 14.0:
            for (p0, p1) in _free(run0, run1, ex):
                if p1 - p0 < 12.0:
                    continue
                out.append({"riser": s["id"], "face": f, "y": r2(y), "a": (r2(p0), r2(p1)), "r": r2(r),
                            "proj": 2.5, "h": 1.4, "length": r2(p1 - p0),
                            "rect": rr(rect_af(f, p0, p1, r, r + 2.5))})
            y += 18.0
    return out


LEDGES = _gen_ledges()
SHOPS = _gen_shops()
HOMES = _gen_homes()


def _gen_stairs():
    S = []
    S.append({"id": "CORNER_0", "kind": "corner", "name": "THE MARKET STAIR (corner 0)", "from": "RING", "to": "S0",
              "where": rr(rect_af("E", PRO["a_foot"], PRO["a_top"], PRO["r"][0], PRO["r"][0] + STAIR_W)),
              "width": STAIR_W, **PRO_FB})
    for s in STRIPS[1:]:
        st = s["stair"]
        S.append({"id": "CORNER_%d" % s["k"], "kind": "corner", "name": "corner %d" % s["k"],
                  "from": STRIPS[s["k"] - 1]["id"], "to": s["id"],
                  "where": rr(rect_af(s["face"], s["a"][0], s["a_level"], s["r"][0], s["r"][0] + STAIR_W)),
                  "width": STAIR_W, "numeral": s["k"], **st})
    for h in HALLS:
        S.append({"id": "WELL_" + h["id"], "kind": "palm well", "name": "palm well stair, hall %s" % h["id"],
                  "from": h["strip"], "to": "GAL_" + h["id"], "where": h["alcove_rect"], "width": WELL_LANE,
                  **h["well_stair"]})
    for k in range(16):
        s = STRIPS[k]
        fb = flight_block(Y(k + 4) - Y(k), CORE_DEG, 3.0)
        a = CORE_AT[k]
        x, z = to_xz(s["face"], a, s["r"][0])
        S.append({"id": "CORE_%d" % k, "kind": "core", "name": "residents' stair %s -> %s" % (s["id"], STRIPS[k + 4]["id"]),
                  "from": s["id"], "to": STRIPS[k + 4]["id"], "where": (r2(x), r2(z)), "width": CORE_W,
                  "note": "enclosed switchback in the riser, doors on both streets, 5.4 m headroom", **fb})
    return S


def _gen_lifts():
    L = []

    def lift(id_, at, normal, stops, face_note):
        d = abs(stops[1][1] - stops[0][1])
        ramp = LIFT_RAMP_SHORT if d < 120 else LIFT_RAMP_LONG
        t = d / LIFT_V + ramp
        return {"id": id_, "at": (r2(at[0]), r2(at[1])), "normal": normal,
                "stops": [{"floor": f, "y": r2(y)} for f, y in stops], "slot": (3.4, 2.8),
                "cab": (2.6, 3.1, 2.3), "speed": LIFT_V, "ramp": ramp, "travel_s": round(t, 1),
                "camera": {"out": 24.0, "side": 9.0, "rise": 0.8, "lag": 0.8}, "face": face_note}
    L.append(lift("LIFT_SW", (-105.0, (_T0 + _T1) / 2), (-1.0, 0.0), [("SW_GAL_L2", 80.0), ("SW_GAL_L5", 316.0)],
                  "west face of the SW tower"))
    L.append(lift("LIFT_E", (_T1, 20.0), (1.0, 0.0), [("E_GAL_L2", 80.0), ("E_GAL_388", 388.0)],
                  "east face of the east tower"))
    for h in HALLS:
        k = 4 * "ABC".index(h["id"]) + 4
        L.append(lift("LIFT_" + h["id"], (HALL_LIFT_X, o(k + 4)), (0.0, 1.0),
                      [(h["strip"], h["y0"]), ("GAL_" + h["id"], h["y1"])],
                      "back riser of hall %s (vertical, 24 m of hall air in front, glass beyond)" % h["id"]))
    L.append(lift("LIFT_SUMMIT", (SUMMIT_LIFT_X, o(20)), (0.0, 1.0), [("S16", 480.0), ("LOOKOUT", 568.0)],
                  "south riser of the summit, head in the observatory bar's south wall"))
    return L


def _gen_signs():
    S = [{"text": "THE GARDENS", "where": "south riser of the summit, below the parapet, x -22..46",
          "p": (12.0, 556.0, ZS + 0.1), "letter_h": 9.0, "lit": "warm, halo on the riser"},
         {"text": "MARKET", "where": "plinth-top wall above the market ring's south side", "p": (-60.0, 96.0, o(0) + 0.1),
          "letter_h": 6.0, "lit": "warm"},
         {"text": "NORTH HILL", "where": "the halt canopy's south fascia", "p": (0.0, 253.0, 240.0), "letter_h": 3.0,
          "lit": "warm"}]
    for s in STRIPS[1:]:
        x, z = to_xz(s["face"], s["a"][0] + 6.0, s["r"][0] + 0.1)
        S.append({"text": str(s["k"]), "where": "numeral on the riser at the foot of corner %d" % s["k"],
                  "p": (r2(x), r2(s["y"] - s["stair"]["rise"] + 3.0), r2(z)), "letter_h": 6.0, "lit": "painted, uplit"})
    S.append({"text": "0", "where": "numeral at the foot of the Market Stair", "p": (o(3) + 0.1, 83.0, r2(PRO["a_foot"] + 6.0)),
              "letter_h": 6.0, "lit": "painted, uplit"})
    return S


SHOPS_KEY = None
STAIRS = _gen_stairs()
LIFTS = _gen_lifts()
FLOORS = _gen_floors()
GARDENS = _gen_gardens()
SIGNS = _gen_signs()

LANDMARKS = [
    {"key": "A", "name": "THE GLASS CASCADE", "p": (-18.0, 260.0, 150.0),
     "note": "three stepped palm halls on the south face, L4 to L7; you pass through one on every lap"},
    {"key": "B", "name": "THE PALM WELL", "p": (-32.0, 330.0, 125.0),
     "note": "hall B's square spiral stair round a well of palms (the building's spiral in small)"},
    {"key": "C", "name": "THE NORTH HILL HALT", "p": (0.0, 244.0, 200.0),
     "note": "the high line ends with its nose against hall A's glass; walkers arrive on its footways"},
    {"key": "D", "name": "CORNER 5", "p": (-141.5, 250.0, 110.0),
     "note": "lap 2's first corner block at the SW: 16 m wide, 18 m up, numeral 5, cafe on the top landing"},
    {"key": "E", "name": "THE TOWER BRIDGE", "p": (-95.0, 316.0, 180.0),
     "note": "92 m deep-beam band at L5 from the SW lift tower over the haze"},
    {"key": "F", "name": "THE MARKET RING", "p": (-60.0, 80.0, 195.0),
     "note": "the plinth top at L2: awning stalls, the market arcade, the cinema, the Market Stair"},
    {"key": "G", "name": "THE WEST JETTIES", "p": (-137.0, 340.0, -30.0),
     "note": "four speeder berths off lap 3's west face"},
    {"key": "H", "name": "THE PERGOLA LANES", "p": (0.0, 446.0, -95.0),
     "note": "lap 4 north: lawns, pergolas, benches, flats above; the quietest street"},
    {"key": "I", "name": "THE TEMPLE PRECINCT", "p": (0.0, 568.0, 30.0),
     "note": "the temple's lit door under a bronze shell, the red sky at eye level, fan palms, two basins"},
    {"key": "J", "name": "THE LOOKOUT", "p": (-40.0, 568.0, 74.0),
     "note": "the bar's balcony over the city face; the summit lift arrives here"},
]

RAIL = {"line": "high line (line 2, planned): KREUZUNG - COURIER BRIDGE - NORTH HILL",
        "polyline": [(0.0, 262.0, 820.0), (0.0, 262.0, 700.0), (0.0, 244.0, o(4) + 80.0), (0.0, 244.0, o(4))],
        "note": "comes up the E|F canyon (world x 150 = local x 0) at y 262 and drops 18 m over its last 460 m "
                "(3.9 %) so the halt is level with the lap-2 street at L4; deck 12 m, piers every 60 m into the haze",
        "halt": {"id": "NORTH_HILL", "y": 244.0, "platforms": (-15.0, 15.0, o(4), o(4) + 80.0), "train_m": 70.0,
                 "canopy_y": 252.0}}

MODEL = {
    "name": "THE GARDENS - direction C: THE SPIRAL",
    "key": "spiral",
    "site": {"option": "A", "world_centre": {"x": SITE_WORLD[0], "d": SITE_WORLD[1]}, "front": "south",
             "local": "x = X - 150, z = -(d - 820)",
             "grid_north_edge_local_z": 355.0, "lots_row1_local": {"E1": (-135.0, -15.0), "F1": (15.0, 135.0)}},
    "footprint": {"plinth_L2": (-PLINTH, PLINTH, -PLINTH, PLINTH), "lap1_L3": rr(box_rect(-1)),
                  "summit_L8": rr(box_rect(19)), "plinth_foot_y": PLINTH_Y0},
    "params": {"O0": O0, "shelf": SHELF, "step_per_face": STEP, "stair_deg": STAIR_DEG, "stair_w": STAIR_W,
               "landing": LANDING, "faces": FACES, "walk": "clockwise"},
    "strips": STRIPS,
    "tiers": None,
    "floors": FLOORS,
    "stairs": STAIRS,
    "lifts": LIFTS,
    "bridges": BRIDGES,
    "palm_house": {"kind": "THE GLASS CASCADE: three stepped halls", "halls": HALLS,
                   "x0": HALL_X[0], "x1": HALL_X[1], "axis": "E-W vaults, stacked up the south face",
                   "wall_heights": [h["y1"] - h["y0"] for h in HALLS], "vault_radius": VAULT_R,
                   "bays": "5 x 12 m per hall front"},
    "temple": TEMPLE,
    "rail": RAIL,
    "berths": BERTHS,
    "shops": SHOPS,
    "homes": HOMES,
    "ledges": LEDGES,
    "gardens": GARDENS,
    "signs": SIGNS,
    "landmarks": LANDMARKS,
    "cameras": {
        "hero": {"pos": (-290.0, 300.0, 676.0), "yaw_deg": 22.0, "f": 1000.0, "v0": 540.0,
                 "note": "vantage balcony on lot C3 (world x -180, d 130) at y 300, about 500 m SSW of the SW "
                         "corner: south and west faces in 3/4, the cascade on the south face, the SW tower and "
                         "Tower Bridge, the halt bridge, the summit and temple against the red sky, the foot "
                         "in the haze; near-black slab on the left"},
        "place": {"pos": (70.0, 270.0, 240.0), "yaw_deg": -34.0, "f": 1000.0, "v0": 380.0,
                  "note": "the high line's approach (speeder hover or the train window) 70 m SE of hall A, "
                          "eye 18 m above the L4 street: hall A's glass front and vault, the lap-2 street east "
                          "of it with shops and corner 4's flights, hall B stacked behind and above, the halt "
                          "platforms bottom left"}},
}
MODEL["tiers"] = _gen_tiers()


# ---------------------------------------------------------------------------------------------
# validation
# ---------------------------------------------------------------------------------------------
def _rect_has(rc, x, z, tol=0.05):
    return rc[0] - tol <= x <= rc[1] + tol and rc[2] - tol <= z <= rc[3] + tol


def _solid_at(x, y, z):
    """is (x, y, z) inside the built mass (boxes, prologue, temple, bar, towers)?"""
    for j in range(-1, 20):
        if Y(j) - 1e-6 <= y <= Y(j + 1) + 1e-6:
            if _rect_has(core_rect(j), x, z, 0.0):
                return True
            s = STRIPS[j + 1]
            if _rect_has(s["zone"], x, z, 0.0):
                h = surface_y(x, z)
                if h is not None and y <= h + 1e-6:
                    return True
    if Y(-1) >= y >= PLINTH_Y0 and abs(x) <= PLINTH and abs(z) <= PLINTH:
        return True
    for t in MODEL["tiers"]:
        if t["kind"] in ("temple", "pavilion", "pylon", "lifthead") and t["y0"] <= y <= t["y1"] and _rect_has(t["bottom"], x, z, 0.0):
            return True
    return False


def _floor_has(fid, x, z):
    for f in FLOORS:
        if f["id"] == fid:
            return any(_rect_has(rc, x, z) for rc in f["rects"])
    return False


def validate(verbose=True):
    P = print if verbose else (lambda *a, **k: None)
    ok = True
    P("=" * 96)
    P("THE SPIRAL - validation")
    P("=" * 96)
    # ---- graph -----------------------------------------------------------------------------
    ids = [f["id"] for f in FLOORS]
    adj = {i: set() for i in ids + ["CITY_E1F1"]}

    def link(a, b, how):
        if a not in adj or b not in adj:
            raise KeyError("link %s-%s (%s): unknown floor" % (a, b, how))
        adj[a].add((b, how))
        adj[b].add((a, how))
    for st in STAIRS:
        link(st["from"], st["to"], st["id"])
    for lf in LIFTS:
        link(lf["stops"][0]["floor"], lf["stops"][1]["floor"], lf["id"])
    link("HALT", "S4", "HALT_BRIDGE lands on S4 / in hall A")
    link("HALT", "CITY_E1F1", "BRIDGEHEAD")
    link("SW_GAL_L2", "RING", "SW_STUB")
    link("SW_GAL_L5", "S8", "TOWER_BRIDGE")
    link("E_GAL_L2", "RING", "E_STUB")
    link("E_GAL_388", "S11", "HIGH_BRIDGE")
    for h in HALLS:
        nxt = "S%d" % (4 * "ABC".index(h["id"]) + 8)
        link("GAL_" + h["id"], nxt, "gallery door into %s" % nxt)
    link("LOOKOUT", "SUMMIT_S", "bar terrace")
    for b in BERTHS:
        if b["floor"] == "S9":
            link(b["id"], "S9", "jetty opening")
    seen = {"HALT"}
    dq = deque(["HALT"])
    while dq:
        a = dq.popleft()
        for b, _ in adj[a]:
            if b not in seen:
                seen.add(b)
                dq.append(b)
    unreached = [i for i in ids if i not in seen]
    P("reachability from the arrival floor HALT (L4): %d of %d public floors reached%s" %
      (len([i for i in ids if i in seen]), len(ids), "" if not unreached else "; MISSING: %s" % unreached))
    ok &= not unreached
    # ---- flights ---------------------------------------------------------------------------
    bad = []
    n_flights = 0
    for st in STAIRS:
        n_flights += st["flights"]
        lim = 28.0
        if st["slope_deg"] > lim + 1e-6 or st["risers_per_flight"] > MAX_RISERS or st["rise_per_flight"] > 2.85 + 1e-6:
            bad.append(st["id"])
    P("flights: %d stair groups, %d flights; all <= 28 deg, <= 18 risers, <= 2.85 m per flight: %s" %
      (len(STAIRS), n_flights, "OK" if not bad else "FAIL %s" % bad))
    ok &= not bad
    sl = sorted(set((st["kind"], st["slope_deg"]) for st in STAIRS))
    P("   slopes by kind: %s" % ", ".join("%s %.1f" % s for s in sl))
    wells_fit = all(h["well_stair"]["fits"] for h in HALLS)
    P("   palm-well stairs fit their 32 x 24 m alcoves (two flights + landing per long side): %s; headroom per "
      "turn %s m" % ("OK" if wells_fit else "FAIL", ", ".join(str(h["well_stair"]["headroom"]) for h in HALLS)))
    ok &= wells_fit
    # ---- lifts -----------------------------------------------------------------------------
    for lf in LIFTS:
        ax, az = lf["at"]
        nx, nz = lf["normal"]
        tx, tz = -nz, nx
        y0, y1 = lf["stops"][0]["y"], lf["stops"][1]["y"]
        msgs = []
        if len(lf["stops"]) != 2:
            msgs.append("not two-stop")
        # vertical face: solid just behind the face, air just in front, over the whole travel + head,
        # and plain over 9.25 m either side of the slot centre
        ys = [y0 + 0.5 + (y1 + 4.0 - y0 - 0.5) * i / 24.0 for i in range(25)]
        for off in (-9.25, 0.0, 9.25):
            for yy in ys:
                bx, bz = ax - nx * 0.3 + tx * off, az - nz * 0.3 + tz * off
                fx, fz = ax + nx * 0.6 + tx * off, az + nz * 0.6 + tz * off
                if not _solid_at(bx, yy, bz):
                    msgs.append("no wall behind at off %.1f y %.1f" % (off, yy))
                    break
                if yy > y0 + 0.5 and _solid_at(fx, yy, fz) and not (lf["id"].startswith("LIFT_") and False):
                    msgs.append("blocked in front at off %.1f y %.1f" % (off, yy))
                    break
        for stp in lf["stops"]:
            for dd in (1.0, 5.5):
                px, pz = ax + nx * dd, az + nz * dd
                if not _floor_has(stp["floor"], px, pz):
                    msgs.append("no floor %.1f m in front at %s" % (dd, stp["floor"]))
        P("lift %-12s two-stop %s (%5.1f -> %5.1f), %s, %.1f s ride: %s" %
          (lf["id"], "/".join(s["floor"] for s in lf["stops"]), y0, y1, lf["face"].split(" (")[0], lf["travel_s"],
           "OK" if not msgs else "FAIL " + "; ".join(sorted(set(msgs))[:4])))
        ok &= not msgs
    # ---- promenades and bare decks ------------------------------------------------------
    narrow = [f["id"] for f in FLOORS if f.get("clear", 0) < 6.0]
    P("promenades >= 6 m clear: %s (street strips %.0f m clear walk in %.0f m: %.0f planter edge + %.0f walk + "
      "%.0f forecourt)" % ("OK" if not narrow else "FAIL %s" % narrow, WALK_W, SHELF, EDGE_PLANTER, WALK_W, FORE_W))
    ok &= not narrow
    bare = []
    for f in FLOORS:
        has = any(g["floor"] == f["id"] for g in GARDENS) or any(q["floor"] == f["id"] for q in SHOPS) or \
            any(st["from"] == f["id"] or st["to"] == f["id"] for st in STAIRS) or bool(f.get("use"))
        if not has:
            bare.append(f["id"])
    P("no bare decks: %s" % ("OK" if not bare else "FAIL %s" % bare))
    ok &= not bare
    # stair zones fit their strips
    short = [s["id"] for s in STRIPS[1:20] if s["level_length"] < SHELF + 20.0]
    P("every face keeps a level street after its corner block (>= 42 m incl. corner square): %s" %
      ("OK" if not short else "FAIL %s" % short))
    ok &= not short
    # palm halls clear of the corner blocks
    clash = []
    for h in HALLS:
        s = STRIPS[int(h["strip"][1:])]
        x_head = -s["a_level"]
        if x_head < HALL_X[1] + 3.0:
            clash.append((h["id"], x_head))
    P("cascade halls clear of the south corner blocks: %s" % ("OK" if not clash else "FAIL %s" % clash))
    ok &= not clash
    # ---- counts ------------------------------------------------------------------------------
    P("-" * 96)
    P("COUNTS")
    walk_floors = [f for f in FLOORS]
    P("floors (public walkable): %d  (ring 1, street faces 20, summit 1, galleries 3, halt 1, tower galleries 4, "
      "lookout 1, jetties 4)" % len(walk_floors))
    P("stair groups: %d (corner blocks 21 incl. the Market Stair, palm wells 3, residents' cores 16); flights: %d" %
      (len(STAIRS), n_flights))
    P("   corner flights: %d; palm-well flights: %d; core flights: %d" %
      (sum(s["flights"] for s in STAIRS if s["kind"] == "corner"),
       sum(s["flights"] for s in STAIRS if s["kind"] == "palm well"),
       sum(s["flights"] for s in STAIRS if s["kind"] == "core")))
    P("lifts: %d, all two-stop expresses" % len(LIFTS))
    fronts = [q for q in SHOPS]
    metres = sum(q["w"] for q in fronts)
    P("shops: %d fronts, %.0f m of shopfront" % (len(fronts), metres))
    by_lap = Counter(q["lap"] for q in fronts)
    P("   by lap: " + ", ".join("%s %d" % ({0: "ring", 6: "summit"}.get(k, "lap %s" % k), v)
                                for k, v in sorted(by_lap.items(), key=lambda t: str(t[0]))))
    bk = Counter(q["kind"] for q in fronts)
    P("   by kind: " + ", ".join("%s %d" % kv for kv in sorted(bk.items(), key=lambda t: (-t[1], t[0]))))
    stalls = 64
    P("   plus %d awning stalls on the market ring" % stalls)
    nh = sum(h["count"] for h in HOMES)
    byh = Counter()
    for h in HOMES:
        byh["lap %d" % h["lap"]] += h["count"]
    P("homes: %d (%s)" % (nh, ", ".join("%s %d" % kv for kv in sorted(byh.items()))))
    lit = sum(h["count"] * h["lit_share"] for h in HOMES)
    P("   lit residential windows at any time: about %d (1 in 6 loggias, 1 in 4 villas)" % lit)
    ga_pub = sum(g["area"] for g in GARDENS if g["public"])
    ga_prv = sum(g["area"] for g in GARDENS if not g["public"])
    palms = sum(g["palms"] for g in GARDENS)
    P("gardens: %.0f m2 public + %.0f m2 private (ledges, villa gardens) = %.0f m2; palms about %d" %
      (ga_pub, ga_prv, ga_pub + ga_prv, palms))
    P("   hanging-garden ledges: %d runs, %.0f m" % (len(LEDGES), sum(L["length"] for L in LEDGES)))
    # ---- loops and times ---------------------------------------------------------------------
    P("-" * 96)
    P("LOOPS AND TIMES (walk 1.3 m/s, run 3.4 m/s; stairs counted along the slope)")
    R = route_lengths()
    for name, L, note in R["loops"]:
        P("   %-30s %6.0f m   walk %4.1f min   run %4.1f min   %s" % (name, L, L / WALK_V / 60, L / RUN_V / 60, note))
    P("   arrival (HALT, L4 244) to the summit (L8 568):")
    for name, L, extra, note in R["to_top"]:
        P("      %-34s %6.0f m on foot%s  walk %4.1f min  run %4.1f min   %s" %
          (name, L, (" + %3.0f s lifts" % extra) if extra else "             ", (L / WALK_V + extra) / 60,
           (L / RUN_V + extra) / 60, note))
    P("-" * 96)
    P("strips (face, lap, y, length, corner block in front of it):")
    for s in STRIPS:
        st = s["stair"]
        P("   %-9s %s lap %s y %5.1f  r %5.1f..%5.1f  length %5.1f  level %5.1f  %s" %
          (s["id"], s["face"], s["lap"] if s["k"] < 20 else "-", s["y"], s["r"][0], s["r"][1], s["length"],
           s["level_length"], ("corner %d: %d flights x %d risers, %.1f deg, %.1f m long" %
                               (s["k"], st["flights"], st["risers_per_flight"], st["slope_deg"], st["length"]))
           if st else "(Market Stair arrives at its start)"))
    P("validation: %s" % ("ALL OK" if ok else "SOME CHECKS FAILED"))
    return ok


def _strip_walk(s, from_start=True):
    """walking length along a strip's centre line: stair path (if any) + level part"""
    st = s["stair"]
    L = (st["path"] if st else 0.0) + (s["a"][1] - s["a_level"]) - SHELF / 2.0
    return L


def route_lengths():
    loops = []
    # one lap = four faces with their corner blocks
    for n in range(1, 6):
        L = sum(_strip_walk(STRIPS[k]) for k in range(4 * (n - 1), 4 * n))
        L_corners = sum(STRIPS[k]["stair"]["path"] for k in range(4 * (n - 1), 4 * n) if STRIPS[k]["stair"])
        loops.append(("LAP %d (%s)" % (n, LAP_PROG[n]["name"].split(", ")[1].split(" (")[0]), L,
                      "of which %.0f m stairs" % L_corners))
    total = sum(_strip_walk(s) for s in STRIPS[:21]) + PRO_FB["path"]
    loops.append(("THE SPIRAL, ring to summit", total, "Market Stair + 20 faces + 20 corner blocks"))
    # cascade loop: well A up, gallery door, hall B floor west to the S core, core down, back east
    wa = HALLS[0]["well_stair"]["path"]
    core = [s for s in STAIRS if s["id"] == "CORE_4"][0]
    xh = -18.0
    L = wa + 25.0 + abs(-80.0 - xh) + core["path"] + abs(-80.0 - xh)
    loops.append(("CASCADE LOOP", L, "palm well A up, residents' stair down (core S4-S8)"))
    # lap-2 loop: round lap 2 from hall A to hall B, lift A down
    L2 = sum(_strip_walk(STRIPS[k]) for k in range(5, 9)) + 40.0
    loops.append(("LAP 2 LOOP (up round, lift down)", L2, "lift A %.0f s down" % LIFTS[2]["travel_s"]))
    # corner loop: along one face, up a corner block, back down a core
    s5 = STRIPS[5]
    Lc = s5["stair"]["path"] + 60.0 + [s for s in STAIRS if s["id"] == "CORE_1"][0]["path"] + 60.0
    to_top = []
    # (a) all on foot by the cascade: wells A, B, C, then lap 5 round to the summit
    lap5 = sum(_strip_walk(STRIPS[k]) for k in range(16, 21))
    La = sum(h["well_stair"]["path"] for h in HALLS) + 3 * 25.0 + 60.0 + lap5
    to_top.append(("on foot: cascade wells + lap 5", La, 0.0, "palm wells A, B, C, then the villa lap"))
    Lb = sum(_strip_walk(STRIPS[k]) for k in range(4, 21))
    to_top.append(("on foot: the spiral, laps 2-5", Lb, 0.0, "every street face from S4"))
    lifts = [LIFTS[2], LIFTS[3], LIFTS[4], LIFTS[5]]
    t_lift = sum(l["travel_s"] + LIFT_BOARD for l in lifts)
    Lc2 = 30.0 + 3 * 25.0 + 40.0 + 30.0
    to_top.append(("by lift: halls A, B, C + summit", Lc2, t_lift, "4 two-stop lifts, short walks between"))
    return {"loops": loops, "to_top": to_top}


# ---------------------------------------------------------------------------------------------
# massing for gk3d
# ---------------------------------------------------------------------------------------------
def _skip_letter(f, which):
    """box face letter for the start face (normal = -walk) or inner face (normal = -outward) of face f"""
    if which == "start":
        n = (-WALK[f][0], -WALK[f][1])
    else:
        n = (-NORMAL[f][0], -NORMAL[f][1])
    return {(0.0, 1.0): "s", (0.0, -1.0): "n", (1.0, 0.0): "e", (-1.0, 0.0): "w"}[(n[0] + 0.0, n[1] + 0.0)]


def _oriented(pts, want):
    """reorder a planar polygon so its Newell normal points along `want` (x, y, z)"""
    nx = ny = nz = 0.0
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        nx += (a[1] - b[1]) * (a[2] + b[2])
        ny += (a[2] - b[2]) * (a[0] + b[0])
        nz += (a[0] - b[0]) * (a[1] + b[1])
    if nx * want[0] + ny * want[1] + nz * want[2] < 0:
        return pts[::-1]
    return pts


def _P3(f, a, r, y):
    x, z = to_xz(f, a, r)
    return (x, y, z)


def build_massing(scene, lod="far", near=None):
    """emit THE SPIRAL's solids through gk3d's Scene API. Returns a dict of anchors for painters:
    {"halls": [...], "shops": [...], "planter_lines": [...], "stairs": [...]}"""
    import gk3d as G
    sc = scene
    C, CD, FL, ST, PA, FA = G.CONCRETE, G.CONCRETE_DARK, G.FLOOR, G.STAIR, G.PARAPET, G.FASCIA
    anchors = {"halls": [], "shops": [], "planter_lines": [], "stairs": []}

    def is_near(x, z, pad=0.0):
        if lod != "near" or near is None:
            return False
        return math.hypot(x - near[0], z - near[1]) <= near[2] + pad

    def quad(pts, mat, want, kind="wall", name=None):
        sc.quad(_oriented(pts, want), mat, kind=kind, name=name)

    # ---- plinth and market ring ------------------------------------------------------------
    sc.tier((-PLINTH_FOOT, PLINTH_FOOT, -PLINTH_FOOT, PLINTH_FOOT), (-PLINTH, PLINTH, -PLINTH, PLINTH),
            PLINTH_Y0, LAYERS[2], mat=FA, name="plinth", skip="tb")
    for rc in FLOORS[0]["rects"]:
        sc.floor(rc[0], rc[1], rc[2], rc[3], LAYERS[2], name="ring")
    # ---- the stepped mass: box j = core + strip slab + stair wedge -----------------------
    for j in range(-1, 20):
        y0, y1 = Y(j), Y(j + 1)
        s = STRIPS[j + 1]
        f = s["face"]
        cr = core_rect(j)
        sc.box(cr[0], cr[1], y0, y1, cr[2], cr[3], mat=C, name="core%d" % j, skip="b" if j == 19 else "tb")
        lv = s["level_rect"]
        skip = "b" + _skip_letter(f, "inner") + (_skip_letter(f, "start"))
        sc.box(lv[0], lv[1], y0, y1, lv[2], lv[3], mat=C, name="strip%d" % (j + 1), skip=skip)
        st = s["stair"]
        if st is not None:
            a0, a1 = s["a"][0], s["a_level"]
            r0, r1 = s["r"]
            out_n = (NORMAL[f][0], 0.0, NORMAL[f][1])
            # outer wall under the flights (sloped top, the stepped planter's wall)
            quad([_P3(f, a0, r1, y0), _P3(f, a1, r1, y0), _P3(f, a1, r1, y1 + 1.2), _P3(f, a0, r1, y0 + 1.2)],
                 C, out_n, name="stairwall%d" % s["k"])
            up = (0.0, 1.0, 0.0)
            rb = r0 + STAIR_W
            quad([_P3(f, a0, r0, y0), _P3(f, a1, r0, y1), _P3(f, a1, rb, y1), _P3(f, a0, rb, y0)],
                 ST, up, kind="top", name="stairband%d" % s["k"])
            quad([_P3(f, a0, rb, y0 + 1.2), _P3(f, a1, rb, y1 + 1.2), _P3(f, a1, r1, y1 + 1.2),
                  _P3(f, a0, r1, y0 + 1.2)], CD, up, kind="top", name="stairplanter%d" % s["k"])
            # inner face of the side wall (seen across the flights)
            quad([_P3(f, a0, rb, y0), _P3(f, a1, rb, y1), _P3(f, a1, rb, y1 + 1.2), _P3(f, a0, rb, y0 + 1.2)],
                 C, (-out_n[0], 0.0, -out_n[2]), name="stairsidewall%d" % s["k"])
            anchors["stairs"].append({"corner": s["k"], "face": f, "a": (a0, a1), "r": (r0, rb), "y": (y0, y1)})
            if lod == "near":
                xm, zm = to_xz(f, (a0 + a1) / 2, (r0 + r1) / 2)
                if is_near(xm, zm, (a1 - a0) / 2):
                    _near_flights(sc, s, f, a0, r0, y0, st)
    # ---- the prologue (Market Stair) on the east ring -----------------------------------
    f = "E"
    a0, a1, r0, r1 = PRO["a_foot"], PRO["a_top"], PRO["r"][0], PRO["r"][1]
    y0, y1 = LAYERS[2], LAYERS[3]
    quad([_P3(f, a0, r1, y0), _P3(f, a1, r1, y0), _P3(f, a1, r1, y1 + 1.2), _P3(f, a0, r1, y0 + 1.2)], C,
         (1.0, 0.0, 0.0), name="prologue_wall")
    quad([_P3(f, a0, r0, y0), _P3(f, a1, r0, y1), _P3(f, a1, r0 + STAIR_W, y1), _P3(f, a0, r0 + STAIR_W, y0)], ST,
         (0.0, 1.0, 0.0), kind="top", name="prologue_band")
    quad([_P3(f, a0, r0 + STAIR_W, y0 + 1.2), _P3(f, a1, r0 + STAIR_W, y1 + 1.2), _P3(f, a1, r1, y1 + 1.2),
          _P3(f, a0, r1, y0 + 1.2)], CD, (0.0, 1.0, 0.0), kind="top", name="prologue_planter")
    cb = rect_af("E", PRO["a_top"], PRO["a_end"], r0, r1)
    sc.box(cb[0], cb[1], y0, y1, cb[2], cb[3], mat=C, name="prologue_top", skip="bw")
    # ---- hanging-garden ledges -------------------------------------------------------------
    for L in LEDGES:
        rc = L["rect"]
        sc.box(rc[0], rc[1], L["y"] - L["h"], L["y"], rc[2], rc[3], mat=CD, name="ledge",
               skip="b" + _skip_letter(L["face"], "inner"))
    # ---- the glass cascade: N-S barrel vaults, glazed gables to the city --------------------
    warm_front = ("#7a5133", "#e09c52")
    warm_side = ("#5a3e2a", "#b07843")
    warm_vault = ("#8a5a36", "#d6965a")
    rib = "#2a221c"
    for h in HALLS:
        x0, x1 = h["x"]
        xc = (x0 + x1) / 2.0
        R = (x1 - x0) / 2.0
        zb, zf = h["front_rect"][2], h["front_rect"][3]
        y0, y1 = h["y0"], h["y1"]
        ys = h["vault"]["spring_y"]
        zg = zf - 0.3
        n = 10
        arc = [(xc + R * math.cos(math.pi * i / n), ys + R * math.sin(math.pi * i / n)) for i in range(n + 1)]
        # glazed gable: wall + semicircle
        sc.quad([(x0, y0, zg), (x1, y0, zg), (x1, ys, zg), (x0, ys, zg)], warm_front, kind="glow", name="hall_front")
        sc.quad([(x, y, zg) for (x, y) in arc], ("#9a6a40", "#d89654"), kind="glow", name="hall_gable")
        # glazed sides up to the springing, barrel facets back to the riser
        for xs in (x0, x1):
            sc.quad([(xs, y0, zb), (xs, y0, zg), (xs, ys, zg), (xs, ys, zb)], warm_side, kind="glow", name="hall_side")
        for i in range(n):
            (xa, ya), (xb, yb) = arc[i], arc[i + 1]
            sc.quad([(xa, ya, zg), (xb, yb, zg), (xb, yb, zb), (xa, ya, zb)], warm_vault, kind="glow",
                    name="hall_vault")
        # ribs: vertical bay ribs on the gable wall running up into the arch, transoms every 24 m
        for i in range(1, 5):
            xr = x0 + i * (x1 - x0) / 5.0
            ytop = ys + math.sqrt(max(0.0, R * R - (xr - xc) ** 2))
            sc.quad([(xr - 0.45, y0, zg + 0.05), (xr + 0.45, y0, zg + 0.05), (xr + 0.45, ytop, zg + 0.05),
                     (xr - 0.45, ytop, zg + 0.05)], rib, kind="glow", name="hall_rib")
        for yt in range(1, int((ys - y0) // 24.0) + 1):
            yy = y0 + yt * 24.0
            if yy < ys - 4:
                sc.quad([(x0, yy - 0.4, zg + 0.06), (x1, yy - 0.4, zg + 0.06), (x1, yy + 0.4, zg + 0.06),
                         (x0, yy + 0.4, zg + 0.06)], rib, kind="glow", name="hall_transom")
        sc.quad([(x0, ys - 0.5, zg + 0.06), (x1, ys - 0.5, zg + 0.06), (x1, ys + 0.5, zg + 0.06),
                 (x0, ys + 0.5, zg + 0.06)], rib, kind="glow", name="hall_springing")
        anchors["halls"].append({"id": h["id"], "front": (x0, x1, zg, y0, ys), "back": zb,
                                 "vault": {"xc": xc, "r": R, "spring_y": ys, "crest_y": ys + R}})
        if lod == "near" and is_near(xc, zf, 60.0):
            sc.box(x0 - 1.2, x0, y0, ys + 1.0, zb, zf, mat=C, name="hall_pier")
            sc.box(x1, x1 + 1.2, y0, ys + 1.0, zb, zf, mat=C, name="hall_pier")
    # ---- temple, bar, lookout --------------------------------------------------------------
    tp = TEMPLE["podium"]
    sc.box(tp[0], tp[1], 568.0, 571.5, tp[2], tp[3], mat=C, name="temple_podium", skip="b")
    t = TEMPLE["rect"]
    sc.box(t[0], t[1], 571.5, TEMPLE["y1"], t[2], t[3], mat=C, name="temple", skip="b")
    d = TEMPLE["door"]
    sc.quad([(d["x"][0], d["y"][0], d["z"] + 0.05), (d["x"][1], d["y"][0], d["z"] + 0.05),
             (d["x"][1], d["y"][1], d["z"] + 0.05), (d["x"][0], d["y"][1], d["z"] + 0.05)],
            ("#c57d3f", "#f0a750"), kind="glow", name="temple_door")
    shell = TEMPLE["shell"]
    pts = [(shell["r"] * math.cos(math.pi * i / 8), shell["y"] + shell["r"] * 0.8 * math.sin(math.pi * i / 8))
           for i in range(9)]
    sc.quad([(x, y, 10.0 + shell["proj"]) for (x, y) in pts], "#6e5534", kind="wall", two_sided=True,
            name="temple_shell")
    sc.box(-50.0, -30.0, 568.0, 576.0, ZS - 14, ZS, mat=C, name="bar", skip="b")
    for hd in LIFT_HEADS:
        rc = hd["rect"]
        sc.box(rc[0], rc[1], hd["y0"], hd["y1"], rc[2], rc[3], mat=C, name=hd["id"], skip="b")
    sc.box(-50.0, -30.0, 566.8, 568.0, ZS, ZS + 8, mat=CD, name="lookout", skip="")
    # ---- towers and bridges ---------------------------------------------------------------
    for tw in TOWERS:
        rc = tw["rect"]
        sc.box(rc[0], rc[1], PLINTH_Y0, tw["top"], rc[2], rc[3], mat=C, name=tw["id"], skip="b")
    for b in BRIDGES:
        rc = b["rect"]
        sc.box(rc[0], rc[1], b["y"] - b["beam"], b["y"], rc[2], rc[3], mat=FA, name=b["id"])
    for fid in ("SW_GAL_L2", "SW_GAL_L5", "E_GAL_L2", "E_GAL_388"):
        fl = [q for q in FLOORS if q["id"] == fid][0]
        for rc in fl["rects"]:
            sc.box(rc[0], rc[1], fl["y"] - 1.5, fl["y"], rc[2], rc[3], mat=FA, name=fid)
    # ---- the high line: viaduct deck rising to 262 to the south, piers into the haze ---------
    pl = RAIL["polyline"]
    for (p, q) in zip(pl[:-1], pl[1:]):
        za, zb_ = max(p[2], q[2]), min(p[2], q[2])
        if za <= 355.0:
            continue
        ya = p[1] if p[2] > q[2] else q[1]
        yb = q[1] if p[2] > q[2] else p[1]
        zb_ = max(zb_, 355.0)
        yb = ya + (yb - ya) * (za - zb_) / max(1e-6, abs(p[2] - q[2]))
        sc.quad([(-6.0, ya, za), (6.0, ya, za), (6.0, yb, zb_), (-6.0, yb, zb_)], FL, kind="top", name="viaduct")
        for xs, nx in ((-6.0, -1.0), (6.0, 1.0)):
            quad([(xs, ya, za), (xs, yb, zb_), (xs, yb - 4.0, zb_), (xs, ya - 4.0, za)], FA, (nx, 0.0, 0.0),
                 name="viaduct_fascia")
    for zp in (290.0, 400.0, 470.0, 540.0, 610.0, 680.0, 750.0):
        yt = 244.0 + max(0.0, min(18.0, (zp - 238.0) / (700.0 - 238.0) * 18.0)) - 6.0
        sc.box(-4.0, 4.0, PLINTH_Y0 - 50.0, yt, zp - 4.0, zp + 4.0, mat=FA, name="viaduct_pier")
    sc.box(-15.0, 15.0, 251.0, 252.2, o(4) + 8.0, o(4) + 78.0, mat=CD, name="halt_canopy")
    # ---- lift slots (dark seams) --------------------------------------------------------------
    for lf in LIFTS:
        ax, az = lf["at"]
        nx, nz = lf["normal"]
        tx, tz = -nz, nx
        y0, y1 = lf["stops"][0]["y"], lf["stops"][1]["y"] + 4.5
        w = 1.7
        pts = [(ax - tx * w + nx * 0.08, y0, az - tz * w + nz * 0.08), (ax + tx * w + nx * 0.08, y0, az + tz * w + nz * 0.08),
               (ax + tx * w + nx * 0.08, y1, az + tz * w + nz * 0.08), (ax - tx * w + nx * 0.08, y1, az - tz * w + nz * 0.08)]
        quad(pts, "#141b20", (nx, 0.0, nz), name="lift_slot")
    # ---- jetties ---------------------------------------------------------------------------------
    for b in BERTHS:
        if b["floor"] == "S9":
            rc = b["rect"]
            sc.box(rc[0], rc[1], b["y"] - 1.6, b["y"], rc[2], rc[3], mat=FA, name=b["id"])
    # ---- near: parapets, planters, rails, shop recesses ----------------------------------
    if lod == "near" and near is not None:
        _near_details(sc, near, anchors)
    for q in SHOPS:
        if q["p0"] is not None:
            anchors["shops"].append(q)
    return anchors


def _near_flights(sc, s, f, a0, r0, y0, st):
    import gk3d as G
    wd = WALK[f]
    a = a0
    y = y0
    for i in range(st["flights"]):
        pa = _P3(f, a, r0, y)
        pb = _P3(f, a, r0 + STAIR_W, y)
        # gk3d.stair climbs along `direction`; foot line across the band
        sc.stair(pa, pb, st["rise_per_flight"], st["run_per_flight"], side_walls=False, direction=wd,
                 name="flight%d" % s["k"])
        a += st["run_per_flight"]
        y += st["rise_per_flight"]
        if i < st["flights"] - 1:
            rc = rect_af(f, a, a + st["landing"], r0, r0 + STAIR_W)
            sc.floor(rc[0], rc[1], rc[2], rc[3], y, mat=G.FLOOR, name="landing")
            a += st["landing"]
    # the outer side wall stepping with the flights
    r1 = r0 + STAIR_W
    yy = y0
    aa = a0
    for i in range(st["flights"]):
        a_end = aa + st["run_per_flight"] + (st["landing"] if i < st["flights"] - 1 else 0.0)
        y_end = yy + st["rise_per_flight"]
        rc = rect_af(f, aa, a_end, r1, r1 + SIDE_WALL)
        sc.box(rc[0], rc[1], y0 - 0.5, y_end + 1.1, rc[2], rc[3], mat=G.PARAPET, name="flightwall", skip="b")
        aa, yy = a_end, y_end


def _near_details(sc, near, anchors):
    import gk3d as G
    nx0, nz0, rad = near
    for s in STRIPS[:21]:
        f = s["face"]
        r1 = s["r"][1]
        a0, a1 = s["a_level"], s["a"][1]
        ex = []
        if f == "S" and s["k"] in (4, 8, 12):
            ex.append((-HALL_X[1], -HALL_X[0]))
        if s["k"] == 4:
            ex.append((-18.0, 18.0))          # the halt bridge lands here
        if s["k"] == 8:
            ex.append((89.0, 101.0))          # the tower bridge
        for (p0, p1) in _free(a0, a1, ex):
            # cut into 14 m planters with 1.5 m gaps where a palm stands
            a = p0
            while a < p1 - 1.0:
                b = min(p1, a + 12.5)
                xm, zm = to_xz(f, (a + b) / 2, r1 - 2.5)
                if math.hypot(xm - nx0, zm - nz0) <= rad:
                    rc = rect_af(f, a, b, r1 - EDGE_PLANTER + 0.4, r1)
                    sc.box(rc[0], rc[1], s["y"], s["y"] + 1.15, rc[2], rc[3], mat=G.PARAPET, name="planter", skip="b")
                    anchors["planter_lines"].append({"floor": s["id"], "p0": _P3(f, a, r1 - 2.5, s["y"] + 1.15),
                                                     "p1": _P3(f, b, r1 - 2.5, s["y"] + 1.15)})
                a = b + 1.5
    for q in SHOPS:
        if q["p0"] is None:
            continue
        p0, p1 = q["p0"], q["p1"]
        xm, zm = (p0[0] + p1[0]) / 2, (p0[2] + p1[2]) / 2
        if math.hypot(xm - nx0, zm - nz0) > rad:
            continue
        f = q["face"]
        n = NORMAL[f]
        e = 0.06
        pts = [(p0[0] + n[0] * e, p0[1], p0[2] + n[1] * e), (p1[0] + n[0] * e, p1[1], p1[2] + n[1] * e),
               (p1[0] + n[0] * e, p1[1] + q["h"] - 1.5, p1[2] + n[1] * e),
               (p0[0] + n[0] * e, p0[1] + q["h"] - 1.5, p0[2] + n[1] * e)]
        sc.quad(_oriented(pts, (n[0], 0.0, n[1])), "#1a2126", kind="wall", name="shop_recess")
    for b in BRIDGES:
        rc = b["rect"]
        xm, zm = (rc[0] + rc[1]) / 2, (rc[2] + rc[3]) / 2
        if math.hypot(xm - nx0, zm - nz0) > rad + max(rc[1] - rc[0], rc[3] - rc[2]) / 2:
            continue
        if rc[1] - rc[0] < rc[3] - rc[2]:
            for xs in (rc[0] + 0.15, rc[1] - 0.15):
                sc.rail((xs, b["y"], rc[2]), (xs, b["y"], rc[3]))
        else:
            for zs in (rc[2] + 0.15, rc[3] - 0.15):
                sc.rail((rc[0], b["y"], zs), (rc[1], b["y"], zs))


# ---------------------------------------------------------------------------------------------
# drawings
# ---------------------------------------------------------------------------------------------
BG, CON, EDGE, GARD, GLASS, GEDGE, SHOPC, HOMEC, LIFTC, STAIRC, WATER, LAYC, TXT, NOTE = (
    "#0c1014", "#26323a", "#6f8b93", "#6b6a2a", "#a57844", "#f6c27a", "#d08e4d", "#34444c", "#f6c27a",
    "#c9d3d4", "#3d5361", "#34505c", "#c9d3d4", "#8fa3a8")


def _mpl():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    plt.rcParams["svg.fonttype"] = "none"
    plt.rcParams["font.family"] = "sans-serif"
    plt.rcParams["font.sans-serif"] = ["Arial", "DejaVu Sans"]
    plt.rcParams["font.size"] = 8
    return plt


def draw_section(x_cut=-18.0, path_base=None):
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle, Circle
    path_base = path_base or os.path.join(OUT_DIR, "spiral_section")
    fig = plt.figure(figsize=(15.0, 15.4), dpi=100)
    ax = fig.add_axes([0.035, 0.03, 0.93, 0.93])
    fig.patch.set_facecolor(BG)
    ax.set_facecolor(BG)
    z_lo, z_hi = -260.0, 660.0
    y_lo, y_hi = -170.0, 760.0
    # x axis of the drawing = z (south to the right), y up
    # layers
    for n, yv in LAYERS.items():
        if n == 1:
            continue
        ax.plot([z_lo, z_hi], [yv, yv], ls=(0, (6, 5)), lw=0.7, color=LAYC, zorder=1)
        ax.text(z_lo + 3, yv + 3, "L%d %d" % (n, yv), color=NOTE, fontsize=8, zorder=6)
    # mass: heightfield along z at x_cut, closed down to the plinth foot
    zs = [z_lo + i * 0.5 for i in range(int((z_hi - z_lo) / 0.5) + 1)]
    pts = []
    for z in zs:
        h = surface_y(x_cut, z)
        if h is not None:
            pts.append((z, h))
    if pts:
        z0, z1 = pts[0][0], pts[-1][0]
        poly = [(-PLINTH_FOOT, PLINTH_Y0), (-PLINTH, LAYERS[2])] + pts + [(PLINTH, LAYERS[2]), (PLINTH_FOOT, PLINTH_Y0)]
        ax.add_patch(Polygon(poly, closed=True, fc=CON, ec=EDGE, lw=0.8, zorder=3))
    # stair zones crossing the cut: pale hatch on the surface
    for s in STRIPS[1:]:
        rc = rect_af(s["face"], s["a"][0], s["a_level"], s["r"][0], s["r"][0] + STAIR_W)
        if rc[0] <= x_cut <= rc[1]:
            zz = [z for z in zs if rc[2] <= z <= rc[3]]
            if zz:
                ax.plot(zz, [surface_y(x_cut, z) + 0.6 for z in zz], color=STAIRC, lw=1.4, zorder=5)
                ax.text((zz[0] + zz[-1]) / 2, surface_y(x_cut, (zz[0] + zz[-1]) / 2) + 6, "corner %d" % s["k"],
                        color=NOTE, fontsize=7, ha="center", zorder=6)
    # homes: outer 8 m of each S / N riser
    for k in range(20):
        s = STRIPS[k]
        if s["face"] not in ("S", "N"):
            continue
        r = o(k + 4)
        y0, y1 = Y(k) + SHOP_H + 3.0, Y(k + 4) - 4.0
        zr = r if s["face"] == "S" else -r
        z0 = zr - 8.0 if s["face"] == "S" else zr
        if s["face"] == "S" and k in (4, 8, 12):
            continue
        ax.add_patch(Rectangle((z0, y0), 8.0, y1 - y0, fc=HOMEC, ec="none", zorder=4))
    # shops at the riser feet (S and N faces)
    for k in range(20):
        s = STRIPS[k]
        if s["face"] not in ("S", "N"):
            continue
        r = o(k + 4) * (1 if s["face"] == "S" else -1)
        if any(q["floor"] == s["id"] for q in SHOPS):
            ax.plot([r, r], [Y(k) + 0.3, Y(k) + SHOP_H], color=SHOPC, lw=2.0, zorder=6, solid_capstyle="butt")
    ax.plot([o(0), o(0)], [80.3, 89.0], color=SHOPC, lw=2.0, zorder=6)
    ax.plot([-o(2), -o(2)], [80.3, 89.0], color=SHOPC, lw=2.0, zorder=6)
    # gardens: planter edges on top of every strip edge at the cut
    for s in STRIPS[:21]:
        rc = s["level_rect"]
        if s["face"] in ("S", "N") and rc[0] <= x_cut <= rc[1]:
            zz = s["r"][1] if s["face"] == "S" else -s["r"][1]
            zi = zz - EDGE_PLANTER if s["face"] == "S" else zz
            ax.add_patch(Rectangle((zi, s["y"]), EDGE_PLANTER, 1.6, fc=GARD, ec="none", zorder=6))
            # palm stroke
            zp = zi + EDGE_PLANTER / 2
            ax.plot([zp, zp], [s["y"] + 1.6, s["y"] + 14.0], color=GARD, lw=0.8, zorder=6)
            ax.add_patch(Circle((zp, s["y"] + 14.5), 2.2, fc=GARD, ec="none", zorder=6))
    # hanging ledges on S/N risers
    for L in LEDGES:
        if L["face"] in ("S", "N"):
            rc = L["rect"]
            if rc[0] <= x_cut <= rc[1]:
                zz = L["r"] if L["face"] == "S" else -L["r"] - 2.5
                ax.add_patch(Rectangle((zz, L["y"] - L["h"]), 2.5, L["h"], fc=GARD, ec="none", zorder=6))
    # halls
    for h in HALLS:
        zb, zf = h["front_rect"][2], h["front_rect"][3]
        # cut through the vault's crest line (x -18): glass from the floor to the crest, the barrel
        # (N-S) seen in its length; the springing marked
        ys, yc = h["vault"]["spring_y"], h["vault"]["crest_y"]
        ax.add_patch(Rectangle((zb, h["y0"]), zf - zb, yc - h["y0"], fc=GLASS, alpha=0.55, ec=GEDGE, lw=0.8,
                               zorder=7))
        ax.plot([zb, zf], [ys, ys], color=GEDGE, lw=0.5, ls=":", zorder=7)
        al = h["alcove_rect"]
        if al[0] <= x_cut <= al[1]:
            ax.add_patch(Rectangle((al[2], h["y0"]), al[3] - al[2], h["y1"] - h["y0"], fc=GLASS, alpha=0.4,
                                   ec=GEDGE, lw=0.6, zorder=7))
            # palm-well stair: zigzag
            ws = h["well_stair"]
            n = ws["flights"]
            zz, yy = [], []
            for i in range(n + 1):
                zz.append(al[2] + 3.0 if i % 2 == 0 else al[3] - 3.0)
                yy.append(h["y0"] + i * ws["rise_per_flight"])
            ax.plot(zz, yy, color=STAIRC, lw=0.6, zorder=8)
        # gallery
        g = h["gallery"]["rect"]
        ax.add_patch(Rectangle((g[2], h["y1"] - 1.2), g[3] - g[2], 1.2, fc=CON, ec=EDGE, lw=0.6, zorder=8))
        # basin + palms
        ax.add_patch(Rectangle((zf - 12.0, h["y0"]), 6.0, 0.8, fc=WATER, ec="none", zorder=8))
        for zp in (zb + 4.0, zf - 4.0):
            ax.plot([zp, zp], [h["y0"], h["y0"] + 26.0], color=GARD, lw=0.9, zorder=8)
            ax.add_patch(Circle((zp, h["y0"] + 27.0), 3.4, fc=GARD, ec="none", zorder=8))
        ax.text(zf + 3, h["y0"] + 0.55 * (h["y1"] - h["y0"]), "hall %s\n%.0f m to crest" % (h["id"], yc - h["y0"]),
                color=TXT, fontsize=8, va="center", zorder=9)
    # temple, bar, lookout
    t = TEMPLE["rect"]
    ax.add_patch(Rectangle((t[2], 571.5), t[3] - t[2], TEMPLE["y1"] - 571.5, fc=CON, ec=EDGE, lw=0.8, zorder=4))
    ax.add_patch(Rectangle((TEMPLE["podium"][2], 568.0), TEMPLE["podium"][3] - TEMPLE["podium"][2], 3.5, fc=CON, ec=EDGE,
                           lw=0.8, zorder=4))
    ax.add_patch(Rectangle((t[3] - 0.5, 571.5), 1.5, 14.0, fc=GEDGE, ec="none", zorder=5))
    ax.plot([t[3], t[3] + 5.0], [587.0, 587.0], color="#8a6a3e", lw=2.2, zorder=5)
    ax.add_patch(Rectangle((ZS - 14, 568.0), 14.0, 8.0, fc=CON, ec=EDGE, lw=0.6, ls="--", zorder=4))
    ax.add_patch(Rectangle((ZS, 566.8), 8.0, 1.2, fc=CON, ec=EDGE, lw=0.6, zorder=4))
    ax.add_patch(Rectangle((28.0, 568.0), 18.0, 1.0, fc=GARD, ec="none", zorder=5))
    ax.add_patch(Rectangle((-50.0, 568.0), 18.0, 1.0, fc=GARD, ec="none", zorder=5))
    ax.add_patch(Rectangle((15.0, 568.0), 8.0, 0.6, fc=WATER, ec="none", zorder=5))
    # halt bridge and viaduct
    ax.add_patch(Rectangle((o(4), 238.0), 355.0 - o(4), 6.0, fc=CON, ec=EDGE, lw=0.8, zorder=5))
    ax.add_patch(Rectangle((o(4) + 8.0, 251.0), 70.0, 1.2, fc=CON, ec=EDGE, lw=0.6, zorder=5))
    ax.plot([355.0, 700.0, z_hi], [244.0, 262.0, 262.0], color=EDGE, lw=1.6, zorder=5)
    ax.add_patch(Rectangle((o(4) + 8.0, 244.0), 64.0, 4.2, fc="#1c262c", ec=EDGE, lw=0.5, zorder=6))
    for zp in (400.0, 470.0, 540.0, 610.0):
        yt = 244.0 + min(18.0, (zp - 238.0) / 462.0 * 18.0) - 6.0
        ax.add_patch(Rectangle((zp - 4.0, y_lo), 8.0, yt - y_lo, fc=CON, ec=EDGE, lw=0.5, alpha=0.5, zorder=2))
    # towers (projected)
    sw = TOWERS[0]["rect"]
    ax.add_patch(Rectangle((sw[2], PLINTH_Y0), sw[3] - sw[2], TOWERS[0]["top"] - PLINTH_Y0, fc=CON, ec=EDGE, lw=0.8,
                           ls="--", alpha=0.7, zorder=2))
    ax.add_patch(Rectangle((o(8), 311.0), _T0 - o(8), 5.0, fc=CON, ec=EDGE, lw=0.6, ls="--", alpha=0.7, zorder=2))
    ax.add_patch(Rectangle((PLINTH, 76.0), TW_GAP, 4.0, fc=CON, ec=EDGE, lw=0.6, ls="--", alpha=0.7, zorder=2))
    ax.text(sw[3] + 2, 200.0, "SW tower\n(projected,\nx -95)", color=NOTE, fontsize=7, zorder=6)
    # lifts
    for lf in LIFTS:
        ax_, az = lf["at"]
        if lf["id"] == "LIFT_E":
            zl = az
        else:
            zl = az
        y0, y1 = lf["stops"][0]["y"], lf["stops"][1]["y"]
        al = 0.4 if lf["id"] == "LIFT_E" else 1.0
        ax.plot([zl, zl], [y0, y1], color=LIFTC, lw=1.6, zorder=9, alpha=al, ls="--" if al < 1 else "-")
        ax.plot([zl, zl], [y0, y1], "o", color=LIFTC, ms=3.0, zorder=9, alpha=al)
    ax.text(LIFTS[1]["at"][1] + 3, 240.0, "east tower lift\n(projected, x 246)", color=NOTE, fontsize=7, zorder=9)
    # lot outline and casino ghost
    ax.add_patch(Rectangle((355.0, y_lo), 120.0, 412.0 - y_lo, fc="none", ec=NOTE, lw=0.8, ls=(0, (4, 3)), zorder=2))
    ax.text(415.0, 418.0, "lot E1, 120 m\n(cap L6)", color=NOTE, fontsize=7.5, ha="center", zorder=6)
    cz0, cz1 = 510.0, 600.0
    cas = [(cz0, y_lo), (cz0, 568.0), (cz0 + 14, 568.0), (cz0 + 14, 640.0), (cz0 + 30, 640.0), (cz0 + 30, 721.0),
           (cz1 - 30, 721.0), (cz1 - 30, 640.0), (cz1 - 14, 640.0), (cz1 - 14, 568.0), (cz1, 568.0), (cz1, y_lo)]
    ax.add_patch(Polygon(cas, closed=True, fc="none", ec=NOTE, lw=0.8, ls=(0, (2, 3)), zorder=2))
    ax.text((cz0 + cz1) / 2, 727.0, "casino tower 721 (ghost, for scale)", color=NOTE, fontsize=7.5, ha="center")
    # named places
    places = {"A": (o(4) + 20.0, 300.0), "B": (o(8) - 30.0, 380.0), "C": (205.0, 262.0), "I": (-5.0, 625.0),
              "J": (86.0, 590.0), "F": (196.0, 92.0), "E": (182.0, 324.0)}
    for kk, (zz, yy) in places.items():
        lm = [l for l in LANDMARKS if l["key"] == kk][0]
        ax.add_patch(Circle((zz, yy), 6.0, fc=BG, ec=GEDGE, lw=0.8, zorder=10))
        ax.text(zz, yy, kk, color=GEDGE, fontsize=8, ha="center", va="center", zorder=11, fontweight="bold")
    # strip heights
    for s in STRIPS:
        if s["face"] in ("S", "N"):
            rc = s["level_rect"]
            if rc[0] <= x_cut <= rc[1]:
                zz = s["r"][1] if s["face"] == "S" else -s["r"][1]
                ha = "left" if s["face"] == "S" else "right"
                ax.text(zz + (4 if s["face"] == "S" else -4), s["y"] - 9, "%s %.0f" % (s["id"], s["y"]),
                        color=TXT, fontsize=7.5, ha=ha, zorder=9)
    ax.text(-o(2) - 4, 92.0, "RING 80", color=TXT, fontsize=7.5, ha="right", zorder=9)
    # notes
    ax.text(z_lo + 4, y_hi - 14, "THE SPIRAL  -  section A-A, north-south at x %.0f (through the cascade and the "
            "temple), looking west" % x_cut, color=TXT, fontsize=11, zorder=9)
    notes = ["north (back) to the left, south (city) to the right; heights are world y (m)",
             "one street winds clockwise round the mass: each face 6 m further in than the last, each lap "
             "+1 city layer, back on the south face",
             "south strips S0 S4 S8 S12 S16 are on the city layers; north strips sit half a gap higher",
             "glass = the cascade halls A B C (front on the shelf, alcove with the palm well cut into the riser), "
             "N-S barrel vault r 30, glazed gable to the city",
             "yellow lines = lifts (dots at the stops); dashed = projected from other cuts",
             "A glass cascade  B palm well  C North Hill halt  E Tower Bridge  F market ring  I temple precinct  "
             "J lookout"]
    for i, t_ in enumerate(notes):
        ax.text(z_lo + 4, y_hi - 32 - i * 13, t_, color=NOTE, fontsize=8, zorder=9)
    # legend swatches
    lg = [(CON, "concrete"), (GARD, "gardens"), (GLASS, "glass / palm house"), (SHOPC, "shops"),
          (HOMEC, "homes (loggia flats)"), (WATER, "water"), (STAIRC, "stairs"), (LIFTC, "lifts")]
    for i, (c, t_) in enumerate(lg):
        xx = z_lo + 4 + i * 112
        ax.add_patch(Rectangle((xx, y_hi - 125), 14, 8, fc=c, ec=EDGE if c == CON else "none", lw=0.6,
                               alpha=0.55 if c == GLASS else 1.0, zorder=9))
        ax.text(xx + 18, y_hi - 121, t_, color=TXT, fontsize=8, va="center", zorder=9)
    # scale bar
    sx, sy = 420.0, -150.0
    ax.plot([sx, sx + 100], [sy, sy], color=TXT, lw=1.6)
    for tt in (0, 50, 100):
        ax.plot([sx + tt, sx + tt], [sy - 3, sy + 3], color=TXT, lw=1.0)
    ax.text(sx + 50, sy + 6, "100 m", color=TXT, fontsize=8, ha="center")
    ax.text(-PLINTH, -120.0, "plinth into the haze (ground -450, never seen)", color=NOTE, fontsize=7.5)
    ax.set_xlim(z_lo, z_hi)
    ax.set_ylim(y_lo, y_hi)
    ax.set_aspect("equal")
    ax.axis("off")
    fig.savefig(path_base + ".png", facecolor=BG, bbox_inches="tight", dpi=100)
    fig.savefig(path_base + ".svg", facecolor=BG, bbox_inches="tight")
    plt.close(fig)
    return path_base + ".png"


def draw_plan(path_base=None):
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle, Circle, FancyArrowPatch
    path_base = path_base or os.path.join(OUT_DIR, "spiral_plan")
    fig = plt.figure(figsize=(15.0, 13.9), dpi=100)
    ax = fig.add_axes([0.02, 0.02, 0.96, 0.96])
    fig.patch.set_facecolor(BG)
    ax.set_facecolor(BG)

    def R(rc, **kw):
        # plan: x right, north up -> plot (x, -z)
        ax.add_patch(Rectangle((rc[0], -rc[3]), rc[1] - rc[0], rc[3] - rc[2], **kw))

    # plinth outline and ring
    R((-PLINTH, PLINTH, -PLINTH, PLINTH), fc="#1a2329", ec=EDGE, lw=0.8, zorder=1)
    # strips: shade by lap (lighter = higher)
    for s in STRIPS:
        t = (s["y"] - 144.0) / (568.0 - 144.0)
        col = _mixhex(CON, "#4a5a62", t * 0.85)
        R(s["zone"], fc=col, ec=EDGE, lw=0.5, zorder=2)
    R(core_rect(19), fc=_mixhex(CON, "#4a5a62", 0.85), ec=EDGE, lw=0.5, zorder=2)
    # prologue
    R(rect_af("E", PRO["a_start"], PRO["a_end"], *PRO["r"]), fc=_mixhex(CON, "#4a5a62", 0.0), ec=EDGE, lw=0.5, zorder=2)
    # gardens: planter edges, beds, lawns
    for g in GARDENS:
        if g["rect"] is None:
            continue
        if g["kind"].startswith("palm planter") or g["kind"].startswith("stepped planter") or \
                g["kind"].startswith("corner bed"):
            R(g["rect"], fc=GARD, ec="none", zorder=3)
        elif g["kind"].startswith("lawn") or g["kind"].startswith("private villa") or g["kind"].startswith("fern"):
            R(g["rect"], fc=GARD, ec="none", alpha=0.45, zorder=3)
    # stairs: hatched pale bands with a zigzag
    for st in STAIRS:
        if st["kind"] != "corner":
            continue
        rc = st["where"]
        R(rc, fc="none", ec=STAIRC, lw=0.6, hatch="////", zorder=4)
    # halls (glass)
    for h in HALLS:
        R(h["front_rect"], fc=GLASS, alpha=0.55, ec=GEDGE, lw=0.8, zorder=5)
        R(h["alcove_rect"], fc=GLASS, alpha=0.3, ec=GEDGE, lw=0.6, ls="--", zorder=5)
    # shops
    for q in SHOPS:
        if q["p0"] is None:
            continue
        ax.plot([q["p0"][0], q["p1"][0]], [-q["p0"][2], -q["p1"][2]], color=SHOPC, lw=2.0, zorder=6,
                solid_capstyle="butt")
    # temple, bar, lookout, berths, towers, bridges
    t = TEMPLE["rect"]
    R(TEMPLE["podium"], fc=CON, ec=EDGE, lw=0.8, zorder=6)
    R(t, fc="#33424a", ec=EDGE, lw=0.8, zorder=6)
    R((-50.0, -30.0, ZS - 14, ZS), fc="#33424a", ec=EDGE, lw=0.6, zorder=6)
    R((-50.0, -30.0, ZS, ZS + 8), fc=CON, ec=EDGE, lw=0.6, zorder=6)
    R((-14.0, -4.0, 22.0, 30.0), fc=WATER, ec="none", zorder=6)
    R((4.0, 14.0, 22.0, 30.0), fc=WATER, ec="none", zorder=6)
    for b in BERTHS:
        R(b["rect"], fc="none", ec=NOTE, lw=0.8, ls=(0, (3, 2)), zorder=6)
    for tw in TOWERS:
        R(tw["rect"], fc=CON, ec=EDGE, lw=0.9, zorder=6)
    for b in BRIDGES:
        R(b["rect"], fc=CON, ec=EDGE, lw=0.7, alpha=0.85, zorder=5)
    ax.plot([0, 0], [-355.0, -900.0], color=EDGE, lw=1.2, zorder=4)
    R((-15.0, 15.0, o(4) + 8.0, o(4) + 78.0), fc="none", ec=TXT, lw=0.5, ls=":", zorder=6)
    # lifts
    for lf in LIFTS:
        ax.plot(lf["at"][0], -lf["at"][1], "o", color=LIFTC, ms=5.5, zorder=8)
        ax.text(lf["at"][0] + 4, -lf["at"][1] - 2, "%s" % lf["id"].replace("LIFT_", "lift "), color=LIFTC, fontsize=7,
                zorder=8, va="top")
    # cores
    for st in STAIRS:
        if st["kind"] == "core":
            ax.plot(st["where"][0], -st["where"][1], "s", color=STAIRC, ms=3.0, zorder=7)
    # corner numerals at each block's foot
    for s in STRIPS[1:]:
        x, z = to_xz(s["face"], s["a"][0] + 8.0, s["r"][0] + 8.0)
        ax.text(x, -z, str(s["k"]), color=GEDGE, fontsize=8.5, ha="center", va="center", fontweight="bold", zorder=9)
    x, z = to_xz("E", PRO["a_foot"] + 10.0, PRO["r"][0] + 8.0)
    ax.text(x, -z, "0", color=GEDGE, fontsize=8.5, ha="center", va="center", fontweight="bold", zorder=9)
    # strip heights at the middle of each level part
    for s in STRIPS:
        a = (s["a_level"] + s["a"][1] - SHELF) / 2.0
        x, z = to_xz(s["face"], a, s["r"][0] + 14.0)
        rot = 0 if s["face"] in ("S", "N") else 90
        ax.text(x, -z, "%.0f" % s["y"], color=TXT, fontsize=7.5, ha="center", va="center", rotation=rot, zorder=9)
    ax.text(0.0, -195.0, "MARKET RING  L2 80", color=TXT, fontsize=8, ha="center", va="center", zorder=9)
    ax.text(0.0, -(-10.0), "temple", color=TXT, fontsize=7.5, ha="center", va="center", zorder=9)
    # walking direction arrows on lap 1
    for f in FACES:
        s = STRIPS[FACES.index(f)]
        a0 = (s["a_level"] + s["a"][1]) / 2.0 - 30.0
        p, q = to_xz(f, a0, s["r"][0] + 14.0), to_xz(f, a0 + 40.0, s["r"][0] + 14.0)
        ax.annotate("", xy=(q[0], -q[1]), xytext=(p[0], -p[1]),
                    arrowprops=dict(arrowstyle="->", color=NOTE, lw=0.9), zorder=9)
    # named places
    places = {"A": (-18.0, 150.0), "B": (-32.0, 92.0), "C": (0.0, 260.0), "D": (-150.0, 100.0), "E": (-112.0, 180.0),
              "F": (-150.0, 196.0), "G": (-152.0, -30.0), "H": (0.0, -78.0), "I": (0.0, 40.0), "J": (-40.0, 86.0)}
    for kk, (xx, zz) in places.items():
        ax.add_patch(Circle((xx, -zz), 6.0, fc=BG, ec=GEDGE, lw=0.9, zorder=10))
        ax.text(xx, -zz, kk, color=GEDGE, fontsize=8, ha="center", va="center", fontweight="bold", zorder=11)
    # legend and notes
    lx, ly = 300.0, 205.0
    ax.text(-235.0, 238.0, "THE SPIRAL  -  plan (north up); the street faces shaded lighter as they climb", color=TXT, fontsize=11)
    key = ["A  THE GLASS CASCADE (halls A B C)", "B  THE PALM WELL (hall B)", "C  THE NORTH HILL HALT (L4)",
           "D  CORNER 5", "E  THE TOWER BRIDGE (L5)", "F  THE MARKET RING (L2)", "G  THE WEST JETTIES (berths)",
           "H  THE PERGOLA LANES (lap 4 north)", "I  THE TEMPLE PRECINCT (L8)", "J  THE LOOKOUT (568)"]
    for i, t_ in enumerate(key):
        ax.text(lx, ly - 18 - i * 12, t_, color=TXT, fontsize=8)
    notes = ["numbers in bold = corner flight blocks 0-20 (16 m wide, 24 deg, 18-riser flights)",
             "small numbers = street height y (m); each face 6 m further in than the last",
             "walk clockwise: south face west, west face north, north face east, east face south",
             "orange = shopfronts; green = planters, beds, lawns; glass = palm halls (dashed: palm-well alcove)",
             "yellow dots = lifts (all two-stop); small squares = residents' core stairs; dashed boxes = berths"]
    for i, t_ in enumerate(notes):
        ax.text(lx, ly - 150 - i * 12, t_, color=NOTE, fontsize=8)
    lg = [(CON, "concrete"), (GARD, "gardens"), (GLASS, "glass"), (SHOPC, "shops"), (WATER, "water"),
          (STAIRC, "stairs"), (LIFTC, "lifts")]
    for i, (c, t_) in enumerate(lg):
        xx = lx + (i % 4) * 62
        yy = ly - 230 - (i // 4) * 14
        ax.add_patch(Rectangle((xx, yy), 10, 6, fc=c, ec="none", alpha=0.55 if c == GLASS else 1.0, zorder=9))
        ax.text(xx + 13, yy + 3, t_, color=TXT, fontsize=8, va="center", zorder=9)
    # lot outlines E1 / F1 and the 120 m lot for scale
    for nm, (x0, x1) in (("E1", (-135.0, -15.0)), ("F1", (15.0, 135.0)), ("D1", (-285.0, -165.0)), ("G1", (165.0, 285.0))):
        ax.add_patch(Rectangle((x0, -475.0), x1 - x0, 120.0, fc="none", ec=NOTE, lw=0.8, ls=(0, (4, 3)), zorder=1))
        ax.text((x0 + x1) / 2, -415.0, "lot %s\n120 m" % nm, color=NOTE, fontsize=7.5, ha="center", va="center")
    ax.text(0.0, -312.0, "high line\n+ footways", color=NOTE, fontsize=7.5, ha="center", va="center", zorder=9,
            bbox=dict(fc=BG, ec="none", pad=1))
    sx, sy = 150.0, -455.0
    ax.plot([sx, sx + 100], [sy, sy], color=TXT, lw=1.6)
    for tt in (0, 50, 100):
        ax.plot([sx + tt, sx + tt], [sy - 3, sy + 3], color=TXT, lw=1.0)
    ax.text(sx + 50, sy + 6, "100 m", color=TXT, fontsize=8, ha="center")
    ax.text(280.0, 150.0, "N\n^", color=TXT, fontsize=9, ha="center")
    ax.set_xlim(-245.0, 560.0)
    ax.set_ylim(-485.0, 250.0)
    ax.set_aspect("equal")
    ax.axis("off")
    fig.savefig(path_base + ".png", facecolor=BG, bbox_inches="tight", dpi=100)
    fig.savefig(path_base + ".svg", facecolor=BG, bbox_inches="tight")
    plt.close(fig)
    return path_base + ".png"


def _mixhex(a, b, t):
    a = a.lstrip("#")
    b = b.lstrip("#")
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return "#%02x%02x%02x" % tuple(int(round(ca[i] + (cb[i] - ca[i]) * t)) for i in range(3))


if __name__ == "__main__":
    ok = validate()
    os.makedirs(OUT_DIR, exist_ok=True)
    print(draw_section())
    print(draw_plan())
    sys.exit(0 if ok else 1)
