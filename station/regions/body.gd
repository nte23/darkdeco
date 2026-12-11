extends "res://station/kit.gd"
## Part "body" of scene "station": body_y0() (just under the station at L2) .. top_y0() (the eaves
## at L6), the department store's broad block (the store front itself is regions/store.gd, the
## station regions/station.gd, the mouths regions/portals.gd, the roof and the towers' heads
## regions/top.gd). Plan: station/plan.gd.
##
## FORM: a closed CORE (S.core_x() x S.core_d(), RECESS behind the pier fronts) built as closed
##   boxes round the HOLLOW (S.hollow_boxes(): the tunnel along x at the deck and the hall behind
##   the colonnade). The hollow's floor, walls and ceiling are faces of these boxes, painted by
##   kit.gd's hall light; at L4 the core is also built round the ARCADE WALK (S.walk_voids()),
##   whose soffit and back are faces of these boxes. The two front TOWERS (S.tower_box()) as plain full-height shafts with a
##   slim dark slot on their two outer faces and an archway at L4 for the walk; square corner piers on the two back corners. In
##   front of the core on the north, east and west faces (and on the front below the store):
##   major piers and between them calm bays: two broad raised flutes with one narrow channel, in
##   the channel a few tall narrow dark window runs (press/regions/body.gd vocabulary, simpler).
##   On the east and west faces the bay next to the front tower takes the store's pier rhythm
##   above the string course instead (the front's rhythm turning the corner, calmer: two dark
##   bays). A base band and a head cornice close the body.
## LIGHT: at most S.LIT_BUDGET lit strips on the whole body (kit.gd lit_run counts them), in
##   loose groups: LIT_PLAN below and a few pieces of the towers' front slots (S.TOWER_LIT).
##   Everything else is dark glass.
## KEEP-OUTS: the front leaves S.front_clear() to the station part (the colonnade and its tall front) and
##   S.store_clears() to the store part; the west and east faces leave S.portal_clear() to the
##   portals part and S.passage_clear() (the walk's exit) open.
## Axes: x east, d north (world z = -d), y up. Faces 0 north, 1 south (front), 2 east, 3 west.

const CORNER_W := 7.0
const MAJOR_W := 4.5
const BASE_H := 6.0
const FLUTE_OUT := 0.7
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2
const RUN_W := 1.8
const RUN_LEN := Vector2(24.0, 52.0)
const RUN_GAP := Vector2(7.0, 12.0)
const TURN_N := 2                ## dark bays of the pier rhythm turning onto the side faces
const SLOT_W := 2.0              ## the towers' slim dark slot

## The lit strips on the north, east and west faces (none on the front: the store front carries
## the front's light), a handful a face in loose groups, most runs dark:
## [face, bay index, y0 above body_y0(), length]. Four bays a face (bay 0 of the
## west face and bay 3 of the east face are the south ones, next to the towers). The east face
## (world west in the open world, toward the walk in) has the most.
const LIT_PLAN := [
	[0, 1, 250.0, 24.0], [0, 2, 300.0, 18.0], [0, 3, 140.0, 18.0],
	[2, 0, 330.0, 20.0], [2, 1, 250.0, 22.0], [2, 2, 200.0, 18.0],
	[3, 1, 260.0, 16.0], [3, 2, 150.0, 18.0], [3, 3, 300.0, 22.0],
]

var y_lo := 0.0
var y_hi := 0.0


func build(p_b) -> void:
	start(p_b, 3307, [S.pier_y0()])
	y_lo = S.body_y0()
	y_hi = S.top_y0()
	_core()
	_towers()
	_relief()


# -------------------------------------------------------------------------------------------
# the core round the hollow

