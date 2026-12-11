extends "res://club/stone.gd"
## THE QUORUM, part BLOCK: foot_y1() (L1) .. loggia_y0() (332). Owner: this file.
## FORM: the sheer blind block +-50 with FLUSH corners (thin edge strips only), standing on a
## heavy two-course base at L1 and girt by the one strong horizontal, the band course at L5. ONE
## composition per face, calm stone between:
##   front (local south = world EAST, the avenue): THE GATE: two square-headed reveals and the
##     round inner arch (built by hand into a KEEP zone), the drive-in court behind, the apron at
##     L4; two stepped pylons (an 8 m pier from L3 to the loggia sill with a 4 m blade standing
##     1.5 m further out up to the band) frame it. The tobacconist and the speakeasy door at L2.
##     The gate's exact rectangle stays clear: the door composition is pass 3.
##   local west (world SOUTH, toward the casino): THE BLIND PORTAL: the gate's echo as one giant
##     sealed niche, 36 x 172 m in two square-headed steps (L3 .. the band), dark stone, no light.
##   local east (world NORTH): the lift slot, and THE LIBRARY: one recessed frame 18 x 50 m with
##     two tall glass runs (dark, a few thin transoms); one stretch of one run dimly lit.
##   back (local north = world WEST): the coal dock's hooded bay at L1 and the kitchen flue: one
##     broad channel of three flutes rising to its blunt head under the cornice (part TOP).
## LIGHT: the court (door + glass column), the shop, the library stretch: Light.area sources
##   (club/stone.gd), faces subdivided only round them (light zones).
## KEEP-OUTS: Plan.keepouts(): arch_approach, court_bay, apron_edge, ledge_walk, lift.
## Closes its bottom at L1 (on the foot's ledge) and its top at the seam 332 (under the loggia).

const SEGS := 16       ## arch segments over the half circle (a multiple of 4)
const PILASTER_OUT := 0.9   ## the world-south face's two pilaster strips: proud of the block


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_sources()
	var s := Solid.new()
	s.fog_fn = Callable(self, "_fogw")   # pass 5 fix round: deep recesses keep their dark in the haze
	var y0 := Plan.foot_y1()
	var y1 := Plan.loggia_y0()
	var h := Plan.HALF_A
	var g := Plan.gate_y()
	s.add(-h, h, y0, y1, -h, h, STONE)
	_edges(s, h, y0, y1)
	# the heavy base: two courses at L1
	var bo := h + Plan.BASE_OUT
	s.add(-bo, bo, y0, y0 + Plan.BASE_H, -bo, bo, PIER)
	var bo2 := h + Plan.BASE2_OUT
	s.add(-bo2, bo2, y0 + Plan.BASE_H, y0 + Plan.BASE_H + Plan.BASE2_H, -bo2, bo2, PIER)
	# THE BAND COURSE at L5 round all four faces: the portal's lintel line
	var nb := h + Plan.BAND_OUT
	s.add(-nb, nb, Plan.band_y0(), Plan.band_y1(), -nb, nb, PIER)
	_front(s, h, g, y1)
	_west(s, h)
	_east(s, h, y0, y1)
	_back(s, h, y0, y1)
	# pass 5: the band course again over everything on the faces (the pilaster and portal edge
	# strips ran through it), the lift slot cut through it again
	s.add(-nb, nb, Plan.band_y0(), Plan.band_y1(), -nb, nb, PIER)
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, Plan.band_y0(), Plan.band_y1(), Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, Plan.band_y0(), Plan.band_y1(), Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	# light: subdivide only round the sources
	var cd1 := Plan.court_d1()
	s.light_zone(Vector3(-32, g - 2.0, -h - Plan.APRON_OUT - 3.0), Vector3(32, g + 22.0, cd1 + 1.0), 2.5)
	s.light_zone(Vector3(-24, g + 22.0, -h - Plan.APRON_OUT - 1.0), Vector3(24, Plan.band_y1() + 1.0, cd1 + 1.0), 4.0)
	var dc := (Plan.LIFT_D.x + Plan.LIFT_D.y) * 0.5
	s.light_zone(Vector3(h - 1.0, g - 3.0, dc - 9.0), Vector3(h + Plan.LIFT_LANDING.y + 1.0, g + 12.0, dc + 9.0), 1.5)
	var sy := Plan.shop_y()
	s.light_zone(Vector3(Plan.LEDGE_X.x - 2.0, sy - 4.0, -h - Plan.LEDGE_OUT - 1.0), Vector3(Plan.LEDGE_X.y + 2.0, sy + Plan.SHOP_H + 3.0, -h + Plan.SHOP_DEPTH + 1.0), 2.0)
	var lr: Rect2 = Plan.library_lit()
	s.light_zone(Vector3(h - Plan.LIB_DEPTH - 1.0, lr.position.y - 8.0, Plan.LIB_D.x - 1.0), Vector3(h + 1.0, lr.end.y + 4.0, Plan.LIB_D.y + 1.0), 2.0)
	# gradient stops inside this part only (the cornice's shadow starts above the seam 332)
	for st in Plan.stone_lift():
		if float(st[0]) > y0 and float(st[0]) < y1:
			s.cut_y(st[0])
	s.cut_y(Plan.arch_spring_y())
	# emitted as three slabs along d (front with the gate and court, middle, back with the dock), so
	# no slab's cell grid carries the others' breaks (build time)
	# (pass 5 fix round: a fourth cut at the court's back wall keeps the lobby pocket's breaks out of
	# the front slab's grid)
	var cuts := [-h - 20.0, Plan.court_d1() - 0.6, -12.0, h - 8.0, h + 20.0]
	for i in cuts.size() - 1:
		s.clipped_d(cuts[i], cuts[i + 1]).emit(b, Callable(self, "col"))
	_arch()


