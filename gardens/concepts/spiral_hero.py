#!/usr/bin/env python3
"""spiral_hero.py -- THE GARDENS, concept C "THE SPIRAL": the hero (far view, the postcard).

    python gardens/concepts/spiral_hero.py            full quality -> screenshots/gardens/_work/spiral_hero.png
    python gardens/concepts/spiral_hero.py --fast     ss=1 preview  -> spiral_hero_fast.png
    add --stage N to stop after layer N (1 big forms, 2 + gardens/shops/people), --out NAME to rename

The world is spiral_model.py's (build_massing "far"); this script paints on top of it: the Glass
Cascade as real palm houses (the massing's flat hall glow is taken out), the planted shelf edges,
the corner flight blocks as lit diagonals, shops, loggia windows, ledges with vines, the temple
precinct with the sign THE GARDENS, the lift tower, the halt and its train, a dark roof terrace
and a near-black tower slab as the foreground.
"""
import math
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

import numpy as np                                    # noqa: E402
from layerkit import Kit, mix                         # noqa: E402
from cam import Cam                                   # noqa: E402
from gk3d import (Scene, backdrop, CONCRETE, CONCRETE_DARK, FASCIA, PARAPET, NEAR)   # noqa: E402
import gkflora as gf                                  # noqa: E402
import spiral_model as M                              # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
H_FRAME = 941.0

# ---------------------------------------------------------------------------------------------
# camera: SSW of the plinth, eye at L5, yaw only
# ---------------------------------------------------------------------------------------------
BEARING, RANGE, EYE = 17.0, 700.0, 480.0
POS = (-RANGE * math.sin(math.radians(BEARING)), EYE, RANGE * math.cos(math.radians(BEARING)))
YAW = 15.0
HAZE_W = 0.5            # weight of the city fog on the solids (gkflora's curve is matched to it)
TEMPLE_V = 82.0          # where the temple's roof line sits on screen (the red sky above it)


def make_cam():
    global BEARING, RANGE, EYE, YAW, TEMPLE_V, POS
    if "--cam" in sys.argv:
        BEARING, RANGE, EYE, YAW, TEMPLE_V = [float(x) for x in sys.argv[sys.argv.index("--cam") + 1].split(",")]
        POS = (-RANGE * math.sin(math.radians(BEARING)), EYE, RANGE * math.cos(math.radians(BEARING)))
    c = Cam(POS, yaw_deg=YAW, f=1000.0, u0=836.0, v0=470.0)
    d = c.depth((0.0, 610.0, 50.0))        # the temple's front roof edge (moved south, see temple())
    v0 = TEMPLE_V + 1000.0 * (610.0 - EYE) / d
    return Cam(POS, yaw_deg=YAW, f=1000.0, u0=836.0, v0=round(v0, 1))


def fr(cam, s, t, y):
    """a world point in the camera's own frame: s metres to the right, t metres ahead, height y"""
    R, F = cam.right, cam.fwd
    return (cam.pos[0] + R[0] * s + F[0] * t, y, cam.pos[2] + R[2] * s + F[2] * t)


# ---------------------------------------------------------------------------------------------
# helpers on the model
# ---------------------------------------------------------------------------------------------
def P3(f, a, r, y):
    x, z = M.to_xz(f, a, r)
    return (x, y, z)


def seen_faces(cam):
    """the street faces whose outward normal looks at the camera"""
    out = []
    for f in M.FACES:
        n = M.NORMAL[f]
        if cam.faces((n[0] * 100.0, 300.0, n[1] * 100.0), (n[0], 0.0, n[1])):
            out.append(f)
    return out


# ---------------------------------------------------------------------------------------------
# the foreground: a dark roof terrace and a near-black tower slab on the left
# ---------------------------------------------------------------------------------------------
ROOF_T = 40.0            # the parapet line, metres ahead of the eye
ROOF_V = 846.0           # the parapet's top edge on screen (the foreground is the bottom 10 %)


def roof_y(cam):
    """the roof floor: its parapet top (1.1 m higher) lands on ROOF_V"""
    return cam.pos[1] - (ROOF_V - cam.v0) * ROOF_T / cam.f - 1.1


def foreground_solids(sc, cam):
    y_roof = roof_y(cam)
    dark = NEAR.tinted("roof", 0.6)
    sc.prism([fr(cam, -80, 18, y_roof - 40), fr(cam, 80, 18, y_roof - 40), fr(cam, 80, ROOF_T - 0.4, y_roof - 40),
              fr(cam, -80, ROOF_T - 0.4, y_roof - 40)], 40.0, mat=dark, name="fg_roof")
    sc.prism([fr(cam, -80, ROOF_T - 0.4, y_roof), fr(cam, 80, ROOF_T - 0.4, y_roof), fr(cam, 80, ROOF_T, y_roof),
              fr(cam, -80, ROOF_T, y_roof)], 1.1, mat=dark, name="fg_parapet")
    # the near-black tower: a thin slab square to the view, its edge at about u 140
    sc.prism([fr(cam, -60, 30.0, 0.0), fr(cam, -21.0, 30.0, 0.0), fr(cam, -21.0, 32.6, 0.0),
              fr(cam, -60, 32.6, 0.0)], cam.pos[1] + 420.0, mat=NEAR, name="fg_tower")
    sc.wash(fr(cam, 3.6, ROOF_T - 0.5, y_roof + 1.4), 2.0, 0.8)       # the parapet lamp's light
    for yl in (cam.pos[1] + 2.4, cam.pos[1] + 12.6):
        sc.prism([fr(cam, -26.0, 29.2, yl - 0.6), fr(cam, -21.0, 29.2, yl - 0.6), fr(cam, -21.0, 30.0, yl - 0.6),
                  fr(cam, -26.0, 30.0, yl - 0.6)], 0.6, mat=NEAR, name="fg_ledge")


MID = (150.0, 104.0, 150.0, 44.0)     # the mid-ground block: t (m ahead), s0, s1 (m right), top (m under the eye)


def midground_solids(sc, cam):
    """a dark neighbouring block in the canyon, bottom right: one more depth layer between the roof
    and the haze, its roof garden silhouetted against the canyon"""
    t, s0, s1, drop = MID
    top = cam.pos[1] - drop
    mat = NEAR.tinted("mid", 1.05)
    sc.prism([fr(cam, s0, t, top - 300.0), fr(cam, s1, t, top - 300.0), fr(cam, s1, t + 12.0, top - 300.0),
              fr(cam, s0, t + 12.0, top - 300.0)], 300.0, mat=mat, name="mid_block")
    sc.prism([fr(cam, s0, t, top), fr(cam, s1, t, top), fr(cam, s1, t + 0.6, top), fr(cam, s0, t + 0.6, top)], 1.2,
             mat=mat, name="mid_parapet")


def midground_life(kit, cam, rs):
    t, s0, s1, drop = MID
    top = cam.pos[1] - drop
    R = (cam.right[0], 0.0, cam.right[2])
    for i, (s, dy) in enumerate(((s0 + 6.0, 16.0), (s0 + 8.4, 16.0), (s0 + 24.0, 30.0), (s0 + 26.4, 30.0))):
        gf.window(kit, cam, fr(cam, s, t - 0.03, top - dy), R, w_m=1.6, h_m=4.2, lit=i != 2, seed=1700 + i)
    for s in np.arange(s0 + 3.0, s1, 3.2):          # the block's deco piers
        gf.stroke3d(kit, cam, [fr(cam, s, t - 0.02, top - 2.0), fr(cam, s, t - 0.02, top - 200.0)], 0.35, "#1b2930",
                    z=t - 0.01, min_px=1.5)
    face_out = (-cam.fwd[0], -cam.fwd[2])
    gf.garden_bed(kit, cam, fr(cam, s0 + 2.0, t + 0.9, top), fr(cam, s0 + 20.0, t + 0.9, top), depth_m=1.6,
                  seed=1720, palms=3, lit=0.6, palm_h=(7.0, 10.0), vines=True, facing=face_out, vine_drop=(2.0, 7.0))


