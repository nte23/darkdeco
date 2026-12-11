extends RefCounted
## THE GARDENS' own kit: small static helpers every region of the scene may call with its builder
## `b` (scripts/builder.gd). Statics only:   const GKit = preload("res://gardens/kit.gd")
##
## Every helper passes an explicit outward normal on every face, so faces never depend on
## b.view_origin (which defaults to the old fixed camera at (0, 5.2, 0) and would turn the far
## faces of a mountain inward; brief trap 10).
##
##   box(b, x0, x1, y0, y1, d0, d1, cols)        closed axis box in plan coordinates (d north, z = -d)
##   frustum(b, r0, r1, y0, y1, cols, top, bottom)  closed tapered block: rect r0 at y0 to rect r1 at y1
##   arch_prism(b, x0, x1, y0, spring, d0, d1, segs, wall, roof, ...)  a round-arched hall body
##   pane(b, bl, br, tr, tl, n, style)           a lit pane (window buffer) facing n
##   halo(b, pos, radius, col, intensity)        a halo that reads from every side (two crossed discs)
##
## cols: a Color, or an Array of five Colors [south, east, north, west, top/bottom], or a
## Callable(face: int, n: Vector3) -> Color (called once per FACE, not per vertex).
## Rects are [x0, x1, d0, d1].

const N_UP := Vector3(0, 1, 0)
const N_DOWN := Vector3(0, -1, 0)
const N_SOUTH := Vector3(0, 0, 1)    # toward -d
const N_NORTH := Vector3(0, 0, -1)   # toward +d
const N_EAST := Vector3(1, 0, 0)
const N_WEST := Vector3(-1, 0, 0)


static func _col(cols, face: int, n: Vector3) -> Color:
	if cols is Callable:
		return (cols as Callable).call(face, n)
	if cols is Array:
		return cols[clampi(face, 0, (cols as Array).size() - 1)]
	return cols


## Closed axis box; faces: 0 south, 1 east, 2 north, 3 west, 4 top and bottom.
static func box(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, cols, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), _col(cols, 0, N_SOUTH), N_SOUTH)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), _col(cols, 1, N_EAST), N_EAST)
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), _col(cols, 2, N_NORTH), N_NORTH)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), _col(cols, 3, N_WEST), N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), _col(cols, 4, N_UP), N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), _col(cols, 4, N_DOWN), N_DOWN)


## Closed tapered block from rect r0 at y0 to rect r1 at y1 (both [x0, x1, d0, d1]). The four
## sides get their true outward normals (tilted when battered). top / bottom: draw the caps.
static func frustum(b, r0: Array, r1: Array, y0: float, y1: float, cols, top := true, bottom := true) -> void:
	# corners SW, SE, NE, NW at the foot (lo) and the top (hi), as world points
	var lo := [Vector3(r0[0], y0, -r0[2]), Vector3(r0[1], y0, -r0[2]), Vector3(r0[1], y0, -r0[3]), Vector3(r0[0], y0, -r0[3])]
	var hi := [Vector3(r1[0], y1, -r1[2]), Vector3(r1[1], y1, -r1[2]), Vector3(r1[1], y1, -r1[3]), Vector3(r1[0], y1, -r1[3])]
	var flat := [N_SOUTH, N_EAST, N_NORTH, N_WEST]
	for f in 4:
		var j := (f + 1) % 4
		var a: Vector3 = lo[f]
		var c: Vector3 = lo[j]
		var e: Vector3 = hi[j]
		var g: Vector3 = hi[f]
		var n: Vector3 = (c - a).cross(g - a).normalized()
		if n.dot(flat[f]) < 0.0:
			n = -n
		b.quad(a, c, e, g, _col(cols, f, n), n)
	if top:
		b.quad(hi[0], hi[1], hi[2], hi[3], _col(cols, 4, N_UP), N_UP)
	if bottom:
		b.quad(lo[0], lo[1], lo[2], lo[3], _col(cols, 4, N_DOWN), N_DOWN)


## A hall body with a round arch: a straight-walled box x0..x1, y0..spring, d0..d1 (d0 the south
## gable) under a half-cylinder vault of radius (x1 - x0) / 2 running along d. Closed: both gable
## ends (wall part + half disc), the side walls, the vault facets and the floor.
## wall: colour of the gables and side walls; roof: colour of the vault facets.
static func arch_prism(b, x0: float, x1: float, y0: float, spring: float, d0: float, d1: float, segs: int, wall: Color, roof: Color, bottom := true) -> void:
	var r := (x1 - x0) * 0.5
	var xc := (x0 + x1) * 0.5
	var z0 := -d0
	var z1 := -d1
	# side walls and gable walls (straight part)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, spring, z0), Vector3(x0, spring, z0), wall, N_SOUTH)
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, spring, z1), Vector3(x0, spring, z1), wall, N_NORTH)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, spring, z1), Vector3(x1, spring, z0), wall, N_EAST)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, spring, z1), Vector3(x0, spring, z0), wall, N_WEST)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), wall, N_DOWN)
	# vault facets and the half discs of both gables
	var cen0 := Vector3(xc, spring, z0)
	var cen1 := Vector3(xc, spring, z1)
	for k in segs:
		var a0 := PI * float(k) / float(segs)
		var a1 := PI * float(k + 1) / float(segs)
		var p0 := Vector3(xc + cos(a0) * r, spring + sin(a0) * r, 0.0)
		var p1 := Vector3(xc + cos(a1) * r, spring + sin(a1) * r, 0.0)
		var am := (a0 + a1) * 0.5
		var n := Vector3(cos(am), sin(am), 0.0)
		b.quad(Vector3(p0.x, p0.y, z0), Vector3(p0.x, p0.y, z1), Vector3(p1.x, p1.y, z1), Vector3(p1.x, p1.y, z0), roof, n)
		b.tri(cen0, Vector3(p0.x, p0.y, z0), Vector3(p1.x, p1.y, z0), wall, N_SOUTH)
		b.tri(cen1, Vector3(p0.x, p0.y, z1), Vector3(p1.x, p1.y, z1), wall, N_NORTH)


## A lit pane into the window buffer, facing n (b.window turns its normal toward b.view_origin,
## so the origin is set out along n for the call and restored after).
static func pane(b, bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary = {}) -> void:
	var keep: Vector3 = b.view_origin
	b.view_origin = (bl + br + tr + tl) * 0.25 + n.normalized() * 1000.0
	b.window(bl, br, tr, tl, style)
	b.view_origin = keep


## A halo that reads from every side: b.glow's disc facing +z crossed with a disc facing +x
## (as tower/regions/crown.gd _halo). fog_att 0.6: light cuts through the haze.
static func halo(b, pos: Vector3, radius: float, col: Color, inten: float, falloff := 2.2, fog_att := 0.6) -> void:
	b.glow(pos, radius, col, inten, falloff, fog_att, 1.0, 1.0)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, fog_att)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)
