extends RefCounted
## THE PLAZA, part "garage": THE FLIGHT GARAGE, an L-shaped building on the plaza (L2) in the lot's
## north-west corner, up to L4, and its roof, THE FLIGHT DECK shared by the casino and VALMONT.
## Plan: plaza/plan.gd (W_ARM, N_ARM, BAYS, LIFT, PAD, PARKED, MARKERS, deck_parapets()).
##
## FORM
##   two arms of plain heavy stone; on the faces toward the plaza (the west arm's east face, the
##   north arm's south face) a few giant HANGAR BAYS (Plan.BAYS, BAY_DEPTH deep): dark mouths, two
##   of them dimly lit inside with a parked car half seen. A cornice band under the deck's edge all
##   round, lighter strips on the outer corners. At the inner corner the LIFT TOWER, from the plaza
##   up through the deck LIFT_TOP m; a dark SLOT up its south face carries the lift's cab (the cab,
##   its gates and its light: plaza/actors/lift.gd); a small LANDING at deck level in front of it.
##   The deck: dark paving, bay lines and the landing pad painted in thin dull lines, low marker
##   lamps at the pad's corners (short lit lines), solid parapets on every open edge (openings at
##   the two necks; the lift tower closes the inner corner).
## LIGHT (painted, tower/paint.gd): the lit bays light their own floor, cheeks and back wall from a
##   strip under their lintel, and spill a little onto the plaza in front; the lift's light travels
##   with its cab (openworld/lift/lift.gd); the marker lamps light the deck round them.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Solid = preload("res://plaza/solid.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Car = preload("res://plaza/car.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Letters = preload("res://press/letters.gd")
const Lift = preload("res://openworld/lift/lift.gd")

const LIGHT_FOG := 0.45
const BAY_BACK := Color("#0b1215")
const BAY_LAMP := Color("#e6a560")
const MARKER := Color("#f2b56c")
const CORNER_W := 0.9

var b
var Y2 := 80.0
var Y4 := 244.0
var deck_srcs: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	Y2 = Plan.plaza_y()
	Y4 = Plan.deck_y()
	_arms()
	_bays()
	_cornice()
	_composition()
	_lift()
	_deck()
	_canopy()


# =====================================================================================
# the arms
# =====================================================================================

func _arms() -> void:
	var wall := Callable(Solid, "wall_col")
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var bd: float = Plan.BAY_DEPTH
	var xi: float = float(w[1]) - bd          # the west arm's core face (behind its bays)
	var di: float = float(n[2]) + bd          # the north arm's core face
	# west arm: the core (full length), the front layer toward the plaza (with the bays' holes)
	Solid.box(b, w[0], xi, Y2, Y4, w[2], w[3], wall, true, false)
	_front("w", xi, float(w[1]), float(w[2]), float(n[2]))
	# north arm: the core east of the west arm's core, the front layer
	Solid.box(b, xi, n[1], Y2, Y4, di, n[3], wall, true, false, 0.0, 0.0, "nse")
	_front("n", float(n[2]), di, xi, float(n[1]))
	# corner strips on the outer vertical corners: [x, d, sign x, sign d]
	var esh := Callable(Solid, "edge_col")
	var cs := [[w[0], w[2], -1.0, -1.0], [w[0], n[3], -1.0, 1.0], [n[1], n[3], 1.0, 1.0], [n[1], n[2], 1.0, -1.0], [w[1], w[2], 1.0, -1.0]]
	for c in cs:
		var x: float = c[0]
		var d: float = c[1]
		var sx: float = c[2]
		var sd: float = c[3]
		var xa: float = x - sx * CORNER_W
		var xb: float = x + sx * 0.08
		var da: float = d - sd * CORNER_W
		var db: float = d + sd * 0.08
		Solid.box(b, minf(xa, xb), maxf(xa, xb), Y2, Y4 - 1.4 - float(Plan.CORNICE[0]), minf(da, db), maxf(da, db), esh)


