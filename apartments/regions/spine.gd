extends RefCounted
## THE MONTFORT, part SPINE: the lift, layer_y(L1) .. L8 + SPINE_HEAD. A named add-on that crosses
## every seam (base, block, tower), so it has its own file; pass 4 adds the stops' lit surrounds,
## the galleries' rails and the cab (openworld/lift/lift.gd, Plan.lift_spec()).
## FORM: the SPINE (x 24..32, d -28..-12) standing proud in the lift court against the tower's east
##   wall, its dark SLOT (Plan.lift_slot(), 8 x 4, open east) cut clean from L1 to slot_top(), the
##   machine head above it beside the belvedere; the court's walls in shadow (sheets 1 cm inside,
##   L1 to the cornice: above it the attic's own faces close the court); the LANDING GALLERIES
##   (Plan.gallery_rects()) as slabs, their doorways dim-lit.
## LIGHT: the doorways (dim). The east face's composition is the court + the spine + the slabs +
##   the two runs flanking the spine on the tower (regions/tower.gd), never a single dark slot.

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Paint = preload("res://tower/paint.gd")

var k


func build(b) -> void:
	k = Parts.new(b)
	var l1 := Plan.layer_y(Plan.L1)
	var l8 := Plan.layer_y(Plan.L8)
	var pier := Callable(k, "pier_col")
	var s: Array = Plan.lift_slot()
	var sx0: float = Plan.SPINE_X.x
	var sx1: float = Plan.SPINE_X.y
	var st := Plan.slot_top()
	var yh := l8 + Plan.SPINE_HEAD
	k.box(sx0, sx1, l1, yh, Plan.SPINE_D.x, s[2], pier)
	k.box(sx0, sx1, l1, yh, s[3], Plan.SPINE_D.y, pier)
	k.box(sx0, s[0], l1, st, s[2], s[3], Plan.DEEP)
	k.box(sx0, sx1, st, yh, s[2], s[3], pier)
	# the machine head's cap
	k.box(sx0 - 0.6, sx1 + 0.6, yh, yh + 1.0, Plan.SPINE_D.x - 0.6, Plan.SPINE_D.y + 0.6, pier)
	_court_shadow()
	k.edges(sx0, sx1, Plan.SPINE_D.x, Plan.SPINE_D.y, l1, yh, 1.0, -1.0)
	k.edges(sx0, sx1, Plan.SPINE_D.x, Plan.SPINE_D.y, l1, yh, 1.0, 1.0)

	# the landing galleries (slabs; rails and colliders in pass 4) and their doorways
	for g in Plan.gallery_rects():
		var gy: float = g["y"]
		for r in g["rects"]:
			k.box(r.position.x, r.end.x, gy - Plan.GALLERY_T, gy, r.position.y, r.end.y, pier)
		if gy < l8 - 1.0:
			var dr: Rect2 = g["door"]
			k.lit_quad_e(dr.end.x + 0.03, dr.position.y, dr.end.y, gy, gy + 5.0, Plan.LIT, 0.5)
	# the lift's door at L4 (the lobby stop): its lit surround (pass 4 repeats it at every stop)
	_surround(Plan.entry_y())
	_passage_light()


## The lit surround of the lift's door at the stop y, on the spine's east face round the slot's
## mouth (Plan.lift_slot(): x 28..32, d -24..-16; openworld/lift/lift.gd draws the gates and the
## cab INSIDE the slot, so nothing here enters it): two bronze jambs and a head standing 0.6 proud,
## a lit strip down each jamb's inner edge, a lit floor-dial plate on the head, a small halo, the
## warm spill on the gallery floor in front.
func _surround(y: float) -> void:
	var s: Array = Plan.lift_slot()
	var x := Plan.SPINE_X.y
	var jw := Plan.SURROUND.x
	var h := Plan.SURROUND.y
	var hh := Plan.SURROUND.z
	var d0: float = s[2]
	var d1: float = s[3]
	var br := Callable(k, "bronze_col")
	k.box(x, x + 0.6, y, y + h, d0 - jw, d0, br, true, false)
	k.box(x, x + 0.6, y, y + h, d1, d1 + jw, br, true, false)
	k.box(x, x + 0.7, y + h, y + h + hh, d0 - jw - 0.3, d1 + jw + 0.3, br)
	# lit inner edges of the jambs and the dial plate
	k.lit_quad_e(x + 0.62, d0 - 0.45, d0 - 0.1, y + 0.2, y + h - 0.3, Plan.LIT, 0.8)
	k.lit_quad_e(x + 0.62, d1 + 0.1, d1 + 0.45, y + 0.2, y + h - 0.3, Plan.LIT, 0.8)
	var dm := (d0 + d1) * 0.5
	k.lit_quad_e(x + 0.72, dm - 1.3, dm + 1.3, y + h + 0.35, y + h + hh - 0.35, Plan.LIT_HOT, 0.9)
	k.halo(Vector3(x + 1.2, y + h + hh * 0.5, -dm), 3.0, Plan.LIT, 0.16)
	# the warm spill on the gallery floor and the spine's face round it (model B)
	var srcs := [Paint.segment(Vector3(x + 0.8, y + 0.5, -(d0 - 0.3)), Vector3(x + 0.8, y + h, -(d0 - 0.3)), 7.0, 0.55, Plan.LIT),
		Paint.segment(Vector3(x + 0.8, y + 0.5, -(d1 + 0.3)), Vector3(x + 0.8, y + h, -(d1 + 0.3)), 7.0, 0.55, Plan.LIT),
		Paint.point(Vector3(x + 1.0, y + h + hh * 0.5, -dm), 6.0, 0.5, Plan.LIT)]
	var g: Rect2 = Plan.gallery_at(y)["rects"][0]
	Paint.spill(b_of(), Vector3(g.position.x, y, -g.position.y), Vector3(g.size.x, 0, 0), Vector3(0, 0, -g.size.y), 16, 36, Vector3.UP, srcs, 0.04)
	for r in [[Plan.SPINE_D.x, d0 - jw], [d1 + jw, Plan.SPINE_D.y]]:
		Paint.spill(b_of(), Vector3(x, y, -float(r[0])), Vector3(0, 0, -(float(r[1]) - float(r[0]))), Vector3(0, h + hh + 4.0, 0), 4, 14, Vector3(1, 0, 0), srcs, 0.05)


