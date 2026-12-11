#!/usr/bin/env python3
"""site_map.py -- THE GARDENS: one site map for the concept sheet ("Where should it stand?").

    python gardens/concepts/site_map.py      -> C:/code/darkdeco/screenshots/gardens/_work/site_map.png

Pure matplotlib, no engine. Plot coordinates are WORLD metres: plot x = world x (east),
plot y = world d (depth, north up; world z = -d). The concept models use LOCAL coordinates
(x east, z south, origin at the plan centre): world x = SITE_X + x, world d = SITE_D - z.

Sources: screenshots/gardens/_work/research_world.md sections 1-3 (grid, start, tenants, sites),
openworld/plan.gd (grid, police on the main checkout), openworld/lots/handbuilt.gd (lots),
and the four *_model.py files in this folder (centres and L2 footprints).
"""
from __future__ import annotations

import os
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib import patheffects as pe  # noqa: E402
from matplotlib.patches import FancyArrowPatch, Polygon, Rectangle  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cleft_model  # noqa: E402
import crescent_model  # noqa: E402
import spiral_model  # noqa: E402
import stair_model  # noqa: E402

OUT = "C:/code/darkdeco/screenshots/gardens/_work/site_map.png"

# ---- palette ------------------------------------------------------------------------------------
BG = "#0c1014"
LOT_FILL, LOT_EDGE = "#1d2b33", "#34505c"
TXT, DIM = "#c9d3d4", "#8fa3a8"
AMBER, GOLD = "#d08e4d", "#f6c27a"
TEAL = "#3c5764"
RED = "#7a4440"
RED_TXT = "#c98a84"

# ---- the city grid (openworld/plan.gd: LOT 120, SIDE 30, PITCH 150, X0 -585, D_TOP 465) ----------
LOT, PITCH = 120.0, 150.0
X0, D_TOP = -585.0, 465.0
COLS = "ABCDEFGH"


def lot_rect(c, r):
    """(x0, x1, d0, d1) of lot column c (0..7), row r (0..5); the main canyon (90 m) lies between
    rows 3 and 4 (index 2 and 3)."""
    x0 = X0 + c * PITCH
    if r <= 2:
        d1 = D_TOP - r * PITCH
    else:
        d1 = -45.0 - (r - 3) * PITCH
    return (x0, x0 + LOT, d1 - LOT, d1)


NAMED = {  # lot -> label (research_world.md section 1; openworld/lots/handbuilt.gd:58-62)
    "D3": "casino\ntower",
    "F3": "THE\nCOURIER",
    "E2": "VALMONT",
    "E3": "THE\nPLAZA",
    "F4": "MERIDIAN\nSTATION\nWEST",
}

START = (243.0, -29.0)  # research 1 "Start": beside the speeder on MERIDIAN's forecourt

# ---- tenants off the grid -----------------------------------------------------------------------
POLICE = (765.0, 885.0, 45.0, 465.0)  # main checkout plan.gd POLICE_COL 9, rows 1-3 (index 0..2)
OUTER_CITY = (-1485.0, 1485.0, -1365.0, 1365.0)  # backdrop_outer.gd: six rings of lots

# ---- the four candidate sites (research section 3) -----------------------------------------------
SITES = {
    1: dict(rect=(-285.0, 585.0, 495.0, 1215.0)),   # A north, 870 x 720
    2: dict(rect=(-250.0, 550.0, 1500.0, 2200.0)),  # B far north island, 800 x 700
    3: dict(rect=(-285.0, 585.0, -1215.0, -495.0)),  # C south, 870 x 720
    4: dict(rect=(915.0, 1485.0, -315.0, 315.0)),   # D east, 570 x 630 (can grow to x 1635)
}
SITE4_GROW_X = 1635.0

HALO = [pe.withStroke(linewidth=4.5, foreground=BG)]


def to_world(site, x, z):
    return (site[0] + x, site[1] - z)


