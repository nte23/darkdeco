extends "res://scripts/actors/person_rig.gd"
## Shared tailoring for the walking detective and the studio and street cast.
const CHELSEA := "Stiefeletten"
const BOOTS := "Schaftstiefel"
const OXFORD := "Oxford"
const LOAFER := "Loafer"
const SPECTATOR := "Zweifarbige Oxfords"

# Muted cool and warm leathers. Keep the two-tone inset in the same range.
const INK := "#191c20"
const WALNUT := "#2e2724"
const SLATE := "#24282c"
const COFFEE := "#251f1e"
const GRAPHITE := "#202126"
const DETECTIVE_LEATHER := "#1c1919"

# Shared studio colours before the street's blue ambient tint.
const SKIN_TONES := ["#a79681", "#9d816b", "#b39a82", "#927562", "#ad9076"]

var _trouser_legs: Array[MeshInstance3D] = []
var footwear := ""
var _sole := PackedVector3Array()


func setup_detective(p_world, settings: Dictionary) -> void:
	var look := detective_look(settings.duplicate())
	look.merge({"portrait": true, "trousers": "#1d1e22", "legs_w": 0.96}, true)
	setup_outfit(p_world, look, OXFORD, DETECTIVE_LEATHER)


func setup_outfit(p_world, settings: Dictionary, model: String, leather: String) -> void:
	footwear = model
	var look := settings.duplicate()
	# The skull is already 55 mm ahead of the neck pivot. Stack it above
	# the shoulder line and let pose_walk supply the forward lean in motion.
	look.merge({"lean": -0.5, "neck_dz": -0.067, "neck_dy": 0.037,
		"head_pitch": -0.8, "stand_lift": 0.0058, "shoes": leather}, true)
	if look.get("street", false):
		# Preserve the palette in the amber backlight on the promenade.
		for key in ["coat", "fur", "dress", "skin", "shirt", "trim", "hair"]:
			if look.has(key):
				var color := Builder.C(look[key])
				look[key] = color.lerp(Color("#101a21"), 0.45)
	setup(p_world, look)
	if not look.has("dress"):
		for knee in knees:
			for part in knee.get_children():
				if part is MeshInstance3D:
					_trouser_legs.append(part)
		_roll_hems()


func _pressed_wool(trousers: Color) -> Callable:
	var crease := trousers.lightened(0.045)
	var shadow := _tone(trousers, 0.76)
	return func(_p: Vector3, n: Vector3) -> Color:
		if n.y < -0.22:
			return shadow
		if n.z > 0.42 and n.x > 0.0:
			return crease
		return trousers


func _build_thigh(b, lw: float, trousers: Color) -> void:
	if footwear.is_empty():
		super._build_thigh(b, lw, trousers)
		return
	# A fitted seat inside the jacket opens into a full thigh, narrowing
	# towards the knee. Keep the crease on the same axis down both panels.
	stack(b, [
		trouser_ring(-THIGH, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw),
		trouser_ring(-0.15, lerpf(0.068, 0.08, lw), 0.091, 0.079, lw),
		trouser_ring(0.04, 0.068, 0.07, 0.066, lw),
	], _pressed_wool(trousers))


func _build_shin(b, lw: float, trousers: Color) -> void:
	if footwear.is_empty():
		super._build_shin(b, lw, trousers)
		return
	# Pressed front and rear creases, generous through the calf and a slight
	# taper. The front breaks over the vamp, the rear hangs closer to the heel.
	var boot := footwear in [BOOTS, CHELSEA]
	var width := lerpf(0.055, 0.069, lw)
	var length := 0.022 if boot else 0.030
	var instep := 0.013 if boot else 0.008
	var hem_y := -SHIN - length
	var hem := trouser_ring(hem_y + 0.009, width, 0.095, 0.074, lw, 0.013)
	hem[0].y = -SHIN + instep
	var fold := trouser_ring(-SHIN + 0.046, width + 0.004, 0.103, 0.071, lw, 0.009)
	fold[0].y -= 0.017
	fold[1].y += 0.013
	fold[6].y -= 0.005
	var pressed := trouser_ring(-SHIN + 0.074, width, 0.076, 0.072, lw, 0.003)
	pressed[1].y += 0.012
	stack(b, [hem, fold, pressed,
		trouser_ring(-SHIN + 0.16, width + 0.003, 0.079, 0.071, lw),
		trouser_ring(-0.104, width + 0.005, 0.082, 0.074, lw),
		trouser_ring(0.0, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw),
	], _pressed_wool(trousers))
	# A narrow boot shaft or sock stays inside the cloth as the foot rolls.
	var lining := _col("shoes", INK) if boot else _tone(trousers, 0.85)
	var top := 0.268 if footwear == BOOTS else 0.11
	stack(b, [ring(-SHIN - 0.026, 0, 0.038, 0.047, 0.042),
		ring(-SHIN + top, 0, 0.047, 0.052, 0.051)], lining)


func _roll_hems() -> void:
	for i in _trouser_legs.size():
		var roll: float = ankles[i].rotation.x
		_trouser_legs[i].set_instance_shader_parameter("hem_roll", Vector3(sin(roll), cos(roll), SHIN))


