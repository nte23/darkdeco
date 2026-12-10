extends RefCounted
## THE MONTFORT: the shared kit of the part regions (regions/base.gd, block.gd, tower.gd, crown.gd,
## spine.gd, front.gd). Each region makes one: `var k = Parts.new(b)`, then calls the solids and
## light helpers below. Colours: the plan's stone gradient (Plan.stone_col) everywhere, so the
## seams between the parts match; the painted light sources are set up once here (door, canopy,
## garden, soffit) so every part shades with the same ones.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://apartments/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")

const EDGE_W := 1.3            ## pass-5 gate fix: wider and lighter, so the outer corners read in the fog (was 0.9 / 0.42)
const EDGE_O := 0.08
const EDGE_MIX := 0.52

var b
var cuts: Array = []
var src_door: Array = []
var src_canopy: Array = []
var src_garden: Array = []
var src_terrace: Array = []
var src_soffit: Array = []
var src_lamps: Array = []      ## the terrace's lamp pair and the canopy's two lit strips (tower/paint.gd sources)
var src_portal: Array = []     ## the doorway's light on the portal stone (spill grids in front.gd)
var src_portal_soft: Array = [] ## the same, weaker, on the bronze round the leaves
var src_pool: Array = []       ## the floor pools under the canopy and the wall lanterns (terrace_col only)


func _init(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_setup()


func _setup() -> void:
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	var l4 := Plan.entry_y()
	for dy in [2.0, 5.0, 9.0, 14.0, 20.0, 28.0, 40.0, 54.0]:
		cuts.append(l4 + dy)
	for y in [Plan.layer_y(Plan.L5), Plan.cornice_top(), Plan.attic_top(), Plan.layer_y(Plan.L6),
			Plan.layer_y(Plan.L7), Plan.layer_y(Plan.L8), Plan.lid_y0()]:
		cuts.append(y)
	var l8 := Plan.layer_y(Plan.L8)
	for dy in [1.0, 3.0, 6.0, 10.0, 15.0, 20.0]:
		cuts.append(l8 + dy)
	cuts.sort()
	var dz := -(Plan.block_front() + Plan.DOOR_HOLE_D) + 0.2
	# gate 3: the lobby's light comes through the leaves' doorway only (DOOR_LEAF_H high), so the floor
	# is warmest at the threshold and falls off toward the hole's mouth; no broad wash at the mouth
	var lh := Plan.DOOR_LEAF_H
	src_door = [Light.area(Vector3(0, l4 + lh * 0.5, dz), Vector3(0, 0, 1),
		Vector3(Plan.DOOR.x * 0.5, 0, 0), Vector3(0, lh * 0.5, 0), 1.5, 5.0)]   # pass 5: reach 13 -> 5 (the floor and the reveals warm only near the door)
	var cz := -Plan.block_front() + Plan.CANOPY.y * 0.5
	src_canopy = [Light.area(Vector3(0, l4 + Plan.CANOPY_Y - 0.1, cz), Vector3(0, -1, 0),
		Vector3(14.0, 0, 0), Vector3(0, 0, 3.5), 0.22, 5.0)]   # pass 5: the soft light under the canopy's soffit (no floor wash)
	src_terrace = src_canopy + src_door
	src_lamps = []
	# pass 5: the two bronze WALL LANTERNS on the portal's jambs (Plan.LAMPS, LAMP_H: the lantern's middle)
	for lp in Plan.LAMPS:
		src_lamps.append(Paint.point(Vector3(lp.x, l4 + Plan.LAMP_H, -lp.y), 7.0, 0.75, Plan.LIT))
	# the canopy's lit coffers over the way to the door (front.gd _coffers): the soffit's own glow
	var cy := l4 + Plan.CANOPY_Y - 0.3
	src_lamps.append(Paint.segment(Vector3(-14.0, cy, -(Plan.block_front() - 5.0)), Vector3(14.0, cy, -(Plan.block_front() - 5.0)), 8.0, 0.35, Plan.LIT))
	# pass-5 gate fix: the PORTAL's light on the stone round the leaves: two short vertical sources
	# just in front of the jambs (hot at the jamb, slate by ~5 m); front.gd lays it on the hole's
	# back wall and reveals as spill grids, the bronze takes a softer copy
	var back := Plan.block_front() + Plan.DOOR_HOLE_D
	src_portal = []
	src_portal_soft = []
	for sx in [-1.0, 1.0]:
		var a := Vector3(sx * 3.4, l4 + 0.4, -(back - 1.5))
		var e := Vector3(sx * 3.4, l4 + Plan.DOOR_LEAF_H, -(back - 1.5))
		src_portal.append(Paint.segment(a, e, 8.0, 1.5, Plan.LIT))
		src_portal_soft.append(Paint.segment(a, e, 6.0, 0.35, Plan.LIT))
	# pass-5 gate fix: painted FLOOR POOLS (terrace_col only): under the canopy's lit coffers (strongest
	# on the axis, dimming outward, slate by the columns and the canopy's outer edge) and a small pool
	# under each wall lantern. The sources sit low on purpose, so each pool really ends.
	src_pool = []
	var pd := -(Plan.block_front() - 4.5)
	for sx in [-1.0, 1.0]:
		var sg := Paint.segment(Vector3(0, l4 + 2.6, pd), Vector3(sx * 13.0, l4 + 2.6, pd), 9.0, 1.1, Plan.LIT)
		sg.sb = 0.3
		src_pool.append(sg)
	for lp in Plan.LAMPS:
		src_pool.append(Paint.point(Vector3(lp.x, l4 + 1.7, -(lp.y - 1.0)), 5.0, 1.6, Plan.LIT))
	src_garden = [Light.area(Vector3(0, l8 + 0.4, 22.0), Vector3(0, 1, 0),
		Vector3(19, 0, 0), Vector3(0, 0, 16), 0.5, 14.0)]
	src_soffit = [Light.area(Vector3(0, l8 + 1.0, 22.0), Vector3(0, 1, 0),
		Vector3(19, 0, 0), Vector3(0, 0, 16), 0.6, 24.0)]   # gate 3: halved (a faint glow, not a lit room)


# ===========================================================================================
# colour

func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


## The trunk's buttresses: a wall a shade over the core, so they stay calm (pass-1 finding).
func trunk_pier_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.stone_col(Plan.PIER, p, n), 0.35)