def footprints():
    """the four concept outlines at L2 in world coordinates (lists of (x, d))."""
    out = {}
    # A: THE GREAT STAIR, plinth 640 x 694 plus the forecourt apron on the axis
    s = stair_model.MODEL
    c = s["site"]["world_centre"]
    x0, x1, z0, z1 = s["footprint"]["plinth"]
    ax0, ax1, az0, az1 = s["footprint"]["apron"]
    loc = [(x0, z0), (x1, z0), (x1, z1), (ax1, z1), (ax1, az1), (ax0, az1), (ax0, z1), (x0, z1)]
    out["A"] = [to_world(c, x, z) for x, z in loc]
    # B: THE CLEFT, 760 x 540
    m = cleft_model.MODEL
    c = m["site"]["world_centre"]
    x0, x1, z0, z1 = m["footprint"]["L2"]
    out["B"] = [to_world(c, x, z) for x, z in [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]]
    # C: THE SPIRAL, 456 square
    m = spiral_model.MODEL
    c = (m["site"]["world_centre"]["x"], m["site"]["world_centre"]["d"])
    x0, x1, z0, z1 = m["footprint"]["plinth_L2"]
    out["C"] = [to_world(c, x, z) for x, z in [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]]
    # D: THE CRESCENT, a horseshoe open to the south: outer edge of the L2 terrace (ring and cavea
    # profiles), inner edge = the court line, mouth at the arm tips
    cm = crescent_model
    c = cm.MODEL["site"]["world_centre"]
    sU = max(s_ for s_, y in cm.PROFILE_U if y == cm.L2)
    sS = max(s_ for s_, y in cm.PROFILE_S if y == cm.L2)
    U, S, I = cm.uline(sU), cm.uline(sS), cm.uline(0.0)
    loc = U[0:4] + S[3:9] + U[8:12] + I[::-1]
    out["D"] = [to_world(c, x, z) for x, z in loc]
    return out


def rect_patch(r, **kw):
    x0, x1, d0, d1 = r
    return Rectangle((x0, d0), x1 - x0, d1 - d0, **kw)


def text(ax, x, y, s, size=11, color=TXT, ha="center", va="center", weight="normal", halo=True, **kw):
    return ax.text(x, y, s, fontsize=size, color=color, ha=ha, va=va, fontweight=weight,
                   path_effects=HALO if halo else None, zorder=kw.pop("zorder", 20), **kw)


