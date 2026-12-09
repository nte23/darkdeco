extends RefCounted
## PAINT of the generated towers (lot towers, the main canyon's free towers, the outer city): the
## hand-built buildings' stone and painted light, so a generated wall beside the casino tower or
## THE COURIER reads as the same paint under the same fog, only quieter.
##
## STONE (as tower/light.gd Light.stone and tower/regions/shaft.gd): the shared palette (style
## skill: WALL #1e2c32 on faces looking north / south, WALL_X #223238 east / west, PIER #283840 on
## pier fronts, DEEP #10181d on every face looking up or down), x the open-world installer's TONE
## (openworld/lots/buildings/building.gd: dark colours x 0.7 in linear light, because the city fog
## lifts them) x QUIET (background: a step under the heroes), x a soft height ramp AMB (darker
## low, lighter high) plus a small lift on faces turned to the sky side (SKY, south-east). Edges:
## thin lighter strips on the vertical arrises (EDGE_W wide, EDGE_LIFT lighter). Fog weight 1, as
## the installed buildings. Faces are cut at the AMB knots, so the ramp is exact in vertex colours.
##
## PAINTED LIGHT (no engine lights): a lit group (a few tall strips) is a SOURCE rectangle on a
## face. Around it:
##  * spill(): an additive grid laid just in front of the wall the group stands on (behind the
##    panes), a falloff that reaches further down than up and really ends (k = 0 on the grid's
##    rim, so no seam); the grid is cut at the source's edges and a few rings out, so it is cheap;
##  * the group's own frame (frame(), a sill under it, jambs and a head 1 m wide, standing a
##    little proud): their faces turned to the strips (the reveals) and their fronts take the warm
##    light as vertex colours; faces looking up stay DEEP (no lit top faces);
##  * the piers and fins of the face composition that stand within reach take it on their flanks
##    (lit_col() with the source list).
## k = s x (1 - u^2)^2 / (1 + (d / r)^2), u = d / (RIM x r), d the distance to the source rect in
## the face plane, with distances below the source x DOWN (light washes down further) and above
## x UP. Added in LINEAR light to the stone as k x WARM with a soft knee (tower/light.gd add()).
## Axes: x east, d depth north (world z = -d), y up. Faces: 0 north (+d), 1 south, 2 east, 3 west.

const DK = preload("res://openworld/gen/deco_kit.gd")

const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const PIER_X := Color("#2c3d46")
const DEEP := Color("#10181d")
## the installer's tone (dark colours x TONE in linear light) and the background's step under it
const TONE := 0.7
const QUIET := 0.88
## the height ramp: [y, multiplier], linear between, flat outside (faces are cut at the knots)
const AMB := [[-450.0, 0.42], [-200.0, 0.54], [0.0, 0.64], [160.0, 0.76], [320.0, 0.86], [620.0, 0.96]]
const SKY := Vector3(0.55, 0.35, 0.76)
const SKY_K := 0.22
const EDGE_W := 1.0
const EDGE_O := 0.05
const EDGE_LIFT := 0.16
## fog weights: stone as the installed buildings; the flanks of piers (the dark reveals) a little less
const FW := 1.0
const FW_FLANK := 0.85

const WARM := Color("#f2a04e")
const WARM_HOT := Color("#ffd08a")
const KNEE := 0.75
const RIM := 2.6
const DOWN := 0.55
const UP := 1.35
## fog attenuation of the additive spill (as the lit panes: they fade into the haze together)
const SPILL_FOG := 0.85

static var stats := {}


static func begin() -> void:
	stats = {"spill_quads": 0, "frames": 0}


# ---------------------------------------------------------------------------------------------
# stone

static func amb(y: float) -> float:
	if y <= float(AMB[0][0]):
		return float(AMB[0][1])
	for i in range(1, AMB.size()):
		var y1 := float(AMB[i][0])
		if y <= y1:
			var y0 := float(AMB[i - 1][0])
			return lerpf(float(AMB[i - 1][1]), float(AMB[i][1]), (y - y0) / (y1 - y0))
	return float(AMB[AMB.size() - 1][1])


