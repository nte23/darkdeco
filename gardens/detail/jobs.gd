extends RefCounted
## THE GARDENS' detail jobs: one piece (or one light unit) of detail built in a worker thread.
## Statics only:   const Jobs = preload("res://gardens/detail/jobs.gd")
## Design: gardens/DESIGN.md sections 3.2 and 3.3. Replaces the lab's gardens/chunks.gd and fixes
## what check_defer.md found in it: no shared Dictionary between the threads (a worker writes only
## its own Job, the actor keeps the task ids), a cancel flag checked before every step (so leaving
## the tree never waits for a whole piece), and a lean vertex format (no UV, CUSTOM0, CUSTOM1 on
## opaque detail: 28 instead of about 75 bytes per vertex). No disk cache.
##
## THE CALLING CONVENTION (what a kit builder writes against)
##   detail/pieces.gd steps(piece, pass_, ctx) runs on the MAIN thread. It fills the Ctx and
##   returns an Array[Callable]; each step is func(b: Builder) -> void and captures the ctx and the
##   kit script it calls. start() runs the steps in order in a worker thread, into a detached
##   Builder (no node), then turns the buffers into meshes there. Nothing a step does may touch a
##   node, commit, solid_box, place_kit.gd, person_rig.gd, flora's static caches, a cached Plan
##   static, or Builder.fogged / unfog / fog_amount (DESIGN rule 0). The *_d(data, ...) forms of
##   gardens/plan.gd, press/letters.gd, flora.rows() and the kits are allowed.
##   A step should take at most STEP_US (10 ms); every Job counts the steps that take longer.
##
## PASSES (pass_): "full" (one job per piece: b is the MID range, visible to 900 m; ctx.near is a
## second Builder for the NEAR range, visible to 350 m) and "light" (one job per light unit: lit
## windows, merged shop glow, hall panes; no visibility end). See RANGES in detail/actor.gd.
##
## class Job (RefCounted). The worker writes only these fields; the main thread reads them only
## after WorkerThreadPool.is_task_completed(task) (the task id lives in the actor, not here).
##   id: String          piece or light unit id ("S2_0", "HALL_A", "LIGHT_S2")
##   pass_: String       "full" or "light"
##   cancel: bool        set by the MAIN thread; the worker checks it before every step
##   ctx: Ctx            the job's context (filled on the main thread, then owned by the worker)
##   meshes: Array       [[node name, ArrayMesh, material (key String or Material), range key
##                        "mid" | "near" | "light", opaque bool], ...], one per non-empty buffer
##   flora: Array        ctx.flora when the steps ended (see Ctx)
##   halos: Array        ctx.halos
##   blockers: Array     ctx.blockers
##   spots: Array        ctx.spots
##   notes: Array        ctx.notes (Strings the actor prints after attach)
##   verts: int          vertices in all buffers of both builders
##   build_us: int       worker time in the steps
##   mesh_us: int        worker time turning buffers into meshes
##   err: String         "" or why the job stopped ("cancelled", "step N is not valid")
##   cancelled: bool     the worker saw cancel and stopped
##   steps_total, steps_done: int
##   worst_step_us: int  the longest step
##   long_steps: int     steps over STEP_US
##   t_queued, t_start, t_done: int (usec, Time.get_ticks_usec)
##   est_verts: int      the data's estimate (pieces[].est_verts), for the budget check
##   bytes: int          video memory of the meshes, set by attach() on the main thread
##
## class Ctx (RefCounted). Filled by pieces.gd on the main thread; inside the job only its own
## worker reads and writes it. Kits read the data fields and APPEND to the lists.
##   data: Dictionary    the plan (Plan.data()); read it only with Plan's *_d(data, ...) forms
##   piece: Dictionary   the piece being dressed (game.pieces item); in the LIGHT pass the step
##                       sets it to each covered piece in turn (use_piece)
##   pass_: String       "full" or "light"
##   unit: Dictionary    the light unit (game.light_units item) in the LIGHT pass, else {}
##   pieces: Array       the pieces this job covers: [piece] in FULL, the unit's requested pieces
##                       in LIGHT
##   face: String        "S", "W", "N", "E" of ctx.piece, "" when it has none
##   a_clip: Vector2     clip range of linear items (ledges, strips) along a for ctx.piece;
##                       -INF / INF where open (pieces[].a_clip null)
##   rng: RandomNumberGenerator  seeded with Plan.seed(piece id, pass_); rng_seed: int that seed
##   palette: Dictionary named colours (palette() in pieces.gd), toned ONCE per job by tone()
##                       before the first step; take colours from here or through c()
##   tone: float         the building's tone (1.0 stand-alone, the open world's install factor)
##   near: Builder       FULL pass: the near-range builder (rails, furniture, doors, small plants,
##                       vines); null in the LIGHT pass
##   flora: Array        [[kind, range key, rows], ...]: rows from flora.rows(kind, pos, h, opts);
##                       kind as flora.rows takes it; the actor gives each to flora.nodes()
##   halos: Array        [[range key, rows], ...]: rows from kit/light.gd halo_rows(); drawn by
##                       flora.nodes(parent, "halo", rows, opts)
##   blockers: Array     furniture blockers in the face frame: {"f": face, "a": [a0, a1],
##                       "r": [r0, r1], "y": [y0, y1]}; the actor makes box colliders (layer 1)
##   spots: Array        figure spots for actors/figures.gd: {"p": Vector3 (model coordinates),
##                       "yaw": float (radians), "kind": String ("stand", "sit", "lean" ...)}
##   notes: Array        Strings to print after attach (a kit's warning, a skipped item)
##   private: Dictionary ledge index -> true for every game.private_ledges index
##   only: Dictionary    requested piece ids (--gardens-pieces) -> true; empty = all
##   railway: bool       Plan.railway()
##   view_origin: Vector3  b.view_origin for this job: far out in front of the piece
##   debug: bool         --gardens-detail-debug=1
##   opts: Dictionary    the game arguments (read only)

