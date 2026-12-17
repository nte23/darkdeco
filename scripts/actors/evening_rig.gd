extends "res://scripts/actors/npc_rig.gd"
## Evening wardrobe using the shared pelvis, joints, face and walk cycle.
## Heights and radii are in metres. Decade controls the cut, not the colours.
const LOOKS := [
	{"title": "Perlenfransen · 1925", "year": 20, "dress": "#284a50", "trim": "#afa488",
		"hair": "#191415", "hairstyle": "bob", "neckline": "scoop", "fringe": true, "height_scale": 0.92},
	{"title": "Silberlamé · 1932", "year": 30, "dress": "#75858a", "trim": "#c7c4ad",
		"hair": "#47332a", "hairstyle": "wave", "neckline": "cowl", "gloves": true, "height_scale": 0.985},
	{"title": "Mitternacht · 1954", "year": 50, "dress": "#1c2a43", "trim": "#a2adad",
		"hair": "#735d42", "hairstyle": "bun", "neckline": "heart", "gloves": true, "height_scale": 0.945},
	{"title": "Charleston · 1926", "year": 20, "dress": "#463848", "trim": "#b9a184",
		"hair": "#2c201a", "hairstyle": "bob", "neckline": "vee", "fringe": true, "height_scale": 0.96},
	{"title": "Wasserfall · 1936", "year": 30, "dress": "#285556", "trim": "#91a7a0",
		"hair": "#191719", "hairstyle": "bun", "neckline": "cowl", "stole": true, "height_scale": 1.0},
	{"title": "Champagner · 1956", "year": 50, "dress": "#948473", "trim": "#433b37",
		"hair": "#251f1e", "hairstyle": "wave", "neckline": "boat", "gloves": true, "height_scale": 0.93},
	{"title": "Onyx · 1928", "year": 20, "dress": "#171e28", "trim": "#b3b8ad",
		"hair": "#554034", "hairstyle": "bob", "neckline": "scoop", "gloves": true, "height_scale": 0.94},
	{"title": "Rauchblau · 1934", "year": 30, "dress": "#38485e", "trim": "#aaa798",
		"hair": "#675542", "hairstyle": "wave", "neckline": "vee", "height_scale": 0.97},
	{"title": "Jade · 1957", "year": 50, "dress": "#346465", "trim": "#ad9877",
		"hair": "#171517", "hairstyle": "bun", "neckline": "heart", "height_scale": 0.945},
	{"title": "Nachtviolett · 1938", "year": 30, "dress": "#433545", "trim": "#bba991",
		"hair": "#201a18", "hairstyle": "bun", "neckline": "boat", "stole": true, "gloves": true, "height_scale": 0.965},
]
var _dress_mesh: MeshInstance3D
var cloth: Color
var trim: Color
var skin: Color
var hair: Color
var year: int


func setup_guest(p_world, settings: Dictionary, index: int) -> void:
	_setup_look(p_world, settings, LOOKS[index], index)


func _setup_look(p_world, settings: Dictionary, outfit: Dictionary, index: int) -> void:
	var look := settings.duplicate()
	look.merge(outfit, true)
	year = look.year
	look.merge({"detail": 3, "hat_on": false, "torso_w": 0.83, "stride": 0.78,
		"arm_swing": 10.0, "elbow": 13.0, "toe_off": 16.0,
		"skin": ["#a79681", "#8d725f", "#b39a82", "#816452", "#ae9075"][index % 5]}, true)
	setup_outfit(p_world, look, "Riemchenpumps" if year == 20 else "Pumps", INK)
	scale = Vector3.ONE * float(look.height_scale)


func _build_meshes() -> void:
	cloth = _col("dress", "#254354")
	trim = _col("trim", "#aba087")
	skin = _col("skin", "#a59887")
	hair = _col("hair", "#17191c")
	neck.scale = Vector3(0.91, 0.95, 0.96)
	var head = _builder(neck)
	_build_head(head, skin)
	_hairdress(head)
	_finish(head, 52.0)
	var body = _builder(torso)
	_bodice(body)
	_finish(body, 52.0)
	_skirt()
	for i in 2:
		hips[i].position.x = -0.062 if i == 0 else 0.062
		_limbs(i)


func _oval(b, c: Vector3, r: Vector3, color: Color) -> void:
	var slices: Array = []
	if r.x < 0.015:
		for t in [-0.9, 0.0, 0.9]:
			var w := 1.0 if t == 0.0 else 0.42
			slices.append(ring(c.y + t * r.y, c.z, w * r.x, w * r.z, w * r.z, 7, c.x))
		stack(b, slices, color)
		return
	for t in [-0.98, -0.62, 0.0, 0.62, 0.98]:
		var f := sqrt(1.0 - t * t)
		slices.append(ring(c.y + t * r.y, c.z, f * r.x, f * r.z, f * r.z, 12, c.x))
	stack(b, slices, color)


