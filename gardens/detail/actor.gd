extends Node3D
## THE GARDENS' detail actor, the real one (gardens/DESIGN.md section 3.4). Loaded only by the
## thin entry gardens/actors/detail.gd when the game gets --gardens-detail=1 (background) or
## --gardens-detail=sync (still frames). It stands at Plan.site_offset() in the building's frame.
##
## BACKGROUND (=1): the first job starts on the first _process. Every TICK_S it measures the
## distance d from the camera (in this node's frame) to each piece's box and queues FULL for
## d < NEAR_FULL, then every LIGHT unit, then FULL for d < FAR_FULL, nearest first; at most
## MAX_RUNNING jobs run (detail/jobs.gd, worker threads). Each frame it attaches at most one
## finished job, part by part, stopping once ATTACH_US is spent. Before a FULL job that would break
## the vertex or memory budget it frees the FULL node of the farthest piece beyond FREE_BEYOND.
## SYNC (=sync): every requested job is built and attached in setup(), before the first frame.
##
## Game args:
##   --gardens-pieces=ID,ID    only these pieces (and the light units that cover them; only
##                             their pieces are lit); they are queued whatever their distance
##   --gardens-detail-all=1    background mode: every piece whatever its distance (a timing test)
##   --gardens-detail-debug=1  plain marks in place of the kits (detail/pieces.gd)
##   --gardens-detail-stress=N about N plain vertices added to every FULL job (a timing test)
##   --gardens-detail-watch=1  drain on a script change also outside the open world
##   --gardens-detail-skip=ID,ID  leave these pieces or light units out (lit-share measures)
##   --inside-check            every opaque detail mesh gets the magenta cull_front twin
## Log lines:
##   [gardens] piece ID pass P: V verts, F plants, worker X ms, attach Y ms (...)      per job
##   [gardens] detail: L light / F full of N, V verts, P plants, actor frame max W ms, MB M
##                                                       every STATS_S while anything changes
##   [gardens] detail: all requested pieces attached (...)                             once
## LIVE UPDATE: building.gd recompiles changed scripts in place before it rebuilds. While a live
## rebuild is possible (the open world's watcher is on, or --gardens-detail-watch=1) this actor
## compares the modification times of every .gd under gardens/ (but tools/) every WATCH_S; on a
## change it cancels and waits for every running job (each stops before its next step) and queues
## nothing; if no rebuild has freed it RESUME_MS later, it goes on. _exit_tree cancels and waits.

const Plan = preload("res://gardens/plan.gd")
const Jobs = preload("res://gardens/detail/jobs.gd")
const Pieces = preload("res://gardens/detail/pieces.gd")

const FLORA_PATH := "res://gardens/flora.gd"
const WATCH_ROOT := "res://gardens"
const MAX_RUNNING := 2
const ATTACH_US := 4000            ## main-thread attach time per frame (do_defer.md)
const TICK_S := 0.25
const STATS_S := 5.0
const WATCH_S := 0.25
const RELIST_S := 10.0             ## how often the watched file list is read again
## folders under gardens/ that hold no scripts (listing them cost up to 3 ms a frame, r6_drain.log)
const NO_SCRIPT_DIRS := ["tools", "concepts", "data", "reference", "shaders", "walk", "__pycache__"]
const RESUME_MS := 3000
const NEAR_FULL := 150.0
const FAR_FULL := 700.0
const FREE_BEYOND := 900.0
## visibility end per range key (0 = none); the margin is 10 % (jobs.gd _range)
const RANGES := {"light": 0.0, "mid": 900.0, "near": 350.0}
const VERT_BUDGET := 2000000       ## DESIGN 7: detail vertices resident
const MB_BUDGET := 160.0           ## DESIGN 7: detail video memory
const FRAMES_AFTER := 30           ## render info this many frames after the last attach

enum { IDLE, RUNNING, READY, ATTACHING, ATTACHED }


