extends RefCounted
## PASS 1 MASSING of BOURSE (scene "exchange"): the real silhouette, from the ground to the lid,
## built from exchange/plan.gd. Closed solids only, explicit outward normals, painted stone (the
## plan's gradient, thin lighter edges, DEEP on faces looking up or down). The only lit things yet:
## BOURSE on the four attic faces, BOURSE on the portal's lintel, the vertical BOURSE on the east
## panel and THE BOARD's three (static) dot lines. No windows, no ornament, no figures, no rails
## (the kerbs on the apron, dock, ledge and works deck are stand-ins for the nav pass).
##
## THE READ (fix round of pass 1): four light corner pylons, each parted from the darker box by a
## full-height dark reveal; the box and pylons end flush at L6; over them the stepped lid: a dark
## shadow joint (a notch in the outline at every corner), a heavy dark rim, a steep DEEP skirt and
## the lettered attic.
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
const PYLON_EDGE_MIX := 0.6  ## the pylons carry the strongest edges
const PYLON_LIFT := 0.32     ## the corner pylons lean toward the haze teal: four light shafts
                             ## framing the darker box (the strongbox's posts)
const BODY_DARK := 0.12      ## the box's walls lean this far toward DEEP (darker than the pylons)
const RIM_DARK := 0.4        ## the lid's rim band: pier stone this far toward DEEP
const FRAME_LIFT := 0.3      ## THE BOARD's frame leans toward EDGE (the framed field reads)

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
	# buttress piers under the main piers: front (under the jambs), back, east / west
	var bw := Plan.BUTTRESS_W
	var bo := Plan.BUTTRESS_OUT
	var front_x := 0.5 * (Plan.JAMB_X0 + Plan.JAMB_X1)
	var back_x := Plan.NORTH_PIER_X0 + Plan.NORTH_PIER_W * 0.5
	var side_d := Plan.SIDE_PIER_D0 + Plan.SIDE_PIER_W * 0.5
	for s in [-1.0, 1.0]:
		box(s * front_x - bw * 0.5, s * front_x + bw * 0.5, g, t1, -bo, -h + 0.5, _sh("pier_col"))
		box(s * back_x - bw * 0.5, s * back_x + bw * 0.5, g, t1, h - 0.5, bo, _sh("pier_col"))
		box(h - 0.5, bo, g, t1, s * side_d - bw * 0.5, s * side_d + bw * 0.5, _sh("pier_col"))
		box(-bo, -h + 0.5, g, t1, s * side_d - bw * 0.5, s * side_d + bw * 0.5, _sh("pier_col"))


# ===========================================================================================
# BLOCK: works_y() .. block_y1(): the box's walls, the reveals, the pylons, the piers, the side
# compositions, the tube works and the duct bundle (the front's carved pieces are in _front)