func _ankle_rise(pitch: float) -> float:
	if _sole.is_empty():
		return super._ankle_rise(pitch)
	# At heel lift the lowest contact moves from the ball to the toe cap.
	var axis := Vector3(0, -cos(pitch), sin(pitch))
	var height := ANKLE_H
	for contact in _sole:
		height = maxf(height, axis.dot(contact))
	return height - ANKLE_H


func pose_walk(phase: float, amount: float, speed01: float = 1.0, extra: Dictionary = {}) -> void:
	super.pose_walk(phase, amount, speed01, extra)
	if _sole.is_empty():
		return
	_roll_hems()
	# Pelvis roll tilts the soles a few millimetres. Keep the lowest point on
	# the floor, without changing the swing leg or the walker's world position.
	var floor_y := INF
	for i in 2:
		var foot: Transform3D = pelvis.transform * hips[i].transform * knees[i].transform * ankles[i].transform
		for p in _sole:
			floor_y = minf(floor_y, (foot * p).y)
	pelvis.position.y -= minf(floor_y, 0.0) if cfg.get("mocap", false) else floor_y


## Cross sections from heel to toe, in ankle coordinates. Each slice gives
## depth, half-width, the rise of the arch, and height of the leather upper.
func _dress_shoe(b, leather: Color) -> void:
	if footwear.is_empty():
		super._dress_shoe(b, leather)
		return
	var boot := footwear in [BOOTS, CHELSEA]
	var loafer := footwear == LOAFER
	var sole := Color("#0c1014")
	var lip := 0.019 if footwear == BOOTS else (0.008 if loafer else 0.012)
	var toe := 0.206 if footwear == BOOTS else (0.193 if loafer else 0.214)
	var rear := 0.036 if boot else (0.001 if loafer else 0.013)
	var arch := 0.011 if loafer else 0.019
	var sections := [
		[-0.064, 0.030, arch, rear - 0.01], [-0.048, 0.044, arch, rear],
		[0.016, 0.047, arch, rear + 0.004], [0.058, 0.047, arch * 0.6, rear],
		[0.094, 0.051, 0.002, 0.005 if boot else -0.006],
		[BALL, 0.052, 0.0, -0.007 if boot else -0.013],
		[toe - 0.030, 0.048 if footwear == BOOTS else 0.043, 0.004, -0.014 if boot else -0.019],
		[toe - 0.009, 0.035 if footwear == BOOTS or loafer else 0.029, 0.010, -0.02 if boot else -0.026],
		[toe, 0.018, 0.012, -0.026 if boot else -0.031],
	]
	var welt: Array = []
	var upper: Array = []
	_sole.clear()
	for q in sections:
		var z: float = q[0]
		var w: float = q[1]
		var floor_y: float = -ANKLE_H + q[2]
		var join := floor_y + lip
		var h: float = q[3]
		welt.append(_slab(z, w + 0.003, floor_y, join))
		if z >= BALL:
			_sole.append(welt[-1][0])
			_sole.append(welt[-1][1])
		upper.append(_vamp(z, w, join, h))
	# Heel block and swept sole, with the flat contact at the rig's toe-off pivot.
	var heel := _slab(-0.062, 0.032, -ANKLE_H, -ANKLE_H + arch + 0.001)
	var breast := _slab(0.015, 0.045, -ANKLE_H, -ANKLE_H + arch + 0.001)
	b.loft(heel, breast, sole)
	_sole.append_array(heel.slice(0, 2))
	_sole.append_array(breast.slice(0, 2))
	for i in range(1, sections.size()):
		var color := leather
		if footwear == SPECTATOR and i in [3, 4, 5]:
			color = Color("#504a42")
		elif i >= 6 and not loafer:
			color = _tone(leather, 1.34)
		b.loft(welt[i-1], welt[i], sole, false)
		b.loft(upper[i-1], upper[i], color, false)
	for end in [0, -1]:
		var normal := Vector3.FORWARD if end == 0 else Vector3.BACK
		b.poly(welt[end], sole, normal)
		b.poly(upper[end], leather, normal)
	if loafer:
		# A broad saddle over the low vamp with a narrow penny slot.
		b.loft(_vamp(0.094, 0.052, -0.019, -0.001), _vamp(0.122, 0.054, -0.026, -0.007),
			_tone(leather, 1.52))
		b.loft(_slab(0.105, 0.018, -0.006, -0.002), _slab(0.111, 0.016, -0.007, -0.003), sole)
	elif not boot:
		for i in 3:
			var z := 0.088 + i * 0.010
			var y := -0.002 - (z - 0.094) * 0.26
			b.loft(_slab(z, 0.022, y - 0.009, y), _slab(z + 0.005, 0.022, y - 0.01, y - 0.003),
				_tone(leather, 1.9))


static func _vamp(z: float, w: float, low: float, high: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, low, z), Vector3(w, low, z),
		Vector3(w, high - 0.008, z), Vector3(w * 0.58, high, z), Vector3(-w * 0.58, high, z),
		Vector3(-w, high - 0.008, z)])


static func _slab(z: float, w: float, low: float, high: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, low, z), Vector3(w, low, z),
		Vector3(w, high, z), Vector3(-w, high, z)])
