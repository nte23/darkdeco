extends RefCounted
## Lab test region "flora3" (scene gardens_lab): round 2 of the plant kit - the far read (far kinds
## from 340 to 900 m), the fine near shapes (nearer than 45 m), lush planting on demand, colour.
## Does NOTHING unless the game gets --flora3=1, so plain lab renders by others are unchanged.
## The kit is LOADED at run time (not preloaded), so a broken development copy never breaks the lab:
##   --flora3-kit=live (default) loads res://gardens/flora.gd; --flora3-kit=dev loads a development
##   copy res://gardens/lab/flora_dev.gd if one exists (it was removed after the swap of 10 December).
##   python gardens/tools/render.py OUT.png --scene gardens_lab --only env,flora3 --frames 320
##       --extra=--flora3=1 [--extra=--flora3-shots=DIR] [--extra=--flora3-tone=0.7]
## With --flora3-shots=DIR a helper camera saves one picture per view into DIR (flora_<name>.png).
## Pieces, all on L2 (Plan.base_y()); the building faces +z (south):
##   A  x 0:     a street deck with a 1.5 m planter planted by clump(), walker views at 3, 6, 10 m
##   B  x -110:  a specimen row on a 3 m wall, every low kind and the vine, fine level (left) and
##               the same row with "fine": false 30 m east (plain level), views at 4 m
##   C  x 200:   three 10 m risers with 3.25 m ledges, planted thin (bottom), normal, lush (top),
##               with the far kinds; views from 60, 200, 320, 345, 380, 400 and 700 m, an oblique
##               400 m view, and walker views on the middle ledge at 3, 6, 10 m
##   D  x -200:  a lit glass plane with banana plants, ferns and palms as silhouettes
##   E  x 900:   the three ledges of C again at tone 0.7 (concrete toned like the installer does),
##               so one far view shows tone 1.0 and 0.7 side by side
## The fixer's views of round 2 (camera moved only): sw300 .. sw380 across the far switch, fine42
## and fine48 across the fine switch (lush tier), lushwalk3 and lushwalk4 on the lush ledge with the
## planter 1.65 m away, below16 from the ground, lushface20, high500 (500 m off, 30 degrees down),
## far800 (both tones), street_along4.
## It prints [flora3] lines: triangles per kind and level, the planting per ledge, curtain widths,
## gaps and drops, and the cost of rows(), clump() and nodes().

const Plan = preload("res://gardens/plan.gd")
const GKit = preload("res://gardens/kit.gd")

const LOW_RANGE := 350.0
const MID_RANGE := 900.0
const WARM := Color("#e59949")

var F = null       ## the plant kit under test (a loaded GDScript; its static functions are called on it)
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
	if _arg("flora3", "0") == "0":
		return
	var path := "res://gardens/lab/flora_dev.gd" if _arg("flora3-kit", "live") == "dev" else "res://gardens/flora.gd"
	if not ResourceLoader.exists(path):
		print("[flora3] no kit at %s" % path)
		return
	F = load(path)
	if F == null:
		print("[flora3] could not load %s" % path)
		return
	print("[flora3] kit %s" % path)
	y0 = Plan.base_y()
	tone = float(_arg("flora3-tone", "1.0"))
	var t0 := Time.get_ticks_usec()
	F.warm(tone)
	print("[flora3] warm(%.2f) %.1f ms" % [tone, (Time.get_ticks_usec() - t0) / 1000.0])
	F.reset_stats()
	_street()
	_specimens()
	_ledges(0.0, tone)
	_ledges(700.0, 0.7)
	_glass()
	_perf()
	print("[flora3] built in %.1f ms, flora stats %s" % [(Time.get_ticks_usec() - t0) / 1000.0, F.stats])
	var dir := _arg("flora3-shots", "")
	if dir != "":
		var sh := Shooter.new()
		sh.poses = shots
		sh.outdir = dir
		b.root.add_child(sh)


