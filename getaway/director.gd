extends Node
## THE DIRECTOR of the getaway (getaway/DESIGN.md sections 4 and 5): the scene's camera rig
## (getaway/scene.gd CAMERA_RIG). It builds the sets through getaway/stage.gd, owns the clock,
## and every frame fills the frame context (getaway/ctx.gd), calls getaway/path.gd car(s, q),
## getaway/shots.gd pose(c) and the modules, shows the set of the current shot, applies the
## camera and moves the car mount.
##
## Clock: a still (tools/shot.py --time T) renders screen time t = T; live play starts at
## --gw-from (default 0) and t advances with the frame delta. s = clock.s_of(t). While the
## sequence runs Sim.t is frozen and set to timeline SIM_T0 + s; at T_HANDOVER (live only) it
## runs free again.
##
## Game args (getaway/DESIGN.md section 5 is the reference):
##   --gw-set=auto|hall|city|both|studio   which sets to BUILD (auto: live builds hall + city, a
##                                         still only the set its shot needs)
##   --gw-city=full|lite|tower             how much city
##   --gw-cam=hall:...|style:...|free:...  camera override (getaway/cam.gd parse)
##   --gw-q=all-hit|all-miss|Q1:hit,Q2:miss,...   quick-time results (stills: default all-hit)
##   --gw-mods=a,b / --gw-no-mods          load only these modules / none
##   --gw-prop=res://x.gd@x,y,z,yaw[,look] a prop in the first shown set's frame (repeatable)
##   --gw-hall=origin|tower                where the hall stands
##   --gw-from=T                           live play starts at screen time T
##   --gw-info                             print the timeline
##   --gw-captions=0, --gw-bars=0          read by the ui module (d.captions, d.bars)
##   --gw-standin=0                        no stand-in car under the car mount
##
## Modules (MODULES, in this order; a missing file is skipped with one log line): a script with
## func setup(d) (once, after the sets exist), func update(c) (every frame) and optionally
## func release(d) (at the hand-over). A Node module is added as a child of the director (so it
## can have _input / _process of its own); anything else is kept as a plain object.

const Sim = preload("res://scripts/sim.gd")
const Cam = preload("res://getaway/cam.gd")
const Clock = preload("res://getaway/clock.gd")
const Ctx = preload("res://getaway/ctx.gd")
const Stage = preload("res://getaway/stage.gd")

const TIMELINE := "res://getaway/timeline.gd"
const PATH := "res://getaway/path.gd"
const SHOTS := "res://getaway/shots.gd"
const STANDIN := "res://getaway/standin_car.gd"
## module id -> script (owners: getaway/DESIGN.md section 8)
const MODULES := {
	"car": "res://getaway/car/car.gd",
	"cast": "res://getaway/cast/cast.gd",
	"fx": "res://getaway/fx/fx.gd",
	"ext": "res://getaway/ext/ext.gd",
	"ui": "res://getaway/ui/ui.gd",
}
const MODULE_ORDER := ["car", "cast", "fx", "ext", "ui"]
## speeder/actors (openworld/speeder/vehicle.gd): the pivot in the car's model space
const BODY_PIVOT := Vector3(0.3428, 0.93, 0.0)
## the studio's camera when no --gw-cam is given
const STUDIO_CAM := [Vector3(0.0, 1.7, 17.0), Vector3(0.0, 1.0, 0.0), 1500.0, Vector2(836.0, 560.0)]

var look              ## scripts/look.gd
var cfg: GDScript
var opts: Dictionary = {}
var world             ## scripts/world.gd (main's World)
var camera: Camera3D
var stage             ## getaway/stage.gd
var clock             ## getaway/clock.gd
var c                 ## getaway/ctx.gd, the frame context
var timeline: Dictionary = {}   ## the constants of getaway/timeline.gd
var path_scr: GDScript
var shots_scr: GDScript

var t := 0.0
var still := false
var running := true   ## the sequence owns the clock (false after the hand-over)
var q: Dictionary = {}
var car_pivot: Node3D  ## the car's pivot frame (world)
var car_mount: Node3D  ## model space of the speeder's assembly (nose -X): the hero car hangs here
var standin: Node3D
var vehicle = null     ## the speeder (WorldSpeeder): null until the vehicle is set up (not yet)
var mods: Array = []   ## [{"id", "inst"}]
var cam_override: Dictionary = {}
var captions := true
var bars := true
var set_mode := "auto"
var _first := true
var _released := false


