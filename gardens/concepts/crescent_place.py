#!/usr/bin/env python3
"""crescent_place.py -- THE CRESCENT (concept D), the close view: the Glass Lake seen from the
west arm's Glass Promenade.

    python gardens/concepts/crescent_place.py            full quality -> screenshots/gardens/_work/crescent_place.png
    python gardens/concepts/crescent_place.py --fast     ss=1 preview  -> .../crescent_place_fast.png

The world is crescent_model.py's (local metres: x east, y up, z south; the court x -120..120, the
stem at z 40, the mouth at z 230). The camera hovers over the inner edge of the west arm, just
north of the Mouth Bridge, 14 m above the L4 Glass Promenade, and looks north-north-east across
the five glass vaults (crowns at 228, 16 m under the promenade) to the stem, the far shoulders of
the east arm and the cavea climbing to the rim temple.

What this script paints on top of the model's massing (build_massing, near LOD):
  - its own glass vaults (gf.glasshouse per vault, half-elliptic, with palm silhouettes inside)
    instead of the massing's glow quads (their valleys showed as glowing drips);
  - the west arm stair (ARM W1 / W2) rebuilt on the terrace in front of the riser, with landings,
    a solid side wall and lit bollards (the model cuts it half into the riser, which the riser
    face then hides);
  - the Glass Promenade cafe pavilion, its terrace with umbrellas, people at the rail;
  - shops from crescent_model.SHOPS on the I244 and I280 risers, flats with a few tall lit
    windows on the lane risers, garden beds with palms, uplights and vine curtains on every
    terrace edge, rails between the beds;
  - the stem dressed (lit hall, cabs, ring planters, the Gardener), the sign THE GARDENS in
    letters, washes on the floors, people on the bridges and terraces.
"""
import math
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

import numpy as np                                     # noqa: E402
from layerkit import Kit, mix                          # noqa: E402
from cam import Cam                                    # noqa: E402
import gk3d                                            # noqa: E402
from gk3d import (Scene, backdrop, CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, PARAPET, STAIR, NEAR)  # noqa: E402
import gkflora as gf                                   # noqa: E402
import crescent_model as cm                            # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work"
L3, L4, L5, L6 = cm.L3, cm.L4, cm.L5, cm.L6

CAM = dict(pos=(-123.0, 255.0, 212.0), yaw_deg=20.0, f=1000.0, u0=836.0, v0=540.0)

# the cafe pavilion on the promenade (against the stair's side wall) and its terrace
PAV = dict(x0=-133.0, x1=-125.0, z0=150.0, z1=161.0, y0=L4, h=4.6)
DROP_QUADS = {"glass", "gable", "mullion", "transom", "gable_door", "rib", "shop_recess", "sign", "court"}
STAIR_MASS = gk3d.Mat("stairmass", lit=("#141d22", "#10181c"), shade=("#0a1014", "#080d10"), top=("#1a2328", "#161e22"),
                      under="#070b0e")
STAIR_WALL = gk3d.Mat("stairwall", lit=("#4d4a47", "#3a3938"), shade=("#0b1115", "#090e11"), top=("#55524e", "#4d4a47"),
                      under="#0c1216")
HIGH_BRIDGE = gk3d.Mat("highbridge", lit=("#0f1417", "#0d1215"), shade=("#05080a", "#04070a"), top=("#3b3c3a", "#363737"),
                       under="#05080a")
BODY_Z = 330.0          # the glass field's glowing body sorts here: behind every palm inside, before the court walls
DROP_BOXES = {"valley", "statue"}


# ---------------------------------------------------------------------------------------------
# geometry helpers on the model's U-lines
# ---------------------------------------------------------------------------------------------
def seg_pt(s, i, f, y):
    a, b = cm.uline(s)[i], cm.uline(s)[i + 1]
    return (a[0] + (b[0] - a[0]) * f, y, a[1] + (b[1] - a[1]) * f)


def inward(i):
    n = cm.seg_normal(i)
    return (-n[0], -n[1])


def faces_cam(cam, p, n2):
    return cam.faces(p, (n2[0], 0.0, n2[1]))


def off(p, n2, d):
    return (p[0] + n2[0] * d, p[1], p[2] + n2[1] * d)


def depth(cam, p):
    return cam.depth(p)


# segments of each line (by profile): inner risers 20/30/46/56 run round all 11 segments,
# the cavea risers only on the S segments
ALL = list(range(11))
RISERS = [  # (s line, y_lo, y_hi, segments, kind)
    (0.0, L3, L4, ALL, "court"),
    (20.0, L4, L4 + 18, ALL, "shops244"),
    (30.0, L4 + 18, L4 + 36, ALL, "flats262"),
    (46.0, L4 + 36, L4 + 54, ALL, "shops280"),
    (56.0, L4 + 54, L5, ALL, "flats298"),
    (72.0, L5, L5 + 24, cm.S_SEGS, "cavea340"),
    (82.0, L5 + 24, L5 + 48, cm.S_SEGS, "cavea364"),
    (96.0, L5 + 48, L5 + 72, cm.S_SEGS, "cavea388"),
    (106.0, L5 + 72, L6, cm.S_SEGS, "cavea412"),
]
# terrace edges (the top of each riser): beds stand on them, vines hang down the riser below
EDGES = [(s, y1, segs) for (s, y0, y1, segs, k) in RISERS]


def run_keepouts(s):
    """t ranges along uline(s) where an open stair run is cut into the riser at s (no beds on the
    terrace edge above it, no shops on it)"""
    ko = []
    for r in cm.RUNS:
        if abs(r["riser_s"] - s) < 1e-6:
            a, b = sorted((r["t0"], r["t1"]))
            ko.append((a - 2.0, b + 2.0))
    return ko


def seg_t0(s, i):
    return cm.t_of_vertex(s, i)