def foreground_life(kit, cam, rs):
    y_roof = roof_y(cam)
    R = (cam.right[0], 0.0, cam.right[2])
    # the near tower's deco piers: shallow vertical fins catching a little light, the roof's paving
    # joints running toward the parapet (both break the flat dark planes)
    for s in np.arange(-31.0, -21.0, 1.7):
        gf.stroke3d(kit, cam, [fr(cam, s, 29.97, cam.pos[1] - 60.0), fr(cam, s, 29.97, cam.pos[1] + 60.0)], 0.12,
                    "#1d2a31", z=29.99, min_px=1.5)
    for s in np.arange(-24.0, 40.0, 2.4):
        gf.stroke3d(kit, cam, [fr(cam, s, 18.5, y_roof + 0.01), fr(cam, s, ROOF_T - 0.5, y_roof + 0.01)], 0.05,
                    "#141e24", z=39.55, min_px=1.2)
    # tall lit windows on the near tower (pairs, one dark)
    for i, (y, s) in enumerate(((cam.pos[1] - 7.5, -23.9), (cam.pos[1] - 7.5, -22.7), (cam.pos[1] + 4.0, -23.9),
                                (cam.pos[1] + 4.0, -22.7), (cam.pos[1] + 14.3, -23.9), (cam.pos[1] + 14.3, -22.7))):
        gf.window(kit, cam, fr(cam, s, 29.98, y), R, w_m=0.9, h_m=3.6, lit=(i != 3), seed=40 + i, glow=False)
    for i, yl in enumerate((cam.pos[1] + 2.4, cam.pos[1] + 12.6)):
        gf.vines(kit, cam, fr(cam, -25.5, 29.15, yl), fr(cam, -21.2, 29.15, yl), drop_m=(0.6, 2.6), seed=60 + i,
                 density=1.6, lit=0.3)
        for j, s in enumerate((-25.0, -23.6, -22.0)):
            gf.fern(kit, cam, fr(cam, s, 29.5, yl), 0.55, lit=0.3, seed=80 + 10 * i + j)
    # planters with palms and ferns at the parapet (right), small uplights; a lamp; two figures
    face_out = (-cam.fwd[0], -cam.fwd[2])
    for i, (s0, s1) in enumerate(((7.0, 12.5), (17.5, 24.0))):
        gf.garden_bed(kit, cam, fr(cam, s0, ROOF_T - 1.6, y_roof), fr(cam, s1, ROOF_T - 1.6, y_roof), depth_m=1.3,
                      seed=1500 + i, palms=1, lit=0.45, palm_h=(4.2, 5.4), vines=False, facing=face_out, flowers_n=1)
    gf.garden_bed(kit, cam, fr(cam, -19.5, ROOF_T - 1.6, y_roof), fr(cam, -14.0, ROOF_T - 1.6, y_roof), depth_m=1.3,
                  seed=1510, palms=0, lit=0.4, vines=False, facing=face_out)
    # two figures at the rail, dark against the lamp's warm wash on the parapet and the floor
    for s, fl in ((2.9, 0), (4.9, 1)):
        gf.person(kit, cam, fr(cam, s, ROOF_T - 2.2, y_roof), "bridge", flip=bool(fl))
    gf.lantern(kit, cam, fr(cam, 3.9, ROOF_T - 0.2, y_roof + 1.7), 0.45)
    gf.lantern(kit, cam, fr(cam, -9.0, ROOF_T - 0.2, y_roof + 1.7), 0.45)


# ---------------------------------------------------------------------------------------------
# the Glass Cascade: three palm houses (N-S barrel vaults, glazed gables to the city)
# ---------------------------------------------------------------------------------------------
def cascade(kit, cam, rs):
    """Each hall painted here (the kit's glasshouse paints one flat glow per house): the gable glass
    with a vertical warm gradient (dim at the plant-filled foot, hot in the core, softer under the
    crest), the barrel vault's visible facets as darker warm glass with ribs every 6 m, palms as
    silhouettes against the glow, the gallery line, mullions and a radial fan. Order: the glow sorts
    just behind the gable plane, everything inside sorts in front of it (seen through the glass),
    the bars in front of that. Glass haze k 0.4: the three halls read as one warm stepped form."""
    for i, h in enumerate(M.HALLS):
        x0, x1 = h["x"]
        xc, R = (x0 + x1) / 2.0, (x1 - x0) / 2.0
        zb, zf = h["front_rect"][2], h["front_rect"][3]
        zg = zf - 0.3
        y0, y1 = h["y0"], h["y1"]
        ys = h["vault"]["spring_y"]
        yc = ys + R
        d = cam.depth((xc, (y0 + ys) / 2, zg))
        K = 0.4

        def V(y):
            return cam.project((xc, y, zg))[1]
        stops = [(V(yc), gf.hz("#a57844", d, K)), (V(ys + 0.2 * R), gf.hz("#c98a48", d, K)),
                 (V(y0 + 0.62 * (ys - y0)), gf.hz("#e59949", d, K)), (V(y0 + 0.3 * (ys - y0)), gf.hz("#d18d47", d, K)),
                 (V(y0), gf.hz("#825c37", d, K))]
        NT = 18
        arc = [(xc + R * math.cos(math.pi * j / NT), ys + R * math.sin(math.pi * j / NT)) for j in range(NT + 1)]
        zglow = d + 0.05
        # the vault: facets seen from the camera (west side and top), darker warm glass
        dv = cam.depth((xc, ys, (zb + zg) / 2))
        for j in range(NT):
            (xa, ya), (xb, yb) = arc[j], arc[j + 1]
            tm = math.pi * (j + 0.5) / NT
            nrm = (math.cos(tm), math.sin(tm), 0.0)
            if not cam.faces(((xa + xb) / 2, (ya + yb) / 2, (zb + zg) / 2), nrm):
                continue
            up = math.sin(tm)
            c_hi = mix("#8a6038", "#b9844a", up)
            c_lo = mix("#6a4a30", "#9a6c40", up)
            gf.quad3d(kit, cam, [(xa, ya, zg), (xb, yb, zg), (xb, yb, zb), (xa, ya, zb)],
                      (gf.hz(c_hi, dv, K), gf.hz(c_lo, dv, K)), z=zglow + 0.01, emissive=True)
        # the gable glass
        gable = [(x0, y0, zg), (x1, y0, zg)] + [(x, y, zg) for (x, y) in arc]
        gf.quad3d(kit, cam, gable, stops, z=zglow, emissive=True)
        u, v, dd = cam.project((xc, y0 + 0.4 * (ys - y0), zg))
        kit.glow(u, v, dd, cam.px(R * 1.25, dd), gf.hz("#e59949", dd, 0.5), 0.22, z=zglow - 0.001, sy=1.1)
        zin = d - 0.01            # everything inside: drawn over the glow
        # an inner planted terrace at mid height (the palm well's landing), a dark slab with palms on it
        ym = y0 + 0.5 * (ys - y0)
        gf.stroke3d(kit, cam, [(x0 + 2, ym, zg), (xc + 4, ym, zg)], 1.6, gf.hz("#2a2019", d, K), z=zin - 0.001)
        for j in range(3):
            x = x0 + 5 + (xc - x0) * (j + rs.uniform(0.2, 0.8)) / 3
            gf.palm(kit, cam, (x, ym + 0.8, zf - 6.0), rs.uniform(12.0, 18.0), kind="fan" if j % 2 else "feather",
                    lit=0.12, seed=360 + 7 * i + j, lean=rs.uniform(-0.8, 0.8), z=zin - 0.0015)
        # the upper gallery under the vault, level with the next street; a few figures on it
        gx0, gx1 = M.GALLERY_X
        gf.stroke3d(kit, cam, [(gx0, y1 - 0.8, zg), (gx1, y1 - 0.8, zg)], 1.8, gf.hz("#2a2019", d, K), z=zin - 0.001)
        gf.stroke3d(kit, cam, [(gx0, y1 + 0.7, zg), (gx1, y1 + 0.7, zg)], 0.5, gf.hz("#2a2019", d, K), z=zin - 0.001)
        # palms: 5 tall silhouettes 20-30 m, a dark fern and bush bank at the foot
        xs = sorted(rs.uniform(x0 + 5, x1 - 5, 6))
        for j, x in enumerate(xs):
            hgt = rs.uniform(24.0, 38.0) * (0.8 if i == 2 else 1.0)
            gf.palm(kit, cam, (x, y0 + 1.0, zf - rs.uniform(4.0, 14.0)), hgt,
                    kind="fan" if j % 3 == 1 else "feather", lit=rs.uniform(0.08, 0.22), seed=300 + 13 * i + j,
                    lean=rs.uniform(-1.2, 1.2), z=zin - 0.002 - 0.0001 * j)
        for j in range(8):
            x = x0 + 2 + (x1 - x0 - 4) * (j + rs.uniform(0.1, 0.9)) / 8
            gf.bush(kit, cam, (x, y0 + 0.6, zf - 2.0), rs.uniform(5.0, 8.0), rs.uniform(3.5, 7.0), lit=0.12,
                    seed=400 + 17 * i + j, z=zin - 0.003)
        # bars: the arch rim, mullions every 6 m, transoms every 12 m, a radial fan in the lunette
        bar = gf.hz("#20191a", d, 0.6)
        zb_ = d - 0.03
        gf.stroke3d(kit, cam, [(x, y, zg + 0.05) for (x, y) in arc], 0.9, bar, z=zb_)
        gf.stroke3d(kit, cam, [(x0, y0, zg + 0.05), (x0, ys, zg + 0.05)], 0.9, bar, z=zb_)
        gf.stroke3d(kit, cam, [(x1, y0, zg + 0.05), (x1, ys, zg + 0.05)], 0.9, bar, z=zb_)
        gf.stroke3d(kit, cam, [(x0, ys, zg + 0.05), (x1, ys, zg + 0.05)], 0.7, bar, z=zb_)
        nm = int((x1 - x0) / 6.0)
        for j in range(1, nm):
            x = x0 + (x1 - x0) * j / nm
            gf.stroke3d(kit, cam, [(x, y0, zg + 0.05), (x, ys, zg + 0.05)], 0.25, bar, z=zb_, min_px=1.0)
        yy = y0 + 12.0
        while yy < ys - 3.0:
            gf.stroke3d(kit, cam, [(x0, yy, zg + 0.05), (x1, yy, zg + 0.05)], 0.25, bar, z=zb_, min_px=1.0)
            yy += 12.0
        for j in range(1, 10):
            th = math.pi * j / 10
            gf.stroke3d(kit, cam, [(xc, ys, zg + 0.05), (xc + R * math.cos(th), ys + R * math.sin(th), zg + 0.05)],
                        0.25, bar, z=zb_, min_px=1.0)
        gf.stroke3d(kit, cam, [(xc + 0.45 * R * math.cos(math.pi * j / 12), ys + 0.45 * R * math.sin(math.pi * j / 12),
                                zg + 0.05) for j in range(13)], 0.3, bar, z=zb_, min_px=1.0)
        # vault ribs every 6 m along its length, purlins along it
        zz = zb
        while zz <= zg + 0.01:
            pts = [(xc + R * math.cos(math.pi * j / NT), ys + R * math.sin(math.pi * j / NT), zz) for j in range(NT + 1)
                   if cam.faces((xc + R * math.cos(math.pi * j / NT), ys + R * math.sin(math.pi * j / NT), zz),
                                (math.cos(math.pi * j / NT), math.sin(math.pi * j / NT), 0.0))]
            if len(pts) >= 2:
                gf.stroke3d(kit, cam, pts, 0.45, bar, z=zglow - 0.002, min_px=1.0)
            zz += 6.0
        for j in range(1, NT, 3):
            th = math.pi * j / NT
            p = (xc + R * math.cos(th), ys + R * math.sin(th))
            if cam.faces((p[0], p[1], (zb + zg) / 2), (math.cos(th), math.sin(th), 0.0)):
                gf.stroke3d(kit, cam, [(p[0], p[1], zb), (p[0], p[1], zg)], 0.3, bar, z=zglow - 0.002, min_px=1.0)