const Builder = preload("res://scripts/builder.gd")
const GeoBuffer = preload("res://scripts/geo_buffer.gd")

const STEP_US := 10000   ## a step should take at most this long (10 ms)

## builder buffer field -> material key in world.mats -> node name part -> opaque (twinned by
## the inside check) -> format kind for lean_mesh
const BUFS := [
	["surf", "surface", "surf", true, "surf"],
	["win", "window", "win", true, "win"],
	["glowbuf", "glow", "glow", false, "glow"],
	["over", "overlay", "over", false, "over"],
]


class Job extends RefCounted:
	var id := ""
	var pass_ := ""
	var cancel := false
	var ctx: Ctx = null
	var meshes: Array = []
	var flora: Array = []
	var halos: Array = []
	var blockers: Array = []
	var spots: Array = []
	var notes: Array = []
	var verts := 0
	var build_us := 0
	var mesh_us := 0
	var err := ""
	var cancelled := false
	var steps_total := 0
	var steps_done := 0
	var worst_step_us := 0
	var long_steps := 0
	var t_queued := 0
	var t_start := 0
	var t_done := 0
	var est_verts := 0
	var bytes := 0


class Ctx extends RefCounted:
	const _Plan = preload("res://gardens/plan.gd")
	const _Builder = preload("res://scripts/builder.gd")
	var data: Dictionary = {}
	var piece: Dictionary = {}
	var pass_ := ""
	var unit: Dictionary = {}
	var pieces: Array = []
	var face := ""
	var a_clip := Vector2(-INF, INF)
	var rng: RandomNumberGenerator = null
	var rng_seed := 0
	var palette: Dictionary = {}
	var tone := 1.0
	var near = null                 ## Builder (FULL pass) or null
	var flora: Array = []
	var halos: Array = []
	var blockers: Array = []
	var spots: Array = []
	var notes: Array = []
	var private: Dictionary = {}
	var only: Dictionary = {}
	var railway := false
	var view_origin := Vector3(0.0, 0.0, 10000.0)
	var debug := false
	var opts: Dictionary = {}
	var _toned: Dictionary = {}     ## colour -> toned colour, this job's memo for c()

	## A colour toned like the palette (for a kit's own constants). Memoised per job.
	func c(col) -> Color:
		var k: Color = _Builder.C(col)
		if is_equal_approx(tone, 1.0):
			return k
		if not _toned.has(k):
			_toned[k] = toned(k, tone)
		return _toned[k]

	## The tone formula of openworld/lots/buildings/building.gd _tone (lines 204-215), copied:
	## dark colours x k in linear light, bright (luma) and warm (red over blue) ones kept.
	static func toned(c: Color, k: float) -> Color:
		if is_equal_approx(k, 1.0):
			return c
		var l := c.srgb_to_linear()
		var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
		var warm := smoothstep(0.006, 0.03, l.r - l.b)
		var f := lerpf(k, 1.0, maxf(smoothstep(0.06, 0.2, luma), warm))
		var o := Color(l.r * f, l.g * f, l.b * f).linear_to_srgb()
		return Color(o.r, o.g, o.b, c.a)

	## Make p the piece the next kit call dresses (face, clip range); the LIGHT pass steps call it.
	func use_piece(p: Dictionary) -> void:
		piece = p
		var f = p.get("face", null)
		face = "" if f == null else String(f)
		a_clip = clip_of(p)

	## The clip range [lo, hi] of piece p along a; -INF / INF where open.
	static func clip_of(p: Dictionary) -> Vector2:
		var c2 = p.get("a_clip", null)
		if not (c2 is Array) or c2.size() < 2:
			return Vector2(-INF, INF)
		return Vector2(-INF if c2[0] == null else float(c2[0]), INF if c2[1] == null else float(c2[1]))

	## [a0, a1] clipped to this piece; x >= y means nothing is left.
	func clip_a(a0: float, a1: float) -> Vector2:
		return Vector2(maxf(minf(a0, a1), a_clip.x), minf(maxf(a0, a1), a_clip.y))

	## A plan rect [x0, x1, z0, z1] on this piece's face clipped to its a range: the clipped rect,
	## or [] when nothing is left. Exact for the data's faces (their a and r run along x and z).
	func clip_rect(rect) -> Array:
		if face == "" or not (rect is Array) or rect.size() < 4:
			return rect if rect is Array else []
		var p0 := Vector2(float(rect[0]), float(rect[2]))
		var p1 := Vector2(float(rect[1]), float(rect[3]))
		var ar0: Vector2 = AR(p0)
		var ar1: Vector2 = AR(p1)
		var ca := clip_a(ar0.x, ar1.x)
		if ca.x >= ca.y:
			return []
		var r0 := minf(ar0.y, ar1.y)
		var r1 := maxf(ar0.y, ar1.y)
		var q0: Vector3 = P(ca.x, r0, 0.0)
		var q1: Vector3 = P(ca.y, r1, 0.0)
		return [minf(q0.x, q1.x), maxf(q0.x, q1.x), minf(q0.z, q1.z), maxf(q0.z, q1.z)]

	## The local point at (a, r) on this piece's face, height y (Plan.P_d on ctx.data).
	func P(a: float, r: float, y: float) -> Vector3:
		return _Plan.P_d(data, face, a, r, y)

	## (a, r) of a plan point (x, z) on this piece's face.
	func AR(q: Vector2) -> Vector2:
		return _Plan.AR_d(data, face, q)

	func is_private(ledge_index: int) -> bool:
		return private.has(ledge_index)

	func note(s: String) -> void:
		notes.append(s)

	## A stable name for a ledge (its index moves with every export): face, level and start of a.
	static func ledge_id(ledge: Dictionary) -> String:
		var a = ledge.get("a", [0.0, 0.0])
		return "%s%d@%d" % [String(ledge.get("face", "?")), int(ledge.get("m", -1)), roundi(float(a[0]) if a is Array and a.size() > 0 else 0.0)]


