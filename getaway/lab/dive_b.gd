extends RefCounted
## DIVE treatment "the wall" (lab module; owner: dive_b). Speed is the subject: side-on and
## three-quarter panels from the WEST side of the fall line, so the tower's face is the dark wall
## on the LEFT streaming up past a car that hangs in the frame, the far city as flat layers on the
## right under the red sky, and both dodges (D) go to screen RIGHT (south = right when looking
## east). The pier heads at y 400 and y 304 are seen in PROFILE, as teeth the car slides past.
## Runs after shots.gd and mood.gd; for t in [T0, T1) it replaces c.cam, sets its grade and shows
## its dressing (a warm lamp pool on the stone, a near-black proscenium; speed lines were tried
## and read as rain in a still, so they are left to the fx owner's streaks); outside it shows nothing and puts the grade back. Every value is a pure function
## of c (t, s, car, q): no state builds up from frame to frame.

const Cam = preload("res://getaway/cam.gd")
const Paint = preload("res://getaway/lab/dive_b_paint.gd")

const T0 := 32.0
const T1 := 43.3

## [name, t0]: a shot lasts to the next one (the last to T1). No cut in a tap window or in the
## 0.40 s before it (taps 35.60-36.75, 39.70-40.85, 41.40-42.60); every shot >= 0.9 s.
const SHOTS := [
	["BRINK", 32.0],
	["DROP", 33.3],
	["WALL", 34.4],
	["LEDGE", 37.0],
	["TILT", 38.9],
	["TEETH", 40.95],
]

## the face of the tower in front of the fall line (d = -z): the core above the first ring's
## head, ring 1 to the second ring's head, ring 2 below (getaway/fx/streaks_geo.gd numbers)
const D_CORE := 62.0
const D_RING1 := 55.7
const D_RING2 := 45.9
const HEAD1 := 400.0
const HEAD2 := 304.0
const HEAD_R := 4.4

## per shot: the grade (vignette, gain); the proscenium polygons are in _frame_polys
const LOOK := {
	"BRINK": {"vig": 0.30, "gain": 1.0},
	"DROP": {"vig": 0.40, "gain": 0.97},
	"WALL": {"vig": 0.40, "gain": 0.97},
	"LEDGE": {"vig": 0.35, "gain": 1.0},
	"TILT": {"vig": 0.40, "gain": 0.95},
	"TEETH": {"vig": 0.35, "gain": 1.0},
}
const INK := Color("#0d141a")
const LAMP := Color("#d08e4d")

var d
var _on := false
var root: Node3D
var pool_a: MeshInstance3D      ## the lamps' light on the face behind the car
var pool_b: MeshInstance3D      ## ... and on the pier head's front as it comes up
var layer: CanvasLayer
var frame_ctl: Control
var _frame_shot := ""


func setup(p_d) -> void:
	d = p_d
	var parent: Node3D = d.stage.fx_world if d.stage != null and d.stage.get("fx_world") != null else null
	if parent == null:
		return
	root = Node3D.new()
	root.name = "DiveB"
	parent.add_child(root)
	pool_a = Paint.pool(root, "PoolA")
	pool_b = Paint.pool(root, "PoolB")
	layer = CanvasLayer.new()
	layer.name = "DiveBFrame"
	layer.layer = 89          # under the post filter (layer 100): graded with the picture
	d.add_child(layer)
	frame_ctl = Control.new()
	frame_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_ctl.visible = false
	frame_ctl.draw.connect(_draw_frame)
	layer.add_child(frame_ctl)


static func shot_at(t: float) -> Array:
	var i := 0
	for k in SHOTS.size():
		if t >= float(SHOTS[k][1]):
			i = k
	var t1: float = float(SHOTS[i + 1][1]) if i + 1 < SHOTS.size() else T1
	return [String(SHOTS[i][0]), float(SHOTS[i][1]), t1]


func update(c) -> void:
	var t: float = c.t
	if c.free_flight or t < T0 or t >= T1 or String(c.set_id) != "city":
		if _on:
			_off()
		return
	_on = true
	var sh := shot_at(t)
	var name := String(sh[0])
	var st: float = t - float(sh[1])
	var su: float = st / maxf(float(sh[2]) - float(sh[1]), 1e-3)
	c.cam = _pose(name, c, st, su)
	var lk: Dictionary = LOOK[name]
	_grade(lk)
	_pools(c, name)
	if root != null:
		root.visible = true
	if frame_ctl != null:
		frame_ctl.visible = true
		if _frame_shot != name:
			_frame_shot = name
			frame_ctl.queue_redraw()


