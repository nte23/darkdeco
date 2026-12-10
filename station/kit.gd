extends "res://backdrop/base.gd"
## Shared helpers of scene "station"'s parts (regions/*.gd extend this file). Adds to the plain
## building helpers of backdrop/base.gd (face frames, box / block / prism, piers, dark_run,
## lit_run with its light budget, the stone colours):
##   sbox()      a closed box whose faces are cut into a grid of about `step` m, so the painted
##               light has vertices to live on (the hall, the reveals, the platforms);
##   the HALL LIGHT: every colour function of base.gd is overridden to add the station hall's
##               painted light (hall_k) in linear light (tower/light.gd Light.add). Outside the
##               hall zone k is 0, so the rest of the building keeps the plain stone.
## The hall light: the glowing glass back wall (a broad area source, tower/light.gd), a weak warm
## fill inside the hall, and a painted term on the colonnade's reveals, sills and heads that grows
## toward the inside (as press/regions/hall.gd _win_k).
## The tall front's light (front_k): the tall glowing bays over the colonnade as area sources, with
## a hot low part, on the stone right round them (reveals, sills, heads, the pylons' sides).

const S = preload("res://station/plan.gd")
const Light = preload("res://tower/light.gd")

## the gate's sides (hall_k): [k at the inner edge, falloff scale outward (m), height over the
## platform up to which it holds, falloff scale upward (m)]
const GATE_FALL := [0.55, 1.3, 1.4, 2.6]
const FILL := 0.008         ## warm fill everywhere inside the hall (tiny: slate stays slate, dark fittings do not turn brown)

static var _srcs: Array = []
static var _lsrcs: Array = []
static var _fsrcs: Array = []


## Call first in build() (instead of begin()).
func start(p_b, seed_value: int, extra_cuts: Array = []) -> void:
	var ys: Array = extra_cuts.duplicate()
	ys.append_array([S.deck_y(), S.plat_y(), S.tunnel_top(), S.hall_top(), S.sill_y(), S.head_y()])
	begin(p_b, S.roof_y(), seed_value, ys)
	b.light = 0.0
	_nofly = null


# -------------------------------------------------------------------------------------------
# NO FLIGHT COPY: thin rails and the top of low parapets
#
# The open world gives every region's "surfaces" mesh a flight-layer (layer 8) copy
# (openworld/speeder/collisions.gd), and the walking camera's 0.30 m sweep (speeder/camera.gd)
# starts at his focus, about 1.05 m over the floor: a rail or parapet top at 1.1 m stops the boom
# at once and the camera collapses into his coat. Geometry drawn between nofly_begin() and
# nofly_end() goes into a second buffer with the same material ("custom_N", no flight copy); the
# walker's blockers are nav_l2.gd's layer-1 boxes, so nothing changes for him. Call
# nofly_finish() at the end of build(): the installer tones only b.surf, so this buffer gets the
# same toning here.

const Bld = preload("res://openworld/lots/buildings/building.gd")
const NOFLY_Y := 0.5            ## parapets keep a flight copy up to this height over the floor

var _nofly = null


func nofly_begin() -> void:
	if _nofly == null:
		_nofly = b.custom_buffer(b.mats.get("surface"))
	b.target = _nofly


func nofly_end() -> void:
	b.target = b.surf


## The installer's tone (openworld/lots/buildings/building.gd _tone) on the no-flight buffer, in
## the open world only (the design scene shows the scene's own colours).
func nofly_finish() -> void:
	b.target = b.surf
	if _nofly == null:
		return
	var tone := open_world_tone()
	if is_equal_approx(tone, 1.0):
		return
	var cols: PackedColorArray = _nofly.colors
	for i in cols.size():
		var cc: Color = cols[i]
		var l := cc.srgb_to_linear()
		var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
		var warm := smoothstep(Bld.WARM_LO, Bld.WARM_HI, l.r - l.b)
		var k := lerpf(tone, 1.0, maxf(smoothstep(Bld.TONE_LO, Bld.TONE_HI, luma), warm))
		var o := Color(l.r * k, l.g * k, l.b * k).linear_to_srgb()
		cols[i] = Color(o.r, o.g, o.b, cc.a)
	_nofly.colors = cols


