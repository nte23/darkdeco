extends RefCounted
## One closed tower. The public face has the reference's fan, arches and lantern;
## the service face has a small stepped bronze doorway and painted utility risers.
## No exterior decks, bridges, railings, vehicles, people or dynamic lights.
const D = preload("res://casino_exterior/design.gd")


func build(b) -> void:
	b.light = 0.0
	for i in D.TIERS.size():
		var tier: Array = D.TIERS[i]
		var size := Vector2(tier[0], tier[1])
		_mass(b, size, tier[2], tier[3], tier[4], D.BASE_SHADE if i == 0 else D.WALL)
		if i < 6:
			_facades(b, size, tier[2], tier[3], i)
			# Cover the underlying roof slightly above it to avoid coplanar caps.
			_mass(b, size + Vector2(0.7, 0.7), tier[3] - 1.5, tier[3] + 0.2, tier[4], D.RIB)
			if i >= 3:
				_mass(b, size + Vector2(0.8, 0.8), tier[3] - 0.38, tier[3] - 0.05, tier[4], D.BRONZE)
	# Public arrival, high above the city: a framed glazed arch, flush to the wall.
	_arch(b, Vector3.BACK, 41.0, 0.0, D.HALL_Y, 12.0, 43.0, true)
	_fan(b, Vector3.BACK, 42.6, Vector2(0, 606), 19.0, 13.0)
	# Monumental crown with a smaller, darker counterpart on the rear.
	for face in [0, 1]:
		var n := _normal(face)
		_arch(b, n, 32.0, 0.0, 626.0, 15.0, 46.0, false)
		_fan(b, n, 33.4, Vector2(0, 665), 22.0, 43.0)
	_lantern(b)
	# Tall quieter side windows relate the grand front to the service elevation.
	for face in [2, 3]:
		_arch(b, _normal(face), 45.0, 0, 535.0, 8.0, 73.0, false)
	_service(b, Vector3.RIGHT, 49.0, D.SERVICE_Y)
	_service(b, Vector3.FORWARD, 45.0, D.SERVICE_Y)
	_arch(b, Vector3.BACK, 52.0, 0, D.GROUND_Y + 0.05, 6.0, 24.0, true)
	b.anchor("casino_bounds", AABB(Vector3(-57.7, D.GROUND_Y, -53.7), Vector3(115.4, D.HEIGHT, 107.56)))
	b.anchor("casino_guest_door", Vector3(0, D.HALL_Y, 41.0))
	b.anchor("casino_service_door", Vector3(49.0, D.SERVICE_Y, 0))
	print("[casino_exterior] 1200 m tower; guest L8=568 m; service L4=244 m; no exterior routes")


func _mass(b, size: Vector2, y0: float, y1: float, cut: float, shade) -> void:
	var x := size.x * 0.5
	var z := size.y * 0.5
	b.prism_y(PackedVector2Array([
		Vector2(-x + cut, -z), Vector2(x - cut, -z), Vector2(x, -z + cut),
		Vector2(x, z - cut), Vector2(x - cut, z), Vector2(-x + cut, z),
		Vector2(-x, z - cut), Vector2(-x, -z + cut)]), y0, y1, shade)


func _facades(b, size: Vector2, y0: float, y1: float, tier: int) -> void:
	for face in 4:
		var n := _normal(face)
		var span: float = size.x if face < 2 else size.y
		var plane: float = size.y * 0.5 if face < 2 else size.x * 0.5
		# Broad pilasters, deep-coloured reveals, and only a few illuminated slits.
		# All detail is facade relief, painted without real light or texture.
		for side in [-1.0, 1.0]:
			var s: float = span * 0.32 * side
			_face_box(b, n, plane, s - 4.0, s + 4.0, y0, y1 + 0.15, -0.5, 1.6, D.RIB)
			_face_box(b, n, plane, s - 1.2, s + 1.2, y0 + 5.0, y1 - 4.0, 1.61, 1.65, D.DARK)
			if tier < 4:
				var h := minf(38.0, (y1 - y0) * 0.21)
				var y := lerpf(y0, y1 - h, 0.32 if side < 0 else 0.72)
				_window(b, n, plane + 1.70, s, y, 1.7, h, 3, D.AMBER)
		# Recessed central bays are largely unlit. Avoid a uniform skyscraper grid.
		if tier < 3:
			for column in [-1.0, 1.0]:
				var s: float = column * span * 0.13
				_face_box(b, n, plane, s - 3.0, s + 3.0, y0 + 18, y1 - 14, 0.02, 0.07, D.DARK)
				var height := 22.0 if tier > 0 else 32.0
				var y := lerpf(y0 + 22, y1 - height - 15, 0.62 if column > 0 else 0.2)
				_window(b, n, plane + 0.12, s, y, 2.7, height, 2,
					D.AMBER if (face + tier) % 3 == 0 else D.COOL)
		if tier == 3 and face < 2:
			for s in [-22.0, 22.0]:
				_arch(b, n, plane, s, 507.0, 3.5, 45.0, false)


