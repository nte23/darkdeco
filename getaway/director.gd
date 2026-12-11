extends Node
## THE DIRECTOR of the getaway (getaway/DESIGN.md sections 4, 5 and 6): the scene's camera rig
## (getaway/scene.gd CAMERA_RIG). It builds the sets through getaway/stage.gd, owns the clock,
## and every frame fills the frame context (getaway/ctx.gd), calls getaway/path.gd car(s, q),
## getaway/shots.gd pose(c) and the modules, shows the set of the current shot, applies the
## camera, moves the car mount, holds the clock at gates and hands the car over to the speeder.
##
## Clock: a still (tools/shot.py --time T) renders screen time t = T; live play starts at
## --gw-from (default 0) and t advances with the frame delta, except at a GATE of the timeline's
## QTES (kind "gate"): while director.q[id].state is "pending" the clock stands at the gate's
## t_open and `idle` (seconds waited, summed over all gates, never reset) runs instead. Taps
## never hold. s = clock.s_of(t). While the sequence runs Sim.t is frozen and set to
## SIM_T0 + s + idle in the hall, SIM_T0 + s in the city; after the hand-over it runs free.
##
## Phases (c.phase): "script" until T_HANDOVER; then "grace" (the speeder carries the car
## straight on with the hand-over velocity, under its own chase camera and HUD, until the first
## flight key W S A D Q E Space or a clear mouse motion, at most GRACE_MAX s), then "free" (the
## speeder's own physics and input). Without a speeder (no home berth) "ghost": the
## car cruises on in closed form under Cam.chase, forever.
##
## Fixed-step live runs (--gw-live[=STEP], --gw-selftest; only inside a tools/shot.py run): the
## clock advances by STEP (default 1/60 s) per PHYSICS tick (Engine.time_scale LIVE_SCALE,
## physics ticks LIVE_SCALE / STEP, so the speeder's own physics steps by STEP too), Sim.shot_mode
## is switched off, and the director takes the shot itself after --frames N ticks: the PNG
## shows t = from + N * STEP (gates hold it, see above). --gw-snap=T1,T2 saves extra PNGs in
## the same run (OUT_t<T>.png), --gw-keys=W@52.3-54.2,F@12.9 presses keys at those times.
##
## Game args (getaway/DESIGN.md section 5 is the reference):
##   --gw-set=auto|hall|city|both|studio   which sets to BUILD
##   --gw-city=full|lite|flight|tower      how much city (flight = tower + MERIDIAN: the speeder)
##   --gw-cam=hall:|win:|car:|carh:|style:|free:...  camera override (getaway/cam.gd parse)
##   --gw-q=all-hit|all-miss|Q1:hit,...    quick-time results (stills: default all-hit)
##   --gw-idle=X                           a still's c.idle (default 0)
##   --gw-auto                             gates open by themselves after GATE_AUTO s, taps hit
##   --gw-mods=a,b / --gw-no-mods          load only these modules / none
##   --gw-prop=res://x.gd@x,y,z,yaw[,look] a prop in the first shown set's frame (repeatable)
##   --gw-hall=origin|tower                where the hall stands
##   --gw-from=T                           live play starts at screen time T
##   --gw-live[=STEP], --gw-snap=..., --gw-keys=..., --gw-selftest   fixed-step live runs
##   --gw-real (= --gw-live=real), --gw-end=T, --gw-wall=S   a REAL-play run (getaway/tools/realplay.gd)
##   --gw-warm=0                           real play: no warm-up frames behind the title card
##   --gw-info                             print the timeline
##   --gw-standin=0                        no stand-in car under the car mount
##
## Modules (MODULES, in this order; a missing file is skipped with one log line): a script with
## func setup(d) (once, after the sets exist), func update(c) (every frame), optionally
## func warm(d) (real play, once behind the title card: build / show every piece it will ever
## draw, so its pipelines compile there), func release(d) (at the hand-over) and
## func restart(d) (after d.restart() and after the warm-up). A Node module is
## added as a child of the director; anything else is kept as a plain object.

signal ticked   ## after every frame of the director (the self-test listens)

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const Cam = preload("res://getaway/cam.gd")
const Clock = preload("res://getaway/clock.gd")
const Ctx = preload("res://getaway/ctx.gd")
const Stage = preload("res://getaway/stage.gd")
const Dynamics = preload("res://speeder/flight_dynamics.gd")
const VehicleBase = preload("res://speeder/actors/vehicle.gd")
const FlightCam = preload("res://speeder/camera.gd")
const Menu = preload("res://scripts/scene_menu.gd")
const CARD_BG := "#0b1014"   ## casino/look_params.gd BACKGROUND: the hall's black
## real play's opening: the veil over the first live picture (the card's colour) and its fades
const VEIL_A := 0.55
const VEIL_FADE := 0.8        ## screen seconds: the veil is gone this long after the start (and after a restart)
const TITLE_FADE := 1.6       ## screen seconds: the title line is gone this long after the start
const PAINT_WAIT := 120       ## the opening waits at most this many painting frames for main.gd's fade-in to end

const TIMELINE := "res://getaway/timeline.gd"
const PATH := "res://getaway/path.gd"
const SHOTS := "res://getaway/shots.gd"
const STANDIN := "res://getaway/standin_car.gd"
const SELFTEST := "res://getaway/selftest.gd"
const REALPLAY := "res://getaway/tools/realplay.gd"
## module id -> script (owners: getaway/DESIGN.md section 8)
const MODULES := {
	"car": "res://getaway/car/car.gd",
	"cast": "res://getaway/cast/cast.gd",
	"fx": "res://getaway/fx/fx.gd",
	"ext": "res://getaway/ext/ext.gd",
	"mood": "res://getaway/mood.gd",
	"ui": "res://getaway/ui/ui.gd",
}
const MODULE_ORDER := ["car", "cast", "fx", "ext", "mood", "ui"]
## modules the opening sets up EARLY (before the city, so that they are in the painting) although
## their own file does not say const EARLY := true yet: mood draws S01's dark surround (wash,
## screen frame, grade) at the start time, and its setup needs only stage.fx_hall, d.look and a
## canvas layer (notes/spine.md). Without it the painting lacks that surround and play starts
## with a pop. A module's own const EARLY also counts; an id here can go once its file says so.
const EARLY_IDS := ["mood"]
## speeder/actors/vehicle.gd: the pivot in the car's model space
const BODY_PIVOT := Vector3(0.3428, 0.93, 0.0)
## the studio's camera when no --gw-cam is given
const STUDIO_CAM := [Vector3(0.0, 1.7, 17.0), Vector3(0.0, 1.0, 0.0), 1500.0, Vector2(836.0, 560.0)]

