#!/usr/bin/env python3
"""The path's events in story seconds and in screen seconds (owner: path).

usage:
  python getaway/tools/path_times.py [--rate timeline|proposal|both] [--t T ...]

Reads Path.EVENTS and Path.RATE_PROPOSAL from getaway/path.gd and RATE from getaway/timeline.gd
(plain text parsing, no Godot), and prints for every event its story second s and the screen
second t under the timeline's rate keys as they are now, and under the path's proposal. The
clock is the same as getaway/clock.gd: rate piecewise linear in t, s(0) = 0, trapezoids.
--t T prints s at those screen times instead (both rate sets).
"""
import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PATH_GD = os.path.join(ROOT, "getaway", "path.gd")
TIMELINE_GD = os.path.join(ROOT, "getaway", "timeline.gd")

PAIR = re.compile(r"\[\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\]")


def const_block(text, name):
    """the text of `const NAME := [ ... ]` or `{ ... }` (bracket matched)"""
    m = re.search(r"const\s+" + name + r"\s*:?=\s*([\[{])", text)
    if not m:
        return None
    open_c = m.group(1)
    close_c = "]" if open_c == "[" else "}"
    i = m.end() - 1
    depth = 0
    for j in range(i, len(text)):
        if text[j] == open_c:
            depth += 1
        elif text[j] == close_c:
            depth -= 1
            if depth == 0:
                return text[i:j + 1]
    return None


def strip_comments(block):
    return "\n".join(l.split("#")[0] for l in block.splitlines())


def rate_keys(path, name):
    with open(path, encoding="utf-8") as f:
        b = const_block(f.read(), name)
    if b is None:
        return None
    return [(float(a), float(r)) for a, r in PAIR.findall(strip_comments(b))]


def events():
    with open(PATH_GD, encoding="utf-8") as f:
        b = const_block(f.read(), "EVENTS")
    out = []
    for l in b.splitlines():
        m = re.match(r'\s*"(\w+)"\s*:\s*(-?[\d.]+)\s*,?\s*(?:##\s*(.*))?', l)
        if m:
            out.append((m.group(1), float(m.group(2)), (m.group(3) or "").strip()))
    return out


class Clock:
    def __init__(self, keys):
        self.k = sorted([(float(t), max(float(r), 1e-4)) for t, r in keys]) or [(0.0, 1.0)]
        self.s = [self.k[0][0] * self.k[0][1]]
        for i in range(1, len(self.k)):
            t0, r0 = self.k[i - 1]
            t1, r1 = self.k[i]
            self.s.append(self.s[-1] + (t1 - t0) * 0.5 * (r0 + r1))

    def rate(self, t):
        k = self.k
        if t <= k[0][0]:
            return k[0][1]
        if t >= k[-1][0]:
            return k[-1][1]
        for i in range(len(k) - 1):
            if k[i][0] <= t < k[i + 1][0]:
                u = (t - k[i][0]) / max(k[i + 1][0] - k[i][0], 1e-9)
                return k[i][1] + (k[i + 1][1] - k[i][1]) * u
        return k[-1][1]

    def s_of(self, t):
        k = self.k
        if t <= k[0][0]:
            return self.s[0] - (k[0][0] - t) * k[0][1]
        if t >= k[-1][0]:
            return self.s[-1] + (t - k[-1][0]) * k[-1][1]
        for i in range(len(k) - 1):
            if k[i][0] <= t < k[i + 1][0]:
                return self.s[i] + (t - k[i][0]) * 0.5 * (k[i][1] + self.rate(t))
        return self.s[-1]

    def t_of(self, s):
        k = self.k
        if s <= self.s[0]:
            return k[0][0] - (self.s[0] - s) / k[0][1]
        if s >= self.s[-1]:
            return k[-1][0] + (s - self.s[-1]) / k[-1][1]
        i = 0
        while i < len(k) - 2 and self.s[i + 1] <= s:
            i += 1
        t0, r0 = k[i]
        t1, r1 = k[i + 1]
        ds = s - self.s[i]
        kk = (r1 - r0) / max(t1 - t0, 1e-9)
        if abs(kk) < 1e-9:
            u = ds / r0
        else:
            u = (-r0 + max(r0 * r0 + 2.0 * kk * ds, 0.0) ** 0.5) / kk
        return t0 + min(max(u, 0.0), t1 - t0)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rate", default="both", choices=["timeline", "proposal", "both"])
    ap.add_argument("--t", type=float, nargs="*", default=None)
    a = ap.parse_args()
    tl = rate_keys(TIMELINE_GD, "RATE")
    pr = rate_keys(PATH_GD, "RATE_PROPOSAL")
    clocks = []
    if a.rate in ("timeline", "both") and tl:
        clocks.append(("t timeline", Clock(tl)))
    if a.rate in ("proposal", "both") and pr:
        clocks.append(("t proposal", Clock(pr)))
    if a.t:
        print("%8s " % "t" + " ".join("%14s" % ("s " + n[2:]) for n, _ in clocks))
        for t in a.t:
            print("%8.3f " % t + " ".join("%14.4f" % c.s_of(t) for _, c in clocks))
        return
    print("%-12s %9s " % ("event", "s") + " ".join("%12s" % n for n, _ in clocks) + "   what")
    for name, s, what in events():
        print("%-12s %9.4f " % (name, s) + " ".join("%12.3f" % c.t_of(s) for _, c in clocks) + "   " + what)
    for n, c in clocks:
        print("%s: rate at t 52 = %.3f, s(52) = %.4f" % (n, c.rate(52.0), c.s_of(52.0)))


if __name__ == "__main__":
    main()
