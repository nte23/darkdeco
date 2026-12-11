extends RefCounted
## SHARED HELPERS of BOURSE's part regions (block.gd, front.gd, lid.gd extend this file): the cut
## closed box, the mirrored corner box, the frustum, the octagonal prism, the wedge, the thin
## lighter edge strip, and the shared stone colours. Not a region itself (not in scene.gd REGIONS).
## Colours are final on screen in the design scene (no fog); the open world fogs and tones them.
## Every face that can be seen belongs to exactly one closed solid and carries that solid's shade.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://exchange/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.42       ## ... and how far their colour leans toward Plan.EDGE
const PYLON_EDGE_MIX := 0.85 ## the pylons carry the strongest edges (pass 5 fix round: 0.6 -> 0.85, and
const PYLON_EDGE_W := 1.6    ##   1.6 m wide: in the city fog at 220 m the 0.9 m strips were gone)
const PYLON_LIFT := 0.45     ## the corner pylons lean toward the haze teal (the strongbox's posts; fix round 0.32 -> 0.45)
const PYLON_EDGE_LIFT := 0.18 ## fix round: the pylons' whole faces a step toward EDGE (the four light posts)
const BODY_DARK := 0.38      ## the box's walls lean this far toward DEEP (fix round 0.12 -> 0.3: a value step
                             ##   between the pylons and the box that survives the fog)
const RIM_DARK := 0.4        ## the lid's rim band: pier stone this far toward DEEP
const FRAME_LIFT := 0.3      ## THE BOARD's frame leans toward EDGE (the framed field reads)
const GLASS_DARK := Color("#131b20")

var b
var cuts: Array = []


func _setup(p_b) -> void:
	b = p_b
	b.fog = 1.0
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	cuts.append(Plan.entry_y())
	cuts.append(Plan.layer_y(2))
	cuts.append(Plan.layer_y(4))


# ===========================================================================================
# colours

func _sh(f: String) -> Callable:
	return Callable(self, f)


## A shade that paints the faces looking along +-x toward an opening (sign sx) with the recess
## colour when they lie within |x| <= lim (the reveals of a carved opening), else shade f.
func _sh_in(f: String, sx: float, lim: float) -> Callable:
	return Callable(self, "inner_col").bind(f, sx, lim)


## The same along d (world z = -d): faces looking along d sign sd within |d| <= lim.
func _sh_d(f: String, sd: float, lim: float) -> Callable:
	return Callable(self, "inner_d_col").bind(f, sd, lim)


func inner_col(p: Vector3, n: Vector3, f: String, sx: float, lim: float) -> Color:
	if n.x * sx > 0.5 and absf(p.x) <= lim + 0.02:
		return Plan.recess_col(p, n)
	return call(f, p, n)


func inner_d_col(p: Vector3, n: Vector3, f: String, sd: float, lim: float) -> Color:
	if -n.z * sd > 0.5 and absf(p.z) <= lim + 0.02:
		return Plan.recess_col(p, n)
	return call(f, p, n)


## True for a vertical face that is a side of a pylon reveal: it stands on the line |x| = 44.5
## looking outward along x, or on |d| = 44.5 looking outward along d.
func _in_reveal(p: Vector3, n: Vector3) -> bool:
	var ri := Plan.JAMB_X1
	if absf(absf(p.x) - ri) < 0.03 and n.x * signf(p.x) > 0.5:
		return true
	if absf(absf(p.z) - ri) < 0.03 and n.z * signf(p.z) > 0.5:
		return true
	return false


func reveal_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.92)


func wall_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if _in_reveal(p, n):
		return reveal_col(p, n)
	# fix round: the body's darkening AFTER the height grade (the grade's teal lift at the top used to pull
	# the walls back up to the pylons' value: in the city at 220 m the two read as one even slate field)
	return side_grade(Plan.stone_col(Plan.wall_base(n), p, n), p, n).lerp(Plan.DEEP, BODY_DARK)


func pier_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if _in_reveal(p, n):
		return reveal_col(p, n)
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return side_grade(Plan.stone_col(base, p, n), p, n)


## Gate fix (2026-12-10): the EAST and NORTH faces (the two the city sees from afar without letters)
## carry a stronger height gradient than the soft stone ramp: darker toward the foot (DEEP from L3
## down), lifting toward the haze TEAL in the upper part under the head band, as THE COURIER's faces
## do. Measured in the city: at 220 m the fog flattens it to 1-2 levels (see NOTES.md); it shows in
## nearer views and the design scene.
const GRADE_DEEP := 0.7
const GRADE_TEAL := 0.45


