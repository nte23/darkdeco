extends RefCounted
## THE DIVE, treatment "the abyss" (lab module; getaway/DESIGN.md section 5 module shape).
## Load: --gw-mods=car,cast,fx,mood,ui,res://getaway/lab/dive_a.gd
##
## Depth is the subject. For screen time T0..T1 (the fall down the tower's south face) this module
##   1. replaces c.cam with its own six shots: every picture looks down the fall line, the nadir
##      (where every vertical of the tower converges) placed in the frame, so the ribs and lit
##      slits of the face are the speed lines;
##   2. thins the city haze below the eye and lays flat haze VEILS at fixed heights instead, so
##      the drop reads as stage flats seen from above: every band of depth one veil lighter;
##   3. paints three flat bridge bands across the canyon below (silhouettes, one tone), the
##      deepest carrying a warm lit strip: the street at the bottom of the fall, the one warm
##      light near the vanishing point, which grows from shot to shot as the car comes down;
##   4. a soft vignette for the dark proscenium and a gain for the low key (post values).
## Every value is a pure function of the frame context c (c.t, c.car). Outside T0..T1 it puts
## back what it changed (fog globals, post values) and hides its dressing.

const Cam = preload("res://getaway/cam.gd")
const Haze = preload("res://openworld/gen/haze.gd")

const T0 := 32.0
const T1 := 43.3

## [id, t0]: my shots (each lasts until the next, the last until T1). Cuts stay out of the tap
## windows and the 0.4 s before them: T2 35.60-36.75, T3 39.70-40.85, T4 41.40-42.60.
const SHOTS := [
	["LIP", 32.0],       # high in the arch: over the car and the rail, down into the canyon
	["SPLASH", 33.6],    # long lens high above: it tips off the lip and shrinks into the drop
	["TOOTH", 35.15],     # riding above the car: the first pier head comes up; T2
	["DROP", 37.9],      # fixed beside the face: the car falls past us into the abyss
	["TOOTH2", 39.25],    # riding above again: the second pier head; T3
	["STREET", 40.9],    # riding high: dodge 2, the street comes up, the pull-out; T4
]

const HAZE := Color("#3c5764")
const RECESS := Color("#10181d")
const AMBER := Color("#d08e4d")
const HOT := Color("#f6c27a")

## the fog while the dive is on screen (the city's own: density 0.002, below (0.008, 10, 150), max 0.7)
const FOG_DENSITY := 0.0008
const FOG_BELOW := Vector4(0.0014, 30.0, 260.0, 0.0)
const FOG_MAX := 0.5

## the veils: [y, alpha]
const VEILS := [
	[452.0, 0.14],
	[404.0, 0.17],
	[352.0, 0.20],
	[306.0, 0.22],
	[262.0, 0.25],
	[222.0, 0.28],
]
const VEIL_C := Vector3(-30.0, 0.0, 20.0)
const VEIL_HALF := 700.0

## the bridge bands across the main canyon (north-south): [x, y, width]; the last is the street
const BANDS := [
	[-46.0, 338.0, 7.0],
	[-18.0, 282.0, 9.0],
	[-71.0, 230.0, 12.0],
]
const BAND_Z := [-100.0, 90.0]
## the street's shop windows on its east edge: [z0, z1] runs
const SHOPS := [[-22.0, -6.0], [-1.0, 9.0], [13.0, 30.0], [36.0, 42.0]]
## the street's warm strip: on the east edge of the last band
const STRIP_W := 1.3

const VIGNETTE := 0.35
## the thinned haze is lighter than the city's: a gain brings the median back toward the low key
const GAIN := Vector3(0.84, 0.84, 0.84)

var d
var root: Node3D
var veils: Array = []          # [MeshInstance3D, ShaderMaterial, y, alpha]
var strip_mat: ShaderMaterial
var halo_mat: ShaderMaterial
var _mine := false