## The front layer of a face toward the plaza, with the hangar bays left open.
## face "w": the layer x v0 .. v1 (its face at v1, looking east), u = d from u0 to u1;
## face "n": the layer d v0 .. v1 (its face at v0, looking south), u = x from u0 to u1.
func _front(face: String, v0: float, v1: float, u0: float, u1: float) -> void:
	var wall := Callable(Solid, "wall_col")
	var bays: Array = []
	var cuts: Array = [u0, u1]
	for bay in Plan.BAYS:
		if bay[0] == face:
			bays.append(bay)
			cuts.append(float(bay[1]))
			cuts.append(float(bay[2]))
	cuts.sort()
	for i in cuts.size() - 1:
		var ua: float = cuts[i]
		var ub: float = cuts[i + 1]
		if ub - ua < 0.01:
			continue
		var um := (ua + ub) * 0.5
		var holes: Array = []
		for bay in bays:
			if um > float(bay[1]) and um < float(bay[2]):
				holes.append([Y2 + float(bay[3]), Y2 + float(bay[4])])
		holes.sort_custom(func(p, q): return p[0] < q[0])
		var y := Y2
		var spans: Array = []
		for hl in holes:
			if hl[0] > y + 0.01:
				spans.append([y, hl[0]])
			y = hl[1]
		if y < Y4 - 0.01:
			spans.append([y, Y4])
		for sp in spans:
			if face == "w":
				Solid.box(b, v0, v1, sp[0], sp[1], ua, ub, wall, true, true, 0.0, 0.0, "ensw")
			else:
				Solid.box(b, ua, ub, sp[0], sp[1], v0, v1, wall, true, true, 0.0, 0.0, "nsew")


# =====================================================================================
# the hangar bays
# =====================================================================================

func _bays() -> void:
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var bd: float = Plan.BAY_DEPTH
	for bay in Plan.BAYS:
		var face: String = bay[0]
		var u0: float = bay[1]
		var u1: float = bay[2]
		var y0: float = Y2 + float(bay[3])
		var y1: float = Y2 + float(bay[4])
		var lit: float = bay[5]
		# the back: a dark panel a hair in front of the core's face
		var nrm: Vector3
		var o: Vector3          # a point on the back plane
		var ua: Vector3         # unit along u (world)
		var into: Vector3       # unit into the bay from the mouth
		if face == "w":
			nrm = Kit.N_EAST
			o = Vector3(float(w[1]) - bd + 0.03, 0, 0)
			ua = Vector3(0, 0, -1)
			into = Vector3(-1, 0, 0)
		else:
			nrm = Kit.N_SOUTH
			o = Vector3(0, 0, -(float(n[2]) + bd - 0.03))
			ua = Vector3(1, 0, 0)
			into = Vector3(0, 0, -1)
		var p00 := _bay_pt(face, o, u0, y0)
		var p10 := _bay_pt(face, o, u1, y0)
		b.quad(p00, p10, p10 + Vector3(0, y1 - y0, 0), p00 + Vector3(0, y1 - y0, 0), BAY_BACK, nrm)
		if lit <= 0.0:
			continue
		# the lit strip under the lintel, a little inside the mouth, and its light
		var um := (u0 + u1) * 0.5
		var mouth := _bay_pt(face, o, um, y1) - into * (bd - 1.2)
		var srcs := [Paint.point(mouth + Vector3(0, -1.0, 0) + into * 1.5, 16.0, 0.5 * lit, Light.WARM, 0.5)]
		b.fog = LIGHT_FOG
		var su := ua * ((u1 - u0) * 0.5 - 1.0)
		var sd := into * 0.6
		var c0 := mouth - su - sd + Vector3(0, -0.02, 0)
		var c1 := mouth + su - sd + Vector3(0, -0.02, 0)
		b.quad(c0, c1, c1 + into * 1.2, c0 + into * 1.2, BAY_LAMP.lerp(Plan.DEEP, 0.4 * (1.0 - lit)), Vector3.DOWN)
		b.fog = 1.0
		var back0 := _bay_pt(face, o, u0, y0)
		var mouth0 := back0 - into * bd
		# floor, back wall, the two cheeks
		Paint.spill(b, mouth0 + Vector3(0, 0.01, 0), ua * (u1 - u0), into * bd, 20, 8, Vector3.UP, srcs, 0.04, LIGHT_FOG)
		Paint.spill(b, back0, ua * (u1 - u0), Vector3(0, y1 - y0, 0), 20, 16, nrm, srcs, 0.05, LIGHT_FOG)
		Paint.spill(b, mouth0, into * bd, Vector3(0, y1 - y0, 0), 8, 16, ua, srcs, 0.05, LIGHT_FOG)
		Paint.spill(b, mouth0 + ua * (u1 - u0), into * bd, Vector3(0, y1 - y0, 0), 8, 16, -ua, srcs, 0.05, LIGHT_FOG)
		# a soft spill on the floor in front of the mouth (the plaza-level bay)
		if bay[3] < 0.5:
			Paint.spill(b, mouth0 - into * 10.0 + Vector3(0, 0.012, 0), ua * (u1 - u0), into * 10.0, 20, 10, Vector3.UP,
				[Paint.point(mouth0 + ua * ((u1 - u0) * 0.5) + Vector3(0, 3.0, 0), 12.0, 0.25 * lit, Light.WARM, 0.5)], 0.03, LIGHT_FOG)
		# a parked machine half seen, nose toward the mouth
		var cp := _bay_pt(face, o, um - 2.5, y0) - into * (bd * 0.45)
		var yaw := PI * 0.5 if face == "w" else PI
		Car.build(b, cp, yaw, 1, 0.0)


