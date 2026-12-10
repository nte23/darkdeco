extends RefCounted
## THE PLAZA, part "nav": the WALK COLLIDERS of the plaza (L2), the flight deck and its two necks
## (L4) and the two doorsteps the necks land on, for the open world's walking detective
## (openworld/walk/). Plain StaticBody3D boxes (collision layer 1, as openworld/lots/link/nav.gd)
## built under this region's node: in the open world that node sits under the building's node
## (openworld/lots/buildings/building.gd), so the colliders move and turn with the plaza and are
## rebuilt with it whenever the layer gap changes (heights from plaza/plan.gd, i.e. the layer
## stack). Nothing is drawn unless --nav-show is given; then floors show as translucent magenta
## tops, blockers as cyan boxes (as openworld/lots/link/nav.gd).
##
## L2 (plaza_y()): the podium's top (floor); blockers: its parapets, the garage's two arms (the
##   plaza-level hangar bay stays open to its back wall, the car in it blocked), the lift tower, the
##   basin (no wading), the lamps, benches, kiosk and clock post.
## L4 (deck_y()): floors: the deck's two arms, both necks, the casino's doorstep stub and the floor
##   inside its arch recess up to the doors (tower/plan.gd stub_rect(), ENTRY_BACK: the casino has no
##   colliders of its own) and VALMONT's doorstep (valmont/plan.gd doorstep(): x -22 .. 22, d -64 ..
##   -54 there; no colliders of its own either). Blockers: the deck's and necks' parapets, the lift
##   tower, the parked cars, the canopy posts, the necks' pylon lamps, the casino recess's sides and doors, VALMONT's gate newels, parapet
##   runs, side ends and glass doors.
## THE LIFT (openworld/lift/lift.gd, actor plaza/actors/lift.gd) carries the walker between the
##   square and the deck: the tower stays a blocker at both levels (its slot's gates are shut to the
##   walker; the ride moves him itself), its doors are reached on the square in front of the south
##   face and, at L4, on the small LANDING in front of the same face (floor here, its parapets in
##   Plan.deck_parapets(); the west arm's inner parapet opens onto it).
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Garage = preload("res://plaza/regions/garage.gd")    ## the canopy posts
const TowerPlan = preload("res://tower/plan.gd")     ## the casino's east entry (section EAST GRAND ENTRY)

const FLOOR_T := 1.0
const RAIL_H := 1.3
const WALL_H := 4.0
const SHOW_FLOOR := Color("#ff00ff66")
const SHOW_WALL := Color("#00ffff55")
## the neighbours' doorsteps, in this frame (plaza-local = world - (75, 105))
const CASINO_DX := -150.0                          ## casino-local x -> plaza-local x (D3 vs E3 centres)
const VALMONT_STEP := [-22.0, 22.0, 86.0, 96.0]    ## VALMONT-local doorstep(): d -64 .. -54
const VALMONT_GATE := 7.3                          ## the newels' inner faces (x)
const VALMONT_NEWEL := [9.5, 1.2]                  ## newels' outer x, their depth from the step's edge

var b
var Y := 244.0               ## the level the next _floor / _wall stands on
var _shown: Array = []       ## [kind, center, size]


func build(p_b) -> void:
	b = p_b
	_plaza()
	_deck()
	if OS.get_cmdline_user_args().has("--nav-show"):
		_draw_show()


func _plaza() -> void:
	Y = Plan.plaza_y()
	var h: float = Plan.HALF
	_floor(-h, h, -h, h)
	for r in Plan.plaza_parapets():
		_wall(r[0], r[1], r[2], r[3])
	# the garage's arms, closed except the plaza-level bay's mouth
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var bd: float = Plan.BAY_DEPTH
	var xi: float = float(w[1]) - bd
	var di: float = float(n[2]) + bd
	_wall(w[0], xi, w[2], w[3], WALL_H)
	_wall(xi, n[1], di, n[3], WALL_H)
	var cuts: Array = [float(w[2])]
	for bay in Plan.BAYS:
		if bay[0] == "w" and float(bay[3]) < 0.5:
			cuts.append(float(bay[1]))
			cuts.append(float(bay[2]))
			# the car parked in it (garage.gd: half seen, nose east)
			_wall(xi + bd * 0.45 - 4.3, xi + bd * 0.45 + 4.3, (float(bay[1]) + float(bay[2])) * 0.5 - 2.5 - 2.3,
				(float(bay[1]) + float(bay[2])) * 0.5 - 2.5 + 2.3)
	cuts.append(di)
	for i in range(0, cuts.size() - 1, 2):
		_wall(xi, w[1], cuts[i], cuts[i + 1], WALL_H)
	_wall(xi, n[1], n[2], di, WALL_H)
	var l: Array = Plan.LIFT
	_wall(l[0], l[1], l[2], l[3], WALL_H)
	# what stands on the square
	var bs: Array = Plan.BASIN
	_wall(bs[0], bs[1], bs[2], bs[3])
	for lp in Plan.LAMPS:
		_wall(float(lp[0]) - 0.5, float(lp[0]) + 0.5, float(lp[1]) - 0.5, float(lp[1]) + 0.5, WALL_H)
	var bh: float = Plan.BENCH_HALF
	for bn in Plan.BENCHES:
		if bn[2] == "x":
			_wall(float(bn[0]) - bh, float(bn[0]) + bh, float(bn[1]) - 0.3, float(bn[1]) + 0.3, 0.5)
		else:
			_wall(float(bn[0]) - 0.3, float(bn[0]) + 0.3, float(bn[1]) - bh, float(bn[1]) + bh, 0.5)
	var k: Array = Plan.KIOSK
	var ks: Array = Plan.KIOSK_SIZE
	_wall(float(k[0]) - float(ks[0]) * 0.5, float(k[0]) + float(ks[0]) * 0.5 + 0.45, float(k[1]) - float(ks[1]) * 0.5,
		float(k[1]) + float(ks[1]) * 0.5, WALL_H)
	var c: Array = Plan.CLOCK
	_wall(float(c[0]) - 1.0, float(c[0]) + 1.0, float(c[1]) - 1.0, float(c[1]) + 1.0, WALL_H)