const EASE_IN := 1.2          ## from T_HANDOVER - EASE_IN the camera eases into Cam.chase(c.car)
const GRACE_MAX := 4.0        ## the grace ends at the latest this long after T_HANDOVER
const GRACE_MOUSE_PX := 40.0  ## mouse travel that ends the grace
const GATE_AUTO := 1.0        ## --gw-auto / no ui module: a gate opens after this long
const LIVE_SCALE := 10.0      ## fixed-step runs: Engine.time_scale (ticks = LIVE_SCALE / STEP)
const LIVE_STEP := 1.0 / 60.0
const MAX_DT := 1.0 / 20.0    ## real play: the clock moves at most this far in one frame (a hitch cannot jump a window)
const RESTART_KEY := KEY_BACKSPACE   ## d.restart(0) after the hand-over (free in the open world)
const FLIGHT_KEYS := [KEY_W, KEY_S, KEY_A, KEY_D, KEY_Q, KEY_E, KEY_SPACE]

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
var idle := 0.0
var still := false
var running := true   ## the sequence owns the clock (false after the hand-over)
var phase := "script"
var q: Dictionary = {}
var auto := false     ## --gw-auto
var ui_loaded := false
var car_pivot: Node3D  ## the car's pivot frame (world)
var car_mount: Node3D  ## model space of the speeder's assembly (nose -X): the hero car hangs here
var standin: Node3D
var car_body: Node3D   ## the registered car body (set_car_body): the stand-in or the hero car
var vehicle = null     ## the speeder (WorldSpeeder) of the city set, or null
var controller = null  ## speeder/camera.gd: the open world's chase camera and HUD (main.rig.controller there)
var mods: Array = []   ## [{"id", "inst"}]
var cam_override: Dictionary = {}
var set_mode := "auto"
var live_step := 0.0   ## > 0: a fixed-step live run inside a shot run
var restarts := 0      ## how often restart() ran (the self-test's clock check)
var handover_log: Dictionary = {}   ## the hand-over frame, measured (getaway/selftest.gd reads it)
var last_cam: Dictionary = {}       ## the camera the director applied last (WORLD pose)
var selftest: Node
var real := false      ## --gw-real: a real-play run inside a shot run (getaway/tools/realplay.gd drives it)
var realplay: Node
var builds := 0        ## how often the sets were built (once)
var card_frames := 0   ## frames drawn with the title card up
var events: Array = [] ## what happened this frame (the real-play log reads and clears it)
var frame_us := 0      ## what the last _frame() cost, microseconds
var warmed := 0        ## frames drawn behind the title card to warm the pipelines
var _warming := false
var _still_t := INF    ## a still's time (the guard: a still must stay at its time)
var _release_pending := ""   ## the grace ends: the release happens in the next physics step
var _release_frame := -1     ## Engine physics frame of the release

var setups: Dictionary = {}   ## module id -> how often its setup(d) ran (once)
var opening := ""      ## real play before the first live frame: "card", "painting", "build", "warm"; "" after
var cover_img: Image   ## real play: the opening's painting exactly as presented (the cover while the city builds); null once play has started
var cover_test: Image  ## a --gw-real test run only: cover_img kept after play started, for realplay.gd's checks
var opening_log: Dictionary = {}   ## real play: what the opening did, with Time.get_ticks_msec() stamps
var cover_frames := 0  ## frames drawn with the cover up (the warm-up)
var opening_keys: Array = []   ## real play: the scene keys (digits, M) the opening ate: [[key, phase]]
var _menu_locked: Node = null  ## the scene menu whose input the opening holds off (scripts/scene_menu.gd)

var _first := true
var _built := false
var physics_live := false   ## after the release: the speeder's own physics has stepped it
var _card: CanvasLayer
var _card_bg: ColorRect     ## the card's ground; from the painting on: the veil
var _card_title: Label
var _cover: TextureRect
var _veil_t0 := 0.0         ## the veil and the title fade from this screen time
var _veil_on := false
var _title_on := false
var _hold := false          ## real play: the next frame does not move the clock (the first frame after the opening / a restart)
var _dt := 0.0
var _gates: Array = []          ## [[id, t_open, keycode]] of kind "gate"
var _gate_wait: Dictionary = {} ## id -> seconds waited at it
var _ho: Dictionary = {}        ## the car at T_HANDOVER: {xf, v (m/s), s}
var _grace_t := 0.0
var _grace_mouse := 0.0
var _stale_space := false
var _body_local := Transform3D.IDENTITY
var _saved: Dictionary = {}
var _shot_path := ""
var _live_frames := -1
var _ticks := 0
var _halt := false
var _snaps: Array = []          ## [t, path, done]
var _keys: Array = []           ## [keycode, t_down, t_up, state 0/1/2]
var _film_dir := ""             ## --gw-film=DIR (with --gw-live): every tick's frame saved as DIR/f_NNNNN.jpg (getaway/tools/movie.py)
var _film_end := INF            ## --gw-film-end=T: the film ends with its frame at screen time T
var _film_q := 0.92             ## --gw-film-q: JPG quality 0..1
var _film_n := 0                ## frames saved
var _film_due := false          ## the frame of the last tick is still to be saved


func setup(p_look, p_cfg: GDScript, p_opts: Dictionary) -> void:
	name = "CameraRig"
	process_priority = -100   # before every actor (they read Sim.t), the speeder camera (100), the mirror floor (1000)
	process_physics_priority = -100   # before the speeder's own physics
	add_to_group("getaway_director")
	look = p_look
	cfg = p_cfg
	opts = p_opts
	camera = look.camera
	world = look.get_parent().get("world")
	_saved = {
		"sim_t": Sim.t, "frozen": Sim.frozen, "shot_mode": Sim.shot_mode, "mouse": Input.mouse_mode,
		"tps": Engine.physics_ticks_per_second, "scale": Engine.time_scale,
		"steps": Engine.max_physics_steps_per_frame, "fog": Builder.fog_params,
	}
	still = Sim.shot_mode
	if still and (opts.has("gw-real") or String(opts.get("gw-live", "")) == "real"):
		_setup_real_run()
	elif still and (opts.has("gw-live") or opts.has("gw-selftest")):
		_setup_live_run()
	auto = opts.has("gw-auto")
	_load_scripts()
	clock = Clock.new(_tl("RATE", [[0.0, 1.0]]))
	c = Ctx.new()
	c.still = still
	t = float(opts.get("shot-time", "0")) if still else float(opts.get("gw-from", "0"))
	idle = float(opts.get("gw-idle", "0")) if still else 0.0
	if opts.has("gw-cam"):
		cam_override = Cam.parse(String(opts["gw-cam"]))
		if cam_override.is_empty():
			push_error("[getaway] --gw-cam=%s: expected hall|win|car|carh:x,y,z,yaw,pitch,f,ppu,ppv[,roll] | style:x,y,z,yaw[,pitch] | free:x,y,z,yaw,pitch[,vfov[,roll]]" % opts["gw-cam"])
	for qe in _tl("QTES", []):
		if String(qe[1]) == "gate":
			_gates.append([String(qe[0]), float(qe[3]), _keycode(String(qe[2]))])
	q = _initial_q()
	if opts.has("gw-info"):
		print_info()
	if _film_dir != "" and opts.has("gw-film-veil"):
		# the film from the start: the opening's veil and title fade as in real play (no cover)
		_show_card()
		_veil_t0 = t
		_veil_on = true
		_title_on = true
	if still or live_step > 0.0:
		_build_all()
		return
	await _opening()


