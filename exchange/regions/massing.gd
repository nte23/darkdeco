extends RefCounted
## PASS 1 MASSING of BOURSE (scene "exchange"): the real silhouette, from the ground to the lid,
## built from exchange/plan.gd. Closed solids only, explicit outward normals, painted stone (the
## plan's gradient, thin lighter edges, DEEP on faces looking up or down). The only lit things yet:
## BOURSE on the four attic faces, BOURSE on the portal's lintel, the vertical BOURSE on the east
## panel and THE BOARD's three (static) dot lines. No windows, no ornament, no figures, no rails
## (the kerbs on the dock and ledges are stand-ins for the nav pass).
##
## SPLITTING (a later pass): the marked sections below are the parts of plan.gd's PARTS list:
##   TRUNK + BLOCK -> regions/block.gd, FRONT -> regions/front.gd, LID -> regions/lid.gd,
##   the floors and kerbs -> regions/nav.gd. Copy the helpers at the bottom into each file.
## Overlapping closed boxes are used on purpose (a carved face is built from several boxes); every
## face that can be seen belongs to exactly one box and carries that box's shade.
##
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://exchange/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Letters = preload("res://press/letters.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.42       ## ... and how far their colour leans toward Plan.EDGE
const PYLON_LIFT := 0.16     ## the corner pylons lean a little toward the haze teal: four light
                             ## shafts framing the darker box (the strongbox's corners)
const HEAD_H := 14.0         ## the plain head band under the parapet, at the pier plane

const BOARD_TEXT := ["GOLD 112 VALM 88", "AUREL 41 HALC 77", "STEEL 9  AIRL 63"]

var b
var cuts: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	cuts.append(Plan.entry_y())

	_trunk()
	_block()
	_front()
	_lid()


# ===========================================================================================
# TRUNK: ground_y() .. works_y(): base course, core, buttresses (the pylons run on in _block)

func _trunk() -> void:
	var g := Plan.ground_y()
	var t1 := Plan.trunk_y1()
	var h := Plan.HALF_TRUNK
	box(-h, h, g, t1, -h, h, _sh("wall_col"))
	var bc := Plan.BASE_COURSE_HALF
	box(-bc, bc, t1, Plan.works_y(), -bc, bc, _sh("pier_col"))
	# buttress piers under the main piers: front / back along x, east / west along d
	var bw := Plan.BUTTRESS_W
	var bo := Plan.BUTTRESS_OUT
	var front_x := Plan.JAMB_X0 + Plan.JAMB_W * 0.5
	var back_x := Plan.NORTH_PIER_X0 + Plan.NORTH_PIER_W * 0.5
	var side_d := Plan.SIDE_PIER_D0 + Plan.SIDE_PIER_W * 0.5
	for s in [-1.0, 1.0]:
		box(s * front_x - bw * 0.5, s * front_x + bw * 0.5, g, t1, -bo, -h + 0.5, _sh("pier_col"))
		box(s * back_x - bw * 0.5, s * back_x + bw * 0.5, g, t1, h - 0.5, bo, _sh("pier_col"))
		box(h - 0.5, bo, g, t1, s * side_d - bw * 0.5, s * side_d + bw * 0.5, _sh("pier_col"))
		box(-bo, -h + 0.5, g, t1, s * side_d - bw * 0.5, s * side_d + bw * 0.5, _sh("pier_col"))
	# lighter edges on the buttress fronts (outer corners only)
	for s in [-1.0, 1.0]:
		_edge_post(s * (front_x + bw * 0.5), -bo, s, -1.0, g, t1)
		_edge_post(s * (back_x + bw * 0.5), bo, s, 1.0, g, t1)
		_edge_post(bo, s * (side_d + bw * 0.5), 1.0, s, g, t1)
		_edge_post(-bo, s * (side_d + bw * 0.5), -1.0, s, g, t1)


# ===========================================================================================
# BLOCK: works_y() .. parapet_y(): core, pylons, piers, the side compositions, the lift slot,
# the tube works and the duct bundle (the front's carved pieces are in _front)

