#!/usr/bin/env python3
"""crescent_hero.py -- THE CRESCENT (concept D): the far hero view, the postcard from the city.

    python gardens/concepts/crescent_hero.py           full quality -> screenshots/gardens/_work/crescent_hero.png
    python gardens/concepts/crescent_hero.py --fast    ss=1 preview  -> .../crescent_hero_fast.png

The massing is crescent_model.build_massing (far LOD) with its own glass left out: the Glass Lake
is rebuilt here as five clean barrel vaults (gkflora.glasshouse per vault, axis north-south, the
model's half-ellipse via vault_r), so the valleys between the vaults are dark gutters, not glowing
drips. On top of the massing: hanging gardens along the terrace edges the camera sees, the shop
bands of the Glass Promenade and the Upper Promenade, the sign THE GARDENS in letters, the stem
clock, the loggia, people, the dark city roof terrace in front and a near tower on the right.
All positions come from crescent_model (local metres: x east, z south, y world height).
"""
import math
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

import numpy as np                                   # noqa: E402
from layerkit import Kit                             # noqa: E402
from cam import Cam                                  # noqa: E402
import gk3d                                          # noqa: E402
from gk3d import NEAR, CONCRETE, CONCRETE_DARK, FASCIA, PARAPET   # noqa: E402
import gkflora as gf                                 # noqa: E402
import crescent_model as cm                          # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
FAST = "--fast" in sys.argv
NAME = "crescent_hero" + ("_fast" if FAST else "")
for a in sys.argv[1:]:
    if a.startswith("--name="):
        NAME = a.split("=", 1)[1]

# revision 1: the eye at L6 (420), south-west of the mouth and closer, so the mouth opens obliquely:
# the west arm shows its outer stepped flank, the east arm its inner terraces, the vault roofs a lit field
CAM = dict(pos=(-300.0, 420.0, 700.0), yaw_deg=20.0, f=1000.0, u0=836.0, v0=250.0)
for a in sys.argv[1:]:
    if a.startswith("--cam="):
        _x, _y, _z, _yaw, _v0 = map(float, a.split("=", 1)[1].split(","))
        CAM = dict(pos=(_x, _y, _z), yaw_deg=_yaw, f=1000.0, u0=836.0, v0=_v0)
HAZE_W = 0.3                       # gk3d haze weight; gkflora's curve is matched below
L2, L3, L4, L5, L6 = cm.L2, cm.L3, cm.L4, cm.L5, cm.L6


class CScene(gk3d.Scene):
    """the model's far massing without its glass (rebuilt here) and without its plain sign block"""
    SKIP = {"glass", "gable", "mullion", "transom", "gable_door", "rib", "valley", "sign"}

    def quad(self, pts3d, mat_or_fill=CONCRETE, kind="wall", z_bias=0.0, two_sided=None, emissive=None,
             name=None, receive=None):
        if name in self.SKIP:
            return None
        if isinstance(mat_or_fill, gk3d.Mat) and name in ("riser", "cheek", "tip"):
            mat_or_fill = self._outer_mat(pts3d, mat_or_fill, name)
        return super().quad(pts3d, mat_or_fill, kind=kind, z_bias=z_bias, two_sided=two_sided, emissive=emissive,
                            name=name, receive=receive)

    OUTER = CONCRETE.tinted("outer", 0.6)
    TIP = CONCRETE.tinted("tip", 0.5)

    def _outer_mat(self, pts, mat, name):
        """the arms' outer flanks and tip faces darker than the court side: two dark arms embracing the glow"""
        if name == "tip":
            return self.TIP
        c = [sum(p[k] for p in pts) / len(pts) for k in range(3)]
        n = gk3d._newell([tuple(map(float, p)) for p in pts])
        if c[2] > cm.CZ:
            o = (math.copysign(1.0, c[0]), 0.0)
        else:
            L = math.hypot(c[0], c[2] - cm.CZ) or 1.0
            o = (c[0] / L, (c[2] - cm.CZ) / L)
        nh = math.hypot(n[0], n[2]) or 1.0
        return self.OUTER if (n[0] * o[0] + n[2] * o[1]) / nh > 0.3 else mat

    def box(self, x0, x1, y0, y1, z0, z1, mat=CONCRETE, name=None, skip=""):
        if name in self.SKIP:
            return []
        return super().box(x0, x1, y0, y1, z0, z1, mat=mat, name=name, skip=skip)


# ---------------------------------------------------------------------------------------------
# helpers on the U line
# ---------------------------------------------------------------------------------------------
def seg_pts(s, i, y, t0=0.0, t1=1.0):
    p = cm.uline(s)
    a, b = p[i], p[i + 1]
    return ((a[0] + (b[0] - a[0]) * t0, y, a[1] + (b[1] - a[1]) * t0),
            (a[0] + (b[0] - a[0]) * t1, y, a[1] + (b[1] - a[1]) * t1))


def seen(cam, p, n):
    return cam.faces(tuple(p), (n[0], 0.0, n[1]))


def inward(i):
    nh = cm.seg_normal(i)
    return (-nh[0], -nh[1])


def cam_pt(cam, s, t, y):
    """a world point in the camera's own frame: s right, t ahead (m), y world height"""
    return (cam.pos[0] + cam.right[0] * s + cam.fwd[0] * t, y, cam.pos[2] + cam.right[2] * s + cam.fwd[2] * t)


