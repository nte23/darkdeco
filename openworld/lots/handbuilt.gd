extends Node3D
## Hand-built lots: content that replaces generated lots (Plan.HANDBUILT_LOTS). Installed ONCE by
## gen/city_gen.gd as its child "handbuilt" (not rebuilt with the generated city); it is told
## after every rebuild so it can follow the layer heights.
##
## DROP-IN EXPERIMENT ("Kreuzung"): scene 1's PLACE, as rebuilt in closed solids by cornertest/,
## stands in the side canyon between columns D and E, on the spawn layer, so that the real map
## supplies everything behind it (no painted sky / far city). Scene 1's local origin (its camera
## foot, looking north) goes to world (DROP_X, layer_y(SPAWN_LAYER), -DROP_D): the left building
## fills D4, the walkway / shop / right building / junction / street fill E4 and the train viaduct
## (local d 96-120) lands in the main canyon (world d -45..45).
##
## BUILDINGS: single-building scenes installed whole in their lots by openworld/lots/buildings/
## building.gd (one child per entry, named after it; --<name>=0 builds nothing there), the same
## region and actor files as their own scene, live-updated while the game runs (see building.gd).
##   casino  D3  scene "tower" (the casino tower)      front south, onto the main canyon
##   press   F3  scene "press" (THE COURIER)          front south, onto the main canyon
##   valmont E2  scene "valmont" (a billionaire's party tower)  front south, onto THE PLAZA
##   plaza   E3  scene "plaza" (THE PLAZA: the square at L4, its walk colliders and the bridges
##           to the casino's and VALMONT's doorsteps)            front south, onto the main canyon
##   police  off the grid (Plan.POLICE_AT): scene "police" (CENTRAL, the police headquarters): ONE
##           scene over THREE lots of the outer city east of column H (Plan.POLICE_COL, rows 1-3),
##           the tower in the middle one, the motor pool north, the holding house south   front
##           west, onto the side canyon; --police-depot=0 builds the tower alone (its flank lots
##           then stay empty)
##   the high-society street (2026-12-09, a proposal, not signed off; see Plan.HANDBUILT_LOTS):
##   hotel   C4  scene "hotel"       front north, onto the main canyon (the opera across it)
##   opera   C3  scene "opera"       front south, onto the main canyon (THE PROMENADE at L4 to the hotel)
##   exchange G3 scene "exchange"    front south, onto the main canyon
##   auction F2  scene "auction"     front west, onto the E|F side canyon
##   club    D2  scene "club"        front east, onto the D|E side canyon (the Kreuzung avenue)
##   apartments B2 scene "apartments"  front south, onto the side canyon north of row 3
## MOVABLE buildings (none at the moment; the code stays for later use): an entry with a list of
##   lots ("lots") stands in one of them. In game, key O moves it to the next lot of its list (the
##   city is regenerated: the lot it leaves gets its generated tower back, the one it takes is left
##   empty) and key P turns its front a quarter turn. --<name>-lot=E3 and
##   --<name>-front=south|east|north|west choose them at the start; --buildings-cycle=<n> (test)
##   does n key-O steps right after the start.
## --buildings-test=<res path of a scene config>  (test) adds that building in the main canyon
## at BUILDING_TEST_AT, for checking the live update without touching the real building files.
##
## Game args (all optional):
##   --dropin=0             build nothing (the generated city alone, lots D4 / E4 stay empty)
##   --dropin-fog=ow|s1     fog the regions pre-compensate their colours for (Builder.unfog):
##                          ow = the active open-world fog (default), s1 = scene 1's look_params
##   --dropin-chasm=0|b|deep|b+deep|all   cornertest's canyon towers (default 0: the map supplies them)
##   --dropin-actors=0      no train / people
##   --dropin-nav=0         no walk colliders (default: built, openworld/lots/link/nav.gd: cornertest's
##                          colliders plus the east street, the lower deck, the bridge to N2 and the link)
##   --inside-check         (also) paints the link's back faces magenta (an open shell shows)
##   --nav-show             draw those colliders as translucent meshes (magenta floors, cyan blockers)
##   --dropin-link=0        no LINK (openworld/lots/link/link.gd: the walkable way from the lower deck's
##                          east end to MERIDIAN's west stub head; the deck's east edge stays railed)
##   --dropin-far=1         also build the east street's own far towers F1 .. F6 (default 0: they
##                          stand in the main canyon in front of lot F4; the map supplies the distance)

