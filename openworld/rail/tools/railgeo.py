"""Rail network geometry, PLAN.md version 2 with the CORRECTION of RESERVATIONS.md (2026-12-10,
02:50): the painting's arcade line is the deck's FRONT edge, not its centre.

This is the tracked copy of screenshots/citypass/_tools/railgeo.py, brought up to date for build
step 1. It must agree with openworld/rail/plan.gd (the game's data): rail_map.py compares the two
(the Godot check writes the game's numbers into its JSON dump).

World plan: x east, d north (Godot z = -d), y up. Headings in degrees, 0 = east, 90 = north.
Every element is defined on its OWN (a straight by its two end points, an arc by centre, radius,
start angle and sweep), never by chaining, so a joint test means something.

Run:  python openworld/rail/tools/railgeo.py      (prints every number of STEP1.md, point 4)
      python openworld/rail/tools/railgeo.py --compare <step1_dump.json>
            (compares these numbers and the sampled tracks with the game's, written by rail_check.gd;
             exit code 1 on any difference over 1 cm)
"""
import math

# ---------------------------------------------------------------- the open world's grid
LOT, SIDE, MAIN, PITCH = 120.0, 30.0, 90.0, 150.0
X0, D_TOP = -585.0, 465.0
L2, L4 = 80.0, 244.0


def lot_rect(c, r):
    """(x0, d0, x1, d1); r = row index (row '1' = 0); valid outside the grid too."""
    x0 = X0 + c * PITCH
    dmax = D_TOP - r * PITCH
    if r >= 3:
        dmax -= MAIN - SIDE
    return (x0, dmax - LOT, x0 + LOT, dmax)


# ---------------------------------------------------------------- the painting's arcade
# cornertest/regions/train_bridge.gd frame(): EDGE_A / EDGE_B on the deck plane (Y_DECK 18.4),
# scripts/builder.gd CAM y 5.2, F 1000, U0 530, V0 440; dropped at world (0, L4, d -137).
_F, _U0, _V0, _CAMY, _YDECK, _DROP_D = 1000.0, 530.0, 440.0, 5.2, 18.4, -137.0


def _on_y(u, v, y):
    k = -(v - _V0) / _F
    depth = (y - _CAMY) / k
    return ((u - _U0) * depth / _F, -depth)          # local (x, z)


_a = _on_y(275.0, 302.0, _YDECK)
_c = _on_y(625.0, 329.5, _YDECK)
ARC_O = (_a[0], _DROP_D - _a[1])                       # world (x, d) of s 0, w 0 (front edge)
_dl = (_c[0] - _a[0], -(_c[1] - _a[1]))
_n = math.hypot(*_dl)
ARC_DIR = (_dl[0] / _n, _dl[1] / _n)                   # along s (north-east)
ARC_N = (-ARC_DIR[1], ARC_DIR[0])                      # + w: away from scene 1's camera (north-west)
THETA = math.atan2(ARC_DIR[1], ARC_DIR[0])            # 33.67 deg
W_WALL = 4.6            # deck / wall thickness, front face w 0 -> back face w 4.6
W_C = 2.6               # track centre behind the front face (scripts/actors/train.gd W_C)
LIP = 0.06              # cornice lip proud of both faces
PIER_S0, PIER_STEP, PIER_W = -279.55, 30.529, 6.776     # pier k (0..19) spans s0 + k*STEP .. + PIER_W
Y_DECK_H = L4 + _YDECK                                 # 262.4
SOFFIT_Y = 259.9        # the arch soffit over the openings (getaway condition 1)


def W(s, w=0.0):
    return (ARC_O[0] + ARC_DIR[0] * s + ARC_N[0] * w, ARC_O[1] + ARC_DIR[1] * s + ARC_N[1] * w)


def arc_sw(p):
    """(s, w) of a world point in the arcade frame."""
    dx, dd = p[0] - ARC_O[0], p[1] - ARC_O[1]
    return (dx * ARC_DIR[0] + dd * ARC_DIR[1], dx * ARC_N[0] + dd * ARC_N[1])


