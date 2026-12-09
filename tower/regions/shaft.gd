extends RefCounted
## Band "shaft" of the casino tower: ground_y() .. portal_y0() (the root and the stepped shaft).
## Owner: the shaft agent. Plan: tower/plan.gd. References: tower/reference/concept_exterior.png
## (the upper shaft: the right tower below its crown) and tower/reference/concept_service_dock.png
## (the lower shaft and root: darker, industrial, big plain pipes, heavy arches).
##
## FORM: a bundle of tall fluted piers ("organ pipes") round a square core, on a heavy root.
##   core   [-HALF_SHAFT_C, HALF_SHAFT_C]^2 from the ground to portal_y0(): its flat top is the
##          seam plane the portal band stands on.
##   ring 1 one row of piers on every face, out to HALF_SHAFT_B; ring 2 one row out to
##          HALF_SHAFT_A. Piers are CELL wide with SLOT-wide slots between them, each a closed
##          square prism with a fully rounded (cushion) head, so no step shows a flat ledge. Every
##          face is an organ front: tallest at the face centre, stepping down to the corners, the
##          outer ring lower than the inner one.
##   root   (the dock picture: dark, heavy, industrial) a stepped foot (FOOT: two chamfered plinths
##          out to Plan.HALF_FOOT), a plinth band, and on every face an ARCADE of three deep
##          round-arched bays ARC_SILL..ARC_TOP as nested reveals (outer frame, inner reveal, dark
##          back), four trunk pipes (7 m thick, collars) rising at the corners from the arcade top
##          and bending diagonally into the inner corner piers, and two 4 m pipes per face bending
##          into an outer pier.
##   dock   on the east face the service dock (tower/regions/dock.gd) sits in a tall shallow
##          round-arched bay (DOCK_BAY_*) on the arcade; inside it a flat wall at the tier's half
##          width covers Plan.dock_clear(); the piers and slots run on round it.
##   entry  EAST GRAND ENTRY (tower/regions/entry_east.gd): on the east face at L4 the entry block
##          replaces the outer ring's central piers inside Plan.entry_clear(): those piers stop in
##          its plinth, and no slit, slot or spill is drawn inside the rectangle (_entry_clip).
## LIGHT (painted): slit windows in irregular vertical runs (single, pair or triple, off-centre,
## varied lengths) on the pier fronts, bright near the heads, few and dim low down, none in the
## root; a few long lit SLOTS between piers (LIT, fading downward); one round-arched niche per face
## (not east) with nested flat reveals and a dim warm glow at its foot.
## COLOUR: no fog in this scene, so these are the colours on screen: tower/plan.gd's shared WALL,
## WALL_X, PIER, DEEP, LIT.
## PAINTED LIGHT (tower/paint.gd, the same model as the dock and the crown): the stone takes the
## sky light as a vertical gradient (_amb: x1 = the plain Plan colours at portal_y0(), the seam to
## the portal band, darker downward to the industrial root), each pier a step lighter in the last
## HEAD_LIGHT m under its rounded head and on the head (sky light on the steps). Every lit slot
## and slit run is a warm source: its light spills onto the pier fronts beside it and into the
## slot's side walls as additive grids (Paint.spill), by distance and facing.
## Axes: x east, d north (world z = -d), y up. Faces: 0 north, 1 south (the FRONT), 2 east, 3 west.

