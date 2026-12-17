extends RefCounted
## MERCURY • broadcast house. Heights are relative to the L4 entrance.
## A winged diamond in the portal grille repeats at the four transmitter faces.
## Four faceted buttresses carry the studios down to the canyon floor.

const Plan = preload("res://openworld/plan.gd")
const Stone = preload("res://blank/plan.gd")
const Paint = preload("res://tower/paint.gd")
const FACES := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
const TRIM := Color("#4c646d")
const SLOT := Color("#0c171e")
const GLASS := Color("#17252c")
const HOT := Stone.LIT_HOT
const TIP := 408.0

var b
var street: float
var normal := Vector3.BACK
var right := Vector3.RIGHT


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	street = Plan.layer_y(3)
	var foot := Plan.ground_y() - street
	# Half widths exclude the projecting flutes. Narrow the foundations at
	# the two lower service floors, then step back above the broadcast hall.
	_tier(foot, -350, 47, 6, 5, 0)
	_tier(-350, -139, 44, 5, 5, 1)
	_tier(-139, -2, 42, 4, 5, 2)
	_block(-2, 0, 46, 5, _pier)
	_block(0, 53, 40, 4, _wall)
	_block(51, 53, 41, 4.5, _pier)
	for face in FACES:
		_face(face)
		_portal()
	_tier(53, 78, 35, 3.5, 5, 3)
	_tier(78, 102, 30, 3.0, 4, 4)
	_tier(102, 239, 24, 2.4, 4, 5)
	_tier(239, 264, 21, 2.2, 3, 6)
	_tier(264, 284, 17.5, 2, 3, 7)
	_crown()
	_aerial()


func _wall(p: Vector3, n: Vector3) -> Color:
	return Stone.stone_col(Stone.wall_base(n), p, n)


func _pier(p: Vector3, n: Vector3) -> Color:
	return Stone.stone_col(Stone.PIER, p, n)


func _trim(p: Vector3, n: Vector3) -> Color:
	return Stone.stone_col(TRIM, p, n)


func _face(n: Vector3) -> void:
	normal = n
	right = Vector3.UP.cross(n)
	b.view_origin = normal * 1000.0 + Vector3.UP * street


func _at(s: float, y: float, o: float) -> Vector3:
	return right * s + Vector3.UP * (street + y) + normal * o


func _box(s: float, w: float, low: float, high: float, back: float, front: float, shade) -> void:
	b.box(_at(s - w * 0.5, low, back), _at(s + w * 0.5, high, front), shade)


