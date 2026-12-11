extends RefCounted
## THE MONTFORT, part "nav": the WALK COLLIDERS at L4 for the open world's walking detective
## (openworld/walk/): plain StaticBody3D boxes (collision layer 1) under this region's node, as
## plaza/regions/nav.gd and station/regions/nav.gd. Built from the same Plan numbers as what
## front.gd, block.gd and spine.gd draw, so rails and colliders agree. Nothing is drawn unless
## --nav-show is given (floors translucent magenta, blockers cyan). The building has no other
## colliders: every wall round a walkable floor is a blocker here.
##
## L4 (entry_y()):
##   floors: the terrace (Plan.terrace_rect(), x +-56, d -56..-42, the pad in it), the door's hole
##     (x +-15, d -42 .. the back -33) with the threshold, the LIFT PASSAGE (Plan.PASS) and the L4
##     lift gallery (Plan.gallery_at(entry_y()): its front slab and its arm).
##   blockers: the terrace parapet (Plan.terrace_parapets(), parapet height), the block's front and
##     its corner pylons (open at the hole and the passage), the hole's sides, its three reveals and
##     the door (closed: there is no lobby yet), the passage's sides, the court's south wall beside
##     the passage, the arm's lobby door, the spine's face with the lift slot's mouth (the gates;
##     openworld/lift/lift.gd carries the rider in pass 4), the gallery's rails (rail height), the
##     canopy's columns, the lamps, the doorman's box, the car, the planters.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://apartments/plan.gd")

const FLOOR_T := 1.0
const WALL_H := 4.0
const SHOW_FLOOR := Color("#ff00ff66")
const SHOW_WALL := Color("#00ffff55")

var b
var Y := 0.0      ## the walk level: set from Plan.entry_y() in _l4() (no plain heights)
var _shown: Array = []


func build(p_b) -> void:
	b = p_b
	_l4()
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


