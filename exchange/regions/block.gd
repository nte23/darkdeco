extends "res://exchange/solid.gd"
## Part "block" of BOURSE: ground_y() .. block_y1() (412), everything but the front's carved
## pieces (front.gd) and the lid (lid.gd). Plan: exchange/plan.gd (DESIGN, PARTS AND SEAMS).
##
## FORM: the trunk (core +-52, two buttress piers per face, the base course +-59 at L1 - 6 .. L1);
##   above it THE STRONGBOX: a darker box (walls +-54) held by four sheer 12 x 12 m corner PYLONS
##   (+-60, lighter, strongest edge strips) from the ground to L6, each parted from the box by a
##   full-height dark REVEAL 3.5 m wide and 4 m deep (back plane +-50). Main piers 1.5 proud on the
##   side faces (d +-(10 .. 16)) and the north face (x +-(24 .. 30)), a plain head band under L6.
##   Strong verticals only: pylons, reveals, piers. Calm stone between, no repeated small relief.
## ONE COMPOSITION PER SIDE FACE (giant scale, calm stone round it):
##   WEST (toward THE COURIER and the start): THE TRADING-FLOOR WINDOWS, one deep channel d +-9
##     between the two west piers, 4 m deep, from L3 to the head band, holding three tall glass runs
##     (4 m wide) parted by two 3 m stone fins; a spandrel band at L5 splits each run in two tall
##     lengths. Mostly dark glass; ONE lit group high on the upper lengths (the late trading floor).
##   EAST: THE STEPPED NICHE, the panel d +-10 sunk 2 m (L3 - 12 .. the head band), a second step
##     d +-5 sunk 2.5 m more, and in its back ONE tall slit of glass (d +-1.6) with one lit stretch
##     high and one dim stretch lower.
##   NORTH: THE DUCT BUNDLE, three octagonal ducts (r 1.75) from the tube-works hood (L1) to a
##     collector box under the head band, a broad collar every ~40 m; the works bay and hood below.
## LIGHT: painted. Unlit stone: Plan.stone_col (height ramp, sky-side lift), N/S vs E/W tone step,
##   DEEP on faces looking up or down. Lit window stretches paint a warm falloff on the channel
##   floor and the fin / reveal sides round them (solid.gd lit_run).
## KEEP-OUTS: the front (d < -FRONT_BACK between the reveals) belongs to front.gd; nothing above
##   block_y1(); nothing on the side faces outside the one composition of each.

const WIN_DEPTH := 4.0        ## the west channel's depth behind the wall plane
const WIN_RUN_W := 4.0        ## the three runs' width ...
const WIN_FIN_W := 3.0        ## ... and the two fins between them (3 x 4 + 2 x 3 = 18, no margins)
const WIN_SPANDREL := 8.0     ## the stone band at L5 parting each run's two lengths
const NICHE_HD := 5.0         ## the east niche's second step: d +-5 ...
const NICHE_DEPTH := 2.5      ## ... sunk 2.5 m behind the panel's back
const SLIT_HD := 1.6          ## the east slit: d +-1.6
const COLLAR_R := 2.5         ## the ducts' collars
const COLLAR_H := 2.0
const COLLAR_STEP := 40.0
const COLLECTOR_HX := 13.0    ## the box the ducts run into under the head band
const COLLECTOR_H := 16.0


func build(p_b) -> void:
	_setup(p_b)
	_trunk()
	_block()
	_west()
	_east()
	_north()


# ===========================================================================================
# TRUNK: ground_y() .. works_y(): base course, core, buttresses (the pylons run on in _block)

func _trunk() -> void:
	var g := Plan.ground_y()
	var t1 := Plan.trunk_y1()
	var h := Plan.HALF_TRUNK
	box(-h, h, g, t1, -h, h, _sh("wall_col"))
	var bc := Plan.BASE_COURSE_HALF
	box(-bc, bc, t1, Plan.works_y(), -bc, bc, _sh("pier_col"))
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
# BLOCK: works_y() .. block_y1(): the box's walls, the reveals, the pylons, the piers, the head
# band (the side compositions are carved in _west / _east / _north)

