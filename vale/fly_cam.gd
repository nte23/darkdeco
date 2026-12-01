extends "res://tower/fly_cam.gd"
const House = preload("res://vale/plan.gd")

func setup(p_look,p_cfg,p_opts: Dictionary) -> void:
	super.setup(p_look,p_cfg,p_opts)
	if not opts.has("pose"):
		home()
	hud.visible = false
	if not opts.has("no-hud") and not Sim.shot_mode:
		var layer := CanvasLayer.new()
		add_child(layer)
		var hint := Label.new()
		hint.text = "VALE HOUSE     H  Whole house     Z  Foundations     X  Arrival hall     J  Terrace     C  Penthouse"
		hint.position = Vector2(22,18)
		hint.add_theme_color_override("font_shadow_color",Color("#10181d"))
		hint.add_theme_constant_override("shadow_offset_y",2)
		layer.add_child(hint)

func _visit(target: Vector3, degrees: float, distance: float) -> void:
	var a := deg_to_rad(degrees)
	var forward := Vector3(sin(a),0,-cos(a))
	var right := Vector3(cos(a),0,sin(a))
	pos = target-forward*distance-right*((Builder.W*0.5-Builder.U0)*distance/Builder.F)
	yaw = -a
	pitch = 0
	lens_shift = 0
	set_style(true)
	_apply()

func home() -> void:
	_visit(Vector3(0,(House.ground()+House.summit())*0.5,0),-46,(House.summit()-House.ground())*1.3)

func _unhandled_input(event: InputEvent) -> void:
	if not Sim.shot_mode and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Z:
				_visit(Vector3(0,lerpf(House.ground(),House.lobby(),0.5),0),-46,(House.lobby()-House.ground())*1.4)
				return
			KEY_X:
				_visit(Vector3(0,House.lobby()+49,38),-7,165)
				return
			KEY_J:
				_visit(Vector3(-3.5,House.ballroom()+2.1,House.BALLROOM_DEPTH+5),19,15)
				return
			KEY_C:
				_visit(Vector3(0,House.penthouse()+34,0),-35,138)
				return
	super._unhandled_input(event)
