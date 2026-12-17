#!/usr/bin/env python3
"""Render the character sheet (scene "charsheet") into one labeled image.

usage:
  python charsheet/sheet.py OUT.png --title "the detective" [--detail N] [--hat 0]
                            [--coat #hex] [--key x,y,z] [--skin #hex] [--brim K]

Renders through tools/shot.py (hidden desktop, never a visible Godot window): one long-lens
frame of the turnaround row and four head close-ups (front, 3/4, profile, back), then pastes them
into one sheet. Windows-only like tools/shot.py.
"""
import argparse
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOT = os.path.join(ROOT, "tools", "shot.py")
SPACING = 0.85
BG = (18, 21, 24)


def shot(out, cam, size, extra):
    cmd = [sys.executable, SHOT, out, "--scene", "charsheet", "--size", size, f"--extra=--cam={cam}"]
    cmd += [f"--extra={e}" for e in extra]
    p = subprocess.run(cmd, capture_output=True, text=True)
    bad = [l for l in p.stdout.splitlines() if any(k in l for k in ("ERROR", "Parse Error", "Invalid", "   at:", "WARNING"))]
    if bad:
        print("\n".join(bad[:30]))
    if p.returncode != 0 or not os.path.exists(out):
        print(p.stdout[-3000:])
        sys.exit(1)
    return Image.open(out).convert("RGB")


def font(sz):
    for name in ("segoeui.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(name, sz)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--title", default="")
    ap.add_argument("--detail", default="3")
    ap.add_argument("--hat", default="1")
    ap.add_argument("--coat", default="")
    ap.add_argument("--skin", default="")
    ap.add_argument("--key", default="")
    ap.add_argument("--brim", default="")
    ap.add_argument("--heads-only", action="store_true")
    a = ap.parse_args()
    extra = ["--sheet-turnaround", f"--sheet-detail={a.detail}", f"--sheet-hat={a.hat}"]
    if a.brim:
        extra.append(f"--sheet-brim={a.brim}")
    if a.coat:
        extra.append(f"--sheet-coat={a.coat}")
    if a.skin:
        extra.append(f"--sheet-skin={a.skin}")
    if a.key:
        extra.append(f"--sheet-key={a.key}")
    tmp = tempfile.mkdtemp(prefix="charsheet_")
    body = shot(os.path.join(tmp, "body.png"), "0,0.98,40,0,0,4.25", "1672x941", extra)
    body = body.crop((0, 130, 1672, 840))
    heads = []
    for i, name in enumerate(("front", "three-quarter", "profile", "back")):
        x = (i - 2.5) * SPACING
        # the head: 0.46 m of height on 760 px
        im = shot(os.path.join(tmp, f"head{i}.png"), f"{x},1.665,20,0,0,1.32", "1672x941", extra)
        heads.append((name, im.crop((365, 0, 1306, 941))))
    pad = 16
    hw = (1672 - pad * 5) // 4
    W = 1672
    H = 60 + body.height + pad + hw + 44
    out = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(out)
    d.text((pad, 14), a.title, fill=(214, 200, 176), font=font(28))
    out.paste(body, (0, 60))
    y = 60 + body.height + pad
    for i, (name, im) in enumerate(heads):
        x = pad + i * (hw + pad)
        out.paste(im.resize((hw, hw), Image.LANCZOS), (x, y))
        d.text((x + 4, y + hw + 8), name, fill=(150, 150, 150), font=font(20))
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    out.save(a.out)
    print(os.path.abspath(a.out))


if __name__ == "__main__":
    main()
