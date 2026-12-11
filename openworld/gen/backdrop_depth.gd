extends RefCounted
## DEPTH DRESSING inside the 8 x 6 grid (decoration only, all into ctx.decor): what makes the
## canyons read as going down forever.
##  * stepped bases: below layer 0 some towers widen in one or two steps toward the ground,
##    so the canyons narrow with depth (side canyons keep >= 18 m clear, the main canyon >= 60 m);
##  * facade dressing on the lots' own towers: groups of shallow ribs (pilasters) and long,
##    broken columns of small lit panes, denser near the layers, thinning (never stopping)
##    down into the cloud deck;
##  * free-standing slim towers standing in the main canyon, crowns well below layer 0;
##  * crossings where there is no walkable layer: heavy arched viaducts across the main canyon,
##    service bridges (some on haunches), covered sky bridges with a lit band, pipe bundles.
##    Nothing within 6 m of a layer height, every canyon keeps clear openings.
## Axes: x east, d depth north (world z = -d), y up.

const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const EmitDecks = preload("res://openworld/gen/emit_decks.gd")
const PK = preload("res://openworld/gen/place_kit.gd")
const Tops = preload("res://openworld/gen/tops.gd")
const Paint = preload("res://openworld/gen/paint.gd")
const Signs = preload("res://openworld/gen/signs.gd")
const Outer = preload("res://openworld/gen/backdrop_outer.gd")

const SIDE_CLEAR := 18.0      # side canyons keep this much clear between bases
const MAIN_CLEAR := 60.0      # the main canyon keeps this much clear between bases
const LAYER_MARGIN := 6.0     # no crossing within this of a walkable layer

static var stats := {}
## The main canyon's viaducts and free towers of the last build (for the layout dump).
static var last_vias: Array = []
static var last_free: Array = []


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	var specs: Array = ctx["specs"]
	stats = {"bases": 0, "ribs": 0, "panes": 0, "free": 0, "viaducts": 0, "crossings": 0, "lit_groups": 0, "lit_strips": 0}
	var by := {}
	var by_gen := {}   # the same, with Plan.DEPTH_AS_GENERATED lots as their generated towers
	for sp in specs:
		by[Vector2i(int(sp["c"]), int(sp["r"]))] = sp
		by_gen[Vector2i(int(sp["c"]), int(sp["r"]))] = sp.get("gen", sp)
	var t0 := Time.get_ticks_usec()
	var base_top := _bases(b, specs)
	var t1 := Time.get_ticks_usec()
	_dress(b, specs, base_top)
	var t2 := Time.get_ticks_usec()
	# the main canyon's viaducts and free towers are rolled against by_gen: a hand-built lot in
	# Plan.DEPTH_AS_GENERATED changes no random draw there (its viaduct then lands on the
	# hand-built building's wall, which stands where the generated tower's base stood)
	var vias := _viaducts(b, by_gen)
	var free := _free_towers(b, vias, by_gen)
	last_vias = vias
	last_free = free
	var t3 := Time.get_ticks_usec()
	_crossings(b, by, vias, free)
	var t4 := Time.get_ticks_usec()
	stats["ms"] = [(t1 - t0) / 1000, (t2 - t1) / 1000, (t3 - t2) / 1000, (t4 - t3) / 1000]


# ---------------------------------------------------------------------------------------------
# helpers

static func _depth() -> float:
	return maxf(float(Plan.tune["depth"]), 50.0)


static func _rng(c: int, r: int, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(c, r) ^ salt
	return rng


## The face rect of a spec nearest to a canyon side at height y: side 0 = its north face
## (max d1), 1 south (min d0), 2 east (max x1), 3 west (min x0). [] if nothing stands there.
static func _face_rect(spec: Dictionary, y: float, side: int) -> Array:
	var best: Array = []
	for rr in Massing.footprint_at(spec, y):
		var r: Rect2 = rr
		var f := [r.position.x, r.end.x, r.position.y, r.end.y]
		if best.is_empty():
			best = f
			continue
		match side:
			0:
				if f[3] > best[3]:
					best = f
			1:
				if f[2] < best[2]:
					best = f
			2:
				if f[1] > best[1]:
					best = f
			_:
				if f[0] < best[0]:
					best = f
	return best


## Max distance (m) a base may stand out past the lot line on side `side` of lot (c, r).
static func _protrusion(r: int, side: int) -> float:
	var main_s := (side == 1 and r == Plan.MAIN_AFTER_ROW - 1) or (side == 0 and r == Plan.MAIN_AFTER_ROW)
	return (Plan.MAIN - MAIN_CLEAR) * 0.5 if main_s else (Plan.SIDE - SIDE_CLEAR) * 0.5


## The stone of the depth dressing (bases, free towers): gen/paint.gd's paint as a 2-point ramp
## from the ground to PAL_HI (deco_kit palettes hold one ramp).
const PAL_HI := 300.0


static func _wall_pal() -> Array:
	return Paint.dk_pal("wall", "wall", Plan.ground_y(), PAL_HI)


static func _style(rng: RandomNumberGenerator, ribbed: bool) -> Dictionary:
	return {"ribbed": ribbed, "storey": rng.randf_range(3.5, 4.0), "pane_h": rng.randf_range(1.7, 2.6),
		"colors": DK.pane_colors(rng, 0.85, 0.04), "cols": [1, 2], "slot_p": 0.5, "pair_p": 0.3,
		"pn": Paint.dk_pal("pier", "flank", Plan.ground_y(), PAL_HI, Paint.FW), "pe": Paint.dk_pal("flank", "pier", Plan.ground_y(), PAL_HI, Paint.FW), "gap": 1.0, "calm": true}


# ---------------------------------------------------------------------------------------------
# Stepped bases

## Returns {spec index: top y of its base} for the towers that got one.
static func _bases(b, specs: Array) -> Dictionary:
	var out := {}
	var gy := Plan.ground_y()
	var dep := _depth()
	var p := _wall_pal()
	for i in specs.size():
		var spec: Dictionary = specs[i]
		if (spec["solids"] as Array).is_empty():
			continue
		var c := int(spec["c"])
		var r := int(spec["r"])
		var rng := _rng(c, r, 0x3A1C55E7)
		if rng.randf() > 0.6:
			continue
		var y1 := -dep * rng.randf_range(0.14, 0.42)
		if not DK.clear_of_layers(gy, y1, 8.0):
			continue
		# bounding box of everything standing between the ground and y1
		var bb: Array = []
		for s in spec["solids"]:
			if float(s["y0"]) < y1 and float(s["y1"]) > gy:
				var f := [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])]
				if bb.is_empty():
					bb = f
				else:
					bb = [minf(bb[0], f[0]), maxf(bb[1], f[1]), minf(bb[2], f[2]), maxf(bb[3], f[3])]
		if bb.is_empty():
			continue
		var lot := Plan.lot_rect(c, r)
		# room per side (n, s, e, w) up to the allowed line past the lot edge
		var room := [lot.end.y + _protrusion(r, 0) - bb[3], bb[2] - (lot.position.y - _protrusion(r, 1)),
			lot.end.x + _protrusion(r, 2) - bb[1], bb[0] - (lot.position.x - _protrusion(r, 3))]
		var e1 := []
		for k in 4:
			e1.append(minf(rng.randf_range(2.0, 6.0) if rng.randf() < 0.75 else 2.0, maxf(float(room[k]), 0.0)))
		if (e1[0] as float) < 1.5 or (e1[1] as float) < 1.5 or (e1[2] as float) < 1.5 or (e1[3] as float) < 1.5:
			continue
		var f1 := [bb[0] - e1[3], bb[1] + e1[2], bb[2] - e1[1], bb[3] + e1[0]]
		var top := y1
		# a second, wider step lower down
		if rng.randf() < 0.55:
			var y2 := y1 - dep * rng.randf_range(0.12, 0.3)
			if y2 > gy + 30.0:
				var e2 := []
				var ok := true
				for k in 4:
					var e := minf(float(e1[k]) + rng.randf_range(3.0, 9.0), float(room[k]))
					if e < float(e1[k]) + 1.5:
						ok = false
					e2.append(e)
				if ok:
					var f2 := [bb[0] - e2[3], bb[1] + e2[2], bb[2] - e2[1], bb[3] + e2[0]]
					DK.box_f(b, f2, gy, y2, p)
					DK.box_f(b, f1, y2, y1, p)
					_dress_block(b, rng, f2, gy, y2)
					_dress_block(b, rng, f1, y2, y1)
					out[i] = top
					stats["bases"] += 1
					continue
		DK.box_f(b, f1, gy, y1, p)
		_dress_block(b, rng, f1, gy, y1)
		Paint.edges_dk(f1, maxf(gy, DK._floor), y1)
		out[i] = top
		stats["bases"] += 1
	return out


## Sparse window columns on a base block.
static func _dress_block(b, rng: RandomNumberGenerator, f: Array, y0: float, y1: float) -> void:
	var st := _style(rng, false)
	st["cols"] = [0, 2]
	st["gap"] = 1.3
	for face in 4:
		var res := DK.dress_face(b, rng, face, f, y0, y1, st)
		stats["panes"] += int(res[1])


# ---------------------------------------------------------------------------------------------
# Facade dressing of the lots' own towers

