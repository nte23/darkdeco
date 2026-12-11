extends "res://station/kit.gd"
## Part "hall" of scene "station": the few big simple FITTINGS on the hall's south platform (the
## one the gate leads onto), PORTED from scene station_hall (regions/fittings.gd, signs.gd,
## floor.gd) to this hall's real heights (theirs + S.plat_y()) and to station/kit.gd's shading
## (the hall light hall_k under the open world's fog). Plan: station/plan.gd (HALL_*).
##   lanterns  dark plinth, slim post, a tall glowing box with a dark cap and a crossed halo; their
##             light falls on their own post and plinth and on what stands near; the pool on the
##             floor and the pier by the gate come from station/kit.gd lantern_srcs();
##   benches   dark stone seats on two end blocks with a back, facing the track;
##   kiosk     the ticket booth: a dark block with a stepped deco top, a warm window band on its
##             north (track) and west (gate) faces, a soft wash on the platform in front, TICKETS
##             small over the north window;
##   clock     a dark drum hung on a long thin rod, about 1 m clear over the board (a slim rod
##             between them), a lit dial with its ticks on both faces; the two hands are the
##             actor station/actors/clock.gd (game time, rail build step 3);
##   board     the departure board STANDING on two posts on the gate's axis, TWO-FACED: dot-matrix
##             lines on the south face (toward the gate) and on the north face (toward the track).
##             Here: the casing, the faces, the header STATION WEST, the UNLIT dot field of the
##             three departure lines and the north face's still bottom line; the departures' lit
##             dots (both faces, from the timetable) and the south face's moving bottom line are
##             the actor station/actors/board.gd (rail build step 3);
##             the casing flat dark slate outside the hall light, lit only on thin rims;
##   floor     thin lighter joints over the platform's top every 6 m and a lighter strip along the
##             track edge, just inside the edge railing (regions/station.gd).
## Not ported (and why): station_hall's shell, sky, mirror floor, hall faces, colonnade, glass
## wall, trains and rail camera (they would double or break the outside), its MERIDIAN stair (the
## lift is the way up), the footbridge (a later step). Colliders: regions/nav_l2.gd _fittings().
## Axes: x east, d north (world z = -d), y up.

const Letters = preload("res://press/letters.gd")

const BENCH_COL := Color("#151c20")
const DIAL := Color("#e4b277")
const MARK := Color("#2a2420")
const AMBER := Color("#f2a04e")
const DOT_OFF := Color("#18232a")
const DOT_ON := Color("#f2b56a")
const PITCH := 0.058
const LINE := 10
const LIGHT_FOG := 0.45
const SEAT_Y := 0.46
const RIM := Color("#34474f")          ## the board's and the clock's lit rims (slate, a step lighter)
const NORTH_LINE := "PLEASE STAND BACK"   ## the north face's still bottom line

var y0 := 0.0
var _hsrcs: Array = []


func build(p_b) -> void:
	y0 = S.plat_y()
	start(p_b, 7717)
	c = Vector2.ZERO
	_light()
	_floor_lines()
	for l in S.HALL_LANTERNS:
		_lantern(float(l[0]), float(l[1]))
	for bn in S.HALL_BENCHES:
		_bench(float(bn[0]), float(bn[1]))
	_kiosk()
	_clock()
	_board()
	print("[station hall] %d lanterns, %d benches, kiosk, clock and board on the south platform at y %.2f" % [
		S.HALL_LANTERNS.size(), S.HALL_BENCHES.size(), y0])


# -------------------------------------------------------------------------------------------
# light

