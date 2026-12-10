extends RefCounted
## THE DIVE, treatment "the driver" (lab module; getaway/DESIGN.md section 5 module shape).
## The man is the subject: the faceless detective at the wheel, the world turned on its side
## round him. Replaces c.cam for screen time T0..T1 only; outside it does nothing (and puts back
## the post values it touched). Every camera is a pure function of c.t and c.car.
##
## Car pivot frame (path.gd): -Z nose (down in the dive), +Y roof (east), +X the car's right
## (south, away from the wall), -X its left (north, the wall). Hard points in that frame
## (getaway/notes/car.md, model -> pivot): driver's head about (-0.44, 0.62, 0.85), grips
## (-0.44, 0.29, 0.44), nose z -3.35, tail z +3.16.

const Cam = preload("res://getaway/cam.gd")

const T0 := 32.0
const T1 := 43.3

## [id, t0]: my shots (each lasts until the next one, the last until T1)
const SHOTS := [
	["C1", 32.0],    # over his shoulder: the tip over the rail, the city swings up into the frame
	["C2", 33.9],    # from below, back up at him: the tower face and the broken window above
	["C3", 35.15],   # over his shoulder down the fall: tooth 1 comes up; T2, dodge 1
	["C4", 37.85],   # the profile from the canyon side: the wall races behind him, the pier head passes
	["C5", 39.3],    # close over his right shoulder: hands, the nose, tooth 2; T3
	["C6", 40.92],   # from below again: dodge 2 into the lamps, the pull-out begins; T4
]

## path events in screen time (timeline comments / notes/path.md A.3)
const T_DODGE1 := 36.77
const T_DODGE2 := 40.90
const T_PULL := 42.66

const HEAD := Vector3(-0.44, 0.62, 0.85)
const GRIPS := Vector3(-0.44, 0.29, 0.44)

## the grade of the stretch (post filter): a little more contrast, a vignette for the frame edge
const GRADE := {"contrast": 1.12, "vignette": 0.42, "gain": Vector3(0.95, 0.95, 0.95)}
const KEYS := ["contrast", "vignette", "gain"]

var d
var _graded := false


func setup(p_d) -> void:
	d = p_d


func restart(_d) -> void:
	pass


func release(_d) -> void:
	_ungrade()


func update(c) -> void:
	var t: float = c.t
	if c.free_flight or String(c.set_id) != "city" or t < T0 or t >= T1:
		_ungrade()
		return
	var i := _shot_index(t)
	var t0: float = SHOTS[i][1]
	var t1: float = SHOTS[i + 1][1] if i + 1 < SHOTS.size() else T1
	var u := clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	var p := _pose(String(SHOTS[i][0]), c, t, u)
	if not p.is_empty():
		c.cam = p
	_grade(t)


static func _shot_index(t: float) -> int:
	var i := 0
	for k in SHOTS.size():
		if t >= float(SHOTS[k][1]):
			i = k
	return i


## the shot id at t ("" outside the stretch), for the board labels
static func shot_at(t: float) -> String:
	if t < T0 or t >= T1:
		return ""
	return String(SHOTS[_shot_index(t)][0])


# ---------------------------------------------------------------------------------------------
# the cameras

