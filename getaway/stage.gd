extends Node3D
## The SETS of the getaway (getaway/DESIGN.md section 4) and what is shown. Created by
## getaway/director.gd as its child "Stage"; the director decides which sets are built
## (--gw-set) and calls show_set() whenever the shot's set changes.
##
##   hall    the casino's regions (casino/scene.gd REGIONS without "nav") built under ONE node,
##           hall/regions, as its DIRECT children (casino/actors/reflection.gd _hide_floor_paint
##           walks them), then the getaway's own hall regions (getaway/hall/*.gd, func build(b),
##           sorted by file name, same node), then the casino actors the sequence needs under
##           hall/actors: people (the gambler, the two far watchers, and the detective, made
##           inert: out of group "player", no input, no physics), players (the five seated
##           players) and reflection (the mirror floor). NOT built: seat (it takes the player and
##           listens to the mouse) and foreground (a stage flat for the casino's table camera only).
##           The node "hall" carries hall_xf (identity: the hall stands at the world origin).
##   city    the open world: CityGen (openworld/gen/city_gen.gd) under "city", with the
##           getaway's options: --gw-city=full|lite|flight|tower, the live building watch off, the
##           lot labels off (unless --ow-labels is given). build_open_world() then builds what
##           openworld/scene.gd lists as ACTORS (figures, speeder) under "city/actors", the way
##           scripts/actors/actors.gd does (named capitalized, added, setup(world, opts)), so that
##           after the hand-over the open world plays as --scene=openworld gives it. The speeder's
##           berths come from the plans (its home berth is MERIDIAN's forecourt, lot F4, also when
##           the store itself is not built, --gw-city=tower); --gw-city=flight is tower + MERIDIAN.
##   studio  an empty dark stage for sheets: a floor and a back wall in the hall's palette, no
##           fog, at the world origin (x -20..20, z -14..20). Built only on request.
## fx_hall (under hall: hall-local) and fx_world (world space, always shown) are for modules'
## moving things.
##
## show_set(name): that set's node visible and the others hidden, fog globals, background and
## post values of that set, the mirror floor's viewports and gloss on only for the hall, in one
## call (one frame). (Not called show(): Node3D.show() exists.)

const Builder = preload("res://scripts/builder.gd")
const K = preload("res://casino/regions/kit.gd")
const CasinoScene = preload("res://casino/scene.gd")
const CasinoLook = preload("res://casino/look_params.gd")
const OWLook = preload("res://openworld/look_params.gd")
const Haze = preload("res://openworld/gen/haze.gd")
const Plan = preload("res://openworld/plan.gd")
const CityGen = preload("res://openworld/gen/city_gen.gd")
const Shim = preload("res://openworld/lots/kreuzung/world_shim.gd")

const HALL_DIR := "res://getaway/hall/"
const HALL_SKIP := ["nav"]                             ## casino regions not built (colliders)
const HALL_ACTORS := ["people", "players", "reflection"]
const STUDIO_BG := "#0b1014"

## the window frame (getaway/DESIGN.md section 4): origin on the glass at the middle of the
## window's foot line, +Y up, -Z the way the car goes OUT
const WIN_HALL_LOCAL := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -165.0))
const WIN_CITY := Transform3D(Basis(Vector3.UP, PI), Vector3(-75.0, 480.0, -76.94))

## --gw-city: buildings switched off (openworld/lots/handbuilt.gd BUILDINGS names; dropin = the Kreuzung)
const CITY_MODES := {
	"full": [],
	"lite": ["police", "mailyard"],
	"flight": ["press", "valmont", "plaza", "police", "mailyard", "dropin"],   ## tower + MERIDIAN (the speeder's home berth)
	"tower": ["press", "store", "valmont", "plaza", "police", "mailyard", "dropin"],
}
## openworld/scene.gd ACTOR_DIR / ACTORS: the open world's own actors, built into the city set
const OW_SCENE := "res://openworld/scene.gd"

var world          ## scripts/world.gd (main's World: mats, registry, new_builder)
var look           ## scripts/look.gd
var opts: Dictionary = {}

