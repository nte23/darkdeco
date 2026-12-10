extends Node3D
## openworld/actors/world_train.gd: THE WORLD TRAIN (rail build step 4). One actor shows every
## train of the timetable (openworld/rail/timetable.gd) wherever track is built
## (openworld/rail/built.gd), as double-ended sets of the game's streamliner
## (openworld/rail/train_sets.gd, openworld/rail/consist.gd).
##
## - The only input is Timetable.trains(Clock.now()), called once per frame (not at all while the
##   clock stands still). No smoothing: with --time T a frame shows exactly the state at T.
## - Each car is placed by its two bogie points on the track (consist.gd place / car_xf), so a set
##   bends through curves and turnouts; the leading end is the timetable's nose.
## - A car is shown only while both its bogie points lie inside one built window; cars appear and
##   vanish one by one at a window's end. At run time each window is confirmed against the building
##   that carries it (its node's transform, the station's stub ends converted to world); a window
##   whose building is missing or stands elsewhere is switched off (one line is printed).
## - The walking camera stops at a train's side: each car carries a flight-layer (layer 8) box,
##   on only while the car is shown. The walker does not collide with trains.
## - The sets are built once at the start (every set id of the night's timetable on built lines);
##   nothing is built per frame.
##
## Game args:
##   --rail=0        no world trains (nothing is built); --no-train too (no trains at all)
##   --rail-debug    print the shown sets once a second
## THE HAND-OVER with the station's own adapter trains (station/actors/train.gd, train2.gd): one
## rule, written in openworld/rail/built.gd (world_on, adapters_show, pinned_off). While this actor
## exists the adapters hide; when a station train is pinned (--train-x / --train2-x) the adapters
## show and this actor switches off the windows of the station's building.
##
## Node: name "WorldTrain", group "rail_world_train". Calls for later steps (boarding is step 6):
##   shown() -> Array of {id, kind, label, line, track, c (nose chainage), dir, speed, state,
##              station, doors, dest, node (the set's Node3D), cars_shown (int)}  (this frame)
##   window_occupied(window_id: String) -> bool   any shown car inside that built window
##   set_node(id) -> Node3D                       the set's node (or null)
##   windows_on() -> Dictionary                   {window index: bool} after the runtime check

const Sim = preload("res://scripts/sim.gd")
const Plan = preload("res://openworld/rail/plan.gd")
const Clock = preload("res://openworld/rail/clock.gd")
const Timetable = preload("res://openworld/rail/timetable.gd")
const Consist = preload("res://openworld/rail/consist.gd")
const Built = preload("res://openworld/rail/built.gd")
const Sets = preload("res://openworld/rail/train_sets.gd")

const GROUP := Built.GROUP
const CHECK_EVERY := 1.0           ## s between the runtime checks of the windows' buildings
const END_TOL := 0.05              ## m: a window's world ends must match its building this well

var sets := {}                     ## id -> {node, kind, cars: [Node3D], boxes: [AnimatableBody3D], slots: [], shown: bool, tr}
var on := PackedByteArray()        ## per window: 1 = confirmed (or unconfirmed yet: assumed on), 0 = off
var _shown: Array = []
var _last_t := NAN
var _check_left := 0.0
var _checked_xf := {}              ## building name -> its last checked global transform
var _debug := false
var _debug_left := 0.0
var _world
var _pinned_off := PackedByteArray()   ## per window: 1 = off for good (the station's trains are pinned)


