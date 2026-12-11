#!/usr/bin/env python3
"""export_plan.py -- turn the Gardens concept model (gardens/concepts/spiral2_model.py) into plain data.

    python gardens/tools/export_plan.py --preset mid|compact|broad|all            export
    python gardens/tools/export_plan.py --preset all --verify                      export, then verify
    python gardens/tools/export_plan.py --preset mid --verify-only                 verify the file on disk
    options: --time ISO   the export time written into "about" (default: the clock)
             --points N   verify sample count (default 20000)   --seed S (default 1)
             --model-dir DIR  import spiral2_model.py from DIR (default gardens/concepts)
             --out-dir DIR    write and verify plan_PRESET.json in DIR (default gardens/data)
             --no-game        do not call gardens/tools/plan_game.py's run() after an export

One preset per process: the model reads SPIRAL2_PRESET once at import, so "all" runs one subprocess per
preset. The model's validate() must pass or nothing is written. Output: gardens/data/plan_PRESET.json.
The model's tables from round 4 and 5 (band stairs, wells, columns, railway switch, viaduct, crown parts) are
exported when the model has them; an older model simply lacks those keys.

The verify mode rebuilds the walkable surface from the JSON ALONE (class PlanSurface below never touches
the model) and compares it with the model's own surface_y at seeded random points over the footprint.
The model is imported only to be the reference. Pure Python; this never renders and never starts Godot.
"""
from __future__ import annotations

import argparse
import contextlib
import datetime as _dt
import hashlib
import io
import json
import math
import os
import random
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
GARDENS = os.path.dirname(HERE)
ROOT = os.path.dirname(GARDENS)
CONCEPTS = os.path.join(GARDENS, "concepts")
MODEL_FILE = os.path.join(CONCEPTS, "spiral2_model.py")
DATA_DIR = os.path.join(GARDENS, "data")
PRESETS = ("compact", "mid", "broad")
FORMAT = 1
DIGITS = 4                      # floats are rounded to 0.1 mm


def configure(model_dir=None, out_dir=None):
    """point the exporter at another model folder and output folder (defaults: the live ones)"""
    global MODEL_DIR, MODEL_FILE, DATA_DIR
    if model_dir:
        MODEL_DIR = os.path.abspath(model_dir)
        MODEL_FILE = os.path.join(MODEL_DIR, "spiral2_model.py")
    if out_dir:
        DATA_DIR = os.path.abspath(out_dir)


MODEL_DIR = CONCEPTS


def _rel(p):
    """a path relative to the repository root with forward slashes (absolute if outside it)"""
    p = os.path.abspath(p)
    try:
        r = os.path.relpath(p, ROOT)
    except ValueError:
        return p.replace("\\", "/")
    return (p if r.startswith("..") else r).replace("\\", "/")


def out_path(preset):
    return os.path.join(DATA_DIR, "plan_%s.json" % preset)


# ---------------------------------------------------------------------------------------------
# plain data
# ---------------------------------------------------------------------------------------------
def plain(o, path="$"):
    """tuples -> lists, floats rounded, dict keys must be strings; anything else is an error"""
    if o is None or isinstance(o, (bool, str)):
        return o
    if isinstance(o, int):
        return o
    if isinstance(o, float):
        if o != o or o in (float("inf"), float("-inf")):
            raise ValueError("%s: not a finite number" % path)
        v = round(o, DIGITS)
        return 0.0 if v == 0 else v
    if isinstance(o, (list, tuple)):
        return [plain(v, "%s[%d]" % (path, i)) for i, v in enumerate(o)]
    if isinstance(o, dict):
        out = {}
        for k, v in o.items():
            if not isinstance(k, str):
                raise ValueError("%s: key %r is not a string" % (path, k))
            out[k] = plain(v, path + "." + k)
        return out
    raise ValueError("%s: type %s is not plain data" % (path, type(o).__name__))


def _layers_from_openworld():
    """OpenPlan.layer_y(i) for i 0..7, read (not run) from openworld/plan.gd: LAYER_STEPS x tune.layer_gap"""
    p = os.path.join(ROOT, "openworld", "plan.gd")
    try:
        txt = open(p, encoding="utf-8").read()
        steps = json.loads(re.search(r"const LAYER_STEPS := (\[[^\]]*\])", txt).group(1))
        gap = float(re.search(r'"layer_gap":\s*([0-9.]+)', txt).group(1))
    except Exception as ex:                                  # noqa: BLE001
        return None, "could not read %s: %s" % (p, ex)
    ys = [0.0]
    for s in steps:
        ys.append(ys[-1] + float(s) * gap)
    return ys, "openworld/plan.gd: LAYER_STEPS %s x layer_gap %.0f" % (steps, gap)


class _Recorder:
    """a stand-in for a gk3d Scene that only records the boxes the model asks for"""

    def __init__(self):
        self.boxes = []

    def box(self, x0, x1, y0, y1, z0, z1, mat=None, name=None, skip=""):
        self.boxes.append({"name": name, "x": (x0, x1), "y": (y0, y1), "z": (z0, z1)})


