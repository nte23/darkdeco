extends RefCounted
## Part "hall" of THE COURIER (scene "press"): ground_y() .. body_y0(), all four faces.
## Owner: the hall agent. Plan: press/plan.gd (HALF_ROOT, HALF_HALL, HALL_WIN_H, DOCK_*).
##
## FORM (x east, d north, world z = -d, y up; faces 0 north, 1 south = FRONT, 2 east, 3 west;
## in a face frame t runs along the face, o out from the axis):
##   root   ground .. L1: a plain core at HALF_ROOT on a stepped, chamfered foot; the hall's piers
##          run down it as buttresses and four square corner pylons run from the foot to the hall's
##          cornice; three big plain pipes with collars (west x2, north x1). Almost no light.
##   course a heavy string course L1 - 8 .. L1 wraps the whole building: the hall stands on it.
##   hall   L1 .. body_y0(): per face four GIANT windows (HALL_WIN_H tall, sill at L1 + 12) between
##          three inner piers and the corner pylons; glass recessed GLASS_IN behind the wall plane,
##          a grid of flat dark mullions near the wall plane, and between them, as flat silhouettes
##          against the glow, the printing hall: three rotary press units (frames and stacked
##          cylinders), a catwalk, the paper web on rollers, a gantry crane with a hanging reel
##          (near layer, near black) and the hall's columns, back presses and roof truss (far
##          layer, warm brown). Above: a plain attic with three deco speed lines, a cornice, and a
##          setback tier (half width TIER) whose flat roof at body_y0() carries the body.
##   dock   on the EAST face at dock_y(): a deck DOCK_W x DOCK_OUT on four heavy steel brackets;
##          three roller-shutter doors (two open, lit, paper bundles inside), a hatch with a
##          conveyor chute down to the deck, stacks of paper bundles, caged lamps (three on the
##          wall, two on the rail ends), rails from the walkable edge (sides and outer corners
##          closed, the middle of the outer edge open). Figures: press/actors/hall_people.gd.
## LIGHT is painted: the windows throw a warm falloff onto the reveals, pier sides, sills, the
## soffits and the wall below; thin rims on the pier and pylon edges (warm beside a window, light
## teal elsewhere); the dock lamps make pools on the deck and warm the wall, doors and bundles;
## the figures' shadows lie in the pools. No engine lights, no fog (tower/look_params.gd).

const Plan = preload("res://press/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

# ---- form -----------------------------------------------------------------------------------
const PYLON_IN := 47.0        ## inner edge of the corner pylons (t and o)
const PIER_W := 6.0           ## inner piers
const WIN_W := 11.0           ## the great windows: three per face, this wide
const WIN_T := [-26.0, 0.0, 26.0]
const STEP_IN := 1.6          ## the stepped head: two steps, each this far in and STEP_H high
const STEP_H := 3.8
const PIER_OUT := 1.2         ## the broad piers and the base band stand this far in front of W
const ROOT_T := [-39.0, -13.0, 13.0, 39.0]   ## root buttresses, under the broad piers
const PROUD_P := 2.5          ## pier and pylon fronts in front of the wall plane
const GLASS_IN := 2.2         ## the glass plane behind the wall plane
const MULL_IN := 0.45         ## the mullion grid's plane behind the wall plane
const SILL_UP := 12.0         ## window sill above L1
const COURSE_H := 8.0         ## the string course under the hall
const COURSE_OUT := 3.5       ## its front in front of the wall plane
const CORNICE_DOWN := 16.0    ## cornice bottom below body_y0()
const CORNICE_H := 3.0
const CORNICE_OUT := 1.5
const TIER := 53.0            ## the setback tier's half width (>= HALF_BODY_A + PROUD)
const PIER_TOP_DOWN := 20.0   ## inner piers end this far below body_y0() (stepped heads)
const BUTTRESS_OUT := 2.5     ## root buttresses in front of the root wall
const FOOT := [[66.0, 50.0, 4.0], [62.0, 120.0, 2.5]]   ## [half width, top above ground, chamfer]

# ---- colours (no fog: on screen) -------------------------------------------------------------
var WALL_HI: Color = Plan.WALL.lightened(0.07)
var WALL_X_HI: Color = Plan.WALL_X.lightened(0.07)
var PIER_HI: Color = Plan.PIER.lightened(0.06)
var PIER_X_HI: Color = Plan.PIER.lightened(0.1)
var EDGE := Color("#3d535c")
var TOP: Color = Plan.DEEP
var UNDER: Color = Plan.DEEP.darkened(0.15)
const WARM_SURF := Color("#c47d43")
const MULLION := Color("#121a1e")
const WARM_GREY := Color("#8f7b68")
var LINE: Color = Plan.WALL.lightened(0.16)

# dock palette
const DECK := Color("#27353a")
const POOL_MID := Color("#6e4c2b")
const POOL_HOT := Color("#e69a42")
const STEEL := Color("#0e181b")
const STEEL_SIDE := Color("#0b1417")
const FASCIA := Color("#152328")
const LIP := Color("#2a3a40")
const RAIL := Color("#0d1518")
const SHADE := Color("#1b1f1e")
const BULB := Color("#ffd28e")
const GLOW := Color("#f0a050")
const DOOR_LO := Color("#eda44c")
const DOOR_HI := Color("#b8692c")
const INSIDE := Color("#6c4224")
const SHUTTER := Color("#22303a")
const SHUTTER_LIT := Color("#8a5c34")
const SLAT := Color("#16222a")
const PAPER := Color("#4a4a45")
const PAPER_LIT := Color("#cfa774")
const TWINE := Color("#2a2219")
const PALLET := Color("#1d1a15")
const SHADOW := Color("#2a1e12")
const PIPE_DARK := Color("#0b1417")
const PIPE_LIT := Color("#22323a")

# ---- dock layout (d = north, dock frame o out from the east wall plane) ----------------------
const DOORS := [[-16.0, true], [8.0, true], [16.0, false]]   ## [d centre, open]
const DOOR_W := 5.0
const DOOR_H := 6.2
const HATCH_D := -8.0
const LAMP_DS := [-16.0, -8.0, 8.0]
const LAMP_Y := 7.9
const LAMP_O := 1.35
## The figures (press/actors/hall_people.gd): [o, d, yaw]. Their shadows are painted here.
const MEN := [[3.6, -14.4, 2.5], [7.6, 3.2, 1.25]]

var b
var gy := 0.0
var Y1 := 0.0
var Y3 := 0.0
var W := 0.0
var PO := 0.0
var PF := 0.0
var DE := 0.0
var GO := 0.0
var SILL := 0.0
var HEAD := 0.0
var BAYS: Array = []
var LAMPS: Array = []
var EXTRA: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	gy = Plan.ground_y()
	Y1 = Plan.dock_y()
	Y3 = Plan.body_y0()
	W = Plan.HALF_HALL
	PO = W + PROUD_P
	PF = W + PIER_OUT
	DE = PF
	GO = W - GLASS_IN
	SILL = Y1 + SILL_UP
	HEAD = SILL + Plan.HALL_WIN_H
	BAYS = _bays()
	LAMPS = []
	for dl in LAMP_DS:
		LAMPS.append(_dw(LAMP_O, dl, Y1 + LAMP_Y - 0.25))
	for v in [GO, W, PO, PF, PYLON_IN, PO + COURSE_OUT - PROUD_P, Plan.HALF_ROOT, TIER]:
		EXTRA.append(v)
		EXTRA.append(-v)
	for bb in BAYS:
		for v in [bb.x, bb.y]:
			EXTRA.append(v)
			EXTRA.append(-v)
	for pt in ROOT_T:
		for v in [pt - PIER_W * 0.5, pt + PIER_W * 0.5]:
			EXTRA.append(v)
			EXTRA.append(-v)
	_root()
	_hall()
	_dock()


# =============================================================================================
# face frames: along t, out o -> world (x, d)
# =============================================================================================

static func _xd(face: int, t: float, o: float) -> Vector2:
	match face:
		0: return Vector2(t, o)
		1: return Vector2(-t, -o)
		2: return Vector2(o, -t)
		_: return Vector2(-o, t)


static func _w3(face: int, t: float, o: float, y: float) -> Vector3:
	var p := _xd(face, t, o)
	return Vector3(p.x, y, -p.y)


static func _n3(face: int) -> Vector3:
	var o: Vector2 = [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)][face]
	return Vector3(o.x, 0.0, -o.y)