# ---------------------------------------------------------------------------------------------
# the glass lake: five clean vaults
# ---------------------------------------------------------------------------------------------
def glass_lake(kit, cam, rs):
    for i in range(5):
        xa, xb = cm.VAULT_X[i], cm.VAULT_X[i + 1]
        zn = cm.vault_north(i)
        spans = [(zn, cm.GLASS_S)]
        if i == 2:
            spans = [(zn, cm.STEM["z0"] - 0.5), (cm.STEM["z1"] + 0.5, cm.GLASS_S)]
        for j, (z0, z1) in enumerate(spans):
            bays = max(2, int(round((z1 - z0) / 24.0)))
            gf.glasshouse(kit, cam, xa + 0.6, xb - 0.6, z0, z1, L3, wall_h=cm.VAULT_SPRING - L3, vault_r=cm.VAULT_RISE,
                          axis="z", bays=bays, palms_inside=False, seed=40 + i * 3 + j, plinth_h=1.2,
                          halo=(i == 2 and j == 1), glow=1.0)
            # palms inside: a few tall silhouettes per vault (palms to about 40-55 m)
            n = max(2, int((z1 - z0) / 26.0))
            xc = (xa + xb) / 2.0
            for k in range(n):
                z = z0 + (z1 - z0) * (k + rs.uniform(0.2, 0.8)) / n
                x = xc + rs.uniform(-13, 13)
                kind = "feather" if rs.rand() < 0.65 else "fan"
                gf.palm(kit, cam, (x, L3 + 1.2, z), rs.uniform(30, 52), kind=kind, lit=rs.uniform(0.15, 0.4),
                        seed=900 + 37 * i + k, lean=rs.uniform(-3, 3))
            if z1 >= cm.GLASS_S - 1:
                # the front bays, seen through the south gables: a full grove with an uplit understorey
                for k in range(9):
                    z = z1 - rs.uniform(4.0, 46.0)
                    x = xc + rs.uniform(-19, 19)
                    kind = ("feather", "fan", "feather", "banana")[k % 4]
                    h = rs.uniform(18, 44) * (0.45 if kind == "banana" else 1.0)
                    gf.palm(kit, cam, (x, L3 + 1.2, z), h, kind=kind, lit=rs.uniform(0.2, 0.5),
                            seed=1300 + 41 * i + k, lean=rs.uniform(-2.5, 2.5))
                for k in range(6):
                    x = xc - 20 + k * 8.0 + rs.uniform(-1.5, 1.5)
                    gf.bush(kit, cam, (x, L3 + 1.2, z1 - rs.uniform(3, 8)), rs.uniform(6, 9), rs.uniform(4, 7),
                            lit=0.75, seed=1400 + 13 * i + k)
    # the dark gutters between the vaults (valley beams at the springing), drawn over the glow
    for k, xv in enumerate(cm.VAULT_X):
        if k in (0, 5):
            continue
        zn = max(cm.vault_north(k - 1), cm.vault_north(k))
        gf.stroke3d(kit, cam, [(xv, cm.VAULT_SPRING + 0.6, cm.GLASS_S), (xv, cm.VAULT_SPRING + 0.6, zn)], 2.6,
                    gf.hz("#1e2326", 700.0, 0.7), min_px=1.6)


# ---------------------------------------------------------------------------------------------
# the foreground: a city roof terrace and the near tower on the right
# ---------------------------------------------------------------------------------------------
ROOF_T = 44.0
ROOF_V = 872.0                     # the roof's parapet line on screen: the deck is the bottom 7 % only
ROOF_Y = CAM["pos"][1] - (ROOF_V - CAM["v0"]) * ROOF_T / CAM["f"]
NEAR_LEDGES = (CAM["pos"][1] + 2.0, CAM["pos"][1] - 17.5, CAM["pos"][1] - 30.5)


def foreground(sc, cam):
    dark = NEAR.tinted("roof", 0.55)
    tower = NEAR.tinted("tower", 0.72)
    # roof slab and its front parapet (square to the view)
    sc.prism([cam_pt(cam, -160, 6, ROOF_Y - 30), cam_pt(cam, 160, 6, ROOF_Y - 30), cam_pt(cam, 160, ROOF_T, ROOF_Y - 30),
              cam_pt(cam, -160, ROOF_T, ROOF_Y - 30)], 30.0, mat=dark, name="roof", skip_top=False)
    sc.prism([cam_pt(cam, -160, ROOF_T - 0.5, ROOF_Y), cam_pt(cam, 160, ROOF_T - 0.5, ROOF_Y),
              cam_pt(cam, 160, ROOF_T, ROOF_Y), cam_pt(cam, -160, ROOF_T, ROOF_Y)], 0.35, mat=dark, name="roof_parapet")
    sc.rail(cam_pt(cam, -160, ROOF_T - 0.25, ROOF_Y + 0.35), cam_pt(cam, 160, ROOF_T - 0.25, ROOF_Y + 0.35), h=1.0,
            post_m=2.4)
    # near tower: its broad face square to the view at t 62, cropping the right edge
    s0 = 62.0 * (1500.0 - cam.u0) / cam.f
    sc.prism([cam_pt(cam, s0, 62, 250), cam_pt(cam, s0 + 140, 62, 250), cam_pt(cam, s0 + 140, 70, 250),
              cam_pt(cam, s0, 70, 250)], 520.0, mat=tower, name="near_tower")
    # a slim fin down the face (the tower's one vertical accent)
    sc.prism([cam_pt(cam, s0 + 6.6, 61.4, 250), cam_pt(cam, s0 + 7.4, 61.4, 250), cam_pt(cam, s0 + 7.4, 62, 250),
              cam_pt(cam, s0 + 6.6, 62, 250)], 520.0, mat=tower.tinted("fin", 1.25), name="near_fin")
    for yl in NEAR_LEDGES:
        sc.prism([cam_pt(cam, s0, 61.2, yl - 0.8), cam_pt(cam, s0 + 40, 61.2, yl - 0.8), cam_pt(cam, s0 + 40, 62, yl - 0.8),
                  cam_pt(cam, s0, 62, yl - 0.8)], 0.8, mat=tower, name="near_ledge")
    return s0