## Pier sizes of the lot towers' facades (m): pier width, slot width, how far proud, share of
## the face the pier group covers.
const PIERS := {"w": [2.6, 6.5], "slot": [2.2, 5.0], "proud": [0.9, 1.6], "cover": [0.55, 0.95]}


## Stair units and lift shafts of a spec as [face, plane, t0, t1, y0, y1] (dress_face keeps piers off them).
static func _obstacles(spec: Dictionary) -> Array:
	var out: Array = []
	for st in spec.get("stairs", []):
		var ylo := Plan.layer_y(int(st["lo"]))
		out.append([int(st["face"]), float(st["e"]), float(st["a0"]), float(st["a1"]), ylo - 1.0,
			ylo + Massing.STAIR_RISE + Massing.DOOR_H + 2.0])
		var yhi := Plan.layer_y(int(st["hi"]))
		out.append([int(st["face"]), float(st["e"]), float(st["door"]) - Massing.DOOR_W - 1.0, float(st["door"]) + Massing.DOOR_W + 1.0,
			yhi - 1.0, yhi + Massing.DOOR_H + 2.0])
	for lf in spec.get("lifts", []):
		out.append([int(lf["face"]), float(lf["e"]), float(lf["t0"]) - 1.0, float(lf["t1"]) + 1.0, float(lf["y0"]) - 1.0, float(lf["y1"]) + 1.0])
	return out


## What stands on the lot towers' faces, per lot key: [face, plane, t0, t1, y0, y1] bands from the
## deck layout (walkway runs from just inside the deck slab to 4 m over the deck, shops, cantilevers)
## plus the stair units and lift shafts of _obstacles(). Piers and window columns break
## only there.
static func _bands(specs: Array) -> Dictionary:
	var lay: Dictionary = EmitDecks.plan_layout(specs)
	EmitDecks.pre_layout = lay
	EmitDecks.pre_specs = specs
	var out := {}
	for rn in lay["runs"]:
		var key: Vector2i = rn["key"]
		if not out.has(key):
			out[key] = []
		var f := int(rn["f"])
		var e := float(rn["e"])
		var y := float(rn["y"])
		out[key].append([f, e, float(rn["a"]) - 0.5, float(rn["b"]) + 0.5, y - PK.FASCIA_H + 0.1, y + 4.0])
		if not is_nan(float(rn["shop"])):
			var sp := float(rn["shop"])
			out[key].append([f, e, sp - 7.0, sp + 3.0, y - 1.0, y + 6.5])
		var ca: Array = rn["canti"]
		if not ca.is_empty():
			out[key].append([f, e, float(ca[0]) - 0.5, float(ca[1]) + 0.5, y + 10.0, y + 17.5])
	# (doorways are the upper ends of stair doors: _obstacles() has them)
	return out


static func _dress(b, specs: Array, base_top: Dictionary) -> void:
	var bands := _bands(specs)
	var lit_faces := {}
	var clock_lots := {}
	for hs in Signs.HOUSES:
		if String(hs["kind"]) == "clock":
			clock_lots[String(hs["lot"])] = true
	Signs.bands_of = {}
	Signs.zones_of = {}
	_deep_zone = {}
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var solids: Array = spec["solids"]
		if solids.is_empty():
			continue
		var c := int(spec["c"])
		var r := int(spec["r"])
		var key := Vector2i(c, r)
		var obst: Array = _obstacles(spec) + (bands.get(key, []) as Array)
		_ring_bays = []
		var cut: Dictionary = spec.get("top_cut", {})
		var bt: float = base_top.get(i, -1.0e9)
		# the face composition of this tower (dressing only: its own generator, never a layout one)
		var crng := _rng(c, r, 0x5EC0A7E1)
		var motif := String(Tops.pick(crng, MOTIFS, []))
		if clock_lots.has(String(spec["name"])):
			motif = "order_wide"   # the dial sits in the giant order's centre bay, made broad enough for it
		Signs.bands_of[String(spec["name"])] = obst
		var fronts := _fronts(c, r)
		# 1. plan every solid's faces: pieces [face, plane, t0, t1, o0, o1, y0, y1, kind],
		#    dark runs [face, plane, t0, t1, y0, y1], lit zones [face, plane, t0, t1, y0, y1, si]
		var pieces: Array = []
		var runs: Array = []
		var zones: Array = []
		var walls: Array = []   # [f, ya, yb, head] for the edge strips
		var heads: Array = []   # (pass 3, item 3) the near stone: the head of each piece's face
		var si := -1
		for s in solids:
			si += 1
			var hd := Paint.face_heads(solids, si)
			var f := [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])]
			var ya := maxf(maxf(float(s["y0"]), bt), DK._floor)
			var yb := float(s["y1"])
			if cut.has(si):
				# a blunt top (gen/emit_towers.gd) stands here: dress only the solid's own faces below it
				yb = minf(yb, float(cut[si]))
			if yb - ya < 10.0:
				continue
			walls.append([f, ya, yb, hd])
			var role := String(s.get("role", "shaft"))
			var big := not (role == "crown" or role == "roof") and yb - ya >= 30.0
			for face in 4:
				var frng := _rng(c, r, 0x5EC0A7E1 ^ (si * 8 + face + 1) * 0x9E3779B1)
				if big and fronts.has(face):
					_compose(frng, motif, face, f, ya, yb, si, obst, pieces, runs, zones)
				elif big and _outward(c, r, face):
					_ring_face(frng, face, f, ya, yb, obst, pieces, runs, si)
				else:
					_calm(frng, face, f, ya, yb, obst, runs, big, pieces)
			while heads.size() < pieces.size():
				var hh: float = hd[int(pieces[heads.size()][0])]
				heads.append([hh, hh, hh, hh])
		Signs.zones_of[String(spec["name"])] = zones
		# 2. the lit group (it lights the pieces round it)
		var g := _lit_group(spec, zones, obst)
		var srcs: Array = []
		var groups: Array = []
		if not g.is_empty():
			srcs.append(g["src"])
			groups.append(g)
			lit_faces[String(spec["name"])] = int(g["src"]["face"])
		# the canyon rows' extra groups (fix round 2), clear of the first group's layer gap
		var used: Array = [g["gap"]] if not g.is_empty() else []
		# (a clock house keeps its bays for the dial)
		for mode in ([] if clock_lots.has(String(spec["name"])) else ["side2", "low"]):
			var g2 := _lit_group(spec, zones, obst + _group_bands(groups), mode, used)
			if not g2.is_empty() and mode == "low" and _low_quiet(c, r):
				# (pass 3, item 1) rolled and placed (the same draws), but not drawn: its channel stays
				# reserved so the signs keep their places
				obst.append_array(_group_bands([g2]))
				stats["low_dropped"] = int(stats.get("low_dropped", 0)) + 1
				continue
			if not g2.is_empty():
				srcs.append(g2["src"])
				groups.append(g2)
				used.append(g2["gap"])
		# (pass 3, item 11) a faint tall strip in the bay of a face seen from the ring
		var g3 := _ring_lit(spec, obst + _group_bands(groups))
		if not g3.is_empty():
			srcs.append(g3["src"])
			groups.append(g3)
		# the signs (gen/signs.gd) keep off the groups' channels too
		obst.append_array(_group_bands(groups))
		# 3. draw (the near stone of the lot tower: gen/paint.gd near_on)
		var pi := -1
		for pc in pieces:
			pi += 1
			Paint.near_on(heads[pi])
			var ex: Array = []
			var sl: Array = []
			for s2 in srcs:
				if int(s2["face"]) == int(pc[0]) and float(pc[6]) < float(s2["y1"]) + 12.0 and float(pc[7]) > float(s2["y0"]) - 30.0:
					sl.append(s2)
					ex.append_array(Paint.src_cuts(s2))
			Paint.fbox(int(pc[0]), float(pc[1]), float(pc[2]), float(pc[3]), float(pc[4]), float(pc[5]), float(pc[6]), float(pc[7]), String(pc[8]), sl, ex, DK.F_ALL)
			if String(pc[8]) == "pier":
				if not DK.piers.has(key):
					DK.piers[key] = []
				DK.piers[key].append([int(pc[0]), float(pc[1]), float(pc[2]), float(pc[3]), float(pc[6]), float(pc[7]), float(pc[5])])
				stats["ribs"] += 1
		for rn in runs:
			DK.dark_run(b, int(rn[0]), float(rn[1]), float(rn[2]), float(rn[3]), float(rn[4]), float(rn[5]))
		for w in walls:
			Paint.near_on(w[3])
			Paint.edges_dk(w[0], w[1], w[2])
		for gg in groups:
			var gh: float = gg.get("head", NAN)
			Paint.near_on([gh, gh, gh, gh])
			_draw_group(b, gg)
		Paint.near_off()
	Signs.emit(b, specs, lit_faces)
	stats["signs"] = Signs.stats


## Face motifs of the lot towers (one per tower, on its composed faces; judging: "one composition
## per canyon-facing face, a few big moves from a small family, fewer and bigger"):
##   order    a giant order of four piers, the centre bay twice as wide and recessed (the side bays
##            filled half proud), a dark glass run in each side bay; the lit group in the centre bay
##   channel  two broad flanking masses from the corners and one tall channel between them
##   fin      a blank face with one deep fin standing off it; the lit group beside the fin
##   paired   broad corner piers and one pair of piers framing the middle, where the lit group stands
const MOTIFS := {"order": 3.0, "channel": 2.5, "fin": 1.5, "paired": 2.0}