def pier_s(k_label):
    """pier label (-9..10, today's numbering: pier 0 = k 9) -> (s0, s1)."""
    k = k_label + 9
    return (PIER_S0 + k * PIER_STEP, PIER_S0 + k * PIER_STEP + PIER_W)


S_WEST, S_EAST = -93.0, 59.7          # the kept arcade: cut at pier -3's and pier 2's centre


# ---------------------------------------------------------------- elements
class Straight:
    def __init__(self, p0, p1):
        self.p0, self.p1 = p0, p1
        self.L = math.dist(p0, p1)
        self.h = math.atan2(p1[1] - p0[1], p1[0] - p0[0])

    def at(self, s):
        return (self.p0[0] + math.cos(self.h) * s, self.p0[1] + math.sin(self.h) * s), self.h

    def radius(self):
        return math.inf


class Arc:
    """centre c, radius R, start angle a0 (rad, from the centre to the start point), sweep (rad,
    + = counter-clockwise = a left turn)."""
    def __init__(self, c, R, a0, sweep):
        self.c, self.R, self.a0, self.sw = c, R, a0, sweep
        self.L = abs(sweep) * R

    def at(self, s):
        sg = 1.0 if self.sw > 0 else -1.0
        a = self.a0 + sg * s / self.R
        return (self.c[0] + self.R * math.cos(a), self.c[1] + self.R * math.sin(a)), a + sg * math.pi / 2

    def radius(self):
        return self.R


class Track:
    def __init__(self, name, els):
        self.name, self.els = name, els
        self.c0 = []
        acc = 0.0
        for e in els:
            self.c0.append(acc)
            acc += e.L
        self.L = acc

    def at(self, c):
        c = max(0.0, min(self.L, c))
        for e, a in zip(self.els, self.c0):
            if c <= a + e.L + 1e-9:
                return e.at(c - a)
        e = self.els[-1]
        return e.at(e.L)

    def joints(self):
        """[(chainage, position gap m, heading gap deg)] at every joint."""
        out = []
        for i in range(len(self.els) - 1):
            pa, ha = self.els[i].at(self.els[i].L)
            pb, hb = self.els[i + 1].at(0.0)
            dh = (math.degrees(hb - ha) + 180.0) % 360.0 - 180.0
            out.append((self.c0[i + 1], math.dist(pa, pb), dh))
        return out

    def nearest(self, p, step=0.5):
        best = (1e18, 0.0)
        n = int(self.L / step) + 1
        for i in range(n + 1):
            c = self.L * i / n
            q, _ = self.at(c)
            d = math.dist(p, q)
            if d < best[0]:
                best = (d, c)
        return best[1], best[0]


def reverse_curve(p0, h0, off, R):
    """two arcs of radius R from p0 (heading h0, rad) to a parallel line offset `off` to the
    LEFT (negative: right). Returns (arc1, arc2, end point, length along the heading)."""
    sg = 1.0 if off > 0 else -1.0
    phi = math.acos(1.0 - abs(off) / (2.0 * R))
    nl = (-math.sin(h0), math.cos(h0))
    c1 = (p0[0] + sg * nl[0] * R, p0[1] + sg * nl[1] * R)
    a0 = math.atan2(p0[1] - c1[1], p0[0] - c1[0])
    a1 = Arc(c1, R, a0, sg * phi)
    pm, hm = a1.at(a1.L)
    c2 = (pm[0] - sg * (-math.sin(hm)) * R, pm[1] - sg * math.cos(hm) * R)
    a2 = Arc(c2, R, math.atan2(pm[1] - c2[1], pm[0] - c2[0]), -sg * phi)
    pe, _ = a2.at(a2.L)
    return a1, a2, pe, 2.0 * R * math.sin(phi)


