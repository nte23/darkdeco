#!/usr/bin/env python3
"""Render the fixed background-tower views (bg_poses.json) of scene openworld.

usage: python openworld/tools/bg_views.py OUTDIR [--only v1_start,v3_canyon_east] [--verbose]
Each frame goes through tools/shot.py (hidden desktop), labels off. Waits while more than 8
Godot processes run (max 5 minutes per frame). Writes OUTDIR/<view>.png and OUTDIR/<view>.log.
"""
import argparse
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))


def godot_count():
    try:
        out = subprocess.run(["tasklist"], capture_output=True, text=True).stdout
        return sum(1 for l in out.splitlines() if "godot" in l.lower())
    except Exception:
        return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("outdir")
    ap.add_argument("--only", default="")
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    poses = json.load(open(os.path.join(HERE, "bg_poses.json")))
    only = [s for s in a.only.split(",") if s]
    os.makedirs(a.outdir, exist_ok=True)
    for name, pose in poses.items():
        if name.startswith("_") or (only and name not in only):
            continue
        t0 = time.time()
        while godot_count() > 8 and time.time() - t0 < 300:
            time.sleep(20)
        out = os.path.join(a.outdir, name + ".png")
        cmd = [sys.executable, os.path.join(ROOT, "tools", "shot.py"), out, "--scene", "openworld",
               "--extra=--pose=" + pose, "--extra=--ow-labels=0", "--verbose", "--timeout", "400"] + ["--extra=" + e for e in a.extra]
        r = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
        log = r.stdout + r.stderr
        open(os.path.join(a.outdir, name + ".log"), "w").write(log)
        reb = [l for l in log.splitlines() if "[openworld] rebuild" in l]
        errs = [l for l in log.splitlines() if ("ERROR" in l or "WARNING" in l)]
        print(name, "ok" if os.path.exists(out) else "MISSING", reb[:1], "errors/warnings:", len(errs), flush=True)


if __name__ == "__main__":
    main()
