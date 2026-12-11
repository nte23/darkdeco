#!/usr/bin/env python3
"""spiral2_hero.py -- THE GARDENS, concept C reworked ("THE SPIRAL with fine steps"): the far view, frontal
like B's far view (from a city roof south of the foot, looking almost straight up the canyon axis).

    python gardens/concepts/spiral2_hero.py --preset mid            full quality
    python gardens/concepts/spiral2_hero.py --preset broad --fast   supersampling 1 preview
    python gardens/concepts/spiral2_hero.py --sheet                 the three-up sheet from the renders
    options: --out NAME (file name without .png), --cam X,Y,D,YAW,V0,F (world camera), --stage 1 (massing
    and set pieces only), --probe (print key screen positions and stop)

Every preset is painted from the SAME world camera and lens, so the three widths compare. The world is
spiral2_model.py's (build_massing "far", imported fresh on every run); this script paints on top of it:
- the Glass Cascade on the axis: three broad half-round glass fronts stacked one above the other, each a
  deco sunburst (a glass gradient from amber to pale gold, fanned bars and ring bars, dark galleries with
  hanging plants, palm crowns on several levels inside), the planted shoulder decks beside each arch;
- the five street shelves of the city face: the lit shop arcade with maroon awnings, a palm row, a dark
  shadow band under the edge, each beginning at the east end with its broad lit flight block;
- the fine garden ledges between the streets, not all dressed alike: vine curtains, pockets of garden lights
  round groups of loggias, bare green lips, dark stretches between the pockets;
- the crown: the guild hall, the bronze shell lit from below, the clock, the sign THE GARDENS on the roof;
- the viaduct running up the axis into hall A's portal with the streamliner and NORTH HILL; the two lift
  towers left and right; the market ring at the foot with the lit word MARKET;
- the frame of B's far view: red sky, teal haze, a far city in clusters, a near-black slab on the left, a dark
  roof terrace with planters and two figures.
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


PRESET = _arg("--preset", os.environ.get("SPIRAL2_PRESET", "mid"))
os.environ["SPIRAL2_PRESET"] = PRESET          # must be set before the model is imported

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

import numpy as np                                    # noqa: E402
from layerkit import Kit, mix, mul                    # noqa: E402
from cam import Cam                                   # noqa: E402
import gk3d                                           # noqa: E402
from gk3d import (Scene, Mat, backdrop, CONCRETE, CONCRETE_DARK, PARAPET, NEAR, FASCIA)   # noqa: E402
import gkflora as gf                                  # noqa: E402
import spiral2_model as M                             # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
H_FRAME = 941.0

# ---------------------------------------------------------------------------------------------
# the camera: ONE world position for every preset. B's far view: a city roof about 600 m south of the
# foot (world d -108). It stands 22 m west of the canyon axis (world x 128; the axis is x 150), so the
# viaduct comes up the axis as a calm leading line into hall A and its piers stack behind one another,
# instead of crossing the lower right third as a near diagonal (as it does from world x 50). The eye is
# at 320, so the viaduct deck (262) leaves the frame under the roof parapet narrow, not as a broad wedge.
# The yaw keeps the mountain's axis in the middle of the frame.
# ---------------------------------------------------------------------------------------------
WORLD_X = 128.0
WORLD_CAM = (WORLD_X, 320.0, -108.0, math.degrees(math.atan((150.0 - WORLD_X) / 720.0)), 440.0, 1000.0)
HAZE_W = 0.30            # weight of the city fog on the solids (gkflora's curve is matched to it)
SPLIT_M = float(os.environ.get("S2H_SPLIT", "14"))   # gk3d piece size: small, so face dressing sorts right
ZB = 0.5 * SPLIT_M * 0.5                             # depth bias for the face dressing (see build)


def make_cam():
    w = WORLD_CAM
    if "--cam" in sys.argv:
        w = tuple(float(t) for t in _arg("--cam").split(","))
    pos = (w[0] - M.SITE_WORLD[0], w[1], M.SITE_WORLD[1] - w[2])
    return Cam(pos, yaw_deg=w[3], f=w[5], u0=836.0, v0=w[4]), w


def fr(cam, s, t, y):
    """a world point in the camera's own frame: s metres to the right, t metres ahead, height y"""
    R, F = cam.right, cam.fwd
    return (cam.pos[0] + R[0] * s + F[0] * t, y, cam.pos[2] + R[2] * s + F[2] * t)


def P3(f, a, r, y):
    x, z = M.to_xz(f, a, r)
    return (x, y, z)


def seen_faces(cam):
    out = []
    for f in M.FACES:
        n = M.NORMAL[f]
        if cam.faces((n[0] * 100.0, 300.0, n[1] * 100.0), (n[0], 0.0, n[1])):
            out.append(f)
    return out


def nrm3(f):
    n = M.NORMAL[f]
    return (n[0], 0.0, n[1])


def hall_span(h, pad=0.0):
    """the x range a hall takes on its own street: the front, its fins and both courts"""
    x0, x1 = h["x"]
    return (x0 - M.FIN_T - M.SLOT_W - pad, x1 + M.FIN_T + M.SLOT_W + pad)


def hall_cut_ex(k, pad=0.0):
    """the a-range (S face: a = -x) the hall standing on street k takes out of that street"""
    out = []
    for h in M.HALLS:
        if h["strip"] == "S%d" % k:
            xa, xb = hall_span(h, pad)
            out.append((-xb, -xa))
    return out


def near_cascade(a, y, pad=8.0):
    """True where a point of the S face lies in the cascade's column (the halls and the bands above them)"""
    for h in M.HALLS:
        xa, xb = hall_span(h, pad)
        if h["y0"] - 2.0 <= y <= h["y1"] + 1.0 and xa <= -a <= xb:
            return True
    return False


# ---------------------------------------------------------------------------------------------
# the frame: far city, the near-black slab, the dark roof terrace (B's far view)
# ---------------------------------------------------------------------------------------------
ROOF_T = 36.0            # the parapet line, metres ahead of the eye
ROOF_V = 872.0           # the parapet's top edge on screen


def roof_y(cam):
    return cam.pos[1] - (ROOF_V - cam.v0) * ROOF_T / cam.f - 1.15


def far_city(kit, cam, rs):
    """an irregular far skyline in a few clusters, blunt tops, a few maroon tips and pale slits; behind
    everything (from cleft_hero.py)"""
    hv = cam.v0
    n0 = len(kit.parts)
    u = 190.0
    while u < 1700.0:
        cl = rs.randint(3, 9)
        for i in range(cl):
            w = rs.uniform(12.0, 40.0)
            top = hv - rs.uniform(60.0, 120.0) - (rs.uniform(20, 70) if rs.rand() < 0.18 else 0.0)
            d = rs.uniform(1500.0, 2600.0)
            k = (d - 1500.0) / 1100.0
            c_top = mix("#2c3a45", "#3a4a56", k)
            kit.tower(u, u + w, top, d, [(top - 30, "#3b2e35"), (top, c_top), (hv - 20, mix("#34444f", "#3c5260", k)),
                                         (hv + 60, "#3d5361"), (941, "#3d5361")],
                      crown=[(w * 0.15, rs.uniform(6, 14))] if rs.rand() < 0.6 else (),
                      facet=(u + w * 0.6, 0.93), tip="#4a3036", tip_to=top + 6)
            if rs.rand() < 0.4:
                a = u + w * 0.45
                kit.rect(a, top + 18, a + 1.6, top + 18 + w * 1.4, d - 0.1,
                         [(top + 18, "#4a5258"), (top + 18 + w * 1.4, "#8a7663")], emissive=True)
            u += w * rs.uniform(0.55, 1.05)
        u += rs.uniform(30.0, 150.0)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND + 900.0


def side_towers(kit, cam):
    """two taller hazy towers beside the mountain (never behind its top), one each side"""
    n0 = len(kit.parts)
    hv = cam.v0
    for j, (u, w, top, d) in enumerate(((236.0, 46.0, hv - 210.0, 1300.0), (1490.0, 70.0, hv - 175.0, 1350.0))):
        crown = [(w * 0.14, 18.0), (w * 0.14, 14.0)] if j == 0 else [(w * 0.08, 8.0)]
        kit.tower(u, u + w, top, d, [(top - 40, "#3b2e35"), (top, "#2c3a45"), (hv, "#30434f"), (941, "#3a5160")],
                  crown=crown, facet=(u + w * 0.6, 0.93), tip="#4a3036", tip_to=top + 8)
        for i in range(2):
            a = u + w * (0.4 + 0.14 * i)
            kit.rect(a, top + 30, a + 2.2, top + 30 + w * 1.6, d - 0.1,
                     [(top + 30, "#4a5258"), (top + 30 + w * 1.6, "#8a7663")], emissive=True)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND + 500.0


def frame_solids(sc, cam):
    """the near-black tower slab cropping the left edge, square to the view"""
    sc.prism([fr(cam, -60, 24.0, 100.0), fr(cam, -16.8, 24.0, 100.0), fr(cam, -16.8, 25.6, 100.0),
              fr(cam, -60, 25.6, 100.0)], 600.0, mat=NEAR, name="near_tower")
    # the roof's stair head: a blunt dark kiosk on the terrace, square to the view. It stands in front of
    # the viaduct's near part (which would otherwise come at the camera as a wedge under the parapet).
    k = kiosk_box(cam)
    y = roof_y(cam)
    sc.prism([fr(cam, k["s0"], k["t0"], y), fr(cam, k["s1"], k["t0"], y), fr(cam, k["s1"], k["t1"], y),
              fr(cam, k["s0"], k["t1"], y)], k["top"] - y, mat=NEAR, name="roof_kiosk")
    sc.prism([fr(cam, k["s0"] - 0.25, k["t0"] - 0.25, k["top"]), fr(cam, k["s1"] + 0.25, k["t0"] - 0.25, k["top"]),
              fr(cam, k["s1"] + 0.25, k["t1"] + 0.25, k["top"]), fr(cam, k["s0"] - 0.25, k["t1"] + 0.25, k["top"])],
             0.5, mat=NEAR, name="roof_kiosk_cap")


def kiosk_box(cam):
    """the stair head's footprint in the camera frame (s right, t ahead) and its roof height: wide enough to
    stand in front of the viaduct deck from the parapet up to screen row KIOSK_V"""
    t0, t1 = 27.0, 30.5
    zc = cam.pos[2]
    # the deck's screen extent at the row KIOSK_V and at the parapet, from the model's deck height
    sa, sb = [], []
    for v, xs in ((KIOSK_V, (-6.5, 6.5)), (ROOF_V + 20.0, (-6.5, 6.5))):     # the deck
        tt = cam.f * (cam.pos[1] - M.DECK_TOP) / max(1.0, v - cam.v0)
        for x in xs:
            p = (x, M.DECK_TOP, zc - tt)
            u = cam.project(p)[0]
            sa.append((u - cam.u0) * t0 / cam.f)
            sb.append((u - cam.u0) * t1 / cam.f)
    s0 = min(sa + sb) - 0.6
    s1 = max(sa + sb) + 0.6
    top = cam.pos[1] - (KIOSK_V - cam.v0) * t0 / cam.f
    return {"s0": s0, "s1": s1, "t0": t0, "t1": t1, "top": top}


KIOSK_V = 784.0          # the screen row the kiosk's roof reaches


def roof(kit, cam):
    """the viewing roof as flat parts sorting just behind everything standing on it"""
    y = roof_y(cam)
    zr = ROOF_T + 3.0
    top = [fr(cam, -80, 4, y), fr(cam, 120, 4, y), fr(cam, 120, ROOF_T - 0.5, y), fr(cam, -80, ROOF_T - 0.5, y)]
    gf.quad3d(kit, cam, top, [(ROOF_V, "#141c21"), (941, "#0c1216")], z=zr)
    inner = [fr(cam, -80, ROOF_T - 0.5, y), fr(cam, 120, ROOF_T - 0.5, y), fr(cam, 120, ROOF_T - 0.5, y + 1.15),
             fr(cam, -80, ROOF_T - 0.5, y + 1.15)]
    gf.quad3d(kit, cam, inner, "#0f161a", z=zr - 0.5)
    for sj in np.arange(-60.0, 100.0, 2.0):
        gf.stroke3d(kit, cam, [fr(cam, sj, 4.0, y + 0.01), fr(cam, sj, ROOF_T - 0.6, y + 0.01)], 0.07, "#1e282e",
                    min_px=1.5, z=zr - 0.1)
    cap = [fr(cam, -80, ROOF_T - 0.5, y + 1.15), fr(cam, 120, ROOF_T - 0.5, y + 1.15), fr(cam, 120, ROOF_T, y + 1.15),
           fr(cam, -80, ROOF_T, y + 1.15)]
    gf.quad3d(kit, cam, cap, "#252d31", z=zr - 0.6)


def dark_trough(kit, cam, p0, p1, h=0.8, z=None):
    """paint a planter's front dark (the kit's trough front is a light concrete; on the roof it must not be
    the brightest thing that is not a light)"""
    pts = [p0, p1, (p1[0], p1[1] + h, p1[2]), (p0[0], p0[1] + h, p0[2])]
    d = cam.depth(p0)
    gf.quad3d(kit, cam, pts, [(cam.project(pts[3])[1], "#2a3034"), (cam.project(pts[0])[1], "#121a1e")],
              z=(z if z is not None else d) - 0.004)
    gf.stroke3d(kit, cam, [pts[3], pts[2]], 0.05, "#3a3d3c", z=(z if z is not None else d) - 0.005, min_px=0.8)


