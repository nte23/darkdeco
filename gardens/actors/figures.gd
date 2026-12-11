extends Node3D
## THE GARDENS' figures (gardens/DESIGN.md section 4.5): the game's own faceless people, baked with
## VALMONT's baker (valmont/actors/terrace_people.gd, class Baker: each figure is posed with the
## game's rig once per look and pose, read back and merged into one mesh per light group). Never a
## new character, never a new rig. Main thread only.
##
## It does NOTHING AT ALL (no script loaded, no node made) unless the game gets
## --gardens-detail=1 (background), --gardens-detail=sync (still frames) or
## --gardens-figures-debug=1. --no-figures turns it off in every case. It preloads nothing, so a
## file under edit elsewhere can never break a plain render of the scene.
##
## WHERE THE FIGURES STAND: the figure spots of the attached pieces. The detail actor
## (gardens/actors/detail.gd) hands them over with its signal piece_attached(id, pass_, node, spots)
## and its spots() (piece id -> [{p: Vector3 model point, yaw: radians, kind}]); yaw 0 faces +z and
## turns about +y, the rig's own convention. Kinds (anything else stands alone):
##   stand                one figure
##   window               one figure, hands behind the back (looking at a shop window)
##   lean                 one figure leaning on a parapet or planter, facing yaw
##   talk / couple        two figures turned to each other, three-quarter to yaw
##   group                2-4 figures round p (spot key "n" sets the count)
##   stroll / pair        two figures side by side in mid-step, walking toward yaw
##   seated / sit         one figure seated on a chair at p, facing yaw (prim.table_set's seat)
## Spot keys "look" (a TP look) and "pose" (a Baker pose) override the choice.
## With --gardens-figures-debug=1 the spots are made here from the data instead (a figure about
## every DEBUG_STEP m along the clear walk of each piece's street, a group in front of each owned
## shop, one on every other landing of an owned corner flight, a couple at a hall's axis door);
## =2 also seats two at each umbrella of the street plan (no chair is drawn under them yet).
##
## RULES: at most PER_PIECE figures per piece and TOTAL in all; in the background only on pieces
## within NEAR m of the camera (removed beyond KEEP), nearest first; one figure added per frame,
## then one light group's mesh per frame. Every figure is set on its floor height from the data
## (street, landing, ledge, hall floor; a corner flight's stair line) and dropped when its feet are
## off every floor, inside a planter or a barrier (game.barriers), inside a detail blocker box, on a
## lamp, bench or umbrella of the street plan (gardens/kit/patterns.gd street_d), or too close to
## another figure. A piece's figures are freed when its detail node leaves the tree.
## SYNC (--gardens-detail=sync): every requested piece's figures are placed in setup(), before the
## first frame, and kept whatever the camera does (views.py shoots several poses in one run).
##
## Log lines:
##   [gardens] figures: mode M, debug D, N pieces known, setup X ms
##   [gardens] figures: piece ID: N figures from S spots (...), skipped K (...), V verts in M meshes,
##             prep X ms, per figure X ms (worst Y ms, R rig builds), commit Z ms, F frames; ...
##   [gardens] figures: all placed: N figures on P pieces, ... T ms since engine start
##   [gardens] figures: removed ID (why)

const PLAN_PATH := "res://gardens/plan.gd"
const TP_PATH := "res://valmont/actors/terrace_people.gd"
const RIG_PATH := "res://scripts/actors/person_rig.gd"
const PATTERNS_PATH := "res://gardens/kit/patterns.gd"

const PER_PIECE := 40
const TOTAL := 150
const NEAR := 250.0                ## figures only on pieces this close to the camera (m)
const KEEP := 275.0                ## placed figures stay until their piece is this far (10 % margin)
const TICK_S := 0.25
const DEBUG_STEP := 12.0           ## debug spots: one figure about every DEBUG_STEP m of clear walk
const R_FIG := 0.33                ## a figure's footprint radius (TP.R_FIG)
const GAP := 0.72                  ## the least distance between two figures' feet (TP.GAP)
const FIG_H := 1.8                 ## a figure's height, for the barrier and blocker tests
const SNAP_TOL := 1.2              ## a spot's height may be this far off its floor
const SEAT_H := 0.49               ## the chair seat top of gardens/kit/prim.gd table_set (0.44 + 0.05), copied
const CLEAR_LAMP := 0.75
const CLEAR_BENCH := 1.4
const CLEAR_UMBRELLA := 0.55
const WALK_IN := 1.0               ## debug spots: this far out from the arcade's pier line
const WALK_OUT := 0.8              ## debug spots: this far in from the edge planter

enum { NONE, BUILDING, PLACED }


## One piece's figures.
class Pc extends RefCounted:
	var id := ""
	var piece: Dictionary = {}
	var box := AABB()
	var d := 0.0
	var ready := false             ## spots known: detail attached, or debug without detail
	var spots: Array = []
	var detail_node: Node3D = null
	var node: Node3D = null        ## this actor's node of the piece's figures
	var state := 0
	var baker = null
	var orders: Array = []         ## [look, pose, feet, yaw, scale, key, amount]
	var commit_ids: Array = []
	var n_figs := 0
	var n_spots := 0
	var counts := {}
	var skipped := {}
	var snap_max := 0.0
	var prep_us := 0
	var add_us := 0
	var worst_us := 0
	var rig_builds := 0
	var commit_us := 0
	var frames := 0
	var dt_sum := 0.0
	var dt_max := 0.0
	var actor_max_us := 0


