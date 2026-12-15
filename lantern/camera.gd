extends "res://speeder/camera.gd"
## K detaches the view. P leaves it on a tripod and hands control back to the pilot.
const Navigation = preload("res://lantern/navigation.gd")
const View = Navigation.View

var navigation: Navigation
var view := View.PLAY
var _fly: Inspection
var _instruments: Control
var _saved_mouse := Input.MOUSE_MODE_VISIBLE
var _actor_mode := Node.PROCESS_MODE_INHERIT


func setup(look, cfg, opts: Dictionary) -> void:
	super.setup(look, cfg, opts)
	if hud == null:
		return
	# Reuse the workshop's movement, mouse look and speed presets. Only this
	# rig dispatches input, so workshop shortcuts never reach the live scene.
	_fly = Inspection.new()
	_fly.camera = camera
	_fly.speed_idx = 2
	_fly.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_fly)
	_instruments = hud.get_child(0)
	var grid := get_tree().get_first_node_in_group("lantern_grid") as Node3D
	if grid != null:
		grid.visible = hud.visible
		hud.visibility_changed.connect(func(): grid.visible = hud.visible)
	navigation = Navigation.new()
	hud.add_child(navigation)
	navigation.setup(get_parent().world)
	_connect_menu.call_deferred()
	_update_hud()


func _connect_menu() -> void:
	# main creates the menu after the camera. Release our pause and restore
	# the mouse before the menu takes ownership of them for a scene change.
	var menu: CanvasLayer = get_parent().menu
	menu.visibility_changed.connect(navigation.close_plan)


func _switch_view(next: View) -> void:
	_cancel_free_look()
	var previous := view
	view = next
	if previous == View.PLAY:
		_saved_mouse = Input.mouse_mode
		_actor_mode = vehicle.get_parent().process_mode
		# Detach outside the detective in either first-person view.
		if _cockpit_active or (walk_fpv and vehicle.is_walking()):
			super._update_view(0.0, true)
	if view == View.FREE:
		# Use the actual view on every handoff, including a parked shot.
		var ray := -camera.global_basis.z
		if camera.projection == Camera3D.PROJECTION_FRUSTUM:
			ray = camera.global_basis * Vector3(camera.frustum_offset.x, camera.frustum_offset.y, -camera.near)
		_fly.pos = camera.global_position
		_fly.yaw = atan2(-ray.x, -ray.z)
		_fly.pitch = atan2(ray.y, Vector2(ray.x, ray.z).length())
		_fly.set_style(false)
	# The walker and both cars are siblings. Leave map/menu pause independent.
	vehicle.get_parent().process_mode = Node.PROCESS_MODE_DISABLED if view == View.FREE else _actor_mode
	_instruments.visible = view == View.PLAY
	var mouse := _saved_mouse if view == View.PLAY else Input.MOUSE_MODE_CAPTURED
	if not Sim.shot_mode and Input.mouse_mode != mouse:
		Input.mouse_mode = mouse
	if view == View.PLAY:
		_update_view(0.0, true)
	_update_hud()


func is_cockpit_view() -> bool:
	return view == View.PLAY and super.is_cockpit_view()


func is_walk_fpv() -> bool:
	return view == View.PLAY and super.is_walk_fpv()


func _unhandled_input(event: InputEvent) -> void:
	if _fly == null or Sim.shot_mode or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_K:
				_switch_view(View.FREE if view == View.PLAY else View.PLAY)
				get_viewport().set_input_as_handled()
				return
			KEY_P:
				if view != View.PLAY:
					_switch_view(View.PARKED if view == View.FREE else View.FREE)
					get_viewport().set_input_as_handled()
					return
			KEY_F3, KEY_TAB:
				super._unhandled_input(event)
				return
	if view == View.FREE:
		if event is InputEventMouse:
			_fly._unhandled_input(event)
			get_viewport().set_input_as_handled()
		return
	if view == View.PARKED:
		if event is InputEventMouseMotion and vehicle.is_walking():
			return
		if event is InputEventKey and event.physical_keycode == KEY_V:
			return
	super._unhandled_input(event)


func _update_view(delta: float, snap := false) -> void:
	if view == View.PLAY:
		super._update_view(delta, snap)
	elif view == View.FREE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_fly._fly(delta)
		_fly._apply()


func _update_hud() -> void:
	if navigation != null:
		navigation.camera_hint(view, _fly._speed(), Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if view != View.PLAY:
		navigation.track(camera.global_position, -camera.global_basis.z)
		return
	super._update_hud()
	if navigation != null and hud.visible:
		var actor: Node3D = vehicle.pilot.walker if vehicle.is_walking() else vehicle
		navigation.track(actor.global_position, -camera.global_basis.z)