# ---------------------------------------------------------------------------------------------
# far-scale planting helpers (built from quad3d / stroke3d: the kit's vines are too fine for 500 m)
# ---------------------------------------------------------------------------------------------
def nrm3(f):
    n = M.NORMAL[f]
    return (n[0], 0.0, n[1])


def walk3(f):
    w = M.WALK[f]
    return (w[0], 0.0, w[1])


def fringe(kit, cam, f, a0, a1, r, y0, y1=None, drop=(3.0, 10.0), seed=0, lit=0.0, chunk=(3.0, 7.0), gap_p=0.16):
    """the hanging-garden curtain over an edge of face f (a0..a1 at radius r, height y0 -> y1):
    ragged dark-green chunks with a few longer tongues, olive only where `lit` says so"""
    rs = np.random.RandomState(seed % (2 ** 31))
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = hi - lo
    a = lo + rs.uniform(0, 1.5)
    while a < hi - 1.0:
        cw = min(hi - a, rs.uniform(*chunk))
        if rs.rand() < gap_p:                      # a gap: bare lip between curtains
            a += cw * 0.6
            continue

        def yat(aa):
            return y0 + (y1 - y0) * (aa - lo) / max(L, 1e-6)
        n = 6
        top, bot = [], []
        dmax = rs.uniform(*drop)
        for i in range(n + 1):
            aa = a + cw * i / n
            top.append(P3(f, aa, r + 0.5, yat(aa) + 0.5 + rs.uniform(0, 0.5)))
        for i in range(n, -1, -1):
            aa = a + cw * i / n
            env = 0.35 + 0.65 * math.sin(math.pi * (i / n) * 0.9 + 0.15)
            dd = dmax * env * rs.uniform(0.55, 1.0)
            bot.append(P3(f, aa, r + 0.5, yat(aa) - dd))
        dep = cam.depth(P3(f, a + cw / 2, r, yat(a + cw / 2)))
        b = rs.uniform(0.1, 0.28) + lit * rs.uniform(0.3, 0.6)
        col = gf.hz(gf.leaf_ramp(b), dep)
        gf.quad3d(kit, cam, top + bot, col, z=dep - 0.6)
        # two or three tongues running further down
        for k in range(rs.randint(1, 4)):
            aa = a + cw * rs.uniform(0.15, 0.85)
            yy = yat(aa) - dmax * rs.uniform(0.5, 0.8)
            ln = dmax * rs.uniform(0.3, 0.7)
            gf.stroke3d(kit, cam, [P3(f, aa, r + 0.55, yy), P3(f, aa + rs.uniform(-0.4, 0.4), r + 0.55, yy - ln)],
                        rs.uniform(0.6, 1.1), gf.hz(gf.leaf_ramp(b * rs.uniform(0.8, 1.2)), dep), z=dep - 0.61)
        a += cw + rs.uniform(0.0, 1.2)


def lip(kit, cam, f, a0, a1, r, y0, y1=None, drop=(0.8, 2.6), seed=0, lit=0.0):
    """the continuous green fringe right under a planted edge: one ragged band, no gaps"""
    rs = np.random.RandomState((seed + 5) % (2 ** 31))
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = max(hi - lo, 1e-6)
    a = lo
    while a < hi - 0.5:
        cw = min(hi - a, 14.0)
        n = max(3, int(cw / 1.2))
        top, bot = [], []
        for i in range(n + 1):
            aa = a + cw * i / n
            yy = y0 + (y1 - y0) * (aa - lo) / L
            top.append(P3(f, aa, r + 0.5, yy + 0.4))
        for i in range(n, -1, -1):
            aa = a + cw * i / n
            yy = y0 + (y1 - y0) * (aa - lo) / L
            bot.append(P3(f, aa, r + 0.5, yy - rs.uniform(*drop)))
        dep = cam.depth(P3(f, a + cw / 2, r, y0))
        gf.quad3d(kit, cam, top + bot, gf.hz(gf.leaf_ramp(rs.uniform(0.12, 0.2) + lit * 0.3), dep), z=dep - 0.6)
        a += cw


def curtains(kit, cam, f, a0, a1, r, y0, y1=None, drop=(6.0, 18.0), seed=0, lit=0.45, width=(16.0, 38.0),
             gap=(22.0, 55.0), lit_from=None):
    """a few long, heavy vine curtains hanging from a planted edge, calm concrete between them:
    one dark-green mass per curtain with a tongued hem, olive streaks where light reaches"""
    rs = np.random.RandomState((seed + 11) % (2 ** 31))
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = max(hi - lo, 1e-6)
    a = lo + rs.uniform(2.0, gap[0])
    while a < hi - 8.0:
        cw = min(hi - a, rs.uniform(*width))
        if cw < 8.0:
            break
        dmax = rs.uniform(*drop)
        n = max(6, int(cw / 1.1))
        top, bot = [], []
        prev = 0.5
        for i in range(n + 1):
            aa = a + cw * i / n
            yy = y0 + (y1 - y0) * (aa - lo) / L
            top.append(P3(f, aa, r + 0.6, yy + 0.4))
        hem = []
        for i in range(n + 1):
            t = i / n
            env = math.sin(math.pi * (0.06 + 0.88 * t)) ** 0.6
            k = 0.45 * prev + 0.55 * rs.uniform(0.35, 1.0)
            if rs.rand() < 0.18:
                k = rs.uniform(0.85, 1.15)          # a tongue
            prev = k
            hem.append(dmax * env * k)
        for i in range(n, -1, -1):
            aa = a + cw * i / n
            yy = y0 + (y1 - y0) * (aa - lo) / L
            bot.append(P3(f, aa, r + 0.6, yy - max(1.0, hem[i])))
        dep = cam.depth(P3(f, a + cw / 2, r, y0))
        b = rs.uniform(0.2, 0.3)
        gf.quad3d(kit, cam, top + bot, [(cam.project(top[0])[1], gf.hz(gf.leaf_ramp(b + 0.1), dep)),
                                        (cam.project(top[0])[1] + cam.px(dmax, dep), gf.hz(gf.leaf_ramp(b * 0.7), dep))],
                  z=dep - 0.62)
        # olive streaks (strands catching light), more near the top
        for k in range(int(cw / 0.9)):
            aa = a + cw * (k + rs.uniform(0.1, 0.9)) / int(cw / 0.9)
            yy = y0 + (y1 - y0) * (aa - lo) / L
            ln = dmax * rs.uniform(0.3, 1.05) * (0.4 + 0.6 * math.sin(math.pi * (aa - a) / cw))
            dark = rs.rand() < 0.5
            col = gf.leaf_ramp(b * 0.55) if dark else gf.leaf_ramp(b + lit * rs.uniform(0.2, 0.6))
            gf.stroke3d(kit, cam, [P3(f, aa, r + 0.65, yy - 0.5), P3(f, aa + rs.uniform(-0.3, 0.3), r + 0.65, yy - ln)],
                        rs.uniform(0.5, 0.8), gf.hz(col, dep), z=dep - 0.63 - 0.0001 * k, min_px=1.0)
        a += cw + rs.uniform(*gap)