## Recess walls and slot sides: the stone half way to DEEP.
func deep_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.55)


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## The rich door's hole and reveals: recess stone lit by the door.
func door_col(p: Vector3, n: Vector3) -> Color:
	var c := deep_col(p, n) if absf(n.y) < 0.5 else Plan.DEEP
	return Light.lit(c, p, n, src_door)


## The attic's slate: darker than any wall, its gradient kept; near-flat roofs DEEP.
func slate_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.85 or n.y < -0.5:
		return Plan.DEEP
	return Light.stone(Plan.SLATE, n, p.y, Plan.stone_lift(), 1.0)


## The oriels: front faces the lightest stone (PIER), straight sides a wall in shadow, cants between.
func oriel_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	# pass-5 gate fix: a clear value step between the planes: fronts lightest, cants a middle step,
	# straight sides dark (Plan.stone_col already darkens faces turned east, west and north)
	var c: Color
	if n.z > 0.95:
		c = Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.08)
	elif absf(n.x) > 0.95:
		c = Plan.stone_col(Plan.WALL_X, p, n).lerp(Plan.DEEP, 0.35)
	else:
		c = Plan.stone_col(Plan.PIER, p, n).lerp(Plan.DEEP, 0.2)
	# the straight sides of the belvedere's posts take the garden's light weakly (from the east they
	# read as a dull warm block in the open side bay)
	return Light.lit(c, p, n, src_garden, 0.3 if absf(n.x) > 0.95 else 1.0)


## Crown faces: stone, lit from below by the garden.
func garden_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP if absf(n.y) > 0.5 else Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(c, p, n, src_garden)


