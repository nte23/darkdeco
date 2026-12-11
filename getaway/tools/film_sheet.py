#!/usr/bin/env python3
"""A contact sheet from the frames of a film that getaway/tools/movie.py has already rendered:
no render, no Godot, it only reads the saved JPGs (getaway/DESIGN.md section 6).

usage:
  python getaway/tools/film_sheet.py --name preview --list
        (prints every shot with its frame range and screen times; nothing is written)
  python getaway/tools/film_sheet.py --name preview --shots [--cols 6]
        (one tile per shot: the frame in the middle of the shot)
  python getaway/tools/film_sheet.py --name preview --at 12.9,13.0,13.2,13.6
        (the first frame at or after each screen time t)
  python getaway/tools/film_sheet.py --name preview --from 26.4 --to 28.0 [--every 2 | --n 16]
        (a strip: every Nth frame of the stretch, or N frames spread evenly over it)
  python getaway/tools/film_sheet.py --name preview --cut S16 [--around 6]
        (the frames on both sides of the cut INTO that shot, every frame)
  python getaway/tools/film_sheet.py --name preview --frames 100-140:4,200,201
        (frames by their number)
Options: --cols N (default: as square as the count allows, at most 6), --tile-w PX (default 560),
--out PATH (default screenshots/getaway_work/OWNER/film_NAME_TAG.png), --owner X (default lead),
--title "..." (a line above the tiles), --crop u0,v0,u1,v1 (cut every frame to that box in frame
pixels first, for looking closely), --pair OTHER (two films side by side per tile: the same
screen time in NAME on the left and in OTHER on the right, for hit against miss).

The frames: screenshots/getaway_work/movie/NAME/f_NNNNN.jpg with index.txt (frame t s idle phase
shot; one row per frame, 25 per second of screen time unless the film was made otherwise). While
a gate holds, t stands still and idle runs: such frames share one t, address them with --frames
(--list names them). Every tile is labelled with its frame number, t, the shot and "held" while a
gate waits.
"""
import argparse
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402

BG = (11, 17, 22)
INK = (185, 199, 201)
AMBER = (242, 160, 78)


