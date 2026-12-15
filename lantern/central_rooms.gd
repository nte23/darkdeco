extends RefCounted
## Human-scale rooms. +Z is the front of the house, the hall opens west.
const Street = preload("res://lantern/street.gd")
const Letters = preload("res://press/letters.gd")
const Paint = preload("res://tower/paint.gd")
const Builder = preload("res://scripts/builder.gd")
const IRON := Street.IRON
const STONE := Street.STONE
const GOLD := "#ffcc88"
const TRIM := "#ad804c"
const BRASS := {"all": "#553e2c", "top": "#ba8952"}
var b: Builder
var street := Street.new()


func rail(points: Array, y: float, frame := Basis.IDENTITY) -> void:
	var path := PackedVector3Array()
	for p: Vector2 in points:
		path.append(frame * Vector3(p.x, y, p.y))
	b.railing(path, {"all": "#101a20", "top": "#967143"}, {"height": 1.1, "bottom": true})
	for i in path.size() - 1:
		var a := path[i]
		var c := path[i + 1]
		b.solid_box((a + c) * 0.5 + Vector3.UP * 0.55, (a - c).abs() + Vector3(0.08, 1.1, 0.08))


func lettering(text: String, p: Vector3, h: float, normal := Vector3.BACK) -> void:
	Letters.emit(b, text, p, normal, h, GOLD, {"depth": 0.025, "side": TRIM, "track": 0.23})


func _wash(p: Vector3, width: float, depth: float, frame := Basis.IDENTITY) -> void:
	var a := frame.x * width
	var d := frame.z * depth
	var c := p + Vector3.UP * 1.05
	var light := Paint.segment(c - a * 0.44, c + a * 0.44, depth, 0.63, Street.AMBER)
	light.d0 = depth * 0.34
	Paint.spill(b, p - a - d, a * 2, d * 2, 16, 16, Vector3.UP, [light], 0.018)


func strip(face: int, z: float, bottom: float, top: float) -> void:
	var f := Basis(Vector3.UP, face * PI / 2)
	var a := f * Vector3(-0.54, bottom, z)
	var c := f * Vector3(0.54, top, z)
	b.box(a, c + f.z * 0.04, {"vgrad": [bottom, top, "#eba858", "#975e36"]})
	var light := Paint.segment(a + f.x * 0.52, c - f.x * 0.52, 2.4, 0.85, Street.AMBER)
	Paint.spill(
		b,
		a - f.x * 2 - Vector3.UP * 2,
		f.x * 5.08,
		Vector3.UP * (top - bottom + 4),
		12,
		20,
		f.z,
		[light],
		0.02
	)


func _glass(p: Vector3, width: float, h: float) -> void:
	# A frosted luminous screen with a dark frame and three broad panes.
	var edge := Vector3.RIGHT * width * 0.5
	b.box(p - edge - Vector3(0.13, 0, 0.2), p + edge + Vector3(0.13, h + 0.12, 0), IRON)
	b.box(
		p - edge + Vector3.UP * 0.1,
		p + edge + Vector3(0, h, 0.04),
		{"vgrad": [p.y, p.y + h, "#ffc37a", "#78452a"]}
	)
	for s: float in [-1, 1]:
		b.post(p + Vector3(s * width / 6, 0, 0.07), h, 0.078, "#493224")
	_wash(p + Vector3.BACK * 0.15, width, 4)


func _desk(p: Vector3, w: float, staff := true) -> void:
	var side := Vector3.RIGHT * w * 0.5
	b.box(p - side - Vector3.BACK * 0.4, p + side + Vector3(0, 0.98, 0.4), IRON)
	b.box(p - side - Vector3(0.08, -0.98, 0.5), p + side + Vector3(0.08, 1.08, 0.5), BRASS)
	b.box(p - side + Vector3(0, 0.8, 0.4), p + side + Vector3(0, 0.83, 0.42), TRIM)
	# Banker's lamp and files on the blotter.
	var lamp := p + side * 0.62 + Vector3.UP * 1.08
	b.post(lamp, 0.44, 0.06, BRASS)
	b.box(lamp - Vector3(0.24, -0.38, 0.11), lamp + Vector3(0.24, 0.52, 0.11), GOLD)
	b.glow(lamp + Vector3.UP * 0.42, 0.88, Street.AMBER, 0.38)
	b.box(p + Vector3(-0.6, 1.08, -0.16), p + Vector3(-0.15, 1.13, 0.16), "#d8ac75")
	_wash(p, w, 2.6)
	if staff:
		street.person(b, p + Vector3(-0.25, 0, -1.02), 0.1)


func _bay(frame: Basis, x: float, y: float, z: float, half: float, depth: float) -> void:
	for s: float in [-1, 1]:
		var start := Vector3(x + s * half, y + 0.005, z)
		b.box(
			frame * (start - Vector3(0, 0, depth)),
			frame * (start + Vector3(0.065, 0.005, depth)),
			TRIM
		)
		for end: float in [-1, 1]:
			var corner := start + Vector3.BACK * end * depth
			b.box(frame * corner, frame * (corner + Vector3(-1.22 * s, 0.007, -0.14 * end)), GOLD)