## The belvedere lid's underside: lit warm by the garden below.
func soffit_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.DEEP.lerp(Plan.LIT, 0.08), p, n, src_soffit, 1.3)


## The recessed stone between the oriels: near DEEP, so the oriels read as the strongest verticals.
func core_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.9)


func terrace_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Light.lit(Plan.DEEP, p, n, src_terrace, 0.8), 1.0, src_lamps + src_pool, p, n)


## The threshold step (pass-5 gate fix: it read as a cool lighter slab): warm-dark in the door's
## falloff, a shade over the floor's value.
func step_col(p: Vector3, n: Vector3) -> Color:
	# its front faces the street (away from the door): the floor's own value there, a shade darker
	return terrace_col(p, Vector3.UP).lerp(Plan.DEEP, 0.0 if n.y > 0.5 else 0.5)


## Stone on the terrace (parapet, planters, plinths): the plan's stone lit by the terrace's light.
func terrace_stone(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP if absf(n.y) > 0.5 else Plan.stone_col(Plan.PIER, p, n)
	return Paint.shade(Light.lit(c, p, n, src_terrace, 0.8), 1.0, src_lamps, p, n)


## Bronze (door leaves, the door's surround, columns, lamp posts, rails): near-black with a cold
## sheen, warm only where the light falls on it.
func bronze_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP.lerp(Plan.EDGE, 0.12) if absf(n.y) < 0.5 else Plan.DEEP
	return Paint.shade(Light.lit(c, p, n, src_terrace, 1.0), 1.0, src_lamps + src_portal_soft, p, n)


func glass_col(p: Vector3, _n: Vector3) -> Color:
	var k := clampf((p.y - Plan.layer_y(Plan.L4)) / (Plan.top_y() - Plan.layer_y(Plan.L4)), 0.0, 1.0)
	return Plan.GLASS_DARK.lerp(Plan.TEAL, 0.10 + 0.16 * k)


# ===========================================================================================
# solids

## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; sides cut at `cuts`.
## top_sh: an optional shade for the top face (default DEEP).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true, top_sh = null) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys := _ys(y0, y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP if top_sh == null else top_sh, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


func _ys(y0: float, y1: float) -> Array:
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	return ys


## A box whose SOUTH face (d0) has a rectangular hole x hx0..hx1, y hy0..hy1, hd deep.
func box_hole_s(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, hx0: float, hx1: float, hy0: float, hy1: float, hd: float, sh, hsh, top := false, bottom := true) -> void:
	box(x0, hx0, y0, y1, d0, d1, sh, top, bottom)
	box(hx1, x1, y0, y1, d0, d1, sh, top, bottom)
	if hy0 > y0 + 0.05:
		box(hx0, hx1, y0, hy0, d0, d1, sh, true, bottom)
	if hy1 < y1 - 0.05:
		box(hx0, hx1, hy1, y1, d0, d1, sh, top, true)
	box(hx0, hx1, hy0, hy1, d0 + hd, d1, sh, false, false)
	rect_box_d(hx0, hx1, hy0, hy1, d0, d0 + hd, hsh)


## A box whose WEST face (x0) has a hole d hd0..hd1, y hy0..hy1, hx deep.
func box_hole_w(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, hd0: float, hd1: float, hy0: float, hy1: float, hx: float, sh, hsh, top := false, bottom := true) -> void:
	box(x0, x1, y0, y1, d0, hd0, sh, top, bottom)
	box(x0, x1, y0, y1, hd1, d1, sh, top, bottom)
	if hy0 > y0 + 0.05:
		box(x0, x1, y0, hy0, hd0, hd1, sh, true, bottom)
	if hy1 < y1 - 0.05:
		box(x0, x1, hy1, y1, hd0, hd1, sh, top, true)
	box(x0 + hx, x1, hy0, hy1, hd0, hd1, sh, false, false)
	var e := 0.01
	var z0 := -hd0
	var z1 := -hd1
	var xa := x0
	var xb := x0 + hx
	b.quad(Vector3(xb - e, hy0, z0), Vector3(xb - e, hy0, z1), Vector3(xb - e, hy1, z1), Vector3(xb - e, hy1, z0), hsh, Kit.N_WEST)
	b.quad(Vector3(xa, hy0, z0 - e), Vector3(xb, hy0, z0 - e), Vector3(xb, hy1, z0 - e), Vector3(xa, hy1, z0 - e), hsh, Kit.N_NORTH)
	b.quad(Vector3(xa, hy0, z1 + e), Vector3(xb, hy0, z1 + e), Vector3(xb, hy1, z1 + e), Vector3(xa, hy1, z1 + e), hsh, Kit.N_SOUTH)
	b.quad(Vector3(xa, hy1 - e, z0), Vector3(xb, hy1 - e, z0), Vector3(xb, hy1 - e, z1), Vector3(xa, hy1 - e, z1), Plan.DEEP, Kit.N_DOWN)
	b.quad(Vector3(xa, hy0 + e, z0), Vector3(xb, hy0 + e, z0), Vector3(xb, hy0 + e, z1), Vector3(xa, hy0 + e, z1), Plan.DEEP, Kit.N_UP)


## The inside of a hole cut into a south face: its two sides, head and back, 1 cm inside.
func rect_box_d(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, back := true) -> void:
	var e := 0.01
	var ys := _ys(y0, y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0 + e, ya, -d0), Vector3(x0 + e, ya, -d1), Vector3(x0 + e, yb, -d1), Vector3(x0 + e, yb, -d0), sh, Kit.N_EAST)
		b.quad(Vector3(x1 - e, ya, -d0), Vector3(x1 - e, ya, -d1), Vector3(x1 - e, yb, -d1), Vector3(x1 - e, yb, -d0), sh, Kit.N_WEST)
		if back:
			b.quad(Vector3(x0, ya, -d1 + e), Vector3(x1, ya, -d1 + e), Vector3(x1, yb, -d1 + e), Vector3(x0, yb, -d1 + e), sh, Kit.N_SOUTH)
	b.quad(Vector3(x0, y1 - e, -d0), Vector3(x1, y1 - e, -d0), Vector3(x1, y1 - e, -d1), Vector3(x0, y1 - e, -d1), Plan.DEEP, Kit.N_DOWN)


