extends RefCounted
## ESTREL & CIE: the shared kit of the part regions (regions/stem.gd, box.gd, body.gd, roof.gd,
## front.gd extend this file). Holds the painted light sources every part shades with (so the
## seams match), the stone colours, and the geometry helpers (closed prisms with recessed holes,
## face boxes, lit window runs with their falloff). Nothing here builds on its own.
##
## Axes: x east, d north (world z = -d), y up. The front is the local SOUTH face (world +z; in the
## open world it turns WEST).

const Plan = preload("res://auction/plan.gd")
const Light = preload("res://tower/light.gd")

const EDGE_W := 1.3          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.06         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.62       ## ... and how far their colour leans toward Plan.EDGE
const MAX_CELLS := 220       ## a lit face is cut into at most this many cells
const UP := Vector3.UP
const GLASS_DARK := Color("#121a1f")   ## dark glass (unlit window runs, the pavilion's dark bars)

var b
var cuts: Array = []         ## y levels where vertical faces are cut, so the gradient is exact
var srcs: Array = []         ## painted light sources (Light.area)
var _near: Array = []        ## the sources near the face being emitted (set by rect())


func setup(p_b) -> void:
	b = p_b
	b.fog = 1.0
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	_lights()


# ===========================================================================================
# light sources (shared by every part: a part paints only the stone it owns, with all of them)

