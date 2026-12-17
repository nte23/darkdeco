extends RefCounted
## A small ink drawing in neck space. Coordinates in the outlines are millimetres
## from the neck pivot. Project them onto the same cross-sections as the head.
const INK := Color("#1b1719")
const PAPER := Color("#e0d4bd")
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
	rig._band(_brush, rig._hp, [[0.046, -1.56, -0.29, 0.001],
		[0.060, -1.63, -0.45, 0.001], [0.078, -1.72, -0.38, 0.001],
		[0.095, -1.72, -0.65, 0.001], [0.105, -1.72, -0.95, 0.001],
		[0.137, -1.72, -1.16, 0.001]], shade, 28)
	_patch([[60,100], [43,90], [33,74], [46,89]], shade, 1.0)
	for side in [-1, 1]:
		_ear(side, skin, shade)
		# Socket, tapered brow and upper lid. The iris tucks into the lid.
		_patch([[5,131], [42,137], [58,125], [41,112], [21,106], [13,111],
				[8,101]], deep if side < 0 else shade, 1.75, side)
		_patch([[5,131], [39,140 if side < 0 else 143], [54,138], [61,130],
				[45,133], [14,123], [8,125]], INK, 2.4, side)
		_patch([[13,118], [34,124], [52,122], [42,114], [23,112]], INK, 2.3, side)
		_patch([[17,117], [32,120], [46,120], [39,115], [25,114]], PAPER, 2.7, side)
		_patch([[26,121], [36,121], [35,115], [32,113], [28,114]], INK, 3.1, side)
	_nose(skin, shade, deep)
	# One compressed, slightly uneven line and a short shadow beneath the lip.
	_patch([[-27,63], [-19,68], [2,67], [18,69], [26,66], [9,65],
			[-12,65]], INK, 1.1)
	_patch([[-13,59], [12,59], [5,55], [-8,56]], shade, 1.0)
	# Follow the skin into the street shade but keep some of the ink contrast.
	rig._finish(_brush, 45.0, 0.64)


func _surface(x: float, y: float, offset: float) -> Vector3:
	var r: Array = _rig._head_at(y)
	var e: float = r[4]
	var t := clampf(absf(x) / float(r[1]), 0.0, 1.0)
	var z: float = r[0] + r[2] * pow(1.0 - pow(t, 2.0 / e), e * 0.5)
	return Vector3(x, y, z + offset)


func _patch(points: Array, color: Color, lift: float, side := 1) -> void:
	var outline := PackedVector2Array()
	for p in points:
		outline.append(Vector2(p[0] * side, p[1]) * 0.001)
	_rig._decal(_brush, outline, _surface, lift * 0.001, color)


## The bridge and tip have a silhouette even in profile.
func _nose(skin: Color, shade: Color, deep: Color) -> void:
	var root := Vector3(0, 0.129, 0.138)
	var tip := Vector3(0, 0.088, 0.155)
	var base := Vector3(0, 0.082, 0.136)
	for side in [-1, 1]:
		var brow := Vector3(0.008 * side, 0.125, 0.135)
		var wing := Vector3(0.014 * side, 0.086, 0.135)
		var ridge := Vector3(0.006 * side, 0.089, 0.154)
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
		var drop := 0.015 * sin(angle) if y < 0.130 else 0.0
		return rig._hp(y + drop, angle, off)
	rig._band(b, brim, [[0.118, -1.55, 1.55, 0.0007],
		[0.142, -1.55, 1.55, 0.0007], [0.170, -1.55, 1.55, 0.0007]],
		skin.lerp(INK, 0.58), 48)