func _bay_pt(face: String, o: Vector3, u: float, y: float) -> Vector3:
	if face == "w":
		return Vector3(o.x, y, -u)
	return Vector3(u, y, o.z)


# =====================================================================================
# cornice
# =====================================================================================

func _cornice() -> void:
	var esh := Callable(Solid, "edge_col")
	var o: float = Plan.CORNICE[1]
	var y1 := Y4 - 1.4
	var y0: float = y1 - float(Plan.CORNICE[0])
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	# the west arm's band stops at the lift tower (its slot is cut beside the inner corner)
	Solid.box(b, float(w[0]) - o, float(w[1]) + o, y0, y1, float(w[2]) - o, float(Plan.LIFT[2]), esh)
	Solid.box(b, float(w[0]) - o, float(Plan.LIFT[0]), y0, y1, float(Plan.LIFT[2]), float(n[2]) - 0.01, esh)
	Solid.box(b, float(w[0]) - o, float(n[1]) + o, y0, y1, float(n[2]) - o, float(n[3]) + o, esh)


# =====================================================================================
# the lift tower
# =====================================================================================

## The tower, with the lift's SLOT cut into its south face (Plan.SLOT on x ROUTE_X; the cab, its gates
## and its light are the actor plaza/actors/lift.gd = openworld/lift/lift.gd), and the small upper
## LANDING at deck level in front of the slot.
func _lift() -> void:
	var l: Array = Plan.LIFT
	var top: float = Y4 + Plan.LIFT_TOP
	var psh := Callable(Solid, "pier_col")
	var esh := Callable(Solid, "edge_col")
	var spec: Dictionary = Plan.lift_spec()
	var sx0: float = Plan.ROUTE_X - float(Plan.SLOT[0]) * 0.5
	var sx1: float = Plan.ROUTE_X + float(Plan.SLOT[0]) * 0.5
	var sd1: float = float(l[2]) + float(Plan.SLOT[1])
	var st: float = spec["top"]
	# the mass round the slot: west and east of it, behind it, above it
	Solid.box(b, l[0], sx0, Y2, top, l[2], l[3], psh, false, false, 0.0, 0.0, "nsw")
	Solid.box(b, sx1, l[1], Y2, top, l[2], l[3], psh, false, false, 0.0, 0.0, "nse")
	Solid.box(b, sx0, sx1, Y2, top, sd1, l[3], psh, false, false, 0.0, 0.0, "n")
	Solid.box(b, sx0, sx1, st, top, l[2], sd1, psh, false, false, 0.0, 0.0, "s")
	# the cheeks a dark lining (the cab's amber spill on them stays amber, not grey on a light edge)
	var cheek := func(p: Vector3, nn: Vector3) -> Color:
		return Plan.stone_col(Plan.DEEP.lerp(Plan.PIER, 0.55), p, nn)
	Lift.draw_slot(b, spec, cheek)
	Solid.box(b, float(l[0]) - 0.4, float(l[1]) + 0.4, top, top + 0.8, float(l[2]) - 0.4, float(l[3]) + 0.4, esh)
	# the lit word over the slot's head on the tower's top band (the tower says LIFT from far, and
	# frames the upper door seen from the deck)
	var sy: float = st + 0.5
	b.fog = LIGHT_FOG
	Letters.emit(b, Plan.LIFT_SIGN, Vector3(Plan.ROUTE_X, sy, -(float(l[2]) - 0.03)), Kit.N_SOUTH, Plan.LIFT_SIGN_H, Plan.LIT_HOT, {"wide": 0.85})
	b.glow(Vector3(Plan.ROUTE_X, sy + Plan.LIFT_SIGN_H * 0.5, -(float(l[2]) - 0.4)), 4.5, Plan.LIT, 0.2, 2.0, LIGHT_FOG, 1.4, 0.5)
	# the far mark: the same word as a tall column on the face east of the slot (the strip the main
	# canyon sees from due south and from the south-east; the west arm and the canopy hide the rest),
	# letters as large as that strip allows
	var bx0: float = sx1 + Plan.LIFT_BLADE[0]
	var bx1: float = float(l[1]) - Plan.LIFT_BLADE[0]
	var bh: float = Plan.LIFT_BLADE[1]
	var wopt := {"wide": 0.85}
	while bh > 1.0 and _widest(Plan.LIFT_SIGN, bh, wopt) > bx1 - bx0:
		bh -= 0.05
	var gap: float = bh * 0.22
	var col_h: float = Plan.LIFT_SIGN.length() * bh + (Plan.LIFT_SIGN.length() - 1) * gap
	var btop: float = Y4 - float(Plan.LIFT_BLADE[2])
	Letters.emit_column(b, Plan.LIFT_SIGN, Vector3((bx0 + bx1) * 0.5, btop, -(float(l[2]) - 0.03)), Kit.N_SOUTH, bh, Plan.LIT_HOT, {"gap": gap, "wide": 0.85})
	b.glow(Vector3((bx0 + bx1) * 0.5, btop - col_h * 0.5, -(float(l[2]) - 0.5)), 4.0, Plan.LIT, 0.2, 2.0, LIGHT_FOG, 1.0, col_h / 8.0)
	b.fog = 1.0
	# the upper landing: a slab at deck level from the west arm's edge to the parapets (Plan.deck_parapets())
	var lx0: float = Plan.W_ARM[1]
	var lx1: float = Plan.LANDING[0]
	var ld0: float = Plan.LANDING[1]
	Solid.box(b, lx0, lx1, Y4 - 1.2, Y4, ld0, l[2], Callable(Solid, "wall_col"), false, true, 0.0, 0.0, "nse")
	b.quad(Vector3(float(Plan.W_ARM[1]) - 0.01, Y4 + 0.01, -ld0), Vector3(lx1, Y4 + 0.01, -ld0), Vector3(lx1, Y4 + 0.01, -float(l[2])),
		Vector3(float(Plan.W_ARM[1]) - 0.01, Y4 + 0.01, -float(l[2])), Plan.FLOOR, Kit.N_UP)


