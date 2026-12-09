extends RefCounted
## THE QUORUM, pass 1: the MASSING of every part (club/plan.gd has the design). Big forms only:
## the trunk and its buttresses, the sheer block with its corner piers, the gate arch in three
## reveals with the drive-in court, the pylons, the apron, the L2 ledge and shop recess, the coal
## dock and the flue on the back, the lift slot, the loggia, the corbels, the cornice and the roof
## falling inward to the skylight. Painted stone from the start (Plan.stone_col: the height ramp,
## the sky-side lift, DEEP on faces looking up or down) and the two lit signature elements as
## glowing back walls with their painted falloff: the LOGGIA and the COURT.
##
## Solids: each part is one club/solid.gd cell grid (ordered boxes, the outer skin emitted with
## explicit outward normals, always closed); the curved arch spandrels are built here by hand into
## a KEEP zone of the block's grid.
##
## SPLITTING (later pass): the three sections FOOT / BLOCK / TOP become regions/foot.gd,
## block.gd, top.gd (copy col(), the sources and the section; the arch goes with BLOCK), listed in
## scene.gd REGIONS instead of "massing".
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://club/plan.gd")
const Solid = preload("res://club/solid.gd")
const Light = preload("res://tower/light.gd")

## material ids of the cell grids
const STONE := 1
const PIER := 2
const EDGE := 3
const DARK := 4
const GLOW := 5        ## a warm lit back wall (loggia, shop): LIT, brighter low
const HOT := 6         ## the court's door and glass column
const SKY_GLASS := 7   ## the skylight, dim

const EDGE_W := 0.9
const EDGE_O := 0.08
const EDGE_MIX := 0.45
const SHADOW_H := 24.0   ## the cornice's painted shadow on the wall under it
const SEGS := 16       ## arch segments over the half circle (a multiple of 4)

var b
var srcs: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_sources()
	_foot()
	_block()
	_top()


## The painted light: the loggia's two back walls, the court's door and column, the shop.
func _sources() -> void:
	srcs = []
	var y0 := Plan.loggia_floor_y()
	var y1 := Plan.loggia_open_y1()
	var ym := (y0 + y1) * 0.5
	var hv := (y1 - y0) * 0.5
	var back := -Plan.HALF_A + Plan.LOGGIA_DEPTH          # -42
	var fo: Array = Plan.loggia_openings(Plan.LOGGIA_FRONT_N)
	var xe: float = fo[fo.size() - 1][1]
	var wo: Array = Plan.loggia_openings(Plan.LOGGIA_WEST_N)
	var de: float = wo[wo.size() - 1][1]
	# front gallery back wall (plane d = back, shining south = world +z)
	srcs.append(Light.area(Vector3((back + xe) * 0.5, ym, -back), Vector3(0, 0, 1),
		Vector3((xe - back) * 0.5, 0, 0), Vector3(0, hv, 0), 1.8, 9.0, Vector2(1, 0)))
	# west gallery back wall (plane x = back, shining west)
	srcs.append(Light.area(Vector3(back, ym, -(back + de) * 0.5), Vector3(-1, 0, 0),
		Vector3(0, 0, (de - back) * 0.5), Vector3(0, hv, 0), 1.8, 9.0, Vector2(1, 0)))
	# the court: the members' door and the glass column on its back wall
	var g := Plan.gate_y()
	var ch := (Plan.DOOR.y + Plan.COLUMN.y) * 0.5
	srcs.append(Light.area(Vector3(0, g + ch, -Plan.court_d1()), Vector3(0, 0, 1),
		Vector3(Plan.DOOR.x * 0.5, 0, 0), Vector3(0, ch, 0), 1.6, 14.0))
	# the tobacconist's lit shop front (L2)
	var s := Plan.shop_y()
	srcs.append(Light.area(Vector3((Plan.SHOP_X.x + Plan.SHOP_X.y) * 0.5, s + Plan.SHOP_H * 0.5, Plan.HALF_A - Plan.SHOP_DEPTH),
		Vector3(0, 0, 1), Vector3((Plan.SHOP_X.y - Plan.SHOP_X.x) * 0.5, 0, 0), Vector3(0, Plan.SHOP_H * 0.5, 0), 1.0, 5.0))


# -------------------------------------------------------------------------------------------
# FOOT: ground_y() .. foot_y1() (L1): the trunk, two buttresses a face, the dock deck under L1

