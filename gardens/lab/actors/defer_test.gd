extends Node3D
## LAB TEST actor (scene gardens_lab): builds the test pieces of region "defer" AFTER the start,
## by --defer-mode (see gardens/lab/regions/defer.gd): slice (main thread, a budget per frame),
## thread / threadmesh (worker threads), cache (user:// meshes, else threads and save). In every
## mode it measures the frames (interval, main-thread work in this actor) and, 30 frames after the
## last piece, the rendered primitives and draw calls. Lines start with "[defer]".
## Extra args: --defer-budget=MS (slice, default 4), --defer-threads=N (default 2),
## --defer-mm=1 (a MultiMesh of 20,000 cards in 4 chunks; with mode vis they get a range too).

const Defer = preload("res://gardens/lab/regions/defer.gd")
const Chunks = preload("res://gardens/chunks.gd")
const Plan = preload("res://gardens/plan.gd")

var mats: Dictionary = {}
var mode := ""
var pieces: Array = []
var next := 0                   ## next piece to start (thread) or to build (slice)
var jobs: Array = []            ## running worker jobs
var ready_jobs: Array = []      ## finished jobs waiting to be attached (one per frame)
var attached := 0
var budget_us := 4000
var threads := 2
var cache_key := ""
# slice state
var sb = null
var step := 0
# stats
var t_setup := 0
var t_last := 0
var frames := 0
var max_interval := 0
var max_work := 0
var sum_work := 0
var hitches: Array = []         ## per piece: main-thread us spent attaching it (and making its mesh)
var thread_build_us := 0
var thread_mesh_us := 0
var verts := 0
var saved_bytes := 0
var save_us := 0
var done_frame := -1
var reported := false


func setup(world, _opts: Dictionary) -> void:
	mats = world.mats
	mode = Defer.mode()
	if mode == "off":
		set_process(false)
		return
	budget_us = int(float(Defer.arg("defer-budget", "4")) * 1000.0)
	threads = int(Defer.arg("defer-threads", "2"))
	t_setup = Time.get_ticks_usec()
	print("[defer] actor setup: mode %s, %d ms since engine start" % [mode, Time.get_ticks_msec()])
	if Defer.arg("defer-mm", "0") == "1":
		_multimesh(250.0 if mode == "vis" else 0.0)
	if mode in ["base", "vis"]:
		done_frame = 0
		return
	pieces = Defer.pieces()
	if mode == "cache":
		cache_key = Chunks.cache_key(PackedStringArray([
			"res://gardens/lab/regions/defer.gd", "res://gardens/chunks.gd"]), "scale=" + Defer.arg("defer-scale", "1"))
		Chunks.cache_prune(cache_key)
		var t0 := Time.get_ticks_usec()
		var hit := 0
		var hit_verts := 0
		var rest := []
		for p in pieces:
			var t1 := Time.get_ticks_usec()
			var meshes := Chunks.cache_load(cache_key, p["name"])
			if meshes.is_empty():
				rest.append(p)
				continue
			var t2 := Time.get_ticks_usec()
			Chunks.attach(self, p["name"], meshes, mats)
			var v := 0
			for m in meshes:
				v += (m[1] as ArrayMesh).surface_get_array_len(0)
			hit_verts += v
			hit += 1
			attached += 1
			print("[defer] cache load %s: %d verts, load %.1f ms, attach %.1f ms" % [p["name"], v, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])
		var dt := Time.get_ticks_usec() - t0
		print("[defer] cache key %s: %d of %d pieces loaded, %d verts, %.0f ms (%.1f ms per 100,000 verts)" % [
			cache_key, hit, pieces.size(), hit_verts, dt / 1000.0, dt / 1000.0 / maxf(hit_verts / 100000.0, 0.001)])
		verts += hit_verts
		pieces = rest
		if pieces.is_empty():
			done_frame = 0


func _exit_tree() -> void:
	# a live rebuild frees this node: never leave a worker writing into a freed job
	for j in jobs:
		Chunks.finish(j)
	jobs.clear()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if t_last > 0 and done_frame < 0:
		max_interval = maxi(max_interval, now - t_last)
	t_last = now
	frames += 1
	if done_frame < 0:
		match mode:
			"slice":
				_slice()
			"thread", "threadmesh", "cache":
				_threads()
		var w := Time.get_ticks_usec() - now
		max_work = maxi(max_work, w)
		sum_work += w
		if done_frame >= 0:
			_report_build()
	elif not reported and frames - done_frame >= 30:
		reported = true
		_report_frame()


func _slice() -> void:
	var t0 := Time.get_ticks_usec()
	while next < pieces.size():
		var p: Dictionary = pieces[next]
		if sb == null:
			sb = Chunks.new_builder(mats, p["name"])
			step = 0
		var steps: Array = p["steps"]
		while step < steps.size() and Time.get_ticks_usec() - t0 < budget_us:
			Chunks.run_steps(sb, steps, step, step + 1)
			step += 1
		if step < steps.size():
			return
		# piece finished: make its meshes and attach them (this frame's hitch)
		var t1 := Time.get_ticks_usec()
		verts += sb.surf.size()
		Chunks.attach(self, p["name"], Chunks.to_meshes(sb), mats)
		hitches.append([p["name"], Time.get_ticks_usec() - t1])
		sb = null
		next += 1
		attached += 1
		return
	done_frame = frames