## Octagonal plans keep the long corner facets visible from the street.
func _cap(y: float, r: float, cut: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for n in FACES:
		var mid: Vector3 = Vector3.UP * (street + y) + n * r
		var edge := Vector3.UP.cross(n) * (r - cut)
		pts.append(mid - edge)
		pts.append(mid + edge)
	return pts


func _block(low: float, high: float, r: float, cut: float, shade) -> void:
	b.loft(_cap(low, r, cut), _cap(high, r, cut), shade)


## Closed relief cast against the current facade.
func _relief(points: Array, back: float, front: float, shade) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for p: Vector2 in points:
		a.append(_at(p.x, p.y, back))
		c.append(_at(p.x, p.y, front))
	b.loft(a, c, shade)


func _spill(a: Vector3, c: Vector3, reach: float, intensity: float) -> void:
	var mid := (a + c) * 0.5
	var w := absf(right.dot(a - c)) + 2.0 * reach
	var h := absf(a.y - c.y) + 2.0 * reach
	var emitter := Paint.segment(a + normal * 0.45, c + normal * 0.45, reach, intensity, Stone.LIT)
	Paint.spill(b, mid - right * (w * 0.5) - Vector3.UP * (h * 0.5), right * w, Vector3.UP * h,
		12, 12, normal, [emitter], 0.04)


func _light(s: float, w: float, low: float, high: float, o: float, strength: float, panes := 1) -> void:
	var a := _at(s - w * 0.5, low, o + 0.08)
	var c := a + right * w
	var up := Vector3.UP * (high - low)
	b.window(a, c, c + up, a + up, {"cols": panes, "rows": maxi(1, roundi((high - low) / 5.0)),
		"bar": 0.019, "color": HOT, "intensity": strength, "bottom_boost": 0.25, "top_dim": 0.34})
	_spill(_at(s, low, o), _at(s, high, o), maxf(w * 1.55, 2.1), strength * 0.4)


## Vary the width of the flutes together with the depth of each setback.
func _tier(low: float, high: float, r: float, cut: float, pairs: int, index: int) -> void:
	_block(low, high, r, cut, _wall)
	var pitch := (r - cut - 1.2) / pairs
	var relief := minf(2.4, pitch * 0.34)
	var span := high - low
	var sill := low + minf(span * 0.17, 7.0)
	var head := high - minf(span * 0.15, 7.0)
	_block(high - 1.6, high, r + 0.55, cut, _pier)
	for side in 4:
		_face(FACES[side])
		for i in range(-pairs, pairs + 1):
			var s := i * pitch
			var edge := absi(i) == pairs
			var w := pitch * (0.51 if edge or i == 0 else 0.34)
			var o := r + relief * (1.0 if edge else 0.66)
			var top := high + (2.4 if edge else 0.0)
			_box(s, w, low, top, r - 0.4, o, _pier)
			_box(s, w * 0.23, low + 0.4, top - 0.55, o - 0.18, o + 0.26, _trim)
			if i == pairs:
				continue
			var axis := s + pitch * 0.5
			var width := pitch * 0.41
			_box(axis, width, sill, head, r - 0.18, r + 0.12, SLOT)
			_box(axis, width * 0.78, sill + 0.65, head - 0.65, r + 0.06, r + 0.19, GLASS)
			# Keep the studio lights in small groups with long dark sections.
			var channel := posmod(i + side * 3 + index * 5, pairs * 2)
			if channel == 0 or (span > 110 and channel in [1, pairs + 1]):
				if index >= 6:
					continue # glazed aerial fins take over from the offices here
				var centre := lerpf(sill, head, [0.29, 0.67, 0.49, 0.84][posmod(index + side + channel, 4)])
				var length := minf(0.25 * (head - sill), 11 + 2 * channel)
				_light(axis, width * 0.72, centre - length * 0.5, centre + length * 0.5,
					r + 0.19, 0.64 if index >= 3 else 0.39)
		if index == 4:
			_chevrons(81, 32.65, 0.83)
		if index == 5:
			_chevrons(210, 26.2, 1.18)
		if index == 6:
			for sign_x: float in [-1, 1]:
				_fin(sign_x * 16.8, 240, 260, 23.8, 0.76)
				_fin(sign_x * 12.5, 245, 266, 24.0, 0.87)
				_fin(sign_x * 8.2, 250, 271, 24.2, 0.96)
		if index == 7:
			for k in range(-2, 3):
				_fin(k * 3.5, 264, 288 - absi(k) * 4.2, 20.25, 1.0)
		# Sharp upward chevrons cap the long flutes at the two main landings.
		if index in [1, 2, 5]:
			for sign_x: float in [-1, 1]:
				for j in 3:
					var centre := sign_x * (r - cut - 1.2)
					var tip := high - 0.9 - j * 3.5
					_relief([Vector2(centre, tip), Vector2(centre + 2.1, tip - 4.8),
						Vector2(centre, tip - 3.0), Vector2(centre - 2.1, tip - 4.8)],
						r + relief - 0.1, r + relief + 0.42, _trim)


## Inset opal blades climb in pairs to the aerial. The raised sides frame a
## recessed strip, and the painted spill follows the full height of the blade.
func _fin(x: float, y0: float, y1: float, o: float, intensity: float) -> void:
	_relief([Vector2(x - 1.7, y0), Vector2(x, y0 - 4.0), Vector2(x + 1.7, y0),
		Vector2(x + 1.7, y1 - 4), Vector2(x, y1), Vector2(x - 1.7, y1 - 4)],
		o - 3.6, o, _trim)
	_box(x, 2.65, y0, y1 - 4.0, o - 0.18, o + 0.08, SLOT)
	_light(x, 1.57, y0 + 0.4, y1 - 4.6, o + 0.08, intensity)
	_spill(_at(x, y0, o + 0.19), _at(x, y1 - 5, o + 0.19), 6.3, intensity * 0.33)


## A series of swept arrowheads is set proud of the fluted drum at each
## change in office width. The upper pair carries the light of the keystone.
func _chevrons(y: float, o: float, scale: float) -> void:
	for i in 3:
		var tip := y + i * 4.1 * scale
		var reach := (9.4 + i * 3.4) * scale
		var top := tip + 10.1 * scale
		_relief([Vector2(-reach, top), Vector2(0, tip), Vector2(reach, top),
			Vector2(reach - 2 * scale, top - 4.7 * scale), Vector2(0, tip - 2.3 * scale),
			Vector2(-reach + 2 * scale, top - 4.7 * scale)], o - 2.8, o, _trim)
		if i == 2:
			for s: float in [-1, 1]:
				var a := _at(0, tip - 0.5 * scale, o)
				var c := _at(s * reach, top - 0.5 * scale, o)
				b.beam(a, c, 0.46, 0.81 * scale, HOT)
				_spill(a, c, 4.5 * scale, 0.65)
	var mid := y + 13.8 * scale
	_relief([Vector2(0, mid - 7 * scale), Vector2(2.7 * scale, mid),
		Vector2(0, mid + 7 * scale), Vector2(-2.7 * scale, mid)], o - 2.8, o + 0.38, _trim)
	_relief([Vector2(0, mid - 4.5 * scale), Vector2(1.43 * scale, mid),
		Vector2(0, mid + 4.5 * scale), Vector2(-1.43 * scale, mid)], o + 0.3, o + 0.56, HOT)
	_spill(_at(0, mid - 2, o + 0.6), _at(0, mid + 2, o + 0.6), 7.5, 0.68)


## The emblem is a faceted diamond between swept, tapering wings.
func _wings(y: float, o: float, scale: float) -> void:
	for mirror: float in [-1, 1]:
		for i in 4:
			var start := (1.1 + i * 0.43) * mirror * scale
			var end := (11.4 - i * 1.8) * mirror * scale
			var low := y + (2.45 - i * 1.62) * scale
			_relief([Vector2(start, low), Vector2(end, low + scale * 4.1),
				Vector2(end - mirror * scale * 1.15, low + scale * 2.04),
				Vector2(start, low - 1.17 * scale)], o - 0.1, o + 0.26, _trim)
	for i in 3:
		var w := (3.15 - i) * scale
		var h := w * 2.2
		_relief([Vector2(0, y + h), Vector2(w, y), Vector2(0, y - h), Vector2(-w, y)],
			o + i * 0.24 - 0.07, o + i * 0.24 + 0.34, [_trim, SLOT, HOT][i])
	_spill(_at(0, y - scale, o + 0.84), _at(0, y + scale, o + 0.84), 4.6 * scale, 0.54)


func _portal() -> void:
	# Monumental nested jambs rise around a human-scale three-door entrance.
	for side: float in [-1, 1]:
		for i in 4:
			var s := side * (34 - i * 3.6)
			var tip := 35.0 + 5.7 * i
			_box(s, 2.3, 0, tip, 39.5, 42, _pier)
			_box(s, 0.38, 0, tip - 0.36, 41.9, 42.24, _trim)
			_box(s - side * 1.8, 1.16, 2.5, tip - 2, 39.95, 40.12, SLOT)
		for i in 3:
			_fin(side * (34 - i * 3.6), 6, 27.0 + 5.2 * i, 42.8, 0.75)
	for i in 3:
		var w := 17.0 - i * 2.9
		var y := 36.0 - i * 3.0
		var o := 41.0 + i * 1.7
		_box(0, w * 2, 0, y, 39.8 + i * 1.6, o, _pier if i != 1 else _wall)
		for side: float in [-1, 1]:
			_box(side * (w - 0.55), 0.63, 0, y - 0.3, o - 0.1, o + 0.18, _trim)
	_box(0, 19.0, 0, 28.5, 44.2, 44.6, SLOT)
	_wings(20, 44.6, 0.81)
	for side: float in [-1, 1]:
		_light(side * 8.0, 0.58, 1, 17, 44.6, 1.0)
		_box(side * 6.45, 0.73, 0, 15, 44.46, 44.98, _trim)
	for i in range(-1, 2):
		_light(3.9 * i, 3.25, 0.06, 4.9, 44.6, 0.96, 2)
		_light(3.9 * i, 3.25, 6.2, 10.1 + (2 if i == 0 else 0), 44.6, 0.65, 3)
	var doors := Paint.segment(_at(-5, 1.8, 44.9), _at(5, 1.8, 44.9), 6.8, 1.4, Stone.LIT)
	Paint.spill(b, _at(-11, 0, 44.6), right * 22, normal * 1.4, 20, 4, Vector3.UP, [doors], 0.015)
	_box(0, 13.2, 5.1, 5.8, 44.4, 49.0, _trim)
	_box(0, 13.7, 5.74, 6.03, 44.4, 49.3, _pier)
	_box(0, 12.6, 5.31, 5.51, 48.82, 49.08, HOT)
	_spill(_at(-6, 5.4, 49.0), _at(6, 5.4, 49.0), 0.8, 0.33)
	# High clerestory over the studios, with a pair of fluted outer jambs.
	for i in range(-4, 5):
		var h := 54.0 - 2.0 * absf(i)
		_box(i * 4.0, 3.9, 35, h, 39.7, 41.5, _pier)
		_box(i * 4.0, 2.65, 36.5, h - 1, 41.4, 41.66, SLOT)
		_light(i * 4.0, 1.04, 37, h - 2, 41.7, 0.94 if absi(i) < 3 else 0.55)


func _crown() -> void:
	# The observation rooms draw in to an octagonal beacon. The flanking
	# pylons step free of the roof and frame the winged symbol in silhouette.
	_block(284, 306, 13, 3, _pier)
	_block(305, 307.5, 12.35, 3.5, _trim)
	_block(307.5, 311.5, 10.1, 3.6, SLOT)
	_block(311.5, 314, 10.5, 3.8, _trim)
	_block(314, 334, 8.0, 4.68, _pier)
	for n in FACES:
		_face(n)
		_box(0, 19.5, 285, 304, 12.85, 13.2, SLOT)
		_wings(294.6, 13.2, 0.84)
		for s: float in [-1, 1]:
			for i in 3:
				var x := s * (15.8 - 2.45 * i)
				var top := 291.5 + i * 6.7
				var o := 9.0 + i * 2.65
				_box(x, 2.1, 283.8, top, o - 6, o, _pier)
				_box(x, 0.56, 284, top - 0.6, o - 0.17, o + 0.21, _trim)
				_light(x, 1.35, 285.0, top - 0.85, o + 0.21, 1.0)
				_spill(_at(x, 285, o + 0.31), _at(x, top - 1.0, o + 0.31), 5.8, 0.34)
			_box(s * 5.85, 0.95, 307.5, 311.5, 9.7, 10.7, _pier)
			_box(s * 3.12, 1.15, 314, 335.8, 7.25, 8.63, _trim)
		_light(0, 8.8, 308.05, 310.9, 10.1, 0.74, 6)
		_light(0, 4.35, 314.5, 332.3, 8.0, 1.04, 3)
		# Diagonal faces between the four great windows of the beacon.
		_face((n + right).normalized())
		_light(0, 2.7, 316.8, 330, (16.0 - 4.68) / sqrt(2.0), 0.88, 2)
	b.loft(_cap(334, 8.56, 5), _cap(345.0, 5.6, 3.27), _pier)
	_block(345, 346.6, 5.95, 3.48, _trim)


func _aerial() -> void:
	# Four tapered trusses close around the central tube. The cross braces
	# are real beams so the antenna remains open against the sky from all sides.
	_block(346.6, 377, 1.32, 0.76, _pier)
	for n in FACES:
		_face(n)
		b.beam(_at(-4.2, 346.6, 4.2), _at(-1.6, 376.0, 1.6), 0.68, 0.68, _trim)
		for i in 4:
			var r0 := 4.2 - 0.65 * i
			var r1 := r0 - 0.65
			var y0 := 346.6 + 7.35 * i
			for s: float in [-1, 1]:
				b.beam(_at(s * r0, y0, r0), _at(-s * r1, y0 + 7.35, r1), 0.31, 0.31, _pier)
	_block(375.7, 376.8, 2.5, 0.5, _trim)
	_block(376.8, 388, 1.0, 0.58, _pier)
	_block(388, TIP - 1.8, 0.58, 0.34, _trim)
	for y in [379, 383, 387]:
		_block(y, y + 0.48, 1.62, 0.94, _trim)
	_block(TIP - 1.8, TIP, 0.79, 0.46, HOT)
	var beacon := Vector3.UP * (street + TIP - 0.9)
	# Two crossed additive discs keep the amber signal legible in profile.
	b.glow(beacon, 8, HOT, 0.68)
	for i in 16:
		var ray := Vector3.UP.rotated(Vector3.RIGHT, i * TAU / 16.0)
		var next := ray.rotated(Vector3.RIGHT, TAU / 16.0)
		b.glow_poly(PackedVector3Array([beacon, beacon + ray * 7.8, beacon + next * 7.8]),
			[HOT, Color(HOT, 0), Color(HOT, 0)], 0.36)
