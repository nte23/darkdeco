#!/usr/bin/env python3
"""The getaway played on the REAL path, unseen (getaway/DESIGN.md sections 5 and 6): one
tools/shot.py run (hidden desktop, after the shared render cap) with --gw-real. The director
then plays as in the game: Sim.shot_mode off, the title card, the build behind it, the clock
advanced by the real frame delta (Engine.time_scale 1, the normal physics rate), and
getaway/tools/realplay.gd plays the player: real key events at given times (a wait at a gate,
the taps, M twice for the menu's pause, W in the grace, Backspace), frames saved at given
times, the checks at the end.

usage:
  python getaway/tools/realplay.py [--script default|gates] [--keys K@T,...] [--snap T,...]
        [--end T] [--wall S] [--city flight] [--owner spine] [--name real] [--extra=--gw-...]
        [--timeout S] [--open-keys PHASE:KEY,...|none]
  python getaway/tools/realplay.py --table LOG        # only the hitch tables of an earlier run

Prints: the machine's load (Godot processes at the start), the checks "[realplay] PASS|FAIL",
the hitch tables (mean / median / worst frame time per beat; every frame over 40 ms with what
happened in it), the snaps, "GETAWAY REALPLAY PASS|FAIL"; exits 0 / 1. The frame log is
screenshots/getaway_work/OWNER/NAME.log (lines RP|...), the frames NAME_t<T>.png beside it.

A frame's time is the delta Godot reports at the START of the next frame; the log line written
there carries the frame before's clock and events, so a long frame is listed with what happened
in it (a set switch, a cut, a module's first effect, the hand-over, the first frame of the HUD,
a saved PNG).
Frames that save a PNG (the readback stalls) are marked "snap" and left out of the statistics.
"""
import argparse
import os
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402

def timeline():
    """QTES {id: (kind, key, t_open, t_close)}, T_GLASS, T_HANDOVER from getaway/timeline.gd (the
    owners retime them while they work: the scripts are built from the file, never hard-coded)."""
    import re
    txt = open(os.path.join(gwrender.ROOT, "getaway", "timeline.gd"), encoding="utf-8").read()
    q = {}
    for m in re.finditer(r'\[\s*"(\w+)"\s*,\s*"(gate|tap)"\s*,\s*"(\w+)"\s*,\s*([-\d.]+)\s*,\s*([-\d.]+)', txt):
        q[m.group(1)] = (m.group(2), m.group(3), float(m.group(4)), float(m.group(5)))
    def const(name, dflt):
        m = re.search(r"const %s\s*:?=\s*([-\d.]+)" % name, txt)
        return float(m.group(1)) if m else dflt
    return q, const("T_GLASS", 26.5), const("T_HANDOVER", 52.0)


def script(name):
    """(keys, snaps, end) of a named script, from the timeline.
    default: the whole sequence as a player plays it: M at t 0.3 for 1.0 s of wall time (a pause
    during the opening's fade), the gate keys after a wait (0.8 s, 0.6 s), T1 T2 T3 hit 0.2 s into
    their windows, T4 missed on purpose (no key), M between T2 and T3 for 1.2 s of wall time, W
    0.6 s into the grace held 3 s, Backspace in free flight, then the hall again until t 1. Snaps:
    the card, the cover (the opening's painting), the first live frames at t 0, 0.4, 0.8, 1.6,
    then the sequence. gates: only the start (card, build, the two gates).
    Both also press scene keys during the opening (OPEN_KEYS: a digit in the card, the painting
    and the warm-up, M in the warm-up); the opening must hold them off."""
    q, tg, th = timeline()
    g1, g2 = q.get("G1", ("gate", "F", 12.9, 12.9)), q.get("G2", ("gate", "W", 16.9, 16.9))
    tap = lambda i, dt=0.2: "%s@%.3f" % (q[i][1], q[i][2] + dt)
    if name == "gates":
        return ("%s@%.3f+0.8,%s@%.3f+0.6" % (g1[1], g1[2], g2[1], g2[2]),
                "card,%.3f,%.3f,%.3f" % (g1[2], g2[2], g2[2] + 0.5), g2[2] + 0.6)
    m = (q["T2"][3] + q["T3"][2]) * 0.5 if "T2" in q and "T3" in q else 37.0
    keys = ["M@0.300+0", "M@0.300+1.0"]
    keys += ["%s@%.3f+0.8" % (g1[1], g1[2]), "%s@%.3f+0.6" % (g2[1], g2[2])]
    keys += [tap(i) for i in ("T1", "T2") if i in q]
    keys += ["M@%.3f+0" % m, "M@%.3f+1.2" % m]
    keys += [tap(i) for i in ("T3",) if i in q]
    keys += ["W@%.3f~3.0" % (th + 0.6), "Backspace@%.3f" % (th + 4.2)]
    t1 = q["T1"][3] if "T1" in q else 18.6
    snaps = ["card", "cover", "0", "0.4", "0.8", "1.6", "3", "%.3f" % g1[2], "%.3f" % g2[2], "%.3f" % (t1 + 1.2), "%.3f" % (tg + 0.3), "%.3f" % (tg + 4.0),
             "%.3f" % (q["T2"][2] + 0.25 if "T2" in q else 36), "%.3f" % ((tg + th) * 0.5 + 6.0), "%.3f" % (th - 4.0),
             "%.3f" % (th + 0.3), "%.3f" % (th + 2.0), "0.5"]
    return ",".join(keys), ",".join(snaps), 1.0