## REAL PLAY'S OPENING (DESIGN.md section 5, "the opening"): the wait for the city reads as a
## title over the opening picture, and play starts from that very picture.
##   a. the dark card with the small title line, two frames;
##   b. ONLY the hall, the car mount, the hall's props; the modules loaded, setup(d) only for
##      the EARLY ones (const EARLY := true: their setup works while stage.city is null);
##   c. the live frame at the start time (the hall, frozen as at that t in play) under the veil
##      (the card's colour, VEIL_A) and the title; two frames presented; that picture grabbed
##      exactly as presented (cover_img) and kept on screen as the cover;
##   d. the city, the open world's actors and the speeder (one blocking call: the last presented
##      frame stays on the screen), the other modules set up, city_ready(d) for every module;
##   e. the warm-up behind the cover (an opaque full-screen picture on the card's layer);
##   f. _reset, the live frame at the start time under the cover, the cover dropped (veil and
##      title stay): play starts; the veil fades over VEIL_FADE s, the title over TITLE_FADE s,
##      pure functions of t (a pause holds them). A restart fades the veil again, no title.
func _opening() -> void:
	var ms0 := Time.get_ticks_msec()
	opening = "card"
	_lock_scene_keys.call_deferred(true)   # deferred: main.gd adds the scene menu after this setup
	_show_card()
	for i in 2:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return   # the scene was left meanwhile (the opening holds the keys; this is the last guard)
		card_frames += 1
	# b. the hall
	opening = "painting"
	var t_start := t
	var want := _begin_build()
	var hall_want: Array = want.filter(func(x): return x != "city")
	_build_sets(hall_want)
	_make_car_mount()
	var first_set := _first_set()
	if first_set != "city":
		_make_props(first_set)
	_load_modules()
	_setup_modules(true)
	Sim.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	opening_log["hall_ms"] = Time.get_ticks_msec() - ms0
	# c. the painting: the live frame at the start under the veil and the title
	_dt = 0.0
	_first = true
	_frame()
	_card_bg.color = Color(Color(CARD_BG), VEIL_A)
	# two frames, and more while main.gd's fade-in from black (a scene switch into the getaway:
	# FADE_TIME * 1.4 s) still darkens the drawn frame: the cover must not keep that black, or
	# play would start a step brighter than the painting (at most PAINT_WAIT frames)
	var painting_frames := 0
	var fade_frames := 0
	while painting_frames < 2 or (_arrival_fade() > 0.0 and painting_frames < PAINT_WAIT):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return   # the scene was left meanwhile (the opening holds the keys; this is the last guard)
		painting_frames += 1
		if painting_frames > 2:
			fade_frames += 1
	cover_img = get_viewport().get_texture().get_image()
	opening_log["painting_frames"] = painting_frames
	opening_log["fade_frames"] = fade_frames
	opening_log["fade_a"] = _arrival_fade()
	opening_log["cover_ms"] = Time.get_ticks_msec() - ms0
	opening_log["cover_t"] = t
	_show_cover()
	# d. the city (the painting stands on the screen meanwhile)
	opening = "build"
	opening_log["city_start_ms"] = Time.get_ticks_msec() - ms0
	if want.has("city"):
		_build_sets(["city"])
		_setup_vehicle()
		if first_set == "city":
			_make_props(first_set)
	_setup_modules(false)
	_city_ready_all()
	opening_log["city_end_ms"] = Time.get_ticks_msec() - ms0
	print("[getaway] opening: the painting stood after %d ms (hall and EARLY modules %s; %d frames waited for the arrival fade-in, left %.3f), the city and the other modules took %d ms behind it" % [
		int(opening_log["cover_ms"]), _mod_ids(true), int(opening_log["fade_frames"]), float(opening_log["fade_a"]), int(opening_log["city_end_ms"]) - int(opening_log["city_start_ms"])])
	# e. the warm-up behind the cover
	opening = "warm"
	if String(opts.get("gw-warm", "1")) != "0":
		await _warm()
	if not is_inside_tree():
		return   # the scene was left meanwhile (the opening holds the keys; this is the last guard)
	# f. play starts from the painting
	_reset(t_start)
	opening = ""
	_lock_scene_keys(false)
	_built = true
	_veil_t0 = t
	_veil_on = true
	_title_on = true
	_hold = true   # the next drawn frame is the frame at the start time: the clock moves from the one after
	_drop_cover()
	# the cover's picture is not needed in play (one full frame in memory): free it; a real-play
	# test run keeps it as cover_test for its checks
	if real:
		cover_test = cover_img
	cover_img = null
	_frame()
	opening_log["play_ms"] = Time.get_ticks_msec() - ms0
	opening_log["play_t"] = t
	opening_log["cover_frames"] = cover_frames


## the sets to build (--gw-set; auto: a still builds the set of its first frame, play builds
## hall and city); makes the stage
func _begin_build() -> Array:
	builds += 1
	stage = Stage.new()
	add_child(stage)
	stage.setup(world, look, opts)
	set_mode = String(opts.get("gw-set", "auto"))
	stage.hall_mode = String(opts.get("gw-hall", "origin"))
	match set_mode:
		"hall": return ["hall"]
		"city": return ["city"]
		"both": return ["hall", "city"]
		"studio": return ["studio"]
	return [_first_set()] if still else ["hall", "city"]


func _build_sets(want: Array) -> void:
	var t0 := Time.get_ticks_msec()
	if want.has("hall"):
		stage.build_hall()
	if want.has("city"):
		stage.build_city(String(opts.get("gw-city", "full")))
		# the open world's actors: a still needs only the scale figures, live play the speeder too
		stage.build_open_world(["figures"] if still else [])
	if want.has("studio"):
		stage.build_studio()
	stage.place_hall(stage.hall_mode)
	print("[getaway] sets %s built in %d ms (--gw-set=%s, t %.2f, first set %s)" % [want, Time.get_ticks_msec() - t0, set_mode, t, _first_set()])


## The sets, the car mount, the speeder, the props, the modules, the first frame (stills and
## fixed-step runs: one step).
func _build_all(go := true) -> void:
	var want := _begin_build()
	_build_sets(want)
	var first_set := _first_set()
	_make_car_mount()
	_setup_vehicle()
	_make_props(first_set)
	_load_modules()
	_setup_modules(false)
	Sim.frozen = true
	if not still:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if opts.has("gw-selftest") and live_step > 0.0:
		var scr = _load_ok(SELFTEST)
		if scr != null:
			selftest = scr.new()
			selftest.name = "GetawaySelftest"
			add_child(selftest)
			selftest.setup(self)
		else:
			print("[getaway-test] FAIL selftest: %s does not load" % SELFTEST)
			print("GETAWAY SELFTEST FAIL")
	if go:
		_built = true
		_frame()


## Behind the title card (real play): every module's optional warm(d), then one drawn frame at
## each shot's start and middle, at every prompt, at the glass and at the hand-over (with the
## speeder, its driver and its HUD shown), so that Godot compiles the pipelines of every set,
## material and effect before the first live frame. The frames are stills (c.still: nothing is
## resolved, nothing kept); the caller puts everything back (_reset) at the start time.
func _warm() -> void:
	var us0 := Time.get_ticks_usec()
	for m in mods:
		if not m["ready"]:
			continue
		if m["inst"].has_method("warm"):
			m["inst"].warm(self)
	var th := t_handover()
	var times: Array = []
	var shots: Array = _tl("SHOTS", [])
	for i in shots.size():
		var a := float(shots[i][1])
		var b: float = float(shots[i + 1][1]) if i + 1 < shots.size() else th
		times.append_array([a + minf(0.2, (b - a) * 0.25), (a + b) * 0.5])
	for qe in _tl("QTES", []):
		times.append(float(qe[3]))
	var tg := float(_tl("T_GLASS", -1.0))
	if tg >= 0.0:
		times.append_array([tg + 0.3, tg + 1.5])
	if th < INF:
		times.append(th - 0.05)
	times.sort()
	_warming = true
	still = true
	c.still = true
	for wt in times:
		if wt < 0.0 or wt >= th:
			continue
		t = wt
		_first = true
		_frame()
		if wt == th - 0.05 and vehicle != null:
			_warm_speeder(true)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return   # the scene was left meanwhile (the opening holds the keys; this is the last guard)
		warmed += 1
		if _cover != null:
			cover_frames += 1
	if vehicle != null:
		_warm_speeder(false)
	still = false
	c.still = false
	_warming = false
	events.clear()   # the warm frames' set switches and cuts are not play
	print("[getaway] warm: %d frames behind the cover in %d ms (modules with warm(): %s)" % [warmed, (Time.get_ticks_usec() - us0) / 1000,
		mods.filter(func(m): return m["ready"] and m["inst"].has_method("warm")).map(func(m): return m["id"])])


