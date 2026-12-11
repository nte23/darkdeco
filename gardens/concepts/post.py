#!/usr/bin/env python3
"""Post a concept frame of THE GARDENS into the folder the user keeps open.

usage:
  python gardens/concepts/post.py IMAGE.png WHO "caption: what it shows, what is still missing"
  python gardens/concepts/post.py IMAGE.png WHO "caption" --final      (no WIP mark)

Writes C:/code/darkdeco/screenshots/gardens/<WHO>_<NN>.png (NN counts up per WHO): the image with
a caption bar on top. The watch folder is in the MAIN checkout (git-ignored there), so every
session's frames land in one place. Prints the path written.
"""
import argparse
import glob
import os
import re

from PIL import Image, ImageDraw, ImageFont

OUT = r"C:/code/darkdeco/screenshots/gardens"
BAR = 34


def font(sz):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image")
    ap.add_argument("who")
    ap.add_argument("caption")
    ap.add_argument("--final", action="store_true")
    a = ap.parse_args()

    who = re.sub(r"[^a-z0-9_]", "", a.who.lower()) or "agent"
    os.makedirs(OUT, exist_ok=True)
    nums = [int(m.group(1)) for f in glob.glob(os.path.join(OUT, who + "_*.png"))
            for m in [re.match(re.escape(who) + r"_(\d+)\.png$", os.path.basename(f))] if m]
    n = max(nums, default=0) + 1

    r = Image.open(a.image).convert("RGB")
    sheet = Image.new("RGB", (r.width, r.height + BAR), (10, 13, 16))
    d = ImageDraw.Draw(sheet)
    mark = "" if a.final else "  (WIP)"
    d.text((10, 8), "%s #%02d%s   |   %s" % (who, n, mark, a.caption), fill=(214, 168, 110), font=font(16))
    sheet.paste(r, (0, BAR))
    path = os.path.join(OUT, "%s_%02d.png" % (who, n))
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
