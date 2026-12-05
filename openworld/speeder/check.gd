extends SceneTree
## Scene 7 integration check against real city geometry and the playable speeder.
## macOS: GODOT --path . --position -2500,-2500 --script res://openworld/speeder/check.gd -- --scene=openworld --no-hud --buildings-watch=0
## Windows: use the hidden-desktop runner required by AGENTS.md.
## A native display is required for captured-input checks; no editor/import pass is needed.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Collisions = preload("res://openworld/speeder/collisions.gd")
const Roll = preload("res://speeder/roll.gd")
const Plan = preload("res://openworld/plan.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle: CharacterBody3D
var registry: Node
var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)


func tick(frames: int, command := Vector3.ZERO, brake := false, roll_input := 0.0) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, brake, roll_input)


func key(code: int, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	await process_frame


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a native test window; headless Godot does not support captured input")
		quit(2)
		return
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 64
	Engine.max_fps = 120
	Sim.scene = "openworld"
	Sim.shot_mode = true
	Sim.frozen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	# Keep unrelated OS hotkeys from quitting/switching this input test. The
	# vehicle and camera still receive the actual captured flight events below.
	main.set_process_unhandled_input(false)
	var menu := main.get_node_or_null("SceneMenu")
	if menu != null:
		menu.set_process_input(false)
	vehicle = get_first_node_in_group("speeder_vehicle")
	registry = get_first_node_in_group("speeder_berths")
	if vehicle == null or registry == null:
		push_error("Open-world speeder or berth registry is missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(vehicle.world_mode, "scene 7 selects world controller")
	check(vehicle.is_walking(), "spawn beside the parked speeder on foot")
	check(registry.home().id == "meridian_plaza", "home is the MERIDIAN forecourt")
	check(vehicle.global_position.distance_to(registry.home().position) < .02, "ship parks at MERIDIAN")
	check(get_nodes_in_group("player").size() == 1, "one active player identity")
	check(not vehicle.driver.visible and vehicle.pilot.visible, "on-foot and seated representations do not overlap")
	check(vehicle.pilot.walker.global_position.distance_to(registry.home().exit) < .05, "player spawns at supported boarding point")
	check(vehicle.pilot.walker.rig.global_basis.get_scale().is_equal_approx(Vector3.ONE), "walking detective remains normal size")
	check(vehicle.assembly.get_node("Model").global_basis.get_scale().is_equal_approx(Vector3.ONE * .8), "speeder remains at approved scale")
	_check_berths()
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "native input is captured")
	await key(KEY_F, true)
	await key(KEY_F, false)
	check(vehicle.state == Vehicle.State.Docked, "F enters the parked world speeder")
	await key(KEY_SPACE, false)
	await key(KEY_SPACE, true)
	check(vehicle.state == Vehicle.State.Docked, "Space keeps a ground-parked speeder parked")
	await key(KEY_SPACE, false)
	await _check_ground_departure()
	await _check_full_roll()
	await _check_all_approaches()
	vehicle.reset_at_dock()
	check(vehicle.is_walking() and vehicle.berth.id == "meridian_plaza", "R reset returns to MERIDIAN on foot")
	await finish()


func _check_berths() -> void:
	var space := root.world_3d.direct_space_state
	# New destinations such as the Mail Yard use exact architectural collision
	# instead of authored walk navigation; both can support a safe exit.
	var surface_mask := Collisions.WALK_LAYER | Collisions.FLIGHT_LAYER
	var hull := CylinderShape3D.new()
	hull.height = 6.7
	hull.radius = 1.31
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = .26
	check(registry.berths.size() >= 3, "existing handbuilt and generated docks are registered")
	var ids: Dictionary = {}
	for berth: Dictionary in registry.berths:
		check(not ids.has(berth.id), "unique berth id " + berth.id)
		ids[berth.id] = true
		var basis := Basis(Vector3.UP, float(berth.heading) - PI / 2.0)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = hull
		query.collision_mask = surface_mask
		query.margin = .025
		query.exclude = [vehicle.get_rid()]
		query.transform = Transform3D(basis * Basis(Vector3.BACK, PI / 2.0),
			berth.position + basis * Vector3(.3428, .93, 0))
		check(space.intersect_shape(query, 12).is_empty(), "clear full-roll hull at " + berth.id)
		var safe_exits := 0
		for exit: Vector3 in registry.exit_points(berth, berth.heading):
			var ray := PhysicsRayQueryParameters3D.create(exit + Vector3.UP * .15,
				exit - Vector3.UP * .25, surface_mask)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y - float(berth.deck_y)) > .06:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = capsule
			q.collision_mask = surface_mask
			q.margin = .01
			q.transform = Transform3D(Basis.IDENTITY, exit + Vector3.UP * .92)
			if space.intersect_shape(q, 4).is_empty():
				safe_exits += 1
		check(safe_exits > 0, "supported and unobstructed exit at " + berth.id)


