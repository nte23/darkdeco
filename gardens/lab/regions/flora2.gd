extends RefCounted
## Lab test region "flora2" (scene gardens_lab): the split plant kit of gardens/flora.gd (rows(),
## clump(), far_card(), halo_rows(), nodes(), warm()), the way the detail kits will call it.
## Does NOTHING unless the game gets --flora2=1, so plain lab renders by others are unchanged.
##   python gardens/tools/render.py OUT.png --scene gardens_lab --only env,flora2 --frames 160
##       --extra=--flora2=1 [--extra=--flora2-shots=DIR] [--extra=--flora2-tone=0.7]
## With --flora2-shots=DIR a small helper camera saves one picture per test view into DIR
## (flora_<name>.png) during the run, so one render gives every view; the main shot is the last.
## Test pieces, all on L2 (Plan.base_y()), the camera rig's north is -z:
##   A  x 0:    a street deck with a 1.5 m planter planted by clump() and its uplight halos
##   B  x 200:  four 10 m risers with 3.25 m ledges, planted by clump() as walkable ledges, vine
##              curtains, far cards in the surface buffer (low plants and vines end at 350 m)
##   C  x -160: a lit glass plane with a row of palms, banana plants and ferns as silhouettes
##   D  x -60:  a low palm, a fern and a shrub for the near-camera shrink at 1.5 m
## It also prints the cost of rows() and nodes() for 10,000 instances and the planting density.

const Plan = preload("res://gardens/plan.gd")
const GKit = preload("res://gardens/kit.gd")
const Flora = preload("res://gardens/flora.gd")

const LOW_RANGE := 350.0     ## FULL near pass end (DESIGN 3.2)
const MID_RANGE := 900.0     ## FULL mid pass end

var b
var y0 := 0.0
var tone := 1.0
var shots: Array = []        ## [name, position, yaw (rad), degrees down]