def reverse_between(p0, p1, h0):
    """the symmetric reverse curve (two equal arcs) between two points on parallel lines of
    heading h0; returns (arc1, arc2, R)."""
    t = (math.cos(h0), math.sin(h0))
    nl = (-t[1], t[0])
    dx, dd = p1[0] - p0[0], p1[1] - p0[1]
    along = dx * t[0] + dd * t[1]
    off = dx * nl[0] + dd * nl[1]
    R = ((along / 2) ** 2 + (off / 2) ** 2) / abs(off)
    a1, a2, _, _ = reverse_curve(p0, h0, off, R)
    return a1, a2, R


# ================================================================ HIGH LINE (track centre)
H_BUF = (-235.0, -113.0)       # VESPER high buffers (RESERVATIONS.md, HOTEL VESPER 3)
H_FACE_X = -168.3              # the arc begins 0.7 m outside the hotel's base block face (x -169)
H_X = 149.6                    # the E|F canyon axis: the track centre north of the R 55 arc
R_FRONT_A2 = 125.0             # the plan's R 125: the FRONT face's radius (the correction)
LOOP_OFF, LOOP_R = 4.0, 60.0   # COURIER loop: roads 4 m either side of the axis, R 60 S-curves
LOOP_D3 = 196.4                # the loop's north switch (in the F2|F3 row canyon)
D4_OFF, D4_TURNOUT_R, D4_LEN = 4.5, 60.0, 120.2   # D4 loop: 4.5 m to the left, ends at arcade s -10
D4_S_END = -10.0

# the R 120 arc of PLAN.md joined the FRONT line. Joining the TRACK centre line (w 2.6) from the
# same start at x -168.3 needs: centre (-168.3, -113 + R), distance from the centre to the line
# w = 2.6 equal to R.
_o = ARC_O
_k = (H_FACE_X - _o[0]) * ARC_N[0] + (H_BUF[1] - _o[1]) * ARC_N[1]
R1 = (W_C - _k) / (ARC_N[1] - 1.0)
C1 = (H_FACE_X, H_BUF[1] + R1)
S_T1 = (C1[0] - _o[0]) * ARC_DIR[0] + (C1[1] - _o[1]) * ARC_DIR[1]     # tangent point on the arcade (s)
PE = W(S_EAST)                                     # pier 2: the R 125 arc's tangent point (front)
C2 = (PE[0] - ARC_N[0] * R_FRONT_A2, PE[1] - ARC_N[1] * R_FRONT_A2)
R2 = R_FRONT_A2 + W_C                              # the track centre on the R 125 arc: 127.6
R3 = H_X - C2[0]                                   # the joining R 55 arc, exact
C3 = (C2[0], C2[1] + R2 + R3)
D_SWITCH = C3[1]                                   # the COURIER loop's south switch (tangent point)

_h_el = [
    Straight(H_BUF, (H_FACE_X, H_BUF[1])),
    Arc(C1, R1, -math.pi / 2, THETA),
    Straight(W(S_T1, W_C), W(S_EAST, W_C)),
    Arc(C2, R2, math.pi / 2 + THETA, -THETA),
    Arc(C3, R3, -math.pi / 2, math.pi / 2),
]
_wa, _wb, _wend, LOOP_S = reverse_curve((H_X, D_SWITCH), math.pi / 2, LOOP_OFF, LOOP_R)
LOOP_D1 = D_SWITCH + LOOP_S
LOOP_D2 = LOOP_D3 - LOOP_S
_wc, _wd, _, _ = reverse_curve((H_X + LOOP_OFF * -1.0, LOOP_D2), math.pi / 2, -LOOP_OFF, LOOP_R)
# the main line runs through the WEST road (phase 1 trains stand there; the stair lands on it)
NORTH_TERMINI = {   # the high line's north terminus: ONE swappable entry (owner question 1, THE GARDENS)
    "NORTH_HILL": {"buffers_d": 458.0, "platform_d": (400.0, 458.0), "status": "PLAN.md (phase 2)"},
    "GARDENS_A": {"buffers_d": 558.0, "platform_d": (497.0, 557.0), "status": "candidate (Gardens site A, not agreed)"},
}
NORTH_TERMINUS = "NORTH_HILL"
H_END_D = NORTH_TERMINI[NORTH_TERMINUS]["buffers_d"]
H = Track("H", _h_el + [_wa, _wb, Straight((H_X - LOOP_OFF, LOOP_D1), (H_X - LOOP_OFF, LOOP_D2)), _wc, _wd,
                       Straight((H_X, LOOP_D3), (H_X, H_END_D))])