# ---------------------------------------------------------------------------------------------
# solids
# ---------------------------------------------------------------------------------------------
def massing(sc, cam):
    """the model's massing (near LOD round the west arm), minus its glass, its edge parapets
    (replaced by beds and rails), its shop recesses, its statue boxes and the west arm stairs near
    the camera (rebuilt in front of the riser)"""
    o_par, o_quad, o_box, o_stair = sc.parapet, sc.quad, sc.box, sc.stair

    def par(p0, p1, h=1.1, t=0.35, mat=PARAPET, side=0, name=None):
        if abs(h - 1.1) < 1e-6 and abs(t - 0.35) < 1e-6 or abs(h - 0.9) < 1e-6:
            return []
        return o_par(p0, p1, h=h, t=t, mat=mat, side=side, name=name)

    def quad(pts3d, mat_or_fill=CONCRETE, kind="wall", z_bias=0.0, two_sided=None, emissive=None, name=None,
             receive=None):
        if name in DROP_QUADS:
            return None
        if name in ("stairband", "stairwall") and pts3d[0][0] < -125 and pts3d[0][2] > 60:
            return None                  # the W1 / W2 bands: rebuilt
        ys = [q[1] for q in pts3d]
        if name == "riser" and abs(min(ys) - L3) < 1e-6 and abs(max(ys) - L4) < 1e-6:
            z_bias = 600.0               # the court wall: always behind the glass that stands against it
        return o_quad(pts3d, mat_or_fill, kind=kind, z_bias=z_bias, two_sided=two_sided, emissive=emissive,
                      name=name, receive=receive)

    def box(x0, x1, y0, y1, z0, z1, mat=CONCRETE, name=None, skip=""):
        if name in DROP_BOXES:
            return []
        if name in ("bridge_W5", "bridge_E5"):
            mat = HIGH_BRIDGE
        return o_box(x0, x1, y0, y1, z0, z1, mat=mat, name=name, skip=skip)

    def stair(*a, **k):
        return None                      # model flights near the camera: rebuilt below

    sc.parapet, sc.quad, sc.box, sc.stair = par, quad, box, stair
    try:
        cm.build_massing(sc, "near", near=(-140.0, 150.0, 75.0))
    finally:
        sc.parapet, sc.quad, sc.box, sc.stair = o_par, o_quad, o_box, o_stair


def west_stairs(sc):
    """ARM W1 (promenade 244 -> 262 lane) and W2 (262 -> 280) on the west arm, rebuilt standing in
    front of their riser: support, flights, landings, a solid side wall toward the court.
    Returns the bollard and wash points."""
    lights = []
    for rid, xr in (("ARM_W1", -140.0), ("ARM_W2", -150.0)):
        r = [q for q in cm.RUNS if q["id"] == rid][0]
        xw0, xw1 = xr + 6.0, xr + 7.0             # the side wall (court side)
        prev_head = None
        for (ta, tb, ya, yb, seg) in r["flights"]:
            za = cm.along(r["riser_s"], ta)[0][1]
            zb = cm.along(r["riser_s"], tb)[0][1]
            ybase = r["y0"]
            if ya > ybase + 0.01:
                sc.box(xr, xw1, ybase, ya, zb, za, mat=STAIR_MASS, skip="b", name="st_support")
            sc.stair((xr, ya, za), (xw0, ya, za), yb - ya, za - zb, side_walls=False, direction=(0.0, -1.0),
                     name="st_w")
            # the side wall: a sloped solid (court side)
            poly_o = [(xw1, ya - 0.0, za), (xw1, ya - 0.0, zb), (xw1, yb + 1.1, zb), (xw1, ya + 1.1, za)]
            poly_i = [(xw0, p[1], p[2]) for p in poly_o]
            polys = [poly_o, poly_i[::-1]]
            for k in range(4):
                j = (k + 1) % 4
                polys.append([poly_o[k], poly_o[j], poly_i[j], poly_i[k]])
            sc._solid(polys, STAIR_WALL, "st_wall", keep=[True, True, False, True, True, True])
            if prev_head is not None:
                z_land0, y_land = prev_head
                if z_land0 - za > 0.05:
                    sc.box(xr, xw1, ybase, ya, za, z_land0, mat=STAIR_MASS, skip="b", name="st_landing")
                    sc.box(xw0, xw1, ya, ya + 1.1, za, z_land0, mat=STAIR_WALL, skip="b", name="st_wall")
            prev_head = (zb, yb)
            lights.append(((xw0 + 0.5, yb + 1.1, zb), yb))
            lights.append(((xw0 + 0.5, ya + 1.1, za - 0.6), ya))
    return lights


def pavilion(sc):
    """the cafe pavilion is painted in cafe() (its faces carry the shop fronts exactly)"""
    return None


def pavilion_faces(kit, cam, z_front):
    P = PAV
    y0, y1 = P["y0"], P["y0"] + P["h"]
    x0, x1, z0, z1 = P["x0"], P["x1"], P["z0"], P["z1"]
    d = cam.depth((x1, y0, z1))
    zw = z_front + 0.3
    # walls: the south face takes the cafe light, the east face falls to the slate side
    gf.quad3d(kit, cam, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], gf.hz("#5c5049", d), z=zw)
    gf.quad3d(kit, cam, [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], gf.hz("#3a3d3d", d), z=zw + 0.01)
    # the roof slab (overhang), its lit lip, its fascias
    r0, r1, q0, q1, ya, yb = x0 - 0.5, x1 + 0.6, z0 - 0.4, z1 + 0.6, y1, y1 + 0.55
    gf.quad3d(kit, cam, [(r0, yb, q0), (r1, yb, q0), (r1, yb, q1), (r0, yb, q1)], gf.hz("#4a4a48", d), z=z_front + 0.2)
    gf.quad3d(kit, cam, [(r0, ya, q1), (r1, ya, q1), (r1, yb, q1), (r0, yb, q1)], gf.hz("#6b6058", d), z=z_front + 0.19)
    gf.quad3d(kit, cam, [(r1, ya, q1), (r1, ya, q0), (r1, yb, q0), (r1, yb, q1)], gf.hz("#3e4142", d), z=z_front + 0.19)
    gf.stroke3d(kit, cam, [(r0, yb, q1), (r1, yb, q1), (r1, yb, q0)], 0.06, gf.hz("#8a7a66", d), z=z_front + 0.185)


def court_rails(sc, cam, gaps):
    """thin rails on the promenade's court edge where no bed stands (the people at the rail)"""
    for (za, zb) in gaps:
        sc.rail((-120.25, L4, za), (-120.25, L4, zb), h=1.1, post_m=2.0)


