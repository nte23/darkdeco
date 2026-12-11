#!/usr/bin/env python3
"""The getaway's one time base, checked (owner: shots; getaway/DESIGN.md section 12, decision 2).

usage:
  python getaway/tools/shots_events.py [--godot] [--tol 0.03]

Reads Path.EVENTS from getaway/path.gd and BEATS, SHOTS, RATE, QTES, T_GLASS, T_HANDOVER, SIM_T0
from getaway/timeline.gd (plain text, no Godot; the clock is getaway/clock.gd's, from
path_times.py) and prints
  * every path event in story s and in screen t under the timeline's RATE,
  * every cut (t, s, set, the event it sits on when its comment says "@event"),
  * every prompt window (t, s, length, the shot it is in, the event it must close before),
  * T_GLASS, T_HANDOVER, SIM_T0, the rate at the hand-over,
and flags (FLAG lines, exit code 1):
  * a cut marked @event more than --tol from t_of(event); T_GLASS / T_HANDOVER likewise,
  * a gate later than its event (G1 <= ignite, G2 <= launch), a tap that closes after its
    event (T1 takeoff, T2 dodge1, T3 dodge2, T4 pullout) or more than 0.3 s before it,
  * a window that opens within 0.4 s after a cut or runs across one,
  * a rate other than 1 at T_HANDOVER.
--godot also renders one frame with --gw-info (hall only, no modules) and compares the director's
printed timeline (shots, T_GLASS, T_HANDOVER in t and s) with these numbers.
"""
import argparse
import io
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import path_times as PT  # noqa: E402

ROOT = PT.ROOT
TL = PT.TIMELINE_GD

GATE_EVENT = {"G1": "ignite", "G2": "launch"}
TAP_EVENT = {"T1": "takeoff", "T2": "dodge1", "T3": "dodge2", "T4": "pullout"}
CUT_GAP = 0.4
TAP_EARLY = 0.3


def tl_text():
    with open(TL, encoding="utf-8") as f:
        return f.read()


def scalar(text, name):
    m = re.search(r"const\s+" + name + r"\s*:?=\s*(-?[\d.]+)", text)
    return float(m.group(1)) if m else None


def rows(text, name):
    """the rows of const NAME := [ [..], .. ] with their trailing comment"""
    b = PT.const_block(text, name)
    out = []
    if b is None:
        return out
    for l in b.splitlines():
        m = re.match(r"\s*\[(.*)\],?\s*(?:#\s*(.*))?$", l)
        if not m:
            continue
        cells = [c.strip().strip('"') for c in re.findall(r'"[^"]*"|[^,]+', m.group(1))]
        out.append((cells, (m.group(2) or "").strip()))
    return out


