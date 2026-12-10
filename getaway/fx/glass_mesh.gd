extends RefCounted
## The broken window as ONE mesh (glass owner): the panes of getaway/window_plan.gd cut into
## shards by a radial / concentric crack pattern around the point of impact, a few large plates,
## the glazing bars (static, stubs bent about their anchors, broken pieces flying or dropping),
## dust grains, and outside the hole's warm backing. Every piece carries its own closed-form
## motion for getaway/fx/glass_shard.gdshader. Built once per side (and again only if the impact
## moves, i.e. a quick-time result changes it).
##
## imp (getaway/fx/glass.gd _compute): {p: Vector2 the crack centre, c: Vector2 the car section's
## centre, hx, hy: its half extents, v: car speed m/s, h: Vector3 the car's heading (window space),
## lag: PackedFloat32Array the story time after the impact at which the car's nose is
## LAG_STEP * i metres past the glass}
## side: "hall" (seen from +Z, no fog) or "city" (seen from -Z, a card 0.2 m out of the tower's glass)
##
## Staging in story seconds after the impact (u), second shift (art review of 2026-12-10):
##   0 .. 0.06    the car's section: shards leave as the round nose reaches them, a dense plume
##                along the car's heading, lopsided to its yaw side and low; most tiny chips
##                crumble to powder instead of flying; one large plate is thrown ahead of the car
##   0 .. 0.15    cracks run out (radial lines first, the cross-links 0.02-0.06 later)
##   0.05 ..      bars inside the car's section (x 1.3) snap: stubs bend sideways and out about
##                their anchors, the broken middles fly or drop
##   0.10 .. 0.25 the rest of the burst panes: each piece creaks (sags 2.5 cm) then drops
##   0.30 .. 0.50 the crown: pieces of the neighbouring panes near the hole creak and drop
##   0.12 .. 0.35 large plates (1-2 m) turn slowly and fall
##   then         everything falls; pieces that land on the terrace stay there flat

const Plan = preload("res://getaway/window_plan.gd")

const SEED := 7071
const CRACK_V := 34.0        ## m per story s: cracks run slow enough to be watched (a drawing)
const JUMP := 0.014          ## story s a crack waits at each bar before it jumps it
const LAG_STEP := 0.05       ## m per entry of imp.lag
const N_RAYS := 18
const R0 := 0.09
const R_GROW := 1.47
const N_RINGS := 14
const GRAINS := 80
const NEVER := 1.0e6
const BAR_K := 1.3           ## bars break inside the car's section grown by this
const CHIP_AREA := 0.006     ## m^2: shards under this are chips
const SAG := 0.025

## per side: z of the panes, of the bars, of the grains, of the hole's backing (window space)
const SIDES := {
	"hall": {"z_glass": 0.05, "z_bar": 0.075, "z_grain": 0.046, "z_back": 0.0, "view": 1.0},
	"city": {"z_glass": -0.2, "z_bar": -0.225, "z_grain": -0.196, "z_back": -0.12, "view": -1.0},
}
const HALL_BAR := Color("#17232b")       ## casino/regions/arch.gd MULLION
const TOWER_BAR := Color("#2a1f15")      ## tower/regions/portal.gd MULLION
## the tower glass (portal.gd GLASS_*), brightest at the foot's middle
const G_HOT := Color("#ffcd7c")
const G_MID := Color("#eb9a44")
const G_LOW := Color("#a8662e")
const G_TOP := Color("#6a4426")
const HOLE_HOT := Color("#f0b468")
## the hall's windows at night (casino/regions/outside.gd SKY low, arch.gd GLASS_TINT over it)
const H_SKY_LO := Color("#3c5360")
const H_SKY_HI := Color("#455e6b")
const H_TINT := Color("#141f27")
const H_WARM := Color("#534237")
const H_GLASS := Color("#24363f")     ## the hall's glass in place: its tint low ..
const H_A_LO := 0.12                  ## .. and its opacity at the foot
const H_A_HI := 0.55                  ## .. and at the apex (in H_TINT)

var rng := RandomNumberGenerator.new()
var imp: Dictionary
var side := "hall"
var S: Dictionary
var heading := Vector3(0, 0, -1)
var bias := Vector3.ZERO
var yaw_side := 1.0
var hub_broken := false

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var c0 := PackedFloat32Array()
var c1 := PackedFloat32Array()
var c2 := PackedFloat32Array()
var c3 := PackedFloat32Array()

