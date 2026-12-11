extends RefCounted
## The walkable layers made readable, built from the PLACE KIT (gen/place_kit.gd: the parts of
## the hand-built place, scene 1) and placed so they read as a few deliberate places, not shelving.
##
## PLACEMENT (plan_layout(), pure data, also used by emit_labels.gd and actors/figures.gd):
## per walkable layer, every lot that CARRIES it (Massing spec "layers") collects FEATURES on the
## faces of its footprint: its stair doors (the stair unit on the lower layer, the doorway on the
## upper one), the doors of its elevator shaft, its bridge landings and (district lots) its dock.
## Each face with features gets ONE walkway run along the facade (from the first feature to the
## last plus a margin, at least MIN_RUN long, snapped to a corner when close); runs on two
## neighbouring faces of one footprint are joined round their common corner. No more rings.
## A carried layer with no feature at all still gets one short run (counted as unreached).
## Bridges only between two lots that both carry the layer, at most one per lot pair and layer;
## a pair whose landing faces already carry features is likely to get one, others rarely; a lot
## with nothing else at a layer gets a bridge if any neighbour can take one. The spawn bridge
## (C3-C4, SPAWN_LAYER and the top layer) is always there. Hand-built lots carry nothing.
## One warm focal point per run: at most one lit stair door; shops (district lots, a few others)
## only on runs without a lit door.
##
## GEOMETRY: deck tops, fascias and railings come from a compressed grid per connected cluster
## (walkable / wall / empty cells), so rails follow the walkable outline, corners join and the
## rail opens wherever a bridge or a dock meets a walkway. Decks are solid slabs FASCIA_H deep.
## Under them the kit's piers (drop block, cove, column down the facade until it stands on a
## lower deck or reaches the ground), bridge arches (side canyons: one flat-crowned arch whose
## ends corbel into the walkway's columns; main canyon: a viaduct on three arches), dock corbels,
## stair doors, doorways, shops and cantilevers. Elevator shafts and the height pole as before.
## Axes: x east, d depth north (world z = -d), y up. All heights follow Plan.layer_y.

const Kit = preload("res://openworld/gen/kit.gd")
const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const PK = preload("res://openworld/gen/place_kit.gd")

const W := 6.0               # walkway width (deck out from the facade)
const PAD := 5.0             # run margin past its first / last feature
const MIN_RUN := 32.0
const SNAP_CORNER := 14.0    # a run ending this close to a corner runs on to it
const BRIDGE_W := 5.6
const DOCK_W := 12.0         # along the facade
const DOCK_D := 8.0          # out from the walkway edge
const PIER_STEP := 20.0      # pier spacing along a run (2-4 masses per span)
const P_SIDE := 0.12
const P_MAIN := 0.08
const P_JOIN := 0.8          # both landing faces already carry features
const P_JOIN_MAIN := 0.55
const CLEAR_SIDE := 18.0
const CLEAR_MAIN := 60.0
const SHOP_P := 0.12
const KERB_W := 3.0
const KERB_H := 0.2
const POLE_H := 80.0
const POLE_W := 0.5
const POLE_OFF_D := 12.0   ## north of the spawn point, so the pole does not block the first view
const LIP := 0.35          # light lip on the deck top along every open edge
const LIP_UP := 0.02
# lifts
const PROUD := 0.05
const STRIP_W := 0.3
const DOOR_W := 1.5
const DOOR_H := 2.6
const KERB_TOP := Color("#27333a")
const KERB_SIDE := Color("#131c21")
const POLE := Color("#5a6465")
const COLLAR_LIGHT := Color("#c6cfcf")
const LIFT := Color("#1f2d35")
const LIFT_X := Color("#27353c")
const LIFT_TOP := Color("#141d23")
const LAMP := Color("#d08e4d")

# cell kinds
const K_EMPTY := 0
const K_DECK := 1
const K_WALL := 2
const K_ROOF := 3
const K_BRIDGE := 4
const K_DOCK := 5
const K_STAIR := 6

static var stats := {}
static var layout := {}      ## the last plan_layout() (labels and figures read it)
static var pre_layout := {}  ## planned earlier in the same build (by backdrop_depth.gd) for pre_specs
static var pre_specs: Array = []
## Walkway pier columns and bridge end corbels of this build by col_key(face, plane, the deck they
## stand on): [Vector2(s centre, half width), ...]
## (the lot-name labels keep clear of the ones standing on their run).
static var cols := {}
static var _feet := PackedVector3Array()
static var _feet_seen := {}
static var _lifts := 0


static func emit(ctx: Dictionary) -> void:
	var bld = ctx["b"]
	var specs: Array = ctx["specs"]
	var t0 := Time.get_ticks_usec()
	PK.stats = {}
	PK.begin(bld)
	_feet = PackedVector3Array()
	_feet_seen = {}
	_lifts = 0
	# the facade dressing (backdrop_depth.gd) already planned this build's layout: reuse it
	layout = pre_layout if is_same(pre_specs, specs) and not pre_layout.is_empty() else plan_layout(specs)
	pre_layout = {}
	pre_specs = []
	var t1 := Time.get_ticks_usec()

	# ---- ground: kerbs (never seen from the layers, but the ground is real)
	var gy := Plan.ground_y()
	var walk: Array = []
	var walls: Array = []
	for s in specs:
		for fp in Massing.footprint_at(s, gy + 1.0):
			walk.append([(fp as Rect2).grow(KERB_W), K_DECK])
			walls.append(fp)
	_build_level(gy, walk, walls, [], true)

	# ---- the walkable layers: runs, bridges, docks on the grid
	for li in Plan.LAYER_COUNT:
		var L: Dictionary = layout["layers"][li]
		walk = []
		for rn in L["runs"]:
			walk.append([rn["rect"], K_DECK])
		for br in L["bridges"]:
			if br.has("spawn") and not Plan.spawn_bridge_built():
				continue   # both its lots hand-built: planned, not built
			walk.append([br["rect"], K_BRIDGE])
		for dk in L["docks"]:
			walk.append([dk["rect"], K_DOCK])
		_build_level(float(L["y"]), walk, L["walls"], [], false)
	var t2 := Time.get_ticks_usec()

	# ---- understructure, stairs, doorways, shops
	_understructure(bld)
	var t3 := Time.get_ticks_usec()
	for s in specs:
		for lf in s["lifts"]:
			_lift(bld, lf)
	if Plan.spawn_bridge_built():
		_pole()   # it stands on the spawn bridge
	PK.flush(bld)
	PK.post_mesh(ctx["root"], bld.mats.get("surface"), _feet, PK.RAIL_H - PK.RAIL_T, float(bld.fog), float(bld.light))
	var t4 := Time.get_ticks_usec()
	if (ctx["opts"] as Dictionary).has("deck-report"):
		_report(String(ctx["opts"]["deck-report"]))
	var st: Dictionary = layout["stats"]
	stats = st.duplicate()
	stats.merge(PK.stats)
	print("[decks] plan %d ms, grid %d ms, kit %d ms, posts+lifts %d ms, verts %d" % [(t1 - t0) / 1000, (t2 - t1) / 1000, (t3 - t2) / 1000, (t4 - t3) / 1000, bld.surf.size()])
	print("[decks] walkway runs %d (%d joined corners, %.0f m; old rings would be %d / %.0f m), bridges per layer %s (main %d), stair doors %d, doorways %d (lit %d), lifts %d, docks %d, shops %d, cantilevers %d, piers %d, posts %d" % [
		st["runs"], st["corners"], st["run_len"], st["rings_old"], st["ring_len_old"], str(st["bridges"]), st["main_bridges"],
		int(PK.stats.get("stair_doors", 0)), int(PK.stats.get("doors", 0)), int(PK.stats.get("lit_doors", 0)), _lifts,
		st["docks"], int(PK.stats.get("shops", 0)), int(PK.stats.get("cantilevers", 0)), int(PK.stats.get("piers", 0)), int(PK.stats.get("posts", 0))])
	print("[decks] carried layers %d, without a walkway %d, walkways no bridge/stair/lift reaches %d, lone runs %d, runs off the spawn network %d, forced bridges %d, min clear side %.1f m main %.1f m, bad polys %d" % [
		st["carried"], st["no_walk"], st["unreached"], st["lone"], st["off_net"], st["forced"], st["min_side"], st["min_main"], int(PK.stats.get("bad_poly", 0))])


