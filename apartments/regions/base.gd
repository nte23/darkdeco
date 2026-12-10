extends RefCounted
## THE MONTFORT, part BASE: ground_y() .. layer_y(L4) (seam L4 with regions/block.gd).
## FORM: the trunk (core +-54) with three stepped buttress piers a face into the haze (kept LOW in
##   contrast: wall stone a shade over the core); the base L1..L4 (+-56) with corner pylons wrapping
##   each corner and two piers on the front and back; the side piers run on through the block to
##   the cornice (L1..L5, one piece; the block leaves them alone); the west strip holds the garage
##   mouth (40 x 16 at L1, its hood and apron), the front the L2 tradesmen's door (14 x 22, one inner
##   step, a dim lit door); the lift court (x 30..56, d -34..-6) is cut out of the east side down to
##   its floor at L1, the slot's strip (x 28..30) beside it; the terrace's fascia and its floor
##   (a grid so the canopy and the door light it).
## LIGHT: the L2 door (dim), the terrace floor lit by the canopy and the door (Parts.src_terrace).
## KEEP-OUTS: the spine and slot (x 24..32, d -28..-12) are regions/spine.gd's; the court's
##   shadow sheets too. Pass 4 fills the garage, the L2 ledge and door; pass 3 the terrace.
## The trunk stays calm: no lighter edges on it.

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")

var k