## one warm frame of what the hand-over shows: the speeder (its seated driver), its HUD
func _warm_speeder(on: bool) -> void:
	if on:
		vehicle.state = VehicleBase.State.Flight
		vehicle.visible = true
		_place_vehicle(c.car)
		var model := vehicle.assembly.get_node_or_null("Model") as Node3D
		if model != null:
			model.visible = false
		vehicle.driver.visible = true
		if controller != null and controller.hud != null:
			controller.hud.visible = true
			controller._update_hud()
	else:
		_park_vehicle()


## A plain dark card in the hall's black with the small line THE GETAWAY in the scene menu's
## font (scripts/scene_menu.gd), under the scene menu (108) and the fade (110).
func _show_card() -> void:
	_card = CanvasLayer.new()
	_card.name = "TitleCard"
	_card.layer = 107
	add_child(_card)
	var bg := ColorRect.new()
	bg.color = Color(CARD_BG)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(bg)
	_card_bg = bg
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(Menu.FONT_NAMES)
	var wide := FontVariation.new()
	wide.base_font = sf
	wide.spacing_glyph = 4
	var l := Label.new()
	l.text = "THE GETAWAY"
	l.add_theme_font_override("font", wide)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Menu.C_SUB)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(l)
	_card_title = l


## the painting as presented (cover_img), opaque over everything under the card's layer, pixel
## for pixel (the window's size, no filtering)
func _show_cover() -> void:
	if _card == null or cover_img == null:
		return
	var img := cover_img.duplicate() as Image
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	_cover = TextureRect.new()
	_cover.name = "Cover"
	_cover.texture = ImageTexture.create_from_image(img)
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_SCALE
	_cover.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_cover)


func _drop_cover() -> void:
	if _cover != null:
		_cover.visible = false
		_cover.queue_free()
		_cover = null


## THE OPENING HOLDS THE SCENE KEYS: _opening() and _warm() wait at awaits, and a scene switch
## then would free the director in the middle of them (a key pressed during the blocking city
## build is buffered and arrives in the warm-up). So from the first frame until play starts the
## scene menu (scripts/scene_menu.gd: it reads M in its own _input, before this node) does not
## read input, and _input below eats the digit keys and M (main.gd's _unhandled_input never sees
## them). After the opening both work as before.
func _lock_scene_keys(on: bool) -> void:
	if on:
		if opening == "" or _menu_locked != null or opts.has("gw-no-keylock"):
			return   # the opening is already over (or locked; --gw-no-keylock: the test of the realplay check)
		var m = get_parent().get("menu") if get_parent() != null else null
		if m is Node and is_instance_valid(m):
			_menu_locked = m
			(m as Node).set_process_input(false)
	else:
		if _menu_locked != null and is_instance_valid(_menu_locked):
			_menu_locked.set_process_input(true)
		_menu_locked = null


## the alpha of main.gd's scene fade (its ColorRect on layer 110) as last drawn: above 0 while a
## scene switch into the getaway still fades in from black
func _arrival_fade() -> float:
	var f = get_parent().get("_fade") if get_parent() != null else null
	if f is ColorRect and is_instance_valid(f) and (f as ColorRect).is_visible_in_tree():
		return (f as ColorRect).color.a
	return 0.0


## a key that would leave the scene or open the menu (main.gd SCENE_KEYS: the digits; the menu's M)
static func _scene_key(event: InputEvent) -> bool:
	var k := event as InputEventKey
	if k == null:
		return false
	var code := int(k.physical_keycode)
	return (code >= KEY_0 and code <= KEY_9) or (code >= KEY_KP_0 and code <= KEY_KP_9) or code == Menu.OPEN_KEY


## true while the card's layer shows anything (the card, the cover, the veil or the title)
func card_up() -> bool:
	return _card != null and is_instance_valid(_card) and _card.visible


## the veil's and the title's alpha at screen time tt (pure: the start or the last restart)
func veil_alpha(tt: float) -> float:
	if not _veil_on or phase != "script":
		return 0.0
	return VEIL_A * (1.0 - smoothstep(0.0, VEIL_FADE, tt - _veil_t0))


func title_alpha(tt: float) -> float:
	if not _title_on or phase != "script":
		return 0.0
	return 1.0 - smoothstep(0.0, TITLE_FADE, tt - _veil_t0)


func _update_veil() -> void:
	if _card == null or opening != "" or _warming:
		return
	var va := veil_alpha(t)
	var ta := title_alpha(t)
	_card_bg.color = Color(Color(CARD_BG), va)
	_card_title.modulate.a = ta
	var on := va > 0.0 or ta > 0.0 or _cover != null
	if _card.visible != on:
		_card.visible = on


## --gw-live / --gw-selftest inside a shot run: the live clock at a fixed step per physics tick,
## and the director takes the shot (main's _take_shot counts process frames, not ticks).
func _setup_live_run() -> void:
	still = false
	var step := LIVE_STEP
	var a := String(opts.get("gw-live", "1"))
	if a != "1" and float(a) > 0.0:
		step = float(a)
	Engine.time_scale = LIVE_SCALE
	Engine.physics_ticks_per_second = maxi(1, roundi(LIVE_SCALE / step))
	Engine.max_physics_steps_per_frame = 64
	live_step = LIVE_SCALE / float(Engine.physics_ticks_per_second)
	Sim.shot_mode = false
	if opts.has("shot"):
		_shot_path = String(opts["shot"])
		opts.erase("shot")   # main.gd: no _take_shot (it runs after this setup returns)
	_live_frames = int(opts.get("shot-frames", "8"))
	var base := _shot_path.get_basename()
	for v in String(opts.get("gw-snap", "")).split(",", false):
		_snaps.append([float(v), "%s_t%06.2f.png" % [base, float(v)], false])
	for item in String(opts.get("gw-keys", "")).split(",", false):
		var at := item.split("@")
		if at.size() != 2:
			continue
		var span := at[1].split("-")
		_keys.append([_keycode(at[0]), float(span[0]), float(span[1]) if span.size() > 1 else float(span[0]) + 0.1, 0])
	if opts.has("gw-film"):
		# the film (tools/movie.py): one JPG per tick, the clock moves exactly one step per saved
		# frame however long the saving takes; no PNG after N ticks, the run ends at --gw-film-end
		_film_dir = String(opts["gw-film"])
		_film_end = float(opts.get("gw-film-end", "1e9"))
		_film_q = clampf(float(opts.get("gw-film-q", "0.92")), 0.1, 1.0)
		_film_due = true
		_live_frames = -1
		_snaps.clear()
		DirAccess.make_dir_recursive_absolute(_film_dir)
		print("[getaway] film: every tick into %s (step %.5f s, end t %.3f, quality %.2f)" % [_film_dir, live_step, _film_end, _film_q])
	print("[getaway] live run: step %.5f s per tick (%d ticks/s, time scale %.0f), shot after %d ticks, snaps %s, keys %s" % [
		live_step, Engine.physics_ticks_per_second, LIVE_SCALE, _live_frames, _snaps.map(func(x): return x[0]), opts.get("gw-keys", "-")])


