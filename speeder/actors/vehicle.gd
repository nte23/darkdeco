extends CharacterBody3D
## Scene-local flight / berth controller. Geometry and the established seated fit stay intact.
const Sim = preload("res://scripts/sim.gd")
const Model = preload("res://speeder/model.gd")
const Driver = preload("res://speeder/driver.gd")
const Pilot = preload("res://speeder/pilot.gd")
const Dock = preload("res://speeder/actors/dock.gd")
const Roll = preload("res://speeder/roll.gd")
const Dynamics = preload("res://speeder/flight_dynamics.gd")
const BODY_PIVOT := Vector3(0.3428, 0.93, 0.0)
enum State { Flight, Docking, Docked, Undocking, Walking }
const HOVER_HEIGHT := 0.72 * Model.SCALE
const MAX_SPEED := Dynamics.MAX_SPEED_KMH / 3.6
const SPEED_LIMITS_KMH := [5, 10, 20, 35, 50, 75, 100, 125, 150, 175, 200, 225, 250, 275, 300, 325, 350]
const REVERSE_SPEED := 3.2
const STRAFE_SPEED := 5.0
const CLIMB_SPEED := 5.0
const DOCK_SPEED := 2.5
const DOCK_SECONDS := 1.8
const UNDOCK_SECONDS := 1.7

var assembly: Node3D
var driver: Node3D
var pilot: Node3D
var dock: Node3D
var rear_lights: Node3D
var rear_light_on := true
var speed_limit_index := 7  # Start at 125 km/h; fine steps near walking speed for landing.
var _speed_scroll := 0.0
var state := State.Docked
var heading := PI / 2.0
# Assigning the public angles resets the aim frame for parking / test poses. Mouse
# steering itself composes local rotations on a full basis, including through poles.
var aim_yaw := PI / 2.0:
	set(value):
		aim_yaw = value
		_aim_dirty = true
var aim_pitch := 0.0:
	set(value):
		aim_pitch = value
		_aim_dirty = true
var _aim_frame := Basis.IDENTITY
var _aim_dirty := true
var _flight_frame := Basis.IDENTITY
var _flight_ready := false
var inspection := false
var world_mode := false
var roll = Roll.new()
var hull_shape: CollisionShape3D
var _shadow_node: Node3D
var _space_held := false
var _space_armed := true
var _transition_time := 0.0
var _transition_from := Vector3.ZERO
var _transition_yaw := 0.0
var _notice := ""
var _notice_time := 0.0
var _show_driver := true
var _cockpit_view := false
var _head_was_visible := true
var _visual_pitch := 0.0
var _visual_bank := 0.0
var _motion_speed := 0.0
var _level_heading := PI / 2.0
var _hover_heading := PI / 2.0
var _hover_active := false
var _steering_view_bank := 0.0
var _steering_idle := 10.0
var _level_idle := 10.0
var _hover_level_strength := 1.0


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-speeder"):
		set_physics_process(false)
		return
	add_to_group("speeder_vehicle")
	inspection = opts.has("inspect") or opts.has("pose") or opts.has("free")
	_show_driver = not opts.has("no-driver")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0 if inspection else 4
	collision_mask = 0 if inspection else 1
	safe_margin = 0.025
	assembly = Node3D.new()
	assembly.name = "Speeder"
	add_child(assembly)
	var geometry := Node3D.new()
	geometry.name = "Model"
	assembly.add_child(geometry)
	geometry.scale = Vector3.ONE * Model.SCALE
	_build_model(world, geometry)
	driver.visible = _show_driver
	set_rear_light(not opts.has("no-rear-light"))
	_shadow(world)
	if not inspection:
		# Measured envelope of all model/driver vertices around the longitudinal axis.
		# This cylinder covers every roll angle, including the aerials and occupant.
		hull_shape = CollisionShape3D.new()
		hull_shape.name = "HullCollision"
		var hull := CylinderShape3D.new()
		hull.height = 6.7
		hull.radius = 1.31
		hull_shape.shape = hull
		hull_shape.position = BODY_PIVOT
		hull_shape.rotation.z = PI / 2.0
		add_child(hull_shape)
		pilot = Pilot.new()
		pilot.name = "PilotOnFoot"
		# The walker must not inherit the moving vehicle transform.
		get_parent().add_child(pilot)
		pilot.setup(world, 1.0 if world_mode else 0.0)
		dock = get_tree().get_first_node_in_group("speeder_dock")
		reset_at_dock()
		if opts.has("start-flight"):
			state = State.Flight
			global_position = Dock.BERTH + Vector3(13.0, 0.0, 0.0)
			dock.set_berthed(false)
		if opts.has("start-walking"):
			_exit_vehicle()
	else:
		position.y = HOVER_HEIGHT
		set_physics_process(false)
	if opts.has("inside-check"):
		load("res://tower/regions/env.gd")._inside_check(assembly)
	_update_visual(0.0)