func _block() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.block_y1()
	var hc := Plan.HALF_CORE
	var hp := Plan.HALF_PIER
	var hr := Plan.HALF_REVEAL
	var ri := Plan.JAMB_X1                       # 44.5: where the walls meet the reveals
	var wb := Plan.WORKS_BACK
	var whw := Plan.WORKS_HW
	var wy1 := y0 + Plan.WORKS_H
	var hh := Plan.HEAD_H
	var fb := Plan.FRONT_BACK

	# the box's middle (front / back walls), from the front pieces' back (d -40) to the works bay
	box(-ri, ri, y0, y1, -fb, wb, _sh("wall_col"))
	box(-whw, whw, y0, wy1, wb - 0.1, wb + 0.1, _sh("slot_col"))               # bay back wall
	# north wall, carved round the works bay
	box(-ri, -whw, y0, y1, wb, hc, _sh_in("wall_col", 1.0, whw))
	box(whw, ri, y0, y1, wb, hc, _sh_in("wall_col", -1.0, whw))
	box(-whw, whw, wy1, y1, wb, hc, _sh("wall_col"))
	# west wall (plain: its one composition, three window runs, is pass 2's)
	box(-hc, -ri, y0, y1, -ri, ri, _sh("wall_col"))
	# east wall, carved round the tall panel (d +-PANEL_HD, 2 m deep) with its sill and head
	var phd := Plan.PANEL_HD
	var p0 := Plan.layer_y(2)
	var p1 := y1 - hh
	box(ri, hc, y0, y1, -ri, -phd, _sh_d("wall_col", 1.0, phd))
	box(ri, hc, y0, y1, phd, ri, _sh_d("wall_col", -1.0, phd))
	box(ri, hc - 2.0, p0, p1, -phd, phd, _sh("recess_col"))
	box(ri, hp, y0, p0, -phd, phd, _sh("pier_col"))                             # sill (pier plane)
	var ph := float(Plan.NAME.length()) * Plan.PANEL_LETTER + float(Plan.NAME.length() - 1) * Plan.PANEL_GAP
	var ptop := 0.5 * (p0 + p1) + 0.5 * ph + Plan.PANEL_LETTER_RAISE
	Letters.emit_column(b, Plan.NAME, Vector3(hc - 2.0 + 0.25, ptop, 0.0), Vector3(1, 0, 0), Plan.PANEL_LETTER, Plan.LIT_HOT,
		{"gap": Plan.PANEL_GAP})

	# the reveals' back fills and the corner pylons, ground to block_y1
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			box_c(sx, sd, ri, hr, y0, y1, ri, hr, _sh("reveal_col"))
			_pylon(sx, sd)

	# the main piers: east / west pair, north pair (no edge strips: only the pylons and the
	# front jambs carry light edges)
	var sw := Plan.SIDE_PIER_W
	var s0 := Plan.SIDE_PIER_D0
	var nx0 := Plan.NORTH_PIER_X0
	var nw := Plan.NORTH_PIER_W
	for s in [-1.0, 1.0]:
		var da: float = s * s0
		var db: float = s * (s0 + sw)
		box(hc - 0.5, hp, y0, y1, minf(da, db), maxf(da, db), _sh_d("pier_col", -s, phd))
		box(-hp, -hc + 0.5, y0, y1, minf(da, db), maxf(da, db), _sh("pier_col"))
		var xa: float = s * nx0
		var xb: float = s * (nx0 + nw)
		box(minf(xa, xb), maxf(xa, xb), y0, y1, hc - 0.5, hp, _sh("pier_col"))

	# the plain head band under block_y1, at the pier plane, from reveal to reveal (the front's
	# is in _front, between the jambs)
	box(-ri, ri, y1 - hh, y1, hc - 0.5, hp, _sh("pier_col"))
	box(-hp, -hc + 0.5, y1 - hh, y1, -ri, ri, _sh("pier_col"))
	box(hc - 0.5, hp, y1 - hh, y1, -ri, ri, _sh("pier_col"))

	# NORTH: the tube works bay's hood, the bond-van deck on one stepped keel, the three ducts
	box(-whw - 2.0, whw + 2.0, wy1, wy1 + Plan.HOOD_H, hc - 0.5, Plan.HOOD_D, _sh("pier_col"))
	var dhw := Plan.WORKS_DECK_HW
	var dd := Plan.WORKS_DECK_D
	box(-dhw, dhw, y0 - Plan.WORKS_DECK_THICK, y0, wb, dd, _sh("pier_col"))
	var k := Plan.KEEL_HW
	box(-k, k, y0 - 11.0, y0 - Plan.WORKS_DECK_THICK, wb, dd - 2.0, _sh("pier_col"))
	box(-k, k, y0 - 21.0, y0 - 11.0, wb, dd - 6.0, _sh("pier_col"))
	_kerbs(-dhw, dhw, y0, dd, Plan.BASE_COURSE_HALF, 1.0)
	for x in Plan.DUCT_X:
		prism(float(x), Plan.DUCT_D, Plan.DUCT_R, wy1 + Plan.HOOD_H, y1 - hh, _sh("pier_col"))


## A corner pylon at (sx, sd): 12 x 12 from the ground to block_y1, built of three boxes so that
## the faces inside the reveals (the inner square) are dark and the faces in the open are light;
## the strongest edge strips on its four open vertical edges.
func _pylon(sx: float, sd: float) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.block_y1()
	var o := Plan.HALF_PYLON
	var i := o - Plan.PYLON_W                    # 48
	var hc := Plan.HALF_CORE
	var sh := _sh("pylon_col")
	box_c(sx, sd, i, o, y0, y1, hc, o, sh)        # the slab facing north / south
	box_c(sx, sd, hc, o, y0, y1, i, hc, sh)       # the slab facing east / west
	box_c(sx, sd, i, hc, y0, y1, i, hc, _sh("reveal_col"))   # the inner square (reveal sides)
	_edge_post(sx * o, sd * o, sx, sd, y0, y1, PYLON_EDGE_MIX)
	_edge_post(sx * i, sd * o, -sx, sd, y0, y1, PYLON_EDGE_MIX)
	_edge_post(sx * o, sd * i, sx, -sd, y0, y1, PYLON_EDGE_MIX)


# ===========================================================================================
# FRONT: the south face, carved: the L2 office and its ledge, the L4 recess with the portal, the
# board, the jamb piers (the east one holding the lift slot), the apron and the brokers' dock