func _foot() -> void:
	var s := Solid.new()
	var g := Plan.ground_y()
	var y1 := Plan.foot_y1()
	var h := Plan.HALF_FOOT
	s.add(-h, h, g, y1, -h, h, STONE)
	_edges(s, h, g, y1)
	var bo := h + Plan.BUTTRESS_OUT
	var bw := Plan.BUTTRESS_W * 0.5
	for t in [-Plan.BUTTRESS_T, Plan.BUTTRESS_T]:
		for face in 4:
			# full depth low down, one step back half way up, dying into the trunk under L1
			_fbox(s, face, t - bw, t + bw, h - 0.5, bo, g, y1 - 150.0, PIER)
			_fbox(s, face, t - bw, t + bw, h - 0.5, h + Plan.BUTTRESS_OUT * 0.5, y1 - 150.0, y1 - 40.0, PIER)
	# the coal dock's deck at L1 on the back (north), on two stepped brackets
	var dw := Plan.DOCK_DECK_W * 0.5
	var ha := Plan.HALF_A
	s.add(-dw, dw, y1 - 2.0, y1, ha, ha + Plan.DOCK_DECK_OUT, STONE)
	for x in [-dw + 1.0, dw - 3.0]:
		s.add(x, x + 2.0, y1 - 10.0, y1 - 2.0, ha, ha + Plan.DOCK_DECK_OUT - 2.0, PIER)
		s.add(x, x + 2.0, y1 - 18.0, y1 - 10.0, ha, ha + 3.0, PIER)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	s.emit(b, Callable(self, "col"))


# -------------------------------------------------------------------------------------------
# BLOCK: foot_y1() .. loggia_y0(): the sheer block, the gate and court, pylons, apron, L2 shop
# and ledge, the dock bay and hood, the flue, the lift slot

func _block() -> void:
	var s := Solid.new()
	var y0 := Plan.foot_y1()
	var y1 := Plan.loggia_y0()
	var h := Plan.HALF_A
	var g := Plan.gate_y()
	s.add(-h, h, y0, y1, -h, h, STONE)
	var bo := h + Plan.BASE_OUT
	s.add(-bo, bo, y0, y0 + Plan.BASE_H, -bo, bo, PIER)
	_corners(s, y0, y1, true)
	# the pylons flanking the gate, L2 .. the seam
	var px := Plan.ARCH_W * 0.5 + Plan.PYLON_GAP
	for sx in [-1.0, 1.0]:
		var xa: float = sx * px
		var xb: float = sx * (px + Plan.PYLON_W)
		s.add(minf(xa, xb), maxf(xa, xb), Plan.shop_y(), y1, -h - Plan.PYLON_OUT, -h + 0.5, PIER)
	# the gate: the arch zone (built by _arch), the court behind it, its lit back wall
	var r0: Array = Plan.reveal(0)
	var cd0 := Plan.court_d0()
	var cd1 := Plan.court_d1()
	s.add(-r0[0], r0[0], g, Plan.arch_crown_y(), -h, cd0, Solid.KEEP)
	var cw := Plan.COURT_W * 0.5
	s.add(-cw, cw, g, Plan.court_top_y(), cd0, cd1, 0)
	s.add(-Plan.DOOR.x * 0.5, Plan.DOOR.x * 0.5, g, g + Plan.DOOR.y + Plan.COLUMN.y, cd1, cd1 + 0.3, HOT)
	# the apron: an 8 m slab in front of the arch at L4, two stepped brackets, kerbs on its sides
	var aw := Plan.APRON_W * 0.5
	var ao := -h - Plan.APRON_OUT
	s.add(-aw, aw, g - Plan.APRON_T, g, ao, -h, STONE)
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (aw - 2.0)
		var xb: float = sx * (aw - 8.0)
		s.add(minf(xa, xb), maxf(xa, xb), g - Plan.APRON_T - 9.0, g - Plan.APRON_T, ao + 2.0, -h, PIER)
		s.add(minf(xa, xb), maxf(xa, xb), g - Plan.APRON_T - 20.0, g - Plan.APRON_T - 9.0, -h - 3.0, -h, PIER)
		var ka: float = sx * aw
		var kb: float = sx * (aw - 0.5)
		s.add(minf(ka, kb), maxf(ka, kb), g, g + 1.1, ao, -h - Plan.PYLON_OUT, PIER)
	# the tobacconist (L2): a lit shop recess, the railed ledge on coved corbels
	var sy := Plan.shop_y()
	s.add(Plan.SHOP_X.x, Plan.SHOP_X.y, sy, sy + Plan.SHOP_H, -h, -h + Plan.SHOP_DEPTH, 0)
	s.add(Plan.SHOP_X.x, Plan.SHOP_X.y, sy, sy + Plan.SHOP_H, -h + Plan.SHOP_DEPTH, -h + Plan.SHOP_DEPTH + 0.3, GLOW)
	var lo := -h - Plan.LEDGE_OUT
	s.add(Plan.LEDGE_X.x, Plan.LEDGE_X.y, sy - 3.0, sy, lo, -h, STONE)
	for x in [Plan.LEDGE_X.x + 1.0, Plan.LEDGE_X.y - 4.0]:
		s.add(x, x + 3.0, sy - 9.0, sy - 3.0, lo + 2.0, -h, PIER)
		s.add(x, x + 3.0, sy - 16.0, sy - 9.0, -h - 3.0, -h, PIER)
	# the coal dock (L1, back = north): the hooded bay, its dark back
	var bw := Plan.DOCK_BAY_W * 0.5
	s.add(-bw, bw, y0, y0 + Plan.DOCK_BAY_H, h - Plan.DOCK_BAY_DEPTH, h + Plan.BASE_OUT + 0.1, 0)
	s.add(-bw, bw, y0, y0 + Plan.DOCK_BAY_H, h - Plan.DOCK_BAY_DEPTH - 0.3, h - Plan.DOCK_BAY_DEPTH, DARK)
	s.add(-bw - 2.0, bw + 2.0, y0 + Plan.DOCK_BAY_H, y0 + Plan.DOCK_BAY_H + 3.0, h, h + Plan.HOOD_OUT, STONE)
	# the flue channel above the hood, up through the seam (top part carries on to its head)
	var fw := Plan.FLUE_W * 0.5
	s.add(-fw, fw, y0 + Plan.DOCK_BAY_H + 3.0, y1, h - 0.5, h + Plan.FLUE_OUT, PIER)
	# the lift slot (east face)
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, y0, y1, Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, y0, y1, Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	# light: subdivide only round the sources
	s.light_zone(Vector3(-24, g - 2.0, -h - Plan.APRON_OUT - 1.0), Vector3(24, Plan.arch_crown_y() + 1.0, cd1 + 1.0), 3.0)
	s.light_zone(Vector3(Plan.LEDGE_X.x - 2.0, sy - 4.0, lo - 1.0), Vector3(Plan.LEDGE_X.y + 2.0, sy + Plan.SHOP_H + 3.0, -h + Plan.SHOP_DEPTH + 1.0), 2.0)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	s.cut_y(Plan.arch_spring_y())
	s.emit(b, Callable(self, "col"))
	_arch()


