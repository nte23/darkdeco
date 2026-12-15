extends "res://scripts/actors/person_rig.gd"
## Tailoring samples for the studio. Keep the shared skeleton, gait, hat and hair,
## and let the rig calculate leg clearance at the actual hem of each garment.

func _build_tailoring(b, coat: Color) -> void:
	var cut: String = cfg.get("cut", "trench")
	if cut == "trench":
		super._build_tailoring(b, coat)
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