func _hairdress(b) -> void:
	var bob: bool = cfg.hairstyle == "bob"
	var up: bool = cfg.hairstyle == "bun"
	# Sculpt the hairline around the existing head, leaving the face blank.
	var layers: Array = []
	for f in [0.0, 0.14, 0.57, 0.75, 0.86, 0.95, 1.0]:
		var rim := PackedVector3Array()
		for j in 32:
			var a := TAU * j / 32.0
			var edge := lerpf(0.028 if bob else 0.091, 0.192, smoothstep(0.32, 0.75, cos(a)))
			edge += 0.018 * sin(2 * a) + (0.008 * cos(5 * a) if not up else 0.0)
			var y := lerpf(edge, 0.26, f)
			var p := _hp(clampf(y, 0.09, 0.24), a, 0.009)
			p.y = y
			p.x *= 1.14 if bob else 1.035
			if y > 0.243:
				var scale_at_crown := lerpf(1.0, 0.42, smoothstep(0.243, 0.26, y))
				p.x *= scale_at_crown
				p.z = lerpf(0.05, p.z, scale_at_crown)
			if f < 0.2 and bob:
				p.x += 0.011 * sin(a)
				p.z -= 0.022 * (1.0 - smoothstep(0.1, 0.5, cos(a)))
			rim.append(p)
		layers.append(rim)
	stack(b, layers, hair)
	_oval(b, Vector3(-0.027, 0.222, 0.103), Vector3(0.063, 0.045, 0.052), _tone(hair, 1.15))
	if up:
		var bun_y := 0.11 if cfg.get("millinery", "") == "wide" else 0.207
		_oval(b, Vector3(0, bun_y, -0.047), Vector3(0.078, 0.083, 0.069), hair)
		_oval(b, Vector3(0.062, bun_y - 0.004, -0.074), Vector3(0.019, 0.019, 0.018), trim)
	elif bob and not cfg.has("millinery"):
		stack(b, [ring(0.183, 0.05, 0.104, 0.103, 0.105, 24),
			ring(0.198, 0.05, 0.102, 0.102, 0.102, 24)], trim)
		_oval(b, Vector3(-0.092, 0.193, 0.09), Vector3(0.018, 0.028, 0.021), trim)
	elif not bob:
		for side in [-1, 1]:
			for j in 3:
				_oval(b, Vector3(side * (0.073 + 0.006 * j), 0.18 - 0.058 * j, 0.032 - 0.024 * j),
					Vector3(0.04, 0.056, 0.064), _tone(hair, 1.0 + 0.14 * (j % 2)))
	for side in [-1, 1]:
		_oval(b, Vector3(side * 0.082, 0.078, 0.064), Vector3(0.009, 0.019, 0.009), trim)


func _bodice(b) -> void:
	# Neck and shoulders are continuous under the neckline.
	stack(b, [ring(0.34 - WAIST_Y, 0, 0.128, 0.094, 0.096, 20),
		ring(0.508 - WAIST_Y, 0, 0.179, 0.113, 0.1, 20),
		ring(0.55 - WAIST_Y, 0, 0.174, 0.093, 0.094, 20),
		ring(0.594 - WAIST_Y, 0, 0.058, 0.062, 0.063, 20),
		ring(0.664 - WAIST_Y, 0, 0.043, 0.046, 0.05, 20)], skin)
	var straight := year == 20
	var waist := 0.148 if straight else 0.112
	var sections := [ring(0.026, 0, waist + 0.006, 0.106, 0.102, 24),
		ring(0.11, 0, waist, 0.106, 0.103, 24), ring(0.20, 0, waist + 0.009, 0.12, 0.11, 24),
		ring(0.325, 0.01, 0.163, 0.145, 0.126, 24)]
	var contour := ring(0.415, 0.011, 0.165, 0.126, 0.124, 24)
	for j in 24:
		var a := TAU * j / 24.0
		var point := absf(sin(a))
		match cfg.neckline:
			"heart": contour[j].y += 0.042 * sin(PI * point) - 0.023 * point
			"boat": contour[j].y += 0.046 + 0.02 * point
			"vee": contour[j].y += 0.125 * point - 0.073
			_: contour[j].y += 0.095 * point * point - 0.037
	sections.append(contour)
	stack(b, sections, cloth)
	var lip := contour.duplicate()
	var base := contour.duplicate()
	for j in 24:
		lip[j] *= Vector3(1.025, 1.0, 1.025)
		base[j] = lip[j] - Vector3.UP * 0.019
		base[j].z *= 1.05
	stack(b, [base, lip], trim if straight else _tone(cloth, 1.38))
	if straight or cfg.neckline in ["cowl", "vee"]:
		for side in [-1, 1]:
			stack(b, [ring(0.341, 0.064, 0.021, 0.054, 0.128, 10, side * 0.125),
				ring(0.493, 0.0, 0.022, 0.085, 0.087, 10, side * 0.131),
				ring(0.517, 0, 0.018, 0.045, 0.054, 10, side * 0.118)], cloth)
	if cfg.get("stole", false):
		stack(b, [ring(0.373, 0.002, 0.237, 0.153, 0.152, 24), ring(0.436, 0.01, 0.252, 0.165, 0.17, 24),
			ring(0.485, 0, 0.214, 0.135, 0.131, 24)], _tone(trim, 0.76))
		_oval(b, Vector3(0.142, 0.439, 0.144), Vector3(0.024, 0.019, 0.018), trim)
	else:
		_necklace(b)


