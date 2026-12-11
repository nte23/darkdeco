extends Node3D
## THE ORPHEON: four static figures at THE RICH DOOR (pass 3), from the game's own rig
## (scripts/actors/person_rig.gd), as press/actors/entry_people.gd: one walking in through the
## middle door, two talking on the porch, one at the west door lamp looking out over the canyon.
## Feet and yaw from opera/regions/front.gd FIGURES ([x, d, yaw]); their painted floor shadows are
## drawn there too. All stand in front of the door screen, never behind glass.
## LIGHT: the rig's painted two-tone light as a warm RIM from the open doors behind them; each
## figure gets its own copy of the people material with its own key direction.
## --no-figures skips them.

const Plan = preload("res://opera/plan.gd")
const Front = preload("res://opera/regions/front.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_LIGHT := {"coat": "#2a2a26", "hat": "#1a1a18", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#1c1e1e", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const RIM_MUL := Vector3(2.3, 1.7, 1.15)
const RIM_ADD := Vector3(0.26, 0.14, 0.04)
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := Plan.door_y()
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN_LIGHT]
	var i := 0
	for f in Front.FIGURES:
		var feet := Vector3(float(f[0]), y, -float(f[1]))
		# the light: the open doors behind the figure, a little above its chest (a 4th value in
		# FIGURES: the key's x, for a figure standing beside a door rather than in front of one)
		var kx: float = float(f[3]) if f.size() > 3 else clampf(float(f[0]), -9.0, 9.0)
		var src := Vector3(kx, y + 3.0, -(Plan.GLASS_D - 0.3))
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "orpheon_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	# the rig shader's key is a WORLD direction (the club's finding, club/actors/gate_people.gd): turn
	# the building-frame keys by this node's world basis once it is in the tree (the opera stands
	# unturned today, so this changes nothing unless it is installed turned)
	if is_inside_tree():
		_apply_keys.call_deferred()
	else:
		tree_entered.connect(func() -> void: _apply_keys.call_deferred(), CONNECT_ONE_SHOT)
	print("[orpheon_people] %d figures at the door (y %.1f)" % [i, y])


var _keys: Array = []


func _apply_keys() -> void:
	var bs := global_transform.basis.orthonormalized()
	for e in _keys:
		(e[0] as ShaderMaterial).set_shader_parameter("key_dir", (bs * (e[1] as Vector3)).normalized())


func _own_material(rig: Node, key: Vector3) -> void:
	var shared = PersonRig.person_material(rig.world)
	var mine: ShaderMaterial = shared.duplicate()
	mine.set_shader_parameter("key_dir", key)
	_keys.append([mine, key])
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