static func _t3(face: int) -> Vector3:
	return _w3(face, 1.0, 0.0, 0.0) - _w3(face, 0.0, 0.0, 0.0)


## (face, t, o) of a world point: the face whose outward axis it lies furthest along.
static func _fto(p: Vector3) -> Array:
	var x := p.x
	var d := -p.z
	var c := [[0, x, d], [1, -x, -d], [2, -d, x], [3, d, -x]]
	var best: Array = c[0]
	for e in c:
		if float(e[2]) > float(best[2]):
			best = e
	return best


func _bays() -> Array:
	var r: Array = []
	for tc in WIN_T:
		r.append(Vector2(tc - WIN_W * 0.5, tc + WIN_W * 0.5))
	return r


# =============================================================================================
# subdivided geometry (vertex-colour gradients need vertices)
# =============================================================================================

func _cuts(a: float, c: float, step: float, extra: Array = []) -> Array:
	var r := [a, c]
	var k := floorf(a / step) + 1.0
	while k * step < c - 0.01:
		r.append(k * step)
		k += 1.0
	for e in extra:
		if e > a + 0.01 and e < c - 0.01:
			r.append(e)
	r.sort()
	var out := [r[0]]
	for v in r:
		if v - float(out[out.size() - 1]) > 0.02:
			out.append(v)
	if absf(float(out[out.size() - 1]) - c) > 0.001:
		out[out.size() - 1] = c
	return out


func _ycuts(a: float, c: float, step: float) -> Array:
	return _cuts(a, c, step, [SILL, HEAD, HEAD - STEP_H, HEAD - STEP_H * 2.0, Y1, Y1 + 2.0, Y1 + 6.0, SILL - 4.0, HEAD + 4.0, HEAD + 8.0, Y1 + LAMP_Y + 2.0])


## Closed axis-aligned box x0..x1, y0..y1, d0..d1 (world), every face cut into cells of about
## `step` metres (plus the hall's key lines), so painted light and ramps have vertices.
func _sbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, step := 6.0, top := true, bottom := false) -> void:
	var xs := _cuts(x0, x1, step, EXTRA)
	var ds := _cuts(d0, d1, step, EXTRA)
	var ys := _ycuts(y0, y1, step)
	_grid(func(u, v): return Vector3(u, v, -d1), xs, ys, sh, Kit.N_NORTH)
	_grid(func(u, v): return Vector3(u, v, -d0), xs, ys, sh, Kit.N_SOUTH)
	_grid(func(u, v): return Vector3(x1, v, -u), ds, ys, sh, Kit.N_EAST)
	_grid(func(u, v): return Vector3(x0, v, -u), ds, ys, sh, Kit.N_WEST)
	if top:
		_grid(func(u, v): return Vector3(u, y1, -v), xs, ds, sh, Kit.N_UP)
	if bottom:
		_grid(func(u, v): return Vector3(u, y0, -v), xs, ds, sh, Kit.N_DOWN)


func _grid(f: Callable, us: Array, vs: Array, sh, n: Vector3) -> void:
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.quad(f.call(us[i], vs[j]), f.call(us[i + 1], vs[j]), f.call(us[i + 1], vs[j + 1]), f.call(us[i], vs[j + 1]), sh, n)


## A box given in a face frame (t0..t1, o0..o1, y0..y1).
func _fbox(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh, step := 6.0, top := true, bottom := false) -> void:
	var a := _xd(face, t0, o0)
	var c := _xd(face, t1, o1)
	_sbox(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), sh, step, top, bottom)


## A flat strip on a face plane o (t0..t1, y0..y1), cut every `step` m in y.
func _fstrip(face: int, t0: float, t1: float, o: float, y0: float, y1: float, sh, step := 6.0) -> void:
	var ys := _ycuts(y0, y1, step)
	_grid(func(u, v): return _w3(face, u, o, v), [t0, t1], ys, sh, _n3(face))


# =============================================================================================
# colour
# =============================================================================================

func _ramp(y: float, hi: Color) -> Color:
	var lo := hi.lerp(Plan.DEEP, 0.62)
	var mid := hi.darkened(0.1)
	if y < Y1:
		return lo.lerp(mid, pow(clampf((y - gy) / (Y1 - gy), 0.0, 1.0), 0.8))
	return mid.lerp(hi, clampf((y - Y1) / (Y3 - Y1), 0.0, 1.0))


## PUBLIC for the foot kit (foot/foot.gd, press/regions/foot_shared.gd): the hall's unlit stone ramp
## at height y for colour `hi`, without building the hall: the same as _ramp() once build() has run
## (its frame gy, Y1, Y3 is taken from the plan here).
static func stone_ramp(y: float, hi: Color) -> Color:
	var g0 := Plan.ground_y()
	var y1 := Plan.dock_y()
	var y3 := Plan.body_y0()
	var lo := hi.lerp(Plan.DEEP, 0.62)
	var mid := hi.darkened(0.1)
	if y < y1:
		return lo.lerp(mid, pow(clampf((y - g0) / (y1 - g0), 0.0, 1.0), 0.8))
	return mid.lerp(hi, clampf((y - y1) / (y3 - y1), 0.0, 1.0))


## PUBLIC for the foot kit: the foot's stone against the hall: the hall's ramp on the foot's palette
## colour, a step lighter as the hall's own WALL_HI / PIER_HI (Callable(base, p, n) -> Color).
static func foot_stone(base: Color, p: Vector3, _n: Vector3) -> Color:
	return stone_ramp(p.y, base.lightened(0.07))


## PUBLIC for the foot kit: the heights where the hall's ramp bends (a foot's faces are cut there).
static func stone_cuts() -> Array:
	return [Plan.ground_y(), Plan.dock_y() - COURSE_H, Plan.dock_y(), Plan.body_y0()]