func setup(p_look, p_cfg: GDScript, p_opts: Dictionary) -> void:
	name = "CameraRig"
	process_priority = -100   # before every actor (they read Sim.t) and before the mirror floor (1000)
	add_to_group("getaway_director")
	look = p_look
	cfg = p_cfg
	opts = p_opts
	camera = look.camera
	world = look.get_parent().get("world")
	still = Sim.shot_mode
	captions = String(opts.get("gw-captions", "1")) != "0"
	bars = String(opts.get("gw-bars", "1")) != "0"
	_load_scripts()
	clock = Clock.new(_tl("RATE", [[0.0, 1.0]]))
	c = Ctx.new()
	c.still = still
	t = float(opts.get("shot-time", "0")) if still else float(opts.get("gw-from", "0"))
	if opts.has("gw-cam"):
		cam_override = Cam.parse(String(opts["gw-cam"]))
		if cam_override.is_empty():
			push_error("[getaway] --gw-cam=%s: expected hall:x,y,z,yaw,pitch,f,ppu,ppv[,roll] | style:x,y,z,yaw[,pitch] | free:x,y,z,yaw,pitch[,vfov[,roll]]" % opts["gw-cam"])
	q = _initial_q()
	if opts.has("gw-info"):
		print_info()

	# the sets
	stage = Stage.new()
	add_child(stage)
	stage.setup(world, look, opts)
	set_mode = String(opts.get("gw-set", "auto"))
	var first_set := _first_set()
	var want: Array = []
	match set_mode:
		"hall": want = ["hall"]
		"city": want = ["city"]
		"both": want = ["hall", "city"]
		"studio": want = ["studio"]
		_:
			want = [first_set] if still else ["hall", "city"]
	var t0 := Time.get_ticks_msec()
	stage.hall_mode = String(opts.get("gw-hall", "origin"))
	if want.has("hall"):
		stage.build_hall()
	if want.has("city"):
		stage.build_city(String(opts.get("gw-city", "full")))
	if want.has("studio"):
		stage.build_studio()
	stage.place_hall(stage.hall_mode)
	print("[getaway] sets %s built in %d ms (--gw-set=%s, t %.2f, first set %s)" % [want, Time.get_ticks_msec() - t0, set_mode, t, first_set])

	_make_car_mount()
	_make_props(first_set)
	_load_modules()
	Sim.frozen = true
	_frame(0.0)


# ---------------------------------------------------------------------------------------------
# scripts and data

func _load_scripts() -> void:
	var tl = _load_ok(TIMELINE)
	if tl != null:
		timeline = tl.get_script_constant_map()
	else:
		print("[getaway] timeline skipped: %s does not load" % TIMELINE)
	path_scr = _load_ok(PATH)
	if path_scr == null:
		print("[getaway] path skipped: %s does not load (the car stays at the origin)" % PATH)
	shots_scr = _load_ok(SHOTS)
	if shots_scr == null:
		print("[getaway] shots skipped: %s does not load (the entry pose)" % SHOTS)


func _load_ok(p: String) -> GDScript:
	if not FileAccess.file_exists(p):
		return null
	var scr = load(p)
	if scr == null or not (scr is GDScript) or not (scr as GDScript).can_instantiate():
		return null
	return scr


func _tl(key: String, fallback):
	return timeline.get(key, fallback)


func _initial_q() -> Dictionary:
	var out := {}
	var spec := String(opts.get("gw-q", "all-hit"))
	var per := {}
	for item in spec.split(",", false):
		var kv := item.split(":")
		if kv.size() == 2:
			per[kv[0]] = kv[1]
	for qe in _tl("QTES", []):
		var id := String(qe[0])
		var state := "pending"
		if still or opts.has("gw-q"):
			state = "miss" if spec == "all-miss" else "hit"
			if per.has(id):
				state = String(per[id])
		out[id] = {"state": state, "grade": 1.0 if state == "hit" else 0.0, "t": float(qe[3])}
	return out


## the set the first frame needs (for --gw-set=auto in a still, and for --gw-prop)
func _first_set() -> String:
	if set_mode == "studio":
		return "studio"
	if not cam_override.is_empty():
		return "hall" if String(cam_override["space"]) == "hall" else "city"
	return String(shot_at(t)[2])


## [id, t0, set, index, t_end] of the shot at screen time tt
func shot_at(tt: float) -> Array:
	var shots: Array = _tl("SHOTS", [])
	if shots.is_empty():
		return ["", 0.0, "hall", -1, 1.0]
	var i := 0
	for j in shots.size():
		if float(shots[j][1]) <= tt:
			i = j
	var t_end: float = float(shots[i + 1][1]) if i + 1 < shots.size() else float(_tl("T_HANDOVER", float(shots[i][1]) + 5.0))
	return [String(shots[i][0]), float(shots[i][1]), String(shots[i][2]), i, t_end]