func _front() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.block_y1()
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
	var back := Plan.FRONT_BACK

	# below the recess, carved round the office (L2)
	box(-rhw, -ohw, y0, ey, -hc, -back, _sh_in("wall_col", 1.0, ohw))
	box(ohw, rhw, y0, ey, -hc, -back, _sh_in("wall_col", -1.0, ohw))
	box(-ohw, ohw, y0, oy, -hc, -back, _sh("wall_col"))
	box(-ohw, ohw, oy1, ey, -hc, -back, _sh("wall_col"))
	box(-ohw, ohw, oy, oy1, -hc + Plan.OFFICE_DEPTH, -back, _sh("recess_col"))
	# the office ledge (office + the lift's L2 stop) on two broad stepped corbels
	var lx0 := Plan.LEDGE_X0
	var lx1 := Plan.LEDGE_X1
	var lo := hc + Plan.LEDGE_OUT
	box(lx0, lx1, oy - Plan.LEDGE_THICK, oy, -lo, -hc, _sh("pier_col"))
	for cx in [0.0, Plan.LIFT_X]:
		var c: float = cx
		box(c - 4.0, c + 4.0, oy - 8.0, oy - Plan.LEDGE_THICK, -lo + 1.0, -hc + 1.0, _sh("pier_col"))
		box(c - 4.0, c + 4.0, oy - 15.0, oy - 8.0, -hc - 4.5, -hc + 1.0, _sh("pier_col"))
		box(c - 4.0, c + 4.0, oy - 22.0, oy - 15.0, -hc - 2.0, -hc + 1.0, _sh("pier_col"))
	_kerbs(lx0, lx1, oy, -lo, -hp, -1.0)

	# the recess: head (at the pier plane between the jambs), back wall round the portal, doors
	box(-rhw, rhw, ry1, y1, -hp, -back, _sh("pier_col"))
	box(-rhw, -phw, ey, ry1, -rb, -back, _sh("recess_col"))
	box(phw, rhw, ey, ry1, -rb, -back, _sh("recess_col"))
	box(-phw, phw, py1, ry1, -rb, -back, _sh("recess_col"))
	box(-phw, phw, ey, py1, -(rb - Plan.PORTAL_DEPTH), -back, Plan.DEEP)

	# the jamb piers, full height, their inner faces the recess's outer reveal; the east one
	# holds the lift slot (8 x 4, lift_y0 .. lift_y1)
	var jx0 := Plan.JAMB_X0
	var jx1 := Plan.JAMB_X1
	box(-jx1, -jx0, y0, y1, -hp, -back, _sh_in("pier_col", 1.0, jx0 + 0.01))
	var lx := Plan.LIFT_X
	var lhw := Plan.LIFT_HW
	var ld := hp - Plan.LIFT_DEPTH
	var ly0 := Plan.lift_y0()
	var ly1 := Plan.lift_y1()
	box(jx0, lx - lhw, y0, y1, -hp, -back, Callable(self, "jamb_east_col").bind(true))
	box(lx + lhw, jx1, y0, y1, -hp, -back, Callable(self, "jamb_east_col").bind(false))
	box(lx - lhw, lx + lhw, y0, y1, -ld, -back, _sh("slot_col"))
	box(lx - lhw, lx + lhw, y0, ly0, -hp, -ld, _sh("pier_col"))
	box(lx - lhw, lx + lhw, ly1, y1, -hp, -ld, _sh("pier_col"))
	for s in [-1.0, 1.0]:
		_edge_post(s * jx1, -hp, s, -1.0, y0, y1, EDGE_MIX)
		_edge_post(s * jx0, -hp, -s, -1.0, y0, y1, EDGE_MIX)

	# THE BOARD: a lighter frame 2 proud round a dark field, three dot lines (static here)
	var by0 := Plan.board_y0()
	var by1 := by0 + Plan.BOARD_H
	var bhw := Plan.BOARD_HW
	var fr := Plan.BOARD_FRAME
	box(-bhw + fr, bhw - fr, by0 + fr, by1 - fr, -rb - 0.5, -rb + 0.2, Plan.BOARD_FIELD)
	var fsh := _sh("frame_col")
	box(-bhw, -bhw + fr, by0, by1, -rb - 2.0, -rb + 0.2, fsh)
	box(bhw - fr, bhw, by0, by1, -rb - 2.0, -rb + 0.2, fsh)
	box(-bhw + fr, bhw - fr, by0, by0 + fr, -rb - 2.0, -rb + 0.2, fsh)
	box(-bhw + fr, bhw - fr, by1 - fr, by1, -rb - 2.0, -rb + 0.2, fsh)
	var pitch := Plan.BOARD_LINE_H / 7.0
	for i in 3:
		Letters.dots(b, BOARD_TEXT[i], Vector3(0.0, Plan.board_line_y(i) + pitch * 0.5, rb + 0.55), Vector3(0, 0, 1),
			pitch, Plan.LIT if i != 1 else Plan.LIT_HOT, {"align": "center", "off": Plan.DOT_OFF})

	# BOURSE on the lintel band over the portal
	Letters.emit(b, Plan.NAME, Vector3(0.0, ey + Plan.LINTEL_Y, rb + 0.15), Vector3(0, 0, 1), Plan.LINTEL_LETTER, Plan.LIT_HOT)

	# THE APRON along the front at L4 (recess floor, lift stop, dock), and THE LANDING: the
	# brokers' dock off its middle with a 5 m deck edge on two broad stepped corbels
	var ahw := Plan.APRON_HW
	var ad := Plan.APRON_D
	box(-ahw, ahw, ey - Plan.APRON_THICK, ey, -ad, -hc, _sh("pier_col"))
	var dhw := Plan.DOCK_HW
	var dd := Plan.DOCK_D
	box(-dhw, dhw, ey - Plan.DOCK_THICK, ey, -dd, -ad, _sh("pier_col"))
	box(-dhw, dhw, ey - Plan.DOCK_THICK, ey - Plan.APRON_THICK, -ad, -hc, _sh("pier_col"))
	var top := ey - Plan.DOCK_THICK
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.CORBEL_X0
		var xb: float = s * (Plan.CORBEL_X0 + Plan.CORBEL_W)
		var yy := top
		for st in Plan.CORBEL_STEPS:
			var h: float = st[0]
			var reach: float = st[1]
			box(minf(xa, xb), maxf(xa, xb), yy - h, yy, -hc - reach, -hc + 2.0, _sh("pier_col"))
			yy -= h
	# kerbs: the dock's three open edges, the apron's open edge either side of the dock, its ends
	var kh := Plan.KERB_H
	var t := 0.4
	box(-dhw, -dhw + t, ey, ey + kh, -dd, -ad, _sh("pier_col"))
	box(dhw - t, dhw, ey, ey + kh, -dd, -ad, _sh("pier_col"))
	box(-dhw, dhw, ey, ey + kh, -dd, -dd + t, _sh("pier_col"))
	for s in [-1.0, 1.0]:
		box(minf(s * dhw, s * ahw), maxf(s * dhw, s * ahw), ey, ey + kh, -ad, -ad + t, _sh("pier_col"))
		box(minf(s * ahw, s * (ahw - t)), maxf(s * ahw, s * (ahw - t)), ey, ey + kh, -ad + t, -hp, _sh("pier_col"))


