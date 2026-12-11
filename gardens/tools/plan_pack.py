#!/usr/bin/env python3
"""plan_pack.py -- the packed form of THE GARDENS plan data (gardens/DESIGN.md 15.2).

    python gardens/tools/plan_pack.py --preset mid|compact|broad|all [--data-dir DIR] [--verify]
    python gardens/tools/plan_pack.py --preset mid --verify-only      (check an existing pack, write nothing)

    from plan_pack import run;  run("mid", data_dir=None, verify=False)  -> bool

It reads DIR/plan_PRESET.json (the full file, with its "game" key) and writes beside it
  DIR/plan_PRESET.pack.json   the full file without the packed tables, plus the header "pack"
  DIR/plan_PRESET.bin         the packed tables as rows of little-endian float32
The full file stays on disk: it is the source the Python checks read. gardens/plan.gd reads the pack
when it is there and fresh, else the full file. Pure Python; it never starts Godot.

WHAT IS PACKED. A list of objects at the top level or under "game" is packed when its records are flat
(every value a number, a bool, a text, null, or a list of fixed shape of numbers and texts) and when it
is one of ALWAYS (cells, band_pieces, well_pieces, game.barriers) or its JSON text is over MIN_BYTES,
and it is not one of KEEP_JSON (ledges: the kits read them as Dictionaries in workers). Everything else
(irregular or small) stays JSON. The tool prints why a large table stays JSON.

THE ROW LAYOUT (one header entry per packed table, pack.tables[i]):
  key      "cells", or "game.barriers" for a table under "game"
  path     ["cells"] or ["game", "barriers"]
  rows     number of records;  width  float32 columns per row
  offset   byte offset of the first row in the .bin;  bytes  rows * width * 4
  fields   in column order: {name, col, n, shape, types, legend, absent, dp, derived?}
           col     first column of the field; n columns (product of shape; 1 for a scalar)
           shape   [] for a scalar, [4] for a rect, [4, 3] for four points (row-major)
           types   one letter per column: f float, i integer, b bool (0 / 1), s text (a code into legend)
           legend  the texts of the field's s columns, code k = legend[k] (absent when the field has none)
           absent  what an empty column means: "missing" (the key is not in the record), "null" (the
                   key holds null) or "" (never empty). Empty is NaN for f, i, b and -1 for s.
           dp      the decimals the JSON values of an f column carry (0..6); a reader rounds to them to
                   get the JSON value back exactly
           derived a column made here, not in the JSON: {"from": "skip", "bits": "bnsew"} = bit k set
                   when the text of "from" holds letter k (b 1, n 2, s 4, e 8, w 16)
The .bin starts with MAGIC (8 bytes) and the 8-byte token pack.bin_token (hex); every table starts on a
16-byte boundary.

FRESHNESS. pack.source = {file, bytes, probes: [{at, len, text}]}: the full file's size and exact byte
ranges (its "about" and its "game.about", which hold the export time, the model's sha256 and plan_game's
stamp). The pack is fresh when the full file still has that size and those bytes there, and when the .bin
has pack.bin_bytes bytes, MAGIC and pack.bin_token. Re-run this tool after every export or plan_game run.

--verify reads the pack back and proves it holds the full file's content: every packed record row for row
(floats within float32 rounding, the largest difference printed; texts back from their codes; ints, bools,
missing keys and nulls exact), every unpacked key equal, and the probes fresh.
Writes are atomic: a temporary file, then os.replace (the .bin first, the header last).
"""
from __future__ import annotations

import argparse
import json
import math
import os
import secrets
import sys
import time
from array import array

HERE = os.path.dirname(os.path.abspath(__file__))
GARDENS = os.path.dirname(HERE)
DATA_DIR = os.path.join(GARDENS, "data")
PRESETS = ("compact", "mid", "broad")