func _core() -> void:
	var cx := S.core_x()
	var cd := S.core_d()
	var sh := Callable(self, "wall_col")
	var fl := Callable(self, "floor_col")
	var yd := S.deck_y()
	var yt := S.tunnel_top()
	var yh := S.hall_top()
	var hx := S.HALL_HX
	var d0 := S.tun_d0()
	var d1 := S.tun_d1()
	# below the deck (its top is the track bed and the hall floor)
	sbox(-cx, cx, y_lo, yd, -cd, cd, fl, 8.0)
	# above the hall (its underside is the hall's ceiling), round the arcade walk at L4
	# (S.walk_voids(): the walk under its soffit between the towers, the archways through them)
	var ys := S.store_y()
	var din := -S.INNER_BACK
	var tx := S.TOWER_X
	sbox(-cx, cx, yh, ys - 0.5, -cd, cd, sh, 8.0)                 # under the walk (its floor: store part)
	sbox(-cx, cx, ys - 0.5, y_hi, din, cd, sh, 8.0)               # behind the walk (the inner wall's core)
	sbox(-tx, tx, S.walk_top(), y_hi, -cd, din, sh, 8.0)          # over the walk (its soffit)
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * tx, sx * S.HALF_X)
		var xb: float = maxf(sx * tx, sx * S.HALF_X)
		sbox(xa, xb, ys + S.TOWER_ARCH_H, y_hi, -cd, din, sh, 6.0) # over the archway, behind the tower
	# the band deck .. hall top round the hollow
	sbox(-cx, cx, yd, yh, S.HALL_N, cd, sh, 4.0)                 # behind the hall's back wall
	for sx in [-1.0, 1.0]:
		var xa: float = hx if sx > 0 else -cx
		var xb: float = cx if sx > 0 else -hx
		sbox(xa, xb, yt, yh, -cd, S.HALL_N, sh, 4.0)             # above the tunnel
		sbox(xa, xb, yd, yt, -cd, d0, sh, 4.0)                   # south of the tunnel
		sbox(xa, xb, yd, yt, d1, S.HALL_N, sh, 4.0)              # north of the tunnel
	# in front of the hall the colonnade (station part) closes the band


# -------------------------------------------------------------------------------------------
# the towers' shafts and the back corner piers

func _towers() -> void:
	var psh := Callable(self, "pier_col")
	for sx in [-1.0, 1.0]:
		var tb: Array = S.tower_box(sx)
		# the shaft round its archway: below the walk, the front wall beside it, above it
		var ys := S.store_y()
		var ya_t := ys + S.TOWER_ARCH_H
		# the west tower carries the lift: its slot (S.lift_void()) is left out of the shaft
		var lv: Array = S.lift_void() if sx < 0 else []
		_box_cut(tb[0], tb[1], y_lo, ys - 0.5, tb[2], tb[3], psh, lv)
		_box_cut(tb[0], tb[1], ys - 0.5, ya_t, tb[2], -S.WALK_OUT, psh, lv)
		box(tb[0], tb[1], ya_t, y_hi, tb[2], tb[3], psh)
		# lighter edges on the outer corner, a slim dark slot down the front and the outer face
		var xo: float = tb[1] if sx > 0 else tb[0]
		var dfr: float = tb[2]
		var w := 0.5
		box(minf(xo, xo - sx * w), maxf(xo, xo - sx * w) + 0.0, y_lo, y_hi, dfr - 0.06, dfr + w, Callable(self, "edge_col"))
		box(minf(xo - sx * 0.06, xo + sx * 0.06), maxf(xo - sx * 0.06, xo + sx * 0.06), y_lo, y_hi, dfr, dfr + w, Callable(self, "edge_col"))
		var xm: float = (float(tb[0]) + float(tb[1])) * 0.5
		var dm: float = (float(tb[2]) + float(tb[3])) * 0.5
		# the west tower's slim slot continues the lift's slot above its L4 door frame
		var ya := S.shop_y0() if sx > 0 else S.lift_frame_top()
		var yb := y_hi - S.CORNICE_H - 6.0
		# the front slot, dark with a few lit pieces (S.TOWER_LIT)
		var lit: Array = []
		for tl in S.TOWER_LIT:
			if float(tl[0]) == sx:
				lit.append([ys + float(tl[1]), ys + float(tl[1]) + float(tl[2])])
		lit.sort_custom(func(p1, p2): return float(p1[0]) < float(p2[0]))
		var y := ya
		for l in lit:
			_slot(Vector3(xm, 0, -dfr), Vector3(0, 0, 1), y, l[0])
			lit_run(1, -xm, -dfr, l[0], l[1], SLOT_W)
			y = l[1]
		_slot(Vector3(xm, 0, -dfr), Vector3(0, 0, 1), y, yb)
		var ys0 := S.store_y() + S.TOWER_ARCH_H + 4.0
		if sx > 0:
			# the east tower's outer face carries the blade sign (store part): plain stone round
			# it, the slot only above it (the short piece under it would be clutter)
			var bs := S.blade_span()
			var pv: float = float(S.BLADE_PANEL[1]) + 4.0
			_slot(Vector3(xo, 0, -dm), Vector3(sx, 0, 0), bs.y + pv, yb)
		else:
			_slot(Vector3(xo, 0, -dm), Vector3(sx, 0, 0), ys0, yb)
	# the back corners: square piers
	for sx in [-1.0, 1.0]:
		var x0: float = S.HALF_X - CORNER_W if sx > 0 else -S.HALF_X
		box(x0, x0 + CORNER_W, y_lo, y_hi, S.HALF_D - CORNER_W, S.HALF_D, psh)
	c = Vector2.ZERO
	for sx in [-1.0, 1.0]:
		for e in _corner_edge_boxes(sx):
			box(e[0], e[1], y_lo, y_hi, e[2], e[3], Callable(self, "edge_col"))


