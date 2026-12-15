extends RefCounted
## THE ROW of scene "lineup": every building of lineup/plan.gd entries(), each built whole by the
## open world's installer (openworld/lots/buildings/building.gd: the scene config's REGIONS without
## "env", then its ACTORS), front south, the scene's own colours (tone 1, no fog here), no live
## file watch. Each is built at x 0, measured (the x extent of its region meshes, actors left out:
## a searchlight beam must not push its neighbours away), then moved east so that GAP m stay free
## between neighbours. The row starts at x 0.
##
## The builder b of this region stays empty; the buildings are children of its root. The root joins
## the group "lineup_row" and carries the meta "entries": [{"name", "caption", "what", "x0", "x1",
## "z1" (the front's world z), "y1" (the top), "ms"}, ...] for the fly camera (lineup/fly_cam.gd).
## Game args: --lineup-only=a,b (build only these names, for tests).

const LinePlan = preload("res://lineup/plan.gd")
const OpenPlan = preload("res://openworld/plan.gd")
const Building = preload("res://openworld/lots/buildings/building.gd")


func build(b) -> void:
	OpenPlan.init_once()
	var root: Node3D = b.root
	root.add_to_group("lineup_row")
	var opts := _args()
	var only: PackedStringArray = PackedStringArray()
	if opts.has("lineup-only"):
		only = String(opts["lineup-only"]).split(",")
	elif not opts.has("lineup-at") and not opts.has("pose") and not opts.has("lineup-all"):
		# Open the test room immediately. H adds the older buildings on demand.
		only = PackedStringArray(LinePlan.STUDIES)
		root.set_meta("studies_only", true)
	install(root, only)


static func install(root: Node3D, only := PackedStringArray()) -> void:
	var world: Node = root.get_parent()
	var opts := _args()
	opts["buildings-watch"] = "0"
	var t_all := Time.get_ticks_msec()
	var out: Array = root.get_meta("entries", [])
	var cursor := 0.0 if out.is_empty() else float(out[-1]["x1"]) + LinePlan.GAP
	var times: Array = []
	for e in LinePlan.entries():
		if root.has_node(String(e["name"])):
			continue
		if not only.is_empty() and not only.has(String(e["name"])):
			continue
		var t0 := Time.get_ticks_msec()
		var bn = Building.new()
		root.add_child(bn)
		bn.setup(world.mats, opts, {"name": e["name"], "scene": e["scene"], "at": Vector3.ZERO, "front": "south", "tone": 1.0})
		var box := _extent(bn, e["scene"])
		if box.size == Vector3.ZERO:
			push_error("[lineup] %s: nothing built" % e["name"])
		var shift := cursor - box.position.x
		bn.position = Vector3(shift, 0.0, 0.0)
		cursor = shift + box.end.x + LinePlan.GAP
		var cap: Array = LinePlan.caption(e)
		var ms := Time.get_ticks_msec() - t0
		out.append({"name": e["name"], "caption": cap[0], "what": cap[1], "x0": shift + box.position.x,
			"x1": shift + box.end.x, "z1": box.end.z, "y1": box.end.y, "ms": ms})
		times.append("%s %d" % [e["name"], ms])
	root.set_meta("entries", out)
	print("[lineup] %d buildings in %d ms, row x 0 .. %.0f m: %s" % [out.size(), Time.get_ticks_msec() - t_all,
		cursor - LinePlan.GAP, ", ".join(times)])


## The bounds (in the building node's frame, which is still at the origin) of the region meshes
## the building's scene config lists; actors are left out.
static func _extent(bn: Node3D, scene_path: String) -> AABB:
	var cfg = load(scene_path)
	var regions: Array = cfg.REGIONS if cfg != null else []
	var box := AABB()
	var first := true
	var content: Node = bn.get("content")
	if content == null:
		return box
	for rn in content.get_children():
		if not regions.has(String(rn.name)):
			continue
		for mi in rn.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var a: AABB = m.global_transform * m.get_aabb()
			if a.size.length() < 0.001:
				continue
			box = a if first else box.merge(a)
			first = false
	return box


static func _args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			d[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return d
