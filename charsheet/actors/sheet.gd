extends Node3D
## Left to right, with the detective in the centre and closer to the lens.
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Wardrobe = preload("res://charsheet/wardrobe.gd")
const LEAD := 4
const FRONT := Vector3(0, 0, 2.15)
const CAST := [
	{"title": "Zweireiher", "angle": 35, "height_scale": 0.93, "cut": "short", "coat": "#283840", "brim_scale": 0.88, "legs_w": 0.54,
		"footwear": Wardrobe.CHELSEA, "leather": "#49362c"},
	{"title": "Abendanzug", "angle": 12, "height_scale": 1.04, "cut": "suit", "coat": "#141e26", "tie": "#324753", "hat_on": false, "legs_w": 0.5,
		"footwear": Wardrobe.OXFORD, "leather": "#21272c"},
	{"title": "Stehkragen", "angle": -8, "height_scale": 0.97, "cut": "closed", "coat": "#3b474b", "hat": "#2a343a", "torso_w": 1.07,
		"footwear": Wardrobe.BOOTS, "leather": "#302827"},
	{"title": "Stadtmantel", "angle": 23, "height_scale": 1.01, "cut": "trench", "coat": "#293539", "hat_on": false, "hem_y": -0.42,
		"footwear": Wardrobe.LOAFER, "leather": "#4a332b"},
	{"title": "Detektiv", "angle": -9, "cut": "trench", "coat": "#16191c"},
	{"title": "Kurzmantel", "angle": -20, "height_scale": 0.96, "cut": "short", "coat": "#35444c", "hat_on": false, "legs_w": 0.42,
		"footwear": Wardrobe.BOOTS, "leather": "#222c31"},
	{"title": "Geschlossener Trenchcoat", "angle": 7, "height_scale": 1.045, "cut": "closed", "coat": "#17252c", "hat_on": false, "hem_y": -0.59,
		"footwear": Wardrobe.CHELSEA, "leather": "#25272a"},
	{"title": "Anzug mit Fedora", "angle": -11, "height_scale": 0.95, "cut": "suit", "coat": "#29373d", "hat": "#1a252a", "tie": "#131a1f", "brim_scale": 1.05,
		"footwear": Wardrobe.SPECTATOR, "leather": "#1a2127"},
	{"title": "Reisemantel", "angle": -38, "height_scale": 1.02, "cut": "trench", "coat": "#23313c", "brim_scale": 0.96, "hem_y": -0.61,
		"footwear": Wardrobe.LOAFER, "leather": "#303940"},
]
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
	for i in (CAST.size() if poses.is_empty() else poses.size()):
		var cfg := base.duplicate()
		if poses.is_empty() and i != LEAD:
			cfg.merge({"brim_scale": 1.0, "shirt": "#b2ada0", "tie": "#1b2a34", "sweater": "#101d25",
				"trousers": "#172027", "hair": "#15191b"}, true)
			cfg.merge(CAST[i], true)
			if cfg.cut == "suit":
				cfg.merge({"hem_y": -0.085, "hem_side": 0.177, "hem_front": 0.157,
					"hem_back": 0.15, "trousers": cfg.coat}, true)
			elif cfg.cut == "short":
				cfg.merge({"hem_y": -0.279, "hem_side": 0.206, "hem_back": 0.18}, true)
		else:
			cfg.coat = opts.get("sheet-coat", cfg.coat)
			cfg.hat_on = opts.get("sheet-hat", "1") != "0"
			cfg.brim_scale = float(opts.get("sheet-brim", cfg.brim_scale))
		cfg.detail = int(opts.get("sheet-detail", cfg.detail))
		cfg.skin = opts.get("sheet-skin", cfg.skin)
		var rig := Wardrobe.new() if poses.is_empty() else PersonRig.new()
		rig.name = "Figure%d" % i
		add_child(rig)
		if poses.is_empty() and i != LEAD:
			rig.setup_npc(world, cfg, cfg.footwear, cfg.leather)
		else:
			rig.setup(world, cfg)
		if not poses.is_empty():
			rig.position.x = (i - 2.5) * 0.85
			rig.rotation_degrees.y = poses[i]
			if i >= 4:
				rig.pose_walk(0.5, 1.0, 1.0)
			continue
		rig.scale = Vector3.ONE * float(cfg.get("height_scale", 1.0))
		figures.append(rig)
		_shadow(world, rig)
	if not figures.is_empty():
		add_to_group("studio_cast")
		arrange(-1)


func arrange(selected: int) -> void:
	for i in figures.size():
		var rig := figures[i]
		rig.visible = selected < 0 or i == selected
		var side := i - LEAD
		var x := 0.666 * side + signi(side) * 0.132
		rig.position = FRONT if i == LEAD or selected >= 0 else Vector3(x, 0, -0.035 * absi(side))
		rig.rotation_degrees.y = CAST[i].angle if selected < 0 else 0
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