var hall: Node3D
var hall_regions: Node3D     ## world_shim: the casino regions as direct children
var hall_actors: Node3D
var fx_hall: Node3D
var city: Node3D
var citygen: Node3D
var studio: Node3D
var fx_world: Node3D
var props: Node3D            ## --gw-prop nodes in world space (props of the city)

var hall_xf := Transform3D.IDENTITY
var hall_mode := "origin"
var win_hall := WIN_HALL_LOCAL
var win_city := WIN_CITY
var shown := ""
var city_mode := ""
var reflection: Node
var hall_people: Node
var timings: Dictionary = {}
var city_opts: Dictionary = {}   ## the options CityGen and the open world's actors were built with
var ow_actors: Node3D            ## city/actors: openworld/scene.gd ACTORS (figures, speeder)
var vehicle                      ## the speeder (WorldSpeeder), or null
var collision                    ## openworld/speeder/collisions.gd (the flight colliders), or null
var refresh_us := 0              ## what the last refresh_colliders() cost, microseconds
var colliders_for := ""          ## the set shown when the flight colliders were last refreshed
var built: Dictionary = {}       ## set -> how often it was built (once)
var _labels_before = null        ## Plan.tune["labels"] before the city switched the lot labels off (static: put back on exit)


func _exit_tree() -> void:
	# Plan.tune is static: the open world played after the getaway keeps its own lot labels
	if _labels_before != null:
		Plan.tune["labels"] = _labels_before
		_labels_before = null


func setup(p_world, p_look, p_opts: Dictionary) -> void:
	name = "Stage"
	world = p_world
	look = p_look
	opts = p_opts
	fx_world = Node3D.new()
	fx_world.name = "fx_world"
	add_child(fx_world)
	props = Node3D.new()
	props.name = "props_world"
	add_child(props)


func has_set(set_name: String) -> bool:
	match set_name:
		"hall": return hall != null
		"city": return city != null
		"studio": return studio != null
	return false


# ---------------------------------------------------------------------------------------------
# hall

func build_hall() -> void:
	if hall != null:
		return
	var t0 := Time.get_ticks_msec()
	hall = Node3D.new()
	hall.name = "hall"
	add_child(hall)
	hall_regions = Shim.new()
	hall_regions.name = "regions"
	hall_regions.mats = world.mats
	hall.add_child(hall_regions)
	hall_actors = Node3D.new()
	hall_actors.name = "actors"
	hall.add_child(hall_actors)
	fx_hall = Node3D.new()
	fx_hall.name = "fx_hall"
	hall.add_child(fx_hall)

	var saved: Dictionary = Builder.fog_params
	Builder.fog_params = CasinoLook.FOG
	# --only / --hide as scripts/world.gd honours them (the casino's names, e.g. "backstop", and
	# the getaway's own hall regions as "gw_<file>" or "<file>"); an optional casino region
	# (OPTIONAL_REGIONS) is built only when --only names it
	var only := _arg_list("only")
	var hide := _arg_list("hide")
	var casino_order: Array = CasinoScene.REGIONS.duplicate()
	for r in CasinoScene.OPTIONAL_REGIONS:
		if only.has(r):
			casino_order.append(r)
	var skipped: Array = []
	for r in casino_order:
		if HALL_SKIP.has(r):
			continue
		if (not only.is_empty() and not only.has(r)) or hide.has(r):
			skipped.append(r)
			continue
		_build_region(CasinoScene.REGION_DIR + "%s.gd" % r, r)
	for f in _hall_files():
		var nm := "gw_" + f.get_basename()
		var names := [nm, f.get_basename()]
		if (not only.is_empty() and not (only.has(names[0]) or only.has(names[1]))) or hide.has(names[0]) or hide.has(names[1]):
			skipped.append(nm)
			continue
		_build_region(HALL_DIR + f, nm)
	Builder.fog_params = saved
	if not skipped.is_empty():
		print("[getaway] hall regions not built (--only / --hide): %s" % [skipped])
	var t_regions := Time.get_ticks_msec() - t0

	for a in HALL_ACTORS:
		var scr = load(CasinoScene.ACTOR_DIR + "%s.gd" % a)
		if scr == null or not scr.can_instantiate():
			push_error("[getaway] hall actor '%s' failed to load - skipped" % a)
			continue
		var n = scr.new()
		n.name = String(a).capitalize()
		hall_actors.add_child(n)
		n.setup(hall_regions, opts)
		if a == "reflection":
			reflection = n
		elif a == "people":
			hall_people = n
	_tame_detective()
	timings["hall"] = Time.get_ticks_msec() - t0
	built["hall"] = int(built.get("hall", 0)) + 1
	print("[getaway] hall built in %d ms (regions %d ms): %s" % [timings["hall"], t_regions, timings.get("hall_regions", {})])
	place_hall(hall_mode)