## The gate arch: REVEALS nested round arches stepping in and back, built by hand into the
## block's KEEP zone: each reveal's front face (the spandrels of the outer one, a ring band for
## the inner ones), its jambs and curved soffit, its floor, and the lunette over the court.
func _arch() -> void:
	var g := Plan.gate_y()
	var ys := Plan.arch_spring_y()
	var sh := Callable(self, "col").bind(STONE)
	var top := Plan.arch_crown_y()
	var prev := 0.0
	for k in Plan.REVEALS:
		var rv: Array = Plan.reveal(k)
		var r: float = rv[0]
		var z0: float = -float(rv[1])     # front plane (world z)
		var z1: float = -float(rv[2])
		var nf := Vector3(0, 0, 1)
		# front face
		for i in SEGS:
			var t0 := PI * float(i) / SEGS
			var t1 := PI * float(i + 1) / SEGS
			var a0 := Vector3(r * cos(t0), ys + r * sin(t0), z0)
			var a1 := Vector3(r * cos(t1), ys + r * sin(t1), z0)
			var o0: Vector3
			var o1: Vector3
			if k == 0:
				o0 = _sq(t0, r, ys, top, z0)
				o1 = _sq(t1, r, ys, top, z0)
			else:
				o0 = Vector3(prev * cos(t0), ys + prev * sin(t0), z0)
				o1 = Vector3(prev * cos(t1), ys + prev * sin(t1), z0)
			b.quad(a0, a1, o1, o0, sh, nf)
		if k > 0:
			for sx in [-1.0, 1.0]:
				_vquad(Vector3(sx * r, g, z0), Vector3(sx * prev, g, z0), ys, sh, nf)
		# jambs (vertical, facing the opening's centre line), split for the light
		for sx in [-1.0, 1.0]:
			var nj := Vector3(-sx, 0, 0)
			var yy := g
			while yy < ys - 0.01:
				var yb := minf(yy + 4.0, ys)
				b.quad(Vector3(sx * r, yy, z0), Vector3(sx * r, yy, z1), Vector3(sx * r, yb, z1), Vector3(sx * r, yb, z0), sh, nj)
				yy = yb
		# soffit
		for i in SEGS:
			var t0 := PI * float(i) / SEGS
			var t1 := PI * float(i + 1) / SEGS
			var tm := (t0 + t1) * 0.5
			var ns := Vector3(-cos(tm), -sin(tm), 0)
			var p0 := Vector3(r * cos(t0), ys + r * sin(t0), 0)
			var p1 := Vector3(r * cos(t1), ys + r * sin(t1), 0)
			b.quad(p0 + Vector3(0, 0, z0), p1 + Vector3(0, 0, z0), p1 + Vector3(0, 0, z1), p0 + Vector3(0, 0, z1), sh, ns)
		# floor (split for the light)
		var nfl := 6
		for i in nfl:
			var xa := lerpf(-r, r, float(i) / nfl)
			var xb := lerpf(-r, r, float(i + 1) / nfl)
			b.quad(Vector3(xa, g, z0), Vector3(xb, g, z0), Vector3(xb, g, z1), Vector3(xa, g, z1), sh, Vector3.UP)
		prev = r
	# the lunette: the last reveal's arch above the court's soffit, at the court's front plane
	var zc := -Plan.court_d0()
	var ct := Plan.court_top_y()
	var pts := PackedVector3Array()
	var xs := sqrt(maxf(prev * prev - (ct - ys) * (ct - ys), 0.0))
	pts.append(Vector3(xs, ct, zc))
	for i in range(1, SEGS):
		var t := PI * float(i) / SEGS
		var p := Vector3(prev * cos(t), ys + prev * sin(t), zc)
		if p.y > ct + 0.05:
			pts.append(p)
	pts.append(Vector3(-xs, ct, zc))
	b.poly(pts, sh, Vector3(0, 0, 1))