## --deck-report[=L]: per layer (or only layer index L) every run, bridge and dock with its plan.
static func _report(which: String) -> void:
	for L in layout["layers"]:
		if which != "1" and which != "" and str(int(L["li"])) != which:
			continue
		print("[deck-report] layer %d y %.1f: %d runs, %d bridges, %d docks" % [L["li"], L["y"], L["runs"].size(), L["bridges"].size(), L["docks"].size()])
		for rn in L["runs"]:
			var r: Rect2 = rn["rect"]
			var kinds: Array = []
			for ft in rn["feats"]:
				kinds.append("%s@%.0f" % [ft[2], (float(ft[0]) + float(ft[1])) * 0.5])
			print("[deck-report]   run %s face %s x %.0f..%.0f d %.0f..%.0f %s%s" % [rn["name"], "NSEW"[int(rn["f"])], r.position.x, r.end.x, r.position.y, r.end.y,
				" ".join(kinds), " shop@%.0f" % float(rn["shop"]) if not is_nan(float(rn["shop"])) else ""])
		for br in L["bridges"]:
			var r: Rect2 = br["rect"]
			print("[deck-report]   bridge %s x %.0f..%.0f d %.0f..%.0f" % ["main" if br["main"] else "side", r.position.x, r.end.x, r.position.y, r.end.y])


# =====================================================================================
# Layout (pure data)
# =====================================================================================

## {"layers": [{"li", "y", "runs", "bridges", "docks", "walls"}, ...], "runs": [...], "bridges": [...],
##  "stair_units": [{"st", "lit"}], "doorways": [{"f", "e", "s", "y", "lit"}], "stats": {...}}
## run: {"li", "y", "key": Vector2i, "name", "district", "ri", "f", "e", "lo", "hi" (wall extent along
##       the face), "a", "b" (deck extent along the face, corner squares included), "w", "rect",
##       "feats": [[s0, s1, kind, ref], ...], "shop": s or NAN, "canti": [s0, s1] or [], "reach": bool}
static func plan_layout(specs: Array) -> Dictionary:
	var out := {"layers": [], "runs": [], "bridges": [], "docks": [], "stair_units": [], "doorways": [], "lift_doors": {},
		"stats": {"runs": 0, "corners": 0, "run_len": 0.0, "rings_old": 0, "ring_len_old": 0.0, "bridges": [], "main_bridges": 0,
			"docks": 0, "carried": 0, "no_walk": 0, "unreached": 0, "lone": 0, "off_net": 0, "forced": 0,
			"min_side": INF, "min_main": INF}}
	var spawn_col := int(floor((Plan.SPAWN_X - Plan.X0) / Plan.PITCH))
	var placed_stairs := {}
	for li in Plan.LAYER_COUNT:
		var L := _plan_layer(li, specs, spawn_col, out, placed_stairs)
		out["layers"].append(L)
		out["runs"].append_array(L["runs"])
		out["bridges"].append_array(L["bridges"])
		out["docks"].append_array(L["docks"])
		(out["stats"]["bridges"] as Array).append((L["bridges"] as Array).size())
	# stairs that found no run (should not happen): still built, unlit
	for s in specs:
		for st in s["stairs"]:
			if not placed_stairs.has(st):
				out["stair_units"].append({"st": st, "lit": false})
	_network(out, specs)
	return out


static func _fkey(key: Vector2i, ri: int, f: int) -> Vector4i:
	return Vector4i(key.x, key.y, ri, f)


## Index of the footprint rect in fps whose face f lies on plane e and covers s0..s1 (or -1).
static func _rect_for(fps: Array, f: int, e: float, s0: float, s1: float) -> int:
	for i in fps.size():
		var rc: Rect2 = fps[i]
		if absf(Massing.face_e(rc, f) - e) < 0.05 and Massing.face_lo(rc, f) < s1 and Massing.face_hi(rc, f) > s0:
			return i
	return -1


static func _add_feat(feats: Dictionary, key: Vector2i, ri: int, f: int, s0: float, s1: float, kind: String, ref) -> void:
	var k := _fkey(key, ri, f)
	if not feats.has(k):
		feats[k] = []
	feats[k].append([s0, s1, kind, ref])


static func _has_conn(feats: Dictionary, key: Vector2i) -> bool:
	for k: Vector4i in feats:
		if k.x == key.x and k.y == key.y:
			for ft in feats[k]:
				if String(ft[2]) != "dock":
					return true
	return false