func _place_flight(at: Vector3, yaw: float) -> void:
	vehicle.pilot.hide_pilot()
	vehicle.driver.visible = true
	vehicle.state = Vehicle.State.Flight
	vehicle.global_position = at
	vehicle.velocity = Vector3.ZERO
	vehicle.heading = yaw
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = 0.0
	vehicle.rotation = Vector3(0, yaw - PI / 2.0, 0)
	vehicle._visual_pitch = 0.0
	vehicle._visual_bank = 0.0
	vehicle.roll.reset()
	vehicle.reset_attitude()
	vehicle._invalidate_candidate()


func _check_ground_departure() -> void:
	for code in [KEY_W, KEY_E]:
		vehicle.reset_at_dock()
		await key(KEY_F, true)
		await key(KEY_F, false)
		check(vehicle.state == Vehicle.State.Docked and vehicle.is_ground_parked(), "ground parking before " + OS.get_keycode_string(code))
		var start := vehicle.global_position
		await key(code, true)
		await physics_frame
		vehicle._physics_process(DT)
		await key(code, false)
		check(vehicle.state == Vehicle.State.Flight, "direct ground departure with " + OS.get_keycode_string(code))
		check(vehicle._route.is_empty(), "ground departure does not start an assisted route")
		check(vehicle.velocity.length() > 0.05, "ground departure responds immediately with " + OS.get_keycode_string(code))
		if code == KEY_E:
			check(vehicle.global_position.y > start.y, "E rises directly from the parking surface")


func _settle_route() -> void:
	for i in 900:
		if vehicle.state not in [Vehicle.State.Docking, Vehicle.State.Undocking]:
			return
		await tick(1)


