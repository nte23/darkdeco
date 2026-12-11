extends RefCounted
## SPEED in the dive and the pull-out (owner: fx outside; getaway/DESIGN.md section 7 "Speed").
##
## v2 (after the art review of fxout_02): pale lines (#6f8b93, 2 px, alpha up to 0.7) standing
## FIXED IN THE WORLD in a tight tube around the car's route (2.5-6 m off it), parallel to it,
## 7-14 m long, none in the stone. They are drawn ONLY when the camera looks along the route
## (its forward within 30 degrees of the route's direction at the car, either way; gone beyond
## 45 degrees), so a side view never shows hanging wires or rain. In such a view they all aim at
## the one vanishing point: the near ones run long in from the frame's edges, the far ones are
## short, and none is drawn in the middle of the frame around the vanishing point (radius about
## 10 % of the frame's width), where the far towers' own lines are. About 10-14 at once. A line
## shows only while the car is near it along the route and fast (by the car's speed), so the
## hand-over shows none.
##
## Pure: the lines are laid out once per set of quick-time results (fixed seed, from the path as
## it flies under those results: a miss line moves, the tube moves with it) and every frame only
## weighs them by (c.s, c.car_v) and the frame's camera (itself a function of the frame).
## Span: story s 26.1 (the dive) to 35.9 (past the viaduct); hidden outside, and off the city.

const Path = preload("res://getaway/path.gd")
const Cam = preload("res://getaway/cam.gd")
const Lines = preload("res://getaway/fx/streaks_lines.gd")
const Geo = preload("res://getaway/fx/streaks_geo.gd")

const S0 := 26.1
const S1 := 35.9
const ROUTE_S0 := 25.9      ## the route the tube follows (sampled)
const ROUTE_S1 := 35.6
const ROUTE_DS := 0.02
const SEED := 551461
const SPACING := Vector2(2.2, 3.6)     ## metres of route between two lines
const RADIUS := Vector2(3.0, 6.5)      ## off the route
const LENGTH := Vector2(8.0, 15.0)
const BEHIND := 30.0        ## a line shows from this far behind the car (route metres) ...
const AHEAD := 26.0         ## ... to this far ahead
const PALE := Color("#6f8b93")
const ALPHA := 0.85
const WIDTH := 2.0
const VIEW_FULL := 30.0     ## degrees between the camera's forward and the route: full ...
const VIEW_NONE := 45.0     ## ... none
const HOLE := Vector2(0.055, 0.095)    ## no line within this share of the frame width of the VP
const PIECES := 8

var d
var lines: Lines
var q_key := "?"
var route_p := PackedVector3Array()   ## route samples (world)
var route_l := PackedFloat32Array()   ## arc length at each sample
var streaks: Array = []               ## [{a, b, l, warmable}]


func setup(p_d) -> void:
	d = p_d
	lines = Lines.new(d.stage.fx_world, false, "fx_streaks")
	lines.fog = 0.12
	_layout(d.q)
	print("[getaway] streaks: %d lines along %.0f m of route" % [streaks.size(), route_l[route_l.size() - 1] if route_l.size() > 0 else 0.0])


func restart(_d) -> void:
	q_key = "?"


func update(c) -> void:
	if c.set_id != "city" or c.s < S0 or c.s > S1 or c.free_flight:
		lines.hide()
		return
	var key := _qkey(c.q)
	if key != q_key:
		_layout(c.q)
	var lc := _arc_at(c.s)
	var spd: float = (c.car_v as Vector3).length()
	var spd_f := smoothstep(16.0, 34.0, spd)
	var cam := _cam(c)
	if not cam.has("basis") or not cam.has("f"):
		lines.hide()
		return
	var tan_v: Vector3 = _route_at_l(lc)[1]
	var cf: Vector3 = -(cam["basis"] as Basis).z
	var cosv := cf.dot(tan_v)
	var view_f := smoothstep(cos(deg_to_rad(VIEW_NONE)), cos(deg_to_rad(VIEW_FULL)), absf(cosv))
	if spd_f * view_f <= 0.0:
		lines.hide()
		return
	var vp := Cam.project(cam, (cam["origin"] as Vector3) + tan_v * (1e5 * signf(cosv)))
	var wpx := Cam.W
	lines.begin()
	for st in streaks:
		var dl: float = float(st["l"]) - lc
		var w := smoothstep(-BEHIND, -BEHIND + 10.0, dl) * (1.0 - smoothstep(AHEAD - 12.0, AHEAD, dl))
		if w <= 0.0:
			continue
		var a: Vector3 = st["a"]
		var b: Vector3 = st["b"]
		# each line also by its OWN direction: on the curved pull-out the lines ahead and behind
		# turn away from the view and would cross the frame as scratches; only those that run to
		# (near) the one vanishing point stay
		var own := smoothstep(cos(deg_to_rad(VIEW_NONE)), cos(deg_to_rad(VIEW_FULL)), absf(cf.dot((b - a).normalized())))
		var al := ALPHA * w * spd_f * view_f * own
		if al <= 0.003:
			continue
		var prev_p := a
		var prev_c := _piece_col(a, 0.0, al, cam, vp, wpx)
		for i in range(1, PIECES + 1):
			var u := float(i) / float(PIECES)
			var p := a.lerp(b, u)
			var col := _piece_col(p, u, al, cam, vp, wpx)
			lines.seg(prev_p, p, prev_c, col, WIDTH)
			prev_p = p
			prev_c = col
	lines.end()