func _lights() -> void:
	srcs = []
	var ey := Plan.entry_y()
	# the four chamfer slits: at the back of their reveals
	var bo := Plan.body_outline()
	for i in [1, 3, 5, 7]:
		var fr := frame(bo[i], bo[(i + 1) % 8])
		var tc: float = fr[3] * 0.5
		var o := -(Plan.SLIT_REVEAL_DEEP + Plan.SLIT_DEEP) + 0.05
		var c: Vector3 = fr[0] + fr[1] * tc + fr[2] * o + UP * (ey + (Plan.SLIT_Y0 + Plan.SLIT_Y1) * 0.5)
		srcs.append(Light.area(c, fr[2], fr[1] * Plan.SLIT_W * 0.5, UP * (Plan.SLIT_Y1 - Plan.SLIT_Y0) * 0.5, Plan.SLIT_LIGHT, 4.0, Vector2(0.3, 1.0)))
	# the salon window: its light low and deep inside (only the lowest part of the glass glows)
	var zb := -Plan.BODY_D0 - Plan.REVEAL * Plan.REVEALS + 0.05
	var sy0 := ey + Plan.SALON_Y0
	srcs.append(Light.area(Vector3(0, sy0 + 3.0, zb), Vector3(0, 0, 1), Vector3(Plan.SALON_W * 0.5, 0, 0), Vector3(0, 3.0, 0), 0.4, 4.0, Vector2(0.4, 0.4)))
	# the door at the back of the stepped frame (pass 3 builds the door; the light stays)
	# (gate fix) the doorway is 6 x 4.6 now: the source shrinks with it and reaches 3.5 m, so the
	# reveals go from warm at the jamb to slate within one step
	srcs.append(Light.area(Vector3(0, ey + Plan.DOOR_H * 0.5, zb), Vector3(0, 0, 1), Vector3(Plan.DOOR_W * 0.5, 0, 0), Vector3(0, Plan.DOOR_H * 0.5, 0), 0.6, 3.5, Vector2(0.3, 0.3)))
	# (gate fix) the stepped grille's lights over the doorway: a weak short source
	srcs.append(Light.area(Vector3(0, ey + 8.5, zb + 0.3), Vector3(0, 0, 1), Vector3(3.6, 0, 0), Vector3(0, 2.6, 0), 0.25, 2.5, Vector2(0.4, 0.4)))
	# (pass 3) the canopy's lit soffit, facing down onto the threshold and the landing
	var cz1 := -Plan.BODY_D0 + Plan.CANOPY_OUT
	srcs.append(Light.area(Vector3(0, ey + Plan.CANOPY_Y - 0.05, (zb + cz1) * 0.5), Vector3.DOWN, Vector3(Plan.CANOPY_W * 0.5 - 0.6, 0, 0), Vector3(0, 0, (cz1 - zb) * 0.5 - 0.5), 0.28, 4.0, Vector2(0.5, 0.5)))
	# (pass 5) the two door vitrines (in place of the pass-3 lamp standards): the low glow inside
	# each case falls out of its front glass onto the paving and, weaker, sideways onto its pylon
	for sx in [-1.0, 1.0]:
		var cy := ey + Plan.CASE_PLINTH + 0.7
		var cc := Vector3(sx * Plan.LAMP_X, cy, -Plan.LAMP_D)
		srcs.append(Light.area(cc + Vector3(0, 0, Plan.CASE_HD + 0.02), Vector3(0, 0, 1), Vector3(Plan.CASE_HW - 0.2, 0, 0), Vector3(0, 0.5, 0), 0.55, 2.4, Vector2(0.4, 0.4)))
		srcs.append(Light.area(cc + Vector3(sx * (Plan.CASE_HW + 0.02), 0, 0), Vector3(sx, 0, 0), Vector3(0, 0, Plan.CASE_HD - 0.2), Vector3(0, 0.5, 0), 0.35, 2.0, Vector2(0.4, 0.4)))
	# (pass 3) the lift's L4 stop: two small lamps on the cheeks' fronts beside the slot
	for sd in [-1.0, 1.0]:
		var dc: float = sd * (Plan.LIFT_W * 0.5 + Plan.LIFT_CHEEK_W * 0.5)
		srcs.append(Light.area(Vector3(Plan.HALF_BOX + Plan.LIFT_CHEEK_OUT + 0.12, ey + 2.4, -dc), Vector3(1, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0.55, 0), 0.8, 2.6, Vector2(0.4, 0.4)))
	# the jeweller's shopfront
	var sy := Plan.shop_y()
	srcs.append(Light.area(Vector3(0, sy + 1.0 + Plan.SHOP_H * 0.5, Plan.HALF_STEM - Plan.SHOP_RECESS_DEEP + 0.05), Vector3(0, 0, 1), Vector3(Plan.SHOP_W * 0.5, 0, 0), Vector3(0, Plan.SHOP_H * 0.5, 0), 1.0, 6.0, Vector2(0.5, 0.3)))
	# the dock mouth's glowing back wall
	var dy := Plan.dock_y()
	srcs.append(Light.area(Vector3(-Plan.HALF_STEM + Plan.MOUTH_DEEP - 0.05, dy + Plan.MOUTH_H * 0.45, 0), Vector3(-1, 0, 0), Vector3(0, 0, Plan.MOUTH_W * 0.5 - 1.0), Vector3(0, Plan.MOUTH_H * 0.4, 0), 0.75, 9.0, Vector2(0.5, 0.3)))
	# the pavilion's eight glass faces
	var lo := Plan.oct_outline(Plan.LANTERN_HALF)
	var ly := Plan.lantern_y0() + Plan.LANTERN_H * 0.5
	for i in 8:
		var fr := frame(lo[i], lo[(i + 1) % 8])
		var c: Vector3 = fr[0] + fr[1] * (fr[3] * 0.5) + UP * ly
		srcs.append(Light.area(c, fr[2], fr[1] * (fr[3] * 0.5 - Plan.LANTERN_PIER * 0.5), UP * (Plan.LANTERN_H * 0.5 - Plan.LANTERN_SILL), 1.0, 6.0, Vector2(0.3, 0.3)))
	# the vitrines: a low glow deep in the case, on its canyon side only
	for sx in [-1.0, 1.0]:
		var xm: float = sx * (Plan.VITRINE_X0 + Plan.VITRINE_X1) * 0.5
		srcs.append(Light.area(Vector3(xm, ey + 2.5, -Plan.VITRINE_D0 + 0.05), Vector3(0, 0, 1), Vector3((Plan.VITRINE_X1 - Plan.VITRINE_X0) * 0.5 - 1.0, 0, 0), Vector3(0, 2.0, 0), 0.3, 3.5, Vector2(0.4, 0.4)))


# ===========================================================================================
# colour

func sh(kind: String) -> Callable:
	return Callable(self, "_col").bind(kind)


