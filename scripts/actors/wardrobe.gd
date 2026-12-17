extends "res://scripts/actors/npc_rig.gd"
## Tailoring for the studio and the street. Keep the shared skeleton, gait, hat and hair,
## and let the rig calculate leg clearance at the actual hem of each garment.

const LEAD := 4
const SUITS := [
	{"title": "Zweireiher", "angle": 35, "height_scale": 0.93, "cut": "short", "coat": "#283840", "brim_scale": 0.88, "legs_w": 0.87,
		"footwear": CHELSEA, "leather": WALNUT},
	{"title": "Abendanzug", "angle": 12, "height_scale": 1.04, "cut": "suit", "coat": "#141e26", "tie": "#324753", "hat_on": false, "legs_w": 0.76,
		"footwear": OXFORD, "leather": INK},
	{"title": "Stehkragen", "angle": -8, "height_scale": 0.97, "cut": "closed", "coat": "#3b474b", "hat": "#2a343a", "torso_w": 1.07,
		"footwear": BOOTS, "leather": COFFEE},
	{"title": "Stadtmantel", "angle": 23, "height_scale": 1.01, "cut": "trench", "coat": "#293539", "hat_on": false, "hem_y": -0.42,
		"footwear": LOAFER, "leather": WALNUT},
	{"title": "Detektiv", "angle": -9, "cut": "trench", "coat": "#16191c"},
	{"title": "Kurzmantel", "angle": -20, "height_scale": 0.96, "cut": "short", "coat": "#35444c", "hat_on": false, "legs_w": 0.82,
		"footwear": BOOTS, "leather": SLATE},
	{"title": "Geschlossener Trenchcoat", "angle": 7, "height_scale": 1.045, "cut": "closed", "coat": "#17252c", "hat_on": false, "hem_y": -0.59,
		"footwear": CHELSEA, "leather": GRAPHITE},
	{"title": "Anzug mit Fedora", "angle": -11, "height_scale": 0.95, "cut": "suit", "coat": "#29373d", "hat": "#1a252a", "tie": "#131a1f", "brim_scale": 1.05,
		"footwear": SPECTATOR, "leather": INK},
	{"title": "Reisemantel", "angle": -38, "height_scale": 1.02, "cut": "trench", "coat": "#23313c", "brim_scale": 0.96, "hem_y": -0.61,
		"footwear": LOAFER, "leather": GRAPHITE},
	{"title": "Mantel mit Pelzrevers", "angle": 23, "height_scale": 1.01, "cut": "trench", "coat": "#202833",
		"fur": "#695b51", "broad": true, "hat_on": false, "hem_y": -0.57, "footwear": OXFORD, "leather": COFFEE},
	{"title": "Mantel mit Schalkragen", "angle": -19, "height_scale": 0.98, "cut": "trench", "coat": "#38484c",
		"fur": "#181c22", "hat": "#1c252a", "hem_y": -0.43, "footwear": CHELSEA, "leather": INK},
]


func setup_suit(p_world, settings: Dictionary, i: int) -> void:
	var outfit := settings.duplicate()
	outfit.merge({"skin": SKIN_TONES[i % SKIN_TONES.size()], "brim_scale": 1.0,
		"shirt": "#b2ada0", "tie": "#1b2a34", "sweater": "#101d25",
		"trousers": ["#1a2431", "#22262b", "#14171b"][i % 3], "hair": "#15191b"}, true)
	outfit.merge(SUITS[i], true)
	if outfit.cut == "suit":
		outfit.merge({"hem_y": -0.085, "hem_side": 0.177, "hem_front": 0.157,
			"hem_back": 0.15, "trousers": "#11151c" if i == 1 else "#202934"}, true)
	elif outfit.cut == "short":
		outfit.merge({"hem_y": -0.279, "hem_side": 0.206, "hem_back": 0.18}, true)
	setup_outfit(p_world, outfit, outfit.footwear, outfit.leather)
	scale = Vector3.ONE * float(outfit.height_scale)