## The widest letter of a word at letter height h.
static func _widest(text: String, h: float, opts: Dictionary) -> float:
	var w := 0.0
	for i in text.length():
		w = maxf(w, Letters.width(text[i], h, opts))
	return w


# =====================================================================================
# the deck
# =====================================================================================

func _deck() -> void:
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var y := Y4 + 0.01
	for r in [[w[0], w[1], w[2], n[2]], [w[0], n[1], n[2], n[3]]]:
		b.quad(Vector3(r[0], y, -float(r[2])), Vector3(r[1], y, -float(r[2])), Vector3(r[1], y, -float(r[3])), Vector3(r[0], y, -float(r[3])), Plan.FLOOR, Kit.N_UP)
	# painted lines: the landing pad's outline and centre line, the north row's bay dividers and front line
	var p: Array = Plan.PAD
	_rect_lines(float(p[0]), float(p[1]), float(p[2]), float(p[3]), 0.35)
	_rect_lines(float(p[0]) + 1.2, float(p[1]) - 1.2, float(p[2]) + 1.2, float(p[3]) - 1.2, 0.15)
	_line(Vector2((float(p[0]) + float(p[1])) * 0.5, float(p[2]) + 4.0), Vector2((float(p[0]) + float(p[1])) * 0.5, float(p[3]) - 4.0), 0.35)
	_line(Vector2(float(p[0]) + 3.0, (float(p[2]) + float(p[3])) * 0.5), Vector2(float(p[1]) - 3.0, (float(p[2]) + float(p[3])) * 0.5), 0.35)
	var bl: Array = Plan.BAY_LINES
	var d0: float = bl[1]
	for x in bl[0]:
		_line(Vector2(float(x), d0), Vector2(float(x), float(n[3]) - Plan.PARAPET_T), 0.2)
	_line(Vector2(-46.0, d0), Vector2(float(n[1]) - Plan.PARAPET_T, d0), 0.2)
	# the west arm's bay for the car parked across it
	_rect_lines(-57.3, -43.0, 34.0, 42.0, 0.2)
	_rect_lines(-57.3, -43.0, 24.0, 32.0, 0.2)
	# marker lamps at the pad's corners: short low lit bars, and their light on the deck
	deck_srcs = []
	for m in Plan.MARKERS:
		var a := Vector3(float(m[0]), Y4 + 0.12, -float(m[1]))
		var c := Vector3(float(m[2]), Y4 + 0.12, -float(m[3]))
		Solid.box(b, minf(a.x, c.x), maxf(a.x, c.x), Y4, Y4 + 0.12, minf(-a.z, -c.z) - 0.12, maxf(-a.z, -c.z) + 0.12, Callable(Solid, "pier_col"))
		b.fog = LIGHT_FOG
		b.quad(Vector3(a.x, Y4 + 0.125, a.z + 0.08), Vector3(c.x, Y4 + 0.125, c.z + 0.08), Vector3(c.x, Y4 + 0.125, c.z - 0.08), Vector3(a.x, Y4 + 0.125, a.z - 0.08), MARKER, Kit.N_UP)
		b.fog = 1.0
		deck_srcs.append(Paint.segment(a + Vector3(0, 0.4, 0), c + Vector3(0, 0.4, 0), 6.0, 0.5, Light.WARM, 0.5))
	_neck_lamps()
	for c in Plan.CANOPY:
		var cx0: float = c[0]
		var cx1: float = c[1]
		var cd0: float = c[2]
		var cd1: float = c[3]
		var yc: float = Y4 + Plan.CANOPY_Y - 0.3
		if cx1 - cx0 > cd1 - cd0:
			deck_srcs.append(Paint.segment(Vector3(cx0 + 2.0, yc, -(cd0 + cd1) * 0.5), Vector3(cx1 - 2.0, yc, -(cd0 + cd1) * 0.5), 9.0, 0.32, Light.WARM, 0.5))
		else:
			deck_srcs.append(Paint.segment(Vector3((cx0 + cx1) * 0.5, yc, -(cd0 + 2.0)), Vector3((cx0 + cx1) * 0.5, yc, -(cd1 - 2.0)), 9.0, 0.32, Light.WARM, 0.5))
	for pc in Plan.PARKED:
		if float(pc[3]) > 0.0:
			var fwd := Vector3(sin(deg_to_rad(float(pc[2]))), 0, -cos(deg_to_rad(float(pc[2]))))
			deck_srcs.append(Paint.point(Vector3(float(pc[0]), Y4 + 1.0, -float(pc[1])) + fwd * 6.5, 5.5, 0.4, Light.WARM, 0.5))
	var w0: float = w[0]
	var n3: float = n[3]
	Paint.spill(b, Vector3(w0, Y4, -float(w[2])), Vector3(28.0, 0, 0), Vector3(0, 0, -(n3 - float(w[2]))), 56, 148, Vector3.UP, deck_srcs, 0.03, LIGHT_FOG)
	Paint.spill(b, Vector3(-30.0, Y4, -float(n[2])), Vector3(float(n[1]) + 30.0, 0, 0), Vector3(0, 0, -(n3 - float(n[2]))), 92, 56, Vector3.UP, deck_srcs, 0.03, LIGHT_FOG)
	# the parapets
	for r in Plan.deck_parapets():
		_parapet(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	# the parked cars (two with their lamps still on) and one coming down over the pad
	var i := 0
	for pc in Plan.PARKED:
		var cp := Vector3(float(pc[0]), Y4, -float(pc[1]))
		Car.build(b, cp, deg_to_rad(float(pc[2])), i % 2, float(pc[3]), _key_at(cp), float(pc[3]))
		i += 1
	var ar: Array = Plan.ARRIVING
	var ap := Vector3(float(ar[0]), Y4 + float(ar[2]), -float(ar[1]))
	Car.build(b, ap, deg_to_rad(float(ar[3])), 0, 1.0, _key_at(ap), 0.6, true)


func _line(a: Vector2, c: Vector2, wd: float) -> void:
	var y := Y4 + 0.02
	var dv := (c - a).normalized()
	var pv := Vector2(-dv.y, dv.x) * (wd * 0.5)
	b.quad(Vector3(a.x + pv.x, y, -(a.y + pv.y)), Vector3(c.x + pv.x, y, -(c.y + pv.y)), Vector3(c.x - pv.x, y, -(c.y - pv.y)),
		Vector3(a.x - pv.x, y, -(a.y - pv.y)), Plan.LINE, Kit.N_UP)


func _rect_lines(x0: float, x1: float, d0: float, d1: float, wd: float) -> void:
	_line(Vector2(x0, d0), Vector2(x1, d0), wd)
	_line(Vector2(x0, d1), Vector2(x1, d1), wd)
	_line(Vector2(x0, d0), Vector2(x0, d1), wd)
	_line(Vector2(x1, d0), Vector2(x1, d1), wd)


func par_sh(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.wall_base(n), p, n), 1.0, deck_srcs, p, n)