## The composed faces of lot (c, r): the face looking onto the main canyon, and (off the canyon's
## two rows) the face looking toward the grid's middle (the D|E canyon). Every other face is calm.
static func _fronts(c: int, r: int) -> Array:
	var main_f := 1 if r < Plan.MAIN_AFTER_ROW else 0
	if r == Plan.MAIN_AFTER_ROW - 1 or r == Plan.MAIN_AFTER_ROW:
		return [main_f]
	return [main_f, 2 if c < Plan.COLS / 2 else 3]


## y segments of ya..yb free of the bands standing on (face, plane) over t0..t1 (m: margin).
static func _free_y(obst: Array, face: int, plane: float, t0: float, t1: float, ya: float, yb: float, m := 0.0, min_len := 4.0) -> Array:
	var out: Array = []
	for sg in DK._cut(ya, yb, DK._blocked(obst, face, plane, t0 - 0.5, t1 + 0.5, m)):
		if float(sg[1]) - float(sg[0]) >= min_len:
			out.append(sg)
	return out


static func _piece(pieces: Array, obst: Array, face: int, plane: float, t0: float, t1: float, o1: float, ya: float, yb: float, kind := "pier") -> void:
	for sg in _free_y(obst, face, plane, t0, t1, ya, yb):
		pieces.append([face, plane, t0, t1, -DK.EMBED, o1, sg[0], sg[1], kind])


static func _run(runs: Array, obst: Array, face: int, plane: float, t0: float, t1: float, ya: float, yb: float) -> void:
	for sg in _free_y(obst, face, plane, t0, t1, ya + 1.0, yb - 3.0, 0.5, 8.0):
		runs.append([face, plane, t0, t1, sg[0], sg[1]])


## One composed face (see MOTIFS).
static func _compose(rng: RandomNumberGenerator, motif: String, face: int, f: Array, ya: float, yb: float, si: int, obst: Array, pieces: Array, runs: Array, zones: Array) -> void:
	var fo := DK.face_of(f, face)
	var plane: float = fo[0]
	var lo: float = fo[1]
	var hi: float = fo[2]
	var L := hi - lo
	var yp := yb - 1.5     # pier heads stop under the parapet
	if L < 36.0:
		_calm(rng, face, f, ya, yb, obst, runs, true, pieces)
		return
	match motif:
		"order", "order_wide":
			var m := rng.randf_range(2.0, 4.0)
			var wp := clampf(L * rng.randf_range(0.065, 0.085), 4.5, 8.0)
			var pr := rng.randf_range(1.8, 2.6)
			var cwk := 1.8
			var bw := (L - 2.0 * m - 4.0 * wp) / (2.0 + cwk)
			if motif == "order_wide" and yp - ya > 80.0:
				# a clock house: the order stops under a plain attic that carries the dial
				# (gen/signs.gd looks for the "clock" zone first)
				zones.append([face, plane, lo + m, hi - m, yp - 30.0, yb, si, "clock"])
				yp -= 32.0
				# (fix round 2: the pier heads stood free under the attic like a row of stubs) one
				# continuous cornice across the whole order caps them
				_piece(pieces, obst, face, plane, lo + m - 0.6, hi - m + 0.6, pr + 0.4, yp - 1.6, yp + 2.6)
			var t := lo + m
			var bays: Array = []
			for k in 4:
				_piece(pieces, obst, face, plane, t, t + wp, pr, ya, yp)
				t += wp
				if k < 3:
					var w := bw * (cwk if k == 1 else 1.0)
					bays.append([t, t + w])
					t += w
			var pan := pr * 0.45
			for k in [0, 2]:
				var bb: Array = bays[k]
				_piece(pieces, obst, face, plane, float(bb[0]), float(bb[1]), pan, ya, yp - 4.0, "wall")
				var mid := (float(bb[0]) + float(bb[1])) * 0.5
				var dw := clampf(bw * 0.2, 1.6, 2.6)
				_run(runs, obst, face, plane + _out(face) * pan, mid - dw * 0.5, mid + dw * 0.5, ya, yp - 4.0)
			var cb: Array = bays[1]
			zones.append([face, plane, float(cb[0]), float(cb[1]), ya, yp, si])
			_deep_bay(pieces, obst, face, plane, float(cb[0]), float(cb[1]), ya, yp)
		"channel":
			var cw := clampf(L * rng.randf_range(0.13, 0.17), 10.0, 17.0)
			var cm := lo + L * rng.randf_range(0.42, 0.58)
			var pr := rng.randf_range(2.0, 2.8)
			_piece(pieces, obst, face, plane, lo + 0.0, cm - cw * 0.5, pr, ya, yp - 2.0)
			_piece(pieces, obst, face, plane, cm + cw * 0.5, hi, pr, ya, yp - 2.0)
			zones.append([face, plane, cm - cw * 0.5, cm + cw * 0.5, ya, yp, si])
			_deep_bay(pieces, obst, face, plane, cm - cw * 0.5, cm + cw * 0.5, ya, yp - 2.0)
			# the masses' arrises at the channel get the light edge (sky light on the corners)
			var ew := 0.9
			_piece(pieces, obst, face, plane, cm - cw * 0.5 - ew, cm - cw * 0.5, pr + 0.05, ya, yp - 2.0, "edge")
			_piece(pieces, obst, face, plane, cm + cw * 0.5, cm + cw * 0.5 + ew, pr + 0.05, ya, yp - 2.0, "edge")
		"fin":
			var fw := rng.randf_range(2.2, 3.2)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var fc := lo + L * (0.5 + side * rng.randf_range(0.14, 0.2))
			var fp := rng.randf_range(3.5, 5.0)
			# the fin keeps 3 m off every band (walkways, stair doors): never across a route
			for sg in DK._cut(ya, yp, DK._blocked(obst, face, plane, fc - fw * 0.5 - 3.0, fc + fw * 0.5 + 3.0, 3.0)):
				if float(sg[1]) - float(sg[0]) >= 8.0:
					pieces.append([face, plane, fc - fw * 0.5, fc + fw * 0.5, -DK.EMBED, fp, sg[0], sg[1], "pier"])
			# the lit zone beside the fin, toward the face's middle
			var z0 := fc + fw * 0.5 + 1.5 if side < 0.0 else fc - fw * 0.5 - 1.5 - 14.0
			zones.append([face, plane, z0, z0 + 14.0, ya, yp, si])
			# one dark run on the far side
			var dm := lo + L * (0.5 - side * 0.22)
			_run(runs, obst, face, plane, dm - 1.1, dm + 1.1, ya, yb)
		_:
			# paired
			var wc := clampf(L * 0.06, 4.0, 6.5)
			var pr := rng.randf_range(1.4, 2.0)
			_piece(pieces, obst, face, plane, lo, lo + wc, pr, ya, yp)
			_piece(pieces, obst, face, plane, hi - wc, hi, pr, ya, yp)
			var gap := rng.randf_range(10.0, 14.0)
			var wp := rng.randf_range(3.0, 4.0)
			var cm := lo + L * rng.randf_range(0.45, 0.55)
			_piece(pieces, obst, face, plane, cm - gap * 0.5 - wp, cm - gap * 0.5, pr + 0.6, ya, yp)
			_piece(pieces, obst, face, plane, cm + gap * 0.5, cm + gap * 0.5 + wp, pr + 0.6, ya, yp)
			zones.append([face, plane, cm - gap * 0.5, cm + gap * 0.5, ya, yp, si])
			_deep_bay(pieces, obst, face, plane, cm - gap * 0.5, cm + gap * 0.5, ya, yp)
			for q in [0.22, 0.78]:
				var dm: float = lo + L * q
				_run(runs, obst, face, plane, dm - 1.0, dm + 1.0, ya, yb)


## THE RECESSED BAY (fix round 2: "piers on PIER, the bay on DEEP, a real value step in the
## paint"): the open bay of a composition is painted DEEP, a thin panel DEEP_O proud of the wall
## (the wall itself belongs to gen/emit_towers.gd); a lit group placed in such a bay stands on the
## panel's face (_place shifts its plane), its glass and wash in front of it.
const DEEP_O := 0.3
static var _deep_zone := {}


static func _zone_key(face: int, plane: float, t0: float) -> String:
	return "%d|%.2f|%.2f" % [face, plane, t0]


static func _deep_bay(pieces: Array, obst: Array, face: int, plane: float, t0: float, t1: float, ya: float, yb: float) -> void:
	_piece(pieces, obst, face, plane, t0 - 0.05, t1 + 0.05, DEEP_O, ya, yb, "deep")
	_deep_zone[_zone_key(face, plane, t0)] = true


static func _out(face: int) -> float:
	return 1.0 if (face == 0 or face == 2) else -1.0


## True for a face of lot (c, r) that looks out of the grid (seen across the outer ring).
static func _outward(c: int, r: int, face: int) -> bool:
	return (r == 0 and face == 0) or (r == Plan.ROWS - 1 and face == 1) or (c == 0 and face == 3) or (c == Plan.COLS - 1 and face == 2)