## FRONT: pylons, the portal and court, the apron, the L2 shop, speakeasy door and ledge.
func _front(s, h: float, g: float, y1: float) -> void:
	var px := Plan.ARCH_W * 0.5 + Plan.PYLON_GAP
	for sx in [-1.0, 1.0]:
		var xa: float = sx * px
		var xb: float = sx * (px + Plan.PYLON_W)
		s.add(minf(xa, xb), maxf(xa, xb), Plan.pylon_y0(), y1, -h - Plan.PYLON_OUT, -h + 0.5, PIER)
		# the blade: the pylon's middle stands further out, up to the band's top
		var xm: float = sx * (px + Plan.PYLON_W * 0.5)
		var bw := Plan.PYLON_BLADE_W * 0.5
		s.add(xm - bw, xm + bw, Plan.pylon_y0(), Plan.band_y1(), -h - Plan.PYLON_OUT - Plan.PYLON_BLADE_OUT, -h, PIER)
	# the portal: two square-headed reveals, the round inner arch (KEEP, built by _arch), the court
	for k in 2:
		var rv: Array = Plan.reveal(k)
		s.add(-rv[0], rv[0], g, Plan.reveal_head_y(k), rv[1], rv[2], 0)
	var r2: Array = Plan.reveal(2)
	var cd0 := Plan.court_d0()
	var cd1 := Plan.court_d1()
	s.add(-r2[0], r2[0], g, Plan.arch_crown_y(), r2[1], r2[2], Solid.KEEP)
	var cw := Plan.COURT_W * 0.5
	s.add(-cw, cw, g, Plan.court_top_y(), cd0, cd1, 0)
	# pass 5 fix round: the lobby pocket behind the ajar right leaf (gate.gd _door): lined with LOBBY
	# (the lobby's warm light), the doorman stands in it
	var lx := Plan.DOOR.x * 0.5
	s.add(-0.3, lx + 0.3, g - 0.3, g + Plan.LEAF_H + 0.3, cd1, cd1 + Plan.LOBBY_D + 0.3, LOBBY)
	s.add(0.04, lx, g, g + Plan.LEAF_H, cd1 - 0.01, cd1 + Plan.LOBBY_D, 0)
	# the members' door, its frame, canopy and the glass column stand on the court's back wall:
	# regions/gate.gd (pass 3), as are the thin light edge strips on the reveals' outer corners.
	# the apron: an 8 m slab in front of the portal at L4, two stepped brackets (its rails: gate.gd)
	var aw := Plan.APRON_W * 0.5
	var ao := -h - Plan.APRON_OUT
	var at := Plan.APRON_T
	s.add(-aw, aw, g - at, g, ao, -h, STONE)
	# pass 5: the apron's underside steps back in two coves (seen from below when flying the avenue)
	s.add(-aw + 1.5, aw - 1.5, g - at - 1.5, g - at, ao + 1.5, -h, STONE)
	s.add(-aw + 3.0, aw - 3.0, g - at - 3.0, g - at - 1.5, ao + 3.0, -h, STONE)
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (aw - 2.0)
		var xb: float = sx * (aw - 8.0)
		s.add(minf(xa, xb), maxf(xa, xb), g - at - Plan.BRACKET_A, g - at, ao + 2.0, -h, PIER)
		s.add(minf(xa, xb), maxf(xa, xb), g - at - Plan.BRACKET_B, g - at - Plan.BRACKET_A, -h - 3.0, -h, PIER)
	# the tobacconist (L2): a lit shop recess, the speakeasy door beside it, the ledge on corbels
	var sy := Plan.shop_y()
	s.add(Plan.SHOP_X.x, Plan.SHOP_X.y, sy, sy + Plan.SHOP_H, -h - 2.0, -h + Plan.SHOP_DEPTH, 0)
	s.add(Plan.SHOP_X.x, Plan.SHOP_X.y, sy, sy + Plan.SHOP_H, -h + Plan.SHOP_DEPTH, -h + Plan.SHOP_DEPTH + 0.3, SHOP)
	s.add(Plan.SPEAKEASY_X.x, Plan.SPEAKEASY_X.y, sy, sy + 5.0, -h - 2.0, -h + 1.0, 0)
	s.add(Plan.SPEAKEASY_X.x, Plan.SPEAKEASY_X.y, sy, sy + 5.0, -h + 1.0, -h + 1.3, DARK)
	var lo := -h - Plan.LEDGE_OUT
	var lt := Plan.LEDGE_T
	s.add(Plan.LEDGE_X.x, Plan.LEDGE_X.y, sy - lt, sy, lo, -h, STONE)
	for x in [Plan.LEDGE_X.x + 1.0, Plan.LEDGE_X.y - 4.0]:
		s.add(x, x + 3.0, sy - lt - Plan.BRACKET_A * 0.67, sy - lt, lo + 2.0, -h, PIER)
		s.add(x, x + 3.0, sy - lt - Plan.BRACKET_B * 0.72, sy - lt - Plan.BRACKET_A * 0.67, -h - 3.0, -h, PIER)