static func _plan_layer(li: int, specs: Array, spawn_col: int, out: Dictionary, placed_stairs: Dictionary) -> Dictionary:
	var y := Plan.layer_y(li)
	var top := Plan.LAYER_COUNT - 1
	var towers := {}   # key -> footprints (carriers only)
	var fps := {}      # key -> footprints + lift shafts (bridges avoid both)
	var by_key := {}
	var feats := {}    # Vector4i(c, r, ri, f) -> [[s0, s1, kind, ref], ...]
	var walls: Array = []
	var all_fp: Array = []   # every footprint at this height (also of lots that do not carry the layer)
	var lift_pend: Array = []   # [key, ri, lift]: a lift door here only where a walkway is anyway
	var S: Dictionary = out["stats"]
	for s in specs:
		var f: Array = Massing.footprint_at(s, y + 1.0)
		all_fp.append_array(f)
		if not (s["layers"] as Array).has(li):
			continue
		S["carried"] += 1
		var key := Vector2i(int(s["c"]), int(s["r"]))
		by_key[key] = s
		towers[key] = f
		var lifts: Array = Massing.lift_rects_at(s, y)
		fps[key] = f + lifts
		walls.append_array(f)
		walls.append_array(lifts)
		S["rings_old"] += f.size() + lifts.size()
		for rc: Rect2 in f:
			S["ring_len_old"] += 2.0 * (rc.size.x + rc.size.y) + 8.0 * W
		for st in s["stairs"]:
			var fc := int(st["face"])
			var e := float(st["e"])
			if int(st["lo"]) == li:
				var ri := _rect_for(f, fc, e, float(st["a0"]), float(st["a1"]))
				if ri >= 0:
					_add_feat(feats, key, ri, fc, float(st["a0"]), float(st["a1"]), "stair", st)
			elif int(st["hi"]) == li:
				var ri := _rect_for(f, fc, e, float(st["door"]) - 2.0, float(st["door"]) + 2.0)
				if ri >= 0:
					_add_feat(feats, key, ri, fc, float(st["door"]) - 2.5, float(st["door"]) + 2.5, "door", st)
		for lf in s["lifts"]:
			if float(lf["y0"]) > y or y >= float(lf["y1"]):
				continue
			var has_door := false
			for dy in lf["doors"]:
				if absf(float(dy) - y) < 0.5:
					has_door = true
			if not has_door:
				continue
			var ri := _rect_for(f, int(lf["face"]), float(lf["e"]), float(lf["t0"]), float(lf["t1"]))
			if ri >= 0:
				lift_pend.append([key, ri, lf])

	# ---- bridges
	var bridges: Array = []
	var cands: Array = []
	for r in Plan.ROWS:
		for c in Plan.COLS:
			if c + 1 < Plan.COLS:
				cands.append([Vector2i(c, r), Vector2i(c + 1, r), 0, false])
			if r + 1 < Plan.ROWS:
				var main := r + 1 == Plan.MAIN_AFTER_ROW
				if main and c == spawn_col:
					continue
				cands.append([Vector2i(c, r), Vector2i(c, r + 1), 1, main])
	var slots: Array = []
	slots.resize(cands.size())
	var picked: Array = []
	picked.resize(cands.size())
	picked.fill(false)
	var conn := {}
	for ci in cands.size():
		var cd: Array = cands[ci]
		var a: Vector2i = cd[0]
		var b: Vector2i = cd[1]
		if not towers.has(a) or not towers.has(b):
			slots[ci] = {}
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([Plan.lot_seed(a.x, a.y), Plan.lot_seed(b.x, b.y), li, int(cd[2])])
		var roll := rng.randf()
		var sl := _bridge_slot(cd, towers, fps, feats, rng)
		slots[ci] = sl
		if sl.is_empty():
			continue
		var fa := feats.has(_fkey(a, int(sl["ra"]), int(sl["fa"])))
		var fb := feats.has(_fkey(b, int(sl["rb"]), int(sl["fb"])))
		var main: bool = cd[3]
		var p := (P_JOIN_MAIN if main else P_JOIN) if (fa and fb) else (P_MAIN if main else P_SIDE)
		if roll < p:
			picked[ci] = true
			conn[a] = int(conn.get(a, 0)) + 1
			conn[b] = int(conn.get(b, 0)) + 1
	# a lift door joins a face that already has a walkway; it is the walkway of a lot with nothing else
	for lp in lift_pend:
		var key: Vector2i = lp[0]
		var lf: Dictionary = lp[2]
		var fk := _fkey(key, int(lp[1]), int(lf["face"]))
		if feats.has(fk) or (int(conn.get(key, 0)) == 0 and not _has_conn(feats, key)):
			_add_feat(feats, key, int(lp[1]), int(lf["face"]), float(lf["t0"]) - 1.5, float(lf["t1"]) + 1.5, "lift", lf)
			out["lift_doors"][lf] = (out["lift_doors"].get(lf, []) as Array) + [y]
	# a lot with nothing else at this layer gets a bridge if any neighbour can take one
	for key in towers:
		if int(conn.get(key, 0)) > 0 or _has_conn(feats, key):
			continue
		for ci in cands.size():
			if picked[ci] or (slots[ci] as Dictionary).is_empty():
				continue
			if cands[ci][0] == key or cands[ci][1] == key:
				picked[ci] = true
				conn[cands[ci][0]] = int(conn.get(cands[ci][0], 0)) + 1
				conn[cands[ci][1]] = int(conn.get(cands[ci][1], 0)) + 1
				S["forced"] += 1
				break
	for ci in cands.size():
		if not picked[ci]:
			continue
		var sl: Dictionary = slots[ci]
		var cd: Array = cands[ci]
		var t: float = sl["t"]
		var br := {"li": li, "y": y, "axis": int(cd[2]), "main": bool(cd[3]), "u0": sl["u0"], "u1": sl["u1"],
			"t0": t - BRIDGE_W * 0.5, "t1": t + BRIDGE_W * 0.5, "rect": _span_rect(int(cd[2]), sl["u0"], sl["u1"], t - BRIDGE_W * 0.5, t + BRIDGE_W * 0.5)}
		var a: Vector2i = cd[0]
		var b: Vector2i = cd[1]
		var ea := {"walk": true, "key": a, "ri": sl["ra"], "f": sl["fa"], "e": Massing.face_e(towers[a][sl["ra"]], sl["fa"])}
		var eb := {"walk": true, "key": b, "ri": sl["rb"], "f": sl["fb"], "e": Massing.face_e(towers[b][sl["rb"]], sl["fb"])}
		# ends in u order: axis 0 a (west) at u0; axis 1 b (south) at u0
		br["ends"] = [ea, eb] if int(cd[2]) == 0 else [eb, ea]
		_add_feat(feats, a, int(sl["ra"]), int(sl["fa"]), t - BRIDGE_W * 0.5 - 1.0, t + BRIDGE_W * 0.5 + 1.0, "bridge", br)
		_add_feat(feats, b, int(sl["rb"]), int(sl["fb"]), t - BRIDGE_W * 0.5 - 1.0, t + BRIDGE_W * 0.5 + 1.0, "bridge", br)
		bridges.append(br)
		if bool(cd[3]):
			S["main_bridges"] += 1
	if li == Plan.SPAWN_LAYER or li == top:
		var br := _spawn_bridge(li, y, towers, spawn_col, feats)
		bridges.append(br)
		S["main_bridges"] += 1

	# ---- docks (district lots)
	var docks: Array = []
	for key in towers:
		var c: int = key.x
		var r: int = key.y
		if not Plan.district_layers(c, r).has(li) or Plan.is_handbuilt(c, r):
			continue
		var dk := _dock(li, y, key, towers[key], feats, bridges, all_fp)
		if not dk.is_empty():
			docks.append(dk)
			S["docks"] += 1

	# ---- runs
	var runs: Array = []
	var by_face := {}
	for k: Vector4i in feats:
		var key := Vector2i(k.x, k.y)
		var rc: Rect2 = towers[key][k.z]
		var rn := _make_run(li, y, by_key[key], key, k.z, k.w, rc, feats[k])
		runs.append(rn)
		by_face[k] = rn
	# lone carriers: one short run toward the city centre
	for key in towers:
		var any := false
		for k: Vector4i in feats:
			if k.x == key.x and k.y == key.y:
				any = true
				break
		if any or (towers[key] as Array).is_empty():
			continue
		var rc: Rect2 = _main_rect(towers[key])
		var ri: int = (towers[key] as Array).find(rc)
		var lot := Plan.lot_rect(key.x, key.y)
		var cc := lot.get_center()
		var f := (1 if cc.y > 0.0 else 0) if absf(cc.y) >= absf(cc.x) else (3 if cc.x > 0.0 else 2)
		var rn := _make_run(li, y, by_key[key], key, ri, f, rc, [])
		rn["lone"] = true
		runs.append(rn)
		by_face[_fkey(key, ri, f)] = rn
		S["lone"] += 1
	# corners: runs on neighbouring faces of one footprint join round their common corner
	for k: Vector4i in by_face:
		if k.w > 1:
			continue
		for g in [2, 3]:
			var k2 := Vector4i(k.x, k.y, k.z, g)
			if not by_face.has(k2):
				continue
			var ns: Dictionary = by_face[k]
			var ew: Dictionary = by_face[k2]
			if g == 2:
				ns["b"] = float(ns["hi"]) + W
			else:
				ns["a"] = float(ns["lo"]) - W
			if k.w == 0:
				ew["b"] = float(ew["hi"])
			else:
				ew["a"] = float(ew["lo"])
			ns["joined"].append(ew)
			ew["joined"].append(ns)
			S["corners"] += 1
	for rn in runs:
		rn["rect"] = Massing.strip_rect(int(rn["f"]), float(rn["e"]), float(rn["a"]), float(rn["b"]), 0.0, W)
		S["runs"] += 1
		S["run_len"] += float(rn["b"]) - float(rn["a"])
	for key in towers:
		var has := false
		for rn in runs:
			if rn["key"] == key:
				has = true
				break
		if not has:
			S["no_walk"] += 1
	# focal points, stair units and doorways
	for rn in runs:
		_focal(rn, out, placed_stairs)
	_clearance(runs, docks, S)
	return {"li": li, "y": y, "runs": runs, "bridges": bridges, "docks": docks, "walls": walls}


static func _main_rect(fps: Array) -> Rect2:
	var best := Rect2()
	for rc: Rect2 in fps:
		if rc.get_area() > best.get_area():
			best = rc
	return best


static func _make_run(li: int, y: float, spec: Dictionary, key: Vector2i, ri: int, f: int, rc: Rect2, fl: Array) -> Dictionary:
	var lo := Massing.face_lo(rc, f)
	var hi := Massing.face_hi(rc, f)
	var a := INF
	var b := -INF
	for ft in fl:
		a = minf(a, float(ft[0]))
		b = maxf(b, float(ft[1]))
	if fl.is_empty():
		a = (lo + hi) * 0.5
		b = a
	a -= PAD
	b += PAD
	if b - a < MIN_RUN:
		var m := (a + b) * 0.5
		a = m - MIN_RUN * 0.5
		b = m + MIN_RUN * 0.5
	if a < lo:
		b += lo - a
		a = lo
	if b > hi:
		a -= b - hi
		b = hi
	a = maxf(a, lo)
	if a - lo < SNAP_CORNER:
		a = lo
	if hi - b < SNAP_CORNER:
		b = hi
	return {"li": li, "y": y, "key": key, "name": String(spec["name"]), "district": String(spec.get("district", "")), "spec": spec,
		"ri": ri, "f": f, "e": Massing.face_e(rc, f), "lo": lo, "hi": hi, "a": a, "b": b, "w": W, "feats": fl,
		"joined": [], "lone": false, "shop": NAN, "canti": [], "reach": false}


