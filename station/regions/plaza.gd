extends "res://station/kit.gd"
## Part "plaza" of scene "station": THE PLAZA in front of the arcade at the entrance level (L4) and
## THE BRIDGE from it across the rest of the main canyon to THE COURIER's doorstep (the store stands
## on lot F4, its front facing the Courier in F3). Plan: station/plan.gd (PLAZA_*, BRACKET_*,
## ARCH_*, BRIDGE_*, PAVE, LANTERNS, BENCHES, KIOSK).
##
## FORM
##   plaza     one slab PLAZA_T thick: tower to tower out to PLAZA_OUT, and round the towers'
##             front corners (|x| 58.5 .. PLAZA_HX) back to the side stub heads (regions/store.gd),
##             so plaza, stubs and bridge are one walkable surface.
##   support   ONE form: two giant stepped brackets (BRACKET_X, BRACKET_STEPS) off the towers'
##             fronts, and between them the plaza's front fascia as a flat arch (ARCH_DEPTH: deep
##             at the brackets, shallow in the middle). Together they frame the station's
##             colonnade far below instead of hiding it (nothing hangs lower between the brackets).
##   bridge    a deck from the plaza's front edge to BRIDGE_END (the Courier's doorstep edge), no
##             piers: the canyon stays open on both sides. In its middle THE OPENING (HOLE_*), one
##             big hole with chamfered corners, to look down past the plaza at STATION WEST far
##             below; a very low parapet (PARAPET) rings it without a gap, its inner faces are DEEP.
##             Round it the deck widens in one form to BRIDGE_WIDE_HW (a strip of about 3 m clear
##             each side) and chamfers in to BRIDGE_HW before the doorstep. Two shallow girders run
##             under the strips, none crosses the hole.
##   paving    one calm pattern of PAVE m squares (thin lighter joints) over plaza and bridge; the
##             two joints either side of the axis run on over the bridge's ends, one joint along
##             each strip, cross joints stop at the parapet. The floor stays dark.
##   kerbs     a slim lighter kerb on every open edge; the railings stand on it.
##   lanterns  tall lanterns on stepped plinths (LANTERNS): four along the plaza's front edge, three
##             pairs along the bridge's outer edges (the last pair at the Courier's end).
##   benches   three dark stone benches facing the view (BENCHES).
##   stand     ONE kiosk at the plaza's east side (KIOSK) with a short awning, a warm window and a
##             small lamp under the awning.
## LIGHT (painted, no engine lights): weak sources at the arcade's arch mouths, under each lantern
## head and at the stand's window and lamp light the floor near them; everything else stays dark.
## RAILINGS (from the walkable edges): one continuous run per side: from the cheek wall at the
## stub's back, round the stub head, along the plaza's side, along its front edge to the bridge,
## then along the bridge to the Courier's doorstep, where the Courier's own railing opens (press/
## regions/front.gd _rail). No rail across the bridge, across an arch or at the doorstep. The
## end of a stub head named in STUB_OPEN (the east one: the open world's link bridge lands there)
## stays open: that side's run is cut there into two, ending at the end edge's corner posts.
## Colliders: regions/nav.gd (it repeats the railing points of _rails() and the opening's outline).
## Axes: x east, o = -d out of the front (local z), y up.

const RAIL_COL := Color("#141b1f")
const RAIL_OPTS := {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08}
const JOINT_W := 0.16
const KERB := [0.45, 0.08, 0.12]       ## kerb: inside the edge, outside it, above the floor
const GIRDERS := [6.6, 9.0, 2.2]       ## under the bridge's two strips: x range (|x|), depth below the deck
const BENCH_COL := Color("#151c20")
const LAMP_HOT := Color("#f6c27a")
const LAMP_MID := Color("#d08e4d")

var ys := 0.0
var _psrcs: Array = []


func build(p_b) -> void:
	ys = S.store_y()
	start(p_b, 8808, [ys, ys - S.PLAZA_T, ys - S.BRIDGE_T])
	c = Vector2.ZERO
	_plan_light()
	_slab()
	_support()
	_bridge()
	_kerbs()
	_paving()
	_rails()
	for l in S.LANTERNS:
		_lantern(float(l[0]), float(l[1]))
	for bn in S.BENCHES:
		_bench(float(bn[0]), float(bn[1]))
	_kiosk()