## every glass piece: {poly (window xy), bb, t: release time, v0: first vertex, n: vertex count}
var pieces: Array = []

var stats := {}


static func build(p_imp: Dictionary, p_side: String) -> Dictionary:
	var m = load("res://getaway/fx/glass_mesh.gd").new()
	return m._build(p_imp, p_side)


func _build(p_imp: Dictionary, p_side: String) -> Dictionary:
	imp = p_imp
	side = p_side
	S = SIDES[side]
	var t0 := Time.get_ticks_usec()
	rng.seed = SEED
	heading = Vector3(imp.get("h", Vector3(0, 0, -1)))
	if heading.z > -0.3:
		heading = Vector3(0, 0, -1)
	heading = heading.normalized()
	yaw_side = 1.0 if heading.x >= -0.01 else -1.0
	# the cloud's lopsided drift: toward the yaw side and down
	bias = Vector3(yaw_side * 1.6, -1.2, 0.0)
	var panes: Array = Plan.panes()
	var cls := _classify(panes)
	var plates := _pick_plates(panes, cls)
	var cells := _cells()
	var n_sh := 0
	for pi in panes.size():
		var pn: Dictionary = panes[pi]
		if plates.has(pi):
			n_sh += _plates(pn, cls[pi], int(plates[pi]))
			continue
		for piece in Geometry2D.decompose_polygon_in_convex(pn["poly"]):
			var pbb := _bbox(piece)
			for cell in cells:
				if not pbb.intersects(cell["bb"]):
					continue
				for sh in Geometry2D.intersect_polygons(piece, cell["poly"]):
					if absf(Plan._area(sh)) < 0.0004:
						continue
					_shard(sh, pn, cls[pi])
					n_sh += 1
	_hole_edges()
	var n_bar := _bars()
	_grains()
	if side == "city":
		_backing()
	var mesh := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_CUSTOM2] = c2
	arr[Mesh.ARRAY_CUSTOM3] = c3
	var fl := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
	stats = {"shards": n_sh, "bars": n_bar, "verts": verts.size(), "ms": (Time.get_ticks_usec() - t0) / 1000.0}
	return {"mesh": mesh, "stats": stats}


# ---------------------------------------------------------------------------------------------
# the car's section and the panes' fate

## superellipse distance of a window point from the car's section (1 = on its outline)
func _norm(p: Vector2) -> float:
	var c: Vector2 = imp["c"]
	var dx := absf(p.x - c.x) / float(imp["hx"])
	var dy := absf(p.y - c.y) / float(imp["hy"])
	return pow(pow(dx, 3.0) + pow(dy, 3.0), 1.0 / 3.0)


