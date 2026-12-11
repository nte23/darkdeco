"""one sheet of the round-4 walk drawings: band section, well section, lap plan, front mid, front broad"""
import os
from PIL import Image, ImageDraw, ImageFont

D = "C:/code/darkdeco/screenshots/gardens/_work/next"
cells = [("walk_band_section_mid_band_S5.png", "band section (mid, band_S5, S4 to S8): both lanes"),
         ("walk_well_section_mid_C.png", "palm well C (mid): section through the west lane"),
         ("walk_lap_plan_mid_lap2.png", "mid lap 2 plan: green public, grey private, blue bands"),
         ("spiral3_front_mid.png", "front view, mid (bare massing)"),
         ("spiral3_front_broad.png", "front view, broad (bare massing)")]
W = 3300
top_h = 1000
bot_h = 940
sheet = Image.new("RGB", (W, top_h * 2 + 2 * 40 + 60), (245, 245, 242))
dr = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arial.ttf", 26)
except OSError:
    font = ImageFont.load_default()
dr.text((20, 15), "THE GARDENS round 4 (step 1): stair bands as real stairs, public and private ledges, real palm wells",
        fill=(20, 20, 20), font=font)


def paste(name, label, x, y, w, h):
    im = Image.open(os.path.join(D, name)).convert("RGB")
    im.thumbnail((w, h), Image.LANCZOS)
    sheet.paste(im, (x, y + 36))
    dr.text((x, y + 4), label, fill=(40, 40, 40), font=font)


paste(cells[0][0], cells[0][1], 0, 60, 1500, top_h)
paste(cells[1][0], cells[1][1], 1510, 60, 900, top_h)
paste(cells[2][0], cells[2][1], 2380, 60, 920, top_h)
paste(cells[3][0], cells[3][1], 0, 60 + top_h + 40, 1640, bot_h)
paste(cells[4][0], cells[4][1], 1650, 60 + top_h + 40, 1640, bot_h)
out = os.path.join(D, "spiral3_walk_sheet.png")
sheet.save(out)
print(out)
