#!/usr/bin/env python3
"""The path strip (owner: path): the stand-in car on the route at the path's events, each tile with
its own plain check camera (a --gw-cam override), so that the car's place can be judged.

usage:
  python getaway/tools/path_sheet.py [--out OUT.png] [--only i,j,...] [--cols 4] [--title "..."] [--tail]

Story seconds are turned into screen times with the timeline's RATE as it is now
(getaway/tools/path_times.py does the same), so the tiles stay right while the shots owner retimes
the timeline. Modules off (--gw-mods=): the director's stand-in car, nothing else. Frames and logs:
screenshots/getaway_work/path/sheet_<name>/. Uses gwrender.py (hidden desktop, the render cap).
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402
import path_times  # noqa: E402
from sheet import font, BG, INK, AMBER, FRAME  # noqa: E402

# [label, story s, camera, city mode (None: hall)]
SIDE_HALL = "hall:7.7,2.4,-47,-90,0,520,836,560"       # between the east piers, looking west across the hop
ALONG_FAR = "hall:0,4.2,-72,0,0,1100,836,500"           # in the arch, looking north to the window
NEAR_WIN = "hall:-5.2,5.6,-140,20,0,1000,836,470"       # in the far zone, beside the recess, looking at the glass
TERRACE = "style:-47,483,-60,270,3"                     # east of the terrace, looking west: the car in profile
DIVE = "style:-128,%s,-30,62,0"                         # west of the dive, looking ENE across the face
PULL = "style:-30,252,20,345,0"                         # in the canyon south of the pull-out, looking north
SCENE1 = "style:0,249.2,137,0,0"                        # the reference painting: viaduct opening 2
EAST = "style:140,268,-12,268,0"                        # east of N2, looking west: the car comes at us
CRUISE = "style:200,284,-20,90,2"                       # behind the hand-over point, looking east

TILES = [
    ["rest on the display spot (entry camera)", 12.0, "hall:0,3.1,0,0,0,2600,1068,450", None],
    ["the charge (side, from the east bay)", 18.0, SIDE_HALL, None],
    ["take-off d 38.2", 18.56, SIDE_HALL, None],
    ["apex under the chandelier", 19.3267, SIDE_HALL, None],
    ["through the great arch", 20.25, ALONG_FAR.replace("-72", "-50").replace("4.2", "3.0"), None],
    ["far zone, back on the axis", 22.4, ALONG_FAR, None],
    ["just before the nose meets the glass", 24.58, NEAR_WIN, None],
    ["out over the terrace", 25.05, TERRACE, "tower"],
    ["over the balustrade (rail)", 25.4959, TERRACE, "tower"],
    ["the tip-over", 25.9159, TERRACE, "tower"],
    ["dodge 1 starts (y 440)", 27.9804, DIVE % "425", "tower"],
    ["the nose passes the y-400 head", 29.0112, DIVE % "395", "tower"],
    ["the nose passes the y-304 head", 31.13, DIVE % "300", "tower"],
    ["lowest point, bearing 109", 33.1044, PULL, "lite"],
    ["out of viaduct opening 2 (from the south)", 34.6068, "style:20,256,40,20,0", "lite"],
    ["past N2, banking left", 35.5, EAST, "lite"],
    ["the hand-over (196, 276, d 20)", 38.4568, "style:150,282,-46,112,0", "lite"],
    ["cruise, 2 s after the hand-over", 40.4568, CRUISE, "lite"],
]

# the tail over the planned high line (path2, 2026-12-10): viaduct -> 2 s after the hand-over
TAIL = [
    ["out of viaduct opening 2 (from the south)", 34.6068, "style:20,256,40,20,0", "lite"],
    ["the pull-up starts, past the first planned pier", 34.95, "style:50,255,40,0,0", "lite"],
    ["x 62, climbing 30 deg, banking left (from the south-west)", 35.2579, "style:40,262,32,35,0", "lite"],
    ["y 266, the hardest part of the climbing turn", 35.6, "style:74,266,45,0,0", "lite"],
    ["the roll from left to right (from the south)", 35.9, "style:75,274,18,20,0", "lite"],
    ["over N2's north-west corner, y 275 (from the west)", 36.1028, "style:40,282,-10,90,-4", "lite"],
    ["over the planned line's centre, x 98.5 (from the north)", 36.2813, "style:100,280,-40,180,-8", "lite"],
    ["back off the line, rolling out (from the east)", 36.6248, EAST, "lite"],
    ["the hand-over (196, 276, d 20)", 38.4568, "style:150,282,-46,112,0", "lite"],
    ["cruise, 2 s after the hand-over", 40.4568, CRUISE, "lite"],
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(gwrender.work_dir("path"), "path_strip.png"))
    ap.add_argument("--only", default="")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--tile-w", type=int, default=556)
    ap.add_argument("--reuse", action="store_true", help="keep frames that exist")
    ap.add_argument("--title", default="PATH: the real route with the stand-in car, plain check cameras")
    ap.add_argument("--tail", action="store_true", help="the tail tiles (viaduct to 2 s after the hand-over)")
    a = ap.parse_args()
    tiles_src = TAIL if a.tail else TILES
    tl = path_times.rate_keys(path_times.TIMELINE_GD, "RATE") or [(0.0, 1.0)]
    clock = path_times.Clock(tl)
    idx = [int(x) for x in a.only.split(",") if x.strip()] if a.only else list(range(len(tiles_src)))
    name = os.path.splitext(os.path.basename(a.out))[0]
    frame_dir = os.path.join(os.path.dirname(os.path.abspath(a.out)), "sheet_" + name)
    tiles = []
    for i in idx:
        label, s, cam, city = tiles_src[i]
        t = clock.t_of(s)
        extra = ["--gw-mods=", "--gw-cam=" + cam]
        if city:
            extra += ["--gw-set=city", "--gw-city=" + city]
        else:
            extra += ["--gw-set=hall"]
        path = os.path.join(frame_dir, "%02d_s%07.3f.png" % (i, s))
        if a.reuse and os.path.exists(path):
            r = {"ok": True, "path": path, "seconds": 0.0, "log": ""}
        else:
            r = gwrender.render(path, t, extra, timeout=600)
        errs = gwrender.getaway_errors(r["log"])
        print("%2d  s %7.3f  t %7.3f  %5.1f s  %s  %s" % (i, s, t, r["seconds"], "ok" if r["ok"] else "NO FRAME", label))
        for e in errs:
            print("    getaway error: " + e)
        tiles.append((i, label, s, t, cam, r))

    tw = a.tile_w
    th = int(round(tw * 941 / 1672))
    lab, pad = 40, 8
    cols = max(1, min(a.cols, len(tiles)))
    rows = (len(tiles) + cols - 1) // cols
    head = 46 if a.title else 0
    sheet = Image.new("RGB", (pad + cols * (tw + pad), head + pad + rows * (th + lab + pad)), BG)
    d = ImageDraw.Draw(sheet)
    if a.title:
        d.text((pad + 2, 12), a.title, fill=AMBER, font=font(20, True))
    f1, f2 = font(14, True), font(11)
    for k, (i, label, s, t, cam, r) in enumerate(tiles):
        x = pad + (k % cols) * (tw + pad)
        y = head + pad + (k // cols) * (th + lab + pad)
        if r["ok"]:
            sheet.paste(Image.open(r["path"]).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y))
        else:
            d.rectangle([x, y, x + tw - 1, y + th - 1], outline=FRAME)
        d.text((x + 2, y + th + 4), "s %.2f  %s" % (s, label), fill=AMBER, font=f1)
        d.text((x + 2, y + th + 22), "t %.2f (timeline now)   cam %s" % (t, cam), fill=INK, font=f2)
    out = os.path.abspath(a.out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    main()