func _deck() -> void:
	Y = Plan.deck_y()
	var t: float = Plan.PARAPET_T
	var nh: float = Plan.NECK_HALF
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	# ---- floors
	_floor(w[0], w[1], w[2], n[2])
	_floor(n[0], n[1], n[2], n[3])
	_floor(w[1], Plan.LANDING[0], Plan.LANDING[1], Plan.LIFT[2])     # the lift's upper landing
	_floor(Plan.NECK_W_X0, w[0], -nh, nh)
	_floor(-nh, nh, n[3], Plan.NECK_N_D1)
	var st: Rect2 = TowerPlan.stub_rect()
	var c_door: float = TowerPlan.ENTRY_BACK + 0.1 + CASINO_DX      # the casino's glass doors
	var c_face: float = st.position.x + CASINO_DX                    # its east face (the stub's root)
	var c_end: float = st.end.x + CASINO_DX                          # the stub's open east end
	var c_in: float = TowerPlan.STUB_HW - TowerPlan.STUB_PARAPET_T   # the parapets' inner faces
	_floor(c_door, c_end, -c_in, c_in)
	_floor(VALMONT_STEP[0], VALMONT_STEP[1], VALMONT_STEP[2], VALMONT_STEP[3])
	# ---- the deck's parapets, the lift tower, the parked cars
	for r in Plan.deck_parapets():
		_wall(r[0], r[1], r[2], r[3])
	var l: Array = Plan.LIFT
	_wall(l[0], l[1], l[2], l[3], WALL_H)
	for pc in Plan.PARKED:
		var along_x: bool = absf(sin(deg_to_rad(float(pc[2])))) > 0.5
		var hl: float = Plan.CAR_LEN * 0.5 + 0.1
		var hw: float = Plan.CAR_HALF_W + 2.0
		var ex: float = hl if along_x else hw
		var ed: float = hw if along_x else hl
		_wall(float(pc[0]) - ex, float(pc[0]) + ex, float(pc[1]) - ed, float(pc[1]) + ed, 3.0)
	for nl in Plan.NECK_LAMPS:
		_wall(float(nl[0]) - 0.8, float(nl[0]) + 0.8, float(nl[1]) - 0.8, float(nl[1]) + 0.8, WALL_H)
	for cn in Plan.CANOPY:
		for q: Vector2 in Garage._canopy_posts(cn):
			_wall(q.x - 0.25, q.x + 0.25, q.y - 0.25, q.y + 0.25, WALL_H)
	# ---- the necks' parapets (= plaza/bridge.gd), on over the stub's parapets (from x 59.3
	# casino-local); inside the casino's arch recess the walk is closed on the same lines up to
	# the doors, and a wall stands at the doors
	for s in [-1.0, 1.0]:
		var c0: float = minf(s * (nh - t), s * nh)
		var c1: float = maxf(s * (nh - t), s * nh)
		_wall(c_face - TowerPlan.STUB_PARAPET_T, float(w[0]) + t, c0, c1)
		_wall(c0, c1, float(n[3]) - t, Plan.NECK_N_D1)
		_wall(c_door, c_face - TowerPlan.STUB_PARAPET_T, c0, c1, WALL_H)
	_wall(c_door - 0.6, c_door, -nh, nh, WALL_H)
	# ---- VALMONT's doorstep: gate newels, parapet runs, the open side ends, the glass doors
	var d0: float = VALMONT_STEP[2]
	var d1: float = VALMONT_STEP[3]
	for s in [-1.0, 1.0]:
		var n0: float = minf(s * VALMONT_GATE, s * float(VALMONT_NEWEL[0]))
		var n1: float = maxf(s * VALMONT_GATE, s * float(VALMONT_NEWEL[0]))
		_wall(n0, n1, d0, d0 + float(VALMONT_NEWEL[1]), 1.6)
		var r0: float = minf(s * float(VALMONT_NEWEL[0]), s * 22.0)
		var r1: float = maxf(s * float(VALMONT_NEWEL[0]), s * 22.0)
		_wall(r0, r1, d0, d0 + Plan.PARAPET_T)
		var e0: float = minf(s * 21.4, s * 22.0)
		var e1: float = maxf(s * 21.4, s * 22.0)
		_wall(e0, e1, d0, d1)
	_wall(VALMONT_STEP[0], VALMONT_STEP[1], d1, d1 + 0.6, WALL_H)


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