const Plan = preload("res://openworld/plan.gd")
const Builder = preload("res://scripts/builder.gd")
const S1Look = preload("res://scripts/look_params.gd")
const Shim = preload("res://openworld/lots/kreuzung/world_shim.gd")
const ChasmNear = preload("res://openworld/lots/kreuzung/chasm_near.gd")
const Building = preload("res://openworld/lots/buildings/building.gd")

## name, scene config, lot (Plan.HANDBUILT_LOTS), front direction (the building scene's south face
## turns to face this way)
const BUILDINGS := [
	{"name": "casino", "scene": "res://tower/scene.gd", "lot": "D3", "front": "south"},
	{"name": "press", "scene": "res://press/scene.gd", "lot": "F3", "front": "south"},
	{"name": "store", "scene": "res://station/scene.gd", "lot": "F4", "front": "north"},
	{"name": "valmont", "scene": "res://valmont/scene.gd", "lot": "E2", "front": "south"},
	{"name": "plaza", "scene": "res://plaza/scene.gd", "lot": "E3", "front": "south"},
	# CENTRAL, three lots of the outer city east of the grid, north of the main canyon (see
	# Plan.POLICE_COL; user decision 2026-12-09, it stood on H1-H2-H3 before); "at" is the middle
	# lot's centre, the tower's. Front west: the door faces the side canyon, the scene's east flank
	# (the holding house) turns south and ends on the main canyon line. City fog (Plan.outskirts is
	# 0 there), so the default TONE
	{"name": "police", "scene": "res://police/scene.gd", "at": Plan.POLICE_AT, "front": "west"},
	# the Mail Yard, off the grid west of the city (see YARD_*). tone 1.0: it stands in the clearer
	# outskirts air (Plan.outskirts), which no longer lifts its dark colours the way the city fog
	# does (TONE 0.7 made it too dark there)
	{"name": "mailyard", "scene": "res://mailyard/scene.gd", "at": YARD_AT, "front": "south", "tone": 1.0},
	# THE GARDENS, off the grid north of the city (Plan.GARDENS_CENTRE); front south, toward the city.
	# tone 1.0: the Gardens tone their own few colours once (gardens/plan.gd tone()), which saves the
	# per-vertex tone loop over their 140,000 shell vertices at the start
	{"name": "gardens", "scene": "res://gardens/scene.gd", "at": Plan.GARDENS_AT, "front": "south", "tone": 1.0},
	# the high-society street (2026-12-09, a proposal, not signed off; Plan.HANDBUILT_LOTS)
	{"name": "hotel", "scene": "res://hotel/scene.gd", "lot": "C4", "front": "north"},
	{"name": "opera", "scene": "res://opera/scene.gd", "lot": "C3", "front": "south"},
	{"name": "exchange", "scene": "res://exchange/scene.gd", "lot": "G3", "front": "south"},
	{"name": "auction", "scene": "res://auction/scene.gd", "lot": "F2", "front": "west"},
	{"name": "club", "scene": "res://club/scene.gd", "lot": "D2", "front": "east"},
	{"name": "apartments", "scene": "res://apartments/scene.gd", "lot": "B2", "front": "south"},
	# a movable building (keys O / P) adds "lots": [...] (where it may stand; "lot" is where it starts)
]
const FRONT_ORDER := ["south", "west", "north", "east"]
const LOT_KEY := KEY_O      ## movable buildings: next lot
const FRONT_KEY := KEY_P    ## movable buildings: turn the front a quarter turn
## The Mail Yard stands outside the grid, its east wall (yard x 585) YARD_GAP m west of the
## city's west edge (Plan.X0 = -585), shifted north so its rail viaduct (yard d -110) runs along
## the main canyon's centre line (world d 0). Its rail viaduct and tube trunk A run the whole gap
## (mailyard/plan.gd link_main_len(), set through the Engine meta below). --mailyard=0: no yard.
const YARD_GAP := 2500.0
const YARD_AT := Vector3(Plan.X0 - YARD_GAP - 585.0, 0.0, -110.0)   ## world z = -d, d = +110
const BUILDING_TEST_AT := Vector3(-150.0, 0.0, 0.0)   ## main canyon at the C|D crossing (x, y, z)

const REGION_DIR := "res://cornertest/regions/"
const LINK := "res://openworld/lots/link/link.gd"
const NAV := "res://openworld/lots/link/nav.gd"
## cornertest's REGIONS order (cornertest/scene.gd) without the backdrop (sky, far_city) and the
## canyon towers (chasm, optional); "chasm" marks where it is inserted when asked for.
const PLACE := ["train_bridge", "chasm", "left_bridge", "left_building", "right_upper", "junction",
		"walkway", "shop", "right_edge", "east_street"]