func _block() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.block_y1()
	var hc := Plan.HALF_CORE
	var hp := Plan.HALF_PIER
	var hr := Plan.HALF_REVEAL
	var ri := Plan.JAMB_X1
	var wb := Plan.WORKS_BACK
	var whw := Plan.WORKS_HW
	var wy1 := y0 + Plan.WORKS_H
	var hh := Plan.HEAD_H
	var fb := Plan.FRONT_BACK

	# the box's middle, from the front pieces' back (d -40) to the works bay; the west and east
	# walls are carved in _west / _east and stop where this core begins (x +-(hc - 6))
	var ci := hc - 6.0
	box(-ci, ci, y0, y1, -fb, wb, _sh("wall_col"))
	box(-whw, whw, y0, wy1, wb - 0.1, wb + 0.1, _sh("slot_col"))               # bay back wall
	# north wall, carved round the works bay
	box(-ri, -whw, y0, y1, wb, hc, _sh_in("wall_col", 1.0, whw))
	box(whw, ri, y0, y1, wb, hc, _sh_in("wall_col", -1.0, whw))
	box(-whw, whw, wy1, y1, wb, hc, _sh("wall_col"))

	# the reveals' back fills and the corner pylons, ground to block_y1
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			box_c(sx, sd, ri, hr, y0, y1, ri, hr, _sh("reveal_col"))
			_pylon(sx, sd)

	# the main piers: east / west pair, north pair
	var sw := Plan.SIDE_PIER_W
	var s0 := Plan.SIDE_PIER_D0
	var nx0 := Plan.NORTH_PIER_X0
	var nw := Plan.NORTH_PIER_W
	var phd := Plan.PANEL_HD
	for s in [-1.0, 1.0]:
		var da: float = s * s0
		var db: float = s * (s0 + sw)
		box(hc - 0.5, hp, y0, y1, minf(da, db), maxf(da, db), _sh_d("pier_col", -s, phd))
		box(-hp, -hc + 0.5, y0, y1, minf(da, db), maxf(da, db), _sh("pier_col"))
		var xa: float = s * nx0
		var xb: float = s * (nx0 + nw)
		box(minf(xa, xb), maxf(xa, xb), y0, y1, hc - 0.5, hp, _sh("pier_col"))

	# the plain head band under block_y1, at the pier plane, from reveal to reveal (the front's
	# is in front.gd, between the jambs)
	box(-ri, ri, y1 - hh, y1, hc - 0.5, hp, _sh("pier_col"))
	box(-hp, -hc + 0.5, y1 - hh, y1, -ri, ri, _sh("pier_col"))
	box(hc - 0.5, hp, y1 - hh, y1, -ri, ri, _sh("pier_col"))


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
	_edge_post(sx * o, sd * o, sx, sd, y0, y1, PYLON_EDGE_MIX, PYLON_EDGE_W)
	_edge_post(sx * i, sd * o, -sx, sd, y0, y1, PYLON_EDGE_MIX, PYLON_EDGE_W)
	_edge_post(sx * o, sd * i, sx, -sd, y0, y1, PYLON_EDGE_MIX, PYLON_EDGE_W)


# ===========================================================================================
# WEST: the trading-floor windows, one deep channel between the west piers

func _west() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.block_y1()
	var hc := Plan.HALF_CORE
	var ri := Plan.JAMB_X1
	var ci := hc - 6.0
	var wr := Plan.west_windows_rect()
	var c0 := wr.position.x
	var c1 := wr.end.x
	var wy0 := wr.position.y
	var wy1 := wr.end.y
	var back := hc - WIN_DEPTH
	# the wall either side of the channel, and below / above it
	box(-hc, -ci, y0, y1, -ri, c0, _sh_d("wall_col", 1.0, -c0))
	box(-hc, -ci, y0, y1, c1, ri, _sh_d("wall_col", -1.0, c1))
	box(-hc, -ci, y0, wy0, c0, c1, _sh("wall_col"))
	box(-hc, -ci, wy1, y1, c0, c1, _sh("wall_col"))
	# the channel's back wall
	box(-back, -ci, wy0, wy1, c0, c1, _sh("recess_col"))
	# two fins and the L5 spandrel, flush with the wall plane
	var l5 := Plan.layer_y(4)
	var t := c0
	var runs: Array = []
	for k in 3:
		runs.append([t, t + WIN_RUN_W])
		t += WIN_RUN_W
		if k < 2:
			box(-hc, -back, wy0, wy1, t, t + WIN_FIN_W, _sh("fin_col"))
			t += WIN_FIN_W
	box(-hc, -back, l5 - WIN_SPANDREL * 0.5, l5 + WIN_SPANDREL * 0.5, c0, c1, _sh("pier_col"))
	# the runs: dark glass on the channel back; one lit group high on the upper lengths
	var gx := -back - 0.05
	var n := Vector3(-1, 0, 0)
	var tv := Vector3(0, 0, -1)         # along -z = d increasing
	var lengths := [[wy0 + 4.0, l5 - WIN_SPANDREL * 0.5 - 3.0], [l5 + WIN_SPANDREL * 0.5 + 3.0, wy1 - 4.0]]
	# lit stretches [run index, length index, y0, y1, colour, intensity]
	var lit := [
		[0, 1, 338.0, 372.0, Plan.LIT, 0.95],
		[1, 1, 330.0, 384.0, Plan.LIT_HOT, 0.9],
		[2, 1, 348.0, 368.0, Plan.LIT, 0.85],
		[1, 0, 252.0, 266.0, Plan.LIT.lerp(Color("#b9a58a"), 0.4), 0.7],
	]
	for k in 3:
		var r: Array = runs[k]
		for li in 2:
			var ly: Array = lengths[li]
			_glass_x(gx, float(r[0]), float(r[1]), float(ly[0]), float(ly[1]), -1.0)
	for s in lit:
		var r: Array = runs[int(s[0])]
		var p0 := Vector3(gx - 0.02, float(s[2]), -float(r[0]))
		lit_run(p0, tv, n, WIN_RUN_W, float(s[3]) - float(s[2]), s[4], float(s[5]), WIN_DEPTH, 0.0)