func _section(k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c: Vector2 = imp["c"]
	for i in 48:
		var th := TAU * float(i) / 48.0
		var cx := cos(th)
		var sy := sin(th)
		out.append(c + Vector2(signf(cx) * pow(absf(cx), 2.0 / 3.0) * float(imp["hx"]), signf(sy) * pow(absf(sy), 2.0 / 3.0) * float(imp["hy"])) * k)
	return out


## per pane: {fate: "burst"|"near"|"far", hops}
func _classify(panes: Array) -> Array:
	var sec := _section(1.0)
	var sec2 := _section(2.0)
	var out: Array = []
	var bars: Array = Plan.bars()
	var p: Vector2 = imp["p"]
	for pn in panes:
		var fate := "far"
		if not Geometry2D.intersect_polygons(pn["poly"], sec).is_empty() and _norm(pn["centroid"]) < 2.8:
			fate = "burst"
		elif not Geometry2D.intersect_polygons(pn["poly"], sec2).is_empty():
			fate = "near"
		var hops := 0
		var g: Vector2 = pn["centroid"]
		for b in bars:
			if String(b["kind"]) == "frame":
				continue
			if Geometry2D.segment_intersects_segment(p, g, b["a"], b["b"]) != null:
				hops += 1
		out.append({"fate": fate, "hops": hops})
		if String(pn["kind"]) == "hub" and fate == "burst":
			hub_broken = true
	return out


## the panes that break as large plates (1-2 m): pane index -> role (0: thrown ahead of the car,
## 1: turning slowly near the rim of the hole). Wedges and crowns next to the section.
func _pick_plates(panes: Array, cls: Array) -> Dictionary:
	var cand: Array = []
	for pi in panes.size():
		var pn: Dictionary = panes[pi]
		var k := String(pn["kind"])
		if k != "wedge" and k != "crown" and k != "fanlight" and k != "side_in":
			continue
		if String(cls[pi]["fate"]) == "far":
			continue
		if Geometry2D.is_point_in_polygon(imp["p"], pn["poly"]):
			continue
		var n := _norm(pn["centroid"])
		if n < 1.05 or n > 2.6 or float(pn["area"]) < 1.2:
			continue
		cand.append([n, pi])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var out := {}
	# the nearest on the yaw side is thrown ahead of the car; then up to two slow turners
	if not cand.is_empty():
		out[cand[0][1]] = 0
	for c in cand:
		if out.size() >= 3:
			break
		if not out.has(c[1]):
			out[c[1]] = 1
	return out


## story time (after the impact) at which the car's nose is `lag` m past the glass
func _lag_time(lag: float) -> float:
	var tab: PackedFloat32Array = imp["lag"]
	var x := lag / LAG_STEP
	var i := int(floor(x))
	if i >= tab.size() - 1:
		return tab[tab.size() - 1] + (lag - LAG_STEP * (tab.size() - 1)) / maxf(float(imp["v"]), 1.0)
	return lerpf(tab[i], tab[i + 1], x - float(i))


## story time the car's surface reaches a window point inside its section (the nose is round:
## the middle first, the edge of the section about 1.6 m later)
func _hit_time(p: Vector2) -> float:
	var n := minf(_norm(p), 1.0)
	return _lag_time(1.6 * n * n)


func _crack_t(p: Vector2, hops: int) -> float:
	var d := p.distance_to(imp["p"])
	var th := (p - Vector2(imp["p"])).angle()
	# how far the cracks reach in this direction (smooth in the angle, fixed seed)
	var reach := 5.2 + 1.6 * sin(th * 3.0 + 1.3) + 0.9 * sin(th * 7.0 + 0.4)
	if d > reach:
		return NEVER
	return d / CRACK_V + float(hops) * JUMP


## a fixed hash of a window point (both sides of a shared edge get the same value)
static func _hash(p: Vector2) -> float:
	var x := sin(snappedf(p.x, 0.001) * 12.9898 + snappedf(p.y, 0.001) * 78.233) * 43758.5453
	return x - floor(x)


# ---------------------------------------------------------------------------------------------
# the crack pattern: rays and jittered rings around the impact

func _cells() -> Array:
	var p: Vector2 = imp["p"]
	var th: Array = []
	for k in N_RAYS:
		th.append(TAU * (float(k) + rng.randf_range(-0.32, 0.32)) / float(N_RAYS))
	var rings: Array = []   # rings[j][k] = point
	for j in N_RINGS:
		var r := R0 * pow(R_GROW, float(j))
		var row: Array = []
		for k in N_RAYS:
			var rr := r * (1.0 + rng.randf_range(-0.2, 0.2))
			row.append(p + Vector2(cos(th[k]), sin(th[k])) * rr)
		rings.append(row)
	var out: Array = []
	# the powder core
	for k in N_RAYS:
		var poly := PackedVector2Array([p, rings[0][k], rings[0][(k + 1) % N_RAYS]])
		out.append({"poly": poly, "bb": _bbox(poly), "band": 0})
	for j in N_RINGS - 1:
		var r := R0 * pow(R_GROW, float(j))
		var step := 1 if r < 1.6 else (2 if r < 3.6 else 3)
		var k := 0
		while k < N_RAYS:
			var k1 := k + step
			var poly := PackedVector2Array()
			for kk in range(k, k1 + 1):
				poly.append(rings[j][kk % N_RAYS])
			for kk in range(k1, k - 1, -1):
				poly.append(rings[j + 1][kk % N_RAYS])
			for cv in Geometry2D.decompose_polygon_in_convex(poly):
				out.append({"poly": cv, "bb": _bbox(cv), "band": j + 1})
			k = k1
	return out


# ---------------------------------------------------------------------------------------------
# glass pieces

func _shard(poly: PackedVector2Array, pn: Dictionary, cl: Dictionary) -> void:
	var g := Plan._centroid(poly)
	var area := absf(Plan._area(poly))
	var n := _norm(g)
	var fate := String(cl["fate"])
	var hops := int(cl["hops"])
	var t_rel := NEVER
	var v := Vector3.ZERO
	var spin := 0.0
	var creak := 0.0
	var vanish := 0.0
	var V := float(imp["v"])
	var radial := (g - Vector2(imp["p"]))
	radial = radial.normalized() if radial.length() > 1e-4 else Vector2.UP
	# the plume hugs the car's section: wider across, flatter over the roof
	var rad3 := Vector3(radial.x, radial.y * 0.65, 0.0)
	var size_k := clampf(0.25 / sqrt(maxf(area, 1e-4)), 0.35, 2.2)
	var r1 := rng.randf()
	var r2 := rng.randf()
	var r3 := rng.randf()
	if fate == "burst":
		if n <= 1.05:
			# hit by the nose: with the car, a dense plume along its heading
			t_rel = _hit_time(g)
			v = heading * V * (1.02 + 0.3 * r1) + rad3 * (1.5 + 4.5 * r2) * (0.6 + 0.5 * n) + bias * (0.5 + r3)
			spin = lerpf(2.0, 9.0, r3) * size_k
			if area < CHIP_AREA and r1 < 0.67:
				vanish = 1.0     # two thirds of the chips crumble to powder (the dust veil)
		else:
			# the rest of the pane: creaks, then drops, later the further out
			var k := clampf((n - 1.0) / 1.6, 0.0, 1.0)
			t_rel = 0.1 + 0.15 * k + 0.035 * r1
			creak = 0.03 + 0.03 * r2
			var r4 := rng.randf()
			if r4 < 0.5:
				# a dropper: lets go and falls nearly straight, lands on the terrace by the glass
				v = heading * lerpf(0.3, 2.2, r2) + Vector3(radial.x * 0.3, -lerpf(0.0, 1.5, r3), 0.0)
			else:
				# carried out with the car's wake, very unevenly (no hovering ring)
				v = heading * V * lerpf(0.03, 0.45, r2 * r2) / n + rad3 * lerpf(0.2, 2.0, r3) + bias * lerpf(0.2, 1.2, r4) + Vector3(0, -lerpf(0.0, 2.5, r1), 0)
			spin = lerpf(0.5, 3.0, r1) * size_k
			if area < CHIP_AREA and r3 < 0.5:
				vanish = 1.0
	elif fate == "near":
		if n < 2.1 and r1 < (2.1 - n) / 0.9:
			var tc := _crack_t(g, hops)
			if tc < NEVER:
				# the crown: late pieces at the rim of the hole
				t_rel = 0.3 + 0.2 * clampf((n - 1.0) / 0.9, 0.0, 1.0) + 0.06 * r2
				creak = 0.04 + 0.04 * r3
				v = heading * lerpf(0.4, 2.5, r3) + Vector3(radial.x, radial.y * 0.3, 0.0) * lerpf(0.1, 0.7, r1)
				spin = lerpf(0.4, 2.5, r2) * size_k
	var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.4)).normalized()
	_emit_poly(poly, g, pn, hops, t_rel, v, spin, axis, rng.randf(), creak, vanish)