## The knots strictly inside y0..y1, with y0 and y1: the row edges of a side face.
static func cuts(y0: float, y1: float, extra := []) -> Array:
	var out: Array = [y0]
	var ks: Array = []
	for k in AMB:
		ks.append(float(k[0]))
	for e in extra:
		ks.append(float(e))
	ks.sort()
	for y in ks:
		if y > out[out.size() - 1] + 0.5 and y < y1 - 0.5:
			out.append(y)
	out.append(y1)
	return out


## Base colour of a kind of stone for a face normal: "wall", "pier", "flank" (a pier's side: the
## reveal, darker), "deep". Faces looking up or down are DEEP whatever the kind.
static func base_of(kind: String, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	var ew := absf(n.x) > absf(n.z)
	match kind:
		"pier", "edge":
			return PIER_X if ew else PIER
		"flank":
			return (WALL_X if ew else WALL).lerp(DEEP, 0.45)
		"deep":
			return DEEP
	return WALL_X if ew else WALL


## The unlit stone at height y on a face with normal n (sRGB, alpha = fog weight).
static func stone(kind: String, y: float, n: Vector3, lift := 0.0) -> Color:
	var base := base_of(kind, n)
	var m := amb(y) + lift + (EDGE_LIFT if kind == "edge" else 0.0)
	if absf(n.y) <= 0.5:
		m += SKY_K * maxf(0.0, n.dot(SKY))
	var f := TONE * QUIET * m
	var l := base.srgb_to_linear()
	var o := Color(l.r * f, l.g * f, l.b * f).linear_to_srgb()
	o.a = FW_FLANK if kind == "flank" else FW
	return o


## base plus k of the warm light, in linear light with a soft knee (tower/light.gd add()).
static func add(base: Color, k: float) -> Color:
	if k <= 0.0005:
		return base
	var b := base.srgb_to_linear()
	var w := WARM.srgb_to_linear()
	var o := Color(b.r + w.r * k, b.g + w.g * k, b.b + w.b * k)
	var m := maxf(o.r, maxf(o.g, o.b))
	if m > KNEE:
		var t := clampf((m - KNEE) / (1.6 - KNEE), 0.0, 1.0)
		var sc := (KNEE + (1.0 - KNEE) * (1.0 - (1.0 - t) * (1.0 - t))) / m
		o = Color(o.r * sc, o.g * sc, o.b * sc).lerp(WARM_HOT.srgb_to_linear(), t * 0.35)
	var res := Color(clampf(o.r, 0.0, 1.0), clampf(o.g, 0.0, 1.0), clampf(o.b, 0.0, 1.0)).linear_to_srgb()
	res.a = base.a
	return res


# ---------------------------------------------------------------------------------------------
# sources

## A lit group as a source: on face `face`, plane coordinate `plane` (its surface), along t0..t1,
## y0..y1; s strength, r reach (m).
static func src(face: int, plane: float, t0: float, t1: float, y0: float, y1: float, s := 0.9, r := 4.0) -> Dictionary:
	return {"face": face, "plane": plane, "t0": t0, "t1": t1, "y0": y0, "y1": y1, "s": s, "r": r}


## along-coordinate and plane coordinate of a world point for a face
static func _tp(face: int, p: Vector3) -> Vector2:
	if face < 2:
		return Vector2(p.x, -p.z)
	return Vector2(-p.z, p.x)


## k of one source at world point p (normal n): the in-plane halo; points behind the source's
## plane get none; faces turned away get none; faces turned toward it along the face (reveals,
## pier flanks) take it fully.
static func k_src(s: Dictionary, p: Vector3, n: Vector3) -> float:
	var face := int(s["face"])
	var tp := _tp(face, p)
	var out_s := 1.0 if (face == 0 or face == 2) else -1.0
	var ahead := (tp.y - float(s["plane"])) * out_s
	if ahead < -0.3:
		return 0.0
	var t := tp.x
	var dt := maxf(maxf(float(s["t0"]) - t, t - float(s["t1"])), 0.0)
	var dy := 0.0
	if p.y < float(s["y0"]):
		dy = (float(s["y0"]) - p.y) * DOWN
	elif p.y > float(s["y1"]):
		dy = (p.y - float(s["y1"])) * UP
	var r: float = s["r"]
	var d := sqrt(dt * dt + dy * dy + maxf(ahead, 0.0) * maxf(ahead, 0.0) * 0.5)
	var u := d / (RIM * r)
	if u >= 1.0:
		return 0.0
	var k := float(s["s"]) * (1.0 - u * u) * (1.0 - u * u) / (1.0 + (d / r) * (d / r))
	# facing: the face's own normal (a wall: full), a flank turned toward the source (full), turned away (none)
	var fn := DK.face_normal(face)
	var facing := 1.0
	if absf(n.dot(fn)) < 0.5:
		var tc := clampf(t, float(s["t0"]), float(s["t1"]))
		var to := (tc - t)
		# the along direction of the face as a world vector
		var av := Vector3(1, 0, 0) if face < 2 else Vector3(0, 0, -1)
		var sd := n.dot(av) * signf(to) if absf(to) > 0.05 else 0.6
		facing = clampf(sd, 0.0, 1.0) * 1.15
	elif n.dot(fn) < 0.0:
		return 0.0
	return k * facing


static func k_all(srcs: Array, p: Vector3, n: Vector3) -> float:
	var k := 0.0
	for s in srcs:
		k += k_src(s, p, n)
	return k


static func lit_col(kind: String, p: Vector3, n: Vector3, srcs: Array, lift := 0.0) -> Color:
	var c := stone(kind, p.y, n, lift)
	if srcs.is_empty() or absf(n.y) > 0.5:
		return c
	return add(c, k_all(srcs, p, n))


# ---------------------------------------------------------------------------------------------
# boxes into deco_kit's batch (decor) and into a Builder (the lot towers' own solids)

## A closed axis-aligned box in deco_kit's batch, painted as `kind`, sides cut at the AMB knots
## (and at extra heights), lit by srcs. mask: DK face bits.
static func box_dk(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, kind: String, mask := DK.F_STD, srcs := [], extra := [], lift := 0.0) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01 or d1 - d0 < 0.01:
		return
	var ys := cuts(y0, y1, extra)
	var z0 := -d0
	var z1 := -d1
	var cf := func(p: Vector3, n: Vector3) -> Color: return lit_col(kind, p, n, srcs, lift)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		if mask & DK.F_N:
			_q(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), DK.N_NORTH, cf)
		if mask & DK.F_S:
			_q(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), DK.N_SOUTH, cf)
		if mask & DK.F_E:
			_q(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), DK.N_EAST, cf)
		if mask & DK.F_W:
			_q(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), DK.N_WEST, cf)
	var tc := stone("deep", y1, DK.N_UP)
	if mask & DK.F_TOP:
		DK.quad(null, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), DK.N_UP, tc, tc, tc, tc, 0.0)
	if mask & DK.F_BOT:
		DK.quad(null, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), DK.N_DOWN, tc, tc, tc, tc, 0.0)