## Painted window light (0..1) at a point of the hall's stone with normal n.
func _win_k(p: Vector3, n: Vector3) -> float:
	if p.y < Y1 - COURSE_H - 0.5 or p.y > HEAD + 9.0:
		return 0.0
	var fto := _fto(p)
	var f: int = fto[0]
	var t: float = fto[1]
	var o: float = fto[2]
	if o < GO - 0.3 or o > PO + COURSE_OUT + 0.3:
		return 0.0
	var dt := 1e9
	var bay := Vector2.ZERO
	for bb in BAYS:
		var e := maxf(maxf(bb.x - t, t - bb.y), 0.0)
		if e < dt:
			dt = e
			bay = bb
	var y := p.y
	var yk := 0.0
	if y >= SILL and y <= HEAD:
		yk = 1.0 - 0.4 * (y - SILL) / (HEAD - SILL)
	elif y < SILL:
		yk = pow(clampf(1.0 - (SILL - y) / 11.0, 0.0, 1.0), 1.6) * 0.9
	else:
		yk = clampf(1.0 - (y - HEAD) / 8.0, 0.0, 1.0) * 0.6
	var nf := _n3(f)
	var nd := n.dot(nf)
	var edge := clampf(minf(t - bay.x, bay.y - t) / 4.0, 0.0, 1.0)
	if n.y > 0.5:
		if dt < 0.05 and absf(y - SILL) < 0.05:
			return (0.98 - 0.45 * clampf((o - GO) / (PF - GO), 0.0, 1.0)) * lerpf(0.6, 1.0, edge)
		if dt < 0.05 and absf(y - Y1) < 0.1:
			return 0.5 * edge
		return 0.0
	if n.y < -0.5:
		if dt < 0.05 and y > HEAD - STEP_H * 2.0 - 0.05 and y < HEAD + 0.05:
			return 0.6 * (1.0 - 0.6 * clampf((o - GO) / (W - GO), 0.0, 1.0))
		return 0.0
	if absf(nd) < 0.5:
		var tdir := n.dot(_t3(f))
		var bc := (bay.x + bay.y) * 0.5
		if dt < 0.3 and signf(bc - t) == signf(tdir):
			var ok := clampf((o - GO) / (PF - GO), 0.0, 1.0)
			return yk * lerpf(1.0, 0.4, ok)
		return 0.0
	if nd > 0.5 and o < PF + 0.2 and dt < 0.05:
		return yk * 0.6 * edge
	return 0.0


## Painted light of the dock lamps (0..1) at p with normal n (only near the east face's dock).
func _lamp_k(p: Vector3, n: Vector3) -> float:
	if p.x < W - 4.0 or p.y > Y1 + 16.0 or p.y < Y1 - 6.0 or absf(p.z) > Plan.DOCK_W * 0.5 + 6.0:
		return 0.0
	var k := 0.0
	for L in LAMPS:
		var v: Vector3 = L - p
		var dist := v.length()
		var r := 9.0 if p.y < L.y else 5.0
		var q := clampf(1.0 - dist / r, 0.0, 1.0)
		q = q * q * (3.0 - 2.0 * q)
		var face := clampf(n.dot(v / maxf(dist, 0.01)), 0.0, 1.0)
		k += q * lerpf(0.5, 1.0, face)
	return clampf(k, 0.0, 1.0)


func stone(p: Vector3, n: Vector3) -> Color:
	var c: Color
	if n.y > 0.5:
		c = TOP
	elif n.y < -0.5:
		c = UNDER
	else:
		c = _ramp(p.y, WALL_X_HI if absf(n.x) > absf(n.z) else WALL_HI)
	var k := maxf(_win_k(p, n), _lamp_k(p, n) * 0.85)
	if k > 0.0:
		c = c.lerp(WARM_SURF, k * 0.9)
	return c


## Pier, pylon and buttress fronts: a step lighter than the wall; sides as stone.
func pier_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return stone(p, n)
	var fto := _fto(p)
	var nf := _n3(fto[0])
	if n.dot(nf) > 0.5:
		var c := _ramp(p.y, PIER_X_HI if absf(n.x) > absf(n.z) else PIER_HI)
		var k := maxf(_win_k(p, n), _lamp_k(p, n) * 0.85)
		return c.lerp(WARM_SURF, k) if k > 0.0 else c
	return stone(p, n)


## Rims on the pier and pylon edges: light teal, warm where they border a lit window.
func rim_col(p: Vector3, n: Vector3) -> Color:
	var c := _ramp(p.y, EDGE)
	var fto := _fto(p)
	var t: float = fto[1]
	var dt := 1e9
	for bb in BAYS:
		dt = minf(dt, maxf(maxf(bb.x - t, t - bb.y), 0.0))
	if dt < 0.8:
		var y := p.y
		var yk := 0.0
		if y >= SILL and y <= HEAD:
			yk = 1.0 - 0.35 * (y - SILL) / (HEAD - SILL)
		elif y < SILL:
			yk = clampf(1.0 - (SILL - y) / 6.0, 0.0, 1.0) * 0.8
		else:
			yk = clampf(1.0 - (y - HEAD) / 6.0, 0.0, 1.0) * 0.8
		c = c.lerp(WARM_SURF.lightened(0.1), yk * 0.85)
	var k := _lamp_k(p, n)
	if k > 0.0:
		c = c.lerp(WARM_SURF, k * 0.8)
	return c


func pipe_col(_p: Vector3, n: Vector3) -> Color:
	if n.y > 0.8:
		return TOP
	var k := n.dot(Vector3(-0.55, 0.25, 0.8).normalized())
	return PIPE_LIT if k > 0.55 else (PIPE_DARK.lerp(PIPE_LIT, 0.4) if k > 0.1 else PIPE_DARK)


# =============================================================================================
# the root: foot, core, buttresses, pylons, string course, pipes
# =============================================================================================

func _root() -> void:
	var sh := Callable(self, "stone")
	var hr := Plan.HALF_ROOT
	_sbox(-hr, hr, gy, Y1 - COURSE_H, -hr, hr, sh, 15.0, false, true)
	for f in FOOT:
		_foot(f[0], gy, gy + float(f[1]), f[2])
	# buttresses: the hall's inner piers continued down to the foot
	for face in 4:
		for pt in ROOT_T:
			_fbox(face, pt - PIER_W * 0.5, pt + PIER_W * 0.5, hr - 1.0, hr + BUTTRESS_OUT, gy, Y1 - COURSE_H, Callable(self, "pier_col"), 15.0, false)
			for s in [-1.0, 1.0]:
				var te: float = pt + s * PIER_W * 0.5
				_fstrip(face, minf(te, te - s * 0.55), maxf(te, te - s * 0.55), hr + BUTTRESS_OUT + 0.04, gy + 120.0, Y1 - COURSE_H, Callable(self, "rim_col"), 15.0)
	# the corner pylons, foot to cornice, with stepped heads
	var ytop := Y3 - CORNICE_DOWN
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_pylon(sx, sd, ytop)
	# the string course under the hall (its top just below L1 so the dock deck does not z-fight)
	var co := W + COURSE_OUT
	_sbox(-co, co, Y1 - COURSE_H, Y1 - 0.03, -co, co, sh, 6.0, true, true)
	# a thin lighter lip at the course's top edge
	for face in 4:
		_fstrip(face, -co, co, co + 0.03, Y1 - 0.9, Y1 - 0.03, Callable(self, "rim_col"), 6.0)
	_root_slits()
	# pipes: [face, t, radius, top y (bends into the wall)]
	for pp in [[3, -26.0, 2.0, Y1 - 46.0], [3, 26.0, 1.5, Y1 - 118.0], [0, -2.0, 2.0, Y1 - 74.0]]:
		_pipe(pp[0], pp[1], pp[2], pp[3])


