extends "res://tower/fly_cam.gd"
## Same city style lens and fly controls. Home fits the entire 1,200 m building.
const BldPlan = preload("res://blank/plan.gd")

func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		home()
	if hud != null:
		hud.visible = false
	if not Sim.shot_mode and not opts.has("no-hud"):
		var help := CanvasLayer.new()
		add_child(help)
		var label := Label.new()
		label.position = Vector2(26, 22)
		label.text = "CASINO  /  BUILDING STUDY\nH  Whole building     J  Guest entrance     O  Service side     C  Crown\nWASD  Fly     Q / E  Down / up     Shift  Faster     Tab  Release mouse     F  City haze"
		label.add_theme_color_override("font_color", Color("#d0d7d5"))
		label.add_theme_color_override("font_shadow_color", Color("#10181d"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.add_theme_font_size_override("font_size", 15)
		help.add_child(label)

func home() -> void:
	var middle := (BldPlan.ground_y() + BldPlan.mast_y()) * 0.5
	_frame_building(Vector3(0, middle, 0), -25.0, (BldPlan.mast_y() - BldPlan.ground_y()) * 1.3)

func _frame_building(target: Vector3, degrees: float, distance: float) -> void:
	var angle := deg_to_rad(degrees)
	var forward := Vector3(sin(angle), 0, -cos(angle))
	var right := Vector3(cos(angle), 0, sin(angle))
	var side := (Builder.W * 0.5 - Builder.U0) * distance / Builder.F
	pos = target - forward * distance - right * side
	yaw = -angle
	pitch = 0.0
	lens_shift = 0.0
	set_style(true)
	_apply()

func _unhandled_input(event: InputEvent) -> void:
	if not Sim.shot_mode and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_J:
				_frame_building(Vector3(0, BldPlan.guest_y() + 32.0, BldPlan.GUEST_DEPTH), 0.0, 170.0)
				return
			KEY_O:
				_frame_building(Vector3(BldPlan.SERVICE_FACE, BldPlan.service_y() + 12.0, 0), -70.0, 65.0)
				return
			KEY_C:
				_frame_building(Vector3(0, BldPlan.top_y0() + 90.0, 0), -25.0, 300.0)
				return
	super._unhandled_input(event)