## Bridge landing between lots a and b (cd = [a, b, axis, main]), or {}.
static func _bridge_slot(cd: Array, towers: Dictionary, fps: Dictionary, feats: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var a: Vector2i = cd[0]
	var b: Vector2i = cd[1]
	var axis: int = cd[2]
	var fa: Array = towers[a]
	var fb: Array = towers[b]
	var all: Array = fps[a] + fps[b]
	var cands: Array = []
	for i in fa.size():
		var ra: Rect2 = fa[i]
		for j in fb.size():
			var rb: Rect2 = fb[j]
			var lo: float
			var hi: float
			var u0: float
			var u1: float
			if axis == 0:
				lo = maxf(ra.position.y, rb.position.y)
				hi = minf(ra.end.y, rb.end.y)
				u0 = ra.end.x + W
				u1 = rb.position.x - W
			else:
				lo = maxf(ra.position.x, rb.position.x)
				hi = minf(ra.end.x, rb.end.x)
				u0 = rb.end.y + W
				u1 = ra.position.y - W
			if hi - lo < BRIDGE_W + 8.0 or u1 - u0 < 6.0:
				continue
			var corridor := _span_rect(axis, u0, u1, lo, hi)
			var blocked := false
			for fr: Rect2 in all:
				if fr.grow(W).intersects(corridor):
					blocked = true
					break
			if not blocked:
				cands.append([lo, hi, u0, u1, i, j])
	if cands.is_empty():
		return {}
	var k: Array = cands[rng.randi() % cands.size()]
	var ra_i: int = k[4]
	var rb_i: int = k[5]
	var f_a := 2 if axis == 0 else 1
	var f_b := 3 if axis == 0 else 0
	var tlo: float = float(k[0]) + 4.0 + BRIDGE_W * 0.5
	var thi: float = float(k[1]) - 4.0 - BRIDGE_W * 0.5
	if thi < tlo:
		return {}
	# land beside a stair door or doorway already on either face, so the walkways stay short
	var near: Array = []
	var avoid: Array = []
	for kk in [_fkey(a, ra_i, f_a), _fkey(b, rb_i, f_b)]:
		for ft in feats.get(kk, []):
			if String(ft[2]) == "lift":
				avoid.append([float(ft[0]) - BRIDGE_W * 0.5 - 2.0, float(ft[1]) + BRIDGE_W * 0.5 + 2.0])
			else:
				near.append((float(ft[0]) + float(ft[1])) * 0.5)
	var t := rng.randf_range(tlo, thi)
	if not near.is_empty():
		var fc: float = near[rng.randi() % near.size()]
		t = clampf(fc + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(10.0, 14.0), tlo, thi)
	for av in avoid:
		if t > float(av[0]) and t < float(av[1]):
			t = float(av[0]) if t - float(av[0]) < float(av[1]) - t else float(av[1])
	for av in avoid:
		if t > float(av[0]) + 0.01 and t < float(av[1]) - 0.01:
			return {}
	if t < tlo - 0.01 or t > thi + 0.01:
		return {}
	return {"u0": k[2], "u1": k[3], "t": t, "ra": ra_i, "rb": rb_i, "fa": f_a, "fb": f_b}


## A rect spanning u0..u1 along the bridge axis and lo..hi across it.
static func _span_rect(axis: int, u0: float, u1: float, lo: float, hi: float) -> Rect2:
	if axis == 0:
		return Rect2(u0, lo, u1 - u0, hi - lo)
	return Rect2(lo, u0, hi - lo, u1 - u0)


## Across the main canyon between C3 and C4 at x = SPAWN_X. Each end lands on a walkway on the
## facing facade; with no tower face there it ends at the lot line on its own pier.
static func _spawn_bridge(li: int, y: float, towers: Dictionary, col: int, feats: Dictionary) -> Dictionary:
	var w := Plan.SPAWN_BRIDGE_W
	var bx0 := Plan.SPAWN_X - w * 0.5
	var bx1 := bx0 + w
	var kn := Vector2i(col, Plan.MAIN_AFTER_ROW - 1)
	var ks := Vector2i(col, Plan.MAIN_AFTER_ROW)
	var n_lot := Plan.lot_rect(kn.x, kn.y)
	var s_lot := Plan.lot_rect(ks.x, ks.y)
	var en := {"walk": false}
	var es := {"walk": false}
	var n_end := n_lot.position.y
	var s_end := s_lot.end.y
	var fn: Array = towers.get(kn, [])
	for i in fn.size():
		var rc: Rect2 = fn[i]
		if rc.position.x < bx0 - 3.0 and rc.end.x > bx1 + 3.0:
			if not bool(en["walk"]) or rc.position.y - W < n_end:
				n_end = rc.position.y - W
				en = {"walk": true, "key": kn, "ri": i, "f": 1, "e": rc.position.y}
	var fs: Array = towers.get(ks, [])
	for i in fs.size():
		var rc: Rect2 = fs[i]
		if rc.position.x < bx0 - 3.0 and rc.end.x > bx1 + 3.0:
			if not bool(es["walk"]) or rc.end.y + W > s_end:
				s_end = rc.end.y + W
				es = {"walk": true, "key": ks, "ri": i, "f": 0, "e": rc.end.y}
	var br := {"li": li, "y": y, "axis": 1, "main": true, "spawn": true, "u0": s_end, "u1": n_end, "t0": bx0, "t1": bx1,
		"rect": Rect2(bx0, s_end, w, n_end - s_end), "ends": [es, en]}
	if bool(en["walk"]):
		_add_feat(feats, kn, int(en["ri"]), 1, bx0 - 1.0, bx1 + 1.0, "bridge", br)
	if bool(es["walk"]):
		_add_feat(feats, ks, int(es["ri"]), 0, bx0 - 1.0, bx1 + 1.0, "bridge", br)
	return br


## One dock per district lot and district layer: on a face that already has features if there is
## room in front of it, else toward the city centre; clear of bridges, stairs and lifts.
static func _dock(li: int, y: float, key: Vector2i, fp: Array, feats: Dictionary, bridges: Array, all_fp: Array) -> Dictionary:
	if fp.is_empty():
		return {}
	var rc := _main_rect(fp)
	var ri := fp.find(rc)
	var lot := Plan.lot_rect(key.x, key.y)
	var cc := lot.get_center()
	var toward := (1 if cc.y > 0.0 else 0) if absf(cc.y) >= absf(cc.x) else (3 if cc.x > 0.0 else 2)
	var order: Array = []
	for f in 4:
		if feats.has(_fkey(key, ri, f)):
			order.append(f)
	if not order.has(toward):
		order.append(toward)
	for f in 4:
		if not order.has(f):
			order.append(f)
	for f: int in order:
		var e := Massing.face_e(rc, f)
		var lo := Massing.face_lo(rc, f)
		var hi := Massing.face_hi(rc, f)
		var main := (f == 1 and key.y == Plan.MAIN_AFTER_ROW - 1) or (f == 0 and key.y == Plan.MAIN_AFTER_ROW)
		var free := _free_front(rc, f, all_fp)
		var dd := minf(DOCK_D, free - 2.0 * W - (CLEAR_MAIN if main else CLEAR_SIDE))
		if dd < 5.0:
			continue
		var tries := [(lo + hi) * 0.5, lo + DOCK_W * 0.5 + 6.0, hi - DOCK_W * 0.5 - 6.0, lo + (hi - lo) * 0.3, lo + (hi - lo) * 0.7]
		for t: float in tries:
			var s0 := t - DOCK_W * 0.5 - 1.5
			var s1 := t + DOCK_W * 0.5 + 1.5
			if s0 < lo + 2.0 or s1 > hi - 2.0:
				continue
			var ok := true
			for ft in feats.get(_fkey(key, ri, f), []):
				if float(ft[0]) < s1 and float(ft[1]) > s0:
					ok = false
					break
			var rect := Massing.strip_rect(f, e, t - DOCK_W * 0.5, t + DOCK_W * 0.5, W, W + dd)
			if ok:
				for br in bridges:
					if (br["rect"] as Rect2).grow(1.0).intersects(rect):
						ok = false
						break
			if not ok:
				continue
			var dk := {"li": li, "y": y, "key": key, "ri": ri, "f": f, "e": e, "t": t, "dd": dd, "rect": rect}
			_add_feat(feats, key, ri, f, s0, s1, "dock", dk)
			return dk
	push_warning("[decks] no room for the dock of %s at layer %d" % [Plan.lot_name(key.x, key.y), li])
	return {}


## Free distance in front of face f of rc to the nearest other footprint across its extent.
static func _free_front(rc: Rect2, f: int, all_fp: Array) -> float:
	var best := 1000.0
	for o: Rect2 in all_fp:
		if o == rc:
			continue
		var dist := INF
		match f:
			0:
				if o.position.x < rc.end.x and o.end.x > rc.position.x and o.position.y >= rc.end.y:
					dist = o.position.y - rc.end.y
			1:
				if o.position.x < rc.end.x and o.end.x > rc.position.x and o.end.y <= rc.position.y:
					dist = rc.position.y - o.end.y
			2:
				if o.position.y < rc.end.y and o.end.y > rc.position.y and o.position.x >= rc.end.x:
					dist = o.position.x - rc.end.x
			3:
				if o.position.y < rc.end.y and o.end.y > rc.position.y and o.end.x <= rc.position.x:
					dist = rc.position.x - o.end.x
		best = minf(best, dist)
	return best


## At most one warm focal point per run: one lit stair door (landing) or doorway, else maybe a shop.
static func _focal(rn: Dictionary, out: Dictionary, placed_stairs: Dictionary) -> void:
	var lit_done := false
	var fl: Array = rn["feats"]
	# stair units first (their landing door is the strongest focus), then doorways
	for pass_i in 2:
		for ft in fl:
			var kind := String(ft[2])
			if pass_i == 0 and kind == "stair":
				var lit := not lit_done
				lit_done = true
				out["stair_units"].append({"st": ft[3], "lit": lit})
				placed_stairs[ft[3]] = true
			elif pass_i == 1 and kind == "door":
				# an upper doorway glows only now and then (the stair below is the focus)
				var r2 := RandomNumberGenerator.new()
				r2.seed = hash([int(ft[3]["lo"]), float(ft[3]["door"]), 31])
				var lit := not lit_done and r2.randf() < 0.35
				lit_done = lit_done or lit
				out["doorways"].append({"f": rn["f"], "e": rn["e"], "s": float(ft[3]["door"]), "y": rn["y"], "lit": lit})
	if lit_done:
		return
	var key: Vector2i = rn["key"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Plan.lot_seed(key.x, key.y), int(rn["li"]), int(rn["f"]), 77])
	var district := String(rn["district"]) != ""
	if not district and rng.randf() >= SHOP_P:
		return
	var sp := run_spot(rn, 22.0)
	if is_nan(sp):
		return
	rn["shop"] = sp
	rn["feats"].append([sp - 8.0, sp + 7.0, "shop", null])
	if rng.randf() < 0.6:
		rn["canti"] = [maxf(float(rn["lo"]) + 1.0, sp - 14.0), minf(float(rn["hi"]) - 1.0, sp + 11.0)]