const Plan = preload("res://tower/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Paint = preload("res://tower/paint.gd")

## The sky gradient: [y, multiplier] knots, linear between (faces are cut at the knots, so the
## gradient is exact); the top knot is portal_y0() (x1: the seam), added in _amb().
const AMB_KNOTS := [[-220.0, 0.58], [-60.0, 0.62], [60.0, 0.7], [150.0, 0.8], [250.0, 0.9]]
const HEAD_LIGHT := 18.0     ## the lighter band under each pier head (m)
const HEAD_LIFT := 0.22      ## how much lighter (multiplier added at the head)
const EDGE_W := 0.45         ## the pier faces' lighter vertical edges: width (m) ...
const EDGE_O := 0.05         ## ... how far in front of the face ...
const EDGE_LIFT := 0.12      ## ... and how much lighter
const SLOT_LIGHT := Color("#eb9a48")   ## the hue the lit slots and slits throw

const CELL := 10.0          ## pier pitch along a face and per ring
const SLOT := 1.0           ## slot between piers
const HEAD_R := 4.4         ## rise of the rounded pier heads (r = 0.49 x the pier's smaller side)
const HEAD_SEGS := 5

## Pier heights (m) by ring and by "along" index from the face centre (a = 5, 15, 25, ... m).
## The central entry (a = 5) is one merged pier two cells wide.
const RING1_H := [400.0, 384.0, 360.0, 330.0]      ## a = 5, 15, 25, 35
const RING1_CORNER_H := 292.0                       ## the corner cell (45, 45)
const RING2_H := [304.0, 276.0, 242.0, 200.0, 150.0]   ## a = 5 .. 45
const RING2_CORNER_H := 96.0                        ## the corner cell (55, 55)

## Colours (sRGB, on screen: no fog): tower/plan.gd's shared band colours, so the seams to the
## portal band do not show; the industrial bottom of the piers goes darker toward DEEP.
var PIER_HI: Color = Plan.PIER
var PIER_X_HI: Color = Plan.PIER.lightened(0.05)
var WALL: Color = Plan.WALL               ## core walls and the slots' depths
var WALL_X: Color = Plan.WALL_X
var TOP: Color = Plan.DEEP                ## every face looking up: dark
var ARC: Color = Plan.WALL.lerp(Plan.DEEP, 0.35)     ## root: arcade, foot (darker, industrial)
var ARC_X: Color = Plan.WALL_X.lerp(Plan.DEEP, 0.3)
var ARC_UNDER: Color = Plan.DEEP          ## soffits and reveals' undersides
var BAY_BACK: Color = Plan.DEEP.darkened(0.25)
var PIPE_DARK: Color = Plan.DEEP.darkened(0.3)
var PIPE_LIT: Color = Plan.WALL           ## the pipes' lit side (painted two-tone)
const PIPE_LIGHT_DIR := Vector3(-0.55, 0.25, 0.8)

## Niche (painted, flat): reveals and field.
const NICHE_W := 13.0
const NICHE_Y0 := 150.0
const NICHE_H := 34.0       ## to the springing line; the round head adds NICHE_W / 2
const REVEAL := 1.3
const REVEAL_LIT := Color("#34474f")
var NICHE_DARK: Color = Plan.DEEP
const NICHE_GLOW := Color("#c98a4f")

var WARM: Color = Plan.LIT
const WARM_GREY := Color("#8f7b68")
const ROOT_DEAD_Y := 100.0  ## no lit slit below this height
const LOW_Y := 244.0        ## below this (L4) the shaft is the dark industrial part: few, dim slits

## The stepped foot: two chamfered plinths [half width, top y] under the arcade.
## [half width, top y, chamfer]: the upper one runs on flush into the arcade's plinth band.
const FOOT := [[Plan.HALF_FOOT, -220.0, 5.0], [65.0, -60.0, 0.0]]

## The arcade: plinth band ARC_PLINTH..ARC_SILL, three round-arched bays from ARC_SILL per face, the
## band's top ARC_TOP. Outer frame ARC_O1..ARC_O2 (its front flush with the upper foot), inner
## reveal ARC_O0..ARC_O1, a dark back plate ARC_O0..ARC_O_BACK in each bay.
const ARC_PLINTH := -60.0
const ARC_SILL := -20.0
const ARC_SPRING := 22.0
const ARC_TOP := 52.0
const ARC_POST := 8.0
const ARC_REVEAL := 2.6     ## the inner reveal steps in this much on each side
const ARC_O0 := 59.2        ## back (into the piers)
const ARC_O_BACK := 60.3    ## front of the dark back plate
const ARC_O1 := 62.5        ## front of the inner reveal
const ARC_O2 := 65.0        ## front of the outer frame (= FOOT[1] half width)

## The dock bay on the east face: frame t +-DOCK_BAY_HW, opening +-DOCK_BAY_OPEN from ARC_TOP to
## the springing, round head; its back plate is the flat wall (front at DOCK_WALL_O).
const DOCK_BAY_HW := 18.0
const DOCK_BAY_OPEN := 13.0
const DOCK_BAY_SPRING := 125.0
const DOCK_BAY_TOP := 152.0
const DOCK_BAY_O := 62.5
const DOCK_WALL_O := 60.0

## Big pipes per face: [along t, top y] (bend into the pier there); they rise from the arcade top.
const PIPE_R := 2.0
const PIPE_BEND := 3.0
const PIPE_SIDES := 12
const PIPES := [
	[[25.0, 196.0], [-35.0, 140.0]],    # north
	[[-25.0, 176.0], [35.0, 128.0]],    # south (front)
	[[-25.0, 166.0], [35.0, 120.0]],    # east (the dock bay between them)
	[[25.0, 186.0], [-35.0, 134.0]],    # west
]
## Trunk pipes at the four corners: radius, bend radius, where they stand (x and d), top y per
## corner (sx, sd) = (-,-), (-,+), (+,-), (+,+); they run into the ring-1 corner pier.
const TRUNK_R := 3.6
const TRUNK_BEND := 7.0
const TRUNK_AT := 61.5
const TRUNK_TOPS := [212.0, 236.0, 190.0, 226.0]

## Lit slots per face (chosen at random among the slots between tall piers).
const LIT_SLOTS := 2

var b
var rng := RandomNumberGenerator.new()
var _pipe_tops := {}   ## "face:t" -> top y of the pipe in front of that pier


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	rng.seed = 7341
	var core := Plan.HALF_SHAFT_C
	var gy := Plan.ground_y()
	var top := Plan.portal_y0()
	for f in 4:
		for pp in PIPES[f]:
			_pipe_tops["%d:%d" % [f, int(pp[0])]] = float(pp[1])

	# the core: the seam plane at portal_y0() is its flat top (its walls reach the plain Plan
	# colours there: _amb(portal_y0()) = 1)
	_cut_box(-core, core, gy, top, -core, core, Callable(self, "wall_col"))

	var r1 := [core, Plan.HALF_SHAFT_B]
	var r2 := [Plan.HALF_SHAFT_B, Plan.HALF_SHAFT_A]
	var o2 := Plan.HALF_SHAFT_A - SLOT * 0.5
	for face in 4:
		_face_row(face, r1, RING1_H, 4, RING2_H)
		_face_row(face, r2, RING2_H, 5, [])
		if face != 2:
			_niche(face, o2, RING2_H[0])
		_arcade(face)
		for pp in PIPES[face]:
			_pipe(face, pp[0], pp[1], o2)
		_lit_slots(face)
	_dock_bay()
	var c1 := (core + Plan.HALF_SHAFT_B) * 0.5
	var c2 := (Plan.HALF_SHAFT_B + Plan.HALF_SHAFT_A) * 0.5
	var ci := 0
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_corner(sx * c1, sd * c1, RING1_CORNER_H)
			_corner(sx * c2, sd * c2, RING2_CORNER_H)
			_trunk(sx, sd, TRUNK_TOPS[ci], c1)
			ci += 1
	for f in FOOT:
		_foot(f[0], gy, f[1], f[2])


# -------------------------------------------------------------------------------------------
# face frames: along t, out o -> world (x, d)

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


## World unit vector along +t of a face.
static func _t3(face: int) -> Vector3:
	return _w3(face, 1.0, 0.0, 0.0) - _w3(face, 0.0, 0.0, 0.0)


# -------------------------------------------------------------------------------------------
# colour

## The sky gradient at height y (AMB_KNOTS, then x1 at portal_y0()).
func _amb(y: float) -> float:
	var ks: Array = AMB_KNOTS.duplicate()
	ks.append([Plan.portal_y0(), 1.0])
	if y <= float(ks[0][0]):
		return float(ks[0][1])
	for i in range(1, ks.size()):
		var y1: float = ks[i][0]
		if y <= y1:
			var y0: float = ks[i - 1][0]
			return lerpf(float(ks[i - 1][1]), float(ks[i][1]), (y - y0) / maxf(y1 - y0, 1e-3))
	return 1.0


## y0, the gradient knots strictly between, extra cuts, y1: sorted, the row edges of a long face.
func _cuts(y0: float, y1: float, extra: Array = []) -> Array:
	var c := [y0, y1]
	for k in AMB_KNOTS:
		c.append(float(k[0]))
	c.append(Plan.portal_y0())
	c.append_array(extra)
	var out: Array = []
	c.sort()
	for y in c:
		if y < y0 - 1e-4 or y > y1 + 1e-4:
			continue
		if out.is_empty() or y - float(out[out.size() - 1]) > 0.5:
			out.append(y)
	if float(out[out.size() - 1]) < y1:
		out[out.size() - 1] = y1
	return out


## base x m (on the sRGB value, through the shared light model with no warm sources).
static func _mul(base: Color, m: float) -> Color:
	return Paint.shade(base, m, [], Vector3.ZERO, Vector3.ZERO)


var _head_y := 1e9   ## where the head of the pier being built starts (pier() sets it)


## Pier faces: by orientation, x the sky gradient, lighter just under and on the head; faces
## looking up are TOP.
func pier_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.95:
		return TOP
	var m := _amb(p.y) + HEAD_LIFT * clampf((p.y - (_head_y - HEAD_LIGHT)) / HEAD_LIGHT, 0.0, 1.0)
	return _mul(PIER_X_HI if absf(n.x) > absf(n.z) else PIER_HI, m)


func edge_col(p: Vector3, n: Vector3) -> Color:
	var m := _amb(p.y) + EDGE_LIFT + HEAD_LIFT * clampf((p.y - (_head_y - HEAD_LIGHT)) / HEAD_LIGHT, 0.0, 1.0)
	return _mul(PIER_X_HI if absf(n.x) > absf(n.z) else PIER_HI, m)


func arc_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return TOP
	if n.y < -0.3:
		return ARC_UNDER
	return _mul(ARC_X if absf(n.x) > absf(n.z) else ARC, _amb(p.y) / _amb(ARC_TOP))


## PUBLIC for the foot kit (foot/foot.gd, tower/regions/foot_shared.gd): the foot's stone against
## the shaft (Callable(base, p, n) -> Color). Up to the arcade's top (ARC_TOP) it is the ARCADE's own
## colour (arc_col: the palette colour pulled toward DEEP as ARC / ARC_X, times the gradient relative
## to ARC_TOP), so the foot's piers in front of the arcade posts do not step; above it the shaft's
## sky gradient (_amb) on the foot's palette colour. Faces looking up are TOP, down ARC_UNDER, as arc_col.
func foot_stone(base: Color, p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return TOP
	if n.y < -0.3:
		return ARC_UNDER
	if p.y <= ARC_TOP:
		var xf := absf(n.x) > absf(n.z)
		return _mul(base.lerp(Plan.DEEP, 0.3 if xf else 0.35), _amb(p.y) / _amb(ARC_TOP))
	return _mul(base, _amb(p.y))


## PUBLIC for the foot kit: the heights where the shaft's stone bends (the gradient's knots, the
## arcade's top, portal_y0()): a foot's faces are cut there.
static func stone_cuts() -> Array:
	var r: Array = []
	for k in AMB_KNOTS:
		r.append(float(k[0]))
	r.append(ARC_TOP)
	r.append(Plan.portal_y0())
	return r


## The dark back plates of the arcade bays.
func bay_col(_p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return TOP
	return BAY_BACK


## The core's walls and the flat wall the dock stands on: the tier's wall colours x the gradient.
func wall_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return TOP
	return _mul(WALL_X if absf(n.x) > absf(n.z) else WALL, _amb(p.y))


func dock_wall_col(_p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return TOP
	return WALL_X if absf(n.x) > absf(n.z) else WALL


func pipe_col(_p: Vector3, n: Vector3) -> Color:
	if n.y > 0.8:
		return TOP
	return PIPE_LIT if n.dot(PIPE_LIGHT_DIR.normalized()) > 0.88 else PIPE_DARK


## Closed box (no bottom) whose sides are cut at the gradient's knots; top TOP.
func _cut_box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh: Callable) -> void:
	var z0 := -d0
	var z1 := -d1
	var cuts := _cuts(y0, y1)
	for i in cuts.size() - 1:
		var ya: float = cuts[i]
		var yb: float = cuts[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), TOP, Kit.N_UP)


# -------------------------------------------------------------------------------------------
# piers

## One row of piers on a face: ring = [o0, o1], heights by along index, n entries. front_h: the
## heights of the row in front of it (they hide the lower part of this row's fronts).
func _face_row(face: int, ring: Array, heights: Array, n: int, front_h: Array) -> void:
	var o0: float = ring[0] + SLOT * 0.5
	var o1: float = ring[1] - SLOT * 0.5
	var outer := front_h.is_empty()
	for i in n:
		var h: float = heights[i]
		var spans: Array = []
		if i == 0:
			spans = [[-CELL + SLOT * 0.5, CELL - SLOT * 0.5]]
		else:
			var t0 := CELL * i + SLOT * 0.5
			var t1 := CELL * (i + 1) - SLOT * 0.5
			spans = [[t0, t1], [-t1, -t0]]
		var hidden: float = front_h[i] if i < front_h.size() else ARC_TOP
		for s in spans:
			var a := _xd(face, s[0], o0)
			var c := _xd(face, s[1], o1)
			# EAST GRAND ENTRY: the outer piers behind the entry block (Plan.entry_clear()) stop
			# inside its plinth, their heads buried in it; the slits below still use the full
			# height h, so the random sequence (and every other face) stays exactly as before
			var hb := h
			if outer and face == 2 and absf((s[0] + s[1]) * 0.5) < Plan.ENTRY_HW:
				hb = Plan.entry_block_y0() + HEAD_R + 0.5
			pier(minf(a.x, c.x), maxf(a.x, c.x), minf(a.y, c.y), maxf(a.y, c.y), Plan.ground_y(), hb)
			var lo := hidden
			var tc: float = (s[0] + s[1]) * 0.5
			var key := "%d:%d" % [face, int(round(tc))]
			if outer and _pipe_tops.has(key):
				lo = maxf(lo, float(_pipe_tops[key]) + 4.0)
			if outer and face == 2 and absf(tc) < DOCK_BAY_HW + 2.0:
				lo = maxf(lo, DOCK_BAY_TOP + 3.0)
			_slits(face, s[0], s[1], o1, h, lo, i)


func _corner(x: float, d: float, h: float) -> void:
	var hw := CELL * 0.5 - SLOT * 0.5
	pier(x - hw, x + hw, d - hw, d + hw, Plan.ground_y(), h)


## A closed square-section pier x0..x1, d0..d1 from y0 to y1 with a fully rounded (cushion) head:
## the four sides curve in (mitred at the corners) with a radius of almost half the pier's smaller
## side, to a ridge or a point, so no flat ledge is left where a pier column steps back.
func pier(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var r := minf(x1 - x0, d1 - d0) * 0.49
	var ys := y1 - r
	var z0 := -d0
	var z1 := -d1
	var sh := Callable(self, "pier_col")
	_head_y = ys
	# sides, split at the gradient's knots and where the head light starts, so the vertex-colour
	# gradient is exact
	var cuts := _cuts(y0, ys, [ys - HEAD_LIGHT])
	for i in cuts.size() - 1:
		var ya: float = cuts[i]
		var yb: float = cuts[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	# the thin lighter edges of the pier's four faces (sky light on the arrises): painted strips
	# EDGE_W wide laid EDGE_O in front of each face along both vertical edges
	var ec := Callable(self, "edge_col")
	var w := EDGE_W
	var q := EDGE_O
	for i in cuts.size() - 1:
		var ya0: float = cuts[i]
		var yb0: float = cuts[i + 1]
		for xs in [[x0, x0 + w], [x1 - w, x1]]:
			b.quad(Vector3(xs[0], ya0, z1 - q), Vector3(xs[1], ya0, z1 - q), Vector3(xs[1], yb0, z1 - q), Vector3(xs[0], yb0, z1 - q), ec, Kit.N_NORTH)
			b.quad(Vector3(xs[0], ya0, z0 + q), Vector3(xs[1], ya0, z0 + q), Vector3(xs[1], yb0, z0 + q), Vector3(xs[0], yb0, z0 + q), ec, Kit.N_SOUTH)
		for zs in [[z0, z0 - w], [z1 + w, z1]]:
			b.quad(Vector3(x1 + q, ya0, zs[0]), Vector3(x1 + q, ya0, zs[1]), Vector3(x1 + q, yb0, zs[1]), Vector3(x1 + q, yb0, zs[0]), ec, Kit.N_EAST)
			b.quad(Vector3(x0 - q, ya0, zs[0]), Vector3(x0 - q, ya0, zs[1]), Vector3(x0 - q, yb0, zs[1]), Vector3(x0 - q, yb0, zs[0]), ec, Kit.N_WEST)
	# the head: HEAD_SEGS bands of four mitred trapezoids
	for k in HEAD_SEGS:
		var th0 := float(k) / HEAD_SEGS * PI * 0.5
		var th1 := float(k + 1) / HEAD_SEGS * PI * 0.5
		var s0 := r * (1.0 - cos(th0))
		var s1 := r * (1.0 - cos(th1))
		var h0 := ys + r * sin(th0)
		var h1 := ys + r * sin(th1)
		var thm := (th0 + th1) * 0.5
		var up := sin(thm)
		var ou := cos(thm)
		b.quad(Vector3(x0 + s0, h0, z1 + s0), Vector3(x1 - s0, h0, z1 + s0), Vector3(x1 - s1, h1, z1 + s1), Vector3(x0 + s1, h1, z1 + s1), sh, Vector3(0, up, -ou).normalized())
		b.quad(Vector3(x0 + s0, h0, z0 - s0), Vector3(x1 - s0, h0, z0 - s0), Vector3(x1 - s1, h1, z0 - s1), Vector3(x0 + s1, h1, z0 - s1), sh, Vector3(0, up, ou).normalized())
		b.quad(Vector3(x1 - s0, h0, z0 - s0), Vector3(x1 - s0, h0, z1 + s0), Vector3(x1 - s1, h1, z1 + s1), Vector3(x1 - s1, h1, z0 - s1), sh, Vector3(ou, up, 0).normalized())
		b.quad(Vector3(x0 + s0, h0, z0 - s0), Vector3(x0 + s0, h0, z1 + s0), Vector3(x0 + s1, h1, z1 + s1), Vector3(x0 + s1, h1, z0 - s1), sh, Vector3(-ou, up, 0).normalized())
	# what is left on top: a thin ridge (or nothing for a square pier)
	if (x1 - x0) - 2.0 * r > 0.01 or (d1 - d0) - 2.0 * r > 0.01:
		b.quad(Vector3(x0 + r, y1, z0 - r), Vector3(x1 - r, y1, z0 - r), Vector3(x1 - r, y1, z1 + r), Vector3(x0 + r, y1, z1 + r), TOP, Kit.N_UP)


# -------------------------------------------------------------------------------------------
# light

## Lit slits in irregular vertical runs on the outer face of a pier (t0..t1 at plane o), from under
## its head down to `lo` (what stands in front, a pipe, the dock bay) or the dead root. Each run is
## a single slit, a pair or a triple, set off-centre, with its own width and length.
func _slits(face: int, t0: float, t1: float, o: float, h: float, lo: float, idx: int) -> void:
	var p_lit := 0.9 if idx == 0 else 0.4
	if rng.randf() > p_lit:
		return
	var y := h - HEAD_R - rng.randf_range(2.0, 14.0)
	lo = maxf(lo + 3.0, ROOT_DEAD_Y)
	var first := true
	while y > lo + 8.0:
		var low := y < LOW_Y
		var run := rng.randf_range(24.0, 70.0) if first else rng.randf_range(8.0, 34.0)
		if low:
			run = rng.randf_range(5.0, 12.0)
		var y0 := maxf(y - run, lo)
		var k := clampf((y0 - ROOT_DEAD_Y) / (Plan.portal_y0() - ROOT_DEAD_Y), 0.0, 1.0)
		var col: Color = WARM if (not low or rng.randf() < 0.25) else WARM_GREY
		var inten := lerpf(0.3, 1.0, k) * rng.randf_range(0.75, 1.05)
		if not low or rng.randf() < 0.3:   # the industrial bottom: very few
			var cnt := 2
			var r := rng.randf()
			if r < 0.35:
				cnt = 1
			elif r > 0.85:
				cnt = 3
			var sw := rng.randf_range(0.9, 1.5)
			var gap := rng.randf_range(0.7, 1.4)
			var wid := cnt * sw + (cnt - 1) * gap
			var room := (t1 - t0) - wid - 2.0
			var ta := t0 + 1.0 + rng.randf_range(0.0, maxf(room, 0.0))
			var rows := maxi(1, int(round((y - y0) / rng.randf_range(3.6, 5.0))))
			for j in cnt:
				var a := ta + j * (sw + gap)
				_slit(face, a, a + sw, o, y0, y, col, inten, rows)
			_slit_spill(face, ta, ta + wid, t0, t1, o, y0, y, col, inten)
		first = false
		y = y0 - rng.randf_range(10.0, 40.0) * (3.5 if low else lerpf(2.5, 1.2, k))


## EAST GRAND ENTRY: the part of [y0, y1] of a light at ta..tb on face `face` that stays out of
## the entry block (Plan.entry_clear(), east face only): [y0, y1] clipped, or [] if none is left.
## Only drawing is clipped, never the random draws, so the other faces do not change.
static func _entry_clip(face: int, ta: float, tb: float, y0: float, y1: float) -> Array:
	if face != 2:
		return [y0, y1]
	var r := Plan.entry_clear()
	# along t of the east face is -d; the rectangle is symmetric about d 0
	if maxf(ta, tb) <= r.position.x or minf(ta, tb) >= r.end.x or y1 <= r.position.y or y0 >= r.end.y:
		return [y0, y1]
	if y1 > r.end.y and y0 >= r.position.y:
		return [r.end.y, y1]
	if y0 < r.position.y and y1 <= r.end.y:
		return [y0, r.position.y]
	return []


func _slit(face: int, ta: float, tb: float, o: float, y0: float, y1: float, col: Color, inten: float, rows: int) -> void:
	var cl := _entry_clip(face, ta, tb, y0, y1)
	if cl.size() < 2 or float(cl[1]) - float(cl[0]) < 2.0:
		return
	if float(cl[1]) - float(cl[0]) < y1 - y0 - 0.01:
		rows = maxi(1, int(round(rows * (float(cl[1]) - float(cl[0])) / (y1 - y0))))
		y0 = cl[0]
		y1 = cl[1]
	var on := o + 0.06
	var bl := _w3(face, ta, on, y0)
	var br := _w3(face, tb, on, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.view_origin = bl + _n3(face) * 1000.0   # window() turns its normal toward view_origin
	# thin transoms (~0.25 m): the bar half width is in uv of the whole run
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": 1, "rows": rows, "bar": 0.12 / maxf(y1 - y0, 1.0), "intensity": inten,
		"bottom_boost": 0.25, "top_dim": 0.2, "mullion": 0.15, "fog": 0.0})


## The light of one slit run (ta..tb, y0..y1 on the pier front t0..t1 at plane o) on the pier
## front round it: one warm source along the run, spilled as an additive grid.
func _slit_spill(face: int, ta: float, tb: float, t0: float, t1: float, o: float, y0: float, y1: float, col: Color, inten: float) -> void:
	var cl := _entry_clip(face, ta, tb, y0, y1)
	if cl.size() < 2 or float(cl[1]) - float(cl[0]) < 2.0:
		return
	y0 = cl[0]
	y1 = cl[1]
	var tc := (ta + tb) * 0.5
	var src := Paint.segment(_w3(face, tc, o + 0.35, y0), _w3(face, tc, o + 0.35, y1), 3.4, 0.8 * inten, col, 0.6)
	src.d0 = 0.5 + (tb - ta) * 0.5
	var ga := maxf(t0, ta - 2.6)
	var gb := minf(t1, tb + 2.6)
	var gy0 := y0 - 2.6
	var gy1 := y1 + 2.0
	var org := _w3(face, ga, o, gy0)
	Paint.spill(b, org, _w3(face, gb, o, gy0) - org, Vector3(0, gy1 - gy0, 0), 8,
		maxi(2, int(ceil((gy1 - gy0) / 2.0))), _n3(face), [src], 0.04, 1.0)


## The light of a lit slot (between two piers at t, mouth at plane mouth, y0..y1, bright at the
## top): spilled onto the two pier fronts beside it and into the slot's side walls.
func _slot_spill(face: int, t: float, mouth: float, y0: float, y1: float) -> void:
	var src := Paint.segment(_w3(face, t, mouth + 0.4, y1), _w3(face, t, mouth + 0.4, y0), 6.5, 1.1, SLOT_LIGHT, 0.6)
	src.d0 = 1.0
	src.sb = 0.3
	var front := mouth + SLOT * 0.5 - 0.4    # = the pier fronts' plane
	var gy0 := y0 - 3.0
	var gy1 := y1 + 0.5
	var nv := maxi(2, int(ceil((gy1 - gy0) / 3.0)))
	var up := Vector3(0, gy1 - gy0, 0)
	for sg in [-1.0, 1.0]:
		var ta: float = t + sg * SLOT * 0.5
		var tb: float = t + sg * (SLOT * 0.5 + 5.0)
		var org := _w3(face, ta, front, gy0)
		Paint.spill(b, org, _w3(face, tb, front, gy0) - org, up, 6, nv, _n3(face), [src], 0.04, 1.0)
		# the side wall of the pier at ta, facing into the slot
		var ns: Vector3 = _t3(face) * -sg
		var s0 := _w3(face, ta, front - 4.0, gy0)
		Paint.spill(b, s0, _w3(face, ta, front, gy0) - s0, up, 4, nv, ns, [src], 0.04, 1.0)


## A few long lit slots per face: a warm strip at the mouth of the slot between two piers (ring 2:
## between two outer piers; ring 1: above the outer piers), bright at the top, fading downward.
func _lit_slots(face: int) -> void:
	var cands: Array = []   # [t, o of the mouth, y top, lowest y]
	for i in range(0, 4):
		var t := CELL * (i + 1)
		var h2: float = minf(RING2_H[i], RING2_H[i + 1])
		if h2 - HEAD_R - 30.0 > LOW_Y - 40.0:
			cands.append([t, Plan.HALF_SHAFT_A - 0.6, h2 - HEAD_R - 3.0, maxf(LOW_Y - 20.0, h2 - 140.0)])
		if i < 3:
			var h1: float = minf(RING1_H[i], RING1_H[i + 1])
			var floor1: float = maxf(RING2_H[i], RING2_H[i + 1]) + 4.0
			if h1 - HEAD_R - floor1 > 30.0:
				cands.append([t, Plan.HALF_SHAFT_B - 0.6, h1 - HEAD_R - 3.0, floor1])
	for n in LIT_SLOTS:
		if cands.is_empty():
			return
		var c: Array = cands.pop_at(rng.randi() % cands.size())
		var t: float = float(c[0]) * (1.0 if rng.randf() < 0.5 else -1.0)
		var y1: float = c[2]
		var y0: float = maxf(float(c[3]), y1 - rng.randf_range(60.0, 130.0))
		var cl := _entry_clip(face, t - SLOT * 0.5, t + SLOT * 0.5, y0, y1)   # EAST GRAND ENTRY
		if cl.size() < 2 or float(cl[1]) - float(cl[0]) < 6.0:
			continue
		y0 = cl[0]
		y1 = cl[1]
		var bl := _w3(face, t - SLOT * 0.5, c[1], y0)
		var br := _w3(face, t + SLOT * 0.5, c[1], y0)
		var up := Vector3(0, y1 - y0, 0)
		b.view_origin = bl + _n3(face) * 1000.0
		b.window(bl, br, br + up, bl + up, {
			"color": WARM, "cols": 1, "rows": 1, "intensity": 1.0, "bottom_boost": -0.8,
			"top_dim": -0.15, "mullion": 0.0, "fog": 0.0})
		_slot_spill(face, t, float(c[1]), y0, y1)


## The round-arched niche on the central outer pier of a face (plane o): flat nested reveals
## and a dark field with a dim warm glow at its foot.
func _niche(face: int, o: float, pier_h: float) -> void:
	var y0 := NICHE_Y0
	if y0 + NICHE_H + NICHE_W > pier_h - 20.0:
		return
	var layers := [
		[NICHE_W * 0.5, REVEAL_LIT, 0.08],
		[NICHE_W * 0.5 - REVEAL, NICHE_DARK, 0.16],
		[NICHE_W * 0.5 - REVEAL * 1.8, REVEAL_LIT, 0.24],
		[NICHE_W * 0.5 - REVEAL * 2.8, NICHE_DARK, 0.32],
	]
	var n3 := _n3(face)
	var spring := y0 + NICHE_H
	for L in layers:
		var hw: float = L[0]
		var off: float = L[2]
		var pts := PackedVector3Array()
		pts.append(_w3(face, -hw, o + off, y0))
		pts.append(_w3(face, hw, o + off, y0))
		pts.append(_w3(face, hw, o + off, spring))
		for k in range(1, 12):
			var a := PI * float(k) / 12.0
			pts.append(_w3(face, hw * cos(a), o + off, spring + hw * sin(a)))
		pts.append(_w3(face, -hw, o + off, spring))
		b.poly(pts, L[1], n3)
	var hw2 := NICHE_W * 0.5 - REVEAL * 2.8
	var gl := _w3(face, -hw2, o + 0.40, y0)
	var gr := _w3(face, hw2, o + 0.40, y0)
	var up := Vector3(0, NICHE_H * 0.7, 0)
	b.view_origin = gl + _n3(face) * 1000.0
	b.window(gl, gr, gr + up, gl + up, {
		"color": NICHE_GLOW, "cols": 1, "rows": 1, "intensity": 0.55, "bottom_boost": 0.6, "top_dim": 0.95, "mullion": 0.0, "fog": 0.0})
	# the glow's light on the niche's reveals and the pier round it (a source at its foot)
	var src := Paint.segment(_w3(face, -hw2, o + 1.2, y0 + 2.0), _w3(face, hw2, o + 1.2, y0 + 2.0), 7.0, 0.9, NICHE_GLOW, 0.5)
	src.d0 = 1.5
	var ga := _w3(face, -NICHE_W * 0.5 - 2.5, o + 0.02, y0 - 6.0)
	var gb := _w3(face, NICHE_W * 0.5 + 2.5, o + 0.02, y0 - 6.0)
	# laid in front of the reveals (they stand up to 0.32 out)
	Paint.spill(b, ga, gb - ga, Vector3(0, 20.0, 0), 12, 13, n3, [src], 0.34, 1.0)


# -------------------------------------------------------------------------------------------
# the root: stepped foot, arcade of deep arched bays, the dock bay, pipes

## A plinth: a square of half width hw from y0 to y1, its top edge chamfered back c (0 = none).
func _foot(hw: float, y0: float, y1: float, c: float) -> void:
	if c <= 0.0:
		_box_sh(-hw, hw, y0, y1, -hw, hw, Callable(self, "arc_col"), true)
		return
	_box_sh(-hw, hw, y0, y1 - c, -hw, hw, Callable(self, "arc_col"), false)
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


static func _loft_prof(face: int, prof: Array, oa: float, ob: float) -> Array:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for q in prof:
		front.append(_w3(face, q.x, ob, q.y))
		back.append(_w3(face, q.x, oa, q.y))
	return [front, back]


## A frame with round-arched openings in the face frame: a closed loft of its profile between the
## planes oa..ob. The openings rise from the frame's bottom y_b: [[t centre, half width, spring], ..].
func _arch_frame(face: int, t_lo: float, t_hi: float, y_b: float, y_t: float, oa: float, ob: float, openings: Array, sh) -> void:
	var prof: Array = [Vector2(t_lo, y_t), Vector2(t_hi, y_t), Vector2(t_hi, y_b)]
	var ops := openings.duplicate()
	ops.sort_custom(func(p, q): return p[0] > q[0])
	for op in ops:
		var tc: float = op[0]
		var hw: float = op[1]
		var sp: float = op[2]
		prof.append(Vector2(tc + hw, y_b))
		prof.append(Vector2(tc + hw, sp))
		for k in range(1, 12):
			var a := PI * float(k) / 12.0
			prof.append(Vector2(tc + hw * cos(a), sp + hw * sin(a)))
		prof.append(Vector2(tc - hw, sp))
		prof.append(Vector2(tc - hw, y_b))
	prof.append(Vector2(t_lo, y_b))
	var fb := _loft_prof(face, prof, oa, ob)
	b.loft(fb[0], fb[1], sh, true)


## The solid of one round-arched opening (rect + half disc) between the planes oa..ob.
func _arch_plug(face: int, tc: float, hw: float, y_b: float, sp: float, oa: float, ob: float, sh) -> void:
	var prof: Array = [Vector2(tc - hw, y_b), Vector2(tc + hw, y_b), Vector2(tc + hw, sp)]
	for k in range(1, 12):
		var a := PI * float(k) / 12.0
		prof.append(Vector2(tc + hw * cos(a), sp + hw * sin(a)))
	prof.append(Vector2(tc - hw, sp))
	var fb := _loft_prof(face, prof, oa, ob)
	b.loft(fb[0], fb[1], sh, true)


## The arcade of one face: plinth band, three deep round-arched bays as nested reveals (outer frame,
## inner reveal, dark back plate). North / south frames run to the foot's corners, east / west ones
## stop against them (no coplanar faces at the corners).
func _arcade(face: int) -> void:
	var L := ARC_O2 if face <= 1 else ARC_O0
	var sh := Callable(self, "arc_col")
	var a := _xd(face, -L, ARC_O0)
	var c := _xd(face, L, ARC_O2)
	_box_sh(minf(a.x, c.x), maxf(a.x, c.x), ARC_PLINTH, ARC_SILL, minf(a.y, c.y), maxf(a.y, c.y), sh, true)
	var open_w := (L * 2.0 - ARC_POST * 4.0) / 3.0
	var outer: Array = []
	var inner: Array = []
	for i in 3:
		var tc := -L + ARC_POST * (i + 1) + open_w * (i + 0.5)
		outer.append([tc, open_w * 0.5, ARC_SPRING])
		inner.append([tc, open_w * 0.5 - ARC_REVEAL, ARC_SPRING])
	_arch_frame(face, -L, L, ARC_SILL, ARC_TOP, ARC_O1, ARC_O2, outer, sh)
	_arch_frame(face, -L, L, ARC_SILL, ARC_TOP, ARC_O0, ARC_O1, inner, sh)
	for op in inner:
		_arch_plug(face, op[0], op[1], ARC_SILL, ARC_SPRING, ARC_O0, ARC_O_BACK, Callable(self, "bay_col"))


## The service dock's bay on the east face: a tall shallow round-arched frame standing on the
## arcade, with a flat wall at DOCK_WALL_O inside it (the dock is built on that wall).
func _dock_bay() -> void:
	var o0 := Plan.HALF_SHAFT_A - SLOT * 0.5 - 0.3
	_arch_frame(2, -DOCK_BAY_HW, DOCK_BAY_HW, ARC_TOP, DOCK_BAY_TOP, o0, DOCK_BAY_O,
		[[0.0, DOCK_BAY_OPEN, DOCK_BAY_SPRING]], Callable(self, "arc_col"))
	# the dock's wall keeps the plain wall colours (no gradient): the dock's light spills onto it
	_arch_plug(2, 0.0, DOCK_BAY_OPEN, ARC_TOP, DOCK_BAY_SPRING, o0, DOCK_WALL_O, Callable(self, "dock_wall_col"))


## Closed axis-aligned box with a Callable shade (no bottom: it stands on something).
func _box_sh(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true) -> void:
	var z0 := -d0
	var z1 := -d1
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Kit.N_NORTH)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), sh, Kit.N_SOUTH)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), sh, Kit.N_EAST)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Kit.N_UP)