# ---------------------------------------------------------------------------------------------
# glass
# ---------------------------------------------------------------------------------------------
def glass(kit, cam):
    """the five half-elliptic vaults as one glowing field: the body of every facet at BODY_Z (so
    the palms of every vault show through the roofs in front of them, as through glass), the palms,
    then per 12 m bay a faint pane sheen and the calm bars (ribs every 12 m, few purlins) at their
    own depth, the dark gutters in the valleys"""
    NF = 12
    for i in range(5):
        xa, xb = cm.VAULT_X[i], cm.VAULT_X[i + 1]
        xc = (xa + xb) / 2
        zn = cm.vault_north(i)
        spans = [(zn, cm.GLASS_S)]
        if i == 2:
            spans = [(zn, cm.STEM["z0"] - 0.5), (cm.STEM["z1"] + 0.5, cm.GLASS_S)]
        for (z0, z1) in spans:
            for k in range(NF):
                a0, a1 = math.pi * k / NF, math.pi * (k + 1) / NF
                p0, p1 = cm.vault_pt(xc, a0), cm.vault_pt(xc, a1)
                sm = math.sin((a0 + a1) / 2)
                # brighter low on the vault, darker toward the crown; the west slopes catch the
                # inner light toward the camera
                c = mix("#efb05c", "#a06a3a", sm ** 1.6)
                pts = [(p0[0], p0[1], z1), (p1[0], p1[1], z1), (p1[0], p1[1], z0), (p0[0], p0[1], z0)]
                dn, df = cam.depth(pts[0]), cam.depth(pts[2])
                if df <= 1:
                    continue
                zc = max(z0, min(z1, cam.pos[2] - 2.0))
                un = cam.project(((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, min(z1, zc)))
                uf = cam.project(((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, z0))
                fill = gf.linear(un[:2], uf[:2], [(0.0, gf.hz(c, max(dn, 1), 0.5)), (1.0, gf.hz(mix(c, "#7a5a3c", 0.25), df, 0.5))])
                gf.quad3d(kit, cam, pts, fill, z=BODY_Z + 0.01 * k, name="glass.body")
            inner_palms(kit, cam, xa, xb, z0, z1, 300 + 37 * i + int(z0))
            glass_front(kit, cam, xc, z0, z1, NF, seed=i)
    # gutters in the valleys (spring line) between the vaults
    for xv in cm.VAULT_X[1:-1]:
        k = cm.VAULT_X.index(xv)
        zn = max(cm.vault_north(k - 1), cm.vault_north(k))
        z = cm.GLASS_S
        while z > zn:
            za = max(zn, z - 12.0)
            gf.stroke3d(kit, cam, [(xv, cm.VAULT_SPRING + 0.4, z), (xv, cm.VAULT_SPRING + 0.4, za)], 2.4, gf.hz("#20221f", cam.depth((xv, 168, z))),
                        z=cam.depth((xv, 168, z)) - 0.05)
            z = za


def glass_front(kit, cam, xc, z0, z1, NF, seed=0):
    bar_c = "#2a2520"
    bay = 12.0
    zs = [z1]
    while zs[-1] - bay > z0 + 2:
        zs.append(zs[-1] - bay)
    zs.append(z0)
    angs = [math.pi * k / NF for k in range(NF + 1)]

    def V(a, z, g=0.25):
        q = cm.vault_pt(xc, a, g)
        return (q[0], q[1], z)

    def seen(a, z):
        n = (math.cos(a) * cm.VAULT_RISE, math.sin(a) * cm.VAULT_R, 0.0)
        return cam.faces(V(a, z), n)

    for j in range(len(zs) - 1):
        za, zb = zs[j + 1], zs[j]
        zm = (za + zb) / 2
        dmin = min(cam.depth(V(a, z)) for a in angs for z in (za, zb))
        if dmin <= 1:
            continue
        # pane sheen on the camera-facing facets (a veil over the palms seen through them)
        for k in range(NF):
            a0, a1 = angs[k], angs[k + 1]
            if not seen((a0 + a1) / 2, zm):
                continue
            pts = [V(a0, za, 0.1), V(a1, za, 0.1), V(a1, zb, 0.1), V(a0, zb, 0.1)]
            sm = math.sin((a0 + a1) / 2)
            gf.quad3d(kit, cam, pts, gf.hz(mix("#e0a058", "#b98048", sm), dmin, 0.5), z=dmin - 0.02, alpha=0.16)
        # the rib at zb (an arch, visible part only) and the purlins of this bay
        rib = [V(a, zb) for a in np.linspace(0, math.pi, 25) if seen(a, zb)]
        if len(rib) >= 2:
            gf.stroke3d(kit, cam, rib, 0.32, gf.hz(bar_c, dmin), z=dmin - 0.04, min_px=0.8)
        for k in range(1, NF):
            a = angs[k]
            if k % 2 and k != NF // 2:
                continue
            if not seen(a, zm):
                continue
            w = 0.34 if k == NF // 2 else 0.18
            gf.stroke3d(kit, cam, [V(a, za), V(a, zb)], w, gf.hz(bar_c, dmin), z=dmin - 0.035, min_px=0.6)
    # the end gables' outlines (north ends), seen through
    return


def inner_palms(kit, cam, xa, xb, z0, z1, seed):
    """palms to about 40 m inside a vault: silhouettes against the glow"""
    rs = np.random.RandomState(seed % (2 ** 31))
    xc = (xa + xb) / 2
    for row, (dx, lt) in enumerate(((-11.0, 0.16), (10.0, 0.24), (0.0, 0.08))):
        z = z1 - rs.uniform(3, 9)
        while z > z0 + 4:
            if row == 2 and rs.rand() < 0.5:
                z -= rs.uniform(8, 14)
                continue
            h = rs.uniform(34, 52) if row < 2 else rs.uniform(48, 64)
            kind = "feather" if rs.rand() < 0.65 else "fan"
            gf.palm(kit, cam, (xc + dx + rs.uniform(-3, 3), L3, z), h, kind=kind, lit=lt, seed=int(rs.randint(1e6)),
                    lean=rs.uniform(-0.6, 0.6))
            z -= rs.uniform(7, 12)


# ---------------------------------------------------------------------------------------------
# shops, flats, windows on the risers
# ---------------------------------------------------------------------------------------------
def shops(kit, cam, sc, washes_only=False):
    out = []
    for k, s in enumerate(cm.SHOPS):
        if s["p0"] is None or s["floor"] not in ("I244", "I280"):
            continue
        s_back = 20.0 if s["floor"] == "I244" else 46.0
        y = L4 if s["floor"] == "I244" else L4 + 36
        n = inward(s["seg"])
        p0 = (s["p0"][0] + n[0] * 0.02, y, s["p0"][1] + n[1] * 0.02)
        p1 = (s["p1"][0] + n[0] * 0.02, y, s["p1"][1] + n[1] * 0.02)
        mid = ((p0[0] + p1[0]) / 2, y + 1.5, (p0[2] + p1[2]) / 2)
        if not faces_cam(cam, mid, n) or depth(cam, mid) < 2:
            continue
        # a pair of shops facing the camera at a grazing angle is not worth drawing
        out.append((k, s, p0, p1, mid, n))
    if washes_only:
        for k, s, p0, p1, mid, n in out:
            d = depth(cam, mid)
            if d < 460:
                k = min(1.0, max(0.0, (d - 100.0) / 250.0))
                sc.wash(off((mid[0], mid[1] - 0.1, mid[2]), n, 1.8), 4.0 + 0.35 * s["w"] + 5.0 * k, 1.3 + 0.5 * k)
        return out
    for k, s, p0, p1, mid, n in out:
        kind = s["kind"]
        big = s["w"] >= 14
        inside = "cafe" if kind in ("cafe", "tea room", "wine", "delicatessen", "baker") else \
            ("figures" if kind in ("cinema", "gallery", "music school", "post office", "bank", "records") else "display")
        awning = "maroon" if (kind in ("cafe", "tea room", "florist", "wine", "cinema") or k % 4 == 0) else \
            ("slate" if k % 3 == 0 else None)
        gf.shopfront(kit, cam, p0, p1, height_m=4.2 if big else 3.8, awning=awning, inside=inside, seed=k,
                     door=not big, wash=False, lamp=depth(cam, mid) < 150)
        if kind == "cinema":
            marquee(kit, cam, p0, p1)
    return out


def marquee(kit, cam, p0, p1):
    """the cinema's lit sign band over its awning"""
    a, b = np.array(p0), np.array(p1)
    r = (b - a) / np.linalg.norm(b - a)
    pts = [a + r * 2.0 + [0, 4.6, 0], b - r * 2.0 + [0, 4.6, 0], b - r * 2.0 + [0, 6.0, 0], a + r * 2.0 + [0, 6.0, 0]]
    d = cam.depth(tuple((a + b) / 2))
    gf.quad3d(kit, cam, [tuple(p) for p in pts], [(0, gf.hz("#f6c27a", d, 0.4)), (1, gf.hz("#e09548", d, 0.4))],
              at="min", zoff=-0.02)
    u, v, dd = cam.project(tuple((a + b) / 2 + [0, 5.3, 0]))
    kit.glow(u, v, dd, cam.px(9.0, dd), gf.hz("#e59949", dd, 0.5), 0.3, z=dd - 0.03)


def riser_life(kit, cam, rs):
    """on every riser facing the camera: flats with a few tall lit windows in small groups,
    front doors on the lanes, the residents' lamps. One composition per face: a group of
    two or three windows per 20-40 m, calm concrete between."""
    for (s, y0, y1, segs, kind) in RISERS:
        if kind == "court":
            continue
        L = cm.uline(s)
        ko = run_keepouts(s)
        for i in segs:
            n = inward(i)
            a, b = L[i], L[i + 1]
            seglen = math.dist(a, b)
            mid = ((a[0] + b[0]) / 2, (y0 + y1) / 2, (a[1] + b[1]) / 2)
            if not faces_cam(cam, mid, n):
                continue
            d = depth(cam, mid)
            if d < 5:
                continue
            r = ((b[0] - a[0]) / seglen, 0.0, (b[1] - a[1]) / seglen)
            t0 = seg_t0(s, i)
            # groups along the face
            x = rs.uniform(6, 16)
            while x < seglen - 6:
                t = t0 + x
                if any(ka < t < kb for ka, kb in ko):
                    x += 8
                    continue
                shopband = kind in ("shops244", "shops280")
                yb = y0 + (6.2 if shopband else 4.0)
                ng = rs.randint(2, 4)
                rows = [yb] if (y1 - y0) < 20 else [yb, yb + 9.0]
                lit_k = 0.6 if d < 250 else 0.75
                for j in range(ng):
                    xx = x + j * 2.6
                    if xx > seglen - 3:
                        break
                    for yy in rows:
                        if shopband and yy > y1 - 4:
                            continue
                        p = (a[0] + r[0] * xx + n[0] * 0.03, yy, a[1] + r[2] * xx + n[1] * 0.03)
                        gf.window(kit, cam, p, r, w_m=1.3, h_m=3.4 if yy == yb else 2.8, lit=rs.rand() < lit_k,
                                  seed=int(rs.randint(1e6)), glow=d < 300)
                if kind.startswith("cavea") and rs.rand() < 0.7:
                    loggia(kit, cam, a, r, n, x + ng * 2.6 + 3.0, y0, d, rs)
                if not shopband and d < 320:
                    # a front door with a lamp at the lane level
                    p = (a[0] + r[0] * (x - 2.4) + n[0] * 0.03, y0, a[1] + r[2] * (x - 2.4) + n[1] * 0.03)
                    door(kit, cam, p, r, d)
                x += rs.uniform(22, 40)


def loggia(kit, cam, a, r, n, x, y0, d, rs):
    """a deep planted loggia of the cavea flats: a warm dim opening, a planter, a palm in it"""
    w, h = rs.uniform(6, 9), 5.0
    p0 = np.array((a[0] + r[0] * x + n[0] * 0.04, y0 + 0.6, a[1] + r[2] * x + n[1] * 0.04))
    rr, up = np.array(r), np.array((0, 1.0, 0))
    pts = [p0, p0 + rr * w, p0 + rr * w + up * h, p0 + up * h]
    gf.quad3d(kit, cam, [tuple(q) for q in pts], [(0, gf.hz("#5e4430", d, 0.5)), (1, gf.hz("#9a683c", d, 0.5))],
              at="min", zoff=-0.01)
    nn = np.array((n[0], 0, n[1]))
    gf.planter(kit, cam, tuple(p0 + nn * 0.6 - up * 0.6), tuple(p0 + rr * w + nn * 0.6 - up * 0.6), h_m=1.0, depth_m=0.6,
               facing=(n[0], n[1]))
    if rs.rand() < 0.6:
        gf.palm(kit, cam, tuple(p0 + rr * w * rs.uniform(0.3, 0.7) + nn * 0.2 + up * 0.3), rs.uniform(4, 6), kind="fan",
                lit=0.55, seed=int(rs.randint(1e6)))


def door(kit, cam, p, r, d):
    q = np.array(p)
    rr = np.array(r)
    up = np.array([0, 1.0, 0])
    pts = [q, q + rr * 1.2, q + rr * 1.2 + up * 2.6, q + up * 2.6]
    gf.quad3d(kit, cam, [tuple(x) for x in pts], [(0, gf.hz("#7a5230", d, 0.4)), (1, gf.hz("#c88844", d, 0.4))],
              at="min", zoff=-0.01)
    gf.lantern(kit, cam, tuple(q + rr * 1.7 + up * 2.3), h_m=0.5)


# ---------------------------------------------------------------------------------------------
# gardens on the terrace edges
# ---------------------------------------------------------------------------------------------
BED_FAR = 95.0


def edge_beds(kit, cam, rs, sc=None, plan_only=False):
    """beds on every terrace edge, broken by stair cuts and short open stretches with rails.
    Near beds are full gf.garden_beds; far ones are a cheap trough, bushes, palms, vines."""
    gaps = []
    for (s, y, segs) in EDGES:
        L = cm.uline(s + 0.15)
        ko = run_keepouts(s)
        for i in segs:
            n = inward(i)
            a, b = L[i], L[i + 1]
            seglen = math.dist(a, b)
            mid = ((a[0] + b[0]) / 2, y, (a[1] + b[1]) / 2)
            d = depth(cam, mid)
            if d < 5 or (s == 0.0 and i == 0):
                continue
            # facing out over the court: seen from the front only when the camera is on the court side
            t0 = seg_t0(s, i)
            x = 1.0
            while x < seglen - 1.0:
                Lb = rs.uniform(10, 22)
                xa, xb = x, min(x + Lb, seglen - 1.0)
                hit = [(ka, kb) for ka, kb in ko if ka < t0 + xb and t0 + xa < kb]
                if hit:
                    ka, kb = hit[0]
                    if t0 + xa < ka:
                        xb = ka - t0
                    else:
                        x = kb - t0 + 1.0
                        continue
                if xb - xa > 2.0:
                    pa = (a[0] + (b[0] - a[0]) * xa / seglen, y, a[1] + (b[1] - a[1]) * xa / seglen)
                    pb = (a[0] + (b[0] - a[0]) * xb / seglen, y, a[1] + (b[1] - a[1]) * xb / seglen)
                    if bridge_blocked(pa) or bridge_blocked(pb) or bridge_blocked(
                            ((pa[0] + pb[0]) / 2, y, (pa[2] + pb[2]) / 2)):
                        x = xb + 3.0
                        continue
                    if not plan_only:
                        bed(kit, cam, rs, pa, pb, n, y, s)
                x = xb + rs.uniform(2.5, 6.0)
    return gaps


def bridge_blocked(p, pad=2.0):
    """True if p (on a terrace edge) is where a bridge lands"""
    for b in cm.BRIDGES:
        if b["id"] in ("HALT", "MOUTH", "CITY"):
            continue
        if abs(p[1] - b["y"]) > 0.5:
            continue
        if b["x0"] - pad <= p[0] <= b["x1"] + pad and b["z0"] - pad <= p[2] <= b["z1"] + pad:
            return True
    return False


def bed(kit, cam, rs, pa, pb, n, y, s):
    dm = depth(cam, ((pa[0] + pb[0]) / 2, y, (pa[2] + pb[2]) / 2))
    if dm < 1.0:
        return
    big_drop = s in (20.0, 46.0, 72.0, 82.0, 96.0)
    sign_zone = s in (56.0, 72.0) and min(pa[2], pb[2]) < -60 and max(abs(pa[0]), abs(pb[0])) < 45
    drop = (2.0, 9.0) if big_drop else (1.5, 6.0)
    L = math.dist(pa, pb)
    npalm = int(L / 9.0 + rs.rand()) if dm < BED_FAR else (int(rs.rand() < 0.55) * rs.randint(1, 4))
    if sign_zone:
        npalm = 0
    if dm < BED_FAR:
        gf.garden_bed(kit, cam, pa, pb, depth_m=1.8, seed=int(rs.randint(1e6)), palms=npalm, lit=0.82,
                      palm_h=(6.0, 11.0), vine_drop=drop, facing=n, flowers_n=int(L / 8 + rs.rand()))
        return
    # far: trough, a band of bushes, palms with uplights, the vine curtain
    pl = gf.planter(kit, cam, pa, pb, h_m=0.9, depth_m=1.8, facing=n)
    zf = pl["z_front"]
    e0 = np.array(pl["edge"][0]) + np.array(pl["out"]) * 0.05
    e1 = np.array(pl["edge"][1]) + np.array(pl["out"]) * 0.05
    gf.vines(kit, cam, tuple(e0), tuple(e1), drop_m=drop, seed=int(rs.randint(1e6)), density=0.9, lit=0.6,
             z=zf - 0.003)
    a0, a1 = pl["axis"]
    A0, A1 = np.array(a0), np.array(a1)
    nb = max(1, int(L / 2.6))
    for k in range(nb):
        f = (k + rs.uniform(0.1, 0.9)) / nb
        q = tuple(A0 + (A1 - A0) * f)
        gf.bush(kit, cam, q, rs.uniform(3.0, 4.6), rs.uniform(1.2, 2.6), lit=rs.uniform(0.45, 0.85),
                seed=int(rs.randint(1e6)))
    if npalm:
        fc = rs.uniform(0.2, 0.8)
        for k in range(npalm):
            f = min(0.95, max(0.05, fc + rs.uniform(-0.12, 0.12)))
            q = tuple(A0 + (A1 - A0) * f)
            h = rs.uniform(8, 17)
            gf.palm(kit, cam, q, h, kind="feather" if rs.rand() < 0.6 else "fan", lit=0.7, seed=int(rs.randint(1e6)),
                    lean=rs.uniform(-0.5, 0.5))
            if k == 0:
                gf.uplight(kit, cam, (q[0] + n[0] * 0.5, q[1], q[2] + n[1] * 0.5), 2.5 + h * 0.2, 0.85, z=zf + 0.001,
                           core=False)
    if rs.rand() < 0.5:
        q = tuple(np.array(a0) + (np.array(a1) - np.array(a0)) * rs.uniform(0.2, 0.8))
        gf.flowers(kit, cam, (q[0] + n[0] * 0.4, q[1] + 0.3, q[2] + n[1] * 0.4), 1.6, seed=int(rs.randint(1e6)))


# ---------------------------------------------------------------------------------------------
# the stem, the sign, the temple
# ---------------------------------------------------------------------------------------------
def stem_life(kit, cam, sc_lights):
    st = cm.STEM
    # the stem hall at L4: glazed fronts on the south face (toward the mouth) and the west gallery
    for (x0, x1, sd) in ((-13.0, -3.5, 81), (3.5, 13.0, 82)):
        gf.shopfront(kit, cam, (x0, L4, st["z1"] + 0.02), (x1, L4, st["z1"] + 0.02), height_m=7.0, awning=None,
                     inside="figures", door=False, seed=sd, wash=False, lamp=False)
    gf.shopfront(kit, cam, (st["x0"] - 0.02, L4, st["z0"] + 3.0), (st["x0"] - 0.02, L4, st["z0"] + 20.0), height_m=7.0,
                 awning="slate", inside="figures", door=True, seed=83, wash=False)
    # tall slit windows up the west face (the stem's stair), few
    for k, y in enumerate((262.0, 280.0, 298.0)):
        d = cam.depth((st["x0"], y, 50))
        gf.window(kit, cam, (st["x0"] - 0.05, y, 52.0), (0, 0, -1), w_m=1.4, h_m=5.0, lit=k != 1, seed=700 + k)
    # planters and palms on the L5 ring (south and west sides), uplights
    rs = np.random.RandomState(77)
    for (pa, pb, n) in (((st["x0"] - 6.3, L5, st["z1"] + 6.3), (st["x1"] + 6.3, L5, st["z1"] + 6.3), (0, 1)),
                        ((st["x0"] - 6.3, L5, st["z1"] + 6.3), (st["x0"] - 6.3, L5, st["z0"] - 6.3), (-1, 0))):
        gf.garden_bed(kit, cam, pa, pb, depth_m=1.6, seed=int(rs.randint(1e6)), palms=3, lit=0.85, palm_h=(7, 10),
                      vine_drop=(4.0, 15.0), facing=n, seg_m=8.0)
    # lanterns at the bridge heads of the stem at L4
    for z in (cm.BR_Z[0] + 0.5, cm.BR_Z[1] - 0.5):
        gf.lantern(kit, cam, (st["x0"] - 6.2, L4 + 3.0, z), h_m=0.9)
    # the Gardener: the game's own figure, cast in bronze, on the plinth
    p = (0.0, st["plinth"][1], cm.CZ + 2.0)
    d = cam.depth(p)
    u, v, _ = cam.project((0.0, st["plinth"][1] + 4, cm.CZ + 8.1))
    kit.glow(u, v, d, cam.px(10, d), gf.hz("#d39a52", d, 0.5), 0.35, z=d + 2.0, sy=1.6)
    gf.person(kit, cam, p, "bridge", h_m=17.0, color=gf.hz("#3b3128", d), z=d - 1.0)
    # the clock's glow
    u, v, _ = cam.project((0.0, L5 + 9.0, st["z1"] + 0.2))
    dd = cam.depth((0.0, L5 + 9.0, st["z1"]))
    kit.glow(u, v, dd, cam.px(9, dd), gf.hz("#e8cf9a", dd, 0.5), 0.35, z=dd - 0.1)


# a small deco block font (strokes in a 0..1 x 0..1 box, y up)
FONT = {
    "T": [[(0, 1), (1, 1)], [(0.5, 1), (0.5, 0)]],
    "H": [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, 0.52), (1, 0.52)]],
    "E": [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, 0.52), (0.8, 0.52)]],
    "G": [[(1, 0.85), (1, 1), (0, 1), (0, 0), (1, 0), (1, 0.45), (0.5, 0.45)]],
    "A": [[(0, 0), (0, 1), (1, 1), (1, 0)], [(0, 0.5), (1, 0.5)]],
    "R": [[(0, 0), (0, 1), (1, 1), (1, 0.52), (0, 0.52)], [(0.45, 0.52), (1, 0)]],
    "D": [[(0, 0), (0, 1), (0.7, 1), (1, 0.75), (1, 0.25), (0.7, 0), (0, 0)]],
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
    "S": [[(1, 1), (0, 1), (0, 0.52), (1, 0.52), (1, 0), (0, 0)]],
    " ": [],
}


