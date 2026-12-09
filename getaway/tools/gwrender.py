#!/usr/bin/env python3
"""Shared helper of the getaway tools (at.py, sheet.py): one still of the getaway scene through
tools/shot.py (hidden desktop), with the shared render cap applied first.

Render cap (getaway/DESIGN.md section 6): before every render count the Godot processes with
tasklist; while more than CAP run, wait 20 s and look again; render anyway after 5 minutes.

render(out_png, t, extra=[...], timeout=...) -> dict(ok, path, seconds, log, info, errors)
  info   the director's first-frame line parsed: t, s, rate, beat, shot, set (or {})
  errors SCRIPT ERROR / Parse Error lines (all of them; getaway_errors() keeps the getaway ones)
The full Godot log is written next to the PNG as <name>.log.
"""
import os
import re
import subprocess
import sys
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(TOOLS))          # the worktree / checkout root
SHOT = os.path.join(ROOT, "tools", "shot.py")
CAP = 8
WAIT_S = 20
GIVE_UP_S = 300

INFO_RE = re.compile(r"\[getaway\] t (?P<t>[-\d.]+) s (?P<s>[-\d.]+) rate (?P<rate>[-\d.]+) beat (?P<beat>\S*) \([-\d.]+\) "
                     r"shot (?P<shot>\S*) \([-\d.]+ s\) set (?P<set>\S+)")


def godot_count():
    try:
        out = subprocess.run(["tasklist"], capture_output=True, text=True, errors="replace").stdout
    except Exception:
        return 0
    return sum(1 for line in out.splitlines() if "godot" in line.lower())


def wait_for_cap(quiet=False):
    t0 = time.time()
    while True:
        n = godot_count()
        if n <= CAP:
            return n
        if time.time() - t0 > GIVE_UP_S:
            if not quiet:
                print(f"[cap] {n} Godot processes after 5 min: rendering anyway")
            return n
        if not quiet:
            print(f"[cap] {n} Godot processes running (> {CAP}): waiting {WAIT_S} s")
        time.sleep(WAIT_S)


def render(out_png, t, extra=(), timeout=480, frames=8):
    out_png = os.path.abspath(out_png)
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    wait_for_cap()
    cmd = [sys.executable, SHOT, out_png, "--scene", "getaway", "--time", "%.4f" % t,
           "--frames", str(frames), "--timeout", str(timeout), "--verbose"]
    cmd += ["--extra=" + e for e in extra]
    t0 = time.time()
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT, errors="replace")
    dt = time.time() - t0
    log = (p.stdout or "") + "\n" + (p.stderr or "")
    with open(os.path.splitext(out_png)[0] + ".log", "w", encoding="utf-8") as f:
        f.write("CMD: " + " ".join(cmd) + "\n\n" + log)
    info = {}
    m = INFO_RE.search(log)
    if m:
        info = m.groupdict()
    errors = [l for l in log.splitlines() if "SCRIPT ERROR" in l or "Parse Error" in l]
    ok = os.path.exists(out_png)
    return {"ok": ok, "path": out_png, "seconds": dt, "log": log, "info": info, "errors": errors}


def getaway_errors(log):
    """SCRIPT ERROR / Parse Error lines, plus their 'at:' line, that point into getaway/."""
    lines = log.splitlines()
    hits = []
    for i, l in enumerate(lines):
        if "SCRIPT ERROR" in l or "Parse Error" in l:
            ctx = " ".join(lines[i:i + 3])
            if "getaway/" in ctx:
                hits.append(l.strip())
    return hits


def work_dir(owner):
    return os.path.join(ROOT, "screenshots", "getaway_work", owner)