## A FACE SEEN FROM THE RING (judging fix round 1: the calm faces read as grey boxes at 300 m):
## light pier / dark bay / light pier. Three broad pier fronts (RING_PIER wide, proud, the light
## PIER stone with its light edges), a DEEP recess channel at least 2 m wide in one bay and one
## tall dark glass channel in the other.
const RING_PIER := Vector2(6.0, 10.0)


static func _ring_face(rng: RandomNumberGenerator, face: int, f: Array, ya: float, yb: float, obst: Array, pieces: Array, runs: Array, si := -1) -> void:
	var fo := DK.face_of(f, face)
	var plane: float = fo[0]
	var lo: float = fo[1]
	var hi: float = fo[2]
	var L := hi - lo
	if L < 40.0:
		_calm(rng, face, f, ya, yb, obst, runs, true, pieces)
		return
	var wp := clampf(L * rng.randf_range(0.09, 0.12), RING_PIER.x, RING_PIER.y)
	var pr := rng.randf_range(2.0, 2.8)
	var yp := yb - 1.5
	var cm := lo + L * rng.randf_range(0.44, 0.56)
	# (fix round 2: three piers with a narrow recess read as an even stripe field at 300 m) one face
	# in four is a blank wall with a single fin; the others a giant order of four piers round a
	# DEEP centre bay at least a third of the face wide, the side bays plain with one dark run
	if rng.randf() < 0.25:
		var fw := rng.randf_range(2.6, 3.4)
		var fc := lo + L * (0.5 + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.12, 0.2))
		for sg in DK._cut(ya, yp, DK._blocked(obst, face, plane, fc - fw * 0.5 - 3.0, fc + fw * 0.5 + 3.0, 3.0)):
			if float(sg[1]) - float(sg[0]) >= 8.0:
				pieces.append([face, plane, fc - fw * 0.5, fc + fw * 0.5, -DK.EMBED, rng.randf_range(4.0, 5.5), sg[0], sg[1], "pier"])
		return
	var cb := clampf(L * rng.randf_range(0.34, 0.4), 12.0, 40.0)
	var xs := [lo, cm - cb * 0.5 - wp, cm + cb * 0.5, hi - wp]
	for x0: float in xs:
		_piece(pieces, obst, face, plane, x0, x0 + wp, pr, ya, yp)
		# the pier's arrises: a soft lighter edge
		_piece(pieces, obst, face, plane, x0, x0 + 1.0, pr + 0.05, ya, yp, "edge")
		_piece(pieces, obst, face, plane, x0 + wp - 1.0, x0 + wp, pr + 0.05, ya, yp, "edge")
	_piece(pieces, obst, face, plane, cm - cb * 0.5, cm + cb * 0.5, DEEP_O, ya, yp - 3.0, "deep")
	_ring_bays.append([face, plane, cm - cb * 0.5, cm + cb * 0.5, ya, yp - 3.0, si])
	for bb: Array in [[lo + wp, cm - cb * 0.5 - wp], [cm + cb * 0.5 + wp, hi - wp]]:
		var bw: float = float(bb[1]) - float(bb[0])
		if bw < 6.0:
			continue
		var mid := (float(bb[0]) + float(bb[1])) * 0.5
		var gw := clampf(bw * 0.2, 1.6, 2.6)
		_run(runs, obst, face, plane, mid - gw * 0.5, mid + gw * 0.5, ya, yb)


## THE RING FACES' FEW WARM MARKS (pass 3, item 11: from the ring views, v5 and v6, the grid's
## outward faces showed no warm light at all, "darker and deader than the concept's scatter of
## faint warm windows"): a lot tower whose face looks out of the grid (_ring_face, the giant order
## round a DEEP centre bay) takes, at RING_FACE_LIT_P, ONE tall bare strip (two at RING_FACE_PAIR_P,
## the second shorter) in that bay, no frame and no wash, standing on the bay's panel, in a layer gap of RING_FACE_GAPS (high:
## the ring views look across from 600 m up, the lower gaps are under their frames). Seen from the ring at 300-600 m the haze dims it to a faint slit. Its own generator (dressing).
const RING_FACE_LIT_P := 0.85
## its panes take more of the haze than a canyon group's (Paint.LIT_FW): faint at 300-600 m
const RING_FACE_FW := 0.8
const RING_FACE_PAIR_P := 0.3
const RING_FACE_GAPS := {5: 1.0, 6: 1.0, 7: 0.7}
static var _ring_bays: Array = []


static func _ring_lit(spec: Dictionary, bands: Array) -> Dictionary:
	if _ring_bays.is_empty():
		_why("nobay")
		return {}
	var rng := _rng(int(spec["c"]), int(spec["r"]), 0x7A11E5C3)
	if rng.randf() > RING_FACE_LIT_P:
		_why("p")
		return {}
	var k := int(Tops.pick(rng, _str_keys(RING_FACE_GAPS), []))
	var hh := rng.randf_range(30.0, 46.0)
	var pair := rng.randf() < RING_FACE_PAIR_P
	var sw := rng.randf_range(1.4, 1.8)
	var lift := rng.randf_range(0.25, 0.45)
	var pick := rng.randf()
	var ty := rng.randf()
	# the bays whose stretch holds the gap (from the gap picked, then the others up and down)
	var fits: Array = []
	for kk in [k, k + 1, k - 1, k + 2, k - 2]:
		if not RING_FACE_GAPS.has(kk):
			continue
		for bay2 in _ring_bays:
			var lo2 := maxf(Plan.layer_y(kk) + 20.0, float(bay2[4]) + Paint.CH_BELOW + 2.0)
			var hi2 := minf((Plan.layer_y(kk + 1) if kk + 1 < Plan.LAYER_COUNT else Plan.layer_y(kk) + 100.0) - 8.0, float(bay2[5]) - Paint.CH_ABOVE - 2.0)
			if hi2 - lo2 >= 26.0:
				fits.append([bay2, lo2, hi2])
		if not fits.is_empty():
			break
	if fits.is_empty():
		_why("short")
		return {}
	var fit: Array = fits[mini(int(pick * fits.size()), fits.size() - 1)]
	var bay: Array = fit[0]
	var face := int(bay[0])
	var g_lo: float = fit[1]
	var g_hi: float = fit[2]
	hh = minf(hh, g_hi - g_lo)
	var y0 := g_lo + (g_hi - g_lo - hh) * ty
	var y1 := y0 + hh
	var n := 2 if pair else 1
	var gap := sw * 0.9
	var tot := n * sw + (n - 1) * gap
	var fw := Paint.FRAME_W + Paint.CH_PAD + 0.3
	if float(bay[3]) - float(bay[2]) < tot + 2.0 * fw + 4.0:
		_why("narrow")
		return {}
	var t0 := (float(bay[2]) + float(bay[3]) - tot) * 0.5
	var plane := float(bay[1]) + _out(face) * DEEP_O
	if not _face_free(bands, face, plane, t0 - fw, t0 + tot + fw, y0 - Paint.CH_BELOW - 2.0, y1 + Paint.CH_ABOVE + 3.0):
		_why("band")
		return {}
	var strips: Array = []
	for i in n:
		strips.append([t0 + i * (sw + gap), t0 + i * (sw + gap) + sw])
	var s := Paint.group_src(face, plane, t0, t0 + tot, y0, y1)
	if pair:
		s["short"] = [1, lift * hh]
	var g := {"src": s, "strips": strips, "zone": true, "gap": k, "bare": true, "head": Paint.face_heads(spec["solids"], int(bay[6]))[face] if int(bay[6]) >= 0 else NAN}
	stats["ring_lit"] = int(stats.get("ring_lit", 0)) + 1
	if not stats.has("lit_at"):
		stats["lit_at"] = []
	stats["lit_at"].append("%s f%d y%d-%d ring" % [String(spec["name"]), face, int(y0), int(y1)])
	return g


static func _why(k: String) -> void:
	if not stats.has("ring_why"):
		stats["ring_why"] = {}
	stats["ring_why"][k] = int(stats["ring_why"].get(k, 0)) + 1


## A calm face: two broad corner piers (CALM_CORNER wide at most) framing the plain wall, and one
## or two dark glass runs.
const CALM_CORNER := 5.5


static func _calm(rng: RandomNumberGenerator, face: int, f: Array, ya: float, yb: float, obst: Array, runs: Array, big: bool, pieces: Array) -> void:
	var fo := DK.face_of(f, face)
	var L: float = float(fo[2]) - float(fo[1])
	if not big or L < 20.0:
		return
	if L >= 40.0:
		var wc := clampf(L * 0.05, 3.5, CALM_CORNER)
		var pr := rng.randf_range(1.0, 1.5)
		_piece(pieces, obst, face, float(fo[0]), float(fo[1]), float(fo[1]) + wc, pr, ya, yb - 1.5)
		_piece(pieces, obst, face, float(fo[0]), float(fo[2]) - wc, float(fo[2]), pr, ya, yb - 1.5)
	var n := 1 if (L < 60.0 or rng.randf() < 0.45) else 2
	for k in n:
		var q := 0.5 if n == 1 else (0.3 if k == 0 else 0.7)
		var m: float = float(fo[1]) + L * (q + rng.randf_range(-0.05, 0.05))
		var w := rng.randf_range(2.0, 2.8)
		_run(runs, obst, face, float(fo[0]), m - w * 0.5, m + w * 0.5, ya, yb)


