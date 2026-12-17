extends Node3D
## A tiny noir pedestrian: long coat, fedora, trousers, shoes, bare hands and face.
##
## LOCAL FRAME: origin on the ground between the feet, +Y up, the figure FACES +Z
## (its right side is -X). Model units are meters for a figure 1.84 m tall to the hat top
## (measured on the concept's walker: 53 px at depth 34.7). Scale the node for other sizes.
##
## Every rigid body part is its own Node3D (hierarchy pelvis -> torso -> neck / shoulders,
## pelvis -> hips -> knees -> ankles) whose mesh is built ONCE with DecoBuilder primitives
## (deco_surface material: flat sRGB color + lamp receptivity in UV2.x). The coat skirt is
## the only deforming part: it is re-lofted every pose update between a fixed waist ring and
## a hem ring that is pushed out by the legs (cheap, ~70 vertices).
##
## Poses:  pose_walk(phase, amount, speed01)   phase 0..1 = one full stride (two steps);
##                                             phase 0 = right leg planted in front.
##         pose_sit(t)                         seated at a counter, tiny idle motion.
##  cfg "mocap": true drives pose_walk from motion capture (scripts/actors/gait_clips.gd: a
##  CMU walk + run cycle, blended by amount 1 -> 1.3) instead of the procedural cycle.

const DetectiveHair = preload("res://scripts/actors/detective_hair.gd")
const DetectiveFace = preload("res://scripts/actors/detective_face.gd")
const Builder = preload("res://scripts/builder.gd")
const Gait = preload("res://scripts/actors/gait_clips.gd")

# ---- skeleton (model meters) ---------------------------------------------------------
const THIGH := 0.45
const SHIN := 0.415
const ANKLE_H := 0.065          # ankle joint above the sole
const BALL := 0.13              # ankle -> ball of the foot (toe-off pivot)
const HIP_Y := ANKLE_H + THIGH + SHIN - 0.006   # standing hip height (~0.924)
const HIP_X := 0.085            # half distance between the hip joints
const SHOULDER := Vector3(0.195, 0.50, 0.015)   # pelvis local; the right shoulder has -x
const UPPER_ARM := 0.30
const FOREARM := 0.255
const NECK := Vector3(0.0, 0.625, 0.035)        # pelvis local
const WAIST_Y := 0.07           # torso pivot + skirt top ring (pelvis local)
const HEM_Y := -0.545           # coat hem below the hip joint (concept: hem at ~0.39 m)
const SKIRT_N := 16

## Coat profile (pelvis-local heights). Each ring: [y, cz, rx, z_front, z_back].
## Fitted to the concept walker's side silhouette at its stride pose (feet centre px 1086.5,
## 0.0347 m/px): back edge px 1084.5 / 1082.2 / 1081.3 at rows 546 / 552 / 560, front edge
## px 1090.5 / 1091.5 / 1092 -> z -0.07 / -0.15 / -0.18 and +0.14 / +0.17 / +0.19.
const TORSO_RINGS := [
	[0.035, -0.005, 0.172, 0.165, 0.165],
	[0.150, -0.002, 0.182, 0.170, 0.170],
	[0.290, 0.000, 0.192, 0.160, 0.165],
	[0.420, 0.005, 0.204, 0.145, 0.150],
	# padded coat shoulders: wide enough to cover the sleeve tops (shoulder joint x 0.195),
	# then one smooth slope up to the collar, so the arms hang out from under them
	[0.490, 0.010, 0.240, 0.130, 0.140],
	[0.538, 0.015, 0.236, 0.118, 0.126],
	[0.575, 0.018, 0.198, 0.104, 0.112],
	[0.612, 0.022, 0.138, 0.088, 0.096],
	[0.662, 0.030, 0.080, 0.068, 0.072],
]

## The detective's look (the player, in every scene): the detailed figure and his wider hat
## brim. A scene passes its player cfg through detective_look(); keys it already set win.
const DETECTIVE_SKIN := "#9f8875"
const DETECTIVE := {"detail": 3, "brim_scale": 1.18}

var world
var cfg: Dictionary = {}

var pelvis: Node3D
var torso: Node3D
var neck: Node3D
var shoulders: Array = []   # [right, left]
var elbows: Array = []
var hips: Array = []
var knees: Array = []
var ankles: Array = []
var knee_caps: Array = []    # mitre pieces at the knees (turned by half the bend)

var skirt_mi: MeshInstance3D
var skirt_mesh: ArrayMesh
var _skirt_top := PackedVector3Array()
var _coat_col := Color.BLACK
var _coat_rx := 0.1
var _coat_fog := 1.0

## cfg "detail": 0 = the plain figure (deco_surface, as before); 1 = painted light (two flat
## tones per colour, shaders/deco_person.gdshader); 2 = + tailoring (lapels, collar, belt,
## storm flap, cuffs, hat ribbon, a mitten hand with a thumb); 3 = + the shaped head (no
## face), the brim's shadow and hair, so the hat can come off (set_hat)
var detail := 0
var _mat: ShaderMaterial
var _tf := 1.0
var _tb := 1.0
var _tdz := 0.0
var _tw := 1.0
var _skirt_open_col := Color.BLACK
var hat_node: Node3D         ## fedora (+ the brim's shadow on the face); see set_hat()
var hair_hat_node: Node3D    ## hair as worn under the hat (sides and nape only)
var hair_full_node: Node3D   ## the full haircut (hat off)

# last leg solution (pelvis-local y,z of knee and ankle) for the skirt
var _leg_k: Array = [Vector2.ZERO, Vector2.ZERO]
var _leg_a: Array = [Vector2.ZERO, Vector2.ZERO]
var _hip_z: Array = [0.0, 0.0]


## cfg keys (all optional):
##   detail (0..3, see `detail` below; 0 = default, the plain figure), hat_on (default true),
##   key (Vector3, world direction toward the painted key light; detail >= 1),
##   hand_turn (deg the hanging hand is turned so its back shows from the front; detail >= 2)
##   coat, hat, skin, hand, hair, trousers, shoes : sRGB colors (before fog; hand = skin)
##   legs_w (1 = wide 1930s trousers, 0 = slim legs), hair_y (hairline, neck local)
##   sweater (+ shirt, tie): sRGB; when set, the coat hangs open at the chest over a V-neck
##   sweater, shirt collar and tie
##   rx_coat, rx_hat, rx_skin, rx_legs      : lamp receptivity per material group
##   fog                                    : fog weight (default 1)
##   stride (1.0 m per cycle), arm_swing (deg), arm_bias (deg), lean (deg),
##   stand_lift (extra metres of leg extension at rest, fades out over the first stride)
##   hem_y (hem height from the hip), hem_front, hem_back, hem_side (rest extents), coat_flare
func setup(p_world, p_cfg: Dictionary) -> void:
	world = p_world
	cfg = p_cfg
	_coat_col = Builder.C(cfg.get("coat", "#16191c"))
	_coat_rx = float(cfg.get("rx_coat", 0.12))
	_coat_fog = float(cfg.get("fog", 1.0))
	detail = int(cfg.get("detail", 0))
	if detail > 0:
		_mat = person_material(world)
		if cfg.has("key"):
			_mat.set_shader_parameter("key_dir", cfg["key"])
	_build_skeleton()
	_build_meshes()
	pose_walk(0.0, 0.0, 0.0)


# =====================================================================================
# Skeleton
# =====================================================================================

