extends Node3D
## Four static figures at THE MONTFORT's rich door (regions/front.gd), from the game's own rig
## (scripts/actors/person_rig.gd), copied from press/actors/entry_people.gd: the doorman beside his
## lectern at the door (pass 5: he stands at the door, Plan.LECTERN beside him), a resident leaving through the door, one going in, the chauffeur by the parked car. All
## outside, in the hole or on the landing: never behind glass. Feet and yaw: FIGURES
## ([x, d, yaw]; yaw 0 faces south, toward the street).
## LIGHT: the rig's painted two-tone light as a warm RIM from the nearest source (the lobby's
## doorway, a lantern), each figure with its own copy of the people material.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://apartments/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const FIGURES := [[-5.6, -36.5, 0.12], [-1.7, -36.6, 0.08], [1.5, -37.6, 3.0], [-30.4, -47.6, -1.25]]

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
	var door := Vector3(0, y + 4.0, -(Plan.block_front() + Plan.DOOR_HOLE_D))
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN]
	var i := 0
	for f in FIGURES:
		var feet := Vector3(float(f[0]), y, -float(f[1]))
		# the light: the nearer of the lobby's doorway and the two lanterns
		var src := door
		for lp in Plan.LAMPS:
			var lpos := Vector3(lp.x, y + Plan.LAMP_H, -lp.y)
			if feet.distance_to(lpos) < feet.distance_to(src):
				src = lpos
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "door_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	print("[door_people] %d figures at the door (y %.1f)" % [i, y])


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