func _col(p: Vector3, n: Vector3, kind: String) -> Color:
	var c: Color
	match kind:
		"pier":
			c = Plan.stone_col(Plan.pier_base(n), p, n)
		"reveal":
			c = Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.45)
		"back":
			c = Plan.DEEP.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.3)
		"panel":
			c = Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.22)
		"edge":
			c = Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)
		"frame":
			c = Plan.stone_col(Plan.FRAME, p, n)
		"niche":
			# (gate fix) the slits' reveal: a dark stone, not DEEP, so the slit's light can show on it
			c = Plan.DEEP.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.42)
		"deep":
			c = Plan.DEEP.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.12)
		"glass":
			c = GLASS_DARK
		"lead":
			c = Plan.DEEP
		"bronze":
			# dark bronze (doors, canopy, rods, lamp posts): near-black, warm only where light falls
			c = Plan.DEEP if absf(n.y) > 0.5 else Light.stone(Plan.BRONZE, n, p.y, Plan.stone_lift(), 1.0)
		"bronze_field":
			# (pass 5) the grille's field: a darker bronze, so the bars stand proud of it
			c = Plan.DEEP if absf(n.y) > 0.5 else Light.stone(Plan.BRONZE, n, p.y, Plan.stone_lift(), 1.0).lerp(Plan.DEEP, 0.5)
		"floor":
			# the paving of the threshold and the landing: DEEP, lit by the door, canopy and lamps
			c = Plan.DEEP.lerp(Plan.WALL, 0.4)
		"joint":
			# (gate fix round 1) the paving joints: a lighter slate line on the landing
			c = Plan.DEEP.lerp(Plan.PIER, 0.78)    ## (fix round 2: 0.65 -> 0.78)
		"rib":
			# the lead roofs' hips and standing seams: their sloped sides a lead-grey step above DEEP
			c = Plan.DEEP if n.y > 0.9 else Plan.DEEP.lerp(Plan.stone_col(Plan.PIER, p, Vector3(n.x, 0, n.z).normalized()), 0.55)
		_:
			c = Plan.stone_col(Plan.wall_base(n), p, n)
	if _near.is_empty():
		return c
	if kind == "bronze":
		return Light.lit(c, p, n, _near, 0.4)     ## dark metal: a warm sheen, not a lit wall
	if kind == "bronze_field":
		return Light.lit(c, p, n, _near, 0.15)     ## the grille field: darker still
	return Light.lit(c, p, n, _near)


# ===========================================================================================
# geometry helpers

static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, -p.y)


