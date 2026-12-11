extends RefCounted
## THE GARDENS' shared shapes: the small closed solids every detail kit needs (gardens/DESIGN.md
## 4.1). Statics only, pure, safe inside a worker step:
##   const Prim = preload("res://gardens/kit/prim.gd")
##
## Rules every shape keeps (DESIGN section 0 and 2.4):
## - An explicit normal on every face (worked out from the corners and turned away from the
##   solid's centre), so nothing depends on b.view_origin.
## - Closed solids only. A flat panel (two_sided, two_tri) is a closed slab GAP (4 mm) thick: two
##   faces in one plane would fight the inside check's magenta twin, and an open edge shows it at
##   a grazing view (seen on the first renders). A solid that stands on a floor skips
##   its bottom and is sunk SINK under the floor; a solid fixed to a wall is sunk SINK into it.
## - Nothing is drawn in the plane of a shell face: wall-mounted glass and back walls sit 0.06 m
##   out, frames come out further, floor shapes start under the floor.
## - Verticals are plumb: jambs, cheeks, piers and mullions stand vertical even on a battered riser
##   (their backs are sunk into the face at its most forward point); only glass and back panels
##   follow the face. plumb_slab() is the block for a pilaster or a shop-front pier on a riser.
## - Colours come from the caller (a Color, or a palette Dictionary {front, side, top, bottom,
##   back}); colours(ctx) gives the kit's toned set. b.light stays 0.
##
## COST (milestone 2 fix): every solid is written in ONE batch through emit(), which appends the
## same vertices b.quad() would write (same winding, fog weight and lamp receptivity), instead of one
## b.quad() call per face. The frames round openings are one shape each (ring(): 12 faces for a
## window surround where four boxes took 24). The stress run of kit/light.gd measures both paths.
##
## Frames. Three ways to place a shape:
## - Model points (box, bar, hexa, rail, planter_lip, umbrella, table_set, bench, lantern, band).
## - A face frame Fr from frame(ctx): p(a, r, y) is Plan.P_d on that face (a along the walk, r out
##   from the centre, y height). lbox, pier, slab, step_run, plumb_slab take it.
## - A wall: c (a point ON the wall face at the shape's base), t (along the wall) and n (the wall's
##   outward normal; a battered riser's normal leans up). door_leaf, tall_window, window_group,
##   loggia, loggia_wide, niche, awning, lantern_wall take these. riser(ctx, m) and on_riser() give
##   the battered riser of tier m from the data.
##
## Signatures (b: the Builder of the step; ctx: the job's Ctx; pal: Color or palette Dictionary):
##   colours(ctx) -> Dictionary                              the kit's colours, toned once per call
##   stone(colours) -> Dictionary                            a palette for stone solids
##   frame(ctx, face := "") -> Fr                            the face frame of ctx.face (or face)
##   riser(ctx, m) -> Dictionary                             the riser of tier m on ctx.face
##   on_riser(fr, rs, a, dy, out := 0.0) -> Vector3          a point on that riser, dy above its foot
##   wall(c, t, n) -> Wall                                   a wall basis (see the class)
##   emit(b, pts, nrm, col)                                  quads in one batch (4 corners each)
##   hexa(b, corners, pal, fn := ZERO, bottom := true)       a closed 8-corner solid
##   box(b, lo, hi, pal, bottom := true, fn := ZERO)         an axis box in model coordinates
##   lbox(b, fr, a0, a1, r0, r1, y0, y1, pal, bottom := true)    a box in a face frame
##   bar(b, a, c, w, h, col)                                 a thin closed bar from a to c
##   two_sided(b, p0, p1, p2, p3, col) / two_tri(b, p0, p1, p2, col)   a thin flat panel
##   ring(b, o, u, v, z, x0, x1, y0, y1, fw, fh, fb, z0, z1, cols, closed := false)
##                                                           a frame round an opening, one shape
##   pool(b, centre, ax, ay, col, inten, falloff := 1.6, fog_att := 0.8)   the lab's radial glow
##       quad (kit/light.gd pool() is the halo to use under a lamp)
##   pier(b, fr, a, r_front, y0, y1, pal, w := 0.8, d := 0.8, base := 0.45)
##   plumb_slab(b, fr, rs, a0, a1, dy0, dy1, out, pal, bottom := false)   a plumb block on a riser
##   slab(b, fr, a0, a1, r0, r1, y_top, th, pal, lip_h := 0.0, lip_w := 0.25)
##   step_run(b, fr, a0, a1, y0, y1, r0, r1, n, pal, cheeks := true) -> Dictionary
##   step_walk(a0, a1, y0, y1, n) -> PackedVector2Array     the walk ramp under a step run
##   rail(b, e, col)                                         a rail on a walk edge
##   planter_lip(b, p0, p1, w, pal, th := 0.12, over := 0.06)   the coping on a planter wall
##   palm_planter(b, p, t, pal, w := 2.4, d := 2.4, h := 0.75) -> Dictionary   a free planter
##   band(b, p0, p1, w, col, lift := 0.02)                   a flat floor band (paving, kerb, inlay)
##   paving_band(b, p0, p1, w, pal) / kerb_band(b, p0, p1, pal, w := 0.45) / inlay(b, p0, p1, pal, w := 0.12)
##   awning(b, c, t, n, w, pal, drop := 0.8, reach := 1.7, valance := 0.38)
##   umbrella(b, p, pal, r := 1.6, h := 0.55, rim := 2.25, segs := 8)
##   table_set(b, p, t, pal, chairs := 2)
##   bench(b, p, t, pal, length := 2.0)
##   lantern(b, p, pal, h := 3.6) -> Vector3                 on a post; returns the lamp's centre
##   lantern_wall(b, c, n, pal, arm := 0.45) -> Vector3      on a wall bracket; the lamp's centre
##   door_leaf(b, c, t, n, w, h, pal, depth := 0.3) -> Dictionary
##   tall_window(b, c, t, n, w, h, pal, depth := 0.45, glass := true) -> Array (the pane quad)
##   window_group(b, c, t, n, pal, count := 3, w := 1.3, h := 5.2, gap := 0.75, depth := 0.6, lit := []) -> Dictionary
##   loggia(b, c, t, n, pal, w := 4.0, h := 6.0, depth := 0.6, parapet := 1.0) -> Dictionary
##   loggia_wide(b, c, t, n, pal, w := 12.0, h := 6.0, depth := 1.2, piers := 1, parapet := 1.05) -> Dictionary
##   niche(b, c, t, n, pal, w := 2.4, h := 6.0, depth := 0.9, figure := "urn", sill := 0.8) -> Dictionary
## pal for the composite shapes is colours(ctx) (the keys each one reads are named at it).

const Plan = preload("res://gardens/plan.gd")

const SINK := 0.05           ## how far a solid goes into the floor or wall it stands on
const GAP := 0.004           ## the gap between the two faces of a two-sided panel
const GLASS_OUT := 0.06      ## glass and back walls this far out from a wall face
const RAIL_H := 1.1          ## rail top when the edge gives no height
const RAIL_BAR := 0.06       ## rail top bar section
const RAIL_POST := 0.05      ## rail post section
const POST_STEP := 2.4       ## at most this far between two rail posts (DESIGN 4.1)
const BAND_LIFT := 0.02      ## a floor band this far over its floor (a paving band)
const KERB_LIFT := 0.03      ## a kerb band (over a paving band where they cross)
const INLAY_LIFT := 0.04     ## an inlay line (over both)

## The kit's own colours (sRGB), in the shell's warm grey family (DESIGN 2.2: risers #2c3337 in
## shade, #454546-#5b5754 lit); detail stone sits a shade under the lit concrete for depth.
const STONE := Color("#4a4745")
const STONE_SIDE := Color("#3a3a3a")
const STONE_TOP := Color("#5b5754")
const STONE_UNDER := Color("#2c3337")
const TREAD := Color("#4d4a46")
const STEP_RISER := Color("#34383a")
const IRON := Color("#14181a")
const DOOR := Color("#0d1114")
const GLASS := Color("#131a1f")
const SLATE := Color("#2a3134")         ## unlit glass in an event: dark slate in a deep reveal
const RECESS := Color("#12181b")
const RECESS_SIDE := Color("#262a2c")
const NICHE_BACK := Color("#1f2528")    ## the back of a wall niche (the figure stands lighter on it)
const FIGURE := Color("#6a655f")        ## a niche's urn or fountain: a step lighter than the stone
const WATER := Color("#8c9a9b")         ## a wall fountain's falling sheet
const PAVING := Color("#55504a")        ## a paving band: about 8 % over the walk's lit grey
const KERB := Color("#605a54")          ## a kerb band along an edge
const INLAY := Color("#2a2927")         ## a dark inlay line (a pier axis across the walk)
const LIP_LIT := Color("#c58557")       ## a lit planter lip (the light family; kit/light.gd uses it)
const AWNING_UNDER := Color("#3a2220")
const AWNING_SIDE := Color("#4a2b28")
const UMBRELLA_UNDER := Color("#5f4c3d")
const SEAT := Color("#1b1d1e")
const TABLE := Color("#3b3733")
const SOIL := Color("#141815")