## A closed box with an axis-aligned void left out (v: [x0, x1, y0, y1, o0, o1], o = -d; empty:
## the whole box): up to six closed boxes round it.
func _box_cut(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, v: Array) -> void:
	if v.is_empty():
		box(x0, x1, y0, y1, d0, d1, sh)
		return
	var vd0: float = -float(v[5])
	var vd1: float = -float(v[4])
	if float(v[1]) <= x0 or float(v[0]) >= x1 or float(v[3]) <= y0 or float(v[2]) >= y1 or vd1 <= d0 or vd0 >= d1:
		box(x0, x1, y0, y1, d0, d1, sh)
		return
	var ya := maxf(y0, float(v[2]))
	var yb := minf(y1, float(v[3]))
	if ya > y0:
		box(x0, x1, y0, ya, d0, d1, sh)
	if yb < y1:
		box(x0, x1, yb, y1, d0, d1, sh)
	var xa := maxf(x0, float(v[0]))
	var xb := minf(x1, float(v[1]))
	if xa > x0:
		box(x0, xa, ya, yb, d0, d1, sh)
	if xb < x1:
		box(xb, x1, ya, yb, d0, d1, sh)
	var da := maxf(d0, vd0)
	var db := minf(d1, vd1)
	if da > d0:
		box(xa, xb, ya, yb, d0, da, sh)
	if db < d1:
		box(xa, xb, ya, yb, db, d1, sh)


## The lighter edge strips on a back corner pier's outer corner.
func _corner_edge_boxes(sx: float) -> Array:
	var x := sx * S.HALF_X
	var d := S.HALF_D
	var w := 0.5
	var o := 0.06
	return [
		[minf(x, x - sx * w), maxf(x, x - sx * w), d - 0.0, d + o],
		[minf(x, x + sx * o), maxf(x, x + sx * o), d - w, d],
	]


## A slim dark slot on a tower face: centre p (x, -, z), outward normal n, y0 .. y1.
func _slot(p: Vector3, n: Vector3, y0: float, y1: float) -> void:
	var side := Vector3(-n.z, 0, n.x) * (SLOT_W * 0.5)
	var o := n * 0.05
	var sh := Callable(self, "glass_col")
	b.quad(Vector3(p.x, y0, p.z) - side + o, Vector3(p.x, y0, p.z) + side + o, Vector3(p.x, y1, p.z) + side + o, Vector3(p.x, y1, p.z) - side + o, sh, n)


# -------------------------------------------------------------------------------------------
# relief

func _relief() -> void:
	block(S.HALF_X - 0.6, S.HALF_D - 0.6, y_lo, y_lo + BASE_H, Callable(self, "band_col"))
	block(S.HALF_X + 0.4, S.HALF_D + 0.4, y_hi - S.CORNICE_H, y_hi, Callable(self, "band_col"))
	var a0 := y_lo + BASE_H
	var a1 := y_hi - S.CORNICE_H
	for face in 4:
		var cc := S.core_o(face)
		var h := S.half_o(face)
		var lim := _a1(face, a1)
		for pr in _majors(face):
			for sp in _cut_spans(face, pr - MAJOR_W * 0.5, pr + MAJOR_W * 0.5, a0, lim):
				pier(face, pr - MAJOR_W * 0.5, pr + MAJOR_W * 0.5, cc, h, sp[0], sp[1])
		var bays := _bays(face)
		for i in bays.size():
			var bt: Vector2 = bays[i]
			var turn := _is_turn_bay(face, i)
			var top := S.pier_y0() if turn else lim
			for sp in _cut_spans(face, bt.x, bt.y, a0, top):
				_bay(face, i, bt.x, bt.y, cc, sp[0], sp[1])
			if turn:
				_turn_bay(face, bt.x, bt.y, cc, h, S.pier_y0(), a1)


## The front ends its relief under the store (store_clears() covers the rest anyway).
func _a1(face: int, a1: float) -> float:
	return S.shop_y0() - 1.0 if face == 1 else a1


## The run of a face (t) between its corner pieces: towers on the front corners, corner piers on
## the back ones. East t = -d, west t = d, south t = -x.
func _trange(face: int) -> Vector2:
	var tw := S.TOWER_D
	var cw := S.HALF_D - CORNER_W
	match face:
		0: return Vector2(-(S.HALF_X - CORNER_W), S.HALF_X - CORNER_W)
		1: return Vector2(-S.TOWER_X, S.TOWER_X)
		2: return Vector2(-cw, tw)
		_: return Vector2(-tw, cw)


func _majors(face: int) -> Array:
	return [-27.0, 0.0, 27.0]