func _threads() -> void:
	# collect finished jobs
	for j in jobs.duplicate():
		if Chunks.done(j):
			Chunks.finish(j)
			jobs.erase(j)
			ready_jobs.append(j)
	# start new ones
	while jobs.size() < threads and next < pieces.size():
		var p: Dictionary = pieces[next]
		jobs.append(Chunks.start_job(p["name"], p["steps"], mats, mode != "thread"))
		next += 1
	# attach one finished piece per frame
	if not ready_jobs.is_empty():
		var j: Dictionary = ready_jobs.pop_front()
		var t1 := Time.get_ticks_usec()
		var meshes: Array = j["meshes"] if j.has("meshes") else Chunks.to_meshes(j["b"])
		var t2 := Time.get_ticks_usec()
		Chunks.attach(self, j["name"], meshes, mats)
		var t3 := Time.get_ticks_usec()
		hitches.append([j["name"], t3 - t1, t2 - t1])
		verts += int(j["verts"])
		thread_build_us += int(j["build_us"])
		thread_mesh_us += int(j.get("mesh_us", 0))
		attached += 1
		if mode == "cache":
			saved_bytes += Chunks.cache_save(cache_key, j["name"], meshes)
			save_us += Time.get_ticks_usec() - t3
	if next >= pieces.size() and jobs.is_empty() and ready_jobs.is_empty():
		done_frame = frames


func _report_build() -> void:
	var total_ms := (Time.get_ticks_usec() - t_setup) / 1000.0
	print("[defer] done: mode %s, %d pieces, %d verts, %.0f ms from actor setup to the last piece, %d frames" % [
		mode, attached, verts, total_ms, frames])
	print("[defer] frames while building: longest interval %.1f ms, longest main-thread work in one frame %.1f ms, main-thread work in all %.0f ms" % [
		max_interval / 1000.0, max_work / 1000.0, sum_work / 1000.0])
	if mode in ["thread", "threadmesh", "cache"] and thread_build_us > 0:
		print("[defer] worker time: build %.0f ms, to_mesh %.0f ms (sum over pieces, %d threads)" % [
			thread_build_us / 1000.0, thread_mesh_us / 1000.0, threads])
	var hs := []
	var worst := 0
	for h in hitches:
		worst = maxi(worst, int(h[1]))
		hs.append("%s %.1f" % [h[0], h[1] / 1000.0])
	if not hitches.is_empty():
		print("[defer] main-thread ms per attached piece (mesh + attach), worst %.1f: %s" % [worst / 1000.0, ", ".join(hs)])
	if mode == "cache" and saved_bytes > 0:
		print("[defer] cache saved: %d bytes (%.1f MB), %.0f ms, %.1f bytes per vertex" % [
			saved_bytes, saved_bytes / 1048576.0, save_us / 1000.0, float(saved_bytes) / maxf(verts, 1)])


func _report_frame() -> void:
	var vp := get_viewport()
	var prims := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var calls := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var objs := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
	print("[defer] frame %d (mode %s): %d primitives, %d draw calls, %d objects; video mem %.0f MB, static mem %.0f MB" % [
		frames, mode, prims, calls, objs,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])


## 20,000 crossed cards (a stand-in plant) in 4 MultiMesh chunks of 5,000, at increasing depth.
func _multimesh(vis_end: float) -> void:
	var t0 := Time.get_ticks_usec()
	var g := Chunks.GeoBuffer.new()
	var b := Chunks.new_builder(mats, "card")
	b.target = g
	b.quad(Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0), Vector3(0.6, 2.4, 0), Vector3(-0.6, 2.4, 0), Plan.LEAF_MID, Vector3(0, 0, 1))
	b.quad(Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0), Vector3(0.6, 2.4, 0), Vector3(-0.6, 2.4, 0), Plan.LEAF_MID, Vector3(0, 0, -1))
	b.quad(Vector3(0, 0, -0.6), Vector3(0, 0, 0.6), Vector3(0, 2.4, 0.6), Vector3(0, 2.4, -0.6), Plan.LEAF_SHADOW, Vector3(1, 0, 0))
	b.quad(Vector3(0, 0, -0.6), Vector3(0, 0, 0.6), Vector3(0, 2.4, 0.6), Vector3(0, 2.4, -0.6), Plan.LEAF_SHADOW, Vector3(-1, 0, 0))
	var mesh := g.to_mesh()
	var y0 := Plan.base_y()
	for c in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 5000
		var cz := -(60.0 + 160.0 * c)
		for i in 5000:
			var h := hash(Vector2i(c, i))
			var x := -280.0 + float(h % 5600) * 0.1
			var z := cz - float((h >> 13) % 600) * 0.1
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(h % 628) * 0.01), Vector3(x, y0, z)))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "cards_%d" % c
		mmi.multimesh = mm
		mmi.material_override = mats["surface"]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if vis_end > 0.0:
			mmi.visibility_range_end = vis_end
		add_child(mmi)
	print("[defer] multimesh: 20,000 cards (4 chunks of 5,000, 8 triangles each) in %.1f ms, range %s" % [
		(Time.get_ticks_usec() - t0) / 1000.0, str(vis_end) if vis_end > 0.0 else "none"])
