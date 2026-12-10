extends Node3D
## The people on THE PLAZA and THE BRIDGE of scene "station" (station/regions/plaza.gd), from the
## game's own rig (scripts/actors/person_rig.gd), placed as press/actors/entry_people.gd places the
## Courier's: a small group at the store's centre arch, two at the stand, two crossing the bridge,
## one at the front rail looking down into the canyon, one crossing the plaza toward the arcade,
## one waiting by the lanterns at the bridge's head. Feet, facing and pose: S.PLAZA_FIGURES.
## LIGHT: dark silhouettes; each figure gets its own copy of the people material with a warm RIM
## keyed to its nearest light (the arch, the stand's window, a lantern head): strong near the
## arch and the stand, faint under a lantern.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.
## Axes: x east, o = -d out of the store's front (local +z), y up; the rig faces +z at yaw 0.

const S = preload("res://station/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_LIGHT := {"coat": "#2a2a26", "hat": "#1a1a18", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#1c1e1e", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_BARE := {"coat": "#191e21", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#14181b", "shoes": "#0c0b0a", "hat_on": false, "detail": 1}
## rim strengths: [lit_mul, lit_add]
const RIM_WARM := [Vector3(2.3, 1.7, 1.15), Vector3(0.26, 0.14, 0.04)]
const RIM_FAINT := [Vector3(1.5, 1.25, 1.0), Vector3(0.1, 0.05, 0.01)]
## the walk-in's people (S.walkin_figures()): near-black coats (WALKIN, darker than MAN) and a
## thin rim only, so they read as silhouettes against the lit doors, the hall's glass and the
## lanterns, also right beside a lantern (round 6: a lit_mul of 1.9 on the lit side turned the coat
## at the edge rail olive, 1.35 left the terrace figure a mid-grey). The rim is thin: the key's
## terminator sits far round (RIM_EDGE_WALKIN), so only the faces turned to the light take it.
const WALKIN := {"coat": "#101417", "hat": "#0c0e10", "skin": "#3e3028", "hand": "#3e3028", "hair": "#0e0c0b",
	"trousers": "#0e1113", "shoes": "#0a0909", "hat_on": true, "detail": 1}
const WALKIN_BARE := {"coat": "#0f1316", "hat": "#0c0e10", "skin": "#3e3028", "hand": "#3e3028", "hair": "#0e0c0b",
	"trousers": "#0e1113", "shoes": "#0a0909", "hat_on": false, "detail": 1}
const RIM_WALKIN := [Vector3(1.5, 1.25, 1.05), Vector3(0.012, 0.006, 0.0)]
const RIM_WALKIN_FAINT := [Vector3(1.25, 1.1, 1.0), Vector3(0.004, 0.002, 0.0)]
const RIM_EDGE_WALKIN := 0.45
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25

var _rigs: Array = []        ## [rig, key (this node's local frame)]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := S.store_y()
	var cfgs := [MAN, MAN_LIGHT, MAN_BARE, MAN]
	var i := 0
	for f in S.PLAZA_FIGURES:
		var x: float = f[0]
		var o: float = f[1]
		var feet := Vector3(x, y, o)
		var src := _light_for(feet)
		var sp: Vector3 = src[0]
		var key: Vector3 = (sp - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "plaza_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		var walk: float = f[3]
		if walk >= 0.0:
			rig.pose_walk(walk, 1.0, 0.45)
		add_child(rig)
		_own_material(rig, key, RIM_WARM if bool(src[1]) else RIM_FAINT)
		_rigs.append([rig, key])
		i += 1
	# the walk-in: at the lift's doors, on the terrace, in the hall (S.walkin_figures()); the two
	# at the lift door and on the terrace stand in the doors' strong amber: dark coats and only a
	# faint rim there, so they stay near-black silhouettes (a full warm rim read as a tan coat)
	var k := 0
	for f in S.walkin_figures():
		var feet := Vector3(float(f[0]), float(f[1]), float(f[2]))
		var src := _light_for(feet)
		var key: Vector3 = ((src[0] as Vector3) - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "walkin_figure_%d" % i
		var at_door := k < 2
		rig.setup(world, (WALKIN_BARE if k % 4 == 3 else WALKIN).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[3])
		if float(f[4]) >= 0.0:
			rig.pose_walk(float(f[4]), 1.0, 0.45)
		add_child(rig)
		_own_material(rig, key, RIM_WALKIN if bool(src[1]) and not at_door else RIM_WALKIN_FAINT, RIM_EDGE_WALKIN)
		_rigs.append([rig, key])
		i += 1
		k += 1
	# the key directions are in the building's frame; the open world turns the building (front
	# north), so they are turned into world space once this node is in the tree
	_world_keys.call_deferred()
	print("[plaza_people] %d figures on the plaza and the bridge (y %.1f)" % [i, y])


## The nearest light to feet: [its point, strong?]: the centre arch, the stand, else a lantern.
func _light_for(feet: Vector3) -> Array:
	if feet.y < S.store_y() - 50.0:
		return _light_l2(feet)
	var lift := Vector3(S.LIFT_X, S.store_y() + 1.8, S.lift_face_o())
	if feet.distance_to(lift) < 6.0:
		return [lift, true]
	var y := S.store_y()
	var arch := Vector3(0.0, y + 4.0, S.PAV_FRONT - 1.0)
	var stand := Vector3(float(S.KIOSK[0]), y + 1.8, float(S.KIOSK[1]) + float(S.KIOSK_SIZE[1]) * 0.5)
	if feet.distance_to(arch) < 12.0:
		return [arch, true]
	if feet.distance_to(stand) < 6.0:
		return [stand, true]
	var best := Vector3(feet.x, y + S.LANTERN_H - 0.9, feet.z + 3.0)
	var bd := INF
	for l in S.LANTERNS:
		var p := Vector3(float(l[0]), y + S.LANTERN_H - 0.9, float(l[1]))
		var d := feet.distance_to(p)
		if d < bd:
			bd = d
			best = p
	return [best, false]


## At L2: the lift's lower door, the terrace lantern, the hall's glass wall (warm) and lanterns.
func _light_l2(feet: Vector3) -> Array:
	var y := S.plat_y()
	if feet.z > -S.FRONT_IN:
		var tl := Vector3(float(S.TERRACE_LANTERN[0]), y + S.TERRACE_LANTERN_H - 0.9, float(S.TERRACE_LANTERN[1]))
		return [tl, false]
	var best := Vector3(feet.x, y + 6.0, -S.HALL_N)
	var strong := true
	var bd := feet.distance_to(best)
	for l in S.HALL_LANTERNS:
		var p := Vector3(float(l[0]), y + 3.6, -float(l[1]))
		var d := feet.distance_to(p)
		if d < bd and d < 5.0:
			bd = d
			best = p
			strong = false
	return [best, strong]


func _world_keys() -> void:
	if not is_inside_tree():
		return
	var basis := global_transform.basis.orthonormalized()
	for e in _rigs:
		var rig: Node = e[0]
		var key: Vector3 = e[1]
		var mat := _mat_of(rig)
		if mat != null:
			mat.set_shader_parameter("key_dir", (basis * key).normalized())


func _mat_of(rig: Node) -> ShaderMaterial:
	var stack: Array = [rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).material_override is ShaderMaterial:
			return (n as MeshInstance3D).material_override as ShaderMaterial
		for c in n.get_children():
			stack.append(c)
	return null


func _own_material(rig: Node, key: Vector3, rim: Array, edge := RIM_EDGE) -> void:
	var shared = PersonRig.person_material(rig.world)
	var mine: ShaderMaterial = shared.duplicate()
	mine.set_shader_parameter("key_dir", key)
	mine.set_shader_parameter("key_edge", edge)
	mine.set_shader_parameter("lit_mul", rim[0])
	mine.set_shader_parameter("lit_add", rim[1])
	mine.set_shader_parameter("shadow_mul", SHADOW_MUL)
	var stack: Array = [rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).material_override == shared:
			(n as MeshInstance3D).material_override = mine
		for c in n.get_children():
			stack.append(c)