## A very few dim service slits high in the root (pairs, off-centre in the bays): almost no light.
func _root_slits() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var o := Plan.HALF_ROOT + 0.05
	for face in 4:
		for bb in BAYS:
			if rng.randf() > 0.45:
				continue
			var t0: float = bb.x + rng.randf_range(2.0, 12.0)
			var y1 := Y1 - COURSE_H - rng.randf_range(6.0, 60.0)
			var h := rng.randf_range(6.0, 16.0)
			var cnt := 1 if rng.randf() < 0.5 else 2
			for j in cnt:
				var ta := t0 + j * 2.0
				var bl := _w3(face, ta, o, y1 - h)
				var br := _w3(face, ta + 1.1, o, y1 - h)
				b.view_origin = bl + _n3(face) * 1000.0
				b.window(bl, br, br + Vector3(0, h, 0), bl + Vector3(0, h, 0), {"color": WARM_GREY, "cols": 1,
					"rows": maxi(1, int(h / 4.0)), "bar": 0.03, "intensity": rng.randf_range(0.45, 0.75),
					"bottom_boost": 0.2, "top_dim": 0.2, "mullion": 0.2, "fog": 0.0})


func _pylon(sx: float, sd: float, ytop: float) -> void:
	var a := PYLON_IN
	var c := PO
	var sh := Callable(self, "pier_col")
	_sbox(minf(sx * a, sx * c), maxf(sx * a, sx * c), gy + 20.0, ytop, minf(sd * a, sd * c), maxf(sd * a, sd * c), sh, 8.0, true)
	var steps := [[a + 1.5, c - 1.5, ytop, ytop + 5.0], [a + 3.5, c - 3.5, ytop + 5.0, ytop + 9.0]]
	for st in steps:
		_sbox(minf(sx * st[0], sx * st[1]), maxf(sx * st[0], sx * st[1]), st[2], st[3], minf(sd * st[0], sd * st[1]), maxf(sd * st[0], sd * st[1]), sh, 4.0, true)
	# rims: the outer corner on both faces (light teal), the inner edge (warm beside the window)
	var fx := 2 if sx > 0 else 3
	var fd := 0 if sd > 0 else 1
	for face in [fx, fd]:
		var tc: float = _tof(face, sx, sd)   # +1 or -1: the pylon's side along t of this face
		var outer_t := tc * c
		var inner_t := tc * a
		_fstrip(face, minf(outer_t, outer_t - tc * 0.6), maxf(outer_t, outer_t - tc * 0.6), c + 0.04, gy + 120.0, ytop, Callable(self, "rim_col"), 8.0)
		_fstrip(face, minf(inner_t, inner_t + tc * 0.6), maxf(inner_t, inner_t + tc * 0.6), c + 0.04, Y1, ytop, Callable(self, "rim_col"), 6.0)


## Sign of t of the corner (sx, sd) seen in the frame of `face`.
static func _tof(face: int, sx: float, sd: float) -> float:
	match face:
		0: return sx
		1: return -sx
		2: return -sd
		_: return sd


## A plinth: half width hw from y0 to y1, its top edge chamfered back c; closed below.
func _foot(hw: float, y0: float, y1: float, c: float) -> void:
	var sh := Callable(self, "stone")
	_sbox(-hw, hw, y0, y1 - c, -hw, hw, sh, 15.0, false, true)
	var hi := hw - c
	var yc := y1 - c
	var lo_r := [Vector3(-hw, yc, hw), Vector3(hw, yc, hw), Vector3(hw, yc, -hw), Vector3(-hw, yc, -hw)]
	var hi_r := [Vector3(-hi, y1, hi), Vector3(hi, y1, hi), Vector3(hi, y1, -hi), Vector3(-hi, y1, -hi)]
	for i in 4:
		var j := (i + 1) % 4
		var mid: Vector3 = (lo_r[i] + lo_r[j]) * 0.5
		var n := Vector3(signf(mid.x) if absf(mid.x) > 1.0 else 0.0, 1.0, signf(mid.z) if absf(mid.z) > 1.0 else 0.0).normalized()
		b.quad(lo_r[i], lo_r[j], hi_r[j], hi_r[i], TOP, n)
	b.quad(hi_r[0], hi_r[1], hi_r[2], hi_r[3], TOP, Kit.N_UP)


## A big plain pipe in front of the root wall of `face` at t: from the foot up, a quarter bend
## of radius 3 r back into the wall at `top`. Collars every ~30 m.
func _pipe(face: int, t: float, r: float, top: float) -> void:
	var o0 := Plan.HALF_ROOT
	var oc := o0 + r + 0.4
	var y0 := gy + float(FOOT[1][1]) - 1.0
	var bend := r * 2.2
	var ys := top - bend
	var path: Array = [Vector2(oc, y0), Vector2(oc, ys)]
	for k in range(1, 7):
		var a := PI * 0.5 * float(k) / 6.0
		path.append(Vector2(oc - bend + bend * cos(a), ys + bend * sin(a)))
	path.append(Vector2(o0 - 1.0, top))
	_tube(face, t, path, r)
	var y := y0 + 14.0
	while y < ys - 4.0:
		_tube(face, t, [Vector2(oc, y), Vector2(oc, y + r * 0.7)], r + 0.35)
		y += 30.0
	_tube(face, t, [Vector2(oc, ys - 2.0), Vector2(oc, ys - 2.0 + r * 0.7)], r + 0.35)


func _tube(face: int, t: float, path: Array, r: float) -> void:
	var w: Array = []
	for p in path:
		w.append(_w3(face, t, p.x, p.y))
	_tube_w(w, r, _t3(face), Callable(self, "pipe_col"))


func _tube_w(path: Array, r: float, side: Vector3, sh, sides := 12) -> void:
	var rings: Array = []
	var n := path.size()
	for i in n:
		var c: Vector3 = path[i]
		var tan3: Vector3
		if i == 0:
			tan3 = path[1] - path[0]
		elif i == n - 1:
			tan3 = path[n - 1] - path[n - 2]
		else:
			tan3 = path[i + 1] - path[i - 1]
		tan3 = tan3.normalized()
		var q := tan3.cross(side).normalized()
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * float(s) / sides
			ring.append(c + (side * cos(a) + q * sin(a)) * r)
		rings.append([ring, c])
	for i in n - 1:
		var ra: PackedVector3Array = rings[i][0]
		var rb: PackedVector3Array = rings[i + 1][0]
		var ca: Vector3 = rings[i][1]
		var cb: Vector3 = rings[i + 1][1]
		var tg := (cb - ca).normalized()
		for s in sides:
			var s2 := (s + 1) % sides
			var mid := (ra[s] + ra[s2] + rb[s] + rb[s2]) * 0.25
			var nrm := mid - (ca + cb) * 0.5
			nrm = (nrm - tg * nrm.dot(tg)).normalized()
			b.quad(ra[s], ra[s2], rb[s2], rb[s], sh, nrm)
	var first: Array = rings[0]
	var last: Array = rings[n - 1]
	b.poly(first[0], sh, ((first[1] as Vector3) - (rings[1][1] as Vector3)).normalized())
	b.poly(last[0], sh, ((last[1] as Vector3) - (rings[n - 2][1] as Vector3)).normalized())