## A closed box in front coordinates: x0..x1, y0..y1, out o0..o1.
func obox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, step := 2.0) -> void:
	sbox(x0, x1, y0, y1, -o1, -o0, sh, step)


# -------------------------------------------------------------------------------------------
# light

func _plan_light() -> void:
	_psrcs = []
	# the arcade's arch mouths (as regions/store.gd): a weak glow onto the plaza in front of them
	var mouths: Array = [[0.0, S.CENTRE_OUT_HW, S.PAV_FRONT]]
	for sx in [-1.0, 1.0]:
		for xc in S.SHOW_C:
			mouths.append([sx * float(xc), S.SHOW_HW, S.ARCH_FRONT])
	for m in mouths:
		_psrcs.append(Light.area(Vector3(float(m[0]), ys + 5.0, float(m[2]) - 2.0), Vector3(0, 0, 1),
			Vector3(float(m[1]) * 0.8, 0, 0), Vector3(0, 5.0, 0), 0.5, 6.0, Vector2(0.6, 0.5), 0.5))
	# under each lantern head: a small soft pool
	for l in S.LANTERNS:
		_psrcs.append(Light.area(Vector3(float(l[0]), ys + 2.2, float(l[1])), Vector3(0, -1, 0),
			Vector3(0.3, 0, 0), Vector3(0, 0, 0.3), 0.2, 1.7, Vector2(0.0, 0.0), 0.5))
	# the stand: its window and the lamp under the awning
	var kx: float = S.KIOSK[0]
	var kf: float = float(S.KIOSK[1]) + float(S.KIOSK_SIZE[1]) * 0.5
	_psrcs.append(Light.area(Vector3(kx, ys + 1.7, kf + 0.12), Vector3(0, 0, 1),
		Vector3(1.8, 0, 0), Vector3(0, 0.7, 0), 0.75, 3.0, Vector2(0.4, 0.3), 0.5))
	_psrcs.append(Light.area(Vector3(kx, ys + 2.2, kf + 1.0), Vector3(0, -1, 0),
		Vector3(0.4, 0, 0), Vector3(0, 0, 0.4), 0.6, 2.2, Vector2(0.0, 0.0), 0.5))


func plaza_k(p: Vector3, n: Vector3) -> float:
	if p.y < ys - 0.6 or p.y > ys + 6.5:
		return 0.0
	var k := Light.k_at(_psrcs, p, n)
	if n.y > 0.5:
		k *= 0.6
	return k


func _plit(base: Color, p: Vector3, n: Vector3) -> Color:
	var k := plaza_k(p, n)
	return Light.add(base, k) if k > 0.0005 else base


## The walking surface: dark stone, lit only near the sources. The opening's inner faces (the
## deck's thickness seen through the hole) are DEEP.
func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _plit(Plan.DEEP.lerp(Plan.WALL, 0.3), p, n)
	if p.y <= ys + 0.01 and absf(p.x) <= S.HOLE_HW + 0.05 and p.z >= float(S.HOLE_O[0]) - 0.05 \
			and p.z <= float(S.HOLE_O[1]) + 0.05:
		return Plan.DEEP
	return pier_col(p, n)


## The low parapet round the opening: a lighter top like the kerbs, stone sides.
func parapet_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return kerb_col(p, n)
	return _plit(super.pier_col(p, n), p, n)


func joint_col(p: Vector3, n: Vector3) -> Color:
	return _plit(Plan.DEEP.lerp(Plan.WALL, 0.62), p, n)


func kerb_col(p: Vector3, n: Vector3) -> Color:
	return _plit(super.edge_col(p, n), p, n)


func bench_col(p: Vector3, n: Vector3) -> Color:
	return _plit(BENCH_COL, p, n)


func kiosk_col(p: Vector3, n: Vector3) -> Color:
	return _plit(super.pier_col(p, n), p, n)


func lamp_col(p: Vector3, _n: Vector3) -> Color:
	return LAMP_HOT


func lamp_mid_col(p: Vector3, _n: Vector3) -> Color:
	return LAMP_MID