## One piece pass or one light unit.
class Entry extends RefCounted:
	var id := ""
	var pass_ := ""
	var piece: Dictionary = {}
	var box := AABB()
	var d := 0.0
	var state := 0
	var explicit := false          ## requested by name or by --gardens-detail-all
	var job = null                 ## Jobs.Job
	var task := -1
	var node: Node3D = null
	var parts: Array = []          ## pending attach parts
	var attach_us := 0
	var plants := 0
	var bytes := 0
	var verts := 0


var world = null
var opts: Dictionary = {}
var mode := ""                     ## "background" or "sync"
var mats: Dictionary = {}
var tone := 1.0
var debug := false
var only: Dictionary = {}
var flora_scr = null
var flora_fn: Dictionary = {}
var twin_mat: Material = null
var entries: Array = []
var running: Array = []
var ready_q: Array = []
var current = null                 ## the Entry being attached
var spots: Dictionary = {}         ## piece id -> figure spots (Jobs.Ctx.spots)
var _order: Array = []            ## the queue order of the last tick (_wanted)
var started := false
var all_done := false
var _tick := 0.0
var _stats_t := 0.0
var _changed := true
var _frame_max_us := 0
var _frame_max_all_us := 0
var _phase_max: Dictionary = {}    ## phase -> worst main-thread usec in one frame (stats window)
var _worker_us := 0
var _done_frame := -1
var _frames := 0
var _budget_said := false
# live update
var _watch := false
var _files: Dictionary = {}
var _watch_t := 0.0
var _relist_t := 0.0
var _drain_ms := -1
# background loading of the kits and flora (resource loader threads), and flora's warm task
var _load_requested: Array = []    ## paths still loading
var _loaded: Array = []            ## the loaded scripts, held so the cache keeps them
var _warm_task := -1
var _flora_warm := false
var _warm_t0 := 0


func setup(p_world, p_opts: Dictionary, p_mode: String) -> void:
	var t0 := Time.get_ticks_usec()
	world = p_world
	opts = p_opts
	mode = "sync" if p_mode == "sync" else "background"
	name = "detail_actor"
	if not Plan.ok():
		print("[gardens] detail: the plan did not load, nothing to build")
		set_process(false)
		return
	position = Plan.site_offset()
	mats = world.mats
	# the Gardens tone their own colours (DESIGN 15.1): Plan.tone(), never the host's "tone"
	tone = Plan.tone()
	debug = _opt("gardens-detail-debug") == "1"
	var t_plan := Time.get_ticks_usec()
	# Sync mode loads and warms flora here. The background mode must not: the kits and flora.gd
	# (with its shaders) took 52-300 ms to load and warm() 23 ms on the main thread (r2_bg.log,
	# hall/bg1.log), so they load in the resource loader's threads and flora warms in a worker;
	# no job starts before the kits are in, no plant row attaches before flora is warm.
	if mode == "sync":
		_flora_ready()
	else:
		_load_requested = _request_loads()
	var t_flora := Time.get_ticks_usec()
	if _opt("inside-check") != "":
		twin_mat = _twin_material()
	_make_entries()
	_watch = _opt("gardens-detail-watch") == "1" or bool(world.get("_watch") == true)
	print("[gardens] detail: mode %s, %d pieces and %d light units requested%s, tone %.2f, flora nodes %s, debug %s, watch %s, setup %.1f ms (plan and site %.1f, flora %.1f)" % [
		mode, _count_pass("full"), _count_pass("light"), "" if only.is_empty() else " (" + ",".join(PackedStringArray(only.keys())) + ")",
		tone, "yes" if ResourceLoader.exists(FLORA_PATH) else "no", "on" if debug else "off", "on" if _watch else "off",
		(Time.get_ticks_usec() - t0) / 1000.0, (t_plan - t0) / 1000.0, (t_flora - t_plan) / 1000.0])
	if mode == "sync":
		_sync_build()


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


func _count_pass(p: String) -> int:
	var n := 0
	for e in entries:
		if e.pass_ == p:
			n += 1
	return n