static func open_world_tone() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.get_first_node_in_group("openworld_city") == null:
		return 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--store-tone="):
			return float(a.substr(13))
	return Bld.TONE


# -------------------------------------------------------------------------------------------
# the hall light

static func hall_srcs() -> Array:
	if _srcs.is_empty():
		var y0 := S.plat_y() + 0.5
		var y1 := S.hall_top() - 4.0
		# the back wall (dark glass with a few lit strips since 2026-12-09: a weaker, shorter source)
		_srcs = [Light.area(Vector3(0.0, (y0 + y1) * 0.5, -S.HALL_N + 0.1), Vector3(0, 0, 1),
			Vector3(S.HALL_HX, 0, 0), Vector3(0, (y1 - y0) * 0.5, 0), 0.75, 11.0, Vector2(0.75, 0.6), 0.6)]
	return _srcs


## The hall's lanterns (regions/hall.gd): a warm pool on the floor round each, and from the one by
## the colonnade light on the pier behind it and the gate's reveal. Only near the platform's floor
## (hall_k asks them low down only: cost).
static func lantern_srcs() -> Array:
	if _lsrcs.is_empty():
		for l in S.HALL_LANTERNS:
			var c := Vector3(float(l[0]), S.plat_y() + 3.0, -float(l[1]))
			# a long low source along the platform (x): the floor light is a stretched band along
			# the platform, not a round pool round the base
			_lsrcs.append(Light.area(c, Vector3(0, -1, 0), Vector3(1.8, 0, 0), Vector3(0, 0, 0.3), 0.36, 3.5, Vector2(1.0, 0.0), 0.5))
			if absf(float(l[1]) - S.FRONT_IN) > 8.0:
				continue
			_lsrcs.append(Light.area(c + Vector3(0, 0.6, 0.3), Vector3(0, 0, 1), Vector3(0.3, 0, 0), Vector3(0, 0.5, 0),
				0.3, 3.5, Vector2.ZERO, 0.6))
	return _lsrcs


