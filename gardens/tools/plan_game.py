#!/usr/bin/env python3
"""plan_game.py -- the game's derived tables for THE GARDENS, written under "game" in the plan file.

    python gardens/tools/plan_game.py --preset mid|compact|broad|all [--verify] [--data-dir DIR]
    python gardens/tools/plan_game.py --preset mid --verify-only            check the stored "game", write nothing
    python gardens/tools/plan_game.py --preset mid --verify-only --mutate drop-soffit
                                                     (also move-barrier-out, move-barrier-in, drop-piece-item,
                                                      duplicate-barrier, low-barrier, railway-flag, game-format,
                                                      drop-floor-owner, stair-head-closed, open-stair-edge,
                                                      unowned-stair-piece, railway-piece-flag, walk-edge-air:
                                                      the checks must then fail; nothing is written)
    --pack / --no-pack   after the game tables, write and verify the packed form (plan_pack.run): by default
                         in every folder except the live gardens/data while it has no pack yet

    from plan_game import run;  run("mid", verify=True)  -> bool   (for export_plan.py; packs too)

It reads gardens/data/plan_PRESET.json, classifies the exported tables (pieces, light units, soffits,
barriers, private ledges, counts; DESIGN.md 1.4) and writes them back under the top-level key "game",
atomically (a temporary file, then os.replace). Every other key keeps its exact bytes. It never makes new
geometry: every box and rect below is read from or cut out of an exported table.

Coordinates are the model's: metres, x east, z SOUTH, y height, origin at the plinth centre; a plan rect is
[x0, x1, z0, z1]. Pure Python; it never starts Godot.

A file from model round 4 and later (band_pieces, well_pieces, rail_pieces, walk_graph ...) also gets:
private ledges from the model's own flags (ledges[].public), the model's parapets and rails as barrier boxes
(band_parapet, stair_parapet, trench_parapet, rail_parapet), boxes derived along every open stair, well,
court bridge and public ledge edge (edge_parapet, hole_parapet; EdgeScan), owners for every stair piece,
the railway flag from the model's railway.pieces list, and the walk lists of milestone M3 (walk_floors,
walk_edges, walk_links; camera_shells stays empty). A file without those tables gives exactly the old
tables (walk lists empty, and the verify says so).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import random
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
GARDENS = os.path.dirname(HERE)
DATA_DIR = os.path.join(GARDENS, "data")
PRESETS = ("compact", "mid", "broad")
GAME_FORMAT = 1
DIGITS = 4                      # floats are rounded to 0.1 mm, as the exporter does
INF = float("inf")

# pieces (DESIGN 3.1): street runs of 100-150 m along the level part
RUN_MIN, RUN_MAX = 100.0, 150.0
# barriers (DESIGN 0 and 6.1): meeting solids overlap 0.5 m; parapets are 0.3 m thick and 1.3 m high
OVERLAP = 0.5
PARAPET_W = 0.3
PARAPET_H = 1.3
# street edges (DESIGN 2.2 item 10, AGENTS.md railings): an uncovered stretch of a street's outer edge
# longer than this gets a parapet; a band's groove cut deeper than this into the edge is a notch
EDGE_GAP_MIN = 0.05
NOTCH_MIN = 0.05
# boxes that meet end to end touch (no overlap: two barriers never share a solid, AGENTS.md); the check
# allows this much overlap along a line before it calls two parallel boxes a duplicate
DUP_TOL = 0.05
# the floors check: every floors[] rect covered by the nav rule within this many m2; nav drops rect
# parts thinner than SLIVER (gardens/regions/nav.gd SLIVER)
FLOOR_TOL_M2 = 1.0
SLIVER = 0.05
# fallbacks only when the data does not carry the number (massing.flight_block, surface_rules)
FLIGHT_WALL_H = 1.2
LEDGE_PLANTER_H = 1.2
# private ledges (DESIGN 1.4, 6.3): the lap of villas and every ledge narrower than this (the cornices)
PRIVATE_LAP = 5
PRIVATE_DEPTH = 2.5
# soffits: pieces of a cell bottom thinner than this are rounding slivers, not soffits
MIN_SOFFIT = 0.05
# a tower owns what stands within this plan distance of its rect (galleries, stubs, lifts)
TOWER_NEAR = 25.0
# detail vertex estimates per piece (DESIGN 7: streets 115 per m, public ledges 8 per m, a hall 40,000);
# the rest (foot extras, summit, towers) is a guess, UNVERIFIED
STREET_VERTS_PER_M = 115
LEDGE_VERTS_PER_M = 8
HALL_VERTS = 40000
OTHER_VERTS = 20000
# shell vertex counts: a quad is two triangles of three vertices (builder.gd draws no shared vertices);
# a closed box drawn without its bottom is five quads
VERTS_PER_QUAD = 6
QUADS_PER_BOX = 5
# checks
Y_TOL = 0.05                    # a barrier stands on the surface within this
DROP = 0.15                     # the highest step the walker takes as floor (BUILD_BRIEF 6)
SIDE_PROBE = 0.3                # how far beside a barrier the edge check looks
SEED = 1

# --- the walk structure of model round 4 and later (band_pieces, well_pieces, ...; none in older files) ---
# open stair edges (task of 10 December, decision 6): a step of at most JUNCTION between two walk surfaces
# across an edge is a junction (no barrier); a larger drop with no wall gets a box
JUNCTION = 0.5
SCAN_STEP = 0.5                 # sample spacing along a walk piece's side
SCAN_OUT = 0.15                 # the samples look this far inside and outside the side
WALL_PROBES = (0.4, 0.9)        # a side is walled when the mass is solid this high above the walk on both
JUNCTION_END = PARAPET_W + 0.05  # the stair-heads check ignores junction samples this close to a side's end
PLANTER_ROUND = 0.005           # half the 0.01 m rounding of ledges[].planter_w (gardens pairing)
BAND_PARAPET_NEAR = 1.0         # a private run's end within this of a band parapet's a is closed by it
# a closed wall beside a stair or well walk (DESIGN 6.1: "wall 4 m behind every walk") for the walk edges
WALL_H = 4.0
# vertex estimates of the walk structure (DESIGN 7 style; UNVERIFIED until the stairs kit measures them):
# a riser and its tread are two quads, plus rails and nosing; a landing or court bridge a few quads; a
# lap-5 pavilion or kiosk a small building
STAIR_VERTS_PER_RISER = 24
STAIR_VERTS_PER_LANDING = 60
PAVILION_VERTS = 2000
# kinds of barrier boxes from the model's own parapet records and from the edge scan (their heights are
# checked against their source: see barrier_height)
MODEL_PARAPETS = ("band_parapet", "stair_parapet", "trench_parapet", "rail_parapet")
BARRIER_PIECE_TABLES = ("rail_pieces",)     # piece tables whose every piece is a barrier (model round 6)
DERIVED_PARAPETS = ("court_parapet", "edge_parapet", "hole_parapet")
WALK_PIECE_KINDS = ("flight", "landing")

# tables this tool reads; any other top-level key is printed as a note (new tables appear with model fixes)
KNOWN = {"about", "params", "constants", "levels", "face_frame", "site", "footprint", "plinth", "market_ring",
         "strips", "corner_flights", "cells", "exposed", "cuts", "bands", "stairs", "halls", "halt", "rail",
         "piers", "railway", "crown", "towers", "bridges", "berths", "solids", "lifts", "floors", "laps", "shops",
         "homes", "ledges", "street_planters", "gardens", "signs", "landmarks", "cameras", "routes", "massing",
         "surface_rules", "counts", "game",
         # model round 4 and 5 (README "After model round 4"): read below
         "band_stairs", "band_pieces", "well_pieces", "wells", "columns", "lintels", "court_bridges",
         "band_parapets", "public_runs", "cut_off_runs", "walk_graph", "viaduct", "footbridge_piers",
         "gallery_columns", "lap5",
         # model round 6: the rails and parapets as solid pieces (tread edges, palm wells, court bridges)
         "rail_pieces",
         # the model's placement tables: read by nobody in the game (they explain where the bands stand)
         "band_stacks", "band_added", "public_segments"}
# the tables of model round 4 and later: a file without them is an older export, not a broken one (no note)
LATER_TABLES = {"band_stairs", "band_pieces", "well_pieces", "wells", "columns", "lintels", "court_bridges",
                "band_parapets", "public_runs", "cut_off_runs", "walk_graph", "viaduct", "footbridge_piers",
                "gallery_columns", "lap5", "rail_pieces", "band_stacks", "band_added", "public_segments"}
# tables whose items the detail pieces own (DESIGN 3.1) and the light units own (3.2); a table missing
# from a file is skipped
PIECE_TABLES = ("strips", "corner_flights", "ledges", "street_planters", "shops", "gardens", "stairs", "bridges",
                "berths", "floors", "lifts", "solids", "signs", "halls", "towers", "piers", "halt", "rail", "crown",
                # model round 4 and 5
                "band_stairs", "band_pieces", "well_pieces", "wells", "columns", "lintels", "court_bridges",
                "band_parapets", "footbridge_piers", "gallery_columns", "viaduct", "rail_pieces")
LIGHT_TABLES = ("homes", "shops", "signs", "halls", "band_stairs")
# tables that must be there, or nothing sensible can be made
REQUIRED = ("about", "levels", "face_frame", "strips", "cells")


def path_for(preset, data_dir=None):
    return os.path.join(data_dir or DATA_DIR, "plan_%s.json" % preset)


def rnd(o):
    """floats rounded like the exporter; infinities are not plain data"""
    if isinstance(o, float):
        if o != o or o in (INF, -INF):
            raise ValueError("not a finite number")
        v = round(o, DIGITS)
        return 0.0 if v == 0 else v
    if isinstance(o, (list, tuple)):
        return [rnd(v) for v in o]
    if isinstance(o, dict):
        return {k: rnd(v) for k, v in o.items()}
    return o


# ---------------------------------------------------------------------------------------------
# the raw file: top-level keys with their exact bytes
# ---------------------------------------------------------------------------------------------
def split_top(text):
    """[(key, raw value text)] in file order, without parsing the values into Python"""
    dec = json.JSONDecoder()
    n = len(text)

    def ws(i):
        while i < n and text[i] in " \t\r\n":
            i += 1
        return i
    i = ws(0)
    if i >= n or text[i] != "{":
        raise ValueError("the plan file is not a JSON object")
    i = ws(i + 1)
    out = []
    while i < n and text[i] != "}":
        key, i = dec.raw_decode(text, i)
        i = ws(i)
        if text[i] != ":":
            raise ValueError("bad JSON near key %r" % key)
        i = ws(i + 1)
        _, j = dec.raw_decode(text, i)
        out.append((key, text[i:j]))
        i = ws(j)
        if i < n and text[i] == ",":
            i = ws(i + 1)
    return out


def join_top(parts):
    """the exporter's layout (export_plan.write_json): one key per line"""
    return "{\n" + ",\n".join("%s:%s" % (json.dumps(k), raw) for k, raw in parts) + "\n}\n"


def write_game(path, text, game):
    """replace or append "game"; every other key keeps its bytes; temporary file, then os.replace"""
    parts = [(k, raw) for k, raw in split_top(text) if k != "game"]
    raw = json.dumps(game, separators=(",", ":"), ensure_ascii=True, allow_nan=False)
    new = join_top(parts + [("game", raw)])
    # prove that nothing else moved: the same keys with the same bytes, in the same order
    again = [(k, r) for k, r in split_top(new) if k != "game"]
    if again != parts:
        raise RuntimeError("rewriting would change other keys; nothing written")
    tmp = path + ".game.tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(new)
    os.replace(tmp, path)
    return len(new.encode("utf-8")), len(raw)


# ---------------------------------------------------------------------------------------------
# small geometry
# ---------------------------------------------------------------------------------------------
def rect_overlap(a, b, e=1e-6):
    return a[0] < b[1] - e and b[0] < a[1] - e and a[2] < b[3] - e and b[2] < a[3] - e


def rect_minus(r, cut):
    """r minus cut, as up to four rects"""
    if not rect_overlap(r, cut):
        return [r]
    x0, x1, z0, z1 = r
    cx0, cx1, cz0, cz1 = max(x0, cut[0]), min(x1, cut[1]), max(z0, cut[2]), min(z1, cut[3])
    out = []
    if z0 < cz0:
        out.append([x0, x1, z0, cz0])
    if cz1 < z1:
        out.append([x0, x1, cz1, z1])
    if x0 < cx0:
        out.append([x0, cx0, cz0, cz1])
    if cx1 < x1:
        out.append([cx1, x1, cz0, cz1])
    return out


def in_rect(rc, x, z, e=1e-6):
    return rc[0] - e <= x <= rc[1] + e and rc[2] - e <= z <= rc[3] + e


def rect_dist(rc, x, z):
    dx = max(rc[0] - x, 0.0, x - rc[1])
    dz = max(rc[2] - z, 0.0, z - rc[3])
    return math.hypot(dx, dz)


def is_rect(v):
    return isinstance(v, list) and len(v) == 4 and all(isinstance(t, (int, float)) for t in v)


def is_pt(v):
    return isinstance(v, list) and len(v) in (2, 3) and all(isinstance(t, (int, float)) for t in v)


class Box:
    """an axis box that grows; empty until the first point"""

    def __init__(self):
        self.lo = [INF, INF, INF]
        self.hi = [-INF, -INF, -INF]

    def add(self, x, y, z):
        for i, v in enumerate((x, y, z)):
            if v is None:
                continue
            self.lo[i] = min(self.lo[i], v)
            self.hi[i] = max(self.hi[i], v)

    def add_box(self, b):
        if b is not None and not b.empty():
            self.add(*b.lo)
            self.add(*b.hi)

    def empty(self):
        return any(self.lo[i] > self.hi[i] for i in range(3))

    def flat(self):
        return None if self.empty() else self.lo + self.hi

    def holds(self, b, e=0.01):
        if b is None or b.empty():
            return True
        return all(self.lo[i] - e <= b.lo[i] and b.hi[i] <= self.hi[i] + e for i in range(3))


# ---------------------------------------------------------------------------------------------
# the plan, read once
# ---------------------------------------------------------------------------------------------
class Plan:
    def __init__(self, data, notes):
        self.d = data
        self.notes = notes
        ff = data["face_frame"]
        self.faces = list(ff.get("faces", ["S", "W", "N", "E"]))
        self.A = {f: ff["a_of_xz"][f] for f in self.faces}
        self.R = {f: ff["r_of_xz"][f] for f in self.faces}
        lv = data["levels"]
        self.lv = lv["lv"]
        self.m_top = int(lv.get("m_top", len(self.lv) - 1))
        self.strips = data.get("strips", [])
        self.strip_by_id = {s["id"]: s for s in self.strips}
        self.floors = {f["id"]: f for f in data.get("floors", [])}
        self.halls = data.get("halls", [])
        self.towers = data.get("towers", [])
        rules = data.get("surface_rules", {})
        self.stair_w = rules.get("stair_w", data.get("params", {}).get("stair_w"))
        self.planter_raise = rules.get("planter_raise", LEDGE_PLANTER_H)
        fb = data.get("massing", {}).get("flight_block", {})
        self.wall_h = fb.get("side_wall_h", FLIGHT_WALL_H)
        if "side_wall_h" not in fb:
            notes.append("massing.flight_block.side_wall_h missing: flight walls use %.2f m" % FLIGHT_WALL_H)
        if "planter_raise" not in rules:
            notes.append("surface_rules.planter_raise missing: ledge planters use %.2f m" % LEDGE_PLANTER_H)
        # streets per face, by level: the lap of a ledge is the lap of the highest street below it
        self.streets = {f: sorted((int(s["m"]), int(s["lap"]), s["id"]) for s in self.strips
                                  if s["face"] == f and int(s["m"]) < self.m_top) for f in self.faces}
        # each hall's footprint: the bounding rect of its glass front, courts, well and bridge
        self.hall_fp = []
        for h in self.halls:
            rs = [h.get("front_rect")] + [(h.get(k) or {}).get("rect") for k in ("lift_court", "light_court",
                                                                               "bridge")]
            rs += [h.get("well_rect")]
            rs = [r for r in rs if is_rect(r)]
            fp = [min(r[0] for r in rs), max(r[1] for r in rs), min(r[2] for r in rs), max(r[3] for r in rs)]
            top = max(h.get("y1", 0.0), (h.get("gable") or {}).get("crest_y", 0.0))
            self.hall_fp.append((h["id"], fp, h["y0"], top))
        # what generation of data this is (each switch reads the data, never a list of names)
        self.has_pieces = bool(data.get("band_pieces") or data.get("well_pieces"))
        self.model_public = any(isinstance(L, dict) and "public" in L for L in data.get("ledges", []))
        self.slab = (data.get("constants") or {}).get("slab")
        # the band stair halls by id: the face and centre a of each (band_stairs, else bands.runs)
        self.band_at = {}
        for b in (data.get("band_stairs") or (data.get("bands") or {}).get("runs") or []):
            if isinstance(b, dict) and b.get("id") and b.get("face") in self.faces and \
                    isinstance(b.get("a"), (int, float)):
                self.band_at[b["id"]] = (b["face"], float(b["a"]))

    # the face frame ----------------------------------------------------------------------------
    def a(self, f, x, z):
        return self.A[f][0] * x + self.A[f][1] * z

    def r(self, f, x, z):
        return self.R[f][0] * x + self.R[f][1] * z

    def xz(self, f, a, r):
        return (self.A[f][0] * a + self.R[f][0] * r, self.A[f][1] * a + self.R[f][1] * r)

    def face_of(self, x, z):
        return max(self.faces, key=lambda f: self.r(f, x, z))

    def frame_rect(self, f, a0, a1, r0, r1):
        pts = [self.xz(f, a, r) for a in (a0, a1) for r in (r0, r1)]
        return [min(p[0] for p in pts), max(p[0] for p in pts), min(p[1] for p in pts), max(p[1] for p in pts)]

    def a_range(self, f, rc):
        vals = [self.a(f, x, z) for x in (rc[0], rc[1]) for z in (rc[2], rc[3])]
        return min(vals), max(vals)

    def clip_rect(self, f, rc, a0, a1):
        """the part of a plan rect between a0 and a1 along face f's a (axis-aligned frames only)"""
        ax, az = self.A[f]
        s = ax if abs(ax) > 0.5 else az          # a = s * x or a = s * z, s = +1 or -1
        lo, hi = sorted((a0 * s, a1 * s))
        out = list(rc)
        if abs(ax) > 0.5:
            out[0], out[1] = max(rc[0], lo), min(rc[1], hi)
        else:
            out[2], out[3] = max(rc[2], lo), min(rc[3], hi)
        if out[0] > out[1] or out[2] > out[3]:
            return None
        return out

    def lap_of(self, f, m):
        lap = 0
        for sm, slap, _ in self.streets.get(f, []):
            if sm <= m:
                lap = slap
        return lap

    def level_of(self, y):
        m = 0
        for i, v in enumerate(self.lv):
            if v <= y + 0.01:
                m = i
        return m

    def hall_at(self, x, y, z):
        for hid, fp, y0, top in self.hall_fp:
            if in_rect(fp, x, z) and y0 - 0.01 <= y < top:
                return hid
        return None

    def tower_near(self, x, z):
        best = None
        for t in self.towers:
            dd = rect_dist(t["rect"], x, z)
            if dd <= TOWER_NEAR and (best is None or dd < best[0]):
                best = (dd, t["id"])
        return None if best is None else best[1]


def tower_piece_id(tid):
    return "TOWER_" + tid.replace("_TOWER", "").replace("TOWER_", "")


def trench_parapets(data):
    """the model's parapets on the rims of corner 20's trench (crown.trench_parapets, round 5)"""
    return [t for t in ((data.get("crown") or {}).get("trench_parapets") or [])
            if isinstance(t, dict) and is_rect(t.get("rect"))]


def rail_box(rp, i, slab=0.0):
    """a box of kind rail_parapet for rail_pieces[i] (model round 6): its rect, y0 to y1; a rail with an axis
    slopes along it, its top y_at_lo at the rect's low end to y_at_hi at the high end, slab deep. The model
    sinks a rail the floor slab (slab) under the walk it guards; the box is sunk OVERLAP, like every box"""
    if not (isinstance(rp, dict) and is_rect(rp.get("rect")) and isinstance(rp.get("y0"), (int, float))
            and isinstance(rp.get("y1"), (int, float))):
        return None
    rc = rp["rect"]
    if rp.get("axis") in ("x", "z") and isinstance(rp.get("y_at_lo"), (int, float)) \
            and isinstance(rp.get("slab"), (int, float)):
        b = rect_box(rc, rp["y0"], rp["y1"], "rail_parapet", ["rail_pieces", i], along=rp["axis"])
        lo, hi = rp["y_at_lo"], rp["y_at_hi"]
        b["top"] = [lo, hi]
        b["bottom"] = [lo - rp["slab"] + slab - OVERLAP, hi - rp["slab"] + slab - OVERLAP]
        b["y0"], b["y1"] = min(b["bottom"]), max(b["top"])
        return b
    return rect_box(rc, rp["y0"] + slab - OVERLAP, rp["y1"], "rail_parapet", ["rail_pieces", i])


def rail_buried(b, mass):
    """a box whose centre line lies inside the cells at mid height all along (at a quarter, half, three
    quarters of its length)"""
    bot = b.get("bottom", [b["y0"], b["y0"]])
    top = b.get("top", [b["y1"], b["y1"]])
    for t in (0.25, 0.5, 0.75):
        x = b["p0"][0] + (b["p1"][0] - b["p0"][0]) * t
        z = b["p0"][1] + (b["p1"][1] - b["p0"][1]) * t
        y = (bot[0] + (bot[1] - bot[0]) * t + OVERLAP + top[0] + (top[1] - top[0]) * t) * 0.5
        if not mass.in_cells(x, y, z):
            return False
    return True


def model_parapet_height(data, b):
    """the height over its walk that the model's own record gives a box of kind band_parapet (h),
    stair_parapet (y1 over the piece's floor, y0 + slab) or trench_parapet (y1 - y0); None if the record
    is not there"""
    src = b.get("src") or [None, None]
    k = b.get("kind")
    try:
        if k == "band_parapet":
            return float(data["band_parapets"][src[1]]["h"])
        if k == "stair_parapet":
            pc = data["band_pieces"][src[1]]
            return float(pc["y1"] - pc["y0"] - pc.get("slab", (data.get("constants") or {}).get("slab", 0.0)))
        if k == "trench_parapet":
            t = trench_parapets(data)[src[1]]
            return float(t["y1"] - t["y0"])
        if k == "rail_parapet":
            rp = data["rail_pieces"][src[1]]
            slab = (data.get("constants") or {}).get("slab", 0.0)
            if rp.get("axis") in ("x", "z") and isinstance(rp.get("slab"), (int, float)):
                return float(rp["slab"]) - slab
            return float(rp["y1"] - rp["y0"]) - slab
    except (KeyError, IndexError, TypeError):
        return None
    return None


def barrier_solid_ids(data):
    """ids of solids that are also parapet records: they become barrier boxes, so the shell must not draw
    the solid again and the mass checks leave them out"""
    return {t.get("id") for t in trench_parapets(data) if t.get("id")}


