extends RefCounted
## THE GARDENS: one TERRACE PIECE of a mountain face at full detail (a test piece for the look,
## the cost and the walk). Statics only:   const Terrace = preload("res://gardens/terrace.gd")
##
## The piece, in the local frame of one face (see Frame): u runs along the face, d into the
## mountain (d 0 = the outer edge of the street shelf), y up from the street floor.
##   street shelf   STREET_DEPTH deep: a planted edge EDGE_D (a planter that is the barrier, with
##                  palms, ferns, flowers and a vine curtain over the drop), a WALK_D walk with
##                  lanterns and bollards, and an ARCADE_D arcade ARCADE_H tall with six shop
##                  fronts (lit window, door, maroon awning, name) and two cafe terraces
##   garden ledges  LEDGES of them above the street, each LEDGE_H[k] up and LEDGE_D deep behind a
##                  BATTER m battered riser: planter edge with vines, a rail, flat doors and a FEW
##                  tall lit windows
##   below          two lower risers LOWER_H tall with a LOWER_LEDGE ledge between
##   corner flight  at the u1 end: a STAIR_W wide flight at STAIR_DEG rising one ledge step, between
##                  planter walls, onto a LANDING that joins ledge 1
##
## LIGHT: plain colours on big faces (a few corner colours, no light Callables), lamp light PAINTED
## as additive radial quads (pool()) on floors, walls and soffits, plants pre-coloured by their
## distance to the nearest lamp. light_sample() builds the same 20 m wall both ways (this model
## and tower/paint.gd's per-vertex shading) for a cost comparison.
##
## WALKING: every barrier is drawn and blocked from the same path (rail_path()); floors, the
## stair ramp and the landing are one trimesh with shared edge corners (Nav). --nav-show draws the
## colliders (floors magenta, blockers cyan).
##
## PLANTS go into their own buffer (plant_buffer()): same surface shader, but not named
## "surfaces", so in the open world they are neither collided nor camera blockers.
##
## Signatures (all static unless in a class):
##   Frame.new(origin: Vector3, along: Vector3, out: Vector3); f.w(u, y, d) -> Vector3; f.nl(a, y, c)
##   piece(b, f: Frame, u0: float, nav: Nav, opts := {}) -> Dictionary     the whole piece, timed
##       per part; returns {"stats": [...], "lamps": [...], "spots": {...}}
##   mass(b, f, u0, u1, ue, us1, ul1)       risers, floors, soffit, caps, stair block
##   arcade(b, f, u0, ue, lamps)            piers, cornice, shop fronts, signs, awnings
##   flats(b, f, u0, ul1)                   ledge doors, few lit windows, ledge planters
##   stair(b, f, ue, us1, ul1)              steps, planter walls, landing furniture
##   edge_plants(b, f, ...) / fern / palm / vine_strand / flower   flat both-sided plant shapes
##   furniture(b, f, u0, ue, lamps)         lanterns, bollards, cafe tables and umbrellas
##   paint_light(b, f, ...)                 additive pools and fans
##   rails(b, f, nav, ...)                  drawn rails + their blockers from the same paths
##   nav_floors(nav, f, ...)                walk colliders
##   pool(b, centre, ax, ay, col, inten, falloff, fog_att)   radial additive quad on any plane
##   hexa(b, corners: Array[8 Vector3], pal)                  closed 8-corner solid, outward normals
##   bar(b, a, c, w, h, col)                                  thin closed bar along a segment
##   light_sample(b, f, u0, nav) -> Dictionary   the 20 m wall twice (standard vs painted), timed

const GPlan = preload("res://gardens/plan.gd")
const GKit = preload("res://gardens/kit.gd")
const Letters = preload("res://press/letters.gd")
const Paint = preload("res://tower/paint.gd")

# -------------------------------------------------------------------------------------------
# parameters of the piece (m, degrees)

const LENGTH := 120.0           ## street length (shop arcade) along the face
const STREET_DEPTH := 18.0      ## the street shelf, edge to shop fronts
const EDGE_D := 4.0             ## planted edge
const WALK_D := 9.0             ## open walk
const ARCADE_D := 5.0           ## arcade depth (STREET_DEPTH = EDGE_D + WALK_D + ARCADE_D)
const ARCADE_H := 5.5           ## arcade soffit above the street (play camera needs > 5.0)
const CORNICE_H := 0.8          ## the arcade beam below the riser
const PIER_STEP := 10.0
const PIER_W := 0.8
const SHOP_W := 20.0            ## one shop = two arcade bays
const LEDGE_H := [11.0, 10.5, 11.5, 10.8]   ## rise to each garden ledge (bottom to top)
const TOP_H := 11.0             ## the riser above the last ledge (the piece is cut there)
const LEDGE_D := 4.0            ## garden ledge depth
const BATTER := 1.0             ## every riser leans back this much over its height
const CORE_BACK := 60.0         ## the back of the test block
const LOWER_H := 12.0           ## risers below the street
const LOWER_LEDGE := 4.0
const STAIR_W := 16.0           ## clear width of the corner flight
const STAIR_WALL := 1.0         ## its planter walls
const STAIR_DEG := 24.0
const STEP_RISE := 0.17
const LANDING := 10.0
const PLANTER_IN_H := 0.75      ## street planter, walk side
const PLANTER_OUT_H := 1.0      ## street planter, drop side (parapet)
const LEDGE_PLANTER_D := 0.8
const LEDGE_PLANTER_H := 0.6
const RAIL_H := 1.1             ## drawn rail
const BLOCK_H := 1.3            ## rail blocker
const LAMP_STEP := 15.0
const LAMP_H := 3.6
const BOLLARD_STEP := 5.0
const FLAT_DOOR_STEP := 14.0
const FLAT_WIN_STEP := 7.0
const FLAT_LIT_SHARE := 0.2     ## share of flat windows that are lit
const LEDGE_LAMP_STEP := 12.0
const SHOPS := ["FLORIST", "CAFE PALMA", "BOOKS", "TAILOR", "CAFE VERDE", "PERFUMES"]
const CAFES := [1, 4]

# -------------------------------------------------------------------------------------------
# colours (gardens/plan.gd palette + a few derived)

const C_RISER_LO := Color("#262c30")
const C_RISER_HI := Color("#353a3c")
const C_FLOOR := Color("#2b2c2b")          ## street floor (lamp-washed by pools)
const C_LEDGE_FLOOR := Color("#1d2326")
const C_SOFFIT := Color("#17191b")
const C_SHOPWALL := Color("#2f2b28")
const C_PIER := Color("#33383a")
const C_PIER_SIDE := Color("#24292c")
const C_CORNICE := Color("#41403e")
const C_PLANTER := Color("#3a3b3a")
const C_PLANTER_SIDE := Color("#2a2f31")
const C_SOIL := Color("#141815")
const C_TREAD := Color("#45433f")
const C_STEP_RISER := Color("#22272a")
const C_RAIL := Color("#0f1315")
const C_TRUNK := Color("#1d1b18")
const C_DOOR := Color("#0d1114")
const C_DARK_GLASS := Color("#131a1f")
const C_FRAME := Color("#1a1f22")
const C_UMBRELLA := Color("#8a7763")
const C_UMBRELLA_UNDER := Color("#5f4c3d")
const C_SIGN := Color("#f4c987")
const C_IRON := Color("#14181a")


# -------------------------------------------------------------------------------------------
# the local frame of a face

class Frame:
	var o: Vector3   ## origin: u 0, d 0 (outer edge of the street shelf), y 0 (street floor)
	var t: Vector3   ## along the face (u)
	var n: Vector3   ## outward normal (d grows against it)

	func _init(p_o: Vector3, p_t: Vector3, p_n: Vector3) -> void:
		o = p_o
		t = p_t.normalized()
		n = p_n.normalized()

	func w(u: float, y: float, d: float) -> Vector3:
		return o + t * u + Vector3.UP * y - n * d

	## a local direction: a along u, y up, c outward
	func nl(a: float, y: float, c: float) -> Vector3:
		return (t * a + Vector3.UP * y + n * c).normalized()


# -------------------------------------------------------------------------------------------
# the walk colliders (one instance per piece)

