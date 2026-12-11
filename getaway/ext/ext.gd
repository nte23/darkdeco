extends RefCounted
## EXT: what stands and flies outside the tower from the break to the hand-over (module id "ext";
## owner: outside; getaway/DESIGN.md sections 5, 12.7 and 13; notes getaway/notes/fx_out.md).
##
##   setup(d)    builds once: the dive's haze veils (hidden) under d.stage.fx_world, and, if the
##               city is built, the world pieces (ext_world.gd) and the train's stand-in
##               (ext_train.gd) under d.stage.city, so they show and hide with the city
##   city_ready(d)  the same world pieces if the city came after setup (built once)
##   update(c)   the veils only in the shots that look down the fall, the stand-in train always on
##               the city set (scripted, grace and free flight alike); each a pure function of c
##               (shot, t, cam) and Sim.t
##   warm(d)     shows every piece once (real play's warm-up compiles the shaders there)
##   release(d), restart(d)   hide the veils
##
## The pieces:
##   - VEILS: flat teal haze planes at fixed heights, only in DOWN_SHOTS; each fades in once the eye
##     and the car are 4..30 m above it. They sit just under the steps of the fall (under the teeth'
##     cornices, between the foot's bridges), so every step down is one veil paler. mood.gd thins
##     the city's fog in the same shots.
##   - THE TEETH and THE FOOT (ext_world.gd): the two pier heads the car dodges get a stepped
##     cornice and two lanterns each; four slim bridges cross the main canyon under the fall, the
##     highest with the one warm place (a lit doorway and a lantern). They stay in the world.
##   - THE SLITS DIMMED (ext_dim.gd): the tower's lit slits on the south face below y 306 under a
##     dark wash for t 39.3-43.55 (S24, S25), so the warm share stays low and the prompt band calm.
##   - THE TRAIN'S STAND-IN (ext_train.gd): the shared train's body on the stretch where the shared
##     train is not drawn, so it no longer pops in whole over openings 2 to 4.
## `--gw-ext=0` builds no world pieces and no stand-in (for before / after frames).

const Paint = preload("res://getaway/ext/ext_paint.gd")
const WORLD_PATH := "res://getaway/ext/ext_world.gd"
const TRAIN_PATH := "res://getaway/ext/ext_train.gd"
const DIM_PATH := "res://getaway/ext/ext_dim.gd"

const DIVE_T0 := 32.0
const DIVE_T1 := 43.55     ## S26 begins (camout moved it from 43.3)

## the shots that look down the fall (DROP, FALL1, FALL2)
const DOWN_SHOTS := ["S20", "S22", "S24"]

## [y, alpha] of each veil; a 1400 m square centred on (VEIL_C.x, y, VEIL_C.z). Under the cornice of
## tooth 1 (393.6), under tooth 2's (297.6), then between the bridges of the foot (236, 196, 150, 100)
const VEILS := [[452.0, 0.12], [391.0, 0.12], [292.0, 0.14], [252.0, 0.17], [214.0, 0.21], [172.0, 0.25], [124.0, 0.29]]
const VEIL_C := Vector3(-30.0, 0.0, 20.0)
const VEIL_SIZE := 1400.0

const HAZE := Color("#3c5764")

var d
var root: Node3D             ## the dive's pieces (fx_world)
var veils: Array = []        ## [MeshInstance3D, y, alpha]
var world_root: Node3D = null
var train = null             ## ext_train.gd instance, or null
var dim = null               ## ext_dim.gd instance, or null
var _world_tried := false


func setup(p_d) -> void:
	d = p_d
	var parent: Node3D = d.stage.fx_world if d.stage != null and d.stage.get("fx_world") != null else null
	if parent == null:
		return
	root = Node3D.new()
	root.name = "GetawayExt"
	root.visible = false
	parent.add_child(root)
	var i := 0
	for v in VEILS:
		var mi := Paint.veil(root, "Veil%d" % i, VEIL_C.x, float(v[0]), VEIL_C.z, VEIL_SIZE, HAZE)
		veils.append([mi, float(v[0]), float(v[1])])
		i += 1
	_build_world()


func city_ready(_d) -> void:
	_build_world()


## the world pieces and the stand-in, once, under the city set (loaded at run time: a script of
## them that does not compile leaves the veils working)
func _build_world() -> void:
	if _world_tried or d == null or d.stage == null:
		return
	var city: Node3D = d.stage.get("city")
	if city == null:
		return
	_world_tried = true
	var opts: Dictionary = d.opts if d.get("opts") is Dictionary else {}
	if String(opts.get("gw-ext", "1")) == "0":
		print("[getaway] ext: --gw-ext=0, no world pieces")
		return
	var ws = load(WORLD_PATH)
	if ws is GDScript and (ws as GDScript).can_instantiate():
		world_root = ws.build(d, city)
	else:
		print("[getaway] ext: %s does not load, no teeth and no foot" % WORLD_PATH)
	var ts = load(TRAIN_PATH)
	if ts is GDScript and (ts as GDScript).can_instantiate():
		var tr = (ts as GDScript).new()
		if tr.setup(city, city):
			train = tr
			print("[getaway] ext: the train's stand-in is built")
		else:
			print("[getaway] ext: no shared train in this city: no stand-in")
	else:
		print("[getaway] ext: %s does not load, no stand-in" % TRAIN_PATH)
	var ds = load(DIM_PATH)
	if ds is GDScript and (ds as GDScript).can_instantiate():
		var dm = (ds as GDScript).new()
		if dm.setup(city, city):
			dim = dm
			print("[getaway] ext: %d lit slits low on the south face can be dimmed" % int(dm.count))
		else:
			print("[getaway] ext: no shaft windows found: nothing to dim")
	else:
		print("[getaway] ext: %s does not load, no dimming" % DIM_PATH)


func warm(_d) -> void:
	if root == null:
		return
	root.visible = true
	for v in veils:
		var mi: MeshInstance3D = v[0]
		mi.visible = true
		(mi.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.0)


func restart(_d) -> void:
	_hide()


func release(_d) -> void:
	_hide()


func _hide() -> void:
	if root != null:
		root.visible = false


func update(c) -> void:
	if train != null:
		train.update(String(c.set_id) == "city")
	if dim != null:
		dim.update(c)
	if root == null:
		return
	var t: float = c.t
	if c.free_flight or t < DIVE_T0 or t >= DIVE_T1 or String(c.set_id) != "city":
		_hide()
		return
	var id := String(c.shot)
	var down: bool = id in DOWN_SHOTS
	if not down:
		_hide()
		return
	root.visible = true
	var eye: Vector3 = (c.cam as Dictionary)["origin"]
	var xf: Transform3D = c.car
	var top := minf(eye.y, xf.origin.y)
	for v in veils:
		var mi: MeshInstance3D = v[0]
		var y: float = v[1]
		var w: float = smoothstep(y + 4.0, y + 30.0, top)
		mi.visible = w > 0.0
		(mi.material_override as ShaderMaterial).set_shader_parameter("alpha", float(v[2]) * w)
