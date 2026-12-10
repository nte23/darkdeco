extends RefCounted
## ESTREL & CIE, part "nav" (pass 3): the WALK COLLIDERS of the terrace at L4 (the landing, the
## threshold inside the door frame) for the open world's walking detective (openworld/walk/).
## Plain StaticBody3D boxes (collision layer 1, b.solid_box) under this region's node, so they move
## and turn with the building and are rebuilt with it (as plaza/regions/nav.gd). Nothing is drawn
## unless --nav-show is given: floors as translucent magenta tops, blockers as cyan boxes.
##
## L4 (entry_y()): FLOORS: the terrace (the box's top in front of the body, both chamfer bands to
##   the short side edges) and the threshold inside the stepped frame up to the door plane.
## BLOCKERS (they agree with what is drawn): the canyon parapet with the car's opening on the axis
##   (OPENING_HW: the landing's open edge, the newels at its ends), both box chamfer parapets, both
##   short side parapets (the east one across the bridge socket: no bridge yet), the body's front and
##   chamfer faces, the frame's stepped jambs, the door plane (no interior), the open leaves, the
##   pylons, the vitrines, the planters, the lamp plinths.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://auction/plan.gd")

const FLOOR_T := 1.0
const RAIL_H := 1.3
const WALL_H := 4.0
const SHOW_FLOOR := Color("#ff00ff66")
const SHOW_WALL := Color("#00ffff55")

var b
var Y := 0.0
var _shown: Array = []       ## [kind, centre, size, basis]


func build(p_b) -> void:
	b = p_b
	Y = Plan.entry_y()
	_terrace()
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


func _terrace() -> void:
	var hb := Plan.HALF_BOX
	var hx := hb - Plan.CHAMF_BOX
	var d0 := -hb
	var bd := Plan.BODY_D0
	var dz := bd + Plan.CHAMF_BODY
	# ---- floors
	_floor(-hb, hb, d0, bd)
	_floor(-hb, -hx, bd, dz)
	_floor(hx, hb, bd, dz)
	for k in Plan.REVEALS:
		var hw := Plan.FRAME_W * 0.5 - Plan.REVEAL * k
		_floor(-hw, hw, bd + Plan.REVEAL * k, bd + Plan.REVEAL * (k + 1))
	# ---- the canyon parapet, the car's opening between the newels
	var pt := Plan.PARAPET_T
	var ow := Plan.OPENING_HW
	_box(-hx, -ow, d0, d0 + pt, RAIL_H)
	_box(ow, hx, d0, d0 + pt, RAIL_H)
	for s in [-1.0, 1.0]:
		var xa: float = s * ow
		var xb: float = s * (ow + Plan.NEWEL_W)
		_box(minf(xa, xb), maxf(xa, xb), d0, d0 + Plan.NEWEL_W, Plan.NEWEL_H)
	# (pass 5) the low kerb across the car's opening (door.gd draws it)
	_box(-ow, ow, d0, d0 + pt, Plan.KERB_H)
	# ---- the box's two front chamfer parapets and the two short side parapets
	_seg(Vector2(hx, d0), Vector2(hb, d0 + Plan.CHAMF_BOX), RAIL_H, 1.2)
	_seg(Vector2(-hb, d0 + Plan.CHAMF_BOX), Vector2(-hx, d0), RAIL_H, 1.2)
	_seg(Vector2(hb, d0 + Plan.CHAMF_BOX), Vector2(hb, dz), RAIL_H, 1.2)
	_seg(Vector2(-hb, dz), Vector2(-hb, d0 + Plan.CHAMF_BOX), RAIL_H, 1.2)
	# ---- the body: front face either side of the frame, both chamfer faces
	var fw := Plan.FRAME_W * 0.5
	_box(-hx, -fw, bd, bd + 1.0, WALL_H)
	_box(fw, hx, bd, bd + 1.0, WALL_H)
	_seg(Vector2(hx, bd), Vector2(hb, dz), WALL_H, 1.0)
	_seg(Vector2(-hb, dz), Vector2(-hx, bd), WALL_H, 1.0)
	# ---- the stepped frame: each reveal's jambs, then the door plane
	for k in range(1, Plan.REVEALS):
		var hw := fw - Plan.REVEAL * k
		_box(-fw, -hw, bd + Plan.REVEAL * k, bd + Plan.REVEAL * (k + 1), WALL_H)
		_box(hw, fw, bd + Plan.REVEAL * k, bd + Plan.REVEAL * (k + 1), WALL_H)
	var dd := bd + Plan.REVEAL * Plan.REVEALS
	_box(-fw, fw, dd - 0.15, dd + 0.6, WALL_H)
	# the open leaves (65 degrees, door.gd)
	var a := deg_to_rad(65.0)
	var lw := Plan.DOOR_W * 0.5
	for s in [-1.0, 1.0]:
		_seg(Vector2(s * lw, dd), Vector2(s * (lw + lw * cos(a)), dd - lw * sin(a)), WALL_H, 0.4)
	# ---- the pylons, the vitrines, the planters, the lamp plinths
	for s in [-1.0, 1.0]:
		var p0: float = s * (Plan.BODY_PIER_T - Plan.BODY_PIER_W * 0.5)
		var p1: float = s * (Plan.BODY_PIER_T + Plan.BODY_PIER_W * 0.5)
		_box(minf(p0, p1), maxf(p0, p1), bd - Plan.BODY_PIER_OUT, bd, WALL_H)
		var v0: float = s * Plan.VITRINE_X0
		var v1: float = s * Plan.VITRINE_X1
		_box(minf(v0, v1) - 0.5, maxf(v0, v1) + 0.5, Plan.VITRINE_D0 - 0.5, bd, WALL_H)
		var q0: float = s * float(Plan.PLANTER[0])
		var q1: float = s * float(Plan.PLANTER[1])
		_box(minf(q0, q1) - 0.15, maxf(q0, q1) + 0.15, float(Plan.PLANTER[2]) - 0.15, float(Plan.PLANTER[3]) + 0.15, Plan.HEDGE_H)
		# (pass 5) the door vitrines on the old lamp spots
		var lx: float = s * Plan.LAMP_X
		_box(lx - Plan.CASE_HW - 0.1, lx + Plan.CASE_HW + 0.1, Plan.LAMP_D - Plan.CASE_HD - 0.1, Plan.LAMP_D + Plan.CASE_HD + 0.1, WALL_H)
	# (pass-5 gate fix round 1) the marker bollards beside the landing (door.gd)
	for s in [-1.0, 1.0]:
		for bd2 in Plan.BOLLARD_D:
			var bx: float = s * Plan.BOLLARD_X
			var bh := Plan.BOLLARD_W * 0.5
			_box(bx - bh, bx + bh, float(bd2) - bh, float(bd2) + bh, Plan.BOLLARD_H + 0.3)
	# (pass 5) the sale easel on the threshold
	var ex: float = Plan.EASEL[0]
	var ed: float = Plan.EASEL[1]
	_box(ex - Plan.EASEL_W * 0.5, ex + Plan.EASEL_W * 0.5, ed - 0.2, ed + 0.8, 2.6)


