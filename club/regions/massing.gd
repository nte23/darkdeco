extends RefCounted
## THE QUORUM, pass 1: the MASSING of every part (club/plan.gd has the design). Big forms only:
## the plinth, trunk and broad stepped buttresses, the sheer block with FLUSH corners (edge strips
## only), the base course, the L5 band course, the gate portal (two square reveals and a round
## inner arch) with the drive-in court, the pylons, the apron, the L2 ledge, shop and speakeasy
## door, the coal dock and the flue on the back, the lift slot and its landings, the loggia belt on
## both street faces, the balcony course, the bed, the 10 m cornice and the roof falling inward in
## two dark tones to a low glass lantern. Painted stone from the start (Plan.stone_col: the height
## ramp, the E/W face step, DEEP on faces looking up or down) and the two lit signature elements as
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
const SKY_GLASS := 7   ## the roof lantern's glass, dim
const ROOF_A := 8      ## the roof planes facing north / south (DEEP) ...
const ROOF_B := 9      ## ... and east / west (a step lighter)
const HIP := 10        ## the hip lines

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
# FOOT: ground_y() .. foot_y1() (L1): the plinth, the trunk, two broad stepped buttresses a face,
# the dock deck under L1 (the trunk's top is the 4.5 m ledge round the block at L1)

func _foot() -> void:
	var s := Solid.new()
	var g := Plan.ground_y()
	var y1 := Plan.foot_y1()
	var h := Plan.HALF_FOOT
	s.add(-h, h, g, y1, -h, h, STONE)
	_edges(s, h, g, y1)
	var hp := Plan.HALF_PLINTH
	s.add(-hp, hp, g, g + Plan.PLINTH_H, -hp, hp, STONE)
	var ys := g + (y1 - g) * Plan.BUTTRESS_STEP_F
	var ye := g + (y1 - g) * Plan.BUTTRESS_END_F
	var bo := h + Plan.BUTTRESS_OUT
	var bw := Plan.BUTTRESS_W * 0.5
	for t in [-Plan.BUTTRESS_T, Plan.BUTTRESS_T]:
		for face in 4:
			# full depth low down, one step back, dying into the trunk under L1
			_fbox(s, face, t - bw, t + bw, h - 0.5, bo, g, ys, PIER)
			_fbox(s, face, t - bw + 1.5, t + bw - 1.5, h - 0.5, h + Plan.BUTTRESS_OUT * 0.5, ys, ye, PIER)
	# the coal dock's deck at L1 on the back (north), out from the trunk, on stepped brackets
	var dw := Plan.DOCK_DECK_W * 0.5
	var dt := Plan.DOCK_DECK_T
	var d1 := h + Plan.DOCK_DECK_OUT
	s.add(-dw, dw, y1 - dt, y1, h - 0.5, d1, STONE)
	for x in [-dw + 1.0, dw - 3.0]:
		s.add(x, x + 2.0, y1 - dt - Plan.BRACKET_A, y1 - dt, h, d1 - 2.0, PIER)
		s.add(x, x + 2.0, y1 - dt - Plan.BRACKET_B, y1 - dt - Plan.BRACKET_A, h, h + 3.0, PIER)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	s.emit(b, Callable(self, "col"))


# -------------------------------------------------------------------------------------------
# BLOCK: foot_y1() .. loggia_y0(): the sheer block (flush corners), base course, the L5 band, the
# gate portal and court, pylons, apron, L2 shop and ledge, the dock bay and hood, the flue, the
# lift slot and its landings