func hall() -> void:
	# Two clear Atlas-sized approaches outside the pedestrian aisle.
	for s: float in [-1, 1]:
		_bay(Basis.IDENTITY, s * 12, 0, 25, 4, 5.75)
		for x: float in [5, 23]:
			street.lamp(b, Vector3(s * x, 0, 29.8))
		var p := Vector3(5.2 * s, 0, 17.6)
		b.post(p, 1.2, 1.15, IRON)
		b.post(p + Vector3.UP * 1.2, 4.1, 0.8, {"vgrad": [1.2, 5.3, GOLD, "#a46637"]})
		b.post(p + Vector3.UP * 5.3, 0.25, 1.08, BRASS)
		_wash(p, 4, 4)
		_glass(Vector3(s * 10.4, 0, 16.02), 4.8, 5.5)
		_glass(Vector3(s * 9.7, 0, -1.6), 6.1, 4.8)
		_desk(Vector3(s * 9.7, 0, 1.25), 5.7)
		street.bench(b, Vector3(s * 10.4, 0, 12.1), PI)
		street.bench(b, Vector3(s * 10.4, 0, -12.7), 0)
		lettering(
			"MOTOR POOL" if s < 0 else "HOLDING",
			Vector3(s * 15.95, 4.85, 0),
			0.47,
			Vector3.LEFT * s
		)
		for x: float in [3.1, 3.28]:
			b.box(Vector3(s * x, 0.001, 4.5), Vector3(s * x + 0.036, 0.006, 31.7), TRIM)
	b.box(Vector3(-8.6, 5.56, 15.4), Vector3(8.6, 7.8, 20.1), IRON)
	b.box(Vector3(-8.7, 5.52, 15.4), Vector3(8.7, 5.64, 20.2), BRASS)
	lettering("CENTRAL", Vector3(0, 5.93, 20.16), 1.52)
	_wash(Vector3(0, 0, 17), 9, 6)
	lettering("POLICE", Vector3(0, 4.7, 2.1), 1.11)
	_glass(Vector3(0, 0, -15.4), 9, 5)
	_desk(Vector3(0, 0, -12.5), 6)
	_garage()
	_holding()


func _garage() -> void:
	# Leave the service bays empty. The only vehicles here are the player's.
	for x: float in [-45, -34, -23]:
		_bay(Basis.IDENTITY, x, 0, 7.9, 3.85, 5.6)
		_glass(Vector3(x, 0, -15.45), 5.6, 4.8)
		_desk(Vector3(x, 0, -12), 4.3, x == -34)
		b.box(Vector3(x - 4, 0, 15.27), Vector3(x + 4, 5.8, 15.5), IRON)
		lettering("%02d" % int((x + 56) / 11), Vector3(x, 2, 15.22), 1.8, Vector3.FORWARD)
		for s: float in [-1, 1]:
			b.post(Vector3(x + s * 4.25, 0, 14.9), 6.2, 0.26, TRIM)
	lettering("MOTOR POOL", Vector3(-34, 5.85, -15.45), 1.2)
	lettering("DEPOT", Vector3(-34, 4, 16.05), 1.55)


func _holding() -> void:
	# Open booking counter opposite a row of cells. Each cell has a clear door.
	for x: float in [22, 30, 38, 46]:
		b.box(Vector3(x - 4, 0, -15.5), Vector3(x - 3.68, 6, -5), STONE)
		b.box(Vector3(x - 4, 4.1, -5.22), Vector3(x + 4, 6, -5), STONE)
		for i in 18:
			b.post(Vector3(x - 3.5 + i * 0.28, 0, -5.1), 4.1, 0.067, IRON)
		lettering("%02d" % int((x - 14) / 8), Vector3(x, 4.6, -4.98), 0.72)
		_glass(Vector3(x, 0, -15.45), 2.05, 4.5)
		street.bench(b, Vector3(x - 2.85, 0, -10), PI / 2)
	b.box(Vector3(50, 0, -15.5), Vector3(50.32, 6, -5), STONE)
	for x: float in [25, 41]:
		_glass(Vector3(x, 0, 6), 6, 4.4)
		_desk(Vector3(x, 0, 9), 4.8)
		street.bench(b, Vector3(x, 0, 1.6), PI)
	lettering("HOLDING", Vector3(35, 4, 16.05), 1.55)


func laboratory(y: float) -> void:
	for s: float in [-1, 1]:
		_glass(Vector3(s * 8, y, -15.5), 6, 4.65)
		_desk(Vector3(s * 8, y, -11.6), 5.25)
		for z in [4, 8, 12]:
			var p := Vector3(s * 10, y, z)
			b.box(p - Vector3(3, 0, 0.5), p + Vector3(3, 2.55, 0.5), IRON)
			for row in 5:
				var a := p + Vector3(0, 0.38 + row * 0.45, 0.51)
				b.box(a - Vector3(3, 0, 0), a + Vector3(3, 0.035, 0.02), Street.RIM)
				for k in 6:
					b.box(a + Vector3(k - 2.67, -0.2, 0), a + Vector3(k - 2.33, -0.13, 0.04), TRIM)
	_glass(Vector3(0, y, -15.5), 5, 2.7)
	lettering("FORENSICS", Vector3(0, y + 3.45, -15.5), 0.94)
	_desk(Vector3(0, y, -8), 3.5, false)
	for x: float in [-5, 5]:
		street.lamp(b, Vector3(x, y, 10))


