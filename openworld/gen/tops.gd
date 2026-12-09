extends RefCounted
## BLUNT TOPS of the generated towers (lot towers, the main canyon's free towers, the outer city,
## the far skyline). The owner rejected the pointed and toothed roofs (2026-12-04: a sharp spire
## with a needle was "too pointy", a stone pyramid with a needle over toothed setbacks looked
## "too much like a castle"), so no generated tower carries a needle, a pyramid or a stack of many
## small setbacks any more. Instead each tower gets ONE top from a small family of blunt forms,
## each a closed solid of a few big pieces, all taken from forms in this repo that were not
## objected to (backdrop/buildings/*.gd, tower/regions/):
##   attic   a flat head with a short recessed attic (backdrop slab / octagon heads)
##   sealed  a plain sealed block on a head band (ziggurat's vault block)
##   tiers   two or three big telescoping blunt tiers
##   stair   a slab whose roof climbs in three big steps along its long axis (THE CENTRAL EXCHANGE)
##   fin     a single thick fin standing on the roof
##   drum    a short attic with a blunt octagonal beacon drum on it (THE BEACON TOWER)
##   hall    a round hall roof (a barrel vault along the long axis) with two stacks (THE STEAM WORKS)
##   gear    working roof gear sized to the building: one mast, or a group of two or three
## Weights per district (a district reads as one family); callers keep neighbours apart (pick()
## avoids the forms in `avoid`). A top never rises above the old top (crown + spire) it replaces.
## Everything here draws from the rng it is given: callers pass a SEPARATE generator seeded from
## the tower's own seed, never one that feeds the layout.
## Axes: x east, d depth north (world z = -d), y up. Footprints f = [x0, x1, d0, d1].

const Plan = preload("res://openworld/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")

## How far (x the top's short side) a form may rise above the old flat roof into the budget the
## old spire left (never above the old spire's tip).
const RISE := {"attic": 0.08, "sealed": 0.14, "tiers": 0.18, "stair": 0.3, "fin": 0.5, "drum": 0.45, "hall": 0.4, "gear": 0.9}

## District families (weights). Quarters of the grid: north / south of the main canyon, west / east
## of the D|E canyon; the named districts have their own; "canyon" = the slim free towers standing
## in the main canyon; "far" = the far skyline's big silhouettes.
const WEIGHTS := {
	"nw": {"attic": 3.0, "tiers": 3.0, "stair": 2.0, "fin": 1.0, "drum": 1.0, "hall": 0.4, "sealed": 1.5, "gear": 0.6},
	"ne": {"attic": 2.0, "tiers": 2.0, "stair": 1.0, "fin": 2.5, "drum": 2.0, "hall": 0.4, "sealed": 1.0, "gear": 0.6},
	"sw": {"attic": 2.0, "tiers": 2.0, "stair": 1.0, "fin": 0.6, "drum": 0.6, "hall": 2.0, "sealed": 2.5, "gear": 0.8},
	"se": {"attic": 2.5, "tiers": 3.0, "stair": 2.5, "fin": 1.0, "drum": 1.0, "hall": 1.0, "sealed": 1.0, "gear": 0.8},
	"Kasino": {"attic": 2.0, "tiers": 3.0, "drum": 3.0, "fin": 1.0, "sealed": 1.0},
	"Maschinenhalle": {"hall": 4.0, "sealed": 2.0, "attic": 1.0, "gear": 1.0},
	"Hangar": {"gear": 3.0, "stair": 2.0, "sealed": 1.5, "attic": 1.0},
	"Mordhaus": {"sealed": 3.0, "attic": 2.0, "tiers": 1.0},
	"Kreuzung": {"tiers": 2.0, "attic": 2.0, "stair": 1.5, "sealed": 1.0},
	"canyon": {"attic": 3.0, "sealed": 2.0, "tiers": 2.0, "drum": 1.5, "fin": 1.0},
	"far": {"attic": 2.0, "tiers": 3.0, "stair": 2.0, "fin": 1.0, "drum": 1.0, "sealed": 2.0, "hall": 0.5},
}