def foreground_life(kit, cam, s0):
    rt = cam.right
    face = (-cam.fwd[0], 0.0, -cam.fwd[2])
    # tall lit windows on the near tower: three pairs, staggered, one dark
    ys = NEAR_LEDGES
    for i, (sx, y, lit) in enumerate(((3.4, ys[1] + 2.5, True), (5.0, ys[1] + 2.5, True), (8.4, ys[2] + 2.0, True),
                                      (10.0, ys[2] + 2.0, False), (8.4, ys[0] + 2.0, True), (10.0, ys[0] + 2.0, True))):
        p = cam_pt(cam, s0 + sx, 61.95, y)
        gf.window(kit, cam, p, rt, w_m=1.3, h_m=4.6, lit=lit, seed=60 + i, glow=False)
    for i, yl in enumerate(NEAR_LEDGES):
        gf.vines(kit, cam, cam_pt(cam, s0 + 0.5, 61.15, yl), cam_pt(cam, s0 + 22, 61.15, yl), drop_m=(0.8, 3.2),
                 seed=70 + i, density=1.6, lit=0.35)
    # roof garden along the parapet: two planters with a palm and ferns under small uplights, a lamp,
    # a cafe table under an umbrella, figures at the rail looking out (no paving grid)
    t = ROOF_T - 2.2
    for i, (sa, sb, np_) in enumerate(((-30, -22, 1), (16, 23, 1))):
        gf.garden_bed(kit, cam, cam_pt(cam, sa, t, ROOF_Y), cam_pt(cam, sb, t, ROOF_Y), depth_m=1.5, seed=1500 + i,
                      palms=np_, lit=0.5, palm_h=(5.5, 7.0), vines=False, facing=face, flowers_n=1)
    gf.lantern(kit, cam, cam_pt(cam, -8.0, ROOF_T - 0.6, ROOF_Y + 1.7), 0.6)
    gf.lantern(kit, cam, cam_pt(cam, 11.0, ROOF_T - 0.6, ROOF_Y + 1.7), 0.6)
    gf.umbrella(kit, cam, cam_pt(cam, 6.0, ROOF_T - 5.0, ROOF_Y), 1.6)
    gf.cafe_table(kit, cam, cam_pt(cam, 6.0, ROOF_T - 5.0, ROOF_Y), seats=2, seed=3, occupied=1.0)
    gf.person(kit, cam, cam_pt(cam, -3.2, ROOF_T - 1.0, ROOF_Y), "bridge", flip=False)
    gf.person(kit, cam, cam_pt(cam, -2.4, ROOF_T - 1.2, ROOF_Y), "bridge", flip=True)
    gf.person(kit, cam, cam_pt(cam, -14.0, ROOF_T - 4.0, ROOF_Y), "walker", flip=True)


# ---------------------------------------------------------------------------------------------
# the Glass Lake's roof: the warm lit surface seen from above (over the glasshouse's own glow)
# ---------------------------------------------------------------------------------------------
def roof_sheen(kit, cam):
    nf = 12
    for i in range(5):
        xa, xb = cm.VAULT_X[i] + 0.6, cm.VAULT_X[i + 1] - 0.6
        xc, hw = (xa + xb) / 2.0, (xb - xa) / 2.0
        zn = cm.vault_north(i)
        spans = [(zn, cm.GLASS_S)] if i != 2 else [(zn, cm.STEM["z0"] - 0.5), (cm.STEM["z1"] + 0.5, cm.GLASS_S)]
        for (z0, z1) in spans:
            nb = max(2, int(round((z1 - z0) / 12.0)))
            for b in range(nb):
                za, zb = z0 + (z1 - z0) * b / nb, z0 + (z1 - z0) * (b + 1) / nb
                near_k = (zb - cm.vault_north(i)) / (cm.GLASS_S - cm.vault_north(i))   # 0 north .. 1 south
                for k in range(nf):
                    a0, a1 = math.pi * k / nf, math.pi * (k + 1) / nf
                    am = (a0 + a1) / 2
                    n = (-math.cos(am) * cm.VAULT_RISE, 0.0, 0.0)
                    p0 = (xc - hw * math.cos(a0), cm.VAULT_SPRING + cm.VAULT_RISE * math.sin(a0))
                    p1 = (xc - hw * math.cos(a1), cm.VAULT_SPRING + cm.VAULT_RISE * math.sin(a1))
                    pts = [(p0[0], p0[1], za), (p1[0], p1[1], za), (p1[0], p1[1], zb), (p0[0], p0[1], zb)]
                    # the crown catches the dull sky; the flanks glow from inside; the west flank (seen
                    # steeply) brightest; nearer bays a little warmer
                    side = abs(math.cos(am))
                    west = 1.0 if math.cos(am) > 0 else 0.0
                    warmth = 0.35 + 0.45 * side + 0.15 * west * side + 0.15 * near_k
                    col = gf.mix("#7a4c2e", "#eda452", min(1.0, warmth))
                    d = max(cam.depth(p) for p in pts)
                    gf.quad3d(kit, cam, pts, gf.hz(col, d, 0.4), at="min", zoff=-0.035, alpha=0.8)


# ---------------------------------------------------------------------------------------------
# hanging gardens, shops, homes, lights on the terraces the camera sees
# ---------------------------------------------------------------------------------------------
INNER_FLOORS = [f for f in cm.FLOORS_S if f[0].startswith(("I", "R"))]   # (fid, y, s0, s1)
RISER_TOP = {"I244": 262.0, "I262": 280.0, "I280": 298.0, "I298": 316.0, "I316": 340.0, "I340": 364.0,
             "I364": 388.0, "I388": 412.0, "R412": 412.0}
DROP_BELOW = {"I244": 100.0, "I262": 18.0, "I280": 18.0, "I298": 18.0, "I316": 18.0, "I340": 24.0, "I364": 24.0,
              "I388": 24.0, "R412": 24.0}


def floor_segs(fid):
    _, _, _, segs = cm.floor_s(fid)
    if fid == "I316":
        segs = list(range(11))
    return segs


def edge_line(s, i, y, inset, inwards):
    """endpoints of the terrace edge along seg i of uline(s), moved `inset` m onto the floor"""
    a, b = seg_pts(s, i, y)
    n = inwards
    return ((a[0] + n[0] * inset, y, a[2] + n[1] * inset), (b[0] + n[0] * inset, y, b[2] + n[1] * inset))


def lerp(a, b, t):
    return tuple(a[k] + (b[k] - a[k]) * t for k in range(3))


def plan_clusters(L, seed, every):
    """positions (m along an edge) of the lit plant clusters; deterministic per edge"""
    r = np.random.RandomState(seed % (2 ** 31))
    cl = []
    t = r.uniform(4.0, every[0] * 0.7)
    while t < L - 4.0:
        cl.append(t)
        t += r.uniform(*every)
    return cl


