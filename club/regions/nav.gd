extends RefCounted
## THE QUORUM, part "nav" (pass 3): the WALK COLLIDERS of the rich door at L4 for the open world's
## walking detective (openworld/walk/): plain StaticBody3D boxes under this region's node (as
## plaza/regions/nav.gd), so they move and turn with the building and are rebuilt with it. The
## building's meshes have no colliders: every wall the walker meets here is a box below.
## Nothing is drawn unless --nav-show is given (floors translucent magenta, blockers cyan).
##
## L4 (gate_y()): floors: the apron (44 x 8), the portal's three reveal floors, the court up to the
##   members' door (the landing bay court_bay() lies in it). Blockers, on the SAME lines as the rails
##   and kerb drawn in regions/gate.gd: the apron's side and front rails (to the marker lamps), the
##   marker lamps, the kerb between them (the car's way in, KERB_H high), the torcheres; the block's
##   face either side of the portal, the pylons' sides where the side rails end, the reveals' and the
##   inner arch's jambs, the court's side walls (with the folded grilles), its back wall and the
##   members' door (shut to the walker: the club is members only), the door lamps.
## THE LIFT'S LANDING at L4 (east face): floor, its three rails, the face with the slot (the lift
##   module carries the walker; the slot's gates are shut to him).
## Later passes: L2 ledge, L1 dock, the loggia floor, the other lift landings.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://club/plan.gd")

const FLOOR_T := 1.0
const WALL_H := 4.0
const SHOW_FLOOR := Color("#ff00ff66")
const SHOW_WALL := Color("#00ffff55")

var b
var Y := 244.0
var _shown: Array = []


func build(p_b) -> void:
	b = p_b
	_gate()
	_lift_l4()
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