func side_grade(c: Color, p: Vector3, n: Vector3) -> Color:
	if not (n.x > 0.5 or n.z < -0.5):
		return c
	if p.y > Plan.block_y1() + 0.5:
		return c
	var t := clampf((p.y - Plan.layer_y(2)) / (Plan.block_y1() - Plan.layer_y(2)), 0.0, 1.0)
	var lo := 1.0 - t
	if p.y < Plan.layer_y(2):
		lo += 0.25 * clampf((Plan.layer_y(2) - p.y) / Plan.layer_y(2), 0.0, 1.0)
	# one ramp, not two that cancel: dark below, the teal lift in the upper part (fog eats small steps)
	return c.lerp(Plan.DEEP, GRADE_DEEP * pow(lo, 0.7)).lerp(Plan.TEAL, GRADE_TEAL * smoothstep(0.4, 1.0, t))


func recess_col(p: Vector3, n: Vector3) -> Color:
	return Plan.recess_col(p, n)


func slot_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.8)


func pylon_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.TEAL, PYLON_LIFT).lerp(Plan.EDGE, PYLON_EDGE_LIFT)


func rim_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.DEEP, RIM_DARK)


func frame_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.EDGE, FRAME_LIFT)


func edge_col(p: Vector3, n: Vector3, mix: float) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, mix)


## Dark window glass: near-black with a little of the stone's tone (so it is glass, not a hole).
func glass_col(p: Vector3, n: Vector3) -> Color:
	return GLASS_DARK.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.4)


# ===========================================================================================
# solids

## A thin lighter strip on a vertical edge at (x, d), the edge's two faces looking along
## sign ox (x) and od (d).
func _edge_post(x: float, d: float, ox: float, od: float, y0: float, y1: float, mix: float, w := EDGE_W) -> void:
	var xa := x - ox * w
	var xb := x + ox * EDGE_O
	var da := d - od * w
	var db := d + od * EDGE_O
	box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), Callable(self, "edge_col").bind(mix))


## box() in one corner's mirror: x and d ranges given for the (+, +) corner, mirrored by sx, sd.
func box_c(sx: float, sd: float, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh) -> void:
	box(minf(sx * x0, sx * x1), maxf(sx * x0, sx * x1), y0, y1, minf(sd * d0, sd * d1), maxf(sd * d0, sd * d1), sh)


## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; its sides are cut at the
## y levels in `cuts` so a vertical gradient follows the stops exactly.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.sort()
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


## A closed frustum on the axis: rectangle +-hx0 / +-hd0 at y0 up to +-hx1 / +-hd1 at y1.
func frustum(y0: float, hx0: float, hd0: float, y1: float, hx1: float, hd1: float, sh, top_sh = null) -> void:
	var lo := [Vector3(-hx0, y0, hd0), Vector3(hx0, y0, hd0), Vector3(hx0, y0, -hd0), Vector3(-hx0, y0, -hd0)]
	var hi := [Vector3(-hx1, y1, hd1), Vector3(hx1, y1, hd1), Vector3(hx1, y1, -hd1), Vector3(-hx1, y1, -hd1)]
	var c := Vector3(0.0, 0.5 * (y0 + y1), 0.0)
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = lo[i]
		var bb: Vector3 = lo[j]
		var cc: Vector3 = hi[j]
		var dd: Vector3 = hi[i]
		var n := (bb - a).cross(dd - a).normalized()
		if n.dot((a + cc) * 0.5 - c) < 0.0:
			n = -n
		b.quad(a, bb, cc, dd, sh, n)
	b.quad(hi[0], hi[1], hi[2], hi[3], Plan.DEEP if top_sh == null else top_sh, Vector3.UP)
	b.quad(lo[0], lo[1], lo[2], lo[3], Plan.DEEP, Vector3.DOWN)


## A closed upright prism of `segs` sides round (x, d), radius r (the ducts).
func prism(x: float, d: float, r: float, y0: float, y1: float, sh, segs := 8) -> void:
	var c := Vector3(x, 0.0, -d)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for i in segs:
		var a0 := TAU * (float(i) + 0.5) / float(segs)
		var a1 := TAU * (float(i) + 1.5) / float(segs)
		var p0 := c + Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		var am := 0.5 * (a0 + a1)
		var n := Vector3(cos(am), 0.0, sin(am))
		var ys: Array = [y0]
		for cy in cuts:
			if cy > y0 + 0.05 and cy < y1 - 0.05:
				ys.append(cy)
		ys.sort()
		ys.append(y1)
		for k in ys.size() - 1:
			var ya: float = ys[k]
			var yb: float = ys[k + 1]
			b.quad(Vector3(p0.x, ya, p0.z), Vector3(p1.x, ya, p1.z), Vector3(p1.x, yb, p1.z), Vector3(p0.x, yb, p0.z), sh, n)
		top.append(Vector3(p0.x, y1, p0.z))
		bot.append(Vector3(p0.x, y0, p0.z))
	b.poly(top, Plan.DEEP, Vector3.UP)
	b.poly(bot, Plan.DEEP, Vector3.DOWN)