func _block() -> void:
	var s := Solid.new()
	var y0 := Plan.foot_y1()
	var y1 := Plan.loggia_y0()
	var h := Plan.HALF_A
	var g := Plan.gate_y()
	s.add(-h, h, y0, y1, -h, h, STONE)
	_edges(s, h, y0, y1)
	var bo := h + Plan.BASE_OUT
	s.add(-bo, bo, y0, y0 + Plan.BASE_H, -bo, bo, PIER)
	# THE BAND COURSE at L5 round all four faces: the portal's lintel line
	var nb := h + Plan.BAND_OUT
	s.add(-nb, nb, Plan.band_y0(), Plan.band_y1(), -nb, nb, PIER)
	# the pylons flanking the portal, L3 .. the seam, standing through the band
	var px := Plan.ARCH_W * 0.5 + Plan.PYLON_GAP
	for sx in [-1.0, 1.0]:
		var xa: float = sx * px
		var xb: float = sx * (px + Plan.PYLON_W)
		s.add(minf(xa, xb), maxf(xa, xb), Plan.pylon_y0(), y1, -h - Plan.PYLON_OUT, -h + 0.5, PIER)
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
	s.add(-Plan.DOOR.x * 0.5, Plan.DOOR.x * 0.5, g, g + Plan.DOOR.y + Plan.COLUMN.y, cd1, cd1 + 0.3, HOT)
	# the apron: an 8 m slab in front of the portal at L4, two stepped brackets, kerbs on its sides
	var aw := Plan.APRON_W * 0.5
	var ao := -h - Plan.APRON_OUT
	var at := Plan.APRON_T
	s.add(-aw, aw, g - at, g, ao, -h, STONE)
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (aw - 2.0)
		var xb: float = sx * (aw - 8.0)
		s.add(minf(xa, xb), maxf(xa, xb), g - at - Plan.BRACKET_A, g - at, ao + 2.0, -h, PIER)
		s.add(minf(xa, xb), maxf(xa, xb), g - at - Plan.BRACKET_B, g - at - Plan.BRACKET_A, -h - 3.0, -h, PIER)
		var ka: float = sx * aw
		var kb: float = sx * (aw - 0.5)
		s.add(minf(ka, kb), maxf(ka, kb), g, g + 1.1, ao, -h, PIER)
	# the tobacconist (L2): a lit shop recess, the speakeasy door beside it, the ledge on corbels
	var sy := Plan.shop_y()
	s.add(Plan.SHOP_X.x, Plan.SHOP_X.y, sy, sy + Plan.SHOP_H, -h, -h + Plan.SHOP_DEPTH, 0)
	s.add(Plan.SHOP_X.x, Plan.SHOP_X.y, sy, sy + Plan.SHOP_H, -h + Plan.SHOP_DEPTH, -h + Plan.SHOP_DEPTH + 0.3, GLOW)
	s.add(Plan.SPEAKEASY_X.x, Plan.SPEAKEASY_X.y, sy, sy + 5.0, -h, -h + 1.0, 0)
	s.add(Plan.SPEAKEASY_X.x, Plan.SPEAKEASY_X.y, sy, sy + 5.0, -h + 1.0, -h + 1.3, DARK)
	var lo := -h - Plan.LEDGE_OUT
	var lt := Plan.LEDGE_T
	s.add(Plan.LEDGE_X.x, Plan.LEDGE_X.y, sy - lt, sy, lo, -h, STONE)
	for x in [Plan.LEDGE_X.x + 1.0, Plan.LEDGE_X.y - 4.0]:
		s.add(x, x + 3.0, sy - lt - Plan.BRACKET_A * 0.67, sy - lt, lo + 2.0, -h, PIER)
		s.add(x, x + 3.0, sy - lt - Plan.BRACKET_B * 0.72, sy - lt - Plan.BRACKET_A * 0.67, -h - 3.0, -h, PIER)
	# the coal dock (L1, back = north): the hooded bay, its dark back
	var bw := Plan.DOCK_BAY_W * 0.5
	s.add(-bw, bw, y0, y0 + Plan.DOCK_BAY_H, h - Plan.DOCK_BAY_DEPTH, h + Plan.BASE_OUT + 0.1, 0)
	s.add(-bw, bw, y0, y0 + Plan.DOCK_BAY_H, h - Plan.DOCK_BAY_DEPTH - 0.3, h - Plan.DOCK_BAY_DEPTH, DARK)
	s.add(-bw - 2.0, bw + 2.0, y0 + Plan.DOCK_BAY_H, y0 + Plan.DOCK_BAY_H + 3.0, h, h + Plan.HOOD_OUT, STONE)
	# the flue channel above the hood, up through the seam (top part carries on to its head)
	var fw := Plan.FLUE_W * 0.5
	s.add(-fw, fw, y0 + Plan.DOCK_BAY_H + 3.0, y1, h - 0.5, h + Plan.FLUE_OUT, PIER)
	# the lift slot (east face) and its landings below the seam
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, y0, y1, Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, y0, y1, Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	for l in Plan.lift_landings():
		var bx: AABB = l
		if bx.end.y <= y1:
			s.add(bx.position.x, bx.end.x, bx.position.y, bx.end.y, bx.position.z, bx.end.z, STONE)
	# light: subdivide only round the sources
	s.light_zone(Vector3(-24, g - 2.0, -h - Plan.APRON_OUT - 1.0), Vector3(24, Plan.reveal_head_y(0) + 1.0, cd1 + 1.0), 3.0)
	s.light_zone(Vector3(Plan.LEDGE_X.x - 2.0, sy - 4.0, lo - 1.0), Vector3(Plan.LEDGE_X.y + 2.0, sy + Plan.SHOP_H + 3.0, -h + Plan.SHOP_DEPTH + 1.0), 2.0)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	s.cut_y(Plan.arch_spring_y())
	s.emit(b, Callable(self, "col"))
	_arch()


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


