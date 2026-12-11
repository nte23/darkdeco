extends RefCounted
## THE GARDENS' composer: which kit dresses what, piece by piece (gardens/DESIGN.md sections 3
## and 9). The ONLY caller of the kits. Statics only:
##   const Pieces = preload("res://gardens/detail/pieces.gd")
##   Pieces.steps(piece, pass_, ctx) -> Array[Callable]
## MAIN THREAD: it fills ctx from the data (fields: header of gardens/detail/jobs.gd), resolves each
## kit script here (ResourceLoader.exists, then load; a kit that does not exist yet is skipped) and
## captures the scripts in the step Callables, so a worker never loads a script. Each step is
## func(b: Builder) -> void and makes ONE kit call (one shop, one ledge, one flight ...).
##
## KIT ENTRY POINTS (gardens/kit/<name>.gd, statics; each called only if the kit has it):
##   FULL pass of a lap or foot piece, in this order:
##     street.build(b, ctx)               the street of ctx.piece: arcade, floor dressing, planters
##     street.shop(b, ctx, s)             per owned shop with a front (shops[].p0 not null)
##     street.furniture(b, ctx)           lamps, benches, umbrellas, cafe tables
##     flight.corner(b, ctx, cf)          per owned corner flight (corner_flights item)
##     ledge.build(b, ctx, ledge, plan)   per owned ledge; plan = patterns.plan(ctx, ledge, info)
##   FULL pass of a hall piece: hall.build(b, ctx, h, part) per owned hall for the parts
##     "front_steel", "front_paint" and "front_inside" (three steps), then ledge.build
##     for the ledges the hall owns (the galleries beside its shoulders).
##   LIGHT pass of a light unit, for each requested piece it covers (ctx.use_piece(p) first):
##     ledge.lit(b, ctx, ledge, plan) per owned ledge and street.lit(b, ctx) once (lap, foot);
##     hall.build(b, ctx, h, "light") per owned hall (hall pieces).
##   patterns.plan(ctx, ledge, info) -> Dictionary: the ledge's bay words and lit groups (DESIGN
##     5.2); info = {"index": int, "id": String, "private": bool}. The composer merges info into
##     the returned plan, so a kit reads plan.index, plan.id, plan.private. Without patterns.gd the
##     plan is info alone.
##   kit/light.gd and kit/prim.gd are helpers the kits call themselves.
##   Linear items (ledges, strips) reach several pieces: the kit clips them with ctx.clip_a /
##   ctx.clip_rect. b is the MID range builder (900 m), ctx.near the NEAR one (350 m).
##
## DEBUG (game argument --gardens-detail-debug=1): in place of the entry points above, every kit
## that has debug_marks(b, ctx) gets that call once per piece, and the composer draws plain flat
## marks from the data, one colour per kind: a box on every owned shop front (cyan), a thin box
## on every owned ledge's planter (green), the outline of every owned corner flight and landing
## (yellow), the hall's front rect and doors (blue); in the LIGHT pass a bar over every shop and
## a box at every sign the light unit owns (orange). They judge the machinery and the ownership
## of the game tables before any kit exists.
## STRESS (test): --gardens-detail-stress=N adds about N plain vertices to every FULL job, in steps
## of STRESS_BOXES boxes, for the worker time per vertex and the attach time.

const Plan = preload("res://gardens/plan.gd")
const Jobs = preload("res://gardens/detail/jobs.gd")

const KIT_DIR := "res://gardens/kit/"
const KITS := ["street", "ledge", "patterns", "flight", "hall", "light", "prim"]

## debug mark colours: flat, unfogged, unlit; none of them the inside check's magenta
const MARK_SHOP := Color("#2fc4d6")
const MARK_LEDGE := Color("#4fd05a")
const MARK_FLIGHT := Color("#e8d22a")
const MARK_HALL := Color("#3a6cff")
const MARK_LIGHT := Color("#ff8a1e")
const MARK_STRESS := Color("#8c8c8c")
const STRESS_BOXES := 120          ## boxes per stress step (36 vertices each: 4,320 vertices, about 9 ms)

