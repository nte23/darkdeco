extends RefCounted
## The bench's three plain hosts and their feet (scene "footbench", foot/bench/scene.gd). Each host is
## a closed box from the ground to TOP_Y under its own node (x a, b, c), built with its own Builder
## (as the open world's installer builds a building: its dark colours toned by TONE, so the hosts sit
## in the fog as a hand-built building does), then the recipe's foot spec is built on it.
## --bench=<recipe> (default "street"): foot/bench/recipes/<recipe>.gd, func specs(h) -> {"a", "b", "c"}.
## h: per host {"half": Vector2(half x, half d), "cheap": bool, "pal": Dictionary, "stone": Callable}.

const Foot = preload("res://foot/foot.gd")
const OpenPlan = preload("res://openworld/plan.gd")
const Builder = preload("res://scripts/builder.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const HOSTS := {
	"a": {"x": -170.0, "half": Vector2(50.0, 50.0), "cheap": false},
	"b": {"x": 0.0, "half": Vector2(30.0, 50.0), "cheap": false},
	"c": {"x": 170.0, "half": Vector2(50.0, 50.0), "cheap": true},
}
const TOP_ABOVE_L4 := 90.0
const TONE := 0.7            ## = openworld/lots/buildings/building.gd TONE (and its ramp below)
const TONE_LO := 0.06
const TONE_HI := 0.2
const WARM_LO := 0.006
const WARM_HI := 0.03
## the hand-built palette (tower/plan.gd, press/plan.gd) and the generated towers' (gen/kit.gd)
const PAL := {"WALL": Color("#1e2c32"), "WALL_X": Color("#223238"), "PIER": Color("#283840"),
	"DEEP": Color("#10181d"), "EDGE": Color("#3d535c"), "LIT": Color("#d08e4d"), "LIT_HOT": Color("#f6c27a")}
const PAL_GEN := {"WALL": Kit.MASS, "WALL_X": Kit.MASS_X, "PIER": Color("#111a20"),
	"DEEP": Color("#080d10"), "EDGE": Color("#1d2a30"), "LIT": Color("#d08e4d"), "LIT_HOT": Color("#f6c27a")}


## The hosts' stone: a plain height ramp toward DEEP low down (the kit's default), shared by host and
## foot so the seam does not step.
static func stone(base: Color, p: Vector3, _n: Vector3, deep: Color) -> Color:
	var gy := OpenPlan.ground_y()
	var k := clampf((p.y - gy) / maxf(OpenPlan.layer_y(3) + 60.0 - gy, 1.0), 0.0, 1.0)
	return base.lerp(deep, 0.45 * (1.0 - k))


func build(b) -> void:
	OpenPlan.init_once()
	var recipe := "street"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bench="):
			recipe = a.substr(8)
	var path := "res://foot/bench/recipes/%s.gd" % recipe
	var scr = load(path) if ResourceLoader.exists(path) else null
	if scr == null or not (scr as GDScript).can_instantiate():
		push_error("[footbench] recipe %s failed to load" % path)
		return
	var h := {}
	for key in HOSTS:
		var pal: Dictionary = PAL_GEN if HOSTS[key]["cheap"] else PAL
		var deep: Color = pal["DEEP"]
		h[key] = {"half": HOSTS[key]["half"], "cheap": HOSTS[key]["cheap"], "pal": pal,
			"stone": func(base: Color, p: Vector3, n: Vector3) -> Color: return stone(base, p, n, deep)}
	var specs: Dictionary = scr.new().specs(h)
	for key in HOSTS:
		var node := Node3D.new()
		node.name = "host_" + key
		node.position = Vector3(float(HOSTS[key]["x"]), 0.0, 0.0)
		b.root.add_child(node)
		var hb: Builder = Builder.new(node, "host_" + key, b.mats, b.registry)
		hb.fog = 1.0
		hb.light = 0.0
		var t0 := Time.get_ticks_msec()
		_host(hb, h[key])
		var t1 := Time.get_ticks_msec()
		if specs.has(key):
			var sp: Dictionary = specs[key]
			if not sp.has("stone"):
				sp["stone"] = h[key]["stone"]
			if not sp.has("pal"):
				sp["pal"] = h[key]["pal"]
			if not sp.has("cheap"):
				sp["cheap"] = h[key]["cheap"]
			if not sp.has("name"):
				sp["name"] = "bench " + key
			Foot.new().build(hb, sp)
		hb.surf.colors = _tone(hb.surf.colors)
		hb.commit()
		print("[footbench] host %s (%s): host %d ms, foot %d ms" % [key, recipe, t1 - t0, Time.get_ticks_msec() - t1])


## A closed box from the ground to TOP, its sides cut at the gradient knots (the stone is a ramp).
func _host(hb, h: Dictionary) -> void:
	var hx: float = (h["half"] as Vector2).x
	var hd: float = (h["half"] as Vector2).y
	var gy := OpenPlan.ground_y()
	var top := OpenPlan.layer_y(3) + TOP_ABOVE_L4
	var pal: Dictionary = h["pal"]
	var st: Callable = h["stone"]
	var sh := func(p: Vector3, n: Vector3) -> Color:
		if n.y > 0.5:
			return Color(pal["DEEP"])
		if n.y < -0.5:
			return Color(pal["DEEP"]).darkened(0.12)
		var base: Color = pal["WALL_X"] if absf(n.x) > absf(n.z) else pal["WALL"]
		return st.call(base, p, n)
	var ys: Array = [gy, -300.0, -150.0, OpenPlan.layer_y(0), OpenPlan.layer_y(1), OpenPlan.layer_y(3), top]
	for i in ys.size() - 1:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		hb.quad(Vector3(-hx, y0, hd), Vector3(hx, y0, hd), Vector3(hx, y1, hd), Vector3(-hx, y1, hd), sh, Vector3(0, 0, 1))
		hb.quad(Vector3(hx, y0, -hd), Vector3(-hx, y0, -hd), Vector3(-hx, y1, -hd), Vector3(hx, y1, -hd), sh, Vector3(0, 0, -1))
		hb.quad(Vector3(hx, y0, hd), Vector3(hx, y0, -hd), Vector3(hx, y1, -hd), Vector3(hx, y1, hd), sh, Vector3(1, 0, 0))
		hb.quad(Vector3(-hx, y0, -hd), Vector3(-hx, y0, hd), Vector3(-hx, y1, hd), Vector3(-hx, y1, -hd), sh, Vector3(-1, 0, 0))
	hb.quad(Vector3(-hx, top, hd), Vector3(hx, top, hd), Vector3(hx, top, -hd), Vector3(-hx, top, -hd), sh, Vector3.UP)


## The open world installer's TONE (openworld/lots/buildings/building.gd _tone): dark colours x TONE
## in linear light, bright and warm ones (painted light) keep their value.
static func _tone(cols: PackedColorArray) -> PackedColorArray:
	for i in cols.size():
		var c: Color = cols[i]
		var l := c.srgb_to_linear()
		var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
		var warm := smoothstep(WARM_LO, WARM_HI, l.r - l.b)
		var k := lerpf(TONE, 1.0, maxf(smoothstep(TONE_LO, TONE_HI, luma), warm))
		var o := Color(l.r * k, l.g * k, l.b * k).linear_to_srgb()
		cols[i] = Color(o.r, o.g, o.b, c.a)
	return cols