## The point where the ray from the spring centre at angle t meets the square of half size r.
func _sq(t: float, r: float, ys: float, top: float, z: float) -> Vector3:
	var c := cos(t)
	var s := sin(t)
	var m := maxf(absf(c), s)
	return Vector3(r * c / m, minf(ys + r * s / m, top), z)


# -------------------------------------------------------------------------------------------
# TOP: loggia_y0() .. cornice_y1(): the loggia belt, the balcony course, the bed, the cornice,
# the flue head, the lift's head and loggia landing, the roof and its lantern

func _top() -> void:
	var s := Solid.new()
	var y0 := Plan.loggia_y0()
	var y1 := Plan.cornice_y0()
	var h := Plan.HALF_A
	var fl := Plan.loggia_floor_y()
	var oy := Plan.loggia_open_y1()
	s.add(-h, h, y0, y1, -h, h, STONE)
	_edges(s, h, y0, y1)
	var back := -h + Plan.LOGGIA_DEPTH
	var fo: Array = Plan.loggia_openings(Plan.LOGGIA_FRONT_N)
	var wo: Array = Plan.loggia_openings(Plan.LOGGIA_WEST_N)
	var xe: float = fo[fo.size() - 1][1]
	var de: float = wo[wo.size() - 1][1]
	var c0: float = fo[0][0]                 # the free corner pier's inner edge (-38)
	# the galleries (air), then their lit back walls, then the piers again
	s.add(c0, xe, fl, oy, -h, back, 0)
	s.add(-h, back, fl, oy, c0, de, 0)
	s.add(back, xe, fl, oy, back, back + 0.3, GLOW)
	s.add(back, back + 0.3, fl, oy, back, de, GLOW)
	for i in fo.size() - 1:
		s.add(float(fo[i][1]), float(fo[i + 1][0]), fl, oy, -h - 0.4, -h + Plan.LOGGIA_PIER_D, PIER)
	for i in wo.size() - 1:
		s.add(-h - 0.4, -h + Plan.LOGGIA_PIER_D, fl, oy, float(wo[i][1]), float(wo[i + 1][0]), PIER)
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
	var fw := Plan.FLUE_W * 0.5
	var hy := y1 - Plan.FLUE_HEAD_H
	s.add(-fw, fw, y0, hy, h - 0.5, h + Plan.FLUE_OUT, PIER)
	s.add(-Plan.FLUE_HEAD_W * 0.5, Plan.FLUE_HEAD_W * 0.5, hy, y1, h - 0.5, h + Plan.FLUE_HEAD_OUT, PIER)
	# the lift slot carries on over the loggia floor (the cab's head), its landing at the floor
	var lt := Plan.lift_top_y()
	s.add(h - Plan.LIFT_DEPTH, h + 2.0, y0, lt, Plan.LIFT_D.x, Plan.LIFT_D.y, 0)
	s.add(h - Plan.LIFT_DEPTH - 0.3, h - Plan.LIFT_DEPTH, y0, lt, Plan.LIFT_D.x, Plan.LIFT_D.y, DARK)
	for l in Plan.lift_landings():
		var bx: AABB = l
		if bx.position.y >= y0:
			s.add(bx.position.x, bx.end.x, bx.position.y, bx.end.y, bx.position.z, bx.end.z, STONE)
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


