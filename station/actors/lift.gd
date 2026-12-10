extends "res://openworld/lift/lift.gd"
## MERIDIAN's lift: the cab between STATION WEST's terrace (L2, at the platform's height) and the
## plaza (L4), in the slot on the west tower's front. Everything is the shared module
## openworld/lift/lift.gd; the spec comes from station/plan.gd lift_spec(), the slot and the door
## frames are drawn by station/regions/liftway.gd, the floors at both doors are in
## station/regions/nav.gd (L4) and nav_l2.gd (the terrace).
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
##
## THE CAMERA STOP: regions/body.gd cuts the slot out of the tower, so the open world's flight
## copies of the tower (layer 8, the layer the follow camera sweeps, speeder/camera.gd
## _clear_camera) have a hole there, and a boom swinging back toward the tower ends up inside the
## slot. A thin invisible box over the slot's whole mouth on the flight layer closes it for the
## camera (and the speeder). The walker on authored nav collides with layer 1 only, so it never
## stops him. During a ride it is switched off (the module's own outside shot and the boom round a
## rider inside the cab must not hit it) and on again when the ride ends.

const Plan = preload("res://station/plan.gd")
const CAMERA_LAYER := 1 << 3   ## = openworld/speeder/collisions.gd FLIGHT_LAYER

var _cam_stop: StaticBody3D


func setup(world, opts: Dictionary) -> void:
	name = "lift"
	var sp := Plan.lift_spec()
	setup_lift(world, opts, sp)
	_cam_stop = StaticBody3D.new()
	_cam_stop.name = "camera_stop"
	_cam_stop.collision_layer = CAMERA_LAYER
	_cam_stop.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var y0: float = sp["bottom"]
	var y1: float = sp["top"]
	var w: float = (sp["slot"] as Vector2).x + 0.1
	box.size = Vector3(w, y1 - y0, 0.12)
	cs.shape = box
	_cam_stop.add_child(cs)
	var at: Vector3 = sp["at"]
	_cam_stop.position = Vector3(at.x, (y0 + y1) * 0.5, at.z - 0.06)
	add_child(_cam_stop)


## THE RIDE'S FIRST YAW: the module keeps the boom's yaw when a ride begins (only its --lift-ride
## shots start facing the door). With the camera stop off, a boom that faced AWAY from the door
## (he turned round at the door to look over the plaza or the canyon, or backed up to it) swings
## into the slot or blends ~180 deg into a flat wall for the first seconds, and at ~80 deg off it
## fills the frame with the lit cab from 5 m. So when a ride begins
## with the boom more than 45 deg off the door-facing yaw, start from the door-facing yaw (the
## cut to behind him, looking at the door, the module's shots already use).
func boom_yaw(current: float) -> float:
	if not ride.is_empty() and _start_yaw == null:
		var door := _cam_yaw_of(-nrm)
		if absf(angle_difference(current, door)) > PI * 0.25:
			_start_yaw = door
	return super(current)


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(_cam_stop):
		_cam_stop.collision_layer = CAMERA_LAYER if ride.is_empty() else 0