static func _ring(o: PackedVector2Array, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in o:
		out.append(_v3(p, y))
	return out


## The frame of a plan edge a -> b (CCW outline): [origin (y 0), unit along, unit outward, length].
static func frame(a: Vector2, bq: Vector2) -> Array:
	var A := _v3(a, 0.0)
	var B := _v3(bq, 0.0)
	var T := (B - A).normalized()
	return [A, T, T.cross(Vector3.UP), (B - A).length()]


## A point in a face frame: t along, o out, y up.
static func fp(fr: Array, t: float, o: float, y: float) -> Vector3:
	return (fr[0] as Vector3) + (fr[1] as Vector3) * t + (fr[2] as Vector3) * o + UP * y


## A rectangle p0 + U u + V v (u0..u1, v0..v1) with outward normal n. Vertical rectangles (V = UP,
## p0 at y 0) are cut at the gradient stops; any rectangle a light source can reach is cut into
## cells so the painted falloff shows (and only those: the build time stays low).
func rect(p0: Vector3, U: Vector3, V: Vector3, u0: float, u1: float, v0: float, v1: float, n: Vector3, shd) -> void:
	if u1 - u0 < 0.01 or v1 - v0 < 0.01:
		return
	# (pass 5, build time) a vertex shared by neighbouring cells is shaded once (b.quad shades six
	# corners per quad): a per-face cache of the colour at each grid point (same values exactly)
	if shd is Callable:
		shd = Callable(self, "_memo").bind(shd, {})
	var near_all := _reaching(srcs, p0, U, V, u0, u1, v0, v1)
	var us: Array = [u0, u1]
	var vs: Array = [v0, v1]
	if not near_all.is_empty():
		var cell := 5.0
		for s: Dictionary in near_all:
			cell = minf(cell, clampf(float(s["r"]) * 0.6, 1.8, 5.0))
		var nu := maxi(1, int(ceil((u1 - u0) / cell)))
		var nv := maxi(1, int(ceil((v1 - v0) / cell)))
		while nu * nv > MAX_CELLS:
			nu = maxi(1, int(ceil(nu * 0.75)))
			nv = maxi(1, int(ceil(nv * 0.75)))
		us = []
		for i in nu + 1:
			us.append(lerpf(u0, u1, float(i) / nu))
		vs = []
		for i in nv + 1:
			vs.append(lerpf(v0, v1, float(i) / nv))
	var vcut := {}
	if V.y > 0.99:
		for c in cuts:
			if c > v0 + 0.05 and c < v1 - 0.05:
				vs.append(c)
				vcut[c] = true
		vs.sort()
	if near_all.is_empty():
		_near = []
		for j in vs.size() - 1:
			if vs[j + 1] - vs[j] < 0.01:
				continue
			b.quad(p0 + U * u0 + V * float(vs[j]), p0 + U * u1 + V * float(vs[j]), p0 + U * u1 + V * float(vs[j + 1]), p0 + U * u0 + V * float(vs[j + 1]), shd, n)
		return
	# (pass 5, build time) the face is cut in blocks of about PIECE m (breaking at the gradient
	# stops); a block no source reaches is one quad, a block a source reaches keeps the fine cells
	# and is shaded only with the sources that reach IT (police/regions/foot.gd, commit bf8f1b7).
	var ub := _blocks(us, {})
	var vb := _blocks(vs, vcut)
	for bj in vb.size() - 1:
		var j0: int = vb[bj]
		var j1: int = vb[bj + 1]
		var run := -1          ## the u index where a run of unlit blocks in this band started
		for bi in ub.size():
			var lit_blk := false
			var i0: int = 0
			var i1: int = 0
			if bi < ub.size() - 1:
				i0 = ub[bi]
				i1 = ub[bi + 1]
				_near = _reaching(near_all, p0, U, V, float(us[i0]), float(us[i1]), float(vs[j0]), float(vs[j1]), true)
				lit_blk = not _near.is_empty()
				if not lit_blk:
					if run < 0:
						run = i0
					continue
			# a run of unlit blocks ends here: one quad for all of it (no source: exact)
			if run >= 0:
				var ue: float = us[i0] if bi < ub.size() - 1 else us[us.size() - 1]
				if float(vs[j1]) - float(vs[j0]) >= 0.01:
					var keep := _near
					_near = []
					b.quad(p0 + U * float(us[run]) + V * float(vs[j0]), p0 + U * ue + V * float(vs[j0]),
						p0 + U * ue + V * float(vs[j1]), p0 + U * float(us[run]) + V * float(vs[j1]), shd, n)
					_near = keep
				run = -1
			if not lit_blk:
				continue
			# only the faint tail of every source reaches this block (beyond CUT_A reaches, where
			# the falloff is a slow smooth ramp to 0): one quad shaded at its corners is enough
			if not _fine(_near, p0, U, V, float(us[i0]), float(us[i1]), float(vs[j0]), float(vs[j1])):
				b.quad(p0 + U * float(us[i0]) + V * float(vs[j0]), p0 + U * float(us[i1]) + V * float(vs[j0]),
					p0 + U * float(us[i1]) + V * float(vs[j1]), p0 + U * float(us[i0]) + V * float(vs[j1]), shd, n)
				continue
			for i in range(i0, i1):
				for j in range(j0, j1):
					if vs[j + 1] - vs[j] < 0.01:
						continue
					var a := p0 + U * float(us[i]) + V * float(vs[j])
					var bq := p0 + U * float(us[i + 1]) + V * float(vs[j])
					var c2 := p0 + U * float(us[i + 1]) + V * float(vs[j + 1])
					var d := p0 + U * float(us[i]) + V * float(vs[j + 1])
					b.quad(a, bq, c2, d, shd, n)
	_near = []


func _memo(p: Vector3, n: Vector3, shd: Callable, cache: Dictionary) -> Color:
	var c = cache.get(p)
	if c == null:
		c = shd.call(p, n)
		cache[p] = c
	return c


const PIECE := 8.0           ## (pass 5) block size of rect(): only blocks a source reaches are cut fine


## True if a source of `from` may come nearer than CUT_A reaches to the patch (the bound of
## _reaching's tight test): there the falloff changes fast and needs the fine cells.
static func _fine(from: Array, p0: Vector3, U: Vector3, V: Vector3, u0: float, u1: float, v0: float, v1: float) -> bool:
	var pc := p0 + U * ((u0 + u1) * 0.5) + V * ((v0 + v1) * 0.5)
	var rad := Vector2(u1 - u0, v1 - v0).length() * 0.5
	for s: Dictionary in from:
		var sc: Vector3 = s["c"]
		var hu: Vector3 = s["u"]
		var hv: Vector3 = s["v"]
		var lu := hu.length()
		var lv := hv.length()
		var dd := pc - sc
		var q := sc
		if lu > 1e-6:
			q += hu / lu * clampf(dd.dot(hu / lu), -lu, lu)
		if lv > 1e-6:
			q += hv / lv * clampf(dd.dot(hv / lv), -lv, lv)
		if (pc - q).length() - rad < Light.CUT_A * float(s["r"]):
			return true
	return false


## Indices into the sorted grid line list ls where a block ends: about every PIECE m, and at every
## line in `hard` (the gradient stops).
static func _blocks(ls: Array, hard: Dictionary) -> Array:
	var out: Array = [0]
	var start: float = ls[0]
	for k in range(1, ls.size()):
		var v: float = ls[k]
		if k == ls.size() - 1 or hard.has(v) or v - start >= PIECE - 0.01:
			out.append(k)
			start = v
	return out


## The sources of `from` whose light can reach the rectangle p0 + U u + V v (u0..u1, v0..v1):
## conservative (a source left out paints nothing there).
## tight: also test the distance from the source's rectangle to the patch's centre minus its radius
## (exact as a bound, as police/regions/foot.gd _reach; used per block, so the cell grid of a face
## stays what it was and the pixels do not change).
static func _reaching(from: Array, p0: Vector3, U: Vector3, V: Vector3, u0: float, u1: float, v0: float, v1: float, tight := false) -> Array:
	var out: Array = []
	var pc := p0 + U * ((u0 + u1) * 0.5) + V * ((v0 + v1) * 0.5)
	var rad := Vector2(u1 - u0, v1 - v0).length() * 0.5
	for s: Dictionary in from:
		var sc: Vector3 = s["c"]
		if tight:
			var hu: Vector3 = s["u"]
			var hv: Vector3 = s["v"]
			var lu := hu.length()
			var lv := hv.length()
			var dd := pc - sc
			var q := sc
			if lu > 1e-6:
				q += hu / lu * clampf(dd.dot(hu / lu), -lu, lu)
			if lv > 1e-6:
				q += hv / lv * clampf(dd.dot(hv / lv), -lv, lv)
			if (pc - q).length() - rad > Light.CUT_B * float(s["r"]):
				continue
		var q := sc - p0
		var cp := p0 + U * clampf(q.dot(U), u0, u1) + V * clampf(q.dot(V), v0, v1)
		var ext: float = Vector2((s["u"] as Vector3).length(), (s["v"] as Vector3).length()).length()
		if (cp - sc).length() - ext > Light.CUT_B * float(s["r"]):
			continue
		var sn: Vector3 = s["n"]
		for p in [p0 + U * u0 + V * v0, p0 + U * u1 + V * v0, p0 + U * u1 + V * v1, p0 + U * u0 + V * v1]:
			if (p - sc).dot(sn) > 0.0:
				out.append(s)
				break
	return out


## A closed box in a face frame: t0..t1 along, o0..o1 out, y0..y1.
func fbox(fr: Array, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, shd, top := true, bottom := true) -> void:
	var A: Vector3 = fr[0]
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	rect(A + N * o1, T, UP, t0, t1, y0, y1, N, shd)
	rect(A + N * o0, T, UP, t0, t1, y0, y1, -N, shd)
	rect(A + T * t0, N, UP, o0, o1, y0, y1, -T, shd)
	rect(A + T * t1, N, UP, o0, o1, y0, y1, T, shd)
	if top:
		rect(A + UP * y1, T, N, t0, t1, o0, o1, UP, shd)
	if bottom:
		rect(A + UP * y0, T, N, t0, t1, o0, o1, -UP, shd)


## A square bar of width w from p to q (slanted rods, posts): six faces.
func beam(p: Vector3, q: Vector3, w: float, shd) -> void:
	var f := (q - p).normalized()
	var sd := f.cross(UP)
	if sd.length() < 0.01:
		sd = Vector3(1, 0, 0)
	sd = sd.normalized() * w * 0.5
	var up := sd.cross(f).normalized() * w * 0.5
	var c: Array = [p - sd - up, p + sd - up, p + sd + up, p - sd + up]
	var e: Array = [q - sd - up, q + sd - up, q + sd + up, q - sd + up]
	for i in 4:
		var j := (i + 1) % 4
		var mid: Vector3 = (c[i] + c[j]) * 0.5 - p
		var n: Vector3 = (mid - f * mid.dot(f)).normalized()
		b.quad(c[i], c[j], e[j], e[i], shd, n)
	b.quad(c[3], c[2], c[1], c[0], shd, -f)
	b.quad(e[0], e[1], e[2], e[3], shd, f)


## A closed axis box x0..x1, y0..y1, d0..d1.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shd, top := true, bottom := true) -> void:
	fbox([Vector3(x0, 0, -d0), Vector3(1, 0, 0), Vector3(0, 0, 1), x1 - x0], 0.0, x1 - x0, -(d1 - d0), 0.0, y0, y1, shd, top, bottom)


## A hole dict given by its centre offset tc from the edge's middle and width w -> t0 / t1.
static func _hole_at(fr: Array, h: Dictionary) -> Dictionary:
	var out := h.duplicate()
	var tc: float = float(fr[3]) * 0.5 + float(h["tc"])
	out["t0"] = tc - float(h["w"]) * 0.5
	out["t1"] = tc + float(h["w"]) * 0.5
	var subs: Array = []
	for s in h.get("sub", []):
		subs.append(_hole_at(fr, s))
	out["sub"] = subs
	return out


## A hole that runs across a seam, cut to the part's y0..y1: the pocket's floor / head are left
## open where the hole goes on in the next part (that part builds them). Recurses into sub holes.
static func clip_hole(h: Dictionary, y0: float, y1: float) -> Dictionary:
	var out := h.duplicate()
	if float(h["y0"]) < y0:
		out["y0"] = y0
		out["open_floor"] = true
	if float(h["y1"]) > y1:
		out["y1"] = y1
		out["open_head"] = true
	var subs: Array = []
	for s in h.get("sub", []):
		if float(s["y1"]) > y0 and float(s["y0"]) < y1:
			subs.append(clip_hole(s, y0, y1))
	out["sub"] = subs
	var panes: Array = []
	for pn in h.get("panes", []):
		if float(pn[3]) > y0 and float(pn[2]) < y1:
			var q: Array = pn.duplicate()
			q[2] = maxf(float(pn[2]), y0)
			q[3] = minf(float(pn[3]), y1)
			panes.append(q)
	out["panes"] = panes
	return out


## Adds a hole to the edge of outline o whose outward normal is nd (the longest such edge).
## clip (Vector2 y0, y1; optional) cuts it to a part's range.
func _add_hole(holes: Dictionary, o: PackedVector2Array, nd: Vector2, h: Dictionary, clip := Vector2.ZERO) -> void:
	var best := -1
	var bl := 0.0
	for i in o.size():
		var e := o[(i + 1) % o.size()] - o[i]
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot(nd) > 0.99 and e.length() > bl:
			best = i
			bl = e.length()
	if best < 0:
		push_warning("[auction] no edge with normal %s" % nd)
		return
	var fr := frame(o[best], o[(best + 1) % o.size()])
	if not holes.has(best):
		holes[best] = []
	var hh := _hole_at(fr, h)
	if clip != Vector2.ZERO:
		if float(hh["y1"]) <= clip.x or float(hh["y0"]) >= clip.y:
			return
		hh = clip_hole(hh, clip.x, clip.y)
	holes[best].append(hh)


## A closed vertical prism over a CCW outline (concave allowed), y0..y1, with recessed holes per
## edge index, caps, and lighter strips on the convex corners.
func prism(o: PackedVector2Array, y0: float, y1: float, shd, holes: Dictionary, top := true, bottom := true, edges := true) -> void:
	for i in o.size():
		var fr := frame(o[i], o[(i + 1) % o.size()])
		wall(fr, 0.0, fr[3], y0, y1, 0.0, holes.get(i, []), shd)
	if top:
		b.poly(_ring(o, y1), shd, Vector3.UP)
	if bottom:
		b.poly(_ring(o, y0), shd, Vector3.DOWN)
	if edges:
		_edge_strips(o, y0, y1)


func _edge_strips(o: PackedVector2Array, y0: float, y1: float) -> void:
	var m := o.size()
	for i in m:
		var a := o[(i + m - 1) % m]
		var v := o[i]
		var c := o[(i + 1) % m]
		var e0 := v - a
		var e1 := c - v
		if e0.cross(e1) <= 0.0:
			continue
		if e0.length() > EDGE_W * 2.5:
			var f0 := frame(a, v)
			fbox(f0, f0[3] - EDGE_W, f0[3], -0.05, EDGE_O, y0, y1, sh("edge"), true, true)
		if e1.length() > EDGE_W * 2.5:
			var f1 := frame(v, c)
			fbox(f1, 0.0, EDGE_W, -0.05, EDGE_O, y0, y1, sh("edge"), true, true)


## A face (frame fr, t ta..tb, y y0..y1) at offset o along its normal, with recessed holes.
func wall(fr: Array, ta: float, tb: float, y0: float, y1: float, o: float, holes: Array, shd) -> void:
	var A: Vector3 = fr[0] + fr[2] * o
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	var ts: Array = [ta, tb]
	var ys: Array = [y0, y1]
	for h in holes:
		ts.append(clampf(h["t0"], ta, tb))
		ts.append(clampf(h["t1"], ta, tb))
		ys.append(clampf(h["y0"], y0, y1))
		ys.append(clampf(h["y1"], y0, y1))
	ts.sort()
	ys.sort()
	for i in ts.size() - 1:
		if ts[i + 1] - ts[i] < 0.01:
			continue
		for j in ys.size() - 1:
			if ys[j + 1] - ys[j] < 0.01:
				continue
			var tc: float = (ts[i] + ts[i + 1]) * 0.5
			var yc: float = (ys[j] + ys[j + 1]) * 0.5
			var inside := false
			for h in holes:
				if tc > h["t0"] and tc < h["t1"] and yc > h["y0"] and yc < h["y1"]:
					inside = true
					break
			if not inside:
				rect(A, T, UP, ts[i], ts[i + 1], ys[j], ys[j + 1], N, shd)
	for h in holes:
		_pocket(fr, o, h)


## The recess behind a hole: two reveal sides, floor, head, and the back wall (with its own holes
## and lit panes). "open_floor" / "open_head": the hole goes on in the next part.
func _pocket(fr: Array, o: float, h: Dictionary) -> void:
	var A: Vector3 = fr[0]
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	var od: float = o - float(h["dep"])
	var t0: float = h["t0"]
	var t1: float = h["t1"]
	var y0: float = h["y0"]
	var y1: float = h["y1"]
	var rs := sh(String(h.get("side_kind", "reveal")))
	rect(A + T * t0, N, UP, od, o, y0, y1, T, rs)
	rect(A + T * t1, N, UP, od, o, y0, y1, -T, rs)
	if not h.get("open_floor", false):
		rect(A + T * t0 + UP * (y0 + float(h.get("floor_lift", 0.0))), T, N, 0.0, t1 - t0, od, o, UP, rs)
	if not h.get("open_head", false):
		rect(A + T * t0 + UP * y1, T, N, 0.0, t1 - t0, od, o, -UP, rs)
	wall(fr, t0, t1, y0, y1, od, h.get("sub", []), sh(String(h.get("back_kind", "back"))))
	var tm := (t0 + t1) * 0.5
	for pn in h.get("panes", []):
		var pc: float = tm + float(pn[0])
		var pw: float = float(pn[1]) * 0.5
		var oo := od + 0.04
		var bl: Vector3 = A + T * (pc - pw) + N * oo + UP * float(pn[2])
		var br: Vector3 = A + T * (pc + pw) + N * oo + UP * float(pn[2])
		var tr: Vector3 = A + T * (pc + pw) + N * oo + UP * float(pn[3])
		var tl: Vector3 = A + T * (pc - pw) + N * oo + UP * float(pn[3])
		var st: Dictionary = pn[4]
		if st.get("dark", false):
			# dark glass (a stone-shaded quad, no glow)
			rect(A + T * (pc - pw) + N * (oo - 0.02), T, UP, 0.0, 2.0 * pw, float(pn[2]), float(pn[3]), N, sh("glass"))
		else:
			wquad(bl, br, tr, tl, N, st)


## Lit quad (window shader) with an explicit outward normal (press/regions/top.gd).
func wquad(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	var col: Color = Color(style.get("color", Plan.LIT))
	col.a = float(style.get("fog", 0.0))
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.15)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.1)), float(style.get("mullion", 0.12)))
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, col, cu0, cu1)
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, col, cu0, cu1)


