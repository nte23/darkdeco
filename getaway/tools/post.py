#!/usr/bin/env python3
"""Post a getaway frame or sheet into the folder the user keeps open (getaway/DESIGN.md section 9).

usage:
  python getaway/tools/post.py IMG OWNER "what it shows; what is still missing"

Writes C:/code/darkdeco/screenshots/getaway/OWNER_NN.png (the MAIN checkout's screenshots
folder, also when run from a worktree): the picture with the caption burned in on a dark bar
UNDER it (wrapped, the scene menu's font and colours). NN counts up per owner. Prints the path.
"""
import argparse
import glob
import os
import re
import textwrap

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
_norm = ROOT.replace("\\", "/")
MAIN = _norm.split("/.claude/worktrees/")[0] if "/.claude/worktrees/" in _norm else _norm
OUT = os.path.join(MAIN, "screenshots", "getaway")

BG = (11, 17, 22)          # #0b1116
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
    ap.add_argument("img")
    ap.add_argument("owner")
    ap.add_argument("caption")
    a = ap.parse_args()

    owner = re.sub(r"[^a-z0-9_]", "", a.owner.lower()) or "misc"
    os.makedirs(OUT, exist_ok=True)
    nums = [int(m.group(1)) for f in glob.glob(os.path.join(OUT, owner + "_*.png"))
            for m in [re.match(re.escape(owner) + r"_(\d+)\.png$", os.path.basename(f))] if m]
    n = max(nums, default=0) + 1

    im = Image.open(a.img).convert("RGB")
    w = im.width
    fs = max(15, min(22, w // 80))
    f_head = font(fs, True)
    f_body = font(fs)
    chars = max(40, int(w / (fs * 0.52)))
    lines = textwrap.wrap(a.caption, chars) or [""]
    line_h = int(fs * 1.45)
    bar = 14 + line_h * (len(lines) + 1) + 10
    out = Image.new("RGB", (w, im.height + bar), BG)
    out.paste(im, (0, 0))
    d = ImageDraw.Draw(out)
    d.line([(0, im.height), (w, im.height)], fill=FRAME, width=2)
    y = im.height + 12
    d.text((14, y), "THE GETAWAY   %s #%02d   (work in progress)" % (owner.upper(), n), fill=AMBER, font=f_head)
    y += line_h
    for l in lines:
        d.text((14, y), l, fill=INK, font=f_body)
        y += line_h
    path = os.path.join(OUT, "%s_%02d.png" % (owner, n))
    out.save(path)
    print(path)


if __name__ == "__main__":
    main()