func _light() -> void:
	_hsrcs = []
	for l in S.HALL_LANTERNS:
		var cen := Vector3(float(l[0]), y0 + 3.6, -float(l[1]))
		for nn in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			_hsrcs.append(Light.area(cen + nn * 0.3, nn, Vector3(nn.z, 0, nn.x) * 0.25, Vector3(0, 0.5, 0), 0.32, 2.2, Vector2(0.5, 0.5), 0.8))
	var kx: float = S.HALL_KIOSK[0]
	var kd: float = S.HALL_KIOSK[1]
	var ks: Array = S.HALL_KIOSK_SIZE
	_hsrcs.append(Light.area(Vector3(kx, y0 + 1.8, -(kd + float(ks[2]) * 0.5 + 0.05)), Vector3(0, 0, -1),
		Vector3(2.0, 0, 0), Vector3(0, 0.6, 0), 0.9, 3.5, Vector2(0.2, 0.2), 0.7))
	_hsrcs.append(Light.area(Vector3(kx - float(ks[0]) * 0.5 - 0.05, y0 + 1.8, -kd), Vector3(-1, 0, 0),
		Vector3(0, 0, 1.2), Vector3(0, 0.6, 0), 0.9, 3.5, Vector2(0.2, 0.2), 0.7))


func _hk(p: Vector3, n: Vector3) -> float:
	if absf(n.y) > 0.5:
		return 0.0
	return Light.k_at(_hsrcs, p, n)


func fit_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = super.pier_col(p, n)
	var k := _hk(p, n)
	return Light.add(base, k) if k > 0.0005 else base


func bench_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = hall_lit(BENCH_COL, p, n)
	var k := _hk(p, n)
	return Light.add(base, k) if k > 0.0005 else base


func line_col(p: Vector3, n: Vector3) -> Color:
	return hall_lit(Plan.DEEP.lerp(Plan.WALL, 0.6), p, n)


func strip_col(p: Vector3, n: Vector3) -> Color:
	return hall_lit(Plan.DEEP.lerp(Plan.EDGE, 0.32), p, n)


func _flat(col: Color) -> Dictionary:
	return {"all": col, "fog": LIGHT_FOG, "light": 0.0}


# -------------------------------------------------------------------------------------------
# the floor's joints and the edge strip

func _floor_lines() -> void:
	var pl: Array = S.platforms()[0]
	var ya := y0
	var yb := y0 + 0.012
	var lsh := Callable(self, "line_col")
	var jw := 0.08
	var d_edge := S.EDGE_RAIL_D - 0.05
	var x := -30.0
	while x < 31.0:
		sbox(x - jw, x + jw, ya, yb, float(pl[2]), d_edge - 0.45, lsh, 6.0)
		x += 6.0
	# the lighter strip along the track edge, just inside the railing
	sbox(float(pl[0]), float(pl[1]), ya, yb + 0.004, d_edge - 0.45, d_edge, Callable(self, "strip_col"), 6.0)


# -------------------------------------------------------------------------------------------
# fittings