def frame_life(kit, cam, rs):
    y = roof_y(cam)
    roof(kit, cam)
    F = cam.fwd
    face_out = (-F[0], -F[2])
    beds = ((-21.0, 8.5, 2), (7.5, 9.0, 1), (19.5, 6.0, 1))
    for i, (s, L, npalm) in enumerate(beds):
        t = ROOF_T - 0.6 - 1.4
        gf.garden_bed(kit, cam, fr(cam, s, t, y), fr(cam, s + L, t, y), depth_m=1.4, seed=2100 + i, palms=npalm,
                      lit=0.36, palm_h=(3.6, 5.2), vines=False, facing=face_out, flowers_n=1)
        dark_trough(kit, cam, fr(cam, s, t, y), fr(cam, s + L, t, y), z=cam.depth(fr(cam, s, t, y)) - 0.002)
    # the two figures at the parapet, standing in the lantern's light with a warm rim
    for s, fl in ((-3.9, 0), (-3.0, 1)):
        gf.person(kit, cam, fr(cam, s, ROOF_T - 1.6, y), "bridge", flip=bool(fl))
    u, v, d = cam.project(fr(cam, -3.0, ROOF_T - 1.2, y + 1.3))
    kit.glow(u, v, d, cam.px(2.6, d), "#d89650", 0.18, z=ROOF_T - 1.65, sy=1.3)
    # the stair head: one tall lit slot, a lantern on its corner, a vine fringe off its cap
    k = kiosk_box(cam)
    sm = 0.5 * (k["s0"] + k["s1"])
    R3 = (cam.right[0], 0.0, cam.right[2])
    gf.window(kit, cam, fr(cam, sm - 0.45, k["t0"] - 0.03, k["top"] - 4.4), R3, w_m=0.9, h_m=3.6, lit=True, seed=71,
              glow=True)
    gf.lantern(kit, cam, fr(cam, k["s0"] + 0.45, k["t0"] - 0.3, k["top"] - 1.2), 0.45)
    gf.vines(kit, cam, fr(cam, k["s0"] - 0.2, k["t0"] - 0.3, k["top"] + 0.1),
             fr(cam, k["s0"] + 2.2, k["t0"] - 0.3, k["top"] + 0.1), drop_m=(0.5, 2.0), seed=913, density=1.4,
             lit=0.3, z=k["t0"] - 0.4)
    rc = "#0c1114"
    gf.stroke3d(kit, cam, [fr(cam, -80, ROOF_T - 0.25, y + 1.95), fr(cam, 120, ROOF_T - 0.25, y + 1.95)], 0.06, rc,
                min_px=1.5, z=ROOF_T - 1.0)
    for sp in np.arange(-40.0, 60.0, 4.8):
        gf.stroke3d(kit, cam, [fr(cam, sp, ROOF_T - 0.25, y + 1.15), fr(cam, sp, ROOF_T - 0.25, y + 1.95)], 0.05, rc,
                    min_px=1.2, z=ROOF_T - 1.0)
    gf.lantern(kit, cam, fr(cam, -2.5, ROOF_T - 0.3, y + 1.6), 0.45)
    gf.lantern(kit, cam, fr(cam, 16.5, ROOF_T - 0.3, y + 1.6), 0.45)
    # the slab: two ledges with vines, a few tall window pairs (never a grid)
    R = (cam.right[0], 0.0, cam.right[2])
    ey, v0 = cam.pos[1], cam.v0
    for i, v in enumerate((205.0, 505.0)):
        yy = ey + 0.024 * (v0 - v)
        gf.stroke3d(kit, cam, [fr(cam, -60, 23.9, yy), fr(cam, -17.0, 23.9, yy)], 0.35, "#222c31", min_px=2.0, z=22.0)
        gf.vines(kit, cam, fr(cam, -30, 23.8, yy), fr(cam, -17.2, 23.8, yy), drop_m=(0.6, 2.6), seed=900 + i,
                 density=1.4, lit=0.3, z=21.9)
    for i, (s, v) in enumerate(((-20.1, 250.0), (-18.7, 250.0), (-20.1, 560.0), (-18.7, 560.0), (-19.4, 20.0))):
        yy = ey + 0.024 * (v0 - v) - 3.6
        gf.window(kit, cam, fr(cam, s, 23.97, yy), R, w_m=1.0, h_m=3.6, lit=i != 3, seed=60 + i, glow=False)


# ---------------------------------------------------------------------------------------------
# the Glass Cascade: three broad half-round palm-house fronts stacked on the axis
# ---------------------------------------------------------------------------------------------
GLASS_K = 0.32           # haze weight on the glass (self-lit: it cuts through)


def arch_half(h, y):
    """the glass front's half width at height y (straight sides, then the half-round)"""
    x0, x1 = h["x"]
    R = (x1 - x0) / 2.0
    sf = h["gable"]["spring_y"]
    if y <= sf:
        return R
    t = y - sf
    return math.sqrt(max(0.0, R * R - t * t))


def hall_portal(h):
    return (M.PORTAL["x"], M.PORTAL["y"]) if h["id"] == "A" else None


def cascade(kit, cam, rs, sc_unused=None):
    """Per hall, painted on the glass plane (z_front), in this order (far to near, by explicit z):
    the glass with its gradient, the bloom, the dark planting and palms seen through it (floor palms,
    the gallery slabs with hanging plants and their palms), the bars (rim, rays, rings, transom, mullions),
    the doors at the foot, hall A's portal with NORTH HILL above it."""
    for i, h in enumerate(M.HALLS):
        x0, x1 = h["x"]
        xc, R = (x0 + x1) / 2.0, (x1 - x0) / 2.0
        y0 = h["y0"]
        sf, cr = h["gable"]["spring_y"], h["gable"]["crest_y"]
        zf = h["z_front"]
        zg = zf + 0.06
        d = cam.depth((xc, (y0 + cr) / 2, zg))
        K = GLASS_K

        def V(y):
            return cam.project((xc, y, zg))[1]
        NT = 40
        arc = [(xc + R * math.cos(math.pi * j / NT), sf + R * math.sin(math.pi * j / NT)) for j in range(NT + 1)]
        # 1. the glass: amber at the planted base, hot gold through the middle, pale gold under the crest
        stops = [(V(cr), gf.hz("#efcf8c", d, K)), (V(sf + 0.62 * R), gf.hz("#f2bf6a", d, K)),
                 (V(sf + 0.2 * R), gf.hz("#eaa452", d, K)), (V(max(y0, sf - 2)), gf.hz("#d98c44", d, K)),
                 (V(y0), gf.hz("#9a6236", d, K))]
        poly = [(x0, y0, zg), (x1, y0, zg)] + [(x, y, zg) for (x, y) in arc]
        zglass = d + 0.08
        gf.quad3d(kit, cam, poly, stops, z=zglass, emissive=True)
        u, v, dd = cam.project((xc, sf + 0.25 * R, zg))
        kit.glow(u, v, dd, cam.px(R * 1.5, dd), gf.hz("#e59949", dd, 0.5), 0.26, z=zglass - 0.001, sy=0.75)
        zin = d + 0.05                     # everything seen through the glass: over the glow, under the bars
        # 2. the planting inside: a dark fern and bush bank at the foot, floor palms (model data), silhouettes
        # the palms' crowns stay under 60 % of the arch's height: the upper arch is clean glowing glass
        ycap = y0 + 0.6 * (cr - y0)
        nb = int((x1 - x0) / 11.0)
        for j in range(nb):
            x = x0 + 2 + (x1 - x0 - 4) * (j + rs.uniform(0.1, 0.9)) / nb
            if abs(x) < 14.0 and h["id"] == "A":
                continue
            gf.bush(kit, cam, (x, y0 + 0.3, zf - 2.0), rs.uniform(4.0, 7.0), rs.uniform(2.5, 4.5), lit=0.12,
                    seed=400 + 17 * i + j, z=zin - 0.003)
        fp = sorted(h["palms"], key=lambda p: p["p"][0])
        step = max(1, int(round(len(fp) / max(1.0, (x1 - x0) / 9.0))))
        for j, p in enumerate(fp[::step]):
            px, pz = p["p"]
            hh = min(p["h"], ycap - y0 - 2.0, sf + math.sqrt(max(0.0, R * R - px * px)) - y0 - 3.0)
            gf.palm(kit, cam, (px, y0 + 0.5, zf - 3.0), max(9.0, hh), kind="fan" if j % 3 == 1 else "feather",
                    lit=rs.uniform(0.06, 0.16), seed=300 + 13 * i + j, lean=rs.uniform(-1.0, 1.0),
                    z=zin - 0.004 - 0.00001 * j)
        # 3. the galleries: only the lowest one is drawn (a dark slab across the glass with plants hanging
        #    from it, small palms on it); the upper ones sit back in the glow and are left out
        gals = sorted(h["galleries"], key=lambda g: g["y"])[:1]
        for g in gals:
            gy = g["y"]
            hw = arch_half(h, gy + 1.5) - 1.0
            if hw < 6.0:
                continue
            xa, xb = xc - hw, xc + hw
            gf.quad3d(kit, cam, [(xa, gy - 2.2, zg), (xb, gy - 2.2, zg), (xb, gy + 0.2, zg), (xa, gy + 0.2, zg)],
                      gf.hz("#241a14", d, K), z=zin - 0.006)
            gf.stroke3d(kit, cam, [(xa, gy + 1.2, zg), (xb, gy + 1.2, zg)], 0.25, gf.hz("#241a14", d, K),
                        z=zin - 0.006, min_px=0.8)
            # hanging plants in groups (dark green against the glow, olive where the light catches them)
            xx = xa + rs.uniform(0.0, 4.0)
            while xx < xb - 3.0:
                wv = rs.uniform(4.0, 10.0)
                if h["id"] == "A" and abs(xx + wv / 2) < 8.0 and gy < 275:
                    xx += wv + 4.0
                    continue
                n = max(3, int(wv / 0.9))
                top = [(xx + wv * k / n, gy - 1.2, zg) for k in range(n + 1)]
                bot = [(xx + wv * k / n, gy - 1.2 - rs.uniform(1.5, 5.5) * math.sin(math.pi * (0.1 + 0.8 * k / n)),
                        zg) for k in range(n, -1, -1)]
                gf.quad3d(kit, cam, top + bot, [(V(gy), gf.hz(gf.leaf_ramp(0.32), d, K)),
                                                (V(gy - 6), gf.hz(gf.leaf_ramp(0.1), d, K))], z=zin - 0.007)
                xx += wv + rs.uniform(2.0, 9.0)
            for j, p in enumerate(g.get("palms", [])):
                px, pz = p["p"]
                ph = min(p["h"] * 1.1, ycap - gy)
                if abs(px) > hw - 1.0 or ph < 4.0 or j % 2:
                    continue
                gf.palm(kit, cam, (px, gy + 0.2, zf - 2.5), ph, kind="feather" if j % 4 else "fan",
                        lit=0.14, seed=1300 + 31 * i + j + int(gy), lean=rs.uniform(-0.6, 0.6), z=zin - 0.008)
        # 4. the bars: the arch rim, rays fanning from the springing centre, two ring bars, the transom,
        #    mullions in the straight sides
        bar = gf.hz("#2a1d14", d, 0.55)
        zbar = zin - 0.02
        portal = hall_portal(h)

        def in_portal(x, y, pad=1.6):
            return portal is not None and portal[0][0] - pad <= x <= portal[0][1] + pad and \
                portal[1][0] - pad <= y <= portal[1][1] + 8.0

        def seg(p, q, w, col=bar, zz=zbar, mp=0.9):
            if in_portal(*p, pad=0) and in_portal(*q, pad=0):
                return
            gf.stroke3d(kit, cam, [(p[0], p[1], zg), (q[0], q[1], zg)], w, col, z=zz, min_px=mp)
        gf.stroke3d(kit, cam, [(x, y, zg) for (x, y) in arc], 1.2, bar, z=zbar, min_px=1.2)
        for xs_ in (x0, x1):
            seg((xs_, y0), (xs_, sf), 1.2, mp=1.2)
        nray = 16
        for j in range(1, nray):
            th = math.pi * j / nray
            ca, sa = math.cos(th), math.sin(th)
            r_a = 0.14 * R
            while r_a < R and in_portal(xc + r_a * ca, sf + r_a * sa):
                r_a += 0.5
            if r_a < R - 1.0:
                seg((xc + r_a * ca, sf + r_a * sa), (xc + R * ca, sf + R * sa), 0.32 if j % 2 else 0.5)
        for rr_, w in ((0.14, 0.5), (0.42, 0.34), (0.72, 0.34)):
            pts = [(xc + rr_ * R * math.cos(math.pi * j / 24), sf + rr_ * R * math.sin(math.pi * j / 24))
                   for j in range(25)]
            for p, q in zip(pts[:-1], pts[1:]):
                if not (in_portal(*p) or in_portal(*q)):
                    seg(p, q, w)
        if portal:
            seg((x0, sf), (portal[0][0] - 2.0, sf), 0.6)
            seg((portal[0][1] + 2.0, sf), (x1, sf), 0.6)
        else:
            seg((x0, sf), (x1, sf), 0.6)
        nm = max(4, int((x1 - x0) / 9.0))
        for j in range(1, nm):
            x = x0 + (x1 - x0) * j / nm
            if not in_portal(x, sf - 1.0):
                seg((x, y0), (x, sf), 0.28)
        # the warm base: doors at the foot (the middle one, and one near each end of a broad front)
        for xd in h.get("doors", [0.0]):
            if portal and abs(xd) < 1.0:
                continue
            q = [(xd - 3.5, y0 + 0.2, zg), (xd + 3.5, y0 + 0.2, zg), (xd + 3.5, y0 + 7.5, zg), (xd - 3.5, y0 + 7.5, zg)]
            gf.quad3d(kit, cam, q, (gf.hz("#ffd88a", d, 0.35), gf.hz("#eba04c", d, 0.35)), z=zbar - 0.01,
                      emissive=True)
        # hall A: the portal for the viaduct with its concrete frame and the lit words NORTH HILL over it
        if portal:
            (pa, pb), (pya, pyb) = portal
            gf.quad3d(kit, cam, [(pa, pya, zg), (pb, pya, zg), (pb, pyb, zg), (pa, pyb, zg)], gf.hz("#120f0d", d, 0.5),
                      z=zbar - 0.02)
            fcol = gf.hz("#4a4744", d, 0.6)
            for (a, b, c, e) in ((pa - 1.2, pa, pya, pyb + 1.2), (pb, pb + 1.2, pya, pyb + 1.2)):
                gf.quad3d(kit, cam, [(a, c, zg), (b, c, zg), (b, e, zg), (a, e, zg)], fcol, z=zbar - 0.03)
            # NORTH HILL (the model's 2.4 m letters) is about 3 px from here: left out of the far view, a
            # plain concrete lintel heads the portal instead
            gf.quad3d(kit, cam, [(pa - 1.2, pyb, zg), (pb + 1.2, pyb, zg), (pb + 1.2, pyb + 1.4, zg),
                                 (pa - 1.2, pyb + 1.4, zg)], fcol, z=zbar - 0.03)
        # 5. the shoulder decks either side of the arch: planted beds, two or three palms, small lights
        for sh in h["shoulders"]:
            sx0, sx1 = sh["rect"][0], sh["rect"][1]
            ya = sh["y1"]
            out = 1.0 if sx0 > 0 else -1.0
            xa, xb = (sx0 + 0.5, sx1 - 0.3) if out > 0 else (sx0 + 0.3, sx1 - 0.5)
            dz = cam.depth((xa, ya, zf))
            gf.quad3d(kit, cam, [(xa, ya - 0.2, zf + 0.3), (xb, ya - 0.2, zf + 0.3), (xb, ya + 1.6, zf + 0.3),
                                 (xa, ya + 1.6, zf + 0.3)], gf.hz(gf.leaf_ramp(0.3), dz, 0.8), z=zbar - 0.05)
            for k in range(3):
                x = xa + (xb - xa) * (k + 0.5) / 3
                gf.palm(kit, cam, (x, ya + 0.8, zf - 1.0), rs.uniform(9.0, 13.0), kind="feather" if k != 1 else "fan",
                        lit=0.55, seed=1500 + 7 * i + k + int(out), lean=rs.uniform(-0.6, 0.6), z=zbar - 0.06)
                gf.uplight(kit, cam, (x, ya + 0.9, zf + 0.4), 4.0, 0.8, z=zbar - 0.061)
            lip_vines(kit, cam, xa, xb, ya - 0.2, zf + 0.5, (2.0, 6.0), seed=1600 + 3 * i + int(out), zz=zbar - 0.07)