## Body selection is independent of the shared flight controller and seated rig.
func _build_model(world, geometry: Node3D) -> void:
	rear_lights = Model.build(world, geometry)
	driver = Driver.build(world, assembly, geometry, 1.0 if world_mode else 0.0)


func reset_at_dock() -> void:
	_steering_idle = 10.0
	_level_idle = 10.0
	_hover_level_strength = 1.0
	state = State.Docked
	global_position = Dock.BERTH
	heading = PI / 2.0
	aim_yaw = heading
	aim_pitch = 0.0
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	_visual_pitch = 0.0
	_visual_bank = 0.0
	roll.reset()
	assembly.rotation = Vector3.ZERO
	_space_armed = not _space_held and not Input.is_physical_key_pressed(KEY_SPACE)
	if is_instance_valid(pilot):
		pilot.hide_pilot()
	if is_instance_valid(driver):
		driver.visible = _show_driver
	if is_instance_valid(dock):
		dock.set_berthed(true)
	_notice_time = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode or not is_instance_valid(assembly):
		return
	if event is InputEventKey:
		if event.physical_keycode == KEY_SPACE:
			_space_held = event.pressed
			if not event.pressed:
				_space_armed = true
		if not event.pressed or event.echo:
			return
		if event.physical_keycode == KEY_L:
			set_rear_light(not rear_light_on)
		if inspection or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		match event.physical_keycode:
			KEY_F: interact()
			KEY_SPACE:
				if state == State.Docked and _space_armed:
					begin_undock()
				_space_armed = false


func _physics_process(delta: float) -> void:
	if inspection or Sim.shot_mode:
		return
	var command := Vector3.ZERO  # strafe, vertical, forward
	var roll_input := 0.0
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if captured:
		command.x = float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
		roll_input = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		command.y = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		command.z = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	if not Input.is_physical_key_pressed(KEY_SPACE):
		_space_held = false
		_space_armed = true
	advance(delta, command, Input.is_physical_key_pressed(KEY_SPACE) or not captured, roll_input)


## Explicit command input keeps physics independent of keyboard layout and test frame rate.
func advance(delta: float, command: Vector3, brake: bool, roll_input := 0.0) -> void:
	_notice_time = maxf(0.0, _notice_time - delta)
	match state:
		State.Flight:
			_fly(delta, command, brake, roll_input)
		State.Docking, State.Undocking: _berth_transition(delta)
		State.Docked, State.Walking:
			velocity = Vector3.ZERO
			global_position = Dock.BERTH
			rotation.y = 0.0
			if is_walking() and pilot.walker.global_position.y < Dock.DECK_Y - 0.65:
				pilot.show_at(Dock.EXIT, PI / 2.0)
	_update_visual(delta)


func speed_limit_kmh() -> float:
	return float(SPEED_LIMITS_KMH[speed_limit_index])


func speed_limit() -> float:
	return speed_limit_kmh() / 3.6


func adjust_speed_limit(steps: float) -> void:
	# Preserve partial high-resolution wheel steps, but never accumulate beyond an end stop.
	_speed_scroll += steps
	var whole := int(_speed_scroll)
	_speed_scroll -= whole
	speed_limit_index = clampi(speed_limit_index + whole, 0, SPEED_LIMITS_KMH.size() - 1)
	if (speed_limit_index == 0 and _speed_scroll < 0.0) or (speed_limit_index == SPEED_LIMITS_KMH.size() - 1 and _speed_scroll > 0.0):
		_speed_scroll = 0.0


func maneuver_speed() -> float:
	return _motion_speed


func maneuver_authority() -> float:
	return Dynamics.authority(_motion_speed)


