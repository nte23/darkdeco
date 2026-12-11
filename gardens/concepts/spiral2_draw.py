#!/usr/bin/env python3
"""spiral2_draw.py -- section and plan drawings of THE SPIRAL with fine steps (spiral2_model.py).

    python gardens/concepts/spiral2_draw.py                  preset mid (the default)
    python gardens/concepts/spiral2_draw.py --preset broad   another preset

Writes screenshots/gardens/_work/spiral2_section.png and spiral2_plan.png (for a preset other than mid
the preset name is added to the file name). Same dark drawing style as draw_section and draw_plan in
spiral_model.py. Everything drawn comes from the model; nothing is invented here.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def _preset_arg():
    if "--preset" in sys.argv:
        i = sys.argv.index("--preset")
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
    return os.environ.get("SPIRAL2_PRESET", "mid")


os.environ["SPIRAL2_PRESET"] = _preset_arg()
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "tools"))
sys.path.insert(0, HERE)
import spiral2_model as M  # noqa: E402

OUT_DIR = "C:/code/darkdeco/screenshots/gardens/_work"

BG, CON, EDGE, GARD, GLASS, GEDGE, SHOPC, HOMEC, LIFTC, STAIRC, WATER, LAYC, TXT, NOTE = (
    "#0c1014", "#26323a", "#6f8b93", "#6b6a2a", "#a57844", "#f6c27a", "#d08e4d", "#34444c", "#f6c27a",
    "#c9d3d4", "#3d5361", "#34505c", "#c9d3d4", "#8fa3a8")
STREETC = "#56666d"
ROUTEC = "#f0b25e"
FS = 11.5          # base font size (pt at 100 dpi): readable when the sheet is shown 1200 px wide


def _mpl():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    plt.rcParams["font.family"] = "sans-serif"
    plt.rcParams["font.sans-serif"] = ["Arial", "DejaVu Sans"]
    plt.rcParams["font.size"] = FS
    return plt


def _mixhex(a, b, t):
    a, b = a.lstrip("#"), b.lstrip("#")
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return "#%02x%02x%02x" % tuple(int(round(ca[i] + (cb[i] - ca[i]) * t)) for i in range(3))


def _out(name):
    suffix = "" if M.PRESET == "mid" else "_" + M.PRESET
    return OUT_DIR + "/" + name + suffix + ".png"


def _place_numbers():
    """named places 1..n in the model's order"""
    return [(i + 1, L) for i, L in enumerate(M.LANDMARKS)]


def _title(name):
    small = {"THE", "OF"}
    words = name.split()
    out = []
    for i, w in enumerate(words):
        lw = w.lower()
        out.append(lw if (i > 0 and w in small) else (w if w.isdigit() else lw.capitalize()))
    return " ".join(out)