def main():
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", action="store_true")
    ap.add_argument("--tol", type=float, default=0.03)
    a = ap.parse_args()
    text = tl_text()
    rate = PT.rate_keys(TL, "RATE")
    clock = PT.Clock(rate)
    ev = {n: s for n, s, _ in PT.events()}
    flags = []

    print("== path events (getaway/path.gd EVENTS) under the timeline's RATE")
    for n, s, what in PT.events():
        print("  %-12s s %8.4f   t %7.3f   %s" % (n, s, clock.t_of(s), what))

    shots = [(c[0], float(c[1]), c[2], com) for c, com in rows(text, "SHOTS")]
    th = scalar(text, "T_HANDOVER")
    tg = scalar(text, "T_GLASS")
    print("\n== cuts")
    for i, (sid, t0, st, com) in enumerate(shots):
        t1 = shots[i + 1][1] if i + 1 < len(shots) else th
        m = re.search(r"@(\w+)", com)
        tag = ""
        if m:
            e = m.group(1)
            te = clock.t_of(ev[e]) if e in ev else None
            if te is None:
                flags.append("%s: unknown event @%s" % (sid, e))
            else:
                tag = "@%s t %.3f (%+.3f)" % (e, te, t0 - te)
                if abs(t0 - te) > a.tol:
                    flags.append("cut %s at t %.3f is %.3f s off its event %s (t %.3f)" % (sid, t0, t0 - te, e, te))
        print("  %-4s t %7.3f .. %7.3f (%4.2f s)  s %8.4f .. %8.4f  %-4s %s" % (sid, t0, t1, t1 - t0, clock.s_of(t0), clock.s_of(t1), st, tag))
        if t1 - t0 < 0.8 - 1e-6:
            flags.append("%s lasts only %.2f s" % (sid, t1 - t0))

    print("\n== beats")
    for c, _ in rows(text, "BEATS"):
        print("  %-10s t %7.3f .. %7.3f   s %8.4f .. %8.4f" % (c[0], float(c[1]), float(c[2]), clock.s_of(float(c[1])), clock.s_of(float(c[2]))))

    print("\n== prompts")
    cuts = [t0 for _, t0, _, _ in shots] + [th]
    for c, com in rows(text, "QTES"):
        qid, kind, key, t0, t1, label = c[0], c[1], c[2], float(c[3]), float(c[4]), c[6]
        shot = [s for s in shots if s[1] <= t0][-1][0]
        cut_before = max(x for x in cuts if x <= t0 + 1e-9)
        cut_inside = [x for x in cuts if t0 + 1e-9 < x < t1 - 1e-9]
        if kind == "gate":
            e = GATE_EVENT.get(qid)
            te = clock.t_of(ev[e]) if e in ev else None
            print("  %s gate %s  t %7.3f  s %8.4f  in %s (%.2f s after its cut)  %s <= %s t %s   \"%s\"" % (
                qid, key, t0, clock.s_of(t0), shot, t0 - cut_before, qid, e, "%.3f" % te if te is not None else "?", label))
            if te is not None and t0 > te + 1e-6:
                flags.append("%s at t %.3f is after %s (t %.3f)" % (qid, t0, e, te))
        else:
            e = TAP_EVENT.get(qid)
            te = clock.t_of(ev[e]) if e in ev else None
            print("  %s tap  %s  t %7.3f .. %7.3f (%.2f s)  s %8.4f .. %8.4f  in %s (opens %.2f s after its cut)  closes %.3f before %s t %s   \"%s\"" % (
                qid, key, t0, t1, t1 - t0, clock.s_of(t0), clock.s_of(t1), shot, t0 - cut_before,
                (te - t1) if te is not None else float("nan"), e, "%.3f" % te if te is not None else "?", label))
            if te is not None and t1 > te + 1e-6:
                flags.append("%s closes at t %.3f, after %s (t %.3f)" % (qid, t1, e, te))
            if te is not None and te - t1 > TAP_EARLY:
                flags.append("%s closes %.3f s before %s: more than %.1f" % (qid, te - t1, e, TAP_EARLY))
        if t0 - cut_before < CUT_GAP - 1e-6:
            flags.append("%s opens %.2f s after the cut at %.3f (< %.1f)" % (qid, t0 - cut_before, cut_before, CUT_GAP))
        if cut_inside:
            flags.append("%s runs across the cut at %s" % (qid, cut_inside))

    print("\n== constants")
    sim = scalar(text, "SIM_T0")
    print("  T_GLASS    t %.4f  s %.4f  (glass s %.4f: t %.4f)" % (tg, clock.s_of(tg), ev["glass"], clock.t_of(ev["glass"])))
    print("  T_HANDOVER t %.4f  s %.4f  (handover s %.4f: t %.4f)  rate there %.3f" % (th, clock.s_of(th), ev["handover"], clock.t_of(ev["handover"]), clock.rate(th)))
    print("  SIM_T0     %.3f  (Sim.t at the viaduct passage: %.3f)" % (sim, sim + ev["viaduct"]))
    if abs(tg - clock.t_of(ev["glass"])) > a.tol:
        flags.append("T_GLASS %.4f vs glass t %.4f" % (tg, clock.t_of(ev["glass"])))
    if abs(th - clock.t_of(ev["handover"])) > a.tol:
        flags.append("T_HANDOVER %.4f vs handover t %.4f" % (th, clock.t_of(ev["handover"])))
    if abs(clock.rate(th) - 1.0) > 1e-6:
        flags.append("rate at T_HANDOVER is %.3f, not 1" % clock.rate(th))

    if a.godot:
        import gwrender
        out = os.path.join(gwrender.work_dir("shots"), "events_info.png")
        r = gwrender.render(out, 0.0, ["--gw-info", "--gw-set=hall", "--gw-no-mods"])
        got = {}
        for l in r["log"].splitlines():
            m = re.match(r"\s*shot\s+(\S+)\s+t\s+([-\d.]+)\s+s\s+([-\d.]+)", l)
            if m:
                got[m.group(1)] = (float(m.group(2)), float(m.group(3)))
            m = re.search(r"T_GLASS t ([-\d.]+) \(s ([-\d.]+)\)\s+T_HANDOVER t ([-\d.]+) \(s ([-\d.]+)\)", l)
            if m:
                got["T_GLASS"] = (float(m.group(1)), float(m.group(2)))
                got["T_HANDOVER"] = (float(m.group(3)), float(m.group(4)))
        print("\n== the director's view (--gw-info, %s)" % out)
        if not got:
            flags.append("--godot: no timeline in the log (%s)" % (os.path.splitext(out)[0] + ".log"))
        for sid, t0, _, _ in shots:
            if sid in got:
                d = got[sid][1] - clock.s_of(t0)
                print("  %-4s director t %.2f s %.3f   here s %.3f  (%+.4f)" % (sid, got[sid][0], got[sid][1], clock.s_of(t0), d))
                if abs(d) > 0.002:
                    flags.append("director's s for %s differs by %.4f" % (sid, d))
        for k in ("T_GLASS", "T_HANDOVER"):
            if k in got:
                print("  %-10s director t %.3f s %.3f" % (k, got[k][0], got[k][1]))
        for e in gwrender.getaway_errors(r["log"]):
            print("  getaway error: " + e)

    print()
    for f in flags:
        print("FLAG " + f)
    print("SHOTS EVENTS %s (%d flags)" % ("OK" if not flags else "MISMATCH", len(flags)))
    sys.exit(1 if flags else 0)


if __name__ == "__main__":
    main()