## The shell's street tread colour (regions/shell.gd), so street dressing can match it.
const FLOOR := Color("#2b2c2b")
## Cafe umbrellas, cream (DESIGN 4.1).
const UMBRELLA := Color("#8a7763")


## The steps of one job. piece: a game.pieces item (pass "full") or a game.light_units item
## (pass "light"). ctx: a fresh Jobs.Ctx with tone, opts, only and debug already set by the actor.
static func steps(piece: Dictionary, pass_: String, ctx) -> Array[Callable]:
	var out: Array[Callable] = []
	var d := Plan.data()
	_fill(piece, pass_, ctx, d)
	var kits := _kits()
	for p in ctx.pieces:
		if ctx.debug:
			_debug(out, kits, ctx, p, pass_)
		elif pass_ == "light":
			_light(out, kits, ctx, p)
		else:
			_full(out, kits, ctx, p)
	if pass_ == "full":
		_stress(out, ctx)
	# last step: one plant row set per kind and range, one halo set per range, so a piece adds one
	# MultiMesh per kind and not one per clump (draw calls, DESIGN 3.2)
	out.append(func(_b) -> void: _consolidate(ctx))
	return out


## The palette every job starts from (toned once per job by Jobs.tone): the plan's measured
## colours (plan.gd constants) plus the shell's street tread and the cafe umbrella.
static func palette() -> Dictionary:
	return {
		"conc_shade": Plan.CONC_SHADE, "conc_shade_lo": Plan.CONC_SHADE_LO, "conc_slate": Plan.CONC_SLATE,
		"conc_lit_lo": Plan.CONC_LIT_LO, "conc_lit": Plan.CONC_LIT, "conc_lit_hi": Plan.CONC_LIT_HI,
		"conc_wash": Plan.CONC_WASH, "conc_wash_dim": Plan.CONC_WASH_DIM, "deep": Plan.DEEP, "floor": FLOOR,
		"leaf_shadow": Plan.LEAF_SHADOW, "leaf_shadow_2": Plan.LEAF_SHADOW_2, "leaf_mid": Plan.LEAF_MID,
		"leaf_up": Plan.LEAF_UP, "leaf_up_2": Plan.LEAF_UP_2, "leaf_hi": Plan.LEAF_HI, "leaf_back": Plan.LEAF_BACK,
		"warm_dim": Plan.WARM_DIM, "warm_mid": Plan.WARM_MID, "warm": Plan.WARM, "hot": Plan.HOT,
		"hot_core": Plan.HOT_CORE, "shop": Plan.SHOP, "glass_glow": Plan.GLASS_GLOW,
		"awning": Plan.AWNING, "flower": Plan.FLOWER, "flower_dim": Plan.FLOWER_DIM, "umbrella": UMBRELLA,
	}


# -------------------------------------------------------------------------------------------
# context and kits (main thread)

static func _fill(piece: Dictionary, pass_: String, ctx, d: Dictionary) -> void:
	ctx.data = d
	ctx.pass_ = pass_
	ctx.railway = Plan.railway()
	ctx.palette = palette()
	var id := String(piece.get("id", "?"))
	ctx.rng_seed = Plan.seed(id, pass_)
	ctx.rng = RandomNumberGenerator.new()
	ctx.rng.seed = ctx.rng_seed
	var priv := {}
	for i in Plan.private_ledges():
		priv[int(i)] = true
	ctx.private = priv
	if pass_ == "light":
		ctx.unit = piece
		var ps: Array = []
		for pid in piece.get("pieces", []):
			if not ctx.only.is_empty() and not ctx.only.has(String(pid)):
				continue
			var p := Plan.by_id("pieces", String(pid))
			if p.is_empty() or (bool(p.get("railway", false)) and not ctx.railway):
				continue
			ps.append(p)
		ctx.pieces = ps
	else:
		ctx.unit = {}
		ctx.pieces = [piece]
	ctx.use_piece(ctx.pieces[0] if not ctx.pieces.is_empty() else piece)
	if pass_ == "light":
		ctx.piece = piece       # until the first step makes a covered piece current
	ctx.view_origin = _view_origin(piece, d)