def inner_edges(cam):
    """the inner terrace edges whose riser below faces the camera: (fid, i, a, b, n, drop, lit, seed)"""
    out = []
    for fid, y, s0, s1 in INNER_FLOORS:
        if fid == "R412":
            continue
        drop_max = min(26.0, DROP_BELOW[fid] * 0.7)
        drop = (max(2.5, drop_max * 0.25), drop_max)
        for i in floor_segs(fid):
            n = inward(i)
            a, b = seg_pts(s0, i, y)
            mid = lerp(a, b, 0.5)
            out.append(dict(fid=fid, i=i, a=a, b=b, n=n, drop=drop, y=y,
                            seen=seen(cam, (mid[0], y - 2.0, mid[2]), n),
                            lit=fid in ("I244", "I262", "I280", "I316", "I364"),
                            seed=sum(map(ord, fid)) * 37 + i * 101))
    return out


CLUSTER_EVERY = (38.0, 70.0)


def garden_washes(sc, cam):
    """warm concrete round the lit plant clusters (painted into the faces, in the right order)"""
    for e in inner_edges(cam):
        if not (e["seen"] and e["lit"]):
            continue
        L = math.dist((e["a"][0], e["a"][2]), (e["b"][0], e["b"][2]))
        for c in plan_clusters(L, e["seed"], CLUSTER_EVERY):
            p = lerp(e["a"], e["b"], c / L)
            sc.wash((p[0] - e["n"][0] * 1.0, p[1] + 1.0, p[2] - e["n"][1] * 1.0), 11.0, 0.9)


def garden_edge(kit, cam, a, b, toward_floor, rs, drop, cluster_every=(38.0, 70.0), lit_clusters=True, seed=0,
                bush_lit=0.22, dark_palms=26.0):
    """a far-view garden ledge on the edge a-b: a dark-green bush band, a vine fringe hanging over
    the wall below, sparse dark palms, and a few CLUSTERS of uplit palms (the warm points come in groups)"""
    L = math.dist((a[0], a[2]), (b[0], b[2]))
    if L < 2:
        return
    off = 0.8
    pa = (a[0] + toward_floor[0] * off, a[1], a[2] + toward_floor[1] * off)
    pb = (b[0] + toward_floor[0] * off, b[1], b[2] + toward_floor[1] * off)
    cl = plan_clusters(L, seed, cluster_every) if lit_clusters else []

    def near_cl(tt, r=9.0):
        return any(abs(tt - c) < r for c in cl)
    # vines first (they hang over the wall below the edge)
    nv = max(1, int(L / 22.0))
    for k in range(nv):
        ta, tb = L * k / nv, L * (k + 1) / nv
        lit_v = 0.62 if near_cl((ta + tb) / 2, 14.0) else 0.34
        gf.vines(kit, cam, lerp(a, b, ta / L), lerp(a, b, tb / L), drop_m=drop, seed=seed + 31 * k,
                 density=0.9, lit=lit_v)
    # the bush band
    t = rs.uniform(0.5, 2.0)
    while t < L - 1.0:
        p = lerp(pa, pb, t / L)
        lit = 0.78 if near_cl(t, 8.0) else bush_lit * rs.uniform(0.8, 1.3)
        gf.bush(kit, cam, p, rs.uniform(4.5, 7.0), rs.uniform(2.2, 3.4), lit=lit, seed=seed + int(t * 7))
        t += rs.uniform(3.2, 4.6)
    # sparse dark palms
    t = rs.uniform(3.0, dark_palms)
    while dark_palms and t < L - 3.0:
        if not near_cl(t, 10.0):
            q = lerp(pa, pb, t / L)
            q = (q[0] + toward_floor[0] * 1.2, q[1], q[2] + toward_floor[1] * 1.2)
            gf.palm(kit, cam, q, rs.uniform(8.0, 12.0), kind="feather" if rs.rand() < 0.7 else "fan",
                    lit=rs.uniform(0.08, 0.22), seed=seed + int(t * 13), lean=rs.uniform(-0.8, 0.8))
        t += rs.uniform(dark_palms * 0.7, dark_palms * 1.4)
    # the lit clusters: 2-4 uplit palms, ferns, a red flower clump now and then
    for j, c in enumerate(cl):
        n = rs.randint(2, 5)
        for k in range(n):
            tt = min(L - 1.0, max(1.0, c + rs.uniform(-6.0, 6.0)))
            q = lerp(pa, pb, tt / L)
            q = (q[0] + toward_floor[0] * rs.uniform(0.6, 2.0), q[1], q[2] + toward_floor[1] * rs.uniform(0.6, 2.0))
            h = rs.uniform(9.0, 14.0)
            gf.palm(kit, cam, q, h, kind="feather" if rs.rand() < 0.65 else "fan", lit=0.82,
                    seed=seed + 977 * j + k, lean=rs.uniform(-1.0, 1.0))
            gf.uplight(kit, cam, (q[0] - toward_floor[0] * 0.6, q[1] + 0.2, q[2] - toward_floor[1] * 0.6), 4.0, 0.8,
                       core=(k == 0))
        if rs.rand() < 0.45:
            q = lerp(pa, pb, min(L - 1.0, max(1.0, c + rs.uniform(-4, 4))) / L)
            gf.flowers(kit, cam, (q[0], q[1] + 0.8, q[2]), 2.4, seed=seed + 5 * j)


SHOP_H = 5.0


def shops_list(cam):
    out = []
    for i, s in enumerate(cm.SHOPS):
        if s["p0"] is None or s["floor"] not in ("I244", "I280"):
            continue
        y = cm.FLOOR_BY[s["floor"]]["y"]
        n = inward(s["seg"])
        a = (s["p0"][0] + n[0] * 0.05, y, s["p0"][1] + n[1] * 0.05)
        b = (s["p1"][0] + n[0] * 0.05, y, s["p1"][1] + n[1] * 0.05)
        mid = lerp(a, b, 0.5)
        if not seen(cam, mid, n):
            continue
        out.append(dict(a=a, b=b, mid=mid, n=n, kind=s["kind"], i=i, y=y))
    return out


