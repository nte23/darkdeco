extends SceneTree
## THE GENERIC RIDE CHECK of a lift (openworld/lift/lift.gd) in the open world; default the plaza's
## (actor plaza/actors/lift.gd). Another lift: --lift-building=<the hand-built lot's node name> and
## --lift-id=<the spec's id>. Limits: --boom-min=<m> (default 3.0: the walking boom's least length
## after an arrival; a stop with a wall close behind its arrival spot gives less), --hide-max=<s>
## (default 0.5: the longest the ride camera may lose the cab under a floor).
## Windows: python tools/hidden_run.py --timeout 600 -- GODOT --path . --script res://openworld/lift/ride_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0 [--lift-building=store --lift-id=meridian]
## Everything starts from where the spec puts the cab (its "home" stop), also after the rebuild:
##   1. the key's cycle (next_stop) from the home stop over every stop and back: at each door the
##      prompt and the key; the ride's travel time is the module's travel_time() for that distance; the
##      camera outside mid-ride; he arrives on the stop's arrival spot (arrive_spot), on its floor,
##      facing its look, the camera back on its boom looking along the look; he walks off along it
##   2. a call from another stop (the cab comes, the ride starts by itself)
##   3. an R reset mid-ride drops the ride; the cab finishes its trip empty
##   4. a live rebuild mid-ride sets him down at the destination; the new lift's cab is at home
##   5. a call made while the empty cab runs away is served when it gets there
##   6. the ride camera's path through the camera rig's own sweep (still heights over the shaft and
##      round every stop, and every ride between two stops swept at 0.1 s steps with the camera's
##      lag); along those rides the longest stretch the cab is hidden from the camera behind the
##      world's colliders (the cab's open front, 15 points; its own gates are not colliders and are
##      not counted), the longest stretch it hides UNDER A FLOOR (the centre ray stopped by a face
##      looking up or down: checked against --hide-max; behind a lintel or a frame is reported only)
##      and the camera's closest distance to the cab
##   7. every stop's mouth is closed to walking; the flight layer at the mouth (closed when the spec
##      asks for a camera stop; reported otherwise); the walk in and out keeps the walking pace
##   8. a ride dropped while he stands in the travelling cab: the drop guard
## Prints PASS / FAIL lines and a total.

const Sim = preload("res://scripts/sim.gd")
const DT := 1.0 / 60.0
const FLIGHT := 1 << 3
var main: Node
var vehicle: CharacterBody3D
var walker: CharacterBody3D
var plaza: Node3D               ## the building that carries the lift
var building_name := "plaza"
var lift_id := "plaza"
var boom_min := 3.0
var boom_max := 7.5
var hide_max := 0.5
var camera: Camera3D
var failures: PackedStringArray = []
var checks := 0
var ys: Array = []              ## the stops' floors (global y)
var names: Array = []           ## the stops' names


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