func setup(p_d) -> void:
	d = p_d
	var parent: Node3D = d.stage.fx_world if d.stage != null else null
	if parent == null:
		return
	root = Node3D.new()
	root.name = "dive_a"
	root.visible = false
	parent.add_child(root)
	for v in VEILS:
		var m := _flat_mat(HAZE, float(v[1]), true, 0)
		var mi := _quad(Vector2(VEIL_HALF * 2.0, VEIL_HALF * 2.0), Vector3(VEIL_C.x, float(v[0]), VEIL_C.z), m)
		veils.append([mi, m, float(v[0]), float(v[1])])
	var zc := (float(BAND_Z[0]) + float(BAND_Z[1])) * 0.5
	var zl := float(BAND_Z[1]) - float(BAND_Z[0])
	for b in BANDS:
		_quad(Vector2(float(b[2]), zl), Vector3(float(b[0]), float(b[1]), zc), _flat_mat(RECESS, 1.0, false, 0))
	var sb: Array = BANDS[BANDS.size() - 1]
	var sx: float = float(sb[0]) + float(sb[2]) * 0.5 - STRIP_W * 0.5
	strip_mat = _flat_mat(HOT, 1.0, true, 20)
	for r in SHOPS:
		var z0: float = r[0]
		var z1: float = r[1]
		_quad(Vector2(STRIP_W, z1 - z0), Vector3(sx, float(sb[1]) + 0.05, (z0 + z1) * 0.5), strip_mat)
	halo_mat = ShaderMaterial.new()
	halo_mat.shader = _halo_shader()
	halo_mat.render_priority = 21
	halo_mat.set_shader_parameter("col", _lin(AMBER))
	_quad(Vector2(9.0, 76.0), Vector3(sx + 1.5, float(sb[1]) + 0.1, 10.0), halo_mat)


func update(c) -> void:
	var on: bool = c.t >= T0 and c.t < T1 and String(c.set_id) == "city" and not c.free_flight
	if not on:
		if _mine:
			_restore()
		return
	_mine = true
	var sh := _shot(c.t)
	var cam := _pose(c, String(sh[0]), c.t - float(sh[1]), float(sh[2]))
	c.cam = cam
	_look_on()
	_dress(c, cam)


# ---------------------------------------------------------------------------------------------
# shots

## [id, t0, duration]
func _shot(t: float) -> Array:
	var i := 0
	for k in SHOTS.size():
		if t >= float(SHOTS[k][1]):
			i = k
	var t0 := float(SHOTS[i][1])
	var t1 := T1 if i == SHOTS.size() - 1 else float(SHOTS[i + 1][1])
	return [SHOTS[i][0], t0, t1 - t0]


func _pose(c, id: String, st: float, dur: float) -> Dictionary:
	var u := clampf(st / maxf(dur, 0.01), 0.0, 1.0)
	var car: Vector3 = (c.car as Transform3D).origin
	match id:
		"LIP":
			# high in the arch above the broken window: over the car and the rail, down the canyon
			# to the street (west to the frame's right: we look south)
			var fr := Vector3(-73.5, 510.0, -73.0).lerp(Vector3(-73.8, 507.0, -71.5), _smooth(u))
			return _aim(fr, Vector3(-4.0, 246.0, 104.0), Vector3(-1, 0, 0), 800.0, Vector2(836.0, 320.0))
		"SPLASH":
			# long lens, 60 m above the terrace off its south-east (south to the right from here on):
			# the car tips off the lip and shrinks into the whole drop; pier heads, bands and the
			# street stacked down the frame toward the nadir
			var eye := Vector3(-80.0, 540.0, -46.0).lerp(Vector3(-80.0, 534.0, -46.0), _smooth(u))
			return _down(eye, Vector3(0.1, -1.0, 0.25), 1400.0, Vector2(760.0, 600.0))
		"TOOTH", "TOOTH2":
			# riding above the car on its dive line (not on its dodge): the car large lower left,
			# the pier head coming up at the nadir, the dodge slides the car to the right
			var zl := -57.0 if id == "TOOTH" else -50.5
			var dz := 6.0 if id == "TOOTH" else 9.0
			var eye := Vector3(car.x + 5.0, car.y + 16.0 + (dz - 6.0), zl + dz)
			return _down(eye, Vector3(0.25, -1.0, 0.35), 700.0, Vector2(1010.0, 200.0))
		"DROP":
			# fixed beside the face above the first pier head: the car falls past us, shrinking
			# into the abyss past the tooth
			var eye := Vector3(-63.0, 452.0, -39.0)
			return _down(eye, Vector3(0.1, -1.0, 0.15), 760.0, Vector2(960.0, 300.0))
		"STREET":
			# riding high above the car between its two dive lines: dodge 2 slides it right, the
			# street comes up below, the pull-out swings it away toward it
			var eye := Vector3(car.x + 6.0, car.y + 24.0, -45.5 + 7.0)
			return _down(eye, Vector3(0.3, -1.0, 0.35), 760.0, Vector2(1000.0, 230.0))
	return c.cam


## a world pose looking from `from` at `at`, `right` the hint for the frame's right edge
static func _aim(from: Vector3, at: Vector3, right: Vector3, f: float, at_px: Vector2) -> Dictionary:
	var back := (from - at).normalized()
	var x := (right - back * right.dot(back)).normalized()
	var y := back.cross(x)
	return Cam.pose("world", from, Basis(x, y, back), f, at_px)


