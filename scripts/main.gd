extends Node3D
## Entry point. Loads the active scene's config, then builds its look, static world and actors.
## Scenes (SCENES below; config format: docs/SCENES.md) switch with keys 1 / 2 or through
## portals (walk into a doorway); a switch reloads this node with Sim.scene changed.
##
## Command line (after `--`):
##   --scene=NAME         scene to start in (city, rooftops, undercity; default city)
##   --spawn=NAME         start the walker at that spawn point of the scene
##   --shot=PATH          render a screenshot to PATH (PNG) and quit
##   --shot-time=T        simulation time to freeze at for the shot (default 0 = concept pose)
##   --shot-frames=N      frames to wait before capturing (default 8)
##   --size=WxH           force the window size for the shot (default 1672x941)
##   --only=a,b           build only these regions      --hide=a,b   skip these regions
##   --no-actors          do not spawn actors
##   --zoom=Z             start zoomed in on the player (1 = full frame, max 5)
##   --cam-shift=x,y,z    debug: offset the camera (keeps the lens)
##   --cam=x,y,z,yaw,pitch[,vfov]  debug: free perspective camera
##   --gap-color[=#hex]   debug: magenta (or the given) background, so holes in the world stand out
##   --auto-switch=NAME   debug: switch to that scene 1 s after start
##
## Keys in game: WASD / arrows move the walker, Shift runs, the mouse position leans the camera
## (parallax), mouse wheel (or +/-) zooms in on the walker, middle mouse resets the zoom,
## 1 / 2 switch scene, F1 split-screen compare with the concept art (move the mouse), F2
## crossfade compare, F12 screenshot, Esc quit. The camera trails the walker (camera_rig.gd).

const Look = preload("res://scripts/look.gd")
const World = preload("res://scripts/world.gd")
const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")

const SCENES := {
	"city": "res://scripts/scenes/city.gd",
	"cornertest_b": "res://cornertest_b/junction/scene.gd",
	"rooftops": "res://rooftops/scene.gd",
	"undercity": "res://undercity/scene.gd",
	"interior": "res://interior/scene.gd",
	"casino": "res://casino/scene.gd",
	"charsheet": "res://charsheet/scene.gd",   ## dev: the figure's character sheet (no key)
	"cornertest": "res://cornertest/scene.gd",   ## throwaway test: scene 1 with a travelling camera (key 6)
	"openworld": "res://openworld/scene.gd",   ## the open city at true scale, free fly (key 7)
	"tower": "res://tower/scene.gd",   ## WIP: one building, the casino tower, free fly (key 8)
	"press": "res://press/scene.gd",   ## WIP: one building, the newspaper house, free fly (key 9)
	"blank": "res://blank/scene.gd",   ## casino exterior design study (no key: --scene=blank)
}
const SCENE_KEYS := ["city", "rooftops", "undercity", "interior", "casino", "cornertest", "openworld", "tower", "press"]   ## keys 1, 2, ...
const FADE_TIME := 0.45

var opts: Dictionary = {}
var cfg: GDScript
var look: Look
var world: World
var actors: Node
var rig: Node   ## scripts/camera_rig.gd (follow drift, mouse parallax, zoom)
var _fade: ColorRect
var _switching := false
var _portals_armed := false


func _ready() -> void:
	opts = _parse_args()
	_setup_input()
	if opts.has("shot"):
		Sim.shot_mode = true
		Sim.frozen = true
		Sim.t = float(opts.get("shot-time", "0"))
		var sz: String = opts.get("size", "1672x941")
		var parts := sz.split("x")
		if parts.size() == 2:
			get_window().size = Vector2i(int(parts[0]), int(parts[1]))
	var arrived := Sim.scene != ""
	if Sim.scene == "":
		Sim.scene = String(opts.get("scene", "city"))
		Sim.spawn = String(opts.get("spawn", ""))
	if not SCENES.has(Sim.scene) or not FileAccess.file_exists(SCENES[Sim.scene]):
		push_error("[main] unknown scene '%s' - using city" % Sim.scene)
		Sim.scene = "city"
	cfg = load(SCENES[Sim.scene])
	print("[main] scene ", Sim.scene)

	look = Look.new()
	look.name = "Look"
	add_child(look)
	look.setup(self, load(cfg.LOOK), cfg.CONCEPT)
	if opts.has("gap-color"):
		var gc := String(opts["gap-color"])
		look.env.background_color = Color(1, 0, 1) if gc == "1" else Color(gc)

	world = World.new()
	world.name = "World"
	add_child(world)
	world.build(opts, cfg)

	if not opts.has("no-actors"):
		var scr = load("res://scripts/actors/actors.gd")
		if scr != null and scr.can_instantiate():
			actors = scr.new()
			actors.name = "Actors"
			add_child(actors)
			actors.setup(world, opts, cfg)
		else:
			push_error("[main] actors.gd failed to load")
	_place_player_at_spawn()
	_make_portals()

	if opts.has("cam"):
		var c: PackedFloat64Array = PackedFloat64Array(Array(String(opts["cam"]).split(",")).map(func(s): return float(s)))
		look.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		look.camera.fov = c[5] if c.size() > 5 else 55.0
		look.camera.position = Vector3(c[0], c[1], c[2])
		look.camera.rotation = Vector3(deg_to_rad(c[4]), deg_to_rad(c[3]), 0.0)
	else:
		# a scene may bring its own camera rig (config CAMERA_RIG; the casino's rail camera)
		var rig_path := "res://scripts/camera_rig.gd"
		if cfg.get_script_constant_map().has("CAMERA_RIG"):
			rig_path = String(cfg.CAMERA_RIG)
		rig = load(rig_path).new()
		rig.name = "CameraRig"
		add_child(rig)
		rig.setup(look, cfg, opts)

	_make_fade(arrived and not Sim.shot_mode)
	if opts.has("shot"):
		_take_shot.call_deferred()
	else:
		get_tree().create_timer(0.75).timeout.connect(func(): _portals_armed = true)
		if opts.has("auto-switch") and not arrived:   # debug: test a scene switch
			get_tree().create_timer(1.0).timeout.connect(func(): switch_scene(String(opts["auto-switch"])))