func _make_entries() -> void:
	var req := _opt("gardens-pieces")
	for s in req.split(",", false):
		only[s.strip_edges()] = true
	var all := _opt("gardens-detail-all") == "1" or mode == "sync"
	var known := {}
	var rail := Plan.railway()
	# --gardens-detail-skip=ID,ID: leave these pieces or light units out (the lit-share measure
	# renders the same view with and without a light unit)
	var skip := {}
	for s in _opt("gardens-detail-skip").split(",", false):
		skip[s.strip_edges()] = true
	for p in Plan.pieces():
		var id := String(p.get("id", ""))
		known[id] = true
		if not only.is_empty() and not only.has(id):
			continue
		if bool(p.get("railway", false)) and not rail:
			continue
		if skip.has(id):
			continue
		entries.append(_entry(id, "full", p, all or not only.is_empty()))
	for u in Plan.light_units():
		var cover := false
		for pid in u.get("pieces", []):
			if only.is_empty() or only.has(String(pid)):
				cover = true
		if cover and not skip.has(String(u.get("id", ""))):
			entries.append(_entry(String(u.get("id", "")), "light", u, true))
	for id in only:
		if not known.has(id):
			print("[gardens] detail: warning: piece %s is not in the data's game.pieces" % id)


func _entry(id: String, pass_: String, p: Dictionary, explicit: bool) -> Entry:
	var e := Entry.new()
	e.id = id
	e.pass_ = pass_
	e.piece = p
	e.explicit = explicit
	var bb = p.get("aabb", [])
	if bb is Array and bb.size() >= 6:
		e.box = AABB(Vector3(float(bb[0]), float(bb[1]), float(bb[2])), Vector3(float(bb[3]) - float(bb[0]), float(bb[4]) - float(bb[1]), float(bb[5]) - float(bb[2])))
	return e


# -------------------------------------------------------------------------------------------
# jobs

func _start(e: Entry) -> void:
	var ctx := Jobs.Ctx.new()
	ctx.tone = tone
	ctx.opts = opts
	ctx.only = only
	ctx.debug = debug
	var st: Array[Callable] = Pieces.steps(e.piece, e.pass_, ctx)
	var job := Jobs.Job.new()
	job.id = e.id
	job.pass_ = e.pass_
	job.ctx = ctx
	job.est_verts = int(e.piece.get("est_verts", 0))
	e.job = job
	e.task = Jobs.start(job, st, mats)
	e.state = RUNNING
	running.append(e)
	_changed = true


## Poll the running tasks; a finished one is released (wait once) and waits for attach.
func _poll() -> void:
	for e in running.duplicate():
		if WorkerThreadPool.is_task_completed(e.task):
			WorkerThreadPool.wait_for_task_completion(e.task)
			running.erase(e)
			e.task = -1
			if e.job.cancelled or e.job.cancel:
				e.state = IDLE
				e.job = null
				continue
			e.state = READY
			ready_q.append(e)
			_changed = true


## Cancel every running job and wait for it (each stops before its next step).
func _cancel_all() -> int:
	var n := running.size()
	for e in running:
		e.job.cancel = true
	for e in running:
		WorkerThreadPool.wait_for_task_completion(e.task)
		e.task = -1
		e.state = IDLE
		e.job = null
	running.clear()
	return n


func _exit_tree() -> void:
	_cancel_all()
	if _warm_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -1


# -------------------------------------------------------------------------------------------
# attach (main thread)

func _begin_attach(e: Entry) -> void:
	e.state = ATTACHING
	e.attach_us = 0
	e.plants = 0
	e.parts = [["meshes"]]
	for i in e.job.flora.size():
		e.parts.append(["flora", i])
	for i in e.job.halos.size():
		e.parts.append(["halo", i])
	if not e.job.blockers.is_empty():
		e.parts.append(["blockers"])
	e.parts.append(["done"])
	current = e