# ---------------------------------------------------------------------------------------------
# cameras (world poses; Cam.look: yaw toward the target, the given pitch DOWN, pp solved so the
# target lands on at_px, then the roll)

func _pose(name: String, c, st: float, u: float) -> Dictionary:
	var car: Vector3 = (c.car as Transform3D).origin
	match name:
		"BRINK":   # from the west at the terrace's height: it runs out over the rail and tips (screen right)
			return Cam.mix(Cam.look(Vector3(-99.0, 487.0, -47.0), Vector3(-75.0, 484.0, -60.0), 1300.0, Vector2(760.0, 470.0)),
				Cam.look(Vector3(-99.0, 487.5, -46.0), Vector3(-75.0, 483.0, -58.0), 1400.0, Vector2(800.0, 470.0)), _smooth(u))
		"DROP":    # held over the edge: it falls away down the face, the wall left
			return Cam.look(Vector3(-84.0, 489.0, -47.0), car, 950.0, Vector2(900.0, 470.0), 50.0)
		"WALL":    # falling with it, side-on from the west: the face streams up on the left, the car hangs
			var o := Vector3(-100.0, car.y + 1.5, -49.0)
			return Cam.look(o, car + Vector3(0.0, -1.5, 0.0), 1300.0, Vector2(1000.0, 360.0), 0.0)
		"LEDGE":   # the stepped pier heads in profile; it comes down and slides right past the tooth y 400
			# the lens follows the car down onto the tooth (a pan from a fixed place)
			var at := car.lerp(Vector3(-78.0, 404.0, -52.0), 0.45)
			return Cam.look(Vector3(-128.0, 393.0, -38.0), at, 1250.0, Vector2(780.0, 430.0), -8.0)
		"TILT":    # falling with it from above and south, the horizon tilted: the face a diagonal
			var o2 := Vector3(car.x - 12.0, car.y + 22.0, -30.0)
			return Cam.look(o2, car + Vector3(0.0, -2.0, 0.0), 1600.0, Vector2(720.0, 360.0), 50.0, "world", 20.0)
		"TEETH":   # from below and west: the tooth y 304 in profile, it slides right past and pulls out
			# a pan from a fixed place, held between the car and the tooth y 304 (the car stays
			# in the upper middle above the prompt line while T4 is open)
			var at2 := car.lerp(Vector3(-75.0, 306.0, -46.0), 0.35)
			return Cam.look(Vector3(-100.5, 289.5, -13.5), at2, 1150.0, Vector2(800.0, 360.0), -12.0)
	return c.cam


# ---------------------------------------------------------------------------------------------
# dressing

## the face's depth (d) at height y on the fall line
static func _face_d(y: float) -> float:
	if y > HEAD1 + HEAD_R:
		return D_CORE
	if y > HEAD2 + HEAD_R:
		return D_RING1
	return D_RING2


