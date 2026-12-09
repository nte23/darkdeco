extends RefCounted
## The EMPTY building of scene "apartments": plain, closed, stepped massing from the ground to the mast,
## built from the tiers in blank/plan.gd. No windows, lights, signs or ornament yet; only what
## every building of this city has from the start: the stone's soft height gradient (darker low
## down, lighter toward the top, a little lighter on faces turned to the sky side) and thin
## lighter edge strips on every vertical corner, so even the empty block reads as painted stone
## and not as one flat near-black value.
##
## SPLITTING: the three sections below (FOOT / BODY / TOP) are the parts of blank/plan.gd. When
## the work is split, move each section into its own region file (regions/foot.gd, body.gd,
## top.gd: copy this header, the helpers at the bottom and one section), list those files in
## scene.gd REGIONS instead of "massing", and delete this file. Each section already closes its
## own top and bottom, so the seams stay flat planes.
##
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://apartments/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.45       ## ... and how far their colour leans toward Plan.EDGE

var b
var cuts: Array = []         ## y levels where tall faces are cut, so the gradient is exact


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))

	# ---- FOOT: ground_y() .. body_y0()  (move to regions/foot.gd) -----------------------------
	for t in Plan.foot_tiers():
		_tier(t)

	# ---- BODY: body_y0() .. top_y0()  (move to regions/body.gd) -------------------------------
	for t in Plan.body_tiers():
		_tier(t)

	# ---- TOP: top_y0() .. mast_y()  (move to regions/top.gd) ----------------------------------
	var tops: Array = Plan.top_tiers()
	for i in tops.size():
		_tier(tops[i], i < tops.size() - 1)   # the mast gets no edge strips


# -------------------------------------------------------------------------------------------
# helpers (copy them into each part file)

## One square tier [y0, y1, half width]: a closed box, plus a lighter strip on every corner.
func _tier(t: Array, edges := true) -> void:
	var y0: float = t[0]
	var y1: float = t[1]
	var h: float = t[2]
	box(-h, h, y0, y1, -h, h, Callable(self, "wall_col"))
	if not edges:
		return
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (h - EDGE_W)
			var xb: float = sx * (h + EDGE_O)
			var da: float = sd * (h - EDGE_W)
			var db: float = sd * (h + EDGE_O)
			box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), Callable(self, "edge_col"))


## The stone of the walls (Plan.stone_col: the shared gradient, DEEP on faces looking up / down).
func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


## The thin corner strips: the same stone leaning toward the lighter edge colour.
func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; its sides are cut at the
## y levels in `cuts` so a vertical gradient follows the stops exactly.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)