## Attach parts of the current entry until budget_us is spent (at least one part).
func _attach_some(budget_us: int) -> void:
	var t0 := Time.get_ticks_usec()
	while current != null:
		var e: Entry = current
		var kind := String(e.parts[0][0])
		if mode == "background" and (kind == "flora" or kind == "halo") and not _flora_bg_ready():
			return   # plant rows wait for flora's warm task (a frame or a few)
		var part: Array = e.parts.pop_front()
		var t1 := Time.get_ticks_usec()
		_attach_part(e, part)
		e.attach_us += Time.get_ticks_usec() - t1
		if e.parts.is_empty():
			current = null
		if budget_us >= 0 and Time.get_ticks_usec() - t0 >= budget_us:
			return


func _attach_part(e: Entry, part: Array) -> void:
	var job = e.job
	match String(part[0]):
		"meshes":
			e.node = Jobs.attach(self, job, mats, RANGES, twin_mat)
			e.bytes = job.bytes
			e.verts = job.verts
		"flora":
			var f: Array = job.flora[int(part[1])]
			e.plants += _flora(e.node, f[0], String(f[1]), f[2], e)
		"halo":
			var h: Array = job.halos[int(part[1])]
			_flora(e.node, "halo", String(h[0]), h[1], e)
		"blockers":
			_blockers(e.node, job.blockers)
		"done":
			_finish(e)


## Background mode: ask the resource loader's threads for every kit and flora.gd; returns the
## paths requested. Known: scripts loaded off the main thread leave "2 ObjectDB instances leaked
## at exit" (plain load() in a worker task left 5; loading on the main thread none, but a 448 ms
## frame). Only at exit; open (M2 composer, 10 December).
func _request_loads() -> Array:
	var out := []
	for p in Pieces.kit_paths() + [FLORA_PATH]:
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p, "", false) == OK:
			out.append(p)
	return out


## True while a requested script is still loading; takes each finished one (held in _loaded).
## Once all are in, flora's warm task starts in a worker.
func _loads_pending() -> bool:
	while not _load_requested.is_empty():
		var p: String = _load_requested[0]
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
		_load_requested.pop_front()
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_loaded.append(ResourceLoader.load_threaded_get(p))
		if _load_requested.is_empty():
			print("[gardens] detail: kits and flora loaded in the background, %d ms since engine start" % Time.get_ticks_msec())
			_flora_bg_ready()
	return false


## Background mode: flora is loaded (from the loader's cache) and warm() runs once in a worker;
## true when it has finished. Nothing reads flora's caches while the task runs.
func _flora_bg_ready() -> bool:
	if _flora_warm:
		return true
	if not _load_requested.is_empty():
		return false
	if _warm_task < 0:
		if flora_scr == null and ResourceLoader.exists(FLORA_PATH):
			flora_scr = load(FLORA_PATH)
			if flora_scr is GDScript:
				for m in flora_scr.get_script_method_list():
					flora_fn[String(m["name"])] = true
		if not (flora_scr is GDScript) or not flora_fn.has("warm"):
			_flora_warm = true
			return true
		var s = flora_scr
		var k := tone
		_warm_t0 = Time.get_ticks_usec()
		_warm_task = WorkerThreadPool.add_task(func() -> void: s.call("warm", k))
		return false
	if not WorkerThreadPool.is_task_completed(_warm_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_warm_task)
	_warm_task = -1
	_flora_warm = true
	print("[gardens] detail: flora warmed in a worker in %.1f ms" % ((Time.get_ticks_usec() - _warm_t0) / 1000.0))
	return true


## Load gardens/flora.gd and warm its meshes for this tone, once.
func _flora_ready() -> void:
	if flora_scr != null or not ResourceLoader.exists(FLORA_PATH):
		return
	var t0 := Time.get_ticks_usec()
	flora_scr = load(FLORA_PATH)
	if not (flora_scr is GDScript):
		return
	for m in flora_scr.get_script_method_list():
		flora_fn[String(m["name"])] = true
	var t1 := Time.get_ticks_usec()
	if flora_fn.has("warm"):
		flora_scr.call("warm", tone)
	print("[gardens] detail: flora loaded in %.1f ms, warmed in %.1f ms" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])