func _lantern(x: float, d: float) -> void:
	var sh := Callable(self, "fit_col")
	var cap := Callable(self, "bench_col")
	sbox(x - 0.55, x + 0.55, y0, y0 + 1.1, d - 0.55, d + 0.55, sh, 1.0)
	sbox(x - 0.42, x + 0.42, y0 + 1.1, y0 + 1.3, d - 0.42, d + 0.42, sh, 1.0)
	sbox(x - 0.1, x + 0.1, y0 + 1.3, y0 + 3.0, d - 0.1, d + 0.1, sh, 1.0)
	sbox(x - 0.34, x + 0.34, y0 + 2.95, y0 + 3.05, d - 0.34, d + 0.34, cap, 1.0)
	sbox(x - 0.38, x + 0.38, y0 + 4.15, y0 + 4.3, d - 0.38, d + 0.38, cap, 1.0)
	sbox(x - 0.16, x + 0.16, y0 + 4.3, y0 + 4.6, d - 0.16, d + 0.16, cap, 1.0)
	# the glowing panes on four faces, brightest low, two thin bars; a dark core behind them
	sbox(x - 0.28, x + 0.28, y0 + 3.05, y0 + 4.15, d - 0.28, d + 0.28, cap, 2.0)
	var h := 0.3
	var ya := y0 + 3.05
	var yb := y0 + 4.15
	var faces := [
		[Vector3(x + h, 0, -(d - h)), Vector3(x + h, 0, -(d + h)), Vector3(1, 0, 0)],
		[Vector3(x - h, 0, -(d + h)), Vector3(x - h, 0, -(d - h)), Vector3(-1, 0, 0)],
		[Vector3(x - h, 0, -(d - h)), Vector3(x + h, 0, -(d - h)), Vector3(0, 0, 1)],
		[Vector3(x + h, 0, -(d + h)), Vector3(x - h, 0, -(d + h)), Vector3(0, 0, -1)],
	]
	for f in faces:
		var a: Vector3 = f[0]
		var e: Vector3 = f[1]
		var n: Vector3 = f[2]
		b.view_origin = (a + e) * 0.5 + n * 100.0 + Vector3(0, y0 + 3.6, 0)
		b.window(a + Vector3(0, ya, 0), e + Vector3(0, ya, 0), e + Vector3(0, yb, 0), a + Vector3(0, yb, 0),
			{"color": AMBER, "cols": 2, "rows": 1, "bar": 0.03, "intensity": 0.95, "bottom_boost": 0.4,
			"top_dim": 0.3, "mullion": 0.1, "fog": LIGHT_FOG})
	_halo(Vector3(x, y0 + 3.6, -d), 1.6, 0.4)


## A halo crossed in two planes (station_hall kit.gd halo), so it reads from the turning camera.
func _halo(pos: Vector3, radius: float, inten: float) -> void:
	var col := AMBER
	col.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.0)
	for pl in [[Vector3(radius, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, radius), Vector3(1, 0, 0)]]:
		var right: Vector3 = pl[0]
		var up := Vector3(0, radius, 0)
		var n: Vector3 = pl[1]
		var qa := pos - right - up
		var qb := pos + right - up
		var qc := pos + right + up
		var qd := pos - right + up
		for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
			b.glowbuf.add_vertex(t[0], n, col, t[3], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[1], n, col, t[4], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[2], n, col, t[5], Vector2.ZERO, cu0)


## A bench along x at (x, d) on the south platform, facing north (the track).
func _bench(x: float, d: float) -> void:
	var sh := Callable(self, "bench_col")
	var x0 := x - S.HALL_BENCH_L * 0.5
	var x1 := x + S.HALL_BENCH_L * 0.5
	sbox(x0, x0 + 0.35, y0, y0 + SEAT_Y, d - 0.3, d + 0.3, sh, 1.0)
	sbox(x1 - 0.35, x1, y0, y0 + SEAT_Y, d - 0.3, d + 0.3, sh, 1.0)
	sbox(x0, x1, y0 + SEAT_Y, y0 + SEAT_Y + 0.1, d - 0.32, d + 0.32, sh, 2.0)
	sbox(x0, x1, y0 + SEAT_Y + 0.1, y0 + SEAT_Y + 0.6, d - 0.4, d - 0.3, sh, 2.0)


