extends Node3D
## THE QUORUM (pass 3): four static figures at the rich door and on the landing, from the game's
## own rig (scripts/actors/person_rig.gd), as press/actors/entry_people.gd: the doorman beside the
## members' door, a member walking in, a chauffeur by the landing bay, a man on the apron looking
## out at VALMONT. Feet and yaw: club/plan.gd FIGURES ([x, d, yaw], yaw 0 = facing out of the
## front), all at gate_y(). Never behind glass.
## LIGHT: the rig's painted two-tone light (detail 1) as a warm RIM from the door behind them (or,
## on the apron, the nearer torchere); each figure has its own copy of the people material.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://club/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
## gate fix round: a thin warm rim only (the figures read tan all over in the city)
const RIM_MUL := Vector3(1.6, 1.3, 1.02)
const RIM_ADD := Vector3(0.08, 0.04, 0.01)
const SHADOW_MUL := Vector3(0.7, 0.72, 0.76)
const RIM_EDGE := 0.45     ## pass 5: 0.14 -> 0.45, only the faces turned to the light: a rim, not a lit side

var _keys: Array = []   ## [material, key in this node's (the building's) local frame]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := Plan.gate_y()
	var cfgs := [MAN]
	var i := 0
	for f in Plan.FIGURES:
		var x: float = f[0]
		var d: float = f[1]
		var feet := Vector3(x, y, -d)
		# the light behind: the members' door (transom and sidelights) for the court, the nearer
		# torchere for the apron
		var src := Vector3(clampf(x, -3.0, 3.0), y + 7.0, -(Plan.court_d1() - 0.2))
		if d < -Plan.HALF_A:
			src = Vector3(signf(x) * Plan.TORCH.x, y + Plan.TORCH.z + 1.3, -(-Plan.HALF_A - Plan.APRON_OUT + Plan.TORCH.y))
		elif d > Plan.court_d1() - 0.3:
			# pass 5 fix round: the doorman in the ajar doorway: the lobby's light is behind him
			src = Vector3(x, y + 2.0, -(Plan.court_d1() + Plan.LOBBY_D))
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "gate_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	# key_dir is a WORLD direction: the building is turned (installed front east), so the local key
	# is turned with it once this node is in the tree (the cause of the light backs in the city)
	# (deferred: the open world may turn the building's node after adding it)
	if is_inside_tree():
		_apply_keys.call_deferred()
	else:
		tree_entered.connect(func() -> void: _apply_keys.call_deferred(), CONNECT_ONE_SHOT)
	print("[gate_people] %d figures at the members' door (y %.1f)" % [i, y])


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


func _apply_keys() -> void:
	var bs := global_transform.basis.orthonormalized()
	for e in _keys:
		(e[0] as ShaderMaterial).set_shader_parameter("key_dir", (bs * (e[1] as Vector3)).normalized())
