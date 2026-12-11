extends "res://club/stone.gd"
## THE QUORUM, part TOP: loggia_y0() (332) .. cornice_y1() (396), plus the roof gear over it.
## Owner: this file.
## FORM: THE LOGGIA, a deep (10 m) shadowed gallery cut into both street faces under the cornice:
##   five 11 m openings on the front (local south = world east) and five on the local-west face
##   (world south), corner pier to corner pier, each opening parted by one dark square column set
##   back 2 m (a pair of lights per opening, palazzo-wise). Over it a heavy beam, the two-step bed
##   and THE CORNICE: one 16 m slab 10 m out (+-60), a thin lighter lip at its top edge, its soffit
##   DEEP and a 24 m painted shadow on the stone under it. The flue's blunt head under the cornice on
##   the back; the lift slot's head and the loggia landing on the east face.
## THE ROOF (seen from the flying car): four planes falling inward from the cornice's top edge to
##   a raised glass LANTERN (30 x 30, 8 m, dark mullions, a flat lid with a lip), and THE CHIMNEY
##   STACK: the kitchen flue carried through the roof on the back as one blunt fluted stack
##   (22 x 12 m, 26 m over the roof's edge) with a dark cap: working roof gear at the building's scale.
## LIGHT: the loggia's back walls glow LOW (Plan.LOGGIA_GLOW_H over the floor, falling to a dark
##   warm brown higher up) only behind the LIT openings (all five on the front, the three nearest
##   the corner on the west face); the floor, the jambs and the columns' sides take the falloff
##   (Light.area sources in club/stone.gd); the soffit and the upper gallery stay dark. The lantern
##   glows dimly (seen only from above).
## KEEP-OUTS: Plan.keepouts()["lift"] (the slot and the loggia stop's stand zone).
## Closes its bottom at the seam 332 (on part BLOCK) and its top (the roof, lantern, stack).

func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_sources()
	var s := Solid.new()
	s.fog_fn = Callable(self, "_fogw")   # pass 5 fix round: the gallery keeps its dark in the haze
	var y0 := Plan.loggia_y0()
	var y1 := Plan.cornice_y0()
	var h := Plan.HALF_A
	var fl := Plan.loggia_floor_y()
	var oy := Plan.loggia_open_y1()
	s.add(-h, h, y0, y1, -h, h, STONE)
	_edges(s, h, y0, y1)
	_loggia(s, h, fl, oy)
	# the balcony course at the loggia floor, along both street faces and round their corner
	var bo := h + Plan.BALCONY_OUT
	s.add(-bo, h, fl - Plan.BALCONY_H, fl, -bo, -h, PIER)
	s.add(-bo, -h, fl - Plan.BALCONY_H, fl, -bo, h, PIER)
	# the bed under the cornice: two continuous steps over the beam (no separate corbels: NOTES.md 2)
	var step := Plan.LOGGIA_BEAM * 0.5
	var e1 := h + Plan.BED_OUT.x
	var e2 := h + Plan.BED_OUT.y
	s.add(-e1, e1, oy, oy + step, -e1, e1, STONE)
	s.add(-e2, e2, oy + step, y1, -e2, e2, STONE)
	# the flue carries on from the block, its blunt head under the cornice
	var hy := y1 - Plan.FLUE_HEAD_H
	_flue(s, h, y0, hy)
	s.add(-Plan.FLUE_HEAD_W * 0.5, Plan.FLUE_HEAD_W * 0.5, hy, y1, h - 0.5, h + Plan.FLUE_HEAD_OUT, PIER)
	# the lift slot carries on over the loggia floor (the cab's head), its landing at the floor
	var lt := Plan.lift_top_y()
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, y0, lt, Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, y0, lt, Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	for l in Plan.lift_landings():
		var bx: AABB = l
		if bx.position.y >= y0:
			s.add(bx.position.x, bx.end.x, bx.position.y, bx.end.y, bx.position.z, bx.end.z, STONE)
	# the cornice slab (its upper part is drawn by _roof)
	var hc := Plan.HALF_CORNICE
	var cy1 := Plan.cornice_y1()
	var ry := cy1 - Plan.ROOF_DROP
	# under the slab a recessed drip course (a second shadow line), then the slab itself
	var dh := hc - Plan.DRIP_IN
	s.add(-dh, dh, y1, y1 + Plan.DRIP_H, -dh, dh, DARK)
	s.add(-hc, hc, y1 + Plan.DRIP_H, ry, -hc, hc, STONE)
	var back := -h + Plan.LOGGIA_DEPTH
	# pass 5 (build time): only the faces INSIDE the galleries take the glow's falloff (the pier
	# fronts and the balcony face away from it), and only up to the glow's reach over the floor
	var gy := fl + Plan.LOGGIA_GLOW_H * 2.6
	s.light_zone(Vector3(-h + 0.2, fl - 0.5, -h + 0.2), Vector3(h, gy, back + 1.0), 4.0)
	s.light_zone(Vector3(-h + 0.2, fl - 0.5, -h + 0.2), Vector3(back + 1.0, gy, h), 4.0)
	for st in Plan.stone_lift():
		if float(st[0]) > y0 and float(st[0]) < cy1:
			s.cut_y(st[0])
	for f in [1.0, 0.75, 0.5, 0.25]:
		s.cut_y(y1 - SHADOW_H * f)
	for f in [0.3, 0.65, 1.0, 1.4, 2.0, 2.6]:
		s.cut_y(fl + Plan.LOGGIA_GLOW_H * f)
	# two slabs along d (the front loggia's x breaks stay out of the rest's grid: build time)
	var cut := -h + Plan.LOGGIA_DEPTH + 2.0
	s.clipped_d(-h - 20.0, cut).emit(b, Callable(self, "col"))
	s.clipped_d(cut, h + 20.0).emit(b, Callable(self, "col"))
	_roof(hc, ry, cy1)
	_stack(ry, cy1)


