extends RefCounted
## PROTOTYPE: build THE GARDENS' detail in PIECES after the start, instead of all at once.
## Statics only:   const Chunks = preload("res://gardens/chunks.gd")
## Measured in the lab (scene gardens_lab, region defer, actor defer_test); report:
## C:/code/darkdeco/screenshots/gardens/_work/game/defer/DEFER.md
##
## A PIECE is one face, lap or hall of detail: a name, a centre, and a list of STEPS. A step is a
## Callable(b) -> void that draws a few ms of geometry with the normal builder calls (b.quad,
## GKit.box ...). Pieces are built into a DETACHED builder (root null: no node, no scene tree),
## so a piece can be built in slices on the main thread or whole in a worker thread.
##
## RULES for a step (it may run in a worker thread):
##   - only drawing calls that fill the builder's buffers (quad, tri, poly, loft, box, window, glow,
##     overlay_poly, custom_buffer); NO solid_box / solid_ramp / path / anchor / lights / commit
##     (they touch nodes or the shared registry); colliders belong in the region "nav" at start.
##   - no shared static state: openworld/gen/place_kit.gd stages into static arrays (_v, _n, _c,
##     _tri_cache) and is NOT safe in a thread; scripts/actors/person_rig.gd has a static cache.
##     builder.gd's only static (fog_params) is read-only here.
##   - deterministic (same input, same geometry): pieces are rebuilt and may be cached.
##
## The finished piece is attached on the MAIN thread (attach()): one MeshInstance3D per non-empty
## buffer, named "detail_surfaces", "detail_windows", ... NOT "surfaces", so the open world's
## collision service (openworld/speeder/collisions.gd) never copies it into a trimesh.

const Builder = preload("res://scripts/builder.gd")
const GeoBuffer = preload("res://scripts/geo_buffer.gd")

## buffer field of the builder -> material key in world.mats -> node name
const BUFS := [["surf", "surface", "detail_surfaces"], ["win", "window", "detail_windows"],
	["glowbuf", "glow", "detail_glows"], ["over", "overlay", "detail_overlays"]]

## The open world's tone (openworld/lots/buildings/building.gd _tone), copied: detail pieces are
## built after the install, so the building does not tone them. Keep in step with building.gd.
const TONE_LO := 0.06
const TONE_HI := 0.2
const WARM_LO := 0.006
const WARM_HI := 0.03


## A detached builder: buffers only, no node. light 0 so plan colours come out as given.
static func new_builder(mats: Dictionary, region: String) -> Builder:
	var b := Builder.new(null, region, mats, {})
	b.light = 0.0
	return b


## Run steps[i0 .. i1-1] of a piece into builder b. Safe in a worker thread if the steps are.
static func run_steps(b: Builder, steps: Array, i0: int = 0, i1: int = -1) -> void:
	if i1 < 0:
		i1 = steps.size()
	for i in range(i0, i1):
		(steps[i] as Callable).call(b)


## Pull dark surface colours down by tone (linear light), as building.gd does at install.
static func tone_colors(cols: PackedColorArray, tone: float) -> PackedColorArray:
	if is_equal_approx(tone, 1.0):
		return cols
	for i in cols.size():
		var c: Color = cols[i]
		var l := c.srgb_to_linear()
		var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
		var warm := smoothstep(WARM_LO, WARM_HI, l.r - l.b)
		var k := lerpf(tone, 1.0, maxf(smoothstep(TONE_LO, TONE_HI, luma), warm))
		var o := Color(l.r * k, l.g * k, l.b * k).linear_to_srgb()
		cols[i] = Color(o.r, o.g, o.b, c.a)
	return cols


## The builder's buffers as meshes: [[node name, ArrayMesh, material key], ...]. Calls
## GeoBuffer.to_mesh (ArrayMesh.add_surface_from_arrays); measured safe in a worker thread in
## Godot 4.7.2 (see DEFER.md), but the GPU upload still lands on the render thread.
static func to_meshes(b: Builder, tone: float = 1.0) -> Array:
	var out := []
	for e in BUFS:
		var g: GeoBuffer = b.get(e[0])
		if g == null or g.is_empty():
			continue
		if e[0] == "surf":
			g.colors = tone_colors(g.colors, tone)
		out.append([e[2], g.to_mesh(), e[1]])
	var i := 0
	for x in b._extra:
		var g2: GeoBuffer = x[0]
		if not g2.is_empty():
			out.append(["detail_custom_%d" % i, g2.to_mesh(), x[1]])
		i += 1
	return out