func _build_tailoring(b, coat: Color) -> void:
	var cut: String = cfg.get("cut", "trench")
	if cut == "trench":
		super._build_tailoring(b, coat)
		if cfg.has("fur"):
			_fur_collar(b, _col("fur", "#554e48"), cfg.get("broad", false))
		return
	var edge := _tone(coat, 1.33)
	var shadow := _tone(coat, 0.53)
	if cut == "closed":
		# High collar and an overlapping front, with no shirt showing.
		_band(b, _collar_pt, [[0.0, 0.0, TAU, 0.002], [1.0, 0.0, TAU, 0.002],
			[1.0, 0.0, TAU, -0.011]], edge, 20)
		_band(b, _collar_pt, [[0.0, 0.0, TAU, -0.011], [1.0, 0.0, TAU, -0.011]], shadow, 20, true)
		_panel(b, [Vector2(-0.006, 0.65), Vector2(0.085, 0.55), Vector2(0.076, 0.09),
			Vector2(0.067, 0.09), Vector2(0.071, 0.54)], 0.005, shadow)
		_panel(b, [Vector2(-0.06, 0.61), Vector2(0.055, 0.64), Vector2(0.055, 0.598),
			Vector2(-0.055, 0.572)], 0.011, edge)
	else:
		var suit := cut == "suit"
		var shirt := _col("shirt", "#a9a396")
		var tie := _col("tie", "#233238")
		_v_panel(b, 0.654, 0.115, 0.079, 0.004, shirt, _tf, _tdz, _tw)
		_panel(b, [Vector2(-0.017, 0.634), Vector2(0.017, 0.634), Vector2(0.010, 0.594),
			Vector2(0.022, 0.179), Vector2(0, 0.138), Vector2(-0.022, 0.179),
			Vector2(-0.010, 0.594)], 0.012, tie)
		# A slim dinner jacket or a shorter double-breasted car coat with peak lapels.
		var peak := Vector2(0.125, 0.54) if suit else Vector2(0.179, 0.588)
		var lapel := PackedVector2Array([Vector2(0.07, 0.621), Vector2(0.112, 0.592),
			Vector2(0.096, 0.55), peak, Vector2(0.092 if suit else 0.134, 0.416),
			Vector2(0.016, 0.121), Vector2(0.0, 0.121)])
		var collar := PackedVector2Array([Vector2(0.011, 0.651), Vector2(0.054, 0.651),
			Vector2(0.043, 0.573), Vector2(0.012, 0.614)])
		for side in [-1, 1]:
			var shape := lapel if side > 0 else _mirror(lapel)
			_decal(b, _shift(shape, Vector2(0.006 * side, -0.013)), _chest_pt, 0.006, shadow)
			_decal(b, shape, _chest_pt, 0.015, edge)
			_decal(b, collar if side > 0 else _mirror(collar), _chest_pt, 0.018, _tone(shirt, 1.25))
		if suit:
			_panel(b, [Vector2(0.102, 0.417), Vector2(0.152, 0.446), Vector2(0.151, 0.421)],
				0.011, shirt)
			_button(b, 0.0, 0.088, edge)
			return
	for x in [-0.055, 0.055]:
		for y in [0.225, 0.343, 0.46]:
			_button(b, x, y, _tone(coat, 1.52))
	if cut == "closed":
		_band(b, _tp, [[0.117, 0.0, TAU, 0.009], [0.164, 0.0, TAU, 0.009]], shadow, 20)
		_panel(b, [Vector2(-0.03, 0.117), Vector2(0.03, 0.117), Vector2(0.03, 0.164),
			Vector2(-0.03, 0.164)], 0.014, edge)


## A continuous raised roll across the nape, tapering into two soft lapels.
func _fur_collar(b, fur: Color, broad: bool) -> void:
	var size := 1.0 if broad else 0.74
	var shade := func(_p: Vector3, n: Vector3) -> Color:
		return _tone(fur, 1.22 if n.y > 0.42 else (0.66 if n.y < -0.3 else 1.0))
	var arc: Array = []
	for i in 21:
		var a := lerpf(0.65, TAU - 0.65, i / 20.0)
		var section := PackedVector3Array()
		for j in 10:
			var t := TAU * j / 10.0
			var radius := 0.125 + size * (0.065 * cos(t) - 0.021 * sin(t))
			var y := 0.638 - 0.045 * cos(a) + size * 0.069 * sin(t)
			section.append(Vector3(radius * sin(a), y - WAIST_Y, 0.018 + radius * cos(a)))
		arc.append(section)
	for i in 20:
		b.loft(arc[i], arc[i + 1], shade, false)
	b.poly(arc.front(), fur, Vector3.BACK)
	b.poly(arc.back(), fur, Vector3.BACK)
	for side in [-1, 1]:
		var rolls: Array = []
		for row in [[0.227 if broad else 0.35, 0.031, 0.018], [0.405, 0.088, 0.047],
				[0.49, 0.116, 0.066], [0.558, 0.123, 0.078], [0.607, 0.106, 0.068],
				[0.646, 0.093, 0.04]]:
			var x: float = row[1] * side
			var center := _chest_pt(x, row[0], 0.014)
			var radius: float = row[2] * size
			rolls.append(ring(center.y, center.z, radius, radius * 0.69, radius, 12, x))
		stack(b, rolls, shade)


func _panel(b, points: Array, lift: float, col: Color) -> void:
	_decal(b, PackedVector2Array(points), _chest_pt, lift, col)


func _button(b, x: float, y: float, col: Color) -> void:
	var outline := PackedVector2Array()
	for i in 8:
		outline.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 8.0) * 0.012)
	_decal(b, outline, _chest_pt, 0.012, col)


func _update_skirt(hem: PackedVector3Array) -> void:
	# A bent knee can reach farther forward than the shin at hem height. Project
	# its clearance from the waist to the hem, lifting only the moving side.
	for leg in 2:
		var side := -1 if leg == 0 else 1
		var y := maxf(_leg_k[leg].x, hem[0].y)
		var reach := _leg_z_at(leg, y) + 0.095
		var waist := _skirt_top[side]
		var front := waist.z + (reach - waist.z) * (waist.y - hem[side].y) / (waist.y - y)
		hem[side].z = maxf(hem[side].z, front)
		hem[2 * side].z = maxf(hem[2 * side].z, front - 0.042)
		hem[0].z = maxf(hem[0].z, front - 0.025)
	# Two pleats spread from the fitted waist, with the overlap and back vent
	# lifted slightly. The bottom cap follows the same points as the cloth.
	var depth := clampf(-float(cfg.get("hem_y", HEM_Y)) * 0.055, 0.004, 0.032)
	for i in [2, 6, 10, 14]:
		hem[i].z += depth * signf(hem[i].z)
		hem[i].x += depth * 0.45 * signf(hem[i].x)
		hem[i].y -= depth * 0.35
	hem[0].y += depth * 0.8
	hem[8].y += depth
	super._update_skirt(hem)