def sign(kit, cam, text, centre, h_m, z_plane, colour=("#ffd48a", "#f2b866")):
    """lit letters on a south-facing plane z = z_plane (letters h_m high, 0.62 h wide)"""
    w = h_m * 0.5
    gap = h_m * 0.2
    total = len(text) * w + (len(text) - 1) * gap
    x = centre[0] - total / 2
    d = cam.depth((centre[0], centre[1], z_plane))
    u, v, _ = cam.project((centre[0], centre[1] + h_m / 2, z_plane))
    kit.glow(u, v, d, cam.px(total * 0.6, d), gf.hz("#e59949", d, 0.5), 0.35, z=d - 6.0, sy=0.35)
    for ch in text:
        dl = cam.depth((x + w / 2, centre[1], z_plane))
        for stroke in FONT.get(ch, []):
            pts = [(x + px_ * w, centre[1] + py * h_m, z_plane) for px_, py in stroke]
            gf.stroke3d(kit, cam, pts, h_m * 0.16, gf.hz(colour[0], d, 0.35), z=dl - 2.5, min_px=1.2, emissive=True)
        x += w + gap


def temple_life(kit, cam):
    T = cm.TEMPLE
    d = cam.depth((0, L6, T["z1"]))
    # one stepped-fret relief over the loggia (the temple's one composition), a lit cornice line
    z = T["z1"] + 0.3
    dark, panel, lip = gf.hz("#24292b", d), gf.hz("#4a4947", d), gf.hz("#6a625a", d)

    def q(x0, x1, y0, y1, c, k):
        gf.quad3d(kit, cam, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, z=d - 0.5 - 0.01 * k)
    yc, w, h = L6 + 35.0, 40.0, 16.0
    x0, x1, y0, y1 = -w / 2, w / 2, yc - h / 2, yc + h / 2
    q(x0, x1, y0, y1, dark, 0)
    q(x0 + 1.6, x1 - 1.6, y0 + 1.6, y1 - 1.6, panel, 1)
    m = yc
    for (a, b, c, e) in ((x0 + 1.6, -1.0, m - 1.0, m + 1.0), (-3.0, -1.0, m - 1.0, y1 - 3.4), (-9.0, -1.0, y1 - 5.0, y1 - 3.4),
                         (1.0, x1 - 1.6, m - 1.0, m + 1.0), (1.0, 3.0, y0 + 3.4, m + 1.0), (1.0, 9.0, y0 + 3.4, y0 + 5.0)):
        q(a, b, c, e, dark, 2)
    q(T["x0"], T["x1"], T["y1"] - 3.0, T["y1"] - 2.0, lip, 3)
    # a warm spill on the rim floor in front of the loggia and lanterns
    u, v, _ = cam.project((0, L6 + 6, T["z1"] + 4))
    kit.glow(u, v, d, cam.px(60, d), gf.hz("#e59949", d, 0.5), 0.22, z=d - 0.5, sy=0.4)
    rs = np.random.RandomState(5)
    for x in np.arange(-100, 101, 14.0):
        if abs(x) < 46:
            continue
        gf.palm(kit, cam, (x + rs.uniform(-3, 3), L6, T["z1"] + rs.uniform(8, 30)), rs.uniform(11, 16), kind="fan",
                lit=0.4, seed=int(rs.randint(1e6)))