func _arch_profile(s: float, y: float, radius: float, height: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(s - radius, y), Vector2(s + radius, y)])
	var spring := y + height - radius
	for step in 25:
		var angle := PI * float(step) / 24.0
		pts.append(Vector2(s + cos(angle) * radius, spring + sin(angle) * radius))
	return pts


func _arch(b, n: Vector3, plane: float, s: float, y: float, radius: float, height: float, door: bool) -> void:
	# Nested closed profiles make a smooth broad archivolt, not a hollow doorway.
	var trim := minf(3.0, radius * 0.2)
	_profile(b, n, plane, _arch_profile(s, y, radius + trim, height + trim), -0.25, 1.4, D.RIB)
	_profile(b, n, plane, _arch_profile(s, y + 0.15, radius + trim * 0.46, height + trim * 0.46), 1.41, 1.46, D.DARK)
	_profile(b, n, plane, _arch_profile(s, y + 0.25, radius + trim * 0.12, height + trim * 0.12), 1.47, 1.51, D.GOLD)
	var glass := {"all": D.AMBER, "vgrad": [y, y + height, "#e4ad65", "#634e35", 0.85]}
	_profile(b, n, plane, _arch_profile(s, y + 0.5, radius, height - 0.5), 1.52, 1.56, glass)
	var spring := y + height - radius
	for column in [-0.5, 0.0, 0.5]:
		var u: float = radius * column
		var top := spring + sqrt(maxf(0.0, radius * radius - u * u))
		_face_box(b, n, plane, s + u - 0.18, s + u + 0.18, y + 0.5, top, 1.57, 1.66, D.BRONZE)
	_face_box(b, n, plane, s - radius, s + radius, spring - 0.18, spring + 0.18, 1.57, 1.66, D.BRONZE)
	# The radiating fanlight repeats the crown's geometric motif in the glazing.
	var t := Vector3.UP.cross(n)
	var origin: Vector3 = n * (plane + 1.68) + t * s + Vector3.UP * spring
	for step in range(1, 6):
		var angle := PI * float(step) / 6.0
		b.beam(origin, origin + t * (cos(angle) * radius) + Vector3.UP * (sin(angle) * radius), 0.18, 0.18, D.BRONZE)
	if door:
		# Human-scale doors below the monumental transom. Closed exterior study.
		for side in [-1.0, 1.0]:
			_face_box(b, n, plane, side * 0.12, side * 2.0, y + 0.1, y + 5.1, 1.68, 1.73, "#6e5636")
			_face_box(b, n, plane, side * 0.35, side * 0.44, y + 1.5, y + 2.5, 1.74, 1.86, D.GOLD)
		_face_box(b, n, plane, -2.15, 2.15, y + 5.1, y + 5.35, 1.68, 1.82, D.BRONZE)


func _fan(b, n: Vector3, plane: float, origin: Vector2, width: float, height: float) -> void:
	# Seven broad stepped rays from the first reference, with thin bronze inlays.
	var backing := PackedVector2Array([origin + Vector2(-width * 0.44, 0)])
	for ray in range(-3, 4):
		var x := float(ray) / 3.0 * width
		var y := height * (1.0 - 0.12 * absf(float(ray)))
		backing.append(origin + Vector2(x - width * 0.12, y - 4))
		backing.append(origin + Vector2(x - width * 0.12 + 1.2, y))
		backing.append(origin + Vector2(x + width * 0.12 - 1.2, y))
		backing.append(origin + Vector2(x + width * 0.12, y - 4))
	backing.append(origin + Vector2(width * 0.44, 0))
	_profile(b, n, plane, backing, -0.5, 0.1, D.WALL)
	for ray in range(-3, 4):
		var tip_x := float(ray) / 3.0 * width
		var tip_y := height * (1.0 - 0.12 * absf(float(ray)))
		var half := width * 0.12
		var profile := PackedVector2Array([
			origin + Vector2(ray * width * 0.14 - width * 0.07, 0),
			origin + Vector2(tip_x - half, tip_y - 4),
			origin + Vector2(tip_x - half + 1.2, tip_y),
			origin + Vector2(tip_x + half - 1.2, tip_y),
			origin + Vector2(tip_x + half, tip_y - 4),
			origin + Vector2(ray * width * 0.14 + width * 0.07, 0)])
		_profile(b, n, plane, profile, 0, 0.8,
			{"all": "#2e3b3d", "vgrad": [origin.y, origin.y + height, "#bb8d4a", "#25373c", 0.95]})
		var stripe := PackedVector2Array([
			origin + Vector2(ray * width * 0.14 - 0.10, 0.5),
			origin + Vector2(tip_x - 0.16, tip_y - 2),
			origin + Vector2(tip_x + 0.16, tip_y - 2),
			origin + Vector2(ray * width * 0.14 + 0.10, 0.5)])
		_profile(b, n, plane, stripe, 0.81, 0.84, D.GOLD)


