extends RefCounted
## THE ORPHEON, part "nav" (pass 3): the WALK COLLIDERS at L4 for the open world's walking detective
## (openworld/walk/), as plaza/regions/nav.gd: plain StaticBody3D boxes built under this region's
## node (they move and turn with the building and are rebuilt with it). Nothing is drawn unless
## --nav-show is given (floors translucent magenta, blockers cyan).
##
## FLOORS (L4): the carriage terrace, its two arms to the arch's outer jambs, the porch under the
##   marquee (the threshold in the arch's foot, d -58 .. the door screen; open over the lift slot,
##   which the lift module's gates close), the box office niche, THE PROMENADE's deck to the hotel's
##   deck edge (local d -138, world d -33; 0.5 m on into the hotel's deck so the seam has no gap).
## BLOCKERS: every rail run of front.gd rail_runs() and promenade.gd (the same lines), the door
##   screen (the doors are not entered), the arch's stepped jambs, the two portals' jambs, the lift
##   slot's mouth (the gate), the box office counter, the front pylons' foot at the arms' ends, the
##   six lamps, the programme pillar and the bench.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://opera/plan.gd")
const Front = preload("res://opera/regions/front.gd")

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
	Y = Plan.door_y()
	var h := Plan.HALF
	var th := Plan.TERRACE_HALF
	var ax := Plan.arm_x1()
	var lx0 := Plan.LIFT_X - Plan.LIFT_HW
	var lx1 := Plan.LIFT_X + Plan.LIFT_HW
	var pj := Plan.PORTAL_JAMB
	var screen := Plan.GLASS_D - Plan.SCREEN_T
	var slot_back := -h + Plan.LIFT_DEPTH
	# ---- floors
	_floor(-th, th, -h - Plan.TERRACE_OUT, -h)
	_floor(-ax, -th, -h - Plan.ARM_OUT, -h)
	_floor(th, ax, -h - Plan.ARM_OUT, -h)
	_floor(-ax, lx0, -h, screen)
	_floor(lx1, ax, -h, screen)
	# the pocket behind the lift portal's back wall (d -50 .. the screen); the back wall itself
	# (d -52 .. -50) is stone and blocked below, so no floor runs under it toward the open slot
	_floor(lx0, lx1, slot_back + Plan.PORTAL_BACK, screen)
	var hw := Plan.PROMENADE_HALF
	_floor(-hw, hw, Plan.PROM_D1 - 0.5, -h - Plan.TERRACE_OUT)
	# ---- rails
	for r in Front.rail_runs():
		_run(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var rx := hw - 0.15
	for sx in [-1.0, 1.0]:
		_run(sx * rx, -h - Plan.TERRACE_OUT + 0.15, sx * rx, Plan.PROM_D1)
	# ---- the door screen, the arch's stepped jambs, the front pylons' foot
	_wall(-Plan.door_screen_half() - 0.1, Plan.door_screen_half() + 0.1, screen, Plan.GLASS_D, WALL_H)
	for sx in [-1.0, 1.0]:
		for k in Plan.REVEALS + 1:
			var dr := Plan.ring_d(k)
			var x0 := Plan.ring_half(k)
			var d_hi: float = minf(dr.y, Plan.GLASS_D)
			_wall(minf(sx * x0, sx * h), maxf(sx * x0, sx * h), dr.x, d_hi, WALL_H)
		_wall(minf(sx * ax, sx * h), maxf(sx * ax, sx * h), -h - Plan.PROUD, -h, WALL_H)
		# the portals' jambs
		for xr in [[lx0 - pj, lx0], [lx1, lx1 + pj]]:
			var xa: float = sx * float(xr[0])
			var xb: float = sx * float(xr[1])
			_wall(minf(xa, xb), maxf(xa, xb), -h, slot_back + Plan.PORTAL_BACK, WALL_H)
		# the portals' BACK walls (front.gd draws them d -52 .. -50 across the slot / the niche):
		# the east one closes the lift slot from the porch pocket behind it, the west one the box
		# office niche (the counter alone left 1 m of stone open at each end)
		_wall(minf(sx * lx0, sx * lx1), maxf(sx * lx0, sx * lx1), slot_back, slot_back + Plan.PORTAL_BACK, WALL_H)
	# the lift slot's mouth at L4 (the module's gate; the ride moves him itself)
	_wall(lx0, lx1, -h, -h + 0.5, WALL_H)
	# the box office counter in the west niche
	_wall(-Plan.LIFT_X - 3.0, -Plan.LIFT_X + 3.0, slot_back, slot_back + 0.9)
	# ---- lamps, pillar, bench
	for sx in [-1.0, 1.0]:
		_wall(sx * Plan.DOOR_LAMP_X - 0.7, sx * Plan.DOOR_LAMP_X + 0.7, Plan.DOOR_LAMP_D - 0.7, Plan.DOOR_LAMP_D + 0.7, WALL_H)
		for dd in Plan.PROM_LAMPS:
			var lx: float = sx * (hw - 1.0)
			_wall(lx - 0.7, lx + 0.7, float(dd) - 0.7, float(dd) + 0.7, WALL_H)
	var pl: Array = Plan.PILLAR
	var pr: float = float(pl[2]) + 0.3
	_wall(float(pl[0]) - pr, float(pl[0]) + pr, float(pl[1]) - pr, float(pl[1]) + pr, WALL_H)
	var bn: Array = Plan.BENCH
	_wall(bn[0], bn[1], bn[2], bn[3], 0.5)
	# pass 5: the box office's easel
	_wall(float(Plan.EASEL[0]) - 0.8, float(Plan.EASEL[0]) + 0.8, float(Plan.EASEL[1]) - 0.3, float(Plan.EASEL[1]) + 0.7)
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


## A rail run (centre line, axis-aligned) as a blocker 0.4 m thick.
func _run(x0: float, d0: float, x1: float, d1: float) -> void:
	_wall(minf(x0, x1) - 0.2, maxf(x0, x1) + 0.2, minf(d0, d1) - 0.2, maxf(d0, d1) + 0.2)


func _floor(x0: float, x1: float, d0: float, d1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y - FLOOR_T * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["floor", c, s])


func _wall(x0: float, x1: float, d0: float, d1: float, hh := RAIL_H) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y + (hh - 0.1) * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), hh + 0.1, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["wall", c, s])


func _draw_show() -> void:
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
		for f in faces:
			var pts := PackedVector3Array([corners[f[0]], corners[f[1]], corners[f[2]], corners[f[3]]])
			var nn: Vector3 = b.newell(pts)
			b.view_origin = c + nn.normalized() * 1000.0
			b.overlay_poly(pts, [col, col, col, col], 1.0, 0.0)