## The point where the ray from the spring centre at angle t meets the square of half size r.
func _sq(t: float, r: float, ys: float, top: float, z: float) -> Vector3:
	var c := cos(t)
	var s := sin(t)
	var m := maxf(absf(c), s)
	return Vector3(r * c / m, minf(ys + r * s / m, top), z)


## A vertical quad between two points at y = g and up to y1 (in 4 m pieces), normal n.
func _vquad(pa: Vector3, pb: Vector3, y1: float, sh, n: Vector3) -> void:
	var yy := pa.y
	while yy < y1 - 0.01:
		var yb := minf(yy + 4.0, y1)
		b.quad(Vector3(pa.x, yy, pa.z), Vector3(pb.x, yy, pb.z), Vector3(pb.x, yb, pb.z), Vector3(pa.x, yb, pa.z), sh, n)
		yy = yb


# -------------------------------------------------------------------------------------------
# TOP: loggia_y0() .. cornice_y1(): the loggia, beam, corbels, cornice, the roof, the flue head

func _top() -> void:
	var s := Solid.new()
	var y0 := Plan.loggia_y0()
	var y1 := Plan.cornice_y0()
	var h := Plan.HALF_A
	var fl := Plan.loggia_floor_y()
	var oy := Plan.loggia_open_y1()
	s.add(-h, h, y0, y1, -h, h, STONE)
	_corners(s, y0, y1, false)
	var back := -h + Plan.LOGGIA_DEPTH
	var fo: Array = Plan.loggia_openings(Plan.LOGGIA_FRONT_N)
	var wo: Array = Plan.loggia_openings(Plan.LOGGIA_WEST_N)
	var xe: float = fo[fo.size() - 1][1]
	var de: float = wo[wo.size() - 1][1]
	var c0: float = fo[0][0]                 # the free corner pier's inner edge (-46)
	# the galleries (air), then their lit back walls, then the piers again
	s.add(c0, xe, fl, oy, -h, back, 0)
	s.add(-h, back, fl, oy, c0, de, 0)
	s.add(back, xe, fl, oy, back, back + 0.3, GLOW)
	s.add(back, back + 0.3, fl, oy, back, de, GLOW)
	for i in fo.size() - 1:
		s.add(float(fo[i][1]), float(fo[i + 1][0]), fl, oy, -h - 0.4, -h + Plan.LOGGIA_PIER_D, PIER)
	for i in wo.size() - 1:
		s.add(-h - 0.4, -h + Plan.LOGGIA_PIER_D, fl, oy, float(wo[i][1]), float(wo[i + 1][0]), PIER)
	# the bed under the cornice: two continuous steps over the beam (decision: no separate
	# corbels; five teeth a face read as machicolations, the rejected castle; NOTES.md)
	var step := Plan.LOGGIA_BEAM * 0.5
	var e1 := h + Plan.CORNER_OUT + 0.5
	var e2 := (e1 + Plan.HALF_CORNICE) * 0.5 + 0.5
	s.add(-e1, e1, oy, oy + step, -e1, e1, STONE)
	s.add(-e2, e2, oy + step, y1, -e2, e2, STONE)
	# the flue carries on from the block, its blunt head under the cornice
	var fw := Plan.FLUE_W * 0.5
	var hy := y1 - Plan.FLUE_HEAD_H
	s.add(-fw, fw, y0, hy, h - 0.5, h + Plan.FLUE_OUT, PIER)
	s.add(-Plan.FLUE_HEAD_W * 0.5, Plan.FLUE_HEAD_W * 0.5, hy, y1, h - 0.5, h + Plan.FLUE_HEAD_OUT, PIER)
	# the lift slot carries on to the loggia floor
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, y0, fl, Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, y0, fl, Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	# the cornice slab (its upper part is the roof hopper below)
	var hc := Plan.HALF_CORNICE
	var cy1 := Plan.cornice_y1()
	var ry := cy1 - Plan.ROOF_DROP
	s.add(-hc, hc, y1, ry, -hc, hc, PIER)
	s.light_zone(Vector3(-h - 2.0, y0 - 1.0, -h - 2.0), Vector3(xe + 1.0, y1 + 0.5, de + 1.0), 2.5)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	for f in [1.0, 0.75, 0.5, 0.25]:
		s.cut_y(y1 - SHADOW_H * f)
	s.emit(b, Callable(self, "col"))
	_roof(hc, ry, cy1)


