extends RefCounted
## Part "nav" of BOURSE (pass 3): the WALK COLLIDERS of the L4 landing and THE RICH DOOR for the open
## world's walking detective (openworld/walk/), as plaza/regions/nav.gd: plain StaticBody3D boxes
## (b.solid_box) under this region's node, so they move with the building and are rebuilt with it.
## Nothing is drawn unless --nav-show is given (floors magenta, blockers cyan).
##
## L4 (entry_y()): floors: the apron (x +-44.5, d -62 .. -54), the dock (x +-16, d -70 .. -62), the
##   recess floor (x +-32, d -54 .. -44) and the portal's floor (x +-11, d -44 .. -40).
## Blockers, matching what regions/door.gd and landing.gd draw: the rails along Plan.rail_line()
##   (open to the recess; they end on the jambs' faces), the jambs' fronts (d -55.5, with the lift
##   slot's mouth: its gates are shut to the walker, the lift module carries him), the recess's
##   side walls, the back wall either side of the steps, the four steps, the doors (the building has
##   no inside here), the open door's two leaves, the canopy's posts, the lamp pylons and the dock's
##   lamp standards. The car bay (x +-9, d -70 .. -60) is clear.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://exchange/plan.gd")
const Door = preload("res://exchange/regions/door.gd")

const FLOOR_T := 1.0
const RAIL_H := 1.3
const WALL_H := 4.0
const SHOW_FLOOR := Color("#ff00ff66")
const SHOW_WALL := Color("#00ffff55")

var b
var Y := 244.0
var _shown: Array = []


func build(p_b) -> void:
	b = p_b
	Y = Plan.entry_y()
	var rb := Plan.RECESS_BACK
	var od := rb - Plan.PORTAL_DEPTH
	var hp := Plan.HALF_PIER
	var hc := Plan.HALF_CORE
	# floors
	_floor(-Plan.APRON_HW, Plan.APRON_HW, -Plan.APRON_D, -hc)
	_floor(-Plan.DOCK_HW, Plan.DOCK_HW, -Plan.DOCK_D, -Plan.APRON_D)
	_floor(-Plan.RECESS_HW, Plan.RECESS_HW, -hc, -rb)
	_floor(-Plan.PORTAL_HW, Plan.PORTAL_HW, -rb, -od)
	# the rails
	var line: Array = Plan.rail_line()
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i + 1]
		_wall(minf(a.x, c.x) - 0.3, maxf(a.x, c.x) + 0.3, minf(a.y, c.y) - 0.3, maxf(a.y, c.y) + 0.3)
	for s in [-1.0, 1.0]:
		# the jamb's front and the recess's side wall
		_wall(minf(s * Plan.JAMB_X0, s * Plan.JAMB_X1), maxf(s * Plan.JAMB_X0, s * Plan.JAMB_X1), -hp, -hc + 1.0, WALL_H)
		_wall(minf(s * Plan.RECESS_HW, s * (Plan.RECESS_HW + 1.0)), maxf(s * Plan.RECESS_HW, s * (Plan.RECESS_HW + 1.0)), -hp, -rb, WALL_H)
		# the back wall beside the steps
		var wo: float = Plan.portal_step(0)[1]
		_wall(minf(s * wo, s * Plan.RECESS_HW), maxf(s * wo, s * Plan.RECESS_HW), -rb - 1.3, -rb + 1.0, WALL_H)   # pass 5: includes the grazer trough
		# the steps (each from its front plane back to the wall)
		for k in Plan.STEP_N:
			var st: Array = Plan.portal_step(k)
			_wall(minf(s * float(st[0]), s * float(st[1])), maxf(s * float(st[0]), s * float(st[1])), float(st[4]), -rb, WALL_H)
		# the open bay's leaves (pass 5: 2.4 m leaves swung out at x +-(2.4 .. 2.6), d -42.4 .. -40)
		var hw := Plan.DOOR_W * 0.5 - 0.6
		_wall(minf(s * hw, s * (hw + 0.2)), maxf(s * hw, s * (hw + 0.2)), -od - Plan.LEAF_W, -od, WALL_H)
		# the lamp pylons and the standards
		var lb := Plan.LAMP_BASE * 0.5 + 0.2
		_wall(s * Plan.LAMP_X - lb, s * Plan.LAMP_X + lb, -Plan.LAMP_D - lb, -Plan.LAMP_D + lb, WALL_H)
		_wall(s * Plan.STANDARD_X - 0.8, s * Plan.STANDARD_X + 0.8, -Plan.STANDARD_D - 0.8, -Plan.STANDARD_D + 0.8, WALL_H)
	# the quotation kiosk on the dock (pass 5)
	_wall(Plan.KIOSK_X - Plan.KIOSK_HALF - 0.2, Plan.KIOSK_X + Plan.KIOSK_HALF + 0.2, -Plan.KIOSK_D - Plan.KIOSK_HALF - 0.2, -Plan.KIOSK_D + Plan.KIOSK_HALF + 0.2, WALL_H)
	# the closing slate's easel by the open door (pass 5)
	_wall(Door.SLATE_AT.x - 1.0, Door.SLATE_AT.x + 1.0, Door.SLATE_AT.y - 0.3, Door.SLATE_AT.y + 0.7, WALL_H)
	# the doors
	_wall(-Plan.PORTAL_HW, Plan.PORTAL_HW, -od - 0.3, -od + 1.0, WALL_H)
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


## A floor box (x0..x1, d0..d1), its top at Y.
func _floor(x0: float, x1: float, d0: float, d1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y - FLOOR_T * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["floor", c, s])


## A blocker box (x0..x1, d0..d1) from a little under Y up hh m.
func _wall(x0: float, x1: float, d0: float, d1: float, hh := RAIL_H) -> void:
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
