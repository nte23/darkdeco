extends "res://hotel/solids.gd"
## Part "podium" of HOTEL VESPER: ground .. L4 (seam podium | block at Plan.door_y()). Plan:
## hotel/plan.gd. Owner: the hotel builder.
##
## FORM: the TRUNK (ground .. L1: core +-54, four buttress piers a face, the cove under the L1 base
##   course), the PODIUM (L1 .. L4, +-58, closed top at L4): the base course at L1, pilasters on the
##   buttress lines (front, back, local east), the staff door surround (front, x +30, L2) and its
##   ledge on one stepped corbel course, the lift slot's lower run (local west, a 2 m deeper mouth
##   with sill floors at L1, L2, L4), the arched dock bay, the dock apron on stepped brackets, the
##   two steam vents with hooded heads, the staff landing at L2.
##   Pass 2 leaves this part as massed (its doors and docks are pass 4).
## LIGHT: none yet (the staff door, the dock and the vents are lit in pass 4).
## KEEP-OUTS: Plan.staff_clear(), Plan.dock_clear() (split at Plan.TUBE_Y0 - 4 for the train's
##   tube, see plan.gd), Plan.lift_face_clear(), Plan.lift_stop_rect(0 / 1); the train's tube and
##   low station volumes (Plan.rail_keep()).

func build(p_b) -> void:
	setup(p_b, 4101)
	_podium()


func _podium() -> void:
	var g := Plan.ground_y()
	var l1 := Plan.dock_y()
	var l4 := Plan.door_y()
	var ht := Plan.HALF_TRUNK
	var hp := Plan.HALF_PODIUM
	var wsh := Callable(self, "wall_col")
	# the trunk: core, four buttress piers a face, the cove under the base course
	box(-ht, ht, g, l1, -ht, ht, wsh, true, true)
	for f in ["S", "N", "E", "W"]:
		var fr := _frame(f, -hp, hp, -hp, hp)
		for t in Plan.BUTTRESS_T:
			var tt: float = t
			_piece(fr, tt - Plan.BUTTRESS_W * 0.5, tt + Plan.BUTTRESS_W * 0.5, 0.0, 6.0, g, l1, Callable(self, "pier_col").bind(fr["n"]))
	_cove(ht, hp, l1 - Plan.COVE_H, l1)
	# the base course at L1 (1 m proud; open where the lift slot and the dock bay reach L1)
	var ls := Plan.lift_span()
	var lift := [ls.x, ls.y]
	var bay := [Plan.DOCK_D - Plan.DOCK_BAY.x * 0.5, Plan.DOCK_D + Plan.DOCK_BAY.x * 0.5]
	for f in ["S", "N", "E", "W"]:
		var fr := _frame(f, -hp, hp, -hp, hp)
		var gaps: Array = []
		if f == "W":
			gaps = [lift, bay]
		for span in _complement(-hp - 1.0, hp + 1.0, gaps):
			_piece(fr, span[0], span[1], -1.0, 2.0, l1, l1 + Plan.BASE_COURSE, Callable(self, "pier_col").bind(fr["n"]))
	# the podium: staff door surround on the front, lift slot and dock bay on the local west face
	var sx := Plan.STAFF_X
	var ss := Plan.STAFF_SURROUND
	var sy := Plan.staff_y()
	var lift_deep := hp - Plan.LIFT_BACK
	_mass(-hp, hp, l1, l4, -hp, hp, {
		"S": [[0.0, 3.0, [[sx - ss.x * 0.5, sx + ss.x * 0.5, sy, sy + ss.y, false]]]],
		"W": [[0.0, 3.0, [[lift[0], lift[1], l1, l4, false], [bay[0], bay[1], l1, l1 + Plan.DOCK_BAY.y, true]]],
			[3.0, lift_deep, [[lift[0], lift[1], l1, l4, false]]]],
	}, true, false)
	_edges(-hp, hp, -hp, hp, l1 + Plan.BASE_COURSE, l4)
	# pilasters on the front, back and local east faces, on the buttress lines
	for f in ["S", "N", "E"]:
		var fr := _frame(f, -hp, hp, -hp, hp)
		for t in Plan.BUTTRESS_T:
			var tt: float = t
			_piece(fr, tt - Plan.BUTTRESS_W * 0.5, tt + Plan.BUTTRESS_W * 0.5, -Plan.PILASTER_OUT, 0.5, l1 + Plan.BASE_COURSE, l4, Callable(self, "pier_col").bind(fr["n"]))
	# the two steam vent ducts, proud of the local west face from L1 to L3, hooded heads
	var vy := Plan.vent_y1()
	var vw := Plan.VENT_W
	for vd in Plan.VENT_D:
		var d: float = vd
		box(-hp - vw, -hp + 0.5, l1, vy, d - vw * 0.5, d + vw * 0.5, Callable(self, "pier_col").bind(Kit.N_WEST))
		box(-hp - vw - 1.2, -hp + 0.5, vy, vy + 5.0, d - vw * 0.5 - 1.2, d + vw * 0.5 + 1.2, Callable(self, "pier_col").bind(Kit.N_WEST))
	# the dock apron at L1 (lift stop 0): from the lift slot to the bay's end, on stepped brackets
	var ao := Plan.DOCK_APRON_OUT
	var a0 := Plan.DOCK_APRON_D0
	var a1 := Plan.DOCK_APRON_D1
	box(-hp - ao, -hp + 1.0, l1 - 1.5, l1, a0, a1, Callable(self, "wall_col"))
	for dc in [a0 + 2.0, (a0 + a1) * 0.5, a1 - 2.0]:
		var dcf: float = dc
		box(-hp - ao + 2.0, -hp + 1.0, l1 - 7.0, l1 - 1.5, dcf - 1.5, dcf + 1.5, Callable(self, "wall_col"))
		box(-hp - ao * 0.5, -hp + 1.0, l1 - 14.0, l1 - 7.0, dcf - 1.5, dcf + 1.5, Callable(self, "wall_col"))
	# the staff ledge at L2 on ONE stepped corbel course its full width (one shape with the surround)
	var sl := Plan.STAFF_LEDGE
	var sh2 := sl.x * 0.5
	box(sx - sh2, sx + sh2, sy - 2.0, sy, -hp - sl.y, -hp + 1.0, Callable(self, "wall_col"))
	box(sx - sh2, sx + sh2, sy - 6.0, sy - 2.0, -hp - sl.y * 0.6, -hp + 1.0, Callable(self, "wall_col"))
	box(sx - sh2 + 2.0, sx + sh2 - 2.0, sy - 11.0, sy - 6.0, -hp - sl.y * 0.3, -hp + 1.0, Callable(self, "wall_col"))
	# the staff landing at L2 (lift stop 1) on the west face, on a stepped corbel course
	_landing(Plan.lift_stop_rect(1), sy, true)
	# sill floors in the podium's 2 m deeper slot mouth at the L1, L2 and L4 stops (x -58 .. -56)
	var sr := Plan.lift_sill_rect()
	for yy in [l1, sy, l4]:
		var yf: float = yy
		box(sr.position.x, sr.end.x, yf - Plan.SLAB_T, yf, sr.position.y, sr.end.y, Callable(self, "wall_col"))