# -------------------------------------------------------------------------------------------
# the slab, the brackets and the flat arch

func _slab() -> void:
	var fl := Callable(self, "floor_col")
	var y0 := ys - S.PLAZA_T
	var tx := S.TOWER_X
	var tf := S.HALF_D + S.TOWER_OUT          # the towers' front plane (o)
	var to := S.HALF_X + S.TOWER_OUT          # the towers' outer faces (|x|)
	var hx := S.PLAZA_HX
	# between the towers: from the arch wall (the walk's floor ends at ARCH_FRONT + 0.1)
	obox(-tx, tx, y0, ys, S.ARCH_FRONT + 0.1, S.PLAZA_OUT, fl)
	for sx in [-1.0, 1.0]:
		# in front of each tower
		var a: float = sx * tx
		var e: float = sx * hx
		obox(minf(a, e), maxf(a, e), y0, ys, tf, S.PLAZA_OUT, fl)
		# beside each tower, back to the stub head (which ends at WALK_OUT)
		var a2: float = sx * to
		obox(minf(a2, e), maxf(a2, e), y0, ys, S.WALK_OUT, tf, fl)


func _support() -> void:
	var psh := Callable(self, "pier_col")
	var tf := S.HALF_D + S.TOWER_OUT
	var y_top := ys - S.PLAZA_T
	var bx0: float = S.BRACKET_X[0]
	var bx1: float = S.BRACKET_X[1]
	# the brackets: columns of the stepped profile, outermost first
	var steps: Array = S.BRACKET_STEPS
	var ch0: float = S.BRACKET_CHANNEL[0]
	var ch1: float = S.BRACKET_CHANNEL[1]
	var last: Array = steps[steps.size() - 1]
	for sx in [-1.0, 1.0]:
		# two leaves either side of the channel, each with the full stepped profile
		for leaf in [[bx0, ch0], [ch1, bx1]]:
			var a: float = sx * float(leaf[0])
			var e: float = sx * float(leaf[1])
			for i in steps.size():
				var o1: float = steps[i][0]
				var o0: float = tf - 0.1 if i == steps.size() - 1 else float(steps[i + 1][0])
				var dep: float = steps[i][1]
				obox(minf(a, e), maxf(a, e), ys - dep, y_top, o0, o1, psh, 3.0)
				# a lighter nose strip on each step's front edge
				obox(minf(a, e) - 0.06, maxf(a, e) + 0.06, ys - dep, ys - dep + 0.6, o1 - 0.1, o1 + 0.06, Callable(self, "edge_col"), 3.0)
		# the inner leaf's part off the tower (|x| bx0 .. TOWER_X) reaches back to the front wall
		var ia: float = sx * bx0
		var ie: float = sx * S.TOWER_X
		obox(minf(ia, ie), maxf(ia, ie), ys - float(last[1]), y_top, S.core_d() + 0.8, tf - 0.1, psh, 3.0)
	# the flat arch between the brackets: the front fascia, deep at the brackets, shallow mid-span
	var n := 24
	var o0f := S.PLAZA_OUT - S.ARCH_T
	var o1f := S.PLAZA_OUT
	for i in n:
		var xa := -bx0 + 2.0 * bx0 * float(i) / float(n)
		var xb := -bx0 + 2.0 * bx0 * float(i + 1) / float(n)
		var ya := ys - _arch_depth(xa)
		var yb := ys - _arch_depth(xb)
		hexa([Vector3(xa, ya, o0f), Vector3(xb, yb, o0f), Vector3(xb, y_top, o0f), Vector3(xa, y_top, o0f),
			Vector3(xa, ya, o1f), Vector3(xb, yb, o1f), Vector3(xb, y_top, o1f), Vector3(xa, y_top, o1f)], psh)
	print("[station plaza] slab |x| <= %.1f out to o %.1f at y %.1f; brackets |x| %.1f..%.1f (channel %.2f..%.2f) down to y %.1f" % [
		S.PLAZA_HX, S.PLAZA_OUT, ys, bx0, bx1, ch0, ch1, ys - float(last[1])])