## The family of a cell (c, r) on the grid's pitch (grid lots and the outer city's lots alike).
static func table_for(c: int, r: int, district := "") -> Dictionary:
	if district != "" and WEIGHTS.has(district):
		return WEIGHTS[district]
	var north := r < Plan.MAIN_AFTER_ROW
	var west := c < Plan.COLS / 2
	return WEIGHTS[("n" if north else "s") + ("w" if west else "e")]


## A weighted pick from table, never one of the forms in avoid (unless nothing else is left).
static func pick(rng: RandomNumberGenerator, table: Dictionary, avoid: Array) -> String:
	var tot := 0.0
	for k in table:
		if not avoid.has(k):
			tot += float(table[k])
	if tot <= 0.0:
		return String(table.keys()[0])
	var u := rng.randf() * tot
	for k in table:
		if avoid.has(k):
			continue
		u -= float(table[k])
		if u <= 0.0:
			return String(k)
	for k in table:
		if not avoid.has(k):
			return String(k)
	return "attic"


## A fresh generator for a tower's dressing, from its own seed (never a layout generator).
static func rng_of(seed: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = seed
	return g


static func _inset(f: Array, kx: float, kd: float) -> Array:
	var w: float = f[1] - f[0]
	var dd: float = f[3] - f[2]
	return [f[0] + w * kx, f[1] - w * kx, f[2] + dd * kd, f[3] - dd * kd]


static func _box(f: Array, y0: float, y1: float) -> Dictionary:
	return {"t": "box", "f": f, "y0": y0, "y1": y1}


## The pieces of one top on footprint f: it starts at y0 (the bottom of the solid it replaces, so
## the old flat roof y_roof keeps its place within it) and may rise up to y_lim (>= y_roof).
## Returns [{"t": "box", "f", "y0", "y1"} | {"t": "oct", "x", "d", "r", "y0", "y1"} |
## {"t": "vault", "f", "y0", "r", "ax"}], bottom up; [] if nothing fits (then draw the plain solid).
static func plan(form: String, f: Array, y0: float, y_roof: float, y_lim: float, rng: RandomNumberGenerator) -> Array:
	var wx: float = f[1] - f[0]
	var wd: float = f[3] - f[2]
	var w := minf(wx, wd)
	if w < 6.0 or y_roof - y0 < 4.0:
		return []
	var budget := maxf(y_lim - y_roof, 0.0)
	if form == "gear" and budget < 16.0:
		form = "attic"
	var y1 := y_roof + minf(budget, float(RISE.get(form, 0.1)) * w)
	var H := y1 - y0
	var along_x := wx >= wd
	var out: Array = []
	match form:
		"attic":
			var a := clampf(0.2 * w, 5.0, 0.35 * H)
			out.append(_box(f, y0, y1 - a))
			out.append(_box(_inset(f, rng.randf_range(0.1, 0.16), rng.randf_range(0.1, 0.16)), y1 - a, y1))
		"sealed":
			var s := clampf(0.45 * H, 8.0, 0.6 * H)
			var band := clampf(0.04 * w, 1.5, 3.0)
			out.append(_box(f, y0, y1 - s - band))
			out.append(_box(_inset(f, 0.03, 0.03), y1 - s - band, y1 - s))
			out.append(_box(_inset(f, rng.randf_range(0.14, 0.2), rng.randf_range(0.14, 0.2)), y1 - s, y1))
		"tiers":
			var n := 3 if (H > 0.9 * w and rng.randf() < 0.5) else 2
			var fr: Array = [0.58, 0.42] if n == 2 else [0.46, 0.32, 0.22]
			var cur: Array = f
			var y := y0
			for i in n:
				var th: float = H * float(fr[i])
				out.append(_box(cur, y, y + th if i < n - 1 else y1))
				y += th
				var k := rng.randf_range(0.11, 0.16)
				cur = _inset(cur, k, k * rng.randf_range(0.8, 1.2))
				if cur[1] - cur[0] < 5.0 or cur[3] - cur[2] < 5.0:
					break
		"stair":
			var base_top := y0 + H * 0.45
			out.append(_box(f, y0, base_top))
			var dir := 1.0 if rng.randf() < 0.5 else -1.0
			var lo: float = f[0] if along_x else f[2]
			var hi: float = f[1] if along_x else f[3]
			var L := hi - lo
			var y := base_top
			for i in 3:
				var frac := 1.0 - 0.3 * float(i)
				var a := lo if dir > 0.0 else hi - L * frac
				var b := lo + L * frac if dir > 0.0 else hi
				var yn := base_top + (y1 - base_top) * float(i + 1) / 3.0
				var g: Array = [a, b, f[2], f[3]] if along_x else [f[0], f[1], a, b]
				if i > 0:
					var ins := (wd if along_x else wx) * 0.06
					g = [g[0], g[1], g[2] + ins, g[3] - ins] if along_x else [g[0] + ins, g[1] - ins, g[2], g[3]]
				out.append(_box(g, y, yn))
				y = yn
		"fin":
			var fh := clampf(0.55 * H, 8.0, 0.8 * H)
			var base_top := y1 - fh
			out.append(_box(f, y0, base_top))
			var t := clampf(0.1 * w, 2.5, 6.0)
			var L := (wx if along_x else wd) * rng.randf_range(0.45, 0.6)
			var cx: float = (f[0] + f[1]) * 0.5
			var cd: float = (f[2] + f[3]) * 0.5
			var g: Array = [cx - L * 0.5, cx + L * 0.5, cd - t * 0.5, cd + t * 0.5] if along_x else [cx - t * 0.5, cx + t * 0.5, cd - L * 0.5, cd + L * 0.5]
			out.append(_box(g, base_top, y1))
		"drum":
			var dh := clampf(0.55 * H, 8.0, 0.7 * w)
			dh = minf(dh, 0.8 * H)
			var base_top := y1 - dh
			out.append(_box(f, y0, base_top))
			var at := _inset(f, 0.16, 0.16)
			var ya := base_top + dh * 0.4
			out.append(_box(at, base_top, ya))
			var r := 0.5 * minf(at[1] - at[0], at[3] - at[2]) * rng.randf_range(0.6, 0.8)
			out.append({"t": "oct", "x": (f[0] + f[1]) * 0.5, "d": (f[2] + f[3]) * 0.5, "r": r, "y0": ya, "y1": y1})
		"hall":
			var r := 0.5 * w * 0.86
			r = minf(r, 0.5 * H)
			if r < 4.0:
				return plan("attic", f, y0, y_roof, y_lim, rng)
			var base_top := y1 - r * 1.35
			out.append(_box(f, y0, base_top))
			var ins := 0.5 * (w - 2.0 * r)
			var L := (wx if along_x else wd)
			var vf: Array = [f[0] + L * 0.08, f[1] - L * 0.08, f[2] + ins, f[3] - ins] if along_x else [f[0] + ins, f[1] - ins, f[2] + L * 0.08, f[3] - L * 0.08]
			out.append({"t": "vault", "f": vf, "y0": base_top, "r": r, "ax": 0 if along_x else 1})
			# two stacks at the ends of the vault, on its axis, up to the top
			var sw := clampf(0.1 * w, 2.5, 6.0)
			var cx: float = (f[0] + f[1]) * 0.5
			var cd: float = (f[2] + f[3]) * 0.5
			for e: float in [-1.0, 1.0]:
				if along_x:
					var x := cx + e * (L * 0.42 - sw)
					out.append(_box([x - sw * 0.5, x + sw * 0.5, cd - sw * 0.5, cd + sw * 0.5], base_top, y1))
				else:
					var d := cd + e * (L * 0.42 - sw)
					out.append(_box([cx - sw * 0.5, cx + sw * 0.5, d - sw * 0.5, d + sw * 0.5], base_top, y1))
		"gear":
			# the old flat roof stays; on it a plinth and one mast, or a group of two or three
			out.append(_box(f, y0, y_roof))
			var cx: float = (f[0] + f[1]) * 0.5 + (wx * rng.randf_range(-0.15, 0.15))
			var cd: float = (f[2] + f[3]) * 0.5 + (wd * rng.randf_range(-0.15, 0.15))
			var pw := clampf(0.14 * w, 4.0, 10.0)
			var ph := clampf(0.12 * budget, 3.0, 8.0)
			out.append(_box([cx - pw, cx + pw, cd - pw * 0.7, cd + pw * 0.7], y_roof, y_roof + ph))
			var mh := minf(budget, maxf(0.9 * w, 30.0))
			if rng.randf() < 0.5:
				var mw := clampf(0.02 * w, 1.0, 1.6)
				out.append(_box([cx - mw, cx + mw, cd - mw, cd + mw], y_roof + ph, y_roof + mh))
			else:
				var n := rng.randi_range(2, 3)
				for i in n:
					var off := (float(i) - float(n - 1) * 0.5) * pw * 0.7
					var mw := 0.55
					var hh := mh * rng.randf_range(0.45, 0.85) * (1.0 if i == 0 else 0.8)
					var x := cx + (off if along_x else 0.0)
					var d := cd + (0.0 if along_x else off)
					out.append(_box([x - mw, x + mw, d - mw, d + mw], y_roof + ph, y_roof + ph + maxf(hh, 6.0)))
		_:
			return []
	return out


## Top of a planned top (its highest piece).
static func top_of(prims: Array) -> float:
	var t := -INF
	for pr in prims:
		match String(pr["t"]):
			"vault":
				t = maxf(t, float(pr["y0"]) + float(pr["r"]))
			_:
				t = maxf(t, float(pr["y1"]))
	return t


# ---------------------------------------------------------------------------------------------
# Drawing: into a Builder with Kit colours (the lot towers, emit_towers.gd) ...

static func emit_kit(b, prims: Array) -> void:
	for pr in prims:
		match String(pr["t"]):
			"box":
				var f: Array = pr["f"]
				Kit.box(b, f[0], f[1], pr["y0"], pr["y1"], f[2], f[3], Kit.MASS, null, Kit.MASS_X)
			"oct":
				_oct(pr, func(a, bb, c, d, n): b.quad(a, bb, c, d, _kit_col(n), n), func(a, bb, c, n): b.tri(a, bb, c, _kit_col(n), n))
			"vault":
				_vault(pr, func(a, bb, c, d, n): b.quad(a, bb, c, d, _kit_col(n), n), func(a, bb, c, n): b.tri(a, bb, c, _kit_col(n), n))


static func _kit_col(n: Vector3) -> Color:
	if n.y > 0.55:
		return Kit.ROOF
	return Kit.MASS if absf(n.z) >= absf(n.x) else Kit.MASS_X


## ... or into deco_kit's batch with a palette p (backdrop towers). tip: the maroon tip on the
## top TIP_LEN of the highest piece (as DK.tower's spires had it), but only where that piece is
## small (a drum, a fin, a stack, a mast): a maroon lid over a whole flat roof would read as red
## stone, and red belongs to the sky.
static func emit_dk(bld, prims: Array, p: Array, tip := false) -> void:
	var yt := top_of(prims)
	var base_w := 1.0
	if not prims.is_empty() and String(prims[0]["t"]) == "box":
		var f0: Array = prims[0]["f"]
		base_w = maxf(f0[1] - f0[0], f0[3] - f0[2])
	for pr in prims:
		var pp := p
		var small := true
		if String(pr["t"]) == "box":
			var fp: Array = pr["f"]
			small = minf(fp[1] - fp[0], fp[3] - fp[2]) < 0.3 * base_w
		var hi := small and String(pr["t"]) != "vault" and absf(float(pr["y1"]) - yt) < 0.01
		if tip and hi:
			var L := clampf((float(pr["y1"]) - float(pr["y0"])) * 0.6, DK.TIP_LEN.x, DK.TIP_LEN.y)
			var ys := maxf(float(pr["y0"]), float(pr["y1"]) - L)
			if String(pr["t"]) == "box":
				var f: Array = pr["f"]
				DK.box(bld, f[0], f[1], pr["y0"], ys, f[2], f[3], p, DK.F_SIDES)
				DK.box(bld, f[0], f[1], ys, pr["y1"], f[2], f[3], DK._tip_pal(p, ys, pr["y1"]))
				continue
			pp = DK._tip_pal(p, ys, pr["y1"])
		match String(pr["t"]):
			"box":
				var f: Array = pr["f"]
				DK.box(bld, f[0], f[1], pr["y0"], pr["y1"], f[2], f[3], pp)
			"oct":
				_oct(pr, func(a, bb, c, d, n): DK.quad(null, a, bb, c, d, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), _dk_col(pp, n, d.y), 0.0),
					func(a, bb, c, n): DK.tri(null, a, bb, c, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), 0.0))
			"vault":
				_vault(pr, func(a, bb, c, d, n): DK.quad(null, a, bb, c, d, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), _dk_col(pp, n, d.y), 0.0),
					func(a, bb, c, n): DK.tri(null, a, bb, c, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), 0.0))


