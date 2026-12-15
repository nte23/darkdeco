extends Node3D
## Entry point. Loads the active scene's config, then builds its look, static world and actors.
## Scenes (SCENES below; config format: docs/SCENES.md) switch with the scene menu (M, every
## scene: scripts/scene_menu.gd), the digit keys 1-3, 7 and 8 (SCENE_KEYS) or through portals (walk into a
## doorway); a switch reloads this node with Sim.scene changed.
##
## Command line (after `--`):
##   --scene=NAME         scene to start in (a SCENES key; default openworld)
##   --desktop            Mac starter: Lantern Quarter and three study rooms on 1-4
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
##   --menu               start with the scene menu open (for a shot)
##   --menu-selftest      drive the scene menu with synthetic input and print PASS / FAIL lines
##
## Keys in game: WASD / arrows move the walker, Shift runs, the mouse position leans the camera
## (parallax), mouse wheel (or +/-) zooms in on the walker, middle mouse resets the zoom,
## M scene menu (every scene; Esc closes it), 1-3, 7 and 8 switch scene (SCENE_KEYS), F1 split-screen compare with the concept art (move the mouse), F2
## crossfade compare, F12 screenshot, Esc quit. The camera trails the walker (camera_rig.gd).

const Look = preload("res://scripts/look.gd")
const World = preload("res://scripts/world.gd")
const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")

