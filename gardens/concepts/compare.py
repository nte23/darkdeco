#!/usr/bin/env python3
"""compare.py -- the owner's reference and a render side by side, cropped to the same scale.

    python gardens/concepts/compare.py RENDER.png "u0,v0,u1,v1" "U0,V0,U1,V1" OUT.png [--h 520]

First box = the reference crop, second box = the render crop (frame px). Both are scaled to the
same output height, so cut boxes of a similar object size (e.g. a palm 40 m away is about 300 px
tall in the reference) to judge form, palette and edge quality next to each other.
"""
import argparse
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REF = os.path.join(os.path.dirname(HERE), "reference", "concept_user.png")


def side_by_side(render, ref_box, ren_box, out, h=520, ref=REF):
    a = Image.open(ref).convert("RGB").crop(ref_box)
    b = Image.open(render).convert("RGB").crop(ren_box)
    sa, sb = h / a.height, h / b.height
    a = a.resize((max(1, int(a.width * sa)), h), Image.LANCZOS)
    b = b.resize((max(1, int(b.width * sb)), h), Image.LANCZOS)
    im = Image.new("RGB", (a.width + b.width + 8, h + 18), (8, 10, 12))
    im.paste(a, (0, 18))
    im.paste(b, (a.width + 8, 18))
    d = ImageDraw.Draw(im)
    d.text((4, 3), "reference x%.2f" % sa, fill=(220, 180, 120))
    d.text((a.width + 12, 3), "render x%.2f" % sb, fill=(220, 180, 120))
    im.save(out)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("render")
    ap.add_argument("ref_box")
    ap.add_argument("ren_box")
    ap.add_argument("out")
    ap.add_argument("--h", type=int, default=520)
    a = ap.parse_args()
    box = lambda s: tuple(int(float(x)) for x in s.split(","))
    print(side_by_side(a.render, box(a.ref_box), box(a.ren_box), a.out, a.h))


if __name__ == "__main__":
    main()
