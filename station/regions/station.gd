extends "res://station/kit.gd"
## Part "station" of scene "station": the station hall at L2 (DECK_LAYER) and its front. Plan: station/plan.gd.
##
## FORM
##   colonnade  the front (south) face of the hall: one giant framed composition. Two broad pylons
##              (HALL_HX .. PYLON_X) and a deep head band carrying the sign stand proud to
##              FRONT_OUT; between the pylons OPEN_N very tall openings (OPEN_W x sill .. head, a
##              stepped head) between broad piers whose fronts stand at FRONT_PIER; a solid parapet
##              under the openings (SILL_UP above the platform: the barrier of the platform's open
##              front, so no railing).
##   tall front (user decision 2026-12-01) the pylons rise on to upper_top(); between them over
##              the head band the SIGN BAND (S.SIGN_BAND_H), over it the wall with UPPER_BAYS tall
##              glowing bays (clean glass on the core face, a few thin bars, brighter low, deep
##              stone reveals that take their light), the middle bay with a stepped head; the
##              crown (UPPER_CROWN) on top. Seen through the bridge's opening from above.
##   sign band  plain stone since 2026-12-09 (the owner: no big letters; the view down through THE
##              BRIDGE's opening stays calm); the bays are dark glass with ONE narrow lit strip
##              each. The station's name is a small dot-matrix plate at the gate (_gate_plate).
##   platforms  two side platforms (S.platforms()) PLAT_H above the deck, between the colonnade
##              and the back wall; the tracks run between them (portals.gd lays the rails).
##   back wall  the hall's north wall: dark glass bays behind dark stone mullion piers, ONE tall lit
##              strip in each bay (2026-12-09, no continuous lit wall); the train stands in front
##              of them as a dark silhouette.
##   railings   only at the platform ends that open onto the tunnel (wall to platform edge); no
##              rail along the track edges or across the track.
## LIGHT: kit.gd hall_k (the glass wall as a tower/light.gd area source, a warm fill and the
##   painted reveal term) on every hall surface: platforms, floor, soffit, side walls, the
##   colonnade's reveals, sills and heads; kit.gd front_k (the tall bays as area sources) on the
##   tall front's reveals, sills, heads and pylons. No engine lights.
## Axes: x east, d north (world z = -d), y up. Faces 0 north, 1 south (front), 2 east, 3 west.

const Letters = preload("res://press/letters.gd")

const HEAD_STEP_W := 1.4
const HEAD_STEP_H := 3.2
const MULL_X := [-24.0, -12.0, 0.0, 12.0, 24.0]
const MULL_W := 1.4
const MULL_OUT := 1.2
const BACK_STRIP_W := 2.6       ## the one lit strip in a lit back-wall bay
const BACK_LIT := [1, 2, 3]      ## the back-wall bays (0 = west) with a lit strip: one loose group behind the watching spot, the rest dark glass
const GLASS_HEAD := 3.5          ## stone band above the glass under the ceiling
const RAIL_COL := Color("#141b1f")


func build(p_b) -> void:
	start(p_b, 4402, [S.frame_y0(), S.frame_top(), S.head_y() - HEAD_STEP_H, S.head_y() - HEAD_STEP_H * 2.0,
		S.sign_top(), S.upper_top()])
	c = Vector2.ZERO
	_colonnade()
	_upper()
	_gate_plate()
	_platforms()
	_back_wall()
	_railings()
	nofly_finish()


# -------------------------------------------------------------------------------------------
# the colonnade