## A floor box (x0..x1, d0..d1), its top at Y.
func _floor(x0: float, x1: float, d0: float, d1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y - FLOOR_T * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["floor", c, s, Basis.IDENTITY])


## An axis blocker (x0..x1, d0..d1) from a little under Y up hh m.
func _box(x0: float, x1: float, d0: float, d1: float, hh: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, Y + (hh - 0.1) * 0.5, -(d0 + d1) * 0.5)
	var s := Vector3(absf(x1 - x0), hh + 0.1, absf(d1 - d0))
	b.solid_box(c, s)
	_shown.append(["wall", c, s, Basis.IDENTITY])


## A blocker along the plan segment a -> c ((x, d)), centred on it, thick t, stretched t / 2 past
## both ends so runs meeting at a corner close it (as station/regions/nav.gd).
func _seg(a: Vector2, c2: Vector2, hh: float, t: float) -> void:
	var pa := Vector3(a.x, 0.0, -a.y)
	var pc := Vector3(c2.x, 0.0, -c2.y)
	var v := pc - pa
	var l := v.length()
	if l < 1e-4:
		return
	var f := v / l
	var side := Vector3.UP.cross(f).normalized()
	var m := (pa + pc) * 0.5
	var c := Vector3(m.x, Y + (hh - 0.1) * 0.5, m.z)
	var s := Vector3(t, hh + 0.1, l + t)
	var basis := Basis(side, Vector3.UP, f)
	b.solid_box(c, s, basis)
	_shown.append(["wall", c, s, basis])


func _draw_show() -> void:
	var vo: Vector3 = b.view_origin
	for bx in _shown:
		var c: Vector3 = bx[1]
		var s: Vector3 = bx[2] * 0.5
		var bs: Basis = bx[3]
		var corners: Array = []
		for k in 8:
			corners.append(c + bs * Vector3(s.x * (1 if k & 1 else -1), s.y * (1 if k & 2 else -1), s.z * (1 if k & 4 else -1)))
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
