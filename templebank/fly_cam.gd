extends "res://tower/fly_cam.gd"
## H pyramid, J passage, T gardens, B full base, K galleries, L shop close-up.
const BranchPlan = preload("res://templebank/plan.gd")
func setup(p_look,p_cfg,p_opts: Dictionary) -> void:
	super.setup(p_look,p_cfg,p_opts)
	if not opts.has("pose"):
		home()
func home() -> void:
	var public_mid := (BranchPlan.service_y()+BranchPlan.crown_y())*0.5
	_focus(Vector3(0,public_mid,0),22,430)

## Aim with the same off-axis style lens as tools/views.py, keeping verticals upright.
func _focus(target: Vector3,heading: float,distance: float) -> void:
	var a := deg_to_rad(heading)
	var forward := Vector3(sin(a),0,-cos(a))
	var right := Vector3(cos(a),0,sin(a))
	var side := (Builder.W*0.5-Builder.U0)*distance/Builder.F
	pos=target-forward*distance-right*side
	yaw=-a
	pitch=0
	lens_shift=0
	_apply()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not Sim.shot_mode:
		match event.physical_keycode:
			KEY_J:
				var z := (BranchPlan.PASSAGE_BACK+BranchPlan.PASSAGE_FRONT)*0.5
				_focus(Vector3(0,BranchPlan.street_y()+7,z),12,170)
				return
			KEY_T:
				_focus(Vector3(0,BranchPlan.garden_y()+10,39),18,145)
				return
			KEY_K:
				_focus(Vector3(0,15,BranchPlan.BASE_HALF_Z),12,205)
				return
			KEY_L:
				_focus(Vector3(0,15,64),8,62)
				return
			KEY_B:
				var mid := (BranchPlan.ground_y()+BranchPlan.crown_y())*0.5
				var distance := (BranchPlan.crown_y()-BranchPlan.ground_y())*1.35
				_focus(Vector3(0,mid,0),22,distance)
				return
	super._unhandled_input(event)