func _bays(face: int) -> Array:
	var r := _trange(face)
	var m := MAJOR_W * 0.5
	var out: Array = []
	var t := r.x
	for p in _majors(face):
		out.append(Vector2(t, float(p) - m))
		t = float(p) + m
	out.append(Vector2(t, r.y))
	return out


## The south bay of a side face (next to the tower): bay 3 on the east face, bay 0 on the west.
func _is_turn_bay(face: int, i: int) -> bool:
	return (face == 2 and i == 3) or (face == 3 and i == 0)


## The keep-outs of a face (other parts build there; the body leaves the plain core wall).
func _clears(face: int) -> Array:
	if face == 1:
		var r: Array = [S.front_clear()]
		r.append_array(S.store_clears())
		return r
	if face >= 2:
		return [S.portal_clear(face), S.passage_clear(face)]
	return []


## The y spans of t0..t1 on a face outside the face's keep-outs (spans under 4 m are dropped).
func _cut_spans(face: int, t0: float, t1: float, y0: float, y1: float) -> Array:
	var spans: Array = [[y0, y1]]
	for r: Rect2 in _clears(face):
		if t1 <= r.position.x or t0 >= r.end.x:
			continue
		var nxt: Array = []
		for sp in spans:
			var a: float = sp[0]
			var c2: float = sp[1]
			if c2 <= r.position.y or a >= r.end.y:
				nxt.append(sp)
				continue
			if r.position.y - a > 0.0:
				nxt.append([a, r.position.y])
			if c2 - r.end.y > 0.0:
				nxt.append([r.end.y, c2])
		spans = nxt
	var out: Array = []
	for sp in spans:
		if float(sp[1]) - float(sp[0]) > 4.0:
			out.append(sp)
	return out


## One bay t0..t1 (index bi) y0..y1: two flutes, the channel between them with its window runs.
func _bay(face: int, bi: int, t0: float, t1: float, cc: float, y0: float, y1: float) -> void:
	var tc := (t0 + t1) * 0.5
	var c0 := tc - CHANNEL_W * 0.5
	var c1 := tc + CHANNEL_W * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, t0 + BAY_MARGIN, c0, cc - 0.2, cc + FLUTE_OUT, y0, y1, fsh)
	face_box(face, c1, t1 - BAY_MARGIN, cc - 0.2, cc + FLUTE_OUT, y0, y1, fsh)
	# the runs: tall narrow dark slots with stone between them; lit where LIT_PLAN says
	var y := y1 - rng.randf_range(3.0, 8.0)
	while y > y0 + 8.0:
		var ya := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), y0 + 3.0)
		if y - ya > 8.0:
			_run(face, bi, tc, cc, ya, y)
		y = ya - rng.randf_range(RUN_GAP.x, RUN_GAP.y)


## The front's pier rhythm turning the corner: TURN_N dark glass bays between slim piers, with
## the front's transoms, y0 .. y1 (pier_y0 .. the cornice).
func _turn_bay(face: int, t0: float, t1: float, cc: float, h: float, y0: float, y1: float) -> void:
	var p := (t1 - t0) / float(TURN_N)
	for i in TURN_N + 1:
		var t := t0 + p * float(i)
		var a := maxf(t - S.PIER_W * 0.5, t0)
		var e := minf(t + S.PIER_W * 0.5, t1)
		pier(face, a, e, cc, h, y0, y1)
	for i in TURN_N:
		var ga := t0 + p * float(i) + S.PIER_W * 0.5
		var gb := t0 + p * float(i + 1) - S.PIER_W * 0.5
		dark_run(face, (ga + gb) * 0.5, cc, y0, y1, gb - ga)
		for f in S.TRANSOMS:
			var yt := lerpf(y0, y1, float(f))
			face_box(face, ga, gb, cc - 0.2, cc + 0.5, yt - 0.4, yt + 0.4, Callable(self, "flute_col"))


func _run(face: int, bi: int, tc: float, cc: float, ya: float, yb: float) -> void:
	var lit := []
	for e in LIT_PLAN:
		if int(e[0]) != face or int(e[1]) != bi:
			continue
		var la: float = maxf(y_lo + float(e[2]), ya + 1.0)
		var lb: float = minf(y_lo + float(e[2]) + float(e[3]), yb - 1.0)
		if lb - la > 6.0:
			lit.append([la, lb])
	if lit.is_empty():
		dark_run(face, tc, cc, ya, yb, RUN_W)
		return
	var y := ya
	for l in lit:
		if float(l[0]) - y > 0.5:
			dark_run(face, tc, cc, y, l[0], RUN_W)
		lit_run(face, tc, cc, l[0], l[1], RUN_W)
		y = l[1]
	if yb - y > 0.5:
		dark_run(face, tc, cc, y, yb, RUN_W)
