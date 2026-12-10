extends RefCounted
## THE MONTFORT, part BLOCK: layer_y(L4) .. attic_top() (+ the chimney stacks), seam L4 with
## regions/base.gd below; the tower (regions/tower.gd) stands inside it from L5.
## FORM: the broad block (+-56, front at block_front() -42) of the door's storey, L4..L5:
##   - FRONT: a 3 m front layer holding the rich door's 30 x 66 hole (three nested reveals stepping in
##     to the door; the door itself is pass 3) and, on each wing, ONE tall deep REVEAL (10 x 50,
##     3 deep) with two dark glass runs: the door's frame at giant scale, calm stone between.
##   - WEST: one great BAY (30 wide, 3 proud, canted like the oriels above): the block's west
##     composition, its glass dark, one pane dim.
##   - EAST: the lift court cut out of it (the composition is the court and the spine, spine.gd).
##   - NORTH: plain, the base's two back piers running on to the cornice.
##   The CORNICE: one LEVEL slab at cornice_top() 320 all round (the court and slot left open).
##   The ATTIC on it: near-vertical dark slate (faces 80 deg, ATTIC_H 26), level along the front at
##   attic_top() 346, its ends vertical; its roof LEVEL (gate 3) and filled: four glazed monitor
##   ridges, a plant house behind the tower, two big blunt CHIMNEY STACKS at the back corners.
## LIGHT: the door's hole and reveals lit by the door (Parts.door_col); two lit stretches in the
##   wing reveals' runs and one dim pane in the west bay, each with its falloff (Parts.lit_pane).
## KEEP-OUTS: door_rect() (pass 3's door); the wing reveals stay outside |x| 20. The spine
##   x 24..32, d -28..-12 is regions/spine.gd's (every piece here stops at x 24 or beside it).

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")

const FRONT_T := 3.0           ## the front layer's depth (the wing reveals' depth)
const REV_X := Vector2(27.0, 37.0)   ## a wing reveal (|x|)
const REV_Y := Vector2(10.0, 8.0)    ## its foot above L4, its head below L5
const RUN_W := 2.4
const BAY_D := 15.0            ## the west bay: d -15..15
const BAY_OUT := 3.0
const BAY_Y := Vector2(8.0, 6.0)     ## its foot above L4, its head below L5

var k


func build(b) -> void:
	k = Parts.new(b)
	_body()
	_wings()
	_bay()
	_cornice()
	_attic()