## Kerbs on the three open edges of a floor x0..x1 at y, from its outer edge d_out to the wall
## d_wall (sd = -1 on the front, +1 on the back).
func _kerbs(x0: float, x1: float, y: float, d_out: float, d_wall: float, _sd: float) -> void:
	var kh := Plan.KERB_H
	var t := 0.4
	var da := minf(d_out, d_wall)
	var db := maxf(d_out, d_wall)
	box(x0, x0 + t, y, y + kh, da, db, _sh("pier_col"))
	box(x1 - t, x1, y, y + kh, da, db, _sh("pier_col"))
	var e0 := d_out if d_out < d_wall else d_out - t
	box(x0 + t, x1 - t, y, y + kh, e0, e0 + t, _sh("pier_col"))


# ===========================================================================================
# LID: block_y1() .. attic_y1(): the shadow joint, the heavy rim, the steep skirt, the
# lettered attic. Nothing stands on the skirt.

func _lid() -> void:
	var y0 := Plan.block_y1()
	var hr := Plan.HALF_REVEAL
	var hm := Plan.HALF_RIM
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	box(-hr, hr, y0, Plan.rim_y0(), -hr, hr, _sh("slot_col"))
	box(-hm, hm, Plan.rim_y0(), Plan.rim_y1(), -hm, hm, _sh("rim_col"))
	frustum(Plan.rim_y1(), hm, hm, Plan.skirt_y1(), ax, ad, Plan.DEEP)
	box(-ax, ax, Plan.rim_y1(), Plan.attic_y1(), -ad, ad, _sh("pier_col"))
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_edge_post(sx * ax, sd * ad, sx, sd, Plan.skirt_y1(), Plan.attic_y1(), EDGE_MIX)
	var ly := Plan.skirt_y1() + 0.5 * (Plan.attic_y1() - Plan.skirt_y1()) - Plan.LID_LETTER * 0.5
	var o := 0.15
	Letters.emit(b, Plan.NAME, Vector3(0.0, ly, ad + o), Vector3(0, 0, 1), Plan.LID_LETTER, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(0.0, ly, -ad - o), Vector3(0, 0, -1), Plan.LID_LETTER, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(ax + o, ly, 0.0), Vector3(1, 0, 0), Plan.LID_LETTER, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(-ax - o, ly, 0.0), Vector3(-1, 0, 0), Plan.LID_LETTER, Plan.LIT_HOT)