## a world pose at `eye` looking along `dir` (south to the frame's right), its lens shifted so the
## nadir (the vanishing point of every vertical) lands on nadir_px
static func _down(eye: Vector3, dir: Vector3, f: float, nadir_px: Vector2) -> Dictionary:
	var p := _aim(eye, eye + dir.normalized() * 100.0, Vector3(0, 0, 1), f, Vector2(836.0, 470.0))
	var q: Vector3 = Vector3(0, -1000.0, 0) * (p["basis"] as Basis)
	if -q.z > 1e-3:
		p["pp"] = Vector2(nadir_px.x - f * q.x / -q.z, nadir_px.y + f * q.y / -q.z)
	return p


# ---------------------------------------------------------------------------------------------
# the look

func _look_on() -> void:
	RenderingServer.global_shader_parameter_set("fog_density", FOG_DENSITY)
	RenderingServer.global_shader_parameter_set("fog_below", FOG_BELOW)
	RenderingServer.global_shader_parameter_set("fog_max", FOG_MAX)
	if d.look != null and d.look.post_mat != null:
		d.look.post_mat.set_shader_parameter("vignette", VIGNETTE)
		d.look.post_mat.set_shader_parameter("gain", GAIN)


func _dress(c, cam: Dictionary) -> void:
	if root == null:
		return
	root.visible = true
	var eye: Vector3 = cam["origin"]
	var car_y: float = (c.car as Transform3D).origin.y
	var top := minf(eye.y, car_y)
	for v in veils:
		var y: float = v[2]
		var w := smoothstep(y + 4.0, y + 30.0, top)
		(v[0] as MeshInstance3D).visible = w > 0.0
		(v[1] as ShaderMaterial).set_shader_parameter("alpha", float(v[3]) * w)
	# the street: dim and small far up, full as we come down to it
	var k := clampf((520.0 - eye.y) / 220.0, 0.0, 1.0)
	strip_mat.set_shader_parameter("col", _lin(AMBER.lerp(HOT, k)))
	strip_mat.set_shader_parameter("alpha", lerpf(0.55, 1.0, k))
	halo_mat.set_shader_parameter("strength", lerpf(0.25, 0.6, k))


func _restore() -> void:
	_mine = false
	if root != null:
		root.visible = false
	Haze._set_fog(Haze._out_t)
	if d != null and d.look != null and d.look.post_mat != null and d.look.get("post") != null:
		for k in ["vignette", "gain"]:
			if d.look.post.has(k):
				d.look.post_mat.set_shader_parameter(k, d.look.post[k])


func release(_d) -> void:
	if _mine:
		_restore()


func restart(_d) -> void:
	if _mine:
		_restore()


# ---------------------------------------------------------------------------------------------
# helpers

func _quad(size: Vector2, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.position = pos
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func _flat_mat(col: Color, alpha: float, transparent: bool, prio: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _flat_shader(transparent)
	m.render_priority = prio
	m.set_shader_parameter("col", _lin(col))
	m.set_shader_parameter("alpha", alpha)
	return m


static func _lin(col: Color) -> Vector3:
	var l := col.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _smooth(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


# flat: unshaded, no fog of their own (the veils are the haze)
static var _sh_flat_a: Shader
static var _sh_flat_o: Shader
static var _sh_halo: Shader


static func _flat_shader(transparent: bool) -> Shader:
	if transparent and _sh_flat_a != null:
		return _sh_flat_a
	if not transparent and _sh_flat_o != null:
		return _sh_flat_o
	var sh := Shader.new()
	var mode := "unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled" if transparent else "unshaded, cull_disabled, shadows_disabled"
	sh.code = "shader_type spatial;\nrender_mode %s;\nuniform vec3 col;\nuniform float alpha = 1.0;\nvoid fragment() {\n\tALBEDO = col;\n%s}\n" % [mode, "\tALPHA = alpha;\n" if transparent else ""]
	if transparent:
		_sh_flat_a = sh
	else:
		_sh_flat_o = sh
	return sh


## a soft additive halo, tight across (u), long along (v)
static func _halo_shader() -> Shader:
	if _sh_halo == null:
		_sh_halo = Shader.new()
		_sh_halo.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col;
uniform float strength = 0.5;
void fragment() {
	float a = 1.0 - smoothstep(0.0, 0.5, abs(UV.x - 0.5));
	float b = 1.0 - smoothstep(0.38, 0.5, abs(UV.y - 0.5));
	ALBEDO = col * a * a * b * strength;
}
"""
	return _sh_halo