## A trunk pipe at the corner (sx, sd): rises from the arcade top at TRUNK_AT, bends diagonally
## inward and runs into the ring-1 corner pier (centre c1). Collars every ~24 m.
func _trunk(sx: float, sd: float, top: float, c1: float) -> void:
	var p := Vector3(sx * TRUNK_AT, 0.0, -sd * TRUNK_AT)
	var inward := Vector3(-sx, 0.0, sd).normalized()
	var side := inward.cross(Vector3.UP).normalized()
	var ys := top - TRUNK_BEND
	var path: Array = [p + Vector3(0, ARC_TOP - 1.0, 0), p + Vector3(0, ys, 0)]
	for k in range(1, 8):
		var a := PI * 0.5 * float(k) / 7.0
		path.append(p + inward * TRUNK_BEND * (1.0 - cos(a)) + Vector3(0, ys + TRUNK_BEND * sin(a), 0))
	path.append(Vector3(sx * c1, top, -sd * c1))
	_tube_w(path, TRUNK_R, side)
	var y := ARC_TOP + 10.0
	while y < ys - 4.0:
		_tube_w([p + Vector3(0, y, 0), p + Vector3(0, y + 2.2, 0)], TRUNK_R + 0.7, side)
		y += 24.0
	_tube_w([p + Vector3(0, ys - 3.2, 0), p + Vector3(0, ys - 1.0, 0)], TRUNK_R + 0.7, side)
	var m := p + inward * (TRUNK_BEND + 4.0) + Vector3(0, top, 0)
	_tube_w([m, m + inward * 2.2], TRUNK_R + 0.7, side)


