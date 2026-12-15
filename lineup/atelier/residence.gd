extends RefCounted
## Stone, glass, canopies and entrance courts for the two private houses.
## Heights relative to the main promenade. A facade is addressed in local coordinates
## (s along the face, h up, o out), starting with the south elevation.
const City = preload("res://openworld/plan.gd")
const Paint = preload("res://tower/paint.gd")
const WALL := Color("#1e2c32")
const PIER := Color("#2a3c44")
const RIM := Color("#49616a")
const DEEP := Color("#10181d")
const GLASS := Color("#0c171d")
const LIT := Color("#d08e4d")
const HOT := Color("#f6c27a")
const SIDES := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
var b
var street: float
var foot: float
var normal := Vector3.BACK
var right := Vector3.RIGHT


func start(builder) -> void:
	b = builder
	b.fog = 1.0
	street = City.layer_y(3)
	foot = City.ground_y() - street


func face(n: Vector3) -> void:
	normal = n
	right = Vector3.UP.cross(n)
	b.view_origin = n * 1800 + Vector3.UP * street


func at(s: float, h: float, o: float) -> Vector3:
	return right * s + Vector3.UP * (h + street) + normal * o


func _stone(p: Vector3, n: Vector3, c: Color) -> Color:
	if absf(n.y) > 0.6:
		return DEEP
	var light := lerpf(0.39, 1.0, smoothstep(foot, 8, p.y - street))
	light += 0.23 * smoothstep(10, 222, p.y - street) + 0.13 * n.x
	return Color(c.r * light, c.g * light, c.b * light)


func block(s: float, w: float, lo: float, hi: float, back: float, front: float, c := WALL) -> void:
	b.box(at(s - w * 0.5, lo, back), at(s + w * 0.5, hi, front), _stone.bind(c))


func trim(a: Vector2, d: Vector2, o: float, width: float, color: Color) -> void:
	b.beam(at(a.x, a.y, o), at(d.x, d.y, o), width, width, color)


## Lower shafts have their own, much slower rhythm. The flutes run down to
## feet splayed into the canyon, with only a few occupied rooms below L4.
func foundation(w: float, d: float, bays: int) -> void:
	face(Vector3.BACK)
	block(0, w, foot, -3, -d * 0.5, d * 0.5)
	block(0, w + 9, foot, foot + 74, -d * 0.5 - 4, d * 0.5 + 4)
	block(0, w + 5, foot + 74, foot + 106, -d * 0.5 - 2, d * 0.5 + 2, PIER)
	for n: Vector3 in SIDES:
		face(n)
		var wide := n.z != 0
		var length := w if wide else d
		var depth := (d if wide else w) * 0.5
		var count := bays if wide else 4
		var step := (length - 6) / count
		for i in count + 1:
			var s := (i - count * 0.5) * step
			var h := -45.0 - 20 * (i % 3)
			block(s, 5.2, foot + 65, -3, depth - 1, depth + 3.2, PIER)
			block(s, 2.4, foot + 80, h, depth + 3, depth + 4.5, WALL)
			block(s, 0.45, foot + 80, h, depth + 4.4, depth + 4.7, RIM)
			if i == count:
				continue
			for r in 3:
				var y := -154.0 * r - 92
				reveal(s + step * 0.5, 3.0, y - 116, y + 67, depth)
				if (i + r * 2) % 4 == 1:
					pane(s + step * 0.5, 2.55, y, y + 15, depth + 0.25, 2, 3, 0.54)
	face(Vector3.BACK)
	block(0, w + 11, -6.0, -0.5, -d * 0.5 - 6, d * 0.5 + 6, PIER)
	block(0, w + 12, -1.1, 0, -d * 0.5 - 7, d * 0.5 + 7, RIM)


## Deep reveals read as mostly unlit glass. Light only selected suites.
func reveal(s: float, w: float, lo: float, hi: float, o: float) -> void:
	block(s, w, lo, hi, o - 0.12, o + 0.18, GLASS)
	for sign_x: float in [-1, 1]:
		block(s + sign_x * (w * 0.5 + 0.21), 0.42, lo - 0.2, hi + 0.3, o - 0.2, o + 0.58, PIER)


func pane(s: float, w: float, lo: float, hi: float, o: float, cols := 2, rows := 1, power := 0.84) -> void:
	var a := s - 0.5 * w
	var z := s + 0.5 * w
	b.window(at(a, lo, o), at(z, lo, o), at(z, hi, o), at(a, hi, o),
		{"cols": cols, "rows": rows, "color": HOT, "intensity": power,
		"bar": 0.027, "bottom_boost": 0.32, "top_dim": 0.36, "frame": 0.018})
	var y := (lo + hi) * 0.5
	var mid := at(s, y, o + 0.7)
	var long_axis := right * w if w > hi - lo else Vector3.UP * (hi - lo)
	var src := Paint.segment(mid - long_axis * 0.44, mid + long_axis * 0.44,
		minf(w, hi - lo) * 0.55 + 3.0, power * 0.48, LIT)
	Paint.spill(b, at(a - 2.0, lo - 2.0, o), right * (w + 4), Vector3.UP * (hi - lo + 4),
		10, 10, normal, [src], 0.09)


func porch(o: float) -> void:
	# A human-sized double door, fanlight, brass pulls and a porter's lamp
	# on either side under the projecting ribbed canopy.
	block(0, 27, -2.2, 0, o - 1, o + 11, PIER)
	block(0, 15, 0, 10, o - 0.2, o + 0.4, DEEP)
	pane(0, 5.8, 0.07, 4.5, o + 0.5, 4, 1, 1.0)
	pane(0, 5.8, 4.7, 6, o + 0.5, 8)
	for s: float in [-1, 1]:
		block(s * 0.23, 0.065, 1.0, 2.1, o + 0.54, o + 0.69, GLASS)
		block(s * 4.9, 3.2, 0, 7, o + 0.3, o + 1.0, PIER)
		pane(s * 4.9, 0.6, 1.5, 5.5, o + 1.1, 1, 1, 1.2)
		block(s * 9.0, 1.4, 0, 6.7, o + 5.6, o + 7.0, PIER)
		block(s * 9.0, 1.9, 0, 0.6, o + 5.3, o + 7.3, RIM)
	b.railing(PackedVector3Array([at(-13.42, 0, o), at(-13.42, 0, o + 10.91),
		at(13.42, 0, o + 10.91), at(13.42, 0, o)]), PIER, {"height": 1.22, "spacing": 1.95})
	for i in 3:
		block(0, 22.0 + i * 1.1, 6.3 + i * 0.45, 6.7 + i * 0.45, o - 0.5, o + 7.8 + i * 0.3, RIM)
	block(0, 24.2, 7.6, 10.7, o - 0.15, o + 8.3, DEEP)
	# Three fine stepped bands catch the light above the paired doors.
	for i in 3:
		var y := 8.2 + i * 0.73
		var width := 21.0 - i * 5.2
		block(0, width, y, y + 0.18, o + 8.2, o + 8.46, HOT if i == 0 else RIM)
	var band := Paint.segment(at(-9, 8.26, o + 8.55), at(9, 8.26, o + 8.55), 2.7, 0.4, LIT)
	Paint.spill(b, at(-12, 7.6, o + 8.33), right * 24, Vector3.UP * 3, 24, 6, normal, [band])
	var lamp := Paint.segment(at(-2.2, 1.5, o + 0.8), at(2.2, 1.5, o + 0.8), 11, 1.4, LIT, 0.72)
	Paint.spill(b, at(-12, 0, o), right * 24, normal * 11, 27, 16, Vector3.UP, [lamp])