## Start a job in a worker thread: the steps run in order into a detached builder (mats only
## names the materials of custom buffers), then the buffers become lean meshes, all in the worker.
## Returns the WorkerThreadPool task id; the caller keeps it, polls is_task_completed and calls
## wait_for_task_completion once. The task holds the Job, the steps and the mats, never a node.
static func start(job: Job, steps: Array, mats: Dictionary) -> int:
	job.t_queued = Time.get_ticks_usec()
	job.steps_total = steps.size()
	var task := func() -> void:
		run(job, steps, mats)
	return WorkerThreadPool.add_task(task, false, "gardens detail %s %s" % [job.id, job.pass_])


## The worker side (also callable on the main thread). Writes only job and job.ctx.
static func run(job: Job, steps: Array, mats: Dictionary) -> void:
	job.t_start = Time.get_ticks_usec()
	var ctx := job.ctx
	var b := _builder(mats, ctx)
	var near: Builder = null
	if job.pass_ == "full":
		near = _builder(mats, ctx)
	ctx.near = near
	ctx.palette = tone(ctx.palette, ctx.tone)
	var i := 0
	for s in steps:
		if job.cancel:
			job.cancelled = true
			job.err = "cancelled"
			break
		var st: Callable = s
		if not st.is_valid():
			job.err = "step %d is not valid" % i
			i += 1
			continue
		var t0 := Time.get_ticks_usec()
		st.call(b)
		var dt := Time.get_ticks_usec() - t0
		job.worst_step_us = maxi(job.worst_step_us, dt)
		if dt > STEP_US:
			job.long_steps += 1
		job.steps_done += 1
		i += 1
	var t1 := Time.get_ticks_usec()
	job.build_us = t1 - job.t_start
	var out := []
	if not job.cancel:
		_meshes(b, "light" if job.pass_ == "light" else "mid", out)
		if near != null:
			_meshes(near, "near", out)
	job.meshes = out
	job.mesh_us = Time.get_ticks_usec() - t1
	job.verts = _count(b) + (_count(near) if near != null else 0)
	job.flora = ctx.flora
	job.halos = ctx.halos
	job.blockers = ctx.blockers
	job.spots = ctx.spots
	job.notes = ctx.notes
	ctx.near = null
	job.t_done = Time.get_ticks_usec()


