#!/usr/bin/env python3
"""stair_hero.py -- concept A, THE GREAT STAIR: the hero (far view, the postcard of the whole place).

    python gardens/concepts/stair_hero.py            full quality -> screenshots/gardens/_work/stair_hero.png
    python gardens/concepts/stair_hero.py --fast     ss=1 preview  -> screenshots/gardens/_work/sh_fast.png
    options: --stage 1 (massing, glass, frame only) | --out PATH | --cam x y z yaw v0

The pyramid comes from stair_model.build_massing(scene, "far") (the single source of truth for
where things are); this script only paints on it: the palm house THE GLASS GATE (gf.glasshouse,
as the model's central pavilion and two wings), the band's bollard lines and washes, a dark-green
fringe of vines under every terrace edge the camera sees, palms with clustered uplights, the
arcade shop bands, a few residents' windows, the temple's fret relief, door, statue and clock,
the sign THE GARDENS, the high line with the streamliner, the city bridge, and the dark frame:
a city roof terrace along the bottom, a near-black tower cropping the left edge.

World: the model's local metres (x east, y up, z south = the city side).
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

import numpy as np                                                    # noqa: E402
from layerkit import Kit, mix, ellipse_pts                                         # noqa: E402
from cam import Cam, W, H                                             # noqa: E402
import gk3d                                                           # noqa: E402
from gk3d import Scene, Mat, NEAR, PARAPET, CONCRETE_DARK, FLOOR     # noqa: E402
import gkflora as gf                                                  # noqa: E402
import stair_model as sm                                              # noqa: E402
from stair_model import MODEL, LEVELS, LV, LY, build_massing          # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"

CAM = dict(pos=(-470.0, 390.0, 790.0), yaw_deg=28.0, f=1000.0, v0=317.0)
HAZE_W = 0.28         # the city fog on the solids (1.0 washes the pyramid out from 700 m)
HAZE_LEN = 3400.0    # gkflora's aerial perspective, matched to HAZE_W

BAND_OUT = sm.BAND_OUT
WELL = sm.WELL


# ---------------------------------------------------------------------------------------------
# camera frame helpers (the foreground is built square to the view)
# ---------------------------------------------------------------------------------------------
def fp(cam, s, t, y):
    """world point s metres to the right of the camera axis, t metres ahead, at height y"""
    return (cam.pos[0] + cam.right[0] * s + cam.fwd[0] * t, y, cam.pos[2] + cam.right[2] * s + cam.fwd[2] * t)


# ---------------------------------------------------------------------------------------------
# sky and far city: the backdrop's recipe, but the towers keep below the pyramid's silhouette
# ---------------------------------------------------------------------------------------------
def silhouette(cam):
    """screen v of the pyramid's outline as a function of u (inf where it is not): the min v of
    densely sampled top edges of every level and of the temple, per pixel column, smoothed up"""
    cols = np.full(W + 400, np.inf)

    def edge(a, b):
        n = max(2, int(math.dist(a, b) / 3.0))
        for i in range(n + 1):
            t = i / n
            q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
            u, v, d = cam.project(q)
            if d > 1:
                k = int(round(u)) + 200
                if 0 <= k < len(cols):
                    cols[k] = min(cols[k], v)
    rects = [(L["outer"], L["y"]) for L in LEVELS] + [(MODEL["temple"]["rect"], MODEL["temple"]["y1"] + 1.2)]
    for (x0, x1, z0, z1), y in rects:
        for a, b in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
            edge((a[0], y, a[1]), (b[0], y, b[1]))
    # fill the columns between samples (outline is continuous)
    idx = np.nonzero(np.isfinite(cols))[0]
    if len(idx):
        cols[idx[0]:idx[-1] + 1] = np.interp(np.arange(idx[0], idx[-1] + 1), idx, cols[idx])

    def f(u):
        k = int(round(u)) + 200
        if k < 0 or k >= len(cols):
            return float("inf")
        return float(cols[max(0, k - 2):k + 3].min())
    return f


def skyline(kit, cam, seed=1):
    rs = gk3d._rng(seed)
    hv = cam.v0
    kit.sky([(-500, "#4a2629"), (0, "#5c3034"), (90, "#713a3d"), (190, "#7e4244"), (hv - 40, "#874847"),
             (hv + 60, "#8a4b49"), (1500, "#8a4b49")])
    kit.clouds(seed=seed + 3, rows=[(-20, 56), (20, 22), (40, 20), (60, 18), (78, 16), (100, 14), (120, 13),
                                     (142, 11), (165, 10), (190, 8), (215, 7), (260, 5)],
               colors=["#4e272b", "#6a383b"], density=1.7, slope=-0.1)
    # no hard backstop edge (it reads as a sea horizon): the sky melts into the canyon haze
    kit.veil(hv - 150, hv + 30, 3000, color="#3f5563", a0=0.0, a1=1.0)
    kit.rect(-500, hv + 29, W + 500, H + 500, 3000, [(hv + 29, "#3f5563"), (hv + 120, "#3d5361"), (H, "#394f5e")])
    sil = silhouette(cam)

    def layer(d, rise, widths, c_top, c_bot, tip, lit_p, gap, slit=("#526470", "#5e707a")):
        u = -200.0
        while u < W + 200:
            w = rs.uniform(*widths)
            # tops: high toward the frame edges, low near the pyramid; never above its outline
            e = min(1.0, abs(u + w / 2 - 930.0) / 900.0)
            top = hv - rise * (0.25 + 0.75 * e ** 1.6) + rs.uniform(0, 40)
            sv = min(sil(u + w * k / 6.0) for k in range(7))
            clipped = sv < float("inf") and top < sv + 30.0
            if clipped:
                top = sv + 30.0
            crown = []
            r = rs.rand()
            if r < 0.65 and not clipped:
                crown = [(w * 0.16, w * 0.32)]
                if rs.rand() < 0.55:
                    crown.append((w * 0.14, w * 0.28))
            if top < H:
                kit.tower(u, u + w, top, d, [(top - 30, c_top), (H, c_bot)], crown=crown, tip=None if clipped else tip,
                          tip_to=top + 6, facet=(u + w * rs.uniform(0.55, 0.75), 0.94))
                if rs.rand() < lit_p:
                    su = u + w * rs.uniform(0.3, 0.7)
                    v = top + rs.uniform(6, 30)
                    v_end = v + rs.uniform(25, 70)
                    pw = max(1.3, w * 0.06)
                    while v + 4 < v_end:
                        if rs.rand() < 0.75:
                            kit.rect(su, v, su + pw, v + 4.0, d - 0.1, [(v, slit[0]), (v + 4, slit[1])], emissive=True)
                        v += 8.0
            u += w * rs.uniform(*gap)

    layer(2600, 120, (10, 22), "#3f4c59", "#3e5462", "#5b4148", 0.10, (0.8, 1.3))
    layer(1700, 150, (12, 28), "#35434d", "#38505e", "#55393f", 0.14, (0.9, 1.5))
    kit.veil(hv - 60, H, 1500, color="#3c5764", a0=0.0, a1=0.18)
    layer(1000, 190, (16, 36), "#2b3a46", "#324857", "#4d3238", 0.22, (1.0, 1.8))
    kit.veil(hv - 30, H, 800, color="#3c5764", a0=0.0, a1=0.15)
    layer(700, 230, (20, 44), "#233139", "#2b404d", "#472c32", 0.3, (1.2, 2.4), slit=("#6a6a64", "#8a7663"))
    kit.veil(hv, H, 420, color="#3c5764", a0=0.0, a1=0.12)
    layer(460, 260, (30, 60), "#1b272f", "#24363f", "#3e272c", 0.35, (1.8, 3.6), slit=("#7a6a58", "#a07a56"))
    kit.veil(hv + 60, H, 380, color="#3c5764", a0=0.0, a1=0.18)
    # the canyon's near blocks: low dark towers whose tops stay well under the pyramid's flanks
    layer(320, -60, (40, 90), "#18232a", "#1e2e37", "#3a262a", 0.5, (1.3, 2.6), slit=("#8a6a48", "#b07a4a"))
    for part in kit.parts:
        part["z"] += gk3d.BEHIND


# ---------------------------------------------------------------------------------------------
# the dark frame: a city roof terrace along the bottom, a near-black tower cropping the left edge
# ---------------------------------------------------------------------------------------------
ROOF_T = 24.0
ROOF_DROP = 13.2         # the roof floor this far under the eye: the parapet sits at the bottom 13 %


def midground(kit, cam, seed=21):
    """the city blocks in the canyon between the roof and the pyramid's foot: low dark towers in
    front of the plinth (their tops well under the Gate), a few warm slits, none in front of the band"""
    rs = np.random.RandomState(seed)
    hv = cam.v0
    bu0 = cam.project((-40.0, 200.0, 300.0))[0]
    bu1 = cam.project((40.0, 120.0, 340.0))[0]
    u = 180.0
    while u < W + 60:
        w = rs.uniform(34, 80)
        if u + w > bu0 - 10 and u < bu1 + 10:
            u = bu1 + 10 + rs.uniform(0, 20)
            continue
        top = hv + rs.uniform(300, 400)
        d = rs.uniform(340, 420)
        crown = [(w * 0.14, w * 0.25)] if rs.rand() < 0.5 else []
        nf = rs.randint(2, 5)
        fins = [(u + w * (i + 0.5) / nf - 1.6, u + w * (i + 0.5) / nf + 1.6, 1.25 if i % 2 == 0 else 0.78)
                for i in range(nf)]
        kit.tower(u, u + w, top, d, [(top - 20, "#1d2a32"), (top + 120, "#22333d"), (H, "#2a3e4a")], crown=crown,
                  tip="#3a262a", tip_to=top + 4, facet=(u + w * rs.uniform(0.55, 0.75), 0.9), fins=fins, z=d)
        # pale cold slits (unlit glass catching the haze), in one or two short columns
        for k in range(rs.randint(1, 3)):
            su = u + w * rs.uniform(0.2, 0.8)
            v = top + rs.uniform(6, 20)
            v_end = min(H, v + rs.uniform(60, 160))
            while v + 5 < v_end:
                if rs.rand() < 0.8:
                    kit.rect(su, v, su + 1.8, v + 5.0, d - 0.1, [(v, "#4a5a63"), (v + 5, "#56666e")], z=d - 0.1)
                v += 9.0
        for k in range(rs.randint(0, 3)):
            su = u + w * rs.uniform(0.15, 0.8)
            v = top + rs.uniform(8, 40)
            for j in range(rs.randint(2, 6)):
                if rs.rand() < 0.7:
                    kit.rect(su, v, su + 2.2, v + 6.0, d - 0.1, [(v, "#8a6a48"), (v + 6, "#b07a4a")], emissive=True,
                             z=d - 0.1)
                v += 11.0
        u += w * rs.uniform(1.0, 1.6)


def frame_solids(sc, cam):
    ROOF_Y = cam.pos[1] - ROOF_DROP
    dark = NEAR.tinted("roof", 0.8)
    sc.prism([fp(cam, -90, 2, 240), fp(cam, 90, 2, 240), fp(cam, 90, ROOF_T, 240), fp(cam, -90, ROOF_T, 240)],
             ROOF_Y - 240, mat=dark, name="roof")
    # the roof's edge: a solid curb, a deco balustrade (slim balusters, the haze showing between), a top rail
    sc.prism([fp(cam, -90, ROOF_T - 0.6, ROOF_Y), fp(cam, 90, ROOF_T - 0.6, ROOF_Y), fp(cam, 90, ROOF_T, ROOF_Y),
              fp(cam, -90, ROOF_T, ROOF_Y)], 0.35, mat=dark, name="roof_curb")
    sc.prism([fp(cam, -90, ROOF_T - 0.5, ROOF_Y + 0.95), fp(cam, 90, ROOF_T - 0.5, ROOF_Y + 0.95),
              fp(cam, 90, ROOF_T - 0.1, ROOF_Y + 0.95), fp(cam, -90, ROOF_T - 0.1, ROOF_Y + 0.95)], 0.16, mat=dark,
             name="roof_rail")
    tb = ROOF_T - 0.3
    k = -22.0
    while k < 22.0:
        w = 0.34 if abs(round(k / 0.55) % 6) == 0 else 0.13          # a stouter post every sixth
        sc.quad([fp(cam, k, tb, ROOF_Y + 0.35), fp(cam, k + w, tb, ROOF_Y + 0.35), fp(cam, k + w, tb, ROOF_Y + 0.95),
                 fp(cam, k, tb, ROOF_Y + 0.95)], ("#141c21", "#10171c"), kind="wall", name="baluster", two_sided=True)
        k += 0.55
    # the near tower: its broad face square to the view at t 30, its right edge at s -21.5
    sc.prism([fp(cam, -70, 30, 150), fp(cam, -21.5, 30, 150), fp(cam, -21.5, 33.5, 150), fp(cam, -70, 33.5, 150)],
             300.0, mat=NEAR, name="near_tower")
    # tall lit windows on its face (three of four lit), as glow quads on the face plane
    for (y, s, lit) in ((cam.pos[1] - 9.5, -25.0, True), (cam.pos[1] - 9.5, -23.4, True), (cam.pos[1] + 3.0, -25.0, True),
                        (cam.pos[1] + 3.0, -23.4, False)):
        for (ya, yb) in ((y, y + 3.0), (y + 3.15, y + 4.2)):
            pts = [fp(cam, s, 29.96, ya), fp(cam, s + 1.2, 29.96, ya), fp(cam, s + 1.2, 29.96, yb), fp(cam, s, 29.96, yb)]
            if lit:
                sc.quad(pts, ("#8c5c36", "#dc9750") if ya == y else ("#7a4f30", "#a16f42"), kind="glow", name="near_win")
            else:
                sc.quad(pts, ("#273035", "#1a2125"), kind="wall", name="near_win")
    # a ledge on it with hanging plants
    for yl in (cam.pos[1] - 1.0, cam.pos[1] + 12.0):
        sc.prism([fp(cam, -40, 29.2, yl - 0.6), fp(cam, -21.5, 29.2, yl - 0.6), fp(cam, -21.5, 30, yl - 0.6),
                  fp(cam, -40, 30, yl - 0.6)], 0.6, mat=NEAR, name="near_ledge")


def frame_life(kit, cam):
    ROOF_Y = cam.pos[1] - ROOF_DROP
    for i, yl in enumerate((cam.pos[1] - 1.0, cam.pos[1] + 12.0)):
        gf.vines(kit, cam, fp(cam, -30, 29.15, yl), fp(cam, -21.7, 29.15, yl), drop_m=(0.8, 3.0), seed=60 + i,
                 density=1.6, lit=0.3)
    # planters on the roof against the parapet: palms and ferns under small uplights
    back = (-cam.fwd[0], -cam.fwd[2])
    rs = np.random.RandomState(15)
    for i, (s0, s1) in enumerate(((-17.0, -12.0), (10.0, 15.5))):
        gf.planter(kit, cam, fp(cam, s0, ROOF_T - 2.4, ROOF_Y), fp(cam, s1, ROOF_T - 2.4, ROOF_Y), h_m=0.8, depth_m=1.3,
                   lit_top=0.12, facing=back)
        y = ROOF_Y + 0.7
        pm = fp(cam, (s0 + s1) / 2 + 0.8, ROOF_T - 1.8, y)
        gf.palm(kit, cam, pm, (6.2, 3.6)[i], ("feather", "banana")[i], lit=0.35, seed=1500 + i, lean=0.5 - i)
        for k in range(4):
            sx = s0 + 0.6 + k * (s1 - s0 - 1.2) / 3
            gf.fern(kit, cam, fp(cam, sx, ROOF_T - 2.2, y), rs.uniform(0.9, 1.3), lit=0.35, seed=1600 + 10 * i + k)
            gf.bush(kit, cam, fp(cam, sx + 0.5, ROOF_T - 1.6, y), 1.4, 1.1, lit=0.3, seed=1700 + 10 * i + k)
        gf.uplight(kit, cam, fp(cam, (s0 + s1) / 2, ROOF_T - 2.3, y), reach_m=2.2, strength=0.55, core=False)
        if i == 1:
            gf.flowers(kit, cam, fp(cam, s0 + 1.5, ROOF_T - 2.3, y + 0.3), 0.9, seed=1800)
    # paving joints on the roof floor (thin dark lines, square to the view)
    for k in range(-14, 15):
        gf.stroke3d(kit, cam, [fp(cam, k * 1.6, ROOF_T - 0.6, ROOF_Y + 0.01), fp(cam, k * 1.6, 14.0, ROOF_Y + 0.01)],
                    0.035, "#0c1215", min_px=1.0, z=23.9)
    for t in (16.0, 18.4, 21.0):
        gf.stroke3d(kit, cam, [fp(cam, -30, t, ROOF_Y + 0.01), fp(cam, 30, t, ROOF_Y + 0.01)], 0.03, "#0c1215",
                    min_px=1.0, z=23.9)
    for s in (-5.5, 4.0):
        gf.lantern(kit, cam, fp(cam, s, ROOF_T - 0.3, ROOF_Y + 1.6), 0.55)
    for s, fl in ((-2.4, 0), (-1.5, 1)):
        gf.person(kit, cam, fp(cam, s, ROOF_T - 0.9, ROOF_Y), "bridge", flip=bool(fl))


# ---------------------------------------------------------------------------------------------
# the pyramid
# ---------------------------------------------------------------------------------------------
DROP = {"lift_slot", "gate_vault", "gate_gable_s", "gate_wing", "gate_wing_end"}
ALFARDA = Mat("alfarda_d", lit=("#4f4c48", "#474542"), shade=("#33373a", "#2c3134"), top=("#6a655e", "#615c56"),
              under="#1c2124", slope="#6a655e")


def _pier_in_front_of_band(f):
    """the high line's piers over the forecourt stand right in front of the band's foot: the
    painting leaves them out (the deck spans there; reported as a liberty)"""
    if f.name != "pier":
        return False
    cx = sum(p[0] for p in f.pts) / len(f.pts)
    cz = sum(p[2] for p in f.pts) / len(f.pts)
    return -160.0 < cx < 8.0 and 300.0 < cz < 470.0


def pyramid(sc, cam):
    """the model's far massing, with three work-rounds for the far view (reported):
    - every level's box top is the whole level rect; most of it lies under the next level and its
      plane test chains the painter's order (pieces got pulled hundreds of metres forward): the
      tops are trimmed to the exposed ring here;
    - the high line, its piers and the city bridge are sorted in a scene of their own (returned);
    - the lift slots and the plain Gate vault are left out (the Gate is gf.glasshouse)."""
    build_massing(sc, "far")
    sc.faces = [f for f in sc.faces if f.name not in DROP and not _pier_in_front_of_band(f)]
    nxt = {L["id"]: LEVELS[i + 1]["outer"] for i, L in enumerate(LEVELS[:-1])}
    new = []
    for f in list(sc.faces):
        if f.name and f.name.startswith("T_") and f.n[1] > 0.7 and f.name[2:] in nxt:
            xs = [p[0] for p in f.pts]
            zs = [p[2] for p in f.pts]
            y = f.pts[0][1]
            for (x0, x1, z0, z1) in sm._rect_minus((min(xs), max(xs), min(zs), max(zs)), [nxt[f.name[2:]]]):
                g = sc._face([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], f.mat, n=(0.0, 1.0, 0.0),
                             name=f.name)
                g.kind = f.kind
                new.append(g)
            continue
        new.append(f)
    names = [f.name for f in new]
    i0 = names.index("city_bridge")
    sc2 = Scene(sc.kit, cam, haze=HAZE_W, split_m=14.0, lit_y=330.0, black_y=40.0)
    sc2.faces = [f for f in new[i0:] if f.name != "portal"]
    sc.faces = new[:i0] + [f for f in new[i0:] if f.name == "portal"]
    for f in sc.faces:
        if f.name == "alfarda":
            f.mat = ALFARDA
        elif f.name == "band":
            # the band keeps its pale masonry all the way down (the walls round it fall dark):
            # a fixed fill skips the fall to DEEP, only the haze acts on it
            if f.n[1] > 0.7:
                f.fill = "#7d776e"
            elif f.n[0] < -0.3:
                f.fill = "#625e58"
            else:
                f.fill = "#46484a"
    return sc2


def clamp_nudges(kit, n0, n1, max_m=25.0):
    """the painter's order nudges a part's z nearer only where the order needs it, but along a
    long chain the nudge piles up; cap it (washes follow their face piece)"""
    last = None
    for part in kit.parts[n0:n1]:
        if part["name"] == "wash" and last is not None:
            part["z"] = last - 1e-6
            continue
        if part["z"] < part["d"] - max_m:
            part["z"] = part["d"] - max_m
        last = part["z"]


def gate(kit, cam):
    ph = MODEL["palm_house"]
    y0, z0, z1 = ph["y0"], ph["z0"], ph["z1"]
    c, w = ph["central"], ph["wings"]
    gf.glasshouse(kit, cam, -75.0, -22.0, z0 + 0.5, z1 - 0.5, y0, wall_h=w["wall"], vault_r=w["crest"] - w["wall"],
                  axis="x", bays=8, seed=11, halo=False, glow=1.25)
    gf.glasshouse(kit, cam, 22.0, 75.0, z0 + 0.5, z1 - 0.5, y0, wall_h=w["wall"], vault_r=w["crest"] - w["wall"],
                  axis="x", bays=8, seed=12, halo=False, glow=1.25)
    gf.glasshouse(kit, cam, c["x0"], c["x1"], z0, z1, y0, wall_h=c["wall"], vault_r=c["crest"] - c["wall"],
                  axis="z", bays=6, seed=13, halo=True, glow=1.35)


# ---------------------------------------------------------------------------------------------
# where the light gathers: hot spots on the faces the camera sees; everything else rests dark
# ---------------------------------------------------------------------------------------------
def hot_spots():
    """(x, y, z, radius m, strength): clusters of light. Gardens, shops and stairs inside them get
    uplights and washes, palms there turn olive; between them the terraces stay dark."""
    H_ = []
    z = lambda lid, w="outer": sm.S(lid, w)                     # noqa: E731
    # both sides of the band, on the promenades and a few ledges
    for lid in ("L2", "L3", "L4", "L5", "L6", "G1.2", "G2.3", "G2.5", "G3.2", "G4.3", "G4.5", "G5.2"):
        for sx in (-1, 1):
            H_.append((sx * 52.0, LV[lid]["y"], z(lid), 34.0, 1.0))
    # the Gate Walk and the shelf gardens either side of the Gate
    for x in (-150.0, -105.0, 105.0, 160.0):
        H_.append((x, LY["L4"], 236.0, 40.0, 0.9))
    # promenade shop clusters (from the model's shop runs, south and west)
    for r in MODEL["shops"]:
        if r["face"] not in ("S", "W"):
            continue
        cx, cz = (r["p0"][0] + r["p1"][0]) / 2, (r["p0"][1] + r["p1"][1]) / 2
        H_.append((cx, LV[r["floor"]]["y"], cz, 22.0, 0.7))
    # west face: a few residents' clusters (stair houses), the market terrace corner
    rs = np.random.RandomState(7)
    for L in LEVELS[1:-1]:
        if rs.rand() < 0.55:
            x0, x1, z0, z1 = L["outer"]
            H_.append((x0, L["y"], rs.uniform(z0 + 40, z1 - 30), rs.uniform(22, 36), 0.8))
        if rs.rand() < 0.35:
            x0, x1, z0, z1 = L["outer"]
            H_.append((rs.uniform(x0 + 60, -120), L["y"], z1, 26.0, 0.8))
            H_.append((rs.uniform(120, x1 - 40), L["y"], z1, 26.0, 0.8))
    # the lower city face (market terrace and the ledges under the shelf): lit clusters among dark rests
    for lid, xs in (("L2", (-250, -170, 150, 250)), ("G1.2", (-200, 110)), ("L3", (-230, -150, -90, 170, 260)),
                    ("G2.2", (-180, 200)), ("G2.4", (-120, 140, 250)), ("G2.6", (-240, 180))):
        for x in xs:
            H_.append((float(x), LV[lid]["y"], sm.S(lid), 24.0, 0.85))
    # the temple terrace
    H_.append((0.0, LY["L7"], sm.Z_SUMMIT_S, 40.0, 1.0))
    return H_


def heat(HS, x, y, z):
    h = 0.0
    for (hx, hy, hz_, r, k) in HS:
        if abs(hy - y) > 2.0:
            continue
        d2 = (hx - x) ** 2 + (hz_ - z) ** 2
        if d2 < 4 * r * r:
            h = max(h, k * math.exp(-d2 / (r * r)))
    return h


# ---------------------------------------------------------------------------------------------
# the terrace edges the camera sees (south and west faces), broken at the band and the voids
# ---------------------------------------------------------------------------------------------
def _cuts_for(L):
    cuts = [(-BAND_OUT - 1.0, BAND_OUT + 1.0)]
    y = L["y"]
    for v in sm.VOIDS:
        if v["kind"] in ("well", "court") and v["y0"] < y <= v["y1"] + 1e-6 and v["z1"] > 1000:
            cuts.append((v["x0"], v["x1"]))
    return cuts


def _minus(a, b, cuts):
    out = [(a, b)]
    for c0, c1 in cuts:
        nxt = []
        for p, q in out:
            if c1 <= p or c0 >= q:
                nxt.append((p, q))
                continue
            if c0 > p:
                nxt.append((p, c0))
            if c1 < q:
                nxt.append((c1, q))
        out = [r for r in nxt if r[1] - r[0] > 2.0]
    return out


def edges():
    """[(level, face, p0, p1, outward (nx, nz))] along the outer edge of every level (not the summit)"""
    E = []
    for L in LEVELS:
        if L["kind"] == "summit":
            continue
        x0, x1, z0, z1 = L["outer"]
        y = L["y"]
        for a, b in _minus(x0, x1, _cuts_for(L)):
            E.append((L, "S", (a, y, z1), (b, y, z1), (0.0, 1.0)))
        E.append((L, "W", (x0, y, z1), (x0, y, z0), (-1.0, 0.0)))
    # the summit's south and west edges (the temple terrace)
    L = LV["L7"]
    x0, x1, z0, z1 = L["outer"]
    for a, b in _minus(x0, x1, [(-BAND_OUT - 1.0, BAND_OUT + 1.0)]):
        E.append((L, "S", (a, L["y"], z1), (b, L["y"], z1), (0.0, 1.0)))
    E.append((L, "W", (x0, L["y"], z1), (x0, L["y"], z0), (-1.0, 0.0)))
    return E


ZOFF = {"S": 3.6, "W": 6.6}          # plants on a face sort this much nearer than their foot


def fringe(kit, cam, p0, p1, out, face, rs, lit_fn, drop=(2.0, 7.5)):
    """the vines over a terrace edge: a dark-green ragged curtain hanging down the riser below,
    one polygon per ~9 m, olive only where a light reaches it"""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    L = float(np.linalg.norm(p1 - p0))
    n = max(1, int(math.ceil(L / 9.0)))
    o = np.array((out[0], 0.0, out[1])) * 0.45
    for i in range(n):
        a = p0 + (p1 - p0) * (i / n) + o
        b = p0 + (p1 - p0) * ((i + 1) / n) + o
        mid = (a + b) / 2
        d = cam.depth(tuple(mid))
        if d < 5:
            continue
        k = int(max(3, L / n / 1.6))
        top, bot = [], []
        for j in range(k + 1):
            q = a + (b - a) * (j / k)
            top.append((q[0], q[1] + rs.uniform(0.3, 1.1), q[2]))
            dr = rs.uniform(*drop) * (0.35 if rs.rand() < 0.25 else 1.0)
            bot.append((q[0], q[1] - dr, q[2]))
        poly = top + bot[::-1]
        h = lit_fn(mid)
        cu = gf.hz(gf.leaf_ramp(0.3 + 0.6 * h), d, 0.85)
        cl = gf.hz(gf.leaf_ramp(0.1 + 0.35 * h), d, 0.85)
        pr = cam.poly(poly)
        if pr is None:
            continue
        vs = [q[1] for q in pr[0]]
        kit.add(pr[0], d, [(min(vs), cu), (max(vs), cl)], z=d - ZOFF[face])


def point_light(kit, cam, p, r_m=3.0, k=0.8, z=None, core=True):
    u, v, d = cam.project(p)
    if d < 1:
        return
    zz = d if z is None else z
    R = max(3.0, cam.px(r_m, d))
    kit.glow(u, v, d, R, gf.hz("#e59949", d, 0.5), 0.35 * k, z=zz)
    if core:
        rc = max(0.8, cam.px(0.35, d))
        kit.add(ellipse_pts(u, v, rc * 1.2, rc, 8), d, gf.hz("#fcd16f", d, 0.3), z=zz - 1e-4, emissive=True)


def gardens(kit, cam, HS, seed=5):
    """vines, palms and uplights on every edge the camera sees"""
    rs = np.random.RandomState(seed)
    lit_fn = lambda q: heat(HS, q[0], q[1], q[2])          # noqa: E731
    n_palms = 0
    for (L, face, p0, p1, out) in edges():
        fringe(kit, cam, p0, p1, out, face, rs, lit_fn,
               drop=(2.0, 8.0) if L["kind"] != "ledge" else (1.5, 6.0))
        # palms along the planter: irregular, denser on the city face
        a, b = np.array(p0, float), np.array(p1, float)
        Ln = float(np.linalg.norm(b - a))
        if Ln < 4:
            continue
        dirv = (b - a) / Ln
        inward = -np.array((out[0], 0.0, out[1]))
        s = rs.uniform(2, 14)
        step = (7, 19) if face == "S" else (13, 36)
        while s < Ln - 2:
            if heat(HS, *(a + dirv * s)) < 0.15 and rs.rand() < 0.2:
                s += rs.uniform(*step)
                continue
            q = a + dirv * s + inward * rs.uniform(0.8, 2.2)
            h = lit_fn(q)
            d = cam.depth(tuple(q))
            hgt = rs.uniform(9.0, 14.0)
            kind = "feather" if rs.rand() < 0.72 else "fan"
            gf.palm(kit, cam, tuple(q), hgt, kind=kind, lit=min(0.85, 0.05 + 0.85 * h), seed=int(rs.randint(1 << 30)),
                    lean=rs.uniform(-1.2, 1.2), z=d - ZOFF[face])
            n_palms += 1
            if h > 0.42:
                gf.uplight(kit, cam, tuple(q + np.array((0, 0.2, 0)) - inward * 0.6), reach_m=5.0, strength=0.6 + 0.5 * h,
                           z=d - ZOFF[face] - 0.01, core=h > 0.6)
                # a second small bush light beside it, so lights gather in twos and threes
                if rs.rand() < 0.6:
                    q2 = q + dirv * rs.uniform(3, 6)
                    gf.uplight(kit, cam, tuple(q2 + np.array((0, 0.2, 0)) - inward * 0.6), reach_m=3.5,
                               strength=0.5 + 0.4 * h, z=cam.depth(tuple(q2)) - ZOFF[face] - 0.01, core=True)
            s += rs.uniform(*step) * (0.45 if h > 0.4 else 1.0)
    return n_palms


def washes(sc, HS):
    """warm light painted on the faces round each hot spot, and down the band"""
    for (x, y, z, r, k) in HS:
        sc.wash((x, y + 2.0, z + 1.0), min(22.0, r * 0.6), 0.8 * k)
    for x in (-55.0, 0.0, 55.0):                 # the Gate's light on the Gate Walk, the band, the shelf riser
        sc.wash((x, LY["L4"] + 4.0, sm.Z_GATE_S + 3.0), 34.0, 1.2)
    for row in MODEL["band_rows"]:
        if row["j"] == "X":
            continue
        zm = (row["z_s"] + row["z_n"]) / 2
        for sx in (-1, 1):
            sc.wash((sx * 27.0, (row["y_lo"] + row["y_hi"]) / 2 + 2.0, zm), 9.0, 0.6)


def band_lights(kit, cam):
    """the bollard lines up both alfarda walls of the band, and the landings"""
    for row in MODEL["band_rows"]:
        if row["j"] == "X":
            continue
        zm = (row["z_s"] + row["z_n"]) / 2
        for sx in (-1, 1):
            p = (sx * 31.5, row["y_hi"] + 1.9, zm + 2.0)
            point_light(kit, cam, p, 3.2, 0.9, z=cam.depth(p) - 4.0)


# ---------------------------------------------------------------------------------------------
# shops under the arcades, residents' windows, temple, sign, train, people
# ---------------------------------------------------------------------------------------------
def _riser_behind(fid):
    """the next level above promenade fid: its outer rect is the riser wall behind the arcade"""
    i = LEVELS.index(LV[fid])
    return LEVELS[i + 1]["outer"]


def shops(sc):
    for r in MODEL["shops"]:
        if r["face"] not in ("S", "W"):
            continue
        y = LV[r["floor"]]["y"]
        x0, x1, z0, z1 = _riser_behind(r["floor"])
        if r["face"] == "S":
            a, b = sorted((r["p0"][0], r["p1"][0]))
            if abs(a) < BAND_OUT + 2 or abs(b) < BAND_OUT + 2:
                continue
            P = lambda s, yy, off=0.06: (s, yy, z1 + off)            # noqa: E731
        else:
            a, b = sorted((r["p0"][1], r["p1"][1]))
            P = lambda s, yy, off=0.06: (x0 - off, yy, s)            # noqa: E731
        # the arcade: dark recess, a warm window band, an awning lip, dark piers every 8 m
        sc.quad([P(a - 1.5, y), P(b + 1.5, y), P(b + 1.5, y + 6.0), P(a - 1.5, y + 6.0)], "#141b1f", kind="wall",
                name="arcade")
        sc.quad([P(a, y + 0.2), P(b, y + 0.2), P(b, y + 4.6), P(a, y + 4.6)], ("#9a6a3c", "#e39a4d"), kind="glow",
                name="shop")
        if (int(a) // 7) % 3 != 1:
            sc.quad([P(a, y + 4.6, 0.6), P(b, y + 4.6, 0.6), P(b, y + 5.6, 0.1), P(a, y + 5.6, 0.1)], "#5e3532",
                    kind="wall", name="awning")
        s = a + 4.0
        while s < b - 1:
            sc.quad([P(s - 0.6, y, 0.08), P(s + 0.6, y, 0.08), P(s + 0.6, y + 6.0, 0.08), P(s - 0.6, y + 6.0, 0.08)],
                    "#1a2226", kind="wall", name="arcade_pier")
            s += 8.0
        mid = (a + b) / 2
        if r["face"] == "S":
            sc.wash((mid, y + 1.5, z1 + 2.5), 4.0 + 0.4 * (b - a), 1.0)
        else:
            sc.wash((x0 - 2.5, y + 1.5, mid), 4.0 + 0.4 * (b - a), 1.0)


PARTY = Mat("party", lit=("#393939", "#313333"), shade=("#192025", "#151c21"), top=("#36393b", "#303436"),
            under="#1c2124")


def party_walls(sc):
    """the garden houses' party walls: a slim dark pier every 12 m bay down each riser (south and
    west), the vertical rhythm that keeps the stepped faces from reading as a smooth slope"""
    prev = LEVELS[0]
    for L in LEVELS[1:]:
        y0, y1 = prev["y"], L["y"]
        prev = L
        x0, x1, z0, z1 = L["outer"]
        cuts = _cuts_for(L)
        x = x0 + 6.0
        while x < x1 - 4:
            if not any(c0 - 1 < x < c1 + 1 for c0, c1 in cuts):
                sc.quad([(x - 0.7, y0, z1 + 0.04), (x + 0.7, y0, z1 + 0.04), (x + 0.7, y1 - 0.4, z1 + 0.04),
                         (x - 0.7, y1 - 0.4, z1 + 0.04)], ("#3d464b", "#2e363b"), kind="wall", name="party", two_sided=True)
            x += 12.0
        z = z1 - 6.0
        while z > z0 + 4:
            sc.quad([(x0 - 0.04, y0, z + 0.7), (x0 - 0.04, y0, z - 0.7), (x0 - 0.04, y1 - 0.4, z - 0.7),
                     (x0 - 0.04, y1 - 0.4, z + 0.7)], ("#43423f", "#34363a"), kind="wall", name="party", two_sided=True)
            z -= 12.0


def homes(sc, HS, seed=9):
    """a few tall lit windows in small groups on the ledge risers (never rows, never grids)"""
    rs = np.random.RandomState(seed)
    prev = LEVELS[0]
    for L in LEVELS[1:]:
        y0, y1 = prev["y"], L["y"]
        prev = L
        if L["kind"] == "summit":
            continue
        x0, x1, z0, z1 = L["outer"]
        for face in ("S", "W"):
            span = (x0 + 10, x1 - 10) if face == "S" else (z0 + 30, z1 - 10)
            s = span[0] + rs.uniform(0, 60)
            while s < span[1]:
                x, z = (s, z1) if face == "S" else (x0, s)
                if face == "S" and abs(s) < BAND_OUT + 6:
                    s += 30
                    continue
                h = heat(HS, x, y1, z)
                if rs.rand() < 0.1 + 0.6 * h:
                    n = rs.choice([2, 2, 3])
                    wy = y0 + rs.uniform(2.0, max(2.5, (y1 - y0) - 8.5))
                    for k in range(n):
                        if rs.rand() < 0.2:
                            continue
                        sk = s + k * 2.6
                        if face == "S":
                            q = [(sk, wy, z1 + 0.05), (sk + 1.5, wy, z1 + 0.05), (sk + 1.5, wy + 4.2, z1 + 0.05),
                                 (sk, wy + 4.2, z1 + 0.05)]
                        else:
                            q = [(x0 - 0.05, wy, sk), (x0 - 0.05, wy, sk + 1.5), (x0 - 0.05, wy + 4.2, sk + 1.5),
                                 (x0 - 0.05, wy + 4.2, sk)]
                        sc.quad(q, ("#8c5c36", "#d29350"), kind="glow", name="home")
                s += rs.uniform(70, 190) * (0.6 if h > 0.4 else 1.0)


def temple(sc, kit, cam):
    t = MODEL["temple"]
    x0, x1, z0, z1 = t["rect"]
    y0 = t["y0"]
    zf = z1 + 0.08
    dark, lip, panel = "#1f2427", "#5b5754", "#34383a"

    def q(a, b, c, d_, col, off, kind="wall"):
        sc.quad([(a, c, zf + off), (b, c, zf + off), (b, d_, zf + off), (a, d_, zf + off)], col, kind=kind,
                name="fret")
    # ONE fret composition framing the door: a recessed field, a raised frame, stepped hooks
    q(-15.0, 15.0, y0, y0 + 38.0, dark, 0.0)
    q(-13.6, 13.6, y0, y0 + 36.6, panel, 0.02)
    for sg in (-1, 1):
        # stepped hooks rising either side of the door (xicalcoliuhqui), mirrored
        xs = sorted((sg * 4.6, sg * 12.2))
        q(xs[0], xs[1], y0 + 3.0, y0 + 5.0, dark, 0.04)
        xa = sorted((sg * 10.2, sg * 12.2))
        q(xa[0], xa[1], y0 + 5.0, y0 + 14.0, dark, 0.04)
        xb = sorted((sg * 6.6, sg * 12.2))
        q(xb[0], xb[1], y0 + 14.0, y0 + 16.0, dark, 0.04)
        xc = sorted((sg * 6.6, sg * 8.6))
        q(xc[0], xc[1], y0 + 8.0, y0 + 14.0, dark, 0.04)
    q(-13.6, 13.6, y0 + 23.0, y0 + 24.2, dark, 0.04)                     # lintel line under the clock
    q(-15.6, 15.6, y0 + 38.0, y0 + 38.8, lip, 0.06)                      # lit cornice
    # the door (the model's own glow quad is on the face; deepen it with a warm recess glow)
    sc.quad([(-3.2, y0, zf + 0.07), (3.2, y0, zf + 0.07), (3.2, y0 + 20.4, zf + 0.07), (-3.2, y0 + 20.4, zf + 0.07)],
            ("#f6c27a", "#c98a45"), kind="glow", name="door")
    sc.wash((0.0, y0 + 4.0, z1 + 5.0), 22.0, 1.1)
    sc.wash((0.0, y0 + 30.0, z1 + 3.0), 8.0, 0.5)


def temple_life(kit, cam):
    t = MODEL["temple"]
    x0, x1, z0, z1 = t["rect"]
    y0 = t["y0"]
    # THE GARDENER in the door: a dark bronze figure against the light
    p = (0.0, y0 + 0.5, z1 + 0.3)
    u, v, d = cam.project(p)
    kit.person(u, v, d, "walker", h_m=12.0, color="#2a2118", z=d - 0.6)
    # the clock
    cy = y0 + 30.0
    pc = cam.project((0.0, cy, z1 + 0.3))
    r = cam.px(4.0, pc[2])
    kit.add(ellipse_pts(pc[0], pc[1], r, r, 20), pc[2], gf.hz("#d9b98a", pc[2], 0.4), z=pc[2] - 0.6,
            emissive=True)
    kit.add(ellipse_pts(pc[0], pc[1], r * 0.8, r * 0.8, 20), pc[2], gf.hz("#e8cf9e", pc[2], 0.4),
            z=pc[2] - 0.61, emissive=True)
    for ang, L in ((math.radians(-60), 0.55), (math.radians(80), 0.75)):
        kit.add([(pc[0], pc[1]), (pc[0] + math.cos(ang) * r * L, pc[1] - math.sin(ang) * r * L),
                 (pc[0] + math.cos(ang) * r * L + 0.6, pc[1] - math.sin(ang) * r * L + 0.6), (pc[0] + 0.6, pc[1] + 0.6)],
                pc[2], "#2a2420", z=pc[2] - 0.62)
    kit.glow(pc[0], pc[1], pc[2], r * 2.2, gf.hz("#e59949", pc[2], 0.5), 0.25, z=pc[2] - 0.59)
    # lamps on the summit terrace edge and palms round the temple
    rs = np.random.RandomState(31)
    for x in (-50, -42, 42, 50, -24, 24):
        q = (float(x), LY["L7"], sm.Z_SUMMIT_S - rs.uniform(4, 12))
        gf.palm(kit, cam, q, rs.uniform(10, 14), "fan" if abs(x) > 40 else "feather", lit=0.75,
                seed=int(x) + 400, z=cam.depth(q) - 1.0)
        gf.uplight(kit, cam, (q[0], q[1] + 0.3, q[2] + 0.5), 4.5, 1.0, z=cam.depth(q) - 1.01)


FONT = {
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "N": ["#...#", "##..#", "#.#.#", "#.#.#", "#..##", "#...#", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    " ": ["..", "..", "..", "..", "..", "..", ".."],
}


def sign(sc, kit, cam, text, x0, x1, y0, y1, z, plate=True):
    """backlit bronze letters on a south-facing wall (block font, cells merged per row)"""
    cols = sum(len(FONT[ch][0]) + 1 for ch in text) - 1
    cw = (x1 - x0) / cols
    ch_h = (y1 - y0) / 7.0
    if plate:
        sc.quad([(x0 - 2.0, y0 - 1.6, z), (x1 + 2.0, y0 - 1.6, z), (x1 + 2.0, y1 + 1.6, z), (x0 - 2.0, y1 + 1.6, z)],
                "#1a1d1e", kind="wall", name="sign_plate")
    cx = x0
    for chh in text:
        g = FONT[chh]
        for r, row in enumerate(g):
            c = 0
            while c < len(row):
                if row[c] == "#":
                    e = c
                    while e < len(row) and row[e] == "#":
                        e += 1
                    ya = y1 - (r + 1) * ch_h
                    sc.quad([(cx + c * cw, ya, z + 0.05), (cx + e * cw, ya, z + 0.05), (cx + e * cw, ya + ch_h, z + 0.05),
                             (cx + c * cw, ya + ch_h, z + 0.05)], "#f3c27a", kind="glow", name="letter")
                    c = e
                else:
                    c += 1
        cx += (len(g[0]) + 1) * cw
    sc.wash(((x0 + x1) / 2, (y0 + y1) / 2, z + 3.0), (x1 - x0) * 0.6, 0.9)


def train(kit, cam):
    """the streamliner on the high line, nose at the NORTH HILL portal's approach"""
    pl = [(p[0], p[2]) for p in MODEL["rail"]["polyline"]]
    y = MODEL["rail"]["y"]
    # walk back from the head along the polyline
    head_s = None
    segs = []
    s = 0.0
    for a, b in zip(pl[:-1], pl[1:]):
        L = math.dist(a, b)
        segs.append((s, a, b, L))
        s += L
    total = s
    head = 205.0                  # on the canyon span, running north toward the face
    tail = head - 86.0

    def at(sq):
        for s0, a, b, L in segs:
            if s0 <= sq <= s0 + L:
                t = (sq - s0) / L
                return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        return pl[-1]
    n = 12
    pts = [at(tail + (head - tail) * i / n) for i in range(n + 1)]
    for i in range(n):
        (ax, az), (bx, bz) = pts[i], pts[i + 1]
        dx, dz = bx - ax, bz - az
        ll = math.hypot(dx, dz)
        nx, nz = -dz / ll, dx / ll
        # the side toward the camera
        if (cam.pos[0] - ax) * nx + (cam.pos[2] - az) * nz < 0:
            nx, nz = -nx, -nz
        o = 2.0
        A = (ax + nx * o, az + nz * o)
        B = (bx + nx * o, bz + nz * o)
        d = cam.depth((A[0], y, A[1]))
        body = [(A[0], y + 0.3, A[1]), (B[0], y + 0.3, B[1]), (B[0], y + 4.6, B[1]), (A[0], y + 4.6, A[1])]
        pr = cam.poly(body)
        if pr:
            vs = [q[1] for q in pr[0]]
            kit.add(pr[0], d, [(min(vs), gf.hz("#46525a", d, 0.6)), (max(vs), gf.hz("#141d23", d, 0.6))], z=d - 6.0)
        win = [(A[0], y + 2.2, A[1]), (B[0], y + 2.2, B[1]), (B[0], y + 3.3, B[1]), (A[0], y + 3.3, A[1])]
        pr = cam.poly(win)
        if pr:
            kit.add(pr[0], d, gf.hz("#d79a5c", d, 0.35), z=d - 6.01, emissive=True)
    hx, hz_ = pts[-1]
    point_light(kit, cam, (hx, y + 2.0, hz_), 4.0, 1.2, z=cam.depth((hx, y, hz_)) - 7.0)


