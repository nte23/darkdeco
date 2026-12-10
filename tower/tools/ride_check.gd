extends SceneTree
## Ride test of the casino's EAST LIFT (openworld/lift/lift.gd, actor tower/actors/lift.gd, slot and
## ledges from the foot kit: tower/regions/foot_shared.gd) in the open world. A copy of
## openworld/lift/ride_check.gd for building "casino" and its three stops (L1 ledge, L2 walk, L4 ledge).
## Windows: python tools/hidden_run.py --timeout 500 -- GODOT --path . --script res://tower/tools/ride_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
## The key rides the cycle L2 -> L4 -> L1 -> L2. Walker at the L2 door, key, ride up; he stands on
## the L4 ledge and walks; key, ride down to L1, he stands on the L1 ledge and walks; key, ride to L2;
## a call from L4 with the cab at L2; an R reset mid-ride; a live rebuild of the casino mid-ride.
## Prints PASS / FAIL lines and a total.

const Sim = preload("res://scripts/sim.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle: CharacterBody3D
var walker: CharacterBody3D
var bld: Node3D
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
	return bld.content.get_node_or_null("lift") if is_instance_valid(bld.content) else null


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
	bld = city._handbuilt.get_node_or_null("casino") if city != null else null
	if vehicle == null or bld == null or lift() == null:
		push_error("speeder, casino or its lift missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	camera = root.get_viewport().get_camera_3d()
	walker = vehicle.pilot.walker
	await physics_frame
	await physics_frame
	walker._active = true
	var L: Node = lift()
	var ys: Array = L.stops.map(func(s): return float(s["y"]))
	print("casino lift: stops ", ys, " home ", L.cab_stop)

	# ---- 1. L2 -> L4
	await _put(L, 1)
	check(walker.is_on_floor() and absf(walker.global_position.y - ys[1]) < 0.2, "he stands on the L2 walk at the door (y %.2f)" % walker.global_position.y)
	await process_frame
	check(L.zone_of_walker() == 1, "he is in the L2 door's zone")
	check(String(vehicle.get_meta("lift_prompt", "")).contains("Aufzug"), "the HUD prompt offers the lift: '%s'" % String(vehicle.get_meta("lift_prompt", "")))
	check(L.use(), "the key starts the ride (cab waiting at L2)")
	var stats: Dictionary = await _ride(L)
	check(int(stats["guard"]) == 0, "the fall guard never fired")
	check(bool(stats["outside"]), "mid-ride the camera is outside (%.1f m, up %.3f)" % [float(stats["cam_dist"]), float(stats["cam_up"])])
	await tick(30)
	await _arrived(L, 2, "L4 ledge")

	# ---- 2. L4 -> L1
	await _put(L, 2)
	check(L.use(), "the key at L4 starts the ride (to L1)")
	stats = await _ride(L)
	check(int(stats["guard"]) == 0, "the fall guard never fired (L4 -> L1)")
	await tick(30)
	await _arrived(L, 0, "L1 ledge")

	# ---- 3. L1 -> L2
	await _put(L, 0)
	check(L.use(), "the key at L1 starts the ride (to L2)")
	stats = await _ride(L)
	await tick(30)
	await _arrived(L, 1, "L2 walk")

	# ---- 4. a call: the cab at L2, the walker at L4
	await _put(L, 2)
	check(L.use() and int(L.called) == 2, "at L4 with the cab at L2 the key calls it")
	var started := false
	for i in 8000:
		await tick(1)
		if not L.ride.is_empty():
			started = true
			break
	check(started, "the called cab arrives and the ride starts by itself")
	if started:
		await _ride(L)
		await tick(10)
		check(absf(walker.global_position.y - ys[0]) < 0.25, "the called ride ends on L1 (y %.2f)" % walker.global_position.y)

	# ---- 5. R reset mid-ride
	await _put(L, 0)
	L.use()
	await _ride_for(L, 4.0)
	vehicle.reset_at_dock()
	await tick(6)
	await process_frame
	check(L.ride.is_empty() and not vehicle.has_meta("lift_ride"), "an R reset mid-ride drops the ride")
	check(walker._active and vehicle.is_walking(), "the walker is free after the reset")

	# ---- 6. live rebuild mid-ride: set down at the destination, released
	for i in 4000:
		await tick(1)
		if int(L.cab_stop) >= 0:
			break
	await _put(L, int(L.cab_stop))
	var dest: int = L.next_stop(int(L.cab_stop))
	L.use()
	await _ride_for(L, 6.0)
	bld._rebuild("ride check")
	await tick(4)
	await process_frame
	var L2: Node = lift()
	var p := walker.global_position
	check(L2 != null and L2 != L, "the rebuild made a new lift")
	check(absf(p.y - float(ys[dest])) < 0.25 and walker._active and not vehicle.has_meta("lift_ride"), "a rebuild mid-ride sets him down on stop %d and frees him (y %.2f)" % [dest, p.y])
	await tick(30)
	check(walker.is_on_floor(), "he stands after the rebuild")

	print("LIFT CHECKS ", checks, " / FAILURES ", failures.size())
	for f in failures:
		print("FAILED: ", f)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


## After a ride to stop i: he stands at its spot, on a floor, free, and walks 1.5 m along the face.
func _arrived(L: Node, i: int, what: String) -> void:
	await process_frame
	var y: float = float(L.stops[i]["y"])
	var stand: Vector3 = L.to_global(L.stops[i]["stand"])
	var p := walker.global_position
	var off := Vector2(p.x - stand.x, p.z - stand.z).length()
	check(absf(p.y - y) < 0.2 and off < 0.3, "he stands on the %s at the door (dy %.3f, off %.2f m)" % [what, p.y - y, off])
	check(walker.is_on_floor() and walker._active and not vehicle.has_meta("lift_ride"), "on the %s: on the floor, free, ride meta gone" % what)
	check(int(L.cab_stop) == i, "the cab stays at the %s" % what)
	var b0 := walker.global_position
	for k in 70:
		await physics_frame
		walker.velocity = Vector3(0, walker.velocity.y, -1.3)    # north along the east face
		walker.move_and_slide()
		vehicle.advance(DT, Vector3.ZERO, false)
	await tick(30)
	var moved := b0.z - walker.global_position.z
	check(moved > 0.8 and absf(walker.global_position.y - y) < 0.2 and walker.is_on_floor(), "he walks %.2f m north on the %s (y %.2f)" % [moved, what, walker.global_position.y])


## Put the walker on stop i's standing spot and let him settle.
func _put(L: Node, i: int) -> void:
	var at: Vector3 = L.to_global(L.stops[i]["stand"])
	walker.global_position = at + Vector3.UP * 0.05
	walker.velocity = Vector3.ZERO
	walker._active = true
	vehicle._last_floor = at
	await tick(40)
	for k in 3:
		await process_frame


## Run the current ride to its end; what the camera did mid-way.
func _ride(L: Node) -> Dictionary:
	var out := {"travel": 0.0, "outside": false, "cam_dist": 0.0, "cam_up": 0.0, "guard": 0}
	if L.ride.is_empty():
		return out
	out["travel"] = float(L.ride["t2"]) - float(L.ride["t1"])
	var mid := (float(L.ride["t1"]) + float(L.ride["t2"])) * 0.5
	var sampled := false
	var last := walker.global_position
	for i in 30000:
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
	print("ride: travel %.1f s" % float(out["travel"]))
	return out


func _ride_for(L: Node, seconds: float) -> void:
	for i in 20000:
		await tick(1)
		if L.ride.is_empty() or float(L.ride["tau"]) >= seconds:
			break