# =============================================================================================
# the printing hall
# =============================================================================================

func _hall() -> void:
	var sh := Callable(self, "stone")
	var ps := Callable(self, "pier_col")
	var yc0 := Y3 - CORNICE_DOWN
	var yc1 := yc0 + CORNICE_H
	var ytop := Y3 - PIER_TOP_DOWN
	# the core behind the glass, up into the setback tier
	_sbox(-GO + 0.1, GO - 0.1, Y1 - 1.0, yc1 - 0.5, -GO + 0.1, GO - 0.1, sh, 12.0, false)
	for face in 4:
		# the base band under the windows (one stone mass with the piers, front PF)
		var lo_step := 1.0 if face == 2 else 2.0
		_fbox(face, -PYLON_IN, PYLON_IN, GO - 0.2, PF, Y1 - 1.0, SILL, ps, lo_step, true)
		# the attic panel above the windows, recessed between the piers (wall plane W)
		_fbox(face, -PYLON_IN, PYLON_IN, GO - 0.2, W, HEAD, yc0, sh, 4.0, false, true)
		# the broad piers between the windows, sill .. under the cornice, stepped heads
		for seg in _pier_segs():
			var t0: float = seg.x
			var t1: float = seg.y
			_fbox(face, t0, t1, GO - 0.2, PF, SILL, ytop, ps, 4.0, true)
			_fbox(face, t0 + 1.2, t1 - 1.2, W - 0.5, PF - 0.5, ytop, ytop + 3.0, ps, 4.0, true)
			for s in [-1.0, 1.0]:
				var te: float = t0 if s < 0 else t1
				if absf(absf(te) - PYLON_IN) < 0.01:
					continue
				var ti: float = te - s * 0.6
				_fstrip(face, minf(te, ti), maxf(te, ti), PF + 0.04, SILL, ytop, Callable(self, "rim_col"), 6.0)
		_windows(face)
		_attic_lines(face, yc0)
	# cornice and the setback tier whose roof is the seam plane at body_y0()
	var cw := W + CORNICE_OUT
	_sbox(-cw, cw, yc0, yc1, -cw, cw, sh, 6.0, true, true)
	_sbox(-TIER, TIER, yc1 - 0.5, Y3, -TIER, TIER, sh, 6.0, true)


## The stone between the windows (t ranges), pylon to pylon.
func _pier_segs() -> Array:
	var r: Array = []
	var a := -PYLON_IN
	for bb in BAYS:
		r.append(Vector2(a, bb.x))
		a = bb.y
	r.append(Vector2(a, PYLON_IN))
	return r


## Three deco speed lines across the attic, between the pylons (the piers stand in front).
func _attic_lines(face: int, _yc0: float) -> void:
	var y := HEAD + 9.0
	for k in 3:
		var y0 := y + k * 2.6
		_fstrip(face, -PYLON_IN, PYLON_IN, W + 0.04, y0, y0 + 0.9, LINE, 50.0)


## The great windows: tall openings with a stepped head, clean warm glass (brightest low in the
## middle, deepening toward the head), two thin bars and one transom. Nothing behind the glass.
func _windows(face: int) -> void:
	var n3 := _n3(face)
	var og := GO + 0.05
	var h1 := HEAD - STEP_H * 2.0
	for bb in BAYS:
		var t0: float = bb.x
		var t1: float = bb.y
		# glass: the shaft and the two steps of the head, one continuous gradient
		var parts := [[t0, t1, SILL, h1], [t0 + STEP_IN, t1 - STEP_IN, h1, h1 + STEP_H], [t0 + STEP_IN * 2.0, t1 - STEP_IN * 2.0, h1 + STEP_H, HEAD]]
		for q in parts:
			var ya: float = q[2]
			var yb: float = q[3]
			var ka := _glass_k(ya)
			var kb := _glass_k(yb)
			var bl := _w3(face, q[0], og, ya)
			var br := _w3(face, q[1], og, ya)
			var up := Vector3(0, yb - ya, 0)
			b.view_origin = bl + n3 * 1000.0
			# window(): c = col * inten * mix(1 + bb, 1 - td, v): pick bb / td for ka .. kb
			b.window(bl, br, br + up, bl + up, {"color": Plan.LIT, "cols": 1, "rows": 1, "intensity": 1.0,
				"bottom_boost": ka - 1.0, "top_dim": 1.0 - kb, "mullion": 0.0, "fog": 0.0})
		# the fills round the stepped head (stone, flush with the attic)
		for s in [-1.0, 1.0]:
			for k in 2:
				var ta: float = (t0 if s < 0 else t1)
				var tb: float = ta - s * STEP_IN * float(k + 1)
				var y0 := h1 + STEP_H * float(k)
				_fbox(face, minf(ta, tb), maxf(ta, tb), GO - 0.2, W, y0, HEAD, Callable(self, "stone"), 2.0, false, true)
		# a hot heart low in the middle of the glass (additive, soft on all sides)
		var tm := (t0 + t1) * 0.5
		var hot := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.55)
		var off := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.0)
		var oh := GO + 0.12
		var ym := SILL + (h1 - SILL) * 0.22
		var yt := SILL + (h1 - SILL) * 0.62
		b.view_origin = _w3(face, tm, oh, ym) + n3 * 1000.0
		for sd in [[t0, tm], [tm, t1]]:
			var ca := off if sd[0] == t0 else hot
			var cb := hot if sd[0] == t0 else off
			var cfa := Color(ca, ca.a * 0.6)
			var cfb := Color(cb, cb.a * 0.6)
			b.glow_poly(PackedVector3Array([_w3(face, sd[0], oh, SILL), _w3(face, sd[1], oh, SILL), _w3(face, sd[1], oh, ym), _w3(face, sd[0], oh, ym)]),
				[cfa, cfb, cb, ca], 1.0, 0.0)
			b.glow_poly(PackedVector3Array([_w3(face, sd[0], oh, ym), _w3(face, sd[1], oh, ym), _w3(face, sd[1], oh, yt), _w3(face, sd[0], oh, yt)]),
				[ca, cb, Color(cb, 0.0), Color(ca, 0.0)], 1.0, 0.0)
		_mullions(face, t0, t1, h1)


## Glass brightness (window intensity factor) at height y: hot low, deeper at the head.
func _glass_k(y: float) -> float:
	var v := clampf((y - SILL) / (HEAD - SILL), 0.0, 1.0)
	return lerpf(1.45, 0.72, pow(v, 0.85))