var ctone := -1.0   ## the tone the concrete is drawn with (-1: the run's tone)


func _c(col: Color) -> Color:
	return F.tone_color(col, tone if ctone < 0.0 else ctone)


func _conc() -> Array:
	return [_c(Plan.CONC_SHADE), _c(Plan.CONC_LIT), _c(Plan.CONC_SHADE_LO), _c(Plan.CONC_LIT), _c(Plan.DEEP)]


func _lip() -> Array:
	return [_c(Plan.CONC_LIT_LO), _c(Plan.CONC_LIT), _c(Plan.CONC_SHADE_LO), _c(Plan.CONC_LIT), _c(Plan.DEEP)]


## box by z (south +) instead of d
func _boxz(x0: float, x1: float, ya: float, yb: float, z0: float, z1: float, cols) -> void:
	GKit.box(b, x0, x1, ya, yb, -maxf(z0, z1), -minf(z0, z1), cols)


## attach a clump's rows the way a kit and the detail actor do: low kinds and vines with the near
## range (350), palms and banana with the mid range (900), the far kinds with whatever (here 900)
func _attach(res: Dictionary, near: bool, extra := {}) -> void:
	for nm in res["rows"]:
		var low: bool = nm in ["fern", "shrub", "flowers", "vine", "basket"]
		var o := {"range_end": LOW_RANGE if low else MID_RANGE, "all_variants": near, "tone": tone if ctone < 0.0 else ctone}
		o.merge(extra, true)
		F.nodes(b.root, nm, res["rows"][nm], o)


func _halos(lamps: PackedVector3Array, seed_: int) -> void:
	if lamps.is_empty():
		return
	var r: Dictionary = F.halo_rows(lamps, 0.9, WARM, 0.45, {"seed": seed_})
	F.nodes(b.root, "halo", r, {"range": MID_RANGE})


# ---------------------------------------------------------------------------------------------
# A: a street planter, walker views

func _street() -> void:
	_boxz(-45.0, 45.0, y0 - 3.0, y0, -6.0, 14.0, _conc())
	_boxz(-45.0, 45.0, y0, y0 + 12.0, -20.0, -6.0, _conc())
	_boxz(-38.5, 38.5, y0, y0 + 0.85, -2.0, -0.5, _lip())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var line := [Vector3(-38.0, y0 + 0.85, -1.25), Vector3(38.0, y0 + 0.85, -1.25)]
	var res: Dictionary = F.clump({"fern": 3.0, "shrub": 2.0, "flowers": 1.5, "palm_tall": 1.0}, {"line": line, "w": 1.5, "out": Vector3(0, 0, 1), "uplit": 0.6}, rng, 1.0)
	_attach(res, true)
	_halos(res["lamps"], 3)
	var fc: int = F.far_card(b, res["spans"], Vector3(0, 0, 1), {"tone": tone})
	print("[flora3] street planter: %d plants in %d clumps on 76 m, %d lamps, %d far instances, far_card wrote %d vertices" % [
		res["n"], (res["spans"] as Array).size(), (res["lamps"] as PackedVector3Array).size(), int(res.get("far_n", 0)), fc])
	var best := Vector3(0, y0, -1.25)
	var bd := 1e9
	for p in res["lamps"]:
		if absf(p.x) < bd:
			bd = absf(p.x)
			best = p
	for d in [3.0, 6.0, 10.0]:
		shots.append(["street%d" % int(d), Vector3(best.x, y0 + 1.7, -1.25 + d), 0.0, [16.0, 10.0, 7.0][[3.0, 6.0, 10.0].find(d)]])
	shots.append(["street_along4", Vector3(best.x + 4.0, y0 + 1.7, 0.6), PI * 0.5 - 0.3, 8.0])


# ---------------------------------------------------------------------------------------------
# B: specimen rows, fine (x -110) and plain (x -80), each kind once, on a 3 m wall