## The ticket booth: a dark block, a stepped top, a warm window band (north and west faces).
func _kiosk() -> void:
	var kx: float = S.HALL_KIOSK[0]
	var kd: float = S.HALL_KIOSK[1]
	var ks: Array = S.HALL_KIOSK_SIZE
	var x0: float = kx - float(ks[0]) * 0.5
	var x1: float = kx + float(ks[0]) * 0.5
	var d0: float = kd - float(ks[2]) * 0.5
	var d1: float = kd + float(ks[2]) * 0.5
	var hh: float = ks[1]
	var sh := Callable(self, "fit_col")
	sbox(x0, x1, y0, y0 + hh, d0, d1, sh, 1.2)
	sbox(x0 - 0.15, x1 + 0.15, y0 + hh, y0 + hh + 0.4, d0 - 0.15, d1 + 0.15, sh, 1.2)
	sbox(x0 + 0.8, x1 - 0.8, y0 + hh + 0.4, y0 + hh + 0.9, d0 + 0.5, d1 - 0.5, sh, 1.2)
	sbox(x0 + 1.8, x1 - 1.8, y0 + hh + 0.9, y0 + hh + 1.3, d0 + 1.0, d1 - 1.0, sh, 1.2)
	# a low counter shelf under the windows (north and west)
	sbox(x0 - 0.25, x1 + 0.25, y0 + 0.95, y0 + 1.05, d1, d1 + 0.3, sh, 1.0)
	sbox(x0 - 0.3, x0, y0 + 0.95, y0 + 1.05, d0 - 0.25, d1 + 0.25, sh, 1.0)
	var wy0 := y0 + 1.1
	var wy1 := y0 + 2.5
	var st := {"color": Plan.LIT, "cols": 3, "rows": 1, "bar": 0.012, "intensity": 0.95, "bottom_boost": 0.45,
		"top_dim": 0.35, "mullion": 0.12, "fog": LIGHT_FOG}
	var zn := -(d1 + 0.02)
	b.view_origin = Vector3(kx, y0 + 2.0, zn - 100.0)
	b.window(Vector3(x1 - 0.5, wy0, zn), Vector3(x0 + 0.5, wy0, zn), Vector3(x0 + 0.5, wy1, zn), Vector3(x1 - 0.5, wy1, zn), st)
	var xw := x0 - 0.02
	b.view_origin = Vector3(xw - 100.0, y0 + 2.0, -kd)
	var st2 := st.duplicate()
	st2["cols"] = 1
	b.window(Vector3(xw, wy0, -(d1 - 0.6)), Vector3(xw, wy0, -(d0 + 0.6)), Vector3(xw, wy1, -(d0 + 0.6)), Vector3(xw, wy1, -(d1 - 0.6)), st2)
	# TICKETS over the north window, small
	var zl := -(d1 + 0.03)
	b.view_origin = Vector3(kx, y0 + 3.0, zl - 100.0)
	Letters.emit(b, "TICKETS", Vector3(kx, y0 + 2.85, zl), Vector3(0, 0, -1), 0.32, _flat(Plan.LIT_HOT), {"track": 0.3})
	# the light on the platform in front of the windows (soft, fading out)
	var yy := y0 + 0.016
	var warm := Color(AMBER, 0.2)
	var clear := Color(AMBER, 0.0)
	b.glow_poly(PackedVector3Array([Vector3(x0 + 0.3, yy, -(d1 + 0.05)), Vector3(x1 - 0.3, yy, -(d1 + 0.05)),
		Vector3(x1 + 1.5, yy, -(d1 + 4.0)), Vector3(x0 - 1.5, yy, -(d1 + 4.0))]), [warm, warm, clear, clear], 1.0, LIGHT_FOG)
	b.glow_poly(PackedVector3Array([Vector3(x0 - 0.05, yy, -(d1 - 0.4)), Vector3(x0 - 0.05, yy, -(d0 + 0.4)),
		Vector3(x0 - 3.5, yy, -(d0 - 1.0)), Vector3(x0 - 3.5, yy, -(d1 + 1.0))]), [warm, warm, clear, clear], 1.0, LIGHT_FOG)
	b.view_origin = Vector3(0, y0 + 2.0, 1000.0)


# -------------------------------------------------------------------------------------------
# the clock and the departure board (station_hall/regions/signs.gd)