def hedge(kit, cam, f, a0, a1, r, y0, y1=None, h=(1.6, 3.2), seed=0, lit=0.0):
    """the planter edge seen from in front: a bumpy dark-green band standing on the edge"""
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
        top = []
        for i in range(n + 1):
            aa = a + cw * i / n
            top.append(P3(f, aa, r - 0.6, yat(aa) + rs.uniform(*h)))
        base = [P3(f, a + cw, r - 0.6, yat(a + cw) - 0.2), P3(f, a, r - 0.6, yat(a) - 0.2)]
        dep = cam.depth(P3(f, a + cw / 2, r, yat(a + cw / 2)))
        col = gf.hz(gf.leaf_ramp(rs.uniform(0.3, 0.46) + lit * 0.4), dep, 0.8)
        gf.quad3d(kit, cam, top + base, col, z=dep - 0.5)
        a += cw


def bed_top(kit, cam, f, a0, a1, r0, r1, y, seed=0):
    """the planted top of the edge planter, seen from above: a dark-green strip"""
    if cam.pos[1] <= y + 0.5:
        return
    rs = np.random.RandomState((seed + 3) % (2 ** 31))
    lo, hi = min(a0, a1), max(a0, a1)
    a = lo
    while a < hi - 0.5:
        cw = min(hi - a, 20.0)
        pts = [P3(f, a, r0, y), P3(f, a + cw, r0, y), P3(f, a + cw, r1, y), P3(f, a, r1, y)]
        dep = cam.depth(P3(f, a + cw / 2, r1, y))
        gf.quad3d(kit, cam, pts, gf.hz(gf.leaf_ramp(rs.uniform(0.3, 0.46)), dep, 0.8), z=dep - 0.2)
        a += cw


def palm_row(kit, cam, f, a0, a1, r, y0, y1=None, seed=0, groups=(2, 4), gap=(18.0, 40.0), step=(6.0, 10.0),
             hgt=(8.0, 13.0), lit=0.3, uplit_p=0.35, kinds=("feather", "feather", "fan")):
    """palms in groups along an edge, dark rests between the groups (never an even sprinkle)"""
    rs = np.random.RandomState((seed + 191) % (2 ** 31))
    y1 = y0 if y1 is None else y1
    lo, hi = min(a0, a1), max(a0, a1)
    L = hi - lo
    a = lo + rs.uniform(2.0, 10.0)
    out = []
    while a < hi - 2.0:
        ng = rs.randint(groups[0], groups[1] + 1)
        up = rs.rand() < uplit_p
        for i in range(ng):
            if a > hi - 2.0:
                break
            y = y0 + (y1 - y0) * (a - lo) / max(L, 1e-6)
            p = P3(f, a, r, y)
            kind = kinds[rs.randint(len(kinds))]
            gf.palm(kit, cam, p, rs.uniform(*hgt), kind=kind, lit=(lit + 0.4 if up else lit) * rs.uniform(0.8, 1.1),
                    seed=seed * 31 + len(out), lean=rs.uniform(-0.8, 0.8))
            if up:
                gf.uplight(kit, cam, P3(f, a, r + 0.8, y + 0.2), reach_m=5.0, strength=0.9, core=False)
            out.append(p)
            a += rs.uniform(*step)
        a += rs.uniform(*gap)
    return out


# ---------------------------------------------------------------------------------------------
# the spiral street: edges, flights, shops, homes, ledges
# ---------------------------------------------------------------------------------------------
def hall_gap(s):
    """a-interval on an S strip taken by a cascade hall (no planter edge there)"""
    if s["face"] == "S" and s["k"] in (4, 8, 12):
        return (-M.HALL_X[1] - 2.0, -M.HALL_X[0] + 2.0)
    return None


def street_edges(kit, cam, seen, rs):
    """every shelf edge: a continuous planted lip (hedge on top, a short green fringe under it), palms
    in groups of 2-3 along it (uplit groups warm, the rest dark), and a few long vine curtains"""
    for s in M.STRIPS:
        k, f = s["k"], s["face"]
        if k == 0 and "S" not in seen:
            continue
        r1 = s["r"][1]
        y = s["y"]
        a_lv, a_end = s["a_level"], s["a"][1]
        segs = [(a_lv, a_end)]
        g = hall_gap(s)
        if g:
            segs = M._free(a_lv, a_end, [g])
        front = f in seen
        for j, (p0, p1) in enumerate(segs):
            sd = 1000 * k + 37 * j
            if front:
                lip(kit, cam, f, p0, p1, r1, y, drop=(1.0, 3.0), seed=sd)
                curtains(kit, cam, f, p0, p1, r1, y, drop=(10.0, 24.0) if k < 16 else (7.0, 15.0), seed=sd, lit=0.55)
                hedge(kit, cam, f, p0, p1, r1, y, h=(2.0, 3.6), seed=sd)
                bed_top(kit, cam, f, p0, p1, r1 - M.EDGE_PLANTER + 0.4, r1 - 0.2, y + 1.2, seed=sd)
                palm_row(kit, cam, f, p0, p1, r1 - 2.5, y + 1.0, seed=sd, lit=0.28, groups=(2, 3), gap=(10.0, 28.0),
                         step=(6.0, 9.0), hgt=(14.0, 22.0), uplit_p=0.5)
            else:
                # the far faces: only palms, which break the silhouette against the sky
                palm_row(kit, cam, f, p0, p1, r1 - 2.5, y + 1.0, seed=sd, lit=0.1, groups=(2, 4), gap=(14.0, 34.0),
                         step=(5.0, 8.0), hgt=(14.0, 20.0), uplit_p=0.0)
        # the stepped planter beside the corner flight (sloped), on the faces we see
        st = s["stair"]
        if st is not None and front:
            a0, a1 = s["a"][0], s["a_level"]
            y0 = y - st["rise"]
            lip(kit, cam, f, a0, a1, r1, y0 + 1.2, y + 1.2, drop=(1.0, 2.6), seed=5000 + k)
            hedge(kit, cam, f, a0, a1, r1, y0 + 1.2, y + 1.2, h=(1.4, 2.6), seed=5000 + k)
            palm_row(kit, cam, f, a0, a1, r1 - 3.0, y0 + 1.2, y + 1.2, seed=5000 + k, lit=0.45, groups=(1, 2),
                     gap=(14.0, 22.0), hgt=(8.0, 12.0), uplit_p=0.6)


def arcades(sc, cam, seen):
    """the shop arcade at the foot of every riser along the street: a dark recessed band 7 m high
    with slim piers (Scene quads on the riser, so washes light them); the lit shops sit in it.
    One continuous line per street face: the street's own mark on the mountain."""
    for s in M.STRIPS[:20]:
        f = s["face"]
        if f not in seen or s["lap"] >= 5:
            continue
        y = s["y"]
        r = s["r"][0] + 0.03
        n = nrm3(f)
        ex = []
        g = hall_gap(s)
        if g:
            ex.append(g)
        for (p0, p1) in M._free(s["a_level"] + 2.0, s["a"][1] - M.SHELF + 2.0, ex):
            pts = [P3(f, p0, r, y), P3(f, p1, r, y), P3(f, p1, r, y + M.SHOP_H), P3(f, p0, r, y + M.SHOP_H)]
            sc.quad(M._oriented(pts, n), ("#20272b", "#161b1e"), kind="wall", name="arcade", two_sided=False,
                    receive=True)
            a = p0 + 3.0
            while a < p1 - 1.0:
                q = [P3(f, a - 0.55, r + 0.05, y), P3(f, a + 0.55, r + 0.05, y), P3(f, a + 0.55, r + 0.05, y + M.SHOP_H),
                     P3(f, a - 0.55, r + 0.05, y + M.SHOP_H)]
                sc.quad(M._oriented(q, n), "#3a4246", kind="wall", name="arcade_pier", two_sided=False, receive=True)
                a += 6.0


