#!/usr/bin/env python3
"""Post a work-in-progress frame of a building scene into the folder the user keeps open.

usage:
  python blank/tools/post.py RENDER.png AGENT "what changed, what is still missing"

Writes screenshots/<scene>/<AGENT>_<NN>.png (NN counts up per agent): the render with a caption
bar on top. The scene is the name of the folder this tools/ folder sits in, so a copied
building folder posts to its own watch folder without edits. Prints the path written.
"""
import argparse
import glob
import os
import re

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = os.path.basename(os.path.dirname(HERE))   # "blank"; change if the scene name differs
OUT = os.path.join(ROOT, "screenshots", SCENE)
BAR = 34


def font(sz):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("render")
    ap.add_argument("agent")
    ap.add_argument("caption")
    a = ap.parse_args()

    agent = re.sub(r"[^a-z0-9_]", "", a.agent.lower()) or "agent"
    os.makedirs(OUT, exist_ok=True)
    nums = [int(m.group(1)) for f in glob.glob(os.path.join(OUT, agent + "_*.png"))
            for m in [re.match(re.escape(agent) + r"_(\d+)\.png$", os.path.basename(f))] if m]
    n = max(nums, default=0) + 1

    r = Image.open(a.render).convert("RGB")
    sheet = Image.new("RGB", (r.width, r.height + BAR), (10, 13, 16))
    d = ImageDraw.Draw(sheet)
    d.text((10, 8), "%s #%02d  (WIP)   |   %s" % (agent, n, a.caption), fill=(214, 168, 110), font=font(16))
    sheet.paste(r, (0, BAR))
    path = os.path.join(OUT, "%s_%02d.png" % (agent, n))
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
