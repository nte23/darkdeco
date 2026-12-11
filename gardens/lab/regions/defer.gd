extends RefCounted
## LAB TEST (scene gardens_lab): what deferred building costs and saves. Test pieces of plain
## coloured boxes (GKit.box through the real builder calls), 20 pieces of about 50,000 vertices and
## 5 of about 300,000 (x --defer-scale), on a field north of the origin at L2.
## Without --defer-mode nothing is built (other lab tests stay fast). Game args:
##   --defer-mode=base     everything built here at start, as today (the baseline)
##   --defer-mode=vis      as base, plus a visibility range on every piece (--defer-vis=M, default 250)
##   --defer-mode=slice    here only a cheap far shell; the actor defer_test builds the pieces in
##                         slices on the main thread (--defer-budget=MS per frame, default 4)
##   --defer-mode=thread   shell here; pieces built in worker threads, meshes made on the main thread
##   --defer-mode=threadmesh  as thread, the meshes (to_mesh) made in the worker thread too
##   --defer-mode=cache    shell here; pieces loaded from user:// if cached, else built in threads
##                         and saved
##   --defer-scale=K       vertex counts x K (default 1)
## Every timing line starts with "[defer]". Report: screenshots/gardens/_work/game/defer/DEFER.md.

const Plan = preload("res://gardens/plan.gd")
const GKit = preload("res://gardens/kit.gd")
const Chunks = preload("res://gardens/chunks.gd")

const SMALL_N := 20
const SMALL_VERTS := 50000
const BIG_N := 5
const BIG_VERTS := 300000
const BOX_VERTS := 30            ## GKit.box without the bottom face: 5 quads x 6 vertices
const ROW_BOXES := 48            ## one step = one row of boxes, 1,440 vertices


static func arg(key: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return def


static func mode() -> String:
	return arg("defer-mode", "off")


## The test pieces: [{name, centre (Vector3), half (m), steps (Array of Callable(b))}], small first.
static func pieces() -> Array:
	var k := float(arg("defer-scale", "1"))
	var y0 := Plan.base_y()
	var out := []
	for i in SMALL_N + BIG_N:
		var big := i >= SMALL_N
		var c: Vector3
		var half: float
		if big:
			var j := i - SMALL_N
			c = Vector3(-300.0 + 150.0 * j, y0, -620.0)
			half = 60.0
		else:
			c = Vector3(-240.0 + 120.0 * (i % 5), y0, -(80.0 + 110.0 * floorf(i / 5.0)))
			half = 30.0
		var nb := int(ceilf(float(BIG_VERTS if big else SMALL_VERTS) * k / BOX_VERTS))
		out.append({"name": "p%02d" % i, "centre": c, "half": half, "steps": _steps(i, c, half, nb)})
	return out


## Steps of one piece: a square field of nb small boxes, ROW_BOXES per step.
static func _steps(sd: int, c: Vector3, half: float, nb: int) -> Array:
	var side := int(ceilf(sqrt(float(nb))))
	var cell := 2.0 * half / side
	var steps := []
	var i0 := 0
	while i0 < nb:
		var i1 := mini(i0 + ROW_BOXES, nb)
		steps.append(_row.bind(sd, c, half, side, cell, i0, i1))
		i0 = i1
	return steps


static func _row(b, sd: int, c: Vector3, half: float, side: int, cell: float, i0: int, i1: int) -> void:
	var cols := [Plan.CONC_LIT, Plan.CONC_SHADE, Plan.CONC_LIT_LO, Plan.CONC_SHADE_LO, Plan.DEEP]
	var leaf := [Plan.LEAF_UP, Plan.LEAF_MID, Plan.LEAF_UP_2, Plan.LEAF_SHADOW, Plan.DEEP]
	for i in range(i0, i1):
		var gx := i % side
		var gz := floori(float(i) / side)
		var h := hash(Vector3i(sd, gx, gz))
		var x0 := c.x - half + gx * cell
		var d0 := -c.z - half + gz * cell
		var tall := 0.6 + float(h % 1000) / 1000.0 * (9.0 if (h >> 10) % 7 == 0 else 2.5)
		GKit.box(b, x0 + 0.1 * cell, x0 + 0.9 * cell, c.y, c.y + tall, d0 + 0.1 * cell, d0 + 0.9 * cell,
			leaf if (h >> 14) % 3 == 0 else cols, true, false)


func build(b) -> void:
	b.light = 0.0
	var m := mode()
	if m == "off":
		return   # other agents render gardens_lab too: no --defer-mode, no test geometry
	var t_start := Time.get_ticks_msec()
	print("[defer] region start: mode %s, %d ms since engine start" % [m, t_start])
	var ps := pieces()
	if m == "base" or m == "vis":
		var vis := float(arg("defer-vis", "250")) if m == "vis" else 0.0
		var t_build := 0
		var t_mesh := 0
		var t_add := 0
		var verts := 0
		for p in ps:
			var t0 := Time.get_ticks_usec()
			var pb = Chunks.new_builder(b.mats, p["name"])
			Chunks.run_steps(pb, p["steps"])
			var t1 := Time.get_ticks_usec()
			verts += pb.surf.size()
			var meshes := Chunks.to_meshes(pb)
			var t2 := Time.get_ticks_usec()
			Chunks.attach(b.root, p["name"], meshes, b.mats, vis)
			var t3 := Time.get_ticks_usec()
			t_build += t1 - t0
			t_mesh += t2 - t1
			t_add += t3 - t2
		print("[defer] %s: %d pieces, %d verts at start: build %.0f ms, to_mesh %.0f ms, attach %.0f ms, total %.0f ms (%.2f us per vertex)" % [
			m, ps.size(), verts, t_build / 1000.0, t_mesh / 1000.0, t_add / 1000.0, (t_build + t_mesh + t_add) / 1000.0,
			float(t_build + t_mesh + t_add) / maxf(verts, 1)])
		if arg("defer-coll", "0") == "1":
			# what the open world's collision copy would cost for these meshes (collisions.gd _add_mesh)
			var t4 := Time.get_ticks_usec()
			var tris := 0
			for piece in b.root.get_children():
				for mi in piece.get_children():
					if mi is MeshInstance3D and mi.name == "detail_surfaces":
						var sh := (mi as MeshInstance3D).mesh.create_trimesh_shape() as ConcavePolygonShape3D
						tris += floori(sh.get_faces().size() / 3.0)
			print("[defer] trimesh copy of all pieces: %d triangles, %.0f ms" % [tris, (Time.get_ticks_usec() - t4) / 1000.0])
	else:
		# the cheap far shell: one plain box per piece footprint, low (the silhouette at start)
		for p in ps:
			var c: Vector3 = p["centre"]
			var h: float = p["half"]
			GKit.box(b, c.x - h, c.x + h, c.y, c.y + 1.5, -c.z - h, -c.z + h, Plan.CONC_SHADE_LO, true, false)
		print("[defer] %s: far shell only at start, %d verts" % [m, b.surf.size()])
	print("[defer] region build done %d ms after its start" % (Time.get_ticks_msec() - t_start))