## The callable DK.tower's o.top wants: plans `form` with trng and draws it with palette p.
static func dk_top(b, form: String, p: Array, trng: RandomNumberGenerator) -> Callable:
	return func(f: Array, y0: float, y_roof: float, y_lim: float, tip: bool) -> bool:
		var pr := plan(form, f, y0, y_roof, y_lim, trng)
		if pr.is_empty():
			return false
		emit_dk(b, pr, p, tip)
		return true


static func _dk_col(p: Array, n: Vector3, y: float) -> Color:
	if n.y > 0.55:
		return p[4]
	var t := DK._ramp_t(p, y)
	if absf(n.z) >= absf(n.x):
		return (p[0] as Color).lerp(p[1], t)
	return (p[2] as Color).lerp(p[3], t)


## Closed octagonal prism (sides, top; no bottom: it always stands on a roof).
static func _oct(pr: Dictionary, q: Callable, t: Callable) -> void:
	var x: float = pr["x"]
	var z: float = -float(pr["d"])
	var r: float = pr["r"]
	var y0: float = pr["y0"]
	var y1: float = pr["y1"]
	var pts: Array = []
	for i in 8:
		var a := (float(i) + 0.5) * TAU / 8.0
		pts.append(Vector2(x + r * cos(a), z + r * sin(a)))
	var top_c := Vector3(x, y1, z)
	for i in 8:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % 8]
		var m := (p0 + p1) * 0.5
		var n := Vector3(m.x - x, 0.0, m.y - z).normalized()
		q.call(Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(p1.x, y1, p1.y), Vector3(p0.x, y1, p0.y), n)
		t.call(top_c, Vector3(p0.x, y1, p0.y), Vector3(p1.x, y1, p1.y), Vector3.UP)