def shop_washes(sc, shops):
    for s in shops:
        m, n = s["mid"], s["n"]
        w = math.dist(s["a"], s["b"])
        sc.wash((m[0] + n[0] * 3.0, m[1] + 1.6, m[2] + n[1] * 3.0), 6.0 + 0.5 * w, 1.5)
    # the loggia and the temple door light, the halt, the sign
    T = cm.TEMPLE
    sc.wash((0.0, L6 + 3.0, T["z1"] + 6.0), 40.0, 1.3)
    zs = cm.CZ - (cm.R0 + 72.0)
    sc.wash((0.0, L5 + 6.0, zs + 6.0), 34.0, 1.0)
    sc.wash((0.0, cm.L4 + 20.0, cm.ZT - 4.0), 22.0, 0.9)


def shop_fronts(kit, cam, shops):
    for s in shops:
        k = s["kind"]
        big = k in ("cafe", "cinema", "tea room", "bank", "grocer", "post office", "gallery")
        aw = "maroon" if (k in ("cafe", "tea room", "florist", "baker") or s["i"] % 5 == 0) else (
            "slate" if s["i"] % 3 == 0 else None)
        inside = "cafe" if k in ("cafe", "tea room", "wine") else ("figures" if s["i"] % 2 else "display")
        gf.shopfront(kit, cam, s["a"], s["b"], height_m=SHOP_H, awning=aw, inside=inside, door=not big, lamp=False,
                     seed=s["i"], wash=False)
        # the shop band reads as a warm patch from the city: a soft glow over each front
        m = s["mid"]
        u, v, d = cam.project((m[0] + s["n"][0] * 2.0, m[1] + 2.4, m[2] + s["n"][1] * 2.0))
        w = math.dist(s["a"], s["b"])
        kit.glow(u, v, d, cam.px(w * 0.9 + 4.0, d), gf.hz("#e59949", d, 0.5), 0.2, z=d - 0.5, sy=0.55)


def homes(kit, cam, rs):
    """a few tall lit windows in small groups on the lane risers (never rows, never grids)"""
    for fid, s_line, y0, segs in (("I244", 20.0, L4 + 8.5, None), ("I262", 30.0, L4 + 22.0, None),
                                   ("I298", 56.0, L4 + 58.0, None), ("I280", 46.0, L4 + 44.0, None),
                                   ("I340", 82.0, L5 + 29.0, cm.S_SEGS), ("I388", 106.0, L5 + 77.0, cm.S_SEGS),
                                   ("I316", 72.0, L5 + 4.0, [3, 4, 6, 7])):
        for i in (segs or range(11)):
            n = inward(i)
            a, b = seg_pts(s_line, i, y0)
            mid = lerp(a, b, 0.5)
            if not seen(cam, mid, n):
                continue
            L = math.dist((a[0], a[2]), (b[0], b[2]))
            t = rs.uniform(6.0, 30.0)
            while t < L - 6.0:
                ngr = rs.randint(1, 3)
                rgt = ((b[0] - a[0]) / L, 0.0, (b[2] - a[2]) / L)
                for g in range(ngr):
                    tt = t + g * 2.6
                    p = lerp(a, b, tt / L)
                    p = (p[0] + n[0] * 0.06, p[1] + rs.choice([0.0, 0.0, 4.5]), p[2] + n[1] * 0.06)
                    gf.window(kit, cam, p, rgt, w_m=1.5, h_m=3.8, lit=rs.rand() < 0.8, seed=int(t * 10) + g)
                t += rs.uniform(34.0, 70.0)