## The roof: four planes falling inward from the cornice's top edge to the skylight, the
## cornice's upper band as their outer faces, the dim skylight in the middle.
func _roof(hc: float, ry: float, cy1: float) -> void:
	var sk := Plan.HALF_SKYLIGHT
	var sh := Callable(self, "col").bind(PIER)
	var dark := Callable(self, "col").bind(DARK)
	# outer band (vertical) per face, cut at the slab top
	var c := [Vector3(-hc, 0, hc), Vector3(hc, 0, hc), Vector3(hc, 0, -hc), Vector3(-hc, 0, -hc)]
	var ns := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
	for i in 4:
		var a: Vector3 = c[i]
		var bb: Vector3 = c[(i + 1) % 4]
		b.quad(a + Vector3(0, ry, 0), bb + Vector3(0, ry, 0), bb + Vector3(0, cy1, 0), a + Vector3(0, cy1, 0), sh, ns[i])
		# the inward plane from the top edge down to the skylight's edge
		var ia: Vector3 = a * (sk / hc)
		var ib: Vector3 = bb * (sk / hc)
		var nn: Vector3 = (-ns[i] * Plan.ROOF_DROP + Vector3(0, hc - sk, 0)).normalized()
		b.quad(a + Vector3(0, cy1, 0), bb + Vector3(0, cy1, 0), ib + Vector3(0, ry, 0), ia + Vector3(0, ry, 0), dark, nn)
	b.quad(Vector3(-sk, ry + 0.05, sk), Vector3(sk, ry + 0.05, sk), Vector3(sk, ry + 0.05, -sk), Vector3(-sk, ry + 0.05, -sk),
		Callable(self, "col").bind(SKY_GLASS), Vector3.UP)


# -------------------------------------------------------------------------------------------
# helpers