def shelves(kit, cam, seen, rs):
    """what the eye sees ON each shelf below it: the forecourt beds against the riser (between the
    shop fronts) as a dark-green band with bushes, the walk left light; the corner square at the end
    of each face with one big uplit fan palm (the turn of the street)"""
    for s in M.STRIPS[:21]:
        f = s["face"]
        if f not in seen:
            continue
        y = s["y"]
        r0, r1 = s["r"]
        a_lv, a_end = s["a_level"], s["a"][1]
        if cam.pos[1] > y + 4.0:
            ex = []
            for q in M.SHOPS:
                if q.get("floor") == s["id"] and q["p0"] is not None:
                    qa = M.to_ar(f, q["p0"][0], q["p0"][2])[0]
                    qb = M.to_ar(f, q["p1"][0], q["p1"][2])[0]
                    ex.append((min(qa, qb) - 3.0, max(qa, qb) + 3.0))
            g = hall_gap(s)
            if g:
                ex.append(g)
            for j, (p0, p1) in enumerate(M._free(a_lv + 4.0, a_end - 4.0, ex)):
                if p1 - p0 < 6.0:
                    continue
                bed_top(kit, cam, f, p0, p1, r0 + 0.5, r0 + M.FORE_W - 1.5, y + 0.6, seed=8000 + 50 * s["k"] + j)
                a = p0 + rs.uniform(1, 4)
                while a < p1 - 2:
                    gf.bush(kit, cam, P3(f, a, r0 + 3.5, y + 0.5), rs.uniform(3.5, 6.0), rs.uniform(2.2, 4.0),
                            lit=rs.uniform(0.15, 0.35), seed=int(a * 7) + s["k"])
                    a += rs.uniform(4.0, 8.0)
                # palm groves in the forecourt beds: groups of 2-3, uplit, dark rests between
                a = p0 + rs.uniform(6.0, 20.0)
                while a < p1 - 8.0:
                    for m in range(rs.randint(2, 4)):
                        aa = a + m * rs.uniform(4.0, 6.0)
                        if aa > p1 - 3.0:
                            break
                        gf.palm(kit, cam, P3(f, aa, r0 + rs.uniform(3.0, 6.0), y + 0.6), rs.uniform(11.0, 17.0),
                                kind="feather" if rs.rand() < 0.6 else "fan", lit=0.7, seed=9500 + 7 * s["k"] + int(aa),
                                lean=rs.uniform(-0.8, 0.8))
                        gf.uplight(kit, cam, P3(f, aa, r0 + 7.0, y + 0.8), reach_m=4.0, strength=0.8, core=False)
                    a += rs.uniform(40.0, 70.0)
        # the corner square: one big fan palm, uplit, where the street turns
        if s["k"] < 20:
            a = a_end - M.SHELF * 0.5
            p = P3(f, a, r1 - 6.0, y + 1.0)
            gf.palm(kit, cam, p, rs.uniform(17.0, 22.0), kind="fan", lit=0.8, seed=8800 + s["k"], lean=rs.uniform(-1, 1))
            gf.uplight(kit, cam, P3(f, a, r1 - 4.5, y + 1.2), reach_m=6.0, strength=0.9, core=False)
            gf.flowers(kit, cam, P3(f, a + 2.0, r1 - 4.0, y + 1.3), 2.2, seed=8900 + s["k"])


def flight_solids(sc, seen):
    """the corner flight blocks as real flights: the massing's flat pale stair band is replaced by
    the model's own near-LOD flights (treads STAIR, landings, the stepped PARAPET side wall)"""
    done = []
    for s in M.STRIPS:
        st = s["stair"]
        if st is None or s["face"] not in seen:
            continue
        done.append("stairband%d" % s["k"])
        done.append("stairsidewall%d" % s["k"])
    sc.faces = [fc for fc in sc.faces if (fc.name or "") not in done]
    for s in M.STRIPS:
        st = s["stair"]
        if st is None or s["face"] not in seen:
            continue
        f = s["face"]
        y0 = s["y"] - st["rise"]
        M._near_flights(sc, s, f, s["a"][0], s["r"][0], y0, st)


def flight_points(st, step=11.0):
    a0, a1 = st["a"]
    y0, y1 = st["y"]
    n = max(3, int(round((a1 - a0) / step)))
    return [(a0 + (a1 - a0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n + 1)]


def flights(kit, cam, sc_anchors, seen, rs):
    """a chain of lit bollards up both side walls of each corner block: the warm diagonal"""
    for st in sc_anchors["stairs"]:
        f = st["face"]
        if f not in seen:
            continue
        r0, rb = st["r"]
        for (a, y) in flight_points(st):
            for r in (r0 + 0.7, rb + 0.5):
                gf.bollard(kit, cam, P3(f, a, r, y + 0.3), 1.4)


def shops(sc, kit, cam, seen, rs, emit):
    """the shop bands at the riser feet (the model's clusters), lit; floor washes in the Scene"""
    for i, q in enumerate(M.SHOPS):
        if q["p0"] is None or q["face"] not in seen or q["lap"] == 0:
            continue
        p0, p1 = q["p0"], q["p1"]
        n = nrm3(q["face"])
        pm = ((p0[0] + p1[0]) / 2, p0[1], (p0[2] + p1[2]) / 2)
        if not emit:
            sc.wash((pm[0] + n[0] * 3.0, pm[1] + 2.0, pm[2] + n[2] * 3.0), 7.0 + 0.5 * q["w"], 1.4)
            sc.wash((pm[0] + n[0] * 1.2, pm[1] + 7.5, pm[2] + n[2] * 1.2), 8.0 + 0.5 * q["w"], 0.8)
            continue
        e = 0.03
        a = (p0[0] + n[0] * e, p0[1], p0[2] + n[2] * e)
        b = (p1[0] + n[0] * e, p1[1], p1[2] + n[2] * e)
        kind = q["kind"]
        awn = "maroon" if (kind in ("cafe", "florist", "hatter", "jeweller", "perfumer") or i % 5 == 0) else \
            ("slate" if i % 3 == 0 else None)
        inside = "cafe" if kind in ("cafe", "tea room", "small hotel") else ("figures" if i % 2 else "display")
        gf.shopfront(kit, cam, a, b, height_m=7.0, awning=awn, inside=inside, lamp=False, door=False, seed=i,
                     wash=False)


def riser_band(k):
    """the riser above shelf k on its face: plane r, a-range (hall and corners kept clear), y-range"""
    s = M.STRIPS[k]
    r = M.o(k + 4) + 0.04
    lo, hi = s["a_level"] + 10.0, s["a"][1] - M.SHELF - 6.0
    yb, yt = s["y"] + M.SHOP_H + 3.0, (M.Y(k + 4) if k + 4 <= 20 else M.LAYERS[8]) - 4.0
    return s, r, lo, hi, yb, yt


def homes(kit, cam, seen, rs):
    """loggia flats: on every riser three to five tall single strips (3 x 8-10 m), lit, placed apart
    at different heights: never a row, never a grid"""
    for k in range(0, 20):
        s, r, lo, hi, yb, yt = riser_band(k)
        f = s["face"]
        if f not in seen or hi - lo < 20 or yt - yb < 10:
            continue
        g = hall_gap(s)
        rr = np.random.RandomState(7000 + k)
        n = rr.randint(3, 6)
        picks = []
        tries = 0
        while len(picks) < n and tries < 60:
            tries += 1
            a = rr.uniform(lo, hi)
            if g and g[0] - 6 < a < g[1] + 6:
                continue
            if any(abs(a - q) < 16.0 for q, _ in picks):
                continue
            h = rr.uniform(8.0, 10.0)
            y = rr.uniform(yb, max(yb + 0.5, yt - h))
            if any(abs(y - yy) < 2.5 for _, yy in picks):
                y = min(yt - h, y + 5.0)
            picks.append((a, y))
        for j, (a, y) in enumerate(picks):
            h = rr.uniform(8.0, 10.0)
            gf.window(kit, cam, P3(f, a - 1.5, r, y), walk3(f) if f != "S" else (1.0, 0.0, 0.0), w_m=3.0, h_m=h,
                      lit=True, seed=7100 + 13 * k + j)


def frets(sc, cam):
    """one fret band per south riser (the riser's single composition): a recessed dark band with a
    light stepped meander, 48 m long, above the arcade east of the cascade"""
    for k in (0, 4, 8, 12, 16):
        s, r, lo, hi, yb, yt = riser_band(k)
        z = M.o(k + 4) + 0.05
        x0 = 20.0 if k < 16 else -10.0
        x1 = x0 + 48.0
        y0 = yb + 1.0
        u = 1.6

        def q(a, b, c, e, col, off):
            sc.quad([(a, c, z + off), (b, c, z + off), (b, e, z + off), (a, e, z + off)], col, kind="wall",
                    two_sided=False, name="fret")
        q(x0, x1, y0, y0 + 4 * u, "#1b2125", 0.0)
        q(x0, x1, y0 + 3.5 * u, y0 + 4 * u, "#4a4846", 0.02)
        q(x0, x1, y0, y0 + 0.5 * u, "#4a4846", 0.02)
        x = x0 + 0.8 * u
        while x + 3 * u < x1:
            q(x, x + 0.5 * u, y0 + 0.5 * u, y0 + 3.0 * u, "#4a4846", 0.03)
            q(x, x + 2.0 * u, y0 + 2.5 * u, y0 + 3.0 * u, "#4a4846", 0.03)
            q(x + 1.5 * u, x + 2.0 * u, y0 + 1.5 * u, y0 + 3.0 * u, "#4a4846", 0.03)
            q(x + 1.0 * u, x + 2.0 * u, y0 + 1.5 * u, y0 + 2.0 * u, "#4a4846", 0.03)
            x += 3.2 * u


def ledges(kit, cam, seen, rs):
    """the hanging-garden ledges on the risers: a hedge line with a few palms; only every third one
    trails a long curtain (calm concrete between, no rows of drips)"""
    for i, L in enumerate(M.LEDGES):
        f = L["face"]
        if f not in seen:
            continue
        a0, a1 = L["a"]
        ro = L["r"] + L["proj"]
        lip(kit, cam, f, a0, a1, ro, L["y"], drop=(0.6, 1.8), seed=9000 + i)
        if i % 3 == 0:
            curtains(kit, cam, f, a0, a1, ro, L["y"], drop=(6.0, 14.0), seed=9000 + i, width=(12.0, 26.0),
                     gap=(30.0, 60.0))
        hedge(kit, cam, f, a0, a1, ro + 0.4, L["y"], h=(1.0, 2.4), seed=9000 + i)
        palm_row(kit, cam, f, a0, a1, ro - 1.2, L["y"], seed=9000 + i, groups=(1, 3), gap=(20.0, 40.0),
                 step=(5.0, 8.0), hgt=(7.0, 11.0), lit=0.3, uplit_p=0.4, kinds=("feather", "fan", "fan"))


# ---------------------------------------------------------------------------------------------
# the summit: temple, shell, sign, lookout, palms against the sky
# ---------------------------------------------------------------------------------------------
GLYPH = {
    "T": [(0, 4, 3, 5), (1, 0, 2, 5)],
    "H": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 2, 3, 3)],
    "E": [(0, 0, 1, 5), (0, 4, 3, 5), (0, 2, 2.4, 3), (0, 0, 3, 1)],
    "G": [(0, 0, 1, 5), (0, 4, 3, 5), (0, 0, 3, 1), (2, 0, 3, 2.6), (1.6, 2, 3, 2.8)],
    "A": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 4, 3, 5), (0, 2, 3, 3)],
    "R": [(0, 0, 1, 5), (0, 4, 3, 5), (2, 2.4, 3, 5), (0, 2, 3, 3), (1.9, 0, 2.9, 2.2)],
    "D": [(0, 0, 1, 5), (0, 4, 2.3, 5), (0, 0, 2.3, 1), (2, 0.7, 3, 4.3)],
    "N": [(0, 0, 1, 5), (2, 0, 3, 5), [(0, 5), (1, 5), (3, 0), (2, 0)]],
    "S": [(0, 4, 3, 5), (0, 2.4, 1, 5), (0, 2, 3, 3), (2, 0, 3, 2.6), (0, 0, 3, 1)],
    "O": [(0, 0, 1, 5), (2, 0, 3, 5), (0, 4, 3, 5), (0, 0, 3, 1)],
    "I": [(1, 0, 2, 5)],
    "L": [(0, 0, 1, 5), (0, 0, 3, 1)],
    " ": [],
}