func cap_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Paint.shade(Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.42), 1.0, deck_srcs, p, n)


func _parapet(x0: float, x1: float, d0: float, d1: float) -> void:
	var y1: float = Y4 + Plan.PARAPET_H
	var ct: float = Plan.CAP_T
	var co: float = Plan.CAP_O
	Solid.box(b, x0, x1, Y4, y1 - ct, d0, d1, Callable(self, "par_sh"), false, false, 0.0, 4.0)
	Solid.box(b, x0 - co, x1 + co, y1 - ct, y1, d0 - co, d1 + co, Callable(self, "cap_sh"), true, true, 0.0, 4.0)


## The direction (world) from a point toward the nearest deck light: what a car's light side faces.
func _key_at(p: Vector3) -> Vector3:
	var best := 1e9
	var key := Light.SKY
	var cands: Array = []
	for l in Plan.NECK_LAMPS:
		cands.append(Vector3(float(l[0]), Y4 + Plan.NECK_LAMP_H - 1.0, -float(l[1])))
	for c in Plan.CANOPY:
		cands.append(Vector3(clampf(p.x, float(c[0]), float(c[1])), Y4 + Plan.CANOPY_Y, clampf(p.z, -float(c[3]), -float(c[2]))))
	for q: Vector3 in cands:
		var dd := Vector2(q.x - p.x, q.z - p.z).length()
		if dd < best:
			best = dd
			key = (q - p - Vector3(0, 1.2, 0)).normalized()
	return key