## --gw-real inside a shot run: the REAL play path (frame-delta clock, the title card, the build
## after it, real key events), driven and watched by getaway/tools/realplay.gd. Only the shot
## is taken over (main's _take_shot would quit after 8 frames).
func _setup_real_run() -> void:
	still = false
	real = true
	Sim.shot_mode = false
	# the real path plays as the game does (no --shot): leaving the scene puts back the game's
	# values, not the shot run's frozen clock
	_saved["shot_mode"] = false
	_saved["frozen"] = false
	var shot := String(opts.get("shot", ""))
	opts.erase("shot")   # main.gd: no _take_shot (it runs after this setup returns)
	# a driver that outlived a scene switch (it waits at the tree's root): the same run, the
	# getaway entered again
	var prev := get_tree().get_first_node_in_group("getaway_realplay")
	if prev != null and is_instance_valid(prev) and prev.has_method("attach"):
		realplay = prev
		prev.attach(self)
		print("[getaway] real-play run: the driver from before the scene switch plays this entry")
		return
	var scr = _load_ok(REALPLAY)
	if scr == null:
		push_error("[getaway] %s does not load: no real-play driver" % REALPLAY)
		return
	realplay = scr.new()
	add_child(realplay)
	realplay.setup(self, shot)
	print("[getaway] real-play run: frame-delta clock, Engine.time_scale %.1f, %d physics ticks/s" % [Engine.time_scale, Engine.physics_ticks_per_second])


func _exit_tree() -> void:
	_lock_scene_keys(false)
	_restore_globals()


## what the scene changed globally (a digit key, the menu or a quit leaves the scene)
func _restore_globals() -> void:
	if _saved.is_empty():
		return
	Sim.frozen = bool(_saved["frozen"])
	Sim.t = float(_saved["sim_t"])
	Sim.shot_mode = bool(_saved["shot_mode"])
	Engine.time_scale = float(_saved["scale"])
	Engine.physics_ticks_per_second = int(_saved["tps"])
	Engine.max_physics_steps_per_frame = int(_saved["steps"])
	Builder.fog_params = _saved["fog"]   # the next scene's look.setup rewrites the fog globals and its own post
	if not bool(_saved["shot_mode"]):
		Input.mouse_mode = int(_saved["mouse"])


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


static func _keycode(name_: String) -> int:
	var n := name_.strip_edges()
	if n.length() > 1:
		n = n.capitalize()
	return int(OS.find_keycode_from_string(n))


## q at the start (and after restart): a still or --gw-q: the given results; live play: every
## event pending, except those that ended before the start time (they count as hits).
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
		else:
			var end := float(qe[3]) if String(qe[1]) == "gate" else float(qe[4])
			if end < t - 1e-6:
				state = "hit"
		out[id] = {"state": state, "grade": 1.0 if state == "hit" else 0.0, "t": float(qe[3])}
	return out


## the set the first frame needs (for --gw-set=auto in a still, and for --gw-prop)
func _first_set() -> String:
	if set_mode == "studio":
		return "studio"
	if not cam_override.is_empty() and _override_set() != "":
		return _override_set()
	return String(shot_at(t)[2])


## the set a --gw-cam override shows: hall -> hall, style / free (world) -> city; win / car / carh
## are relative to the set on screen: "" (the shot's set)
func _override_set() -> String:
	match String(cam_override.get("space", "")):
		"hall": return "hall"
		"world": return "city"
	return ""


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


func t_handover() -> float:
	return float(_tl("T_HANDOVER", INF))


# ---------------------------------------------------------------------------------------------
# car mount, car body, props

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
			set_car_body(standin)


## Register the car's body: a Node3D drawn in the speeder assembly's model space (nose -X,
## origin on the floor line, BODY_PIVOT at the pivot). It hangs under d.car_mount until the
## hand-over, then under the speeder's assembly. A new body replaces the one before (the
## stand-in is hidden, any other is hidden too). Its local transform is kept.
func set_car_body(node: Node3D) -> void:
	if node == null:
		return
	if car_body != null and is_instance_valid(car_body) and car_body != node:
		car_body.visible = false
	car_body = node
	var host: Node3D = car_mount
	if phase in ["grace", "free"] and vehicle != null:
		host = vehicle.assembly
	if node.get_parent() != host:
		if node.get_parent() != null:
			node.reparent(host, false)
		else:
			host.add_child(node)
	node.visible = true
	print("[getaway] car body: %s" % node.get_path())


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
# the speeder (the open world's vehicle and camera), parked and passive until the hand-over

func _setup_vehicle() -> void:
	vehicle = stage.vehicle
	if vehicle == null:
		return
	# the open world's camera rig (openworld/speeder/rig.gd builds the same controller)
	var mouse := Input.mouse_mode
	controller = FlightCam.new()
	controller.name = "SpeederCamera"
	add_child(controller)
	controller.setup(look, cfg, opts)
	Input.mouse_mode = mouse   # its setup captures the mouse: not before the hand-over
	_park_vehicle()


## The speeder hidden, parked at its home berth, nobody on foot, no physics, no input, its
## camera and HUD passive.
func _park_vehicle() -> void:
	if vehicle == null:
		return
	vehicle.set_physics_process(false)
	vehicle.set_process_unhandled_input(false)
	vehicle.reset_at_dock()
	if is_instance_valid(vehicle.pilot):
		vehicle.pilot.hide_pilot()
	vehicle.state = VehicleBase.State.Docked
	vehicle.velocity = Vector3.ZERO
	vehicle.driver.visible = true
	var model := vehicle.assembly.get_node_or_null("Model") as Node3D
	if model != null:
		model.visible = true
	vehicle.visible = false
	if controller != null:
		controller.set_process(false)
		controller.set_process_unhandled_input(false)
		controller.first_person = false
		if controller.hud != null:
			controller.hud.visible = false


## the vehicle exactly on a pivot frame (recon read_vehicles.md section 4 b)
func _place_vehicle(xf: Transform3D) -> void:
	var f := xf.basis.orthonormalized()
	vehicle._flight_frame = f
	vehicle._flight_ready = true
	vehicle.heading = Dynamics.horizontal_heading(f, vehicle.heading)
	vehicle.rotation = Vector3(0.0, vehicle.heading - PI / 2.0, 0.0)
	vehicle.global_position = xf.origin - vehicle.global_basis * BODY_PIVOT
	vehicle.roll.reset(0.0)
	vehicle._visual_bank = 0.0
	vehicle._visual_pitch = -asin(clampf(-f.z.y, -1.0, 1.0))
	vehicle._update_visual(0.0)


## the pivot frame the vehicle has now (world)
func _vehicle_xf() -> Transform3D:
	return Transform3D(vehicle._flight_frame.orthonormalized(), vehicle.to_global(BODY_PIVOT))


static func _limit_index(speed: float) -> int:
	var kmh := speed * 3.6
	for i in VehicleBase.SPEED_LIMITS_KMH.size():
		if float(VehicleBase.SPEED_LIMITS_KMH[i]) >= kmh:
			return i
	return VehicleBase.SPEED_LIMITS_KMH.size() - 1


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
		var early: bool = (scr as GDScript).get_script_constant_map().get("EARLY", false) == true or EARLY_IDS.has(String(id)) or EARLY_IDS.has(p.get_file().get_basename())
		mods.append({"id": String(id), "inst": inst, "path": p, "early": early, "ready": false, "city": false})
		if String(id) == "ui" or p == MODULES["ui"]:
			ui_loaded = true


