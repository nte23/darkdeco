extends Node3D
## Five static figures at BOURSE's rich door and on its landing (L4), from the game's own rig
## (scripts/actors/person_rig.gd), as press/actors/entry_people.gd: a broker coming out of the open
## middle door (a silhouette against the lobby's light), two talking by the west torch, one waiting
## on the dock by the east lamp standard, and (pass 5) THE DOORMAN beside the open bay. Feet and yaw from regions/door.gd FIGURES ([x, d, yaw]).
## LIGHT: the rig's painted two-tone light as a warm RIM from the door / canopy / lantern behind
## each figure; each figure gets its own copy of the people material with its own key direction.
## Never behind glass. Actor module contract (scripts/actors/actors.gd): setup(world, opts).
## --no-figures skips them.

const Plan = preload("res://exchange/plan.gd")
const Door = preload("res://exchange/regions/door.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

## fix round: faces and hands at the coat's value (faceless dark silhouettes, as the casino's figures)
const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#1d2124", "hand": "#1d2124", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_LIGHT := {"coat": "#2a2a26", "hat": "#1a1a18", "skin": "#24241f", "hand": "#24241f", "hair": "#0e0c0b",
	"trousers": "#1c1e1e", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const RIM_MUL := Vector3(2.3, 1.7, 1.15)
const RIM_ADD := Vector3(0.26, 0.14, 0.04)
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25
const SHADOW_COL := Color("#0a0e10")
const SHADOW_A := 0.95       ## fix round: 0.8 -> 0.95 and at least 2.6 m long, so it shows at ~28 m
const SHADOW_MIN := 2.6
const SHADOW_MAX := 7.0
## the light each figure is rimmed by: [x, height above L4, d]
## (pass 5: the canopy went; the two talkers are rimmed by the west torch, the doorman by the door)
## (fix round: the two talkers are keyed from the portal's outer step behind them, north, so seen from the
## dock and the start side they are dark with a thin warm rim; their shadows fall toward the camera)
const KEYS := [[0.0, 2.2, -39.5], [-15.0, 5.0, -45.5], [-14.0, 5.0, -45.5], [14.0, 12.5, -68.0], [0.0, 2.2, -39.5]]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := Plan.entry_y()
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN, MAN]
	# gate fix: each figure casts a painted shadow on the floor, away from the light behind it
	var shadows := Node3D.new()
	shadows.name = "door_shadows"
	add_child(shadows)
	var sb = world.new_builder(shadows, "door_shadows")
	var i := 0
	for f in Door.FIGURES:
		var feet := Vector3(float(f[0]), y, -float(f[1]))
		var kk: Array = KEYS[i % KEYS.size()]
		var src := Vector3(float(kk[0]), y + float(kk[1]), -float(kk[2]))
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "door_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_own_material(rig, key)
		_shadow(sb, feet, src, float(kk[1]))
		i += 1
	sb.commit()
	# fix round: the shadows draw after the floor's additive wash (same spot, otherwise the wash's warm
	# light was added on top of them and they vanished on the lit apron)
	var st: Array = [shadows]
	while not st.is_empty():
		var nd: Node = st.pop_back()
		if nd is GeometryInstance3D:
			(nd as GeometryInstance3D).sorting_offset = 40.0
		for c in nd.get_children():
			st.append(c)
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


## The figure's painted shadow on the floor (as tower/actors/entry_people.gd): a tapering strip
## straight away from its light, as long as the light's height makes it, fading out.
func _shadow(sb, feet: Vector3, src: Vector3, lamp_h: float) -> void:
	var away := Vector2(feet.x - src.x, feet.z - src.z)
	var dist := away.length()
	if dist < 0.1:
		return
	away /= dist
	var side := Vector2(-away.y, away.x)
	var ln := clampf(1.84 * dist / maxf(lamp_h - 1.84, 0.5), SHADOW_MIN, SHADOW_MAX)
	var f2 := Vector2(feet.x, feet.z)
	var y := feet.y + 0.1
	var pts := PackedVector3Array()
	var cols: Array = []
	for q in [[f2 + side * 0.22, 0.0], [f2 + away * ln + side * 0.32, 1.0], [f2 + away * ln - side * 0.32, 1.0], [f2 - side * 0.22, 0.0]]:
		var v: Vector2 = q[0]
		var t: float = q[1]
		pts.append(Vector3(v.x, y, v.y))
		cols.append(Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, SHADOW_A * (1.0 - t) * (1.0 - 0.5 * t)))
	sb.overlay_poly(pts, cols, 1.0, 0.45)