## A stop's name (cached at the start: the lift node is replaced by the rebuild case).
func nm(_L, i: int) -> String:
	return String(names[i]) if i >= 0 and i < names.size() else "stop %d" % i


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"--lift-building": building_name = kv[1]
			"--lift-id": lift_id = kv[1]
			"--boom-min": boom_min = float(kv[1])
			"--hide-max": hide_max = float(kv[1])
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
	var n: int = L.stops.size()
	var home := clampi(int(L.spec.get("home", 0)), 0, n - 1)
	for i in n:
		ys.append(L.to_global(Vector3(0, float(L.stops[i]["y"]), 0)).y)
		names.append(String(L.stops[i]["name"]))
	print("  lift %s in %s: %d stops %s, home %s, boom-min %.1f m, hide-max %.1f s" % [lift_id, building_name, n,
		str(L.stops.map(func(s): return String(s["name"]))), nm(L, home), boom_min, hide_max])
	check(int(L.cab_stop) == home and L.trip.is_empty(), "the cab waits at its home stop %s (at %d)" % [nm(L, home), int(L.cab_stop)])

	# ---- 1. the key's cycle from the home stop over every stop and back
	var at := home
	var visited := {home: true}
	for leg in n:
		var to: int = L.next_stop(at)
		await _put(L, at)
		check(walker.is_on_floor() and absf(walker.global_position.y - float(ys[at])) < 0.2, "the walker stands at the %s door (y %.2f)" % [nm(L, at), walker.global_position.y])
		await process_frame
		check(L.zone_of_walker() == at, "he is in the %s door's zone" % nm(L, at))
		check(String(vehicle.get_meta("lift_prompt", "")).contains("Aufzug"), "the HUD prompt offers the lift: '%s'" % String(vehicle.get_meta("lift_prompt", "")))
		check(L.use() and not L.ride.is_empty(), "the key at %s starts the ride to %s (cab waiting there)" % [nm(L, at), nm(L, to)])
		check(vehicle.has_meta("lift_ride"), "the camera is told about the ride")
		var dist := absf(float(L.stops[to]["y"]) - float(L.stops[at]["y"]))
		var want: float = L.travel_time(dist)
		var stats: Dictionary = await _ride(L)
		var travel: float = float(stats["travel"])
		check(absf(travel - want) < 0.05 and dist / maxf(travel, 0.01) <= float(L.vmax) + 0.01, "%s -> %s: the %.1f m take %.1f s (travel_time %.1f s, speed %.1f m/s)" % [nm(L, at), nm(L, to), dist, travel, want, float(L.vmax)])
		var near := 0.6 * minf(float(L.cam_cfg.get("out", 24.0)), float(L.cam_cfg.get("out_top", L.cam_cfg.get("out", 24.0))))
		check(bool(stats["level"]) and float(stats["cam_dist"]) > maxf(near, 8.0), "mid-ride the camera is outside: %.1f m from him (> %.1f), level (basis up %.3f)" % [float(stats["cam_dist"]), maxf(near, 8.0), float(stats["cam_up"])])
		check(int(stats["guard"]) == 0, "the fall guard never fired (%d)" % int(stats["guard"]))
		await tick(30)
		var p := walker.global_position
		var spot: Vector3 = L.to_global(L.arrive_spot(to))
		var off := Vector2(p.x - spot.x, p.z - spot.z).length()
		check(absf(p.y - float(ys[to])) < 0.2 and off < 0.2, "he arrives on the %s floor at the arrival spot (dy %.3f, off %.3f m)" % [nm(L, to), p.y - float(ys[to]), off])
		check(walker.is_on_floor() and walker._active and not vehicle.has_meta("lift_ride"), "on the floor, free to walk, the ride meta gone")
		check(int(L.cab_stop) == to, "the cab stays at %s" % nm(L, to))
		check(_facing(L, to) > 0.95, "at %s he faces the stop's look (dot %.2f)" % [nm(L, to), _facing(L, to)])
		await tick(30)
		await process_frame
		await process_frame
		var focus: Vector3 = walker.global_position + Vector3.UP * 1.05
		var cd := camera.global_position.distance_to(focus)
		check(cd > boom_min and cd < boom_max, "the camera is back on the walking boom (%.2f m from his focus, %.1f-%.1f)" % [cd, boom_min, boom_max])
		check(absf(camera.global_basis.y.dot(Vector3.UP) - 1.0) < 0.001, "the camera stays level (verticals vertical)")
		var cam_fwd := -camera.global_basis.z
		var lk: Vector3 = L.global_basis * L._look(to)
		var along := Vector2(cam_fwd.x, cam_fwd.z).normalized().dot(Vector2(lk.x, lk.z).normalized())
		check(along > 0.9, "at %s the camera looks along the stop's look (dot %.2f)" % [nm(L, to), along])
		var moved := await _walk(lk, 60)
		check(moved > 0.5 and absf(walker.global_position.y - float(ys[to])) < 0.2, "he walks off along the look on the %s floor (%.2f m)" % [nm(L, to), moved])
		at = to
		visited[to] = true
		if at == home:
			break
	check(at == home and visited.size() == n, "the key's cycle visits every stop (%d of %d) and comes back to %s" % [visited.size(), n, nm(L, home)])

	# ---- 2. a call: the walker at another stop than the cab
	var c := int(L.cab_stop)
	var j: int = L.next_stop(c)
	var dest: int = L.next_stop(j)
	await _put(L, j)
	check(L.use() and int(L.called) == j, "at %s with the cab at %s the key calls it" % [nm(L, j), nm(L, c)])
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
		check(absf(walker.global_position.y - float(ys[dest])) < 0.2, "the called ride ends on %s" % nm(L, dest))

	# ---- 3. R reset mid-ride: dropped, nobody left frozen, the cab ends its trip empty
	c = int(L.cab_stop)
	await _put(L, c)
	L.use()
	var to3 := int(L.ride.get("to", -1))
	await _ride_for(L, _mid(L, 0.4))
	vehicle.reset_at_dock()
	await tick(6)
	await process_frame
	check(to3 >= 0 and L.ride.is_empty() and not vehicle.has_meta("lift_ride"), "an R reset mid-ride drops the ride")
	check(walker._active and vehicle.is_walking(), "the walker is free at the speeder after the reset")
	for i in 8000:
		await tick(1)
		if int(L.cab_stop) >= 0:
			break
	check(int(L.cab_stop) == to3, "the cab finishes its trip empty (at stop %d, its ride went to %d)" % [int(L.cab_stop), to3])

	# ---- 4. live rebuild mid-ride: set down at the destination, released; the new cab at home
	c = int(L.cab_stop)
	await _put(L, c)
	L.use()
	var to4 := int(L.ride.get("to", -1))
	await _ride_for(L, _mid(L, 0.4))
	plaza._rebuild("ride check")
	await tick(4)
	await process_frame
	var L2: Node = lift()
	var p4 := walker.global_position
	check(L2 != null and L2 != L, "the rebuild made a new lift")
	check(to4 >= 0 and absf(p4.y - float(ys[to4])) < 0.25 and walker._active and not vehicle.has_meta("lift_ride"), "a rebuild mid-ride sets him down on %s and frees him (y %.2f)" % [nm(L, maxi(to4, 0)), p4.y])
	await tick(30)
	check(walker.is_on_floor(), "he stands after the rebuild")
	await process_frame
	var owner_ok: bool = L2 != null and (not vehicle.has_meta("lift_prompt") or int(vehicle.get_meta("lift_prompt_owner", 0)) == L2.get_instance_id())
	check(owner_ok, "no stale lift prompt from the old lift after the rebuild ('%s')" % String(vehicle.get_meta("lift_prompt", "")))
	if L2 == null:
		_finish()
		return
	L = L2
	check(int(L.cab_stop) == home, "the new lift's cab waits at its home stop %s (at %d)" % [nm(L, home), int(L.cab_stop)])

	# ---- 5. a call made while the empty cab runs away is served when it gets there
	c = int(L.cab_stop)
	await _put(L, c)
	L.use()
	var to5 := int(L.ride.get("to", -1))
	await _ride_for(L, _mid(L, 0.3))
	vehicle.reset_at_dock()
	await tick(6)
	await process_frame
	await _put(L, c)
	check(not L.trip.is_empty() and int(L.trip["to"]) == to5, "the dropped ride's cab is still running empty to %s" % nm(L, maxi(to5, 0)))
	check(L.use() and int(L.called) == c, "the key at %s calls the cab while it runs away" % nm(L, c))
	started = false
	for i in 12000:
		await tick(1)
		if not L.ride.is_empty():
			started = true
			break
	check(started, "the cab goes on to the call at %s and the ride starts" % nm(L, c))
	if started:
		var to5b := int(L.ride["to"])
		await _ride(L)
		await tick(10)
		check(absf(walker.global_position.y - float(ys[to5b])) < 0.2, "that ride ends on %s" % nm(L, to5b))

	# ---- 6. the ride camera's path, through the camera rig's own sweep (a 0.30 m sphere): 11 heights
	# over the shaft and every 0.5 m over the last 6 m at each stop, and every ride swept with the
	# camera's lag as camera_pose does it; along the rides: is the cab in sight, how close the camera
	var rig: Node = _find_rig(main)
	check(rig != null, "the camera rig is found (its _clear_camera)")
	if rig != null:
		_camera_path(L, rig, true)
		# the comparison: the same rides with the stops' "deck" keys taken out (report only)
		var decks := {}
		for i in n:
			if L.stops[i].has("deck"):
				decks[i] = L.stops[i]["deck"]
				L.stops[i].erase("deck")
		if not decks.is_empty():
			print("  WITHOUT the stops' decks (comparison, not checked):")
			_camera_path(L, rig, false)
			for i in decks:
				L.stops[i]["deck"] = decks[i]

	# ---- 7. every stop's mouth is closed to walking (the lift's own blocker); the flight layer at the
	# mouth (the camera stop); the walk keeps its pace
	var space := walker.get_world_3d().direct_space_state
	var open_mouths := 0
	var open_flight := 0
	var flight_rows := ""
	for i in n:
		var sy := float(L.stops[i]["y"])
		var a: Vector3 = L.to_global(Vector3(float(L.mouth.x), sy, float(L.mouth.z)) + L.nrm * 1.0 + Vector3.UP * 1.0)
		var bq: Vector3 = L.to_global(L.cab_spot(sy) + Vector3.UP * 1.0)
		var q := PhysicsRayQueryParameters3D.create(a, bq, 1)
		q.exclude = [walker.get_rid()]
		if space.intersect_ray(q).is_empty():
			open_mouths += 1
		# the flight layer (the walking camera's boom, the speeder), the stop and half-way to the next
		for yy in [sy + 1.5, (sy + float(L.stops[L.next_stop(i)]["y"])) * 0.5]:
			var fa: Vector3 = L.to_global(Vector3(float(L.mouth.x), yy, float(L.mouth.z)) + L.nrm * 1.5)
			var fb: Vector3 = L.to_global(L.cab_spot(yy - 1.0) - L.nrm * 0.4 + Vector3.UP * 1.0)
			var fq := PhysicsRayQueryParameters3D.create(fa, fb, FLIGHT)
			var hit := space.intersect_ray(fq)
			if hit.is_empty():
				open_flight += 1
				flight_rows += " y %.1f open;" % yy
			else:
				flight_rows += " y %.1f %s;" % [yy, String((hit["collider"] as Node).name) if hit["collider"] is Node else "?"]
	check(open_mouths == 0, "every stop's mouth is closed on the walk layer (%d open)" % open_mouths)
	print("  the slot's mouth on the flight layer (cab idle):%s" % flight_rows)
	if bool(L.spec.get("camera_stop", false)):
		check(open_flight == 0, "the camera stop closes the slot's mouth on the flight layer while the cab is idle (%d of %d open)" % [open_flight, 2 * n])
	elif open_flight > 0:
		print("  NOTE: the slot's mouth is open on the flight layer at %d of %d points (spec \"camera_stop\" closes it)" % [open_flight, 2 * n])
	var here: int = maxi(int(L.cab_stop), 0)
	await _put(L, here)
	check(L.use() and not L.ride.is_empty(), "a ride starts from stop %d for the pace check" % here)
	if bool(L.spec.get("camera_stop", false)):
		await process_frame
		check(L.camera_stop != null and int(L.camera_stop.collision_layer) == 0, "the camera stop is off during the ride")
	var r: Dictionary = L.ride.duplicate()
	var pace_in: float = float(r["len_in"]) / float(r["t_in"])
	var pace_out: float = float(r["len_out"]) / (float(r["t_out"]) - float(r["t3"]))
	check(pace_in <= 1.26 and pace_out <= 1.26, "the walk in and out keep the walking pace (%.2f / %.2f m/s over %.2f / %.2f m)" % [pace_in, pace_out, float(r["len_in"]), float(r["len_out"])])
	if not L.ride.is_empty():
		await _ride(L)

	# ---- 8. a ride dropped while he stands in the travelling cab (he is moved 0.6 m inside it): the
	# drop guard sets him on the nearest stop's standing spot, on its floor, clear of every blocker
	here = maxi(int(L.cab_stop), 0)
	await _put(L, here)
	L.use()
	var mid_t: float = _mid(L, 0.5)
	await _ride_for(L, mid_t)
	var in_cab: bool = not L.ride.is_empty() and L.in_slot_or_mouth(L.to_local(walker.global_position))
	walker.global_position += L.global_basis * (-L.nrm) * 0.6
	await tick(3)
	await process_frame
	check(in_cab and L.ride.is_empty() and not vehicle.has_meta("lift_ride"), "a ride is dropped while he is in the travelling cab (tau %.1f s)" % mid_t)
	await tick(40)
	var p9 := walker.global_position
	var lp: Vector3 = L.to_local(p9)
	var on_stop := -1
	for i in n:
		var sp: Vector3 = L.stops[i]["stand"]
		if absf(lp.y - float(L.stops[i]["y"])) < 0.2 and Vector2(lp.x - sp.x, lp.z - sp.z).length() < 0.3:
			on_stop = i
	check(on_stop >= 0 and walker.is_on_floor() and walker._active, "the dropped ride sets him on a stop's standing spot, on its floor, free (stop %d, local %s)" % [on_stop, str(lp)])
	check(not L.in_slot_or_mouth(lp) and _blockers_touching(L) == 0, "he stands outside the slot, its mouth and every blocker (%d touching)" % _blockers_touching(L))
	var moved9 := await _walk(L.global_basis * L.nrm, 60)
	check(moved9 > 0.5 and walker.is_on_floor(), "he walks away from the door after the drop (%.2f m)" % moved9)
	_finish()