func _body() -> void:
	var l4 := Plan.entry_y()
	var l5 := Plan.layer_y(Plan.L5)
	var hb := Plan.HALF_BASE
	var bf := Plan.block_front()
	var wall := Callable(k, "wall_col")
	var pier := Callable(k, "pier_col")
	var deep := Callable(k, "deep_col")
	var dcol := Callable(k, "door_col")
	var dr := Plan.door_rect()
	var hx := dr.size.x * 0.5
	var hy1 := dr.end.y
	var fb := bf + FRONT_T
	var x24 := Plan.SPINE_X.x

	# the body behind the front layer, the door's hole running on through it
	k.box_hole_s(-hb, x24, l4, l5, fb, hb, -hx, hx, l4, hy1, Plan.DOOR_HOLE_D - FRONT_T, wall, dcol, false, false)
	k.box(x24, Plan.COURT_X0, l4, l5, fb, Plan.SPINE_D.x, wall, false, false)
	k.box(x24, Plan.COURT_X0, l4, l5, Plan.SPINE_D.y, hb, wall, false, false)
	_cut_box(Plan.COURT_X0, hb, l4, l5, fb, Plan.COURT_D.x, wall, false, false)
	k.box(Plan.COURT_X0, hb, l4, l5, Plan.COURT_D.y, hb, wall, false, false)

	# the front layer: columns along x, the door's hole and the two wing reveals cut out of it
	var ry0 := l4 + REV_Y.x
	var ry1 := l5 - REV_Y.y
	var xs := [-hb, -REV_X.y, -REV_X.x, -hx, hx, REV_X.x, REV_X.y, hb]
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var xm := (x0 + x1) * 0.5
		if absf(xm) < hx:
			k.box(x0, x1, hy1, l5, bf, fb, wall, false, true)
		elif absf(xm) > REV_X.x and absf(xm) < REV_X.y:
			_cut_box(x0, x1, l4, ry0, bf, fb, wall, true, false)
			k.box(x0, x1, ry1, l5, bf, fb, wall, false, true)
			k.rect_box_d(x0, x1, ry0, ry1, bf, fb, deep)
		else:
			_cut_box(x0, x1, l4, l5, bf, fb, wall, false, false)
	# the door's hole through the front layer, in the door's light
	k.rect_box_d(-hx, hx, l4, hy1, bf, fb, dcol, false)

	# the block's corner pylons (front wings and back)
	var po := Plan.PYLON_OUT
	for sx in [-1.0, 1.0]:
		for c in [[bf - po, bf + Plan.PYLON_W], [hb - Plan.PYLON_W, hb + po]]:
			var xa: float = sx * (hb - Plan.PYLON_W)
			var xb: float = sx * (hb + po)
			k.box(minf(xa, xb), maxf(xa, xb), l4, l5, c[0], c[1], pier, true, false)
			k.edges(minf(xa, xb), maxf(xa, xb), c[0], c[1], l4, l5, sx, -1.0 if c[0] < 0.0 else 1.0)

	# the door's three nested reveals, stepping in toward the door at the back
	var back := bf + Plan.DOOR_HOLE_D
	for i in Plan.DOOR_REVEALS:
		var st := Plan.DOOR_REVEAL_STEP
		var o := hx - st * i
		var ii := o - st
		var h_o := hy1 - st * i
		var h_i := h_o - st
		var d0 := bf + 2.0 * (i + 1)
		k.box(-o, -ii, l4, h_o, d0, back, dcol, false, false)
		k.box(ii, o, l4, h_o, d0, back, dcol, false, false)
		k.box(-ii, ii, h_i, h_o, d0, back, dcol, false, true)
	# the door itself, its surround and the glass column over it: regions/front.gd (pass 3)


## A box whose lower part is cut by the LIFT PASSAGE (Plan.PASS, L4 .. L4 + PASS_H) where it
## overlaps it in x; the pieces' inner sides are the passage's walls, the head piece's underside
## its ceiling.
func _cut_box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var p := Plan.PASS
	var px0 := maxf(x0, p.position.x)
	var px1 := minf(x1, p.end.x)
	if px1 <= px0 + 0.01 or y0 > Plan.entry_y() + 0.01:
		k.box(x0, x1, y0, y1, d0, d1, sh, top, bottom)
		return
	if px0 > x0 + 0.01:
		k.box(x0, px0, y0, y1, d0, d1, sh, top, bottom)
	if x1 > px1 + 0.01:
		k.box(px1, x1, y0, y1, d0, d1, sh, top, bottom)
	var yh := Plan.entry_y() + Plan.PASS_H
	if y1 > yh + 0.01:
		k.box(px0, px1, yh, y1, d0, d1, sh, top, true)


## The two wing reveals: two dark runs each; two lit stretches in all.
func _wings() -> void:
	var l4 := Plan.entry_y()
	var l5 := Plan.layer_y(Plan.L5)
	var o := -(Plan.block_front() + FRONT_T) + 0.03   # the reveal's back, as the south face's o
	var y0 := l4 + REV_Y.x + 4.0
	var y1 := l5 - REV_Y.y - 4.0
	for sx in [-1.0, 1.0]:
		for t in [REV_X.x + 2.5, REV_X.y - 2.5]:
			var x: float = sx * t
			k.glass(1, x - RUN_W * 0.5, x + RUN_W * 0.5, o, y0, y1)
	# lit: the west wing's outer run (a flat lit late), the east wing's inner run, lower
	k.lit_pane(1, -(REV_X.y - 2.5) - RUN_W * 0.5, -(REV_X.y - 2.5) + RUN_W * 0.5, o, y0 + 14.0, y0 + 30.0, Plan.LIT.lerp(Plan.DEEP, 0.35), 0.35, 3, 1.2, FRONT_T - 0.05)   # pass 5: dimmer (14B is THE light)
	k.lit_pane(1, (REV_X.x + 2.5) - RUN_W * 0.5, (REV_X.x + 2.5) + RUN_W * 0.5, o, y0 + 22.0, y0 + 32.0, Plan.LIT.lerp(Plan.DEEP, 0.45), 0.22, 2, 1.0, FRONT_T - 0.05)   # pass 5: higher, dim, tight (the warm patch right of the canopy end)