def gardens(kit, cam, rs):
    for e in inner_edges(cam):
        a, b, n, y, i = e["a"], e["b"], e["n"], e["y"], e["i"]
        if not e["seen"]:
            # seen from behind (the west arm's court side): only the palm line on the terrace shows
            L = math.dist((a[0], a[2]), (b[0], b[2]))
            t = rs.uniform(3, 12)
            while t < L - 3:
                q = lerp(a, b, t / L)
                q = (q[0] - n[0] * 2.0, y, q[2] - n[1] * 2.0)
                gf.palm(kit, cam, q, rs.uniform(8, 13), kind="feather", lit=rs.uniform(0.1, 0.3),
                        seed=int(t * 7) + 31 * i + int(y))
                t += rs.uniform(12, 22)
            continue
        if e["fid"] in ("I316", "I340") and i in (4, 5, 6):
            # keep the sign on the riser above free: split the edge round the axis (|x| < 42)
            L = math.dist((a[0], a[2]), (b[0], b[2]))
            parts = []
            ts = [t for t in np.linspace(0.0, 1.0, 41)]
            run = []
            for t in ts:
                if abs(a[0] + (b[0] - a[0]) * t) >= 42.0:
                    run.append(t)
                elif run:
                    parts.append((run[0], run[-1]))
                    run = []
            if run:
                parts.append((run[0], run[-1]))
            for (t0, t1) in parts:
                if (t1 - t0) * L > 4:
                    garden_edge(kit, cam, lerp(a, b, t0), lerp(a, b, t1), (-n[0], -n[1]), rs, e["drop"],
                                seed=e["seed"] + int(t0 * 100), cluster_every=CLUSTER_EVERY, lit_clusters=e["lit"],
                                bush_lit=0.3, dark_palms=16.0)
            # under the sign only the vine fringe
            for (t0, t1) in ((0.0, 1.0),):
                pa_, pb_ = lerp(a, b, t0), lerp(a, b, t1)
                if e["fid"] == "I316" and (abs(pa_[0]) < 42.0 or abs(pb_[0]) < 42.0):
                    gf.vines(kit, cam, pa_, pb_, drop_m=e["drop"], seed=e["seed"] + 3, density=0.6, lit=0.3)
            continue
        garden_edge(kit, cam, a, b, (-n[0], -n[1]), rs, e["drop"], seed=e["seed"], cluster_every=CLUSTER_EVERY,
                    lit_clusters=e["lit"], bush_lit=0.3, dark_palms=16.0)
    # the outer flank of the west arm: calm garden steps, vines down the battered walls, few lights
    for fid in ("O280_W", "O244_W", "O194_W", "O144_W"):
        s0, s1, y, segs = cm.floor_s(fid)
        for i in segs:
            nh = cm.seg_normal(i)
            a, b = seg_pts(s1, i, y)
            if not seen(cam, lerp(a, b, 0.5), nh):
                # seen from above and behind: private gardens on the step, palms and a few lit pergolas
                L = math.dist((a[0], a[2]), (b[0], b[2]))
                t = rs.uniform(2, 10)
                k = 0
                while t < L - 2:
                    q = lerp(a, b, t / L)
                    q = (q[0] - nh[0] * rs.uniform(2, 9), y, q[2] - nh[1] * rs.uniform(2, 9))
                    lit = 0.7 if (k % 7 == 3 and q[2] > 120) else rs.uniform(0.08, 0.25)
                    gf.palm(kit, cam, q, rs.uniform(8, 14), kind="feather" if rs.rand() < 0.6 else "fan", lit=lit,
                            seed=int(t * 11) + 53 * i + int(y))
                    if lit > 0.5:
                        gf.uplight(kit, cam, (q[0], y + 0.3, q[2] + 1.0), 4.0, 0.8)
                    if rs.rand() < 0.6:
                        gf.bush(kit, cam, (q[0] + 2.5, y, q[2] + 1.5), rs.uniform(3, 5), rs.uniform(1.5, 2.5),
                                lit=0.15, seed=int(t * 5) + i)
                    t += rs.uniform(9, 18)
                    k += 1
                continue
            garden_edge(kit, cam, a, b, (-nh[0], -nh[1]), rs, (4.0, 16.0), seed=(sum(map(ord, fid)) * 37 + i * 101),
                        cluster_every=(90.0, 160.0), bush_lit=0.16, dark_palms=34.0)
    # the rim: dark palms against the sky either side of the temple, a lit pair at the loggia
    s_r = 106.0
    for i in cm.S_SEGS:
        a, b = seg_pts(s_r + 6.0, i, L6)
        L = math.dist((a[0], a[2]), (b[0], b[2]))
        t = rs.uniform(2, 8)
        while t < L - 2:
            q = lerp(a, b, t / L)
            if abs(q[0]) > 44 or i != 5:
                gf.palm(kit, cam, q, rs.uniform(10, 16), kind="fan" if rs.rand() < 0.6 else "feather",
                        lit=rs.uniform(0.05, 0.2), seed=int(t * 3) + 100 * i)
            t += rs.uniform(7, 14)
    # the crest walk: a palm line along both arms' crests (the two ridges reach toward the city)
    for i in cm.U_SEGS:
        a, b = seg_pts(84.0, i, L5)
        L = math.dist((a[0], a[2]), (b[0], b[2]))
        t = rs.uniform(2, 8)
        while t < L - 2:
            q = lerp(a, b, t / L)
            if q[2] < cm.ZT - 40:                         # the Horns get their own grove
                gf.palm(kit, cam, q, rs.uniform(11, 16), kind="feather" if rs.rand() < 0.7 else "fan",
                        lit=rs.uniform(0.1, 0.25), seed=int(t * 5) + 77 * i)
            t += rs.uniform(10, 17)
    # THE HORNS: groves of the biggest palms (28-34 m) on the arm tips, two uplit
    for side in (-1, 1):
        for k in range(11):
            x = side * (cm.R0 + rs.uniform(58.0, 84.0))
            z = cm.ZT - rs.uniform(4.0, 44.0)
            h = rs.uniform(22.0, 34.0)
            lit = 0.65 if k < 2 else rs.uniform(0.1, 0.3)
            gf.palm(kit, cam, (x, L5, z), h, kind="feather" if rs.rand() < 0.75 else "fan", lit=lit,
                    seed=5000 + 31 * k + (side > 0) * 7, lean=rs.uniform(-3, 3))
            if k < 2:
                gf.uplight(kit, cam, (x, L5 + 0.3, z + 1.0), 7.0, 0.9)
    # the tip faces: vines hang from every step of the arm's end section, the Horn lift slot glows
    for side in (-1, 1):
        prof = cm.PROFILE_U
        for (sa, ya), (sb, yb) in zip(prof[:-1], prof[1:]):
            if abs(ya - yb) > 1e-6 or ya < L3 or sb - sa < 4:
                continue
            xa, xb = side * (cm.R0 + sa), side * (cm.R0 + sb)
            gf.vines(kit, cam, (xa, ya, cm.ZT + 0.15), (xb, ya, cm.ZT + 0.15), drop_m=(6.0, 22.0),
                     seed=int(sa * 3) + (side > 0) * 50, density=1.0, lit=0.24)
        for (xa, xb, y) in ((cm.R0 + 2.0, cm.R0 + 18.0, L4), (cm.R0 + 22.0, cm.R0 + 28.0, L4 + 18.0)):
            gf.vines(kit, cam, (side * xa, y, cm.ZT + 0.2), (side * xb, y, cm.ZT + 0.2), drop_m=(10.0, 34.0),
                     seed=700 + int(xa) + (side > 0) * 5, density=1.3, lit=0.3)
        # flats in the arm's end: two small groups of tall lit windows on the tip face
        for (xm, yw) in ((cm.R0 + 40.0, L4 + 4.0), (cm.R0 + 128.0, 200.0), (cm.R0 + 96.0, 252.0),
                         (cm.R0 + 160.0, 160.0), (cm.R0 + 64.0, 214.0), (cm.R0 + 30.0, 176.0)):
            for g in range(2):
                x = side * (xm + g * 2.8)
                gf.window(kit, cam, (x, yw, cm.ZT + 0.1), (1.0, 0.0, 0.0), w_m=1.7, h_m=4.4, lit=True,
                          seed=int(xm) + g + (side > 0) * 9)


def stair_lights(kit, cam):
    """bollards at the landings of the arm stairs and the cavea chevron (only runs the camera sees)"""
    for r in cm.RUNS:
        for (ta, tb, ya, yb, seg) in r["flights"]:
            n = inward(seg)
            pa, _ = cm.along(r["riser_s"] - 3.6, ta)
            if not seen(cam, (pa[0], ya, pa[1]), n):
                continue
            if (ta, tb) not in (r["flights"][0][:2], r["flights"][-1][:2]):
                continue                                   # lights at the foot and the head of each run only
            for (t, yy) in ((ta, ya), (tb, yb)):
                p, _ = cm.along(r["riser_s"] - 3.6, t)
                gf.bollard(kit, cam, (p[0], yy + 1.2, p[1]), 1.2)


