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
## (fix round 1: the near walls went as pale as the haze behind them and the frame lost its
## layers; the background sits a clear step under the heroes and the fog lifts it less: QUIET
## 0.88 -> 0.74, FW 1 -> 0.66 (the stone itself is near-black: its value in the frame is the
## fog's), sky lift 0.22 -> 0.12, the ramp darker low so a face never flattens to one value)
const QUIET := 0.6
## the height ramp: [y, multiplier], linear between, flat outside (faces are cut at the knots)
const AMB := [[-450.0, 0.3], [-200.0, 0.42], [0.0, 0.52], [160.0, 0.68], [320.0, 0.84], [620.0, 1.0]]
const SKY := Vector3(0.55, 0.35, 0.76)
const SKY_K := 0.06
const EDGE_W := 1.0
const EDGE_O := 0.05
const EDGE_LIFT := 0.3
## (fix round 2: the arris strips of edges_dk() read as neon tubes at grazing angles: a soft step
## instead, EDGE_SOFT lighter on the outer half metre, half that on the inner half, faded out
## toward the head of the face where the sky-lit haze is lightest anyway)
const EDGE_SOFT := 0.12
## pier fronts stand a clear step lighter than the wall (light pier / dark bay / light pier, as the
## concept painting's background towers read at 300 m through the fog)
const PIER_LIFT := 0.3
## fog weights: stone well under the installed buildings' 1 (fix round 1); the flanks of piers
## (the dark reveals) a little less
const FW := 0.66
const FW_FLANK := 0.58
## the stone itself is near-black, so at 300 m a face's value is the fog's: pier fronts take more of
## it and DEEP recesses less, so a face still reads light pier / dark bay / light pier through the
## haze (as the painting's background towers), while near walls stay near-black
const FW_PIER := 0.9
const FW_DEEP := 0.38

const WARM := Color("#f2a04e")
const WARM_HOT := Color("#ffd08a")
const KNEE := 0.75
const RIM := 2.6
const DOWN := 0.55
const UP := 1.35
## fog attenuation of the additive spill (as the lit panes: they fade into the haze together)
const SPILL_FOG := 0.85
## fog weight of the lit groups' panes (fix round 2: 0.8 -> 0.6; at 0.8 the deep canyon's few warm
## marks drowned in the haze and the canyon went dead; the painting keeps warm windows at every depth)
const LIT_FW := 0.6

## THE NEAR STONE (pass 3, item 3: "the faces a player stands or flies closest to are one flat
## near-black value"). The lot towers' own faces (gen/emit_towers.gd) and their facade dressing
## (gen/backdrop_depth.gd) are painted with a CONTEXT set by the caller (near_on() / near_off()):
##  * NEAR_Q instead of QUIET: a step under the heroes' stone (the installer's TONE x 1 + lift),
##    no longer two steps; far off the fog decides the value anyway;
##  * THE HEAD: the sky catches the last HEAD_LEN m under the head of a face, HEAD_LIFT lighter at
##    the cornice (tower/regions/shaft.gd: the lighter band under each pier head). The head of a
##    face is where its plane ends: a solid's own roof or setback, never a joint where the solid
##    above carries the same plane on (face_heads()); crown tiers and tops have none;
##  * EDGE_NEAR: the arris strips of edges_dk() a clear step lighter.
## Cool only (the stone's own hue x a factor): no warm tint on unlit stone. Faces looking up or
## down stay DEEP. Outside the context (outer city, far skyline, bases) nothing changes.
const NEAR_Q := 0.9
const HEAD_LEN := 45.0
const HEAD_LIFT := 0.7
const EDGE_NEAR := 0.3
static var _near := false
## heads of the faces looking north, south, east, west (NAN: no head band)
static var _heads: Array = [NAN, NAN, NAN, NAN]


static func near_on(heads: Array) -> void:
	_near = true
	_heads = heads


static func near_off() -> void:
	_near = false
	_heads = [NAN, NAN, NAN, NAN]