## a pane broken into two large plates by one crack through its middle
func _plates(pn: Dictionary, cl: Dictionary, role: int) -> int:
	var poly: PackedVector2Array = pn["poly"]
	var gc: Vector2 = pn["centroid"]
	var dir := (gc - Plan.SUN_C).normalized()
	if dir.length() < 0.5:
		dir = Vector2.UP
	# cut across the pane's long direction, a little skewed
	var cut := dir.rotated(rng.randf_range(-0.35, 0.35))
	var tg := Vector2(-cut.y, cut.x)
	var o := gc + cut * rng.randf_range(-0.2, 0.2)
	var half := PackedVector2Array([o + tg * 30.0, o + tg * 30.0 + cut * 30.0, o - tg * 30.0 + cut * 30.0, o - tg * 30.0])
	var parts: Array = []
	for a in Geometry2D.intersect_polygons(poly, half):
		parts.append(a)
	for b in Geometry2D.clip_polygons(poly, half):
		parts.append(b)
	var hops := int(cl["hops"])
	var V := float(imp["v"])
	var n_out := 0
	var first := true
	# the part nearest the car first
	parts.sort_custom(func(a, b): return _norm(Plan._centroid(a)) < _norm(Plan._centroid(b)))
	for part in parts:
		if absf(Plan._area(part)) < 0.01:
			continue
		var g := Plan._centroid(part)
		var t_rel: float
		var v: Vector3
		var spin: float
		var creak := 0.0
		var axis := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.2)).normalized()
		if role == 0 and first:
			# thrown ahead of the car, crossing in front of its nose
			t_rel = clampf(_hit_time(g), 0.0, 0.06) + 0.012
			var across := -signf(g.x - Vector2(imp["c"]).x)
			v = heading * V * 1.14 + Vector3(across * 4.5, 1.2, 0.0)
			spin = rng.randf_range(1.2, 2.0)
		else:
			# turning slowly near the rim, then falling
			t_rel = 0.12 + 0.2 * rng.randf() + (0.0 if role == 0 else 0.04)
			creak = 0.05
			var rad := (g - Vector2(imp["c"])).normalized()
			v = heading * rng.randf_range(1.5, 4.5) + Vector3(rad.x, rad.y * 0.3, 0.0) * rng.randf_range(0.3, 1.0)
			spin = rng.randf_range(0.6, 1.4)
		first = false
		_emit_poly(part, g, pn, hops, t_rel, v, spin, axis, rng.randf(), creak, 0.0)
		n_out += 1
	return n_out