# ===========================================================================================
# colours (no fog in this scene: these are the colours on screen)

func _sh(f: String) -> Callable:
	return Callable(self, f)


## A shade that paints the faces looking along +-x toward an opening (sign sx) with the recess
## colour when they lie within |x| <= lim (the reveals of a carved opening), else shade f.
func _sh_in(f: String, sx: float, lim: float) -> Callable:
	return Callable(self, "inner_col").bind(f, sx, lim)


## The same along d (world z = -d): faces looking along d sign sd within |d| <= lim.
func _sh_d(f: String, sd: float, lim: float) -> Callable:
	return Callable(self, "inner_d_col").bind(f, sd, lim)


func inner_col(p: Vector3, n: Vector3, f: String, sx: float, lim: float) -> Color:
	if n.x * sx > 0.5 and absf(p.x) <= lim + 0.02:
		return Plan.recess_col(p, n)
	return call(f, p, n)


func inner_d_col(p: Vector3, n: Vector3, f: String, sd: float, lim: float) -> Color:
	if -n.z * sd > 0.5 and absf(p.z) <= lim + 0.02:
		return Plan.recess_col(p, n)
	return call(f, p, n)


## True for a vertical face that is a side of a pylon reveal: it stands on the line |x| = 44.5
## looking outward along x, or on |d| = 44.5 looking outward along d.
func _in_reveal(p: Vector3, n: Vector3) -> bool:
	var ri := Plan.JAMB_X1
	if absf(absf(p.x) - ri) < 0.03 and n.x * signf(p.x) > 0.5:
		return true
	if absf(absf(p.z) - ri) < 0.03 and n.z * signf(p.z) > 0.5:
		return true
	return false


func reveal_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.78)


func wall_col(p: Vector3, n: Vector3) -> Color:
	if _in_reveal(p, n):
		return reveal_col(p, n)
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, BODY_DARK)


func pier_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if _in_reveal(p, n):
		return reveal_col(p, n)
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return Plan.stone_col(base, p, n)


func recess_col(p: Vector3, n: Vector3) -> Color:
	return Plan.recess_col(p, n)


func slot_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.8)


## The east jamb's two halves: the faces looking into the lift slot are slot-dark; the west
## half's face looking into the recess (x = 32) is recess stone.
func jamb_east_col(p: Vector3, n: Vector3, west_half: bool) -> Color:
	if absf(n.y) < 0.5:
		if west_half and n.x > 0.5 and absf(p.x - (Plan.LIFT_X - Plan.LIFT_HW)) < 0.03:
			return slot_col(p, n)
		if not west_half and n.x < -0.5 and absf(p.x - (Plan.LIFT_X + Plan.LIFT_HW)) < 0.03:
			return slot_col(p, n)
		if west_half and n.x < -0.5 and absf(p.x - Plan.JAMB_X0) < 0.03:
			return Plan.recess_col(p, n)
	return pier_col(p, n)


func pylon_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.TEAL, PYLON_LIFT)


func rim_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.DEEP, RIM_DARK)


func frame_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.EDGE, FRAME_LIFT)


func edge_col(p: Vector3, n: Vector3, mix: float) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, mix)


# ===========================================================================================
# helpers

## A thin lighter strip on a vertical edge at (x, d), the edge's two faces looking along
## sign ox (x) and od (d).
func _edge_post(x: float, d: float, ox: float, od: float, y0: float, y1: float, mix: float) -> void:
	var xa := x - ox * EDGE_W
	var xb := x + ox * EDGE_O
	var da := d - od * EDGE_W
	var db := d + od * EDGE_O
	box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), Callable(self, "edge_col").bind(mix))


## box() in one corner's mirror: x and d ranges given for the (+, +) corner, mirrored by sx, sd.
func box_c(sx: float, sd: float, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh) -> void:
	box(minf(sx * x0, sx * x1), maxf(sx * x0, sx * x1), y0, y1, minf(sd * d0, sd * d1), maxf(sd * d0, sd * d1), sh)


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