const ACTORS := {"train": "res://cornertest/actors/train.gd", "people": "res://openworld/lots/kreuzung/people_static.gd"}

const DROP_X := 0.0        ## world x of scene 1's local origin (canyon centre x -15..15 vs -14.4..14.8)
const DROP_D := -137.0     ## world d (north) of scene 1's camera; world z = -d

var place  ## world_shim.gd (Node3D)
var buildings: Array = []  ## building.gd nodes
var movable: Array = []    ## {"node": building.gd node, "lots": Array of lot names, "i": index into it}
var timings: Dictionary = {}


## The lot a movable building starts in (--<name>-lot=, else its "lot").
static func _start_lot(cfg: Dictionary, opts: Dictionary) -> String:
	var ln := String(opts.get(String(cfg["name"]) + "-lot", cfg["lot"])).to_upper()
	return ln if (cfg["lots"] as Array).has(ln) else String(cfg["lot"])


## Called by gen/city_gen.gd BEFORE the first city build: the movable buildings' starting lots go
## into Plan.extra_handbuilt, so the generator leaves them empty.
static func claim_lots(opts: Dictionary) -> void:
	Plan.extra_handbuilt = []
	for cfg in BUILDINGS:
		if cfg.has("lots") and String(opts.get(String(cfg["name"]), "1")) != "0":
			Plan.extra_handbuilt.append(_start_lot(cfg, opts))


func setup(mats: Dictionary, _registry: Dictionary, opts: Dictionary) -> void:
	Engine.set_meta("mailyard_link_main", YARD_GAP)   # the yard's viaduct reaches the city
	var list: Array = BUILDINGS.duplicate()
	if opts.has("buildings-test"):
		list.append({"name": "watchtest", "scene": String(opts["buildings-test"]), "at": BUILDING_TEST_AT, "front": "south"})
	for cfg in list:
		if String(opts.get(String(cfg["name"]), "1")) == "0":
			continue
		var use: Dictionary = cfg
		if cfg.has("lots"):
			use = cfg.duplicate()
			use["lot"] = _start_lot(cfg, opts)
			use["front"] = String(opts.get(String(cfg["name"]) + "-front", cfg["front"]))
		var bn = Building.new()
		add_child(bn)
		bn.setup(mats, opts, use)
		buildings.append(bn)
		if cfg.has("lots"):
			movable.append({"node": bn, "lots": cfg["lots"], "i": (cfg["lots"] as Array).find(use["lot"])})
	for i in int(opts.get("buildings-cycle", "0")):
		next_lot()
	if String(opts.get("dropin", "1")) == "0":
		return
	var t0 := Time.get_ticks_msec()
	place = Shim.new()
	place.name = "kreuzung"
	place.mats = mats
	add_child(place)
	_place()

	var fog_mode := String(opts.get("dropin-fog", "ow"))
	var saved: Dictionary = Builder.fog_params
	if fog_mode == "s1":
		Builder.fog_params = S1Look.FOG
	var chasm := String(opts.get("dropin-chasm", "0"))
	var link_on := String(opts.get("dropin-link", "1")) != "0"
	for r in PLACE:
		var inst
		if r == "chasm":
			if chasm == "0":
				continue
			if chasm == "all":
				inst = (load(REGION_DIR + "chasm.gd") as GDScript).new()
			else:
				inst = ChasmNear.new()
				inst.mode = chasm
		else:
			var scr = load(REGION_DIR + r + ".gd")
			if scr == null or not (scr is GDScript) or not scr.can_instantiate():
				push_error("[dropin] region '%s' failed to load - skipped" % r)
				continue
			inst = scr.new()
			# the street's own far towers stand in the main canyon in front of F4: the map supplies the distance
			if r == "east_street" and String(opts.get("dropin-far", "0")) == "0":
				inst.set("far_towers", false)
			# the lower deck's east edge opens onto the link to MERIDIAN
			if r == "east_street" and link_on:
				inst.set("open_east", true)
		_build_region(r, inst)
	if link_on:
		var ls = load(LINK)
		if ls != null and ls.can_instantiate():
			_build_region("link", ls.new())
			if opts.has("inside-check"):
				_inside_check(place.get_node("link"))
		else:
			push_error("[dropin] region 'link' failed to load - skipped")
	if String(opts.get("dropin-nav", "1")) != "0":
		var nav = load(NAV)
		if nav != null and nav.can_instantiate():
			_build_region("nav", nav.new())
		else:
			push_error("[dropin] region 'nav' failed to load - skipped")
	Builder.fog_params = saved
	var t_regions := Time.get_ticks_msec() - t0

	if String(opts.get("dropin-actors", "1")) != "0":
		for a in ACTORS:
			var scr = load(ACTORS[a])
			if scr == null or not scr.can_instantiate():
				push_error("[dropin] actor '%s' failed to load - skipped" % a)
				continue
			var n = scr.new()
			n.name = a.capitalize()
			place.add_child(n)
			n.setup(place, opts)
	print("[dropin] Kreuzung built in %d ms (regions %d ms, fog %s, chasm %s) at %s: %s" % [
		Time.get_ticks_msec() - t0, t_regions, fog_mode, chasm, place.position, timings])