## The inside of a slot cut into a NORTH face (the light well): sides and back, 1 cm inside.
func rect_box_x(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh) -> void:
	var e := 0.01
	b.quad(Vector3(x0 + e, y0, -d0), Vector3(x0 + e, y0, -d1), Vector3(x0 + e, y1, -d1), Vector3(x0 + e, y1, -d0), sh, Kit.N_EAST)
	b.quad(Vector3(x1 - e, y0, -d0), Vector3(x1 - e, y0, -d1), Vector3(x1 - e, y1, -d1), Vector3(x1 - e, y1, -d0), sh, Kit.N_WEST)
	b.quad(Vector3(x0, y0, -d0 - e), Vector3(x1, y0, -d0 - e), Vector3(x1, y1, -d0 - e), Vector3(x0, y1, -d0 - e), sh, Kit.N_NORTH)


## A box on one face of the trunk: t0..t1 along the face, o0..o1 outward from the axis.
## face 0 north, 1 south, 2 east, 3 west.
func face_box(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh, top := true, bottom := true) -> void:
	match face:
		0: box(t0, t1, y0, y1, o0, o1, sh, top, bottom)
		1: box(t0, t1, y0, y1, -o1, -o0, sh, top, bottom)
		2: box(o0, o1, y0, y1, t0, t1, sh, top, bottom)
		_: box(-o1, -o0, y0, y1, t0, t1, sh, top, bottom)


## A point on a face: t along it, o outward from the axis (face 0 north, 1 south, 2 east, 3 west).
func w3(face: int, t: float, o: float, y: float) -> Vector3:
	match face:
		0: return Vector3(t, y, -o)
		1: return Vector3(t, y, o)
		2: return Vector3(o, y, -t)
		_: return Vector3(-o, y, -t)