## colour at a point u along a line: tapered ends, a long even middle, nothing near the VP
func _piece_col(p: Vector3, u: float, al: float, cam: Dictionary, vp: Vector2, wpx: float) -> Color:
	var taper := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.75, 1.0, u))
	var hole := 1.0
	if vp.x < INF:
		var sp := Cam.project(cam, p)
		if sp.x < INF:
			hole = smoothstep(HOLE.x, HOLE.y, sp.distance_to(vp) / wpx)
	return Color(PALE.r, PALE.g, PALE.b, al * taper * hole)


## the resolved camera of this frame (a --gw-cam override wins, as the director applies it)
func _cam(c) -> Dictionary:
	if d != null and "cam_override" in d and not (d.cam_override as Dictionary).is_empty():
		return Cam.to_world(d.cam_override, c.hall_xf, c.win_xf, c.car)
	return c.cam


# ---------------------------------------------------------------------------------------------

func _qkey(q: Dictionary) -> String:
	var out := ""
	for id in ["T2", "T3", "T4"]:
		out += id + ":" + Path.state(q, id) + ","
	return out


## arc length of the route at story s (the route is sampled every ROUTE_DS)
func _arc_at(s: float) -> float:
	var n := route_l.size()
	if n == 0:
		return 0.0
	var f := (s - ROUTE_S0) / ROUTE_DS
	if f <= 0.0:
		return route_l[0] + (f * ROUTE_DS) * 20.0
	if f >= float(n - 1):
		return route_l[n - 1] + (f - float(n - 1)) * ROUTE_DS * 42.0
	var i := int(f)
	return lerpf(route_l[i], route_l[i + 1], f - float(i))


func _route_at_l(l: float) -> Array:
	var n := route_l.size()
	var i := route_l.bsearch(l)
	i = clampi(i, 1, n - 1)
	var u := 0.0
	var dl := route_l[i] - route_l[i - 1]
	if dl > 1e-5:
		u = (l - route_l[i - 1]) / dl
	var p := route_p[i - 1].lerp(route_p[i], u)
	var i0 := clampi(i - 6, 0, n - 1)
	var i1 := clampi(i + 6, 0, n - 1)
	var t := (route_p[i1] - route_p[i0]).normalized()
	return [p, t]


func _dist_route(p: Vector3, l: float) -> float:
	var best := 1e9
	var n := route_l.size()
	var i := route_l.bsearch(l)
	for j in range(maxi(i - 60, 0), mini(i + 60, n), 2):
		best = minf(best, p.distance_to(route_p[j]))
	return best


func _layout(q: Dictionary) -> void:
	q_key = _qkey(q)
	route_p.clear()
	route_l.clear()
	var n := int(round((ROUTE_S1 - ROUTE_S0) / ROUTE_DS))
	var acc := 0.0
	for i in n + 1:
		var p := Path.world_xf(ROUTE_S0 + float(i) * ROUTE_DS, q).origin
		if i > 0:
			acc += p.distance_to(route_p[i - 1])
		route_p.append(p)
		route_l.append(acc)
	streaks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var l := _arc_at(S0 + 0.2)
	var l_end := _arc_at(S1 - 0.4)
	while l < l_end:
		l += rng.randf_range(SPACING.x, SPACING.y)
		var ct: Array = _route_at_l(l)
		var cp: Vector3 = ct[0]
		var t: Vector3 = ct[1]
		var n1 := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		var n2 := t.cross(n1).normalized()
		var ln := rng.randf_range(LENGTH.x, LENGTH.y)
		var shift := rng.randf_range(-0.3, 0.3) * ln
		for _try in 10:
			var th := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(RADIUS.x, RADIUS.y)
			var o := (n1 * cos(th) + n2 * sin(th)) * r
			var a := cp + o + t * (shift - 0.5 * ln)
			var b := cp + o + t * (shift + 0.5 * ln)
			var ok := true
			for k in 6:
				var pk := a.lerp(b, float(k) / 5.0)
				if Geo.in_stone(pk, 1.2) or _dist_route(pk, l) < RADIUS.x - 0.4:
					ok = false
					break
			if ok:
				streaks.append({"a": a, "b": b, "l": l})
				break