def sign(sc, kit, cam, text, xc, y0, z, unit, emit, col=("#e9a457", "#ffd27a")):
    """block letters as glowing quads on a south wall (z) centred on xc, baseline y0"""
    adv = 4.0 * unit
    width = len(text) * adv - unit
    x = xc - width / 2
    if not emit:
        sc.wash((xc, y0 + 2.5 * unit, z + 6.0), width * 0.55, 1.3)
        return
    for ch in text:
        for g in GLYPH.get(ch, []):
            if isinstance(g, tuple):
                gx0, gy0, gx1, gy1 = g
                pts = [(x + gx0 * unit, y0 + gy0 * unit, z), (x + gx1 * unit, y0 + gy0 * unit, z),
                       (x + gx1 * unit, y0 + gy1 * unit, z), (x + gx0 * unit, y0 + gy1 * unit, z)]
            else:
                pts = [(x + px * unit, y0 + py * unit, z) for px, py in g]
            d = cam.depth(pts[0])
            gf.quad3d(kit, cam, pts, (gf.hz(col[1], d, 0.3), gf.hz(col[0], d, 0.3)), z=d - 4.0, emissive=True)
        x += adv
    u, v, d = cam.project((xc, y0 + 2.5 * unit, z))
    kit.glow(u, v, d, cam.px(width * 0.62, d), gf.hz("#e59949", d, 0.4), 0.28, z=d - 0.1, sy=0.35)


TDZ = 40.0     # the temple stands 40 m further south than in the model (see temple())


def temple(sc, cam):
    """The guild hall, moved 40 m toward the city: in the model its door is 66 m behind the summit's
    south edge and no eye below L8 can see it. Here its front stands just behind the head of corner
    20 (the last flight), where the summit's edge is low: door, shell and fret face the city."""
    sc.faces = [f for f in sc.faces if (f.name or "") not in ("temple", "temple_podium", "temple_door",
                                                                 "temple_shell")]
    T = M.TEMPLE
    tp, t = T["podium"], T["rect"]
    sc.box(tp[0], tp[1], 568.0, 571.5, tp[2] + TDZ, tp[3] + TDZ, mat=CONCRETE, name="temple_podium2", skip="b")
    sc.box(t[0], t[1], 571.5, T["y1"], t[2] + TDZ, t[3] + TDZ, mat=CONCRETE, name="temple2", skip="b")
    # a blunt flat cornice band, a shallow portal frame round the door
    sc.box(t[0] - 0.8, t[1] + 0.8, T["y1"] - 3.0, T["y1"], t[3] + TDZ - 0.5, t[3] + TDZ + 0.8, mat=PARAPET,
           name="temple_cornice", skip="b")
    zf = t[3] + TDZ
    sc.box(-5.5, 5.5, 571.5, 588.0, zf, zf + 1.2, mat=PARAPET, name="temple_portal", skip="b")
    d = T["door"]
    sc.quad([(d["x"][0], d["y"][0], zf + 1.25), (d["x"][1], d["y"][0], zf + 1.25), (d["x"][1], d["y"][1], zf + 1.25),
             (d["x"][0], d["y"][1], zf + 1.25)], ("#c57d3f", "#f3ab52"), kind="glow", name="temple_door2")
    # the bronze shell is the front's one composition (the model's small fret box read as a vent)


SHELL_R = 12.5      # the bronze shell's radius (31 m across): it must read from 700 m


