extends "res://tower/fly_cam.gd"
## Fly camera of scene "footbench": the tower scene's fly camera (as blank/fly_cam.gd), home pose
## 300 m south of the three hosts' fronts at L2, looking north. H returns there.

const OpenPlanB = preload("res://openworld/plan.gd")

const HOME_DIST_BENCH := 300.0


static func home_pos_bench() -> Vector3:
	return Vector3(0.0, OpenPlanB.layer_y(1) + 10.0, 50.0 + HOME_DIST_BENCH)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_bench()
		home()


func home() -> void:
	pos = home_pos_bench()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
