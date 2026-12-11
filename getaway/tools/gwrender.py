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
# The machine-wide render queue shared by all sessions on this machine (4 slots = 8 Godot
# processes; it lives in the main checkout, outside git). If it is there every render goes
# through it; if not (another machine), the tasklist cap below is used.
SLOT_TOOL = "C:/code/darkdeco/screenshots/_tools/godot_slot.py"
SLOT_WAIT_S = 1500
ORPHAN_MIN = 30          # a Godot of THIS checkout older than this is a dead render: end it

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


def reap_orphans():
    """End Godot processes started from THIS checkout more than ORPHAN_MIN minutes ago (a render
    whose caller was killed keeps running unseen and holds two of the machine's eight places).
    Only processes whose command line has `--path <this checkout> ` are touched."""
    root = ROOT.replace("/", "\\")
    ps = ("$r = '--path %s '; $lim = (Get-Date).AddMinutes(-%d); "
          "Get-CimInstance Win32_Process -Filter \"Name like '%%odot%%'\" | "
          "Where-Object { $_.CommandLine -and $_.CommandLine.Contains($r) -and $_.CreationDate -lt $lim } | "
          "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; $_.ProcessId }"
          % (root, ORPHAN_MIN))
    try:
        out = subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-Command", ps],
                             capture_output=True, text=True, errors="replace", timeout=60).stdout
    except Exception:
        return []
    pids = [l.strip() for l in out.splitlines() if l.strip().isdigit()]
    if pids:
        print("[cap] ended %d dead Godot process(es) of this checkout (older than %d min): %s"
              % (len(pids), ORPHAN_MIN, ", ".join(pids)))
    return pids


def render(out_png, t, extra=(), timeout=480, frames=8):
    out_png = os.path.abspath(out_png)
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    cmd = [sys.executable, SHOT, out_png, "--scene", "getaway", "--time", "%.4f" % t,
           "--frames", str(frames), "--timeout", str(timeout), "--verbose"]
    cmd += ["--extra=" + e for e in extra]
    reap_orphans()
    t0 = time.time()
    p = None
    if os.path.exists(SLOT_TOOL):
        # the shared queue: waits for one of the machine's 4 render slots, runs, frees it
        p = subprocess.run([sys.executable, SLOT_TOOL, "--wait", str(SLOT_WAIT_S), "--"] + cmd,
                           capture_output=True, text=True, cwd=ROOT, errors="replace")
        if p.returncode == 3 and "no free slot" in (p.stdout or ""):
            print("[cap] no render slot after %d s: falling back to the tasklist cap" % SLOT_WAIT_S)
            p = None
    if p is None:
        wait_for_cap()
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
