extends "res://lineup/atelier/residence.gd"
## Two slender maisonette towers carry one shallow, vaulted glass salon.
## The soffit of the salon forms an arch over the open air between them.
const AXIS := 28.5
const ROOF := 222.0


func build(builder) -> void:
	start(builder)
	foundation(90, 60, 6)
	block(0, 94, 0, 35, -32, 32)
	block(0, 98, 34, 36, -34, 34, PIER)
	block(0, 95, 36, 36.6, -33, 33, RIM)
	for n: Vector3 in SIDES:
		face(n)
		var front := n.z != 0
		var o := 32.0 if front else 47.0
		for i in range(-4, 5):
			if (front and abs(i) < 2) or (not front and abs(i) > 2):
				continue
			var x := i * 10.1
			reveal(x, 6.2, 1, 31, o)
			if absi(i) != 3:
				pane(x, 4.7, 2, 10.5, o + 0.26, 3, 2, 0.61)
			block(x, 7, 15, 16, o, o + 1.4, PIER)
		if front:
			_gate()
			porch(33.0)
	face(Vector3.BACK)
	for sign_x: float in [-1, 1]:
		_tower(sign_x * AXIS)
	_salon()


func _gate() -> void:
	block(0, 28, 0, 34, 31, 33, DEEP)
	for i in range(-3, 4):
		var h := 32.0 - absf(i) * 2.45
		block(i * 3.5, 3.4, 10.7, h + 1, 32.5, 33.25, PIER)
		pane(i * 3.5, 2.6, 11.5, h, 33.3, 2, 2, 0.82 - 0.14 * absf(i))
	for s: float in [-1, 1]:
		for i in 3:
			block(s * (13.7 + i), 0.88, 0, 32 - i * 3, 32, 34.0 - i * 0.35, RIM)
			trim(Vector2(0, 11 + i * 1.8), Vector2(s * 12.1, 18 + i * 1.8), 33.7, 0.46, DEEP)


func _tower(x: float) -> void:
	face(Vector3.BACK)
	block(x, 34, 36, 180, -26, 26)
	for n: Vector3 in SIDES:
		face(n)
		var front := n.z != 0
		var u := x * right.x
		var o := 26.0 if front else 17.0 + x * n.x
		var spacing := 6.4 if front else 8.7
		for i in range(-2, 3):
			var s := u + spacing * i
			var top := 177.0
			# Narrow stacks of duplexes. A few occupied, others shuttered.
			reveal(s, 3.5, 39, top, o)
			var seed := posmod(i * i + i * 4 + (1 if x > 0 else 5) + SIDES.find(n) * 2, 9)
			for j in 9:
				var y := 42.0 + 14 * j
				if j == seed or (j == (seed + 4) % 9 and i == -1):
					pane(s, 2.8, y, y + 8.5, o + 0.27, 2, 2, 0.72)
				if (j + i) % 3 == 0:
					block(s, 4.2, y - 1.75, y - 1.18, o + 0.05, o + 1.44, PIER)
					block(s, 4.2, y - 1.18, y - 0.18, o + 1.17, o + 1.44, RIM)
					for side: float in [-1, 1]:
						block(s + side * 2, 0.22, y - 1.18, y - 0.18, o, o + 1.36, PIER)
			for sign_x: float in [-1, 1]:
				var side := s + 0.5 * spacing * sign_x
				if sign_x < 0 and i > -2:
					continue
				var h := 180.0 + 1.0 * cos((side - u) * 0.2)
				block(side, 1.8, 36, h, o - 0.1, o + 1.8, PIER)
				block(side, 0.36, 36, h, o + 1.72, o + 1.99, RIM)


## The top edge and its recessed glass are sampled from the same ellipse.
func _curve(x: float) -> float:
	return 193.0 + (ROOF - 193.0) * sqrt(maxf(0, 1 - x * x / (45.5 * 45.5)))


func _salon() -> void:
	face(Vector3.BACK)
	var profile := PackedVector2Array([Vector2(-45.5, street + 179), Vector2(-11.5, street + 179)])
	for i in range(1, 25):
		var angle := PI * i / 24
		profile.append(Vector2(-11.5 * cos(angle), street + 179 + 8.0 * sin(angle)))
	profile.append(Vector2(45.5, street + 179))
	for i in 49:
		var angle := PI * i / 48
		profile.append(Vector2(45.5 * cos(angle), street + 193.0 + 29 * sin(angle)))
	b.prism_z(profile, -26.0, 26.0, _stone.bind(PIER))
	# Slim ribs follow the barrel over the whole roof, including its rear.
	for z: float in [-26, -21, 0, 21, 26]:
		for i in 48:
			var a := PI * i / 48
			var c := PI * (i + 1) / 48
			var p := at(45.5 * cos(a), 193 + 29 * sin(a), z)
			var q := at(45.5 * cos(c), 193 + 29 * sin(c), z)
			b.beam(p, q, 0.78, 0.56, RIM)
	for n: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		face(n)
		for j in 3:
			for i in 24:
				var a := PI * i / 24
				var c := PI * (i + 1) / 24
				var r := Vector2(11.5 + 2.25 * j, 8.0 + 2.25 * j)
				trim(Vector2(0, 179) + r * Vector2(cos(a), sin(a)),
					Vector2(0, 179) + r * Vector2(cos(c), sin(c)), 26.6, 0.84, RIM)
		for i in range(-10, 11):
			var x := i * 3.9
			var l := x - 1.67
			var r := x + 1.67
			var sill := 195.0 + 1.1 * cos(x * 0.08)
			# The thin bronze fan ribs lean towards the centre of the vault.
			var a := at(l * 0.94, sill, 26.10)
			var c := at(r * 0.94, sill, 26.10)
			var d := at(r, _curve(r) - 4.3, 26.10)
			var e := at(l, _curve(l) - 4.3, 26.10)
			var intensity := 0.91 - 0.11 * absf(i)
			if absi(i) < 6:
				b.window(a, c, d, e, {"color": HOT, "intensity": intensity, "cols": 2, "rows": 2,
					"bar": 0.021, "bottom_boost": 0.42, "top_dim": 0.50})
			else:
				b.quad(a, c, d, e, GLASS, n)
			trim(Vector2(l, _curve(l) - 2.4), Vector2(r + 0.54, _curve(r + 0.54) - 2.4), 26.48, 0.6, RIM)
			if abs(i) >= 5:
				block(x * 0.94, 1.35, 182.0, 190 + (10 - absf(i)) * 0.86, 25.9, 27.1, RIM)
		var src := Paint.segment(at(-17, 196, 27.2), at(17, 196, 27.2), 9, 0.71, LIT)
		Paint.spill(b, at(-28, 187.4, 26.12), right * 56, Vector3.UP * 21, 36, 18, n, [src])
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
		face(n)
		for i in range(-3, 4):
			reveal(i * 6.2, 3.7, 180, 191, 45.5)
			if abs(i) < 2:
				pane(i * 6.2, 3.1, 181, 190, 45.74, 2, 1, 0.7)