const SCENES := {
	"lantern": "res://lantern/scene.gd",
	"vale": "res://vale/scene.gd",
	"city": "res://scripts/scenes/city.gd",
	"speeder": "res://speeder/scene.gd",
	"pier": "res://speeder/pier/scene.gd",
	"coachwork": "res://speeder/variants/scene.gd",
	"cornertest_b": "res://cornertest_b/junction/scene.gd",
	"rooftops": "res://rooftops/scene.gd",
	"undercity": "res://undercity/scene.gd",
	"interior": "res://interior/scene.gd",
	"casino": "res://casino/scene.gd",
	"casino_exterior": "res://casino_exterior/scene.gd",
	"casino_study": "res://casino_study/scene.gd",
	"charsheet": "res://charsheet/scene.gd",   ## dev: the figure's character sheet (no key)
	"cornertest": "res://cornertest/scene.gd",   ## throwaway test: scene 1 with a travelling camera (key 6)
	"openworld": "res://openworld/scene.gd",   ## the open city at true scale (key 7, the default)
	"lineup": "res://lineup/scene.gd",   ## every hand-built single building in one row, free fly (key 2)
	"tower": "res://tower/scene.gd",   ## WIP: one building, the casino tower, free fly (menu, no key)
	"police": "res://police/scene.gd",   ## WIP: one building, the police headquarters CENTRAL (menu, no key)
	"press": "res://press/scene.gd",   ## WIP: one building, the newspaper house, free fly (menu, no key)
	"blank": "res://blank/scene.gd",   ## template: an empty building to copy (menu, no key)
	"hotel": "res://hotel/scene.gd",   ## WIP: one building, a grand hotel (menu, no key)
	"opera": "res://opera/scene.gd",   ## WIP: one building, an opera house (menu, no key)
	"exchange": "res://exchange/scene.gd",   ## WIP: one building, a stock exchange (menu, no key)
	"auction": "res://auction/scene.gd",   ## WIP: one building, an auction house and jeweller (menu, no key)
	"club": "res://club/scene.gd",   ## WIP: one building, a members' club (menu, no key)
	"apartments": "res://apartments/scene.gd",   ## WIP: one building, an apartment house (menu, no key)
	"footbench": "res://foot/bench/scene.gd",   ## the foot kit's bench: three plain hosts under the city fog (menu, no key)
	"bank": "res://bank/scene.gd",   ## AUREL RESERVE
	"templebank": "res://templebank/scene.gd",
	"valmont": "res://valmont/scene.gd",   ## WIP: one building, VALMONT, a billionaire's party tower, free fly (menu, no key)
	"seraphine": "res://seraphine/scene.gd",
	"lysandre": "res://lysandre/scene.gd",   ## private residences and sky salon
	"plaza": "res://plaza/scene.gd",   ## WIP: THE PLAZA in lot E3 (a square at L2, a flight garage whose roof at L4 is the casino's and VALMONT's flight deck), free fly (menu, no key)
	"backdrop": "res://backdrop/scene.gd",   ## the lineup of five plain background buildings, free fly (menu, no key)
	"station": "res://station/scene.gd",   ## WIP: a broad department store (MERIDIAN) with a train station at its foot, free fly (menu, no key)
	"powerplant": "res://powerplant/scene.gd",   ## WIP: the power plant, a megastructure on the outskirts, free fly (menu, no key)
	"mailyard": "res://mailyard/scene.gd",   ## WIP: the Mail Yard, the air-mail complex outside the city (hall, air yard, sheds, HQ, tube exchange), free fly (menu, no key)
	"station_hall": "res://station_hall/scene.gd",   ## WIP: inside STATION WEST, walkable, a rail camera (menu, no key)
	"gardens": "res://gardens/scene.gd",   ## WIP: THE GARDENS, a stepped garden mountain off the grid (stand-in massing), free fly (menu, no key)
	"gardens_lab": "res://gardens/lab/scene.gd",   ## dev, temporary: technique tests for THE GARDENS (menu, no key)
	"getaway": "res://getaway/scene.gd",
}
const SCENE_KEYS := ["lantern", "lineup", "getaway", "", "", "", "openworld", "pier"]
## The scene menu (scripts/scene_menu.gd): its headings, and per scene [group, one-line description].
## A scene of SCENES missing here still appears, under "Other", with its config TITLE only.
const SCENE_GROUPS := [["game", "The game"], ["world", "The open world and its buildings"], ["dev", "Tests and dev"]]
const SCENE_INFO := {
	"lantern": ["world", "Café Lune, the Courier and the casino · short walks and free flight"],
	"city": ["game", "The concept vignette: walkways, the viaduct, the shop"],
	"rooftops": ["game", "The snowy high levels, a skywalk under the red sky"],
	"undercity": ["game", "The snowy street at the canyon bottom, a kiosk"],
	"interior": ["game", "A Hopper-style room through a doorway: the murder"],
	"casino": ["game", "The grand hall and the poker table, a rail camera"],
	"station_hall": ["game", "Inside STATION WEST: platforms, trains, a rail camera"],
	"openworld": ["world", "Start beside the speeder at MERIDIAN; fly, dock and explore on foot"],
	"lineup": ["world", "Every building in one row; N and P step from one to the next"],
	"tower": ["world", "The casino tower alone, crown to ground, free fly"],
	"casino_exterior": ["world", "Orbit the casino exterior and inspect both entrances"],
	"casino_study": ["world", "Fly around the guest arch, service doors and sunburst crown"],
	"police": ["world", "CENTRAL: the police headquarters, watch head to cell block"],
	"press": ["world", "THE COURIER, the newspaper house, free fly"],
	"blank": ["world", "An empty building: the template to copy"],
	"hotel": ["world", "The grand hotel, free fly"],
	"opera": ["world", "The opera house, free fly"],
	"exchange": ["world", "The stock exchange, free fly"],
	"auction": ["world", "The auction house and jeweller, free fly"],
	"club": ["world", "The members' club, free fly"],
	"apartments": ["world", "The apartment house, free fly"],
	"footbench": ["world", "The foot kit's bench: lower levels on three plain hosts"],
	"bank": ["world", "AUREL RESERVE: rooftop temple, terraces and an air dock"],
	"templebank": ["world", "AUREL BANK, shopping galleries and a garden temple"],
	"vale": ["world", "A collector's skyscraper with a reception on the terraces"],
	"valmont": ["world", "VALMONT, a billionaire's party tower, free fly"],
	"seraphine": ["world", "Private residences with a sky salon and a suspended jewel"],
	"lysandre": ["world", "LYSANDRE, private residences beneath a suspended sky salon"],
	"plaza": ["world", "THE PLAZA: a square at station level and the shared flight deck above it, free fly"],
	"backdrop": ["world", "Five plain background buildings in a row, free fly"],
	"station": ["world", "MERIDIAN: a department store, a train station at its foot"],
	"powerplant": ["world", "The power plant: a megastructure on the outskirts"],
	"mailyard": ["world", "The Mail Yard: the air-mail complex outside the city, free fly"],
	"gardens": ["world", "THE GARDENS: a stepped garden mountain (stand-in), free fly"],
	"cornertest": ["dev", "Scene 1 as closed solids, a travelling camera"],
	"cornertest_b": ["dev", "Spike: the junction as solids, a hand-over camera"],
	"charsheet": ["dev", "The detective's character sheet"],
	"speeder": ["dev", "Fly the speeder, dock at the test jetty and walk on the platform"],
	"pier": ["dev", "Walk between three speeders or press P on the pier for all 13"],
	"coachwork": ["dev", "Compare 13 speeders with J / K and fly them with Enter"],
	"gardens_lab": ["dev", "Temporary: technique tests for THE GARDENS (plants, glass)"],
	"getaway": ["game", "The prize car: out of the hall, through the window, down the tower"],
}
## Only the desktop starter uses this selection. The full registry stays available to
## the shared project, scene tools and the other launchers.
const DESKTOP := {
	"lantern": ["LANTERN QUARTER", "Café Lune  ·  G Stadtplan  ·  K Freie Kamera"],
	"pier": ["AUTO-TESTSTEG", "13 Speeder  ·  F Einsteigen  ·  R Zurück zum Steg"],
	"charsheet": ["CHARACTER DESIGN", "Detektiv und acht NPCs  ·  N / P Einzelfigur"],
	"lineup": ["GEBÄUDESTUDIEN", "Drei Wohnhäuser und ein Funkhaus  ·  N / P Auswahl"],
}
var scenes := SCENES
var scene_keys := SCENE_KEYS