func build(b) -> void:
	k = Parts.new(b)
	var g := Plan.ground_y()
	var l1 := Plan.layer_y(Plan.L1)
	var l2 := Plan.layer_y(Plan.L2)
	var l4 := Plan.entry_y()
	var l5 := Plan.layer_y(Plan.L5)
	var hb := Plan.HALF_BASE
	var ht := Plan.HALF_TRUNK
	var wall := Callable(k, "wall_col")
	var pier := Callable(k, "pier_col")
	var deep := Callable(k, "deep_col")
	var tpier := Callable(k, "trunk_pier_col")

	# the trunk: a plain core and three stepped buttress piers a face, into the haze
	k.box(-ht, ht, g, l1, -ht, ht, wall, true, false)
	var y_step: float = l1 + Plan.BUTTRESS_STEP_Y
	for face in 4:
		for t in Plan.BUTTRESS_T:
			for i in 2:
				var out: float = Plan.BUTTRESS_OUT[i]
				var ya: float = g if i == 0 else y_step
				var yb: float = y_step if i == 0 else l1
				var w: float = Plan.BUTTRESS_W * (1.0 if i == 0 else 0.8)
				k.face_box(face, float(t) - w * 0.5, float(t) + w * 0.5, ht - 1.0, ht + out, ya, yb, tpier)

	# the base L1..L4: the west strip with the garage mouth, the centre with the L2 door, the two
	# east pieces either side of the lift court
	var gd := Plan.GARAGE.x * 0.5
	k.box_hole_w(-hb, Plan.GARAGE_STRIP_X, l1, l4, -hb, hb, -gd, gd, l1, l1 + Plan.GARAGE.y, Plan.GARAGE_D, wall, deep)
	var dx0 := Plan.L2_DOOR_X - Plan.L2_DOOR.x * 0.5
	var dx1 := Plan.L2_DOOR_X + Plan.L2_DOOR.x * 0.5
	var s: Array = Plan.lift_slot()
	var sb: float = s[0]
	k.box_hole_s(Plan.GARAGE_STRIP_X, Plan.SPINE_X.x, l1, l4, -hb, hb, dx0, dx1, l2, l2 + Plan.L2_DOOR.y, Plan.L2_DOOR_D, wall, deep)
	# beside the spine (x 24..32 belongs to regions/spine.gd): the strips south and north of it
	k.box(Plan.SPINE_X.x, Plan.COURT_X0, l1, l4, -hb, Plan.SPINE_D.x, wall, false, true)
	k.box(Plan.SPINE_X.x, Plan.COURT_X0, l1, l4, Plan.SPINE_D.y, hb, wall, false, true)
	# the L2 door's inner step and the door
	var rv := Plan.L2_REVEAL
	k.box(dx0, dx0 + rv, l2, l2 + Plan.L2_DOOR.y - rv, -hb + 1.5, -hb + Plan.L2_DOOR_D, pier, true, false)
	k.box(dx1 - rv, dx1, l2, l2 + Plan.L2_DOOR.y - rv, -hb + 1.5, -hb + Plan.L2_DOOR_D, pier, true, false)
	k.box(dx0, dx1, l2 + Plan.L2_DOOR.y - rv, l2 + Plan.L2_DOOR.y, -hb + 1.5, -hb + Plan.L2_DOOR_D, pier, false, true)
	k.lit_quad_s(Plan.L2_DOOR_X - 2.0, Plan.L2_DOOR_X + 2.0, l2, l2 + 8.0, -hb + Plan.L2_DOOR_D - 0.05, Plan.LIT, 0.75)
	k.box(Plan.COURT_X0, hb, l1, l4, -hb, Plan.COURT_D.x, wall, false, true)
	k.box(Plan.COURT_X0, hb, l1, l4, Plan.COURT_D.y, hb, wall, false, true)
	# the court's floor at L1 (the trunk is narrower than the base)
	k.box(Plan.COURT_X0, hb, l1 - 2.0, l1, Plan.COURT_D.x, Plan.COURT_D.y, pier)
	# the base's top where the block does not cover it (behind the terrace it is the block's foot):
	# the court is open, the terrace floor is drawn below
	# the base's piers: corner pylons wrapping each corner, two piers on the front and the back
	var po := Plan.PYLON_OUT
	var top := l4 - 3.0
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (hb - Plan.PYLON_W)
			var xb: float = sx * (hb + po)
			var da: float = sd * (hb - Plan.PYLON_W)
			var db: float = sd * (hb + po)
			var yt: float = top if sd < 0.0 else l4
			k.box(minf(xa, xb), maxf(xa, xb), l1, yt, minf(da, db), maxf(da, db), pier, sd < 0.0, true)
			k.edges(minf(xa, xb), maxf(xa, xb), minf(da, db), maxf(da, db), l1, yt, sx, sd)
	var w := Plan.BASE_PIER_W * 0.5
	for t in Plan.BASE_PIER_T:
		k.box(float(t) - w, float(t) + w, l1, top, -hb - Plan.BASE_PIER_OUT, -hb, pier)
	# the side and back piers run on up through the block to the cornice: L1..L5 unbroken
	for t in Plan.BASE_PIER_T:
		k.box(float(t) - w, float(t) + w, l1, l5, hb, hb + Plan.BASE_PIER_OUT, pier, true, true)
	for t in Plan.SIDE_PIER_D_WEST:
		k.box(-hb - Plan.BASE_PIER_OUT, -hb, l1, l5, float(t) - w, float(t) + w, pier, true, true)
	for t in Plan.SIDE_PIER_D_EAST:
		k.box(hb, hb + Plan.BASE_PIER_OUT, l1, l5, float(t) - w, float(t) + w, pier, true, true)

	# the terrace's edge: a fascia band along the front, the deck's lip
	k.box(-hb - po, hb + po, l4 - 3.0, l4, -hb - po, -hb, pier)   # (the parapet stands on its lip: front.gd)
	# the garage: hood slab over the mouth, the apron below it
	k.box(-hb - Plan.GARAGE_HOOD.x, -hb, l1 + Plan.GARAGE.y, l1 + Plan.GARAGE.y + Plan.GARAGE_HOOD.y, -gd - 4.0, gd + 4.0, pier)
	k.box(-hb - Plan.APRON.y, -hb, l1 - 1.5, l1, -Plan.APRON.x * 0.5, Plan.APRON.x * 0.5, pier)
	# the L2 tradesmen's ledge
	k.box(Plan.L2_DOOR_X - Plan.L2_LEDGE.x * 0.5, Plan.L2_DOOR_X + Plan.L2_LEDGE.x * 0.5, l2 - 1.5, l2,
		-hb - Plan.L2_LEDGE.y, -hb, pier)

	# the terrace floor (and the door hole's floor), a grid so the canopy's light falls on it
	# (2 m cells: the lamps, the canopy strips and the lobby's light fall on it)
	k.floor_grid(-hb, hb, -hb, Plan.block_front(), l4, 56, 7)
	k.floor_grid(-Plan.DOOR_FRAME.x * 0.5, Plan.DOOR_FRAME.x * 0.5, Plan.block_front(), Plan.block_front() + Plan.DOOR_HOLE_D, l4, 20, 9)
	# the lift passage's floor (Plan.PASS, through the east wing to the L4 gallery)
	var ps := Plan.PASS
	k.floor_grid(ps.position.x, ps.end.x, ps.position.y, ps.end.y, l4, 3, 4)
