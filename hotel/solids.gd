extends RefCounted
## HOTEL VESPER: the shared toolkit of the part regions (podium, front, block, blade, top). Not a
## region (it is not listed in scene.gd REGIONS); every part `extends "res://hotel/solids.gd"`.
## Closed solids with explicit outward normals, the plan's painted stone (height ramp, DEEP on
## every face looking up or down, recesses darker the deeper they sit), lighter corner strips,
## recessed masses (a core plus skin layers cut round slots, arched slots with round heads), and
## the window runs of the channels with their painted warm falloff (after press/regions/body.gd).
##
## How recesses are made: a mass is a CORE box inset on the faces that carry recesses, plus SKIN
## layers in front of those faces: each layer (o0..o1 measured inward from the face) is cut into
## boxes round its SLOTS [t0, t1, y0, y1, arched]. An arched slot gets a round head of radius
## (t1 - t0) / 2 whose crown is y1 (a spandrel piece closes the corners). Nested reveals = several
## layers with narrower slots. t is x on the south / north faces and d on the east / west faces.
## Negative o is in front of the face (proud pieces: piers, flutes, parapets).
##
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://hotel/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.45       ## ... and how far their colour leans toward Plan.EDGE
const ARC_SEGS := 14

## Window runs in the channels (press/regions/body.gd's vocabulary at the hotel's scale).
const RUN_W := 2.2           ## the glass strip inside a 5 m channel
const RUN_LEN := Vector2(24.0, 52.0)
const RUN_GAP := Vector2(6.0, 10.0)
const FLOOR_H := 4.0         ## transoms in the lit stretches
const LIT_LEN := Vector2(18.0, 32.0)
const GLASS_DARK := Color("#131b20")

var b
var cuts: Array = []
var soffit: Array = []
var rng := RandomNumberGenerator.new()


## Call first in every part's build(): the builder, the stone cuts, the hole's light.
func setup(p_b, seed_: int) -> void:
	b = p_b
	b.fog = 1.0
	rng.seed = seed_
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	cuts.append(Plan.hole_y0())
	cuts.append(Plan.hole_y1())
	soffit = [Plan.soffit_source()]
# -------------------------------------------------------------------------------------------
# colours

func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


## Pier and skin fronts (facing `out`): PIER stone, darker the deeper the layer sits behind the
## face (o metres; nested reveals step darker inward); their sides (in slots): wall stone darker.
func pier_col(p: Vector3, n: Vector3, out: Vector3, o := 0.0) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if n.dot(out) > 0.5:
		return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.DEEP, _depth_dark(o))
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.3 + _depth_dark(o) * 0.5)


func _depth_dark(o: float) -> float:
	return clampf(o * Plan.LAYER_DARK, 0.0, 0.6)


## The core of a mass: wall stone, darkened on the faces that sit `ins` metres behind skins.
func core_col(p: Vector3, n: Vector3, ins: Dictionary) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var f := "W"
	if n.z > 0.5:
		f = "S"
	elif n.z < -0.5:
		f = "N"
	elif n.x > 0.5:
		f = "E"
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, _depth_dark(float(ins[f])))


## The wedge roof: the slope painted dark (a roof, standing seams later), its ends wall stone.
func roof_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.2:
		# fix round 1 (pass-5 gate): a clear value ramp on the sloped roofs, darker low, lighter high
		# (the wedge read as one flat dark plane from the side)
		var t := clampf((p.y - Plan.base_y1()) / (Plan.back_roof_y1() - Plan.base_y1()), 0.0, 1.0)
		return Plan.stone_col(Plan.WALL, p, Vector3(n.x, 0.0, n.z).normalized()).lerp(Plan.DEEP, lerpf(0.75, 0.18, t))
	return wall_col(p, n)


## Arch intrados and the cove: stone darkening toward DEEP as the face turns down.
func reveal_col(p: Vector3, n: Vector3) -> Color:
	var c := Light.stone(Plan.wall_base(n), n, p.y, Plan.stone_lift(), 1.0)
	return c.lerp(Plan.DEEP, clampf(0.35 + absf(n.y) * 0.6, 0.0, 1.0))