func _block() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.parapet_y()
	var hc := Plan.HALF_CORE
	var hp := Plan.HALF_PIER
	var lw := Plan.LIFT_HW
	var lx := -(hc - Plan.LIFT_DEPTH)          # the lift slot's back wall (x)
	var wb := Plan.WORKS_BACK
	var whw := Plan.WORKS_HW
	var wy1 := y0 + Plan.WORKS_H

	# the core, carved round the lift slot (west) and the works bay (north)
	box(lx, hc, y0, y1, -40.0, wb, _sh("wall_col"))
	box(-hc, lx, y0, y1, -40.0, -lw, _sh("wall_col"))
	box(-hc, lx, y0, y1, lw, wb, _sh("wall_col"))
	box(lx - 0.1, lx + 0.1, y0, y1, -lw, lw, _sh("slot_col"))                 # lift slot back
	box(-hc, -whw, y0, y1, wb, hc, _sh_in("wall_col", 1.0, 0.0, whw))          # north, west of the bay
	box(whw, hc, y0, y1, wb, hc, _sh_in("wall_col", -1.0, 0.0, whw))           # north, east of the bay
	box(-whw, whw, wy1, y1, wb, hc, _sh("wall_col"))                           # over the bay
	box(-whw, whw, y0, wy1, wb - 0.1, wb + 0.1, _sh("slot_col"))               # bay back wall

	# the corner pylons, ground to parapet, one slot each
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_pylon(sx, sd)

	# the main piers: front jambs (in _front), east / west pair, north pair
	var sw := Plan.SIDE_PIER_W
	var s0 := Plan.SIDE_PIER_D0
	var nx0 := Plan.NORTH_PIER_X0
	var nw := Plan.NORTH_PIER_W
	for s in [-1.0, 1.0]:
		var da: float = s * s0
		var db: float = s * (s0 + sw)
		box(hc - 0.5, hp, y0, y1, minf(da, db), maxf(da, db), _sh("pier_col"))
		box(-hp, -hc + 0.5, y0, y1, minf(da, db), maxf(da, db), _sh("pier_col"))
		var xa: float = s * nx0
		var xb: float = s * (nx0 + nw)
		box(minf(xa, xb), maxf(xa, xb), y0, y1, hc - 0.5, hp, _sh("pier_col"))
		for e in [s0, s0 + sw]:
			_edge_post(hp, s * e, 1.0, s * (1.0 if e > s0 else -1.0), y0, y1)
			_edge_post(-hp, s * e, -1.0, s * (1.0 if e > s0 else -1.0), y0, y1)
		for e in [nx0, nx0 + nw]:
			_edge_post(s * e, hp, s * (1.0 if e > nx0 else -1.0), 1.0, y0, y1)

	# the plain head band under the parapet between the pylons (north, west; the front's is the
	# recess head, the east's the panel head)
	var inner := Plan.HALF_PYLON - Plan.PYLON_W
	box(-inner, inner, y1 - HEAD_H, y1, hc - 0.5, hp, _sh("pier_col"))
	box(-hp, -hc + 0.5, y1 - HEAD_H, y1, -inner, -lw, _sh("pier_col"))     # west: open over the lift slot
	box(-hp, -hc + 0.5, y1 - HEAD_H, y1, lw, inner, _sh("pier_col"))
	box(hc - 0.5, hp, y1 - HEAD_H, y1, -inner, inner, _sh("pier_col"))

	# EAST: the tall recessed panel between the east piers, with a head and a sill band
	var phd := Plan.PANEL_HD
	var p0 := Plan.layer_y(2)
	var p1 := Plan.recess_y1() + 4.0
	box(hc - 0.4, hc + 0.1, p0, p1, -phd, phd, _sh("recess_col"))
	box(hc - 0.5, hp, p1, y1, -phd, phd, _sh("pier_col"))
	box(hc - 0.5, hp, p0 - 12.0, p0, -phd, phd, _sh("pier_col"))
	var ph := float(Plan.NAME.length()) * Plan.PANEL_LETTER + float(Plan.NAME.length() - 1) * Plan.PANEL_GAP
	var ptop := 0.5 * (p0 + p1) + 0.5 * ph + 40.0
	Letters.emit_column(b, Plan.NAME, Vector3(hc + 0.25, ptop, 0.0), Vector3(1, 0, 0), Plan.PANEL_LETTER, Plan.LIT_HOT,
		{"gap": Plan.PANEL_GAP})

	# NORTH: the tube works bay with its hood, the bond-van deck, the three ducts
	box(-whw - 2.0, whw + 2.0, wy1, wy1 + Plan.HOOD_H, hc - 0.5, Plan.HALF_PYLON, _sh("pier_col"))
	var dhw := Plan.WORKS_DECK_HW
	box(-dhw, dhw, y0 - 2.5, y0, wb, Plan.WORKS_DECK_D, _sh("pier_col"))
	for s in [-1.0, 1.0]:
		var bx: float = s * (dhw - 2.0)
		box(bx - 1.2, bx + 1.2, y0 - 10.0, y0 - 2.5, hc, Plan.WORKS_DECK_D - 2.0, _sh("pier_col"))
		box(bx - 1.2, bx + 1.2, y0 - 20.0, y0 - 10.0, hc, Plan.WORKS_DECK_D - 6.0, _sh("pier_col"))
	for x in Plan.DUCT_X:
		prism(float(x), Plan.DUCT_D, Plan.DUCT_R, wy1 + Plan.HOOD_H, y1, _sh("pier_col"))