def summit(sc, kit, cam, rs, emit):
    T = M.TEMPLE
    zs = M.ZS
    zf = T["rect"][3] + TDZ
    sh_y = 588.5
    if not emit:
        sc.wash((0.0, 574.0, zf + 7.0), 26.0, 1.7)
        sc.wash((0.0, 592.0, zf + 6.0), 20.0, 1.0)            # the shell's warm underside on the front
        sc.wash((-40.0, 571.0, zs + 4.0), 18.0, 1.1)          # the lookout bar's glow
        sc.rail((-50.0, 568.0, zs + 7.8), (-30.0, 568.0, zs + 7.8), h=1.1, post_m=4.0)
        return
    # lanterns either side of the door
    for sx in (-7.2, 7.2):
        gf.lantern(kit, cam, (sx, 578.0, zf + 1.6), 2.0)
    # the bronze shell over the door: a scalloped fan, ribs radiating from the door head, lit from below
    zsh = zf + 2.0
    ds = cam.depth((0.0, sh_y, zsh))
    R = SHELL_R
    N = 18
    pts = []
    for i in range(N + 1):
        th = math.pi * i / N
        rr = R * (1.0 if i % 2 == 0 else 0.93)
        pts.append((1.25 * rr * math.cos(th), sh_y + rr * math.sin(th), zsh))
    vt, vb = cam.project((0.0, sh_y + R, zsh))[1], cam.project((0.0, sh_y, zsh))[1]
    gf.quad3d(kit, cam, pts, [(vt, gf.hz("#6a4c2c", ds, 0.7)), (vt + 0.55 * (vb - vt), gf.hz("#a8783e", ds, 0.6)),
                              (vb, gf.hz("#d9a05a", ds, 0.5))], z=ds - 3.0)
    for i in range(1, N, 2):
        gf.stroke3d(kit, cam, [(0.0, sh_y, zsh + 0.02), pts[i]], 0.7, gf.hz("#3e2c1a", ds, 0.8), z=ds - 3.01)
    gf.stroke3d(kit, cam, pts, 0.8, gf.hz("#e2ad66", ds, 0.5), z=ds - 3.02)
    gf.stroke3d(kit, cam, [(-1.25 * R, sh_y, zsh + 0.03), (1.25 * R, sh_y, zsh + 0.03)], 0.9, gf.hz("#e2ad66", ds, 0.5),
                z=ds - 3.02)
    u, v, dd = cam.project((0.0, sh_y + 2.0, zsh))
    kit.glow(u, v, dd, cam.px(R * 1.4, dd), gf.hz("#e59949", dd, 0.5), 0.25, z=ds - 2.99, sy=0.7)
    # the lookout bar: a warm band of windows in its south wall; the lookout terrace with its rail
    d = cam.depth((-40.0, 570.0, zs))
    gf.quad3d(kit, cam, [(-49.0, 569.6, zs + 0.05), (-31.0, 569.6, zs + 0.05), (-31.0, 574.4, zs + 0.05),
                         (-49.0, 574.4, zs + 0.05)], (gf.hz("#a26a3c", d, 0.4), gf.hz("#e09a50", d, 0.4)),
              z=d - 0.15, emissive=True)
    for xm in np.arange(-47.0, -31.0, 2.0):
        gf.stroke3d(kit, cam, [(xm, 569.6, zs + 0.08), (xm, 574.4, zs + 0.08)], 0.25, "#1d1d1b", z=d - 0.16)
    for x, fl in ((-46.0, 0), (-44.8, 1), (-36.0, 1)):
        gf.person(kit, cam, (x, 568.0, zs + 6.5), "bridge", flip=bool(fl))
    for x in (-49.0, -31.0):
        gf.lantern(kit, cam, (x, 569.4, zs + 7.6), 1.4)
    # the sign THE GARDENS on the summit's south riser
    sign(sc, kit, cam, "GARDENS", -44.5, 549.0, zs + 0.15, 1.55, True)
    sign(sc, kit, cam, "THE", -44.5, 559.6, zs + 0.15, 0.85, True)
    # the summit's planter edge: hedge and palms along the south edge (either side of the lookout) and
    # the west edge, beds with uplit fan palms flanking the temple front
    for (a0, a1) in ((52.0, 68.0), (20.5, 28.0)):
        hedge(kit, cam, "S", a0, a1, zs, 568.0, h=(1.4, 2.6), seed=int(a0))
        palm_row(kit, cam, "S", a0, a1, zs - 2.5, 569.0, seed=int(a0) + 3, lit=0.5, groups=(2, 3), gap=(4.0, 6.0),
                 step=(4.5, 6.0), hgt=(10.0, 14.0), uplit_p=1.0)
    hedge(kit, cam, "W", -68.0, 60.0, 70.0, 568.0, h=(1.4, 2.6), seed=611)
    palm_row(kit, cam, "W", -68.0, 60.0, 67.5, 569.0, seed=612, lit=0.15, groups=(2, 3), gap=(14.0, 24.0),
             step=(5.0, 7.0), hgt=(10.0, 14.0), uplit_p=0.3)
    face_s = (0.0, 1.0)
    for (xa, xb, sd) in ((-42.0, -29.0, 620), (29.0, 42.0, 621)):
        gf.garden_bed(kit, cam, (xa, 568.0, zf + 3.0), (xb, 568.0, zf + 3.0), depth_m=2.4, seed=sd, palms=2, lit=0.6,
                      palm_h=(10.0, 13.0), vines=False, facing=face_s, palm_kinds=("fan", "feather"), flowers_n=1)
    for x, fl in ((-3.5, 0), (4.0, 1), (-18.0, 1), (16.0, 0)):
        gf.person(kit, cam, (x, 568.0, zf + 7.0 + rs.uniform(-2, 2)), "walker", flip=bool(fl))


# ---------------------------------------------------------------------------------------------
# lift towers, bridges, the halt and its train
# ---------------------------------------------------------------------------------------------
def rails_and_bridges(sc):
    T0 = M._T0
    sc.rail((-100.8, 316.0, M.o(8)), (-100.8, 316.0, T0), h=1.2, post_m=6.0)
    sc.rail((-89.2, 316.0, M.o(8)), (-89.2, 316.0, T0), h=1.2, post_m=6.0)
    sc.rail((M.o(11), 388.0, 14.2), (T0, 388.0, 14.2), h=1.2, post_m=6.0)
    sc.rail((M.o(11), 388.0, 25.8), (T0, 388.0, 25.8), h=1.2, post_m=6.0)
    sc.rail((-17.8, 244.0, M.o(4)), (-17.8, 244.0, 355.0), h=1.2, post_m=6.0)
    sc.rail((17.8, 244.0, M.o(4)), (17.8, 244.0, 355.0), h=1.2, post_m=6.0)


def tower_solids(sc):
    """the SW lift tower in CONCRETE_DARK (the massing's pale box read as a shaft in front of the
    glass); the Tower Bridge's deck lit along its length by small lamps"""
    sc.faces = [f for f in sc.faces if (f.name or "") != "SW_TOWER"]
    tw = [t for t in M.TOWERS if t["id"] == "SW_TOWER"][0]
    rc = tw["rect"]
    sc.box(rc[0], rc[1], M.PLINTH_Y0, tw["top"], rc[2], rc[3], mat=CONCRETE_DARK, name="SW_TOWER2", skip="b")
    sc.box(rc[0] - 1.0, rc[1] + 1.0, tw["top"] - 1.6, tw["top"], rc[2] - 1.0, rc[3] + 1.0, mat=CONCRETE_DARK,
           name="SW_TOWER_cap", skip="b")
    for z in np.arange(160.0, 240.0, 16.0):
        for x in (-100.4, -89.6):
            sc.wash((x, 317.4, z), 6.0, 1.0)
    sc.wash((-95.0, 318.0, M._T1 + 2.0), 6.0, 0.8)


def towers_life(kit, cam, rs):
    # the SW tower: a narrow dark glazed slot on its city face, the cab a warm block in it; a lantern
    # at each stop (the top gallery and the L4 bridge level)
    xc, z = -95.0, M._T1 + 0.05
    d = cam.depth((xc, 200.0, z))
    gf.quad3d(kit, cam, [(xc - 1.4, 90.0, z), (xc + 1.4, 90.0, z), (xc + 1.4, 312.0, z), (xc - 1.4, 312.0, z)],
              (gf.hz("#2c2620", d, 0.7), gf.hz("#1c1a18", d, 0.7)), z=d - 0.2)
    yc = 262.0
    gf.quad3d(kit, cam, [(xc - 1.2, yc, z + 0.02), (xc + 1.2, yc, z + 0.02), (xc + 1.2, yc + 3.2, z + 0.02),
                         (xc - 1.2, yc + 3.2, z + 0.02)], (gf.hz("#f0b060", d, 0.4), gf.hz("#c08048", d, 0.4)),
              z=d - 0.25, emissive=True)
    for (x, y) in ((-101.5, 318.6), (-88.5, 318.6)):
        gf.lantern(kit, cam, (x, y, z + 0.3), 1.6)
    # the Tower Bridge: small lamps along both rails, a few figures crossing
    for zz in np.arange(156.0, 244.0, 16.0):
        for x in (-100.6, -89.4):
            gf.lantern(kit, cam, (x, 317.8, zz), 1.0, spill=False)
    for (x, zz) in ((-95.0, 190.0), (-93.0, 214.0), (-97.0, 226.0)):
        gf.person(kit, cam, (x, 316.0, zz), "bridge", flip=bool(rs.rand() < 0.5))
    # the E tower's head and the High Bridge lamps
    for x in (170.0, 200.0, 230.0):
        gf.lantern(kit, cam, (x, 390.2, 25.6), 1.2)


HALT_SIGN = (0.0, 254.5, M.o(4) + 78.6, 1.15)     # x centre, baseline y, z (south end of the canopies), unit


def halt_canopies(sc):
    """the model's halt canopy is one 30 m slab over the track: from any eye above L4 it hides the
    train. Here it is two platform canopies over the footways, the track open between them, and a
    sign board NORTH HILL across their south end."""
    sc.faces = [f for f in sc.faces if (f.name or "") != "halt_canopy"]
    for xa, xb in ((-15.0, -6.0), (6.0, 15.0)):
        sc.box(xa, xb, 251.0, 252.2, M.o(4) + 8.0, M.o(4) + 78.0, mat=CONCRETE_DARK, name="halt_canopy2")
    xc, y0, z, u = HALT_SIGN
    sc.box(-23.5, 23.5, y0 - 1.6, y0 + 7.4, z - 0.8, z - 0.1, mat=CONCRETE_DARK, name="halt_sign_board", skip="b")
    for xp in (-12.0, 12.0):
        sc.box(xp - 0.4, xp + 0.4, 252.2, y0 - 1.6, z - 0.7, z - 0.2, mat=CONCRETE_DARK, name="halt_sign_post")
    sign(sc, None, None, "NORTH HILL", xc, y0, z, u, False)