## [id, t0, t1] of the beat at screen time tt
func beat_at(tt: float) -> Array:
	var beats: Array = _tl("BEATS", [])
	if beats.is_empty():
		return ["", 0.0, 1.0]
	var b: Array = beats[0]
	for e in beats:
		if float(e[1]) <= tt:
			b = e
	return b


func hit(id: String) -> bool:
	return String((q.get(id, {}) as Dictionary).get("state", "")) == "hit"


# ---------------------------------------------------------------------------------------------
# car mount and props

## CarPivot (world: the car's pivot frame, -Z nose) > CarMount (the speeder assembly's model
## space: nose -X, the pivot at BODY_PIVOT) > the stand-in car / the hero car
func _make_car_mount() -> void:
	car_pivot = Node3D.new()
	car_pivot.name = "CarPivot"
	stage.add_child(car_pivot)
	car_mount = Node3D.new()
	car_mount.name = "CarMount"
	var r := Basis(Vector3.UP, -PI * 0.5)
	car_mount.transform = Transform3D(r, -(r * BODY_PIVOT))
	car_pivot.add_child(car_mount)
	if String(opts.get("gw-standin", "1")) != "0":
		var scr = _load_ok(STANDIN)
		if scr != null:
			standin = scr.build(world, car_mount, "hall")


func _make_props(first_set: String) -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--gw-prop="):
			continue
		var spec := a.substr(10)
		var at := spec.split("@", true, 1)
		if at.size() != 2:
			push_error("[getaway] --gw-prop=%s: expected res://path.gd@x,y,z,yaw[,look]" % spec)
			continue
		var v := at[1].split(",")
		if v.size() < 4:
			push_error("[getaway] --gw-prop=%s: expected x,y,z,yaw[,look]" % spec)
			continue
		var look_name := String(v[4]) if v.size() > 4 else first_set
		stage.add_prop(at[0], first_set, Vector3(float(v[0]), float(v[1]), float(v[2])), float(v[3]), look_name)


# ---------------------------------------------------------------------------------------------
# modules

func _load_modules() -> void:
	if opts.has("gw-no-mods"):
		print("[getaway] modules off (--gw-no-mods)")
		return
	var ids: Array = MODULE_ORDER
	if opts.has("gw-mods"):
		ids = Array(String(opts["gw-mods"]).split(",", false))
	for id in ids:
		var p: String = MODULES.get(id, id)
		if not p.begins_with("res://"):
			print("[getaway] module %s skipped: unknown id (known: %s, or a res:// path)" % [id, MODULE_ORDER])
			continue
		if not FileAccess.file_exists(p):
			print("[getaway] module %s skipped: %s not present" % [id, p])
			continue
		var scr = load(p)
		if scr == null or not (scr is GDScript) or not (scr as GDScript).can_instantiate():
			print("[getaway] module %s skipped: %s does not load (parse error?)" % [id, p])
			continue
		var inst = (scr as GDScript).new()
		if inst == null or not inst.has_method("update"):
			print("[getaway] module %s skipped: no func update(c)" % id)
			if inst is Node:
				inst.free()
			continue
		if inst is Node:
			(inst as Node).name = "mod_" + String(id)
			add_child(inst)
		if inst.has_method("setup"):
			inst.setup(self)
		mods.append({"id": String(id), "inst": inst})
		print("[getaway] module %s loaded (%s)" % [id, p])


# ---------------------------------------------------------------------------------------------
# every frame

func _process(delta: float) -> void:
	_frame(delta)