func _lantern(b) -> void:
	# A small illuminated lantern above the fan, not an entirely gold roof.
	for face in 4:
		var n := _normal(face)
		var plane := 12.0 if face < 2 else 13.0
		for s in [-5.0, 0.0, 5.0]:
			_arch(b, n, plane, s, 713, 1.6, 21, false)
	_mass(b, Vector2(28, 26), 707.7, 710.0, 4.5, D.BRONZE)
	_mass(b, Vector2(26.5, 24.5), 736.5, 738.2, 4.0, D.BRONZE)
	_mass(b, Vector2(7.5, 7.5), 747.8, 748.8, 1.5, D.GOLD)


func _service(b, n: Vector3, plane: float, y: float) -> void:
	# Smaller staff entrance at L4, taken from the second reference. Its future
	# landing is deliberately absent; the door stays a closed facade feature.
	for ray in range(-3, 4):
		var x := float(ray) * 1.55
		_face_box(b, n, plane, x - 0.72, x + 0.72, y, y + 17.0 - absf(float(ray)) * 2.6,
			0.0, 0.9, {"all": "#4e4c40", "vgrad": [y, y + 16, "#80643e", "#29393d", 0.85]})
	_face_box(b, n, plane, -2.4, 2.4, y, y + 6.0, 0.92, 1.0, D.DARK)
	for side in [-1.0, 1.0]:
		_face_box(b, n, plane, side * 0.06, side * 2.0, y + 0.08, y + 5.5, 1.01, 1.07, "#b07b3e")
		# Flat fine bronze inlays, not miniature projecting window surrounds.
		_profile(b, n, plane, _arch_profile(side * 1.04, y + 0.5, 0.77, 4.55), 1.10, 1.13, D.AMBER)
		_profile(b, n, plane, _arch_profile(side * 1.04, y + 0.56, 0.71, 4.43), 1.14, 1.17, "#856033")
		_profile(b, n, plane, _arch_profile(side * 1.04, y + 0.75, 0.50, 3.9), 1.18, 1.21, D.AMBER)
		_profile(b, n, plane, _arch_profile(side * 1.04, y + 0.81, 0.44, 3.78), 1.22, 1.25, "#856033")
		_face_box(b, n, plane, side * 0.26, side * 0.33, y + 1.65, y + 2.6, 1.26, 1.34, D.GOLD)
	_face_box(b, n, plane, -2.7, 2.7, y + 5.8, y + 6.1, 0.88, 1.65, D.RIB)
	# Painted sconce and a tight spill: no point-light pool or separate props.
	_face_box(b, n, plane, -0.42, 0.42, y + 7.2, y + 7.9, 1.0, 1.5, D.AMBER)
	_face_box(b, n, plane, -0.7, 0.7, y + 7.85, y + 8.1, 0.9, 1.65, D.DARK)
	for offset in [-15.0, -12.8]:
		_face_box(b, n, plane, offset - 0.48, offset + 0.48, y - 215, y + 184, 0.06, 0.98, "#182a31")
		_face_box(b, n, plane, offset - 0.48, offset - 0.25, y - 215, y + 184, 0.99, 1.02, "#3b4c4d")
		for joint_y in [y - 180, y - 90, y + 10, y + 110]:
			_face_box(b, n, plane, offset - 0.8, offset + 0.8, joint_y, joint_y + 1.0, 0, 1.08, D.RIB)


func _normal(face: int) -> Vector3:
	return [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][face]


func _face_box(b, n: Vector3, plane: float, s0: float, s1: float, y0: float, y1: float, d0: float, d1: float, shade) -> void:
	var t := Vector3.UP.cross(n)
	b.box(n * (plane + d0) + t * s0 + Vector3.UP * y0,
		n * (plane + d1) + t * s1 + Vector3.UP * y1, shade)


func _profile(b, n: Vector3, plane: float, pts: PackedVector2Array, d0: float, d1: float, shade) -> void:
	var t := Vector3.UP.cross(n)
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for p in pts:
		a.append(n * (plane + d0) + t * p.x + Vector3.UP * p.y)
		c.append(n * (plane + d1) + t * p.x + Vector3.UP * p.y)
	b.loft(a, c, shade)


func _window(b, n: Vector3, plane: float, s: float, y: float, width: float, height: float, rows: int, color: String) -> void:
	var t := Vector3.UP.cross(n)
	var p := n * plane + t * s + Vector3.UP * y
	var side := t * width * 0.5
	var up := Vector3.UP * height
	var saved: Vector3 = b.view_origin
	b.view_origin = p + n * 100.0
	b.window(p - side, p + side, p + side + up, p - side + up,
		{"color": color, "cols": 1, "rows": rows, "bar": 0.018, "intensity": 0.88,
		"bottom_boost": 0.08, "top_dim": 0.2, "mullion": 0.1})
	b.view_origin = saved
