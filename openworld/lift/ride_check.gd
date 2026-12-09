extends SceneTree
## Ride test of the plaza lift (openworld/lift/lift.gd, actor plaza/actors/lift.gd) in the open world.
## Windows: python tools/hidden_run.py --timeout 500 -- GODOT --path . --script res://openworld/lift/ride_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
## Walker at the L2 door, key, ride up; he stands on the L4 floor and walks; ride down, the camera is
## back on its boom; a call from the other stop; the ride dropped by an R reset; a live rebuild of
## the plaza mid-ride (no stale HUD prompt after it); a call made while the empty cab runs to the
## other stop; he faces the stop's look after arriving; the ride camera's path is clear of
## colliders at ten heights. Prints PASS / FAIL lines and a total.

const Sim = preload("res://scripts/sim.gd")
const PPlan = preload("res://plaza/plan.gd")
const DT := 1.0 / 60.0
const WALK_DISTANCE := 5.5
var main: Node
var vehicle: CharacterBody3D
var walker: CharacterBody3D
var plaza: Node3D
var camera: Camera3D
var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
	print("PASS: " if ok else "FAIL: ", label)


func tick(frames: int) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, Vector3.ZERO, false)


func lift() -> Node:
	return plaza.content.get_node_or_null("lift") if is_instance_valid(plaza.content) else null