## Corner piers (CORNER_W, CORNER_OUT proud) with lighter edge strips. With `block` false (top
## part) the south-west pier is the loggia's free corner pier, the same box.
func _corners(s, y0: float, y1: float, _block_part: bool) -> void:
	var h := Plan.HALF_A
	var o := h + Plan.CORNER_OUT
	var w := Plan.CORNER_W
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (h - w)
			var xb: float = sx * o
			var da: float = sd * (h - w)
			var db: float = sd * o
			s.add(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), PIER)
			# edge strips on the pier's outer corner
			var ea: float = sx * (o - EDGE_W)
			var eb: float = sx * (o + EDGE_O)
			var fa: float = sd * (o - EDGE_W)
			var fb: float = sd * (o + EDGE_O)
			s.add(minf(ea, eb), maxf(ea, eb), y0, y1, minf(fa, fb), maxf(fa, fb), EDGE)
			# and a narrow lighter strip on each pylon front at its inner edge
			var ia: float = sx * (h - w)
			var ib: float = sx * (h - w + EDGE_W * 0.7)
			s.add(minf(ia, ib), maxf(ia, ib), y0, y1, minf(sd * o, sd * (o + EDGE_O)), maxf(sd * o, sd * (o + EDGE_O)), EDGE)
			var ja: float = sd * (h - w)
			var jb: float = sd * (h - w + EDGE_W * 0.7)
			s.add(minf(sx * o, sx * (o + EDGE_O)), maxf(sx * o, sx * (o + EDGE_O)), y0, y1, minf(ja, jb), maxf(ja, jb), EDGE)


## Edge strips on the four corners of a square of half width h.
func _edges(s, h: float, y0: float, y1: float) -> void:
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (h - EDGE_W)
			var xb: float = sx * (h + EDGE_O)
			var da: float = sd * (h - EDGE_W)
			var db: float = sd * (h + EDGE_O)
			s.add(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), EDGE)


## A box in a face's frame (face 0 north, 1 south, 2 east, 3 west): t along the face (x for
## north / south, d for east / west), o out from the centre.
func _fbox(s, face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, mat: int) -> void:
	match face:
		0: s.add(t0, t1, y0, y1, o0, o1, mat)
		1: s.add(t0, t1, y0, y1, -o1, -o0, mat)
		2: s.add(o0, o1, y0, y1, t0, t1, mat)
		_: s.add(-o1, -o0, y0, y1, t0, t1, mat)


## The colour of a material at point p with outward normal n (no fog in the design scene).
func col(p: Vector3, n: Vector3, mat: int) -> Color:
	match mat:
		EDGE:
			if absf(n.y) > 0.5:
				return Plan.DEEP
			return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)
		DARK:
			return Plan.DEEP.darkened(0.15)
		GLOW:
			var y0 := Plan.loggia_floor_y() if p.y > Plan.loggia_y0() else Plan.shop_y()
			var y1 := Plan.loggia_open_y1() if p.y > Plan.loggia_y0() else Plan.shop_y() + Plan.SHOP_H
			var t := clampf((p.y - y0) / maxf(y1 - y0, 1.0), 0.0, 1.0)
			return Plan.LIT_HOT.lerp(Plan.LIT, 0.35 + 0.5 * t)
		HOT:
			return Plan.LIT_HOT
		SKY_GLASS:
			return Plan.DEEP.lerp(Plan.LIT, 0.22)
		PIER:
			return Light.lit(Plan.stone_col(Plan.PIER, p, n), p, n, srcs)
		_:
			return Light.lit(_shadow(_recess(Plan.stone_col(Plan.wall_base(n), p, n), p, n), p, n), p, n, srcs)


## The cornice's painted shadow: the plain stone just under the cornice darkens toward it, so
## the overhang reads as one giant shadow line from every side (the corbels, PIER, stay light).
func _shadow(c: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return c
	var y1 := Plan.cornice_y0()
	var k := smoothstep(y1 - SHADOW_H, y1, p.y)
	return c.lerp(Plan.DEEP, 0.7 * k) if k > 0.0 else c


## Stone that stands back from the block's face (the reveals, the court, the galleries, the
## slots) is a step darker, deeper behind, so a recess reads as a recess before any light.
func _recess(c: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return c
	var h := Plan.HALF_A
	var back := 0.0
	if absf(n.z) > 0.5:
		back = h - absf(p.z) if signf(p.z) == signf(n.z) else 0.0
	elif absf(n.x) > 0.5:
		back = h - absf(p.x) if signf(p.x) == signf(n.x) else 0.0
	if back <= 0.3:
		# faces looking across a recess (jambs, gallery ends): judge by how deep in they are
		var dz := h - absf(p.z)
		var dx := h - absf(p.x)
		back = minf(dz, dx) if absf(n.x) > 0.5 and dz < 30.0 else back
		back = minf(dz, dx) if absf(n.z) > 0.5 and dx < 30.0 and back <= 0.3 else back
		if back <= 0.3:
			return c
	return c.lerp(Plan.DEEP, clampf(0.18 + back * 0.025, 0.0, 0.45))