## Set up the loaded modules that are not set up yet (early_only: only those with
## const EARLY := true, whose setup works while stage.city is null). A Node module joins the tree
## here. A module set up while the city exists gets city_ready(d) right after its setup.
func _setup_modules(early_only: bool) -> void:
	for m in mods:
		if m["ready"] or (early_only and not m["early"]):
			continue
		var inst = m["inst"]
		if inst is Node:
			(inst as Node).name = "mod_" + String(m["id"])
			add_child(inst)
		if inst.has_method("setup"):
			inst.setup(self)
		m["ready"] = true
		setups[m["id"]] = int(setups.get(m["id"], 0)) + 1
		print("[getaway] module %s loaded (%s)%s" % [m["id"], m["path"], " EARLY" if m["early"] else ""])
	if not early_only:
		_city_ready_all()


## city_ready(d) once for every module that is set up, when the city set exists
func _city_ready_all() -> void:
	if stage == null or stage.city == null:
		return
	for m in mods:
		if not m["ready"] or m["city"]:
			continue
		m["city"] = true
		if m["inst"].has_method("city_ready"):
			m["inst"].city_ready(self)


## ids of the modules set up (early: only the EARLY ones)
func _mod_ids(early := false) -> Array:
	return mods.filter(func(x): return x["ready"] and (x["early"] or not early)).map(func(x): return x["id"])


# ---------------------------------------------------------------------------------------------
# the clock

func _process(delta: float) -> void:
	if not _built or live_step > 0.0:
		return   # fixed-step run: _physics_process
	# a still stays at its time: tools/shot.py renders several frames before it saves one.
	# Real play: a long frame (a hitch) moves the scripted clock by at most MAX_DT.
	var hold := _hold
	_hold = false
	_advance(0.0 if (still or hold) else (minf(delta, MAX_DT) if phase == "script" else delta))
	_frame()


func _physics_process(delta: float) -> void:
	if not _built or _halt:
		return
	if live_step > 0.0:
		if _shoot_due():
			return
		_grace_move()
		var t_prev := t
		_advance(live_step)
		_inject_keys(t_prev)
		_frame()
		_ticks += 1
		_film_due = _film_dir != ""
	else:
		_grace_move()
	if _release_pending != "":
		_release(_release_pending)
	if phase == "free" and not physics_live and Engine.get_physics_frames() > _release_frame:
		physics_live = true


## The grace is real motion: the vehicle (its own physics and input still off) slides on with
## the velocity it was handed (move_and_slide: it collides, and get_real_velocity, which the
## speeder's HUD shows, is the true speed). A slide keeps its result.
func _grace_move() -> void:
	if phase != "grace" or vehicle == null or _release_pending != "":
		return
	vehicle.move_and_slide()


## Move the clock by dt: the sequence holds at a pending gate (idle runs instead); after the
## hand-over t runs on.
func _advance(dt: float) -> void:
	_dt = dt
	if dt <= 0.0:
		return
	if phase != "script":
		t += dt
		return
	var t1 := t + dt
	var g: Array = []
	for e in _gates:
		var te: float = e[1]
		if te >= t - 1e-6 and te <= t1 and String((q.get(e[0], {}) as Dictionary).get("state", "")) == "pending":
			if g.is_empty() or te < float(g[1]):
				g = e
	if g.is_empty():
		t = t1
		return
	var reach := maxf(float(g[1]) - t, 0.0)
	var wait := dt - reach
	t = float(g[1])
	idle += wait
	_gate_wait[g[0]] = float(_gate_wait.get(g[0], 0.0)) + wait


## Prompts resolved by the director itself: with --gw-auto, or when no ui module is loaded
## (the scene can never hang): a gate opens after GATE_AUTO s of waiting, a tap still pending
## when its window closes counts as a hit. With the ui module loaded the ui alone resolves them.
func _auto_q() -> void:
	if still or not (auto or not ui_loaded):
		return
	for qe in _tl("QTES", []):
		var id := String(qe[0])
		var e: Dictionary = q.get(id, {})
		if String(e.get("state", "")) != "pending":
			continue
		if String(qe[1]) == "gate":
			if float(_gate_wait.get(id, 0.0)) >= GATE_AUTO - 1e-6:
				q[id] = {"state": "hit", "grade": 1.0, "t": t}
		elif t > float(qe[4]):
			# --gw-auto=miss (tools/movie.py --q all-miss): a tap left alone is a miss (the rough variant)
			var miss := String(opts.get("gw-auto", "")) == "miss"
			q[id] = {"state": "miss" if miss else "hit", "grade": 0.0 if miss else 1.0, "t": float(qe[4])}


## Without the ui module the director also answers the keys (a fresh press of the event's key:
## a gate the clock stands at, a tap inside its window), so a run without the ui stays playable.
func _input(event: InputEvent) -> void:
	if opening != "" and _scene_key(event) and not opts.has("gw-no-keylock"):
		# the opening holds the scene keys (_lock_scene_keys): no switch while it waits at an await
		get_viewport().set_input_as_handled()
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			opening_keys.append([OS.get_keycode_string(k.physical_keycode), opening])
			print("[getaway] opening (%s): key %s held off (no scene switch, no menu until play starts)" % [opening, OS.get_keycode_string(k.physical_keycode)])
		return
	if phase == "grace" and event is InputEventMouseMotion:
		_grace_mouse += (event as InputEventMouseMotion).relative.length()
	if still or ui_loaded or phase != "script":
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var code := int((event as InputEventKey).physical_keycode)
	for qe in _tl("QTES", []):
		var id := String(qe[0])
		if String((q.get(id, {}) as Dictionary).get("state", "")) != "pending" or _keycode(String(qe[2])) != code:
			continue
		var open := false
		if String(qe[1]) == "gate":
			open = absf(t - float(qe[3])) < 1e-4
		else:
			open = t >= float(qe[3]) and t <= float(qe[4])
		if open:
			q[id] = {"state": "hit", "grade": 1.0, "t": t}


func _unhandled_input(event: InputEvent) -> void:
	if not _built or phase == "script" or still:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == RESTART_KEY:
		get_viewport().set_input_as_handled()
		restart(0.0)


## Put everything back and play from screen time p_t (default the start): the hall or the set
## of the shot at p_t shown, the car body back on the mount, the speeder hidden and parked,
## q cleared (events that ended before p_t count as hits), idle 0, Sim.t frozen again.
func restart(p_t := 0.0) -> void:
	restarts += 1
	_reset(p_t)
	print("[getaway] restart at t %.2f" % t)
	events.append("restart")
	if _card != null:
		# real play: the veil softens the jump back to the table (no title), from this frame on
		_veil_t0 = t
		_veil_on = true
		_title_on = false
		_hold = true
	_frame()


## everything back to screen time p_t (restart() and the warm-up)
func _reset(p_t: float) -> void:
	if car_body != null and is_instance_valid(car_body) and car_body.get_parent() != car_mount:
		car_body.reparent(car_mount, false)
		car_body.transform = _body_local
	_park_vehicle()
	phase = "script"
	running = true
	t = p_t
	idle = 0.0
	_gate_wait.clear()
	_ho.clear()
	handover_log.clear()
	_grace_t = 0.0
	_grace_mouse = 0.0
	_release_pending = ""
	physics_live = false
	q = _initial_q()
	Sim.frozen = true
	if not still:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_first = true
	_dt = 0.0
	for m in mods:
		if not m["ready"]:
			continue
		if m["inst"].has_method("restart"):
			m["inst"].restart(self)


# ---------------------------------------------------------------------------------------------
# every frame

