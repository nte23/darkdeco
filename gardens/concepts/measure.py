#!/usr/bin/env python3
"""measure.py -- the objective gate for THE GARDENS concept paintings.

usage:
  python gardens/concepts/measure.py IMAGE.png [--profile place|hero] [--quiet]

Measures an image the same way the owner's reference (gardens/reference/concept_user.png) was
measured and prints PASS / FAIL per band. The bands are set round the reference's own numbers
(profile "place": a close view of terraces, like the reference) or loosened for a far
establishing view of the whole megastructure (profile "hero").

It checks palette and values only. It does NOT check form: after it passes you still judge the
frame by eye next to the reference (same painter? flat layers? verticals vertical?).
tools/style_check.py is the OLD city gate: the reference itself fails it (too warm, too bright,
green is off its palette), so it is not used for this place.
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REFERENCE = os.path.join(os.path.dirname(HERE), "reference", "concept_user.png")

# (low, high) per measure; None = no bound on that side. Reference values in the comments.
BANDS = {
    "place": {
        "warm": (5.0, 15.5),          # 12.0  warm light: windows, shops, lamps, uplit concrete
        "green": (2.5, 9.5),          # 5.5   foliage
        "red_low": (0.15, 2.2),       # 1.0   red / maroon below the sky zone: awnings, flowers
        "red_all": (2.0, 13.0),       # 7.2   mostly the sky
        "teal": (36.0, None),         # 54.6  slate / teal: haze, far towers, shadowed concrete
        "near_black": (3.5, 30.0),    # 6.0   luma < 0.09: the proscenium slab, deep shadow
        "median_luma": (0.13, 0.25),  # 0.217
        "bright": (2.0, 13.0),        # 10.7  luma > 0.40
        "edges_per_row": (55.0, None),  # 109  (middle half of the frame)
        "flat_tiles": (None, 14.0),   # 3.5   share of 48 px tiles with no edge at all
    },
    "hero": {
        "warm": (1.5, 10.0),
        "green": (0.6, 7.0),
        "red_low": (0.0, 1.6),
        "red_all": (3.0, 30.0),
        "teal": (40.0, None),
        "near_black": (6.0, 40.0),
        "median_luma": (0.11, 0.25),
        "bright": (0.5, 9.0),
        "edges_per_row": (40.0, None),
        "flat_tiles": (None, 24.0),
    },
}


def measure(path):
    a = np.asarray(Image.open(path).convert("RGB").resize((1672, 941), Image.LANCZOS)).astype(float) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
    mx, mn = a.max(-1), a.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    dd = np.maximum(mx - mn, 1e-6)
    hue = np.where(mx == r, ((g - b) / dd) % 6, np.where(mx == g, (b - r) / dd + 2, (r - g) / dd + 4)) * 60.0
    warm = (hue >= 18) & (hue <= 52) & (sat > 0.35) & (mx > 0.42)
    green = (hue > 52) & (hue <= 150) & (sat > 0.22) & (mx > 0.16)
    red = ((hue < 18) | (hue > 335)) & (sat > 0.30) & (mx > 0.20)
    teal = (hue > 150) & (hue <= 230) & (sat > 0.08)
    rows = np.arange(a.shape[0])[:, None]
    low = np.broadcast_to(rows >= 330, red.shape)
    mid = lum[:, 418:1254]
    tiles = [np.abs(np.diff(lum[v:v + 48, u:u + 48], axis=1)).max() * 255 < 3
             for v in range(0, 893, 48) for u in range(0, 1624, 48)]
    out = {
        "warm": 100 * warm.mean(),
        "green": 100 * green.mean(),
        "red_all": 100 * red.mean(),
        "red_low": 100 * (red & low).mean(),
        "teal": 100 * teal.mean(),
        "near_black": 100 * (lum < 0.09).mean(),
        "median_luma": float(np.median(lum)),
        "bright": 100 * (lum > 0.40).mean(),
        "edges_per_row": float((np.abs(np.diff(mid, axis=1)) * 255 > 6).sum(1).mean()),
        "flat_tiles": 100 * float(np.mean(tiles)),
    }
    vmap = [[int(round(100 * lum[rr * 188:(rr + 1) * 188, c * 209:(c + 1) * 209].mean())) for c in range(8)]
            for rr in range(5)]
    return out, vmap


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image")
    ap.add_argument("--profile", default="place", choices=sorted(BANDS))
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args()
    m, vmap = measure(a.image)
    ref, rmap = measure(REFERENCE) if os.path.exists(REFERENCE) else (None, None)
    ok = True
    print("GARDENS gate, profile %s: %s" % (a.profile, a.image))
    for k, (lo, hi) in BANDS[a.profile].items():
        v = m[k]
        good = (lo is None or v >= lo) and (hi is None or v <= hi)
        ok = ok and good
        band = "%s..%s" % ("" if lo is None else ("%g" % lo), "" if hi is None else ("%g" % hi))
        fmt = "%.3f" if k == "median_luma" else "%.1f"
        refs = "" if ref is None else ("   (reference " + fmt % ref[k] + ")")
        print("  %-4s %-14s %8s   band %-12s%s" % ("PASS" if good else "FAIL", k, fmt % v, band, refs))
    if not a.quiet:
        print("  value map 8x5 (mean luma x100)%s:" % ("        reference:" if rmap else ""))
        for i, row in enumerate(vmap):
            line = "    " + " ".join("%3d" % x for x in row)
            if rmap:
                line += "        " + " ".join("%3d" % x for x in rmap[i])
            print(line)
    print("RESULT: %s" % ("PASS" if ok else "FAIL"))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
