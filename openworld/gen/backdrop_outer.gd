extends RefCounted
## THE OUTER CITY (decoration only, into ctx.decor): RINGS rings of lots on the grid's pitch
## around the 8 x 6 grid, each with cheap deco massing (shaft, setbacks, crown, sometimes a
## spire): single towers, twin slabs, clusters of slim towers, a low block with a slim tower.
## Heights run from well below layer 0 to giants that out-top the grid. The main canyon line
## continues east and west (lot_rect keeps its 90 m gap for every column); out in rings 4-6 a
## few slim towers stand in it, so the long canyon view ends in layered towers, not a wall.

const Plan = preload("res://openworld/plan.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Tops = preload("res://openworld/gen/tops.gd")
const Paint = preload("res://openworld/gen/paint.gd")

const RINGS := 6

static var stats := {}
static var _forms := {}   # Vector2i(c, r) -> the blunt tops drawn on that lot (neighbours differ)


## Half extents (x, d) of everything this file builds, for the far skyline to stay outside.
static func half_extent() -> Vector2:
	return Vector2(-Plan.X0 + RINGS * Plan.PITCH, Plan.D_TOP + RINGS * Plan.PITCH)


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	stats = {"lots": 0, "towers": 0, "panes": 0, "ribs": 0, "strips": 0}
	_forms = {}
	var H := Plan.top_y()
	var dep := maxf(float(Plan.tune["depth"]), 50.0)
	var gy := Plan.ground_y()
	for r in range(-RINGS, Plan.ROWS + RINGS):
		for c in range(-RINGS, Plan.COLS + RINGS):
			if c >= 0 and c < Plan.COLS and r >= 0 and r < Plan.ROWS:
				continue
			var ring := maxi(maxi(-c, c - Plan.COLS + 1), maxi(-r, r - Plan.ROWS + 1))
			var rng := RandomNumberGenerator.new()
			rng.seed = Plan.lot_seed(c, r) ^ 0x68E31DA4
			if rng.randf() < 0.05:
				continue
			stats["lots"] += 1
			# the lot's top family: the grid quarter it lies off, never one its west, north-west, north
			# or north-east neighbour carries (judging round 2: a row of like vaults)
			var trng := Tops.rng_of(Plan.lot_seed(c, r) ^ 0x70B5EED1)
			var avoid: Array = []
			for nb in [Vector2i(c - 1, r), Vector2i(c - 1, r - 1), Vector2i(c, r - 1), Vector2i(c + 1, r - 1)]:
				avoid.append_array(_forms.get(nb, []))
			var form := Tops.pick(trng, Tops.table_for(c, r), avoid)
			var got := {"all": []}
			# lots flanking the main canyon's line out to ring 3 carry the canyon's lit groups on
			# (corner groups, gen/backdrop_depth.gd): +-1 = east / west of the grid, *2 on the south row
			var canyon := 0
			if ring <= 3 and (r == Plan.MAIN_AFTER_ROW - 1 or r == Plan.MAIN_AFTER_ROW):
				canyon = (1 if c >= Plan.COLS else -1) * (2 if r == Plan.MAIN_AFTER_ROW else 1)
			_lot(b, rng, Plan.lot_rect(c, r), ring, H, dep, gy, form, trng, Tops.table_for(c, r), avoid, got, canyon)
			_forms[Vector2i(c, r)] = got["all"]
	_canyon_ends(b, H, dep, gy)


## Roof height of one outer tower: low ones well below layer 0, most in the grid's range,
## some giants above it.
static func _height(rng: RandomNumberGenerator, ring: int, H: float, dep: float) -> float:
	var k := rng.randf()
	var low_p := 0.14 + 0.025 * ring
	var giant_p := 0.1 + 0.015 * ring
	if k < low_p:
		return -dep * rng.randf_range(0.05, 0.6)
	if k < low_p + giant_p:
		return H * rng.randf_range(1.12, 1.6)
	var lo := 0.35 if ring <= 2 else 0.05
	return H * rng.randf_range(lo, 1.08)


static func _style(rng: RandomNumberGenerator, ring: int) -> Dictionary:
	# silhouettes: broad ribs only on the first ring (within ~400 m of the grid)
	var ribbed := ring <= 1 and rng.randf() < 0.3
	return {"ribbed": ribbed, "storey": rng.randf_range(3.5, 4.0), "pane_h": rng.randf_range(1.7, 2.6),
		"colors": DK.pane_colors(rng, 0.85, 0.03), "cols": [0, 2] if ring <= 1 else ([0, 1] if ring <= 3 else [0, 0]),
		"slot_p": 0.35, "pair_p": 0.3, "gap": 1.0 + ring * 0.25, "layers": false,
		"pn": sky_pal(Paint.dk_flat("pier", "flank", PAINT_Y, PAINT_FW), Plan.top_y()), "pe": sky_pal(Paint.dk_flat("flank", "pier", PAINT_Y, PAINT_FW), Plan.top_y()), "calm": true}


## form / trng / table / avoid: the lot's blunt top (gen/tops.gd), fitted per tower to its stack
## (Tops.fit); got receives the form drawn ("all": every form drawn on the lot; the lot's own
## towers avoid each other's too). A broad roof below the top layer (seen from above) gets a top
## that fills it (Tops WEIGHTS "wide").
static func _lot(b, rng: RandomNumberGenerator, rc: Rect2, ring: int, H: float, dep: float, gy: float, form := "attic", trng: RandomNumberGenerator = null,
		table := {}, avoid := [], got := {}, canyon := 0) -> void:
	var p := Paint.dk_flat("wall", "wall", PAINT_Y, PAINT_FW)
	var gpal := sky_pal(p, H)
	var f := [rc.position.x + rng.randf_range(4.0, 14.0), rc.end.x - rng.randf_range(4.0, 14.0),
		rc.position.y + rng.randf_range(4.0, 14.0), rc.end.y - rng.randf_range(4.0, 14.0)]
	var st := _style(rng, ring)
	var feet: Array = []   # [footprint, y0, top]
	var kind := rng.randf()
	if kind < 0.5:
		# single tower, sometimes slimmer than the lot
		if rng.randf() < 0.35:
			f = _shrink(rng, f, rng.randf_range(0.45, 0.75))
		feet.append([f, gy, _height(rng, ring, H, dep)])
	elif kind < 0.7:
		# twin slabs
		var gp := rng.randf_range(14.0, 26.0) * 0.5
		var h := _height(rng, ring, H, dep)
		var h2 := h * rng.randf_range(0.8, 1.0) if h > 0.0 else h
		if rng.randf() < 0.5:
			var m: float = (f[0] + f[1]) * 0.5
			feet.append([[f[0], m - gp, f[2], f[3]], gy, h])
			feet.append([[m + gp, f[1], f[2], f[3]], gy, h2])
		else:
			var m: float = (f[2] + f[3]) * 0.5
			feet.append([[f[0], f[1], f[2], m - gp], gy, h])
			feet.append([[f[0], f[1], m + gp, f[3]], gy, h2])
	elif kind < 0.88:
		# a cluster of 2-4 slim towers on a 2 x 2 grid
		var gx := rng.randf_range(10.0, 22.0) * 0.5
		var gd := rng.randf_range(10.0, 22.0) * 0.5
		var mx: float = (f[0] + f[1]) * 0.5 + rng.randf_range(-10.0, 10.0)
		var md: float = (f[2] + f[3]) * 0.5 + rng.randf_range(-10.0, 10.0)
		var quads := [[f[0], mx - gx, f[2], md - gd], [mx + gx, f[1], f[2], md - gd],
			[f[0], mx - gx, md + gd, f[3]], [mx + gx, f[1], md + gd, f[3]]]
		for q in quads:
			if rng.randf() < 0.2:
				continue
			var qf: Array = q
			if qf[1] - qf[0] < 12.0 or qf[3] - qf[2] < 12.0:
				continue
			feet.append([_shrink(rng, qf, rng.randf_range(0.6, 1.0)), gy, _height(rng, ring, H, dep)])
	else:
		# a low block with a slim tower on it
		var bt := -dep * rng.randf_range(0.05, 0.45)
		DK.box_f(b, f, gy, bt, p)
		_dress(b, rng, f, gy, bt, st)
		var sf := _shrink(rng, f, rng.randf_range(0.35, 0.55))
		feet.append([sf, bt, maxf(_height(rng, ring, H, dep), bt + 80.0)])
	for ft in feet:
		var top: float = ft[2]
		var y0: float = ft[1]
		if top - y0 < 20.0:
			continue
		# GIANTS (out-topping the grid): where they stand against the red sky they are dark
		# silhouettes (little fog weight above the top layer, the painting's #1e2831..#283641),
		# with the maroon tip on their highest piece and sometimes tall lit strips
		var giant := top > H * 1.1
		var av: Array = avoid + (got.get("all", []) as Array)
		var parts := DK.tower(b, rng, ft[0], y0, top, {"pal": gpal, "tip": giant,
			"spire_p": 0.6 if giant else (0.45 if top > 0.0 else 0.6), "setback_p": 0.75 if giant else 0.55, "tiers_min": 2 if giant else 1,
			"top": Tops.dk_top(b, form, gpal, trng if trng != null else Tops.rng_of(0), table, av, top < H, got)})
		if got.has("all") and got.has("form"):
			(got["all"] as Array).append(String(got["form"]))
		stats["towers"] += 1
		var gst := st
		if giant:
			gst = st.duplicate()
			gst["ribbed"] = false
			if rng.randf() < 0.4:
				# (no spill: far slits stay clean, fix round 1)
				stats["strips"] += DK.lit_strips(b, rng, parts, 0.3, 40.0, 100.0, 1, true)
		var cn := 0
		for pp in parts:
			_dress(b, rng, pp[0], pp[1], pp[2], gst)
			if ring <= EDGE_RINGS:
				Paint.edges_dk(pp[0], maxf(float(pp[1]), DK._floor), minf(float(pp[2]), H * 0.75))
				# the near rings' faces get their composition (own generator: the layout's draws stay as they were)
				_compose_part(b, Tops.rng_of(Plan.lot_seed(int(rc.position.x) + cn * 7, int(rc.position.y)) ^ 0x2C0B5E11 ^ stats["towers"]), pp[0], pp[1], pp[2], gst)
			cn += 1
		if canyon != 0 and not parts.is_empty():
			_canyon_group(b, Tops.rng_of(Plan.lot_seed(int(rc.position.x), int(rc.position.y)) ^ 0x3A7C11F5 ^ stats["towers"]), parts, canyon)


## The outer canyon flank's lit group (canyon: +-1 east / west of the grid, x2 on the south row):
## ONE small group of two or three tall strips on the face looking along the canyon toward the
## grid, at its corner next to the canyon, somewhere between layers 2 and 5, at CANYON_LIT_P.
const CANYON_LIT_P := 0.7
const LIT_COL := Color("#d08e4d")


static func _canyon_group(b, rng: RandomNumberGenerator, parts: Array, canyon: int) -> void:
	if rng.randf() > CANYON_LIT_P:
		return
	var face := 3 if canyon > 0 else 2
	var north_row := absi(canyon) == 1
	var n := rng.randi_range(1, 2)
	var hh := rng.randf_range(16.0, 26.0)
	var yc := rng.randf_range(Plan.layer_y(2), Plan.layer_y(5))
	for pt in parts:
		var f: Array = pt[0]
		if float(pt[1]) > yc - hh * 0.5 - 4.0 or float(pt[2]) < yc + hh * 0.5 + 6.0:
			continue
		var fo := DK.face_of(f, face)
		var sw := rng.randf_range(1.0, 1.3)
		var gap := sw * rng.randf_range(0.8, 1.1)
		var tot := n * sw + (n - 1) * gap
		if float(fo[2]) - float(fo[1]) < tot + 10.0:
			return
		var inset := rng.randf_range(1.2, 2.0) + Paint.CH_PAD + Paint.FRAME_W + 0.3
		var t0: float = float(fo[1]) + inset if north_row else float(fo[2]) - inset - tot
		var strips: Array = []
		for k in n:
			var a := t0 + k * (sw + gap)
			strips.append([a, a + sw])
		var gs := Paint.group_src(face, float(fo[0]), t0, t0 + tot, yc - hh * 0.5, yc + hh * 0.5)
		gs["cy0"] = maxf(yc - hh * 0.5 - Paint.CH_BELOW, float(pt[1]) + 2.0)
		gs["cy1"] = minf(yc + hh * 0.5 + Paint.CH_ABOVE, float(pt[2]) - 2.0)
		Paint.group(b, gs, strips, DK.c_fw(LIT_COL, 0.8))
		stats["canyon_groups"] = int(stats.get("canyon_groups", 0)) + 1
		return


## SKY RAMP of the outer city: a flat palette p (walls, piers) as it is up to 0.75 of the top
## layer height, ramping to SKY_TOP (before fog; with SKY_FW about #222e37) at 1.15 of it, so
## whatever stands against the red sky from the upper layers reads as a dark silhouette (the
## painting's #1e2831..#283641), not as pale haze.
## THE PAINT of the outer city (gen/paint.gd): the stone as it is at PAINT_Y (the ramp of the
## sky palette above takes the upper part), at the old outer fog weight PAINT_FW (judging the
## first render: at fog weight 1 the ring went pale and flat and stood forward of the grid; it
## stays darker than the lot towers, which are nearer); light edges on rings 1..EDGE_RINGS.
const PAINT_Y := -150.0
const PAINT_FW := 0.72   # (fix round 1: 0.8 -> 0.72, the near ring sits behind the heroes)
const EDGE_RINGS := 2
const SKY_TOP := Color("#1b2129")
const SKY_TOP_X := Color("#1e242c")
const SKY_FW := 0.15


static func sky_pal(p: Array, H: float) -> Array:
	return [p[0], DK.c_fw(SKY_TOP, SKY_FW), p[2], DK.c_fw(SKY_TOP_X, SKY_FW), p[4], H * 0.75, H * 1.15, true]


static func _dress(b, rng: RandomNumberGenerator, f: Array, y0: float, y1: float, st: Dictionary) -> void:
	for face in 4:
		var res := DK.dress_face(b, rng, face, f, y0, y1, st)
		stats["ribs"] += int(res[0])
		stats["panes"] += int(res[1])


## THE NEAR RINGS' FACES (judging fix round 1: from 300 m the calm faces read as grey boxes with
## hairline slits): light pier / dark bay / light pier, as the concept painting's background
## towers. On every face COMPOSE_MIN wide: three broad pier fronts (the light PIER stone, proud),
## a DEEP recess channel in one bay and a tall dark glass channel in the other.
const COMPOSE_MIN := 36.0
const COMPOSE_NARROW := 20.0   # 20..36 m: two corner piers and a DEEP recess between


static func _compose_part(b, rng: RandomNumberGenerator, f: Array, y0: float, y1: float, _st: Dictionary) -> void:
	var ya := maxf(y0, DK._floor) + 1.0
	var yb := y1 - 1.5
	if yb - ya < 50.0:
		return
	var deep := sky_pal(Paint.dk_flat("deep", "deep", PAINT_Y, Paint.FW_DEEP), Plan.top_y())
	var pn := sky_pal(Paint.dk_flat("pier", "flank", PAINT_Y, Paint.FW_PIER), Plan.top_y())
	var pe := sky_pal(Paint.dk_flat("flank", "pier", PAINT_Y, Paint.FW_PIER), Plan.top_y())
	for face in 4:
		var fo := DK.face_of(f, face)
		var plane: float = fo[0]
		var lo: float = fo[1]
		var hi: float = fo[2]
		var L := hi - lo
		if L < COMPOSE_NARROW:
			continue
		if L < COMPOSE_MIN:
			var wn := clampf(L * 0.17, 3.5, 5.5)
			DK.pilaster(b, face, plane, lo, lo + wn, ya, yb, 1.6, pn, pe, true, true)
			DK.pilaster(b, face, plane, hi - wn, hi, ya, yb, 1.6, pn, pe, true, true)
			var dn := clampf(L * 0.14, 2.4, 4.0)
			var mn := (lo + hi) * 0.5
			DK.pilaster(b, face, plane, mn - dn * 0.5, mn + dn * 0.5, ya, yb - 3.0, 0.25, deep, deep, true, true)
			stats["ribs"] += 2
			continue
		var wp := clampf(L * rng.randf_range(0.1, 0.13), 5.0, 9.0)
		var pr := rng.randf_range(1.8, 2.6)
		var cm := lo + L * rng.randf_range(0.44, 0.56)
		for x0: float in [lo, cm - wp * 0.5, hi - wp]:
			DK.pilaster(b, face, plane, x0, x0 + wp, ya, yb, pr, pn, pe, true, true)
			stats["ribs"] += 1
		var bays := [[lo + wp, cm - wp * 0.5], [cm + wp * 0.5, hi - wp]]
		var dk := 0 if rng.randf() < 0.5 else 1
		for k in 2:
			var bb: Array = bays[k]
			var bw: float = float(bb[1]) - float(bb[0])
			if bw < 7.0:
				continue
			var mid := (float(bb[0]) + float(bb[1])) * 0.5
			if k == dk:
				var dw := clampf(bw * 0.3, 2.4, 5.0)
				DK.pilaster(b, face, plane, mid - dw * 0.5, mid + dw * 0.5, ya, yb - 3.0, 0.25, deep, deep, true, true)
			else:
				var gw := clampf(bw * 0.18, 2.0, 3.2)
				DK.dark_run(b, face, plane, mid - gw * 0.5, mid + gw * 0.5, ya + 2.0, yb - 4.0)


## f shrunk about a random point so its width becomes k of the original (both axes).
static func _shrink(rng: RandomNumberGenerator, f: Array, k: float) -> Array:
	var w: float = f[1] - f[0]
	var dd: float = f[3] - f[2]
	var nw := maxf(w * k, 10.0)
	var nd := maxf(dd * rng.randf_range(k, 1.0), 10.0)
	var x0: float = f[0] + (w - nw) * rng.randf()
	var d0: float = f[2] + (dd - nd) * rng.randf()
	return [x0, x0 + nw, d0, d0 + nd]


## Slim towers standing in the main canyon line out in rings 4-6, east and west: the long
## canyon view ends in layered towers. Rings 1-3 stay open.
static func _canyon_ends(b, H: float, dep: float, gy: float) -> void:
	var p := sky_pal(Paint.dk_flat("wall", "wall", PAINT_Y, PAINT_FW), H)
	var main_mid := Plan.D_TOP - Plan.MAIN_AFTER_ROW * Plan.PITCH + Plan.SIDE - Plan.MAIN * 0.5
	for side in [-1, 1]:
		var rng := RandomNumberGenerator.new()
		rng.seed = Plan.lot_seed(side * 100, 3) ^ 0x0C0FFEE5
		var trng := Tops.rng_of(Plan.lot_seed(side * 100, 3) ^ 0x70B5EED1)
		var last := ""
		for ring in [4, 5, 6]:
			if rng.randf() < 0.25:
				continue
			var c: int = -ring if side < 0 else Plan.COLS - 1 + ring
			var rc := Plan.lot_rect(c, 0)
			var xc := rc.position.x + rc.size.x * rng.randf_range(0.2, 0.8)
			var w := rng.randf_range(18.0, 34.0)
			var wd := rng.randf_range(16.0, 30.0)
			var dc := main_mid + rng.randf_range(-12.0, 12.0)
			var f := [xc - w * 0.5, xc + w * 0.5, dc - wd * 0.5, dc + wd * 0.5]
			var top := H * rng.randf_range(0.2, 1.3)
			var form := Tops.pick(trng, Tops.WEIGHTS["canyon"], [last])
			var got := {}
			var parts := DK.tower(b, rng, f, gy, top, {"pal": p, "spire_p": 0.6, "top": Tops.dk_top(b, form, p, trng, Tops.WEIGHTS["canyon"], [last], false, got)})
			last = String(got.get("form", form))
			var st := _style(rng, ring)
			for pp in parts:
				_dress(b, rng, pp[0], pp[1], pp[2], st)
			stats["towers"] += 1
