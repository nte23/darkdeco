extends RefCounted
## THE WINDOW AS DATA (glass owner; getaway/DESIGN.md section 4 "Who draws the new window").
## The casino tower's real front window (tower/regions/portal.gd `_glass` with doors, the front
## face f 1, ring N_RINGS = the innermost arch), written out in WINDOW SPACE: origin on the
## glass plane at the middle of the foot line, +X to the right as seen from INSIDE the hall,
## +Y up, -Z the way the car goes out. The window is symmetric, so the tower's own s axis and
## this x agree up to the sign (stage.win_city turns the frame by 180 degrees).
## stage.win_hall / stage.win_city are this frame in the hall and on the tower.
##
## Where the numbers come from (portal.gd):
##   HALF_W 3.5      = Plan.GLASS_W * 0.5 (A[N_RINGS])
##   SPRING_Y 7.5    = YS[N_RINGS] - YF = GLASS_H - HALF_W (the round head is a half circle)
##   APEX_Y 11.0     = Plan.GLASS_H
##   TRANSOM_Y 3.96  = Plan.GLASS_H * TRANSOM_K (0.36): the transom and the sunburst's centre
##   HUB_R 0.55, ARC_R = 0.62 * (APEX_Y - TRANSOM_Y) = 4.3648: the sunburst's two arcs
##   N_RAYS 10: rays at 18-degree steps, i = 1..9 (the horizontal ones are the transom)
##   SIDE_X 2.17     = HALF_W * 0.62: the verticals under the transom, beside the doors
##   DOOR_HW 1.45, DOOR_H 3.0 = min(DOOR_H, transom - 0.3): door mullions at -1.45 / 0 / 1.45
##   bar widths: MULL_W 0.11; frame MULL_W * 1.6; door bars MULL_W * 1.3
##   the tower's bars stand BAR_Z_TOWER = -0.04 out of the glass plane (MULL_O 0.1 vs GLASS_O
##   0.06), its solid core wall WALL_Z_TOWER = +0.06 behind the glass.
## Static functions only, results cached. Nothing here builds geometry.
##
##   outline()        PackedVector2Array, the glass outline (clockwise from the foot left, 40
##                    segments on the round head exactly as portal.gd _arch_line)
##   contains(p)      inside the glass
##   ray_len(c, dir)  portal.gd _ray_len (0.05 m steps, the same rounding as the tower)
##   bars()           Array of {id, kind, a: Vector2, b: Vector2, w}: every glazing bar as a
##                    segment with its width (kinds: frame, transom, ray, hub_arc, outer_arc,
##                    side, door, door_head)
##   panes()          Array of {id, kind, poly: PackedVector2Array, centroid: Vector2, area}:
##                    every pane between bar centre lines (kinds: side_out, side_in, door,
##                    fanlight, hub, wedge, crown)
##   doors()          Array of {id, rect: Rect2, hinge_x}: the two glass door leaves (also panes)

const HALF_W := 3.5
const SPRING_Y := 7.5
const APEX_Y := 11.0
const TRANSOM_Y := 3.96
const SUN_C := Vector2(0.0, 3.96)
const HUB_R := 0.55
const ARC_R := 4.3648
const N_RAYS := 10
const SIDE_X := 2.17
const DOOR_HW := 1.45
const DOOR_H := 3.0
const MULL_W := 0.11
const FRAME_W := 0.176
const DOOR_W := 0.143
const ARC_SEGS := 40
const ARC_PTS := 25          ## points on each sunburst arc (portal.gd: 25)
const BAR_Z_TOWER := -0.04
const WALL_Z_TOWER := 0.06

static var _outline: PackedVector2Array = PackedVector2Array()
static var _bars: Array = []
static var _panes: Array = []


static func outline() -> PackedVector2Array:
	if _outline.is_empty():
		var out := PackedVector2Array([Vector2(-HALF_W, 0.0), Vector2(-HALF_W, SPRING_Y)])
		for i in range(1, ARC_SEGS):
			var th := PI - PI * float(i) / float(ARC_SEGS)
			out.append(Vector2(HALF_W * cos(th), SPRING_Y + HALF_W * sin(th)))
		out.append(Vector2(HALF_W, SPRING_Y))
		out.append(Vector2(HALF_W, 0.0))
		_outline = out
	return _outline


static func contains(p: Vector2) -> bool:
	if absf(p.x) > HALF_W or p.y < 0.0:
		return false
	if p.y <= SPRING_Y:
		return true
	return p.x * p.x + (p.y - SPRING_Y) * (p.y - SPRING_Y) <= HALF_W * HALF_W


static func ray_len(c: Vector2, dir: Vector2) -> float:
	var t := 0.0
	while t < 40.0 and contains(c + dir * (t + 0.05)):
		t += 0.05
	return t