## MAIN THREAD: put a finished piece into the scene under parent, as one Node3D named name.
## vis_end > 0: the piece is not drawn past that distance (GeometryInstance3D visibility range,
## measured from the camera to the centre of each mesh's AABB), with vis_margin of fade-free
## hysteresis. Returns the piece node.
static func attach(parent: Node3D, name: String, meshes: Array, mats: Dictionary, vis_end: float = 0.0, vis_margin: float = 20.0) -> Node3D:
	var node := Node3D.new()
	node.name = name
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.name = String(m[0])
		mi.mesh = m[1]
		var mk = m[2]
		mi.material_override = mats.get(mk) if mk is String else mk
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if vis_end > 0.0:
			mi.visibility_range_end = vis_end
			mi.visibility_range_end_margin = vis_margin
		node.add_child(mi)
	parent.add_child(node)
	return node


## Start building a whole piece in a worker thread. Returns a job Dictionary; poll done(job) on
## the main thread, then take job["meshes"] (when with_mesh) or job["b"] and call finish(job).
## The job's own Dictionary is the only thing the thread writes; the main thread reads it only
## after the task is complete.
static func start_job(name: String, steps: Array, mats: Dictionary, with_mesh: bool, tone: float = 1.0) -> Dictionary:
	var job := {"name": name, "t_queued": Time.get_ticks_usec()}
	var work := func() -> void:
		var t0 := Time.get_ticks_usec()
		var b := new_builder(mats, name)
		run_steps(b, steps)
		job["verts"] = b.surf.size()
		job["build_us"] = Time.get_ticks_usec() - t0
		if with_mesh:
			var t1 := Time.get_ticks_usec()
			job["meshes"] = to_meshes(b, tone)
			job["mesh_us"] = Time.get_ticks_usec() - t1
		else:
			job["b"] = b
		job["t_done"] = Time.get_ticks_usec()
	job["task"] = WorkerThreadPool.add_task(work, false, "gardens piece " + name)
	return job


static func done(job: Dictionary) -> bool:
	return WorkerThreadPool.is_task_completed(int(job["task"]))


## Release the task id (must be called once per job, also when the job is thrown away).
static func finish(job: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(int(job["task"]))


# ---------------------------------------------------------------------------------------------
# Disk cache (user://). user:// is shared by every checkout of the project on this machine
# (same project name), so the key must change with the source: md5 of every script that shapes
# the geometry, plus anything else that does (layer stack, tone, base width ...).

const CACHE_ROOT := "user://gardens_cache"


## A cache key from the contents of the given res:// files plus an extra string.
static func cache_key(paths: PackedStringArray, extra: String = "") -> String:
	var s := extra
	for p in paths:
		s += "|" + p + ":" + FileAccess.get_md5(p)
	return s.md5_text().substr(0, 16)


static func cache_dir(key: String) -> String:
	return CACHE_ROOT + "/" + key


## Save one piece's meshes. Returns the bytes written (0 on failure).
static func cache_save(key: String, name: String, meshes: Array, compress: bool = false) -> int:
	var dir := cache_dir(key)
	DirAccess.make_dir_recursive_absolute(dir)
	var bytes := 0
	for m in meshes:
		var path := "%s/%s__%s__%s.res" % [dir, name, m[0], m[2]]
		var err := ResourceSaver.save(m[1], path, ResourceSaver.FLAG_COMPRESS if compress else 0)
		if err != OK:
			push_warning("[chunks] cache save failed %s err=%d" % [path, err])
			return 0
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			bytes += f.get_length()
	return bytes


## Load one piece's meshes, or [] if the piece is not in the cache.
static func cache_load(key: String, name: String) -> Array:
	var dir := cache_dir(key)
	var d := DirAccess.open(dir)
	if d == null:
		return []
	var out := []
	for f in d.get_files():
		if not f.begins_with(name + "__") or not f.ends_with(".res"):
			continue
		var parts := f.trim_suffix(".res").split("__")
		var mesh = ResourceLoader.load(dir + "/" + f, "", ResourceLoader.CACHE_MODE_IGNORE)
		if mesh is Mesh:
			out.append([parts[1], mesh, parts[2]])
	return out


## Delete every cache folder except the one for key (old keys pile up otherwise).
static func cache_prune(keep: String) -> void:
	var d := DirAccess.open(CACHE_ROOT)
	if d == null:
		return
	for sub in d.get_directories():
		if sub == keep:
			continue
		var dd := DirAccess.open(CACHE_ROOT + "/" + sub)
		if dd != null:
			for f in dd.get_files():
				dd.remove(f)
		d.remove(sub)
