extends SceneTree
## Integration checks for actual built geometry and the four inspection-camera presets.
## Godot --headless --path . --script res://blank/tools/check.gd -- --scene=blank
const Plan = preload("res://blank/plan.gd")
const Sim = preload("res://scripts/sim.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	Sim.shot_mode = true
	Sim.frozen = true
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	root.size = Vector2i(1672, 941)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(Sim.scene == "blank", "Expected the blank scene")
	for part in ["env", "foot", "body", "front", "crown"]:
		check(main.world.built.has(part), "Missing region: " + part)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var vertices := PackedVector3Array()
	for part in main.world.get_children():
		if part.name == "env":
			continue
		for mesh in part.find_children("*", "MeshInstance3D", true, false):
			if String(mesh.name) != "surfaces":
				continue
			for surface in mesh.mesh.get_surface_count():
				for p in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					lo = lo.min(p)
					hi = hi.max(p)
					vertices.append(p)
	check(vertices.size() > 0, "Building has no opaque geometry")
	check(is_equal_approx(lo.y, Plan.ground_y()), "Foundation is not at city ground")
	check(is_equal_approx(hi.y, Plan.mast_y()), "Crown is not at the planned height")
	check(maxf(absf(lo.x), absf(hi.x)) <= Plan.LOT * 0.5, "Building exceeds lot width")
	check(maxf(absf(lo.z), absf(hi.z)) <= Plan.LOT * 0.5, "Building exceeds lot depth")
	check(main.world.find_children("*", "Light3D", true, false).is_empty(), "Engine lights are not permitted")
	var rig = main.rig
	rig.home()
	var camera: Camera3D = main.look.camera
	var framed := true
	for p in vertices:
		var pixel := camera.unproject_position(p)
		if pixel.x < 24 or pixel.x > 1648 or pixel.y < 24 or pixel.y > 917:
			framed = false
			break
	check(framed, "Home must show every opaque vertex from the foot to the mast")
	Sim.shot_mode = false
	for key in [KEY_J, KEY_O, KEY_C]:
		rig.set_style(false)
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		rig._unhandled_input(event)
		check(rig.style and camera.projection == Camera3D.PROJECTION_FRUSTUM and is_zero_approx(camera.rotation.x), "Preset must preserve verticals")
		var expected := Plan.guest_y() + 32.0
		if key == KEY_O:
			expected = Plan.service_y() + 12.0
		if key == KEY_C:
			expected = Plan.top_y0() + 90.0
		check(is_equal_approx(camera.position.y, expected), "Wrong detail-preset height")
	Sim.shot_mode = true
	rig.home()
	print("[blank-check] %d checks, %d failures; bounds %s .. %s; height %.1f m" % [checks, failures, lo, hi, hi.y - lo.y])
	quit(0 if failures == 0 else 1)