func _frame() -> void:
	var us0 := Time.get_ticks_usec()
	var shot_before: String = c.shot
	var set_before: String = stage.shown
	var th := t_handover()
	if still and not _warming:
		if _still_t == INF:
			_still_t = t
		elif t != _still_t:
			print("[getaway] STILL MOVED: a still must stay at t %.4f, the clock is at %.4f (the saved frame is wrong)" % [_still_t, t])
			_still_t = t
	var s: float = clock.s_of(t)
	c.dt = _dt
	c.ds = 0.0 if _first else s - c.s
	c.t = t
	c.s = s
	c.idle = idle
	c.rate = clock.rate_at(t)
	var b := beat_at(t)
	c.beat = String(b[0])
	c.bu = clampf((t - float(b[1])) / maxf(float(b[2]) - float(b[1]), 1e-6), 0.0, 1.0)
	var sh := shot_at(t)
	c.shot = String(sh[0])
	c.st = t - float(sh[1])
	c.su = clampf(c.st / maxf(float(sh[4]) - float(sh[1]), 1e-6), 0.0, 1.0)
	_auto_q()

	# the set on screen
	var want := String(sh[2])
	if phase != "script":
		want = "city"
	if set_mode == "studio":
		want = "studio"
	elif not cam_override.is_empty() and _override_set() != "":
		want = _override_set()
	stage.show_set(want)
	if stage.shown != set_before:
		events.append("set %s>%s %.1fms (colliders %.1fms)" % [set_before, stage.shown, (Time.get_ticks_usec() - us0) * 1e-3, stage.refresh_us * 1e-3])
	if c.shot != shot_before:
		events.append("cut %s" % c.shot)
	c.set_id = stage.shown
	c.hall_xf = stage.hall_xf
	c.win_xf = stage.win_city if c.set_id == "city" else stage.win_hall
	c.q = q
	c.phase = phase
	c.free_flight = phase != "script"

	# ambient time: the hall breathes while a gate waits; the city keeps the story's time (the
	# train on the viaduct is where the timeline wants it at the pull-out, however long the wait)
	if phase == "script":
		Sim.t = float(_tl("SIM_T0", 0.0)) + s + (idle if stage.shown == "hall" else 0.0)
	elif live_step > 0.0:
		Sim.t += _dt   # fixed-step run: Sim stays frozen, the director runs it

	# the car
	if phase in ["grace", "free"]:
		# the vehicle carries the car: in the grace the director slides it on, in free flight its own physics
		c.car = _vehicle_xf()
		c.car_v = vehicle.velocity
		c.car_space = "world"
	elif t >= th - 1e-6:
		var ho := _ho_state()
		var u := t - th
		c.car = Transform3D(ho["xf"].basis, ho["xf"].origin + ho["v"] * u)
		c.car_v = ho["v"]
		c.car_k = ho["k"]
		c.car_space = "world"
	elif path_scr != null:
		var cr: Dictionary = path_scr.car(s, q)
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
	car_pivot.global_transform = c.car
	car_pivot.visible = c.set_id != "studio"

	# the camera of the shot (the speeder's own camera after the hand-over)
	if phase in ["grace", "free"]:
		c.cam = Cam.from_camera(camera)
	else:
		var pose: Dictionary = {}
		if shots_scr != null and t < th - 1e-6:
			pose = shots_scr.pose(c)
		if pose.is_empty():
			pose = Cam.chase(c.car) if t >= th - 1e-6 else Cam.hall(0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0)
		c.cam = Cam.to_world(pose, c.hall_xf, c.win_xf, c.car)

	for m in mods:
		if not m["ready"]:
			continue
		var mu := Time.get_ticks_usec()
		m["inst"].update(c)
		mu = Time.get_ticks_usec() - mu
		if mu > 4000:
			events.append("mod %s %.1fms" % [m["id"], mu * 1e-3])

	if phase in ["script", "ghost"]:
		var final: Dictionary = c.cam
		if phase == "ghost":
			final = Cam.chase(c.car)
		elif t >= th - EASE_IN:
			# the director's own ease into the speeder's chase pose: the hand-over never depends
			# on what shots.gd returns
			final = Cam.ease_mix(Cam.to_world(c.cam, c.hall_xf, c.win_xf, c.car), Cam.chase(c.car), (t - (th - EASE_IN)) / EASE_IN)
		if not cam_override.is_empty():
			final = Cam.to_world(cam_override, c.hall_xf, c.win_xf, c.car)
		elif c.set_id == "studio":
			final = Cam.look(STUDIO_CAM[0], STUDIO_CAM[1], STUDIO_CAM[2], STUDIO_CAM[3])
		Cam.apply(camera, final)
		c.cam = final
		last_cam = final

	if phase == "script" and not still and t >= th - 1e-6:
		_handover()
	elif phase == "grace":
		_grace()

	if _first:
		_first = false
		print("[getaway] t %.3f s %.3f rate %.3f beat %s (%.2f) shot %s (%.2f s) set %s | car %s %s | cam %s" % [
			c.t, c.s, c.rate, c.beat, c.bu, c.shot, c.st, c.set_id, c.car_space,
			str(c.car.origin), Cam.fmt(c.cam)])
	_update_veil()
	frame_us = Time.get_ticks_usec() - us0
	ticked.emit()


## The car at T_HANDOVER from the path (never asked for later times): pivot frame (world) and
## velocity in m per SCREEN second (story velocity times the rate there).
func _ho_state() -> Dictionary:
	if not _ho.is_empty():
		return _ho
	var th := t_handover()
	var sh: float = clock.s_of(th)
	var xf: Transform3D = c.car
	var v := Vector3.ZERO
	var k: Dictionary = {}
	if path_scr != null:
		var cr: Dictionary = path_scr.car(sh, q)
		if not cr.is_empty():
			xf = cr.get("xf", Transform3D.IDENTITY)
			v = cr.get("v", Vector3.ZERO)
			k = cr.get("k", {})
			if String(cr.get("space", "world")) == "hall":
				xf = stage.hall_xf * xf
				v = stage.hall_xf.basis * v
	_ho = {"xf": Transform3D(xf.basis.orthonormalized(), xf.origin), "v": v * clock.rate_at(th), "k": k, "s": sh}
	return _ho


# ---------------------------------------------------------------------------------------------
# the hand-over (DESIGN.md section 4, "The car is one object")