## LOCAL WEST (world south): the blind portal, NICHE_STEPS square-headed steps, centred on the face.
func _west(s, h: float) -> void:
	var y0 := Plan.pylon_y0()
	for k in Plan.NICHE_STEPS:
		var hw: float = Plan.NICHE_W * 0.5 - Plan.NICHE_STEP * k
		var yt: float = Plan.band_y0() - Plan.NICHE_DROP * k
		s.add(-h + Plan.NICHE_DEPTH * k, -h + Plan.NICHE_DEPTH * (k + 1), y0 + Plan.NICHE_DROP * k, yt, -hw, hw, 0)
	# the sill: a heavy step at the niche's foot
	var sw: float = Plan.NICHE_W * 0.5 + 2.0
	s.add(-h - 1.5, -h + 0.5, y0 - 4.0, y0, -sw, sw, PIER)
	# gate fix round: a thin light edge strip on each step's jambs and head (on the surround, at
	# the opening's edge, 0.08 proud), so the three steps read as one giant vertical composition
	# from 400 m; the steps are 3 m deep (NICHE_DEPTH), each darker than the last (_recess)
	# pass 5 fix round: only the OUTER step keeps its light edge strip (the inner steps' strips drew
	# the portal as pencil lines); the inner steps read by their dark (_recess + less fog, _fogw)
	var ew := EDGE_W
	for k in 1:
		var hw: float = Plan.NICHE_W * 0.5 - Plan.NICHE_STEP * k
		var yb: float = y0 + Plan.NICHE_DROP * k
		var yt: float = Plan.band_y0() - Plan.NICHE_DROP * k
		var xf: float = -h + Plan.NICHE_DEPTH * k
		for sd in [-1.0, 1.0]:
			var da: float = sd * hw
			var db: float = sd * (hw + ew)
			s.add(xf - EDGE_O, xf + 0.5, yb, yt + ew, minf(da, db), maxf(da, db), EDGE)
		if k > 0:
			s.add(xf - EDGE_O, xf + 0.5, yt, yt + ew, -hw - ew, hw + ew, EDGE)
	# THE PILASTER STRIPS: the loggia's two outer piers carried down the face as shallow full-height
	# strips (two on this face only, not on every bay), thin light edges on their corners: the shaft
	# reads vertical under the cornice from the far views, which all see this face
	var pz := Plan.HALF_A - Plan.CORNER_W - Plan.LOGGIA_OPEN_W    # 27: the outer pier's outer edge
	var pw: float = (2.0 * (Plan.HALF_A - Plan.CORNER_W) - Plan.LOGGIA_WEST_N * Plan.LOGGIA_OPEN_W) / (Plan.LOGGIA_WEST_N - 1)
	var ya := Plan.foot_y1() + Plan.BASE_H + Plan.BASE2_H
	var yz := Plan.loggia_y0()
	for sd in [-1.0, 1.0]:
		var d0: float = minf(sd * pz, sd * (pz - pw))
		var d1: float = maxf(sd * pz, sd * (pz - pw))
		s.add(-h - PILASTER_OUT, -h + 0.5, ya, yz, d0, d1, PIER)
		for dd in [[d0 - EDGE_O, d0 + 0.6], [d1 - 0.6, d1 + EDGE_O]]:
			s.add(-h - PILASTER_OUT - EDGE_O, -h - PILASTER_OUT + 0.6, ya, yz, float(dd[0]), float(dd[1]), EDGE)