func setup(world, opts: Dictionary) -> void:
	if not Built.world_on(opts):
		return
	name = "WorldTrain"
	add_to_group(GROUP)
	_world = world
	_debug = opts.has("rail-debug")
	var t0 := Time.get_ticks_msec()
	var ws := Built.windows()
	on.resize(ws.size())
	on.fill(1)
	_pinned_off.resize(ws.size())
	_pinned_off.fill(0)
	for i in ws.size():
		if Built.pinned_off(ws[i], opts):
			_pinned_off[i] = 1
			on[i] = 0
			print("[world train] window %s %s off: the station's trains are pinned (--train-x / --train2-x), its adapters show them" % [ws[i]["id"], ws[i]["track"]])
	var ids := {}
	for l in Timetable.night_legs():
		if not Consist.is_set(String(l["set"]), String(l["line"])):
			continue                # the high line is not built yet; special cars are a later step
		ids[String(l["set"])] = true
	var builder = Sets.new(world.mats)
	var ncars := 0
	for id in ids:
		_build_set(builder, id, Consist.kind_of({"id": id, "line": "U"}))
		ncars += (sets[id]["cars"] as Array).size()
	builder.free()
	print("[world train] %d sets (%s), %d cars, built in %d ms; %d built windows: %s" % [sets.size(),
		", ".join(PackedStringArray(sets.keys())), ncars, Time.get_ticks_msec() - t0, ws.size(), _windows_text()])
	_update(true)


func _windows_text() -> String:
	var parts: Array = []
	for w in Built.windows():
		parts.append("%s %s c %.2f..%.2f (x %.1f..%.1f)" % [w["id"], w["track"], w["c0"], w["c1"], w["x0"], w["x1"]])
	return "; ".join(PackedStringArray(parts))


func _build_set(builder, id: String, k: String) -> void:
	var kd := Consist.kind(k)
	var root := Node3D.new()
	root.name = id
	add_child(root)
	var cars: Array = []
	var boxes: Array = []
	var list: Array = kd["cars"]
	for i in list.size():
		var c: Dictionary = list[i]
		var car: Node3D = builder.build_car(String(c["type"]), float(c["len"]), k, i == 0, i == list.size() - 1, i == 0)
		car.name = "car%d_%s" % [i, c["type"]]
		car.visible = false
		root.add_child(car)
		cars.append(car)
		boxes.append(car.get_node("camera_box"))
	sets[id] = {"node": root, "kind": k, "cars": cars, "boxes": boxes, "slots": [], "shown": false, "tr": {}, "n": 0,
		"key": Vector3.INF, "key_track": "", "info": {"id": id, "kind": k, "node": root}}


func _process(delta: float) -> void:
	if sets.is_empty():
		return
	_check_left -= delta
	var force := false
	if _check_left <= 0.0:
		_check_left = CHECK_EVERY
		force = _check_buildings()
	_update(force)
	if _debug:
		_debug_left -= delta
		if _debug_left <= 0.0:
			_debug_left = 1.0
			for s in _shown:
				print("[world train] t %.2f %s %s %s c %.2f v %.1f %s %s cars %d" % [Clock.now(), s["id"], s["state"], s["track"], s["c"],
					s["speed"], s["station"], s["doors"], s["cars_shown"]])


## Place every set for the clock's value. Skipped while the clock stands still (nothing moves).
func _update(force: bool = false) -> void:
	var t := Clock.now()
	if not force and t == _last_t:
		return
	_last_t = t
	_shown.clear()
	for id in sets:
		sets[id]["seen"] = false
	for tr in Timetable.trains(t):
		var id := String(tr["id"])
		if not sets.has(id):
			continue                # H sets (not built yet) and anything unknown
		var s: Dictionary = sets[id]
		s["seen"] = true
		_place_set(s, tr, force)
	for id in sets:
		var s: Dictionary = sets[id]
		if not s["seen"] and s["shown"]:
			_hide_set(s)
			s["key"] = Vector3.INF