func run() -> void:
	Engine.physics_ticks_per_second = 240
	Engine.time_scale = 4.0
	Engine.max_physics_steps_per_frame = 64
	Sim.scene = "openworld"
	Sim.shot_mode = true
	Sim.frozen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	var city := get_first_node_in_group("openworld_city")
	plaza = city._handbuilt.get_node_or_null("plaza") if city != null else null
	if vehicle == null or plaza == null or lift() == null:
		push_error("speeder, plaza or its lift missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	camera = root.get_viewport().get_camera_3d()
	walker = vehicle.pilot.walker
	await physics_frame
	await physics_frame
	walker._active = true
	var L: Node = lift()
	var y2 := PPlan.plaza_y()
	var y4 := PPlan.deck_y()

	# ---- 1. up: at the L2 door, the key, the ride
	await _put(L, 0)
	check(walker.is_on_floor() and absf(walker.global_position.y - y2) < 0.2, "the walker stands on the square in front of the L2 door (y %.2f)" % walker.global_position.y)
	await process_frame
	check(L.zone_of_walker() == 0, "he is in the L2 door's zone")
	check(String(vehicle.get_meta("lift_prompt", "")).contains("Aufzug"), "the HUD prompt offers the lift: '%s'" % String(vehicle.get_meta("lift_prompt", "")))
	check(L.use(), "the key starts the ride (cab waiting at L2)")
	check(vehicle.has_meta("lift_ride"), "the camera is told about the ride")
	var stats: Dictionary = await _ride(L)
	var travel: float = float(stats["travel"])
	check(travel >= 18.0 and travel <= 24.0, "the 164 m take %.1f s (18-24)" % travel)
	check(bool(stats["outside"]), "mid-ride the camera is outside: %.1f m from him, level (basis up %.3f)" % [float(stats["cam_dist"]), float(stats["cam_up"])])
	check(int(stats["guard"]) == 0, "the fall guard never fired (%d)" % int(stats["guard"]))
	var stand4: Vector3 = L.to_global(L.stops[1]["stand"])
	await tick(30)
	var p := walker.global_position
	check(absf(p.y - y4) < 0.2 and Vector2(p.x - stand4.x, p.z - stand4.z).length() < 0.2, "he stands on the L4 floor at the door (dy %.3f, off %.3f m)" % [p.y - y4, Vector2(p.x - stand4.x, p.z - stand4.z).length()])
	check(walker.is_on_floor() and walker._active, "on the floor and free to walk")
	check(not vehicle.has_meta("lift_ride"), "the ride meta is gone")
	check(int(L.cab_stop) == 1, "the cab stays at L4")
	check(_facing(L, 1) > 0.95, "at L4 he faces the stop's look (dot %.2f)" % _facing(L, 1))
	# walk: a second of input (west, along the landing to the deck)
	var before := walker.global_position
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if captured:
		Input.action_press("move_left")
		await tick(90)
		Input.action_release("move_left")
	else:
		walker.velocity = Vector3(-1.3, 0, 0)
		for i in 60:
			await physics_frame
			walker.velocity.x = -1.3
			walker.move_and_slide()
			vehicle.advance(DT, Vector3.ZERO, false)
	await tick(30)
	var moved := Vector2(walker.global_position.x - before.x, walker.global_position.z - before.z).length()
	check(moved > 0.5 and absf(walker.global_position.y - y4) < 0.2, "he walks off on the L4 floor (%.2f m, input %s)" % [moved, "keys" if captured else "velocity"])

	# ---- 2. down again: the camera back on its boom
	await _put(L, 1)
	check(L.use(), "the key at L4 starts the ride down")
	stats = await _ride(L)
	await tick(60)
	await process_frame
	await process_frame
	p = walker.global_position
	var stand2: Vector3 = L.to_global(L.arrive_spot(0))
	check(absf(p.y - y2) < 0.2 and Vector2(p.x - stand2.x, p.z - stand2.z).length() < 0.2, "down: he stands on the L2 floor (dy %.3f)" % (p.y - y2))
	var focus: Vector3 = walker.global_position + Vector3.UP * 1.05
	var cd := camera.global_position.distance_to(focus)
	check(not vehicle.has_meta("lift_ride") and cd > 3.0 and cd < 7.5, "the camera is back on the walking boom (%.2f m from his focus, boom %.1f)" % [cd, WALK_DISTANCE])
	check(absf(camera.global_basis.y.dot(Vector3.UP) - 1.0) < 0.001, "the camera stays level (verticals vertical)")
	check(_facing(L, 0) > 0.95, "at L2 he faces the stop's look, away from the camera (dot %.2f)" % _facing(L, 0))
	var cam_fwd := -camera.global_basis.z
	var look0: Vector3 = L.global_basis * (L.stops[0]["look"] as Vector3)
	check(Vector2(cam_fwd.x, cam_fwd.z).normalized().dot(Vector2(look0.x, look0.z).normalized()) > 0.9, "at L2 the camera looks along the stop's look")

	# ---- 3. a call: the cab at L2, the walker at L4
	await _put(L, 1)
	check(L.use() and int(L.called) == 1, "at L4 with the cab at L2 the key calls it")
	var started := false
	for i in 4000:
		await tick(1)
		if not L.ride.is_empty():
			started = true
			break
	check(started, "the called cab arrives and the ride starts by itself")
	if started:
		await _ride(L)
		check(absf(walker.global_position.y - y2) < 0.2, "the called ride ends on L2")

	# ---- 4. R reset mid-ride: dropped, nobody left frozen
	await _put(L, 0)
	L.use()
	await _ride_for(L, 12.0)
	vehicle.reset_at_dock()
	await tick(6)
	await process_frame
	check(L.ride.is_empty() and not vehicle.has_meta("lift_ride"), "an R reset mid-ride drops the ride")
	check(walker._active and vehicle.is_walking(), "the walker is free at the speeder after the reset")
	for i in 3000:
		await tick(1)
		if int(L.cab_stop) >= 0:
			break
	check(int(L.cab_stop) == 1, "the cab finishes its trip empty (at stop %d)" % int(L.cab_stop))

	# ---- 5. live rebuild mid-ride: set down at the destination, released
	await _put(L, 1)
	L.use()
	await _ride_for(L, 10.0)
	plaza._rebuild("ride check")
	await tick(4)
	await process_frame
	var L2: Node = lift()
	p = walker.global_position
	check(L2 != null and L2 != L, "the rebuild made a new lift")
	check(absf(p.y - y2) < 0.25 and walker._active and not vehicle.has_meta("lift_ride"), "a rebuild mid-ride sets him down on L2 and frees him (y %.2f)" % p.y)
	await tick(30)
	check(walker.is_on_floor(), "he stands after the rebuild")
	await process_frame
	var owner_ok: bool = not vehicle.has_meta("lift_prompt") or int(vehicle.get_meta("lift_prompt_owner", 0)) == L2.get_instance_id()
	check(owner_ok, "no stale lift prompt from the old lift after the rebuild ('%s')" % String(vehicle.get_meta("lift_prompt", "")))

	# ---- 6. a call made while the empty cab runs to the other stop is served when it gets there
	L = L2
	await _put(L, 0)
	L.use()
	await _ride_for(L, 12.0)
	vehicle.reset_at_dock()
	await tick(6)
	await process_frame
	await _put(L, 0)
	check(not L.trip.is_empty() and int(L.trip["to"]) == 1, "the dropped ride's cab is still running empty to L4")
	check(L.use() and int(L.called) == 0, "the key at L2 calls the cab while it runs away")
	started = false
	for i in 8000:
		await tick(1)
		if not L.ride.is_empty():
			started = true
			break
	check(started, "the cab goes on from L4 to the call at L2 and the ride starts")
	if started:
		await _ride(L)
		check(absf(walker.global_position.y - y4) < 0.2, "that ride ends on L4")

	# ---- 7. the ride camera's path is clear of colliders (spec sanity, before the camera's own sweep)
	var space := walker.get_world_3d().direct_space_state
	var blocked := 0
	for k in 11:
		var yy := lerpf(y2, y4, k / 10.0)
		var pts: Array = L.shot_points(yy - L.global_position.y, yy - L.global_position.y)
		var q := PhysicsRayQueryParameters3D.create(pts[2], pts[0], 0xFFFFFFFF)
		q.exclude = [walker.get_rid(), vehicle.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			blocked += 1
			print("  camera path blocked at y %.1f by %s at %s" % [yy, hit.collider, hit.position])
	check(blocked == 0, "the ride camera sees the cab from outside at 11 heights (%d blocked)" % blocked)

	print("LIFT CHECKS ", checks, " / FAILURES ", failures.size())
	for f in failures:
		print("FAILED: ", f)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


## How well the walker faces stop i's look (dot of his forward with it).
func _facing(L: Node, i: int) -> float:
	var f := Vector3(sin(float(walker.yaw)), 0, cos(float(walker.yaw)))
	var l: Vector3 = L.global_basis * (L.stops[i]["look"] as Vector3)
	l.y = 0.0
	return f.dot(l.normalized())


## Put the walker on stop i's standing spot and let him settle.
func _put(L: Node, i: int) -> void:
	var at: Vector3 = L.to_global(L.stops[i]["stand"])
	walker.global_position = at + Vector3.UP * 0.05
	walker.velocity = Vector3.ZERO
	walker._active = true
	vehicle._last_floor = at
	await tick(40)
	# physics ticks run many to a frame here: let the lift's _process see him
	for k in 3:
		await process_frame


## Run the current ride to its end; returns the travel time and what the camera did mid-way.
func _ride(L: Node) -> Dictionary:
	var out := {"travel": 0.0, "outside": false, "cam_dist": 0.0, "cam_up": 0.0, "guard": 0}
	if L.ride.is_empty():
		return out
	out["travel"] = float(L.ride["t2"]) - float(L.ride["t1"])
	var mid := (float(L.ride["t1"]) + float(L.ride["t2"])) * 0.5
	var sampled := false
	var last := walker.global_position
	for i in 20000:
		await tick(1)
		if L.ride.is_empty():
			break
		if walker.global_position.distance_to(last) > 3.0:
			out["guard"] = int(out["guard"]) + 1
		last = walker.global_position
		if not sampled and float(L.ride["tau"]) > mid:
			await process_frame
			sampled = true
			var d := camera.global_position - walker.global_position
			out["cam_dist"] = Vector2(d.x, d.z).length()
			out["cam_up"] = camera.global_basis.y.dot(Vector3.UP)
			out["outside"] = float(out["cam_dist"]) > 15.0 and absf(float(out["cam_up"]) - 1.0) < 0.001
	await process_frame
	return out


func _ride_for(L: Node, seconds: float) -> void:
	for i in 20000:
		await tick(1)
		if L.ride.is_empty() or float(L.ride["tau"]) >= seconds:
			break
