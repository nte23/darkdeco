"""Round 4 drawings of the walk structure (pure Python, matplotlib):
  section through one band (both lanes) and one palm well, and a plan of one lap with bands, public and
  private runs. Writes into screenshots/gardens/_work/next/.
usage: python draw_walk.py [--preset mid] [--band band_S7] [--hall B] [--lap 2]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = "C:/code/darkdeco/screenshots/gardens/_work/next"


def _arg(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        return sys.argv[i + 1]
    return default


PRESET = _arg("--preset", "mid")
os.environ["SPIRAL2_PRESET"] = PRESET
import numpy as np  # noqa: E402
import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Rectangle, Polygon  # noqa: E402
import spiral2_model as M  # noqa: E402

ROCK = "#3c4a52"
LANE_A = "#2f7fbf"
LANE_B = "#d98b2b"
OTHER = "#9aa7ad"


def rock_image(fn, u0, u1, y0, y1, du=0.3):
    us = np.arange(u0, u1, du)
    ys = np.arange(y0, y1, du)
    img = np.zeros((len(ys), len(us)))
    for j, y in enumerate(ys):
        for i, u in enumerate(us):
            x, z = fn(u)
            img[j, i] = 1.0 if M._solid_rock_at(x, y, z) else 0.0
    return img


def piece_profile(p, fn, u0, u1, du=0.1):
    """the piece's cut along the section line: list of (u, top, bottom) where the line crosses it"""
    out = []
    u = u0
    while u <= u1:
        x, z = fn(u)
        rc = p["rect"]
        if rc[0] - 1e-6 <= x <= rc[1] + 1e-6 and rc[2] - 1e-6 <= z <= rc[3] + 1e-6:
            top = M._piece_top(p, x, z)
            bot = top - p["slab"] if p["kind"] == "flight" else p["y0"]
            out.append((u, top, bot))
        u += du
    return out


def draw_cut(ax, pieces, fn, u0, u1, colour):
    for p in pieces:
        pr = piece_profile(p, fn, u0, u1)
        if len(pr) < 2:
            continue
        us = [q[0] for q in pr]
        ax.fill_between(us, [q[2] for q in pr], [q[1] for q in pr], color=colour, lw=0)


def band_section(bid):
    b = [q for q in M.BAND_RUNS if q["id"] == bid][0]
    f, c = b["face"], b["a"]
    lo, hi = b["foot"]["level"], b["head"]["level"]
    # show up to five intervals from the foot, the head if close
    m_top = min(hi, lo + 5)
    ivs = [iv for iv in b["layout"]["intervals"] if iv["m"] < m_top]
    r_hi = M.E[f][lo] + 2.0
    r_lo = min(iv["back_r"] for iv in ivs) - 8.0
    y_lo, y_hi = M.LV[lo] - 4.0, M.LV[m_top] + 10.0
    fig, axs = plt.subplots(1, 2, figsize=(18, 9), sharey=True)
    for ax, lane, a_cut, col in ((axs[0], "A", c - M.BAND_W / 2.0 + M.BAND_LANE / 2.0, LANE_A),
                                 (axs[1], "B", c + M.BAND_W / 2.0 - M.BAND_LANE / 2.0, LANE_B)):
        fn = (lambda r, a=a_cut: M.to_xz(f, a, r))
        img = rock_image(fn, r_lo, r_hi, y_lo, y_hi)
        ax.imshow(img, origin="lower", extent=(r_lo, r_hi, y_lo, y_hi), cmap=matplotlib.colors.ListedColormap(
            ["#e9eef0", ROCK]), aspect="equal", interpolation="nearest")
        mine = [p for p in b["layout"]["pieces"] if p["kind"] in ("flight", "landing", "lintel")]
        draw_cut(ax, [p for p in mine if p.get("lane") == lane], fn, r_lo, r_hi, col)
        draw_cut(ax, [p for p in mine if p.get("lane") in ("tread", "back") or p["kind"] == "lintel"], fn, r_lo,
                 r_hi, "#5a8f4e")
        for m in range(lo, m_top + 1):
            ax.axhline(M.LV[m], color="#888", lw=0.4, ls=":")
            ax.text(r_hi - 0.5, M.LV[m] + 0.3, "L%d %.1f%s" % (m, M.LV[m], "  street" if M.is_street(f, m) else ""),
                    ha="right", fontsize=8, color="#333")
        for iv in ivs:
            ax.axvline(iv["back_r"], color="#b33", lw=0.4, ls="--")
        ax.set_xlim(r_hi, r_lo)          # the face on the left, into the mountain to the right
        ax.set_ylim(y_lo, y_hi)
        ax.set_xlabel("distance from the centre on face %s (m); the face is on the left" % f)
        ax.set_title("lane %s (cut at a = %.1f): %s" % (lane, a_cut, "climbs inward" if lane == "A" else
                                                         "climbs outward to the tread"), fontsize=11)
    axs[0].set_ylabel("height (m)")
    iv = ivs[0]
    fig.suptitle("%s %s: section through %s (face %s, a %.0f, %s to %s). Rock dark, lane flights blue/orange, "
                 "treads and back landings green. Flights %.2f deg, risers %.4f m; dashed red = back of each hall"
                 % (PRESET, "band", bid, f, c, b["foot"]["at"], b["head"]["at"], iv["slope_deg"], iv["riser"]),
                 fontsize=11)
    fig.tight_layout()
    path = os.path.join(OUT, "walk_band_section_%s_%s.png" % (PRESET, bid))
    fig.savefig(path, dpi=110)
    plt.close(fig)
    return path


