extends RefCounted
## SPARKS of every scrape of the miss variants (owner: fx outside; getaway/DESIGN.md section 7
## "Sparks"). Nothing at all is drawn for a hit (or a pending tap).
##
## v2 (after the art review of fxout_02): a DIRECTED fan, no radial burst, no flame-shaped core.
## Per miss, while the hull is on the stone, short hot streaks (1.5 px lines) leave the contact
## point (between the car's side and the stone, on the stone's surface) and are thrown BACK along
## the surface, against the car's travel, in a narrow cone that hugs it (T2 / T3: up the pier
## face, T4: back along the soffit's underside), hot #f6c27a at the root cooling to #d08e4d at the
## far end and fading out with age; about 6-10 in flight at once. One short warm smear on the
## stone at the contact (2.5 m back along the track, alpha 0.3, crisp sides). Where the hull's
## underside or roof is the contact (T1, T4) a tight hot point (about 10 px) marks the root.
##   T1  hall (hall-local, under stage.fx_hall): the belly on the chairs and the table's rim
##   T2  the car's wall-side flank on the ring-1 pier head (y 400), face d 55.7
##   T3  the same on the ring-2 pier head (y 304), face d 45.9
##   T4  the roof on the soffit of viaduct opening 2 (y 259.94)
## Each spark is born at the contact as it is at its birth (the window in which the hull is on the
## stone comes from the path) and stays fixed there in the world, so the car flies on and leaves
## the fan behind it: pure in (c.s, c.q); the births are cached per quick-time result.

const Path = preload("res://getaway/path.gd")
const Cam = preload("res://getaway/cam.gd")
const Lines = preload("res://getaway/fx/streaks_lines.gd")
const Geo = preload("res://getaway/fx/streaks_geo.gd")

const HOT := Color("#f6c27a")
const AMBER := Color("#d08e4d")
const CORE := Color("#ffd08a")
const BIRTHS := 0.32        ## story s after the contact sparks are born (k.scrape falls in 0.4)
const SPAN_AFTER := 0.62    ## story s after the contact everything is gone

## id -> [space, outward surface normal n, plane value n . p (NAN = the contact's own),
## sparks, seed, stone smear, top of the stone (a pier head: no contact above it), hot point,
## cone half angle (deg), lift off the surface (deg, min max)]
const CONTACTS := {
	"T1": ["hall", Vector3.UP, NAN, 16, 9101, false, INF, true, 28.0, Vector2(6.0, 22.0)],
	# T2 / T3: the front of the head's cornice (getaway/ext/ext_world.gd: 0.75 m out from the pier
	# fronts d 55.7 / 45.9, its top 4.45 m under the crest 400 / 304): the hull's wall side runs
	# along it
	# a wide fan (60 deg each way, up to 24 deg off the stone): from the shots that look down the
	# fall the car's body hides a narrow one, and the gouge on the band's top edge is the mark
	"T2": ["world", Vector3(0, 0, 1), -54.95, 40, 9202, true, 395.55, false, 60.0, Vector2(4.0, 24.0)],
	"T3": ["world", Vector3(0, 0, 1), -45.15, 40, 9303, true, 299.55, false, 60.0, Vector2(4.0, 24.0)],
	"T4": ["world", Vector3(0, -1, 0), -259.94, 14, 9404, true, INF, true, 30.0, Vector2(2.0, 10.0)],
}

var d
var hall_lines: Lines
var world_lines: Lines
var cache := {}      ## id -> {key, plane, births: [{b, dir, reach, len, life}]}


func setup(p_d) -> void:
	d = p_d
	if d.stage.fx_hall != null:
		hall_lines = Lines.new(d.stage.fx_hall, true, "fx_sparks")
		hall_lines.intensity = 1.25
		hall_lines.fog = 0.0
	world_lines = Lines.new(d.stage.fx_world, true, "fx_sparks")
	world_lines.intensity = 1.25
	world_lines.fog = 0.15


func restart(_d) -> void:
	cache.clear()


func update(c) -> void:
	var drew_hall := false
	var drew_world := false
	if hall_lines != null:
		hall_lines.begin()
	world_lines.begin()
	for id in CONTACTS:
		if Path.state(c.q, id) != "miss":
			continue
		var sc: float = Path.EVENTS["scrape_" + id]
		if c.s < sc - 0.07 or c.s > sc + SPAN_AFTER:
			continue
		var spec: Array = CONTACTS[id]
		var hall: bool = String(spec[0]) == "hall"
		if hall and (hall_lines == null or c.set_id != "hall"):
			continue
		if not hall and c.set_id != "city":
			continue
		var L: Lines = hall_lines if hall else world_lines
		_draw(L, id, spec, sc, c)
		if hall:
			drew_hall = true
		else:
			drew_world = true
	if hall_lines != null:
		if drew_hall:
			hall_lines.end()
		else:
			hall_lines.hide()
	if drew_world:
		world_lines.end()
	else:
		world_lines.hide()