def axis_gardens(kit, cam, rs):
    """the garden ledges of the band between one glass front and the next street: on the axis they are lit
    (a run of uplights under the planting, two uplit palms at its ends, warm air), so the three fronts read
    as one lit axis up the mountain; the band stays green either side"""
    for i, h in enumerate(M.HALLS):
        cr = h["gable"]["crest_y"]
        top = h["y1"]
        nxt = M.HALLS[i + 1] if i + 1 < len(M.HALLS) else None
        Rn = ((nxt["x"][1] - nxt["x"][0]) / 2.0) if nxt else ((h["x"][1] - h["x"][0]) / 2.0) * 0.6
        hw = 0.42 * Rn
        rows = [L for L in M.LEDGES if L["face"] == "S" and cr - 1.0 <= L["y"] < top - 0.5 and
                L["a"][0] < -hw and L["a"][1] > hw]
        for j, L in enumerate(rows):
            y, r = L["y"], L["r"]
            w = hw * (1.0 - 0.12 * j)
            a = -w
            while a < w:
                gf.uplight(kit, cam, P3("S", a, r - 0.5, y + 0.8), 3.4, 0.85, core=rs.rand() < 0.5)
                a += rs.uniform(2.6, 4.0)
            for sg in (-1, 1):
                gf.palm(kit, cam, P3("S", sg * (w + 1.5), r - 1.2, y + 0.6), rs.uniform(10.0, 14.0), kind="feather",
                        lit=0.75, seed=int(rs.randint(1 << 30)), lean=rs.uniform(-0.4, 0.4))
            u, v, d = cam.project(P3("S", 0.0, r, y + 3.0))
            kit.glow(u, v, d, cam.px(w * 1.2, d), gf.hz("#e09a50", d, 0.5), 0.18, z=d - 1.0, sy=0.45)
        if rows:
            ym = 0.5 * (rows[0]["y"] + rows[-1]["y"])
            u, v, d = cam.project(P3("S", 0.0, rows[0]["r"], ym))
            kit.glow(u, v, d, cam.px(hw * 1.6, d), gf.hz("#d98c45", d, 0.5), 0.14, z=d - 1.0, sy=1.2)


def lip_vines(kit, cam, xa, xb, y, z, drop, seed=0, zz=None):
    """a ragged green fringe hanging from a south-facing edge at (y, z), from xa to xb"""
    rs = np.random.RandomState(seed % (2 ** 31))
    n = max(3, int((xb - xa) / 1.2))
    top = [(xa + (xb - xa) * k / n, y + 0.3, z) for k in range(n + 1)]
    bot = [(xa + (xb - xa) * k / n, y - rs.uniform(*drop), z) for k in range(n, -1, -1)]
    d = cam.depth(top[0])
    vt = cam.project(top[0])[1]
    gf.quad3d(kit, cam, top + bot, [(vt, gf.hz(gf.leaf_ramp(0.42), d, 0.8)),
                                    (vt + cam.px(drop[1], d), gf.hz(gf.leaf_ramp(0.12), d, 0.8))],
              z=(zz if zz is not None else d - 0.5))


def cascade_washes(sc):
    """painted light from the glass onto the fins, shoulders and the street in front of each hall"""
    for h in M.HALLS:
        R = (h["x"][1] - h["x"][0]) / 2.0
        zf = h["z_front"]
        sc.wash((0.0, h["y0"] + 3.0, zf + 9.0), R * 0.9, 1.4)
        for sx in (-1.0, 1.0):
            sc.wash((sx * (R + 4.0), h["y0"] + 6.0, zf + 2.0), 16.0, 1.0)
            sc.wash((sx * (R * 0.8), h["deck_y"] + 2.0, zf + 1.0), 12.0, 0.9)


def drop_model_parts(sc):
    """the model's flat hall glass, rays and transoms (repainted here); its small shell and block letters
    (repainted); its train box (painted as a streamliner)"""
    drop = ("hall_front", "hall_gable", "hall_rib", "hall_transom", "portal_dark", "portal_frame", "temple_shell",
            "sign_letter", "train", "temple_clock")
    sc.faces = [fc for fc in sc.faces if (fc.name or "") not in drop]


# a quieter material for the stair bands' recess walls: half the contrast between lit and shaded sides
BAND_MAT = Mat("band", lit=("#3a3c3d", "#343638"), shade=("#283036", "#232a30"), top=("#3a3d3f", "#34383a"),
               under="#161c20", slope="#3c3d3d")
# the viaduct sits one haze layer back: teal slate, never near-black (it must not be the heaviest shape)
RAIL_MAT = Mat("rail", lit=("#34434b", "#304048"), shade=("#28363f", "#25333c"), top=("#222e35", "#1f2a31"),
               under="#1c2930", slope="#26323a")
# the side walls of the corner flights on the side faces: seen edge-on at the silhouette, they must not
# flash as pale triangles
FLIGHT_SIDE = CONCRETE_DARK.tinted("flightside", 0.85)


def soften_bands(sc):
    """the recessed stair bands must not cut the face into stripes: their cut walls take BAND_MAT; the
    viaduct, its piers and the railway pieces take a hazed teal slate; the flight walls that face east or
    west (side faces, seen at the outline) go dark"""
    bxs = [-c for c in M.BAND_AT["S"]]
    for fc in sc.faces:
        nm = fc.name or ""
        if nm == "cutwall" and fc.mat is not None:
            xm = sum(p[0] for p in fc.pts) / len(fc.pts)
            if any(abs(xm - bx) < M.BAND_W / 2 + 1.0 for bx in bxs):
                fc.mat = BAND_MAT
        if nm.startswith("viaduct") and fc.mat is not None:
            fc.mat = RAIL_MAT
        if nm.startswith("flight") and fc.mat is not None and not nm.startswith("flightband"):
            p = fc.pts
            ex = max(q[0] for q in p) - min(q[0] for q in p)
            if ex < 0.5:                     # a plane of constant x: faces east or west
                fc.mat = FLIGHT_SIDE


# ---------------------------------------------------------------------------------------------
# far-scale planting (quad3d / stroke3d: the kit's vines are too fine for 700 m)
# ---------------------------------------------------------------------------------------------
def smooth_noise(rs):
    """a calm 0..1 noise along a run (three sines with random phases): a ragged hem, not a row of drips"""
    ph = rs.uniform(0, 2 * math.pi, 3)
    wl = (rs.uniform(14.0, 22.0), rs.uniform(5.5, 8.5), rs.uniform(2.6, 3.4))

    def n(a):
        v = 0.55 * math.sin(a / wl[0] * 2 * math.pi + ph[0]) + 0.3 * math.sin(a / wl[1] * 2 * math.pi + ph[1]) + \
            0.15 * math.sin(a / wl[2] * 2 * math.pi + ph[2])
        return 0.5 + 0.5 * v
    return n


