#!/usr/bin/env python3
"""overview.py -- the four far views side by side (2 x 2) with their letters, for the concept sheet.

    python gardens/concepts/overview.py OUT.png A=path "THE GREAT STAIR" B=path "THE CLEFT" ...
"""
import sys

from PIL import Image, ImageDraw, ImageFont

W, H, GAP, BAR = 1672, 941, 14, 54


def font(sz, bold=False):
    for name in (("arialbd.ttf",) if bold else ()) + ("arial.ttf",):
        try:
            return ImageFont.truetype(name, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def main():
    out = sys.argv[1]
    items = []
    a = sys.argv[2:]
    for i in range(0, len(a), 2):
        letter, path = a[i].split("=", 1)
        items.append((letter, path, a[i + 1]))
    cols = 2
    rows = (len(items) + 1) // 2
    sheet = Image.new("RGB", (cols * W + (cols + 1) * GAP, rows * (H + BAR) + (rows + 1) * GAP), (12, 16, 20))
    d = ImageDraw.Draw(sheet)
    for i, (letter, path, name) in enumerate(items):
        x = GAP + (i % cols) * (W + GAP)
        y = GAP + (i // cols) * (H + BAR + GAP)
        d.rectangle([x, y, x + 54, y + BAR - 8], fill=(208, 142, 77))
        d.text((x + 15, y + 5), letter, fill=(16, 24, 29), font=font(34, True))
        d.text((x + 70, y + 7), name, fill=(246, 194, 122), font=font(30, True))
        try:
            im = Image.open(path).convert("RGB")
            if im.size != (W, H):
                im = im.resize((W, H), Image.LANCZOS)
            sheet.paste(im, (x, y + BAR))
        except Exception as e:
            d.text((x + 20, y + BAR + 20), "missing: %s (%s)" % (path, e), fill=(200, 120, 120), font=font(22))
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    main()
