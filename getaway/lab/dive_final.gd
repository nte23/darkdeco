extends RefCounted
## THE DIVE, final cut (lab module; owner: dive_final; getaway/DESIGN.md section 5 module shape).
## Load: --gw-mods=car,cast,fx,mood,ui,res://getaway/lab/dive_final.gd
##
## Built from three treatments (getaway/lab/dive_a.gd "the abyss", dive_b.gd "the wall",
## dive_c.gd "the driver"): board 3's rhythm (shoulder / nose / profile, the car big where the
## player must act) is the spine; board 2's BRINK, DROP and LEDGE are the painted panels;
## board 1's haze veils give the down-the-fall shots their stepped depth. Notes for the camera
## owner: getaway/lab/dive_final.md.
##
## For screen time T0..T1 on the city set it replaces c.cam, sets the grade (post filter) and the
## haze (fog globals) per shot and shows its dressing; outside it hides the dressing and puts the
## post values and the fog back. Every value is a pure function of c (t, car): no state.

const Cam = preload("res://getaway/cam.gd")
const Paint = preload("res://getaway/lab/dive_final_paint.gd")
const Haze = preload("res://openworld/gen/haze.gd")

const T0 := 32.0
const T1 := 43.3

## [id, t0]; a shot lasts to the next one (the last to T1). Taps: T2 35.60-36.75, T3 39.70-40.85,
## T4 41.40-42.60; no cut inside them or in the 0.40 s before; every shot >= 0.9 s.
const SHOTS := [
	["BRINK", 32.0],     # board 2: side-on from the west, the broken arch window, it tips (screen right)
	["DROP", 33.3],      # board 2: held over the terrace edge, it falls away down the face
	["NOSE1", 34.25],    # board 3 C2: from ahead of the nose back up at him, the lamps, the red sky
	["FALL1", 35.2],     # board 3 C3, re-rigged: over his shoulder down the fall; tooth 1; T2; dodge 1 slides right
	["LEDGE", 37.85],    # board 2: the stepped heads in profile, the clock tower, it slides past y 400
	["FALL2", 39.3],     # board 3 C5 widened: down the fall again, tooth 2 above the prompt; T3
	["NOSE2", 40.92],    # board 3 C6: from the nose, dodge 2, T4, the pull-out begins
]

const T_DODGE2 := 40.90
## the dive lines (world z of the car before each dodge; notes/path.md A.3: d 57, d 50.5)
const Z_LINE1 := -57.0
const Z_LINE2 := -50.5

const HEAD := Vector3(-0.44, 0.62, 0.85)     ## driver's head, car pivot frame
## the head lamps, car pivot frame (getaway/notes/car.md): left, right
const LAMPS := [Vector3(-0.60, -0.13, -3.40), Vector3(0.60, -0.13, -3.40)]
const HALO_SHOTS := ["LEDGE"]

## the grade per shot (post filter): contrast, vignette, gain
const LOOK := {
	"BRINK": {"contrast": 1.06, "vignette": 0.32, "gain": 1.0},
	"DROP": {"contrast": 1.10, "vignette": 0.40, "gain": 0.96},
	"NOSE1": {"contrast": 1.12, "vignette": 0.42, "gain": 0.95},
	"FALL1": {"contrast": 1.12, "vignette": 0.42, "gain": 0.84},
	"LEDGE": {"contrast": 1.06, "vignette": 0.35, "gain": 1.0},
	"FALL2": {"contrast": 1.12, "vignette": 0.42, "gain": 0.84},
	"NOSE2": {"contrast": 1.12, "vignette": 0.42, "gain": 0.95},
}
const POST_KEYS := ["contrast", "vignette", "gain"]

## the haze in the shots that look down the fall (board 1): the city's own fog thinned, flat veils
## at fixed heights step the depth instead
const DOWN_SHOTS := ["DROP", "FALL1", "FALL2"]
const FOG_DENSITY := 0.0010
const FOG_BELOW := Vector4(0.0020, 30.0, 260.0, 0.0)
const FOG_MAX := 0.55
const VEILS := [[452.0, 0.18], [404.0, 0.22], [352.0, 0.26], [306.0, 0.30], [262.0, 0.34], [222.0, 0.40]]
const VEIL_C := Vector3(-30.0, 0.0, 20.0)
const VEIL_SIZE := 1400.0