## A dark glass pane on a plane x (facing sx), d0..d1, y0..y1.
func _glass_x(x: float, d0: float, d1: float, y0: float, y1: float, sx: float) -> void:
	var n := Vector3(sx, 0, 0)
	b.quad(Vector3(x, y0, -d0), Vector3(x, y0, -d1), Vector3(x, y1, -d1), Vector3(x, y1, -d0), _sh("glass_col"), n)


## The east niche's back: near DEEP, so the stepped niche reads as a deep cut round the lit slit.
func niche_back_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return slot_col(p, n).lerp(Plan.DEEP, 0.6)


func fin_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if absf(n.z) > 0.5:
		return Plan.recess_col(p, n)        # the fins' sides, inside the channel
	return pier_col(p, n)


# ===========================================================================================
# EAST: the stepped niche with one tall slit

func _east() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.block_y1()
	var hc := Plan.HALF_CORE
	var hp := Plan.HALF_PIER
	var ri := Plan.JAMB_X1
	var ci := hc - 6.0
	var pr := Plan.east_panel_rect()
	var phd := Plan.PANEL_HD
	var p0 := pr.position.y
	var p1 := pr.end.y
	var pb := hc - 2.0                          # the panel's back plane
	var nb := pb - NICHE_DEPTH                  # the niche's back plane
	box(ci, hc, y0, y1, -ri, -phd, _sh_d("wall_col", 1.0, phd))
	box(ci, hc, y0, y1, phd, ri, _sh_d("wall_col", -1.0, phd))
	box(ci, hp, y0, p0, -phd, phd, _sh("pier_col"))                             # sill (pier plane)
	box(ci, hc, p1, y1, -phd, phd, _sh("wall_col"))
	# the panel's back, carved round the niche
	box(ci, pb, p0, p1, -phd, -NICHE_HD, _sh_d("recess_col", 1.0, NICHE_HD))
	box(ci, pb, p0, p1, NICHE_HD, phd, _sh_d("recess_col", -1.0, NICHE_HD))
	var ny0 := p0 + 10.0
	var ny1 := p1 - 6.0
	box(ci, pb, p0, ny0, -NICHE_HD, NICHE_HD, _sh("recess_col"))
	box(ci, pb, ny1, p1, -NICHE_HD, NICHE_HD, _sh("recess_col"))
	box(ci, nb, ny0, ny1, -NICHE_HD, NICHE_HD, _sh("niche_back_col"))
	# gate fix: the composition's two steps read from 220 m: lighter edge strips on the panel's
	# mouth (at the pier plane, d +-10) and on the niche's mouth (at the panel's back, d +-5)
	for s in [-1.0, 1.0]:
		_edge_post(hp, s * phd, 1.0, -s, p0, p1, EDGE_MIX * 1.25)
		_edge_post(pb, s * NICHE_HD, 1.0, -s, ny0, ny1, EDGE_MIX * 1.1)
	# the slit, dark glass, one lit stretch high (up to the slit's head under the head band, so it
	# reads as one vertical with the lid from afar) and one dim lower
	var gx := nb + 0.05
	_glass_x(gx, -SLIT_HD, SLIT_HD, ny0 + 4.0, ny1 - 4.0, 1.0)
	var n := Vector3(1, 0, 0)
	var tv := Vector3(0, 0, -1)          # along -z = north (d increasing)
	lit_run(Vector3(gx + 0.02, 326.0, SLIT_HD), tv, n, 2.0 * SLIT_HD, ny1 - 4.0 - 326.0, Plan.LIT, 0.95, 0.0, NICHE_HD - SLIT_HD)
	lit_run(Vector3(gx + 0.02, 262.0, SLIT_HD), tv, n, 2.0 * SLIT_HD, 14.0, Plan.LIT.lerp(Color("#b9a58a"), 0.4), 0.65, 0.0, NICHE_HD - SLIT_HD)
	# pass 5 (side faces at the casino's level: a loose lit GROUP, not one lone slit): two narrower
	# dark glass strips in the panel's back either side of the niche (d +-7.5, 1.8 m wide), each with
	# one lit stretch at its own height, so the face reads as three tall strips, one warm group
	var sg := [[-7.5, 334.0, 26.0], [7.5, 354.0, 26.0]]
	for e in sg:
		var dc: float = e[0]
		_glass_x(pb + 0.05, dc - 0.9, dc + 0.9, ny0 + 16.0, ny1 - 2.0, 1.0)
		lit_run(Vector3(pb + 0.07, float(e[1]), -(dc - 0.9)), tv, n, 1.8, float(e[2]), Plan.LIT, 0.85, 0.0, 1.2)