func hover_stability() -> float:
	return Dynamics.stability(_motion_speed)


func upright_flight() -> bool:
	return false


func hover_leveling() -> float:
	# Movement updates the measured speed after this tick's attitude step.
	# Do not force camera levelling from a stale hover value after accelerating.
	return minf(_hover_level_strength, hover_stability())


func _fly(delta: float, command: Vector3, brake: bool, roll_input := 0.0) -> void:
	if not _flight_ready:
		_flight_frame = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_visual_pitch)
		_flight_ready = true
	var authority := maneuver_authority()
	var stability := hover_stability()
	var new_aim := _aim_dirty
	var target := aim_basis()
	var rolling := absf(roll_input) > 0.001
	if rolling:
		_note_manual_steering()
	else:
		_steering_idle += delta
		# Let a substantial stationary swipe actually reach the body before
		# starting the quiet-time countdown. A blocked hull cannot hold this forever.
		var catching_aim := _steering_idle < Dynamics.HOVER_AIM_CATCHUP and _flight_frame.get_rotation_quaternion().angle_to(target.get_rotation_quaternion()) > deg_to_rad(3.0)
		_level_idle = 0.0 if catching_aim else _level_idle + delta
	var idle_blend := smoothstep(Dynamics.HOVER_INPUT_GRACE, Dynamics.HOVER_INPUT_GRACE + Dynamics.HOVER_LEVEL_FADE, _level_idle)
	var level_strength := stability * idle_blend
	_hover_level_strength = level_strength
	# Hover has gentle manual roll authority too. Space stops translation while
	# deliberate A/D input remains available; on release it damps angular momentum.
	var roll_authority := lerpf(0.25, 1.0, authority)
	roll.step(delta, roll_input, brake and not rolling, roll_authority)
	# Correct the aim as well as the body: a stopped craft must not retain an
	# inverted mouse target that pulls the ship and chase camera back over again.
	if level_strength > 0.0:
		# A half loop plus half roll may already be upright. Level their combined
		# pose, not each component independently (which would tilt the camera again).
		var bank_frame := Basis(Vector3.BACK, roll.angle)
		var combined := target * bank_frame
		if not _hover_active or new_aim:
			_hover_heading = Dynamics.horizontal_heading(combined, _level_heading)
		# Keep this recovery course fixed until deliberate mouse input changes it.
		# Reprojecting every intermediate quaternion would gradually drift the nose.
		var level := Basis(Vector3.UP, _hover_heading)
		_aim_frame = (combined.slerp(level, 1.0 - exp(-Dynamics.LEVEL_RESPONSE * level_strength * delta)) * bank_frame.inverse()).orthonormalized()
		_store_aim_angles()
		target = _aim_frame
	_hover_active = level_strength > 0.0
	# Maintain the current limit even without another mouse event, e.g. while
	# accelerating alongside a wall that prevents the nose from catching its aim.
	if stability == 0.0:
		_aim_frame = _limited_steering_target(target)
		_store_aim_angles()
		target = _aim_frame
	var previous := _flight_frame
	var from_q := _flight_frame.get_rotation_quaternion()
	var target_q := target.get_rotation_quaternion()
	var angle := from_q.angle_to(target_q)
	var blend := 1.0 - exp(-4.0 * delta)
	if angle > 0.001:
		# Pitch keeps its progressive authority; horizontal steering has its own
		# falling rate cap. Hover recovery still rights an inverted stationary ship.
		var turn_rate := lerpf(deg_to_rad(25.0), 2.2, authority)
		turn_rate = maxf(turn_rate, Dynamics.HOVER_MANUAL_RATE * stability * (1.0 - idle_blend))
		if stability == 0.0:
			var yaw_share := _horizontal_turn_share(from_q, target_q, _steering_view_bank)
			if yaw_share > 0.0001:
				turn_rate = minf(turn_rate, Dynamics.yaw_rate(_motion_speed) / yaw_share)
		var combined_up := (_flight_frame * Basis(Vector3.BACK, roll.angle)).y
		var level_error := acos(clampf(combined_up.dot(Vector3.UP), -1.0, 1.0))
		turn_rate = maxf(turn_rate, minf(deg_to_rad(85.0), level_error * Dynamics.LEVEL_RESPONSE) * level_strength)
		blend = minf(blend, turn_rate * delta / angle)
	var proposed := Basis(from_q.slerp(target_q, blend)).orthonormalized()
	var pivot_world := to_global(BODY_PIVOT)
	# Rotation around the cylinder's own longitudinal axis cannot change its hull.
	# Permit that exact symmetry even while touching a wall's collision margin.
	if proposed.z.distance_squared_to(_flight_frame.z) < 0.000000000001 or _flight_pose_clear(proposed, pivot_world):
		_flight_frame = proposed
	# Use actual horizontal nose direction for parking, independent of how a loop
	# and roll are represented internally. At a vertical pole retain the last course.
	_level_heading = Dynamics.horizontal_heading(_flight_frame, _level_heading)
	heading = _level_heading
	rotation = Vector3(0.0, heading - PI / 2.0, 0.0)
	global_position = pivot_world - global_basis * BODY_PIVOT
	_update_visual(0.0)
	var forward := -_flight_frame.z
	var right := (_flight_frame * Basis(Vector3.BACK, roll.angle)).x
	var limit := speed_limit()
	var want := forward * command.z * (limit if command.z >= 0.0 else REVERSE_SPEED)
	want += right * command.x * STRAFE_SPEED + Vector3.UP * command.y * CLIMB_SPEED
	want = want.limit_length(limit)
	var rate := 1.15 if command.length_squared() > 0.0 else 0.85
	# A lower wheel setting brakes toward its target instead of snapping velocity.
	if velocity.length() > limit + 0.1:
		rate = maxf(rate, 2.4)
	if command.z < 0.0 and velocity.dot(forward) > 0.1:
		rate = 2.0
	if brake:
		want = Vector3.ZERO
		rate = 5.5
	velocity = velocity.lerp(want, 1.0 - exp(-rate * delta))
	if want == Vector3.ZERO and velocity.length() < 0.06:
		velocity = Vector3.ZERO
	move_and_slide()
	# Floating-body velocity can retain thrust against a wall. Only real movement
	# grants turn authority; clamp out depenetration impulses and reset/landing speeds.
	_motion_speed = minf(velocity.length(), get_real_velocity().length())
	if global_position.y < minimum_height():
		global_position.y = minimum_height()
		velocity.y = maxf(0.0, velocity.y)
	var yaw_rate := (previous.inverse() * _flight_frame).get_euler().y / maxf(delta, 0.001)
	_visual_pitch = -_flight_frame.get_euler().x
	_visual_bank = lerpf(_visual_bank, clampf(yaw_rate * _motion_speed * 0.018
		- command.x * 0.10, -0.24, 0.24) * (1.0 - hover_stability()), 1.0 - exp(-4.0 * delta))


## Local rotations remain effective even when looking exactly up or down. A/D roll
## is deliberately separate, so rolling the model does not roll mouse steering.
func steer_mouse(relative: Vector2, sensitivity := 0.0022, view_bank := 0.0) -> void:
	var frame := aim_basis()
	var authority := maneuver_authority()
	var gain := lerpf(0.35, 1.0, authority)
	_steering_view_bank = view_bank
	# Apply resistance in screen space BEFORE unbanking. Otherwise a 90° bank
	# would swap the stiff horizontal axis with the freely controlled vertical one.
	var weighted := Vector2(relative.x * Dynamics.yaw_gain(_motion_speed), relative.y * gain) * sensitivity
	if is_flying() and _flight_ready and hover_stability() == 0.0:
		weighted.x = clampf(weighted.x, -Dynamics.yaw_lead(_motion_speed), Dynamics.yaw_lead(_motion_speed))
	weighted = weighted.rotated(-view_bank)
	# Every axis remains available at zero travel speed. Passive hover recovery
	# waits for quiet input instead of projecting away deliberate pitch commands.
	var turn := frame.y * -weighted.x + frame.x * -weighted.y
	if turn.length_squared() < 0.000000000001:
		return
	if is_flying():
		_note_manual_steering()
	_aim_frame = (Basis(turn.normalized(), turn.length()) * frame).orthonormalized()
	if is_flying() and _flight_ready and hover_stability() == 0.0:
		# Discard excess horizontal target lead rather than queueing mouse travel.
		# The chase camera then stays close to the nose and release settles promptly.
		_aim_frame = _limited_steering_target(_aim_frame)
	if _hover_active:
		_hover_heading = Dynamics.horizontal_heading(_aim_frame, _hover_heading)
	_store_aim_angles()


func _note_manual_steering() -> void:
	_steering_idle = 0.0
	_level_idle = 0.0
	_hover_level_strength = 0.0


func _limited_steering_target(target: Basis) -> Basis:
	var from_q := _flight_frame.get_rotation_quaternion()
	var target_q := target.get_rotation_quaternion()
	var lead := from_q.angle_to(target_q) * _horizontal_turn_share(from_q, target_q, _steering_view_bank)
	if lead > Dynamics.yaw_lead(_motion_speed):
		return Basis(from_q.slerp(target_q, Dynamics.yaw_lead(_motion_speed) / lead)).orthonormalized()
	return target


func _horizontal_turn_share(from_q: Quaternion, target_q: Quaternion, view_bank: float) -> float:
	var difference := (from_q.inverse() * target_q).normalized()
	if difference.w < 0.0:
		difference = -difference
	if difference.get_angle() < 0.0001:
		return 0.0
	var screen_up := Basis(Vector3.BACK, view_bank).y
	return absf(difference.get_axis().dot(screen_up))


func _store_aim_angles() -> void:
	var angles := _aim_frame.get_euler()
	aim_yaw = angles.y
	aim_pitch = angles.x
	_aim_dirty = false


## The cockpit rolls with the body. Map its screen axes back into the unrolled aim
## frame so mouse-right still turns toward the right-hand side of the windscreen.
func steer_cockpit_mouse(relative: Vector2, sensitivity := 0.0022) -> void:
	steer_mouse(relative, sensitivity, roll.angle + _visual_bank)


func aim_basis() -> Basis:
	if _aim_dirty:
		_aim_frame = (Basis(Vector3.UP, aim_yaw) * Basis(Vector3.RIGHT, aim_pitch)).orthonormalized()
		_aim_dirty = false
	return _aim_frame


## Call after an external parking/reset placement has assigned heading and aim angles.
## Route state changes also reset this automatically in _update_visual.
func reset_attitude() -> void:
	_aim_dirty = true
	_motion_speed = 0.0
	_level_heading = heading
	_hover_heading = heading
	_hover_active = false
	_steering_view_bank = 0.0
	_steering_idle = 10.0
	_level_idle = 10.0
	_hover_level_strength = 1.0
	_flight_frame = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_visual_pitch)
	_flight_ready = state == State.Flight
	if is_instance_valid(assembly):
		_update_visual(0.0)


func _flight_pose_clear(frame: Basis, pivot_world: Vector3) -> bool:
	if hull_shape == null:
		return true
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = hull_shape.shape
	query.transform = Transform3D(frame * Basis(Vector3.UP, -PI / 2.0)
		* Basis(Vector3.BACK, PI / 2.0), pivot_world)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = safe_margin
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _prepare_berth_attitude() -> void:
	# Berth animations use yaw/pitch/roll rather than the flight basis. Transfer
	# the visible combined pose so a compensated hover roll cannot reappear there.
	var frame := _flight_frame * Basis(Vector3.BACK, roll.angle + _visual_bank)
	var pitch := asin(clampf(-frame.z.y, -1.0, 1.0))
	var unbanked := Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, pitch)
	var bank := unbanked.inverse() * frame
	_visual_pitch = -pitch
	_visual_bank = 0.0
	roll.reset(atan2(bank.x.y, bank.x.x))
	_aim_frame = unbanked
	_store_aim_angles()


func interact() -> void:
	match state:
		State.Flight:
			var reason := docking_obstacle()
			if reason.is_empty():
				_prepare_berth_attitude()
				state = State.Docking
				_transition_from = global_position
				_transition_yaw = heading
				_transition_time = 0.0
				velocity = Vector3.ZERO
				_space_armed = false
			else:
				_notice = reason
				_notice_time = 3.0
		State.Docked: _exit_vehicle()
		State.Walking:
			if pilot.walker.global_position.distance_to(Dock.EXIT) < 1.6:
				pilot.hide_pilot()
				driver.visible = _show_driver
				state = State.Docked
				aim_yaw = heading
				aim_pitch = 0.0
				_space_armed = false


