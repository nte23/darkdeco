extends "res://tower/fly_cam.gd"
## Fly camera of scene "gardens_lab": the tower scene's fly camera (tower/fly_cam.gd: keys, HUD,
## style lens, --pose=x,y,z,yaw[,pitch], --free; F previews the city haze). Home pose: LAB_DIST m
## south of the origin at L2 + LAB_UP, looking north at the test pieces, a little down.
## Test regions are expected to stand round x 0, d 0 on L2 (gardens/plan.gd base_y()).

const GPlan = preload("res://gardens/plan.gd")

const LAB_DIST := 70.0       ## m south of the origin
const LAB_UP := 14.0         ## m above L2
const LAB_PITCH_DEG := 10.0  ## degrees down (a lens shift in the style lens)


static func home_pos_lab() -> Vector3:
	return Vector3(0.0, GPlan.base_y() + LAB_UP, LAB_DIST)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_lab()
		home()


func home() -> void:
	pos = home_pos_lab()
	yaw = 0.0
	pitch = 0.0
	lens_shift = _pitch_to_shift(-deg_to_rad(LAB_PITCH_DEG))
	_apply()
