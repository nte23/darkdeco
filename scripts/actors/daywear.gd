extends "res://scripts/actors/evening_rig.gd"
## Day coats and skirt suits on the evening guests' skeleton. Jacket edges
## meet the skirt at the natural waist, above the moving hip and knee folds.
const OUTFITS := [
	{"title": "Glockenhut und Wollmantel · 1928", "year": 20, "height_scale": 0.94,
		"dress": "#405655", "trim": "#c4ab80", "hair": "#211a19", "hairstyle": "bob",
		"millinery": "cloche", "felt": "#1b3132", "collar": "fur", "facing": "#262528", "cut": "cocoon"},
	{"title": "Reisemantel mit Seidenschal · 1936", "year": 30, "height_scale": 1.0,
		"dress": "#786553", "trim": "#d2bb92", "hair": "#593929", "hairstyle": "wave",
		"millinery": "tilt", "felt": "#423633", "collar": "scarf", "facing": "#304448", "cut": "belted", "bag": true},
	{"title": "Marineblaues Kostüm · 1947", "year": 30, "height_scale": 0.965,
		"dress": "#283950", "trim": "#b2a57d", "hair": "#1b1617", "hairstyle": "wave",
		"millinery": "beret", "felt": "#1d2732", "collar": "notch", "facing": "#4c5d6b", "cut": "suit", "bag": true},
	{"title": "Taillierter Stadtmantel · 1953", "year": 50, "height_scale": 0.955,
		"dress": "#505263", "trim": "#b7ad99", "hair": "#221a16", "hairstyle": "bun",
		"millinery": "wide", "felt": "#242631", "collar": "notch", "facing": "#262433", "cut": "flare"},
	{"title": "Pillbox und Schößchen · 1956", "year": 50, "height_scale": 0.92,
		"dress": "#756559", "trim": "#c9bea3", "hair": "#684e38", "hairstyle": "wave",
		"millinery": "pillbox", "felt": "#54403b", "collar": "fur", "facing": "#423432", "cut": "suit", "bag": true},
	{"title": "Zweireiher mit Samtkragen · 1939", "year": 30, "height_scale": 0.99,
		"dress": "#24444b", "trim": "#b09c73", "hair": "#171519", "hairstyle": "wave",
		"millinery": "none", "felt": "#122129", "collar": "notch", "facing": "#142b30", "cut": "double"},
]
const WAIST := 0.174


func setup_day(p_world, settings: Dictionary, i: int) -> void:
	var outfit: Dictionary = OUTFITS[i].duplicate()
	outfit.gloves = true
	outfit.skirt_ease = 0.122 if outfit.cut == "flare" else 0.048
	_setup_look(p_world, settings, outfit, i + 2)


func _hairdress(b) -> void:
	super._hairdress(b)
	var style: String = cfg.millinery
	if style == "none":
		return
	var felt := _col("felt", "#182129")
	var radius := 0.12
	var slope := -0.07
	var rise := 0.196
	var crown := 0.105
	var brim := 0.0
	match style:
		"cloche":
			rise = 0.164
			crown = 0.134
			brim = 0.037
		"tilt":
			slope = 0.33
			brim = 0.051
			rise = 0.214
		"wide":
			brim = 0.113
			crown = 0.083
		"pillbox":
			slope = -0.19
			radius = 0.106
			rise = 0.231
			crown = 0.085
		"beret":
			slope = 0.25
			rise = 0.212
	var course := func(height: float, width: float, offset := 0.0) -> PackedVector3Array:
		var circle := ring(rise + height, 0.048, width, width * 1.06, width * 1.04, 28, offset)
		for j in circle.size():
			circle[j].y += slope * circle[j].x
		return circle
	if brim > 0.0:
		var drop := -0.039 if style == "cloche" else -0.009
		stack(b, [course.call(drop - 0.009, radius + brim), course.call(drop, radius + brim),
			course.call(0.012, radius * 0.9)], felt)
	if style == "beret":
		stack(b, [course.call(-0.02, radius), course.call(0.026, 0.15, -0.022),
			course.call(0.056, 0.135, -0.02), course.call(0.077, 0.05)], felt)
	else:
		var taper := 0.99 if style == "pillbox" else 0.83
		stack(b, [course.call(-0.012, radius), course.call(0.036, radius),
			course.call(crown * 0.83, radius * taper), course.call(crown, radius * taper * 0.79)], felt)
		stack(b, [course.call(0.011, radius + 0.002), course.call(0.03, radius + 0.002)],
			trim if style in ["tilt", "wide"] else _tone(felt, 1.45))
	var pin := Vector3(-radius * 0.81, rise - slope * radius * 0.81 + 0.027, 0.124)
	_oval(b, pin, Vector3(0.016, 0.024, 0.012), trim)


