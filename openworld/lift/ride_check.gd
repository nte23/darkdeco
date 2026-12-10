extends SceneTree
## Ride test of a lift (openworld/lift/lift.gd) in the open world; default the plaza's (actor
## plaza/actors/lift.gd). Another lift: --lift-building=<the hand-built lot's node name> and
## --lift-id=<the spec's id>; the test rides between the spec's first and second stop.
## Windows: python tools/hidden_run.py --timeout 500 -- GODOT --path . --script res://openworld/lift/ride_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
## Walker at the L2 door, key, ride up; he stands on the L4 floor and walks; ride down, the camera is
## back on its boom; a call from the other stop; the ride dropped by an R reset; a live rebuild of
## the plaza mid-ride (no stale HUD prompt after it); a call made while the empty cab runs to the
## other stop; he faces the stop's look after arriving; the ride camera's path is clear of
## colliders (the camera rig's own sphere sweep, at 11 heights and every 0.5 m over the last 6 m at
## each stop); every stop's mouth is closed to walking; the walk in and out keeps the walking pace.
## Prints PASS / FAIL lines and a total.

const Sim = preload("res://scripts/sim.gd")
const DT := 1.0 / 60.0
const WALK_DISTANCE := 5.5
var main: Node
var vehicle: CharacterBody3D
var walker: CharacterBody3D
var plaza: Node3D               ## the building that carries the lift
var building_name := "plaza"
var lift_id := "plaza"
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
	if not is_instance_valid(plaza) or not is_instance_valid(plaza.content):
		return null
	return _find_lift(plaza.content)


func _find_lift(n: Node) -> Node:
	if "lift_id" in n and String(n.get("lift_id")) == lift_id and n.has_method("camera_pose"):
		return n
	for c in n.get_children():
		var f := _find_lift(c)
		if f != null:
			return f
	return null