## A closed wedge (a corbel) under a floor on the SOUTH face: x0..x1, its flat top at y1 reaching
## from the wall plane d_wall out to d_out (d_out < d_wall), its sloped underside running from the
## outer top edge down to the wall at y0; the back face sits d_back behind the wall plane.
func wedge_south(x0: float, x1: float, y0: float, y1: float, d_out: float, d_wall: float, d_back: float, sh) -> void:
	var zo := -d_out
	var zw := -d_wall
	var zb := -(d_wall + d_back)
	# top
	b.quad(Vector3(x0, y1, zo), Vector3(x1, y1, zo), Vector3(x1, y1, zb), Vector3(x0, y1, zb), Plan.DEEP, Kit.N_UP)
	# the sloped underside from (y1, d_out) to (y0, d_wall)
	var dz := zo - zw
	var dy := y1 - y0
	var n := Vector3(0.0, -dz, dy).normalized()
	b.quad(Vector3(x0, y1, zo), Vector3(x1, y1, zo), Vector3(x1, y0, zw), Vector3(x0, y0, zw), sh, n)
	# the back, down to y0 inside the wall, and its bottom
	b.quad(Vector3(x0, y0, zw), Vector3(x1, y0, zw), Vector3(x1, y0, zb), Vector3(x0, y0, zb), Plan.DEEP, Kit.N_DOWN)
	b.quad(Vector3(x0, y0, zb), Vector3(x1, y0, zb), Vector3(x1, y1, zb), Vector3(x0, y1, zb), sh, Kit.N_NORTH)
	# the two sides (a triangle in front of the wall plus a rectangle behind it, as one polygon)
	for s in [[x0, Kit.N_WEST], [x1, Kit.N_EAST]]:
		var x: float = s[0]
		var pts := PackedVector3Array([Vector3(x, y1, zo), Vector3(x, y0, zw), Vector3(x, y0, zb), Vector3(x, y1, zb)])
		b.poly(pts, sh, s[1])


## A lit stretch of a window run on a vertical face: the glass with floor transoms, its warm
## falloff on the wall round it (strongest on the sill) and on the two reveal sides flanking it.
## p0: the bottom-left corner on the face (looking along n), t: unit vector along the face,
## w: the run's width, h: its height, reveal: how deep the reveal sides are (0 = none).
func lit_run(p0: Vector3, t: Vector3, n: Vector3, w: float, h: float, col: Color, inten: float, reveal: float, margin: float) -> void:
	var up := Vector3(0, h, 0)
	var bl := p0 + n * 0.06
	var br := bl + t * w
	b.view_origin = bl + n * 1000.0
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": 1, "rows": maxi(1, int(round(h / 4.2))), "bar": 0.05 / maxf(h, 1.0) * 4.0,
		"intensity": inten, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.5)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var o := p0 + n * 0.03
	var inner := [o, o + t * w, o + t * w + up, o + up]
	var outer := [o - t * margin - Vector3(0, 3.0, 0), o + t * (w + margin) - Vector3(0, 3.0, 0),
		o + t * (w + margin) + up + Vector3(0, 1.5, 0), o - t * margin + up + Vector3(0, 1.5, 0)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	if reveal <= 0.0:
		return
	var w2 := Color(warm.r, warm.g, warm.b, 0.5)
	var w3 := Color(warm.r, warm.g, warm.b, 0.1)
	for s in [0.0, 1.0]:
		var e: Vector3 = p0 + t * (w + margin) * s - t * margin * (1.0 - s) + t * (0.02 if s < 0.5 else -0.02)
		var a0: Vector3 = e - Vector3(0, 1.0, 0)
		var a1: Vector3 = e + up + Vector3(0, 1.0, 0)
		b.view_origin = (a0 + a1) * 0.5 + t * (100.0 if s < 0.5 else -100.0)
		b.overlay_poly(PackedVector3Array([a0, a1, a1 + n * reveal, a0 + n * reveal]), [w2, w2, w3, w3], 1.0, 0.0)
	b.view_origin = bl + n * 1000.0