func _clock() -> void:
	var cx: float = S.HALL_CLOCK[0]
	var cy: float = y0 + float(S.HALL_CLOCK[1])
	var cd: float = S.HALL_CLOCK[2]
	var r := S.HALL_CLOCK_R
	var dark := Callable(self, "case_col")
	b.beam(Vector3(cx, cy + r + 0.4, -cd), Vector3(cx, S.hall_top(), -cd), 0.12, 0.12, _flat(Color("#0d141a")))
	# lifted clear of the board's lid: about 1 m of slim rod shows between them
	var lid: float = y0 + float(S.HALL_BOARD[1]) + S.HALL_BOARD_H + 0.25
	b.beam(Vector3(cx, lid, -cd), Vector3(cx, cy - r - 0.2, -cd), 0.09, 0.09, _flat(Color("#0d141a")))
	sbox(cx - 0.25, cx + 0.25, cy + r - 0.1, cy + r + 0.5, cd - 0.25, cd + 0.25, dark, 1.0)
	var ring := PackedVector2Array()
	var dial := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		ring.append(Vector2(cx + cos(a) * (r + 0.22), cy + sin(a) * (r + 0.22)))
		dial.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	b.prism_z(ring, cd - 0.3, cd + 0.3, dark)
	# a lit dial on both faces (south: toward the gate; north: toward the track)
	for sz in [1.0, -1.0]:
		var zf: float = -cd + sz * 0.31
		var pts := PackedVector3Array()
		for q in dial:
			pts.append(Vector3(q.x, q.y, zf))
		var dsh := func(p: Vector3, _n: Vector3) -> Color:
			var t: float = Vector2(p.x - cx, p.y - cy).length() / r
			return DIAL.lerp(DIAL.darkened(0.18), t * t)
		b.poly(pts, dsh, Vector3(0, 0, sz))
		var zm: float = zf + sz * 0.02
		for h in 12:
			var a2 := TAU * float(h) / 12.0
			var long: float = 0.36 if h % 3 == 0 else 0.2
			var p0 := Vector2(sin(a2) * (r - 0.15 - long), cos(a2) * (r - 0.15 - long))
			var p1 := Vector2(sin(a2) * (r - 0.15), cos(a2) * (r - 0.15))
			_hand(zm, cx, cy, p0, p1, 0.09 if h % 3 == 0 else 0.055, sz)
		# the hour and minute hands: the actor station/actors/clock.gd (they turn with the game clock)
	_halo(Vector3(cx, cy, -cd), r * 2.0, 0.2)


## A hand / tick on a dial facing sz (+1 south, -1 north) at plane z: dial coordinates (u right as
## seen from the front, v up). Seen from the north the dial is mirrored so it still reads clockwise.
func _hand(z: float, cx: float, cy: float, p0: Vector2, p1: Vector2, w: float, sz: float) -> void:
	var dirv := (p1 - p0).normalized()
	var nrm := Vector2(-dirv.y, dirv.x) * w * 0.5
	var q := [p0 - nrm, p1 - nrm, p1 + nrm, p0 + nrm]
	var pts := PackedVector3Array()
	for v in q:
		pts.append(Vector3(cx + sz * v.x, cy + v.y, z))
	b.poly(pts, _flat(MARK), Vector3(0, 0, sz))


## The board's face plane z (it faces SOUTH, toward the gate: z = -d grows southward).
static func board_face_z() -> float:
	return -float(S.HALL_BOARD[2]) + 0.31


static func board_line_y(i: int) -> float:
	var top: float = S.plat_y() + float(S.HALL_BOARD[1]) + S.HALL_BOARD_H - 0.35
	return top - float(i) * LINE * PITCH - 6.5 * PITCH


## Facing south the reading runs toward +x: the first column at the west end.
static func board_left_x() -> float:
	return float(S.HALL_BOARD[0]) - S.HALL_BOARD_W * 0.5 + 0.45


static func board_cols() -> int:
	return int(floor((S.HALL_BOARD_W - 0.9) / PITCH))


## The board's and the clock's casing: flat dark slate (#151c20), outside the hall light and the
## lanterns' (a warm wash on it read as a brown cabinet); light only on its painted rims.
func case_col(_p: Vector3, _n: Vector3) -> Color:
	return BENCH_COL