func _emit_poly(poly: PackedVector2Array, g: Vector2, pn: Dictionary, hops: int, t_rel: float, v: Vector3, spin: float, axis: Vector3, tone: float, creak: float, vanish: float) -> void:
	var z := float(S["z_glass"])
	var piv := Vector3(g.x, g.y, z)
	var pb: PackedVector2Array = pn["poly"]
	var m := poly.size()
	var tc_g := _crack_t(g, hops)
	var p0: Vector2 = imp["p"]
	pieces.append({"poly": poly, "bb": _bbox(poly), "t": t_rel, "v0": verts.size(), "n": m * 3})
	for i in m:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % m]
		var e := b - a
		var en := Vector2(e.y, -e.x).normalized()
		if en.dot((a + b) * 0.5 - g) < 0.0:
			en = -en
		var mid := (a + b) * 0.5
		var flag := 0.0 if _on_boundary(mid, pb) else 1.0
		var ta := _crack_t(a, hops)
		var tb := _crack_t(b, hops)
		# the web: the radial lines run first, the cross-links between them follow
		var rd := (mid - p0)
		if flag > 0.5 and rd.length() > 0.05 and e.length() > 1e-4:
			if absf(e.normalized().dot(rd.normalized())) < 0.55:
				var dl := 0.02 + 0.04 * _hash(mid)
				ta += dl
				tb += dl
		var pts := [g, a, b]
		var rads := [0.0, 1.0, 1.0]
		var tcs := [minf(minf(ta, tb), tc_g), ta, tb]
		for q in 3:
			var pq: Vector2 = pts[q]
			verts.append(Vector3(pq.x - g.x, pq.y - g.y, 0.0))
			norms.append(Vector3(en.x, en.y, 0.0))
			cols.append(_inplace(pq))
			uv.append(Vector2(rads[q], flag))
			uv2.append(Vector2(0.0, tcs[q]))
			_c(c0, piv, t_rel)
			_c(c1, v, spin)
			_c(c2, axis, tone)
			_c(c3, Vector3(NEVER, creak, vanish), minf(tc_g + 0.03, NEVER))


## the hole's edge: every edge of a piece gets the time the piece across it leaves (a dark line
## is drawn there while this piece is still in place)
func _hole_edges() -> void:
	var cell := 0.4
	var grid := {}
	for i in pieces.size():
		var bb: Rect2 = pieces[i]["bb"]
		for gx in range(int(floor(bb.position.x / cell)), int(floor(bb.end.x / cell)) + 1):
			for gy in range(int(floor(bb.position.y / cell)), int(floor(bb.end.y / cell)) + 1):
				var k := Vector2i(gx, gy)
				if not grid.has(k):
					grid[k] = []
				grid[k].append(i)
	for i in pieces.size():
		var pc: Dictionary = pieces[i]
		var poly: PackedVector2Array = pc["poly"]
		var m := poly.size()
		var g := Plan._centroid(poly)
		for e in m:
			var a: Vector2 = poly[e]
			var b: Vector2 = poly[(e + 1) % m]
			var mid := (a + b) * 0.5
			var probe := mid + (mid - g).normalized() * 0.02
			var k := Vector2i(int(floor(probe.x / cell)), int(floor(probe.y / cell)))
			var t_nb := NEVER
			if grid.has(k):
				for j in grid[k]:
					if j == i:
						continue
					var o: Dictionary = pieces[j]
					if (o["bb"] as Rect2).has_point(probe) and Geometry2D.is_point_in_polygon(probe, o["poly"]):
						t_nb = float(o["t"])
						break
			if t_nb >= NEVER:
				continue
			var base: int = int(pc["v0"]) + e * 3
			for q in 3:
				c3[(base + q) * 4] = t_nb