static func _builder(mats: Dictionary, ctx: Ctx) -> Builder:
	var b := Builder.new(null, "detail", mats, {})
	b.light = 0.0
	b.view_origin = ctx.view_origin
	return b


static func _count(b: Builder) -> int:
	var n := b.surf.size() + b.win.size() + b.glowbuf.size() + b.over.size()
	for x in b._extra:
		n += (x[0] as GeoBuffer).size()
	return n


static func _meshes(b: Builder, rk: String, out: Array) -> void:
	for e in BUFS:
		var g: GeoBuffer = b.get(e[0])
		if g == null or g.is_empty():
			continue
		out.append(["detail_%s_%s" % [e[2], rk], lean_mesh(g, e[4]), e[1], rk, e[3]])
	var i := 0
	for x in b._extra:
		var g2: GeoBuffer = x[0]
		if not g2.is_empty():
			out.append(["detail_custom%d_%s" % [i, rk], g2.to_mesh(), x[1], rk, false])
		i += 1


## A buffer as an ArrayMesh with only the channels its shader reads (shaders/*.gdshader headers):
## "surf" vertex, normal, colour, UV2 (deco_surface); "glow" vertex, colour, UV, CUSTOM0
## (deco_glow); "over" vertex, colour, CUSTOM0 (deco_overlay); "win" the full format
## (deco_window reads UV, CUSTOM0 and CUSTOM1). Safe in a worker thread.
static func lean_mesh(g: GeoBuffer, kind: String = "surf") -> ArrayMesh:
	if g == null or g.is_empty():
		return null
	if kind == "win":
		return g.to_mesh()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = g.verts
	var fmt := 0
	match kind:
		"glow":
			arrays[Mesh.ARRAY_COLOR] = g.colors
			arrays[Mesh.ARRAY_TEX_UV] = g.uvs
			arrays[Mesh.ARRAY_CUSTOM0] = g.c0
			fmt = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		"over":
			arrays[Mesh.ARRAY_COLOR] = g.colors
			arrays[Mesh.ARRAY_CUSTOM0] = g.c0
			fmt = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		_:
			arrays[Mesh.ARRAY_NORMAL] = g.normals
			arrays[Mesh.ARRAY_COLOR] = g.colors
			arrays[Mesh.ARRAY_TEX_UV2] = g.uv2s
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	return m