func face_n(face: int) -> Vector3:
	return [Kit.N_NORTH, Kit.N_SOUTH, Kit.N_EAST, Kit.N_WEST][face]


## A flat quad on a face at outward distance o, t0..t1, y0..y1, cut at `cuts`.
func face_quad(face: int, t0: float, t1: float, o: float, y0: float, y1: float, sh) -> void:
	var n := face_n(face)
	var ys := _ys(y0, y1)
	for i in ys.size() - 1:
		b.quad(w3(face, t0, o, ys[i]), w3(face, t1, o, ys[i]), w3(face, t1, o, ys[i + 1]), w3(face, t0, o, ys[i + 1]), sh, n)


## The lighter strip on one vertical corner (sx, sd: which corner) of the rect x0..x1, d0..d1.
func edges(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float, sx: float, sd: float) -> void:
	var cx := x1 if sx > 0.0 else x0
	var cd := d1 if sd > 0.0 else d0
	var xa := cx - sx * EDGE_W
	var xb := cx + sx * EDGE_O
	var da := cd - sd * EDGE_W
	var db := cd + sd * EDGE_O
	box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), Callable(self, "edge_col"))


## A closed prism over a plan outline (x, d), y0..y1, sides cut at `cuts`.
func prism(pts: PackedVector2Array, y0: float, y1: float, sh, top := true, bottom := true) -> void:
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= float(pts.size())
	var ys := _ys(y0, y1)
	var m := pts.size()
	for i in m:
		var a: Vector2 = pts[i]
		var c2: Vector2 = pts[(i + 1) % m]
		var e := c2 - a
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot((a + c2) * 0.5 - cen) < 0.0:
			n2 = -n2
		var n3 := Vector3(n2.x, 0.0, -n2.y)
		for k in ys.size() - 1:
			var ya: float = ys[k]
			var yb: float = ys[k + 1]
			b.quad(Vector3(a.x, ya, -a.y), Vector3(c2.x, ya, -c2.y), Vector3(c2.x, yb, -c2.y), Vector3(a.x, yb, -a.y), sh, n3)
	var tp := PackedVector3Array()
	var bt := PackedVector3Array()
	for p in pts:
		tp.append(Vector3(p.x, y1, -p.y))
		bt.append(Vector3(p.x, y0, -p.y))
	if top:
		b.poly(tp, Plan.DEEP, Kit.N_UP)
	if bottom:
		b.poly(bt, Plan.DEEP, Kit.N_DOWN)


## A closed HULL: the rect x0..x1, d0..d1 at y0, its faces leaning in by ins = [west, east, south,
## north] (0 = a vertical side) up to a top that follows the roof plane: yt_s at its south edge,
## yt_n at its north edge (a level top when equal). The attic and its roof.
func hull(x0: float, x1: float, d0: float, d1: float, y0: float, ins: Array, yt_s: float, yt_n: float, sh, bottom := true) -> void:
	var tx0: float = x0 + float(ins[0])
	var tx1: float = x1 - float(ins[1])
	var td0: float = d0 + float(ins[2])
	var td1: float = d1 - float(ins[3])
	var bl := [Vector3(x0, y0, -d0), Vector3(x1, y0, -d0), Vector3(x1, y0, -d1), Vector3(x0, y0, -d1)]
	var tl := [Vector3(tx0, yt_s, -td0), Vector3(tx1, yt_s, -td0), Vector3(tx1, yt_n, -td1), Vector3(tx0, yt_n, -td1)]
	for i in 4:
		var j := (i + 1) % 4
		var pa: Vector3 = bl[i]
		var pb: Vector3 = bl[j]
		var pc: Vector3 = tl[j]
		var pd: Vector3 = tl[i]
		var outward: Vector3 = [Kit.N_SOUTH, Kit.N_EAST, Kit.N_NORTH, Kit.N_WEST][i]
		# two triangles, each with its own normal (a side under a sloped top is not planar)
		for t in [[pa, pb, pc], [pa, pc, pd]]:
			var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
			if n.dot(outward) < 0.0:
				n = -n
			b.tri(t[0], t[1], t[2], sh, n)
	var e1: Vector3 = tl[1] - tl[0]
	var e3: Vector3 = tl[3] - tl[0]
	var nt := e1.cross(e3).normalized()
	if nt.y < 0.0:
		nt = -nt
	b.quad(tl[0], tl[1], tl[2], tl[3], Plan.DEEP, nt)
	if bottom:
		b.quad(bl[0], bl[1], bl[2], bl[3], Plan.DEEP, Kit.N_DOWN)