func _mullions(face: int, t0: float, t1: float, h1: float) -> void:
	var om := W - MULL_IN
	var w := t1 - t0
	for i in range(1, 3):
		var t := t0 + w * float(i) / 3.0
		_fstrip(face, t - 0.18, t + 0.18, om, SILL, HEAD, MULLION, 100.0)
	var y := SILL + (h1 - SILL) * 0.7
	_fstrip(face, t0, t1, om + 0.01, y - 0.3, y + 0.3, MULLION, 100.0)


# =============================================================================================
# the loading dock (EAST face). Dock frame: o out from the wall plane W, d north, y up.
# =============================================================================================

func _dw(o: float, d: float, y: float) -> Vector3:
	return Vector3(DE + o, y, -d)


const NO := Vector3(1, 0, 0)
const NB := Vector3(-1, 0, 0)
const NN := Vector3(0, 0, -1)
const NS := Vector3(0, 0, 1)
const NU := Vector3(0, 1, 0)
const ND := Vector3(0, -1, 0)


func _sq(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, shade, n: Vector3, nu := 1, nv := 1) -> void:
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			b.quad(_bl(a, bb, c, d, u0, v0), _bl(a, bb, c, d, u1, v0), _bl(a, bb, c, d, u1, v1), _bl(a, bb, c, d, u0, v1), shade, n)


static func _bl(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, u: float, v: float) -> Vector3:
	return a.lerp(bb, u).lerp(d.lerp(c, u), v)


## Closed box in the dock frame; cols {"o","t","u","d","b"} (Color or Callable); sub = cells.
func _dbox(o0: float, o1: float, d0: float, d1: float, y0: float, y1: float, cols: Dictionary, sub := Vector2i(1, 1)) -> void:
	var f = cols.get("o", STEEL)
	var s = cols.get("t", f)
	var u = cols.get("u", s)
	var dn = cols.get("d", u)
	var nt := maxi(1, sub.x)
	var ny := maxi(1, sub.y)
	_sq(_dw(o1, d0, y0), _dw(o1, d1, y0), _dw(o1, d1, y1), _dw(o1, d0, y1), f, NO, nt, ny)
	_sq(_dw(o0, d1, y0), _dw(o1, d1, y0), _dw(o1, d1, y1), _dw(o0, d1, y1), s, NN, 1, ny)
	_sq(_dw(o0, d0, y0), _dw(o1, d0, y0), _dw(o1, d0, y1), _dw(o0, d0, y1), s, NS, 1, ny)
	_sq(_dw(o0, d0, y1), _dw(o1, d0, y1), _dw(o1, d1, y1), _dw(o0, d1, y1), u, NU, 1, nt)
	_sq(_dw(o0, d0, y0), _dw(o1, d0, y0), _dw(o1, d1, y0), _dw(o0, d1, y0), dn, ND)
	if cols.has("b") or o0 > 0.001:
		_sq(_dw(o0, d0, y0), _dw(o0, d1, y0), _dw(o0, d1, y1), _dw(o0, d0, y1), cols.get("b", s), NB)