## A tall window run on a face plane (frame fr, t ta..tb, offset o, y0..y1): dark glass, and the
## stretches in lit ([[y0, y1, intensity], ...]) lit with transoms every 4.2 m and a warm falloff
## painted on the stone round them (sill strongest; as press/regions/body.gd _lit). m = how far the
## falloff reaches sideways on the stone, ml its fall below the sill.
func window_run(fr: Array, ta: float, tb: float, o: float, y0: float, y1: float, lit: Array, m := 2.2) -> void:
	var N: Vector3 = fr[2]
	rect(fp(fr, ta, o + 0.04, 0.0), fr[1], UP, 0.0, tb - ta, y0, y1, N, sh("glass"))
	for l in lit:
		var la: float = l[0]
		var lb: float = l[1]
		var bl := fp(fr, ta, o + 0.08, la)
		var br := fp(fr, tb, o + 0.08, la)
		var up := Vector3(0, lb - la, 0)
		wquad(bl, br, br + up, bl + up, N, {"color": Plan.LIT, "cols": 1, "rows": maxi(1, int(round((lb - la) / 4.2))),
			"bar": 0.05 / maxf(lb - la, 1.0) * 4.0, "intensity": float(l[2]), "bottom_boost": 0.3, "top_dim": 0.25, "mullion": 0.25})
		glow_ring(fr, ta, tb, o + 0.06, la, lb, m, 3.5, 1.5, 0.42)