class Nav:
	const SHOW_FLOOR := "#ff00ff66"
	const SHOW_WALL := "#00ffff55"
	var b
	var tris := PackedVector3Array()
	var shown: Array = []
	var bodies := 0

	func _init(p_b) -> void:
		b = p_b

	## a walkable quad (corners in order) into the trimesh
	func quad(a: Vector3, c: Vector3, e: Vector3, g: Vector3) -> void:
		tris.append_array(PackedVector3Array([a, c, e, a, e, g]))

	## a 1 m box under a flat floor rect (its top 2 cm lower)
	func slab(center_top: Vector3, sx: float, sz: float, basis: Basis = Basis.IDENTITY) -> void:
		var c := center_top - Vector3(0, 0.52, 0)
		b.solid_box(c, Vector3(sx, 1.0, sz), basis)
		bodies += 1
		shown.append(["floor", c, Vector3(sx, 1.0, sz), basis])

	## a ramp wedge 3 m thick under a slope from p0 (foot) to p1 (head)
	func wedge(p0: Vector3, p1: Vector3, width: float) -> void:
		var q0 := p0 - Vector3(0, 0.03, 0)
		var q1 := p1 - Vector3(0, 0.03, 0)
		b.solid_ramp(q0, q1, width, 3.0)
		bodies += 1
		var fwd := (q1 - q0).normalized()
		var xs := fwd.cross(Vector3.UP).normalized()
		var ys := xs.cross(fwd).normalized()
		if ys.y < 0.0:
			ys = -ys
			xs = -xs
		shown.append(["floor", (q0 + q1) * 0.5 - ys * 1.5, Vector3(width, 3.0, q0.distance_to(q1)), Basis(xs, ys, fwd)])

	## a blocker standing on the segment a..c (floor-level points, may slope), h tall, t thick,
	## stretched t/2 past both ends so corners close
	func wall(a: Vector3, c: Vector3, h: float, th: float = 0.3) -> void:
		var v := c - a
		var l := v.length()
		if l < 1e-3:
			return
		var f := v / l
		var side := Vector3.UP.cross(f).normalized()
		var up2 := f.cross(side).normalized()
		var size := Vector3(th, h + 0.2, l + th)
		var center := (a + c) * 0.5 + up2 * ((h + 0.2) * 0.5 - 0.2)
		var bs := Basis(side, up2, f)
		b.solid_box(center, size, bs)
		bodies += 1
		shown.append(["wall", center, size, bs])

	## a furniture / post blocker (axis box standing on the floor point p)
	func post(p: Vector3, sx: float, sz: float, h: float = 1.3) -> void:
		var center := p + Vector3(0, h * 0.5, 0)
		b.solid_box(center, Vector3(sx, h, sz))
		bodies += 1
		shown.append(["wall", center, Vector3(sx, h, sz), Basis.IDENTITY])

	func commit() -> void:
		if tris.is_empty():
			return
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(tris)
		cs.shape = sh
		body.add_child(cs)
		b.root.add_child(body)
		bodies += 1

	## --nav-show: floors magenta (trimesh + box tops), blockers cyan (all faces)
	func draw_show() -> void:
		var vo: Vector3 = b.view_origin
		var lift := Vector3(0, 0.06, 0)
		for i in range(0, tris.size(), 3):
			var tp := PackedVector3Array([tris[i] + lift, tris[i + 1] + lift, tris[i + 2] + lift])
			b.view_origin = (tp[0] + tp[1] + tp[2]) / 3.0 + Vector3(0, 100, 0)
			b.overlay_poly(tp, [SHOW_FLOOR], 1.0, 0.0)
		for bx in shown:
			var kind: String = bx[0]
			var c: Vector3 = bx[1]
			var s: Vector3 = (bx[2] as Vector3) * 0.5
			var bs: Basis = bx[3]
			var corners: Array = []
			for k in 8:
				var o := Vector3(s.x * (1 if k & 1 else -1), s.y * (1 if k & 2 else -1), s.z * (1 if k & 4 else -1))
				corners.append(c + bs * o)
			var faces: Array = [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]
			var col := SHOW_WALL
			if kind != "wall":
				faces = [[2, 3, 7, 6]]
				col = SHOW_FLOOR
				for k in 8:
					corners[k] = (corners[k] as Vector3) + Vector3(0, 0.09, 0)
			for fc in faces:
				var pts := PackedVector3Array([corners[fc[0]], corners[fc[1]], corners[fc[2]], corners[fc[3]]])
				var mid := (pts[0] + pts[2]) * 0.5
				b.view_origin = mid + (mid - c) * 100.0
				b.overlay_poly(pts, [col], 1.0, 0.0)
		b.view_origin = vo


# -------------------------------------------------------------------------------------------
# heights and depths of the piece

static func ledge_y(k: int) -> float:   ## k 1..4; 0 = the street
	var y := 0.0
	for i in k:
		y += float(LEDGE_H[i])
	return y


static func top_y() -> float:
	return ledge_y(LEDGE_H.size()) + TOP_H


static func arcade_front() -> float:
	return EDGE_D + WALK_D


static func ledge_out(k: int) -> float:  ## outer edge of ledge k (1..)
	return arcade_front() + BATTER + float(k - 1) * (LEDGE_D + BATTER)


static func ledge_in(k: int) -> float:
	return ledge_out(k) + LEDGE_D


static func stair_run() -> float:
	return float(LEDGE_H[0]) / tan(deg_to_rad(STAIR_DEG))


## The stair's walk band (d) and its walls.
static func stair_d0() -> float:
	return arcade_front() - STAIR_WALL - STAIR_W     ## -4 with the defaults


static func stair_d1() -> float:
	return arcade_front() - STAIR_WALL               ## 12


## A repeatable pseudo-random number 0..1 from (i, salt).
static func _h(i: int, salt: int) -> float:
	var x := sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return x - floor(x)


## How much lamp light reaches u (0..1) from the lamps at u positions `lamps`.
static func lamp_k(u: float, lamps: Array, reach: float = 6.0) -> float:
	var k := 0.0
	for lu in lamps:
		var du := (u - float(lu)) / reach
		k = maxf(k, 1.0 / (1.0 + du * du))
	return k


# -------------------------------------------------------------------------------------------
# primitives

## A closed solid from 8 world corners (0-3 bottom ring, 4-7 top ring, same order). Normals point
## away from the centroid. pal: a Color, or {front, side, top, bottom, back} chosen by the face
## normal against f (f may be null: then by world up only).
static func hexa(b, c: Array, pal, f: Frame = null) -> void:
	var cen := Vector3.ZERO
	for p in c:
		cen += p as Vector3
	cen /= 8.0
	var faces := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	for fc in faces:
		var pts := PackedVector3Array([c[fc[0]], c[fc[1]], c[fc[2]], c[fc[3]]])
		var nn: Vector3 = (pts[2] - pts[0]).cross(pts[3] - pts[1])
		if nn.length_squared() < 1e-10:
			continue
		nn = nn.normalized()
		if nn.dot((pts[0] + pts[1] + pts[2] + pts[3]) * 0.25 - cen) < 0.0:
			nn = -nn
		b.quad(pts[0], pts[1], pts[2], pts[3], _pick(pal, nn, f), nn)


static func _pick(pal, nn: Vector3, f: Frame) -> Color:
	if pal is Color:
		return pal
	var d: Dictionary = pal
	if nn.y > 0.7:
		return d.get("top", d["front"])
	if nn.y < -0.7:
		return d.get("bottom", d.get("top", d["front"]))
	if f != null:
		var c := nn.dot(f.n)
		if c > 0.5:
			return d["front"]
		if c < -0.5:
			return d.get("back", d.get("side", d["front"]))
	return d.get("side", d["front"])


## A closed box in the local frame.
static func lbox(b, f: Frame, u0: float, u1: float, y0: float, y1: float, d0: float, d1: float, pal) -> void:
	hexa(b, [f.w(u0, y0, d0), f.w(u1, y0, d0), f.w(u1, y0, d1), f.w(u0, y0, d1),
		f.w(u0, y1, d0), f.w(u1, y1, d0), f.w(u1, y1, d1), f.w(u0, y1, d1)], pal, f)


## A thin closed bar of w x h section from a to c (world).
static func bar(b, a: Vector3, c: Vector3, w: float, h: float, col: Color) -> void:
	var v := c - a
	if v.length_squared() < 1e-8:
		return
	var fw := v.normalized()
	var side := Vector3.UP.cross(fw)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized() * (w * 0.5)
	var up2 := fw.cross(side.normalized()).normalized() * (h * 0.5)
	hexa(b, [a - side - up2, a + side - up2, c + side - up2, c - side - up2,
		a - side + up2, a + side + up2, c + side + up2, c - side + up2], col)