## Far out in front of the piece (its face's outward normal), else high above it.
static func _view_origin(piece: Dictionary, d: Dictionary) -> Vector3:
	var bb = piece.get("aabb", [])
	var c := Vector3.ZERO
	if bb is Array and bb.size() >= 6:
		c = Vector3(float(bb[0]) + float(bb[3]), float(bb[1]) + float(bb[4]), float(bb[2]) + float(bb[5])) * 0.5
	var f = piece.get("face", null)
	if f == null:
		return c + Vector3(0.0, 1000.0, 0.0)
	return c + Plan.out_n_d(d, String(f)) * 1000.0 + Vector3(0.0, 2.0, 0.0)


## The path of every kit file that exists (the actor loads them in the background first).
static func kit_paths() -> Array:
	var out := []
	for k in KITS:
		var path: String = KIT_DIR + k + ".gd"
		if ResourceLoader.exists(path):
			out.append(path)
	return out


## kit name -> {"s": script, "fn": {function name: true}} for every kit that exists and compiles.
static func _kits() -> Dictionary:
	var out := {}
	for k in KITS:
		var path: String = KIT_DIR + k + ".gd"
		if not ResourceLoader.exists(path):
			continue
		var s = load(path)
		if not (s is GDScript) or not s.can_instantiate():
			continue
		var fn := {}
		for m in s.get_script_method_list():
			fn[String(m["name"])] = true
		out[k] = {"s": s, "fn": fn}
	return out


static func _has(kits: Dictionary, k: String, fn: String) -> bool:
	return kits.has(k) and kits[k]["fn"].has(fn)


static func _owned_ix(p: Dictionary, key: String) -> Array:
	var ow = p.get("owns", {})
	if not (ow is Dictionary):
		return []
	var ix = ow.get(key, [])
	return ix if ix is Array else []


## One step: make p the current piece, then call K.fn(b, ctx, args...).
static func _call(ctx, p: Dictionary, K, fn: String, args: Array) -> Callable:
	var step := func(b) -> void:
		ctx.use_piece(p)
		K.callv(fn, [b, ctx] + args)
	return step


## One ledge step: the ledge's plan is made in the worker, then K.fn(b, ctx, ledge, plan).
static func _ledge_call(kits: Dictionary, ctx, p: Dictionary, K, fn: String, ledge: Dictionary, li: int) -> Callable:
	var step := func(b) -> void:
		ctx.use_piece(p)
		K.call(fn, b, ctx, ledge, _ledge_plan(kits, ctx, ledge, li))
	return step


## One step of the composer's own marks: make p current, then draw one kind of mark.
static func _own(ctx, p: Dictionary, kind: String) -> Callable:
	var step := func(b) -> void:
		ctx.use_piece(p)
		match kind:
			"shops":
				_marks_shops(b, ctx)
			"ledges":
				_marks_ledges(b, ctx)
			"flights":
				_marks_flights(b, ctx)
			"halls":
				_marks_halls(b, ctx)
			"light":
				_marks_light(b, ctx)
	return step


## The ledge's plan from patterns.gd (if it exists) with the composer's info merged in.
static func _ledge_plan(kits: Dictionary, ctx, ledge: Dictionary, i: int) -> Dictionary:
	var info := {"index": i, "id": Jobs.Ctx.ledge_id(ledge), "private": ctx.is_private(i)}
	var plan := {}
	if _has(kits, "patterns", "plan"):
		var r = kits["patterns"]["s"].call("plan", ctx, ledge, info)
		if r is Dictionary:
			plan = r.duplicate()
	plan.merge(info, true)
	return plan

# -------------------------------------------------------------------------------------------
# the real passes

