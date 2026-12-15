extends Node
## Integration check. Use the actual car, walker, lift and installed
## world colliders. Positions below are in the station's unscaled frame.
const D = preload("res://lantern/plan.gd")
const Lift = preload("res://lantern/central_lift.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
var failures := 0
var frame := Transform3D(Basis(Vector3.UP, D.FRONT), D.CENTRAL)
var walker: CharacterBody3D


func verify(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("[central] FAIL " + label)


func route(y: float, points: Array) -> void:
	var start := Vector3(0, y + 0.06, 3.65)
	for p: Vector2 in points:
		var end := Vector3(p.x, start.y, p.y)
		var pose := Transform3D(Basis.IDENTITY, frame * start)
		verify(
			not walker.test_move(pose, frame.basis * (end - start)), "walk %s -> %s" % [start, end]
		)
		var steps := ceili(start.distance_to(end) * 2)
		for j in steps:
			pose.origin = frame * start.lerp(end, (j + 1.0) / steps)
			verify(walker.test_move(pose, Vector3.DOWN * 0.18), "support %s" % pose.origin)
		start = end


func run(lift: Lift) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var car = get_tree().get_first_node_in_group("speeder_vehicle")
	walker = car.pilot.walker
	car.interact()
	car.advance(0.1, Vector3.UP, false)
	verify(car.is_flying(), "launch at Café Lune")
	car.global_position = frame * Vector3(12, 3.8, 25)
	car.heading = D.FRONT
	car.velocity = Vector3.ZERO
	car.interact()
	for j in 240:
		if car.state != Vehicle.State.Docking:
			break
		car.advance(1.0 / 60, Vector3.ZERO, false)
	verify(car.state == Vehicle.State.Docked and car.landing.validate(car.berth), "Atlas landing")
	car.interact()
	verify(car.is_walking() and car._boarding_target() == 0, "exit and reboard")
	var exit := frame.inverse() * walker.global_position
	print("[central] Atlas exit ", exit)
	route(0, [Vector2(0, 25), Vector2(exit.x, exit.z)])
	# Approach the openings squarely. A diagonal from the corridor hits the bars.
	for x in [24.5, 32.5, 40.5, 48.5]:
		route(0, [Vector2(5.1, 3.65), Vector2(5.1, 0), Vector2(x, 0), Vector2(x, -8)])
	route(0, [Vector2(-5.1, 3.65), Vector2(-5.1, 0), Vector2(-34, 0), Vector2(-34, 8)])
	route(-12, [Vector2(5, 3.65), Vector2(5, -9), Vector2(9, -9)])
	route(14, [Vector2(0, 9)])
	route(52, [Vector2(5, 3.65), Vector2(5, -4), Vector2(0, -4), Vector2(0, -22)])
	for s: float in [-1, 1]:
		route(14, [Vector2(0, 9.5), Vector2(s * 30, 9.5), Vector2(s * 30, -12)])
		route(120, [Vector2(s * 5, 3.65), Vector2(s * 5, 0), Vector2(s * 22, 0)])
	route(170, [Vector2(0, 22)])
	route(308, [Vector2(6, 4), Vector2(6, 15), Vector2(0, 15), Vector2(0, 19)])
	route(331, [Vector2(0, 18)])
	for face in 4:
		var y: float = [170, 120, 52, 120][face]
		var yaw := D.FRONT + face * PI / 2
		var forward := Basis(Vector3.UP, yaw).z
		var at := D.CENTRAL + forward * 17.5 + Vector3.UP * y
		var pad: Dictionary = car.landing.find(at + Vector3.UP * 3.8, yaw)
		verify(
			pad.get("ground", false) and pad.position.distance_to(at) < 2.0, "bay %d" % (face + 1)
		)
		var pose := Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.06)
		verify(walker.test_move(pose, forward * 8), "outer rail %d" % (face + 1))
		for s: float in [-1, 1]:
			verify(
				walker.test_move(pose, forward.cross(Vector3.UP) * s * 10),
				"side rail %d" % (face + 1)
			)
	lift._find_vehicle()
	walker.global_position = lift.to_global(lift.arrive_spot(1))
	for i in [0, 2, 3, 4, 5, 6, 7, 1]:
		lift.destination = i
		if not lift.use():
			verify(false, "board lift for %d" % i)
			return
		for tick in 240:
			lift._step_ride(0.1)
			if lift.ride.is_empty():
				break
		verify(lift.zone_of_walker() == i and not car.has_meta("lift_ride"), "arrive %d" % i)
	car.pilot.show_at(frame * exit, D.FRONT)
	car.interact()
	verify(car.state == Vehicle.State.Docked, "board the same car after the tour")
	print("[central] failures: ", failures)