const SceneMenu = preload("res://scripts/scene_menu.gd")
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
var menu: CanvasLayer   ## scripts/scene_menu.gd
var switch_log = null   ## menu selftest: an Array here records switch requests instead of switching


func _ready() -> void:
	opts = _parse_args()
	var start := "openworld"
	if opts.has("desktop"):
		start = "lantern"
		scene_keys = DESKTOP.keys()
		scenes = {}
		for id in scene_keys:
			scenes[id] = SCENES[id]
		opts["pier-fleet"] = "1"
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
		Sim.scene = String(opts.get("scene", start))
		Sim.spawn = String(opts.get("spawn", ""))
	if not scenes.has(Sim.scene) or not FileAccess.file_exists(scenes[Sim.scene]):
		if opts.has("desktop"):
			Sim.scene = start
			Sim.spawn = ""
		else:
			push_error("[main] unknown scene '%s' - using city" % Sim.scene)
			Sim.scene = "city"
	cfg = load(scenes[Sim.scene])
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
	menu = SceneMenu.new()
	add_child(menu)
	menu.setup(self, opts)
	if opts.has("shot"):
		_take_shot.call_deferred()
	else:
		get_tree().create_timer(0.75).timeout.connect(func(): _portals_armed = true)
		if opts.has("auto-switch") and not arrived:   # debug: test a scene switch
			get_tree().create_timer(1.0).timeout.connect(func(): switch_scene(String(opts["auto-switch"])))


## Load another scene (fade out, reload this node). The walker arrives at its SPAWNS[spawn].
func switch_scene(to: String, spawn: String = "") -> void:
	if switch_log != null:
		switch_log.append(to)
		return
	if _switching or not scenes.has(to):
		return
	_switching = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	if opts.has("desktop") and not Sim.shot_mode:
		var title := Label.new()
		title.text = "%s     ·     wird geladen …" % DESKTOP[to][0]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.modulate = Color("#f2a04e00")
		_fade.add_child(title)
		title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tw.parallel().tween_property(title, "modulate:a", 1.0, FADE_TIME)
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
		if k >= 0 and k < scene_keys.size() and scenes.has(scene_keys[k]) and scene_keys[k] != Sim.scene:
			switch_scene(scene_keys[k])


func _take_shot() -> void:
	var frames := int(opts.get("shot-frames", "8"))
	for i in frames:
		if not is_inside_tree():
			return   # the scene was switched meanwhile (--menu-selftest, --auto-switch): the new one shoots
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