def font(sz):
    for name in ("bahnschrift.ttf", "GOTHIC.TTF", "arial.ttf"):
        try:
            return ImageFont.truetype(name, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def load_index(name):
    d = os.path.join(gwrender.work_dir("movie"), name)
    p = os.path.join(d, "index.txt")
    if not os.path.exists(p):
        print("film_sheet: no film named %s (no %s)" % (name, p))
        sys.exit(1)
    rows = []
    with open(p, encoding="utf-8") as f:
        next(f)
        for line in f:
            a = line.split()
            if len(a) < 5:
                continue
            rows.append({"n": int(a[0]), "t": float(a[1]), "s": float(a[2]), "idle": float(a[3]),
                         "phase": a[4], "shot": a[5] if len(a) > 5 else "",
                         "path": os.path.join(d, "f_%05d.jpg" % int(a[0]))})
    # idle is the whole wait so far: a frame is HELD (a gate waits) when idle grew since the last one
    for i, r in enumerate(rows):
        r["held"] = i > 0 and r["idle"] > rows[i - 1]["idle"] + 0.0005
    return rows


def shots_of(rows):
    out = []
    for r in rows:
        key = r["shot"] if r["phase"] == "script" else r["phase"]
        if not out or out[-1][0] != key:
            out.append([key, []])
        out[-1][1].append(r)
    return out


def first_at(rows, t):
    for r in rows:
        if r["t"] >= t - 1e-4:
            return r
    return rows[-1]


def label(r):
    s = "f %05d   t %.3f   %s" % (r["n"], r["t"], r["shot"] if r["phase"] == "script" else r["phase"])
    if r["held"]:
        s += "   held (idle %.2f)" % r["idle"]
    return s


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--name", default="preview")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--shots", action="store_true")
    ap.add_argument("--at", default="")
    ap.add_argument("--from", dest="t_from", type=float, default=None)
    ap.add_argument("--to", type=float, default=None)
    ap.add_argument("--every", type=int, default=0)
    ap.add_argument("--n", type=int, default=0)
    ap.add_argument("--cut", default="")
    ap.add_argument("--around", type=int, default=6)
    ap.add_argument("--frames", default="")
    ap.add_argument("--cols", type=int, default=0)
    ap.add_argument("--tile-w", type=int, default=560)
    ap.add_argument("--out", default="")
    ap.add_argument("--owner", default="lead")
    ap.add_argument("--title", default="")
    ap.add_argument("--crop", default="")
    ap.add_argument("--pair", default="")
    a = ap.parse_args()

    rows = load_index(a.name)
    by_n = {r["n"]: r for r in rows}
    groups = shots_of(rows)
    if a.list:
        print("film %s: %d frames, t %.3f .. %.3f" % (a.name, len(rows), rows[0]["t"], rows[-1]["t"]))
        for key, rs in groups:
            held = [r for r in rs if r["held"]]
            print("  %-6s frames %05d-%05d (%3d)  t %7.3f .. %7.3f%s" % (
                key, rs[0]["n"], rs[-1]["n"], len(rs), rs[0]["t"], rs[-1]["t"],
                "   (a gate holds frames %05d-%05d at t %.3f)" % (held[0]["n"], held[-1]["n"], held[0]["t"]) if held else ""))
        return

    pick = []
    tag = "sheet"
    if a.shots:
        pick = [rs[len(rs) // 2] for _, rs in groups]
        tag = "shots"
    elif a.at:
        pick = [first_at(rows, float(x)) for x in a.at.split(",") if x.strip()]
        tag = "at%s" % a.at.split(",")[0]
    elif a.cut:
        idx = next((i for i, g in enumerate(groups) if g[0] == a.cut), -1)
        if idx <= 0:
            print("film_sheet: no cut into %s in this film" % a.cut)
            sys.exit(1)
        n0 = groups[idx][1][0]["n"]
        pick = [by_n[n] for n in range(n0 - a.around, n0 + a.around) if n in by_n]
        tag = "cut%s" % a.cut
    elif a.frames:
        for part in a.frames.split(","):
            part = part.strip()
            if not part:
                continue
            step = 1
            if ":" in part:
                part, st = part.split(":")
                step = max(1, int(st))
            if "-" in part:
                lo, hi = part.split("-")
                pick += [by_n[n] for n in range(int(lo), int(hi) + 1, step) if n in by_n]
            elif int(part) in by_n:
                pick.append(by_n[int(part)])
        tag = "f%s" % a.frames.split(",")[0].replace(":", "x")
    elif a.t_from is not None:
        t1 = a.to if a.to is not None else rows[-1]["t"]
        span = [r for r in rows if a.t_from - 1e-4 <= r["t"] <= t1 + 1e-4]
        if a.n > 0 and len(span) > a.n:
            span = [span[int(round(i * (len(span) - 1) / float(a.n - 1)))] for i in range(a.n)] if a.n > 1 else span[:1]
        elif a.every > 1:
            span = span[::a.every]
        pick = span
        tag = "t%05.1f-%05.1f" % (a.t_from, t1)
    if not pick:
        print("film_sheet: nothing picked (see --help)")
        sys.exit(1)
    if len(pick) > 80:
        print("film_sheet: %d tiles picked, the sheet takes the first 80 (use --every or --n)" % len(pick))
        pick = pick[:80]

    other = load_index(a.pair) if a.pair else None
    crop = [int(x) for x in a.crop.split(",")] if a.crop else None

    def tile_img(r):
        im = Image.open(r["path"]).convert("RGB")
        if crop:
            im = im.crop(tuple(crop))
        return im

    first = tile_img(pick[0])
    tw = a.tile_w
    th = int(round(first.height * tw / float(first.width)))
    per = 2 if other else 1
    cols = a.cols or min(6 if per == 1 else 3, int(math.ceil(math.sqrt(len(pick)))))
    rws = int(math.ceil(len(pick) / float(cols)))
    fs = max(12, tw // 34)
    f = font(fs)
    lab = fs + 10
    gap = 6
    head = (fs + 18) if a.title else 0
    cw = tw * per + (4 if per == 2 else 0)
    W = cols * cw + (cols + 1) * gap
    H = head + rws * (th + lab) + (rws + 1) * gap
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    if a.title:
        d.text((gap + 2, 8), a.title, fill=AMBER, font=font(fs + 3))
    for i, r in enumerate(pick):
        x = gap + (i % cols) * (cw + gap)
        y = head + gap + (i // cols) * (th + lab + gap)
        sheet.paste(tile_img(r).resize((tw, th), Image.LANCZOS), (x, y))
        text = label(r)
        if other:
            o = first_at(other, r["t"])
            sheet.paste(tile_img(o).resize((tw, th), Image.LANCZOS), (x + tw + 4, y))
            text = "%s   |   %s: f %05d" % (text, a.pair, o["n"])
        d.text((x + 2, y + th + 3), text, fill=INK, font=f)
    out = a.out or os.path.join(gwrender.work_dir(a.owner), "film_%s_%s.png" % (a.name, tag))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    sheet.save(out)
    print(os.path.normpath(out))


if __name__ == "__main__":
    main()