func _colonnade() -> void:
	var psh := Callable(self, "pier_col")
	var wsh := Callable(self, "wall_col")
	var hx := S.HALL_HX
	var px := S.PYLON_X
	var y0 := S.frame_y0()
	var yt := S.frame_top()
	var ys := S.sill_y()
	var yh := S.head_y()
	# the pylons (on up the tall front)
	for sx in [-1.0, 1.0]:
		var xa: float = hx if sx > 0 else -px
		var xb: float = px if sx > 0 else -hx
		_edged_box(xa, xb, y0, S.upper_top(), S.FRONT_OUT, S.FRONT_IN, "upper_col", 2.0)
	# the parapet under the openings and the head band over them; at THE GATE (opening S.GATE)
	# it is cut down to the platform's top: a threshold flush with the platform and the terrace,
	# with a lighter kerb line on both its edges
	var gate: Vector2 = S.openings()[S.GATE]
	var yp := S.plat_y()
	var fl := Callable(self, "floor_col")
	sbox(gate.x, gate.y, y0, yp, S.FRONT_PIER, S.FRONT_IN, fl, 2.0)
	for dk in [S.FRONT_PIER, S.FRONT_IN - 0.3]:
		sbox(gate.x, gate.y, yp, yp + 0.02, dk, dk + 0.3, Callable(self, "kerb_line_col"), 3.0)
	# the parapet's top (from NOFLY_Y over the platform to the sill) has no flight-layer copy, so
	# the walking camera passes over it (kit.gd NO FLIGHT COPY); the mass below keeps it
	var ym := yp + NOFLY_Y
	var runs: Array = [[gate.y, hx]]
	if gate.x > -hx + 0.01:
		runs.append([-hx, gate.x])
	for r in runs:
		sbox(r[0], r[1], y0, ym, S.FRONT_PIER, S.FRONT_IN, psh, 2.0, false, true)
		nofly_begin()
		sbox(r[0], r[1], ym, ys, S.FRONT_PIER, S.FRONT_IN, psh, 2.0, true, false)
		nofly_end()
	sbox(-hx, hx, yh, yt, S.FRONT_OUT, S.FRONT_IN, wsh, 2.0)
	# the piers between the openings, and the stepped heads
	var ops := S.openings()
	for i in ops.size():
		var o: Vector2 = ops[i]
		if i + 1 < ops.size():
			var x0 := o.y
			var x1: float = (ops[i + 1] as Vector2).x
			_edged_box(x0, x1, ys, yh, S.FRONT_PIER, S.FRONT_IN, "pier_col", 1.5)
		for k in 2:
			# step k: HEAD_STEP_W x (k + 1) in from each side, from (2 - k) step heights below the head
			var w := HEAD_STEP_W * float(k + 1)
			var ya := yh - HEAD_STEP_H * float(2 - k)
			sbox(o.x, o.x + w, ya, yh, S.FRONT_PIER + 0.4, S.FRONT_IN, psh, 1.5)
			sbox(o.y - w, o.y, ya, yh, S.FRONT_PIER + 0.4, S.FRONT_IN, psh, 1.5)


## A closed solid x0..x1, y0..y1, d0 (its front) .. d1 whose FRONT carries the lighter edge strips
## on both corners (EDGE_W wide), painted into the front's own grid (extra x cuts at the strip
## lines, plus a 5 cm cell beside each that takes the colour step). Nothing stands proud of the
## front (base.gd pier_edges' quads 4 cm proud showed their backs past a reveal's far edge from
## inside the hall).
func _edged_box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, fn: String, step: float) -> void:
	_edge_fn = fn
	_edge_x = Vector2(x0 + EDGE_W, x1 - EDGE_W)
	var sh := Callable(self, "edged_col")
	var xs := _steps(x0, x1, step, [x0 + EDGE_W, x0 + EDGE_W + 0.05, x1 - EDGE_W - 0.05, x1 - EDGE_W])
	var ds := _steps(d0, d1, step)
	var ys := _steps(y0, y1, step, cuts)
	_grid(func(u, v): return Vector3(u, v, -d1), xs, ys, sh, Kit.N_NORTH)
	_grid(func(u, v): return Vector3(u, v, -d0), xs, ys, sh, Kit.N_SOUTH)
	_grid(func(u, v): return Vector3(x1, v, -u), ds, ys, sh, Kit.N_EAST)
	_grid(func(u, v): return Vector3(x0, v, -u), ds, ys, sh, Kit.N_WEST)
	_grid(func(u, v): return Vector3(u, y1, -v), xs, ds, sh, Kit.N_UP)
	_grid(func(u, v): return Vector3(u, y0, -v), xs, ds, sh, Kit.N_DOWN)


var _edge_fn := "pier_col"
var _edge_x := Vector2.ZERO


func edged_col(p: Vector3, n: Vector3) -> Color:
	if n.z > 0.5 and (p.x <= _edge_x.x + 0.001 or p.x >= _edge_x.y - 0.001):
		return edge_col(p, n)
	return call(_edge_fn, p, n)


# -------------------------------------------------------------------------------------------
# the tall front

## Stone of the tall front: faces looking up stay DEEP (they take only the bays' light).
func upper_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return hall_lit(Plan.DEEP.lerp(Plan.WALL, 0.2), p, n)
	return pier_col(p, n)