## A corner pylon at (sx, sd) signs: 12 x 12 from the ground to the parapet; one slot on its
## south (sd < 0) or north (sd > 0) face, full height; lighter strips on its three outer edges.
func _pylon(sx: float, sd: float) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.parapet_y()
	var o := Plan.HALF_PYLON
	var i := o - Plan.PYLON_W
	var cx := sx * (o - Plan.PYLON_W * 0.5)
	var hs := Plan.PYLON_SLOT_W * 0.5
	var da := minf(sd * i, sd * o)
	var db := maxf(sd * i, sd * o)
	var sh := Callable(self, "pylon_col").bind(cx)
	box(minf(sx * o, cx + hs * sx), maxf(sx * o, cx + hs * sx), y0, y1, da, db, sh)
	box(minf(sx * i, cx - hs * sx), maxf(sx * i, cx - hs * sx), y0, y1, da, db, sh)
	var sd_in := o - Plan.PYLON_SLOT_D
	box(cx - hs, cx + hs, y0, y1, minf(sd * i, sd * sd_in), maxf(sd * i, sd * sd_in), sh)
	_edge_post(sx * o, sd * o, sx, sd, y0, y1)
	_edge_post(sx * i, sd * o, -sx, sd, y0, y1)
	_edge_post(sx * o, sd * i, sx, -sd, y0, y1)


# ===========================================================================================
# FRONT: the south face, carved: the L2 office, the L4 recess with the portal, the board,
# the jamb piers, the brokers' dock (and the office ledge)