def stall(kit, cam, p, w, d_m, col):
    """a market stall: a sloped awning over a warm lit counter (true 3D, faces south)"""
    x, y, z = p
    d = cam.depth(p)
    zz = 466.0 - 0.001 * (d - 400.0)                  # lights cut through the foot haze: in front of its veil
    gf.quad3d(kit, cam, [(x - w / 2, y, z), (x + w / 2, y, z), (x + w / 2, y + 2.6, z), (x - w / 2, y + 2.6, z)],
              gf.hz("#d0782f", d, 0.45), z=zz)
    gf.quad3d(kit, cam, [(x - w / 2 - 0.4, y + 2.6, z + 1.2), (x + w / 2 + 0.4, y + 2.6, z + 1.2),
                         (x + w / 2, y + 3.6, z - d_m), (x - w / 2, y + 3.6, z - d_m)], gf.hz(col, d, 0.75), z=zz - 0.01)


def foot_life(kit, cam, rs):
    """the Lower Market (L2) and the forecourt (L3) under the halt: warm patches in groups, in the haze"""
    # (the L2 market itself lies under the roof's edge from here: its stalls spill onto the forecourt)
    for (xc, zc, n) in ((-108.0, 248.0, 6), (-52.0, 266.0, 4), (30.0, 252.0, 4), (78.0, 270.0, 6)):
        for k in range(n):
            x = xc + (k % 3) * 8.5 + rs.uniform(-0.8, 0.8)
            z = zc + (k // 3) * 9.0
            col = gf.AWNING["maroon"][0] if (k + int(xc)) % 3 else gf.AWNING["slate"][0]
            stall(kit, cam, (x, L3, z), 6.5, 3.2, col)
        u, v, d = cam.project((xc + 9.0, L3 + 2.0, zc + 4.0))
        kit.glow(u, v, d, cam.px(26.0, d), gf.hz("#e08a3c", d, 0.5), 0.25, z=465.0, sy=0.5)
    zt = cm.TONGUE["z1"] + 0.1
    for (x0, n) in ((-114.0, 4), (-30.0, 2), (52.0, 4)):
        for k in range(n):
            xa = x0 + k * 9.0
            d = cam.depth((xa, L2, zt))
            # the market hall's upper storey (the lower one lies under the roof's edge from here)
            y0w, y1w = L3 - 24.0, L3 - 9.0
            pts = [(xa, y0w, zt), (xa + 4.4, y0w, zt), (xa + 4.4, y1w, zt)]
            pts += [(xa + 2.2 + 2.2 * math.cos(a), y1w + 2.2 * math.sin(a), zt) for a in np.linspace(0.3, math.pi - 0.3, 5)]
            pts += [(xa, y1w, zt)]
            gf.quad3d(kit, cam, pts, gf.hz("#c97a38", d, 0.55), z=466.0 - 0.001 * (d - 400.0))
    # the forecourt's two palm squares along its front edge (L3), one uplit group in each
    for (xa, xb, sd) in ((-112.0, -24.0, 1), (24.0, 112.0, 2)):
        gf.garden_bed(kit, cam, (xa, L3, cm.TONGUE["z1"] - 2.0), (xb, L3, cm.TONGUE["z1"] - 2.0), depth_m=2.5,
                      seed=2100 + sd, palms=0, lit=0.3, vines=True, h_m=1.0, vine_drop=(3.0, 12.0), seg_m=9.0)
        x = xa + 4.0
        k = 0
        while x < xb - 3.0:
            z = cm.TONGUE["z1"] - 6.0 - (k % 2) * 7.0
            lit = 0.8 if k in (2, 3) else rs.uniform(0.1, 0.3)
            gf.palm(kit, cam, (x, L3, z), rs.uniform(14, 21), kind="feather" if k % 3 else "fan", lit=lit,
                    seed=2200 + 17 * k + sd, lean=rs.uniform(-1.5, 1.5))
            if lit > 0.5:
                gf.uplight(kit, cam, (x, L3 + 0.3, z + 1.0), 4.5, 0.9)
            x += rs.uniform(5.5, 8.0)
            k += 1
    for k in range(7):                                  # the halt platform lamps (a row, one group)
        z = cm.ZT + 12.0 + k * 12.0
        for x in (-10.5, 10.5):
            gf.lantern(kit, cam, (x, cm.L4 + 18 + 4.0, z), 1.6)


def people(kit, cam, rs, shops):
    for s in shops[::2]:
        m, n = s["mid"], s["n"]
        for k in range(rs.randint(1, 3)):
            off = rs.uniform(3.0, 12.0)
            sl = rs.uniform(-4, 4)
            r = ((s["b"][0] - s["a"][0]), (s["b"][2] - s["a"][2]))
            L = math.hypot(*r) or 1
            p = (m[0] + n[0] * off + r[0] / L * sl, m[1], m[2] + n[1] * off + r[1] / L * sl)
            gf.person(kit, cam, p, "walker", flip=bool(rs.rand() < 0.5))


# ---------------------------------------------------------------------------------------------
# the sign THE GARDENS (letters on the cavea axis riser) and the stem clock
# ---------------------------------------------------------------------------------------------
FONT = {  # strokes in a 0..1 (x) by 0..1 (y, up) box
    "T": [[(0, 1), (1, 1)], [(0.5, 1), (0.5, 0)]],
    "H": [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, 0.52), (1, 0.52)]],
    "E": [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, 0.52), (0.8, 0.52)]],
    "G": [[(1, 0.85), (0.85, 1), (0.15, 1), (0, 0.85), (0, 0.15), (0.15, 0), (0.85, 0), (1, 0.15), (1, 0.48), (0.55, 0.48)]],
    "A": [[(0, 0), (0, 0.8), (0.2, 1), (0.8, 1), (1, 0.8), (1, 0)], [(0, 0.5), (1, 0.5)]],
    "R": [[(0, 0), (0, 1), (0.8, 1), (1, 0.85), (1, 0.62), (0.8, 0.5), (0, 0.5)], [(0.55, 0.5), (1, 0)]],
    "D": [[(0, 0), (0, 1), (0.7, 1), (1, 0.75), (1, 0.25), (0.7, 0), (0, 0)]],
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
    "S": [[(1, 0.85), (0.85, 1), (0.15, 1), (0, 0.85), (0, 0.65), (0.15, 0.52), (0.85, 0.48), (1, 0.35), (1, 0.15),
           (0.85, 0), (0.15, 0), (0, 0.15)]],
}