def lip(kit, cam, f, a0, a1, r, y0, y1=None, drop=(0.8, 2.6), seed=0, lit_fn=None, chunk=12.0, k=1.0):
    """the continuous green fringe right under a planted edge: a ragged band, olive where lit"""
    rs = np.random.RandomState((seed + 5) % (2 ** 31))
    nz = smooth_noise(rs)
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = max(hi - lo, 1e-6)
    a = lo
    while a < hi - 0.5:
        cw = min(hi - a, chunk)
        n = max(3, int(cw / 1.3))
        top, bot = [], []
        for i in range(n + 1):
            aa = a + cw * i / n
            yy = y0 + (y1 - y0) * (aa - lo) / L
            top.append(P3(f, aa, r + 0.8, yy + 0.4))
        for i in range(n, -1, -1):
            aa = a + cw * i / n
            yy = y0 + (y1 - y0) * (aa - lo) / L
            dd = drop[0] + (drop[1] - drop[0]) * nz(aa)
            bot.append(P3(f, aa, r + 0.8, yy - dd))
        am = a + cw / 2
        ym = y0 + (y1 - y0) * (am - lo) / L
        dep = cam.depth(P3(f, am, r, ym))
        b = lit_fn(am, ym) if lit_fn else 0.0
        vt = cam.project(top[len(top) // 2])[1]
        vb = vt + cam.px(drop[1], dep)
        gf.quad3d(kit, cam, top + bot, [(vt, gf.hz(gf.leaf_ramp((0.2 + 0.55 * b) * k), dep, 0.85)),
                                        (vb, gf.hz(gf.leaf_ramp((0.08 + 0.3 * b) * k), dep, 0.85))], z=dep - 1.2)
        a += cw


def hedge(kit, cam, f, a0, a1, r, y0, y1=None, h=(1.2, 2.6), seed=0, lit_fn=None):
    """the planted bed on the edge seen from in front: a bumpy dark-green band standing on the edge"""
    rs = np.random.RandomState((seed + 77) % (2 ** 31))
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = hi - lo
    a = lo
    while a < hi - 0.5:
        cw = min(hi - a, rs.uniform(8.0, 16.0))
        n = max(3, int(cw / 1.6))

        def yat(aa):
            return y0 + (y1 - y0) * (aa - lo) / max(L, 1e-6)
        top = [P3(f, a + cw * i / n, r - 0.6, yat(a + cw * i / n) + rs.uniform(*h)) for i in range(n + 1)]
        base = [P3(f, a + cw, r - 0.6, yat(a + cw) - 0.2), P3(f, a, r - 0.6, yat(a) - 0.2)]
        dep = cam.depth(P3(f, a + cw / 2, r, yat(a + cw / 2)))
        b = lit_fn(a + cw / 2, yat(a + cw / 2)) if lit_fn else 0.0
        col = gf.hz(gf.leaf_ramp(rs.uniform(0.22, 0.36) + 0.5 * b), dep, 0.8)
        gf.quad3d(kit, cam, top + base, col, z=dep - 0.9)
        a += cw


def bed_top(kit, cam, f, a0, a1, r0, r1, y, seed=0):
    """the planted top of an edge planter seen from above: a dark-green strip"""
    if cam.pos[1] <= y + 0.5:
        return
    rs = np.random.RandomState((seed + 3) % (2 ** 31))
    lo, hi = min(a0, a1), max(a0, a1)
    a = lo
    while a < hi - 0.5:
        cw = min(hi - a, 24.0)
        pts = [P3(f, a, r0, y), P3(f, a + cw, r0, y), P3(f, a + cw, r1, y), P3(f, a, r1, y)]
        dep = cam.depth(P3(f, a + cw / 2, r1, y))
        gf.quad3d(kit, cam, pts, gf.hz(gf.leaf_ramp(rs.uniform(0.26, 0.4)), dep, 0.8), z=dep - 0.5)
        a += cw


def curtains(kit, cam, f, a0, a1, r, y0, drop=(6.0, 14.0), seed=0, lit=0.45, width=(14.0, 32.0),
             gap=(30.0, 70.0)):
    """a few long, heavy vine curtains hanging from a planted edge, calm concrete between them"""
    rs = np.random.RandomState((seed + 11) % (2 ** 31))
    lo, hi = min(a0, a1), max(a0, a1)
    a = lo + rs.uniform(2.0, gap[0])
    while a < hi - 8.0:
        cw = min(hi - a, rs.uniform(*width))
        if cw < 8.0:
            break
        dmax = rs.uniform(*drop)
        n = max(6, int(cw / 1.2))
        top = [P3(f, a + cw * i / n, r + 0.9, y0 + 0.4) for i in range(n + 1)]
        hem, prev = [], 0.5
        for i in range(n + 1):
            t = i / n
            env = math.sin(math.pi * (0.06 + 0.88 * t)) ** 0.6
            k = 0.45 * prev + 0.55 * rs.uniform(0.35, 1.0)
            if rs.rand() < 0.18:
                k = rs.uniform(0.85, 1.15)
            prev = k
            hem.append(dmax * env * k)
        bot = [P3(f, a + cw * i / n, r + 0.9, y0 - max(1.0, hem[i])) for i in range(n, -1, -1)]
        dep = cam.depth(P3(f, a + cw / 2, r, y0))
        b = rs.uniform(0.2, 0.3)
        vt = cam.project(top[0])[1]
        gf.quad3d(kit, cam, top + bot, [(vt, gf.hz(gf.leaf_ramp(b + 0.12 + 0.3 * lit), dep, 0.85)),
                                        (vt + cam.px(dmax, dep), gf.hz(gf.leaf_ramp(b * 0.7), dep, 0.85))],
                  z=dep - 1.3)
        for k in range(int(cw / 1.4)):
            aa = a + cw * (k + rs.uniform(0.1, 0.9)) / int(cw / 1.4)
            ln = dmax * rs.uniform(0.3, 1.0) * (0.4 + 0.6 * math.sin(math.pi * (aa - a) / cw))
            col = gf.leaf_ramp(b * 0.55) if rs.rand() < 0.5 else gf.leaf_ramp(b + lit * rs.uniform(0.2, 0.6))
            gf.stroke3d(kit, cam, [P3(f, aa, r + 0.95, y0 - 0.5), P3(f, aa + rs.uniform(-0.3, 0.3), r + 0.95, y0 - ln)],
                        rs.uniform(0.6, 0.9), gf.hz(col, dep, 0.85), z=dep - 1.31 - 0.0001 * k, min_px=0.9)
        a += cw + rs.uniform(*gap)


def palm_row(kit, cam, f, a0, a1, r, y0, y1=None, seed=0, groups=(2, 4), gap=(18.0, 40.0), step=(6.0, 10.0),
             hgt=(8.0, 13.0), lit=0.3, uplit_p=0.35, kinds=("feather", "feather", "fan"), skip=()):
    """palms in groups along an edge, dark rests between the groups (never an even sprinkle)"""
    rs = np.random.RandomState((seed + 191) % (2 ** 31))
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = hi - lo
    a = lo + rs.uniform(2.0, 10.0)
    n = 0
    while a < hi - 2.0:
        ng = rs.randint(groups[0], groups[1] + 1)
        up = rs.rand() < uplit_p
        for i in range(ng):
            if a > hi - 2.0:
                break
            if any(s0 <= a <= s1 for s0, s1 in skip):
                a += rs.uniform(*step)
                continue
            y = y0 + (y1 - y0) * (a - lo) / max(L, 1e-6)
            gf.palm(kit, cam, P3(f, a, r, y), rs.uniform(*hgt), kind=kinds[rs.randint(len(kinds))],
                    lit=(lit + 0.4 if up else lit) * rs.uniform(0.8, 1.1), seed=seed * 31 + n, lean=rs.uniform(-0.8, 0.8))
            if up:
                gf.uplight(kit, cam, P3(f, a, r + 0.8, y + 0.2), reach_m=5.0, strength=0.9, core=False)
            n += 1
            a += rs.uniform(*step)
        a += rs.uniform(*gap)


# ---------------------------------------------------------------------------------------------
# light pockets: where the small warm garden lights gather round a group of loggias (B's far view);
# dark stretches between them; none in the cascade's column (it is lit by itself)
# ---------------------------------------------------------------------------------------------
CLUSTERS = {}


def make_clusters(seen):
    """pockets centred on real ledges (so each one lands on the face), spread over the heights, with dark
    stretches between them; none in the cascade's column"""
    rs = np.random.RandomState(4242)
    for f in seen:
        rows = [L for L in M.LEDGES if L["face"] == f and L["a"][1] - L["a"][0] > 30.0]
        lo, hi = M.a_extent(f, 0)
        n = int((hi - lo) / 46.0)
        cl = []
        tries = 0
        while len(cl) < n and tries < 400:
            tries += 1
            L = rows[rs.randint(len(rows))]
            c = rs.uniform(L["a"][0] + 8.0, L["a"][1] - 8.0)
            if abs(c) < 75.0:
                continue                       # the cascade's column
            w = rs.uniform(9.0, 20.0)
            ya = L["y"] - 1.0
            yb = ya + rs.uniform(20.0, 45.0)
            if any(abs(c - c2) < w + w2 + 40 and ya < yb2 + 20 and ya2 < yb + 20 for c2, w2, ya2, yb2 in cl):
                continue
            cl.append((c, w, ya, yb))
        CLUSTERS[f] = cl


def lit_at(f, a, y):
    b = 0.0
    for c, w, ylo, yhi in CLUSTERS.get(f, ()):
        if ylo <= y <= yhi:
            b = max(b, 1.0 - abs(a - c) / (w + 6.0))
    return max(0.0, b)


# ---------------------------------------------------------------------------------------------
# the fine steps: the garden ledges, one composition per face, not all dressed alike
# ---------------------------------------------------------------------------------------------
def riser_r(f, m, y):
    """the battered riser of tier m on face f at height y (its foot is the inner edge of tread m)"""
    y0, y1 = M.LV[m], M.LV[m + 1]
    r0, r1 = M.foot_dist(f, m), M.e(f, m + 1)
    t = (y - y0) / max(1e-6, y1 - y0)
    return r0 + (r1 - r0) * t


def tall_window(kit, cam, f, m, a, y_off, w, h, lit, rs):
    """one tall window on the riser of tier m: emissive glass with a warm falloff, or dark glass"""
    ya, yb = M.LV[m] + y_off, M.LV[m] + y_off + h
    ra, rb = riser_r(f, m, ya) + 0.12, riser_r(f, m, yb) + 0.12
    pts = [P3(f, a, ra, ya), P3(f, a + w, ra, ya), P3(f, a + w, rb, yb), P3(f, a, rb, yb)]
    dm = cam.depth(P3(f, a + w / 2, ra, ya))
    if lit:
        q = [cam.project(p)[1] for p in pts]
        k = rs.uniform(0.85, 1.1)
        gf.quad3d(kit, cam, pts, [(min(q), gf.hz(mul("#8a5a36", k), dm, 0.45)), (max(q), gf.hz(mul("#e09a50", k), dm, 0.45))],
                  z=dm - 0.9, emissive=True)
        u, v, d = cam.project(P3(f, a + w / 2, ra, ya + h * 0.4))
        kit.glow(u, v, d, max(2.0, cam.px(h * 0.9, d)), gf.hz("#c98a48", d, 0.5), 0.16, z=dm - 0.89)
    else:
        gf.quad3d(kit, cam, pts, gf.hz("#1a2227", dm, 0.8), z=dm - 0.9)


def ledge_style(i, L, rs):
    """vines (curtains, no lights of their own), garden (planted edge, lights where a pocket crosses),
    bare (a thin green lip only). The bands above the halls are heavy green (vines)."""
    if L["face"] == "S" and near_cascade(L["a"][0], L["y"], 0) or (L["face"] == "S" and near_cascade(L["a"][1], L["y"], 0)):
        return "band"
    v = rs.rand()
    return "vines" if v < 0.33 else ("garden" if v < 0.75 else "bare")


def pocket_glows(kit, cam, seen):
    """a soft warm air round each pocket of garden lights (the lights alone are 1-3 px from 700 m)"""
    for f in seen:
        for (c, w, ya, yb) in CLUSTERS.get(f, ()):
            ym = 0.5 * (ya + yb)
            m = max(0, min(M.NM - 2, sum(1 for y in M.LV if y <= ym) - 1))
            p = P3(f, c, M.e(f, m) - 1.0, ym)
            u, v, d = cam.project(p)
            kit.glow(u, v, d, cam.px(w * 1.3, d), gf.hz("#d98c45", d, 0.5), 0.16, z=d - 1.0, sy=1.2)


def ledges(kit, cam, seen, rs, counts):
    for i, L in enumerate(M.LEDGES):
        f = L["face"]
        if f not in seen:
            continue
        a0, a1 = L["a"]
        r, y, m = L["r"], L["y"], L["m"]
        sd = 20000 + 37 * i
        style = ledge_style(i, L, rs)

        def lf(a, yy, f=f):
            return lit_at(f, a, yy)
        if style == "bare":
            lip(kit, cam, f, a0, a1, r, y, drop=(0.6, 1.8), seed=sd, lit_fn=lf, k=0.9)
            hedge(kit, cam, f, a0, a1, r, y, h=(0.4, 1.0), seed=sd, lit_fn=lf)
        else:
            lip(kit, cam, f, a0, a1, r, y, drop=(1.2, 3.6), seed=sd, lit_fn=lf)
            hedge(kit, cam, f, a0, a1, r, y, h=(0.8, 2.2), seed=sd, lit_fn=lf)
        bed_top(kit, cam, f, a0, a1, r - min(1.6, L["depth"] * 0.45), r - 0.2, y + 0.9, seed=sd)
        if style == "vines":
            curtains(kit, cam, f, a0, a1, r, y, drop=(5.0, 11.0), seed=sd, width=(14.0, 34.0), gap=(18.0, 60.0),
                     lit=0.3)
        if style == "band":
            curtains(kit, cam, f, a0, a1, r, y, drop=(4.0, min(10.0, L["riser_above"] if L.get("riser_above") else 9.0)),
                     seed=sd, width=(16.0, 40.0), gap=(4.0, 16.0), lit=0.4)
            continue
        # the homes behind the garden: a sparse row of tall dark loggia openings in the riser above, in one
        # or two groups, varied per ledge, none on about a third of the ledges (never a grid)
        if m + 1 < M.NM - 1 and rs.rand() < 0.66:
            hh = min(5.5, M.LV[m + 1] - y - 3.2)
            if hh > 3.0:
                for g in range(rs.randint(1, 3)):
                    ag = rs.uniform(a0 + 6.0, max(a0 + 7.0, a1 - 40.0))
                    if lit_at(f, ag + 10.0, y) > 0.05:
                        continue
                    nl = rs.randint(3, 7)
                    sp = rs.uniform(3.6, 4.6)
                    for k in range(nl):
                        aw = ag + k * sp
                        if a0 + 2 < aw < a1 - 4:
                            tall_window(kit, cam, f, m, aw, 1.3, 1.7, hh, False, rs)
        # the pockets crossing this row: uplights (the hot points), lit palms, loggia groups
        for (c, w, ylo, yhi) in CLUSTERS.get(f, ()):
            if not (ylo <= y <= yhi) or c + w < a0 or c - w > a1:
                continue
            if style != "bare":
                for j in range(max(3, int(w / 2.2))):
                    a = c + rs.uniform(-w, w)
                    if a0 + 1 < a < a1 - 1:
                        gf.uplight(kit, cam, P3(f, a, r - 0.4, y + 0.8), 3.6, 0.85, core=rs.rand() < 0.6)
                        counts["lights"] += 1
            for j in range(rs.randint(0, 3)):
                a = c + rs.uniform(-w, w)
                if a0 + 3 < a < a1 - 3:
                    gf.palm(kit, cam, P3(f, a, r - 1.4, y + 0.6), rs.uniform(9.0, 14.0),
                            kind="feather" if rs.rand() < 0.7 else "fan", lit=0.72, seed=int(rs.randint(1 << 30)),
                            lean=rs.uniform(-0.5, 0.5))
                    counts["palms"] += 1
            if m + 1 < M.NM - 1 and rs.rand() < 0.6:
                hh = min(6.0, M.LV[m + 1] - y - 3.0)
                if hh > 3.0:
                    ag = c + rs.uniform(-w, w * 0.4)
                    for k in range(rs.randint(2, 4)):
                        aw = ag + k * rs.uniform(3.6, 5.0)
                        if a0 + 2 < aw < a1 - 4:
                            tall_window(kit, cam, f, m, aw, 1.4, 1.8, hh, rs.rand() < 0.85, rs)
                            counts["windows"] += 1
        # a few dark palms along the row (never an even sprinkle)
        if style != "bare":
            a = a0 + rs.uniform(10, 110)
            while a < a1 - 4:
                if lf(a, y) < 0.2:
                    gf.palm(kit, cam, P3(f, a, r - 1.4, y + 0.6), rs.uniform(9.0, 14.0),
                            kind="feather" if rs.rand() < 0.7 else "fan", lit=0.14, seed=int(rs.randint(1 << 30)),
                            lean=rs.uniform(-0.5, 0.5))
                    counts["palms"] += 1
                a += rs.uniform(80.0, 170.0)
        # the silhouettes: dark palms at the outer ends of the S face (both ends are against the haze)
        lo_f, hi_f = M.a_extent(f, m)
        for end, sgn in ((a0, 1), (a1, -1)):
            if abs(end - (lo_f if sgn > 0 else hi_f)) < 25 and rs.rand() < 0.6:
                ae = end + sgn * rs.uniform(2.0, 9.0)
                gf.palm(kit, cam, P3(f, ae, r - rs.uniform(1.0, 2.0), y + 0.6), rs.uniform(12.0, 18.0),
                        kind="fan" if rs.rand() < 0.4 else "feather", lit=0.08, seed=int(rs.randint(1 << 30)),
                        lean=rs.uniform(-0.5, 0.5))


# ---------------------------------------------------------------------------------------------
# the street: five deeper, warmer shelves on the city face, each beginning with its lit flight block
# ---------------------------------------------------------------------------------------------
def band_gaps(f, m):
    return M._cut_a_ranges(f, m - 1, ("band",), 1.0)


def street_edges(kit, cam, seen, rs):
    for s in M.STRIPS[:20]:
        k, f = s["k"], s["face"]
        if f not in seen:
            continue
        r1, y, m = s["r"][1], s["y"], s["m"]
        ex = band_gaps(f, m)
        for (p0, p1) in M._free(s["a_level"], s["a"][1], ex):
            sd = 1000 * k + int(p0)

            def lf(a, yy):
                return 0.55
            # the deeper shadow under the street's edge: the shelf overhangs its riser
            nseg = max(1, int((p1 - p0) / 20))
            for t in range(nseg):
                q0 = p0 + t * (p1 - p0) / nseg
                q1 = p0 + (t + 1) * (p1 - p0) / nseg
                ra, rb = r1 + 0.3, r1 + 0.3 + M.BATTER * 0.6
                pts = [P3(f, q0, ra, y - 0.2), P3(f, q1, ra, y - 0.2), P3(f, q1, rb, y - 7.0), P3(f, q0, rb, y - 7.0)]
                dq = cam.depth(P3(f, (q0 + q1) / 2, r1, y))
                vt, vb = cam.project(pts[0])[1], cam.project(pts[3])[1]
                gf.quad3d(kit, cam, pts, [(min(vt, vb), gf.hz("#0e1519", dq, 0.8)), (max(vt, vb), gf.hz("#1c262c", dq, 0.8))],
                          z=dq - 1.1)
            lip(kit, cam, f, p0, p1, r1, y, drop=(1.5, 4.0), seed=sd, lit_fn=lf)
            curtains(kit, cam, f, p0, p1, r1, y, drop=(6.0, 13.0), seed=sd, lit=0.6, width=(16.0, 34.0),
                     gap=(26.0, 60.0))
            hedge(kit, cam, f, p0, p1, r1, y, h=(1.8, 3.4), seed=sd, lit_fn=lf)
            bed_top(kit, cam, f, p0, p1, r1 - M.EDGE_PLANTER + 0.4, r1 - 0.2, y + 1.2, seed=sd)
            palm_row(kit, cam, f, p0, p1, r1 - 2.0, y + 1.0, seed=sd, lit=0.34, groups=(2, 4), gap=(8.0, 20.0),
                     step=(5.0, 8.0), hgt=(14.0, 22.0), uplit_p=0.6)
            # the warm lip: small lights along the planter, in runs (the street is the second light)
            a = p0 + rs.uniform(2, 8)
            while a < p1 - 2:
                if rs.rand() < 0.7:
                    gf.uplight(kit, cam, P3(f, a, r1 - 0.6, y + 1.0), 3.8, 0.9, core=rs.rand() < 0.5)
                a += rs.uniform(5.0, 10.0)
        # the stepped planter beside the corner flight (sloped)
        fl = s["flight"]
        if fl["r_out"] - (s["r"][0] + M.STAIR_W) > 2.0 and f in seen:
            ya, yb = fl["y0"], fl["y1"]
            lip(kit, cam, f, fl["a0"], fl["a1"], fl["r_out"], ya + 1.2, yb + 1.2, drop=(1.0, 2.6), seed=5000 + k)
            hedge(kit, cam, f, fl["a0"], fl["a1"], fl["r_out"], ya + 1.2, yb + 1.2, h=(1.2, 2.4), seed=5000 + k)
            palm_row(kit, cam, f, fl["a0"], fl["a1"], fl["r_out"] - 2.0, ya + 1.2, yb + 1.2, seed=5000 + k, lit=0.5,
                     groups=(1, 2), gap=(14.0, 22.0), hgt=(9.0, 13.0), uplit_p=0.7)


def street_ex(s):
    f = s["face"]
    ex = band_gaps(f, s["m"] + 1)
    if f == "S":
        ex += hall_cut_ex(s["k"], 2.0)
    if f == "S" and s["k"] == 16:
        ex.append((-M.SUMMIT_BAY["x"][1] - 2.0, -M.SUMMIT_BAY["x"][0] + 2.0))
    return ex


def arcades(sc, cam, seen):
    """the shop arcade at the foot of the riser above every street: a dark band 6 m high with slim
    piers (Scene quads, so washes light them); the lit shops sit in it"""
    for s in M.STRIPS[:20]:
        f = s["face"]
        if f not in seen:
            continue
        y = s["y"]
        r = s["r"][0] + 0.05
        n = nrm3(f)
        for (p0, p1) in M._free(s["a_level"] + 2.0, s["a"][1] - M.SHELF + 2.0, street_ex(s)):
            pts = [P3(f, p0, r, y), P3(f, p1, r, y), P3(f, p1, r, y + M.SHOP_H), P3(f, p0, r, y + M.SHOP_H)]
            sc.quad(M._oriented(pts, n), ("#20272b", "#161b1e"), kind="wall", name="arcade", two_sided=False,
                    receive=True)
            a = p0 + 3.0
            while a < p1 - 1.0:
                q = [P3(f, a - 0.6, r + 0.06, y), P3(f, a + 0.6, r + 0.06, y), P3(f, a + 0.6, r + 0.06, y + M.SHOP_H),
                     P3(f, a - 0.6, r + 0.06, y + M.SHOP_H)]
                sc.quad(M._oriented(q, n), "#3a4246", kind="wall", name="arcade_pier", two_sided=False, receive=True)
                a += 6.0


def shops(sc, kit, cam, seen, emit):
    for i, q in enumerate(M.SHOPS):
        if q["p0"] is None or q["face"] not in seen or str(q.get("floor", "")).startswith("HALL"):
            continue
        p0, p1 = q["p0"], q["p1"]
        n = nrm3(q["face"])
        pm = ((p0[0] + p1[0]) / 2, p0[1], (p0[2] + p1[2]) / 2)
        if not emit:
            sc.wash((pm[0] + n[0] * 4.0, pm[1] + 2.0, pm[2] + n[2] * 4.0), 9.0 + 0.6 * q["w"], 1.4)
            continue
        e = 0.08
        a = (p0[0] + n[0] * e, p0[1], p0[2] + n[2] * e)
        b = (p1[0] + n[0] * e, p1[1], p1[2] + n[2] * e)
        u, v, dd = cam.project(((p0[0] + p1[0]) / 2 + n[0] * 3.0, p0[1] + 2.5, (p0[2] + p1[2]) / 2 + n[2] * 3.0))
        kit.glow(u, v, dd, max(4.0, cam.px(1.0 * q["w"], dd)), gf.hz("#e59949", dd, 0.5), 0.5, sy=0.6)
        kind = q["kind"]
        awn = "maroon" if (kind in ("cafe", "florist", "hatter", "jeweller", "perfumer") or i % 3 == 0) else \
            ("slate" if i % 4 == 1 else None)
        inside = "cafe" if kind in ("cafe", "tea room", "small hotel") else ("figures" if i % 2 else "display")
        gf.shopfront(kit, cam, a, b, height_m=5.5, awning=awn, inside=inside, lamp=False, door=False, seed=i,
                     wash=False)
        # the arcade's lit soffit over the shop
        y = p0[1]
        e2 = 0.4
        pts = [(p0[0] + n[0] * e2, y + M.SHOP_H - 1.4, p0[2] + n[2] * e2), (p1[0] + n[0] * e2, y + M.SHOP_H - 1.4, p1[2] + n[2] * e2),
               (p1[0] + n[0] * e2, y + M.SHOP_H - 0.2, p1[2] + n[2] * e2), (p0[0] + n[0] * e2, y + M.SHOP_H - 0.2, p0[2] + n[2] * e2)]
        dm = cam.depth(pm)
        gf.quad3d(kit, cam, pts, (gf.hz("#f0b060", dm, 0.45), gf.hz("#c07a40", dm, 0.45)), z=dm - 0.7, emissive=True)


def east_shop_spots():
    """the model puts most shops west of the cascade; on the lower streets the arcade east of it gets a
    few painted shop pairs, so the face balances about the axis (painting only, not model data).
    Returns [(p0, p1, i)] with p0, p1 the bottom corners on the arcade wall."""
    out = []
    i = 0
    for s in M.STRIPS[:20]:
        if s["face"] != "S" or s["k"] not in (4, 8, 12):
            continue
        y = s["y"]
        r = s["r"][0] + 0.07
        taken = []
        for q in M.SHOPS:
            if q.get("floor") == s["id"] and q["p0"] is not None:
                taken.append(0.5 * (q["p0"][0] + q["p1"][0]))
        for (p0, p1) in M._free(s["a_level"] + 2.0, s["a"][1] - M.SHELF + 2.0, street_ex(s)):
            a = p0 + 10.0
            while a < min(p1, -30.0) - 20.0:
                x = -a - 20.0
                if all(abs(x + 10.0 - tx) > 16.0 for tx in taken):
                    for kk in range(2):
                        out.append(((x + 10.0 * kk, y, r), (x + 10.0 * kk + 9.0, y, r), i))
                        i += 1
                a += 44.0
    return out


def east_shops(sc, kit, cam, emit):
    for (p0, p1, i) in east_shop_spots():
        pm = (0.5 * (p0[0] + p1[0]), p0[1], p0[2])
        if not emit:
            sc.wash((pm[0], pm[1] + 2.0, pm[2] + 4.0), 14.0, 1.4)
            continue
        u, v, dd = cam.project((pm[0], pm[1] + 2.5, pm[2] + 3.0))
        kit.glow(u, v, dd, max(4.0, cam.px(9.0, dd)), gf.hz("#e59949", dd, 0.5), 0.5, sy=0.6)
        gf.shopfront(kit, cam, p0, p1, height_m=5.5, awning="maroon" if i % 2 == 0 else None,
                     inside="cafe" if i % 3 == 0 else "display", lamp=False, door=False, seed=600 + i, wash=False)


def flight_corner_lips(kit, cam, seen):
    """the tiers behind the first flight's block have no ledge rows in the model; where their edges show
    above the flight they get the same green lips, hedges and a vine curtain, so no bare grey steps"""
    if "S" not in seen:
        return
    s0 = M.STRIPS[0]
    fl = s0["flight"]
    a_s, a_e, y_s, y_e = fl["a0"], fl["a1"], fl["y0"], fl["y1"]
    for m in range(1, s0["m"]):
        if any(L["face"] == "S" and L["m"] == m and L["a"][0] < a_e - 2.0 for L in M.LEDGES):
            continue
        y = M.LV[m]
        lo_f, hi_f = M.a_extent("S", m)
        a_lim = a_s + (y - 1.0 - y_s) * (a_e - a_s) / (y_e - y_s)
        a0, a1 = lo_f + 3.0, min(a_e - 1.0, a_lim)
        if a1 - a0 < 6.0:
            continue
        r = M.e("S", m)
        sd = 31000 + 17 * m
        lip(kit, cam, "S", a0, a1, r, y, drop=(1.0, 3.2), seed=sd)
        hedge(kit, cam, "S", a0, a1, r, y, h=(0.8, 2.0), seed=sd)
        curtains(kit, cam, "S", a0, a1, r, y, drop=(4.0, 9.0), seed=sd, width=(12.0, 26.0), gap=(16.0, 40.0), lit=0.3)


def corner_notches(kit, cam, seen):
    """where each street of the city face reaches the west outline it turns the corner: a lamp pair, the
    end of an awning and a palm group mark the turn"""
    if "S" not in seen:
        return
    for s in M.STRIPS[:20]:
        if s["face"] != "S":
            continue
        y, (r0, r1) = s["y"], s["r"]
        a_end = s["a"][1]
        x = -a_end
        for r in (r0 + 2.0, r1 - 1.5):
            gf.lantern(kit, cam, (x + 1.5, y + 3.2, r), 1.8)
        d = cam.depth((x + 3.0, y, r0))
        q = [(x + 0.5, y + M.SHOP_H - 1.2, r0 + 0.3), (x + 7.0, y + M.SHOP_H - 1.2, r0 + 0.3),
             (x + 7.0, y + M.SHOP_H - 2.6, r0 + 2.2), (x + 0.5, y + M.SHOP_H - 2.6, r0 + 2.2)]
        gf.quad3d(kit, cam, q, gf.hz("#6a3d39", d, 0.6), z=d - 1.5)
        u, v, dd = cam.project((x + 3.0, y + 3.0, r0 + 4.0))
        kit.glow(u, v, dd, cam.px(11.0, dd), gf.hz("#e09a50", dd, 0.5), 0.35, z=d - 1.4, sy=0.7)
        for j in range(2):
            gf.palm(kit, cam, (x + 3.0 + 4.0 * j, y + 0.8, r1 - 3.0 - j), 13.0 + 3.0 * j, kind="fan" if j else "feather",
                    lit=0.7, seed=4400 + s["k"] * 3 + j, lean=0.6 - 1.2 * j)


def shelves(kit, cam, seen, rs):
    """on each street seen from above: forecourt beds against the arcade with palm groves in groups, and
    the corner square with one big uplit fan palm where the street turns"""
    for s in M.STRIPS[:20]:
        f = s["face"]
        if f not in seen:
            continue
        y = s["y"]
        r0, r1 = s["r"]
        a_lv, a_end = s["a_level"], s["a"][1]
        ex = []
        for q in M.SHOPS:
            if q.get("floor") == s["id"] and q["p0"] is not None:
                qa = M.to_ar(f, q["p0"][0], q["p0"][2])[0]
                qb = M.to_ar(f, q["p1"][0], q["p1"][2])[0]
                ex.append((min(qa, qb) - 3.0, max(qa, qb) + 3.0))
        ex += street_ex(s)
        for j, (p0, p1) in enumerate(M._free(a_lv + 4.0, a_end - 4.0, ex)):
            if p1 - p0 < 8.0:
                continue
            if cam.pos[1] > y + 4.0:
                bed_top(kit, cam, f, p0, p1, r0 + 0.5, r0 + M.FORE_W - 0.5, y + 0.6, seed=8000 + 50 * s["k"] + j)
            a = p0 + rs.uniform(6.0, 20.0)
            while a < p1 - 8.0:
                for mm in range(rs.randint(2, 4)):
                    aa = a + mm * rs.uniform(4.0, 6.0)
                    if aa > p1 - 3.0:
                        break
                    gf.palm(kit, cam, P3(f, aa, r0 + rs.uniform(2.0, 4.0), y + 0.6), rs.uniform(12.0, 18.0),
                            kind="feather" if rs.rand() < 0.6 else "fan", lit=0.7, seed=9500 + 7 * s["k"] + int(aa),
                            lean=rs.uniform(-0.8, 0.8))
                    gf.uplight(kit, cam, P3(f, aa, r0 + 5.0, y + 0.8), reach_m=4.0, strength=0.8, core=False)
                a += rs.uniform(45.0, 80.0)
        a = a_end - M.SHELF * 0.5
        gf.palm(kit, cam, P3(f, a, r1 - 6.0, y + 1.0), rs.uniform(17.0, 22.0), kind="fan", lit=0.8,
                seed=8800 + s["k"], lean=rs.uniform(-1, 1))
        gf.uplight(kit, cam, P3(f, a, r1 - 4.5, y + 1.2), reach_m=6.0, strength=0.9, core=False)
        gf.flowers(kit, cam, P3(f, a + 2.0, r1 - 4.0, y + 1.3), 2.6, seed=8900 + s["k"])


def street_windows(kit, cam, seen, rs):
    """where a street has no shops, a few groups of tall lit windows (homes over the arcade) in the riser
    above it, so every street reads as a warm shelf; never a grid"""
    for s in M.STRIPS[:20]:
        f = s["face"]
        if f not in seen:
            continue
        m = s["m"]
        rise = M.LV[m + 1] - M.LV[m] if m + 1 < M.NM else 0.0
        if rise < M.SHOP_H + 6.0:
            continue
        ex = list(street_ex(s))
        for q in M.SHOPS:
            if q.get("floor") == s["id"] and q["p0"] is not None:
                qa = M.to_ar(f, q["p0"][0], q["p0"][2])[0]
                qb = M.to_ar(f, q["p1"][0], q["p1"][2])[0]
                ex.append((min(qa, qb) - 8.0, max(qa, qb) + 8.0))
        for (p0, p1) in M._free(s["a_level"] + 4.0, s["a"][1] - M.SHELF, ex):
            a = p0 + rs.uniform(6.0, 30.0)
            while a < p1 - 12.0:
                hh = min(6.5, rise - M.SHOP_H - 3.0)
                for k in range(rs.randint(2, 4)):
                    tall_window(kit, cam, f, m, a + 3.8 * k, M.SHOP_H + 1.4, 1.8, hh, rs.rand() < 0.85, rs)
                a += rs.uniform(50.0, 85.0)


def street_glow(kit, cam, seen):
    """the arcade's light spilling out over each street: soft warm air along the shelf, stronger on the
    streets above the eye (their shop fronts hide behind the edge); broken where the street is cut"""
    for s in M.STRIPS[:20]:
        f = s["face"]
        if f not in seen:
            continue
        above = s["y"] > cam.pos[1] - 6.0
        for (p0, p1) in M._free(s["a_level"] + 2.0, s["a"][1] - 2.0, street_ex(s)):
            a = p0 + 9.0
            while a < p1 - 6.0:
                u, v, d = cam.project(P3(f, a, s["r"][0] + 4.0, s["y"] + 4.0))
                kit.glow(u, v, d, cam.px(12.0, d), gf.hz("#e09a50", d, 0.5), 0.2 if above else 0.12, z=d - 1.0,
                         sy=0.55)
                a += 17.0
            if above:
                # streets above the eye: their shop fronts hide behind the edge, so a lamp line on the edge
                a = p0 + 7.0
                while a < p1 - 4.0:
                    gf.lantern(kit, cam, P3(f, a, s["r"][1] - 0.8, s["y"] + 2.2), 1.6, spill=False)
                    a += 15.0


def street_washes(sc, seen):
    """the street shelves are warmer than the ledges: a low warm wash along each street's arcade"""
    for s in M.STRIPS[:20]:
        f = s["face"]
        if f not in seen:
            continue
        for (p0, p1) in M._free(s["a_level"] + 2.0, s["a"][1] - 2.0, street_ex(s)):
            a = p0 + 10.0
            while a < p1 - 5.0:
                sc.wash(P3(f, a, s["r"][0] + 6.0, s["y"] + 2.5), 16.0, 1.0)
                sc.wash(P3(f, a + 13.0, s["r"][0] + 2.0, s["y"] + 9.0), 14.0, 0.8)
                a += 26.0


def flight_solids(sc, seen):
    """the corner flights as real flights (the model's near-LOD treads and landings) on the faces seen"""
    done = set()
    for s in M.STRIPS:
        if s["face"] in seen:
            done.add("flightband%d" % s["k"])
    sc.faces = [fc for fc in sc.faces if (fc.name or "") not in done]
    for s in M.STRIPS:
        if s["face"] in seen:
            M._near_flights(sc, s)


def flight_points(fl, step=8.0):
    fb = fl["stair"]
    a0, a1 = fl["a"]
    y0 = fl["y"][0]
    n = max(3, int(round((a1 - a0) / step)))
    return [(a0 + (a1 - a0) * i / n, M.stair_height(fb, y0, (a1 - a0) * i / n)) for i in range(n + 1)]


FLIGHT_POOL_M = 17.0     # lamps on the flights' walls: one pool of light every this many metres along the run


def flight_lap(fl):
    """0 for the lowest flight on the face, 1 for the next, ...: each lap up is a little dimmer"""
    return int(round((fl["y"][0] - M.LV[0]) / 100.0))


def flight_dim(fl):
    return 0.86 ** flight_lap(fl)


def flight_lamps(kit, cam, anchors, seen):
    """each flight as a broad masonry block: a pale coping along the top of its outer wall, lanterns on
    both walls in pools (dark stone between), a lit landing at the street where it starts"""
    for fl in anchors["flights"]:
        f = fl["face"]
        if f not in seen:
            continue
        r0, rb, r1 = fl["r"]
        k = flight_dim(fl)
        pts = flight_points(fl, step=FLIGHT_POOL_M)
        # the coping: the outer wall's top edge, a thin light line (masonry, not light)
        fp = flight_points(fl, step=6.0)
        line = [P3(f, a, r1 + 0.15, y + 1.25) for (a, y) in fp]
        d = cam.depth(line[len(line) // 2])
        gf.stroke3d(kit, cam, line, 0.8, gf.hz(mul("#7a7064", 0.8 + 0.2 * k), d, 0.7), z=d - 1.4, min_px=1.0)
        line = [P3(f, a, rb + 0.15, y + 1.25) for (a, y) in fp]
        gf.stroke3d(kit, cam, line, 0.6, gf.hz("#5e5a54", d, 0.7), z=d - 1.39, min_px=0.8)
        for (a, y) in pts[1:-1]:
            for r in (r0 + 0.8, rb - 0.2):
                gf.lantern(kit, cam, P3(f, a, r, y + 2.4), 1.9 * (0.8 + 0.2 * k))
            u, v, dd = cam.project(P3(f, a, 0.5 * (r0 + rb), y + 1.5))
            kit.glow(u, v, dd, cam.px(8.0, dd), gf.hz("#e09a50", dd, 0.5), 0.26 * k, z=dd - 1.45, sy=0.7)
        # the landing where the flight reaches its street: a warm pool
        a, y = pts[-1]
        u, v, dd = cam.project(P3(f, a, 0.5 * (r0 + rb), y + 2.0))
        kit.glow(u, v, dd, cam.px(16.0, dd), gf.hz("#e59949", dd, 0.45), 0.34 * k, z=dd - 1.45, sy=0.6)
        # the flight's head and foot: a pair of lanterns
        for (a, y) in (pts[0], pts[-1]):
            for r in (r0 + 0.8, rb - 0.2):
                gf.lantern(kit, cam, P3(f, a, r, y + 3.0), 1.8)


def flight_washes(sc, anchors, seen):
    """pools of lamp light on the treads and walls (local falloff, about two treads' reach), and the
    landing at the street lit"""
    for fl in anchors["flights"]:
        f = fl["face"]
        if f not in seen:
            continue
        r0, rb, r1 = fl["r"]
        k = flight_dim(fl)
        pts = flight_points(fl, step=FLIGHT_POOL_M)
        for (a, y) in pts:
            for r in (r0 + 1.2, rb - 0.6):
                sc.wash(P3(f, a, r, y + 1.0), 7.5, 1.5 * k)
        a, y = pts[-1]
        sc.wash(P3(f, a, 0.5 * (r0 + rb), y + 1.5), 14.0, 1.4 * k)


def band_lamps(kit, cam, seen):
    """the public stair bands are marked only where a band meets a street: a pair of lamps"""
    for f in seen:
        for c in M.BAND_AT[f]:
            for s in M.STRIPS[:20]:
                if s["face"] != f:
                    continue
                lo, hi = min(s["a_level"], s["a"][1]), max(s["a_level"], s["a"][1])
                if not (lo < c < hi):
                    continue
                r = s["r"][1] - 2.0
                for sg in (-1, 1):
                    gf.lantern(kit, cam, P3(f, c + sg * (M.BAND_W / 2 + 1.0), r, s["y"] + 3.2), 1.6)


# ---------------------------------------------------------------------------------------------
# the market ring at the foot (L2): a low warm band, the lit word MARKET, a few palms
# ---------------------------------------------------------------------------------------------
def ring_washes(sc):
    """the market ring's warm light, only where it has a source: the shops west of the first flight, and
    the stalls painted along the foot of the flight block (ring_stalls)"""
    lo, hi = M.a_extent("S", 0)
    fl = M.STRIPS[0]["flight"]
    for t in np.linspace(0.08, 0.92, 9):
        a = lo + (hi - lo) * t
        if fl["a0"] - 4.0 < a < fl["a1"] + 4.0:
            continue
        x, z = M.to_xz("S", a, M.E["S"][0] - M.RING * 0.6)
        sc.wash((x, M.LV[0] + 3.0, z), 26.0, 1.1)
    for st in ring_stall_spots():
        sc.wash((st[0] + 4.5, M.LV[0] + 2.5, st[2] + 4.0), 12.0, 1.3)


def ring_stall_spots():
    """stall fronts along the foot of the first flight's outer wall, where that wall is at least 8 m tall
    above the ring (painting only: the model's market shops are on the west part of the ring)"""
    s0 = M.STRIPS[0]
    fl = s0["flight"]
    f = s0["face"]
    out = []
    a = fl["a1"] - 14.0
    k = 0
    while a > fl["a0"] + 10.0:
        h = (fl["y1"] - fl["y0"]) * (a - fl["a0"]) / (fl["a1"] - fl["a0"])
        if h > 8.0 and k % 3 != 2:
            x, z = M.to_xz(f, a, fl["r_out"] + 0.04)
            out.append((x - 9.0, M.LV[0], z))      # bottom-left of a 9 m front (S face: x = -a)
        a -= 13.0
        k += 1
    return out


def ring_stalls(kit, cam):
    for i, (x, y, z) in enumerate(ring_stall_spots()):
        gf.shopfront(kit, cam, (x, y, z), (x + 9.0, y, z), height_m=5.0, awning="maroon" if i % 2 == 0 else "slate",
                     inside="display" if i % 2 else "figures", lamp=False, door=False, seed=700 + i, wash=False)
        u, v, d = cam.project((x + 4.5, y + 3.0, z + 3.0))
        kit.glow(u, v, d, max(4.0, cam.px(9.0, d)), gf.hz("#e59949", d, 0.5), 0.45, sy=0.6)
        if i % 2 == 0:
            gf.palm(kit, cam, (x + 11.0, y + 0.6, z + 6.0), 15.0, kind="feather", lit=0.75, seed=760 + i, lean=0.3)
            gf.uplight(kit, cam, (x + 11.0, y + 0.8, z + 6.5), 4.5, 0.9, core=False)


def ring_life(kit, cam, rs):
    """palms in a few groups on the ring's edge, the edge's vines over the plinth, the word MARKET"""
    lo, hi = M.a_extent("S", 0)
    r = M.E["S"][0]
    y = M.LV[0]
    lip(kit, cam, "S", lo + 4, hi - 4, r, y, drop=(2.0, 6.0), seed=77)
    curtains(kit, cam, "S", lo + 4, hi - 4, r, y, drop=(8.0, 20.0), seed=78, lit=0.5, width=(18.0, 40.0),
             gap=(20.0, 50.0))
    hedge(kit, cam, "S", lo + 4, hi - 4, r, y, h=(1.4, 2.8), seed=79, lit_fn=lambda a, yy: 0.5)
    sg = M.SIGNS[1]
    p = sg["p"]
    unit = sg["letter_h"] / 5.0 * 1.5
    half = sign_width("MARKET", unit) / 2 + 6.0
    palm_row(kit, cam, "S", lo + 10, hi - 10, r - 3.0, y + 0.8, seed=80, lit=0.5, groups=(2, 4), gap=(40.0, 90.0),
             step=(5.0, 8.0), hgt=(14.0, 20.0), uplit_p=0.8, skip=((-p[0] - half, -p[0] + half),))
    sign_letters(kit, cam, "MARKET", p[0], p[1] + 2.0, p[2] + 0.3, unit, zz=cam.depth(p) - ZB - 2.0)
    u, v, d = cam.project((p[0], p[1] + 2.0 + 2.5 * unit, p[2]))
    kit.glow(u, v, d, cam.px(sign_width("MARKET", unit) * 0.7, d), gf.hz("#e59949", d, 0.4), 0.35,
             z=cam.depth(p) - ZB - 1.9, sy=0.4)


# ---------------------------------------------------------------------------------------------
# the crown: guild hall, bronze shell, clock, the sign THE GARDENS on the roof
# ---------------------------------------------------------------------------------------------
GLYPH = {
    "T": [(0, 4, 3, 5), (1, 0, 2, 5)],
    "H": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 2, 3, 3)],
    "E": [(0, 0, 1, 5), (0, 4, 3, 5), (0, 2, 2.4, 3), (0, 0, 3, 1)],
    "G": [(0, 0, 1, 5), (0, 4, 3, 5), (0, 0, 3, 1), (2, 0, 3, 2.6), (1.6, 2, 3, 2.8)],
    "A": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 4, 3, 5), (0, 2, 3, 3)],
    "R": [(0, 0, 1, 5), (0, 4, 3, 5), (2, 2.6, 3, 5), (0, 2.2, 3, 3.1), [(1.2, 2.2), (2.2, 2.2), (3, 0), (2, 0)]],
    "D": [(0, 0, 1, 5), (0, 4, 2.3, 5), (0, 0, 2.3, 1), (2, 0.7, 3, 4.3)],
    "N": [(0, 0, 1, 5), (2, 0, 3, 5), [(0, 5), (1, 5), (3, 0), (2, 0)]],
    "S": [(0, 4, 3, 5), (0, 2.4, 1, 5), (0, 2, 3, 3), (2, 0, 3, 2.6), (0, 0, 3, 1)],
    "O": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 4, 3, 5), (0, 0, 3, 1)],
    "I": [(1, 0, 2, 5)],
    "L": [(0, 0, 1, 5), (0, 0, 3, 1)],
    "M": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 4, 3, 5), (1.2, 2.2, 1.8, 5)],
    "K": [(0, 0, 1, 5), [(1, 2.2), (2.1, 5), (3, 5), (1.6, 2.5)], [(1, 2.8), (2.1, 0), (3, 0), (1.6, 2.5)]],
    " ": [],
}