## Load another scene (fade out, reload this node). The walker arrives at its SPAWNS[spawn].
func switch_scene(to: String, spawn: String = "") -> void:
	if _switching or not SCENES.has(to):
		return
	_switching = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	await tw.finished
	Sim.scene = to
	Sim.spawn = spawn
	get_tree().reload_current_scene()


func _make_fade(fade_in: bool) -> void:
	var layer := CanvasLayer.new()
	layer.name = "Fade"
	layer.layer = 110
	add_child(layer)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0, 0, 0, 1.0 if fade_in else 0.0)
	layer.add_child(_fade)
	if fade_in:
		create_tween().tween_property(_fade, "color:a", 0.0, FADE_TIME * 1.4)


func _place_player_at_spawn() -> void:
	if Sim.spawn == "" or not cfg.SPAWNS.has(Sim.spawn):
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var sp: Dictionary = cfg.SPAWNS[Sim.spawn]
	pl.global_position = sp["pos"]
	if "yaw" in pl and sp.has("yaw"):
		pl.yaw = float(sp["yaw"])
	if pl.has_method("_apply_pose"):
		pl._apply_pose()


func _make_portals() -> void:
	for p in cfg.PORTALS:
		var area := Area3D.new()
		area.name = "Portal_" + String(p["to"])
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = p["size"]
		cs.shape = box
		area.add_child(cs)
		area.position = p["center"]
		add_child(area)
		var to: String = p["to"]
		var spawn: String = p.get("spawn", "")
		area.body_entered.connect(func(body: Node3D) -> void:
			if _portals_armed and not Sim.shot_mode and body.is_in_group("player"):
				switch_scene(to, spawn))


func _process(delta: float) -> void:
	if not Sim.frozen:
		Sim.t += delta
	if look and look.compare_mode != 0:
		var vp := get_viewport()
		var m := vp.get_mouse_position() / Vector2(vp.get_visible_rect().size)
		look.update_compare(m)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("compare_split"):
		look.set_compare_mode(0 if look.compare_mode == 1 else 1)
	elif event.is_action_pressed("compare_fade"):
		look.set_compare_mode(0 if look.compare_mode == 2 else 2)
	elif event.is_action_pressed("screenshot"):
		var dir := "user://screenshots"
		DirAccess.make_dir_recursive_absolute(dir)
		var path := "%s/shot_%d.png" % [dir, Time.get_unix_time_from_system()]
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", ProjectSettings.globalize_path(path))
	elif event.is_action_pressed("quit"):
		get_tree().quit()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode - KEY_1
		if k >= 0 and k < SCENE_KEYS.size() and SCENE_KEYS[k] != Sim.scene:
			switch_scene(SCENE_KEYS[k])


func _take_shot() -> void:
	var frames := int(opts.get("shot-frames", "8"))
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path: String = opts["shot"]
	var err := img.save_png(path)
	print("SHOT_SAVED %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])
	print("[main] camera offset %s" % str(look.camera.position - Builder.CAM))
	get_tree().quit()


func _parse_args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			d[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return d


func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"run": [KEY_SHIFT],
		"compare_split": [KEY_F1],
		"compare_fade": [KEY_F2],
		"screenshot": [KEY_F12],
		"quit": [KEY_ESCAPE],
	}
	for action in binds:
		if InputMap.has_action(action):
			continue   # already bound (scene reload)
		InputMap.add_action(action)
		for k in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