def sign(kit, cam):
    text = "THE GARDENS"
    zs = cm.CZ - (cm.R0 + 72.0) + 0.25
    lh, lw, adv, sw = 12.5, 5.0, 6.0, 1.7
    x = -adv * (len(text) - 1) / 2.0 - lw / 2.0
    yb = L5 + 7.0
    d = cam.depth((0.0, yb, zs))
    # a dark backing band, the warm halo, then the letters
    gf.quad3d(kit, cam, [(x - 3, yb - 2.5, zs - 0.05), (-x + 3, yb - 2.5, zs - 0.05), (-x + 3, yb + lh + 2.5, zs - 0.05),
                         (x - 3, yb + lh + 2.5, zs - 0.05)], gf.hz("#141b20", d, 0.6), z=d - 6.0)
    u, v, _ = cam.project((0.0, yb + lh / 2, zs))
    kit.glow(u, v, d, cam.px(46.0, d), gf.hz("#e59949", d, 0.4), 0.22, z=d - 6.01, sy=0.35)
    for ch in text:
        for stroke in FONT.get(ch, []):
            pts = [(x + px * lw, yb + py * lh, zs) for (px, py) in stroke]
            gf.stroke3d(kit, cam, pts, sw, "#f6c67c", min_px=1.6, z=d - 6.02, emissive=True)
        x += adv


def clock(kit, cam):
    cx, cy, cz = 0.0, L5 + 9.0, cm.STEM["z1"] + 0.2
    d = cam.depth((cx, cy, cz))
    u, v, _ = cam.project((cx, cy, cz))
    kit.glow(u, v, d, cam.px(9.0, d), gf.hz("#f0d6a0", d, 0.4), 0.3, z=d - 0.3)
    ring = [(cx + 4.6 * math.cos(2 * math.pi * k / 20), cy + 4.6 * math.sin(2 * math.pi * k / 20), cz) for k in range(21)]
    gf.stroke3d(kit, cam, ring, 0.8, "#2a2c2c", min_px=1.2, z=d - 0.31)
    gf.stroke3d(kit, cam, [(cx, cy, cz + 0.05), (cx - 1.2, cy + 2.6, cz + 0.05)], 0.7, "#1a1d1f", min_px=1.2, z=d - 0.32)
    gf.stroke3d(kit, cam, [(cx, cy, cz + 0.05), (cx + 2.4, cy + 1.2, cz + 0.05)], 0.6, "#1a1d1f", min_px=1.1, z=d - 0.32)


# ---------------------------------------------------------------------------------------------
# the backdrop and the haze
# ---------------------------------------------------------------------------------------------
BACK_V0 = 420.0                    # the backdrop is screen space, tuned for a horizon row of 370..470


def background(kit, cam):
    """sky, far towers, the viaduct: painted for a proxy camera whose horizon row is BACK_V0, so the
    red sky reaches down behind the rim and the temple (our real horizon is high: we look down)"""
    proxy = Cam(cam.pos, yaw_deg=cam.yaw, f=cam.f, u0=cam.u0, v0=BACK_V0)
    gk3d.backdrop(kit, proxy, seed=5, viaduct_d=560.0, viaduct_span=(-200.0, 900.0), viaduct_row=BACK_V0 + 120,
                  scale=0.45, floor_fog=0.75, lift=-20.0)
    # a second, thinner field of streaks lower in the sky (the reference's sky is streaked down to the city)
    n0 = len(kit.parts)
    kit.clouds(seed=19, rows=[(18, 14), (64, 9), (100, 10), (132, 8), (160, 8), (196, 7), (226, 6), (252, 5),
                              (276, 4), (300, 4)],
               colors=["#55292d", "#6e393c"], density=2.0, slope=-0.1, soft=0.0)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND
    # the backdrop's haze backstop has a hard top edge once the towers stand this low: blend the
    # red sky into the canyon haze there (sorts in front of the sky and the backstop, behind the towers)
    top = BACK_V0 - 70.0
    kit.veil(top - 70, top + 30, 2800.0, z=gk3d.BEHIND + 2800.0,
             stops=[(top - 70, "#874847", 0.0), (top - 8, "#5f5458", 0.75), (top + 30, "#3f5563", 1.0)])


def foot_haze(kit):
    # the foot of the megastructure sinks into the canyon haze (in front of it, behind the roof)
    kit.veil(600, 941, 470.0, color="#3d5361", a0=0.0, a1=0.8)


# ---------------------------------------------------------------------------------------------
def build(kit, cam):
    rs = np.random.RandomState(7)
    gf.set_haze(length_m=900.0 / HAZE_W)
    background(kit, cam)
    sc = CScene(kit, cam, haze=HAZE_W, split_m=30.0, lit_y=L4 - 10.0, black_y=L2 - 30.0)
    cm.build_massing(sc, "far")
    s0 = foreground(sc, cam)
    shops = shops_list(cam)
    shop_washes(sc, shops)
    garden_washes(sc, cam)
    st = sc.flush()
    glass_lake(kit, cam, rs)
    roof_sheen(kit, cam)
    gardens(kit, cam, rs)
    shop_fronts(kit, cam, shops)
    homes(kit, cam, rs)
    stair_lights(kit, cam)
    people(kit, cam, rs, shops)
    foot_life(kit, cam, rs)
    sign(kit, cam)
    clock(kit, cam)
    foot_haze(kit)
    foreground_life(kit, cam, s0)
    return sc, st


def main():
    t0 = time.time()
    kit = Kit("city", ss=1 if FAST else 3)
    cam = Cam(CAM["pos"], yaw_deg=CAM["yaw_deg"], f=CAM["f"], u0=CAM["u0"], v0=CAM["v0"])
    sc, st = build(kit, cam)
    path = os.path.join(OUT, NAME + ".png")
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))


if __name__ == "__main__":
    main()