func _pose(id: String, c, t: float, u: float) -> Dictionary:
	var car: Transform3D = c.car
	var b := car.basis.orthonormalized()
	match id:
		"C1":
			# behind and above his head, looking past the nose: as the nose tips the city swings
			# up into the frame (the car's own pitch does the move)
			var e := Vector3(0.35, 1.55, 3.6).lerp(Vector3(0.25, 1.75, 3.3), _sm(u))
			var a := Vector3(-0.2, -1.2, -16.0)
			return _carlook(car, e, a, Vector3.UP, 760.0, Vector2(836.0, 330.0), 0.0)
		"C2":
			# from ahead of the nose, back up at him: he comes at us, the tower's face and the
			# broken window shrink above him (a long lens compresses the fall behind)
			var e := Vector3(1.0, 2.1, -9.5).lerp(Vector3(0.9, 2.0, -8.2), _sm(u))
			return _carlook(car, e, HEAD + Vector3(0.0, 0.15, 0.0), Vector3.UP, 1250.0, Vector2(836.0, 430.0), 0.0)
		"C3":
			# over his shoulder down the fall: the hat and the nose, the tooth comes up, D
			var e := Vector3(0.15, 2.35, 4.4).lerp(Vector3(0.05, 2.2, 4.0), _sm(u))
			var a := Vector3(-0.3, -0.6, -30.0)
			var roll := 9.0 * _pulse(t, T_DODGE1 - 0.05, 0.35, 0.9)
			return _carlook(car, e, a, Vector3.UP, 820.0, Vector2(836.0, 250.0), roll)
		"C4":
			# the profile from the canyon side: the fall runs left to right, the wall behind him
			var e := Vector3(4.4, 1.4, 2.6).lerp(Vector3(4.0, 1.3, 2.2), _sm(u))
			var a := Vector3(-1.2, 0.3, -6.0)
			return _carlook(car, e, a, Vector3.UP, 640.0, Vector2(720.0, 400.0), 0.0)
		"C5":
			# close over his right shoulder: the hands on the grips, the nose, tooth 2 below
			var e := Vector3(0.3, 1.35, 1.9).lerp(Vector3(0.2, 1.3, 1.7), _sm(u))
			var a := Vector3(-0.2, -0.9, -20.0)
			var roll := 9.0 * _pulse(t, T_DODGE2 - 0.05, 0.3, 0.9)
			return _carlook(car, e, a, Vector3.UP, 640.0, Vector2(836.0, 300.0), roll)
		"C6":
			# from ahead of the nose again: dodge 2 into the lamps; as the nose comes up in the
			# pull-out the world swings round him (the car's own pitch does the move); E
			var e := Vector3(1.4, 2.3, -8.8).lerp(Vector3(1.0, 2.0, -7.6), _sm(u))
			var roll := -9.0 * _pulse(t, T_DODGE2 - 0.05, 0.3, 0.9)
			return _carlook(car, e, HEAD + Vector3(0.0, 0.15, 0.0), Vector3.UP, 1150.0, Vector2(836.0, 290.0), roll)
	return {}


## a world pose from an eye and a target given in the car's pivot frame; `up` is the hint in the
## car's frame (the world turns with the car); at lands on at_px; roll in degrees (clockwise)
static func _carlook(car: Transform3D, eye: Vector3, at: Vector3, up: Vector3, f: float, at_px: Vector2, roll: float) -> Dictionary:
	var b := car.basis.orthonormalized()
	return _look_up(car * eye, car * at, b * up, f, at_px, roll)


## a world pose looking from `from` at `at` with `right` as the frame's right hint
static func _aim(from: Vector3, at: Vector3, right: Vector3, f: float, at_px: Vector2, roll: float) -> Dictionary:
	var back := (from - at).normalized()
	var x := (right - back * right.dot(back)).normalized()
	var y := back.cross(x)
	var bs := Basis(x, y, back)
	if roll != 0.0:
		bs = bs * Basis(Vector3(0, 0, 1), deg_to_rad(-roll))
	return Cam.pose("world", from, bs, f, at_px)


## a world pose looking from `from` at `at` with `up` as the frame's up hint
static func _look_up(from: Vector3, at: Vector3, up: Vector3, f: float, at_px: Vector2, roll: float) -> Dictionary:
	var back := (from - at).normalized()
	var x := up.cross(back).normalized()
	var y := back.cross(x)
	var bs := Basis(x, y, back)
	if roll != 0.0:
		bs = bs * Basis(Vector3(0, 0, 1), deg_to_rad(-roll))
	return Cam.pose("world", from, bs, f, at_px)


# ---------------------------------------------------------------------------------------------
# the grade

func _grade(t: float) -> void:
	var mat: ShaderMaterial = d.look.post_mat if d != null and d.look != null else null
	if mat == null:
		return
	var base: Dictionary = d.look.post if d.look.get("post") != null else {}
	var w := smoothstep(T0, T0 + 0.6, t)
	for k in KEYS:
		var v0 = base.get(k, GRADE[k] if k != "gain" and k != "vignette" else (Vector3.ONE if k == "gain" else 0.0))
		if k == "contrast" and not base.has(k):
			v0 = 1.0
		var v = GRADE[k]
		if v is Vector3:
			mat.set_shader_parameter(k, (v0 as Vector3).lerp(v, w))
		else:
			mat.set_shader_parameter(k, lerpf(float(v0), float(v), w))
	_graded = true


func _ungrade() -> void:
	if not _graded:
		return
	_graded = false
	if d == null or d.look == null or d.look.post_mat == null or d.look.get("post") == null:
		return
	for k in KEYS:
		if d.look.post.has(k):
			d.look.post_mat.set_shader_parameter(k, d.look.post[k])


# ---------------------------------------------------------------------------------------------
# easing

static func _sm(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## a swing that rises over `up` seconds from t0 and falls back over `down`
static func _pulse(t: float, t0: float, up: float, down: float) -> float:
	if t < t0:
		return 0.0
	return smoothstep(t0, t0 + up, t) * (1.0 - smoothstep(t0 + up, t0 + up + down, t))