func _joint(parent: Node3D, nm: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.position = pos
	parent.add_child(n)
	return n


func _build_skeleton() -> void:
	pelvis = _joint(self, "pelvis", Vector3(0, HIP_Y, 0))
	torso = _joint(pelvis, "torso", Vector3(0, WAIST_Y, 0))
	# neck_dy / neck_dz: hunch (head sunk between the shoulders) for a particular figure
	neck = _joint(torso, "neck", NECK - Vector3(0, WAIST_Y, 0) + Vector3(0, float(cfg.get("neck_dy", 0.0)), float(cfg.get("neck_dz", 0.0))))
	for side in [-1.0, 1.0]:   # right (-x) first, then left (+x)
		var sh := _joint(torso, "shoulder", Vector3(SHOULDER.x * side * float(cfg.get("torso_w", 1.0)), SHOULDER.y - WAIST_Y, SHOULDER.z))
		var el := _joint(sh, "elbow", Vector3(0, -UPPER_ARM, 0))
		shoulders.append(sh)
		elbows.append(el)
		var hp := _joint(pelvis, "hip", Vector3(HIP_X * side, 0, 0))
		var kn := _joint(hp, "knee", Vector3(0, -THIGH, 0))
		var an := _joint(kn, "ankle", Vector3(0, -SHIN, 0))
		hips.append(hp)
		knees.append(kn)
		ankles.append(an)


# =====================================================================================
# Meshes (built once, local space of each joint)
# =====================================================================================

static func detective_look(p_cfg: Dictionary) -> Dictionary:
	for k in DETECTIVE:
		if not p_cfg.has(k):
			p_cfg[k] = DETECTIVE[k]
	return p_cfg


func _builder(node: Node3D):
	var b = world.new_builder(node, "person")
	b.view_origin = Vector3(0, 2, 1000)
	b.fog = _coat_fog
	if detail > 0:
		b.target = b.custom_buffer(_mat)
	return b


## The people material of this scene (one per world): deco_surface + the painted key light.
static func person_material(p_world) -> ShaderMaterial:
	if not p_world.mats.has("person"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/deco_person.gdshader")
		p_world.mats["person"] = m
	return p_world.mats["person"]


## Finish a part: with painted light, give every vertex its paint normal (the face normals
## that meet at a point, averaged when they are within smooth_deg of each other, so round
## forms get one clean shadow edge and real creases stay hard), then commit.
func _finish(b, smooth_deg: float = 75.0, strength: float = 1.0) -> void:
	if detail > 0:
		paint_normals(b.target, smooth_deg, strength)
	b.commit()


static func paint_normals(g, smooth_deg: float, strength: float = 1.0) -> void:
	var cnt: int = g.verts.size()
	var buckets := {}
	var keys: Array = []
	keys.resize(cnt)
	for i in cnt:
		var p: Vector3 = g.verts[i]
		var key := Vector3i(roundi(p.x * 4000.0), roundi(p.y * 4000.0), roundi(p.z * 4000.0))
		keys[i] = key
		if not buckets.has(key):
			buckets[key] = []
		# distinct face normals only (a quad's two triangles count once)
		var nrm: Vector3 = g.normals[i]
		var dup := false
		for q in buckets[key]:
			if (q as Vector3).dot(nrm) > 0.9995:
				dup = true
				break
		if not dup:
			buckets[key].append(nrm)
	var cos_max: float = cos(deg_to_rad(smooth_deg))
	for i in cnt:
		var ni: Vector3 = g.normals[i]
		var acc := Vector3.ZERO
		for q in buckets[keys[i]]:
			if ni.dot(q) >= cos_max:
				acc += q
		acc = acc.normalized() if acc.length_squared() > 1e-8 else ni
		g.c0[i * 4] = acc.x
		g.c0[i * 4 + 1] = acc.y
		g.c0[i * 4 + 2] = acc.z
		g.c0[i * 4 + 3] = strength


## Elliptic ring at height y: x = rx sin(a), z = cz + (zf | zb) cos(a); a = 0 is the front.
static func ring(y: float, cz: float, rx: float, zf: float, zb: float, n: int = 10, cx: float = 0.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var a: float = TAU * float(i) / float(n)
		var c: float = cos(a)
		pts.append(Vector3(cx + rx * sin(a), y, cz + (zf if c >= 0.0 else zb) * c))
	return pts


## Loft a stack of rings (bottom to top) into a closed solid.
static func stack(b, rings: Array, shade) -> void:
	for i in range(rings.size() - 1):
		b.loft(rings[i], rings[i + 1], shade, false)
	b.poly(rings[0], shade, Vector3(0, -1, 0))
	b.poly(rings[rings.size() - 1], shade, Vector3(0, 1, 0))


## Front of the torso at pelvis-local height y and x: the coat ring surface (z), for
## laying flat panels onto the chest.
func _chest_z(y: float, x: float, tf: float, tdz: float, tw: float) -> float:
	var r0: Array = TORSO_RINGS[0]
	var r1: Array = TORSO_RINGS[0]
	for k in range(TORSO_RINGS.size() - 1):
		if y >= float(TORSO_RINGS[k][0]) and y <= float(TORSO_RINGS[k + 1][0]):
			r0 = TORSO_RINGS[k]
			r1 = TORSO_RINGS[k + 1]
	var t: float = clampf((y - float(r0[0])) / maxf(float(r1[0]) - float(r0[0]), 1e-4), 0.0, 1.0)
	var cz: float = lerpf(float(r0[1]), float(r1[1]), t) + tdz
	var rx: float = lerpf(float(r0[2]), float(r1[2]), t) * tw
	var zf: float = lerpf(float(r0[3]), float(r1[3]), t) * tf
	return cz + zf * sqrt(maxf(1.0 - (x / rx) * (x / rx), 0.0))


## a V panel on the chest: half width w0 at y0 (top) narrowing to 0 at y1, lifted dz off
## the coat, built as a curved grid so it follows the chest
func _v_panel(b, y0: float, y1: float, w0: float, dz: float, col: Color, tf: float, tdz: float, tw: float) -> void:
	var rows := 6
	var cols := 6
	for r in rows:
		var ya: float = lerpf(y0, y1, float(r) / rows)
		var yb: float = lerpf(y0, y1, float(r + 1) / rows)
		var wa: float = w0 * (1.0 - float(r) / rows)
		var wb: float = w0 * (1.0 - float(r + 1) / rows)
		for c in cols:
			var ua: float = lerpf(-1.0, 1.0, float(c) / cols)
			var ub: float = lerpf(-1.0, 1.0, float(c + 1) / cols)
			var q := PackedVector3Array()
			for pt in [Vector2(ua * wa, ya), Vector2(ub * wa, ya), Vector2(ub * wb, yb), Vector2(ua * wb, yb)]:
				q.append(Vector3(pt.x, pt.y - WAIST_Y, _chest_z(pt.y, pt.x, tf, tdz, tw) + dz))
			b.poly(q, col, Vector3(0, 0, 1))


## open coat front: a dark V-neck sweater, the shirt above it and a tie whose knot shows
## at the collar and which disappears under the sweater
func _build_front(b, tf: float, tdz: float, tw: float) -> void:
	var sweater := _col("sweater", "#2a1f22")
	var shirt := _col("shirt", "#7d7a74")
	var tie := _col("tie", "#4d1b1d")
	var top := 0.655
	_v_panel(b, top, 0.36, 0.085, 0.004, sweater, tf, tdz, tw)      # coat opening -> sweater
	_v_panel(b, top, 0.50, 0.05, 0.007, shirt, tf, tdz, tw)         # sweater V-neck -> shirt
	_v_panel(b, top, 0.505, 0.012, 0.010, tie, tf, tdz, tw)         # tie, into the sweater
	_v_panel(b, top, 0.625, 0.018, 0.011, tie, tf, tdz, tw)         # knot
	# shirt collar standing up around the front of the neck (reads in profile too)
	var cy0: float = top - WAIST_Y - 0.01
	var cy1: float = top - WAIST_Y + 0.035
	var n := 9
	for k in n:
		var a0: float = lerpf(-1.7, 1.7, float(k) / n)
		var a1: float = lerpf(-1.7, 1.7, float(k + 1) / n)
		var p0 := Vector3(0.062 * sin(a0), cy0, 0.035 + 0.066 * cos(a0))
		var p1 := Vector3(0.062 * sin(a1), cy0, 0.035 + 0.066 * cos(a1))
		var p2 := Vector3(0.056 * sin(a1), cy1, 0.035 + 0.060 * cos(a1))
		var p3 := Vector3(0.056 * sin(a0), cy1, 0.035 + 0.060 * cos(a0))
		b.poly(PackedVector3Array([p0, p1, p2, p3]), shirt)


# -------------------------------------------------------------------------------------
# Tailoring (detail >= 2): flat shapes laid onto the coat, one layer above it
# -------------------------------------------------------------------------------------

## c made darker (k < 1) or a step lighter (k > 1), keeping its hue
static func _tone(c: Color, k: float) -> Color:
	if k <= 1.0:
		return Color(c.r * k, c.g * k, c.b * k, c.a)
	var t: float = (k - 1.0)
	return Color(c.r + (1.0 - c.r) * t * 0.25, c.g + (1.0 - c.g) * t * 0.25, c.b + (1.0 - c.b) * t * 0.25, c.a)


## coat ring parameters [cz, rx, zf, zb] at pelvis-local height y (this figure's build)
func _torso_at(y: float) -> Array:
	var last: int = TORSO_RINGS.size() - 1
	var r0: Array = TORSO_RINGS[0]
	var r1: Array = TORSO_RINGS[0]
	if y >= float(TORSO_RINGS[last][0]):
		r0 = TORSO_RINGS[last]
		r1 = r0
	else:
		for k in range(last):
			if y >= float(TORSO_RINGS[k][0]) and y <= float(TORSO_RINGS[k + 1][0]):
				r0 = TORSO_RINGS[k]
				r1 = TORSO_RINGS[k + 1]
	var t: float = clampf((y - float(r0[0])) / maxf(float(r1[0]) - float(r0[0]), 1e-4), 0.0, 1.0)
	return [lerpf(float(r0[1]), float(r1[1]), t) + _tdz, lerpf(float(r0[2]), float(r1[2]), t) * _tw,
		lerpf(float(r0[3]), float(r1[3]), t) * _tf, lerpf(float(r0[4]), float(r1[4]), t) * _tb]


## Point on the coat (torso local) at pelvis-local height y and angle a (0 = front, 90 deg =
## the figure's left, 180 = back), pushed out by off.
func _tp(y: float, a: float, off: float = 0.0) -> Vector3:
	var r := _torso_at(y)
	var c: float = cos(a)
	return Vector3((float(r[1]) + off) * sin(a), y - WAIST_Y, float(r[0]) + ((float(r[2]) if c >= 0.0 else float(r[3])) + off) * c)


## Point on the chest (torso local) in front of pelvis-local (x, y), lifted off by off.
func _chest_pt(x: float, y: float, off: float = 0.0) -> Vector3:
	# keep clear of the coat's side (the chest falls away steeply there)
	var lim: float = float(_torso_at(y)[1]) * 0.9
	x = clampf(x, -lim, lim)
	var up: float = smoothstep(0.50, 0.60, y) * 1.4
	return Vector3(x, y - WAIST_Y + off * up, _chest_z(y, x, _tf, _tdz, _tw) + off)


## A strip wrapped around a ringed form. pt = Callable(v, a, off) -> Vector3 (local point at
## "height" v and angle a, pushed out by off); rows = [[v, a0, a1, off], ...]. flip = the
## strip faces inward (the inside of a collar).
func _band(b, pt: Callable, rows: Array, col, cols: int = 6, flip: bool = false) -> void:
	for r in range(rows.size() - 1):
		var ra: Array = rows[r]
		var rb: Array = rows[r + 1]
		for c in cols:
			var u0: float = float(c) / cols
			var u1: float = float(c + 1) / cols
			var p00: Vector3 = pt.call(ra[0], lerpf(ra[1], ra[2], u0), ra[3])
			var p01: Vector3 = pt.call(ra[0], lerpf(ra[1], ra[2], u1), ra[3])
			var p11: Vector3 = pt.call(rb[0], lerpf(rb[1], rb[2], u1), rb[3])
			var p10: Vector3 = pt.call(rb[0], lerpf(rb[1], rb[2], u0), rb[3])
			var um: float = (u0 + u1) * 0.5
			var inner: Vector3 = pt.call((float(ra[0]) + float(rb[0])) * 0.5,
				(lerpf(ra[1], ra[2], um) + lerpf(rb[1], rb[2], um)) * 0.5, (float(ra[3]) + float(rb[3])) * 0.5 - 0.04)
			_out_tri(b, p00, p01, p11, col, inner, flip)
			_out_tri(b, p00, p11, p10, col, inner, flip)


## one triangle facing away from the point `inner` (or toward it with flip)
func _out_tri(b, p0: Vector3, p1: Vector3, p2: Vector3, col, inner: Vector3, flip: bool = false) -> void:
	var n: Vector3 = (p1 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	if (n.dot((p0 + p1 + p2) / 3.0 - inner) < 0.0) != flip:
		n = -n
	b.tri(p0, p1, p2, col, n)


## A flat shape "painted" onto a curved front surface: the outline (x, y) is triangulated,
## split into pieces no longer than DECAL_EDGE, and every point placed by
## pt = Callable(x, y, off).
func _decal(b, outline: PackedVector2Array, pt: Callable, off: float, col, edge_limit := DECAL_EDGE) -> void:
	var idx: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for i in range(0, idx.size(), 3):
		_decal_tri(b, outline[idx[i]], outline[idx[i + 1]], outline[idx[i + 2]], pt, off, col, 5, edge_limit)


func _decal_tri(b, p0: Vector2, p1: Vector2, p2: Vector2, pt: Callable, off: float, col, sub: int, edge_limit: float) -> void:
	var longest: float = maxf(p0.distance_to(p1), maxf(p1.distance_to(p2), p2.distance_to(p0)))
	if sub <= 0 or longest < edge_limit:
		var a: Vector3 = pt.call(p0.x, p0.y, off)
		var c: Vector3 = pt.call(p1.x, p1.y, off)
		var d: Vector3 = pt.call(p2.x, p2.y, off)
		var n: Vector3 = (c - a).cross(d - a)
		if n.length_squared() < 1e-16:
			return
		n = n.normalized()
		if n.z < 0.0:
			n = -n
		b.tri(a, c, d, col, n)
		return
	var m01: Vector2 = (p0 + p1) * 0.5
	var m12: Vector2 = (p1 + p2) * 0.5
	var m20: Vector2 = (p2 + p0) * 0.5
	_decal_tri(b, p0, m01, m20, pt, off, col, sub - 1, edge_limit)
	_decal_tri(b, m01, p1, m12, pt, off, col, sub - 1, edge_limit)
	_decal_tri(b, m20, m12, p2, pt, off, col, sub - 1, edge_limit)
	_decal_tri(b, m01, m12, m20, pt, off, col, sub - 1, edge_limit)


static func _mirror(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(pts.size() - 1, -1, -1):
		out.append(Vector2(-pts[i].x, pts[i].y))
	return out


static func _shift(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + d)
	return out


## The trench coat: worn open over the suit (shirt, tie), with notched lapels, a turned-up
## collar, a belt with a buckle and the storm flap across the back. Every layer also gets a
## narrow painted shadow on the coat below its edge, so the layers read in any light.
func _build_tailoring(b, coat: Color) -> void:
	var suit := _col("sweater", "#241c1e")
	var shirt := _col("shirt", "#7d7a74")
	var tie := _col("tie", "#4d1b1d")
	var shadow := _tone(coat, 0.5)
	var top := 0.655
	var open_y := 0.19          # where the coat fronts meet (just above the belt)
	var open_w := 0.082         # half width of the opening at the collar
	# --- what shows in the opening: suit, shirt, tie -------------------------------------
	_v_panel(b, top, open_y, open_w, 0.003, suit, _tf, _tdz, _tw)
	_v_panel(b, top, 0.47, 0.046, 0.006, shirt, _tf, _tdz, _tw)
	_v_panel(b, top, 0.475, 0.011, 0.009, tie, _tf, _tdz, _tw)
	_v_panel(b, top, 0.622, 0.019, 0.011, tie, _tf, _tdz, _tw)
	# shirt collar points
	var cpt := Callable(self, "_chest_pt")
	var collar_pt := PackedVector2Array([Vector2(0.004, 0.652), Vector2(0.046, 0.655), Vector2(0.030, 0.598)])
	_decal(b, collar_pt, cpt, 0.0125, _tone(shirt, 1.25))
	_decal(b, _mirror(collar_pt), cpt, 0.0125, _tone(shirt, 1.25))
	# --- lapels ---------------------------------------------------------------------------
	var k: float = open_w / (top - open_y)
	var lapel := PackedVector2Array([
		Vector2(k * (0.612 - open_y) - 0.006, 0.612), Vector2(0.104, 0.612), Vector2(0.132, 0.578),
		Vector2(0.106, 0.552), Vector2(0.156, 0.520), Vector2(0.098, 0.38), Vector2(0.020, 0.200),
		Vector2(-0.002, 0.200),
	])
	var lapel_col := _tone(coat, 1.22)
	for side in [1.0, -1.0]:
		var o: PackedVector2Array = lapel if side > 0.0 else _mirror(lapel)
		_decal(b, _shift(o, Vector2(0.007 * side, -0.02)), cpt, 0.0045, shadow)
		_decal(b, o, cpt, 0.009, lapel_col)
	# --- collar, turned up around the back of the neck -----------------------------------
	var cl := Callable(self, "_collar_pt")
	var a0: float = deg_to_rad(42.0)
	var a1: float = deg_to_rad(318.0)
	_band(b, cl, [[0.0, a0, a1, 0.0], [0.55, a0, a1, 0.0], [1.0, a0, a1, 0.0]], lapel_col, 14)
	# The lip faces up, the two open ends forward. Radial normals would cull
	# parts of the lip when seen at eye level.
	for i in 14:
		var a := lerpf(a0, a1, i / 14.0)
		var next := lerpf(a0, a1, (i + 1) / 14.0)
		b.quad(_collar_pt(1, a, 0), _collar_pt(1, next, 0), _collar_pt(1, next, -0.012),
			_collar_pt(1, a, -0.012), lapel_col, Vector3.UP)
	for a in [a0, a1]:
		b.quad(_collar_pt(0, a, 0), _collar_pt(1, a, 0), _collar_pt(1, a, -0.012),
			_collar_pt(0, a, -0.012), lapel_col)
	_band(b, cl, [[0.0, a0, a1, -0.012], [1.0, a0, a1, -0.012]], _tone(coat, 0.7), 14, true)
	# --- storm flap across the back, its shadow below --------------------------------------
	var yk := Callable(self, "_yoke_pt")
	var b0: float = deg_to_rad(112.0)
	var b1: float = deg_to_rad(248.0)
	_band(b, yk, [[-0.16, b0, b1, 0.003], [0.02, b0, b1, 0.003]], shadow, 12)
	_band(b, yk, [[0.0, b0, b1, 0.008], [0.45, b0, b1, 0.007], [1.0, b0, b1, 0.002]], coat, 12)
	_band(b, yk, [[0.0, b0, b1, 0.003], [0.0, b0, b1, 0.008]], coat, 12)
	# --- belt, buckle, shadow under the belt ------------------------------------------------
	var tpc := Callable(self, "_tp")
	var belt_lo := PackedVector3Array()
	var belt_hi := PackedVector3Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		belt_lo.append(_tp(0.128, a, 0.009))
		belt_hi.append(_tp(0.174, a, 0.009))
	stack(b, [belt_lo, belt_hi], coat)
	var metal := coat.lerp(Builder.C(cfg.get("buckle", "#8a7858")), 0.45)
	var belt_pt := func(x: float, y: float, off: float) -> Vector3:
		var r := _torso_at(y)
		var rx: float = float(r[1]) + 0.009
		return Vector3(x, y - WAIST_Y, float(r[0]) + (float(r[2]) + 0.009) * sqrt(maxf(1.0 - (x / rx) * (x / rx), 0.0)) + off)
	_decal(b, PackedVector2Array([Vector2(-0.024, 0.125), Vector2(0.024, 0.125), Vector2(0.024, 0.177), Vector2(-0.024, 0.177)]), belt_pt, 0.004, metal)
	_decal(b, PackedVector2Array([Vector2(-0.014, 0.136), Vector2(0.014, 0.136), Vector2(0.014, 0.166), Vector2(-0.014, 0.166)]), belt_pt, 0.006, _tone(coat, 0.8))


## collar surface: v = 0 on the coat at the base of the neck, 1 = the upper edge (higher at
## the back), a = angle around the neck, off = outward
func _collar_pt(v: float, a: float, off: float) -> Vector3:
	var lo: Vector3 = _tp(0.608, a, 0.004 + off)
	var back: float = clampf(-cos(a), 0.0, 1.0)
	var y_top: float = lerpf(0.668, 0.708, back)
	var hi := Vector3((0.098 + off) * sin(a), y_top - WAIST_Y, 0.047 + _tdz + (0.082 + off) * cos(a))
	return lo.lerp(hi, v)


## storm flap surface on the back: v = 0 its lower edge (a shallow V), 1 = at the shoulders
func _yoke_pt(v: float, a: float, off: float) -> Vector3:
	var c: float = clampf(1.0 - absf(a - PI) / deg_to_rad(68.0), 0.0, 1.0)
	var y_lo: float = 0.385 - 0.035 * c
	return _tp(lerpf(y_lo, 0.555, v), a, off)


# -------------------------------------------------------------------------------------
# Head (detail >= 3): a shaped head without a face, and hair under (or without) the hat
# -------------------------------------------------------------------------------------

## head cross-sections, neck local: [y, cz, rx, zf, zb, e]; e < 1 squares the section off
## (a jaw with corners), 1 = an ellipse
const UPPER_HEAD := [
	[0.105, 0.055, 0.078, 0.079, 0.086, 0.82],     # cheekbones
	[0.142, 0.055, 0.079, 0.081, 0.086, 0.86],     # brow
	[0.200, 0.054, 0.077, 0.077, 0.077, 0.9],      # forehead
	[0.232, 0.050, 0.064, 0.060, 0.070, 1.0],
	[0.248, 0.048, 0.034, 0.030, 0.040, 1.0],      # crown
]
const HEAD_RINGS := [
	[-0.020, 0.030, 0.047, 0.050, 0.046, 1.0],     # neck
	[0.020, 0.034, 0.047, 0.052, 0.048, 1.0],
	[0.030, 0.050, 0.046, 0.074, 0.054, 0.9],      # under the chin
	[0.046, 0.053, 0.064, 0.079, 0.068, 0.78],     # chin and jaw corner
	[0.078, 0.055, 0.074, 0.0805, 0.080, 0.78],    # mouth level
] + UPPER_HEAD
const PORTRAIT_RINGS := DetectiveFace.JAW + UPPER_HEAD
const HAIR_N := 36
const DECAL_EDGE := 0.016      ## m: painted shapes are split into pieces no longer than this
var _head_sections := HEAD_RINGS


static func head_ring(y: float, cz: float, rx: float, zf: float, zb: float, e: float, n: int = 16) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(_head_xz(a, cz, rx, zf, zb, e, y))
	return pts


static func _head_xz(a: float, cz: float, rx: float, zf: float, zb: float, e: float, y: float) -> Vector3:
	var sn: float = sin(a)
	var cs: float = cos(a)
	return Vector3(rx * signf(sn) * pow(absf(sn), e), y, cz + (zf if cs >= 0.0 else zb) * signf(cs) * pow(absf(cs), e))


## head section [cz, rx, zf, zb, e] at neck-local height y
func _head_at(y: float) -> Array:
	var last: int = _head_sections.size() - 1
	var r0: Array = _head_sections[0]
	var r1: Array = _head_sections[0]
	if y >= float(_head_sections[last][0]):
		r0 = _head_sections[last]
		r1 = r0
	else:
		for k in range(last):
			if y >= float(_head_sections[k][0]) and y <= float(_head_sections[k + 1][0]):
				r0 = _head_sections[k]
				r1 = _head_sections[k + 1]
	var t: float = clampf((y - float(r0[0])) / maxf(float(r1[0]) - float(r0[0]), 1e-4), 0.0, 1.0)
	var out: Array = []
	for k in range(1, 6):
		out.append(lerpf(float(r0[k]), float(r1[k]), t))
	return out


## point on the head at height y and angle a (0 = front, 90 deg = his left), pushed out
func _hp(y: float, a: float, off: float = 0.0) -> Vector3:
	var r := _head_at(y)
	return _head_xz(a, float(r[0]), float(r[1]) + off, float(r[2]) + off, float(r[3]) + off, float(r[4]), y)


## Keep the smooth, unmarked head for the cast. Only the player opts into ink.
func _build_head(b, skin: Color) -> void:
	var portrait := bool(cfg.get("portrait", false))
	# Project the ink onto the same profile that defines the mesh.
	_head_sections = PORTRAIT_RINGS if portrait else HEAD_RINGS
	var under := _tone(skin, 0.46 if portrait else 0.66)
	var skin_shade := func(p: Vector3, n: Vector3) -> Color:
		if portrait:
			return under if n.y < -0.88 else skin
		return under if p.y < 0.026 else skin
	var rings: Array = []
	var segments := 40 if portrait else 16
	if portrait:
		# The sloping underside of the jaw meets a separate, shaded neck.
		stack(b, [ring(-0.020, 0.030, 0.047, 0.050, 0.046, 20),
			ring(0.070, 0.034, 0.048, 0.052, 0.049, 20)], under)
	for r in _head_sections:
		rings.append(head_ring(float(r[0]), float(r[1]), float(r[2]), float(r[3]), float(r[4]), float(r[5]), segments))
	stack(b, rings, skin_shade)


## lower edge of the hair around the head (neck-local y) at angle a: forehead, temple,
## sideburn, the arc over the ear, the tapered nape
static func _hair_edge(a: float) -> float:
	var d: float = absf(rad_to_deg(wrapf(a, -PI, PI)))
	var pts := [[0.0, 0.200], [30.0, 0.201], [50.0, 0.197], [58.0, 0.170], [63.0, 0.134], [78.0, 0.130], [84.0, 0.152], [108.0, 0.155], [122.0, 0.114], [150.0, 0.094], [180.0, 0.088]]
	for k in range(pts.size() - 1):
		if d <= float(pts[k + 1][0]):
			return lerpf(float(pts[k][1]), float(pts[k + 1][1]), (d - float(pts[k][0])) / (float(pts[k + 1][0]) - float(pts[k][0])))
	return 0.088


## Hair, two versions: the full haircut (swept back, with a wave over the forehead) for the
## bare head, and the strip that shows below the hat band. set_hat() shows one of them.
func _build_hair(hair: Color, rx_hat: float) -> void:
	hair_full_node = Node3D.new()
	hair_full_node.name = "hair"
	neck.add_child(hair_full_node)
	hair_hat_node = Node3D.new()
	hair_hat_node.name = "hair_under_hat"
	neck.add_child(hair_hat_node)
	for part in [hair_full_node, hair_hat_node]:
		var b = _builder(part)
		b.light = rx_hat
		if cfg.get("portrait", false):
			DetectiveHair.build(self, b, hair, part == hair_hat_node)
		elif part == hair_hat_node:
			_build_hat_hair(b, hair)
		else:
			_build_swept_hair(b, hair)
		_finish(b, 50.0)


func _build_swept_hair(b, hair: Color) -> void:
	# short sides and back: a thin layer close to the head, a shade darker
	var side_col := _tone(hair, 0.86)
	var rings: Array = []
	for t in [0.0, 0.5, 1.0]:
		var pts := PackedVector3Array()
		for i in HAIR_N:
			var a: float = TAU * float(i) / float(HAIR_N)
			var y: float = lerpf(_hair_edge(a), 0.208, t)
			var q: Vector3 = _hp(y, a, 0.0035)
			pts.append(q)
		rings.append(pts)
	_hair_edge_fill(b, rings[0], side_col)
	for i in range(rings.size() - 1):
		b.loft(rings[i], rings[i + 1], side_col, false)
	# the top: one mass swept from the forehead back over the crown, a step wider than the
	# sides, parted on his right and piled higher toward the part. Built from cross-sections
	# front to back: [z, half width, base y, peak y, sideways shift]
	var secs := [
		[0.1335, 0.056, 0.199, 0.212, -0.004],
		[0.118, 0.070, 0.196, 0.256, -0.005],
		[0.092, 0.080, 0.190, 0.284, -0.004],
		[0.052, 0.084, 0.185, 0.284, 0.0],
		[0.006, 0.084, 0.177, 0.270, 0.0],
		[-0.029, 0.072, 0.160, 0.242, 0.0],
		[-0.045, 0.046, 0.150, 0.204, 0.0],
	]
	# the arch across the head: [x / half width, height 0..1]; the part is the notch
	var arch := [[1.0, 0.0], [0.94, 0.40], [0.78, 0.70], [0.50, 0.86], [0.15, 0.94], [-0.20, 1.0],
		[-0.46, 0.96], [-0.60, 0.72], [-0.70, 0.74], [-0.92, 0.42], [-1.0, 0.0]]
	# the hairline under the first section: up at the temples, a point in the middle
	var line := [[-0.62, 0.007], [-0.30, 0.011], [0.0, -0.005], [0.30, 0.011], [0.62, 0.007]]
	var caps: Array = []
	for k in secs.size():
		var sc: Array = secs[k]
		var pts2 := PackedVector3Array()
		for q2 in arch:
			pts2.append(Vector3(float(sc[1]) * float(q2[0]) + float(sc[4]), lerpf(float(sc[2]), float(sc[3]), float(q2[1])), float(sc[0])))
		for q3 in line:
			pts2.append(Vector3(float(sc[1]) * float(q3[0]) + float(sc[4]), float(sc[2]) + (float(q3[1]) if k == 0 else 0.0), float(sc[0])))
		caps.append(pts2)
	for i in range(caps.size() - 1):
		b.loft(caps[i], caps[i + 1], hair, false)
	b.poly(caps[0], hair, Vector3(0, 0, 1))
	b.poly(caps[caps.size() - 1], hair, Vector3(0, 0, -1))


func _build_hat_hair(b, hair: Color) -> void:
	var lo := PackedVector3Array()
	var mid := PackedVector3Array()
	var hi := PackedVector3Array()
	for i in HAIR_N:
		var a3: float = TAU * float(i) / float(HAIR_N)
		var y0: float = minf(_hair_edge(a3), 0.170)
		lo.append(_hp(y0, a3, 0.004))
		mid.append(_hp(lerpf(y0, 0.172, 0.5), a3, 0.0055))
		hi.append(_hp(0.172, a3, 0.005))
	_hair_edge_fill(b, lo, hair)
	b.loft(lo, mid, hair, false)
	b.loft(mid, hi, hair, false)


func _hair_edge_fill(b, edge: PackedVector3Array, hair: Color) -> void:
	for i in HAIR_N:
		var j := (i + 1) % HAIR_N
		b.quad(edge[i], edge[j], _hp(edge[j].y, TAU * j / HAIR_N, -0.003),
			_hp(edge[i].y, TAU * i / HAIR_N, -0.003), hair, Vector3.DOWN)


## Hat on or off (the haircut underneath changes with it).
func set_hat(on: bool) -> void:
	if hat_node:
		hat_node.visible = on
	if hair_hat_node:
		hair_hat_node.visible = on
	if hair_full_node:
		hair_full_node.visible = not on


## Trouser cross-section at height y: 6 flat facets, a sharp crease at the front and a
## flatter back (pressed wool, not a tube). k = 0 gives a softer 8-sided slim leg.
## brk > 0 drops the back of the ring (the hem breaks over the shoe at the front).
static func trouser_ring(y: float, rx: float, zf: float, zb: float, k: float = 1.0, brk: float = 0.0) -> PackedVector3Array:
	if k <= 0.01:
		return ring(y, 0.0, rx, zf, zb, 8)
	var pts := PackedVector3Array()
	pts.append(Vector3(0.0, y + brk, zf))                 # front crease
	pts.append(Vector3(rx, y + brk * 0.5, zf * 0.35))
	pts.append(Vector3(rx, y - brk * 0.5, -zb * 0.55))
	pts.append(Vector3(rx * 0.45, y - brk, -zb))
	pts.append(Vector3(-rx * 0.45, y - brk, -zb))
	pts.append(Vector3(-rx, y - brk * 0.5, -zb * 0.55))
	pts.append(Vector3(-rx, y + brk * 0.5, zf * 0.35))
	return pts


func _build_thigh(b, lw: float, trousers: Color) -> void:
	# thighs stay inside the coat: kept slim so a trailing leg never pokes through it
	stack(b, [
		trouser_ring(-THIGH, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw),
		trouser_ring(0.04, lerpf(0.062, 0.068, lw), lerpf(0.064, 0.07, lw), lerpf(0.060, 0.066, lw), lw),
	], trousers)


## Shin-local. Fitted outfits can shape the break to each shoe.
func _build_shin(b, lw: float, trousers: Color) -> void:
	var hem_lo: float = lerpf(-SHIN + 0.02, -SHIN + 0.005, lw)
	stack(b, [
		trouser_ring(hem_lo, lerpf(0.052, 0.080, lw), lerpf(0.056, 0.084, lw), lerpf(0.054, 0.080, lw), lw, lerpf(0.0, 0.012, lw)),
		trouser_ring(0.0, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw),
	], trousers)


## Polished oxford: a full rounded upper (not flat), a rounded toe, a separate heel block and a
## raised arch; the toe cap catches a little light. Ankle-local, toes toward +z.
func _dress_shoe(b, col: Color) -> void:
	var hi := col.lerp(Color("#3a3f44"), 0.35)
	var shade := func(p: Vector3, n: Vector3) -> Color:
		return hi if (n.y > 0.4 and p.z > 0.1) else col
	var sole: float = -ANKLE_H
	# [z, half width, top y, bottom y]
	var secs := [
		[-0.055, 0.036, 0.012, sole],
		[-0.025, 0.042, 0.022, sole],
		[0.015, 0.045, 0.012, sole + 0.006],
		[0.055, 0.047, 0.006, sole + 0.012],
		[0.100, 0.047, -0.004, sole + 0.002],
		[0.145, 0.043, -0.012, sole],
		[0.178, 0.034, -0.020, sole],
		[0.200, 0.020, -0.030, sole + 0.004],
	]
	var rings: Array = []
	for q in secs:
		var z: float = q[0]
		var w: float = q[1]
		var t: float = q[2]
		var bo: float = q[3]
		rings.append(PackedVector3Array([Vector3(-w, bo, z), Vector3(w, bo, z), Vector3(w, t - 0.012, z),
			Vector3(w * 0.55, t, z), Vector3(-w * 0.55, t, z), Vector3(-w, t - 0.012, z)]))
	for i in range(rings.size() - 1):
		b.loft(rings[i], rings[i + 1], shade, false)
	b.poly(rings[0], col, Vector3(0, 0, -1))
	b.poly(rings[rings.size() - 1], col, Vector3(0, 0, 1))
	b.poly(PackedVector3Array([rings[0][0], rings[0][1], rings[rings.size() - 1][1], rings[rings.size() - 1][0]]), col, Vector3(0, -1, 0))


func _col(key: String, dflt: String) -> Color:
	return Builder.C(cfg.get(key, dflt))


func _build_meshes() -> void:
	var coat := _col("coat", "#16191c")
	var hat := _col("hat", "#1b1610")
	var skin := _col("skin", "#4a4038")
	var hand := Builder.C(cfg.get("hand", cfg.get("skin", "#4a4038")))
	var hair := _col("hair", "#141210")
	var trousers := _col("trousers", "#15171a")
	var shoes := _col("shoes", "#0f0f10")
	var rx_coat: float = _coat_rx
	var rx_hat: float = float(cfg.get("rx_hat", 0.12))
	var rx_skin: float = float(cfg.get("rx_skin", 0.7))
	var rx_legs: float = float(cfg.get("rx_legs", 0.25))

	# --- torso (coat upper body, collar) --------------------------------------------
	var b = _builder(torso)
	b.light = rx_coat
	# per-figure build: torso_f / torso_b scale the chest / back depth, torso_dz shifts it
	var tf: float = float(cfg.get("torso_f", 1.0))
	var tb: float = float(cfg.get("torso_b", 1.0))
	var tdz: float = float(cfg.get("torso_dz", 0.0))
	var tw: float = float(cfg.get("torso_w", 1.0))
	_tf = tf
	_tb = tb
	_tdz = tdz
	_tw = tw
	var rings: Array = []
	for r in TORSO_RINGS:
		rings.append(ring(float(r[0]) - WAIST_Y, float(r[1]) + tdz, float(r[2]) * tw, float(r[3]) * tf, float(r[4]) * tb, 12))
	stack(b, rings, coat)
	if detail >= 2:
		_skirt_open_col = _tone(coat, 0.62)
		_skirt_open_col.a = _coat_fog
		_build_tailoring(b, coat)
	elif cfg.has("sweater"):
		_build_front(b, tf, tdz, tw)
	_finish(b)

	# --- head + fedora ---------------------------------------------------------------
	b = _builder(neck)
	b.light = rx_skin
	# short 1930s cut: hair only above ear level on the sides and back (tapered nape), the
	# face, ears and neck below it are skin. hair_y (cfg) moves the hairline (neck local).
	var hair_y: float = float(cfg.get("hair_y", 0.118))
	var face_shade := func(p: Vector3, n: Vector3) -> Color:
		if n.z > 0.25 and p.y < 0.165:
			return skin
		# one hairline all round, just above the ear (no hair down the back of the neck)
		return hair if p.y >= hair_y else skin
	if detail >= 3:
		_build_head(b, skin)
	else:
		stack(b, [
			ring(-0.02, 0.030, 0.048, 0.050, 0.045, 10),
			ring(0.035, 0.055, 0.066, 0.070, 0.066, 10),
			ring(0.068, 0.057, 0.072, 0.074, 0.075, 10),
			ring(0.11, 0.058, 0.078, 0.078, 0.084, 10),
			ring(0.12, 0.058, 0.078, 0.078, 0.085, 10),
			ring(0.185, 0.056, 0.076, 0.076, 0.086, 10),
			ring(0.225, 0.056, 0.055, 0.060, 0.065, 10),
		], face_shade)
	_finish(b, 58.0)
	var portrait := detail >= 3 and bool(cfg.get("portrait", false))
	if portrait:
		DetectiveFace.new().build(self, skin, rx_skin)
	# the hat is its own node, so it can come off (set_hat)
	hat_node = Node3D.new()
	hat_node.name = "hat"
	neck.add_child(hat_node)
	b = _builder(hat_node)
	b.light = rx_hat
	# brim (world y ~1.735): an ellipse 0.28 x 0.30 m, slightly turned down at the front
	var hs: float = float(cfg.get("brim_scale", 1.0))
	var brim_lo := ring(0.168, 0.055, 0.135 * hs, 0.140 * hs, 0.145 * hs, 16)
	var brim_hi := ring(0.184, 0.055, 0.135 * hs, 0.140 * hs, 0.145 * hs, 16)
	for i in brim_lo.size():
		var dz: float = brim_lo[i].z - 0.06
		var droop: float = 0.018 * clampf(dz / 0.158, 0.0, 1.0)
		var lo: Vector3 = brim_lo[i]
		var hi: Vector3 = brim_hi[i]
		lo.y -= droop
		hi.y -= droop
		brim_lo[i] = lo
		brim_hi[i] = hi
	b.loft(brim_lo, brim_hi, hat, false)
	# The brim dips at the front. Fan both surfaces out from the crown so
	# they stay closed where a planar cap would cut across the fold.
	for i in brim_lo.size():
		var j := (i + 1) % brim_lo.size()
		b.tri(Vector3(0, 0.168, 0.055), brim_lo[i], brim_lo[j], hat, Vector3.DOWN)
		b.tri(Vector3(0, 0.184, 0.055), brim_hi[i], brim_hi[j], hat, Vector3.UP)
	# crown up to world 1.845 with the fedora pinch on top
	stack(b, [
		ring(0.166, 0.062, 0.084, 0.096, 0.092, 12),
		ring(0.255, 0.062, 0.078, 0.088, 0.086, 12),
		ring(0.282, 0.062, 0.066, 0.072, 0.070, 12),
		ring(0.290, 0.065, 0.040, 0.050, 0.048, 12),
	], hat)
	if detail >= 2:
		# the ribbon around the crown
		stack(b, [
			ring(0.187, 0.062, 0.0865, 0.0985, 0.0945, 12),
			ring(0.216, 0.062, 0.0845, 0.0960, 0.0925, 12),
		], _col("hat_band", "#0b0908") if cfg.has("hat_band") else _tone(hat, 0.5))
	if detail >= 3:
		# the brim's shadow across the eyes (painted; it goes away with the hat)
		b.light = rx_skin
		if portrait:
			DetectiveFace.brim_shadow(self, b, skin)
		else:
			_band(b, _hp, [[0.112, deg_to_rad(-112.0), deg_to_rad(112.0), 0.0036], [0.150, deg_to_rad(-112.0), deg_to_rad(112.0), 0.0036],
				[0.180, deg_to_rad(-112.0), deg_to_rad(112.0), 0.0036]], _tone(skin, 0.52), 16)
	_finish(b)
	if detail >= 3:
		_build_hair(hair, rx_hat)
	set_hat(bool(cfg.get("hat_on", true)))

	# --- arms ------------------------------------------------------------------------
	for i in 2:
		b = _builder(shoulders[i])
		b.light = rx_coat
		# the sleeve top stays inside the padded shoulder (no knob on top of it)
		stack(b, [
			ring(-UPPER_ARM - 0.02, 0.0, 0.054, 0.056, 0.056, 8),
			ring(-0.10, 0.0, 0.058, 0.062, 0.060, 8),
			ring(-0.005, 0.0, 0.058, 0.064, 0.062, 8),
			ring(0.025, 0.0, 0.040, 0.046, 0.046, 8),
		], coat)
		_finish(b)
		b = _builder(elbows[i])
		b.light = rx_coat
		stack(b, [
			ring(-FOREARM, 0.0, 0.050, 0.052, 0.050, 8),
			ring(0.02, 0.0, 0.054, 0.056, 0.055, 8),
		], coat)
		if detail >= 2:
			# sleeve strap above the cuff, and a sliver of shirt cuff at the wrist
			stack(b, [
				ring(-FOREARM + 0.045, 0.0, 0.0565, 0.0585, 0.0565, 8),
				ring(-FOREARM + 0.078, 0.0, 0.0575, 0.0595, 0.0575, 8),
			], coat)
		_finish(b)
		var hn := Node3D.new()
		hn.name = "hand"
		elbows[i].add_child(hn)
		b = _builder(hn)
		if detail >= 2:
			stack(b, [
				ring(-FOREARM - 0.010, 0.001, 0.023, 0.033, 0.031, 8),
				ring(-FOREARM + 0.004, 0.0, 0.023, 0.033, 0.031, 8),
			], _col("shirt", "#7d7a74"))
		b.light = rx_skin
		if detail >= 2:
			# a mitten with a thumb (no separate fingers): a narrow wrist, widest at the
			# knuckles, a rounded tip, the fingers curled a little toward the palm (palm
			# = toward the body), and the whole hand turned so the back of it shows from
			# the front, the way a relaxed arm hangs
			var palm: float = -1.0 if i == 1 else 1.0      # +x for the right hand
			# ONE piece: the thumb is the front of the palm swelling out and stepping back
			# in at its tip (a notch in the outline), not a separate part
			stack(b, [
				ring(-FOREARM - 0.112, 0.002, 0.007, 0.016, 0.015, 8, 0.018 * palm),
				ring(-FOREARM - 0.104, 0.002, 0.012, 0.027, 0.025, 8, 0.015 * palm),
				ring(-FOREARM - 0.086, 0.002, 0.016, 0.034, 0.032, 8, 0.008 * palm),
				ring(-FOREARM - 0.064, 0.002, 0.0175, 0.036, 0.034, 8, 0.002 * palm),
				ring(-FOREARM - 0.058, 0.002, 0.018, 0.037, 0.034, 8),
				ring(-FOREARM - 0.054, 0.002, 0.018, 0.050, 0.034, 8),      # thumb tip
				ring(-FOREARM - 0.036, 0.002, 0.018, 0.049, 0.033, 8),
				ring(-FOREARM - 0.016, 0.001, 0.018, 0.040, 0.031, 8),
				ring(-FOREARM + 0.005, 0.0, 0.018, 0.026, 0.024, 8),
			], hand)
			hn.rotation = Vector3(0.0, deg_to_rad(float(cfg.get("hand_turn", 35.0))) * palm, 0.0)
		else:
			stack(b, [
				ring(-FOREARM - 0.095, 0.012, 0.026, 0.040, 0.030, 8),
				ring(-FOREARM - 0.03, 0.005, 0.032, 0.046, 0.040, 8),
				ring(-FOREARM + 0.005, 0.0, 0.030, 0.040, 0.036, 8),
			], hand)
		_finish(b)

	# --- legs ------------------------------------------------------------------------
	# 1930s wide-leg trousers: flat-sided (6 facets, a front crease), straight and wide
	# below the coat, a slight break over the shoe at the front. legs_w (cfg): 1 = wide
	# trousers (default), 0 = the old slim legs (stockings etc.)
	var lw: float = float(cfg.get("legs_w", 1.0))
	for i in 2:
		b = _builder(hips[i])
		b.light = rx_legs
		_build_thigh(b, lw, trousers)
		_finish(b)
		b = _builder(knees[i])
		b.light = rx_legs
		# knee: the thigh ends and the shin starts exactly at the joint with the same
		# section; a short mitre piece turned by half the bend (_set_leg) fills the
		# wedge in front, so a bent knee is one clean angled fold
		var kn_rx: float = lerpf(0.06, 0.072, lw)
		var kn_zf: float = lerpf(0.064, 0.076, lw)
		var kn_zb: float = lerpf(0.062, 0.072, lw)
		var cap := Node3D.new()
		cap.name = "kneecap"
		knees[i].add_child(cap)
		knee_caps.append(cap)
		var bc = _builder(cap)
		bc.light = rx_legs
		stack(bc, [trouser_ring(-1.0, kn_rx, kn_zf, kn_zb, lw), trouser_ring(1.0, kn_rx, kn_zf, kn_zb, lw)], trousers)
		_finish(bc)
		_build_shin(b, lw, trousers)
		_finish(b)
		b = _builder(ankles[i])
		b.light = rx_legs
		_dress_shoe(b, shoes)
		_finish(b)

	# --- coat skirt (dynamic) ----------------------------------------------------------
	_skirt_top = ring(WAIST_Y + 0.02, -0.005, 0.168, 0.156, 0.166, SKIRT_N)
	skirt_mesh = ArrayMesh.new()
	skirt_mi = MeshInstance3D.new()
	skirt_mi.name = "skirt"
	skirt_mi.mesh = skirt_mesh
	skirt_mi.material_override = _mat if detail > 0 else world.mats.get("surface")
	skirt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pelvis.add_child(skirt_mi)


# =====================================================================================
# Coat skirt (re-lofted per pose)
# =====================================================================================

## hem: Array of SKIRT_N Vector3 (pelvis local), same angular order as _skirt_top.
func _update_skirt(hem: PackedVector3Array) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uv2 := PackedVector2Array()
	var col := _coat_col
	col.a = _coat_fog
	var lw := Vector2(_coat_rx, 0.0)
	var n: int = SKIRT_N
	var center := Vector3.ZERO
	for p in hem:
		center += p
	center /= float(n)
	for i in n:
		var j: int = (i + 1) % n
		var a: Vector3 = _skirt_top[i]
		var b: Vector3 = _skirt_top[j]
		var c: Vector3 = hem[j]
		var d: Vector3 = hem[i]
		var nrm: Vector3 = (b - a).cross(d - a)
		if nrm.length_squared() < 1e-12:
			nrm = (c - d).cross(a - d)
		nrm = nrm.normalized()
		var mid: Vector3 = (a + b + c + d) * 0.25
		if nrm.dot(mid - Vector3(0, mid.y, center.z)) < 0.0:
			nrm = -nrm
		var fc: Color = col
		if detail >= 2 and i == 0:
			fc = _skirt_open_col     # the front overlap: one fold of shadow below the belt
		_tri(verts, norms, cols, uv2, a, b, c, nrm, fc, lw)
		_tri(verts, norms, cols, uv2, a, c, d, nrm, fc, lw)
	# bottom cap (fan), faces down
	for i in n:
		var j: int = (i + 1) % n
		_tri(verts, norms, cols, uv2, center, hem[i], hem[j], Vector3(0, -1, 0), col, lw)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	skirt_mesh.clear_surfaces()
	if detail > 0:
		# paint normals: the side normals averaged around the cone (one clean shadow edge)
		var pn := PackedFloat32Array()
		pn.resize(verts.size() * 4)
		var col_n: Array = []
		for i in n:
			var h: int = (i + n - 1) % n
			col_n.append((norms[h * 6] + norms[i * 6]).normalized())
		for v in verts.size():
			var q: Vector3 = norms[v]
			if v < n * 6:
				# which ring column does this vertex sit on?
				var seg: int = v / 6
				var p: Vector3 = verts[v]
				var i0: int = seg
				var i1: int = (seg + 1) % n
				var on0: bool = p.distance_squared_to(_skirt_top[i0]) < 1e-10 or p.distance_squared_to(hem[i0]) < 1e-10
				q = col_n[i0] if on0 else col_n[i1]
			pn[v * 4] = q.x
			pn[v * 4 + 1] = q.y
			pn[v * 4 + 2] = q.z
			pn[v * 4 + 3] = 1.0
		arr[Mesh.ARRAY_CUSTOM0] = pn
		skirt_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	else:
		skirt_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


## Godot front faces are clockwise seen from the normal side (same rule as DecoBuilder).
static func _tri(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, uv2: PackedVector2Array,
		a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, lw: Vector2) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	for p in [a, b, c]:
		verts.append(p)
		norms.append(n)
		cols.append(col)
		uv2.append(lw)


# =====================================================================================
# Poses
# =====================================================================================

## 2-bone leg IK in the sagittal plane. Target = ankle relative to the hip joint as
## (y, z) with y < 0. Returns [thigh_fwd_angle, knee_flex] (radians).
static func leg_ik(ty: float, tz: float) -> Vector2:
	var dist: float = clampf(sqrt(ty * ty + tz * tz), absf(THIGH - SHIN) + 0.01, THIGH + SHIN - 0.0005)
	var alpha: float = atan2(tz, -ty)      # direction to the ankle, from straight down, + = forward
	var cos_b: float = clampf((THIGH * THIGH + dist * dist - SHIN * SHIN) / (2.0 * THIGH * dist), -1.0, 1.0)
	var beta: float = acos(cos_b)
	var cos_k: float = clampf((THIGH * THIGH + SHIN * SHIN - dist * dist) / (2.0 * THIGH * SHIN), -1.0, 1.0)
	var knee: float = PI - acos(cos_k)
	return Vector2(alpha + beta, knee)


func _set_leg(i: int, thigh_fwd: float, knee_flex: float, foot_pitch: float) -> void:
	# positive rotation.x swings a hanging limb BACKWARD, so forward = negative
	hips[i].rotation = Vector3(-thigh_fwd, 0, 0)
	knees[i].rotation = Vector3(knee_flex, 0, 0)
	if i < knee_caps.size():
		# half way back toward the thigh; its length covers the open wedge in front
		knee_caps[i].rotation = Vector3(-knee_flex * 0.5, 0, 0)
		knee_caps[i].scale = Vector3(1.0, 0.076 * tan(clampf(absf(knee_flex), 0.0, 2.6) * 0.5) + 0.001, 1.0)
	ankles[i].rotation = Vector3(thigh_fwd - knee_flex + foot_pitch, 0, 0)
	var k := Vector2(-THIGH * cos(thigh_fwd), THIGH * sin(thigh_fwd))
	var sa: float = thigh_fwd - knee_flex
	_leg_k[i] = k
	_leg_a[i] = k + Vector2(-SHIN * cos(sa), SHIN * sin(sa))


func _set_arm(i: int, swing_fwd: float, elbow_fwd: float, abduct: float = 0.0) -> void:
	var side: float = -1.0 if i == 0 else 1.0
	shoulders[i].rotation = Vector3(-swing_fwd, 0, abduct * side)
	elbows[i].rotation = Vector3(-elbow_fwd, 0, 0)


## Pelvis-local z of leg i where it crosses height y (on the shin or thigh).
func _leg_z_at(i: int, y: float) -> float:
	return float(_hip_z[i]) + _leg_z_rel(i, y)


func _leg_z_rel(i: int, y: float) -> float:
	var hip := Vector2(0, 0)
	var k: Vector2 = _leg_k[i]
	var a: Vector2 = _leg_a[i]
	if y >= k.x:
		var t: float = clampf((y - hip.x) / minf(k.x - hip.x, -1e-4), 0.0, 1.0)
		return lerpf(hip.y, k.y, t)
	var t2: float = clampf((y - k.x) / minf(a.x - k.x, -1e-4), 0.0, 1.0)
	return lerpf(k.y, a.y, t2)


## Default shoe pivots at the ball. Other sole profiles can follow the toe.
func _ankle_rise(pitch: float) -> float:
	return BALL * sin(pitch)


## Walk cycle. phase: 0..1 per stride (right leg planted in front at 0), amount: 0 = stand
## still .. 1 = full stride, speed01: 0..1 drives extra coat flare.
## extra (optional, the player's physics): lean (deg, + = forward, into acceleration),
## bank (deg, + = toward the figure's left, into a turn), breath (-1..1, idle breathing),
## hem (Vector2 m: coat hem offset x = left, y = forward; secondary motion), arms (deg,
## + = swung forward; arm inertia)
func pose_walk(phase: float, amount: float, speed01: float = 1.0, extra: Dictionary = {}) -> void:
	if bool(cfg.get("mocap", false)):
		_pose_mocap(phase, amount, speed01, extra)
		return
	var stride: float = float(cfg.get("stride", 1.0)) * amount
	var lift: float = 0.075 * amount
	var stand_lift := float(cfg.get("stand_lift", 0.0)) * (1.0 - smoothstep(0.0, 0.65, amount))
	var reach: float = (THIGH + SHIN) * 0.992 + stand_lift
	var zf := [0.0, 0.0]
	var yl := [0.0, 0.0]
	var pitch := [0.0, 0.0]
	var h: float = HIP_Y + stand_lift
	# hip spread (see below): fraction of the foot offset taken by the hip joint, front / back
	var spread_f: float = float(cfg.get("hip_spread_f", 0.15))
	var spread_b: float = float(cfg.get("hip_spread_b", 0.40))
	for i in 2:
		var ps: float = fposmod(phase + (0.0 if i == 0 else 0.5), 1.0)
		if ps < 0.5:
			# stance: the foot is planted, the hip passes over it
			zf[i] = stride * (0.25 - ps)
			var zr: float = float(zf[i]) * (1.0 - (spread_f if float(zf[i]) > 0.0 else spread_b))
			var hh: float = ANKLE_H + sqrt(maxf(reach * reach - zr * zr, 0.01))
			h = minf(h, hh)
			# heel rises at the end of stance
			pitch[i] = deg_to_rad(float(cfg.get("toe_off", 35.0))) * amount * smoothstep(0.3, 0.5, ps)
		else:
			# swing: ground speed eases 0 -> peak -> 0 while the body moves on
			var u: float = (ps - 0.5) / 0.5
			var e: float = u * u * (3.0 - 2.0 * u)
			zf[i] = -0.25 * stride + stride * e - 0.5 * stride * u
			yl[i] = lift * sin(PI * pow(u, 0.8))
			pitch[i] = deg_to_rad(float(cfg.get("toe_off", 35.0))) * amount * (1.0 - smoothstep(0.0, 0.3, u)) - deg_to_rad(10.0) * amount * smoothstep(0.55, 0.9, u) * (1.0 - smoothstep(0.9, 1.0, u))
	var sway: float = 0.012 * amount * cos(TAU * phase)
	pelvis.position = Vector3(sway, h, 0.0)
	var bank: float = deg_to_rad(float(extra.get("bank", 0.0)))
	var breath: float = float(extra.get("breath", 0.0))
	pelvis.position.y += 0.004 * breath
	pelvis.rotation = Vector3(0.0, deg_to_rad(4.0) * amount * cos(TAU * phase), deg_to_rad(1.5) * amount * sin(TAU * phase) - bank)
	for i in 2:
		# heel off: the foot pivots on the ball of the foot, lifting the ankle up and back
		var pt: float = maxf(float(pitch[i]), 0.0)
		var ay: float = ANKLE_H + float(yl[i]) + _ankle_rise(pt)
		var az: float = float(zf[i]) - BALL * (1.0 - cos(pt))
		# stylised like the painting: the hip joint slides with its leg (hidden in the coat),
		# so the visible shins stay nearly parallel instead of meeting under the pelvis
		var hz: float = (spread_f if float(zf[i]) > 0.0 else spread_b) * float(zf[i])
		hips[i].position.z = hz
		_hip_z[i] = hz
		var ik := leg_ik(-(h - ay), az - hz)
		_set_leg(i, ik.x, ik.y, pitch[i])
	# torso: slight forward lean, counter twist
	var lean: float = deg_to_rad(float(cfg.get("lean", 1.0)) + 1.0 * amount + float(extra.get("lean", 0.0)) + 0.6 * breath)
	torso.rotation = Vector3(lean, -deg_to_rad(5.0) * amount * cos(TAU * phase), 0.0)
	neck.rotation = Vector3(-lean * 0.6 + deg_to_rad(float(cfg.get("head_pitch", 0.0))), deg_to_rad(3.0) * amount * cos(TAU * phase), 0.0)
	# arms swing opposite to the same-side leg
	var amp: float = deg_to_rad(float(cfg.get("arm_swing", 20.0))) * amount
	var bias: float = deg_to_rad(float(cfg.get("arm_bias", 0.0)))
	for i in 2:
		var s: float = -cos(TAU * phase) if i == 0 else cos(TAU * phase)
		var sw: float = amp * s + bias * amount + deg_to_rad(float(extra.get("arms", 0.0)))
		# the shoulder hangs off the leaning torso: add the lean back so the arm hangs free
		_set_arm(i, sw + lean, deg_to_rad(float(cfg.get("elbow", 8.0))) + maxf(sw, 0.0) * 0.6, deg_to_rad(4.0))
	_skirt_walk(amount, speed01, extra.get("hem", Vector2.ZERO))


# =====================================================================================
# Motion-capture gait
# =====================================================================================

const LEG := THIGH + SHIN
const C_RZ := 0
const C_HIP := 10

## world meters per gait cycle at gait amount (walk 1 .. run 1.3)
func stride_m(amount: float) -> float:
	var b: float = clampf((amount - 1.0) / 0.3, 0.0, 1.0)
	return lerpf(Gait.WALK_STRIDE, Gait.RUN_STRIDE, b) * LEG * float(cfg.get("mocap_stride", 1.0))


static func _sample(tab: Array, phase: float) -> PackedFloat32Array:
	var f: float = fposmod(phase, 1.0) * Gait.N
	var i0: int = int(floor(f)) % Gait.N
	var i1: int = (i0 + 1) % Gait.N
	var t: float = f - floor(f)
	var a: Array = tab[i0]
	var c: Array = tab[i1]
	var out := PackedFloat32Array()
	out.resize(a.size())
	for k in a.size():
		out[k] = lerpf(float(a[k]), float(c[k]), t)
	return out


static var _means := {}

static func _mean(tab: Array, col: int) -> float:
	var key := "%d_%d" % [tab.size() * 1000 + int(float(tab[0][col]) * 100.0), col]
	if _means.has(key):
		return _means[key]
	var m := 0.0
	for r in tab:
		m += float(r[col])
	m /= float(tab.size())
	_means[key] = m
	return m


## the clips blended: walk (amount <= 1) .. run (amount 1.3); returns the sample with the
## angle columns made relative to each clip's mean (except arms: absolute) and the foot
## pitch relative to the flat foot at mid stance
func _gait_row(phase: float, amount: float) -> PackedFloat32Array:
	var b: float = clampf((amount - 1.0) / 0.3, 0.0, 1.0)
	var w := _clip_row(Gait.WALK, phase)
	if b <= 0.0:
		return w
	var r := _clip_row(Gait.RUN, phase)
	for k in w.size():
		w[k] = lerpf(w[k], r[k], b)
	return w


func _clip_row(tab: Array, phase: float) -> PackedFloat32Array:
	var v := _sample(tab, phase)
	# flat foot = each foot's pitch at its mid stance (right 0.25, left 0.75)
	v[2] -= float(_sample(tab, 0.25)[2])
	v[5] -= float(_sample(tab, 0.75)[5])
	for col in [11, 12, 13, 14, 15]:
		v[col] -= _mean(tab, col)
	return v


func _pose_mocap(phase: float, amount: float, speed01: float, extra: Dictionary) -> void:
	var g: float = clampf(amount, 0.0, 1.0)
	var row := _gait_row(phase, maxf(amount, 1.0))
	var k_stride: float = float(cfg.get("mocap_stride", 1.0))
	# pelvis height: the clip's bob around the standing height (scaled in with amount)
	var rest_height := HIP_Y + float(cfg.get("stand_lift", 0.0))
	var h: float = lerpf(rest_height, ANKLE_H + row[10] * LEG, g)
	var breath: float = float(extra.get("breath", 0.0))
	var bank: float = deg_to_rad(float(extra.get("bank", 0.0)))
	var sway: float = 0.008 * g * cos(TAU * phase)
	pelvis.position = Vector3(sway, h + 0.004 * breath, 0.0)
	# hips drop and turn a little each step; the spine cancels it above the waist (below)
	var p_yaw: float = deg_to_rad(row[11]) * g * 0.6
	var p_roll: float = deg_to_rad(row[12]) * g * 0.35
	pelvis.rotation = Vector3(0.0, p_yaw, p_roll - bank)
	var spread_f: float = float(cfg.get("hip_spread_f", 0.15))
	var spread_b: float = float(cfg.get("hip_spread_b", 0.40))
	for i in 2:
		var o: int = 0 if i == 0 else 3
		# ankle relative to the hip joint; at amount 0 both feet stand under the hips
		var az: float = row[o] * LEG * k_stride * g
		var stand_y: float = ANKLE_H - rest_height
		var ay: float = lerpf(stand_y, row[o + 1] * LEG, g)
		# keep the planted foot on the ground: the ankle never sinks below ANKLE_H
		ay = maxf(ay, ANKLE_H - h)
		# a trailing foot stays below the coat hem (the run's heel kick would pierce it)
		if az < 0.0:
			ay = minf(ay, -0.80 * LEG)
		var pitch: float = deg_to_rad(minf(row[o + 2], 70.0)) * g
		# the painting's hip slide, capped: on a long running stride it would push the top
		# of the trailing thigh out through the back of the coat
		var hz: float = clampf((spread_f if az > 0.0 else spread_b) * az, -0.06, 0.05)
		hips[i].position.z = hz
		_hip_z[i] = hz
		var ik := leg_ik(ay, az - hz)
		_set_leg(i, ik.x, ik.y, pitch)
	# trunk: the clip's pitch and counter-twist on top of the figure's own lean
	var lean: float = deg_to_rad(float(cfg.get("lean", 1.0)) + float(extra.get("lean", 0.0)) + 0.6 * breath + row[13] * g)
	# chest stays upright (counter-roll) with a gentle shoulder counter-twist; the head
	# looks straight ahead (cancels every turn below it), so nothing rocks left/right
	var t_yaw: float = deg_to_rad(row[14]) * g * 0.45 - p_yaw
	torso.rotation = Vector3(lean, t_yaw, -p_roll)
	neck.rotation = Vector3(-lean * 0.6 + deg_to_rad(float(cfg.get("head_pitch", 0.0))), -(p_yaw + t_yaw), 0.0)
	# arms: the clip's swing and elbow bend, blended from hanging at rest
	var arms_k: float = float(cfg.get("mocap_arms", 0.85))
	var lag: float = deg_to_rad(float(extra.get("arms", 0.0)))
	for i in 2:
		var o2: int = 6 if i == 0 else 8
		# running: the bent elbow swinging far back pokes out behind the coat; keep it close
		var sw_deg: float = row[o2]
		if sw_deg < 0.0:
			sw_deg *= lerpf(1.0, 0.45, clampf((amount - 1.0) / 0.3, 0.0, 1.0))
		var sw: float = deg_to_rad(sw_deg) * arms_k * g + lag
		var el: float = lerpf(deg_to_rad(float(cfg.get("elbow", 8.0))), deg_to_rad(maxf(row[o2 + 1], 0.0)), g)
		_set_arm(i, sw + lean, el, deg_to_rad(4.0 + 4.0 * clampf(amount - 1.0, 0.0, 0.3) / 0.3))
	_skirt_walk(amount, speed01, extra.get("hem", Vector2.ZERO))


func _skirt_walk(amount: float, speed01: float, swing: Vector2 = Vector2.ZERO) -> void:
	var y_hem: float = float(cfg.get("hem_y", HEM_Y))
	var zl: float = _leg_z_at(0, y_hem)
	var zr: float = _leg_z_at(1, y_hem)
	# concept walker: hem front +0.27 / back -0.30 with the legs at +0.20 / -0.20 there
	var f_rest: float = float(cfg.get("hem_front", 0.19))
	var b_rest: float = float(cfg.get("hem_back", 0.22))
	var side: float = float(cfg.get("hem_side", 0.245))
	var flare: float = float(cfg.get("coat_flare", 0.04)) * clampf(speed01, 0.0, 1.0) * amount
	var front: float = maxf(f_rest, maxf(zl, zr) + float(cfg.get("hem_margin_f", 0.07)))
	var back: float = maxf(b_rest, -minf(zl, zr) + float(cfg.get("hem_margin_b", 0.07))) + flare
	var hem := PackedVector3Array()
	for i in SKIRT_N:
		var a: float = TAU * float(i) / float(SKIRT_N)
		var c: float = cos(a)
		var s: float = sin(a)
		var z: float = (front if c >= 0.0 else back) * c - 0.01 + float(cfg.get("hem_dz", 0.0)) + swing.y
		# the front edge never swings back into the legs
		if c > 0.3:
			z = maxf(z, (maxf(zl, zr) + 0.03) * c)
		# the trailing back flap lifts slightly
		var y: float = y_hem + (0.03 * flare / maxf(float(cfg.get("coat_flare", 0.05)), 0.001) * maxf(-c, 0.0) if flare > 0.0 else 0.0)
		# swinging out lifts the hem a little (a pendulum)
		y += 0.25 * swing.length()
		hem.append(Vector3(side * s + swing.x, y, z))
	_update_skirt(hem)


## Seated at a counter (the shop customer). t drives a tiny idle motion (breathing,
## a slow head nod, the near hand lifting a cup now and then).
func pose_sit(t: float) -> void:
	var seat_h: float = float(cfg.get("seat_h", 0.62))
	var breath: float = sin(TAU * t / 4.2)
	pelvis.position = Vector3(0.0, seat_h + 0.07, 0.0)
	pelvis.rotation = Vector3.ZERO
	var lean: float = deg_to_rad(float(cfg.get("lean", 24.0)) + 0.8 * breath)
	torso.rotation = Vector3(lean, 0.0, 0.0)
	var nod: float = deg_to_rad(float(cfg.get("head_pitch", 8.0)) + 2.0 * sin(TAU * t / 7.3))
	var look: float = deg_to_rad(float(cfg.get("head_yaw", 0.0)) + 4.0 * sin(TAU * t / 11.0))
	neck.rotation = Vector3(-lean * 0.55 + nod, look, 0.0)
	# thighs forward over the seat, shins down to the foot rest
	var knee_up: float = deg_to_rad(float(cfg.get("thigh_fwd", 80.0)))
	for i in 2:
		hips[i].position.z = 0.0
		_hip_z[i] = 0.0
		_set_leg(i, knee_up, deg_to_rad(float(cfg.get("knee_flex", 95.0))), 0.0)
	# arms forward onto the counter; the near (right) hand lifts a cup every ~9 s
	var sip: float = smoothstep(0.0, 0.25, fposmod(t, 9.0) / 9.0) * (1.0 - smoothstep(0.35, 0.6, fposmod(t, 9.0) / 9.0))
	var arm_fwd: float = deg_to_rad(float(cfg.get("arm_fwd", 55.0)))
	var el: float = deg_to_rad(float(cfg.get("elbow", 35.0)))
	_set_arm(0, arm_fwd + lean + 0.35 * sip, el + 0.9 * sip, deg_to_rad(6.0))
	_set_arm(1, arm_fwd + lean + deg_to_rad(5.0), el, deg_to_rad(6.0))
	# coat drapes over the seat: long at the back, over the thighs at the front
	var hem := PackedVector3Array()
	var front: float = float(cfg.get("hem_front", 0.42))
	var back: float = float(cfg.get("hem_back", 0.22))
	var side: float = float(cfg.get("hem_side", 0.26))
	for i in SKIRT_N:
		var a: float = TAU * float(i) / float(SKIRT_N)
		var c: float = cos(a)
		var s: float = sin(a)
		var z: float = (front if c >= 0.0 else back) * c
		var y: float = lerpf(-0.42, -0.10, clampf(c, 0.0, 1.0))
		hem.append(Vector3(side * s, y, z))
	_update_skirt(hem)
