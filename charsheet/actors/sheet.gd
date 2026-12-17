extends Node3D
## The detective stands on the central podium between two tiers of guests.
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Wardrobe = preload("res://scripts/actors/wardrobe.gd")
const Evening = preload("res://scripts/actors/evening_rig.gd")
const LEAD := Wardrobe.LEAD
const FRONT := Vector3(0, 0, 2.15)
const LINEUP := [[0, 11, 1, 13, 9, 16, 5, 12, 7, 18], [15, 2, 14, 3, 17, 10, 19, 6, 20, 8]]
const SUITS := Wardrobe.SUITS
const CAST := SUITS + Evening.LOOKS
var stands: Node3D
var figures: Array[Node3D] = []


func setup(world, opts: Dictionary) -> void:
	var base := PersonRig.detective_look({
		"coat": "#16191c", "hat": "#18140f", "skin": "#8a8076", "hand": "#4b4140",
		"hair": "#16120e", "sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"trousers": "#1a1512", "shoes": "#120d0a",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
		"stride": 0.92, "arm_swing": 9.0, "lean": 1.0, "toe_off": 20.0,
		"key": Vector3(0.82, 0.39, 0.36),
	})
	if not opts.has("sheet-turnaround"):
		base.key = Vector3(0.82, 0.39, -0.5)
		var mat := PersonRig.person_material(world)
		mat.set_shader_parameter("key_edge", 0.18)
		mat.set_shader_parameter("lit_mul", Vector3(1.3, 1.15, 1.0))
		mat.set_shader_parameter("lit_add", Vector3(0.12, 0.066, 0.018))
		mat.set_shader_parameter("shadow_mul", Vector3(0.88, 0.9, 0.94))
	if opts.has("sheet-key"):
		var key := String(opts["sheet-key"]).split_floats(",")
		if key.size() == 3:
			base.key = Vector3(key[0], key[1], key[2])
	# Preserve the tooling's old six poses and camera coordinates for head crops.
	var poses := [0, 40, 90, 180, 90, 180] if opts.has("sheet-turnaround") else []
	for i in (SUITS.size() if poses.is_empty() else poses.size()):
		var cfg := base.duplicate()
		if not poses.is_empty() or i == LEAD:
			cfg.coat = opts.get("sheet-coat", cfg.coat)
			cfg.hat_on = opts.get("sheet-hat", "1") != "0"
			cfg.brim_scale = float(opts.get("sheet-brim", cfg.brim_scale))
		cfg.detail = int(opts.get("sheet-detail", cfg.detail))
		cfg.skin = opts.get("sheet-skin", cfg.skin)
		var rig := Wardrobe.new() if poses.is_empty() else PersonRig.new()
		rig.name = "Figure%d" % i
		add_child(rig)
		if poses.is_empty() and i != LEAD:
			rig.setup_suit(world, cfg, i)
		elif poses.is_empty():
			rig.setup_detective(world, cfg)
		else:
			rig.setup(world, cfg)
		if not poses.is_empty():
			rig.position.x = (i - 2.5) * 0.85
			rig.rotation_degrees.y = poses[i]
			if i >= 4:
				rig.pose_walk(0.5, 1.0, 1.0)
			continue
		figures.append(rig)
		_shadow(world, rig)
	if not figures.is_empty():
		for i in Evening.LOOKS.size():
			var guest := Evening.new()
			guest.name = "Guest%d" % i
			add_child(guest)
			guest.setup_guest(world, base, i)
			figures.append(guest)
			_shadow(world, guest)
		_build_stands(world)
		add_to_group("studio_cast")
		arrange(-1)


func _build_stands(world) -> void:
	stands = Node3D.new()
	add_child(stands)
	var b = world.new_builder(stands, "risers")
	b.fog = 0.0
	b.light = 0.0
	for side in [-1, 1]:
		var x: float = 2.85 * side
		b.box_d(x - 2.17, x + 2.17, 0, 2.27, 0.656, 1.4, {"vgrad": [0, 2.27, "#354852", "#506974", 1.0]})
		b.box_d(x - 2.17, x + 2.17, 2.14, 2.265, 0.641, 0.68, "#15242c")
		for y in [2.171, 2.227]:
			b.box_d(x - 2.17, x + 2.17, y, y + 0.009, 0.632, 0.68, "#93836b")
		b.box_d(x - 2.17, x + 2.17, 2.27, 5.6, 1.30, 1.36, {"vgrad": [2.27, 5.5, "#5b727a", "#1a2c36", 1.0]})
		for j in 3:
			var edge: float = side * (4.68 + j * 0.085)
			b.box_d(edge - 0.007, edge + 0.007, 2.27, 5.6, 1.27, 1.31, "#879695")
	for i in range(-5, 6):
		var x: float = i * 0.131
		var h := 4.66 - absf(i) * 0.154
		b.box_d(x - 0.066, x + 0.066, 0, h, 1.11, 1.38, "#1b2b32")
		b.box_d(x - 0.058, x + 0.058, 0.05, h - 0.023, 1.09, 1.11, {"vgrad": [0, h, "#71523b", "#ffd299", 1.0]})
	b.box_d(-0.355, 0.355, 0, 0.49, -4.01, -3.15, {"all": "#12222b", "top": "#293740"})
	b.box_d(-0.355, 0.355, 0.441, 0.451, -4.02, -4.0, "#bb9569")
	b.commit()


func arrange(selected: int) -> void:
	stands.visible = selected < 0
	for i in figures.size():
		var rig := figures[i]
		rig.visible = selected < 0 or i == selected
		rig.rotation.y = 0
		rig.position = FRONT
	if selected < 0:
		figures[LEAD].position = Vector3(0, 0.49, 3.65)
		figures[LEAD].rotation_degrees.y = CAST[LEAD].angle
		for row in LINEUP.size():
			for slot in LINEUP[row].size():
				var i: int = LINEUP[row][slot]
				var side := -1 if slot < 5 else 1
				var x: float = (slot - 4.5) * 0.717 + side * 0.631
				var rig := figures[i]
				rig.position = Vector3(x, 0, 0) if row == 0 else Vector3(x * 1.1, 2.27, -0.83)
				rig.rotation_degrees.y = -side * absf(float(CAST[i].get("angle", 8 + slot % 3 * 7)))
	rest(selected)


func rest(selected: int) -> void:
	for i in figures.size():
		var rig := figures[i]
		var side := i - LEAD
		rig.pose_walk(0.0 if side < 0 else 0.5, 0.0 if selected >= 0 else 0.26, 0.0)


func _shadow(world, rig: Node3D) -> void:
	var b = world.new_builder(rig, "shadow")
	b.fog = 0.0
	b.light = 0.0
	var points := PackedVector3Array()
	for i in 12:
		var a := TAU * i / 12.0
		points.append(Vector3(0.225 * sin(a), 0.002, 0.24 * cos(a) + 0.05))
	b.poly(points, "#090f13", Vector3.UP)
	b.commit()