## Flora rows through flora.nodes(parent, kind, rows, opts); returns the instances attached.
func _flora(parent: Node3D, kind, rk: String, rows, e: Entry) -> int:
	_flora_ready()
	if not flora_fn.has("nodes"):
		if not e.job.notes.has("flora rows dropped: flora.gd has no nodes()"):
			e.job.notes.append("flora rows dropped: flora.gd has no nodes()")
		return 0
	var before := parent.get_child_count()
	var end := float(RANGES.get(rk, 0.0))
	flora_scr.call("nodes", parent, kind, rows, {"tone": tone, "range_end": end, "range_margin": end * 0.1})
	var n := 0
	for i in range(before, parent.get_child_count()):
		for mmi in _multimeshes(parent.get_child(i)):
			if end > 0.0 and mmi.visibility_range_end <= 0.0:
				Jobs._range(mmi, end)
			var mm: MultiMesh = mmi.multimesh
			if mm != null:
				var cnt: int = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
				n += cnt
				var stride: int = 48 + (16 if mm.use_colors else 0) + (16 if mm.use_custom_data else 0)
				e.bytes += mm.instance_count * stride
	return n


func _multimeshes(n: Node) -> Array:
	var out := []
	if n is MultiMeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_multimeshes(c))
	return out


## Furniture blockers ({"f", "a", "r", "y"} in the face frame) as box colliders on layer 1.
func _blockers(parent: Node3D, list: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "detail_blockers"
	for bl in list:
		var f := String(bl.get("f", "S"))
		var a: Array = bl.get("a", [0.0, 0.0])
		var r: Array = bl.get("r", [0.0, 0.0])
		var y: Array = bl.get("y", [0.0, 0.0])
		var am := (float(a[0]) + float(a[1])) * 0.5
		var rm := (float(r[0]) + float(r[1])) * 0.5
		var ym := (float(y[0]) + float(y[1])) * 0.5
		var ax := Plan.P(f, 1.0, 0.0, 0.0)
		var rx := Plan.P(f, 0.0, 1.0, 0.0)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(absf(float(a[1]) - float(a[0])), absf(float(y[1]) - float(y[0])), absf(float(r[1]) - float(r[0])))
		cs.shape = sh
		cs.transform = Transform3D(Basis(ax, Vector3.UP, rx), Plan.P(f, am, rm, ym))
		body.add_child(cs)
	parent.add_child(body)


func _finish(e: Entry) -> void:
	var job = e.job
	e.state = ATTACHED
	_worker_us += job.build_us + job.mesh_us
	if e.pass_ == "full":
		spots[e.id] = job.spots
	if get_parent() != null and get_parent().has_signal("piece_attached"):
		get_parent().emit_signal("piece_attached", e.id, e.pass_, e.node, job.spots)
	var waited := float(job.t_start - job.t_queued) / 1000.0
	print("[gardens] piece %s pass %s: %d verts, %d plants, worker %.1f ms, attach %.1f ms (build %.1f, meshes %.1f; %d steps, worst %.1f ms, %d over 10 ms; %.2f MB; started %.0f ms after queued; %.0f m away%s)" % [
		e.id, e.pass_, job.verts, e.plants, (job.build_us + job.mesh_us) / 1000.0, e.attach_us / 1000.0,
		job.build_us / 1000.0, job.mesh_us / 1000.0, job.steps_done, job.worst_step_us / 1000.0, job.long_steps,
		e.bytes / 1048576.0, waited, e.d, "" if job.err == "" else "; " + job.err])
	for n in job.notes:
		print("[gardens] piece %s pass %s: note: %s" % [e.id, e.pass_, n])
	# the job's buffers are in the meshes now; drop the rest
	job.meshes = []
	job.flora = []
	job.halos = []
	job.ctx = null
	_changed = true


# -------------------------------------------------------------------------------------------
# the queue

func _camera_local() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return Vector3.ZERO
	return global_transform.affine_inverse() * cam.global_position


func _distances() -> void:
	var c := _camera_local()
	for e in entries:
		var b: AABB = e.box
		var q := Vector3(clampf(c.x, b.position.x, b.end.x), clampf(c.y, b.position.y, b.end.y), clampf(c.z, b.position.z, b.end.z))
		e.d = c.distance_to(q)


## Entries the rules want built now, in order: FULL near, LIGHT, FULL far (each nearest first).
func _wanted() -> Array:
	var a := []
	var l := []
	var f := []
	for e in entries:
		if e.pass_ == "light":
			l.append(e)
		elif e.d < NEAR_FULL:
			a.append(e)
		elif e.d < FAR_FULL or e.explicit:
			f.append(e)
	var by_d := func(x, y): return x.d < y.d
	a.sort_custom(by_d)
	l.sort_custom(by_d)
	f.sort_custom(by_d)
	return a + l + f


## Start jobs from the order of the last tick while fewer than MAX_RUNNING run (every frame).
func _fill() -> void:
	for e in _order:
		if running.size() >= MAX_RUNNING:
			return
		if e.state != IDLE:
			continue
		if e.pass_ == "full":
			_make_room(int(e.piece.get("est_verts", 0)))
		_start(e)


## Free the FULL node of the farthest piece beyond FREE_BEYOND while the next FULL job would
## break the vertex or memory row.
func _make_room(est: int) -> void:
	while true:
		var v := 0
		var mb := 0.0
		for e in entries:
			if e.state == ATTACHED:
				v += e.verts
				mb += e.bytes / 1048576.0
		if v + est <= VERT_BUDGET and mb <= MB_BUDGET:
			return
		var far: Entry = null
		for e in entries:
			if e.state == ATTACHED and e.pass_ == "full" and e.d > FREE_BEYOND and (far == null or e.d > far.d):
				far = e
		if far == null:
			if not _budget_said:
				_budget_said = true
				print("[gardens] detail: warning: %d verts and %.1f MB resident, nothing beyond %.0f m to free" % [v, mb, FREE_BEYOND])
			return
		print("[gardens] detail: freed %s (%.0f m away, %d verts) for the budget" % [far.id, far.d, far.verts])
		far.node.queue_free()
		far.node = null
		far.state = IDLE
		spots.erase(far.id)
		_changed = true


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_frames += 1
	if not started:
		started = true
		print("[gardens] detail: first frame at %d ms since engine start" % Time.get_ticks_msec())
		_distances()
		_order = _wanted()
	var tp := Time.get_ticks_usec()
	_poll()
	tp = _phase("poll", tp)
	if _watch:
		_watch_files(delta)
	tp = _phase("watch", tp)
	_tick += delta
	if _tick >= TICK_S:
		_tick = 0.0
		_distances()
		_order = _wanted()
	tp = _phase("queue", tp)
	if _drain_ms < 0 and running.size() < MAX_RUNNING and not _loads_pending():
		_fill()
	tp = _phase("start", tp)
	if current == null and not ready_q.is_empty():
		_begin_attach(ready_q.pop_front())
	if current != null:
		_attach_some(ATTACH_US)
	tp = _phase("attach", tp)
	_check_done()
	var w := Time.get_ticks_usec() - t0
	_frame_max_us = maxi(_frame_max_us, w)
	_frame_max_all_us = maxi(_frame_max_all_us, w)
	_stats_t += delta
	if _stats_t >= STATS_S:
		_stats_t = 0.0
		if _changed:
			_changed = false
			_stats()
		_frame_max_us = 0
		_phase_max = {}
	if _done_frame >= 0 and _frames - _done_frame == FRAMES_AFTER:
		_render_info()


## Keep the worst time of one phase in this stats window; returns now.
func _phase(key: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	_phase_max[key] = maxi(int(_phase_max.get(key, 0)), now - since)
	return now


func _check_done() -> void:
	if all_done or not running.is_empty() or not ready_q.is_empty() or current != null:
		return
	for e in _wanted():
		if e.state != ATTACHED:
			return
	all_done = true
	_done_frame = _frames
	_stats()
	print("[gardens] detail: all requested pieces attached (%d jobs, worker %.0f ms in all, %.0f ms since engine start, actor frame max %.1f ms over the whole build)" % [
		_count_state(ATTACHED), _worker_us / 1000.0, float(Time.get_ticks_msec()), _frame_max_all_us / 1000.0])


func _count_state(s: int, p: String = "") -> int:
	var n := 0
	for e in entries:
		if e.state == s and (p == "" or e.pass_ == p):
			n += 1
	return n


func _stats() -> void:
	var v := 0
	var pl := 0
	var by := 0
	for e in entries:
		if e.state == ATTACHED:
			v += e.verts
			pl += e.plants
			by += e.bytes
	print("[gardens] detail: %d light / %d full of %d, %d verts, %d plants, actor frame max %.1f ms, MB %.1f (running %d, waiting %d; worst ms per phase %s)" % [
		_count_state(ATTACHED, "light"), _count_state(ATTACHED, "full"), entries.size(), v, pl,
		_frame_max_us / 1000.0, by / 1048576.0, running.size(), ready_q.size(), _phases()])


func _phases() -> String:
	var parts := PackedStringArray()
	for k in _phase_max:
		parts.append("%s %.1f" % [k, _phase_max[k] / 1000.0])
	return ", ".join(parts)


func _render_info() -> void:
	var vp := get_viewport()
	print("[gardens] detail: frame info: %d primitives, %d draw calls, %d objects; video mem %.0f MB" % [
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


# -------------------------------------------------------------------------------------------
# sync mode

func _sync_build() -> void:
	var t0 := Time.get_ticks_usec()
	for e in entries:
		_start(e)
	# _poll() releases each task once it is complete (a task id may be waited for only once)
	while not running.is_empty():
		_poll()
		if not running.is_empty():
			OS.delay_usec(200)
	var t1 := Time.get_ticks_usec()
	while not ready_q.is_empty():
		_begin_attach(ready_q.pop_front())
		_attach_some(-1)
	started = true
	print("[gardens] detail: sync build: workers %.0f ms, attach %.0f ms" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])
	_check_done()


# -------------------------------------------------------------------------------------------
# live update: drain the workers while scripts may be recompiled under them

func _watch_files(delta: float) -> void:
	_relist_t -= delta
	if _relist_t <= 0.0:
		_relist_t = RELIST_S
		var now_files := {}
		_collect(WATCH_ROOT, now_files)
		for f in now_files:
			if not _files.has(f):
				_files[f] = now_files[f]
	_watch_t += delta
	if _watch_t < WATCH_S:
		return
	_watch_t = 0.0
	var changed := false
	for f in _files:
		var mt := int(FileAccess.get_modified_time(f))
		if mt != int(_files[f]):
			_files[f] = mt
			changed = true
	var now := Time.get_ticks_msec()
	if changed:
		if _drain_ms < 0:
			var n := _cancel_all()
			print("[gardens] detail: a script changed: %d jobs cancelled, nothing queued until the rebuild" % n)
		_drain_ms = now
	elif _drain_ms >= 0 and now - _drain_ms >= RESUME_MS:
		_drain_ms = -1
		print("[gardens] detail: no rebuild came, going on")


func _collect(dir: String, out: Dictionary) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			var p := dir + "/" + f
			out[p] = int(FileAccess.get_modified_time(p))
	for sub in d.get_directories():
		if NO_SCRIPT_DIRS.has(sub) or sub.begins_with("."):
			continue
		_collect(dir + "/" + sub, out)


# -------------------------------------------------------------------------------------------
# inside check

## The magenta back-face material of tower/regions/env.gd _inside_check (copied).
static func _twin_material() -> Material:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nvoid vertex() { POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z -= 2e-6 * POSITION.w; }\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat
