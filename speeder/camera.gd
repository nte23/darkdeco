extends Node
## The chase camera stays attached to the current ship position at every speed.
## The chase view follows large rolls, keeping the vehicle's upper side visible.
## V switches to the existing driver's eye point, including the ship's full bank.
## V on foot swaps the walking boom for eye level, independently of the cockpit.
## The old workshop camera is still available with --inspect / --pose / --free.

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const Inspection = preload("res://speeder/inspection_camera.gd")
const FlightHud = preload("res://speeder/hud.gd")
const RollFollow = preload("res://speeder/roll_follow.gd")
const SENS := 0.0022
const FLIGHT_DISTANCE := 10.8
const WALK_DISTANCE := 5.5
const EYE_HEIGHT := 1.65
const LOOK_LIMIT := deg_to_rad(86.0)
const CAMERA_RADIUS := 0.30
const COCKPIT_FOV := 78.0
const COCKPIT_NEAR := 0.04
const LOOK_RETURN := 8.0

var camera: Camera3D
var vehicle: Node3D
var hud: CanvasLayer
var inspection: Node
var first_person := false
var walk_fpv := false
var free_look := false
var _look_yaw := 0.0
var _look_pitch := 0.0
var _rmb_blocked := false
var _chase_roll = RollFollow.new()
var _was_flying := false
var orbit_yaw := PI / 2.0
var orbit_pitch := 0.0
var _focus := Vector3.ZERO
var _distance := FLIGHT_DISTANCE
var _was_walking := false
var _ready_view := false
var _cockpit_active := false
var _chase_near := 0.1
var _camera_sphere := SphereShape3D.new()


func setup(look, cfg, opts: Dictionary) -> void:
	camera = look.camera
	vehicle = get_tree().get_first_node_in_group("speeder_vehicle")
	if opts.has("inspect") or opts.has("pose") or opts.has("free") or vehicle == null:
		inspection = Inspection.new()
		add_child(inspection)
		inspection.setup(look, cfg, opts)
		set_process(false)
		set_process_unhandled_input(false)
		return
	# Read the vehicle's final visual pose after its own per-frame update.
	process_priority = 100
	if vehicle.has_signal("dive_frame_reversed"):
		vehicle.connect("dive_frame_reversed", _reverse_dive_frame)
	_chase_near = camera.near
	_camera_sphere.radius = CAMERA_RADIUS
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = Builder.H * camera.near / Builder.F
	camera.set_meta("walk_yaw", true)
	orbit_yaw = vehicle.aim_yaw
	orbit_pitch = vehicle.aim_pitch
	hud = FlightHud.new()
	add_child(hud)
	hud.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))
	walk_fpv = opts.has("on-foot-fpv")
	_update_view(0.0, true)
	if vehicle.is_walking() and opts.has("on-foot-pitch"):
		orbit_pitch = clampf(deg_to_rad(float(opts["on-foot-pitch"])), -LOOK_LIMIT, LOOK_LIMIT)
		_update_view(0.0, true)
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()


func _reverse_dive_frame() -> void:
	# The horizon frame turns 180° at either vertical during a loop.
	# Shift the spring's origin without changing camera motion.
	_chase_roll.angle = wrapf(_chase_roll.angle + PI, -PI, PI)


func _unhandled_input(event: InputEvent) -> void:
	# A release must clear the hold even after a menu, focus or capture transition.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		_rmb_blocked = false
		end_free_look()
		return
	if Sim.shot_mode or vehicle == null or get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if vehicle.is_walking():
			orbit_yaw = wrapf(orbit_yaw - event.relative.x * SENS, -PI, PI)
			orbit_pitch = clampf(orbit_pitch - event.relative.y * SENS, -LOOK_LIMIT, LOOK_LIMIT)
		else:
			if _rmb_blocked:
				return
			if free_look:
				_look_yaw -= event.relative.x * SENS
				_look_pitch -= event.relative.y * SENS
				if is_cockpit_view():
					_look_yaw = clampf(_look_yaw, deg_to_rad(-120), deg_to_rad(120))
					_look_pitch = clampf(_look_pitch, deg_to_rad(-50), deg_to_rad(70))
				else:
					_look_yaw = wrapf(_look_yaw, -PI, PI)
					_look_pitch = clampf(_look_pitch, -LOOK_LIMIT, LOOK_LIMIT)
			elif is_cockpit_view():
				vehicle.steer_cockpit_mouse(event.relative, SENS)
			else:
				# Normal steering remains relative to the now-rolling chase view.
				vehicle.steer_mouse(event.relative, SENS, _chase_roll.angle)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not vehicle.is_walking() and not vehicle.inspection:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			vehicle.adjust_speed_limit(direction * (event.factor if event.factor > 0.0 else 1.0))
			_update_hud()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if vehicle.is_walking():
			_toggle_mouse()
		elif not _rmb_blocked:
			begin_free_look()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_V:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				toggle_view()
				get_viewport().set_input_as_handled()
		KEY_TAB:
			_toggle_mouse()
			get_viewport().set_input_as_handled()
		KEY_F3:
			hud.visible = not hud.visible
			get_viewport().set_input_as_handled()
		KEY_R:
			_cancel_free_look()
			vehicle.reset_at_dock()
			orbit_yaw = vehicle.aim_yaw
			orbit_pitch = 0.0
			_update_view(0.0, true)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_instance_valid(vehicle):
		return
	_update_view(delta, not _ready_view)
	_update_hud()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_free_look()