## Closed barrel vault: a half cylinder of radius r springing at y0 across the short side of f,
## run along x (ax 0) or d (ax 1); curved face, two end caps (fans), no bottom (it stands on a roof).
static func _vault(pr: Dictionary, q: Callable, t: Callable) -> void:
	var f: Array = pr["f"]
	var y0: float = pr["y0"]
	var r: float = pr["r"]
	var ax: int = pr["ax"]
	var segs := 8
	# cross-section points (u across the short side from its centre, v up), from one side over the top
	var cs: Array = []
	for i in segs + 1:
		var a := PI * float(i) / float(segs)
		cs.append(Vector2(-r * cos(a), r * sin(a)))
	var cu: float = (f[2] + f[3]) * 0.5 if ax == 0 else (f[0] + f[1]) * 0.5
	var a0: float = f[0] if ax == 0 else f[2]
	var a1: float = f[1] if ax == 0 else f[3]
	var P := func(along: float, u: float, v: float) -> Vector3:
		if ax == 0:
			return Vector3(along, y0 + v, -(cu + u))
		return Vector3(cu + u, y0 + v, -along)
	for i in segs:
		var c0: Vector2 = cs[i]
		var c1: Vector2 = cs[i + 1]
		var m := (c0 + c1) * 0.5
		var nn := m.normalized()
		var n := Vector3(0.0, nn.y, -nn.x) if ax == 0 else Vector3(nn.x, nn.y, 0.0)
		q.call(P.call(a0, c0.x, c0.y), P.call(a1, c0.x, c0.y), P.call(a1, c1.x, c1.y), P.call(a0, c1.x, c1.y), n)
		# end caps (fan from the springing line's centre)
		var n0 := Vector3(-1, 0, 0) if ax == 0 else Vector3(0, 0, 1)
		var n1 := -n0
		t.call(P.call(a0, 0.0, 0.0), P.call(a0, c0.x, c0.y), P.call(a0, c1.x, c1.y), n0)
		t.call(P.call(a1, 0.0, 0.0), P.call(a1, c0.x, c0.y), P.call(a1, c1.x, c1.y), n1)