func _bodice(b) -> void:
	var facing := _col("facing", "#22252c")
	var waist := 0.167 if cfg.cut == "cocoon" else 0.128
	stack(b, [ring(0.43, 0, 0.099, 0.091, 0.089, 16),
		ring(0.535, 0, 0.058, 0.063, 0.061, 16), ring(0.606, 0, 0.044, 0.05, 0.05, 16)], skin)
	var body := [ring(0.032, 0, waist + 0.016, 0.119, 0.123, 24),
		ring(WAIST - WAIST_Y, 0, waist, 0.115, 0.115, 24),
		ring(0.21, 0, waist + 0.014, 0.13, 0.122, 24),
		ring(0.326, 0.007, 0.176, 0.151, 0.128, 24),
		ring(0.428, 0, 0.201, 0.126, 0.118, 24), ring(0.466, 0, 0.193, 0.105, 0.098, 24),
		ring(0.507, 0.003, 0.074, 0.075, 0.074, 24)]
	stack(b, body, cloth)
	if cfg.collar == "fur":
		stack(b, [ring(0.385, 0.006, 0.194, 0.151, 0.145, 24),
			ring(0.451, 0.008, 0.222, 0.169, 0.157, 24),
			ring(0.507, 0, 0.165, 0.13, 0.134, 24),
			ring(0.541, 0, 0.083, 0.085, 0.094, 24)], facing)
		_oval(b, Vector3(0.077, 0.431, 0.163), Vector3(0.026, 0.022, 0.012), trim)
	else:
		# A folded blouse under the lapels and a rolled notch at each shoulder.
		var blouse := Color("#c0b59b") if cfg.collar != "scarf" else facing
		stack(b, [ring(0.242, 0.136, 0.008, 0.016, 0.026),
			ring(0.325, 0.121, 0.049, 0.048, 0.045),
			ring(0.405, 0.105, 0.078, 0.042, 0.051),
			ring(0.469, 0.072, 0.078, 0.047, 0.054),
			ring(0.503, 0.054, 0.059, 0.037, 0.051)], blouse)
		for side in [-1, 1]:
			var folds: Array = []
			for row in [[0.238, 0.009, 0.149, 0.013], [0.368, 0.077, 0.14, 0.044],
					[0.422, 0.108, 0.109, 0.051], [0.438, 0.09, 0.104, 0.027],
					[0.472, 0.095, 0.079, 0.048], [0.516, 0.063, 0.042, 0.024]]:
				folds.append(ring(row[0], row[2], row[3], 0.021, 0.051, 12, row[1] * side))
			stack(b, folds, facing)
		if cfg.collar == "scarf":
			stack(b, [ring(0.449, 0.028, 0.118, 0.119, 0.135, 20),
				ring(0.489, 0, 0.132, 0.112, 0.108, 20), ring(0.535, 0, 0.078, 0.078, 0.088, 20)], facing)
			_oval(b, Vector3(-0.032, 0.45, 0.133), Vector3(0.044, 0.044, 0.034), facing)
			stack(b, [ring(0.225, 0.148, 0.05, 0.021, 0.028, 12, -0.069),
				ring(0.351, 0.164, 0.035, 0.016, 0.023, 12, -0.051),
				ring(0.453, 0.131, 0.026, 0.016, 0.026, 12, -0.032)], facing)
	if cfg.cut == "suit" and cfg.collar == "notch":
		_oval(b, Vector3(0, 0.449, 0.131), Vector3(0.02, 0.018, 0.01), trim)
		for y in [0.344, 0.383]:
			_oval(b, Vector3(0, y, 0.165 - (y - 0.344) * 0.31), Vector3.ONE * 0.006, facing)
	var double: bool = cfg.cut in ["double", "belted"]
	for x in ([-0.043, 0.043] if double else [0.0]):
		for y in [0.18, 0.265, 0.35]:
			if (y > 0.30 and cfg.collar != "fur") or (y > 0.21 and not double and cfg.collar == "notch"):
				continue
			var depth := lerpf(0.129, 0.159, (y - 0.18) / 0.17) - absf(x) * 0.12
			_oval(b, Vector3(x, y, depth), Vector3(0.011, 0.011, 0.008), trim)