const HAZE := Color("#3c5764")
const INK := Color("#0d141a")
const AMBER := Color("#d08e4d")

## the pier heads' lip lamps (the teeth): the centre pier x -85..-65, head 1 at y 400 on the
## ring-1 face d 55.7, head 2 at y 304 on the ring-2 face d 45.9
const HEAD_R := 4.5        ## the heads' rounded crest above the step (dive_b: 4.4)
const LIPS := [
	[Vector3(-85.0, 400.0, -55.55), Vector3(-65.0, 400.0, -55.55)],
	[Vector3(-85.0, 304.0, -45.75), Vector3(-65.0, 304.0, -45.75)],
]

var d
var _on := false
var root: Node3D
var veils: Array = []        ## [MeshInstance3D, y, alpha]
var lips: Array = []
var bands: Array = []
var halos: Array = []        ## the lamps' halos, LEDGE only (the car seen from its belly side)
var layer: CanvasLayer
var frame_ctl: Control
var _frame_shot := ""


func setup(p_d) -> void:
	d = p_d
	var parent: Node3D = d.stage.fx_world if d.stage != null and d.stage.get("fx_world") != null else null
	if parent != null:
		root = Node3D.new()
		root.name = "DiveFinal"
		root.visible = false
		parent.add_child(root)
		var i := 0
		for v in VEILS:
			var mi := Paint.veil(root, "Veil%d" % i, VEIL_C.x, float(v[0]), VEIL_C.z, VEIL_SIZE, HAZE)
			veils.append([mi, float(v[0]), float(v[1])])
			i += 1
		for k in LIPS.size():
			lips.append(Paint.strip(root, "Lip%d" % k, LIPS[k][0], LIPS[k][1], 0.35, AMBER))
			var top := Vector3(0.0, HEAD_R, 0.0)
			bands.append(Paint.band(root, "Band%d" % k, LIPS[k][0] + top, LIPS[k][1] + top, 0.45, AMBER))
		for k in LAMPS.size():
			halos.append(Paint.halo(root, "Halo%d" % k, 1.5))
	layer = CanvasLayer.new()
	layer.name = "DiveFinalFrame"
	layer.layer = 89          # under the post filter (100) and mood's frame (90): graded with the picture
	d.add_child(layer)
	frame_ctl = Control.new()
	frame_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_ctl.visible = false
	frame_ctl.draw.connect(_draw_frame)
	layer.add_child(frame_ctl)


func restart(_d) -> void:
	if _on:
		_off()


func release(_d) -> void:
	_off()


## [id, t0, t1] of the shot at t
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
	var id := String(sh[0])
	var u := clampf((t - float(sh[1])) / maxf(float(sh[2]) - float(sh[1]), 1e-3), 0.0, 1.0)
	var p := _pose(id, c, t, u)
	if not p.is_empty():
		c.cam = p
	_grade(id)
	_haze(id, c)
	if frame_ctl != null:
		frame_ctl.visible = true
		if _frame_shot != id:
			_frame_shot = id
			frame_ctl.queue_redraw()


# ---------------------------------------------------------------------------------------------
# the cameras