# ---------------------------------------------------------------------------------------------
# export
# ---------------------------------------------------------------------------------------------
def build_data(M, export_time, validate_text):
    F = M.FACES
    st_mtime = os.path.getmtime(MODEL_FILE)
    raw = open(MODEL_FILE, "rb").read()
    ow, ow_note = _layers_from_openworld()
    layers = {"L%d" % i: M.LAYERS[i] for i in range(1, 9)}
    ow_ok = ow is not None and all(abs(ow[i - 1] - M.LAYERS[i]) < 1e-6 for i in range(1, 9))

    about = {
        "what": "THE GARDENS plan data, exported from the concept model; the model is the only source of the geometry",
        "format": FORMAT,
        "preset": M.PRESET,
        "preset_note": M.P["note"],
        "model_file": _rel(MODEL_FILE),
        "model_mtime": _dt.datetime.fromtimestamp(st_mtime).astimezone().isoformat(timespec="seconds"),
        "model_size": len(raw),
        "model_sha256": hashlib.sha256(raw).hexdigest(),
        "export_time": export_time,
        "exporter": "gardens/tools/export_plan.py",
        "validate": validate_text.strip().splitlines()[-1] if validate_text.strip() else "",
        "units": "metres; angles in degrees; times in seconds; floats rounded to 0.0001",
        "axes": "local: origin at the plinth centre, x east, z SOUTH (+z is the city face), y world height. "
                "World x = local x + site.world_centre.x; world d (the open world's north distance) = "
                "site.world_centre.d - local z",
        "rect": "a plan rect is [x0, x1, z0, z1] with x0 <= x1 and z0 <= z1",
        "layers": layers,
        "layers_note": "the model assumes these heights for L1..L8; OpenPlan.layer_y(i) is L(i+1)",
        "openworld_layers": ow,
        "openworld_layers_source": ow_note,
        "openworld_layers_match": ow_ok,
    }

    # levels and face profiles
    levels = {
        "lv": M.LV, "n": M.NM, "m_top": M.M_TOP, "n_plinth": M.N_PLINTH,
        "street": {f: [M.is_street(f, m) for m in range(M.NM)] for f in F},
        "tread": {f: [M.tread(f, m) for m in range(M.NM)] for f in F},
        "edge": {f: list(M.E[f]) for f in F},
        "foot": {f: [M.foot_dist(f, m) for m in range(M.M_TOP)] for f in F},
        "a_extent": {f: [list(M.a_extent(f, m)) for m in range(M.NM)] for f in F},
        "street_m": [M.m_street(k) for k in range(21)],
        "note": "lv[m] is the height of level m (0 the L2 ring, 45 the summit). Tier m is the solid between "
                "lv[m] and lv[m+1]. edge[f][m] is the outer edge of tread m on face f (distance from the centre), "
                "tread[f][m] its depth, foot[f][m] = edge - tread = tier m's riser foot. street[f][m] is true "
                "where level m is the street on face f. a_extent[f][m] is the tread's range along a.",
    }
    face_frame = {
        "faces": list(F), "walk_order": "S (walked west), W (north), N (east), E (south): clockwise",
        "to_xz": {"S": "x = -a, z = r", "W": "x = -r, z = -a", "N": "x = a, z = -r", "E": "x = r, z = a"},
        "a_of_xz": {"S": [-1, 0], "W": [0, -1], "N": [1, 0], "E": [0, 1]},
        "r_of_xz": {"S": [0, 1], "W": [-1, 0], "N": [0, -1], "E": [1, 0]},
        "normal": M.NORMAL, "walk": M.WALK, "prev": M.PREV, "next": M.NEXT,
        "note": "on face f, a runs along the walking direction and r is the distance out from the centre: "
                "a = a_of_xz[f] . (x, z), r = r_of_xz[f] . (x, z)",
    }
    constants = {
        "street_depth": M.D, "batter": M.BATTER, "ring": M.RING, "ledge_depth": M.LEDGE, "plinth_foot": M.FOOT,
        "plinth_y0": M.PLINTH_Y0, "ground_y": M.GROUND_Y, "edge_planter": M.EDGE_PLANTER, "arcade": M.SHOP_DEPTH,
        "clear_walk": M.WALK_W, "shop_h": M.SHOP_H, "stair_deg": M.STAIR_DEG, "stair_w": M.STAIR_W,
        "side_wall": M.SIDE_WALL, "landing": M.LANDING, "riser": M.RISER, "max_risers": M.MAX_RISERS,
        "band_w": M.BAND_W, "band_lane": M.BAND_LANE, "band_clear": M.BAND_CLEAR, "core_deg": M.CORE_DEG,
        "core_w": M.CORE_W, "well_deg": M.WELL_DEG, "well_lane": M.WELL_LANE, "well_landing": M.WELL_LANDING,
        "walk_v": M.WALK_V, "run_v": M.RUN_V, "lift_v": M.LIFT_V, "lift_board": M.LIFT_BOARD,
        "flat_bay": M.FLAT_BAY, "summit_edge": M.SUMMIT_EDGE,
        "hall_widths": M.HALL_WIDTHS[M.PRESET], "hall_y": M.HALL_Y, "hall_sides": M.HALL_SIDES,
        "hall_gable": M.HALL_GABLE, "hall_lift_side": M.HALL_LIFT_SIDE, "fin_t": M.FIN_T,
        "fin_proud": M.FIN_PROUD, "slot_w": M.SLOT_W, "deck_rise": M.DECK_RISE, "crest_clear": M.CREST_CLEAR,
        "halt_x": M.HALT_X, "track_x": M.TRACK_X, "plat_edge": M.PLAT_EDGE, "plat_out": M.PLAT_OUT,
        "train": {"length": M.TRAIN_L, "width": M.TRAIN_W, "roof_y": M.TRAIN_ROOF}, "deck_top": M.DECK_TOP,
        "plat_y": M.PLAT_Y, "concourse": M.CONCOURSE, "portal": M.PORTAL, "pier_legs": M.PIER_LEGS,
        "pier_depth": M.PIER_DEPTH, "viaduct_end_z": M.VIADUCT_END_Z, "tower_gap": M.TW_GAP, "tower_w": M.TW_W,
    }
    # after model round 4 (walk structure) and round 5 (crown, railway, viaduct): only the names the model has
    for key, name in (
            ("riser_min", "RISER_MIN"), ("riser_max", "RISER_MAX"), ("slab", "SLAB"), ("band_spine", "BAND_SPINE"),
            ("band_back", "BAND_BACK"), ("band_mid", "BAND_MID"), ("head_lintel", "HEAD_LINTEL"),
            ("clear_under", "CLEAR_UNDER"), ("clear_open", "CLEAR_OPEN"), ("well_w", "WELL_W"),
            ("well_off", "WELL_OFF"), ("well_pass_w", "WELL_PASS_W"), ("well_door_h", "WELL_DOOR_H"),
            ("public_min_len", "PUBLIC_MIN_LEN"), ("public_min_walk", "PUBLIC_MIN_WALK"),
            ("private_from_y", "PRIVATE_FROM_Y"), ("join_max", "JOIN_MAX"), ("band_max", "BAND_MAX"),
            ("temple_hw", "TEMPLE_HW"), ("summit_forecourt", "SUMMIT_FORECOURT"), ("guild_risers", "GUILD_RISERS"),
            ("guild_sill", "GUILD_SILL"), ("guild_run", "GUILD_RUN"), ("guild_apron", "GUILD_APRON"),
            ("podium_out", "PODIUM_OUT"), ("temple_batter", "TEMPLE_BATTER"), ("temple_y1", "TEMPLE_Y1"),
            ("door_h", "_DOOR_H"), ("summit_walk_w", "SUMMIT_WALK_W"),
            ("sign_h", "SIGN_H"), ("sign_y", "SIGN_Y"), ("sign_z", "SIGN_Z"),
            ("railway_default", "RAILWAY_DEFAULT"), ("railway_on", "RAILWAY"),
            ("viaduct_span", "VIADUCT_SPAN"), ("viaduct_spring", "VIADUCT_SPRING"), ("viaduct_crown", "VIADUCT_CROWN"),
            ("viaduct_parapet", "VIADUCT_PARAPET"), ("frame_head_y", "FRAME_HEAD_Y"),
            ("foot_spring_drop", "FOOT_SPRING_DROP"), ("canyon_pier_x", "CANYON_PIER_X"), ("pier_bans", "PIER_BANS"),
            ("lift_wall", "LIFT_WALL"), ("shoulder_slice", "SHOULDER_SLICE"), ("crown_min_w", "CROWN_MIN_W")):
        if hasattr(M, name):
            v = getattr(M, name)
            constants[key] = v[M.PRESET] if name == "CROWN_MIN_W" else v
    if hasattr(M, "SLOPES_ROUND4"):
        constants["slopes_round4"] = M.SLOPES_ROUND4[M.PRESET]

    # corner flights: every flight and landing of every corner block, explicit
    corner_flights = []
    for s in M.STRIPS:
        f, st, fl = s["face"], s["stair"], s["flight"]
        r0 = s["r"][0]
        a, y = fl["a0"], fl["y0"]
        runs, lands = [], []
        for i in range(st["flights"]):
            a1 = a + st["run_per_flight"]
            runs.append({"a": (a, a1), "y": (y, y + st["rise_per_flight"]), "risers": st["risers_per_flight"],
                         "rect": M.rect_af(f, a, a1, r0, r0 + M.STAIR_W)})
            a, y = a1, y + st["rise_per_flight"]
            if i < st["flights"] - 1:
                lands.append({"a": (a, a + st["landing"]), "y": y,
                              "rect": M.rect_af(f, a, a + st["landing"], r0, r0 + M.STAIR_W)})
                a += st["landing"]
        cf = {
            "k": s["k"], "strip": s["id"], "face": f, "from": "RING" if s["k"] == 0 else M.STRIPS[s["k"] - 1]["id"],
            "a": (fl["a0"], fl["a1"]), "y": (fl["y0"], fl["y1"]), "m": (fl["m_lo"], fl["m_hi"]),
            "stair_r": fl["stair_r"], "side_wall_r": (r0 + M.STAIR_W, r0 + M.STAIR_W + M.SIDE_WALL),
            "planter_r": fl["planter_r"], "r_out": fl["r_out"],
            "block_rect": M.rect_af(f, fl["a0"], fl["a1"], min(r0, fl["r_out"]), max(r0, fl["r_out"])),
            "flights": runs, "landings": lands,
            "planter_top": "y(a) = y0 + (y1 - y0) * min(1, (a - a0) / max(1, a1 - a0)) + 1.2 (a sloped planter)"}
        if fl.get("screened"):            # after model round 4: corner 20 runs in a trench, the block is the stair only
            cf["screened"] = True
            cf["side_wall_r"] = None
            cf["block_rect"] = M.rect_af(f, fl["a0"], fl["a1"], r0, r0 + M.STAIR_W)
            cf["trench"] = fl["trench"]
            cf["planter_top"] = None
            cf["note"] = ("screened: the block ends at stair_r (no side wall, no planter); beyond it the trench's "
                          "screen wall is a tier (cells) with the parapets in trench_parapets")
        corner_flights.append(cf)

    cuts = []
    for c in M.CUTS:
        d = {k: v for k, v in c.items() if k != "dist"}
        d["dist_by_m"] = [[m, *c["dist"](m)] for m in range(c["m0"], c["m1"] + 1)]
        cuts.append(d)

    def hall_plain(h):
        d = dict(h)
        d["tier_cut"] = [[m, w] for m, w in sorted(h["tier_cut"].items())]
        return d
    halls = [hall_plain(h) for h in M.HALLS]

    halt = dict(M.HALT)
    rail = {k: v for k, v in M.RAIL.items() if k not in ("piers", "viaduct")}
    rail["piers"] = "see the top-level key piers"
    if "viaduct" in M.RAIL:
        rail["viaduct"] = "see the top-level key viaduct"
    if hasattr(M, "RAILWAY_PIECES"):
        # after model round 5: the model's own switch (default off) and its list of every railway-only piece.
        # data_path says where each piece is in THIS file (the model's path is kept as path)
        moved = {"rail.viaduct.deck": "viaduct.deck", "rail.viaduct.arches": "viaduct.arches", "rail.piers": "piers"}
        mr = M.MODEL["railway"]
        pieces = []
        for q in mr["pieces"]:
            d = dict(q)
            if "path" in q:
                d["data_path"] = moved.get(q["path"], q["path"])
            elif "rects" in q:
                d["data_path"] = "railway.pieces[id=%s].rects" % q["id"]
            pieces.append(d)
        sign_i = [i for i, sg in enumerate(M.SIGNS) if sg.get("railway")]
        railway = {
            "flag": mr["flag"], "default": mr["default"], "on": mr["on"], "decided": mr["decided"],
            "pieces": pieces, "stays": mr["stays"], "galleries_off": mr["galleries_off"], "note": mr["note"],
            "railway_signs": sign_i,
            "without_railway": M.HALT.get("without_railway"),
            "railway_pieces_text": M.HALT.get("railway_pieces"),
            "game_rule": "build the pieces only when the game's railway flag is on (default off); everything else, "
                         "FOOTBRIDGE_L4 with its piers (footbridge_piers) and arches and the halt galleries on "
                         "gallery_columns, is built in both states. This file was exported with on = %s: floors "
                         "HALT then ends 0.5 m inside hall A's glass" % ("true" if mr["on"] else "false"),
        }
    else:
        railway = None
    if railway is None:
        railway = {
            "flag": "railway", "default": True,
            "decided": False,
            "note": "the terminus is a proposal the owner has not decided; when the flag is off the game must "
                    "build none of these pieces and hall A keeps whole glass",
            "pieces": [
                {"path": "rail", "what": "the viaduct deck x -6..6 at deck_y, from rail.end_z to halt.z_buffers"},
                {"path": "piers", "what": "every viaduct pier (twin legs and crosshead), inside hall A and out"},
                {"path": "halt.portal", "what": "the opening in hall A's glass and its concrete frame"},
                {"path": "halt.train", "what": "the train"},
                {"path": "halt.track_x", "what": "the track and the buffers at halt.z_buffers"},
                {"path": "halt.clear", "what": "the clear space over the deck (a check, nothing to build)"},
                {"path": "signs[2]", "what": "NORTH HILL on the portal head"},
                {"path": "halt.platforms", "what": "only the platform edges; the platforms stay as palm galleries"},
            ],
            "without_railway": M.HALT["without_railway"],
            "railway_pieces_text": M.HALT["railway_pieces"],
        }

    crown = {"temple": M.TEMPLE, "bar": M.BAR, "lookout": M.LOOKOUT, "summit_bay": M.SUMMIT_BAY,
             "summit_lift_x": M.SUMMIT_LIFT_X, "summit_rect": M.SUMMIT_RECT, "temple_front": M.TEMPLE_FRONT,
             "sign": "see signs[0]"}
    if hasattr(M, "SUMMIT_GARDEN"):       # after model round 5
        crown["temple_solid"] = ("solids TEMPLE is battered: its plan rect runs linearly from temple.rect at y0 "
                                 "to temple.rect_top at y1 (solids carry rect_top where they are battered)")
        crown["summit_garden"] = M.SUMMIT_GARDEN
        crown["summit_paths"] = M.SUMMIT_LAYOUT["paths"]
        crown["summit_grid"] = {"x0": M.SUMMIT_LAYOUT["grid"][0], "z0": M.SUMMIT_LAYOUT["grid"][1],
                                "nx": M.SUMMIT_LAYOUT["grid"][2], "nz": M.SUMMIT_LAYOUT["grid"][3], "cell": 1.0,
                                "note": "the model lays the summit garden out on this 1 m grid; the occupancy grid "
                                        "itself is not exported (pieces and paths are)"}
        crown["trench_parapets"] = M.TRENCH_PARAPETS
        crown["trench"] = M.STRIPS[20]["flight"].get("trench")
        crown["guild_steps"] = M.TEMPLE.get("steps")
        crown["forecourt"] = M.TEMPLE.get("forecourt")
        crown["sign_letters"] = {"h": M.SIGN_H, "y": M.SIGN_Y, "x": M.SIGN_X, "z": M.SIGN_Z,
                                 "the_h": M.SIGN_THE_H, "the_y": M.SIGN_THE_Y, "the_x": M.SIGN_THE_X}
    plinth = {"top": M.PLINTH_TOP, "foot": M.PLINTH_FOOT, "y0": M.PLINTH_Y0, "y1": M.LAYERS[2],
              "ground_y": M.GROUND_Y,
              "note": "a battered block from foot (at y0) to top (at y1 = L2); the market ring is its top edge"}
    ring_floor = M.FLOOR_BY_ID["RING"]
    market_ring = {"floor": ring_floor, "y": M.LAYERS[2], "depth": M.RING,
                   "shops": [i for i, q in enumerate(M.SHOPS) if q["floor"] == "RING"],
                   "market_stair": "corner_flights[0] (corner 0) climbs from the ring along the S face to L3"}

    # ledges with their planter strip (the width rule is the model's, GARDENS: 1.5 m on galleries 3 m deep or
    # more, else min(1.2, half the depth)); the line runs along the ledge's outer edge
    ledges = []
    for L in M.LEDGES:
        d = dict(L)
        pw = 1.5 if L["depth"] >= 3.0 else min(1.2, L["depth"] * 0.5)
        if L.get("planter") is not None:           # after model round 4 the model states it itself
            pw = L["planter"]
        d["planter_w"] = pw
        d["planter_rect"] = M.rect_af(L["face"], L["a"][0], L["a"][1], L["r"] - pw, L["r"])
        ledges.append(d)
    # street planter edges: the model's own _near_details, run over the whole mountain on a recorder
    rec = _Recorder()
    anch = {}
    M._near_details(rec, anch, (0.0, 0.0, 1e9))
    street_planters = [{"floor": pl["floor"], "p0": pl["p0"], "p1": pl["p1"], "x": b["x"], "y": b["y"], "z": b["z"]}
                       for pl, b in zip(anch["planter_lines"], rec.boxes)]

    new = _round45_tables(M)
    n_flights = sum(st["flights"] for st in M.STAIRS)
    counts = {
        "levels": M.NM, "strips": len(M.STRIPS), "cells": len(M.CELLS), "exposed": len(M.EXPOSED),
        "cuts": len(M.CUTS), "corner_blocks": len(corner_flights),
        "corner_flights": sum(len(c["flights"]) for c in corner_flights),
        "stair_groups": len(M.STAIRS), "flights": n_flights, "bands": len(M.BAND_RUNS),
        "band_segments": sum(1 for s in M.STAIRS if s["kind"] == "band"), "halls": len(M.HALLS),
        "lifts": len(M.LIFTS), "shops": len(M.SHOPS), "home_groups": len(M.HOMES),
        "homes": sum(h["count"] for h in M.HOMES), "ledges": len(M.LEDGES), "piers": len(M.PIERS),
        "hall_palms": sum(len(h["palms"]) + sum(len(g["palms"]) for g in h["galleries"]) for h in M.HALLS),
        "signs": len(M.SIGNS), "floors": len(M.FLOORS), "bridges": len(M.BRIDGES), "towers": len(M.TOWERS),
        "solids": len(M.SOLIDS), "street_planters": len(street_planters),
    }
    counts.update(new.pop("_counts"))
    surface_rules = {
        "order": ["corner_flights (stair part r within stair_w of the street's inner edge, else the sloped planter)",
                  "halls[i].bridge (rect at bridge.y)",
                  "cells from the highest tier down: the first cell whose top rect holds the point gives lv[m+1]",
                  "plinth.top gives L2", "otherwise nothing (outside the plinth)"],
        "stair_w": M.STAIR_W, "planter_raise": 1.2, "tolerance": 1e-6,
        "note": "this is the model's surface_y: the walkable or top surface. It does not include the fins, "
                "shoulders, crown, towers or bridges other than the hall bridges; those are in solids/bridges",
    }
    if "band_pieces" in new:              # after model round 4: the explicit walk pieces join the surface
        surface_rules["order"] = [
            "corner_flights (stair part r within stair_w of the street's inner edge, else the sloped planter; a "
            "screened block (corner 20) is the stair part only)",
            "halls[i].bridge (rect at bridge.y)",
            "otherwise the MAXIMUM of (a) and (b): (a) cells from the highest tier down: the first cell whose top "
            "rect holds the point gives lv[m+1], else plinth.top gives L2; (b) the top of every extra piece whose "
            "rect holds the point (extra_pieces)",
            "nothing if neither (a) nor (b) holds the point (outside the plinth)"]
        surface_rules["extra_pieces"] = ["band_pieces", "well_pieces", "lintels", "court_bridges"]
        if "rail_pieces" in new:          # after model round 6: the rails and parapets as solid pieces
            surface_rules["extra_pieces"].append("rail_pieces")
            surface_rules["piece_top_round6"] = ("any piece with an 'axis' (a flight, or a sloped rail of a well) "
                                                 "has the sloped top and is solid from top - slab to top")
        surface_rules["piece_top"] = ("a flight's top runs linearly along its axis ('x' or 'z') from y_at_lo at the "
                                      "rect's low coordinate to y_at_hi at its high one (clamped); any other piece's "
                                      "top is y1")
        surface_rules["piece_solid"] = ("a flight is solid from top - slab to top (slab 0.45) under its stair line; "
                                        "any other piece is the box y0..y1 over its rect")
        surface_rules["solids_rect_top"] = ("a listed solid with rect_top narrows linearly from rect at y0 to "
                                            "rect_top at y1 (the battered guild hall)")
        surface_rules["columns"] = ("cells already have the columns (well shafts, passages, band head cavities, the "
                                    "corner 20 trench) cut out; columns lists them for drawing and checks")

    # sizes that only build_massing knows (literals inside its drawing code); copied here so the game does not
    # need the model. They change nothing in the surface or the solid above.
    massing = {
        "source": "spiral2_model.build_massing, _hall_glass, _halt_massing (literal sizes in the drawing code)",
        "flight_block": {"planter_raise": 1.2, "side_wall_h": 1.2,
                         "note": "the sloped planter top and the side wall stand 1.2 m above the stair line"},
        "hall_vault": {"past_z_vault": M.BATTER + 0.5, "segments": 3, "arc_segments": 32,
                       "rib_offset": 0.25, "rib_depth": 0.7, "rib_z": "midway between z_front and z_vault, and "
                       "z_front - 0.5",
                       "note": "the vault is drawn from z_front back to z_vault - past_z_vault, into tier mc's riser"},
        "hall_front": {"sunburst_hub": "0.3 x radius, on the springing line", "rays": 9, "hub_segments": 12,
                       "rib_half_w": 0.35, "transom_half_w": 0.4,
                       "mullions": "at 1/4 and 3/4 of the width, from the floor to the springing"},
        "portal_frame": {"side": 1.0, "head": 2.2, "z_in_front": 0.12,
                         "note": "concrete frame round halt.portal: 1 m sides up to the head, a head 2.2 m tall "
                                 "(portal top + 1 + 1.2)"},
        "halt": {"slab": 1.2, "buffers": {"x": [-1.8, 1.8], "h": 1.4, "depth": 1.0},
                 "train_floor": M.DECK_TOP + 0.6, "viaduct_gap_at_glass": 0.3},
        "slabs": {"tower_gallery": 1.5, "berth": 1.6, "lookout": [566.8, 568.0], "hall_bridge": 1.8},
        "lift_slot": {"half_w": 1.7, "above_top_stop": 3.5},
        "crown": {"shell_ribs": 9, "clock_segments": 16, "sign_frame": {"h": 0.5, "past_ends": 0.6, "behind": 0.2}},
    }
    routes = [{"name": n, "length": L, "lift_s": ex, "note": note} for n, L, ex, note in M.route_lengths()]

    data = {
        "about": about,
        "params": M.MODEL["params"],
        "constants": constants,
        "levels": levels,
        "face_frame": face_frame,
        "site": dict(M.MODEL["site"], site_world=M.SITE_WORLD),
        "footprint": M.MODEL["footprint"],
        "plinth": plinth,
        "market_ring": market_ring,
        "strips": M.STRIPS,
        "corner_flights": corner_flights,
        "cells": M.CELLS,
        "exposed": M.EXPOSED,
        "cuts": cuts,
        "bands": {"at": M.BAND_AT, "runs": M.BAND_RUNS, "width": M.BAND_W, "clear": M.BAND_CLEAR,
                  "segments": "stairs with kind 'band'"},
        "stairs": M.STAIRS,
        "halls": halls,
        "halt": halt,
        "rail": rail,
        "piers": M.PIERS,
        "railway": railway,
        "crown": crown,
        "towers": M.TOWERS,
        "bridges": M.BRIDGES,
        "berths": M.BERTHS,
        "solids": M.SOLIDS,
        "lifts": M.LIFTS,
        "floors": M.FLOORS,
        "laps": {str(k): v for k, v in M.LAP_PROG.items()},
        "shops": M.SHOPS,
        "homes": M.HOMES,
        "ledges": ledges,
        "street_planters": street_planters,
        "gardens": M.GARDENS,
        "signs": M.SIGNS,
        "landmarks": M.LANDMARKS,
        "cameras": M.MODEL["cameras"],
        "routes": routes,
        "massing": massing,
        "surface_rules": surface_rules,
        "counts": counts,
    }
    if "_band_runs" in new:
        data["bands"]["runs"] = new.pop("_band_runs")
    data.update(new)
    return plain(data)


