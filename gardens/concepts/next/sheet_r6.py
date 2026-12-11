#!/usr/bin/env python3
"""sheet_r6.py -- round 6 three-width front sheet (railway off, bare massing) from the renders in _work/next/
(numbers from the round 6 validate runs). Writes _work/next/spiral3_r6_front_sheet.png."""
import os
from PIL import Image, ImageDraw, ImageFont

O = "C:/code/darkdeco/screenshots/gardens/_work/next"
ROWS = [("compact", "base 536 x 536, summit 124 x 124, slopes 67.1",
         "guild hall 86 m, door 12 x 20 (18 steps), letters 12.1 m to 634.6"),
        ("mid", "base 683 x 610, summit 150 x 116, slopes 61.4 / 65.0",
         "guild hall 112 m, door 12 x 22 (36 steps), letters 16 m to 641.5"),
        ("broad", "base 813 x 703, summit 160 x 124, slopes 56.2 / 62.6",
         "guild hall 122 m, door 12 x 22 (36 steps), letters 16 m to 641.5")]
sw, sh = 836, 470
img = Image.new("RGB", (sw * 3 + 8, sh + 120), (12, 16, 20))
d = ImageDraw.Draw(img)
try:
    f0, f1, f2 = (ImageFont.truetype("arial.ttf", 17), ImageFont.truetype("arialbd.ttf", 22),
                  ImageFont.truetype("arial.ttf", 16))
except OSError:
    f0 = f1 = f2 = ImageFont.load_default()
d.text((10, 10), "THE SPIRAL, round 6: bare massing, front camera, railway OFF; footbridge pier on nothing removed "
       "(deep end arch), rails as solid pieces, higher guild podium and 22 m door, roof at the 625 cap",
       fill=(220, 200, 160), font=f0)
for i, (p, a, b) in enumerate(ROWS):
    im = Image.open(os.path.join(O, "r6_front_%s.png" % p)).convert("RGB").resize((sw, sh), Image.LANCZOS)
    x = i * (sw + 4)
    img.paste(im, (x, 40))
    d.text((x + 10, 40 + sh + 8), p.upper(), fill=(240, 190, 110), font=f1)
    d.text((x + 10, 40 + sh + 38), a, fill=(200, 210, 212), font=f2)
    d.text((x + 10, 40 + sh + 60), b, fill=(200, 210, 212), font=f2)
path = os.path.join(O, "spiral3_r6_front_sheet.png")
img.save(path)
print(path)