## LIT GROUP (few windows, the owner's rule): some lot towers get ONE group of two or three tall
## narrow lit strips on one face that looks onto a canyon the player uses (the main canyon from its
## two rows; the D|E canyon, which the start view looks up, from columns D and E; else toward the
## grid's middle). Every other window run is dark glass.
## WHERE THEY ARE SEEN: the group stands in a layer gap between LIT_GAPS (y about 100-470 m), clear
## of the decks' bands; on a composed face in its lit zone (the centre bay, the channel, beside the
## fin, between the paired piers), in a frame (sill, jambs, head) that its light falls on, with the
## spill on the wall round it (gen/paint.gd).
const LIT_P := 0.3
const LIT_P_SEEN := 0.6
## The main canyon is the long view every player looks down: each of its generated towers has a group.
const LIT_P_CANYON := 1.0
## Layer gaps (above layer k) a group may stand in, with weights.
const LIT_GAPS := {1: 0.7, 2: 1.0, 3: 0.8, 4: 1.2, 5: 0.8}
const LIT_COL := Color("#d08e4d")
## CORNER GROUPS: on the main canyon's rows, columns B..H, the group stands on the face that looks
## ALONG the canyon (west from C on, east on B) at the corner next to the canyon, where that face
## shows past the neighbouring lot (a calm face there). Smaller than a shaft group.
## The canyon's FREE TOWERS get one too, at FREE_LIT_P, under their heads on the face looking along
## the canyon (west east of FREE_LIT_SPLIT, else east).
const FREE_LIT_P := 0.6
const FREE_LIT_SPLIT := -250.0
const CORNER_H := Vector2(16.0, 26.0)
const CORNER_W := Vector2(1.0, 1.3)
## (painted light of a group: Paint.group_src, light falling down onto its sill and reveals)


## The lit group of a lot tower (not drawn): {"src": Paint source, "strips": [[t0, t1], ...]} or {}.
## EXTRA GROUPS (fix round 2: the canyon went dead, "the painting's depth holds a scatter of paired
## warm windows that lead the eye into the canyon"): on the main canyon's two rows a lot tower may
## carry, besides its corner group, a second corner group in another layer gap (SIDE2_P, seen down
## the canyon at mid depth) and a group low on its canyon face (LOW_P, gaps LOW_GAPS: the walls the
## lower walkways look at). Each from its own generator (dressing only).
const SIDE2_P := 0.55
const LOW_P := 0.75
const LOW_GAPS := {0: 1.0, 1: 1.0, 2: 0.6}
## The grid's two middle columns (D, E) off the canyon's rows stand in the depth of the start view
## up the D|E canyon: their extra groups go into their composed faces' bays (zone only), the face
## toward the middle in another gap and the main face in MID_GAPS (the heights that view sees).
const MID_GAPS := {2: 1.0, 3: 1.0, 4: 0.8}


static func _lit_group(spec: Dictionary, zones: Array, bands: Array, mode := "", used_gaps := []) -> Dictionary:
	var c := int(spec["c"])
	var r := int(spec["r"])
	var rng := _rng(c, r, 0x4C17A5E3 if mode == "" else (0x2B91D0C7 if mode == "side2" else 0x6E05A3B9))
	# (the canyon's end columns stand beside the down-canyon views: a group there fills the frame)
	var canyon_row := (r == Plan.MAIN_AFTER_ROW - 1 or r == Plan.MAIN_AFTER_ROW) and c > 0
	var mid_col := c == Plan.COLS / 2 - 1 or c == Plan.COLS / 2
	if mode != "" and not canyon_row and not mid_col:
		return {}
	var p := LIT_P_CANYON if canyon_row else (LIT_P_SEEN if mid_col else LIT_P)
	if mode == "side2":
		p = SIDE2_P
	elif mode == "low":
		p = LOW_P
	if rng.randf() > p:
		return {}
	var face: int
	var corner := canyon_row and mode != "low"
	if mode == "low":
		face = 1 if r < Plan.MAIN_AFTER_ROW else 0
	elif mode == "side2" and not canyon_row:
		face = 2 if c < Plan.COLS / 2 else 3
	elif canyon_row:
		face = 3 if c >= 2 else 2
	elif r == Plan.MAIN_AFTER_ROW - 1:
		face = 1
	elif r == Plan.MAIN_AFTER_ROW:
		face = 0
	elif mid_col or rng.randf() < 0.5:
		face = 2 if c < Plan.COLS / 2 else 3
	else:
		face = 1 if r < Plan.MAIN_AFTER_ROW else 0
	var h := rng.randf_range(28.0, 46.0)
	# one or two tall strips (fix round 1: taller and narrower, the painting's slits)
	var n := rng.randi_range(1, 2)
	var gaps: Array = []
	var pool := (LOW_GAPS if mode == "low" else LIT_GAPS).duplicate()
	if mode == "low" and not canyon_row:
		pool = MID_GAPS.duplicate()
	for ug in used_gaps:
		pool.erase(int(ug))
	if canyon_row:
		pool.erase(5)   # over the canyon views' frame top (y 330 + about 25 degrees at 200-300 m)
	while not pool.is_empty():
		var k := int(Tops.pick(rng, _str_keys(pool), []))
		gaps.append(k)
		pool.erase(k)
	for k: int in gaps:
		var g_lo := Plan.layer_y(k) + 20.0
		var g_hi := Plan.layer_y(k + 1) - 8.0
		var hh := minf(h, g_hi - g_lo)
		if corner:
			hh = minf(lerpf(CORNER_H.x, CORNER_H.y, rng.randf()), g_hi - g_lo)
		if hh < (CORNER_H.x if corner else 22.0):
			continue
		var y0 := g_lo + (g_hi - g_lo - hh) * rng.randf()
		var y1 := y0 + hh
		# the widest solid standing over the whole stretch (a twin: either shaft)
		var sh = null
		var shi := -1
		var ii := -1
		for s in spec["solids"]:
			ii += 1
			if float(s["y0"]) <= y0 - Paint.SILL_H and float(s["y1"]) >= y1 + 4.0 and (sh == null or _face_len(s, face) > _face_len(sh, face)):
				sh = s
				shi = ii
		if sh == null:
			continue
		# its glass channel runs on above and below, clear of the layers' decks and cantilevers
		var g := _place(rng, sh, shi, face, y0, y1, n, corner, r == Plan.MAIN_AFTER_ROW - 1, zones, bands,
			maxf(Plan.layer_y(k) + 19.0, float(sh["y0"]) + 2.0), minf(Plan.layer_y(k + 1) - 4.0, float(sh["y1"]) - 3.0), mode == "low" or (mode != "" and not canyon_row))
		if not g.is_empty():
			g["head"] = Paint.face_heads(spec["solids"], shi)[face]
			stats["lit_groups"] += 1
			stats["lit_strips"] += (g["strips"] as Array).size()
			if not stats.has("lit_at"):
				stats["lit_at"] = []
			stats["lit_at"].append("%s f%d y%d-%d%s%s" % [String(spec["name"]), face, int(y0), int(y1), " corner" if corner else (" zone" if g.get("zone", false) else ""), (" " + mode) if mode != "" else ""])
			g["gap"] = k
			return g
	return {}


## (pass 3, item 1) A LOW group is the nearest warm light to a walker or a flyer in the canyon: on
## the lot's canyon face at the lower layers, 20-60 m from the camera. Beside a hero it outshone it
## (v8: B3's low group 1.9 % of the frame beside THE ORPHEON). The rule: no low group on a capped
## lot (Plan.LAYER_CAPS: it was cut so that a hand-built building behind it shows), nor on a lot
## with a hand-built lot across its low face or beside it in its row (the hero stands in the same
## frame). The background's warm light near a hero stays the hero's.
static func _low_quiet(c: int, r: int) -> bool:
	if Plan.layer_cap(c, r) < Plan.LAYER_COUNT - 1:
		return true
	var across := r + 1 if r < Plan.MAIN_AFTER_ROW else r - 1
	for nb in [Vector2i(c, across), Vector2i(c - 1, r), Vector2i(c + 1, r)]:
		if nb.x >= 0 and nb.x < Plan.COLS and nb.y >= 0 and nb.y < Plan.ROWS and Plan.is_handbuilt(nb.x, nb.y):
			return true
	return false


static func _str_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[str(k)] = d[k]
	return out


static func _face_len(s: Dictionary, face: int) -> float:
	return float(s["x1"]) - float(s["x0"]) if face < 2 else float(s["d1"]) - float(s["d0"])


