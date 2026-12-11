#!/usr/bin/env python3
"""spiral2_model.py -- THE GARDENS, direction C reworked: THE SPIRAL with B's fine steps.
A parametric model in three width presets (compact, mid, broad), a validator and a massing builder
for the gk3d paint kit. spiral_model.py (the old C) is left as it was.

    python gardens/concepts/spiral2_model.py --preset mid     validate one preset (prints the checks)
    python gardens/concepts/spiral2_model.py --all            validate all three presets (subprocesses)

    import os; os.environ["SPIRAL2_PRESET"] = "broad"        # BEFORE the import; default "mid"
    from spiral2_model import MODEL, build_massing, surface_y
    build_massing(scene, lod="far")                            tiers (cut into cells), flight blocks,
                                                               glass cascade, halt, towers, bridges
    build_massing(scene, lod="near", near=(x, z, r))           + true flights, planters, rails within r

COORDINATES: local metres, origin at the plinth centre, x east, z SOUTH (+z is the city face), y world
height. The canyon axis is x 0 (world x 150). World d of a local z: d = SITE_WORLD[1] - z.

THE SCHEME. Ledge levels are world levels that run all round the mountain as horizontal bands: the
L2 ring, four plinth ledges up to L3, then eight levels per lap (half the street's rise per face),
45 treads in all from L2 to the summit. On each face every eighth level is the STREET (a deep shelf);
the others are narrow garden ledges. Each face's street sits two ledge levels above the previous
face's, so the one street winds clockwise and climbs a city layer per lap, exactly as in the old C.
Every riser is battered (talud). Tier m is the solid between level m and level m+1; its four faces
stand at the riser feet of level m and lean in to the edges of level m+1.

CUTS. Tiers are cut (in plan, per face, over an a-range) by: the corner flight blocks (a notch two
levels high at the start of each face, filled by a stepped wedge whose top is the flight), the
three cascade halls (a ravine 60 m wide, one lap high, back to a vertical back wall), the halt
cutting, the summit lift bay and the public stair bands (a groove one ledge step deep). A tier with
cuts is split into convex cells (each a gk3d tier), and the walls that the cuts expose are emitted as
quads. Nothing is subtracted at paint time.

FACE FRAME: on face f, a runs along the walking direction and r is the distance out from the centre.
to_xz(f, a, r) gives plan (x, z). Faces in walking order: S (walked west), W (north), N (east), E (south).
"""
from __future__ import annotations

import math
import os
import sys
from collections import Counter, deque

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = "C:/code/darkdeco/screenshots/gardens/_work"


def _preset_from_argv():
    if __name__ == "__main__" and "--preset" in sys.argv:
        i = sys.argv.index("--preset")
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
    return None


PRESET = (_preset_from_argv() or os.environ.get("SPIRAL2_PRESET", "mid")).strip().lower()

# ---------------------------------------------------------------------------------------------
# presets. Everything else follows from these numbers (see _derive).
#   D       street shelf depth on every face
#   b       batter of every riser (the talud), metres per riser
#   R       the L2 market ring's depth
#   d       ledge depth per face: S (city face), W and E (the flanks), N (the back)
#   summit  summit platform size x and z at L8 (the base follows from it)
# round 5 (the crown): the summit is wider (x) on every preset so that the guild hall can be a broad temple block
# (86 / 112 / 122 m) with a walk and the lift bay beside it; compact also grows in z. The slopes do not change
# (they follow from the treads); the base grows by the same amount. Broad keeps z 124: its north foot is at
# d 1214.1 of the site's 1215.
# ---------------------------------------------------------------------------------------------
PRESETS = {
    "compact": {"D": 16.0, "b": 0.5, "R": 12.0, "d": {"S": 2.35, "W": 2.35, "E": 2.35, "N": 2.35},
                "summit": (124.0, 124.0), "foot": 6.0,
                "note": "about the old footprint; planted cornices with balconies on every ledge"},
    "mid": {"D": 18.0, "b": 0.75, "R": 16.0, "d": {"S": 3.25, "W": 3.25, "E": 3.25, "N": 2.25},
            "summit": (150.0, 116.0), "foot": 6.0,
            "note": "narrow garden-flat galleries on the city face and flanks, cornices on the back"},
    "broad": {"D": 18.0, "b": 1.0, "R": 20.0, "d": {"S": 4.4, "W": 4.4, "E": 4.4, "N": 2.5},
              "summit": (160.0, 124.0), "foot": 5.0,
              "note": "garden-flat galleries on the city face and flanks (B's rhythm), cornices on the back"},
}
if PRESET not in PRESETS:
    raise SystemExit("SPIRAL2_PRESET must be one of %s, not %r" % (", ".join(PRESETS), PRESET))
P = PRESETS[PRESET]

LAYERS = {1: 0.0, 2: 80.0, 3: 144.0, 4: 244.0, 5: 316.0, 6: 412.0, 7: 480.0, 8: 568.0}
GROUND_Y = -450.0
PLINTH_Y0 = -150.0
FACES = ("S", "W", "N", "E")
FI = {f: i for i, f in enumerate(FACES)}
PREV = {"S": "E", "W": "S", "N": "W", "E": "N"}
NEXT = {"S": "W", "W": "N", "N": "E", "E": "S"}
NORMAL = {"S": (0.0, 1.0), "W": (-1.0, 0.0), "N": (0.0, -1.0), "E": (1.0, 0.0)}   # outward (x, z)
WALK = {"S": (-1.0, 0.0), "W": (0.0, -1.0), "N": (1.0, 0.0), "E": (0.0, 1.0)}     # walking (x, z)

D = P["D"]                  # street shelf
SHELF = D                   # old name kept for painters
BATTER = P["b"]
RING = P["R"]
LEDGE = dict(P["d"])
FOOT = P["foot"]            # plinth batter from L2 down to PLINTH_Y0
EDGE_PLANTER = 3.0 if D < 17 else 3.5
SHOP_DEPTH = 4.0 if D < 17 else 5.0      # arcade depth in front of the shop band (part of the shelf)
WALK_W = D - EDGE_PLANTER - SHOP_DEPTH   # clear walk between planter and arcade
FORE_W = SHOP_DEPTH
SHOP_H = 6.0                # shop band height at the riser foot (behind the arcade)
N_PLINTH = 5                # treads from L2 to L3: the ring + four plinth ledges

# walking rules (research_walk section 7)
STAIR_DEG = 24.0
STAIR_W = 16.0              # every corner flight; the street must be at least this deep (D >= STAIR_W)
SIDE_WALL = 1.1
LANDING = 3.5
RISER = 0.15
MAX_RISERS = 18
BAND_W = 12.0               # public stair band: two 5 m scissor flights between solid walls
BAND_LANE = 5.0
CORE_DEG = 27.8
CORE_W = 4.0
WELL_DEG = 24.0
WELL_LANE = 6.0
WELL_LANDING = 6.0
# the walk structure (round 4): real stair halls in the bands, real palm wells
RISER_MIN, RISER_MAX = 0.15, 0.17   # every riser of a band or well flight lies in this range
SLAB = 0.45                 # vertical thickness of every flight and landing slab (waist plus riser)
BAND_SPINE = 2.0            # the solid spine wall between a band's two 5 m lanes (5 + 2 + 5 = BAND_W)
BAND_BACK = 5.0             # the turning landing at the back of each stair hall (across both lanes)
BAND_MID = LANDING          # the landing between two flights of one lane
HEAD_LINTEL = 1.5           # the lintel over a band's head door (it carries the ledge above the door)
CLEAR_UNDER = 2.6           # clear height where a walk structure (flight, landing, street slab) lies above
CLEAR_OPEN = 5.5            # clear height everywhere else (under rock or a roof)
WELL_W = 24.0               # each palm well: a square spiral 24 x 24 m round an open well 12 x 12 m
WELL_OFF = 8.0              # the well tower stands this far behind the hall's back wall (portals lead in)
WELL_PASS_W = 8.0           # the passages from the back galleries into the well
WELL_DOOR_H = 6.0           # hall C's well: the door in S16's riser is this tall
PUBLIC_MIN_LEN = 24.0       # a public gallery run is at least this long
PUBLIC_MIN_WALK = 1.75      # and keeps at least this much clear walk beside its planter
PRIVATE_FROM_Y = 480.0      # lap 5 (L7-L8): the villa terraces, private
WALK_V, RUN_V = 1.3, 3.4
LIFT_V, LIFT_RAMP_LONG, LIFT_RAMP_SHORT = 10.0, 6.0, 3.0
LIFT_BOARD = 5.0
FLAT_BAY = 12.0             # frontage of one garden flat

# cascade, halt, summit
# THE GLASS CASCADE: three halls stacked on ONE axis, the canyon axis (x 0), one above the other up the
# city face, as in the C the owner picked. Each hall is a vertical arched glass FRONT at the inner edge of
# its street (a round arch on straight sides), a HORIZONTAL glazed barrel vault at crest height running
# back from the front until it meets the stepped slope, and a back hall under the mountain behind that line
# (to the next street's riser foot). Two plain concrete fins frame each front up to the springing line.
# Each front is a BROAD HALF-ROUND: a semicircular arch (radius = half the width) on low straight sides of
# 4 to 12 m, so it reads as a palm house and a deco sunburst and echoes the shell on the crown. The widths
# taper up the mountain; the crests stay at least 12 m under the next street, so a band of garden ledges
# separates each arch from the one above. Solid concrete shoulders fill the haunches beside each vault up to
# a planted deck, and the tiers above the deck are cut only to the vault's line, so no hall is open to the
# sky anywhere. Hall A is also the train shed of the halt.
# compact: hall B is held by the corner-12 flight (x 44) in its band above, hall C by the corner-16 flight
# (x 31). mid: hall C's lift court must clear the corner-16 flight (east, x 50) or the summit lift bay (west,
# x -56..-44) at its top stop, so C is 70 m. broad has room for all three.
HALL_WIDTHS = {"compact": (96.0, 72.0, 50.0), "mid": (108.0, 96.0, 70.0), "broad": (112.0, 100.0, 88.0)}
HALL_Y = {"A": (244.0, 316.0), "B": (316.0, 412.0), "C": (412.0, 480.0)}   # hall floor, next street (fixed levels)
SIDES_MIN, SIDES_MAX = 4.0, 12.0        # the straight sides under the half-round
CREST_CLEAR = 12.0                      # a crest stays at least this far under the next street
HALL_XS = {hid: (-w / 2.0, w / 2.0) for hid, w in zip("ABC", HALL_WIDTHS[PRESET])}


def _sides(hid):
    """the straight sides: as tall as allowed (12 m) while the crest keeps CREST_CLEAR under the next street"""
    y0, y1 = HALL_Y[hid]
    R = (HALL_XS[hid][1] - HALL_XS[hid][0]) / 2.0
    return min(SIDES_MAX, y1 - CREST_CLEAR - y0 - R)


HALL_SIDES = {hid: _sides(hid) for hid in "ABC"}
HALL_GABLE = {hid: HALL_SIDES[hid] + (HALL_XS[hid][1] - HALL_XS[hid][0]) / 2.0 for hid in "ABC"}   # front height
DECK_RISE = 0.5             # the shoulder deck: the highest ledge level at or under the springing + 0.5 R
FIN_T = 5.0                 # the concrete fins either side of each front (4-6 m thick)
FIN_PROUD = 1.0             # how far a fin's face stands proud of the glass line
GAL_MIN_HW = 9.0            # a gallery level needs this clear half-width (two 6 m terraces, 6 m apart)
COURT_MIN_W = 4.3           # a court never narrower than this (the 3.4 m lift slot and its walls)
COURT_CLEAR = 6.0           # a court keeps this far from any corner-flight notch on the tiers it spans
LIFT_WALL = 3.0             # a hall lift's slot (overrun and top door) keeps this much wall from the next hall's
#                             open court slots (round 5: the courts of the hall above are narrowed on that side)
SHOULDER_SLICE = 1.0        # the shoulders are stacked 1 m slices whose inner edge follows the arch line
SHOULDER_INTRUDE_MAX = 0.6  # round 6: a slice's inner edge (the arch at its top) stands at most this inside the arch
SLOT_W = 6.0                # each hall lift rises in a lift court (a vertical slot) just outside one fin; a
#                             matching light court stands outside the other fin, up to the vault's end level
# +1 east of the hall, -1 west. On compact hall B's lift goes west (east, its court would meet the corner-12
# flight); on mid and broad hall C's lift goes east (west, its overrun would stand in the summit lift bay).
HALL_LIFT_SIDE = {"A": -1, "B": (-1 if PRESET == "compact" else 1), "C": (-1 if PRESET == "compact" else 1)}
HALL_LIFT_IN = SLOT_W / 2.0  # (old name) the lift stands in the middle of its court
HALL_X = HALL_XS["A"]       # old name: hall A only. Use HALLS[i]["x"] for each hall.
HALL_R = (HALL_X[1] - HALL_X[0]) / 2.0           # hall A's vault radius (each hall: HALLS[i]["vault"]["radius"])
HALT_X = (-12.0, 12.0)      # the halt's platforms span this (track on x 0), inside hall A
TRACK_X = 0.0
PLAT_EDGE = 2.2
PLAT_L = 70.0               # platform length aimed for (>= 60)
PLAT_OUT = 25.0             # platforms may run out this far in front of hall A's glass, on the viaduct head
TRAIN_L, TRAIN_W, TRAIN_ROOF = 52.0, 3.2, 267.0
DECK_TOP, PLAT_Y = 262.4, 263.5
CONCOURSE = 8.0             # cross gallery between the buffers and hall A's back wall (dropped where too short)
# the opening in hall A's glass for the viaduct and both side platforms (x -12..12): the platforms run out in
# front of the glass, so the opening takes their whole width and its 1 m frame posts stand outside them
PORTAL = {"x": (-13.0, 13.0), "y": (DECK_TOP - 3.0, 270.5)}
# the railway switch (round 5): SPIRAL2_RAILWAY=on|off in the environment, default off (MODEL["railway"])
RAILWAY_DEFAULT = False
RAILWAY = os.environ.get("SPIRAL2_RAILWAY", "on" if RAILWAY_DEFAULT else "off").strip().lower() in ("on", "1", "true", "yes")
SUMMIT_EDGE = 18.0          # corner 20 climbs onto the summit inside this strip
TW_GAP, TW_W = 18.0, 20.0


def r2(v):
    return round(float(v), 2)


def rr(rect):
    return tuple(r2(c) for c in rect)


# ---------------------------------------------------------------------------------------------
# levels and the face profiles
# ---------------------------------------------------------------------------------------------
def _levels():
    lv = [LAYERS[2] + i * (LAYERS[3] - LAYERS[2]) / N_PLINTH for i in range(N_PLINTH)]
    for n in range(5):
        lo, hi = LAYERS[n + 3], LAYERS[n + 4]
        for j in range(8):
            lv.append(lo + j * (hi - lo) / 8.0)
    lv.append(LAYERS[8])
    return lv


LV = _levels()               # LV[m], m = 0 (L2 ring) .. 45 (summit)
NM = len(LV)                 # 46
M_TOP = NM - 1               # the summit level index


def m_of_idx(idx):
    return N_PLINTH + idx


def is_street(f, m):
    idx = m - N_PLINTH
    return 0 <= idx < 40 and idx % 8 == 2 * FI[f]


def tread(f, m):
    if m == 0:
        return RING
    if m >= M_TOP:
        return None
    return D if is_street(f, m) else LEDGE[f]


def _derive():
    """edge distances E[f][m] (outer edge of the tread at level m) from the summit outward"""
    sx, sz = P["summit"]
    top = {"S": None, "N": None, "W": sx / 2.0, "E": sx / 2.0}
    inset = {f: sum(tread(f, m) + BATTER for m in range(M_TOP)) for f in FACES}
    # x: symmetric on the canyon axis; z: base centred on the origin, summit wherever it falls
    EX = sx / 2.0 + inset["W"]
    EZ = (inset["S"] + inset["N"] + sz) / 2.0
    E = {}
    for f in FACES:
        e0 = EX if f in "WE" else EZ
        col = [e0]
        for m in range(M_TOP):
            col.append(col[-1] - tread(f, m) - BATTER)
        E[f] = col
    return EX, EZ, E, inset


EX, EZ, E, INSET = _derive()


def e(f, m):
    return E[f][m]


def foot_dist(f, m):
    """distance of tier m's riser foot (the inner edge of tread m) on face f"""
    return E[f][m] - tread(f, m)


SUMMIT_RECT = (-E["W"][M_TOP], E["E"][M_TOP], -E["N"][M_TOP], E["S"][M_TOP])
ZS = SUMMIT_RECT[3]          # the summit's south edge (old name)
PLINTH_TOP = (-EX, EX, -EZ, EZ)
PLINTH_FOOT = (-EX - FOOT, EX + FOOT, -EZ - FOOT, EZ + FOOT)
SITE_WORLD = (150.0, 501.0 + EZ + FOOT)       # world (x, d) of the local origin: south foot at d 501
CITY_EDGE_Z = SITE_WORLD[1] - 465.0           # local z of the grid's north edge (d 465)


def slope_deg(f):
    return math.degrees(math.atan2(LAYERS[8] - LAYERS[2], INSET[f]))


# ---------------------------------------------------------------------------------------------
# face frame
# ---------------------------------------------------------------------------------------------
def to_xz(f, a, r):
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
    p, q = to_xz(f, a0, r0), to_xz(f, a1, r1)
    return (min(p[0], q[0]), max(p[0], q[0]), min(p[1], q[1]), max(p[1], q[1]))


def a_extent(f, m):
    """a-range of face f's tread at level m (from the start corner to the end corner)"""
    return (-E[PREV[f]][m], E[NEXT[f]][m])


def a_to_coord(f, a0, a1):
    """a-range on face f -> ("x" | "z", lo, hi)"""
    if f == "S":
        return ("x", -a1, -a0)
    if f == "N":
        return ("x", a0, a1)
    if f == "W":
        return ("z", -a1, -a0)
    return ("z", a0, a1)


def _P3(f, a, r, y):
    x, z = to_xz(f, a, r)
    return (x, y, z)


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
    tread_m = rh / math.tan(math.radians(deg))
    run = tread_m * risers
    L = n * run + (n - 1) * landing
    path = n * math.hypot(run, rf) + (n - 1) * landing
    return {"rise": r2(rise), "flights": n, "rise_per_flight": round(rf, 3), "risers_per_flight": risers,
            "riser_m": round(rh, 4), "tread_m": round(tread_m, 3), "run_per_flight": round(run, 3),
            "slope_deg": round(math.degrees(math.atan2(rh, tread_m)), 2), "landing": landing,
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


def scissor_stair(rise, lane=BAND_LANE):
    """public stair band: scissor flights (two lanes side by side in the band, a landing at each
    end), a level landing on every ledge it passes. rise -> dict"""
    fb = flight_block(rise, STAIR_DEG, LANDING)
    fb = dict(fb)
    fb["kind"] = "scissor"
    fb["lane"] = lane
    fb["footprint_depth"] = r2(fb["run_per_flight"] + 2 * LANDING)
    fb["path"] = r2(fb["flights"] * math.hypot(fb["run_per_flight"], fb["rise_per_flight"]) +
                    fb["flights"] * (LANDING + lane))
    return fb


def well_stair(rise, width=32.0, depth=24.0):
    """square spiral stair round a palm well (in the back corner of each hall)"""
    fb = flight_block(rise, WELL_DEG, WELL_LANDING)
    long_side = width - 2 * WELL_LANE
    short_side = depth - 2 * WELL_LANE
    ok_fit = (2 * fb["run_per_flight"] + LANDING <= long_side + 1e-6) and (fb["run_per_flight"] <= short_side + 1e-6)
    path = fb["flights"] * math.hypot(fb["run_per_flight"], fb["rise_per_flight"]) + fb["flights"] * (WELL_LANDING * 0.8)
    fb.update({"kind": "palm well", "footprint": (r2(width), r2(depth)), "lane": WELL_LANE,
               "well": (r2(long_side), r2(short_side)), "headroom": round(6 * fb["rise_per_flight"], 2),
               "fits": ok_fit, "path": round(path, 1)})
    return fb


# ---------------------------------------------------------------------------------------------
# the street strips (k = 0..19 street faces, 20 the summit's south edge) and their corner flights
# ---------------------------------------------------------------------------------------------
def face(k):
    return "S" if k >= 20 else FACES[k % 4]


def lap(k):
    return min(5, k // 4 + 1)


def m_street(k):
    return M_TOP if k >= 20 else m_of_idx(2 * k)


def Y(k):
    if k <= -1:
        return LAYERS[2]
    return LV[m_street(k)]


def _strip(k):
    f = face(k)
    m = m_street(k)
    r1 = E[f][m]
    r0 = E[f][m] - (SUMMIT_EDGE if k == 20 else D)
    a_start, a_end = a_extent(f, m)
    # the corner flight on this face: from the previous street (or the ring for k = 0)
    if k == 0:
        m_lo = 0
        a_foot = -(E["E"][0] - RING)
        r_out = E["S"][0] - RING
        st = flight_block(Y(0) - LAYERS[2])
        name = "THE MARKET STAIR (corner 0), from the ring"
    else:
        m_lo = m - 2
        a_foot = -(E[PREV[f]][m_lo] - D)
        r_out = foot_dist(f, m_lo)
        st = flight_block(LV[m] - LV[m_lo])
        name = "corner %d" % k
    a_level = a_foot + st["length"]
    level = rect_af(f, a_level, a_end, r0, r1)
    zone = rect_af(f, a_start, a_end, r0, r1)
    out = {"k": k, "id": "SUMMIT_S" if k == 20 else "S%d" % k, "face": f, "lap": 6 if k == 20 else lap(k),
            "m": m, "y": r2(LV[m]), "r": (r2(r0), r2(r1)), "a": (r2(a_start), r2(a_end)),
            "a_level": r2(a_level), "a_foot": r2(a_foot), "zone": rr(zone), "level_rect": rr(level),
            "length": r2(a_end - a_start), "level_length": r2(a_end - a_level), "stair": st,
            "corner": k, "flight": {"name": name, "m_lo": m_lo, "m_hi": m, "y0": r2(LV[m_lo]), "y1": r2(LV[m]),
                                    "a0": r2(a_foot), "a1": r2(a_level), "r_in": r2(r0 if k < 20 else r0),
                                    "r_out": r2(r_out), "stair_r": (r2(r0), r2(r0 + STAIR_W)),
                                    "planter_r": (r2(r0 + STAIR_W + SIDE_WALL), r2(r_out))}}
    if k == 20:
        # round 5: the last flight (corner 20, S19 -> the summit) runs in a TRENCH behind the summit's south edge:
        # tiers 43 and 44 are cut only over the stair's own 16 m (a column, not a notch), so their outer 2 m stay
        # as a screen wall with a parapet on top. From the south (every camera is below 568) the flight is hidden
        # and the top reads as level steps under the guild hall, not as a raking plane.
        r_scr = r0 + STAIR_W
        out["flight"]["screened"] = True
        out["flight"]["planter_r"] = None
        out["flight"]["trench"] = {"a": (r2(a_foot - 2.0), r2(a_level)), "r": (r2(r0), r2(r_scr)), "m": (m_lo, m - 1),
                                   "rect": rr(rect_af(f, a_foot - 2.0, a_level, r0, r_scr)),
                                   "screen": {"r": (r2(r_scr), r2(r1)), "y": (r2(LV[m_lo]), r2(LV[m])),
                                              "parapet_y": r2(LV[m] + 1.1)},
                                   "note": "the flight in a 16 m trench between the summit (north) and a 2 m screen "
                                           "wall (south, the outer part of tiers 43-44, parapet to 569.1); parapets "
                                           "on both rims"}
    return out


STRIPS = [_strip(k) for k in range(21)]


def o(k):
    """outer edge of street strip k on its face (old name kept for painters)"""
    return STRIPS[k]["r"][1]


# ---------------------------------------------------------------------------------------------
# halls, halt, summit bay, bands -> cuts
# ---------------------------------------------------------------------------------------------
def _arch_w(R, spring, y):
    """half-width of a half-round vault (radius R, springing at spring) at height y"""
    if y <= spring:
        return R
    return math.sqrt(max(0.0, R * R - (y - spring) ** 2))


def _hall_palms(hid, x0, x1, z_back, z_front, keep_out, R=None, spring=None, y0=None, w_deck=None):
    """palms on a hall floor: a loose grid, 20-30 m tall, clear of the keep-out rects; each crown stays under
    the vault (2 m clear) and inside the shoulders' line"""
    out = []
    i = 0
    z = z_back + 4.0
    row = 0
    xc = (x0 + x1) / 2.0
    while z <= z_front - 4.0:
        x = x0 + (4.5 if row % 2 == 0 else 8.5)
        while x <= x1 - 5.0:
            if not any(r[0] - 2.0 <= x <= r[1] + 2.0 and r[2] - 2.0 <= z <= r[3] + 2.0 for r in keep_out):
                h = 20.0 + ((i * 7 + row * 3 + len(hid)) % 11)
                cr = 3.5 + (h - 20.0) * 0.15
                ok = True
                if R is not None:
                    xo = abs(x - xc) + cr
                    top = y0 + h
                    above = min([v for v in LV if v >= top + 2.0] or [top + 2.0])
                    ok = xo < R and spring + math.sqrt(max(0.0, R * R - xo * xo)) >= top + 2.0 and \
                        xo <= _arch_w(R, spring, above) - 0.5 and (xo <= w_deck - 1.0 or top + 2.0 <= spring)
                if ok:
                    out.append({"p": (r2(x), r2(z)), "h": r2(h), "crown_r": r2(cr)})
                    i += 1
            x += 8.0
        z += 7.0
        row += 1
    return out


def _riser_count(rise):
    """risers for one flight of this rise: as few as possible with each riser in RISER_MIN..RISER_MAX"""
    n = max(1, int(math.ceil(rise / RISER_MAX - 1e-9)))
    return n


def _flight_numbers(rise):
    """one flight of this rise at exactly STAIR_DEG: risers, riser height, tread, run"""
    n = _riser_count(rise)
    rh = rise / n
    tr = rh / math.tan(math.radians(STAIR_DEG))
    return n, rh, tr, n * tr


def _well_layout(hid, wx0, z_back, y0, y1, m0, m1, gal_levels, h_lap, exit_to):
    """the palm well of one hall: a square spiral in a tower behind the hall's back wall.
    Each turn: the south lane is a level landing (at y0 + k * dT), then one flight each up the west, north and
    east lanes. The galleries are at ledge levels, so dT = h_lap / k meets every one of them on a south landing.
    A portal at the hall floor and a passage at each gallery level lead from the back wall to the south lane;
    above the back hall the tower is an enclosed shaft. It tops out in the next hall's floor (A, B) or at a door
    in the next street's riser (C)."""
    W = WELL_W
    lw = WELL_LANE
    wx1 = wx0 + W
    wz1 = z_back - WELL_OFF
    wz0 = wz1 - W
    k = 1
    while h_lap / k / 3.0 > MAX_RISERS * RISER_MAX + 1e-9:
        k += 1
    dT = h_lap / k
    rf = dT / 3.0
    nr, rh, tr, run = _flight_numbers(rf)
    turns = int(round((y1 - y0) / dT))
    flights, landings = [], []
    for t in range(turns + 1):
        yk = y0 + t * dT
        landings.append({"id": "S%d" % t, "lane": "south", "rect": rr((wx0, wx1, wz1 - lw, wz1)), "y": round(yk, 4),
                         "turn": t})
        if t == turns:
            break
        # west lane: north from the SW corner
        flights.append({"lane": "west", "rect": tuple(round(v, 3) for v in (wx0, wx0 + lw, wz1 - lw - run, wz1 - lw)), "axis": "z",
                        "y_at_lo": round(yk + rf, 4), "y_at_hi": round(yk, 4), "risers": nr, "riser": round(rh, 4),
                        "tread": round(tr, 4), "turn": t})
        landings.append({"id": "W%d" % t, "lane": "west", "rect": rr((wx0, wx0 + lw, wz0, wz1 - lw - run)),
                         "y": round(yk + rf, 4), "turn": t})
        flights.append({"lane": "north", "rect": tuple(round(v, 3) for v in (wx0 + lw, wx0 + lw + run, wz0, wz0 + lw)), "axis": "x",
                        "y_at_lo": round(yk + rf, 4), "y_at_hi": round(yk + 2 * rf, 4), "risers": nr, "riser": round(rh, 4),
                        "tread": round(tr, 4), "turn": t})
        landings.append({"id": "N%d" % t, "lane": "north", "rect": rr((wx0 + lw + run, wx1, wz0, wz0 + lw)),
                         "y": round(yk + 2 * rf, 4), "turn": t})
        flights.append({"lane": "east", "rect": tuple(round(v, 3) for v in (wx1 - lw, wx1, wz0 + lw, wz0 + lw + run)), "axis": "z",
                        "y_at_lo": round(yk + 2 * rf, 4), "y_at_hi": round(yk + 3 * rf, 4), "risers": nr, "riser": round(rh, 4),
                        "tread": round(tr, 4), "turn": t})
        landings.append({"id": "E%d" % t, "lane": "east", "rect": rr((wx1 - lw, wx1, wz0 + lw + run, wz1 - lw)),
                         "y": round(yk + dT, 4), "turn": t})
    # passages: the floor portal (full width, the first tier) and one 8 m passage at each gallery level, on the
    # well's side nearer the axis
    if wx1 <= 0.0:
        px = (wx1 - 1.0 - WELL_PASS_W, wx1 - 1.0)
    else:
        px = (wx0 + 1.0, wx0 + 1.0 + WELL_PASS_W)
    passages = [{"id": "PORTAL", "rect": rr((wx0, wx1, wz1, z_back)), "y": r2(y0), "tiers": (m0, m0),
                 "to": "HALL_" + hid, "note": "the portal from the hall floor into the well (one tier tall)"}]
    for (v, glo, ghi) in gal_levels:
        mg = min(range(NM), key=lambda m: abs(LV[m] - v))
        t0, t1 = max(wx0, glo), min(wx1, ghi)
        if t1 - t0 >= WELL_PASS_W:
            # a straight passage where the well's south lane and the back gallery overlap, nearest the axis side
            x1 = min(px[1], t1)
            x0 = max(t0, x1 - WELL_PASS_W)
            gx = (x0, x0 + WELL_PASS_W)
        else:
            # a corridor inside the back wall from the well's window along to the gallery's nearer end
            gw = (glo, glo + WELL_PASS_W) if (glo + ghi) > (px[0] + px[1]) else (ghi - WELL_PASS_W, ghi)
            gx = (min(px[0], gw[0]), max(px[1], gw[1]))
        passages.append({"id": "GAL_%.0f" % v, "rect": rr((gx[0], gx[1], wz1, z_back)), "y": r2(v), "tiers": (mg, mg),
                         "to": "GALLERY_%s_%.0f" % (hid, v),
                         "note": "a passage through the back wall from the back gallery to the well's south landing"})
    columns = [{"id": "WELL_" + hid, "rect": rr((wx0, wx1, wz0, wz1)), "m0": m0,
                "m1": m1 if exit_to.startswith("S") else m1 - 1, "kind": "well shaft"}]
    for p in passages:
        columns.append({"id": "WELL_%s_%s" % (hid, p["id"]), "rect": p["rect"], "m0": p["tiers"][0],
                        "m1": p["tiers"][1], "kind": "well passage"})
    lintels = []
    if exit_to.startswith("S"):
        # the door in the next street's riser: a passage through tier m1 from the south landing to the riser
        # face, and a lintel that keeps the ledge above the street whole
        dr = (px[0], px[1], wz1, z_back + 1.0)
        columns.append({"id": "WELL_%s_DOOR" % hid, "rect": rr(dr), "m0": m1, "m1": m1, "kind": "well door"})
        lintels.append({"id": "WELL_%s_LINTEL" % hid, "rect": rr((px[0], px[1], wz1, E["S"][m1 + 1])),
                        "y0": r2(y1 + WELL_DOOR_H), "y1": r2(LV[m1 + 1])})
        exit_ = {"kind": "door", "to": exit_to, "y": r2(y1), "door": {"x": rr(px), "z": r2(z_back),
                 "y": (r2(y1), r2(y1 + WELL_DOOR_H))}, "passage": rr(dr),
                 "note": "a door in %s's riser, %.0f m wide and %.0f m tall, from the well's top landing" %
                         (exit_to, WELL_PASS_W, WELL_DOOR_H)}
    else:
        exit_ = {"kind": "stairwell", "to": exit_to, "y": r2(y1), "rect": rr((wx0, wx1, wz0, wz1)),
                 "landing": rr((wx0, wx1, wz1 - lw, wz1)),
                 "note": "the shaft opens in %s's floor %.0f m behind its glass front: the top south landing is "
                         "flush with that floor and a parapet closes the other three sides" % (exit_to, WELL_OFF)}
    path = len(flights) * math.hypot(run, rf) + len(landings) * W * 0.6
    stair = {"rise": r2(y1 - y0), "flights": len(flights), "rise_per_flight": round(rf, 3), "risers_per_flight": nr,
             "riser_m": round(rh, 4), "tread_m": round(tr, 3), "run_per_flight": round(run, 3),
             "slope_deg": round(math.degrees(math.atan2(rh, tr)), 2), "landing": lw, "length": r2(W),
             "path": round(path, 1), "kind": "palm well", "footprint": (r2(W), r2(W)), "lane": lw,
             "well": (r2(W - 2 * lw), r2(W - 2 * lw)), "headroom": round(dT - SLAB, 2),
             "fits": run <= W - 2 * lw + 1e-6, "turn_rise": round(dT, 3), "turns": turns}
    return {"rect": rr((wx0, wx1, wz0, wz1)), "y": (r2(y0), r2(y1)), "lane": lw, "turn_rise": round(dT, 3),
            "turns": turns, "flights": flights, "landings": landings, "passages": passages, "columns": columns,
            "lintels": lintels, "exit": exit_, "void": rr((wx0 + lw, wx1 - lw, wz0 + lw, wz1 - lw)),
            "shaft": {"rect": rr((wx0, wx1, wz0, wz1)), "y": (r2(y0), r2(LV[m1 + 1] if exit_to.startswith("S") else y1)),
                      "note": "behind the back wall the whole way: open to the hall through the portal and the "
                              "gallery passages, enclosed above the back hall's ceiling"},
            "parapets": "a rail on the inner edge of every lane round the open well; a parapet on the south "
                        "landing's south edge wherever no portal or passage meets it",
            "stair": stair}


def _well_x(hid):
    """the well's west edge x: A west of the track; B and C on the side away from their lift, inside the next
    hall's floor (A, B) by 3 m"""
    if hid == "A":
        return -33.0
    side = HALL_LIFT_SIDE[hid]
    nxt = {"B": "C", "C": "C"}[hid]
    rn = (HALL_XS[nxt][1] - HALL_XS[nxt][0]) / 2.0 - 3.0
    return (rn - WELL_W) if side < 0 else -rn


def _gen_halls():
    out = []
    prev_open = None
    prev_slot = None                     # the hall below's lift slot (x range): its overrun stands in this lap's riser
    for hid, k in (("A", 4), ("B", 8), ("C", 12)):
        m0 = m_street(k)
        m1 = m_street(k + 4)
        y0, y1 = LV[m0], LV[m1]
        z_front = foot_dist("S", m0)                 # the street's riser foot = the glass line
        z_back = foot_dist("S", m1)                  # the next street's riser foot = the back hall's back wall
        z_bridge = E["S"][m1]                        # the next street's outer edge
        x0, x1 = HALL_XS[hid]
        R = (x1 - x0) / 2.0
        sides = HALL_SIDES[hid]
        hg = HALL_GABLE[hid]
        spring = y0 + sides
        crest = spring + R
        # the vault is horizontal at crest height. It runs back from the glass until it meets the stepped
        # slope: mc is the highest ledge level at or under the crest; tier mc and those above stay whole over
        # the hall, so the vault ends against tier mc's riser at z_vault and the mountain roofs the back hall.
        mc = max(m for m in range(m0, m1) if LV[m] <= crest + 1e-6)
        z_vault = foot_dist("S", mc)
        # the shoulders: solid concrete over the haunches, from the glass back to the vault's end, from the
        # springing up to a planted deck at ledge level ms (the highest at or under the springing + 0.5 R). The
        # vault stands free above the deck; the tiers from the deck up to the vault's end level are cut only to
        # the vault's line (they wrap it in steps), so nothing beside the vault is open to the sky.
        cand_ms = [m for m in range(m0 + 1, mc + 1) if spring < LV[m] <= spring + DECK_RISE * R + 1e-6]
        ms = max(cand_ms) if cand_ms else mc
        deck_y = LV[ms]
        w_deck = _arch_w(R, spring, deck_y)
        tier_cut = {m: R for m in range(m0, ms)}
        for m in range(ms, mc):
            # inscribed: the tier is cut to the arch's width at its own top, so the vault glass lands on its
            # tread with no gap; where the crest is at the tier's top this is zero and the tier stays whole
            tier_cut[m] = r2(max(0.0, _arch_w(R, spring, LV[m + 1]) - 0.3))
        # round 5: the shoulders start at the arch line. Each is a stack of SHOULDER_SLICE slices whose inner edge is
        # the arch's half-width at the slice's foot, so no concrete stands inside the half-round anywhere and the
        # whole half-round is real glass; the small wedges between the glass and a slice's step are closed air.
        shoulders = []
        for sg in (-1, 1):
            ya = spring
            while ya < deck_y - 1e-6:
                yb = min(deck_y, ya + SHOULDER_SLICE)
                # round 6 (check 4, defect 10): the inner edge is the arch's half-width at the slice's TOP, so no
                # wedge of air stands between the arch line and the slice anywhere (it leaked to the outside); the
                # slice reaches at most arch(ya) - arch(yb) (under 0.6 m) inside the half-round, behind the glass's
                # outer ring
                xi = _arch_w(R, spring, yb)
                xa, xb = sorted((sg * xi, sg * (R + FIN_T)))
                if abs(xb - xa) > 0.05:
                    shoulders.append({"rect": (r2(xa), r2(xb), r2(z_vault - 0.5), r2(z_front)), "y0": r2(ya),
                                      "y1": r2(yb), "side": "east" if sg > 0 else "west"})
                ya = yb
        # the lift court: a vertical slot SLOT_W wide just outside one fin, cut from the street up to the next
        # street, back to the back wall (z_back). The hall lift stands in its back wall; the next street crosses
        # the slot on a short planted bridge, and the lift's top door opens south onto it. A matching light court
        # (planted, no lift) stands outside the other fin, from the street up to the vault's end level, so two
        # slots frame each arch like pilasters.
        side = HALL_LIFT_SIDE[hid]

        def court_x(sg, t0, t1):
            """the court beside the fin on side sg, over tiers t0..t1: SLOT_W wide, narrowed (never under
            COURT_MIN_W) so that it keeps COURT_CLEAR from every south corner-flight notch on those tiers"""
            w = SLOT_W
            inner = x1 + FIN_T if sg > 0 else -(x0 - FIN_T)
            for s_ in STRIPS:
                if s_["face"] != "S":
                    continue
                fl_ = s_["flight"]
                if fl_["m_hi"] - 1 < t0 or fl_["m_lo"] > t1:
                    continue
                n_lo, n_hi = -fl_["a1"], -(fl_["a0"] - 2.0)
                if sg < 0:
                    n_lo, n_hi = -n_hi, -n_lo
                if n_lo >= inner:
                    w = min(w, n_lo - COURT_CLEAR - inner)
            # the lift of the hall below has its overrun and top door in this lap's riser: LIFT_WALL of wall
            if prev_slot is not None:
                s_lo, s_hi = prev_slot if sg > 0 else (-prev_slot[1], -prev_slot[0])
                if s_lo >= inner - 1e-6:
                    w = min(w, s_lo - LIFT_WALL - inner)
            w = r2(max(w, COURT_MIN_W))
            return (x1 + FIN_T, x1 + FIN_T + w) if sg > 0 else (x0 - FIN_T - w, x0 - FIN_T)
        sx = court_x(side, m0, m1 - 1)
        lcx = court_x(-side, m0, mc - 1)
        lx = (sx[0] + sx[1]) / 2.0
        prev_slot = (lx - 1.7, lx + 1.7)
        lift_at, lift_n = (r2(lx), r2(z_back)), (0.0, 1.0)
        head = (r2(lx - 1.7), r2(lx + 1.7), r2(z_back - 3.1), r2(z_back))
        court = (sx[0], sx[1], r2(z_back), r2(z_front))
        light = (lcx[0], lcx[1], r2(z_back), r2(z_front))
        fins = [{"rect": (x0 - FIN_T, x0, r2(z_vault), r2(z_front + FIN_PROUD)), "y0": r2(y0), "y1": r2(spring)},
                {"rect": (x1, x1 + FIN_T, r2(z_vault), r2(z_front + FIN_PROUD)), "y0": r2(y0), "y1": r2(spring)}]

        def inner_w(y):
            """the clear half-width inside the hall at height y (vault, shoulders, wrapped tiers)"""
            w = _arch_w(R, spring, y)
            if spring < y <= deck_y:
                w = min(w, w_deck)
            for m in range(ms, mc):
                if LV[m] <= y <= LV[m + 1]:
                    w = min(w, tier_cut[m])
            return w
        # planted galleries inside, at ledge levels of the lap: a back gallery along the back wall and a side
        # terrace under each haunch (6 m wide, its outer edge 0.5 m inside the clear line at 4 m headroom), so
        # several levels of palms show through the glass; at least 16 m apart, clear of the platforms
        cand = [LV[m] for m in range(m0 + 1, mc + 1) if y0 + 15.0 <= LV[m] <= crest - 8.0 and
                (hid != "A" or abs(LV[m] - PLAT_Y) >= 6.0)]
        # a level needs room for a back gallery and two 6 m side terraces with at least 6 m between them
        cand = [v for v in cand if min(inner_w(v), inner_w(v + 4.0)) - 0.5 >= GAL_MIN_HW]
        lv_g = []
        for v in cand:
            if not lv_g or v - lv_g[-1] >= 16.0:
                lv_g.append(v)
        gals = []
        for v in lv_g:
            wo = min(inner_w(v), inner_w(v + 4.0)) - 0.5
            rects = [(r2(-wo), r2(wo), r2(z_back), r2(z_back + 6.0)),
                     (r2(-wo), r2(-wo + 6.0), r2(z_back + 6.0), r2(z_front - 3.0)),
                     (r2(wo - 6.0), r2(wo), r2(z_back + 6.0), r2(z_front - 3.0))]
            gp = []
            for rc in rects:
                along_z = (rc[3] - rc[2]) > (rc[1] - rc[0])
                n = int(((rc[3] - rc[2]) if along_z else (rc[1] - rc[0])) // 12.0)
                for j in range(n):
                    t = (j + 0.5) / n
                    p = ((rc[0] + rc[1]) / 2.0, rc[2] + t * (rc[3] - rc[2])) if along_z else \
                        (rc[0] + t * (rc[1] - rc[0]), (rc[2] + rc[3]) / 2.0)
                    # the crown stays 0.5 m under the back hall's ceiling and inside the wrapped tiers' line
                    hp = 7.0 + (j % 4)
                    reach = abs(p[0]) + 2.5
                    while hp >= 6.0 and (v + hp > LV[mc] - 0.5 or
                                         any(inner_w(v + yy) < reach for yy in (hp * 0.6, hp * 0.8, hp))):
                        hp -= 0.5
                    if hp < 6.0:
                        continue
                    gp.append({"p": (r2(p[0]), r2(p[1])), "h": r2(hp), "crown_r": 2.5})
            gals.append({"y": r2(v), "rects": rects, "palms": gp, "parapet_h": 1.1,
                         "planting": "planter edge with hanging plants over the parapet, small palms and ferns",
                         "visible": "through the glass front: the side terraces under the haunches and the "
                                    "back gallery"})
        # the palm well: a square spiral in a tower behind the back wall (see _well_layout)
        wx0 = _well_x(hid)
        nxt_exit = {"A": "HALL_B", "B": "HALL_C", "C": "S%d" % (k + 4)}[hid]
        wl = _well_layout(hid, wx0, z_back, y0, y1, m0, m1, [(g["y"], g["rects"][0][0], g["rects"][0][1]) for g in gals],
                          (y1 - y0) / (m1 - m0), nxt_exit)
        well = wl["rect"]
        ws = wl["stair"]
        well_note = ("the palm-well stair: a square spiral (%d turns of %.1f m) in a tower %.0f m behind the back "
                     "wall, x %.0f..%.0f; a portal from the hall floor and a passage from each back gallery lead "
                     "in; it tops out %s" % (wl["turns"], wl["turn_rise"], WELL_OFF, well[0], well[1],
                                             "in hall %s's floor" % nxt_exit[-1] if nxt_exit.startswith("HALL")
                                             else "at a door in %s's riser" % nxt_exit))
        for g in gals:
            for p_ in wl["passages"]:
                if abs(p_["y"] - g["y"]) < 0.02:
                    g["well_passage"] = p_["rect"]
                    px0, px1 = p_["rect"][0], p_["rect"][1]
                    g["palms"] = [q for q in g["palms"] if not (px0 - 3.0 <= q["p"][0] <= px1 + 3.0 and
                                                                 q["p"][1] <= z_back + 6.0)]
        keep = [(well[0], well[1], r2(z_back), r2(z_back + 8.0)), (x0, x1, r2(z_back), r2(z_back + 6.0))]
        if prev_open is not None:
            keep.append(prev_open)                     # the well from the hall below opens in this floor
        prev_open = well if nxt_exit.startswith("HALL") else None
        if hid == "A":
            keep += [(-13.0, 13.0, -1e9, 1e9), (18.0, 30.0, r2(z_back + 6.0), r2(z_back + 18.5))]
        palms = _hall_palms(hid, x0, x1, z_back, z_front, keep, R=R, spring=spring, y0=y0, w_deck=w_deck)
        out.append({"id": hid, "strip": "S%d" % k, "next_strip": "S%d" % (k + 4), "x": (x0, x1), "y0": r2(y0),
                    "y1": r2(y1), "m0": m0, "m1": m1, "mc": mc, "ms": ms, "z_front": r2(z_front),
                    "z_back": r2(z_back), "z_vault": r2(z_vault), "depth": r2(z_front - z_back),
                    "front_rect": (x0, x1, r2(z_back), r2(z_front)),
                    "doors": [r2(-(R - 8.0)), 0.0, r2(R - 8.0)],
                    "glazed_rect": (x0, x1, r2(z_vault), r2(z_front)),
                    "back_hall": {"rect": (x0, x1, r2(z_back), r2(z_vault)), "ceiling_y": r2(LV[mc]),
                                  "note": "under the mountain, behind the vault's end; full width up to the deck "
                                          "(%.1f), narrowing in steps above it to %.1f (tier %d roofs it)"
                                          % (deck_y, LV[mc], mc)},
                    "sides": r2(sides),
                    "gable": {"z": r2(z_front), "w": x1 - x0, "h": r2(hg), "spring_y": r2(spring),
                              "crest_y": r2(crest), "sides": r2(sides), "kind": "half-round on straight sides"},
                    "vault": {"axis": "N-S, horizontal", "radius": R, "crest_front": r2(crest),
                              "crest_back": r2(crest), "crest_y": r2(crest), "spring_y": r2(spring),
                              "z_front": r2(z_front), "z_back": r2(z_vault), "z_end": r2(z_vault),
                              "pitch_deg": 0.0, "free_above": r2(deck_y),
                              "soffit": "glass barrel in front of each riser. Behind the risers of the wrapped "
                                        "tiers (ms .. mc-1) each tier is cut to the arch's width at its own top "
                                        "(tier_cut), so there the hall's ceiling is a run of inscribed concrete "
                                        "steps and the barrel's lower corners are solid; the glass lands on each "
                                        "tread. A tier whose top is the crest stays whole (tier_cut 0)."},
                    "deck_y": r2(deck_y), "deck_w": r2(w_deck),
                    "shoulders": shoulders,
                    "tier_cut": {m: r2(v) for m, v in tier_cut.items()},
                    "band_above": {"y": (r2(crest), r2(y1)), "h": r2(y1 - crest),
                                   "note": "garden ledges between this crest and the next street: tiers %d-%d stay "
                                           "whole over the hall's width" % (mc, m1 - 1)},
                    "fins": fins,
                    "spandrels": {"y": (r2(spring), r2(deck_y)), "z": r2(z_front),
                                  "note": "the shoulders' concrete fronts between the arch and the fins' outer "
                                          "line, from the springing up to the deck; above the deck the arch "
                                          "stands free"},
                    "lift_court": {"rect": court, "y": (r2(y0), r2(y1)), "side": "east" if side > 0 else "west"},
                    "light_court": {"rect": light, "y": (r2(y0), r2(LV[mc])), "side": "west" if side > 0 else "east",
                                    "note": "a planted light court matching the lift court, up to the vault's "
                                            "end level; no lift, no bridge"},
                    "bridge": {"rect": (sx[0], sx[1], r2(z_back), r2(z_bridge)), "y": r2(y1),
                               "note": "the next street crosses the lift court on a short planted bridge; the hall "
                                       "lift's top door opens south onto it"},
                    "lift_at": lift_at, "lift_normal": lift_n,
                    "lift_head": {"rect": head, "y0": r2(y1), "y1": r2(y1 + 4.5),
                                  "note": "the lift's overrun, inside the riser behind the next street (not a "
                                          "block on the street); the top door opens south onto the bridge"},
                    "well_rect": well,
                    "well_stair": ws,
                    "well": wl,
                    "galleries": gals,
                    "palms": palms,
                    "inside": ["palm beds with palms 20-30 m tall (HALLS[i]['palms']), fern banks, a basin",
                               "planted galleries at %s (HALLS[i]['galleries'])" % ", ".join("%.1f" % v for v in lv_g),
                               "a cafe and a kiosk", well_note,
                               "the hall lift in the %s lift court beside the fin (a door through the fin)"
                               % ("east" if side > 0 else "west"),
                               "planted shoulder decks at %.1f either side of the vault" % deck_y]})
    return out


HALLS = _gen_halls()


def _gen_halt():
    """THE GARDENS HALT inside hall A (only with the railway; formerly NORTH HILL), which is its train shed. The viaduct comes up the canyon axis,
    crosses above the L4 street and enters hall A through a plain portal in the glass front. The platforms
    are galleries inside the hall among the palm crowns, the buffers at (or near) the back wall; where the
    hall is too short they run out up to PLAT_OUT in front of the glass on the viaduct head, without
    canopies. If the railway is never built, the deck and the portal go and the platforms stay as palm
    galleries (see "railway_pieces")."""
    A = HALLS[0]
    m8 = m_street(4)                     # L4 street (244)
    zb, zf = A["z_back"], A["z_front"]
    z_end = min(zf + PLAT_OUT, zb + CONCOURSE + PLAT_L)
    conc = CONCOURSE if z_end - (zb + CONCOURSE) >= 60.0 else 0.0
    zbuf = zb + conc
    stair = flight_block(PLAT_Y - LAYERS[4])
    # the east halt stair: a switchback of two 6 m lanes along hall A's east side wall (x 18..30), its head on a
    # gallery at platform level (x 12..30 at the back) that joins the east platform
    st_rect = (18.0, 30.0, r2(zb + 6.0), r2(zb + 6.0 + stair["run_per_flight"] + 2 * LANDING))
    return {"id": "HALT", "name": "THE GARDENS HALT (terminus, in hall A; only with the railway)", "x": HALT_X, "track_x": TRACK_X,
            "hall": "A", "deck_top": DECK_TOP, "platform_y": PLAT_Y, "ledge_y": r2(LV[m8 + 2]),
            "cut_tiers": None, "z_back": r2(zb), "z_buffers": r2(zbuf), "concourse": conc,
            "platforms": [(-12.0, -PLAT_EDGE), (PLAT_EDGE, 12.0)], "z_platform": (r2(zbuf), r2(z_end)),
            "platform_length": r2(z_end - zbuf), "out_front": r2(z_end - zf),
            "train": {"length": TRAIN_L, "width": TRAIN_W, "roof_y": TRAIN_ROOF,
                      "z": (r2(zbuf + 1.0), r2(zbuf + 1.0 + TRAIN_L))},
            "clear": {"width": 8.0, "height": 7.0},
            "portal": {"x": PORTAL["x"], "y": PORTAL["y"], "z": r2(zf), "clear_x": (-4.0, 4.0),
                       "clear_y": (DECK_TOP, DECK_TOP + 7.0),
                       "note": "a plain opening in hall A's glass with a concrete frame; the deck passes through"},
            "gallery_east": (12.0, 30.0, r2(zb), r2(zb + 6.0)),
            "lift_at": (8.0, r2(zb)),
            "stair": stair, "stair_rect": st_rect,
            "railway_pieces": ["the viaduct deck (x -6..6, 259.4-262.4) from the city to the buffers",
                               "the viaduct piers (PIERS, twin legs) and the piers inside hall A",
                               "the portal in hall A's glass", "the track, the buffers, the train",
                               "the platforms' edges (without the railway they are palm galleries at 263.5)"],
            "without_railway": "hall A has no viaduct and no portal (whole glass); the two platform galleries and "
                               "the cross gallery stay at 263.5 as palm galleries, reached by the same stair, "
                               "well and lift",
            "note": "the high line ends inside hall A on the canyon axis: the viaduct crosses above the L4 street "
                    "and enters through a portal in the glass; side platforms among the palm crowns, buffers "
                    "at the back; walkers go down to the hall floor (244) by the east halt stair, the palm-well "
                    "stair (landing on the west platform) or the halt lift in the back wall, and out through the "
                    "hall's front door onto the L4 street, where the L4 footbridge arrives under the viaduct"}


HALT = _gen_halt()

SUMMIT_BAY_W = 12.0
_bay_x0 = SUMMIT_RECT[0] + 2.0
SUMMIT_BAY = {"x": (r2(_bay_x0), r2(_bay_x0 + SUMMIT_BAY_W)), "z_back": r2(ZS - 14.0),
              "m": (m_street(16), M_TOP - 1), "y": (LAYERS[7], LAYERS[8])}
SUMMIT_LIFT_X = r2(_bay_x0 + SUMMIT_BAY_W / 2.0)


def _base_cuts():
    """the cuts other than the stair bands: corner notches, halls, halt, summit bay"""
    C = []
    for s in STRIPS:
        fl = s["flight"]
        f = s["face"]
        r_in = s["r"][0]
        if fl.get("screened"):
            # the trench of corner 20: listed as a cut (so bands keep clear) but made by a column (TRENCH_COLUMNS)
            C.append({"kind": "trench", "id": "corner%d" % s["k"], "face": f, "a0": fl["a0"] - 2.0, "a1": fl["a1"],
                      "m0": fl["m_lo"], "m1": fl["m_hi"] - 1, "r": fl["trench"]["r"],
                      "dist": (lambda m: (1e9, 1e9))})
            continue
        C.append({"kind": "notch", "id": "corner%d" % s["k"], "face": f, "a0": fl["a0"] - 2.0, "a1": fl["a1"],
                  "m0": fl["m_lo"], "m1": fl["m_hi"] - 1, "dist": (lambda m, r=r_in: (r, r))})
    for h in HALLS:
        zb = h["z_back"]
        # the hall: the tiers under the shoulder deck (m0 .. ms-1) over the full width, back to the back wall;
        # the tiers from the deck up to the vault's end level (ms .. mc-1) only to the vault's line, in steps
        C.append({"kind": "hall", "id": "hall" + h["id"], "face": "S", "a0": -h["x"][1], "a1": -h["x"][0],
                  "m0": h["m0"], "m1": h["ms"] - 1, "dist": (lambda m, z=zb: (z, z))})
        for m in range(h["ms"], h["mc"]):
            w = h["tier_cut"][m]
            if w < 0.5:
                continue                                  # the tier stays whole (the crest is at its top)
            C.append({"kind": "hall", "id": "hall" + h["id"], "face": "S", "a0": -w, "a1": w,
                      "m0": m, "m1": m, "dist": (lambda m, z=zb: (z, z))})
        # the lift court beside one fin: street to next street, back to the back wall
        sc_ = h["lift_court"]["rect"]
        C.append({"kind": "hall", "id": "court" + h["id"], "face": "S", "a0": -sc_[1], "a1": -sc_[0],
                  "m0": h["m0"], "m1": h["m1"] - 1, "dist": (lambda m, z=zb: (z, z))})
        # the matching light court beside the other fin: street to the vault's end level
        lc_ = h["light_court"]["rect"]
        C.append({"kind": "hall", "id": "light" + h["id"], "face": "S", "a0": -lc_[1], "a1": -lc_[0],
                  "m0": h["m0"], "m1": h["mc"] - 1, "dist": (lambda m, z=zb: (z, z))})
    C.append({"kind": "bay", "id": "summit_bay", "face": "S", "a0": -SUMMIT_BAY["x"][1], "a1": -SUMMIT_BAY["x"][0],
              "m0": SUMMIT_BAY["m"][0], "m1": SUMMIT_BAY["m"][1],
              "dist": (lambda m, z=SUMMIT_BAY["z_back"]: (z, z))})
    return C


BASE_CUTS = _base_cuts()

# ---------------------------------------------------------------------------------------------
# public stair bands. A band is a vertical groove one ledge step deep, from the ring up to the last
# street of its face that it can reach cleanly. Its centre is chosen per face so that, on every tier it
# cuts, it keeps BAND_CLEAR metres from every corner notch, hall, halt cutting and bay, and keeps out of
# both face ends (the end square of each street plus BAND_CLEAR). It stops (a landing) on every street
# of its face that it crosses, and it ends at the last one: it never runs through a corner flight.
# ---------------------------------------------------------------------------------------------
BAND_CLEAR = 6.0
# ---------------------------------------------------------------------------------------------
# THE GREAT STAIR (model round 5, decision 1): the reference picture's lit stair up the axis, from the market ring
# (m 0, y 80) to the forecourt of hall A on the L4 street (S4, y 244). A stack of the band kind, but monumental and
# symmetric about x 0: per ledge interval ONE broad centre lane (12 m) whose flights climb INTO the mountain, a
# cross landing at the back, and TWO side lanes (6 m each) whose flights climb back OUT to the ledge above, left and
# right of the centre lane, with 2 m spines between (28 m in all). Built by _stack_layout (below _band_layout),
# which takes other widths, levels and a head, so the upper stair of decision 2 is a second call of it.
# ---------------------------------------------------------------------------------------------
GREAT_W_IN = 12.0           # the centre lane (inward flights, the frontal lit strip)
GREAT_W_OUT = 6.0           # each side lane (outward flights)
GREAT_SPINE = 2.0           # each spine between the centre lane and a side lane
GREAT_W = GREAT_W_IN + 2 * (GREAT_SPINE + GREAT_W_OUT)     # 28 m
GREAT_FRONT = 4.0           # the head's front landing along the street's outer edge (the side lanes arrive on it)
GREAT_LO = 0                # the ring
GREAT_HI = m_street(4)      # S4, hall A's street (244)
# landings of the outer bridges on the street edges (a band groove must not undercut them):
# face -> list of (a0, a1); the Tower Bridge on W at z _WZ +- 6, the High Bridge on E at z 14..26, the L4
# footbridge pair on S at x -27..-21 and 21..27 (round 5: the pair either side of the great stair)
FB_PAIR_X = 24.0            # round 5: the footbridge pair's centre lines (x -24 and +24)
FB_PAIR_W = 6.0             # each footbridge's width
_BRIDGE_A = {"S": [(-FB_PAIR_X - FB_PAIR_W / 2.0, -FB_PAIR_X + FB_PAIR_W / 2.0),
                   (FB_PAIR_X - FB_PAIR_W / 2.0, FB_PAIR_X + FB_PAIR_W / 2.0)],
             "W": [(-(0.3 * EZ) - 6.0, -(0.3 * EZ) + 6.0)], "E": [(14.0, 26.0)], "N": []}


def _band_forbidden(f, m):
    """a-intervals that a band centre on face f must avoid on tier m"""
    pad = BAND_CLEAR + BAND_W / 2.0
    out = []
    for c in BASE_CUTS:
        m_lo = c["m0"] - 1 if c["kind"] == "hall" else c["m0"]      # a hall's street: no band lands beside it
        if c["face"] == f and m_lo <= m <= c["m1"]:
            a0, a1 = c["a0"], c["a1"]
            if c["kind"] == "hall" and c["id"].startswith("hall"):
                a0, a1 = a0 - FIN_T, a1 + FIN_T                     # the fins and shoulders beside the glass
            out.append((a0 - pad, a1 + pad))
    for a0, a1 in _BRIDGE_A[f]:
        out.append((a0 - pad, a1 + pad))
    if f == "S" and GREAT_LO <= m <= GREAT_HI:
        # round 5: the great stair takes the axis from the ring to S4 (its cut tiers and the head's forecourt)
        out.append((-GREAT_W / 2.0 - pad, GREAT_W / 2.0 + pad))
    if f == "S":
        for h in HALLS:
            # the whole lap of each hall: the glass, the fins, the band of ledges over the crest, the courts
            if h["m0"] <= m <= h["m1"] - 1:     # the glass, the fins and the garden band over the crest
                out.append((-h["x"][1] - FIN_T - pad, -h["x"][0] + FIN_T + pad))
            if m == h["m1"]:                    # the lift's overrun in the riser over its court
                lc = h["lift_court"]["rect"]
                out.append((-lc[1] - pad, -lc[0] + pad))
            for cl in h["well"]["columns"]:
                if cl["m0"] <= m <= cl["m1"]:
                    out.append((-cl["rect"][1] - pad, -cl["rect"][0] + pad))
    lo = -E[PREV[f]][m + 1] + D + pad          # the start corner: the previous face's end square
    hi = E[NEXT[f]][m + 1] - D - pad           # the end corner: this face's end square
    out.append((-1e9, lo))
    out.append((hi, 1e9))
    return out


def _band_ok(f, c, m):
    return all(not (lo < c < hi) for lo, hi in _band_forbidden(f, m))


FACE_STREETS = {f: [k for k in range(20) if face(k) == f] for f in FACES}


def _band_reach(f, c):
    """the streets (k) a band at a-centre c on face f reaches, in order, from the ring up"""
    out, m_prev = [], 0
    for k in FACE_STREETS[f]:
        ms = m_street(k)
        if not all(_band_ok(f, c, m) for m in range(m_prev, ms)):
            break
        out.append(k)
        m_prev = ms
    # the band's head needs a cavity in the tier above its top street (the head hall behind a front wall)
    while out and not _band_ok(f, c, m_street(out[-1])):
        out.pop()
    return out


BAND_GAP = 145.0               # aim: no street run longer than this between two ways up or down
BAND_SPACING = 36.0
BAND_MAX = 6                   # bands per face at most (round 5: 5 -> 6, so broad S4 counted honestly stays under BAND_GAP)


def _fixed_ways(k):
    """a-positions on street k where a way up or down meets it, not counting the bands"""
    s = STRIPS[k]
    w = [s["a_level"], s["a"][1] - D / 2.0]
    if s["face"] == "S":
        for h in HALLS:
            if h["strip"] == s["id"]:
                # round 5: only the door nearest the palm well, and the lift court's mouth (as _ways_on_strip)
                wc = (h["well_rect"][0] + h["well_rect"][1]) / 2.0
                w.append(-min(h["doors"], key=lambda x: abs(x - wc)))
                w.append(-h["lift_at"][0])
            if h["next_strip"] == s["id"]:
                w.append(-h["lift_at"][0])
        if k == 16:
            w.append(-(SUMMIT_BAY["x"][0] + SUMMIT_BAY["x"][1]) / 2.0)
        if GREAT_LO < m_street(k) <= GREAT_HI:
            w.append(0.0)                     # round 5: the great stair stops on S0 and heads on S4
    if k == 5:
        w.append(-(0.3 * EZ))                 # the Tower Bridge
    if k == 11:
        w.append(20.0)                        # the High Bridge
    return w


def _band_positions():
    """choose the band centres per face. Every whole-metre centre on the face is a candidate if it reaches
    at least the face's first street cleanly (_band_reach). First the spine: the candidate that reaches the
    highest street, nearest the face's middle. Then, while some street of the face has a run longer than
    BAND_GAP between two ways up or down, add the candidate that splits the worst run best (it must stop
    on that street; among those near the run's middle, the one that reaches highest), at least
    BAND_SPACING from the bands already chosen"""
    out = {}
    for f in FACES:
        lo, hi = a_extent(f, 0)
        cand = {}
        a = math.ceil(lo)
        while a <= hi:
            rch = _band_reach(f, float(a))
            if rch:
                cand[float(a)] = rch
            a += 1.0
        chosen = []
        if cand:
            top = max(len(r) for r in cand.values())
            mid = (lo + hi) / 2.0
            chosen.append(min((c for c, r in cand.items() if len(r) == top), key=lambda c: abs(c - mid)))
        dead = set()
        while len(chosen) < BAND_MAX:
            worst = None
            for k in FACE_STREETS[f]:
                w = sorted(_fixed_ways(k) + [c for c in chosen if k in cand[c]])
                for a0, a1 in zip(w[:-1], w[1:]):
                    if a1 - a0 > BAND_GAP and (k, round(a0)) not in dead and (worst is None or a1 - a0 > worst[0]):
                        worst = (a1 - a0, k, a0, a1)
            if worst is None:
                break
            g, k, a0, a1 = worst
            tgt = (a0 + a1) / 2.0
            ok_c = [c for c, r in cand.items() if k in r and a0 + 20.0 <= c <= a1 - 20.0 and
                    all(abs(c - q) >= BAND_SPACING for q in chosen)]
            if not ok_c:
                dead.add((k, round(a0)))
                continue
            near = [c for c in ok_c if abs(c - tgt) <= g / 4.0] or ok_c
            chosen.append(max(near, key=lambda c: (len(cand[c]), -abs(c - tgt))))
        out[f] = sorted(r2(c) for c in chosen)
    return out


BAND_AT = _band_positions()
# ---------------------------------------------------------------------------------------------
# THE STAIR BANDS AS REAL STAIRS (round 4). A band is a stack of stair halls, one per ledge interval it climbs
# (level m to m+1, a rise h of 8.5 to 12.8 m). Each hall is cut into the mountain behind the riser: two 5 m
# lanes either side of a 2 m solid spine. Lane A climbs INWARD from the riser foot of level m+1 (half the
# rise, in flights of at most 18 risers with 3.5 m landings), a 5 m landing turns across both lanes at the
# back, and lane B climbs OUTWARD by the other half and arrives at the riser foot of level m+1, on that tread.
# So the walker comes out to the face on every ledge and street the band passes: the tread itself is the
# landing (flush, open to the ledge walk on both sides), and a level extension of lane A leads from it back to
# the next hall's first flight. The halls stack: each one starts one tread further in, so every flight has the
# hall above it (at least half a rise higher) or open sky over it. Tier m is cut back over the band's 12 m to
# the back of its hall (and of the hall below), so from outside the band is one vertical slot with the
# landings crossing it at every ledge line. At the band's head (the top street or ledge) the tier above is
# kept as a front wall: behind it a cavity gives the last hall its headroom, and a door 5 m wide through the
# wall over lane B lets the last flight arrive; a lintel over the door carries the ledge above.
# ---------------------------------------------------------------------------------------------
def _free_iv(a0, a1, ex, min_len=1.0):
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
    return [sg for sg in segs if sg[1] - sg[0] > min_len]


def _fin_ranges(f, m):
    out = []
    if f == "S":
        for h in HALLS:
            if h["y0"] < LV[m] <= h["gable"]["spring_y"] + 1e-6:
                for fn in h["fins"]:
                    out.append((-fn["rect"][1], -fn["rect"][0]))
    return out


def _ledge_excl(f, m, cuts):
    """a-ranges that take ledge m on face f: any cut of tier m, the base cuts of tier m - 1, a band's landing
    level (its foot to its head), the fins"""
    ex = []
    for c in cuts:
        if c["face"] != f:
            continue
        if c["kind"] == "trench":
            continue                       # the trench leaves the ledges outside its screen wall whole
        if c["m0"] <= m <= c["m1"]:
            ex.append((c["a0"], c["a1"]))
        elif c["kind"] in ("notch", "hall", "halt", "bay") and c["m0"] <= m - 1 <= c["m1"]:
            ex.append((c["a0"], c["a1"]))
        elif c["kind"] == "band" and m == c["m1"] + 1:
            ex.append((c["a0"], c["a1"]))
    return ex + _fin_ranges(f, m)


def _is_public_level(f, m):
    """the rule of decision 2 for a whole level (the run length is checked per run)"""
    if PRESET == "compact" or f == "N":
        return False
    if LV[m] >= PRIVATE_FROM_Y - 1e-6:
        return False
    d = LEDGE[f]
    pw = 1.5 if d >= 3.0 else min(1.2, d * 0.5)
    return d - pw >= PUBLIC_MIN_WALK - 1e-6


def _face_levels(f):
    """the levels a band can start or end at on face f: the ring and the face's streets"""
    return [0] + [m_street(k) for k in FACE_STREETS[f]]


def _stack_ok(f, c, lo, hi, others):
    """a band stack on face f at centre c, landings lo..hi: clear of every cut on the tiers it cuts (lo .. hi-1)
    and on its head tier (hi, the cavity), and 6 m clear of the other bands on those tiers"""
    if hi + 1 < NM and is_street(f, hi + 1):
        return False                       # a head right under a street: its front wall would be the street
    if hi >= M_TOP - 1 or lo < 0:
        return False
    for m in range(lo, hi + 1):
        if not _band_ok(f, c, m):
            return False
        if m > 0 and is_street(f, m):
            st = STRIPS[[k for k in FACE_STREETS[f] if m_street(k) == m][0]]
            if not (st["a_level"] + BAND_CLEAR <= c - BAND_W / 2.0 and c + BAND_W / 2.0 <= st["a"][1] - D - BAND_CLEAR):
                return False               # on a street the band stands in its level part, clear of both ends
    for (g, c2, lo2, hi2) in others:
        if g == f and not (hi2 < lo or lo2 > hi) and abs(c2 - c) < BAND_W + BAND_CLEAR - 1e-6:
            return False
    return True


def _band_stacks():
    """every band stack (face, centre, lowest landing level, highest landing level). First the bands of
    _band_positions (from the ring to the highest street each reaches). Then, while some public ledge segment
    (a ledge between base cuts, at least PUBLIC_MIN_LEN long, on a public level) has no band inside it, add
    the stack that serves the most such segments: a whole lap (street to street), or a link from a street up
    to a ledge or down from a street to a ledge."""
    stacks = []
    for f, cs in BAND_AT.items():
        for c in cs:
            rch = _band_reach(f, c)
            stacks.append((f, c, 0, m_street(rch[-1])))
    segs = []
    for f in FACES:
        for m in range(1, M_TOP):
            if is_street(f, m) or not _is_public_level(f, m):
                continue
            d = LEDGE[f]
            a0, a1 = a_extent(f, m)
            for (p0, p1) in _free_iv(a0 + d, a1 - d, _ledge_excl(f, m, BASE_CUTS)):
                if p1 - p0 >= PUBLIC_MIN_LEN:
                    segs.append((f, m, p0, p1))

    # segments joined across a court's mouth (a court bridge will span it) count as one
    allfree = {}
    for f in FACES:
        for m in range(1, M_TOP):
            if is_street(f, m):
                continue
            a0, a1 = a_extent(f, m)
            allfree[(f, m)] = _free_iv(a0 + LEDGE[f], a1 - LEDGE[f], _ledge_excl(f, m, BASE_CUTS))
    courts = [(c["face"], c["m0"], c["m1"], c["a0"], c["a1"]) for c in BASE_CUTS
              if str(c.get("id", "")).startswith(("court", "light"))]

    def group(sg):
        g, m, p0, p1 = sg
        out = [(p0, p1)]
        changed = True
        while changed:
            changed = False
            for (q0, q1) in allfree.get((g, m), []):
                if (q0, q1) in out:
                    continue
                for (r0, r1) in list(out):
                    gap = (q0 - r1) if q0 >= r1 else (r0 - q1)
                    if 0.0 <= gap <= 13.0 and any(cf == g and cm0 <= m - 1 <= cm1 and
                                                  min(ca1, max(q0, r0)) - max(ca0, min(q1, r1)) >= gap - 0.05
                                                  for (cf, cm0, cm1, ca0, ca1) in courts):
                        out.append((q0, q1))
                        changed = True
                        break
        return out
    groups = {sg: group(sg) for sg in segs}

    def covers(st, sg):
        f, c, lo, hi = st
        g, m, p0, p1 = sg
        if not (g == f and lo <= m <= hi):
            return False
        return any(min(q1, c + BAND_W / 2.0) - max(q0, c - BAND_W / 2.0) >= -0.6 for (q0, q1) in groups[sg])
    added = []
    for _round in range(80):
        open_ = [sg for sg in segs if not any(covers(st, sg) for st in stacks)]
        if not open_:
            break
        best = None
        for sg in open_:
            f, m, p0, p1 = sg
            lv = _face_levels(f)
            lo_s = max(v for v in lv if v < m)
            hi_s = [v for v in lv if v > m]
            hi_s = hi_s[0] if hi_s else None
            options = []
            if hi_s is not None:
                options.append((lo_s, hi_s, 3))
                options += [(F, hi_s, 1) for F in range(m, lo_s, -1)]
            options += [(lo_s, H, 1) for H in range(m, (hi_s or M_TOP) - 1)]
            c = math.ceil(p0 + BAND_W / 2.0)
            cands = []
            while c <= p1 - BAND_W / 2.0 + 1e-9:
                cands.append(float(c))
                c += 1.0
            if not cands:
                cands = [r2((p0 + p1) / 2.0)]
            for lo, hi, bonus in options:
                # round 6 (check 4, defect 5c): an added stack never climbs into a private level (lap 5's
                # villa terraces): every level it lands on is a street or a public ledge level
                if any(not is_street(f, q) and not _is_public_level(f, q) for q in range(max(lo, 1), hi + 1)):
                    continue
                for c in cands:
                    if not _stack_ok(f, c, lo, hi, stacks):
                        continue
                    st = (f, c, lo, hi)
                    n = sum(1 for q in open_ if covers(st, q))
                    key = (n, bonus, hi - lo, -abs(c - (p0 + p1) / 2.0))
                    if best is None or key > best[0]:
                        best = (key, st)
        if best is None:
            break
        stacks.append(best[1])
        added.append(best[1])
    # the south face keeps at least one band east of the axis (x > 0, so a < 0) on every lap: where none
    # climbs any part of a lap, add the longest stack that fits there (a whole lap, else a link)
    for lap in (range(1, 5) if PRESET != "compact" else ()):
        lo_s, hi_s = 5 + 8 * (lap - 1), 5 + 8 * lap
        if any(f == "S" and c + BAND_W / 2.0 <= 0.0 and lo < hi_s and hi > lo_s for (f, c, lo, hi) in stacks):
            continue
        a_min = a_extent("S", lo_s)[0]
        best = None
        for lo in range(lo_s, hi_s):
            for hi in range(lo + 1, hi_s + 1):
                if hi - lo < 2:
                    continue
                for ci in range(int(a_min), int(-BAND_W / 2.0) + 1):
                    c = float(ci)
                    if not _stack_ok("S", c, lo, hi, stacks):
                        continue
                    # a stack that meets a street first (a band or a link), else one between two ledges
                    key = (int(lo == lo_s or hi == hi_s), hi - lo, -abs(c))
                    if best is None or key > best[0]:
                        best = (key, ("S", c, lo, hi))
        if best is not None:
            stacks.append(best[1])
            added.append(best[1])
    return stacks, segs, added


BAND_STACKS, PUBLIC_SEGMENTS, BAND_ADDED = _band_stacks()


def _lane_profile(h):
    """one lane of a stair hall climbing h / 2: flights and landings along s (metres in from the front)"""
    half = h / 2.0
    q = max(1, int(math.ceil(half / (MAX_RISERS * RISER_MAX) - 1e-9)))
    n, rh, tr, run = _flight_numbers(half / q)
    segs, s, y = [], 0.0, 0.0
    for j in range(q):
        segs.append(("flight", s, s + run, y, y + half / q))
        s += run
        y += half / q
        if j < q - 1:
            segs.append(("landing", s, s + BAND_MID, y, y))
            s += BAND_MID
    return {"q": q, "risers": n, "riser": rh, "tread": tr, "run": run, "la": s, "segs": segs}


def _rect_fr(f, a0, a1, r0, r1):
    return tuple(round(v, 3) for v in rect_af(f, a0, a1, min(r0, r1), max(r0, r1)))


def _flight_piece(f, a0, a1, r_lo, r_hi, y_rlo, y_rhi, **kw):
    """a flight between r_lo and r_hi (y_rlo at r_lo, y_rhi at r_hi) over a0..a1 on face f, in plan terms"""
    rc = _rect_fr(f, a0, a1, r_lo, r_hi)
    if f in ("S", "E"):            # r grows with z (S) or x (E): the low coordinate is r_lo
        axis, ylo, yhi = ("z" if f == "S" else "x"), y_rlo, y_rhi
    else:                          # W (x = -r) and N (z = -r): the low coordinate is r_hi
        axis, ylo, yhi = ("x" if f == "W" else "z"), y_rhi, y_rlo
    d = {"kind": "flight", "rect": rc, "axis": axis, "y_at_lo": round(ylo, 4), "y_at_hi": round(yhi, 4), "slab": SLAB,
         "y0": round(min(ylo, yhi) - SLAB, 4), "y1": round(max(ylo, yhi), 4)}
    d.update(kw)
    return d


def _box_piece(kind, f, a0, a1, r0, r1, y0, y1, **kw):
    d = {"kind": kind, "rect": _rect_fr(f, a0, a1, r0, r1), "y0": round(y0, 4), "y1": round(y1, 4)}
    d.update(kw)
    return d


def _band_layout(bid, f, c, lo, hi):
    """the explicit stair of one band stack: intervals, pieces, the cut depth per tier, the head's columns"""
    aA = (c - BAND_W / 2.0, c - BAND_SPINE / 2.0)
    aS = (c - BAND_SPINE / 2.0, c + BAND_SPINE / 2.0)
    aB = (c + BAND_SPINE / 2.0, c + BAND_W / 2.0)
    pieces, ivs, rback = [], [], {}
    for m in range(lo, hi):
        h = LV[m + 1] - LV[m]
        lp = _lane_profile(h)
        R0 = foot_dist(f, m + 1)
        Rf = foot_dist(f, m) if m > 0 else E[f][0] - RING     # the tread m's inner edge
        la = lp["la"]
        rb = R0 - la - BAND_BACK
        rback[m] = rb
        y0 = LV[m]
        iv = {"m": m, "y": (r2(LV[m]), r2(LV[m + 1])), "rise": r2(h), "flights": 2 * lp["q"],
              "risers_per_flight": lp["risers"], "riser": round(lp["riser"], 4), "tread": round(lp["tread"], 4),
              "run": round(lp["run"], 3), "slope_deg": round(math.degrees(math.atan2(lp["riser"], lp["tread"])), 2),
              "front_r": r2(R0), "back_r": r2(rb), "lane_length": r2(la), "depth": r2(Rf - rb)}
        ivs.append(iv)
        for (kind, s0, s1, ya, yb) in lp["segs"]:
            # lane A climbs inward (s from the front); lane B climbs outward with the mirrored heights
            if kind == "flight":
                pieces.append(_flight_piece(f, aA[0], aA[1], R0 - s1, R0 - s0, y0 + yb, y0 + ya, lane="A", m=m,
                                            risers=lp["risers"], riser=round(lp["riser"], 4), band=bid))
                pieces.append(_flight_piece(f, aB[0], aB[1], R0 - s1, R0 - s0, y0 + h - yb, y0 + h - ya, lane="B",
                                            m=m, risers=lp["risers"], riser=round(lp["riser"], 4), band=bid))
            else:
                pieces.append(_box_piece("landing", f, aA[0], aA[1], R0 - s1, R0 - s0, y0 + ya - SLAB, y0 + ya,
                                         lane="A", m=m, band=bid, walk=True))
                pieces.append(_box_piece("landing", f, aB[0], aB[1], R0 - s1, R0 - s0, y0 + h - ya - SLAB,
                                         y0 + h - ya, lane="B", m=m, band=bid, walk=True))
            # the spine beside this segment: from under lane A to a rail's height over lane B
            pieces.append(_box_piece("spine", f, aS[0], aS[1], R0 - s1, R0 - s0, y0 + ya - SLAB,
                                     y0 + h - ya + 1.1, m=m, band=bid))
        pieces.append(_box_piece("landing", f, aA[0], aB[1], rb, R0 - la, y0 + h / 2.0 - SLAB, y0 + h / 2.0,
                                 lane="back", m=m, band=bid, walk=True))
        # lane A's level way in from the tread to its first flight, with a parapet on the spine's side
        if Rf - R0 > 0.05:
            pieces.append(_box_piece("landing", f, aA[0], aA[1], R0, Rf, y0 - SLAB, y0, lane="A", m=m, band=bid,
                                     walk=True, role="way in", on_rock=(m == lo)))
            if m > lo:
                pieces.append(_box_piece("parapet", f, aS[0], aS[1], R0, Rf, y0 - SLAB,
                                         y0 + 1.1, m=m, band=bid, role="way in rail"))
    # the treads: every level from the foot to the head is a landing across the band (the foot is rock)
    for m in range(lo, hi + 1):
        Rf = foot_dist(f, m) if m > 0 else E[f][0] - RING
        pieces.append(_box_piece("landing", f, aA[0], aB[1], Rf, E[f][m], LV[m] - SLAB, LV[m], lane="tread", m=m,
                                 band=bid, walk=True, role="foot" if m == lo else ("head" if m == hi else "ledge"),
                                 on_rock=(m == lo)))
    # the cut: tier m back to its own hall's back and the hall below's
    trims = {}
    for m in range(lo, hi):
        trims[m] = r2(min(rback[m], rback.get(m - 1, rback[m])))
    # round 6 (check 4, defect 4): where tier m is cut deeper than its own back landing (rback[m] > rback[m - 1],
    # for the hall below's headroom), the strip behind back landing m is filled again from that landing's slab
    # up to the tier's top: the landing's rear edge meets a wall, not a pit, and the hall below keeps its
    # headroom (the fill's underside is (h + h') / 2 - SLAB over back landing m - 1)
    for m in range(lo + 1, hi):
        if rback[m] > trims[m] + 0.01:
            h = LV[m + 1] - LV[m]
            pieces.append(_box_piece("lintel", f, aA[0], aB[1], trims[m], rback[m], LV[m] + h / 2.0 - SLAB, LV[m + 1],
                                     band=bid, m=m, role="back fill"))
    # the head: a cavity in tier hi behind a front wall that keeps the tread above, a door over lane B
    T = hi
    wd = tread(f, T + 1) + 0.5
    r_wall = E[f][T + 1] - wd
    columns = [{"id": bid + "_HEAD", "rect": _rect_fr(f, aA[0], aB[1], rback[T - 1] - 0.5, r_wall), "m0": T, "m1": T,
                "kind": "band head cavity"},
               {"id": bid + "_DOOR", "rect": _rect_fr(f, aB[0], aB[1], r_wall - 0.5, E[f][T] + 1.0), "m0": T,
                "m1": T, "kind": "band head door"}]
    lintel = _box_piece("lintel", f, aB[0], aB[1], r_wall - 0.5, E[f][T + 1], LV[T + 1] - HEAD_LINTEL, LV[T + 1],
                        band=bid, m=T)
    pieces.append(lintel)
    door = {"rect": _rect_fr(f, aB[0], aB[1], E[f][T + 1], foot_dist(f, T)), "y": (r2(LV[T]), r2(LV[T + 1] - HEAD_LINTEL)),
            "width": r2(aB[1] - aB[0])}
    return {"intervals": ivs, "pieces": pieces, "trims": trims, "columns": columns, "door": door,
            "head_wall_r": r2(r_wall)}


def _lane_rise_at(lp, s):
    """how far an inward lane of profile lp has climbed at s metres in from its front (0 .. h / 2)"""
    for (kind, s0, s1, ya, yb) in lp["segs"]:
        if s0 - 1e-9 <= s <= s1 + 1e-9:
            return ya + (yb - ya) * (s - s0) / max(1e-9, s1 - s0)
    return lp["segs"][-1][4]


def _stack_layout(bid, f, c, lo, hi, w_in=GREAT_W_IN, w_out=GREAT_W_OUT, spine=GREAT_SPINE, front=GREAT_FRONT,
                  glass_r=None, under="hall floor"):
    """round 5: a monumental, symmetric stair stack of the band kind (the great stair of decision 1; the upper stair
    of decision 2 is a second call with other widths, levels and a head).

    Plan across the face (a, centred on c): out lane w_out | spine | IN lane w_in | spine | out lane w_out.
    Per ledge interval m (lo .. hi - 1) the IN lane climbs INTO the mountain from the interval's front line R0 (half
    the rise, in flights of at most 18 risers with 3.5 m landings, exactly as a band's lane A), a 5 m cross landing
    turns at the back across the whole width, and the two OUT lanes climb back OUT by the other half and arrive at
    R0 on the tread above, beside the IN lane. R0 is the next tread's inner edge (foot_dist(m + 1)), as in a band,
    except for the HEAD interval: there R0 = E[hi] - front, so the out lanes come up through two stair mouths in the
    head level's own floor and arrive on a front landing along its outer edge; a causeway over the IN lane runs
    between the mouths to the head level's inner part. Every tier lo .. hi - 1 is cut back over the whole width (CUTS
    kind "band", trims as a band); the head level's floor over the cut is restored as slabs: the front landing, the
    causeway, the forecourt behind the mouths, and behind glass_r (if given, e.g. a hall's glass line) the floor
    of what stands above (under, e.g. "hall floor"). No cavity, no door: the head is open to the sky.

    Returns the band layout dict (intervals, pieces, trims, columns [], door None, head_wall_r None) plus:
      lane_sets {in: [(a0, a1)], out: [(a0, a1), (a0, a1)], spines: [(a0, a1), (a0, a1)]}, width,
      head {level, y, front_r, mouth_r (r0, r1), mouth_len, rect_front, rect_causeway, rect_forecourt, rect_floor},
      rails [rail pieces: the mouths' outer sides (on the street, just beside the cut) and inner ends],
      gate None (the caller adds one).
    Pieces carry band=bid and lane A (in), B (out, with side "west" / "east" by x), back, tread, forecourt, floor."""
    W = w_in + 2 * (spine + w_out)
    aI = (c - w_in / 2.0, c + w_in / 2.0)
    aS = [(c - w_in / 2.0 - spine, c - w_in / 2.0), (c + w_in / 2.0, c + w_in / 2.0 + spine)]
    aO = [(c - W / 2.0, c - w_in / 2.0 - spine), (c + w_in / 2.0 + spine, c + W / 2.0)]

    def side_of(a_rng):
        x = to_xz(f, (a_rng[0] + a_rng[1]) / 2.0, 0.0)[0]
        return "east" if x > 0 else "west"
    pieces, ivs, rback, rails = [], [], {}, []
    head_lp = None
    for m in range(lo, hi):
        h = LV[m + 1] - LV[m]
        lp = _lane_profile(h)
        R0 = foot_dist(f, m + 1) if m < hi - 1 else E[f][hi] - front
        Rf = foot_dist(f, m) if m > 0 else E[f][0] - RING
        la = lp["la"]
        rb = R0 - la - BAND_BACK
        rback[m] = rb
        y0 = LV[m]
        if m == hi - 1:
            head_lp = (lp, R0, y0, h)
        ivs.append({"m": m, "y": (r2(LV[m]), r2(LV[m + 1])), "rise": r2(h), "flights": 2 * lp["q"],
                    "risers_per_flight": lp["risers"], "riser": round(lp["riser"], 4), "tread": round(lp["tread"], 4),
                    "run": round(lp["run"], 3), "slope_deg": round(math.degrees(math.atan2(lp["riser"], lp["tread"])), 2),
                    "front_r": r2(R0), "back_r": r2(rb), "lane_length": r2(la), "depth": r2(Rf - rb),
                    "lanes": {"in": len([aI]), "out": len(aO)}, "head": m == hi - 1})
        for (kind, s0, s1, ya, yb) in lp["segs"]:
            if kind == "flight":
                pieces.append(_flight_piece(f, aI[0], aI[1], R0 - s1, R0 - s0, y0 + yb, y0 + ya, lane="A", m=m,
                                            risers=lp["risers"], riser=round(lp["riser"], 4), band=bid))
                for ao in aO:
                    pieces.append(_flight_piece(f, ao[0], ao[1], R0 - s1, R0 - s0, y0 + h - yb, y0 + h - ya, lane="B",
                                                side=side_of(ao), m=m, risers=lp["risers"],
                                                riser=round(lp["riser"], 4), band=bid))
            else:
                pieces.append(_box_piece("landing", f, aI[0], aI[1], R0 - s1, R0 - s0, y0 + ya - SLAB, y0 + ya,
                                         lane="A", m=m, band=bid, walk=True))
                for ao in aO:
                    pieces.append(_box_piece("landing", f, ao[0], ao[1], R0 - s1, R0 - s0, y0 + h - ya - SLAB,
                                             y0 + h - ya, lane="B", side=side_of(ao), m=m, band=bid, walk=True))
            for sp in aS:
                pieces.append(_box_piece("spine", f, sp[0], sp[1], R0 - s1, R0 - s0, y0 + ya - SLAB,
                                         y0 + h - ya + 1.1, m=m, band=bid))
        pieces.append(_box_piece("landing", f, c - W / 2.0, c + W / 2.0, rb, R0 - la, y0 + h / 2.0 - SLAB,
                                 y0 + h / 2.0, lane="back", m=m, band=bid, walk=True))
        # the IN lane's level way in from the tread to its first flight, rails on both spines (above the foot)
        if Rf - R0 > 0.05:
            pieces.append(_box_piece("landing", f, aI[0], aI[1], R0, Rf, y0 - SLAB, y0, lane="A", m=m, band=bid,
                                     walk=True, role="way in", on_rock=(m == lo)))
            if m > lo:
                for sp in aS:
                    pieces.append(_box_piece("parapet", f, sp[0], sp[1], R0, Rf, y0 - SLAB, y0 + 1.1, m=m, band=bid,
                                             role="way in rail"))
    # the treads: every level from the foot to the one under the head is a landing across the whole width
    for m in range(lo, hi):
        Rf = foot_dist(f, m) if m > 0 else E[f][0] - RING
        pieces.append(_box_piece("landing", f, c - W / 2.0, c + W / 2.0, Rf, E[f][m], LV[m] - SLAB, LV[m], lane="tread",
                                 m=m, band=bid, walk=True, role="foot" if m == lo else "ledge", on_rock=(m == lo)))
    # the cut: tier m back to its own hall's back and the hall below's (as a band)
    trims = {}
    for m in range(lo, hi):
        trims[m] = r2(min(rback[m], rback.get(m - 1, rback[m])))
    for m in range(lo + 1, hi):
        if rback[m] > trims[m] + 0.01:
            h = LV[m + 1] - LV[m]
            pieces.append(_box_piece("lintel", f, c - W / 2.0, c + W / 2.0, trims[m], rback[m], LV[m] + h / 2.0 - SLAB,
                                     LV[m + 1], band=bid, m=m, role="back fill"))
    # THE HEAD: the out lanes' mouths in the head level's floor, the front landing, the causeway, the forecourt and
    # the restored floor over the head hall
    lp, R0h, y0h, hh = head_lp
    yH = LV[hi]
    thr = yH - SLAB - CLEAR_UNDER - 0.3          # an out lane under the floor slab keeps 2.6 m (+0.3 m margin)
    s = 0.0
    while s < lp["la"] and y0h + hh - _lane_rise_at(lp, s) > thr:
        s += 0.05
    mouth = r2(s)
    r_mouth = R0h - mouth
    r_trim = trims[hi - 1]
    pieces.append(_box_piece("landing", f, c - W / 2.0, c + W / 2.0, R0h, E[f][hi], yH - SLAB, yH, lane="tread", m=hi,
                             band=bid, walk=True, role="head"))
    pieces.append(_box_piece("landing", f, aI[0], aI[1], r_mouth, R0h, yH - SLAB, yH, lane="forecourt", m=hi,
                             band=bid, walk=True, role="causeway between the stair mouths"))
    r_split = glass_r if (glass_r is not None and r_trim < glass_r < r_mouth) else r_mouth
    if r_mouth - r_split > 0.05:
        pieces.append(_box_piece("landing", f, c - W / 2.0, c + W / 2.0, r_split, r_mouth, yH - SLAB, yH,
                                 lane="forecourt", m=hi, band=bid, walk=True, role="forecourt behind the stair mouths"))
    if r_split - r_trim > 0.05:
        pieces.append(_box_piece("landing", f, c - W / 2.0, c + W / 2.0, r_trim, r_split, yH - SLAB, yH, lane="floor",
                                 m=hi, band=bid, walk=True, role="%s over the head hall" % under))
    # the spines stand 1.1 m over the forecourt along the mouths (a solid wall between the causeway and each mouth)
    for sp in aS:
        pieces.append(_box_piece("parapet", f, sp[0], sp[1], r_mouth, R0h, yH - SLAB - 1.0, yH + RAIL_H_GS, m=hi,
                                 band=bid, role="mouth rail on the spine"))
    # rails: each mouth's outer side (on the head level's floor beside the cut) and its inner end (over the mouth)
    for ao in aO:
        outer = (ao[0] - RAIL_T_GS, ao[0]) if abs(ao[0] - (c - W / 2.0)) < 1e-6 else (ao[1], ao[1] + RAIL_T_GS)
        rails.append(_box_piece("parapet", f, outer[0], outer[1], r_mouth, R0h, yH - SLAB, yH + RAIL_H_GS, m=hi, band=bid,
                                role="stair mouth rail (outer side)", side=side_of(ao)))
        rails.append(_box_piece("parapet", f, ao[0], ao[1], r_mouth, r_mouth + RAIL_T_GS, yH - SLAB, yH + RAIL_H_GS,
                                m=hi, band=bid, role="stair mouth rail (inner end)", side=side_of(ao)))
    head = {"level": hi, "y": r2(yH), "front_r": r2(R0h), "mouth_r": (r2(r_mouth), r2(R0h)), "mouth_len": mouth,
            "rect_front": _rect_fr(f, c - W / 2.0, c + W / 2.0, R0h, E[f][hi]),
            "rect_causeway": _rect_fr(f, aI[0], aI[1], r_mouth, R0h),
            "rect_mouths": [_rect_fr(f, ao[0], ao[1], r_mouth, R0h) for ao in aO],
            "rect_forecourt": _rect_fr(f, c - W / 2.0, c + W / 2.0, r_split, r_mouth) if r_mouth - r_split > 0.05 else None,
            "rect_floor": _rect_fr(f, c - W / 2.0, c + W / 2.0, r_trim, r_split) if r_split - r_trim > 0.05 else None,
            "glass_r": glass_r, "under": under,
            "note": "the out lanes arrive on the front landing along the level's outer edge (rail on it); between "
                    "the two stair mouths a causeway over the in lane leads straight on; behind the mouths the "
                    "forecourt and, behind the glass line, the restored floor"}
    lane_sets = {"in": [rr(aI)], "out": [rr(q) for q in aO], "spines": [rr(q) for q in aS]}
    return {"intervals": ivs, "pieces": pieces, "trims": trims, "columns": [], "door": None, "head_wall_r": None,
            "lane_sets": lane_sets, "width": r2(W), "head": head, "rails": rails, "gate": None}


RAIL_H_GS = 1.1             # (= RAIL_H, defined later with the rails of round 6)
RAIL_T_GS = 0.25            # (= RAIL_T)


def _bw(b):
    """a band record's full width across the face (BAND_W, or the great stair's 28 m)"""
    return b.get("width", BAND_W)


def _lane_sets(b):
    """a band record's lanes as lists: in (climbing into the mountain), out (back out), spines"""
    if "lane_sets" in b["layout"]:
        return b["layout"]["lane_sets"]
    ln = b["lanes"]
    return {"in": [ln["A"]], "out": [ln["B"]], "spines": [ln["spine"]]}


def _gen_band_runs():
    runs = []
    count = Counter()
    # the bands from the ring keep their old numbers (in a order); the added stacks follow, in a order
    for (f, c, lo, hi) in sorted(BAND_STACKS, key=lambda t: (FI[t[0]], t in BAND_ADDED, t[1], t[2])):
        count[f] += 1
        bid = "band_%s%d" % (f, count[f])
        stops = [("S%d" % k) for k in FACE_STREETS[f] if lo <= m_street(k) <= hi]
        lay = _band_layout(bid, f, c, lo, hi)
        foot = "RING" if lo == 0 else ("S%d" % [k for k in FACE_STREETS[f] if m_street(k) == lo][0]
                                       if lo in _face_levels(f) else "L%d" % lo)
        head = ("S%d" % [k for k in FACE_STREETS[f] if m_street(k) == hi][0]) if hi in _face_levels(f) else "L%d" % hi
        kind = "band" if (lo in _face_levels(f) and hi in _face_levels(f)) else \
            ("link" if (lo in _face_levels(f) or hi in _face_levels(f)) else "ledge link")
        runs.append({"id": bid, "face": f, "a": r2(c), "stops": stops, "top": head, "top_y": r2(LV[hi]),
                     "m0": lo, "m1": hi - 1, "kind": kind, "foot": {"level": lo, "y": r2(LV[lo]), "at": foot},
                     "head": {"level": hi, "y": r2(LV[hi]), "at": head},
                     "added": (f, c, lo, hi) in BAND_ADDED,
                     "lanes": {"A": (r2(c - BAND_W / 2.0), r2(c - BAND_SPINE / 2.0)), "spine": (r2(c - 1.0), r2(c + 1.0)),
                               "B": (r2(c + BAND_SPINE / 2.0), r2(c + BAND_W / 2.0))},
                     "layout": lay})
    runs.append(_great_stair_run())
    return runs


def _great_stair_run():
    """round 5: THE GREAT STAIR as a band record (kind "great stair", id "great_stair"): the ring -> S0 -> S4, its head
    in hall A's forecourt, its foot a gate on the ring"""
    f, c, lo, hi = "S", 0.0, GREAT_LO, GREAT_HI
    A = HALLS[0]
    lay = _stack_layout("great_stair", f, c, lo, hi, glass_r=A["z_front"], under="hall A's floor")
    # the gate on the ring: two pylons flanking the stair's mouth, standing on the ring against the plinth-top
    # riser, as tall as the first tier (to ledge 1); nothing crosses the mouth
    Rf0 = E[f][0] - RING
    gate = []
    for sg, nm in ((-1, "GATE_GREAT_W"), (1, "GATE_GREAT_E")):
        x0, x1 = sorted((sg * GREAT_W / 2.0, sg * (GREAT_W / 2.0 + 3.0)))
        gate.append({"id": nm, "rect": rr((x0, x1, Rf0, Rf0 + 3.0)), "y0": LAYERS[2], "y1": r2(LV[1]),
                     "kind": "gate pylon", "lantern_y": r2(LV[1] - 1.5)})
    lay["gate"] = {"pylons": gate, "y": LAYERS[2], "mouth": rr((-GREAT_W / 2.0, GREAT_W / 2.0, Rf0, Rf0 + 3.0)),
                   "note": "the great stair's gate on the market ring: two plain pylons with a lantern on each, the "
                           "mouth between them open to the sky (no lintel over the centre lane)"}
    lane_sets = lay["lane_sets"]
    ins, outs, sps = lane_sets["in"][0], lane_sets["out"], lane_sets["spines"]
    stops = [("S%d" % k) for k in FACE_STREETS[f] if lo <= m_street(k) <= hi]
    return {"id": "great_stair", "face": f, "a": r2(c), "stops": stops, "top": "S4", "top_y": r2(LV[hi]),
            "m0": lo, "m1": hi - 1, "kind": "great stair", "foot": {"level": lo, "y": r2(LV[lo]), "at": "RING"},
            "head": {"level": hi, "y": r2(LV[hi]), "at": "S4"}, "added": False, "width": GREAT_W,
            "lanes": {"A": ins, "spine": sps[0], "B": outs[0], "spine_2": sps[1], "B_2": outs[1]},
            "layout": lay,
            "note": "THE GREAT STAIR up the axis from the market ring to hall A's forecourt: a 12 m centre lane of "
                    "frontal flights climbing in, a cross landing at the back, two 6 m side lanes climbing back out to "
                    "every ledge; a landing flush with every ledge, S0 and S4; the reference picture's lit line"}


BAND_RUNS = _gen_band_runs()          # one per band stack: face, centre, stops, levels, and its explicit stair
BAND_AT = {f: sorted(set(b["a"] for b in BAND_RUNS if b["face"] == f)) for f in FACES}
# the solid pieces (the foot's and head's treads and the foot's way in are the rock itself: listed, not added)
BAND_PIECES = [p for b in BAND_RUNS for p in b["layout"]["pieces"] if not p.get("on_rock")]


def _bbox(rects):
    return (min(r[0] for r in rects), max(r[1] for r in rects), min(r[2] for r in rects), max(r[3] for r in rects))


def _gen_cuts():
    """list of cuts: {kind, face, a0, a1, m0, m1, dist (fn m -> (bottom, top))}"""
    C = list(BASE_CUTS)
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        tr = b["layout"]["trims"]
        C.append({"kind": "band", "id": b["id"], "face": f, "a0": c - _bw(b) / 2.0, "a1": c + _bw(b) / 2.0,
                  "m0": b["m0"], "m1": b["m1"], "top": b["top"],
                  "dist": (lambda m, tr=tr: (tr[m], tr[m]))})
    return C


# columns: plan rects removed from whole tiers (well shafts and their passages, band head cavities and doors)
TRENCH_COLUMNS = [{"id": "corner%d_trench" % s["k"], "rect": s["flight"]["trench"]["rect"],
                   "m0": s["flight"]["trench"]["m"][0], "m1": s["flight"]["trench"]["m"][1], "kind": "corner trench"}
                  for s in STRIPS if s["flight"].get("screened")]
COLUMNS = [cl for h in HALLS for cl in h["well"]["columns"]] + [cl for b in BAND_RUNS for cl in b["layout"]["columns"]] + \
    TRENCH_COLUMNS
LINTELS = [dict(l, kind="lintel") for h in HALLS for l in h["well"]["lintels"]]
WELL_PIECES = []
for _h in HALLS:
    for _fl in _h["well"]["flights"]:
        WELL_PIECES.append(dict(_fl, kind="flight", slab=SLAB, hall=_h["id"],
                                y0=round(min(_fl["y_at_lo"], _fl["y_at_hi"]) - SLAB, 4),
                                y1=round(max(_fl["y_at_lo"], _fl["y_at_hi"]), 4)))
    for _ld in _h["well"]["landings"]:
        WELL_PIECES.append(dict(_ld, kind="landing", hall=_h["id"], y0=round(_ld["y"] - SLAB, 4), y1=_ld["y"], walk=True))
EXTRA_PIECES = BAND_PIECES + WELL_PIECES + LINTELS     # every explicit solid piece of the walk structure
_EXTRA_BOX = _bbox([p["rect"] for p in EXTRA_PIECES]) if EXTRA_PIECES else (0, 0, 0, 0)
_PIECE_GRID = {}
for _i, _p in enumerate(EXTRA_PIECES):
    _rc = _p["rect"]
    for _gx in range(int(math.floor(_rc[0] / 20.0)), int(math.floor(_rc[1] / 20.0)) + 1):
        for _gz in range(int(math.floor(_rc[2] / 20.0)), int(math.floor(_rc[3] / 20.0)) + 1):
            _PIECE_GRID.setdefault((_gx, _gz), []).append(_i)


def _add_pieces(ps):
    """add explicit walk pieces after the first build (court bridges); keeps the plan index whole"""
    for p in ps:
        EXTRA_PIECES.append(p)
        i = len(EXTRA_PIECES) - 1
        rc = p["rect"]
        for gx in range(int(math.floor(rc[0] / 20.0)), int(math.floor(rc[1] / 20.0)) + 1):
            for gz in range(int(math.floor(rc[2] / 20.0)), int(math.floor(rc[3] / 20.0)) + 1):
                _PIECE_GRID.setdefault((gx, gz), []).append(i)


def _pieces_at(x, z, tol=1e-6):
    for i in _PIECE_GRID.get((int(math.floor(x / 20.0)), int(math.floor(z / 20.0))), ()):
        p = EXTRA_PIECES[i]
        rc = p["rect"]
        if rc[0] - tol <= x <= rc[1] + tol and rc[2] - tol <= z <= rc[3] + tol:
            yield p


def _piece_top(p, x, z):
    """the top of a piece at plan point (x, z): a flight's stair line (or a sloped rail's top line: any piece with
    an "axis"), else the box's top"""
    if "axis" in p:
        rc = p["rect"]
        if p["axis"] == "x":
            t = (x - rc[0]) / max(1e-9, rc[1] - rc[0])
        else:
            t = (z - rc[2]) / max(1e-9, rc[3] - rc[2])
        t = min(1.0, max(0.0, t))
        return p["y_at_lo"] + (p["y_at_hi"] - p["y_at_lo"]) * t
    return p["y1"]


def _piece_solid(p, x, y, z):
    top = _piece_top(p, x, z)
    bot = top - p["slab"] if "axis" in p else p["y0"]
    return bot - 1e-6 <= y <= top + 1e-6


CUTS = _gen_cuts()


# ---------------------------------------------------------------------------------------------
# tiers -> cells
# ---------------------------------------------------------------------------------------------
def _tier_cells(m):
    y0, y1 = LV[m], LV[m + 1]
    bot = {f: foot_dist(f, m) for f in FACES}
    top = {f: E[f][m + 1] for f in FACES}
    cuts = [c for c in CUTS if c["m0"] <= m <= c["m1"]]
    cols = [cl for cl in COLUMNS if cl["m0"] <= m <= cl["m1"]]
    xb, zb = [], []
    xlo, xhi = -top["W"] + 0.3, top["E"] - 0.3
    zlo, zhi = -top["N"] + 0.3, top["S"] - 0.3
    for c in cuts:
        ax, lo, hi = a_to_coord(c["face"], c["a0"], c["a1"])
        for v in (lo, hi):
            if ax == "x" and xlo < v < xhi:
                xb.append(round(v, 3))
            if ax == "z" and zlo < v < zhi:
                zb.append(round(v, 3))
    for cl in cols:
        for v in cl["rect"][:2]:
            if xlo < v < xhi:
                xb.append(round(v, 3))
        for v in cl["rect"][2:]:
            if zlo < v < zhi:
                zb.append(round(v, 3))
    xs = [None] + sorted(set(xb)) + [None]
    zs = [None] + sorted(set(zb)) + [None]

    def face_bound(f, mid):
        """(bottom, top) distance of face f at coordinate mid along it, with cuts"""
        b_, t_ = bot[f], top[f]
        for c in cuts:
            if c["face"] != f or c["kind"] == "trench":
                continue
            ax, lo, hi = a_to_coord(f, c["a0"], c["a1"])
            if lo - 1e-6 <= mid <= hi + 1e-6:
                cb, ct = c["dist"](m)
                b_, t_ = min(b_, cb), min(t_, ct)
        return b_, t_

    nx, nz = len(xs) - 1, len(zs) - 1
    grid = {}
    for i in range(nx):
        for j in range(nz):
            xa = xs[i] if xs[i] is not None else -bot["W"]
            xb_ = xs[i + 1] if xs[i + 1] is not None else bot["E"]
            za = zs[j] if zs[j] is not None else -bot["N"]
            zb_ = zs[j + 1] if zs[j + 1] is not None else bot["S"]
            xm, zm = (xa + xb_) / 2.0, (za + zb_) / 2.0
            wb, wt = face_bound("W", zm)
            eb, et = face_bound("E", zm)
            nb, nt = face_bound("N", xm)
            sb, st = face_bound("S", xm)
            x0b, x0t = -wb, -wt
            if xs[i] is not None:
                x0b, x0t = max(x0b, xs[i]), max(x0t, xs[i])
            x1b, x1t = eb, et
            if xs[i + 1] is not None:
                x1b, x1t = min(x1b, xs[i + 1]), min(x1t, xs[i + 1])
            z0b, z0t = -nb, -nt
            if zs[j] is not None:
                z0b, z0t = max(z0b, zs[j]), max(z0t, zs[j])
            z1b, z1t = sb, st
            if zs[j + 1] is not None:
                z1b, z1t = min(z1b, zs[j + 1]), min(z1t, zs[j + 1])
            ok = (x1b - x0b > 0.05 and x1t - x0t > 0.05 and z1b - z0b > 0.05 and z1t - z0t > 0.05)
            if ok and cols:
                cx, cz = (x0b + x1b + x0t + x1t) / 4.0, (z0b + z1b + z0t + z1t) / 4.0
                if any(cl["rect"][0] < cx < cl["rect"][1] and cl["rect"][2] < cz < cl["rect"][3] for cl in cols):
                    ok = False                 # a column (shaft, passage, head cavity or door) takes this cell

            def reach(plane, vb, vt):
                return plane is not None and abs(vb - plane) < 1e-6 and abs(vt - plane) < 1e-6
            grid[(i, j)] = {"bottom": (x0b, x1b, z0b, z1b), "top": (x0t, x1t, z0t, z1t), "ok": ok,
                            "rw": reach(xs[i], x0b, x0t), "re": reach(xs[i + 1], x1b, x1t),
                            "rn": reach(zs[j], z0b, z0t), "rs": reach(zs[j + 1], z1b, z1t)}

    def joined(A, B, a_key, b_key):
        return A["ok"] and B["ok"] and A[a_key] and B[b_key]
    cells, strips = [], []
    for (i, j), c in grid.items():
        if not c["ok"]:
            continue
        skip = "b"
        if i > 0 and joined(c, grid[(i - 1, j)], "rw", "re"):
            skip += "w"
        if i < nx - 1 and joined(c, grid[(i + 1, j)], "re", "rw"):
            skip += "e"
        if j > 0 and joined(c, grid[(i, j - 1)], "rn", "rs"):
            skip += "n"
        if j < nz - 1 and joined(c, grid[(i, j + 1)], "rs", "rn"):
            skip += "s"
        cells.append({"m": m, "y0": y0, "y1": y1, "bottom": c["bottom"], "top": c["top"], "skip": skip,
                      "ij": (i, j)})
    # exposed parts of shared planes
    for (i, j), A in grid.items():
        if not A["ok"]:
            continue
        if i < nx - 1 and joined(A, grid[(i + 1, j)], "re", "rw"):
            B = grid[(i + 1, j)]
            c = xs[i + 1]
            for side, idx in (("s", 3), ("n", 2)):
                ab, at = A["bottom"][idx], A["top"][idx]
                bb, bt = B["bottom"][idx], B["top"][idx]
                sgn = 1 if side == "s" else -1
                if sgn * (ab - bb) > 0.05 and sgn * (at - bt) > -0.01:
                    strips.append({"pts": [(c, y0, bb), (c, y0, ab), (c, y1, at), (c, y1, bt)], "n": (1.0, 0.0, 0.0)})
                elif sgn * (bb - ab) > 0.05 and sgn * (bt - at) > -0.01:
                    strips.append({"pts": [(c, y0, ab), (c, y0, bb), (c, y1, bt), (c, y1, at)], "n": (-1.0, 0.0, 0.0)})
        if j < nz - 1 and joined(A, grid[(i, j + 1)], "rs", "rn"):
            B = grid[(i, j + 1)]
            c = zs[j + 1]
            for side, idx in (("e", 1), ("w", 0)):
                ab, at = A["bottom"][idx], A["top"][idx]
                bb, bt = B["bottom"][idx], B["top"][idx]
                sgn = 1 if side == "e" else -1
                if sgn * (ab - bb) > 0.05 and sgn * (at - bt) > -0.01:
                    strips.append({"pts": [(bb, y0, c), (ab, y0, c), (at, y1, c), (bt, y1, c)], "n": (0.0, 0.0, 1.0)})
                elif sgn * (bb - ab) > 0.05 and sgn * (bt - at) > -0.01:
                    strips.append({"pts": [(ab, y0, c), (bb, y0, c), (bt, y1, c), (at, y1, c)], "n": (0.0, 0.0, -1.0)})
    return cells, strips


CELLS, EXPOSED = [], []
for _m in range(M_TOP):
    _c, _s = _tier_cells(_m)
    CELLS.extend(_c)
    EXPOSED.extend(_s)
CELLS_BY_M = {}
for _c in CELLS:
    CELLS_BY_M.setdefault(_c["m"], []).append(_c)
_CELL_GRID = {}                 # (m, gx, gz) -> cells of tier m whose plan box meets that 20 m square
for _c in CELLS:
    _b = (min(_c["bottom"][0], _c["top"][0]), max(_c["bottom"][1], _c["top"][1]),
          min(_c["bottom"][2], _c["top"][2]), max(_c["bottom"][3], _c["top"][3]))
    for _gx in range(int(math.floor(_b[0] / 20.0)), int(math.floor(_b[1] / 20.0)) + 1):
        for _gz in range(int(math.floor(_b[2] / 20.0)), int(math.floor(_b[3] / 20.0)) + 1):
            _CELL_GRID.setdefault((_c["m"], _gx, _gz), []).append(_c)


def _in_rect(rc, x, z, tol=1e-6):
    return rc[0] - tol <= x <= rc[1] + tol and rc[2] - tol <= z <= rc[3] + tol


def _rect_at(cell, y):
    t = (y - cell["y0"]) / max(1e-9, cell["y1"] - cell["y0"])
    return tuple(cell["bottom"][i] + (cell["top"][i] - cell["bottom"][i]) * t for i in range(4))


# ---------------------------------------------------------------------------------------------
# surface and solids
# ---------------------------------------------------------------------------------------------
def _flight_at(x, z):
    for s in STRIPS:
        fl = s["flight"]
        a, r = to_ar(s["face"], x, z)
        lo, hi = sorted((fl["r_out"], s["r"][0]))
        if fl.get("screened"):
            hi = s["r"][0] + STAIR_W                   # the trench: the stair only, the screen wall is a tier
        if fl["a0"] - 1e-6 <= a <= fl["a1"] + 1e-6 and lo - 1e-6 <= r <= hi + 1e-6:
            return s, a - fl["a0"], r
    return None


def surface_y(x, z):
    """height of the walkable / top surface at plan point (x, z): flight blocks, street bridges over
    the halls, the tiers, the ring; None outside the plinth"""
    hit = _flight_at(x, z)
    if hit is not None:
        s, sa, r = hit
        fl = s["flight"]
        if r <= s["r"][0] + STAIR_W:
            return stair_height(s["stair"], fl["y0"], sa)
        return fl["y0"] + (fl["y1"] - fl["y0"]) * min(1.0, sa / max(1.0, fl["a1"] - fl["a0"])) + 1.2
    for h in HALLS:
        if _in_rect(h["bridge"]["rect"], x, z):
            return h["bridge"]["y"]
    extra = max((_piece_top(p, x, z) for p in _pieces_at(x, z)), default=None)
    cell = None
    for m in range(M_TOP - 1, -1, -1):
        for c in CELLS_BY_M.get(m, []):
            if _in_rect(c["top"], x, z):
                cell = LV[m + 1]
                break
        if cell is not None:
            break
    if cell is None and _in_rect(PLINTH_TOP, x, z):
        cell = LAYERS[2]
    if extra is None:
        return cell
    return extra if cell is None else max(cell, extra)


def _solid_rect(t, y):
    """a listed solid's plan rect at height y (a battered solid narrows from "rect" at y0 to "rect_top" at y1)"""
    if "rect_top" not in t:
        return t["rect"]
    k = (y - t["y0"]) / max(1e-9, t["y1"] - t["y0"])
    return tuple(t["rect"][i] + (t["rect_top"][i] - t["rect"][i]) * k for i in range(4))


def _solid_at(x, y, z):
    if PLINTH_Y0 <= y <= LAYERS[2] and _in_rect(PLINTH_TOP, x, z):
        return True
    for m in range(M_TOP):
        if LV[m] - 1e-6 <= y <= LV[m + 1] + 1e-6:
            for c in CELLS_BY_M.get(m, []):
                if _in_rect(_rect_at(c, y), x, z, 0.0):
                    return True
    hit = _flight_at(x, z)
    if hit is not None:
        sy = surface_y(x, z)
        if hit[0]["flight"]["y0"] <= y <= sy:
            return True
    for t in SOLIDS:
        if t["y0"] <= y <= t["y1"] and _in_rect(_solid_rect(t, y), x, z, 0.0):
            return True
    for p in _pieces_at(x, z, 0.0):
        if _piece_solid(p, x, y, z):
            return True
    return False


def _solid_rock_at(x, y, z):
    """inside the mass (plinth, tier cells, corner blocks, listed solids), not counting the walk pieces"""
    if PLINTH_Y0 <= y <= LAYERS[2] and _in_rect(PLINTH_TOP, x, z):
        return True
    gx, gz = int(math.floor(x / 20.0)), int(math.floor(z / 20.0))
    for m in range(M_TOP):
        if LV[m] - 1e-6 <= y <= LV[m + 1] + 1e-6:
            for c in _CELL_GRID.get((m, gx, gz), ()):
                if _in_rect(_rect_at(c, y), x, z, 0.0):
                    return True
    hit = _flight_at(x, z)
    if hit is not None and hit[0]["flight"]["y0"] <= y <= surface_y(x, z):
        return True
    for t in SOLIDS:
        if t["y0"] <= y <= t["y1"] and _in_rect(_solid_rect(t, y), x, z, 0.0):
            return True
    return False


# ---------------------------------------------------------------------------------------------
# towers, bridges, berths, summit buildings
# ---------------------------------------------------------------------------------------------
M_S8 = m_street(5)          # the Tower Bridge lands on the lap-2 west street (S5, 262)
M_E11 = m_street(11)
# round 6 (check 4, defect 7): the towers stay inside the site (world x -285..585, local -435..435) on every
# preset: where the base is too broad for a 20 m tower 18 m off the plinth (broad), the tower narrows to 16 m
# and moves in. (Defect 8: the galleries and lift doors are on the bridge side of each tower, TW_GAL deep.)
SITE_HALF_X = 435.0
_TW_ROOM = SITE_HALF_X - 1.0 - EX
if TW_GAP + TW_W > _TW_ROOM:
    TW_W = 16.0
    TW_GAP = r2(_TW_ROOM - TW_W)
TW_GAL = 7.0                # the lift gallery in front of each tower's bridge-side face
_WX0, _WX1 = -EX - TW_GAP - TW_W, -EX - TW_GAP        # west lift tower, off the plinth's west side
_WZ = r2(0.3 * EZ)                                      # its centre z (south half, seen from the hero)
_T0, _T1 = _WX1, _WX1                                   # (old names; the tower now stands west)
_SWX = r2(_WX0 + TW_W / 2.0)
_ET0, _ET1 = EX + TW_GAP, EX + TW_GAP + TW_W
TOWERS = [
    {"id": "SW_TOWER", "rect": (r2(_WX0), r2(_WX1), r2(_WZ - 10), r2(_WZ + 10)), "top": r2(LV[M_S8] + 6.0)},
    {"id": "E_TOWER", "rect": (r2(_ET0), r2(_ET1), 10.0, 30.0), "top": r2(LV[M_E11] + 6.0)},
]
# THE CROWN (round 5): a broad, blunt, battered temple block on the axis, like the temple in the owner's reference:
# about three quarters of the summit's width (86 / 112 / 122 m), 50 m deep, its walls leaning in 4 m over its
# height (a talud, about 5 degrees) under a flat roof. On the axis of its south face a vertical frontispiece
# carries the tall lit door, the bronze half-round shell over it (a low relief, its rim 1 m proud) and the clock
# above the shell, set 0.5 m proud of the rim so that nothing below loses it. Broad steps (18 risers) run across
# the whole podium front from a level forecourt. The letters THE GARDENS stand on the roof edge, 16 m tall.
# In front of the forecourt the last flight (corner 20) climbs in its trench behind the screen wall.
_SUM_HW = (SUMMIT_RECT[1] - SUMMIT_RECT[0]) / 2.0
TEMPLE_HW = r2(_SUM_HW - 19.0)          # half width: the lift bay (12 m) and a 2.5 m gap stay west of the podium
SUMMIT_FORECOURT = 3.0     # round 6: 3 m on every preset (the crown as near the summit edge as the trench allows)
#                 # level forecourt between corner 20's trench and the guild steps
# round 6 (check 4, defect 9): a higher podium so the door's foot rises toward the summit edge's sightline and the
# steps show from the hero view: 36 risers in two broad flights of 18 with a landing between them (5.4 m)
# (compact keeps one flight of 18: its summit is so narrow in z that a deeper stair pushes the clock behind the
# summit edge from the two close views)
GUILD_RISERS = 18 if PRESET == "compact" else 36
GUILD_SILL = r2(568.0 + GUILD_RISERS * RISER)   # 573.4 (compact 570.7): the podium top and the door sill
_GUILD_FB = flight_block(GUILD_SILL - 568.0)
GUILD_FLIGHTS = _GUILD_FB["flights"]           # 2
GUILD_RUN = _GUILD_FB["length"]                # 15.63 m: two runs of 6.06 m and a 3.5 m landing
GUILD_APRON = 3.0
#                      # the podium's level apron in front of the door
PODIUM_OUT = 1.0                        # the podium stands this far out beside the block (4 m walk to the bar)
_Z_STEPS_FOOT = ZS - SUMMIT_EDGE - SUMMIT_FORECOURT
TEMPLE_FRONT = _Z_STEPS_FOOT - GUILD_RUN - GUILD_APRON
TEMPLE_DEPTH = r2(min(50.0, TEMPLE_FRONT - (SUMMIT_RECT[2] + 24.0) - 6.0))      # clear of the two summit pads
TEMPLE_BATTER = 4.0                     # each battered wall leans in this much from the sill to the roof
# round 6: the roof at the cap (625; compact 622 to stay a blunt block), a 12 x 22 m door (compact 20 m), and the
# shell sized to fit between the door and the clock under the roof (so the door, not the fan, reads)
TEMPLE_Y1 = 622.0 if PRESET == "compact" else 625.0   # the flat roof (parapet top); highest solid cap 625
_DOOR_H = 20.0 if PRESET == "compact" else 22.0
_DOOR_HW = 6.0
_DOOR_TOP = r2(GUILD_SILL + _DOOR_H)
_SHELL_Y = r2(_DOOR_TOP + 0.5)
_CLOCK_R = 4.5
_SHELL_R = r2(min(20.0, TEMPLE_Y1 - 1.0 - 2 * _CLOCK_R - 0.6 - _SHELL_Y))
_CLOCK_Y = r2(_SHELL_Y + _SHELL_R + 0.6 + _CLOCK_R)
_PORTAL_HW = r2(_SHELL_R + 4.0)
_tr = (-TEMPLE_HW, TEMPLE_HW, r2(TEMPLE_FRONT - TEMPLE_DEPTH), r2(TEMPLE_FRONT))
TEMPLE = {"rect": _tr, "y0": 568.0, "y1": TEMPLE_Y1,
          "w": r2(2 * TEMPLE_HW), "depth": TEMPLE_DEPTH,
          "rect_top": rr((_tr[0] + TEMPLE_BATTER, _tr[1] - TEMPLE_BATTER, _tr[2] + TEMPLE_BATTER, _tr[3] - TEMPLE_BATTER)),
          "batter": TEMPLE_BATTER, "roof": "flat, behind a solid parapet; no spire, no steps on the roof",
          "podium": (r2(-TEMPLE_HW - PODIUM_OUT), r2(TEMPLE_HW + PODIUM_OUT), r2(TEMPLE_FRONT - TEMPLE_DEPTH - 4.0),
                     r2(_Z_STEPS_FOOT - GUILD_RUN)),
          "portal": {"rect": (-_PORTAL_HW, _PORTAL_HW, r2(TEMPLE_FRONT - 6.0), r2(TEMPLE_FRONT)),
                     "y": (GUILD_SILL, TEMPLE_Y1),
                     "note": "the vertical frontispiece on the axis (the battered walls lean back either side of "
                             "it): door, shell and clock on its face"},
          "door": {"x": (-_DOOR_HW, _DOOR_HW), "y": (GUILD_SILL, _DOOR_TOP), "z": r2(TEMPLE_FRONT), "faces": "S",
                   "lit": "warm, the whole opening (a tall lit door, as in the reference)"},
          "steps": {"rect": (r2(-TEMPLE_HW - PODIUM_OUT), r2(TEMPLE_HW + PODIUM_OUT), r2(_Z_STEPS_FOOT - GUILD_RUN),
                             r2(_Z_STEPS_FOOT)), "y": (568.0, GUILD_SILL), "risers": GUILD_RISERS,
                    "riser": RISER, "run": GUILD_RUN, "flights": GUILD_FLIGHTS,
                    "risers_per_flight": _GUILD_FB["risers_per_flight"],
                    "pieces": [],
                    "note": "thirty-six broad steps in two flights with a landing, across the whole front of the "
                            "podium, from the forecourt to the apron before the door"},
          "forecourt": {"rect": (r2(-TEMPLE_HW - PODIUM_OUT), r2(TEMPLE_HW + PODIUM_OUT), r2(_Z_STEPS_FOOT), r2(ZS - SUMMIT_EDGE)),
                        "y": 568.0, "note": "level, between the trench's north parapet and the steps"},
          "shell": {"r": _SHELL_R, "y": _SHELL_Y, "proj": 1.0, "material": "bronze", "kind": "half-round fan, 9 ribs",
                    "x": 0.0, "z": r2(TEMPLE_FRONT + 1.0),
                    "note": "a low relief over the door: its rim stands 1.0 m proud of the frontispiece"},
          "clock": {"face": "S", "r": _CLOCK_R, "y": _CLOCK_Y, "x": 0.0, "z": r2(TEMPLE_FRONT + 1.8),
                    "note": "a 9 m lit dial on a short drum above the shell, 0.5 m proud of the shell's rim, so that "
                            "no view from below loses it behind the shell"},
          "use": "the gardeners' guild hall: a public hall (flower shows, exhibitions, weddings); flat roof "
                 "behind a solid parapet; only the sign's letters stand on it"}


def _guild_step_pieces():
    """round 6 (minor 3): the guild steps as explicit flights and landings (data for the builders; the walk
    surface keeps them as before): from the forecourt (south, z = the steps' foot) north up to the apron"""
    st_ = TEMPLE["steps"]
    x0, x1, zt, zf = st_["rect"]
    fb = _GUILD_FB
    out, z, y = [], zf, 568.0
    for i in range(fb["flights"]):
        za = z - fb["run_per_flight"]
        out.append({"kind": "flight", "rect": rr((x0, x1, za, z)), "axis": "z", "y_at_lo": r2(y + fb["rise_per_flight"]),
                    "y_at_hi": r2(y), "risers": fb["risers_per_flight"], "riser": fb["riser_m"], "slab": SLAB,
                    "role": "guild steps flight %d" % (i + 1)})
        z, y = za, y + fb["rise_per_flight"]
        if i < fb["flights"] - 1:
            out.append({"kind": "landing", "rect": rr((x0, x1, z - fb["landing"], z)), "y0": r2(y - SLAB), "y1": r2(y),
                        "walk": True, "role": "guild steps landing"})
            z -= fb["landing"]
    return out


TEMPLE["steps"]["pieces"] = _guild_step_pieces()
BAR = {"rect": (SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], r2(ZS - 30.0), r2(SUMMIT_BAY["z_back"])),
       "y0": 568.0, "y1": 576.0, "use": "the observatory bar over the lift bay"}
LOOKOUT = {"rect": (SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], SUMMIT_BAY["z_back"], r2(ZS + 6.0)), "y": 568.0}
_c20 = STRIPS[20]["flight"]["trench"]
_c20x = (-_c20["a"][1], -_c20["a"][0])
TRENCH_PARAPETS = [
    {"id": "C20_SCREEN", "rect": rr((_c20x[0], _c20x[1], _c20["screen"]["r"][0], _c20["screen"]["r"][1])),
     "y0": 568.0, "y1": _c20["screen"]["parapet_y"], "note": "the parapet on the screen wall (south rim)"},
    {"id": "C20_RIM", "rect": rr((_c20x[0], _c20x[1], _c20["r"][0] - 0.6, _c20["r"][0])),
     "y0": 568.0, "y1": _c20["screen"]["parapet_y"], "note": "the parapet on the forecourt side (north rim)"}]

SOLIDS = [{"id": t["id"], "rect": t["rect"], "y0": PLINTH_Y0, "y1": t["top"]} for t in TOWERS] + \
         [{"id": "TEMPLE", "rect": TEMPLE["rect"], "rect_top": TEMPLE["rect_top"], "y0": GUILD_SILL, "y1": TEMPLE["y1"]},
          {"id": "TEMPLE_PORTAL", "rect": TEMPLE["portal"]["rect"], "y0": GUILD_SILL, "y1": TEMPLE["y1"]},
          {"id": "PODIUM", "rect": TEMPLE["podium"], "y0": 568.0, "y1": GUILD_SILL},
          {"id": "BAR", "rect": BAR["rect"], "y0": 568.0, "y1": 576.0}] + \
         [{"id": q["id"], "rect": q["rect"], "y0": q["y0"], "y1": q["y1"]} for q in TRENCH_PARAPETS] + \
         [{"id": "FIN_%s%d" % (h["id"], i + 1), "rect": fn["rect"], "y0": fn["y0"], "y1": fn["y1"]}
          for h in HALLS for i, fn in enumerate(h["fins"])] + \
         [{"id": "SHOULDER_%s%d" % (h["id"], i + 1), "rect": sh["rect"], "y0": sh["y0"], "y1": sh["y1"]}
          for h in HALLS for i, sh in enumerate(h["shoulders"])]
# round 5: the great stair's gate pylons on the ring
GREAT_STAIR = [b for b in BAND_RUNS if b["kind"] == "great stair"][0]
SOLIDS.extend({"id": q["id"], "rect": q["rect"], "y0": q["y0"], "y1": q["y1"]}
              for q in GREAT_STAIR["layout"]["gate"]["pylons"])

_s8_edge = E["W"][M_S8]
_e11_edge = E["E"][M_E11]
BRIDGES = [
    {"id": "TOWER_BRIDGE", "rect": (r2(_WX1 + TW_GAL), r2(-_s8_edge), r2(_WZ - 6), r2(_WZ + 6)), "y": r2(LV[M_S8]), "beam": 5.0,
     "width": 12.0, "from": "SW_GAL_L5", "to": "S5", "use": "THE TOWER BRIDGE: west lift tower to the lap-2 west street"},
    {"id": "SW_STUB", "rect": (r2(_WX1 + TW_GAL), r2(-EX), r2(_WZ - 6), r2(_WZ + 6)), "y": LAYERS[2], "beam": 4.0, "width": 12.0,
     "from": "SW_GAL_L2", "to": "RING", "use": "west tower to the market ring"},
    {"id": "HIGH_BRIDGE", "rect": (r2(_e11_edge), r2(_ET0 - TW_GAL), 14.0, 26.0), "y": r2(LV[M_E11]), "beam": 5.0,
     "width": 12.0, "from": "E_GAL_TOP", "to": "S11", "use": "THE HIGH BRIDGE: east tower to lap 3 east"},
    {"id": "E_STUB", "rect": (r2(EX), r2(_ET0 - TW_GAL), 14.0, 26.0), "y": LAYERS[2], "beam": 4.0, "width": 12.0,
     "from": "E_GAL_L2", "to": "RING", "use": "east tower to the market ring"},
    {"id": "FOOTBRIDGE_L4", "rect": (-9.0, 9.0, r2(E["S"][m_street(4)]), r2(CITY_EDGE_Z)), "y": LAYERS[4], "beam": 3.0,
     "width": 18.0, "from": "CITY_E1F1", "to": "S4",
     "use": "the Gardens' L4 footbridge: slung under the viaduct (one structure: rail at 262, walkers at 244), "
            "from the grid's north edge (d 465) to the L4 street"},
]
for h in HALLS:
    BRIDGES.append({"id": "HALLBRIDGE_" + h["id"], "rect": h["bridge"]["rect"], "y": h["bridge"]["y"], "beam": 1.8,
                    "width": r2(h["bridge"]["rect"][3] - h["bridge"]["rect"][2]), "from": h["next_strip"],
                    "to": h["next_strip"], "use": "the %s street over the head of hall %s" % (h["next_strip"], h["id"])})


def _gen_berths():
    s = STRIPS[9]
    out = []
    lo, hi = s["a_level"] + 20.0, s["a"][1] - D - 20.0
    bands = BAND_AT["W"]
    cands = [lo + (hi - lo) * t for t in (0.1, 0.35, 0.6, 0.85)]
    for i, a in enumerate(cands):
        for c in bands:
            if abs(a - c) < BAND_W / 2.0 + 14.0:
                a = c + (BAND_W / 2.0 + 14.0) * (1 if a >= c else -1)
        rc = rect_af("W", a - 10.0, a + 10.0, s["r"][1], s["r"][1] + 14.0)
        out.append({"id": "JETTY_%d" % (i + 1), "floor": "S9", "y": s["y"], "rect": rr(rc), "pad": (14.0, 20.0)})
    sr = SUMMIT_RECT
    out.append({"id": "SUMMIT_PAD_W", "floor": "SUMMIT_S", "y": 568.0,
                "rect": rr((sr[0] + 4.0, sr[0] + 30.0, sr[2] + 4.0, sr[2] + 24.0)), "pad": (26.0, 20.0)})
    out.append({"id": "SUMMIT_PAD_E", "floor": "SUMMIT_S", "y": 568.0,
                "rect": rr((sr[1] - 30.0, sr[1] - 4.0, sr[2] + 4.0, sr[2] + 24.0)), "pad": (26.0, 20.0)})
    return out


BERTHS = _gen_berths()


# ---------------------------------------------------------------------------------------------
# the summit garden (round 5): the larger summit is filled, never a big empty deck. Kept open: the forecourt and
# the promenade along the south edge (from the lookout to the trench head), a 6 m walk round the podium, the ways
# to the two pads. Everything else is laid out as garden pieces on a 1 m grid: two basins on the south promenade,
# a tea pavilion on the axis behind the hall, pergolas and fan-palm beds, each piece at most 14 m with 2 m paths.
# ---------------------------------------------------------------------------------------------
SUMMIT_WALK_W = 6.0


def _summit_layout():
    sr = SUMMIT_RECT
    x0, z0 = int(math.floor(sr[0])), int(math.floor(sr[2]))
    nx, nz = int(math.ceil(sr[1])) - x0, int(math.ceil(sr[3])) - z0
    occ = [[None] * nz for _ in range(nx)]          # None open deck, "path", or what takes the cell

    def mark(rc, what, force=False):
        for i in range(max(0, int(math.floor(rc[0] - x0))), min(nx, int(math.ceil(rc[1] - x0)))):
            for j in range(max(0, int(math.floor(rc[2] - z0))), min(nz, int(math.ceil(rc[3] - z0)))):
                cx, cz = x0 + i + 0.5, z0 + j + 0.5
                if rc[0] <= cx <= rc[1] and rc[2] <= cz <= rc[3] and (force or occ[i][j] is None):
                    occ[i][j] = what
    pd, stp = TEMPLE["podium"], TEMPLE["steps"]["rect"]
    mark(pd, "podium", True)
    mark(stp, "steps", True)
    mark(BAR["rect"], "bar", True)
    mark((SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], SUMMIT_BAY["z_back"], sr[3]), "lookout", True)
    for b in BERTHS:
        if b["floor"] == "SUMMIT_S":
            mark(b["rect"], "pad", True)
    tr = _c20
    mark((_c20x[0], _c20x[1], tr["r"][0] - 0.6, sr[3]), "trench", True)
    w = SUMMIT_WALK_W
    paths = [TEMPLE["forecourt"]["rect"],
             (sr[0], _c20x[0], ZS - SUMMIT_EDGE, ZS - SUMMIT_EDGE + w),             # the south promenade
             (pd[0] - w, pd[0], pd[2] - w, ZS - SUMMIT_EDGE),                        # west of the podium
             (pd[1], pd[1] + w, pd[2] - w, ZS - SUMMIT_EDGE),                        # east of the podium
             (sr[0] + 1.0, sr[1] - 1.0, pd[2] - w, pd[2])]                           # north of it, pad to pad
    for b in BERTHS:                                                            # a way from that walk to each pad
        if b["floor"] == "SUMMIT_S":
            bx = (b["rect"][0] + b["rect"][1]) / 2.0
            paths.append((bx - w / 2.0, bx + w / 2.0, b["rect"][3] - 1.0, pd[2] - w + 1.0))
    for rc in paths:
        mark(rc, "path")
    # the garden pieces: greedy rectangles over the open cells, cut into pieces of at most 14 m with 2 m paths
    pieces = []

    def free(i, j):
        return 0 <= i < nx and 0 <= j < nz and occ[i][j] is None
    for j in range(nz):
        for i in range(nx):
            if not free(i, j):
                continue
            wi = 0
            while free(i + wi, j) and wi < 14:
                wi += 1
            hj = 0
            while hj < 14 and all(free(i + q, j + hj) for q in range(wi)):
                hj += 1
            for q in range(wi):
                for r_ in range(hj):
                    occ[i + q][j + r_] = "piece"
            # a 2 m path ring round each piece is taken out of it (the piece keeps its inner part)
            rc = (x0 + i, x0 + i + wi, z0 + j, z0 + j + hj)
            inner = (rc[0] + 1.0, rc[1] - 1.0, rc[2] + 1.0, rc[3] - 1.0)
            if inner[1] - inner[0] >= 3.0 and inner[3] - inner[2] >= 3.0:
                pieces.append(rr(inner))
            else:
                for q in range(wi):
                    for r_ in range(hj):
                        occ[i + q][j + r_] = "path"
    # kinds: the tea pavilion on the axis behind the hall, two basins on the south promenade (west of the trench
    # head), pergolas on the flanks, fan-palm beds elsewhere
    out = []
    behind = [p for p in pieces if p[3] <= pd[2] - w + 1e-6]
    pav = min(behind, key=lambda p: abs((p[0] + p[1]) / 2.0)) if behind else None
    south = sorted([p for p in pieces if p[2] >= ZS - SUMMIT_EDGE + w - 1e-6], key=lambda p: -(p[1] - p[0]) * (p[3] - p[2]))
    basins = south[:2]
    for n, p in enumerate(pieces):
        area = (p[1] - p[0]) * (p[3] - p[2])
        if p is pav:
            kind, y1, palms = "tea pavilion", 575.0, 0
        elif p in basins:
            kind, y1, palms = "basin", 568.6, 0
        elif abs((p[0] + p[1]) / 2.0) > TEMPLE_HW and (n % 2 == 0):
            kind, y1, palms = "pergola", 572.0, 0
        else:
            kind, y1, palms = "fan-palm bed", 569.2, max(1, int(area // 30.0))
        out.append({"id": "SUMMIT_%s_%d" % (kind.split()[-1].upper(), n + 1), "kind": kind, "rect": p,
                    "y0": 571.4 if kind == "pergola" else 568.0, "y1": y1, "palms": palms,
                    "note": {"tea pavilion": "a glass-and-bronze pavilion, open on four sides",
                             "basin": "a still basin with a low rim",
                             "pergola": "a pergola roof on slim posts (walk under it), vines",
                             "fan-palm bed": "a raised bed (1.2 m) of fan palms, ferns and flowers"}[kind]})
    return {"grid": (x0, z0, nx, nz), "occ": occ, "paths": [rr(p) for p in paths], "pieces": out}


SUMMIT_LAYOUT = _summit_layout()
SUMMIT_GARDEN = SUMMIT_LAYOUT["pieces"]
SOLIDS.extend({"id": q["id"], "rect": q["rect"], "y0": q["y0"], "y1": q["y1"]} for q in SUMMIT_GARDEN)


# ---------------------------------------------------------------------------------------------
# programme: shops, homes, ledges, gardens
# ---------------------------------------------------------------------------------------------
LAP_PROG = {
    0: {"name": "the market ring", "use": "market"},
    1: {"name": "lap 1, the everyday lap (L3-L4)", "cluster": 4, "w": 9.0, "gap": 26.0,
        "use": "everyday shops in clusters of four with garden runs between",
        "kinds": ["grocer", "baker", "chemist", "tailor", "butcher", "newsagent", "laundry", "hardware", "cobbler",
                  "greengrocer", "post office", "barber", "stationer", "tobacconist", "dairy", "fishmonger"]},
    2: {"name": "lap 2, the boutique lap (L4-L5)", "cluster": 5, "w": 8.0, "gap": 22.0,
        "use": "boutiques and cafes with umbrellas; the city's L4",
        "kinds": ["hatter", "florist", "bookshop", "records", "jeweller", "perfumer", "cafe", "glover", "gallery",
                  "optician", "watchmaker", "haberdasher", "cafe", "shoe shop", "toy shop", "photographer"]},
    3: {"name": "lap 3, the mixed lap (L5-L6)", "cluster": 3, "w": 9.0, "gap": 34.0,
        "use": "shops under flats, a doctor, a dance school, a small hotel",
        "kinds": ["wine merchant", "delicatessen", "doctor", "dentist", "cafe", "dance school", "music teacher",
                  "frame maker", "bank branch", "bakery", "florist", "bookshop", "tailor"]},
    4: {"name": "lap 4, the residential lap (L6-L7)", "cluster": 1, "w": 6.0, "gap": 90.0,
        "use": "residents' lanes: lawns, pergolas, benches, a kiosk now and then",
        "kinds": ["newsstand", "flower kiosk", "tobacco kiosk", "ice kiosk"]},
    5: {"name": "lap 5, the villa lap (L7-L8)", "cluster": 1, "w": 6.0, "gap": 70.0,
        "use": "terrace villas with private gardens behind solid parapets; on the street now and then a small "
               "pavilion or kiosk of its own (round 5)",
        "kinds": ["tea pavilion", "flower kiosk", "newsstand", "garden pavilion", "ice kiosk"]},
    6: {"name": "the summit", "use": "precinct"},
}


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


def _cut_a_ranges(f, m, kinds=("band", "hall", "halt", "bay", "notch"), pad=0.0):
    out = []
    for c in CUTS:
        if c["face"] == f and c["m0"] <= m <= c["m1"] and c["kind"] in kinds:
            out.append((c["a0"] - pad, c["a1"] + pad))
    return out


def _excluded_a(s):
    f, m = s["face"], s["m"]
    ex = _cut_a_ranges(f, m - 1, ("band",), 3.0)
    if f == "S":
        for h in HALLS:
            cr = h["lift_court"]["rect"]
            lc = h["light_court"]["rect"]
            if s["id"] == h["strip"]:          # the hall's forecourt: the glass, the fins and both courts
                lo = min(h["x"][0] - FIN_T, cr[0], lc[0])
                hi = max(h["x"][1] + FIN_T, cr[1], lc[1])
                ex.append((-hi - 6.0, -lo + 6.0))
            if s["id"] == h["next_strip"]:     # the short bridge over the lift court
                ex.append((-cr[1] - 4.0, -cr[0] + 4.0))
        if s["k"] == 16:
            ex.append((-SUMMIT_BAY["x"][1] - 4.0, -SUMMIT_BAY["x"][0] + 4.0))
    for b in BRIDGES:
        if b["to"] == s["id"] and not b["id"].startswith("HALLBRIDGE"):
            rc = b["rect"]
            a0, _ = to_ar(f, rc[0], rc[2])
            a1, _ = to_ar(f, rc[1], rc[3])
            ex.append((min(a0, a1) - 6.0, max(a0, a1) + 6.0))
    return ex


def _gen_shops():
    shops = []
    ki = Counter()
    for s in STRIPS[:20]:
        p = LAP_PROG[s["lap"]]
        if not p.get("cluster"):
            continue
        a0, a1 = s["a_level"] + 4.0, s["a"][1] - D - 4.0
        r = s["r"][0]
        for (s0, s1) in _free(a0, a1, _excluded_a(s)):
            a = s0 + 3.0
            while a + p["w"] <= s1 - 2.0:
                n_here = min(p["cluster"], int((s1 - 2.0 - a) // p["w"]))
                if n_here <= 0:
                    break
                for i in range(n_here):
                    kind = p["kinds"][ki[s["lap"]] % len(p["kinds"])]
                    ki[s["lap"]] += 1
                    w = 14.0 if kind == "cafe" else p["w"]
                    if a + w > s1 - 1.0:
                        break
                    x0, z0 = to_xz(s["face"], a, r)
                    x1, z1 = to_xz(s["face"], a + w, r)
                    shops.append({"floor": s["id"], "lap": s["lap"], "face": s["face"], "kind": kind,
                                  "p0": (r2(x0), s["y"], r2(z0)), "p1": (r2(x1), s["y"], r2(z1)), "w": w,
                                  "h": SHOP_H, "depth_in_wall": 8.0})
                    a += w
                a += p["gap"]
    # the market ring: arcade fronts in the plinth-top wall (foot of tier 0) on S, W, N
    for f in ("S", "W", "N"):
        lo, hi = a_extent(f, 0)
        lo, hi = lo + RING + 12.0, hi - RING - 12.0
        ex = _cut_a_ranges(f, 0, ("band", "notch"), 4.0)
        i = 0
        for (s0, s1) in _free(lo, hi, ex):
            a = s0
            while a + 12.0 <= s1:
                kind = "cinema" if (f == "S" and i == 6) else ["cheese", "fruit", "spice merchant", "coffee roaster",
                                                                "bakery", "fishmonger", "florist", "butcher",
                                                                "pasta maker", "wine", "seed merchant",
                                                                "kitchenware"][i % 12]
                w = 32.0 if kind == "cinema" else 12.0
                if a + w > s1:
                    break
                r = foot_dist(f, 0)
                x0, z0 = to_xz(f, a, r)
                x1, z1 = to_xz(f, a + w, r)
                shops.append({"floor": "RING", "lap": 0, "face": f, "kind": kind, "p0": (r2(x0), 80.0, r2(z0)),
                              "p1": (r2(x1), 80.0, r2(z1)), "w": w, "h": 8.0, "depth_in_wall": 12.0})
                a += w + (14.0 if i % 3 == 2 else 0.0)
                i += 1
    for h, items in zip(HALLS, ([("cafe", "the Halt Buffet", 14.0), ("kiosk", "newsstand", 4.0)],
                                [("cafe", "Palm Court cafe", 14.0), ("orchid shop", "orchids", 8.0)],
                                [("tea room", "the Upper Glass", 14.0), ("seed shop", "seeds and bulbs", 8.0)])):
        for kind, name, w in items:
            shops.append({"floor": "HALL_" + h["id"], "lap": "ABC".index(h["id"]) + 2, "face": "S", "kind": kind,
                          "name": name, "p0": None, "p1": None, "w": w, "h": 6.0, "in_hall": h["id"],
                          "depth_in_wall": 0.0})
    shops.append({"floor": "SUMMIT_S", "lap": 6, "face": "S", "kind": "observatory bar", "p0": None, "p1": None,
                  "w": 22.0, "h": 8.0, "depth_in_wall": 0.0})
    return shops


def _corner_block_plan(s):
    """a corner flight block's plan rect (the region _flight_at answers for), in x/z"""
    fl = s["flight"]
    lo, hi = sorted((fl["r_out"], s["r"][0]))
    if fl.get("screened"):
        hi = s["r"][0] + STAIR_W
    return rect_af(s["face"], fl["a0"], fl["a1"], lo, hi)


def _corner_block_excl(f, m, d):
    """round 6 (check 4, defect 2): the a-ranges of ledge m on face f that lie over a corner flight block of ANY
    face. There the surface is the flight, not the ledge level, so the ledge stops at the block's edge."""
    out = []
    r0, r1 = E[f][m] - d, E[f][m]
    for s in STRIPS:
        if not s.get("flight"):
            continue
        bx0, bx1, bz0, bz1 = _corner_block_plan(s)
        pa = [to_ar(f, x, z) for x in (bx0, bx1) for z in (bz0, bz1)]
        ba0, ba1 = min(p[0] for p in pa), max(p[0] for p in pa)
        br0, br1 = min(p[1] for p in pa), max(p[1] for p in pa)
        if min(r1, br1) - max(r0, br0) > 1e-6:
            out.append((ba0 - 0.01, ba1 + 0.01))
    # (check 4, defect 5) a street of another face on this level owns its end square: no ledge is booked there
    for s in STRIPS[:20]:
        if s["m"] != m or s["face"] == f:
            continue
        bx0, bx1, bz0, bz1 = s["zone"]
        pa = [to_ar(f, x, z) for x in (bx0, bx1) for z in (bz0, bz1)]
        ba0, ba1 = min(p[0] for p in pa), max(p[0] for p in pa)
        br0, br1 = min(p[1] for p in pa), max(p[1] for p in pa)
        if min(r1, br1) - max(r0, br0) > 1e-6:
            out.append((ba0 - 0.01, ba1 + 0.01))
    return out


def _gen_ledges():
    """the garden ledges: every narrow tread on every face, minus what the cuts take"""
    out = []
    for m in range(1, M_TOP):
        for f in FACES:
            if is_street(f, m):
                continue
            d = LEDGE[f]
            a0, a1 = a_extent(f, m)
            ex = _cut_a_ranges(f, m) + _cut_a_ranges(f, m - 1, ("notch", "hall", "halt", "bay"))
            ex += _corner_block_excl(f, m, d)   # round 6: a corner flight's block (of any face) takes the ledge
            if f == "S":
                for h in HALLS:                # the fins take the ends of the ledges up to the springing
                    if h["y0"] < LV[m] <= h["gable"]["spring_y"] + 1e-6:
                        for fn in h["fins"]:
                            ex.append((-fn["rect"][1], -fn["rect"][0]))
            for (p0, p1) in _free(a0 + d, a1 - d, ex):
                if p1 - p0 < 8.0:
                    continue
                gal = d >= 3.0
                out.append({"face": f, "m": m, "y": r2(LV[m]), "a": (r2(p0), r2(p1)), "r": r2(E[f][m]),
                            "depth": d, "length": r2(p1 - p0),
                            "kind": "garden-flat gallery" if gal else "planted cornice with balconies",
                            "riser_above": r2(LV[m + 1] - LV[m]),
                            "rect": rr(rect_af(f, p0, p1, E[f][m] - d, E[f][m]))})
    return out


LEDGES = _gen_ledges()


def _flag_ledges():
    """decision 2: every ledge run is public or private. Public: the S, W and E faces of mid and broad, at
    least PUBLIC_MIN_WALK of clear walk beside the planter, at least PUBLIC_MIN_LEN long, below lap 5.
    Private: the N cornices, every compact ledge, lap 5's villa terraces, stubs, anything too narrow."""
    cnt = Counter()
    for L in LEDGES:
        f, m = L["face"], L["m"]
        cnt[(f, m)] += 1
        L["id"] = "LEDGE_%s%d_%d" % (f, m, cnt[(f, m)])
        plant = 1.5 if L["depth"] >= 3.0 else min(1.2, L["depth"] * 0.5)
        L["planter"] = r2(plant)
        L["clear_walk"] = r2(L["depth"] - plant)
        why = []
        if PRESET == "compact":
            why.append("compact: every ledge is a private cornice")
        if f == "N":
            why.append("north cornice")
        if L["y"] >= PRIVATE_FROM_Y - 1e-6:
            why.append("lap 5 villa terrace")
        if L["depth"] - plant < PUBLIC_MIN_WALK - 1e-6:
            why.append("clear walk %.2f m < %.2f m" % (L["depth"] - plant, PUBLIC_MIN_WALK))
        closed_by = [w.split(" ")[0] if w.startswith("stub") else w for w in why]
        if L["length"] < PUBLIC_MIN_LEN - 1e-6:
            why.append("stub %.1f m < %.0f m" % (L["length"], PUBLIC_MIN_LEN))
            closed_by.append("stub")
        L["closed_by"] = closed_by          # round 6: the reasons, in short (a lone "stub" may open as a passage)
        L["public"] = not why
        L["access"] = "public gallery walk" if not why else "private (" + "; ".join(why) + ")"


_flag_ledges()
SHOPS = _gen_shops()


def _gen_homes():
    homes = []
    for L in LEDGES:
        storeys = max(1, int((L["riser_above"] - 0.6) // 3.6))
        n = int(L["length"] // FLAT_BAY)
        kind = "garden flats (duplex) on the gallery" if L["kind"].startswith("garden") else \
            "cornice flats behind a planted balcony"
        homes.append({"face": L["face"], "m": L["m"], "y": L["y"], "kind": kind, "count": n,
                      "storeys": storeys, "lit_share": 1.0 / 7.0})
    for k in range(16, 20):
        s = STRIPS[k]
        n = int(max(0.0, s["level_length"] - D) // 22.0)
        homes.append({"face": s["face"], "m": s["m"], "y": s["y"], "kind": "terrace villas on the lap-5 street",
                      "count": n, "storeys": 2, "lit_share": 0.25})
    return homes


HOMES = _gen_homes()


def _gen_gardens():
    G = []
    for s in STRIPS[:20]:
        f = s["face"]
        L = s["level_length"]
        G.append({"floor": s["id"], "kind": "palm planter edge", "area": r2(L * EDGE_PLANTER),
                  "palms": int(L // 16.0), "public": True})
        G.append({"floor": s["id"], "kind": "stepped planter beside corner %d" % s["k"],
                  "area": 0.0 if s["flight"].get("screened") else
                  r2(s["stair"]["length"] * max(0.0, s["flight"]["r_out"] - s["r"][0] - STAIR_W - SIDE_WALL)),
                  "palms": int(s["stair"]["length"] // 18.0), "public": True})
        shop_len = sum(q["w"] for q in SHOPS if q["floor"] == s["id"])
        bed = max(0.0, L - D - shop_len)
        kind = "lawns and pergolas" if s["lap"] == 4 else ("private villa gardens" if s["lap"] == 5 else
                                                           "beds and cafe tables under the arcade")
        G.append({"floor": s["id"], "kind": kind, "area": r2(bed * FORE_W * 0.8), "palms": int(bed // 30.0),
                  "public": s["lap"] != 5})
    for L in LEDGES:
        plant = 1.5 if L["depth"] >= 3.0 else min(1.2, L["depth"] * 0.5)
        G.append({"floor": None, "kind": "ledge planter (" + L["kind"] + ")", "area": r2(L["length"] * plant),
                  "palms": int(L["length"] // 45.0) if L["depth"] >= 3.0 else 0, "public": False})
    for h in HALLS:
        fr = h["front_rect"]
        area = (fr[1] - fr[0]) * (fr[3] - fr[2]) * 0.6
        G.append({"floor": "HALL_" + h["id"], "kind": "palm house beds and galleries (hall %s)" % h["id"],
                  "area": r2(area), "palms": len(h["palms"]) + sum(len(g["palms"]) for g in h["galleries"]),
                  "public": True})
    sr = SUMMIT_RECT
    pd = TEMPLE["podium"]
    area = (sr[1] - sr[0]) * (sr[3] - sr[2]) - (pd[1] - pd[0]) * (pd[3] - pd[2])
    beds = [q for q in SUMMIT_GARDEN if q["kind"] == "fan-palm bed"]
    G.append({"floor": "SUMMIT_S", "kind": "the summit garden round the guild hall: fan-palm beds, pergolas, two "
                                            "basins, the tea pavilion (SUMMIT_GARDEN)",
              "area": r2(sum((q["rect"][1] - q["rect"][0]) * (q["rect"][3] - q["rect"][2]) for q in SUMMIT_GARDEN)),
              "palms": sum(q["palms"] for q in beds), "public": True})
    G.append({"floor": "RING", "kind": "plane trees in tubs on the ring's outer edge", "area": r2(4.0 * 8 * EX),
              "palms": 0, "trees": int(8 * EX // 30.0), "public": True})
    return G


GARDENS = _gen_gardens()


# ---------------------------------------------------------------------------------------------
# floors, stairs, lifts
# ---------------------------------------------------------------------------------------------
def _gen_floors():
    F = []
    ring = []
    for f in FACES:
        lo, hi = a_extent(f, 0)
        ring.append(rr(rect_af(f, lo, hi, E[f][0] - RING, E[f][0])))
    F.append({"id": "RING", "y": LAYERS[2], "rects": ring, "clear": RING - 4.0, "lap": 0,
              "use": "THE MARKET RING: awning stalls, the market arcade, florists, the cinema"})
    for s in STRIPS:
        rects = [s["level_rect"]]
        if s["k"] == 16:
            rects.append(rr((SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], SUMMIT_BAY["z_back"], s["r"][0])))
        if s["k"] == 20:
            rects.append(rr(SUMMIT_RECT))
        for h in HALLS:
            if h["next_strip"] == s["id"]:
                rects.append(h["bridge"]["rect"])
        use = LAP_PROG[s["lap"]]["use"] if s["k"] < 20 else "THE GUILD PRECINCT: fan-palm lawn, two basins, " \
            "the guild hall, the observatory bar, two speeder berths, THE LOOKOUT"
        F.append({"id": s["id"], "y": s["y"], "rects": rects, "use": use, "face": s["face"], "lap": s["lap"],
                  "depth": D, "clear": WALK_W if s["k"] < 20 else 30.0})
    for h in HALLS:
        F.append({"id": "HALL_" + h["id"], "y": h["y0"], "rects": [h["front_rect"], h["lift_court"]["rect"]],
                  "depth": h["depth"], "clear": 10.0, "lap": None,
                  "use": "palm hall %s: palm beds, a basin, cafe and kiosk, the palm well; the lift court beside "
                         "the %s fin (a door through the fin)" % (h["id"], h["lift_court"]["side"])})
    hz = HALT["z_platform"]
    if not RAILWAY:                    # round 5: without the railway the galleries end inside the glass
        hz = (hz[0], r2(HALLS[0]["z_front"] - 0.5))
    hr = [(-12.0, -PLAT_EDGE, hz[0], hz[1]), (PLAT_EDGE, 12.0, hz[0], hz[1]), HALT["gallery_east"]]
    if HALT["concourse"] > 0:
        hr.append((-12.0, 12.0, HALT["z_back"], HALT["z_buffers"]))
    F.append({"id": "HALT", "y": PLAT_Y, "rects": hr, "depth": 9.8, "clear": 7.0, "lap": None,
              "use": "THE GARDENS HALT in hall A (with the railway; without it two raised palm galleries): two side "
                     "platforms (galleries among the palm crowns), the "
                     "east gallery to the halt stair%s" % (", the cross concourse at the buffers"
                                                         if HALT["concourse"] > 0 else "")})
    F.append({"id": "SW_GAL_L2", "y": 80.0, "rects": [rr((_WX1, _WX1 + TW_GAL, _WZ - 12, _WZ + 12))], "clear": 7.0,
              "use": "west tower gallery at L2", "lap": None})
    F.append({"id": "SW_GAL_L5", "y": r2(LV[M_S8]), "rects": [rr((_WX1, _WX1 + TW_GAL, _WZ - 12, _WZ + 12))], "clear": 7.0,
              "use": "west tower gallery at 262 (the Tower Bridge's head)", "lap": None})
    F.append({"id": "E_GAL_L2", "y": 80.0, "rects": [rr((_ET0 - TW_GAL, _ET0, 8.0, 32.0))], "clear": 7.0,
              "use": "east tower gallery at L2", "lap": None})
    F.append({"id": "E_GAL_TOP", "y": r2(LV[M_E11]), "rects": [rr((_ET0 - TW_GAL, _ET0, 8.0, 32.0))], "clear": 7.0,
              "use": "east tower gallery (the High Bridge's head)", "lap": None})
    F.append({"id": "LOOKOUT", "y": 568.0, "rects": [LOOKOUT["rect"]], "clear": 8.0, "lap": None,
              "use": "THE LOOKOUT: balcony over the summit lift bay, the summit lift's top stop"})
    for b in BERTHS:
        if b["floor"] == "S9":
            F.append({"id": b["id"], "y": b["y"], "rects": [b["rect"]], "clear": 14.0, "lap": None,
                      "use": "speeder berth (jetty)"})
    return F


FLOORS = _gen_floors()
FLOOR_BY_ID = {f["id"]: f for f in FLOORS}


def _band_stairs():
    """the stair bands: one stair entry per band stack and stop-to-stop section (ring, streets, link ends)"""
    out = []
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        lo, hi = b["foot"]["level"], b["head"]["level"]
        stops = [(b["foot"]["at"], lo)] + [(sid, m_street(int(sid[1:]))) for sid in b["stops"]
                                           if lo < m_street(int(sid[1:])) < hi]
        if not stops or stops[-1][1] != hi:
            stops.append((b["head"]["at"], hi))
        for (fa, ma), (fb_, mb) in zip(stops[:-1], stops[1:]):
            ivs = [iv for iv in b["layout"]["intervals"] if ma <= iv["m"] < mb]
            nfl = sum(iv["flights"] for iv in ivs)
            rmax = max(iv["riser"] for iv in ivs)
            path = sum(iv["flights"] * math.hypot(iv["run"], iv["riser"] * iv["risers_per_flight"]) +
                       2 * iv["lane_length"] - iv["flights"] * iv["run"] + _bw(b) for iv in ivs)
            x, z = to_xz(f, c, E[f][ma])
            great = b["kind"] == "great stair"
            sid_ = ("GREAT_STAIR_%s" % fb_) if great else ("BAND_%s_%s" % (b["id"][5:], fb_))
            out.append({"id": sid_, "kind": "band", "face": f, "a": c,
                        "from": fa, "to": fb_, "where": (r2(x), r2(z)), "width": _bw(b), "band": b["id"],
                        "rise": r2(LV[mb] - LV[ma]), "flights": nfl, "slope_deg": STAIR_DEG,
                        "riser_max": round(rmax, 4), "landing": BAND_MID, "length": r2(_bw(b)),
                        "risers_per_flight": max(iv["risers_per_flight"] for iv in ivs),
                        "path": round(path, 1), "lane": GREAT_W_OUT if great else BAND_LANE,
                        **({"great": True, "lane_in": GREAT_W_IN, "lane_out": GREAT_W_OUT, "spine": GREAT_SPINE}
                           if great else {}),
                        "note": ("THE GREAT STAIR: a 12 m centre lane climbing in, a cross landing, two 6 m side "
                                 "lanes climbing out, %d flights on the walker's path at %.0f degrees, out to the face "
                                 "on each of the %d ledges it passes" if great else
                                 "a stack of stair halls behind the riser: two 5 m lanes either side of a 2 m spine, "
                                 "%d flights at %.0f degrees, out to the face on each of the %d ledges it passes")
                                % (nfl, STAIR_DEG, mb - ma - 1)})
    return out


def _gen_stairs():
    S = []
    for s in STRIPS:
        st = s["stair"]
        fl = s["flight"]
        frm = "RING" if s["k"] == 0 else STRIPS[s["k"] - 1]["id"]
        S.append({"id": "CORNER_%d" % s["k"], "kind": "corner", "name": fl["name"], "from": frm, "to": s["id"],
                  "where": rr(rect_af(s["face"], fl["a0"], fl["a1"], s["r"][0], s["r"][0] + STAIR_W)),
                  "width": STAIR_W, "numeral": s["k"], **st})
    for h in HALLS:
        S.append({"id": "WELL_" + h["id"], "kind": "palm well", "name": "palm-well stair, hall %s" % h["id"],
                  "from": "HALL_" + h["id"], "to": h["well"]["exit"]["to"], "where": h["well_rect"], "width": WELL_LANE,
                  **h["well_stair"]})
    S.append({"id": "HALT_STAIR", "kind": "halt",
              "name": "the halt stair: a broad switchback of two 6 m lanes along hall A's east side wall",
              "from": "HALT", "to": "HALL_A", "where": HALT["stair_rect"], "width": 6.0,
              "side_walls": "solid", **HALT["stair"]})
    S.append({"id": "GUILD_STEPS", "kind": "steps", "name": "the guild hall's front steps (eighteen risers, across the podium's whole front)",
              "from": "SUMMIT_S", "to": "SUMMIT_S", "where": TEMPLE["steps"]["rect"],
              "width": r2(2 * TEMPLE_HW + 5.0), "side_walls": "none (steps across the podium's whole front)",
              **flight_block(GUILD_SILL - 568.0)})
    S.extend(_band_stairs())
    # residents' stairs: one enclosed core per face per lap (street k -> k + 4), as in the old C
    for k in range(16):
        s = STRIPS[k]
        fb = flight_block(Y(k + 4) - Y(k), CORE_DEG, 3.0)
        S.append({"id": "CORE_%d" % k, "kind": "core", "name": "residents' stair %s -> %s" % (s["id"], STRIPS[k + 4]["id"]),
                  "from": s["id"], "to": STRIPS[k + 4]["id"], "width": CORE_W,
                  "note": "enclosed switchback inside the mass, doors on both streets", **fb})
    return S


STAIRS = _gen_stairs()


def _gen_lifts():
    L = []

    def lift(id_, at, normal, stops, face_note):
        d = abs(stops[1][1] - stops[0][1])
        ramp = LIFT_RAMP_SHORT if d < 120 else LIFT_RAMP_LONG
        return {"id": id_, "at": (r2(at[0]), r2(at[1])), "normal": normal,
                "stops": [{"floor": f, "y": r2(y)} for f, y in stops], "slot": (3.4, 2.8), "cab": (2.6, 3.1, 2.3),
                "speed": LIFT_V, "ramp": ramp, "travel_s": round(d / LIFT_V + ramp, 1), "face": face_note}
    L.append(lift("LIFT_SW", (_WX1, _WZ), (1.0, 0.0), [("SW_GAL_L2", 80.0), ("SW_GAL_L5", LV[M_S8])],
                  "east face of the west tower, the bridge side (round 6)"))
    L.append(lift("LIFT_E", (_ET0, 20.0), (-1.0, 0.0), [("E_GAL_L2", 80.0), ("E_GAL_TOP", LV[M_E11])],
                  "west face of the east tower, the bridge side (round 6)"))
    L.append(lift("LIFT_HALT", HALT["lift_at"], (0.0, 1.0), [("HALL_A", LAYERS[4]), ("HALT", PLAT_Y)],
                  "back wall of hall A (vertical), beside the track, top door onto the east platform"))
    for h in HALLS:
        L.append(lift("LIFT_" + h["id"], h["lift_at"], h["lift_normal"],
                      [("HALL_" + h["id"], h["y0"]), (h["next_strip"], h["y1"])],
                      "back wall of hall %s's %s lift court (vertical), top stop onto the street bridge, head in "
                      "the riser" % (h["id"], h["lift_court"]["side"])))
    L.append(lift("LIFT_SUMMIT", (SUMMIT_LIFT_X, SUMMIT_BAY["z_back"]), (0.0, 1.0), [("S16", LAYERS[7]), ("LOOKOUT", 568.0)],
                  "back wall of the summit lift bay (vertical), head under the observatory bar"))
    return L


LIFTS = _gen_lifts()


SIGN_M = None                          # (old name) the sign is no longer on a riser: it stands on the guild hall
SIGN_W_RATIO = 0.7                     # condensed deco capitals: advance per letter = 0.7 x letter height
_SIGN_AVAIL = 2 * (TEMPLE_HW - TEMPLE_BATTER) - 2.0
SIGN_GAP = 0.5
# round 6 (minor 6): THE stands above GARDENS where that stays under the 645 cap, else beside it on the same
# baseline (to its left, half as tall), so GARDENS keeps 16 m letters on mid and broad with the roof at 625
_H_STACK = min(16.0, _SIGN_AVAIL / (SIGN_W_RATIO * len("GARDENS")))
SIGN_STACKED = TEMPLE_Y1 + SIGN_GAP + _H_STACK + SIGN_GAP + 0.5 * _H_STACK <= 645.0 + 1e-6
if SIGN_STACKED:
    SIGN_H = r2(_H_STACK)                                                                   # GARDENS
else:
    SIGN_H = r2(min(16.0, _SIGN_AVAIL / (SIGN_W_RATIO * (len("GARDENS") + 0.5 + 0.5 * 3))))
SIGN_THE_H = r2(0.5 * SIGN_H)
SIGN_Y = (r2(TEMPLE_Y1 + SIGN_GAP), r2(TEMPLE_Y1 + SIGN_GAP + SIGN_H))                 # GARDENS
SIGN_LEN = r2(SIGN_W_RATIO * SIGN_H * len("GARDENS"))
SIGN_THE_LEN = r2(SIGN_W_RATIO * SIGN_THE_H * 3)
if SIGN_STACKED:
    SIGN_X = (r2(-SIGN_LEN / 2.0), r2(SIGN_LEN / 2.0))
    SIGN_THE_Y = (r2(SIGN_Y[1] + SIGN_GAP), r2(SIGN_Y[1] + SIGN_GAP + SIGN_THE_H))        # THE, above it
    SIGN_THE_X = (r2(-SIGN_THE_LEN / 2.0), r2(SIGN_THE_LEN / 2.0))
else:
    _sg_gap = 0.5 * SIGN_W_RATIO * SIGN_H
    _sg_x0 = -(SIGN_THE_LEN + _sg_gap + SIGN_LEN) / 2.0
    SIGN_THE_X = (r2(_sg_x0), r2(_sg_x0 + SIGN_THE_LEN))                                     # THE, to the left
    SIGN_X = (r2(_sg_x0 + SIGN_THE_LEN + _sg_gap), r2(_sg_x0 + SIGN_THE_LEN + _sg_gap + SIGN_LEN))
    SIGN_THE_Y = SIGN_Y[0], r2(SIGN_Y[0] + SIGN_THE_H)                                      # same baseline
SIGN_Z = r2(TEMPLE_FRONT - TEMPLE_BATTER - 1.0)   # the letters' plane: 1 m behind the roof's south edge


def _letters(text, x0, h):
    adv = SIGN_W_RATIO * h
    return [{"ch": ch, "x": (r2(x0 + i * adv + 0.08 * h), r2(x0 + (i + 1) * adv - 0.08 * h))}
            for i, ch in enumerate(text)]


def _gen_signs():
    S = [{"text": "THE GARDENS", "where": "free-standing lit letters on the guild hall's roof edge, on the axis: "
                                          "GARDENS %.1f m tall, THE %.1f m tall %s; on a thin dark frame "
                                          "%.0f m behind the south face; real letterforms (strokes), not blocks"
                                          % (SIGN_H, SIGN_THE_H, "above it" if SIGN_STACKED else "beside it", 1.0),
          "mount": "roof", "p": (SIGN_X[0], SIGN_Y[0], SIGN_Z), "x": SIGN_X, "y": SIGN_Y, "z": SIGN_Z,
          "length": SIGN_LEN, "m": None, "letter_h": SIGN_H, "top_y": max(SIGN_THE_Y[1], SIGN_Y[1]),
          "arrangement": "THE above GARDENS" if SIGN_STACKED else "THE beside GARDENS, on its left, same baseline",
          "lines": [{"text": "THE", "x": SIGN_THE_X, "y": SIGN_THE_Y, "letter_h": SIGN_THE_H,
                     "letters": _letters("THE", SIGN_THE_X[0], SIGN_THE_H)},
                    {"text": "GARDENS", "x": SIGN_X, "y": SIGN_Y, "letter_h": SIGN_H,
                     "letters": _letters("GARDENS", SIGN_X[0], SIGN_H)}],
          "lit": "warm lit letters, a soft halo on the roof edge and the red sky behind"},
         {"text": "MARKET", "where": "plinth-top riser above the ring's south side", "p": (-60.0, 84.0, r2(foot_dist("S", 0))),
          "letter_h": 6.0, "lit": "warm"},
         {"text": "GARDENS HALT", "railway": True,
          "where": "the concrete head of the portal in hall A's glass, over the train (only with the railway; the "
                   "name NORTH HILL belongs to the city session's terminus)",
          "p": (0.0, r2(PORTAL["y"][1] + 0.6), r2(HALLS[0]["z_front"] + 0.3)), "letter_h": 2.4, "lit": "warm"}]
    for s in STRIPS:
        x, z = to_xz(s["face"], s["flight"]["a0"] + 4.0, s["r"][0] + 0.1)
        S.append({"text": str(s["k"]), "where": "numeral at the foot of corner %d" % s["k"],
                  "p": (r2(x), r2(s["flight"]["y0"] + 3.0), r2(z)), "letter_h": 5.0, "lit": "painted, uplit"})
    return S


SIGNS = _gen_signs()

# ---------------------------------------------------------------------------------------------
# THE RAILWAY (round 5): one switch, default OFF (the owner never asked for a railway; another session proposed
# it). Every piece that exists only with the railway is listed in RAILWAY_PIECES (MODEL["railway"]); with it off,
# hall A has its whole half-round glass front with its doors at street level, and inside the platform level stays
# as two raised palm galleries on their own columns. FOOTBRIDGE_L4 is NOT a railway piece: it stands on its own
# masonry piers in both states. THE VIADUCT is masonry with arches, as in the owner's reference: broad piers,
# segmental arches over the footbridge stretch (springing 250, so 6 m clear over the footway at 244), round arches
# in the city canyon, solid spandrels under a parapet; over the footbridge each pier is a frame of two broad legs
# outside the footbridge (x +-9.5..12.5) and a head block across it, so no pier stands in the footway or a street.
# ---------------------------------------------------------------------------------------------
PIER_LEGS = ((-12.5, -9.5), (9.5, 12.5))     # the frame legs, outside the footbridge (x -9..9); was twin 2 m legs
PIER_DEPTH = 6.0                              # broad masonry piers (was 3 m)
CANYON_PIER_X = (-4.0, 4.0)                   # piers in the city canyon and inside hall A (the canyon is narrow)
VIADUCT_SPAN = 40.0                           # pier centre to pier centre at most
VIADUCT_SPRING = 250.0                        # springing of the arches over the footbridge (6 m over the footway)
VIADUCT_CROWN = r2(DECK_TOP - 3.0 - 1.5)      # 257.9: every arch's crown, 1.5 m of spandrel under the deck slab
VIADUCT_PARAPET = r2(DECK_TOP + 1.1)
FRAME_HEAD_Y = VIADUCT_SPRING                 # the frame's head block over the footway: 250 .. 259.4
FOOT_SPRING_DROP = 6.0                        # the footbridge's own arches: crown at its beam's foot, 6 m rise
DOOR_CLEAR = 6.0                              # round 6: clear floor behind each of hall A's doors (no pier)
FB_END_RISE = 0.2                             # round 6: the deep end arch to the city rises a fifth of its span
FB_END_SPAN_MAX = 66.0                        # round 6: and spans at most this (plinth to city abutment)
VIADUCT_END_Z = max(1120.0, CITY_EDGE_Z + 90.0)   # the viaduct runs on south past local z 1100 (never ends in a picture)


def _pier_ground(x0, x1, z0, z1):
    ys = [surface_y(xx, zz) for xx in (x0 + 0.2, (x0 + x1) / 2.0, x1 - 0.2) for zz in (z0 + 0.2, (z0 + z1) / 2.0, z1 - 0.2)]
    ys = [v for v in ys if v is not None]
    return min(ys) if len(ys) == 9 else PLINTH_Y0 - 60.0


def _pier_bans():
    """z-intervals where no pier may stand under the footbridge: the street walks of the S face, the market ring,
    the plinth's edge and battered foot"""
    out = []
    for s_ in STRIPS[:20]:
        if s_["face"] == "S":
            out.append((s_["r"][0], s_["r"][1], s_["id"]))
    out.append((EZ - RING, EZ, "RING"))
    out.append((EZ - 1.0, EZ + FOOT + 2.0, "plinth edge"))
    return out


PIER_BANS = _pier_bans()


def _gen_viaduct():
    """the stations (pier lines) of the viaduct and the footbridge, the arches between them"""
    A = HALLS[0]
    zb, zf = A["z_back"], A["z_front"]
    z_se = E["S"][A["m0"]]                     # the L4 street's outer edge: the footbridge's abutment
    z_end = HALT["z_platform"][1] if HALT["out_front"] > 0 else zf
    hd = PIER_DEPTH / 2.0

    def allowed(z):
        return z - hd >= z_se + 0.5 and z + hd <= CITY_EDGE_Z - 0.5 and \
            all(z + hd <= lo or z - hd >= hi for lo, hi, _ in PIER_BANS)
    cand = [z_se + 0.5 * i for i in range(int((CITY_EDGE_Z - z_se) / 0.5) + 1)]
    cand = [z for z in cand if allowed(z)]
    stations = []
    first = min(cand, key=lambda z: abs(z - (z_end + hd - 1.0)))     # the platform ends rest on frame 1
    stations.append(first)
    while CITY_EDGE_Z - stations[-1] > VIADUCT_SPAN:
        nxt = [z for z in cand if stations[-1] + 8.0 <= z <= stations[-1] + VIADUCT_SPAN]
        if not nxt:
            break
        stations.append(max(nxt))
    piers = []
    # inside hall A: broad piers on the hall floor. Round 6 (check 4, defect 13): the last one keeps DOOR_CLEAR
    # of clear floor behind the glass (its front face DOOR_CLEAR behind z_front), so no pier stands behind a door
    z_in = zf - DOOR_CLEAR - 2.0
    n_in = int(math.ceil((z_in - zb) / VIADUCT_SPAN - 1e-9))
    for i in range(1, n_in + 1):
        z = zb + (z_in - zb) * i / n_in
        piers.append({"z": r2(z), "z_range": (r2(z - 2.0), r2(z + 2.0)), "legs": (CANYON_PIER_X,), "kind": "pier",
                      "y0": A["y0"], "y1": VIADUCT_SPRING, "crosshead": (-6.0, 6.0, VIADUCT_SPRING, r2(DECK_TOP - 3.0)),
                      "where": "inside hall A, on the hall floor"})
    for z in stations:
        y0 = min(_pier_ground(PIER_LEGS[0][0], PIER_LEGS[0][1], z - hd, z + hd),
                 _pier_ground(PIER_LEGS[1][0], PIER_LEGS[1][1], z - hd, z + hd))
        piers.append({"z": r2(z), "z_range": (r2(z - hd), r2(z + hd)), "legs": PIER_LEGS, "kind": "frame",
                      "y0": r2(y0), "y1": FRAME_HEAD_Y,
                      "crosshead": (PIER_LEGS[0][0], PIER_LEGS[1][1], FRAME_HEAD_Y, r2(DECK_TOP - 3.0)),
                      "where": "a frame over the footbridge: two broad legs outside it, a head block across it"})
    # the city canyon: broad piers every VIADUCT_SPAN, round arches
    z = max(stations[-1] + VIADUCT_SPAN, CITY_EDGE_Z + hd + 4.0)
    while z < VIADUCT_END_Z:
        sp = VIADUCT_SPAN - PIER_DEPTH
        piers.append({"z": r2(z), "z_range": (r2(z - hd), r2(z + hd)), "legs": (CANYON_PIER_X,), "kind": "pier",
                      "y0": PLINTH_Y0 - 60.0, "y1": r2(VIADUCT_CROWN - sp / 2.0),
                      "crosshead": (-6.0, 6.0, r2(VIADUCT_CROWN - sp / 2.0), r2(DECK_TOP - 3.0)),
                      "where": "in the city canyon"})
        z += VIADUCT_SPAN
    piers.sort(key=lambda p: p["z"])
    # spans between neighbouring supports (face to face); the one over the L4 street through the portal is a plain
    # girder (the arch would cross the glass under the portal), the others arches
    arches = []
    for a, b in zip(piers[:-1], piers[1:]):
        z0, z1 = a["z_range"][1], b["z_range"][0]
        sp = z1 - z0
        if a["z"] < zf < b["z"]:
            arches.append({"z": (r2(z0), r2(z1)), "span": r2(sp), "kind": "girder", "x": (-6.0, 6.0),
                           "y": (r2(DECK_TOP - 3.0 - 1.5), r2(DECK_TOP - 3.0)),
                           "note": "a plain deck span over the L4 street and through the portal: a band across "
                                   "the street, no pier on it"})
            continue
        if b["kind"] == "pier" and b["where"] == "in the city canyon" and z0 >= CITY_EDGE_Z - 1e-6:
            spring = r2(VIADUCT_CROWN - sp / 2.0)
            kind = "round"
        else:
            spring = VIADUCT_SPRING
            kind = "segmental"
        arches.append({"z": (r2(z0), r2(z1)), "span": r2(sp), "kind": kind, "x": (-6.0, 6.0), "spring_y": spring,
                       "crown_y": VIADUCT_CROWN, "spandrel_to": r2(DECK_TOP - 3.0), "parapet_y": VIADUCT_PARAPET})
    # the footbridge's own piers (both states): under the footbridge at every frame station clear of its abutment
    fb_piers = []
    for z in stations:
        if z - z_se < 10.0:
            continue
        x0_, x1_ = -7.0, 7.0
        if _pier_ground(x0_, x1_, z - 2.0, z + 2.0) < PLINTH_Y0 - 1.0:
            continue                 # round 6 (check 4, defect 11): no pier where the model has no ground under it
        fb_piers.append({"id": "FB_PIER_%d" % (len(fb_piers) + 1), "z": r2(z), "z_range": (r2(z - 2.0), r2(z + 2.0)),
                         "x": (x0_, x1_), "y0": r2(_pier_ground(x0_, x1_, z - 2.0, z + 2.0)),
                         "y1": r2(LAYERS[4] - 3.0 - FOOT_SPRING_DROP),
                         "note": "a masonry pier of the footbridge, its own in both states (with the railway the "
                                 "viaduct's frame stands either side of it)"})
    sup = [(z_se, "S4")] + [(p["z"], p["id"]) for p in fb_piers] + [(CITY_EDGE_Z, "CITY_E1F1")]
    fb_arches = []
    for (za, ia), (zb_, ib) in zip(sup[:-1], sup[1:]):
        z0 = za + (2.0 if ia.startswith("FB") else 0.0)
        z1 = zb_ - (2.0 if ib.startswith("FB") else 0.0)
        sp = z1 - z0
        drop = FOOT_SPRING_DROP if sp <= VIADUCT_SPAN + 1e-6 else r2(max(FOOT_SPRING_DROP, FB_END_RISE * sp))
        fb_arches.append({"z": (r2(z0), r2(z1)), "span": r2(sp), "kind": "segmental", "x": (-9.0, 9.0),
                          "spring_y": r2(LAYERS[4] - 3.0 - drop), "crown_y": r2(LAYERS[4] - 3.0),
                          "from": ia, "to": ib,
                          **({"note": "round 6: one deep segmental arch from the last pier on the plinth across the "
                                      "gap in front of the plinth's foot to the city abutment (no pier stands in the "
                                      "gap: the model has no ground there)"} if sp > VIADUCT_SPAN + 1e-6 else {})})
    return {"stations": [r2(z) for z in stations], "piers": piers, "arches": arches, "fb_piers": fb_piers,
            "fb_arches": fb_arches, "z_end": r2(z_end), "z_street": r2(z_se)}


_VIA = _gen_viaduct()
PIERS = _VIA["piers"]
FOOTBRIDGE_PIERS = _VIA["fb_piers"]
for _b in BRIDGES:
    if _b["id"] == "FOOTBRIDGE_L4":
        _b["piers"] = [q["id"] for q in FOOTBRIDGE_PIERS]
        _b["arches"] = _VIA["fb_arches"]
        _b["railway"] = False
        _b["use"] = ("the Gardens' L4 footbridge on its own masonry piers (FOOTBRIDGE_PIERS), in both states; with the "
                     "railway the viaduct passes 15 m above it on frames that straddle it; from the grid's north "
                     "edge (d 465) to the L4 street")
VIADUCT = {"deck": {"x": (-6.0, 6.0), "y": (r2(DECK_TOP - 3.0), DECK_TOP), "parapet_y": VIADUCT_PARAPET,
                    "z": (HALT["z_buffers"], r2(VIADUCT_END_Z))},
           "piers": PIERS, "arches": _VIA["arches"], "stations": _VIA["stations"], "pier_depth": PIER_DEPTH,
           "span_max": VIADUCT_SPAN, "springing": VIADUCT_SPRING, "crown": VIADUCT_CROWN,
           "note": "masonry: broad piers, segmental arches over the footbridge stretch, round arches in the city "
                   "canyon, solid spandrels under a parapet; frames (two legs and a head) straddle the footbridge"}
RAIL = {"line": "high line (proposal, not decided): comes straight north up the E|F canyon and ends here",
        "track_x": TRACK_X, "deck_top": DECK_TOP, "platform_y": PLAT_Y,
        "polyline": [(TRACK_X, DECK_TOP, r2(VIADUCT_END_Z)), (TRACK_X, DECK_TOP, r2(HALT["z_buffers"]))],
        "piers_every": VIADUCT_SPAN, "deck_w": 12.0, "piers": PIERS, "deck_y": (r2(DECK_TOP - 3.0), DECK_TOP),
        "end_z": r2(VIADUCT_END_Z), "on": RAILWAY, "default": RAILWAY_DEFAULT, "viaduct": VIADUCT,
        "note": "level at 262.4 all the way; crosses d 465..495 on the masonry viaduct, then the lower slope and the "
                "L4 street, and enters hall A through the portal in its glass; the L4 footbridge stands below it on "
                "its own piers. Only with the railway (MODEL['railway'])"}

# hall A's platform galleries: their own columns (both states), clear of the deck (x -6..6) and the track
_hA = HALLS[0]
_gz0 = HALT["z_back"] if HALT["concourse"] > 0 else HALT["z_buffers"]
_gz1 = r2(_hA["z_front"] - 0.5)
GALLERY_COLUMNS = []
_ng = int(math.ceil((_gz1 - _gz0) / 12.0 - 1e-9))
_gz0c = r2(HALT["z_back"] + 6.5)          # the first row clears the halt lift's landing (5.5 m)
_ng = int(math.ceil((_gz1 - 1.5 - _gz0c) / 12.0 - 1e-9))
for _i in range(_ng + 1):
    _z = _gz0c + (_gz1 - 1.5 - _gz0c) * _i / max(1, _ng)
    for _xa, _xb in ((-12.0, -11.2), (-7.2, -6.4), (6.4, 7.2), (11.2, 12.0)):
        GALLERY_COLUMNS.append({"id": "GAL_COL_%d" % (len(GALLERY_COLUMNS) + 1), "rect": rr((_xa, _xb, _z - 0.4, _z + 0.4)),
                                "y0": _hA["y0"], "y1": r2(PLAT_Y - 1.2)})
for _xa, _xb in ((12.0, 12.8), (29.2, 30.0)):
    _ge = HALT["gallery_east"]
    GALLERY_COLUMNS.append({"id": "GAL_COL_%d" % (len(GALLERY_COLUMNS) + 1), "rect": rr((_xa, _xb, _ge[3] - 0.8, _ge[3])),
                            "y0": _hA["y0"], "y1": r2(PLAT_Y - 1.2)})
HALT["galleries_off"] = {"platforms": [(-12.0, -PLAT_EDGE), (PLAT_EDGE, 12.0)], "z": (r2(HALT["z_buffers"]), _gz1),
                         "columns": [c["id"] for c in GALLERY_COLUMNS],
                         "note": "without the railway: the two platform galleries end 0.5 m inside the glass and stand "
                                 "on their own columns (GALLERY_COLUMNS), as do the cross and east galleries"}

_zf_A = _hA["z_front"]
RAILWAY_PIECES = [
    {"id": "VIADUCT_DECK", "kind": "viaduct", "what": "the rail deck x -6..6, 259.4..262.4, from the buffers to the "
                                                       "city, with its parapets to %.1f" % VIADUCT_PARAPET,
     "path": "rail.viaduct.deck"},
    {"id": "VIADUCT_PIERS", "kind": "viaduct", "what": "%d piers and frames (inside hall A, over the footbridge, in the "
                                                        "canyon)" % len(PIERS), "path": "rail.piers"},
    {"id": "VIADUCT_ARCHES", "kind": "viaduct", "what": "%d arches and the girder over the L4 street"
                                                         % len(VIADUCT["arches"]), "path": "rail.viaduct.arches"},
    {"id": "PORTAL", "kind": "portal", "what": "the opening in hall A's glass (x %.0f..%.0f, y %.1f..%.1f) and its "
                                               "concrete frame" % (PORTAL["x"][0], PORTAL["x"][1], PORTAL["y"][0],
                                                                    PORTAL["y"][1]), "path": "halt.portal"},
    {"id": "PLATFORMS_OUT", "kind": "platform", "what": "the platform parts outside hall A's glass (z %.1f..%.1f)"
                                                        % (_zf_A, HALT["z_platform"][1]),
     "rects": [rr((xa, xb, _zf_A, HALT["z_platform"][1])) for xa, xb in HALT["platforms"]]},
    {"id": "PLATFORM_EDGES", "kind": "platform", "what": "the platform edges and copings along the track"},
    {"id": "TRACK", "kind": "track", "what": "the track on the deck, x 0"},
    {"id": "BUFFERS", "kind": "track", "what": "the buffers at z %.1f" % HALT["z_buffers"]},
    {"id": "TRAIN", "kind": "train", "what": "the streamliner, %.0f m" % TRAIN_L, "path": "halt.train"},
    {"id": "SIGN_HALT", "kind": "sign", "what": "the halt's name on the portal head", "path": "signs[2]"},
]
SOLIDS.extend({"id": c["id"], "rect": c["rect"], "y0": c["y0"], "y1": c["y1"]} for c in GALLERY_COLUMNS)
SOLIDS.extend({"id": q["id"], "rect": (q["x"][0], q["x"][1], q["z_range"][0], q["z_range"][1]), "y0": q["y0"],
               "y1": q["y1"]} for q in FOOTBRIDGE_PIERS)
RAILWAY_STAYS = ["FOOTBRIDGE_L4 and its piers (FOOTBRIDGE_PIERS)",
                 "the halt floor HALT at 263.5: the two platform galleries inside the glass, the cross gallery, the "
                 "east gallery, on GALLERY_COLUMNS", "the halt stair (HALT_STAIR)", "the halt lift (LIFT_HALT)",
                 "hall A, its doors and the palm well"]

LANDMARKS = [
    {"key": "A", "name": "THE GLASS CASCADE", "p": (sum(HALLS[1]["x"]) / 2.0, HALLS[1]["y0"], HALLS[1]["z_front"]),
     "note": "three arched glass palm halls stacked on the canyon axis, one above the other, L4, L5 and L6, "
             "with bands of garden ledges between them"},
    {"key": "B", "name": "THE PALM WELL", "p": ((HALLS[1]["well_rect"][0] + HALLS[1]["well_rect"][1]) / 2.0,
                                                HALLS[1]["y0"], HALLS[1]["z_back"] + 12.0),
     "note": "hall B's square spiral stair round a well of palms"},
    {"key": "C", "name": "THE GARDENS HALT (only with the railway)", "p": (0.0, PLAT_Y, HALLS[0]["z_front"]),
     "note": "the terminus inside hall A: the train runs in over the L4 street through the portal in the glass"},
    {"key": "D", "name": "CORNER 5", "p": _P3("W", STRIPS[5]["flight"]["a0"] + 20.0, STRIPS[5]["r"][0] + 8.0, STRIPS[5]["y"] - 9.0),
     "note": "the signature corner block at the SW, lap 2"},
    {"key": "E", "name": "THE TOWER BRIDGE", "p": ((_WX1 - _s8_edge) / 2.0, LV[M_S8], _WZ),
     "note": "deep-beam band at 262 from the west lift tower over the lower slope"},
    {"key": "F", "name": "THE MARKET RING", "p": (-60.0, 80.0, EZ - RING / 2.0), "note": "the plinth top at L2"},
    {"key": "G", "name": "THE WEST JETTIES", "p": (r2(-E["W"][m_street(9)] - 7.0), Y(9), 0.0),
     "note": "four speeder berths off lap 3's west street"},
    {"key": "I", "name": "THE GUILD PRECINCT", "p": (0.0, 568.0, TEMPLE_FRONT + 6.0),
     "note": "the guild hall's lit door under the bronze shell, the clock, fan palms"},
    {"key": "J", "name": "THE LOOKOUT", "p": ((LOOKOUT["rect"][0] + LOOKOUT["rect"][1]) / 2, 568.0, ZS),
     "note": "balcony over the lift bay; the summit lift arrives here"},
]


HERO_WORLD = (-325.0, 420.0, 34.5, 30.0, 240.0, 900.0)   # world x, y, d, yaw, v0, f
FRONT_WORLD = (50.0, 285.0, -108.0, 4.5, 470.0, 1000.0)  # world x, y, d, yaw, v0, f (B's camera)
PLACE_DYAW = (24.6, -23.2)  # yaw offsets of the two close views from aiming at hall A's portal (checked on mid)
PLACE_V0 = (540.0, 540.0)


def _cameras():
    """hero: south-south-west, 30 degrees off the axis, eye at y 450 (between L6 and L7), about 900 m from
    the plinth centre; the same position for every preset (so their sizes compare)."""
    hw = HERO_WORLD
    hero = {"pos": (r2(hw[0] - SITE_WORLD[0]), hw[1], r2(SITE_WORLD[1] - hw[2])), "yaw_deg": hw[3], "f": hw[5],
            "v0": hw[4], "world": {"x": hw[0], "y": hw[1], "d": hw[2]},
            "note": "one WORLD position for every preset (a city roof SSW, 30 degrees off the axis, 860-950 m from "
                    "the plinth centre, eye between L6 and L7); f 900 so the broad preset's foot stays in frame"}
    place = {"pos": (70.0, 335.0, 440.0), "yaw_deg": -12.0, "f": 1000.0, "v0": 330.0,
             "near": (60.0, 200.0, 170.0),
             "note": "a speeder hover (or a city balcony) at y 335, 90 m above the L4 street and 210 m south of it, looking "
                     "north-north-west: the lap-3 corner flight block climbing west at the "
                     "right half with the stepped garden ledges rising above it, the L4 shop street running west, "
                     "hall A's arched glass beyond the halt, the halt deck and train below the eye at the left, "
                     "the city haze beyond. Local coordinates (the same for every preset; check the framing for "
                     "compact and broad, the hall moves with the face)"}
    fw = FRONT_WORLD
    front = {"pos": (r2(fw[0] - SITE_WORLD[0]), fw[1], r2(SITE_WORLD[1] - fw[2])), "yaw_deg": fw[3], "f": fw[5],
             "v0": fw[4], "u0": 836.0, "frame": (1672, 941), "world": {"x": fw[0], "y": fw[1], "d": fw[2]},
             "note": "B's camera: a city roof about 600 m south of the foot, eye 285 (between L4 and L5), almost "
                     "head-on to the city face, turned 4.5 degrees east toward the axis; one WORLD position for "
                     "every preset (so their sizes compare); the foot at L2 is a calm line behind the roof "
                     "terrace, the crown free against the sky"}
    # close views at the reference's distance (40-80 m from the nearest promenade, eye 12-25 m over L4)
    zf = HALLS[0]["z_front"]
    tgt = (0.0, 268.0, zf)
    s4 = STRIPS[4]
    z_e = E["S"][s4["m"]]
    x_foot = -s4["flight"]["a0"]

    def aim(p, t, dyaw):
        return r2(math.degrees(math.atan2(t[0] - p[0], -(t[2] - p[2]))) + dyaw)
    p1 = (r2(x_foot + 30.0), 264.0, r2(z_e + 75.0))
    place = {"pos": p1, "yaw_deg": aim(p1, tgt, PLACE_DYAW[0]), "f": 1000.0, "v0": PLACE_V0[0],
             "near": (r2(p1[0] - 80.0), r2(z_e - 40.0), 200.0),
             "note": "candidate 1: from the south-east, eye 20 m over the L4 street and 75 m out from its "
                     "edge, looking north-west: the lap-2 corner flight (corner 4) climbing from the lower right "
                     "with its head on the L4 promenade, the shop arcade and palms along the promenade, hall A's "
                     "arched front beyond with the viaduct and train entering its portal at the left, the garden "
                     "ledges stepping up above"}
    xw = -E["W"][s4["m"]]
    p2 = (r2(xw - 45.0), 262.0, r2(z_e + 75.0))
    place_alt = {"pos": p2, "yaw_deg": aim(p2, tgt, PLACE_DYAW[1]), "f": 1000.0, "v0": PLACE_V0[1],
                 "near": (r2(xw + 60.0), r2(z_e - 40.0), 200.0),
                 "note": "candidate 2: off the south-west corner at lap 2, 45 m west of the west face and 75 m south of the "
                         "L4 street's edge, eye 18 m over the L4 street, looking "
                         "north-east along the L4 promenade toward hall A; the west face's lap-2 corner flight "
                         "(corner 5) climbs away at the left"}
    return {"hero": hero, "front": front, "place": place, "place_alt": place_alt}


def _closed(rid):
    """round 6: a node a walker may not enter: a private ledge run that is not a public passage (a parapet closes
    it wherever it meets an open piece)"""
    L = _LEDGE_BY_ID.get(rid)
    return L is not None and not L["public"] and not L.get("passage")


PARAPET_T = 0.5             # round 6: a closing parapet's thickness (it stands just outside the private run's end)
_STRIP_BY_ID = {s_["id"]: s_ for s_ in STRIPS}


def _end_edge(node, a_end):
    """the thin plan segment (as a rect) across a run's end at a = a_end: a ledge across its depth, a street
    across its whole width"""
    L = _LEDGE_BY_ID.get(node)
    if L is not None:
        f, m = L["face"], L["m"]
        return rect_af(f, a_end, a_end, E[f][m] - L["depth"], E[f][m])
    st = _STRIP_BY_ID.get(node)
    if st is not None:
        return rect_af(st["face"], a_end, a_end, st["r"][0], st["r"][1])
    return None


def _band_parapets():
    """round 6 (check 4, defects 1 and 5): wherever the walk graph joins a closed private run to an open piece (a
    public run, a passage, a band landing, a street, across a corner square or a court bridge), a parapet closes
    the private run. Derived from the graph's own contacts, so no junction is left open. It stands OUTSIDE the
    private run's end: along one face a 0.5 m planted parapet across the run's depth in the gap (or on the end of
    the piece it meets); at a corner a planted block over the whole corner square between the two run ends."""
    out, seen = [], set()
    for i, (a, b, how) in enumerate(WALK_EDGES):
        en = WALK_ENDS.get(i)
        if not en:
            continue
        for P, X in ((a, b), (b, a)):
            if not _closed(P) or _closed(X) or en.get(P) is None:
                continue
            L = _LEDGE_BY_ID[P]
            aP = en[P]
            key = (P, round(aP, 2))
            if key in seen:
                continue
            seen.add(key)
            f, m = L["face"], L["m"]
            if how.startswith("corner junction") and en.get(X) is not None and _end_edge(X, en[X]) is not None:
                e1, e2 = _end_edge(P, aP), _end_edge(X, en[X])
                rc = rr((min(e1[0], e2[0]), max(e1[1], e2[1]), min(e1[2], e2[2]), max(e1[3], e2[3])))
                kind = "corner block"
            else:
                hi_end = abs(aP - L["a"][1]) < abs(aP - L["a"][0])
                a0 = aP if hi_end else aP - PARAPET_T
                rc = rr(rect_af(f, a0, a0 + PARAPET_T, E[f][m] - L["depth"], E[f][m]))
                kind = "end parapet"
            out.append({"at": X, "run": P, "y": L["y"], "a": r2(aP), "face": f, "h": RAIL_H, "how": how,
                        "kind": kind, "rect": rc,
                        "note": "a planted parapet with a locked gate: the private run stays closed"})
    return out


def _run_ends(f, m, a0, a1, d):
    return [(to_xz(f, a0 + 0.3, E[f][m] - d / 2.0), a0), (to_xz(f, a1 - 0.3, E[f][m] - d / 2.0), a1)]


def _level_path(p, q, y, n=24):
    """True if the straight plan line p -> q stays on a walkable surface at y (within 5 cm)"""
    for i in range(n + 1):
        t = i / n
        sy = surface_y(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)
        if sy is None or abs(sy - y) > 0.05:
            return False
    return True


def _walk_graph():
    """the walk graph on foot from the ring, lifts and railway off. Nodes: the ring, streets, the summit,
    the halls, the halt, the hall and tower galleries, the lookout, every ledge run, every band. Edges: the
    corner stairs, the hall doors, the halt stair, the wells, the guild steps, the bridges, the bands (to the
    ring, every street they stop at and their head door), and CONTACTS: along one face and level only the
    neighbouring pieces in a order (a ledge run or a band's tread landing) join, across a level gap of at most
    JOIN_MAX (rock floor or a court bridge), so no join jumps over another run; across a corner, the nearest
    ends of runs of two faces at one level (checked on surface_y). Round 6: returns (edges, ends), where
    ends[i] = {node: the a of the run end that edge i meets} for the contact edges."""
    edges, ends = [], {}

    def e(a, b, how, ea=None, eb=None):
        edges.append((a, b, how))
        if ea is not None or eb is not None:
            ends[len(edges) - 1] = {a: ea, b: eb}
    for st in STAIRS:
        if st["kind"] in ("corner", "halt", "steps"):
            e(st["from"], st["to"], st["id"])
    for h in HALLS:
        e("HALL_" + h["id"], h["strip"], "the hall's doors in its glass front")
        wid = "WELL_" + h["id"]
        e("HALL_" + h["id"], wid, "the well portal")
        e(wid, h["well"]["exit"]["to"], "the well's top (%s)" % h["well"]["exit"]["kind"])
        for g in h["galleries"]:
            e(wid, "GALLERY_%s_%.0f" % (h["id"], g["y"]), "the gallery passage into the well")
    for br in BRIDGES:
        if br["from"].startswith("CITY") or br["to"].startswith("CITY"):
            continue
        if not br.get("walk_from", True):
            continue                       # round 6: a bridge whose far end meets no walk (checked) is no edge
        e(br["from"], br["to"], br["id"])
    for bt in BERTHS:
        e(bt["floor"], bt["id"], "the jetty off its street")
    lc = ((LOOKOUT["rect"][0] + LOOKOUT["rect"][1]) / 2.0, (LOOKOUT["rect"][2] + LOOKOUT["rect"][3]) / 2.0)
    if surface_y(*lc) is not None and abs(surface_y(*lc) - LOOKOUT["y"]) < 0.05:
        e("SUMMIT_S", "LOOKOUT", "the lookout balcony, level with the summit")
    runs = [(L["id"], L["face"], L["m"], L["a"][0], L["a"][1], L["depth"]) for L in LEDGES]
    for s_ in STRIPS:
        runs.append((s_["id"], s_["face"], s_["m"], s_["a"][0], s_["a"][1], 4.0))
    by_m = {}
    for r_ in runs:
        by_m.setdefault(r_[2], []).append(r_)
    # bands: the ring, the streets they stop at, the head door
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        lo, hi = b["foot"]["level"], b["head"]["level"]
        if lo == 0:
            e(b["id"], "RING", "band foot on the ring")
        for sid in b["stops"]:
            e(b["id"], sid, "band landing on the street")
        for (rid, g, m, a0, a1, d) in by_m.get(hi, []):
            if g == f and a0 + 1.0 <= c <= a1 - 1.0:
                e(b["id"], rid, "band head door onto the level above")
    # same face, same level: neighbours in a order only
    for m in range(1, M_TOP):
        for f in FACES:
            if is_street(f, m):
                continue
            items = [(L["a"][0], L["a"][1], L["id"], L["depth"]) for L in LEDGES if L["face"] == f and L["m"] == m]
            for b in BAND_RUNS:
                if b["face"] == f and b["foot"]["level"] <= m <= b["head"]["level"]:
                    items.append((b["a"] - _bw(b) / 2.0, b["a"] + _bw(b) / 2.0, b["id"], None))
            items.sort()
            for A, B in zip(items, items[1:]):
                gap = B[0] - A[1]
                if gap > JOIN_MAX or gap < -1.0:
                    continue
                ds = [q[3] for q in (A, B) if q[3] is not None]
                if not ds:
                    continue
                r = E[f][m] - min(ds) / 2.0
                pa = A[1] - (0.3 if A[3] is not None else 1.0)
                pb = B[0] + (0.3 if B[3] is not None else 1.0)
                if _level_path(to_xz(f, pa, r), to_xz(f, pb, r), LV[m], n=max(4, int(abs(pb - pa) / 0.5))):
                    how = ("band landing level with the run" if (A[3] is None or B[3] is None)
                           else "level join along the face at L%d" % m)
                    e(A[2], B[2], how, A[1], B[0])
    # corner junctions and same-level joins between runs of two faces
    for m, rs in by_m.items():
        for i in range(len(rs)):
            for j in range(i + 1, len(rs)):
                A, B = rs[i], rs[j]
                if A[1] == B[1]:
                    continue
                best = None
                for pa, ea in _run_ends(A[1], m, A[3], A[4], A[5]):
                    for pb, eb in _run_ends(B[1], m, B[3], B[4], B[5]):
                        dd = math.hypot(pa[0] - pb[0], pa[1] - pb[1])
                        if best is None or dd < best[0]:
                            best = (dd, pa, pb, ea, eb)
                if best[0] <= 12.0:
                    mid = ((best[1][0] + best[2][0]) / 2.0, (best[1][1] + best[2][1]) / 2.0)
                    corner = (best[1][0], best[2][1]) if abs(best[1][0] - best[2][0]) > abs(best[1][1] - best[2][1]) \
                        else (best[2][0], best[1][1])
                    for cp in (corner, (best[2][0], best[1][1]), (best[1][0], best[2][1]), mid):
                        if _level_path(best[1], cp, LV[m]) and _level_path(cp, best[2], LV[m]):
                            e(A[0], B[0], "corner junction at L%d" % m, best[3], best[4])
                            break
    # round 6 (check 4 follow-up): a ledge whose side touches a street of another face at the same level (the
    # street runs past the ledge's end) is joined to it at the ledge end nearest the contact
    have = {(a_, b_) for (a_, b_, _) in edges} | {(b_, a_) for (a_, b_, _) in edges}
    for L in LEDGES:
        lr = rect_af(L["face"], L["a"][0], L["a"][1], E[L["face"]][L["m"]] - L["depth"], E[L["face"]][L["m"]])
        for st in STRIPS:
            if st["m"] != L["m"] or st["face"] == L["face"] or (L["id"], st["id"]) in have:
                continue
            c = _rect_contact(lr, _strip_rect(st))
            if c is None:
                continue
            ends_ = [(math.hypot(to_xz(L["face"], a_, 0.0)[0] - c[0], 0.0) if L["face"] in "SN"
                      else abs(to_xz(L["face"], a_, 0.0)[1] - c[1]), a_) for a_ in L["a"]]
            e(L["id"], st["id"], "side contact with the street at L%d" % L["m"], min(ends_)[1], None)
    return edges, ends


def _strip_rect(st):
    return rect_af(st["face"], st["a"][0], st["a"][1], st["r"][0], st["r"][1])


def _rect_contact(ra, rb, tol=0.1):
    """the centre of the contact of two plan rects that touch or overlap (within tol) along a stretch of more
    than 0.3 m; None if they do not"""
    x0, x1 = max(ra[0], rb[0]), min(ra[1], rb[1])
    z0, z1 = max(ra[2], rb[2]), min(ra[3], rb[3])
    if x0 > x1 + tol or z0 > z1 + tol:
        return None
    if max(x1 - x0, z1 - z0) < 0.3:
        return None
    return ((x0 + x1) / 2.0, (z0 + z1) / 2.0)


def _reach(edges, start="RING", closed=None):
    """every node reached on foot from start; a closed node (a private run behind its parapet) is never entered"""
    adj = {}
    for a, b, _ in edges:
        adj.setdefault(a, set()).add(b)
        adj.setdefault(b, set()).add(a)
    seen, todo = {start}, [start]
    while todo:
        n = todo.pop()
        for q in adj.get(n, ()):
            if q not in seen and not (closed is not None and closed(q)):
                seen.add(q)
                todo.append(q)
    return seen


JOIN_MAX = 20.0          # a run joins a neighbour on its own face and level across at most this much
_LEDGE_BY_ID = {L["id"]: L for L in LEDGES}
STUB_ONLY = "stub"


def _mark_passages():
    """round 6 (check 4, defect 1): a private stub whose only fault is its length (on a public level, wide
    enough) and whose two ends both meet an open piece (a public run, a passage, a band landing, a street) is
    walked through: a public passage, exempt from the 24 m rule. Repeated until nothing changes (a chain of
    stubs between two open pieces opens as a whole). Every other private run stays closed."""
    side = {}
    for i, (a, b, how) in enumerate(WALK_EDGES):
        en = WALK_ENDS.get(i)
        if not en:
            continue
        for P, X in ((a, b), (b, a)):
            L = _LEDGE_BY_ID.get(P)
            if L is None or en.get(P) is None:
                continue
            sd = "lo" if abs(en[P] - L["a"][0]) <= abs(en[P] - L["a"][1]) else "hi"
            side.setdefault(P, []).append((sd, X))
    changed = True
    while changed:
        changed = False
        for L in LEDGES:
            if L["public"] or L.get("passage") or L.get("closed_by") != [STUB_ONLY]:
                continue
            ok = {"lo": [], "hi": []}
            for sd, X in side.get(L["id"], []):
                if not _closed(X):
                    ok[sd].append(X)
            if ok["lo"] and ok["hi"]:
                L["passage"] = True
                L["access"] = "public passage between %s and %s (otherwise %s)" % (ok["lo"][0], ok["hi"][0],
                                                                                   L["access"])
                changed = True


def _court_bridges(reached):
    """a short bridge across a light or lift court's mouth where a public run would otherwise be cut off: the
    court is open below the ledge level; the bridge is a slab at the ledge level over the ledge's depth"""
    out = []
    for L in LEDGES:
        if not L["public"] or L["id"] in reached:
            continue
        f, m, d = L["face"], L["m"], L["depth"]
        r_mid = E[f][m] - d / 2.0
        for end, step in ((L["a"][0], -0.25), (L["a"][1], 0.25)):
            a = end + step
            void0 = None
            ok = False
            while abs(a - end) <= JOIN_MAX:
                x, z = to_xz(f, a, r_mid)
                sy = surface_y(x, z)
                if sy is not None and abs(sy - LV[m]) <= 0.05:
                    if void0 is not None:
                        ok = True
                        break
                elif sy is not None and sy > LV[m] + 0.05:
                    break                      # a wall or fin: no bridge
                elif void0 is None:
                    void0 = a - step
                a += step
            if not ok or void0 is None:
                continue
            a0, a1 = sorted((void0, a))
            if a1 - a0 > 13.0:
                continue
            rc = rr(rect_af(f, a0, a1, E[f][m] - d, E[f][m]))
            if any(_in_rect(q["rect"], (rc[0] + rc[1]) / 2.0, (rc[2] + rc[3]) / 2.0, 0.0)
                   for q in out):
                continue
            out.append({"kind": "landing", "role": "court bridge", "id": "COURT_BRIDGE_%s%d_%d" % (f, m, len(out) + 1),
                        "rect": rc, "y0": r2(LV[m] - SLAB), "y1": r2(LV[m]), "walk": True, "face": f, "m": m,
                        "span": r2(a1 - a0), "a": (r2(a0), r2(a1)), "from": L["id"],
                        "note": "a %.1f m footbridge across the court's mouth at L%d, parapets both sides "
                                "(rail_pieces)" % (a1 - a0, m)})
    return out


WALK_EDGES, WALK_ENDS = _walk_graph()
_mark_passages()
WALK_REACHED = _reach(WALK_EDGES, closed=_closed)
COURT_BRIDGES = _court_bridges(WALK_REACHED)
if COURT_BRIDGES:
    _add_pieces(COURT_BRIDGES)
    WALK_EDGES, WALK_ENDS = _walk_graph()
    _mark_passages()
    WALK_REACHED = _reach(WALK_EDGES, closed=_closed)
# a run that the public rule names but no stair can reach is closed and listed. Round 6: the list must equal
# CUT_OFF_ALLOWED (validate asserts it), so a run can no longer fall out of the public network silently.
CUT_OFF_ALLOWED = {"compact": [], "mid": [], "broad": []}
CUT_OFF_RUNS = []
for _L in LEDGES:
    if _L["public"] and _L["id"] not in WALK_REACHED:
        _L["public"] = False
        _L["cut_off"] = True
        _L["access"] = "private (cut off: no stair or passage reaches it on foot)"
        CUT_OFF_RUNS.append(_L["id"])
PUBLIC_RUNS = [L for L in LEDGES if L["public"]]
RAIL_H = 1.1                # every rail and parapet of round 6: 1.1 m over the walk it guards
RAIL_T = 0.25               # its thickness (it stands just outside the edge of the walk it guards)
BAND_PARAPETS = _band_parapets()


def _gen_rails():
    """round 6 (check 4, defects 3 and 6): the rails that were only text before, as solid pieces.
    (a) every band tread landing (foot, ledge levels, head) gets a parapet on its outer edge across the band's
        width wherever the face drops below it (tested on the solid);
    (b) every palm well: a rail on the void side of every lane piece (sloped along a flight), round the open
        well 12 x 12 m; where the shaft opens in the next hall's floor, a parapet on the three sides of the
        opening that the top landing does not serve (west, north, and east beside the east lane's flight);
    (c) every court bridge: a parapet on both long sides (the court's void inside, the face's drop outside)."""
    out = []
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        for m in range(b["foot"]["level"], b["head"]["level"] + 1):
            x, z = to_xz(f, c, E[f][m] + 0.4)
            if _solid_at(x, LV[m] - 0.6, z):
                continue
            out.append(_box_piece("parapet", f, c - _bw(b) / 2.0, c + _bw(b) / 2.0, E[f][m], E[f][m] + RAIL_T,
                                  LV[m] - SLAB, LV[m] + RAIL_H, band=b["id"], m=m, role="tread edge rail"))
        # round 5: the great stair's own rails (its stair mouths in the forecourt)
        out.extend(dict(q) for q in b["layout"].get("rails", ()))
    for h in HALLS:
        w = h["well"]
        wx0, wx1, wz0, wz1 = w["rect"]
        vx0, vx1, vz0, vz1 = w["void"]
        t = RAIL_T
        for fl in w["flights"]:
            rc = fl["rect"]
            if fl["lane"] == "west":
                rr_ = (vx0, vx0 + t, max(rc[2], vz0), min(rc[3], vz1))
            elif fl["lane"] == "north":
                rr_ = (max(rc[0], vx0), min(rc[1], vx1), vz0, vz0 + t)
            else:
                rr_ = (vx1 - t, vx1, max(rc[2], vz0), min(rc[3], vz1))
            out.append({"kind": "rail", "rect": rr(rr_), "axis": fl["axis"],
                        "y_at_lo": round(fl["y_at_lo"] + RAIL_H, 4), "y_at_hi": round(fl["y_at_hi"] + RAIL_H, 4),
                        "slab": RAIL_H + SLAB, "y0": round(min(fl["y_at_lo"], fl["y_at_hi"]) - SLAB, 4),
                        "y1": round(max(fl["y_at_lo"], fl["y_at_hi"]) + RAIL_H, 4), "hall": h["id"],
                        "role": "well rail (%s flight, turn %d)" % (fl["lane"], fl["turn"])})
        for ld in w["landings"]:
            rc = ld["rect"]
            if ld["lane"] == "south":
                rr_ = (vx0, vx1, vz1 - t, vz1)
            elif ld["lane"] == "west":
                rr_ = (vx0, vx0 + t, max(rc[2], vz0), min(rc[3], vz1))
            elif ld["lane"] == "north":
                rr_ = (max(rc[0], vx0), min(rc[1], vx1), vz0, vz0 + t)
            else:
                rr_ = (vx1 - t, vx1, max(rc[2], vz0), min(rc[3], vz1))
            if rr_[1] - rr_[0] < 0.05 or rr_[3] - rr_[2] < 0.05:
                continue
            out.append(dict(_box_piece("rail", "S", 0, 0, 0, 0, ld["y"] - SLAB, ld["y"] + RAIL_H), rect=rr(rr_),
                            hall=h["id"], role="well rail (%s landing %s)" % (ld["lane"], ld["id"])))
        ex = w["exit"]
        if ex["kind"] == "stairwell":
            yf = ex["y"]
            east_z1 = max(fl["rect"][3] for fl in w["flights"] if fl["lane"] == "east")
            for nm, rr_ in (("west", (wx0 - t, wx0, wz0 - t, wz1 - WELL_LANE)),
                            ("north", (wx0 - t, wx1 + t, wz0 - t, wz0)),
                            ("east", (wx1, wx1 + t, wz0 - t, east_z1))):
                out.append(dict(_box_piece("parapet", "S", 0, 0, 0, 0, yf - SLAB, yf + RAIL_H), rect=rr(rr_),
                                hall=h["id"], role="well opening parapet (%s side, in %s's floor)" % (nm, ex["to"])))
    for cb in COURT_BRIDGES:
        f, m = cb["face"], cb["m"]
        a0, a1 = cb["a"]
        L = _LEDGE_BY_ID[cb["from"]]
        d = L["depth"]
        for nm, (r0, r1) in (("inner", (E[f][m] - d - RAIL_T, E[f][m] - d)), ("outer", (E[f][m], E[f][m] + RAIL_T))):
            out.append(_box_piece("parapet", f, a0, a1, r0, r1, LV[m] - SLAB, LV[m] + RAIL_H, m=m,
                                  bridge=cb["id"], role="court bridge parapet (%s side)" % nm))
    for i, p_ in enumerate(out):
        p_["id"] = "RAIL_%d" % (i + 1)
    return out


RAIL_PIECES = _gen_rails()
_add_pieces(RAIL_PIECES)


def _walk_targets():
    t = ["S%d" % k for k in range(20)] + ["SUMMIT_S"] + ["HALL_" + h["id"] for h in HALLS] + ["HALT"]
    t += ["GALLERY_%s_%.0f" % (h["id"], g["y"]) for h in HALLS for g in h["galleries"]]
    t += [f_["id"] for f_ in FLOORS if "_GAL_" in f_["id"]]
    t += [L["id"] for L in PUBLIC_RUNS]
    return t


WALK_TARGETS = _walk_targets()
WELLS = [dict(h["well"], hall=h["id"]) for h in HALLS]


MODEL = {
    "name": "THE GARDENS - direction C reworked: THE SPIRAL with fine steps",
    "key": "spiral2",
    "preset": PRESET,
    "preset_note": P["note"],
    "params": {"street_depth": D, "batter": BATTER, "ring": RING, "ledge_depth": LEDGE, "edge_planter": EDGE_PLANTER,
               "clear_walk": WALK_W, "arcade": SHOP_DEPTH, "stair_deg": STAIR_DEG, "stair_w": STAIR_W,
               "landing": LANDING, "band_w": BAND_W, "faces": FACES, "walk": "clockwise",
               "levels": [r2(v) for v in LV]},
    "site": {"world_centre": {"x": SITE_WORLD[0], "d": r2(SITE_WORLD[1])},
             "local": "x = X - 150, z = %.2f - d" % SITE_WORLD[1],
             "foot_world": {"x": (r2(150 - EX - FOOT), r2(150 + EX + FOOT)),
                            "d": (r2(SITE_WORLD[1] - EZ - FOOT), r2(SITE_WORLD[1] + EZ + FOOT))},
             "city_edge_local_z": r2(CITY_EDGE_Z)},
    "footprint": {"plinth_L2": rr(PLINTH_TOP), "plinth_foot": rr(PLINTH_FOOT), "summit_L8": rr(SUMMIT_RECT),
                  "base_m": (r2(2 * EX), r2(2 * EZ)), "summit_m": (r2(SUMMIT_RECT[1] - SUMMIT_RECT[0]),
                                                                  r2(SUMMIT_RECT[3] - SUMMIT_RECT[2])),
                  "inset": {f: r2(INSET[f]) for f in FACES}, "slope_deg": {f: r2(slope_deg(f)) for f in FACES}},
    "strips": STRIPS,
    "cells": CELLS,
    "cuts": [{k: v for k, v in c.items() if k != "dist"} for c in CUTS],
    "bands": BAND_AT,
    "floors": FLOORS,
    "stairs": STAIRS,
    "lifts": LIFTS,
    "bridges": BRIDGES,
    "towers": TOWERS,
    "halls": HALLS,
    "palm_house": {"kind": "THE GLASS CASCADE: three arched glass palm halls stacked on the canyon axis",
                   "halls": HALLS},
    "halt": HALT,
    "temple": TEMPLE,
    "bar": BAR,
    "lookout": LOOKOUT,
    "summit_bay": SUMMIT_BAY,
    "rail": RAIL,
    "railway": {"flag": "SPIRAL2_RAILWAY", "default": RAILWAY_DEFAULT, "on": RAILWAY, "decided": False,
                "pieces": RAILWAY_PIECES, "stays": RAILWAY_STAYS, "galleries_off": HALT["galleries_off"],
                "note": "one switch, default off: with it off nothing in 'pieces' exists, hall A's half-round glass "
                        "front is whole with its doors at street level, and the platform level stays as two raised "
                        "palm galleries inside the glass on GALLERY_COLUMNS"},
    "viaduct": VIADUCT,
    "footbridge_piers": FOOTBRIDGE_PIERS,
    "gallery_columns": GALLERY_COLUMNS,
    "summit_garden": SUMMIT_GARDEN,
    "summit_paths": SUMMIT_LAYOUT["paths"],
    "trench_parapets": TRENCH_PARAPETS,
    "berths": BERTHS,
    "shops": SHOPS,
    "homes": HOMES,
    "ledges": LEDGES,
    "gardens": GARDENS,
    "signs": SIGNS,
    "landmarks": LANDMARKS,
    "cameras": _cameras(),
    # round 4: the walk structure
    "band_stairs": [{k: v for k, v in b.items()} for b in BAND_RUNS],
    "band_pieces": BAND_PIECES,
    "well_pieces": WELL_PIECES,
    "wells": WELLS,
    "columns": COLUMNS,
    "lintels": LINTELS,
    "band_parapets": BAND_PARAPETS,
    "court_bridges": COURT_BRIDGES,
    "rail_pieces": RAIL_PIECES,
    "public_runs": [L["id"] for L in PUBLIC_RUNS],
    "walk_graph": {"edges": [list(e) for e in WALK_EDGES], "start": "RING", "lifts": "off", "railway": "off",
                   "targets": WALK_TARGETS, "unreached": [t for t in WALK_TARGETS if t not in WALK_REACHED],
                   "closed": [L["id"] for L in LEDGES if _closed(L["id"])],
                   "passages": [L["id"] for L in LEDGES if L.get("passage")],
                   "note": "round 6: a 'closed' run (private, not a passage) is never entered; a parapet in "
                           "band_parapets closes it at every contact edge with an open piece"},
}


# ---------------------------------------------------------------------------------------------
# validation
# ---------------------------------------------------------------------------------------------
def _floor_has(fid, x, z):
    f = FLOOR_BY_ID.get(fid)
    return f is not None and any(_in_rect(rc, x, z, 0.05) for rc in f["rects"])


def _ways_on_strip(s):
    """a-positions along strip s where a way up or down meets the street"""
    f = s["face"]
    w = [s["a_level"], s["a"][1] - D / 2.0]
    for st in STAIRS:
        if st["kind"] == "band" and (st["from"] == s["id"] or st["to"] == s["id"]):
            w.append(st["a"])
    if f == "S":
        for h in HALLS:
            if h["strip"] == s["id"]:
                # round 5, counted honestly: only the door that leads to a way up, the one nearest the palm well
                # (the other doors open into the same hall, 60-100 m from the well), and the lift court's mouth
                wc = (h["well_rect"][0] + h["well_rect"][1]) / 2.0
                w.append(-min(h["doors"], key=lambda x: abs(x - wc)))
                w.append(-h["lift_at"][0])                  # the hall lift's court opens on the street
            if h["next_strip"] == s["id"]:
                w.append(-h["lift_at"][0])                  # the hall lift's top stop on the bridge
        if s["k"] == 16:
            w.append(-SUMMIT_LIFT_X)
    for b in BRIDGES:
        if b["to"] == s["id"] and b["from"] != s["id"]:
            rc = b["rect"]
            a, _ = to_ar(f, (rc[0] + rc[1]) / 2, (rc[2] + rc[3]) / 2)
            w.append(a)
    return sorted(w)


def _piece_samples(p, inset=0.3, n=3):
    rc = p["rect"]
    xs = [rc[0] + inset + (rc[1] - rc[0] - 2 * inset) * i / (n - 1) for i in range(n)] if rc[1] - rc[0] > 2 * inset else \
        [(rc[0] + rc[1]) / 2.0]
    zs = [rc[2] + inset + (rc[3] - rc[2] - 2 * inset) * i / (n - 1) for i in range(n)] if rc[3] - rc[2] > 2 * inset else \
        [(rc[2] + rc[3]) / 2.0]
    return [(x, z) for x in xs for z in zs]


def _walk_piece_at(x, y, z, skip=None):
    """a walk piece (flight or landing) solid at (x, y, z), other than skip"""
    for q in _pieces_at(x, z, 0.0):
        if q is skip or q["kind"] not in ("flight", "landing", "spine", "parapet"):
            continue
        if _piece_solid(q, x, y, z):
            return q
    return None


def _clear_above(p, x, z):
    """the clear height over a walk piece at (x, z) and what closes it: ('walk' | 'rock' | 'sky', height)"""
    y = _piece_top(p, x, z)
    h = 0.05
    while h <= CLEAR_OPEN + 0.5:
        yy = y + h
        if _walk_piece_at(x, yy, z, skip=p) is not None:
            return "walk", h
        if _solid_rock_at(x, yy, z) or any(_piece_solid(q, x, yy, z) for q in _pieces_at(x, z, 0.0)
                                           if q is not p and q["kind"] == "lintel"):
            return "rock", h
        h += 0.1
    return "sky", h


def _validate_walk(say):
    """the round-4 checks: band landings, flight angles and risers, air in every stair volume, the wells, the
    walk graph"""
    ok = True
    # ---- (1) band landings flush with every ledge and street they pass, touching the walk -----------
    bad, n_land, open2 = [], 0, 0
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        for p in b["layout"]["pieces"]:
            if p.get("lane") != "tread":
                continue
            m = p["m"]
            n_land += 1
            if abs(p["y1"] - LV[m]) > 0.02:
                bad.append("%s L%d landing at %.2f" % (b["id"], m, p["y1"]))
            # the landing's own walk: the surface over its middle is its level
            cx, cz = (p["rect"][0] + p["rect"][1]) / 2.0, (p["rect"][2] + p["rect"][3]) / 2.0
            sy = surface_y(cx, cz)
            if sy is None or abs(sy - LV[m]) > 0.02:
                bad.append("%s L%d landing surface %s" % (b["id"], m, sy))
            # open to the ledge walk on both sides: 0.3 m beyond each band edge the walk is at the same level
            # (a street, a ledge run, or a run closed by a parapet that stands on the same level)
            d = LEDGE[f] if not is_street(f, m) else 4.0
            sides = 0
            for a_out in (c - BAND_W / 2.0 - 0.3, c + BAND_W / 2.0 + 0.3):
                x, z = to_xz(f, a_out, E[f][m] - min(d, 2.0) / 2.0)
                sy2 = surface_y(x, z)
                if sy2 is not None and abs(sy2 - LV[m]) <= 0.02:
                    sides += 1
            if sides == 2:
                open2 += 1
            elif sides == 0 and m != b["foot"]["level"]:
                bad.append("%s L%d landing meets no walk" % (b["id"], m))
        # lane B arrives on the tread above: the last riser meets it
        for iv in b["layout"]["intervals"]:
            m = iv["m"]
            x, z = to_xz(f, c + BAND_W / 2.0 - BAND_LANE / 2.0, iv["front_r"] - 0.05)
            sy = surface_y(x, z)
            if sy is None or abs(sy - LV[m + 1]) > RISER_MAX + 0.02:
                bad.append("%s L%d lane B does not arrive (%s)" % (b["id"], m + 1, sy))
            x, z = to_xz(f, c - BAND_W / 2.0 + BAND_LANE / 2.0, iv["front_r"] + 0.05)
            way = any(q["kind"] == "landing" and abs(_piece_top(q, x, z) - LV[m]) <= 0.02 for q in _pieces_at(x, z))
            if m == b["foot"]["level"]:
                way = _solid_rock_at(x, LV[m] - 0.1, z) and not _solid_at(x, LV[m] + 0.1, z)
            if not way:
                bad.append("%s L%d lane A's way in is not level with the tread" % (b["id"], m))
    say("band landings: %d treads crossed by the bands, each within 0.02 m of its level and on the walk; %d open "
        "to the walk on both sides (the rest meet a corner, a cut or the band's foot on one side); lane B "
        "arrives on every tread: %s" % (n_land, open2, "OK" if not bad else "FAIL %s" % bad[:5]))
    ok &= not bad
    # ---- (2) every band and well flight at most 24 degrees, risers 0.15 .. 0.17 m, at most 18 -----------
    bad = []
    nf, rmin, rmax, smax = 0, 9.0, 0.0, 0.0
    for p in EXTRA_PIECES:
        if p["kind"] != "flight":
            continue
        nf += 1
        rc = p["rect"]
        run = (rc[1] - rc[0]) if p["axis"] == "x" else (rc[3] - rc[2])
        rise = abs(p["y_at_hi"] - p["y_at_lo"])
        sl = math.degrees(math.atan2(rise, run))
        rh = p.get("riser", 0.0)
        n_r = p.get("risers", 0)
        rmin, rmax, smax = min(rmin, rh), max(rmax, rh), max(smax, sl)
        if sl > STAIR_DEG + 0.05 or not (RISER_MIN - 1e-6 <= rh <= RISER_MAX + 1e-6) or n_r > MAX_RISERS or \
                abs(n_r * rh - rise) > 0.02:
            bad.append("%s %s m%s: %.2f deg, %d x %.4f" % (p.get("band", p.get("hall")), p.get("lane"), p.get("m", ""),
                                                          sl, n_r, rh))
    say("band and well flights: %d flights, steepest %.2f deg (limit %.0f), risers %.4f .. %.4f m (limit %.2f .. "
        "%.2f), at most %d risers each: %s" % (nf, smax, STAIR_DEG, rmin, rmax, RISER_MIN, RISER_MAX, MAX_RISERS,
                                                "OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    # ---- (3) stair volumes are air: clear height over every flight and landing; pieces overlap nothing ------
    bad, worst_walk, worst_rock, n_pt = [], 99.0, 99.0, 0
    for p in EXTRA_PIECES:
        if p["kind"] not in ("flight", "landing"):
            continue
        for (x, z) in _piece_samples(p):
            n_pt += 1
            what, h = _clear_above(p, x, z)
            if what == "walk":
                worst_walk = min(worst_walk, h)
                if h < CLEAR_UNDER - 1e-6:
                    bad.append("%s %s under a walk %.2f m at (%.1f, %.1f)" % (p.get("band", p.get("hall", p.get("id"))),
                                                                          p.get("lane", p.get("role")), h, x, z))
            elif what == "rock":
                worst_rock = min(worst_rock, h)
                if h < CLEAR_OPEN - 1e-6:
                    bad.append("%s %s under rock %.2f m at (%.1f, %.1f, %.1f)" % (
                        p.get("band", p.get("hall", p.get("id"))), p.get("lane", p.get("role")), h, x,
                        _piece_top(p, x, z), z))
            # the piece's own slab is not inside the mass (probe its middle), except where a flight's foot
            # rests on its own floor
            ym = _piece_top(p, x, z) - SLAB / 2.0
            floor = LV[p["m"]] if "m" in p else HALLS[[h["id"] for h in HALLS].index(p["hall"])]["y0"] \
                if "hall" in p else -1e9
            if ym > floor + 0.01 and _solid_rock_at(x, ym, z):
                bad.append("%s %s overlaps the mass at (%.1f, %.1f, %.1f)" % (
                    p.get("band", p.get("hall", p.get("id"))), p.get("lane", p.get("role")), x, ym, z))
    say("stair volumes: %d probe points over %d flights and landings; clear height at least %.1f m under another "
        "walk structure (a flight, landing or the spine wall that carries one: smallest %s) and %.1f m under "
        "rock or a lintel (smallest %s); no slab inside the mass: %s"
        % (n_pt, sum(1 for p in EXTRA_PIECES if p["kind"] in ("flight", "landing")), CLEAR_UNDER,
           "%.2f" % worst_walk if worst_walk < 90 else "none within %.1f m" % (CLEAR_OPEN + 0.5),
           CLEAR_OPEN, "%.2f" % worst_rock if worst_rock < 90 else "none within %.1f m" % (CLEAR_OPEN + 0.5), "OK" if not bad else "FAIL %d: %s" % (len(bad), bad[:4])))
    ok &= not bad
    # walk pieces overlap no other walk piece (a flight's slab and another's volume)
    bad = []
    for p in EXTRA_PIECES:
        if p["kind"] not in ("flight", "landing"):
            continue
        for (x, z) in _piece_samples(p, n=2):
            ym = _piece_top(p, x, z) - 0.1
            for q in _pieces_at(x, z, 0.0):
                if q is p or q["kind"] not in ("flight", "landing"):
                    continue
                if _piece_solid(q, x, ym, z) and abs(_piece_top(q, x, z) - _piece_top(p, x, z)) > 0.02:
                    bad.append("%s / %s" % (p.get("band", p.get("hall")), q.get("band", q.get("hall"))))
    say("walk pieces overlap no other walk piece (only flush joins): %s" % ("OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    # ---- (4) the wells: shaft air, passages level with a landing, the exit -------------------------------
    bad, notes = [], []
    for h in HALLS:
        w = h["well"]
        v = w["void"]
        top = w["shaft"]["y"][1]
        yy = w["y"][0] + 0.5
        n_air = 0
        while yy < top - 0.3:
            for (x, z) in ((v[0] + 0.5, v[2] + 0.5), ((v[0] + v[1]) / 2.0, (v[2] + v[3]) / 2.0), (v[1] - 0.5, v[3] - 0.5)):
                n_air += 1
                if _solid_at(x, yy, z):
                    bad.append("well %s void solid at %.1f" % (h["id"], yy))
            yy += 1.0
        lys = [ld["y"] for ld in w["landings"] if ld["lane"] == "south"]
        for g in h["galleries"]:
            pz = [q for q in w["passages"] if abs(q["y"] - g["y"]) < 0.02]
            if not pz:
                bad.append("well %s: no passage to the gallery at %.0f" % (h["id"], g["y"]))
                continue
            gr, pr = g["rects"][0], pz[0]["rect"]
            if min(gr[1], pr[1]) - max(gr[0], pr[0]) < WELL_PASS_W - 0.01 or \
                    min(w["rect"][1], pr[1]) - max(w["rect"][0], pr[0]) < WELL_PASS_W - 0.01:
                bad.append("well %s: the passage at %.0f does not meet both the gallery and the well 8 m wide"
                           % (h["id"], g["y"]))
        for pz in w["passages"]:
            if min(abs(pz["y"] - q) for q in lys) > 0.02:
                bad.append("well %s passage %s at %.1f meets no south landing" % (h["id"], pz["id"], pz["y"]))
            rc = pz["rect"]
            for t in (0.2, 0.5, 0.8):
                x = rc[0] + (rc[1] - rc[0]) * 0.5
                z = rc[2] + (rc[3] - rc[2]) * t
                for dy in (0.3, 2.0, 4.0):
                    if _solid_at(x, pz["y"] + dy, z):
                        bad.append("well %s passage %s blocked" % (h["id"], pz["id"]))
                if not _solid_rock_at(x, pz["y"] - 0.1, z):
                    bad.append("well %s passage %s has no floor at %.1f" % (h["id"], pz["id"], pz["y"]))
        ex = w["exit"]
        if ex["kind"] == "door":
            dx = (ex["door"]["x"][0] + ex["door"]["x"][1]) / 2.0
            z_out = ex["door"]["z"] + 1.0
            k = int(ex["to"][1:])
            sy = surface_y(dx, z_out)
            on_street = sy is not None and abs(sy - STRIPS[k]["y"]) <= 0.02 and \
                STRIPS[k]["r"][0] - 0.01 <= z_out <= STRIPS[k]["r"][1] + 0.01
            if not on_street:
                bad.append("well %s door does not open on %s (%s)" % (h["id"], ex["to"], sy))
            for zz in (w["rect"][3] + 0.5, (w["rect"][3] + ex["door"]["z"]) / 2.0, ex["door"]["z"] - 0.3):
                for dy in (0.3, 3.0, WELL_DOOR_H - 0.3):
                    if _solid_at(dx, ex["y"] + dy, zz):
                        bad.append("well %s door passage blocked at z %.1f, +%.1f" % (h["id"], zz, dy))
            notes.append("%s: door %.0f x %.0f m onto %s at z %.1f" % (h["id"], WELL_PASS_W, WELL_DOOR_H, ex["to"],
                                                                      ex["door"]["z"]))
        else:
            nxt = [q for q in HALLS if "HALL_" + q["id"] == ex["to"]][0]
            rc = w["rect"]
            inside = nxt["x"][0] + 1.0 <= rc[0] and rc[1] <= nxt["x"][1] - 1.0 and \
                nxt["z_back"] + 1.0 <= rc[2] and rc[3] <= nxt["z_front"] - 1.0
            if not inside:
                bad.append("well %s does not open inside hall %s's floor" % (h["id"], nxt["id"]))
            for (x, z) in ((rc[0] - 0.5, (rc[2] + rc[3]) / 2.0), (rc[1] + 0.5, (rc[2] + rc[3]) / 2.0),
                           ((rc[0] + rc[1]) / 2.0, rc[2] - 0.5), ((rc[0] + rc[1]) / 2.0, rc[3] + 0.5)):
                if not (_solid_rock_at(x, nxt["y0"] - 0.1, z) and not _solid_at(x, nxt["y0"] + 0.3, z)):
                    bad.append("well %s: hall %s's floor beside the shaft is not at %.1f" % (h["id"], nxt["id"],
                                                                                         nxt["y0"]))
            if abs(max(lys) - nxt["y0"]) > 0.02:
                bad.append("well %s top landing %.2f is not flush with hall %s's floor" % (h["id"], max(lys), nxt["id"]))
            notes.append("%s: opens in hall %s's floor, %.1f m inside its glass" % (h["id"], nxt["id"],
                                                                                     nxt["z_front"] - rc[3]))
        # the shaft stands inside the mountain: 1 m in from every face on every tier it climbs (no hole outside)
        for m in range(h["m0"], h["well"]["columns"][0]["m1"] + 1):
            for (x, z) in ((w["rect"][0] - 1.0, w["rect"][2] - 1.0), (w["rect"][1] + 1.0, w["rect"][2] - 1.0)):
                if not _solid_rock_at(x, (LV[m] + LV[m + 1]) / 2.0, z):
                    bad.append("well %s: no wall round the shaft on tier %d" % (h["id"], m))
        # nothing else stands in the shaft: no lift, halt stair or other hall's room
        for lf in LIFTS:
            ax, az = lf["at"]
            if w["rect"][0] - 2.0 < ax < w["rect"][1] + 2.0 and w["rect"][2] - 2.0 < az < w["rect"][3] + 2.0:
                bad.append("well %s meets %s" % (h["id"], lf["id"]))
    say("palm wells: shafts are air (%d probe points), every gallery passage meets a south landing, the exits: %s; "
        "%s" % (n_air, "; ".join(notes), "OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    # ---- (5) reach on foot from the ring, lifts and railway off ----------------------------------------
    unreached = [t for t in WALK_TARGETS if t not in WALK_REACHED]
    per = Counter()
    tot = Counter()
    for L in PUBLIC_RUNS:
        tot[L["face"]] += 1
        if L["id"] in WALK_REACHED:
            per[L["face"]] += 1
    priv = Counter(L["face"] for L in LEDGES if not L["public"])
    say("walk graph from the ring on foot (lifts and railway off): %d nodes, %d edges; streets %d/20, hall floors "
        "%d/3, galleries %d/%d, summit %s; public runs reached per face: %s; private runs per face: %s; unreached "
        "%d: %s" % (len(WALK_REACHED), len(WALK_EDGES), sum(1 for k in range(20) if "S%d" % k in WALK_REACHED),
                    sum(1 for h in HALLS if "HALL_" + h["id"] in WALK_REACHED),
                    sum(1 for t in WALK_TARGETS if (t.startswith("GALLERY") or "_GAL_" in t) and t in WALK_REACHED),
                    sum(1 for t in WALK_TARGETS if t.startswith("GALLERY") or "_GAL_" in t),
                    "yes" if "SUMMIT_S" in WALK_REACHED else "NO",
                    ", ".join("%s %d/%d" % (f, per[f], tot[f]) for f in FACES),
                    ", ".join("%s %d" % (f, priv[f]) for f in FACES), len(unreached),
                    "OK" if not unreached else "FAIL %s" % unreached[:6]))
    ok &= not unreached
    if CUT_OFF_RUNS:
        say("   closed because no stair can reach them without cutting a hall's garden band: %s" % CUT_OFF_RUNS)
    # ---- (6) the south face: a band east of the axis on every public lap; parapets at private runs --------
    miss = []
    if PRESET != "compact":
        for lap in range(1, 5):
            lo_s, hi_s = 5 + 8 * (lap - 1), 5 + 8 * lap
            if not any(b["face"] == "S" and b["a"] + BAND_W / 2.0 <= 0.0 and b["foot"]["level"] < hi_s and
                       b["head"]["level"] > lo_s for b in BAND_RUNS):
                miss.append(lap)
    say("south face: a band east of the axis climbs part of every public lap (1-4)%s; %d parapets close private "
        "runs at band landings: %s" % ("" if PRESET != "compact" else " (compact: all ledges private, not asked)",
                                       len(BAND_PARAPETS), "OK" if not miss else "FAIL laps %s" % miss))
    ok &= not miss
    return ok



# ---------------------------------------------------------------------------------------------
# round 5 checks: the crown, the railway switch, the viaduct, the leftovers
# ---------------------------------------------------------------------------------------------
SLOPES_ROUND4 = {"compact": {"S": 67.1, "W": 67.1, "N": 67.1, "E": 67.1},
                 "mid": {"S": 61.36, "W": 61.36, "N": 65.01, "E": 61.36},
                 "broad": {"S": 56.21, "W": 56.21, "N": 62.64, "E": 56.21}}
CROWN_MIN_W = {"compact": 84.0, "mid": 110.0, "broad": 120.0}
DOOR_SEEN_MIN = {"front": 0.5, "hero": 0.75}     # round 6: measured 58/65/68 % and 78/82/88 % (compact/mid/broad)


def _shell_tris():
    sh = TEMPLE["shell"]
    z0 = TEMPLE["door"]["z"] + 0.3
    out = []
    for i in range(9):
        a0_, a1_ = math.pi * i / 9, math.pi * (i + 1) / 9
        out.append(((0.0, sh["y"], z0),
                    (sh["r"] * math.cos(a0_), sh["y"] + sh["r"] * math.sin(a0_), z0 + sh["proj"] * math.sin(a0_)),
                    (sh["r"] * math.cos(a1_), sh["y"] + sh["r"] * math.sin(a1_), z0 + sh["proj"] * math.sin(a1_))))
    return out


def _ray_tri(o, d, tri):
    """Moller-Trumbore: the parameter t of the hit of the ray o + t d with the triangle, or None"""
    (ax, ay, az), (bx, by, bz), (cx, cy, cz) = tri
    e1 = (bx - ax, by - ay, bz - az)
    e2 = (cx - ax, cy - ay, cz - az)
    p = (d[1] * e2[2] - d[2] * e2[1], d[2] * e2[0] - d[0] * e2[2], d[0] * e2[1] - d[1] * e2[0])
    det = e1[0] * p[0] + e1[1] * p[1] + e1[2] * p[2]
    if abs(det) < 1e-12:
        return None
    inv = 1.0 / det
    tv = (o[0] - ax, o[1] - ay, o[2] - az)
    u = (tv[0] * p[0] + tv[1] * p[1] + tv[2] * p[2]) * inv
    if u < 0 or u > 1:
        return None
    q = (tv[1] * e1[2] - tv[2] * e1[1], tv[2] * e1[0] - tv[0] * e1[2], tv[0] * e1[1] - tv[1] * e1[0])
    v = (d[0] * q[0] + d[1] * q[1] + d[2] * q[2]) * inv
    if v < 0 or u + v > 1:
        return None
    t = (e2[0] * q[0] + e2[1] * q[1] + e2[2] * q[2]) * inv
    return t if t > 1e-6 else None


def _blocked(eye, tgt, skip_end=0.3, step=0.5, tris=()):
    """True if something solid (the mass, a listed solid, a walk piece, the shell) lies between eye and tgt"""
    d = (eye[0] - tgt[0], eye[1] - tgt[1], eye[2] - tgt[2])
    L = math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
    u = (d[0] / L, d[1] / L, d[2] / L)
    for tri in tris:
        t = _ray_tri(tgt, u, tri)
        if t is not None and skip_end < t < L:
            return True
    lo = (min(eye[0], tgt[0]) - 1, min(eye[2], tgt[2]) - 1)
    hi = (max(eye[0], tgt[0]) + 1, max(eye[2], tgt[2]) + 1)
    sols = [t for t in SOLIDS if t["rect"][0] <= hi[0] and t["rect"][1] >= lo[0] and t["rect"][2] <= hi[1]
            and t["rect"][3] >= lo[1]]
    t = skip_end
    while t < L:
        x, y, z = tgt[0] + u[0] * t, tgt[1] + u[1] * t, tgt[2] + u[2] * t
        if y > 650.0 or not (PLINTH_FOOT[0] - 1 <= x <= PLINTH_FOOT[1] + 1 and PLINTH_FOOT[2] - 1 <= z <= PLINTH_FOOT[3] + 1):
            if y > 650.0 or (u[1] < 0 and y < PLINTH_Y0):
                break
            t += step * 4
            continue
        if _solid_rock_at(x, y, z) or any(tt["y0"] <= y <= tt["y1"] and _in_rect(_solid_rect(tt, y), x, z, 0.0)
                                          for tt in sols) or \
                any(_piece_solid(p, x, y, z) for p in _pieces_at(x, z, 0.0)):
            return True
        t += step
    return False


def _clock_views():
    cams = MODEL["cameras"]
    out = {k: tuple(cams[k]["pos"]) for k in ("front", "hero", "place", "place_alt")}
    zw = TEMPLE_FRONT + 10.0
    st_ = TEMPLE["steps"]["rect"]
    yw = 568.0
    if st_[2] <= zw <= st_[3]:
        yw = GUILD_SILL - (zw - st_[2]) / (st_[3] - st_[2]) * (GUILD_SILL - 568.0)
    elif zw < st_[2]:
        yw = GUILD_SILL
    out["walker 10 m out"] = (0.0, r2(yw + 1.6), r2(zw))
    return out


def _clock_hidden(eye):
    ck = TEMPLE["clock"]
    tris = _shell_tris()
    n = 46
    hid = 0
    for i in range(n):
        y = ck["y"] - ck["r"] + 2 * ck["r"] * (i + 0.5) / n
        if _blocked(eye, (ck["x"], y, ck["z"] + 0.05), tris=tris):
            hid += 1
    return 2 * ck["r"] * hid / n


def _largest_open_square(open_):
    nx = len(open_)
    nz = len(open_[0]) if nx else 0
    best = 0
    prev = [0] * nz
    for i in range(nx):
        cur = [0] * nz
        for j in range(nz):
            if open_[i][j]:
                cur[j] = 1 + (min(prev[j], cur[j - 1], prev[j - 1]) if j > 0 else 0) if i > 0 else 1
                best = max(best, cur[j])
        prev = cur
    return best


def _validate_round6(say):
    """the checks of round 6 (the defects of check 4), every one asserted"""
    ok = True
    # ---- (defect 2) every ledge is level over its whole rect: no ledge runs over a corner flight's block ------
    off, n = [], 0
    for L in LEDGES:
        f, m = L["face"], L["m"]
        a0_, a1_ = L["a"][0] + 0.2, L["a"][1] - 0.2
        k_ = max(1, int(math.ceil((a1_ - a0_) / 2.0)))
        for a in [a0_ + (a1_ - a0_) * i / k_ for i in range(k_ + 1)]:
            for r in (E[f][m] - L["depth"] + 0.2, E[f][m] - 0.2):
                x, z = to_xz(f, a, r)
                sy = surface_y(x, z)
                n += 1
                if sy is None or abs(sy - L["y"]) > 0.05:
                    off.append((L["id"], r2(x), r2(z), sy))
    say("round 6, ledges level over their whole rects: %d sample points on %d runs (2 m along, both edges), off "
        "their level: %d: %s" % (n, len(LEDGES), len(off), "OK" if not off else "FAIL %s" % off[:4]))
    ok &= not off
    # ---- (check 4 follow-up) every closed ledge that touches a street of another face has a parapet ----------
    touch, nt = [], 0
    pruns = {q["run"] for q in BAND_PARAPETS}
    for L in LEDGES:
        if not _closed(L["id"]):
            continue
        lr = rect_af(L["face"], L["a"][0], L["a"][1], E[L["face"]][L["m"]] - L["depth"], E[L["face"]][L["m"]])
        for st in STRIPS:
            if st["m"] == L["m"] and st["face"] != L["face"] and _rect_contact(lr, _strip_rect(st)) is not None:
                nt += 1
                if L["id"] not in pruns:
                    touch.append((L["id"], st["id"]))
    say("round 6, closed ledges touching a street of another face: %d, without a parapet: %d: %s"
        % (nt, len(touch), "OK" if not touch else "FAIL %s" % touch[:4]))
    ok &= not touch
    # ---- (defects 1 and 5) the walk graph honours the parapets; every contact with a closed run is closed ------
    bad = []
    closed_ids = {L["id"] for L in LEDGES if _closed(L["id"])}
    par = {(q["run"], q["a"]) for q in BAND_PARAPETS}
    n_open = n_closed = 0
    for i, (a_, b_, how) in enumerate(WALK_EDGES):
        en = WALK_ENDS.get(i)
        if not en:
            continue
        for P, X in ((a_, b_), (b_, a_)):
            if P in closed_ids and X not in closed_ids and en.get(P) is not None:
                n_closed += 1
                if (P, r2(en[P])) not in par:
                    bad.append("%s meets %s with no parapet" % (P, X))
        if a_ in closed_ids or b_ in closed_ids:
            continue
        n_open += 1
        # an open contact along one face never passes over a closed run: the two ends are neighbours in a order
        La, Lb = _LEDGE_BY_ID.get(a_), _LEDGE_BY_ID.get(b_)
        if La is not None and Lb is not None and La["face"] == Lb["face"] and La["m"] == Lb["m"]:
            lo_, hi_ = sorted((en[a_], en[b_]))
            for L in LEDGES:
                if L["face"] == La["face"] and L["m"] == La["m"] and L["id"] in closed_ids and \
                        L["a"][0] > lo_ - 0.01 and L["a"][1] < hi_ + 0.01:
                    bad.append("%s - %s passes over the closed run %s" % (a_, b_, L["id"]))
    for L in PUBLIC_RUNS:
        if L["id"] not in WALK_REACHED:
            bad.append("public %s not reached" % L["id"])
    if sorted(CUT_OFF_RUNS) != sorted(CUT_OFF_ALLOWED[PRESET]):
        bad.append("cut-off runs %s, allowed %s" % (CUT_OFF_RUNS, CUT_OFF_ALLOWED[PRESET]))
    if any(L["face"] == "N" and L["public"] for L in LEDGES) or any(L.get("passage") and L["closed_by"] != [STUB_ONLY]
                                                                     for L in LEDGES):
        bad.append("a north cornice or a run closed for more than its length is open")
    say("round 6, the walk graph honours the parapets: %d open contacts join neighbours only (none passes over a "
        "closed run); %d contacts of a closed run with an open piece, each closed by a parapet (%d parapets); %d "
        "stubs open as passages; public runs reached %d/%d; cut off %s (allowed %s): %s"
        % (n_open, n_closed, len(BAND_PARAPETS), sum(1 for L in LEDGES if L.get("passage")),
           sum(1 for L in PUBLIC_RUNS if L["id"] in WALK_REACHED), len(PUBLIC_RUNS), CUT_OFF_RUNS,
           CUT_OFF_ALLOWED[PRESET], "OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    # ---- (defect 3) every band tread whose outer edge drops has a rail across the band's width -------------
    bad, n_t = [], 0
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        for m in range(b["foot"]["level"], b["head"]["level"] + 1):
            x, z = to_xz(f, c, E[f][m] + 0.4)
            if _solid_at(x, LV[m] - 0.6, z):
                continue
            n_t += 1
            for da in (-BAND_W / 2.0 + 0.3, 0.0, BAND_W / 2.0 - 0.3):
                x, z = to_xz(f, c + da, E[f][m] + 0.1)
                if not _solid_at(x, LV[m] + 0.9, z):
                    bad.append("%s tread L%d open at its outer edge" % (b["id"], m))
                    break
    say("round 6, band tread edges: %d treads over a drop, each with a %.1f m rail across the band's %.0f m on its "
        "outer edge: %s" % (n_t, RAIL_H, BAND_W, "OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    # ---- (defect 4) no back landing stands in front of a pit -------------------------------------------------
    bad, n_b = [], 0
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        for iv in b["layout"]["intervals"]:
            m = iv["m"]
            yl = LV[m] + (LV[m + 1] - LV[m]) / 2.0
            n_b += 1
            for da in (-BAND_W / 2.0 + 0.5, 0.0, BAND_W / 2.0 - 0.5):
                x, z = to_xz(f, c + da, iv["back_r"] - 0.15)
                if not _solid_at(x, yl + 0.5, z):
                    bad.append("%s back landing L%d has a drop behind it" % (b["id"], m))
                    break
    say("round 6, band back landings: %d, each backed by a wall (rock or the back fill, %d fills): %s"
        % (n_b, sum(1 for p_ in BAND_PIECES if p_.get("role") == "back fill"), "OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    # ---- (defect 6) rails round the wells' voids and the openings, both sides of every court bridge -------------
    bad, n_w = [], 0
    for h in HALLS:
        w = h["well"]
        vx0, vx1, vz0, vz1 = w["void"]
        for pc in w["flights"] + w["landings"]:
            rc = pc["rect"]
            pts = []
            if pc["lane"] == "west" and rc[3] > vz0 + 0.5 and rc[2] < vz1 - 0.5:
                pts.append((vx0 + 0.1, (max(rc[2], vz0) + min(rc[3], vz1)) / 2.0))
            if pc["lane"] == "east" and rc[3] > vz0 + 0.5 and rc[2] < vz1 - 0.5:
                pts.append((vx1 - 0.1, (max(rc[2], vz0) + min(rc[3], vz1)) / 2.0))
            if pc["lane"] == "north" and rc[1] > vx0 + 0.5 and rc[0] < vx1 - 0.5:
                pts.append(((max(rc[0], vx0) + min(rc[1], vx1)) / 2.0, vz0 + 0.1))
            if pc["lane"] == "south":
                pts.append(((vx0 + vx1) / 2.0, vz1 - 0.1))
            for (x, z) in pts:
                n_w += 1
                if "axis" in pc:
                    top = _piece_top(dict(pc, kind="flight"), x if pc["axis"] == "x" else 0.0,
                                     z if pc["axis"] == "z" else 0.0)
                else:
                    top = pc["y"]
                if not _solid_at(x, top + 0.8, z):
                    bad.append("well %s %s %s open to the void" % (h["id"], pc["lane"], pc.get("id", "flight")))
        if w["exit"]["kind"] == "stairwell":
            wx0, wx1, wz0, wz1 = w["rect"]
            for (x, z) in ((wx0 - 0.1, (wz0 + wz1) / 2.0 - 3.0), ((wx0 + wx1) / 2.0, wz0 - 0.1), (wx1 + 0.1, wz0 + 3.0)):
                n_w += 1
                if not _solid_at(x, w["exit"]["y"] + 0.8, z):
                    bad.append("well %s opening in %s's floor open at (%.1f, %.1f)" % (h["id"], w["exit"]["to"], x, z))
    for cb in COURT_BRIDGES:
        f, m = cb["face"], cb["m"]
        d = _LEDGE_BY_ID[cb["from"]]["depth"]
        for r in (E[f][m] - d - 0.1, E[f][m] + 0.1):
            x, z = to_xz(f, (cb["a"][0] + cb["a"][1]) / 2.0, r)
            n_w += 1
            if not _solid_at(x, LV[m] + 0.8, z):
                bad.append("%s open at its side" % cb["id"])
    say("round 6, rails as solid pieces (%d): the wells' voids and openings and the court bridges' sides, %d probes: %s"
        % (len(RAIL_PIECES), n_w, "OK" if not bad else "FAIL %s" % bad[:4]))
    ok &= not bad
    return ok


def _validate_round5(say):
    ok = True
    # ---- the base, the slopes, the site ------------------------------------------------------
    sl = [f for f in FACES if abs(slope_deg(f) - SLOPES_ROUND4[PRESET][f]) > 3.0]
    say("round 5, slopes within 3 deg of round 4: S %.2f, W %.2f, N %.2f, E %.2f (round 4 %s): %s"
        % (slope_deg("S"), slope_deg("W"), slope_deg("N"), slope_deg("E"),
           "/".join("%.2f" % SLOPES_ROUND4[PRESET][f] for f in FACES), "OK" if not sl else "FAIL %s" % sl))
    ok &= not sl
    # ---- the crown -----------------------------------------------------------------------------
    cb = []
    t, tt = TEMPLE["rect"], TEMPLE["rect_top"]
    w = t[1] - t[0]
    if w < CROWN_MIN_W[PRESET] - 1e-6:
        cb.append("guild hall %.0f m < %.0f" % (w, CROWN_MIN_W[PRESET]))
    if PRESET in ("mid", "broad") and SIGN_H < 16.0 - 1e-6:
        cb.append("letters %.1f m < 16" % SIGN_H)
    bat = math.degrees(math.atan2(TEMPLE_BATTER, TEMPLE["y1"] - GUILD_SILL))
    area0 = (t[1] - t[0]) * (t[3] - t[2])
    area1 = (tt[1] - tt[0]) * (tt[3] - tt[2])
    if not (3.0 <= bat <= 8.0) or area1 < 0.75 * area0 or (TEMPLE["y1"] - GUILD_SILL) > 0.6 * w:
        cb.append("not a blunt battered block (batter %.1f deg, roof %.0f%% of the base, height/width %.2f)"
                  % (bat, 100 * area1 / area0, (TEMPLE["y1"] - GUILD_SILL) / w))
    dd, sh, ck, pt = TEMPLE["door"], TEMPLE["shell"], TEMPLE["clock"], TEMPLE["portal"]["rect"]
    if dd["y"][1] - dd["y"][0] < 14.0 or abs(sum(dd["x"])) > 1e-6:
        cb.append("door not tall or not on the axis")
    if not (pt[0] <= -sh["r"] and sh["r"] <= pt[1] and pt[3] >= TEMPLE_FRONT - 1e-6):
        cb.append("door, shell and clock not on the frontispiece")
    st_ = TEMPLE["steps"]
    if (st_["rect"][1] - st_["rect"][0]) < 0.9 * w or not (RISER_MIN - 1e-6 <= st_["riser"] <= RISER_MAX + 1e-6) or \
            st_.get("risers_per_flight", st_["risers"]) > MAX_RISERS or \
            abs(st_["risers"] * st_["riser"] - (GUILD_SILL - 568.0)) > 0.01:
        cb.append("the steps are not broad or do not reach the sill")
    hv = {k: _clock_hidden(v) for k, v in _clock_views().items()}
    for k, v in hv.items():
        if v >= 0.3:
            cb.append("clock %.1f m hidden from %s" % (v, k))
    # round 6 (check 4, defect 9): the door's visible share of its height from the far views (ray march against
    # the mass, the listed solids, the walk pieces and the shell). The summit edge hides everything near the summit
    # deck from a camera below it, the more the further behind the edge; the door stands behind corner 20's 18 m
    # trench strip, the forecourt and the steps, so the floors asserted are what that geometry allows (see report)
    dv = {}
    tris = _shell_tris()
    cams_ = _clock_views()
    for k in ("front", "hero"):
        n_ = 40
        seen_ = sum(1 for i in range(n_) if not _blocked(cams_[k], (0.0, dd["y"][0] + (dd["y"][1] - dd["y"][0]) *
                                                                   (i + 0.5) / n_, dd["z"] + 0.05), tris=tris))
        dv[k] = seen_ / n_
        if dv[k] < DOOR_SEEN_MIN[k] - 1e-9:
            cb.append("door %.0f%% seen from %s (at least %.0f%%)" % (100 * dv[k], k, 100 * DOOR_SEEN_MIN[k]))
    say("round 6, the crown's door %.0f x %.0f m (sill %.1f, %d steps in %d flights): seen from front %.0f%% (at least "
        "%.0f%%), from hero %.0f%% (at least %.0f%%) of its height; the clock is whole from every view: %s"
        % (dd["x"][1] - dd["x"][0], dd["y"][1] - dd["y"][0], dd["y"][0], GUILD_RISERS, GUILD_FLIGHTS,
           100 * dv["front"], 100 * DOOR_SEEN_MIN["front"], 100 * dv["hero"], 100 * DOOR_SEEN_MIN["hero"],
           "OK" if dv["front"] >= DOOR_SEEN_MIN["front"] - 1e-9 and dv["hero"] >= DOOR_SEEN_MIN["hero"] - 1e-9
           else "FAIL"))
    say("round 5, the crown: guild hall %.0f x %.0f m (at least %.0f), battered %.1f deg to a flat roof at %.1f (%.0f%% "
        "of the base), frontispiece %.0f m wide with a %.1f m lit door, shell r %.0f m (relief, rim %.1f m proud), "
        "clock r %.1f m at %.1f; GARDENS %.1f m, THE %.1f m, letters to %.1f; %d broad steps %.0f m wide; clock hidden "
        "height %s: %s"
        % (w, t[3] - t[2], CROWN_MIN_W[PRESET], bat, TEMPLE["y1"], 100 * area1 / area0, pt[1] - pt[0],
           dd["y"][1] - dd["y"][0], sh["r"], sh["proj"], ck["r"], ck["y"], SIGN_H, SIGN_THE_H, SIGNS[0]["top_y"],
           st_["risers"], st_["rect"][1] - st_["rect"][0], ", ".join("%s %.1f m" % kv for kv in hv.items()),
           "OK" if not cb else "FAIL %s" % cb))
    ok &= not cb
    # ---- the top lap's last flight is hidden from the south --------------------------------------
    s20 = STRIPS[20]
    fl = s20["flight"]
    seen = Counter()
    npts = 0
    for k, eye in ((k, tuple(MODEL["cameras"][k]["pos"])) for k in ("front", "hero", "place", "place_alt")):
        a = fl["a0"] + 1.0
        while a <= fl["a1"] - 1.0:
            for r in (s20["r"][0] + 2.0, s20["r"][0] + 8.0, s20["r"][0] + 14.0):
                x, z = to_xz("S", a, r)
                y = stair_height(s20["stair"], fl["y0"], a - fl["a0"]) + 0.05
                npts += 1
                if not _blocked(eye, (x, y, z)):
                    seen[k] += 1
            a += 4.0
    rk = not seen and fl.get("screened")
    say("round 5, the top lap's last flight (corner 20, %.0f m) runs in a trench behind a screen wall to %.1f: %d of "
        "%d sample points on it seen from the front, hero, place and place_alt cameras: %s"
        % (s20["stair"]["length"], fl["trench"]["screen"]["parapet_y"], sum(seen.values()), npts,
           "OK" if rk else "FAIL %s" % dict(seen)))
    ok &= rk
    # ---- the summit is filled and walkable -----------------------------------------------------------
    L = SUMMIT_LAYOUT
    x0, z0, nx, nz = L["grid"]
    occ = L["occ"]
    open_ = [[occ[i][j] in (None, "path", "lookout") for j in range(nz)] for i in range(nx)]
    big = _largest_open_square(open_)
    walk = [[occ[i][j] in (None, "path", "lookout", "pad", "piece") for j in range(nz)] for i in range(nx)]
    for q in SUMMIT_GARDEN:                         # the pieces themselves are not walked (their 2 m rings are)
        rc = q["rect"]
        for i in range(max(0, int(rc[0] - x0)), min(nx, int(math.ceil(rc[1] - x0)))):
            for j in range(max(0, int(rc[2] - z0)), min(nz, int(math.ceil(rc[3] - z0)))):
                walk[i][j] = False
    clear = [[walk[i][j] and all(0 <= i + di < nx and 0 <= j + dj < nz and walk[i + di][j + dj]
                                 for di in (-1, 0, 1) for dj in (-1, 0, 1)) for j in range(nz)] for i in range(nx)]

    def cell(x, z):
        return (int(math.floor(x - x0)), int(math.floor(z - z0)))
    st0 = cell(_c20x[0] - 3.0, ZS - SUMMIT_EDGE + 3.0)
    seen_c = {st0} if clear[st0[0]][st0[1]] else set()
    todo = list(seen_c)
    while todo:
        i, j = todo.pop()
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (i + di, j + dj)
            if 0 <= q[0] < nx and 0 <= q[1] < nz and q not in seen_c and clear[q[0]][q[1]]:
                seen_c.add(q)
                todo.append(q)
    tg = {"the lookout": ((LOOKOUT["rect"][0] + LOOKOUT["rect"][1]) / 2.0, ZS - 4.0),
          "the bar's door": (BAR["rect"][1] + 2.0, (BAR["rect"][2] + BAR["rect"][3]) / 2.0)}
    for b in BERTHS:
        if b["floor"] == "SUMMIT_S":
            tg[b["id"]] = ((b["rect"][0] + b["rect"][1]) / 2.0, (b["rect"][2] + b["rect"][3]) / 2.0)
    miss = [k for k, (x, z) in tg.items() if cell(x, z) not in seen_c]
    # the guild steps: some stretch of their foot (1.5 m out from the bottom riser, inside their width) is reached
    gst = TEMPLE["steps"]["rect"]
    jf = cell(0.0, gst[3] + 1.5)[1]
    foot = [i for i in range(nx) if gst[0] + 1 <= x0 + i + 0.5 <= gst[1] - 1 and (i, jf) in seen_c]
    if not foot:
        miss.append("the guild steps")
    tg = dict([("the guild steps (%d m of their foot)" % len(foot), None)] + list(tg.items()))
    kinds = Counter(q["kind"] for q in SUMMIT_GARDEN)
    sf = big <= 18 and not miss and kinds["tea pavilion"] == 1 and kinds["basin"] >= 2 and kinds["fan-palm bed"] >= 6
    say("round 5, the summit garden: %s; largest empty square of open deck %d m (at most 18); from the trench head a "
        "3 m clear way reaches %s: %s"
        % (", ".join("%d %s" % (v, k) for k, v in sorted(kinds.items())), big, ", ".join(tg),
           "OK" if sf else "FAIL (missing %s)" % miss))
    ok &= sf
    l5 = [q for q in SHOPS if q["lap"] == 5]
    l5ok = len(l5) >= 3 and len(set(q["floor"] for q in l5)) >= 3
    say("round 5, lap 5 has a life of its own: %d small pavilions and kiosks on %d of its 4 streets (%s): %s"
        % (len(l5), len(set(q["floor"] for q in l5)), ", ".join(sorted(set(q["kind"] for q in l5))),
           "OK" if l5ok else "FAIL"))
    ok &= l5ok
    # ---- leftovers: lift walls, haunches ---------------------------------------------------------
    lw = []
    gaps_ = []
    for i, h in enumerate(HALLS):
        lx = h["lift_at"][0]
        slot = (lx - 1.7, lx + 1.7)
        others = []
        if i + 1 < len(HALLS):
            n_ = HALLS[i + 1]
            others += [("%s's lift court" % n_["id"], n_["lift_court"]["rect"]),
                       ("%s's light court" % n_["id"], n_["light_court"]["rect"])]
        else:
            others.append(("the summit lift bay", (SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], 0, 0)))
        for nm, rc in others:
            g = max(rc[0] - slot[1], slot[0] - rc[1])
            gaps_.append(g)
            if g < LIFT_WALL - 1e-6:
                lw.append("LIFT_%s %.1f m from %s" % (h["id"], g, nm))
    say("round 5, each hall lift's overrun and top door keep at least %.0f m of wall to the open court slots above "
        "(smallest %.1f m): %s" % (LIFT_WALL, min(gaps_), "OK" if not lw else "FAIL %s" % lw))
    ok &= not lw
    hb = []
    for h in HALLS:
        R = (h["x"][1] - h["x"][0]) / 2.0
        sp = h["gable"]["spring_y"]
        for shd in h["shoulders"]:
            inner = min(abs(shd["rect"][0]), abs(shd["rect"][1]))
            if inner > _arch_w(R, sp, shd["y1"]) + 0.01:
                hb.append("%s shoulder at %.1f leaves a wedge outside the arch" % (h["id"], shd["y0"]))
            if _arch_w(R, sp, shd["y0"]) - inner > SHOULDER_INTRUDE_MAX + 1e-6:
                hb.append("%s shoulder at %.1f stands %.2f m inside the arch" % (h["id"], shd["y0"],
                                                                                  _arch_w(R, sp, shd["y0"]) - inner))
            # round 6: just outside the arch line under the slice's top, along the whole depth, is solid (no leak)
            sg = 1.0 if shd["rect"][0] >= 0 else -1.0
            yy = shd["y1"] - 0.05
            xx = sg * (_arch_w(R, sp, yy) + 0.05)
            zz = shd["rect"][2] + 0.05
            while zz <= shd["rect"][3] - 0.05 + 1e-9:
                if not _solid_at(xx, yy, zz):
                    hb.append("%s haunch leak at x %.2f y %.2f z %.2f" % (h["id"], xx, yy, zz))
                    break
                zz += 0.5
        # the half-round's glass has no concrete behind it: 0.3 m behind the glass every point is air
        for yi in range(1, 12):
            yy = sp + R * yi / 12.0
            wv = _arch_w(R, sp, yy)
            for xi in range(-6, 7):
                xx = wv * xi / 6.5
                if abs(xx) < 14.5 and h["id"] == "A" and RAILWAY and PORTAL["y"][0] - 1 <= yy <= PORTAL["y"][1] + 3.5:
                    continue
                if _solid_at(xx, yy, h["z_front"] - 0.3):
                    hb.append("%s glass on concrete at x %.1f y %.1f" % (h["id"], xx, yy))
                    break
    say("round 6, the haunches: the shoulders' slices (%s) meet the arch line at their tops (at most %.1f m inside "
        "it at their feet), so no wedge of air leaks past them from the back wall to the glass, and the half-round "
        "glass has air behind it 0.3 m in: %s"
        % ("/".join(str(len(h["shoulders"])) for h in HALLS), SHOULDER_INTRUDE_MAX, "OK" if not hb else "FAIL %s" % hb[:4]))
    ok &= not hb
    # ---- the railway switch ---------------------------------------------------------------------
    rb = []
    hA = HALLS[0]
    ids = [q["id"] for q in RAILWAY_PIECES]
    for need in ("VIADUCT_DECK", "VIADUCT_PIERS", "VIADUCT_ARCHES", "PORTAL", "PLATFORMS_OUT", "TRAIN", "BUFFERS",
                 "TRACK", "SIGN_HALT"):
        if need not in ids:
            rb.append("%s not listed" % need)
    if MODEL["railway"]["default"] is not False:
        rb.append("default not off")
    if any(q["id"] == "FOOTBRIDGE_L4" for q in RAILWAY_PIECES) or BRIDGES[4]["railway"]:
        rb.append("the footbridge is marked as a railway piece")
    if not SIGNS[2].get("railway"):
        rb.append("the halt sign is not marked")
    rail_solids = [t["id"] for t in SOLIDS if t["id"].startswith(("VIADUCT", "PIER", "PORTAL", "TRAIN"))]
    if rail_solids:
        rb.append("railway pieces among the solids: %s" % rail_solids[:3])
    # railway OFF: the front whole (no opening), its doors at street level, the galleries inside the glass on columns
    off_panels = _hall_front_panels(hA, railway=False)
    gaps_off = _front_gaps(hA, off_panels)
    if gaps_off:
        rb.append("off: hall A's front has an opening (%s)" % gaps_off[:2])
    if abs(hA["y0"] - STRIPS[4]["y"]) > 1e-6 or not all(hA["x"][0] < d_ < hA["x"][1] for d_ in hA["doors"]):
        rb.append("off: hall A's doors not at street level")
    go = HALT["galleries_off"]
    if go["z"][1] > hA["z_front"] - 0.5 + 1e-6:
        rb.append("off: the galleries run out through the glass")
    for xa, xb in go["platforms"]:
        cols = sorted(set(c["rect"][2] for c in GALLERY_COLUMNS if c["rect"][0] < xb and c["rect"][1] > xa))
        sup = [HALT["z_back"]] + cols + [go["z"][1]]
        if max(b - a for a, b in zip(sup[:-1], sup[1:])) > 12.5:
            rb.append("off: gallery x %.1f..%.1f spans more than 12.5 m" % (xa, xb))
        n_in = [c for c in GALLERY_COLUMNS if c["rect"][0] < xb and c["rect"][1] > xa]
        if not any(c["rect"][0] < (xa + xb) / 2.0 for c in n_in) or not any(c["rect"][1] > (xa + xb) / 2.0 for c in n_in):
            rb.append("off: gallery x %.1f..%.1f has no columns on both edges" % (xa, xb))
    for c in GALLERY_COLUMNS:
        if c["rect"][1] > -6.0 and c["rect"][0] < 6.0:
            rb.append("a gallery column stands in the deck's width")
    # the footbridge on its own piers in both states
    fb = BRIDGES[4]
    sup = [fb["rect"][2]] + [q["z"] for q in FOOTBRIDGE_PIERS] + [fb["rect"][3]]
    fspans = [b - a for a, b in zip(sup[:-1], sup[1:])]
    fspan = max(fspans)
    for i_, sp_ in enumerate(fspans):
        lim = FB_END_SPAN_MAX if i_ == len(fspans) - 1 else VIADUCT_SPAN
        if sp_ > lim + 1e-6:
            rb.append("footbridge span %.0f m" % sp_)
    for fa in fb["arches"]:
        if fa["span"] > VIADUCT_SPAN + 1e-6 and fa["crown_y"] - fa["spring_y"] < FB_END_RISE * fa["span"] - 0.05:
            rb.append("footbridge end arch too flat")
    # round 6 (check 4, defect 11): every footbridge pier stands on the model's solid ground
    for q in FOOTBRIDGE_PIERS:
        for xx in (q["x"][0] + 0.2, q["x"][1] - 0.2):
            for zz in (q["z_range"][0] + 0.2, q["z_range"][1] - 0.2):
                if not _solid_at(xx, q["y0"] - 0.5, zz):
                    rb.append("%s stands on nothing at (%.1f, %.1f)" % (q["id"], xx, zz))
    for q in FOOTBRIDGE_PIERS:
        for lo, hi, nm in PIER_BANS:
            if q["z_range"][1] > lo and q["z_range"][0] < hi:
                rb.append("%s stands in %s" % (q["id"], nm))
        if q["y1"] > fb["y"] - fb["beam"] + 1e-6 or q["y0"] >= q["y1"]:
            rb.append("%s does not carry the deck" % q["id"])
    # railway ON: the portal takes both platforms, the parts outside the glass rest on the portal frame and frame 1
    if HALT["out_front"] > 0:
        for xa, xb in HALT["platforms"]:
            if xa < PORTAL["x"][0] - 1e-6 or xb > PORTAL["x"][1] + 1e-6:
                rb.append("on: platform outside the portal")
        f1 = [p for p in PIERS if p["kind"] == "frame"][0]
        if not (f1["z_range"][0] <= HALT["z_platform"][1] <= f1["z_range"][1]):
            rb.append("on: the platform ends do not rest on frame 1")
        if not (f1["legs"][0][0] <= -12.0 and f1["legs"][1][1] >= 12.0):
            rb.append("on: frame 1 narrower than the platforms")
    on_panels = _hall_front_panels(hA, railway=True)
    gaps_on = _front_gaps(hA, on_panels)
    if not gaps_on or any(not (PORTAL["x"][0] - 1e-6 <= g[0] and g[1] <= PORTAL["x"][1] + 1e-6) for g in gaps_on):
        rb.append("on: the only opening in hall A's front is not the portal (%s)" % gaps_on[:2])
    say("round 5, the railway switch (default %s, now %s): %d pieces listed (%s); off: hall A's half-round front "
        "whole, doors at 244, two palm galleries to z %.1f inside the glass on %d columns; footbridge on its own %d "
        "piers in both states (spans up to %.0f m); on: the portal takes both platforms, their ends rest on frame 1: %s"
        % ("on" if RAILWAY_DEFAULT else "off", "on" if RAILWAY else "off", len(RAILWAY_PIECES), ", ".join(ids),
           go["z"][1], len(GALLERY_COLUMNS), len(FOOTBRIDGE_PIERS), fspan, "OK" if not rb else "FAIL %s" % rb[:4]))
    ok &= not rb
    # ---- the viaduct is masonry with arches ------------------------------------------------------
    vb = []
    dk = VIADUCT["deck"]
    if abs(dk["x"][1] - dk["x"][0] - 12.0) > 1e-6 or abs(dk["y"][1] - 262.4) > 1e-6:
        vb.append("deck not 12 m at 262.4")
    sup = sorted(PIERS, key=lambda p: p["z"])
    cc = max(b["z"] - a["z"] for a, b in zip(sup[:-1], sup[1:]))
    if cc > VIADUCT_SPAN + 1e-6:
        vb.append("pier spacing %.0f m" % cc)
    if len([p for p in PIERS if p["z"] > hA["z_front"]]) > 0.5 * len([p for p in PIERS]) + 12:
        vb.append("too many piers")
    for p in PIERS:
        if p["z_range"][1] - p["z_range"][0] < 4.0 - 1e-6:
            vb.append("pier at z %.0f thinner than 4 m" % p["z"])
        for xa, xb in p["legs"]:
            if xb - xa < 3.0 - 1e-6:
                vb.append("pier leg at z %.0f under 3 m" % p["z"])
            if p["z"] > hA["z_front"] and p["z_range"][0] < fb["rect"][3] and xa < fb["rect"][1] and xb > fb["rect"][0]:
                vb.append("pier at z %.0f in the L4 footway" % p["z"])
        if p["z"] > hA["z_front"]:
            for lo, hi, nm in PIER_BANS:
                if p["z_range"][1] > lo and p["z_range"][0] < hi:
                    vb.append("pier at z %.0f in %s" % (p["z"], nm))
        if p["kind"] == "frame" and p["crosshead"][2] < LAYERS[4] + CLEAR_OPEN:
            vb.append("frame head at z %.0f less than 5.5 m over the footway" % p["z"])
    n_arch = 0
    for a in VIADUCT["arches"]:
        if a["kind"] == "girder":
            continue
        n_arch += 1
        if not (a["spring_y"] < a["crown_y"] < dk["y"][0]):
            vb.append("arch at z %.0f has no spandrel" % a["z"][0])
        over_fb = a["z"][1] > fb["rect"][2] and a["z"][0] < fb["rect"][3]
        if over_fb and a["spring_y"] < LAYERS[4] + CLEAR_OPEN:
            vb.append("arch at z %.0f less than 5.5 m over the footway" % a["z"][0])
        if a["kind"] == "round" and abs((a["crown_y"] - a["spring_y"]) - a["span"] / 2.0) > 0.05:
            vb.append("round arch at z %.0f not a half circle" % a["z"][0])
    girders = [a for a in VIADUCT["arches"] if a["kind"] == "girder"]
    if len(girders) != 1 or not (girders[0]["z"][0] < hA["z_front"] < girders[0]["z"][1]):
        vb.append("the span through the portal is not the one girder")
    say("round 5, the viaduct is masonry: deck 12 m at 262.4 with a parapet to %.1f; %d broad piers and frames (4-6 m "
        "deep, legs 3 m or more; at most %.0f m apart), %d arches (segmental from %.0f over the footbridge, round in "
        "the canyon, crowns %.1f with solid spandrels) and one girder over the L4 street; nothing in a street, the "
        "ring or the footway: %s"
        % (VIADUCT_PARAPET, len(PIERS), cc, n_arch, VIADUCT_SPRING, VIADUCT_CROWN, "OK" if not vb else "FAIL %s" % vb[:4]))
    ok &= not vb
    return ok


def validate(verbose=True):
    say = print if verbose else (lambda *a, **k: None)
    ok = True
    fp = MODEL["footprint"]
    say("=" * 100)
    say("THE SPIRAL with fine steps - preset %s (%s)" % (PRESET.upper(), P["note"]))
    say("=" * 100)
    say("base %.0f x %.0f m (x by z) at L2, foot %.0f x %.0f; summit %.0f x %.0f at L8; street %.0f m, batter %.2f m"
        % (2 * EX, 2 * EZ, 2 * (EX + FOOT), 2 * (EZ + FOOT), fp["summit_m"][0], fp["summit_m"][1], D, BATTER))
    say("ledges: S %.2f, W/E %.2f, N %.2f m; slopes S %.1f, W/E %.1f, N %.1f deg; %d treads per face L2-L8"
        % (LEDGE["S"], LEDGE["W"], LEDGE["N"], slope_deg("S"), slope_deg("W"), slope_deg("N"), M_TOP))
    # ---- site and height --------------------------------------------------------------------
    fx = MODEL["site"]["foot_world"]
    site_ok = fx["x"][0] >= -285 and fx["x"][1] <= 585 and fx["d"][0] >= 500 and fx["d"][1] <= 1215
    say("site fit: foot world x %.1f..%.1f (site -285..585), d %.1f..%.1f (site 500..1215): %s"
        % (fx["x"][0], fx["x"][1], fx["d"][0], fx["d"][1], "OK" if site_ok else "FAIL"))
    ok &= site_ok
    # round 6 (check 4, defect 7): the lift towers, their galleries and the tower bridges fit the site as well
    tw_out = []
    tw_x = []
    for nm, rc in ([(t["id"], t["rect"]) for t in TOWERS] +
                   [(f_["id"], rc_) for f_ in FLOORS if "_GAL_" in f_["id"] for rc_ in f_["rects"]] +
                   [(b["id"], b["rect"]) for b in BRIDGES if b["id"] in ("TOWER_BRIDGE", "SW_STUB", "HIGH_BRIDGE",
                                                                         "E_STUB")]):
        wx0, wx1 = rc[0] + SITE_WORLD[0], rc[1] + SITE_WORLD[0]
        wd0, wd1 = SITE_WORLD[1] - rc[3], SITE_WORLD[1] - rc[2]
        tw_x += [wx0, wx1]
        if wx0 < -285 - 1e-6 or wx1 > 585 + 1e-6 or wd0 < 500 - 1e-6 or wd1 > 1215 + 1e-6:
            tw_out.append("%s world x %.1f..%.1f d %.1f..%.1f" % (nm, wx0, wx1, wd0, wd1))
    say("site fit of the lift towers, their galleries and bridges: world x %.1f..%.1f (site -285..585): %s"
        % (min(tw_x), max(tw_x), "OK" if not tw_out else "FAIL %s" % tw_out[:4]))
    ok &= not tw_out
    # round 6 (check 4, defect 8): each tower bridge meets its gallery edge to edge at the gallery's level, and the
    # lift door is on that gallery's edge against the tower (geometry, not a declared edge)
    tb = []
    for b in BRIDGES:
        if b["id"] not in ("TOWER_BRIDGE", "SW_STUB", "HIGH_BRIDGE", "E_STUB"):
            continue
        g = FLOOR_BY_ID[b["from"]]
        grc = g["rects"][0]
        touch = (abs(b["rect"][0] - grc[1]) < 0.01 or abs(b["rect"][1] - grc[0]) < 0.01) and \
            b["rect"][2] >= grc[2] - 0.01 and b["rect"][3] <= grc[3] + 0.01 and abs(g["y"] - b["y"]) < 0.01
        if not touch:
            tb.append("%s does not meet %s" % (b["id"], b["from"]))
        lf = [l_ for l_ in LIFTS if any(st["floor"] == b["from"] for st in l_["stops"])][0]
        ax, az = lf["at"]
        if not (grc[0] - 0.01 <= ax <= grc[1] + 0.01 and grc[2] <= az <= grc[3]) or \
                not _floor_has(b["from"], ax + lf["normal"][0] * 1.0, az + lf["normal"][1] * 1.0):
            tb.append("%s's door is not on %s" % (lf["id"], b["from"]))
    say("tower bridges meet their galleries edge to edge on the bridge side of each tower, where the lift doors are: "
        "%s" % ("OK" if not tb else "FAIL %s" % tb))
    ok &= not tb
    top = max([t["y1"] for t in SOLIDS] + [LV[-1]])
    sign_top = SIGNS[0]["top_y"]
    say("height cap: summit platform %.0f (L8 568), highest solid %.1f (cap 625), sign letters to %.1f "
        "(cap 645): %s" % (LV[-1], top, sign_top,
                           "OK" if abs(LV[-1] - 568) < 1e-6 and top <= 625.0 and sign_top <= 645.0 else "FAIL"))
    ok &= abs(LV[-1] - 568) < 1e-6 and top <= 625.0 and sign_top <= 645.0
    closes = all(E[f][M_TOP] > 20.0 for f in FACES)
    say("profiles close (summit edge > 20 m from the centre on every face): %s" % ("OK" if closes else "FAIL"))
    ok &= closes
    # ---- street levels ----------------------------------------------------------------------
    want = [144, 169, 194, 219, 244, 262, 280, 298, 316, 340, 364, 388, 412, 429, 446, 463, 480, 502, 524, 546, 568]
    lv_ok = all(abs(STRIPS[k]["y"] - want[k]) < 0.01 for k in range(21))
    say("street levels S0..S19 + summit = %s: %s" % ("/".join("%.0f" % s["y"] for s in STRIPS), "OK" if lv_ok else "FAIL"))
    ok &= lv_ok
    # ---- reachability -----------------------------------------------------------------------
    ids = [f["id"] for f in FLOORS]
    adj = {i: set() for i in ids + ["CITY_E1F1"]}

    def link(a, b):
        adj.setdefault(a, set()).add(b)
        adj.setdefault(b, set()).add(a)
    for st in STAIRS:
        link(st["from"], st["to"])
    for lf in LIFTS:
        link(lf["stops"][0]["floor"], lf["stops"][1]["floor"])
    for b in BRIDGES:
        if b["from"] in adj and b["to"] in adj:
            link(b["from"], b["to"])
    for h in HALLS:
        link("HALL_" + h["id"], h["strip"])
    link("HALT", "HALL_A")
    link("LOOKOUT", "SUMMIT_S")
    for b in BERTHS:
        if b["floor"] == "S9":
            link(b["id"], "S9")
    seen, dq = {"HALT"}, deque(["HALT"])
    while dq:
        a = dq.popleft()
        for b in adj[a]:
            if b not in seen:
                seen.add(b)
                dq.append(b)
    miss = [i for i in ids if i not in seen]
    say("reachability from the halt: %d of %d public floors%s" % (len(ids) - len(miss), len(ids),
                                                                  "" if not miss else "; MISSING %s" % miss))
    ok &= not miss
    # ---- flights ----------------------------------------------------------------------------
    bad = []
    nfl = Counter()
    for st in STAIRS:
        nfl[st["kind"]] += st["flights"]
        lim = 28.0 if st["kind"] == "core" else 24.01
        if st["slope_deg"] > lim or st["risers_per_flight"] > MAX_RISERS or st["landing"] < 3.0 - 1e-6:
            bad.append(st["id"])
        if st["kind"] in ("corner", "band", "halt", "palm well") and st["landing"] < LANDING - 1e-6:
            bad.append(st["id"])
    say("flights: %d groups, %d flights; main flights <= 24 deg, cores <= 28 deg, <= 18 risers of 0.15, landings "
        ">= 3.5 m: %s" % (len(STAIRS), sum(nfl.values()), "OK" if not bad else "FAIL %s" % bad[:6]))
    ok &= not bad
    say("   by kind: %s" % ", ".join("%s %d" % kv for kv in sorted(nfl.items())))
    wide = [s["id"] for s in STAIRS if s["kind"] in ("corner",) and s["width"] < 16.0] + \
           [s["id"] for s in STAIRS if s["kind"] in ("band", "halt") and s["width"] < 6.0]
    say("stair widths: corner blocks 16 m, bands %.0f m (two %.0f m lanes), halt stair 2 x 6 m: %s"
        % (BAND_W, BAND_LANE, "OK" if not wide else "FAIL %s" % wide))
    ok &= not wide
    fit = []
    for s in STRIPS:
        fl = s["flight"]
        if fl["r_out"] - s["r"][0] < STAIR_W + SIDE_WALL - 0.05:
            fit.append(s["id"])
        if s["k"] < 20 and s["level_length"] < D + 20.0:
            fit.append(s["id"] + " (short)")
    say("corner blocks fit their notch (16 m stair + 1.1 m wall) and leave a level street: %s"
        % ("OK" if not fit else "FAIL %s" % fit))
    ok &= not fit
    sw_ok = STAIR_W <= D + 1e-6
    say("corner flights land whole on the street (flight %.0f m <= street %.0f m): %s"
        % (STAIR_W, D, "OK" if sw_ok else "FAIL"))
    ok &= sw_ok
    # ---- stair bands: stop at every street they cross, never meet a corner notch ---------------
    bb = []
    for b in BAND_RUNS:
        f, lo, hi, cc = b["face"], b["foot"]["level"], b["head"]["level"], b["a"]
        for k in FACE_STREETS[f]:
            ms = m_street(k)
            if not (lo <= ms <= hi):
                continue
            s = STRIPS[k]
            if "S%d" % k not in b["stops"]:
                bb.append("%s passes %s without a stop" % (b["id"], s["id"]))
            if not (s["a_level"] + BAND_CLEAR <= cc - BAND_W / 2.0 and cc + BAND_W / 2.0 <= s["a"][1] - D - BAND_CLEAR):
                bb.append("%s outside %s's level part" % (b["id"], s["id"]))
        if hi + 1 < NM and is_street(f, hi + 1):
            bb.append("%s has its head right under a street" % b["id"])
        if b["kind"] == "band" and not (lo in _face_levels(f) and hi in _face_levels(f)):
            bb.append("%s does not run street to street" % b["id"])
        if b["kind"] == "link" and not (lo in _face_levels(f) or hi in _face_levels(f)):
            bb.append("%s (a link) meets no street" % b["id"])
        if b["kind"] == "ledge link" and not (f == "S" and cc + BAND_W / 2.0 <= 0.0):
            bb.append("%s joins two ledges but is not the south face's east band of its lap" % b["id"])
        # 6 m clear of every other cut on the tiers it cuts and on its head tier
        for d in CUTS:
            if d["face"] != f or d["id"] == b["id"]:
                continue
            if d["m1"] < lo or d["m0"] > hi:
                continue
            gap = 0.0 if d["kind"] != "band" else 0.0
            if min(cc + BAND_W / 2.0, d["a1"]) > max(cc - BAND_W / 2.0, d["a0"]) - BAND_CLEAR + gap:
                bb.append("%s within %.0f m of %s" % (b["id"], BAND_CLEAR, d["id"]))
    say("stair bands: %d stacks (%d bands street to street, %d links), each stops on every street it crosses "
        "inside its level part; none comes within %.0f m of a corner notch, hall, halt, bay or other band on a "
        "shared tier: %s" % (len(BAND_RUNS), sum(1 for b in BAND_RUNS if b["kind"] == "band"),
                             sum(1 for b in BAND_RUNS if b["kind"] != "band"), BAND_CLEAR,
                             "OK" if not bb else "FAIL %s" % bb[:4]))
    say("   %s" % "; ".join("%s a %.0f: %s..%s" % (b["id"], b["a"], b["foot"]["at"], b["head"]["at"]) for b in BAND_RUNS))
    ok &= not bb
    wells = all(h["well_stair"]["fits"] and h["depth"] >= 24.0 for h in HALLS)
    say("palm-well stairs fit 32 x 24 m in the halls (hall depths %s m): %s"
        % ("/".join("%.0f" % h["depth"] for h in HALLS), "OK" if wells else "FAIL"))
    ok &= wells
    # S-face corner flights clear of the cascade and the halt
    clash = []
    for s in STRIPS:
        if s["face"] != "S" or s["k"] == 0:
            continue
        x_end = -s["flight"]["a1"]
        x_start = -s["flight"]["a0"]
        # the hall and its fins take the tiers under the vault's end level; the lift court the whole lap
        zones = [((h["x"][0] - FIN_T, h["x"][1] + FIN_T), "hall " + h["id"], h["m0"], h["mc"] - 1) for h in HALLS] + \
            [((h["lift_court"]["rect"][0], h["lift_court"]["rect"][1]), "lift court " + h["id"], h["m0"], h["m1"] - 1)
             for h in HALLS] + \
            [((h["light_court"]["rect"][0], h["light_court"]["rect"][1]), "light court " + h["id"], h["m0"],
              h["mc"] - 1) for h in HALLS]
        for (lo, hi), nm, t0, t1 in zones:
            if x_end < hi + 4.0 and x_start > lo - 4.0:
                if not (s["flight"]["m_lo"] <= t1 and s["flight"]["m_hi"] - 1 >= t0):
                    continue
                clash.append((s["id"], nm, round(x_end, 1)))
    say("south corner flights clear of the cascade and the halt: %s" % ("OK" if not clash else "FAIL %s" % clash))
    ok &= not clash
    # ---- promenades ------------------------------------------------------------------------
    narrow = [f["id"] for f in FLOORS if f.get("clear", 0) < 6.0]
    say("promenades >= 6 m clear: %s (street %.0f m = %.1f planter + %.1f clear walk + %.1f arcade; at a band the "
        "street keeps %.1f m)" % ("OK" if not narrow else "FAIL %s" % narrow, D, EDGE_PLANTER, WALK_W, SHOP_DEPTH,
                                  D - max(LEDGE.values()) - BATTER))
    ok &= not narrow and D - max(LEDGE.values()) - BATTER >= 6.0
    # ---- lifts ------------------------------------------------------------------------------
    for lf in LIFTS:
        ax, az = lf["at"]
        nx, nz = lf["normal"]
        tx, tz = -nz, nx
        y0, y1 = lf["stops"][0]["y"], lf["stops"][1]["y"]
        msgs = []
        tower = lf["id"] in ("LIFT_SW", "LIFT_E")
        ys = [y0 + 0.5 + (y1 - 0.5 - y0) * i / 30.0 for i in range(31)]
        for off in (-1.7, 0.0, 1.7):
            for yy in ys:
                bx, bz = ax - nx * 0.8 + tx * off, az - nz * 0.8 + tz * off
                fx_, fz_ = ax + nx * 0.6 + tx * off, az + nz * 0.6 + tz * off
                if not _solid_at(bx, yy, bz):
                    msgs.append("no wall behind at y %.1f" % yy)
                    break
                if y0 + 0.5 < yy < y1 - 3.5 and _solid_at(fx_, yy, fz_):
                    msgs.append("blocked in front at y %.1f" % yy)
                    break
            # plain and vertical: the wall line is the same at the bottom and the top
            if not tower:
                b_lo = _solid_at(ax - nx * 0.25 + tx * off, y0 + 1.0, az - nz * 0.25 + tz * off)
                b_hi = _solid_at(ax - nx * 0.25 + tx * off, y1 - 0.5, az - nz * 0.25 + tz * off)
                if not (b_lo and b_hi):
                    msgs.append("face not vertical")
        for stp in lf["stops"]:
            for dd in (1.0, 5.5):
                if not _floor_has(stp["floor"], ax + nx * dd, az + nz * dd):
                    msgs.append("no floor %.1f m in front at %s" % (dd, stp["floor"]))
        say("lift %-12s two-stop %-22s %5.1f -> %5.1f  %4.1f s  %s: %s"
            % (lf["id"], "/".join(s["floor"] for s in lf["stops"]), y0, y1, lf["travel_s"], lf["face"].split(" (")[0],
               "OK" if not msgs else "FAIL " + "; ".join(sorted(set(msgs))[:3])))
        ok &= not msgs
    # ---- the halt ---------------------------------------------------------------------------
    plat = HALT["z_platform"][1] - HALT["z_buffers"]
    tz0, tz1 = HALT["train"]["z"]
    hA = HALLS[0]
    hmsg = []
    if plat < 60.0:
        hmsg.append("platforms %.1f m" % plat)
    if not (abs(PLAT_Y - 263.5) < 1e-6 and abs(DECK_TOP - 262.4) < 1e-6 and PLAT_EDGE >= 2.2):
        hmsg.append("levels or edge")
    if TRAIN_L > plat or tz1 > HALT["z_platform"][1] + 1e-6 or tz0 < HALT["z_buffers"]:
        hmsg.append("train does not fit")
    if HALT["z_buffers"] < hA["z_back"] - 1e-6 or HALT["z_buffers"] > hA["z_front"]:
        hmsg.append("buffers not inside hall A")
    if HALT["out_front"] > PLAT_OUT + 1e-6:
        hmsg.append("platforms run %.1f m out in front of the glass" % HALT["out_front"])
    if abs(sum(hA["x"]) / 2.0 - TRACK_X) > 1e-6 or not (hA["x"][0] < HALT_X[0] and HALT_X[1] < hA["x"][1]):
        hmsg.append("track not on hall A's axis")
    # where the platforms run out in front of the glass, the portal takes their whole width (frame outside them)
    if HALT["out_front"] > 1e-6:
        for xa, xb in HALT["platforms"]:
            if xa < PORTAL["x"][0] - 1e-6 or xb > PORTAL["x"][1] + 1e-6:
                hmsg.append("platform x %.1f..%.1f crosses the glass outside the portal" % (xa, xb))
    halt_ok = not hmsg
    say("halt in hall A: platforms %.0f m long at y %.1f (deck %.1f), edge %.1f m off the track, train %.0f m fits, "
        "buffers at z %.1f (hall A's back wall %.1f, glass %.1f), platforms %.1f m out in front of the glass "
        "(at most %.0f) through the portal: %s" % (plat, PLAT_Y, DECK_TOP, PLAT_EDGE, TRAIN_L, HALT["z_buffers"], hA["z_back"],
                                hA["z_front"], HALT["out_front"], PLAT_OUT, "OK" if halt_ok else "FAIL %s" % hmsg))
    ok &= halt_ok
    # clear space above the deck: nothing solid at x -4..4, y 262.4..269.4 over the train and through the portal
    clr = True
    zs_ = [tz0 + i * (tz1 - tz0) / 12.0 for i in range(13)] + [hA["z_front"] - 0.5, hA["z_front"] + 0.5]
    for zz in zs_:
        for xx in (-4.0, 0.0, 4.0):
            for yy in (263.0, 266.0, 269.3):
                if _solid_at(xx, yy, zz):
                    clr = False
    po = HALT["portal"]
    if not (po["x"][0] <= -4.0 and po["x"][1] >= 4.0 and po["y"][0] <= DECK_TOP and po["y"][1] >= DECK_TOP + 7.0):
        clr = False
    # the portal and its frame (1 m sides, 2.2 m head) stand inside the glass, 2 m under the arch at its edges
    _ga = hA["gable"]
    _Ra = (hA["x"][1] - hA["x"][0]) / 2.0
    _edge = max(abs(po["x"][0]), abs(po["x"][1])) + 1.0
    if po["y"][1] + 2.2 + 2.0 > _ga["spring_y"] + math.sqrt(max(0.0, _Ra * _Ra - _edge * _edge)):
        clr = False
    say("halt clear space 8 m wide, 7 m high over the deck along the train and through the portal (x %.1f..%.1f, "
        "y %.1f..%.1f, its frame 2 m under the arch, springing %.0f): %s" % (po["x"][0], po["x"][1], po["y"][0], po["y"][1],
                                                        hA["gable"]["spring_y"], "OK" if clr else "FAIL"))
    ok &= clr
    # stairs and lift of the halt inside hall A, clear of the track, the well and each other
    hs = []
    fr = hA["front_rect"]
    srt = HALT["stair_rect"]
    if not (fr[0] <= srt[0] and srt[1] <= fr[1] and fr[2] <= srt[2] and srt[3] <= fr[3]):
        hs.append("halt stair outside hall A")
    if srt[0] < HALT_X[1] or srt[3] - srt[2] < HALT["stair"]["run_per_flight"] + 2 * LANDING - 0.01 or \
            srt[1] - srt[0] < 12.0:
        hs.append("halt stair footprint")
    wr = hA["well_rect"]
    if not hA["well_stair"]["fits"] or wr[3] > hA["z_back"] - WELL_OFF + 1e-6:
        hs.append("well A is not behind hall A's back wall or does not fit")
    if min(wr[1], srt[1]) > max(wr[0], srt[0]) and min(wr[3], srt[3]) > max(wr[2], srt[2]):
        hs.append("well and stair overlap")
    la = HALT["lift_at"]
    if not (PLAT_EDGE + 1.7 <= la[0] <= 12.0 - 1.7) or abs(la[1] - hA["z_back"]) > 1e-6:
        hs.append("halt lift not in the back wall beside the east platform")
    for p in PIERS:
        if hA["z_front"] - 0.5 < p["z"] < E["S"][hA["m0"]] + 1.5:
            hs.append("pier at z %.0f stands on the L4 street in front of the glass" % p["z"])
        # round 6 (check 4, defect 13): a pier on hall A's floor keeps DOOR_CLEAR of floor behind every door
        if p["z_range"][0] < hA["z_front"] and p["z_range"][1] > hA["z_front"] - DOOR_CLEAR + 1e-6:
            for dx in hA["doors"]:
                for xa, xb in p["legs"]:
                    if xa < dx + 4.0 and xb > dx - 4.0:
                        hs.append("pier at z %.1f stands within %.0f m behind the door at x %.0f"
                                  % (p["z"], DOOR_CLEAR, dx))
    say("halt stairs and lift in hall A: east halt stair %s (%.0f x %.1f m, %d flights), well A %s behind the back "
        "wall (z_back %.1f), halt lift at x %.0f in the back wall; no pier on the L4 street: %s"
        % (str(srt), srt[1] - srt[0], srt[3] - srt[2], HALT["stair"]["flights"], str(wr), hA["z_back"], la[0],
           "OK" if not hs else "FAIL %s" % hs[:3]))
    ok &= not hs
    fb = BRIDGES[4]
    fr = fb["rect"]
    pb = []
    for p in PIERS:
        for xa, xb in p["legs"]:
            if xa < fr[1] and xb > fr[0] and p["z_range"][0] < fr[3] and p["z_range"][1] > fr[2]:
                pb.append("leg at z %.0f in the footway" % p["z"])
        if p["z_range"][1] > EZ - 1.0 and p["z_range"][0] < EZ + FOOT + 2.0:
            pb.append("pier at z %.0f straddles the plinth edge or its battered foot" % p["z"])
        if p["z_range"][1] > fr[2] and p["z_range"][0] < fr[3] and p["crosshead"][2] < fb["y"] + CLEAR_OPEN:
            pb.append("head block too low over the footway")
    lanes = fr[1] - fr[0]
    if lanes < 6.0:
        pb.append("footway %.1f m" % lanes)
    gaps = [b["z"] - a["z"] for a, b in zip(PIERS[:-1], PIERS[1:])]
    say("L4 footbridge (railway data, either state): x %.0f..%.0f, z %.0f..%.0f at y 244; the viaduct's %d piers "
        "and frames (legs at x +-9.5..12.5 over it, spans %.0f..%.0f m centre to centre), none in the footway, head "
        "blocks at least 5.5 m over it: %s"
        % (fr[0], fr[1], fr[2], fr[3], len(PIERS), min(gaps), max(gaps), "OK" if not pb else "FAIL %s" % pb[:3]))
    ok &= not pb
    # ---- hall lifts: heads beside the bridges, landings clear, bridges keep their walk --------
    hb = []
    for h in HALLS:
        lf = [l for l in LIFTS if l["id"] == "LIFT_" + h["id"]][0]
        ax, az = lf["at"]
        for stp in lf["stops"]:
            land = (ax - 1.7, ax + 1.7, az, az + 5.5)
            for t in SOLIDS:
                if t["y0"] < stp["y"] + 2.5 and t["y1"] > stp["y"] + 0.5 and \
                        t["rect"][0] < land[1] and t["rect"][1] > land[0] and t["rect"][2] < land[3] and t["rect"][3] > land[2]:
                    hb.append("%s stands in %s's landing at %s" % (t["id"], lf["id"], stp["floor"]))
        if not all(_solid_at(ax + dx, h["y1"] + 4.5, az - 1.5) for dx in (-1.7, 0.0, 1.7)):
            hb.append("%s's overrun is not inside the riser" % lf["id"])
        br = h["bridge"]["rect"]
        for t in SOLIDS:
            if t["y1"] > h["bridge"]["y"] and t["y0"] < h["bridge"]["y"] + 2.5 and \
                    t["rect"][0] < br[1] - 0.01 and t["rect"][1] > br[0] + 0.01 and t["rect"][2] < br[3] and t["rect"][3] > br[2]:
                hb.append("%s stands on hall %s's bridge" % (t["id"], h["id"]))
        walk = (br[3] - br[2]) - EDGE_PLANTER
        if walk < 6.0:
            hb.append("bridge %s keeps %.1f m" % (h["id"], walk))
    say("hall lifts: in the halls' back walls, overruns inside the riser, 5.5 m landings clear at both stops, "
        "nothing standing on the bridges, which keep "
        "%.1f m of walk: %s" % (D - EDGE_PLANTER, "OK" if not hb else "FAIL %s" % hb[:3]))
    ok &= not hb
    # ---- the cascade: three arched fronts stacked on one axis ---------------------------------
    cb = []
    for i, h in enumerate(HALLS):
        x0, x1 = h["x"]
        g = h["gable"]
        R = (x1 - x0) / 2.0
        if abs((x0 + x1) / 2.0) > 1e-6:
            cb.append("%s off the axis" % h["id"])
        # a half-round (radius = half the width) on straight sides of 4 to 12 m: height = radius + sides
        sd = g["spring_y"] - h["y0"]
        if not (SIDES_MIN - 1e-6 <= sd <= SIDES_MAX + 1e-6) or abs(g["h"] - (R + sd)) > 0.01 or \
                abs(g["w"] - 2 * R) > 0.01:
            cb.append("%s front not a half-round on 4-12 m sides (sides %.1f, height %.1f)" % (h["id"], sd, g["h"]))
        if g["crest_y"] > h["y1"] - 12.0 + 1e-6:
            cb.append("%s crest %.0f less than 12 m under the next street %.0f" % (h["id"], g["crest_y"], h["y1"]))
        if abs(g["spring_y"] - (g["crest_y"] - R)) > 0.01:
            cb.append("%s not a round arch on straight sides" % h["id"])
        if abs(h["vault"]["crest_front"] - h["vault"]["crest_back"]) > 1e-6 or not (h["z_vault"] < h["z_front"]):
            cb.append("%s vault not horizontal or not behind the glass" % h["id"])
        if LV[h["mc"]] > g["crest_y"] + 1e-6 or LV[h["mc"] + 1] <= g["crest_y"]:
            cb.append("%s vault does not end against the tier at its crest" % h["id"])
        # the band above: no cut of any kind opens the tiers mc .. m1-1 over the front's width (plus the fins)
        for c in CUTS:
            if c["face"] != "S" or c["m1"] < h["mc"] or c["m0"] > h["m1"] - 1:
                continue
            lo, hi = -c["a1"], -c["a0"]
            if hi > x0 - FIN_T + 0.01 and lo < x1 + FIN_T - 0.01 and c["id"] not in ("hall" + h["id"],):
                if c["id"] == "court" + h["id"]:
                    continue
                cb.append("%s cuts the band over hall %s" % (c["id"], h["id"]))
            if c["id"] in ("hall" + h["id"], "light" + h["id"]) and c["m1"] >= h["mc"]:
                cb.append("hall %s cut reaches into its band" % h["id"])
        # fins: 4-6 m, proud of the glass, up to the springing
        for fn in h["fins"]:
            w = fn["rect"][1] - fn["rect"][0]
            if not (4.0 <= w <= 6.0) or abs(fn["y1"] - g["spring_y"]) > 0.01 or fn["rect"][3] <= h["z_front"]:
                cb.append("%s fin" % h["id"])
        # nothing solid in front of the glass (the viaduct is not a solid: change B allows it)
        for t in SOLIDS:
            rc = t["rect"]
            if rc[0] < x1 - 0.01 and rc[1] > x0 + 0.01 and rc[3] > h["z_front"] + 0.01 and \
                    rc[2] < h["z_front"] + 60.0 and t["y1"] > h["y0"] and t["y0"] < g["crest_y"]:
                cb.append("%s stands in front of hall %s" % (t["id"], h["id"]))
        if i > 0:
            a_ = HALLS[i - 1]
            if not (a_["x"][1] - a_["x"][0] > x1 - x0):
                cb.append("no taper %s->%s" % (a_["id"], h["id"]))
            if h["y0"] - a_["gable"]["crest_y"] < 12.0:
                cb.append("band %s->%s under 12 m" % (a_["id"], h["id"]))
    say("cascade on one axis (x 0): %s; bands between arches %s m; vaults horizontal, ending against the slope "
        "%s m behind the glass: %s"
        % (", ".join("%s %.0f wide, front %.0f m (floor %.0f, springing %.0f, crest %.0f)"
                     % (h["id"], h["x"][1] - h["x"][0], h["gable"]["h"], h["y0"], h["gable"]["spring_y"],
                        h["gable"]["crest_y"]) for h in HALLS),
           "/".join("%.0f" % (h["y1"] - h["gable"]["crest_y"]) for h in HALLS),
           "/".join("%.0f" % (h["z_front"] - h["z_vault"]) for h in HALLS), "OK" if not cb else "FAIL %s" % cb[:4]))
    ok &= not cb
    # ---- each front clear of the ways on its own street ----------------------------------------
    sc6 = []
    for h in HALLS:
        s = [q for q in STRIPS if q["id"] == h["strip"]][0]
        xs_ = [h["x"][0] - FIN_T, h["x"][1] + FIN_T, h["lift_court"]["rect"][0], h["lift_court"]["rect"][1],
               h["light_court"]["rect"][0], h["light_court"]["rect"][1]]
        lo, hi = min(xs_), max(xs_)
        if -s["a_level"] - hi < 6.0 - 1e-6:
            sc6.append("%s %.1f m from the corner-%d flight head" % (h["id"], -s["a_level"] - hi, s["k"]))
        if (s["a"][1] - D) - (-lo) < 6.0 - 1e-6:
            sc6.append("%s %.1f m from the street's west end square" % (h["id"], (s["a"][1] - D) + lo))
        for c in CUTS:
            if c["face"] == "S" and c["kind"] in ("band", "notch") and c["m0"] <= s["m"] - 1 <= c["m1"]:
                b_lo, b_hi = -c["a1"], -c["a0"]
                if min(b_hi, hi + 6.0) > max(b_lo, lo - 6.0):
                    sc6.append("%s within 6 m of %s" % (h["id"], c["id"]))
    # each court (and so its bridge and the lift's top landing) 6 m clear of every notch on all its tiers
    for h in HALLS:
        for nm, ct, t1 in (("lift court", h["lift_court"], h["m1"] - 1), ("light court", h["light_court"], h["mc"] - 1)):
            lo, hi = ct["rect"][0], ct["rect"][1]
            if hi - lo < COURT_MIN_W - 1e-6:
                sc6.append("%s %s only %.1f m wide" % (h["id"], nm, hi - lo))
            for c in CUTS:
                if c["face"] == "S" and c["kind"] in ("band", "notch") and not (c["m1"] < h["m0"] or c["m0"] > t1):
                    b_lo, b_hi = -c["a1"], -c["a0"]
                    if min(b_hi, hi + COURT_CLEAR) > max(b_lo, lo - COURT_CLEAR) + 1e-6:
                        sc6.append("%s %s within %.0f m of %s" % (h["id"], nm, COURT_CLEAR, c["id"]))
    say("hall fronts (fins and both courts) at least 6 m clear of the flight heads, end squares, bands and "
        "notches on their streets; the courts 6 m clear of every notch and band on all their tiers (court widths "
        "%s m): %s" % ("/".join("%.1f" % (h["lift_court"]["rect"][1] - h["lift_court"]["rect"][0]) for h in HALLS),
                       "OK" if not sc6 else "FAIL %s" % sc6[:4]))
    ok &= not sc6
    # ---- every hall closed: nothing beside a vault is open to the sky ---------------------------
    hc = []
    for h in HALLS:
        R = (h["x"][1] - h["x"][0]) / 2.0
        sp, cr_ = h["gable"]["spring_y"], h["gable"]["crest_y"]
        zf, zv = h["z_front"], h["z_vault"]
        for sg in (-1.0, 1.0):
            for zi in range(9):
                zz = zv + 0.3 + (zf - 0.3 - zv - 0.3) * zi / 8.0
                # under the deck: every point between the vault and the fins' line is solid (the shoulder)
                for xi in range(8):
                    xx = sg * (h["deck_w"] + 0.2 + (R + FIN_T - 0.2 - h["deck_w"] - 0.2) * xi / 7.0)
                    yy = h["deck_y"] - 0.4
                    # (round 5: the shoulders are 1 m slices from the arch line; a point in the wedge between the
                    # glass and a slice's step is closed by the slice above it)
                    if yy > sp and math.hypot(abs(xx), yy - sp) > R + 0.2 and not _solid_at(xx, yy, zz) and \
                            not any(_solid_at(xx, yy + 0.25 * q, zz) for q in range(1, 5)):
                        hc.append("%s haunch open at x %.0f z %.0f" % (h["id"], xx, zz))
                # above the deck: a point just outside the vault is solid, or open air with the deck (or a
                # tread) right under it, never a slot running down beside the vault
                for ai in range(1, 12):
                    ang = math.pi / 2.0 * ai / 12.0
                    xx = sg * (R + 0.6) * math.cos(ang)
                    yy = sp + (R + 0.6) * math.sin(ang)
                    if yy <= h["deck_y"] + 0.5 or yy > cr_:
                        continue
                    if _solid_at(xx, yy, zz):
                        continue
                    # look straight down: within 2 m there must be the vault, a tread or the deck
                    hit = False
                    for dd in range(1, 9):
                        yq = yy - 0.25 * dd
                        if math.hypot(xx, yq - sp) <= R or _solid_at(xx, yq, zz):
                            hit = True
                            break
                    if not hit:
                        hc.append("%s slot beside the vault at x %.0f y %.0f z %.0f" % (h["id"], xx, yy, zz))
    say("halls closed: solid shoulders over the haunches up to the planted decks (%s), the vault free above "
        "them and wrapped by the tiers in steps; no slot or hole beside any vault: %s"
        % ("/".join("%.0f" % h["deck_y"] for h in HALLS), "OK" if not hc else "FAIL %s" % hc[:4]))
    ok &= not hc
    # ---- the crown and the sign --------------------------------------------------------------
    sg = SIGNS[0]
    sbad = []
    t = TEMPLE["rect"]
    sw_ = SUMMIT_RECT[1] - SUMMIT_RECT[0]
    if t[1] - t[0] < 0.55 * sw_:
        sbad.append("guild hall %.0f m is under 0.55 of the summit" % (t[1] - t[0]))
    for ln in sg["lines"]:
        if ln["x"][0] < t[0] + 0.99 or ln["x"][1] > t[1] - 0.99:
            sbad.append("%s wider than the hall" % ln["text"])
        if abs(ln["x"][1] - ln["x"][0] - SIGN_W_RATIO * ln["letter_h"] * len(ln["text"])) > 0.05:
            sbad.append("%s length" % ln["text"])
    the, gar = sg["lines"]
    beside = the["x"][1] <= gar["x"][0] + 1e-6 and abs(the["y"][0] - gar["y"][0]) < 0.01
    if gar["letter_h"] < 12.0 or the["letter_h"] >= gar["letter_h"] or not (the["y"][0] >= gar["y"][1] or beside):
        sbad.append("letter sizes or order")
    if gar["y"][0] < TEMPLE["y1"] or sg["z"] > TEMPLE_FRONT or sg["z"] < t[2]:
        sbad.append("not standing on the roof edge")
    dd, sh, ck = TEMPLE["door"], TEMPLE["shell"], TEMPLE["clock"]
    if not (dd["y"][1] <= sh["y"] + 0.01 and sh["y"] + sh["r"] <= ck["y"] - ck["r"] + 0.01 and
            ck["y"] + ck["r"] <= TEMPLE["y1"] - 0.5 and sh["r"] <= TEMPLE_HW):
        sbad.append("door, shell and clock do not stack under the roof")
    if sh["r"] <= 17.0 + 1e-6:
        sbad.append("shell not larger than round 4's 17 m")
    # the door is reached on foot: a stair from the summit to the sill fits in front of the door
    gs = [q for q in STAIRS if q["id"] == "GUILD_STEPS"]
    st_ = TEMPLE["steps"]["rect"]
    if not gs or abs(gs[0]["rise"] - (dd["y"][0] - 568.0)) > 0.01 or gs[0]["length"] > st_[3] - st_[2] + 1e-6 or \
            gs[0]["risers_per_flight"] > MAX_RISERS or abs(TEMPLE["podium"][3] - st_[2]) > 0.01 or \
            st_[2] - TEMPLE_FRONT < 3.0 - 1e-6:
        sbad.append("the door is not reached by a stair from the summit")
    # nothing in front of the door: the podium is low; the summit flight strip is in front of it
    for x_ in (dd["x"][0], 0.0, dd["x"][1]):
        for zz in (TEMPLE_FRONT + 1.0, TEMPLE_FRONT + 6.0):
            if _solid_at(x_, 574.0, zz):
                sbad.append("something stands in front of the door")
                break
    say("crown: guild hall %.0f x %.0f m (summit %.0f wide), roof %.1f; door %.0f m, shell r %.0f m, clock r %.0f m "
        "at %.1f; sign on the roof edge: GARDENS %.1f m letters x %.1f..%.1f at %.1f..%.1f, THE %.1f m above to %.1f; "
        "the face below stays clear: %s"
        % (t[1] - t[0], t[3] - t[2], sw_, TEMPLE["y1"], dd["y"][1] - dd["y"][0], sh["r"], ck["r"], ck["y"],
           gar["letter_h"], gar["x"][0], gar["x"][1], gar["y"][0], gar["y"][1], the["letter_h"], the["y"][1],
           "OK" if not sbad else "FAIL %s" % sbad))
    ok &= not sbad
    # ---- gaps between ways up ---------------------------------------------------------------
    worst = (0.0, None)
    for s in STRIPS[:20]:
        w = _ways_on_strip(s)
        g = max((b - a for a, b in zip(w[:-1], w[1:])), default=0.0)
        if g > worst[0]:
            worst = (g, s["id"])
    run_ok = worst[0] <= BAND_GAP + 1e-6
    say("longest street run between two ways up or down (a hall counts only its door nearest the well and its lift "
        "court; the halt is not a way): %.0f m (%s), limit %.0f: %s"
        % (worst[0], worst[1], BAND_GAP, "OK" if run_ok else "FAIL"))
    ok &= run_ok
    # ---- counts -----------------------------------------------------------------------------
    say("-" * 100)
    say("COUNTS")
    say("visible treads per face L2-L8: %d (ring 1, plinth ledges %d, %d ledges and 5 streets per face, summit)"
        % (M_TOP, N_PLINTH - 1, M_TOP - N_PLINTH - 5))
    say("tier cells: %d, exposed cut walls: %d" % (len(CELLS), len(EXPOSED)))
    fronts = [q for q in SHOPS]
    say("shops: %d fronts, %.0f m of frontage; by lap %s"
        % (len(fronts), sum(q["w"] for q in fronts),
           ", ".join("%s %d" % ({0: "ring", 6: "summit"}.get(k, "lap %s" % k), v)
                     for k, v in sorted(Counter(q["lap"] for q in fronts).items(), key=lambda t: str(t[0])))))
    nh = sum(h["count"] for h in HOMES)
    byk = Counter()
    for h in HOMES:
        byk[h["kind"]] += h["count"]
    say("homes: %d (%s)" % (nh, ", ".join("%s %d" % kv for kv in byk.items())))
    say("   lit windows at any time: about %d (1 in 7 flats, 1 in 4 villas; tall strips, never grids)"
        % sum(h["count"] * h["lit_share"] for h in HOMES))
    ga_pub = sum(g["area"] for g in GARDENS if g["public"])
    ga_prv = sum(g["area"] for g in GARDENS if not g["public"])
    say("gardens: %.0f m2 public + %.0f m2 private = %.0f m2; palms about %d"
        % (ga_pub, ga_prv, ga_pub + ga_prv, sum(g["palms"] for g in GARDENS)))
    say("garden ledges: %d runs, %.1f km" % (len(LEDGES), sum(L["length"] for L in LEDGES) / 1000.0))
    say("lifts: %d two-stop expresses; stair bands: %s" % (len(LIFTS), ", ".join("%s %d" % (f, len(c)) for f, c in BAND_AT.items())))
    say("-" * 100)
    say("WALKING (1.3 m/s walk, 3.4 m/s run)")
    R = route_lengths()
    for name, L, extra, note in R:
        say("   %-44s %6.0f m%s  walk %5.1f min  run %5.1f min   %s"
            % (name, L, (" + %3.0f s lifts" % extra) if extra else "              ", (L / WALK_V + extra) / 60.0,
               (L / RUN_V + extra) / 60.0, note))
    ok &= _validate_walk(say)
    ok &= _validate_round5(say)
    ok &= _validate_round6(say)
    say("-" * 100)
    for s in STRIPS:
        st = s["stair"]
        say("   %-9s %s y %5.1f  r %6.1f..%6.1f  face %5.0f m  level %5.0f m  corner %2d: %2d flights x %2d risers "
            "%.1f deg, %4.0f m" % (s["id"], s["face"], s["y"], s["r"][0], s["r"][1], s["length"], s["level_length"],
                                  s["k"], st["flights"], st["risers_per_flight"], st["slope_deg"], st["length"]))
    say("validation (%s): %s" % (PRESET, "ALL OK" if ok else "SOME CHECKS FAILED"))
    return ok


def _strip_walk(s):
    return s["stair"]["path"] + (s["a"][1] - s["a_level"]) - D / 2.0


def route_lengths():
    out = []
    for n in range(1, 6):
        L = sum(_strip_walk(STRIPS[k]) for k in range(4 * (n - 1), 4 * n))
        out.append(("lap %d round" % n, L, 0.0, LAP_PROG[n]["name"]))
    spiral = sum(_strip_walk(s) for s in STRIPS)
    out.append(("the spiral, ring to summit", spiral, 0.0, "Market Stair, 20 faces, 20 corner blocks"))
    halt_down = HALT["stair"]["path"]
    halt_to_hall = 30.0
    # by lift: halt lift down, hall lifts A B C, summit lift
    lifts = [l for l in LIFTS if l["id"] in ("LIFT_HALT", "LIFT_A", "LIFT_B", "LIFT_C", "LIFT_SUMMIT")]
    t = sum(l["travel_s"] + LIFT_BOARD for l in lifts)
    walk = 20.0 + abs(HALLS[0]["lift_at"][0]) + 3 * (HALLS[0]["depth"] + 10.0) + \
        sum(abs(HALLS[i + 1]["lift_at"][0] - HALLS[i]["lift_at"][0]) for i in range(2)) + \
        abs(SUMMIT_LIFT_X - HALLS[2]["lift_at"][0]) + 20.0
    out.append(("halt to summit by lift", walk, t, "halt lift, hall lifts A B C, summit lift"))
    # on foot through the cascade: halt stair, three palm wells, then the shortest way up lap 5
    wells = sum(h["well_stair"]["path"] for h in HALLS)
    lap5 = _lap5_shortcut()
    Lc = halt_down + halt_to_hall + wells + 3 * 20.0 + lap5[0]
    out.append(("halt to summit on foot through the cascade", Lc, 0.0, "halt stair, wells A B C, " + lap5[1]))
    Ls = halt_down + sum(_strip_walk(STRIPS[k]) for k in range(5, 21))
    out.append(("halt to summit round the street", Ls, 0.0, "laps 2 to 5 on the street"))
    return out


def _lap5_shortcut():
    """from the lap-5 south street (480) to the summit: the best of the corner flights or a band"""
    s16 = STRIPS[16]
    best = None
    for st in STAIRS:
        if st["kind"] == "band" and st["to"] == "SUMMIT_S":
            pass
    # bands that reach above lap 5: walk round to the nearest band on lap 5's W street, then up
    for st in STAIRS:
        if st["kind"] != "band":
            continue
        if st["from"] in ("S17", "S18", "S19"):
            k = int(st["from"][1:])
            L = sum(_strip_walk(STRIPS[j]) for j in range(17, k)) + _strip_walk(STRIPS[k]) * 0.5 + \
                _strip_walk(STRIPS[16]) * 0.5 + st["path"] * 2.0
            if best is None or L < best[0]:
                best = (L, "lap 5 round to band %s and up" % st["id"])
    L_round = sum(_strip_walk(STRIPS[k]) for k in range(16, 21))
    if best is None or L_round < best[0]:
        best = (L_round, "lap 5 round the street")
    return best


# ---------------------------------------------------------------------------------------------
# massing for gk3d
# ---------------------------------------------------------------------------------------------
def _oriented(pts, want):
    nx = ny = nz = 0.0
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        nx += (a[1] - b[1]) * (a[2] + b[2])
        ny += (a[2] - b[2]) * (a[0] + b[0])
        nz += (a[0] - b[0]) * (a[1] + b[1])
    if nx * want[0] + ny * want[1] + nz * want[2] < 0:
        return pts[::-1]
    return pts


WARM_FRONT = ("#7a5133", "#e09c52")
WARM_SIDE = ("#5a3e2a", "#b07843")
WARM_VAULT = ("#8a5a36", "#d6965a")
RIB = "#2a221c"


def build_massing(scene, lod="far", near=None):
    """emit the model through a gk3d Scene. Returns anchors for painters:
    {"halls", "flights", "shops", "ledges", "halt", "signs"}"""
    import gk3d as G
    sc = scene
    C, CD, FL, ST, PA, FA = G.CONCRETE, G.CONCRETE_DARK, G.FLOOR, G.STAIR, G.PARAPET, G.FASCIA
    anchors = {"halls": [], "flights": [], "shops": [q for q in SHOPS if q["p0"] is not None], "ledges": LEDGES,
               "halt": HALT, "signs": SIGNS}

    def is_near(x, z, pad=0.0):
        return lod == "near" and near is not None and math.hypot(x - near[0], z - near[1]) <= near[2] + pad

    def quad(pts, mat, want, kind="wall", name=None):
        sc.quad(_oriented(pts, want), mat, kind=kind, name=name)

    # 1. plinth and tiers
    sc.tier(PLINTH_FOOT, PLINTH_TOP, PLINTH_Y0, LAYERS[2], mat=CD, name="plinth", skip="tb")
    sc.box(PLINTH_TOP[0], PLINTH_TOP[1], LAYERS[2] - 0.01, LAYERS[2], PLINTH_TOP[2], PLINTH_TOP[3], mat=FL,
           name="ring", skip="bnsew")
    for c in CELLS:
        sc.tier(c["bottom"], c["top"], c["y0"], c["y1"], mat=C, name="tier%d" % c["m"], skip=c["skip"])
    for s_ in EXPOSED:
        quad(s_["pts"], C, s_["n"], name="cutwall")
    # 2. corner flight blocks: a wedge in each notch
    for s in STRIPS:
        fl = s["flight"]
        f = s["face"]
        a0, a1 = fl["a0"], fl["a1"]
        y0, y1 = fl["y0"], fl["y1"]
        r0, rb, r1 = s["r"][0], s["r"][0] + STAIR_W, fl["r_out"]
        out_n = (NORMAL[f][0], 0.0, NORMAL[f][1])
        up = (0.0, 1.0, 0.0)
        wd = (WALK[f][0], 0.0, WALK[f][1])
        if fl.get("screened"):
            # corner 20 in its trench: only the stair (the screen wall and the trench walls are tier cells)
            quad([_P3(f, a0, r0, y0), _P3(f, a1, r0, y1), _P3(f, a1, rb, y1), _P3(f, a0, rb, y0)], ST, up, kind="top",
                 name="flightband%d" % s["k"])
            anchors["flights"].append({"corner": s["k"], "face": f, "a": (a0, a1), "r": (r0, rb, rb), "y": (y0, y1),
                                       "stair": s["stair"], "trench": fl["trench"]})
            continue
        quad([_P3(f, a0, r1, y0), _P3(f, a1, r1, y0), _P3(f, a1, r1, y1 + 1.2), _P3(f, a0, r1, y0 + 1.2)], C, out_n,
             name="flightwall%d" % s["k"])
        quad([_P3(f, a0, r0, y0), _P3(f, a1, r0, y1), _P3(f, a1, rb, y1), _P3(f, a0, rb, y0)], ST, up, kind="top",
             name="flightband%d" % s["k"])
        if r1 - rb > 0.3:
            quad([_P3(f, a0, rb, y0 + 1.2), _P3(f, a1, rb, y1 + 1.2), _P3(f, a1, r1, y1 + 1.2), _P3(f, a0, r1, y0 + 1.2)],
                 CD, up, kind="top", name="flightplanter%d" % s["k"])
            quad([_P3(f, a0, rb, y0), _P3(f, a1, rb, y1), _P3(f, a1, rb, y1 + 1.2), _P3(f, a0, rb, y0 + 1.2)], PA,
                 (-out_n[0], 0.0, -out_n[2]), name="flightsidewall%d" % s["k"])
        # the block's head (facing along the walk), over the ledges that resume beyond it
        quad([_P3(f, a1, r0, y0), _P3(f, a1, r1, y0), _P3(f, a1, r1, y1 + 1.2), _P3(f, a1, r0, y1)], C, wd,
             name="flighthead%d" % s["k"])
        quad([_P3(f, a0, rb, y0), _P3(f, a0, r1, y0), _P3(f, a0, r1, y0 + 1.2), _P3(f, a0, rb, y0 + 1.2)], PA,
             (-wd[0], 0.0, -wd[2]), name="flightfoot%d" % s["k"])
        anchors["flights"].append({"corner": s["k"], "face": f, "a": (a0, a1), "r": (r0, rb, r1), "y": (y0, y1),
                                   "stair": s["stair"]})
        if lod == "near":
            xm, zm = to_xz(f, (a0 + a1) / 2, (r0 + r1) / 2)
            if is_near(xm, zm, (a1 - a0) / 2):
                _near_flights(sc, s)
    # 2b. the walk structure: band and well landings, lintels, court bridges (boxes), flights (sloped slabs)
    for p in EXTRA_PIECES:
        rc = p["rect"]
        if p["kind"] in ("landing", "lintel", "spine", "parapet"):
            sc.box(rc[0], rc[1], p["y0"], p["y1"], rc[2], rc[3], mat=FL if p["kind"] == "landing" else C,
                   name="walk_" + p["kind"])
        elif p["kind"] == "flight":
            if p["axis"] == "x":
                pts = [(rc[0], p["y_at_lo"], rc[2]), (rc[1], p["y_at_hi"], rc[2]), (rc[1], p["y_at_hi"], rc[3]),
                       (rc[0], p["y_at_lo"], rc[3])]
            else:
                pts = [(rc[0], p["y_at_lo"], rc[2]), (rc[1], p["y_at_lo"], rc[2]), (rc[1], p["y_at_hi"], rc[3]),
                       (rc[0], p["y_at_hi"], rc[3])]
            quad(pts, ST, (0.0, 1.0, 0.0), kind="top", name="walk_flight")
            quad([(q[0], q[1] - SLAB, q[2]) for q in pts], CD, (0.0, -1.0, 0.0), name="walk_flight_soffit")
    # 3. the glass cascade
    for h in HALLS:
        _hall_glass(sc, h, anchors)
        bx = h["bridge"]["rect"]
        sc.box(bx[0], bx[1], h["bridge"]["y"] - 1.8, h["bridge"]["y"], bx[2], bx[3], mat=FA, name="hallbridge")
    # 4. summit: the guild hall (a battered block, its frontispiece, door, shell, clock), the steps, the sign
    tp = TEMPLE["podium"]
    sc.box(tp[0], tp[1], 568.0, GUILD_SILL, tp[2], tp[3], mat=C, name="temple_podium", skip="b")
    st_ = TEMPLE["steps"]["rect"]
    nst = 6                                       # the 18 steps drawn as 6 treads at far detail
    for i in range(nst):
        za = st_[3] - (st_[3] - st_[2]) * i / nst
        zb_ = st_[3] - (st_[3] - st_[2]) * (i + 1) / nst
        sc.box(st_[0], st_[1], 568.0, 568.0 + (GUILD_SILL - 568.0) * (i + 1) / nst, zb_, za, mat=ST,
               name="temple_steps", skip="b")
    t, tt = TEMPLE["rect"], TEMPLE["rect_top"]
    sc.tier(t, tt, GUILD_SILL, TEMPLE["y1"], mat=C, name="temple", skip="b")
    pr = TEMPLE["portal"]["rect"]
    sc.box(pr[0], pr[1], GUILD_SILL, TEMPLE["y1"], pr[2], pr[3], mat=C, name="temple_portal", skip="b")
    dd = TEMPLE["door"]
    sc.quad([(dd["x"][0], dd["y"][0], dd["z"] + 0.05), (dd["x"][1], dd["y"][0], dd["z"] + 0.05),
             (dd["x"][1], dd["y"][1], dd["z"] + 0.05), (dd["x"][0], dd["y"][1], dd["z"] + 0.05)],
            ("#c57d3f", "#f0a750"), kind="glow", name="temple_door")
    for i, tri in enumerate(_shell_tris()):
        sc.quad(list(tri), ("#6e5534", "#a07a44") if i % 2 == 0 else ("#5e472b", "#8a6a3c"), kind="glow",
                name="temple_shell")
    ck = TEMPLE["clock"]
    sc.quad([(ck["r"] * 1.12 * math.cos(2 * math.pi * i / 20), ck["y"] + ck["r"] * 1.12 * math.sin(2 * math.pi * i / 20),
              ck["z"] - 0.05) for i in range(20)], "#2a2118", kind="glow", name="temple_clock_ring")
    sc.quad([(ck["r"] * math.cos(2 * math.pi * i / 20), ck["y"] + ck["r"] * math.sin(2 * math.pi * i / 20),
              ck["z"]) for i in range(20)], ("#c9a46a", "#efd39a"), kind="glow", name="temple_clock")
    # the sign: free-standing lit letters on the roof edge (blocks in the massing), on a thin dark frame
    sg = SIGNS[0]
    gz = sg["z"]
    for ln in sg["lines"]:
        ya, yb = ln["y"]
        sc.quad([(ln["x"][0] - 0.6, ya - 0.5, gz - 0.2), (ln["x"][1] + 0.6, ya - 0.5, gz - 0.2),
                 (ln["x"][1] + 0.6, ya, gz - 0.2), (ln["x"][0] - 0.6, ya, gz - 0.2)], "#151a1e",
                kind="glow", name="sign_frame")
        for L in ln["letters"]:
            a, b = L["x"]
            sc.quad([(a, ya, gz), (b, ya, gz), (b, yb, gz), (a, yb, gz)], ("#e9b467", "#ffd890"), kind="glow",
                    name="sign_letter")
    # the trench parapets and the summit garden
    for q in TRENCH_PARAPETS:
        rc = q["rect"]
        sc.box(rc[0], rc[1], q["y0"], q["y1"], rc[2], rc[3], mat=PA, name=q["id"].lower(), skip="b")
    for q in SUMMIT_GARDEN:
        rc = q["rect"]
        if q["kind"] == "basin":
            sc.box(rc[0], rc[1], 568.0, q["y1"], rc[2], rc[3], mat=PA, name="summit_basin", skip="b")
            sc.quad([(rc[0] + 0.5, q["y1"] + 0.01, rc[2] + 0.5), (rc[1] - 0.5, q["y1"] + 0.01, rc[2] + 0.5),
                     (rc[1] - 0.5, q["y1"] + 0.01, rc[3] - 0.5), (rc[0] + 0.5, q["y1"] + 0.01, rc[3] - 0.5)],
                    "#22343b", kind="glow", name="summit_water")
        elif q["kind"] == "pergola":
            sc.box(rc[0], rc[1], q["y0"], q["y1"], rc[2], rc[3], mat=CD, name="summit_pergola")
        elif q["kind"] == "tea pavilion":
            sc.box(rc[0], rc[1], 568.0, q["y1"], rc[2], rc[3], mat=C, name="summit_pavilion", skip="b")
            sc.quad([(rc[0] + 1.0, 568.3, rc[3] + 0.05), (rc[1] - 1.0, 568.3, rc[3] + 0.05),
                     (rc[1] - 1.0, q["y1"] - 1.0, rc[3] + 0.05), (rc[0] + 1.0, q["y1"] - 1.0, rc[3] + 0.05)],
                    ("#7a5133", "#d89654"), kind="glow", name="summit_pavilion_glass")
        else:
            sc.box(rc[0], rc[1], 568.0, q["y1"], rc[2], rc[3], mat=PA, name="summit_bed", skip="b")
    b = BAR["rect"]
    sc.box(b[0], b[1], 568.0, 576.0, b[2], b[3], mat=C, name="bar", skip="b")
    lk = LOOKOUT["rect"]
    sc.box(lk[0], lk[1], 566.8, 568.0, lk[2], lk[3], mat=CD, name="lookout")
    # 5. towers and bridges
    for tw in TOWERS:
        rc = tw["rect"]
        sc.box(rc[0], rc[1], PLINTH_Y0, tw["top"], rc[2], rc[3], mat=C, name=tw["id"], skip="b")
    for br in BRIDGES:
        if br["id"].startswith("HALLBRIDGE"):
            continue
        rc = br["rect"]
        sc.box(rc[0], rc[1], br["y"] - br["beam"], br["y"], rc[2], rc[3], mat=FA, name=br["id"])
    for fid in ("SW_GAL_L2", "SW_GAL_L5", "E_GAL_L2", "E_GAL_TOP"):
        fl_ = FLOOR_BY_ID[fid]
        for rc in fl_["rects"]:
            sc.box(rc[0], rc[1], fl_["y"] - 1.5, fl_["y"], rc[2], rc[3], mat=FA, name=fid)
    for be in BERTHS:
        if be["floor"] == "S9":
            rc = be["rect"]
            sc.box(rc[0], rc[1], be["y"] - 1.6, be["y"], rc[2], rc[3], mat=FA, name=be["id"])
    # 6. the halt, the viaduct, the train
    _halt_massing(sc, anchors)
    # 7. lift slots
    for lf in LIFTS:
        ax, az = lf["at"]
        nx, nz = lf["normal"]
        tx, tz = -nz, nx
        y0, y1 = lf["stops"][0]["y"], lf["stops"][1]["y"] + 3.5
        w = 1.7
        pts = [(ax - tx * w + nx * 0.08, y0, az - tz * w + nz * 0.08), (ax + tx * w + nx * 0.08, y0, az + tz * w + nz * 0.08),
               (ax + tx * w + nx * 0.08, y1, az + tz * w + nz * 0.08), (ax - tx * w + nx * 0.08, y1, az - tz * w + nz * 0.08)]
        quad(pts, "#141b20", (nx, 0.0, nz), name="lift_slot")
    if lod == "near" and near is not None:
        _near_details(sc, anchors, near)
    return anchors


def _hall_front_panels(h, railway=None):
    """the glass panels of a hall's front: vertical strips from the floor to the arch, {x, y0, y1 (at xa, xb), kind};
    with the railway, hall A's strips over the portal start above it (the portal is the only opening)"""
    if railway is None:
        railway = RAILWAY
    x0, x1 = h["x"]
    xc, R = (x0 + x1) / 2.0, (x1 - x0) / 2.0
    y0 = h["y0"]
    sf = h["gable"]["spring_y"]
    n = 32
    brk = [xc + R * math.cos(math.pi * i / n) for i in range(n + 1)]
    portal = None
    if h["id"] == "A" and railway:
        portal = (PORTAL["x"], PORTAL["y"])
        brk += [PORTAL["x"][0], PORTAL["x"][1]]
    brk = sorted(set(round(b, 4) for b in brk))

    def top_at(x):
        return sf + math.sqrt(max(0.0, R * R - (x - xc) ** 2))
    out = []
    for xa, xb in zip(brk[:-1], brk[1:]):
        if xb - xa < 1e-3:
            continue
        ta, tb = top_at(xa), top_at(xb)
        spans = [(y0, None)]
        if portal and portal[0][0] - 1e-6 <= xa and xb <= portal[0][1] + 1e-6:
            spans = [(y0, portal[1][0]), (portal[1][1], None)]
        for ya, yb in spans:
            if yb is not None:
                out.append({"x": (xa, xb), "y0": ya, "y1": (yb, yb), "kind": "front"})
                continue
            if ya < sf:
                out.append({"x": (xa, xb), "y0": ya, "y1": (sf, sf), "kind": "front"})
                ya = sf
            out.append({"x": (xa, xb), "y0": ya, "y1": (ta, tb), "kind": "gable"})
    return out


def _front_gaps(h, panels):
    """the parts of a hall's front outline that no glass panel covers: [(x0, x1, y0, y1)] merged by x"""
    x0, x1 = h["x"]
    xc, R = (x0 + x1) / 2.0, (x1 - x0) / 2.0
    sf, y0 = h["gable"]["spring_y"], h["y0"]
    miss = []
    arc = sorted((xc + R * math.cos(math.pi * i / 32), sf + R * math.sin(math.pi * i / 32)) for i in range(33))

    def chord_top(x):
        for (xa, ya), (xb, yb) in zip(arc[:-1], arc[1:]):
            if xa - 1e-9 <= x <= xb + 1e-9:
                return ya + (yb - ya) * (x - xa) / max(1e-9, xb - xa)
        return sf
    x = x0 + 0.25
    while x < x1:
        top = chord_top(x)          # the outline as drawn: the half-round in 32 chords
        y = y0 + 0.25
        while y < top - 0.25:
            cov = False
            for q in panels:
                xa, xb = q["x"]
                if xa - 1e-6 <= x <= xb + 1e-6:
                    t = (x - xa) / max(1e-9, xb - xa)
                    if q["y0"] - 1e-6 <= y <= q["y1"][0] + (q["y1"][1] - q["y1"][0]) * t + 1e-6:
                        cov = True
                        break
            if not cov:
                miss.append((x, y))
            y += 0.5
        x += 0.5
    out = []
    for (x, y) in miss:
        if out and x - out[-1][1] <= 0.51:
            o_ = out[-1]
            out[-1] = (o_[0], x, min(o_[2], y), max(o_[3], y))
        else:
            out.append((x, x, y, y))
    return [(r2(a - 0.25), r2(b + 0.25), r2(c - 0.25), r2(d + 0.25)) for a, b, c, d in out]


def _hall_glass(sc, h, anchors):
    """one hall: the broad half-round glass front (with hall A's portal) and its sunburst ribs, the solid
    shoulders over the haunches with their planted decks, the horizontal vault from the glass back into the
    slope, the two low fins, and the short bridge over the lift court"""
    import gk3d as G
    x0, x1 = h["x"]
    xc, R = (x0 + x1) / 2.0, (x1 - x0) / 2.0
    zf, zv = h["z_front"], h["z_vault"]
    y0 = h["y0"]
    sf = h["gable"]["spring_y"]
    cr = h["gable"]["crest_y"]
    n = 32
    arc = [(xc + R * math.cos(math.pi * i / n), R * math.sin(math.pi * i / n)) for i in range(n + 1)]
    xs_arc = sorted(a[0] for a in arc)

    def top_at(x):
        return sf + math.sqrt(max(0.0, R * R - (x - xc) ** 2))
    # the front glass: vertical strips from the floor to the arch (_hall_front_panels); with the railway, around
    # hall A's portal the strips over the portal start above it. The lower part (to the springing) warm.
    pan = _hall_front_panels(h)
    portal = (PORTAL["x"], PORTAL["y"]) if (h["id"] == "A" and RAILWAY) else None
    for q in pan:
        xa, xb = q["x"]
        if q["kind"] == "front":
            sc.quad([(xa, q["y0"], zf), (xb, q["y0"], zf), (xb, q["y1"][1], zf), (xa, q["y1"][0], zf)], WARM_FRONT,
                    kind="glow", name="hall_front")
        else:
            sc.quad([(xa, q["y0"], zf), (xb, q["y0"], zf), (xb, q["y1"][1], zf), (xa, q["y1"][0], zf)],
                    ("#9a6a40", "#d89654"), kind="glow", name="hall_gable")
    if portal:
        px, py = portal
        fr_ = 1.0
        for (a, b, c, d) in ((px[0] - fr_, px[0], py[0], py[1] + fr_), (px[1], px[1] + fr_, py[0], py[1] + fr_),
                             (px[0] - fr_, px[1] + fr_, py[1], py[1] + fr_ + 1.2)):
            sc.quad([(a, c, zf + 0.12), (b, c, zf + 0.12), (b, d, zf + 0.12), (a, d, zf + 0.12)], G.PARAPET,
                    kind="wall", name="portal_frame")
        sc.quad([(px[0], py[0], zf - 1.0), (px[1], py[0], zf - 1.0), (px[1], py[1], zf - 1.0),
                 (px[0], py[1], zf - 1.0)], "#1a1410", kind="glow", name="portal_dark")

    def in_portal(x, y, pad=1.5):
        return portal is not None and portal[0][0] - pad <= x <= portal[0][1] + pad and \
            portal[1][0] - pad <= y <= portal[1][1] + 2.2 + pad

    def rib(p, q, w=0.35, name="hall_rib"):
        dx, dy = q[0] - p[0], q[1] - p[1]
        L = math.hypot(dx, dy)
        if L < 0.5:
            return
        nx_, ny_ = -dy / L * w, dx / L * w
        sc.quad([(p[0] - nx_, p[1] - ny_, zf + 0.05), (p[0] + nx_, p[1] + ny_, zf + 0.05),
                 (q[0] + nx_, q[1] + ny_, zf + 0.05), (q[0] - nx_, q[1] - ny_, zf + 0.05)], RIB, kind="glow",
                name=name)
    # the sunburst: a hub half-ring at 0.3 R on the springing line and 9 rays to the arch; the springing transom
    hub = 0.3 * R
    nray = 10
    for i in range(1, nray):
        ang = math.pi * i / nray
        ca, sa = math.cos(ang), math.sin(ang)
        r_a = hub
        if portal:
            while r_a < R and in_portal(xc + r_a * ca, sf + r_a * sa):
                r_a += 0.5
        if r_a < R - 1.0:
            rib((xc + r_a * ca, sf + r_a * sa), (xc + R * ca, sf + R * sa))
    for i in range(12):
        a0_, a1_ = math.pi * i / 12, math.pi * (i + 1) / 12
        p = (xc + hub * math.cos(a0_), sf + hub * math.sin(a0_))
        q = (xc + hub * math.cos(a1_), sf + hub * math.sin(a1_))
        if not (in_portal(*p) or in_portal(*q)):
            rib(p, q)
    for a, b in ((x0, (portal[0][0] - 1.0) if portal else xc - hub), ((portal[0][1] + 1.0) if portal else xc + hub, x1)):
        rib((a, sf), (b, sf), w=0.4, name="hall_transom")
    if not portal:
        rib((xc - hub, sf), (xc + hub, sf), w=0.4, name="hall_transom")
    for xr in (x0 + 0.25 * (x1 - x0), x0 + 0.75 * (x1 - x0)):
        rib((xr, y0), (xr, sf), name="hall_rib")
    # the horizontal vault from the glass back into the slope (drawn 1.5 m past z_vault, into tier mc's riser,
    # so the battered riser leaves no gap), with its end lune
    zend = zv - BATTER - 0.5
    segs = 3
    zs = [zf - (zf - zend) * i / segs for i in range(segs + 1)]
    for za, zb_ in zip(zs[:-1], zs[1:]):
        for i in range(n):
            (xa, ya), (xb, yb) = arc[i], arc[i + 1]
            sc.quad([(xa, sf + ya, za), (xb, sf + yb, za), (xb, sf + yb, zb_), (xa, sf + ya, zb_)], WARM_VAULT,
                    kind="glow", name="hall_vault")
    sc.quad([(x, sf + y, zend) for (x, y) in arc], WARM_SIDE, kind="glow", name="hall_vault_end")
    pts = [(xc + (R + 0.25) * math.cos(math.pi * i / n), sf + (R + 0.25) * math.sin(math.pi * i / n))
           for i in range(n + 1)]
    for zr in ((zf + zv) / 2.0, zf - 0.5):
        for (xa, ya), (xb, yb) in zip(pts[:-1], pts[1:]):
            sc.quad([(xa, ya, zr + 0.35), (xb, yb, zr + 0.35), (xb, yb, zr - 0.35), (xa, ya, zr - 0.35)], RIB,
                    kind="glow", name="hall_vault_rib")
    # the shoulders (concrete, planted decks on top) and the fins
    for shd in h["shoulders"]:
        rc = shd["rect"]
        sc.box(rc[0], rc[1], shd["y0"], shd["y1"], rc[2], rc[3] - 0.04, mat=G.CONCRETE, name="hall_shoulder",
               skip="b")
    for fn in h["fins"]:
        rc = fn["rect"]
        sc.box(rc[0], rc[1], fn["y0"], fn["y1"], rc[2], rc[3], mat=G.CONCRETE, name="hall_fin", skip="b")
    anchors["halls"].append({"id": h["id"], "front": (x0, x1, zf, y0, sf), "back": h["z_back"], "vault_end": zv,
                             "vault": {"xc": xc, "r": R, "spring_front": sf, "crest_front": cr, "crest_back": cr},
                             "fins": h["fins"], "shoulders": h["shoulders"], "deck_y": h["deck_y"],
                             "galleries": h["galleries"], "palms": h["palms"],
                             "lift_court": h["lift_court"], "light_court": h["light_court"]})


def _halt_massing(sc, anchors):
    """hall A's galleries on their columns and the footbridge's piers (both states); with the railway the
    masonry viaduct (piers, frames, arches, the girder, the deck and its parapets), the platforms out front, the
    buffers and the train"""
    import gk3d as G
    zb, zp = HALT["z_back"], HALT["z_platform"][1]
    zbuf = HALT["z_buffers"]
    zf = HALLS[0]["z_front"]
    if not RAILWAY:
        zp = HALT["galleries_off"]["z"][1]
    # the platform galleries (inside hall A; with the railway out on the viaduct head up to PLAT_OUT): no canopies
    if HALT["concourse"] > 0:
        sc.box(-12.0, 12.0, PLAT_Y - 1.2, PLAT_Y, zb, zbuf, mat=G.FLOOR, name="halt_concourse")
    for xa, xb in HALT["platforms"]:
        sc.box(xa, xb, PLAT_Y - 1.2, PLAT_Y, zbuf, zp, mat=G.FLOOR, name="halt_platform")
    ge = HALT["gallery_east"]
    sc.box(ge[0], ge[1], PLAT_Y - 1.2, PLAT_Y, ge[2], ge[3], mat=G.FLOOR, name="halt_gallery")
    for c in GALLERY_COLUMNS:
        rc = c["rect"]
        sc.box(rc[0], rc[1], c["y0"], c["y1"], rc[2], rc[3], mat=G.CONCRETE, name="gallery_column", skip="b")
    for q in FOOTBRIDGE_PIERS:
        sc.box(q["x"][0], q["x"][1], q["y0"], q["y1"], q["z_range"][0], q["z_range"][1], mat=G.CONCRETE,
               name="footbridge_pier", skip="b")
    for a in BRIDGES[4]["arches"]:
        _arch_massing(sc, a, a["x"], LAYERS[4] - 3.0, None, G.CONCRETE, "footbridge_arch")
    anchors["halt"] = dict(HALT, viaduct_z=(zp, VIADUCT_END_Z), piers=PIERS, railway=RAILWAY)
    if not RAILWAY:
        return
    sc.box(-1.8, 1.8, DECK_TOP, DECK_TOP + 1.4, zbuf, zbuf + 1.0, mat=G.CONCRETE_DARK, name="halt_buffers", skip="b")
    tz0, tz1 = HALT["train"]["z"]
    sc.box(-TRAIN_W / 2, TRAIN_W / 2, DECK_TOP + 0.6, TRAIN_ROOF, tz0, tz1, mat=G.CONCRETE_DARK, name="train", skip="b")
    # the deck with its parapets, from the buffers through the portal and south into the city
    zc = VIADUCT_END_Z
    sc.box(-6.0, 6.0, DECK_TOP - 0.4, DECK_TOP, zbuf, zc, mat=G.FASCIA, name="viaduct_deck", skip="b")
    for xa, xb in ((-6.0, -5.6), (5.6, 6.0)):
        sc.box(xa, xb, DECK_TOP, VIADUCT_PARAPET, zf + 0.3, zc, mat=G.PARAPET, name="viaduct_parapet", skip="b")
    for p in PIERS:
        z0, z1 = p["z_range"]
        for xa, xb in p["legs"]:
            sc.box(xa, xb, p["y0"], p["y1"], z0, z1, mat=G.CONCRETE, name="viaduct_pier", skip="b")
        c = p["crosshead"]
        sc.box(c[0], c[1], c[2], DECK_TOP - 0.4, z0, z1, mat=G.CONCRETE, name="viaduct_impost", skip="b")
    for a in VIADUCT["arches"]:
        if a["kind"] == "girder":
            sc.box(-6.0, 6.0, a["y"][0], DECK_TOP - 0.4, a["z"][0], a["z"][1], mat=G.CONCRETE, name="viaduct_girder")
            continue
        _arch_massing(sc, a, a["x"], DECK_TOP - 0.4, None, G.CONCRETE, "viaduct_arch")


def _arch_curve(a, n=10):
    """the intrados of an arch record {z, spring_y, crown_y}: [(z, y)] from z0 to z1 (a circular segment)"""
    z0, z1 = a["z"]
    half = (z1 - z0) / 2.0
    f = a["crown_y"] - a["spring_y"]
    Rr = (half * half + f * f) / (2.0 * f)
    zc, yc = (z0 + z1) / 2.0, a["crown_y"] - Rr
    return [(z0 + (z1 - z0) * i / n, yc + math.sqrt(max(0.0, Rr * Rr - (z0 + (z1 - z0) * i / n - zc) ** 2)))
            for i in range(n + 1)]


def _arch_massing(sc, a, xr, y_top, _unused, mat, name):
    """an arch's spandrel walls (both faces, from the intrados to y_top) and its soffit"""
    pts = _arch_curve(a)
    for x, nx_ in ((xr[0], -1.0), (xr[1], 1.0)):
        for (za, ya), (zb, yb) in zip(pts[:-1], pts[1:]):
            q = [(x, ya, za), (x, yb, zb), (x, y_top, zb), (x, y_top, za)]
            sc.quad(_oriented(q, (nx_, 0.0, 0.0)), mat, name=name)
    for (za, ya), (zb, yb) in zip(pts[:-1], pts[1:]):
        q = [(xr[0], ya, za), (xr[1], ya, za), (xr[1], yb, zb), (xr[0], yb, zb)]
        sc.quad(_oriented(q, (0.0, -1.0, 0.0)), mat, name=name + "_soffit")


def _near_flights(sc, s):
    import gk3d as G
    f = s["face"]
    st = s["stair"]
    fl = s["flight"]
    wd = WALK[f]
    a, y = fl["a0"], fl["y0"]
    r0 = s["r"][0]
    for i in range(st["flights"]):
        sc.stair(_P3(f, a, r0, y), _P3(f, a, r0 + STAIR_W, y), st["rise_per_flight"], st["run_per_flight"],
                 side_walls=False, direction=wd, name="flight%d" % s["k"])
        a += st["run_per_flight"]
        y += st["rise_per_flight"]
        if i < st["flights"] - 1:
            rc = rect_af(f, a, a + st["landing"], r0, r0 + STAIR_W)
            sc.floor(rc[0], rc[1], rc[2], rc[3], y, mat=G.FLOOR, name="landing")
            a += st["landing"]


def _near_details(sc, anchors, near):
    """planter edges on the street shelves within the near radius (1.15 m high, cut every 12.5 m)"""
    import gk3d as G
    nx0, nz0, rad = near
    anchors["planter_lines"] = []
    for s in STRIPS[:20]:
        f = s["face"]
        r1 = s["r"][1]
        ex = _cut_a_ranges(f, s["m"] - 1, ("band",), 0.0)
        if f == "S":
            for h in HALLS:
                if s["id"] in (h["strip"], h["next_strip"]):
                    ex.append((-h["x"][1], -h["x"][0]))
        for (p0, p1) in _free(s["a_level"], s["a"][1], ex):
            a = p0
            while a < p1 - 1.0:
                b = min(p1, a + 12.5)
                xm, zm = to_xz(f, (a + b) / 2, r1 - 1.5)
                if math.hypot(xm - nx0, zm - nz0) <= rad:
                    rc = rect_af(f, a, b, r1 - EDGE_PLANTER + 0.4, r1)
                    sc.box(rc[0], rc[1], s["y"], s["y"] + 1.15, rc[2], rc[3], mat=G.PARAPET, name="planter", skip="b")
                    anchors["planter_lines"].append({"floor": s["id"], "p0": _P3(f, a, r1 - 1.5, s["y"] + 1.15),
                                                     "p1": _P3(f, b, r1 - 1.5, s["y"] + 1.15)})
                a = b + 1.5
    return anchors


# ---------------------------------------------------------------------------------------------
if __name__ == "__main__":
    if "--all" in sys.argv:
        import subprocess
        rc = 0
        for p in PRESETS:
            r = subprocess.run([sys.executable, os.path.abspath(__file__), "--preset", p])
            rc |= r.returncode
        sys.exit(rc)
    sys.exit(0 if validate() else 1)