## A walkable floor x0..x1, d0..d1 at y, as an nx x nd grid so painted light falls on it.
func floor_grid(x0: float, x1: float, d0: float, d1: float, y: float, nx: int, nd: int) -> void:
	grid(x0, x1, d0, d1, y, nx, nd, Callable(self, "terrace_col"), Kit.N_UP)


## A horizontal grid x0..x1, d0..d1 at y facing n (up or down), shaded by sh.
func grid(x0: float, x1: float, d0: float, d1: float, y: float, nx: int, nd: int, sh, n: Vector3) -> void:
	for i in nx:
		for j in nd:
			var xa := lerpf(x0, x1, float(i) / nx)
			var xb := lerpf(x0, x1, float(i + 1) / nx)
			var da := lerpf(d0, d1, float(j) / nd)
			var db := lerpf(d0, d1, float(j + 1) / nd)
			b.quad(Vector3(xa, y, -da), Vector3(xb, y, -da), Vector3(xb, y, -db), Vector3(xa, y, -db), sh, n)


# ===========================================================================================
# light

## A glowing rectangle on a face (at outward distance o): brighter at the bottom.
func lit_quad(face: int, t0: float, t1: float, o: float, y0: float, y1: float, col: Color, k: float) -> void:
	var lo := Plan.DEEP.lerp(col.lerp(Plan.LIT_HOT, 0.25 * k), clampf(0.35 + 0.65 * k, 0.0, 1.0))
	var hi := Plan.DEEP.lerp(col.darkened(0.35 * k), clampf(0.35 + 0.65 * k, 0.0, 1.0))
	b.quad(w3(face, t0, o, y0), w3(face, t1, o, y0), w3(face, t1, o, y1), w3(face, t0, o, y1),
		Callable(self, "_grad").bind(y0, y1, lo, hi), face_n(face))


func lit_quad_s(x0: float, x1: float, y0: float, y1: float, d: float, col: Color, k: float) -> void:
	lit_quad(1, x0, x1, -d, y0, y1, col, k)


func lit_quad_e(x: float, d0: float, d1: float, y0: float, y1: float, col: Color, k: float) -> void:
	lit_quad(2, d0, d1, x, y0, y1, col, k)