func _specimens() -> void:
	for side in 2:
		var xo := -118.0 + 30.0 * float(side)
		var yw := y0 + 3.0
		_boxz(xo - 4.0, xo + 22.0, y0 - 3.0, y0, -4.0, 16.0, _conc())
		_boxz(xo - 4.0, xo + 22.0, y0, yw, -10.0, -2.0, _conc())
		_boxz(xo - 4.0, xo + 22.0, yw, yw + 9.0, -16.0, -10.0, _conc())
		_boxz(xo - 2.0, xo + 20.0, yw, yw + 0.8, -3.5, -2.0, _lip())
		var soil := yw + 0.8
		var zc := -2.75
		var kinds := [["fern", 1.2, 0, 0.85], ["fern", 1.2, 1, 0.1], ["shrub", 1.3, 0, 0.85], ["shrub", 1.3, 1, 0.1],
			["flowers", 0.7, 0, 0.85], ["flowers", 0.7, 1, 0.1], ["banana", 2.2, 0, 0.85], ["banana", 2.2, 1, 0.1]]
		var ex := {"fine": side == 0}
		for i in kinds.size():
			var e: Array = kinds[i]
			var p := Vector3(xo + 1.0 + 2.4 * float(i), soil, zc)
			var w: float = minf(float(e[1]) * float(F.WIDTH_OF[F.kind_of(e[0])]), 1.4)
			var r: Dictionary = F.rows(e[0], PackedVector3Array([p]), PackedFloat32Array([e[1]]), {"seed": 40 + i, "variant": e[2], "lit": e[3], "lit_jitter": 0.0, "w": w})
			var o := {"range_end": LOW_RANGE, "all_variants": true, "tone": tone}
			o.merge(ex, true)
			F.nodes(b.root, e[0], r, o)
			if float(e[3]) > 0.5:
				_halos(PackedVector3Array([p + Vector3(0.0, 0.0, 0.3)]), 50 + i)
		# vines over the wall face, from the planter's outer lip
		var vp := PackedVector3Array()
		var vh := PackedFloat32Array()
		for i in 6:
			vp.append(Vector3(xo + 2.0 + 1.15 * float(i), soil - 0.1, -1.96))
			vh.append([2.6, 1.6, 3.2, 2.0, 1.2, 2.8][i])
		var vr: Dictionary = F.rows("vine", vp, vh, {"seed": 60, "out": Vector3(0, 0, 1), "lit": 0.3, "w": 1.3})
		var ov := {"range_end": LOW_RANGE, "all_variants": true, "tone": tone}
		ov.merge(ex, true)
		F.nodes(b.root, "vine", vr, ov)
		var nm := "fine" if side == 0 else "plain"
		shots.append(["spec_%s_a" % nm, Vector3(xo + 4.6, yw + 1.6, 1.4), 0.0, 6.0])
		shots.append(["spec_%s_b" % nm, Vector3(xo + 14.2, yw + 1.6, 1.4), 0.0, 6.0])
		shots.append(["spec_%s_vine" % nm, Vector3(xo + 5.0, yw - 0.6, 3.6), 0.0, -4.0])


# ---------------------------------------------------------------------------------------------
# C: three ledges, thin (bottom), normal, lush (top)

const LEDGES := [
	["thin", {"fern": 3.0, "shrub": 2.0, "flowers": 1.0, "palm_tall": 0.6, "vine": 1.5}, 1.0, 5.0],
	["normal", {"fern": 3.0, "shrub": 1.5, "flowers": 1.0, "banana": 0.4, "palm_tall": 0.6, "vine": 3.0}, 1.5, 5.0],
	["lush", {"fern": 3.0, "banana": 1.5, "shrub": 1.0, "flowers": 0.6, "palm_tall": 0.5, "vine": 6.0}, 2.0, 6.0],
]