PACK_FORMAT = 1
MAGIC = b"GDNPACK1"
ALIGN = 16
MIN_BYTES = 100_000             # a flat table whose JSON text is longer than this is packed
ALWAYS = ("cells", "band_pieces", "well_pieces", "game.barriers")
# never packed, whatever their size: the kits read these as Dictionaries in worker threads
# (Plan.items_d / by_id_d / owned_d), where a packed table would be turned back into Dictionaries on
# every call
KEEP_JSON = ("ledges",)
DERIVED = {"skip": ("skip_mask", "bnsew")}     # text field -> (bit mask column, its letters in bit order)
MAX_DP = 6
INT_EXACT = 1 << 24             # float32 holds every integer below this exactly
NAN = float("nan")


# ------------------------------------------------------------------------------------------------
# schema

def _leaf_type(x):
    if isinstance(x, bool):
        return "b"
    if isinstance(x, int):
        return "i"
    if isinstance(x, float):
        return "f"
    if isinstance(x, str):
        return "s"
    return None


def _flatten(v):
    """(shape, leaves) of a scalar or a list of fixed shape; (None, why) when ragged or nested objects."""
    if not isinstance(v, list):
        if isinstance(v, dict):
            return None, "an object"
        return (), [v]
    if not v:
        return (0,), []
    subs = [_flatten(x) for x in v]
    for s, l in subs:
        if s is None:
            return None, l
    shape0 = subs[0][0]
    if any(s != shape0 for s, _ in subs):
        return None, "lists of different shapes"
    leaves = []
    for _, l in subs:
        leaves.extend(l)
    return (len(v),) + shape0, leaves


def _decimals(v):
    for d in range(MAX_DP + 1):
        if abs(round(v, d) - v) <= 1e-9 * max(1.0, abs(v)):
            return d
    return MAX_DP


def infer(records):
    """(fields, None) for a packable list of records, else (None, why)."""
    if not isinstance(records, list) or not records:
        return None, "empty or not a list"
    if not all(isinstance(r, dict) for r in records):
        return None, "not a list of objects"
    order, info = [], {}
    for r in records:
        for k, v in r.items():
            f = info.get(k)
            if f is None:
                f = info[k] = {"shape": None, "types": None, "present": 0, "null": 0, "dp": 0}
                order.append(k)
            f["present"] += 1
            if v is None:
                f["null"] += 1
                continue
            shape, leaves = _flatten(v)
            if shape is None:
                return None, "field %s: %s" % (k, leaves)
            if f["shape"] is None:
                f["shape"] = shape
                f["types"] = [None] * len(leaves)
            elif f["shape"] != shape:
                return None, "field %s: lists of different shapes %s and %s" % (k, f["shape"], shape)
            for j, x in enumerate(leaves):
                t = _leaf_type(x)
                if t is None:
                    return None, "field %s: a null inside a list" % k
                t0 = f["types"][j]
                if t0 is None or t0 == t:
                    f["types"][j] = t
                elif {t0, t} == {"i", "f"}:
                    f["types"][j] = "f"
                else:
                    return None, "field %s: mixed %s and %s" % (k, t0, t)
                if t == "i" and abs(x) >= INT_EXACT:
                    return None, "field %s: integer %d too large for float32" % (k, x)
                if t == "f":
                    if not math.isfinite(x):
                        return None, "field %s: a value that is not finite" % k
                    f["dp"] = max(f["dp"], _decimals(x))
    n = len(records)
    fields, col = [], 0
    for k in order:
        f = info[k]
        missing = f["present"] < n
        if missing and f["null"]:
            return None, "field %s: both missing and null in different records" % k
        shape = f["shape"] if f["shape"] is not None else ()
        types = f["types"] if f["types"] is not None else ["f"]
        types = [t or "f" for t in types]
        width = len(types)
        if width == 0 and (missing or f["null"]):
            return None, "field %s: an empty list that is also missing or null" % k
        fd = {"name": k, "col": col, "n": width, "shape": list(shape), "types": types,
              "absent": "missing" if missing else ("null" if f["null"] else ""),
              "dp": f["dp"] if "f" in types else 0}
        if "s" in types:
            fd["legend"] = []
        fields.append(fd)
        col += width
    for fd in list(fields):
        dv = DERIVED.get(fd["name"])
        if dv and fd["shape"] == [] and fd["types"] == ["s"]:
            fields.append({"name": dv[0], "col": col, "n": 1, "shape": [], "types": ["i"],
                           "absent": fd["absent"], "dp": 0, "derived": {"from": fd["name"], "bits": dv[1]}})
            col += 1
    return fields, None