static func _q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, cf: Callable) -> void:
	DK.quad(null, a, b, c, d, n, cf.call(a, n), cf.call(b, n), cf.call(c, n), cf.call(d, n), 0.0)


## The same box into a Builder (b.quad with a shade callable; b.fog is the fog weight).
static func box_b(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, kind := "wall") -> void:
	var ys := cuts(y0, y1)
	var z0 := -d0
	var z1 := -d1
	var sh := func(p: Vector3, n: Vector3) -> Color: return stone(kind, p.y, n)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, DK.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, DK.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, DK.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, DK.N_WEST)
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), stone("deep", y1, DK.N_UP), DK.N_UP)


## Lighter edge strips (EDGE_W wide, EDGE_O proud) on both faces at each vertical corner of the
## footprint f between y0 and y1, into deco_kit's batch. faces: which faces get them (bit per
## face 0..3); kind: the stone they lighten.
static func edges_dk(f: Array, y0: float, y1: float, kind := "wall", faces := 15) -> void:
	if y1 - y0 < 2.0:
		return
	var w := minf(EDGE_W, 0.2 * minf(f[1] - f[0], f[3] - f[2]))
	var ys := cuts(y0, y1)
	var x0: float = f[0]
	var x1: float = f[1]
	var z0: float = -float(f[2])
	var z1: float = -float(f[3])
	var q := EDGE_O
	var cf := func(p: Vector3, n: Vector3) -> Color: return stone(kind, p.y, n, EDGE_LIFT)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		if faces & 1:
			for xs in [[x0, x0 + w], [x1 - w, x1]]:
				_q(Vector3(xs[0], ya, z1 - q), Vector3(xs[1], ya, z1 - q), Vector3(xs[1], yb, z1 - q), Vector3(xs[0], yb, z1 - q), DK.N_NORTH, cf)
		if faces & 2:
			for xs in [[x0, x0 + w], [x1 - w, x1]]:
				_q(Vector3(xs[0], ya, z0 + q), Vector3(xs[1], ya, z0 + q), Vector3(xs[1], yb, z0 + q), Vector3(xs[0], yb, z0 + q), DK.N_SOUTH, cf)
		if faces & 4:
			for zs in [[z0, z0 - w], [z1 + w, z1]]:
				_q(Vector3(x1 + q, ya, zs[0]), Vector3(x1 + q, ya, zs[1]), Vector3(x1 + q, yb, zs[1]), Vector3(x1 + q, yb, zs[0]), DK.N_EAST, cf)
		if faces & 8:
			for zs in [[z0, z0 - w], [z1 + w, z1]]:
				_q(Vector3(x0 - q, ya, zs[0]), Vector3(x0 - q, ya, zs[1]), Vector3(x0 - q, yb, zs[1]), Vector3(x0 - q, yb, zs[0]), DK.N_WEST, cf)


