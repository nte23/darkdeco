extends Node3D
## ESTREL & CIE (pass 3): four static figures at THE RICH DOOR and on the landing, from the game's own
## rig (scripts/actors/person_rig.gd), as press/actors/entry_people.gd: the doorman beside the lit
## doorway, two clients talking on the landing, one walking in. Feet and yaw from Plan.FIGURES
## ([x, d, yaw] at entry_y(); yaw 0 faces out of the door, local south).
## LIGHT: the rig's painted two-tone light (detail 1) as a warm RIM from the doorway behind them;
## each figure gets its own copy of the people material with its own key direction. Never behind
## glass. Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://auction/plan.gd")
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
	var y := Plan.entry_y()
	var zd := -Plan.BODY_D0 - Plan.REVEAL * Plan.REVEALS     ## the door plane (z)
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN_LIGHT]
	var i := 0
	for f in Plan.FIGURES:
		var feet := Vector3(float(f[0]), y, -float(f[1]))
		# the light: the doorway behind the figure, a little above its chest
		var src := Vector3(clampf(float(f[0]), -3.5, 3.5), y + 4.0, zd)
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		# the key is a world direction: turn it with the building (its front faces world west there)
		if is_inside_tree():
			key = (global_transform.basis.orthonormalized() * key).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "door_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	print("[door_people] %d figures at ESTREL's door (y %.1f)" % [i, y])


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