func _on_boundary(p: Vector2, poly: PackedVector2Array) -> bool:
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 0.004:
			return true
	return false


# ---------------------------------------------------------------------------------------------
# bars

## static outside the car's section (grown by BAR_K); inside it they snap: a short ragged stub
## stays at each anchor and bends out and sideways, the broken middle flies with the car or drops.
## If the hub's pane bursts, the hub ring goes too and the rays lose their hub anchor.
func _bars() -> int:
	var n := 0
	var n_drop := 0
	var col := HALL_BAR if side == "hall" else TOWER_BAR
	for bar in Plan.bars():
		var a: Vector2 = bar["a"]
		var b: Vector2 = bar["b"]
		var w: float = bar["w"]
		var kind := String(bar["kind"])
		var L := a.distance_to(b)
		if L < 0.001:
			continue
		if kind == "frame":
			_bar_piece(a, b, w, col, 2, a, 0.0, Vector3.ZERO, 0.0, Vector3.UP)
			n += 1
			continue
		if kind == "hub_arc" and hub_broken:
			var g := (a + b) * 0.5
			var vel := _bar_fly_v(g, n_drop < 2)
			if n_drop < 2:
				n_drop += 1
			_bar_piece(a, b, w, col, 0, g, 0.05 + _hit_time(g) + 0.02 * rng.randf(), vel, rng.randf_range(2.0, 6.0), _rand_axis())
			n += 1
			continue
		# the part inside the grown section: [s0, s1] along the bar
		var steps := maxi(int(L / 0.02), 2)
		var s0 := -1.0
		var s1 := -1.0
		for i in steps + 1:
			var s := L * float(i) / float(steps)
			if _norm(a.lerp(b, s / L)) <= BAR_K:
				if s0 < 0.0:
					s0 = s
				s1 = s
		if s0 < 0.0:
			_bar_piece(a, b, w, col, 2, a, 0.0, Vector3.ZERO, 0.0, Vector3.UP)
			n += 1
			continue
		var d := (b - a) / L
		var pa := a + d * s0
		var pb := a + d * s1
		if s0 > 0.001:
			_bar_piece(a, pa, w, col, 2, a, 0.0, Vector3.ZERO, 0.0, Vector3.UP)
		if s1 < L - 0.001:
			_bar_piece(pb, b, w, col, 2, b, 0.0, Vector3.ZERO, 0.0, Vector3.UP)
		var anchored_a := s0 > 0.001 or (kind == "ray" and not hub_broken)
		var anchored_b := s1 < L - 0.001
		var span := pa.distance_to(pb)
		var qa := pa
		var qb := pb
		# ragged stubs at the anchors, bending out and sideways
		if anchored_a:
			var sl := minf(rng.randf_range(0.18, 0.45), span * 0.4)
			qa = pa + d * sl
			_hinge(pa, qa, w, col)
			n += 1
		if anchored_b:
			var sl := minf(rng.randf_range(0.18, 0.45), span * 0.4)
			qb = pb - d * sl
			_hinge(pb, qb, w, col)
			n += 1
		var rest := qa.distance_to(qb)
		if rest < 0.3:
			continue   # a short loose piece shatters with the glass (no confetti)
		# the broken middle: one or two pieces; a few drop instead of flying with the car
		var cuts := [qa, qb]
		if rest > 1.1:
			cuts = [qa, qa.lerp(qb, rng.randf_range(0.4, 0.6)), qb]
		for i in cuts.size() - 1:
			var s_a: Vector2 = cuts[i]
			var s_b: Vector2 = cuts[i + 1]
			var g := (s_a + s_b) * 0.5
			var drop := n_drop < 5 and (_norm(g) > 0.75 or rng.randf() < 0.3)
			if drop:
				n_drop += 1
			var vel := _bar_fly_v(g, drop)
			var t := 0.05 + _hit_time(g) + 0.03 * rng.randf() + (0.06 if drop else 0.0)
			_bar_piece(s_a, s_b, w, col, 0, g, t, vel, rng.randf_range(1.5, 5.0) if drop else rng.randf_range(3.0, 8.0), _rand_axis())
			n += 1
	return n