func _front() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.parapet_y()
	var hc := Plan.HALF_CORE
	var hp := Plan.HALF_PIER
	var ey := Plan.entry_y()
	var oy := Plan.office_y()
	var oy1 := oy + Plan.OFFICE_H
	var ohw := Plan.OFFICE_HW
	var rhw := Plan.RECESS_HW
	var ry1 := Plan.recess_y1()
	var rb := Plan.RECESS_BACK
	var phw := Plan.PORTAL_HW
	var py1 := ey + Plan.PORTAL_H
	var back := 40.0                           # the front pieces reach back to the core's front (d = -40)

	# below the recess, carved round the office (L2)
	box(-hc, -ohw, y0, ey, -hc, -back, _sh_in("wall_col", 1.0, 0.0, ohw))
	box(ohw, hc, y0, ey, -hc, -back, _sh_in("wall_col", -1.0, 0.0, ohw))
	box(-ohw, ohw, y0, oy, -hc, -back, _sh("wall_col"))
	box(-ohw, ohw, oy1, ey, -hc, -back, _sh("wall_col"))
	box(-ohw, ohw, oy, oy1, -hc + Plan.OFFICE_DEPTH, -back, _sh("recess_col"))
	# the office ledge on stepped corbels (rails: nav pass)
	box(-ohw, ohw, oy - 2.5, oy, -hc - Plan.LEDGE_OUT, -hc, _sh("pier_col"))
	box(-ohw + 2.0, ohw - 2.0, oy - 8.0, oy - 2.5, -hc - Plan.LEDGE_OUT + 3.5, -hc, _sh("pier_col"))
	box(-ohw + 4.0, ohw - 4.0, oy - 14.0, oy - 8.0, -hc - 2.0, -hc, _sh("pier_col"))
	_kerbs(-ohw, ohw, oy, -hc - Plan.LEDGE_OUT, -hc)

	# the recess: head band, sides, back wall round the portal, the portal's back (doors)
	box(-hc, hc, ry1, y1, -hc, -back, _sh("wall_col"))
	box(-hc, -rhw, ey, ry1, -hc, -back, _sh_in("wall_col", 1.0, 0.0, rhw))
	box(rhw, hc, ey, ry1, -hc, -back, _sh_in("wall_col", -1.0, 0.0, rhw))
	box(-rhw, -phw, ey, ry1, -rb, -back, _sh("recess_col"))
	box(phw, rhw, ey, ry1, -rb, -back, _sh("recess_col"))
	box(-phw, phw, py1, ry1, -rb, -back, _sh("recess_col"))
	box(-phw, phw, ey, py1, -(rb - Plan.PORTAL_DEPTH), -back, Plan.DEEP)

	# the jamb piers, full height, their inner faces the recess's outer reveal
	var jx0 := Plan.JAMB_X0
	var jx1 := jx0 + Plan.JAMB_W
	for s in [-1.0, 1.0]:
		box(minf(s * jx0, s * jx1), maxf(s * jx0, s * jx1), y0, y1, -hp, -hc + 0.5, _sh_in("pier_col", -s, 0.0, jx0 + 0.01))
		_edge_post(s * jx1, -hp, s, -1.0, y0, y1)
		_edge_post(s * jx0, -hp, -s, -1.0, y0, y1)

	# THE BOARD: a frame 1.5 proud round a dark field, three dot lines (static here)
	var by0 := Plan.board_y0()
	var by1 := by0 + Plan.BOARD_H
	var bhw := Plan.BOARD_HW
	var fr := Plan.BOARD_FRAME
	box(-bhw + fr, bhw - fr, by0 + fr, by1 - fr, -rb - 0.5, -rb + 0.2, Plan.BOARD_FIELD)
	var fsh := _sh("pier_col")
	box(-bhw, -bhw + fr, by0, by1, -rb - 1.5, -rb + 0.2, fsh)
	box(bhw - fr, bhw, by0, by1, -rb - 1.5, -rb + 0.2, fsh)
	box(-bhw + fr, bhw - fr, by0, by0 + fr, -rb - 1.5, -rb + 0.2, fsh)
	box(-bhw + fr, bhw - fr, by1 - fr, by1, -rb - 1.5, -rb + 0.2, fsh)
	var pitch := Plan.BOARD_LINE_H / 7.0
	for i in 3:
		Letters.dots(b, BOARD_TEXT[i], Vector3(0.0, Plan.board_line_y(i) + pitch * 0.5, rb + 0.55), Vector3(0, 0, 1),
			pitch, Plan.LIT if i != 1 else Plan.LIT_HOT, {"align": "center", "off": Plan.DOT_OFF})

	# BOURSE on the lintel band over the portal
	Letters.emit(b, Plan.NAME, Vector3(0.0, ey + Plan.LINTEL_Y, rb + 0.15), Vector3(0, 0, 1), Plan.LINTEL_LETTER, Plan.LIT_HOT)

	# THE LANDING: the brokers' dock off the recess floor, two stepped brackets, kerbs
	var dhw := Plan.DOCK_HW
	var dd := Plan.DOCK_D
	box(-dhw, dhw, ey - Plan.DOCK_THICK, ey, -dd, -hc, _sh("pier_col"))
	for s in [-1.0, 1.0]:
		var bx: float = s * Plan.BRACKET_X
		var bw := Plan.BRACKET_W * 0.5
		box(bx - bw, bx + bw, ey - 12.0, ey - Plan.DOCK_THICK, -dd + 2.0, -hc, _sh("pier_col"))
		box(bx - bw, bx + bw, ey - 22.0, ey - 12.0, -dd + 6.0, -hc, _sh("pier_col"))
		box(bx - bw, bx + bw, ey - 34.0, ey - 22.0, -dd + 10.0, -hc, _sh("pier_col"))
	_kerbs(-dhw, dhw, ey, -dd, -hc)
	# the recess floor's open edge either side of the dock
	var kh := Plan.KERB_H
	for s in [-1.0, 1.0]:
		box(minf(s * dhw, s * rhw), maxf(s * dhw, s * rhw), ey, ey + kh, -hc, -hc + 0.4, _sh("pier_col"))