func _skirt() -> void:
	var b = _builder(pelvis)
	var suit: bool = cfg.cut == "suit"
	var full: bool = year == 50 and not suit
	var top := 0.168 if year == 20 else 0.133
	var width := 0.324 if full else (0.222 if suit or year == 20 else 0.248)
	var hem := -0.55 if suit else (-0.705 if cfg.cut == "belted" else -0.647)
	var rows: Array = []
	for section in [[hem, width, width * 0.92], [-0.423, width * 0.95, width * 0.88],
			[-0.189, 0.24 if full else 0.201, 0.191], [-0.054, 0.187, 0.163],
			[0.058, top + 0.028, 0.145], [WAIST + 0.015, top, 0.119]]:
		var y: float = section[0]
		var loop := ring(y, 0, section[1], section[2], section[2], 32)
		var pleat := smoothstep(0.0, 0.67, -y)
		for j in 32:
			var a := j * TAU / 32.0
			var fold := (0.023 if full else 0.009) * pleat * cos(a * 8.0)
			loop[j] += Vector3(fold * sin(a), 0.006 * cos(a * 4) * pleat, fold * cos(a))
		rows.append(loop)
	stack(b, rows, _tone(cloth, 0.63) if suit else cloth)
	if suit:
		stack(b, [ring(-0.129, 0, 0.218, 0.202, 0.192, 24),
			ring(-0.02, 0, 0.194, 0.167, 0.17, 24), ring(WAIST, 0, top + 0.006, 0.128, 0.128, 24)], cloth)
	else:
		# A slim contrasting overlap follows the coat into the walking folds.
		for i in range(1, rows.size()):
			var p: Vector3 = rows[i - 1][0] + Vector3.BACK * 0.003
			var q: Vector3 = rows[i][0] + Vector3.BACK * 0.003
			var seam := Vector3.RIGHT * 0.009
			b.quad(p, p + seam, q + seam, q, _tone(cloth, 0.62), Vector3.BACK)
	if year != 20:
		var band := _tone(cloth, 0.65)
		stack(b, [ring(0.145, 0, top + 0.014, 0.141, 0.141, 24),
			ring(0.193, 0, top + 0.005, 0.132, 0.129, 24)], band)
		_oval(b, Vector3(0.021, 0.169, 0.139), Vector3(0.032, 0.021, 0.009), trim)
	_finish(b, 47.0)
	_dress_mesh = pelvis.get_child(-1) as MeshInstance3D


func _limbs(i: int) -> void:
	super._limbs(i)
	shoulders[i].position.x = -0.183 if i == 0 else 0.183
	var b = _builder(shoulders[i])
	stack(b, [ring(-UPPER_ARM - 0.023, 0, 0.05, 0.051, 0.053),
		ring(-0.109, 0, 0.06, 0.063, 0.063), ring(0, 0, 0.061, 0.063, 0.06),
		ring(0.038, 0, 0.035, 0.039, 0.039)], cloth)
	_finish(b)
	b = _builder(elbows[i])
	var cuff := -FOREARM + (0.057 if cfg.cut == "suit" else 0.008)
	stack(b, [ring(cuff, 0, 0.044, 0.044, 0.046), ring(-0.095, 0, 0.049, 0.054, 0.052),
		ring(0.023, 0, 0.049, 0.05, 0.051)], cloth)
	stack(b, [ring(cuff, 0, 0.048, 0.048, 0.048), ring(cuff + 0.045, 0, 0.05, 0.05, 0.05)],
		_col("facing", "#152129") if cfg.collar == "fur" else _tone(cloth, 0.78))
	if i == 1 and cfg.get("bag", false):
		_handbag(b)
	_finish(b)


func _handbag(b) -> void:
	# Two short handles meet in the gloved palm. The bag hangs outside the hip.
	var leather := _col("felt", "#181719")
	var palm := Vector3(0.012, -FOREARM - 0.069, 0.021)
	var center := palm + Vector3(0.062, -0.112, -0.005)
	for side in [-1, 1]:
		var apex := palm + Vector3(0.013 * side, 0, 0)
		var mount := center + Vector3(0.022 * side, 0, 0)
		for end in [-1, 1]:
			var corner := apex + Vector3(0.026, -0.025, 0.058 * end)
			b.beam(apex, corner, 0.009, 0.009, leather)
			b.beam(corner, mount + Vector3(0, 0, 0.069 * end), 0.009, 0.009, leather)
	stack(b, [ring(center.y - 0.147, center.z, 0.057, 0.136, 0.136, 12, center.x),
		ring(center.y - 0.023, center.z, 0.041, 0.116, 0.116, 12, center.x),
		ring(center.y, center.z, 0.027, 0.099, 0.099, 12, center.x)], leather)
	b.beam(center + Vector3.FORWARD * 0.096, center + Vector3.BACK * 0.096, 0.014, 0.011, trim)
	_oval(b, center + Vector3.UP * 0.009, Vector3(0.014, 0.012, 0.014), trim)