## Video memory of a mesh's vertex data in bytes (the engine's own strides for its format).
static func mesh_bytes(m: Mesh) -> int:
	if m == null:
		return 0
	var n := 0
	for s in m.get_surface_count():
		var fmt: int = m.surface_get_format(s)
		var cnt: int = m.surface_get_array_len(s)
		var stride: int = RenderingServer.mesh_surface_get_format_vertex_stride(fmt, cnt) \
			+ RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt, cnt) \
			+ RenderingServer.mesh_surface_get_format_attribute_stride(fmt, cnt) \
			+ RenderingServer.mesh_surface_get_format_skin_stride(fmt, cnt)
		n += stride * cnt
	return n


## MAIN THREAD. A finished job's meshes under parent as one Node3D "detail_<id>_<pass>": one
## MeshInstance3D per mesh, named detail_* (never "surfaces", so the open world's collision copy
## and cam_collide.gd skip it), shadows off, visibility end ranges[range key] (0 = none) with a
## 10 % margin and no fade. twin_mat (the inside check's magenta cull_front material) gives every
## opaque mesh a twin named "inside_check". Sets job.bytes. Returns the node.
static func attach(parent: Node3D, job: Job, mats: Dictionary, ranges: Dictionary, twin_mat: Material = null) -> Node3D:
	var node := Node3D.new()
	node.name = "detail_%s_%s" % [job.id, job.pass_]
	var bytes := 0
	for e in job.meshes:
		var m: ArrayMesh = e[1]
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = String(e[0])
		mi.mesh = m
		var mk = e[2]
		mi.material_override = mats.get(mk) if mk is String else mk
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var end := float(ranges.get(String(e[3]), 0.0))
		_range(mi, end)
		node.add_child(mi)
		bytes += mesh_bytes(m)
		if twin_mat != null and bool(e[4]):
			var tw := MeshInstance3D.new()
			tw.name = "inside_check"
			tw.mesh = m
			tw.material_override = twin_mat
			tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_range(tw, end)
			mi.add_child(tw)
	job.bytes = bytes
	parent.add_child(node)
	return node


## Visibility end with a 10 % fade-free margin (dither would add noise, check_glass.md).
static func _range(gi: GeometryInstance3D, end: float) -> void:
	if end <= 0.0:
		return
	gi.visibility_range_end = end
	gi.visibility_range_end_margin = end * 0.1
	gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


## A palette (name -> Color) toned for the open world, as building.gd tones b.surf: dark colours
## x tone in linear light, bright and warm ones kept. Returns a new Dictionary. Pure.
static func tone(palette: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in palette:
		var v = palette[key]
		out[key] = tone_color(v, k) if v is Color else v
	return out


static func tone_color(c: Color, k: float) -> Color:
	return Ctx.toned(c, k)