def _pairs(d):
    """a dict with integer keys -> sorted [[key, value], ...] (JSON keys must be strings)"""
    return [[k, v] for k, v in sorted(d.items())]


def _round45_tables(M):
    """the tables the model gained in rounds 4 (walk structure) and 5 (crown, railway, viaduct), in the model's
    own names; a key is simply absent when the model does not have the table yet (the live model). "_counts"
    goes into counts."""
    out, cnt = {}, {}
    if hasattr(M, "BAND_PIECES") and M.BAND_RUNS and "layout" in M.BAND_RUNS[0]:
        stairs, runs = [], []
        for b in M.BAND_RUNS:
            lay = b["layout"]
            L = {k: v for k, v in lay.items() if k not in ("pieces", "trims")}
            L["trims"] = _pairs(lay["trims"])
            L["rock_pieces"] = [p for p in lay["pieces"] if p.get("on_rock")]
            L["piece_count"] = sum(1 for p in lay["pieces"] if not p.get("on_rock"))
            L["pieces"] = "band_pieces with band == %s (the solid pieces; rock_pieces are the rock itself)" % b["id"]
            stairs.append(dict({k: v for k, v in b.items() if k != "layout"}, layout=L))
            runs.append(dict({k: v for k, v in b.items() if k != "layout"}, layout="see band_stairs"))
        out["_band_runs"] = runs                   # bands.runs without the layout (it is in band_stairs)
        out["band_stairs"] = stairs
        out["band_pieces"] = M.BAND_PIECES
        for name, key in (("BAND_STACKS", "band_stacks"), ("BAND_ADDED", "band_added"),
                          ("PUBLIC_SEGMENTS", "public_segments")):
            if hasattr(M, name):
                out[key] = getattr(M, name)
        cnt["band_stairs"] = len(stairs)
        cnt["band_pieces"] = len(M.BAND_PIECES)
        cnt["band_rock_pieces"] = sum(len(s["layout"]["rock_pieces"]) for s in stairs)
        cnt["band_flights"] = sum(1 for p in M.BAND_PIECES if p["kind"] == "flight")
        cnt["band_landings"] = sum(1 for p in M.BAND_PIECES if p["kind"] == "landing")
    if hasattr(M, "WELL_PIECES"):
        out["well_pieces"] = M.WELL_PIECES
        out["wells"] = M.WELLS
        cnt["well_pieces"] = len(M.WELL_PIECES)
        cnt["well_flights"] = sum(1 for p in M.WELL_PIECES if p["kind"] == "flight")
    if hasattr(M, "COLUMNS"):
        out["columns"] = M.COLUMNS
        cnt["columns"] = len(M.COLUMNS)
    if hasattr(M, "LINTELS"):
        out["lintels"] = M.LINTELS
        cnt["lintels"] = len(M.LINTELS)
    if hasattr(M, "COURT_BRIDGES"):
        out["court_bridges"] = M.COURT_BRIDGES
        cnt["court_bridges"] = len(M.COURT_BRIDGES)
    if hasattr(M, "BAND_PARAPETS"):
        out["band_parapets"] = M.BAND_PARAPETS
        cnt["band_parapets"] = len(M.BAND_PARAPETS)
    if hasattr(M, "RAIL_PIECES"):         # model round 6: rails and parapets as solid pieces (a sloped rail has an axis)
        out["rail_pieces"] = M.RAIL_PIECES
        cnt["rail_pieces"] = len(M.RAIL_PIECES)
    if hasattr(M, "PUBLIC_RUNS"):
        out["public_runs"] = [L["id"] for L in M.PUBLIC_RUNS]
        out["cut_off_runs"] = list(getattr(M, "CUT_OFF_RUNS", []))
        cnt["public_runs"] = len(M.PUBLIC_RUNS)
        cnt["private_runs"] = sum(1 for L in M.LEDGES if not L.get("public"))
        cnt["cut_off_runs"] = len(out["cut_off_runs"])
    if "walk_graph" in M.MODEL:
        wg = dict(M.MODEL["walk_graph"])
        wg["reached"] = sorted(M.WALK_REACHED)
        wg["note"] = ("edges [a, b, how] between node ids (floor ids, strip ids, ledge ids, band ids, WELL_<hall>, "
                      "GALLERY_<hall>_<y>, berths, LOOKOUT); the search starts at RING with lifts and the railway off; "
                      "unreached lists the targets it does not reach (the model's validate asserts it is empty)")
        out["walk_graph"] = wg
        cnt["walk_edges"] = len(wg["edges"])
        cnt["walk_targets"] = len(wg["targets"])
        cnt["walk_unreached"] = len(wg["unreached"])
    if hasattr(M, "VIADUCT"):
        v = {k: val for k, val in M.VIADUCT.items() if k != "piers"}
        v["piers"] = "see the top-level key piers (kind pier or frame, y0, y1, crosshead)"
        v["railway"] = True
        out["viaduct"] = v
        cnt["viaduct_arches"] = len(M.VIADUCT["arches"])
    if hasattr(M, "FOOTBRIDGE_PIERS"):
        out["footbridge_piers"] = M.FOOTBRIDGE_PIERS
        cnt["footbridge_piers"] = len(M.FOOTBRIDGE_PIERS)
    if hasattr(M, "GALLERY_COLUMNS"):
        out["gallery_columns"] = M.GALLERY_COLUMNS
        cnt["gallery_columns"] = len(M.GALLERY_COLUMNS)
    if hasattr(M, "SUMMIT_GARDEN"):
        cnt["summit_garden"] = len(M.SUMMIT_GARDEN)
        cnt["trench_parapets"] = len(M.TRENCH_PARAPETS)
    if hasattr(M, "RAILWAY_PIECES"):
        cnt["railway_pieces"] = len(M.RAILWAY_PIECES)
    if hasattr(M, "PRIVATE_FROM_Y"):
        l5 = [i for i, q in enumerate(M.SHOPS) if q.get("lap") == 5]
        out["lap5"] = {"programme": M.LAP_PROG[5], "shops": l5,
                       "kinds": sorted(set(M.SHOPS[i]["kind"] for i in l5)),
                       "floors": sorted(set(M.SHOPS[i]["floor"] for i in l5)),
                       "ledges_private_from_y": M.PRIVATE_FROM_Y,
                       "note": "lap 5, the villa lap: its ledges are private villa terraces; its streets carry a few "
                               "pavilions and kiosks of their own (shops with lap 5, indexes into shops)"}
        cnt["lap5_shops"] = len(l5)
    out["_counts"] = cnt
    return out