func _find_rig(n: Node) -> Node:
	if n.has_method("_clear_camera"):
		return n
	for c in n.get_children():
		var f := _find_rig(c)
		if f != null:
			return f
	return null


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lift-building="):
			building_name = a.split("=", true, 1)[1]
		elif a.begins_with("--lift-id="):
			lift_id = a.split("=", true, 1)[1]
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
	plaza = city._handbuilt.get_node_or_null(building_name) if city != null else null
	if vehicle == null or plaza == null or lift() == null:
		push_error("speeder, building '%s' or its lift '%s' missing" % [building_name, lift_id])
		quit(1)
		return
	vehicle.set_physics_process(false)
	camera = root.get_viewport().get_camera_3d()
	walker = vehicle.pilot.walker
	await physics_frame
	await physics_frame
	walker._active = true
	var L: Node = lift()
	# the stops' floors (global y): the first stop and the second (the plaza: L2 and L4)
	var y2: float = L.to_global(Vector3(0, float(L.stops[0]["y"]), 0)).y
	var y4: float = L.to_global(Vector3(0, float(L.stops[1]["y"]), 0)).y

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

	# ---- 7. the ride camera's path, through the camera rig's own sweep (a 0.30 m sphere): 11 heights
	# over the shaft and every 0.5 m over the last 6 m at each stop (a low parapet by a door), and
	# every ride swept with the camera's lag as camera_pose does it
	var rig: Node = _find_rig(main)
	check(rig != null, "the camera rig is found (its _clear_camera)")
	if rig != null:
		var lo_l: float = float(L.stops[0]["y"])
		var hi_l: float = float(L.stops[0]["y"])
		for st in L.stops:
			lo_l = minf(lo_l, float(st["y"]))
			hi_l = maxf(hi_l, float(st["y"]))
		var heights: Array = []
		for k in 11:
			heights.append(lerpf(lo_l, hi_l, k / 10.0))
		for st in L.stops:
			var sy := float(st["y"])
			for k in 13:
				var dy := 0.5 * k
				if sy - dy >= lo_l - 0.01:
					heights.append(sy - dy)
				if k > 0 and sy + dy <= hi_l + 0.01:
					heights.append(sy + dy)
		# each sample: [camera floor, aim floor]; the camera trails the cab by the spec's lag, so beside
		# the still heights every ride between two stops is swept in both directions at 0.1 s steps
		# with the camera floor where the cab was "lag" s earlier (a floor only the lag crosses)
		var samples: Array = []
		for yl in heights:
			samples.append([yl, yl])
		var lag := float(L.cam_cfg.get("lag", 0.8))
		for a in L.stops.size():
			for bi in L.stops.size():
				if a == bi:
					continue
				var tt: float = L.travel_time(absf(float(L.stops[bi]["y"]) - float(L.stops[a]["y"])))
				var t := 0.0
				while t <= tt + lag + 0.001:
					samples.append([L._trip_y(a, bi, t - lag), L._trip_y(a, bi, t)])
					t += 0.1
		var blocked := 0
		var worst := INF
		for smp in samples:
			var yl: float = smp[1]
			var pts: Array = L.shot_points(float(smp[0]), yl)
			var want: float = (pts[2] as Vector3).distance_to(pts[0])
			var got: Vector3 = rig._clear_camera(pts[2], pts[0])
			var gd: float = (pts[2] as Vector3).distance_to(got)
			worst = minf(worst, gd - want)
			if gd < want - 0.5:
				blocked += 1
				print("  camera pulled in at y %.2f (local): %.2f of %.2f m from the sweep's start" % [yl, gd, want])
		# the control: the old sweep start (1.2 m out) at the top stop (it collapsed on the plaza's parapet)
		var top_pts: Array = L.shot_points(hi_l, hi_l)
		var old_start: Vector3 = L.to_global(L.mouth + L.nrm * 1.2 + Vector3.UP * (hi_l + 1.45))
		print("  control: a sweep from 1.2 m out at the top stop keeps %.2f of %.2f m" % [old_start.distance_to(rig._clear_camera(old_start, top_pts[0])), old_start.distance_to(top_pts[0])])
		check(blocked == 0, "the ride camera keeps its distance at %d samples, %d of them lagged along the rides (%d pulled in, worst %.2f m)" % [samples.size(), samples.size() - heights.size(), blocked, worst])

	# ---- 8. every stop's mouth is closed to walking (the lift's own blocker), the walk keeps its pace
	var space := walker.get_world_3d().direct_space_state
	var open_mouths := 0
	for i in L.stops.size():
		var sy := float(L.stops[i]["y"])
		var a: Vector3 = L.to_global(Vector3(float(L.mouth.x), sy, float(L.mouth.z)) + L.nrm * 1.0 + Vector3.UP * 1.0)
		var bq: Vector3 = L.to_global(L.cab_spot(sy) + Vector3.UP * 1.0)
		var q := PhysicsRayQueryParameters3D.create(a, bq, 1)
		q.exclude = [walker.get_rid()]
		if space.intersect_ray(q).is_empty():
			open_mouths += 1
	check(open_mouths == 0, "every stop's mouth is closed on the walk layer (%d open)" % open_mouths)
	var here: int = maxi(int(L.cab_stop), 0)
	await _put(L, here)
	check(L.use() and not L.ride.is_empty(), "a ride starts from stop %d for the pace check" % here)
	var r: Dictionary = L.ride.duplicate()
	var pace_in: float = float(r["len_in"]) / float(r["t_in"])
	var pace_out: float = float(r["len_out"]) / (float(r["t_out"]) - float(r["t3"]))
	check(pace_in <= 1.26 and pace_out <= 1.26, "the walk in and out keep the walking pace (%.2f / %.2f m/s over %.2f / %.2f m)" % [pace_in, pace_out, float(r["len_in"]), float(r["len_out"])])
	if not L.ride.is_empty():
		await _ride(L)

	# ---- 9. a ride dropped while he stands in the travelling cab (he is moved 0.6 m inside it): the
	# drop guard sets him on the nearest stop's standing spot, on its floor, clear of every blocker
	here = maxi(int(L.cab_stop), 0)
	await _put(L, here)
	L.use()
	var mid_t: float = (float(L.ride["t1"]) + float(L.ride["t2"])) * 0.5 if not L.ride.is_empty() else 0.0
	await _ride_for(L, mid_t)
	var in_cab: bool = not L.ride.is_empty() and L.in_slot_or_mouth(L.to_local(walker.global_position))
	walker.global_position += L.global_basis * (-L.nrm) * 0.6
	await tick(3)
	await process_frame
	check(in_cab and L.ride.is_empty() and not vehicle.has_meta("lift_ride"), "a ride is dropped while he is in the travelling cab (tau %.1f s)" % mid_t)
	await tick(40)
	p = walker.global_position
	var lp: Vector3 = L.to_local(p)
	var on_stop := -1
	for i in L.stops.size():
		var sp: Vector3 = L.stops[i]["stand"]
		if absf(lp.y - float(L.stops[i]["y"])) < 0.2 and Vector2(lp.x - sp.x, lp.z - sp.z).length() < 0.3:
			on_stop = i
	check(on_stop >= 0 and walker.is_on_floor() and walker._active, "the dropped ride sets him on a stop's standing spot, on its floor, free (stop %d, local %s)" % [on_stop, str(lp)])
	check(not L.in_slot_or_mouth(lp) and _blockers_touching(L) == 0, "he stands outside the slot, its mouth and every blocker (%d touching)" % _blockers_touching(L))
	var before9 := walker.global_position
	var away: Vector3 = L.global_basis * L.nrm
	for i in 60:
		await physics_frame
		walker.velocity = Vector3(away.x * 1.3, walker.velocity.y, away.z * 1.3)
		walker.move_and_slide()
		vehicle.advance(DT, Vector3.ZERO, false)
	await tick(20)
	var moved9 := Vector2(walker.global_position.x - before9.x, walker.global_position.z - before9.z).length()
	check(moved9 > 0.5 and walker.is_on_floor(), "he walks away from the door after the drop (%.2f m)" % moved9)

	print("LIFT CHECKS ", checks, " / FAILURES ", failures.size())
	for f in failures:
		print("FAILED: ", f)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


## How many of the lift's mouth blockers the walker's own collision shape overlaps.
func _blockers_touching(L: Node) -> int:
	var shape_node: CollisionShape3D = null
	for c in walker.get_children():
		if c is CollisionShape3D:
			shape_node = c
			break
	if shape_node == null:
		return -1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape
	q.transform = shape_node.global_transform
	q.collision_mask = 1
	q.exclude = [walker.get_rid()]
	var n := 0
	for hit in walker.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var col: Object = hit.get("collider")
		if col is Node and String((col as Node).name) == "mouth_block" and L.is_ancestor_of(col):
			n += 1
	return n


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