func _finish() -> void:
	print("LIFT CHECKS ", checks, " / FAILURES ", failures.size())
	for f in failures:
		print("FAILED: ", f)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


## tau at a fraction f of the current ride's travel (0: departure, 1: arrival); 0 without a ride.
func _mid(L: Node, f: float) -> float:
	if L.ride.is_empty():
		return 0.0
	return lerpf(float(L.ride["t1"]), float(L.ride["t2"]), f)


## Case 6: the camera's path (see the header).
func _camera_path(L: Node, rig: Node, checked: bool) -> void:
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
	# each sample: [camera floor, aim floor, ride label or "", t]
	var samples: Array = []
	for yl in heights:
		samples.append([yl, yl, "", 0.0])
	var lag := float(L.cam_cfg.get("lag", 0.8))
	for a in L.stops.size():
		for bi in L.stops.size():
			if a == bi:
				continue
			var tt: float = L.travel_time(absf(float(L.stops[bi]["y"]) - float(L.stops[a]["y"])))
			var t := 0.0
			while t <= tt + 0.001:
				samples.append([L._trip_y(a, bi, t - lag), L._trip_y(a, bi, t), "%s->%s" % [nm(L, a), nm(L, bi)], t])
				t += 0.1
	var space: PhysicsDirectSpaceState3D = walker.get_world_3d().direct_space_state
	var mask: int = int(vehicle.collision_mask) | 4
	# the lift's own invisible bodies (mouth blockers, camera stops, an actor's own) are off during a
	# ride or not on the camera's layers: they hide nothing
	var excl: Array[RID] = [walker.get_rid()]
	for body in L.find_children("*", "CollisionObject3D", true, false):
		excl.append((body as CollisionObject3D).get_rid())
	var blocked := 0
	var worst := INF
	var closest := INF
	var closest_at := ""
	var ride_hidden := {}      # label -> [longest run s, total s, where the longest ends]
	var run_label := ""
	var run_n := 0
	var run_f := 0             # the current run hidden by a floor (a face looking up or down)
	var levelled := 0
	for smp in samples:
		var yl: float = smp[1]
		var pts: Array = L.shot_points(float(smp[0]), yl)
		var want: float = (pts[2] as Vector3).distance_to(pts[0])
		var got: Vector3 = rig._clear_camera(pts[2], pts[0])
		var gd: float = (pts[2] as Vector3).distance_to(got)
		worst = minf(worst, gd - want)
		if gd < want - 0.5:
			blocked += 1
			print("  camera pulled in at y %.2f (local, %s t %.1f): %.2f of %.2f m from the sweep's start" % [yl, String(smp[2]), float(smp[3]), gd, want])
		var label := String(smp[2])
		if label == "":
			continue
		if float(L.deck_weight(yl)) > 0.0:
			levelled += 1
		var dcam := got.distance_to(pts[1])
		if dcam < closest:
			closest = dcam
			closest_at = "%s t %.1f" % [label, float(smp[3])]
		# the cab's open front, 3 x 5 points just inside the face plane
		var seen := false
		for fx in [-0.35, 0.0, 0.35]:
			for fy in [0.3, 0.9, 1.5, 2.1, 2.8]:
				var tgt: Vector3 = L.to_global(L.mouth - L.nrm * 0.05 + L.right * (fx * float(L.cab.x)) + Vector3.UP * (yl + fy))
				var q := PhysicsRayQueryParameters3D.create(got, tgt, mask)
				q.exclude = excl
				if space.intersect_ray(q).is_empty():
					seen = true
					break
			if seen:
				break
		if not ride_hidden.has(label):
			ride_hidden[label] = [0.0, 0.0, "", 0.0, ""]
		if label != run_label:
			run_label = label
			run_n = 0
			run_f = 0
		var by_floor := false
		if not seen:
			var cq := PhysicsRayQueryParameters3D.create(got, L.to_global(L.mouth - L.nrm * 0.05 + Vector3.UP * (yl + 1.5)), mask)
			cq.exclude = excl
			var ch := space.intersect_ray(cq)
			by_floor = not ch.is_empty() and absf((ch["normal"] as Vector3).y) > 0.7
		if seen or not by_floor:
			run_f = 0
		else:
			run_f += 1
			var rf: Array = ride_hidden[label]
			if run_f * 0.1 > float(rf[3]):
				rf[3] = run_f * 0.1
				rf[4] = "t %.1f, cab floor %.2f" % [float(smp[3]), yl]
		if seen:
			run_n = 0
		else:
			run_n += 1
			var rh: Array = ride_hidden[label]
			rh[1] = float(rh[1]) + 0.1
			if run_n * 0.1 > float(rh[0]):
				rh[0] = run_n * 0.1
				# what stands in the way of the cab's middle, and where the camera is (local)
				var mid_t: Vector3 = L.to_global(L.mouth - L.nrm * 0.05 + Vector3.UP * (yl + 1.5))
				var mq := PhysicsRayQueryParameters3D.create(got, mid_t, mask)
				mq.exclude = excl
				var mh := space.intersect_ray(mq)
				var what := "?"
				if not mh.is_empty() and mh["collider"] is Node:
					what = "%s at local %s" % [String((mh["collider"] as Node).get_path()).right(60), str(L.to_local(mh["position"]).snapped(Vector3.ONE * 0.1))]
				rh[2] = "t %.1f, cab floor %.2f, camera local %s, blocked by %s" % [float(smp[3]), yl, str(L.to_local(got).snapped(Vector3.ONE * 0.1)), what]
	var top_pts: Array = L.shot_points(hi_l, hi_l)
	var old_start: Vector3 = L.to_global(L.mouth + L.nrm * 1.2 + Vector3.UP * (hi_l + 1.45))
	print("  control: a sweep from 1.2 m out at the top stop keeps %.2f of %.2f m" % [old_start.distance_to(rig._clear_camera(old_start, top_pts[0])), old_start.distance_to(top_pts[0])])
	if not checked:
		print("  %d of %d samples pulled in (worst %.2f m)" % [blocked, samples.size(), worst])
	else:
		check(blocked == 0, "the ride camera keeps its distance at %d samples, %d of them lagged along the rides (%d pulled in, worst %.2f m)" % [samples.size(), samples.size() - heights.size(), blocked, worst])
	var longest := 0.0
	var longest_f := 0.0
	var rows := ""
	for label in ride_hidden:
		var rh: Array = ride_hidden[label]
		longest = maxf(longest, float(rh[0]))
		longest_f = maxf(longest_f, float(rh[3]))
		rows += " %s longest %.1f s total %.1f s%s, under a floor longest %.1f s%s;" % [label, float(rh[0]), float(rh[1]),
			(" (ends %s)" % rh[2]) if float(rh[0]) > 0.0 else "", float(rh[3]), (" (ends %s)" % rh[4]) if float(rh[3]) > 0.0 else ""]
	print("  cab hidden from the ride camera:%s" % rows)
	print("  RIDE CAMERA closest %.2f m (%s); cab hidden longest %.1f s, under a floor longest %.1f s; %d ride samples near a deck" % [closest, closest_at, longest, longest_f, levelled])
	if not checked:
		return
	check(longest_f <= hide_max + 0.001, "along every ride the cab is never hidden under a floor for more than %.1f s (longest %.1f s)" % [hide_max, longest_f])
	if longest > hide_max + 0.001:
		print("  NOTE: the cab hides behind the building's own front (not a floor) for up to %.1f s: see the rows above" % longest)