static func _full(out: Array[Callable], kits: Dictionary, ctx, p: Dictionary) -> void:
	var d: Dictionary = ctx.data
	var kind := String(p.get("kind", ""))
	if kind in ["lap", "foot"] and kits.has("street"):
		var S = kits["street"]["s"]
		if _has(kits, "street", "build"):
			out.append(_call(ctx, p, S, "build", []))
		if _has(kits, "street", "shop"):
			var shops := Plan.items_d(d, "shops")
			for i in _owned_ix(p, "shops"):
				var s: Dictionary = shops[int(i)]
				if s.get("p0", null) == null:
					continue
				out.append(_call(ctx, p, S, "shop", [s]))
		if _has(kits, "street", "furniture"):
			out.append(_call(ctx, p, S, "furniture", []))
	if kind == "hall" and _has(kits, "hall", "build"):
		var H = kits["hall"]["s"]
		var halls := Plan.items_d(d, "halls")
		for i in _owned_ix(p, "halls"):
			var h: Dictionary = halls[int(i)]
			# three steps, so no one worker step runs far past the 10 ms rule (hall.gd's header)
			for part in ["front_steel", "front_paint", "front_inside"]:
				out.append(_call(ctx, p, H, "build", [h, part]))
	if _has(kits, "flight", "corner"):
		var F = kits["flight"]["s"]
		var cfs := Plan.items_d(d, "corner_flights")
		for i in _owned_ix(p, "corner_flights"):
			var cf: Dictionary = cfs[int(i)]
			out.append(_call(ctx, p, F, "corner", [cf]))
	if _has(kits, "ledge", "build"):
		var L = kits["ledge"]["s"]
		var ledges := Plan.items_d(d, "ledges")
		for i in _owned_ix(p, "ledges"):
			var li := int(i)
			var ledge: Dictionary = ledges[li]
			out.append(_ledge_call(kits, ctx, p, L, "build", ledge, li))


static func _light(out: Array[Callable], kits: Dictionary, ctx, p: Dictionary) -> void:
	var d: Dictionary = ctx.data
	var kind := String(p.get("kind", ""))
	if kind == "hall":
		if _has(kits, "hall", "build"):
			var H = kits["hall"]["s"]
			var halls := Plan.items_d(d, "halls")
			for i in _owned_ix(p, "halls"):
				var h: Dictionary = halls[int(i)]
				out.append(_call(ctx, p, H, "build", [h, "light"]))
		return
	if _has(kits, "ledge", "lit"):
		var L = kits["ledge"]["s"]
		var ledges := Plan.items_d(d, "ledges")
		for i in _owned_ix(p, "ledges"):
			var li := int(i)
			var ledge: Dictionary = ledges[li]
			out.append(_ledge_call(kits, ctx, p, L, "lit", ledge, li))
	if kind in ["lap", "foot"] and _has(kits, "street", "lit"):
		var S = kits["street"]["s"]
		out.append(_call(ctx, p, S, "lit", []))

# -------------------------------------------------------------------------------------------
# row sets (pure; the last worker step of every job)

## Fold ctx.flora ([kind, range, rows], ...) into one entry per kind and range, and ctx.halos
## ([range, rows], ...) into one per range. Rows are flora.gd's plain format (kind, n, x, v); the
## concatenation is copied here so this file does not preload flora.gd (its shaders).
static func _consolidate(ctx) -> void:
	var at := {}
	var fl: Array = []
	for e in ctx.flora:
		var key := "%s|%s" % [str(e[0]), str(e[1])]
		if at.has(key):
			var t: Array = fl[int(at[key])]
			t[2] = _cat(t[2], e[2])
		else:
			at[key] = fl.size()
			fl.append([e[0], e[1], e[2]])
	ctx.flora = fl
	at = {}
	var ha: Array = []
	for h in ctx.halos:
		var key := str(h[0])
		if at.has(key):
			var t: Array = ha[int(at[key])]
			t[1] = _cat(t[1], h[1])
		else:
			at[key] = ha.size()
			ha.append([h[0], h[1]])
	ctx.halos = ha