def sign_width(text, unit):
    return len(text) * 4.0 * unit - unit


def glyph_polys(ch, x, y0, sx, sy, z):
    out = []
    for g in GLYPH.get(ch, []):
        if isinstance(g, tuple):
            gx0, gy0, gx1, gy1 = g
            out.append([(x + gx0 * sx, y0 + gy0 * sy, z), (x + gx1 * sx, y0 + gy0 * sy, z),
                        (x + gx1 * sx, y0 + gy1 * sy, z), (x + gx0 * sx, y0 + gy1 * sy, z)])
        else:
            out.append([(x + px * sx, y0 + py * sy, z) for px, py in g])
    return out


def sign_letters(kit, cam, text, xc, y0, z, unit, zz=None, col=("#e9a457", "#ffd27a")):
    """block letters as glowing quads on a south-facing plane z, centred on xc, baseline y0"""
    x = xc - sign_width(text, unit) / 2
    for ch in text:
        for pts in glyph_polys(ch, x, y0, unit, unit, z):
            d = cam.depth(pts[0])
            gf.quad3d(kit, cam, pts, (gf.hz(col[1], d, 0.25), gf.hz(col[0], d, 0.25)),
                      z=(zz if zz is not None else d - 4.0), emissive=True)
        x += 4.0 * unit