# =====================================================================================
# the faces' composition: piers, reveals, the sign
# =====================================================================================

## A box on a face in (u, out, y): u along the face, out from the face's plane outward.
func _fbox(face: String, u0: float, u1: float, o0: float, o1: float, y0: float, y1: float, sh, top := true, bottom := true, all := false) -> void:
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	match face:
		"w":
			Solid.box(b, float(w[1]) + o0, float(w[1]) + o1, y0, y1, u0, u1, sh, top, bottom, 0.0, 0.0, "nsew" if all else "nse")
		"n":
			Solid.box(b, u0, u1, y0, y1, float(n[2]) - o1, float(n[2]) - o0, sh, top, bottom, 0.0, 0.0, "nsew" if all else "sew")
		"ww":
			Solid.box(b, float(w[0]) - o1, float(w[0]) - o0, y0, y1, u0, u1, sh, top, bottom, 0.0, 0.0, "nsew" if all else "nsw")
		"nn":
			Solid.box(b, u0, u1, y0, y1, float(n[3]) + o0, float(n[3]) + o1, sh, top, bottom, 0.0, 0.0, "nsew" if all else "new")


func _composition() -> void:
	var psh := Callable(Solid, "pier_col")
	var esh := Callable(Solid, "edge_col")
	var pw: Array = Plan.PIER_W
	var pp: Array = Plan.PIER_P
	var ph: Array = Plan.PIER_HEAD
	for pr in Plan.PIERS:
		var f: String = pr[0]
		var u: float = pr[1]
		var y0: float = Y2 if f.length() == 1 else Plan.ground_y()
		var h0: float = float(pw[0]) * 0.5
		var h1: float = float(pw[1]) * 0.5
		_fbox(f, u - h0, u + h0, 0.0, pp[0], y0, Y4, psh, false, false)
		_fbox(f, u - h1, u + h1, 0.0, pp[1], y0, Y4, psh, false, false)
		# the blunt stepped head over the deck's edge
		_fbox(f, u - h0, u + h0, 0.0, pp[1], Y4, Y4 + float(ph[0]), esh, true, true, true)
		_fbox(f, u - h1, u + h1, 0.0, float(pp[1]) - 0.5, Y4 + float(ph[0]), Y4 + float(ph[1]), esh, true, false, true)
	# the bays' stepped reveals: two frames round each mouth
	for bay in Plan.BAYS:
		var f: String = bay[0]
		var u0: float = bay[1]
		var u1: float = bay[2]
		var y0: float = Y2 + float(bay[3])
		var y1: float = Y2 + float(bay[4])
		var k := 0
		for rv in Plan.REVEAL:
			var wd: float = rv[0]
			var pr: float = rv[1]
			var sh := psh if k == 1 else Callable(Solid, "wall_col")
			var ins := 0.0 if k == 0 else 0.0
			var e: float = wd if k == 0 else float(Plan.REVEAL[1][0])
			# sides
			_fbox(f, u0 - e, u0 - ins, 0.0, pr, maxf(Y2, y0 - (e if y0 > Y2 + 0.5 else 0.0)), y1 + e, sh, false, y0 > Y2 + 0.5)
			_fbox(f, u1 + ins, u1 + e, 0.0, pr, maxf(Y2, y0 - (e if y0 > Y2 + 0.5 else 0.0)), y1 + e, sh, false, y0 > Y2 + 0.5)
			# head and (above the plaza) sill
			_fbox(f, u0, u1, 0.0, pr, y1, y1 + e, sh, true, true)
			if y0 > Y2 + 0.5:
				_fbox(f, u0, u1, 0.0, pr, y0 - e, y0, sh, true, true)
			k += 1
	_sign()


