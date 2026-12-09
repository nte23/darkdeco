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
		k.b.quad(Vector3(xa, ya, -da - e), Vector3(xb, ya, -da - e), Vector3(xb, yb, -da - e), Vector3(xa, yb, -da - e), sh, Kit.N_NORTH)
		k.b.quad(Vector3(xa, ya, -db + e), Vector3(xb, ya, -db + e), Vector3(xb, yb, -db + e), Vector3(xa, yb, -db + e), sh, Kit.N_SOUTH)
		for seg in [[da, Plan.SPINE_D.x], [Plan.SPINE_D.y, db]]:
			k.b.quad(Vector3(xa + e, ya, -seg[0]), Vector3(xa + e, ya, -seg[1]), Vector3(xa + e, yb, -seg[1]), Vector3(xa + e, yb, -seg[0]), sh, Kit.N_EAST)
	var y8 := Plan.slot_top()
	k.b.quad(Vector3(s[0], y0, -s[2] - e), Vector3(s[1], y0, -s[2] - e), Vector3(s[1], y8, -s[2] - e), Vector3(s[0], y8, -s[2] - e), sh, Kit.N_NORTH)
	k.b.quad(Vector3(s[0], y0, -s[3] + e), Vector3(s[1], y0, -s[3] + e), Vector3(s[1], y8, -s[3] + e), Vector3(s[0], y8, -s[3] + e), sh, Kit.N_SOUTH)