# ---------------------------------------------------------------------------------------------
# the cafe, the promenade, the people
# ---------------------------------------------------------------------------------------------
def cafe(kit, cam, rs):
    P = PAV
    y = P["y0"]
    pavilion_faces(kit, cam, min(cam.depth((P["x0"], y, P["z1"])), cam.depth((P["x1"], y, P["z1"]))) - 0.01)
    # south face (toward the camera) and east face (toward the court)
    gf.shopfront(kit, cam, (P["x0"] + 0.2, y, P["z1"] + 0.02), (P["x1"] - 0.2, y, P["z1"] + 0.02), height_m=P["h"] - 0.3,
                 awning="maroon", inside="cafe", door=False, seed=41, wash=False)
    gf.shopfront(kit, cam, (P["x1"] + 0.02, y, P["z1"] - 0.2), (P["x1"] + 0.02, y, P["z0"] + 0.2), height_m=P["h"] - 0.3,
                 awning="maroon", inside="cafe", door=True, seed=42, wash=False)
    # a planted roof edge
    yr = y + P["h"] + 0.55
    gf.garden_bed(kit, cam, (P["x0"] - 0.3, yr, P["z1"] + 0.4), (P["x1"] + 0.4, yr, P["z1"] + 0.4), depth_m=1.2, seed=43,
                  palms=1, lit=0.85, palm_h=(4.0, 5.0), vine_drop=(0.6, 1.8), facing=(0, 1), seg_m=3.0)
    # the terrace: tables with pale umbrellas between the pavilion and the rail, and along the rail
    tabs = [(-131.0, 166.5), (-127.0, 169.0), (-123.2, 165.0), (-130.0, 173.5), (-125.5, 176.0), (-122.6, 157.0),
            (-122.8, 150.5), (-123.0, 143.0)]
    for j, (x, z) in enumerate(tabs):
        gf.cafe_table(kit, cam, (x, y, z), seats=2, seed=60 + j, occupied=0.75)
        if j < 6:
            gf.umbrella(kit, cam, (x, y, z), 1.7)
    for (x, yy, z, w) in ((P["x0"] + 1.5, y + P["h"] + 1.3, P["z1"] + 0.1, 1.2), (P["x1"] - 1.8, y + P["h"] + 1.3, P["z1"] + 0.1, 1.0),
                          (-121.4, L4 + 0.9, 172.0, 1.3), (-121.4, L4 + 0.9, 160.0, 1.1), (-121.4, L4 + 0.9, 147.0, 1.2)):
        gf.flowers(kit, cam, (x, yy, z), w, seed=int(z * 3 + x))
    # potted palms at the pavilion's corners, with uplights
    for (x, z, h) in ((P["x1"] + 1.3, P["z1"] + 1.2, 3.4), (P["x0"] - 0.4, P["z1"] + 1.4, 2.8)):
        gf.planter(kit, cam, (x - 0.7, y, z), (x + 0.7, y, z), h_m=0.9, depth_m=1.3)
        gf.palm(kit, cam, (x, y + 0.9, z - 0.6), h, "banana", lit=0.95, seed=int(x * 10))
        gf.uplight(kit, cam, (x, y + 1.0, z - 0.3), 1.6, 0.95)


