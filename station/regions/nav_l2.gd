extends "res://station/regions/nav.gd"
## Part "nav_l2" of scene "station": the invisible colliders of everything walkable at the
## platform level (L2, S.plat_y()): THE TERRACE (regions/terrace.gd), the GATE's threshold
## (colonnade opening S.GATE, regions/station.gd) and the SOUTH PLATFORM of the hall, plus the
## lift's L4 door frame blockers. The same helpers and conventions as regions/nav.gd (it extends
## it): StaticBody3D boxes on layer 1, floors as thick slabs, railings, parapets and walls as
## blocking boxes; --nav-show draws them (floors magenta, blockers cyan).
## On authored nav the walker collides with layer 1 ONLY: every wall, pier and fitting he could
## reach here has its own box. Visible barriers and blockers agree (AGENTS.md):
##   terrace     the parapet's three runs (front, both ends) at RAIL_H, joined at the corners;
##               the walls behind it (the tower's front with the lift's slot, the notch's core
##               wall, the pylon, the colonnade pier east of the gate) at WALL_H.
##   gate        open: the threshold is a floor, flush with terrace and platform.
##   colonnade   the piers between the openings at WALL_H; the parapets of the other four
##               openings at RAIL_H (so the camera may look out through them).
##   platform    the hall's end walls (x +-HALL_HX, from the colonnade to the tunnel) at WALL_H;
##               the drawn platform-edge railing along the south track and the two tunnel-end
##               railings (one joined run, regions/station.gd _railings) at RAIL_H.
##   fittings    regions/hall.gd's benches, lantern plinths, kiosk (S.HALL_* lists).

const NAV_RAIL_T := 0.3


func build(p_b) -> void:
	b = p_b
	ys = S.plat_y()
	_show = OS.get_cmdline_user_args().has("--nav-show")
	_terrace()
	_gate_and_colonnade()
	_platform()
	_fittings()
	_l4_frame()
	print("[station nav_l2] %d floors, %d blockers at y %.1f%s" % [_floors, _walls, ys, " (shown)" if _show else ""])


func _terrace() -> void:
	var out := S.TERRACE_OUT
	for pc in S.TERRACE_PIECES:
		_floor(float(pc[0]), float(pc[1]), float(pc[2]), out)
	var t: float = S.TERRACE_PARAPET[1]
	var xa: float = S.TERRACE_PIECES[0][0]
	var xb: float = S.TERRACE_PIECES[S.TERRACE_PIECES.size() - 1][1]
	var bw: float = S.TERRACE_PIECES[0][2]
	var be: float = S.TERRACE_PIECES[S.TERRACE_PIECES.size() - 1][2]
	var oc := out - t * 0.5
	# the parapet: west end -> front -> east end, on its middle line
	_seg(Vector2(xa + t * 0.5, bw), Vector2(xa + t * 0.5, oc), RAIL_H, t)
	_seg(Vector2(xa + t * 0.5, oc), Vector2(xb - t * 0.5, oc), RAIL_H, t)
	_seg(Vector2(xb - t * 0.5, oc), Vector2(xb - t * 0.5, be), RAIL_H, t)
	# the lantern's plinth
	var lx: float = S.TERRACE_LANTERN[0]
	var lo: float = S.TERRACE_LANTERN[1]
	_wall_box(lx - 0.55, lx + 0.55, lo - 0.55, lo + 0.55, FURN_H)
	# the bench along the parapet (regions/terrace.gd _bench)
	var bh: float = S.TERRACE_BENCH_D * 0.5
	_wall_box(float(S.TERRACE_BENCH[0]), float(S.TERRACE_BENCH[1]), float(S.TERRACE_BENCH[2]) - bh, float(S.TERRACE_BENCH[2]) + bh, FURN_H)
	# the walls behind it: the tower's front (the lift's slot mouth included), the notch's core
	# wall, the pylon (from the colonnade's inner face to its front)
	var tx := S.TOWER_X
	var tf := S.HALF_D + S.TOWER_OUT
	_wall_box(-(S.HALF_X + S.TOWER_OUT), -tx, tf - 3.5, tf, WALL_H)
	_wall_box(-tx, -S.PYLON_X, S.core_d() - 1.0, S.core_d(), WALL_H)
	_wall_box(-S.PYLON_X, -S.HALL_HX, -S.FRONT_IN, -S.FRONT_OUT, WALL_H)
	_wall_box(S.HALL_HX, S.PYLON_X, -S.FRONT_IN, -S.FRONT_OUT, WALL_H)