func _arch_depth(x: float) -> float:
	var t := clampf(absf(x) / float(S.BRACKET_X[0]), 0.0, 1.0)
	return lerpf(float(S.ARCH_DEPTH[0]), float(S.ARCH_DEPTH[1]), pow(t, 2.2))


# -------------------------------------------------------------------------------------------
# the bridge

## The deck round THE OPENING as closed solids: a band at each end, a strip each side, the hole's
## four corner pieces, the chamfers in to the narrow end; the parapet; the girders.
func _bridge() -> void:
	var fl := Callable(self, "floor_col")
	var y0 := ys - S.BRIDGE_T
	var w := S.BRIDGE_WIDE_HW
	var hw := S.BRIDGE_HW
	var h := S.HOLE_HW
	var k := S.HOLE_CHAMFER
	var o0: float = S.HOLE_O[0]
	var o1: float = S.HOLE_O[1]
	var ow := S.BRIDGE_WIDE_O
	obox(-w, w, y0, ys, S.PLAZA_OUT, o0, fl)
	obox(-w, w, y0, ys, o1, ow, fl)
	obox(-hw, hw, y0, ys, ow, S.BRIDGE_END, fl)
	for sx in [-1.0, 1.0]:
		obox(minf(sx * h, sx * w), maxf(sx * h, sx * w), y0, ys, o0, o1, fl)
		# the hole's corners on this side (front, back)
		_prism([Vector2(sx * (h - k), o0), Vector2(sx * h, o0), Vector2(sx * h, o0 + k)], y0, ys, fl)
		_prism([Vector2(sx * (h - k), o1), Vector2(sx * h, o1), Vector2(sx * h, o1 - k)], y0, ys, fl)
		# the chamfer in to the narrow end
		_prism([Vector2(sx * hw, ow), Vector2(sx * w, ow), Vector2(sx * hw, ow + w - hw)], y0, ys, fl)
		# a girder under the strip
		var ga: float = GIRDERS[0]
		var gb: float = GIRDERS[1]
		obox(minf(sx * ga, sx * gb), maxf(sx * ga, sx * gb), y0 - float(GIRDERS[2]), y0, S.PLAZA_OUT, ow - 0.5, Callable(self, "pier_col"), 3.0)
	_parapet()


## A closed upright prism over the plan triangle pts [(x, o)] from y0 to y1.
func _prism(pts: Array, y0: float, y1: float, sh) -> void:
	var a: Vector2 = pts[0]
	var bb: Vector2 = pts[1]
	var cq: Vector2 = pts[2]
	hexa([Vector3(a.x, y0, a.y), Vector3(bb.x, y0, bb.y), Vector3(cq.x, y0, cq.y), Vector3(cq.x, y0, cq.y),
		Vector3(a.x, y1, a.y), Vector3(bb.x, y1, bb.y), Vector3(cq.x, y1, cq.y), Vector3(cq.x, y1, cq.y)], sh)


## The very low parapet round the opening: one closed ring (a segment per outline edge, mitred),
## its inner face flush with the hole's edge, PARAPET[1] thick outward.
func _parapet() -> void:
	var sh := Callable(self, "parapet_col")
	var ring := S.hole_outline()
	var outer := _offset_ring(ring, float(S.PARAPET[1]))
	var y1 := ys + float(S.PARAPET[0])
	var n := ring.size()
	for i in n:
		var j := (i + 1) % n
		hexa([Vector3(ring[i].x, ys, ring[i].y), Vector3(ring[j].x, ys, ring[j].y), Vector3(ring[j].x, y1, ring[j].y), Vector3(ring[i].x, y1, ring[i].y),
			Vector3(outer[i].x, ys, outer[i].y), Vector3(outer[j].x, ys, outer[j].y), Vector3(outer[j].x, y1, outer[j].y), Vector3(outer[i].x, y1, outer[i].y)], sh)


## A convex ring of (x, o) points offset outward by t, mitred.
static func _offset_ring(ring: PackedVector2Array, t: float) -> PackedVector2Array:
	var cen := Vector2.ZERO
	for q in ring:
		cen += q
	cen /= float(ring.size())
	var out := PackedVector2Array()
	var n := ring.size()
	for i in n:
		var p0: Vector2 = ring[(i + n - 1) % n]
		var p1: Vector2 = ring[i]
		var p2: Vector2 = ring[(i + 1) % n]
		var n1 := _out_normal(p0, p1, cen)
		var n2 := _out_normal(p1, p2, cen)
		out.append(p1 + (n1 + n2) * (t / (1.0 + n1.dot(n2))))
	return out