func _place_set(s: Dictionary, tr: Dictionary, force: bool) -> void:
	# a set that has not moved (standing, stabled) since the last frame keeps its cars as they are
	var key := Vector3(float(tr["c"]), float(tr["d"]), float(tr["dir"]))
	if force or key != s["key"] or String(tr["track"]) != String(s["key_track"]):
		s["key"] = key
		s["key_track"] = String(tr["track"])
		var slots: Array = s["slots"]
		Consist.place(tr, slots, on)
		var cars: Array = s["cars"]
		var boxes: Array = s["boxes"]
		var n := 0
		for i in cars.size():
			var o: Dictionary = slots[i]
			var car: Node3D = cars[i]
			var vis: bool = o["vis"]
			if vis:
				car.transform = Consist.car_xf(o["f"], o["r"])
				n += 1
			if car.visible != vis:
				car.visible = vis
				(boxes[i] as AnimatableBody3D).collision_layer = Sets.CAM_LAYER if vis else 0
		s["n"] = n
	var nn: int = s["n"]
	s["shown"] = nn > 0
	s["tr"] = tr
	if nn > 0:
		var info: Dictionary = s["info"]
		for k in ["label", "line", "track", "c", "dir", "speed", "state", "station", "doors", "dest"]:
			info[k] = tr[k]
		info["cars_shown"] = nn
		_shown.append(info)


func _hide_set(s: Dictionary) -> void:
	var cars: Array = s["cars"]
	for i in cars.size():
		(cars[i] as Node3D).visible = false
		(s["boxes"][i] as AnimatableBody3D).collision_layer = 0
	s["shown"] = false


## Confirm each window against the building that carries it: its local stub ends, converted
## through the building node's transform, must meet the window's world ends. Returns true when a
## window changed state.
func _check_buildings() -> bool:
	var changed := false
	var ws := Built.windows()
	var city: Node = get_tree().get_first_node_in_group("openworld_city") if is_inside_tree() else null
	if city == null or not ("_handbuilt" in city) or city._handbuilt == null:
		return false                # no open-world city (yet): the windows stay as they are
	var hb: Node = city._handbuilt
	for i in ws.size():
		var w: Dictionary = ws[i]
		var bn := String(w["building"])
		if _pinned_off[i] != 0 or bn == "" or (w["local_ends"] as Array).is_empty():
			continue
		var key := "%s/%d" % [bn, i]
		var node: Node3D = hb.get_node_or_null(bn)
		var ok := false
		var err := INF
		if node != null and node.is_inside_tree():
			var xf := node.global_transform
			if _checked_xf.has(key) and _checked_xf[key] is Transform3D and (_checked_xf[key] as Transform3D).is_equal_approx(xf):
				continue
			_checked_xf[key] = xf
			var tr := String(w["track"])
			var a := Consist.p3(tr, float(w["c0"]))
			var b := Consist.p3(tr, float(w["c1"]))
			for pair in w["local_ends"]:
				var e0: Vector3 = xf * (pair[0] as Vector3)
				var e1: Vector3 = xf * (pair[1] as Vector3)
				var er := minf(maxf(e0.distance_to(a), e1.distance_to(b)), maxf(e0.distance_to(b), e1.distance_to(a)))
				err = minf(err, er)
			ok = err <= END_TOL
		else:
			if _checked_xf.has(key) and not (_checked_xf[key] is Transform3D):
				continue
			_checked_xf[key] = "missing"
		var v := 1 if ok else 0
		print("[world train] window %s %s: building '%s' %s (stub ends %.4f m from the window's world ends)" % [w["id"], w["track"], bn,
			"confirmed" if ok else "NOT where the window is: window off", err])
		if on[i] != v:
			on[i] = v
			changed = true
	return changed


# ---------------------------------------------------------------------------------------------
# Calls for later steps

func shown() -> Array:
	return _shown


func set_node(id: String) -> Node3D:
	return sets[id]["node"] if sets.has(id) else null


func windows_on() -> Dictionary:
	var d := {}
	for i in on.size():
		d[i] = on[i] != 0
	return d


## Does any shown car stand inside built window `window_id` (Built.windows() "id", e.g. "WEST")?
func window_occupied(window_id: String) -> bool:
	var ws := Built.windows()
	for id in sets:
		var s: Dictionary = sets[id]
		if not s["shown"]:
			continue
		for o in s["slots"]:
			if o["vis"] and int(o["win"]) >= 0 and String(ws[int(o["win"])]["id"]) == window_id:
				return true
	return false