## The heads of solid i's four faces (north, south, east, west): follow the solids standing on it
## while they carry the face's plane on; NAN for a crown tier or a roof piece.
static func face_heads(solids: Array, i: int) -> Array:
	var out: Array = []
	var s0: Dictionary = solids[i]
	var role := String(s0.get("role", "shaft"))
	for k in 4:
		if role == "crown" or role == "roof":
			out.append(NAN)
			continue
		var cur := i
		var guard := 0
		while guard < 16:
			guard += 1
			var nxt := -1
			var s: Dictionary = solids[cur]
			for j in solids.size():
				var o: Dictionary = solids[j]
				if j == cur or absf(float(o["y0"]) - float(s["y1"])) > 0.01:
					continue
				if String(o.get("role", "shaft")) in ["crown", "roof"]:
					continue
				var same := false
				match k:
					0: same = absf(float(o["d1"]) - float(s["d1"])) < 0.05 and float(o["x0"]) < float(s["x1"]) and float(o["x1"]) > float(s["x0"])
					1: same = absf(float(o["d0"]) - float(s["d0"])) < 0.05 and float(o["x0"]) < float(s["x1"]) and float(o["x1"]) > float(s["x0"])
					2: same = absf(float(o["x1"]) - float(s["x1"])) < 0.05 and float(o["d0"]) < float(s["d1"]) and float(o["d1"]) > float(s["d0"])
					_: same = absf(float(o["x0"]) - float(s["x0"])) < 0.05 and float(o["d0"]) < float(s["d1"]) and float(o["d1"]) > float(s["d0"])
				if same:
					nxt = j
					break
			if nxt < 0:
				break
			cur = nxt
		out.append(float(solids[cur]["y1"]))
	return out


static func _face_ix(n: Vector3) -> int:
	if absf(n.z) >= absf(n.x):
		return 0 if n.z < 0.0 else 1
	return 2 if n.x > 0.0 else 3


## The near context's extra lift at height y on a face with normal n (0 outside the context).
static func near_lift(y: float, n: Vector3) -> float:
	if not _near:
		return 0.0
	var h: float = _heads[_face_ix(n)]
	if is_nan(h):
		return 0.0
	return HEAD_LIFT * clampf(1.0 - (h - y) / HEAD_LEN, 0.0, 1.0)


## The heights where a near face must be cut so that near_lift() is exact in vertex colours.
static func near_knots() -> Array:
	var out: Array = []
	if not _near:
		return out
	for h in _heads:
		if not is_nan(float(h)):
			out.append(float(h) - HEAD_LEN)
	return out


static var stats := {}


static func begin() -> void:
	stats = {"spill_quads": 0, "frames": 0}
	near_off()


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
	ks.append_array(near_knots())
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
	# (fix round 2: the "edge" kind is a soft step over the pier, EDGE_SOFT, not EDGE_LIFT: at grazing
	# angles the brighter strip read as a neon tube)
	var m := amb(y) + lift + (EDGE_SOFT if kind == "edge" else 0.0) + (PIER_LIFT if kind == "pier" or kind == "edge" else 0.0)
	if absf(n.y) <= 0.5:
		m += SKY_K * maxf(0.0, n.dot(SKY)) + near_lift(y, n)
	var f := TONE * (NEAR_Q if _near else QUIET) * m
	var l := base.srgb_to_linear()
	var o := Color(l.r * f, l.g * f, l.b * f).linear_to_srgb()
	match kind:
		"flank":
			o.a = FW_FLANK
		"pier", "edge":
			o.a = FW_PIER if absf(n.y) <= 0.5 else FW
		"deep":
			o.a = FW_DEEP
		_:
			o.a = FW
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
## Optional shape (fix round 1): dn / up scale the distance below / above (default DOWN / UP),
## sd the distance to the sides (default 1).
static func src(face: int, plane: float, t0: float, t1: float, y0: float, y1: float, s := 0.9, r := 4.0, dn := DOWN, up := UP, sd := 1.0) -> Dictionary:
	return {"face": face, "plane": plane, "t0": t0, "t1": t1, "y0": y0, "y1": y1, "s": s, "r": r, "dn": dn, "up": up, "sd": sd}