## LOCAL EAST (world north): the lift slot and the library's recessed frame with two glass runs.
func _east(s, h: float, y0: float, y1: float) -> void:
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, y0, y1, Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, y0, y1, Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	for l in Plan.lift_landings():
		var bx: AABB = l
		if bx.end.y <= y1:
			s.add(bx.position.x, bx.end.x, bx.position.y, bx.end.y, bx.position.z, bx.end.z, STONE)
	# the library frame (recess) and its sill
	var ly0 := Plan.library_y0()
	var ly1 := Plan.library_y1()
	var fd := Plan.LIB_DEPTH
	s.add(h - fd, h + 2.0, ly0, ly1, Plan.LIB_D.x, Plan.LIB_D.y, 0)
	s.add(h - 0.5, h + 1.5, ly0 - 3.0, ly0, Plan.LIB_D.x - 1.5, Plan.LIB_D.y + 1.5, PIER)
	var lr: Rect2 = Plan.library_lit()
	for run in Plan.library_runs():
		var r: Vector2 = run
		s.add(h - fd - 0.6, h - fd, ly0 + 1.0, ly1 - 1.0, r.x, r.y, 0)
		s.add(h - fd - 0.9, h - fd - 0.6, ly0 + 1.0, ly1 - 1.0, r.x, r.y, GLASS)
		if absf(r.x - lr.position.x) < 0.01:
			s.add(h - fd - 0.9, h - fd - 0.6, lr.position.y, lr.end.y, r.x, r.y, LIT_GLASS)
		# a few thin transoms (dark bars standing just proud of the glass)
		var yy := ly0 + 1.0 + Plan.LIB_TRANSOM
		while yy < ly1 - 2.0:
			s.add(h - fd - 0.9, h - fd - 0.4, yy - 0.25, yy + 0.25, r.x, r.y, DARK)
			yy += Plan.LIB_TRANSOM