## THE LOGGIA on both street faces: the galleries (air) lined with GALLERY stone, their back
## walls glowing low behind the lit openings, the piers between the openings, one column each.
func _loggia(s, h: float, fl: float, oy: float) -> void:
	var back := -h + Plan.LOGGIA_DEPTH
	var fo: Array = Plan.loggia_openings(Plan.LOGGIA_FRONT_N)
	var wo: Array = Plan.loggia_openings(Plan.LOGGIA_WEST_N)
	var c0: float = fo[0][0]
	var xe: float = fo[fo.size() - 1][1]
	var de: float = wo[wo.size() - 1][1]
	var li := 0.4
	# the lining (inner stone), then the air
	s.add(c0 - li, xe + li, fl - li, oy + li, -h + 0.6, back + li, GALLERY)
	s.add(-h + 0.6, back + li, fl - li, oy + li, c0 - li, de + li, GALLERY)
	s.add(c0, xe, fl, oy, -h, back, 0)
	s.add(-h, back, fl, oy, c0, de, 0)
	# the glow, low on the back walls, behind the lit openings only
	var gy1 := oy
	for f in Plan.loggia_lit_spans():
		var sp: Array = f
		var t0: float = float(sp[1])
		var t1: float = float(sp[2])
		if sp[0] == "front":
			s.add(t0, t1, fl, gy1, back, back + li, GLOW)
		else:
			s.add(back, back + li, fl, gy1, t0, t1, GLOW)
	# the piers between the openings
	for i in fo.size() - 1:
		s.add(float(fo[i][1]), float(fo[i + 1][0]), fl, oy, -h - 0.4, -h + Plan.LOGGIA_PIER_D, LPIER)
	for i in wo.size() - 1:
		s.add(-h - 0.4, -h + Plan.LOGGIA_PIER_D, fl, oy, float(wo[i][1]), float(wo[i + 1][0]), LPIER)
	# one dark column in each opening, set back
	var cw := Plan.LOGGIA_COL_W * 0.5
	var ca := -h + Plan.LOGGIA_COL_BACK
	for o in fo:
		var m: float = (float(o[0]) + float(o[1])) * 0.5
		s.add(m - cw, m + cw, fl, oy, ca, ca + Plan.LOGGIA_COL_W, COLUMN)
	for o in wo:
		var m: float = (float(o[0]) + float(o[1])) * 0.5
		s.add(ca, ca + Plan.LOGGIA_COL_W, fl, oy, m - cw, m + cw, COLUMN)