func _upper() -> void:
	var usc := Callable(self, "upper_col")
	var hx := S.HALL_HX
	var ysg := S.sign_top()
	var ytop := S.upper_top()
	var dco := -S.core_d() + 0.5          # 0.5 m into the core
	var dw := -S.UPPER_WALL_O
	# the sign band over the head band, a little behind the pylons' front
	# (the boxes of the tall front end 0.5 m inside the core: their back faces are left out)
	sbox(-hx, hx, S.frame_top(), ysg, S.FRONT_OUT + S.SIGN_BAND_OUT, dco, usc, 2.0, true, true, false)
	# the wall round the bays: the stone between them and over them
	var x := -hx
	for bay in S.upper_bays():
		var x0: float = bay[0]
		var x1: float = bay[1]
		var y1: float = bay[3]
		sbox(x, x0, ysg, ytop, dw, dco, usc, 2.0, true, true, false)
		sbox(x0, x1, y1, ytop, dw, dco, usc, 2.0, true, true, false)
		if absf(x0 + x1) < 0.1:
			# the middle bay's stepped head (as the colonnade's openings)
			for k in 2:
				var w := HEAD_STEP_W * float(k + 1)
				var ya := y1 - HEAD_STEP_H * float(2 - k)
				sbox(x0, x0 + w, ya, y1, dw + 0.4, dco, usc, 1.5, true, true, false)
				sbox(x1 - w, x1, ya, y1, dw + 0.4, dco, usc, 1.5, true, true, false)
		x = x1
	sbox(x, hx, ysg, ytop, dw, dco, usc, 2.0, true, true, false)
	# the crown
	var y := ytop
	for st in S.UPPER_CROWN:
		var hw: float = st[0]
		var hh: float = st[1]
		_edged_box(-hw, hw, y, y + hh, S.FRONT_OUT, dco, "upper_col", 3.0)
		y += hh
	# the bays (owner, 2026-12-09: the view down through THE BRIDGE's opening stays calm; "giant
	# windows" rejected): dark glass on the core face, ONE narrow lit strip in each, a small warm
	# ring round the strip only
	var zg := S.core_d() + 0.06
	var gsh := Callable(self, "glass_col")
	for bay in S.upper_bays():
		var x0: float = bay[0]
		var x1: float = bay[1]
		var y0: float = bay[2]
		var y1: float = bay[3]
		var xm := (x0 + x1) * 0.5
		var hw := S.UPPER_STRIP_W * 0.5
		b.view_origin = Vector3(xm, (y0 + y1) * 0.5, zg + 1000.0)
		b.quad(Vector3(x0, y0, zg), Vector3(x1, y0, zg), Vector3(x1, y1, zg), Vector3(x0, y1, zg), gsh, Vector3(0, 0, 1))
		var ys0 := y0 + 2.0
		var ys1 := y1 - 3.0
		b.window(Vector3(xm - hw, ys0, zg + 0.03), Vector3(xm + hw, ys0, zg + 0.03), Vector3(xm + hw, ys1, zg + 0.03),
			Vector3(xm - hw, ys1, zg + 0.03), {"color": Plan.LIT, "cols": 1, "rows": 3, "bar": 0.01, "intensity": 0.85,
			"bottom_boost": 0.4, "top_dim": 0.3, "mullion": 0.0, "fog": 0.0})
		_ring(xm - hw, xm + hw, ys0, ys1, zg + 0.04, 1.6, 0.18)
	b.view_origin = Vector3(0, ysg, 1000.0)


## A warm painted ring on a front plane (z = o) round the rectangle x0..x1, y0..y1, fading out over
## m; sides = [left, right, bottom, top] to draw.
func _ring(x0: float, x1: float, y0: float, y1: float, o: float, m: float, alpha: float, sides := [true, true, true, true]) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, alpha)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	b.view_origin = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, o + 1000.0)
	var i0 := [Vector3(x0, y0, o), Vector3(x1, y0, o), Vector3(x1, y1, o), Vector3(x0, y1, o)]
	var o0 := [Vector3(x0 - m, y0 - m, o), Vector3(x1 + m, y0 - m, o), Vector3(x1 + m, y1 + m, o), Vector3(x0 - m, y1 + m, o)]
	# edges: bottom 0-1, right 1-2, top 2-3, left 3-0
	var which := [sides[2], sides[1], sides[3], sides[0]]
	for i in 4:
		if not which[i]:
			continue
		var j := (i + 1) % 4
		var oa: Vector3 = o0[i]
		var ob: Vector3 = o0[j]
		if not which[(i + 3) % 4]:
			oa = i0[i] + (o0[i] - i0[i]).project(_edge_out(i))
		if not which[(i + 1) % 4]:
			ob = i0[j] + (o0[j] - i0[j]).project(_edge_out(i))
		b.overlay_poly(PackedVector3Array([i0[i], i0[j], ob, oa]), [warm, warm, clear, clear], 1.0, 0.0)