func _lit(base: Color, lit: Color, gain := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return base.lerp(lit, clampf(_lamp_k(p, n) * gain + _door_k(p) * 0.6 * gain, 0.0, 1.0))


## The warm spill of the open doors onto the deck and what stands on it (0..1).
func _door_k(p: Vector3) -> float:
	var o := p.x - DE
	var d := -p.z
	if o < -0.5 or o > 8.0 or p.y > Y1 + 4.0:
		return 0.0
	var k := 0.0
	for dr in DOORS:
		if not dr[1]:
			continue
		var hw := DOOR_W * 0.5 + o * 0.35
		var e := absf(d - float(dr[0])) - hw
		var side := clampf(1.0 - e / 1.6, 0.0, 1.0)
		k = maxf(k, side * clampf(1.0 - o / 7.5, 0.0, 1.0))
	return k


## The wall lamps' pools on the deck: soft ellipses under each lamp, hottest near the wall.
func _deck_pool_k(p: Vector3) -> float:
	var o := p.x - DE
	var d := -p.z
	var k := 0.0
	for dl in LAMP_DS:
		var dx := (o - 2.2) / 6.5
		var dd := (d - float(dl)) / 5.2
		var q := clampf(1.0 - sqrt(dx * dx + dd * dd), 0.0, 1.0)
		k += q * (2.0 - q) * 0.95
	return clampf(k, 0.0, 1.0)


func _pool_col(p: Vector3, _n: Vector3) -> Color:
	var k := clampf(_deck_pool_k(p) + _door_k(p) * 0.7, 0.0, 1.0)
	# the rail-end lamps: small warm spills
	for s in [-1.0, 1.0]:
		var c := _dw(Plan.DOCK_OUT - 0.5, s * (Plan.DOCK_W * 0.5 - 4.6), Y1)
		k = maxf(k, clampf(1.0 - p.distance_to(c) / 2.4, 0.0, 1.0) * 0.55)
	if k < 0.5:
		return DECK.lerp(POOL_MID, k / 0.5)
	return POOL_MID.lerp(POOL_HOT, (k - 0.5) / 0.5)


func _steel(_p: Vector3, n: Vector3) -> Color:
	if absf(n.z) > 0.7:
		return STEEL
	if n.y < -0.5:
		return UNDER
	return STEEL_SIDE


func _dock() -> void:
	var Y := Y1
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	var slab := 1.2
	# the deck: top painted with the pools, fascia, lip, soffit, edge girder
	var nt := 40
	var no := 20
	for i in no:
		for j in nt:
			var o0 := out * float(i) / no
			var o1 := out * float(i + 1) / no
			var d0 := -hw + 2.0 * hw * float(j) / nt
			var d1 := -hw + 2.0 * hw * float(j + 1) / nt
			b.quad(_dw(o0, d0, Y), _dw(o1, d0, Y), _dw(o1, d1, Y), _dw(o0, d1, Y), Callable(self, "_pool_col"), NU)
	_sq(_dw(out, -hw, Y - slab), _dw(out, hw, Y - slab), _dw(out, hw, Y - 0.15), _dw(out, -hw, Y - 0.15), FASCIA, NO)
	_sq(_dw(out, -hw, Y - 0.15), _dw(out, hw, Y - 0.15), _dw(out, hw, Y), _dw(out, -hw, Y), LIP, NO)
	for s in [-1.0, 1.0]:
		var n := NN if s > 0 else NS
		var d: float = s * hw
		_sq(_dw(0.0, d, Y - slab), _dw(out, d, Y - slab), _dw(out, d, Y - 0.15), _dw(0.0, d, Y - 0.15), FASCIA, n)
		_sq(_dw(0.0, d, Y - 0.15), _dw(out, d, Y - 0.15), _dw(out, d, Y), _dw(0.0, d, Y), LIP, n)
	_sq(_dw(0.0, -hw, Y - slab), _dw(out, -hw, Y - slab), _dw(out, hw, Y - slab), _dw(0.0, hw, Y - slab), UNDER, ND)
	_dbox(out - 1.2, out - 0.1, -hw + 0.1, hw - 0.1, Y - slab - 1.3, Y - slab, {"o": FASCIA, "t": STEEL_SIDE, "d": UNDER, "u": UNDER, "b": STEEL_SIDE})
	_brackets(Y - slab - 1.3)
	_rails()
	_doors()
	_hatch_and_chute()
	_bundles()
	for i in LAMP_DS.size():
		_wall_lamp(LAMP_DS[i])
	_deck_lamps()
	_shadows()


func _brackets(yb: float) -> void:
	var out := Plan.DOCK_OUT
	var wall := Plan.HALF_ROOT - DE         # the root wall in the dock frame (negative)
	var course := W + COURSE_OUT - DE       # the string course front in the dock frame
	var ylo := yb - 15.0
	for dc in [-18.0, -7.0, 7.0, 18.0]:
		var reach := out - 0.6
		var yc := yb + 0.45
		_member(Vector2(course, yc), Vector2(reach, yc), dc, 1.0, 0.9)
		_member(Vector2(reach, yc), Vector2(wall + 0.3, ylo), dc, 1.0, 1.25)
		var o1 := reach * 0.62
		var s1 := lerpf(ylo, yc, (o1 - wall) / (reach - wall))
		_member(Vector2(o1, yc), Vector2(o1, s1), dc, 0.8, 0.7)
		_member(Vector2(course + 0.4, yc), Vector2(o1, s1), dc, 0.8, 0.7)
		# a steel strap plate on the root wall from the strut's foot up under the string course
		_dbox(wall - 0.3, wall + 0.55, dc - 0.9, dc + 0.9, ylo - 2.2, Y1 - COURSE_H + 0.2, {"o": STEEL, "t": STEEL_SIDE, "u": UNDER, "d": UNDER})
		_dbox(wall - 0.3, wall + 0.85, dc - 1.2, dc + 1.2, ylo - 2.2, ylo + 1.4, {"o": STEEL, "t": STEEL_SIDE, "u": UNDER, "d": UNDER})


func _member(a: Vector2, c: Vector2, dc: float, w: float, h: float) -> void:
	b.beam(_dw(a.x, dc, a.y), _dw(c.x, dc, c.y), w, h, Callable(self, "_steel"))


## Rails from the walkable edge: both side edges from the wall out, round the outer corners and
## a little way along the outer edge; the middle of the outer edge stays open (vehicles).
func _rails() -> void:
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	var i := 0.15
	var wrap := 4.6
	for s in [-1.0, 1.0]:
		var path := PackedVector3Array([_dw(0.0, s * (hw - i), Y1), _dw(out - i, s * (hw - i), Y1), _dw(out - i, s * (hw - wrap), Y1)])
		b.railing(path, RAIL, {"height": 1.1, "spacing": 2.0, "post_w": 0.12, "rail_w": 0.12, "rail_h": 0.1, "mid": true})
		b.post(_dw(out - i, s * (hw - wrap), Y1), 1.2, 0.2, RAIL)
		b.post(_dw(0.08, s * (hw - i), Y1), 1.2, 0.2, RAIL)


func _doors() -> void:
	var Y := Y1
	for dr in DOORS:
		var dc: float = dr[0]
		var hwd := DOOR_W * 0.5
		var fr := _lit(Color("#1a2329"), Color("#7a5232"), 1.1)
		# jambs, the shutter box, a sill plate
		for s in [-1.0, 1.0]:
			var a: float = dc + s * hwd
			var c: float = dc + s * (hwd + 0.7)
			_dbox(0.0, 0.55, minf(a, c), maxf(a, c), Y, Y + DOOR_H + 1.2, {"o": fr, "t": fr, "u": TOP}, Vector2i(1, 6))
		_dbox(0.0, 1.0, dc - hwd - 0.7, dc + hwd + 0.7, Y + DOOR_H, Y + DOOR_H + 1.2, {"o": fr, "t": fr, "u": TOP, "d": SLAT}, Vector2i(4, 1))
		if dr[1]:
			# open: the lit inside, hot low, with stacks of paper as darker warm blocks
			var leaf := func(p: Vector3, _n: Vector3) -> Color:
				return DOOR_LO.lerp(DOOR_HI, clampf((p.y - Y) / DOOR_H, 0.0, 1.0))
			_sq(_dw(0.03, dc - hwd, Y), _dw(0.03, dc + hwd, Y), _dw(0.03, dc + hwd, Y + DOOR_H), _dw(0.03, dc - hwd, Y + DOOR_H), leaf, NO, 1, 4)
			for st in [[-2.2, 2.6], [-0.9, 1.7], [1.4, 3.3]]:
				var a2: float = dc + float(st[0])
				_sq(_dw(0.06, a2, Y), _dw(0.06, a2 + 1.1, Y), _dw(0.06, a2 + 1.1, Y + float(st[1])), _dw(0.06, a2, Y + float(st[1])), INSIDE, NO)
			# the rolled-up shutter: a dark band under the box
			_dbox(0.0, 0.7, dc - hwd, dc + hwd, Y + DOOR_H - 0.7, Y + DOOR_H, {"o": SLAT, "t": SLAT, "u": SLAT, "d": SLAT})
			_halo(_dw(0.4, dc, Y + DOOR_H * 0.35), 4.5, GLOW, 0.25)
		else:
			# closed: slatted shutter, lit by the lamp light near the top only
			var shu := _lit(SHUTTER, SHUTTER_LIT, 1.0)
			_sq(_dw(0.12, dc - hwd, Y), _dw(0.12, dc + hwd, Y), _dw(0.12, dc + hwd, Y + DOOR_H), _dw(0.12, dc - hwd, Y + DOOR_H), shu, NO, 3, 6)
			var yy := Y + 0.6
			while yy < Y + DOOR_H - 0.3:
				_sq(_dw(0.15, dc - hwd, yy), _dw(0.15, dc + hwd, yy), _dw(0.15, dc + hwd, yy + 0.09), _dw(0.15, dc - hwd, yy + 0.09), SLAT, NO)
				yy += 0.55


func _hatch_and_chute() -> void:
	var Y := Y1
	var dc := HATCH_D
	var fr := _lit(Color("#1a2329"), Color("#7a5232"), 1.1)
	var y0 := Y + 3.9
	var y1 := Y + 6.9
	# the hatch: frame, lit opening
	_dbox(0.0, 0.5, dc - 2.1, dc + 2.1, y1, y1 + 0.6, {"o": fr, "t": fr, "u": TOP, "d": SLAT})
	_dbox(0.0, 0.5, dc - 2.1, dc + 2.1, y0 - 0.5, y0, {"o": fr, "t": fr, "u": TOP, "d": SLAT})
	for s in [-1.0, 1.0]:
		var a: float = dc + s * 1.6
		var c: float = dc + s * 2.1
		_dbox(0.0, 0.5, minf(a, c), maxf(a, c), y0 - 0.5, y1 + 0.6, {"o": fr, "t": fr, "u": TOP})
	var leaf := func(p: Vector3, _n: Vector3) -> Color:
		return DOOR_LO.lerp(DOOR_HI, clampf((p.y - y0) / (y1 - y0), 0.0, 1.0))
	_sq(_dw(0.03, dc - 1.6, y0), _dw(0.03, dc + 1.6, y0), _dw(0.03, dc + 1.6, y1), _dw(0.03, dc - 1.6, y1), leaf, NO, 1, 2)
	# the chute: a sloping trough from the hatch down to the deck, rollers, two legs
	var a3 := _dw(0.2, dc, y0 + 0.15)
	var c3 := _dw(7.2, dc, Y + 1.0)
	var sh := _lit(Color("#1c262b"), Color("#6c4a2e"), 1.0)
	b.beam(a3, c3, 2.4, 0.3, sh)
	var dirv := (c3 - a3).normalized()
	var upn := Vector3(-dirv.y, dirv.x, 0).normalized()   # perpendicular to the slope, up
	for s in [-1.0, 1.0]:
		var off := Vector3(0, 0, -s * 1.15)
		b.beam(a3 + off + upn * 0.4, c3 + off + upn * 0.4, 0.14, 0.7, sh)
	for k in range(1, 7):
		var p := a3.lerp(c3, float(k) / 7.0) + upn * 0.18
		b.beam(p + Vector3(0, 0, 1.05), p + Vector3(0, 0, -1.05), 0.12, 0.12, _lit(Color("#2c3a40"), Color("#b07a44"), 1.2))
	for s in [-1.0, 1.0]:
		var foot := _dw(6.6, dc + s * 0.95, Y)
		b.post(foot, 1.0, 0.16, STEEL)
	# two bundles riding down the chute
	for f in [0.35, 0.68]:
		var p := a3.lerp(c3, f) + upn * 0.55
		b.beam(p - dirv * 0.5, p + dirv * 0.5, 1.0, 0.5, _lit(PAPER, PAPER_LIT, 1.3))


## Stacks of tied paper bundles on pallets by the open doors and the chute's foot.
func _bundles() -> void:
	var paper := _lit(PAPER, PAPER_LIT, 1.4)
	var stacks := [[1.4, -19.8, 4], [2.7, -19.8, 3], [1.4, -12.0, 2], [7.4, -10.6, 2], [1.4, 12.0, 4], [2.7, 12.0, 3], [1.4, 13.3, 2]]
	for st in stacks:
		var o: float = st[0]
		var d: float = st[1]
		var n: int = st[2]
		_dbox(o - 0.6, o + 0.6, d - 0.6, d + 0.6, Y1, Y1 + 0.15, {"o": PALLET, "u": PALLET, "b": PALLET})
		for k in n:
			var y0 := Y1 + 0.15 + k * 0.46
			var j := 0.06 if k % 2 == 0 else -0.06
			_dbox(o - 0.55 + j, o + 0.55 + j, d - 0.55, d + 0.55, y0, y0 + 0.44, {"o": paper, "t": paper, "u": paper, "b": paper})
			_dbox(o - 0.57 + j, o + 0.57 + j, d - 0.06, d + 0.06, y0, y0 + 0.445, {"o": TWINE, "t": TWINE, "u": TWINE, "b": TWINE})


func _halo(p: Vector3, r: float, col: Color, inten: float) -> void:
	b.glow(p, r, col, inten * 0.6, 2.2)
	var c := Color(col.r, col.g, col.b, 1.0)
	var cu0 := Color(inten * 0.6, 1.0, 2.2, 1.0)
	var a := p + Vector3(0, -r, r)
	var bb := p + Vector3(0, -r, -r)
	var cc := p + Vector3(0, r, -r)
	var d := p + Vector3(0, r, r)
	var n := Vector3(1, 0, 0)
	for tr in [[a, bb, cc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [a, cc, d, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		for k in 3:
			b.glowbuf.add_vertex(tr[k], n, c, tr[k + 3], Vector2.ZERO, cu0)


func _wall_lamp(dc: float) -> void:
	var L := _dw(LAMP_O, dc, Y1 + LAMP_Y)
	# arm out of the wall, the shade, the caged bulb
	b.beam(_dw(0.0, dc, Y1 + LAMP_Y + 0.6), _dw(LAMP_O, dc, Y1 + LAMP_Y + 0.6), 0.12, 0.12, SHADE)
	b.beam(_dw(LAMP_O, dc, Y1 + LAMP_Y + 0.6), _dw(LAMP_O, dc, Y1 + LAMP_Y + 0.25), 0.1, 0.1, SHADE)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for k in 10:
		var a := TAU * float(k) / 10.0
		top.append(L + Vector3(cos(a) * 0.16, 0.25, sin(a) * 0.16))
		bot.append(L + Vector3(cos(a) * 0.6, -0.12, sin(a) * 0.6))
	b.loft(top, bot, SHADE, false)
	b.poly(top, SHADE, NU)
	b.poly(bot, BULB.lerp(GLOW, 0.4), ND)
	var c0 := PackedVector3Array()
	var c1 := PackedVector3Array()
	for k in 8:
		var a := TAU * float(k) / 8.0
		c0.append(L + Vector3(cos(a) * 0.22, -0.13, sin(a) * 0.22))
		c1.append(L + Vector3(cos(a) * 0.19, -0.55, sin(a) * 0.19))
	b.loft(c0, c1, BULB, true)
	for yy in [-0.27, -0.42]:
		b.box(L + Vector3(-0.23, yy - 0.02, -0.23), L + Vector3(0.23, yy + 0.02, 0.23), SHADE)
	_halo(L + Vector3(0, -0.35, 0), 2.2, GLOW, 0.85)


func _deck_lamps() -> void:
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	for s in [-1.0, 1.0]:
		var p := _dw(out - 0.15, s * (hw - 4.6), Y1 + 1.2)
		b.box(p + Vector3(-0.22, 0.0, -0.22), p + Vector3(0.22, 0.08, 0.22), SHADE)
		b.box(p + Vector3(-0.16, 0.08, -0.16), p + Vector3(0.16, 0.5, 0.16), BULB)
		b.box(p + Vector3(-0.2, 0.5, -0.2), p + Vector3(0.2, 0.6, 0.2), SHADE)
		for k in [-1.0, 1.0]:
			b.box(p + Vector3(0.16, 0.08, k * 0.06 - 0.02), p + Vector3(0.18, 0.5, k * 0.06 + 0.02), SHADE)
		_halo(p + Vector3(0, 0.3, 0), 1.1, GLOW, 0.6)


## The figures' painted shadows on the deck, away from the nearest lamp.
func _shadows() -> void:
	b.view_origin = Vector3(DE, 1000.0, 0)
	for m in MEN:
		var feet := _dw(m[0], m[1], Y1 + 0.02)
		var best: Vector3 = LAMPS[0]
		for L in LAMPS:
			if (L as Vector3).distance_to(feet) < best.distance_to(feet):
				best = L
		var dir := feet - Vector3(best.x, feet.y, best.z)
		dir.y = 0.0
		dir = dir.normalized()
		var side := dir.cross(Vector3.UP).normalized()
		var Ls := 3.6
		var pts := PackedVector3Array([feet + side * 0.24, feet + dir * Ls + side * 0.34, feet + dir * Ls - side * 0.34, feet - side * 0.24])
		var c0 := Color(SHADOW.r, SHADOW.g, SHADOW.b, 0.85)
		var c1 := Color(SHADOW.r, SHADOW.g, SHADOW.b, 0.2)
		b.overlay_poly(pts, [c0, c1, c1, c0], 1.0, 0.0)
