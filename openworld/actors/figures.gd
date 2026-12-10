extends Node3D
## Scale figures: static standing people (the game's rig, scripts/actors/person_rig.gd, about
## 1.84 m to the hat top) as 1.8 m references.
##   - two on the spawn bridge at the spawn layer, the same two on the top-layer bridge;
##   - one per district lot and district layer, on that lot's longest walkway run at that layer
##     (gen/emit_decks.gd layout), in its outer half, clear of stairs, doorways, lifts and shops,
##     looking out over the canyon.
## Positions depend on the layer gap and the seed: rebuilt on the city's `rebuilt` signal.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const EmitDecks = preload("res://openworld/gen/emit_decks.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const CFG := {"coat": "#16191c", "hat_on": true}
const DECK_OUT := 1.6   ## stand this far inside the walkway's open edge (stairs use the inner half)

var world
var _holder: Node3D


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-figures"):
		return
	var city: Node = null
	if is_inside_tree():
		city = get_tree().get_first_node_in_group("openworld_city")
	if city != null and city.has_signal("rebuilt"):
		city.connect("rebuilt", place_figures)
	else:
		print("[figures] no openworld_city (in tree %s): placed once, not updated on rebuilds" % str(is_inside_tree()))
	place_figures()


func place_figures() -> void:
	if _holder != null:
		remove_child(_holder)
		_holder.queue_free()
	_holder = Node3D.new()
	_holder.name = "figures"
	add_child(_holder)
	var n := 0
	for f in _placements():
		_holder.add_child(_figure(f[0], f[1], n))
		n += 1
	print("[figures] %d scale figures (layer gap %d)" % [n, int(Plan.tune["layer_gap"])])


## [[feet position (world), yaw (rad, model faces +Z)], ...]
func _placements() -> Array:
	var out: Array = []
	var sx := Plan.SPAWN_X
	var sz := -Plan.SPAWN_D
	# spawn bridge at the spawn layer and the top layer: one facing south down the bridge, one
	# looking east along the canyon
	for li in ([Plan.SPAWN_LAYER, Plan.LAYER_COUNT - 1] if Plan.spawn_bridge_built() else []):
		var y := Plan.layer_y(li)
		out.append([Vector3(sx + 1.5, y, sz - 3.0), 0.0])
		out.append([Vector3(sx - 1.5, y, sz + 6.0), PI * 0.5])
	# district lots: on their walkway runs (the deck layout of the current build)
	var lay: Dictionary = EmitDecks.layout
	if lay.is_empty():
		lay = EmitDecks.plan_layout(Massing.generate())
	var best := {}   # "name|li" -> longest run
	for rn in lay["runs"]:
		var key: Vector2i = rn["key"]
		if Plan.is_handbuilt(key.x, key.y) or not Plan.district_layers(key.x, key.y).has(int(rn["li"])):
			continue
		var k := "%s|%d" % [rn["name"], int(rn["li"])]
		var ln := minf(float(rn["b"]), float(rn["hi"])) - maxf(float(rn["a"]), float(rn["lo"]))
		if not best.has(k) or ln > float(best[k][1]):
			best[k] = [rn, ln]
	for k in best:
		var rn: Dictionary = best[k][0]
		var s := EmitDecks.run_spot(rn, 3.0)
		if is_nan(s):
			s = (maxf(float(rn["a"]), float(rn["lo"])) + minf(float(rn["b"]), float(rn["hi"]))) * 0.5
		var f: int = rn["f"]
		var o := float(rn["w"]) - DECK_OUT
		var e := float(rn["e"])
		var y := float(rn["y"])
		var feet: Vector3
		var yaw := 0.0
		match f:
			0:
				feet = Vector3(s, y, -(e + o))
				yaw = PI
			1:
				feet = Vector3(s, y, -(e - o))
				yaw = 0.0
			2:
				feet = Vector3(e + o, y, -s)
				yaw = PI * 0.5
			_:
				feet = Vector3(e - o, y, -s)
				yaw = -PI * 0.5
		out.append([feet, yaw])   # model faces +Z at yaw 0: out over the canyon
	return out


## The largest footprint rectangle of the spec's solids at height y (zero rect if none).
static func _main_footprint(spec: Dictionary, y: float) -> Rect2:
	var best := Rect2()
	for rc in Massing.footprint_at(spec, y):
		if (rc as Rect2).get_area() > best.get_area():
			best = rc
	return best


func _figure(feet: Vector3, yaw: float, i: int) -> Node3D:
	var r: Node3D = PersonRig.new()
	r.name = "figure_%d" % i
	r.setup(world, CFG.duplicate())
	r.position = feet
	r.rotation.y = yaw
	return r