func _edge_out(i: int) -> Vector3:
	return [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]


# -------------------------------------------------------------------------------------------
# the gate plate (the station's name, small, where one walks in)

## STATION WEST in small dot-matrix on a dark plate on the west pylon's front, beside the gate,
## facing the terrace (S.GATE_PLATE), with a soft warm wash on the stone round it.
func _gate_plate() -> void:
	var gp: Array = S.GATE_PLATE
	var x: float = gp[0]
	var y: float = S.plat_y() + float(gp[1])
	var pitch: float = gp[2]
	var w := Letters.dots_width(S.SIGN_TEXT, pitch)
	var zf := -S.FRONT_OUT
	var m := pitch * 4.0
	sbox(x - w * 0.5 - m, x + w * 0.5 + m, y - m, y + pitch * 7.0 + m, S.FRONT_OUT - 0.06, S.FRONT_OUT, Callable(self, "plate_col"), 50.0)
	b.view_origin = Vector3(x, y, zf + 1000.0)
	Letters.dots(b, S.SIGN_TEXT, Vector3(x, y, zf + 0.08), Vector3(0, 0, 1), pitch, Plan.LIT_HOT,
		{"align": "center", "off": Color("#2a2420")})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.16)
	_ring(x - w * 0.5 - m, x + w * 0.5 + m, y - m, y + pitch * 7.0 + m, zf + 0.03, 1.2, warm.a)


func plate_col(_p: Vector3, n: Vector3) -> Color:
	return Plan.DEEP if absf(n.y) > 0.5 else Color("#151d22")


# -------------------------------------------------------------------------------------------
# the sign (unused since 2026-12-09: no big letters on the station front)