# ===========================================================================================
# NORTH: the tube works bay's hood, the bond-van deck on one stepped keel, the duct bundle

func _north() -> void:
	var y0 := Plan.works_y()
	var y1 := Plan.block_y1()
	var hc := Plan.HALF_CORE
	var wb := Plan.WORKS_BACK
	var whw := Plan.WORKS_HW
	var wy1 := y0 + Plan.WORKS_H
	var hh := Plan.HEAD_H
	box(-whw - 2.0, whw + 2.0, wy1, wy1 + Plan.HOOD_H, hc - 0.5, Plan.HOOD_D, _sh("pier_col"))
	var dhw := Plan.WORKS_DECK_HW
	var dd := Plan.WORKS_DECK_D
	box(-dhw, dhw, y0 - Plan.WORKS_DECK_THICK, y0, wb, dd, _sh("pier_col"))
	var k := Plan.KEEL_HW
	box(-k, k, y0 - 11.0, y0 - Plan.WORKS_DECK_THICK, wb, dd - 2.0, _sh("pier_col"))
	box(-k, k, y0 - 21.0, y0 - 11.0, wb, dd - 6.0, _sh("pier_col"))
	_kerbs(-dhw, dhw, y0, dd, Plan.BASE_COURSE_HALF)
	# the ducts run from the hood into the collector box under the head band
	var top := y1 - hh
	var cy0 := top - COLLECTOR_H
	var dout := Plan.DUCT_D + Plan.DUCT_R + 0.8
	box(-COLLECTOR_HX, COLLECTOR_HX, cy0, top, hc - 0.5, dout, _sh("pier_col"))
	box(-COLLECTOR_HX - 1.0, COLLECTOR_HX + 1.0, cy0 - 2.0, cy0, hc - 0.5, dout + 0.6, _sh("rim_col"))
	var ya := wy1 + Plan.HOOD_H
	for x in Plan.DUCT_X:
		prism(float(x), Plan.DUCT_D, Plan.DUCT_R, ya, cy0 - 2.0, _sh("pier_col"))
		var cy := ya + COLLAR_STEP
		while cy < cy0 - 12.0:
			prism(float(x), Plan.DUCT_D, COLLAR_R, cy, cy + COLLAR_H, _sh("rim_col"))
			cy += COLLAR_STEP


## Kerbs on the three open edges of a floor x0..x1 at y, from its outer edge d_out (north) back
## to the wall d_wall (stand-ins for the nav pass's rails).
func _kerbs(x0: float, x1: float, y: float, d_out: float, d_wall: float) -> void:
	var kh := Plan.KERB_H
	var t := 0.4
	box(x0, x0 + t, y, y + kh, d_wall, d_out, _sh("pier_col"))
	box(x1 - t, x1, y, y + kh, d_wall, d_out, _sh("pier_col"))
	box(x0 + t, x1 - t, y, y + kh, d_out - t, d_out, _sh("pier_col"))