## Where a group of n strips goes on solid sh's face between y0 and y1: in a lit zone of that face
## (centred), else at the canyon corner (corner groups), else loose near the face's middle; {} if
## something stands there. Strips: [t0, t1] each; the source covers the whole group.
static func _place(rng: RandomNumberGenerator, sh: Dictionary, shi: int, face: int, y0: float, y1: float, n: int, corner: bool, north_row: bool, zones: Array, bands: Array,
		cy_lo := -INF, cy_hi := INF, zone_only := false) -> Dictionary:
	var f := [float(sh["x0"]), float(sh["x1"]), float(sh["d0"]), float(sh["d1"])]
	var fo := DK.face_of(f, face)
	var plane: float = fo[0]
	var sw := lerpf(CORNER_W.x, CORNER_W.y, rng.randf()) if corner else rng.randf_range(1.3, 1.7)
	var gap := sw * rng.randf_range(0.8, 1.1)
	var tot := n * sw + (n - 1) * gap
	var fw := Paint.FRAME_W + Paint.CH_PAD + 0.3
	var t0 := 0.0
	var is_zone := false
	var placed := false
	if not corner:
		for z in zones:
			if int(z[0]) == face and int(z[6]) == shi and (z as Array).size() == 7 and float(z[4]) <= y0 - Paint.SILL_H and float(z[5]) >= y1 + 1.2:
				var zw: float = float(z[3]) - float(z[2])
				if zw < tot + 2.0 * fw:
					n = maxi(2, n - 1)
					tot = n * sw + (n - 1) * gap
				if zw >= tot + 2.0 * fw:
					t0 = (float(z[2]) + float(z[3]) - tot) * 0.5
					placed = true
					is_zone = true
					if _deep_zone.has(_zone_key(face, float(z[1]), float(z[2]))):
						plane += _out(face) * DEEP_O
					break
	if not placed and zone_only:
		return {}
	if not placed:
		var L: float = float(fo[2]) - float(fo[1])
		if L < tot + 2.0 * fw + 8.0:
			return {}
		if corner:
			var inset := rng.randf_range(1.2, 2.0) + fw + CALM_CORNER
			t0 = float(fo[1]) + inset if north_row else float(fo[2]) - inset - tot
		else:
			t0 = float(fo[1]) + (L - tot) * rng.randf_range(0.3, 0.7)
	# nothing that stands on the face there (walkways, stair doors, lift shafts): the channel's full
	# height if it is free, else the lit stretch alone
	var cy0 := maxf(y0 - Paint.CH_BELOW, cy_lo)
	var cy1 := minf(y1 + Paint.CH_ABOVE, cy_hi)
	if not _face_free(bands, face, plane, t0 - fw, t0 + tot + fw, cy0 - 2.0, cy1 + 3.0):
		cy0 = y0 - Paint.SILL_H - 0.5
		cy1 = y1 + 0.5
		if not _face_free(bands, face, plane, t0 - fw, t0 + tot + fw, y0 - Paint.SILL_H - 2.0, y1 + 3.0):
			return {}
	var strips: Array = []
	for k in n:
		strips.append([t0 + k * (sw + gap), t0 + k * (sw + gap) + sw])
	var s := Paint.group_src(face, plane, t0, t0 + tot, y0, y1)
	s["cy0"] = minf(cy0, y0 - Paint.SILL_H - 0.5)
	s["cy1"] = maxf(cy1, y1 + 0.5)
	return {"src": s, "strips": strips, "zone": is_zone}


## The channels of groups already placed, as bands (a later group or a sign keeps off them).
static func _group_bands(groups: Array) -> Array:
	var out: Array = []
	for g in groups:
		var s: Dictionary = g["src"]
		out.append([int(s["face"]), float(s["plane"]), float(s["t0"]) - 4.0, float(s["t1"]) + 4.0,
			float(s.get("cy0", float(s["y0"]) - Paint.CH_BELOW)) - 4.0, float(s.get("cy1", float(s["y1"]) + Paint.CH_ABOVE)) + 4.0])
	return out


static func _face_free(bands: Array, face: int, plane: float, t0: float, t1: float, y0: float, y1: float) -> bool:
	for bd in bands:
		if int(bd[0]) == face and absf(float(bd[1]) - plane) < 0.5 and float(bd[4]) < y1 and float(bd[5]) > y0 \
				and t1 > float(bd[2]) and t0 < float(bd[3]):
			return false
	return true


## Draw a group: its frame (lit reveals and sill), the spill on the wall, the panes.
static func _draw_group(b, g: Dictionary) -> void:
	if g.get("bare", false):
		# (pass 3, item 11) a ring face's faint strip: the panes in their dark glass, no frame, no wash
		Paint.group(b, g["src"], g["strips"], DK.c_fw(LIT_COL, RING_FACE_FW), false, false)
		return
	Paint.group(b, g["src"], g["strips"], DK.c_fw(LIT_COL, Paint.LIT_FW))


# ---------------------------------------------------------------------------------------------
# Viaducts across the main canyon (below layer 0): flat-crowned arches with rounded upper
# corners, piers running down to the ground.

## Returns [[x0, x1, y_top], ...].
static func _viaducts(b, by: Dictionary) -> Array:
	var out: Array = []
	var rng := _rng(-77, -77, 0x51ED270B)
	var dep := _depth()
	var gy := Plan.ground_y()
	var cols: Array = range(Plan.COLS)
	var want := 4
	var tries := 0
	while out.size() < want and not cols.is_empty() and tries < 12:
		tries += 1
		var c: int = cols.pop_at(rng.randi_range(0, cols.size() - 1))
		var n: Dictionary = by.get(Vector2i(c, Plan.MAIN_AFTER_ROW - 1), {})
		var s: Dictionary = by.get(Vector2i(c, Plan.MAIN_AFTER_ROW), {})
		if n.is_empty() or s.is_empty():
			continue
		var yt := -dep * rng.randf_range(0.1, 0.48)
		if not out.is_empty():
			# keep different viaducts at clearly different heights
			for v in out:
				if absf(float(v[2]) - yt) < dep * 0.08:
					yt -= dep * 0.12
		var fh := rng.randf_range(3.0, 4.2)
		var sp := rng.randf_range(2.5, 6.0)
		var yc := yt - fh - sp
		if yc < gy + 40.0 or not DK.clear_of_layers(yc, yt + 1.2, 10.0):
			continue
		var fn_hi := _face_rect(n, yt - 0.5, 1)
		var fs_hi := _face_rect(s, yt - 0.5, 0)
		if fn_hi.is_empty() or fs_hi.is_empty():
			continue
		var T := rng.randf_range(9.0, 13.0)
		var xa := maxf(fn_hi[0], fs_hi[0]) + T * 0.5 + 3.0
		var xb := minf(fn_hi[1], fs_hi[1]) - T * 0.5 - 3.0
		if xb <= xa:
			continue
		var xc := rng.randf_range(xa, xb)
		var ds: float = fs_hi[3]
		var dn: float = fn_hi[2]
		# one that would land on a hand-built lot (Plan.DEPTH_AS_GENERATED) is rolled, not built
		var hb := Plan.is_handbuilt(c, Plan.MAIN_AFTER_ROW - 1) or Plan.is_handbuilt(c, Plan.MAIN_AFTER_ROW)
		_viaduct(b, rng, xc - T * 0.5, xc + T * 0.5, ds, dn, yt, fh, yc, not hb)
		# (a rolled-but-not-built one stays in the list, so the free towers and crossings keep clear of
		# it as before, flagged for the layout dump)
		out.append([xc - T * 0.5, xc + T * 0.5, yt, "rolled"] if hb else [xc - T * 0.5, xc + T * 0.5, yt])
		stats["viaducts"] += 0 if hb else 1
	return out


static func _viaduct(b, rng: RandomNumberGenerator, x0: float, x1: float, ds: float, dn: float, yt: float, fh: float, yc: float, build := true) -> void:
	var gy := Plan.ground_y()
	var S := dn - ds
	var k := 2
	var roll := rng.randf()
	if roll < 0.25:
		k = 1
	elif roll > 0.85:
		k = 3
	var P := rng.randf_range(6.0, 10.0)
	var Pe := P * 0.6
	var Wo := (S - 2.0 * Pe - (k - 1) * P) / k
	if Wo < 3.0 * P:
		k = 1
		Wo = S - 2.0 * Pe
	var r := clampf(Wo * rng.randf_range(0.18, 0.3), 4.0, (yc - gy) * 0.5)
	if not build:
		return   # every random draw above is taken, so the next viaducts stay as they were
	var arch := DK.pal(Color("#18262d"), Color("#1d2c34"), DK.UNDER)
	var deck := DK.pal(DK.FASCIA, DK.FASCIA, DK.ROOF)
	# fascia band over the whole span, a little proud of the spandrel faces
	DK.box(b, x0 - 1.0, x1 + 1.0, yt - fh, yt, ds - DK.EMBED, dn + DK.EMBED, deck, DK.F_E | DK.F_W | DK.F_TOP | DK.F_BOT)
	# piers and openings, south to north
	var d := ds
	var piers: Array = [[ds - DK.EMBED, ds + Pe]]
	var opens: Array = []
	d = ds + Pe
	for i in k:
		opens.append([d, d + Wo])
		d += Wo
		if i < k - 1:
			piers.append([d, d + P])
			d += P
	piers.append([dn - Pe, dn + DK.EMBED])
	for pr in piers:
		var m := DK.F_E | DK.F_W
		if float(pr[0]) > ds:
			m |= DK.F_S
		if float(pr[1]) < dn:
			m |= DK.F_N
		DK.box(b, x0, x1, gy, yc, pr[0], pr[1], arch, m)
		DK.box(b, x0, x1, yc, yt - fh, pr[0], pr[1], arch, DK.F_E | DK.F_W)
	for o in opens:
		DK.box(b, x0, x1, yc, yt - fh, o[0], o[1], arch, DK.F_E | DK.F_W | DK.F_BOT)
		DK.fillet_x(b, x0, x1, o[0], yc, r, 1.0, arch)
		DK.fillet_x(b, x0, x1, o[1], yc, r, -1.0, arch)


