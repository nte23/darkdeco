#!/usr/bin/env python3
"""The getaway's self-test (getaway/DESIGN.md section 6): one fixed-step live run of the scene
with synthetic keys (--gw-selftest, getaway/selftest.gd) through tools/shot.py on the hidden
desktop, after the shared render cap.

usage:
  python getaway/tools/selftest.py [--city flight|full|lite|tower] [--extra=--gw-...] [--timeout S]
  python getaway/tools/selftest.py --real [--city flight]     # the second test: the REAL play path

--real runs getaway/tools/realplay.py (its default script: the whole sequence played with real
key events on the frame-delta clock, M, W in the grace, Backspace; about 90 s) instead and
prints its checks and hitch tables; "GETAWAY SELFTEST PASS|FAIL" from its verdict.

Prints every "[getaway-test]" line of the log, adds check (g) "no SCRIPT ERROR / Parse Error in
the log", then "GETAWAY SELFTEST PASS|FAIL"; exits 0 only if every check passed. The full log is
screenshots/getaway_work/spine/selftest.log. --city defaults to flight (the casino tower and
MERIDIAN, where the speeder's berth is: about 35 s in all); tower works too (no MERIDIAN building).
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--city", default="flight")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=600)
    ap.add_argument("--out", default="")
    ap.add_argument("--real", action="store_true")
    a = ap.parse_args()
    if a.real:
        import subprocess
        cmd = [sys.executable, os.path.join(gwrender.TOOLS, "realplay.py"), "--name", "selftest_real", "--city", a.city]
        cmd += ["--extra=" + e for e in a.extra]
        p = subprocess.run(cmd, cwd=gwrender.ROOT)
        print("GETAWAY SELFTEST %s  (the real-play path)" % ("PASS" if p.returncode == 0 else "FAIL"))
        sys.exit(p.returncode)
    out = a.out or os.path.join(gwrender.work_dir("spine"), "selftest.png")
    extra = ["--gw-selftest", "--gw-city=" + a.city] + a.extra
    r = gwrender.render(out, 0.0, extra, a.timeout, frames=1)
    log = r["log"]
    lines = [l.strip() for l in log.splitlines()]
    for l in lines:
        if "[getaway-test]" in l and "GETAWAY SELFTEST" not in l:
            print(l)
    errors = [l for l in lines if "SCRIPT ERROR" in l or "Parse Error" in l]
    if errors:
        print("[getaway-test] FAIL (g) no SCRIPT ERROR / Parse Error in the log: %d lines" % len(errors))
        for i, l in enumerate(lines):
            if "SCRIPT ERROR" in l or "Parse Error" in l:
                print("    " + " | ".join(lines[i:i + 2]))
    else:
        print("[getaway-test] PASS (g) no SCRIPT ERROR / Parse Error in the log: 0 lines")
    ok = any(l == "GETAWAY SELFTEST PASS" for l in lines) and not errors
    if not any(l.startswith("GETAWAY SELFTEST") for l in lines):
        print("(the run ended without a verdict: see %s)" % (os.path.splitext(out)[0] + ".log"))
    print("GETAWAY SELFTEST %s  (%.0f s, log %s)" % ("PASS" if ok else "FAIL", r["seconds"], os.path.splitext(out)[0] + ".log"))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