def well_section(hid):
    h = [q for q in M.HALLS if q["id"] == hid][0]
    w = h["well"]
    rc = w["rect"]
    x_cut = rc[0] + M.WELL_LANE / 2.0                      # through the west lane and the portal
    z_lo, z_hi = rc[2] - 10.0, h["z_front"] + 6.0
    y_lo, y_hi = w["y"][0] - 8.0, w["shaft"]["y"][1] + 14.0
    fn = (lambda z: (x_cut, z))
    fig, ax = plt.subplots(figsize=(12, 12))
    img = rock_image(fn, z_lo, z_hi, y_lo, y_hi, du=0.35)
    ax.imshow(img, origin="lower", extent=(z_lo, z_hi, y_lo, y_hi), cmap=matplotlib.colors.ListedColormap(
        ["#e9eef0", ROCK]), aspect="equal", interpolation="nearest")
    wp = [p for p in M.WELL_PIECES if p["hall"] == hid]
    draw_cut(ax, wp, fn, z_lo, z_hi, LANE_A)
    # the other lanes in faint outline: landings at every turn on the south lane
    for ld in w["landings"]:
        if ld["lane"] == "south":
            ax.plot([ld["rect"][2], ld["rect"][3]], [ld["y"], ld["y"]], color=LANE_B, lw=2)
    for g in h["galleries"]:
        ax.plot([h["z_back"], h["z_back"] + 6.0], [g["y"], g["y"]], color="#5a8f4e", lw=4)
        ax.text(h["z_back"] + 6.5, g["y"], "gallery %.0f" % g["y"], fontsize=8, va="center")
    ax.axhline(h["y0"], color="#888", lw=0.5, ls=":")
    ax.text(z_hi - 1, h["y0"] + 0.5, "hall %s floor %.0f" % (hid, h["y0"]), ha="right", fontsize=9)
    ax.axhline(w["exit"]["y"], color="#888", lw=0.5, ls=":")
    ax.text(z_hi - 1, w["exit"]["y"] + 0.5, "exit %.0f: %s" % (w["exit"]["y"], w["exit"]["to"]), ha="right",
            fontsize=9)
    ax.axvline(h["z_back"], color="#b33", lw=0.6, ls="--")
    ax.text(h["z_back"] + 0.3, y_lo + 2, "back wall", color="#b33", fontsize=8, rotation=90)
    ax.set_xlim(z_lo, z_hi)
    ax.set_ylim(y_lo, y_hi)
    ax.set_xlabel("z (m, south = outward to the right)")
    ax.set_ylabel("height (m)")
    st = w["stair"]
    ax.set_title("%s: palm well of hall %s, section at x %.1f (west lane). %d turns of %.2f m, %d flights of %d "
                 "risers %.4f m at %.1f deg.\nBlue: west-lane flights cut; orange: south landings (one per "
                 "turn, at every gallery level); green: back galleries"
                 % (PRESET, hid, x_cut, w["turns"], w["turn_rise"], st["flights"], st["risers_per_flight"],
                    st["riser_m"], st["slope_deg"]), fontsize=10)
    fig.tight_layout()
    path = os.path.join(OUT, "walk_well_section_%s_%s.png" % (PRESET, hid))
    fig.savefig(path, dpi=110)
    plt.close(fig)
    return path