func _frame(delta: float) -> void:
	var dt := 0.0
	if not still and not _first:
		dt = delta
		t += dt
	var s: float = clock.s_of(t)
	c.dt = dt
	c.ds = 0.0 if _first else s - c.s
	c.t = t
	c.s = s
	c.rate = clock.rate_at(t)
	var b := beat_at(t)
	c.beat = String(b[0])
	c.bu = clampf((t - float(b[1])) / maxf(float(b[2]) - float(b[1]), 1e-6), 0.0, 1.0)
	var sh := shot_at(t)
	c.shot = String(sh[0])
	c.st = t - float(sh[1])
	c.su = clampf(c.st / maxf(float(sh[4]) - float(sh[1]), 1e-6), 0.0, 1.0)
	_live_q()

	# the set on screen
	var want := String(sh[2])
	if set_mode == "studio":
		want = "studio"
	elif not cam_override.is_empty():
		want = "hall" if String(cam_override["space"]) == "hall" else "city"
	stage.show_set(want)
	c.set_id = stage.shown
	c.hall_xf = stage.hall_xf
	c.win_xf = stage.win_city if c.set_id == "city" else stage.win_hall
	c.q = q
	c.free_flight = _released

	if running:
		Sim.t = float(_tl("SIM_T0", 0.0)) + s

	# the car
	var cr: Dictionary = {}
	if path_scr != null:
		cr = path_scr.car(s, q)
	if not cr.is_empty():
		var sp := String(cr.get("space", "world"))
		var xf: Transform3D = cr.get("xf", Transform3D.IDENTITY)
		var v: Vector3 = cr.get("v", Vector3.ZERO)
		if sp == "hall":
			xf = c.hall_xf * xf
			v = c.hall_xf.basis * v
		c.car = xf
		c.car_v = v
		c.car_k = cr.get("k", {})
		c.car_space = sp

	# the camera of the shot
	var pose: Dictionary = {}
	if shots_scr != null:
		pose = shots_scr.pose(c)
	if pose.is_empty():
		pose = Cam.hall(0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0)
	c.cam = Cam.to_world(pose, c.hall_xf, c.win_xf, c.car)

	for m in mods:
		m["inst"].update(c)

	# the hand-over (spine stub: the next agent drives the speeder from here)
	if not still and not _released and t >= float(_tl("T_HANDOVER", INF)):
		_release()

	var final: Dictionary = c.cam
	if not cam_override.is_empty():
		final = Cam.to_world(cam_override, c.hall_xf, c.win_xf, c.car)
	elif c.set_id == "studio":
		final = Cam.look(STUDIO_CAM[0], STUDIO_CAM[1], STUDIO_CAM[2], STUDIO_CAM[3])
	Cam.apply(camera, final)

	car_pivot.global_transform = c.car
	car_pivot.visible = c.set_id != "studio"

	if _first:
		_first = false
		print("[getaway] t %.3f s %.3f rate %.3f beat %s (%.2f) shot %s (%.2f s) set %s | car %s %s | cam %s" % [
			c.t, c.s, c.rate, c.beat, c.bu, c.shot, c.st, c.set_id, c.car_space,
			str(c.car.origin), Cam.fmt(final)])


## live play without the ui module: a window that closes while pending counts as a hit (stub)
func _live_q() -> void:
	if still:
		return
	for qe in _tl("QTES", []):
		var e: Dictionary = q.get(String(qe[0]), {})
		if String(e.get("state", "")) == "pending" and t > float(qe[4]):
			e["state"] = "hit"
			e["grade"] = 0.5
			e["t"] = float(qe[4])


func _release() -> void:
	_released = true
	running = false
	Sim.frozen = false
	for m in mods:
		if m["inst"].has_method("release"):
			m["inst"].release(self)
	print("[getaway] hand-over at t %.2f (stub: the speeder is not driven yet)" % t)


# ---------------------------------------------------------------------------------------------
# --gw-info

func print_info() -> void:
	print("[getaway] TIMELINE (%s)" % TIMELINE)
	for b in _tl("BEATS", []):
		print("  beat  %-10s t %6.2f .. %6.2f   s %7.3f .. %7.3f" % [b[0], b[1], b[2], clock.s_of(b[1]), clock.s_of(b[2])])
	for sh in _tl("SHOTS", []):
		print("  shot  %-10s t %6.2f   s %7.3f   set %s" % [sh[0], sh[1], clock.s_of(sh[1]), sh[2]])
	for r in _tl("RATE", []):
		print("  rate  t %6.2f  rate %.3f   s %7.3f" % [r[0], r[1], clock.s_of(r[0])])
	for qe in _tl("QTES", []):
		print("  qte   %s %-5s %-5s t %6.2f .. %6.2f hold %.2f  \"%s\"" % [qe[0], qe[1], qe[2], qe[3], qe[4], qe[5], qe[6]])
	var tg := float(_tl("T_GLASS", 0.0))
	var th := float(_tl("T_HANDOVER", 0.0))
	print("  SIM_T0 %.3f   T_GLASS t %.3f (s %.3f)   T_HANDOVER t %.3f (s %.3f)" % [float(_tl("SIM_T0", 0.0)), tg, clock.s_of(tg), th, clock.s_of(th)])
