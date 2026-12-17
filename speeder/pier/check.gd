extends SceneTree
## macOS: godot --headless --path . --script res://speeder/pier/check.gd -- --scene=pier --no-hud
## Add --pier-fleet to walk the extended deck and fly every workshop body.
const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Session = preload("res://speeder/variants/session.gd")
const DT := 1.0 / 60.0
const BAYS := {"Atlas": 0.0, "Velour": 6.6, "Speedster": -6.6}
var fleet := OS.get_cmdline_user_args().has("--pier-fleet")
var vehicle
var homes := {}
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)


func tick(frames: int, command := Vector3.ZERO, brake := false) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, brake)


func run() -> void:
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Sim.scene = "pier"
	Sim.shot_mode = true
	Sim.frozen = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	var motors := main.find_children("Rotors", "", true, false)
	var bays := {}
	if fleet:
		for i in range(3, Session.IDS.size()):
			var title := String(Session.TITLES[i]).get_slice(" · ", 0).capitalize()
			bays[title] = (2 + (i - 3) % 5) * (6.6 if i < 8 else -6.6)
	bays.merge(BAYS)  # Keep the Speedster's full-speed reset test last.
	if vehicle == null or motors.size() != bays.size():
		push_error("Expected one pier controller and %d rotor assemblies" % bays.size())
		quit(1)
		return
	vehicle.set_physics_process(false)
	var use_upright := OS.get_cmdline_user_args().has("--upright-flight")
	check(vehicle.upright_flight() == use_upright, "pier defaults to the original Speedster handling")
	var spawn: Vector3 = vehicle.pilot.walker.global_position
	check(vehicle.is_walking() and get_nodes_in_group("player").size() == 1, "one detective on foot")
	check(vehicle.prompt_text().contains("Atlas"), "F can board Atlas at spawn")
	check(vehicle.prompt_text().contains("P ·") and vehicle.deck.fleet == fleet, "P offers the other pier layout")
	if fleet:
		_check_aisles(spawn)
	for motor in motors:
		var model: Node3D = motor.get_parent()
		homes[motor] = model.global_position
		check(model.is_visible_in_tree(), "every parked car is visible")
		if absf(model.global_position.x) < 7.0:
			check(root.get_camera_3d().is_position_in_frustum(model.global_position), "three central cars visible from spawn")
		check(is_zero_approx(motor.angular_speed), "unoccupied fans start at rest")
	for model_name in bays:
		await exercise(model_name, bays[model_name])
	vehicle.reset_at_dock()
	await tick(180)
	check(vehicle.is_walking() and vehicle.pilot.walker.global_position.distance_to(spawn) < 0.1,
		"reset restores the detective to the pier")
	check_parked()
	if fleet:
		# Use the actual P handler once. Restore shot mode before deferred reload.
		var event := InputEventKey.new()
		event.pressed = true
		event.physical_keycode = KEY_P
		Sim.shot_mode = false
		vehicle._unhandled_input(event)
		Sim.shot_mode = true
		for i in 5:
			await process_frame
		vehicle = get_first_node_in_group("speeder_vehicle")
		check(vehicle != null and vehicle.is_walking() and not vehicle.deck.fleet
			and vehicle.unattended.size() == 2, "P restores the three-car pier on foot")
	print("PIER CHECK: %d/%d passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_aisles(spawn: Vector3) -> void:
	var walker: CharacterBody3D = vehicle.pilot.walker
	for z: float in [spawn.z, 6.9]:
		var pose := Transform3D(Basis.IDENTITY, Vector3(-40, 5.1, z))
		check(not walker.test_move(pose, Vector3.RIGHT * 80), "continuous walking aisle at z=%s" % z)
		check(walker.test_move(pose, Vector3.LEFT * 5), "west end guarded")
		pose.origin.x = 40
		check(walker.test_move(pose, Vector3.RIGHT * 5), "east end guarded")
	for x: float in [-39.6, 0.0, 39.6]:
		var pose := Transform3D(Basis.IDENTITY, Vector3(x, 5.1, spawn.z))
		check(walker.test_move(pose, Vector3.FORWARD * 3), "front barrier closes at x=%s" % x)
		pose.origin.z = 6.9
		check(walker.test_move(pose, Vector3.BACK * 2), "rear rail protects x=%s" % x)


func check_parked(active = null) -> void:
	for motor in homes:
		if motor == active:
			continue
		check(motor.get_parent().global_position.distance_to(homes[motor]) < 0.05,
			"parked model stays in its own bay at boarding height")
		check(is_zero_approx(motor.angular_speed), "parked rotors spin down independently")


func exercise(model_name: String, x: float) -> void:
	if fleet:
		var at := Vector3(x, 5.1, -6.15)
		vehicle.pilot.show_at(at, 0.0)
		check(vehicle.prompt_text().containsn(model_name), model_name + " selectable from the aisle")
		var hit := KinematicCollision3D.new()
		var reached: bool = vehicle.pilot.walker.test_move(Transform3D(Basis.IDENTITY, at), Vector3.BACK * 6.0, hit)
		check(reached, model_name + " solid hull stops the walking capsule")
		if reached:
			vehicle.pilot.show_at(at + hit.get_travel(), 0.0)
			check(vehicle.prompt_text().containsn(model_name), model_name + " still selectable against the nose")
	vehicle.pilot.show_at(Vector3(x + 2.55, 5.02, 1.17), 0.0)
	await physics_frame
	check(vehicle.prompt_text().containsn(model_name), model_name + " boarding prompt")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and vehicle.model_name == model_name and absf(vehicle.global_position.x - x) < 0.1,
		model_name + " boarded from its own side")
	var portrait := vehicle.driver.get_node_or_null("pelvis/torso/neck/DetectiveFace") as Node3D
	check(portrait != null and portrait.is_visible_in_tree(), model_name + " seated detective")
	vehicle.set_cockpit_view(true)
	check(portrait != null and not portrait.is_visible_in_tree(), model_name + " cockpit hides face")
	vehicle.set_cockpit_view(false)
	check(portrait != null and portrait.is_visible_in_tree(), model_name + " exterior restores face")
	var motor = vehicle._geometry.get_node("Rotors")
	check(absf(homes[motor].x - x) < 0.1, model_name + " keeps its own rotors")
	await tick(1)
	check(vehicle._pose_clear(vehicle.global_position, vehicle.heading), model_name + " clears its neighbours and deck")
	var first: float = motor.angular_speed
	await tick(119)
	var idle: float = motor.angular_speed
	check(first > 0.0 and first < idle, model_name + " spools up gradually while parked")
	vehicle.adjust_speed_limit(20.0)
	await tick(30)
	check(absf(motor.angular_speed - idle) < 0.001, "speed limit alone leaves idle unchanged")
	var left: float = motor.get_node("Left").rotation.x
	var right: float = motor.get_node("Right").rotation.x
	await tick(10)
	var dl := angle_difference(left, motor.get_node("Left").rotation.x)
	var dr := angle_difference(right, motor.get_node("Right").rotation.x)
	check(dl * dr < 0.0, model_name + " front blades counter-rotate")
	await tick(30, Vector3.UP)
	var moving: float = motor.angular_speed
	check(vehicle.is_flying() and vehicle.maneuver_speed() > 0.0 and moving > idle,
		model_name + " gains rotor speed with actual travel")
	check_parked(motor)
	await tick(90, Vector3.ZERO, true)
	check(motor.angular_speed > 0.0 and motor.angular_speed < moving, model_name + " brakes back to idle")
	vehicle.interact()
	await tick(180)
	if vehicle.state == Vehicle.State.Docked:
		vehicle.interact()
	check(vehicle.is_walking() and not vehicle.driver.visible, model_name + " can land and disembark")
	# In the full line, also check forward takeoff, including the outermost bays.
	if fleet or model_name == "Speedster":
		vehicle.interact()
		await tick(100, Vector3(0, 0, 1))
		check(vehicle.global_position.z < -8.0 and motor.angular_speed > moving,
			model_name + " clears the launch rail under forward thrust")
		if model_name != "Speedster":
			vehicle.reset_at_dock()
			await tick(180)
			check_parked()
			return
		var cruise: float = motor.angular_speed
		# The original engine approaches cruise exponentially.
		await tick(160 if vehicle.upright_flight() else 240, Vector3(0, 0, 1))
		check(vehicle.maneuver_speed() * 3.6 > 349.0 and motor.angular_speed > cruise,
			"both the craft and rotors accelerate up to 350 km/h")
		check_parked(motor)