func _handover() -> void:
	running = false
	var ho := _ho_state()
	handover_log = {"t": t, "scripted": last_cam.duplicate(), "v": ho["v"]}
	if vehicle == null:
		phase = "ghost"
		if live_step <= 0.0:
			Sim.frozen = false
		for m in mods:
			if not m["ready"]:
				continue
			if m["inst"].has_method("release"):
				m["inst"].release(self)
		print("[getaway] hand-over at t %.3f: no speeder (no home berth, --gw-city=%s): the car cruises on under Cam.chase" % [t, stage.city_mode])
		return
	phase = "grace"
	var body_before := car_body.global_transform if car_body != null and is_instance_valid(car_body) else Transform3D.IDENTITY
	# the vehicle on the car's pose and velocity, in flight, still without physics
	vehicle.pilot.hide_pilot()
	vehicle.state = VehicleBase.State.Flight
	vehicle.visible = true
	_place_vehicle(c.car)
	# prime the slide: one physics step back, then slid forward onto the pose, so the vehicle's
	# real velocity (the HUD's speed) is the car's from the first frame
	vehicle.velocity = ho["v"]
	# (move_and_slide steps by the process delta outside a physics frame: real play hands over in _process)
	var step := get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time()
	vehicle.global_position -= (ho["v"] as Vector3) * step
	vehicle.move_and_slide()
	vehicle.velocity = ho["v"]
	vehicle.speed_limit_index = _limit_index((ho["v"] as Vector3).length())
	# the car body: from the car mount to the speeder's assembly (the same model space)
	var model := vehicle.assembly.get_node_or_null("Model") as Node3D
	if model != null:
		model.visible = false
	vehicle.driver.visible = true
	if car_body != null and is_instance_valid(car_body):
		_body_local = car_body.transform
		handover_log["mount_vs_assembly"] = _xf_diff(car_mount.global_transform, vehicle.assembly.global_transform)
		car_body.reparent(vehicle.assembly, true)
		handover_log["body"] = _xf_diff(body_before, car_body.global_transform)
	# the open world: flight colliders, mouse, the speeder's camera and HUD
	# the flight colliders follow the city's visibility since the cut (stage.show_set): refreshed
	# here only if that did not happen (a long frame at the hand-over is not hidden by a cut)
	if stage.colliders_for != "city":
		stage.refresh_colliders()
	events.append("handover (colliders %s)" % ("refreshed %.1fms" % (stage.refresh_us * 1e-3) if stage.colliders_for != "city" else "live since the cut"))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if live_step <= 0.0:
		Sim.frozen = false
	vehicle.set_process_unhandled_input(true)
	controller.set_process(true)
	controller.set_process_unhandled_input(true)
	if controller.hud != null:
		controller.hud.visible = not opts.has("no-hud")
	controller._update_view(0.0, true)
	# its HUD's first frame: set_process(true) inside this frame starts its _process only with the
	# next one, so the HUD would show its stale text (0 km/h) for one frame
	controller._update_hud()
	events.append("hud on")
	handover_log["speeder"] = Cam.from_camera(camera)
	handover_log["cam"] = Cam.diff(handover_log["scripted"], handover_log["speeder"])
	_grace_t = 0.0
	_grace_mouse = 0.0
	_stale_space = Input.is_physical_key_pressed(KEY_SPACE)
	for m in mods:
		if not m["ready"]:
			continue
		if m["inst"].has_method("release"):
			m["inst"].release(self)
	print("[getaway] hand-over at t %.3f: v %.1f m/s, limit %d km/h | camera jump %s | body %s | mount vs assembly %s" % [
		t, (ho["v"] as Vector3).length(), int(vehicle.speed_limit_kmh()), handover_log["cam"],
		handover_log.get("body", {}), handover_log.get("mount_vs_assembly", {})])


## {pos (m), ang (deg)} between two transforms
static func _xf_diff(a: Transform3D, b: Transform3D) -> Dictionary:
	var qa := Quaternion(a.basis.orthonormalized())
	var qb := Quaternion(b.basis.orthonormalized())
	return {"pos": a.origin.distance_to(b.origin), "ang": rad_to_deg(qa.angle_to(qb))}


## The grace: the vehicle carried straight on (closed form from the hand-over pose and
## velocity) until the first flight key or a clear mouse motion, at most GRACE_MAX s.
## A Space already held at the hand-over does not end it (Space brakes).
func _grace() -> void:
	if vehicle.state != VehicleBase.State.Flight:
		phase = "free"   # the player chose otherwise (R: back to the berth)
		print("[getaway] grace ended: the speeder left flight (state %d)" % vehicle.state)
		return
	_grace_t = t - t_handover()
	if _release_pending != "":
		return
	if not Input.is_physical_key_pressed(KEY_SPACE):
		_stale_space = false
	var why := ""
	for k in FLIGHT_KEYS:
		if Input.is_physical_key_pressed(k) and not (k == KEY_SPACE and _stale_space):
			why = OS.get_keycode_string(k)
			break
	if why == "" and _grace_mouse >= GRACE_MOUSE_PX:
		why = "mouse"
	if why == "" and _grace_t >= GRACE_MAX - 1e-6:
		why = "time"
	if why != "":
		_release_pending = why   # the next physics step (_physics_process) releases it


## The speeder's own physics and input take over (recon read_vehicles.md section 4 c).
func _release(why: String) -> void:
	var f: Basis = vehicle._flight_frame
	vehicle._visual_pitch = -asin(clampf(-f.z.y, -1.0, 1.0))
	vehicle.reset_attitude()
	vehicle._flight_frame = f
	vehicle._flight_ready = true
	var e := f.get_euler()
	vehicle.aim_yaw = e.y
	vehicle.aim_pitch = e.x
	var v: Vector3 = vehicle.velocity   # what the grace's slide left it (no jump)
	vehicle.velocity = v
	vehicle.speed_limit_index = _limit_index(v.length())
	vehicle._steering_idle = 0.0   # the 0.65 s before self-righting starts
	vehicle.set_physics_process(true)
	phase = "free"
	physics_live = false
	_release_pending = ""
	_release_frame = Engine.get_physics_frames()
	handover_log["release"] = {"t": t, "why": why, "grace": _grace_t}
	events.append("release %s" % why)
	print("[getaway] free flight at t %.3f after %.2f s of grace (%s)" % [t, _grace_t, why])


# ---------------------------------------------------------------------------------------------
# fixed-step runs: synthetic keys and the shots

func _inject_keys(t_prev: float) -> void:
	for k in _keys:
		if int(k[3]) == 0 and t >= float(k[1]) - 1e-6:
			_key_event(int(k[0]), true)
			k[3] = 1
		if int(k[3]) == 1 and t >= float(k[2]) - 1e-6:
			_key_event(int(k[0]), false)
			k[3] = 2


static func _key_event(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## true while a shot is being taken (the clock and the vehicle stand still for it)
func _shoot_due() -> bool:
	if _shot_path == "":
		return false
	if _film_dir != "":
		if _film_due:
			_film_due = false
			_film_n += 1
			_snap(_film_dir.path_join("f_%05d.jpg" % _film_n), false, true)
			return true
		if t >= _film_end - 1e-6:
			print("[getaway] film: %d frames, the last at t %.4f (idle %.2f, phase %s)" % [_film_n, t, idle, phase])
			_snap(_shot_path, true)
			return true
		return false
	for sn in _snaps:
		if not sn[2] and t >= float(sn[0]) - 1e-6:
			sn[2] = true
			_snap(String(sn[1]), false)
			return true
	if selftest == null and _live_frames >= 0 and _ticks >= _live_frames:
		for sn in _snaps:
			if not sn[2]:
				return false
		_snap(_shot_path, true)
		return true
	return false


func _snap(p: String, quit_after: bool, jpg := false) -> void:
	_halt = true
	var vphys: bool = vehicle != null and vehicle.is_physics_processing()
	if vphys:
		vehicle.set_physics_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if jpg:
		var jerr := img.save_jpg(p, _film_q)
		# one line per film frame: tools/movie.py reads the frame's t from it
		print("FILM %05d t %.4f s %.4f idle %.3f phase %s shot %s err %d" % [_film_n, t, c.s, idle, phase, c.shot, jerr])
	else:
		var err := img.save_png(p)
		print("SHOT_SAVED %s %dx%d err=%d (live t %.4f, tick %d, phase %s, idle %.2f)" % [p, img.get_width(), img.get_height(), err, t, _ticks, phase, idle])
	if quit_after:
		_restore_globals()
		get_tree().quit()
		return
	if vphys:
		vehicle.set_physics_process(true)
	_halt = false


## the self-test's end: save the last frame (tools/shot.py wants a PNG) and quit with code
func finish(code: int) -> void:
	_halt = true
	if vehicle != null:
		vehicle.set_physics_process(false)
	if _shot_path != "":
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
	_restore_globals()
	get_tree().quit(code)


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