## STATION WEST in the middle of the sign band, as big as fits between the pylons.
func _sign() -> void:
	var y0 := S.frame_top()
	var y1 := S.sign_top()
	var h := S.SIGN_H
	var opts := {"wide": 1.05, "track": 0.2}
	var w := Letters.width(S.SIGN_TEXT, h, opts)
	var maxw := S.HALL_HX * 2.0 - 5.0
	if w > maxw:
		h *= maxw / w
		w = maxw
	var base := y0 + (y1 - y0 - h) * 0.5
	var zf := -S.FRONT_OUT - S.SIGN_BAND_OUT
	b.view_origin = Vector3(0, base, zf + 1000.0)
	# the warm glow painted on the band round the letters
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.42)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var m := 4.0
	var inner := [Vector3(-w * 0.5, base - 0.8, zf + 0.04), Vector3(w * 0.5, base - 0.8, zf + 0.04), Vector3(w * 0.5, base + h + 0.8, zf + 0.04), Vector3(-w * 0.5, base + h + 0.8, zf + 0.04)]
	var outer := [Vector3(-w * 0.5 - m, base - m, zf + 0.04), Vector3(w * 0.5 + m, base - m, zf + 0.04), Vector3(w * 0.5 + m, base + h + m, zf + 0.04), Vector3(-w * 0.5 - m, base + h + m, zf + 0.04)]
	b.overlay_poly(PackedVector3Array(inner), [warm, warm, warm, warm], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	Letters.emit(b, S.SIGN_TEXT, Vector3(0.0, base, zf + 0.1), Vector3(0, 0, 1), h, Plan.LIT_HOT, opts)
	b.view_origin = Vector3(0, base, zf + 1000.0)


# -------------------------------------------------------------------------------------------
# the platforms and the back wall

func _platforms() -> void:
	var fl := Callable(self, "floor_col")
	for p in S.platforms():
		sbox(p[0], p[1], S.deck_y(), S.plat_y(), p[2], p[3], fl, 2.0)


func _back_wall() -> void:
	var psh := Callable(self, "pier_col")
	var hx := S.HALL_HX
	var dn := S.HALL_N
	var y0 := S.plat_y()
	var y1 := S.hall_top() - GLASS_HEAD
	# the stone band above the glass and the mullion piers
	sbox(-hx, hx, y1, S.hall_top(), dn - 0.8, dn + 0.2, psh, 2.0)
	for x in MULL_X:
		sbox(x - MULL_W * 0.5, x + MULL_W * 0.5, y0, y1, dn - MULL_OUT, dn + 0.2, psh, 2.0)
	# the glass, bay by bay between the mullions
	var xs: Array = [-hx]
	for x in MULL_X:
		xs.append(x - MULL_W * 0.5)
		xs.append(x + MULL_W * 0.5)
	xs.append(hx)
	# dark glass bay by bay; ONE tall lit strip only in the bays BACK_LIT (a loose group of three
	# neighbours, the rest dark glass; 2026-12-09: no continuous lit wall); the train still stands
	# against light there, the strips read as the hall's few tall windows
	var zg := -(dn - 0.06)
	var gsh := Callable(self, "glass_col")
	for i in range(0, xs.size(), 2):
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		var xm := (xa + xb) * 0.5
		var hw := BACK_STRIP_W * 0.5
		b.view_origin = Vector3(xm, (y0 + y1) * 0.5, zg + 1000.0)
		b.quad(Vector3(xa, y0, zg), Vector3(xb, y0, zg), Vector3(xb, y1, zg), Vector3(xa, y1, zg), gsh, Vector3(0, 0, 1))
		if not BACK_LIT.has(floori(i / 2.0)):
			continue
		b.window(Vector3(xm - hw, y0 + 0.4, zg + 0.03), Vector3(xm + hw, y0 + 0.4, zg + 0.03), Vector3(xm + hw, y1 - 2.0, zg + 0.03),
			Vector3(xm - hw, y1 - 2.0, zg + 0.03), {"color": Plan.LIT, "cols": 1, "rows": 4, "bar": 0.006, "intensity": 0.9,
			"bottom_boost": 0.5, "top_dim": 0.35, "mullion": 0.0, "fog": 0.0})
		_heart(xm - hw, xm + hw, y0 + 0.4, y1 - 2.0, zg + 0.08)
	b.view_origin = Vector3(0, y0, 1000.0)


## A hot heart low in the middle of a glass bay (additive, soft on all sides; press/regions/hall.gd).
func _heart(xa: float, xb: float, y0: float, y1: float, z: float) -> void:
	var xm := (xa + xb) * 0.5
	var ym := y0 + (y1 - y0) * 0.18
	var yt := y0 + (y1 - y0) * 0.6
	var hot := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.45)
	var off := Color(hot, 0.0)
	for sd in [[xa, xm, off, hot], [xm, xb, hot, off]]:
		var ca: Color = sd[2]
		var cb: Color = sd[3]
		b.glow_poly(PackedVector3Array([Vector3(sd[0], y0, z), Vector3(sd[1], y0, z), Vector3(sd[1], ym, z), Vector3(sd[0], ym, z)]),
			[Color(ca, ca.a * 0.6), Color(cb, cb.a * 0.6), cb, ca], 1.0, 0.0)
		b.glow_poly(PackedVector3Array([Vector3(sd[0], ym, z), Vector3(sd[1], ym, z), Vector3(sd[1], yt, z), Vector3(sd[0], yt, z)]),
			[ca, cb, Color(cb, 0.0), Color(ca, 0.0)], 1.0, 0.0)


## The kerb line at the gate's threshold: a lighter stone line, faces up stay light (it is a line).
func kerb_line_col(p: Vector3, n: Vector3) -> Color:
	return hall_lit(super.pier_col(p, n).lerp(Plan.EDGE, 0.22), p, n)


## The railings: the SOUTH platform (the walkable one, through the gate) is railed along its track
## edge and across both tunnel ends in ONE joined run (S.edge_rail_path(); colliders nav_l2.gd);
## the north platform keeps its two tunnel-end railings only (nobody reaches it yet).
func _railings() -> void:
	var y := S.plat_y()
	var pl: Array = S.platforms()
	var opts := {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08}
	var path := PackedVector3Array()
	for q in S.edge_rail_path():
		path.append(Vector3(q.x, y, -q.y))
	# iron rails: no flight-layer copy (kit.gd NO FLIGHT COPY); nav_l2.gd's blockers hold him
	nofly_begin()
	b.railing(path, RAIL_COL, opts)
	for sx in [-1.0, 1.0]:
		var x: float = sx * (S.HALL_HX - 0.15)
		b.railing(PackedVector3Array([Vector3(x, y, -float(pl[1][2])), Vector3(x, y, -S.tun_d1())]), RAIL_COL, opts)
	nofly_end()