def write_json(data, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    parts = ["%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"), ensure_ascii=True, allow_nan=False))
             for k, v in data.items()]
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("{\n" + ",\n".join(parts) + "\n}\n")
    os.replace(tmp, path)


def import_model(preset):
    os.environ["SPIRAL2_PRESET"] = preset
    for p in (CONCEPTS, HERE):
        if p not in sys.path:
            sys.path.insert(0, p)
    sys.modules.pop("spiral2_model", None)
    if os.path.normcase(MODEL_DIR) == os.path.normcase(CONCEPTS):
        import spiral2_model as M  # noqa: E402
    else:
        # another model folder (a working copy): load that file by path, so the live model can never be taken
        # by mistake; the kit modules (cam, gk3d, ...) still come from gardens/concepts on sys.path
        import importlib.util
        if MODEL_DIR not in sys.path:
            sys.path.insert(0, MODEL_DIR)
        spec = importlib.util.spec_from_file_location("spiral2_model", MODEL_FILE)
        M = importlib.util.module_from_spec(spec)
        sys.modules["spiral2_model"] = M
        spec.loader.exec_module(M)
    if os.path.normcase(os.path.abspath(M.__file__)) != os.path.normcase(os.path.abspath(MODEL_FILE)):
        raise SystemExit("imported %s, wanted %s" % (M.__file__, MODEL_FILE))
    if M.PRESET != preset:
        raise SystemExit("model reports preset %r, wanted %r" % (M.PRESET, preset))
    return M


