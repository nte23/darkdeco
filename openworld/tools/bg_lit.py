#!/usr/bin/env python3
"""Warm lit share of whole frames (the lit-share rule of blank/tools/lit_share.py: a pixel is warm
lit when R > 150, G > 95, R - B > 60; the red sky fails G).

usage: python openworld/tools/bg_lit.py FRAME.png [FRAME.png ...]
"""
import sys
from PIL import Image


def share(path):
    """(warm lit %, bright %): warm = the lit-share rule; bright = any pixel brighter than the
    haze (max channel > 140) that is not the red sky (R - G < 30): warm and pale cool panes alike."""
    im = Image.open(path).convert("RGB")
    warm = bright = 0
    for r, g, b in im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata():
        if r > 150 and g > 95 and r - b > 60:
            warm += 1
        if max(r, g, b) > 140 and r - g < 30:
            bright += 1
    t = im.width * im.height
    return 100.0 * warm / t, 100.0 * bright / t


if __name__ == "__main__":
    for p in sys.argv[1:]:
        w, br = share(p)
        print("%-60s warm %.3f %%  bright %.3f %%" % (p, w, br))