## the lamps' light on the stone: an oval on the face from the nose down, cut where a pier head
## steps the face out; the rest lands on the head's front (the tooth lights up as it comes)
func _pools(c, name: String) -> void:
	if pool_a == null:
		return
	var xf: Transform3D = c.car
	var nose_dir := -xf.basis.z
	if nose_dir.y > -0.6 or not name in ["DROP", "WALL"]:
		pool_a.visible = false
		pool_b.visible = false
		return
	var lamps: float = float((c.car_k as Dictionary).get("lamps", 1.0)) if c.car_k is Dictionary else 1.0
	var nose: Vector3 = xf.origin + nose_dir * 3.0
	var dface := _face_d(nose.y)
	var gap: float = dface - (-nose.z)
	var k: float = clampf(1.0 - (gap - 4.0) / 14.0, 0.0, 1.0) * lamps
	var length := 18.0
	var y_cut := -INF
	for h in [HEAD1 + HEAD_R, HEAD2 + HEAD_R]:
		if nose.y > h and nose.y - length < h:
			y_cut = h
	var la: float = nose.y - y_cut if y_cut > -INF else length
	# painted, not lit: the pool sits on the stone where the camera sees the stone behind the
	# beams (the ray through a point 6 m under the nose), so on screen it hangs round the beams
	var cam_o: Vector3 = (c.cam as Dictionary)["origin"]
	var p_beam := nose + Vector3(0.0, -6.0, 0.0)
	var zf := -(dface - 0.2)
	var den: float = p_beam.z - cam_o.z
	var px: float = xf.origin.x
	var sc := 1.0
	var py: float = nose.y + 2.0
	if absf(den) > 0.5:
		var u: float = (zf - cam_o.z) / den
		if u > 1.0 and u < 4.0:
			px = cam_o.x + (p_beam.x - cam_o.x) * u
			py = cam_o.y + (nose.y + 1.0 - cam_o.y) * u
			sc = u
	_place_pool(pool_a, Vector3(px, py, zf), 4.5 * sc, minf(la + 2.0, 14.0) * sc, 0.32 * k)
	if y_cut > -INF:
		var d2 := _face_d(y_cut - 1.0)
		var g2: float = d2 - (-nose.z)
		var k2: float = clampf(1.0 - (g2 - 2.0) / 14.0, 0.0, 1.0) * clampf((length - (nose.y - y_cut)) / length * 1.6, 0.0, 1.0) * lamps
		_place_pool(pool_b, Vector3(xf.origin.x, y_cut - HEAD_R * 0.5, -(d2 - 0.2)), 9.0, 10.0, 0.5 * k2)
	else:
		pool_b.visible = false


func _place_pool(mi: MeshInstance3D, top: Vector3, w: float, h: float, strength: float) -> void:
	mi.visible = strength > 0.01
	if not mi.visible:
		return
	mi.transform = Transform3D(Basis().scaled(Vector3(w, h, 1.0)), top)
	(mi.material_override as ShaderMaterial).set_shader_parameter("strength", strength)


## the near-black proscenium of each panel, frame px (the bottom centre stays clear: prompts)
static func _frame_polys(name: String) -> Array:
	match name:
		"WALL":    # the near pier's corner, a dark mass down the left edge, and the sky's top edge
			return [PackedVector2Array([Vector2(0, 0), Vector2(190, 0), Vector2(120, 941), Vector2(0, 941)])]
		"LEDGE":
			return [PackedVector2Array([Vector2(0, 0), Vector2(140, 0), Vector2(70, 941), Vector2(0, 941)])]
		"TILT":
			return [PackedVector2Array([Vector2(0, 0), Vector2(420, 0), Vector2(0, 300)]),
				PackedVector2Array([Vector2(1672, 941), Vector2(1430, 941), Vector2(1672, 700)])]
		"TEETH":
			return [PackedVector2Array([Vector2(0, 0), Vector2(250, 0), Vector2(170, 941), Vector2(0, 941)]),
				PackedVector2Array([Vector2(0, 941), Vector2(0, 600), Vector2(380, 941)])]
	return []


func _draw_frame() -> void:
	var sz := frame_ctl.get_viewport_rect().size
	var k := Vector2(sz.x / Cam.W, sz.y / Cam.H)
	for poly: PackedVector2Array in _frame_polys(_frame_shot):
		var q := PackedVector2Array()
		for v in poly:
			q.append(v * k)
		frame_ctl.draw_colored_polygon(q, INK)


func _grade(lk: Dictionary) -> void:
	var mat: ShaderMaterial = d.look.post_mat if d.look != null else null
	if mat == null:
		return
	mat.set_shader_parameter("vignette", float(lk["vig"]))
	var g := float(lk["gain"])
	mat.set_shader_parameter("gain", Vector3(g, g, g))


## outside the stretch: hide everything and put the set's own post values back
func _off() -> void:
	_on = false
	if root != null:
		root.visible = false
	if frame_ctl != null:
		frame_ctl.visible = false
	if d != null and d.look != null and d.look.post_mat != null:
		var base: Dictionary = d.look.post if d.look.get("post") != null else {}
		d.look.post_mat.set_shader_parameter("vignette", base.get("vignette", 0.0))
		d.look.post_mat.set_shader_parameter("gain", base.get("gain", Vector3.ONE))


func release(_d) -> void:
	_off()


func restart(_d) -> void:
	if _on:
		_off()


static func _smooth(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)