def people(kit, cam, rs):
    """specks of figures where the light is: the Gate Walk, the band landings, the temple terrace"""
    spots = []
    for x in rs.uniform(-200, 200, 18):
        if abs(x) < 78 and rs.rand() < 0.5:
            continue
        spots.append((x, LY["L4"], rs.uniform(231, 241)))
    for row in MODEL["band_rows"]:
        if row["j"] == "X" or rs.rand() < 0.55:
            continue
        spots.append((rs.uniform(-26, 26), (row["y_lo"] + row["y_hi"]) / 2, (row["z_s"] + row["z_n"]) / 2))
    for x in (-12.0, -7.0, 9.0, 16.0):
        spots.append((x, LY["L7"], sm.Z_SUMMIT_S - rs.uniform(3, 9)))
    for (x, y, z) in spots:
        d = cam.depth((x, y, z))
        gf.person(kit, cam, (x, y, z), "walker" if rs.rand() < 0.7 else "stairs", flip=bool(rs.rand() < 0.5),
                  z=d - 3.0)


def gate_glow(kit, cam):
    """the Gate's warm light spilling over the Gate Walk and the shelf riser below, and its aura"""
    u, v, d = cam.project((0.0, LY["L4"] + 16.0, sm.Z_GATE_S - 20.0))
    kit.glow(u, v, d, cam.px(130.0, d), gf.hz("#e8a050", d, 0.4), 0.30, z=d - 25.0, sy=0.6)
    for x in (-50.0, 0.0, 50.0):
        p = (x, LY["L4"] + 6.0, sm.Z_GATE_S + 6.0)
        u, v, d = cam.project(p)
        kit.glow(u, v, d, cam.px(52.0, d), gf.hz("#e08a3c", d, 0.5), 0.26, z=d - 2.0, sy=0.55)