func _gate() -> void:
	Y = Plan.gate_y()
	var h := Plan.HALF_A
	var ri := Plan.RAIL_IN
	var aw := Plan.APRON_W * 0.5
	var ao := -h - Plan.APRON_OUT
	var cw := Plan.COURT_W * 0.5
	var cd0 := Plan.court_d0()
	var cd1 := Plan.court_d1()
	# ---- floors: apron, the reveals' floors, the court
	_floor(-aw, aw, ao, -h)
	for k in Plan.REVEALS:
		var rv: Array = Plan.reveal(k)
		_floor(-float(rv[0]), float(rv[0]), float(rv[1]), float(rv[2]))
	_floor(-cw, cw, cd0, cd1)
	# ---- the apron's rails (gate.gd _apron_rails), marker lamps, kerb, torcheres
	var pf := -h - Plan.PYLON_OUT
	var mx := Plan.MARKER_X
	var t := 0.2
	for sx in [-1.0, 1.0]:
		var xr: float = sx * (aw - ri)
		_wall(minf(xr - t * sx, xr + t * sx * 0.5), maxf(xr - t * sx, xr + t * sx * 0.5), ao, pf)        # side rail
		_wall(minf(sx * (mx + 0.55), xr), maxf(sx * (mx + 0.55), xr), ao, ao + ri + t)                  # front rail
		_wall(minf(sx * (mx - 0.55), sx * (mx + 0.55)), maxf(sx * (mx - 0.55), sx * (mx + 0.55)), ao - 0.4, ao + ri + 0.7, 1.5)   # marker lamp
		# the pylon's side face where the side rail ends, up to the block's face
		_wall(minf(sx * (aw - ri), sx * (aw + 0.4)), maxf(sx * (aw - ri), sx * (aw + 0.4)), pf, -h, WALL_H)
		# the block's face either side of the portal (between the reveal and the pylon)
		var r0: Array = Plan.reveal(0)
		_wall(minf(sx * float(r0[0]), sx * aw), maxf(sx * float(r0[0]), sx * aw), -h, -h + 0.5, WALL_H)
		# the torchere
		var tc := Plan.TORCH
		_wall(sx * tc.x - 1.0, sx * tc.x + 1.0, ao + tc.y - 1.0, ao + tc.y + 1.0, WALL_H)
	_wall(-mx + 0.55, mx - 0.55, ao, ao + ri + 0.45, Plan.KERB_H)                                         # the kerb
	# ---- the reveals' jambs and the inner arch's: the step of each reveal into the next
	for k in range(1, Plan.REVEALS):
		var ro: Array = Plan.reveal(k - 1)
		var rn: Array = Plan.reveal(k)
		for sx in [-1.0, 1.0]:
			_wall(minf(sx * float(rn[0]), sx * float(ro[0])), maxf(sx * float(rn[0]), sx * float(ro[0])), float(rn[1]), float(rn[1]) + 0.5, WALL_H)
			_wall(minf(sx * float(ro[0]), sx * (float(ro[0]) + 0.5)), maxf(sx * float(ro[0]), sx * (float(ro[0]) + 0.5)), float(ro[1]), float(ro[2]), WALL_H)
	var r2: Array = Plan.reveal(Plan.REVEALS - 1)
	for sx in [-1.0, 1.0]:
		var x2: float = r2[0]
		_wall(minf(sx * x2, sx * (x2 + 0.5)), maxf(sx * x2, sx * (x2 + 0.5)), float(r2[1]), float(r2[2]), WALL_H)
	# ---- the court: side walls with the folded grilles, the back wall and the door, the door lamps
	var gr := Plan.GRILLE
	for sx in [-1.0, 1.0]:
		_wall(minf(sx * cw, sx * (cw - gr.w - 0.3)), maxf(sx * cw, sx * (cw - gr.w - 0.3)), cd0 + gr.x, cd0 + gr.y, WALL_H)
		_wall(minf(sx * cw, sx * (cw + 0.5)), maxf(sx * cw, sx * (cw + 0.5)), cd0, cd1, WALL_H)
		var dl := Plan.DOOR_LAMP
		_wall(sx * dl.x - 0.6, sx * dl.x + 0.6, cd1 - dl.y - 0.6, cd1 - dl.y + 0.6, WALL_H)
		# the door frame's pilasters
		var fr := Plan.DOOR_FRAME
		_wall(minf(sx * fr.x, sx * fr.z), maxf(sx * fr.x, sx * fr.z), cd1 - Plan.FRAME_OUT.y, cd1, WALL_H)
	_wall(-cw, cw, cd1 - 0.25, cd1 + 0.5, WALL_H)
	# pass 5: the member's car parked in the court (gate.gd _lore), body and rotor rings
	var car := Plan.CAR
	_wall(car.x - 3.15, minf(car.x + 3.15, cw), car.y - 4.2, car.y + 4.2, 2.2)


func _lift_l4() -> void:
	Y = Plan.gate_y()
	var h := Plan.HALF_A
	var ld := Plan.LIFT_D
	var ll := Plan.LIFT_LANDING
	var dc := (ld.x + ld.y) * 0.5
	var ri := Plan.RAIL_IN
	var t := 0.2
	_floor(h, h + ll.y, dc - ll.x * 0.5, dc + ll.x * 0.5)
	var xo := h + ll.y - ri
	_wall(xo - t * 0.5, xo + t, dc - ll.x * 0.5, dc + ll.x * 0.5)
	_wall(h, xo, dc - ll.x * 0.5, dc - ll.x * 0.5 + ri + t)
	_wall(h, xo, dc + ll.x * 0.5 - ri - t, dc + ll.x * 0.5)
	# the face and the slot's shut gates; the surround's jambs
	_wall(h - 0.5, h + 0.05, dc - ll.x * 0.5, dc + ll.x * 0.5, WALL_H)
	var lf := Plan.LIFT_FRAME
	_wall(h, h + lf.y, ld.x - lf.x, ld.x, WALL_H)
	_wall(h, h + lf.y, ld.y, ld.y + lf.x, WALL_H)


## A floor box (x0..x1, d0..d1), its top at Y.
func _floor(x0: float, x1: float, d0: float, d1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y - FLOOR_T * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["floor", c, s])


## A blocker box (x0..x1, d0..d1) from a little under Y up hh m.
func _wall(x0: float, x1: float, d0: float, d1: float, hh := Plan.RAIL_H) -> void:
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