# ---------------------------------------------------------------------------------------------

## the car's pose at s in the contact's own space (hall-local for T1)
func _pose(s: float, q: Dictionary, hall: bool) -> Array:
	var cr := Path.car(s, q)
	var xf: Transform3D = cr["xf"]
	var v: Vector3 = cr["v"]
	if not hall and String(cr["space"]) == "hall":
		xf = Path.WIN_MAP * xf
		v = Path.WIN_MAP.basis * v
	return [xf, v]


## the hull point deepest toward a surface with outward normal n
func _deepest(xf: Transform3D, n: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var bd := 1e9
	for sx in [-Path.HX, 0.0, Path.HX]:
		for sy in [Path.HY0, Path.HY1]:
			for sz in [-Path.HZ + 0.4, -1.0, 1.0]:
				var p: Vector3 = xf * Vector3(sx, sy, sz)
				var dd := p.dot(n)
				if dd < bd - 1e-4:
					bd = dd
					best = p
	return best


## the contact at s: [root on the surface, touch 0..1 (the hull on the stone, or a hand's width
## off it, and the root on real stone), back direction in the surface (against the travel),
## across direction in the surface]
func _contact(id: String, s: float, q: Dictionary, spec: Array, plane: float) -> Array:
	var hall: bool = String(spec[0]) == "hall"
	var n: Vector3 = spec[1]
	var pv: Array = _pose(s, q, hall)
	var xf: Transform3D = pv[0]
	var v: Vector3 = pv[1]
	var p := _deepest(xf, n)
	var gap := p.dot(n) - plane
	var root := p - n * (p.dot(n) - plane)
	root.y = minf(root.y, float(spec[6]))
	var touch := 1.0 - smoothstep(0.35, 1.2, gap)
	if id == "T4":
		# the soffit is only as wide as the wall and as long as the opening
		var l := Geo.via_local(root)
		var out_y := maxf(maxf(-l.y, l.y - Geo.VIA_W), maxf(-l.x, l.x - Geo.VIA_SPAN))
		touch *= 1.0 - smoothstep(0.0, 0.8, out_y)
		root = Geo.via_point(clampf(l.x, 0.0, Geo.VIA_SPAN), root.y, -clampf(l.y, 0.05, Geo.VIA_W - 0.05))
	var back := -(v - n * v.dot(n))
	if back.length() < 0.2:
		back = xf.basis.z - n * xf.basis.z.dot(n)
	back = back.normalized()
	return [root + n * 0.04, touch, back, n.cross(back).normalized()]


## the births, laid out once per quick-time result: the window in which the hull is on the stone
## is found from the path (it can be a few hundredths of a second, as at the soffit), the sparks
## are born over it, each at the contact as it is at its birth and fixed there in the world
## (the car flies on and leaves the fan behind it)
func _state(id: String, spec: Array, sc: float, q: Dictionary) -> Dictionary:
	var key := Path.state(q, "T1") + Path.state(q, "T2") + Path.state(q, "T3") + Path.state(q, "T4")
	if cache.has(id) and String(cache[id]["key"]) == key:
		return cache[id]
	var hall: bool = String(spec[0]) == "hall"
	var n: Vector3 = spec[1]
	var plane: float = spec[2]
	if is_nan(plane):
		plane = _deepest(_pose(sc, q, hall)[0], n).dot(n)
	# the contact window
	var w0 := INF
	var w1 := -INF
	var sv := sc - 0.06
	while sv <= sc + BIRTHS:
		if float(_contact(id, sv, q, spec, plane)[1]) > 0.3:
			w0 = minf(w0, sv)
			w1 = maxf(w1, sv)
		sv += 0.004
	if w0 == INF:
		w0 = sc
		w1 = sc
	w1 = maxf(w1, w0 + 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec[4])
	var births := []
	var cnt := int(spec[3])
	var cone := deg_to_rad(float(spec[8]))
	var lift: Vector2 = spec[9]
	for j in cnt:
		# more at the first touch, thinning out as the scrape ends
		var b := w0 + (w1 - w0) * pow((float(j) + rng.randf()) / float(cnt), 1.5)
		var ct := _contact(id, minf(b, w1 - 0.002), q, spec, plane)
		# direction in the contact's own frame: back, across, off the surface
		var az := rng.randf_range(-cone, cone) * (0.5 + 0.5 * rng.randf())
		var el := deg_to_rad(rng.randf_range(lift.x, lift.y))
		var back: Vector3 = ct[2]
		var across: Vector3 = ct[3]
		births.append({"b": b, "root": ct[0],
			"dir": (back * cos(az) + across * sin(az)) * cos(el) + n * sin(el),
			# outside a scrape must read at 20-60 m: longer, longer-lived streaks than in the hall
			"reach": rng.randf_range(1.0, 2.4) * 0.6 if hall else rng.randf_range(1.5, 3.6),
			"len": rng.randf_range(0.5, 0.78) if hall else rng.randf_range(0.55, 0.85),
			"life": rng.randf_range(0.14, 0.26) if hall else rng.randf_range(0.18, 0.34)})
	var c0 := _contact(id, w0, q, spec, plane)
	var st := {"key": key, "plane": plane, "births": births, "w0": w0, "w1": w1,
		"root0": c0[0], "back0": c0[2], "across0": c0[3]}
	cache[id] = st
	return st


## the resolved camera of this frame (a --gw-cam override wins, as the director applies it)
func _cam(c) -> Dictionary:
	if d != null and "cam_override" in d and not (d.cam_override as Dictionary).is_empty():
		return Cam.to_world(d.cam_override, c.hall_xf, c.win_xf, c.car)
	return c.cam


func _draw(L: Lines, id: String, spec: Array, sc: float, c) -> void:
	var st := _state(id, spec, sc, c.q)
	var n: Vector3 = spec[1]
	var hall: bool = String(spec[0]) == "hall"
	var plane: float = st["plane"]
	var drawn := 0
	for sp in st["births"]:
		var u: float = c.s - float(sp["b"])
		var life: float = sp["life"]
		if u <= 0.0 or u >= life:
			continue
		var a := u / life
		var root: Vector3 = sp["root"]
		var dir: Vector3 = sp["dir"]
		# the head runs out fast and slows (drag), the tail follows; closed form in u
		var reach: float = sp["reach"]
		var head_d := reach * (1.0 - exp(-u * 14.0)) / (1.0 - exp(-life * 14.0))
		var tail_d := maxf(0.0, head_d - reach * float(sp["len"]))
		var fade := 1.0 - smoothstep(0.5, 1.0, a)
		var c_tail := HOT.lerp(AMBER, smoothstep(0.2, 0.8, a))
		c_tail.a = fade
		var c_head := AMBER
		c_head.a = (0.15 if hall else 0.3) * fade
		L.seg(root + dir * tail_d, root + dir * head_d, c_tail, c_head, 2.0)
		drawn += 1
	# the tight hot point at the live contact (underside / roof contacts), about 10 px across
	if bool(spec[7]) and c.s >= float(st["w0"]) and c.s <= float(st["w1"]) + 0.03:
		var ct := _contact(id, minf(c.s, float(st["w1"])), c.q, spec, plane)
		var cam := _cam(c)
		var k: Dictionary = Path.car(c.s, c.q)["k"]
		var scr := float(k.get("scrape", 0.0))
		if cam.has("origin") and scr > 0.05:
			var root: Vector3 = ct[0]
			var wroot: Vector3 = (c.hall_xf as Transform3D) * root if hall else root
			var dist := maxf(1.0, (wroot - (cam["origin"] as Vector3)).length())
			var r := 5.0 * dist / maxf(float(cam.get("f", 1000.0)), 100.0)
			var col := CORE
			col.a = 0.9 * scr
			L.patch(root + n * 0.02, (ct[2] as Vector3) * r, (ct[3] as Vector3) * r, col, 8)
	# the stone at the first contact, warm for the moment of the sparks: a short crisp smear
	# back along the track
	if bool(spec[5]):
		var w0: float = st["w0"]
		var env := smoothstep(w0 - 0.01, w0 + 0.03, c.s) * (1.0 - smoothstep(w0 + 0.25, w0 + SPAN_AFTER - 0.1, c.s))
		if env > 0.0:
			# the scraped stone: hot where the hull bit (#f6c27a, the first moment), cooling to amber
			# along a crisp gouge back along the track; never white, nothing round
			var col := HOT.lerp(AMBER, smoothstep(w0 + 0.02, w0 + 0.3, c.s))
			col.a = 0.55 * env
			var c0 := Color(col.r, col.g, col.b, 0.0)
			var back0: Vector3 = st["back0"]
			L.strip((st["root0"] as Vector3) + n * 0.02 - back0 * 0.3, back0, st["across0"], 4.2, 0.2, 0.06,
				[[0.0, c0], [0.06, col], [0.35, Color(col.r, col.g, col.b, col.a * 0.75)], [1.0, c0]])
			# a pier head's cornice: the gouge also lies along the band's top edge, where the flank
			# bit, so the shots that look down on it see the mark
			var top: float = spec[6]
			if top < 1e5 and absf(n.y) < 0.1:
				var r0: Vector3 = st["root0"]
				var e := Vector3(r0.x, top + 0.03, r0.z) - n * 0.12
				var ac: Vector3 = st["across0"]
				var cg := Color(col.r, col.g, col.b, minf(1.0, col.a * 1.2))
				L.strip(e - ac * 1.8, ac, n, 3.6, 0.09, 0.09,
					[[0.0, c0], [0.2, cg], [0.8, cg], [1.0, c0]])