static func bars() -> Array:
	if not _bars.is_empty():
		return _bars
	var out: Array = []
	var ol := outline()
	for j in ol.size() - 1:
		out.append({"kind": "frame", "a": ol[j], "b": ol[j + 1], "w": FRAME_W})
	out.append({"kind": "frame", "a": ol[ol.size() - 1], "b": ol[0], "w": FRAME_W})   # the sill
	out.append({"kind": "transom", "a": Vector2(-HALF_W, TRANSOM_Y), "b": Vector2(HALF_W, TRANSOM_Y), "w": MULL_W})
	for i in range(1, N_RAYS):
		var th := PI * float(i) / float(N_RAYS)
		var dir := Vector2(cos(th), sin(th))
		out.append({"kind": "ray", "a": SUN_C + dir * HUB_R, "b": SUN_C + dir * ray_len(SUN_C, dir), "w": MULL_W})
	for rr in [HUB_R, ARC_R]:
		var prev := Vector2.ZERO
		for i in ARC_PTS:
			var th := PI * float(i) / float(ARC_PTS - 1)
			var dir := Vector2(cos(th), sin(th))
			var q: Vector2 = SUN_C + dir * rr
			if not contains(q):
				q = SUN_C + dir * minf(rr, ray_len(SUN_C, dir))
			if i > 0 and prev.distance_to(q) > 0.001:
				out.append({"kind": "hub_arc" if rr == HUB_R else "outer_arc", "a": prev, "b": q, "w": MULL_W})
			prev = q
	for sx in [-SIDE_X, SIDE_X]:
		out.append({"kind": "side", "a": Vector2(sx, 0.0), "b": Vector2(sx, TRANSOM_Y), "w": MULL_W})
	for sx in [-DOOR_HW, 0.0, DOOR_HW]:
		out.append({"kind": "door", "a": Vector2(sx, 0.0), "b": Vector2(sx, DOOR_H), "w": DOOR_W})
	out.append({"kind": "door_head", "a": Vector2(-DOOR_HW, DOOR_H), "b": Vector2(DOOR_HW, DOOR_H), "w": DOOR_W})
	for i in out.size():
		out[i]["id"] = i
	_bars = out
	return _bars


static func doors() -> Array:
	return [
		{"id": "door_l", "rect": Rect2(-DOOR_HW, 0.0, DOOR_HW, DOOR_H), "hinge_x": -DOOR_HW},
		{"id": "door_r", "rect": Rect2(0.0, 0.0, DOOR_HW, DOOR_H), "hinge_x": DOOR_HW},
	]


static func panes() -> Array:
	if not _panes.is_empty():
		return _panes
	var out: Array = []
	# under the transom: sides, doors, the fanlight over the doors
	var rects := [
		["side_out", -HALF_W, 0.0, -SIDE_X, TRANSOM_Y], ["side_in", -SIDE_X, 0.0, -DOOR_HW, TRANSOM_Y],
		["door", -DOOR_HW, 0.0, 0.0, DOOR_H], ["door", 0.0, 0.0, DOOR_HW, DOOR_H],
		["fanlight", -DOOR_HW, DOOR_H, DOOR_HW, TRANSOM_Y],
		["side_in", DOOR_HW, 0.0, SIDE_X, TRANSOM_Y], ["side_out", SIDE_X, 0.0, HALF_W, TRANSOM_Y],
	]
	for r in rects:
		out.append({"kind": r[0], "poly": PackedVector2Array([Vector2(r[1], r[2]), Vector2(r[3], r[2]), Vector2(r[3], r[4]), Vector2(r[1], r[4])])})
	# the hub: a half disc on the transom
	out.append({"kind": "hub", "poly": _sector(0.0, PI, HUB_R, 24)})
	# the wedges between the rays, split by the outer arc
	var ol := outline()
	var hub := _disc(HUB_R, 64)
	var arc := _disc(ARC_R, 96)
	for k in N_RAYS:
		var w := _sector(PI * float(k) / N_RAYS, PI * float(k + 1) / N_RAYS, 20.0, 8)
		for piece in Geometry2D.intersect_polygons(ol, w):
			for inner in Geometry2D.intersect_polygons(piece, arc):
				for p in Geometry2D.clip_polygons(inner, hub):
					out.append({"kind": "wedge", "poly": p, "wedge": k})
			for p in Geometry2D.clip_polygons(piece, arc):
				out.append({"kind": "crown", "poly": p, "wedge": k})
	var clean: Array = []
	for pn in out:
		var a := _area(pn["poly"])
		if absf(a) < 0.002:
			continue
		pn["area"] = absf(a)
		pn["centroid"] = _centroid(pn["poly"])
		pn["id"] = clean.size()
		clean.append(pn)
	_panes = clean
	return _panes


# ---- small geometry helpers (also used by the glass) ----

static func _sector(th0: float, th1: float, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array([SUN_C])
	for i in n + 1:
		var th := lerpf(th0, th1, float(i) / float(n))
		out.append(SUN_C + Vector2(cos(th), sin(th)) * r)
	return out


static func _disc(r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var th := TAU * float(i) / float(n)
		out.append(SUN_C + Vector2(cos(th), sin(th)) * r)
	return out


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var q: Vector2 = p[(i + 1) % p.size()]
		a += p[i].x * q.y - q.x * p[i].y
	return a * 0.5


static func _centroid(p: PackedVector2Array) -> Vector2:
	var a := _area(p)
	if absf(a) < 1e-9:
		var s := Vector2.ZERO
		for q in p:
			s += q
		return s / maxf(p.size(), 1)
	var cx := 0.0
	var cy := 0.0
	for i in p.size():
		var q: Vector2 = p[(i + 1) % p.size()]
		var cr: float = p[i].x * q.y - q.x * p[i].y
		cx += (p[i].x + q.x) * cr
		cy += (p[i].y + q.y) * cr
	return Vector2(cx, cy) / (6.0 * a)