def crown_solids(sc):
    """a blunt cornice on the guild hall, a portal frame round the door, the washes of the shell and sign"""
    T = M.TEMPLE
    t = T["rect"]
    zf = t[3]
    sc.box(t[0] - 0.8, t[1] + 0.8, T["y1"] - 3.0, T["y1"], zf - 0.5, zf + 0.8, mat=PARAPET, name="temple_cornice",
           skip="b")
    d = T["door"]
    sc.box(d["x"][0] - 2.0, d["x"][1] + 2.0, d["y"][0], d["y"][1] + 1.5, zf, zf + 0.8, mat=PARAPET,
           name="temple_portal", skip="b")
    sc.quad([(d["x"][0], d["y"][0], zf + 0.85), (d["x"][1], d["y"][0], zf + 0.85), (d["x"][1], d["y"][1], zf + 0.85),
             (d["x"][0], d["y"][1], zf + 0.85)], ("#c57d3f", "#f3ab52"), kind="glow", name="temple_door2")
    sc.wash((0.0, 572.0, zf + 9.0), 30.0, 1.6)
    sc.wash((0.0, 590.0, zf + 6.0), 26.0, 1.1)
    for sx in (-1.0, 1.0):                      # the pylons light the front out to its corners
        sc.wash((sx * (t[1] - 5.5), 590.0, zf + 3.0), 18.0, 1.0)
    sc.wash((0.0, T["y1"] + 2.0, zf + 2.0), M.SIGNS[0]["length"] * 0.6, 1.3)


