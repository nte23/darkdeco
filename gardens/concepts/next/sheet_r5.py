#!/usr/bin/env python3
"""sheet_r5.py -- round 5 three-width front sheet (railway off) from the renders in _work/next/ (numbers from
the round 5 validate logs). Writes _work/next/r5_front_sheet.png."""
import os
from PIL import Image, ImageDraw, ImageFont

O = "C:/code/darkdeco/screenshots/gardens/_work/next"
ROWS = [("compact", "base 536 x 536, summit 124 x 124, slopes 67.1", "guild hall 86 m, shell r 20, letters 15.5 m to 643.8"),
        ("mid", "base 683 x 610, summit 150 x 116, slopes 61.4 / 65.0", "guild hall 112 m, shell r 20, letters 16 m to 644.5"),
        ("broad", "base 813 x 703, summit 160 x 124, slopes 56.2 / 62.6", "guild hall 122 m, shell r 21, letters 16 m to 644.5")]
sw, sh = 836, 470
img = Image.new("RGB", (sw * 3 + 8, sh + 120), (12, 16, 20))
d = ImageDraw.Draw(img)
try:
    f0, f1, f2 = (ImageFont.truetype("arial.ttf", 17), ImageFont.truetype("arialbd.ttf", 22),
                  ImageFont.truetype("arial.ttf", 16))
except OSError:
    f0 = f1 = f2 = ImageFont.load_default()
d.text((10, 10), "THE SPIRAL, round 5: bare massing, front camera, railway OFF; broad blunt guild hall with door, shell "
       "and clock, corner 20 in a trench, summit garden; highest solid 619.5", fill=(220, 200, 160), font=f0)
for i, (p, a, b) in enumerate(ROWS):
    im = Image.open(os.path.join(O, "r5_front_%s.png" % p)).convert("RGB").resize((sw, sh), Image.LANCZOS)
    x = i * (sw + 4)
    img.paste(im, (x, 40))
    d.text((x + 10, 40 + sh + 8), p.upper(), fill=(240, 190, 110), font=f1)
    d.text((x + 10, 40 + sh + 38), a, fill=(200, 210, 212), font=f2)
    d.text((x + 10, 40 + sh + 60), b, fill=(200, 210, 212), font=f2)
path = os.path.join(O, "r5_front_sheet.png")
img.save(path)
print(path)