## A thin lighter rim round a rectangle on a face plane z (normal sz): the casing's lit edges.
func _rim(x0: float, x1: float, ya: float, yb: float, z: float, sz: float, t: float) -> void:
	var col := _flat(RIM)
	var n := Vector3(0, 0, sz)
	for r in [[x0, x1, yb - t, yb], [x0, x1, ya, ya + t], [x0, x0 + t, ya, yb], [x1 - t, x1, ya, yb]]:
		b.poly(PackedVector3Array([Vector3(r[0], r[2], z), Vector3(r[1], r[2], z), Vector3(r[1], r[3], z),
			Vector3(r[0], r[3], z)]), col, n)


func _board() -> void:
	var x: float = S.HALL_BOARD[0]
	var by: float = y0 + float(S.HALL_BOARD[1])
	var d: float = S.HALL_BOARD[2]
	var w := S.HALL_BOARD_W
	var h := S.HALL_BOARD_H
	var dark := Callable(self, "case_col")
	sbox(x - w * 0.5, x + w * 0.5, by, by + h, d - 0.3, d + 0.3, dark, 50.0)
	sbox(x - w * 0.5 - 0.15, x + w * 0.5 + 0.15, by + h, by + h + 0.25, d - 0.4, d + 0.4, dark, 50.0)
	sbox(x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, by - 0.12, by, d - 0.35, d + 0.35, dark, 50.0)
	# two dark posts down to the platform
	for e in [-1.0, 1.0]:
		var xl: float = x + e * (w * 0.5 - 0.6)
		sbox(xl - 0.12, xl + 0.12, y0, by - 0.12, d - 0.12, d + 0.12, dark, 50.0)
		sbox(xl - 0.3, xl + 0.3, y0, y0 + 0.15, d - 0.3, d + 0.3, dark, 50.0)
	# TWO FACES: south toward the gate (the moving bottom line: station/actors/board.gd), north
	# toward the track (the same lines, its bottom line still)
	for sz in [1.0, -1.0]:
		var zf: float = -d + sz * 0.31
		var face := [Vector3(x - w * 0.5 + 0.15, by + 0.15, zf), Vector3(x + w * 0.5 - 0.15, by + 0.15, zf),
			Vector3(x + w * 0.5 - 0.15, by + h - 0.15, zf), Vector3(x - w * 0.5 + 0.15, by + h - 0.15, zf)]
		b.poly(PackedVector3Array(face), _flat(Color("#0b1115")), Vector3(0, 0, sz))
		_rim(x - w * 0.5, x + w * 0.5, by, by + h, zf - sz * 0.005, sz, 0.05)
		_rim(x - w * 0.5 - 0.15, x + w * 0.5 + 0.15, by + h, by + h + 0.25, -d + sz * 0.405, sz, 0.04)
		var n := Vector3(0, 0, sz)
		var left: float = board_left_x() if sz > 0.0 else x + w * 0.5 - 0.45
		var lines: Array = S.HALL_LINES.duplicate()
		if sz < 0.0:
			lines.append(NORTH_LINE)
		for i in lines.size():
			var txt: String = lines[i]
			if i > 0 and i < S.HALL_LINES.size():
				txt = " ".repeat(String(S.HALL_LINES[i]).length())   # the departures: unlit here, lit by the actor
			var anchor := Vector3(left, board_line_y(i), zf + sz * 0.01)
			var opts := {"off": DOT_OFF, "align": "left"}
			if i == 0:
				anchor = Vector3(x, board_line_y(i), zf + sz * 0.01)
				opts["align"] = "center"
			Letters.dots(b, txt, anchor, n, PITCH, _flat(DOT_ON if i > 0 else DOT_ON.darkened(0.15)), opts)
		_halo(Vector3(x, by + h * 0.55, zf + sz * 0.3), w * 0.5, 0.05)