const _FACES := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]


# -------------------------------------------------------------------------------------------
# frames

## A face frame: p(a, r, y) = Plan.P_d(data, face, a, r, y), with the two axes worked out once.
class Fr extends RefCounted:
	var face := ""
	var t := Vector3.RIGHT      ## along a (the walking direction of the face)
	var n := Vector3.BACK       ## along r (out from the centre: the face's outward normal)

	func p(a: float, r: float, y: float) -> Vector3:
		return t * a + n * r + Vector3(0.0, y, 0.0)


## A wall basis for wall-mounted shapes. c is a point on the wall face, t runs along the wall, h
## is the horizontal outward direction and lean how far the face goes back per metre up (a battered
## riser: lean > 0). q() measures z from the plane through c (vertical); on() measures z from the
## face itself at that height.
class Wall extends RefCounted:
	var c := Vector3.ZERO
	var t := Vector3.RIGHT
	var h := Vector3.BACK
	var lean := 0.0
	var zf := 0.0               ## set by front(): pl() measures z from the face's most forward point

	func q(x: float, y: float, z: float) -> Vector3:
		return c + t * x + Vector3(0.0, y, 0.0) + h * z

	func on(x: float, y: float, z: float) -> Vector3:
		return c + t * x + Vector3(0.0, y, 0.0) + h * (z - lean * y)

	## Sets zf to the face's most forward point between y0 and y1 (in q's z): pl() then gives
	## PLUMB points z in front of that, so glass and back panels stand vertical on a batter.
	func front(y0: float, y1: float) -> void:
		zf = maxf(-lean * y0, -lean * y1)

	## A point on the plumb plane z in front of the face's most forward point (see front()).
	func pl(x: float, y: float, z: float) -> Vector3:
		return c + t * x + Vector3(0.0, y, 0.0) + h * (z + zf)

	## z of a vertical back face that stays `sink` inside the face from y0 up to y1
	func back(y0: float, y1: float, sink := 0.05) -> float:
		return -sink - maxf(lean * y1, lean * y0) if lean > 0.0 else -sink + minf(-lean * y0, -lean * y1)


static func frame(ctx, face := "") -> Fr:
	var f := face if face != "" else String(ctx.face)
	var fr := Fr.new()
	fr.face = f
	fr.t = Plan.P_d(ctx.data, f, 1.0, 0.0, 0.0)
	fr.n = Plan.P_d(ctx.data, f, 0.0, 1.0, 0.0)
	return fr


## The battered riser of tier m on ctx.face: from its foot (r0 at y0 = lv[m]) up to the outer edge
## of tread m + 1 (r1 at y1 = lv[m + 1]). Keys r0, y0, r1, y1, lean (m back per m up), n (outward
## normal, leaning up). {} where the data has no riser.
static func riser(ctx, m: int) -> Dictionary:
	var d: Dictionary = ctx.data
	var f := String(ctx.face)
	var r0 := Plan.foot_d(d, f, m)
	var r1 := Plan.edge_d(d, f, m + 1)
	var y0 := Plan.lv_d(d, m)
	var y1 := Plan.lv_d(d, m + 1)
	if is_nan(r0) or is_nan(r1) or y1 - y0 < 0.1:
		return {}
	var lean := (r0 - r1) / (y1 - y0)
	var n := (Plan.out_n_d(d, f) + Vector3(0.0, lean, 0.0)).normalized()
	return {"r0": r0, "y0": y0, "r1": r1, "y1": y1, "lean": lean, "n": n}


## The point on riser rs (from riser()) at a, dy above its foot, out metres in front of the face.
static func on_riser(fr: Fr, rs: Dictionary, a: float, dy: float, out := 0.0) -> Vector3:
	return fr.p(a, float(rs["r0"]) - float(rs["lean"]) * dy, float(rs["y0"]) + dy) + (rs["n"] as Vector3) * out


static func wall(c: Vector3, t: Vector3, n: Vector3) -> Wall:
	var w := Wall.new()
	w.c = c
	var hz := Vector3(n.x, 0.0, n.z)
	var l := hz.length()
	if l < 1e-4:
		hz = Vector3.UP.cross(t)
		l = maxf(hz.length(), 1e-4)
	w.h = hz / l
	w.lean = n.y / l if absf(n.y) > 1e-6 else 0.0
	var th := Vector3(t.x, 0.0, t.z)
	w.t = th.normalized() if th.length() > 1e-4 else Vector3.UP.cross(w.h).normalized()
	return w


# -------------------------------------------------------------------------------------------
# colours

## The kit's colours, toned for this job (ctx.c, memoised per job). Keys: stone, stone_side,
## stone_top, stone_under, tread, step_riser, iron, door, glass, slate, recess, recess_side,
## niche_back, figure, water, paving, kerb, inlay, lip_lit, awning, awning_under, awning_side,
## umbrella, umbrella_under, seat, table, lamp, soil.
static func colours(ctx) -> Dictionary:
	var pl: Dictionary = ctx.palette
	return {
		"stone": ctx.c(STONE), "stone_side": ctx.c(STONE_SIDE), "stone_top": ctx.c(STONE_TOP),
		"stone_under": ctx.c(STONE_UNDER), "tread": ctx.c(TREAD), "step_riser": ctx.c(STEP_RISER),
		"iron": ctx.c(IRON), "door": ctx.c(DOOR), "glass": ctx.c(GLASS), "slate": ctx.c(SLATE),
		"recess": ctx.c(RECESS), "recess_side": ctx.c(RECESS_SIDE), "niche_back": ctx.c(NICHE_BACK),
		"figure": ctx.c(FIGURE), "water": ctx.c(WATER), "paving": ctx.c(PAVING), "kerb": ctx.c(KERB),
		"inlay": ctx.c(INLAY), "lip_lit": ctx.c(LIP_LIT), "awning": pl.get("awning", ctx.c(Plan.AWNING)),
		"awning_under": ctx.c(AWNING_UNDER), "awning_side": ctx.c(AWNING_SIDE),
		"umbrella": pl.get("umbrella", ctx.c(Color("#8a7763"))), "umbrella_under": ctx.c(UMBRELLA_UNDER),
		"seat": ctx.c(SEAT), "table": ctx.c(TABLE), "lamp": pl.get("hot_core", Plan.HOT_CORE), "soil": ctx.c(SOIL),
	}


## A palette for stone solids from colours(ctx).
static func stone(col: Dictionary) -> Dictionary:
	return {"front": col["stone"], "side": col["stone_side"], "top": col["stone_top"],
		"bottom": col["stone_under"], "back": col["stone_side"]}


## The colours of a frame round an opening (ring()): stone front, darker reveals.
static func _frame_cols(pal: Dictionary) -> Dictionary:
	return {"front": pal.get("stone", STONE), "side": pal.get("stone_side", STONE_SIDE), "in": pal.get("recess_side", RECESS_SIDE),
		"top": pal.get("stone_top", STONE_TOP), "under": pal.get("stone_under", STONE_UNDER)}


static func _pick(pal, nn: Vector3, fn: Vector3) -> Color:
	if pal is Color:
		return pal
	var d: Dictionary = pal
	var front: Color = d.get("front", d.get("all", Color.MAGENTA))
	if nn.y > 0.7:
		return d.get("top", front)
	if nn.y < -0.7:
		return d.get("bottom", d.get("top", front))
	if fn != Vector3.ZERO:
		var c := nn.dot(fn)
		if c > 0.5:
			return front
		if c < -0.5:
			return d.get("back", d.get("side", front))
	return d.get("side", front)


# -------------------------------------------------------------------------------------------
# the batch writer

