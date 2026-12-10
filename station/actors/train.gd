extends "res://scripts/actors/train.gd"
## The game's own train (scene 1's streamliner, scripts/actors/train.gd) in scene "station": a thin
## adapter that builds the very same train (build_train(): locomotive, coaches, lit windows) and
## only replaces where it stands and how it moves. Nothing of the train is modelled here.
## Two of them run: this file is the train on the station's local SOUTH track, running local WEST
## (toward -x); its subclass station/actors/train2.gd is the one on the local NORTH track, running
## local EAST. In the open world the building stands turned (front north), so this local south
## track is the world's NORTH track U_N: the EASTBOUND service to CENTRAL at platform 2; train2 is
## the world's U_S, westbound to VESPER / HARBOUR at platform 1 (station/rail_view.gd frame()).
##
## Local frame of the train (scripts/actors/train.gd): +X forward, +Y up from the rail top, the
## nose tip at x = 0, the train extends to -x (length `length`); its lit windows are on the near
## side (local -Z). Running west the near side faces south (the station's front); running east
## it faces north (the frame must stay right-handed).
## Game args:
##   --train-x=<m>    the south train's nose stands at local x = m (deterministic shots), e.g. -33
##                    centred in the hall, -90 out on the west stub
##   --train2-x=<m>   the same for the north train (e.g. 33 centred in the hall)
##   --no-train       no trains at all
##   THE HAND-OVER (openworld/rail/built.gd adapters_show, the one place of the rule): in the open
##                    world, while the world train (openworld/actors/world_train.gd) runs, it shows
##                    the trains and these adapters stay hidden (source "world"); with --rail=0, in
##                    the design scenes, or when a train is pinned (--train-x / --train2-x) they show.
##   (none)           each shows the regular U set the rail TIMETABLE has on its track (rail build
##                    step 2, station/rail_view.gd): Timetable's own nose position, converted into
##                    the station's frame, while the whole train (nose to tail, this train's own
##                    length) lies between the stub ends; hidden otherwise. So it brakes into the
##                    hall, stands its 3 game minutes (15 s) and pulls out as the timetable says.
##                    FALLBACK (one line in _update): if station/rail_view.gd (and with it the
##                    timetable) cannot be loaded, each runs the old private loop: pulls in from its
##                    stub end, stands in the hall, leaves over the other stub, a short pause, again
##                    (period CYCLE, from Sim.t).
## The timetable is first asked on the first frame (_process), never during the building's build
## (its night costs about 0.3 s once per run). Which set is shown: `shown` (the Timetable.leg_state
## dict, {} while none), `source` ("timetable" / "loop" / "pinned" / "world").
## The original's SpotLight (an engine light) is not used here: the headlight is a painted lens
## and halo on the nose only.
## CAMERA BOX: one flight-layer (layer 8) box travels with the cars (the whole train, nose to
## tail, rail top to roof), so the walking camera (speeder/camera.gd sweeps layers 8|4) stops at a
## train's side instead of ending inside it, also while a train pulls in through the boom. It is
## switched off while the train is off the stubs. The walker never collides with it (layer 1 nav).

const S = preload("res://station/plan.gd")

const T_IN := 10.0        ## s pulling in (eases to a stop)
const T_STAND := 8.0      ## s standing in the hall
const T_OUT := 10.0       ## s pulling out (eases from a stop)
const T_GONE := 2.0       ## s with this train off the stubs
const CYCLE := T_IN + T_STAND + T_OUT + T_GONE
const CAM_LAYER := 1 << 3   ## openworld/speeder/collisions.gd FLIGHT_LAYER
const CAM_BOX := [4.7, 1.7]  ## height over the rail top, half width (the body's HW 1.6 + 0.1)

var track := 0            ## index into S.TRACK_DS
var dir := -1.0           ## -1 runs west, +1 runs east
var arg := "train-x"
var phase := 0.0          ## s added to Sim.t

var fixed_x := NAN
var x_in := 0.0
var x_stand := 0.0
var x_out := 0.0
var cam_box: AnimatableBody3D
var dir0 := 0.0           ## the direction set up (pinned trains and the loop keep it)
var RV = null             ## station/rail_view.gd once loaded (null: the old loop)
var _live := false        ## set on the first frame: the timetable may be asked from then on
var source := "pending"    ## "pending" until the first frame, then "timetable" / "loop" / "pinned"
var shown: Dictionary = {}
var wtrack := ""          ## the world rail track ("U_N" / "U_S") under this train's local track
var _xf := Transform3D()
var log_changes := false  ## --station-rail-log: print which set is shown, on change
var _log_key := ""
var _opts: Dictionary = {}
var world_owns := false   ## the hand-over: the world train shows the trains, this adapter hides


func setup(world, opts) -> void:
	if opts.has("no-train"):
		return
	fr = Via.frame()
	s_tip0 = Via.fs_at_u(fr, NOSE_TIP_U, W_C)
	xf0 = pose_at(0.0)
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	body.transform = xf0
	b = world.new_builder(body, "train")
	b.view_origin = Vector3(0.0, 3.0, -1000.0)   # the near side (local -Z)
	build_train()
	b.commit()
	b = null
	_headlight(world)
	_camera_box()
	# the run: the whole train on the deck from stub end to stub end, standing centred in the hall
	x_in = -dir * (S.STUB_X - length)
	x_out = dir * S.STUB_X
	x_stand = dir * length * 0.5
	dir0 = dir
	_opts = opts
	log_changes = opts.has("station-rail-log")
	if opts.has(arg):
		fixed_x = float(opts[arg])
	print("[station train] track %d, length %.1f m, run x %.1f .. %.1f, stand %.1f%s" % [track, length, x_in, x_out, x_stand,
		"" if is_nan(fixed_x) else ", fixed at %.1f" % fixed_x])
	_update()