## Kerbs on the three open edges (west, east, south) of a floor x0..x1, d0 (outer) .. d1 (wall).
func _kerbs(x0: float, x1: float, y: float, d0: float, d1: float) -> void:
	var kh := Plan.KERB_H
	var t := 0.4
	box(x0, x0 + t, y, y + kh, d0, d1, _sh("pier_col"))
	box(x1 - t, x1, y, y + kh, d0, d1, _sh("pier_col"))
	box(x0 + t, x1 - t, y, y + kh, d0, d0 + t, _sh("pier_col"))


# ===========================================================================================
# LID: parapet_y() .. attic_y1(): the pitched skirt, the lettered attic, the lift head and the
# roof walk

func _lid() -> void:
	var y0 := Plan.parapet_y()
	var hp := Plan.HALF_PIER
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	frustum(y0, hp, hp, Plan.lid_y(), ax, ad, Plan.DEEP)
	box(-ax, ax, y0, Plan.attic_y1(), -ad, ad, _sh("pier_col"))
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_edge_post(sx * ax, sd * ad, sx, sd, Plan.lid_y(), Plan.attic_y1())
	var ly := Plan.lid_y() + 0.5 * (Plan.attic_y1() - Plan.lid_y()) - Plan.LID_LETTER * 0.5
	var o := 0.15
	Letters.emit(b, Plan.NAME, Vector3(0.0, ly, ad + o), Vector3(0, 0, 1), Plan.LID_LETTER, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(0.0, ly, -ad - o), Vector3(0, 0, -1), Plan.LID_LETTER, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(ax + o, ly, 0.0), Vector3(1, 0, 0), Plan.LID_LETTER, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(-ax - o, ly, 0.0), Vector3(-1, 0, 0), Plan.LID_LETTER, Plan.LIT_HOT)

	# the lift head on the west edge (the slot runs on up its west face) and the roof walk
	var hc := Plan.HALF_CORE
	var lw := Plan.LIFT_HW
	var lx := -(hc - Plan.LIFT_DEPTH)
	var hx1 := -ax - Plan.ROOF_WALK.x
	var hy1 := y0 + Plan.LIFT_HEAD_H
	var hw := lw + 3.0
	box(-hc, hx1, y0, hy1 - 4.0, -hw, -lw, _sh("wall_col"))
	box(-hc, hx1, y0, hy1 - 4.0, lw, hw, _sh("wall_col"))
	box(lx - 0.1, hx1, y0, hy1 - 4.0, -lw, lw, _sh("slot_col"))
	box(-hc, hx1, hy1 - 4.0, hy1, -hw, hw, _sh("pier_col"))
	var rw := Plan.ROOF_WALK
	box(hx1, -ax, Plan.roof_walk_y() - 6.0, Plan.roof_walk_y(), -rw.y * 0.5, rw.y * 0.5, _sh("pier_col"))


# ===========================================================================================
# colours (no fog in this scene: these are the colours on screen)

func _sh(f: String) -> Callable:
	return Callable(self, f)


## A shade that paints the faces looking along +-x toward an opening (sign sx) with the recess
## colour when they lie within |x| <= lim (the reveals of a carved opening), else shade f.
func _sh_in(f: String, sx: float, _sd: float, lim: float) -> Callable:
	return Callable(self, "inner_col").bind(f, sx, lim)