def lap_plan(lap):
    lo_m, hi_m = 5 + 8 * (lap - 1), 5 + 8 * lap
    fig, ax = plt.subplots(figsize=(14, 14))
    # the lap's streets
    for s in M.STRIPS[:20]:
        if lo_m <= s["m"] <= hi_m:
            a0, a1 = s["a"]
            r = s["r"]
            rc = M.rect_af(s["face"], a0, a1, r[0], r[1])
            ax.add_patch(Rectangle((rc[0], rc[2]), rc[1] - rc[0], rc[3] - rc[2], color="#d7d0c0", lw=0))
            cx, cz = (rc[0] + rc[1]) / 2.0, (rc[2] + rc[3]) / 2.0
            ax.text(cx, cz, s["id"], fontsize=9, ha="center", va="center")
    for L in M.LEDGES:
        if not (lo_m < L["m"] < hi_m):
            continue
        rc = L["rect"]
        col = "#2e8b3a" if L["public"] else ("#c23b22" if L.get("cut_off") else "#9a9a9a")
        ax.add_patch(Rectangle((rc[0], rc[2]), rc[1] - rc[0], rc[3] - rc[2], color=col, lw=0, alpha=0.85))
    for b in M.BAND_RUNS:
        if b["head"]["level"] <= lo_m or b["foot"]["level"] >= hi_m:
            continue
        f, c = b["face"], b["a"]
        m_mid = max(lo_m, b["foot"]["level"])
        tr = [v for k, v in b["layout"]["trims"].items() if lo_m <= k < hi_m]
        r_back = min(tr) if tr else min(b["layout"]["trims"].values())
        rc = M.rect_af(f, c - M.BAND_W / 2.0, c + M.BAND_W / 2.0, r_back, M.E[f][m_mid])
        ax.add_patch(Rectangle((rc[0], rc[2]), rc[1] - rc[0], rc[3] - rc[2], fill=False, ec="#1f4fb4", lw=1.6))
        x, z = M.to_xz(f, c, M.E[f][m_mid] + 8.0)
        ax.text(x, z, "%s\n%s-%s" % (b["id"][5:], b["foot"]["at"], b["head"]["at"]), fontsize=7, ha="center",
                va="center", color="#1f4fb4")
    for cb in M.COURT_BRIDGES:
        if lo_m < cb["m"] < hi_m:
            rc = cb["rect"]
            ax.add_patch(Rectangle((rc[0], rc[2]), rc[1] - rc[0], rc[3] - rc[2], color="#e0a800", lw=0))
    for pp in M.BAND_PARAPETS:
        if lo_m < [L["m"] for L in M.LEDGES if L["id"] == pp["run"]][0] < hi_m:
            rc = pp["rect"]
            ax.plot([(rc[0] + rc[1]) / 2.0], [(rc[2] + rc[3]) / 2.0], marker="|", color="k", ms=6)
    for h in M.HALLS:
        if lo_m <= h["m0"] < hi_m or lo_m < h["m1"] <= hi_m:
            rc = h["front_rect"]
            ax.add_patch(Rectangle((rc[0], rc[2]), rc[1] - rc[0], rc[3] - rc[2], fill=False, ec="#6a3d9a", lw=1.2))
            wr = h["well_rect"]
            ax.add_patch(Rectangle((wr[0], wr[2]), wr[1] - wr[0], wr[3] - wr[2], fill=False, ec="#6a3d9a", lw=1.2,
                                   ls="--"))
            ax.text(wr[0], wr[2] - 4, "well %s" % h["id"], fontsize=8, color="#6a3d9a")
    ext = max(M.EX, M.EZ) + 10.0
    ax.set_xlim(-ext, ext)
    ax.set_ylim(-ext, ext)
    ax.invert_yaxis()             # z grows downward: south (the city side) at the bottom of the sheet
    ax.set_aspect("equal")
    ax.set_xlabel("x (m, east to the right)")
    ax.set_ylabel("z (m, south = the city side, at the bottom)")
    pub = sum(1 for L in M.LEDGES if lo_m < L["m"] < hi_m and L["public"])
    pri = sum(1 for L in M.LEDGES if lo_m < L["m"] < hi_m and not L["public"])
    ax.set_title("%s lap %d (L%d-L%d): green public runs (%d), grey private runs (%d), blue bands (outline to the "
                 "back of their halls), yellow court bridges, black ticks parapets, purple halls and wells"
                 % (PRESET, lap, lo_m, hi_m, pub, pri), fontsize=10)
    fig.tight_layout()
    path = os.path.join(OUT, "walk_lap_plan_%s_lap%d.png" % (PRESET, lap))
    fig.savefig(path, dpi=100)
    plt.close(fig)
    return path


if __name__ == "__main__":
    bid = _arg("--band")
    if bid is None:
        cands = [b for b in M.BAND_RUNS if b["face"] == "S" and b["kind"] == "band" and b["head"]["level"] >= 13]
        bid = cands[0]["id"]
    print(band_section(bid))
    print(well_section(_arg("--hall", "B")))
    print(lap_plan(int(_arg("--lap", "2"))))