## Appends quads to b.target exactly as b.quad(p0, p1, p2, p3, col, n) would write them (the same
## vertices, the same winding as Builder._tri with FRONT_CW, the fog weight b.fog in the colour's
## alpha, the lamp receptivity b.light in UV2), but in one batch: pts holds 4 corners per quad, nrm
## and col one entry per quad. If the buffer's arrays ever came back as copies (nothing appended),
## it writes the faces through b.quad instead, so the result is never lost.
static func emit(b, pts: PackedVector3Array, nrm: PackedVector3Array, col: PackedColorArray) -> void:
	var nq := nrm.size()
	if nq == 0 or pts.size() < nq * 4 or col.size() < nq:
		return
	var nv := nq * 6
	var vv := PackedVector3Array()
	vv.resize(nv)
	var nn := PackedVector3Array()
	nn.resize(nv)
	var cc := PackedColorArray()
	cc.resize(nv)
	var fw: float = b.fog
	var k := 0
	for i in nq:
		var p0 := pts[i * 4]
		var p1 := pts[i * 4 + 1]
		var p2 := pts[i * 4 + 2]
		var p3 := pts[i * 4 + 3]
		var n := nrm[i]
		var c := col[i]
		c.a = fw
		vv[k] = p0
		if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
			vv[k + 1] = p2
			vv[k + 2] = p1
		else:
			vv[k + 1] = p1
			vv[k + 2] = p2
		vv[k + 3] = p0
		if (p2 - p0).cross(p3 - p0).dot(n) > 0.0:
			vv[k + 4] = p3
			vv[k + 5] = p2
		else:
			vv[k + 4] = p2
			vv[k + 5] = p3
		for j in 6:
			nn[k + j] = n
			cc[k + j] = c
		k += 6
	var tg = b.target
	var n0: int = tg.verts.size()
	tg.verts.append_array(vv)
	if tg.verts.size() == n0:
		for i in nq:
			b.quad(pts[i * 4], pts[i * 4 + 1], pts[i * 4 + 2], pts[i * 4 + 3], col[i], nrm[i])
		return
	tg.normals.append_array(nn)
	tg.colors.append_array(cc)
	var uv := PackedVector2Array()
	uv.resize(nv)
	uv.fill(Vector2.ZERO)
	tg.uvs.append_array(uv)
	var uv2 := PackedVector2Array()
	uv2.resize(nv)
	uv2.fill(Vector2(float(b.light), 0.0))
	tg.uv2s.append_array(uv2)
	var z4 := PackedFloat32Array()
	z4.resize(nv * 4)
	z4.fill(0.0)
	tg.c0.append_array(z4)
	tg.c1.append_array(z4)


## One quad into the batch arrays: base + e1 * (a0..a1) + e2 * (b0..b1), normal n, colour c.
static func _rq(pts: PackedVector3Array, nrm: PackedVector3Array, col: PackedColorArray, base: Vector3, e1: Vector3, e2: Vector3,
		a0: float, a1: float, b0: float, b1: float, n: Vector3, c: Color) -> void:
	pts.append(base + e1 * a0 + e2 * b0)
	pts.append(base + e1 * a1 + e2 * b0)
	pts.append(base + e1 * a1 + e2 * b1)
	pts.append(base + e1 * a0 + e2 * b1)
	nrm.append(n)
	col.append(c)


# -------------------------------------------------------------------------------------------
# primitives copied from the lab's terrace.gd (DESIGN 4.1), completed

## A closed solid from 8 corners (0-3 the bottom ring, 4-7 the top ring, in the same order).
## Normals point away from the centroid. pal: a Color or a palette Dictionary chosen by the face
## normal (fn: the front direction; ZERO = by up and down only). bottom false skips face 0-3.
## Written in one batch (emit).
static func hexa(b, c: Array, pal, fn := Vector3.ZERO, bottom := true) -> void:
	var cen := Vector3.ZERO
	for p in c:
		cen += p as Vector3
	cen /= 8.0
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	for k in 6:
		if k == 0 and not bottom:
			continue
		var fc: Array = _FACES[k]
		var p0: Vector3 = c[fc[0]]
		var p1: Vector3 = c[fc[1]]
		var p2: Vector3 = c[fc[2]]
		var p3: Vector3 = c[fc[3]]
		var nn: Vector3 = (p2 - p0).cross(p3 - p1)
		if nn.length_squared() < 1e-10:
			continue
		nn = nn.normalized()
		if nn.dot((p0 + p1 + p2 + p3) * 0.25 - cen) < 0.0:
			nn = -nn
		pts.append(p0)
		pts.append(p1)
		pts.append(p2)
		pts.append(p3)
		nrm.append(nn)
		col.append(_pick(pal, nn, fn))
	emit(b, pts, nrm, col)


## The same solid written face by face through b.quad (the path before the batch writer). Kept
## only so kit/light.gd's stress run can measure both and prove emit() writes the same vertices.
static func hexa_by_quad(b, c: Array, pal, fn := Vector3.ZERO, bottom := true) -> void:
	var cen := Vector3.ZERO
	for p in c:
		cen += p as Vector3
	cen /= 8.0
	for k in 6:
		if k == 0 and not bottom:
			continue
		var fc: Array = _FACES[k]
		var p0: Vector3 = c[fc[0]]
		var p1: Vector3 = c[fc[1]]
		var p2: Vector3 = c[fc[2]]
		var p3: Vector3 = c[fc[3]]
		var nn: Vector3 = (p2 - p0).cross(p3 - p1)
		if nn.length_squared() < 1e-10:
			continue
		nn = nn.normalized()
		if nn.dot((p0 + p1 + p2 + p3) * 0.25 - cen) < 0.0:
			nn = -nn
		b.quad(p0, p1, p2, p3, _pick(pal, nn, fn), nn)


## The 8 corners of an axis box (for hexa).
static func box_corners(lo: Vector3, hi: Vector3) -> Array:
	return [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
		Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]


## An axis box from lo to hi in model coordinates.
static func box(b, lo: Vector3, hi: Vector3, pal, bottom := true, fn := Vector3.ZERO) -> void:
	hexa(b, box_corners(lo, hi), pal, fn, bottom)


## A box in a face frame: a0..a1 along, r0..r1 out, y0..y1 up. The front of pal faces out.
static func lbox(b, fr: Fr, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, pal, bottom := true) -> void:
	hexa(b, [fr.p(a0, r0, y0), fr.p(a1, r0, y0), fr.p(a1, r1, y0), fr.p(a0, r1, y0),
		fr.p(a0, r0, y1), fr.p(a1, r0, y1), fr.p(a1, r1, y1), fr.p(a0, r1, y1)], pal, fr.n, bottom)


## A thin closed bar of w x h section from a to c.
static func bar(b, a: Vector3, c: Vector3, w: float, h: float, col) -> void:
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


