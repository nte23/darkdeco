#!/usr/bin/env python3
"""spiral2_place.py -- THE SPIRAL with fine steps (spiral2_model), the close view.

The south-west corner of lap 2, seen from a neighbouring balcony about 45 m out and 25 m above the
L4 street. The L4 promenade (S4) runs from the corner east along the city face: the arcade shops
with their maroon awnings, the corner cafe with its umbrellas, the planter edge with palms and
lamps, walkers. At the corner the street turns north up the west face on corner 5's broad flight
block (solid side walls, lamps, a planter of palms). Over everything the fine garden ledges step
up like hanging gardens: vine curtains, palms, red flowers and a few tall lit loggias of the
garden flats. Down the promenade to the east stands hall A, the broad half-round palm house, with
the viaduct and the streamliner running into its portal, and hall B above it. A near-black city
tower crops the left edge.

    python gardens/concepts/spiral2_place.py                 full quality, preset mid
    python gardens/concepts/spiral2_place.py --fast          ss=1 preview
    python gardens/concepts/spiral2_place.py --preset broad  another width (the model moves with it)
    python gardens/concepts/spiral2_place.py --massing       bare near-LOD massing only (camera tests)
    --out PATH, --cam X,Y,Z,YAW,V0[,F] (local metres), --print-cam (projections of key points only)

Every position comes from spiral2_model.py (imported fresh on each run); this script only paints.
"""
import math
import os
import sys
import time