# ---------------------------------------------------------------------------------------------
# Free-standing slim towers in the main canyon, crowns and spires deep below layer 0

## DEPTH TOWERS: slim towers standing in the main canyon in two staggered rows north and south
## of its centre line (never on a canyon's centre line: at least DEPTH_OFF_AXIS from every side
## canyon's axis and from the main canyon's), each a plain silhouette with setbacks, a crown and
## often a spire, and a sparse column or two of pale slits. Their crowns rise out of the haze to
## just under the lowest layer anything can cross above them (column cap: the lowest layer both
## lots of that column carry, i.e. where a bridge may span the main canyon, minus DEPTH_UNDER; the
## hand-built lots and the spawn bridge count as carrying their layer), so looking down or along
## the canyon from any layer you count several layers of towers at different depths and heights.
## Returns [[x0, x1, top], ...].
const DEPTH_UNDER := 26.0
const DEPTH_OFF_AXIS := 22.0


static func _column_cap(by: Dictionary, c: int) -> float:
	var n: Dictionary = by.get(Vector2i(c, Plan.MAIN_AFTER_ROW - 1), {})
	var s: Dictionary = by.get(Vector2i(c, Plan.MAIN_AFTER_ROW), {})
	var ln: Array = (n.get("layers", []) as Array).duplicate()
	var ls: Array = (s.get("layers", []) as Array).duplicate()
	if String(n.get("type", "")) == "handbuilt":
		ln.append(Plan.SPAWN_LAYER)
	if String(s.get("type", "")) == "handbuilt":
		ls.append(Plan.SPAWN_LAYER)
	var cap := 1.0e9
	for li in ln:
		if ls.has(li):
			cap = minf(cap, Plan.layer_y(int(li)))
	if cap > 1.0e8:
		# no layer in common (no bridge possible): under the lowest deck of either side
		for li in ln + ls:
			cap = minf(cap, Plan.layer_y(int(li)))
	if cap > 1.0e8:
		cap = 0.0
	return cap - DEPTH_UNDER


## True when the column holds a hand-built lot (its own viaduct and piers stand in the canyon's south half).
static func _handbuilt_col(by: Dictionary, c: int) -> bool:
	for r in [Plan.MAIN_AFTER_ROW - 1, Plan.MAIN_AFTER_ROW]:
		if String((by.get(Vector2i(c, r), {}) as Dictionary).get("type", "")) == "handbuilt":
			return true
	return false


static func _free_towers(b, vias: Array, by := {}) -> Array:
	var out: Array = []
	var rng := _rng(-91, -91, 0x2F6B1D37)
	var dep := _depth()
	var gy := Plan.ground_y()
	var p := _wall_pal()
	var main_mid := Plan.D_TOP - Plan.MAIN_AFTER_ROW * Plan.PITCH + Plan.SIDE - Plan.MAIN * 0.5
	var want := rng.randi_range(26, 32)
	var tries := 0
	var last_form := ""
	var x_lo := Plan.X0 + 10.0
	var x_hi := -Plan.X0 - 10.0
	while out.size() < want and tries < 160:
		tries += 1
		var wx := rng.randf_range(10.0, 22.0)
		var wd := rng.randf_range(10.0, 16.0)
		var xc := rng.randf_range(x_lo, x_hi)
		var row := -1.0 if rng.randf() < 0.5 else 1.0
		var ok := true
		# off every side canyon's axis, off the spawn bridge
		for c in range(1, Plan.COLS):
			var ax := Plan.X0 + c * Plan.PITCH - Plan.SIDE * 0.5
			if absf(xc - ax) < DEPTH_OFF_AXIS + wx * 0.5:
				ok = false
		if absf(xc - Plan.SPAWN_X) < Plan.SPAWN_BRIDGE_W + wx * 0.5 + 6.0:
			ok = false
		for t in out:
			if absf((float(t[0]) + float(t[1])) * 0.5 - xc) < 30.0 and float(t[3]) == row:
				ok = false
		for v in vias:
			if xc + wx * 0.5 > float(v[0]) - 12.0 and xc - wx * 0.5 < float(v[1]) + 12.0:
				ok = false
		if not ok:
			continue
		var col := int(floor((xc - Plan.X0) / Plan.PITCH))
		var cap := _column_cap(by, clampi(col, 0, Plan.COLS - 1)) if not by.is_empty() else -10.0
		# a tower straddling a side canyon crossing must stay under both columns' caps
		var col2 := int(floor((xc + wx * 0.5 - Plan.X0) / Plan.PITCH))
		var col1 := int(floor((xc - wx * 0.5 - Plan.X0) / Plan.PITCH))
		for cc in [col1, col2]:
			if not by.is_empty():
				cap = minf(cap, _column_cap(by, clampi(cc, 0, Plan.COLS - 1)))
				if row < 0.0 and _handbuilt_col(by, clampi(cc, 0, Plan.COLS - 1)):
					ok = false
		if not ok:
			continue
		var dc := main_mid + row * rng.randf_range(DEPTH_OFF_AXIS, Plan.MAIN * 0.5 - 14.0 - wd * 0.5)
		var lo_top := gy + dep * 0.35
		if cap < lo_top + 20.0:
			cap = -10.0
		var top := lerpf(lo_top, cap, pow(rng.randf(), 0.6))
		var f := [xc - wx * 0.5, xc + wx * 0.5, dc - wd * 0.5, dc + wd * 0.5]
		if Plan.tower_keep_clear(f):
			# a named keep-clear (Plan.TOWER_KEEP_CLEAR): the tower is built into throwaway buffers,
			# so it draws exactly the same random numbers and keeps its place in `out` (spacing,
			# count, the next towers' dressing seeds, the crossings): every other tower is unchanged.
			# DK batches boxes in its own pending arrays: those are cut back to their old length.
			var keep := [b.surf, b.win, b.glowbuf, b.over, b.target]
			var nv := DK._v.size()
			var nw := DK._wv.size()
			var gb = b.surf.get_script()
			b.surf = gb.new()
			b.win = gb.new()
			b.glowbuf = gb.new()
			b.over = gb.new()
			b.target = b.surf
			# one kept clear in front of a Plan.DEPTH_AS_GENERATED lot (the street, 2026-12-09) also
			# rolls its blunt top as if it were built (thrown away with the rest), so the next free
			# tower's top avoids the same form as before the street (last_form) and the hall spacing
			# (Tops.halls) is as before: the street shifts no other tower's top
			var as_gen := false
			for cc in [col1, col2]:
				var ci := clampi(cc, 0, Plan.COLS - 1)
				for rr in [Plan.MAIN_AFTER_ROW - 1, Plan.MAIN_AFTER_ROW]:
					as_gen = as_gen or Plan.DEPTH_AS_GENERATED.has(Plan.lot_name(ci, rr))
			var kgot := {}
			var kform := "attic"
			var ktop := Tops.dk_top(b, "attic", p, Tops.rng_of(0))
			if as_gen:
				var ktrng := Tops.rng_of(Plan.lot_seed(-91, out.size()) ^ 0x70B5EED1)
				kform = Tops.pick(ktrng, Tops.WEIGHTS["canyon"], [last_form])
				ktop = Tops.dk_top(b, kform, p, ktrng, Tops.WEIGHTS["canyon"], [last_form], false, kgot)
			DK.tower(b, rng, f, gy, top, {"pal": p, "spire_p": 0.65, "max_y": cap, "setback_p": 0.7, "top": ktop})
			if as_gen:
				last_form = String(kgot.get("form", kform))
			b.surf = keep[0]
			b.win = keep[1]
			b.glowbuf = keep[2]
			b.over = keep[3]
			b.target = keep[4]
			DK._v = DK._v.slice(0, nv)
			DK._n = DK._n.slice(0, nv)
			DK._c = DK._c.slice(0, nv)
			DK._wv = DK._wv.slice(0, nw)
			DK._wn = DK._wn.slice(0, nw)
			DK._wc = DK._wc.slice(0, nw)
			DK._wu = DK._wu.slice(0, nw)
			DK._w0 = DK._w0.slice(0, nw * 4)
			DK._w1 = DK._w1.slice(0, nw * 4)
			out.append([f[0], f[1], minf(top + wx * 1.3, cap), row, "kept_clear"])   # (flag: the layout dump)
			stats["kept_clear"] = int(stats.get("kept_clear", 0)) + 1
			continue
		var trng := Tops.rng_of(Plan.lot_seed(-91, out.size()) ^ 0x70B5EED1)
		var form := Tops.pick(trng, Tops.WEIGHTS["canyon"], [last_form])
		var got := {}
		Tops.slot_pal = Outer._slot_pal()
		var parts := DK.tower(b, rng, f, gy, top, {"pal": p, "spire_p": 0.65, "max_y": cap, "setback_p": 0.7,
			"top": Tops.dk_top(b, form, p, trng, Tops.WEIGHTS["canyon"], [last_form], false, got)})
		Tops.slot_pal = []
		last_form = String(got.get("form", form))
		# the dressing draws from its own rng, so the placement never depends on it
		var drng := _rng(-91, out.size(), 0x2F6B1D37)
		var st := _style(drng, false)
		st["cols"] = [1, 2]
		# (fix round 2) a DEEP slot up the faces looking across the canyon, at the same place on every
		# stacked part, so the setbacks read as one telescoping tower (the faces looking along the
		# canyon keep their lit group)
		var fplan := Outer._face_plan(Tops.rng_of(Plan.lot_seed(-93, out.size()) ^ 0x2C0B5E11), parts, 9)
		for fi in [2, 3]:
			if fi < fplan.size():
				fplan[fi]["skip"] = true
		for pt in parts:
			for face in 4:
				var res := DK.dress_face(b, drng, face, pt[0], pt[1], pt[2], st)
				stats["panes"] += int(res[1])
			Paint.edges_dk(pt[0], maxf(float(pt[1]), DK._floor), pt[2])
			Outer._compose_part(b, pt[0], pt[1], pt[2], fplan, false)
		_free_group(b, _rng(-92, out.size(), 0x51A7C0DE), parts, xc)
		out.append([f[0], f[1], minf(top + wx * 1.3, cap), row])
		stats["free"] += 1
	return out