## The west bay: a canted prism on the west face, its glass dark, one pane dim.
func _bay() -> void:
	var l4 := Plan.entry_y()
	var l5 := Plan.layer_y(Plan.L5)
	var hb := Plan.HALF_BASE
	var y0 := l4 + BAY_Y.x
	var y1 := l5 - BAY_Y.y
	var c := BAY_OUT
	var pts := PackedVector2Array([Vector2(-hb + 0.5, -BAY_D), Vector2(-hb - BAY_OUT, -BAY_D + c),
		Vector2(-hb - BAY_OUT, BAY_D - c), Vector2(-hb + 0.5, BAY_D)])
	k.prism(pts, y0, y1, Callable(k, "oriel_col"))
	var o := hb + BAY_OUT + 0.03
	var g0 := y0 + 5.0
	var g1 := y1 - 5.0
	# two tall runs on the bay's front (west) face, slits on the cants
	for t in [-5.0, 5.0]:
		k.glass(3, t - 1.6, t + 1.6, o, g0, g1)
	k.lit_pane(3, -5.0 - 1.6, -5.0 + 1.6, o, g0 + 6.0, g0 + 18.0, Plan.LIT, 0.45, 2, 2.0)


func _cornice() -> void:
	var l5 := Plan.layer_y(Plan.L5)
	var hb := Plan.HALF_BASE
	var bf := Plan.block_front()
	var pier := Callable(k, "pier_col")
	var co := Plan.CORNICE_OUT
	var cy := Plan.cornice_top()
	var x24 := Plan.SPINE_X.x
	k.box(-hb - co, x24, l5, cy, bf - co, hb + co, pier, true, true)
	k.box(x24, Plan.COURT_X0, l5, cy, bf - co, Plan.SPINE_D.x, pier, true, true)
	k.box(x24, Plan.COURT_X0, l5, cy, Plan.SPINE_D.y, hb + co, pier, true, true)
	k.box(Plan.COURT_X0, hb + co, l5, cy, bf - co, Plan.COURT_D.x, pier, true, true)
	k.box(Plan.COURT_X0, hb + co, l5, cy, Plan.COURT_D.y, hb + co, pier, true, true)
	# a thin lighter edge on its front corners (the level line reads)
	for sx in [-1.0, 1.0]:
		k.edges(-hb - co if sx < 0.0 else hb + co - 1.0, -hb - co + 1.0 if sx < 0.0 else hb + co, bf - co, bf - co + 1.0, l5, cy, sx, -1.0)