func _sign() -> void:
	var s: Array = Plan.SIGN_SLAB
	var x0: float = s[0]
	var x1: float = s[1]
	var pr: float = s[2]
	var y0: float = Y2 + float(s[3])
	var y1: float = Y2 + float(s[4])
	var dface: float = float(Plan.N_ARM[2]) - pr
	var xc := (x0 + x1) * 0.5
	var col_h: float = Plan.SIGN.length() * Plan.SIGN_H + (Plan.SIGN.length() - 1) * 1.6
	var top := (y0 + y1) * 0.5 + col_h * 0.5
	var srcs := [Paint.segment(Vector3(xc, top - 3.0, -dface + 1.5), Vector3(xc, top - col_h + 3.0, -dface + 1.5), 7.0, 0.55, Light.WARM, 0.5)]
	var slab_sh := func(p: Vector3, nn: Vector3) -> Color:
		if absf(nn.y) > 0.5:
			return Plan.DEEP
		return Paint.shade(Plan.stone_col(Plan.DEEP.lerp(Plan.WALL, 0.5), p, nn), 1.0, srcs, p, nn)
	_fbox("n", x0, x1, 0.0, pr, y0, y1, slab_sh, true, true)
	# a thin lighter frame line round the slab's front
	var esh := Callable(Solid, "edge_col")
	_fbox("n", x0, x0 + 0.35, pr, pr + 0.1, y0, y1, esh, true, true, true)
	_fbox("n", x1 - 0.35, x1, pr, pr + 0.1, y0, y1, esh, true, true, true)
	b.fog = LIGHT_FOG
	Letters.emit_column(b, Plan.SIGN, Vector3(xc, top, -(dface - 0.03)), Kit.N_SOUTH, Plan.SIGN_H, Plan.LIT_HOT, {"gap": 1.6, "wide": 0.85})
	b.glow(Vector3(xc, top - col_h * 0.5, -(dface - 0.5)), 7.0, Plan.LIT, 0.22, 2.0, LIGHT_FOG, 1.0, col_h / 14.0)
	b.fog = 1.0


# =====================================================================================
# the canopy and the necks' lamps
# =====================================================================================