var world = null
var opts: Dictionary = {}
var active := false
var sync := false
var debug := 0
var plan = null                    ## gardens/plan.gd
var tp = null                      ## valmont/actors/terrace_people.gd
var rig_scr = null                 ## scripts/actors/person_rig.gd
var patterns = null                ## gardens/kit/patterns.gd, when it compiles
var detail = null                  ## the detail actor's thin entry, when it runs
var pieces: Dictionary = {}        ## id -> Pc
var cache: Dictionary = {}         ## "look|pose" -> rig parts, shared by every piece's baker
var streets: Dictionary = {}       ## strip id -> [task id, holder Array([plan or null])]
var current: Pc = null
var _tick := 0.0
var _settled := true
var _actor_max_all := 0
var _changed := false


func setup(p_world, p_opts: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	world = p_world
	opts = p_opts
	var dm := _opt("gardens-detail")   # missing: off, like the detail actor (until milestone 5)
	debug = int(_opt("gardens-figures-debug")) if _opt("gardens-figures-debug").is_valid_int() else 0
	if opts.has("no-figures") or (dm != "1" and dm != "sync" and debug <= 0):
		set_process(false)
		return
	sync = dm == "sync"
	for path in [PLAN_PATH, TP_PATH, RIG_PATH]:
		if not ResourceLoader.exists(path):
			push_error("[gardens] figures: %s is missing" % path)
			set_process(false)
			return
	plan = load(PLAN_PATH)
	tp = load(TP_PATH)
	rig_scr = load(RIG_PATH)
	if not plan.ok():
		print("[gardens] figures: the plan did not load, no figures")
		set_process(false)
		return
	if ResourceLoader.exists(PATTERNS_PATH):
		var ps = load(PATTERNS_PATH)
		if ps is GDScript and ps.can_instantiate():
			for m in ps.get_script_method_list():
				if String(m["name"]) == "street_d":
					patterns = ps
	active = true
	name = "figures"
	position = plan.site_offset()
	set_notify_transform(true)
	_find_detail()
	_make_pieces()
	print("[gardens] figures: mode %s, debug %d, detail %s, patterns %s, %d pieces known, setup %.1f ms" % [
		"sync" if sync else "background", debug, "yes" if detail != null else "no",
		"yes" if patterns != null else "no", pieces.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	if sync:
		_sync_place()


func _opt(key: String) -> String:
	if opts.has(key):
		return String(opts[key])
	var pre := "--" + key
	for a in OS.get_cmdline_user_args():
		if a == pre:
			return "1"
		if a.begins_with(pre + "="):
			return a.substr(pre.length() + 1)
	return ""


## The detail actor's thin entry is a sibling (scene.gd lists "detail" before "figures").
func _find_detail() -> void:
	var par := get_parent()
	if par == null:
		return
	for c in par.get_children():
		if c != self and c.has_signal("piece_attached") and c.has_method("spots"):
			if c.get("impl") == null:
				continue
			detail = c
			detail.piece_attached.connect(_on_piece_attached)
			return


## Every FULL piece the rules may dress: the requested ones (--gardens-pieces), else all of them.
func _make_pieces() -> void:
	var only := {}
	for s in _opt("gardens-pieces").split(",", false):
		only[s.strip_edges()] = true
	var rail: bool = plan.railway()
	for p in plan.pieces():
		var id := String(p.get("id", ""))
		if not only.is_empty() and not only.has(id):
			continue
		if bool(p.get("railway", false)) and not rail:
			continue
		var pc := Pc.new()
		pc.id = id
		pc.piece = p
		var bb = p.get("aabb", [])
		if bb is Array and bb.size() >= 6:
			pc.box = AABB(Vector3(float(bb[0]), float(bb[1]), float(bb[2])), Vector3(float(bb[3]) - float(bb[0]), float(bb[4]) - float(bb[1]), float(bb[5]) - float(bb[2])))
		pieces[id] = pc
	# the street plans (lamps, benches, umbrellas) are worked out in worker threads, once per strip
	if patterns != null:
		var data: Dictionary = plan.data()
		for id in pieces:
			var sid = pieces[id].piece.get("strip", null)
			if sid == null or String(sid) == "" or streets.has(String(sid)):
				continue
			var holder := [null]
			var pat = patterns
			var strip := String(sid)
			var task := WorkerThreadPool.add_task(func() -> void: holder[0] = pat.street_d(data, strip))
			streets[strip] = [task, holder]
	if detail == null:
		# debug without detail: the spots are made here, every piece is ready now
		for id in pieces:
			pieces[id].ready = true
	elif sync:
		# the sync detail build attached everything inside its own setup(), before this one
		var sp: Dictionary = detail.spots()
		for id in sp:
			if pieces.has(id):
				_attached(pieces[id], _detail_node(id), sp[id])


func _detail_node(id: String) -> Node3D:
	if detail == null or detail.impl == null:
		return null
	return detail.impl.get_node_or_null("detail_%s_full" % id) as Node3D


func _on_piece_attached(id: String, pass_: String, node: Node3D, figure_spots: Array) -> void:
	if pass_ != "full" or not pieces.has(id):
		return
	_attached(pieces[id], node, figure_spots)


func _attached(pc: Pc, node: Node3D, figure_spots: Array) -> void:
	pc.ready = true
	pc.spots = figure_spots
	if node != null and node != pc.detail_node:
		node.tree_exiting.connect(_on_detail_freed.bind(pc.id), CONNECT_ONE_SHOT)
	pc.detail_node = node
	_changed = true


func _on_detail_freed(id: String) -> void:
	var pc: Pc = pieces.get(id)
	if pc == null:
		return
	pc.ready = false
	pc.detail_node = null
	_changed = true


func _exit_tree() -> void:
	for s in streets:
		var t: int = streets[s][0]
		if t >= 0:
			WorkerThreadPool.wait_for_task_completion(t)
			streets[s][0] = -1


## The street plan of a strip, or {} (waits for its task only when wait is true).
func _street(strip: String, wait: bool) -> Variant:
	if not streets.has(strip):
		return {}
	var e: Array = streets[strip]
	if int(e[0]) >= 0:
		if not wait and not WorkerThreadPool.is_task_completed(int(e[0])):
			return null
		WorkerThreadPool.wait_for_task_completion(int(e[0]))
		e[0] = -1
	return e[1][0] if e[1][0] is Dictionary else {}


# -------------------------------------------------------------------------------------------
# sync and background

func _sync_place() -> void:
	var t0 := Time.get_ticks_usec()
	var total := 0
	for id in pieces:
		var pc: Pc = pieces[id]
		if not pc.ready:
			continue
		if not _prep(pc, TOTAL - total, true):
			continue
		while not pc.orders.is_empty():
			_add_one(pc)
		while not pc.commit_ids.is_empty():
			_commit_one(pc)
		total += pc.n_figs
	print("[gardens] figures: all placed: %d figures on %d pieces before the first frame, %d rig builds, sync %.0f ms, %d ms since engine start" % [
		total, _count_placed(), cache.size(), (Time.get_ticks_usec() - t0) / 1000.0, Time.get_ticks_msec()])
	set_process(false)


func _process(delta: float) -> void:
	if not active:
		return
	var t0 := Time.get_ticks_usec()
	_tick += delta
	if _tick >= TICK_S or _changed:
		_tick = 0.0
		_changed = false
		_rules()
	if current == null:
		current = _next()
		if current != null:
			_settled = false
			if not _prep(current, TOTAL - _placed_figs(), false):
				current = null
	elif not current.orders.is_empty():
		_add_one(current)
	elif not current.commit_ids.is_empty():
		_commit_one(current)
	if current != null:
		var us := Time.get_ticks_usec() - t0
		current.frames += 1
		current.dt_sum += delta * 1000.0
		current.dt_max = maxf(current.dt_max, delta * 1000.0)
		current.actor_max_us = maxi(current.actor_max_us, us)
		_actor_max_all = maxi(_actor_max_all, us)
		if current.orders.is_empty() and current.commit_ids.is_empty():
			_finish(current)
			current = null
	if current == null and not _settled and _next() == null:
		_settled = true
		print("[gardens] figures: all placed: %d figures on %d pieces, %d rig builds, actor frame max %.1f ms, %d ms since engine start" % [
			_placed_figs(), _count_placed(), cache.size(), _actor_max_all / 1000.0, Time.get_ticks_msec()])


func _camera_local() -> Variant:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return null
	return global_transform.affine_inverse() * cam.global_position


## Distances, then free what the rules no longer want (too far, detail freed, over the total).
func _rules() -> void:
	var c = _camera_local()
	for id in pieces:
		var pc: Pc = pieces[id]
		if c == null:
			pc.d = 0.0
			continue
		var b: AABB = pc.box
		var q := Vector3(clampf(c.x, b.position.x, b.end.x), clampf(c.y, b.position.y, b.end.y), clampf(c.z, b.position.z, b.end.z))
		pc.d = (c as Vector3).distance_to(q)
	var keep := _wanted()
	for id in pieces:
		var pc: Pc = pieces[id]
		if pc.state == NONE or keep.has(pc):
			continue
		_remove(pc, "detail freed" if not pc.ready else "%.0f m away" % pc.d)


## The pieces the rules want dressed, nearest first, while the total holds.
func _wanted() -> Array:
	var cand := []
	for id in pieces:
		var pc: Pc = pieces[id]
		if pc.ready and pc.d < (KEEP if pc.state != NONE else NEAR):
			cand.append(pc)
	cand.sort_custom(func(x, y): return x.d < y.d)
	var out := []
	var n := 0
	for pc in cand:
		var want: int = pc.n_figs if pc.state == PLACED else PER_PIECE
		if n + mini(want, PER_PIECE) > TOTAL and pc.state == NONE:
			continue
		n += want
		out.append(pc)
	return out


func _next() -> Pc:
	if current != null:
		return current
	for pc in _wanted():
		if pc.state == NONE:
			return pc
	return null


func _placed_figs() -> int:
	var n := 0
	for id in pieces:
		if pieces[id].state != NONE:
			n += pieces[id].n_figs
	return n


func _count_placed() -> int:
	var n := 0
	for id in pieces:
		if pieces[id].state == PLACED:
			n += 1
	return n


func _remove(pc: Pc, why: String) -> void:
	if pc == current:
		current = null
	if pc.node != null and is_instance_valid(pc.node):
		pc.node.queue_free()
	pc.node = null
	pc.baker = null
	pc.orders = []
	pc.commit_ids = []
	pc.state = NONE
	print("[gardens] figures: removed %s (%s; %d figures)" % [pc.id, why, pc.n_figs])
	pc.n_figs = 0
	_settled = false


## The building turned (the open world's installer): the world-space rim keys follow.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and active:
		for id in pieces:
			if pieces[id].baker != null:
				pieces[id].baker._apply_keys(self)


# -------------------------------------------------------------------------------------------
# one piece: prep (spots to orders), one figure per frame, one mesh per frame

## Works out every figure of the piece (checked, set on its floor, lit); false while its street
## plan is still being worked out (background) or when nothing is left to place.
func _prep(pc: Pc, room: int, wait: bool) -> bool:
	var t0 := Time.get_ticks_usec()
	var strip := String(pc.piece.get("strip", "")) if pc.piece.get("strip", null) != null else ""
	var st = _street(strip, wait) if strip != "" else {}
	if st == null:
		return false
	var env := _env(pc, st)
	var spots: Array = _debug_spots(pc, st) if debug > 0 else pc.spots
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed(pc.id, "figures")
	pc.orders = []
	pc.counts = {}
	pc.skipped = {}
	pc.snap_max = 0.0
	pc.n_spots = spots.size()
	var taken: Array = []          ## feet already placed in this piece
	var cap := mini(PER_PIECE, maxi(room, 0))
	for sp in spots:
		if not (sp is Dictionary) or not (sp.get("p", null) is Vector3):
			_skip(pc, "bad spot")
			continue
		for f in _expand(sp, rng):
			if pc.orders.size() >= cap:
				_skip(pc, "cap")
				continue
			var feet: Vector3 = f[2]
			var why := _check(env, feet, String(f[1]) == "sit", taken)
			if why != "":
				_skip(pc, why)
				continue
			var y = _floor_y(env, feet)
			if y == null:
				_skip(pc, "off floor")
				continue
			pc.snap_max = maxf(pc.snap_max, absf(float(y) - feet.y))
			feet.y = float(y)
			taken.append(feet)
			var lk := _light_key(env, feet)
			pc.orders.append([f[0], f[1], feet, f[3], float(tp.SCALE.get(f[0], 1.0)), lk[0], lk[1]])
			var k := String(f[4])
			pc.counts[k] = int(pc.counts.get(k, 0)) + 1
	pc.n_figs = pc.orders.size()
	pc.prep_us = Time.get_ticks_usec() - t0
	pc.add_us = 0
	pc.worst_us = 0
	pc.rig_builds = 0
	pc.commit_us = 0
	pc.frames = 0
	pc.dt_sum = 0.0
	pc.dt_max = 0.0
	pc.actor_max_us = 0
	if pc.orders.is_empty():
		pc.state = PLACED
		_report(pc)
		return false
	pc.baker = tp.Baker.new(world)
	pc.baker.cache = cache
	pc.node = Node3D.new()
	pc.node.name = "figures_%s" % pc.id
	add_child(pc.node)
	pc.state = BUILDING
	return true


func _skip(pc: Pc, why: String) -> void:
	pc.skipped[why] = int(pc.skipped.get(why, 0)) + 1


## Adds the next figure to the piece's baker (a new look and pose builds the rig once).
func _add_one(pc: Pc) -> void:
	var t0 := Time.get_ticks_usec()
	var o: Array = pc.orders.pop_front()
	var before := cache.size()
	if String(o[1]) == "sit":
		_sit_parts(String(o[0]))
	pc.baker.add(String(o[0]), String(o[1]), o[2], float(o[3]), float(o[4]), o[5], float(o[6]))
	pc.rig_builds += cache.size() - before
	var us := Time.get_ticks_usec() - t0
	pc.add_us += us
	pc.worst_us = maxi(pc.worst_us, us)
	if pc.orders.is_empty():
		pc.commit_ids = pc.baker.groups.keys()


## Builds one light group's mesh of the piece and attaches it.
func _commit_one(pc: Pc) -> void:
	var t0 := Time.get_ticks_usec()
	var gid = pc.commit_ids.pop_front()
	var g: Dictionary = pc.baker.groups[gid]
	if not (g["v"] as PackedVector3Array).is_empty():
		var mi: MeshInstance3D = tp.Baker._mesh_instance(g)
		mi.name = "people_%d" % pc.node.get_child_count()
		pc.node.add_child(mi)
	g["v"] = PackedVector3Array()
	g["n"] = PackedVector3Array()
	g["c"] = PackedColorArray()
	g["u2"] = PackedVector2Array()
	g["p"] = PackedFloat32Array()
	pc.commit_us += Time.get_ticks_usec() - t0
	if pc.commit_ids.is_empty():
		pc.baker._apply_keys(self)
		if sync:
			_finish(pc)


func _finish(pc: Pc) -> void:
	pc.state = PLACED
	_report(pc)


func _report(pc: Pc) -> void:
	var verts := 0
	var meshes := 0
	if pc.node != null:
		for c in pc.node.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
				meshes += 1
				verts += (c as MeshInstance3D).mesh.surface_get_array_len(0)
	var per := pc.add_us / 1000.0 / maxf(1.0, float(pc.n_figs))
	var frames := ""
	if not sync and pc.frames > 0:
		frames = "; %d frames while placing: frame mean %.1f ms, max %.1f ms, actor max %.1f ms" % [
			pc.frames, pc.dt_sum / float(pc.frames), pc.dt_max, pc.actor_max_us / 1000.0]
	print("[gardens] figures: piece %s: %d figures from %d spots (%s), skipped %s, %d verts in %d meshes, prep %.1f ms, per figure %.2f ms (worst %.1f ms, %d rig builds), commit %.1f ms, floor snap max %.2f m, %.0f m away%s" % [
		pc.id, pc.n_figs, pc.n_spots, _dict_text(pc.counts), _dict_text(pc.skipped) if not pc.skipped.is_empty() else "none",
		verts, meshes, pc.prep_us / 1000.0, per, pc.worst_us / 1000.0, pc.rig_builds, pc.commit_us / 1000.0,
		pc.snap_max, pc.d, frames])


static func _dict_text(d: Dictionary) -> String:
	var parts := PackedStringArray()
	for k in d:
		parts.append("%s %d" % [k, int(d[k])])
	return ", ".join(parts)


## The seated pose is not one of the Baker's: the rig's own pose_sit, at the chair's seat height,
## put into the shared cache under "look|sit" so the Baker copies it like any other pose.
func _sit_parts(look: String) -> void:
	var key := look + "|sit"
	if cache.has(key):
		return
	var cfg: Dictionary = (tp.LOOKS[look] as Dictionary).duplicate()
	cfg["seat_h"] = SEAT_H
	var rig = rig_scr.new()
	rig.setup(world, cfg)
	rig.pose_sit(0.0)
	cache[key] = tp.Baker.extract(rig)
	rig.free()


# -------------------------------------------------------------------------------------------
# spots to figures

## A spot's figures: [look, pose, feet, yaw, kind] each.
func _expand(sp: Dictionary, rng: RandomNumberGenerator) -> Array:
	var p: Vector3 = sp["p"]
	var yaw := float(sp.get("yaw", 0.0))
	var kind := String(sp.get("kind", "stand")).to_lower()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var side := Vector3(cos(yaw), 0.0, -sin(yaw))
	var woman_first := rng.randf() < 0.5
	var out: Array = []
	match kind:
		"seated", "sit", "seat":
			out.append([_look(rng, rng.randf() < 0.5), "sit", p, yaw, "seated"])
		"stroll", "pair", "walk", "strolling":
			var ph := rng.randf() < 0.5
			out.append([_look(rng, woman_first), "stride" if ph else "stride_b", p - side * 0.33, yaw, "stroll"])
			out.append([_look(rng, not woman_first), "stride_b" if ph else "stride", p + side * 0.33 + fwd * 0.08, yaw, "stroll"])
		"talk", "couple":
			out.append([_look(rng, woman_first), "talk" if not woman_first else "glass", p - side * 0.38, yaw + 0.75, "talk"])
			out.append([_look(rng, not woman_first), "talk" if woman_first else "stance_b", p + side * 0.38, yaw - 0.75, "talk"])
		"group":
			var n := int(sp.get("n", 0))
			if n <= 0:
				n = 3 if rng.randf() < 0.6 else (2 if rng.randf() < 0.5 else 4)
			var r := 0.4 if n == 2 else 0.42 + 0.12 * float(n)
			var a0 := rng.randf() * TAU
			for i in n:
				var a := a0 + TAU * float(i) / float(n) + rng.randf_range(-0.25, 0.25)
				var q := p + Vector3(cos(a), 0.0, sin(a)) * r
				var to := p - q
				var w := (i % 2 == 0) == woman_first
				out.append([_look(rng, w), _pose(rng, w), q, atan2(to.x, to.z) + rng.randf_range(-0.3, 0.3), "group"])
		"lean":
			out.append([_look(rng, woman_first), "lean", p, yaw, "lean"])
		"window":
			out.append([_look(rng, woman_first), "behind" if not woman_first else "stance", p, yaw, "window"])
		_:
			out.append([_look(rng, woman_first), _pose(rng, woman_first), p, yaw, "stand"])
	if sp.has("look"):
		for f in out:
			f[0] = String(sp["look"])
	if sp.has("pose"):
		for f in out:
			f[1] = String(sp["pose"])
	return out


func _look(rng: RandomNumberGenerator, woman: bool) -> String:
	var list: Array = tp.WOMEN if woman else tp.MEN
	return String(list[rng.randi() % list.size()])


## A standing pose from a small set (each new look and pose costs one rig build).
func _pose(rng: RandomNumberGenerator, woman: bool) -> String:
	var r := rng.randf()
	if woman:
		return "glass" if r < 0.3 else ("stance_b" if r < 0.7 else "stance")
	return "talk" if r < 0.3 else ("behind" if r < 0.5 else ("stance" if r < 0.8 else "stance_b"))


# -------------------------------------------------------------------------------------------
# what a figure must stand clear of, and its floor

## The piece's surroundings from the data: floors, planters, barriers, detail blockers, street
## furniture and light sources, all within the piece's box (plus a margin).
func _env(pc: Pc, st: Dictionary) -> Dictionary:
	var box: AABB = pc.box.grow(4.0)
	var floors: Array = []
	var boxes: Array = []          ## [x0, x1, z0, z1, y0, y1]
	for f in plan.items("floors"):
		var y := float(f.get("y", 0.0))
		if y < box.position.y - 2.0 or y > box.end.y + 2.0:
			continue
		for r in f.get("rects", []):
			if _rect_hits(r, box):
				floors.append({"r": r, "y": y})
	for l in plan.items("ledges"):
		var y := float(l.get("y", 0.0))
		var r = l.get("rect", null)
		if r is Array and _rect_hits(r, box) and y >= box.position.y - 2.0 and y <= box.end.y + 2.0:
			floors.append({"r": r, "y": y})
			var pr = l.get("planter_rect", null)
			if pr is Array:
				boxes.append([float(pr[0]), float(pr[1]), float(pr[2]), float(pr[3]), y - 0.5, y + 2.0])
	for cf in plan.items("corner_flights"):
		var br = cf.get("block_rect", null)
		if not (br is Array) or not _rect_hits(br, box):
			continue
		var face := String(cf.get("face", "S"))
		for fl in cf.get("flights", []):
			var ya: Array = fl.get("y", [0.0, 0.0])
			floors.append({"r": fl.get("rect"), "flight": true, "f": face, "a": fl.get("a"), "y": ya,
				"rise": (float(ya[1]) - float(ya[0])) / maxf(1.0, float(fl.get("risers", 1)))})
		for ld in cf.get("landings", []):
			floors.append({"r": ld.get("rect"), "y": float(ld.get("y", 0.0))})
	for sp in plan.items("street_planters"):
		var xr: Array = sp.get("x", [0.0, 0.0])
		var zr: Array = sp.get("z", [0.0, 0.0])
		var yr: Array = sp.get("y", [0.0, 0.0])
		var r := [float(xr[0]), float(xr[1]), float(zr[0]), float(zr[1])]
		if _rect_hits(r, box):
			boxes.append([r[0], r[1], r[2], r[3], float(yr[0]) - 0.5, float(yr[1]) + 0.5])
	var walls: Array = []          ## [p0 Vector2, p1 Vector2, half width, y0, y1]
	for bw in plan.barriers():
		var p0 = bw.get("p0", null)
		var p1 = bw.get("p1", null)
		if not (p0 is Array) or not (p1 is Array):
			continue
		var a := Vector2(float(p0[0]), float(p0[1]))
		var b := Vector2(float(p1[0]), float(p1[1]))
		var hw := float(bw.get("w", 0.3)) * 0.5
		var r := [minf(a.x, b.x) - hw, maxf(a.x, b.x) + hw, minf(a.y, b.y) - hw, maxf(a.y, b.y) + hw]
		var y0 := float(bw.get("y0", 0.0))
		var y1 := float(bw.get("y1", 0.0))
		if _rect_hits(r, box) and y1 >= box.position.y - 2.0 and y0 <= box.end.y + 2.0:
			walls.append([a, b, hw, y0, y1])
	var blockers: Array = []       ## [inverse transform, half size]
	if pc.detail_node != null and is_instance_valid(pc.detail_node):
		var body := pc.detail_node.get_node_or_null("detail_blockers")
		if body != null:
			var base: Transform3D = pc.detail_node.transform * (body as Node3D).transform
			for cs in body.get_children():
				if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
					var xf: Transform3D = base * (cs as CollisionShape3D).transform
					blockers.append([xf.affine_inverse(), ((cs as CollisionShape3D).shape as BoxShape3D).size * 0.5])
	var keep: Array = []           ## [point, radius, seated figures may come near]
	var lights: Array = []         ## [point, reach, strength]
	if not st.is_empty():
		for l in st.get("lamps", []):
			if l.get("p", null) is Vector3:
				keep.append([l["p"], CLEAR_LAMP, false])
				lights.append([(l["p"] as Vector3) + Vector3(0.0, 3.3, 0.0), 8.0, 0.75])
		for bn in st.get("benches", []):
			if bn.get("p", null) is Vector3:
				keep.append([bn["p"], CLEAR_BENCH, false])
		for u in st.get("umbrellas", []):
			if u.get("p", null) is Vector3:
				keep.append([u["p"], CLEAR_UMBRELLA, true])
	# the lit shop fronts and the halls' warm fronts
	for s in plan.items("shops"):
		if not (s.get("p0", null) is Array) or not (s.get("p1", null) is Array):
			continue
		var c := (_v3(s["p0"]) + _v3(s["p1"])) * 0.5
		if box.grow(10.0).has_point(c):
			lights.append([c + Vector3(0.0, 2.6, 0.0), 9.0, 0.9])
	for h in plan.items("halls"):
		var hx: Array = h.get("x", [0.0, 0.0])
		lights.append([{"x": [float(hx[0]), float(hx[1])], "z": float(h.get("z_front", 0.0)), "y": float(h.get("y0", 0.0)) + 6.0}, 24.0, 1.0])
	return {"floors": floors, "boxes": boxes, "walls": walls, "blockers": blockers, "keep": keep, "lights": lights}


static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _rect_hits(r, box: AABB) -> bool:
	if not (r is Array) or r.size() < 4:
		return false
	return float(r[1]) >= box.position.x and float(r[0]) <= box.end.x and float(r[3]) >= box.position.z and float(r[2]) <= box.end.z


static func _in_rect(r, x: float, z: float, inset: float) -> bool:
	return x >= float(r[0]) + inset and x <= float(r[1]) - inset and z >= float(r[2]) + inset and z <= float(r[3]) - inset


## Why a figure at feet may not stand there ("" = it may).
func _check(env: Dictionary, feet: Vector3, seated: bool, taken: Array) -> String:
	for b in env["boxes"]:
		if feet.y + FIG_H > float(b[4]) and feet.y < float(b[5]) and _in_rect(b, feet.x, feet.z, -R_FIG):
			return "planter"
	var q := Vector2(feet.x, feet.z)
	for w in env["walls"]:
		if feet.y + FIG_H < float(w[3]) or feet.y > float(w[4]):
			continue
		if _seg_dist(q, w[0], w[1]) < float(w[2]) + R_FIG:
			return "barrier"
	if not seated:
		for bl in env["blockers"]:
			var lp: Vector3 = (bl[0] as Transform3D) * (feet + Vector3(0.0, 0.9, 0.0))
			var hs: Vector3 = bl[1]
			if absf(lp.x) < hs.x + R_FIG and absf(lp.z) < hs.z + R_FIG and absf(lp.y) < hs.y + 0.9:
				return "blocker"
	for k in env["keep"]:
		if seated and bool(k[2]):
			continue
		var kp: Vector3 = k[0]
		if absf(kp.y - feet.y) < 2.0 and Vector2(kp.x - feet.x, kp.z - feet.z).length() < float(k[1]) + R_FIG:
			return "furniture"
	for t in taken:
		if absf((t as Vector3).y - feet.y) < 1.0 and Vector2(t.x - feet.x, t.z - feet.z).length() < GAP:
			return "crowded"
	return ""


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 < 1e-9 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## The height of the floor under feet nearest its own height, or null when no floor holds it
## (inset by the footprint, so no figure leans into a riser). A corner flight's tread lies
## between its stair line and one rise above it.
func _floor_y(env: Dictionary, feet: Vector3) -> Variant:
	var best = null
	var best_d := SNAP_TOL
	for f in env["floors"]:
		var r = f["r"]
		if not _in_rect(r, feet.x, feet.z, R_FIG):
			continue
		var y: float
		if f.has("flight"):
			var a: float = plan.AR(String(f["f"]), Vector2(feet.x, feet.z)).x
			var aa: Array = f["a"]
			var ya: Array = f["y"]
			var t := clampf((a - float(aa[0])) / maxf(0.001, float(aa[1]) - float(aa[0])), 0.0, 1.0)
			var line := lerpf(float(ya[0]), float(ya[1]), t)
			var rise := float(f["rise"])
			y = clampf(feet.y, line, line + rise) if absf(feet.y - (line + rise * 0.5)) < 0.3 else line + rise * 0.5
		else:
			y = float(f["y"])
		var dd := absf(y - feet.y)
		if dd <= best_d:
			best_d = dd
			best = y
	return best


## The rim light at a figure: [key direction in this node's frame, amount], from the nearest
## strong source (a lamp of the street plan, a lit shop front, a hall's warm front).
func _light_key(env: Dictionary, feet: Vector3) -> Array:
	var chest := feet + Vector3(0.0, 1.35, 0.0)
	var best := 0.0
	var key := Vector3(0.0, 0.5, -1.0).normalized()
	for l in env["lights"]:
		var src: Vector3
		if l[0] is Dictionary:
			var h: Dictionary = l[0]
			var hx: Array = h["x"]
			src = Vector3(clampf(feet.x, float(hx[0]), float(hx[1])), float(h["y"]), float(h["z"]))
		else:
			src = l[0]
		if absf(src.y - chest.y) > 12.0:
			continue
		var dist := Vector2(src.x - feet.x, src.z - feet.z).length()
		var amt := float(l[2]) / (1.0 + pow(dist / float(l[1]), 2.0))
		if amt > best:
			best = amt
			key = (src - chest).normalized()
	return [key, clampf(best, float(tp.RIM_MIN), 1.0)]


# -------------------------------------------------------------------------------------------
# debug spots (--gardens-figures-debug): made from the data until the kits bring real ones

func _debug_spots(pc: Pc, st: Dictionary) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed(pc.id, "figures-debug")
	var sid = pc.piece.get("strip", null)
	if sid != null and String(sid) != "":
		var s: Dictionary = plan.by_id("strips", String(sid))
		if not s.is_empty():
			out.append_array(_debug_street(pc, s, st, rng))
	for cf in plan.owned(pc.piece, "corner_flights"):
		var lds: Array = cf.get("landings", [])
		var sr: Array = cf.get("stair_r", [0.0, 0.0])
		var f := String(cf.get("face", "S"))
		for i in range(1, lds.size(), 2):
			var la: Array = lds[i].get("a", [0.0, 0.0])
			var p: Vector3 = plan.P(f, (float(la[0]) + float(la[1])) * 0.5, lerpf(float(sr[0]), float(sr[1]), rng.randf_range(0.3, 0.7)), float(lds[i].get("y", 0.0)))
			out.append({"p": p, "yaw": _yaw(plan.out_n(f)) + rng.randf_range(-0.6, 0.6), "kind": "stand"})
	for h in plan.owned(pc.piece, "halls"):
		var hx: Array = h.get("x", [0.0, 0.0])
		var mid := (float(hx[0]) + float(hx[1])) * 0.5
		var dx := mid
		var best := INF
		for dv in h.get("doors", []):
			if absf(float(dv) - mid) < best:
				best = absf(float(dv) - mid)
				dx = float(dv)
		var f := String(pc.piece.get("face", "S"))
		var ar: Vector2 = plan.AR(f, Vector2(dx, float(h.get("z_front", 0.0))))
		var p: Vector3 = plan.P(f, ar.x, ar.y + 2.6, float(h.get("y0", 0.0)))
		out.append({"p": p, "yaw": _yaw(-plan.out_n(f)), "kind": "talk"})
	return out


## Along the street's clear walk (between the arcade's pier line and the edge planters) and in
## front of each owned shop.
func _debug_street(pc: Pc, s: Dictionary, st: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var f := String(s.get("face", "S"))
	var sid := String(s.get("id", ""))
	var y := float(s.get("y", 0.0))
	var rr: Array = s.get("r", [0.0, 0.0])
	var params: Dictionary = plan.table("params")
	var r0 := float(rr[0]) + float(params.get("arcade", 5.0)) + WALK_IN
	var r_pl := float(rr[1]) - float(params.get("edge_planter", 3.5))
	for sp in plan.items("street_planters"):
		if String(sp.get("floor", "")) != sid:
			continue
		var xr: Array = sp.get("x", [0.0, 0.0])
		var zr: Array = sp.get("z", [0.0, 0.0])
		for x in xr:
			for z in zr:
				r_pl = minf(r_pl, plan.AR(f, Vector2(float(x), float(z))).y)
	var r1 := r_pl - WALK_OUT
	# the level part of the street (not the corner block), clipped to the piece
	var lr = s.get("level_rect", null)
	var a_lo := -INF
	var a_hi := INF
	if lr is Array:
		var q0: Vector2 = plan.AR(f, Vector2(float(lr[0]), float(lr[2])))
		var q1: Vector2 = plan.AR(f, Vector2(float(lr[1]), float(lr[3])))
		a_lo = minf(q0.x, q1.x)
		a_hi = maxf(q0.x, q1.x)
	var pa: Array = pc.piece.get("a", [a_lo, a_hi])
	a_lo = maxf(a_lo, float(pa[0]))
	a_hi = minf(a_hi, float(pa[1]))
	var walk: Vector3 = plan.walk_n(f)
	var outn: Vector3 = plan.out_n(f)
	var a := a_lo + DEBUG_STEP * 0.5 + rng.randf_range(-2.0, 2.0)
	var i := 0
	while a < a_hi - 2.0 and r1 > r0:
		var p: Vector3 = plan.P(f, a, rng.randf_range(r0, r1), y)
		var spot := {"p": p}
		match i % 6:
			1, 4:
				spot["kind"] = "stroll"
				spot["yaw"] = _yaw(walk if rng.randf() < 0.5 else -walk)
			2:
				spot["kind"] = "stand"
				spot["yaw"] = _yaw(outn) + rng.randf_range(-0.7, 0.7)
			5:
				spot["kind"] = "talk"
				spot["yaw"] = _yaw(-outn if rng.randf() < 0.5 else outn) + rng.randf_range(-0.4, 0.4)
			_:
				spot["kind"] = "stand"
				spot["yaw"] = rng.randf() * TAU
		out.append(spot)
		a += DEBUG_STEP + rng.randf_range(-2.5, 2.5)
		i += 1
	# a group in front of each owned shop, under the arcade
	for sh in plan.owned(pc.piece, "shops"):
		if not (sh.get("p0", null) is Array) or not (sh.get("p1", null) is Array):
			continue
		var c := (_v3(sh["p0"]) + _v3(sh["p1"])) * 0.5
		var ca: float = plan.AR(f, c).x + rng.randf_range(-1.5, 1.5)
		out.append({"p": plan.P(f, ca, float(rr[0]) + rng.randf_range(2.0, 2.8), y), "yaw": _yaw(-outn), "kind": "group",
			"n": 2 + rng.randi() % 2})
	# =2: two seated at each umbrella of the street plan in the piece (the pose test)
	if debug >= 2:
		for u in st.get("umbrellas", []):
			if not (u.get("p", null) is Vector3):
				continue
			var up: Vector3 = u["p"]
			var ua: float = plan.AR(f, up).x
			if ua < float(pa[0]) or ua >= float(pa[1]):
				continue
			out.append({"p": up + walk * 0.78, "yaw": _yaw(-walk), "kind": "seated"})
			out.append({"p": up - walk * 0.78, "yaw": _yaw(walk), "kind": "seated"})
	return out


## The yaw that turns the rig (facing +z at 0) toward direction v.
static func _yaw(v: Vector3) -> float:
	return atan2(v.x, v.z)
