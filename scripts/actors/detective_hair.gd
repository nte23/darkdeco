extends RefCounted
## Low side part on the detective's own head. Heights in mm, measured from
## the neck joint. Each column runs from the hairline up over the crown.
const STEPS := 60
# Angle from forehead, height. Small peak, temples, sideburn, ear and nape.
const EDGE := [
	[0, 184], [12, 184], [24, 186], [36, 187], [42, 184], [48, 177],
	[54, 161], [60, 152], [66, 126], [72, 129], [78, 138], [90, 143], [102, 142],
	[114, 132], [120, 115], [138, 98], [162, 88], [180, 86],
]
# A shallow wave swept back from the right part. Sections from the lower
# forehead to the crown [height, centre Z, half width, front, back, shift].
const CROWN := [
	[200, 54, 81, 82, 88, 0],
	[215, 54, 79, 80, 85, 0],
	[227, 53, 74, 74, 79, 0],
	[238, 52, 65, 66, 70, 1],
	[246, 51, 53, 52, 56, 2],
	[251, 50, 36, 35, 40, 2],
]


static func _edge(degrees: float) -> float:
	var d := absf(degrees)
	for i in range(1, EDGE.size()):
		var a: Array = EDGE[i - 1]
		var b: Array = EDGE[i]
		if d <= b[0]:
			var y := remap(d, a[0], b[0], a[1], b[1])
			# The swept side falls a little lower than the part.
			var peak := 4.5 * maxf(0.0, 1.0 - absf(degrees - 7.0) / 20.0)
			var part := 4.0 * maxf(0.0, 1.0 - absf(degrees + 36.0) / 7.0)
			return (y - peak + part) * 0.001
	return 0.086


static func _crown(rig, j: int, a: float) -> Vector3:
	var r: Array = CROWN[j]
	var p: Vector3 = rig._head_xz(a, r[1], r[2], r[3], r[4], 0.95, r[0])
	var front := maxf(cos(a), 0.0)
	var wave := maxf(0.0, 1.0 - absf(a + 0.24) / 1.25)
	var part := maxf(0.0, 1.0 - absf(rad_to_deg(a) + 36.0 + j * 4.0) / 9.0)
	p.x += r[5]
	p.y += (3.5 * wave - 3.5 * part) * front
	p.z += (2.5 * wave - 3.0 * part) * front
	return p * 0.001


static func build(rig, b, hair: Color, under_hat: bool) -> void:
	var rows: Array[PackedVector3Array] = []
	for j in (5 if under_hat else 4 + CROWN.size()):
		rows.append(PackedVector3Array())
	for i in STEPS:
		var degrees := wrapf(360.0 * i / STEPS, -180.0, 180.0)
		var a := deg_to_rad(degrees)
		var root := _edge(degrees)
		var end := 0.172 if under_hat else 0.200
		if under_hat:
			root = minf(root, 0.168)
		# Roll the edge into the scalp. Match the strong bend at the nape.
		var taper := maxf(0.105, lerpf(root, end, 0.12))
		rows[0].append(rig._hp(root - 0.001, a, -0.002))
		rows[1].append(rig._hp(root, a, 0.0014))
		rows[2].append(rig._hp(taper, a, 0.0026))
		rows[3].append(rig._hp(lerpf(taper, end, 0.45), a, 0.0038))
		if under_hat:
			rows[4].append(rig._hp(end, a, 0.0035))
			continue
		for j in CROWN.size():
			rows[j + 4].append(_crown(rig, j, a))
	var close_cut := hair.darkened(0.10)
	for j in range(1, 4):
		b.loft(rows[j - 1], rows[j], close_cut, false)
	if under_hat:
		b.loft(rows[3], rows[4], hair, false)
		return
	for j in CROWN.size():
		_sweep(b, rows[j + 3], rows[j + 4], j, hair)
	var top: PackedVector3Array = rows.back()
	for i in STEPS:
		b.tri(top[i], top[(i + 1) % STEPS], Vector3(0, 0.255, 0.056), hair, Vector3.UP)


# Two tapered strokes along the comb direction. Paint the actual facets so
# nothing floats off the forehead in profile. Index 0 faces forward.
const PART := [[-6, -6], [-7, -6], [-8, -7], [-9, -8], [-10, -9], [-10, -10], [-10, -10]]
const SWEEP := [[-5, -5], [-5, -5], [-5, -4], [-4, -3], [-3, -2], [-2, -2], [-2, -2]]


static func _sweep(b, lo: PackedVector3Array, hi: PackedVector3Array, j: int, hair: Color) -> void:
	var seam := hair.darkened(0.54)
	var shine := hair.lerp(Color("#807064"), 0.18)
	for i in range(-STEPS / 2, STEPS / 2):
		var on_part := i < int(PART[0][0])
		var stroke: Array = PART if on_part else SWEEP
		var tint := seam if on_part else shine
		var lower := tint if i >= stroke[j][0] and i < stroke[j][1] else hair
		var upper := tint if i >= stroke[j + 1][0] and i < stroke[j + 1][1] else hair
		var n := (lo[i + 1] - lo[i]).cross(hi[i] - lo[i]).normalized()
		if on_part:
			b.tri(lo[i], lo[i + 1], hi[i], lower, n)
			b.tri(hi[i], hi[i + 1], lo[i + 1], upper, n)
		else:
			b.tri(lo[i], lo[i + 1], hi[i + 1], lower, n)
			b.tri(hi[i], hi[i + 1], lo[i], upper, n)