## A lit group's source (fix round 1): the light falls down onto the sill and the reveals below,
## barely to the sides (under about 1 m) and not above: no feathered halo round the group.
## (fix round 2: at 150-300 m that light could not be seen; stronger and wider, so the reveals and
## the sill carry a warm value and it falls a few metres down the jambs)
const GROUP_S := 0.85
const GROUP_R := 1.9
const GROUP_DN := 0.32
const GROUP_UP := 3.0
const GROUP_SD := 1.1
## THE WASH on the wall round a group's channel (fix round 2): an additive grid laid on the wall
## behind the jambs, reaching about 2-4 m to the sides and 10 m down, nothing much above; the stone
## next to a group is visibly warmer than the stone 10 m away. Its own fog weight (WASH_FOG), as
## the panes', so the warmth survives the canyon's haze as the painting's deep windows do.
const WASH_S := 0.36
const WASH_R := 2.3
const WASH_DN := 0.42
const WASH_UP := 2.6
const WASH_OFF := 0.03
const WASH_FOG := 0.62

static func group_src(face: int, plane: float, t0: float, t1: float, y0: float, y1: float) -> Dictionary:
	return src(face, plane, t0, t1, y0, y1, GROUP_S, GROUP_R, GROUP_DN, GROUP_UP, GROUP_SD)


## Heights where a face lit by source s should be cut, so its falloff shows in vertex colours.
static func src_cuts(s: Dictionary) -> Array:
	var R := RIM * float(s["r"])
	var dn: float = s.get("dn", DOWN)
	var up: float = s.get("up", UP)
	var y0s := float(s["y0"])
	return [y0s - R / dn, y0s - 0.55 * R / dn, y0s - 0.25 * R / dn, y0s - 0.08 * R / dn, y0s, float(s["y1"]), float(s["y1"]) + 0.4 * R / up]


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
	var dt := maxf(maxf(float(s["t0"]) - t, t - float(s["t1"])), 0.0) * float(s.get("sd", 1.0))
	var dy := 0.0
	if p.y < float(s["y0"]):
		dy = (float(s["y0"]) - p.y) * float(s.get("dn", DOWN))
	elif p.y > float(s["y1"]):
		dy = (p.y - float(s["y1"])) * float(s.get("up", UP))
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
	var w := minf(EDGE_W, 0.2 * minf(f[1] - f[0], f[3] - f[2])) * 0.5
	var ys := cuts(y0, y1, [y1 - 40.0])
	var x0: float = f[0]
	var x1: float = f[1]
	var z0: float = -float(f[2])
	var z1: float = -float(f[3])
	var q := EDGE_O
	# a soft step (fix round 2): the outer half strip EDGE_SOFT lighter, the inner half strip half
	# that, both fading out over the top 40 m of the face (no lit tube at grazing angles)
	var fade := func(y: float) -> float: return clampf((y1 - y) / 40.0, 0.25, 1.0)
	# (pass 3, item 3) on the near stone the edge is EDGE_NEAR lighter: the hand-built corners' light
	# arris, seen at 50-250 m (it stays a soft two-step strip, fading toward the head)
	var es := EDGE_NEAR if _near else EDGE_SOFT
	var cfo := func(p: Vector3, n: Vector3) -> Color: return stone(kind, p.y, n, es * fade.call(p.y))
	var cfi := func(p: Vector3, n: Vector3) -> Color: return stone(kind, p.y, n, 0.5 * es * fade.call(p.y))
	var xo := [[x0, x0 + w], [x1 - w, x1]]
	var xi := [[x0 + w, x0 + 2.0 * w], [x1 - 2.0 * w, x1 - w]]
	var zo := [[z0, z0 - w], [z1 + w, z1]]
	var zi := [[z0 - w, z0 - 2.0 * w], [z1 + 2.0 * w, z1 + w]]
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		for pass_i in 2:
			var cf: Callable = cfo if pass_i == 0 else cfi
			var xr: Array = xo if pass_i == 0 else xi
			var zr: Array = zo if pass_i == 0 else zi
			if faces & 1:
				for xs in xr:
					_q(Vector3(xs[0], ya, z1 - q), Vector3(xs[1], ya, z1 - q), Vector3(xs[1], yb, z1 - q), Vector3(xs[0], yb, z1 - q), DK.N_NORTH, cf)
			if faces & 2:
				for xs in xr:
					_q(Vector3(xs[0], ya, z0 + q), Vector3(xs[1], ya, z0 + q), Vector3(xs[1], yb, z0 + q), Vector3(xs[0], yb, z0 + q), DK.N_SOUTH, cf)
			if faces & 4:
				for zs in zr:
					_q(Vector3(x1 + q, ya, zs[0]), Vector3(x1 + q, ya, zs[1]), Vector3(x1 + q, yb, zs[1]), Vector3(x1 + q, yb, zs[0]), DK.N_EAST, cf)
			if faces & 8:
				for zs in zr:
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
static func spill(b, s: Dictionary, off := 0.025, fog := SPILL_FOG) -> void:
	var face := int(s["face"])
	var r: float = s["r"]
	var t0: float = s["t0"]
	var t1: float = s["t1"]
	var y0: float = s["y0"]
	var y1: float = s["y1"]
	var R := RIM * r
	var dn: float = s.get("dn", DOWN)
	var up: float = s.get("up", UP)
	var Rt: float = R / float(s.get("sd", 1.0))
	var ts: Array = [t0 - Rt, t0 - 0.62 * Rt, t0 - 0.33 * Rt, t0 - 0.12 * Rt, t0, t1, t1 + 0.12 * Rt, t1 + 0.33 * Rt, t1 + 0.62 * Rt, t1 + Rt]
	var ys: Array = [y0 - R / dn, y0 - 0.62 * R / dn, y0 - 0.35 * R / dn, y0 - 0.15 * R / dn, y0 - 0.04 * R / dn, y0, y1, y1 + 0.12 * R / up, y1 + 0.35 * R / up, y1 + 0.65 * R / up, y1 + R / up]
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
	var cu0 := Color(1.0, 0.0, 1.0, fog)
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