func _grad(p: Vector3, _n: Vector3, y0: float, y1: float, lo: Color, hi: Color) -> Color:
	return lo.lerp(hi, clampf((p.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0))


## A tall dark glass run on a face: a faint gradient toward the teal with height.
func glass(face: int, t0: float, t1: float, o: float, y0: float, y1: float) -> void:
	face_quad(face, t0, t1, o, y0, y1, Callable(self, "glass_col"))


func glass_s(x0: float, x1: float, y0: float, y1: float, d: float) -> void:
	glass(1, x0, x1, -d, y0, y1)


## Pass-5 gate fix: the old "dim warm" panes read as brown boards. DARK GLASS with glazing bars that
## read: the dark glass value and `rows` - 1 transoms plus one mullion in a lighter bronze, 2 cm proud.
func dark_glass(face: int, t0: float, t1: float, o: float, y0: float, y1: float, rows := 3, bar_k := 0.26) -> void:
	glass(face, t0, t1, o, y0, y1)
	dark_glass_bars(face, t0, t1, o, y0, y1, rows, bar_k)


## The glazing bars of dark_glass alone (one mullion, rows - 1 transoms), for glass with its own colour.
func dark_glass_bars(face: int, t0: float, t1: float, o: float, y0: float, y1: float, rows := 3, bar_k := 0.26) -> void:
	var bar := Plan.DEEP.lerp(Plan.EDGE, bar_k)
	var n := face_n(face)
	var ob := o + 0.02
	var bw := clampf((t1 - t0) * 0.06, 0.08, 0.16)
	var tm := (t0 + t1) * 0.5
	b.quad(w3(face, tm - bw, ob, y0), w3(face, tm + bw, ob, y0), w3(face, tm + bw, ob, y1), w3(face, tm - bw, ob, y1), bar, n)
	for i in range(1, rows):
		var y := lerpf(y0, y1, float(i) / float(rows))
		b.quad(w3(face, t0, ob, y - bw), w3(face, t1, ob, y - bw), w3(face, t1, ob, y + bw), w3(face, t0, ob, y + bw), bar, n)


## A LIT pane on a face (o = the glass plane), with a few bars, brighter at the bottom, and its
## painted warm falloff: on the sill and the stone round it (an overlay fading to clear over
## `spread` metres) and, if `jamb` > 0, on the two reveal sides of the opening (jamb deep).
## inten: 1 = a normal lit window, 0.4 = dim. rows: transoms.
func lit_pane(face: int, t0: float, t1: float, o: float, y0: float, y1: float, col: Color, inten: float, rows := 1, spread := 3.0, jamb := 0.0) -> void:
	var n := face_n(face)
	var bl := w3(face, t0, o + 0.04, y0)
	var br := w3(face, t1, o + 0.04, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.view_origin = (bl + br) * 0.5 + up * 0.5 + n * 1000.0
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": 1, "rows": maxi(1, rows), "bar": 0.05 / maxf(y1 - y0, 1.0) * 4.0,
		"intensity": inten, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var a := 0.5 * clampf(inten, 0.2, 1.0)
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, a)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oo := o + (jamb if jamb > 0.0 else 0.0) + 0.03
	var inner := [w3(face, t0, oo, y0), w3(face, t1, oo, y0), w3(face, t1, oo, y1), w3(face, t0, oo, y1)]
	var outer := [w3(face, t0 - spread, oo, y0 - spread * 1.6), w3(face, t1 + spread, oo, y0 - spread * 1.6),
		w3(face, t1 + spread, oo, y1 + spread * 0.5), w3(face, t0 - spread, oo, y1 + spread * 0.5)]
	if jamb > 0.0:
		# the falloff lies on the face round the opening (the stone in front of the glass)
		for i in 4:
			var j := (i + 1) % 4
			b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
		# the reveal sides: warm at the glass, fading toward the face
		var w2 := Color(warm.r, warm.g, warm.b, a * 1.2)
		var w3c := Color(warm.r, warm.g, warm.b, a * 0.25)
		for s in [[t0 + 0.02, -1.0], [t1 - 0.02, 1.0]]:
			var t: float = s[0]
			var back_a := w3(face, t, o + 0.02, y0)
			var back_b := w3(face, t, o + 0.02, y1)
			var fr_a := w3(face, t, o + jamb, y0)
			var fr_b := w3(face, t, o + jamb, y1)
			b.overlay_poly(PackedVector3Array([back_a, back_b, fr_b, fr_a]), [w2, w2, w3c, w3c], 1.0, 0.0)
		# the sill
		var s0 := w3(face, t0, o + 0.02, y0 + 0.03)
		var s1 := w3(face, t1, o + 0.02, y0 + 0.03)
		var s2 := w3(face, t1, o + jamb, y0 + 0.03)
		var s3 := w3(face, t0, o + jamb, y0 + 0.03)
		b.overlay_poly(PackedVector3Array([s0, s1, s2, s3]), [w2, w2, w3c, w3c], 1.0, 0.0)
	else:
		for i in 4:
			var j := (i + 1) % 4
			b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


## A halo crossed in two planes (shows from the front and the side); sx / sy stretch it.
func halo(pos: Vector3, radius: float, col: Color, inten: float, sx := 1.0, sy := 1.0) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, sx, sy)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius * sx)
	var up := Vector3(0, radius * sy, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)