## Centre (along the face) of the widest stretch of the run's wall-backed part free of its
## features, if it is at least w long; NAN otherwise.
static func run_spot(rn: Dictionary, w: float, extra: Array = []) -> float:
	var lo := maxf(float(rn["a"]), float(rn["lo"])) + 1.5
	var hi := minf(float(rn["b"]), float(rn["hi"])) - 1.5
	var obs: Array = extra.duplicate()
	for ft in rn["feats"]:
		obs.append(Vector2(float(ft[0]), float(ft[1])))
	obs.sort_custom(func(p, q): return p.x < q.x)
	var best_len := -1.0
	var best := NAN
	var cur := lo
	for o: Vector2 in obs:
		if o.x - cur > best_len:
			best_len = o.x - cur
			best = (cur + o.x) * 0.5
		cur = maxf(cur, o.y)
	if hi - cur > best_len:
		best_len = hi - cur
		best = (cur + hi) * 0.5
	return best if best_len >= w else NAN


## Minimum free width across each canyon between facing runs / docks at one layer.
static func _clearance(runs: Array, docks: Array, S: Dictionary) -> void:
	var outs: Array = []   # [rect (outer extent), f, key]
	for rn in runs:
		outs.append([rn["rect"], int(rn["f"]), rn["key"]])
	for dk in docks:
		outs.append([dk["rect"], int(dk["f"]), dk["key"]])
	for i in outs.size():
		var A: Rect2 = outs[i][0]
		var fa: int = outs[i][1]
		var ka: Vector2i = outs[i][2]
		for j in outs.size():
			var B: Rect2 = outs[j][0]
			var fb: int = outs[j][1]
			var kb: Vector2i = outs[j][2]
			if fa == 2 and fb == 3 and kb.x == ka.x + 1 and kb.y == ka.y:
				if A.position.y < B.end.y and A.end.y > B.position.y:
					S["min_side"] = minf(S["min_side"], B.position.x - A.end.x)
			elif fa == 1 and fb == 0 and kb.x == ka.x and kb.y == ka.y + 1:
				if A.position.x < B.end.x and A.end.x > B.position.x:
					var gap := A.position.y - B.end.y
					if ka.y + 1 == Plan.MAIN_AFTER_ROW:
						S["min_main"] = minf(S["min_main"], gap)
					else:
						S["min_side"] = minf(S["min_side"], gap)


## Reach: a run is reached if a bridge, a stair door or a lift serves it or a run joined to it.
## Network: runs connected to the spawn bridge through bridges, corners, stairs and lifts.
static func _network(out: Dictionary, specs: Array) -> void:
	var runs: Array = out["runs"]
	var n := runs.size()
	var parent: Array = []   # an Array (shared by the lambdas below), not a packed copy
	parent.resize(n)
	for i in n:
		parent[i] = i
		runs[i]["idx"] = i
	var find := func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	var by := {}   # Vector4i(c, r, li, f) -> [run idx]
	for rn in runs:
		var k := Vector4i(rn["key"].x, rn["key"].y, int(rn["li"]), int(rn["f"]))
		if not by.has(k):
			by[k] = []
		by[k].append(int(rn["idx"]))
	var unite := func(i: int, j: int) -> void:
		var a: int = find.call(i)
		var b: int = find.call(j)
		if a != b:
			parent[a] = b
	for rn in runs:
		for ft in rn["feats"]:
			var kind := String(ft[2])
			if kind in ["bridge", "stair", "door", "lift"]:
				rn["reach"] = true
		for o in rn["joined"]:
			unite.call(int(rn["idx"]), int(o["idx"]))
	for rn in runs:
		for o in rn["joined"]:
			if bool(o["reach"]):
				rn["reach"] = true
		if not bool(rn["reach"]):
			out["stats"]["unreached"] += 1
	# bridges: the runs at both ends
	var spawn_run := -1
	for br in out["bridges"]:
		var ids: Array = []
		for en in br["ends"]:
			if not bool(en["walk"]):
				continue
			var k := Vector4i(en["key"].x, en["key"].y, int(br["li"]), int(en["f"]))
			for i in by.get(k, []):
				ids.append(i)
		for i in range(1, ids.size()):
			unite.call(int(ids[0]), int(ids[i]))
		if bool(br.get("spawn", false)) and int(br["li"]) == Plan.SPAWN_LAYER and not ids.is_empty():
			spawn_run = ids[0]
	# stairs (same face, lo and hi) and lifts (all door layers, lift face)
	for s in specs:
		for st in s["stairs"]:
			var ka := Vector4i(int(s["c"]), int(s["r"]), int(st["lo"]), int(st["face"]))
			var kb := Vector4i(int(s["c"]), int(s["r"]), int(st["hi"]), int(st["face"]))
			if by.has(ka) and by.has(kb):
				unite.call(int(by[ka][0]), int(by[kb][0]))
		for lf in s["lifts"]:
			var first := -1
			for li in s["layers"]:
				var k := Vector4i(int(s["c"]), int(s["r"]), int(li), int(lf["face"]))
				if by.has(k):
					if first < 0:
						first = by[k][0]
					else:
						unite.call(first, int(by[k][0]))
	if spawn_run >= 0:
		var root: int = find.call(spawn_run)
		for i in n:
			if find.call(i) != root:
				out["stats"]["off_net"] += 1


# =====================================================================================
# Understructure (kit parts) and everything standing on the decks
# =====================================================================================

## Key of the walkway pier columns on face f, wall plane e that stand on a deck at height y.
static func col_key(f: int, e: float, y: float) -> Vector3i:
	return Vector3i(f, roundi(e * 10.0), roundi(y * 10.0))


static func _add_col(f: int, e: float, y: float, sc: float, hw: float) -> void:
	var ck := col_key(f, e, y)
	if not cols.has(ck):
		cols[ck] = []
	cols[ck].append(Vector2(sc, hw))