## A big plain pipe in front of the outer pier at along t (pier face plane o0): it rises from the
## arcade top, bends with radius PIPE_BEND and runs into the pier. Collars every ~26 m.
func _pipe(face: int, t: float, top: float, o0: float) -> void:
	var oc := o0 + PIPE_R + 0.25
	var y0 := ARC_TOP - 1.0
	var ys := top - PIPE_BEND
	var path: Array = []   # [o, y] centre line
	path.append(Vector2(oc, y0))
	path.append(Vector2(oc, ys))
	for k in range(1, 7):
		var a := PI * 0.5 * float(k) / 6.0
		path.append(Vector2(oc - PIPE_BEND + PIPE_BEND * cos(a), ys + PIPE_BEND * sin(a)))
	path.append(Vector2(o0 - 2.5, top))
	_tube(face, t, path, PIPE_R)
	var y := ARC_TOP + 12.0
	while y < ys - 3.0:
		_tube(face, t, [Vector2(oc, y), Vector2(oc, y + 1.1)], PIPE_R + 0.35)
		y += 26.0
	_tube(face, t, [Vector2(oc, ys - 2.0), Vector2(oc, ys - 0.9)], PIPE_R + 0.35)


## A tube of radius r along a centre line given as (o, y) points in the plane of along-coordinate
## t of a face (a bend in the o-y plane), closed with caps at both ends.
func _tube(face: int, t: float, path: Array, r: float) -> void:
	var w: Array = []
	for p in path:
		w.append(_w3(face, t, p.x, p.y))
	_tube_w(w, r, _t3(face))