static func _out_normal(a: Vector2, c2: Vector2, cen: Vector2) -> Vector2:
	var e := (c2 - a).normalized()
	var nn := Vector2(e.y, -e.x)
	if nn.dot((a + c2) * 0.5 - cen) < 0.0:
		nn = -nn
	return nn


## The kerbs on every open edge (plaza sides and front, bridge sides).
func _kerbs() -> void:
	var ksh := Callable(self, "kerb_col")
	var ki: float = KERB[0]
	var ko: float = KERB[1]
	var kh: float = KERB[2]
	var hx := S.PLAZA_HX
	var hw := S.BRIDGE_WIDE_HW
	var hn := S.BRIDGE_HW
	var ow := S.BRIDGE_WIDE_O
	var y0 := ys - 0.3
	for sx in [-1.0, 1.0]:
		# the plaza's side, from the stub's front edge to the front corner
		var a: float = sx * (hx - ki)
		var e: float = sx * (hx + ko)
		obox(minf(a, e), maxf(a, e), y0, ys + kh, S.WALK_OUT, S.PLAZA_OUT + ko, ksh, 6.0)
		# the plaza's front, from the corner to the bridge's kerb
		var f0: float = sx * (hw - ki)
		var f1: float = sx * (hx - ki)
		obox(minf(f0, f1), maxf(f0, f1), y0, ys + kh, S.PLAZA_OUT - ki, S.PLAZA_OUT + ko, ksh, 6.0)
		# the bridge's side: the wide part, the chamfer, the narrow end
		var yb := ys - S.BRIDGE_T - 0.1
		var b0: float = sx * (hw - ki)
		var b1: float = sx * (hw + ko)
		obox(minf(b0, b1), maxf(b0, b1), yb, ys + kh, S.PLAZA_OUT + ko, ow, ksh, 6.0)
		var oc := ow + hw - hn
		var nrm := Vector2(sx, 1.0).normalized()
		var pa := Vector2(sx * hw, ow)
		var pb := Vector2(sx * hn, oc)
		var ia := pa - nrm * ki
		var ib := pb - nrm * ki
		var xa := pa + nrm * ko
		var xb := pb + nrm * ko
		hexa([Vector3(ia.x, yb, ia.y), Vector3(ib.x, yb, ib.y), Vector3(ib.x, ys + kh, ib.y), Vector3(ia.x, ys + kh, ia.y),
			Vector3(xa.x, yb, xa.y), Vector3(xb.x, yb, xb.y), Vector3(xb.x, ys + kh, xb.y), Vector3(xa.x, ys + kh, xa.y)], ksh)
		var n0: float = sx * (hn - ki)
		var n1: float = sx * (hn + ko)
		obox(minf(n0, n1), maxf(n0, n1), yb, ys + kh, oc, S.BRIDGE_END, ksh, 6.0)


# -------------------------------------------------------------------------------------------
# the paving: PAVE m squares, thin lighter joints