## A painted falloff ring round a lit opening on a face plane (frame fr, t ta..tb, y la..lb, at
## offset o): warm (alpha a) at the opening's edge, clear m to the sides, below metres under the
## sill and above metres over the head (as press/regions/body.gd _lit).
func glow_ring(fr: Array, ta: float, tb: float, o: float, la: float, lb: float, m: float, below: float, above: float, a: float) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, a)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var inner := [fp(fr, ta, o, la), fp(fr, tb, o, la), fp(fr, tb, o, lb), fp(fr, ta, o, lb)]
	var outer := [fp(fr, ta - m, o, la - below), fp(fr, tb + m, o, la - below), fp(fr, tb + m, o, lb + above), fp(fr, ta - m, o, lb + above)]
	b.view_origin = fp(fr, (ta + tb) * 0.5, o + 1000.0, (la + lb) * 0.5)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


## A soft additive halo in two crossed vertical planes (seen from every side).
func halo(pos: Vector3, r: float, col: Color, inten: float, falloff := 2.2) -> void:
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, 0.6)
	for ax in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var n: Vector3 = Vector3(0, 0, 1) if ax.x > 0.5 else Vector3(1, 0, 0)
		var qa: Vector3 = pos - ax * r - UP * r
		var qb: Vector3 = pos + ax * r - UP * r
		var qc: Vector3 = pos + ax * r + UP * r
		var qd: Vector3 = pos - ax * r + UP * r
		for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
			b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)