## THE CHANNEL of a lit group (judging fix round 1: the framed three-bar plaque in a feathered
## halo read as a lantern floating on a blank wall; the painting's background windows are clean
## tall slits in dark glass with almost no glow). A group is now:
##  * a tall DARK GLASS CHANNEL several storeys high (cy0..cy1, dark above and below the lit
##    stretch), CH_PAD wider than the strips each side;
##  * its lit panes: each strip column split into 2-3 tall panes stacked loosely (dark glass in the
##    gaps), the columns offset from each other;
##  * two REVEALS (jambs FRAME_W wide, FRAME_O proud) the whole channel height and a SILL across the
##    channel under the lit stretch: their faces take the warm light as vertex colours, falling
##    downward (group_src: barely to the sides, nothing above); faces looking up stay DEEP;
##  * no additive spill on the wall (the light is on the stone that frames the glass).
## cy0 / cy1 may come in the source ("cy0", "cy1"); else CH_BELOW / CH_ABOVE round the lit stretch.
const FRAME_W := 1.0
const FRAME_O := 0.7
const SILL_H := 1.4
const CH_PAD := 0.5
const CH_BELOW := 14.0
const CH_ABOVE := 12.0
const PANE_GAP := 2.2

static func frame(_b, s: Dictionary, _with_spill := false) -> void:
	var face := int(s["face"])
	var plane: float = s["plane"]
	var t0: float = float(s["t0"]) - CH_PAD
	var t1: float = float(s["t1"]) + CH_PAD
	var y0: float = s["y0"]
	var cy0: float = s.get("cy0", y0 - CH_BELOW)
	var cy1: float = s.get("cy1", float(s["y1"]) + CH_ABOVE)
	var w := FRAME_W
	var srcs := [s]
	var ex := src_cuts(s)
	# the sill under the lit stretch (across the channel and over the jambs), then the jambs
	fbox(face, plane, t0 - w - 0.3, t1 + w + 0.3, -DK.EMBED, FRAME_O + 0.3, y0 - SILL_H, y0, "pier", srcs, ex, DK.F_ALL)
	for seg in [[cy0, y0 - SILL_H], [y0, cy1]]:
		if float(seg[1]) - float(seg[0]) < 1.0:
			continue
		fbox(face, plane, t0 - w, t0, -DK.EMBED, FRAME_O, seg[0], seg[1], "pier", srcs, ex, DK.F_ALL)
		fbox(face, plane, t1, t1 + w, -DK.EMBED, FRAME_O, seg[0], seg[1], "pier", srcs, ex, DK.F_ALL)
	stats["frames"] = int(stats.get("frames", 0)) + 1