## BACK (local north = world west): the coal dock's hooded bay and the fluted flue channel.
func _back(s, h: float, y0: float, y1: float) -> void:
	var bw := Plan.DOCK_BAY_W * 0.5
	s.add(-bw, bw, y0, y0 + Plan.DOCK_BAY_H, h - Plan.DOCK_BAY_DEPTH, h + Plan.BASE_OUT + 0.1, 0)
	s.add(-bw, bw, y0, y0 + Plan.DOCK_BAY_H, h - Plan.DOCK_BAY_DEPTH - 0.3, h - Plan.DOCK_BAY_DEPTH, DARK)
	s.add(-bw - 2.0, bw + 2.0, y0 + Plan.DOCK_BAY_H, y0 + Plan.DOCK_BAY_H + 3.0, h, h + Plan.HOOD_OUT, STONE)
	_flue(s, h, y0 + Plan.DOCK_BAY_H + 3.0, y1)


## The round inner arch (reveal 2), built by hand into the block's KEEP zone: its front and back
## spandrels (between the half circle and the square of its span), the jambs, the curved soffit
## and the floor. The court behind is as tall as the crown, so the back spandrels face the court.
func _arch() -> void:
	var g := Plan.gate_y()
	var ys := Plan.arch_spring_y()
	var sh := Callable(self, "col").bind(STONE)
	var top := Plan.arch_crown_y()
	var rv: Array = Plan.reveal(2)
	var r: float = rv[0]
	var z0: float = -float(rv[1])     # front plane (world z)
	var z1: float = -float(rv[2])
	for zz in [[z0, Vector3(0, 0, 1)], [z1, Vector3(0, 0, -1)]]:
		var z: float = zz[0]
		var nf: Vector3 = zz[1]
		for i in SEGS:
			var t0 := PI * float(i) / SEGS
			var t1 := PI * float(i + 1) / SEGS
			var a0 := Vector3(r * cos(t0), ys + r * sin(t0), z)
			var a1 := Vector3(r * cos(t1), ys + r * sin(t1), z)
			b.quad(a0, a1, _sq(t1, r, ys, top, z), _sq(t0, r, ys, top, z), sh, nf)
	for sx in [-1.0, 1.0]:
		var nj := Vector3(-sx, 0, 0)
		var yy := g
		while yy < ys - 0.01:
			var yb := minf(yy + 4.0, ys)
			b.quad(Vector3(sx * r, yy, z0), Vector3(sx * r, yy, z1), Vector3(sx * r, yb, z1), Vector3(sx * r, yb, z0), sh, nj)
			yy = yb
	for i in SEGS:
		var t0 := PI * float(i) / SEGS
		var t1 := PI * float(i + 1) / SEGS
		var tm := (t0 + t1) * 0.5
		var ns := Vector3(-cos(tm), -sin(tm), 0)
		var p0 := Vector3(r * cos(t0), ys + r * sin(t0), 0)
		var p1 := Vector3(r * cos(t1), ys + r * sin(t1), 0)
		b.quad(p0 + Vector3(0, 0, z0), p1 + Vector3(0, 0, z0), p1 + Vector3(0, 0, z1), p0 + Vector3(0, 0, z1), sh, ns)
	var nfl := 6
	for i in nfl:
		var xa := lerpf(-r, r, float(i) / nfl)
		var xb := lerpf(-r, r, float(i + 1) / nfl)
		b.quad(Vector3(xa, g, z0), Vector3(xb, g, z0), Vector3(xb, g, z1), Vector3(xa, g, z1), sh, Vector3.UP)


## The point where the ray from the spring centre at angle t meets the square of half size r.
func _sq(t: float, r: float, ys: float, top: float, z: float) -> Vector3:
	var c := cos(t)
	var sn := sin(t)
	var m := maxf(absf(c), sn)
	return Vector3(r * c / m, minf(ys + r * sn / m, top), z)