## The attic round the tower's foot: hull pieces sharing one roof plane (Plan.roof_y()), cut by
## the lift court; the two chimney stacks.
func _attic() -> void:
	var hb := Plan.HALF_BASE
	var cy := Plan.cornice_top()
	var a := Plan.ATTIC_IN
	var af := Plan.ATTIC_FRONT
	var x24 := Plan.SPINE_X.x
	var slate := Callable(k, "slate_col")
	var cd := Plan.COURT_D
	var aw := Plan.ATTIC_IN_SIDE
	_hull(-hb, x24, af, hb, [aw, 0.0, a, a], slate)
	_hull(x24, hb, af, cd.x, [0.0, aw, a, 0.0], slate)
	_hull(x24, hb, cd.y, hb, [0.0, aw, 0.0, a], slate)
	_hull(x24, Plan.COURT_X0, cd.x, Plan.SPINE_D.x, [0.0, 0.0, 0.0, 0.0], slate)
	_hull(x24, Plan.COURT_X0, Plan.SPINE_D.y, cd.y, [0.0, 0.0, 0.0, 0.0], slate)
	# the chimney stacks: blunt, a cap slab, hidden from the street behind the attic
	var pier := Callable(k, "pier_col")
	var y1 := Plan.attic_top() + Plan.CHIMNEY.z
	var cw := Plan.CHIMNEY.x * 0.5
	var cdp := Plan.CHIMNEY.y * 0.5
	for sx in [-1.0, 1.0]:
		var x: float = sx * Plan.CHIMNEY_X
		var y0 := Plan.roof_y(Plan.CHIMNEY_D + cdp) - 2.0
		k.box(x - cw, x + cw, y0, y1, Plan.CHIMNEY_D - cdp, Plan.CHIMNEY_D + cdp, pier, false, true)
		k.box(x - cw - 0.8, x + cw + 0.8, y1, y1 + 1.4, Plan.CHIMNEY_D - cdp - 0.8, Plan.CHIMNEY_D + cdp + 0.8, pier)
		k.edges(x - cw, x + cw, Plan.CHIMNEY_D - cdp, Plan.CHIMNEY_D + cdp, y0, y1, sx, -1.0)
	_roof_gear()


## Gate 3: the attic's roof is LEVEL and FILLED at the building's scale, so no bare flat deck and
## no sloped outline shows from any side: four long glazed MONITOR ridges running north-south on
## the side strips, a PLANT HOUSE behind the tower, the two big chimney stacks at the back corners.
func _roof_gear() -> void:
	var at := Plan.attic_top()
	var pier := Callable(k, "pier_col")
	# monitors: [x centre, d0, d1]
	for m in [[-45.0, -30.0, 26.0], [-33.0, -30.0, 26.0], [35.0, 0.0, 28.0], [46.0, 0.0, 28.0]]:
		var x: float = m[0]
		var d0: float = m[1]
		var d1: float = m[2]
		var hw := 3.5
		k.box(x - hw, x + hw, at - 0.5, at + 6.0, d0, d1, pier, false, false)
		k.box(x - hw - 0.6, x + hw + 0.6, at + 6.0, at + 7.0, d0 - 0.6, d1 + 0.6, pier)
		k.glass(2, d0 + 1.0, d1 - 1.0, x + hw + 0.03, at + 1.6, at + 5.2)
		k.glass(3, d0 + 1.0, d1 - 1.0, -(x - hw) + 0.03, at + 1.6, at + 5.2)
	# the plant house behind the tower (the light well's foot stays clear)
	var pw := 17.0
	k.box(-pw, pw, at - 0.5, at + 11.0, 4.0, 26.0, pier, false, false)
	k.box(-pw - 0.8, pw + 0.8, at + 11.0, at + 12.2, 3.2, 26.8, pier)
	for sx in [-1.0, 1.0]:
		k.edges(-pw if sx < 0.0 else pw - 1.0, -pw + 1.0 if sx < 0.0 else pw, 25.0, 26.0, at, at + 11.0, sx, 1.0)
	# two big water tanks on the back strip, between the chimney stacks
	for xt in [[-15.0, -3.0], [3.0, 15.0]]:
		k.box(xt[0], xt[1], at - 0.5, at + 12.0, 32.0, 46.0, pier, false, false)
		k.box(float(xt[0]) - 0.7, float(xt[1]) + 0.7, at + 12.0, at + 13.2, 31.3, 46.7, pier)
	# a row of four louvres on its north face (dark)
	for i in 4:
		var x := -12.0 + 8.0 * i
		k.face_quad(0, x - 2.0, x + 2.0, 26.03, at + 3.0, at + 8.5, Callable(k, "deep_col"))


func _hull(x0: float, x1: float, d0: float, d1: float, ins: Array, sh) -> void:
	var td0: float = d0 + float(ins[2])
	var td1: float = d1 - float(ins[3])
	k.hull(x0, x1, d0, d1, Plan.cornice_top(), ins, Plan.roof_y(td0), Plan.roof_y(td1), sh, false)  # stands on the cornice: no bottom (it z-fought the cornice's top)
