extends SceneTree
## Ride test of THE COURIER's foot lift (openworld/lift/lift.gd, actor press/actors/lift.gd) in the
## open world: a copy of station/tools/ride_check.gd for building "press" and lift "courier".
## Windows: python tools/hidden_run.py --timeout 500 -- GODOT --path . --script res://press/tools/ride_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
## Walker at the L4 door (the gallery to the doorstep), key, ride down; he stands on the L2 walk and
## walks 2 m west along it; ride up, he walks off on the gallery; a call from the other stop; the ride
## dropped by an R reset; a live rebuild of the building mid-ride. Prints PASS / FAIL lines and a total.

const Sim = preload("res://scripts/sim.gd")
const PPlan = preload("res://press/plan.gd")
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
	plaza = city._handbuilt.get_node_or_null("press") if city != null else null
	if vehicle == null or plaza == null or lift() == null:
		push_error("speeder, press or its lift missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	camera = root.get_viewport().get_camera_3d()
	walker = vehicle.pilot.walker
	await physics_frame
	await physics_frame
	walker._active = true
	var L: Node = lift()
	var y2 := PPlan.layer_y(1)
	var y4 := PPlan.entry_y()

	# ---- 1. down: at the L4 door (the cab is sent to L4 first), the key, the ride
	if int(L.cab_stop) != 1:
		# the cab waits at L2 (home 0): ride it up once first
		await _put(L, 0)
		L.use()
		await _ride(L)
		await tick(20)
	await _put(L, 1)
	check(walker.is_on_floor() and absf(walker.global_position.y - y4) < 0.2, "the walker stands on the gallery in front of the L4 door (y %.2f)" % walker.global_position.y)
	await process_frame
	check(L.zone_of_walker() == 1, "he is in the L4 door's zone")
	check(String(vehicle.get_meta("lift_prompt", "")) != "", "the HUD prompt offers the ride: '%s'" % String(vehicle.get_meta("lift_prompt", "")))
	check(L.use(), "the key starts the ride (cab waiting at L4)")
	check(vehicle.has_meta("lift_ride"), "the camera is told about the ride")
	var stats: Dictionary = await _ride(L)
	var travel: float = float(stats["travel"])
	check(travel >= 14.0 and travel <= 30.0, "the 164 m take %.1f s (14-30)" % travel)
	check(bool(stats["outside"]), "mid-ride the camera is outside: %.1f m from him, level (basis up %.3f)" % [float(stats["cam_dist"]), float(stats["cam_up"])])
	check(int(stats["guard"]) == 0, "the fall guard never fired (%d)" % int(stats["guard"]))
	var stand2: Vector3 = L.to_global(L.stops[0]["stand"])
	await tick(30)
	await process_frame
	await process_frame
	var p := walker.global_position
	check(absf(p.y - y2) < 0.06 and Vector2(p.x - stand2.x, p.z - stand2.z).length() < 0.2, "he stands on the walk at the L2 door (y %.3f, plat %.2f, off %.3f m)" % [p.y, y2, Vector2(p.x - stand2.x, p.z - stand2.z).length()])
	check(walker.is_on_floor() and walker._active, "on the floor and free to walk")
	check(not vehicle.has_meta("lift_ride") and int(L.cab_stop) == 0, "the ride meta is gone, the cab stays at L2")
	var focus: Vector3 = walker.global_position + Vector3.UP * 1.05
	var cd := camera.global_position.distance_to(focus)
	check(cd > 0.2 and cd < 7.5, "the camera is back on the walking boom (%.2f m from his focus, boom %.1f)" % [cd, WALK_DISTANCE])
	check(absf(camera.global_basis.y.dot(Vector3.UP) - 1.0) < 0.001, "the camera stays level (verticals vertical)")
	# walk 2 m along the walk, west
	var b2 := walker.global_position
	for i in 120:
		await physics_frame
		walker.velocity = Vector3(-1.3, walker.velocity.y, 0)
		walker.move_and_slide()
		vehicle.advance(DT, Vector3.ZERO, false)
	await tick(30)
	var moved2 := b2.x - walker.global_position.x
	check(moved2 > 2.0 and absf(walker.global_position.y - y2) < 0.2, "he walks %.2f m along the walk (y %.2f)" % [moved2, walker.global_position.y])

	# ---- 2. up again: the cab waits at L2
	await _put(L, 0)
	check(L.use(), "the key at L2 starts the ride up")
	stats = await _ride(L)
	await tick(60)
	await process_frame
	p = walker.global_position
	var stand4: Vector3 = L.to_global(L.stops[1]["stand"])
	check(absf(p.y - y4) < 0.2 and Vector2(p.x - stand4.x, p.z - stand4.z).length() < 0.2, "up: he stands on the gallery at the L4 door (dy %.3f)" % (p.y - y4))
	var before := walker.global_position
	for i in 90:
		await physics_frame
		walker.velocity = Vector3(1.3, walker.velocity.y, 0)
		walker.move_and_slide()
		vehicle.advance(DT, Vector3.ZERO, false)
	await tick(30)
	var moved := Vector2(walker.global_position.x - before.x, walker.global_position.z - before.z).length()
	check(moved > 0.5 and absf(walker.global_position.y - y4) < 0.2, "he walks off east on the L4 ledge toward the gallery (%.2f m)" % moved)

	# ---- 3. a call: the cab at L4, the walker at L2
	await _put(L, 0)
	check(L.use() and int(L.called) == 0, "at L2 with the cab at L4 the key calls it")
	var started := false
	for i in 6000:
		await tick(1)
		if not L.ride.is_empty():
			started = true
			break
	check(started, "the called cab arrives and the ride starts by itself")
	if started:
		await _ride(L)
		await tick(10)
		check(absf(walker.global_position.y - y4) < 0.2, "the called ride ends on L4")

	# ---- 4. R reset mid-ride: dropped, nobody left frozen
	await _put(L, 1)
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
	check(int(L.cab_stop) == 0, "the cab finishes its trip empty (at stop %d)" % int(L.cab_stop))

	# ---- 5. live rebuild mid-ride (up): set down at the destination, released
	await _put(L, 0)
	L.use()
	await _ride_for(L, 10.0)
	plaza._rebuild("ride check")
	await tick(4)
	await process_frame
	var L2: Node = lift()
	p = walker.global_position
	check(L2 != null and L2 != L, "the rebuild made a new lift")
	check(absf(p.y - y4) < 0.25 and walker._active and not vehicle.has_meta("lift_ride"), "a rebuild mid-ride sets him down on L4 and frees him (y %.2f)" % p.y)
	await tick(30)
	check(walker.is_on_floor(), "he stands after the rebuild")

	print("LIFT CHECKS ", checks, " / FAILURES ", failures.size())
	for f in failures:
		print("FAILED: ", f)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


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
