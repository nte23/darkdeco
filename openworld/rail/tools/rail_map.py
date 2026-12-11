"""Draws the rail network of build step 1 from the GAME's data: rail_02_data.png.

The data is the JSON dump that openworld/rail/rail_check.gd writes (--dump=...): the tracks sampled
from openworld/rail/plan.gd, the stations, the reserved zones, the piers, the getaway car's line and
one game hour (22:00 - 23:00) of train positions from openworld/rail/timetable.gd. Before drawing,
the dump is compared with railgeo.py (the independent Python geometry); a difference over 1 cm is
printed and drawn into the picture's title.

Run:  python openworld/rail/tools/rail_map.py <step1_dump.json> <out.png>
Pillow only. The look follows screenshots/citypass/_tools/rail_draw2.py (version 2 of the plan).
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import railgeo as G  # noqa: E402

BG = "#0b1116"; SLATE = "#223238"; TEAL = "#3c5764"; LIGHT = "#6f8b93"; HOT = "#f6c27a"
TXT = "#c8d5d9"; DIM = "#7e949b"; LOTLINE = "#1c2a31"; LOTFILL = "#111b21"; U_COL = "#9fc0c8"
H_COL = HOT; HATCH = "#b05a4a"; PIER = "#8a6a4a"; CAR = "#e0604a"; GARD = "#7fae7a"
SET_COLS = {"U1": "#9fc0c8", "U2": "#6fa3b3", "U3": "#c3d8dc", "U4": "#5f8f9c", "U5": "#a7b9a0",
            "H1": "#f6c27a", "H2": "#d08e4d", "H3": "#f0dca8", "MAIL": "#e0604a", "PRISON CAR": "#b05a4a"}
FONT_FILES = ["C:/Windows/Fonts/bahnschrift.ttf", "/System/Library/Fonts/Supplemental/Arial.ttf", "DejaVuSans.ttf"]

W_IMG, H_IMG = 2400, 1960
MAP = (60, 110, 2340, 1270)            # screen box of the map
X_RANGE, D_TOP_ = (-650.0, 950.0), 480.0
SC = (MAP[2] - MAP[0]) / (X_RANGE[1] - X_RANGE[0])


def font(sz):
    for f in FONT_FILES:
        try:
            return ImageFont.truetype(f, sz)
        except OSError:
            continue
    return ImageFont.load_default()


def P(x, d):
    return (MAP[0] + (x - X_RANGE[0]) * SC, MAP[1] + (D_TOP_ - d) * SC)


def dashed(dr, pts, col, w, on=14, off=10):
    carry, draw_on = 0.0, True
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        L = math.dist((x0, y0), (x1, y1))
        if L == 0:
            continue
        t = 0.0
        while t < L - 1e-9:
            seg = (on if draw_on else off) - carry
            t1 = min(L, t + seg)
            if draw_on:
                dr.line([(x0 + (x1 - x0) * t / L, y0 + (y1 - y0) * t / L), (x0 + (x1 - x0) * t1 / L, y0 + (y1 - y0) * t1 / L)], fill=col, width=w)
            if t + seg > L + 1e-6:
                carry += t1 - t
            else:
                carry = 0.0
                draw_on = not draw_on
            t = t1


def hatch(dr, poly, col, step=12, w=2, outline=True):
    """45 degree lines inside a convex screen polygon."""
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    lo, hi = min(xs) + min(ys), max(xs) + max(ys)
    k = lo
    while k < hi:
        # the line x + y = k against the polygon's edges
        hits = []
        for i in range(len(poly)):
            (ax, ay), (bx, by) = poly[i], poly[(i + 1) % len(poly)]
            fa, fb = ax + ay - k, bx + by - k
            if fa == fb or fa * fb > 0:
                continue
            t = fa / (fa - fb)
            hits.append((ax + (bx - ax) * t, ay + (by - ay) * t))
        if len(hits) >= 2:
            hits.sort()
            dr.line([hits[0], hits[-1]], fill=col, width=w)
        k += step
    if outline:
        dr.polygon(poly, outline=col)


def split_runs(pts, flags):
    """[(flag, [points])...] where flag changes along the polyline."""
    out, cur, f0 = [], [pts[0]], flags[0]
    for p, f in zip(pts[1:], flags[1:]):
        cur.append(p)
        if f != f0:
            out.append((f0, cur))
            cur, f0 = [p], f
    out.append((f0, cur))
    return out


def draw_track(dr, g, built, P_, w, col, dash=(12, 9), clip=None):
    pts = [P_(*p) for p in g["pts"]]
    flags = [ph in built for ph in g["phases"]]
    for solid, run in split_runs(pts, flags):
        if clip:
            run = [p for p in run if clip[0] <= p[0] <= clip[2] and clip[1] <= p[1] <= clip[3]]
            if len(run) < 2:
                continue
        if solid:
            dr.line(run, fill=col, width=w, joint="curve")
        else:
            dashed(dr, run, col, max(2, w - 1), *dash)


def text(dr, xy, s, sz, col=TXT, anchor="la", bg=None):
    f = font(sz)
    if bg:
        bb = dr.textbbox(xy, s, font=f, anchor=anchor)
        dr.rectangle([bb[0] - 4, bb[1] - 3, bb[2] + 4, bb[3] + 3], fill=bg)
    dr.text(xy, s, font=f, fill=col, anchor=anchor)


def main(dump_path, out_path):
    d = json.load(open(dump_path, encoding="utf-8"))
    bad, lines = G.compare(dump_path)
    print("\n".join(lines))
    agree = "railgeo.py agrees with the game's data (1 cm)" if not bad else "railgeo.py DIFFERS from the game's data: " + ", ".join(bad)
    print(agree)
    built = set(d["built_first"])
    img = Image.new("RGB", (W_IMG, H_IMG), BG)
    dr = ImageDraw.Draw(img)
    text(dr, (60, 28), "DARK DECO RAIL, BUILD STEP 1: the game's data (openworld/rail/plan.gd, timetable.gd), drawn from rail_check.gd's dump", 30, HOT)
    text(dr, (60, 68), "x east, d north, 1 px = %.2f m. Phase 1 (U_CORE, H_CORE) solid, later phases dashed, reserved zones hatched. %s." % (1 / SC, agree), 19, DIM)
    # ---- the grid
    for c in range(-1, 10):
        for r in range(0, 7):
            x0, d0, x1, d1 = G.lot_rect(c, r)
            a, b = P(x0, d1), P(x1, d0)
            if b[0] < MAP[0] or a[0] > MAP[2] or b[1] < MAP[1] or a[1] > MAP[3]:
                continue
            dr.rectangle([max(a[0], MAP[0]), max(a[1], MAP[1]), min(b[0], MAP[2]), min(b[1], MAP[3])], fill=LOTFILL, outline=LOTLINE)
            name = ("ABCDEFGH"[c] + str(r + 1)) if 0 <= c < 8 and r < 6 else "col%d-row%d" % (c, r + 1)
            if a[0] > MAP[0] and b[1] < MAP[3]:
                text(dr, (a[0] + 6, a[1] + 4), name, 15, "#4d6470")
    text(dr, P(-640, -60), "main canyon (L2 = 80, L4 = 244)", 14, "#4d6470")
    # ---- reserved zones (hatched); lots and the large keep-outs only outlined lightly
    for z in d["zones"]:
        if not z["poly"]:
            continue
        poly = [P(*p) for p in z["poly"]]
        if z["id"].startswith("lot-") or z["id"] in ("CENTRAL-block", "COL8-viaduct", "MERIDIAN-keep"):
            hatch(dr, poly, "#3a2a28", 18, 1, outline=False)
            continue
        if z["test"] in ("keep_out", "ceiling", "contain"):
            hatch(dr, poly, HATCH if z["test"] != "contain" else "#56707a", 9, 1)
    # ---- piers
    for p in d["piers"]:
        poly = [P(*q) for q in p["poly"]]
        dr.polygon(poly, fill=PIER if p["phase"] in built else None, outline=PIER)
    # ---- tracks
    geo = d["geometry"]
    for nm, g in geo.items():
        if g["line"] == "U":
            draw_track(dr, g, built, P, 4 if g["kind"] == "main" else 2, U_COL, clip=MAP)
    for nm, g in geo.items():
        if g["line"] == "H":
            if "left" in g:
                for side in ("left", "right"):
                    pts = [P(*q) for q in g[side]]
                    dr.line(pts, fill="#5a4630", width=1)
            draw_track(dr, g, built, P, 5 if nm == "H" else 3, H_COL, clip=MAP)
    # ---- stations
    for st in d["stations"]:
        col = U_COL if st["line"] == "U" else H_COL
        for pl in st["platforms"]:
            x0, d0, x1, d1 = pl["rect"]
            a, b = P(min(x0, x1), max(d0, d1)), P(max(x0, x1), min(d0, d1))
            if pl["phase"] in built:
                dr.rectangle([a, b], fill=col)
            else:
                dr.rectangle([a, b], outline=col)
        x, dd = st["at"][0], st["at"][1]
        if X_RANGE[0] < x < X_RANGE[1]:
            off = (0, 26) if st["line"] == "U" else (0, -28)
            q = P(x, dd)
            text(dr, (q[0] + off[0], q[1] + off[1]), st["name"] + ("" if st["line"] == "U" else " (high)"), 18, col, "mm", BG)
    # ---- the line off the map to the west
    q = P(X_RANGE[0], -105)
    dr.polygon([(q[0] + 2, q[1]), (q[0] + 22, q[1] - 10), (q[0] + 22, q[1] + 10)], fill=U_COL)
    text(dr, (q[0] + 30, q[1] - 150), "U: 2.9 km on the yard viaduct to HARBOUR (Mail Yard, x -3545; phase U_WEST, dashed there)", 15, U_COL, "la", BG)
    # ---- the casino curve inset
    inset(img, d, built)
    # ---- the legend
    lx, ly = 70, 1205
    items = [(U_COL, "UNDERLINE (L2, rail 80.25), phase 1 solid"), (H_COL, "HOCHBAHN (L4 deck 262.4), phase 1 solid; later phases dashed"),
             (PIER, "piers (kept arcade piers, new piers)"), (HATCH, "reserved zones (RESERVATIONS.md), tested by rail_check.gd")]
    for i, (c, s) in enumerate(items):
        x = lx + i * 560
        dr.rectangle([x, ly - 6, x + 36, ly + 6], fill=c)
        text(dr, (x + 46, ly), s, 15, TXT, "lm")
    # ---- the train graph
    graph(img, d)
    img.save(out_path)
    print("written", out_path)


def inset(img, d, built):
    dr = ImageDraw.Draw(img)
    box = (1500, 130, 2320, 700)
    xr, dr_ = (-40.0, 170.0), (-25.0, 120.0)
    s = min((box[2] - box[0]) / (xr[1] - xr[0]), (box[3] - box[1] - 40) / (dr_[1] - dr_[0]))

    def Q(x, dd):
        return (box[0] + (x - xr[0]) * s, box[1] + 40 + (dr_[1] - dd) * s)

    dr.rectangle(box, fill="#0e161c", outline=TEAL, width=2)
    text(dr, (box[0] + 12, box[1] + 10), "INSET: the casino curve (1 px = %.2f m): deck edges, piers, the getaway car's line" % (1 / s), 17, HOT)
    for c in range(-1, 3):
        for r in range(1, 4):
            x0, d0, x1, d1 = G.lot_rect(c + 3, r)
            a, b = Q(x0, d1), Q(x1, d0)
            a = (max(a[0], box[0]), max(a[1], box[1] + 40))
            b = (min(b[0], box[2]), min(b[1], box[3]))
            if a[0] < b[0] and a[1] < b[1]:
                dr.rectangle([a, b], fill=LOTFILL, outline=LOTLINE)
    for z in d["zones"]:
        if z["id"] in ("G-box", "G-strip", "G1-span", "G6-corner", "G5-casino-face", "PLAZA-walkway", "PLAZA-corner", "G7-crossing") and z["poly"]:
            poly = [Q(*p) for p in z["poly"]]
            poly = [(min(max(p[0], box[0]), box[2]), min(max(p[1], box[1] + 40), box[3])) for p in poly]
            hatch(dr, poly, HATCH, 10, 1)
    for p in d["piers"]:
        poly = [Q(*q) for q in p["poly"]]
        if all(box[0] <= q[0] <= box[2] and box[1] + 40 <= q[1] <= box[3] for q in poly):
            dr.polygon(poly, fill=PIER, outline=PIER)
    clipbox = (box[0], box[1] + 40, box[2], box[3])
    g = d["geometry"]["H"]
    for side in ("left", "right"):
        pts = [Q(*q) for q in g[side]]
        pts = [p for p in pts if clipbox[0] <= p[0] <= clipbox[2] and clipbox[1] <= p[1] <= clipbox[3]]
        if len(pts) > 1:
            dr.line(pts, fill="#a07a4a", width=2)
    draw_track(dr, g, built, Q, 3, H_COL, clip=clipbox)
    car = [Q(*p) for p in d["car_line"]]
    dashed(dr, car, CAR, 3, 10, 6)
    text(dr, (car[-1][0] + 8, car[-1][1] - 4), "car", 15, CAR, "lm")
    n = d["numbers"]
    for k, p in enumerate(n["pier3_corners"]):
        pass
    c3 = [Q(*p) for p in n["pier3_corners"]]
    dr.polygon(c3, outline="#ffffff")
    text(dr, (c3[2][0] + 10, c3[2][1] - 6), "pier 3' (front arc %.2f..%.2f m from pier 2)" % tuple(n["pier3_arc"]), 14, TXT, "lm", "#0e161c")
    sw = Q(*n["switch"])
    dr.ellipse([sw[0] - 5, sw[1] - 5, sw[0] + 5, sw[1] + 5], outline=H_COL, width=2)
    text(dr, (sw[0] - 10, sw[1] + 16), "COURIER south switch (149.60, 70.32)", 14, H_COL, "rm", "#0e161c")
    text(dr, (box[0] + 12, box[3] - 14), "R 125 front face, track R 127.60; joining arc R 55.01; G-box, G-strip, G1, G6, G7, PLAZA zones hatched", 14, DIM, "lm")


def graph(img, d):
    dr = ImageDraw.Draw(img)
    rows = d["hour"]["rows"]
    t0 = d["hour"]["t0"]
    spm = d["clock"]["sec_per_min"]
    top, bot = 1300, 1920
    text(dr, (60, top - 6), "ONE GAME HOUR 22:00 - 23:00 (%d real s at %.0f s per game minute): each set's nose against its place on the line" % (int(60 * spm), spm), 20, HOT)
    panels = [("U", (70, top + 30, 1180, bot - 30), (-660.0, 900.0), "UNDERLINE: x of the nose (m); VESPER -225, STATION WEST 225, CENTRAL 826"),
              ("H", (1260, top + 30, 2340, bot - 30), (0.0, 560.0), "HOCHBAHN: chainage of the nose (m); VESPER 0..60, D4 loop 99..220, COURIER 480..541")]
    for line, b, yr, title in panels:
        dr.rectangle(b, fill="#0e161c", outline=TEAL)
        text(dr, (b[0], b[3] + 8), title, 15, DIM)
        for m in range(0, 61, 5):
            x = b[0] + (b[2] - b[0]) * m / 60.0
            dr.line([(x, b[1]), (x, b[3])], fill="#17242b" if m % 15 else "#24363f")
            if m % 15 == 0:
                text(dr, (x, b[1] - 4), "22:%02d" % m if m < 60 else "23:00", 13, DIM, "md")
        marks = [(-225, "VESPER"), (225, "WEST"), (826, "CENTRAL")] if line == "U" else [(30, "VESPER"), (160, "D4 loop"), (510, "COURIER")]
        for v, nm in marks:
            y = b[3] - (b[3] - b[1]) * (v - yr[0]) / (yr[1] - yr[0])
            dr.line([(b[0], y), (b[2], y)], fill="#24363f")
            text(dr, (b[0] + 6, y - 2), nm, 13, DIM, "ld")
        tracks = {}
        for r in rows:
            t, sid, ln, trk, c, x, dd, dr_dir, state, stn = r
            if ln != line:
                continue
            v = x if line == "U" else (c + (450.754 if trk == "H_COURIER_E" else 0.0))
            if line == "H" and trk == "H_D4_LOOP":
                v = c
            tracks.setdefault(sid, []).append((t, v))
        for sid, pts in tracks.items():
            col = SET_COLS.get(sid, TXT)
            seg = []
            last = None
            for t, v in pts:
                if v < yr[0] - 5 or v > yr[1] + 5:
                    if len(seg) > 1:
                        dr.line(seg, fill=col, width=2)
                    seg, last = [], None
                    continue
                x = b[0] + (b[2] - b[0]) * (t - t0) / (60.0 * spm)
                y = b[3] - (b[3] - b[1]) * (v - yr[0]) / (yr[1] - yr[0])
                if last is not None and t - last > 1.5:
                    if len(seg) > 1:
                        dr.line(seg, fill=col, width=2)
                    seg = []
                seg.append((x, y))
                last = t
            if len(seg) > 1:
                dr.line(seg, fill=col, width=2)
        lx = b[0] + 10
        for sid in sorted(tracks):
            col = SET_COLS.get(sid, TXT)
            dr.rectangle([lx, b[3] - 22, lx + 18, b[3] - 12], fill=col)
            text(dr, (lx + 24, b[3] - 17), sid, 13, col, "lm")
            lx += 24 + 12 * len(sid) + 20


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    main(sys.argv[1], sys.argv[2])