def crown_life(kit, cam, rs):
    T = M.TEMPLE
    zf = T["rect"][3]
    sh = T["shell"]
    # lanterns either side of the door, beds with palms flanking the front
    for sx in (-8.0, 8.0):
        gf.lantern(kit, cam, (sx, 577.0, zf + 1.6), 2.2)
    for (xa, xb, sd) in ((T["rect"][0] - 2.0, -12.0, 620), (12.0, T["rect"][1] + 2.0, 621)):
        gf.garden_bed(kit, cam, (xa, 568.0, zf + 6.0), (xb, 568.0, zf + 6.0), depth_m=2.4, seed=sd, palms=3, lit=0.6,
                      palm_h=(10.0, 14.0), vines=False, facing=(0.0, 1.0), palm_kinds=("fan", "feather"), flowers_n=1)
    # the bronze shell: a half-round fan, ribs radiating from the door head, lit from below
    sh_y, R = sh["y"], sh["r"]
    zsh = zf + 1.5
    ds = cam.depth((0.0, sh_y, zsh))
    N = 18
    pts = []
    for i in range(N + 1):
        th = math.pi * i / N
        rr = R * (1.0 if i % 2 == 0 else 0.93)
        pts.append((rr * math.cos(th), sh_y + rr * math.sin(th), zsh))
    vt, vb = cam.project((0.0, sh_y + R, zsh))[1], cam.project((0.0, sh_y, zsh))[1]
    gf.quad3d(kit, cam, pts, [(vt, gf.hz("#7a5a32", ds, 0.6)), (vt + 0.5 * (vb - vt), gf.hz("#b88648", ds, 0.5)),
                              (vb, gf.hz("#f0bc6c", ds, 0.4))], z=ds - 3.0, emissive=True)
    for i in range(1, N, 2):
        gf.stroke3d(kit, cam, [(0.0, sh_y, zsh + 0.02), pts[i]], 0.8, gf.hz("#3e2c1a", ds, 0.7), z=ds - 3.01)
    gf.stroke3d(kit, cam, pts, 0.9, gf.hz("#e8b66e", ds, 0.4), z=ds - 3.02)
    gf.stroke3d(kit, cam, [(-R, sh_y, zsh + 0.03), (R, sh_y, zsh + 0.03)], 1.0, gf.hz("#e2ad66", ds, 0.4),
                z=ds - 3.02)
    u, v, dd = cam.project((0.0, sh_y + 3.0, zsh))
    kit.glow(u, v, dd, cam.px(R * 1.7, dd), gf.hz("#e59949", dd, 0.4), 0.32, z=ds - 2.99, sy=0.7)
    # the clock: a lit dial set into the centre of the shell's fan (the model's 6 m clock under the parapet
    # is a dot from 900 m; here it is the fan's hub, 0.42 of the shell's radius)
    cy, cr = sh_y + 0.5 * R, 0.42 * R
    zc = zsh + 0.3
    dc = cam.depth((0.0, cy, zc))
    ring = [(cr * 1.25 * math.cos(2 * math.pi * i / 28), cy + cr * 1.25 * math.sin(2 * math.pi * i / 28), zc)
            for i in range(28)]
    dial = [(cr * math.cos(2 * math.pi * i / 28), cy + cr * math.sin(2 * math.pi * i / 28), zc + 0.02) for i in range(28)]
    gf.quad3d(kit, cam, ring, gf.hz("#7a5630", dc, 0.5), z=dc - 3.2)
    gf.quad3d(kit, cam, dial, gf.hz("#fbe7b4", dc, 0.25), z=dc - 3.21, emissive=True)
    for kk in range(12):
        th = 2 * math.pi * kk / 12
        gf.stroke3d(kit, cam, [(0.8 * cr * math.cos(th), cy + 0.8 * cr * math.sin(th), zc + 0.04),
                               (0.95 * cr * math.cos(th), cy + 0.95 * cr * math.sin(th), zc + 0.04)], 0.5, "#6a4a28",
                    z=dc - 3.215, min_px=0.6)
    gf.stroke3d(kit, cam, [(0.0, cy, zc + 0.05), (0.0, cy + 0.72 * cr, zc + 0.05)], 0.9, "#2a2018", z=dc - 3.22)
    gf.stroke3d(kit, cam, [(0.0, cy, zc + 0.05), (0.5 * cr, cy - 0.22 * cr, zc + 0.05)], 1.1, "#2a2018", z=dc - 3.22)
    u, v, dd = cam.project((0.0, cy, zc))
    kit.glow(u, v, dd, cam.px(cr * 2.2, dd), gf.hz("#ffd890", dd, 0.3), 0.4, z=dc - 3.19)
    # two lit pylons: a tall lit slot near each end of the hall's front, full height (they mark its width)
    t = T["rect"]
    for xs_ in (t[0] + 4.0, t[1] - 7.0):
        q = [(xs_, T["y0"] + 4.0, zf + 0.06), (xs_ + 3.0, T["y0"] + 4.0, zf + 0.06),
             (xs_ + 3.0, T["y1"] - 5.0, zf + 0.06), (xs_, T["y1"] - 5.0, zf + 0.06)]
        gf.quad3d(kit, cam, q, [(cam.project(q[2])[1], gf.hz("#f6c878", ds, 0.3)),
                                (cam.project(q[0])[1], gf.hz("#c8803e", ds, 0.3))], z=ds - 2.9, emissive=True)
        u, v, dd = cam.project((xs_ + 1.5, 0.5 * (T["y0"] + T["y1"]), zf))
        kit.glow(u, v, dd, cam.px(9.0, dd), gf.hz("#e59949", dd, 0.4), 0.3, z=ds - 2.89, sy=2.2)
    # the beacon: a broad warm halo in the sky round the top of the hall and its sign
    u, v, dd = cam.project((0.0, T["y1"] + 6.0, zf))
    kit.glow(u, v, dd, cam.px(T["w"] * 1.15, dd), gf.hz("#e8a050", dd, 0.25), 0.26, z=gk3d.BEHIND - 60.0, sy=0.62)
    # the sign THE GARDENS: free-standing lit letters on the roof edge (model letter boxes, deco glyphs)
    sg = M.SIGNS[0]
    gz = sg["z"]
    dsg = cam.depth((0.0, sg["y"][0], gz))
    for ln in sg["lines"]:
        ya, yb = ln["y"]
        for L in ln["letters"]:
            a, b = L["x"]
            for pts in glyph_polys(L["ch"], a, ya, (b - a) / 3.0, (yb - ya) / 5.0, gz):
                gf.quad3d(kit, cam, pts, [(cam.project(pts[2])[1], gf.hz("#ffe2a0", dsg, 0.2)),
                                          (cam.project(pts[0])[1], gf.hz("#f0a850", dsg, 0.2))],
                          z=dsg - 6.0, emissive=True)
    for ln in sg["lines"]:
        ya, yb = ln["y"]
        u, v, dd = cam.project((0.0, (ya + yb) / 2, gz))
        w = ln["x"][1] - ln["x"][0]
        kit.glow(u, v, dd, cam.px(w * 0.66, dd), gf.hz("#f0a050", dd, 0.3), 0.55, z=dsg - 5.9, sy=0.42)
    u, v, dd = cam.project((0.0, sg["y"][0] + 4.0, gz))
    kit.glow(u, v, dd, cam.px(sg["length"] * 0.9, dd), gf.hz("#d98c45", dd, 0.4), 0.22, z=dsg - 5.8, sy=0.5)
    # uplights along the roof edge under the letters
    for x in np.linspace(sg["x"][0] + 2.0, sg["x"][1] - 2.0, 7):
        gf.uplight(kit, cam, (x, T["y1"] + 0.3, gz + 0.6), 3.5, 0.9, z=dsg - 6.1)
    # the observatory bar: a warm band of windows facing south; the lookout's lamps
    b = M.BAR["rect"]
    d = cam.depth(((b[0] + b[1]) / 2, 570.0, b[3]))
    gf.quad3d(kit, cam, [(b[0] + 1, 569.4, b[3] + 0.05), (b[1] - 1, 569.4, b[3] + 0.05), (b[1] - 1, 574.6, b[3] + 0.05),
                         (b[0] + 1, 574.6, b[3] + 0.05)], (gf.hz("#a26a3c", d, 0.4), gf.hz("#e09a50", d, 0.4)),
              z=d - 0.3, emissive=True)
    lk = M.LOOKOUT["rect"]
    for x in (lk[0] + 0.5, lk[1] - 0.5):
        gf.lantern(kit, cam, (x, 569.4, lk[3] - 0.5), 1.4)
    # palms against the sky along the summit's south edge, in two groups beside the guild hall
    sr = M.SUMMIT_RECT
    zs = M.ZS
    tw = T["rect"][1] + 6.0
    for (xa, xb) in ((sr[0] + 2.0, -tw), (tw, sr[1] - 2.0)):
        a0, a1 = -xb, -xa
        if a1 - a0 > 6:
            hedge(kit, cam, "S", a0, a1, zs, 568.0, h=(1.4, 2.6), seed=int(abs(xa) * 10) % 997)
            palm_row(kit, cam, "S", a0, a1, zs - 3.0, 569.0, seed=int(abs(xa)) + 3, lit=0.35, groups=(2, 3),
                     gap=(6.0, 12.0), step=(4.5, 6.5), hgt=(11.0, 15.0), uplit_p=0.7)


# ---------------------------------------------------------------------------------------------
# lift towers and their bridges; the viaduct and the streamliner
# ---------------------------------------------------------------------------------------------
TOWER_MAT = CONCRETE_DARK.tinted("tower", 0.78)


def tower_solids(sc):
    """both free-standing lift towers as slender dark shafts with a cap; the bridges lit along their length"""
    ids = [t["id"] for t in M.TOWERS]
    sc.faces = [f for f in sc.faces if (f.name or "") not in ids]
    for tw in M.TOWERS:
        rc = tw["rect"]
        sc.box(rc[0], rc[1], M.PLINTH_Y0, tw["top"], rc[2], rc[3], mat=TOWER_MAT, name=tw["id"] + "_2", skip="b")
        sc.box(rc[0] - 1.2, rc[1] + 1.2, tw["top"], tw["top"] + 2.0, rc[2] - 1.2, rc[3] + 1.2, mat=PARAPET,
               name=tw["id"] + "_cap", skip="b")
    for br in M.BRIDGES:
        if br["id"] in ("TOWER_BRIDGE", "HIGH_BRIDGE", "SW_STUB", "E_STUB"):
            bx = br["rect"]
            for x in np.arange(bx[0] + 6.0, bx[1], 14.0):
                sc.wash((x, br["y"] + 1.4, bx[3] - 0.2), 6.0, 0.8)


def towers_life(kit, cam, rs):
    for tw in M.TOWERS:
        rc = tw["rect"]
        xc = (rc[0] + rc[1]) / 2
        zs_ = rc[3] + 0.08
        d = cam.depth((xc, 200.0, zs_))
        # the glazed lift slot down the south face, dark; the lit cab in it, two thirds of the way up
        gf.quad3d(kit, cam, [(xc - 2.6, M.LV[0], zs_), (xc + 2.6, M.LV[0], zs_), (xc + 2.6, tw["top"] - 3.0, zs_),
                             (xc - 2.6, tw["top"] - 3.0, zs_)], gf.hz("#121a1f", d, 0.6), z=d - 0.5)
        yc = M.LV[0] + 0.62 * (tw["top"] - M.LV[0])
        gf.quad3d(kit, cam, [(xc - 2.3, yc, zs_ + 0.02), (xc + 2.3, yc, zs_ + 0.02), (xc + 2.3, yc + 4.6, zs_ + 0.02),
                             (xc - 2.3, yc + 4.6, zs_ + 0.02)], (gf.hz("#ffd890", d, 0.3), gf.hz("#e09a50", d, 0.3)),
                  z=d - 0.52, emissive=True)
        u, v, dd = cam.project((xc, yc + 2.3, zs_))
        kit.glow(u, v, dd, cam.px(9.0, dd), gf.hz("#e59949", dd, 0.4), 0.35, z=d - 0.51)
        # the lantern at its head
        u, v, dd = cam.project((xc, tw["top"] + 4.0, zs_ - 10.0))
        gf.quad3d(kit, cam, [(xc - 3.0, tw["top"] + 2.0, zs_ - 0.5), (xc + 3.0, tw["top"] + 2.0, zs_ - 0.5),
                             (xc + 3.0, tw["top"] + 6.5, zs_ - 0.5), (xc - 3.0, tw["top"] + 6.5, zs_ - 0.5)],
                  (gf.hz("#ffdc96", d, 0.3), gf.hz("#e8a050", d, 0.3)), z=d - 0.53, emissive=True)
        kit.glow(u, v, dd, cam.px(14.0, dd), gf.hz("#eba04c", dd, 0.3), 0.45, z=d - 0.54)
        gf.quad3d(kit, cam, [(xc - 3.6, tw["top"] + 6.5, zs_ - 0.4), (xc + 3.6, tw["top"] + 6.5, zs_ - 0.4),
                             (xc + 3.6, tw["top"] + 7.6, zs_ - 0.4), (xc - 3.6, tw["top"] + 7.6, zs_ - 0.4)],
                  gf.hz("#20282c", d, 0.6), z=d - 0.55)
    for br in M.BRIDGES:
        if br["id"] in ("TOWER_BRIDGE", "HIGH_BRIDGE"):
            bx = br["rect"]
            for xx in np.arange(bx[0] + 4.0, bx[1], 10.0):
                gf.lantern(kit, cam, (xx, br["y"] + 1.6, bx[3] - 0.4), 1.2, spill=False)