## The roof: four planes falling inward from the cornice's top edge to the lantern, in two dark
## tones (north / south vs east / west) so the pitch reads from above, a thin lighter line on each
## hip, the cornice's upper band as their outer faces (a light lip at the top), and the lantern.
func _roof(hc: float, ry: float, cy1: float) -> void:
	var sk := Plan.HALF_LANTERN
	var sh := Callable(self, "col").bind(STONE)
	var lip := Callable(self, "col").bind(LIP)
	var ly := cy1 - Plan.LIP_H
	var c := [Vector3(-hc, 0, hc), Vector3(hc, 0, hc), Vector3(hc, 0, -hc), Vector3(-hc, 0, -hc)]
	var ns := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
	var nns := []
	for i in 4:
		var a: Vector3 = c[i]
		var bb: Vector3 = c[(i + 1) % 4]
		b.quad(a + Vector3(0, ry, 0), bb + Vector3(0, ry, 0), bb + Vector3(0, ly, 0), a + Vector3(0, ly, 0), sh, ns[i])
		b.quad(a + Vector3(0, ly, 0), bb + Vector3(0, ly, 0), bb + Vector3(0, cy1, 0), a + Vector3(0, cy1, 0), lip, ns[i])
		var ia: Vector3 = a * (sk / hc)
		var ib: Vector3 = bb * (sk / hc)
		var nn: Vector3 = (-ns[i] * Plan.ROOF_DROP + Vector3(0, hc - sk, 0)).normalized()
		nns.append(nn)
		var tone := Callable(self, "col").bind(ROOF_A if i % 2 == 0 else ROOF_B)
		b.quad(a + Vector3(0, cy1, 0), bb + Vector3(0, cy1, 0), ib + Vector3(0, ry, 0), ia + Vector3(0, ry, 0), tone, nn)
	var hip := Callable(self, "col").bind(HIP)
	for i in 4:
		var a: Vector3 = c[i]
		var fi := 1.0 - 2.0 / hc
		var p0: Vector3 = a * fi + Vector3(0, ry + (hc * fi - sk) / (hc - sk) * (cy1 - ry) + 0.12, 0)
		var p1: Vector3 = a * (sk / hc) + Vector3(0, ry + 0.12, 0)
		var n: Vector3 = (nns[i] + nns[(i + 3) % 4]).normalized()
		var side: Vector3 = (p1 - p0).cross(n).normalized() * 0.6
		b.quad(p0 - side, p0 + side, p1 + side, p1 - side, hip, n)
	# the lantern: a raised glass box, dark mullions, a flat lid with a lip
	var s := Solid.new()
	var lh := Plan.LANTERN_H
	s.add(-sk - 0.6, sk + 0.6, ry, ry + 1.5, -sk - 0.6, sk + 0.6, PIER)
	s.add(-sk, sk, ry + 1.5, ry + lh, -sk, sk, SKY_GLASS)
	var m := -sk + Plan.LANTERN_MULLION
	while m < sk - 0.1:
		for sd in [-1.0, 1.0]:
			var oa: float = sd * sk
			var ob: float = sd * (sk + 0.3)
			s.add(m - 0.4, m + 0.4, ry + 1.5, ry + lh, minf(oa, ob), maxf(oa, ob), DARK)
			s.add(minf(oa, ob), maxf(oa, ob), ry + 1.5, ry + lh, m - 0.4, m + 0.4, DARK)
		m += Plan.LANTERN_MULLION
	s.add(-sk - 1.5, sk + 1.5, ry + lh, ry + lh + 1.2, -sk - 1.5, sk + 1.5, PIER)
	s.add(-sk + 2.0, sk - 2.0, ry + lh + 1.2, ry + lh + 2.0, -sk + 2.0, sk - 2.0, DARK)
	s.emit(b, Callable(self, "col"))


## THE CHIMNEY STACK on the back (local north = world west), rising from the north roof plane over
## the cornice's top: a blunt block with the flue's three flutes, a cap course and a dark crown.
func _stack(ry: float, cy1: float) -> void:
	var s := Solid.new()
	var w := Plan.STACK_W * 0.5
	var d0: float = Plan.STACK_D.x
	var d1: float = Plan.STACK_D.y
	var top := cy1 + Plan.STACK_H
	s.add(-w, w, ry, top, d0, d1, PIER)
	_edges_box(s, -w, w, d0, d1, ry, top)
	# the flutes on its outer (north) face and on its inner (south) face
	for gx in Plan.flue_grooves():
		var x: float = gx * (Plan.STACK_W / Plan.FLUE_W)
		s.add(x - 0.8, x + 0.8, cy1, top - 4.0, d1 - 1.2, d1 + 0.1, 0)
		s.add(x - 0.8, x + 0.8, cy1 + 2.0, top - 4.0, d0 - 0.1, d0 + 1.2, 0)
	s.add(-w - 1.2, w + 1.2, top - 4.0, top - 1.5, d0 - 1.2, d1 + 1.2, PIER)
	s.add(-w + 1.5, w - 1.5, top - 1.5, top, d0 + 1.5, d1 - 1.5, DARK)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	s.emit(b, Callable(self, "col"))


func _edges_box(s, x0: float, x1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	for x in [[x0 - EDGE_O, x0 + EDGE_W], [x1 - EDGE_W, x1 + EDGE_O]]:
		for d in [[d0 - EDGE_O, d0 + EDGE_W], [d1 - EDGE_W, d1 + EDGE_O]]:
			s.add(x[0], x[1], y0, y1, d[0], d[1], EDGE)