def export_one(preset, export_time):
    t0 = time.time()
    M = import_model(preset)
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        ok = M.validate(verbose=True)
    if not ok:
        sys.stdout.write(buf.getvalue())
        print("export %s: REFUSED, the model's validate() failed" % preset)
        return False
    data = build_data(M, export_time, buf.getvalue())
    path = out_path(preset)
    write_json(data, path)
    print("export %s: %s, %d bytes (%.2f MB), %.1f s; %s; open-world layers match: %s"
          % (preset, path, os.path.getsize(path), os.path.getsize(path) / 1e6, time.time() - t0,
             data["about"]["validate"], data["about"]["openworld_layers_match"]))
    sizes = sorted(((len(json.dumps(v, separators=(",", ":"))), k) for k, v in data.items()), reverse=True)
    print("   largest keys: " + ", ".join("%s %.0f kB" % (k, n / 1e3) for n, k in sizes[:6]))
    return True


# ---------------------------------------------------------------------------------------------
# verify: the surface from the JSON alone
# ---------------------------------------------------------------------------------------------
class PlanSurface:
    """the walkable top surface rebuilt from the exported data only (no model import)"""

    G = 20.0                     # plan grid for the lookups (a speed-up only; the rules are the same)

    def __init__(self, data):
        self.d = data
        ff = data["face_frame"]
        self.a_of = ff["a_of_xz"]
        self.r_of = ff["r_of_xz"]
        self.lv = data["levels"]["lv"]
        self.l2 = data["about"]["layers"]["L2"]
        self.rules = data["surface_rules"]
        self.tol = self.rules["tolerance"]
        self.strips = {s["k"]: s for s in data["strips"]}
        self.corners = data["corner_flights"]
        self.bridges = [(h["bridge"]["rect"], h["bridge"]["y"]) for h in data["halls"]]
        self.plinth = data["plinth"]["top"]
        t = self.tol
        # cells: by tier, and per grid square (top rects for the surface, the bottom..top hull for the solid)
        self.top_grid, self.cell_grid = {}, {}
        for c in data["cells"]:
            m = c["m"]
            for key, rc in ((None, c["top"]),
                            ("hull", (min(c["bottom"][0], c["top"][0]), max(c["bottom"][1], c["top"][1]),
                                      min(c["bottom"][2], c["top"][2]), max(c["bottom"][3], c["top"][3])))):
                grid = self.top_grid if key is None else self.cell_grid
                for g in self._squares(rc, t):
                    grid.setdefault((m, g[0], g[1]), []).append(c)
        self.m_desc = sorted({c["m"] for c in data["cells"]}, reverse=True)
        # the extra pieces of the walk structure (after model round 4); none in an older file
        self.pieces = []
        for key in self.rules.get("extra_pieces", []):
            self.pieces.extend(data.get(key, []))
        self.piece_grid = {}
        for p in self.pieces:
            for g in self._squares(p["rect"], t):
                self.piece_grid.setdefault(g, []).append(p)

    def _squares(self, rc, t):
        G = self.G
        for gx in range(int(math.floor((rc[0] - t) / G)), int(math.floor((rc[1] + t) / G)) + 1):
            for gz in range(int(math.floor((rc[2] - t) / G)), int(math.floor((rc[3] + t) / G)) + 1):
                yield gx, gz

    def _sq(self, x, z):
        return int(math.floor(x / self.G)), int(math.floor(z / self.G))

    def _in(self, rc, x, z, t=None):
        t = self.tol if t is None else t
        return rc[0] - t <= x <= rc[1] + t and rc[2] - t <= z <= rc[3] + t

    def _corner(self, x, z):
        """the corner block holding (x, z): (block, a, r, r_in) or None"""
        t = self.tol
        for cf in self.corners:
            f = cf["face"]
            a = self.a_of[f][0] * x + self.a_of[f][1] * z
            r = self.r_of[f][0] * x + self.r_of[f][1] * z
            r_in = self.strips[cf["k"]]["r"][0]
            lo, hi = sorted((cf["r_out"], r_in))
            if cf.get("screened"):
                hi = r_in + self.rules["stair_w"]
            a0, a1 = cf["a"]
            if a0 - t <= a <= a1 + t and lo - t <= r <= hi + t:
                return cf, a, r, r_in
        return None

    @staticmethod
    def piece_top(p, x, z):
        if "axis" in p:                   # a flight (or, after model round 6, a sloped rail)
            rc = p["rect"]
            if p["axis"] == "x":
                u = (x - rc[0]) / max(1e-9, rc[1] - rc[0])
            else:
                u = (z - rc[2]) / max(1e-9, rc[3] - rc[2])
            u = min(1.0, max(0.0, u))
            return p["y_at_lo"] + (p["y_at_hi"] - p["y_at_lo"]) * u
        return p["y1"]

    def pieces_at(self, x, z, t=None):
        for p in self.piece_grid.get(self._sq(x, z), ()):
            if self._in(p["rect"], x, z, t):
                yield p

    def __call__(self, x, z):
        hit = self._corner(x, z)
        if hit is not None:
            cf, a, r, r_in = hit
            a0, a1 = cf["a"]
            y0, y1 = cf["y"]
            if r <= r_in + self.rules["stair_w"]:
                if a <= a0:
                    return y0
                for fl in cf["flights"]:
                    if fl["a"][0] <= a <= fl["a"][1]:
                        return fl["y"][0] + (fl["y"][1] - fl["y"][0]) * (a - fl["a"][0]) / (fl["a"][1] - fl["a"][0])
                for ld in cf["landings"]:
                    if ld["a"][0] <= a <= ld["a"][1]:
                        return ld["y"]
                return y1
            return y0 + (y1 - y0) * min(1.0, (a - a0) / max(1.0, a1 - a0)) + self.rules["planter_raise"]
        for rc, y in self.bridges:
            if self._in(rc, x, z):
                return y
        extra = max((self.piece_top(p, x, z) for p in self.pieces_at(x, z)), default=None)
        cell = None
        gx, gz = self._sq(x, z)
        for m in self.m_desc:
            for c in self.top_grid.get((m, gx, gz), ()):
                if self._in(c["top"], x, z):
                    cell = self.lv[m + 1]
                    break
            if cell is not None:
                break
        if cell is None and self._in(self.plinth, x, z):
            cell = self.l2
        if extra is None:
            return cell
        return extra if cell is None else max(cell, extra)

    def solid_at(self, x, y, z):
        """inside the mass: plinth, tiers (each cell's rect moves linearly from bottom to top: the batter),
        corner flight blocks up to their surface, the listed solids (towers, crown, fins, shoulders, piers,
        columns, the summit garden; a battered solid narrows from rect to rect_top) and the walk pieces"""
        d = self.d
        if d["plinth"]["y0"] <= y <= d["plinth"]["y1"] and self._in(self.plinth, x, z):
            return True
        lv = self.lv
        gx, gz = self._sq(x, z)
        for m in range(len(lv) - 1):
            if lv[m] - 1e-6 <= y <= lv[m + 1] + 1e-6:
                for c in self.cell_grid.get((m, gx, gz), ()):
                    t = (y - c["y0"]) / max(1e-9, c["y1"] - c["y0"])
                    rc = [c["bottom"][i] + (c["top"][i] - c["bottom"][i]) * t for i in range(4)]
                    if rc[0] <= x <= rc[1] and rc[2] <= z <= rc[3]:
                        return True
        hit = self._corner(x, z)
        if hit is not None and hit[0]["y"][0] <= y <= self(x, z):
            return True
        for t in d["solids"]:
            if not (t["y0"] <= y <= t["y1"]):
                continue
            rc = t["rect"]
            if "rect_top" in t:
                k = (y - t["y0"]) / max(1e-9, t["y1"] - t["y0"])
                rc = [t["rect"][i] + (t["rect_top"][i] - t["rect"][i]) * k for i in range(4)]
            if rc[0] <= x <= rc[1] and rc[2] <= z <= rc[3]:
                return True
        for p in self.pieces_at(x, z, 0.0):
            top = self.piece_top(p, x, z)
            bot = top - p["slab"] if "axis" in p else p["y0"]
            if bot - 1e-6 <= y <= top + 1e-6:
                return True
        return False