func inner_col(p: Vector3, n: Vector3, f: String, sx: float, lim: float) -> Color:
	if n.x * sx > 0.5 and absf(p.x) <= lim + 0.02:
		return Plan.recess_col(p, n)
	return call(f, p, n)


func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return Plan.stone_col(base, p, n)


func recess_col(p: Vector3, n: Vector3) -> Color:
	return Plan.recess_col(p, n)


func slot_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.8)


## The pylons: pier stone; the slot's walls and floor (within the slot's width, not on the
## pylon's front plane) dark.
func pylon_col(p: Vector3, n: Vector3, cx: float) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if absf(p.x - cx) <= Plan.PYLON_SLOT_W * 0.5 + 0.01 and (absf(n.x) > 0.5 or absf(p.z) < Plan.HALF_PYLON - 0.1):
		return slot_col(p, n)
	return pier_col(p, n).lerp(Plan.TEAL, PYLON_LIFT)


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


# ===========================================================================================
# helpers

## A thin lighter strip on a vertical edge at (x, d), the edge's two faces looking along
## sign ox (x) and od (d).
func _edge_post(x: float, d: float, ox: float, od: float, y0: float, y1: float) -> void:
	var xa := x - ox * EDGE_W
	var xb := x + ox * EDGE_O
	var da := d - od * EDGE_W
	var db := d + od * EDGE_O
	box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), _sh("edge_col"))


## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; its sides are cut at the
## y levels in `cuts` so a vertical gradient follows the stops exactly.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.sort()
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A closed frustum on the axis: rectangle +-hx0 / +-hd0 at y0 up to +-hx1 / +-hd1 at y1.
func frustum(y0: float, hx0: float, hd0: float, y1: float, hx1: float, hd1: float, sh) -> void:
	var lo := [Vector3(-hx0, y0, hd0), Vector3(hx0, y0, hd0), Vector3(hx0, y0, -hd0), Vector3(-hx0, y0, -hd0)]
	var hi := [Vector3(-hx1, y1, hd1), Vector3(hx1, y1, hd1), Vector3(hx1, y1, -hd1), Vector3(-hx1, y1, -hd1)]
	var c := Vector3(0.0, 0.5 * (y0 + y1), 0.0)
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = lo[i]
		var bb: Vector3 = lo[j]
		var cc: Vector3 = hi[j]
		var dd: Vector3 = hi[i]
		var n := (bb - a).cross(dd - a).normalized()
		if n.dot((a + cc) * 0.5 - c) < 0.0:
			n = -n
		b.quad(a, bb, cc, dd, sh, n)
	b.quad(hi[0], hi[1], hi[2], hi[3], Plan.DEEP, Vector3.UP)
	b.quad(lo[0], lo[1], lo[2], lo[3], Plan.DEEP, Vector3.DOWN)


## A closed upright prism of `segs` sides round (x, d), radius r (the ducts).
func prism(x: float, d: float, r: float, y0: float, y1: float, sh, segs := 8) -> void:
	var c := Vector3(x, 0.0, -d)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for i in segs:
		var a0 := TAU * (float(i) + 0.5) / float(segs)
		var a1 := TAU * (float(i) + 1.5) / float(segs)
		var p0 := c + Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		var am := 0.5 * (a0 + a1)
		var n := Vector3(cos(am), 0.0, sin(am))
		var ys: Array = [y0]
		for cy in cuts:
			if cy > y0 + 0.05 and cy < y1 - 0.05:
				ys.append(cy)
		ys.sort()
		ys.append(y1)
		for k in ys.size() - 1:
			var ya: float = ys[k]
			var yb: float = ys[k + 1]
			b.quad(Vector3(p0.x, ya, p0.z), Vector3(p1.x, ya, p1.z), Vector3(p1.x, yb, p1.z), Vector3(p0.x, yb, p0.z), sh, n)
		top.append(Vector3(p0.x, y1, p0.z))
		bot.append(Vector3(p0.x, y0, p0.z))
	b.poly(top, Plan.DEEP, Vector3.UP)
	b.poly(bot, Plan.DEEP, Vector3.DOWN)