## Painted light k (0..~1.5) at a point p with normal n.
static func hall_k(p: Vector3, n: Vector3) -> float:
	var d := -p.z
	var c := S.core_x() + 0.6
	if absf(p.x) > c or p.y < S.deck_y() - 0.6 or p.y > S.hall_top() + 0.6 or d > S.HALL_N + 0.6 or d < S.FRONT_OUT - 0.6:
		return 0.0
	# outside the hall, in front of the colonnade: side faces beyond the pylons' inner faces (the
	# pylons' outer sides, the tower's side in the notch by the terrace) look away from the hall
	if d < S.FRONT_IN - 0.05 and absf(p.x) > S.HALL_HX + 0.1 and absf(n.x) > 0.5:
		return 0.0
	var k := Light.k_at(hall_srcs(), p, n)
	if p.y < S.plat_y() + 7.0 and d < S.TRACK_DS[0] and absf(p.x) <= S.HALL_HX + 1.0 and (n.y > 0.5 or d < S.FRONT_IN + 5.0):
		k += Light.k_at(lantern_srcs(), p, n)
	var in_hall := absf(p.x) <= S.HALL_HX + 0.05 and d >= S.FRONT_IN - 0.05
	if in_hall:
		k += FILL if n.y <= 0.5 else FILL * 0.3   # floors take almost no fill: no lit decks
	# THE GATE's two sides (the walk-in's way into the hall, seen close): the hall's light graded
	# from the inner edge, half gone ~1 m out and ~2 m up, stone again at the outer edge (round 6:
	# the even term below read as two flat warm slabs left and right of the gate)
	if absf(n.x) > 0.5 and d <= S.FRONT_IN + 0.1 and d >= S.FRONT_OUT - 0.1 \
			and p.y >= S.plat_y() - 0.05 and p.y <= S.head_y() + 0.1:
		var g: Vector2 = S.openings()[S.GATE]
		if (absf(p.x - g.x) < 0.1 and n.x > 0.0) or (absf(p.x - g.y) < 0.1 and n.x < 0.0):
			var din := maxf(S.FRONT_IN - d, 0.0) / float(GATE_FALL[1])
			var fa := 1.0 / (1.0 + din * din)
			var hh := maxf(p.y - S.plat_y() - float(GATE_FALL[2]), 0.0) / float(GATE_FALL[3])
			var fh := 1.0 / (1.0 + hh * hh)
			return k + float(GATE_FALL[0]) * fa * fa * fh * fh
	# the colonnade's reveals, sills and heads: warmer toward the inside
	if absf(p.x) <= S.HALL_HX + 0.1 and d <= S.FRONT_IN + 0.1 and d >= S.FRONT_OUT - 0.1 \
			and p.y >= S.sill_y() - 0.1 and p.y <= S.head_y() + 0.1:
		var dep := clampf((d - S.FRONT_PIER) / (S.FRONT_IN - S.FRONT_PIER), 0.0, 1.0)
		var yk := 1.0 - 0.45 * clampf((p.y - S.sill_y()) / (S.head_y() - S.sill_y()), 0.0, 1.0)
		if absf(n.x) > 0.5:
			k += (0.07 + 0.42 * pow(dep, 1.3)) * yk   # (softer since the glass wall is mostly dark)
		elif n.y > 0.5:
			k += 0.15 + 0.55 * dep
		elif n.y < -0.5:
			k += 0.08 + 0.4 * dep
	return k


## The tall bays (S.upper_bays()) as sources: the whole pane, and a hot low part (brighter low).
static func front_srcs() -> Array:
	if _fsrcs.is_empty():
		var z := S.core_d() + 0.06
		for bay in S.upper_bays():
			var x0: float = bay[0]
			var x1: float = bay[1]
			var y0: float = bay[2]
			var y1: float = bay[3]
			var xm := (x0 + x1) * 0.5
			# the bays are dark glass with ONE narrow lit strip each (station.gd _upper): a weak narrow source
			var hu := Vector3(S.UPPER_STRIP_W * 0.5, 0, 0)
			_fsrcs.append(Light.area(Vector3(xm, (y0 + y1) * 0.5, z), Vector3(0, 0, 1), hu, Vector3(0, (y1 - y0) * 0.5 - 2.5, 0),
				0.45, 6.0, Vector2(0.5, 0.9), 0.6))
	return _fsrcs


## The tall front's light k at p (0 away from it).
static func front_k(p: Vector3, n: Vector3) -> float:
	var o := p.z
	if absf(p.x) > S.PYLON_X + 6.0 or p.y < S.frame_top() - 2.0 or p.y > S.upper_top() + S.upper_crown_h() + 8.0 			or o < S.core_d() - 1.0 or o > -S.FRONT_OUT + 8.0:
		return 0.0
	return Light.k_at(front_srcs(), p, n)


static func hall_lit(base: Color, p: Vector3, n: Vector3) -> Color:
	var k := hall_k(p, n) + front_k(p, n)
	if k <= 0.0005:
		return base
	return Light.add(base, k)