def promenade_people(kit, cam):
    y = L4
    # at the rail, looking down onto the glass
    for (z, fl) in ((182.0, 0), (180.8, 1), (137.0, 0), (128.5, 1), (127.6, 0)):
        gf.person(kit, cam, (-120.9, y, z), "bridge", flip=bool(fl))
    for (x, z, fl, k) in ((-128.0, 190.0, 1, "walker"), (-126.5, 140.0, 0, "walker"), (-131.0, 124.0, 1, "walker"),
                          (-124.0, 112.0, 0, "walker"), (-129.5, 101.0, 1, "walker"), (-132.0, 186.0, 0, "walker"),
                          (-126.0, 92.0, 1, "walker"), (-134.5, 135.0, 0, "bridge")):
        gf.person(kit, cam, (x, y, z), k, flip=bool(fl))


def stair_people(kit, cam):
    for (rid, xr) in (("ARM_W1", -140.0), ("ARM_W2", -150.0)):
        r = [q for q in cm.RUNS if q["id"] == rid][0]
        for k, (ta, tb, ya, yb, seg) in enumerate(r["flights"]):
            if k % 2:
                continue
            za = cm.along(r["riser_s"], ta)[0][1]
            zb = cm.along(r["riser_s"], tb)[0][1]
            f = 0.3 + 0.4 * ((k * 37) % 10) / 10
            gf.person(kit, cam, (xr + 2.5 + (k % 3), ya + (yb - ya) * f, za + (zb - za) * f), "stairs", flip=k % 4 == 0)


