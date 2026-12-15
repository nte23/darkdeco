extends SceneTree
## Native regression: high-speed follow, cockpit attachment, V input and camera clearance.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/camera_check.gd -- --scene=speeder --hud
## Windows: use the hidden-desktop runner required by AGENTS.md.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const CameraRig = preload("res://speeder/camera.gd")
var main: Node
var vehicle: CharacterBody3D
var rig: Node
var checks := 0
var failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)

func angle(a: Basis, b: Basis) -> float:
	return a.get_rotation_quaternion().angle_to(b.get_rotation_quaternion())

func key(pressed := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_V
	event.keycode = KEY_V
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func place(pitch := 0.0, roll_angle := 0.0) -> void:
	vehicle.state = Vehicle.State.Flight
	vehicle.pilot.hide_pilot()
	vehicle.driver.visible = true
	vehicle.dock.set_berthed(false)
	vehicle.global_position = Vector3(0, 1000, 0)
	vehicle.heading = 0.0
	vehicle.aim_yaw = 0.0
	vehicle.aim_pitch = pitch
	vehicle._visual_pitch = -pitch
	vehicle._visual_bank = 0.0
	vehicle.rotation = Vector3(0, -PI / 2.0, 0)
	vehicle.velocity = Vector3.ZERO
	vehicle.roll.reset(roll_angle)
	vehicle.reset_attitude()
	rig._update_view(0.0, true)

func cruise(pitch := 0.0, roll_angle := 0.0) -> void:
	place()
	vehicle.velocity = -vehicle.aim_basis().z * Vehicle.MAX_SPEED
	vehicle.advance(1.0 / 60.0, Vector3(0, 0, 1), false)
	vehicle.aim_pitch = pitch
	vehicle._visual_pitch = -pitch
	vehicle._flight_frame = Basis(Vector3.RIGHT, pitch)
	vehicle.velocity = -vehicle._flight_frame.z * Vehicle.MAX_SPEED
	vehicle.roll.reset(roll_angle)
	vehicle._update_visual(0.0)
	rig._update_view(0.0, true)

func visible_meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D and node.is_visible_in_tree() else 0
	for child in node.get_children():
		count += visible_meshes(child)
	return count

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("CAMERA CHECK requires a native display for captured input")
		quit(2)
		return
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 64
	Engine.max_fps = 600
	Sim.scene = "speeder"
	Sim.shot_mode = true
	Sim.frozen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	rig = main.rig
	vehicle.set_physics_process(false)
	rig.set_process(false)
	vehicle.adjust_speed_limit(100.0)
	check(not rig.first_person, "default is third-person chase")
	for fps in [30, 60, 144]:
		await _check_chase(fps, false)
		await _check_chase(fps, true)
	await _check_input_and_modes()
	await _check_cockpit_controls()
	await _check_cockpit_motion()
	await _check_clearance()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("CAMERA CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _check_chase(fps: int, turning: bool) -> void:
	cruise()
	var dt := 1.0 / float(fps)
	vehicle.velocity = Vector3(0, 0, -Vehicle.MAX_SPEED)
	var max_focus_error := 0.0
	var max_screen_error := 0.0
	var min_distance := INF
	var max_distance := 0.0
	var max_aim_error := 0.0
	var center := root.get_visible_rect().size * 0.5
	for i in fps * 3:
		await physics_frame
		if turning:
			vehicle.steer_mouse(Vector2(-1.1 * dt / CameraRig.SENS,
				sin(float(i) * dt * 2.0) * 0.65 * dt / CameraRig.SENS))
		vehicle.advance(dt, Vector3(0, 0, 1), false)
		rig._update_view(dt)
		var target: Vector3 = vehicle.focus_position()
		max_focus_error = maxf(max_focus_error, rig._focus.distance_to(target))
		max_screen_error = maxf(max_screen_error, rig.camera.unproject_position(target).distance_to(center))
		var distance: float = rig.camera.global_position.distance_to(target)
		min_distance = minf(min_distance, distance)
		max_distance = maxf(max_distance, distance)
		max_aim_error = maxf(max_aim_error, angle(rig.camera.global_basis, vehicle.aim_basis()))
	var label := "%s at %d Hz" % ["tight curves" if turning else "350 km/h straight", fps]
	print("CHASE ",label," focus=",max_focus_error," px=",max_screen_error," distance=",min_distance,"..",max_distance)
	check(max_focus_error < 0.05, label + ": focus does not trail vehicle")
	check(max_screen_error < 1.0, label + ": actual vehicle remains centred")
	check(min_distance > 10.0 and max_distance < 13.0, label + ": camera maintains chase distance")
	check(max_distance - min_distance < 0.1, label + ": speed and curves do not stretch camera boom")
	check(max_aim_error < 0.003, label + ": view retains responsive mouse aim")

func _check_input_and_modes() -> void:
	place()
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "native mouse capture available")
	var near_before: float = rig.camera.near
	var driver_pose: Transform3D = vehicle.driver.transform
	await key()
	check(rig.first_person and rig.is_cockpit_view(), "V enters cockpit while flying")
	check(rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "cockpit uses perspective lens")
	check(rig.camera.near <= 0.06, "cockpit near plane preserves close controls")
	check(visible_meshes(vehicle.driver.get("neck")) == 0, "cockpit hides own head and hat")
	check(vehicle.driver.is_visible_in_tree() and visible_meshes(vehicle.driver) > 0, "cockpit retains driver body and arms")
	check(vehicle.driver.transform.is_equal_approx(driver_pose), "switching does not move accepted driver pose")
	check(is_equal_approx(vehicle.speed_limit_kmh(), 350.0), "switching preserves selected speed limit")
	await key(true, true)
	check(rig.first_person, "key repeat does not repeatedly toggle views")
	await key(false)
	check(rig.first_person, "key release does not toggle views")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await key()
	check(rig.first_person, "released cursor ignores V")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	paused = true
	await key()
	paused = false
	check(rig.first_person, "paused game ignores V")
	vehicle.inspection = true
	await key()
	vehicle.inspection = false
	check(rig.first_person, "inspection mode does not change vehicle view preference")
	Sim.shot_mode = true
	await key()
	Sim.shot_mode = false
	check(rig.first_person, "frozen shot ignores V")
	vehicle.reset_at_dock()
	vehicle._update_visual(0.0)
	rig._update_view(0.0, true)
	check(rig.is_cockpit_view(), "cockpit also works while parked")
	vehicle.interact()
	rig._update_view(0.0, true)
	check(vehicle.is_walking() and not rig.is_cockpit_view(), "exiting uses third-person walking camera")
	check(rig.camera.projection == Camera3D.PROJECTION_FRUSTUM and is_equal_approx(rig.camera.near, near_before), "walking restores style projection and near plane")
	check(visible_meshes(vehicle.pilot.walker.rig.get("neck")) > 0, "walking detective keeps complete head")
	await key()
	check(rig.first_person, "V on foot leaves stored cockpit preference unchanged")
	var walker = vehicle.pilot.walker
	check(rig.is_walk_fpv() and not walker.rig.visible, "first person hides only the walking model")
	var eyes: Vector3 = walker.global_position + Vector3.UP * CameraRig.EYE_HEIGHT
	check(rig.camera.global_position.is_equal_approx(eyes), "walking eye level follows the pilot")
	for i in 2:
		for dy in [-2400, 4800]:
			var motion := InputEventMouseMotion.new()
			motion.relative = Vector2(0, dy)
			rig._unhandled_input(motion)
			rig._update_view(0.0, true)
			check(rig.camera.global_basis.z.y * signf(dy) > 0.99, "walk pitch reaches both limits without flipping")
			if rig.is_walk_fpv():
				check(rig.camera.global_position.is_equal_approx(eyes), "pitch keeps eyes still")
		await key()
		if i == 0:
			check(walker.rig.visible and not rig.is_walk_fpv(), "third person restores the detective")
	vehicle.interact()
	rig._update_view(0.0, true)
	check(rig.is_cockpit_view(), "re-entering restores cockpit preference")
	await key()
	check(not rig.first_person and not rig.is_cockpit_view(), "V switches back to chase")
	check(rig.camera.projection == Camera3D.PROJECTION_FRUSTUM and is_equal_approx(rig.camera.near, near_before), "chase restores lens settings")
	check(visible_meshes(vehicle.driver.get("neck")) > 0, "chase restores driver head and hat")
	rig.hud.visible = true
	rig._update_hud()
	check(rig.hud._keys.text.contains("V"), "HUD explains view toggle")
	Sim.shot_mode = true

func _check_cockpit_controls() -> void:
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rig.first_person = true
	for bank in [0.0, PI / 2.0, PI, -PI / 2.0]:
		for horizontal in [true, false]:
			cruise(0.0, bank)
			var view: Basis = rig.camera.global_basis
			var mouse := InputEventMouseMotion.new()
			mouse.relative = Vector2(30, 0) if horizontal else Vector2(0, -30)
			Input.parse_input_event(mouse)
			Input.flush_buffered_events()
			await process_frame
			await process_frame
			var direction: Vector3 = -vehicle.aim_basis().z
			var wanted := direction.dot(view.x if horizontal else view.y)
			var cross_axis := absf(direction.dot(view.y if horizontal else view.x))
			check(wanted > .007 and cross_axis < .002, "cockpit mouse %s remains screen-relative at bank %.0f" % ["right" if horizontal else "up", rad_to_deg(bank)])
	Sim.shot_mode = true

func _check_cockpit_motion() -> void:
	place()
	rig.first_person = true
	rig._update_view(0.0, true)
	var max_position_error := 0.0
	var max_angle_error := 0.0
	var max_scale_error := 0.0
	for fps in [30, 60, 144]:
		cruise(PI / 2.0)
		var dt := 1.0 / float(fps)
		for i in fps * 4:
			await physics_frame
			vehicle.steer_mouse(Vector2(-0.2 * dt / CameraRig.SENS, -TAU * dt / (4.0 * CameraRig.SENS)))
			vehicle.advance(dt, Vector3(0, 0, 1), false, 1.0)
			rig._update_view(dt)
			var eye: Transform3D = vehicle.cockpit_transform()
			max_position_error = maxf(max_position_error, rig.camera.global_position.distance_to(eye.origin))
			max_angle_error = maxf(max_angle_error, angle(rig.camera.global_basis, eye.basis))
			max_scale_error = maxf(max_scale_error, rig.camera.global_basis.get_scale().distance_to(Vector3.ONE))
	check(max_position_error < 0.01, "cockpit stays attached at full speed through loops and roll")
	check(max_angle_error < 0.003, "cockpit follows full hull attitude without rotation lag")
	check(max_scale_error < 0.001, "cockpit camera retains unit scale")
	check(visible_meshes(vehicle.driver.get("neck")) == 0, "head remains hidden throughout cockpit flight")
	rig.first_person = false
	place()
	check(visible_meshes(vehicle.driver.get("neck")) > 0, "returning from rolled cockpit restores driver visibility")

func _check_clearance() -> void:
	place()
	var target: Vector3 = vehicle.focus_position()
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 20, 0.1)
	collision.shape = box
	wall.add_child(collision)
	main.add_child(wall)
	wall.global_position = target + Vector3(0, 2, 5)
	await physics_frame
	await physics_frame
	rig._update_view(1.0 / 60.0, true)
	check(rig.camera.global_position.z < target.z + 4.75, "chase stops before wall with clearance")
	check(rig.camera.unproject_position(target).distance_to(root.get_visible_rect().size * .5) < 1.0, "blocked chase still frames current vehicle")
	# A grazing obstruction misses the centre ray but overlaps the camera volume.
	box.size = Vector3(0.1, 20, 1.0)
	wall.global_position = target + Vector3(0.25, 2, 8)
	await physics_frame
	await physics_frame
	rig._update_view(1.0 / 60.0, true)
	check(rig.camera.global_position.z < target.z + 8.0, "camera volume detects grazing wall missed by centre ray")
	wall.queue_free()
	await physics_frame
	await physics_frame
	rig._update_view(1.0 / 60.0, true)
	check(rig.camera.global_position.distance_to(target) > 11.0, "clear chase restores normal distance")