func _gate_and_colonnade() -> void:
	var ops: Array = S.openings()
	var o_in := -S.FRONT_IN
	var o_pier := -S.FRONT_PIER
	for i in ops.size():
		var o: Vector2 = ops[i]
		if i == S.GATE:
			# the threshold: a floor from the platform's front to the parapet's front
			_floor(o.x, o.y, o_in - 0.5, o_pier)
		else:
			_wall_box(o.x, o.y, o_in, o_pier, RAIL_H)
		if i + 1 < ops.size():
			_wall_box(o.y, (ops[i + 1] as Vector2).x, o_in, o_pier, WALL_H)


func _platform() -> void:
	var pl: Array = S.platforms()[0]
	var x0: float = pl[0]
	var x1: float = pl[1]
	var o0: float = -float(pl[3])          # the track edge (o 6.2)
	var o1: float = -float(pl[2])          # the colonnade's inner face (o 51.5)
	_floor(x0, x1, o0, o1)
	# the hall's end walls, from the colonnade to the tunnel
	var ot := -S.tun_d0()
	for sx in [-1.0, 1.0]:
		var a: float = sx * S.HALL_HX
		var e: float = sx * (S.HALL_HX + 1.0)
		_wall_box(minf(a, e), maxf(a, e), ot, o1, WALL_H)
	# the drawn railing: tunnel-end -> platform edge -> tunnel-end (regions/station.gd)
	var path: Array = S.edge_rail_path()
	for i in path.size() - 1:
		var a2: Vector2 = path[i]
		var c2: Vector2 = path[i + 1]
		_seg(Vector2(a2.x, -a2.y), Vector2(c2.x, -c2.y), RAIL_H, NAV_RAIL_T)


func _fittings() -> void:
	for bn in S.HALL_BENCHES:
		var x: float = bn[0]
		var d: float = bn[1]
		_wall_box(x - S.HALL_BENCH_L * 0.5, x + S.HALL_BENCH_L * 0.5, -d - 0.4, -d + 0.4, FURN_H)
	for l in S.HALL_LANTERNS:
		var x: float = l[0]
		var d: float = l[1]
		if d > 0.0:
			continue
		_wall_box(x - 0.6, x + 0.6, -d - 0.6, -d + 0.6, FURN_H)
	var k: Array = S.HALL_KIOSK
	var kx: float = k[0]
	var kd: float = k[1]
	var hw: float = float(S.HALL_KIOSK_SIZE[0]) * 0.5
	var hd: float = float(S.HALL_KIOSK_SIZE[2]) * 0.5
	_wall_box(kx - hw - 0.3, kx + hw + 0.35, -(kd + hd + 0.35), -(kd - hd - 0.2), 3.0)
	# the departure board standing on its posts (he does not walk under it)
	var bx: float = S.HALL_BOARD[0]
	var bd: float = S.HALL_BOARD[2]
	_wall_box(bx - S.HALL_BOARD_W * 0.5 - 0.1, bx + S.HALL_BOARD_W * 0.5 + 0.1, -bd - 0.45, -bd + 0.45, 4.5)


## The lift's portals stand proud of the tower's front (on the plaza at L4, on the terrace at
## L2): block each stepped layer's jambs at its own drawn depth (S.LIFT_FRAME), so no invisible
## strip stands in front of a shallower step.
func _l4_frame() -> void:
	var y_keep := ys
	var face := S.lift_face_o()
	for yy in [S.plat_y(), S.store_y()]:
		ys = yy
		for fr in S.LIFT_FRAME:
			for sx in [-1.0, 1.0]:
				var a: float = S.LIFT_X + sx * float(fr[0])
				var e: float = S.LIFT_X + sx * float(fr[1])
				_wall_box(minf(a, e), maxf(a, e), face, face + float(fr[2]), WALL_H)
	# the waymark on the plaza (its plinth)
	ys = S.store_y()
	if S.waymark_on():
		# the plinth out to the rail (low) and the shaft over it (tall)
		var pl: Array = S.waymark_plinth()
		_wall_box(pl[0], pl[1], pl[2], pl[3], FURN_H)
		var wm: Array = S.WAYMARK
		_wall_box(float(wm[0]) - float(wm[2]), float(wm[0]) + float(wm[2]), float(wm[1]) - float(wm[3]), float(wm[1]) + float(wm[3]), WALL_H)
	ys = y_keep