func _bar_fly_v(g: Vector2, drop: bool) -> Vector3:
	var V := float(imp["v"])
	var rad := (g - Vector2(imp["c"]))
	rad = rad.normalized() if rad.length() > 1e-3 else Vector2.UP
	if drop:
		return heading * rng.randf_range(1.0, 3.5) + Vector3(rad.x, 0.0, 0.0) * rng.randf_range(0.3, 1.2)
	return heading * V * rng.randf_range(0.8, 1.05) + Vector3(rad.x, rad.y * 0.6, 0.0) * rng.randf_range(1.0, 3.0) + bias * 0.5


func _rand_axis() -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6)).normalized()


## a stub from the anchor `an` to the free end `fr`: bends out (to -Z) AND sideways in the
## window plane about the anchor, so it leaves its own line even seen straight on
func _hinge(an: Vector2, fr: Vector2, w: float, col: Color) -> void:
	var e := (fr - an)
	if e.length() < 0.01:
		return
	var e3 := Vector3(e.x, e.y, 0.0).normalized()
	var out_axis := e3.cross(Vector3(0, 0, -1)).normalized()
	var tilt := deg_to_rad(rng.randf_range(30.0, 60.0))
	var sgn := 1.0 if rng.randf() < 0.5 else -1.0
	var axis := (out_axis * cos(tilt) + Vector3(0, 0, sgn) * sin(tilt)).normalized()
	var t := 0.05 + 0.5 * _hit_time(fr) + 0.03 * rng.randf()
	var ang := deg_to_rad(rng.randf_range(40.0, 80.0))
	_bar_piece(an, fr, w, col, 1, an, t, Vector3(ang, rng.randf_range(0.03, 0.07), 0.0), 0.0, axis)


func _bar_piece(a: Vector2, b: Vector2, w: float, col: Color, mode: int, piv2: Vector2, t_rel: float, v: Vector3, spin: float, axis: Vector3) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var nrm := Vector2(-d.y, d.x).normalized() * w * 0.5
	var ext := d.normalized() * w * 0.5
	var q := [a - ext + nrm, b + ext + nrm, b + ext - nrm, a - ext - nrm]
	var z := float(S["z_bar"])
	var piv := Vector3(piv2.x, piv2.y, z)
	var tr := t_rel if mode != 2 else NEVER
	for idx in [0, 1, 2, 0, 2, 3]:
		var p: Vector2 = q[idx]
		verts.append(Vector3(p.x - piv2.x, p.y - piv2.y, 0.0))
		norms.append(Vector3(0, 0, 1))
		cols.append(Color(col, 1.0))
		uv.append(Vector2(0.0, 0.0))
		uv2.append(Vector2(float(mode), NEVER))
		_c(c0, piv, tr)
		_c(c1, v, spin)
		_c(c2, axis, -1.0)
		_c(c3, Vector3(NEVER, 0.0, 0.0), NEVER)


## dust grains: tiny dark specks from just around the nose, fast (hidden behind the panes until
## they fly)
func _grains() -> void:
	var V := float(imp["v"])
	var z := float(S["z_grain"])
	var p0: Vector2 = imp["p"]
	for i in GRAINS:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.5
		var g := p0 + Vector2(cos(a), sin(a) * 0.7) * r
		if not Plan.contains(g):
			continue
		var s := rng.randf_range(0.012, 0.03)
		var t_rel := _hit_time(g) + rng.randf_range(0.0, 0.01)
		var rad := Vector3(cos(a), sin(a) * 0.65, 0.0)
		var v := heading * V * rng.randf_range(1.05, 1.4) + rad * rng.randf_range(2.0, 7.0) + bias * 0.6
		var axis := _rand_axis()
		var spin := rng.randf_range(10.0, 30.0)
		var tone := rng.randf()
		var col := _inplace(g)
		if side == "hall":
			col.a = 0.0      # see-through glass: a grain shows only once it flies
		for k in 3:
			var th := a + TAU * float(k) / 3.0 + rng.randf_range(-0.4, 0.4)
			verts.append(Vector3(cos(th) * s, sin(th) * s, 0.0))
			norms.append(Vector3(0, 0, 1))
			cols.append(col)
			uv.append(Vector2(0.0, 0.0))
			uv2.append(Vector2(0.0, NEVER))
			_c(c0, Vector3(g.x, g.y, z), t_rel)
			_c(c1, v, spin)
			_c(c2, axis, tone)
			_c(c3, Vector3(NEVER, 0.0, 0.0), NEVER)


