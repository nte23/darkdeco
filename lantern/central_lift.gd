extends "res://openworld/lift/lift.gd"
## CENTRAL has an enclosed shaft. Keep the camera inside during travel.
const D = preload("res://lantern/plan.gd")
const LEVELS := [-12.0, 0.0, 14.0, 52.0, 120.0, 170.0, 308.0, 331.0]
const NAMES := [
	"Labor & Archiv",
	"Halle & Garage",
	"Mordkommission",
	"Transport · 3",
	"Streife · 2 / 4",
	"Einsatzleitung · 1",
	"Leitstelle",
	"Funkdach"
]
const HALL := 1
const SLOT := Vector2(3.6, 3.4)
const DOOR := 2.0
var destination := -1


static func specification() -> Dictionary:
	var floors := []
	for i in LEVELS.size():
		var y: float = LEVELS[i]
		floors.append(
			{
				"y": y,
				"name": NAMES[i],
				"stand": Vector3(0, y, 1.65),
				"look": Vector3.BACK,
				"deck": Vector2(10, 1),
				"apron": Vector3(4, 4, 4)
			}
		)
	return {
		"id": "central",
		"at": Vector3.ZERO,
		"normal": Vector3.BACK,
		"slot": SLOT,
		"bottom": LEVELS.front() - 0.6,
		"top": LEVELS.back() + 4.2,
		"face_w": Vector2(2.2, 2.2),
		"cab": Vector3(3.2, 3.25, 3.0),
		"speed": 36.0,
		"ramp": 1.25,
		"home": HALL,
		"stops": floors,
		"camera_stop": true,
		"camera":
		{"out": 5.0, "side": 0.0, "clear_from": 1.5, "start_cut": 55.0, "rise": 0.0, "lag": 0.0}
	}


func setup(world, opts: Dictionary) -> void:
	name = "CentralLift"
	rotation.y = D.FRONT
	position = D.CENTRAL + basis.z * DOOR
	setup_lift(world, opts, specification())


func next_stop(i: int) -> int:
	if destination >= 0 and destination != i:
		return destination
	return HALL if i != HALL else HALL + 1


func _speeder_first() -> bool:
	return is_instance_valid(vehicle) and vehicle._boarding_target() >= 0


func _offer() -> void:
	var i := zone_of_walker()
	if i < 0:
		destination = -1
	super._offer()
	if i >= 0 and called < 0 and ride.is_empty() and not _speeder_first():
		_set_prompt("Q / E · Etage    F · " + NAMES[next_stop(i)])


func _unhandled_input(event: InputEvent) -> void:
	if (
		not Sim.shot_mode
		and event is InputEventKey
		and event.pressed
		and not event.echo
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and ride.is_empty()
		and called < 0
		and event.physical_keycode in [KEY_Q, KEY_E]
	):
		var i := zone_of_walker()
		if i >= 0 and not _speeder_first():
			var step := 1 if event.physical_keycode == KEY_E else -1
			destination = posmod(next_stop(i) + step, stops.size())
			if destination == i:
				destination = posmod(i + step, stops.size())
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func camera_pose(boom_pos: Vector3, boom_basis: Basis, boom_aim: Vector3, clear = null) -> Array:
	if ride.is_empty():
		return [boom_pos, boom_basis, boom_aim]
	var t: float = ride.tau
	var inside := smoothstep(ride.t_in, ride.t1, t) * (1.0 - smoothstep(ride.t2, ride.t3, t))
	var eye := to_global(Vector3(0, cab_y + 1.53, -0.19))
	if inside == 1.0:
		return [eye, global_basis, eye - global_basis.z]
	# Frame the door from the landing while he gets in and out.
	var shot := super.camera_pose(boom_pos, boom_basis, boom_aim, clear)
	if inside > 0.0:
		var pos: Vector3 = shot[0].lerp(eye, inside)
		return [
			pos, shot[1].slerp(global_basis, inside), shot[2].lerp(eye - global_basis.z, inside)
		]
	return shot