static func _understructure(bld) -> void:
	cols = {}
	# stop surfaces: every deck, bridge, dock and stair unit top, hashed by 60 m cells
	var hash_ := {}
	var cell := 60.0
	var add := func(rc: Rect2, y: float) -> void:
		for i in range(int(floor(rc.position.x / cell)), int(floor(rc.end.x / cell)) + 1):
			for j in range(int(floor(rc.position.y / cell)), int(floor(rc.end.y / cell)) + 1):
				var k := Vector2i(i, j)
				if not hash_.has(k):
					hash_[k] = []
				hash_[k].append([rc, y])
	for L in layout["layers"]:
		var y: float = L["y"]
		for rn in L["runs"]:
			add.call(rn["rect"], y)
		for br in L["bridges"]:
			add.call(br["rect"], y)
		for dk in L["docks"]:
			add.call(dk["rect"], y)
	for su in layout["stair_units"]:
		var st: Dictionary = su["st"]
		var rc := Massing.strip_rect(int(st["face"]), float(st["e"]), float(st["a0"]), float(st["a1"]), 0.0, Massing.STAIR_W)
		add.call(rc, Plan.layer_y(int(st["lo"])) + Massing.STAIR_RISE)
	var gy := Plan.ground_y()
	var stop := func(rc: Rect2, below: float) -> float:
		var best := gy
		var r2 := rc.grow(-0.05)
		for i in range(int(floor(r2.position.x / cell)), int(floor(r2.end.x / cell)) + 1):
			for j in range(int(floor(r2.position.y / cell)), int(floor(r2.end.y / cell)) + 1):
				for it in hash_.get(Vector2i(i, j), []):
					var yt: float = it[1]
					if yt < below and yt > best and (it[0] as Rect2).intersects(r2):
						best = yt
		return best

	# walkway piers
	for rn in layout["runs"]:
		var f: int = rn["f"]
		var e: float = rn["e"]
		var y: float = rn["y"]
		var s0 := maxf(float(rn["a"]), float(rn["lo"])) + PK.PIER_HW + 0.6
		var s1 := minf(float(rn["b"]), float(rn["hi"])) - PK.PIER_HW - 0.6
		if s1 < s0:
			continue
		var excl: Array = []
		for ft in rn["feats"]:
			var kind := String(ft[2])
			if kind == "bridge" or kind == "dock":
				excl.append(Vector2(float(ft[0]) - 3.0, float(ft[1]) + 3.0))
		var spec: Dictionary = rn["spec"]
		for o: Vector2 in Massing.face_obstacles(spec, _face_rect(rn), f, gy, y - 2.0):
			excl.append(Vector2(o.x - PK.PIER_HW - 0.5, o.y + PK.PIER_HW + 0.5))
		var n := clampi(int(round((s1 - s0) / PIER_STEP)) + 1, 2, 6)
		for k in n:
			var sc := lerpf(s0, s1, float(k) / float(n - 1)) if n > 1 else (s0 + s1) * 0.5
			var ok := false
			for shift in [0.0, 3.0, -3.0, 6.0, -6.0]:
				var t: float = sc + shift
				if t < s0 - 0.01 or t > s1 + 0.01:
					continue
				var hit := false
				for x: Vector2 in excl:
					if t + PK.PIER_HW > x.x and t - PK.PIER_HW < x.y:
						hit = true
						break
				if not hit:
					sc = t
					ok = true
					break
			if not ok:
				continue
			excl.append(Vector2(sc - PK.PIER_HW - 4.0, sc + PK.PIER_HW + 4.0))
			var yb := y - PK.FASCIA_H - PK.BLOCK_H - PK.HAUNCH_H
			var ys: float = stop.call(PK.pier_rect(f, e, sc), yb - 1.0)
			PK.pier(f, e, sc, W, y, ys)
			_add_col(f, e, ys, sc, PK.PIER_HW)
		_flush_maybe(bld)

	# bridges
	for br in layout["bridges"]:
		if br.has("spawn") and not Plan.spawn_bridge_built():
			continue   # both its lots hand-built: planned, not built
		var y: float = br["y"]
		var axis: int = br["axis"]
		var u0: float = br["u0"]
		var u1: float = br["u1"]
		var t0: float = br["t0"]
		var t1: float = br["t1"]
		var ends: Array = []
		for idx in 2:
			var en: Dictionary = (br["ends"][idx] as Dictionary).duplicate()
			en["w"] = W
			var low := y - 20.0
			var rc: Rect2
			if bool(en["walk"]):
				rc = Massing.strip_rect(int(en["f"]), float(en["e"]), t0, t1, 0.0, PK.PIER_O)
			else:
				var u := u0 if idx == 0 else u1 - PK.ARCH_E
				rc = _span_rect(axis, u, u + PK.ARCH_E, t0, t1)
			en["stop"] = minf(stop.call(rc, low), low)
			if bool(en["walk"]):
				_add_col(int(en["f"]), float(en["e"]), float(en["stop"]), (t0 + t1) * 0.5, (t1 - t0) * 0.5)
			ends.append(en)
		var piers: Array = []
		# a viaduct on three arches, unless another bridge crosses under it (then one wide arch:
		# its piers would stand on the lower deck)
		var under := false
		for o in layout["bridges"]:
			if float(o["y"]) < y - 1.0 and (o["rect"] as Rect2).intersects((br["rect"] as Rect2).grow(PK.VIA_PIER)):
				under = true
				break
		if bool(br["main"]) and not under:
			var L := u1 - u0
			for k in [1, 2]:
				var pc := u0 + L * float(k) / 3.0
				var prc := _span_rect(axis, pc - PK.VIA_PIER * 0.5, pc + PK.VIA_PIER * 0.5, t0, t1)
				piers.append([pc, minf(stop.call(prc, y - 20.0), y - 20.0)])
		PK.bridge(axis, u0, u1, t0, t1, y, ends, piers)
		_flush_maybe(bld)

	# docks
	for dk in layout["docks"]:
		var f: int = dk["f"]
		var e: float = dk["e"]
		var t: float = dk["t"]
		var y: float = dk["y"]
		var stops: Array = []
		for i in 2:
			var sc := t + (DOCK_W * 0.5 - 1.7) * (-1.0 if i == 0 else 1.0)
			stops.append(stop.call(PK.pier_rect(f, e, sc, 1.3), y - 15.0))
		PK.dock(f, e, t, DOCK_W, W, float(dk["dd"]), y, stops)

	# stair doors (stair unit + landing doorway) and the doorways at the upper ends
	for su in layout["stair_units"]:
		var st: Dictionary = su["st"]
		PK.stair_door(bld, int(st["face"]), float(st["e"]), float(st["foot"]), float(st["dir"]), Plan.layer_y(int(st["lo"])),
			Massing.STAIR_RISE, Massing.STAIR_RUN, Massing.STAIR_STEPS, Massing.STAIR_W, Massing.STAIR_LAND,
			float(st["door"]), Massing.DOOR_W, Massing.DOOR_H, bool(su["lit"]))
	for dw in layout["doorways"]:
		PK.doorway(bld, int(dw["f"]), float(dw["e"]), float(dw["s"]), float(dw["y"]), Massing.DOOR_W, Massing.DOOR_H, bool(dw["lit"]), bool(dw["lit"]))
	_flush_maybe(bld)

	# shops and cantilevers
	for rn in layout["runs"]:
		if not is_nan(float(rn["shop"])):
			PK.shop(bld, int(rn["f"]), float(rn["e"]), float(rn["shop"]), float(rn["y"]), W)
		var ca: Array = rn["canti"]
		if not ca.is_empty() and float(ca[1]) - float(ca[0]) > 8.0:
			PK.cantilever(int(rn["f"]), float(rn["e"]), float(ca[0]), float(ca[1]), float(rn["y"]), W)


static func _face_rect(rn: Dictionary) -> Rect2:
	var f: Array = Massing.footprint_at(rn["spec"], float(rn["y"]) + 1.0)
	return f[int(rn["ri"])] if int(rn["ri"]) < f.size() else Rect2()


static func _flush_maybe(bld) -> void:
	if PK.pending() > 400000:
		PK.flush(bld)


# =====================================================================================
# Elevator shafts (indicators, not working lifts)
# =====================================================================================

static func _lift(bld, lf: Dictionary) -> void:
	var f := int(lf["face"])
	var e := float(lf["e"])
	var t0 := float(lf["t0"])
	var t1 := float(lf["t1"])
	var y0 := float(lf["y0"])
	var y1 := float(lf["y1"])
	_lifts += 1
	var rc := Massing.strip_rect(f, e, t0, t1, -0.5, Massing.LIFT_OUT)
	PK.box(rc.position.x, rc.end.x, y0, y1, rc.position.y, rc.end.y, LIFT, LIFT_X, LIFT_TOP, true)
	var od := PK.odir(f)
	var o := Massing.LIFT_OUT + PROUD
	var tc := (t0 + t1) * 0.5
	var doors: Array = (layout["lift_doors"].get(lf, []) as Array).duplicate()
	for dy in lf["doors"]:
		if float(dy) < Plan.layer_y(0) - 1.0:
			doors.append(float(dy))   # the express shaft's ground door
	doors.sort()
	var cur := y0 + 1.5
	for dy: float in doors:
		_wq(bld, f, e, o, tc - DOOR_W * 0.5, tc + DOOR_W * 0.5, dy, dy + DOOR_H, od, Color(1, 2, 0.06, 1.0), Color(0.3, 0.0, 0.15, 0.1))
		if dy - 0.6 > cur + 0.5:
			_wq(bld, f, e, o, tc - STRIP_W * 0.5, tc + STRIP_W * 0.5, cur, dy - 0.6, od, Color(1, 1, 0.0, 0.75), Color(0.2, 0.0, 0.2, 0.0))
		cur = maxf(cur, dy + DOOR_H + 0.6)
	if y1 - 1.0 > cur + 0.5:
		_wq(bld, f, e, o, tc - STRIP_W * 0.5, tc + STRIP_W * 0.5, cur, y1 - 1.0, od, Color(1, 1, 0.0, 0.75), Color(0.2, 0.0, 0.2, 0.0))