def verify_one(preset, n_points, seed):
    t0 = time.time()
    path = out_path(preset)
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    surf = PlanSurface(data)                 # built from the JSON only
    M = import_model(preset)                 # the reference
    rng = random.Random(seed)
    fx0, fx1, fz0, fz1 = data["footprint"]["plinth_foot"]
    probe = 0.05

    def near_vertical(x, z):
        ys = [M.surface_y(x + dx, z + dz) for dx in (-probe, 0.0, probe) for dz in (-probe, 0.0, probe)]
        if any(v is None for v in ys):
            return True
        return max(ys) - min(ys) > 0.01 + 0.5 * probe * 2.0    # a jump, not a 24 degree stair slope (0.45 m per m)

    def compare(points):
        r = {"worst": (0.0, None), "flat": (0.0, None), "inout": 0, "edge": 0, "hit": 0, "n": len(points)}
        for x, z in points:
            a, b = M.surface_y(x, z), surf(x, z)
            if a is None or b is None:
                if (a is None) != (b is None):
                    r["inout"] += 1
                    r["worst"] = (float("inf"), (x, z, a, b))
                continue
            r["hit"] += 1
            dd = abs(a - b)
            if dd > r["worst"][0]:
                r["worst"] = (dd, (x, z, a, b))
            if dd > 0.01 and near_vertical(x, z):
                r["edge"] += 1
                continue
            if dd > r["flat"][0]:
                r["flat"] = (dd, (x, z, a, b))
        return r

    # the main sample: uniform over the plinth's foot
    main = compare([(rng.uniform(fx0, fx1), rng.uniform(fz0, fz1)) for _ in range(n_points)])
    # an extra sample on the parts that are not flat cell tops: the corner flight blocks and the hall bridges
    rects = [cf["block_rect"] for cf in data["corner_flights"]] + [h["bridge"]["rect"] for h in data["halls"]]
    area = [max(1e-6, (r[1] - r[0]) * (r[3] - r[2])) for r in rects]
    extra_pts = []
    for _ in range(max(1, n_points // 4)):
        rc = rng.choices(rects, weights=area)[0]
        extra_pts.append((rng.uniform(rc[0], rc[1]), rng.uniform(rc[2], rc[3])))
    extra = compare(extra_pts)
    worst, worst_flat, n_none_mismatch, n_edge, n_hit = main["worst"], main["flat"], main["inout"], main["edge"], main["hit"]
    # the solid in 3D: inside / outside at random points from the plinth's bottom to above the crown
    y_lo = data["plinth"]["y0"]
    y_hi = max(640.0, max(t["y1"] for t in data["solids"]) + 5.0)
    s_in = s_diff = s_far = 0
    for _ in range(n_points):
        x, y, z = rng.uniform(fx0, fx1), rng.uniform(y_lo, y_hi), rng.uniform(fz0, fz1)
        a, b = M._solid_at(x, y, z), surf.solid_at(x, y, z)
        s_in += a
        if a != b:
            s_diff += 1
            e = 0.01
            near = any(M._solid_at(x + dx, y + dy, z + dz) != a
                       for dx, dy, dz in ((e, 0, 0), (-e, 0, 0), (0, e, 0), (0, -e, 0), (0, 0, e), (0, 0, -e)))
            if not near:
                s_far += 1
    # after model round 4: band and well stairs, new tables, the mutation test (absent from an older file)
    r4 = _verify_round45(data, surf, M, rng, max(1, n_points // 4), compare, near_vertical) \
        if "band_pieces" in data else None
    # counts: the data against the model
    c = data["counts"]
    model_counts = {
        "cells": len(M.CELLS), "flights": sum(s["flights"] for s in M.STAIRS), "bands": len(M.BAND_RUNS),
        "halls": len(M.HALLS), "lifts": len(M.LIFTS), "shops": len(M.SHOPS),
        "homes": sum(h["count"] for h in M.HOMES), "stair_groups": len(M.STAIRS), "exposed": len(M.EXPOSED),
        "ledges": len(M.LEDGES)}
    data_counts = {
        "cells": len(data["cells"]), "flights": sum(s["flights"] for s in data["stairs"]),
        "bands": len(data["bands"]["runs"]), "halls": len(data["halls"]), "lifts": len(data["lifts"]),
        "shops": len(data["shops"]), "homes": sum(h["count"] for h in data["homes"]),
        "stair_groups": len(data["stairs"]), "exposed": len(data["exposed"]), "ledges": len(data["ledges"])}
    count_bad = [k for k in model_counts if model_counts[k] != data_counts[k] or c.get(k, data_counts[k]) != data_counts[k]]
    # corner flights: the explicit flights end at the street's level part (a_level) and height. The model rounds
    # run_per_flight to 1 mm and length to 1 cm, so a long block can end up to n_flights x 0.5 mm + 5 mm off
    # a_level (1.4 cm on the 24-flight Market Stair): allowed up to 2 cm and reported
    cf_bad, cf_gap = [], (0.0, None)
    for cf in data["corner_flights"]:
        s = M.STRIPS[cf["k"]]
        last = cf["flights"][-1]
        gap = abs(last["a"][1] - s["a_level"])
        if gap > cf_gap[0]:
            cf_gap = (gap, cf["k"])
        if gap > 0.02 or abs(last["y"][1] - s["flight"]["y1"]) > 0.01 or \
                len(cf["flights"]) != s["stair"]["flights"]:
            cf_bad.append(cf["k"])
    same_model = data["about"]["model_sha256"] == hashlib.sha256(open(MODEL_FILE, "rb").read()).hexdigest()
    ok = (n_none_mismatch == 0 and worst_flat[0] < 0.01 and extra["inout"] == 0 and extra["flat"][0] < 0.01 and
          s_far == 0 and not count_bad and not cf_bad and same_model and (r4 is None or r4["ok"]))
    print("verify %s: %d points (seed %d) over the foot %s; %d on the solid, %d both outside" %
          (preset, n_points, seed, [round(v, 2) for v in (fx0, fx1, fz0, fz1)], n_hit, n_points - n_hit - n_none_mismatch))
    print("   inside/outside disagreements: %d" % n_none_mismatch)
    w = worst[1]
    print("   largest difference anywhere: %.6f m%s" % (worst[0], "" if w is None else
          " at x %.3f z %.3f (model %s, data %s)" % (w[0], w[1], w[2], w[3])))
    w = worst_flat[1]
    print("   largest difference away from vertical faces: %.6f m%s (target < 0.01)" % (worst_flat[0], "" if w is None else
          " at x %.3f z %.3f (model %.4f, data %.4f)" % (w[0], w[1], w[2], w[3])))
    print("   points over 1 cm that sit within %.2f m of a vertical face: %d" % (probe, n_edge))
    w = extra["flat"][1]
    print("   extra sample, %d points on the corner flight blocks and hall bridges: %d on the solid, in/out "
          "disagreements %d, largest difference %.6f m, away from vertical faces %.6f m%s, near faces %d"
          % (extra["n"], extra["hit"], extra["inout"], extra["worst"][0], extra["flat"][0],
             "" if w is None else " at x %.3f z %.3f (model %.4f, data %.4f)" % (w[0], w[1], w[2], w[3]), extra["edge"]))
    print("   solid in 3D, %d points (y %.0f..%.0f): %d inside; inside/outside disagreements %d, of them more "
          "than 1 cm from a face %d" % (n_points, y_lo, y_hi, s_in, s_diff, s_far))
    print("   counts (model = data): %s%s" % (", ".join("%s %d" % (k, model_counts[k]) for k in model_counts),
                                              "" if not count_bad else "  MISMATCH %s" % count_bad))
    print("   corner flights end at the street's level part (largest gap %.4f m, corner %s; allowed 0.02): %s"
          % (cf_gap[0], cf_gap[1], "OK" if not cf_bad else "FAIL %s" % cf_bad))
    if r4 is not None:
        for line in r4["lines"]:
            print("   " + line)
    print("   model file unchanged since export (sha256): %s" % ("yes" if same_model else "NO, re-export"))
    print("verify %s: %s (%.1f s)" % (preset, "OK" if ok else "FAILED", time.time() - t0))
    return ok


def _verify_round45(data, surf, M, rng, n, compare, near_vertical):
    """the walk structure of model round 4 and the tables of round 5, checked against the model:
    a weighted sample on the band and well stairs (surface and solid), the counts of the new tables, the
    railway switch, the walk graph, and a mutation (one band landing raised 0.3 m in memory must be flagged)"""
    lines, ok = [], True
    # 1. the sample: every band flight and landing (the solid pieces and the rock treads) and every well piece
    pcs = [p for p in data["band_pieces"] if p["kind"] in ("flight", "landing")]
    pcs += [p for b in data["band_stairs"] for p in b["layout"]["rock_pieces"] if p["kind"] in ("flight", "landing")]
    pcs += [p for p in data.get("well_pieces", []) if p["kind"] in ("flight", "landing")]
    area = [max(1e-6, (p["rect"][1] - p["rect"][0]) * (p["rect"][3] - p["rect"][2])) for p in pcs]
    pts, kinds = [], {}
    for _ in range(n):
        p = rng.choices(pcs, weights=area)[0]
        rc = p["rect"]
        pts.append((rng.uniform(rc[0], rc[1]), rng.uniform(rc[2], rc[3])))
        k = ("well " if "hall" in p else "band ") + p["kind"] + (" (rock)" if p.get("on_rock") else "")
        kinds[k] = kinds.get(k, 0) + 1
    r = compare(pts)
    w = r["flat"][1]
    good = r["inout"] == 0 and r["flat"][0] < 0.01
    ok &= good
    lines.append("stair sample, %d points weighted by area on %d band and well flights and landings (%s): %d on the "
                 "solid, in/out disagreements %d, largest difference %.6f m, away from vertical faces %.6f m%s, near "
                 "faces %d: %s" % (r["n"], len(pcs), ", ".join("%s %d" % kv for kv in sorted(kinds.items())), r["hit"],
                                   r["inout"], r["worst"][0], r["flat"][0],
                                   "" if w is None else " at x %.3f z %.3f (model %.4f, data %.4f)" % w,
                                   r["edge"], "OK" if good else "FAIL"))
    # the same points in 3D: from 3 m under the stair line to 6 m over it (slab, soffit, headroom, walls)
    s_diff = s_far = s_in = 0
    far_at = None
    for x, z in pts:
        top = M.surface_y(x, z)
        if top is None:
            continue
        y = rng.uniform(top - 3.0, top + 6.0)
        a, b = M._solid_at(x, y, z), surf.solid_at(x, y, z)
        s_in += a
        if a != b:
            s_diff += 1
            e = 0.01
            if not any(M._solid_at(x + dx, y + dy, z + dz) != a
                       for dx, dy, dz in ((e, 0, 0), (-e, 0, 0), (0, e, 0), (0, -e, 0), (0, 0, e), (0, 0, -e))):
                s_far += 1
                far_at = (x, y, z, a, b)
    ok &= s_far == 0
    lines.append("stair sample in 3D (y from 3 m under to 6 m over the stair line): %d inside; disagreements %d, of "
                 "them more than 1 cm from a face %d%s: %s"
                 % (s_in, s_diff, s_far, "" if far_at is None else " (first at x %.3f y %.3f z %.3f, model %s, data %s)"
                    % far_at, "OK" if s_far == 0 else "FAIL"))
    # 2. counts of the new tables: model = data = counts
    mc = {"band_stairs": len(M.BAND_RUNS), "band_pieces": len(M.BAND_PIECES), "well_pieces": len(M.WELL_PIECES),
          "columns": len(M.COLUMNS), "lintels": len(M.LINTELS), "court_bridges": len(M.COURT_BRIDGES),
          "band_parapets": len(M.BAND_PARAPETS), "public_runs": len(M.PUBLIC_RUNS),
          "walk_edges": len(M.WALK_EDGES), "piers": len(M.PIERS)}
    if hasattr(M, "RAIL_PIECES"):
        mc["rail_pieces"] = len(M.RAIL_PIECES)
    dc = {"band_stairs": len(data["band_stairs"]), "band_pieces": len(data["band_pieces"]),
          "well_pieces": len(data["well_pieces"]), "columns": len(data["columns"]), "lintels": len(data["lintels"]),
          "court_bridges": len(data["court_bridges"]), "band_parapets": len(data["band_parapets"]),
          "public_runs": len(data["public_runs"]), "walk_edges": len(data["walk_graph"]["edges"]),
          "piers": len(data["piers"])}
    if "rail_pieces" in mc:
        dc["rail_pieces"] = len(data.get("rail_pieces", []))
    for name, key, dkey in (("RAILWAY_PIECES", "railway_pieces", None), ("FOOTBRIDGE_PIERS", "footbridge_piers", None),
                            ("GALLERY_COLUMNS", "gallery_columns", None), ("SUMMIT_GARDEN", "summit_garden", None),
                            ("TRENCH_PARAPETS", "trench_parapets", None)):
        if hasattr(M, name):
            mc[key] = len(getattr(M, name))
    if "railway_pieces" in mc:
        dc["railway_pieces"] = len(data["railway"]["pieces"])
    if "footbridge_piers" in mc:
        dc["footbridge_piers"] = len(data["footbridge_piers"])
    if "gallery_columns" in mc:
        dc["gallery_columns"] = len(data["gallery_columns"])
    if "summit_garden" in mc:
        dc["summit_garden"] = len(data["crown"]["summit_garden"])
        dc["trench_parapets"] = len(data["crown"]["trench_parapets"])
    if hasattr(M, "VIADUCT"):
        mc["viaduct_arches"] = len(M.VIADUCT["arches"])
        dc["viaduct_arches"] = len(data["viaduct"]["arches"])
    # every listed solid of the model is in solids (piers, gallery columns, the summit garden, trench parapets)
    mc["solids"], dc["solids"] = len(M.SOLIDS), len(data["solids"])
    cnt = data["counts"]
    bad = [k for k in mc if mc[k] != dc.get(k) or (k in cnt and cnt[k] != dc.get(k))]
    pieces_n = sum(b["layout"]["piece_count"] for b in data["band_stairs"])
    if pieces_n != len(data["band_pieces"]):
        bad.append("band_stairs piece_count %d != band_pieces %d" % (pieces_n, len(data["band_pieces"])))
    ok &= not bad
    lines.append("new tables (model = data): %s%s" % (", ".join("%s %d" % (k, mc[k]) for k in mc),
                                                     "" if not bad else "  MISMATCH %s" % bad))
    # 3. the railway switch and the walk graph
    rw = data["railway"]
    rw_ok = rw.get("default") is False and rw.get("on") == bool(getattr(M, "RAILWAY", rw.get("on"))) and \
        all("data_path" in q or "path" not in q for q in rw["pieces"])
    wg = data["walk_graph"]
    wg_ok = wg["unreached"] == [] and wg["lifts"] == "off" and wg["railway"] == "off" and \
        set(wg["targets"]) <= set(wg["reached"]) and set(data["public_runs"]) <= set(wg["reached"])
    pub = {L["id"] for L in data["ledges"] if L.get("public")}
    wg_ok &= pub == set(data["public_runs"])
    ok &= rw_ok and wg_ok
    lines.append("railway: default %s, exported with on = %s, %d railway-only pieces: %s; walk graph from %s (lifts %s, "
                 "railway %s): %d edges, %d of %d targets reached, %d public runs all reached, unreached %s: %s"
                 % (rw.get("default"), rw.get("on"), len(rw["pieces"]), "OK" if rw_ok else "FAIL", wg["start"],
                    wg["lifts"], wg["railway"], len(wg["edges"]), len(set(wg["targets"]) & set(wg["reached"])),
                    len(wg["targets"]), len(data["public_runs"]), wg["unreached"], "OK" if wg_ok else "FAIL"))
    # 4. mutation: raise one band landing by 0.3 m in a copy of the data; the comparison must flag it
    cand = [i for i, p in enumerate(data["band_pieces"]) if p["kind"] == "landing" and p.get("role") == "ledge"] or \
        [i for i, p in enumerate(data["band_pieces"]) if p["kind"] == "landing"]
    i = cand[len(cand) // 2]
    bad_data = json.loads(json.dumps(data))
    lp = bad_data["band_pieces"][i]
    lp["y0"] += 0.3
    lp["y1"] += 0.3
    bad_surf = PlanSurface(bad_data)
    rc = lp["rect"]
    flagged = flagged3 = clean = tested = 0
    mrng = random.Random(7)
    for _ in range(200):
        x, z = mrng.uniform(rc[0] + 0.05, rc[1] - 0.05), mrng.uniform(rc[2] + 0.05, rc[3] - 0.05)
        ym = M.surface_y(x, z)
        if ym is None:
            continue
        tested += 1
        clean += abs(surf(x, z) - ym) < 0.01
        flagged += abs(bad_surf(x, z) - ym) >= 0.01 and not near_vertical(x, z)
        flagged3 += M._solid_at(x, ym + 0.15, z) != bad_surf.solid_at(x, ym + 0.15, z)
    mut_ok = flagged > 0 and flagged3 > 0 and tested > 0 and clean == tested
    ok &= mut_ok
    p0 = data["band_pieces"][i]
    lines.append("mutation: band landing %d (%s, band %s, m %s, rect %s, y1 %.4f) raised 0.3 m in memory: the surface "
                 "comparison flags %d of %d points on it (the true data matches at %d), the 3D solid 15 cm over the "
                 "true landing flags %d: %s" % (i, p0.get("role"), p0.get("band"), p0.get("m"),
                                                [round(v, 2) for v in p0["rect"]], p0["y1"], flagged, tested, clean, flagged3,
                                                "caught" if mut_ok else "NOT CAUGHT"))
    return {"ok": ok, "lines": lines}


# ---------------------------------------------------------------------------------------------
def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--preset", required=True, choices=PRESETS + ("all",))
    ap.add_argument("--verify", action="store_true", help="export, then verify")
    ap.add_argument("--verify-only", action="store_true", help="verify the file on disk, do not export")
    ap.add_argument("--time", default=None, help="export time to record (default: the clock)")
    ap.add_argument("--points", type=int, default=20000)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--model-dir", default=None, help="folder of the spiral2_model.py to export (default "
                    "gardens/concepts)")
    ap.add_argument("--out-dir", default=None, help="folder to write and verify plan_PRESET.json in (default "
                    "gardens/data)")
    ap.add_argument("--no-game", action="store_true", help="do not run plan_game.run after an export")
    a = ap.parse_args(argv)
    configure(a.model_dir, a.out_dir)
    when = a.time or _dt.datetime.now().astimezone().isoformat(timespec="seconds")
    if a.preset == "all":
        rc = 0
        for p in PRESETS:
            cmd = [sys.executable, os.path.abspath(__file__), "--preset", p, "--time", when,
                   "--points", str(a.points), "--seed", str(a.seed)]
            if a.verify:
                cmd.append("--verify")
            if a.verify_only:
                cmd.append("--verify-only")
            if a.model_dir:
                cmd += ["--model-dir", a.model_dir]
            if a.out_dir:
                cmd += ["--out-dir", a.out_dir]
            if a.no_game:
                cmd.append("--no-game")
            rc |= subprocess.run(cmd).returncode
        return rc
    ok = game_ok = True
    if not a.verify_only:
        ok = export_one(a.preset, when)
        if ok and not a.no_game:
            game_ok = game_hook(a.preset, a.verify)
    if ok and (a.verify or a.verify_only):
        ok = verify_one(a.preset, a.points, a.seed)
    return 0 if (ok and game_ok) else 1


def game_hook(preset, verify):
    """HOOK for the game side: after an export, gardens/tools/plan_game.py (written by the game builders) adds its
    derived tables under the key "game" in the same file. It is called only if that file exists and offers
    run(preset, verify=..., data_dir=...); otherwise this says so and the export stands alone."""
    path = os.path.join(HERE, "plan_game.py")
    if not os.path.exists(path):
        print("game hook: %s does not exist; nothing added under \"game\"" % _rel(path))
        return True
    if HERE not in sys.path:
        sys.path.insert(0, HERE)
    try:
        import plan_game  # noqa: E402
    except Exception as ex:                                  # noqa: BLE001
        print("game hook: could not import plan_game: %s" % ex)
        return False
    run = getattr(plan_game, "run", None)
    if not callable(run):
        print("game hook: plan_game has no run(); nothing added under \"game\"")
        return True
    try:
        ok = bool(run(preset, verify=verify, data_dir=DATA_DIR))
    except Exception as ex:                                  # noqa: BLE001
        import traceback
        traceback.print_exc()
        print("game hook: plan_game.run(%r) raised %s: %s" % (preset, type(ex).__name__, ex))
        return False
    print("game hook: plan_game.run(%r, verify=%s, data_dir=%s): %s" % (preset, verify, _rel(DATA_DIR),
                                                                         "OK" if ok else "FAILED"))
    return ok


if __name__ == "__main__":
    sys.exit(main())
