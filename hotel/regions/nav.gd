extends RefCounted
## Part "nav" of HOTEL VESPER: the WALK COLLIDERS at L4 for the open world's walking detective
## (openworld/walk/), as plaza/regions/nav.gd: plain StaticBody3D boxes (b.solid_box) under this
## region's node, so they move and turn with the building and are rebuilt with it. Nothing is drawn
## unless --nav-show is given (floors translucent magenta, blockers cyan).
##
## ONE SOURCE with what is drawn: the floors are Plan.l4_floors() (deck, court, arch floor, the west
## gallery's two legs with the podium ledge), the rails are Plan.l4_rails() (front.gd draws the same
## lines), plus the solids that bound the walk: the two wings, the base block's front beside the arch
## and its west face along the gallery (the lift's slot is a wall to the walker: the ride moves him),
## the arch's reveal steps, the door group (glass, drums), the two court lamps, the two lamp pylons,
## the promenade posts, the west canopy corbel's outer post and the lift door's jambs.
## Pass 4 / 5 add the other stops (L1 dock apron, L2 staff landing, the sky balcony) and the
## staff ledge.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://hotel/plan.gd")

const FLOOR_T := 1.0
const WALL_H := 4.0
const SHOW_FLOOR := Color("#ff00ff66")
const SHOW_WALL := Color("#00ffff55")

var b
var Y := 0.0          ## set to Plan.door_y() in build()
var _shown: Array = []


func build(p_b) -> void:
	b = p_b
	Y = Plan.door_y()
	for r in Plan.l4_floors():
		var q: Rect2 = r
		_floor(q.position.x, q.end.x, q.position.y, q.end.y)
	# the rails (as drawn), a little thicker than the bars
	for seg in Plan.l4_rails():
		var a: Vector2 = seg[0]
		var c: Vector2 = seg[1]
		_wall(minf(a.x, c.x) - 0.15, maxf(a.x, c.x) + 0.15, minf(a.y, c.y) - 0.15, maxf(a.y, c.y) + 0.15, Plan.RAIL_H + 0.2)
	for p in Plan.l4_rail_posts():
		var v: Vector2 = p
		_wall(v.x - 0.35, v.x + 0.35, v.y - 0.35, v.y + 0.35, WALL_H)
	var hb := Plan.HALF_BLOCK
	var wx := Plan.WING_X0
	# the wings, the block front beside the arch, the base block's west face along the gallery
	_wall(-hb, -wx, Plan.WING_D0, Plan.BLOCK_D0 + 6.0, WALL_H)
	_wall(wx, hb, Plan.WING_D0, Plan.BLOCK_D0 + 6.0, WALL_H)
	var ax := Plan.ARCH_W * 0.5
	_wall(-wx, -ax, Plan.BLOCK_D0, Plan.BLOCK_D0 + 6.0, WALL_H)
	_wall(ax, wx, Plan.BLOCK_D0, Plan.BLOCK_D0 + 6.0, WALL_H)
	_wall(-hb, -hb + 6.0, Plan.BLOCK_D0, Plan.GALLERY_D1 + 1.0, WALL_H)
	# the arch's reveal steps (each reveal i is ARCH_STEP deep, half width arch_reveal(i)[0])
	for i in range(1, Plan.ARCH_REVEALS):
		var r: Array = Plan.arch_reveal(i)
		var half: float = r[0]
		var da: float = Plan.BLOCK_D0 + Plan.ARCH_STEP * i
		for s in [-1.0, 1.0]:
			_wall(minf(s * half, s * ax), maxf(s * half, s * ax), da, Plan.door_d() + 1.0, WALL_H)
	# the door group: glass and drums (the drums stand DRUM_R proud of the door plane)
	var dd := Plan.door_d()
	_wall(-Plan.DOOR_HALF - 1.6, Plan.DOOR_HALF + 1.6, dd - Plan.DOOR_FRAME, dd + 1.0, WALL_H)
	for xc in Plan.DRUM_X:
		var x: float = xc
		_wall(x - Plan.DRUM_R, x + Plan.DRUM_R, dd - Plan.DRUM_R, dd, WALL_H)
	# the court lamps, the pylons, the corbel's outer post, the lift door's jambs
	for lp in Plan.COURT_LAMPS:
		var v: Vector2 = lp
		_wall(v.x - 0.7, v.x + 0.7, v.y - 0.7, v.y + 0.7, WALL_H)
	for s in [-1.0, 1.0]:
		var xa: float = s * float(Plan.PYLON_X[0])
		var xb: float = s * float(Plan.PYLON_X[1])
		_wall(minf(xa, xb), maxf(xa, xb), Plan.DECK_D0, Plan.DECK_D0 + Plan.PYLON_D, WALL_H)
	_wall(-Plan.CANOPY_HALF, -Plan.CORBEL_X0, Plan.CANOPY_D0 + 5.0, float(Plan.CORBEL_PASS[0]), WALL_H)
	var ls := Plan.lift_span()
	var fx := Plan.lift_face_x()
	var g := Plan.LIFT_JAMB_GAP
	_wall(fx - Plan.LIFT_JAMB_OUT, fx, ls.x - g - Plan.LIFT_JAMB, ls.x - g, WALL_H)
	_wall(fx - Plan.LIFT_JAMB_OUT, fx, ls.y + g, ls.y + g + Plan.LIFT_JAMB, WALL_H)
	# pass 5: the SKY BALCONY (lift stop 3): its floor, its rails (Plan.balcony_rails()), the blade's
	# face behind it and the lift surround's jambs there
	Y = float(Plan.lift_stops()[3])
	var bal: Rect2 = Plan.lift_stop_rect(3)
	_floor(bal.position.x, bal.end.x, bal.position.y, bal.end.y)
	for seg in Plan.balcony_rails():
		var a: Vector2 = seg[0]
		var c: Vector2 = seg[1]
		_wall(minf(a.x, c.x) - 0.15, maxf(a.x, c.x) + 0.15, minf(a.y, c.y) - 0.15, maxf(a.y, c.y) + 0.15, Plan.RAIL_H + 0.2)
	_wall(fx, fx + 6.0, bal.position.y - 1.0, bal.end.y + 1.0, WALL_H)
	_wall(fx - Plan.LIFT_JAMB_OUT, fx, ls.x - g - Plan.LIFT_JAMB, ls.x - g, WALL_H)
	_wall(fx - Plan.LIFT_JAMB_OUT, fx, ls.y + g, ls.y + g + Plan.LIFT_JAMB, WALL_H)
	Y = Plan.door_y()
	# pass 5: the luggage cart by the open leaf (door.gd _lore)
	_wall(9.6, 11.6, -41.2, -40.0, 1.6)
	_wall(12.3, 12.9, -66.6, -64.4, 3.0)
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


## A floor box (x0..x1, d0..d1), its top at Y.
func _floor(x0: float, x1: float, d0: float, d1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y - FLOOR_T * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["floor", c, s])


## A blocker box (x0..x1, d0..d1) from a little under Y up hh m.
func _wall(x0: float, x1: float, d0: float, d1: float, hh := 1.3) -> void:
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