def far_people(kit, cam, rs):
    """small figures on the bridges, the lanes and the promenades round the court"""
    # the west stem bridge (L4) and the high bridge (L5)
    for x in (-108, -96, -83, -70, -61, -47, -38):
        gf.person(kit, cam, (x, L4, cm.BR_Z[0] + rs.uniform(3, 11)), "bridge" if rs.rand() < 0.4 else "walker",
                  flip=rs.rand() < 0.5)
    for x in (-150, -120, -96, -70, -50):
        gf.person(kit, cam, (x, L5, cm.BR_Z[0] + rs.uniform(3, 11)), "walker", flip=rs.rand() < 0.5)
    # promenades round the court
    for (s, y, segs) in ((10.0, L4, ALL), (23.0, L4 + 18, ALL), (38.0, L4 + 36, ALL), (64.0, L5, cm.S_SEGS),
                         (88.0, L5 + 48, cm.S_SEGS)):
        L = cm.uline(s)
        for i in segs:
            a, b = L[i], L[i + 1]
            n = max(0, int(math.dist(a, b) / 18))
            for k in range(n):
                f = rs.uniform(0, 1)
                p = (a[0] + (b[0] - a[0]) * f, y, a[1] + (b[1] - a[1]) * f)
                if cam.depth(p) < 60 or (p[0] < -118 and p[2] > 80):
                    continue
                gf.person(kit, cam, p, "walker" if rs.rand() < 0.7 else "bridge", flip=rs.rand() < 0.5)


def lights_life(kit, cam, stair_lights):
    for (p, y) in stair_lights:
        gf.bollard(kit, cam, p, 0.9)
    # the other open stair runs (arm diagonals, the cavea chevron): a lit bollard at every flight's
    # foot and head on its outer wall, so each run reads as a diagonal line of lights
    for r in cm.RUNS:
        if r["id"] in ("ARM_W1", "ARM_W2"):
            continue
        for (ta, tb, ya, yb, seg) in r["flights"]:
            nh = cm.seg_normal(seg)
            for (t, y) in ((ta, ya), (tb, yb)):
                q, _ = cm.along(r["riser_s"], t)
                p = (q[0] - nh[0] * (cm.STAIR_W / 2 - 0.5), y + 1.1, q[1] - nh[1] * (cm.STAIR_W / 2 - 0.5))
                if cam.depth(p) > 20:
                    gf.bollard(kit, cam, p, 0.9)


def bridge_lamps(kit, cam):
    """lamp posts along the west stem bridge (L4), both parapets; soffit lamps under W5"""
    for x in np.arange(-150.0, -30.0, 30.0):
        gf.lantern(kit, cam, (x, L5 - 6.6, cm.BR_Z[1] + 0.4), h_m=1.1)
    for x in np.arange(-112.0, -27.0, 12.0):
        for z in (cm.BR_Z[0] + 0.4, cm.BR_Z[1] - 0.4):
            d = cam.depth((x, L4, z))
            gf.stroke3d(kit, cam, [(x, L4 + 1.2, z), (x, L4 + 3.6, z)], 0.12, gf.hz("#1a1d1e", d), z=d - 0.02)
            gf.lantern(kit, cam, (x, L4 + 3.9, z), h_m=0.7)