## The roof: four planes falling inward from the cornice's top edge to the lantern, in two dark
## tones (north / south vs east / west) so the pitch reads from above, a thin lighter line on each
## hip, the cornice's upper band as their outer faces, and the low glass lantern in the middle.
func _roof(hc: float, ry: float, cy1: float) -> void:
	var sk := Plan.HALF_LANTERN
	var sh := Callable(self, "col").bind(PIER)
	var c := [Vector3(-hc, 0, hc), Vector3(hc, 0, hc), Vector3(hc, 0, -hc), Vector3(-hc, 0, -hc)]
	var ns := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
	var nns := []
	for i in 4:
		var a: Vector3 = c[i]
		var bb: Vector3 = c[(i + 1) % 4]
		b.quad(a + Vector3(0, ry, 0), bb + Vector3(0, ry, 0), bb + Vector3(0, cy1, 0), a + Vector3(0, cy1, 0), sh, ns[i])
		# the inward plane from the top edge down to the lantern's edge
		var ia: Vector3 = a * (sk / hc)
		var ib: Vector3 = bb * (sk / hc)
		var nn: Vector3 = (-ns[i] * Plan.ROOF_DROP + Vector3(0, hc - sk, 0)).normalized()
		nns.append(nn)
		var tone := Callable(self, "col").bind(ROOF_A if i % 2 == 0 else ROOF_B)
		b.quad(a + Vector3(0, cy1, 0), bb + Vector3(0, cy1, 0), ib + Vector3(0, ry, 0), ia + Vector3(0, ry, 0), tone, nn)
	# the hips: a thin lighter strip just over each valley line, corner to lantern corner
	var hip := Callable(self, "col").bind(HIP)
	for i in 4:
		var a: Vector3 = c[i]
		var p0: Vector3 = a + Vector3(0, cy1 + 0.12, 0)
		var p1: Vector3 = a * (sk / hc) + Vector3(0, ry + 0.12, 0)
		var n: Vector3 = (nns[i] + nns[(i + 3) % 4]).normalized()
		var side: Vector3 = (p1 - p0).cross(n).normalized() * 0.6
		b.quad(p0 - side, p0 + side, p1 + side, p1 - side, hip, n)
	# the lantern: a low flat-topped glass box, dark mullions round it
	var s := Solid.new()
	s.add(-sk, sk, ry, ry + Plan.LANTERN_H, -sk, sk, SKY_GLASS)
	var m := -sk + Plan.LANTERN_MULLION
	while m < sk - 0.1:
		for sd in [-1.0, 1.0]:
			var oa: float = sd * sk
			var ob: float = sd * (sk + 0.3)
			s.add(m - 0.4, m + 0.4, ry, ry + Plan.LANTERN_H, minf(oa, ob), maxf(oa, ob), DARK)
			s.add(minf(oa, ob), maxf(oa, ob), ry, ry + Plan.LANTERN_H, m - 0.4, m + 0.4, DARK)
		m += Plan.LANTERN_MULLION
	s.add(-sk - 0.3, sk + 0.3, ry + Plan.LANTERN_H, ry + Plan.LANTERN_H + 0.6, -sk - 0.3, sk + 0.3, DARK)
	s.emit(b, Callable(self, "col"))


# -------------------------------------------------------------------------------------------
# helpers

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
			if absf(n.y) > 0.8:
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
			return Plan.DEEP.lerp(Plan.LIT, 0.16 if n.y > 0.5 else 0.42)
		ROOF_A:
			return Plan.DEEP
		ROOF_B:
			return Plan.DEEP.lerp(Plan.TEAL, 0.12)
		HIP:
			return Plan.DEEP.lerp(Plan.EDGE, 0.22)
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
	return c.lerp(Plan.DEEP, 0.85 * k) if k > 0.0 else c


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