# ===========================================================================================
# the side-face fields (box.gd below L4, body.gd above)


## THE CUTTERS' PANEL (local north): the recessed field, its back a calm panel stone.
static func cutters_panel() -> Dictionary:
	return {"tc": 0.0, "w": Plan.PANEL_HW * 2.0, "y0": Plan.panel_y0(), "y1": Plan.panel_y1(), "dep": Plan.PANEL_DEEP,
		"back_kind": "panel"}


## THE VAULT FACE (local west): the blind field with a deeper field nested in it.
static func vault_face() -> Dictionary:
	var inner := {"tc": 0.0, "w": Plan.VAULT_IN_HW * 2.0, "y0": Plan.panel_y0() + Plan.VAULT_IN_INSET,
		"y1": Plan.panel_y1() - Plan.VAULT_IN_INSET, "dep": Plan.VAULT_IN_DEEP, "back_kind": "deep"}
	return {"tc": 0.0, "w": Plan.PANEL_HW * 2.0, "y0": Plan.panel_y0(), "y1": Plan.panel_y1(), "dep": Plan.PANEL_DEEP,
		"back_kind": "panel", "sub": [inner]}


## The three window runs on the cutters' panel's back between y0 and y1 (each part its own share).
func cutter_runs(o: PackedVector2Array, y0: float, y1: float) -> void:
	var e := -1
	for i in o.size():
		var ed := o[(i + 1) % o.size()] - o[i]
		if Vector2(ed.y, -ed.x).normalized().dot(Vector2(0, 1)) > 0.99:
			e = i
	var fr := frame(o[e], o[(e + 1) % o.size()])
	var tm: float = fr[3] * 0.5
	var back := -Plan.PANEL_DEEP
	for ci in Plan.RUN_T.size():
		var t: float = tm + float(Plan.RUN_T[ci])
		for sp in Plan.run_spans():
			var a := maxf(float(sp[0]), y0)
			var z := minf(float(sp[1]), y1)
			if z - a < 1.0:
				continue
			var lit: Array = []
			for l in Plan.run_lit():
				if int(l[0]) == ci and float(l[1]) >= a and float(l[2]) <= z:
					lit.append([l[1], l[2], l[3]])
			window_run(fr, t - Plan.RUN_W * 0.5, t + Plan.RUN_W * 0.5, back, a, z, lit, 2.4)
