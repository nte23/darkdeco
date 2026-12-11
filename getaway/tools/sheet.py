#!/usr/bin/env python3
"""A contact sheet of the getaway across screen times (getaway/DESIGN.md section 6).

usage:
  python getaway/tools/sheet.py --times 0,3,6 | --from 26 --to 34 --n 12
                                [--cols 4] --out OUT.png [--title "..."] [--extra=--gw-...]
                                [--tile-w 556] [--owner OWNER] [--keep]

Renders every time as its own still (tools/shot.py through gwrender.py: hidden desktop, the
shared render cap, one render at a time), then lays them out in a grid; every tile is labelled
with t, s, beat, shot and set (read from the director's log line) and its render time. Frames and
logs go to screenshots/getaway_work/OWNER/sheet_<name>/ (OWNER default "misc"). Prints the sheet
path, the timings and any SCRIPT ERROR / Parse Error from getaway/ files.
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402

BG = (11, 17, 22)          # #0b1116, the scene menu's panel
INK = (185, 199, 201)      # #b9c7c9
AMBER = (242, 160, 78)     # #f2a04e
FRAME = (60, 87, 100)      # #3c5764


def font(sz, bold=False):
    for name in (("bahnschrift.ttf", "GOTHICB.TTF", "arialbd.ttf") if bold else ("bahnschrift.ttf", "GOTHIC.TTF", "arial.ttf")):
        try:
            return ImageFont.truetype(name, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--times", default="")
    ap.add_argument("--from", dest="t_from", type=float, default=None)
    ap.add_argument("--to", dest="t_to", type=float, default=None)
    ap.add_argument("--n", type=int, default=12)
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--out", required=True)
    ap.add_argument("--title", default="")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--tile-w", type=int, default=556)
    ap.add_argument("--owner", default="misc")
    ap.add_argument("--timeout", type=float, default=480)
    a = ap.parse_args()

    if a.times:
        times = [float(x) for x in a.times.split(",") if x.strip()]
    elif a.t_from is not None and a.t_to is not None:
        n = max(a.n, 1)
        times = [a.t_from + (a.t_to - a.t_from) * i / max(n - 1, 1) for i in range(n)]
    else:
        ap.error("give --times or --from/--to")

    name = os.path.splitext(os.path.basename(a.out))[0]
    frame_dir = os.path.join(gwrender.work_dir(a.owner), "sheet_" + name)
    tiles = []
    total = 0.0
    errs = []
    for t in times:
        path = os.path.join(frame_dir, "t%06.2f.png" % t)
        r = gwrender.render(path, t, a.extra, a.timeout)
        total += r["seconds"]
        e = gwrender.getaway_errors(r["log"])
        errs += ["t %.2f: %s" % (t, x) for x in e]
        i = r["info"]
        print("t %6.2f  %5.1f s  %s  s %s beat %s shot %s set %s" % (t, r["seconds"], "ok" if r["ok"] else "NO FRAME",
              i.get("s", "?"), i.get("beat", "?"), i.get("shot", "?"), i.get("set", "?")))
        tiles.append((t, r, i))

    tw = a.tile_w
    th = int(round(tw * 941 / 1672))
    lab = 40
    pad = 8
    cols = max(1, min(a.cols, len(tiles)))
    rows = (len(tiles) + cols - 1) // cols
    head = 46 if a.title else 0
    W = pad + cols * (tw + pad)
    H = head + pad + rows * (th + lab + pad)
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    if a.title:
        d.text((pad + 2, 12), a.title, fill=AMBER, font=font(20, True))
    f1 = font(15, True)
    f2 = font(12)
    for k, (t, r, i) in enumerate(tiles):
        x = pad + (k % cols) * (tw + pad)
        y = head + pad + (k // cols) * (th + lab + pad)
        if r["ok"]:
            im = Image.open(r["path"]).convert("RGB").resize((tw, th), Image.LANCZOS)
            sheet.paste(im, (x, y))
        else:
            d.rectangle([x, y, x + tw - 1, y + th - 1], outline=FRAME)
            d.text((x + 10, y + 10), "no frame (see log)", fill=INK, font=f2)
        d.text((x + 2, y + th + 4), "t %.2f   s %s   %s" % (t, i.get("s", "?"), i.get("beat", "?")), fill=AMBER, font=f1)
        d.text((x + 2, y + th + 22), "shot %s   set %s   %.0f s render" % (i.get("shot", "?"), i.get("set", "?"), r["seconds"]), fill=INK, font=f2)
    out = os.path.abspath(a.out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print(out)
    print("renders: %d, %.0f s in total" % (len(tiles), total))
    for e in errs:
        print("getaway error: " + e)


if __name__ == "__main__":
    main()