func _canopy() -> void:
	var t: float = Plan.CANOPY_T
	var yc: float = Y4 + Plan.CANOPY_Y
	var csh := Callable(self, "cap_sh")
	var l: Array = Plan.LIFT
	var k := 0
	for c in Plan.CANOPY:
		var x0: float = c[0]
		var x1: float = c[1]
		var d0: float = c[2]
		var d1: float = c[3]
		Solid.box(b, x0, x1, yc, yc + t, d0, d1, csh, true, true, 0.0, 4.0)
		# a lit soffit line along its middle and a thin lit line along the open fascia
		b.fog = LIGHT_FOG
		var along_x := x1 - x0 > d1 - d0
		if along_x:
			var dm := (d0 + d1) * 0.5
			b.quad(Vector3(x0 + 1.0, yc - 0.02, -(dm - 0.25)), Vector3(x1 - 1.0, yc - 0.02, -(dm - 0.25)), Vector3(x1 - 1.0, yc - 0.02, -(dm + 0.25)),
				Vector3(x0 + 1.0, yc - 0.02, -(dm + 0.25)), Plan.LIT_HOT, Vector3.DOWN)
			b.quad(Vector3(x0 + 0.5, yc + 0.22, -(d0 - 0.02)), Vector3(x1 - 0.5, yc + 0.22, -(d0 - 0.02)), Vector3(x1 - 0.5, yc + 0.34, -(d0 - 0.02)),
				Vector3(x0 + 0.5, yc + 0.34, -(d0 - 0.02)), Plan.LIT, Kit.N_SOUTH)
		else:
			var xm := (x0 + x1) * 0.5
			b.quad(Vector3(xm - 0.25, yc - 0.02, -(d0 + 1.0)), Vector3(xm + 0.25, yc - 0.02, -(d0 + 1.0)), Vector3(xm + 0.25, yc - 0.02, -(d1 - 1.0)),
				Vector3(xm - 0.25, yc - 0.02, -(d1 - 1.0)), Plan.LIT_HOT, Vector3.DOWN)
			b.quad(Vector3(x0 - 0.02, yc + 0.22, -(d0 + 0.5)), Vector3(x0 - 0.02, yc + 0.22, -(d1 - 0.5)), Vector3(x0 - 0.02, yc + 0.34, -(d1 - 0.5)),
				Vector3(x0 - 0.02, yc + 0.34, -(d0 + 0.5)), Plan.LIT, Kit.N_WEST)
		b.fog = 1.0
		# slim posts along the open side
		for q in _canopy_posts(c):
			Solid.box(b, q.x - 0.25, q.x + 0.25, Y4, yc, q.y - 0.25, q.y + 0.25, Callable(Solid, "pier_col"), false, false)
		k += 1


## The canopy's posts (x, d) along its open side.
static func _canopy_posts(c: Array) -> Array:
	var out: Array = []
	var x0: float = c[0]
	var x1: float = c[1]
	var d0: float = c[2]
	var d1: float = c[3]
	if x1 - x0 > d1 - d0:
		var n := int(ceil((x1 - x0 - 2.0) / Plan.CANOPY_POST))
		for i in n + 1:
			out.append(Vector2(lerpf(x0 + 1.0, x1 - 1.0, float(i) / n), d0 + 1.0))
	else:
		var n := int(ceil((d1 - d0 - 2.0) / Plan.CANOPY_POST))
		for i in n + 1:
			out.append(Vector2(x0 + 1.0, lerpf(d0 + 1.0, d1 - 1.0, float(i) / n)))
	return out


func _neck_lamps() -> void:
	var h: float = Plan.NECK_LAMP_H
	for l in Plan.NECK_LAMPS:
		var x: float = l[0]
		var d: float = l[1]
		deck_srcs.append(Paint.point(Vector3(x, Y4 + 3.0, -d), 11.0, 0.45, Light.WARM, 0.6))
		var psh := Callable(Solid, "pier_col")
		Solid.box(b, x - 0.8, x + 0.8, Y4, Y4 + 1.0, d - 0.8, d + 0.8, psh, true, false)
		Solid.box(b, x - 0.45, x + 0.45, Y4 + 1.0, Y4 + h - 1.6, d - 0.45, d + 0.45, psh, false, false)
		b.fog = LIGHT_FOG
		var glass := func(_p: Vector3, _n: Vector3) -> Color: return Color("#f3b96f")
		Solid.box(b, x - 0.42, x + 0.42, Y4 + h - 1.6, Y4 + h - 0.4, d - 0.42, d + 0.42, glass, false, false)
		b.fog = 1.0
		Solid.box(b, x - 0.7, x + 0.7, Y4 + h - 0.4, Y4 + h, d - 0.7, d + 0.7, Callable(Solid, "edge_col"))
		b.glow(Vector3(x, Y4 + h - 1.0, -d), 2.0, Plan.LIT, 0.3, 2.0, LIGHT_FOG)