func _ledges(xo: float, tn: float) -> void:
	ctone = tn
	var x0 := 120.0 + xo
	var x1 := 280.0 + xo
	var zf := -30.0
	_boxz(x0 - 20.0, x1 + 20.0, y0 - 3.0, y0, zf, zf + 40.0, _conc())
	var mid_clump := Vector3.ZERO
	for k in LEDGES.size():
		var spec: Array = LEDGES[k]
		var yk := y0 + 10.0 * float(k + 1)
		var zk := zf - 3.25 * float(k)
		_boxz(x0, x1, y0, yk, -90.0, zk, _conc())
		_boxz(x0, x1, yk, yk + 0.9, zk - 1.5, zk, _lip())
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + k
		var line := [Vector3(x0 + 0.5, yk + 0.9, zk - 0.75), Vector3(x1 - 0.5, yk + 0.9, zk - 0.75)]
		var t := Time.get_ticks_usec()
		var res: Dictionary = F.clump(spec[1], {"line": line, "w": 1.5, "out": Vector3(0, 0, 1), "walk": true, "drop": spec[3], "riser": 10.0, "lip": -0.1, "uplit": 0.3}, rng, float(spec[2]))
		var us := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		_attach(res, k == 1)
		var us2 := Time.get_ticks_usec() - t
		_halos(res["lamps"], 20 + k)
		_report_ledge("%s%s" % [spec[0], "" if xo == 0.0 else " (tone %.1f copy)" % tn], res, x1 - x0 - 1.0, us, us2)
		if xo != 0.0:
			continue
		if k == 2:
			# on the lush ledge: a walker with the planter 1.65 m away, looking along it
			var lz := zk - 0.75 - 1.65
			shots.append(["lushwalk3", Vector3(196.0, yk + 1.7, lz), -PI * 0.5 - 0.3, 12.0])
			shots.append(["lushwalk4", Vector3(204.0, yk + 1.7, lz), PI * 0.5 + 0.3, 12.0])
		if k == 1:
			# the walker views look at the clump nearest x 200 on this ledge, from the walkway behind it
			var bd := 1e9
			for sp in res["spans"]:
				var m: Vector3 = (sp[0] + sp[1]) * 0.5
				if absf(m.x - 200.0) < bd:
					bd = absf(m.x - 200.0)
					mid_clump = m
			for d in [3.0, 6.0, 10.0]:
				shots.append(["ledge_walk%d" % int(d), Vector3(mid_clump.x - d, yk + 1.7, zk - 2.4), -PI * 0.5 - 0.35, [14.0, 9.0, 6.0][[3.0, 6.0, 10.0].find(d)]])
	ctone = -1.0
	if xo != 0.0:
		return
	var yc := y0 + 17.0
	# across the far switch, the camera moved straight back only
	for d in [300.0, 320.0, 330.0, 340.0, 350.0, 360.0, 380.0]:
		shots.append(["sw%d" % int(d), Vector3(200.0, yc, zf + d), 0.0, 0.0])
	# across the fine switch, level with the lush tier's vines (its planter at zf - 6.5)
	for d in [42.0, 48.0]:
		shots.append(["fine%d" % int(d), Vector3(200.0, y0 + 27.0, zf - 6.5 + d), 0.0, 0.0])
	shots.append(["lushface20", Vector3(200.0, y0 + 26.0, zf - 6.5 + 20.0), 0.0, 0.0])
	shots.append(["below16", Vector3(196.0, y0 + 1.7, zf + 16.0), 0.0, -30.0])
	shots.append(["high500", Vector3(200.0, yc + 250.0, zf + 433.0), 0.0, 30.0])
	shots.append(["far800", Vector3(550.0, yc, zf + 800.0), 0.0, 0.0])
	for d in [60.0, 200.0, 320.0, 345.0, 380.0, 400.0, 700.0]:
		var pitch := rad_to_deg(atan2(yc - (y0 + 17.0), d)) + 0.0
		shots.append(["ledge%d" % int(d), Vector3(200.0, yc, zf + d), 0.0, pitch])
	shots.append(["ledge400_low", Vector3(200.0, y0 + 2.0, zf + 400.0), 0.0, -2.0])
	shots.append(["ledge400_oblique", Vector3(200.0 + 400.0 * sin(0.6), yc, zf + 400.0 * cos(0.6)), 0.6, 0.0])


