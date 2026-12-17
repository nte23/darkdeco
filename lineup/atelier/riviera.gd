extends RefCounted
## RIVIERA · Duplex apartments above a porte-cochère, a penthouse dining room
## and an illuminated shell above the sign. The curved ends follow one family
## of quarter-circles through the bays, projecting balconies and roof salons.
## All vertical dimensions here are measured from the L4 doorstep.

const City = preload("res://openworld/plan.gd")
const S = preload("res://blank/plan.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
const EDGE := Color("#405964")
const GLASS := Color("#0c171c")
const SEGS := 8
const SOUTH := Vector3.BACK
const UP := Vector3.UP
const EAST := Vector3.RIGHT

var b
var street: float
var bottom: float
var ramp: Array


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	street = City.layer_y(3)
	bottom = City.ground_y() - street
	ramp = [[bottom, -0.5], [-80, -0.12], [0, 0.13], [126, 0.5], [202, 0.8]]
	_foundation()
	_lobby()
	_suites()
	_penthouse()


func _stone(p: Vector3, n: Vector3, tone: Color) -> Color:
	if absf(n.y) > 0.6:
		return S.DEEP
	return Light.stone(tone.lerp(S.WALL_X, 0.17 * absf(n.x)), n, p.y - street, ramp, 1.0, 0.39)


func _block(x: float, z: float, w: float, d: float, lo: float, hi: float, tone: Color) -> void:
	b.box(Vector3(x - w, street + lo, z - d), Vector3(x + w, street + hi, z + d), _stone.bind(tone))


## Start on the east tangent and wind around the south face towards the west.
func _rim(w: float, d: float, r: float, h: float, cx := 0.0, cz := 0.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for q in 4:
		var x := cx + (w - r) * (1 if q == 0 or q == 3 else -1)
		var z := cz + (d - r) * (1 if q < 2 else -1)
		for j in SEGS + 1:
			var a := PI * 0.5 * (q + float(j) / SEGS)
			pts.append(Vector3(x + r * cos(a), street + h, z + r * sin(a)))
	return pts


func _drum(w: float, d: float, r: float, lo: float, hi: float, tone: Color, cx := 0.0, cz := 0.0) -> void:
	b.loft(_rim(w, d, r, hi, cx, cz), _rim(w, d, r, lo, cx, cz), _stone.bind(tone))


## Three lines of light sweep up into the ends of the ornament. The small
## wings on the penthouse name and the large ones at the entry use one cut.
func _wings(inner: float, y: float, z: float, size: float) -> void:
	for side: float in [-1, 1]:
		for i in 3:
			var start := Vector2(side * inner, street + y + i * 0.21 * size)
			var shape := PackedVector2Array()
			var w := 0.58 + 0.21 * i
			for point: Vector2 in [Vector2.ZERO, Vector2(w - 0.13, 0.08), Vector2(w, 0.22),
					Vector2(0, 0.10)]:
				shape.append(start + Vector2(point.x * side, point.y) * size)
			b.prism_z(shape, -z - 0.10, -z, S.LIT_HOT)
		var centre := Vector3((inner + size * 0.36) * side, street + y + 0.29 * size, z + 0.24)
		b.glow(centre, size * 0.89, S.LIT, 0.22, 2.3, 1.0, 1.0, 0.69)


## A narrow strip follows the same chords as the stone beneath it. The
## additive return is clipped to the fascia on each side of the light.
func _ribbon(rim: PackedVector3Array, drop: float, thickness: float, corners_only: bool) -> void:
	for i in rim.size():
		if corners_only and i % (SEGS + 1) == SEGS:
			continue
		var a := rim[i]
		var c := rim[(i + 1) % rim.size()]
		var n := (a - c).cross(UP).normalized()
		var src := Paint.segment(a + n * 0.18, c + n * 0.18, 2.6, 0.32, S.LIT)
		Paint.spill(b, a - UP * drop, c - a, UP * 2 * drop, 2, 6, n, [src], 0.034)
		b.beam(a + n * 0.04, c + n * 0.04, 0.09, thickness, S.LIT)


## The uninterrupted parapet follows the outer edge, including the returns.
## The salon gets open rails above a solid kerb. The lower apartments get
## alternating solid windscreens and rails capped in pale metal.
func _balcony(w: float, d: float, r: float, h: float, cx := 0.0, cz := 0.0) -> void:
	_drum(w - 0.6, d - 0.6, r - 0.6, h - 1.5, h - 0.52, S.DEEP, cx, cz)
	_drum(w, d, r, h - 0.52, h, S.PIER, cx, cz)
	var rim := _rim(w - 0.23, d - 0.23, r - 0.23, h, cx, cz)
	var open := h == 45 or h == 93 or h == 142
	if h == 24 or h == 93 or h == 142:
		_ribbon(_rim(w, d, r, h - 0.26, cx, cz), 0.255, 0.13, true)
	if open:
		var rail := PackedVector3Array()
		for p in rim:
			rail.append(p + UP * 0.45)
		rail.append(rail[0])
		b.railing(rail, _stone.bind(Color("#66828c")),
			{"height": 1.05, "rail_h": 0.15, "rail_w": 0.16, "spacing": 2.6, "post_w": 0.13})
	var height := 0.45 if open else 1.22
	for i in rim.size():
		var a := rim[i]
		var c := rim[(i + 1) % rim.size()]
		# Extend just past each chord so the chamfer tips meet.
		var e := (c - a).normalized() * 0.035
		b.beam(a - e + UP * height * 0.5, c + e + UP * height * 0.5, 0.46, height, _stone.bind(S.PIER))
		b.beam(a - e + UP * height, c + e + UP * height, 0.52, 0.18, _stone.bind(EDGE))


## A vertical pane on either a flat reveal or one facet of the curved glazing.
## A close pair of gradients above and below each lit bay continue onto the spandrels.
func _pane(a: Vector3, c: Vector3, h: float, lit: bool, bars := 2, rows := 1, col := S.LIT) -> void:
	var right := c - a
	var n := right.cross(UP).normalized()
	var p := a + n * (0.10 if lit else 0.055)
	var u := UP * h
	b.view_origin = p + n * 1000.0
	# Flush smoked-glass returns behind the panes. At grazing angles a
	# single floating quad would expose the inside of the neighbouring bay.
	var seat := p - n * (0.015 if lit else 0.0)
	b.beam(seat + u * 0.5 - n * 0.07, seat + u * 0.5 - n * 0.07 + right, 0.14, h, _stone.bind(GLASS))
	if not lit:
		return
	b.window(p, p + right, p + right + u, p + u, {"color": col, "bottom_boost": 0.22, "top_dim": 0.27,
		"cols": bars, "rows": rows, "bar": 0.019, "frame": 0.014})
	for end: int in [0, 1]:
		var sill := a + u * end
		var src := Paint.segment(sill + n * 0.44, sill + right + n * 0.44, 4.0, 0.31, col)
		Paint.spill(b, sill, right, UP * (1.45 if end else -1.45), 3, 5, n, [src], 0.095)


func _slot(n: Vector3, dist: float, offset: float, w: float, h0: float, h1: float,
		lit := true, bars := 2, rows := 2, col := S.LIT) -> void:
	var right := UP.cross(n)
	var a := n * dist + right * (offset - w * 0.5) + UP * (street + h0)
	_pane(a, a + right * w, h1 - h0, lit, bars, rows, col)


func _foundation() -> void:
	# Splayed socket bounded by four compound pilasters. Three light runs at the
	# lift stops break up the full-height dark channels under the street.
	b.loft(_rim(38, 27, 11, -246), _rim(48, 37, 17, bottom), _stone.bind(S.WALL))
	_drum(38, 27, 11, -246, -56, S.WALL)
	b.loft(_rim(45, 33, 14, -5), _rim(38, 27, 11, -56), _stone.bind(S.PIER))
	_drum(46, 34, 15, -5, -0.75, S.WALL)
	_drum(44, 32, 15, -0.75, 0, S.WALL)
	for s: float in [-1, 1]:
		for t: float in [-1, 1]:
			_drum(6.6, 6.6, 4.1, bottom, -33, S.PIER, s * 31, t * 21)
		for wall: Vector3 in [SOUTH * s, EAST * s]:
			var face := 27.0 if wall.z else 38.0
			for i in range(-1, 2):
				var u := i * 10.0
				var root := wall * (face + 1.3) + UP.cross(wall) * u
				_drum(2.6, 2.6, 1.2, bottom, -18 - 17 * absi(i), S.PIER, root.x, root.z)
				_slot(wall, face + 3.9, u, 1.6, -343, -53, false)
				if i == 0:
					_slot(wall, face + 3.9, u, 1.24, -98, -65, true, 1, 4)
				elif i == -1:
					_slot(wall, face + 3.9, u, 1.24, -238, -214, true, 1, 3)
	_drum(42, 31, 14, -48, -44, S.DEEP)
	_drum(42.4, 31.4, 14.4, -45.4, -44, EDGE)


func _lobby() -> void:
	_drum(44, 32, 15, 0, 24, S.WALL)
	# Tall blind fins around each corner, one gold inset in each pair.
	for s: float in [-1, 1]:
		for q: float in [-1, 1]:
			_drum(3.4, 3.4, 2.3, -15.0, 31.0, S.PIER, s * 24, q * 31)
			_drum(3.2, 3.2, 2.0, -26.0, 25.0, S.PIER, s * 16, q * 31)
			_slot(q * SOUTH, 34.4, q * s * 24, 1.0, 3.3, 17.5, true, 1, 1)
			var lamp := Vector3(s * 24, street + 3.3, q * 34.8)
			Paint.spill(b, lamp - EAST - q * SOUTH * 0.4 - UP * 2.0, EAST * 2.0, UP * 18.2,
				10, 13, q * SOUTH, [Paint.segment(lamp, lamp + UP * 14.2, 4.0, 0.34, S.LIT)], 0.035)
			_slot(s * EAST, 44, q * 9.0, 3.0, 1.2, 20, q > 0, 2, 3)
		_slot(-SOUTH, 32, s * 5.2, 4.3, 5, 18.5, s < 0, 3, 2)
	# The landing projects from the wall. The two returns meet the wall
	# at z=32, following only the exposed part of its rounded perimeter.
	_drum(14, 8, 5, -2.0, 0, S.PIER, 0, 36)
	var ring := _rim(13.91, 7.91, 4.91, 0, 0, 36)
	var edge := PackedVector3Array([Vector3(13.91, street, 32)])
	edge.append_array(ring.slice(0, 2 * (SEGS + 1)))
	edge.append(Vector3(-13.91, street, 32))
	b.railing(edge, _stone.bind(EDGE), {"height": 1.15, "spacing": 1.85, "rail_h": 0.09, "post_w": 0.09})
	# A pair of bright door leaves flanked by side lights, below a swept canopy.
	_block(0, 32.27, 8.3, 0.3, 0, 17.5, S.DEEP)
	_slot(SOUTH, 32.57, 0.0, 3.8, 0.04, 4.75, true, 2, 1, S.LIT_HOT)
	for s: float in [-1, 1]:
		_slot(SOUTH, 32.57, 4.7 * s, 4.4, 0.48, 4.75, true, 3, 1)
		_block(8.9 * s, 32.39, 0.56, 1.2, 0, 20.5, EDGE)
		_block(10.47 * s, 32.32, 0.73, 1.7, 0, 18, S.PIER)
		_block(11.9 * s, 32.33, 0.5, 1.36, 0, 15.5, S.PIER)
		_slot(SOUTH, 34.02, 10.47 * s, 0.56, 1.6, 16.3, true, 1, 1, S.LIT_HOT)
		_block(16.75 * s, 33.25, 4.65, 1.36, 7.5, 14.6, S.DEEP)
		_block(16.75 * s, 34.65, 4.75, 0.32, 14.4, 14.75, EDGE)
		_block(16.75 * s, 34.65, 4.75, 0.32, 7.4, 7.75, EDGE)
	_wings(12.95, 8.53, 34.65, 7.75)
	_drum(11.5, 5, 3, 5.2, 6.36, S.PIER, 0, 36)
	_drum(11.56, 5.06, 3.06, 5.78, 5.97, EDGE, 0, 36)
	for line: float in [5.47, 6.13]:
		_ribbon(_rim(11.5, 5, 3, line, 0, 36), 0.20, 0.11, false)
	var source := Paint.segment(Vector3(-5.3, street + 2.1, 33), Vector3(5.3, street + 2.1, 33), 13, 0.64, S.LIT)
	Paint.spill(b, Vector3(-11, street, 32), EAST * 22, SOUTH * 11.9, 24, 18, UP, [source], 0.028)
	Paint.spill(b, Vector3(-8.1, street + 5.2, 32.8), EAST * 16.2, SOUTH * 7.8, 18, 12, -UP, [source], 0.025)
	_shell(7.5, 32.57, 0.87)
	_name(18.9, 32, 2.52, SOUTH)
	_balcony(46.2, 34.2, 17.2, 24)


## The shell mark is a sunrise over three receding wave strokes.
func _shell(h: float, z: float, scale: float) -> void:
	var o := Vector3(0, street + h, z + 0.13)
	var src := Paint.point(o + SOUTH * 0.8 + UP * 3 * scale, 10.0 * scale, 0.4, S.LIT)
	b.glow(o + UP * 2.7 * scale, 11 * scale, S.LIT, 0.38, 2.35)
	Paint.spill(b, o - SOUTH * 0.09 - EAST * 9.3 * scale, EAST * 18.6 * scale, UP * 11 * scale,
		24, 14, SOUTH, [src], 0.02)
	for i in range(-5, 6):
		var a := i * PI / 10.6
		var v := Vector2(sin(a), cos(a))
		var t := Vector2(-v.y, v.x)
		var centre := Vector2(o.x, o.y + 1.85 * scale)
		var r := 8.7 - 0.68 * absi(i)
		var shape := PackedVector2Array()
		for q: Vector2 in [v * 1.42 - t * 0.06, v * r - t * 0.28, v * r + t * 0.28, v * 1.42 + t * 0.06]:
			shape.append(centre + q * scale)
		b.prism_z(shape, -o.z - 0.09, -o.z, S.LIT_HOT)
	for i in 3:
		var w := (3.3 + i * 1.79) * scale
		b.box(o + Vector3(-w, 0.56 * i * scale, 0), o + Vector3(w, (0.56 * i + 0.26) * scale, 0.09), S.LIT)


func _name(h: float, z: float, size: float, n: Vector3) -> void:
	var anchor := UP * (street + h) + n * (z + 0.11)
	var right := UP.cross(n)
	var opts := {"stroke": 0.115, "track": 0.33, "depth": 0.13, "side": S.PIER}
	var width := Letters.width("RIVIERA", size, opts)
	Letters.emit(b, "RIVIERA", anchor, n, size, S.LIT_HOT, opts)
	var base := anchor + UP * (size * 0.5) + n * 0.85
	var half := width * 0.44
	var src := Paint.segment(base - right * half, base + right * half, size * 1.8, 0.20, S.LIT)
	Paint.spill(b, anchor - right * width * 0.64 - UP * size - n * 0.08,
		right * width * 1.28, UP * size * 3.0, 25, 12, n, [src], 0.018)


func _suites() -> void:
	# Two upper setbacks. A blade of three ribs rises past the balcony lines
	# while smoked corner windows turn each curved end of the residence.
	_drum(40, 27, 16, 24, 93, S.WALL)
	_drum(36, 24, 14, 93, 125, S.WALL)
	_drum(32, 21, 12, 125, 141, S.WALL)
	for level in 5:
		var low: int = [24, 45, 70, 93, 109][level]
		var high: int = [45, 70, 93, 109, 125][level]
		var w := 40.0 if level < 3 else 36.0
		var d := 27.0 if level < 3 else 24.0
		var r := 16.0 if level < 3 else 14.0
		_balcony(w + 3.9, d + 3.9, r + 3.9, high)
		var arc := _rim(w, d, r, low + 3.5)
		for q in 4:
			# One inhabited end on the second and fifth tiers.
			var lounge := (level == 1 and q == 1) or (level == 4 and q == 3)
			for i in SEGS:
				var k := q * (SEGS + 1) + i
				var a := arc[k]
				var c := arc[k + 1]
				var margin := (c - a).normalized() * 0.19
				_pane(c - margin, a + margin, high - low - 7.1, lounge and i > 0 and i < 4, 1, 2)
		for n: Vector3 in [SOUTH, -SOUTH]:
			for side: int in [-1, 1]:
				var lit := (side == 1 and level == 2) or (side == -1 and level == 4)
				for i in 2:
					_slot(n, d, side * (13.5 + 6.0 * i), 3.4, low + 3, high - 4.2, lit and i == 0, 2, 2)
		for n: Vector3 in [EAST, -EAST]:
			for side: int in [-1, 1]:
				_slot(n, w, side * 4.9, 3.4, low + 3, high - 4.2, side == 1 and level == 0, 2, 3)
	# Lift shafts behind polished cool metal fins.
	for s: float in [-1, 1]:
		_block(0, 27.5 * s, 9.6, 4.0, 21.8, 126.0, S.WALL_X)
		_block(0, 31.55 * s, 5.3, 0.43, 26, 123, S.DEEP)
		for i in range(-2, 3):
			var x := i * 3.8
			var offset := 33.25 - absi(i) * 0.57
			_block(x, (offset - 1.0) * s, 1.06, 1.0, 21.6, 130.0 - 4.0 * absi(i), S.PIER)
			_block(x, offset * s, 0.24, 0.13, 26, 129 - 4 * absi(i), EDGE)
		_slot(s * SOUTH, 31.98, 1.9, 1.35, 91, 109, true, 1, 3)
		_slot(s * SOUTH, 31.98, -1.9, 1.35, 57, 82, true, 1, 4)
		# A deep centre keel carries the stepped ends of the side balconies.
		_block(s * 39, 0, 5.7, 2.4, 17, 100, S.PIER)
		_block(s * 44.8, 0, 0.27, 0.42, 17, 98, EDGE)
		_block(s * 36, 0, 4.8, 2.4, 100, 129, S.PIER)
		_block(s * 40.8, 0, 0.27, 0.42, 100, 127, EDGE)


func _penthouse() -> void:
	# The lettering stands on a curved visor that spans the upper setback.
	_drum(35, 25, 9, 126.3, 140.6, S.DEEP)
	_drum(35.55, 25.55, 9.55, 127.5, 128.0, EDGE)
	_drum(35.55, 25.55, 9.55, 138.9, 139.45, EDGE)
	for n: Vector3 in [SOUTH, -SOUTH]:
		_name(129.9, 25, 7.15, n)
	_wings(22.0, 132, 25.04, 3.85)
	_balcony(35.5, 25.5, 10.5, 142)
	_drum(27, 17, 11, 142, 160, S.WALL_X)
	var rim := _rim(27, 17, 11, 145)
	for q in 4:
		for i in SEGS:
			var k := q * (SEGS + 1) + i
			var a := rim[k]
			var c := rim[k + 1]
			var margin := (c - a).normalized() * 0.085
			_pane(c - margin, a + margin, 11.6, (q == 0 or q == 2) and i < 6, 1, 1, S.LIT_HOT)
	for s: float in [-1, 1]:
		_slot(EAST * s, 27, 0, 8.3, 145, 156.6, false)
		_slot(SOUTH * s, 17, 0, 21.4, 145, 156.6, false)
		_slot(SOUTH * s, 17, -8.55, 4.25, 145, 156.6, s < 0, 2, 1)
		for x: float in [-11.4, -5.7, 0.0, 5.7, 11.4]:
			_block(x, s * 17.12, 0.49, 0.57, 142, 159.2, S.PIER)
	_drum(29.5, 19.5, 13.5, 159, 161, S.PIER)
	_ribbon(_rim(29.5, 19.5, 13.5, 159.82), 0.78, 0.26, true)
	_drum(29.6, 19.6, 13.6, 160.65, 161.3, EDGE)
	# A curved crest above the roof salon, winged steps at its sides.
	_drum(21, 13, 7, 161.3, 168.0, S.WALL_X)
	_drum(17, 12, 6, 168, 183.5, S.PIER)
	_block(0, 11.8, 10.2, 1.0, 166, 182.3, S.DEEP)
	_shell(168.6, 12.8, 1.18)
	_drum(10, 9, 5, 183.5, 187.4, S.PIER)
	_drum(6.6, 6.6, 5, 187.4, 199.6, S.WALL)
	_drum(6.95, 6.95, 5.35, 199.6, 200.6, EDGE)
	_drum(5, 5, 4, 200.6, 202, S.PIER)
	for s: float in [-1, 1]:
		for i in 3:
			var x := (12.2 + i * 3.8) * s
			_drum(1.59, 13.45, 1.3, 161.3, 186 - i * 5, S.PIER, x)
			_block(x, 13.45, 0.29, 0.19, 162, 185 - i * 5, EDGE)
			_slot(SOUTH, 13.64, x, 0.48, 166, 183.5 - i * 5, true, 1, 1)
		for n: Vector3 in [SOUTH * s, EAST * s]:
			_slot(n, 6.6, 0, 3.04, 188.85, 198.1, true, 3, 1, S.LIT_HOT)
		_slot(-SOUTH, 12.0, s * 4.12, 2.3, 171, 180, true, 2, 1)
		_slot(EAST * s, 17, 0, 5.6, 170, 179, false)