func _update_view(delta: float, snap := false) -> void:
	var walking: bool = vehicle.is_walking()
	var cockpit := is_cockpit_view()
	var flying: bool = vehicle.is_flying()
	var flight_changed := flying != _was_flying
	_was_flying = flying
	var mode_changed := cockpit != _cockpit_active or walking != _was_walking
	if mode_changed:
		snap = true
		_cancel_free_look()
	if walking or (not Sim.shot_mode and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
		_cancel_free_look()
	if _rmb_blocked and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_rmb_blocked = false
	if not free_look:
		var look_blend := 1.0 - exp(-LOOK_RETURN * delta)
		_look_yaw = lerpf(_look_yaw, 0.0, look_blend)
		_look_pitch = lerpf(_look_pitch, 0.0, look_blend)
		if absf(_look_yaw) + absf(_look_pitch) < 0.0001:
			_look_yaw = 0.0
			_look_pitch = 0.0
	_cockpit_active = cockpit
	vehicle.set_cockpit_view(cockpit)
	if not walking:
		orbit_yaw = vehicle.aim_yaw
		orbit_pitch = vehicle.aim_pitch
	elif not _was_walking:
		# Preserve the direction of the previous view through the exit transition.
		orbit_yaw = vehicle.aim_yaw if snap or vehicle.world_mode else (camera.global_rotation.y if _ready_view else vehicle.aim_yaw)
		orbit_pitch = 0.0
	_was_walking = walking
	# A lift ride (openworld/lift/lift.gd) sets this meta: it steers the boom's yaw and blends in its shot.
	var lift: Object = vehicle.get_meta("lift_ride") if walking and vehicle.has_meta("lift_ride") else null
	if not is_instance_valid(lift):
		lift = null
	if lift != null:
		orbit_yaw = lift.boom_yaw(orbit_yaw)
		orbit_pitch = 0.0
	var eyes := lift == null and is_walk_fpv()
	vehicle.pilot.walker.rig.visible = not eyes
	if eyes:
		_focus = vehicle.focus_position()
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.frustum_offset = Vector2.ZERO
		camera.near = COCKPIT_NEAR
		camera.fov = 74.0
		camera.global_position = vehicle.pilot.walker.global_position + Vector3.UP * EYE_HEIGHT
		camera.global_basis = Basis(Vector3.UP, orbit_yaw) * Basis(Vector3.RIGHT, orbit_pitch)
		_ready_view = true
		return
	var blend := 1.0 if snap else 1.0 - exp(-5.0 * delta)
	var target: Vector3 = vehicle.focus_position()
	# Smoothing a moving world point makes lag proportional to speed (~13 m at
	# 250 km/h). Seated views share the current ship pose instead of its old path.
	_focus = _focus.lerp(target, blend) if walking else target
	var bank: float = vehicle.roll.angle + vehicle._visual_bank
	if snap or walking or cockpit or flight_changed:
		_chase_roll.reset(bank)
	else:
		# Leave the horizon steady for small lateral impulses. Once a large bank
		# has triggered follow, the camera spring carries it back to level.
		if vehicle.hover_leveling() > 0.001 and (not vehicle.upright_flight() or absf(bank) < 0.001):
			_chase_roll.following = true
		_chase_roll.step(delta, bank)
	var look_frame := Basis(Vector3.UP, _look_yaw) * Basis(Vector3.RIGHT, _look_pitch)
	if cockpit:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.near = COCKPIT_NEAR
		camera.fov = COCKPIT_FOV
		camera.frustum_offset = Vector2.ZERO
		camera.global_transform = vehicle.cockpit_transform()
		camera.global_basis = camera.global_basis * look_frame
		_ready_view = true
		return
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.near = _chase_near
	camera.size = Builder.H * camera.near / Builder.F
	var walk_scale: float = vehicle.walk_camera_scale() if walking and vehicle.has_method("walk_camera_scale") else 1.0
	_distance = lerpf(_distance, WALK_DISTANCE * walk_scale if walking else FLIGHT_DISTANCE, blend)
	if walking and lift == null:
		_walk_view(target)
		_ready_view = true
		return
	# During a dive the aim can lead the nose by 51 degrees.
	# Follow the actual attitude while retaining the established bank-follow spring.
	var chase_frame: Basis = vehicle._flight_frame if flying and vehicle.upright_flight() else vehicle.aim_basis()
	var view_frame: Basis = Basis(Vector3.UP, orbit_yaw) if walking else chase_frame * Basis(Vector3.BACK, _chase_roll.angle) * look_frame
	var desired: Vector3
	var rise := 3.1 * (1.0 - smoothstep(0.0, LOOK_LIMIT, absf(_look_pitch)))
	if walking:
		# Lift rides keep their level, scripted boom.
		desired = _focus + (view_frame.z + Vector3.UP * (1.75 / WALK_DISTANCE)) * _distance
	else:
		# The boom is constant in the complete aim frame: at +/-90 degrees it never
		# collapses into the model, and continued mouse motion carries it over the pole.
		# Bank follow rolls the boom and view together; free look orbits this frame.
		desired = _focus + view_frame.z * _distance + view_frame.y * rise
	desired.y = maxf(desired.y, vehicle.minimum_height() - 0.126)
	desired = _clear_camera(_focus, desired)
	var aim := _focus
	if not walking and _look_pitch > 0.0:
		# A parked car leaves no room to orbit underneath. Keep the camera
		# outside the hull and let the view tilt away from the car instead.
		var blocked := 1.0 - smoothstep(4.5, 8.0, desired.distance_to(_focus))
		if blocked > 0.0:
			var level := view_frame * Basis(Vector3.RIGHT, -_look_pitch)
			var back := _focus + level.z * _distance + level.y * 3.1
			desired = _clear_camera(_focus, desired.lerp(back, blocked))
			aim = desired - view_frame.z * _distance - view_frame.y * rise
	if lift != null:
		var shot: Array = lift.camera_pose(desired, view_frame, _focus, Callable(self, "_clear_camera"))
		desired = shot[0]
		view_frame = shot[1]
		aim = shot[2]
	camera.global_position = desired
	camera.global_basis = view_frame
	var local_target := view_frame.inverse() * (aim - desired)
	var depth := maxf(-local_target.z, 0.3)
	camera.frustum_offset = Vector2(local_target.x, local_target.y) * camera.near / depth
	_ready_view = true


func _walk_view(target: Vector3) -> void:
	# Keep the original shifted lens at rest. Ease out its downward offset
	# as the player tilts, so the view can approach either pole without flipping.
	var yaw := Basis(Vector3.UP, orbit_yaw)
	var frame := yaw * Basis(Vector3.RIGHT, orbit_pitch)
	var tilt := smoothstep(0.0, deg_to_rad(65.0), absf(orbit_pitch))
	var shift := (1.75 / WALK_DISTANCE) * (1.0 - tilt)
	var arm := (frame.z + frame.y * shift) * _distance
	var pivot := _focus
	if orbit_pitch > 0.0:
		# Once the boom reaches street level, slide in beside the detective.
		# Keep tilting past his shoulder instead of aiming back into his coat.
		var close := smoothstep(0.0, deg_to_rad(70.0), orbit_pitch)
		pivot = pivot.lerp(target, close)
		var height := maxf(-0.62, arm.y)
		arm = arm.lerp(yaw.z * 1.15 + yaw.x * 0.62, close)
		arm.y = height
		camera.size *= 1.0 + 0.55 * close
	camera.global_position = _clear_camera(pivot, pivot + arm)
	camera.global_basis = frame
	camera.frustum_offset = Vector2(0, -shift * camera.near)


func _clear_camera(from: Vector3, to: Vector3) -> Vector3:
	# Sweep a volume, so near-plane corners cannot skim through rails or facades.
	var mask: int = vehicle.collision_mask | (4 if vehicle.is_walking() else 0)
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	var exclusions: Array[RID] = []
	if vehicle is CollisionObject3D and not vehicle.is_walking():
		exclusions.append(vehicle.get_rid())
	if is_instance_valid(vehicle.pilot) and is_instance_valid(vehicle.pilot.walker):
		exclusions.append(vehicle.pilot.walker.get_rid())
	query.exclude = exclusions
	var space := vehicle.get_world_3d().direct_space_state
	var motion := to - from
	var sphere := PhysicsShapeQueryParameters3D.new()
	sphere.shape = _camera_sphere
	sphere.transform = Transform3D(Basis.IDENTITY, from)
	sphere.motion = motion
	sphere.margin = 0.02
	sphere.collision_mask = mask
	sphere.exclude = exclusions
	var fraction: float = space.cast_motion(sphere)[0]
	var safe := from + motion * maxf(0.0, fraction - 0.04 / maxf(motion.length(), 0.01)) if fraction < 1.0 else to
	# A sphere sweep ignores initial overlaps. The centre ray still stops a boom
	# aimed into a wall when the player starts very close to that wall.
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var ray_safe: Vector3 = hit.position + hit.normal * (CAMERA_RADIUS + 0.04)
		if from.distance_squared_to(ray_safe) < from.distance_squared_to(safe):
			safe = ray_safe
	return safe


func is_cockpit_view() -> bool:
	return first_person and is_instance_valid(vehicle) and not vehicle.is_walking() and not vehicle.inspection


func is_walk_fpv() -> bool:
	return walk_fpv and is_instance_valid(vehicle) and vehicle.is_walking()


func begin_free_look() -> void:
	if not is_instance_valid(vehicle) or vehicle.is_walking() or vehicle.inspection or get_tree().paused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	free_look = true


func end_free_look() -> void:
	free_look = false
	_look_yaw = wrapf(_look_yaw, -PI, PI)


func _cancel_free_look() -> void:
	_rmb_blocked = _rmb_blocked or free_look or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	free_look = false
	_look_yaw = 0.0
	_look_pitch = 0.0


func toggle_view() -> void:
	if not is_instance_valid(vehicle) or vehicle.inspection or get_tree().paused or vehicle.has_meta("lift_ride"):
		return
	_cancel_free_look()
	if vehicle.is_walking():
		walk_fpv = not walk_fpv
	else:
		first_person = not first_person
	_update_view(0.0, true)
	_update_hud()


func _update_hud() -> void:
	if hud == null or not hud.visible:
		return
	var walking: bool = vehicle.is_walking()
	var berth: Dictionary = vehicle.waypoint()
	var berth_position: Vector3 = berth["position"]
	var distance: float = vehicle.global_position.distance_to(berth_position)
	# Floating-body thrust can remain nonzero against a wall; show measured travel speed.
	var actual_speed: float = vehicle.maneuver_speed() if vehicle.is_flying() else 0.0
	var prompt: String = String(vehicle.get_meta("lift_prompt", "")) if walking else ""
	hud.refresh(vehicle.status_text(), prompt if prompt != "" else vehicle.prompt_text(), actual_speed,
		vehicle.global_position.y, walking, Sim.shot_mode or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, vehicle.speed_limit_kmh(), is_cockpit_view(), free_look, vehicle.upright_flight())
	var target := berth_position + Vector3(0, 1.5, 0)
	var screen_size := get_viewport().get_visible_rect().size
	var screen := camera.unproject_position(target)
	var behind := camera.is_position_behind(target)
	var outside := behind or not Rect2(Vector2(90, 90), screen_size - Vector2(180, 240)).has_point(screen)
	var direction := ""
	if outside:
		var to_dock := target - camera.global_position
		var angle := atan2(to_dock.dot(camera.global_basis.x), to_dock.dot(-camera.global_basis.z))
		direction = "◀ " if angle < 0 else "▶ "
		if behind:
			direction = "↶ " if angle < 0 else "↷ "
			screen = Vector2(100.0 if angle < 0 else screen_size.x - 100.0, screen_size.y * 0.45)
		screen.x = clampf(screen.x, 100.0, screen_size.x - 100.0)
		screen.y = clampf(screen.y, 105.0, screen_size.y - 200.0)
	hud.waypoint(screen, direction + String(berth["label"]) + " · %.0f m" % distance,
		not walking and distance > 4.0)


func _toggle_mouse() -> void:
	_cancel_free_look()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if is_instance_valid(vehicle):
		vehicle.set_cockpit_view(false)
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