## One small lit group on a free tower's face looking along the canyon, under its head (parts:
## DK.tower()'s stacked parts; the group stands on the highest one tall enough).
static func _free_group(b, rng: RandomNumberGenerator, parts: Array, xc: float) -> void:
	if parts.is_empty() or rng.randf() > FREE_LIT_P:
		return
	var face := 3 if xc > FREE_LIT_SPLIT else 2
	var n := rng.randi_range(1, 2)
	var hh := lerpf(CORNER_H.x, CORNER_H.y, rng.randf()) * 0.85
	for i in range(parts.size() - 1, -1, -1):
		var pt: Array = parts[i]
		var f: Array = pt[0]
		var y1 := float(pt[2]) - rng.randf_range(5.0, 10.0)
		var y0 := y1 - hh
		if y0 < float(pt[1]) + 4.0 + Paint.CH_BELOW:
			continue
		var fo := DK.face_of(f, face)
		var L: float = float(fo[2]) - float(fo[1])
		var sw := lerpf(CORNER_W.x, CORNER_W.y, rng.randf())
		var gap := sw * rng.randf_range(0.8, 1.1)
		var tot := n * sw + (n - 1) * gap
		if L < tot + 4.0:
			continue
		var t0: float = float(fo[1]) + (L - tot) * 0.5
		if t0 - Paint.FRAME_W - Paint.CH_PAD - 0.3 < float(fo[1]) + 0.5 or t0 + tot + Paint.FRAME_W + Paint.CH_PAD + 0.3 > float(fo[2]) - 0.5:
			continue
		var strips: Array = []
		for k in n:
			var a := t0 + k * (sw + gap)
			strips.append([a, a + sw])
		var gs := Paint.group_src(face, float(fo[0]), t0, t0 + tot, y0, y1)
		gs["cy1"] = minf(y1 + Paint.CH_ABOVE, float(pt[2]) - 2.0)
		_draw_group(b, {"src": gs, "strips": strips})
		stats["lit_groups"] += 1
		stats["lit_strips"] += n
		if not stats.has("lit_at"):
			stats["lit_at"] = []
		stats["lit_at"].append("free x%d f%d y%d-%d" % [int(xc), face, int(y0), int(y1)])
		return


# ---------------------------------------------------------------------------------------------
# Crossings in every canyon segment between two neighbouring lots

static func _crossings(b, by: Dictionary, vias: Array, free: Array) -> void:
	var dep := _depth()
	var gy := Plan.ground_y()
	var top := Plan.top_y()
	for r in Plan.ROWS:
		for c in Plan.COLS:
			var a: Dictionary = by.get(Vector2i(c, r), {})
			if a.is_empty():
				continue
			# north-south span across the canyon south of (c, r)
			if r + 1 < Plan.ROWS:
				var s: Dictionary = by.get(Vector2i(c, r + 1), {})
				if not s.is_empty():
					var main := r + 1 == Plan.MAIN_AFTER_ROW
					var rng := _rng(c, r, 0x7F4A7C15)
					var n := rng.randi_range(1, 2) if main else int(rng.randf() < 0.45)
					_segment(b, rng, a, s, true, n, main, vias, free, gy, top, dep)
			# east-west span across the side canyon east of (c, r)
			if c + 1 < Plan.COLS:
				var e: Dictionary = by.get(Vector2i(c + 1, r), {})
				if not e.is_empty():
					var rng := _rng(c, r, 0x1B873593)
					_segment(b, rng, a, e, false, int(rng.randf() < 0.45), false, vias, free, gy, top, dep)


## Up to n crossings between spec a and spec b2 (ns: a is north of b2, else a is west of b2).
static func _segment(b, rng: RandomNumberGenerator, a: Dictionary, b2: Dictionary, ns: bool, n: int, main: bool, vias: Array, free: Array, gy: float, top: float, dep: float) -> void:
	var used: Array = []
	var tries := 0
	while used.size() < n and tries < n * 4:
		tries += 1
		# 70 % below layer 0, the rest between the layers
		var y: float
		if rng.randf() < (0.85 if main else 0.7):
			y = lerpf(gy + 30.0, -LAYER_MARGIN - 4.0, pow(rng.randf(), 0.8))
		else:
			y = rng.randf_range(LAYER_MARGIN, top - 10.0)
		var kind := _kind(rng, main)
		var h: float = kind[1]
		var y0 := y - h
		if not DK.clear_of_layers(y0, y + 1.2, LAYER_MARGIN):
			continue
		var clash := false
		for u in used:
			if absf(float(u) - y) < 14.0:
				clash = true
		if clash:
			continue
		# the two faces, unchanged over the crossing's height
		var fa := _face_rect(a, y, 1 if ns else 2)
		var fb := _face_rect(b2, y, 0 if ns else 3)
		if fa.is_empty() or fb.is_empty():
			continue
		if _face_rect(a, y0 - 0.5, 1 if ns else 2) != fa or _face_rect(b2, y0 - 0.5, 0 if ns else 3) != fb:
			continue
		var lo: float
		var hi: float
		var s0: float
		var s1: float
		if ns:
			lo = maxf(fa[0], fb[0])
			hi = minf(fa[1], fb[1])
			s0 = fb[3]
			s1 = fa[2]
		else:
			lo = maxf(fa[2], fb[2])
			hi = minf(fa[3], fb[3])
			s0 = fa[1]
			s1 = fb[0]
		var w: float = kind[2]
		if hi - lo < w + 8.0 or s1 - s0 < 8.0:
			continue
		var t := rng.randf_range(lo + 3.0, hi - 3.0 - w)
		if main:
			var bad := false
			for v in vias:
				if t + w > float(v[0]) - 6.0 and t < float(v[1]) + 6.0:
					bad = true
			for ft in free:
				if t + w > float(ft[0]) - 4.0 and t < float(ft[1]) + 4.0 and y0 < float(ft[2]) + 12.0:
					bad = true
			if bad:
				continue
		_crossing(b, rng, kind[0], ns, t, t + w, s0, s1, y0, y)
		used.append(y)
		stats["crossings"] += 1


## [kind, height, width]: one solid band (deck and a deep dark fascia), plain or on an arch
## with rounded upper corners (the painting's bridge).
static func _kind(rng: RandomNumberGenerator, main: bool) -> Array:
	var h := rng.randf_range(2.8, 4.5) if main else rng.randf_range(2.2, 3.6)
	var w := rng.randf_range(6.0, 10.0) if main else rng.randf_range(4.5, 7.5)
	return ["arched" if rng.randf() < 0.55 else "band", h, w]


## One crossing: along-canyon extent t0..t1 (x for ns spans, d otherwise), span s0..s1 between
## the two faces (d for ns spans, x otherwise), from y0 to y1. Ends reach EMBED into the walls.
static func _crossing(b, rng: RandomNumberGenerator, kind: String, ns: bool, t0: float, t1: float, s0: float, s1: float, y0: float, y1: float) -> void:
	var e := DK.EMBED
	var band := DK.pal(DK.FASCIA, Color("#17242b"), DK.UNDER)
	var long_m := (DK.F_E | DK.F_W) if ns else (DK.F_N | DK.F_S)
	_span(b, ns, t0, t1, s0 - e, s1 + e, y0, y1, band, long_m | DK.F_TOP | DK.F_BOT)
	if kind == "arched":
		var r := clampf((s1 - s0) * rng.randf_range(0.18, 0.3), 5.0, 22.0)
		var hp := DK.pal(Color("#16232a"), Color("#1b2a31"), DK.UNDER)
		if ns:
			DK.fillet_x(b, t0, t1, s0, y0, r, 1.0, hp)
			DK.fillet_x(b, t0, t1, s1, y0, r, -1.0, hp)
		else:
			DK.fillet_d(b, t0, t1, s0, y0, r, 1.0, hp)
			DK.fillet_d(b, t0, t1, s1, y0, r, -1.0, hp)


## Box spanning a canyon: along t0..t1, across s0..s1.
static func _span(b, ns: bool, t0: float, t1: float, s0: float, s1: float, y0: float, y1: float, p: Array, mask: int) -> void:
	if ns:
		DK.box(b, t0, t1, y0, y1, s0, s1, p, mask)
	else:
		DK.box(b, s0, s1, y0, y1, t0, t1, p, mask)
