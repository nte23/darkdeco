extends "res://tower/fly_cam.gd"
## Fly camera of scene "gardens": the tower scene's fly camera reused (tower/fly_cam.gd, itself the
## open world's openworld/fly_cam.gd: keys, HUD, style lens, --pose=x,y,z,yaw[,pitch], --free,
## --hud; F or --tw-fog=1 previews the city haze), with the Gardens' own home pose: out in the
## south-west, looking north-east at the whole mountain (base to summit hall). H returns there.
## The pose is sized from gardens/plan.gd, so it follows the mountain's width and height.

const GPlan = preload("res://gardens/plan.gd")

const HOME_YAW_DEG := 45.0       ## looking north-east (degrees right of north): from the south-west
const HOME_PITCH_DEG := 4.0      ## degrees down (a lens shift in the style lens)
const HOME_MARGIN := 1.25        ## frame height / mountain height


## Distance from the mountain's axis so that the mountain (L2 .. roof) fills the frame's height
## with a margin (style lens: 941 px high at a focal length of 1000 px), plus half the diagonal.
static func home_dist_g() -> float:
	var tall := GPlan.roof_y() - GPlan.base_y()
	return tall * HOME_MARGIN * 1000.0 / 941.0 + GPlan.BASE * 0.5 * sqrt(2.0)


static func home_pos_g() -> Vector3:
	var a := deg_to_rad(HOME_YAW_DEG)
	var fwd := Vector3(sin(a), 0.0, -cos(a))
	var right := Vector3(cos(a), 0.0, sin(a))
	var dist := home_dist_g()
	# the style lens' principal point sits left of the frame's middle: slide so the axis is mid-frame
	var side := (1672.0 * 0.5 - 530.0) * dist / 1000.0
	var mid := 0.5 * (GPlan.base_y() + GPlan.roof_y())
	return Vector3(0.0, mid, 0.0) - fwd * dist - right * side


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_g()
		home()


func home() -> void:
	pos = home_pos_g()
	yaw = -deg_to_rad(HOME_YAW_DEG)
	pitch = 0.0
	lens_shift = _pitch_to_shift(-deg_to_rad(HOME_PITCH_DEG))
	_apply()