## A 2-point palette for deco_kit's own boxes (DK.tower, DK.dress_face): the stone at y_lo and
## y_hi (split ramp). The faces looking north and south share one colour in a DK palette: they
## get half the south face's sky lift.
static func dk_pal(kind_ns: String, kind_ew: String, y_lo: float, y_hi: float, fw := FW) -> Array:
	var ns_lo := stone(kind_ns, y_lo, DK.N_NORTH, 0.5 * SKY_K * SKY.z)
	var ns_hi := stone(kind_ns, y_hi, DK.N_NORTH, 0.5 * SKY_K * SKY.z)
	var ew_lo := stone(kind_ew, y_lo, DK.N_EAST)
	var ew_hi := stone(kind_ew, y_hi, DK.N_EAST)
	var tp := stone("deep", y_hi, DK.N_UP)
	return [DK.c_fw(ns_lo, fw), DK.c_fw(ns_hi, fw), DK.c_fw(ew_lo, fw), DK.c_fw(ew_hi, fw), DK.c_fw(tp, fw), y_lo, y_hi, true]


# ---------------------------------------------------------------------------------------------
# painted light round a lit group

## The additive spill on the face round source s, laid `off` m in front of its plane (behind the
## panes, which stand DK.PROUD off it). Into b.glowbuf.
static func spill(b, s: Dictionary, off := 0.025) -> void:
	var face := int(s["face"])
	var r: float = s["r"]
	var t0: float = s["t0"]
	var t1: float = s["t1"]
	var y0: float = s["y0"]
	var y1: float = s["y1"]
	var R := RIM * r
	var ts: Array = [t0 - R, t0 - 0.62 * R, t0 - 0.33 * R, t0 - 0.12 * R, t0, t1, t1 + 0.12 * R, t1 + 0.33 * R, t1 + 0.62 * R, t1 + R]
	var ys: Array = [y0 - R / DOWN, y0 - 0.62 * R / DOWN, y0 - 0.35 * R / DOWN, y0 - 0.15 * R / DOWN, y0 - 0.04 * R / DOWN, y0, y1, y1 + 0.12 * R / UP, y1 + 0.35 * R / UP, y1 + 0.65 * R / UP, y1 + R / UP]
	var n := DK.face_normal(face)
	var out_s := 1.0 if (face == 0 or face == 2) else -1.0
	var pl: float = float(s["plane"]) + out_s * off
	var grid: Array = []
	var any := false
	for y in ys:
		var row: Array = []
		for t in ts:
			var p := _world(face, pl, t, y)
			var k := k_src(s, p, n)
			row.append([p, k])
			any = any or k > 1e-4
		grid.append(row)
	if not any:
		return
	var hue := WARM
	var cu0 := Color(1.0, 0.0, 1.0, SPILL_FOG)
	for j in ys.size() - 1:
		for i in ts.size() - 1:
			var q00: Array = grid[j][i]
			var q10: Array = grid[j][i + 1]
			var q11: Array = grid[j + 1][i + 1]
			var q01: Array = grid[j + 1][i]
			if float(q00[1]) + float(q10[1]) + float(q11[1]) + float(q01[1]) < 1e-4:
				continue
			stats["spill_quads"] = int(stats.get("spill_quads", 0)) + 1
			for tr in [[q00, q10, q11], [q00, q11, q01]]:
				for vv in tr:
					b.glowbuf.add_vertex(vv[0], n, Color(hue.r, hue.g, hue.b, clampf(float(vv[1]), 0.0, 1.0)), Vector2.ZERO, Vector2.ZERO, cu0)


