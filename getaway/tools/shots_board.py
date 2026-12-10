#!/usr/bin/env python3
"""THE BOARD (owner: shots): every shot of getaway/timeline.gd rendered from the real scene with
the stand-in car on the real route, composed into two storyboard sheets (the hall; outside).

usage:
  python getaway/tools/shots_board.py [--sheet 1|2|both] [--only S07,S08] [--reuse]
                                     [--mods car,cast,fx,ext,ui,res://getaway/mood.gd]
                                     [--hole] [--extra=--gw-...] [--out DIR]

Every shot is rendered at its middle; shots of 2.3 s or more also near their start and end.
Hall shots render with --gw-set=hall, city shots with the --gw-city of CITY below (tower where the
frame shows only the tower, full where the viaduct, the canyon towers or MERIDIAN are seen).
--hole renders the hall shots again with --gap-color=#ff00ff --hide=backstop (the hole test of
DESIGN.md section 10) into a third sheet and prints the share of magenta per tile.
--reuse keeps frames that exist. Frames and logs: screenshots/getaway_work/shots/board/.
Tile labels: shot id, its time span, the frame's t, one line of what happens.
Prints every SCRIPT ERROR / Parse Error from getaway/ files.
"""
import argparse
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402
import shots_events as SE  # noqa: E402

BG = (11, 17, 22)
INK = (185, 199, 201)
AMBER = (242, 160, 78)
DIM = (110, 128, 134)
MAGENTA = (255, 0, 255)

## what each shot shows (one line on its tile)
LINE = {
    "S01": "the table view: the high table, the felt the warm focus",
    "S02": "long lens west: the house men at the head of the stairs",
    "S03": "close, under his eye line: he looks up",
    "S04": "the high crane: he runs for the car on its plinth",
    "S05": "low behind the slots: he runs past, the gambler turns",
    "S06": "low hero at the car: its tail to us, he vaults in",
    "S07": "the car close, he sits in it: F · Motor starten waits here",
    "S08": "THE concept frame: lamps on, the car lifts; W · Gas geben waits here",
    "S09": "the charge from behind the plinth; E · Hochziehen",
    "S10": "low by the slots: it leaps into the picture over the dais",
    "S11": "profile across the table, slow: the apex under the chandelier",
    "S12": "high behind the chandelier: down and away through the arch",
    "S13": "chase across the far zone (heading only): the window ahead",
    "S14": "the keyhole reverse: the lamps come at us",
    "S15": "MATCH A: behind the car, the window; cut on the glass",
    "S16": "MATCH B: outside, the same window on the same pixels",
    "S17": "low beside the rail: it comes over the terrace",
    "S18": "the wide painting: the tower, a speck at the window; the title",
    "S19": "BRINK: side-on from the west, over the rail, it tips",
    "S20": "DROP: held over the terrace edge, it falls away down the face",
    "S21": "NOSE1: from ahead of the nose back up at him, the red sky",
    "S22": "FALL1: over his shoulder down the fall, tooth 1; D · Ausweichen",
    "S23": "LEDGE: the stepped pier heads in profile, the clock tower",
    "S24": "FALL2: down the fall again, tooth 2; D · Ausweichen",
    "S25": "NOSE2: from the nose, dodge 2; E · Abfangen, the pull-out begins",
    "S26": "the pull-up chase: the world swings round the car",
    "S27": "SCENE 1: the car through opening 2 under the train",
    "S28": "the hand-over: into the speeder's own chase camera",
}
## --gw-city per city shot
CITY = {
    "S16": "tower", "S17": "tower", "S18": "full", "S19": "full", "S20": "tower", "S21": "full",
    "S22": "tower", "S23": "full", "S24": "tower", "S25": "full", "S26": "full", "S27": "full",
    "S28": "full",
}
LONG = 2.3
MODS = "car,cast,fx,ext,ui,res://getaway/mood.gd"


