extends "res://lineup/atelier/residence.gd"
## PALM COURT. Four stepped garden villas share a rooftop winter garden.
## The upper fanlight is a semicircle with alternating glass and stone rays.
## Pairs of sculpted fan palms stand on the actual setback terraces.
const TERRACES := [35.0, 68.0, 101.0, 134.0]
const LEAF := Color("#172e32")
const SILVER := Color("#527278")
const ROOF := 190.0


func build(builder) -> void:
	start(builder)
	foundation(94, 68, 6)
	var lo := 0.0
	for k in TERRACES.size():
		var hi: float = TERRACES[k]
		var w := 49.0 - k * 7
		var d := 35.0 - k * 4
		face(Vector3.BACK)
		block(0, w * 2, lo, hi, -d, d)
		block(0, w * 2 + 3, hi - 4.2, hi - 2, -d - 1.5, d + 1.5, PIER)
		block(0, w * 2 + 5.2, hi - 1.8, hi, -d - 2.6, d + 2.6, RIM)
		for n: Vector3 in SIDES:
			face(n)
			var along := n.z != 0
			var edge := w if along else d
			var o := d if along else w
			_suites(edge, o, lo, hi, along, k)
			# The terrace perimeter follows both edges of the overhang.
			block(0, 2 * edge + 5.2, hi, hi + 1.4, o + 2.18, o + 2.6, PIER)
			block(0, 2 * edge + 5.3, hi + 1.4, hi + 1.61, o + 2.12, o + 2.65, SILVER)
			if along:
				_terrace(w, d, hi, k)
			else:
				for s: float in [-1, 1]:
					_palm(s * d * 0.48, hi, w - 2.0, 6.4 + k)
		lo = hi
	for n: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		face(n)
		_galleria()
	face(Vector3.BACK)
	block(0, 41, 134, 154, -18, 18, PIER)
	# A lofty, rounded glasshouse roof behind the parapet.
	var vault := PackedVector2Array([Vector2(-19, street + 151), Vector2(19, street + 151)])
	for i in 33:
		var theta := PI * i / 32.0
		vault.append(Vector2(19 * cos(theta), street + ROOF - 19 + 19 * sin(theta)))
	b.prism_z(vault, -15.0, 15.0, _stone.bind(PIER))
	for n: Vector3 in SIDES:
		face(n)
		if n.z != 0:
			_solarium()
		else:
			for i in range(-2, 3):
				reveal(i * 5, 3.4, 154, 171, 19)
				pane(i * 5, 3.0, 155, 169, 19.23, 2, 2, 0.68)
			pane(0, 26, 138, 150, 20.6, 8, 2, 0.4)


func _suites(half: float, o: float, lo: float, hi: float, along: bool, k: int) -> void:
	var margin := 16.0 if along else 1.4
	var bays := maxi(1, roundi((half - margin) / 8))
	var pitch := (half - margin) / bays
	for sign_x: float in [-1, 1]:
		for i in bays:
			var s := sign_x * (margin + pitch * (i + 0.5))
			var w := minf(4.5, pitch - 1.8)
			reveal(s, w, lo + 1, hi - 5, o)
			var seed := posmod(i + k * 2 + SIDES.find(normal) + (2 if sign_x < 0 else 0), 5)
			if seed == 0 or seed == 2:
				var base := lo + (2.5 if seed == 0 else 15.5)
				pane(s, w - 0.66, base, base + 8, o + 0.23, 2, 2, 0.52)
			for y: float in [lo + 1.5, lo + 14]:
				block(s, w + 1.6, y, y + 0.53, o, o + 2.3, PIER)
				block(s, w + 1.6, y + 0.53, y + 1.55, o + 2.0, o + 2.3, RIM)
				for sx: float in [-1, 1]:
					block(s + sx * (w * 0.5 + 0.68), 0.25, y + 0.53, y + 1.55, o, o + 2.15, PIER)
		block(sign_x * (half - 0.43), 0.85, lo, hi - 3.5, o, o + 0.64, RIM)
	if not along:
		block(0, 3.2, lo, hi - 2.8, o, o + 1.65, PIER)
		pane(0, 0.65, lo + 6, hi - 10, o + 1.74, 1, 1, 0.8)


func _terrace(w: float, d: float, h: float, k: int) -> void:
	for side: float in [-1, 1]:
		var s := side * (w - 4.8)
		block(s, 9.0, h, h + 1.84, d - 2, d + 1.6, PIER)
		_palm(s, h + 1.84, d - 0.7, 8.3 + k * 0.7)
		_palm(s + side * 3, h + 1.84, d + 0.7, 5.1)
		for shift: float in [-1, 1]:
			var lamp := s + 3.9 * shift
			block(lamp, 0.85, h + 1.7, h + 4.8, d - 0.2, d + 0.89, PIER)
			pane(lamp, 0.6, h + 2.1, h + 4.4, d + 0.94, 1, 1, 1.25)
		var src := Paint.point(at(s, h + 3.0, d + 3.0), 8.0, 1.04, LIT)
		Paint.spill(b, at(s - 5.6, h - 2, d + 2.6), right * 11.2, Vector3.UP * 3.45,
			12, 6, normal, [src])