def width_of(fields):
    return sum(f["n"] for f in fields)


def encode(records, fields):
    """The rows as an array('f'), filling the legends of the fields in place."""
    w = width_of(fields)
    out = array("f", [NAN]) * (w * len(records))
    codes = {f["name"]: {} for f in fields if "legend" in f}
    for i, r in enumerate(records):
        base = i * w
        for f in fields:
            c0 = base + f["col"]
            dv = f.get("derived")
            if dv:
                t = r.get(dv["from"])
                if isinstance(t, str):
                    out[c0] = float(sum(1 << k for k, ch in enumerate(dv["bits"]) if ch in t))
                continue
            name = f["name"]
            if name not in r or r[name] is None:
                for j, t in enumerate(f["types"]):
                    out[c0 + j] = -1.0 if t == "s" else NAN
                continue
            _, leaves = _flatten(r[name])
            for j, x in enumerate(leaves):
                if f["types"][j] == "s":
                    cd = codes[name]
                    if x not in cd:
                        cd[x] = len(f["legend"])
                        f["legend"].append(x)
                    out[c0 + j] = float(cd[x])
                else:
                    out[c0 + j] = float(x)
    if sys.byteorder != "little":
        out.byteswap()
    return out


def _unflatten(leaves, shape):
    if not shape:
        return leaves[0]
    if len(shape) == 1:
        return list(leaves)
    step = len(leaves) // shape[0] if shape[0] else 0
    return [_unflatten(leaves[k * step:(k + 1) * step], shape[1:]) for k in range(shape[0])]


def decode(buf, rows, fields, snap=True):
    """The records back from an array('f') (in host order). snap: round floats to their dp, as a reader
    that wants the JSON values does; ints come back as int, bools as bool."""
    w = width_of(fields)
    out = []
    for i in range(rows):
        base = i * w
        rec = {}
        for f in fields:
            if f.get("derived"):
                continue
            c0 = base + f["col"]
            vals = [buf[c0 + j] for j in range(f["n"])]
            empty = (vals[0] == -1.0) if f["types"][0] == "s" else math.isnan(vals[0]) if vals else False
            if f["n"] and empty:
                if f["absent"] == "null":
                    rec[f["name"]] = None
                if f["absent"]:
                    continue
            leaves = []
            for j, v in enumerate(vals):
                t = f["types"][j]
                if t == "s":
                    leaves.append(f["legend"][int(v)])
                elif t == "i":
                    leaves.append(int(v))
                elif t == "b":
                    leaves.append(v != 0.0)
                else:
                    leaves.append(round(v, f["dp"]) if snap else v)
            rec[f["name"]] = _unflatten(leaves, f["shape"]) if f["shape"] != [0] else []
        out.append(rec)
    return out


# ------------------------------------------------------------------------------------------------
# the source file: top-level value spans (for the freshness probes)

def _spans(text, start):
    """{key: (start, end)} of the members of the JSON object whose "{" is at text[start]."""
    dec = json.JSONDecoder()
    out = {}
    i = start + 1
    n = len(text)
    ws = " \t\r\n"
    while i < n:
        while text[i] in ws:
            i += 1
        if text[i] == "}":
            break
        if text[i] == ",":
            i += 1
            continue
        key, i = dec.raw_decode(text, i)
        while text[i] in ws:
            i += 1
        i += 1                              # the colon
        while text[i] in ws:
            i += 1
        _, end = dec.raw_decode(text, i)
        out[key] = (i, end)
        i = end
    return out