# scene keys pressed during the opening (realplay.gd --gw-open-keys): a digit would switch scene,
# M would open the menu; a key pressed during the blocking city build arrives in the warm-up
OPEN_KEYS = "card:1,painting:2,warm:3,warm:M"


def hitch_tables(rows, out=print):
    """rows: [frame, wall, delta, t, s, idle, beat, shot, set, phase, us, paused, prompt, events]"""
    # a row is written at the start of a frame and describes the frame before it: its clock,
    # its events and its length (delta)
    # a snap asked for in the opening's last tick (the first live frame) reads back one row later
    for i in range(1, len(rows)):
        p, r = rows[i - 1], rows[i]
        if "snap" in p["events"] and p["delta"] <= 40 and r["delta"] > 40 and not r["events"]:
            r["events"] = "snap (read-back of the frame before)"
    frames = [dict(r, ms=r["delta"]) for r in rows if r["set"] not in OPENING]
    for ph in OPENING:
        fs = [r for r in rows if r["set"] == ph]
        if fs:
            out("opening, %-8s %3d frames, %6.0f ms in all, worst %7.1f ms" % (ph + ":", len(fs), sum(r["delta"] for r in fs), max(r["delta"] for r in fs)))
    if not frames:
        out("no frames")
        return
    live = [f for f in frames if not f["paused"] and "snap" not in f["events"] and "end" not in f["events"]]
    med = statistics.median([f["ms"] for f in live]) if live else 0.0
    out("")
    out("frame times (ms; a frame = the time until the next one; snap frames and paused frames left out)")
    out("median %.1f ms over %d frames (%.0f fps)" % (med, len(live), 1000.0 / med if med else 0))
    out("%-11s %6s %7s %7s %7s %7s" % ("beat", "frames", "mean", "median", "worst", ">40ms"))
    order = []
    for f in live:
        key = f["beat"] if f["phase"] == "script" else f["phase"]
        if key not in order:
            order.append(key)
    for b in order:
        fs = [f["ms"] for f in live if (f["beat"] if f["phase"] == "script" else f["phase"]) == b]
        out("%-11s %6d %7.1f %7.1f %7.1f %7d" % (b, len(fs), statistics.mean(fs), statistics.median(fs), max(fs), sum(1 for x in fs if x > 40)))
    out("")
    out("frames over 40 ms (t, beat, shot, set, phase, director ms, what happened in that frame)")
    n = 0
    for f in frames:
        if f["ms"] > 40 and not f["paused"]:
            n += 1
            out("  %7.1f ms  t %7.3f  %-10s %-6s %-5s %-6s dir %5.1f  %s" % (f["ms"], f["t"], f["beat"], f["shot"], f["set"], f["phase"], f["us"] / 1000.0, f["events"] or "-"))
    if n == 0:
        out("  none")
    return med


OPENING = ("card", "painting", "build", "warm")   # the opening's phases (not play)


def image_diff(a_path, b_path):
    """mean and largest per-channel difference (0..255) of two PNGs, the share of pixels that
    differ by more than 8, and the box of those pixels; None if a file is missing"""
    if not (os.path.exists(a_path) and os.path.exists(b_path)):
        return None
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(a_path).convert("RGB"), dtype=np.int16)
    b = np.asarray(Image.open(b_path).convert("RGB"), dtype=np.int16)
    if a.shape != b.shape:
        return {"shape": (a.shape, b.shape)}
    d = np.abs(a - b)
    m = d.max(axis=2) > 8
    box = None
    if m.any():
        ys, xs = np.nonzero(m)
        box = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))
    return {"mean": float(d.mean()), "max": int(d.max()), "share": float(m.mean()), "box": box}