static func _world(face: int, plane: float, t: float, y: float) -> Vector3:
	if face < 2:
		return Vector3(t, y, -plane)
	return Vector3(plane, y, -t)


## A box given in face coordinates (along t0..t1, out from the plane o0..o1, y0..y1) into the batch.
static func fbox(face: int, plane: float, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, kind: String, srcs := [], extra := [], mask := DK.F_STD, lift := 0.0) -> void:
	var out_s := 1.0 if (face == 0 or face == 2) else -1.0
	var p0 := plane + out_s * o0
	var p1 := plane + out_s * o1
	var a := minf(p0, p1)
	var c := maxf(p0, p1)
	if face < 2:
		box_dk(t0, t1, y0, y1, a, c, kind, mask, srcs, extra, lift)
	else:
		box_dk(a, c, y0, y1, t0, t1, kind, mask, srcs, extra, lift)


## THE FRAME of a lit group (its reveal): a sill under it, two jambs and a head, FRAME_W wide,
## FRAME_O proud of the surface the group stands on (plane), lit by the group (vertex colours).
## Then the spill on the surface. The panes themselves are the caller's.
const FRAME_W := 1.0
const FRAME_O := 0.7
const SILL_H := 1.4

static func frame(b, s: Dictionary, with_spill := true) -> void:
	var face := int(s["face"])
	var plane: float = s["plane"]
	var t0: float = s["t0"]
	var t1: float = s["t1"]
	var y0: float = s["y0"]
	var y1: float = s["y1"]
	var w := FRAME_W
	var srcs := [s]
	var ex := [y0, y1]
	# sill (under the group, a little wider and further out), jambs, head
	fbox(face, plane, t0 - w - 0.6, t1 + w + 0.6, -DK.EMBED, FRAME_O + 0.35, y0 - SILL_H, y0, "pier", srcs, ex, DK.F_ALL)
	fbox(face, plane, t0 - w, t0, -DK.EMBED, FRAME_O, y0, y1, "pier", srcs, ex, DK.F_ALL)
	fbox(face, plane, t1, t1 + w, -DK.EMBED, FRAME_O, y0, y1, "pier", srcs, ex, DK.F_ALL)
	fbox(face, plane, t0 - w, t1 + w, -DK.EMBED, FRAME_O, y1, y1 + 1.2, "pier", srcs, ex, DK.F_ALL)
	stats["frames"] = int(stats.get("frames", 0)) + 1
	if with_spill:
		spill(b, s)


## A lit group: its frame, the spill, the panes (strips: [[t0, t1], ...] on the source's face,
## the whole height of the source). col: the panes' colour (alpha = fog weight).
static func group(b, s: Dictionary, strips: Array, col: Color, with_frame := true) -> void:
	if with_frame:
		frame(b, s)
	else:
		spill(b, s)
	for sp in strips:
		DK.pane(b, int(s["face"]), float(s["plane"]), sp[0], sp[1], float(s["y0"]), float(s["y1"]), col, 1, 1, 0.0, 1.0)


## A flat palette for deco_kit's own boxes: the stone at height y (no ramp).
static func dk_flat(kind_ns: String, kind_ew: String, y: float, fw := FW) -> Array:
	var p := dk_pal(kind_ns, kind_ew, y, y + 1.0, fw)
	return [p[0], p[0], p[2], p[2], p[4], -1.0e9, 1.0e9]


## Spill round the warm panes DK.lit_strips() drew since the strip log had n_before entries.
static func strips_spill(b, n_before: int, s := 0.6, r := 5.0) -> void:
	for i in range(n_before, DK.strip_log.size()):
		var e: Array = DK.strip_log[i]
		spill(b, src(int(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]), float(e[5]), s, r))