func _arg(key: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return def


func build(p_b) -> void:
	b = p_b
	b.light = 0.0
	if _arg("flora2", "0") == "0":
		return
	y0 = Plan.base_y()
	tone = float(_arg("flora2-tone", "1.0"))
	var t0 := Time.get_ticks_usec()
	Flora.warm(tone)
	print("[flora2] warm(%.2f) %.1f ms" % [tone, (Time.get_ticks_usec() - t0) / 1000.0])
	Flora.reset_stats()
	_planter()
	_ledges()
	_glass()
	_shrink()
	_perf()
	print("[flora2] built in %.1f ms, flora stats %s" % [(Time.get_ticks_usec() - t0) / 1000.0, Flora.stats])
	var dir := _arg("flora2-shots", "")
	if dir != "":
		var sh := Shooter.new()
		sh.poses = shots
		sh.outdir = dir
		b.root.add_child(sh)


func _conc() -> Array:
	return [Plan.CONC_SHADE, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP]


## box by z (south +) instead of d
func _boxz(x0: float, x1: float, ya: float, yb: float, z0: float, z1: float, cols) -> void:
	GKit.box(b, x0, x1, ya, yb, -maxf(z0, z1), -minf(z0, z1), cols)


func _attach(res: Dictionary, near: bool) -> void:
	for nm in res["rows"]:
		var low: bool = nm != "palm_tall" and nm != "palm_low" and nm != "banana"
		Flora.nodes(b.root, nm, res["rows"][nm], {"range": LOW_RANGE if low else MID_RANGE, "all_variants": near, "tone": tone})


func _halos(lamps: PackedVector3Array, seed_: int) -> void:
	if lamps.is_empty():
		return
	var r := Flora.halo_rows(lamps, 0.9, Flora.HALO_WARM, 0.45, {"seed": seed_})
	Flora.nodes(b.root, "halo", r, {"range": MID_RANGE})


# ---------------------------------------------------------------------------------------------
# A: a street planter

func _planter() -> void:
	_boxz(-45.0, 45.0, y0 - 3.0, y0, -6.0, 12.0, _conc())
	_boxz(-45.0, 45.0, y0, y0 + 12.0, -20.0, -6.0, _conc())
	_boxz(-38.5, 38.5, y0, y0 + 0.85, -2.0, -0.5, [Plan.CONC_LIT_LO, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var line := [Vector3(-38.0, y0 + 0.85, -1.25), Vector3(38.0, y0 + 0.85, -1.25)]
	var res := Flora.clump({"fern": 3.0, "shrub": 2.0, "flowers": 1.5, "palm_tall": 1.0}, {"line": line, "w": 1.5, "out": Vector3(0, 0, 1), "uplit": 0.6}, rng, 1.0)
	_attach(res, true)
	_halos(res["lamps"], 3)
	var n := Flora.far_card(b, res["spans"], Vector3(0, 0, 1), {"tone": tone})
	print("[flora2] planter: %d plants in %d clumps on 76 m, %d lamps, far card %d vertices" % [res["n"], (res["spans"] as Array).size(), (res["lamps"] as PackedVector3Array).size(), n])
	# the close views look at the lit clump nearest the middle
	var best := Vector3(0, y0, -1.25)
	var bd := 1e9
	for p in res["lamps"]:
		if absf(p.x) < bd:
			bd = absf(p.x)
			best = p
	shots.append(["close3", Vector3(best.x, y0 + 1.7, 2.0), 0.0, 14.0])
	shots.append(["close10", Vector3(best.x, y0 + 3.0, 9.0), 0.0, 8.0])


# ---------------------------------------------------------------------------------------------
# B: a ledge run (four risers of 10 m, ledges 3.25 m deep, planter 1.5 m on the outer edge)

func _ledges() -> void:
	var x0 := 120.0
	var x1 := 280.0
	var zf := -30.0
	_boxz(x0 - 20.0, x1 + 20.0, y0 - 3.0, y0, zf, zf + 40.0, _conc())
	var tot_n := 0
	var tot_l := 0.0
	for k in 4:
		var yk := y0 + 10.0 * float(k + 1)
		var zk := zf - 3.25 * float(k)
		_boxz(x0, x1, y0, yk, -90.0, zk, _conc())
		_boxz(x0, x1, yk, yk + 0.9, zk - 1.5, zk, [Plan.CONC_LIT_LO, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP])
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + k
		var line := [Vector3(x0 + 0.5, yk + 0.9, zk - 0.75), Vector3(x1 - 0.5, yk + 0.9, zk - 0.75)]
		var res := Flora.clump({"fern": 3.0, "shrub": 2.0, "flowers": 1.0, "palm_tall": 0.6, "vine": 1.5},
			{"line": line, "w": 1.5, "out": Vector3(0, 0, 1), "walk": true, "drop": 5.0, "lip": -0.1, "uplit": 0.3}, rng, 1.0)
		_attach(res, false)
		_halos(res["lamps"], 20 + k)
		Flora.far_card(b, res["spans"], Vector3(0, 0, 1), {"seed": k, "tone": tone})
		tot_n += int(res["n"])
		tot_l += x1 - x0 - 1.0
	print("[flora2] ledges: %d plants and vine panels on %.0f m = %.2f per m (the lab's scale test: 7.2 plants per m of terrace)" % [tot_n, tot_l, float(tot_n) / tot_l])
	shots.append(["ledge60", Vector3(200.0, y0 + 22.0, zf + 60.0), 0.0, 4.0])
	shots.append(["ledge400", Vector3(200.0, y0 + 30.0, zf + 400.0), 0.0, 1.0])


# ---------------------------------------------------------------------------------------------
# C: palms against a lit glass plane

func _glass() -> void:
	var x0 := -205.0
	var x1 := -115.0
	var zg := -30.0
	_boxz(x0 - 10.0, x1 + 10.0, y0 - 3.0, y0, zg - 6.0, zg + 50.0, _conc())
	_boxz(x0 - 10.0, x1 + 10.0, y0, y0 + 26.0, zg - 12.0, zg - 0.3, _conc())
	var glass := {"all": "#d08e4d", "vgrad": [y0, y0 + 22.0, "#e7a35d", "#9c6a40"]}
	b.quad(Vector3(x0, y0, zg), Vector3(x1, y0, zg), Vector3(x1, y0 + 22.0, zg), Vector3(x0, y0 + 22.0, zg), glass, Vector3(0, 0, 1))
	var x := x0
	while x <= x1 + 0.01:
		_boxz(x - 0.09, x + 0.09, y0, y0 + 22.0, zg - 0.1, zg + 0.12, Color("#1a1d1e"))
		x += 8.0
	_boxz(x0, x1, y0 + 11.0, y0 + 11.18, zg - 0.1, zg + 0.12, Color("#1a1d1e"))
	_boxz(x0, x1, y0, y0 + 1.5, zg, zg + 0.6, _conc())
	var pp := PackedVector3Array()
	var ph := PackedFloat32Array()
	for i in 5:
		pp.append(Vector3(-195.0 + 16.0 * float(i), y0 + 1.5, zg + 3.0))
		ph.append([14.0, 18.0, 15.5, 19.0, 16.5][i])
	Flora.nodes(b.root, "palm_tall", Flora.rows("palm_tall", pp, ph, {"seed": 5, "lit": 0.0, "lit_jitter": 0.0}), {"all_variants": true})
	var lp := PackedVector3Array([Vector3(-187.0, y0 + 1.5, zg + 4.0), Vector3(-157.0, y0 + 1.5, zg + 3.5), Vector3(-131.0, y0 + 1.5, zg + 4.0)])
	Flora.nodes(b.root, "palm_low", Flora.rows("palm_low", lp, PackedFloat32Array([5.0, 4.2, 5.5]), {"seed": 6, "lit": 0.0, "lit_jitter": 0.0}), {"all_variants": true})
	var bp := PackedVector3Array([Vector3(-176.0, y0 + 1.5, zg + 2.5), Vector3(-146.0, y0 + 1.5, zg + 2.5), Vector3(-121.0, y0 + 1.5, zg + 2.8)])
	Flora.nodes(b.root, "banana", Flora.rows("banana", bp, PackedFloat32Array([4.0, 3.4, 4.5]), {"seed": 7, "lit": 0.05}), {"all_variants": true})
	var fp := PackedVector3Array()
	for i in 9:
		fp.append(Vector3(-200.0 + 9.5 * float(i), y0 + 1.5, zg + 1.6))
	Flora.nodes(b.root, "fern", Flora.rows("fern", fp, PackedFloat32Array([1.2]), {"seed": 8, "lit": 0.1}), {"all_variants": true})
	var kp := PackedVector3Array([Vector3(-168.0, y0 + 9.0, zg + 5.0), Vector3(-150.0, y0 + 8.0, zg + 5.0)])
	Flora.nodes(b.root, "basket", Flora.rows("basket", kp, PackedFloat32Array([1.6]), {"seed": 12, "lit": 0.0}), {})
	shots.append(["glass",Vector3(-160.0, y0 + 5.0, zg + 34.0), 0.0, -12.0])


# ---------------------------------------------------------------------------------------------
# D: the near-camera shrink

func _shrink() -> void:
	var zc := 5.0
	Flora.nodes(b.root, "palm_low", Flora.rows("palm_low", PackedVector3Array([Vector3(-61.0, y0, zc)]), PackedFloat32Array([4.5]), {"seed": 9, "lit": 0.8}), {"all_variants": true})
	Flora.nodes(b.root, "fern", Flora.rows("fern", PackedVector3Array([Vector3(-58.0, y0, zc), Vector3(-56.5, y0, zc - 0.6)]), PackedFloat32Array([1.3, 1.1]), {"seed": 10, "lit": 0.8}), {"all_variants": true})
	Flora.nodes(b.root, "shrub", Flora.rows("shrub", PackedVector3Array([Vector3(-59.5, y0, zc - 1.2)]), PackedFloat32Array([1.4]), {"seed": 11, "lit": 0.8}), {"all_variants": true})
	# the same three again 8 m further north, out of the shrink's reach, for comparison
	Flora.nodes(b.root, "palm_low", Flora.rows("palm_low", PackedVector3Array([Vector3(-61.0, y0, zc - 8.0)]), PackedFloat32Array([4.5]), {"seed": 9, "lit": 0.8}), {"all_variants": true})
	Flora.nodes(b.root, "fern", Flora.rows("fern", PackedVector3Array([Vector3(-58.0, y0, zc - 8.0)]), PackedFloat32Array([1.3]), {"seed": 10, "lit": 0.8}), {"all_variants": true})
	_halos(PackedVector3Array([Vector3(-59.0, y0, zc + 0.6), Vector3(-59.0, y0, zc - 7.4)]), 7)
	shots.append(["shrink15", Vector3(-58.0, y0 + 1.4, zc + 1.5), 0.0, 10.0])


# ---------------------------------------------------------------------------------------------
# Cost of rows() and nodes() for 10,000 instances, and of clump() over 1 km

func _perf() -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = 77
	var pos := PackedVector3Array()
	var hh := PackedFloat32Array()
	for i in 10000:
		pos.append(Vector3(rs.randf_range(-500.0, 500.0), y0 - 400.0, rs.randf_range(-500.0, 500.0)))
		hh.append(rs.randf_range(0.7, 1.4))
	for kind in ["fern", "palm_tall"]:
		var t := Time.get_ticks_usec()
		var r := Flora.rows(kind, pos, hh, {"seed": 3, "lit": 0.4, "max_w": 1.4})
		var us := Time.get_ticks_usec() - t
		var hidden := Node3D.new()
		hidden.name = "flora2_perf_" + kind
		hidden.visible = false
		b.root.add_child(hidden)
		t = Time.get_ticks_usec()
		var made := Flora.nodes(hidden, kind, r, {"all_variants": false})
		var us2 := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var made2 := Flora.nodes(hidden, kind, r, {"all_variants": true})
		var us3 := Time.get_ticks_usec() - t
		print("[flora2] perf %s: rows() 10000 instances in %.1f ms = %.2f us each; nodes() one variant %.2f ms (%d node), all variants %.2f ms (%d nodes)" % [
			kind, us / 1000.0, us / 10000.0, us2 / 1000.0, made.size(), us3 / 1000.0, made2.size()])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var t2 := Time.get_ticks_usec()
	var res := Flora.clump({"fern": 3.0, "shrub": 2.0, "flowers": 1.0, "palm_tall": 0.6, "vine": 1.5},
		{"line": [Vector3(0, 0, 0), Vector3(1000, 0, 0)], "w": 1.5, "out": Vector3(0, 0, 1), "walk": true}, rng, 1.0)
	print("[flora2] perf clump() over 1000 m: %d plants and vine panels in %.2f ms, %d spans, %d lamps" % [
		res["n"], (Time.get_ticks_usec() - t2) / 1000.0, (res["spans"] as Array).size(), (res["lamps"] as PackedVector3Array).size()])
	for nm in ["palm_tall", "palm_low", "fern", "shrub", "flowers", "vine", "banana", "basket"]:
		var k := Flora.kind_of(nm)
		var tl := []
		for v in int(Flora.VARIANTS[k]):
			tl.append(Flora.tri_count(k, v))
		print("[flora2] triangles %s: %s" % [nm, str(tl)])


# ---------------------------------------------------------------------------------------------
# A helper camera that saves one picture per test view (lab only)

class Shooter extends Node:
	var poses: Array = []
	var outdir := ""
	var cam: Camera3D
	var i := -1
	var wait := 20

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		DirAccess.make_dir_recursive_absolute(outdir)

	func _process(_dt: float) -> void:
		if i >= poses.size():
			return
		wait -= 1
		if wait > 0:
			return
		if cam == null:
			var src := get_viewport().get_camera_3d()
			cam = Camera3D.new()
			cam.name = "flora2_shooter_cam"
			cam.projection = Camera3D.PROJECTION_FRUSTUM
			cam.keep_aspect = Camera3D.KEEP_HEIGHT
			cam.near = src.near if src != null else 0.1
			cam.far = src.far if src != null else 20000.0
			cam.size = 941.0 * cam.near / 1000.0
			add_child(cam)
		if i >= 0:
			var img := get_viewport().get_texture().get_image()
			var path := "%s/flora_%s.png" % [outdir, poses[i][0]]
			var err := img.save_png(path)
			print("[flora2] shot %s saved %s err=%d" % [poses[i][0], path, err])
		i += 1
		if i >= poses.size():
			return
		var p: Array = poses[i]
		cam.global_position = p[1]
		cam.rotation = Vector3(0.0, float(p[2]), 0.0)
		cam.frustum_offset = Vector2(0.0, tan(-deg_to_rad(float(p[3]))) * cam.near)
		cam.make_current()
		wait = 12