func _build_region(path: String, rname: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var scr = load(path)
	if scr == null or not (scr is GDScript) or not scr.can_instantiate():
		push_error("[getaway] hall region %s failed to load - skipped" % path)
		return
	var inst = scr.new()
	if not inst.has_method("build"):
		push_error("[getaway] hall region %s has no build(b) - skipped" % path)
		return
	var node := Node3D.new()
	node.name = rname
	hall_regions.add_child(node)
	var b = hall_regions.new_builder(node, rname)
	var t := Time.get_ticks_msec()
	inst.build(b)
	b.commit()
	var tr: Dictionary = timings.get("hall_regions", {})
	tr[rname] = Time.get_ticks_msec() - t
	timings["hall_regions"] = tr


## --NAME=a,b of the game's arguments (main's opts) as a list; empty when not given
func _arg_list(key: String) -> PackedStringArray:
	if not opts.has(key) or String(opts[key]) == "" or String(opts[key]) == "1":
		return PackedStringArray()
	return String(opts[key]).split(",", false)


func _hall_files() -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(HALL_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(f)
	out.sort()
	return out


## The casino's detective is a walker in group "player": here he must not answer the keys, walk,
## fall or be found as "the player" (the speeder's pilot will be).
func _tame_detective() -> void:
	if hall_people == null or not ("player" in hall_people):
		return
	var pl = hall_people.player
	if pl == null:
		return
	if pl.is_in_group("player"):
		pl.remove_from_group("player")
	if "_active" in pl:
		pl._active = false
	pl.set_physics_process(false)
	pl.set_process_unhandled_input(false)
	pl.set_process_input(false)
	pl.add_to_group("getaway_detective")


## Where the hall stands. "origin": hall-local = world (the mirror floor works). "tower": the
## hall's window frame on the tower's (DESIGN.md section 4): hall-local (x, y, z) -> world
## (-75 - x, 480 + y, -76.94 - (z + 165)); the casino's painted city and backstop hidden, the
## mirror off (it mirrors about world y 0). "tower" is NOT tested yet.
func place_hall(mode: String) -> void:
	hall_mode = mode
	if mode == "tower":
		hall_xf = win_city * WIN_HALL_LOCAL.affine_inverse()
	else:
		hall_xf = Transform3D.IDENTITY
	win_hall = hall_xf * WIN_HALL_LOCAL
	if hall == null:
		return
	hall.transform = hall_xf
	for r in ["outside", "backstop"]:
		var n := hall_regions.get_node_or_null(r) as Node3D
		if n != null:
			n.visible = mode != "tower"
	if shown != "":
		var s := shown
		shown = ""
		show_set(s)


# ---------------------------------------------------------------------------------------------
# city

func build_city(mode: String) -> void:
	if city != null:
		return
	if not CITY_MODES.has(mode):
		push_error("[getaway] --gw-city=%s unknown, using full" % mode)
		mode = "full"
	city_mode = mode
	var t0 := Time.get_ticks_msec()
	var copts: Dictionary = opts.duplicate()
	copts["buildings-watch"] = "0"
	for nm in CITY_MODES[mode]:
		copts[nm] = "0"
	Plan.init_once()
	if not opts.has("ow-labels"):
		_labels_before = Plan.tune["labels"]
		Plan.tune["labels"] = false
	city = Node3D.new()
	city.name = "city"
	add_child(city)
	citygen = CityGen.new()
	citygen.name = "CityGen"
	city.add_child(citygen)
	citygen.setup(world.mats, world.registry, copts)
	city_opts = copts
	timings["city"] = Time.get_ticks_msec() - t0
	built["city"] = int(built.get("city", 0)) + 1
	print("[getaway] city (%s) built in %d ms" % [mode, timings["city"]])


## The open world's actors (openworld/scene.gd ACTORS) under city/actors, as
## scripts/actors/actors.gd builds them. only: the actor names to build (default all).
func build_open_world(only: Array = []) -> void:
	if city == null or ow_actors != null:
		return
	var t0 := Time.get_ticks_msec()
	var cfg = load(OW_SCENE)
	ow_actors = Node3D.new()
	ow_actors.name = "actors"
	city.add_child(ow_actors)
	for m in cfg.ACTORS:
		if not only.is_empty() and not only.has(m):
			continue
		var p := String(cfg.ACTOR_DIR) + "%s.gd" % m
		var scr = load(p) if FileAccess.file_exists(p) else null
		if scr == null or not scr.can_instantiate():
			push_error("[getaway] open-world actor %s failed to load - skipped" % m)
			continue
		var n = scr.new()
		n.name = String(m).capitalize()
		ow_actors.add_child(n)
		if n.has_method("setup"):
			n.setup(world, city_opts)
	vehicle = get_tree().get_first_node_in_group("speeder_vehicle")
	collision = get_tree().get_first_node_in_group("speeder_world_collision")
	timings["ow_actors"] = Time.get_ticks_msec() - t0
	built["ow_actors"] = int(built.get("ow_actors", 0)) + 1
	print("[getaway] open-world actors %s built in %d ms (vehicle %s)" % [only if not only.is_empty() else cfg.ACTORS, timings["ow_actors"], "yes" if vehicle != null else "NONE: no MERIDIAN berth in --gw-city=%s" % city_mode])


## The flight colliders (copies of the city meshes) follow the city's visibility at once, not
## at the collision service's next scan (1 s).
func refresh_colliders() -> void:
	var us := Time.get_ticks_usec()
	if collision != null and is_instance_valid(collision):
		collision.refresh()
	refresh_us = Time.get_ticks_usec() - us
	colliders_for = shown


# ---------------------------------------------------------------------------------------------
# studio

func build_studio() -> void:
	if studio != null:
		return
	var t0 := Time.get_ticks_msec()
	studio = Node3D.new()
	studio.name = "studio"
	add_child(studio)
	var b = world.new_builder(studio, "studio")
	b.fog = 0.0
	b.light = 0.0
	b.view_origin = Vector3(0.0, 3.0, 30.0)
	var z_near := 20.0
	var z_far := -14.0
	# the floor: dark in front, one step lighter toward the back wall (the hall's floor tones)
	var near_c := Color(K.DARK)
	var far_c := Color(K.FLOOR_MID)
	var floor_sh := func(p: Vector3, _n: Vector3) -> Color:
		return near_c.lerp(far_c, clampf((z_near - p.z) / (z_near - z_far), 0.0, 1.0))
	b.quad(Vector3(-20, 0, z_near), Vector3(20, 0, z_near), Vector3(20, 0, z_far), Vector3(-20, 0, z_far), floor_sh, Vector3.UP)
	# the back wall: near-black at the top, the warm stone tone low down (a painted horizon)
	var wall_sh := K.SG(K.BLACK, K.STONE_WARM, 14.0, 0.0)
	b.quad(Vector3(-20, 0, z_far), Vector3(20, 0, z_far), Vector3(20, 16, z_far), Vector3(-20, 16, z_far), wall_sh, Vector3.BACK)
	# side flats: the dark proscenium
	var side_sh := K.S(K.BLACK2)
	b.quad(Vector3(-20, 0, z_near), Vector3(-20, 0, z_far), Vector3(-20, 16, z_far), Vector3(-20, 16, z_near), side_sh, Vector3.RIGHT)
	b.quad(Vector3(20, 0, z_far), Vector3(20, 0, z_near), Vector3(20, 16, z_near), Vector3(20, 16, z_far), side_sh, Vector3.LEFT)
	# a thin inlay line where floor meets wall
	b.quad(Vector3(-20, 0.003, z_far + 0.6), Vector3(20, 0.003, z_far + 0.6), Vector3(20, 0.003, z_far), Vector3(-20, 0.003, z_far), K.S(K.FLOOR_LINE), Vector3.UP)
	b.commit()
	timings["studio"] = Time.get_ticks_msec() - t0
	built["studio"] = int(built.get("studio", 0)) + 1
	print("[getaway] studio built in %d ms" % timings["studio"])


# ---------------------------------------------------------------------------------------------
# show

func show_set(set_name: String) -> void:
	if not has_set(set_name):
		for alt in ["hall", "city", "studio"]:
			if has_set(alt):
				if shown != alt:
					print("[getaway] set '%s' is not built: showing '%s'" % [set_name, alt])
				set_name = alt
				break
	if set_name == shown:
		return
	shown = set_name
	var tower_hall := set_name == "hall" and hall_mode == "tower"
	if hall != null:
		hall.visible = set_name == "hall"
	if city != null:
		city.visible = set_name == "city" or tower_hall
	if studio != null:
		studio.visible = set_name == "studio"
	props.visible = city != null and city.visible
	_mirror(set_name == "hall" and not tower_hall)
	var city_look := set_name == "city" or tower_hall
	if city_look:
		_apply_look(OWLook)
		if citygen != null:
			Haze.apply(citygen, citygen.opts)
	else:
		_apply_look(CasinoLook)
		look.env.background_mode = Environment.BG_COLOR
		look.env.background_color = Color(CasinoLook.BACKGROUND if set_name == "hall" else STUDIO_BG)
		if opts.has("gap-color"):
			var gc := String(opts["gap-color"])
			look.env.background_color = Color(1, 0, 1) if gc == "1" else Color(gc)
	_outskirts(city_look)
	refresh_colliders()


func _apply_look(params) -> void:
	look.fog = params.FOG
	look.post = params.POST
	look.background = params.BACKGROUND
	Builder.fog_params = params.FOG
	look._apply_fog()
	for k in params.POST:
		look.post_mat.set_shader_parameter(k, params.POST[k])


func _mirror(on: bool) -> void:
	if reflection == null or not is_instance_valid(reflection):
		return
	reflection.set_process(on)
	for c in reflection.get_children():
		if c is SubViewport:
			(c as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		elif c is Node3D:
			(c as Node3D).visible = on


## the open world's outskirts fog node rewrites the fog globals from the camera: only in the city
func _outskirts(on: bool) -> void:
	var n = Haze._outskirts
	if n != null and is_instance_valid(n):
		n.set_process(on)


# ---------------------------------------------------------------------------------------------
# places and props

## local -> world of a set ("hall": hall_xf, "city": identity, "studio": identity)
func set_xf(set_name: String) -> Transform3D:
	return hall_xf if set_name == "hall" else Transform3D.IDENTITY


## The node a set's props hang under (its local frame is the set's frame).
func set_node(set_name: String) -> Node3D:
	match set_name:
		"hall": return fx_hall
		"studio": return studio
	return props


## Build a prop script (static func build(world, parent: Node3D, look: String) -> Node3D) at
## (pos, yaw degrees to the right) in a set's frame. Returns the place node (or null).
func add_prop(path: String, set_name: String, pos: Vector3, yaw: float, look_name: String) -> Node3D:
	var parent := set_node(set_name)
	if parent == null:
		push_error("[getaway] prop %s: set '%s' is not built" % [path, set_name])
		return null
	var scr = load(path)
	if scr == null or not (scr is GDScript):
		push_error("[getaway] prop %s failed to load" % path)
		return null
	var has_build := false
	for m in (scr as GDScript).get_script_method_list():
		if String(m["name"]) == "build":
			has_build = true
	if not has_build:
		push_error("[getaway] prop %s has no build(world, parent, look)" % path)
		return null
	var place := Node3D.new()
	place.name = "prop_" + path.get_file().get_basename()
	place.position = pos
	place.rotation = Vector3(0.0, deg_to_rad(-yaw), 0.0)
	parent.add_child(place)
	scr.build(world, place, look_name)
	print("[getaway] prop %s at %s yaw %.1f in %s" % [path, pos, yaw, set_name])
	return place