## Flute fronts (facing `out`): between wall and pier in value; their sides a step darker.
func flute_col(p: Vector3, n: Vector3, out: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var w := Plan.stone_col(Plan.wall_base(n), p, n)
	if n.dot(out) > 0.5:
		return w.lerp(Plan.stone_col(Plan.PIER, p, n), 0.6)
	return w.lerp(Plan.DEEP, 0.22)


## Dark glass of the window runs: near black, a little of the stone's own tone in it.
func glass_col(p: Vector3, n: Vector3) -> Color:
	return GLASS_DARK.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.4)


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## The hole's reveals and floor: stone (DEEP on the floor) lit by the room's soffit, plus a painted
## warm gradient (gate-3 fix: the hole must read as a lit lantern void, not a missing grey piece):
## the reveals hot under the room, falling to dark stone at the hole's floor; the floor warm.
func hole_col(p: Vector3, n: Vector3) -> Color:
	var base := Plan.DEEP.lerp(Plan.WALL, 0.4) if absf(n.y) > 0.5 else Plan.stone_col(Plan.wall_base(n), p, n)
	var c := Light.lit(base, p, n, soffit)
	var k := clampf((p.y - Plan.hole_y0()) / Plan.HOLE_H, 0.0, 1.0)
	if n.y > 0.5:
		return c.lerp(Plan.LIT.lerp(Plan.DEEP, 0.35), 0.45)
	# fix round 1: warm only near the lit lip under the room (the top ~8 m), slate below: from the far
	# slant the whole reveal read as one big glowing panel beside VESPER
	var kt := clampf(1.0 - (Plan.hole_y1() - p.y) / 8.0, 0.0, 1.0)
	kt = kt * kt
	return c.lerp(Plan.LIT, 0.8 * kt).lerp(Plan.LIT_HOT, maxf(0.0, kt - 0.6) * 1.2)


## The glowing soffit of the room: hot in the middle, warm toward the edges.
func soffit_col(p: Vector3, _n: Vector3) -> Color:
	var dc := -(Plan.BLADE_D0 + Plan.BLADE_D1) * 0.5
	var u := absf(p.x) / Plan.HOLE_HALF
	var v := absf(p.z - dc) / ((Plan.BLADE_D1 - Plan.BLADE_D0) * 0.5)
	var k := clampf(1.0 - maxf(u, v), 0.0, 1.0)
	return Plan.LIT.lerp(Plan.LIT_HOT, k)


# -------------------------------------------------------------------------------------------
# solids

## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; sides cut at `cuts`.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.sort()
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A closed prism: the convex polygon `base` (world points) swept along `ext`.
func prism(base: PackedVector3Array, ext: Vector3, sh) -> void:
	var cen := Vector3.ZERO
	for p in base:
		cen += p
	cen /= float(base.size())
	var en := ext.normalized()
	var top := PackedVector3Array()
	for p in base:
		top.append(p + ext)
	b.poly(base, sh, -en)
	b.poly(top, sh, en)
	for i in base.size():
		var a: Vector3 = base[i]
		var c: Vector3 = base[(i + 1) % base.size()]
		var n := (c - a).cross(en).normalized()
		if n.dot((a + c) * 0.5 - cen) < 0.0:
			n = -n
		b.quad(a, c, c + ext, a + ext, sh, n)


## A flat grid of quads p0 + u * i / nu + v * j / nv, facing n (for faces that take painted light).
func quad_grid(p0: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, sh, n: Vector3) -> void:
	for i in nu:
		for j in nv:
			var a := p0 + u * (float(i) / nu) + v * (float(j) / nv)
			var du := u / float(nu)
			var dv := v / float(nv)
			b.quad(a, a + du, a + du + dv, a + dv, sh, n)