func _palm(s: float, h: float, o: float, height: float) -> void:
	var base := at(s, h, o)
	var crown := base + Vector3.UP * height + right * 0.37
	b.beam(base, crown, 0.38, 0.38, _stone.bind(PIER))
	for i in 11:
		# Two ranks of fronds. Each leaf is a closed folded lance.
		var dir := right.rotated(Vector3.UP, i * 2.4)
		var axis := dir.cross(Vector3.UP)
		var spread := height * (0.50 if i < 7 else 0.33)
		var mid := crown + dir * spread * 0.52 + Vector3.UP * (0.72 if i < 7 else 1.52)
		var tip := crown + dir * spread + Vector3.UP * (-0.62 if i < 7 else 2.1)
		var half := axis * (spread * 0.175)
		var rim := PackedVector3Array([mid - half, mid + Vector3.UP * 0.20, mid + half, mid - Vector3.UP * 0.16])
		var col := LEAF.lerp(SILVER, 0.12 * (i % 3))
		b.pyramid(rim, crown, col)
		b.pyramid(rim, tip, col)


func _galleria() -> void:
	# Entrance canopies step back with the villas. The first overlooks the landing.
	porch(35)
	for i in 4:
		var h := 0.0 if i == 0 else float(TERRACES[i - 1])
		var z := 35.0 - i * 4
		for j in range(-2, 3):
			var base := h + (11 if i == 0 else 3)
			var top := h + 29.0 - 2 * absf(j)
			reveal(j * 4.2, 3.6, base, top, z)
			if i == 0 or j == i - 2:
				pane(j * 4.2, 2.9, base + 0.4, top - 0.4, z + 0.23, 2, 2, 0.66 if i == 0 else 0.36)
		for side: float in [-1, 1]:
			for j in 3:
				block(side * (11.4 + j * 1.43), 1.27, h, h + 32.5 - j * 2.9,
					z - 0.3, z + 2.45 - j * 0.6, RIM if j == 1 else PIER)
			trim(Vector2(side * 10, h + 26), Vector2(0, h + 31), z + 0.86, 0.49, RIM)


func _solarium() -> void:
	# Radial bronze muntins fan out above the winter garden.
	# Shaded garden loggia at the foot of the sunroom.
	for i in range(-3, 4):
		var x := i * 5.1
		reveal(x, 3.3, 135, 152, 18)
		if abs(i) == 1:
			pane(x, 2.9, 136.5, 147, 18.27, 2, 2, 0.8)
		block(x + 2.45, 0.82, 135, 153, 17.9, 20, PIER)
	block(0, 41.5, 151.7, 153, 17.8, 21.5, RIM)
	for s: float in [-1, 1]:
		_palm(s * 10, 134, 21.8, 9.5)
	for s: float in [-1, 1]:
		for j in 3:
			block(s * (18.2 + j * 1.83), 1.75, 135, 171 - 5 * j, 6, 17.5 - j, PIER)
			pane(s * (18.2 + j * 1.83), 0.47, 155, 169 - 5 * j, 17.62 - j, 1, 1, 0.9)
	for k in range(-4, 5):
		reveal(k * 3.28, 2.65, 154, 170.8, 15.0)
		pane(k * 3.28, 2.35, 154.4, 170.8, 15.26, 2, 2, 0.69 - absf(k) * 0.116)
	for i in 16:
		var a := PI * i / 16.0
		var d := PI * (i + 1) / 16.0
		var p := Vector2(0, 171)
		var u := Vector2(cos(a), sin(a))
		var v := Vector2(cos(d), sin(d))
		var f := PackedVector3Array()
		var back := PackedVector3Array()
		for q: Vector2 in [p + u * 2, p + u * 15, p + v * 15, p + v * 2]:
			f.append(at(q.x, q.y, 15.18))
			back.append(at(q.x, q.y, 14.8))
		b.loft(f, back, HOT.lerp(Color("#935133"), float(i % 2) * 0.96))
		trim(p, p + u * 15.5, 15.5, 0.39, DEEP)
		trim(p + u * 16.6, p + v * 16.6, 15.4, 0.57, RIM)
	var src := Paint.segment(at(-9, 172, 16), at(9, 172, 16), 15.0, 0.53, LIT)
	Paint.spill(b, at(-18, 154, 15.2), right * 36, Vector3.UP * 30, 18, 20, normal, [src])
