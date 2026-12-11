#!/usr/bin/env python3
"""The collision check of the hero car's route (owner: path; getaway/path_check.gd does the work).

usage:
  python getaway/tools/path_check.py [--city full|lite|tower] [--hall-only] [--out PNG]

One still of the getaway scene through tools/shot.py (hidden desktop, the shared render cap,
gwrender.py) with the module res://getaway/path_check.gd and the city built (default full: every
flight collider the speeder would meet). The module sweeps the route in the city (and the hall in
code) and prints its lines; this wrapper prints them, plus any SCRIPT ERROR / Parse Error from
getaway files, and exits 0 on "GETAWAY PATH PASS", 1 otherwise. --hall-only builds no city (fast:
the hall lines only; the last line is then FAIL because the outside is not checked). The full
Godot log lands next to the PNG (screenshots/getaway_work/path/check.log).
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--city", default="full", choices=["full", "lite", "tower"])
    ap.add_argument("--hall-only", action="store_true")
    ap.add_argument("--out", default=os.path.join(gwrender.work_dir("path"), "check.png"))
    a = ap.parse_args()
    extra = ["--gw-mods=res://getaway/path_check.gd"]
    if a.hall_only:
        extra += ["--gw-set=hall", "--gw-cam=hall:0,3.1,0,0,0,2600,1068,450"]
    else:
        extra += ["--gw-set=city", "--gw-city=" + a.city, "--gw-cam=style:0,249.2,137,0,0"]
    r = gwrender.render(a.out, 46.0, extra, timeout=1200, frames=40)
    lines = [l.rstrip() for l in r["log"].splitlines()]
    out = [l for l in lines if "[getaway-path]" in l or l.startswith("GETAWAY PATH")]
    for l in out:
        print(l)
    for e in gwrender.getaway_errors(r["log"]):
        print("getaway error: " + e)
    print("render %.0f s, log %s" % (r["seconds"], os.path.splitext(r["path"])[0] + ".log"))
    if not any(l.startswith("GETAWAY PATH") for l in out):
        print("GETAWAY PATH FAIL (the check did not run: see the log)")
        sys.exit(1)
    sys.exit(0 if any(l.startswith("GETAWAY PATH PASS") for l in out) else 1)


if __name__ == "__main__":
    main()