## outside: the hole's warm backing, between the tower's own glass and the card (the hall's light
## seen through the hole, unfiltered and clean: brighter than the dimmed, crazed glass around it)
func _backing() -> void:
	var ol := Plan.outline()
	var z := float(S["z_back"])
	var base := Vector2(0.0, 0.0)
	var rings := [0.0, 0.15, 0.3, 0.5, 0.7, 0.85, 1.0]
	for j in ol.size():
		var p0: Vector2 = ol[j]
		var p1: Vector2 = ol[(j + 1) % ol.size()]
		if p0.y < 0.001 and p1.y < 0.001:
			continue
		for r in rings.size() - 1:
			var q := [base.lerp(p0, rings[r]), base.lerp(p1, rings[r]), base.lerp(p1, rings[r + 1]), base.lerp(p0, rings[r + 1])]
			var tris := [0, 1, 2, 0, 2, 3] if r > 0 else [0, 2, 3]
			for idx in tris:
				var p: Vector2 = q[idx]
				verts.append(Vector3(p.x, p.y, 0.0))
				norms.append(Vector3(0, 0, 1))
				var hot := exp(-p.distance_squared_to(Vector2(imp["c"])) / 6.0)
				var c := _tower_glass(p).lerp(HOLE_HOT, 0.2 + 0.35 * hot)
				cols.append(Color(c, 0.3))
				uv.append(Vector2(0.0, 0.0))
				uv2.append(Vector2(2.0, NEVER))
				_c(c0, Vector3(0, 0, z), NEVER)
				_c(c1, Vector3.ZERO, 0.0)
				_c(c2, Vector3.UP, -1.0)
				_c(c3, Vector3(NEVER, 0.0, 0.0), -1.0)


# ---------------------------------------------------------------------------------------------
# colours

func _inplace(p: Vector2) -> Color:
	if side == "city":
		return Color(_tower_glass(p), 0.45)
	# the hall: TRANSLUCENT (window owner, 2026-12-10): a thin cool tint over the night of
	# getaway/hall/night_city.gd; alpha (= opacity in place, glass_shard.gdshader see_through)
	# thin at the foot, heavier toward the head as arch.gd's GLASS_TINT
	var t := clampf(p.y / Plan.APEX_Y, 0.0, 1.0)
	return Color(H_GLASS.lerp(H_TINT, _tint(t)), H_A_LO + (H_A_HI - H_A_LO) * _tint(t))


## portal.gd _glass col: distance from the bottom centre normalised by the glass height
static func _tower_glass(p: Vector2) -> Color:
	var u := Vector2(p.x / (Plan.HALF_W * 1.6), p.y / Plan.APEX_Y).length()
	if u < 0.35:
		return G_HOT.lerp(G_MID, u / 0.35)
	if u < 0.7:
		return G_MID.lerp(G_LOW, (u - 0.35) / 0.35)
	return G_LOW.lerp(G_TOP, clampf((u - 0.7) / 0.3, 0.0, 1.0))


## casino/regions/arch.gd _tint: the glass tint's opacity, sill 0 .. apex 1
static func _tint(t: float) -> float:
	var st: Array = [[0.0, 0.0], [0.5, 0.4], [0.7, 0.67], [0.9, 0.87], [1.0, 0.95]]
	for i in range(1, st.size()):
		if t <= float(st[i][0]):
			return lerpf(float(st[i - 1][1]), float(st[i][1]), (t - float(st[i - 1][0])) / (float(st[i][0]) - float(st[i - 1][0])))
	return 0.95


static func _bbox(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r.grow(0.001)


static func _c(arr: PackedFloat32Array, v: Vector3, w: float) -> void:
	arr.append(v.x)
	arr.append(v.y)
	arr.append(v.z)
	arr.append(w)
