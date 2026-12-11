extends "res://exchange/solid.gd"
## Part "front" of BOURSE: the SOUTH face's carved pieces between the jambs' outer edges
## (x +-44.5) from works_y() (L1) to block_y1() (L6), in front of d = -FRONT_BACK, plus the
## add-ons on the front: the L2 office ledge, the L4 apron and THE LANDING (the brokers' dock).
## Plan: exchange/plan.gd.
##
## FORM: two broad full-height JAMB PIERS (x +-(32 .. 44.5), the east one holding the lift slot)
##   frame a 64 m RECESS from L4 to L6 - 12 (back wall 10 m behind the walls) under a plain head
##   band; in it the square PORTAL (26 x 40, 5 deep) and above it THE BOARD: a dark field in a
##   lighter 3 m frame, 2 m proud, three dot lines of quotes (pass 5: the lit dots move,
##   actors/board.gd; this part draws the unlit dot windows). Below L4: the calm wall with the L2 office opening and its ledge (pass 4 dresses it).
##   THE BROKERS' DOCK rests on ONE heavy corbel on the axis (a sloped wedge running back into the
##   wall), not on stepped legs; the apron joins the recess floor, the dock and the lift stop.
## LETTERS: none large here. The second BOURSE (the 9 m lintel letters of pass 1) went at the
##   owner's word; pass 3 may put a small BOURSE (letters <= 1.6 m) at the door.
## KEEP-OUTS: Plan.entry_clear() (the recess, the portal, the board: pass 3 builds the door in
##   it), Plan.lift_clear(), Plan.office_clear(), the car bay on the dock's axis.

const Board = preload("res://exchange/actors/board.gd")
const CORBEL_HW := 10.0       ## the dock's one corbel: x +-10 ...
const CORBEL_DROP := 20.0     ## ... its sloped underside meets the wall 20 m below the deck (pass 5: 34 read as a dagger) ...
const CORBEL_BACK := 4.0      ## ... and it runs 4 m into the wall
const CORBEL_NOSE := 9.0      ## its vertical nose under the deck (pass 3)


func build(p_b) -> void:
	_setup(p_b)
	_front()
	_dock()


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
	var back := Plan.FRONT_BACK

	# below the recess, carved round the office (L2)
	box(-rhw, -ohw, y0, ey, -hc, -back, _sh_in("wall_col", 1.0, ohw))
	box(ohw, rhw, y0, ey, -hc, -back, _sh_in("wall_col", -1.0, ohw))
	box(-ohw, ohw, y0, oy, -hc, -back, _sh("wall_col"))
	box(-ohw, ohw, oy1, ey, -hc, -back, _sh("wall_col"))
	box(-ohw, ohw, oy, oy1, -hc + Plan.OFFICE_DEPTH, -back, _sh("recess_col"))
	# the office ledge (office + the lift's L2 stop) on two broad stepped corbels (pass 4 turns
	# them into coved corbels)
	var lx0 := Plan.LEDGE_X0
	var lx1 := Plan.LEDGE_X1
	var lo := hc + Plan.LEDGE_OUT
	box(lx0, lx1, oy - Plan.LEDGE_THICK, oy, -lo, -hc, _sh("pier_col"))
	for cx in [0.0, Plan.LIFT_X]:
		var c: float = cx
		wedge_south(c - 4.0, c + 4.0, oy - Plan.LEDGE_THICK - 16.0, oy - Plan.LEDGE_THICK, -lo + 1.0, -hc, 2.0, _sh("pier_col"))
	_kerbs(lx0, lx1, oy, -lo, -hp)

	# the recess: head (at the pier plane between the jambs) and the back wall behind THE BOARD;
	# below the board's foot the back wall, the portal and the glass column are regions/door.gd's
	box(-rhw, rhw, ry1, y1, -hp, -back, _sh("pier_col"))
	box(-rhw, rhw, Plan.board_y0(), ry1, -rb, -back, _sh("recess_col"))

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
	# pass 5: only the UNLIT dots of the three lines' windows (Board.WINDOW_CHARS cells, 3 m inside the
	# frame each side); actors/board.gd scrolls the lit quotes in them (the field stays dark)
	var pitch := Plan.BOARD_LINE_H / 7.0
	var blank := " ".repeat(Board.WINDOW_CHARS)
	for i in 3:
		Letters.dots(b, blank, Vector3(Board.WINDOW_X, Plan.board_line_y(i) + pitch * 0.5, rb + 0.55), Vector3(0, 0, 1),
			pitch, Plan.DOT_OFF, {"align": "center", "off": Plan.DOT_OFF})
	# pass 5 fix round: a bronze-dark DIVIDER in the frame's stone closes the dark index panel west of the
	# quote window (the west jamb hides that part of the field from the south-west views)
	var wx0 := Board.WINDOW_X - float(Board.window_cols()) * pitch * 0.5
	box(wx0 - 3.6, wx0 - 2.2, by0 + fr, by1 - fr, -rb - 1.2, -rb + 0.2, fsh)