def halt_train(kit, cam, rs):
    """the NORTH HILL halt: platform lamps under the canopy, the streamliner standing in it"""
    z0, z1 = M.o(4) + 6.0, M.o(4) + 78.0
    y0 = 245.0
    xw = -2.2
    d = cam.depth((xw, y0, (z0 + z1) / 2))
    # body: the west side (seen), the roof (seen from above), the rounded tail to the south
    side = [(xw, y0, z0), (xw, y0, z1 - 4.0), (xw, y0 + 3.2, z1 - 1.0), (xw, y0 + 4.2, z1 - 3.0), (xw, y0 + 4.4, z0)]
    gf.quad3d(kit, cam, side, (gf.hz("#36424a", d), gf.hz("#18232a", d)), z=d - 1.0)
    roof = [(xw, y0 + 4.4, z0), (xw, y0 + 4.2, z1 - 3.0), (-xw, y0 + 4.2, z1 - 3.0), (-xw, y0 + 4.4, z0)]
    gf.quad3d(kit, cam, roof, gf.hz("#6a747c", d, 0.6), z=d - 0.9)
    gf.stroke3d(kit, cam, [(xw - 0.02, y0 + 1.0, z0), (xw - 0.02, y0 + 1.0, z1 - 5.0)], 0.35, gf.hz("#6a7178", d),
                z=d - 1.05)
    z = z0 + 3.0
    while z < z1 - 8.0:
        gf.quad3d(kit, cam, [(xw - 0.03, y0 + 2.0, z), (xw - 0.03, y0 + 2.0, z + 1.6), (xw - 0.03, y0 + 3.2, z + 1.6),
                             (xw - 0.03, y0 + 3.2, z)], (gf.hz("#f0b060", d, 0.3), gf.hz("#d08a48", d, 0.3)),
                  z=d - 1.1, emissive=True)
        z += 2.6
    u, v, dd = cam.project((0.0, y0 + 1.5, z1 - 1.0))
    kit.lamp(u, v, dd, r_px=1.8, color="#e8c890", core="#fff2d0", halo=3.0, halo_alpha=0.5, spill=None, z=dd - 1.2)
    # platform lamps (a cluster) and a few figures on the footways
    for z in np.arange(M.o(4) + 12.0, M.o(4) + 76.0, 12.0):
        gf.lantern(kit, cam, (-14.6, 249.0, z), 1.0)
    for i in range(6):
        gf.person(kit, cam, (rs.uniform(-15.0, -6.0), 244.0, rs.uniform(M.o(4) + 10, M.o(4) + 120)), "walker",
                  flip=bool(rs.rand() < 0.5))


# ---------------------------------------------------------------------------------------------
# people, cafes, stair walkers
# ---------------------------------------------------------------------------------------------
def people(kit, cam, seen, rs, anchors):
    for s in M.STRIPS[:20]:
        if s["face"] not in seen:
            continue
        f = s["face"]
        sh = [q for q in M.SHOPS if q.get("floor") == s["id"] and q["p0"] is not None]
        for q in sh[::2]:
            a, _ = M.to_ar(f, (q["p0"][0] + q["p1"][0]) / 2, (q["p0"][2] + q["p1"][2]) / 2)
            for k in range(rs.randint(1, 3)):
                gf.person(kit, cam, P3(f, a + rs.uniform(-8, 8), s["r"][0] + rs.uniform(3.0, 16.0), s["y"]),
                          "walker", flip=bool(rs.rand() < 0.5))
    for st in anchors["stairs"]:
        if st["face"] not in seen or rs.rand() < 0.4:
            continue
        t = rs.uniform(0.2, 0.8)
        a = st["a"][0] + (st["a"][1] - st["a"][0]) * t
        y = st["y"][0] + (st["y"][1] - st["y"][0]) * t
        gf.person(kit, cam, P3(st["face"], a, (st["r"][0] + st["r"][1]) / 2, y), "stairs", flip=bool(rs.rand() < 0.5))
    # the Halt Buffet's tables under umbrellas, east of hall A on the boutique street
    for j, x in enumerate((18.0, 25.0, 32.0, 39.0, 46.0)):
        z = M.o(8) + 7.0 + (j % 2) * 2.5
        gf.cafe_table(kit, cam, (x, 244.0, z), seats=2, seed=j, occupied=0.8)
        gf.umbrella(kit, cam, (x, 244.0, z), 2.2, pole_h=3.0)


def hall_washes(sc):
    for h in M.HALLS:
        zf = h["front_rect"][3]
        sc.wash((-18.0, h["y0"] + 4.0, zf + 8.0), 46.0, 1.3)
        sc.wash((-18.0, h["y0"] + 30.0, zf + 2.0), 40.0, 0.7)


def flight_washes(sc, anchors, seen):
    """each bollard's light on the treads and the side walls (painted into the Scene's pieces)"""
    for st in anchors["stairs"]:
        f = st["face"]
        if f not in seen:
            continue
        r0, rb = st["r"]
        for (a, y) in flight_points(st):
            for r in (r0 + 1.0, rb - 0.4):
                sc.wash(P3(f, a, r, y + 1.0), 8.0, 1.2)


# ---------------------------------------------------------------------------------------------
# build
# ---------------------------------------------------------------------------------------------
def build(kit, cam, stage=9, seed=7):
    rs = np.random.RandomState(seed)
    backdrop(kit, cam, seed=5, viaduct=True, viaduct_d=1100.0, viaduct_span=(150.0, 760.0),
             viaduct_row=cam.v0 + 26.0, scale=0.42, lift=-50.0, floor_fog=0.65)
    # the canyon deepens below the horizon: a dark-teal veil over the backdrop only (it sorts behind the
    # place), so the haze falls in value toward the foot as in the reference
    kit.veil(cam.v0 + 40.0, H_FRAME - 60.0, 5000.0, color="#1c2a33", a0=0.0, a1=0.8, z=5000.0)
    gf.set_haze(length_m=900.0 / HAZE_W)
    sc = Scene(kit, cam, split_m=30.0, haze=HAZE_W)
    anchors = M.build_massing(sc, "far")
    # the massing's flat hall glow goes: the cascade is painted as real glass houses below. The hall
    # lift heads (blunt boxes standing in the next hall's glass front) go too: from the city they read
    # as dark notches cut out of the glass; here the lift arrives inside the glass (see report)
    sc.faces = [f for f in sc.faces if not ((f.name or "").startswith("hall_") or (f.name or "").startswith("HEAD_"))]
    seen = seen_faces(cam)
    foreground_solids(sc, cam)
    midground_solids(sc, cam)
    rails_and_bridges(sc)
    halt_canopies(sc)
    tower_solids(sc)
    hall_washes(sc)
    if stage >= 2:
        flight_solids(sc, seen)
        frets(sc, cam)
        arcades(sc, cam, seen)
        shops(sc, kit, cam, seen, rs, emit=False)
        flight_washes(sc, anchors, seen)
    temple(sc, cam)
    summit(sc, kit, cam, rs, emit=False)
    sign(sc, kit, cam, "GARDENS", -44.5, 549.0, M.ZS + 0.15, 1.55, False)
    st = sc.flush()
    cascade(kit, cam, rs)
    summit(sc, kit, cam, rs, emit=True)
    halt_train(kit, cam, rs)
    xc, y0, z, u = HALT_SIGN
    sign(sc, kit, cam, "NORTH HILL", xc, y0, z + 0.05, u, True)
    towers_life(kit, cam, rs)
    if stage >= 2:
        street_edges(kit, cam, seen, rs)
        shelves(kit, cam, seen, rs)
        flights(kit, cam, anchors, seen, rs)
        shops(sc, kit, cam, seen, rs, emit=True)
        homes(kit, cam, seen, rs)
        ledges(kit, cam, seen, rs)
        people(kit, cam, seen, rs, anchors)
    midground_life(kit, cam, rs)
    foreground_life(kit, cam, rs)
    print("seen faces", seen)
    return sc, st


def main():
    fast = "--fast" in sys.argv
    stage = int(sys.argv[sys.argv.index("--stage") + 1]) if "--stage" in sys.argv else 9
    name = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else ("spiral_hero" + ("_fast" if fast else ""))
    t0 = time.time()
    cam = make_cam()
    kit = Kit("city", ss=1) if fast else Kit("city")
    sc, st = build(kit, cam, stage)
    path = os.path.join(OUT, name + ".png")
    kit.render(path)
    print(path, "cam pos", tuple(round(c, 1) for c in cam.pos), "yaw", cam.yaw, "v0", cam.v0, st,
          getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))


if __name__ == "__main__":
    main()