func _paving() -> void:
	var jsh := Callable(self, "joint_col")
	var jw := JOINT_W * 0.5
	var y1 := ys + 0.015
	var hx := S.PLAZA_HX - KERB[0] - 0.05
	var o_back := S.PAV_FRONT + 0.3
	var o_front := S.PLAZA_OUT - KERB[0] - 0.05
	# joints along o (constant x), at +-PAVE/2 + k PAVE: on the plaza
	var x := S.PAVE * 0.5
	while x < hx:
		for sx in [-1.0, 1.0]:
			var xc: float = sx * x
			obox(xc - jw, xc + jw, ys, y1, o_back, o_front, jsh, 3.0)
		x += S.PAVE
	# joints along x (constant o) on the plaza
	var o := S.PAV_FRONT + S.PAVE * 0.35
	while o < o_front - 1.0:
		obox(-hx, hx, ys, y1, o - jw, o + jw, jsh, 3.0)
		o += S.PAVE
	# the bridge: the two joints either side of the axis run on over its two ends (not over the
	# opening), one joint along each strip; cross joints every PAVE, stopping at the parapet
	var pt: float = S.PARAPET[1]
	var o0: float = float(S.HOLE_O[0]) - pt - 0.1
	var o1: float = float(S.HOLE_O[1]) + pt + 0.1
	var pr := S.HOLE_HW + pt + 0.05
	var xs := (pr + S.BRIDGE_WIDE_HW - KERB[0]) * 0.5
	for sx in [-1.0, 1.0]:
		var xc: float = sx * S.PAVE * 0.5
		obox(xc - jw, xc + jw, ys, y1, S.PLAZA_OUT - KERB[0], o0, jsh, 3.0)
		obox(xc - jw, xc + jw, ys, y1, o1, S.BRIDGE_END - 0.2, jsh, 3.0)
		var xm: float = sx * xs
		obox(xm - jw, xm + jw, ys, y1, S.PLAZA_OUT - KERB[0], S.BRIDGE_WIDE_O, jsh, 3.0)
	o = S.PLAZA_OUT + S.PAVE
	while o < S.BRIDGE_END - 1.0:
		var bh := S.bridge_hw_at(o) - KERB[0] - 0.05
		if o > o0 and o < o1:
			for sx in [-1.0, 1.0]:
				obox(minf(sx * pr, sx * bh), maxf(sx * pr, sx * bh), ys, y1, o - jw, o + jw, jsh, 3.0)
		else:
			obox(-bh, bh, ys, y1, o - jw, o + jw, jsh, 3.0)
		o += S.PAVE


# -------------------------------------------------------------------------------------------
# railings

## One continuous run per side (see the header): cheek wall at the stub's back -> round the stub
## head -> the plaza's side -> its front edge -> the bridge's side -> the Courier's doorstep rail.
func _rails() -> void:
	var r := 0.15
	var to := S.HALF_X + S.TOWER_OUT + 0.05
	var sxe := S.SIDE_STUB_X - r
	var hx := S.PLAZA_HX - r
	var bw := S.BRIDGE_WIDE_HW - r
	var bn := S.BRIDGE_HW - r
	var oc := S.BRIDGE_WIDE_O + r - r * sqrt(2.0)   # the chamfer's inner line meets x = bw here
	var front := S.PLAZA_OUT - r
	var o_end := S.BRIDGE_END + 0.3    # the Courier's own railing stands 0.3 m inside its doorstep's edge
	for sx in [-1.0, 1.0]:
		var pts := [Vector2(to, S.INNER_BACK + r), Vector2(sxe, S.INNER_BACK + r), Vector2(sxe, S.WALK_OUT - r),
			Vector2(hx, S.WALK_OUT - r), Vector2(hx, front), Vector2(bw, front), Vector2(bw, oc),
			Vector2(bn, oc + S.BRIDGE_WIDE_HW - S.BRIDGE_HW), Vector2(bn, o_end)]
		# an open stub head end (STUB_OPEN): two runs, ending / starting at its corner posts
		var runs: Array = [pts]
		if S.STUB_OPEN.has(sx):
			runs = [pts.slice(0, 2), pts.slice(2)]
		for run in runs:
			var path := PackedVector3Array()
			var s := ""
			for p in run:
				path.append(Vector3(sx * p.x, ys, p.y))
				s += " (%.2f, %.2f)" % [sx * p.x, -p.y]
			b.railing(path, RAIL_COL, RAIL_OPTS)
			print("[station plaza] railing at y %.1f, (x, d):%s" % [ys, s])


# -------------------------------------------------------------------------------------------
# furniture

