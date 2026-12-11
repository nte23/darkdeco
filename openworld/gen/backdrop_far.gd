extends RefCounted
## THE FAR SKYLINE (decoration only, into ctx.decor): three rings of very large, simple deco
## silhouettes beyond the outer city, about 1.5-4.5 km out: closed boxes with setbacks, stepped
## crowns (at least two tiers) and spires, tall enough to stand well up INTO the red sky from the
## top layer. Each ring is a step lighter and bluer: their colours are set almost directly (a
## small fog weight high up, so they stay dark silhouettes against the red sky, the painting's
## #1e2831..#364957, and do not melt into the haze), with a soft vertical ramp to a heavier fog
## weight toward their feet, where they sink into the city haze. Those standing against the sky
## carry the maroon-violet tip on their top 5-20 m; the big ones often a group of tall lit
## strips (cool above, warm at the feet).

const Plan = preload("res://openworld/plan.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Outer = preload("res://openworld/gen/backdrop_outer.gd")
const Tops = preload("res://openworld/gen/tops.gd")
const Paint = preload("res://openworld/gen/paint.gd")

## Per ring: offset beyond the outer city (m) lo/hi, spacing along the ring lo/hi, footprint lo/hi,
## roof height lo/hi (x the top layer height), fog weight high up ("fw", at and above the top
## layer) and at the feet ("fw_lo", at layer 0 and below), face colours (n/s, e/w; BEFORE fog,
## pre-compensated: with fw they come out about #283641 / #2e3c47 / #35434e against the sky).
const RINGS := [
	{"off": [260.0, 520.0], "gap": [150.0, 250.0], "w": [40.0, 90.0], "h": [0.9, 2.4], "fw": 0.18, "fw_lo": 0.7, "ns": "#222b36", "ew": "#262f3a"},
	{"off": [900.0, 1300.0], "gap": [180.0, 300.0], "w": [55.0, 120.0], "h": [1.1, 2.9], "fw": 0.22, "fw_lo": 0.7, "ns": "#29313c", "ew": "#2c3540"},
	{"off": [1800.0, 2500.0], "gap": [220.0, 360.0], "w": [70.0, 160.0], "h": [1.3, 3.4], "fw": 0.28, "fw_lo": 0.7, "ns": "#323943", "ew": "#353d47"},
]
const STRIP_FW := 0.3

static var stats := {}
static var _trng: RandomNumberGenerator
static var _last := ""
static var _last2 := ""


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	stats = {"towers": 0, "strips": 0, "tips": 0}
	var he := Outer.half_extent()
	var H := maxf(Plan.top_y(), 100.0)
	var gy := Plan.ground_y()
	for k in RINGS.size():
		var R: Dictionary = RINGS[k]
		var rng := RandomNumberGenerator.new()
		rng.seed = (int(Plan.tune["seed"]) * 0x2545F491) ^ (0x9E3779B9 + k * 0x85EBCA6B)
		_trng = Tops.rng_of(rng.seed ^ 0x70B5EED1)
		_last = ""
		_last2 = ""
		var fw: float = R["fw"]
		var flo: float = R["fw_lo"]
		var ns := Color(String(R["ns"]))
		var ew := Color(String(R["ew"]))
		var p := DK.pal_ramp(DK.c_fw(ns, flo), DK.c_fw(ns, fw), DK.c_fw(ew, flo), DK.c_fw(ew, fw), DK.c_fw(ns, fw), 0.0, H)
		var th := 0.0
		while th < TAU:
			var off := rng.randf_range(R["off"][0], R["off"][1])
			var dir := Vector2(cos(th), sin(th))
			# distance from the centre to the outer city's box along dir, then the ring offset
			var tb := minf(he.x / maxf(absf(dir.x), 1e-4), he.y / maxf(absf(dir.y), 1e-4))
			var dist := tb + off
			var pos := dir * dist
			var w := rng.randf_range(R["w"][0], R["w"][1])
			var wd := w * rng.randf_range(0.6, 1.25)
			var top := H * rng.randf_range(R["h"][0], R["h"][1])
			_tower(b, rng, pos, w, wd, gy, top, H, p)
			# sometimes a slimmer companion right beside it
			if rng.randf() < 0.35:
				var side := Vector2(-dir.y, dir.x) * (w * 0.5 + rng.randf_range(20.0, 60.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
				var back := dir * rng.randf_range(-40.0, 120.0)
				var w2 := w * rng.randf_range(0.35, 0.6)
				_tower(b, rng, pos + side + back, w2, w2 * rng.randf_range(0.7, 1.2), gy, top * rng.randf_range(0.6, 1.15), H, p)
			th += rng.randf_range(R["gap"][0], R["gap"][1]) / dist


static func _tower(b, rng: RandomNumberGenerator, pos: Vector2, w: float, wd: float, gy: float, top: float, H: float, p: Array) -> void:
	# world: x = pos.x, d = pos.y
	var f := [pos.x - w * 0.5, pos.x + w * 0.5, pos.y - wd * 0.5, pos.y + wd * 0.5]
	var fr := Rect2(f[0], f[2], w, wd)
	for k: Rect2 in Plan.FAR_KEEP_CLEAR:   # the Mail Yard and its corridor stay clear
		if k.intersects(fr):
			return
	var tip := top > H
	# never the same form as either of the last two along the ring (no row of like caps)
	var form := Tops.pick(_trng, Tops.WEIGHTS["far"], [_last, _last2])
	var got := {}
	# (pass 3, item 5) blunt: one real setback at most, one attic step over it (DK.tower o.blunt, Tops.blunt)
	Tops.blunt = true
	var raw_top: Array = []
	var parts := DK.tower(b, rng, f, gy, top, {"pal": p, "tip": tip, "spire_p": 0.7, "setback_p": 0.85, "tiers_min": 2, "blunt": true,
		"raw_top": raw_top, "top": Tops.dk_top(b, form, p, _trng, Tops.WEIGHTS["far"], [_last, _last2], false, got)})
	Tops.blunt = false
	_last2 = _last
	_last = String(got.get("form", form))
	stats["towers"] += 1
	stats["tips"] += int(tip)
	# the big ones often carry a group of tall lit strips: cool above, warm at the feet
	if rng.randf() > (0.55 if top > H * 1.6 else 0.12):
		return
	# (no spill round them: the painting's far windows are clean slits with no glow; fix round 1)
	# (pass 3, item 5) the ring's generator must run on as before the blunt stacks (it places the
	# next towers): the strips' draws are first made on the top part as it would have been, into
	# nothing, then the strips are drawn on the real top part, and the generator is set to where
	# the first run left it
	var st0 := rng.state
	DK.flush(b)
	var nlog := DK.strip_log.size()
	DK.lit_strips(b, rng, [raw_top] if not raw_top.is_empty() else [], STRIP_FW, 60.0, 140.0, 1, true)
	DK.strip_log.resize(nlog)
	DK._v = PackedVector3Array()
	DK._n = PackedVector3Array()
	DK._c = PackedColorArray()
	DK._wv = PackedVector3Array()
	DK._wn = PackedVector3Array()
	DK._wc = PackedColorArray()
	DK._wu = PackedVector2Array()
	DK._w0 = PackedFloat32Array()
	DK._w1 = PackedFloat32Array()
	var st1 := rng.state
	rng.state = st0
	# (pass 3, item 8) one or two tall strips of different heights, the same draws
	stats["strips"] += Outer.tall_strips(b, rng, parts, STRIP_FW, 60.0, 140.0, 1, true)
	rng.state = st1