## A lit group in its channel: strips [[t0, t1], ...] on the source's face over the source's
## height. col: the panes' colour (alpha = fog weight). with_frame false: the panes only, each
## column still in its own dark glass.
static func group(b, s: Dictionary, strips: Array, col: Color, with_frame := true, with_wash := true) -> void:
	var face := int(s["face"])
	var plane: float = s["plane"]
	var y0: float = s["y0"]
	var y1: float = s["y1"]
	var cy0: float = s.get("cy0", y0 - CH_BELOW)
	var cy1: float = s.get("cy1", y1 + CH_ABOVE)
	if with_frame:
		frame(b, s)
	var ta := float(s["t0"]) - CH_PAD
	var tb := float(s["t1"]) + CH_PAD
	# the warm wash on the wall round the channel (behind the jambs and the glass)
	if with_wash:
		spill(b, wash_src(s), WASH_OFF, WASH_FOG)
	# the glass under the sill and over the lit stretch, the full channel width
	if y0 - SILL_H - cy0 > 1.0:
		DK.dark_run(b, face, plane, ta, tb, cy0, y0 - SILL_H)
	if cy1 - y1 > 1.0:
		DK.dark_run(b, face, plane, ta, tb, y1, cy1)
	# the lit stretch: dark glass between the columns, each column 2-3 panes stacked loosely
	var edges: Array = [ta]
	for sp in strips:
		edges.append(float(sp[0]))
		edges.append(float(sp[1]))
	edges.append(tb)
	for i in range(0, edges.size(), 2):
		if float(edges[i + 1]) - float(edges[i]) > 0.05:
			DK.dark_run(b, face, plane, edges[i], edges[i + 1], y0, y1)
	# the lit stretch (fix round 2: the staggered stacked panes read as an 'H' or a 2 x 2 glyph):
	# each strip ONE unbroken tall pane, one thin transom when it is tall, bright at the bottom and
	# dim at the top (the window shader's bottom boost and top dim, as b.window)
	# (pass 3, item 11) "short": [strip index, rise]: that strip's foot stands higher (dark glass under it)
	var short: Array = s.get("short", [-1, 0.0])
	var si := -1
	for sp in strips:
		si += 1
		var ya := y0
		if si == int(short[0]) and float(short[1]) > 1.0:
			ya = y0 + float(short[1])
			DK.dark_run(b, face, plane, sp[0], sp[1], y0, ya)
		DK.pane(b, face, plane, sp[0], sp[1], ya, y1, col, 2 if y1 - ya >= 30.0 else 1, 1, 0.012, 1.0)


## The wash of a group on its wall: the channel's width and the lit stretch (fix round 2).
static func wash_src(s: Dictionary) -> Dictionary:
	var w := CH_PAD + FRAME_W
	return src(int(s["face"]), float(s["plane"]), float(s["t0"]) - w, float(s["t1"]) + w, float(s["y0"]) - SILL_H, float(s["y1"]),
		WASH_S, WASH_R, WASH_DN, WASH_UP, 1.0)

## A flat palette for deco_kit's own boxes: the stone at height y (no ramp).
static func dk_flat(kind_ns: String, kind_ew: String, y: float, fw := FW) -> Array:
	var p := dk_pal(kind_ns, kind_ew, y, y + 1.0, fw)
	return [p[0], p[0], p[2], p[2], p[4], -1.0e9, 1.0e9]


## Spill round the warm panes DK.lit_strips() drew since the strip log had n_before entries.
static func strips_spill(b, n_before: int, s := 0.6, r := 5.0) -> void:
	for i in range(n_before, DK.strip_log.size()):
		var e: Array = DK.strip_log[i]
		spill(b, src(int(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]), float(e[5]), s, r))