def probes_of(raw):
    """Exact byte ranges of the full file that a reader compares to see that the pack is fresh."""
    text = raw.decode("utf-8")
    top = _spans(text, text.index("{"))
    out = []

    def add(a, b):
        at = len(text[:a].encode("utf-8"))
        seg = text[a:b]
        out.append({"at": at, "len": len(seg.encode("utf-8")), "text": seg})

    if "about" in top:
        add(*top["about"])
    if "game" in top:
        g0, _ = top["game"]
        gs = _spans(text, g0)
        if "about" in gs:
            add(*gs["about"])
    return out


# ------------------------------------------------------------------------------------------------
# the run

def _paths(data, preset):
    d = data or DATA_DIR
    return (os.path.join(d, "plan_%s.json" % preset), os.path.join(d, "plan_%s.pack.json" % preset),
            os.path.join(d, "plan_%s.bin" % preset))


def _candidates(full):
    """[(key, path, records)] of every list of objects at the top level and under "game"."""
    out = []
    for k, v in full.items():
        if isinstance(v, list) and v and isinstance(v[0], dict):
            out.append((k, [k], v))
    g = full.get("game")
    if isinstance(g, dict):
        for k, v in g.items():
            if isinstance(v, list) and v and isinstance(v[0], dict):
                out.append(("game." + k, ["game", k], v))
    return out


def _atomic(path, blob):
    tmp = path + ".tmp%d" % os.getpid()
    with open(tmp, "wb") as fh:
        fh.write(blob)
        fh.flush()
        os.fsync(fh.fileno())
    os.replace(tmp, path)


