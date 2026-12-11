#!/usr/bin/env python3
"""Stills of the getaway at screen times (getaway/DESIGN.md section 6).

usage:
  python getaway/tools/at.py 12.5 [26.6 ...] [--out DIR] [--name PREFIX] [--owner OWNER]
                             [--extra=--gw-...] [--timeout S]

Each time renders one frame through tools/shot.py (hidden desktop) after the shared render cap,
into DIR (default screenshots/getaway_work/OWNER/, OWNER default "misc") as PREFIX_t<T>.png with
the full Godot log beside it (.log). Prints per frame: the path, the render time, t / s / beat /
shot / set, and every SCRIPT ERROR / Parse Error line from getaway/ files.
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("times", nargs="+", type=float)
    ap.add_argument("--out", default="")
    ap.add_argument("--name", default="at")
    ap.add_argument("--owner", default="misc")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=480)
    a = ap.parse_args()
    out_dir = a.out or gwrender.work_dir(a.owner)
    bad = 0
    for t in a.times:
        path = os.path.join(out_dir, "%s_t%06.2f.png" % (a.name, t))
        r = gwrender.render(path, t, a.extra, a.timeout)
        i = r["info"]
        print("%s  %.1f s  t %s s %s beat %s shot %s set %s%s" % (
            path if r["ok"] else "NO FRAME " + path, r["seconds"], i.get("t", "?"), i.get("s", "?"),
            i.get("beat", "?"), i.get("shot", "?"), i.get("set", "?"), "" if r["ok"] else "  (see the .log)"))
        for e in gwrender.getaway_errors(r["log"]):
            print("   getaway error: " + e)
        if not r["ok"]:
            bad += 1
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