## A flat panel readable from both sides: a closed slab GAP thick round the quad p0..p3 (two
## faces and four edge strips), so the inside check never sees an open edge or a face in the
## plane of another. The back is a little darker.
static func two_sided(b, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var nn := (p2 - p0).cross(p3 - p1)
	if nn.length_squared() < 1e-10:
		return
	nn = nn.normalized()
	var o := nn * (GAP * 0.5)
	var pp := [p0, p1, p2, p3]
	var pts := PackedVector3Array([p0 + o, p1 + o, p2 + o, p3 + o, p0 - o, p1 - o, p2 - o, p3 - o])
	var nrm := PackedVector3Array([nn, -nn])
	var cols := PackedColorArray([col, col.darkened(0.12)])
	var cen := (p0 + p1 + p2 + p3) * 0.25
	for k in 4:
		var a: Vector3 = pp[k]
		var c: Vector3 = pp[(k + 1) % 4]
		var en := (c - a).cross(nn).normalized()
		if en.dot((a + c) * 0.5 - cen) < 0.0:
			en = -en
		pts.append(a + o)
		pts.append(c + o)
		pts.append(c - o)
		pts.append(a - o)
		nrm.append(en)
		cols.append(col)
	emit(b, pts, nrm, cols)


## A flat triangle readable from both sides: a closed prism GAP thick (two faces, three edges).
static func two_tri(b, p0: Vector3, p1: Vector3, p2: Vector3, col: Color) -> void:
	var nn := (p1 - p0).cross(p2 - p0)
	if nn.length_squared() < 1e-10:
		return
	nn = nn.normalized()
	var o := nn * (GAP * 0.5)
	b.tri(p0 + o, p1 + o, p2 + o, col, nn)
	b.tri(p0 - o, p1 - o, p2 - o, col.darkened(0.12), -nn)
	var pp := [p0, p1, p2]
	var cen := (p0 + p1 + p2) / 3.0
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	for k in 3:
		var a: Vector3 = pp[k]
		var c: Vector3 = pp[(k + 1) % 3]
		var en := (c - a).cross(nn).normalized()
		if en.dot((a + c) * 0.5 - cen) < 0.0:
			en = -en
		pts.append(a + o)
		pts.append(c + o)
		pts.append(c - o)
		pts.append(a - o)
		nrm.append(en)
		cols.append(col)
	emit(b, pts, nrm, cols)


## A rectangular frame round an opening as ONE closed shape: the front ring, the outer sides and
## the inner reveals (12 faces; 9 for a U frame), written in one batch. In the axes o (origin), u
## (across), v (up), z (out toward the viewer; u, v, z orthonormal): the opening x0..x1 by y0..y1;
## the frame fw wide at both sides, fh over the head and fb under the sill (fb <= 0: a U frame whose
## cheeks go down to y0 - SINK into the floor); from z0 (inside the wall) out to z1. The face at z0
## lies inside the wall and is drawn only when closed is true (a free-standing ring: a coping).
## cols: {"front", "side" (outer sides), "in" (the reveals), "top" (faces +v), "under" (faces -v)}.
## With o, u, v, z = W.c, W.t, UP, W.h it stands plumb on any wall.
static func ring(b, o: Vector3, u: Vector3, v: Vector3, z: Vector3, x0: float, x1: float, y0: float, y1: float,
		fw: float, fh: float, fb: float, z0: float, z1: float, cols: Dictionary, closed := false) -> void:
	var cf: Color = cols.get("front", STONE)
	var cs: Color = cols.get("side", STONE_SIDE)
	var ci: Color = cols.get("in", RECESS_SIDE)
	var ct: Color = cols.get("top", STONE_TOP)
	var cu: Color = cols.get("under", STONE_UNDER)
	var sx0 := x0 - fw
	var sx1 := x1 + fw
	var sy1 := y1 + fh
	var sill := fb > 0.0
	var sy0 := y0 - fb if sill else y0 - SINK
	var yi := y0 if sill else sy0
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var zs := [z1, z0] if closed else [z1]
	for zz in zs:
		var f := o + z * float(zz)
		var nz := z if float(zz) == z1 else -z
		_rq(pts, nrm, col, f, u, v, sx0, x0, sy0, sy1, nz, cf)
		_rq(pts, nrm, col, f, u, v, x1, sx1, sy0, sy1, nz, cf)
		_rq(pts, nrm, col, f, u, v, x0, x1, y1, sy1, nz, cf)
		if sill:
			_rq(pts, nrm, col, f, u, v, x0, x1, sy0, y0, nz, cf)
	# the outer sides
	_rq(pts, nrm, col, o + u * sx0, z, v, z0, z1, sy0, sy1, -u, cs)
	_rq(pts, nrm, col, o + u * sx1, z, v, z0, z1, sy0, sy1, u, cs)
	_rq(pts, nrm, col, o + v * sy1, u, z, sx0, sx1, z0, z1, v, ct)
	if sill:
		_rq(pts, nrm, col, o + v * sy0, u, z, sx0, sx1, z0, z1, -v, cu)
	# the reveals
	_rq(pts, nrm, col, o + u * x0, z, v, z0, z1, yi, y1, u, ci)
	_rq(pts, nrm, col, o + u * x1, z, v, z0, z1, yi, y1, -u, ci)
	_rq(pts, nrm, col, o + v * y1, u, z, x0, x1, z0, z1, -v, ci)
	if sill:
		_rq(pts, nrm, col, o + v * y0, u, z, x0, x1, z0, z1, v, ct)
	emit(b, pts, nrm, col)


## The lab's radial additive quad (a soft round glow, 0 at the rim) on the plane of ax and ay.
## Round: use kit/light.gd pool() for floors and soffits and wash() for walls.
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


# -------------------------------------------------------------------------------------------
# masonry

## A pier standing on the floor at a: w wide, d deep behind its front r_front, from y0 to y1,
## with a base course (base m tall, a little wider and proud). Bottoms skipped, sunk SINK.
static func pier(b, fr: Fr, a: float, r_front: float, y0: float, y1: float, pal, w := 0.8, d := 0.8, base := 0.45) -> void:
	lbox(b, fr, a - w * 0.5, a + w * 0.5, r_front - d, r_front, y0 - SINK, y1, pal, false)
	if base > 0.0:
		lbox(b, fr, a - w * 0.62, a + w * 0.62, r_front - d - 0.1, r_front + 0.1, y0 - SINK, y0 + base, pal, false)


## A PLUMB block on the battered riser rs (from riser()): a pilaster, a shop-front pier, a door
## surround. a0..a1 along, dy0..dy1 above the riser's foot. Its front face stands vertical, `out`
## metres in front of the riser face at dy0 (where the face is furthest out); its back follows the
## batter SINK inside the face, so nothing leans and no gap opens at the top. out is raised so the
## front still stands 0.05 m proud at dy1. Use it in place of a box that follows the riser.
static func plumb_slab(b, fr: Fr, rs: Dictionary, a0: float, a1: float, dy0: float, dy1: float, out: float, pal, bottom := false) -> void:
	var lean := float(rs["lean"])
	var r_face := float(rs["r0"]) - lean * dy0
	var y0 := float(rs["y0"])
	out = maxf(out, lean * (dy1 - dy0) + 0.05)
	var rf := r_face + out
	hexa(b, [on_riser(fr, rs, a0, dy0, -SINK), on_riser(fr, rs, a1, dy0, -SINK), fr.p(a1, rf, y0 + dy0), fr.p(a0, rf, y0 + dy0),
		on_riser(fr, rs, a0, dy1, -SINK), on_riser(fr, rs, a1, dy1, -SINK), fr.p(a1, rf, y0 + dy1), fr.p(a0, rf, y0 + dy1)],
		pal, fr.n, bottom)


## A slab a0..a1 x r0..r1 with its top at y_top and th thick, closed; lip_h > 0 adds an upstand
## along the outer edge (r1), lip_w deep, standing 0.03 proud of the slab's front and ends.
static func slab(b, fr: Fr, a0: float, a1: float, r0: float, r1: float, y_top: float, th: float, pal, lip_h := 0.0, lip_w := 0.25) -> void:
	lbox(b, fr, a0, a1, r0, r1, y_top - th, y_top, pal)
	if lip_h > 0.0:
		var lo := minf(a0, a1) - 0.03
		var hi := maxf(a0, a1) + 0.03
		var ro := maxf(r0, r1)
		lbox(b, fr, lo, hi, ro - lip_w, ro + 0.03, y_top - th + 0.03, y_top + lip_h, pal)


## A step run on the stair line (a0, y0) -> (a1, y1) across r0..r1, n risers (n treads; the
## last tread ends flush with the floor at y1). The inner corner of every step lies on the line,
## so the shell's band (0.06 m under the line) never shows through, and every nose stands one rise
## above the line. The walker belongs on the ramp half a rise higher: step_walk() gives it, so the
## feet never sink more than half a rise (check_terrace.md found the ramp 0.17 m under the noses).
## pal: Color or {"tread", "riser", "side"} (colours(ctx) works: tread, step_riser, stone_side).
## cheeks: close both sides with a face from the steps down to 0.12 m under the line, and the head
## (false when the sides go into walls and the head into a landing). The last tread lies on the
## line's top (y1), 0.06 m over the shell's landing band. Returns {"rise", "run", "walk": step_walk(...)}.
static func step_run(b, fr: Fr, a0: float, a1: float, y0: float, y1: float, r0: float, r1: float, n: int, pal, cheeks := true) -> Dictionary:
	n = maxi(n, 1)
	var c_tread: Color
	var c_riser: Color
	var c_side: Color
	if pal is Dictionary:
		c_tread = pal.get("tread", TREAD)
		c_riser = pal.get("step_riser", pal.get("riser", STEP_RISER))
		c_side = pal.get("stone_side", pal.get("side", STONE_SIDE))
	else:
		c_tread = pal
		c_riser = (pal as Color).darkened(0.3)
		c_side = (pal as Color).darkened(0.2)
	var rise := (y1 - y0) / float(n)
	var run := (a1 - a0) / float(n)
	var down := -fr.t * signf(run)           # risers face down the flight
	var sr := signf(r1 - r0)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	for i in n:
		var ai := a0 + float(i) * run
		var ya := y0 + float(i) * rise
		var yb := ya + rise
		pts.append_array(PackedVector3Array([fr.p(ai, r0, ya), fr.p(ai, r1, ya), fr.p(ai, r1, yb), fr.p(ai, r0, yb)]))
		nrm.append(down)
		col.append(c_riser)
		pts.append_array(PackedVector3Array([fr.p(ai, r0, yb), fr.p(ai, r1, yb), fr.p(ai + run, r1, yb), fr.p(ai + run, r0, yb)]))
		nrm.append(Vector3.UP)
		col.append(c_tread if i % 2 == 0 else c_tread.darkened(0.04))
		if cheeks:
			var lo0 := ya - 0.12
			var lo1 := ya + rise - 0.12
			for rr in [[r0, -fr.n * sr], [r1, fr.n * sr]]:
				var r := float(rr[0])
				pts.append_array(PackedVector3Array([fr.p(ai, r, lo0), fr.p(ai + run, r, lo1), fr.p(ai + run, r, yb), fr.p(ai, r, yb)]))
				nrm.append(rr[1])
				col.append(c_side)
	if cheeks:
		# the head of the run, from 0.12 m under the line up to the last tread, facing up the flight
		pts.append_array(PackedVector3Array([fr.p(a1, r0, y1 - 0.12), fr.p(a1, r1, y1 - 0.12), fr.p(a1, r1, y1), fr.p(a1, r0, y1)]))
		nrm.append(-down)
		col.append(c_side)
	emit(b, pts, nrm, col)
	return {"rise": rise, "run": run, "walk": step_walk(a0, a1, y0, y1, n)}


## The walk ramp of a step run (as (a, y) pairs): the stair line moved half a tread down the
## flight, so it runs through the middle of every riser and meets both floors.
static func step_walk(a0: float, a1: float, y0: float, y1: float, n: int) -> PackedVector2Array:
	var half := (a1 - a0) / float(maxi(n, 1)) * 0.5
	return PackedVector2Array([Vector2(a0 - half, y0), Vector2(a1 - half, y1)])


# -------------------------------------------------------------------------------------------
# rails, copings, planters, floor bands, awnings

static func _v3(v) -> Vector3:
	if v is Vector3:
		return v
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


## A rail on a walk edge e (game.walk_edges item: "a", "b" floor points in model coordinates,
## "h" the height; ramps slope): ONE top bar (RAIL_BAR, reaching RAIL_BAR / 2 past both ends so
## corners join) and posts at both ends and at most POST_STEP apart, sunk SINK into the floor.
## Draw it in ctx.near.
static func rail(b, e: Dictionary, col) -> void:
	var pa := _v3(e.get("a", Vector3.ZERO))
	var pb := _v3(e.get("b", Vector3.ZERO))
	var h := float(e.get("h", RAIL_H)) if e.get("h", null) != null else RAIL_H
	var v := pb - pa
	var l := v.length()
	if l < 0.05:
		return
	var dv := v / l
	var top := Vector3(0.0, h - RAIL_BAR * 0.5, 0.0)
	bar(b, pa + top - dv * (RAIL_BAR * 0.5), pb + top + dv * (RAIL_BAR * 0.5), RAIL_BAR, RAIL_BAR, col)
	var np := maxi(1, int(ceil(l / POST_STEP)))
	for j in np + 1:
		var p := pa.lerp(pb, float(j) / float(np))
		bar(b, p - Vector3(0.0, SINK, 0.0), p + Vector3(0.0, h - RAIL_BAR, 0.0), RAIL_POST, RAIL_POST, col)


## The coping on top of a planter wall (or any low wall): p0, p1 the middle of the wall's top
## edge (may slope), w the wall's width. A closed band over hangs `over` on every side and stands
## th - 0.04 above the wall top (its underside 0.04 inside the wall). pal: a Color or palette.
static func planter_lip(b, p0: Vector3, p1: Vector3, w: float, pal, th := 0.12, over := 0.06) -> void:
	var v := p1 - p0
	var hv := Vector3(v.x, 0.0, v.z)
	if hv.length() < 0.05:
		return
	var dv := v.normalized()
	var s := Vector3.UP.cross(hv.normalized()) * (w * 0.5 + over)
	var q0 := p0 - dv * over
	var q1 := p1 + dv * over
	var lo := Vector3(0.0, -0.04, 0.0)
	var hi := Vector3(0.0, th - 0.04, 0.0)
	hexa(b, [q0 - s + lo, q0 + s + lo, q1 + s + lo, q1 - s + lo, q0 - s + hi, q0 + s + hi, q1 + s + hi, q1 - s + hi], pal)


## A free-standing palm planter for a walk or a landing: a stone box w (along t) x d x h standing
## on the floor point p (its bottom skipped, sunk SINK), its top the dark soil 0.1 m under the rim,
## and a coping ring 0.26 m wide over the rim (overhanging 0.06, closed underneath). Two shapes.
## pal keys: stone, stone_top, stone_side, soil. Returns {"soil": the soil top's centre, "line":
## [p0, p1] along t on the soil top (for Flora.clump's "line"), "w": the planted width across,
## "top": the coping's top height, "faces": [[q0, q1, n_out], x4] the box's four faces' top edges
## just under the coping (for Light.lip_strip, a lit lip on the side the city or the walker sees)}.
static func palm_planter(b, p: Vector3, t: Vector3, pal: Dictionary, w := 2.4, d := 2.4, h := 0.75) -> Dictionary:
	var tt := Vector3(t.x, 0.0, t.z).normalized()
	if tt.length() < 0.5:
		tt = Vector3.RIGHT
	var ss := Vector3.UP.cross(tt).normalized()
	var hw := w * 0.5
	var hd := d * 0.5
	var y0 := p.y - SINK
	var ys := p.y + h - 0.1
	var st: Color = pal.get("stone", STONE)
	hexa(b, [p - tt * hw - ss * hd + Vector3(0, y0 - p.y, 0), p + tt * hw - ss * hd + Vector3(0, y0 - p.y, 0),
		p + tt * hw + ss * hd + Vector3(0, y0 - p.y, 0), p - tt * hw + ss * hd + Vector3(0, y0 - p.y, 0),
		p - tt * hw - ss * hd + Vector3(0, ys - p.y, 0), p + tt * hw - ss * hd + Vector3(0, ys - p.y, 0),
		p + tt * hw + ss * hd + Vector3(0, ys - p.y, 0), p - tt * hw + ss * hd + Vector3(0, ys - p.y, 0)],
		{"front": st, "side": st, "top": pal.get("soil", SOIL)}, Vector3.ZERO, false)
	var cw := 0.26
	var co := Vector3(p.x, p.y + h - 0.14, p.z)
	var cc := {"front": pal.get("stone_top", STONE_TOP), "side": st, "in": pal.get("stone_side", STONE_SIDE), "top": st, "under": st}
	ring(b, co, tt, ss, Vector3.UP, -hw + cw - 0.06, hw - cw + 0.06, -hd + cw - 0.06, hd - cw + 0.06, cw, cw, cw, 0.0, 0.18, cc, true)
	var soil := Vector3(p.x, ys, p.z)
	var ye := Vector3(0.0, p.y + h - 0.14 - p.y, 0.0)
	var faces := []
	for sg in [-1.0, 1.0]:
		var s := float(sg)
		faces.append([p - tt * hw + ss * (hd * s) + ye, p + tt * hw + ss * (hd * s) + ye, ss * s])
		faces.append([p + tt * (hw * s) - ss * hd + ye, p + tt * (hw * s) + ss * hd + ye, tt * s])
	return {"soil": soil, "line": [soil - tt * maxf(hw - 0.45, 0.1), soil + tt * maxf(hw - 0.45, 0.1)], "w": maxf(d - 0.7, 0.3),
		"top": p.y + h + 0.04, "faces": faces}


## A flat band on a floor: p0, p1 the band's middle line ON the floor (model points; may slope),
## w its width across. One quad lift m over the floor (never in its plane), facing up, in one flat
## stone value: no texture. For a paving band, a kerb band or an inlay line (the wrappers below
## give the values and the lifts that keep crossings apart). Draw it in b (it structures the floor
## from afar) or in ctx.near.
static func band(b, p0: Vector3, p1: Vector3, w: float, col, lift := BAND_LIFT) -> void:
	var v := p1 - p0
	var hv := Vector3(v.x, 0.0, v.z)
	if hv.length() < 0.05 or w <= 0.0:
		return
	var s := Vector3.UP.cross(hv.normalized()) * (w * 0.5)
	var up := Vector3(0.0, lift, 0.0)
	var q0 := p0 - s + up
	var q1 := p1 - s + up
	var q2 := p1 + s + up
	var q3 := p0 + s + up
	var nn := (q1 - q0).cross(q3 - q0).normalized()
	if nn.y < 0.0:
		nn = -nn
	var c: Color = col if col is Color else _pick(col, Vector3.UP, Vector3.ZERO)
	emit(b, PackedVector3Array([q0, q1, q2, q3]), PackedVector3Array([nn]), PackedColorArray([c]))


## A paving band (a step lighter than the walk: pal "paving"), e.g. 1.2-2 m wide along an arcade edge.
static func paving_band(b, p0: Vector3, p1: Vector3, w: float, pal) -> void:
	band(b, p0, p1, w, pal.get("paving", PAVING) if pal is Dictionary else pal, BAND_LIFT)


## A kerb band (pal "kerb", lighter still), along a walk's outer edge or a bed's edge.
static func kerb_band(b, p0: Vector3, p1: Vector3, pal, w := 0.45) -> void:
	band(b, p0, p1, w, pal.get("kerb", KERB) if pal is Dictionary else pal, KERB_LIFT)


## A dark inlay line (pal "inlay") across the walk, e.g. at each pier axis.
static func inlay(b, p0: Vector3, p1: Vector3, pal, w := 0.12) -> void:
	band(b, p0, p1, w, pal.get("inlay", INLAY) if pal is Dictionary else pal, INLAY_LIFT)


## A shop awning on a wall: c the middle of its top edge on the wall face, t along, n the wall's
## normal, w wide. A sloped cloth dropping `drop` over `reach` out, its underside 0.02 m under it,
## a valance at the front edge and closed side cheeks. pal keys: awning, awning_under, awning_side.
static func awning(b, c: Vector3, t: Vector3, n: Vector3, w: float, pal: Dictionary, drop := 0.8, reach := 1.7, valance := 0.38) -> void:
	var W := wall(c, t, n)
	var top: Color = pal.get("awning", Plan.AWNING)
	var under: Color = pal.get("awning_under", AWNING_UNDER)
	var side: Color = pal.get("awning_side", AWNING_SIDE)
	var hw := w * 0.5
	var z0 := GLASS_OUT
	var z1 := GLASS_OUT + reach
	var sn := (W.h * drop + Vector3.UP * reach).normalized()
	var a0 := W.q(-hw, 0.0, z0)
	var a1 := W.q(hw, 0.0, z0)
	var b1 := W.q(hw, -drop, z1)
	var b0 := W.q(-hw, -drop, z1)
	var dn := -sn * 0.02
	emit(b, PackedVector3Array([a0, a1, b1, b0, a0 + dn, a1 + dn, b1 + dn, b0 + dn, a0, a1, a1 + dn, a0 + dn]),
		PackedVector3Array([sn, -sn, -W.h]), PackedColorArray([top, under, side]))
	# valance: a closed band along the front edge
	hexa(b, [W.q(-hw, -drop - valance, z1 - 0.05), W.q(hw, -drop - valance, z1 - 0.05), W.q(hw, -drop - valance, z1 + 0.02), W.q(-hw, -drop - valance, z1 + 0.02),
		W.q(-hw, -drop + 0.02, z1 - 0.05), W.q(hw, -drop + 0.02, z1 - 0.05), W.q(hw, -drop + 0.02, z1 + 0.02), W.q(-hw, -drop + 0.02, z1 + 0.02)],
		{"front": top.lightened(0.06), "side": side, "back": under, "top": top, "bottom": under}, W.h)
	# side cheeks, two-sided
	for x in [-hw, hw]:
		two_tri(b, W.q(x, 0.0, z0), W.q(x, -drop, z1), W.q(x, -drop, z0), side)


## A cafe umbrella standing at p (the floor point under its pole): a pole, an 8-sided canopy with
## its rim at `rim` m and apex h above it, two-sided (underside 0.02 lower), with a valance.
## pal keys: umbrella, umbrella_under, iron.
static func umbrella(b, p: Vector3, pal: Dictionary, r := 1.6, h := 0.55, rim := 2.25, segs := 8) -> void:
	var top: Color = pal.get("umbrella", Color("#8a7763"))
	var under: Color = pal.get("umbrella_under", UMBRELLA_UNDER)
	bar(b, p - Vector3(0.0, SINK, 0.0), p + Vector3(0.0, rim + h * 0.85, 0.0), 0.06, 0.06, pal.get("iron", IRON))
	var rc := p + Vector3(0.0, rim, 0.0)
	var apex := rc + Vector3(0.0, h, 0.0)
	var dn := Vector3(0.0, -0.02, 0.0)
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := rc + Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := rc + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		var nn := (p1 - apex).cross(p0 - apex).normalized()
		if nn.y < 0.0:
			nn = -nn
		var col := top if i % 2 == 0 else top.darkened(0.08)
		b.tri(apex, p0, p1, col, nn)
		b.tri(apex + dn, p0 + dn, p1 + dn, under, -nn)
		two_sided(b, p0, p1, p1 - Vector3(0.0, 0.18, 0.0), p0 - Vector3(0.0, 0.18, 0.0), col.darkened(0.15))


## A box w x h x d centred on the floor point p, turned so that its w runs along t.
static func _obox(b, p: Vector3, t: Vector3, w: float, h: float, d: float, col, y0 := 0.0, bottom := true) -> void:
	var tt := Vector3(t.x, 0.0, t.z).normalized() * (w * 0.5)
	var ss := Vector3.UP.cross(tt.normalized()) * (d * 0.5)
	var lo := p + Vector3(0.0, y0, 0.0)
	var hi := lo + Vector3(0.0, h, 0.0)
	hexa(b, [lo - tt - ss, lo + tt - ss, lo + tt + ss, lo - tt + ss, hi - tt - ss, hi + tt - ss, hi + tt + ss, hi - tt + ss], col, Vector3.ZERO, bottom)


## A cafe table at p (floor point) with `chairs` chairs (1 or 2) on either side along t, as flat
## dark shapes: a stem, a flat round top, and per chair a seat slab, a back slab and one leg.
## pal keys: table, seat, iron.
static func table_set(b, p: Vector3, t: Vector3, pal: Dictionary, chairs := 2) -> void:
	var tt := Vector3(t.x, 0.0, t.z).normalized()
	var iron: Color = pal.get("iron", IRON)
	var seat: Color = pal.get("seat", SEAT)
	bar(b, p - Vector3(0.0, SINK, 0.0), p + Vector3(0.0, 0.72, 0.0), 0.07, 0.07, iron)
	# the top: an 8-sided flat disc, two-sided
	var c := p + Vector3(0.0, 0.74, 0.0)
	var tab: Color = pal.get("table", TABLE)
	for i in 8:
		var a0 := TAU * float(i) / 8.0
		var a1 := TAU * float(i + 1) / 8.0
		two_tri(b, c, c + Vector3(cos(a1) * 0.42, 0.0, sin(a1) * 0.42), c + Vector3(cos(a0) * 0.42, 0.0, sin(a0) * 0.42), tab)
	for k in clampi(chairs, 0, 2):
		var sg := -1.0 if k == 0 else 1.0
		var cp := p + tt * (0.78 * sg)
		_obox(b, cp, tt, 0.42, 0.05, 0.42, seat, 0.44)
		_obox(b, cp + tt * (0.2 * sg), tt, 0.05, 0.5, 0.42, seat, 0.47)
		bar(b, cp - Vector3(0.0, SINK, 0.0), cp + Vector3(0.0, 0.45, 0.0), 0.05, 0.05, iron)


## A stone bench centred on the floor point p along t: two plinths and a seat slab overhanging
## them. pal keys: stone, stone_side, stone_top (colours(ctx)), or a Color.
static func bench(b, p: Vector3, t: Vector3, pal, length := 2.0) -> void:
	var sp = stone(pal) if pal is Dictionary and pal.has("stone") else pal
	var tt := Vector3(t.x, 0.0, t.z).normalized()
	for sg in [-1.0, 1.0]:
		_obox(b, p + tt * (float(sg) * (length * 0.5 - 0.3)), tt, 0.35, 0.42 + SINK, 0.4, sp, -SINK, false)
	_obox(b, p, tt, length, 0.09, 0.5, sp, 0.4)


## A street lantern on a post standing at p: a dark post h - 0.6 tall on a base, a lit lamp box
## (pal lamp) and a cap. Returns the lamp's centre (for a halo and kit/light.gd lamp_light()).
## pal keys: iron, lamp.
static func lantern(b, p: Vector3, pal: Dictionary, h := 3.6) -> Vector3:
	var iron: Color = pal.get("iron", IRON)
	var lamp: Color = pal.get("lamp", Plan.HOT_CORE)
	bar(b, p - Vector3(0.0, SINK, 0.0), p + Vector3(0.0, h - 0.58, 0.0), 0.14, 0.14, iron)
	box(b, p + Vector3(-0.17, -SINK, -0.17), p + Vector3(0.17, 0.35, 0.17), iron, false)
	var c := p + Vector3(0.0, h - 0.3, 0.0)
	box(b, c + Vector3(-0.18, -0.28, -0.18), c + Vector3(0.18, 0.28, 0.18), lamp)
	hexa(b, [c + Vector3(-0.27, 0.27, -0.27), c + Vector3(0.27, 0.27, -0.27), c + Vector3(0.27, 0.27, 0.27), c + Vector3(-0.27, 0.27, 0.27),
		c + Vector3(-0.07, 0.46, -0.07), c + Vector3(0.07, 0.46, -0.07), c + Vector3(0.07, 0.46, 0.07), c + Vector3(-0.07, 0.46, 0.07)], iron)
	return c


## A lantern on a wall bracket: c the fixing point on the wall face, n the wall's normal. A back
## plate sunk into the wall, an arm `arm` m out, the lit lamp box standing on its end and a cap.
## Returns the lamp's centre. pal keys: iron, lamp.
static func lantern_wall(b, c: Vector3, n: Vector3, pal: Dictionary, arm := 0.45) -> Vector3:
	var iron: Color = pal.get("iron", IRON)
	var lamp: Color = pal.get("lamp", Plan.HOT_CORE)
	var W := wall(c, Vector3.UP.cross(Vector3(n.x, 0.0, n.z)), n)
	var zb := W.back(-0.2, 0.2)
	hexa(b, [W.q(-0.1, -0.2, zb), W.q(0.1, -0.2, zb), W.q(0.1, -0.2, 0.04), W.q(-0.1, -0.2, 0.04),
		W.q(-0.1, 0.2, zb), W.q(0.1, 0.2, zb), W.q(0.1, 0.2, 0.04), W.q(-0.1, 0.2, 0.04)], iron, W.h)
	bar(b, W.q(0.0, 0.0, 0.0), W.q(0.0, 0.0, arm + 0.03), 0.05, 0.05, iron)
	var lc := W.q(0.0, 0.25, arm)
	box(b, lc + Vector3(-0.14, -0.22, -0.14), lc + Vector3(0.14, 0.22, 0.14), lamp)
	hexa(b, [lc + Vector3(-0.2, 0.21, -0.2), lc + Vector3(0.2, 0.21, -0.2), lc + Vector3(0.2, 0.21, 0.2), lc + Vector3(-0.2, 0.21, 0.2),
		lc + Vector3(-0.05, 0.36, -0.05), lc + Vector3(0.05, 0.36, -0.05), lc + Vector3(0.05, 0.36, 0.05), lc + Vector3(-0.05, 0.36, 0.05)], iron)
	return lc


# -------------------------------------------------------------------------------------------
# openings (built OUT from the wall: detail never cuts the shell)

## A box in a wall basis between x0..x1, y0..y1, z0..z1 (z absolute: vertical faces).
static func _wbox(b, W: Wall, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, pal) -> void:
	hexa(b, [W.q(x0, y0, z0), W.q(x1, y0, z0), W.q(x1, y0, z1), W.q(x0, y0, z1),
		W.q(x0, y1, z0), W.q(x1, y1, z0), W.q(x1, y1, z1), W.q(x0, y1, z1)], pal, W.h)


## A trapezoid solid in a wall basis: y0..y1, half widths hb at the bottom and ht at the top,
## z0..z1 (vertical faces). For a niche figure's silhouette parts.
static func _wtrap(b, W: Wall, y0: float, y1: float, hb: float, ht: float, z0: float, z1: float, pal) -> void:
	hexa(b, [W.q(-hb, y0, z0), W.q(hb, y0, z0), W.q(hb, y0, z1), W.q(-hb, y0, z1),
		W.q(-ht, y1, z0), W.q(ht, y1, z0), W.q(ht, y1, z1), W.q(-ht, y1, z1)], pal, W.h)


## A flat panel on the wall face (following its lean), z out from the face, two-sided.
static func _wpanel(b, W: Wall, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	two_sided(b, W.pl(x0, y0, z), W.pl(x1, y0, z), W.pl(x1, y1, z), W.pl(x0, y1, z), col)


## A back panel on the wall face (following its lean) z out from it, ONE quad facing out: only
## where cheeks and a head close the sides, so its back (against the wall) is never seen.
static func _wback(b, W: Wall, x0: float, x1: float, y0: float, y1: float, z: float, n: Vector3, col: Color) -> void:
	emit(b, PackedVector3Array([W.pl(x0, y0, z), W.pl(x1, y0, z), W.pl(x1, y1, z), W.pl(x0, y1, z)]),
		PackedVector3Array([W.h]), PackedColorArray([col]))


## A door in a stone surround: c the bottom middle of the opening on the wall face, t along, n
## the wall's normal; the opening w x h. A U frame (jambs and lintel as one shape) stands depth
## out, sunk into the wall; a dark leaf pair 0.06 out (one panel and a meeting bar); a dark
## transom above them. pal keys: stone, stone_side, stone_top, stone_under, door, glass, iron.
## Returns {"transom": [bl, br, tr, tl] 0.08 out (for a lit transom), "lamp": the point on the wall
## face for a porch lamp beside it, "front": the floor point 1.5 m in front}.
static func door_leaf(b, c: Vector3, t: Vector3, n: Vector3, w: float, h: float, pal: Dictionary, depth := 0.3) -> Dictionary:
	var W := wall(c, t, n)
	W.front(0.0, h)
	var hw := w * 0.5
	var jw := 0.3
	var zb := W.back(0.0, h + 0.5)
	var fc := _frame_cols(pal)
	fc["in"] = pal.get("stone_side", STONE_SIDE)
	ring(b, W.c, W.t, Vector3.UP, W.h, -hw, hw, 0.0, h, jw, 0.5, 0.0, zb, depth, fc)
	var door: Color = pal.get("door", DOOR)
	var lh := h - 0.65
	_wpanel(b, W, -hw, hw, 0.0, lh, GLASS_OUT, door)
	# the meeting line of the two leaves: a thin closed bar (a slit between two panels would show
	# their open edges to the inside check)
	bar(b, W.pl(0.0, 0.0, GLASS_OUT + 0.03), W.pl(0.0, lh, GLASS_OUT + 0.03), 0.04, 0.04, pal.get("iron", IRON))
	_wpanel(b, W, -hw, hw, lh + 0.05, h - 0.05, GLASS_OUT, pal.get("glass", GLASS))
	return {"transom": [W.pl(-hw, lh + 0.05, 0.08), W.pl(hw, lh + 0.05, 0.08), W.pl(hw, h - 0.05, 0.08), W.pl(-hw, h - 0.05, 0.08)],
		"lamp": W.on(hw + jw + 0.45, 2.4, 0.0), "front": W.q(0.0, 0.0, 1.5)}


## A tall window in a deep reveal: c the bottom middle of the opening on the wall face (the sill
## line), opening w x h. One frame (jambs, head and sill as one shape) stands depth out, and a
## projecting sill under it; everything plumb and sunk into the wall. glass: a dark pane with one
## mullion 0.06 out (false when the LIGHT pass lights it). Returns the pane quad [bl, br, tr, tl]
## 0.08 out for light.lit_window(). pal keys: stone, stone_side, stone_top, stone_under, glass, iron.
static func tall_window(b, c: Vector3, t: Vector3, n: Vector3, w: float, h: float, pal: Dictionary, depth := 0.45, glass := true) -> Array:
	var W := wall(c, t, n)
	W.front(0.0, h)
	var sp := stone(pal)
	var hw := w * 0.5
	var jw := 0.28
	var zb := W.back(-0.3, h + 0.35)
	ring(b, W.c, W.t, Vector3.UP, W.h, -hw, hw, 0.0, h, jw, 0.35, 0.24, zb, depth, _frame_cols(pal))
	_wbox(b, W, -hw - jw - 0.12, hw + jw + 0.12, -0.3, -0.12, zb, depth + 0.1, sp)
	if glass:
		_wback(b, W, -hw, hw, 0.0, h, GLASS_OUT, n, pal.get("glass", GLASS))
		bar(b, W.pl(0.0, 0.0, GLASS_OUT + 0.04), W.pl(0.0, h, GLASS_OUT + 0.04), 0.06, 0.06, pal.get("iron", IRON))
	return [W.pl(-hw, 0.0, 0.08), W.pl(hw, 0.0, 0.08), W.pl(hw, h, 0.08), W.pl(-hw, h, 0.08)]


## A GROUP of count (1-4) tall slots in ONE deep reveal: c the bottom middle of the group on the
## wall face (the sill line), each slot w x h (at least 1.2 x 2.4 m; 1.2-1.6 x 5-6 m is the
## owner's tall slot), gap the plumb mullion pier between two slots. One frame round the whole
## group (sides, head and sill member as one shape) depth out, one projecting sill under it, the
## mullion piers set 0.12 m back from the frame's front. lit: an Array of bools, one per slot; an
## unlit slot gets a dark slate pane (pal "slate", #2a3134) 0.06 out; a lit slot gets nothing here:
## pass its quad to kit/light.gd slot_light() (or lit_window()) in the LIGHT pass. About a third of
## the faces of the same count of tall_window()s. pal keys: stone, stone_side, stone_top,
## stone_under, recess_side, slate. Returns {"panes": [quad, ...] (each [bl, br, tr, tl] 0.08 out),
## "lit": [bool, ...], "sill": [p0, p1] (the sill's front top edge), "lamp": a point on the wall face
## beside the group for a porch lamp, "front": the floor point 1.2 m in front, "n": n}.
static func window_group(b, c: Vector3, t: Vector3, n: Vector3, pal: Dictionary, count := 3, w := 1.3, h := 5.2, gap := 0.75, depth := 0.6, lit := []) -> Dictionary:
	count = clampi(count, 1, 4)
	w = maxf(w, 1.2)
	h = maxf(h, 2.4)
	gap = maxf(gap, 0.3)
	var W := wall(c, t, n)
	W.front(0.0, h)
	var sp := stone(pal)
	var hl := (float(count) * w + float(count - 1) * gap) * 0.5
	var fw := 0.4
	var fh := 0.55
	var fb := 0.3
	var zb := W.back(-fb - 0.1, h + fh)
	ring(b, W.c, W.t, Vector3.UP, W.h, -hl, hl, 0.0, h, fw, fh, fb, zb, depth, _frame_cols(pal))
	_wbox(b, W, -hl - fw - 0.15, hl + fw + 0.15, -fb - 0.08, -fb + 0.1, zb, depth + 0.14, sp)
	var slate: Color = pal.get("slate", SLATE)
	var panes := []
	var flags := []
	var x := -hl
	for i in count:
		if i > 0:
			_wbox(b, W, x - gap, x, -0.05, h + 0.05, zb, depth - 0.12, sp)
		var on := bool(lit[i]) if (lit is Array and i < lit.size()) else false
		if not on:
			_wback(b, W, x, x + w, 0.0, h, GLASS_OUT, n, slate)
		panes.append([W.pl(x, 0.0, 0.08), W.pl(x + w, 0.0, 0.08), W.pl(x + w, h, 0.08), W.pl(x, h, 0.08)])
		flags.append(on)
		x += w + gap
	return {"panes": panes, "lit": flags, "sill": [W.q(-hl - fw - 0.15, -fb + 0.1, depth + 0.14), W.q(hl + fw + 0.15, -fb + 0.1, depth + 0.14)],
		"lamp": W.on(hl + fw + 0.7, 2.6, 0.0), "front": W.q(0.0, -fb - 0.0, depth + 1.2), "n": n}


## A loggia: a dark recess w x h in a stone frame on the wall. c the bottom middle on the wall
## face (the floor line). A U frame (cheeks and head as one shape) standing depth out, sunk into
## the wall; a dark back panel 0.06 out from the face; a parapet `parapet` m tall across the front.
## pal keys: stone, stone_side, stone_top, stone_under, recess, recess_side. Returns {"back":
## [bl, br, tr, tl] of the back wall 0.08 out, "in": the point in the middle of the recess floor}.
## For more than one bay side by side use loggia_wide (one opening, one composition).
static func loggia(b, c: Vector3, t: Vector3, n: Vector3, pal: Dictionary, w := 4.0, h := 6.0, depth := 0.6, parapet := 1.0) -> Dictionary:
	var W := wall(c, t, n)
	W.front(0.0, h)
	var sp := stone(pal)
	var hw := w * 0.5
	var zb := W.back(0.0, h + 0.6)
	ring(b, W.c, W.t, Vector3.UP, W.h, -hw, hw, 0.0, h, 0.4, 0.6, 0.0, zb, depth, _frame_cols(pal))
	_wback(b, W, -hw - 0.02, hw + 0.02, -0.02, h + 0.02, GLASS_OUT, n, pal.get("recess", RECESS))
	_wbox(b, W, -hw - 0.02, hw + 0.02, -SINK, parapet, depth - 0.25, depth - 0.02, sp)
	return {"back": [W.pl(-hw, 0.0, 0.08), W.pl(hw, 0.0, 0.08), W.pl(hw, h, 0.08), W.pl(-hw, h, 0.08)],
		"in": W.pl(0.0, 0.0, depth * 0.5)}


## A WIDE LOGGIA: one opening w (8 to 20 m) x h in a heavy stone frame, the owner's "one wide
## loggia in place of a row of small ones". c the bottom middle on the wall face (the floor line).
## ONE U frame (cheeks 0.7 m, head 0.9 m) standing depth out, 0-2 plumb piers dividing the opening
## (set 0.06 m back from the frame's front), ONE dark back panel (pal "recess") 0.06 out from the
## face, ONE parapet across the front. About 25-30 faces in all. pal keys: stone, stone_side,
## stone_top, stone_under, recess, recess_side. Returns {"back": [bl, br, tr, tl] the whole back
## 0.08 out, "bays": [[bl, br, tr, tl], ...] the back of each bay between piers (for a lit window
## group or a low wash in one bay), "foot": [p0, p1] the back's foot line 0.1 out (for Light.wash:
## a low warm wash), "in": the middle of the recess floor, "n": n}.
static func loggia_wide(b, c: Vector3, t: Vector3, n: Vector3, pal: Dictionary, w := 12.0, h := 6.0, depth := 1.2, piers := 1, parapet := 1.05) -> Dictionary:
	w = clampf(w, 4.0, 24.0)
	var W := wall(c, t, n)
	W.front(0.0, h)
	var sp := stone(pal)
	var hw := w * 0.5
	var cw := 0.7
	var fh := 0.9
	var zb := W.back(0.0, h + fh)
	ring(b, W.c, W.t, Vector3.UP, W.h, -hw, hw, 0.0, h, cw, fh, 0.0, zb, depth, _frame_cols(pal))
	var np := clampi(piers, 0, 2)
	var pw := 0.65
	var xs := [-hw]
	for i in np:
		var xc := -hw + w * float(i + 1) / float(np + 1)
		_wbox(b, W, xc - pw * 0.5, xc + pw * 0.5, -SINK, h + 0.05, zb, depth - 0.06, sp)
		xs.append(xc - pw * 0.5)
		xs.append(xc + pw * 0.5)
	xs.append(hw)
	_wback(b, W, -hw - 0.02, hw + 0.02, -0.02, h + 0.02, GLASS_OUT, n, pal.get("recess", RECESS))
	_wbox(b, W, -hw - 0.02, hw + 0.02, -SINK, parapet, depth - 0.3, depth - 0.02, sp)
	var bays := []
	for i in range(0, xs.size(), 2):
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		bays.append([W.pl(x0, 0.0, 0.08), W.pl(x1, 0.0, 0.08), W.pl(x1, h, 0.08), W.pl(x0, h, 0.08)])
	return {"back": [W.pl(-hw, 0.0, 0.08), W.pl(hw, 0.0, 0.08), W.pl(hw, h, 0.08), W.pl(-hw, h, 0.08)], "bays": bays,
		"foot": [W.pl(-hw + 0.3, 0.0, 0.1), W.pl(hw - 0.3, 0.0, 0.1)], "in": W.pl(0.0, 0.0, depth * 0.5), "n": n}


## A WALL NICHE for a long blank wall (manager's note 8: ONE larger figure on the wall's middle
## stretch, not a row): one tall recess w x h whose floor is a plinth `sill` m over the floor, in a
## stone frame standing depth out; a dark back (pal "niche_back"); and ONE flat figure in it, plumb,
## a step lighter than the stone (pal "figure"): figure "urn" (a footed urn about 0.42 h tall as a
## few flat closed slabs) or "fountain" (a mask, a falling water sheet in pal "water" and a basin).
## c the bottom middle on the wall face. pal keys: stone, stone_side, stone_top, stone_under,
## recess_side, niche_back, figure, water. Returns {"back": [bl, br, tr, tl] 0.08 out, "foot":
## [p0, p1] the niche floor's back line (for Light.wash: one low warm wash), "lamp": a point high in
## the niche, "front": the floor point 1.5 m in front, "n": n}.
static func niche(b, c: Vector3, t: Vector3, n: Vector3, pal: Dictionary, w := 2.4, h := 6.0, depth := 0.9, figure := "urn", sill := 0.8) -> Dictionary:
	var W := wall(c, t, n)
	var hw := w * 0.5
	var fw := 0.5
	var fh := 0.7
	var y0 := sill
	var y1 := sill + h
	W.front(y0, y1)
	var zb := W.back(0.0, y1 + fh)
	ring(b, W.c, W.t, Vector3.UP, W.h, -hw, hw, y0, y1, fw, fh, sill + SINK, zb, depth, _frame_cols(pal))
	_wback(b, W, -hw - 0.02, hw + 0.02, y0 - 0.02, y1 + 0.02, GLASS_OUT, n, pal.get("niche_back", NICHE_BACK))
	var fp := {"front": pal.get("figure", FIGURE), "side": pal.get("stone", STONE), "top": pal.get("stone_top", STONE_TOP),
		"bottom": pal.get("stone_under", STONE_UNDER), "back": pal.get("stone_side", STONE_SIDE)}
	# the figure stands plumb, its back just in front of the back panel where the face is furthest out
	var z0 := W.zf + GLASS_OUT + 0.06
	if figure == "fountain":
		var bw := minf(hw - 0.15, 0.95)
		_wbox(b, W, -bw, bw, y0 - 0.02, y0 + 0.6, z0, minf(depth - 0.05, z0 + 0.85), fp)
		_wbox(b, W, -0.26, 0.26, y0 + 2.2, y0 + 2.7, z0, z0 + 0.28, fp)
		_wbox(b, W, -0.18, 0.18, y0 + 0.55, y0 + 2.25, z0 + 0.12, z0 + 0.17, pal.get("water", WATER))
	else:
		var fh2 := minf(h * 0.42, 2.8)
		var fwd := fh2 * 0.62 * 0.5
		var parts := [[0.0, 0.08, 0.55, 0.45], [0.08, 0.22, 0.28, 0.28], [0.22, 0.55, 0.45, 1.0],
			[0.55, 0.8, 1.0, 0.62], [0.8, 0.9, 0.4, 0.4], [0.9, 1.0, 0.7, 0.76]]
		for pt in parts:
			_wtrap(b, W, y0 + fh2 * float(pt[0]), y0 + fh2 * float(pt[1]) + 0.01, fwd * float(pt[2]), fwd * float(pt[3]), z0, z0 + 0.16, fp)
	return {"back": [W.pl(-hw, y0, 0.08), W.pl(hw, y0, 0.08), W.pl(hw, y1, 0.08), W.pl(-hw, y1, 0.08)],
		"foot": [W.pl(-hw + 0.15, y0, 0.1), W.pl(hw - 0.15, y0, 0.1)], "lamp": W.on(0.0, y0 + h * 0.85, 0.3),
		"front": W.q(0.0, 0.0, depth + 1.5), "n": n}
