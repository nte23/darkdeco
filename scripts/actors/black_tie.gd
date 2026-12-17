extends "res://scripts/actors/wardrobe.gd"
## Dinner jackets share the existing suit, pressed trousers and moving jacket hem.
const JACKETS := [
	{"title": "Smoking · Seidenschal", "coat": "#161a22", "lapel": "#333945", "shawl": true,
		"height_scale": 1.02, "hair": "#171418", "skin": "#98806a"},
	{"title": "Smoking · Mitternachtsblau", "coat": "#1e3046", "lapel": "#0d1420", "double": true,
		"height_scale": 0.98, "torso_w": 1.06, "hair": "#47372c", "skin": "#967963"},
	{"title": "Dinnerjackett · Elfenbein", "coat": "#aea38c", "lapel": "#d2c4ac", "shawl": true,
		"height_scale": 1.04, "hair": "#282328", "skin": "#997a62", "boutonniere": true},
	{"title": "Smoking · Samt", "coat": "#1c3937", "lapel": "#101d21", "shawl": true,
		"height_scale": 0.945, "torso_w": 0.92, "hair": "#504638", "skin": "#b19378", "waistcoat": true},
	{"title": "Smoking · Spitzrevers", "coat": "#12171d", "lapel": "#323544",
		"height_scale": 1.0, "hair": "#171517", "skin": "#907464", "boutonniere": true, "waistcoat": true},
	{"title": "Smoking · Graphit", "coat": "#3e4549", "lapel": "#151a1e", "double": true,
		"height_scale": 0.965, "torso_w": 1.09, "hair": "#756f63", "skin": "#a48d74"},
]


func setup_dinner(p_world, settings: Dictionary, i: int) -> void:
	var outfit := settings.duplicate()
	outfit.merge(JACKETS[i], true)
	if settings.get("street", false):
		outfit.hand = Color(outfit.skin).lerp(Color("#101a21"), 0.45)
	else:
		outfit.hand = outfit.skin
	outfit.merge({"cut": "dinner", "hat_on": false, "detail": 3, "shirt": "#d1ccba",
		"legs_w": 0.86, "trousers": "#141921" if i != 1 else "#192335",
		"hem_y": -0.084 if not outfit.get("double", false) else -0.121,
		"hip_spread_b": 0.12, "hip_spread_f": 0.09,
		"hem_side": 0.186, "hem_front": 0.164, "hem_back": 0.169}, true)
	setup_outfit(p_world, outfit, OXFORD, INK)
	scale = Vector3.ONE * float(outfit.height_scale)