def run(fast=False, stage=9, out=None, cam_over=None):
    t0 = time.time()
    c = dict(CAM)
    if cam_over:
        x, y, z, yaw, v0 = cam_over
        c = dict(pos=(x, y, z), yaw_deg=yaw, f=1000.0, v0=v0)
    cam = Cam(c["pos"], yaw_deg=c["yaw_deg"], f=c["f"], v0=c["v0"])
    gf.set_haze(length_m=HAZE_LEN)
    kit = Kit("city", ss=1) if fast else Kit("city")
    skyline(kit, cam, seed=1)
    sc = Scene(kit, cam, haze=HAZE_W, split_m=14.0, lit_y=330.0, black_y=40.0, lips=True, lip_px=1.2)
    sc2 = pyramid(sc, cam)
    sc3 = Scene(kit, cam, haze=1.0, split_m=14.0, lit_y=0.0, black_y=-40.0, lips=True, lip_px=1.2)
    frame_solids(sc3, cam)
    HS = hot_spots()
    if stage >= 2:
        washes(sc, HS)
        party_walls(sc)
        shops(sc)
        homes(sc, HS)
        temple(sc, kit, cam)
        sg = MODEL["signs"][0]
        sign(sc, kit, cam, "THE GARDENS", sg["p0"][0], sg["p1"][0], sg["p0"][1], sg["p1"][1], sg["p0"][2])
    n0 = len(kit.parts)
    st = sc.flush()
    clamp_nudges(kit, n0, len(kit.parts))
    sc2.flush()
    sc3.flush()
    nudged = {}
    for part in kit.parts[n0:]:
        if part["z"] < part["d"] - 6.0:
            nudged[part["name"]] = nudged.get(part["name"], 0) + 1
    print("nudged > 6 m:", sorted(nudged.items(), key=lambda kv: -kv[1])[:12])
    print("flush", st, getattr(sc, "stats_order", None), "%.1fs" % (time.time() - t0))
    gate(kit, cam)
    gate_glow(kit, cam)
    if stage >= 2:
        n = gardens(kit, cam, HS)
        print("palms", n)
        band_lights(kit, cam)
        temple_life(kit, cam)
        train(kit, cam)
        people(kit, cam, np.random.RandomState(3))
    frame_life(kit, cam)
    midground(kit, cam)
    # the canyon haze rising between the roof and the pyramid's foot
    kit.veil(cam.v0 + 200, cam.v0 + 440, 330.0, color="#3d5361", a0=0.0, a1=0.55)
    path = out or os.path.join(OUT, "sh_fast.png" if fast else "stair_hero.png")
    kit.render(path)
    print(path, "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    a = sys.argv
    co = None
    if "--cam" in a:
        i = a.index("--cam")
        co = [float(v) for v in a[i + 1:i + 6]]
    run("--fast" in a, int(a[a.index("--stage") + 1]) if "--stage" in a else 9,
        a[a.index("--out") + 1] if "--out" in a else None, co)