static func _wq(bld, f: int, e: float, o: float, sa: float, sb: float, y0: float, y1: float, n: Vector3, cu0: Color, cu1: Color) -> void:
	var c := LAMP
	c.a = float(bld.fog) * 0.85
	var bl := PK.fp(f, e, sa, o, y0)
	var br := PK.fp(f, e, sb, o, y0)
	var tr := PK.fp(f, e, sb, o, y1)
	var tl := PK.fp(f, e, sa, o, y1)
	bld._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, c, cu0, cu1)
	bld._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, c, cu0, cu1)


# =====================================================================================
# Height pole at the spawn: one whole layer gap, marked every 10 m
# =====================================================================================

static func _pole() -> void:
	var y := Plan.layer_y(Plan.SPAWN_LAYER)
	var x0 := Plan.SPAWN_X + Plan.SPAWN_BRIDGE_W * 0.5 + 0.08
	var x1 := x0 + POLE_W
	var d0 := (Plan.SPAWN_D + POLE_OFF_D) - POLE_W * 0.5
	var d1 := d0 + POLE_W
	PK.box(x0, x1, y - PK.FASCIA_H, y + POLE_H, d0, d1, POLE, POLE, POLE, true)
	var cx := (x0 + x1) * 0.5
	for m in range(10, int(POLE_H) + 1, 10):
		var my := y + float(m)
		var dc := Plan.SPAWN_D + POLE_OFF_D
		PK.box(cx - 0.6, cx + 0.6, my - 0.6, my, dc - 1.5, dc + 1.5, Kit.FASCIA, Kit.FASCIA, Kit.FASCIA, true)
		PK.box(cx - 0.6, cx + 0.6, my, my + 0.6, dc - 1.5, dc + 1.5, COLLAR_LIGHT, COLLAR_LIGHT, COLLAR_LIGHT, false)


# =====================================================================================
# Layer geometry from the compressed grid
# =====================================================================================

## walk: [[Rect2, kind], ...]; walls: [Rect2, ...]; holes: stairwells (cut into walkable cells).
## ground: kerb mode (low, no rails).
static func _build_level(y: float, walk: Array, walls: Array, holes: Array, ground: bool) -> void:
	var n := walk.size()
	if n == 0:
		return
	var parent := PackedInt32Array()
	parent.resize(n)
	for i in n:
		parent[i] = i
	var grown: Array = []
	for it in walk:
		grown.append((it[0] as Rect2).grow(0.01))
	for i in n:
		for j in range(i + 1, n):
			if (grown[i] as Rect2).intersects(walk[j][0]):
				var a := _find(parent, i)
				var c := _find(parent, j)
				if a != c:
					parent[a] = c
	var groups := {}
	for i in n:
		var root := _find(parent, i)
		if not groups.has(root):
			groups[root] = []
		groups[root].append(walk[i])
	for key in groups:
		_cluster(y, groups[key], walls, holes, ground)


static func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


static func _snap(v: float) -> float:
	return snappedf(v, 0.001)


static func _walkable(k: int) -> bool:
	return k == K_DECK or k == K_ROOF or k == K_BRIDGE or k == K_DOCK or k == K_STAIR


static func _fd(k: int, ground: bool) -> float:
	if ground:
		return KERB_H if k != K_ROOF and k != K_STAIR else 0.0
	match k:
		K_BRIDGE, K_DECK, K_DOCK:
			return PK.FASCIA_H
	return 0.0


static func _cluster(y: float, rects: Array, walls: Array, holes: Array, ground: bool) -> void:
	var bbox: Rect2 = rects[0][0]
	for it in rects:
		bbox = bbox.merge(it[0])
	var xs_set := {}
	var ds_set := {}
	for it in rects:
		_add_coords(xs_set, ds_set, it[0])
	var cw: Array = []
	for w: Rect2 in walls:
		if w.intersects(bbox):
			var c := w.intersection(bbox)
			cw.append(c)
			_add_coords(xs_set, ds_set, c)
	var ch: Array = []
	for w: Rect2 in holes:
		if w.intersects(bbox):
			var c := w.intersection(bbox)
			ch.append(c)
			_add_coords(xs_set, ds_set, c)
	var xs: Array = xs_set.keys()
	xs.sort()
	var ds: Array = ds_set.keys()
	ds.sort()
	var xi := {}
	for i in xs.size():
		xi[xs[i]] = i
	var di := {}
	for i in ds.size():
		di[ds[i]] = i
	var nx := xs.size() - 1
	var nd := ds.size() - 1
	if nx <= 0 or nd <= 0:
		return
	var g := PackedByteArray()
	g.resize(nx * nd)
	g.fill(K_EMPTY)
	for it in rects:
		_fill(g, nx, xi, di, it[0], int(it[1]), false)
	for rc: Rect2 in ch:
		_fill(g, nx, xi, di, rc, K_STAIR, true)
	for rc: Rect2 in cw:
		_fill(g, nx, xi, di, rc, K_WALL, false)
	var ytop := y + KERB_H if ground else y
	_tops(g, nx, nd, xs, ds, ytop, ground)
	_edges_x(g, nx, nd, xs, ds, ytop, ground)
	_edges_d(g, nx, nd, xs, ds, ytop, ground)


static func _add_coords(xs_set: Dictionary, ds_set: Dictionary, rc: Rect2) -> void:
	xs_set[_snap(rc.position.x)] = true
	xs_set[_snap(rc.end.x)] = true
	ds_set[_snap(rc.position.y)] = true
	ds_set[_snap(rc.end.y)] = true


static func _fill(g: PackedByteArray, nx: int, xi: Dictionary, di: Dictionary, rc: Rect2, k: int, only_walkable: bool) -> void:
	var i0: int = xi[_snap(rc.position.x)]
	var i1: int = xi[_snap(rc.end.x)]
	var j0: int = di[_snap(rc.position.y)]
	var j1: int = di[_snap(rc.end.y)]
	for j in range(j0, j1):
		var row := j * nx
		for i in range(i0, i1):
			if only_walkable and not _walkable(g[row + i]):
				continue
			g[row + i] = k