def halt_life(kit, cam, rs):
    """the streamliner's tail on the viaduct head in front of hall A (seen end-on from the city: a rounded
    dark silhouette with lit windows), lamps along the viaduct parapets, the platform lamps"""
    H = M.HALT
    z0, z1 = H["train"]["z"]
    y0 = M.DECK_TOP + 0.4
    d = cam.depth((0.0, y0, z1))
    hw = 1.7
    tail = [(-hw, y0, z1), (hw, y0, z1), (hw, y0 + 3.2, z1)] + \
           [(hw * math.cos(math.pi * j / 10), y0 + 3.2 + 1.5 * math.sin(math.pi * j / 10), z1) for j in range(11)] + \
           [(-hw, y0 + 3.2, z1)]
    gf.quad3d(kit, cam, tail, (gf.hz("#5a646b", d, 0.6), gf.hz("#1c252b", d, 0.6)), z=d - 1.0)
    gf.quad3d(kit, cam, [(-1.1, y0 + 2.0, z1 + 0.02), (1.1, y0 + 2.0, z1 + 0.02), (1.1, y0 + 3.3, z1 + 0.02),
                         (-1.1, y0 + 3.3, z1 + 0.02)], (gf.hz("#ffd890", d, 0.3), gf.hz("#e09a50", d, 0.3)), z=d - 1.01,
              emissive=True)
    u, v, dd = cam.project((0.0, y0 + 2.6, z1))
    kit.glow(u, v, dd, cam.px(6.0, dd), gf.hz("#e59949", dd, 0.4), 0.3, z=d - 1.02)
    # the side of the cars seen past the tail: a line of small lit windows (the camera sits a little west)
    xw = -hw - 0.02
    z = z0 + 2.0
    while z < z1 - 2.0:
        gf.quad3d(kit, cam, [(xw, y0 + 1.8, z), (xw, y0 + 1.8, z + 1.6), (xw, y0 + 2.9, z + 1.6), (xw, y0 + 2.9, z)],
                  (gf.hz("#f0b060", d, 0.3), gf.hz("#d08a48", d, 0.3)), z=cam.depth((xw, y0, z)) - 1.0, emissive=True)
        z += 2.6
    zp = H["z_platform"][1]
    zfa = M.HALLS[0]["z_front"]
    for zz in np.arange(zfa + 4.0, zp, 8.0):
        for xx in (-11.0, 11.0):
            gf.lantern(kit, cam, (xx, M.PLAT_Y + 3.0, zz), 1.1)
    # the viaduct: small lamps on both parapets, spaced wide (a railway at night, not a lit ribbon)
    for zz in np.arange(zp + 24.0, cam.pos[2] - 200.0, 42.0):
        for xx in (-5.8, 5.8):
            gf.lantern(kit, cam, (xx, M.DECK_TOP + 1.3, zz), 1.3, spill=False)
    # a streamliner on its way in, half-way along the viaduct: three cars, roof catching the glow, a long
    # line of lit windows on the side the camera sees
    yb = M.DECK_TOP + 0.5
    yt = yb + 4.0
    z_near = cam.pos[2] - 330.0
    for c in range(3):
        za = z_near - 27.0 * (c + 1) + 1.0
        zb = z_near - 27.0 * c
        d = cam.depth((0.0, yb, 0.5 * (za + zb)))
        side = [(-1.6, yb, za), (-1.6, yb, zb), (-1.6, yt, zb), (-1.6, yt, za)]
        gf.quad3d(kit, cam, side, (gf.hz("#3a4448", d, 0.5), gf.hz("#1e262a", d, 0.5)), z=d - 1.0)
        roof_ = [(-1.6, yt, za), (-1.6, yt, zb), (1.6, yt, zb), (1.6, yt, za)]
        gf.quad3d(kit, cam, roof_, gf.hz("#6a6a64", d, 0.5), z=d - 1.01)
        win = [(-1.62, yb + 1.7, za + 1.5), (-1.62, yb + 1.7, zb - 1.5), (-1.62, yb + 2.9, zb - 1.5),
               (-1.62, yb + 2.9, za + 1.5)]
        gf.quad3d(kit, cam, win, (gf.hz("#ffd890", d, 0.3), gf.hz("#e09a50", d, 0.3)), z=d - 1.02, emissive=True)
    u, v, dd = cam.project((-1.6, yb + 2.4, z_near - 40.0))
    kit.glow(u, v, dd, cam.px(30.0, dd), gf.hz("#e59949", dd, 0.4), 0.22, z=dd - 1.03, sy=1.4)
    u, v, dd = cam.project((0.0, yb + 2.0, z_near - 81.0))
    kit.glow(u, v, dd, cam.px(7.0, dd), gf.hz("#ffe0a0", dd, 0.3), 0.45, z=dd - 1.04)


# ---------------------------------------------------------------------------------------------
# build
# ---------------------------------------------------------------------------------------------
def build(kit, cam, stage=9, seed=7):
    rs = np.random.RandomState(seed)
    counts = {"lights": 0, "palms": 0, "windows": 0}
    gf.set_haze(length_m=900.0 / HAZE_W)
    backdrop(kit, cam, seed=13, viaduct=False, scale=0.42, lift=10.0, floor_fog=0.9)
    n0 = len(kit.parts)
    kit.clouds(seed=11, rows=[(20, 26), (66, 14), (104, 12), (146, 10), (188, 8), (228, 6), (268, 4)],
               colors=["#5a2e32", "#713c3f"], density=1.2, slope=-0.1, soft=0.0)
    kit.clouds(seed=23, rows=[(6, 10), (30, 8), (52, 7), (78, 6), (100, 5), (124, 5), (150, 4)],
               colors=["#3f1f25", "#4f272c"], density=1.4, slope=-0.1, soft=0.0)
    for part in kit.parts[n0:]:
        part["z"] += gk3d.BEHIND
    far_city(kit, cam, np.random.RandomState(31))
    side_towers(kit, cam)
    # a deeper canyon haze behind the mountain (in front of the far city): the frame's middle values sit
    # a little lower, and the mountain's lit edges stand out of it
    kit.veil(0.0, ROOF_V, gk3d.BEHIND - 50.0, z=gk3d.BEHIND - 50.0,
             stops=[(0.0, "#2a1a1e", 0.12), (cam.v0 - 190.0, "#2a2a32", 0.08), (cam.v0 - 60.0, "#283944", 0.18), (cam.v0 + 40.0, "#26363f", 0.32),
                    (ROOF_V, "#22323c", 0.4)])
    sc = Scene(kit, cam, split_m=SPLIT_M, haze=HAZE_W, lit_y=-40.0, black_y=-260.0)
    anchors = M.build_massing(sc, "far")
    drop_model_parts(sc)
    soften_bands(sc)
    seen = seen_faces(cam)
    make_clusters(seen)
    frame_solids(sc, cam)
    tower_solids(sc)
    crown_solids(sc)
    cascade_washes(sc)
    ring_washes(sc)
    if stage >= 2:
        flight_solids(sc, seen)
        arcades(sc, cam, seen)
        shops(sc, kit, cam, seen, emit=False)
        east_shops(sc, kit, cam, emit=False)
        flight_washes(sc, anchors, seen)
        street_washes(sc, seen)
    st = sc.flush()
    # the foot: a light teal veil low over the plinth, behind the roof terrace (the foot stays a heavy
    # slate plane under the warm ring, not fog)
    kit.veil(cam.v0 + 300.0, ROOF_V, 300.0, z=300.0,
             stops=[(cam.v0 + 300.0, "#34505e", 0.0), (cam.v0 + 380.0, "#2f4756", 0.10), (ROOF_V, "#203240", 0.3)])
    cascade(kit, cam, rs)
    crown_life(kit, cam, rs)
    halt_life(kit, cam, rs)
    towers_life(kit, cam, rs)
    if stage >= 2:
        # everything fixed on the faces sorts ZB metres nearer than its own depth: a gk3d piece is up to
        # SPLIT_M wide and sorts at one depth, so its far part would cover what hangs on it
        n0 = len(kit.parts)
        pocket_glows(kit, cam, seen)
        street_glow(kit, cam, seen)
        ledges(kit, cam, seen, rs, counts)
        street_edges(kit, cam, seen, rs)
        shelves(kit, cam, seen, rs)
        flight_lamps(kit, cam, anchors, seen)
        band_lamps(kit, cam, seen)
        street_windows(kit, cam, seen, rs)
        shops(sc, kit, cam, seen, emit=True)
        east_shops(sc, kit, cam, emit=True)
        corner_notches(kit, cam, seen)
        flight_corner_lips(kit, cam, seen)
        axis_gardens(kit, cam, rs)
        ring_stalls(kit, cam)
        for p in kit.parts[n0:]:
            p["z"] -= ZB
        ring_life(kit, cam, rs)
    frame_life(kit, cam, rs)
    print("seen faces", seen, counts)
    return sc, st


def probe(cam):
    T = M.TEMPLE
    sg = M.SIGNS[0]
    pts = [("sign top", (0.0, sg["top_y"], sg["z"])), ("temple door", (0.0, 571.5, T["rect"][3])),
           ("ring S edge", (0.0, 80.0, M.PLINTH_TOP[3])),
           ("ring SW", (M.PLINTH_TOP[0], 80.0, M.PLINTH_TOP[3])), ("ring SE", (M.PLINTH_TOP[1], 80.0, M.PLINTH_TOP[3]))]
    for h in M.HALLS:
        pts.append(("hall %s foot" % h["id"], (0.0, h["y0"], h["z_front"])))
        pts.append(("hall %s crest" % h["id"], (0.0, h["gable"]["crest_y"], h["z_front"])))
        pts.append(("hall %s west" % h["id"], (h["x"][0], h["y0"], h["z_front"])))
    for tw in M.TOWERS:
        pts.append((tw["id"] + " top", ((tw["rect"][0] + tw["rect"][1]) / 2, tw["top"], tw["rect"][3])))
    for name, p in pts:
        u, v, d = cam.project(p)
        print("  %-16s u %6.0f v %6.0f d %5.0f" % (name, u, v, d))
    print("  roof parapet v %.0f, roof y %.1f" % (ROOF_V, roof_y(cam)))


def main():
    fast = "--fast" in sys.argv
    stage = int(_arg("--stage", "9"))
    name = _arg("--out", "spiral2_hero_%s%s" % (PRESET, "_fast" if fast else ""))
    t0 = time.time()
    cam, w = make_cam()
    print("preset", M.MODEL["preset"], "base", M.MODEL["footprint"]["base_m"], "world cam", w)
    probe(cam)
    if "--probe" in sys.argv:
        return
    kit = Kit("city", ss=1) if fast else Kit("city")
    sc, st = build(kit, cam, stage)
    path = os.path.join(OUT, name + ".png")
    kit.render(path)
    print(path, "cam local", tuple(round(c, 1) for c in cam.pos), "yaw %.2f" % cam.yaw, "v0", cam.v0, st,
          getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))


# ---------------------------------------------------------------------------------------------
# the sheet: the three far views side by side, each labelled
# ---------------------------------------------------------------------------------------------
PHRASE = {"compact": "about the old footprint, the steepest",
          "mid": "wider and gentler",
          "broad": "the widest, the gentlest slope"}


def sheet():
    import json
    import subprocess
    from PIL import Image, ImageDraw, ImageFont
    rows = []
    for p in ("compact", "mid", "broad"):
        code = ("import os,sys,json; os.environ['SPIRAL2_PRESET']='%s'; "
                "sys.path.insert(0,'C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts'); "
                "import spiral2_model as M; fp=M.MODEL['footprint']; "
                "print(json.dumps({'base':fp['base_m'],'slope':fp['slope_deg'],'ledge':M.LEDGE,'street':M.D,"
                "'halls':[h['x'][1]-h['x'][0] for h in M.HALLS]}))" % p)
        info = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True)
        rows.append((p, json.loads(info.stdout.strip().splitlines()[-1])))
    W, H = 1672, 941
    sw = 836
    sh = int(H * sw / W)
    bar = 64
    img = Image.new("RGB", (sw * 3 + 8 * 2, 44 + sh + bar), (12, 16, 20))
    d = ImageDraw.Draw(img)
    try:
        f1 = ImageFont.truetype("arialbd.ttf", 21)
        f2 = ImageFont.truetype("arial.ttf", 16)
        f0 = ImageFont.truetype("arial.ttf", 18)
    except OSError:
        f1 = f2 = f0 = ImageFont.load_default()
    d.text((12, 12), "THE GARDENS, C reworked with B's fine steps: the far view in three widths, frontal like B's, all "
                     "from the same city roof and lens (world x %.0f, d %.0f, eye %.0f, yaw %.1f, f %.0f)" %
           (WORLD_CAM[0], WORLD_CAM[2], WORLD_CAM[1], WORLD_CAM[3], WORLD_CAM[5]), fill=(225, 205, 165), font=f0)
    for i, (p, q) in enumerate(rows):
        im = Image.open(os.path.join(OUT, "spiral2_hero_%s.png" % p)).convert("RGB").resize((sw, sh), Image.LANCZOS)
        x = i * (sw + 8)
        img.paste(im, (x, 44))
        y = 44 + sh + 8
        d.text((x + 10, y), "%s  base %.0f x %.0f m" % (p.upper(), q["base"][0], q["base"][1]), fill=(240, 190, 110),
               font=f1)
        d.text((x + 10, y + 28), "%s; glass fronts %s m wide" %
               (PHRASE[p], ", ".join("%.0f" % w for w in q["halls"])), fill=(200, 210, 212), font=f2)
    path = os.path.join(OUT, "spiral2_hero_sheet.png")
    img.save(path)
    print(path)


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        sheet()
    else:
        main()