# ---------------------------------------------------------------------------------------------
# the mass, for sampling: cells, plinth, solids, corner blocks
# ---------------------------------------------------------------------------------------------
class Mass:
    G = 20.0

    def __init__(self, data, plan):
        self.d = data
        self.p = plan
        self.cells = data.get("cells", [])
        self.tiers = {}
        for c in self.cells:
            t = self.tiers.setdefault(int(c["m"]), {"y0": c["y0"], "y1": c["y1"], "grid": {}})
            rc = [min(c["bottom"][0], c["top"][0]), max(c["bottom"][1], c["top"][1]),
                  min(c["bottom"][2], c["top"][2]), max(c["bottom"][3], c["top"][3])]
            for k in self._keys(rc):
                t["grid"].setdefault(k, []).append(c)
        self.tier_order = sorted(self.tiers, reverse=True)
        self.plinth = data.get("plinth")
        self.solids = list(data.get("solids", []))
        # bridge slabs carry walks too (the hall bridges carry a street over the lift court): y - beam .. y
        for b in data.get("bridges", []):
            if is_rect(b.get("rect")) and isinstance(b.get("y"), (int, float)):
                self.solids.append({"id": b.get("id"), "rect": b["rect"], "y0": b["y"] - b.get("beam", 1.0),
                                    "y1": b["y"]})
        self.corners = data.get("corner_flights", [])
        self.bridges = [(h["bridge"]["rect"], h["bridge"]["y"]) for h in data.get("halls", [])
                        if is_rect((h.get("bridge") or {}).get("rect"))]
        # model round 4 and later: the extra pieces of the walk structure (surface_rules.extra_pieces: band
        # and well flights and landings, spines, parapets, lintels, court bridges). A parapet piece is a
        # barrier box (Builder.barriers), so it is not part of the mass here: the barrier checks would find
        # each such box inside its own solid. The same holds for the solids that are barrier boxes (the
        # trench parapets). An older file has none of this, and every rule below is the old one.
        self.barrier_solids = barrier_solid_ids(data)
        if self.barrier_solids:
            self.solids = [s for s in self.solids if s.get("id") not in self.barrier_solids]
        rules = data.get("surface_rules") or {}
        self.stair_w = rules.get("stair_w", (data.get("params") or {}).get("stair_w"))
        self.pieces = []                # (table, index, piece) for every extra piece
        for key in rules.get("extra_pieces", []):
            if key in BARRIER_PIECE_TABLES:
                continue                # model round 6: rails and parapets are barrier boxes, not mass
            for i, pc in enumerate(data.get(key) or []):
                if isinstance(pc, dict) and is_rect(pc.get("rect")):
                    self.pieces.append((key, i, pc))
        self.piece_grid = {}
        for e in self.pieces:
            for k in self._keys(e[2]["rect"]):
                self.piece_grid.setdefault(k, []).append(e)
        # walk floors that are not cells or pieces: floors[] rects (galleries, halls, tower galleries) and
        # every bridge deck and berth
        self.flat_floors = []
        for fl in data.get("floors", []):
            for rc in fl.get("rects", []) if isinstance(fl, dict) else []:
                if is_rect(rc) and isinstance(fl.get("y"), (int, float)):
                    self.flat_floors.append((rc, float(fl["y"])))
        for key in ("bridges", "berths"):
            for b in data.get(key, []):
                if isinstance(b, dict) and is_rect(b.get("rect")) and isinstance(b.get("y"), (int, float)):
                    self.flat_floors.append((b["rect"], float(b["y"])))
        for h in data.get("halls", []):
            for g in h.get("galleries") or [] if isinstance(h, dict) else []:
                for rc in g.get("rects") or [] if isinstance(g, dict) else []:
                    if is_rect(rc) and isinstance(g.get("y"), (int, float)):
                        self.flat_floors.append((rc, float(g["y"])))
        self.flat_grid = {}
        for e in self.flat_floors:
            for k in self._keys(e[0]):
                self.flat_grid.setdefault(k, []).append(e)
        self.ledge_grid = {}            # the public ledges' walks (set_ledge_walks)

    def set_ledge_walks(self, walks):
        """the public ledges' walk rects [(rect, y)]: walk floors beside a stair opening (EdgeScan)"""
        self.ledge_grid = {}
        for e in walks:
            for k in self._keys(e[0]):
                self.ledge_grid.setdefault(k, []).append(e)

    def walk_floors_at(self, x, z):
        """the heights of the walk floors over a plan point that are not stair pieces: floors[] rects
        (streets, ring, halls, galleries, tower galleries), bridge decks, berths and the public ledges'
        walks. A bare cell top (the stepped back wall of a stair hall, a roof) is not among them."""
        g = (int(math.floor(x / self.G)), int(math.floor(z / self.G)))
        out = [y for rc, y in self.flat_grid.get(g, ()) if in_rect(rc, x, z)]
        out += [y for rc, y in self.ledge_grid.get(g, ()) if in_rect(rc, x, z)]
        return out

    @staticmethod
    def piece_top(pc, x, z):
        """a flight's top runs linearly along its axis from y_at_lo to y_at_hi (clamped); else y1 (README)"""
        if pc.get("kind") == "flight":
            rc = pc["rect"]
            if pc.get("axis") == "x":
                u = (x - rc[0]) / max(1e-9, rc[1] - rc[0])
            else:
                u = (z - rc[2]) / max(1e-9, rc[3] - rc[2])
            u = min(1.0, max(0.0, u))
            return pc["y_at_lo"] + (pc["y_at_hi"] - pc["y_at_lo"]) * u
        return pc["y1"]

    def pieces_at(self, x, z, e=0.0):
        for ent in self.piece_grid.get((int(math.floor(x / self.G)), int(math.floor(z / self.G))), ()):
            if in_rect(ent[2]["rect"], x, z, e):
                yield ent

    def in_pieces(self, x, y, z):
        """inside a walk structure piece (a flight is its slab under the stair line); parapet pieces are
        barrier boxes, not mass"""
        for _, _, pc in self.pieces_at(x, z, 0.0):
            if pc.get("kind") == "parapet":
                continue
            top = self.piece_top(pc, x, z)
            bot = top - pc.get("slab", self.p.slab or 0.45) if pc.get("kind") == "flight" else pc["y0"]
            if bot - 1e-6 <= y <= top + 1e-6:
                return True
        return False

    def floors_at(self, x, z):
        """every walk surface over a plan point, as (y, source): the corner block's surface, bridge decks,
        berths and floors[] rects, the highest cell top (or the plinth), and the top of every flight,
        landing, lintel and court bridge (spines and parapets are not walk)"""
        out = []
        hit = self.corner_at(x, z)
        if hit is not None:
            out.append((self.corner_y(hit), "corner"))
        for rc, y in self.bridges:
            if in_rect(rc, x, z):
                out.append((y, "bridge"))
        for rc, y in self.flat_grid.get((int(math.floor(x / self.G)), int(math.floor(z / self.G))), ()):
            if in_rect(rc, x, z):
                out.append((y, "floor"))
        cell = None
        for m in self.tier_order:
            for c in self._near(m, x, z):
                if in_rect(c["top"], x, z):
                    cell = c["y1"]
                    break
            if cell is not None:
                break
        if cell is None and self.plinth and in_rect(self.plinth["top"], x, z):
            cell = self.plinth["y1"]
        if cell is not None:
            out.append((cell, "cell"))
        for _, _, pc in self.pieces_at(x, z):
            if pc.get("kind") in ("flight", "landing", "lintel"):
                out.append((self.piece_top(pc, x, z), "piece"))
        return out

    def _keys(self, rc):
        g = self.G
        for i in range(int(math.floor(rc[0] / g)), int(math.floor(rc[1] / g)) + 1):
            for j in range(int(math.floor(rc[2] / g)), int(math.floor(rc[3] / g)) + 1):
                yield (i, j)

    def _near(self, m, x, z):
        return self.tiers[m]["grid"].get((int(math.floor(x / self.G)), int(math.floor(z / self.G))), [])

    def in_cells(self, x, y, z):
        for m, t in self.tiers.items():
            if t["y0"] - 1e-6 <= y <= t["y1"] + 1e-6:
                for c in self._near(m, x, z):
                    k = (y - c["y0"]) / max(1e-9, c["y1"] - c["y0"])
                    rc = [c["bottom"][i] + (c["top"][i] - c["bottom"][i]) * k for i in range(4)]
                    if rc[0] <= x <= rc[1] and rc[2] <= z <= rc[3]:
                        return True
        return False

    def in_plinth(self, x, y, z):
        pl = self.plinth
        if not pl or not (pl["y0"] <= y <= pl["y1"]):
            return False
        k = (y - pl["y0"]) / max(1e-9, pl["y1"] - pl["y0"])
        rc = [pl["foot"][i] + (pl["top"][i] - pl["foot"][i]) * k for i in range(4)]
        return in_rect(rc, x, z, 0.0)

    def in_solids(self, x, y, z):
        for t in self.solids:
            rc = t["rect"]
            if not (t["y0"] <= y <= t["y1"]):
                continue
            if "rect_top" in t:
                # a battered solid narrows linearly from rect at y0 to rect_top at y1 (README)
                k = (y - t["y0"]) / max(1e-9, t["y1"] - t["y0"])
                rc = [t["rect"][i] + (t["rect_top"][i] - t["rect"][i]) * k for i in range(4)]
            if rc[0] <= x <= rc[1] and rc[2] <= z <= rc[3]:
                return True
        return False

    def corner_at(self, x, z):
        for cf in self.corners:
            f = cf["face"]
            s = self.p.strip_by_id.get(cf.get("strip"))
            if s is None:
                continue
            a, r = self.p.a(f, x, z), self.p.r(f, x, z)
            lo, hi = sorted((cf["r_out"], s["r"][0]))
            if cf.get("screened") and self.stair_w is not None:
                hi = s["r"][0] + self.stair_w      # a screened block (in a trench) is its stair part only
            if cf["a"][0] <= a <= cf["a"][1] and lo <= r <= hi:
                return cf, s, a, r
        return None

    def corner_y(self, hit):
        """the surface over a corner block: flights and landings within stair_w, else the sloped planter"""
        cf, s, a, r = hit
        y0, y1 = cf["y"]
        a0, a1 = cf["a"]
        if self.p.stair_w is not None and r <= s["r"][0] + self.p.stair_w:
            if a <= a0:
                return y0
            for fl in cf.get("flights", []):
                if fl["a"][0] <= a <= fl["a"][1]:
                    return fl["y"][0] + (fl["y"][1] - fl["y"][0]) * (a - fl["a"][0]) / max(1e-9, fl["a"][1] - fl["a"][0])
            for ld in cf.get("landings", []):
                if ld["a"][0] <= a <= ld["a"][1]:
                    return ld["y"]
            return y1
        return y0 + (y1 - y0) * min(1.0, (a - a0) / max(1.0, a1 - a0)) + self.p.planter_raise

    def solid(self, x, y, z, corners=True):
        if self.in_plinth(x, y, z) or self.in_cells(x, y, z) or self.in_solids(x, y, z):
            return True
        if self.pieces and self.in_pieces(x, y, z):
            return True
        if corners:
            hit = self.corner_at(x, z)
            if hit is not None and hit[0]["y"][0] <= y <= self.corner_y(hit):
                return True
        return False

    def surface(self, x, z):
        """the walkable top surface, read like export_plan.PlanSurface (README 'Reading the walkable surface'):
        after model round 4 the maximum of the cell top and every extra piece's top"""
        hit = self.corner_at(x, z)
        if hit is not None:
            return self.corner_y(hit)
        for rc, y in self.bridges:
            if in_rect(rc, x, z):
                return y
        cell = None
        for m in self.tier_order:
            for c in self._near(m, x, z):
                if in_rect(c["top"], x, z):
                    cell = c["y1"]
                    break
            if cell is not None:
                break
        if cell is None and self.plinth and in_rect(self.plinth["top"], x, z):
            cell = self.plinth["y1"]
        if not self.pieces:
            return cell
        extra = max((self.piece_top(pc, x, z) for _, _, pc in self.pieces_at(x, z)), default=None)
        if extra is None:
            return cell
        return extra if cell is None else max(cell, extra)


# ---------------------------------------------------------------------------------------------
# extents of items (for AABBs)
# ---------------------------------------------------------------------------------------------
RECT_KEYS = ("rect", "block_rect", "front_rect", "planter_rect", "level_rect", "gallery_east", "stair_rect",
             "where", "bottom", "top", "summit_rect", "podium")
PT_KEYS = ("p", "p0", "p1", "at", "lift_at")
Y_KEYS = ("y", "y0", "y1", "top_y", "deck_top", "platform_y", "crest_y")


def item_box(plan, table, it):
    """the plan and height extent of one exported item, from the keys it carries; None if it has none"""
    b = Box()
    if not isinstance(it, dict):
        return None
    ys = []
    for k in Y_KEYS:
        v = it.get(k)
        if isinstance(v, (int, float)) and not isinstance(v, bool):
            ys.append(float(v))
        elif isinstance(v, list) and len(v) == 2 and all(isinstance(t, (int, float)) for t in v):
            ys += [float(v[0]), float(v[1])]
    if table == "towers" and isinstance(it.get("top"), (int, float)):
        ys.append(float(it["top"]))
    for st in it.get("stops", []) if isinstance(it.get("stops"), list) else []:
        if isinstance(st, dict) and isinstance(st.get("y"), (int, float)):
            ys.append(float(st["y"]))
    if table == "stairs":
        for k in ("from", "to"):
            fl = plan.floors.get(it.get(k))
            if fl is not None:
                ys.append(fl["y"])
    if isinstance(it.get("gable"), dict) and isinstance(it["gable"].get("crest_y"), (int, float)):
        ys.append(it["gable"]["crest_y"])
    xs, zs = [], []
    for k in RECT_KEYS:
        v = it.get(k)
        if is_rect(v) and not (table == "towers" and k == "top"):
            xs += [v[0], v[1]]
            zs += [v[2], v[3]]
    rects = it.get("rects")
    if isinstance(rects, list):
        for v in rects:
            if is_rect(v):
                xs += [v[0], v[1]]
                zs += [v[2], v[3]]
    for k in PT_KEYS:
        v = it.get(k)
        if is_pt(v):
            if len(v) == 3:
                xs.append(v[0])
                ys.append(v[1])
                zs.append(v[2])
            else:
                xs.append(v[0])
                zs.append(v[1])
    if k_list(it.get("where")) == 2:
        xs.append(it["where"][0])
        zs.append(it["where"][1])
    if isinstance(it.get("x"), list) and len(it["x"]) == 2 and isinstance(it.get("z"), (list, int, float)):
        xs += list(it["x"])
        zs += list(it["z"]) if isinstance(it["z"], list) else [it["z"]]
    if table == "piers" and isinstance(it.get("crosshead"), list):
        xs += it["crosshead"][:2]
        zs += it.get("z_range", [it.get("z")])
    if table == "halt":
        xs += it.get("x", [])
        zs += it.get("z_platform", [])
        if isinstance(it.get("z_back"), (int, float)):
            zs.append(it["z_back"])
    if table == "rail":
        for p in it.get("polyline", []):
            xs.append(p[0])
            ys.append(p[1])
            zs.append(p[2])
    if table == "crown":
        for k in ("temple", "bar", "lookout"):
            sub = item_box(plan, "solids", it.get(k) or {})
            b.add_box(sub)
    if not xs or not zs:
        return None if b.empty() else b
    for x in (min(xs), max(xs)):
        for z in (min(zs), max(zs)):
            for y in (min(ys), max(ys)) if ys else (None,):
                b.add(x, y, z)
    return None if b.empty() else b


def is_linear(plan, table, it):
    """items cut at run edges: strips, ledges and the street and ring floors; everything else is a point item"""
    if table in ("strips", "ledges"):
        return True
    if table == "floors":
        s = plan.strip_by_id.get(it.get("id"))
        return it.get("id") == "RING" or (s is not None and int(s["m"]) < plan.m_top)
    return False


def k_list(v):
    return len(v) if isinstance(v, list) and all(isinstance(t, (int, float)) for t in v) else 0


def centre_of(plan, table, it):
    b = item_box(plan, table, it)
    if b is None:
        return None
    return [(b.lo[i] + b.hi[i]) * 0.5 if b.lo[i] <= b.hi[i] else None for i in range(3)]


# ---------------------------------------------------------------------------------------------
# pieces
# ---------------------------------------------------------------------------------------------
def choose_runs(length):
    """how many runs: lengths inside RUN_MIN..RUN_MAX if any count allows it, else the least violation"""
    if length <= RUN_MAX:
        return 1, length >= RUN_MIN
    lo = int(math.ceil(length / RUN_MAX))
    best = None
    for n in (lo - 1, lo, lo + 1):
        if n < 1:
            continue
        L = length / n
        bad = max(0.0, RUN_MIN - L, L - RUN_MAX)
        if best is None or bad < best[0]:
            best = (bad, n)
    return best[1], best[0] == 0.0