def parse_rows(log):
    rows = []
    for line in log.splitlines():
        line = line.strip()
        if not line.startswith("RP|"):
            continue
        p = line.split("|")
        if len(p) < 15:
            continue
        try:
            rows.append({"frame": int(p[1]), "wall": float(p[2]), "delta": float(p[3]), "t": float(p[4]), "s": float(p[5]),
                         "idle": float(p[6]), "beat": p[7], "shot": p[8], "set": p[9], "phase": p[10], "us": int(p[11]),
                         "paused": p[12] == "1", "prompt": p[13], "events": "|".join(p[14:])})
        except ValueError:
            pass
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--script", default="default")
    ap.add_argument("--keys", default=None)
    ap.add_argument("--snap", default=None)
    ap.add_argument("--end", type=float, default=None)
    ap.add_argument("--city", default="flight")
    ap.add_argument("--owner", default="spine")
    ap.add_argument("--name", default="real")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=600)
    ap.add_argument("--wall", type=float, default=150, help="the run ends this many wall seconds after the build at the latest")
    ap.add_argument("--open-keys", default=OPEN_KEYS, help="PHASE:KEY,... scene keys pressed in the opening's phases (card, painting, warm); none: no keys")
    ap.add_argument("--table", default="", help="only print the hitch tables of an existing log")
    ap.add_argument("--trip", default="", help="T:KEY: leave the getaway at screen time T with the key KEY (a digit), check the other scene, "
                    "come back through the scene menu and play the second entry with the script (T may be ho+X: X s after the hand-over)")
    a = ap.parse_args()
    if a.table:
        hitch_tables(parse_rows(open(a.table, encoding="utf-8", errors="replace").read()))
        return
    sk, ss, se = script(a.script)
    keys = a.keys if a.keys is not None else sk
    snap = a.snap if a.snap is not None else ss
    end = a.end if a.end is not None else se
    out_dir = gwrender.work_dir(a.owner)
    base = os.path.join(out_dir, a.name)
    load0 = gwrender.godot_count()
    extra = ["--gw-real", "--gw-city=" + a.city, "--gw-keys=" + keys, "--gw-end=%.3f" % end, "--gw-wall=%.0f" % a.wall]
    if snap:
        extra.append("--gw-snap=" + snap)
    if a.open_keys and a.open_keys != "none":
        extra.append("--gw-open-keys=" + a.open_keys)
    if a.trip:
        tt, key = a.trip.split(":")
        if tt.startswith("ho"):
            tt = "%.3f" % (timeline()[2] + float(tt[2:] or 0))
        extra.append("--gw-trip=%s:%s" % (tt, key))
    extra += a.extra
    print("load: %d Godot processes on the machine at the start" % load0)
    print("keys: %s" % keys)
    r = gwrender.render(base + ".png", 0.0, extra, a.timeout, frames=1)
    log = r["log"]
    lines = [l.strip() for l in log.splitlines()]
    print("render %.0f s" % r["seconds"])
    for l in lines:
        if l.startswith("[realplay] PASS") or l.startswith("[realplay] FAIL") or l.startswith("[getaway] hand-over") \
                or l.startswith("[getaway] free flight") or l.startswith("[getaway] sets") or l.startswith("[getaway] warm") \
                or l.startswith("[getaway] STILL") or l.startswith("[getaway] restart") or l.startswith("[getaway] opening") \
                or l.startswith("[realplay] trip") or l.startswith("[realplay] entry") or l.startswith("[realplay] opening key") \
                or l.startswith("[getaway] opening (") or l.startswith("GETAWAY REALPLAY FAIL"):
            print(l)
    errors = [l for l in lines if "SCRIPT ERROR" in l or "Parse Error" in l]
    if errors:
        print("[realplay] FAIL no SCRIPT ERROR / Parse Error in the log: %d lines" % len(errors))
        for i, l in enumerate(lines):
            if "SCRIPT ERROR" in l or "Parse Error" in l:
                print("    " + " | ".join(lines[i:i + 2]))
    else:
        print("[realplay] PASS no SCRIPT ERROR / Parse Error in the log: 0 lines")
    rows = parse_rows(log)
    hitch_tables(rows)
    dd = image_diff(base + "_cover.png", base + "_t000.000.png")
    if dd is not None:
        print("")
        print("the opening: the cover (the painting as presented) against the first live frame (t 0, the veil and the title as in the cover):")
        print("  mean %.3f, largest %s (of 255), %.3f %% of the pixels differ by more than 8, their box %s" % (
            dd.get("mean", -1), dd.get("max", "-"), 100.0 * dd.get("share", 0), dd.get("box")))
    print("")
    for l in lines:
        if l.startswith("SHOT_SAVED"):
            print(l)
    verdict = any(l == "GETAWAY REALPLAY PASS" for l in lines) and not errors
    if not any(l.startswith("GETAWAY REALPLAY") for l in lines):
        print("(the run ended without a verdict: see %s.log)" % base)
    print("GETAWAY REALPLAY %s  (load %d, %.0f s, log %s.log)" % ("PASS" if verdict else "FAIL", load0, r["seconds"], base))
    sys.exit(0 if verdict else 1)


if __name__ == "__main__":
    main()