## Lighter strips on the four vertical corners of a box.
func _edges(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var esh := Callable(self, "edge_col")
	for cx in [[x0 - EDGE_O, x0 + EDGE_W], [x1 - EDGE_W, x1 + EDGE_O]]:
		for cd in [[d0 - EDGE_O, d0 + EDGE_W], [d1 - EDGE_W, d1 + EDGE_O]]:
			box(cx[0], cx[1], y0, y1, cd[0], cd[1], esh, false, false)


## One lighter strip on the vertical corner at (x, d) whose faces look toward sx (x) and sd (d);
## cap closes its top and bottom (where it stands proud of a step's top).
func _corner(x: float, d: float, sx: float, sd: float, y0: float, y1: float, cap := false) -> void:
	var xr := [x - EDGE_W, x + EDGE_O] if sx > 0.0 else [x - EDGE_O, x + EDGE_W]
	var dr := [d - EDGE_W, d + EDGE_O] if sd > 0.0 else [d - EDGE_O, d + EDGE_W]
	box(xr[0], xr[1], y0, y1, dr[0], dr[1], Callable(self, "edge_col"), cap, cap)


## A walkable slab (plan rect at walking height y) standing out from a face, on a stepped corbel
## course along that face: the face is the rect's +x side (west-face landings) or, with
## on_west false, its +d side (the front face).
func _landing(r: Rect2, y: float, on_west: bool) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var d0 := r.position.y
	var d1 := r.end.y
	var t := Plan.SLAB_T
	var wsh := Callable(self, "wall_col")
	box(x0, x1, y - t, y, d0, d1 + (0.0 if on_west else 0.5), wsh)
	if on_west:
		var w := x1 - x0
		box(x1 - w * 0.55, x1, y - t - 5.0, y - t, d0, d1, wsh)
		box(x1 - w * 0.25, x1, y - t - 10.0, y - t - 5.0, d0, d1, wsh)
	else:
		var w := d1 - d0
		box(x0, x1, y - t - 5.0, y - t, d1 - w * 0.55, d1 + 0.5, wsh)
		box(x0, x1, y - t - 10.0, y - t - 5.0, d1 - w * 0.25, d1 + 0.5, wsh)


## The cove under the L1 base course: four sloped faces from half width h0 at y0 to h1 at y1.
func _cove(h0: float, h1: float, y0: float, y1: float) -> void:
	var sh := Callable(self, "reveal_col")
	var dy := y1 - y0
	var dh := h1 - h0
	var ln := sqrt(dy * dy + dh * dh)
	var ou := dy / ln
	var dn := -dh / ln
	b.quad(Vector3(-h0, y0, h0), Vector3(h0, y0, h0), Vector3(h1, y1, h1), Vector3(-h1, y1, h1), sh, Vector3(0, dn, ou))
	b.quad(Vector3(-h0, y0, -h0), Vector3(h0, y0, -h0), Vector3(h1, y1, -h1), Vector3(-h1, y1, -h1), sh, Vector3(0, dn, -ou))
	b.quad(Vector3(h0, y0, -h0), Vector3(h0, y0, h0), Vector3(h1, y1, h1), Vector3(h1, y1, -h1), sh, Vector3(ou, dn, 0))
	b.quad(Vector3(-h0, y0, -h0), Vector3(-h0, y0, h0), Vector3(-h1, y1, h1), Vector3(-h1, y1, -h1), sh, Vector3(-ou, dn, 0))


# -------------------------------------------------------------------------------------------
# masses with recessed faces

## A face frame of the box x0..x1, d0..d1: side, plane, outward normal, world t direction.
func _frame(f: String, x0: float, x1: float, d0: float, d1: float) -> Dictionary:
	match f:
		"S": return {"f": f, "plane": d0, "n": Kit.N_SOUTH, "t": Vector3(1, 0, 0), "t0": x0, "t1": x1}
		"N": return {"f": f, "plane": d1, "n": Kit.N_NORTH, "t": Vector3(1, 0, 0), "t0": x0, "t1": x1}
		"E": return {"f": f, "plane": x1, "n": Kit.N_EAST, "t": Vector3(0, 0, -1), "t0": d0, "t1": d1}
		_: return {"f": f, "plane": x0, "n": Kit.N_WEST, "t": Vector3(0, 0, -1), "t0": d0, "t1": d1}


## World point of a face frame at (t along, o inward from the face plane, y).
func _fp(fr: Dictionary, t: float, o: float, y: float) -> Vector3:
	var pl: float = fr["plane"]
	match String(fr["f"]):
		"S": return Vector3(t, y, -(pl + o))
		"N": return Vector3(t, y, -(pl - o))
		"E": return Vector3(pl - o, y, -t)
		_: return Vector3(pl + o, y, -t)


## A closed box in a face frame (t0..t1, o0..o1 inward, y0..y1).
func _piece(fr: Dictionary, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh) -> void:
	if t1 - t0 < 0.01 or o1 - o0 < 0.01 or y1 - y0 < 0.01:
		return
	var a := _fp(fr, t0, o0, y0)
	var c := _fp(fr, t1, o1, y1)
	box(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(-a.z, -c.z), maxf(-a.z, -c.z), sh)


## The spans of lo..hi not covered by the [a, b] gaps.
func _complement(lo: float, hi: float, gaps: Array) -> Array:
	var gs := gaps.duplicate()
	gs.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	var out: Array = []
	var x := lo
	for g in gs:
		if float(g[0]) > x + 0.01:
			out.append([x, minf(float(g[0]), hi)])
		x = maxf(x, float(g[1]))
	if hi > x + 0.01:
		out.append([x, hi])
	return out


## A mass x0..x1, y0..y1, d0..d1: a core inset on every face listed in `skins`, plus the skin
## layers {face: [[o0, o1, [[t0, t1, sy0, sy1, arched], ...]], ...]} cut round their slots.
func _mass(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, skins: Dictionary, top := true, bottom := true) -> void:
	var ins := {"S": 0.0, "N": 0.0, "E": 0.0, "W": 0.0}
	for f in skins:
		for layer in skins[f]:
			ins[f] = maxf(float(ins[f]), float(layer[1]))
	box(x0 + float(ins["W"]), x1 - float(ins["E"]), y0, y1, d0 + float(ins["S"]), d1 - float(ins["N"]), Callable(self, "core_col").bind(ins), top, bottom)
	for f in skins:
		var fr := _frame(f, x0, x1, d0, d1)
		for layer in skins[f]:
			var o0: float = layer[0]
			var o1: float = layer[1]
			var psh := Callable(self, "pier_col").bind(fr["n"], o0)
			var slots: Array = layer[2]
			var ys: Array = [y0, y1]
			for s in slots:
				for yy in [float(s[2]), float(s[3])]:
					if yy > y0 + 0.01 and yy < y1 - 0.01 and not ys.has(yy):
						ys.append(yy)
			ys.sort()
			for i in ys.size() - 1:
				var ya: float = ys[i]
				var yb: float = ys[i + 1]
				var gaps: Array = []
				for s in slots:
					if float(s[2]) <= ya + 0.01 and float(s[3]) >= yb - 0.01:
						gaps.append([float(s[0]), float(s[1])])
				for span in _complement(float(fr["t0"]), float(fr["t1"]), gaps):
					_piece(fr, span[0], span[1], o0, o1, ya, yb, psh)
			for s in slots:
				if s[4]:
					_spandrel(fr, float(s[0]), float(s[1]), float(s[3]), o0, o1, psh)


## The round head of an arched slot t0..t1 with its crown at yc, in the layer o0..o1: the solid
## between the semicircle and the square above the springing line, closed.
func _spandrel(fr: Dictionary, t0: float, t1: float, yc: float, o0: float, o1: float, sh) -> void:
	var r := (t1 - t0) * 0.5
	var tc := (t0 + t1) * 0.5
	var ys := yc - r
	var n_out: Vector3 = fr["n"]
	var tw: Vector3 = fr["t"]
	var rsh := Callable(self, "reveal_col")
	for k in ARC_SEGS:
		var a0 := PI - PI * float(k) / ARC_SEGS
		var a1 := PI - PI * float(k + 1) / ARC_SEGS
		var ta := tc + r * cos(a0)
		var tb := tc + r * cos(a1)
		var ya := ys + r * sin(a0)
		var yb := ys + r * sin(a1)
		for side in [[o0, n_out], [o1, -n_out]]:
			var o: float = side[0]
			var nn: Vector3 = side[1]
			var pa := _fp(fr, ta, o, ya)
			var pb := _fp(fr, tb, o, yb)
			var qa := _fp(fr, ta, o, yc)
			var qb := _fp(fr, tb, o, yc)
			if yc - ya > 0.01 or yc - yb > 0.01:
				if yc - ya < 0.01:
					b.tri(pa, pb, qb, sh, nn)
				elif yc - yb < 0.01:
					b.tri(pa, pb, qa, sh, nn)
				else:
					b.quad(pa, pb, qb, qa, sh, nn)
		var am := (a0 + a1) * 0.5
		var n_in := (-tw * cos(am) - Vector3.UP * sin(am)).normalized()
		b.quad(_fp(fr, ta, o0, ya), _fp(fr, tb, o0, yb), _fp(fr, tb, o1, yb), _fp(fr, ta, o1, ya), rsh, n_in)
	# the sides at t0 / t1 and the top (inside neighbouring pieces, but closed all the same)
	b.quad(_fp(fr, t0, o0, ys), _fp(fr, t0, o1, ys), _fp(fr, t0, o1, yc), _fp(fr, t0, o0, yc), sh, -tw)
	b.quad(_fp(fr, t1, o0, ys), _fp(fr, t1, o1, ys), _fp(fr, t1, o1, yc), _fp(fr, t1, o0, yc), sh, tw)
	b.quad(_fp(fr, t0, o0, yc), _fp(fr, t1, o0, yc), _fp(fr, t1, o1, yc), _fp(fr, t0, o1, yc), Plan.DEEP, Vector3.UP)


# -------------------------------------------------------------------------------------------
# window runs in a channel

## The runs of one channel: a stack of tall narrow dark glass strips on the channel floor (o =
## `floor_o` inward from the face plane of frame fr), centred at t = tc, between y0 and y1, with
## stone between them. Each [yc, half height] in `lit` lights the part of the runs it covers
## (one loose lit group of a face; a few floors, not the whole run). cw: the channel's width.
func channel_runs(fr: Dictionary, tc: float, floor_o: float, cw: float, y0: float, y1: float, lit: Array) -> void:
	var o := floor_o - 0.05
	var n: Vector3 = fr["n"]
	var y := y1 - rng.randf_range(2.5, 6.0)
	while y > y0 + 8.0:
		var ya := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), y0 + 2.5)
		if y - ya > 6.0:
			var wa := tc - RUN_W * 0.5
			var wb := tc + RUN_W * 0.5
			b.view_origin = _fp(fr, tc, o, (ya + y) * 0.5) + n * 1000.0
			b.quad(_fp(fr, wa, o, ya), _fp(fr, wb, o, ya), _fp(fr, wb, o, y), _fp(fr, wa, o, y), Callable(self, "glass_col"), n)
			for g in lit:
				var gy: float = g[0]
				var gh: float = g[1]
				var la := maxf(ya + 1.0, gy - gh + rng.randf_range(-4.0, 4.0))
				var lb := minf(y - 1.0, minf(gy + gh, la + rng.randf_range(LIT_LEN.x, LIT_LEN.y)))
				if lb - la > 5.0:
					lit_run(fr, wa, wb, o - 0.04, floor_o, cw, la, lb)
		y = ya - rng.randf_range(RUN_GAP.x, RUN_GAP.y)