_ea, _eb, _, _ = reverse_curve((H_X, D_SWITCH), math.pi / 2, -LOOP_OFF, LOOP_R)
_ec, _ed, _, _ = reverse_curve((H_X + LOOP_OFF, LOOP_D2), math.pi / 2, LOOP_OFF, LOOP_R)
H_COURIER_E = Track("H_COURIER_E", [_ea, _eb, Straight((H_X + LOOP_OFF, LOOP_D1), (H_X + LOOP_OFF, LOOP_D2)), _ec, _ed])


def h_c_of_s(s):
    """main-line chainage of arcade s (valid on the straight, s >= S_T1)."""
    return H.c0[2] + (s - S_T1)


C_SWITCH = H.c0[5]                              # COURIER south switch
C_LOOP_N = H.c0[10]                             # COURIER north switch


# the D4 loop road: lateral offset to the LEFT of the main line, a reverse curve of R 60
# (relative) at each end; chainage = the main line's chainage.
D4_C1 = h_c_of_s(D4_S_END)
D4_C0 = D4_C1 - D4_LEN
D4_TO = 2.0 * math.sqrt(D4_TURNOUT_R ** 2 - (D4_TURNOUT_R - D4_OFF / 2) ** 2)    # 32.55 m
# fouling: two trains side by side are clear where their track centres are FOUL_SEP apart
FOUL_SEP = 2 * 1.6 + 0.4
D4_FOUL = D4_TO - math.sqrt(D4_TURNOUT_R ** 2 - (D4_TURNOUT_R - (D4_OFF - FOUL_SEP)) ** 2)   # 22.20 m from each loop end
COURIER_FOUL = 60.0 * math.acos(1.0 - FOUL_SEP / 60.0)                                     # 20.89 m from each switch


def d4_off(c):
    u = c - D4_C0
    v = D4_C1 - c
    def rc(x):          # one reverse curve, 0 -> D4_OFF over D4_TO
        x = max(0.0, min(D4_TO, x))
        R = D4_TURNOUT_R
        if x <= D4_TO / 2:
            return R - math.sqrt(R * R - x * x)
        return D4_OFF - (R - math.sqrt(R * R - (D4_TO - x) ** 2))
    return min(rc(u), rc(v))


def d4_road(c):
    p, h = H.at(c)
    o = d4_off(c)
    return (p[0] - math.sin(h) * o, p[1] + math.cos(h) * o)


# structure of the single track: the front face 2.6 m to the RIGHT of the track (heading east /
# north), the back face 2.0 m to its LEFT: today's arcade cross-section, kept everywhere.
STRUCT_RIGHT, STRUCT_LEFT = W_C, W_WALL - W_C


def h_edges(c):
    p, h = H.at(c)
    nl = (-math.sin(h), math.cos(h))
    return ((p[0] - nl[0] * STRUCT_RIGHT, p[1] - nl[1] * STRUCT_RIGHT),
            (p[0] + nl[0] * STRUCT_LEFT, p[1] + nl[1] * STRUCT_LEFT))


# piers of the new structure east of pier 2 (front face on the R 125 front arc, the pitch of today's
# arcade). The first is moved so that its most westerly point is not west of today's pier 3
# (getaway condition 1): front-arc length a with R sin(a / R) = pier 3's s0 - S_EAST.
P3_S0 = pier_s(3)[0]
A_P3 = R_FRONT_A2 * math.asin((P3_S0 - S_EAST) / R_FRONT_A2)


