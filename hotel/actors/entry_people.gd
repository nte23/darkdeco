extends Node3D
## Six static figures at HOTEL VESPER's rich door (L4), from the game's own rig
## (scripts/actors/person_rig.gd), as press/actors/entry_people.gd: two doormen before the door
## leaves either side, a guest crossing the court to the drums, another arriving under the canopy, two men talking on the landing deck beside
## the clear bay (Plan.landing_clear() stays free). Never behind glass.
## LIGHT: the rig's painted two-tone light as a warm RIM from the door behind them (each figure its
## own copy of the people material with its own key direction). --no-figures skips them.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://hotel/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const RIM_MUL := Vector3(2.3, 1.7, 1.15)
const RIM_ADD := Vector3(0.26, 0.14, 0.04)
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25

## [x, d, yaw] (yaw 0 faces local south, out of the door)
const FIGURES := [[7.2, -40.2, 0.15], [-7.2, -40.4, -0.12], [2.6, -50.5, PI + 0.2], [10.5, -55.0, PI - 0.45],
	[-12.2, -61.5, 1.35], [-12.6, -59.6, -1.9]]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := Plan.door_y()
	var dz := -Plan.door_d()
	var cfgs := [MAN]
	var i := 0
	for f in FIGURES:
		var feet := Vector3(float(f[0]), y, -float(f[1]))
		var src := Vector3(clampf(float(f[0]), -Plan.DOOR_HALF, Plan.DOOR_HALF), y + 3.2, dz)
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "hotel_entry_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_rigs.append([rig, key])
		i += 1
	# the key is local to the building; the material wants it in world space, and the open world
	# turns the building (front north): apply it once the node sits in its place
	_apply_keys.call_deferred()
	print("[hotel entry_people] %d figures at the door (y %.1f)" % [i, y])


var _rigs: Array = []


func _apply_keys() -> void:
	var basis := global_transform.basis if is_inside_tree() else Basis.IDENTITY
	for rk in _rigs:
		_own_material(rk[0], (basis * (rk[1] as Vector3)).normalized())


func _own_material(rig: Node, key: Vector3) -> void:
	var shared = PersonRig.person_material(rig.world)
	var mine: ShaderMaterial = shared.duplicate()
	mine.set_shader_parameter("key_dir", key)
	mine.set_shader_parameter("key_edge", RIM_EDGE)
	mine.set_shader_parameter("lit_mul", RIM_MUL)
	mine.set_shader_parameter("lit_add", RIM_ADD)
	mine.set_shader_parameter("shadow_mul", SHADOW_MUL)
	var stack: Array = [rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).material_override == shared:
			(n as MeshInstance3D).material_override = mine
		for c in n.get_children():
			stack.append(c)