func _check_full_roll() -> void:
	_place_flight(Vector3(0, Plan.top_y() + 100.0, 0), 0.0)
	await physics_frame
	vehicle.adjust_speed_limit(100.0)
	vehicle.velocity = Vector3(0, 0, -Vehicle.MAX_SPEED)
	await tick(1, Vector3(0, 0, 1))
	var seated_transform: Transform3D = vehicle.driver.transform
	var start := vehicle.global_position
	await key(KEY_W, true)
	for code in [KEY_D, KEY_A]:
		vehicle.roll.reset()
		var turned := 0.0
		await key(code, true)
		for i in 300:
			await physics_frame
			var before: float = vehicle.roll.angle
			vehicle._physics_process(DT)  # Actual keyboard mapping, with automatic ticks disabled.
			turned += wrapf(vehicle.roll.angle - before, -PI, PI)
		await key(code, false)
		check(turned < -TAU if code == KEY_D else turned > TAU, "unrestricted full turn from key " + OS.get_keycode_string(code))
		check(Vector2(vehicle.global_position.x - start.x, vehicle.global_position.y - start.y).length() < .02, "roll key does not silently strafe or climb during forward flight")
	await key(KEY_W, false)
	await tick(180, Vector3(0, 0, 1))
	var held: float = vehicle.roll.angle
	var recovered_up: float = vehicle.cockpit_transform().basis.y.dot(Vector3.UP)
	await tick(120, Vector3(0, 0, 1))
	if vehicle.upright_flight():
		check(recovered_up > .995 and vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999,
			"released combined attitude recovers upright at flying speed")
	else:
		check(absf(wrapf(vehicle.roll.angle - held, -PI, PI)) < .00001, "classic released roll holds its angle at flying speed")
		check(absf(held) > .1, "classic fast flight retains deliberate bank")
	check(vehicle.driver.transform.is_equal_approx(seated_transform), "driver stays fitted to the rolling assembly")
	check(vehicle.driver.global_basis.get_scale().is_equal_approx(Vector3.ONE), "rolling does not scale the driver")
	var camera := root.get_camera_3d()
	check(camera.global_basis.y.dot(vehicle.cockpit_transform().basis.y) > .999, "camera settles above the rolled ship")
	var combined: Basis = vehicle._flight_frame * Basis(Vector3.BACK, vehicle.roll.angle + vehicle._visual_bank)
	check(vehicle.assembly.global_basis.y.dot(combined.y) > .999
		and (-vehicle.assembly.global_basis.x).dot(-combined.z) > .999,
		"visible assembly follows the combined flight and roll attitude")
	check(vehicle.hull_shape.shape is CylinderShape3D, "roll-safe hull envelope is active")
	vehicle.roll.rate = Roll.MAX_RATE
	await tick(360, Vector3.ZERO, true)
	check(absf(vehicle.roll.rate) < .001 and vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "Space braking stops motion and restores upright hover")


func _check_all_approaches() -> void:
	# Keep all original destinations and four incoming headings as real-world probes.
	# The selected pose/exit is now discovered from the nearby physical surface.
	for berth: Dictionary in registry.berths:
		for yaw in [0.0, PI / 2.0, PI, -PI / 2.0]:
			_place_flight(berth.position + Vector3.UP * 4.0, yaw)
			await physics_frame
			check(vehicle.docking_obstacle().is_empty(), "heading accepted at %s / %.0f" % [berth.id, rad_to_deg(yaw)])
			vehicle.interact()
			check(vehicle.state == Vehicle.State.Docking, "clear assisted route at %s / %.0f" % [berth.id, rad_to_deg(yaw)])
			if vehicle.state != Vehicle.State.Docking:
				print("ROUTE REJECTED ", berth.id, " yaw=", yaw, " reason=", vehicle.status_text())
				continue
			var selected: Dictionary = vehicle.berth.duplicate()
			var offset: Vector3 = selected.position - berth.position
			check(Vector2(offset.x, offset.z).length() <= 14.0, "nearby surface selected at " + berth.id)
			check(bool(selected.get("dynamic", false)), "physical surface discovery at " + berth.id)
			await _settle_route()
			check(vehicle.state == Vehicle.State.Docked, "dock completes at %s / %.0f" % [berth.id, rad_to_deg(yaw)])
			check(vehicle.global_position.distance_to(selected.position) < .02, "discovered parking pose at " + berth.id)
			check(vehicle.landing.validate(vehicle.berth), "supported clear landing and exit at " + berth.id)
		if vehicle.state == Vehicle.State.Docked:
			var deck_y: float = vehicle.berth.deck_y
			vehicle.interact()
			check(vehicle.is_walking(), "safe exit from " + berth.id)
			await tick(30)
			check(vehicle.pilot.walker.is_on_floor(), "walker stands on actual dock at " + berth.id)
			check(absf(vehicle.pilot.walker.global_position.y - deck_y) < .06, "walker deck height at " + berth.id)
			vehicle.interact()
			check(vehicle.state == Vehicle.State.Docked, "re-enter from " + berth.id)
		print("CHECKED PLATFORM ", berth.id)


func finish() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("WORLD SPEEDER CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