def front_arc_point(a, w=0.0):
    """point at front-arc length a from pier 2 on the R 125 arc, w to the left (outward)."""
    ang = math.pi / 2 + THETA - a / R_FRONT_A2
    r = R_FRONT_A2 + w
    return (C2[0] + r * math.cos(ang), C2[1] + r * math.sin(ang))


def pier_poly_front(a0, a1):
    return [front_arc_point(a0, 0.0), front_arc_point(a1, 0.0), front_arc_point(a1, W_WALL), front_arc_point(a0, W_WALL)]


# ================================================================ UNDERLINE (two tracks)
U_N_D, U_S_D = -101.0, -109.0         # the city: north track (eastbound), south track (westbound)
YARD_N_D, YARD_S_D = -2.0, -8.0       # the yard viaduct (mailyard/regions/tubes.gd TRACK_N / TRACK_V)
HARB_S_D = -26.0                      # the rail head's south track (TRACK_S -136)
X_HARB0, X_THROAT0, X_THROAT1 = -3545.0, -3240.0, -3170.0
X_S0, X_S1, X_CEN_BUF = -585.0, -375.0, 868.0

_n1, _n2, RN = reverse_between((X_S0, YARD_N_D), (X_S1, U_N_D), 0.0)
U_N = Track("U_N", [Straight((X_HARB0, YARD_N_D), (X_S0, YARD_N_D)), _n1, _n2, Straight((X_S1, U_N_D), (X_CEN_BUF, U_N_D))])
_y1, _y2, RY = reverse_between((X_THROAT0, HARB_S_D), (X_THROAT1, YARD_S_D), 0.0)
_s1, _s2, RS = reverse_between((X_S0, YARD_S_D), (X_S1, U_S_D), 0.0)
U_S = Track("U_S", [Straight((X_HARB0, HARB_S_D), (X_THROAT0, HARB_S_D)), _y1, _y2,
                    Straight((X_THROAT1, YARD_S_D), (X_S0, YARD_S_D)), _s1, _s2,
                    Straight((X_S1, U_S_D), (X_CEN_BUF, U_S_D))])


def crossover(x0, d0, d1, R):
    """a crossover from (x0, d0) heading east to the parallel track d1 (R = each arc)."""
    a1, a2, pe, L = reverse_curve((x0, d0), 0.0, d1 - d0, R)
    return [a1, a2], pe


def u_x_of(track, x):
    """chainage of the point of a U track at world x (the city part, x >= X_S1)."""
    return track.c0[-1] + (x - X_S1)


def compare(dump_path, tol=0.01):
    """The game's numbers (rail_check.gd's dump) against these. Returns the list of differences."""
    import json
    d = json.load(open(dump_path, encoding="utf-8"))
    n = d["numbers"]
    bad, lines = [], []
    def chk(name, game, ours):
        diff = max(abs(a - b) for a, b in zip(game, ours)) if isinstance(game, (list, tuple)) else abs(game - ours)
        lines.append("%-14s game %-40s railgeo %-40s %s" % (name, str([round(x, 3) for x in game] if isinstance(game, list) else round(game, 3)),
                     str([round(x, 3) for x in ours] if isinstance(ours, (list, tuple)) else round(ours, 3)), "ok" if diff <= tol else "DIFF %.4f" % diff))
        if diff > tol:
            bad.append(name)
    chk("R1", n["R1"], R1); chk("C1", n["C1"], C1); chk("S_T1", n["S_T1"], S_T1)
    chk("C2", n["C2"], C2); chk("R2", n["R2"], R2); chk("R3", n["R3"], R3); chk("C3", n["C3"], C3)
    chk("H chainages", n["H_c0"], H.c0); chk("H length", n["H_len"], H.L)
    chk("D4 loop", n["D4"], [D4_C0, D4_C1]); chk("pier 3'", n["pier3_arc"], [A_P3, A_P3 + PIER_W])
    chk("switch", n["switch"], H.at(C_SWITCH)[0]); chk("painted c", n["paint_c"], [h_c_of_s(-1), h_c_of_s(47)])
    chk("U_N length", n["U_N_len"], U_N.L); chk("U_S length", n["U_S_len"], U_S.L)
    for nm, tr in (("H", H), ("H_COURIER_E", H_COURIER_E), ("U_N", U_N), ("U_S", U_S)):
        g = d["geometry"][nm]
        worst = 0.0
        for i, p in enumerate(g["pts"][:-1]):
            c = g["c_min"] + g["step"] * i
            worst = max(worst, math.dist(p, tr.at(c)[0]))
        lines.append("%-14s %d sampled points, worst %.4f m %s" % (nm, len(g["pts"]), worst, "ok" if worst <= tol else "DIFF"))
        if worst > tol:
            bad.append(nm)
    g = d["geometry"]["H_D4_LOOP"]
    worst = max(math.dist(p, d4_road(g["c_min"] + g["step"] * i)) for i, p in enumerate(g["pts"][:-1]))
    lines.append("%-14s %d sampled points, worst %.4f m %s" % ("H_D4_LOOP", len(g["pts"]), worst, "ok" if worst <= tol else "DIFF"))
    if worst > tol:
        bad.append("H_D4_LOOP")
    return bad, lines