func _l4() -> void:
	Y = Plan.entry_y()
	var bf := Plan.block_front()
	var hb := Plan.HALF_BASE
	var hx := Plan.DOOR_FRAME.x * 0.5
	var back := bf + Plan.DOOR_HOLE_D
	var ps := Plan.PASS
	# ---- floors
	var tr := Plan.terrace_rect()
	_floor(tr.position.x, tr.end.x, tr.position.y, tr.end.y)
	_floor(-hx, hx, bf, back)
	_floor(ps.position.x, ps.end.x, ps.position.y, ps.end.y)
	var g: Dictionary = Plan.gallery_at(Y)
	for r: Rect2 in g["rects"]:
		_floor(r.position.x, r.end.x, r.position.y, r.end.y)
	# ---- the terrace's parapet
	for r in Plan.terrace_parapets():
		_wall(r[0], r[1], r[2], r[3], Plan.PARAPET.y)
	# ---- the block's front (open at the hole and the passage) and its corner pylons
	var po := Plan.PYLON_OUT
	_wall(-hb - po, -hx, bf, bf + 2.0, WALL_H)
	_wall(hx, ps.position.x, bf, bf + 2.0, WALL_H)
	_wall(ps.end.x, hb + po, bf, bf + 2.0, WALL_H)
	for s in [-1.0, 1.0]:
		var a: float = s * (hb - Plan.PYLON_W)
		var c: float = s * (hb + po)
		_wall(minf(a, c), maxf(a, c), bf - po, bf, WALL_H)
	# ---- the hole: its sides, the three reveals stepping in, the door at the back
	for s in [-1.0, 1.0]:
		_wall(minf(s * hx, s * (hx + 1.0)), maxf(s * hx, s * (hx + 1.0)), bf, back, WALL_H)
		for i in Plan.DOOR_REVEALS:
			var o: float = hx - Plan.DOOR_REVEAL_STEP * i
			var ii: float = o - Plan.DOOR_REVEAL_STEP
			var d0: float = bf + 2.0 * (i + 1)
			_wall(minf(s * ii, s * o), maxf(s * ii, s * o), d0, back, WALL_H)
	var dw := Plan.DOOR.x * 0.5 + Plan.DOOR_BACK_FRAME.x
	_wall(-hx, hx, back - 0.1, back + 1.0, WALL_H)
	_wall(-dw, dw, back - 0.6, back, WALL_H)
	# ---- the passage's sides, the court's south wall beside it
	_wall(ps.position.x - 1.0, ps.position.x, ps.position.y, ps.end.y, WALL_H)
	_wall(ps.end.x, ps.end.x + 1.0, ps.position.y, ps.end.y, WALL_H)
	var cd := Plan.COURT_D.x
	_wall(Plan.COURT_X0 - 1.0, ps.position.x, cd - 1.0, cd, WALL_H)
	_wall(ps.end.x, hb, cd - 1.0, cd, WALL_H)
	# ---- the gallery: the arm's lobby door (shut), the spine's face with the slot's mouth, its rails
	var arm: Rect2 = g["rects"][1]
	_wall(arm.position.x - 1.0, arm.position.x, arm.position.y, arm.end.y, WALL_H)
	_wall(arm.position.x, arm.end.x, arm.end.y, arm.end.y + 1.0, WALL_H)
	_wall(Plan.SPINE_X.y - 1.0, Plan.SPINE_X.y + 0.6, Plan.SPINE_D.x, Plan.SPINE_D.y, WALL_H)
	for r in Plan.gallery_rails(g):
		_wall(r[0], r[1], r[2], r[3], Plan.RAIL_H)
	# ---- what stands on the terrace
	var cdd := Plan.CANOPY_COL_D
	for x in Plan.CANOPY_COLS:
		_wall(float(x) - 0.8, float(x) + 0.8, cdd - 0.8, cdd + 0.8, WALL_H)
	# (pass 5: the lanterns hang on the wall at LAMP_H: no collider)
	_wall(Plan.LECTERN.x - 0.5, Plan.LECTERN.x + 0.5, Plan.LECTERN.y - 0.4, Plan.LECTERN.y + 0.4, 1.3)
	_wall(Plan.BARRIER.x - 1.4, Plan.BARRIER.x + 1.4, Plan.BARRIER.y - 0.4, Plan.BARRIER.y + 0.4, 1.2)
	var ks := Plan.KIOSK_S
	_wall(Plan.KIOSK.x - ks.x * 0.5 - 0.35, Plan.KIOSK.x + ks.x * 0.5 + 0.35, Plan.KIOSK.y - ks.y * 0.5 - 0.35,
		Plan.KIOSK.y + ks.y * 0.5 + 0.35, WALL_H)
	_wall(Plan.CAR.x - 4.4, Plan.CAR.x + 4.4, Plan.CAR.y - 2.6, Plan.CAR.y + 2.6, 3.0)
	for pc in Plan.PLANTERS:
		_wall(float(pc.x) - Plan.PLANTER.x * 0.5, float(pc.x) + Plan.PLANTER.x * 0.5,
			float(pc.y) - Plan.PLANTER.y * 0.5, float(pc.y) + Plan.PLANTER.y * 0.5, WALL_H)


## A floor box (x0..x1, d0..d1), its top at Y.
func _floor(x0: float, x1: float, d0: float, d1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y - FLOOR_T * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["floor", c, s])


## A blocker box (x0..x1, d0..d1) from a little under Y up hh m.
func _wall(x0: float, x1: float, d0: float, d1: float, hh := 1.2) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y + (hh - 0.1) * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), hh + 0.1, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["wall", c, s])


func _draw_show() -> void:
	var vo: Vector3 = b.view_origin
	for bx in _shown:
		var c: Vector3 = bx[1]
		var s: Vector3 = bx[2] * 0.5
		var corners: Array = []
		for k in 8:
			corners.append(c + Vector3(s.x * (1 if k & 1 else -1), s.y * (1 if k & 2 else -1), s.z * (1 if k & 4 else -1)))
		var faces: Array = [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]
		var col: Color = SHOW_WALL
		if bx[0] == "floor":
			faces = [[2, 3, 7, 6]]
			col = SHOW_FLOOR
			for k in 8:
				corners[k] += Vector3(0, 0.09, 0)
		for f in faces:
			var pts := PackedVector3Array([corners[f[0]], corners[f[1]], corners[f[2]], corners[f[3]]])
			var m: Vector3 = (pts[0] + pts[2]) * 0.5
			b.view_origin = m + (m - c) * 100.0
			b.overlay_poly(pts, [col], 1.0, 0.0)
	b.view_origin = vo