func docking_obstacle() -> String:
	var offset := global_position - Dock.BERTH
	if offset.length() > 8.0 or offset.x < -0.8:
		return "Dem Steg von hinten nähern · Pfeilrichtung folgen"
	if absf(offset.y) > 0.7:
		return "Auf Höhe der Anlegestelle gehen · Q / E"
	if absf(offset.z) > 0.65:
		return "Seitlich ausrichten · Pfeiltasten ← / →"
	if absf(wrapf(heading - PI / 2.0, -PI, PI)) > deg_to_rad(25.0):
		return "Nase in Pfeilrichtung drehen"
	if velocity.length() > DOCK_SPEED:
		return "Zum Anlegen abbremsen · Leertaste"
	# Validate the complete assisted sweep before accepting F, including hull orientation.
	for i in range(1, 17):
		var t := float(i) / 16.0
		var pose := Transform3D(Basis(Vector3.UP, lerp_angle(heading, PI / 2.0, t) - PI / 2.0),
			global_position.lerp(Dock.BERTH, t))
		if test_move(pose, Vector3.ZERO, null, safe_margin, true):
			return "Anflug freihalten · etwas vom Steg abrücken"
	return ""


func begin_undock() -> void:
	if state != State.Docked:
		return
	state = State.Undocking
	_transition_time = 0.0
	_transition_from = global_position
	_transition_yaw = heading
	aim_yaw = heading
	aim_pitch = 0.0
	_space_armed = false
	dock.set_berthed(false)


func _berth_transition(delta: float) -> void:
	_transition_time += delta
	var docking := state == State.Docking
	var duration := DOCK_SECONDS if docking else UNDOCK_SECONDS
	var t := clampf(_transition_time / duration, 0.0, 1.0)
	var blend := t * t * (3.0 - 2.0 * t)
	var target := Dock.BERTH if docking else Dock.BERTH + Vector3(-4.0, 0.4, -3.0)
	var next := _transition_from.lerp(target, blend)
	heading = lerp_angle(_transition_yaw, PI / 2.0, blend)
	rotation.y = heading - PI / 2.0
	var hit := move_and_collide(next - global_position)
	velocity = Vector3.ZERO
	_visual_pitch = lerpf(_visual_pitch, 0.0, 1.0 - exp(-5.0 * delta))
	_visual_bank = lerpf(_visual_bank, 0.0, 1.0 - exp(-5.0 * delta))
	roll.reset(lerp_angle(roll.angle, 0.0, 1.0 - exp(-5.0 * delta)))
	if hit != null:
		state = State.Flight
		aim_yaw = heading
		_notice = "Anlegehilfe unterbrochen · Weg ist versperrt"
		_notice_time = 3.0
		return
	if t >= 1.0:
		global_position = target
		state = State.Docked if docking else State.Flight
		aim_yaw = heading
		aim_pitch = 0.0
		_space_armed = false
		roll.reset()
		dock.set_berthed(docking)


func _exit_vehicle() -> void:
	state = State.Walking
	driver.visible = false
	pilot.show_at(Dock.EXIT, PI / 2.0)
	aim_yaw = 0.25
	aim_pitch = 0.0


func is_walking() -> bool:
	return state == State.Walking


func is_flying() -> bool:
	return state == State.Flight


func focus_position() -> Vector3:
	if is_walking():
		return pilot.get_focus()
	return to_global(BODY_PIVOT) if state == State.Flight else global_position + Vector3.UP * 1.0


## The existing seated detective provides the eye position. Camera -Z points down
## the vehicle's -X nose, with the assembly's complete pitch and roll.
func cockpit_transform() -> Transform3D:
	return Transform3D(assembly.global_basis.orthonormalized() * Basis(Vector3.UP, PI / 2.0),
		Driver.eye_position(driver))


func set_cockpit_view(active: bool) -> void:
	active = active and not is_walking() and not inspection
	if active == _cockpit_view or not is_instance_valid(driver):
		return
	var head := driver.get_node(Driver.HEAD_PATH) as Node3D
	if active:
		_head_was_visible = head.visible
		head.visible = false  # Includes face, hair and hat; hands, arms and coat stay visible.
	else:
		head.visible = _head_was_visible
	_cockpit_view = active