static func _at(g: PackedByteArray, nx: int, nd: int, i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= nx or j >= nd:
		return K_EMPTY
	return g[j * nx + i]


## Merged top faces and the deck soffits (FASCIA_H below the top).
static func _tops(g: PackedByteArray, nx: int, nd: int, xs: Array, ds: Array, ytop: float, ground: bool) -> void:
	var open := {}   # Vector3i(i0, i1, kind) -> first row
	for j in nd + 1:
		var spans := {}
		if j < nd:
			var i := 0
			var row := j * nx
			while i < nx:
				var k: int = g[row + i]
				if k == K_DECK or k == K_BRIDGE or k == K_DOCK:
					var i0 := i
					while i < nx and g[row + i] == k:
						i += 1
					spans[Vector3i(i0, i, k)] = true
				else:
					i += 1
		for key: Vector3i in open.keys():
			if not spans.has(key):
				_top_rect(xs[key.x], xs[key.y], ds[open[key]], ds[j], ytop, key.z, ground)
				open.erase(key)
		for key in spans:
			if not open.has(key):
				open[key] = j


static func _top_rect(x0: float, x1: float, d0: float, d1: float, ytop: float, k: int, ground: bool) -> void:
	var col: Color = PK.DOCK_TOP if k == K_DOCK else (KERB_TOP if ground else PK.DECK_WALK)
	_hquad(x0, x1, d0, d1, ytop, col, true)
	if not ground:
		_hquad(x0, x1, d0, d1, ytop - PK.FASCIA_H, PK.SOFFIT, false)


## Fascia face on an open edge (plane d = const or x = const), split into the trim and the
## dark fascia below it (darkest at the top).
static func _fascia_d(d: float, x0: float, x1: float, ytop: float, fd: float, n: Vector3) -> void:
	var yt := ytop - PK.TRIM_H
	PK.q(Vector3(x0, yt, -d), Vector3(x1, yt, -d), Vector3(x1, ytop, -d), Vector3(x0, ytop, -d), n, PK.DECK_TRIM)
	PK.q4(Vector3(x0, ytop - fd, -d), Vector3(x1, ytop - fd, -d), Vector3(x1, yt, -d), Vector3(x0, yt, -d), n,
		PK.FASCIA_BOT, PK.FASCIA_BOT, PK.FASCIA_TOP, PK.FASCIA_TOP)


static func _fascia_x(x: float, d0: float, d1: float, ytop: float, fd: float, n: Vector3) -> void:
	var yt := ytop - PK.TRIM_H
	PK.q(Vector3(x, yt, -d0), Vector3(x, yt, -d1), Vector3(x, ytop, -d1), Vector3(x, ytop, -d0), n, PK.DECK_TRIM)
	PK.q4(Vector3(x, ytop - fd, -d0), Vector3(x, ytop - fd, -d1), Vector3(x, yt, -d1), Vector3(x, yt, -d0), n,
		PK.FASCIA_BOT, PK.FASCIA_BOT, PK.FASCIA_TOP, PK.FASCIA_TOP)


## Boundaries along x (lines of constant d), walkable on one side, empty on the other.
static func _edges_x(g: PackedByteArray, nx: int, nd: int, xs: Array, ds: Array, ytop: float, ground: bool) -> void:
	for j in nd + 1:
		var i := 0
		while i < nx:
			var s := _side_x(g, nx, nd, i, j)
			if s == 0:
				i += 1
				continue
			var i0 := i
			while i < nx and _side_x(g, nx, nd, i, j) == s:
				i += 1
			var i1 := i
			var wrow := j if s > 0 else j - 1
			var erow := j - 1 if s > 0 else j
			var e: float = ds[j]
			var cc_start := _walkable(_at(g, nx, nd, i0 - 1, erow))
			var cc_end := _walkable(_at(g, nx, nd, i1, erow))
			if not ground:
				var rx0: float = xs[i0] - (PK.RAIL_W if cc_start else 0.0)
				var rx1: float = xs[i1] + (PK.RAIL_W if cc_end else 0.0)
				var rd0 := e if s > 0 else e - PK.RAIL_W
				_rail(rx0, rx1, rd0, rd0 + PK.RAIL_W, ytop)
				var ld0 := e if s > 0 else e - LIP
				_hquad(xs[i0], xs[i1], ld0, ld0 + LIP, ytop + LIP_UP, PK.DECK_LIP, true)
			var a := i0
			while a < i1:
				var fd := _fd(_at(g, nx, nd, a, wrow), ground)
				var bb := a
				while bb < i1 and is_equal_approx(_fd(_at(g, nx, nd, bb, wrow), ground), fd):
					bb += 1
				if fd > 0.0:
					var normal := Kit.N_SOUTH if s > 0 else Kit.N_NORTH
					if ground:
						_dquad(e, xs[a], xs[bb], ytop - fd, ytop, KERB_SIDE, normal)
					else:
						_fascia_d(e, xs[a], xs[bb], ytop, fd, normal)
				a = bb


static func _side_x(g: PackedByteArray, nx: int, nd: int, i: int, j: int) -> int:
	var south := _at(g, nx, nd, i, j - 1)
	var north := _at(g, nx, nd, i, j)
	if _walkable(north) and south == K_EMPTY:
		return 1
	if _walkable(south) and north == K_EMPTY:
		return -1
	return 0


## Boundaries along d (lines of constant x).
static func _edges_d(g: PackedByteArray, nx: int, nd: int, xs: Array, ds: Array, ytop: float, ground: bool) -> void:
	for i in nx + 1:
		var j := 0
		while j < nd:
			var t := _side_d(g, nx, nd, i, j)
			if t == 0:
				j += 1
				continue
			var j0 := j
			while j < nd and _side_d(g, nx, nd, i, j) == t:
				j += 1
			var j1 := j
			var wcol := i if t > 0 else i - 1
			var ecol := i - 1 if t > 0 else i
			var x: float = xs[i]
			var cv_start := _at(g, nx, nd, wcol, j0 - 1) == K_EMPTY and not _walkable(_at(g, nx, nd, ecol, j0 - 1))
			var cv_end := _at(g, nx, nd, wcol, j1) == K_EMPTY and not _walkable(_at(g, nx, nd, ecol, j1))
			if not ground:
				var rd0: float = ds[j0] + (PK.RAIL_W if cv_start else 0.0)
				var rd1: float = ds[j1] - (PK.RAIL_W if cv_end else 0.0)
				var rx0 := x if t > 0 else x - PK.RAIL_W
				if rd1 > rd0:
					_rail(rx0, rx0 + PK.RAIL_W, rd0, rd1, ytop)
				var lx0 := x if t > 0 else x - LIP
				_hquad(lx0, lx0 + LIP, ds[j0], ds[j1], ytop + LIP_UP, PK.DECK_LIP, true)
			var a := j0
			while a < j1:
				var fd := _fd(_at(g, nx, nd, wcol, a), ground)
				var bb := a
				while bb < j1 and is_equal_approx(_fd(_at(g, nx, nd, wcol, bb), ground), fd):
					bb += 1
				if fd > 0.0:
					var normal := Kit.N_WEST if t > 0 else Kit.N_EAST
					if ground:
						_xquad(x, ds[a], ds[bb], ytop - fd, ytop, KERB_SIDE, normal)
					else:
						_fascia_x(x, ds[a], ds[bb], ytop, fd, normal)
				a = bb


static func _side_d(g: PackedByteArray, nx: int, nd: int, i: int, j: int) -> int:
	var west := _at(g, nx, nd, i - 1, j)
	var east := _at(g, nx, nd, i, j)
	if _walkable(east) and west == K_EMPTY:
		return 1
	if _walkable(west) and east == K_EMPTY:
		return -1
	return 0


## Top rail and mid rail over the footprint x0..x1, d0..d1, standing on the deck at ytop, and
## the post feet along its centre line every POST_GAP (one post per spot where runs meet).
static func _rail(x0: float, x1: float, d0: float, d1: float, ytop: float) -> void:
	PK.box(x0, x1, ytop + PK.RAIL_H - PK.RAIL_T, ytop + PK.RAIL_H, d0, d1, PK.RAIL, PK.RAIL, PK.RAIL, true)
	PK.box(x0, x1, ytop + PK.RAIL_MID - PK.RAIL_T * 0.5, ytop + PK.RAIL_MID + PK.RAIL_T * 0.5, d0, d1, PK.RAIL, PK.RAIL, PK.RAIL, true)
	var along_x := x1 - x0 >= d1 - d0
	var cx := (x0 + x1) * 0.5
	var cd := (d0 + d1) * 0.5
	var a0 := (x0 if along_x else d0) + PK.RAIL_W * 0.5
	var a1 := (x1 if along_x else d1) - PK.RAIL_W * 0.5
	var L := a1 - a0
	var n := maxi(1, int(ceil(L / PK.POST_GAP)))
	for k in n + 1:
		var a := a0 + L * float(k) / float(n)
		var px := a if along_x else cx
		var pd := cd if along_x else a
		var key := Vector3i(roundi(px * 4.0), roundi(pd * 4.0), roundi(ytop))
		if _feet_seen.has(key):
			continue
		_feet_seen[key] = true
		_feet.append(Vector3(px, ytop, -pd))


static func _hquad(x0: float, x1: float, d0: float, d1: float, y: float, col: Color, up: bool) -> void:
	PK.q(Vector3(x0, y, -d0), Vector3(x1, y, -d0), Vector3(x1, y, -d1), Vector3(x0, y, -d1), Kit.N_UP if up else Kit.N_DOWN, col)


static func _dquad(d: float, x0: float, x1: float, y0: float, y1: float, col: Color, n: Vector3) -> void:
	PK.q(Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), Vector3(x0, y1, -d), n, col)


static func _xquad(x: float, d0: float, d1: float, y0: float, y1: float, col: Color, n: Vector3) -> void:
	PK.q(Vector3(x, y0, -d0), Vector3(x, y0, -d1), Vector3(x, y1, -d1), Vector3(x, y1, -d0), n, col)