class Builder:
    def __init__(self, data, notes):
        self.d = data
        self.notes = notes
        self.p = Plan(data, notes)
        self.mass = Mass(data, self.p)
        self.pieces = {}            # id -> piece dict (internal fields start with _)
        self.groups = {}            # (face, lap) -> [piece ids in a order]   lap 0 = foot
        self.strip_runs = {}        # strip id -> [piece ids]
        self.unplaced = {}          # table -> [indexes]
        self.cut_ledges = set()     # ledges whose rect runs into a corner flight block (a model finding)
        self.explicit_rail = any(isinstance(pc, dict) and "data_path" in pc
                                 for pc in (data.get("railway") or {}).get("pieces", []))
        self.railway_items = self._railway_paths()
        # model round 4: who owns each band and well (filled in assign) and the derived edge records
        self.band_owner = {}        # band id -> {m: piece id}
        self.walls = []             # wall runs found by the edge scan (walk edges of kind wall)
        self.scan_stats = {}

    # -- railway -------------------------------------------------------------------------------
    def _railway_paths(self):
        """(table, index or None) for every path in railway.pieces: "rail", "piers", "halt.portal", "signs[2]".
        A file whose railway.pieces carry "data_path" (model round 5) lists the railway explicitly: that list
        is read by _railway_list and the geometric rule below is not used."""
        explicit = self._railway_list()
        if explicit is not None:
            return explicit
        out = set()
        for pc in (self.d.get("railway") or {}).get("pieces", []):
            path = pc.get("path", "") if isinstance(pc, dict) else str(pc)
            head = path.split(".")[0]
            if "[" in head:
                name, idx = head[:-1].split("[")
                try:
                    out.add((name, int(idx)))
                except ValueError:
                    pass
            elif "." in path:
                out.add((head, "part"))
            else:
                out.add((head, None))
        # A bridge under the viaduct deck's plan (rail.deck_w about rail.track_x, along the
        # polyline's z range) and below its deck hangs from the viaduct (rail.note: "the L4
        # footbridge is slung under the same deck"), so it goes with the railway (DESIGN.md 11.5,
        # until MODEL-4 marks it in railway.pieces).
        rail = self.d.get("rail") or {}
        try:
            hx = float(rail["deck_w"]) * 0.5
            tx = float(rail["track_x"])
            zs = [float(p[2]) for p in rail["polyline"]]
            dy = float(rail["deck_y"][0])
        except (KeyError, TypeError, ValueError, IndexError):
            return out
        for i, br in enumerate(self.d.get("bridges") or []):
            r = br.get("rect") if isinstance(br, dict) else None
            if not (isinstance(r, list) and len(r) == 4):
                continue
            if (r[0] < tx + hx and r[1] > tx - hx and r[2] < max(zs) and r[3] > min(zs)
                    and float(br.get("y", dy)) < dy):
                out.add(("bridges", i))
        return out

    def _railway_list(self):
        """the model's own list (railway.pieces[].data_path, model round 5), or None for an older file.
        A path without a dot names a whole table ("piers") or one item ("signs[2]"); a path into a table
        ("halt.portal", "viaduct.deck") marks that table as holding a railway part. A path into the railway
        table itself (the outside platforms' rects) is not an item of any other table. A table is railway as
        a whole also when it says so itself ("railway": true, the viaduct), and when a piece's model path
        names it while no data path does (the model's "rail.*" paths, whose parts the exporter moved into
        viaduct and piers: what stays in "rail" is the track)."""
        pcs = [pc for pc in (self.d.get("railway") or {}).get("pieces", []) if isinstance(pc, dict)]
        if not any("data_path" in pc for pc in pcs):
            return None
        out = set()
        heads = set()

        def head_of(path):
            h = path.split(".")[0]
            name = h.split("[")[0]
            return h, name
        for pc in pcs:
            dp = pc.get("data_path")
            if not isinstance(dp, str) or not dp:
                continue
            h, name = head_of(dp)
            heads.add(name)
            if name == "railway":
                continue
            if "[" in h:
                try:
                    out.add((name, int(h[len(name) + 1:-1])))
                except ValueError:
                    out.add((name, "part"))
            elif "." in dp:
                out.add((name, "part"))
            else:
                out.add((name, None))
        for pc in pcs:
            mp = pc.get("path")
            if isinstance(mp, str) and mp:
                h, name = head_of(mp)
                if name not in heads and name in self.d and "[" not in h:
                    out.add((name, None))
        for name, v in self.d.items():
            if isinstance(v, dict) and v.get("railway") is True:
                out.discard((name, "part"))
                out.add((name, None))
        self.notes.append("railway: the model's explicit list (railway.pieces data_path) gives %s"
                          % ", ".join("%s%s" % (t, "" if i is None else ("[%s]" % i)) for t, i in sorted(
                              out, key=lambda e: (e[0], str(e[1])))))
        return out

    def is_railway(self, table, i):
        return (table, None) in self.railway_items or (table, i) in self.railway_items

    def rail_part_tables(self):
        """tables that hold a railway part but are not railway as a whole (halt in an explicit list)"""
        return {t for t, i in self.railway_items if i == "part"}

    # -- making pieces -------------------------------------------------------------------------
    def _new(self, pid, kind, face=None, lap=None, run=None, m=None, a=None, clip=None):
        pc = {"id": pid, "kind": kind, "face": face, "lap": lap, "run": run, "m": m, "a": a,
              "_clip": clip, "_box": Box(), "owns": {}, "_level": 0.0, "_ledge": 0.0, "railway": False}
        self.pieces[pid] = pc
        return pc

    def make_pieces(self):
        p = self.p
        d = self.d
        # lap pieces: each street's level part in runs; run 0 also takes the corner block before a_level,
        # the last run what lies past the street's end (clip ranges open at both ends)
        for s in p.strips:
            f, lap, m = s["face"], int(s["lap"]), int(s["m"])
            if m >= p.m_top:
                continue
            a0, a1 = s["a"]
            al = s.get("a_level", a0)
            length = a1 - al
            n, _ = choose_runs(length)
            cfs = [cf for cf in d.get("corner_flights", []) if cf.get("strip") == s["id"]]
            start = min([a0, s.get("a_foot", a0)] + [cf["a"][0] for cf in cfs])
            nxt = [sm for sm, _, _ in p.streets[f] if sm > m]
            m_hi = (min(nxt) - 1) if nxt else p.m_top - 1
            ids = []
            for i in range(n):
                lo = al + length * i / n
                hi = al + length * (i + 1) / n
                pid = "%s%d_%d" % (f, lap, i)
                if pid in self.pieces:
                    pid = "%s%d_%s_%d" % (f, lap, s["id"], i)
                pc = self._new(pid, "lap", f, lap, i, [m, m_hi], [start if i == 0 else lo, hi],
                               [-INF if i == 0 else lo, INF if i == n - 1 else hi])
                pc["strip"] = s["id"]
                pc["_level"] = hi - lo
                pc["_level_range"] = [lo, hi]
                ids.append(pid)
            self.strip_runs[s["id"]] = ids
            self.groups.setdefault((f, lap), []).extend(ids)
        # foot pieces: one ring side per face, in runs
        ring = (d.get("market_ring") or {}).get("floor") or p.floors.get("RING") or {}
        self.ring_side = {}
        for rc in ring.get("rects", []):
            cx, cz = (rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5
            f = p.face_of(cx, cz)
            self.ring_side[f] = rc
        for f in p.faces:
            first = [sm for sm, _, _ in p.streets[f]]
            m_hi = (min(first) - 1) if first else p.m_top - 1
            rc = self.ring_side.get(f)
            if rc is None:
                lo, hi = -INF, INF
                self.notes.append("no ring side on face %s: its foot is one piece" % f)
                n, lo_f, hi_f = 1, 0.0, 0.0
            else:
                lo_f, hi_f = p.a_range(f, rc)
                n, _ = choose_runs(hi_f - lo_f)
            ids = []
            for i in range(n):
                lo = lo_f + (hi_f - lo_f) * i / n
                hi = lo_f + (hi_f - lo_f) * (i + 1) / n
                pid = "%s0_%d" % (f, i)
                pc = self._new(pid, "foot", f, 0, i, [0, m_hi], [lo, hi],
                               [-INF if i == 0 else lo, INF if i == n - 1 else hi])
                pc["_level"] = hi - lo
                pc["_level_range"] = [lo, hi]
                ids.append(pid)
            self.groups[(f, 0)] = ids
        # halls, the halt, the summit, the towers
        for h in p.halls:
            pc = self._new("HALL_%s" % h["id"], "hall", None, None, None, [h.get("m0"), h.get("m1")])
            s = p.strip_by_id.get(h.get("strip"))
            if s is not None:
                pc["face"] = s["face"]
                pc["a"] = list(p.a_range(s["face"], h["front_rect"]))
        if d.get("halt"):
            self._new("HALT", "halt")["railway"] = True
        self._new("SUMMIT", "summit", "S" if "S" in p.faces else None, None, None, [p.m_top, p.m_top])
        for t in p.towers:
            self._new(tower_piece_id(t["id"]), "tower")

    # -- who owns what ----------------------------------------------------------------------------
    def run_of(self, ids, a):
        for pid in ids:
            lo, hi = self.pieces[pid]["_clip"]
            if lo <= a < hi or (hi == INF and a >= lo):
                return pid
        return ids[-1] if ids else None

    def group_pieces(self, f, lap):
        return self.groups.get((f, lap), [])

    def locate(self, x, y, z):
        """the piece for a point: hall, summit, tower, else the face's lap run (foot below its first street)"""
        p = self.p
        if y is not None:
            hid = p.hall_at(x, y, z)
            if hid is not None:
                return "HALL_%s" % hid
            if y >= p.lv[p.m_top] - 0.01:
                return "SUMMIT"
        fp = (self.d.get("footprint") or {}).get("plinth_L2")
        tw = p.tower_near(x, z)
        if tw is not None and (fp is None or not in_rect(fp, x, z, -1.0)):
            return tower_piece_id(tw)
        f = p.face_of(x, z)
        lap = p.lap_of(f, p.level_of(y)) if y is not None else 0
        return self.run_of(self.group_pieces(f, lap), p.a(f, x, z))

    def floor_piece(self, fid, x=None, z=None, y=None):
        """the piece for a floor id, at a point if given"""
        p = self.p
        if fid is None:
            return None
        s = p.strip_by_id.get(fid)
        if s is not None:
            if int(s["m"]) >= p.m_top:
                return "SUMMIT"
            ids = self.strip_runs.get(fid, [])
            if x is None or z is None:
                return ids[0] if ids else None
            return self.run_of(ids, p.a(s["face"], x, z))
        if fid.startswith("HALL_") and fid in self.pieces:
            return fid
        if fid == "HALT" and self.halt_hall():
            return self.halt_hall()
        if fid == "HALT" and "HALT" in self.pieces:
            return "HALT"
        if fid == "RING":
            if x is None:
                return self.run_of(self.group_pieces(p.faces[0], 0), -INF)
            f = p.face_of(x, z)
            return self.run_of(self.group_pieces(f, 0), p.a(f, x, z))
        fl = p.floors.get(fid)
        if fl is not None:
            rc = (fl.get("rects") or [None])[0]
            if is_rect(rc):
                return self.locate((rc[0] + rc[1]) * 0.5, fl["y"], (rc[2] + rc[3]) * 0.5)
        if x is not None:
            return self.locate(x, y, z)
        return None

    def own(self, table, i, pid, seg=None):
        if pid is None or pid not in self.pieces:
            self.unplaced.setdefault(table, []).append(i)
            return
        pc = self.pieces[pid]
        pc["owns"].setdefault(table, []).append(i)
        if seg is not None:
            pc.setdefault("_segs", {}).setdefault(table, {})[i] = seg

    def own_linear(self, table, i, f, a0, a1, ids, rect=None, y=None):
        """a linear item clipped at run edges: every run its a range touches owns it"""
        hit = False
        for pid in ids:
            lo, hi = self.pieces[pid]["_clip"]
            c0, c1 = max(a0, lo), min(a1, hi)
            if c1 > c0 + 1e-9 or (a1 - a0 < 1e-9 and lo <= a0 < hi):
                self.own(table, i, pid, seg=(f, c0, c1))
                hit = True
        if not hit:
            self.unplaced.setdefault(table, []).append(i)

    def assign(self):
        d, p = self.d, self.p
        hall_ids = {h["id"] for h in p.halls}
        tower_floor = {}
        for fid, fl in p.floors.items():
            rc = (fl.get("rects") or [None])[0]
            if is_rect(rc):
                tw = p.tower_near((rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5)
                fp = (d.get("footprint") or {}).get("plinth_L2")
                if tw is not None and (fp is None or not rect_overlap(fp, rc)):
                    tower_floor[fid] = tower_piece_id(tw)
        self.tower_floor = tower_floor
        for table in PIECE_TABLES:
            v = d.get(table)
            if v is None:
                continue
            items = v if isinstance(v, list) else [v]
            for i, it in enumerate(items):
                if not isinstance(it, dict):
                    continue
                if self.is_railway(table, i) and "HALT" in self.pieces and table in ("rail", "piers", "halt"):
                    self.own(table, i, "HALT")
                    continue
                if self.explicit_rail and self.is_railway(table, i) and "HALT" in self.pieces:
                    # the model's explicit list: every railway item goes to the railway piece
                    self.own(table, i, "HALT")
                    continue
                getattr(self, "_own_" + table, self._own_generic)(table, i, it)
        self._pair_gardens()

    # per table ------------------------------------------------------------------------------
    def _own_generic(self, table, i, it):
        c = centre_of(self.p, table, it)
        if c is None:
            self.unplaced.setdefault(table, []).append(i)
            return
        self.own(table, i, self.locate(c[0], c[1], c[2]))

    def _own_strips(self, table, i, s):
        p = self.p
        if int(s["m"]) >= p.m_top:
            self.own(table, i, "SUMMIT")
            return
        lo = min([s["a"][0], s.get("a_foot", s["a"][0])])
        self.own_linear(table, i, s["face"], lo, s["a"][1], self.strip_runs.get(s["id"], []))

    def _own_floors(self, table, i, fl):
        p = self.p
        s = p.strip_by_id.get(fl["id"])
        if s is not None and int(s["m"]) < p.m_top:
            lo = min([s["a"][0], s.get("a_foot", s["a"][0])])
            self.own_linear(table, i, s["face"], lo, s["a"][1], self.strip_runs.get(s["id"], []))
            return
        if fl["id"] == "RING":
            for rc in fl.get("rects", []):
                f = p.face_of((rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5)
                a0, a1 = p.a_range(f, rc)
                self.own_linear(table, i, f, a0, a1, self.group_pieces(f, 0))
            return
        if fl["id"] in self.tower_floor:
            self.own(table, i, self.tower_floor[fl["id"]])
            return
        if fl["id"] == "HALT" and self.halt_hall():
            self.own(table, i, self.halt_hall())
            return
        if fl["id"] in self.pieces:
            self.own(table, i, fl["id"])
            return
        if fl["id"] in ("SUMMIT_S", "LOOKOUT") or (s is not None and int(s["m"]) >= p.m_top):
            self.own(table, i, "SUMMIT")
            return
        self._own_generic(table, i, fl)

    def _own_corner_flights(self, table, i, cf):
        s = self.p.strip_by_id.get(cf.get("strip"))
        if s is not None and int(s["m"]) >= self.p.m_top:
            self.own(table, i, "SUMMIT")
            return
        ids = self.strip_runs.get(cf.get("strip"), [])
        self.own(table, i, self.run_of(ids, (cf["a"][0] + cf["a"][1]) * 0.5))

    def _own_ledges(self, table, i, L):
        p = self.p
        rc = L["rect"]
        cx, cz = (rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5
        hid = p.hall_at(cx, L["y"], cz)
        # only a ledge that lies wholly inside the hall's footprint is the hall's (the ledges on the vault's
        # haunches); a long ledge passing over the hall stays with its lap
        fp = next((h[1] for h in p.hall_fp if h[0] == hid), None)
        if hid is not None and in_rect(fp, rc[0], rc[2], 0.01) and in_rect(fp, rc[1], rc[3], 0.01):
            self.own(table, i, "HALL_%s" % hid)
            return
        f, m = L["face"], int(L["m"])
        if m >= p.m_top:
            self.own(table, i, "SUMMIT")
            return
        lap = p.lap_of(f, m)
        self.own_linear(table, i, f, L["a"][0], L["a"][1], self.group_pieces(f, lap))

    def _own_street_planters(self, table, i, sp):
        cx, cz = (sp["x"][0] + sp["x"][1]) * 0.5, (sp["z"][0] + sp["z"][1]) * 0.5
        self.own(table, i, self.floor_piece(sp.get("floor"), cx, cz, sp["y"][0]))

    def _own_shops(self, table, i, s):
        if s.get("in_hall") and "HALL_%s" % s["in_hall"] in self.pieces:
            self.own(table, i, "HALL_%s" % s["in_hall"])
            return
        if is_pt(s.get("p0")) and is_pt(s.get("p1")):
            x = (s["p0"][0] + s["p1"][0]) * 0.5
            z = (s["p0"][-1] + s["p1"][-1]) * 0.5
            self.own(table, i, self.floor_piece(s.get("floor"), x, z, s["p0"][1] if len(s["p0"]) == 3 else None))
            return
        self.own(table, i, self.floor_piece(s.get("floor")))

    def _own_gardens(self, table, i, g):
        if g.get("floor") is None:
            return                                  # paired with its ledge in _pair_gardens
        self.own(table, i, self.floor_piece(g["floor"]))

    def _pair_gardens(self):
        """gardens without a floor are the ledge planters, one per ledge in the ledges' order; the pairing is
        accepted only if every pair's planter area and kind agree, else they are left unplaced (a note)"""
        gs = [(i, g) for i, g in enumerate(self.d.get("gardens", [])) if g.get("floor") is None]
        ledges = self.d.get("ledges", [])
        if not gs:
            return
        ok = len(gs) == len(ledges)
        if ok:
            for (i, g), L in zip(gs, ledges):
                area = L.get("length", 0.0) * L.get("planter_w", 0.0)
                # planter_w comes rounded to 0.01 m in files after model round 4 (1.12 for 1.125): allow
                # that rounding over the ledge's length
                tol = 0.02 + PLANTER_ROUND * L.get("length", 0.0)
                if abs(area - g.get("area", -1.0)) > tol or L.get("kind", "") not in g.get("kind", ""):
                    ok = False
                    break
        if not ok:
            self.notes.append("gardens without a floor (%d) do not pair with the ledges: left unplaced" % len(gs))
            for i, _ in gs:
                self.unplaced.setdefault("gardens", []).append(i)
            return
        owner = {}
        for pid, pc in self.pieces.items():
            for li, seg in pc.get("_segs", {}).get("ledges", {}).items():
                mid = (ledges[li]["a"][0] + ledges[li]["a"][1]) * 0.5
                if seg[1] <= mid < seg[2] or (seg[1] <= mid and seg[2] >= ledges[li]["a"][1]):
                    owner.setdefault(li, pid)
            for li in pc["owns"].get("ledges", []):
                if pc["kind"] in ("hall", "summit"):
                    owner[li] = pid
        for (i, g), li in zip(gs, range(len(ledges))):
            self.own("gardens", i, owner.get(li))

    def _own_stairs(self, table, i, s):
        p = self.p
        kind = s.get("kind")
        if kind == "band" and s.get("face") in p.faces and isinstance(s.get("a"), (int, float)):
            f, a = s["face"], s["a"]
            x, z = p.xz(f, a, 0.0)
            # the segment goes with the street it leaves (DESIGN 3.1: band segments in the lap piece)
            src = s.get("from")
            if src == "RING":
                self.own(table, i, self.run_of(self.group_pieces(f, 0), a))
            else:
                st = p.strip_by_id.get(src)
                pid = self.run_of(self.strip_runs.get(src, []), a) if st else self.floor_piece(src)
                if pid is None and s.get("band") in p.band_at:
                    # model round 4: a link that starts on a ledge level ("L30"): the band's stair hall
                    # record names that level as its foot
                    rec = next((b for b in self.d.get("band_stairs") or [] if b.get("id") == s["band"]), {})
                    foot = rec.get("foot") or {}
                    if foot.get("at") == src and isinstance(foot.get("level"), (int, float)):
                        pid = self.band_piece_owner(s["band"], int(foot["level"]))
                self.own(table, i, pid)
            return
        if kind == "corner":
            cf = next((c for c in self.d.get("corner_flights", []) if c.get("strip") == s.get("to")), None)
            st = p.strip_by_id.get(s.get("to"))
            if st is not None and int(st["m"]) >= p.m_top:
                self.own(table, i, "SUMMIT")
                return
            if cf is not None:
                self.own(table, i, self.run_of(self.strip_runs.get(cf["strip"], []), (cf["a"][0] + cf["a"][1]) * 0.5))
                return
        for fid in (s.get("from"), s.get("to")):
            if fid == "HALT" and self.halt_hall():
                self.own(table, i, self.halt_hall())
                return
            if fid in self.pieces or fid in ("HALT",):
                self.own(table, i, fid if fid in self.pieces else None)
                return
        w = s.get("where")
        fid = s.get("from")
        if is_rect(w):
            self.own(table, i, self.floor_piece(fid, (w[0] + w[1]) * 0.5, (w[2] + w[3]) * 0.5))
        elif k_list(w) == 2:
            self.own(table, i, self.floor_piece(fid, w[0], w[1]))
        else:
            self.own(table, i, self.floor_piece(fid))

    def _own_bridges(self, table, i, b):
        ends = [b.get("from"), b.get("to")]
        for e in ends:
            if e in self.tower_floor:
                self.own(table, i, self.tower_floor[e])
                return
        # a bridge with an end outside the Gardens (the L4 footbridge from the city) is its own piece
        if not all(e in self.p.floors or e in self.p.strip_by_id for e in ends):
            pc = self.pieces.get(b["id"]) or self._new(b["id"], "tower")
            self.own(table, i, pc["id"])
            return
        self._own_generic(table, i, b)

    def _own_berths(self, table, i, b):
        rc = b["rect"]
        self.own(table, i, self.floor_piece(b.get("floor"), (rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5, b.get("y")))

    def _own_lifts(self, table, i, L):
        stops = [s.get("floor") for s in L.get("stops", [])]
        pick = [s for s in stops if s not in self.p.strip_by_id] or stops
        self.own(table, i, self.floor_piece(pick[0] if pick else None, L["at"][0], L["at"][1]))

    def _own_solids(self, table, i, s):
        for t in self.p.towers:
            if t["id"] == s.get("id"):
                self.own(table, i, tower_piece_id(t["id"]))
                return
        # a solid that is also a footbridge pier goes with its bridge, a gallery column with its hall
        if s.get("id") and any(isinstance(fp, dict) and fp.get("id") == s["id"]
                               for fp in self.d.get("footbridge_piers") or []):
            pid = self._bridge_of_pier(s["id"])
            if pid is not None:
                self.own(table, i, pid)
                return
        if s.get("id") and any(isinstance(gc, dict) and gc.get("id") == s["id"]
                               for gc in self.d.get("gallery_columns") or []):
            rc = s["rect"]
            hid = self.p.hall_at((rc[0] + rc[1]) * 0.5, s["y0"], (rc[2] + rc[3]) * 0.5)
            if hid is not None:
                self.own(table, i, "HALL_%s" % hid)
                return
        rc = s["rect"]
        self.own(table, i, self.locate((rc[0] + rc[1]) * 0.5, s["y0"], (rc[2] + rc[3]) * 0.5))

    def _own_halls(self, table, i, h):
        self.own(table, i, "HALL_%s" % h["id"])

    def _own_towers(self, table, i, t):
        self.own(table, i, tower_piece_id(t["id"]))

    def _own_crown(self, table, i, c):
        self.own(table, i, "SUMMIT")

    # model round 4 and 5 --------------------------------------------------------------------------
    def band_piece_owner(self, band, m):
        """the piece whose street, ledge or ring a band's interval m leaves: the lap run (the foot run below
        the first street) of the band's face at level m, at the band's centre a; SUMMIT at the top level.
        Every piece of one interval goes to the same run, so a detail piece builds whole stair halls."""
        p = self.p
        got = self.band_owner.setdefault(band, {})
        if m in got:
            return got[m]
        fa = p.band_at.get(band)
        if fa is None:
            got[m] = None
            return None
        f, a = fa
        pid = "SUMMIT" if m >= p.m_top else self.run_of(self.group_pieces(f, p.lap_of(f, m)), a)
        got[m] = pid
        return pid

    def _own_band_stairs(self, table, i, b):
        foot = (b.get("foot") or {}).get("level", b.get("m0", 0))
        self.own(table, i, self.band_piece_owner(b.get("id"), int(foot)))

    def _own_band_pieces(self, table, i, pc):
        self.own(table, i, self.band_piece_owner(pc.get("band"), int(pc.get("m", 0))))

    def _hall_piece(self, hid):
        pid = "HALL_%s" % hid
        return pid if pid in self.pieces else None

    def _own_well_pieces(self, table, i, pc):
        self.own(table, i, self._hall_piece(pc.get("hall")))

    def _own_wells(self, table, i, w):
        self.own(table, i, self._hall_piece(w.get("hall")))

    def _listed_in(self, key, ident):
        """(owner kind, id) of the well or band stair hall whose record lists ident under key"""
        for w in self.d.get("wells") or []:
            if isinstance(w, dict) and any(isinstance(c, dict) and c.get("id") == ident for c in w.get(key) or []):
                return "hall", w.get("hall")
        for b in self.d.get("band_stairs") or []:
            lay = b.get("layout") if isinstance(b, dict) else None
            if isinstance(lay, dict) and any(isinstance(c, dict) and c.get("id") == ident for c in lay.get(key) or []):
                return "band", b.get("id")
        return None, None

    def _own_columns(self, table, i, c):
        kind, who = self._listed_in("columns", c.get("id"))
        if kind == "hall":
            self.own(table, i, self._hall_piece(who))
            return
        if kind == "band":
            self.own(table, i, self.band_piece_owner(who, int(c.get("m0", 0))))
            return
        rc = c["rect"]
        y = self.p.lv[min(int(c.get("m0", 0)), len(self.p.lv) - 1)]
        self.own(table, i, self.locate((rc[0] + rc[1]) * 0.5, y, (rc[2] + rc[3]) * 0.5))

    def _own_lintels(self, table, i, L):
        kind, who = self._listed_in("lintels", L.get("id"))
        if kind == "hall":
            self.own(table, i, self._hall_piece(who))
            return
        self._own_generic(table, i, L)

    def _own_court_bridges(self, table, i, cb):
        p = self.p
        rc = cb["rect"]
        cx, cz = (rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5
        hid = p.hall_at(cx, cb.get("y1", 0.0), cz)
        fp = next((h[1] for h in p.hall_fp if h[0] == hid), None)
        if hid is not None and in_rect(fp, rc[0], rc[2], 0.01) and in_rect(fp, rc[1], rc[3], 0.01):
            self.own(table, i, "HALL_%s" % hid)
            return
        f = cb.get("face") if cb.get("face") in p.faces else p.face_of(cx, cz)
        m = int(cb["m"]) if isinstance(cb.get("m"), (int, float)) else p.level_of(cb.get("y1", 0.0))
        self.own(table, i, self.run_of(self.group_pieces(f, p.lap_of(f, m)), p.a(f, cx, cz)))

    def _own_rail_pieces(self, table, i, rp):
        """model round 6: a band's tread edge rail with the band's interval; a palm well's rail with its hall;
        a court bridge's parapet with that bridge"""
        if rp.get("band") is not None:
            self.own(table, i, self.band_piece_owner(rp["band"], int(rp.get("m", 0))))
        elif rp.get("hall") is not None:
            self.own(table, i, self._hall_piece(rp["hall"]))
        elif rp.get("bridge") is not None:
            k = next((k for k, cb in enumerate(self.d.get("court_bridges") or [])
                      if isinstance(cb, dict) and cb.get("id") == rp["bridge"]), None)
            pid = None
            if k is not None:
                pid = next((pid for pid, pc in self.pieces.items() if k in pc["owns"].get("court_bridges", [])), None)
            self.own(table, i, pid)
        else:
            self.own(table, i, None)

    def _own_band_parapets(self, table, i, bp):
        p = self.p
        rc = bp["rect"]
        cx, cz = (rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5
        f = bp.get("face") if bp.get("face") in p.faces else p.face_of(cx, cz)
        m = p.level_of(bp.get("y", 0.0))
        if m >= p.m_top:
            self.own(table, i, "SUMMIT")
            return
        self.own(table, i, self.run_of(self.group_pieces(f, p.lap_of(f, m)), p.a(f, cx, cz)))

    def _bridge_of_pier(self, pier_id):
        for bi, br in enumerate(self.d.get("bridges") or []):
            if isinstance(br, dict) and pier_id in (br.get("piers") or []):
                for pid, pc in self.pieces.items():
                    if bi in pc["owns"].get("bridges", []):
                        return pid
        return None

    def _own_footbridge_piers(self, table, i, fp):
        pid = self._bridge_of_pier(fp.get("id"))
        if pid is None:
            self._own_generic(table, i, fp)
            return
        self.own(table, i, pid)

    def _own_gallery_columns(self, table, i, gc):
        rc = gc["rect"]
        hid = self.p.hall_at((rc[0] + rc[1]) * 0.5, gc.get("y0", 0.0), (rc[2] + rc[3]) * 0.5)
        if hid is not None:
            self.own(table, i, "HALL_%s" % hid)
            return
        self._own_generic(table, i, gc)

    def _own_viaduct(self, table, i, v):
        self.own(table, i, "HALT" if "HALT" in self.pieces else None)

    def _own_halt(self, table, i, h):
        if self.halt_hall():
            self.own(table, i, self.halt_hall())
            return
        self.own(table, i, "HALT" if "HALT" in self.pieces else None)

    def halt_hall(self):
        """with the model's explicit railway list the halt's floor, galleries and stair stay in both states
        (DESIGN 15.4): they belong to the hall that holds the halt, and the railway piece HALT keeps only
        the railway's own items. None for an older file (the halt is then the railway piece)."""
        if not self.explicit_rail:
            return None
        hid = (self.d.get("halt") or {}).get("hall")
        pid = "HALL_%s" % hid
        return pid if hid and pid in self.pieces else None

    # -- the extents ------------------------------------------------------------------------------
    def owned_box(self, pc, table, i):
        """an owned item's extent inside this piece: linear items clipped to the piece's a range"""
        d, p = self.d, self.p
        items = d.get(table)
        it = items[i] if isinstance(items, list) else items
        seg = pc.get("_segs", {}).get(table, {}).get(i)
        if seg is None:
            return item_box(p, table, it)
        f, a0, a1 = seg
        b = Box()
        if table == "ledges":
            rc = p.clip_rect(f, it["rect"], a0, a1)
            if rc:
                b.add(rc[0], it["y"], rc[2])
                b.add(rc[1], it["y"] + self.planter_h(), rc[3])
            return b
        if table in ("strips", "floors"):
            if table == "floors" and it["id"] == "RING":
                for rc in it.get("rects", []):
                    if p.face_of((rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5) == f:
                        cr = p.clip_rect(f, rc, a0, a1)
                        if cr:
                            b.add(cr[0], it["y"], cr[2])
                            b.add(cr[1], it["y"], cr[3])
                return b
            s = it if table == "strips" else p.strip_by_id[it["id"]]
            lo = max(a0, min(s["a"][0], s.get("a_foot", s["a"][0])))
            hi = min(a1, s["a"][1])
            rc = p.frame_rect(f, lo, hi, s["r"][0], s["r"][1])
            b.add(rc[0], s["y"], rc[2])
            b.add(rc[1], s["y"], rc[3])
            return b
        return item_box(p, table, it)

    def planter_h(self):
        return self.p.planter_raise

    def finish_pieces(self):
        for pid, pc in self.pieces.items():
            box = pc["_box"]
            for table, idx in pc["owns"].items():
                for i in idx:
                    box.add_box(self.owned_box(pc, table, i))
            if pc["kind"] in ("lap", "foot") and pc.get("_level_range"):
                f = pc["face"]
                lo, hi = pc["_level_range"]
                s = self.p.strip_by_id.get(pc.get("strip"))
                if s is not None:
                    rc = self.p.frame_rect(f, lo, hi, s["r"][0], s["r"][1])
                    box.add(rc[0], s["y"], rc[2])
                    box.add(rc[1], s["y"], rc[3])
            # public ledge metres in this piece (private ones are counted later)
            pc["_ledge_segs"] = []
            for li, seg in pc.get("_segs", {}).get("ledges", {}).items():
                pc["_ledge_segs"].append((li, seg[2] - seg[1]))

    # -- light units ------------------------------------------------------------------------------
    def light_units(self):
        p, d = self.p, self.d
        units = {}

        def unit_for_piece(pid):
            pc = self.pieces.get(pid)
            if pc is None:
                return None
            if pc["kind"] in ("lap", "foot"):
                return "LIGHT_%s%d" % (pc["face"], pc["lap"])
            if pc["kind"] in ("hall", "halt"):
                return "LIGHT_HALLS"
            if pc["kind"] == "summit":
                return "LIGHT_SUMMIT"
            return "LIGHT_TOWERS"

        def unit(uid):
            if uid not in units:
                kind = {"LIGHT_HALLS": "halls", "LIGHT_SUMMIT": "summit", "LIGHT_TOWERS": "towers"}.get(uid)
                face = lap = None
                if kind is None:
                    face, lap = uid[6], int(uid[7:])
                    kind = "foot" if lap == 0 else "lap"
                units[uid] = {"id": uid, "kind": kind, "face": face, "lap": lap, "owns": {}, "pieces": [],
                              "_box": Box(), "lit_windows": 0.0, "homes": 0}
            return units[uid]
        for f in p.faces:
            for lap in sorted({0} | {l for _, l, _ in p.streets[f]}):
                unit("LIGHT_%s%d" % (f, lap))
        unit("LIGHT_HALLS")
        unit("LIGHT_SUMMIT")
        unl = {}
        piece_of = {}
        for pid, pc in self.pieces.items():
            for table, idx in pc["owns"].items():
                for i in idx:
                    piece_of.setdefault((table, i), pid)
        for table in LIGHT_TABLES:
            v = d.get(table)
            if v is None:
                continue
            for i, it in enumerate(v if isinstance(v, list) else [v]):
                if table == "homes":
                    f, m = it.get("face"), int(it.get("m", 0))
                    uid = "LIGHT_SUMMIT" if m >= p.m_top else ("LIGHT_%s%d" % (f, p.lap_of(f, m)) if f in p.faces else None)
                else:
                    uid = unit_for_piece(piece_of.get((table, i)))
                if uid is None:
                    unl.setdefault(table, []).append(i)
                    continue
                u = unit(uid)
                u["owns"].setdefault(table, []).append(i)
                if table == "homes":
                    u["homes"] += int(it.get("count", 0))
                    u["lit_windows"] += it.get("count", 0) * it.get("storeys", 1) * it.get("lit_share", 0.0)
                else:
                    u["_box"].add_box(item_box(p, table, it))
        for pid, pc in self.pieces.items():
            uid = unit_for_piece(pid)
            if uid in units:
                units[uid]["pieces"].append(pid)
                units[uid]["_box"].add_box(pc["_box"])
        out = []
        newer = "band_stairs" in d or "lap5" in d
        shops = d.get("shops") or []
        for uid in sorted(units):
            u = units[uid]
            rec = {"id": u["id"], "kind": u["kind"], "face": u["face"], "lap": u["lap"],
                   "aabb": u["_box"].flat(), "owns": u["owns"], "pieces": sorted(u["pieces"]),
                   "homes": u["homes"], "lit_windows_est": round(u["lit_windows"], 1)}
            if newer:
                # model round 4 and 5: what lights each unit carries besides homes (a shop front, a lap-5
                # pavilion or kiosk, a stair hall's head door)
                own_shops = u["owns"].get("shops", [])
                rec["shops"] = sum(1 for i in own_shops if shops[i].get("lap") != PRIVATE_LAP)
                rec["pavilions"] = sum(1 for i in own_shops if shops[i].get("lap") == PRIVATE_LAP)
                rec["stair_halls"] = len(u["owns"].get("band_stairs", []))
            out.append(rnd(rec))
        return out, unl

    # -- soffits ----------------------------------------------------------------------------------
    def soffits(self):
        """every cell bottom not covered by a top at its height (cells of the tier below, plinth, solids)"""
        d = self.d
        G = 20.0
        cover = {}

        def key(y):
            return round(y, 3)

        def add(y, rc):
            grid = cover.setdefault(key(y), {})
            for ii in range(int(math.floor(rc[0] / G)), int(math.floor(rc[1] / G)) + 1):
                for jj in range(int(math.floor(rc[2] / G)), int(math.floor(rc[3] / G)) + 1):
                    grid.setdefault((ii, jj), []).append(rc)
        for c in d.get("cells", []):
            add(c["y1"], c["top"])
        pl = d.get("plinth")
        if pl:
            add(pl["y1"], pl["top"])
        for s in d.get("solids", []):
            add(s["y1"], s["rect"])
        # model round 4: a walk structure piece whose top meets a cell's bottom (a lintel, its back fill, a
        # landing, a spine) covers it too; a flight's top slopes, so only its high end could meet one
        spans = {}
        for t in ("band_pieces", "well_pieces", "lintels", "columns", "court_bridges"):
            for pc in d.get(t) or []:
                if isinstance(pc, dict) and is_rect(pc.get("rect")) and isinstance(pc.get("y1"), (int, float)) \
                        and isinstance(pc.get("y0"), (int, float)) and pc.get("kind") not in ("flight", "parapet"):
                    rc = pc["rect"]
                    for ii in range(int(math.floor(rc[0] / G)), int(math.floor(rc[1] / G)) + 1):
                        for jj in range(int(math.floor(rc[2] / G)), int(math.floor(rc[3] / G)) + 1):
                            spans.setdefault((ii, jj), []).append((rc, pc["y0"], pc["y1"]))
        out = []
        for ci, c in enumerate(d.get("cells", [])):
            B = c["bottom"]
            grid = cover.get(key(c["y0"]), {})
            seen, cuts = set(), []
            for ii in range(int(math.floor(B[0] / G)), int(math.floor(B[1] / G)) + 1):
                for jj in range(int(math.floor(B[2] / G)), int(math.floor(B[3] / G)) + 1):
                    for rc in grid.get((ii, jj), []):
                        if id(rc) not in seen and rect_overlap(B, rc):
                            seen.add(id(rc))
                            cuts.append(rc)
                    for rc, y0, y1 in spans.get((ii, jj), ()):
                        # a piece reaching up to (or through) the cell's bottom closes it there
                        if id(rc) not in seen and y0 < c["y0"] - 1e-3 and y1 > c["y0"] - 1e-3 and rect_overlap(B, rc):
                            seen.add(id(rc))
                            cuts.append(rc)
            left = [list(B)]
            for rc in cuts:
                nxt = []
                for r in left:
                    nxt += rect_minus(r, rc)
                left = nxt
                if not left:
                    break
            for r in left:
                if r[1] - r[0] >= MIN_SOFFIT and r[3] - r[2] >= MIN_SOFFIT:
                    out.append(rnd({"rect": r, "y": c["y0"], "m": int(c["m"]), "cell": ci}))
        return out

    # -- private ledges ------------------------------------------------------------------------
    def private_ledges(self):
        """the rule of DESIGN 1.4 and 6.3: a ledge is private if no stair band passes it (unreached), if it
        lies in lap 5, or if it is narrower than PRIVATE_DEPTH (the cornices). A band run passes a ledge when
        it is on the same face, the ledge's level is within the run's m0..m1, and the band's centre a lies
        within half the band's width of the ledge's a range (the ledges are split at the band's groove)."""
        d, p = self.d, self.p
        if p.model_public:
            # model round 4: the model decides (ledges[].public, with its reason in access); a ledge with
            # no flag is private (it cannot be shown to be reached)
            out, why = [], {}
            for i, L in enumerate(d.get("ledges", [])):
                if L.get("public") is True:
                    continue
                reasons = ["model: %s" % L.get("access", "no public flag")]
                if L.get("cut_off"):
                    reasons.append("cut off")
                out.append(i)
                why[str(i)] = reasons
            return out, why
        bands = d.get("bands") or {}
        runs = bands.get("runs")
        half = 0.5 * bands.get("width", 12.0)
        if runs is None:
            runs = []
            for s in d.get("stairs", []):
                if s.get("kind") == "band":
                    lo, hi = sorted((self._floor_m(s.get("from")), self._floor_m(s.get("to"))))
                    runs.append({"face": s.get("face"), "a": s.get("a"), "m0": lo, "m1": hi})
            self.notes.append("bands.runs missing: band passes read from stairs of kind band")
        out, why = [], {}
        for i, L in enumerate(d.get("ledges", [])):
            f, m = L["face"], int(L["m"])
            reasons = []
            reached = any(r.get("face") == f and r.get("m0", 0) <= m <= r.get("m1", -1) and
                          L["a"][0] - half - 0.01 <= r.get("a", INF) <= L["a"][1] + half + 0.01 for r in runs)
            if not reached:
                reasons.append("unreached")
            if p.lap_of(f, m) == PRIVATE_LAP:
                reasons.append("lap 5")
            if L.get("depth", INF) < PRIVATE_DEPTH:
                reasons.append("cornice %.2f m" % L["depth"])
            if reasons:
                out.append(i)
                why[str(i)] = reasons
        return out, why

    def ledge_spans(self, L):
        """the a ranges where a ledge really lies: its own range minus every corner flight block it runs into
        (the model cuts the cells there for the block's notch but exports the ledge rect uncut)"""
        p = self.p
        f = L["face"]
        spans = [list(L["a"])]
        for cf in self.d.get("corner_flights", []):
            br = cf.get("block_rect")
            if not is_rect(br) or not rect_overlap(L["rect"], br):
                continue
            if not (cf["y"][0] - 0.01 <= L["y"] <= cf["y"][1] + p.planter_raise + 0.01):
                continue
            c0, c1 = p.a_range(f, br)
            nxt = []
            for s0, s1 in spans:
                if c1 <= s0 or c0 >= s1:
                    nxt.append([s0, s1])
                    continue
                if c0 > s0:
                    nxt.append([s0, c0])
                if c1 < s1:
                    nxt.append([c1, s1])
            if nxt != spans:
                self.cut_ledges.add(id(L))
            spans = nxt
        return [sp for sp in spans if sp[1] - sp[0] > 1e-6]

    def _floor_m(self, fid):
        s = self.p.strip_by_id.get(fid)
        if s is not None:
            return int(s["m"])
        return 0

    # -- barriers ---------------------------------------------------------------------------------
    def barriers(self, private):
        """closed boxes, from the exported tables only. p0, p1 = the centre line in plan [x, z]; w = thickness
        across it; y0, y1 = bottom and top. Sloped walls also carry bottom = [at p0, at p1] and
        top = [at p0, at p1]; y0, y1 are then their lowest bottom and highest top. A box with "when":
        "railway" stands only with the railway, one with "when": "no_railway" only without it; a box with
        "until": "band" closes a band's head until the band's flights are built (MODEL-1).

        Kinds: street_planter (the exported boxes, opened where a bridge lands), ledge_planter, parapet
        (private ledges' ends, every uncovered stretch of a street's outer edge, the U round a band's head,
        the long sides of every bridge but the hall bridges), flight_wall."""
        d, p = self.d, self.p
        out = []
        piece_of = {}
        for pid, pc in self.pieces.items():
            for table in ("street_planters", "ledges", "corner_flights", "bridges"):
                for i in pc["owns"].get(table, []):
                    seg = pc.get("_segs", {}).get(table, {}).get(i)
                    piece_of.setdefault((table, i), []).append((pid, seg))

        def box_from_rect(rc, y0, y1, kind, src, along=None):
            dx, dz = rc[1] - rc[0], rc[3] - rc[2]
            if along is None:
                along = "x" if dx >= dz else "z"
            if along == "x":
                zc = (rc[2] + rc[3]) * 0.5
                return {"p0": [rc[0], zc], "p1": [rc[1], zc], "w": dz, "y0": y0, "y1": y1, "kind": kind, "src": src}
            xc = (rc[0] + rc[1]) * 0.5
            return {"p0": [xc, rc[2]], "p1": [xc, rc[3]], "w": dx, "y0": y0, "y1": y1, "kind": kind, "src": src}

        def first_piece(table, i, a=None):
            lst = piece_of.get((table, i), [])
            if a is not None:
                for pid, seg in lst:
                    if seg is None or seg[1] <= a <= seg[2]:
                        return pid
            return lst[0][0] if lst else None

        def frame_box(f, a0, a1, r0, r1, y0, y1, kind, src, piece):
            """a box between a0..a1 along face f and r0..r1 out, its long side along a (a parapet on an edge) or
            along r (across an edge)"""
            if a1 - a0 >= r1 - r0:
                rc = (r0 + r1) * 0.5
                q0, q1, w = p.xz(f, a0, rc), p.xz(f, a1, rc), r1 - r0
            else:
                ac = (a0 + a1) * 0.5
                q0, q1, w = p.xz(f, ac, r0), p.xz(f, ac, r1), a1 - a0
            return {"p0": [q0[0], q0[1]], "p1": [q1[0], q1[1]], "w": w, "y0": y0, "y1": y1, "kind": kind,
                    "src": src, "piece": piece}

        def minus(spans, cuts):
            for c0, c1 in cuts:
                nxt = []
                for s0, s1 in spans:
                    if c1 <= s0 or c0 >= s1:
                        nxt.append((s0, s1))
                        continue
                    if c0 > s0:
                        nxt.append((s0, c0))
                    if c1 < s1:
                        nxt.append((c1, s1))
                spans = nxt
            return spans

        # where a bridge lands on a street's outer edge: (strip id) -> [(a0, a1, bridge index)]; the bridge
        # lies outside the edge (its r range starts at the edge) at the street's height
        hall_bridges = [tuple((h.get("bridge") or {}).get("rect") or ()) for h in p.halls]
        mouths = {}
        landing_decks = list(enumerate(d.get("bridges", [])))
        if p.has_pieces:
            # model round 4: a berth (an air-dock jetty) on a street's edge is a route landing too
            landing_decks += [(("berths", k), b) for k, b in enumerate(d.get("berths") or [])]
        for bi, br in landing_decks:
            rc = br.get("rect") if isinstance(br, dict) else None
            if not is_rect(rc) or not isinstance(br.get("y"), (int, float)) or tuple(rc) in hall_bridges:
                continue
            for st in p.strips:
                if int(st["m"]) >= p.m_top or abs(st["y"] - br["y"]) > 0.01:
                    continue
                f = st["face"]
                r_lo = min(p.r(f, x, z) for x in rc[:2] for z in rc[2:])
                if abs(r_lo - st["r"][1]) > NOTCH_MIN:
                    continue
                a0, a1 = p.a_range(f, rc)
                mouths.setdefault(st["id"], []).append((a0, a1, bi))

        # street planters: the boxes as exported, sunk OVERLAP into the street, long side along the street;
        # cut open where a bridge lands (DESIGN 6.2: junctions stay open)
        edge_cover = {}                     # strip id -> [(a0, a1, r_inner)] of its planters
        for i, sp in enumerate(d.get("street_planters", [])):
            rc = [sp["x"][0], sp["x"][1], sp["z"][0], sp["z"][1]]
            s = p.strip_by_id.get(sp.get("floor"))
            if s is None:
                b = box_from_rect(rc, sp["y"][0] - OVERLAP, sp["y"][1], "street_planter", ["street_planters", i])
                b["piece"] = first_piece("street_planters", i)
                out.append(b)
                continue
            f = s["face"]
            along = "x" if abs(p.A[f][0]) > 0.5 else "z"
            a0, a1 = p.a_range(f, rc)
            r_in = min(p.r(f, x, z) for x in rc[:2] for z in rc[2:])
            for s0, s1 in minus([(a0, a1)], [(m0, m1) for m0, m1, _ in mouths.get(s["id"], [])]):
                if s1 - s0 < EDGE_GAP_MIN:
                    continue
                part = p.clip_rect(f, rc, s0, s1)
                b = box_from_rect(part, sp["y"][0] - OVERLAP, sp["y"][1], "street_planter", ["street_planters", i], along)
                b["piece"] = first_piece("street_planters", i)
                out.append(b)
                edge_cover.setdefault(s["id"], []).append((s0, s1, r_in))
        planters = list(out)
        # ledge planters: the planter strip at the ledge's outer edge, planter_raise high; one box per piece
        # the ledge runs through, so a box never crosses a piece edge; only where the ledge exists (spans)
        priv = set(private)
        ledge_parapets = []
        # model round 4: the private runs the model closes itself at band landings (band_parapets)
        bp_at = {}
        for bp in d.get("band_parapets") or []:
            if isinstance(bp, dict) and bp.get("run") and isinstance(bp.get("a"), (int, float)):
                bp_at.setdefault(bp["run"], []).append(float(bp["a"]))
        for i, L in enumerate(d.get("ledges", [])):
            rc = L.get("planter_rect")
            if not is_rect(rc):
                continue
            f = L["face"]
            along = "x" if abs(p.A[f][0]) > 0.5 else "z"
            spans = self.ledge_spans(L)
            for pid, seg in piece_of.get(("ledges", i), [(None, None)]):
                for s0, s1 in spans:
                    lo, hi = (s0, s1) if seg is None else (max(s0, seg[1]), min(s1, seg[2]))
                    if hi - lo < 1e-6:
                        continue
                    part = p.clip_rect(f, rc, lo, hi)
                    if not part or max(part[1] - part[0], part[3] - part[2]) < 1e-6:
                        continue
                    b = box_from_rect(part, L["y"] - OVERLAP, L["y"] + p.planter_raise, "ledge_planter",
                                      ["ledges", i], along)
                    b["piece"] = pid
                    out.append(b)
                    planters.append(b)
            # private ledges: a parapet across the walkable part at both ends of every span (DESIGN 6.3)
            if i in priv:
                for end, a_end in [(e, sp_[e]) for sp_ in spans for e in (0, 1)]:
                    if any(abs(a_bp - a_end) <= BAND_PARAPET_NEAR for a_bp in bp_at.get(L.get("id"), [])):
                        continue            # the model's own band parapet closes this end
                    if L.get("passage") and any(
                            cb.get("kind") == "landing" and abs(float(cb.get("y1", -1e9)) - L["y"]) <= 0.05
                            and is_rect(cb.get("rect")) and rect_overlap(L["rect"], cb["rect"], -0.05)
                            and min(p.a_range(f, cb["rect"])) - 0.05 <= a_end <= max(p.a_range(f, cb["rect"])) + 0.05
                            for t_ in ("court_bridges", "band_pieces") for cb in d.get(t_) or []
                            if isinstance(cb, dict)):
                        continue            # a passage run: a court bridge or a band's tread landing meets this
                        #                     end flush (the route goes on)
                    a_in = a_end + (PARAPET_W * 0.5 if end == 0 else -PARAPET_W * 0.5)
                    r0, r1 = L["r"] - L.get("depth", 0.0), L["r"] - L.get("planter_w", 0.0)
                    q0 = p.xz(f, a_in, r0)
                    q1 = p.xz(f, a_in, r1)
                    ledge_parapets.append({"p0": [q0[0], q0[1]], "p1": [q1[0], q1[1]], "w": PARAPET_W,
                                           "y0": L["y"] - OVERLAP, "y1": L["y"] + PARAPET_H, "kind": "parapet",
                                           "src": ["ledges", i], "piece": first_piece("ledges", i, a_in)})
        # a private ledge's parapet stops where it enters a planter box (that planter closes the corner)
        for b in ledge_parapets:
            out += clip_out(b, planters)
        # corner flight side walls: one sloped box per flight, one flat box per landing, side_wall_h above
        # the stair line and OVERLAP below it
        for i, cf in enumerate(d.get("corner_flights", [])):
            wr = cf.get("side_wall_r")
            if not wr:
                continue
            f = cf["face"]
            rc_mid = (wr[0] + wr[1]) * 0.5
            w = abs(wr[1] - wr[0])
            parts = [(fl["a"], fl["y"]) for fl in cf.get("flights", []) if isinstance(fl, dict)] + \
                    [(ld["a"], [ld["y"], ld["y"]]) for ld in cf.get("landings", []) if isinstance(ld, dict)]
            for (a0, a1), (ya, yb) in sorted(parts):
                q0, q1 = p.xz(f, a0, rc_mid), p.xz(f, a1, rc_mid)
                bot = [ya - OVERLAP, yb - OVERLAP]
                top = [ya + self.p.wall_h, yb + self.p.wall_h]
                b = {"p0": [q0[0], q0[1]], "p1": [q1[0], q1[1]], "w": w, "y0": min(bot), "y1": max(top),
                     "kind": "flight_wall", "src": ["corner_flights", i], "piece": first_piece("corner_flights", i)}
                if abs(ya - yb) > 1e-6:
                    b["bottom"], b["top"] = bot, top
                out.append(b)

        # street edges: every stretch of a street's outer edge (a_level .. a1 at r1) that no planter covers gets
        # a parapet; a band's head (the band's groove cut into the edge) gets a U of parapets round its notch
        # until the band's flights exist; a bridge's mouth stays open while the bridge stands and is closed by a
        # parapet that stands only without the railway when the bridge is the railway's
        cuts = d.get("cuts", [])
        real_bands = {pc.get("band") for pc in d.get("band_pieces") or [] if isinstance(pc, dict)}
        for si, st in enumerate(p.strips):
            m = int(st["m"])
            if m >= p.m_top:
                continue
            f, y, r1 = st["face"], st["y"], st["r"][1]
            lo, hi = st.get("a_level", st["a"][0]), st["a"][1]
            runs = self.strip_runs.get(st["id"], [])
            y0, y1 = y - OVERLAP, y + PARAPET_H
            notches = []
            for ci, c in enumerate(cuts):
                if not (isinstance(c, dict) and c.get("kind") == "band" and c.get("face") == f
                        and c.get("m0", 1e9) <= m - 1 <= c.get("m1", -1e9)):
                    continue
                if c.get("id") in real_bands:
                    continue            # its stair hall is in the data: the head is an opening, not a notch
                rn = next((float(e[2]) for e in c.get("dist_by_m", []) if int(e[0]) == m - 1), None)
                if rn is None or rn > r1 - NOTCH_MIN or c["a1"] <= lo or c["a0"] >= hi:
                    continue
                notches.append((max(c["a0"], lo), min(c["a1"], hi), rn, ci))
            cover = edge_cover.get(st["id"], [])
            mouth = mouths.get(st["id"], [])
            open_mouths = [(m0, m1) for m0, m1, bi in mouth if isinstance(bi, tuple) or not self.is_railway("bridges", bi)]
            rail_mouths = [(m0, m1) for m0, m1, bi in mouth if not isinstance(bi, tuple) and self.is_railway("bridges", bi)]
            gaps = minus([(lo, hi)], [(c0, c1) for c0, c1, _ in cover] + [(n0, n1) for n0, n1, _, _ in notches]
                         + open_mouths)
            if p.has_pieces:
                # model round 4: where a route lands on the edge (a stair, a court bridge, a door, a bridge
                # deck at the street's level just outside) the edge stays open; where the street has no
                # floor at its own level just inside (a stair opening) no parapet can stand
                gaps = [g for g0, g1 in gaps for g in self.edge_spans(f, g0, g1, r1, y)]
            for g0, g1 in gaps:
                if g1 - g0 < EDGE_GAP_MIN:
                    continue
                # inside a railway bridge's mouth the parapet stands only without the railway
                parts = [(g0, g1, None)]
                for m0, m1 in rail_mouths:
                    nxt = []
                    for a, b_, w in parts:
                        if w is not None or m1 <= a or m0 >= b_:
                            nxt.append((a, b_, w))
                            continue
                        if m0 > a:
                            nxt.append((a, m0, None))
                        nxt.append((max(a, m0), min(b_, m1), "no_railway"))
                        if m1 < b_:
                            nxt.append((m1, b_, None))
                    parts = nxt
                for a, b_, when in parts:
                    if b_ - a < EDGE_GAP_MIN:
                        continue
                    bx = frame_box(f, a, b_, r1 - PARAPET_W, r1, y0, y1, "parapet", ["strips", si],
                                   self.run_of(runs, (a + b_) * 0.5))
                    if when:
                        bx["when"] = when
                    out.append(bx)
            for n0, n1, rn, ci in notches:
                # the base along the notch's floor edge, and a side on each end out to the planter's inner
                # face (or to the edge parapet); every box touches the next, none overlaps
                src = ["cuts", ci]
                base = frame_box(f, n0 - PARAPET_W, n1 + PARAPET_W, rn - PARAPET_W, rn, y0, y1, "parapet", src,
                                 self.run_of(runs, (n0 + n1) * 0.5))
                base["until"] = "band"
                out += clip_out(base, planters)       # a planter deeper than the notch closes that end
                for a_side in (n0 - PARAPET_W, n1):
                    am = a_side + PARAPET_W * 0.5
                    r_end = r1 - PARAPET_W
                    for c0, c1, r_in in cover:
                        if c0 - EDGE_GAP_MIN <= am <= c1 + EDGE_GAP_MIN:
                            r_end = min(r_end, r_in)
                    if r_end - rn < EDGE_GAP_MIN:
                        continue
                    side = frame_box(f, a_side, a_side + PARAPET_W, rn, r_end, y0, y1, "parapet", src,
                                     self.run_of(runs, am))
                    side["until"] = "band"
                    out += clip_out(side, planters)

        # bridges: a parapet along both long sides of every bridge but the hall bridges (which are part of
        # their street); a railway bridge's parapets stand only with the railway
        for bi, br in enumerate(d.get("bridges", [])):
            rc = br.get("rect") if isinstance(br, dict) else None
            if not is_rect(rc) or not isinstance(br.get("y"), (int, float)) or tuple(rc) in hall_bridges:
                continue
            y = br["y"]
            dx, dz = rc[1] - rc[0], rc[3] - rc[2]
            for k in (0, 1):
                if dx >= dz:
                    zc = rc[2] + PARAPET_W * 0.5 if k == 0 else rc[3] - PARAPET_W * 0.5
                    q0, q1 = [rc[0], zc], [rc[1], zc]
                else:
                    xc = rc[0] + PARAPET_W * 0.5 if k == 0 else rc[1] - PARAPET_W * 0.5
                    q0, q1 = [xc, rc[2]], [xc, rc[3]]
                bx = {"p0": q0, "p1": q1, "w": PARAPET_W, "y0": y - OVERLAP, "y1": y + PARAPET_H, "kind": "parapet",
                      "src": ["bridges", bi], "piece": first_piece("bridges", bi)}
                if self.is_railway("bridges", bi):
                    bx["when"] = "railway"
                out.append(bx)
        if p.has_pieces or d.get("band_parapets") or trench_parapets(d):
            out += self.walk_structure_barriers(out, private)
            # a pier or column the model stands on a planter or a ledge cuts the barrier there (the solid is
            # the barrier; a box running through it would be hidden and doubled)
            cols = [rect_box(s["rect"], s["y0"], s["y1"], "solid", None) for s in d.get("solids") or []
                    if isinstance(s, dict) and is_rect(s.get("rect")) and s.get("id") in self.column_ids()]
            if cols:
                cut = []
                for b in out:
                    cut += clip_out(b, cols) if b["kind"] not in MODEL_PARAPETS else [b]
                out = cut
        return [rnd(b) for b in out]

    def column_ids(self):
        """the ids of the model's piers and columns (footbridge_piers, gallery_columns) among its solids"""
        return {c.get("id") for t in ("footbridge_piers", "gallery_columns") for c in self.d.get(t) or []
                if isinstance(c, dict)}

    # -- model round 4: the walk structure's barriers ------------------------------------------------
    def edge_spans(self, f, a0, a1, r_edge, y):
        """the parts of a street's outer edge (a0..a1 at r_edge, walk at y) that need a parapet: the street
        has its own floor just inside (a cell or a stair piece, not only its floors[] rect) and no walk
        surface within JUNCTION of y just outside (where a route lands the edge stays open)"""
        p, mass = self.p, self.mass
        L = a1 - a0
        if L < EDGE_GAP_MIN:
            return []
        n = max(1, int(math.ceil(L / SCAN_STEP - 1e-9)))
        h = L / n
        spans = []
        cur = None
        for k in range(n):
            a = a0 + h * (k + 0.5)
            xi, zi = p.xz(f, a, r_edge - SCAN_OUT)
            xo, zo = p.xz(f, a, r_edge + SCAN_OUT)
            inside = any(abs(c - y) <= 0.05 for c, src in mass.floors_at(xi, zi) if src != "floor")
            landing = any(abs(c - y) <= JUNCTION for c, _ in mass.floors_at(xo, zo))
            good = inside and not landing
            lo, hi = a - h * 0.5, a + h * 0.5
            if good and cur is not None and abs(cur[1] - lo) < 1e-9:
                cur[1] = hi
            elif good:
                cur = [lo, hi]
                spans.append(cur)
            else:
                cur = None
            if not good:
                self.scan_stats["street_edge_open"] = self.scan_stats.get("street_edge_open", 0) + 1
        return [(s0, s1) for s0, s1 in spans if s1 - s0 >= EDGE_GAP_MIN]

    def ledge_walks(self, private):
        """the public ledges' walks as scan items: the ledge rect without its planter strip, per span between
        corner blocks; key ("ledges", i)"""
        p = self.p
        priv = set(private)
        out = []
        for i, L in enumerate(self.d.get("ledges", [])):
            if i in priv or not is_rect(L.get("rect")):
                continue
            f, y = L["face"], float(L["y"])
            pr = L.get("planter_rect")
            for s0, s1 in self.ledge_spans(L):
                rc = p.clip_rect(f, L["rect"], s0, s1)
                if not rc:
                    continue
                parts = rect_minus(rc, pr) if is_rect(pr) else [rc]
                for part in parts:
                    if part[1] - part[0] > SLIVER and part[3] - part[2] > SLIVER:
                        out.append((("ledges", i), part, (lambda x, z, y=y: y)))
        return out

    # -- model round 4: the walk lists of milestone M3 (DESIGN 1.4, 6.2) -------------------------------
    def walk_lists(self, private, bars):
        """(walk_floors, walk_edges, walk_links) for a file with a walk graph; three empty lists otherwise.

        walk_floors: every floor the game builds for walking, flat or ramp, each with the piece that owns it
          and the walk-graph node it belongs to (node "" when the graph has no node for it):
          flat {id, piece, kind, node, rect, y}; ramp {id, piece, kind, node, p0, p1, width} with p0 and p1
          the centre line's ends [x, y, z] (low end first as the data gives it) and width across it.
          kinds: floor (floors[] rects, clipped to each owning piece as nav does), gallery (halls[].galleries),
          ledge (public ledges without their planter strip, per owning run, cut at corner blocks), corner
          (corner flight landings; corner flights are ramps), bridge, berth, band (band flights and landings),
          well (well flights and landings), court (court bridges).
        walk_edges: the barrier lines and walls along the walk floors: {piece, a, b, kind, h, draw, w, n, bar}.
          a, b: the line's ends at floor level [x, y, z] on the walk side of the barrier (its face) or on the
          piece's side (a wall); kind planter, parapet or wall (flight walls and stair-hall rock); h the
          barrier's top over the floor (WALL_H for rock); w the barrier's thickness (0 for rock); n [nx, nz]
          from the floor toward the edge; bar the barriers index (missing for rock). draw is false
          everywhere: every barrier is a closed box the shell draws (a rail kit dresses it, DESIGN 2.2 item 10).
        walk_links: the model's walk graph edges {a, b, how} (node ids; lifts and railway off)."""
        d, p = self.d, self.p
        wg = d.get("walk_graph")
        if not isinstance(wg, dict):
            return [], [], []
        floors = []
        owner = {}
        for pid, pc in self.pieces.items():
            for table, idx in pc["owns"].items():
                for i in idx:
                    owner.setdefault((table, i), []).append(pid)

        def flat(fid, piece, kind, node, rc, y):
            floors.append({"id": fid, "piece": piece, "kind": kind, "node": node, "rect": list(rc), "y": y})

        def ramp(fid, piece, kind, node, p0, p1, width):
            floors.append({"id": fid, "piece": piece, "kind": kind, "node": node, "p0": list(p0), "p1": list(p1),
                           "width": width})
        # floors[]: nav's rule (the owners on the rect's face, each clipping to its a range)
        for i, fl in enumerate(d.get("floors", [])):
            own = [self.pieces[o] for o in owner.get(("floors", i), [])]
            for k, rc in enumerate(fl.get("rects", [])):
                if not is_rect(rc):
                    continue
                fid = "%s#%d" % (fl["id"], k)
                if len(own) == 1 or (own and all(o.get("face") is None for o in own)):
                    flat(fid, own[0]["id"], "floor", fl["id"], rc, fl["y"])
                    continue
                rf = p.face_of((rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5)
                ofaces = {o.get("face") for o in own if o.get("face") is not None}
                for o in own:
                    f = o.get("face")
                    if f is None or (rf != f and rf in ofaces):
                        continue
                    lo_a, hi_a = o["_clip"] if o["_clip"] is not None else (-INF, INF)
                    part = p.clip_rect(f, rc, lo_a, hi_a)
                    if part and part[1] - part[0] >= SLIVER and part[3] - part[2] >= SLIVER:
                        flat("%s@%s" % (fid, o["id"]), o["id"], "floor", fl["id"], part, fl["y"])
        for h in d.get("halls", []):
            for g in h.get("galleries") or []:
                if not isinstance(g, dict) or not isinstance(g.get("y"), (int, float)):
                    continue
                node = "GALLERY_%s_%d" % (h["id"], int(round(g["y"])))
                for k, rc in enumerate(g.get("rects") or []):
                    if is_rect(rc):
                        flat("%s#%d" % (node, k), "HALL_%s" % h["id"], "gallery", node, rc, g["y"])
        # public ledges, per owning run
        priv = set(private)
        for i, L in enumerate(d.get("ledges", [])):
            if i in priv:
                continue
            f, y = L["face"], float(L["y"])
            pr = L.get("planter_rect")
            node = L.get("id") or "ledge:%d" % i
            k = 0
            for pid in owner.get(("ledges", i), []):
                seg = self.pieces[pid].get("_segs", {}).get("ledges", {}).get(i)
                for s0, s1 in self.ledge_spans(L):
                    lo, hi = (s0, s1) if seg is None else (max(s0, seg[1]), min(s1, seg[2]))
                    if hi - lo < SLIVER:
                        continue
                    rc = p.clip_rect(f, L["rect"], lo, hi)
                    for part in (rect_minus(rc, pr) if rc and is_rect(pr) else ([rc] if rc else [])):
                        if part[1] - part[0] >= SLIVER and part[3] - part[2] >= SLIVER:
                            flat("%s#%d" % (node, k), pid, "ledge", node, part, y)
                            k += 1
        # corner flights (ramps along a over the stair lane) and their landings
        for i, cf in enumerate(d.get("corner_flights", [])):
            s = p.strip_by_id.get(cf.get("strip"))
            sr = cf.get("stair_r")
            if s is None or not (isinstance(sr, list) and len(sr) == 2):
                continue
            f = cf["face"]
            piece = (owner.get(("corner_flights", i)) or [None])[0]
            node = "CORNER_%s" % cf.get("k", i)
            rm, wd = (sr[0] + sr[1]) * 0.5, abs(sr[1] - sr[0])
            for k, fl in enumerate(cf.get("flights", [])):
                (a0, a1), (y0, y1) = fl["a"], fl["y"]
                q0, q1 = p.xz(f, a0, rm), p.xz(f, a1, rm)
                ramp("%s#f%d" % (node, k), piece, "corner", node, [q0[0], y0, q0[1]], [q1[0], y1, q1[1]], wd)
            for k, ld in enumerate(cf.get("landings", [])):
                flat("%s#l%d" % (node, k), piece, "corner", node, p.frame_rect(f, ld["a"][0], ld["a"][1], sr[0], sr[1]),
                     ld["y"])
        for key, kind in (("bridges", "bridge"), ("berths", "berth")):
            for i, b in enumerate(d.get(key, [])):
                if isinstance(b, dict) and is_rect(b.get("rect")) and isinstance(b.get("y"), (int, float)):
                    if self.is_railway(key, i):
                        continue
                    flat(b.get("id") or "%s:%d" % (key, i), (owner.get((key, i)) or [None])[0], kind,
                         b.get("id") or "", b["rect"], b["y"])
        # the walk structure
        for table, kind in (("band_pieces", "band"), ("well_pieces", "well"), ("court_bridges", "court")):
            for i, pc in enumerate(d.get(table) or []):
                if not (isinstance(pc, dict) and pc.get("kind") in WALK_PIECE_KINDS and is_rect(pc.get("rect"))):
                    continue
                piece = (owner.get((table, i)) or [None])[0]
                node = pc.get("band") or (("WELL_%s" % pc["hall"]) if pc.get("hall") else pc.get("id", ""))
                fid = "%s:%d" % (table, i)
                rc = pc["rect"]
                if pc["kind"] == "flight":
                    if pc.get("axis") == "x":
                        zc = (rc[2] + rc[3]) * 0.5
                        ramp(fid, piece, kind, node, [rc[0], pc["y_at_lo"], zc], [rc[1], pc["y_at_hi"], zc], rc[3] - rc[2])
                    else:
                        xc = (rc[0] + rc[1]) * 0.5
                        ramp(fid, piece, kind, node, [xc, pc["y_at_lo"], rc[2]], [xc, pc["y_at_hi"], rc[3]], rc[1] - rc[0])
                else:
                    flat(fid, piece, kind, node, rc, pc["y1"])
        floors = [rnd(f) for f in floors]
        index = FloorIndex(floors)
        # edges: every barrier box beside a walk floor, on each walk side; then the rock walls of the scan
        edges = []
        for bi, b in enumerate(bars):
            fb = box_frame(b)
            (x0, z0), (x1, z1) = b["p0"], b["p1"]
            L = math.hypot(x1 - x0, z1 - z0)
            if L < 1e-9:
                continue
            ux, uz = (x1 - x0) / L, (z1 - z0) / L
            nx, nz = -uz, ux
            bot = b.get("bottom", [b["y0"], b["y0"]])
            top = b.get("top", [b["y1"], b["y1"]])
            f0, f1 = bot[0] + OVERLAP, bot[1] + OVERLAP
            n_s = max(2, int(math.ceil(L / SCAN_STEP)))
            kind = "planter" if "planter" in b["kind"] else ("wall" if b["kind"] == "flight_wall" else "parapet")
            for sg in (1.0, -1.0):
                off = b["w"] * 0.5 + SIDE_PROBE
                # the parts of this side that lie along a walk floor (sampled every SCAN_STEP): one edge each
                ons = []
                for k in range(n_s):
                    t = (k + 0.5) / n_s
                    xm, zm = x0 + (x1 - x0) * t + sg * nx * off, z0 + (z1 - z0) * t + sg * nz * off
                    ons.append(index.on(xm, f0 + (f1 - f0) * t, zm, Y_TOL + 0.45 * SIDE_PROBE))
                k = 0
                while k < n_s:
                    if not ons[k]:
                        k += 1
                        continue
                    k1 = k
                    while k1 + 1 < n_s and ons[k1 + 1]:
                        k1 += 1
                    ta = 0.0 if k == 0 else (k + 0.5) / n_s
                    tb = 1.0 if k1 == n_s - 1 else (k1 + 0.5) / n_s
                    k = k1 + 1
                    fx, fz = sg * nx * b["w"] * 0.5, sg * nz * b["w"] * 0.5
                    ya, yb = f0 + (f1 - f0) * ta, f0 + (f1 - f0) * tb
                    ha = top[0] + (top[1] - top[0]) * ta - ya
                    hb = top[0] + (top[1] - top[0]) * tb - yb
                    edges.append({"piece": b.get("piece"),
                                  "a": [x0 + (x1 - x0) * ta + fx, ya, z0 + (z1 - z0) * ta + fz],
                                  "b": [x0 + (x1 - x0) * tb + fx, yb, z0 + (z1 - z0) * tb + fz],
                                  "kind": kind, "h": max(ha, hb), "draw": False, "w": b["w"],
                                  "n": [-sg * nx, -sg * nz], "bar": bi})
        items = getattr(self, "wall_items", {})
        for run_key, t0, t1, rec in merge_runs(self.walls, lambda r: (r[0], r[1])):
            key, si, ax, v, sg = rec[:5]
            if key not in items:
                continue
            top = items[key][2]
            q0, q1 = ([v, t0], [v, t1]) if ax == "x" else ([t0, v], [t1, v])
            own = owner.get(key) or [None]
            if key[0] == "ledges":
                Lg = d["ledges"][key[1]]
                own = [self.run_of(self.group_pieces(Lg["face"], p.lap_of(Lg["face"], int(Lg["m"]))),
                                   p.a(Lg["face"], (q0[0] + q1[0]) * 0.5, (q0[1] + q1[1]) * 0.5))]
            nn = [sg, 0.0] if ax == "x" else [0.0, sg]
            edges.append({"piece": own[0], "a": [q0[0], top(q0[0] - nn[0] * 0.01, q0[1] - nn[1] * 0.01), q0[1]],
                          "b": [q1[0], top(q1[0] - nn[0] * 0.01, q1[1] - nn[1] * 0.01), q1[1]], "kind": "wall",
                          "h": WALL_H, "draw": False, "w": 0.0, "n": nn})
        edges = [rnd(e) for e in edges]
        links = [{"a": e[0], "b": e[1], "how": e[2] if len(e) > 2 else ""} for e in wg.get("edges", [])
                 if isinstance(e, list) and len(e) >= 2]
        return floors, edges, links

    def walk_structure_barriers(self, existing, private):
        """the barrier boxes of the walk structure (model round 4 and later):
        band_parapet   the model's band_parapets (a private run closed at a band landing), h from the record
        stair_parapet  the model's parapet pieces in band_pieces (the way-in rails), as the record stands
        trench_parapet the model's parapets on corner 20's trench rims (crown.trench_parapets; also solids:
                       "solid" names the solid the shell must then not draw again)
        court_parapet  both long sides of every court bridge ("parapets both sides", court_bridges[].note)
        edge_parapet   a stair, well, court bridge or public ledge side open to a drop of more than JUNCTION
                       with no wall, spine, parapet or planter (EdgeScan): stands on the piece, inside its side
        hole_parapet   a floor (cell top, floors[] rect) beside a stair opening it would fall into: stands on
                       that floor, outside the piece's side"""
        d, p = self.d, self.p
        owner = {}
        for pid, pc in self.pieces.items():
            for table, idx in pc["owns"].items():
                for i in idx:
                    owner.setdefault((table, i), pid)
        new = []
        for i, bp in enumerate(d.get("band_parapets") or []):
            if not (isinstance(bp, dict) and is_rect(bp.get("rect")) and isinstance(bp.get("y"), (int, float))
                    and isinstance(bp.get("h"), (int, float))):
                continue
            b = rect_box(bp["rect"], bp["y"] - OVERLAP, bp["y"] + bp["h"], "band_parapet", ["band_parapets", i])
            b["piece"] = owner.get(("band_parapets", i))
            new.append(b)
        for i, pc in enumerate(d.get("band_pieces") or []):
            if not (isinstance(pc, dict) and pc.get("kind") == "parapet" and is_rect(pc.get("rect"))):
                continue
            floor = pc["y0"] + pc.get("slab", p.slab or 0.0)
            b = rect_box(pc["rect"], floor - OVERLAP, pc["y1"], "stair_parapet", ["band_pieces", i])
            b["piece"] = owner.get(("band_pieces", i))
            new.append(b)
        crown_owner = owner.get(("crown", 0))
        for i, t in enumerate(trench_parapets(d)):
            b = rect_box(t["rect"], t["y0"] - OVERLAP, t["y1"], "trench_parapet", ["trench_parapets", i])
            b["piece"] = crown_owner
            if t.get("id"):
                b["solid"] = t["id"]
            new.append(b)
        railed = set()
        buried = []
        for i, rp in enumerate(d.get("rail_pieces") or []):
            b = rail_box(rp, i, p.slab or 0.0)
            if b is None:
                continue
            if rail_buried(b, self.mass):
                buried.append(rp.get("id", i))
                if rp.get("bridge") is not None:
                    railed.add(rp["bridge"])
                continue
            b["piece"] = owner.get(("rail_pieces", i))
            if rp.get("bridge") is not None:
                railed.add(rp["bridge"])
            new.append(b)
        for i, cb in enumerate(d.get("court_bridges") or []):
            if not (isinstance(cb, dict) and is_rect(cb.get("rect"))) or cb.get("id") in railed:
                continue
            rc, y = cb["rect"], cb["y1"]
            dx, dz = rc[1] - rc[0], rc[3] - rc[2]
            span = cb.get("span")
            along_x = (abs(dx - span) <= abs(dz - span)) if isinstance(span, (int, float)) else dx >= dz
            for k in (0, 1):
                if along_x:
                    zc = rc[2] + PARAPET_W * 0.5 if k == 0 else rc[3] - PARAPET_W * 0.5
                    q0, q1 = [rc[0], zc], [rc[1], zc]
                else:
                    xc = rc[0] + PARAPET_W * 0.5 if k == 0 else rc[1] - PARAPET_W * 0.5
                    q0, q1 = [xc, rc[2]], [xc, rc[3]]
                new.append({"p0": q0, "p1": q1, "w": PARAPET_W, "y0": y - OVERLAP, "y1": y + PARAPET_H,
                            "kind": "court_parapet", "src": ["court_bridges", i],
                            "piece": owner.get(("court_bridges", i))})
        if buried:
            self.notes.append("%d rail pieces lie wholly inside the mass (a wall already guards that side; a model "
                              "fix): no box for %s" % (len(buried), ", ".join(map(str, buried[:6]))))
        # the model's parapets give way to the planters and street parapets they cross (clip_out)
        index = BarrierIndex(existing)
        model = []
        for b in new:
            for c in clip_out(b, index.nearby_boxes(b)):
                model.append(c)
        for b in model:
            index.add(b)
        # the open-edge scan
        if not p.has_pieces:
            return model
        ledge_items = self.ledge_walks(private) if p.model_public else []
        self.mass.set_ledge_walks([(it[1], it[2](0.0, 0.0)) for it in ledge_items])
        scan = EdgeScan(d, p, self.mass, ledge_items)
        res = scan.run(index)
        items = {it[0]: it for it in scan.items}

        def owner_of(key, x, z):
            if key[0] == "ledges":
                L = d["ledges"][key[1]]
                f = L["face"]
                return self.run_of(self.group_pieces(f, p.lap_of(f, int(L["m"]))), p.a(f, x, z))
            return owner.get(key)

        derived = []
        for run_key, t0, t1, rec in merge_runs(res["edge"], lambda r: (r[0], r[1])):
            key, si, ax, v, sg = rec[:5]
            top = items[key][2]
            c = v - sg * PARAPET_W * 0.5
            q0, q1 = ([c, t0], [c, t1]) if ax == "x" else ([t0, c], [t1, c])
            f0, f1 = top(q0[0], q0[1]), top(q1[0], q1[1])
            bot, tp = [f0 - OVERLAP, f1 - OVERLAP], [f0 + PARAPET_H, f1 + PARAPET_H]
            b = {"p0": q0, "p1": q1, "w": PARAPET_W, "y0": min(bot), "y1": max(tp), "kind": "edge_parapet",
                 "src": [key[0], key[1]], "piece": owner_of(key, (q0[0] + q1[0]) * 0.5, (q0[1] + q1[1]) * 0.5)}
            if abs(f0 - f1) > 1e-6:
                b["bottom"], b["top"] = bot, tp
            derived.append(b)
        for run_key, t0, t1, rec in merge_runs(res["hole"], lambda r: (r[2], round(r[3], 4), r[4], round(r[7], 3))):
            key, si, ax, v, sg = rec[:5]
            y = rec[7]
            # the box stands wholly on the higher floor: from where that floor begins (it may start a little
            # off the piece's side)
            tm = (t0 + t1) * 0.5
            dd = 0.0
            while dd < SCAN_OUT:
                xo, zo = (v + sg * (dd + 0.005), tm) if ax == "x" else (tm, v + sg * (dd + 0.005))
                if any(abs(c_ - y) <= 0.01 for c_ in self.mass.walk_floors_at(xo, zo)):
                    break
                dd += 0.01
            c = v + sg * (dd + PARAPET_W * 0.5)
            q0, q1 = ([c, t0], [c, t1]) if ax == "x" else ([t0, c], [t1, c])
            derived.append({"p0": q0, "p1": q1, "w": PARAPET_W, "y0": y - OVERLAP, "y1": y + PARAPET_H,
                            "kind": "hole_parapet", "src": [key[0], key[1]],
                            "piece": owner_of(key, (q0[0] + q1[0]) * 0.5, (q0[1] + q1[1]) * 0.5)})
        out = list(model)
        for b in derived:
            for c in clip_out(b, index.nearby_boxes(b)):
                out.append(c)
        self.wall_items = items
        self.walls = res["wall"]
        self.scan_stats.update({"samples": res["samples"], "edge_samples": len(res["edge"]),
                                "hole_samples": len(res["hole"]), "wall_samples": len(res["wall"]),
                                "items": len(scan.items)})
        return out

# ---------------------------------------------------------------------------------------------
# the open-edge scan of the walk structure (model round 4 and later; decision 6 of 10 December)
# ---------------------------------------------------------------------------------------------
class BarrierIndex:
    """the barrier boxes on a plan grid, for 'does a box stand here' questions"""
    G = 20.0

    def __init__(self, boxes=()):
        self.grid = {}
        self.boxes = []
        for b in boxes:
            self.add(b)

    def add(self, b):
        (x0, z0), (x1, z1) = b["p0"], b["p1"]
        L = math.hypot(x1 - x0, z1 - z0)
        if L < 1e-9:
            return
        e = (b, x0, z0, (x1 - x0) / L, (z1 - z0) / L, L)
        self.boxes.append(e)
        r = b["w"] * 0.5 + 1.0
        for i in range(int(math.floor((min(x0, x1) - r) / self.G)), int(math.floor((max(x0, x1) + r) / self.G)) + 1):
            for j in range(int(math.floor((min(z0, z1) - r) / self.G)), int(math.floor((max(z0, z1) + r) / self.G)) + 1):
                self.grid.setdefault((i, j), []).append(e)

    def near(self, x, z):
        return self.grid.get((int(math.floor(x / self.G)), int(math.floor(z / self.G))), ())

    def covers(self, x, z, ylo, yhi, tol=0.02):
        """a box holds the plan point (within tol of its footprint) somewhere between ylo and yhi"""
        for b, x0, z0, ux, uz, L in self.near(x, z):
            t = (x - x0) * ux + (z - z0) * uz
            if t < -tol or t > L + tol:
                continue
            if abs(-(x - x0) * uz + (z - z0) * ux) > b["w"] * 0.5 + tol:
                continue
            k = min(1.0, max(0.0, t / L))
            bot = b.get("bottom", [b["y0"], b["y0"]])
            top = b.get("top", [b["y1"], b["y1"]])
            lo = bot[0] + (bot[1] - bot[0]) * k
            hi = top[0] + (top[1] - top[0]) * k
            if lo < yhi and hi > ylo:
                return True
        return False

    def nearby_boxes(self, b):
        """the boxes on the grid squares a box b touches (for clip_out)"""
        (x0, z0), (x1, z1) = b["p0"], b["p1"]
        seen, out = set(), []
        for i in range(int(math.floor(min(x0, x1) / self.G)) - 1, int(math.floor(max(x0, x1) / self.G)) + 2):
            for j in range(int(math.floor(min(z0, z1) / self.G)) - 1, int(math.floor(max(z0, z1) / self.G)) + 2):
                for e in self.grid.get((i, j), ()):
                    if id(e[0]) not in seen:
                        seen.add(id(e[0]))
                        out.append(e[0])
        return out


def rect_box(rc, y0, y1, kind, src, along=None):
    """a closed box over a plan rect, its centre line along the rect's longer side (or along "x" / "z")"""
    dx, dz = rc[1] - rc[0], rc[3] - rc[2]
    if along is None:
        along = "x" if dx >= dz else "z"
    if along == "x":
        zc = (rc[2] + rc[3]) * 0.5
        return {"p0": [rc[0], zc], "p1": [rc[1], zc], "w": dz, "y0": y0, "y1": y1, "kind": kind, "src": src}
    xc = (rc[0] + rc[1]) * 0.5
    return {"p0": [xc, rc[2]], "p1": [xc, rc[3]], "w": dx, "y0": y0, "y1": y1, "kind": kind, "src": src}


def walk_pieces(data, plan):
    """the stair pieces whose sides the edge scan walks: (key, rect, top(x, z)) for every band and well
    flight and landing and every court bridge; key = (table, index). (The public ledges' walks are added by
    Builder.ledge_walks.)"""
    out = []
    for table in ("band_pieces", "well_pieces", "court_bridges"):
        for i, pc in enumerate(data.get(table) or []):
            if not isinstance(pc, dict) or pc.get("kind") not in WALK_PIECE_KINDS or not is_rect(pc.get("rect")):
                continue
            if pc.get("on_rock"):
                continue
            out.append(((table, i), pc["rect"], (lambda x, z, pc=pc: Mass.piece_top(pc, x, z))))
    return out


class EdgeScan:
    """walks every side of every walk piece (stairs, wells, court bridges, public ledges) against the mass
    and the barrier boxes. At each sample on a side, with yi the piece's top just inside and the walk
    surfaces just outside:
      junction   an outside surface within JUNCTION of yi: the route goes on, nothing to build
      wall       the mass outside is solid at yi + WALL_PROBES (rock, a spine, a raised block)
      covered    a barrier box stands there between yi + WALL_PROBES
      open       otherwise: the piece needs a box on this side (an 'edge' sample)
    and, the other way round, a floor outside that is not itself a piece (a cell top, a floors[] rect) and
    is more than JUNCTION above yi faces a drop into the piece unless the inside is walled, covered or
    flush at that height: a 'hole' sample (a box on that floor, outside the piece)."""

    def __init__(self, data, plan, mass, extra=()):
        self.d, self.p, self.mass = data, plan, mass
        self.items = walk_pieces(data, plan) + list(extra)

    def run(self, index, keep_junctions=False):
        mass = self.mass
        lo_w, hi_w = WALL_PROBES
        edge, hole, walls, junc = [], {}, [], []
        n_samples = 0
        for key, rc, top in self.items:
            x0, x1, z0, z1 = rc
            # sides: (constant axis, value, outward sign, range along the other axis)
            sides = (("x", x0, -1.0, z0, z1), ("x", x1, 1.0, z0, z1), ("z", z0, -1.0, x0, x1), ("z", z1, 1.0, x0, x1))
            for si, (ax, v, sg, t0, t1) in enumerate(sides):
                L = t1 - t0
                if L < 1e-6:
                    continue
                n = max(1, int(math.ceil(L / SCAN_STEP - 1e-9)))
                h = L / n
                for k in range(n):
                    t = t0 + h * (k + 0.5)
                    n_samples += 1
                    if ax == "x":
                        xi, zi, xo, zo, xe, ze = v - sg * SCAN_OUT, t, v + sg * SCAN_OUT, t, v, t
                    else:
                        xi, zi, xo, zo, xe, ze = t, v - sg * SCAN_OUT, t, v + sg * SCAN_OUT, t, v
                    yi = top(xi, zi)
                    outs = mass.floors_at(xo, zo)
                    rec = (key, si, ax, v, sg, t - h * 0.5, t + h * 0.5)
                    if any(abs(c - yi) <= JUNCTION for c, _ in outs):
                        if keep_junctions and min(t - t0, t1 - t) > JUNCTION_END:
                            junc.append((xe, ze, yi, key, si))
                    elif mass.solid(xo, yi + lo_w, zo) and mass.solid(xo, yi + hi_w, zo):
                        walls.append(rec + (yi,))
                    elif not index.covers(xe, ze, yi + lo_w, yi + hi_w):
                        edge.append(rec + (yi,))
                    # the other way: a walk floor outside (not a stair piece, not a bare cell top), higher
                    # than this piece, facing a drop into it
                    hi = max((c for c in mass.walk_floors_at(xo, zo) if c > yi + JUNCTION), default=None)
                    if hi is None:
                        continue
                    ins = mass.floors_at(xi, zi)
                    if any(abs(c - hi) <= JUNCTION for c, _ in ins):
                        continue
                    if mass.solid(xi, hi - 0.1, zi):
                        continue        # no drop: the mass goes on under the floor's height
                    if mass.solid(xi, hi + lo_w, zi) and mass.solid(xi, hi + hi_w, zi):
                        continue
                    if index.covers(xe, ze, hi + lo_w, hi + hi_w) or index.covers(xo, zo, hi + lo_w, hi + hi_w):
                        continue        # a box on the edge, or on the higher floor just outside it
                    hk = (ax, round(v, 4), sg, round(hi, 3), round(t - h * 0.5, 4))
                    hole.setdefault(hk, (key, si, ax, v, sg, t - h * 0.5, t + h * 0.5, hi))
        return {"edge": edge, "hole": list(hole.values()), "wall": walls, "junction": junc, "samples": n_samples}


class FloorIndex:
    """game.walk_floors on a plan grid: on(x, y, z, tol) = a walk floor holds the plan point (within e) at a
    height within tol of y"""
    G = 20.0

    def __init__(self, floors, e=0.02):
        self.e = e
        self.grid = {}
        for f in floors:
            if "rect" in f:
                rc = f["rect"]
                ent = ("flat", rc, f["y"], None)
            else:
                (x0, y0, z0), (x1, y1, z1) = f["p0"], f["p1"]
                L = math.hypot(x1 - x0, z1 - z0)
                if L < 1e-9:
                    continue
                ux, uz = (x1 - x0) / L, (z1 - z0) / L
                hw = f["width"] * 0.5
                xs = [x0 + s * -uz * hw for s in (-1, 1)] + [x1 + s * -uz * hw for s in (-1, 1)]
                zs = [z0 + s * ux * hw for s in (-1, 1)] + [z1 + s * ux * hw for s in (-1, 1)]
                rc = [min(xs), max(xs), min(zs), max(zs)]
                ent = ("ramp", rc, (x0, y0, z0, ux, uz, L, y1, hw), None)
            for i in range(int(math.floor((rc[0] - e) / self.G)), int(math.floor((rc[1] + e) / self.G)) + 1):
                for j in range(int(math.floor((rc[2] - e) / self.G)), int(math.floor((rc[3] + e) / self.G)) + 1):
                    self.grid.setdefault((i, j), []).append(ent)

    def heights(self, x, z):
        out = []
        for kind, rc, v, _ in self.grid.get((int(math.floor(x / self.G)), int(math.floor(z / self.G))), ()):
            if not in_rect(rc, x, z, self.e):
                continue
            if kind == "flat":
                out.append(v)
                continue
            x0, y0, z0, ux, uz, L, y1, hw = v
            t = (x - x0) * ux + (z - z0) * uz
            if -self.e <= t <= L + self.e and abs(-(x - x0) * uz + (z - z0) * ux) <= hw + self.e:
                k = min(1.0, max(0.0, t / L))
                out.append(y0 + (y1 - y0) * k)
        return out

    def on(self, x, y, z, tol):
        return any(abs(h - y) <= tol for h in self.heights(x, z))


def merge_runs(recs, key_of):
    """group side samples (.., t_lo, t_hi, ..) by key_of(rec) and merge touching intervals: [(key, t0, t1,
    first rec)]"""
    groups = {}
    for r in recs:
        groups.setdefault(key_of(r), []).append(r)
    out = []
    for k, lst in groups.items():
        lst.sort(key=lambda r: r[5])
        cur = None
        for r in lst:
            if cur is not None and r[5] <= cur[2] + 1e-6:
                cur[2] = max(cur[2], r[6])
                continue
            if cur is not None:
                out.append(tuple(cur))
            cur = [k, r[5], r[6], r]
        if cur is not None:
            out.append(tuple(cur))
    return out


def box_frame(b):
    """(axis, offset, lo, hi, half width, ylo, yhi) of a level axis-aligned box; axis 0 = along x, 1 = along z;
    None for a slanted box"""
    (x0, z0), (x1, z1) = b["p0"], b["p1"]
    ylo = min(b.get("bottom", [b["y0"]] * 2))
    yhi = max(b.get("top", [b["y1"]] * 2))
    if abs(z0 - z1) < 1e-6:
        return 0, z0, min(x0, x1), max(x0, x1), b["w"] * 0.5, ylo, yhi
    if abs(x0 - x1) < 1e-6:
        return 1, x0, min(z0, z1), max(z0, z1), b["w"] * 0.5, ylo, yhi
    return None


def clip_out(b, others):
    """box b without the parts of its length that overlap any of the other boxes in plan (a parallel box whose
    width overlaps b's, or a crossing box whose rect b's centre line runs through) where their heights overlap:
    0, 1 or more boxes"""
    fb = box_frame(b)
    if fb is None:
        return [b]
    ax, off, lo, hi, hw, ylo, yhi = fb
    spans = [(lo, hi)]
    for o in others:
        fo = box_frame(o)
        if fo is None or min(yhi, fo[6]) - max(ylo, fo[5]) <= 0.0:
            continue
        oax, ooff, olo, ohi, ohw = fo[:5]
        if oax == ax:
            if abs(off - ooff) >= ohw + hw - 0.01:
                continue
            c0, c1 = olo, ohi
        else:
            if not (olo < off < ohi):
                continue
            c0, c1 = ooff - ohw, ooff + ohw
        nxt = []
        for s0, s1 in spans:
            if c1 <= s0 or c0 >= s1:
                nxt.append((s0, s1))
                continue
            if c0 > s0:
                nxt.append((s0, c0))
            if c1 < s1:
                nxt.append((c1, s1))
        spans = nxt
    if spans == [(lo, hi)]:
        return [b]
    out = []
    for s0, s1 in spans:
        if s1 - s0 < EDGE_GAP_MIN:
            continue
        c = dict(b)
        c["p0"], c["p1"] = ([s0, off], [s1, off]) if ax == 0 else ([off, s0], [off, s1])
        out.append(c)
    return out


# ---------------------------------------------------------------------------------------------
# the whole "game" table
# ---------------------------------------------------------------------------------------------
def cell_quads(cells):
    return sum(1 + sum(1 for s in "nsew" if s not in c.get("skip", "")) for c in cells)


def stair_verts(data, owns):
    """the detail vertex estimate of the walk structure a piece owns (UNVERIFIED rates, see the constants):
    risers of band and well flights, landings and court bridges, lap-5 pavilions and kiosks"""
    v = 0
    for t in ("band_pieces", "well_pieces", "court_bridges"):
        rows = data.get(t) or []
        for i in owns.get(t, []):
            pc = rows[i]
            if pc.get("kind") == "flight":
                v += STAIR_VERTS_PER_RISER * int(pc.get("risers") or 0)
            elif pc.get("kind") == "landing":
                v += STAIR_VERTS_PER_LANDING
    if "lap5" in data:
        shops = data.get("shops") or []
        v += PAVILION_VERTS * sum(1 for i in owns.get("shops", []) if shops[i].get("lap") == PRIVATE_LAP)
    return v


def make_counts(data, game):
    cells = data.get("cells", [])
    q = cell_quads(cells)
    bars = game["barriers"]
    kinds = {}
    for b in bars:
        kinds[b["kind"]] = kinds.get(b["kind"], 0) + 1
    per_kind = {}
    for pc in game["pieces"]:
        per_kind[pc["kind"]] = per_kind.get(pc["kind"], 0) + 1
    strips = data.get("strips", [])
    priv = game["private_ledges"]
    ledges = data.get("ledges", [])
    pf = {}
    for i in priv:
        f = ledges[i]["face"]
        pf.setdefault(f, [0, 0.0])
        pf[f][0] += 1
        pf[f][1] += ledges[i].get("length", 0.0)
    n_off = sum(1 for b in bars if b.get("when") != "railway")
    n_on = sum(1 for b in bars if b.get("when") != "no_railway")
    c = rnd({
        "cell_quads": q,
        "shell_verts": {"cells": q * VERTS_PER_QUAD, "exposed": len(data.get("exposed", [])) * VERTS_PER_QUAD,
                        "soffits": len(game["soffits"]) * VERTS_PER_QUAD,
                        "barriers": n_off * QUADS_PER_BOX * VERTS_PER_QUAD,
                        "barriers_railway": n_on * QUADS_PER_BOX * VERTS_PER_QUAD,
                        "note": "cells, exposed walls, soffits and barriers only (barriers: without the railway; "
                                "barriers_railway: with it); plinth, corner blocks, halls, crown, towers and bridges "
                                "are counted by the shell's own log"},
        "barrier_boxes": len(bars), "barriers_by_kind": kinds,
        "soffits": len(game["soffits"]),
        "soffit_m2": sum((s["rect"][1] - s["rect"][0]) * (s["rect"][3] - s["rect"][2]) for s in game["soffits"]),
        "strip_km": sum(s.get("length", 0.0) for s in strips) / 1000.0,
        "strip_level_km": sum(s.get("level_length", 0.0) for s in strips) / 1000.0,
        "pieces_by_kind": per_kind, "pieces": len(game["pieces"]), "light_units": len(game["light_units"]),
        "private_ledges": len(priv), "private_ledges_by_face": {f: v[0] for f, v in sorted(pf.items())},
        "private_ledge_km_by_face": {f: v[1] / 1000.0 for f, v in sorted(pf.items())},
        "est_detail_verts": sum(pc["est_verts"] for pc in game["pieces"]),
        "walk_floors": len(game.get("walk_floors", [])), "walk_edges": len(game.get("walk_edges", [])),
        "camera_shells": len(game.get("camera_shells", [])),
    })
    if game.get("walk_links") is not None:
        c["walk_links"] = len(game["walk_links"])
    if data.get("band_pieces") is not None or data.get("well_pieces") is not None:
        # model round 4: the walk structure the shell builds (DESIGN 2.2 item 11; decision 5)
        c["stair_pieces"] = {t: sum(1 for pc in data.get(t) or [] if isinstance(pc, dict))
                             for t in ("band_pieces", "well_pieces", "court_bridges", "lintels")}
        c["stair_flights"] = sum(1 for t in ("band_pieces", "well_pieces") for pc in data.get(t) or []
                                 if isinstance(pc, dict) and pc.get("kind") == "flight")
        c["stair_risers"] = sum(int(pc.get("risers") or 0) for t in ("band_pieces", "well_pieces")
                                for pc in data.get(t) or [] if isinstance(pc, dict) and pc.get("kind") == "flight")
    return c


def compute(data, notes):
    """the game tables for one parsed plan file"""
    t0 = time.time()
    for k in REQUIRED:
        if k not in data:
            raise SystemExit("the plan file has no %r: cannot derive the game tables" % k)
    for k in data:
        if k not in KNOWN:
            notes.append("new table %r: not read by plan_game (add it when its owner is known)" % k)
    for k in sorted(KNOWN - set(data) - {"game"} - LATER_TABLES):
        notes.append("table %r missing: whatever it feeds is skipped" % k)
    bd = Builder(data, notes)
    bd.make_pieces()
    bd.assign()
    bd.finish_pieces()
    private, why = bd.private_ledges()
    priv = set(private)
    ledges = data.get("ledges", [])
    pieces = []
    for pid, pc in bd.pieces.items():
        public_m = sum(l for li, l in pc["_ledge_segs"] if li not in priv)
        if pc["kind"] in ("lap", "foot"):
            est = STREET_VERTS_PER_M * pc["_level"] + LEDGE_VERTS_PER_M * public_m
        elif pc["kind"] == "hall":
            est = HALL_VERTS + LEDGE_VERTS_PER_M * public_m
        else:
            est = OTHER_VERTS
        est += stair_verts(data, pc["owns"])
        rail = pc["railway"] or (bool(pc["owns"]) and all(bd.is_railway(t, i) for t, idx in pc["owns"].items()
                                                          for i in idx))
        pieces.append(rnd({"id": pid, "kind": pc["kind"], "face": pc["face"], "lap": pc["lap"], "run": pc["run"],
                           "strip": pc.get("strip"), "m": pc["m"], "a": pc["a"],
                           "a_clip": None if pc["_clip"] is None else
                           [None if abs(v) == INF else v for v in pc["_clip"]],
                           "level_m": pc["_level"] if pc["kind"] in ("lap", "foot") else None,
                           "aabb": pc["_box"].flat(), "owns": {k: sorted(v) for k, v in pc["owns"].items()},
                           "est_verts": int(round(est)), "railway": rail}))
    units, unl = bd.light_units()
    bars = bd.barriers(private)
    walk_floors, walk_edges, walk_links = bd.walk_lists(private, [rnd(b) for b in bars])
    if bd.scan_stats:
        notes.append("edge scan: %(items)d walk pieces, %(samples)d side samples: %(edge_samples)d open edge samples "
                     "and %(hole_samples)d open floor samples got boxes, %(wall_samples)d walled by rock or a spine"
                     % {k: bd.scan_stats.get(k, 0) for k in ("items", "samples", "edge_samples", "hole_samples",
                                                             "wall_samples")}
                     + (("; %d street edge samples left open (a route lands or no street floor)"
                         % bd.scan_stats["street_edge_open"]) if bd.scan_stats.get("street_edge_open") else ""))
    if bd.cut_ledges:
        notes.append("%d ledges run into a corner flight block's notch (their rects are not cut where the cells are; a model fix): their planters and parapets stop at the block" % len(bd.cut_ledges))
    game = {
        "about": {"format": GAME_FORMAT, "made_by": "gardens/tools/plan_game.py",
                  "for_export": (data.get("about") or {}).get("export_time"),
                  "model_sha256": (data.get("about") or {}).get("model_sha256"),
                  "made": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
                  "coords": "model coordinates: metres, x east, z south, y height, origin at the plinth centre; "
                            "plan rect [x0, x1, z0, z1]; aabb [x0, y0, z0, x1, y1, z1]",
                  "notes": list(notes)},
        "pieces": pieces,
        "light_units": units,
        "soffits": bd.soffits(),
        "barriers": bars,
        "private_ledges": private,
        "private_why": why,
        "unplaced": {k: sorted(v) for k, v in bd.unplaced.items()},
        "light_unplaced": {k: sorted(v) for k, v in unl.items()},
        "walk_floors": walk_floors, "walk_edges": walk_edges, "camera_shells": [],
    }
    if walk_links:
        game["walk_links"] = walk_links
    game["counts"] = make_counts(data, game)
    game["about"]["seconds"] = round(time.time() - t0, 2)
    return game, bd


# ---------------------------------------------------------------------------------------------
# verify
# ---------------------------------------------------------------------------------------------
def verify_game(data, game, preset, out=print):
    """one line per check; returns True if every check passes"""
    notes = []
    plan = Plan(data, notes)
    mass = Mass(data, plan)
    rng = random.Random(SEED)
    fails = []

    def line(name, ok, text):
        out("   %-15s %s  %s" % (name, "OK  " if ok else "FAIL", text))
        if not ok:
            fails.append(name)
    for n in game.get("about", {}).get("notes", []):
        out("   note: %s" % n)
    fmt = game.get("about", {}).get("format")
    line("format", fmt == GAME_FORMAT, "game.about.format %s, this tool and the game read format %d" % (fmt, GAME_FORMAT))
    if game.get("about", {}).get("for_export") != (data.get("about") or {}).get("export_time"):
        line("stale", False, "game was made for export %s, the file is export %s: run plan_game again"
             % (game.get("about", {}).get("for_export"), (data.get("about") or {}).get("export_time")))
    pieces = game.get("pieces", [])
    by_id = {pc["id"]: pc for pc in pieces}

    # ownership: point items in exactly one piece; linear items cut into runs that tile their a range
    linear = {"strips", "ledges", "floors"}
    owners = {}
    for pc in pieces:
        for table, idx in pc.get("owns", {}).items():
            for i in idx:
                owners.setdefault((table, i), []).append(pc["id"])
    n_items = n_bad = n_lin = 0
    bad = []
    unplaced = game.get("unplaced", {})
    for table in PIECE_TABLES:
        v = data.get(table)
        if v is None:
            continue
        items = v if isinstance(v, list) else [v]
        for i in range(len(items)):
            if not isinstance(items[i], dict):
                continue
            n_items += 1
            ow = owners.get((table, i), [])
            if not ow:
                n_bad += 1
                bad.append("%s[%d] none" % (table, i))
            elif len(ow) > 1 and not is_linear(plan, table, items[i]):
                n_bad += 1
                bad.append("%s[%d] in %s" % (table, i, ow))
            elif len(ow) > 1:
                n_lin += 1
                # the runs that share it must be neighbours of one group with touching a ranges
                runs = sorted((by_id[o]["a"][0], by_id[o]["a"][1], o) for o in ow)
                kinds = {by_id[o]["kind"] for o in ow}
                if not kinds <= {"lap", "foot"}:
                    n_bad += 1
                    bad.append("%s[%d] split over %s" % (table, i, sorted(kinds)))
    line("ownership", n_bad == 0, "%d items in %d tables: %d in no piece or in two, %d linear items cut at run "
         "edges%s" % (n_items, sum(1 for t in PIECE_TABLES if t in data), n_bad, n_lin,
                      "" if not bad else "; first: " + ", ".join(bad[:4])))
    # the linear cuts tile: the runs of one group partition the a axis (open ends), so the pieces of a
    # strip or a face's lap must touch end to end
    gaps = []
    groups = {}
    for pc in pieces:
        if pc["kind"] in ("lap", "foot"):
            groups.setdefault((pc["face"], pc["lap"], pc.get("strip")), []).append(pc)
    for g, lst in groups.items():
        lst.sort(key=lambda q: q["run"])
        for q0, q1 in zip(lst, lst[1:]):
            if abs(q0["a"][1] - q1["a"][0]) > 1e-3:
                gaps.append("%s|%s" % (q0["id"], q1["id"]))
    line("runs tile", not gaps, "%d run groups; runs meet end to end (run 0 and the last run are open-ended)%s"
         % (len(groups), "" if not gaps else "; gaps " + ", ".join(gaps[:4])))
    # light units
    lo = {}
    for u in game.get("light_units", []):
        for table, idx in u.get("owns", {}).items():
            for i in idx:
                lo.setdefault((table, i), []).append(u["id"])
    n_l = l_bad = 0
    for table in LIGHT_TABLES:
        v = data.get(table)
        if v is None:
            continue
        for i in range(len(v) if isinstance(v, list) else 1):
            n_l += 1
            if len(lo.get((table, i), [])) != 1:
                l_bad += 1
    line("light units", l_bad == 0, "%d light items in %d units: %d not in exactly one unit"
         % (n_l, len(game.get("light_units", [])), l_bad))

    # pieces: run lengths and AABBs
    run_ok = run_bad = run_short = 0
    bad_runs = []
    for pc in pieces:
        if pc["kind"] not in ("lap", "foot"):
            continue
        L = pc.get("level_m") or 0.0
        group = groups[(pc["face"], pc["lap"], pc.get("strip"))]
        total = sum(q.get("level_m") or 0.0 for q in group)
        allowed = any(RUN_MIN <= total / n <= RUN_MAX for n in range(1, int(total // RUN_MIN) + 2)) \
            if total >= RUN_MIN else False
        if RUN_MIN - 0.01 <= L <= RUN_MAX + 0.01:
            run_ok += 1
        elif allowed:
            run_bad += 1
            bad_runs.append("%s %.1f m" % (pc["id"], L))
        else:
            run_short += 1
    aabb_bad = []
    tmp_notes = []
    bd = Builder(data, tmp_notes)
    for pc in pieces:
        bd._new(pc["id"], pc["kind"])["owns"] = pc["owns"]
    for pc in pieces:
        box = Box()
        if pc.get("aabb"):
            box.add(*pc["aabb"][:3])
            box.add(*pc["aabb"][3:])
        ip = bd.pieces[pc["id"]]
        clip = pc.get("a_clip") or [None, None]
        lo_a = -INF if clip[0] is None else clip[0]
        hi_a = INF if clip[1] is None else clip[1]
        for table, idx in pc["owns"].items():
            # linear items are measured only inside this run's clip range
            for i in idx:
                it = data[table][i] if isinstance(data[table], list) else data[table]
                if pc["kind"] in ("lap", "foot") and is_linear(plan, table, it):
                    ip.setdefault("_segs", {}).setdefault(table, {})[i] = (pc["face"], lo_a, hi_a)
            for i in idx:
                b = bd.owned_box(ip, table, i)
                if b is not None and not b.empty() and not box.holds(b):
                    aabb_bad.append("%s %s[%d]" % (pc["id"], table, i))
    # a piece is railway exactly when it is the halt or every item it owns is a railway item
    rail_bad = []
    for pc in pieces:
        owns = pc.get("owns", {})
        want = pc["kind"] == "halt" or (bool(owns) and all(bd.is_railway(t, i) for t, idx in owns.items() for i in idx))
        if bool(pc.get("railway", False)) != want:
            rail_bad.append("%s railway %s" % (pc["id"], pc.get("railway")))
    line("pieces", run_bad == 0 and not aabb_bad and not rail_bad,
         "%d pieces; street runs %d within %.0f-%.0f m, %d outside where the strip allows it, %d on streets too "
         "short or odd for it; AABBs miss %d owned items; railway flags wrong %d%s"
         % (len(pieces), run_ok, RUN_MIN, RUN_MAX, run_bad, run_short, len(aabb_bad), len(rail_bad),
            "" if not (bad_runs or aabb_bad or rail_bad) else "; first: " + ", ".join((bad_runs + aabb_bad + rail_bad)[:4])))

    # soffits: each over empty space and under a cell; every open cell bottom is a soffit
    sof = game.get("soffits", [])
    over_bad = under_bad = 0
    probes = 0
    for s in sof:
        rc = s["rect"]
        e = min(0.02, (rc[1] - rc[0]) * 0.25, (rc[3] - rc[2]) * 0.25)
        pts = [((rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5)] + \
              [(rng.uniform(rc[0] + e, rc[1] - e), rng.uniform(rc[2] + e, rc[3] - e)) for _ in range(2)]
        for x, z in pts:
            probes += 1
            if mass.solid(x, s["y"] - 0.05, z):
                over_bad += 1
            if not mass.in_cells(x, s["y"] + 0.05, z):
                under_bad += 1
    by_y = {}
    for s in sof:
        by_y.setdefault(round(s["y"], 3), []).append(s["rect"])
    missing = 0
    cprobes = 0
    for c in data.get("cells", []):
        B = c["bottom"]
        e = min(0.02, (B[1] - B[0]) * 0.25, (B[3] - B[2]) * 0.25)
        pts = [((B[0] + B[1]) * 0.5, (B[2] + B[3]) * 0.5)] + \
              [(rng.uniform(B[0] + e, B[1] - e), rng.uniform(B[2] + e, B[3] - e)) for _ in range(4)]
        for x, z in pts:
            cprobes += 1
            if not mass.solid(x, c["y0"] - 0.05, z, corners=True):
                if not any(in_rect(r, x, z, 1e-4) for r in by_y.get(round(c["y0"], 3), [])):
                    missing += 1
    line("soffits", over_bad == 0 and under_bad == 0 and missing == 0,
         "%d soffits; %d probes: %d over solid, %d not under a cell; %d probes on cell bottoms: %d open bottoms "
         "with no soffit" % (len(sof), probes, over_bad, under_bad, cprobes, missing))

    # barriers: closed, standing on a walk at its edge, not inside the mass, as high as their kind, no two
    # parallel boxes overlapping (a duplicate solid)
    bars = game.get("barriers", [])
    not_closed = off_walk = no_edge = inside = floating = bad_h = bad_tag = 0
    first = []
    kinds = {}
    decks = [(b["rect"], b["y"]) for b in data.get("bridges", []) if isinstance(b, dict) and is_rect(b.get("rect"))
             and isinstance(b.get("y"), (int, float))]

    def walk_y(x, z, near):
        # the walkable surface, every bridge deck included (the exported surface knows only the hall bridges)
        for rc, y in decks:
            if in_rect(rc, x, z) and abs(y - near) <= Y_TOL:
                return y
        y = mass.surface(x, z)
        if mass.pieces and (y is None or abs(y - near) > Y_TOL):
            # model round 4: stair halls stack, so the walk near a barrier's foot is the surface closest to
            # it (a flight, a landing, a cell top, a gallery), not only the topmost
            cand = [c for c, _ in mass.floors_at(x, z)]
            best = min(cand, key=lambda c: abs(c - near), default=None)
            if best is not None and abs(best - near) <= Y_TOL:
                return best
        return y
    sps = data.get("street_planters", [])

    def on_own_piece(b, xa, za, xb, zb):
        src = b.get("src") or [None, None]
        rows = data.get(src[0]) if isinstance(src[0], str) else None
        if not isinstance(rows, list) or not isinstance(src[1], int) or not 0 <= src[1] < len(rows):
            return False
        rc = rows[src[1]].get("rect") if isinstance(rows[src[1]], dict) else None
        return is_rect(rc) and (in_rect(rc, xa, za) or in_rect(rc, xb, zb))
    for bi, b in enumerate(bars):
        bot = b.get("bottom", [b["y0"], b["y0"]])
        top = b.get("top", [b["y1"], b["y1"]])
        hk = [t - u for t, u in zip(top, bot)]
        k = b["kind"]
        src = b.get("src") or [None, None]
        if k == "parapet" or k in DERIVED_PARAPETS:
            want = [PARAPET_H + OVERLAP] * 2
        elif k in MODEL_PARAPETS:
            hh = model_parapet_height(data, b)
            want = None if hh is None else [hh + OVERLAP] * 2
        elif k == "ledge_planter":
            want = [plan.planter_raise + OVERLAP] * 2
        elif k == "flight_wall":
            want = [plan.wall_h + OVERLAP] * 2
        elif k == "street_planter" and src[0] == "street_planters" and 0 <= src[1] < len(sps):
            sp = sps[src[1]]
            want = [sp["y"][1] - sp["y"][0] + OVERLAP] * 2
        else:
            want = None
        if want is None or any(abs(h - w_) > 0.01 for h, w_ in zip(hk, want)):
            bad_h += 1
            first.append("height %d (%s %.2f m)" % (bi, k, max(hk)))
        if b.get("when") not in (None, "railway", "no_railway") or b.get("until") not in (None, "band"):
            bad_tag += 1
            first.append("tag %d" % bi)
    frames = [(i, box_frame(b)) for i, b in enumerate(bars)]
    grid = {}
    for i, fb in frames:
        if fb is None:
            continue
        ax, off = fb[0], fb[1]
        for g in range(int(math.floor(fb[2] / 20.0)), int(math.floor(fb[3] / 20.0)) + 1):
            grid.setdefault((ax, int(math.floor(off / 20.0)), g), []).append(i)
    dups = set()
    for key, lst in grid.items():
        near = list(lst)
        for dk in (-1, 1):
            near += grid.get((key[0], key[1] + dk, key[2]), [])
        for i in lst:
            fi = frames[i][1]
            for j in near:
                if j <= i or (i, j) in dups:
                    continue
                fj = frames[j][1]
                if abs(fi[1] - fj[1]) >= fi[4] + fj[4] - 0.01:
                    continue
                if min(fi[3], fj[3]) - max(fi[2], fj[2]) <= DUP_TOL or min(fi[6], fj[6]) - max(fi[5], fj[5]) <= DUP_TOL:
                    continue
                wi, wj = bars[i].get("when"), bars[j].get("when")
                if wi and wj and wi != wj:
                    continue              # never both standing
                dups.add((i, j))
    for i, j in sorted(dups)[:4]:
        first.append("duplicate %d %d (%s, %s)" % (i, j, bars[i]["kind"], bars[j]["kind"]))
    for bi, b in enumerate(bars):
        kinds[b["kind"]] = kinds.get(b["kind"], 0) + 1
        p0, p1 = b["p0"], b["p1"]
        dx, dz = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dz)
        bot = b.get("bottom", [b["y0"], b["y0"]])
        top = b.get("top", [b["y1"], b["y1"]])
        if not (b["w"] > 0 and L > 1e-6 and top[0] > bot[0] and top[1] > bot[1]
                and b["y0"] <= min(bot) + 1e-6 and max(top) <= b["y1"] + 1e-6):
            not_closed += 1
            first.append("open %d" % bi)
            continue
        ux, uz = dx / L, dz / L
        nx, nz = -uz, ux
        off = b["w"] * 0.5 + SIDE_PROBE
        walk_hit = edge_hit = True
        for t in (0.25, 0.5, 0.75):
            x, z = p0[0] + dx * t, p0[1] + dz * t
            base = bot[0] + (bot[1] - bot[0]) * t + OVERLAP
            yl = walk_y(x + nx * off, z + nz * off, base)
            yr = walk_y(x - nx * off, z - nz * off, base)
            on_l = yl is not None and abs(yl - base) <= Y_TOL
            on_r = yr is not None and abs(yr - base) <= Y_TOL
            if not (on_l or on_r) and b["kind"] == "edge_parapet" and on_own_piece(b, x + nx * off, z + nz * off,
                                                                                x - nx * off, z - nz * off):
                on_l = True             # a box on a flight stands on the stair line, which slopes under it
            if not (on_l or on_r) and b["kind"] == "trench_parapet":
                on_l = True             # the model's own rim parapet: checked for solid ground only
            if not (on_l or on_r):
                walk_hit = False
            other = yr if on_l else yl
            if "parapet" not in b["kind"] and other is not None and abs(other - base) < DROP and on_l and on_r:
                edge_hit = False
            # supported: solid ground just under the base along the centre line and both long edges
            e = max(0.0, b["w"] * 0.5 - min(0.05, b["w"] * 0.25))
            if b["kind"] in MODEL_PARAPETS and (on_l or on_r or mass.in_pieces(x, base - 0.1, z)):
                pass                    # the model's own rail: it stands on its spine or at its walk's edge
            elif not all(mass.solid(x + nx * k_, base - 0.1, z + nz * k_) for k_ in (-e, 0.0, e)):
                floating += 1
                first.append("floating %d (%s)" % (bi, b["kind"]))
                break
            ymid = base + (top[0] + (top[1] - top[0]) * t - base) * 0.5
            if b["kind"] in MODEL_PARAPETS and mass.in_pieces(x, ymid, z) and not mass.in_cells(x, ymid, z):
                pass                    # the model's rail over its own spine (both are the model's pieces)
            elif mass.solid(x, ymid, z, corners=False):
                inside += 1
                first.append("inside %d" % bi)
                break
        if not walk_hit:
            off_walk += 1
            first.append("off walk %d (%s)" % (bi, b["kind"]))
        elif not edge_hit:
            no_edge += 1
            first.append("no edge %d (%s)" % (bi, b["kind"]))
    tags = "; %d stand only with the railway, %d only without it, %d close a band's head until its flights exist" % (
        sum(1 for b in bars if b.get("when") == "railway"), sum(1 for b in bars if b.get("when") == "no_railway"),
        sum(1 for b in bars if b.get("until") == "band"))
    if os.environ.get("PLAN_GAME_DEBUG"):
        with open(os.environ["PLAN_GAME_DEBUG"], "w", encoding="utf-8") as fh:
            json.dump(first, fh)
    line("barriers", not (not_closed or off_walk or no_edge or inside or floating or bad_h or bad_tag or dups),
         "%d boxes (%s)%s; not closed %d, not standing on a walk %d, not at a walk's edge %d, not on solid ground %d, "
         "inside the mass %d, wrong height for its kind %d, unknown tags %d, parallel boxes overlapping (duplicates) "
         "%d%s"
         % (len(bars), ", ".join("%s %d" % kv for kv in sorted(kinds.items())), tags, not_closed, off_walk, no_edge,
            floating, inside, bad_h, bad_tag, len(dups), "" if not first else "; first: " + ", ".join(first[:4])))

    # floors: every floors[] rect covered once by nav's rule (gardens/regions/nav.gd _floor_item): a floor
    # several pieces own goes, rect by rect, to the owners on the face the rect's centre looks out of, or to
    # every owner when none has that face; each owner clips it to its a range; one owner takes it whole
    fl_list = data.get("floors", [])
    fowners = {}
    for pc in pieces:
        for i in pc.get("owns", {}).get("floors", []):
            fowners.setdefault(i, []).append(pc)
    n_rects = bad_rects = 0
    worst = []
    for i, fl in enumerate(fl_list):
        own = fowners.get(i, [])
        for rc in fl.get("rects", []) if isinstance(fl, dict) else []:
            if not is_rect(rc):
                continue
            n_rects += 1
            area = (rc[1] - rc[0]) * (rc[3] - rc[2])
            got = 0.0
            if len(own) == 1 or (own and all(o.get("face") is None for o in own)):
                got = area if len(own) >= 1 else 0.0
            elif own:
                rf = plan.face_of((rc[0] + rc[1]) * 0.5, (rc[2] + rc[3]) * 0.5)
                ofaces = {o.get("face") for o in own if o.get("face") is not None}
                for o in own:
                    f = o.get("face")
                    if f is None or (rf != f and rf in ofaces):
                        continue
                    ac = o.get("a_clip") or [None, None]
                    lo_a = -INF if ac[0] is None else ac[0]
                    hi_a = INF if ac[1] is None else ac[1]
                    part = plan.clip_rect(f, rc, lo_a, hi_a)
                    if part and part[1] - part[0] >= SLIVER and part[3] - part[2] >= SLIVER:
                        got += (part[1] - part[0]) * (part[3] - part[2])
            if abs(got - area) > FLOOR_TOL_M2:
                bad_rects += 1
                worst.append("%s %s: %.1f of %.1f m2" % (fl.get("id"), rc, got, area))
    line("floors", bad_rects == 0, "%d floors[] rects in %d floors; %d not covered exactly once by nav's rule "
         "(over %.0f m2 off)%s" % (n_rects, len(fl_list), bad_rects, FLOOR_TOL_M2,
                                   "" if not worst else "; first: " + "; ".join(worst[:3])))

    # private ledges: the rule recomputed from the tables, and the counts per face
    bd2 = Builder(data, [])
    priv, _ = bd2.private_ledges()
    stored = game.get("private_ledges", [])
    ledges = data.get("ledges", [])
    per = {}
    why = game.get("private_why", {})
    if not plan.model_public:
        for i in stored:
            f = ledges[i]["face"]
            per.setdefault(f, {"n": 0, "unreached": 0, "lap 5": 0, "cornice": 0, "km": 0.0})
            per[f]["n"] += 1
            per[f]["km"] += ledges[i].get("length", 0.0) / 1000.0
            for r in why.get(str(i), []):
                per[f][r.split(" ")[0] if r.startswith("cornice") else r] += 1
        txt = "; ".join("%s %d (unreached %d, lap 5 %d, cornice %d; %.2f km)"
                        % (f, v["n"], v["unreached"], v["lap 5"], v["cornice"], v["km"]) for f, v in sorted(per.items()))
        line("private ledges", sorted(priv) == sorted(stored),
             "%d of %d ledges private: %s" % (len(stored), len(ledges), txt))
    else:
        # model round 4: the model's own flags; they must agree with its public_runs and cut_off_runs lists
        for i in stored:
            f = ledges[i]["face"]
            per.setdefault(f, [0, 0.0])
            per[f][0] += 1
            per[f][1] += ledges[i].get("length", 0.0) / 1000.0
        pub_ids = set(data.get("public_runs") or [])
        cut_ids = set(data.get("cut_off_runs") or [])
        st = set(stored)
        flag_bad = [L.get("id") for i, L in enumerate(ledges)
                    if "public_runs" in data and ((L.get("id") in pub_ids) != (i not in st))]
        cut_bad = [L.get("id") for i, L in enumerate(ledges) if L.get("id") in cut_ids and i not in st]
        txt = "; ".join("%s %d (%.2f km)" % (f, v[0], v[1]) for f, v in sorted(per.items()))
        line("private ledges", sorted(priv) == sorted(stored) and not flag_bad and not cut_bad,
             "%d of %d ledges private by the model's flag (ledges[].public): %s; disagreeing with public_runs %d, "
             "cut-off runs not private %d%s" % (len(stored), len(ledges), txt, len(flag_bad), len(cut_bad),
                                               "" if not (flag_bad or cut_bad) else
                                               "; first: " + ", ".join(map(str, (flag_bad + cut_bad)[:4]))))

    if plan.has_pieces or bd.explicit_rail:
        walk_structure_checks(data, game, plan, mass, bd, line)

    # counts: the stored counts against a fresh count
    fresh = make_counts(data, game)
    c = game.get("counts", {})
    diff = [k for k in fresh if k not in ("est_detail_verts",) and c.get(k) != fresh[k]]
    sv = fresh["shell_verts"]
    line("counts", not diff,
         "cell quads %d (%d vertices), exposed walls %d (%d vertices), soffits %d (%d vertices), barrier boxes %d "
         "(%d vertices); strips %.2f km (level %.2f km); pieces %s; light units %d; detail estimate %d vertices%s"
         % (fresh["cell_quads"], sv["cells"], len(data.get("exposed", [])), sv["exposed"], fresh["soffits"],
            sv["soffits"], fresh["barrier_boxes"], sv["barriers"], fresh["strip_km"], fresh["strip_level_km"],
            ", ".join("%s %d" % kv for kv in sorted(fresh["pieces_by_kind"].items())), fresh["light_units"],
            c.get("est_detail_verts", 0), "" if not diff else "; differ: %s" % diff))
    walk_m3_check(data, game, plan, line, out)
    if fails:
        out("plan_game (%s): FAILED: %s" % (preset, ", ".join(fails)))
    else:
        out("plan_game (%s): ALL OK" % preset)
    return not fails


def walk_structure_checks(data, game, plan, mass, bd, line):
    """the lines of model round 4 and 5 (each can fail; --mutate proves it): railway, stair owners, stair
    heads, stair edges, walk (M3)"""
    pieces = game.get("pieces", [])
    bars = game.get("barriers", [])
    # railway: the model's explicit list decides; a railway piece owns only railway items and no other
    # piece owns one
    if bd.explicit_rail:
        bad = []
        n_rail_items = 0
        for pc in pieces:
            for t, idx in pc.get("owns", {}).items():
                for i in idx:
                    r = bd.is_railway(t, i)
                    n_rail_items += 1 if r else 0
                    if bool(pc.get("railway")) != r and not (pc.get("railway") and pc["kind"] == "halt" and r):
                        bad.append("%s owns %s[%d] (railway item %s, piece railway %s)" % (pc["id"], t, i, r,
                                                                                         pc.get("railway")))
        not_rail = []
        for bi, br in enumerate(data.get("bridges") or []):
            if isinstance(br, dict) and br.get("railway") is False:
                own = [pc for pc in pieces if bi in pc.get("owns", {}).get("bridges", [])]
                not_rail += [pc["id"] for pc in own]
                bad += ["%s is a railway piece but bridge %s is not railway" % (pc["id"], br.get("id"))
                        for pc in own if pc.get("railway")]
                bad += ["box %d of bridge %s stands only %s" % (k, br.get("id"), b["when"]) for k, b in enumerate(bars)
                        if b.get("src") == ["bridges", bi] and b.get("when")]
        rp = sorted(pc["id"] for pc in pieces if pc.get("railway"))
        line("railway", not bad, "the model's list gives %s; %d owned railway items, all in railway pieces %s; "
             "bridges the model marks not railway (in both states): %s; wrong %d%s"
             % (", ".join("%s%s" % (t, "" if i is None else "[%s]" % i) for t, i in sorted(
                 bd.railway_items, key=lambda e: (e[0], str(e[1])))), n_rail_items, rp, sorted(set(not_rail)),
                len(bad), "" if not bad else "; first: " + "; ".join(bad[:3])))
    if not plan.has_pieces:
        return
    # stair owners: one owner per band interval (a detail piece builds whole stair halls), a run on the band's
    # face (or the summit); wells with their hall
    by_piece = {}
    for pc in pieces:
        for t in ("band_pieces", "well_pieces", "court_bridges", "band_parapets"):
            for i in pc.get("owns", {}).get(t, []):
                by_piece.setdefault((t, i), []).append(pc)
    split, wrong, none = {}, [], []
    for t in ("band_pieces", "well_pieces", "court_bridges", "band_parapets"):
        for i, it in enumerate(data.get(t) or []):
            if not isinstance(it, dict):
                continue
            own = by_piece.get((t, i), [])
            if len(own) != 1:
                none.append("%s[%d] in %d pieces" % (t, i, len(own)))
                continue
            pc = own[0]
            if t == "band_pieces":
                split.setdefault((it.get("band"), int(it.get("m", 0))), set()).add(pc["id"])
                fa = plan.band_at.get(it.get("band"))
                if pc["kind"] not in ("lap", "foot", "summit") or (pc["kind"] != "summit" and fa and pc["face"] != fa[0]):
                    wrong.append("%s[%d] (%s) in %s" % (t, i, it.get("band"), pc["id"]))
            elif t == "well_pieces" and pc["id"] != "HALL_%s" % it.get("hall"):
                wrong.append("%s[%d] (hall %s) in %s" % (t, i, it.get("hall"), pc["id"]))
    splits = ["%s m%d in %s" % (k[0], k[1], sorted(v)) for k, v in split.items() if len(v) > 1]
    line("stair owners", not (splits or wrong or none),
         "%d band intervals in %d pieces, each interval in one run of its face; well pieces with their hall; "
         "not in exactly one piece %d, intervals split %d, in a wrong piece %d%s"
         % (len(split), len({p for v in split.values() for p in v}), len(none), len(splits), len(wrong),
            "" if not (none or splits or wrong) else "; first: " + "; ".join((none + splits + wrong)[:3])))
    # stair heads and stair edges: the edge scan again, over the stored boxes
    real = {pc.get("band") for pc in data.get("band_pieces") or [] if isinstance(pc, dict)}
    closed = [k for k, b in enumerate(bars) if b.get("until") == "band" and
              (data.get(b["src"][0]) or [{}])[b["src"][1]].get("id") in real]
    index = BarrierIndex(bars)
    stored_priv = game.get("private_ledges", [])
    ledge_items = bd.ledge_walks(stored_priv) if plan.model_public else []
    mass.set_ledge_walks([(it[1], it[2](0.0, 0.0)) for it in ledge_items])
    scan = EdgeScan(data, plan, mass, ledge_items)
    res = scan.run(index, keep_junctions=True)
    lo_w, hi_w = WALL_PROBES
    # a stair piece's side where the route goes on (a junction) is closed when a box covers every junction
    # sample on it (a planter or parapet may share the outer end of a tread landing's side: partly covered
    # is a route that still goes through)
    sides = {}
    ours = BarrierIndex([b for b in bars if b.get("kind") not in MODEL_PARAPETS])
    for j in res["junction"]:
        if j[3][0] not in ("band_pieces", "well_pieces", "court_bridges"):
            continue
        k = (j[3], j[4] if len(j) > 4 else 0)
        n = sides.setdefault(k, [0, 0, j, 0])
        n[0] += 1
        n[1] += 1 if ours.covers(j[0], j[1], j[2] + lo_w, j[2] + hi_w, tol=0.0) else 0
        n[3] += 1 if index.covers(j[0], j[1], j[2] + lo_w, j[2] + hi_w, tol=0.0) else 0
    blocked = [v[2] for v in sides.values() if v[0] >= 2 and v[1] == v[0]]
    by_model = sum(1 for v in sides.values() if v[0] >= 2 and v[3] == v[0] and v[1] < v[0])
    line("stair heads", not closed and not blocked,
         "%d bands with stair halls in the data: %d closures tagged until band at them; %d stair piece sides where "
         "the route goes on (flight to landing, landing to tread, way in, head door, well passage, court bridge; "
         "%d junction samples), %d of them closed by boxes this tool makes; %d closed by the model's own "
         "parapets (its private run ends)%s"
         % (len(real), len(closed), len(sides), sum(v[0] for v in sides.values()), len(blocked), by_model,
            "" if not (closed or blocked) else "; first: " + ", ".join(
                ["box %d" % k for k in closed[:2]] + ["%s at (%.2f, %.2f, %.2f)" % (j[3], j[0], j[2], j[1])
                                                      for j in blocked[:2]])))
    line("stair edges", not res["edge"] and not res["hole"],
         "%d walk pieces, %d side samples every %.1f m: open to a drop of more than %.1f m with no wall, spine, "
         "parapet or planter %d on the piece, %d on a floor beside a stair opening; walled %d%s"
         % (len(scan.items), res["samples"], SCAN_STEP, JUNCTION, len(res["edge"]), len(res["hole"]), len(res["wall"]),
            "" if not (res["edge"] or res["hole"]) else "; first: " + ", ".join(
                "%s side %d at %.2f" % (r[0], r[1], (r[5] + r[6]) * 0.5) for r in (res["edge"] + res["hole"])[:3])))


def walk_m3_check(data, game, plan, line, out):
    """walk (M3): every walk edge's two ends lie on a walk floor the game builds; every walk-graph node the
    game has floors for is reached from the graph's start (lifts and railway off)"""
    floors = game.get("walk_floors", [])
    edges = game.get("walk_edges", [])
    links = game.get("walk_links", [])
    if not floors and not edges and not links:
        out("   %-15s %s  walk_floors, walk_edges, camera_shells are empty lists until milestone M3; surface, reach, "
            "edges and variety are not checked yet; a missing barrier (an open edge with no box) is caught only by "
            "M3's edge check" % ("walk (M3)", "--  "))
        return
    index = FloorIndex(floors)
    air = []
    for k, e in enumerate(edges):
        a, b, n = e["a"], e["b"], e.get("n") or [0.0, 0.0]
        dx, dz = b[0] - a[0], b[2] - a[2]
        L = math.hypot(dx, dz)
        if L < 1e-9:
            air.append(k)
            continue
        ux, uz = dx / L, dz / L
        inset = min(0.05, L * 0.25)
        back = SIDE_PROBE
        for q, s in ((a, 1.0), (b, -1.0)):
            x = q[0] + ux * inset * s - n[0] * back
            z = q[2] + uz * inset * s - n[1] * back
            if not index.on(x, q[1], z, Y_TOL + 0.45 * (back + inset)):
                air.append(k)
                break
    nodes = {f.get("node") for f in floors if f.get("node")}
    graph = {}
    for ln in links:
        graph.setdefault(ln["a"], set()).add(ln["b"])
        graph.setdefault(ln["b"], set()).add(ln["a"])
    start = (data.get("walk_graph") or {}).get("start", "RING")
    seen, todo = {start}, [start]
    while todo:
        for nb in graph.get(todo.pop(), ()):
            if nb not in seen:
                seen.add(nb)
                todo.append(nb)
    in_graph = set(graph)
    no_floor = sorted(n for n in in_graph if n not in nodes)
    unreached = sorted(n for n in nodes if n in in_graph and n not in seen)
    public_missing = sorted(L.get("id") for L in data.get("ledges", []) if L.get("public") and L.get("id") not in nodes)
    ok = not air and not unreached and not public_missing
    line("walk (M3)", ok,
         "%d walk floors (%s), %d walk edges (%s): %d with an end in the air; walk graph %d links, %d nodes, %d with "
         "floors, %d reached from %s, unreached nodes with floors %d, public runs without a floor %d; graph nodes "
         "with no floor of their own (connectors) %d: %s%s"
         % (len(floors), ", ".join("%s %d" % kv for kv in sorted(_count_by(floors, "kind").items())), len(edges),
            ", ".join("%s %d" % kv for kv in sorted(_count_by(edges, "kind").items())), len(air), len(links),
            len(in_graph), len(nodes & in_graph), len(seen), start, len(unreached), len(public_missing),
            len(no_floor), ", ".join(no_floor[:12]) + (" ..." if len(no_floor) > 12 else ""),
            "" if ok else "; first: " + ", ".join(["edge %d" % k for k in air[:3]] + unreached[:3] + public_missing[:3])))


def _count_by(rows, key):
    c = {}
    for r in rows:
        c[r.get(key)] = c.get(r.get(key), 0) + 1
    return c


# ---------------------------------------------------------------------------------------------
# mutations, to prove the checks can fail (never written)
# ---------------------------------------------------------------------------------------------
def mutate(game, what, out=print, data=None):
    data = data or {}
    if what == "stair-head-closed":
        # a box over a band's head landing (the tread landing where the stair hall meets the street above)
        i, pc = next((i, pc) for i, pc in enumerate(data.get("band_pieces") or [])
                     if pc.get("kind") == "landing" and pc.get("role") == "head")
        b = rect_box(pc["rect"], pc["y1"] - OVERLAP, pc["y1"] + PARAPET_H, "parapet", ["band_pieces", i])
        game["barriers"].append(b)
        out("   mutation: a parapet box over band_pieces[%d] (%s's head landing at y %s)" % (i, pc.get("band"), pc["y1"]))
    elif what == "open-stair-edge":
        # the guard of a tread landing's outer edge taken away (the model's rail, else this tool's edge box)
        bars = game["barriers"]
        rails = [k for k, b in enumerate(bars) if b["kind"] == "rail_parapet" and
                 (data.get("rail_pieces") or [{}] * (b["src"][1] + 1))[b["src"][1]].get("role") == "tread edge rail"]
        k = rails[len(rails) // 2] if rails else None      # one half way up, not at a foot the street meets
        if k is None:
            k = next(k for k, b in enumerate(bars) if b["kind"] == "edge_parapet")
        out("   mutation: barrier %d (%s %s) removed" % (k, bars[k]["kind"], bars[k]["src"]))
        del bars[k]
        game["counts"]["barrier_boxes"] -= 1
    elif what == "unowned-stair-piece":
        for pc in game["pieces"]:
            if pc["owns"].get("band_pieces"):
                i = pc["owns"]["band_pieces"].pop()
                out("   mutation: band_pieces[%d] taken out of piece %s" % (i, pc["id"]))
                break
    elif what == "railway-piece-flag":
        # a bridge the model marks not railway (the L4 footbridge) flagged railway in its piece
        bi = next(bi for bi, br in enumerate(data.get("bridges") or [])
                  if isinstance(br, dict) and br.get("railway") is False)
        pc = next(pc for pc in game["pieces"] if bi in pc["owns"].get("bridges", []))
        pc["railway"] = True
        out("   mutation: piece %s (owner of bridge %s) flagged railway" % (pc["id"], data["bridges"][bi].get("id")))
    elif what == "walk-edge-air":
        e = game["walk_edges"][len(game["walk_edges"]) // 2]
        for q in (e["a"], e["b"]):
            q[1] += 5.0
        out("   mutation: walk edge %d (%s) lifted 5 m off its floor" % (len(game["walk_edges"]) // 2, e["kind"]))
    elif what == "drop-soffit":
        sof = game["soffits"]
        k = max(range(len(sof)), key=lambda i: (sof[i]["rect"][1] - sof[i]["rect"][0]) * (sof[i]["rect"][3] - sof[i]["rect"][2]))
        out("   mutation: soffit %d removed (rect %s at y %s)" % (k, sof[k]["rect"], sof[k]["y"]))
        del sof[k]
        game["counts"]["soffits"] -= 1
    elif what in ("move-barrier-out", "move-barrier-in"):
        sign = 1.0 if what.endswith("out") else -1.0
        for b in game["barriers"]:
            if b["kind"] == "street_planter":
                dx, dz = b["p1"][0] - b["p0"][0], b["p1"][1] - b["p0"][1]
                L = math.hypot(dx, dz)
                nx, nz = -dz / L, dx / L
                # "out" = away from the plinth centre
                mx, mz = (b["p0"][0] + b["p1"][0]) * 0.5, (b["p0"][1] + b["p1"][1]) * 0.5
                if nx * mx + nz * mz < 0:
                    nx, nz = -nx, -nz
                for q in (b["p0"], b["p1"]):
                    q[0] += sign * 3.0 * nx
                    q[1] += sign * 3.0 * nz
                out("   mutation: street planter %s moved 3 m %s" % (b["src"], "outward" if sign > 0 else "inward"))
                break
    elif what == "duplicate-barrier":
        b = next(b for b in game["barriers"] if b["kind"] == "parapet")
        game["barriers"].append(dict(b))
        out("   mutation: parapet %s duplicated" % b["src"])
    elif what == "low-barrier":
        b = next(b for b in game["barriers"] if b["kind"] == "parapet")
        b["y1"] = b["y0"] + OVERLAP + 0.6
        out("   mutation: parapet %s cut to 0.6 m" % b["src"])
    elif what == "railway-flag":
        pc = next(pc for pc in game["pieces"] if pc["kind"] not in ("halt",) and pc.get("railway"))
        pc["railway"] = False
        out("   mutation: piece %s no longer railway" % pc["id"])
    elif what == "game-format":
        game["about"]["format"] = GAME_FORMAT + 1
        out("   mutation: game.about.format %d" % game["about"]["format"])
    elif what == "drop-floor-owner":
        pc = next(pc for pc in game["pieces"] if pc["kind"] == "lap" and pc["owns"].get("floors"))
        i = pc["owns"]["floors"].pop()
        out("   mutation: floor %d taken from piece %s" % (i, pc["id"]))
    elif what == "drop-piece-item":
        for pc in game["pieces"]:
            if pc["owns"].get("shops"):
                i = pc["owns"]["shops"].pop()
                out("   mutation: shop %d taken out of piece %s" % (i, pc["id"]))
                break
    else:
        raise SystemExit("unknown mutation %r" % what)


# ---------------------------------------------------------------------------------------------
def run(preset, verify=False, data_dir=None, verify_only=False, mutation=None, out=print, pack=None):
    """compute and write "game" into plan_PRESET.json; with verify, read it back and check it; then write the
    packed form beside it (plan_pack.run with its verify) so that export, game tables and pack are one chain.
    True if all of it is fine.

    pack: True packs, False never packs, None (the default) packs every folder except the live gardens/data
    while that folder has no pack of its own (by the manager's order the live data stays unpacked until the
    data swap; once a pack is there, every run keeps it fresh). verify_only and mutation runs write nothing:
    they prove an existing pack instead, if there is one."""
    t0 = time.time()
    path = path_for(preset, data_dir)
    if not os.path.exists(path):
        out("plan_game (%s): no file %s" % (preset, path))
        return False
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    data = json.loads(text)
    if not verify_only:
        notes = []
        game, _ = compute(data, notes)
        size, gsize = write_game(path, text, game)
        c = game["counts"]
        out("plan_game (%s): wrote game into %s (%d bytes, game %.0f kB) in %.1f s: %d pieces, %d light units, "
            "%d soffits, %d barrier boxes, %d private ledges%s"
            % (preset, path, size, gsize / 1e3, time.time() - t0, c["pieces"], c["light_units"], c["soffits"],
               c["barrier_boxes"], c["private_ledges"],
               ", %d walk floors, %d walk edges, %d walk links" % (c["walk_floors"], c["walk_edges"], c["walk_links"])
               if "walk_links" in c else ""))
        if not verify:                      # the verify prints the stored notes itself
            for n in notes:
                out("   note: %s" % n)
        if game["unplaced"]:
            out("   note: unplaced items %s" % {k: len(v) for k, v in game["unplaced"].items()})
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        data = json.loads(text)
    ok = True
    if verify or verify_only:
        game = data.get("game")
        if game is None:
            out("plan_game (%s): FAILED: the file has no game table (a fresh export drops it): run plan_game" % preset)
            return False
        if mutation:
            mutate(game, mutation, out, data)
        t1 = time.time()
        ok = verify_game(data, game, preset, out)
        out("   (verify %.1f s)" % (time.time() - t1))
    if mutation:
        return ok
    return pack_step(preset, data_dir, verify_only, pack, out) and ok


def pack_step(preset, data_dir, verify_only, pack, out):
    """the packed form after the game tables (DESIGN 15.2; gardens/tools/plan_pack.py)"""
    folder = os.path.abspath(data_dir or DATA_DIR)
    stem = os.path.join(folder, "plan_%s" % preset)
    have = os.path.exists(stem + ".pack.json") or os.path.exists(stem + ".bin")
    live = os.path.normcase(folder) == os.path.normcase(os.path.abspath(DATA_DIR))
    if pack is False or (pack is None and live and not have):
        out("plan_game (%s): pack: not written (%s)" % (
            preset, "--no-pack" if pack is False else "the live gardens/data has no pack yet; pass --pack after the swap"))
        return True
    if verify_only and not have:
        out("plan_game (%s): pack: none in %s (verify only writes nothing)" % (preset, folder))
        return True
    if HERE not in sys.path:
        sys.path.insert(0, HERE)
    try:
        import plan_pack  # noqa: E402
    except Exception as ex:                                  # noqa: BLE001
        out("plan_game (%s): pack: FAILED: could not import plan_pack: %s" % (preset, ex))
        return False
    good = bool(plan_pack.run(preset, data_dir=folder, verify=True, verify_only=verify_only, out=out))
    out("plan_game (%s): pack %s: %s" % (preset, "verified" if verify_only else "written and verified",
                                         "OK" if good else "FAILED"))
    return good


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--preset", required=True, choices=PRESETS + ("all",))
    ap.add_argument("--verify", action="store_true", help="write, then check what was written")
    ap.add_argument("--verify-only", action="store_true", help="check the stored game, write nothing")
    ap.add_argument("--mutate", default=None, help="drop-soffit | move-barrier-out | move-barrier-in | "
                    "drop-piece-item | duplicate-barrier | low-barrier | railway-flag | game-format | "
                    "drop-floor-owner | stair-head-closed | open-stair-edge | unowned-stair-piece | railway-piece-flag | "
                    "walk-edge-air: break the stored game in memory before the checks (needs --verify-only)")
    ap.add_argument("--data-dir", default=None)
    g = ap.add_mutually_exclusive_group()
    g.add_argument("--pack", dest="pack", action="store_true", default=None,
                   help="always write the packed form (also into the live gardens/data)")
    g.add_argument("--no-pack", dest="pack", action="store_false", help="never write the packed form")
    a = ap.parse_args(argv)
    if a.mutate and not a.verify_only:
        raise SystemExit("--mutate only with --verify-only (a mutated table is never written)")
    ok = True
    for p in (PRESETS if a.preset == "all" else (a.preset,)):
        ok = run(p, verify=a.verify, data_dir=a.data_dir, verify_only=a.verify_only, mutation=a.mutate,
                 pack=a.pack) and ok
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