func status_text() -> String:
	if _notice_time > 0.0:
		return _notice
	match state:
		State.Docked: return "ANGELEGT · TESTSTEG 01"
		State.Docking: return "ANLEGEN · Speeder richtet sich aus"
		State.Undocking: return "ABLEGEN · Abstand zum Steg herstellen"
		State.Walking: return "ZU FUSS · TESTSTEG 01"
	return "FREIER FLUG" if velocity.length() > 0.3 else "SCHWEBEN"


func prompt_text() -> String:
	match state:
		State.Docked: return "Leertaste · Ablegen     F · Aussteigen"
		State.Walking:
			return "F · Einsteigen" if pilot.walker.global_position.distance_to(Dock.EXIT) < 1.6 else "Zum Speeder gehen, um einzusteigen"
		State.Flight:
			var reason := docking_obstacle()
			if reason.is_empty():
				return "F · Anlegen"
			return reason if global_position.distance_to(Dock.BERTH) < 15.0 else "R · Zurück zum Teststeg"
	return ""


func _process(_delta: float) -> void:
	if is_instance_valid(assembly):
		_update_visual(0.0)


func _update_visual(_delta: float) -> void:
	# Full flight attitude is expressed in world space, independently of its public
	# projected yaw. Model and collision share one pivot and one pitched frame.
	var attitude: Basis
	if state == State.Flight and not inspection:
		if not _flight_ready:
			_flight_frame = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_visual_pitch)
			_flight_ready = true
		var local_frame := global_basis.inverse() * _flight_frame * Basis(Vector3.UP, -PI / 2.0)
		attitude = local_frame * Basis(Vector3.RIGHT, roll.angle + _visual_bank)
		if is_instance_valid(hull_shape):
			hull_shape.basis = local_frame * Basis(Vector3.BACK, PI / 2.0)
	else:
		_flight_ready = false
		_motion_speed = 0.0
		_level_heading = heading
		_hover_heading = heading
		_hover_active = false
		_steering_idle = 10.0
		_level_idle = 10.0
		_hover_level_strength = 1.0
		attitude = Basis(Vector3.BACK, _visual_pitch) * Basis(Vector3.RIGHT, roll.angle + _visual_bank)
		if is_instance_valid(hull_shape):
			hull_shape.basis = Basis(Vector3.BACK, PI / 2.0 + _visual_pitch)
	assembly.basis = attitude
	assembly.position = BODY_PIVOT - attitude * BODY_PIVOT
	assembly.position.y += 0.032 * sin(Sim.t * 1.1) if inspection or state == State.Flight else 0.0
	if is_instance_valid(_shadow_node):
		_shadow_node.global_position = Vector3(global_position.x, 0.008, global_position.z)
		_shadow_node.rotation.y = rotation.y
		_shadow_node.visible = global_position.y < 20.0


func set_rear_light(on: bool) -> void:
	rear_light_on = on
	if is_instance_valid(rear_lights):
		rear_lights.visible = on


func _shadow(world) -> void:
	_shadow_node = Node3D.new()
	_shadow_node.name = "GroundShadow"
	add_child(_shadow_node)
	_shadow_node.top_level = true
	_shadow_node.scale = Vector3(Model.SCALE, 1.0, Model.SCALE)
	var b = world.new_builder(_shadow_node, "speeder_shadow")
	var centre := Color("#10181d", 0.28)
	var edge := Color("#10181d", 0.0)
	var origin := Vector3(0.40, 0.0, 0.0)
	for i in 32:
		var a := TAU * float(i) / 32.0
		var c := TAU * float(i + 1) / 32.0
		var p := origin + Vector3(cos(a) * 3.65, 0.0, sin(a) * 1.12)
		var q := origin + Vector3(cos(c) * 3.65, 0.0, sin(c) * 1.12)
		b.overlay_poly(PackedVector3Array([origin, p, q]), [centre, centre, centre])
		b.overlay_poly(PackedVector3Array([p, origin + (p - origin) * Vector3(1.25, 1.0, 1.5),
			origin + (q - origin) * Vector3(1.25, 1.0, 1.5), q]), [centre, edge, edge, centre])
	b.commit()


func minimum_height() -> float:
	return HOVER_HEIGHT


func waypoint() -> Dictionary:
	return {"position": Dock.BERTH, "label": "STEG 01"}