## Walk him along dir (global, horizontal) for the given physics frames; returns the metres moved.
func _walk(dir: Vector3, frames: int) -> float:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var before := walker.global_position
	for i in frames:
		await physics_frame
		walker.velocity = Vector3(d.x * 1.3, walker.velocity.y, d.z * 1.3)
		walker.move_and_slide()
		vehicle.advance(DT, Vector3.ZERO, false)
	await tick(20)
	return Vector2(walker.global_position.x - before.x, walker.global_position.z - before.z).length()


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
	var k := 0
	for hit in walker.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var col: Object = hit.get("collider")
		if col is Node and String((col as Node).name) == "mouth_block" and L.is_ancestor_of(col):
			k += 1
	return k


## How well the walker faces stop i's look (dot of his forward with it).
func _facing(L: Node, i: int) -> float:
	var f := Vector3(sin(float(walker.yaw)), 0, cos(float(walker.yaw)))
	var l: Vector3 = L.global_basis * L._look(i)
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
	var out := {"travel": 0.0, "level": false, "cam_dist": 0.0, "cam_up": 0.0, "guard": 0}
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
			out["level"] = absf(float(out["cam_up"]) - 1.0) < 0.001
	await process_frame
	return out


func _ride_for(L: Node, seconds: float) -> void:
	for i in 20000:
		await tick(1)
		if L.ride.is_empty() or float(L.ride["tau"]) >= seconds:
			break