## A lit stretch of a run: warm glass with floor transoms, and its painted falloff on the channel
## floor round it (strongest on the sill) and on the channel's two side walls (warm at the back,
## fading toward the face).
func lit_run(fr: Dictionary, wa: float, wb: float, o: float, floor_o: float, cw: float, y0: float, y1: float) -> void:
	var r := rng.randf()
	var col: Color = Plan.LIT
	if r < 0.15:
		col = Plan.LIT_HOT
	elif r < 0.3:
		col = Plan.LIT.lerp(Color("#b9a58a"), 0.45)
	lit_strip(fr, wa, wb, o, floor_o, cw, y0, y1, FLOOR_H, col, rng.randf_range(0.85, 1.0))


## The same with its transom pitch and colour given (row_h: metres between transoms).
func lit_strip(fr: Dictionary, wa: float, wb: float, o: float, floor_o: float, cw: float, y0: float, y1: float, row_h: float, col: Color, inten: float, cheek := 0.55) -> void:
	var n: Vector3 = fr["n"]
	var tw: Vector3 = fr["t"]
	var bl := _fp(fr, wa, o, y0)
	var br := _fp(fr, wb, o, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.view_origin = (bl + br) * 0.5 + n * 1000.0
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": 1, "rows": maxi(1, int(round((y1 - y0) / row_h))), "bar": 0.2 / maxf(y1 - y0, 1.0),
		"intensity": inten, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.5)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oo := floor_o - 0.03
	var tc := (wa + wb) * 0.5
	var m := cw * 0.5
	var inner := [_fp(fr, wa, oo, y0), _fp(fr, wb, oo, y0), _fp(fr, wb, oo, y1), _fp(fr, wa, oo, y1)]
	var outer := [_fp(fr, tc - m, oo, y0 - 4.0), _fp(fr, tc + m, oo, y0 - 4.0), _fp(fr, tc + m, oo, y1 + 2.0), _fp(fr, tc - m, oo, y1 + 2.0)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	var w2 := Color(warm.r, warm.g, warm.b, cheek)
	var w3 := Color(warm.r, warm.g, warm.b, 0.08)
	for s in [-1.0, 1.0]:
		var t: float = tc + s * (m - 0.03)
		var ba := _fp(fr, t, floor_o, y0 - 2.0)
		var bb := _fp(fr, t, floor_o, y1 + 2.0)
		var fa := _fp(fr, t, 0.0, y0 - 2.0)
		var fb := _fp(fr, t, 0.0, y1 + 2.0)
		b.view_origin = (ba + bb) * 0.5 - tw * s * 100.0
		b.overlay_poly(PackedVector3Array([ba, bb, fb, fa]), [w2, w2, w3, w3], 1.0, 0.0)
	b.view_origin = _fp(fr, tc, oo, (y0 + y1) * 0.5) + n * 1000.0
