extends RefCounted
## A small ink drawing in neck space. Coordinates in the outlines are millimetres
## from the neck pivot. Project them onto the same cross-sections as the head.
const INK := Color("#1b1719")
const PAPER := Color("#e0d4bd")
# Chin to upper lip, in the same format as PersonRig.HEAD_RINGS. The chin
# comes forward below the lip, then cuts back sharply into the neck.
const JAW := [
	[0.018, 0.110, 0.026, 0.029, 0.015, 0.63],
	[0.026, 0.100, 0.039, 0.045, 0.039, 0.64],
	[0.038, 0.078, 0.057, 0.065, 0.067, 0.70],
	[0.046, 0.060, 0.068, 0.079, 0.073, 0.73],
	[0.057, 0.055, 0.070, 0.085, 0.080, 0.75],
	[0.078, 0.055, 0.073, 0.081, 0.080, 0.78],
]
var _rig
var _brush


func build(rig, skin: Color, receptivity: float) -> void:
	_rig = rig
	var face := Node3D.new()
	face.name = "DetectiveFace"
	rig.neck.add_child(face)
	_brush = rig._builder(face)
	_brush.light = receptivity
	var shade := skin.lerp(INK, 0.40)
	var deep := skin.lerp(INK, 0.73)
	# Wrap one shadow around the temple, breaking at the cheekbone and jaw.
	rig._band(_brush, rig._hp, [[0.018, -1.56, -1.22, 0.001],
		[0.022, -1.58, -0.96, 0.001], [0.026, -1.60, -0.75, 0.001],
		[0.032, -1.63, -0.68, 0.001], [0.038, -1.66, -0.58, 0.001],
		[0.046, -1.70, -0.54, 0.001], [0.057, -1.72, -0.46, 0.001], [0.078, -1.72, -0.42, 0.001],
		[0.095, -1.72, -0.69, 0.001], [0.105, -1.72, -0.95, 0.001],
		[0.137, -1.72, -1.16, 0.0015]], shade, 28)
	_patch([[62,99], [46,88], [37,75], [50,86]], shade, 1.0)
	for side in [-1, 1]:
		_ear(side, skin, shade)
		# Leave breathing room between the level lid and the tapering brow.
		_patch([[6,134], [43,140], [57,129], [51,121], [28,117], [15,112],
				[8,101]], deep if side < 0 else shade, 0.70, side)
		_patch([[8,135], [36,141 if side < 0 else 144], [52,141], [61,133],
				[45,136], [15,128], [9,130]], INK, 1.10, side)
		_patch([[14,118], [25,125], [40,125], [53,119], [46,118], [39,112], [26,113]],
				INK, 1.05, side)
		_patch([[17,118], [27,122], [38,122], [46,119], [39,114], [27,114]],
				PAPER, 1.30, side)
		_patch([[26,123], [38,123], [37,117], [34,113], [30,113], [27,116]],
				INK, 1.55, side)
	_nose(skin, shade, deep)
	_patch([[-31,55], [-23,59], [-9,59], [1,58], [19,60], [30,60],
			[22,58], [7,56], [-18,56]], INK, 0.70)
	_patch([[-16,48], [14,49], [8,45], [-9,45]], shade, 0.55)
	# Follow the skin into the street shade but keep some of the ink contrast.
	rig._finish(_brush, 45.0, 0.64)


func _surface(x: float, y: float, offset: float) -> Vector3:
	var r: Array = _rig._head_at(y)
	var e: float = r[4]
	var t := clampf(absf(x) / float(r[1]), 0.0, 1.0)
	var z: float = r[0] + r[2] * pow(1.0 - pow(t, 2.0 / e), e * 0.5)
	# Tuck the inner ends of the brows into the bridge in profile.
	var lift := offset * lerpf(0.15, 1.0, smoothstep(0.008, 0.023, absf(x))) if y > 0.128 else offset
	return Vector3(x, y, z + lift)


func _patch(points: Array, color: Color, lift: float, side := 1) -> void:
	var outline := PackedVector2Array()
	for p in points:
		outline.append(Vector2(p[0] * side, p[1]) * 0.001)
	_rig._decal(_brush, outline, _surface, lift * 0.001, color, 0.007)


## The bridge and tip have a silhouette even in profile.
func _nose(skin: Color, shade: Color, deep: Color) -> void:
	var root := Vector3(0, 0.131, 0.137)
	var tip := Vector3(0, 0.081, 0.158)
	var base := Vector3(0, 0.075, 0.135)
	for side in [-1, 1]:
		var brow := Vector3(0.009 * side, 0.125, 0.132)
		var wing := Vector3(0.017 * side, 0.080, 0.134)
		var ridge := Vector3(0.006 * side, 0.083, 0.156)
		var plane := shade if side < 0 else skin
		_brush.tri(root, brow, ridge, plane)
		_brush.tri(brow, wing, ridge, plane)
		_brush.tri(root, tip, ridge, shade if side < 0 else skin.lightened(0.15))
		_brush.tri(tip, ridge, base, deep)
		_brush.tri(wing, base, ridge, INK)


func _ear(side: int, skin: Color, shade: Color) -> void:
	var rim := PackedVector3Array()
	var inset := PackedVector3Array()
	for p in [[71,121,85], [62,135,83], [45,133,86], [40,122,88],
			[52,86,83], [64,83,81], [71,94,83]]:
		rim.append(Vector3(73 * side, p[1], p[0]) * 0.001)
		inset.append(Vector3(p[2] * side, p[1], p[0]) * 0.001)
	_brush.loft(rim, inset, skin)
	_brush.quad(Vector3(88 * side, 118, 65) * 0.001, Vector3(88 * side, 126, 50) * 0.001,
		Vector3(88 * side, 116, 49) * 0.001, Vector3(88 * side, 98, 61) * 0.001,
		shade, Vector3.RIGHT * side)


static func brim_shadow(rig, b, skin: Color) -> void:
	# Taper the cast shadow into the hairline, leaving the eyes readable.
	var brim := func(y: float, angle: float, off: float) -> Vector3:
		var drop := 0.011 * sin(angle) if y < 0.130 else 0.0
		return rig._hp(y + drop, angle, off)
	rig._band(b, brim, [[0.123, -1.55, 1.55, 0.0004],
		[0.142, -1.55, 1.55, 0.0004], [0.170, -1.55, 1.55, 0.0004]],
		skin.lerp(INK, 0.58), 48)