def font(sz, bold=False):
    for name in (("bahnschrift.ttf", "arialbd.ttf") if bold else ("bahnschrift.ttf", "arial.ttf")):
        try:
            return ImageFont.truetype(name, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def shot_list():
    text = SE.tl_text()
    th = SE.scalar(text, "T_HANDOVER")
    shots = [(c[0], float(c[1]), c[2]) for c, _ in SE.rows(text, "SHOTS")]
    out = []
    for i, (sid, t0, st) in enumerate(shots):
        t1 = shots[i + 1][1] if i + 1 < len(shots) else th
        times = [round((t0 + t1) * 0.5, 3)]
        if t1 - t0 >= LONG:
            times = [round(t0 + 0.2, 3), times[0], round(t1 - 0.2, 3)]
        out.append({"id": sid, "t0": t0, "t1": t1, "set": st, "times": times})
    return out


def render_tile(sh, t, out_dir, mods, extra, reuse, hole=False):
    name = "%s_t%06.2f%s.png" % (sh["id"], t, "_hole" if hole else "")
    path = os.path.join(out_dir, name)
    if reuse and os.path.exists(path):
        return path, None
    ex = ["--gw-mods=" + mods] + list(extra)
    if sh["set"] == "hall":
        ex.append("--gw-set=hall")
    else:
        ex.append("--gw-city=" + CITY.get(sh["id"], "full"))
    if hole:
        ex += ["--gap-color=#ff00ff", "--hide=backstop", "--gw-set=hall"]
    r = gwrender.render(path, t, ex)
    errs = gwrender.getaway_errors(r["log"])
    print("%s %s  %.1f s%s" % ("ok " if r["ok"] else "NO ", path, r["seconds"], "" if r["ok"] else " (see .log)"))
    for e in errs:
        print("   getaway error: " + e)
    return (path if r["ok"] else None), r


def magenta_share(path):
    im = Image.open(path).convert("RGB").resize((418, 235))
    px = im.getdata()
    n = sum(1 for p in px if p[0] > 220 and p[2] > 220 and p[1] < 60)
    return n / float(len(px))


def sheet(tiles, title, sub, out_png, cols=4, tw=556):
    th = int(tw * 941 / 1672)
    lab = 50
    pad = 10
    rows = (len(tiles) + cols - 1) // cols
    W = cols * tw + (cols + 1) * pad
    H = 70 + rows * (th + lab + pad) + pad
    img = Image.new("RGB", (W, H), BG)
    dr = ImageDraw.Draw(img)
    dr.text((pad, 10), title, fill=AMBER, font=font(22, True))
    dr.text((pad, 40), sub, fill=INK, font=font(14))
    f1 = font(14, True)
    f2 = font(12)
    for i, tl in enumerate(tiles):
        x = pad + (i % cols) * (tw + pad)
        y = 70 + (i // cols) * (th + lab + pad)
        if tl["png"] and os.path.exists(tl["png"]):
            img.paste(Image.open(tl["png"]).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y))
        else:
            dr.rectangle([x, y, x + tw, y + th], outline=DIM)
            dr.text((x + 10, y + 10), "no frame", fill=DIM, font=f2)
        dr.text((x, y + th + 4), "%s   %.2f - %.2f s   (frame t %.2f)%s" % (tl["id"], tl["t0"], tl["t1"], tl["t"], tl.get("tag", "")), fill=AMBER, font=f1)
        dr.text((x, y + th + 24), tl["line"], fill=INK, font=f2)
    img.save(out_png)
    print("SHEET " + out_png)


def main():
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet", default="both", choices=["1", "2", "both"])
    ap.add_argument("--only", default="")
    ap.add_argument("--reuse", action="store_true")
    ap.add_argument("--mods", default=MODS)
    ap.add_argument("--hole", action="store_true")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--out", default="")
    ap.add_argument("--mid-only", action="store_true", help="one frame per shot (the middle)")
    a = ap.parse_args()
    out_dir = a.out or os.path.join(gwrender.work_dir("shots"), "board")
    os.makedirs(out_dir, exist_ok=True)
    only = set(x for x in a.only.split(",") if x)
    shots = shot_list()
    groups = {"1": [s for s in shots if s["set"] == "hall"], "2": [s for s in shots if s["set"] != "hall"]}
    for key in (["1", "2"] if a.sheet == "both" else [a.sheet]):
        tiles = []
        holes = []
        for sh in groups[key]:
            if only and sh["id"] not in only:
                continue
            times = [sh["times"][len(sh["times"]) // 2]] if a.mid_only else sh["times"]
            for t in times:
                png, _ = render_tile(sh, t, out_dir, a.mods, a.extra, a.reuse)
                tiles.append({"id": sh["id"], "t0": sh["t0"], "t1": sh["t1"], "t": t, "line": LINE.get(sh["id"], ""), "png": png})
                if a.hole and sh["set"] == "hall":
                    hp, _ = render_tile(sh, t, out_dir, a.mods, a.extra, a.reuse, hole=True)
                    share = magenta_share(hp) if hp else -1
                    print("   hole %s t %.2f: magenta %.4f" % (sh["id"], t, share))
                    holes.append({"id": sh["id"], "t0": sh["t0"], "t1": sh["t1"], "t": t, "png": hp,
                                  "line": "magenta = unbuilt: %.2f %% of the frame" % (share * 100.0), "tag": "  HOLE TEST"})
        if not tiles:
            continue
        name = "board_%s%s.png" % (key, "_part" if only else "")
        if key == "1":
            sheet(tiles, "SHOTS v1, sheet 1 of 2: the hall (t 0 - 26.5)",
                  "Every camera in the real scene with the stand-in car on the real route (getaway/path.gd). People do not act yet; the car is a stand-in.",
                  os.path.join(out_dir, name))
        else:
            sheet(tiles, "SHOTS v1, sheet 2 of 2: outside (t 26.5 - 52)",
                  "Every camera in the real city with the stand-in car on the real route: the dive with the wall on the car's left, the pull-out through viaduct opening 2.",
                  os.path.join(out_dir, name))
        if holes:
            sheet(holes, "SHOTS v1: hole test of the hall shots (--gap-color=#ff00ff --hide=backstop)",
                  "Magenta = nothing built there. What the hall set must close is listed in getaway/notes/shots.md.",
                  os.path.join(out_dir, "board_hole%s.png" % ("_part" if only else "")))


if __name__ == "__main__":
    main()