## A tube of radius r along a world centre line that bends in one plane; side = the unit normal of
## that plane (constant). Closed with caps at both ends.
func _tube_w(path: Array, r: float, side: Vector3) -> void:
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
		for s in PIPE_SIDES:
			var a := TAU * float(s) / PIPE_SIDES
			ring.append(c + (side * cos(a) + q * sin(a)) * r)
		rings.append([ring, c])
	var sh := Callable(self, "pipe_col")
	for i in n - 1:
		var ra: PackedVector3Array = rings[i][0]
		var rb: PackedVector3Array = rings[i + 1][0]
		var ca: Vector3 = rings[i][1]
		var cb: Vector3 = rings[i + 1][1]
		var tg := (cb - ca).normalized()
		for s in PIPE_SIDES:
			var s2 := (s + 1) % PIPE_SIDES
			var mid := (ra[s] + ra[s2] + rb[s] + rb[s2]) * 0.25
			var nrm := mid - (ca + cb) * 0.5
			nrm = (nrm - tg * nrm.dot(tg)).normalized()
			b.quad(ra[s], ra[s2], rb[s2], rb[s], sh, nrm)
	var first: Array = rings[0]
	var last: Array = rings[n - 1]
	b.poly(first[0], sh, ((first[1] as Vector3) - (rings[1][1] as Vector3)).normalized())
	b.poly(last[0], sh, ((last[1] as Vector3) - (rings[n - 2][1] as Vector3)).normalized())