func _build_region(r: String, inst) -> void:
	var node := Node3D.new()
	node.name = r
	place.add_child(node)
	var b: Builder = place.new_builder(node, r)
	var t := Time.get_ticks_msec()
	inst.build(b)
	b.commit()
	timings[r] = Time.get_ticks_msec() - t
	if OS.get_cmdline_user_args().has("--dropin-extent"):
		_print_extent(r, node)


## Debug (--dropin-extent): the region's extent in world plan (x, d) and height (y relative to the layer),
## clipped at the frame-relevant depth (local y > -60, i.e. what stands near the walkway level).
func _print_extent(r: String, node: Node3D) -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var lo_all := lo
	var hi_all := hi
	for c in node.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
				lo_all = lo_all.min(v)
				hi_all = hi_all.max(v)
				if v.y > -60.0:
					lo = lo.min(v)
					hi = hi.max(v)
	var o := Vector3(DROP_X, 0.0, -DROP_D)
	print("[dropin] extent %-13s above y-60: x %7.1f..%7.1f  d %7.1f..%7.1f  y %6.1f..%6.1f | all: x %7.1f..%7.1f d %7.1f..%7.1f y %6.1f..%6.1f" % [
		r, lo.x + o.x, hi.x + o.x, -(hi.z + o.z), -(lo.z + o.z), lo.y, hi.y,
		lo_all.x + o.x, hi_all.x + o.x, -(hi_all.z + o.z), -(lo_all.z + o.z), lo_all.y, hi_all.y])


## Debug (--inside-check, as gen/city_gen.gd does for the generated city): a magenta back-face
## twin of the link's opaque meshes, so an open shell or an inside-out face shows magenta.
func _inside_check(node: Node) -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
void vertex() { POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z -= 2e-6 * POSITION.w; }
void fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }
"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for child in node.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null or not (String(mi.name) in ["surfaces", "windows"]):
			continue
		var twin := MeshInstance3D.new()
		twin.name = "inside_check"
		twin.mesh = mi.mesh
		twin.material_override = mat
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(twin)


## Called after every city rebuild (layer heights may have changed): only move, never rebuild.
## Movable buildings: each steps to the next lot of its list; the city is regenerated round them.
func next_lot() -> void:
	if movable.is_empty():
		return
	var note := ""
	Plan.extra_handbuilt = []
	for m in movable:
		m["i"] = (int(m["i"]) + 1) % (m["lots"] as Array).size()
		var ln := String(m["lots"][m["i"]])
		Plan.extra_handbuilt.append(ln)
		m["node"].set_lot(ln)
		note += "%s now in lot %s  " % [m["node"].bname, ln]
	var city := get_parent()
	if city != null and city.has_method("rebuild"):
		city.rebuild()          # ends in on_city_rebuilt(): the buildings are placed again
	else:
		on_city_rebuilt()
	print("[buildings] " + note)
	Engine.set_meta(Building.NOTE_META, note + "(key O: next lot, key P: turn)")


## Movable buildings: turn the front a quarter turn.
func turn_front() -> void:
	var note := ""
	for m in movable:
		var bn = m["node"]
		bn.front = FRONT_ORDER[(FRONT_ORDER.find(bn.front) + 1) % FRONT_ORDER.size()]
		bn._place()
		note += "%s front %s  " % [bn.bname, bn.front]
	if note != "":
		print("[buildings] " + note)
		Engine.set_meta(Building.NOTE_META, note + "(key O: next lot, key P: turn)")


func _unhandled_input(event: InputEvent) -> void:
	if movable.is_empty() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == LOT_KEY:
		next_lot()
	elif event.physical_keycode == FRONT_KEY:
		turn_front()


func on_city_rebuilt() -> void:
	_place()
	for bn in buildings:
		if is_instance_valid(bn):
			bn.on_city_rebuilt()


func _place() -> void:
	if place == null or not is_instance_valid(place):
		return
	place.position = Vector3(DROP_X, Plan.layer_y(Plan.SPAWN_LAYER), -DROP_D)