def kiosk(kit, cam, za, zb, awning_c, seed):
    """a small lit kiosk in the stair's dark flank (x -133, facing the court): three tall panes,
    a canvas awning, a figure or two inside; no wall glow, the flank stays dark round it"""
    x = -132.97
    n = int(round((za - zb) / 3.3))
    w = (za - zb) / n
    for k in range(n):
        z0 = za - k * w - 0.2
        gf.window(kit, cam, (x, L4 + 0.3, z0), (0, 0, -1), w_m=w - 0.4, h_m=2.9, lit=True, seed=seed * 7 + k, glow=False)
    d = cam.depth((x, L4, (za + zb) / 2))
    A, B = (x, L4 + 3.5, za + 0.3), (x, L4 + 3.5, zb - 0.3)
    C, D = (x + 1.2, L4 + 2.95, zb - 0.3), (x + 1.2, L4 + 2.95, za + 0.3)
    gf.quad3d(kit, cam, [A, B, C, D], gf.hz(awning_c, d), z=d - 0.6)
    gf.quad3d(kit, cam, [D, C, (C[0], C[1] - 0.3, C[2]), (D[0], D[1] - 0.3, D[2])], gf.hz(mix(awning_c, "#000000", 0.3), d),
              z=d - 0.61)
    for k in range(2):
        gf.person(kit, cam, (x - 0.6, L4 + 0.3, za - (za - zb) * (0.3 + 0.4 * k)), "stairs", h_m=1.75,
                  color=gf.hz("#3d2818", d, 0.4), z=d - 0.2, flip=k == 1)


def stair_dress(kit, cam):
    """vines over the W1 / W2 side walls, kiosks under the W1 flights, vines from the bridges"""
    for k, (rid, xr) in enumerate((("ARM_W1", -140.0), ("ARM_W2", -150.0))):
        r = [q for q in cm.RUNS if q["id"] == rid][0]
        xw = xr + 7.05
        for j, (ta, tb, ya, yb, seg) in enumerate(r["flights"]):
            za = cm.along(r["riser_s"], ta)[0][1]
            zb = cm.along(r["riser_s"], tb)[0][1]
            if j % 3 == 1:
                continue
            gf.vines(kit, cam, (xw, ya + 1.1, za - 0.5), (xw, yb + 1.1, zb + 0.5), drop_m=(1.2, 4.5 + 0.6 * j),
                     seed=900 + 17 * j + k, density=0.9, lit=0.6)
    for (za, zb, aw, seed) in ((197.0, 186.5, "#4a403b", 91), (181.0, 170.5, "#58302d", 92)):
        kiosk(kit, cam, za, zb, aw, seed)
    for (y, x0, x1, drop) in ((L5 + 1.2, -170.0, -27.0, (2.0, 9.0)), (L4 + 1.2, -118.0, -27.0, (1.5, 6.0)),
                              (L5 + 1.2, 27.0, 170.0, (2.0, 8.0))):
        gf.vines(kit, cam, (x0, y, cm.BR_Z[1] + 0.3), (x1, y, cm.BR_Z[1] + 0.3), drop_m=drop, seed=int(x0 * 7 + y),
                 density=0.55, lit=0.5)


# ---------------------------------------------------------------------------------------------
def build(kit, cam):
    rs = np.random.RandomState(7)
    gf.set_haze(length_m=900.0)
    sc = Scene(kit, cam, haze=1.0, split_m=9.0, lit_y=L4 - 2.0, black_y=L3 + 30.0)
    massing(sc, cam)
    stair_lights = west_stairs(sc)
    pavilion(sc)
    court_rails(sc, cam, [(176.0, 186.0), (124.0, 140.0)])
    # washes: shops, the cafe, the stair bollards, the stem hall, the loggia
    shops(kit, cam, sc, washes_only=True)
    P = PAV
    sc.wash(((P["x0"] + P["x1"]) / 2, L4 + 1.2, P["z1"] + 2.5), 11.0, 1.6)
    sc.wash((P["x1"] + 2.0, L4 + 1.2, (P["z0"] + P["z1"]) / 2), 9.0, 1.3)
    sc.wash((-130.5, L4 + 0.3, 176.0), 4.0, 0.9, kinds=("top",))
    for (p, y) in stair_lights[::2]:
        sc.wash((p[0] - 2.0, p[1] - 0.6, p[2]), 3.0, 0.8, kinds=("top",))
    sc.wash((0.0, L4 + 2.0, cm.STEM["z1"] + 3.0), 16.0, 1.2)
    sc.wash((cm.STEM["x0"] - 4.0, L4 + 2.0, 50.0), 12.0, 1.0)
    sc.wash((0.0, L6 + 3.0, cm.TEMPLE["z1"] + 6.0), 40.0, 1.0)
    for x in (-110.0, -60.0, 0.0, 60.0, 110.0):
        for z in (170.0, 100.0, 20.0, -50.0):
            if abs(x) > 100 or z > -40:
                sc.wash((x, cm.VAULT_SPRING + 40.0, z), 46.0, 0.55, color="#d98f45")
    st = sc.flush()
    # life
    glass(kit, cam)
    shops(kit, cam, sc)
    riser_life(kit, cam, np.random.RandomState(11))
    edge_beds(kit, cam, np.random.RandomState(13))
    # the Glass Promenade's own court edge beds, broken where people stand at the rail
    for (za, zb) in ((196.0, 187.0), (175.0, 141.0), (123.0, 100.0), (96.0, 64.0), (40.0, 30.0)):
        gf.garden_bed(kit, cam, (-120.15, L4, za), (-120.15, L4, zb), depth_m=1.8, seed=int(za * 3), palms=max(1, int((za - zb) / 10)),
                      lit=0.85, palm_h=(6.5, 10.5), vine_drop=(2.0, 9.0), facing=(1, 0), flowers_n=int((za - zb) / 9))
    stem_life(kit, cam, None)
    sign(kit, cam, "THE GARDENS", (0.0, L5 + 9.0), 8.0, cm.CZ - (cm.R0 + 72.0) + 0.3)
    temple_life(kit, cam)
    cafe(kit, cam, rs)
    lights_life(kit, cam, stair_lights)
    stair_dress(kit, cam)
    bridge_lamps(kit, cam)
    promenade_people(kit, cam)
    stair_people(kit, cam)
    far_people(kit, cam, np.random.RandomState(21))
    return sc, st


def run(fast=False):
    t0 = time.time()
    kit = Kit("city", ss=1 if fast else 3)
    cam = Cam(CAM["pos"], yaw_deg=CAM["yaw_deg"], f=CAM["f"], u0=CAM["u0"], v0=CAM["v0"])
    backdrop(kit, cam, seed=5, viaduct=False, lift=120.0)
    sc, st = build(kit, cam)
    path = os.path.join(OUT, "crescent_place%s.png" % ("_fast" if fast else ""))
    kit.render(path)
    print(path, st, getattr(sc, "stats_order", None), "parts", len(kit.parts), "%.1fs" % (time.time() - t0))
    return path


if __name__ == "__main__":
    run("--fast" in sys.argv)