func pose_at(x_nose: float) -> Transform3D:
	var fwd := Vector3(dir, 0, 0)
	var bas := Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP))
	return Transform3D(bas, Vector3(x_nose, S.deck_y() + S.RAIL_TOP, -float(S.TRACK_DS[track])))


## Nose x at time t, or NAN while this train is off the stubs.
func x_at(t: float) -> float:
	var tau := fposmod(t + phase, CYCLE)
	if tau < T_IN:
		var k := tau / T_IN
		return lerpf(x_in, x_stand, 1.0 - (1.0 - k) * (1.0 - k))
	tau -= T_IN
	if tau < T_STAND:
		return x_stand
	tau -= T_STAND
	if tau < T_OUT:
		var k2 := tau / T_OUT
		return lerpf(x_stand, x_out, k2 * k2)
	return NAN


func _process(_delta: float) -> void:
	if not _live:
		_live = true
		RV = load("res://station/rail_view.gd")
		var built = load("res://openworld/rail/built.gd")
		world_owns = built != null and not built.adapters_show(self, _opts)
		if world_owns:
			print("[station train] track %d: the world train shows this track (hand-over), adapter hidden" % track)
	_update()


func _update() -> void:
	if body == null:
		return
	var x: float
	if not is_nan(fixed_x):
		source = "pinned"
		dir = dir0
		x = fixed_x
	elif not _live:
		x = NAN       # before the first frame: nothing shown (the build never asks the timetable)
	elif world_owns:
		source = "world"
		shown = {}
		x = NAN       # the hand-over: the world train draws this track
	elif RV != null:
		source = "timetable"
		x = x_timetable(Sim.t)
	else:
		source = "loop"
		dir = dir0
		x = x_at(Sim.t)   # FALLBACK: the timetable is unavailable, the old private loop runs
	body.visible = not is_nan(x)
	if body.visible:
		body.transform = pose_at(x)
	if log_changes:
		var key := "%s|%s|%s" % [source, shown.get("id", "-"), shown.get("state", "-")]
		if key != _log_key:
			_log_key = key
			print("[station train] t %.2f track %d (%s) %s: %s" % [Sim.t, track, wtrack, source,
				"none shown" if not body.visible else "%s %s %s, nose local x %.2f, world %s" % [shown.get("id", "-"),
				shown.get("label", ""), shown.get("state", ""), x, body.global_position if body.is_inside_tree() else Vector3.ZERO]])
	if cam_box != null:
		cam_box.collision_layer = CAM_LAYER if body.visible else 0


## Local nose x of the U set the timetable has on this train's track at t (NAN: none between the
## stub ends). Sets `dir` (local direction of travel) and `shown`.
func x_timetable(t: float) -> float:
	var xf: Transform3D = RV.frame(self)
	if wtrack == "" or xf != _xf:
		_xf = xf
		wtrack = RV.world_track(xf, float(S.TRACK_DS[track]))
	shown = {}
	var bx := NAN
	var best := INF
	var inv := xf.affine_inverse()
	for st in RV.trains_at(t):
		if String(st["track"]) != wtrack:
			continue
		var p2: Vector2 = st["pos"]
		var nx: float = (inv * Vector3(p2.x, 0.0, -p2.y)).x
		var h: float = st["heading"]
		var ld := signf((inv.basis * Vector3(cos(h), 0.0, -sin(h))).x)
		var tail := nx - ld * length
		if maxf(nx, tail) > S.STUB_X + 0.001 or minf(nx, tail) < -S.STUB_X - 0.001:
			continue
		var mid := absf(nx + tail)
		if mid < best:
			best = mid
			bx = nx
			dir = ld
			shown = st
	return bx


func _camera_box() -> void:
	cam_box = AnimatableBody3D.new()
	cam_box.name = "camera_box"
	cam_box.sync_to_physics = false
	cam_box.collision_layer = CAM_LAYER
	cam_box.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length + 0.4, float(CAM_BOX[0]), float(CAM_BOX[1]) * 2.0)
	cs.shape = box
	cam_box.add_child(cs)
	body.add_child(cam_box)
	cam_box.position = Vector3(-length * 0.5, float(CAM_BOX[0]) * 0.5, 0.0)


## A painted headlight: a small warm lens and halo on the nose, facing forward (local +X).
func _headlight(world) -> void:
	glow_node = Node3D.new()
	glow_node.name = "Headlight"
	body.add_child(glow_node)
	# local +Z of this node = the train's forward (+X): the halo quads face forward
	glow_node.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(-0.45, 3.2, 0.0))
	var g = world.new_builder(glow_node, "train_headlight")
	g.view_origin = Vector3(0, 0, 1000)
	var lens := PackedVector3Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		lens.append(Vector3(cos(a) * 0.31, sin(a) * 0.47, 0.0))
	g.poly(lens, {"all": "#ffe7bd", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	g.glow(Vector3.ZERO, 1.2, "#ffcf8f", 0.5, 2.4, 0.5, 0.9, 1.05)
	g.glow(Vector3.ZERO, 0.5, "#fff0d0", 0.9, 1.6, 0.3, 0.8, 1.1)
	g.commit()