func bureau(y: float) -> void:
	for s: float in [-1, 1]:
		_glass(Vector3(6 * s, y, -10.51), 5.2, 4.6)
		for z in [-6, 1, 7]:
			_desk(Vector3(7.5 * s, y, z), 3.7, z != 1)
	# Case board with pinned photographs, reports and a city survey.
	b.box(Vector3(-4, y + 0.65, 10.38), Vector3(4, y + 4.4, 10.6), BRASS)
	b.box(Vector3(-3.9, y + 0.75, 10.31), Vector3(3.9, y + 4.3, 10.38), IRON)
	for j in 3:
		for i in 7:
			var p := Vector3(-3.46 + i * 1.03, y + 0.96 + j * 1.05, 10.28)
			b.box(p, p + Vector3(0.72, 0.88, 0.02), "#c39664")
			b.box(p + Vector3(0.06, 0.36, -0.02), p + Vector3(0.65, 0.8, 0), "#394043")
			for k in 2:
				var line := p + Vector3(0.06, 0.12 + 0.1 * k, -0.02)
				b.box(line, line + Vector3(0.51, 0.028, 0.02), IRON)
	lettering("DETECTIVES", Vector3(0, y + 4.67, 10.52), 0.62, Vector3.FORWARD)
	_wash(Vector3(0, y, 9.3), 6, 3)


func deck(face: int, y: float, inner: float, w: float, reach: float) -> void:
	var f := Basis(Vector3.UP, face * PI / 2)
	rail([Vector2(-w, inner), Vector2(-w, reach), Vector2(w, reach), Vector2(w, inner)], y, f)
	_bay(f, 0, y, (inner + reach) / 2, 4, 5.4)
	for s: float in [-1, 1]:
		street.lamp(b, f * Vector3(s * 7, y, reach - 1.6))
		var p := f * Vector3(s * 4.12, y, inner + 0.16)
		b.post(p, 4.5, 0.22, {"vgrad": [y, y + 4.5, GOLD, "#8e5838"]})
		_wash(p, 3.1, 2.75, f)
	lettering(str(face + 1), f * Vector3(6.6, y + 0.8, inner + 0.06), 3.65, f.z)
	lettering("BAY  " + str(face + 1), f * Vector3(0, y + 4.81, inner + 0.06), 0.88, f.z)


func office(i: int, y: float) -> void:
	var title: String = {3: "TRANSPORT", 4: "PATROL", 5: "COMMAND"}[i]
	lettering(title, Vector3(0, y + 4.2, 2.05), 0.73)
	for s: float in [-1, 1]:
		_glass(Vector3(6.7 * s, y, -10.51), 4.25, 4.4)
		_desk(Vector3(6.7 * s, y, -7.2), 3.8, s > 0)
		street.bench(b, Vector3(s * 7, y, 7.6), PI)
	if i == 3:
		for x in [-7, 7]:
			b.box(Vector3(x - 1, y, 2), Vector3(x + 1, y + 1.3, 3.8), STONE)
			b.box(Vector3(x - 1, y + 1.3, 2), Vector3(x + 1, y + 1.37, 3.8), TRIM)
	if i == 5:
		_desk(Vector3(0, y, -6.8), 5.7)


func dispatch(y: float) -> void:
	lettering("DISPATCH", Vector3(0, y + 4.4, 2.04), 0.84)
	# A relief plan of the quarter on a luminous dispatch table.
	b.box(Vector3(-4, y, 8), Vector3(4, y + 0.87, 13), IRON)
	b.box(Vector3(-4.2, y + 0.87, 7.8), Vector3(4.2, y + 0.98, 13.2), BRASS)
	b.box(Vector3(-4, y + 0.98, 8), Vector3(4, y + 1, 13), "#daa260")
	for block: Vector3 in [
		Vector3(-1, 1, 1),
		Vector3(1, 0.9, 1),
		Vector3(0, 0.65, 1),
		Vector3(0, 0.44, -0.4),
		Vector3(-2.8, 0.45, 0),
		Vector3(2.8, 0.53, 0),
		Vector3(-0.7, 0.32, -1.7),
		Vector3(0.7, 0.77, -1.7)
	]:
		b.post(Vector3(block.x, y + 1, 10.5 + block.z), block.y, 0.53, STONE)
	_wash(Vector3(0, y, 10.5), 7, 5)
	street.person(b, Vector3(2.8, y, 7.2), -0.3)
	for s: float in [-1, 1]:
		for z in [-10, -5, 4, 10]:
			_desk(Vector3(s * 11, y, z), 3.9, z == -5)
		street.bench(b, Vector3(s * 7, y, 16.8), 0)
		_glass(Vector3(s * 6, y, -13.7), 5, 3.4)