func wall_col(p: Vector3, n: Vector3) -> Color:
	return hall_lit(super.wall_col(p, n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return hall_lit(super.pier_col(p, n), p, n)


## The floor of the hall and the platforms: DEEP stone that takes the light.
func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return hall_lit(Plan.DEEP.lerp(Plan.WALL, 0.35), p, n)
	return wall_col(p, n)


# -------------------------------------------------------------------------------------------
# the light budget

## base.gd's lit_run with this building's budget (S.LIT_BUDGET a part, instead of the backdrop's
## LIT_MAX): the store front and the towers carry more lit glass than a backdrop building.
func lit_run(face: int, tc: float, o: float, y0: float, y1: float, w := 2.0, hot := false) -> bool:
	if lit_count >= S.LIT_BUDGET:
		print("[station] light budget (%d strips) used up: strip left dark" % S.LIT_BUDGET)
		dark_run(face, tc, o, y0, y1, w)
		return false
	var n := lit_count
	lit_count = 0
	var ok := super.lit_run(face, tc, o, y0, y1, w, hot)
	lit_count = n + 1
	return ok


# -------------------------------------------------------------------------------------------
# subdivided closed box

func _steps(a: float, c2: float, step: float, extra: Array = []) -> Array:
	var r: Array = [a, c2]
	var n := maxi(1, int(ceil((c2 - a) / step)))
	for i in range(1, n):
		r.append(a + (c2 - a) * float(i) / float(n))
	for e in extra:
		if e > a + 0.05 and e < c2 - 0.05:
			r.append(e)
	r.sort()
	var out: Array = [r[0]]
	for v in r:
		if float(v) - float(out[out.size() - 1]) > 0.04:
			out.append(v)
	out[out.size() - 1] = c2
	return out


## Closed box x0..x1, y0..y1, d0..d1 (world plan coordinates), every face cut into cells of
## about `step` m (the y cuts also at `cuts`).
## back = false leaves out the face at d1 (the one looking north), for boxes whose back is buried
## in a mass (it is never seen, and on big walls it is half the cells and their light).
func sbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, step := 4.0, top := true, bottom := true, back := true) -> void:
	var xs := _steps(x0, x1, step)
	var ds := _steps(d0, d1, step)
	var ys := _steps(y0, y1, step, cuts)
	if back:
		_grid(func(u, v): return Vector3(u, v, -d1), xs, ys, sh, Kit.N_NORTH)
	_grid(func(u, v): return Vector3(u, v, -d0), xs, ys, sh, Kit.N_SOUTH)
	_grid(func(u, v): return Vector3(x1, v, -u), ds, ys, sh, Kit.N_EAST)
	_grid(func(u, v): return Vector3(x0, v, -u), ds, ys, sh, Kit.N_WEST)
	if top:
		_grid(func(u, v): return Vector3(u, y1, -v), xs, ds, sh, Kit.N_UP)
	if bottom:
		_grid(func(u, v): return Vector3(u, y0, -v), xs, ds, sh, Kit.N_DOWN)


func _grid(f: Callable, us: Array, vs: Array, sh, n: Vector3) -> void:
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.quad(f.call(us[i], vs[j]), f.call(us[i + 1], vs[j]), f.call(us[i + 1], vs[j + 1]), f.call(us[i], vs[j + 1]), sh, n)


# -------------------------------------------------------------------------------------------
# closed hexahedra (arch voussoirs, roof, gargoyles)

## A closed six-faced solid from two rings of four corners (p[0..3] and p[4..7], p[i + 4] facing
## p[i]); faces may be skew-free quads or triangles (a repeated corner). Normals point out from
## the solid's centre.
func hexa(p: Array, sh) -> void:
	var cen := Vector3.ZERO
	for q in p:
		cen += q
	cen /= 8.0
	for f in [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
		var a: Vector3 = p[f[0]]
		var bb: Vector3 = p[f[1]]
		var cq: Vector3 = p[f[2]]
		var d: Vector3 = p[f[3]]
		var n := (cq - a).cross(d - bb)
		if n.length() < 1e-6:
			continue
		n = n.normalized()
		if n.dot((a + bb + cq + d) * 0.25 - cen) < 0.0:
			n = -n
		b.quad(a, bb, cq, d, sh, n)