if __name__ == "__main__" and len(__import__("sys").argv) > 2 and __import__("sys").argv[1] == "--compare":
    import sys
    bad, lines = compare(sys.argv[2])
    print("\n".join(lines))
    print("railgeo.py and the game's data: %s" % ("AGREE (1 cm)" if not bad else "DIFFER: " + ", ".join(bad)))
    sys.exit(1 if bad else 0)

if __name__ == "__main__":
    f = lambda p: "(%.2f, %.2f)" % p
    print("ARC_O", f(ARC_O), "heading %.4f deg" % math.degrees(THETA))
    print("H: R1 %.2f centre %s, tangent on the arcade at s %.2f %s" % (R1, f(C1), S_T1, f(W(S_T1, W_C))))
    print("H: R125 front centre %s; track centre R %.2f; ends %s" % (f(C2), R2, f(H.els[3].at(H.els[3].L)[0])))
    print("H: R55 joining arc: R %.3f centre %s, ends %s = the COURIER south switch d %.2f" % (R3, f(C3), f(H.els[4].at(H.els[4].L)[0]), D_SWITCH))
    print("H: loop S-curves %.2f m; roads x %.1f / %.1f from d %.2f to %.2f; north switch d %.1f" % (LOOP_S, H_X - 4, H_X + 4, LOOP_D1, LOOP_D2, LOOP_D3))
    print("H: chainage: tangent T1 %.2f, pier 2 (s 59.7) %.2f, R55 start %.2f, south switch %.2f, north switch %.2f, end %.2f" %
          (H.c0[2], H.c0[3], H.c0[4], C_SWITCH, C_LOOP_N, H.L))
    print("H: painted stretch s -1..47 = c %.2f..%.2f; D4 loop c %.2f..%.2f (turnouts %.2f m, clear %.2f m; fouling %.2f m from each end, %.2f m between)" %
          (h_c_of_s(-1), h_c_of_s(47), D4_C0, D4_C1, D4_TO, D4_LEN - 2 * D4_TO, D4_FOUL, D4_LEN - 2 * D4_FOUL))
    print("H: COURIER loop fouling %.2f m from each switch (track centres %.1f m apart)" % (COURIER_FOUL, FOUL_SEP))
    for t in (H, H_COURIER_E, U_N, U_S):
        j = t.joints()
        print("%-12s length %8.2f  worst joint %.4f m / %.4f deg; min radius %.1f" % (t.name, t.L, max(a[1] for a in j), max(abs(a[2]) for a in j), min(e.radius() for e in t.els)))
    # E3's south-east corner against the deck
    best = (1e9, 0)
    for i in range(0, 4000):
        c = H.c0[3] + (H.c0[5] - H.c0[3]) * i / 4000
        for e in h_edges(c):
            pass
        p, h = H.at(c)
        nl = (-math.sin(h), math.cos(h))
        # the deck strip: from right edge to left edge; distance from the corner to the strip
        q = (135.0, 45.0)
        dx, dd = q[0] - p[0], q[1] - p[1]
        t_ = dx * math.cos(h) + dd * math.sin(h)
        if abs(t_) > 0.6:
            continue
        lat = dx * nl[0] + dd * nl[1]
        dist = max(0.0, lat - STRUCT_LEFT) if lat > 0 else max(0.0, -lat - STRUCT_RIGHT)
        best = min(best, (dist, c))
    print("E3 south-east corner (135, 45): %.2f m clear of the deck (at c %.1f)" % best)
    # the deck against PLAN.md's old line, x 80..125 (getaway model: 2.3 right .. 4.6 left)
    oldR125c, oldR55c = (94.6, -112.3), (94.6, 67.7)
    def old_line_lat(p):
        """signed lateral (+ = left of the old line heading east/north) and nearest point."""
        # old line: the front-face R 125 arc to (94.6, 12.7), then R 55 to (149.6, 67.7)
        if p[0] <= 94.6:
            r = math.dist(p, oldR125c)
            return r - 125.0
        r = math.dist(p, oldR55c)
        return 55.0 - r
    lo, hi = 1e9, -1e9
    for i in range(0, 6001):
        c = H.c0[2] + (H.c0[5] - H.c0[2]) * i / 6000
        for e, side in zip(h_edges(c), ("right", "left")):
            if 80.0 <= e[0] <= 125.0:
                v = old_line_lat(e)
                lo, hi = min(lo, v), max(hi, v)
    print("deck envelope against PLAN.md's line for x 80..125: from %.2f m right to %.2f m left (model allows 2.3 right, 4.6 left)" % (-lo, hi))
    # the first pier east of pier 2 and the getaway car's line
    car = [(-25.8, 23.6), (36.7, 2.1), (50.6, -2.3), (62.0, -4.0)]
    def seg_dist(p, a, b):
        ax, ad = b[0] - a[0], b[1] - a[1]
        t_ = max(0.0, min(1.0, ((p[0] - a[0]) * ax + (p[1] - a[1]) * ad) / (ax * ax + ad * ad)))
        return math.dist(p, (a[0] + ax * t_, a[1] + ad * t_))
    def poly_to_car(poly):
        best = 1e9
        for i in range(len(poly)):
            a, b = poly[i], poly[(i + 1) % len(poly)]
            for k in range(41):
                p = (a[0] + (b[0] - a[0]) * k / 40, a[1] + (b[1] - a[1]) * k / 40)
                for j in range(len(car) - 1):
                    best = min(best, seg_dist(p, car[j], car[j + 1]))
        return best
    ours = pier_poly_front(A_P3, A_P3 + PIER_W)
    theirs = pier_poly_front(27.1, 33.88)
    def centred(a0, a1):
        return [front_arc_point(a0, -2.3), front_arc_point(a1, -2.3), front_arc_point(a1, 2.3), front_arc_point(a0, 2.3)]
    print("first pier east of pier 2: front arc %.2f..%.2f m from pier 2, west-face point at old s %.2f (today's pier 3 at %.2f)" %
          (A_P3, A_P3 + PIER_W, arc_sw(front_arc_point(A_P3))[0], P3_S0))
    print("   corners", " ".join(f(p) for p in ours))
    print("   plan distance to the car's centre line: ours %.2f m, the getaway model's pier %.2f m, a centred pier %.2f m (minus 1.3 m half hull: %.2f / %.2f / %.2f)" %
          (poly_to_car(ours), poly_to_car(theirs), poly_to_car(centred(27.1, 33.88)),
           poly_to_car(ours) - 1.3, poly_to_car(theirs) - 1.3, poly_to_car(centred(27.1, 33.88)) - 1.3))
    print("U: S-curve radii north %.2f south %.2f; yard throat R %.2f" % (RN, RS, RY))
    print("U_N chainage at x -375 %.2f; U_S %.2f" % (U_N.c0[-1], U_S.c0[-1]))