def _arg(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
    return default


os.environ["SPIRAL2_PRESET"] = _arg("--preset", os.environ.get("SPIRAL2_PRESET", "mid"))
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

import numpy as np                                   # noqa: E402
from layerkit import Kit                             # noqa: E402
from cam import Cam                                  # noqa: E402
from gk3d import Scene, backdrop, CONCRETE, CONCRETE_DARK, PARAPET, NEAR  # noqa: E402
import gkflora as gf                                 # noqa: E402
import spiral2_model as M                            # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"

# ---------------------------------------------------------------------------------------------
# the model's numbers this picture is about (all read from the model)
# ---------------------------------------------------------------------------------------------
S4 = M.STRIPS[4]                 # the L4 street on the south face (lap 2's first street)
S5 = M.STRIPS[5]                 # the lap-2 street on the west face; corner 5 climbs onto it
Y4 = S4["y"]                     # 244
ZR = S4["r"][0]                  # riser foot behind S4 (the shop band line)
ZE = S4["r"][1]                  # S4's outer edge
FL5 = S5["flight"]               # corner 5: from S4's west end north up onto S5
XW = -FL5["r_out"]               # the west face's flight block outer wall (x)
HALL_A = M.HALLS[0]
HALT = M.HALT
BAR = "#1d2122"
PLANTER_MAT = PARAPET.tinted("planter_dark", 0.72)
NEAR_DARK = NEAR.tinted("near_darker", 0.62)
K_FLIGHT = 5
STREETS = ("S4", "S5", "S8", "S9", "S12", "S13")   # the street shelves in this view (lit arcades)
VAULT_CONC = CONCRETE.tinted("vault_conc", 0.95)


def default_cam():
    # from a city roof terrace off the south-west of lap 2: 40 m east of the corner flight's outer wall,
    # 120 m south of the L4 street's edge, 24 m above the street, looking north-east. From here the three
    # half-round fronts stand one above the other about 55 degrees off their axis (broad, not slivers),
    # the L4 promenade with its shops and cafe runs across the middle, and corner 5's flight block climbs
    # at the left. The yaw is aimed so that hall A's east fin lands at u 1600 in every preset.
    pos = (XW + 40.0, Y4 + 24.0, ZE + 120.0)
    xe = HALL_A["x"][1] + 5.0
    bearing = math.degrees(math.atan2(xe - pos[0], -(HALL_A["z_front"] - pos[2])))
    yaw = bearing - math.degrees(math.atan((1600.0 - 836.0) / 1000.0))
    # v0: hall A's crest lands at v 432 in every preset (mid gives about 604)
    c = Cam(pos, yaw_deg=yaw, f=1000.0, u0=836.0, v0=0.0)
    u, v, d = c.project((0.0, HALL_A["gable"]["crest_y"], HALL_A["z_front"]))
    return dict(pos=pos, yaw_deg=round(yaw, 2), f=1000.0, u0=836.0, v0=round(432.0 - v, 1))


def parse_cam():
    c = default_cam()
    spec = _arg("--cam")
    if spec:
        v = [float(t) for t in spec.split(",")]
        c["pos"], c["yaw_deg"], c["v0"] = (v[0], v[1], v[2]), v[3], v[4]
        if len(v) > 5:
            c["f"] = v[5]
    return c


def P(f, a, r, y):
    x, z = M.to_xz(f, a, r)
    return (x, y, z)


def OUTN(f):
    n = M.NORMAL[f]
    return (n[0], 0.0, n[1])


def ALONG(f):
    """unit vector of increasing a on face f (world x, z)"""
    p, q = M.to_xz(f, 0.0, 0.0), M.to_xz(f, 1.0, 0.0)
    return (q[0] - p[0], 0.0, q[1] - p[1])


# ---------------------------------------------------------------------------------------------
# the architect's massing, filtered (the hall ribs are repainted thin, over the palms inside)
# ---------------------------------------------------------------------------------------------
class Filtered:
    DROP = {"hall_vault_rib", "lift_slot", "hall_rib", "hall_transom", "hall_vault_end"}

    def __init__(self, sc):
        self.sc = sc

    def __getattr__(self, k):
        return getattr(self.sc, k)

    def box(self, x0, x1, y0, y1, z0, z1, mat=CONCRETE, name=None, skip=""):
        if name in self.DROP:
            return []
        if name == "planter":
            mat = PLANTER_MAT
        return self.sc.box(x0, x1, y0, y1, z0, z1, mat=mat, name=name, skip=skip)

    def quad(self, pts, *a, name=None, **kw):
        if name in self.DROP:
            return None
        if name == "hall_vault":
            # the vault's flank, seen from the side: slate concrete (a solid roof sunk into the mountain),
            # so only the half-round glass front glows and the hall never reads as a tube
            xs = [p[0] for p in pts]
            ys = [p[1] for p in pts]
            zm = sum(p[2] for p in pts) / len(pts)
            h = min(M.HALLS, key=lambda hh: abs(zm - (hh["z_front"] + hh["z_vault"]) / 2))
            xc, sf = (h["x"][0] + h["x"][1]) / 2, h["gable"]["spring_y"]
            mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
            out = (mx - xc, my - sf, 0.0)
            kw = dict(kw)
            kw["kind"] = "wall"
            return self.sc.quad(M._oriented([tuple(p) for p in pts], out), VAULT_CONC, name="hall_vault_conc", **kw)
        return self.sc.quad(pts, *a, name=name, **kw)


# ---------------------------------------------------------------------------------------------
# a corner flight block: the riser-side wall, washes, and its life
# ---------------------------------------------------------------------------------------------
def flight_inner_wall(sc, k):
    """a solid 1.2 m wall on the riser side of the flight (the planter side already has one)"""
    s = M.STRIPS[k]
    f, fl, st = s["face"], s["flight"], s["stair"]
    r0 = fl["stair_r"][0]
    a, y = fl["a0"], fl["y0"]
    run, lg, rf = st["run_per_flight"], st["landing"], st["rise_per_flight"]
    rin, rout = r0 - 0.0, r0 + 1.0
    for i in range(st["flights"]):
        ae = a + run
        al = ae + (lg if i < st["flights"] - 1 else 0.0)
        pts = [P(f, a, rout, y - 0.3), P(f, a, rout, y + 1.2), P(f, ae, rout, y + rf + 1.2)]
        if al > ae:
            pts.append(P(f, al, rout, y + rf + 1.2))
        pts.append(P(f, al, rout, y - 0.3))
        sc.quad(M._oriented(pts, OUTN(f)), PARAPET, kind="wall", name="flight_inner")
        top = [P(f, a, rin, y + 1.2), P(f, a, rout, y + 1.2), P(f, ae, rout, y + rf + 1.2), P(f, ae, rin, y + rf + 1.2)]
        sc.quad(M._oriented(top, (0.0, 1.0, 0.0)), PARAPET, kind="top", name="flight_inner_top")
        if al > ae:
            sc.quad(M._oriented([P(f, ae, rin, y + rf + 1.2), P(f, ae, rout, y + rf + 1.2), P(f, al, rout, y + rf + 1.2),
                                 P(f, al, rin, y + rf + 1.2)], (0.0, 1.0, 0.0)), PARAPET, kind="top",
                    name="flight_inner_top")
        a, y = al, y + rf


def flight_washes(sc, k):
    s = M.STRIPS[k]
    f, fl, st = s["face"], s["flight"], s["stair"]
    a, y = fl["a0"], fl["y0"]
    r0, rb = fl["stair_r"]
    for i in range(st["flights"]):
        sc.wash(P(f, a + 1.0, r0 + 1.8, y + 1.6), 5.0, 0.9)
        sc.wash(P(f, a + 1.0, rb - 1.0, y + 1.6), 4.0, 0.7)
        a += st["run_per_flight"]
        y += st["rise_per_flight"]
        if i < st["flights"] - 1:
            sc.wash(P(f, a + st["landing"] / 2, (r0 + rb) / 2, y + 0.8), 7.0, 1.0)
            a += st["landing"]


def flight_life(kit, cam, rs, k, people=True, lift=2.5):
    """corner k's flight block: bollards on both side walls, a lantern at each flight foot on both
    walls, the planter on the outer side (palms, bushes, red flowers), vines over its outer wall,
    people climbing"""
    s = M.STRIPS[k]
    f, fl, st = s["face"], s["flight"], s["stair"]
    a0, a1 = fl["a0"], fl["a1"]
    r0, rb = fl["stair_r"]
    r_out = fl["r_out"]
    y0 = fl["y0"]

    def yat(a):
        return M.stair_height(st, y0, a - a0)

    def zz(q):
        return cam.depth(q) - lift

    a = a0
    for i in range(st["flights"]):
        for rr in (r0 + 0.5, rb + 0.5):
            q = P(f, a + 0.6, rr, yat(a + 0.6) + 1.2)
            gf.lantern(kit, cam, q, 0.8, z=zz(q))
        a += st["run_per_flight"] + st["landing"]
    for a in np.arange(a0 + 3.5, a1 - 1.0, 7.0):
        q = P(f, a, rb + 0.55, yat(a) + 1.2)
        gf.bollard(kit, cam, q, 0.9, z=zz(q))
    rc = (rb + M.SIDE_WALL + r_out) / 2
    a = a0 + 1.0
    j = 0
    while a < a1 - 1.0:
        y = yat(a) + 1.2
        if j % 6 == 3:
            q = P(f, a, rc, y)
            gf.palm(kit, cam, q, rs.uniform(8.0, 11.5), kind="feather" if j % 2 else "fan", lit=0.5,
                    seed=800 + 50 * k + j, lean=rs.uniform(-0.5, 0.5), z=zz(q))
            q = P(f, a, rc + 1.0, y + 0.1)
            gf.uplight(kit, cam, q, 2.8, 0.9, z=zz(q))
        elif rs.rand() < 0.55:
            q = P(f, a, rc + rs.uniform(-1.2, 1.2), y)
            gf.bush(kit, cam, q, rs.uniform(1.8, 2.8), rs.uniform(1.1, 1.9), lit=0.75, seed=820 + 50 * k + j, z=zz(q))
        else:
            q = P(f, a, rc + rs.uniform(-1.2, 1.2), y)
            gf.fern(kit, cam, q, rs.uniform(1.0, 1.5), lit=0.8, seed=840 + 50 * k + j, z=zz(q))
        if j % 4 == 2:
            q = P(f, a + 0.4, rc + 1.2, y + 0.5)
            gf.flowers(kit, cam, q, 1.1, seed=860 + 50 * k + j, z=zz(q))
        a += rs.uniform(2.4, 3.4)
        j += 1
    a = a0
    i = 0
    while a < a1:
        b = min(a1, a + 9.0)
        q = P(f, (a + b) / 2, r_out + 0.06, yat((a + b) / 2))
        gf.vines(kit, cam, P(f, a, r_out + 0.06, yat(a) + 1.2), P(f, b, r_out + 0.06, yat(b) + 1.2),
                 drop_m=(2.0, 6.0), seed=880 + 50 * k + i, density=0.6, lit=0.55, z=zz(q))
        a = b
        i += 1
    # garden flats in the notch's cut wall beside the climb: a few tall windows over the side wall
    a = a0 + 8.0
    j = 0
    while a < a1 - 4.0:
        ys = yat(a)
        top = fl["y1"] + (st["rise_per_flight"] if j % 2 else 0.0)
        if top - ys > 7.5:
            for q in range(2):
                gf.window(kit, cam, P(f, a + q * 2.4, r0 - 0.03, ys + 2.6), ALONG(f), w_m=1.6,
                          h_m=min(5.2, top - ys - 3.5), lit=bool(j % 2 == 0 and q == 0), seed=990 + 7 * k + 3 * j + q)
            gf.lantern(kit, cam, P(f, a - 1.2, r0 - 0.3, ys + 3.4), 0.6)
        a += rs.uniform(13.0, 19.0)
        j += 1
    # vine curtains from the street edge above, down the cut wall beside the climb
    yt = M.LV[fl["m_hi"] + 1] + 0.6
    a = a0 + 3.0
    i = 0
    while a < a1 - 2.0:
        b = min(a1 - 1.0, a + rs.uniform(7.0, 12.0))
        gf.vines(kit, cam, P(f, a, r0 - 0.08, yt), P(f, b, r0 - 0.08, yt), drop_m=(4.0, 13.0), seed=940 + 13 * k + i,
                 density=0.75, lit=0.5)
        a = b + rs.uniform(2.0, 6.0)
        i += 1
    if people:
        a = a0 + 2.0
        while a < a1 - 3.0:
            q = P(f, a, rs.uniform(r0 + 2.0, rb - 1.5), yat(a))
            gf.person(kit, cam, q, "stairs", flip=bool(rs.rand() < 0.4), z=zz(q))
            if rs.rand() < 0.35:
                q2 = P(f, a + 0.6, rs.uniform(r0 + 2.0, rb - 1.5), yat(a + 0.6))
                gf.person(kit, cam, q2, "stairs", flip=bool(rs.rand() < 0.4), z=zz(q2))
            a += rs.uniform(3.5, 7.0)


# ---------------------------------------------------------------------------------------------
# the streets: shops, arcade cornice, cafe, planter edge, people
# ---------------------------------------------------------------------------------------------
def street_shops(floors=STREETS):
    return [s for s in M.SHOPS if s["floor"] in floors and s["p0"] is not None]


def shop_out(s):
    st = M.STRIPS[int(s["floor"][1:])]
    return OUTN(st["face"])


def street_solids(sc, cam):
    for s in street_shops():
        n = shop_out(s)
        p0, p1 = np.array(s["p0"]), np.array(s["p1"])
        lo, hi = np.minimum(p0, p1), np.maximum(p0, p1)
        y = p0[1]
        # the arcade's cornice over the shop band, 1.6 m deep
        x0, x1, z0, z1 = lo[0], hi[0], lo[2], hi[2]
        if abs(n[2]) > 0.5:
            z0, z1 = z0, z0 + 1.6
        else:
            x0, x1 = x0 - 1.6, x0
        sc.box(x0, x1, y + M.SHOP_H + 0.4, y + M.SHOP_H + 1.4, z0, z1, mat=CONCRETE_DARK, name="cornice", skip="bn")
        mid = (p0 + p1) / 2
        L = float(np.linalg.norm(p1 - p0))
        if cam.depth(tuple(mid)) < 400:
            sc.wash((mid[0] + n[0] * 2.5, y + 1.4, mid[2] + n[2] * 2.5), 6.0 + 0.6 * L, 1.8)
    for (x, z) in planter_palm_pts():
        sc.wash((x, Y4 + 1.2, z), 4.5, 0.8)
    # hall A's light on its forecourt and the walk in front of it
    x0, x1 = HALL_A["x"]
    for x in np.arange(x0 + 8.0, x1, 18.0):
        sc.wash((x, Y4 + 1.0, ZR + 5.0), 16.0, 1.1)


ARCADES = None


def arcade_pockets():
    """short lit arcades (two or three shopfronts) at the riser foot of the street shelves above S4,
    where the model has no shop: pockets, about one every 45 m, never a continuous ribbon"""
    global ARCADES, FLIGHT_ZONES
    if ARCADES is not None:
        return ARCADES
    if FLIGHT_ZONES is None:
        FLIGHT_ZONES = _flight_zones()
    rs = np.random.RandomState(31)
    out = []
    for k in (8, 9, 12, 13):
        st = M.STRIPS[k]
        f, y, r_in = st["face"], st["y"], st["r"][0]
        a0, a1 = st["a"]
        halls = [h for h in M.HALLS if abs(h["y0"] - y) < 0.5]
        shops_a = []
        for sh in M.SHOPS:
            if sh["floor"] == "S%d" % k and sh["p0"] is not None:
                shops_a.append(sorted((M.to_ar(f, sh["p0"][0], sh["p0"][2])[0], M.to_ar(f, sh["p1"][0], sh["p1"][2])[0])))
        bands = [b["a"] for b in M.BAND_RUNS if b["face"] == f]
        a = a0 + rs.uniform(8.0, 30.0)
        while a < a1 - 25.0:
            n = 2 + int(rs.rand() < 0.5)
            b = a + 8.0 * n
            pts = [M.to_xz(f, aa, r_in + 1.0) for aa in np.arange(a, b + 0.1, 2.0)]
            bad = any(zx0 - 3 <= x <= zx1 + 3 and zz0 - 3 <= z <= zz1 + 3
                      for (x, z) in pts for (zx0, zx1, zz0, zz1) in FLIGHT_ZONES)
            bad = bad or any(h["x"][0] - 14.0 < x < h["x"][1] + 14.0 for (x, z) in pts for h in halls) * (f == "S")
            bad = bad or any(not (b < s0 - 4 or a > s1 + 4) for (s0, s1) in shops_a)
            bad = bad or any(a - 12.0 < c < b + 12.0 for c in bands)
            if not bad:
                out.append((k, a, b))
                a = b + rs.uniform(30.0, 55.0)
            else:
                a += 9.0
    ARCADES = out
    return out


def arcade_solids(sc, cam):
    for (k, a, b) in arcade_pockets():
        st = M.STRIPS[k]
        f, y, r_in = st["face"], st["y"], st["r"][0]
        if cam.depth(P(f, (a + b) / 2, r_in, y)) > 470:
            continue
        n = OUTN(f)
        rc = M.rect_af(f, a, b, r_in, r_in + 1.6)
        sc.box(rc[0], rc[1], y + M.SHOP_H + 0.4, y + M.SHOP_H + 1.4, rc[2], rc[3], mat=CONCRETE_DARK, name="cornice",
               skip="bn")
        for aa in np.arange(a + 4.0, b, 8.0):
            q = P(f, aa, r_in + 2.5, y + 1.4)
            sc.wash(q, 7.0, 1.5)


def arcade_life(kit, cam, rs):
    for i, (k, a, b) in enumerate(arcade_pockets()):
        st = M.STRIPS[k]
        f, y, r_in = st["face"], st["y"], st["r"][0]
        if cam.depth(P(f, (a + b) / 2, r_in, y)) > 470:
            continue
        for j, aa in enumerate(np.arange(a, b - 1.0, 8.0)):
            gf.shopfront(kit, cam, P(f, aa + 0.3, r_in + 0.02, y), P(f, aa + 7.7, r_in + 0.02, y), height_m=5.2,
                         awning="maroon" if (i + j) % 3 else "slate", inside=("display", "figures", "cafe")[(i + j) % 3],
                         seed=300 + 7 * i + j, door=True, wash=False)
        gf.vines(kit, cam, P(f, a, r_in + 1.65, y + M.SHOP_H + 0.4), P(f, b, r_in + 1.65, y + M.SHOP_H + 0.4),
                 drop_m=(0.6, 2.2), seed=340 + i, density=0.85, lit=0.6)
        for aa in np.arange(a + 2.0, b, 6.0):
            gf.person(kit, cam, P(f, aa + rs.uniform(-2, 2), r_in + rs.uniform(4.0, 10.0), y), "walker",
                      flip=bool(rs.rand() < 0.5))


def planter_palm_pts():
    pts = []
    x = -M.STRIPS[4]["a"][1] + 6.0
    hx0, hx1 = HALL_A["x"]
    while x < hx1 + 60.0:
        if not (hx0 - 4 < x < hx1 + 4) and not (-14.0 < x < 14.0):
            pts.append((x, ZE - 1.8))
        x += 13.25
    return pts


def shops(kit, cam, rs):
    for i, s in enumerate(street_shops()):
        p0, p1 = np.array(s["p0"]), np.array(s["p1"])
        if cam.depth(tuple((p0 + p1) / 2)) > 450:
            continue
        n = np.array(shop_out(s))
        big = s["kind"] == "cafe"
        aw = "maroon" if (big or i % 4 != 1) else "slate"
        inside = "cafe" if big else ("figures" if i % 3 == 2 else "display")
        r = (p1 - p0) / np.linalg.norm(p1 - p0)
        q0, q1 = p0 + r * 0.3 + n * 0.02, p1 - r * 0.3 + n * 0.02
        gf.shopfront(kit, cam, tuple(q0), tuple(q1), height_m=5.2 if not big else 5.6,
                     awning=aw, inside=inside, seed=11 + i, door=not big, wash=False)
        # trailing plants from the cornice
        top = M.SHOP_H + 0.4
        if rs.rand() < 0.75:
            gf.vines(kit, cam, tuple(p0 + n * 1.65 + np.array([0, top, 0])), tuple(p1 + n * 1.65 + np.array([0, top, 0])),
                     drop_m=(0.6, 2.4), seed=200 + i, density=0.85, lit=0.6)
        L = float(np.linalg.norm(p1 - p0))
        for j, t in enumerate(np.arange(0.8, L, 1.7)):
            q = p0 + r * t + n * 0.9 + np.array([0, top + 1.0, 0])
            gf.fern(kit, cam, tuple(q), 0.8, lit=0.55, seed=230 + 9 * i + j)


def cafe(kit, cam, rs):
    """the corner cafe's terrace on the walk in front of it (tables, umbrellas, seated figures)"""
    k = 0
    for s in street_shops(("S4",)):
        if s["kind"] != "cafe":
            continue
        x0, x1 = sorted((s["p0"][0], s["p1"][0]))
        for x in np.arange(x0 + 0.8, x1 - 0.5, 3.0):
            for row, z in enumerate((ZR + 2.4, ZR + 5.6, ZR + 8.8)):
                xx = x + (1.5 if row == 1 else 0.0)
                gf.cafe_table(kit, cam, (xx, Y4, z), seats=2, seed=40 + k, occupied=0.8)
                if row > 0 and (k % 2 == 0):
                    gf.umbrella(kit, cam, (xx, Y4, z), 1.8)
                k += 1
    # a second small terrace by the flight foot (a flower kiosk's tables)
    x0 = -M.STRIPS[4]["a"][1] + 4.0
    for j, x in enumerate(np.arange(x0, x0 + 12.0, 3.4)):
        gf.cafe_table(kit, cam, (x, Y4, ZR + 11.5), seats=2, seed=90 + j, occupied=0.6)
        if j % 2 == 0:
            gf.umbrella(kit, cam, (x, Y4, ZR + 11.5), 1.6)


def planter_edge(kit, cam, rs, anchors, floors=STREETS):
    """the streets' planter edges (the model's near-LOD troughs): planting on top, vines over the
    outer edge down the ledges below, palms with lamps along S4"""
    lines = [p for p in anchors.get("planter_lines", []) if p["floor"] in floors]
    for i, pl in enumerate(lines):
        p0, p1 = np.array(pl["p0"]), np.array(pl["p1"])
        if cam.depth(tuple((p0 + p1) / 2)) > 380:
            continue
        st = M.STRIPS[int(pl["floor"][1:])]
        n = np.array(OUTN(st["face"]))
        L = float(np.linalg.norm(p1 - p0))
        r = (p1 - p0) / max(L, 1e-6)
        t = 0.5
        k = 0
        while t < L - 0.4:
            c = rs.rand()
            p = p0 + r * t + n * rs.uniform(-0.5, 0.5)
            if c < 0.42:
                gf.fern(kit, cam, tuple(p), rs.uniform(0.9, 1.4), lit=0.8, seed=700 + 31 * i + k)
            elif c < 0.86:
                gf.bush(kit, cam, tuple(p), rs.uniform(1.5, 2.4), rs.uniform(1.2, 2.0), lit=0.75, seed=720 + 31 * i + k)
            else:
                gf.flowers(kit, cam, tuple(p + np.array([0, 0.5, 0]) + n * 0.4), 1.0, seed=740 + 31 * i + k)
            t += rs.uniform(1.4, 2.2)
            k += 1
        e0 = p0 + n * 1.56 + np.array([0, 0.0, 0])
        e1 = p1 + n * 1.56
        gf.vines(kit, cam, tuple(e0), tuple(e1), drop_m=(2.0, 7.0), seed=780 + i, density=0.7, lit=0.5)
    cafes = [sorted((c["p0"][0], c["p1"][0])) for c in street_shops(("S4",)) if c["kind"] == "cafe"]
    for j, (x, z) in enumerate(planter_palm_pts()):
        gp = (x, Y4 + 1.15, z)
        if not (50.0 < cam.depth(gp) < 380) or any(c0 - 10.0 < x < c1 + 8.0 for c0, c1 in cafes):
            continue
        gf.palm(kit, cam, gp, rs.uniform(9.0, 12.5), kind="feather" if j % 3 else "fan", lit=0.5, seed=760 + j,
                lean=rs.uniform(-0.5, 0.5))
        gf.uplight(kit, cam, (x, Y4 + 1.2, z + 0.8), 3.0, 0.9)
        if j % 2 == 0:
            gf.lantern(kit, cam, (x + 6.0, Y4 + 3.2, ZE - 1.0), 0.7)


def street_palms(kit, cam, rs):
    """the palm row along the planter edge of every street shelf above S4 (decision 4: each street
    reads as an arcade with awnings and a palm row), kept off the hall fronts and the flight notches"""
    global FLIGHT_ZONES
    if FLIGHT_ZONES is None:
        FLIGHT_ZONES = _flight_zones()
    for k in (5, 8, 9, 12, 13):
        st = M.STRIPS[k]
        f, y = st["face"], st["y"]
        r_out = st["r"][1]
        a0, a1 = st["a"]
        halls = [h for h in M.HALLS if abs(h["y0"] - y) < 0.5]
        for j, a in enumerate(np.arange(a0 + 5.0, a1 - 5.0, 13.0)):
            p = P(f, a + rs.uniform(-1.5, 1.5), r_out - 1.8, y + 1.15)
            if not (60.0 < cam.depth(p) < 460.0):
                continue
            if any(zx0 - 2 <= p[0] <= zx1 + 2 and zz0 - 2 <= p[2] <= zz1 + 2 for (zx0, zx1, zz0, zz1) in FLIGHT_ZONES):
                continue
            if f == "S" and any(h["x"][0] - 10.0 < p[0] < h["x"][1] + 10.0 for h in halls):
                continue
            gf.palm(kit, cam, p, rs.uniform(8.0, 11.0), kind="feather" if j % 3 else "fan", lit=0.5,
                    seed=2600 + 41 * k + j, lean=rs.uniform(-0.4, 0.4))
            gf.uplight(kit, cam, P(f, a, r_out - 1.2, y + 1.2), 2.8, 0.9)


def street_people(kit, cam, rs):
    x = -M.STRIPS[4]["a"][1] + 2.0
    hx0, hx1 = HALL_A["x"]
    k = 0
    while x < hx1 + 40.0:
        z = ZR + rs.uniform(4.5, M.D - 4.0)
        gf.person(kit, cam, (x, Y4, z), "walker" if rs.rand() < 0.75 else "bridge", flip=bool(rs.rand() < 0.5))
        if rs.rand() < 0.3:
            gf.person(kit, cam, (x + 0.8, Y4, z + 0.4), "walker", flip=bool(k % 2))
        x += rs.uniform(3.0, 7.0) if x < -120 else rs.uniform(6.0, 13.0)
        k += 1
    # the west street above the flight head
    s5 = M.STRIPS[5]
    for a in np.arange(FL5["a1"] + 3.0, FL5["a1"] + 120.0, 9.0):
        gf.person(kit, cam, P("W", a + rs.uniform(-2, 2), rs.uniform(s5["r"][0] + 5, s5["r"][1] - 4), s5["y"]),
                  "walker", flip=bool(rs.rand() < 0.5))


# ---------------------------------------------------------------------------------------------
# the fine ledges: garden flats, planted lips, vine curtains, a few tall lit windows
# ---------------------------------------------------------------------------------------------
def visible_ledges(cam, maxd=430.0):
    out = []
    for l in M.LEDGES:
        if l["face"] not in ("S", "W"):
            continue
        if not (3 <= l["m"] <= 34):
            continue
        a0, a1 = l["a"]
        pa, pb = P(l["face"], a0, l["r"], l["y"]), P(l["face"], a1, l["r"], l["y"])
        da, db = cam.depth(pa), cam.depth(pb)
        if max(da, db) < 5 or min(da, db) > maxd:
            continue
        ua, ub = cam.project(pa)[0], cam.project(pb)[0]
        if da > 5 and db > 5 and (max(ua, ub) < -100 or min(ua, ub) > 1772):
            continue
        for (sa, sb) in ledge_segments(l):
            q = dict(l)
            q["a"] = (sa, sb)
            out.append(q)
    return out


def _flight_zones():
    zs = []
    for st in M.STRIPS:
        fl = st["flight"]
        zs.append(M.rect_af(st["face"], fl["a0"], fl["a1"], fl["r_in"] - 4.0, fl["r_out"] + 1.0))
    return zs


FLIGHT_ZONES = None


def ledge_segments(l):
    """the ledge's a-range without the parts that run over a corner flight block (the model's LEDGES
    list keeps some ledge runs across the notches, where the tier itself is cut away)"""
    global FLIGHT_ZONES
    if FLIGHT_ZONES is None:
        FLIGHT_ZONES = _flight_zones()
    f, r, y = l["face"], l["r"], l["y"]
    a0, a1 = l["a"]
    segs, cur = [], None
    for a in np.arange(a0, a1 + 0.5, 1.0):
        a = min(a, a1)
        x, z = M.to_xz(f, a, r - 1.0)
        bad = any(zx0 <= x <= zx1 and zz0 <= z <= zz1 for (zx0, zx1, zz0, zz1) in FLIGHT_ZONES)
        if not bad and cur is None:
            cur = a
        elif bad and cur is not None:
            if a - 1.0 - cur > 4.0:
                segs.append((cur, a - 1.0))
            cur = None
    if cur is not None and a1 - cur > 4.0:
        segs.append((cur, a1))
    return segs


def ledge_solids(sc, cam, ledges, rs):
    """a low planter lip on each near ledge, and the soft uplight washes on the riser behind"""
    for l in ledges:
        f = l["face"]
        a0, a1 = l["a"]
        r = l["r"]
        a = a0 + 0.5
        while a < a1 - 2.0:
            b = min(a1 - 0.5, a + rs.uniform(14.0, 26.0))
            pm = P(f, (a + b) / 2, r, l["y"])
            if 0 < cam.depth(pm) < 280:
                rc = M.rect_af(f, a, b, r - 1.1, r)
                sc.box(rc[0], rc[1], l["y"], l["y"] + 0.7, rc[2], rc[3], mat=PLANTER_MAT, name="ledge_lip", skip="b")
            if 0 < cam.depth(pm) < 360 and rs.rand() < 0.2:
                aa = rs.uniform(a, b)
                sc.wash(P(f, aa, r - l["depth"] + 0.6, l["y"] + 0.8), rs.uniform(6.0, 9.0), rs.uniform(0.45, 0.75))
            a = b + rs.uniform(1.5, 4.0)


def ledge_life(kit, cam, rs, ledges):
    """B's dressing on C's ledges, not all alike: planted runs on the lip with gaps between, vine
    curtains over the riser below, palms with their uplights, small warm garden lights in pockets,
    and the garden flats' tall loggia windows in loose groups on the riser behind (few lit)"""
    for li, l in enumerate(ledges):
        f = l["face"]
        a0, a1 = l["a"]
        r, y, dep = l["r"], l["y"], l["depth"]
        foot = r - dep
        al = ALONG(f)
        d_mid = cam.depth(P(f, (a0 + a1) / 2, r, y))
        far = d_mid > 300
        style = (li * 7 + l["m"]) % 5          # 0 lush, 1 palms, 2 sparse ferns, 3 flowers, 4 dark (vines only)
        a = a0 + rs.uniform(0.0, 5.0)
        k = 0
        while a < a1 - 3.0:
            b = min(a1, a + rs.uniform(8.0, 20.0))
            if cam.depth(P(f, (a + b) / 2, r, y)) < 4:
                a = b + 4.0
                continue
            if style == 4:
                # a dark ledge: thin vines only, no lights, so the lit pockets stay pockets
                if rs.rand() < 0.5:
                    gf.vines(kit, cam, P(f, a, r + 0.06, y + 0.6), P(f, b, r + 0.06, y + 0.6), drop_m=(1.5, 5.0),
                             seed=3000 + 97 * li + k, density=0.45, lit=0.3)
                a = b + rs.uniform(3.0, 9.0)
                k += 1
                continue
            if rs.rand() < (0.9 if style != 2 else 0.6):
                drop = (2.5, min(10.0, (0.9 if style == 0 else 0.7) * l["riser_above"]))
                gf.vines(kit, cam, P(f, a, r + 0.06, y + 0.6), P(f, b, r + 0.06, y + 0.6), drop_m=drop,
                         seed=3000 + 97 * li + k, density=0.75 if far else (1.0 if style == 0 else 0.75), lit=0.38)
                step = 2.4 if far else 1.5
                for aa in np.arange(a + 0.5, b, step):
                    q = P(f, aa, r - 0.5, y + 0.6)
                    c = rs.rand()
                    fl_p = 0.25 if style == 3 else 0.09
                    if c < fl_p:
                        gf.flowers(kit, cam, P(f, aa, r - 0.3, y + 1.1), 1.2 if d_mid < 220 else 0.9,
                                   seed=int(4200 + aa + li))
                    elif c < 0.55:
                        gf.bush(kit, cam, q, rs.uniform(1.4, 2.4), rs.uniform(1.0, 1.9), lit=0.5,
                                seed=int(4000 + aa * 7 + li))
                    else:
                        gf.fern(kit, cam, q, rs.uniform(0.9, 1.4), lit=0.55, seed=int(4100 + aa * 5 + li))
                if rs.rand() < (0.75 if style == 1 else 0.35):
                    aa = rs.uniform(a + 1, max(a + 1.5, b - 1))
                    gf.palm(kit, cam, P(f, aa, r - dep * 0.55, y), rs.uniform(6.0, 9.5),
                            kind=("feather", "fan", "banana")[rs.randint(3)], lit=0.55, seed=int(4300 + aa + 13 * li),
                            lean=rs.uniform(-0.5, 0.5))
                    if d_mid < 200 or rs.rand() < 0.35:
                        gf.uplight(kit, cam, P(f, aa, r - dep * 0.3, y + 0.2), 2.6, 0.9)
                # a pocket of small warm garden lights now and then (never an even sprinkle)
                if rs.rand() < (0.3 if d_mid < 250 else 0.15):
                    c0 = rs.uniform(a + 1.0, max(a + 1.5, b - 4.0))
                    for aa in (c0, c0 + 2.5, c0 + 4.2):
                        if aa < b:
                            gf.uplight(kit, cam, P(f, aa, r - 0.6, y + 0.7), 2.2, 0.85)
            a = b + rs.uniform(3.0, 9.0)
            k += 1
        # the garden flats behind: tall loggia windows and doors in loose groups (few lit)
        a = a0 + rs.uniform(6.0, 20.0)
        while a < a1 - 8.0:
            n = rs.randint(1, 3) if d_mid < 130 else rs.randint(2, 5)
            lit_any = style != 4 and rs.rand() < (0.5 if d_mid < 220 else 0.2)
            hgt = min(5.0, l["riser_above"] - 3.0)
            for j in range(n):
                aa = a + j * 2.3
                lit = lit_any and (j == 0 or rs.rand() < 0.5)
                gf.window(kit, cam, P(f, aa, foot + 0.04, y + 0.8), al, w_m=1.5, h_m=hgt, lit=lit,
                          seed=int(5000 + aa + 7 * li))
            if d_mid < 230 and rs.rand() < 0.5:
                # a garden flat's door with its lamp, beside the group
                aa = a + n * 2.3 + 0.6
                gf.window(kit, cam, P(f, aa, foot + 0.04, y), al, w_m=1.6, h_m=min(4.2, l["riser_above"] - 2.5),
                          lit=bool(rs.rand() < 0.5), seed=int(5100 + aa))
                gf.lantern(kit, cam, P(f, aa + 2.4, foot + 0.3, y + 3.0), 0.6)
            a += rs.uniform(16.0, 28.0) if d_mid < 130 else (rs.uniform(13.0, 22.0) if d_mid < 340
                                                              else rs.uniform(30.0, 55.0))


def ledge_people(kit, cam, rs, ledges):
    for l in ledges:
        f = l["face"]
        a0, a1 = l["a"]
        if not (5 < cam.depth(P(f, (a0 + a1) / 2, l["r"], l["y"])) < 240):
            continue
        for _ in range(int((a1 - a0) / 50)):
            aa = rs.uniform(a0 + 2, a1 - 2)
            gf.person(kit, cam, P(f, aa, l["r"] - 1.6, l["y"]), "bridge" if rs.rand() < 0.5 else "walker",
                      flip=bool(rs.rand() < 0.5))


# ---------------------------------------------------------------------------------------------
# the glass cascade: palms and galleries inside, thin sunburst ribs over them, shoulder gardens, halo
# ---------------------------------------------------------------------------------------------
def through_front(cam, p, h):
    """where the line of sight to p crosses the hall's front plane, and whether it is inside the glass"""
    c = cam.pos
    zf = h["z_front"]
    if abs(c[2] - p[2]) < 1e-6:
        return None, False
    t = (c[2] - zf) / (c[2] - p[2])
    x = c[0] + t * (p[0] - c[0])
    y = c[1] + t * (p[1] - c[1])
    x0, x1 = h["x"]
    xc, R = (x0 + x1) / 2, (x1 - x0) / 2
    sf = h["gable"]["spring_y"]
    if not (x0 + 1.0 < x < x1 - 1.0) or y < h["y0"]:
        return (x, y), False
    top = sf + math.sqrt(max(0.0, R * R - (x - xc) ** 2))
    return (x, y), y < top - 1.0


def hall_life(kit, cam, rs):
    for hi, h in enumerate(M.HALLS):
        x0, x1 = h["x"]
        xc, R = (x0 + x1) / 2, (x1 - x0) / 2
        zf, y0 = h["z_front"], h["y0"]
        sf = h["gable"]["spring_y"]
        dg = cam.depth((xc, sf, zf))
        if dg < 5:
            continue

        def zg(x):
            # everything drawn on or behind the glass sorts 7 m in front of the front plane, so the
            # glass pieces (which gk3d may nudge forward) never cover it; nothing else stands that close
            return cam.depth((x, sf, zf)) - 7.0

        # palms standing in the hall (the model's), only where they show through the glass
        allp = [(pm["p"], pm["h"], y0, 1.0) for pm in h["palms"]]
        for g in h["galleries"]:
            for pm in g["palms"]:
                allp.append((pm["p"], pm["h"], g["y"], 0.8))
        # and a row just behind the glass, so the front reads as a palm house from any side
        for j, x in enumerate(np.arange(x0 + 0.12 * (x1 - x0), x1, 0.13 * (x1 - x0))):
            allp.append(((x + rs.uniform(-2, 2), zf - rs.uniform(4.0, 9.0)), rs.uniform(16.0, 26.0) * (R / 54.0) ** 0.5,
                         y0, 1.0))
        drawn = 0
        for j, ((px, pz), hgt, yb, sc_) in enumerate(allp):
            crown = (px, yb + hgt * 0.92, pz)
            (cx, cy), ok = through_front(cam, crown, h)
            if not ok:
                continue
            kind = ("feather", "feather", "fan", "feather", "banana")[j % 5] if hgt > 12 else ("fan", "banana")[j % 2]
            gf.palm(kit, cam, (px, yb, pz), hgt, kind=kind, lit=0.08 + 0.05 * (j % 3), seed=1500 + 37 * hi + j,
                    lean=rs.uniform(-0.6, 0.6), z=zg(cx), crown_scale=sc_)
            drawn += 1
        # the galleries: dark slab lines across the glass with small warm lamps
        bg = gf.hz(BAR, dg)
        for g in h["galleries"]:
            gy = g["y"]
            if gy > sf + R - 3:
                continue
            w = math.sqrt(max(0.0, R * R - max(0.0, gy - sf) ** 2)) if gy > sf else R
            xa, xb = xc - w + 0.8, xc + w - 0.8
            gf.stroke3d(kit, cam, [(xa, gy, zf - 0.2), (xb, gy, zf - 0.2)], 0.9, gf.hz("#2a2620", dg), z=zg(xc) - 0.05)
            gf.stroke3d(kit, cam, [(xa, gy + 1.1, zf - 0.2), (xb, gy + 1.1, zf - 0.2)], 0.12, bg, z=zg(xc) - 0.05)
            for x in np.arange(xa + 3.0, xb, 7.0):
                u, v, d = cam.project((x, gy + 0.6, zf - 0.3))
                if d > 1:
                    kit.lamp(u, v, d, r_px=max(1.0, cam.px(0.22, d)), color="#f0b46a", core="#fff0c8", halo=3.0,
                             halo_alpha=0.35, spill=None, z=zg(x) - 0.1)
            for x in np.arange(xa + 4.0, xb - 2, rs.uniform(9.0, 15.0)):
                gf.person(kit, cam, (x, gy, zf - 1.0), "bridge", flip=bool(rs.rand() < 0.5), z=zg(x) - 0.08)
        # the thin bronze sunburst over them: mullions, transom at the springing, hub, rays, arch rim
        def stroke(pts, w):
            xm = sum(p[0] for p in pts) / len(pts)
            gf.stroke3d(kit, cam, [(p[0], p[1], zf + 0.12) for p in pts], w, bg, z=zg(xm) - 0.3)

        for k in range(1, 16):
            x = x0 + k * (x1 - x0) / 16
            yt = sf + math.sqrt(max(0.0, R * R - (x - xc) ** 2))
            if hi == 0 and M.PORTAL["x"][0] - 1.5 < x < M.PORTAL["x"][1] + 1.5:
                stroke([(x, M.PORTAL["y"][1] + 2.2), (x, yt)], 0.22)
                continue
            stroke([(x, y0, 0), (x, yt, 0)], 0.3 if k % 4 == 0 else 0.15)
        for yy in (y0 + 0.5 * (sf - y0), sf):
            if hi == 0 and yy < M.PORTAL["y"][1] + 2:
                stroke([(x0, yy), (M.PORTAL["x"][0] - 1.0, yy)], 0.3)
                stroke([(M.PORTAL["x"][1] + 1.0, yy), (x1, yy)], 0.3)
            else:
                stroke([(x0, yy), (x1, yy)], 0.35)
        arc = [(xc + R * math.cos(math.pi * i / 40), sf + R * math.sin(math.pi * i / 40)) for i in range(41)]
        for pa, pb in zip(arc[:-1], arc[1:]):
            stroke([pa, pb], 0.8)
        hub = 0.3 * R
        hub_arc = [(xc + hub * math.cos(math.pi * i / 16), sf + hub * math.sin(math.pi * i / 16)) for i in range(17)]
        for pa, pb in zip(hub_arc[:-1], hub_arc[1:]):
            if hi == 0 and min(pa[1], pb[1]) < M.PORTAL["y"][1] + 2.5 and abs(pa[0] - xc) < 8:
                continue
            stroke([pa, pb], 0.5)
        for k in range(1, 10):
            th = math.pi * k / 10
            ra = hub
            while hi == 0 and ra < R and (M.PORTAL["x"][0] - 1.5 <= xc + ra * math.cos(th) <= M.PORTAL["x"][1] + 1.5
                                          and sf + ra * math.sin(th) <= M.PORTAL["y"][1] + 3.0):
                ra += 0.5
            if ra < R - 1.0:
                stroke([(xc + ra * math.cos(th), sf + ra * math.sin(th)), (xc + R * math.cos(th), sf + R * math.sin(th))],
                       0.42)
        # the vault body is concrete (see Filtered): a planted lip over the front's arch rim, with vines
        # hanging over the haunches, so the roof sinks into the mountain's gardens
        zv = h["z_vault"]
        side = 1.0 if cam.pos[0] > xc else -1.0
        for t in range(2, 10):
            th0, th1 = math.pi * t / 12, math.pi * (t + 1) / 12
            if side < 0:
                th0, th1 = math.pi - th1, math.pi - th0
            pa = (xc + (R + 0.3) * math.cos(th0), sf + (R + 0.3) * math.sin(th0), zf - 3.0)
            pb = (xc + (R + 0.3) * math.cos(th1), sf + (R + 0.3) * math.sin(th1), zf - 3.0)
            if min(pa[1], pb[1]) < h["deck_y"] + 1.0:
                continue
            gf.vines(kit, cam, pa, pb, drop_m=(1.5, 4.5), seed=1600 + 13 * hi + t, density=0.7, lit=0.35)
        for j, z in enumerate(np.arange(zf - 5.0, zv, -9.0)):
            th = math.pi * (0.32 if side > 0 else 0.68)
            q = (xc + R * math.cos(th), sf + R * math.sin(th) + 0.2, z)
            gf.bush(kit, cam, q, 3.0, 1.6, lit=0.45, seed=1650 + 7 * hi + j)
        # the planted shoulder decks either side of the vault
        for shd in h["shoulders"]:
            rc = shd["rect"]
            yd = shd["y1"]
            outer = rc[0] if shd["side"] == "west" else rc[1]
            inner = rc[1] if shd["side"] == "west" else rc[0]
            gf.garden_bed(kit, cam, (rc[0] + 0.3, yd, rc[3] - 0.15), (rc[1] - 0.3, yd, rc[3] - 0.15), depth_m=1.8,
                          seed=1700 + 7 * hi + (shd["side"] == "east"), palms=1, lit=0.8, palm_h=(7.0, 10.0),
                          vine_drop=(2.0, 6.0))
            for j, z in enumerate(np.arange(rc[3] - 6.0, rc[2] + 2.0, -7.0)):
                gf.palm(kit, cam, ((outer + inner) / 2, yd, z), rs.uniform(7.0, 10.0), kind=("fan", "feather")[j % 2],
                        lit=0.5, seed=1750 + 11 * hi + j)
        # the warm halo of the hall
        u, v, d = cam.project((xc, y0 + 0.55 * (sf + R - y0), zf))
        if d > 1:
            kit.glow(u, v, d, cam.px(R * 1.3, d), gf.hz("#e0943f", d, 0.5), 0.26, z=d - 40.0, sy=0.85)
        # people at the doors and on the forecourt
        if hi == 0:
            for j, xd in enumerate(h.get("doors", [x0 + 8, xc, x1 - 8])):
                for q in range(3):
                    gf.person(kit, cam, (xd + rs.uniform(-4, 4), y0, zf + rs.uniform(8.0, 14.0)), "walker",
                              flip=bool((j + q) % 2))


# ---------------------------------------------------------------------------------------------
# the halt: the streamliner's windows, platform lamps, the NORTH HILL sign
# ---------------------------------------------------------------------------------------------
FONT = {
    "N": [[(0, 0), (0, 6), (4, 0), (4, 6)]], "O": [[(0, 0), (4, 0), (4, 6), (0, 6), (0, 0)]],
    "R": [[(0, 0), (0, 6), (3.4, 6), (4, 5.3), (4, 3.7), (3.4, 3), (0, 3)], [(2.2, 3), (4, 0)]],
    "T": [[(0, 6), (4, 6)], [(2, 6), (2, 0)]], "H": [[(0, 0), (0, 6)], [(4, 0), (4, 6)], [(0, 3), (4, 3)]],
    "I": [[(1, 0), (1, 6)]], "L": [[(0, 6), (0, 0), (4, 0)]], "C": [[(4, 6), (0, 6), (0, 0), (4, 0)]],
    "A": [[(0, 0), (0, 6), (4, 6), (4, 0)], [(0, 3), (4, 3)]], "F": [[(0, 0), (0, 6), (4, 6)], [(0, 3), (3, 3)]],
    "E": [[(4, 6), (0, 6), (0, 0), (4, 0)], [(0, 3), (3, 3)]], "S": [[(4, 6), (0, 6), (0, 3), (4, 3), (4, 0), (0, 0)]],
    "G": [[(4, 6), (0, 6), (0, 0), (4, 0), (4, 3), (2, 3)]], "D": [[(0, 0), (0, 6), (3, 6), (4, 5), (4, 1), (3, 0), (0, 0)]],
    "P": [[(0, 0), (0, 6), (4, 6), (4, 3), (0, 3)]], " ": [],
}


def sign(kit, cam, p0, right, h_m, text, color="#f6c47a", board=True, zfix=None):
    r = np.asarray(right, float)
    r /= np.linalg.norm(r)
    s = h_m / 6.0
    p0 = np.asarray(p0, float)
    L = sum((2.0 if ch == "I" else 4.0) + 1.6 for ch in text) * s
    dm = cam.depth(tuple(p0 + r * L / 2))
    if dm <= 1:
        return
    if board:
        pts = [p0 - r * 0.6 * s + np.array([0, -0.8 * s, 0]), p0 + r * (L + 0.6 * s) + np.array([0, -0.8 * s, 0]),
               p0 + r * (L + 0.6 * s) + np.array([0, 6.8 * s, 0]), p0 - r * 0.6 * s + np.array([0, 6.8 * s, 0])]
        gf.quad3d(kit, cam, [tuple(q) for q in pts], gf.hz("#141a1d", dm), zoff=0.02,
                  z=None if zfix is None else zfix + 0.02)
    x = 0.0
    for ch in text:
        for line in FONT.get(ch, []):
            pts = [tuple(p0 + r * (x + gx * s) + np.array([0.0, gy * s, 0.0])) for gx, gy in line]
            gf.stroke3d(kit, cam, pts, 0.75 * s, gf.hz(color, dm, 0.3), emissive=True, zoff=-0.01,
                        z=None if zfix is None else zfix)
        x += ((2.0 if ch == "I" else 4.0) + 1.6) * s
    u, v, d = cam.project(tuple(p0 + r * x / 2 + np.array([0, 3 * s, 0])))
    if d > 1:
        kit.glow(u, v, d, cam.px(x * 0.6, d), gf.hz("#e0943f", d, 0.5), 0.12, z=d + 0.05, sy=0.45)


def halt_life(kit, cam, rs):
    zf = HALL_A["z_front"]
    zp = HALT["z_platform"][1]
    tz0, tz1 = HALT["train"]["z"]
    tw = HALT["train"]["width"]
    deck = HALT["deck_top"]
    py = HALT["platform_y"]
    # the streamliner's lit windows on the side that faces the camera, outside the glass
    side = -1.0 if cam.pos[0] < 0 else 1.0
    xs = side * (tw / 2 + 0.05)
    d0 = cam.depth((xs, deck + 3.0, (tz0 + tz1) / 2))
    for z in np.arange(max(tz0, zf) + 1.0, tz1 - 1.5, 3.0):
        gf.quad3d(kit, cam, [(xs, deck + 2.3, z), (xs, deck + 2.3, z + 2.0), (xs, deck + 3.5, z + 2.0),
                             (xs, deck + 3.5, z)], gf.hz("#d39656", d0, 0.4), at="min", zoff=-0.02, emissive=True)
    # the headlamp end and a lamp on each platform end, people waiting
    for x in (-7.0, 7.0):
        for z in np.arange(zf + 4.0, zp, 8.0):
            u, v, d = cam.project((x, py + 3.2, z))
            if d > 1:
                kit.lamp(u, v, d, r_px=max(1.2, cam.px(0.25, d)), color="#e8b070", core="#fff0c8", halo=3.5,
                         halo_alpha=0.45, spill=None)
        for z in np.arange(zf + 2.0, zp - 2.0, 6.0):
            gf.person(kit, cam, (x + rs.uniform(-3, 3), py, z + rs.uniform(-1.5, 1.5)), "walker" if rs.rand() < 0.6
                      else "bridge", flip=bool(rs.rand() < 0.5))
    for sg in M.SIGNS:
        if sg["text"] == "NORTH HILL":
            x, y, z = sg["p"]
            h = sg["letter_h"]
            L = sum(4.0 + 1.6 for _ in sg["text"]) * h / 6.0
            sign(kit, cam, (x - L / 2, y, z + 0.3), (1, 0, 0), h, sg["text"])


# ---------------------------------------------------------------------------------------------
# the near dark: a city tower cropping the left edge, square to the view
# ---------------------------------------------------------------------------------------------
NEAR_S, NEAR_T = -41.0, 52.0     # the near tower: its right edge (m right of the axis) and its face depth
TER_T0, TER_T1 = 4.0, 40.0       # the near roof terrace: from under the camera out to its parapet (depth m)
TER_DROP = 9.5                   # the terrace floor lies this far under the eye


def near_pt(cam_c, s, t, y):
    c = cam_c["pos"]
    yw = math.radians(cam_c["yaw_deg"])
    fx, fz = math.sin(yw), -math.cos(yw)
    rx, rz = math.cos(yw), math.sin(yw)
    return (c[0] + rx * s + fx * t, y, c[2] + rz * s + fz * t)


def near_solids(sc, cam_c):
    cy = cam_c["pos"][1]
    s0, t0 = NEAR_S, NEAR_T
    t1 = t0 + 30.0
    base = M.LAYERS[2]
    sc.prism([near_pt(cam_c, s0 - 60.0, t0, base), near_pt(cam_c, s0, t0, base), near_pt(cam_c, s0 * t1 / t0, t1, base),
              near_pt(cam_c, s0 - 60.0, t1, base)], cy + 200.0 - base, mat=NEAR_DARK, name="near_tower")
    # the roof terrace the view is taken from: a dark city roof across the bottom of the frame (as in B's
    # far view), so the lap-1 ledges below the street sink behind it and the near figures give the scale
    yt = cy - TER_DROP
    ft = [near_pt(cam_c, -40.0, TER_T0, yt - 40.0), near_pt(cam_c, 40.0, TER_T0, yt - 40.0),
          near_pt(cam_c, 48.0, TER_T1, yt - 40.0), near_pt(cam_c, -44.0, TER_T1, yt - 40.0)]
    sc.prism(ft, 40.0, mat=NEAR_DARK, name="near_terrace")
    sc.parapet(near_pt(cam_c, -44.0, TER_T1 - 0.3, yt), near_pt(cam_c, 48.0, TER_T1 - 0.3, yt), h=1.15, t=0.6,
               mat=NEAR, name="near_parapet")
    for s in np.arange(-30.0, 40.0, 9.0):
        sc.wash(near_pt(cam_c, s, TER_T1 - 1.2, yt + 0.6), 3.5, 0.45)
    for yl in (cy - 24.0, cy + 6.0, cy + 38.0):
        sc.prism([near_pt(cam_c, s0 - 60.0, t0 - 2.0, yl - 0.8), near_pt(cam_c, s0 + 1.5, t0 - 2.0, yl - 0.8),
                  near_pt(cam_c, s0 + 1.5, t0, yl - 0.8), near_pt(cam_c, s0 - 60.0, t0, yl - 0.8)], 0.8, mat=NEAR,
                 name="near_ledge")


def near_life(kit, cam, cam_c, rs, lift_near=2.5):
    cy = cam_c["pos"][1]
    s0, t0 = NEAR_S, NEAR_T
    yw = math.radians(cam_c["yaw_deg"])
    right = (math.cos(yw), 0.0, math.sin(yw))
    for j, (s, y, lit) in enumerate(((s0 - 4.0, cy - 18.0, True), (s0 - 4.0, cy + 12.0, False),
                                     (s0 - 4.0, cy - 48.0, False), (s0 - 4.0, cy + 44.0, True),
                                     (s0 - 8.5, cy - 18.0, True), (s0 - 8.5, cy + 44.0, False))):
        gf.window(kit, cam, near_pt(cam_c, s - 1.8, t0 - 0.02, y), right, w_m=1.9, h_m=7.5, lit=lit, seed=2100 + j)
    for yl in (cy - 24.0, cy + 6.0, cy + 38.0):
        gf.vines(kit, cam, near_pt(cam_c, s0 - 14.0, t0 - 2.02, yl - 0.8), near_pt(cam_c, s0 + 1.4, t0 - 2.02, yl - 0.8),
                 drop_m=(1.0, 5.0), seed=2120 + int(yl), density=0.8, lit=0.3)
        for k, s in enumerate(np.arange(s0 - 13.0, s0 + 1.0, 2.6)):
            gf.fern(kit, cam, near_pt(cam_c, s, t0 - 1.0, yl), 1.0, lit=0.3, seed=2140 + k + int(yl))
    # the roof terrace: a low planter along the parapet at both ends (the middle left open over the
    # street), one feather palm at each end framing the view, bollard lamps, a few people, two tables.
    # Everything on it sorts in front of the terrace's own (possibly nudged) faces.
    yt = cy - TER_DROP
    tp = TER_T1 - 1.6

    def Z(q):
        return cam.depth(q) - lift_near

    for (sa, sb) in ((-40.0, -14.0), (16.0, 44.0)):
        qa, qb = near_pt(cam_c, sa, tp, yt), near_pt(cam_c, sb, tp, yt)
        gf.planter(kit, cam, qa, qb, h_m=0.9, depth_m=1.3, facing=(math.sin(yw), -math.cos(yw)),
                   z=cam.depth(near_pt(cam_c, 0.0, tp, yt)) - lift_near)
        for k, s in enumerate(np.arange(sa + 0.8, sb - 0.5, 1.6)):
            q = near_pt(cam_c, s + rs.uniform(-0.3, 0.3), tp - 0.6, yt + 0.9)
            c = rs.rand()
            if c < 0.45:
                gf.fern(kit, cam, q, rs.uniform(0.9, 1.3), lit=0.55, seed=2200 + k + int(sa), z=Z(q) - 0.2)
            elif c < 0.85:
                gf.bush(kit, cam, q, rs.uniform(1.4, 2.0), rs.uniform(1.0, 1.6), lit=0.5, seed=2240 + k + int(sa),
                        z=Z(q) - 0.2)
            else:
                gf.flowers(kit, cam, q, 1.0, seed=2280 + k + int(sa), z=Z(q) - 0.2)
        for k, s in enumerate(np.arange(sa + 3.0, sb, 7.0)):
            q = near_pt(cam_c, s, tp - 0.2, yt + 0.95)
            gf.uplight(kit, cam, q, 2.4, 0.8, z=Z(q) - 0.3)
    for (s, h, kind, lit, sd, lean) in ((-31.0, 11.5, "feather", 0.2, 2301, 0.5), (31.0, 10.5, "feather", 0.2, 2302, -0.6),
                                         (-19.0, 6.5, "fan", 0.3, 2303, 0.0)):
        q = near_pt(cam_c, s, tp - 0.5, yt + 0.9)
        gf.palm(kit, cam, q, h, kind=kind, lit=lit, seed=sd, lean=lean, z=Z(q) - 0.4)
    for s in np.arange(-12.0, 16.0, 8.0):
        q = near_pt(cam_c, s, TER_T1 - 1.0, yt)
        gf.bollard(kit, cam, q, 0.95, z=Z(q))
    # a lamp standard on the parapet line
    for s in (-22.0,):
        foot = near_pt(cam_c, s, TER_T1 - 0.8, yt + 1.1)
        head = (foot[0], yt + 4.6, foot[2])
        gf.stroke3d(kit, cam, [foot, head], 0.16, "#101519", z=Z(foot))
        gf.lantern(kit, cam, (head[0], head[1] + 0.35, head[2]), 0.75, z=Z(foot) - 0.05)
    for (s, t, kind, fl) in ((-6.0, 35.0, "walker", False), (-4.8, 35.6, "walker", False), (5.0, 37.5, "bridge", True),
                             (11.5, 34.0, "walker", True)):
        q = near_pt(cam_c, s, t, yt)
        gf.person(kit, cam, q, kind, flip=fl, z=Z(q))
    # a low bed of ferns and red flowers across the bottom edge: only its leaves show, a near fringe
    tb = 29.0
    for k, s in enumerate(np.arange(-27.0, 30.0, 1.3)):
        q = near_pt(cam_c, s + rs.uniform(-0.4, 0.4), tb + rs.uniform(-0.5, 0.5), yt + 0.6)
        c = rs.rand()
        if c < 0.5:
            gf.fern(kit, cam, q, rs.uniform(1.0, 1.5), lit=0.35, seed=2400 + k, z=Z(q) - 0.5)
        elif c < 0.88:
            gf.bush(kit, cam, q, rs.uniform(1.4, 2.2), rs.uniform(1.2, 1.9), lit=0.3, seed=2440 + k, z=Z(q) - 0.5)
        else:
            gf.flowers(kit, cam, (q[0], q[1] + 0.8, q[2]), 1.0, seed=2480 + k, z=Z(q) - 0.6)
    for k, s in enumerate(np.arange(-24.0, 30.0, 11.0)):
        q = near_pt(cam_c, s, tb - 0.3, yt + 0.7)
        gf.uplight(kit, cam, q, 2.2, 0.7, z=Z(q) - 0.7)
    for k, s in enumerate((-20.0, -15.5)):
        q = near_pt(cam_c, s, 35.0, yt)
        gf.cafe_table(kit, cam, q, seats=2, seed=2320 + k, occupied=0.9, z=Z(q))


# ---------------------------------------------------------------------------------------------
def nudged(kit, n0, prefixes):
    """gk3d keeps its painter's order monotone by nudging some pieces' z forward. What stands on
    them must sort in front of the nudged z: return the largest nudge among the named pieces."""
    m = 2.5
    for p in kit.parts[n0:]:
        nm = str(p.get("name") or "")
        if nm.startswith(prefixes):
            m = max(m, p["d"] - p["z"])
    return m


def near_centre():
    return (XW + 50.0, ZR - 10.0, 175.0)


def build(kit, cam, cam_c, massing=False, seed=7):
    rs = np.random.RandomState(seed)
    sc = Scene(kit, cam, split_m=9.0, lit_y=Y4 - 8.0, black_y=Y4 - 70.0)
    anchors = M.build_massing(sc if massing else Filtered(sc), "near", near=near_centre())
    if massing:
        return sc, sc.flush(), anchors
    ledges = visible_ledges(cam)
    flight_inner_wall(sc, K_FLIGHT)
    flight_washes(sc, K_FLIGHT)
    street_solids(sc, cam)
    arcade_solids(sc, cam)
    ledge_solids(sc, cam, ledges, rs)
    near_solids(sc, cam_c)
    n0 = len(kit.parts)
    st = sc.flush()
    kf = str(K_FLIGHT)
    lift = nudged(kit, n0, ("flight" + kf, "flightband" + kf, "flightplanter" + kf, "flightwall" + kf,
                            "flightsidewall" + kf, "landing", "flight_inner")) + 1.0
    lift_near = nudged(kit, n0, ("near_terrace", "near_parapet")) + 1.0
    hall_life(kit, cam, rs)
    halt_life(kit, cam, rs)
    ledge_life(kit, cam, rs, ledges)
    ledge_people(kit, cam, rs, ledges)
    shops(kit, cam, rs)
    cafe(kit, cam, rs)
    planter_edge(kit, cam, rs, anchors)
    street_palms(kit, cam, rs)
    arcade_life(kit, cam, rs)
    street_people(kit, cam, rs)
    flight_life(kit, cam, rs, K_FLIGHT, lift=lift)
    near_life(kit, cam, cam_c, rs, lift_near=lift_near)
    return sc, st, anchors


def print_cam(cam):
    pts = {"flight foot": P("W", FL5["a0"], (FL5["stair_r"][0] + FL5["stair_r"][1]) / 2, FL5["y0"]),
           "flight head": P("W", FL5["a1"], (FL5["stair_r"][0] + FL5["stair_r"][1]) / 2, FL5["y1"])}
    for s in street_shops(("S4",)):
        if s["kind"] == "cafe":
            pts["cafe foot"] = s["p0"]
            pts["cafe top"] = (s["p0"][0], s["p0"][1] + M.SHOP_H + 1.4, s["p0"][2])
    pts["walker feet"] = (-200.0, Y4, ZE - 4.0)
    pts["walker head"] = (-200.0, Y4 + 1.8, ZE - 4.0)
    x0, x1 = HALL_A["x"]
    pts["hall A floor W"] = (x0, Y4, HALL_A["z_front"])
    pts["hall A crest"] = (0.0, HALL_A["gable"]["crest_y"], HALL_A["z_front"])
    pts["hall A floor mid"] = (0.0, Y4, HALL_A["z_front"])
    for k, p in pts.items():
        u, v, d = cam.project(p)
        print("  %-16s u %6.0f v %6.0f d %6.1f" % (k, u, v, d))


def run(fast=False, massing=False, out=None):
    t0 = time.time()
    c = parse_cam()
    cam = Cam(**c)
    if "--print-cam" in sys.argv:
        print_cam(cam)
        return None
    kit = Kit("city", ss=1) if (fast or massing) else Kit("city")
    backdrop(kit, cam, seed=5, viaduct_d=900.0, viaduct_span=(-200.0, 700.0), lift=150.0)
    sc, st, anchors = build(kit, cam, c, massing=massing)
    name = "spiral2_place" + ("_massing" if massing else ("_fast" if fast else ""))
    path = out or os.path.join(OUT, name + ".png")
    kit.render(path)
    print(path, M.MODEL["preset"], st, getattr(sc, "stats_order", None), "parts", len(kit.parts),
          "%.1fs" % (time.time() - t0))
    print("camera", c)
    print_cam(cam)
    return path


if __name__ == "__main__":
    run(fast="--fast" in sys.argv, massing="--massing" in sys.argv, out=_arg("--out"))
