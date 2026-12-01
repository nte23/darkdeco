extends Node
## Exterior workshop camera: orbiting explicitly requested for this scene.
## Reuses the local building study controls; all existing scene cameras are unchanged.
const Sim = preload("res://scripts/sim.gd")
const Design = preload("res://casino_exterior/design.gd")
const HOME_TARGET: Vector3 = Vector3(0, 150, 0)
const HOME_DISTANCE: float = 1650.0
const MIN_DISTANCE := 2.0
const MAX_DISTANCE: float = Design.HEIGHT * 8.0
const TURN := 0.006
const MAX_ELEVATION := deg_to_rad(85.0)
const FLOOR_Y: float = Design.GROUND_Y + 0.25

var camera: Camera3D
var target := HOME_TARGET
var distance := HOME_DISTANCE
var yaw := deg_to_rad(25.0)
var elevation := deg_to_rad(12.0)
var hud: CanvasLayer
var _drag_button := 0
var _restore_mouse_mode := Input.MOUSE_MODE_VISIBLE


func setup(look, _cfg, opts: Dictionary) -> void:
	camera = look.camera
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.frustum_offset = Vector2.ZERO
	camera.fov = 46.0
	camera.near = 0.1
	camera.far = 20000.0
	reset_view()
	if opts.has("exterior-view"):
		set_debug_view(String(opts["exterior-view"]))
	hud = CanvasLayer.new()
	hud.layer = 105
	add_child(hud)
	var label := Label.new()
	label.position = Vector2(26, 22)
	label.text = "CASINO  /  EXTERIOR\n1,200 m  ·  112 × 104 m\n\nLeft drag  orbit   ·   Right drag  look   ·   Middle drag  pan\nWheel  zoom\nWASD  move   ·   E / Q  up / down\nR  whole tower   ·   H  grand entrance\nJ  service   ·   C  crown   ·   B  foundation   ·   F3  hide help\n8  casino exterior   ·   7  city   ·   Esc  exit"
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#d0c7ae"))
	label.add_theme_color_override("font_shadow_color", Color("#101c24"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	hud.add_child(label)
	hud.visible = not Sim.shot_mode and not opts.has("no-hud")
	if opts.has("hud"): hud.visible = true


func _exit_tree() -> void:
	_release_drag()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_drag()


func _unhandled_input(event: InputEvent) -> void:
	if camera == null or Sim.shot_mode:
		return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
			get_viewport().set_input_as_handled()
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed:
				_release_drag()
				_drag_button = event.button_index
				_restore_mouse_mode = Input.mouse_mode
				if _drag_button == MOUSE_BUTTON_RIGHT:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif _drag_button == event.button_index:
				_release_drag()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _drag_button != 0:
		match _drag_button:
			MOUSE_BUTTON_LEFT: orbit(event.relative)
			MOUSE_BUTTON_MIDDLE: pan(event.relative)
			MOUSE_BUTTON_RIGHT: look_around(event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R:
				reset_view()
				get_viewport().set_input_as_handled()
			KEY_H:
				set_debug_view("entrance")
				get_viewport().set_input_as_handled()
			KEY_J:
				set_debug_view("service")
				get_viewport().set_input_as_handled()
			KEY_C:
				set_debug_view("crown")
				get_viewport().set_input_as_handled()
			KEY_B:
				set_debug_view("foundation")
				get_viewport().set_input_as_handled()
			KEY_F3:
				hud.visible = not hud.visible
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if camera == null or Sim.shot_mode:
		return
	if _drag_button != 0 and not Input.is_mouse_button_pressed(_drag_button):
		_release_drag()
	var motion := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): motion.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S): motion.z += 1.0
	if Input.is_physical_key_pressed(KEY_A): motion.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): motion.x += 1.0
	if Input.is_physical_key_pressed(KEY_E): motion.y += 1.0
	if Input.is_physical_key_pressed(KEY_Q): motion.y -= 1.0
	if motion != Vector3.ZERO:
		move_local(motion, delta * (3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0))


func _release_drag() -> void:
	if _drag_button != 0:
		Input.mouse_mode = _restore_mouse_mode
	_drag_button = 0


## Mouse deltas in pixels; orbit around the current inspection point.
func orbit(delta: Vector2) -> void:
	yaw -= delta.x * TURN
	elevation = clampf(elevation + delta.y * TURN, -MAX_ELEVATION, MAX_ELEVATION)
	_apply()


## Turn in place, keeping the camera position fixed. The orbit point follows the look.
func look_around(delta: Vector2) -> void:
	var eye := target + _offset()
	yaw -= delta.x * TURN
	elevation = clampf(elevation + delta.y * TURN, -MAX_ELEVATION, MAX_ELEVATION)
	target = eye - _offset()
	_apply()


func pan(delta: Vector2) -> void:
	if camera == null:
		return
	var viewport_height := maxf(float(camera.get_viewport().get_visible_rect().size.y), 1.0)
	var units_per_pixel := 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5) / viewport_height
	target += (-camera.global_basis.x * delta.x + camera.global_basis.y * delta.y) * units_per_pixel
	_apply()


## x/z are camera-relative, y is always world up. Delta is in seconds.
func move_local(direction: Vector3, delta: float) -> void:
	if camera == null or direction.is_zero_approx():
		return
	var world_direction := camera.global_basis.x * direction.x + Vector3.UP * direction.y + camera.global_basis.z * direction.z
	var speed := clampf(distance * 0.12, 4.0, 160.0)
	target += world_direction.normalized() * speed * delta
	_apply()


## Positive steps move closer to the inspection point.
func zoom(steps: float) -> void:
	distance = clampf(distance * pow(0.86, steps), MIN_DISTANCE, MAX_DISTANCE)
	_apply()


func reset_view() -> void:
	target = HOME_TARGET
	distance = HOME_DISTANCE
	yaw = deg_to_rad(25.0)
	elevation = deg_to_rad(12.0)
	_apply()


func set_debug_view(view: String) -> void:
	reset_view()
	match view:
		"front":
			yaw = 0.0
			elevation = 0.0
		"back":
			yaw = PI
			elevation = 0.0
		"left":
			yaw = -PI * 0.5
			elevation = 0.0
		"right":
			yaw = PI * 0.5
			elevation = 0.0
		"top":
			target = Vector3(0, 680, 0)
			elevation = deg_to_rad(80.0)
			distance = 350.0
		"entrance":
			target = Vector3(0, 590, 41)
			distance = 95.0
			yaw = deg_to_rad(10.0)
			elevation = 0.0
		"crown":
			target = Vector3(0, 684, 0)
			distance = 225.0
			yaw = deg_to_rad(15.0)
			elevation = deg_to_rad(3.0)
		"service":
			target = Vector3(49, 252, 0)
			distance = 37.0
			yaw = deg_to_rad(82.0)
			elevation = 0.0
		"foundation":
			target = Vector3(0, Design.GROUND_Y + 14, 52)
			distance = 70.0
			yaw = deg_to_rad(10.0)
			elevation = deg_to_rad(3.0)
	_apply()



func _offset() -> Vector3:
	return Vector3(sin(yaw) * cos(elevation), sin(elevation), cos(yaw) * cos(elevation)) * distance


func _apply() -> void:
	if camera == null:
		return
	var eye := target + _offset()
	if eye.y < FLOOR_Y:
		target.y += FLOOR_Y - eye.y
		eye.y = FLOOR_Y
	camera.global_position = eye
	camera.look_at(target, Vector3.UP)
