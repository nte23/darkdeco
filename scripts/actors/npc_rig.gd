extends "res://scripts/actors/person_rig.gd"
## Standing and walking townspeople. Normal setup() still gives the detective
## his original stance, trousers and shoes.
const CHELSEA := "Stiefeletten"
const BOOTS := "Schaftstiefel"
const OXFORD := "Oxford"
const LOAFER := "Loafer"
const SPECTATOR := "Zweifarbige Oxfords"

var footwear := ""
var _sole := PackedVector3Array()


func setup_npc(p_world, settings: Dictionary, model: String, leather: String) -> void:
	footwear = model
	var look := settings.duplicate()
	# The skull is already 55 mm ahead of the neck pivot. Stack it above
	# the shoulder line and let pose_walk supply the forward lean in motion.
	look.merge({"lean": -0.5, "neck_dz": -0.067, "neck_dy": 0.037,
		"head_pitch": -0.8, "stand_lift": 0.0058, "shoes": leather}, true)
	setup(p_world, look)


func _build_shin(b, lw: float, trousers: Color) -> void:
	if footwear.is_empty():
		super._build_shin(b, lw, trousers)
		return
	# The shaft moves with the shin. The shoe below it rolls on the ankle.
	var tall := footwear == BOOTS
	var boot := tall or footwear == CHELSEA
	var leather := _col("shoes", "#10161a")
	var top := 0.268 if tall else 0.112
	var cuff := top - 0.024 if boot else (0.058 if footwear == LOAFER else 0.028)
	var width := (0.051 if tall else 0.044) if boot else lerpf(0.054, 0.069, lw)
	var knee := trouser_ring(0.0, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw)
	stack(b, [
		trouser_ring(-SHIN + cuff, width, width + 0.005, width, lw, 0.005),
		trouser_ring(-SHIN + cuff + 0.047, width + 0.006, width + 0.012, width + 0.008, lw),
		knee,
	], trousers)
	if not boot:
		stack(b, [ring(-SHIN - 0.022, 0, 0.036, 0.042, 0.041),
			ring(-SHIN + cuff + 0.015, 0, 0.04, 0.046, 0.044)], _tone(trousers, 1.28))
		return
	var radius := 0.069 if tall else 0.059
	stack(b, [
		ring(-SHIN - 0.014, 0, 0.047, 0.060, 0.052, 16),
		ring(-SHIN + 0.048, 0, 0.046, 0.052, 0.049, 16),
		ring(-SHIN + top, 0, radius, radius, radius + 0.004, 16),
	], leather)
	if tall:
		stack(b, [ring(-SHIN + top - 0.032, 0, radius, radius, radius + 0.006, 16),
			ring(-SHIN + top + 0.004, 0, radius + 0.004, radius + 0.005, radius + 0.008, 16)],
			_tone(leather, 1.48))
	else:
		# Contrasting elastic side panels on the ankle boots.
		var low := ring(-SHIN + 0.048, 0, 0.047, 0.053, 0.050, 16)
		var high := ring(-SHIN + top, 0, radius + 0.001, radius + 0.001, radius + 0.005, 16)
		for i in [3, 4, 11, 12]:
			var normal := Vector3.RIGHT if i < 8 else Vector3.LEFT
			b.quad(low[i], low[i+1], high[i+1], high[i], _tone(leather, 0.48), normal)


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
	# Pelvis roll tilts the soles a few millimetres. Keep the lowest point on
	# the floor, without changing the swing leg or the walker's world position.
	var floor_y := INF
	for i in 2:
		var foot: Transform3D = pelvis.transform * hips[i].transform * knees[i].transform * ankles[i].transform
		for p in _sole:
			floor_y = minf(floor_y, (foot * p).y)
	pelvis.position.y -= floor_y


## Cross sections from heel to toe, in ankle coordinates. Each slice gives
## depth, half-width, the rise of the arch, and height of the leather upper.
func _dress_shoe(b, leather: Color) -> void:
	if footwear.is_empty():
		super._dress_shoe(b, leather)
		return
	var boot := footwear in [BOOTS, CHELSEA]
	var loafer := footwear == LOAFER
	var sole := Color("#0c1014")
	var lip := 0.017 if boot else (0.008 if loafer else 0.011)
	var toe := 0.201 if boot else (0.19 if loafer else 0.214)
	var rear := 0.036 if boot else (0.001 if loafer else 0.013)
	var arch := 0.011 if loafer else 0.019
	var sections := [
		[-0.064, 0.030, arch, rear - 0.01], [-0.048, 0.044, arch, rear],
		[0.016, 0.047, arch, rear + 0.004], [0.058, 0.047, arch * 0.6, rear],
		[0.094, 0.051, 0.002, 0.005 if boot else -0.006],
		[BALL, 0.052, 0.0, -0.007 if boot else -0.013],
		[toe - 0.030, 0.048 if boot else 0.043, 0.004, -0.014 if boot else -0.019],
		[toe - 0.009, 0.035 if boot or loafer else 0.029, 0.010, -0.02 if boot else -0.026],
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
			color = Color("#948775")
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
		b.loft(_vamp(0.071, 0.051, -0.018, 0.003), _vamp(0.101, 0.054, -0.023, -0.003),
			_tone(leather, 1.52))
		b.loft(_slab(0.083, 0.018, -0.001, 0.0015), _slab(0.089, 0.016, -0.002, 0.0003), sole)
	elif not boot:
		for i in 3:
			var z := 0.062 + i * 0.011
			var y := 0.017 - (z - 0.058) * 0.53
			b.loft(_slab(z, 0.022, y - 0.009, y), _slab(z + 0.005, 0.022, y - 0.01, y - 0.003),
				_tone(leather, 1.9))


static func _vamp(z: float, w: float, low: float, high: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, low, z), Vector3(w, low, z),
		Vector3(w, high - 0.008, z), Vector3(w * 0.58, high, z), Vector3(-w * 0.58, high, z),
		Vector3(-w, high - 0.008, z)])


static func _slab(z: float, w: float, low: float, high: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, low, z), Vector3(w, low, z),
		Vector3(w, high, z), Vector3(-w, high, z)])