## planting figures for one ledge: plants and far instances per m, curtain widths, gaps, drops
func _report_ledge(nm: String, res: Dictionary, length: float, us: int, us2: int) -> void:
	var line := "[flora3] ledge %s: %d plants (%.2f per m), %d clumps, %d far instances; clump() %.2f ms, nodes() %.2f ms" % [
		nm, res["n"], float(res["n"]) / length, (res["spans"] as Array).size(), int(res.get("far_n", 0)), us / 1000.0, us2 / 1000.0]
	print(line)
	var cnt := {}
	for k in res["rows"]:
		cnt[k] = int(res["rows"][k]["n"])
	print("[flora3] ledge %s rows: %s" % [nm, str(cnt)])
	if not res["rows"].has("far_vine"):
		return
	var fv: Dictionary = res["rows"]["far_vine"]
	var x: PackedFloat32Array = fv["x"]
	var n := int(fv["n"])
	var items: Array = []
	for i in n:
		var s := i * 16
		var wdt := Vector3(x[s], x[s + 4], x[s + 8]).length()
		var drop := Vector3(x[s + 1], x[s + 5], x[s + 9]).length()
		items.append([x[s + 3], wdt, drop])
	items.sort_custom(func(a, c): return a[0] < c[0])
	var ws := []
	var gs := []
	var ds := []
	for i in items.size():
		ws.append(snappedf(items[i][1], 0.1))
		ds.append(snappedf(items[i][2] / 10.0, 0.01))
		if i > 0:
			gs.append(snappedf((items[i][0] - items[i][1] * 0.5) - (items[i - 1][0] + items[i - 1][1] * 0.5), 0.1))
	print("[flora3] ledge %s curtains: %d; widths m %s; gaps m %s; longest drop as share of the 10 m riser %s" % [nm, n, str(ws), str(gs), str(ds)])


# ---------------------------------------------------------------------------------------------
# D: banana plants, ferns and palms against a lit glass plane

func _glass() -> void:
	var x0 := -245.0
	var x1 := -175.0
	var zg := -30.0
	_boxz(x0 - 10.0, x1 + 10.0, y0 - 3.0, y0, zg - 6.0, zg + 40.0, _conc())
	_boxz(x0 - 10.0, x1 + 10.0, y0, y0 + 26.0, zg - 12.0, zg - 0.3, _conc())
	var glass := {"all": "#d08e4d", "vgrad": [y0, y0 + 22.0, "#e7a35d", "#9c6a40"]}
	b.quad(Vector3(x0, y0, zg), Vector3(x1, y0, zg), Vector3(x1, y0 + 22.0, zg), Vector3(x0, y0 + 22.0, zg), glass, Vector3(0, 0, 1))
	var x := x0
	while x <= x1 + 0.01:
		_boxz(x - 0.09, x + 0.09, y0, y0 + 22.0, zg - 0.1, zg + 0.12, Color("#1a1d1e"))
		x += 8.0
	_boxz(x0, x1, y0 + 11.0, y0 + 11.18, zg - 0.1, zg + 0.12, Color("#1a1d1e"))
	_boxz(x0, x1, y0, y0 + 1.5, zg, zg + 0.6, _conc())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var res: Dictionary = F.clump({"banana": 2.0, "fern": 3.0, "shrub": 1.0, "palm_tall": 1.0}, {"rect": [x0 + 2.0, x1 - 2.0, zg + 1.0, zg + 5.0], "y": y0 + 1.5, "uplit": 0.0}, rng, 1.6)
	_attach(res, true)
	shots.append(["glass20", Vector3(-210.0, y0 + 4.0, zg + 22.0), 0.0, -10.0])
	shots.append(["glass6", Vector3(-212.0, y0 + 1.9, zg + 8.0), 0.0, -12.0])


