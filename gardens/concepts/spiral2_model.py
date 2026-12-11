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
# ---------------------------------------------------------------------------------------------
PRESETS = {
    "compact": {"D": 16.0, "b": 0.5, "R": 12.0, "d": {"S": 2.35, "W": 2.35, "E": 2.35, "N": 2.35},
                "summit": (100.0, 100.0), "foot": 6.0,
                "note": "about the old footprint; planted cornices with balconies on every ledge"},
    "mid": {"D": 18.0, "b": 0.75, "R": 16.0, "d": {"S": 3.25, "W": 3.25, "E": 3.25, "N": 2.25},
            "summit": (116.0, 116.0), "foot": 6.0,
            "note": "narrow garden-flat galleries on the city face and flanks, cornices on the back"},
    "broad": {"D": 18.0, "b": 1.0, "R": 20.0, "d": {"S": 4.4, "W": 4.4, "E": 4.4, "N": 2.5},
              "summit": (124.0, 124.0), "foot": 5.0,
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
    return {"k": k, "id": "SUMMIT_S" if k == 20 else "S%d" % k, "face": f, "lap": 6 if k == 20 else lap(k),
            "m": m, "y": r2(LV[m]), "r": (r2(r0), r2(r1)), "a": (r2(a_start), r2(a_end)),
            "a_level": r2(a_level), "a_foot": r2(a_foot), "zone": rr(zone), "level_rect": rr(level),
            "length": r2(a_end - a_start), "level_length": r2(a_end - a_level), "stair": st,
            "corner": k, "flight": {"name": name, "m_lo": m_lo, "m_hi": m, "y0": r2(LV[m_lo]), "y1": r2(LV[m]),
                                    "a0": r2(a_foot), "a1": r2(a_level), "r_in": r2(r0 if k < 20 else r0),
                                    "r_out": r2(r_out), "stair_r": (r2(r0), r2(r0 + STAIR_W)),
                                    "planter_r": (r2(r0 + STAIR_W + SIDE_WALL), r2(r_out))}}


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


def _gen_halls():
    out = []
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
        shoulders = []
        for sg in (-1, 1):
            xa, xb = sorted((sg * (w_deck - 0.3), sg * (R + FIN_T)))
            shoulders.append({"rect": (r2(xa), r2(xb), r2(z_vault - 0.5), r2(z_front)), "y0": r2(spring),
                              "y1": r2(deck_y), "side": "east" if sg > 0 else "west"})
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
            w = r2(max(w, COURT_MIN_W))
            return (x1 + FIN_T, x1 + FIN_T + w) if sg > 0 else (x0 - FIN_T - w, x0 - FIN_T)
        sx = court_x(side, m0, m1 - 1)
        lcx = court_x(-side, m0, mc - 1)
        lx = (sx[0] + sx[1]) / 2.0
        lift_at, lift_n = (r2(lx), r2(z_back)), (0.0, 1.0)
        head = (r2(lx - 1.7), r2(lx + 1.7), r2(z_back - 3.1), r2(z_back))
        court = (sx[0], sx[1], r2(z_back), r2(z_front))
        light = (lcx[0], lcx[1], r2(z_back), r2(z_front))
        # the palm-well stair: a square spiral in the back corner on the side away from the lift court, inside
        # the shoulders' line; an open palm well up to the back hall's ceiling, then enclosed in the mountain to
        # a door in the next street's riser. In hall A it stands west of the platforms (x -30 .. -12).
        if hid == "A":
            well = (HALT_X[0] - 18.0, HALT_X[0], r2(z_back), r2(z_back + 28.0))
            ws = well_stair(y1 - y0, width=28.0, depth=18.0)
            well_note = ("the palm-well stair (square spiral) in the back west part, west of the platforms; a "
                         "landing at %.1f joins the west platform" % PLAT_Y)
        elif side < 0:
            well = (r2(w_deck - 30.0), r2(w_deck - 2.0), r2(z_back), r2(z_back + 24.0))
            ws = well_stair(y1 - y0, width=28.0, depth=24.0)
            well_note = "the palm-well stair (square spiral) in the back east part"
        else:
            well = (r2(-w_deck + 2.0), r2(-w_deck + 30.0), r2(z_back), r2(z_back + 24.0))
            ws = well_stair(y1 - y0, width=28.0, depth=24.0)
            well_note = "the palm-well stair (square spiral) in the back west part"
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
        keep = [well, (x0, x1, r2(z_back), r2(z_back + 6.0))]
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
    """THE NORTH HILL HALT inside hall A, which is its train shed. The viaduct comes up the canyon axis,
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
    return {"id": "HALT", "name": "THE NORTH HILL HALT (terminus, in hall A)", "x": HALT_X, "track_x": TRACK_X,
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
# landings of the outer bridges on the street edges (a band groove must not undercut them):
# face -> list of (a0, a1); the Tower Bridge on W at z _WZ +- 6, the High Bridge on E at z 14..26, the L4
# footbridge on S at x -9..9
_BRIDGE_A = {"S": [(-9.0, 9.0)], "W": [(-(0.3 * EZ) - 6.0, -(0.3 * EZ) + 6.0)], "E": [(14.0, 26.0)], "N": []}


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
    return out


BAND_GAP = 145.0               # aim: no street run longer than this between two ways up or down
BAND_SPACING = 36.0
BAND_MAX = 5                   # bands per face at most


def _fixed_ways(k):
    """a-positions on street k where a way up or down meets it, not counting the bands"""
    s = STRIPS[k]
    w = [s["a_level"], s["a"][1] - D / 2.0]
    if s["face"] == "S":
        for h in HALLS:
            if h["strip"] == s["id"]:
                w += [-x for x in h["doors"]]          # the broad front has a door on the axis and one near each end
            if h["next_strip"] == s["id"]:
                w.append(-h["lift_at"][0])
        if k == 4:
            w.append(0.0)
        if k == 16:
            w.append(-(SUMMIT_BAY["x"][0] + SUMMIT_BAY["x"][1]) / 2.0)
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
BAND_RUNS = []                  # one per band: face, centre, the streets it stops at, the tiers it cuts
for _f, _cs in BAND_AT.items():
    for _i, _c in enumerate(_cs):
        _rch = _band_reach(_f, _c)
        BAND_RUNS.append({"id": "band_%s%d" % (_f, _i + 1), "face": _f, "a": _c, "stops": ["S%d" % k for k in _rch],
                          "top": "S%d" % _rch[-1], "top_y": r2(Y(_rch[-1])), "m0": 0, "m1": m_street(_rch[-1]) - 1})


def _gen_cuts():
    """list of cuts: {kind, face, a0, a1, m0, m1, dist (fn m -> (bottom, top))}"""
    C = list(BASE_CUTS)
    for b in BAND_RUNS:
        f, c = b["face"], b["a"]
        g = LEDGE[f] + BATTER
        C.append({"kind": "band", "id": b["id"], "face": f, "a0": c - BAND_W / 2.0, "a1": c + BAND_W / 2.0,
                  "m0": b["m0"], "m1": b["m1"], "top": b["top"],
                  "dist": (lambda m, f=f, g=g: (foot_dist(f, m) - g, E[f][m + 1] - g))})
    return C


CUTS = _gen_cuts()


# ---------------------------------------------------------------------------------------------
# tiers -> cells
# ---------------------------------------------------------------------------------------------
def _tier_cells(m):
    y0, y1 = LV[m], LV[m + 1]
    bot = {f: foot_dist(f, m) for f in FACES}
    top = {f: E[f][m + 1] for f in FACES}
    cuts = [c for c in CUTS if c["m0"] <= m <= c["m1"]]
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
    xs = [None] + sorted(set(xb)) + [None]
    zs = [None] + sorted(set(zb)) + [None]

    def face_bound(f, mid):
        """(bottom, top) distance of face f at coordinate mid along it, with cuts"""
        b_, t_ = bot[f], top[f]
        for c in cuts:
            if c["face"] != f:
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
    for m in range(M_TOP - 1, -1, -1):
        for c in CELLS_BY_M.get(m, []):
            if _in_rect(c["top"], x, z):
                return LV[m + 1]
    if _in_rect(PLINTH_TOP, x, z):
        return LAYERS[2]
    return None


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
        if t["y0"] <= y <= t["y1"] and _in_rect(t["rect"], x, z, 0.0):
            return True
    return False


# ---------------------------------------------------------------------------------------------
# towers, bridges, berths, summit buildings
# ---------------------------------------------------------------------------------------------
M_S8 = m_street(5)          # the Tower Bridge lands on the lap-2 west street (S5, 262)
M_E11 = m_street(11)
_WX0, _WX1 = -EX - TW_GAP - TW_W, -EX - TW_GAP        # west lift tower, off the plinth's west side
_WZ = r2(0.3 * EZ)                                      # its centre z (south half, seen from the hero)
_T0, _T1 = _WX1, _WX1                                   # (old names; the tower now stands west)
_SWX = r2(_WX0 + TW_W / 2.0)
_ET0, _ET1 = EX + TW_GAP, EX + TW_GAP + TW_W
TOWERS = [
    {"id": "SW_TOWER", "rect": (r2(_WX0), r2(_WX1), r2(_WZ - 10), r2(_WZ + 10)), "top": r2(LV[M_S8] + 6.0)},
    {"id": "E_TOWER", "rect": (r2(_ET0), r2(_ET1), 10.0, 30.0), "top": r2(LV[M_E11] + 6.0)},
]
TEMPLE_FRONT = ZS - SUMMIT_EDGE - 4.0
# THE CROWN: a broad, blunt, flat-roofed guild hall about two thirds of the summit's width (1.2 to 1.7 times
# the old one), on the axis. Its south face carries the door, a big bronze shell (a half-round fan) over it
# and the clock above the shell; the sign THE GARDENS stands as free-standing lit letters on the roof edge
# (GARDENS 12-14 m tall, THE half that above it), so nothing on the face competes with the door.
_SUM_HW = (SUMMIT_RECT[1] - SUMMIT_RECT[0]) / 2.0
TEMPLE_HW = r2(min(_SUM_HW - 19.0, (SUMMIT_RECT[1] - SUMMIT_RECT[0]) / 3.0 + 2.0))   # half width
GUILD_SILL = 568.9          # the podium top and the door sill: six risers of 0.15 m over the summit (568)
TEMPLE_Y1 = 607.5           # the roof (parapet top); the letters stand on it up to about 630
TEMPLE = {"rect": (-TEMPLE_HW, TEMPLE_HW, r2(TEMPLE_FRONT - 40.0), r2(TEMPLE_FRONT)), "y0": 568.0, "y1": TEMPLE_Y1,
          "w": r2(2 * TEMPLE_HW),
          "podium": (r2(-TEMPLE_HW - 2.5), r2(TEMPLE_HW + 2.5), r2(TEMPLE_FRONT - 44.0), r2(TEMPLE_FRONT + 4.0)),
          "door": {"x": (-4.0, 4.0), "y": (GUILD_SILL, 583.0), "z": r2(TEMPLE_FRONT), "faces": "S"},
          "steps": {"rect": (r2(-TEMPLE_HW - 2.5), r2(TEMPLE_HW + 2.5), r2(TEMPLE_FRONT + 4.0 - 2.1),
                             r2(TEMPLE_FRONT + 4.0)), "y": (568.0, GUILD_SILL), "risers": 6,
                    "note": "six broad steps across the whole front of the podium, from the summit to the door"},
          "shell": {"r": 17.0, "y": 583.5, "proj": 5.0, "material": "bronze", "kind": "half-round fan, 9 ribs",
                    "x": 0.0, "z": r2(TEMPLE_FRONT + 5.0)},
          "clock": {"face": "S", "r": 3.0, "y": 603.8, "x": 0.0, "z": r2(TEMPLE_FRONT + 0.3),
                    "note": "the clock sits above the shell on the south face, under the parapet"},
          "use": "the gardeners' guild hall: a public hall (flower shows, exhibitions, weddings); flat roof "
                 "behind a solid parapet; only the sign's letters stand on it"}
BAR = {"rect": (SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], r2(ZS - 30.0), r2(SUMMIT_BAY["z_back"])),
       "y0": 568.0, "y1": 576.0, "use": "the observatory bar over the lift bay"}
LOOKOUT = {"rect": (SUMMIT_BAY["x"][0], SUMMIT_BAY["x"][1], SUMMIT_BAY["z_back"], r2(ZS + 6.0)), "y": 568.0}

SOLIDS = [{"id": t["id"], "rect": t["rect"], "y0": PLINTH_Y0, "y1": t["top"]} for t in TOWERS] + \
         [{"id": "TEMPLE", "rect": TEMPLE["rect"], "y0": GUILD_SILL, "y1": TEMPLE["y1"]},
          {"id": "PODIUM", "rect": TEMPLE["podium"], "y0": 568.0, "y1": GUILD_SILL},
          {"id": "BAR", "rect": BAR["rect"], "y0": 568.0, "y1": 576.0}] + \
         [{"id": "FIN_%s%d" % (h["id"], i + 1), "rect": fn["rect"], "y0": fn["y0"], "y1": fn["y1"]}
          for h in HALLS for i, fn in enumerate(h["fins"])] + \
         [{"id": "SHOULDER_%s%d" % (h["id"], i + 1), "rect": sh["rect"], "y0": sh["y0"], "y1": sh["y1"]}
          for h in HALLS for i, sh in enumerate(h["shoulders"])]

_s8_edge = E["W"][M_S8]
_e11_edge = E["E"][M_E11]
BRIDGES = [
    {"id": "TOWER_BRIDGE", "rect": (r2(_WX1), r2(-_s8_edge), r2(_WZ - 6), r2(_WZ + 6)), "y": r2(LV[M_S8]), "beam": 5.0,
     "width": 12.0, "from": "SW_GAL_L5", "to": "S5", "use": "THE TOWER BRIDGE: west lift tower to the lap-2 west street"},
    {"id": "SW_STUB", "rect": (r2(_WX1), r2(-EX), r2(_WZ - 6), r2(_WZ + 6)), "y": LAYERS[2], "beam": 4.0, "width": 12.0,
     "from": "SW_GAL_L2", "to": "RING", "use": "west tower to the market ring"},
    {"id": "HIGH_BRIDGE", "rect": (r2(_e11_edge), r2(_ET0), 14.0, 26.0), "y": r2(LV[M_E11]), "beam": 5.0,
     "width": 12.0, "from": "E_GAL_TOP", "to": "S11", "use": "THE HIGH BRIDGE: east tower to lap 3 east"},
    {"id": "E_STUB", "rect": (r2(EX), r2(_ET0), 14.0, 26.0), "y": LAYERS[2], "beam": 4.0, "width": 12.0,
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
    5: {"name": "lap 5, the villa lap (L7-L8)", "cluster": 0, "w": 0.0, "gap": 999.0,
        "use": "terrace villas with private gardens behind solid parapets", "kinds": []},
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
                  "area": r2(s["stair"]["length"] * max(0.0, s["flight"]["r_out"] - s["r"][0] - STAIR_W - SIDE_WALL)),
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
    G.append({"floor": "SUMMIT_S", "kind": "fan-palm lawn round the guild hall", "area": r2(max(0.0, area) * 0.5),
              "palms": int(max(0.0, area) // 220.0), "public": True})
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
    hr = [(-12.0, -PLAT_EDGE, hz[0], hz[1]), (PLAT_EDGE, 12.0, hz[0], hz[1]), HALT["gallery_east"]]
    if HALT["concourse"] > 0:
        hr.append((-12.0, 12.0, HALT["z_back"], HALT["z_buffers"]))
    F.append({"id": "HALT", "y": PLAT_Y, "rects": hr, "depth": 9.8, "clear": 7.0, "lap": None,
              "use": "THE NORTH HILL HALT in hall A: two side platforms (galleries among the palm crowns), the "
                     "east gallery to the halt stair%s" % (", the cross concourse at the buffers"
                                                         if HALT["concourse"] > 0 else "")})
    F.append({"id": "SW_GAL_L2", "y": 80.0, "rects": [rr((_WX0 - 7, _WX0, _WZ - 12, _WZ + 12))], "clear": 7.0,
              "use": "west tower gallery at L2", "lap": None})
    F.append({"id": "SW_GAL_L5", "y": r2(LV[M_S8]), "rects": [rr((_WX0 - 7, _WX0, _WZ - 12, _WZ + 12))], "clear": 7.0,
              "use": "west tower gallery at 262 (the Tower Bridge's head)", "lap": None})
    F.append({"id": "E_GAL_L2", "y": 80.0, "rects": [rr((_ET1, _ET1 + 7, 8.0, 32.0))], "clear": 7.0,
              "use": "east tower gallery at L2", "lap": None})
    F.append({"id": "E_GAL_TOP", "y": r2(LV[M_E11]), "rects": [rr((_ET1, _ET1 + 7, 8.0, 32.0))], "clear": 7.0,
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
    """public stair bands: one scissor stair per band, broken at every street it crosses"""
    out = []
    for b in BAND_RUNS:
        f, c, i = b["face"], b["a"], int(b["id"].split("_")[1][1:]) - 1
        if True:
            # the streets this band stops at (every street of its face up to its top; see _band_reach)
            hits = [STRIPS[int(sid[1:])] for sid in b["stops"]]
            stops = [("RING", LAYERS[2])] + [(s["id"], s["y"]) for s in hits]
            for (fa, ya), (fb_, yb) in zip(stops[:-1], stops[1:]):
                st = scissor_stair(yb - ya)
                x, z = to_xz(f, c, E[f][0])
                out.append({**st, "id": "BAND_%s%d_%s" % (f, i + 1, fb_), "kind": "band", "face": f, "a": c,
                            "from": fa, "to": fb_, "where": (r2(x), r2(z)), "width": BAND_W,
                            "note": "recessed band one ledge step deep: scissor flights between solid walls, a "
                                    "landing on every ledge it passes (%d ledges)" %
                                    sum(1 for m in range(NM) if ya < LV[m] < yb)})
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
                  "from": "HALL_" + h["id"], "to": h["next_strip"], "where": h["well_rect"], "width": WELL_LANE,
                  **h["well_stair"]})
    S.append({"id": "HALT_STAIR", "kind": "halt",
              "name": "the halt stair: a broad switchback of two 6 m lanes along hall A's east side wall",
              "from": "HALT", "to": "HALL_A", "where": HALT["stair_rect"], "width": 6.0,
              "side_walls": "solid", **HALT["stair"]})
    S.append({"id": "GUILD_STEPS", "kind": "steps", "name": "the guild hall's front steps (six risers)",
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
    L.append(lift("LIFT_SW", (_WX0, _WZ), (-1.0, 0.0), [("SW_GAL_L2", 80.0), ("SW_GAL_L5", LV[M_S8])],
                  "west face of the west tower"))
    L.append(lift("LIFT_E", (_ET1, 20.0), (1.0, 0.0), [("E_GAL_L2", 80.0), ("E_GAL_TOP", LV[M_E11])],
                  "east face of the east tower"))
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
SIGN_H = r2(min(14.0, (2 * TEMPLE_HW - 2.0) / (SIGN_W_RATIO * len("GARDENS"))))   # GARDENS letter height
SIGN_THE_H = r2(0.5 * SIGN_H)
SIGN_GAP = 0.5
SIGN_Y = (r2(TEMPLE_Y1 + SIGN_GAP), r2(TEMPLE_Y1 + SIGN_GAP + SIGN_H))                 # GARDENS
SIGN_THE_Y = (r2(SIGN_Y[1] + SIGN_GAP), r2(SIGN_Y[1] + SIGN_GAP + SIGN_THE_H))        # THE, above it
SIGN_LEN = r2(SIGN_W_RATIO * SIGN_H * len("GARDENS"))
SIGN_X = (r2(-SIGN_LEN / 2.0), r2(SIGN_LEN / 2.0))
SIGN_THE_LEN = r2(SIGN_W_RATIO * SIGN_THE_H * 3)
SIGN_THE_X = (r2(-SIGN_THE_LEN / 2.0), r2(SIGN_THE_LEN / 2.0))
SIGN_Z = r2(TEMPLE_FRONT - 1.0)        # the letters' plane: 1 m behind the hall's south face, on the roof edge


def _letters(text, x0, h):
    adv = SIGN_W_RATIO * h
    return [{"ch": ch, "x": (r2(x0 + i * adv + 0.08 * h), r2(x0 + (i + 1) * adv - 0.08 * h))}
            for i, ch in enumerate(text)]


def _gen_signs():
    S = [{"text": "THE GARDENS", "where": "free-standing lit letters on the guild hall's roof edge, on the axis: "
                                          "GARDENS %.1f m tall, THE %.1f m tall above it; on a thin dark frame "
                                          "%.0f m behind the south face" % (SIGN_H, SIGN_THE_H, 1.0),
          "mount": "roof", "p": (SIGN_X[0], SIGN_Y[0], SIGN_Z), "x": SIGN_X, "y": SIGN_Y, "z": SIGN_Z,
          "length": SIGN_LEN, "m": None, "letter_h": SIGN_H, "top_y": SIGN_THE_Y[1],
          "lines": [{"text": "THE", "x": SIGN_THE_X, "y": SIGN_THE_Y, "letter_h": SIGN_THE_H,
                     "letters": _letters("THE", SIGN_THE_X[0], SIGN_THE_H)},
                    {"text": "GARDENS", "x": SIGN_X, "y": SIGN_Y, "letter_h": SIGN_H,
                     "letters": _letters("GARDENS", SIGN_X[0], SIGN_H)}],
          "lit": "warm lit letters, a soft halo on the roof edge and the red sky behind"},
         {"text": "MARKET", "where": "plinth-top riser above the ring's south side", "p": (-60.0, 84.0, r2(foot_dist("S", 0))),
          "letter_h": 6.0, "lit": "warm"},
         {"text": "NORTH HILL", "where": "the concrete head of the portal in hall A's glass, over the train",
          "p": (0.0, r2(PORTAL["y"][1] + 0.6), r2(HALLS[0]["z_front"] + 0.3)), "letter_h": 2.4, "lit": "warm"}]
    for s in STRIPS:
        x, z = to_xz(s["face"], s["flight"]["a0"] + 4.0, s["r"][0] + 0.1)
        S.append({"text": str(s["k"]), "where": "numeral at the foot of corner %d" % s["k"],
                  "p": (r2(x), r2(s["flight"]["y0"] + 3.0), r2(z)), "letter_h": 5.0, "lit": "painted, uplit"})
    return S


SIGNS = _gen_signs()

PIER_LEGS = ((-12.0, -10.0), (10.0, 12.0))     # twin legs, outside the L4 footway (x -9..9)
PIER_DEPTH = 3.0
VIADUCT_END_Z = max(1120.0, CITY_EDGE_Z + 90.0)   # the viaduct runs on south past local z 1100 (never ends in a picture)


def _gen_piers():
    """viaduct piers: twin legs either side of the footway, joined by a crosshead under the rail deck. Inside
    hall A the deck stands on piers on the hall floor (the last one 4 m inside the glass); it spans the L4
    street in one go (no leg on the street, nothing in front of the glass), then piers on the lap-1 ledges, one
    on the market ring inside its outer edge, one in the middle of the canyon (d 480), then every 45 m south
    into the city"""
    A = HALLS[0]
    ch = (PIER_LEGS[0][0], PIER_LEGS[1][1], r2(DECK_TOP - 5.0), r2(DECK_TOP - 3.0))
    out = []

    def pier(z, y0, where):
        out.append({"z": r2(z), "z_range": (r2(z - PIER_DEPTH / 2), r2(z + PIER_DEPTH / 2)), "legs": PIER_LEGS,
                    "y0": r2(y0), "y1": r2(DECK_TOP - 3.0), "crosshead": ch, "where": where})
    zb, zf = A["z_back"], A["z_front"]
    z_in = zf - 4.0
    n_in = int(math.ceil((z_in - zb) / 45.0 - 1e-9))
    for i in range(1, n_in + 1):
        pier(zb + (z_in - zb) * i / n_in, A["y0"], "inside hall A, on the hall floor")
    z_ring = EZ - 4.0
    street_out = E["S"][A["m0"]]                 # the L4 street's outer edge
    span = z_ring - z_in
    n = int(math.ceil(span / 45.0 - 1e-9))
    for i in range(1, n):
        z = z_in + span * i / n
        z = max(z, street_out + 2.5)
        ys = [surface_y(xx, zz) for xx in (-11.0, 11.0) for zz in (z - 1.5, z + 1.5)]
        pier(z, min(v for v in ys if v is not None), "on the lap-1 ledges")
    pier(z_ring, LAYERS[2], "on the market ring, inside its outer edge")
    z = SITE_WORLD[1] - 480.0
    while z < VIADUCT_END_Z:
        pier(z, PLINTH_Y0 - 60.0, "in the canyon (d 480)" if not out or out[-1]["z"] == r2(z_ring) else "in the city canyon")
        z += 45.0
    return sorted(out, key=lambda p: p["z"])


PIERS = _gen_piers()

RAIL = {"line": "high line (proposal, not decided): comes straight north up the E|F canyon and ends here",
        "track_x": TRACK_X, "deck_top": DECK_TOP, "platform_y": PLAT_Y,
        "polyline": [(TRACK_X, DECK_TOP, r2(VIADUCT_END_Z)), (TRACK_X, DECK_TOP, r2(HALT["z_buffers"]))],
        "piers_every": 45.0, "deck_w": 12.0, "piers": PIERS, "deck_y": (r2(DECK_TOP - 3.0), DECK_TOP),
        "end_z": r2(VIADUCT_END_Z),
        "note": "level at 262.4 all the way; crosses d 465..495 on the viaduct, then the lower slope and the L4 "
                "street, and enters hall A through the portal in its glass; the L4 footbridge is slung under "
                "the same deck"}

LANDMARKS = [
    {"key": "A", "name": "THE GLASS CASCADE", "p": (sum(HALLS[1]["x"]) / 2.0, HALLS[1]["y0"], HALLS[1]["z_front"]),
     "note": "three arched glass palm halls stacked on the canyon axis, one above the other, L4, L5 and L6, "
             "with bands of garden ledges between them"},
    {"key": "B", "name": "THE PALM WELL", "p": ((HALLS[1]["well_rect"][0] + HALLS[1]["well_rect"][1]) / 2.0,
                                                HALLS[1]["y0"], HALLS[1]["z_back"] + 12.0),
     "note": "hall B's square spiral stair round a well of palms"},
    {"key": "C", "name": "THE NORTH HILL HALT", "p": (0.0, PLAT_Y, HALLS[0]["z_front"]),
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
    "berths": BERTHS,
    "shops": SHOPS,
    "homes": HOMES,
    "ledges": LEDGES,
    "gardens": GARDENS,
    "signs": SIGNS,
    "landmarks": LANDMARKS,
    "cameras": _cameras(),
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
                w += [-x for x in h["doors"]]               # hall doors (wells and lifts inside)
            if h["next_strip"] == s["id"]:
                w.append(-h["lift_at"][0])                  # the hall lift's top stop on the bridge
        if s["k"] == 4:
            w.append(0.0)
        if s["k"] == 16:
            w.append(-SUMMIT_LIFT_X)
    for b in BRIDGES:
        if b["to"] == s["id"] and b["from"] != s["id"]:
            rc = b["rect"]
            a, _ = to_ar(f, (rc[0] + rc[1]) / 2, (rc[2] + rc[3]) / 2)
            w.append(a)
    return sorted(w)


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
    top = max([t["y1"] for t in SOLIDS] + [LV[-1]])
    sign_top = SIGNS[0]["top_y"]
    say("height cap: summit platform %.0f (L8 568), highest solid %.1f (cap about 615), sign letters to %.1f "
        "(cap about 630): %s" % (LV[-1], top, sign_top,
                                 "OK" if abs(LV[-1] - 568) < 1e-6 and top <= 615.0 and sign_top <= 630.0 else "FAIL"))
    ok &= abs(LV[-1] - 568) < 1e-6 and top <= 615.0 and sign_top <= 630.0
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
        adj[a].add(b)
        adj[b].add(a)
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
    for c in CUTS:
        if c["kind"] != "band":
            continue
        f, cc = c["face"], (c["a0"] + c["a1"]) / 2.0
        run = [b for b in BAND_RUNS if b["id"] == c["id"]][0]
        for k in FACE_STREETS[f]:
            ms = m_street(k)
            if ms - 1 > c["m1"]:
                break
            s = STRIPS[k]
            if "S%d" % k not in run["stops"]:
                bb.append("%s passes %s without a stop" % (c["id"], s["id"]))
            if not (s["a_level"] + BAND_CLEAR <= c["a0"] and c["a1"] <= s["a"][1] - D - BAND_CLEAR):
                bb.append("%s outside %s's level part" % (c["id"], s["id"]))
        if c["m1"] + 1 != m_street(int(run["top"][1:])):
            bb.append("%s does not end at a street" % c["id"])
        for d in CUTS:
            if d["kind"] == "band" or d["face"] != f:
                continue
            if d["m1"] < c["m0"] or d["m0"] > c["m1"]:
                continue
            if min(c["a1"], d["a1"]) > max(c["a0"], d["a0"]) - BAND_CLEAR:
                bb.append("%s within %.0f m of %s" % (c["id"], BAND_CLEAR, d["id"]))
    say("stair bands: %d bands, each stops on every street it crosses and ends at a street; none comes within "
        "%.0f m of a corner notch, hall, halt or bay on a shared tier: %s"
        % (len(BAND_RUNS), BAND_CLEAR, "OK" if not bb else "FAIL %s" % bb[:4]))
    say("   %s" % "; ".join("%s a %.0f: %s" % (b["id"], b["a"], "/".join(b["stops"])) for b in BAND_RUNS))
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
    if wr[1] > HALT_X[0] + 1e-6 or not hA["well_stair"]["fits"] or wr[3] > fr[3] - 4.0:
        hs.append("well A meets the platforms or does not fit")
    if min(wr[1], srt[1]) > max(wr[0], srt[0]) and min(wr[3], srt[3]) > max(wr[2], srt[2]):
        hs.append("well and stair overlap")
    la = HALT["lift_at"]
    if not (PLAT_EDGE + 1.7 <= la[0] <= 12.0 - 1.7) or abs(la[1] - hA["z_back"]) > 1e-6:
        hs.append("halt lift not in the back wall beside the east platform")
    for p in PIERS:
        if hA["z_front"] - 0.5 < p["z"] < E["S"][hA["m0"]] + 1.5:
            hs.append("pier at z %.0f stands on the L4 street in front of the glass" % p["z"])
    say("halt stairs and lift in hall A: east halt stair %s (%.0f x %.1f m, %d flights), well A %s with a landing at "
        "%.1f, halt lift at x %.0f in the back wall; no pier on the L4 street: %s"
        % (str(srt), srt[1] - srt[0], srt[3] - srt[2], HALT["stair"]["flights"], str(wr), PLAT_Y, la[0],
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
        if p["crosshead"][2] < fb["y"] + 3.0:
            pb.append("crosshead too low over the footway")
    lanes = fr[1] - fr[0]
    if lanes < 6.0:
        pb.append("footway %.1f m" % lanes)
    gaps = [b["z"] - a["z"] for a, b in zip(PIERS[:-1], PIERS[1:])]
    say("L4 footbridge under the viaduct: x %.0f..%.0f, z %.0f..%.0f at y 244, one structure with the rail deck; "
        "%d piers on twin legs at x +-10..12 (spans %.0f..%.0f m), footway %.0f m clear between the legs: %s"
        % (fr[0], fr[1], fr[2], fr[3], len(PIERS), min(gaps), max(gaps), lanes, "OK" if not pb else "FAIL %s" % pb[:3]))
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
                    if yy > sp and math.hypot(abs(xx), yy - sp) > R + 0.2 and not _solid_at(xx, yy, zz):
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
    if gar["letter_h"] < 12.0 or the["letter_h"] >= gar["letter_h"] or the["y"][0] < gar["y"][1]:
        sbad.append("letter sizes or order")
    if gar["y"][0] < TEMPLE["y1"] or sg["z"] > TEMPLE_FRONT or sg["z"] < t[2]:
        sbad.append("not standing on the roof edge")
    dd, sh, ck = TEMPLE["door"], TEMPLE["shell"], TEMPLE["clock"]
    if not (dd["y"][1] <= sh["y"] + 0.01 and sh["y"] + sh["r"] <= ck["y"] - ck["r"] + 0.01 and
            ck["y"] + ck["r"] <= TEMPLE["y1"] - 0.5 and sh["r"] <= TEMPLE_HW):
        sbad.append("door, shell and clock do not stack under the roof")
    if sh["r"] < 1.8 * 9.0 - 1e-6:
        sbad.append("shell not about twice the old size")
    # the door is reached on foot: a stair from the summit to the sill fits in front of the door
    gs = [q for q in STAIRS if q["id"] == "GUILD_STEPS"]
    if not gs or abs(gs[0]["rise"] - (dd["y"][0] - 568.0)) > 0.01 or gs[0]["length"] > 4.0 + 1e-6 or \
            gs[0]["risers_per_flight"] > MAX_RISERS or abs(TEMPLE["podium"][3] - TEMPLE_FRONT - 4.0) > 0.01:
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
    say("longest street run between two ways up or down: %.0f m (%s)%s" % (worst[0], worst[1],
                                                                           "" if worst[0] <= 160 else "  (over 150)"))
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
    # 3. the glass cascade
    for h in HALLS:
        _hall_glass(sc, h, anchors)
        bx = h["bridge"]["rect"]
        sc.box(bx[0], bx[1], h["bridge"]["y"] - 1.8, h["bridge"]["y"], bx[2], bx[3], mat=FA, name="hallbridge")
    # 4. summit: guild hall, bar, lookout
    tp = TEMPLE["podium"]
    sc.box(tp[0], tp[1], 568.0, GUILD_SILL, tp[2], tp[3], mat=C, name="temple_podium", skip="b")
    t = TEMPLE["rect"]
    sc.box(t[0], t[1], GUILD_SILL, TEMPLE["y1"], t[2], t[3], mat=C, name="temple", skip="b")
    dd = TEMPLE["door"]
    sc.quad([(dd["x"][0], dd["y"][0], dd["z"] + 0.05), (dd["x"][1], dd["y"][0], dd["z"] + 0.05),
             (dd["x"][1], dd["y"][1], dd["z"] + 0.05), (dd["x"][0], dd["y"][1], dd["z"] + 0.05)],
            ("#c57d3f", "#f0a750"), kind="glow", name="temple_door")
    sh = TEMPLE["shell"]
    # the bronze shell: a half-round fan of 9 ribs leaning out from the face (top edge sh["proj"] proud)
    nfan = 9
    for i in range(nfan):
        a0_, a1_ = math.pi * i / nfan, math.pi * (i + 1) / nfan
        tri = [(0.0, sh["y"], dd["z"] + 0.3),
               (sh["r"] * math.cos(a0_), sh["y"] + sh["r"] * math.sin(a0_), dd["z"] + sh["proj"] * math.sin(a0_) + 0.3),
               (sh["r"] * math.cos(a1_), sh["y"] + sh["r"] * math.sin(a1_), dd["z"] + sh["proj"] * math.sin(a1_) + 0.3)]
        sc.quad(tri, ("#6e5534", "#a07a44") if i % 2 == 0 else ("#5e472b", "#8a6a3c"), kind="glow",
                name="temple_shell")
    ck = TEMPLE["clock"]
    sc.quad([(ck["r"] * math.cos(2 * math.pi * i / 16), ck["y"] + ck["r"] * math.sin(2 * math.pi * i / 16),
              ck["z"]) for i in range(16)], ("#c9a46a", "#efd39a"), kind="glow", name="temple_clock")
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
    # the front glass: vertical strips from the floor to the arch; around hall A's portal, the strips over the
    # portal start above it. The lower part (to the springing) warm, the half-round brighter.
    brk = list(xs_arc)
    portal = None
    if h["id"] == "A":
        px, py = PORTAL["x"], PORTAL["y"]
        portal = (px, py)
        brk += [px[0], px[1]]
    brk = sorted(set(round(b, 4) for b in brk))
    for xa, xb in zip(brk[:-1], brk[1:]):
        if xb - xa < 1e-3:
            continue
        ta, tb = top_at(xa), top_at(xb)
        spans = [(y0, None)]
        if portal and portal[0][0] - 1e-6 <= xa and xb <= portal[0][1] + 1e-6:
            spans = [(y0, portal[1][0]), (portal[1][1], None)]
        for ya, yb in spans:
            if yb is not None:
                sc.quad([(xa, ya, zf), (xb, ya, zf), (xb, yb, zf), (xa, yb, zf)], WARM_FRONT, kind="glow",
                        name="hall_front")
                continue
            if ya < sf:
                sc.quad([(xa, ya, zf), (xb, ya, zf), (xb, sf, zf), (xa, sf, zf)], WARM_FRONT, kind="glow",
                        name="hall_front")
                ya = sf
            sc.quad([(xa, ya, zf), (xb, ya, zf), (xb, tb, zf), (xa, ta, zf)], ("#9a6a40", "#d89654"), kind="glow",
                    name="hall_gable")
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
    import gk3d as G
    zb, zp = HALT["z_back"], HALT["z_platform"][1]
    zbuf = HALT["z_buffers"]
    zf = HALLS[0]["z_front"]
    # the platform galleries (inside hall A, and out on the viaduct head up to PLAT_OUT): no canopies
    if HALT["concourse"] > 0:
        sc.box(-12.0, 12.0, PLAT_Y - 1.2, PLAT_Y, zb, zbuf, mat=G.FLOOR, name="halt_concourse")
    for xa, xb in HALT["platforms"]:
        sc.box(xa, xb, PLAT_Y - 1.2, PLAT_Y, zbuf, zp, mat=G.FLOOR, name="halt_platform")
    ge = HALT["gallery_east"]
    sc.box(ge[0], ge[1], PLAT_Y - 1.2, PLAT_Y, ge[2], ge[3], mat=G.FLOOR, name="halt_gallery")
    # buffers
    sc.box(-1.8, 1.8, DECK_TOP, DECK_TOP + 1.4, zbuf, zbuf + 1.0, mat=G.CONCRETE_DARK, name="halt_buffers", skip="b")
    # the train
    tz0, tz1 = HALT["train"]["z"]
    sc.box(-TRAIN_W / 2, TRAIN_W / 2, DECK_TOP + 0.6, TRAIN_ROOF, tz0, tz1, mat=G.CONCRETE_DARK, name="train", skip="b")
    # the viaduct: rail deck at 262.4 from the buffers through the portal and south into the city; the L4
    # footway is slung under it at 244 (BRIDGES)
    zc = VIADUCT_END_Z
    sc.box(-6.0, 6.0, DECK_TOP - 3.0, DECK_TOP, zbuf, zf - 0.3, mat=G.FASCIA, name="viaduct_in_hall")
    sc.box(-6.0, 6.0, DECK_TOP - 3.0, DECK_TOP, zf + 0.3, zc, mat=G.FASCIA, name="viaduct")
    for p in PIERS:
        z0, z1 = p["z_range"]
        for xa, xb in p["legs"]:
            sc.box(xa, xb, p["y0"], p["y1"], z0, z1, mat=G.FASCIA, name="viaduct_pier", skip="b")
        c = p["crosshead"]
        sc.box(c[0], c[1], c[2], c[3], z0, z1, mat=G.FASCIA, name="viaduct_crosshead")
    anchors["halt"] = dict(HALT, viaduct_z=(zp, zc), piers=PIERS)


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