def main():
    plt.rcParams["font.family"] = "DejaVu Sans"
    XMIN, XMAX = -1000.0, 1760.0
    DMIN, DMAX = -1330.0, 2470.0
    W_IN = 12.0
    H_IN = W_IN * (DMAX - DMIN) / (XMAX - XMIN)
    fig = plt.figure(figsize=(W_IN, H_IN), dpi=200, facecolor=BG)
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_facecolor(BG)
    ax.set_xlim(XMIN, XMAX)
    ax.set_ylim(DMIN, DMAX)
    ax.set_aspect("equal")
    ax.axis("off")

    # outer city edge (background towers), faint
    ox0, ox1, od0, od1 = OUTER_CITY
    ax.add_patch(rect_patch(OUTER_CITY, fill=False, ec=DIM, lw=0.9, ls=(0, (2, 4)), alpha=0.55, zorder=1))
    text(ax, ox1 - 20, od1 + 22, "edge of the outer city (background towers)", size=9.5, color=DIM,
         ha="right", va="bottom")

    # main canyon (east-west, 90 m), continues through the outer city
    ax.add_patch(Rectangle((ox0, -45.0), ox1 - ox0, 90.0, fc=TEAL, ec="none", alpha=0.55, zorder=2))
    # the E|F canyon (x 135..165) and its axis carried out to the north and south sites
    ax.add_patch(Rectangle((135.0, -465.0), 30.0, 930.0, fc=TEAL, ec="none", alpha=0.95, zorder=3))
    ax.plot([150, 150], [465, 1215], color=TEAL, lw=1.6, ls=(0, (6, 4)), zorder=4)
    ax.plot([150, 150], [-1215, -465], color=TEAL, lw=1.6, ls=(0, (6, 4)), zorder=4)

    # the 48 lots
    for c in range(8):
        for r in range(6):
            code = COLS[c] + str(r + 1)
            x0, x1, d0, d1 = lot_rect(c, r)
            named = code in NAMED
            ax.add_patch(Rectangle((x0, d0), LOT, LOT, fc="#2a3d47" if named else LOT_FILL,
                                   ec=AMBER if named else LOT_EDGE, lw=1.3 if named else 0.9, zorder=5))
            if named:
                text(ax, (x0 + x1) / 2, (d0 + d1) / 2, NAMED[code], size=8.6, color=TXT, weight="bold",
                     linespacing=1.0, halo=False, family="Bahnschrift")
    # column letters along the north edge (inside row 1, which carries no names) and row numbers
    # along the west edge
    for c in range(8):
        x0, x1, d0, d1 = lot_rect(c, 0)
        text(ax, (x0 + x1) / 2, d1 - 22, COLS[c], size=12, color=DIM, weight="bold", va="top", halo=False)
    for r in range(6):
        x0, x1, d0, d1 = lot_rect(0, r)
        text(ax, X0 - 30, (d0 + d1) / 2, str(r + 1), size=12, color=DIM, weight="bold", ha="right")

    text(ax, -420, 0, "main canyon", size=10, color=TXT, halo=False)
    text(ax, 150, -330, "E|F canyon", size=9.5, color=TXT, rotation=90)

    # planned high line: along the main canyon from the Kreuzung (x 0), then north up the E|F canyon
    # to the grid's north edge (research section 2, "Planned rail", line 2)
    ax.plot([0, 150, 150], [0, 0, 465], color=GOLD, lw=1.8, ls=(0, (3, 2.2)), zorder=8)

    # start
    ax.plot(*START, marker="*", ms=17, color=GOLD, mec=BG, mew=1.2, zorder=12)
    text(ax, START[0] + 32, START[1] + 4, "start", size=10.5, color=GOLD, ha="left", weight="bold")

    # police HQ CENTRAL
    ax.add_patch(rect_patch(POLICE, fc="#2f3a3e", ec=DIM, lw=1.3, zorder=6))
    text(ax, 825, 255, "police HQ CENTRAL", size=9.5, color=TXT, rotation=90, weight="bold", halo=False)

    # Mail Yard, not to scale
    arr = FancyArrowPatch((X0 - 70, 0), (XMIN + 25, 0), arrowstyle="-|>", mutation_scale=22,
                          color=DIM, lw=1.6, zorder=9)
    ax.add_patch(arr)
    for dx in (-760, -742):  # break mark
        ax.plot([dx - 10, dx + 10], [-28, 28], color=DIM, lw=1.6, zorder=10)
    text(ax, XMIN + 20, 58, "Mail Yard", size=11, color=TXT, ha="left", va="bottom", weight="bold")
    text(ax, XMIN + 20, -52, "about 2.5 km west\n(not to scale)", size=9.5, color=DIM, ha="left", va="top")

    # ---- the four sites -------------------------------------------------------------------------
    # 3 South, 2 Far north: amber outlines, different dash
    ax.add_patch(rect_patch(SITES[2]["rect"], fill=False, ec=AMBER, lw=2.6, ls=(0, (8, 4)), zorder=11))
    ax.add_patch(rect_patch(SITES[3]["rect"], fill=False, ec=AMBER, lw=2.6, ls=(0, (2, 3)), zorder=11))
    ax.add_patch(rect_patch(SITES[3]["rect"], fc=AMBER, ec="none", alpha=0.06, zorder=4))
    ax.add_patch(rect_patch(SITES[2]["rect"], fc=AMBER, ec="none", alpha=0.06, zorder=4))
    # 4 East: amber, with the stretch to x 1635 thin
    r4 = SITES[4]["rect"]
    ax.add_patch(rect_patch(r4, fc=AMBER, ec="none", alpha=0.06, zorder=4))
    ax.add_patch(rect_patch(r4, fill=False, ec=AMBER, lw=2.6, ls=(0, (12, 3, 2, 3)), zorder=11))
    ax.add_patch(Rectangle((r4[1], r4[2]), SITE4_GROW_X - r4[1], r4[3] - r4[2], fill=False, ec=AMBER,
                           lw=1.0, ls=(0, (2, 3)), zorder=11))
    text(ax, (r4[1] + SITE4_GROW_X) / 2, r4[3] + 20, "room to\ngrow", size=8.5, color=DIM, va="bottom")
    # conflict with the police: the 30 m gap, red
    ax.add_patch(Rectangle((POLICE[1], 45.0), r4[0] - POLICE[1], r4[3] - 45.0, fc=RED, ec="none",
                           alpha=0.95, zorder=10))
    ax.add_patch(rect_patch(POLICE, fill=False, ec=RED, lw=2.4, zorder=10))
    text(ax, 1200, 170, "only 30 m from\nthe police HQ", size=10, color=RED_TXT, weight="bold")
    # 1 North (pictured): pale gold, strongest
    r1 = SITES[1]["rect"]
    ax.add_patch(rect_patch(r1, fc=GOLD, ec="none", alpha=0.07, zorder=4))
    ax.add_patch(rect_patch(r1, fill=False, ec=GOLD, lw=3.4, zorder=13))

    # the four concept footprints on site 1
    fp = footprints()
    ax.add_patch(Polygon(fp["A"], closed=True, fc=GOLD, ec=GOLD, alpha=0.42, lw=0, zorder=6))
    ax.add_patch(Polygon(fp["A"], closed=True, fill=False, ec=GOLD, lw=1.6, zorder=7))
    ax.add_patch(Polygon(fp["B"], closed=True, fill=False, ec=TXT, lw=1.4, ls=(0, (6, 3)), zorder=8))
    ax.add_patch(Polygon(fp["C"], closed=True, fill=False, ec=TXT, lw=1.4, ls=(0, (1.5, 2.5)), zorder=8))
    ax.add_patch(Polygon(fp["D"], closed=True, fill=False, ec=AMBER, lw=1.6, zorder=8))

    def bbox(pts):
        xs, ds = zip(*pts)
        return min(xs), max(xs), min(ds), max(ds)

    # letters: each at a place only its own outline reaches
    a = bbox(fp["A"]); b = bbox(fp["B"]); cc = bbox(fp["C"]); dd = bbox(fp["D"])
    text(ax, (a[0] + a[1]) / 2 + 85, a[3] - 50, "A", size=15, color=BG, weight="bold", halo=False)
    text(ax, b[1] - 32, (b[2] + b[3]) / 2 + 60, "B", size=13, color=TXT, weight="bold")
    text(ax, cc[0] + 34, cc[3] - 40, "C", size=13, color=TXT, weight="bold")
    text(ax, 150, dd[2] + 75, "D", size=13, color=AMBER, weight="bold")

    # site labels
    text(ax, 600, r1[3] + 40, "1 North (pictured)", size=21, color=GOLD, ha="left", va="bottom",
         weight="bold")
    text(ax, 600, r1[3] - 15, "at the head of the E|F canyon,\n30 m from the city", size=10.5,
         color=TXT, ha="left", va="top")
    r2 = SITES[2]["rect"]
    text(ax, (r2[0] + r2[1]) / 2, (r2[2] + r2[3]) / 2 + 40, "2 Far north", size=21, color=AMBER,
         weight="bold")
    text(ax, (r2[0] + r2[1]) / 2, (r2[2] + r2[3]) / 2 - 60, "an island beyond the outer city,\n"
         "about 1 km from the city", size=10.5, color=TXT, va="top")
    r3 = SITES[3]["rect"]
    text(ax, (r3[0] + r3[1]) / 2, (r3[2] + r3[3]) / 2 + 40, "3 South", size=21, color=AMBER,
         weight="bold")
    text(ax, (r3[0] + r3[1]) / 2, (r3[2] + r3[3]) / 2 - 60, "at the foot of the E|F canyon,\n"
         "30 m from the city", size=10.5, color=TXT, va="top")
    text(ax, (r4[0] + r4[1]) / 2, -90, "4 East", size=21, color=AMBER, weight="bold")
    text(ax, (r4[0] + r4[1]) / 2, -150, "at the end of the\nmain canyon", size=10.5, color=TXT, va="top")

    # footprint key beside site 1 (west of it)
    kx, ky = -980, 1180
    text(ax, kx, ky, "On site 1, the four\nconcepts at their base:", size=10.5, color=TXT, ha="left",
         va="top", weight="bold")
    rows = [("A", "the Great Stair\n640 x 694 m", "fill"),
            ("B", "the Cleft\n760 x 540 m", (0, (6, 3))),
            ("C", "the Spiral\n456 x 456 m", (0, (1.5, 2.5))),
            ("D", "the Crescent\n706 m wide, a\nhorseshoe open south", "-")]
    y = ky - 150
    for key, label, style in rows:
        if style == "fill":
            ax.add_patch(Rectangle((kx, y - 22), 60, 44, fc=GOLD, alpha=0.45, ec=GOLD, lw=1.4, zorder=15))
        else:
            col = AMBER if key == "D" else TXT
            ax.plot([kx, kx + 60], [y, y], color=col, lw=1.8, ls=style, zorder=15)
        text(ax, kx + 80, y, key, size=12, color=AMBER if key == "D" else (GOLD if key == "A" else TXT),
             weight="bold", ha="left")
        text(ax, kx + 125, y + 22, label, size=9.5, color=TXT, ha="left", va="top")
        y -= 150 if key != "D" else 0

    # ---- legend, scale bar, north arrow, title --------------------------------------------------
    lx, ly = 720, 2190
    text(ax, lx, ly, "Key", size=12, color=TXT, weight="bold", ha="left")
    items = [
        ("lot", "a city lot (120 m), 8 x 6 lots"),
        ("named", "a finished building"),
        ("teal", "a canyon (street gap)"),
        ("hl", "planned high line (a proposal)"),
        ("star", "where the game starts"),
        ("police", "police HQ CENTRAL"),
        ("red", "conflict"),
        ("outer", "edge of the background towers"),
    ]
    y = ly - 85
    for kind, label in items:
        if kind == "lot":
            ax.add_patch(Rectangle((lx, y - 22), 44, 44, fc=LOT_FILL, ec=LOT_EDGE, lw=1, zorder=15))
        elif kind == "named":
            ax.add_patch(Rectangle((lx, y - 22), 44, 44, fc="#2a3d47", ec=AMBER, lw=1.3, zorder=15))
        elif kind == "teal":
            ax.add_patch(Rectangle((lx, y - 14), 44, 28, fc=TEAL, ec="none", zorder=15))
        elif kind == "hl":
            ax.plot([lx, lx + 44], [y, y], color=GOLD, lw=1.8, ls=(0, (3, 2.2)), zorder=15)
        elif kind == "star":
            ax.plot(lx + 22, y, marker="*", ms=15, color=GOLD, zorder=15)
        elif kind == "police":
            ax.add_patch(Rectangle((lx, y - 22), 44, 44, fc="#2f3a3e", ec=DIM, lw=1.3, zorder=15))
        elif kind == "red":
            ax.add_patch(Rectangle((lx, y - 14), 44, 28, fc=RED, ec="none", zorder=15))
        elif kind == "outer":
            ax.plot([lx, lx + 44], [y, y], color=DIM, lw=1, ls=(0, (2, 4)), zorder=15)
        text(ax, lx + 70, y, label, size=10, color=TXT, ha="left")
        y -= 70

    # scale bar 500 m
    sx, sy = -960, -1170
    ax.add_patch(Rectangle((sx, sy), 250, 14, fc=TXT, ec=TXT, lw=1, zorder=15))
    ax.add_patch(Rectangle((sx + 250, sy), 250, 14, fc=BG, ec=TXT, lw=1, zorder=15))
    for xx, t in ((sx, "0"), (sx + 250, "250"), (sx + 500, "500 m")):
        text(ax, xx, sy - 22, t, size=10, color=TXT, va="top", halo=False)
    # north arrow
    nx, ny = -780, -950
    ax.add_patch(FancyArrowPatch((nx, ny - 90), (nx, ny + 70), arrowstyle="-|>", mutation_scale=26,
                                 color=TXT, lw=2, zorder=15))
    text(ax, nx, ny + 95, "N", size=15, color=TXT, weight="bold", va="bottom", halo=False)

    text(ax, -980, DMAX - 50, "THE GARDENS: four possible sites", size=24, color=TXT, weight="bold",
         ha="left", va="top", halo=False)
    text(ax, -980, DMAX - 175, "all to scale except the Mail Yard arrow", size=10.5, color=DIM,
         ha="left", va="top", halo=False)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    fig.savefig(OUT, dpi=200, facecolor=BG)
    print("wrote", OUT, fig.get_size_inches() * 200)


if __name__ == "__main__":
    main()