func _pose(id: String, c, t: float, u: float) -> Dictionary:
	var xf: Transform3D = c.car
	var car: Vector3 = xf.origin
	match id:
		"BRINK":
			# board 2: from the west at the terrace's height; it runs out over the rail and tips
			return Cam.mix(Cam.look(Vector3(-99.0, 487.0, -47.0), Vector3(-75.0, 484.0, -60.0), 1300.0, Vector2(760.0, 470.0)),
				Cam.look(Vector3(-99.0, 487.5, -46.0), Vector3(-75.0, 483.0, -58.0), 1400.0, Vector2(800.0, 470.0)), _sm(u))
		"DROP":
			# board 2: held over the terrace edge looking down the face; it falls away from us
			return Cam.look(Vector3(-84.0, 489.0, -47.0), car, 950.0, Vector2(900.0, 470.0), 50.0)
		"NOSE1":
			# board 3 C2: ahead of the nose, back up at him; the tower and the red sky behind
			var e := Vector3(1.0, 2.1, -9.5).lerp(Vector3(0.9, 2.0, -8.2), _sm(u))
			return _carlook(xf, e, HEAD + Vector3(0.0, 0.15, 0.0), 1250.0, Vector2(836.0, 400.0))
		"FALL1":
			return _fall(car, Z_LINE1, 0.0, u, Vector2(560.0, 430.0))
		"LEDGE":
			# board 2: a pan from a fixed place low beside the stepped heads; tighter, so the car
			# reads as a car (lamps and length) as it slides past the tooth y 400
			var at := car.lerp(Vector3(-78.0, 404.0, -52.0), 0.40)
			return Cam.look(Vector3(-114.0, 372.0, -30.0), at, 1500.0, Vector2(800.0, 400.0), -14.0)
		"FALL2":
			return _fall(car, Z_LINE2, 0.15, u, Vector2(640.0, 420.0))
		"NOSE2":
			# board 3 C6: ahead of the nose; the camera lags the dodge's slide a little (and catches
			# up by 42.4), so dodge 2 reads as the car jinking across the frame away from the wall
			var e2 := Vector3(1.4, 2.3, -8.8).lerp(Vector3(1.0, 2.0, -7.6), _sm(u))
			var p := _carlook(xf, e2, HEAD + Vector3(0.0, 0.15, 0.0), 1150.0, Vector2(600.0, 250.0))
			var lag := 0.35 * (car.z - Z_LINE2) * (1.0 - smoothstep(41.5, 42.4, t))
			p["origin"] = (p["origin"] as Vector3) - Vector3(0.0, 0.0, lag)
			return p
	return {}


## over his shoulder straight down the fall, in WORLD space: the eye rides the car's height on the
## roof (east) side, but follows only `follow` of the dodge's slide south (FALL1 0: none), so the tooth stays put and
## the car jinks to screen right (south) past it. Frame up = east, right = south, the wall left.
static func _fall(car: Vector3, z_line: float, follow: float, u: float, ref_px: Vector2) -> Dictionary:
	var ze := lerpf(z_line, car.z, follow)
	var eye := Vector3(car.x + 2.2, car.y + lerpf(9.0, 7.8, _sm(u)), ze + 0.3)
	var fwd := Vector3(0.0, -1.0, 0.10).normalized()
	var ref := Vector3(car.x, car.y, ze)
	return _pin(eye, fwd, Vector3(1.0, 0.0, 0.0), 760.0, ref, ref_px)


## a world pose at eye looking along fwd, up hint `up`, its lens shifted so `ref` lands on ref_px
static func _pin(eye: Vector3, fwd: Vector3, up: Vector3, f: float, ref: Vector3, ref_px: Vector2) -> Dictionary:
	var back := -fwd.normalized()
	var x := up.cross(back).normalized()
	var y := back.cross(x)
	var bs := Basis(x, y, back)
	var q := (ref - eye) * bs
	var pp := ref_px
	if -q.z > 1e-3:
		pp = Vector2(ref_px.x - f * q.x / -q.z, ref_px.y + f * q.y / -q.z)
	return Cam.pose("world", eye, bs, f, pp)


## a world pose from an eye and a target given in the car's pivot frame (frame up = the roof)
static func _carlook(car: Transform3D, eye: Vector3, at: Vector3, f: float, at_px: Vector2) -> Dictionary:
	var b := car.basis.orthonormalized()
	var from := car * eye
	var to := car * at
	var back := (from - to).normalized()
	var x := (b * Vector3.UP).cross(back).normalized()
	var y := back.cross(x)
	var bs := Basis(x, y, back)
	var q := (to - from) * bs
	var pp := at_px
	if -q.z > 1e-3:
		pp = Vector2(at_px.x - f * q.x / -q.z, at_px.y + f * q.y / -q.z)
	return Cam.pose("world", from, bs, f, pp)


# ---------------------------------------------------------------------------------------------
# the look

func _grade(id: String) -> void:
	var mat: ShaderMaterial = d.look.post_mat if d != null and d.look != null else null
	if mat == null:
		return
	var lk: Dictionary = LOOK[id]
	mat.set_shader_parameter("contrast", float(lk["contrast"]))
	mat.set_shader_parameter("vignette", float(lk["vignette"]))
	var g := float(lk["gain"])
	mat.set_shader_parameter("gain", Vector3(g, g, g))


