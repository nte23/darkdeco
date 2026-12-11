#!/usr/bin/env python3
"""Live frames of the getaway (getaway/DESIGN.md section 6): ONE fixed-step live run
(--gw-live) from --from, saving a PNG at each --at time (--gw-snap), optionally with keys held
(--keys W@52.3-54.2,F@12.9: pressed at the first time, released at the second), then one
labelled sheet of them.

usage:
  python getaway/tools/live.py --from 50 --at 50,51,51.9,52,52.5,54 [--keys W@52.3-54.2]
        [--city flight] [--step 0.016667] [--owner spine] [--name live] [--cols 4]
        [--title "..."] [--extra=--gw-...] [--timeout S]

The frames go to screenshots/getaway_work/OWNER/NAME_t<T>.png, the sheet to
screenshots/getaway_work/OWNER/NAME_sheet.png (prints its path). t of a frame is exact (the
clock steps per physics tick); gates hold it like in play (add --extra=--gw-auto to let them
open after 1 s).
"""
import argparse
import os
import re
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402
from sheet import font, BG, AMBER, INK, FRAME  # noqa: E402

SNAP_RE = re.compile(r"SHOT_SAVED (\S+) \d+x\d+ err=\d+ \(live t ([-\d.]+), tick (\d+), phase (\S+), idle ([-\d.]+)\)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--from", dest="t_from", type=float, required=True)
    ap.add_argument("--at", required=True)
    ap.add_argument("--keys", default="")
    ap.add_argument("--city", default="flight")
    ap.add_argument("--step", type=float, default=1.0 / 60.0)
    ap.add_argument("--owner", default="misc")
    ap.add_argument("--name", default="live")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--tile-w", type=int, default=560)
    ap.add_argument("--title", default="")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=600)
    a = ap.parse_args()
    times = sorted(float(x) for x in a.at.split(","))
    last = times[-1]
    ticks = int(round((last - a.t_from) / a.step))
    out_dir = gwrender.work_dir(a.owner)
    main_png = os.path.join(out_dir, "%s_t%06.2f.png" % (a.name, last))
    base = os.path.join(out_dir, a.name)
    extra = ["--gw-live=%.6f" % a.step, "--gw-from=%.4f" % a.t_from, "--gw-city=" + a.city]
    snaps = [t for t in times[:-1]]
    if snaps:
        extra.append("--gw-snap=" + ",".join("%.4f" % t for t in snaps))
    if a.keys:
        extra.append("--gw-keys=" + a.keys)
    extra += a.extra
    # the snaps are named after the main PNG's base: point it at NAME so they read NAME_t<T>.png
    r = gwrender.render(base + ".png", a.t_from, extra, a.timeout, frames=ticks)
    saved = {}
    for m in SNAP_RE.finditer(r["log"]):
        saved[os.path.normcase(os.path.abspath(m.group(1)))] = m.groups()
    for e in gwrender.getaway_errors(r["log"]):
        print("getaway error: " + e)
    tiles = []
    for t in times:
        p = base + ".png" if t == last else "%s_t%06.2f.png" % (base, t)
        g = saved.get(os.path.normcase(os.path.abspath(p)))
        if t == last and os.path.exists(p):
            os.replace(p, main_png)
            p = main_png
        tiles.append((t, p if os.path.exists(p) else "", g))
        print("t %6.2f  %s  %s" % (t, p if os.path.exists(p) else "NO FRAME", "phase %s, tick %s, live t %s" % (g[3], g[2], g[1]) if g else ""))
    print("render %.0f s" % r["seconds"])

    tw = a.tile_w
    th = int(round(tw * 941 / 1672))
    lab, pad = 26, 8
    cols = max(1, min(a.cols, len(tiles)))
    rows = (len(tiles) + cols - 1) // cols
    head = 46 if a.title else 0
    sheet = Image.new("RGB", (pad + cols * (tw + pad), head + pad + rows * (th + lab + pad)), BG)
    d = ImageDraw.Draw(sheet)
    if a.title:
        d.text((pad + 2, 12), a.title, fill=AMBER, font=font(20, True))
    for k, (t, p, g) in enumerate(tiles):
        x = pad + (k % cols) * (tw + pad)
        y = head + pad + (k // cols) * (th + lab + pad)
        if p:
            sheet.paste(Image.open(p).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y))
        else:
            d.rectangle([x, y, x + tw - 1, y + th - 1], outline=FRAME)
        d.text((x + 2, y + th + 4), "t %.2f   %s" % (t, ("phase " + g[3]) if g else "no frame"), fill=AMBER, font=font(15, True))
    out = base + "_sheet.png"
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    main()