## A radial additive quad (soft round light, falls off to 0 at the rim) on any plane: centre,
## half axes ax and ay. Painted light for floors, walls, soffits.
static func pool(b, centre: Vector3, ax: Vector3, ay: Vector3, col: Color, inten: float, falloff := 1.6, fog_att := 0.8) -> void:
	var nn := ax.cross(ay).normalized()
	var cc := col
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, fog_att)
	var p0 := centre - ax - ay
	var p1 := centre + ax - ay
	var p2 := centre + ax + ay
	var p3 := centre - ax + ay
	for tq in [[p0, p1, p2, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [p0, p2, p3, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(tq[0], nn, cc, tq[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(tq[1], nn, cc, tq[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(tq[2], nn, cc, tq[5], Vector2.ZERO, cu0)


## Both sides of a planar quad (plants: the surface shader culls back faces).
static func two_sided(b, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var nn := (p2 - p0).cross(p3 - p1)
	if nn.length_squared() < 1e-10:
		return
	nn = nn.normalized()
	b.quad(p0, p1, p2, p3, col, nn)
	b.quad(p0, p1, p2, p3, col.darkened(0.12), -nn)


static func two_tri(b, p0: Vector3, p1: Vector3, p2: Vector3, col: Color) -> void:
	var nn := (p1 - p0).cross(p2 - p0)
	if nn.length_squared() < 1e-10:
		return
	nn = nn.normalized()
	b.tri(p0, p1, p2, col, nn)
	b.tri(p0, p1, p2, col.darkened(0.12), -nn)


# -------------------------------------------------------------------------------------------
# plants (flat shapes, both sides, into the plant buffer)

static func plant_buffer(b):
	return b.custom_buffer(b.mats["surface"])


## A leaf colour: lit by lamp amount k (0..1), varied by the sk v (0..1).
static func leaf(k: float, v: float) -> Color:
	var dark := GPlan.LEAF_SHADOW.lerp(GPlan.LEAF_MID, v)
	var lit := GPlan.LEAF_UP.lerp(GPlan.LEAF_HI, v * 0.7)
	return dark.lerp(lit, clampf(k, 0.0, 1.0))


## A fern: `blades` arching blades from p, radius r, height h.
static func fern(b, p: Vector3, r: float, h: float, k: float, sk: int, blades := 7) -> void:
	for i in blades:
		var a := TAU * (float(i) + _h(sk, i) * 0.6) / float(blades)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var rr := r * (0.7 + 0.5 * _h(sk + i, 3))
		var hh := h * (0.7 + 0.5 * _h(sk + i, 4))
		var mid := p + dir * rr * 0.45 + Vector3(0, hh, 0)
		var tip := p + dir * rr + Vector3(0, hh * 0.45, 0)
		var w := rr * 0.16
		var col := leaf(k * (0.75 + 0.5 * _h(sk, i + 9)), _h(sk + i, 7))
		two_sided(b, p + side * w * 0.3, p - side * w * 0.3, mid - side * w, mid + side * w, col)
		two_tri(b, mid + side * w, mid - side * w, tip, col.lightened(0.05))


## A palm: trunk of height h leaning along lean, crown of fronds of length fl.
static func palm(b, p: Vector3, h: float, fl: float, k: float, sk: int, lean := Vector3.ZERO) -> void:
	var top := p + Vector3(0, h, 0) + lean
	var segs := 4
	var prev := p
	for s in segs:
		var t1 := float(s + 1) / float(segs)
		var q := p + Vector3(0, h * t1, 0) + lean * (t1 * t1)
		var r0 := lerpf(0.32, 0.18, float(s) / float(segs))
		var r1 := lerpf(0.32, 0.18, t1)
		var e0 := [Vector3(-r0, 0, -r0), Vector3(r0, 0, -r0), Vector3(r0, 0, r0), Vector3(-r0, 0, r0)]
		var e1 := [Vector3(-r1, 0, -r1), Vector3(r1, 0, -r1), Vector3(r1, 0, r1), Vector3(-r1, 0, r1)]
		for j in 4:
			var jn := (j + 1) % 4
			var a0: Vector3 = prev + e0[j]
			var a1: Vector3 = prev + e0[jn]
			var a2: Vector3 = q + e1[jn]
			var a3: Vector3 = q + e1[j]
			var nn := ((a0 + a1) * 0.5 - prev)
			nn.y = 0.0
			b.quad(a0, a1, a2, a3, C_TRUNK.lerp(GPlan.WARM_DIM, k * 0.25 * (1.0 - t1)), nn.normalized())
		prev = q
	var fronds := 9
	for i in fronds:
		var a := TAU * (float(i) + _h(sk, i + 20) * 0.5) / float(fronds)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var ln := fl * (0.8 + 0.35 * _h(sk + i, 21))
		var droop := 0.5 + 0.8 * _h(sk + i, 22)
		var p1 := top + dir * ln * 0.45 + Vector3(0, ln * 0.18, 0)
		var p2 := top + dir * ln + Vector3(0, -ln * 0.35 * droop, 0)
		var col := leaf(k * (0.55 + 0.6 * _h(sk, i + 30)), _h(sk + i, 23))
		# spine as two blades, then leaflets along it
		var w := ln * 0.06
		two_sided(b, top + side * w * 0.4, top - side * w * 0.4, p1 - side * w, p1 + side * w, col)
		two_tri(b, p1 + side * w, p1 - side * w, p2, col)
		for s in 4:
			var t := 0.25 + 0.17 * float(s)
			var sp := top.lerp(p1, t * 2.0) if t < 0.5 else p1.lerp(p2, (t - 0.5) * 2.0)
			var lf := ln * 0.22 * (1.0 - t * 0.6)
			var fw := dir * lf * 0.55 + Vector3(0, -lf * 0.5, 0)
			two_tri(b, sp, sp + side * lf + fw, sp + dir * lf * 0.35, col.darkened(0.06))
			two_tri(b, sp, sp - side * lf + fw, sp + dir * lf * 0.35, col.darkened(0.1))


## One vine strand hanging from top (world) down length ln, in front of a face whose outward
## normal is nn; lean: how far the face comes out per metre of drop (batter).
static func vine_strand(b, top: Vector3, ln: float, nn: Vector3, lean: float, k: float, sk: int) -> void:
	var side := Vector3.UP.cross(nn).normalized()
	var leaf_h := 0.38
	var n_l := int(ceil(ln / leaf_h))
	for i in n_l:
		var y := float(i) * leaf_h
		var w := 0.2 + 0.16 * _h(sk, i) * (1.0 - y / maxf(ln, 0.1) * 0.5)
		var sx := (_h(sk + i, 5) - 0.5) * 0.18
		var c := top + nn * (lean * y + 0.12) + side * sx - Vector3(0, y, 0)
		var col := leaf(k * (1.0 - y / maxf(ln, 1.0) * 0.6), _h(sk + i, 6))
		var p0 := c
		var p1 := c + side * w * 0.5 - Vector3(0, leaf_h * 0.55, 0)
		var p2 := c - Vector3(0, leaf_h * 1.15, 0)
		var p3 := c - side * w * 0.5 - Vector3(0, leaf_h * 0.55, 0)
		b.quad(p0, p1, p2, p3, col, nn)


## A vine curtain: strands strands hanging along the face from u0 to u1 (local), from the edge
## (d_edge, y_edge) down; max length ln.
static func vine_curtain(b, f: Frame, u0: float, u1: float, d_edge: float, y_edge: float, ln: float, lamps: Array, sk: int, y_min := -1e9, sparse := 1.0) -> int:
	var count := 0
	var u := u0
	var i := 0
	while u < u1:
		var clump := 1.0 + 4.5 * _h(sk, i) * _h(sk, i + 3)
		var gap := (0.6 + 4.5 * _h(sk, i + 50) * _h(sk, i + 51)) * sparse
		var cl := ln * (0.45 + 0.55 * _h(sk, i + 11))
		var strands := int(clump / 0.32)
		for s in strands:
			var us := u + float(s) * 0.32 + (_h(sk + s, i) - 0.5) * 0.15
			if us > u1:
				break
			var l := cl * (0.25 + 0.75 * _h(sk + s * 3, i + 7))
			l = minf(l, y_edge - y_min)
			if l < 0.4:
				continue
			vine_strand(b, f.w(us, y_edge + 0.1, d_edge), l, f.n, BATTER / 11.0, lamp_k(us, lamps), sk * 31 + i * 7 + s)
			count += 1
		u += clump + gap
		i += 1
	return count


## Maroon flowers: a few small diamonds round p.
static func flowers(b, p: Vector3, k: float, sk: int) -> void:
	for i in 4:
		var a := TAU * _h(sk, i)
		var q := p + Vector3(cos(a) * 0.35, 0.15 + 0.2 * _h(sk, i + 3), sin(a) * 0.35)
		var col := GPlan.FLOWER_DIM.lerp(GPlan.FLOWER, clampf(k + 0.2, 0.0, 1.0))
		var s := 0.13
		two_sided(b, q + Vector3(-s, 0, 0), q + Vector3(0, -s, 0), q + Vector3(s, 0, 0), q + Vector3(0, s, 0), col)


## A planted bed between u0..u1 at depth d0..d1 (local), soil top y: ferns, flowers, a palm every
## palm_step (0 = none).
static func bed(b, f: Frame, u0: float, u1: float, d0: float, d1: float, y: float, lamps: Array, sk: int, fern_step := 1.1, palm_step := 0.0, palm_h := 7.0) -> Dictionary:
	var nf := 0
	var np := 0
	var u := u0 + 0.5
	var i := 0
	while u < u1 - 0.3:
		var dd := lerpf(d0 + 0.4, d1 - 0.4, _h(sk, i))
		var k := lamp_k(u, lamps)
		fern(b, f.w(u, y, dd), 0.8 + 0.5 * _h(sk, i + 1), 0.55 + 0.4 * _h(sk, i + 2), k, sk * 13 + i)
		nf += 1
		if _h(sk, i + 77) < 0.22:
			flowers(b, f.w(u + 0.3, y + 0.25, dd), k, sk * 7 + i)
		u += fern_step * (0.75 + 0.5 * _h(sk, i + 5))
		i += 1
	if palm_step > 0.0:
		var pu := u0 + palm_step * 0.5
		var j := 0
		while pu < u1:
			var pk := lamp_k(pu, lamps, 8.0)
			var lean := f.n * (0.4 + 0.8 * _h(sk, j + 90)) + f.t * ((_h(sk, j + 91) - 0.5) * 1.2)
			palm(b, f.w(pu, y, (d0 + d1) * 0.5), palm_h * (0.8 + 0.4 * _h(sk, j + 92)), palm_h * 0.42, pk, sk * 5 + j, lean)
			np += 1
			pu += palm_step * (0.8 + 0.4 * _h(sk, j + 93))
			j += 1
	return {"ferns": nf, "palms": np}


# -------------------------------------------------------------------------------------------
# the mass: risers, floors, soffit, caps, the stair block

## Extrude the closed outline (local (d, y) points, segment colours) from u0 to u1, with caps.
static func extrude(b, f: Frame, pts: Array, cols: Array, u0: float, u1: float, caps := true) -> void:
	var area := 0.0
	var m := pts.size()
	for i in m:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % m]
		area += p.x * q.y - q.x * p.y
	for i in m:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % m]
		var e := q - p
		var nd := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		nd = nd.normalized()
		var nw := (-f.n * nd.x + Vector3.UP * nd.y).normalized()
		var col = cols[i]
		if col == null:
			continue
		b.quad(f.w(u0, p.y, p.x), f.w(u1, p.y, p.x), f.w(u1, q.y, q.x), f.w(u0, q.y, q.x), col, nw)
	if caps:
		var c0 := PackedVector3Array()
		var c1 := PackedVector3Array()
		for p in pts:
			c0.append(f.w(u0, (p as Vector2).y, (p as Vector2).x))
			c1.append(f.w(u1, (p as Vector2).y, (p as Vector2).x))
		b.poly(c0, GPlan.CONC_SHADE_LO, -f.t)
		b.poly(c1, GPlan.CONC_SHADE_LO, f.t)


static func _riser(y0: float, y1: float) -> Dictionary:
	return {"all": C_RISER_LO, "vgrad": [y0, y1, C_RISER_LO, C_RISER_HI, 1.0]}


## The upper stack from ledge 1 up (shared by the arcade range and the stair bay): points from
## (arcade front, ARCADE_H) round the top to the back.
static func _upper(pts: Array, cols: Array, f: Frame) -> void:
	var nl := LEDGE_H.size()
	pts.append(Vector2(arcade_front(), ARCADE_H))
	cols.append({"all": C_RISER_LO, "vgrad": [f.o.y + ARCADE_H, f.o.y + ledge_y(1), C_RISER_LO, C_RISER_HI, 1.0]})
	for k in range(1, nl + 1):
		pts.append(Vector2(ledge_out(k), ledge_y(k)))
		cols.append(C_LEDGE_FLOOR)
		pts.append(Vector2(ledge_in(k), ledge_y(k)))
		var ytop := ledge_y(k + 1) if k < nl else top_y()
		cols.append(_riser(f.o.y + ledge_y(k), f.o.y + ytop))
	pts.append(Vector2(ledge_in(nl) + BATTER, top_y()))
	cols.append(GPlan.DEEP)
	pts.append(Vector2(CORE_BACK, top_y()))
	cols.append(GPlan.DEEP)


static func mass(b, f: Frame, u0: float, ue: float, us1: float, ul1: float) -> void:
	var y0 := f.o.y
	# arcade range u0..ue
	var pts: Array = [Vector2(-2.0 * BATTER - LOWER_LEDGE, -2.0 * LOWER_H), Vector2(-BATTER - LOWER_LEDGE, -LOWER_H),
		Vector2(-BATTER, -LOWER_H), Vector2(0, 0), Vector2(STREET_DEPTH, 0), Vector2(STREET_DEPTH, ARCADE_H)]
	var cols: Array = [_riser(y0 - 2.0 * LOWER_H, y0 - LOWER_H), C_LEDGE_FLOOR, _riser(y0 - LOWER_H, y0), C_FLOOR,
		C_SHOPWALL, C_SOFFIT]
	_upper(pts, cols, f)
	pts.append(Vector2(CORE_BACK, -2.0 * LOWER_H))
	cols.append(GPlan.DEEP)   # bottom
	# the segment (STREET_DEPTH, ARCADE_H) -> (arcade_front, ARCADE_H) is the soffit; it is cols[5]
	extrude(b, f, pts, cols, u0, ue)
	# the bay behind the stair: from the arcade front back
	var bp: Array = [Vector2(arcade_front(), -2.0 * LOWER_H)]
	var bc: Array = [_riser(y0 - 2.0 * LOWER_H, y0 + ARCADE_H)]
	_upper(bp, bc, f)
	bp.append(Vector2(CORE_BACK, -2.0 * LOWER_H))
	bc.append(GPlan.DEEP)
	extrude(b, f, bp, bc, ue - 0.02, ul1)
	# the stair block: front at stair_d0 - STAIR_WALL + 0.1, top = the stair line and the landing
	var dfr := stair_d0() - STAIR_WALL + 0.1
	var h1 := float(LEDGE_H[0])
	var yb := -2.0 * LOWER_H
	var dfa := func(y: float) -> float: return dfr - BATTER * (h1 - y) / (h1 - yb)
	var fr := PackedVector3Array([f.w(ue, yb, dfa.call(yb)), f.w(ul1, yb, dfa.call(yb)),
		f.w(ul1, h1, dfr), f.w(us1, h1, dfr), f.w(ue, 0, dfa.call(0.0))])
	b.poly(fr, _riser(y0 + yb, y0 + h1), f.nl(0, BATTER / (h1 - yb), 1.0))
	# west and east faces of the block
	b.poly(PackedVector3Array([f.w(ue, yb, dfa.call(yb)), f.w(ue, 0, dfa.call(0.0)), f.w(ue, 0, arcade_front() + 0.5),
		f.w(ue, yb, arcade_front() + 0.5)]), GPlan.CONC_SHADE_LO, -f.t)
	b.poly(PackedVector3Array([f.w(ul1, yb, dfa.call(yb)), f.w(ul1, h1, dfr), f.w(ul1, h1, ledge_out(1)),
		f.w(ul1, yb, ledge_out(1))]), GPlan.CONC_SHADE_LO, f.t)
	# landing floor (joins ledge 1)
	b.quad(f.w(us1, h1, dfr), f.w(ul1, h1, dfr), f.w(ul1, h1, ledge_out(1) + 0.02), f.w(us1, h1, ledge_out(1) + 0.02), C_FLOOR, Vector3.UP)
	# the street floor's cut ends get a cornice band along the outer edge (the shelf's lip)
	lbox(b, f, u0, ue, -0.55, 0.02, -0.25, 0.2, {"front": C_CORNICE, "top": C_FLOOR, "side": C_PIER_SIDE})


# -------------------------------------------------------------------------------------------
# the arcade and the shops

static func arcade(b, f: Frame, u0: float, ue: float, _lamps: Array, stats: Dictionary) -> void:
	var af := arcade_front()
	var back := STREET_DEPTH
	# cornice beam along the arcade front
	lbox(b, f, u0, ue, ARCADE_H - 0.25, ARCADE_H + CORNICE_H, af - 0.35, af + 0.4, {"front": C_CORNICE, "side": C_PIER_SIDE, "top": C_LEDGE_FLOOR, "bottom": C_SOFFIT})
	# piers
	var u := u0 + PIER_W * 0.5 + 0.05
	var np := 0
	while u <= ue - PIER_W * 0.5:
		lbox(b, f, u - PIER_W * 0.5, u + PIER_W * 0.5, 0.0, ARCADE_H, af - 0.1, af + PIER_W - 0.1, {"front": C_PIER, "side": C_PIER_SIDE, "top": C_SOFFIT})
		# pier base and capital (small relief only at piers)
		lbox(b, f, u - PIER_W * 0.6, u + PIER_W * 0.6, 0.0, 0.45, af - 0.2, af + PIER_W, {"front": C_CORNICE, "side": C_PIER_SIDE, "top": C_PIER})
		np += 1
		u += PIER_STEP
	stats["piers"] = np
	# shops
	var shop_n := 0
	for i in SHOPS.size():
		var s := u0 + float(i) * SHOP_W
		if s + SHOP_W > ue + 0.01:
			break
		shop_front(b, f, s, back, String(SHOPS[i]), CAFES.has(i), i)
		shop_n += 1
	stats["shops"] = shop_n


static func shop_front(b, f: Frame, s: float, back: float, nm: String, cafe: bool, i: int) -> void:
	var dw := back - 0.04
	var out := f.nl(0, 0, 1)
	# window: wide, lit, mullions; a stone frame round it
	var w0 := s + 2.0
	var w1 := s + 13.0
	lbox(b, f, w0 - 0.35, w1 + 0.35, 0.0, 4.35, dw - 0.25, back + 0.2, {"front": C_CORNICE, "side": C_PIER_SIDE, "top": C_PIER})
	GKit.pane(b, f.w(w0, 0.55, dw - 0.27), f.w(w1, 0.55, dw - 0.27), f.w(w1, 4.0, dw - 0.27), f.w(w0, 4.0, dw - 0.27), out,
		{"color": GPlan.SHOP, "cols": 4, "rows": 2, "bar": 0.025, "intensity": 0.95 if cafe else 0.8, "bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.1})
	# silhouettes inside, just in front of the glass (fake depth)
	var dz := dw - 0.3
	var col_in := Color("#2a1d14")
	if cafe:
		for g in 4:
			var gu := w0 + 1.3 + float(g) * 2.6 + _h(i, g) * 0.6
			# a seated guest: head and shoulders, table edge
			b.quad(f.w(gu - 0.32, 0.55, dz), f.w(gu + 0.32, 0.55, dz), f.w(gu + 0.26, 1.35, dz), f.w(gu - 0.26, 1.35, dz), col_in, out)
			b.quad(f.w(gu - 0.13, 1.35, dz), f.w(gu + 0.13, 1.35, dz), f.w(gu + 0.13, 1.7, dz), f.w(gu - 0.13, 1.7, dz), col_in, out)
			b.quad(f.w(gu + 0.4, 0.55, dz), f.w(gu + 1.3, 0.55, dz), f.w(gu + 1.3, 1.05, dz), f.w(gu + 0.4, 1.05, dz), col_in, out)
		# hanging lamps
		for g in 3:
			var lu := w0 + 2.0 + float(g) * 3.6
			b.quad(f.w(lu - 0.45, 3.2, dz), f.w(lu + 0.45, 3.2, dz), f.w(lu + 0.2, 3.45, dz), f.w(lu - 0.2, 3.45, dz), GPlan.HOT_CORE, out)
	else:
		for g in 3:
			var gu := w0 + 1.6 + float(g) * 3.7 + _h(i, g + 5) * 0.8
			var hh := 1.1 + 1.2 * _h(i, g + 8)
			b.quad(f.w(gu - 0.6, 0.55, dz), f.w(gu + 0.6, 0.55, dz), f.w(gu + 0.45, 0.55 + hh, dz), f.w(gu - 0.45, 0.55 + hh, dz), col_in, out)
			b.quad(f.w(gu - 0.18, 0.55 + hh, dz), f.w(gu + 0.18, 0.55 + hh, dz), f.w(gu + 0.18, 0.95 + hh, dz), f.w(gu - 0.18, 0.95 + hh, dz), col_in, out)
	# door with a lit transom
	var d0 := s + 14.6
	var d1 := s + 16.4
	lbox(b, f, d0 - 0.3, d1 + 0.3, 0.0, 3.6, dw - 0.2, back + 0.2, {"front": C_CORNICE, "side": C_PIER_SIDE, "top": C_PIER})
	b.quad(f.w(d0, 0.0, dw - 0.22), f.w(d1, 0.0, dw - 0.22), f.w(d1, 2.7, dw - 0.22), f.w(d0, 2.7, dw - 0.22), C_DOOR, out)
	GKit.pane(b, f.w(d0, 2.82, dw - 0.23), f.w(d1, 2.82, dw - 0.23), f.w(d1, 3.38, dw - 0.23), f.w(d0, 3.38, dw - 0.23), out,
		{"color": GPlan.WARM, "cols": 3, "rows": 1, "bar": 0.04, "intensity": 0.7})
	# awning: maroon, sloping out, with a valance; underside darker
	var a0 := s + 1.5
	var a1 := s + 13.5
	var top := 4.75
	var lo := 3.95
	var reach := 1.7
	var slope_n := (f.n * (top - lo) + Vector3.UP * reach).normalized()
	b.quad(f.w(a0, top, dw - 0.2), f.w(a1, top, dw - 0.2), f.w(a1, lo, dw - 0.2 - reach), f.w(a0, lo, dw - 0.2 - reach), GPlan.AWNING, slope_n)
	b.quad(f.w(a0, top, dw - 0.2), f.w(a1, top, dw - 0.2), f.w(a1, lo, dw - 0.2 - reach), f.w(a0, lo, dw - 0.2 - reach), Color("#3a2220"), -slope_n)
	lbox(b, f, a0, a1, lo - 0.38, lo, dw - 0.24 - reach, dw - 0.18 - reach, {"front": GPlan.AWNING.lightened(0.06), "side": Color("#4a2b28"), "back": Color("#3a2220"), "top": GPlan.AWNING})
	# side cheeks of the awning
	b.tri(f.w(a0, top, dw - 0.2), f.w(a0, lo, dw - 0.2 - reach), f.w(a0, lo, dw - 0.2), Color("#4a2b28"), -f.t)
	b.tri(f.w(a1, top, dw - 0.2), f.w(a1, lo, dw - 0.2 - reach), f.w(a1, lo, dw - 0.2), Color("#4a2b28"), f.t)
	# the name on the fascia above the awning
	var lh := 0.62
	var wl := Letters.width(nm, lh, {})
	var wide := minf(1.0, 10.5 / maxf(wl, 0.01))
	Letters.emit(b, nm, f.w((w0 + w1) * 0.5, 4.82, dw - 0.3), out, lh, C_SIGN, {"wide": wide})


# -------------------------------------------------------------------------------------------
# the garden ledges: doors, few lit windows, planters, rails (drawn here, blocked in rails())

static func flats(b, f: Frame, u0: float, ul1: float, us1: float, _lamps: Array, stats: Dictionary) -> void:
	var nl := LEDGE_H.size()
	var lit := 0
	var dark := 0
	var doors := 0
	for k in range(1, nl + 1):
		var yk := ledge_y(k)
		var ytop := ledge_y(k + 1) if k < nl else top_y()
		var hr := ytop - yk
		var din := ledge_in(k)
		var u_end := ul1
		var u := u0 + 4.0 + 3.0 * float(k % 2)
		var j := 0
		while u < u_end - 2.0:
			var is_door := (j % 2) == 0
			var w := 1.5 if is_door else 1.0
			var h := 2.7 if is_door else 3.4
			var yb := 0.0 if is_door else 0.7
			var e0 := (yb) / hr * BATTER
			var e1 := (yb + h) / hr * BATTER
			var dd0 := din + e0 - 0.06
			var dd1 := din + e1 - 0.06
			var nn := f.nl(0, BATTER / hr, 1.0)
			# frame (a shallow stone surround)
			b.quad(f.w(u - w * 0.5 - 0.22, yk + yb - 0.1, dd0 + 0.02), f.w(u + w * 0.5 + 0.22, yk + yb - 0.1, dd0 + 0.02),
				f.w(u + w * 0.5 + 0.22, yk + yb + h + 0.3, dd1 + 0.02), f.w(u - w * 0.5 - 0.22, yk + yb + h + 0.3, dd1 + 0.02), C_FRAME, nn)
			if is_door:
				b.quad(f.w(u - w * 0.5, yk, dd0), f.w(u + w * 0.5, yk, dd0), f.w(u + w * 0.5, yk + h, dd1), f.w(u - w * 0.5, yk + h, dd1), C_DOOR, nn)
				doors += 1
			elif _h(k * 100 + j, 41) < FLAT_LIT_SHARE:
				GKit.pane(b, f.w(u - w * 0.5, yk + yb, dd0 - 0.01), f.w(u + w * 0.5, yk + yb, dd0 - 0.01),
					f.w(u + w * 0.5, yk + yb + h, dd1 - 0.01), f.w(u - w * 0.5, yk + yb + h, dd1 - 0.01), nn,
					{"color": GPlan.WARM, "cols": 1, "rows": 3, "bar": 0.03, "intensity": 0.85, "bottom_boost": 0.2})
				lit += 1
			else:
				b.quad(f.w(u - w * 0.5, yk + yb, dd0 - 0.01), f.w(u + w * 0.5, yk + yb, dd0 - 0.01),
					f.w(u + w * 0.5, yk + yb + h, dd1 - 0.01), f.w(u - w * 0.5, yk + yb + h, dd1 - 0.01), C_DARK_GLASS, nn)
				dark += 1
			u += FLAT_WIN_STEP * (0.85 + 0.3 * _h(k, j + 60))
			j += 1
		# planter on the outer edge; it ends at the landing on ledge 1
		var pu1 := us1 if k == 1 else ul1
		var dout := ledge_out(k)
		lbox(b, f, u0, pu1, yk - 0.3, yk + LEDGE_PLANTER_H, dout - 0.15, dout + LEDGE_PLANTER_D,
			{"front": C_PLANTER, "side": C_PLANTER_SIDE, "top": C_SOIL, "back": C_PLANTER_SIDE})
	stats["flat_windows_lit"] = lit
	stats["flat_windows_dark"] = dark
	stats["flat_doors"] = doors


# -------------------------------------------------------------------------------------------
# the street edge planter

static func street_planter(b, f: Frame, u0: float, ue: float) -> void:
	# drop-side parapet, bed, walk-side wall
	lbox(b, f, u0, ue, -0.35, PLANTER_OUT_H, -0.2, 0.35, {"front": C_PLANTER_SIDE, "side": C_PLANTER_SIDE, "top": C_PLANTER, "back": C_PLANTER_SIDE})
	lbox(b, f, u0, ue, -0.05, 0.5, 0.3, EDGE_D - 0.35, {"front": C_SOIL, "top": C_SOIL})
	lbox(b, f, u0, ue, -0.05, PLANTER_IN_H, EDGE_D - 0.4, EDGE_D, {"front": C_PLANTER_SIDE, "back": C_PLANTER, "side": C_PLANTER_SIDE, "top": C_PLANTER})


# -------------------------------------------------------------------------------------------
# the corner flight

static func stair(b, f: Frame, ue: float, us1: float, ul1: float, stats: Dictionary) -> void:
	var h1 := float(LEDGE_H[0])
	var n := int(round(h1 / STEP_RISE))
	var rise := h1 / float(n)
	var run := (us1 - ue) / float(n)
	var sd0 := stair_d0()
	var sd1 := stair_d1()
	var dn := -f.t   # risers face down the flight
	for i in n:
		var ua := ue + float(i) * run
		var ya := float(i) * rise
		# riser i (from ya to ya + rise at ua), tread on top to ua + run
		b.quad(f.w(ua, ya, sd0 - 0.05), f.w(ua, ya, sd1 + 0.05), f.w(ua, ya + rise, sd1 + 0.05), f.w(ua, ya + rise, sd0 - 0.05), C_STEP_RISER, dn)
		var tcol := C_TREAD if i % 2 == 0 else C_TREAD.darkened(0.04)
		b.quad(f.w(ua, ya + rise, sd0 - 0.05), f.w(ua, ya + rise, sd1 + 0.05), f.w(ua + run, ya + rise, sd1 + 0.05), f.w(ua + run, ya + rise, sd0 - 0.05), tcol, Vector3.UP)
	stats["steps"] = n
	# planter walls: outer (drop side) and inner (riser side), following the slope, 0.9 m above
	var dfo := sd0 - STAIR_WALL
	# outer wall: from the stair foot (turning the corner back to the street planter) to the landing end
	lbox(b, f, ue - 0.4, ue + 0.6, -0.35, PLANTER_OUT_H, dfo, 0.35, {"front": C_PLANTER_SIDE, "side": C_PLANTER, "top": C_PLANTER})
	hexa(b, [f.w(ue, -0.5, dfo), f.w(us1, h1 - 0.5, dfo), f.w(us1, h1 - 0.5, sd0), f.w(ue, -0.5, sd0),
		f.w(ue, 0.95, dfo), f.w(us1, h1 + 0.95, dfo), f.w(us1, h1 + 0.95, sd0), f.w(ue, 0.95, sd0)],
		{"front": C_PLANTER_SIDE, "side": C_PLANTER, "top": C_PLANTER, "back": C_PLANTER}, f)
	lbox(b, f, us1 - 0.02, ul1, h1 - 0.5, h1 + 0.95, dfo, sd0, {"front": C_PLANTER_SIDE, "side": C_PLANTER, "top": C_PLANTER, "back": C_PLANTER})
	# landing end parapet (the cut end of the piece)
	lbox(b, f, ul1 - 0.6, ul1, h1 - 0.3, h1 + 0.95, dfo, ledge_in(1), {"front": C_PLANTER, "side": C_PLANTER_SIDE, "top": C_PLANTER})
	# inner wall with a planted top
	hexa(b, [f.w(ue, -0.5, sd1), f.w(us1, h1 - 0.5, sd1), f.w(us1, h1 - 0.5, arcade_front() + 0.3), f.w(ue, -0.5, arcade_front() + 0.3),
		f.w(ue, 0.8, sd1), f.w(us1, h1 + 0.8, sd1), f.w(us1, h1 + 0.8, arcade_front() + 0.3), f.w(ue, 0.8, arcade_front() + 0.3)],
		{"front": C_PLANTER, "side": C_PLANTER_SIDE, "top": C_SOIL, "back": C_PLANTER_SIDE}, f)
	# landing: a planter island with a palm and two benches (fills the deck)
	var lu := (us1 + ul1) * 0.5
	var ld := (dfo + ledge_out(1)) * 0.5 + 1.0
	lbox(b, f, lu - 2.2, lu + 2.2, h1 - 0.05, h1 + 0.7, ld - 2.2, ld + 2.2, {"front": C_PLANTER, "side": C_PLANTER, "top": C_SOIL})
	for sgn in [-1.0, 1.0]:
		lbox(b, f, lu - 1.8, lu + 1.8, h1, h1 + 0.45, ld + float(sgn) * 3.0 - 0.3, ld + float(sgn) * 3.0 + 0.3, {"front": C_PLANTER_SIDE, "top": C_CORNICE})


# -------------------------------------------------------------------------------------------
# furniture: lanterns, bollards, cafe tables and umbrellas (+ their blockers)

static func lantern(b, p: Vector3, h: float) -> void:
	bar(b, p, p + Vector3(0, h - 0.6, 0), 0.16, 0.16, C_IRON)
	bar(b, p, p + Vector3(0, 0.35, 0), 0.34, 0.34, C_IRON)
	# the lamp head: a lit box (its sides painted hot), a cap
	var c := p + Vector3(0, h - 0.3, 0)
	var s := 0.2
	hexa(b, [c + Vector3(-s, -0.3, -s), c + Vector3(s, -0.3, -s), c + Vector3(s, -0.3, s), c + Vector3(-s, -0.3, s),
		c + Vector3(-s, 0.3, -s), c + Vector3(s, 0.3, -s), c + Vector3(s, 0.3, s), c + Vector3(-s, 0.3, s)], GPlan.HOT_CORE)
	hexa(b, [c + Vector3(-0.3, 0.3, -0.3), c + Vector3(0.3, 0.3, -0.3), c + Vector3(0.3, 0.3, 0.3), c + Vector3(-0.3, 0.3, 0.3),
		c + Vector3(-0.08, 0.5, -0.08), c + Vector3(0.08, 0.5, -0.08), c + Vector3(0.08, 0.5, 0.08), c + Vector3(-0.08, 0.5, 0.08)], C_IRON)


static func furniture(b, f: Frame, u0: float, ue: float, us1: float, ul1: float, lamps: Array, nav: Nav, stats: Dictionary) -> void:
	var dl := EDGE_D + 0.55
	for lu in lamps:
		var p := f.w(float(lu), 0.0, dl)
		lantern(b, p, LAMP_H)
		GKit.halo(b, p + Vector3(0, LAMP_H - 0.3, 0), 1.2, GPlan.WARM, 0.65)
		if nav != null:
			nav.post(p, 0.5, 0.5)
	# bollards between the lanterns, on the arcade line, small lit caps
	var nb := 0
	var u := u0 + BOLLARD_STEP * 0.5
	while u < ue - 1.0:
		if lamp_k(u, lamps, 1.0) < 0.5:
			var p := f.w(u, 0.0, arcade_front() - 1.2)
			bar(b, p, p + Vector3(0, 0.85, 0), 0.26, 0.26, C_IRON)
			hexa(b, [p + Vector3(-0.14, 0.85, -0.14), p + Vector3(0.14, 0.85, -0.14), p + Vector3(0.14, 0.85, 0.14), p + Vector3(-0.14, 0.85, 0.14),
				p + Vector3(-0.14, 1.0, -0.14), p + Vector3(0.14, 1.0, -0.14), p + Vector3(0.14, 1.0, 0.14), p + Vector3(-0.14, 1.0, 0.14)], GPlan.HOT)
			GKit.halo(b, p + Vector3(0, 0.95, 0), 0.55, GPlan.WARM, 0.45)
			if nav != null:
				nav.post(p, 0.4, 0.4, 1.0)
			nb += 1
		u += BOLLARD_STEP * 2.0
	stats["bollards"] = nb
	# cafe terraces: tables with umbrellas on the walk in front of the cafes
	var nt := 0
	for ci in CAFES:
		var s := u0 + float(ci) * SHOP_W
		for t in 4:
			var tu := s + 3.0 + float(t) * 4.2
			var td := EDGE_D + 3.2 + 2.6 * float(t % 2)
			var p := f.w(tu, 0.0, td)
			# table: stem + round top (octagon)
			bar(b, p, p + Vector3(0, 0.74, 0), 0.08, 0.08, C_IRON)
			_disc(b, p + Vector3(0, 0.74, 0), 0.45, 0.04, Color("#3b3733"), 8)
			# chairs
			for cs in [-1.0, 1.0]:
				var cp := p + f.t * (0.8 * float(cs))
				lbox_w(b, cp, 0.42, 0.45, 0.42, Color("#1b1d1e"))
				bar(b, cp + f.t * (0.2 * float(cs)) + Vector3(0, 0.45, 0), cp + f.t * (0.2 * float(cs)) + Vector3(0, 0.95, 0), 0.06, 0.4, Color("#1b1d1e"))
			# umbrella
			bar(b, p + Vector3(0, 0.74, 0), p + Vector3(0, 2.6, 0), 0.06, 0.06, C_IRON)
			_umbrella(b, p + Vector3(0, 2.25, 0), 1.6, 0.55, 8)
			if nav != null:
				nav.post(p, 2.2, 1.2, 1.3)
			nt += 1
	stats["cafe_tables"] = nt
	# a lantern at the stair foot, two on the flight's outer wall, one on the landing
	var h1 := float(LEDGE_H[0])
	var sl_lamps := [[ue + 1.2, 0.0, stair_d0() + 0.6], [lerpf(ue, us1, 0.5), h1 * 0.5, stair_d0() + 0.6], [us1 + 1.0, h1, stair_d0() + 0.6], [ul1 - 2.0, h1, ledge_out(1) - 0.8]]
	for sp in sl_lamps:
		var p := f.w(float(sp[0]), float(sp[1]), float(sp[2]))
		lantern(b, p, LAMP_H)
		GKit.halo(b, p + Vector3(0, LAMP_H - 0.3, 0), 1.2, GPlan.WARM, 0.65)
		if nav != null:
			nav.post(p, 0.5, 0.5)


static func lbox_w(b, p: Vector3, sx: float, sy: float, sz: float, col: Color) -> void:
	hexa(b, [p + Vector3(-sx * 0.5, 0, -sz * 0.5), p + Vector3(sx * 0.5, 0, -sz * 0.5), p + Vector3(sx * 0.5, 0, sz * 0.5), p + Vector3(-sx * 0.5, 0, sz * 0.5),
		p + Vector3(-sx * 0.5, sy, -sz * 0.5), p + Vector3(sx * 0.5, sy, -sz * 0.5), p + Vector3(sx * 0.5, sy, sz * 0.5), p + Vector3(-sx * 0.5, sy, sz * 0.5)], col)


static func _disc(b, c: Vector3, r: float, th: float, col: Color, segs: int) -> void:
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := c + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0, sin(a1) * r)
		b.tri(c + Vector3(0, th, 0), p0 + Vector3(0, th, 0), p1 + Vector3(0, th, 0), col, Vector3.UP)
		b.quad(p0, p1, p1 + Vector3(0, th, 0), p0 + Vector3(0, th, 0), col.darkened(0.3), Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)))


static func _umbrella(b, rim_c: Vector3, r: float, h: float, segs: int) -> void:
	var apex := rim_c + Vector3(0, h, 0)
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := rim_c + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := rim_c + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var nn := (p1 - apex).cross(p0 - apex).normalized()
		if nn.y < 0.0:
			nn = -nn
		var col := C_UMBRELLA if i % 2 == 0 else C_UMBRELLA.darkened(0.08)
		b.tri(apex, p0, p1, col, nn)
		b.tri(apex, p0, p1, C_UMBRELLA_UNDER, -nn)
		# scalloped valance
		b.quad(p0, p1, p1 - Vector3(0, 0.18, 0), p0 - Vector3(0, 0.18, 0), col.darkened(0.15), Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)))


# -------------------------------------------------------------------------------------------
# painted light

static func paint_light(b, f: Frame, u0: float, ue: float, us1: float, ul1: float, lamps: Array, stats: Dictionary) -> void:
	var np := 0
	var up := Vector3.UP
	var into := -f.n
	# street lanterns: a soft pool on the floor (stretched along the street), a fan on the planter wall
	for lu in lamps:
		var c := f.w(float(lu), 0.03, EDGE_D + 2.5)
		pool(b, c, f.t * 6.5, into * 4.5, GPlan.WARM, 0.42, 1.4)
		pool(b, f.w(float(lu), 0.6, EDGE_D + 0.02), f.t * 3.0, up * 1.2, GPlan.WARM, 0.35, 1.3)
		np += 2
	# shop window spill on the floor and the soffit wash above, per shop
	for i in SHOPS.size():
		var s := u0 + float(i) * SHOP_W
		if s + SHOP_W > ue + 0.01:
			break
		var cafe := CAFES.has(i)
		var g := 1.25 if cafe else 1.0
		pool(b, f.w(s + 7.5, 0.035, STREET_DEPTH - 2.0), f.t * 8.5, into * 4.2, GPlan.SHOP, 0.5 * g, 1.2)
		pool(b, f.w(s + 7.5, ARCADE_H - 0.03, STREET_DEPTH - 1.2), f.t * 8.0, into * 3.6, GPlan.WARM_MID, 0.4 * g, 1.3)
		# warm wash on the pier faces next to the window (the arcade's front)
		pool(b, f.w(s + 7.5, 2.4, STREET_DEPTH - 0.32), f.t * 9.0, up * 3.0, GPlan.WARM_DIM, 0.22 * g, 1.6)
		np += 3
		if cafe:
			for t in 4:
				var tu := s + 3.0 + float(t) * 4.2
				var td := EDGE_D + 3.2 + 2.6 * float(t % 2)
				pool(b, f.w(tu, 0.04, td), f.t * 2.0, into * 2.0, GPlan.HOT, 0.45, 1.3)
				# the umbrella's underside lit from the table candle
				pool(b, f.w(tu, 2.22, td), f.t * 1.4, into * 1.4, GPlan.WARM, 0.5, 1.1)
				GKit.halo(b, f.w(tu, 0.95, td), 0.45, GPlan.HOT, 0.6)
				np += 3
	# garden ledges: a small up-light in the planter every LEDGE_LAMP_STEP, a fan up the riser behind
	var nl := LEDGE_H.size()
	for k in range(1, nl + 1):
		var yk := ledge_y(k)
		var u := u0 + 6.0 + 2.0 * float(k % 2)
		var din := ledge_in(k)
		var pu1 := us1 if k == 1 else ul1
		var hr := (ledge_y(k + 1) if k < nl else top_y()) - yk
		var nn := f.nl(0, BATTER / hr, 1.0)
		var upw := (Vector3.UP - nn * nn.dot(Vector3.UP)).normalized()
		while u < pu1 - 2.0:
			pool(b, f.w(u, yk + 0.6, din + 0.6 / hr * BATTER - 0.08), f.t * 5.5, upw * 2.6, GPlan.WARM, 0.2, 1.1)
			pool(b, f.w(u, yk + 0.03, din - 1.6), f.t * 3.0, into * 1.6, GPlan.WARM, 0.3, 1.4)
			GKit.halo(b, f.w(u, yk + LEDGE_PLANTER_H + 0.25, ledge_out(k) + 0.4), 0.5, GPlan.HOT, 0.55)
			np += 2
			u += LEDGE_LAMP_STEP
	# the arcade fascia over each lantern (light thrown up)
	for lu in lamps:
		pool(b, f.w(float(lu), ARCADE_H + 2.5, arcade_front() - 0.4), f.t * 4.5, up * 3.0, GPlan.WARM_DIM, 0.25, 1.6)
		np += 1
	# the stair: pools on the flight under its lanterns, a wash on the inner wall
	var h1 := float(LEDGE_H[0])
	var sdir := (f.t * (us1 - ue) + Vector3.UP * h1).normalized()
	for t in [0.06, 0.5, 1.0]:
		var su := lerpf(ue, us1, float(t))
		var sy := h1 * float(t)
		var c2 := f.w(su, sy + 0.08, stair_d0() + 4.0)
		var ax := sdir * 5.0 if t < 0.99 else f.t * 4.5
		pool(b, c2, ax, into * 4.0, GPlan.WARM, 0.45, 1.4)
		pool(b, f.w(su, sy + 1.2, stair_d1() - 0.02), sdir * 4.0, up * 1.2, GPlan.WARM_DIM, 0.3, 1.5)
		np += 2
	pool(b, f.w(ul1 - 2.0, h1 + 0.04, ledge_out(1) - 2.5), f.t * 4.0, into * 4.0, GPlan.WARM, 0.4, 1.4)
	np += 1
	stats["pools"] = np


# -------------------------------------------------------------------------------------------
# rails (drawn) and their blockers, from the same paths

## A drawn rail on the path (world floor points) and its blocker on the same line.
static func rail_path(b, path: Array, nav: Nav, draw := true, h := RAIL_H, post_step := 2.4) -> void:
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var c: Vector3 = path[i + 1]
		if draw:
			bar(b, a + Vector3(0, h, 0), c + Vector3(0, h, 0), 0.07, 0.07, C_RAIL)
			bar(b, a + Vector3(0, h * 0.45, 0), c + Vector3(0, h * 0.45, 0), 0.04, 0.04, C_RAIL)
			var l := a.distance_to(c)
			var np := maxi(1, int(ceil(l / post_step)))
			for j in np + (1 if i == path.size() - 2 else 0):
				var p := a.lerp(c, float(j) / float(np))
				bar(b, p, p + Vector3(0, h, 0), 0.06, 0.06, C_RAIL)
		if nav != null:
			nav.wall(a, c, BLOCK_H)


## Every barrier of the piece: a list of [path (world floor points), drawn rail?, blocker height].
static func barriers(f: Frame, u0: float, ue: float, us1: float, ul1: float) -> Array:
	var out: Array = []
	var h1 := float(LEDGE_H[0])
	var sd0 := stair_d0()
	var sd1 := stair_d1()
	var nl := LEDGE_H.size()
	# street: the planter's walk-side face (the planter is the barrier; no drawn rail)
	out.append([[f.w(u0, 0, EDGE_D + 0.15), f.w(ue, 0, EDGE_D + 0.15)], false, BLOCK_H])
	# the cut west end of the street and of ledge 1 (test piece only)
	out.append([[f.w(u0 + 0.15, 0, EDGE_D), f.w(u0 + 0.15, 0, STREET_DEPTH)], false, 4.0])
	# shop fronts (wall)
	out.append([[f.w(u0, 0, STREET_DEPTH - 0.45), f.w(ue, 0, STREET_DEPTH - 0.45)], false, 4.0])
	# the arcade's closed east end behind the stair's inner wall
	out.append([[f.w(ue, 0, sd1), f.w(ue, 0, STREET_DEPTH)], false, 4.0])
	# the flight: outer wall from the street planter round the foot, up the flight, along the landing,
	# and the landing's cut end
	out.append([[f.w(ue - 0.1, 0, EDGE_D), f.w(ue - 0.1, 0, sd0 + 0.15), f.w(us1, h1, sd0 + 0.15), f.w(ul1 - 0.75, h1, sd0 + 0.15),
		f.w(ul1 - 0.75, h1, ledge_in(1))], false, BLOCK_H])
	# the flight's inner wall, then the step back to ledge 1's planter at the landing
	out.append([[f.w(ue, 0, sd1 - 0.15), f.w(us1, h1, sd1 - 0.15), f.w(us1, h1, ledge_out(1) + LEDGE_PLANTER_D + 0.15)], false, BLOCK_H])
	# garden ledges: drawn rail on the planter's inner edge, blocker on the same line
	for k in range(1, nl + 1):
		var yk := ledge_y(k)
		var dr := ledge_out(k) + LEDGE_PLANTER_D + 0.15
		var pu1 := us1 if k == 1 else ul1
		out.append([[f.w(u0, yk, dr), f.w(pu1, yk, dr)], true, BLOCK_H])
		out.append([[f.w(u0, yk, ledge_in(k) - 0.2), f.w(ul1, yk, ledge_in(k) - 0.2)], false, 4.0])
		out.append([[f.w(u0 + 0.15, yk, dr), f.w(u0 + 0.15, yk, ledge_in(k))], false, 4.0])
	return out


static func rails(b, f: Frame, nav: Nav, u0: float, ue: float, us1: float, ul1: float) -> int:
	var n := 0
	for br in barriers(f, u0, ue, us1, ul1):
		var path: Array = br[0]
		var draw: bool = br[1]
		var hb: float = br[2]
		if draw:
			rail_path(b, path, nav, true)
		elif nav != null:
			for i in path.size() - 1:
				nav.wall(path[i], path[i + 1], hb)
		n += path.size() - 1
	return n


## The walk floors: street (split at the stair's band edges), ramp, landing, ledge 1, one trimesh.
static func nav_floors(nav: Nav, f: Frame, u0: float, ue: float, us1: float, ul1: float) -> void:
	var h1 := float(LEDGE_H[0])
	var sd0 := stair_d0()
	var sd1 := stair_d1()
	var lo1 := ledge_out(1) + LEDGE_PLANTER_D
	var li1 := ledge_in(1)
	# street: d EDGE_D..sd1 and sd1..STREET_DEPTH
	for r in [[EDGE_D, sd1], [sd1, STREET_DEPTH]]:
		nav.quad(f.w(u0, 0, r[0]), f.w(ue, 0, r[0]), f.w(ue, 0, r[1]), f.w(u0, 0, r[1]))
		nav.slab(f.w((u0 + ue) * 0.5, 0, (float(r[0]) + float(r[1])) * 0.5), absf(ue - u0) if absf(f.t.x) > 0.5 else absf(float(r[1]) - float(r[0])),
			absf(float(r[1]) - float(r[0])) if absf(f.t.x) > 0.5 else absf(ue - u0))
	# ramp: d sd0..EDGE_D and EDGE_D..sd1 (shares the street's corners at ue)
	for r in [[sd0, EDGE_D], [EDGE_D, sd1]]:
		nav.quad(f.w(ue, 0, r[0]), f.w(us1, h1, r[0]), f.w(us1, h1, r[1]), f.w(ue, 0, r[1]))
	nav.wedge(f.w(ue, 0, (sd0 + sd1) * 0.5), f.w(us1, h1, (sd0 + sd1) * 0.5), sd1 - sd0)
	# landing: split at the ramp's band edges and ledge 1's walk edge
	for r in [[sd0, EDGE_D], [EDGE_D, sd1], [sd1, lo1], [lo1, li1]]:
		nav.quad(f.w(us1, h1, r[0]), f.w(ul1, h1, r[0]), f.w(ul1, h1, r[1]), f.w(us1, h1, r[1]))
	var lw := ul1 - us1
	var ld := li1 - sd0
	nav.slab(f.w((us1 + ul1) * 0.5, h1, (sd0 + li1) * 0.5), lw if absf(f.t.x) > 0.5 else ld, ld if absf(f.t.x) > 0.5 else lw)
	# ledge 1's walk (shares the landing's corners at us1)
	nav.quad(f.w(u0, h1, lo1), f.w(us1, h1, lo1), f.w(us1, h1, li1), f.w(u0, h1, li1))
	nav.slab(f.w((u0 + us1) * 0.5, h1, (lo1 + li1) * 0.5), (us1 - u0) if absf(f.t.x) > 0.5 else (li1 - lo1), (li1 - lo1) if absf(f.t.x) > 0.5 else (us1 - u0))


# -------------------------------------------------------------------------------------------
# the whole piece

static func lamps_of(u0: float, ue: float) -> Array:
	var out: Array = []
	var u := u0 + LAMP_STEP * 0.5
	while u < ue - 2.0:
		out.append(u)
		u += LAMP_STEP
	return out


static func _snap(b, plants) -> Array:
	return [Time.get_ticks_usec(), b.surf.size(), plants.size(), b.win.size(), b.glowbuf.size(), b.over.size()]


static func _note(b, plants, part: String, s0: Array, extra: String = "") -> Dictionary:
	var s1 := _snap(b, plants)
	var ms := float(int(s1[0]) - int(s0[0])) / 1000.0
	var d := {"part": part, "ms": ms, "surf": int(s1[1]) - int(s0[1]), "plants": int(s1[2]) - int(s0[2]),
		"win": int(s1[3]) - int(s0[3]), "glow": int(s1[4]) - int(s0[4]), "over": int(s1[5]) - int(s0[5])}
	print("[terrace] part %-10s %8.1f ms  surf %7d  plants %7d  win %5d  glow %6d  over %5d  %s" % [part, ms, d["surf"], d["plants"], d["win"], d["glow"], d["over"], extra])
	return d


## Build the whole piece on frame f from u0 (street west end). nav may be null (no colliders).
static func piece(b, f: Frame, u0: float, nav: Nav) -> Dictionary:
	var ue := u0 + LENGTH
	var us1 := ue + stair_run()
	var ul1 := us1 + LANDING
	var lamps := lamps_of(u0, ue)
	var stats := {}
	var parts: Array = []
	var plants = plant_buffer(b)
	var s := _snap(b, plants)
	mass(b, f, u0, ue, us1, ul1)
	street_planter(b, f, u0, ue)
	parts.append(_note(b, plants, "mass", s))
	s = _snap(b, plants)
	arcade(b, f, u0, ue, lamps, stats)
	parts.append(_note(b, plants, "arcade", s, "shops %d piers %d" % [stats.get("shops", 0), stats.get("piers", 0)]))
	s = _snap(b, plants)
	flats(b, f, u0, ul1, us1, lamps, stats)
	parts.append(_note(b, plants, "flats", s, "lit %d dark %d doors %d" % [stats["flat_windows_lit"], stats["flat_windows_dark"], stats["flat_doors"]]))
	s = _snap(b, plants)
	stair(b, f, ue, us1, ul1, stats)
	parts.append(_note(b, plants, "stair", s, "steps %d" % stats["steps"]))
	s = _snap(b, plants)
	furniture(b, f, u0, ue, us1, ul1, lamps, nav, stats)
	parts.append(_note(b, plants, "furniture", s, "lanterns %d bollards %d tables %d" % [lamps.size() + 4, stats["bollards"], stats["cafe_tables"]]))
	# plants: into their own buffer
	s = _snap(b, plants)
	b.target = plants
	var pc := {"ferns": 0, "palms": 0, "strands": 0}
	var r := bed(b, f, u0, ue, 0.4, EDGE_D - 0.45, 0.5, lamps, 11, 1.0, LAMP_STEP, 8.5)
	pc["ferns"] += r["ferns"]
	pc["palms"] += r["palms"]
	pc["strands"] += vine_curtain(b, f, u0, ue, -0.25, PLANTER_OUT_H - 0.2, 7.5, lamps, 3)
	var nl := LEDGE_H.size()
	for k in range(1, nl + 1):
		var yk := ledge_y(k)
		var pu1 := us1 if k == 1 else ul1
		var dout := ledge_out(k)
		var lk := []
		var lu := u0 + 6.0 + 2.0 * float(k % 2)
		while lu < pu1 - 2.0:
			lk.append(lu)
			lu += LEDGE_LAMP_STEP
		var r2 := bed(b, f, u0, pu1, dout, dout + LEDGE_PLANTER_D, yk + LEDGE_PLANTER_H, lk, 20 + k, 1.3, 31.0 if k % 2 == 1 else 0.0, 4.5)
		pc["ferns"] += r2["ferns"]
		pc["palms"] += r2["palms"]
		var y_min := ARCADE_H + CORNICE_H + 0.3 if k == 1 else ledge_y(k - 1) + 2.5
		pc["strands"] += vine_curtain(b, f, u0, pu1, dout - 0.2, yk + LEDGE_PLANTER_H - 0.1, 6.0, lk, 40 + k, y_min, 1.8)
	# stair: inner planter (ferns + two palms), outer wall vines over the drop
	var h1 := float(LEDGE_H[0])
	var sp_lamps := [ue + 1.2, lerpf(ue, us1, 0.5), us1 + 1.0]
	var su := ue + 0.8
	var i := 0
	while su < us1 - 0.5:
		var t := (su - ue) / (us1 - ue)
		fern(b, f.w(su, t * h1 + 0.8, stair_d1() + 0.5), 0.9, 0.6, lamp_k(su, sp_lamps), 700 + i)
		pc["ferns"] += 1
		su += 1.1
		i += 1
	for pt in [0.3, 0.75]:
		var pu := lerpf(ue, us1, float(pt))
		palm(b, f.w(pu, float(pt) * h1 + 0.8, stair_d1() + 0.5), 9.0, 3.6, lamp_k(pu, sp_lamps, 8.0), 800 + int(float(pt) * 10.0), f.n * 0.6)
		pc["palms"] += 1
	pc["strands"] += vine_curtain(b, f, ue, ul1, stair_d0() - STAIR_WALL - 0.05, 0.0, 6.0, sp_lamps, 9, -2.0 * LOWER_H)
	# the landing island
	var lu2 := (us1 + ul1) * 0.5
	var ld := (stair_d0() - STAIR_WALL + ledge_out(1)) * 0.5 + 1.0
	palm(b, f.w(lu2, h1 + 0.7, ld), 10.0, 4.0, 0.6, 901, f.n * 0.5)
	for q in 6:
		var a := TAU * float(q) / 6.0
		fern(b, f.w(lu2 + cos(a) * 1.4, h1 + 0.7, ld + sin(a) * 1.4), 0.9, 0.6, 0.7, 910 + q)
	pc["palms"] += 1
	pc["ferns"] += 6
	# the lower ledge: a bed with ferns
	var r3 := bed(b, f, u0, ue, -BATTER - LOWER_LEDGE + 0.3, -BATTER - 0.3, -LOWER_H, [], 60, 1.6, 0.0)
	pc["ferns"] += r3["ferns"]
	b.target = b.surf
	parts.append(_note(b, plants, "plants", s, "ferns %d palms %d vine strands %d" % [pc["ferns"], pc["palms"], pc["strands"]]))
	s = _snap(b, plants)
	paint_light(b, f, u0, ue, us1, ul1, lamps, stats)
	parts.append(_note(b, plants, "light", s, "pools %d" % stats["pools"]))
	s = _snap(b, plants)
	var nb0 := nav.bodies if nav != null else 0
	var nrails := rails(b, f, nav, u0, ue, us1, ul1)
	if nav != null:
		nav_floors(nav, f, u0, ue, us1, ul1)
		nav.commit()
	parts.append(_note(b, plants, "rails+nav", s, "barrier segments %d, collider bodies %d (+%d furniture)" % [nrails, (nav.bodies - nb0) if nav != null else 0, nb0]))
	return {"stats": stats, "parts": parts, "lamps": lamps, "ue": ue, "us1": us1, "ul1": ul1}


# -------------------------------------------------------------------------------------------
# the light-model comparison: the same 20 m wall with two lanterns, lit two ways

## A 20 m x 11 m wall with a 6 m floor in front, two lanterns. mode "standard": the wall and floor
## cut into cell x cell quads and every vertex shaded with tower/paint.gd shade() (a light
## Callable per vertex); mode "painted": one quad each, plain colour, plus additive pools.
static func light_wall(b, f: Frame, u0: float, mode: String, cell: float = 0.5) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var v0: int = b.surf.size()
	var g0: int = b.glowbuf.size()
	var w := 20.0
	var h := 11.0
	var dwall := 6.0
	var lamps := [u0 + 5.0, u0 + 15.0]
	var srcs: Array = []
	for lu in lamps:
		srcs.append(Paint.point(f.w(float(lu), LAMP_H - 0.3, dwall - 1.2), 9.0, 1.1, GPlan.WARM))
	var base := C_RISER_LO
	var nw := f.nl(0, 0, 1)
	if mode == "standard":
		var shade := func(p: Vector3, n: Vector3) -> Color: return Paint.shade(base if n.y < 0.5 else C_FLOOR, 1.0, srcs, p, n)
		var nu := int(ceil(w / cell))
		var nv := int(ceil(h / cell))
		for j in nv:
			for i in nu:
				var ua := u0 + float(i) * cell
				var ya := float(j) * cell
				b.quad(f.w(ua, ya, dwall), f.w(ua + cell, ya, dwall), f.w(ua + cell, ya + cell, dwall), f.w(ua, ya + cell, dwall), shade, nw)
		var nd := int(ceil(dwall / cell))
		for j in nd:
			for i in nu:
				var ua := u0 + float(i) * cell
				var da := float(j) * cell
				b.quad(f.w(ua, 0, da), f.w(ua + cell, 0, da), f.w(ua + cell, 0, da + cell), f.w(ua, 0, da + cell), shade, Vector3.UP)
	else:
		b.quad(f.w(u0, 0, dwall), f.w(u0 + w, 0, dwall), f.w(u0 + w, h, dwall), f.w(u0, h, dwall), {"all": base, "vgrad": [f.o.y, f.o.y + h, C_RISER_LO, C_RISER_HI, 1.0]}, nw)
		b.quad(f.w(u0, 0, 0), f.w(u0 + w, 0, 0), f.w(u0 + w, 0, dwall), f.w(u0, 0, dwall), C_FLOOR, Vector3.UP)
		for lu in lamps:
			pool(b, f.w(float(lu), LAMP_H - 0.8, dwall - 0.03), f.t * 5.5, Vector3.UP * 5.0, GPlan.WARM, 0.42, 1.5)
			pool(b, f.w(float(lu), 0.03, dwall - 2.0), f.t * 6.0, -f.n * 3.5, GPlan.WARM, 0.42, 1.4)
	for lu in lamps:
		var p := f.w(float(lu), 0, dwall - 1.2)
		lantern(b, p, LAMP_H)
		GKit.halo(b, p + Vector3(0, LAMP_H - 0.3, 0), 1.2, GPlan.WARM, 0.65)
	# a closed back and sides so the sample is a solid
	lbox(b, f, u0 - 0.6, u0, -1.0, h, -0.2, dwall + 1.0, C_PLANTER_SIDE)
	lbox(b, f, u0 + w, u0 + w + 0.6, -1.0, h, -0.2, dwall + 1.0, C_PLANTER_SIDE)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var out := {"mode": mode, "ms": ms, "surf": int(b.surf.size()) - v0, "glow": int(b.glowbuf.size()) - g0}
	print("[terrace] light sample %-9s %8.1f ms  surf verts %6d  glow verts %4d" % [mode, ms, out["surf"], out["glow"]])
	return out