## Two row sets of one kind as one (flora.gd append, copied).
static func _cat(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty() or int(a.get("n", 0)) == 0:
		return b
	if b.is_empty() or int(b.get("n", 0)) == 0:
		return a
	var x: PackedFloat32Array = a["x"].duplicate()
	x.append_array(b["x"])
	var v: PackedByteArray = a["v"].duplicate()
	v.append_array(b["v"])
	return {"kind": a["kind"], "n": int(a["n"]) + int(b["n"]), "x": x, "v": v}

# -------------------------------------------------------------------------------------------
# debug marks

static func _mark(c: Color) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


static func _debug(out: Array[Callable], kits: Dictionary, ctx, p: Dictionary, pass_: String) -> void:
	for k in KITS:
		if _has(kits, k, "debug_marks"):
			var K = kits[k]["s"]
			out.append(_call(ctx, p, K, "debug_marks", []))
	if pass_ == "light":
		out.append(_own(ctx, p, "light"))
		return
	out.append(_own(ctx, p, "shops"))
	out.append(_own(ctx, p, "ledges"))
	out.append(_own(ctx, p, "flights"))
	out.append(_own(ctx, p, "halls"))


## A box 0.15-0.75 m out from the riser foot over each owned shop front, as tall as the shop.
static func _marks_shops(b, ctx) -> void:
	var d: Dictionary = ctx.data
	var shops := Plan.items_d(d, "shops")
	for i in _owned_ix(ctx.piece, "shops"):
		var s: Dictionary = shops[int(i)]
		if s.get("p0", null) == null:
			continue
		var f := String(s.get("face", ctx.face))
		var o := Plan.out_n_d(d, f)
		var p0 := _v3(s["p0"]) + o * 0.45
		var p1 := _v3(s["p1"]) + o * 0.45
		var h := float(s.get("h", 6.0))
		var lift := Vector3(0.0, h * 0.5 - 0.05, 0.0)
		_bar(b, p0 + lift, p1 + lift, 0.6, h, _mark(MARK_SHOP))


## A thin box 0.05-0.35 m above each owned ledge planter's top, clipped to the piece, inset 0.1 m.
static func _marks_ledges(b, ctx) -> void:
	var d: Dictionary = ctx.data
	var ledges := Plan.items_d(d, "ledges")
	var raise := float(Plan.table_d(d, "surface_rules").get("planter_raise", 1.2))
	for i in _owned_ix(ctx.piece, "ledges"):
		var l: Dictionary = ledges[int(i)]
		var r = l.get("planter_rect", null)
		if not (r is Array):
			continue
		var saved: String = ctx.face
		ctx.face = String(l.get("face", saved))
		var c: Array = ctx.clip_rect(r)
		ctx.face = saved
		if c.is_empty():
			continue
		var y := float(l["y"]) + raise
		_box(b, Vector3(float(c[0]) + 0.1, y + 0.05, float(c[2]) + 0.1), Vector3(float(c[1]) - 0.1, y + 0.35, float(c[3]) - 0.1), _mark(MARK_LEDGE))


## Each owned corner flight: two sloped bars along its stair edges 0.4 m above the stair line,
## a bar across each end; each landing: its outline.
static func _marks_flights(b, ctx) -> void:
	var d: Dictionary = ctx.data
	var cfs := Plan.items_d(d, "corner_flights")
	var sh := _mark(MARK_FLIGHT)
	for i in _owned_ix(ctx.piece, "corner_flights"):
		var cf: Dictionary = cfs[int(i)]
		var f := String(cf.get("face", ctx.face))
		var sr = cf.get("stair_r", [0.0, 0.0])
		var r0 := float(sr[0]) + 0.4
		var r1 := float(sr[1]) - 0.4
		for fl in cf.get("flights", []):
			var a = fl["a"]
			var y = fl["y"]
			var q00 := Plan.P_d(d, f, float(a[0]), r0, float(y[0]) + 0.4)
			var q10 := Plan.P_d(d, f, float(a[1]), r0, float(y[1]) + 0.4)
			var q01 := Plan.P_d(d, f, float(a[0]), r1, float(y[0]) + 0.4)
			var q11 := Plan.P_d(d, f, float(a[1]), r1, float(y[1]) + 0.4)
			_bar(b, q00, q10, 0.25, 0.25, sh)
			_bar(b, q01, q11, 0.25, 0.25, sh)
			_bar(b, q00, q01, 0.25, 0.25, sh)
			_bar(b, q10, q11, 0.25, 0.25, sh)
		for la in cf.get("landings", []):
			var a2 = la["a"]
			var y2 := float(la["y"]) + 0.4
			var c00 := Plan.P_d(d, f, float(a2[0]), r0, y2)
			var c10 := Plan.P_d(d, f, float(a2[1]), r0, y2)
			var c01 := Plan.P_d(d, f, float(a2[0]), r1, y2)
			var c11 := Plan.P_d(d, f, float(a2[1]), r1, y2)
			_bar(b, c00, c10, 0.25, 0.25, sh)
			_bar(b, c01, c11, 0.25, 0.25, sh)


## Each owned hall: a frame round its front (x range, floor to crest) 0.6 m in front of z_front,
## and a box at each door (4 m wide, 4 m tall).
static func _marks_halls(b, ctx) -> void:
	var d: Dictionary = ctx.data
	var halls := Plan.items_d(d, "halls")
	var sh := _mark(MARK_HALL)
	for i in _owned_ix(ctx.piece, "halls"):
		var h: Dictionary = halls[int(i)]
		var xr = h.get("x", [0.0, 0.0])
		var x0 := float(xr[0])
		var x1 := float(xr[1])
		var y0 := float(h.get("y0", 0.0)) + 0.3
		var y1 := float(Plan.table_d(h, "gable").get("crest_y", h.get("y1", y0)))
		var z := float(h.get("z_front", 0.0)) + 0.6
		_bar(b, Vector3(x0, y0, z), Vector3(x1, y0, z), 0.6, 0.6, sh)
		_bar(b, Vector3(x0, y1, z), Vector3(x1, y1, z), 0.6, 0.6, sh)
		_bar(b, Vector3(x0, y0, z), Vector3(x0, y1, z), 0.6, 0.6, sh)
		_bar(b, Vector3(x1, y0, z), Vector3(x1, y1, z), 0.6, 0.6, sh)
		for dx in h.get("doors", []):
			_box(b, Vector3(float(dx) - 2.0, y0 - 0.25, z - 0.3), Vector3(float(dx) + 2.0, y0 + 3.75, z + 0.3), sh)


## LIGHT pass: a bar 1 m above every shop front the light unit owns that the covered piece also
## owns, a bar along each owned hall's springing line, and a box at every sign the unit owns.
static func _marks_light(b, ctx) -> void:
	var d: Dictionary = ctx.data
	var sh := _mark(MARK_LIGHT)
	var mine := {}
	for i in _owned_ix(ctx.piece, "shops"):
		mine[int(i)] = true
	var shops := Plan.items_d(d, "shops")
	for i in _owned_ix(ctx.unit, "shops"):
		if not mine.has(int(i)):
			continue
		var s: Dictionary = shops[int(i)]
		if s.get("p0", null) == null:
			continue
		var o := Plan.out_n_d(d, String(s.get("face", ctx.face)))
		var up := Vector3(0.0, float(s.get("h", 6.0)) + 1.0, 0.0)
		_bar(b, _v3(s["p0"]) + o * 0.45 + up, _v3(s["p1"]) + o * 0.45 + up, 0.4, 0.4, sh)
	var halls := Plan.items_d(d, "halls")
	for i in _owned_ix(ctx.piece, "halls"):
		var h: Dictionary = halls[int(i)]
		var xr = h.get("x", [0.0, 0.0])
		var ys := float(Plan.table_d(h, "gable").get("spring_y", h.get("y0", 0.0)))
		var zf := float(h.get("z_front", 0.0)) + 1.2
		_bar(b, Vector3(float(xr[0]), ys, zf), Vector3(float(xr[1]), ys, zf), 0.4, 0.4, sh)
	if ctx.unit.is_empty() or not is_same(ctx.piece, ctx.pieces[0]):
		return
	var signs := Plan.items_d(d, "signs")
	for i in _owned_ix(ctx.unit, "signs"):
		var g: Dictionary = signs[int(i)]
		if g.get("p", null) == null:
			continue
		var c := _v3(g["p"]) + Vector3(0.0, 0.0, 1.0)
		_box(b, c - Vector3(1.5, 1.5, 0.5), c + Vector3(1.5, 1.5, 0.5), sh)

# -------------------------------------------------------------------------------------------
# stress test

static func _stress(out: Array[Callable], ctx) -> void:
	var n := int(String(ctx.opts.get("gardens-detail-stress", "0")))
	if n <= 0:
		return
	var bb = ctx.piece.get("aabb", [])
	if not (bb is Array) or bb.size() < 6:
		return
	var boxes := maxi(1, floori(float(n) / 36.0))
	var lo := Vector3(float(bb[0]), float(bb[4]) + 6.0, float(bb[2]))
	var span := Vector2(float(bb[3]) - float(bb[0]), float(bb[5]) - float(bb[2]))
	var cols := maxi(1, int(sqrt(float(boxes) * span.x / maxf(span.y, 1.0))))
	var sh := _mark(MARK_STRESS)
	var k := 0
	while k < boxes:
		out.append(_stress_step(lo, span, cols, k, mini(boxes, k + STRESS_BOXES), sh))
		k += STRESS_BOXES


static func _stress_step(lo: Vector3, span: Vector2, cols: int, k0: int, k1: int, sh) -> Callable:
	var step := func(b) -> void:
		for j in range(k0, k1):
			var cx := j % cols
			var cz := floori(float(j) / cols) % cols
			var lay := floori(float(j) / (cols * cols))
			var q := lo + Vector3((float(cx) + 0.5) * span.x / cols, 2.0 * lay, (float(cz) + 0.5) * span.y / cols)
			_box(b, q - Vector3(0.3, 0.3, 0.3), q + Vector3(0.3, 0.3, 0.3), sh)
	return step

# -------------------------------------------------------------------------------------------
# closed solids with explicit normals (pure; safe in a worker)

static func _v3(v) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


## An axis-aligned closed box from lo to hi.
static func _box(b, lo: Vector3, hi: Vector3, sh) -> void:
	var x0 := lo.x
	var x1 := hi.x
	var y0 := lo.y
	var y1 := hi.y
	var z0 := lo.z
	var z1 := hi.z
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3.UP)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), sh, Vector3.DOWN)
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3.BACK)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), sh, Vector3.FORWARD)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), sh, Vector3.RIGHT)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), sh, Vector3.LEFT)


## A closed box along the segment p0-p1 (its centre line), w wide and h tall across it.
static func _bar(b, p0: Vector3, p1: Vector3, w: float, h: float, sh) -> void:
	var dv := p1 - p0
	if dv.length() < 0.001:
		return
	var f := dv.normalized()
	var side := f.cross(Vector3.UP)
	if side.length() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(f).normalized()
	var sw := side * (w * 0.5)
	var uh := up * (h * 0.5)
	var a := [p0 - sw - uh, p0 + sw - uh, p0 + sw + uh, p0 - sw + uh]
	var c := [p1 - sw - uh, p1 + sw - uh, p1 + sw + uh, p1 - sw + uh]
	b.quad(a[3], a[2], c[2], c[3], sh, up)
	b.quad(a[0], a[1], c[1], c[0], sh, -up)
	b.quad(a[1], a[2], c[2], c[1], sh, side)
	b.quad(a[0], a[3], c[3], c[0], sh, -side)
	b.quad(a[0], a[1], a[2], a[3], sh, -f)
	b.quad(c[0], c[1], c[2], c[3], sh, f)