# =============================================================================================
# section
# =============================================================================================
def draw_section():
    plt = _mpl()
    from matplotlib.patches import Polygon, Rectangle, Circle, Wedge
    LV, E, HALLS, HALT = M.LV, M.E, M.HALLS, M.HALT
    hall_x = -30.0                                       # the cut through the cascade (clear of the summit bay)
    jog_z = HALT["z_back"]                               # south of this the cut runs on the axis (x 0)

    def xc(z):
        return 0.0 if z >= jog_z else hall_x

    city = M.CITY_EDGE_Z
    z_lo, z_hi = -M.EZ - 70.0, city + 330.0
    y_lo, y_hi = -175.0, 865.0
    W = 16.0
    H = W * (y_hi - y_lo) / (z_hi - z_lo)
    fig = plt.figure(figsize=(W, H), dpi=100)
    ax = fig.add_axes([0.0, 0.0, 1.0, 1.0])
    fig.patch.set_facecolor(BG)
    ax.set_facecolor(BG)

    # layer lines
    for n, yv in M.LAYERS.items():
        if n == 1:
            continue
        ax.plot([z_lo, z_hi], [yv, yv], ls=(0, (6, 5)), lw=0.8, color=LAYC, zorder=1)
        ax.text(z_lo + 4, yv + 3, "L%d  %d" % (n, yv), color=NOTE, fontsize=FS, zorder=6)

    # the mass: the walkable top along the (jogged) cut, closed down to the plinth foot
    zs = [-M.EZ + i * 0.25 for i in range(int(2 * M.EZ / 0.25) + 1)]
    prof = []
    for z in zs:
        h = M.surface_y(xc(z), z)
        prof.append((z, h if h is not None else M.LAYERS[2]))
    poly = [(-M.EZ - M.FOOT, M.PLINTH_Y0), (-M.EZ, M.LAYERS[2])] + prof + \
           [(M.EZ, M.LAYERS[2]), (M.EZ + M.FOOT, M.PLINTH_Y0)]
    ax.add_patch(Polygon(poly, closed=True, fc=CON, ec=EDGE, lw=0.9, zorder=3, joinstyle="miter"))
    ax.plot([jog_z, jog_z], [M.PLINTH_Y0, M.LAYERS[4]], color=NOTE, lw=0.6, ls=(0, (2, 3)), zorder=4)

    # corner flights cut by the section: pale stair line
    run, cur = [], None
    for z in zs:
        hit = M._flight_at(xc(z), z)
        if hit is not None and hit[2] <= hit[0]["r"][0] + M.STAIR_W:
            if cur is None or cur is not hit[0]:
                if run:
                    ax.plot([p[0] for p in run], [p[1] + 0.8 for p in run], color=STAIRC, lw=2.2, zorder=5)
                run, cur = [], hit[0]
            run.append((z, M.surface_y(xc(z), z)))
        elif run:
            ax.plot([p[0] for p in run], [p[1] + 0.8 for p in run], color=STAIRC, lw=2.2, zorder=5)
            mid = run[len(run) // 2]
            ax.text(mid[0] + 6, mid[1] - 4, "corner flight %d" % cur["k"], color=TXT, fontsize=FS - 1,
                    ha="left", va="top", zorder=9)
            run, cur = [], None

    # garden ledges: a planter lip on every narrow tread the cut passes (S and N faces)
    for m in range(1, M.M_TOP):
        for f, sg in (("S", 1), ("N", -1)):
            if M.is_street(f, m):
                continue
            z_edge = sg * E[f][m]
            zi = z_edge - sg * 0.2
            sy = M.surface_y(xc(zi), zi)
            if sy is None or abs(sy - LV[m]) > 0.05:
                continue
            d = M.LEDGE[f]
            z0 = z_edge - d if sg > 0 else z_edge
            ax.add_patch(Rectangle((z0, LV[m]), d, 1.6, fc=GARD, ec="none", zorder=6))

    # the streets: shelf line, planter with a palm at the edge, shop band at the riser foot
    for s in M.STRIPS:
        if s["face"] not in ("S", "N"):
            continue
        sg = 1 if s["face"] == "S" else -1
        zm = sg * (s["r"][0] + s["r"][1]) / 2.0
        if abs((M.surface_y(xc(zm), zm) or -1) - s["y"]) > 0.05:
            continue
        zin, zout = sg * s["r"][0], sg * s["r"][1]
        ax.plot([zin, zout], [s["y"] + 0.4, s["y"] + 0.4], color=STAIRC, lw=2.6, zorder=6,
                solid_capstyle="butt")
        zp = zout - sg * M.EDGE_PLANTER / 2.0
        ax.add_patch(Rectangle((min(zout, zout - sg * M.EDGE_PLANTER), s["y"]), M.EDGE_PLANTER, 1.6,
                               fc=GARD, ec="none", zorder=6))
        ax.plot([zp, zp], [s["y"] + 1.6, s["y"] + 13.0], color=GARD, lw=1.0, zorder=6)
        ax.add_patch(Circle((zp, s["y"] + 13.5), 2.6, fc=GARD, ec="none", zorder=6))
        if s["k"] < 20 and not (s["face"] == "S" and s["k"] in (4, 8, 12, 16) and xc(zm) == hall_x):
            ax.add_patch(Rectangle((zin - (8.0 if sg > 0 else 0.0), s["y"]), 8.0, M.SHOP_H, fc=SHOPC, ec="none",
                                   zorder=6))
        ha = "left" if sg > 0 else "right"
        lab = "street %s  %.0f" % (s["id"], s["y"]) if s["k"] < 20 else "summit %.0f" % s["y"]
        dy = 10 if s["k"] == 4 else 3
        ax.text(zout + sg * 5, s["y"] - dy, lab, color=TXT, fontsize=FS, ha=ha, va="top", zorder=9,
                bbox=dict(fc=BG, ec="none", pad=0.6, alpha=0.75))
    # the ring
    ax.plot([M.EZ - M.RING, M.EZ], [80.4, 80.4], color=STAIRC, lw=2.6, zorder=6)
    ax.plot([-M.EZ, -M.EZ + M.RING], [80.4, 80.4], color=STAIRC, lw=2.6, zorder=6)
    ax.text(M.EZ + 6, 77, "market ring  80", color=TXT, fontsize=FS, va="top", zorder=9)

    # the glass halls (cut at their centre line, x -46)
    for h in HALLS:
        zb, zf = h["z_back"], h["z_front"]
        y0, y1 = h["y0"], h["y1"]
        v = h["vault"]
        ax.add_patch(Rectangle((zb, y0), zf - zb, y1 - 1.8 - y0, fc=BG, ec="none", zorder=7))
        ax.add_patch(Polygon([(zb, y0), (zf, y0), (zf, v["crest_front"]), (zb, v["crest_back"])], closed=True,
                             fc=GLASS, alpha=0.6, ec=GEDGE, lw=1.0, zorder=7))
        ax.plot([zf, zb], [h["gable"]["spring_y"]] * 2, color=GEDGE, lw=0.6, ls=":", zorder=8)
        # the next street's bridge over the hall's head
        br = h["bridge"]["rect"]
        ax.add_patch(Rectangle((br[2], y1 - 1.8), br[3] - br[2], 1.8, fc=CON, ec=EDGE, lw=0.8, zorder=8))
        # the palm-well stair in the back corner: zigzag
        wr = h["well_rect"]
        ws = h["well_stair"]
        n = ws["flights"]
        zz = [wr[2] + 2.0 if i % 2 == 0 else wr[3] - 2.0 for i in range(n + 1)]
        yy = [y0 + i * ws["rise_per_flight"] for i in range(n + 1)]
        ax.plot(zz, yy, color=STAIRC, lw=0.6, zorder=8)
        # palms and a basin
        for zp in (zf - 6.0, zf - 16.0):
            ax.plot([zp, zp], [y0, y0 + 24.0], color=GARD, lw=1.1, zorder=8)
            ax.add_patch(Circle((zp, y0 + 25.0), 3.6, fc=GARD, ec="none", zorder=8))
        ax.add_patch(Rectangle((zf - 30.0, y0), 8.0, 0.9, fc=WATER, ec="none", zorder=8))
        ax.text(zf + 4, v["crest_front"] - 2, "hall %s\nglass %.0f m high" % (h["id"], h["gable"]["h"]),
                color=GEDGE, fontsize=FS, va="top", ha="left", zorder=10,
                bbox=dict(fc=BG, ec="none", pad=0.8, alpha=0.8))

    # the halt (on the axis): back wall, deck, platforms, canopies, train; the viaduct and the footbridge
    zb = HALT["z_back"]
    ax.add_patch(Rectangle((zb - 2.0, M.LAYERS[4]), 2.0, LV[HALT["cut_tiers"][1] + 1] - M.LAYERS[4], fc=CON,
                           ec=EDGE, lw=0.8, zorder=8))
    deck_z1 = z_hi
    ax.add_patch(Rectangle((zb, HALT["deck_top"] - 3.0), deck_z1 - zb, 3.0, fc=CON, ec=EDGE, lw=0.8, zorder=8))
    zp0, zp1 = HALT["z_platform"]
    ax.add_patch(Rectangle((zp0, HALT["deck_top"]), zp1 - zp0, HALT["platform_y"] - HALT["deck_top"], fc=STAIRC,
                           ec="none", zorder=9))
    tz0, tz1 = HALT["train"]["z"]
    ax.add_patch(Rectangle((tz0, HALT["deck_top"] + 0.6), tz1 - tz0, HALT["train"]["roof_y"] - HALT["deck_top"] - 0.6,
                           fc="#1c262c", ec=GEDGE, lw=0.9, zorder=10))
    canopy_y = 271.0
    ax.plot([zp0, zp1], [canopy_y, canopy_y], color=EDGE, lw=2.0, zorder=10)
    for zq in (zp0 + 10, (zp0 + zp1) / 2, zp1 - 4):
        ax.plot([zq, zq], [HALT["platform_y"], canopy_y], color=EDGE, lw=0.7, zorder=10)
    # halt stair (switchback) down to the L4 street
    hs = HALT["stair"]
    n = hs["flights"]
    zz = [zb + 2.0 if i % 2 == 0 else zb + 12.0 for i in range(n + 1)]
    yy = [M.LAYERS[4] + i * hs["rise_per_flight"] for i in range(n + 1)]
    ax.plot(zz, yy, color=STAIRC, lw=0.9, zorder=9)
    # footbridge slung under the deck
    fb = [b for b in M.BRIDGES if b["id"] == "FOOTBRIDGE_L4"][0]
    fz0, fz1 = fb["rect"][2], fb["rect"][3]
    ax.add_patch(Rectangle((fz0, fb["y"] - fb["beam"]), fz1 - fz0, fb["beam"], fc=CON, ec=EDGE, lw=0.8, zorder=8))
    zq = fz0 + 12.0
    while zq < fz1:
        ax.plot([zq, zq], [fb["y"], HALT["deck_top"] - 3.0], color=EDGE, lw=0.7, zorder=8)
        zq += 15.0
    # viaduct piers every 45 m in the canyon, south of the mountain's foot
    zq = M.EZ + M.FOOT + 6.0
    while zq < z_hi - 4:
        ax.add_patch(Rectangle((zq - 3.0, y_lo), 6.0, fb["y"] - fb["beam"] - y_lo, fc=CON, ec=EDGE, lw=0.6,
                               alpha=0.55, zorder=2))
        zq += M.RAIL["piers_every"]

    # summit: guild hall, podium, shell, clock, bar, lookout, sign
    T = M.TEMPLE
    t = T["rect"]
    ax.add_patch(Rectangle((T["podium"][2], 568.0), T["podium"][3] - T["podium"][2], T["door"]["y"][0] - 568.0,
                           fc=CON, ec=EDGE, lw=0.8, zorder=4))
    ax.add_patch(Rectangle((t[2], T["door"]["y"][0]), t[3] - t[2], T["y1"] - T["door"]["y"][0], fc=CON, ec=EDGE,
                           lw=0.9, zorder=4))
    ax.add_patch(Rectangle((t[3] - 0.6, T["door"]["y"][0]), 1.6, T["door"]["y"][1] - T["door"]["y"][0], fc=GEDGE,
                           ec="none", zorder=5))
    sh = T["shell"]
    ax.add_patch(Wedge((t[3], sh["y"]), sh["proj"], -90, 90, fc="#8a6a3e", ec="none", zorder=5))
    ax.add_patch(Circle((t[3] + 0.6, T["clock"]["y"]), 1.6, fc=GEDGE, ec="none", zorder=5))
    b = M.BAR["rect"]
    ax.add_patch(Rectangle((b[2], M.BAR["y0"]), b[3] - b[2], M.BAR["y1"] - M.BAR["y0"], fc="#33424a", ec=EDGE,
                           lw=0.7, zorder=6))
    lk = M.LOOKOUT["rect"]
    ax.add_patch(Rectangle((lk[2], 566.8), lk[3] - lk[2], 1.2, fc=CON, ec=EDGE, lw=0.7, zorder=6))
    sg_ = M.SIGNS[0]
    ax.add_patch(Rectangle((sg_["p"][2] - 0.4, sg_["p"][1]), 1.6, sg_["letter_h"], fc=GEDGE, ec="none", zorder=7))

    # lifts: yellow lines, dots at the stops, ride time
    lab_side = {"LIFT_HALT": ("right", -4, 228.0), "LIFT_A": ("left", 3, 272.0), "LIFT_B": ("left", 3, 350.0),
                "LIFT_C": ("left", 3, 436.0), "LIFT_SUMMIT": ("right", -4, 530.0),
                "LIFT_SW": ("left", 3, 120.0), "LIFT_E": ("left", 3, 210.0)}
    names = {"LIFT_HALT": "halt lift", "LIFT_A": "lift A", "LIFT_B": "lift B", "LIFT_C": "lift C",
             "LIFT_SUMMIT": "summit lift\n(projected)", "LIFT_SW": "west tower lift\n(projected)",
             "LIFT_E": "east tower lift\n(projected)"}
    for lf in M.LIFTS:
        zl = lf["at"][1]
        y0, y1 = lf["stops"][0]["y"], lf["stops"][1]["y"]
        proj = lf["id"] in ("LIFT_SW", "LIFT_E", "LIFT_SUMMIT")
        al = 0.55 if proj else 1.0
        ax.plot([zl, zl], [y0, y1], color=LIFTC, lw=2.0, zorder=11, alpha=al, ls="--" if proj else "-")
        ax.plot([zl, zl], [y0, y1], "o", color=LIFTC, ms=4.0, zorder=11, alpha=al)
        ha, dz, ty = lab_side[lf["id"]]
        ax.text(zl + dz, ty, "%s\n%.1f s" % (names[lf["id"]], lf["travel_s"]), color=LIFTC, fontsize=FS - 0.5,
                ha=ha, va="center", zorder=12, alpha=1.0 if not proj else 0.85,
                bbox=dict(fc=BG, ec="none", pad=0.6, alpha=0.8))

    # city lot and the casino tower as ghosts for scale
    ax.add_patch(Rectangle((city, y_lo), 120.0, M.LAYERS[6] - y_lo, fc="none", ec=NOTE, lw=0.9, ls=(0, (4, 3)),
                           zorder=2))
    ax.text(city + 60.0, M.LAYERS[6] + 6, "a city lot,\n120 m (ghost)", color=NOTE, fontsize=FS, ha="center",
            va="bottom", zorder=6)
    cz0 = city + 155.0
    cz1 = cz0 + 90.0
    cas = [(cz0, y_lo), (cz0, 568.0), (cz0 + 14, 568.0), (cz0 + 14, 640.0), (cz0 + 30, 640.0), (cz0 + 30, 721.0),
           (cz1 - 30, 721.0), (cz1 - 30, 640.0), (cz1 - 14, 640.0), (cz1 - 14, 568.0), (cz1, 568.0), (cz1, y_lo)]
    ax.add_patch(Polygon(cas, closed=True, fc="none", ec=NOTE, lw=0.9, ls=(0, (2, 3)), zorder=2))
    ax.text((cz0 + cz1) / 2, 727.0, "casino tower, 721\n(ghost, for scale)", color=NOTE, fontsize=FS, ha="center",
            va="bottom")

    # named places
    hb = HALLS[1]
    at = {"A": (hb["z_front"] + 92.0, hb["gable"]["crest_y"] - 8.0),
          "B": ((hb["well_rect"][2] + hb["well_rect"][3]) / 2.0, hb["y0"] + 0.55 * (hb["y1"] - hb["y0"])),
          "C": (HALT["z_platform"][1] + 36.0, HALT["deck_top"] + 18.0),
          "F": (M.EZ + 22.0, 100.0), "I": (-45.0, 628.0), "J": (62.0, 592.0)}
    off = at
    for num, L in _place_numbers():
        if L["key"] not in at:
            continue
        cz, cy = at[L["key"]]
        ax.add_patch(Circle((cz, cy), 8.0, fc=BG, ec=GEDGE, lw=1.0, zorder=13))
        ax.text(cz, cy, str(num), color=GEDGE, fontsize=FS, ha="center", va="center", fontweight="bold", zorder=14)

    # title, notes, legend
    ty = y_hi - 16
    ax.text(z_lo + 4, ty, "THE SPIRAL with fine steps  -  north-south section (preset %s)" % M.PRESET,
            color=TXT, fontsize=FS + 5, va="top", zorder=9)
    notes = [
        "North (the back) is on the left, south (the city) on the right. Heights are world y in metres.",
        "The cut runs on the canyon axis (x 0) through the halt, and jogs 30 m west through the glass halls and the summit.",
        "Every tread is a level that runs round the whole mountain: %d treads per face from L2 to the summit." % M.M_TOP,
        "Pale lines are the five street shelves (%.0f m deep); the small green lips are the garden ledges between them."
        % M.D,
        "Glass: halls A, B and C step up and back. Each next street crosses the hall below on a bridge.",
        "Yellow: lifts with their ride times (dots are the stops; dashed lifts stand outside this cut).",
    ]
    for i, t_ in enumerate(notes):
        ax.text(z_lo + 4, ty - 34 - i * 15.5, t_, color=NOTE, fontsize=FS, va="top", zorder=9)
    key = ["%d  %s" % (num, _title(L["name"])) for num, L in _place_numbers() if L["key"] in off]
    lg = [(CON, "concrete"), (GARD, "gardens"), (GLASS, "glass halls"), (SHOPC, "shops"), (WATER, "water"),
          (STAIRC, "streets and stairs"), (LIFTC, "lifts")]
    ly = ty - 34 - len(notes) * 15.5 - 12
    for i, (c, t_) in enumerate(lg):
        xx = z_lo + 4 + i * 112
        ax.add_patch(Rectangle((xx, ly - 7), 16, 9, fc=c, ec=EDGE if c == CON else "none", lw=0.6,
                               alpha=0.6 if c == GLASS else 1.0, zorder=9))
        ax.text(xx + 21, ly - 2.5, t_, color=TXT, fontsize=FS, va="center", zorder=9)
    for i, t_ in enumerate(key):
        ax.text(z_lo + 4 + (i % 3) * 260, ly - 26 - (i // 3) * 16, t_, color=GEDGE, fontsize=FS, va="center",
                zorder=9)
    # scale bar and the haze note
    sx, sy = city + 40.0, -150.0
    ax.plot([sx, sx + 100], [sy, sy], color=TXT, lw=2.0, zorder=9)
    for tt in (0, 50, 100):
        ax.plot([sx + tt, sx + tt], [sy - 4, sy + 4], color=TXT, lw=1.2, zorder=9)
    ax.text(sx + 50, sy + 7, "100 m", color=TXT, fontsize=FS, ha="center", zorder=9,
            bbox=dict(fc=BG, ec="none", pad=0.5))
    ax.text(-M.EZ + 30, -120.0, "the plinth falls into the haze (ground at %.0f, never seen)" % M.GROUND_Y,
            color=NOTE, fontsize=FS, zorder=9)
    ax.text(fz1 + 6, HALT["deck_top"] + 6, "NORTH HILL halt: platforms %.1f,\ntrain on the rail deck %.1f"
            % (HALT["platform_y"], HALT["deck_top"]), color=TXT, fontsize=FS, va="bottom", zorder=12,
            bbox=dict(fc=BG, ec="none", pad=0.6, alpha=0.8))
    ax.text(fz1 + 6, fb["y"] - 4, "L4 footbridge at %.0f, slung under\nthe rail deck; viaduct piers every %.0f m"
            % (fb["y"], M.RAIL["piers_every"]), color=TXT, fontsize=FS, va="top", zorder=12,
            bbox=dict(fc=BG, ec="none", pad=0.6, alpha=0.8))

    ax.set_xlim(z_lo, z_hi)
    ax.set_ylim(y_lo, y_hi)
    ax.set_aspect("equal")
    ax.axis("off")
    path = _out("spiral2_section")
    fig.savefig(path, facecolor=BG, dpi=100)
    plt.close(fig)
    return path


# =============================================================================================
# plan
# =============================================================================================
def _street_path():
    """the one street as a polyline in plan: Market Stair, then each face's level part, then the next
    corner flight, up to the summit. Returns points and arrow / label anchors."""
    pts, arrows, labels = [], [], []
    S = M.STRIPS
    for k, s in enumerate(S):
        f = s["face"]
        fl = s["flight"]
        rc = (fl["stair_r"][0] + fl["stair_r"][1]) / 2.0
        if k == 0:
            pts.append(M.to_xz(f, fl["a0"], M.E["S"][0] - M.RING / 2.0))
            pts.append(M.to_xz(f, fl["a0"], rc))
        else:
            # from the end of the previous street, turn onto this face's corner flight foot
            ps = S[k - 1]
            P = M.to_xz(f, fl["a0"], rc)
            a_p, _ = M.to_ar(ps["face"], P[0], P[1])
            rw_prev = ps["r"][0] + M.FORE_W + M.WALK_W / 2.0
            pts.append(M.to_xz(ps["face"], a_p, rw_prev))
            pts.append(P)
        pts.append(M.to_xz(f, fl["a1"], rc))
        if k == 20:
            pts.append(M.to_xz(f, fl["a1"] + 6.0, rc))
            break
        rw = s["r"][0] + M.FORE_W + M.WALK_W / 2.0
        pts.append(M.to_xz(f, s["a_level"], rw))
        a_mid = (s["a_level"] + s["a"][1]) / 2.0
        arrows.append((M.to_xz(f, a_mid - 14.0, rw), M.to_xz(f, a_mid + 14.0, rw)))
        labels.append((k, f, M.to_xz(f, a_mid + 32.0, s["r"][0] + 1.5), s))
    return pts, arrows, labels


def draw_plan():
    plt = _mpl()
    from matplotlib.patches import Rectangle, Circle, Polygon
    E, LV = M.E, M.LV
    city = M.CITY_EDGE_Z
    x_lo, x_hi = -M.EX - 95.0, M.EX + 500.0
    yv_lo, yv_hi = -(city + 150.0), M.EZ + 70.0
    W = 16.0
    H = W * (yv_hi - yv_lo) / (x_hi - x_lo)
    fig = plt.figure(figsize=(W, H), dpi=100)
    ax = fig.add_axes([0.0, 0.0, 1.0, 1.0])
    fig.patch.set_facecolor(BG)
    ax.set_facecolor(BG)

    def R(rc, **kw):
        ax.add_patch(Rectangle((rc[0], -rc[3]), rc[1] - rc[0], rc[3] - rc[2], **kw))

    # plinth foot, then every level as a nested outline, lighter as it climbs
    R(M.PLINTH_FOOT, fc="#151d22", ec=EDGE, lw=0.6, zorder=1)
    for m in range(M.NM):
        t = m / float(M.NM - 1)
        rc = (-E["W"][m], E["E"][m], -E["N"][m], E["S"][m])
        R(rc, fc=_mixhex("#1a2329", "#3f4d54", t), ec=_mixhex("#33434b", "#6f8b93", t), lw=0.45, zorder=2)
    # the five streets (and the summit edge), stronger
    for s in M.STRIPS:
        R(s["zone"], fc=STREETC, ec=EDGE, lw=0.6, zorder=3)
    # garden stair bands
    for f, cs in M.BAND_AT.items():
        for c in cs:
            rc = M.rect_af(f, c - M.BAND_W / 2.0, c + M.BAND_W / 2.0, E[f][M.M_TOP] + 2.0, E[f][0])
            R(rc, fc="#2c3a40", ec=STAIRC, lw=0.5, hatch="----", zorder=4, alpha=0.9)
    # corner flights
    for s in M.STRIPS:
        fl = s["flight"]
        rc = M.rect_af(s["face"], fl["a0"], fl["a1"], fl["stair_r"][0], fl["stair_r"][1])
        R(rc, fc="#3a464b", ec=STAIRC, lw=0.6, hatch="////", zorder=5)
    # shops
    for q in M.SHOPS:
        if q["p0"] is None:
            continue
        ax.plot([q["p0"][0], q["p1"][0]], [-q["p0"][2], -q["p1"][2]], color=SHOPC, lw=1.8, zorder=6,
                solid_capstyle="butt")
    # halls and their bridges
    for h in M.HALLS:
        R(h["front_rect"], fc=GLASS, alpha=0.75, ec=GEDGE, lw=1.0, zorder=7)
        R(h["bridge"]["rect"], fc=CON, ec=EDGE, lw=0.7, alpha=0.9, zorder=8)
        R(h["well_rect"], fc="none", ec=GEDGE, lw=0.6, ls=":", zorder=8)
        fr = h["front_rect"]
        ax.text((fr[0] + fr[1]) / 2.0, -(fr[3] - 9.0), h["id"], color=BG, fontsize=FS + 1, fontweight="bold",
                ha="center", va="center", zorder=9)
    # halt, rail deck, footbridge
    H_ = M.HALT
    fb = [b for b in M.BRIDGES if b["id"] == "FOOTBRIDGE_L4"][0]
    R(fb["rect"], fc="none", ec=TXT, lw=0.8, ls=(0, (3, 2)), zorder=6)
    R((-M.RAIL["deck_w"] / 2.0, M.RAIL["deck_w"] / 2.0, H_["z_back"], -yv_lo), fc=CON, ec=EDGE, lw=0.7, alpha=0.9,
      zorder=6)
    for (x0, x1) in H_["platforms"]:
        R((x0, x1, H_["z_platform"][0], H_["z_platform"][1]), fc=STAIRC, ec="none", alpha=0.8, zorder=7)
    tz = H_["train"]["z"]
    R((-H_["train"]["width"] / 2.0, H_["train"]["width"] / 2.0, tz[0], tz[1]), fc="#1c262c", ec=GEDGE, lw=0.8,
      zorder=8)
    ax.plot([0, 0], [-H_["z_back"], yv_lo], color=EDGE, lw=0.8, zorder=7)
    # towers and bridges
    for tw in M.TOWERS:
        R(tw["rect"], fc=CON, ec=EDGE, lw=1.0, zorder=7)
    for b in M.BRIDGES:
        if b["id"].startswith("HALLBRIDGE") or b["id"] == "FOOTBRIDGE_L4":
            continue
        R(b["rect"], fc=CON, ec=EDGE, lw=0.8, alpha=0.9, zorder=6)
    # summit buildings and berths
    T = M.TEMPLE
    R(T["podium"], fc=CON, ec=EDGE, lw=0.8, zorder=7)
    R(T["rect"], fc="#33424a", ec=EDGE, lw=0.9, zorder=7)
    R(M.BAR["rect"], fc="#33424a", ec=EDGE, lw=0.7, zorder=7)
    R(M.LOOKOUT["rect"], fc=CON, ec=EDGE, lw=0.7, zorder=7)
    for b in M.BERTHS:
        R(b["rect"], fc="none", ec=NOTE, lw=0.9, ls=(0, (3, 2)), zorder=7)

    # the one street, continuous, with arrows
    pts, arrows, labels = _street_path()
    ax.plot([p[0] for p in pts], [-p[1] for p in pts], color=ROUTEC, lw=2.2, zorder=10, solid_joinstyle="round")
    for p, q in arrows:
        ax.annotate("", xy=(q[0], -q[1]), xytext=(p[0], -p[1]),
                    arrowprops=dict(arrowstyle="-|>", color=ROUTEC, lw=2.0, mutation_scale=20), zorder=11)
    # street heights on each face, lap numbers on the west face of each lap
    for k, f, (x, z), s in labels:
        rot = 0 if f in ("S", "N") else 90
        ax.text(x, -z, "%.0f" % s["y"], color=TXT, fontsize=FS - 1, ha="center", va="center", rotation=rot,
                zorder=12, bbox=dict(fc=BG, ec="none", pad=0.4, alpha=0.7))
    for n in range(1, 6):
        s = M.STRIPS[4 * (n - 1) + 1]          # the lap's west street
        x, z = M.to_xz(s["face"], s["a_level"] + 30.0, s["r"][0] + M.FORE_W + M.WALK_W / 2.0)
        ax.text(x, -z, "lap %d" % n, color=BG, fontsize=FS - 0.5, ha="center", va="center", rotation=90,
                fontweight="bold", zorder=14, bbox=dict(fc=ROUTEC, ec="none", pad=1.5,
                                                        boxstyle="round,pad=0.25"))
    st0 = M.STRIPS[0]["flight"]
    x, z = M.to_xz("S", st0["a0"], M.E["S"][0] - M.RING / 2.0)
    ax.text(x + 8, -z - 4, "start: the market ring", color=ROUTEC, fontsize=FS - 0.5, ha="left", va="top",
            zorder=14, bbox=dict(fc=BG, ec="none", pad=0.5, alpha=0.8))
    # corner numerals at each flight's foot
    for s in M.STRIPS:
        fl = s["flight"]
        x, z = M.to_xz(s["face"], fl["a0"] + 9.0, fl["stair_r"][1] + 7.0)
        ax.text(x, -z, str(s["k"]), color=STAIRC, fontsize=FS - 1.5, ha="center", va="center", zorder=12)

    # lifts
    lname = {"LIFT_SW": "west tower lift", "LIFT_E": "east tower lift", "LIFT_HALT": "halt lift",
             "LIFT_A": "lift A", "LIFT_B": "lift B", "LIFT_C": "lift C", "LIFT_SUMMIT": "summit lift"}
    loff = {"LIFT_SW": (0, -28, "center"), "LIFT_E": (0, -28, "center"), "LIFT_HALT": (8, 0, "left"),
            "LIFT_A": (7, 0, "left"), "LIFT_B": (7, 0, "left"), "LIFT_C": (7, 0, "left"),
            "LIFT_SUMMIT": (-16, -16, "right")}
    for lf in M.LIFTS:
        x, z = lf["at"]
        ax.plot(x, -z, "o", color=LIFTC, ms=7, zorder=14, mec=BG, mew=0.8)
        dx, dy, ha = loff[lf["id"]]
        ax.text(x + dx, -z + dy, lname[lf["id"]], color=LIFTC, fontsize=FS - 1, ha=ha, va="center", zorder=14,
                bbox=dict(fc=BG, ec="none", pad=0.4, alpha=0.75))

    # named places
    poff = {"A": (-54, 65.75), "B": (-40, -6), "C": (26, -16), "D": (-26, 0), "E": (0, 18), "F": (30, 0),
            "G": (-28, 0), "I": (0, 0), "J": (0, -2)}
    for num, L in _place_numbers():
        x, y, z = L["p"]
        dx, dz = poff.get(L["key"], (0, 0))
        cx, cy = x + dx, -z + dz
        ax.add_patch(Circle((cx, cy), 10.0, fc=BG, ec=GEDGE, lw=1.1, zorder=15))
        ax.text(cx, cy, str(num), color=GEDGE, fontsize=FS, ha="center", va="center", fontweight="bold", zorder=16)

    # city lots for scale
    for nm, (x0, x1) in (("E1", (-135.0, -15.0)), ("F1", (15.0, 135.0))):
        ax.add_patch(Rectangle((x0, -(city + 120.0)), x1 - x0, 120.0, fc="none", ec=NOTE, lw=0.9, ls=(0, (4, 3)),
                               zorder=1))
        ax.text((x0 + x1) / 2, -(city + 60.0), "city lot %s\n120 m" % nm, color=NOTE, fontsize=FS, ha="center",
                va="center")
    ax.plot([x_lo + 10, M.EX + 60], [-city, -city], color=NOTE, lw=0.6, ls=(0, (1, 3)), zorder=1)
    ax.text(-M.EX - 60, -city + 6, "the grid's north edge", color=NOTE, fontsize=FS - 1, va="bottom", zorder=2)

    # title, key, notes
    lx = M.EX + 130.0
    ty = yv_hi - 18
    ax.text(x_lo + 8, ty, "THE SPIRAL with fine steps  -  plan, north up (preset %s)" % M.PRESET, color=TXT,
            fontsize=FS + 5, va="top", zorder=9)
    ax.text(lx, ty - 50, "NAMED PLACES", color=TXT, fontsize=FS + 1, va="top", fontweight="bold")
    for i, (num, L) in enumerate(_place_numbers()):
        ax.text(lx, ty - 75 - i * 19, "%d  %s" % (num, _title(L["name"])), color=GEDGE, fontsize=FS, va="top")
    notes = [
        "Orange line: the one street, walked clockwise from the",
        "market ring up the Market Stair; each lap climbs one",
        "city layer. Orange tags: laps 1 to 5.",
        "Small numbers: street heights in metres.",
        "Hatched diagonal: the corner flights (16 m, 24 degrees),",
        "numbered at their foot.",
        "Hatched across: the garden stair bands (12 m), ring to",
        "summit, a landing on every ledge.",
        "Nested outlines: the %d treads per face, lighter as" % M.M_TOP,
        "they climb. Glass: halls A, B, C, stepping up and back.",
        "Yellow dots: lifts. Dashed: footbridge and speeder berths.",
        "The rail deck runs north on the axis into the halt.",
    ]
    ny0 = ty - 75 - len(M.LANDMARKS) * 19 - 26
    for i, t_ in enumerate(notes):
        ax.text(lx, ny0 - i * 18, t_, color=NOTE, fontsize=FS, va="top")
    lg = [(STREETC, "street"), (GARD, "gardens"), (GLASS, "glass"), (SHOPC, "shops"), (STAIRC, "stairs"),
          (LIFTC, "lifts"), (ROUTEC, "the route")]
    ly0 = ny0 - len(notes) * 18 - 22
    for i, (c, t_) in enumerate(lg):
        xx = lx + (i % 4) * 92
        yy = ly0 - (i // 4) * 22
        ax.add_patch(Rectangle((xx, yy - 5), 14, 10, fc=c, ec="none", alpha=0.75 if c == GLASS else 1.0, zorder=9))
        ax.text(xx + 19, yy, t_, color=TXT, fontsize=FS, va="center", zorder=9)
    # north arrow and scale bar
    nx, ny = lx + 330.0, ty - 60.0
    ax.add_patch(Polygon([(nx, ny), (nx - 9, ny - 34), (nx, ny - 26), (nx + 9, ny - 34)], closed=True, fc=TXT,
                         ec="none", zorder=9))
    ax.text(nx, ny + 4, "N", color=TXT, fontsize=FS + 3, ha="center", va="bottom", fontweight="bold")
    sx, sy = lx, yv_lo + 40.0
    ax.plot([sx, sx + 100], [sy, sy], color=TXT, lw=2.0)
    for tt in (0, 50, 100):
        ax.plot([sx + tt, sx + tt], [sy - 4, sy + 4], color=TXT, lw=1.2)
    ax.text(sx + 50, sy + 7, "100 m", color=TXT, fontsize=FS, ha="center")

    ax.set_xlim(x_lo, x_hi)
    ax.set_ylim(yv_lo, yv_hi)
    ax.set_aspect("equal")
    ax.axis("off")
    path = _out("spiral2_plan")
    fig.savefig(path, facecolor=BG, dpi=100)
    plt.close(fig)
    return path


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    print("preset", M.PRESET)
    print(draw_section())
    print(draw_plan())