def pack(preset, data_dir=None, out=print):
    src, pj, pb = _paths(data_dir, preset)
    if not os.path.exists(src):
        out("[pack] %s: %s is missing" % (preset, src))
        return False
    t0 = time.time()
    with open(src, "rb") as fh:
        raw = fh.read()
    full = json.loads(raw.decode("utf-8"))
    tables, blobs, offset = [], [], len(MAGIC) + 8
    rest = json.loads(raw.decode("utf-8"))        # a second copy: the packed tables are removed from it
    for key, path, recs in _candidates(full):
        size = len(json.dumps(recs, separators=(",", ":")))
        if key in KEEP_JSON or (key not in ALWAYS and size <= MIN_BYTES):
            if size > MIN_BYTES:
                out("[pack] %s: %s stays JSON (%d kB): read as Dictionaries by the kits" % (preset, key, size // 1000))
            continue
        fields, why = infer(recs)
        if fields is None:
            out("[pack] %s: %s stays JSON (%d kB): %s" % (preset, key, size // 1000, why))
            continue
        buf = encode(recs, fields)
        pad = (-offset) % ALIGN
        if pad:
            blobs.append(b"\0" * pad)
            offset += pad
        blob = buf.tobytes()
        tables.append({"key": key, "path": path, "rows": len(recs), "width": width_of(fields),
                       "offset": offset, "bytes": len(blob), "json_bytes": size, "fields": fields})
        blobs.append(blob)
        offset += len(blob)
        if len(path) == 1:
            del rest[path[0]]
        else:
            del rest[path[0]][path[1]]
    token = secrets.token_bytes(8)
    bin_blob = MAGIC + token + b"".join(blobs)
    header = {
        "format": PACK_FORMAT, "tool": "gardens/tools/plan_pack.py",
        "made": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
        "bin": os.path.basename(pb), "bin_bytes": len(bin_blob), "bin_token": token.hex(),
        "magic": MAGIC.decode("ascii"), "dtype": "float32", "endian": "little", "align": ALIGN,
        "source": {"file": os.path.basename(src), "bytes": len(raw), "probes": probes_of(raw)},
        "tables": tables,
    }
    doc = {"pack": header}
    doc.update(rest)
    text = json.dumps(doc, separators=(",", ":"), ensure_ascii=False)
    _atomic(pb, bin_blob)
    _atomic(pj, text.encode("utf-8"))
    out("[pack] %s: %d tables packed into %s (%d bytes) and %s (%d bytes) from %s (%d bytes) in %.1f s" % (
        preset, len(tables), os.path.basename(pb), len(bin_blob), os.path.basename(pj), len(text.encode("utf-8")),
        os.path.basename(src), len(raw), time.time() - t0))
    for t in tables:
        out("[pack] %s:   %-16s %6d rows x %2d floats = %8d bytes (JSON %8d): %s" % (
            preset, t["key"], t["rows"], t["width"], t["bytes"], t["json_bytes"],
            ", ".join("%s%s" % (f["name"], "" if f["n"] == 1 else "[%d]" % f["n"]) for f in t["fields"])))
    return True


def _same(a, b, path, diffs, maxd):
    """Deep compare; floats against floats within float32 rounding (largest difference into maxd)."""
    if isinstance(a, bool) or isinstance(b, bool):
        if a is not b:
            diffs.append("%s: %r != %r" % (path, a, b))
        return
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        d = abs(float(a) - float(b))
        tol = max(1e-7, abs(float(b)) * 1.2e-7)
        if d > maxd[0]:
            maxd[0] = d
            maxd[1] = path
        if d > tol:
            diffs.append("%s: %r != %r" % (path, a, b))
        return
    if isinstance(a, dict) and isinstance(b, dict):
        if set(a) != set(b):
            diffs.append("%s: keys %s != %s" % (path, sorted(set(a) ^ set(b))[:6], ""))
            return
        for k in a:
            _same(a[k], b[k], path + "." + str(k), diffs, maxd)
        return
    if isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            diffs.append("%s: length %d != %d" % (path, len(a), len(b)))
            return
        for i, (x, y) in enumerate(zip(a, b)):
            _same(x, y, "%s[%d]" % (path, i), diffs, maxd)
        return
    if a != b:
        diffs.append("%s: %r != %r" % (path, a, b))


def verify_pack(preset, data_dir=None, out=print):
    src, pj, pb = _paths(data_dir, preset)
    for p in (src, pj, pb):
        if not os.path.exists(p):
            out("[pack] verify %s: %s is missing" % (preset, p))
            return False
    with open(src, "rb") as fh:
        raw = fh.read()
    full = json.loads(raw.decode("utf-8"))
    with open(pj, "rb") as fh:
        doc = json.loads(fh.read().decode("utf-8"))
    with open(pb, "rb") as fh:
        blob = fh.read()
    h = doc.pop("pack", None)
    ok = True
    if not isinstance(h, dict) or h.get("format") != PACK_FORMAT:
        out("[pack] verify %s: FAIL no header of format %d" % (preset, PACK_FORMAT))
        return False
    # the bin and the source
    bad = []
    if len(blob) != h["bin_bytes"]:
        bad.append("bin size %d, header %d" % (len(blob), h["bin_bytes"]))
    if blob[:8] != MAGIC or blob[8:16].hex() != h["bin_token"]:
        bad.append("bin magic or token")
    if len(raw) != h["source"]["bytes"]:
        bad.append("source size %d, header %d" % (len(raw), h["source"]["bytes"]))
    for pr in h["source"]["probes"]:
        if raw[pr["at"]:pr["at"] + pr["len"]].decode("utf-8", "replace") != pr["text"]:
            bad.append("probe at %d" % pr["at"])
    out("[pack] verify %s: freshness (bin size, magic, token, source size, %d probes): %s" % (
        preset, len(h["source"]["probes"]), "OK" if not bad else "FAIL " + "; ".join(bad)))
    ok = ok and not bad
    # every packed table, row for row
    rest = json.loads(raw.decode("utf-8"))
    worst = [0.0, ""]
    for t in h["tables"]:
        path = t["path"]
        recs = full[path[0]] if len(path) == 1 else full[path[0]][path[1]]
        buf = array("f")
        buf.frombytes(blob[t["offset"]:t["offset"] + t["bytes"]])
        if sys.byteorder != "little":
            buf.byteswap()
        diffs, maxd = [], [0.0, ""]
        raw_back = decode(buf, t["rows"], t["fields"], snap=False)
        _same(raw_back, recs, t["key"], diffs, maxd)
        snapped = decode(buf, t["rows"], t["fields"], snap=True)
        snap_bad = []
        _same_exact(snapped, recs, t["key"], snap_bad)
        # derived columns
        w = t["width"]
        der_bad = 0
        for f in t["fields"]:
            dv = f.get("derived")
            if not dv:
                continue
            for i, r in enumerate(recs):
                txt = r.get(dv["from"])
                v = buf[i * w + f["col"]]
                want = sum(1 << k for k, ch in enumerate(dv["bits"]) if isinstance(txt, str) and ch in txt)
                if isinstance(txt, str) and v != want or not isinstance(txt, str) and not math.isnan(v):
                    der_bad += 1
        n_codes = sum(len(f.get("legend", [])) for f in t["fields"])
        good = not diffs and not der_bad and len(raw_back) == len(recs)
        out("[pack] verify %s: %-16s %6d rows: %s; largest float difference %.7f m (%s); %d texts in legends; "
            "rounded to dp: %d of the values differ from the JSON; derived columns wrong: %d" % (
                preset, t["key"], t["rows"], "OK" if good else "FAIL " + "; ".join(diffs[:4]),
                maxd[0], maxd[1] or "-", n_codes, len(snap_bad), der_bad))
        if snap_bad:
            out("[pack] verify %s:   first rounding differences: %s" % (preset, "; ".join(snap_bad[:3])))
        ok = ok and good
        if maxd[0] > worst[0]:
            worst = maxd
        if len(path) == 1:
            del rest[path[0]]
        else:
            del rest[path[0]][path[1]]
    # every unpacked key
    diffs = []
    _same_exact(doc, rest, "", diffs)
    out("[pack] verify %s: unpacked keys (%d top-level, %d under game) equal to the full file: %s" % (
        preset, len(doc), len(doc.get("game", {})) if isinstance(doc.get("game"), dict) else 0,
        "OK" if not diffs else "FAIL " + "; ".join(diffs[:4])))
    ok = ok and not diffs
    out("[pack] verify %s: %s (largest float difference of all tables %.7f m at %s)" % (
        preset, "OK" if ok else "FAILED", worst[0], worst[1] or "-"))
    return ok


def _same_exact(a, b, path, diffs):
    if type(a) is not type(b) and not (isinstance(a, (int, float)) and isinstance(b, (int, float))
                                         and not isinstance(a, bool) and not isinstance(b, bool)):
        diffs.append("%s: %r != %r" % (path, a, b))
        return
    if isinstance(a, dict):
        if set(a) != set(b):
            diffs.append("%s: keys differ %s" % (path, sorted(set(a) ^ set(b))[:6]))
            return
        for k in a:
            _same_exact(a[k], b[k], path + "." + str(k), diffs)
    elif isinstance(a, list):
        if len(a) != len(b):
            diffs.append("%s: length %d != %d" % (path, len(a), len(b)))
            return
        for i, (x, y) in enumerate(zip(a, b)):
            _same_exact(x, y, "%s[%d]" % (path, i), diffs)
    elif a != b:
        diffs.append("%s: %r != %r" % (path, a, b))


def run(preset, data_dir=None, verify=False, verify_only=False, out=print):
    """Pack one preset ("all" for the three); with verify, prove the pack afterwards. True when all OK."""
    presets = PRESETS if preset == "all" else (preset,)
    good = True
    for p in presets:
        if not verify_only:
            good = pack(p, data_dir, out) and good
        if verify or verify_only:
            good = verify_pack(p, data_dir, out) and good
    return good


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--preset", required=True, choices=PRESETS + ("all",))
    ap.add_argument("--data-dir", default=None, help="folder of plan_PRESET.json (default gardens/data)")
    ap.add_argument("--verify", action="store_true", help="write, then prove what was written")
    ap.add_argument("--verify-only", action="store_true", help="prove an existing pack, write nothing")
    a = ap.parse_args(argv)
    ok = run(a.preset, a.data_dir, verify=a.verify, verify_only=a.verify_only)
    print("[pack] %s" % ("ALL OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