# ---------------------------------------------------------------------------------------------
# cost

func _perf() -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = 77
	var pos := PackedVector3Array()
	var hh := PackedFloat32Array()
	for i in 10000:
		pos.append(Vector3(rs.randf_range(-500.0, 500.0), y0 - 400.0, rs.randf_range(-500.0, 500.0)))
		hh.append(rs.randf_range(0.7, 1.4))
	var hidden := Node3D.new()
	hidden.name = "flora3_perf"
	hidden.visible = false
	b.root.add_child(hidden)
	for kind in ["fern", "palm_tall"]:
		var t := Time.get_ticks_usec()
		var r: Dictionary = F.rows(kind, pos, hh, {"seed": 3, "lit": 0.4, "max_w": 1.4})
		var us := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var made: Array = F.nodes(hidden, kind, r, {"range_end": LOW_RANGE, "all_variants": false})
		var us2 := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var made2: Array = F.nodes(hidden, kind, r, {"range_end": LOW_RANGE, "all_variants": true})
		var us3 := Time.get_ticks_usec() - t
		print("[flora3] perf %s: rows() 10000 in %.1f ms = %.2f us each; nodes() one variant %.2f ms (%d nodes), all variants %.2f ms (%d nodes)" % [
			kind, us / 1000.0, us / 10000.0, us2 / 1000.0, made.size(), us3 / 1000.0, made2.size()])
	# a realistic piece: 120 m of ledge planted normal, rows and nodes as the actor attaches them
	for spec in LEDGES:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var t2 := Time.get_ticks_usec()
		var res: Dictionary = F.clump(spec[1], {"line": [Vector3(0, -400, 0), Vector3(1000, -400, 0)], "w": 1.5, "out": Vector3(0, 0, 1), "walk": true, "drop": spec[3], "riser": 10.0}, rng, float(spec[2]))
		var us4 := Time.get_ticks_usec() - t2
		t2 = Time.get_ticks_usec()
		var nn := 0
		for nm in res["rows"]:
			nn += (F.nodes(hidden, nm, res["rows"][nm], {"range_end": LOW_RANGE, "all_variants": true}) as Array).size()
		var us5 := Time.get_ticks_usec() - t2
		print("[flora3] perf clump() %s over 1000 m: %d plants, %d far instances in %.2f ms; nodes() for all its rows %.2f ms (%d nodes)" % [
			spec[0], res["n"], int(res.get("far_n", 0)), us4 / 1000.0, us5 / 1000.0, nn])
	for nm in ["palm_tall", "palm_low", "fern", "shrub", "flowers", "vine", "banana", "basket", "far_mass", "far_vine"]:
		var k: int = F.kind_of(nm)
		var tl := []
		var tf := []
		for v in int(F.VARIANTS[k]):
			tl.append(F.tri_count(k, v))
		if F.FINE_VARIANTS.has(k):
			for v in int(F.FINE_VARIANTS[k]):
				tf.append(F.tri_count_fine(k, v))
		print("[flora3] triangles %s: plain %s fine %s" % [nm, str(tl), str(tf)])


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
			cam.name = "flora3_shooter_cam"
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
			print("[flora3] shot %s saved %s err=%d" % [poses[i][0], path, err])
		i += 1
		if i >= poses.size():
			return
		var p: Array = poses[i]
		cam.global_position = p[1]
		cam.rotation = Vector3(0.0, float(p[2]), 0.0)
		cam.frustum_offset = Vector2(0.0, tan(-deg_to_rad(float(p[3]))) * cam.near)
		cam.make_current()
		wait = 12