func _haze(id: String, c) -> void:
	var down := id in DOWN_SHOTS
	if down:
		RenderingServer.global_shader_parameter_set("fog_density", FOG_DENSITY)
		RenderingServer.global_shader_parameter_set("fog_below", FOG_BELOW)
		RenderingServer.global_shader_parameter_set("fog_max", FOG_MAX)
	else:
		Haze._set_fog(Haze._out_t)
	if root == null:
		return
	root.visible = true
	var eye: Vector3 = (c.cam as Dictionary)["origin"]
	var car_y: float = (c.car as Transform3D).origin.y
	var top := minf(eye.y, car_y)
	for v in veils:
		var mi: MeshInstance3D = v[0]
		var y: float = v[1]
		var w := smoothstep(y + 4.0, y + 30.0, top) if down else 0.0
		mi.visible = w > 0.0
		(mi.material_override as ShaderMaterial).set_shader_parameter("alpha", float(v[2]) * w)
	# the lip lamps: on while the car is above the head and within 95 m of it, gone once it passed
	for k in lips.size():
		var hy: float = (LIPS[k][0] as Vector3).y
		var a := smoothstep(hy + 95.0, hy + 55.0, car_y) * (1.0 - smoothstep(hy + 1.0, hy - 6.0, car_y))
		var lm: MeshInstance3D = lips[k]
		lm.visible = a > 0.01 and not down
		(lm.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.9 * a)
		var bm: MeshInstance3D = bands[k]
		bm.visible = a > 0.01 and down
		(bm.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.6 * a)
	# the lamps' halos where the car is seen from its belly side and the lenses are hidden
	var xf: Transform3D = c.car
	var kk: Dictionary = c.car_k if c.car_k is Dictionary else {}
	var lamps := float(kk.get("lamps", 1.0))
	for k in halos.size():
		var hm: MeshInstance3D = halos[k]
		var lk := float(kk.get("lamp_l" if k == 0 else "lamp_r", lamps))
		hm.visible = id in HALO_SHOTS and lk > 0.01
		hm.transform = Transform3D(Basis.IDENTITY, xf * (LAMPS[k] as Vector3))
		(hm.material_override as ShaderMaterial).set_shader_parameter("strength", 0.9 * lk)


## the near-black proscenium of each shot, frame px (the prompt band, u 466-1206 v 740-800, is
## never covered)
static func _frame_polys(id: String) -> Array:
	match id:
		"DROP":
			return [PackedVector2Array([Vector2(0, 941), Vector2(0, 640), Vector2(300, 941)])]
		"FALL1", "FALL2":
			# the wall's edge left; a near canyon tower's corner right, leaning into the fall
			return [PackedVector2Array([Vector2(0, 0), Vector2(150, 0), Vector2(90, 941), Vector2(0, 941)]),
				PackedVector2Array([Vector2(1672, 0), Vector2(1530, 0), Vector2(1600, 941), Vector2(1672, 941)])]
		"LEDGE":
			return [PackedVector2Array([Vector2(0, 0), Vector2(140, 0), Vector2(70, 941), Vector2(0, 941)])]
		"NOSE1", "NOSE2":
			return [PackedVector2Array([Vector2(1672, 0), Vector2(1550, 0), Vector2(1600, 941), Vector2(1672, 941)])]
	return []


func _draw_frame() -> void:
	var sz := frame_ctl.get_viewport_rect().size
	var k := Vector2(sz.x / Cam.W, sz.y / Cam.H)
	for poly: PackedVector2Array in _frame_polys(_frame_shot):
		var q := PackedVector2Array()
		for v in poly:
			q.append(v * k)
		frame_ctl.draw_colored_polygon(q, INK)


## outside the stretch: hide everything, put the set's own post values and the fog back
func _off() -> void:
	_on = false
	_frame_shot = ""
	if root != null:
		root.visible = false
	if frame_ctl != null:
		frame_ctl.visible = false
	Haze._set_fog(Haze._out_t)
	if d != null and d.look != null and d.look.post_mat != null and d.look.get("post") != null:
		var base: Dictionary = d.look.post
		d.look.post_mat.set_shader_parameter("contrast", base.get("contrast", 1.0))
		d.look.post_mat.set_shader_parameter("vignette", base.get("vignette", 0.0))
		d.look.post_mat.set_shader_parameter("gain", base.get("gain", Vector3.ONE))


static func _sm(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)