func _necklace(b) -> void:
	# Follow the curve of the shoulders into the hollow above the neckline.
	var strand := []
	for j in 17:
		var t := (j - 8) / 8.0
		var drop := 1.0 - absf(t)
		var y := 0.505 - (0.034 if cfg.neckline == "boat" else 0.061) * drop
		var z := 0.054 + 0.062 * (1.0 - t * t)
		if cfg.neckline == "boat":
			z += 0.029 * drop
		strand.append(Vector3(0.073 * t, y, z))
	for j in strand.size():
		var p: Vector3 = strand[j]
		_oval(b, p, Vector3.ONE * (0.0058 if j != 8 else 0.011), trim)
		if j > 0:
			b.beam(strand[j - 1], p, 0.002, 0.002, trim)


func _skirt() -> void:
	var b = _builder(pelvis)
	var profile: Array
	var pleat: float
	match year:
		20:
			profile = [[-0.534, 0.206, 0.189], [-0.41, 0.19, 0.177], [-0.16, 0.19, 0.17], [0.0, 0.169, 0.143], [0.16, 0.15, 0.12]]
			pleat = 0.004
		30:
			profile = [[-0.838, 0.308, 0.344], [-0.64, 0.232, 0.216], [-0.442, 0.195, 0.189],
				[-0.18, 0.19, 0.169], [-0.038, 0.171, 0.146], [0.184, 0.12, 0.114]]
			pleat = 0.032
		_:
			profile = [[-0.623, 0.34, 0.305], [-0.38, 0.313, 0.27], [-0.14, 0.244, 0.225],
				[0.045, 0.18, 0.166], [0.19, 0.117, 0.111]]
			pleat = 0.024
	var rows: Array = []
	for row in profile:
		var y: float = row[0]
		var loop := ring(y, 0, row[1], row[2], row[2], 32)
		for j in 32:
			var a := j * TAU / 32.0
			var edge := smoothstep(0.0, 0.7, -y)
			var depth := edge * pleat * cos(a * 8 + 1.6 * y)
			loop[j] += Vector3(depth * sin(a), edge * 0.012 * sin(a * 4), depth * cos(a))
		rows.append(loop)
	var satin := func(p: Vector3, _n: Vector3) -> Color:
		var highlight := sin(atan2(p.x, p.z) * 8 + 1.6 * p.y)
		return _tone(cloth, 1.19 if highlight > 0.67 else (0.82 if highlight < -0.5 else 1.0))
	stack(b, rows, satin)
	var belt: float = -0.06 if year == 20 else 0.169
	var width := 0.187 if year == 20 else 0.129
	stack(b, [ring(belt - 0.018, 0, width, width * 0.9, width * 0.9, 24),
		ring(belt + 0.02, 0, width - 0.004, width * 0.88, width * 0.88, 24)], trim if year != 30 else _tone(cloth, 1.35))
	_oval(b, Vector3(width * 0.66, belt + 0.004, width * 0.69), Vector3(0.027, 0.027, 0.021), trim)
	if year == 20:
		# Scalloped beadwork and two tiers of alternating fringe.
		for k in 2:
			var upper := ring(-0.174 - 0.163 * k, 0, 0.196 + 0.003 * k, 0.177 + 0.003 * k, 0.177 + 0.003 * k, 48)
			var lower := upper.duplicate()
			for j in 48:
				var fall := 0.047 * cos(j * PI / 4)
				upper[j].y += fall
				lower[j].y = upper[j].y - 0.013
			b.loft(lower, upper, trim, false)
			if cfg.get("fringe", false):
				for j in range(0, 48, 2):
					var p := lower[j]
					var q := lower[j + 1]
					var tail := Vector3(0, -0.107, 0)
					var flare := Vector3(1.043, 1, 1.043)
					b.quad(p, q, q * flare + tail, p * flare + tail, _tone(trim, 0.68), Vector3(p.x, 0, p.z).normalized())
	_finish(b, 38.0)
	_dress_mesh = pelvis.get_child(-1) as MeshInstance3D