func _build_tailoring(b, coat: Color) -> void:
	_skirt_open_col = _tone(coat, 0.96)
	_skirt_open_col.a = _coat_fog
	var silk := _col("lapel", "#11191e")
	var shirt := _col("shirt", "#d1ccba")
	var black := Color("#0a0e14")
	var double: bool = cfg.get("double", false)
	var low := 0.253 if double else 0.17
	var vest: bool = cfg.get("waistcoat", false)
	_v_panel(b, 0.656, low, 0.095, 0.004, black, _tf, _tdz, _tw)
	_v_panel(b, 0.656, 0.31 if vest else low + 0.06, 0.09, 0.007, shirt, _tf, _tdz, _tw)
	for y in [0.494, 0.438, 0.382]:
		_stud(b, 0, y, 0.0065, 0.013, black)
	var lapel := PackedVector2Array([Vector2(0.066, 0.622), Vector2(0.111, 0.604),
		Vector2(0.097, 0.545), Vector2(0.176, 0.58), Vector2(0.133, 0.44),
		Vector2(0.024, low + 0.01), Vector2(0.0, low)])
	if cfg.get("shawl", false):
		lapel = PackedVector2Array([Vector2(0.066, 0.622), Vector2(0.102, 0.603),
			Vector2(0.127, 0.563), Vector2(0.135, 0.517), Vector2(0.123, 0.442),
			Vector2(0.095, 0.356), Vector2(0.041, 0.226), Vector2(0.0, low)])
	for side in [-1, 1]:
		var shape := lapel if side > 0 else _mirror(lapel)
		_decal(b, _shift(shape, Vector2(side * 0.006, -0.009)), _chest_pt, 0.009, _tone(coat, 0.54))
		_decal(b, shape, _chest_pt, 0.014, silk)
		_panel(b, [Vector2(0.005 * side, 0.649), Vector2(0.064 * side, 0.633),
			Vector2(0.044 * side, 0.54)], 0.016, _tone(shirt, 1.18))
		# Folded wings of the bow stand proud of the white shirt.
		var wing := PackedVector2Array([Vector2(0, 0.599), Vector2(side * 0.058, 0.622),
			Vector2(side * 0.064, 0.606), Vector2(side * 0.059, 0.555), Vector2(0, 0.573)])
		_raised(b, wing, 0.026, black)
		_panel(b, [Vector2(0.012 * side, 0.581), Vector2(0.053 * side, 0.594),
			Vector2(0.041 * side, 0.578)], 0.029, Color("#242631"))
		if double:
			for y in [0.138, 0.242, 0.346]:
				_stud(b, side * 0.062, y, 0.011, 0.009, _tone(silk, 1.39))
	if not double:
		_stud(b, 0, 0.137, 0.011, 0.009, _tone(silk, 0.68))
		if not vest:
			for y in [0.19, 0.212, 0.234]:
				_panel(b, [Vector2(-0.02, y), Vector2(0.02, y), Vector2(0.02, y + 0.005),
					Vector2(-0.02, y + 0.005)], 0.012, _tone(black, 1.42))
	_raised(b, PackedVector2Array([Vector2(-0.015, 0.604), Vector2(0.015, 0.604), Vector2(0.014, 0.569),
		Vector2(-0.014, 0.569)]), 0.033, Color("#171a22"))
	# Pocket square and a pale carnation on selected jackets.
	_panel(b, [Vector2(0.132, 0.403), Vector2(0.145, 0.431), Vector2(0.151, 0.417),
		Vector2(0.169, 0.437), Vector2(0.172, 0.406)], 0.01, shirt)
	if cfg.get("boutonniere", false):
		for j in 6:
			var a := j * TAU / 6.0
			_stud(b, 0.101 + 0.012 * cos(a), 0.487 + 0.012 * sin(a), 0.012, 0.023, shirt)
		_stud(b, 0.101, 0.487, 0.009, 0.026, Color("#b99861"))


func _stud(b, x: float, y: float, radius: float, lift: float, shade: Color) -> void:
	var loop := PackedVector2Array()
	for i in 10:
		loop.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 10.0) * radius)
	_raised(b, loop, lift, shade)


func _raised(b, loop: PackedVector2Array, lift: float, shade: Color) -> void:
	var face := PackedVector3Array()
	var back := PackedVector3Array()
	for p in loop:
		var point := _chest_pt(p.x, p.y, lift)
		face.append(point)
		back.append(point + Vector3.FORWARD * (lift + 0.008))
	b.loft(face, back, shade)


# The narrow silk braid shares each trouser panel's joint and cuff motion.
func _braid(b, side: float, widths: Array, trousers: Color) -> void:
	var direction := Vector3.RIGHT * side
	var edge := Vector3.BACK * 0.008
	var silk := _tone(trousers, 1.28)
	var last := Vector3.ZERO
	for row in widths:
		var p := Vector3((row[1] + 0.0015) * side, row[0], -0.003)
		if last != Vector3.ZERO:
			b.quad(last - edge, last + edge, p + edge, p - edge, silk, direction)
		last = p


func _build_thigh(b, lw: float, trousers: Color) -> void:
	super._build_thigh(b, lw, trousers)
	_braid(b, -1.0 if b.root == hips[0] else 1.0, [
		[-THIGH, lerpf(0.06, 0.072, lw)], [-0.15, lerpf(0.068, 0.08, lw)], [0.04, 0.068],
	], trousers)


func _build_shin(b, lw: float, trousers: Color) -> void:
	super._build_shin(b, lw, trousers)
	var width := lerpf(0.055, 0.069, lw)
	_braid(b, -1.0 if b.root == knees[0] else 1.0, [
		[-SHIN - 0.015, width], [-SHIN + 0.046, width + 0.004], [-SHIN + 0.074, width],
		[-SHIN + 0.16, width + 0.003], [-0.104, width + 0.005], [0.0, lerpf(0.06, 0.072, lw)],
	], trousers)