## The lift passage (Plan.PASS) seen from the gallery and the terrace: a dim warm strip along its
## ceiling and its light on the floor, so the way to the lift reads as a lit door, not a dark hole.
func _passage_light() -> void:
	var p := Plan.PASS
	var y := Plan.entry_y()
	var yh := y + Plan.PASS_H
	var xm := p.get_center().x
	var a := Vector3(xm, yh - 0.05, -p.position.y)
	var c := Vector3(xm, yh - 0.05, -p.end.y)
	b_of().quad(Vector3(xm - 0.4, yh - 0.04, -p.position.y - 0.5), Vector3(xm + 0.4, yh - 0.04, -p.position.y - 0.5),
		Vector3(xm + 0.4, yh - 0.04, -p.end.y + 0.5), Vector3(xm - 0.4, yh - 0.04, -p.end.y + 0.5), Plan.LIT_HOT.darkened(0.15), Kit.N_DOWN)
	var srcs := [Paint.segment(a + Vector3(0, 0, -0.5), c + Vector3(0, 0, 0.5), 8.0, 0.45, Plan.LIT)]
	Paint.spill(b_of(), Vector3(p.position.x, y, -p.position.y), Vector3(p.size.x, 0, 0), Vector3(0, 0, -p.size.y), 8, 12, Vector3.UP, srcs, 0.04)
	Paint.spill(b_of(), Vector3(p.position.x, y, -p.position.y), Vector3(0, 0, -p.size.y), Vector3(0, Plan.PASS_H, 0), 12, 10, Vector3(1, 0, 0), srcs, 0.04)
	Paint.spill(b_of(), Vector3(p.end.x, y, -p.end.y), Vector3(0, 0, p.size.y), Vector3(0, Plan.PASS_H, 0), 12, 10, Vector3(-1, 0, 0), srcs, 0.04)


func b_of():
	return k.b


## The lift court in shadow: its two side walls and its back wall (beside the spine) in the
## recess colour, sheets 1 cm inside the court, L1 up to the cornice's top; the slot's jambs.
func _court_shadow() -> void:
	var e := 0.01
	var sh := Callable(k, "deep_col")
	var y0 := Plan.layer_y(Plan.L1)
	var y1 := Plan.cornice_top()
	var xa := Plan.COURT_X0
	var xb := Plan.HALF_BASE
	var da := Plan.COURT_D.x
	var db := Plan.COURT_D.y
	var s: Array = Plan.lift_slot()
	var ys: Array = k._ys(y0, y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		# the south wall, open where the lift passage (Plan.PASS) comes through at L4
		var runs := [[xa, xb]]
		if ya >= Plan.entry_y() - 0.01 and yb <= Plan.entry_y() + Plan.PASS_H + 0.01:
			runs = [[xa, Plan.PASS.position.x], [Plan.PASS.end.x, xb]]
		for r in runs:
			k.b.quad(Vector3(r[0], ya, -da - e), Vector3(r[1], ya, -da - e), Vector3(r[1], yb, -da - e), Vector3(r[0], yb, -da - e), sh, Kit.N_NORTH)
		k.b.quad(Vector3(xa, ya, -db + e), Vector3(xb, ya, -db + e), Vector3(xb, yb, -db + e), Vector3(xa, yb, -db + e), sh, Kit.N_SOUTH)
		for seg in [[da, Plan.SPINE_D.x], [Plan.SPINE_D.y, db]]:
			k.b.quad(Vector3(xa + e, ya, -seg[0]), Vector3(xa + e, ya, -seg[1]), Vector3(xa + e, yb, -seg[1]), Vector3(xa + e, yb, -seg[0]), sh, Kit.N_EAST)
	var y8 := Plan.slot_top()
	k.b.quad(Vector3(s[0], y0, -s[2] - e), Vector3(s[1], y0, -s[2] - e), Vector3(s[1], y8, -s[2] - e), Vector3(s[0], y8, -s[2] - e), sh, Kit.N_NORTH)
	k.b.quad(Vector3(s[0], y0, -s[3] + e), Vector3(s[1], y0, -s[3] + e), Vector3(s[1], y8, -s[3] + e), Vector3(s[0], y8, -s[3] + e), sh, Kit.N_SOUTH)