## THE APRON along the front at L4 (recess floor, lift stop, dock), and THE LANDING: the brokers'
## dock off its middle with a 5 m deck edge, carried by ONE heavy corbel on the axis.
func _dock() -> void:
	var hc := Plan.HALF_CORE
	var ey := Plan.entry_y()
	var ahw := Plan.APRON_HW
	var ad := Plan.APRON_D
	box(-ahw, ahw, ey - Plan.APRON_THICK, ey, -ad, -hc, _sh("pier_col"))
	var dhw := Plan.DOCK_HW
	var dd := Plan.DOCK_D
	box(-dhw, dhw, ey - Plan.DOCK_THICK, ey, -dd, -ad, _sh("pier_col"))
	box(-dhw, dhw, ey - Plan.DOCK_THICK, ey - Plan.APRON_THICK, -ad, -hc, _sh("pier_col"))
	# the one heavy corbel: a vertical NOSE (CORBEL_NOSE tall, 3 m in from the deck edge) under the
	# deck, then the sloped underside back to the wall (pass 3: it read as a thin blade from the side)
	var top := ey - Plan.DOCK_THICK
	box(-CORBEL_HW, CORBEL_HW, top - CORBEL_NOSE, top, -dd + 3.0, -hc + CORBEL_BACK, _sh("corbel_col"))
	wedge_south(-CORBEL_HW, CORBEL_HW, top - CORBEL_DROP, top - CORBEL_NOSE, -dd + 3.0, -hc, CORBEL_BACK, _sh("corbel_col"))
	# pass 5: the slope ends on a short broad COURSE against the wall (a bracket's foot, not a point)
	box(-CORBEL_HW - 1.5, CORBEL_HW + 1.5, top - CORBEL_DROP - 3.0, top - CORBEL_DROP + 0.5, -hc - 2.5, -hc + CORBEL_BACK, _sh("corbel_col"))
	# the rails on the open edges are regions/landing.gd's (pass 3 replaced the kerbs)


## Kerbs on the three open edges of a floor x0..x1 at y, from its outer edge d_out (south) to the
## wall d_wall (stand-ins for the nav pass's rails).
func _kerbs(x0: float, x1: float, y: float, d_out: float, d_wall: float) -> void:
	var kh := Plan.KERB_H
	var t := 0.4
	box(x0, x0 + t, y, y + kh, d_out, d_wall, _sh("pier_col"))
	box(x1 - t, x1, y, y + kh, d_out, d_wall, _sh("pier_col"))
	box(x0 + t, x1 - t, y, y + kh, d_out, d_out + t, _sh("pier_col"))


## The dock's corbel: pier stone; its sloped underside (looking down and out) a step darker, but
## not DEEP, so the one heavy bracket reads against the wall.
func corbel_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Plan.DEEP
	var c := pier_col(p, Vector3(n.x, 0.0, n.z).normalized() if absf(n.y) < 0.99 else Vector3(0, 0, 1))
	return c.lerp(Plan.DEEP, 0.35 if n.y < -0.2 else 0.0)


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