## A tall lantern on a stepped plinth: plinth, fluted shaft, a lit head under a dark cap.
func _lantern(x: float, o: float) -> void:
	var psh := Callable(self, "kiosk_col")
	var h := S.LANTERN_H
	obox(x - 0.55, x + 0.55, ys, ys + 0.8, o - 0.55, o + 0.55, psh, 50.0)
	obox(x - 0.4, x + 0.4, ys + 0.8, ys + 1.25, o - 0.4, o + 0.4, psh, 50.0)
	obox(x - 0.13, x + 0.13, ys + 1.25, ys + h - 1.45, o - 0.13, o + 0.13, Callable(self, "bench_col"), 50.0)
	obox(x - 0.24, x + 0.24, ys + h - 1.45, ys + h - 1.3, o - 0.24, o + 0.24, Callable(self, "bench_col"), 50.0)
	obox(x - 0.26, x + 0.26, ys + h - 1.3, ys + h - 0.42, o - 0.26, o + 0.26, Callable(self, "lamp_col"), 50.0)
	obox(x - 0.38, x + 0.38, ys + h - 0.42, ys + h - 0.2, o - 0.38, o + 0.38, Callable(self, "bench_col"), 50.0)
	obox(x - 0.1, x + 0.1, ys + h - 0.2, ys + h, o - 0.1, o + 0.1, Callable(self, "bench_col"), 50.0)


## A stone bench facing +o: seat, two end blocks, a low back.
func _bench(x: float, o: float) -> void:
	var sh := Callable(self, "bench_col")
	var hl := 1.6
	obox(x - hl, x + hl, ys + 0.38, ys + 0.48, o - 0.3, o + 0.3, sh, 50.0)
	for sx in [-1.0, 1.0]:
		var xc: float = x + sx * (hl - 0.25)
		obox(xc - 0.18, xc + 0.18, ys, ys + 0.38, o - 0.26, o + 0.26, sh, 50.0)
	obox(x - hl, x + hl, ys + 0.48, ys + 0.95, o - 0.34, o - 0.24, sh, 50.0)


## THE STAND: a dark kiosk with a warm window toward +o, a counter, a short awning and a lamp.
func _kiosk() -> void:
	var ksh := Callable(self, "kiosk_col")
	var kx: float = S.KIOSK[0]
	var ko: float = S.KIOSK[1]
	var hwx: float = float(S.KIOSK_SIZE[0]) * 0.5
	var hd: float = float(S.KIOSK_SIZE[1]) * 0.5
	var kh: float = S.KIOSK_SIZE[2]
	var f := ko + hd
	obox(kx - hwx, kx + hwx, ys, ys + kh, ko - hd, f, ksh, 1.0)
	# the roof: a thin cap a little wider than the body
	obox(kx - hwx - 0.2, kx + hwx + 0.2, ys + kh, ys + kh + 0.22, ko - hd - 0.2, f + 0.2, Callable(self, "bench_col"), 50.0)
	# the window: a warm pane standing just proud of the front, framed by the dark body
	obox(kx - hwx + 0.55, kx + hwx - 0.55, ys + 1.05, ys + 2.35, f, f + 0.05, Callable(self, "lamp_mid_col"), 50.0)
	# the counter under it
	obox(kx - hwx + 0.3, kx + hwx - 0.3, ys + 0.95, ys + 1.05, f, f + 0.5, Callable(self, "kiosk_col"), 50.0)
	# the awning: a short sloped slab from the front wall
	var y_in := ys + 2.75
	var y_out := ys + 2.45
	var a0 := kx - hwx - 0.15
	var a1 := kx + hwx + 0.15
	var t := 0.1
	hexa([Vector3(a0, y_in - t, f), Vector3(a1, y_in - t, f), Vector3(a1, y_in, f), Vector3(a0, y_in, f),
		Vector3(a0, y_out - t, f + 1.6), Vector3(a1, y_out - t, f + 1.6), Vector3(a1, y_out, f + 1.6), Vector3(a0, y_out, f + 1.6)],
		Callable(self, "bench_col"))
	# the awning's lit valance edge and the small lamp under it
	obox(a0, a1, y_out - 0.32, y_out - t, f + 1.52, f + 1.6, Callable(self, "lamp_mid_col"), 50.0)
	obox(kx - 0.16, kx + 0.16, ys + 2.05, ys + 2.3, f + 0.95, f + 1.25, Callable(self, "lamp_col"), 50.0)
	obox(kx - 0.02, kx + 0.02, ys + 2.3, y_out - t - 0.02, f + 1.08, f + 1.12, Callable(self, "bench_col"), 50.0)