func _skirt_walk(amount: float, _speed01: float, _swing: Vector2 = Vector2.ZERO) -> void:
	# Leave the belt fixed. The skirt clears both legs as the knees alternate.
	var reach := 0.0
	var back := 0.0
	for leg in 2:
		for y in [-0.3, -0.4, -0.54, -0.7]:
			var z := _leg_z_at(leg, y)
			reach = maxf(reach, z)
			back = maxf(back, -z)
	var ease: float = cfg.get("skirt_ease", 0.135 if year == 50 else 0.042)
	var movement := Vector3(maxf(0, reach - ease), maxf(0, back - ease),
		(_leg_k[0].y - _leg_k[1].y) * 0.07 * amount)
	_dress_mesh.set_instance_shader_parameter("skirt_swing", movement)


func _limbs(i: int) -> void:
	var glove := _tone(cloth, 0.68) if cfg.get("gloves", false) else skin
	var stockings := skin.lerp(Color("#19212b"), 0.54)
	var b = _builder(shoulders[i])
	stack(b, [ring(-UPPER_ARM - 0.021, 0, 0.035, 0.037, 0.037), ring(-0.106, 0, 0.044, 0.048, 0.048),
		ring(0, 0, 0.048, 0.053, 0.053), ring(0.04, 0, 0.026, 0.027, 0.028)], skin)
	_finish(b)
	b = _builder(elbows[i])
	stack(b, [ring(-FOREARM, 0, 0.022, 0.024, 0.025), ring(-0.066, 0, 0.036, 0.037, 0.037),
		ring(0.018, 0, 0.031, 0.031, 0.031)], glove)
	stack(b, [ring(-FOREARM - 0.126, 0.025, 0.012, 0.018, 0.021), ring(-FOREARM - 0.06, 0.013, 0.025, 0.039, 0.037),
		ring(-FOREARM + 0.009, 0, 0.021, 0.025, 0.026)], glove)
	stack(b, [ring(-FOREARM + 0.01, 0, 0.028, 0.03, 0.03), ring(-FOREARM + 0.021, 0, 0.028, 0.03, 0.03)], trim)
	_finish(b)
	b = _builder(hips[i])
	stack(b, [ring(-THIGH - 0.022, 0, 0.044, 0.048, 0.043), ring(-0.12, 0, 0.056, 0.063, 0.062),
		ring(0, 0, 0.046, 0.05, 0.05)], stockings)
	_finish(b)
	b = _builder(knees[i])
	stack(b, [ring(-SHIN - 0.02, 0, 0.028, 0.033, 0.032), ring(-0.305, 0, 0.027, 0.032, 0.031),
		ring(-0.143, -0.011, 0.046, 0.052, 0.054), ring(0.027, 0, 0.044, 0.046, 0.046)], stockings)
	_finish(b)
	b = _builder(ankles[i])
	var leather := _tone(cloth, 0.42) if year != 20 else Color(INK)
	# A raised heel, curved instep and a narrow closed toe.
	b.loft(_slab(-0.047, 0.012, -ANKLE_H, -0.001), _slab(-0.024, 0.014, -ANKLE_H, 0.002), leather)
	b.loft(_vamp(-0.054, 0.032, -0.017, 0.027), _vamp(0.036, 0.035, -0.028, 0.014), leather)
	b.loft(_vamp(0.036, 0.035, -0.028, 0.014), _vamp(0.108, 0.046, -0.061, -0.019), stockings)
	b.loft(_vamp(0.074, 0.042, -0.049, -0.009), _vamp(0.135, 0.044, -ANKLE_H, -0.019), leather)
	b.loft(_vamp(0.135, 0.044, -ANKLE_H, -0.019), _vamp(0.192, 0.012, -0.056, -0.035), leather)
	if year == 20:
		stack(b, [ring(0.04, 0, 0.034, 0.042, 0.04), ring(0.054, 0, 0.034, 0.042, 0.04)], leather)
		b.loft(_slab(0.038, 0.008, -0.013, 0.048), _slab(0.102, 0.008, -0.039, -0.012), leather)
	_sole = PackedVector3Array([Vector3(-0.012, -ANKLE_H, -0.047), Vector3(0.012, -ANKLE_H, -0.047),
		Vector3(-0.044, -ANKLE_H, 0.135), Vector3(0.044, -ANKLE_H, 0.135),
		Vector3(-0.012, -0.056, 0.192), Vector3(0.012, -0.056, 0.192)])
	_finish(b)
