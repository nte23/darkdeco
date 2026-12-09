extends RefCounted
## THE FOOT (direction B, ARCADE STREET): one shared module that builds a building's LOWER LEVELS,
## from a seam a little above L2 down to the ground, for ANY host building. A host adds one thin
## region (e.g. press/regions/foot_shared.gd) that fills a HOST SPEC from its own plan and calls
##     Foot.new().build(b, spec)
## The module never reads a host's plan itself: everything it needs is in the spec, so the same
## code serves THE COURIER, the casino tower and any later building.
##
## WHAT IT BUILDS (the right-hand building of reference/concept.jpg, repeated):
##   walk    at L2 a covered public walk along the faces that look onto a street canyon: a deck on
##           heavy cove piers about every 18-26 m (the piers run on down to the ground, into the
##           haze), corner squares where two walk faces meet, rails derived from the deck's outline
##           (outer edge, closed ends, an opening at every stub / route), a heavy overhang above it,
##           one lit shop front and one one-storey stair door per street face, a stub of an arched
##           footbridge toward the neighbour (closed by a gate until the bridge is built).
##   trunk   below L1: the piers as one giant rhythm of verticals, a tie band with round arches
##           between the piers (an aqueduct tier that reads in fog), pairs of tall lit slits in
##           shallow panels, a stepped pier foot at the ground.
##   doors   service doors in a giant stepped surround, with an optional railed ledge (L1).
##   lift    ONE dark vertical slot in a housing, from its lowest stop to the L4 doorstep level, a
##           thin warm line down both edges, a lit doorway in the slot's back at every stop. The cab
##           is not built here (another module); the slot stays empty.
##   nav     walk colliders (collision layer 1, as plaza/regions/nav.gd) from the SAME outline as
##           the drawn deck, rails, gates and furniture: floors and blockers agree with what shows.
##   figures a few of the game's own rig (scripts/actors/person_rig.gd), dark, in the light.
## LIGHT is painted (tower/light.gd): every source is a rectangle; the foot's own stone gets the
## warm falloff in its vertex colours (faces subdivided only within reach of a source, the rest
## stays one quad per face: build cost), the host's stone round a source gets a soft additive halo.
## Stone: the HOST's stone function (spec "stone"), so the seams against the host do not step.
##
## HOST SPEC (Dictionary; t / o are a face's frame: t along the face, o out from the axis; faces
## 0 north, 1 south, 2 east, 3 west, as tower/regions/shaft.gd and press/regions/hall.gd):
##   "name"     String                          for the log line
##   "ground"   float                           ground_y()
##   "l1", "l2", "l4"  float                    layer heights (OpenPlan.layer_y); L2 = the walk
##   "stone"    Callable(base: Color, p: Vector3, n: Vector3) -> Color   the host's unlit stone
##   "pal"      {"WALL", "WALL_X", "PIER", "DEEP", "EDGE", "LIT", "LIT_HOT"}   the host's palette
##   "ycuts"    Array[float]                    the host's gradient knots (long faces are cut there)
##   "sources"  Array[Light.area]               host light (world) that should fall on the foot
##   "walk"     {"o0", "o1"}                    the walk deck from the host's wall line out
##   "faces"    Array of face recipes, each:
##       "face" int, "t0", "t1"                 the deck along t (up to the corner lines)
##       "ends"  [lo, hi]                        "wall" (end rail) | "join" (corner) | "gate" (route)
##       "wall"  float                           o of the host's surface behind the walk (L2)
##       "root"  float                           o of the host's surface below L1 (panels)
##       "back"  float                           o where the piers start (inside the host)
##       "piers" Array[float]                    pier centres along t (under the deck, to the ground)
##       "keepout" Array[Rect2(t, y, w, h)]      what the host already has there: no furniture,
##                                               haunch, panel or overhang inside (the deck and its
##                                               rail may pass in front)
##       "over"  float                           the overhang's underside (y)
##       "haunch" float                          the coves' radius under the deck (default HAUNCH_R)
##       "recess_top" float                      top of the dark recesses between the piers (L1 - 8)
##       "band"  float                           the tie band's top (y), arches under it
##       "shop"  float (t) | absent              "stair" {"t", "dir" +1/-1} | absent
##       "stub"  {"t", "len"} | absent           "slits" Array[[t, y0, y1]]
##   "corners"  Array[[sx, sd]]                  corner squares between two walk faces
##   "doors"    Array of {"face", "t", "y", "h" (surround), "ledge": [t0, t1, out] | absent}
##   "lift"     {"face", "t", "back", "front", "y0", "top", "stops": [y], "ledges": [y]}
##   "signs"    Array of {"face", "t", "y", "o", "text", "h"}
##   "blockers" Array[[x0, x1, d0, d1]]         extra walk blockers (host pipes through the deck)
##   "figures"  Array[[face, t, o, y, yaw_deg]]
## Axes: x east, d north (world z = -d), y up.

const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const WorldShim = preload("res://openworld/lots/kreuzung/world_shim.gd")

# ---- form (m) -------------------------------------------------------------------------------
const DECK_T := 1.6          ## the walk's slab
const FASCIA_H := 4.2        ## its front band (down from the walk)
const CURB := 0.25           ## the band stands this much above the walk
const PIER_W := 5.0          ## the cove piers along t
const HAUNCH_R := 7.0        ## the coves under the deck, each side of a pier
const HAUNCH_MIN := 2.5
const OVER_T := 4.6          ## the overhang slab ...
const OVER_LIP := 1.4        ## ... its projecting upper lip
const OVER_IN := 1.6         ## the overhang stops this far inside the deck's edge
const BAND_H := 7.0          ## the trunk's tie band
const ARCH_MAX := 13.0       ## arches under the band: radius cap
const FOOT_H := 36.0         ## the piers' stepped foot at the ground
const RAIL_H := 1.1
const POST_GAP := 2.4
const YSTEP := 40.0          ## long faces: a cut every this many metres (the gradient)
const STAIR_RISE := 3.6      ## the stair door's landing: one storey
const STAIR_STEPS := 11
const SLOT_HW := 1.9         ## the lift slot: half width ...
const SLOT_IN := 2.6         ## ... and depth
const LIFT_HW := 5.5         ## the housing's half width
const PIER_LIFT := 0.08      ## the walk piers' fronts, lighter than the host's pier colour
const RECESS_DARK := 0.32    ## the recesses between the piers below L1, darker than the wall

# ---- colours (sRGB; light colours only on things that glow) ---------------------------------
const RAIL := Color("#0c1417")
const SLOT_DARK := Color("#070c0f")
const LINE_WARM := Color("#a8693a")
const AWNING := Color("#121b1f")
const BULB := Color("#ffd28e")
const GLOW := Color("#f0a050")
const SHOP_LIT := Color("#e0a060")
const DOOR_LIT := Color("#eda44c")

var b
var S: Dictionary
var stone_fn: Callable
var pal: Dictionary
var srcs: Array = []         ## every light source (world): the host's and the foot's own
var _near: Array = []        ## the sources that reach the quad being shaded
var _ycuts: Array = []
var _memo := {}              ## q(): shade per grid node (one quad's nodes, one normal)
var _memo_sh: Callable
var _prof := {}              ## build cost per part (ms), printed in the log line
var _pt := 0
var _pface := -1             ## the face of the walk pier being built (its front is lighter)
var gy := 0.0
var L1 := 0.0
var L2 := 0.0
var L4 := 0.0
var O0 := 0.0
var O1 := 0.0
var DECK: Color
var UNDER: Color


func build(p_b, spec: Dictionary) -> void:
	b = p_b
	S = spec
	b.fog = 1.0
	b.light = 0.0
	stone_fn = spec["stone"]
	pal = spec["pal"]
	gy = float(spec["ground"])
	L1 = float(spec["l1"])
	L2 = float(spec["l2"])
	L4 = float(spec["l4"])
	O0 = float(spec["walk"]["o0"])
	O1 = float(spec["walk"]["o1"])
	DECK = Color(pal["DEEP"]).lerp(Color(pal["WALL"]), 0.55)
	UNDER = Color(pal["DEEP"]).darkened(0.12)
	_ycuts = spec.get("ycuts", []).duplicate()
	_ycuts.append_array([L1, L2, L4])
	srcs = spec.get("sources", []).duplicate()
	# 1) the light sources first, so every surface below can take them
	_collect_sources()
	var tm := Time.get_ticks_msec()
	_pt = tm
	# 2) the walk, its piers, the trunk
	for f: Dictionary in spec["faces"]:
		_face(f)
	for c in spec.get("corners", []):
		_corner(float(c[0]), float(c[1]))
	var tm_walk := Time.get_ticks_msec() - tm
	# 3) doors, the lift, signs
	for d: Dictionary in spec.get("doors", []):
		_door(d)
	if spec.has("lift"):
		_lift(spec["lift"])
	for s: Dictionary in spec.get("signs", []):
		_sign(s)
	# 4) walk colliders, then the figures (last)
	_nav()
	_figures()
	_mark("other")
	print("[foot] %s: %d faces, %d light sources, walk+trunk %d ms, all %d ms %s" % [String(spec.get("name", "?")),
		spec["faces"].size(), srcs.size(), tm_walk, Time.get_ticks_msec() - tm, _prof])


# =============================================================================================
# face frames
# =============================================================================================

static func xd(face: int, t: float, o: float) -> Vector2:
	match face:
		0: return Vector2(t, o)
		1: return Vector2(-t, -o)
		2: return Vector2(o, -t)
		_: return Vector2(-o, t)


static func w3(face: int, t: float, o: float, y: float) -> Vector3:
	var p := xd(face, t, o)
	return Vector3(p.x, y, -p.y)


static func n3(face: int) -> Vector3:
	return w3(face, 0.0, 1.0, 0.0)


static func t3(face: int) -> Vector3:
	return w3(face, 1.0, 0.0, 0.0)


static func in_keepout(f: Dictionary, t0: float, t1: float, y0: float, y1: float) -> bool:
	for r: Rect2 in f.get("keepout", []):
		if t1 > r.position.x and t0 < r.end.x and y1 > r.position.y and y0 < r.end.y:
			return true
	return false


# =============================================================================================
# light
# =============================================================================================

## Every source of the foot, before any geometry (so a surface takes light from all of them).
func _collect_sources() -> void:
	for f: Dictionary in S["faces"]:
		var face: int = f["face"]
		var wall: float = f["wall"]
		if f.has("shop"):
			var ts: float = f["shop"]
			srcs.append(Light.area(w3(face, ts - 1.6, wall + 1.1, L2 + 2.45), n3(face), t3(face) * 3.0, Vector3(0, 1.55, 0), 1.15, 3.6))
			srcs.append(Light.area(w3(face, ts + 3.3, wall + 1.7, L2 + 5.0), (n3(face) * 0.5 + Vector3.DOWN).normalized(), t3(face) * 0.25, n3(face) * 0.25, 1.0, 3.0))
		if f.has("stair"):
			var td: float = f["stair"]["t"]
			srcs.append(Light.area(w3(face, td, wall + 0.1, L2 + STAIR_RISE + 1.5), n3(face), t3(face) * 1.15, Vector3(0, 1.5, 0), 1.1, 3.2))
		for s in f.get("slits", []):
			for k: float in [-1.0, 1.0]:
				var tc: float = float(s[0]) + k * 1.05
				var ym := (float(s[1]) + float(s[2])) * 0.5
				srcs.append(Light.area(w3(face, tc, float(f["root"]) + 1.2, ym), n3(face), t3(face) * 0.45, Vector3(0, (float(s[2]) - float(s[1])) * 0.5, 0), 0.8, 3.0, Vector2(0.0, 1.0)))
	for d: Dictionary in S.get("doors", []):
		var face: int = d["face"]
		var o: float = d["o"]
		srcs.append(Light.area(w3(face, float(d["t"]), o + 0.1, float(d["y"]) + 1.6), n3(face), t3(face) * 1.2, Vector3(0, 1.6, 0), 1.15, 3.5))
	if S.has("lift"):
		var l: Dictionary = S["lift"]
		var face: int = l["face"]
		for y in l["stops"]:
			srcs.append(Light.area(w3(face, float(l["t"]), float(l["front"]) - SLOT_IN + 0.1, float(y) + 1.55), n3(face), t3(face) * 1.3, Vector3(0, 1.5, 0), 1.2, 3.4))


func _lit(c: Color, p: Vector3, n: Vector3) -> Color:
	if _near.is_empty():
		return c
	return Light.lit(c, p, n, _near)


func _base(n: Vector3, pier := false) -> Color:
	if pier:
		return Color(pal["PIER"]).lightened(0.05) if absf(n.x) > absf(n.z) else Color(pal["PIER"])
	return Color(pal["WALL_X"]) if absf(n.x) > absf(n.z) else Color(pal["WALL"])


## Shades (Callable(p, n) for the builder): stone faces through the host's stone, up DEEP, down UNDER.
func sh_wall(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _lit(Color(pal["DEEP"]), p, n)
	if n.y < -0.5:
		return _lit(UNDER, p, n)
	return _lit(stone_fn.call(_base(n), p, n), p, n)


func sh_pier(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _lit(Color(pal["DEEP"]), p, n)
	if n.y < -0.5:
		return _lit(UNDER, p, n)
	if _pface >= 0:
		# a walk pier: the front a step lighter, the sides in shadow (reads as a buttress)
		if n.dot(n3(_pface)) > 0.5:
			return _lit(stone_fn.call(_base(n, true).lightened(PIER_LIFT), p, n), p, n)
		return _lit(stone_fn.call(_base(n).darkened(0.12), p, n), p, n)
	return _lit(stone_fn.call(_base(n, true), p, n), p, n)


## The recesses between the piers below L1: the arcade's shadow.
func sh_recess(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return _lit(UNDER, p, n)
	return _lit(stone_fn.call(_base(n), p, n).darkened(RECESS_DARK), p, n)


func sh_edge(p: Vector3, n: Vector3) -> Color:
	return _lit(stone_fn.call(Color(pal["PIER"]), p, n).lerp(Color(pal["EDGE"]), 0.35), p, n)


func sh_deck(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _lit(DECK, p, n)
	return sh_wall(p, n)


func sh_slot(p: Vector3, n: Vector3) -> Color:
	return _lit(SLOT_DARK, p, n)


func sh_awning(p: Vector3, n: Vector3) -> Color:
	return _lit(AWNING, p, n)


## The sources within reach of an axis-aligned world box.
func _reach(lo: Vector3, hi: Vector3) -> Array:
	var r: Array = []
	for s: Dictionary in srcs:
		var c: Vector3 = s["c"]
		var ext: float = (s["u"] as Vector3).length() + (s["v"] as Vector3).length()
		var q := c.clamp(lo, hi)
		if (q - c).length() - ext < Light.CUT_B * float(s["r"]):
			r.append(s)
	return r


## Quad a-b-c-d (a parallelogram: a->b is u, a->d is v) with outward normal n: cut in y every
## YSTEP and at the host's knots (the gradient), and finely only where a source reaches.
func q(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, sh: Callable, n: Vector3) -> void:
	var lo := a.min(bb).min(c).min(d)
	var hi := a.max(bb).max(c).max(d)
	var near := _reach(lo, hi)
	var us := _cuts(a, bb - a, near)
	var vs := _cuts(a, d - a, near)
	_near = near
	var u := bb - a
	var v := d - a
	var shc := sh
	if us.size() * vs.size() > 4:
		# a grid: every node is shared by up to six triangle corners, shade it once
		_memo = {}
		_memo_sh = sh
		shc = Callable(self, "_memo_shade")
	for i in us.size() - 1:
		for j in vs.size() - 1:
			var p00: Vector3 = a + u * float(us[i]) + v * float(vs[j])
			var p10: Vector3 = a + u * float(us[i + 1]) + v * float(vs[j])
			var p11: Vector3 = a + u * float(us[i + 1]) + v * float(vs[j + 1])
			var p01: Vector3 = a + u * float(us[i]) + v * float(vs[j + 1])
			b.quad(p00, p10, p11, p01, shc, n)
	_near = []
	_memo = {}


func _memo_shade(p: Vector3, n: Vector3) -> Color:
	var c = _memo.get(p)
	if c == null:
		c = _memo_sh.call(p, n)
		_memo[p] = c
	return c


func _cuts(a: Vector3, e: Vector3, near: Array) -> Array:
	var r: Array = [[0.0, 0.0], [1.0, 0.0]]     # [param, the finest spacing it needs]
	var le := e.length()
	if le < 1e-4:
		return [0.0, 1.0]
	if absf(e.y) > 1.0:
		var ylo := minf(a.y, a.y + e.y)
		var yhi := maxf(a.y, a.y + e.y)
		var ys: Array = _ycuts.duplicate()
		var k := ceilf(ylo / YSTEP) * YSTEP
		while k < yhi:
			ys.append(k)
			k += YSTEP
		for y in ys:
			if float(y) > ylo + 0.3 and float(y) < yhi - 0.3:
				r.append([(float(y) - a.y) / e.y, 0.3 / le])
	for s: Dictionary in near:
		var c: Vector3 = s["c"]
		var reach: float = float(s["r"])
		var ext: float = (s["u"] as Vector3).length() + (s["v"] as Vector3).length() + Light.CUT_B * reach
		var sc := (c - a).dot(e) / (le * le)
		var w := ext / le
		# along a long source (a tall window seen down a pier) its light varies slowly: coarser
		var ed := e / le
		var su: Vector3 = s["u"]
		var sv: Vector3 = s["v"]
		var along := maxf(absf(ed.dot(su)) * 0.25, absf(ed.dot(sv)) * 0.25)
		var step := maxf(clampf(reach * 0.6, 1.0, 4.0), along) / le
		var x := maxf(0.0, sc - w)
		var x1 := minf(1.0, sc + w)
		while x < x1:
			r.append([x, step * 0.85])
			x += step
	r.sort_custom(func(p0, p1): return float(p0[0]) < float(p1[0]))
	# overlapping sources: one cut per step of the finest source there, not one per source
	var out: Array = [0.0]
	var last_g := 0.0
	for c in r:
		var x: float = c[0]
		var g: float = c[1]
		if x - float(out[out.size() - 1]) > maxf(minf(g, last_g) if last_g > 0.0 else g, 0.004) and x < 0.996:
			out.append(x)
			last_g = g
	out.append(1.0)
	return out


# =============================================================================================
# solids
# =============================================================================================

## Closed world box (x, y, d ranges), every face through q().
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh: Callable, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	q(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3(0, 0, -1))
	q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), sh, Vector3(0, 0, 1))
	q(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), sh, Vector3(1, 0, 0))
	q(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), sh, Vector3(-1, 0, 0))
	if top:
		q(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3.UP)
	if bottom:
		q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), sh, Vector3.DOWN)


## A box in a face frame.
func fbox(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh: Callable, top := true, bottom := true) -> void:
	var a := xd(face, t0, o0)
	var c := xd(face, t1, o1)
	box(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), sh, top, bottom)


## A prism: the 2D profile pts (u, y) in the vertical plane through `org` spanned by U, extruded
## along W from w0 to w1. The profile must be star-shaped from pts[0] (fan caps).
func prism(org: Vector3, U: Vector3, W: Vector3, pts: Array, w0: float, w1: float, sh: Callable) -> void:
	var area := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		area += p.x * r.y - r.x * p.y
	var ccw := area > 0.0
	var P := func(p: Vector2, w: float) -> Vector3: return org + U * p.x + Vector3(0, p.y, 0) + W * w
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		var e := r - p
		var n2 := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)
		var n := (U * n2.x + Vector3(0, n2.y, 0)).normalized()
		q(P.call(p, w0), P.call(r, w0), P.call(r, w1), P.call(p, w1), sh, n)
	var nb := -W.normalized() if w1 > w0 else W.normalized()
	for cap in [[w0, nb], [w1, -nb]]:
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for p: Vector2 in pts:
			var wp: Vector3 = P.call(p, cap[0])
			lo = lo.min(wp)
			hi = hi.max(wp)
		_near = _reach(lo, hi)
		for i in range(1, pts.size() - 1):
			b.tri(P.call(pts[0], cap[0]), P.call(pts[i], cap[0]), P.call(pts[i + 1], cap[0]), sh, cap[1])
		_near = []


## A cove (concave quarter arc) under a soffit: corner (u0, ys), radius ru along U, rv down.
static func cove(u0: float, ys: float, ru: float, rv: float, segs := 8) -> Array:
	var pts: Array = [Vector2(u0, ys)]
	for k in segs + 1:
		var a := PI * 0.5 * float(k) / float(segs)
		pts.append(Vector2(u0 + ru - ru * cos(a), ys - rv + rv * sin(a)))
	return pts


## Thin vertical lit strip (a window pane) on a face plane, facing out.
func pane(face: int, t0: float, t1: float, o: float, y0: float, y1: float, col: Color, inten: float, cols := 1, rows := 1) -> void:
	var bl := w3(face, t0, o, y0)
	var br := w3(face, t1, o, y0)
	b.view_origin = bl + n3(face) * 1000.0
	b.window(bl, br, br + Vector3(0, y1 - y0, 0), bl + Vector3(0, y1 - y0, 0), {"color": col, "cols": cols,
		"rows": rows, "bar": 0.05, "intensity": inten, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.15, "fog": 0.0})


## A soft additive halo round a rectangle on a face plane (light falling on the HOST's stone).
func halo(face: int, tc: float, o: float, yc: float, hu: float, hv: float, grow: float, inten: float) -> void:
	var T := t3(face)
	var c := w3(face, tc, o, yc)
	var inner := [c - T * hu - Vector3(0, hv, 0), c + T * hu - Vector3(0, hv, 0), c + T * hu + Vector3(0, hv, 0), c - T * hu + Vector3(0, hv, 0)]
	var outer := [c - T * (hu + grow) - Vector3(0, hv + grow * 0.6, 0), c + T * (hu + grow) - Vector3(0, hv + grow * 0.6, 0),
		c + T * (hu + grow) + Vector3(0, hv + grow, 0), c - T * (hu + grow) + Vector3(0, hv + grow, 0)]
	var hot := Color(GLOW.r, GLOW.g, GLOW.b, 0.55)
	var cold := Color(GLOW.r, GLOW.g, GLOW.b, 0.0)
	b.view_origin = c + n3(face) * 1000.0
	for i in 4:
		var j := (i + 1) % 4
		b.glow_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [hot, hot, cold, cold], inten, 1.0)


# =============================================================================================
# a walk face
# =============================================================================================

## Adds the time since the last mark to part `k` of the cost table.
func _mark(k: String) -> void:
	var now := Time.get_ticks_msec()
	_prof[k] = int(_prof.get(k, 0)) + now - _pt
	_pt = now


func _face(f: Dictionary) -> void:
	_mark("other")
	var face: int = f["face"]
	var t0: float = f["t0"]
	var t1: float = f["t1"]
	var back: float = f["back"]
	var yb := L2 - DECK_T
	var shw := Callable(self, "sh_wall")
	var shp := Callable(self, "sh_pier")
	# the deck and its front band (the band carries a curb a little above the walk)
	fbox(face, t0, t1, O0 - 0.5, O1 - 0.6, yb, L2, Callable(self, "sh_deck"))
	fbox(face, t0, t1, O1 - 0.6, O1, L2 - FASCIA_H, L2 + CURB, shw)
	_mark("deck")
	# the piers: deck to ground, a stepped foot, lighter edge strips on the front corners
	var piers: Array = f.get("piers", [])
	for tp in piers:
		_pier(face, float(tp), back)
	_mark("piers")
	# coves under the deck either side of every pier (shortened before a keep-out)
	for tp in piers:
		for s: float in [-1.0, 1.0]:
			var e: float = float(tp) + s * PIER_W * 0.5
			var r: float = f.get("haunch", HAUNCH_R)
			while r >= HAUNCH_MIN and in_keepout(f, minf(e, e + s * r), maxf(e, e + s * r), yb - r, yb):
				r -= 0.5
			if r < HAUNCH_MIN or (s < 0.0 and e + s * r < t0 - 0.1) or (s > 0.0 and e + s * r > t1 + 0.1):
				continue
			prism(w3(face, e, 0.0, 0.0), t3(face) * s, n3(face), cove(0.0, yb, r, r * 0.9), back, O1 - 0.6, shp)
	_mark("coves")
	# below L1: dark recesses between the piers (the arcade's shadow, a strong vertical rhythm)
	var ps0: Array = piers.duplicate()
	ps0.sort()
	var rtop: float = f.get("recess_top", L1 - 8.0)
	var ro: float = f["root"]
	var edges: Array = [t0]
	for tp in ps0:
		edges.append(float(tp) - PIER_W * 0.5)
		edges.append(float(tp) + PIER_W * 0.5)
	edges.append(t1)
	for i in range(0, edges.size() - 1, 2):
		if float(edges[i + 1]) - float(edges[i]) > 1.0:
			fbox(face, edges[i], edges[i + 1], ro - 0.5, ro + 0.6, gy + FOOT_H, rtop, Callable(self, "sh_recess"), false, false)
	# the trunk: tie band with round arches between the piers
	if f.has("band"):
		var yt: float = f["band"]
		fbox(face, t0, t1, back, O1 - 1.2, yt - BAND_H, yt, shw)
		var ps: Array = piers.duplicate()
		ps.sort()
		for i in ps.size() - 1:
			var a: float = float(ps[i]) + PIER_W * 0.5
			var c: float = float(ps[i + 1]) - PIER_W * 0.5
			var rr := minf((c - a) * 0.5, ARCH_MAX)
			for s: float in [-1.0, 1.0]:
				var e := a if s > 0.0 else c
				prism(w3(face, e, 0.0, 0.0), t3(face) * s, n3(face), cove(0.0, yt - BAND_H, rr, rr), back, O1 - 1.6, shw)
	_mark("trunk")
	# slit panels: two tall lit slits each, light on the panel, a halo on the host round it
	for s in f.get("slits", []):
		_slits(f, float(s[0]), float(s[1]), float(s[2]))
	# the overhang above the walk, cut round the keep-outs
	if f.has("over"):
		var yo: float = f["over"]
		for run in _runs(f, t0, t1, yo - 0.5, yo + OVER_T + 0.5):
			fbox(face, run[0], run[1], float(f["wall"]) - 0.8, O1 - OVER_IN - 1.0, yo, yo + OVER_T - OVER_LIP, shw)
			fbox(face, run[0], run[1], float(f["wall"]) - 0.8, O1 - OVER_IN, yo + OVER_T - OVER_LIP, yo + OVER_T, shw)
	_mark("slits+over")
	if f.has("shop"):
		_shop(face, float(f["shop"]), float(f["wall"]))
	if f.has("stair"):
		_stair(face, f["stair"], float(f["wall"]))
	if f.has("stub"):
		_stub(face, f["stub"])
	_mark("shop+stair+stub")
	# rails: the outer edge (open at a stub), the ends
	var gaps: Array = []
	if f.has("stub"):
		var st: float = f["stub"]["t"]
		gaps.append([st - 2.2, st + 2.2])
	for seg in _minus(t0, t1, gaps):
		_rail(w3(face, seg[0], O1 - 0.3, L2 + CURB), w3(face, seg[1], O1 - 0.3, L2 + CURB))
	var ends: Array = f.get("ends", ["wall", "wall"])
	for k in 2:
		var te: float = t0 if k == 0 else t1
		var kind: String = ends[k]
		if kind == "join":
			continue
		var tin := te + (0.25 if k == 0 else -0.25)
		_rail(w3(face, tin, float(f["wall"]), L2), w3(face, tin, O1 - 0.3, L2), kind == "gate")
		# a closed end gets a stone end block on the deck's band
		fbox(face, minf(te, tin), maxf(te, tin), O0 - 0.5, O1, L2 - FASCIA_H, L2 + CURB, shw)


## Runs of [t0, t1] free of keep-outs in the y band.
func _runs(f: Dictionary, t0: float, t1: float, y0: float, y1: float) -> Array:
	var gaps: Array = []
	for r: Rect2 in f.get("keepout", []):
		if y1 > r.position.y and y0 < r.end.y:
			gaps.append([r.position.x, r.end.x])
	return _minus(t0, t1, gaps)


static func _minus(t0: float, t1: float, gaps: Array) -> Array:
	var segs: Array = [[t0, t1]]
	for g in gaps:
		var out: Array = []
		for s in segs:
			if float(g[1]) <= float(s[0]) or float(g[0]) >= float(s[1]):
				out.append(s)
				continue
			if float(g[0]) > float(s[0]) + 0.5:
				out.append([s[0], g[0]])
			if float(g[1]) < float(s[1]) - 0.5:
				out.append([g[1], s[1]])
		segs = out
	return segs


func _pier(face: int, tp: float, back: float) -> void:
	_pface = face
	var yb := L2 - DECK_T
	var shp := Callable(self, "sh_pier")
	var hw := PIER_W * 0.5
	fbox(face, tp - hw, tp + hw, back, O1 - 0.6, gy, yb, shp, false, false)
	# the stepped foot (two steps) at the ground
	fbox(face, tp - hw - 1.2, tp + hw + 1.2, back, O1 + 0.6, gy, gy + FOOT_H, shp, true, false)
	fbox(face, tp - hw - 0.6, tp + hw + 0.6, back, O1, gy + FOOT_H, gy + FOOT_H + 14.0, shp, true, false)
	# lighter edge strips on the two front corners
	var she := Callable(self, "sh_edge")
	for s: float in [-1.0, 1.0]:
		var e := tp + s * hw
		fbox(face, minf(e, e - s * 0.5), maxf(e, e - s * 0.5), O1 - 0.62, O1 - 0.55, gy + FOOT_H + 14.0, yb, she, false, false)
	_pface = -1


func _slits(f: Dictionary, tc: float, y0: float, y1: float) -> void:
	var face: int = f["face"]
	var ro: float = f["root"]
	if in_keepout(f, tc - 3.6, tc + 3.6, y0 - 4.0, y1 + 4.0):
		return
	fbox(face, tc - 3.6, tc + 3.6, ro - 0.5, ro + 1.2, y0 - 4.0, y1 + 6.0, Callable(self, "sh_pier"))
	fbox(face, tc - 4.2, tc + 4.2, ro - 0.5, ro + 1.8, y1 + 6.0, y1 + 8.0, Callable(self, "sh_pier"))
	for k: float in [-1.0, 1.0]:
		var a := tc + k * 1.05 - 0.45
		pane(face, a, a + 0.9, ro + 1.23, y0, y1, Color(pal["LIT"]), 0.85, 1, maxi(1, int((y1 - y0) / 6.0)))
	halo(face, tc, ro + 1.26, (y0 + y1) * 0.5, 2.0, (y1 - y0) * 0.5, 3.5, 0.35)


## The lit shop front against the wall (window, door, awning, gooseneck lamp).
func _shop(face: int, ts: float, wall: float) -> void:
	var shw := Callable(self, "sh_wall")
	var shp := Callable(self, "sh_pier")
	fbox(face, ts - 6.2, ts + 6.2, wall - 0.5, wall + 0.6, L2, L2 + 6.4, shp)
	fbox(face, ts - 5.0, ts + 1.8, wall + 0.6, wall + 1.05, L2, L2 + 0.85, shw)            # the sill
	pane(face, ts - 4.6, ts + 1.4, wall + 1.07, L2 + 0.9, L2 + 4.0, SHOP_LIT, 1.0, 3, 1)
	pane(face, ts + 2.4, ts + 4.2, wall + 0.62, L2, L2 + 3.0, Color(pal["LIT"]).darkened(0.35), 0.7, 1, 2)
	# the awning: a sloped slab over the window and the door
	var a0 := w3(face, ts - 5.6, wall + 0.6, L2 + 5.0)
	var a1 := w3(face, ts + 5.6, wall + 0.6, L2 + 5.0)
	var out := n3(face) * 2.6 + Vector3(0, -0.9, 0)
	var thick := Vector3(0, 0.3, 0)
	var sha := Callable(self, "sh_awning")
	var nn := out.cross(a1 - a0).normalized()
	if nn.y < 0.0:
		nn = -nn
	q(a0 + thick, a1 + thick, a1 + out + thick, a0 + out + thick, sha, nn)
	q(a0, a1, a1 + out, a0 + out, sha, -nn)
	q(a0 + out, a1 + out, a1 + out + thick, a0 + out + thick, sha, (out.normalized() + Vector3(0, -0.2, 0)).normalized())
	for s: float in [-1.0, 1.0]:
		var e := a0 if s < 0.0 else a1
		var T := t3(face) * s
		b.quad(e, e + out, e + out + thick, e + thick, sha, T)
	# the gooseneck lamp over the door
	var arm0 := w3(face, ts + 3.3, wall + 0.6, L2 + 6.0)
	var bulb := w3(face, ts + 3.3, wall + 1.7, L2 + 5.25)
	b.beam(arm0, arm0 + n3(face) * 1.1 + Vector3(0, 0.15, 0), 0.12, 0.12, RAIL)
	b.beam(arm0 + n3(face) * 1.1 + Vector3(0, 0.15, 0), bulb + Vector3(0, 0.25, 0), 0.12, 0.12, RAIL)
	_bulb(bulb, 0.22)
	halo(face, ts - 1.6, wall + 0.62, L2 + 2.6, 3.6, 2.0, 4.0, 0.45)


func _bulb(p: Vector3, r: float) -> void:
	b.box(p - Vector3(r, r * 0.6, r), p + Vector3(r, r * 0.6, r), BULB)
	b.view_origin = p + Vector3(0, 0, 1000)
	b.glow(p, 1.4, GLOW, 0.8, 2.0, 1.0)


## A one-storey stair along the wall up to a landing with a lit door in a stepped surround.
func _stair(face: int, st: Dictionary, wall: float) -> void:
	var td: float = st["t"]
	var dir: float = st["dir"]
	var shw := Callable(self, "sh_wall")
	var shp := Callable(self, "sh_pier")
	var yl := L2 + STAIR_RISE
	# the landing block (solid down to the walk) and the stair as solid steps
	fbox(face, td - 3.0, td + 3.0, wall - 0.5, wall + 3.4, L2, yl, shp)
	var run := 5.4
	for i in STAIR_STEPS:
		var ya := L2 + STAIR_RISE * float(i + 1) / float(STAIR_STEPS + 1)
		var ta := td + dir * (3.0 + run * float(STAIR_STEPS - i - 1) / float(STAIR_STEPS))
		var tb := td + dir * (3.0 + run * float(STAIR_STEPS - i) / float(STAIR_STEPS))
		fbox(face, minf(ta, tb), maxf(ta, tb), wall - 0.5, wall + 2.2, L2, ya, shw)
	# the door and its surround: two nested steps up to a tall head
	pane(face, td - 1.15, td + 1.15, wall + 0.08, yl, yl + 3.1, DOOR_LIT, 1.0, 2, 1)
	for k in 2:
		var w := 2.2 + 1.3 * k
		var hgt := 4.4 + 3.2 * k
		var oo := wall + 0.06 - 0.03 * k
		for s: float in [-1.0, 1.0]:
			fbox(face, minf(td + s * (w - 0.8), td + s * w), maxf(td + s * (w - 0.8), td + s * w), wall - 0.4, oo + 0.6 - 0.25 * k, yl, yl + hgt, shp)
		fbox(face, td - w, td + w, wall - 0.4, oo + 0.6 - 0.25 * k, yl + hgt - 0.9, yl + hgt, shp)
	_bulb(w3(face, td + 2.9, wall + 0.6, yl + 3.6), 0.2)
	halo(face, td, wall + 0.7, yl + 1.8, 1.4, 1.6, 3.2, 0.4)
	# rails on the open sides of landing and stair
	var t_lo := td + dir * (3.0 + run)
	_rail(w3(face, td - dir * 3.0, wall + 3.3, yl), w3(face, td + dir * 3.0, wall + 3.3, yl))
	_rail(w3(face, td + dir * 3.0, wall + 2.1, yl), w3(face, t_lo, wall + 2.1, L2), false, true)
	_rail(w3(face, td - dir * 3.0, wall, yl), w3(face, td - dir * 3.0, wall + 3.3, yl))


## A stub of an arched footbridge, out from the deck's edge toward the neighbour; closed by a gate.
func _stub(face: int, st: Dictionary) -> void:
	var tc: float = st["t"]
	var ln: float = st["len"]
	var shw := Callable(self, "sh_wall")
	var yb := L2 - DECK_T
	fbox(face, tc - 2.2, tc + 2.2, O1 - 0.6, O1 + ln, yb, L2, Callable(self, "sh_deck"))
	for s: float in [-1.0, 1.0]:
		var e := tc + s * 2.2
		fbox(face, minf(e, e - s * 0.45), maxf(e, e - s * 0.45), O1, O1 + ln, L2 - FASCIA_H, L2 + CURB, shw)
	# the half arch under it: springs from the deck's band at the face, rises to the stub's end
	prism(w3(face, tc, O1 - 0.6, 0.0), n3(face), t3(face), cove(0.0, yb, ln + 0.6, (ln + 0.6) * 1.15, 10), -2.0, 2.0, shw)
	for s: float in [-1.0, 1.0]:
		_rail(w3(face, tc + s * 1.95, O1 - 0.3, L2 + CURB), w3(face, tc + s * 1.95, O1 + ln, L2 + CURB))
	_rail(w3(face, tc - 1.95, O1 + ln - 0.2, L2 + CURB), w3(face, tc + 1.95, O1 + ln - 0.2, L2 + CURB), true)


## A rail between two points (axis-aligned run): posts, top and mid bar. gate: a pair of taller
## posts and a cross bar (a closed opening). sloped: a stair rail (no mid bar).
func _rail(p0: Vector3, p1: Vector3, gate := false, sloped := false) -> void:
	var d := p1 - p0
	var lh := Vector2(d.x, d.z).length()
	var n := maxi(1, int(ceilf(lh / POST_GAP)))
	for i in n + 1:
		var p := p0 + d * float(i) / float(n)
		b.box(p - Vector3(0.05, 0.0, 0.05), p + Vector3(0.05, RAIL_H, 0.05), RAIL)
	b.beam(p0 + Vector3(0, RAIL_H, 0), p1 + Vector3(0, RAIL_H, 0), 0.09, 0.09, RAIL)
	if not sloped:
		b.beam(p0 + Vector3(0, RAIL_H * 0.5, 0), p1 + Vector3(0, RAIL_H * 0.5, 0), 0.06, 0.06, RAIL)
	if gate:
		for p: Vector3 in [p0, p1]:
			b.box(p - Vector3(0.12, 0.0, 0.12), p + Vector3(0.12, RAIL_H + 0.5, 0.12), RAIL)
		b.beam(p0 + Vector3(0, RAIL_H * 0.25, 0), p1 + Vector3(0, RAIL_H * 0.25, 0), 0.06, 0.06, RAIL)


## The corner square where two walk faces meet: deck, band, rails on both outer edges, a pier.
func _corner(sx: float, sd: float) -> void:
	var x0 := minf(sx * O0, sx * O1)
	var x1 := maxf(sx * O0, sx * O1)
	var d0 := minf(sd * O0, sd * O1)
	var d1 := maxf(sd * O0, sd * O1)
	var yb := L2 - DECK_T
	box(x0, x1, yb, L2, d0, d1, Callable(self, "sh_deck"))
	var shp := Callable(self, "sh_pier")
	box(x0, x1, gy, yb, d0, d1, shp, false, false)
	box(x0 - 1.2, x1 + 1.2, gy, gy + FOOT_H, d0 - 1.2, d1 + 1.2, shp, true, false)
	# band on the two outer faces
	var xo := sx * O1
	var do_ := sd * O1
	box(minf(xo, xo - sx * 0.6), maxf(xo, xo - sx * 0.6), L2 - FASCIA_H, L2 + CURB, d0, d1, Callable(self, "sh_wall"))
	box(x0, x1, L2 - FASCIA_H, L2 + CURB, minf(do_, do_ - sd * 0.6), maxf(do_, do_ - sd * 0.6), Callable(self, "sh_wall"))
	var c := Vector3(sx * (O1 - 0.3), L2 + CURB, -sd * (O1 - 0.3))
	_rail(Vector3(sx * O0, L2 + CURB, -sd * (O1 - 0.3)), c)
	_rail(Vector3(sx * (O1 - 0.3), L2 + CURB, -sd * O0), c)


# =============================================================================================
# doors, the lift, signs
# =============================================================================================

## A lit service door in a giant stepped surround (three nested steps), an optional railed ledge.
func _door(d: Dictionary) -> void:
	var face: int = d["face"]
	var tc: float = d["t"]
	var y: float = d["y"]
	var o: float = d["o"]
	var hh: float = d.get("h", 24.0)
	var shp := Callable(self, "sh_pier")
	for k in 3:
		var w := 2.2 + 1.8 * float(k)
		var top := y + hh * (0.45 + 0.27 * float(k))
		var oo := o + 1.2 - 0.4 * float(k)
		for s: float in [-1.0, 1.0]:
			fbox(face, minf(tc + s * (w - 1.0), tc + s * w), maxf(tc + s * (w - 1.0), tc + s * w), o - 0.5, oo, y, top, shp)
		fbox(face, tc - w, tc + w, o - 0.5, oo, top - 1.4, top, shp)
	pane(face, tc - 1.2, tc + 1.2, o + 0.05, y, y + 3.3, DOOR_LIT, 1.0, 2, 1)
	pane(face, tc - 1.2, tc + 1.2, o + 0.05, y + 4.0, y + hh * 0.45 - 2.4, Color(pal["LIT"]), 0.6, 3, 2)
	halo(face, tc, o + 0.1, y + 3.0, 1.4, 3.0, 4.0, 0.4)
	_bulb(w3(face, tc, o + 1.0, y + 4.1), 0.22)
	if d.has("ledge"):
		var lg: Array = d["ledge"]
		var out: float = lg[2]
		fbox(face, lg[0], lg[1], o - 0.5, o + out, y - 1.4, y, Callable(self, "sh_deck"))
		# two stepped corbels under it
		for tt in [float(lg[0]) + 1.5, float(lg[1]) - 1.5]:
			prism(w3(face, tt - 0.8, o, 0.0), n3(face), t3(face), cove(0.0, y - 1.4, out - 0.3, out * 1.2), 0.0, 1.6, shp)
		_rail(w3(face, lg[0], o + out - 0.25, y), w3(face, lg[1], o + out - 0.25, y))
		_rail(w3(face, lg[0], o, y), w3(face, lg[0], o + out - 0.25, y))
		_rail(w3(face, lg[1], o, y), w3(face, lg[1], o + out - 0.25, y))


## The lift slot: a housing with a dark slot down its front, a thin warm line on both edges, a lit
## doorway in the slot's back at every stop, railed ledges at the listed stops. No cab.
func _lift(l: Dictionary) -> void:
	var face: int = l["face"]
	var tc: float = l["t"]
	var ob: float = l["back"]
	var of_: float = l["front"]
	var y0: float = l["y0"]
	var top: float = l["top"]
	var shp := Callable(self, "sh_pier")
	var shs := Callable(self, "sh_slot")
	for s: float in [-1.0, 1.0]:
		fbox(face, minf(tc + s * SLOT_HW, tc + s * LIFT_HW), maxf(tc + s * SLOT_HW, tc + s * LIFT_HW), ob, of_, y0, top, shp)
	fbox(face, tc - SLOT_HW, tc + SLOT_HW, ob, of_ - SLOT_IN, y0, top, shs)
	fbox(face, tc - SLOT_HW, tc + SLOT_HW, of_ - SLOT_IN, of_, y0 - 1.0, y0, shs)
	# the cap: two steps, and the slot's head
	fbox(face, tc - LIFT_HW - 0.8, tc + LIFT_HW + 0.8, ob, of_ + 0.6, top, top + 3.0, shp)
	fbox(face, tc - LIFT_HW + 1.0, tc + LIFT_HW - 1.0, ob, of_ - 0.4, top + 3.0, top + 6.0, shp)
	# the thin warm lines on the slot's edges (painted light of the shaft)
	for s: float in [-1.0, 1.0]:
		var e := tc + s * SLOT_HW
		var up := Vector3(0, top - y0, 0)
		var f0 := w3(face, e + s * 0.04, of_ + 0.02, y0)
		var f1 := w3(face, e + s * 0.2, of_ + 0.02, y0)
		b.quad(f0, f1, f1 + up, f0 + up, LINE_WARM, n3(face))
	for y in l["stops"]:
		var ys := float(y)
		pane(face, tc - 1.3, tc + 1.3, of_ - SLOT_IN + 0.05, ys, ys + 3.1, DOOR_LIT, 1.0, 2, 1)
		fbox(face, tc - SLOT_HW - 0.6, tc + SLOT_HW + 0.6, of_ - 0.3, of_ + 0.9, ys + 3.6, ys + 4.6, shp)
		halo(face, tc, of_ + 0.05, ys + 1.6, SLOT_HW, 1.7, 3.0, 0.35)
	for y in l.get("ledges", []):
		var ys := float(y)
		fbox(face, tc - LIFT_HW - 3.0, tc + LIFT_HW + 3.0, of_ - 0.3, of_ + 4.2, ys - 1.4, ys, Callable(self, "sh_deck"))
		prism(w3(face, tc - 0.8, of_, 0.0), n3(face), t3(face), cove(0.0, ys - 1.4, 3.9, 5.0), 0.0, 1.6, shp)
		var tl := tc - LIFT_HW - 3.0
		var tr := tc + LIFT_HW + 3.0
		_rail(w3(face, tl, of_ + 3.95, ys), w3(face, tr, of_ + 3.95, ys))
		_rail(w3(face, tl + 0.25, of_ - 0.3, ys), w3(face, tl + 0.25, of_ + 3.95, ys))
		_rail(w3(face, tr - 0.25, of_ - 0.3, ys), w3(face, tr - 0.25, of_ + 3.95, ys))


func _sign(s: Dictionary) -> void:
	var face: int = s["face"]
	var p := w3(face, float(s["t"]), float(s["o"]), float(s["y"]))
	b.view_origin = p + n3(face) * 1000.0
	Letters.emit(b, String(s["text"]), p, n3(face), float(s["h"]), Color(pal["LIT_HOT"]), {"depth": 0.2, "side": Color(pal["LIT"]).darkened(0.4)})
	halo(face, float(s["t"]), float(s["o"]) - 0.02, float(s["y"]) + float(s["h"]) * 0.5,
		Letters.width(String(s["text"]), float(s["h"])) * 0.5, float(s["h"]) * 0.5, 1.6, 0.25)


# =============================================================================================
# walk colliders (the same outline as the drawn deck, rails and furniture)
# =============================================================================================

func _floor_f(face: int, t0: float, t1: float, o0: float, o1: float, y: float) -> void:
	var a := xd(face, t0, o0)
	var c := xd(face, t1, o1)
	_floor_w(minf(a.x, c.x), maxf(a.x, c.x), minf(a.y, c.y), maxf(a.y, c.y), y)


func _floor_w(x0: float, x1: float, d0: float, d1: float, y: float) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, y - 0.5, -(d0 + d1) * 0.5), Vector3(x1 - x0, 1.0, d1 - d0))


func _wall_f(face: int, t0: float, t1: float, o0: float, o1: float, y: float, hh := RAIL_H + 0.2) -> void:
	var a := xd(face, t0, o0)
	var c := xd(face, t1, o1)
	_wall_w(minf(a.x, c.x), maxf(a.x, c.x), minf(a.y, c.y), maxf(a.y, c.y), y, hh)


func _wall_w(x0: float, x1: float, d0: float, d1: float, y: float, hh := RAIL_H + 0.2) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, y + (hh - 0.1) * 0.5, -(d0 + d1) * 0.5), Vector3(maxf(x1 - x0, 0.2), hh + 0.1, maxf(d1 - d0, 0.2)))


func _nav() -> void:
	for f: Dictionary in S["faces"]:
		var face: int = f["face"]
		var t0: float = f["t0"]
		var t1: float = f["t1"]
		var wall: float = f["wall"]
		_floor_f(face, t0, t1, O0 - 0.5, O1, L2)
		_wall_f(face, t0, t1, O0 - 1.5, O0 - 0.5, L2, 4.0)       # the host's wall (it has no colliders)
		var gaps: Array = []
		if f.has("stub"):
			var st: Dictionary = f["stub"]
			var tc: float = st["t"]
			gaps.append([tc - 2.2, tc + 2.2])
			_floor_f(face, tc - 2.2, tc + 2.2, O1 - 0.6, O1 + float(st["len"]), L2)
			for s: float in [-1.0, 1.0]:
				_wall_f(face, minf(tc + s * 1.7, tc + s * 2.2), maxf(tc + s * 1.7, tc + s * 2.2), O1, O1 + float(st["len"]), L2)
			_wall_f(face, tc - 2.2, tc + 2.2, O1 + float(st["len"]) - 0.5, O1 + float(st["len"]), L2)
		for seg in _minus(t0, t1, gaps):
			_wall_f(face, seg[0], seg[1], O1 - 0.5, O1, L2)
		var ends: Array = f.get("ends", ["wall", "wall"])
		for k in 2:
			if String(ends[k]) == "join":
				continue
			var te: float = t0 if k == 0 else t1
			_wall_f(face, minf(te, te + (0.5 if k == 0 else -0.5)), maxf(te, te + (0.5 if k == 0 else -0.5)), O0 - 0.5, O1, L2)
		if f.has("shop"):
			var ts: float = f["shop"]
			_wall_f(face, ts - 6.2, ts + 6.2, wall - 0.5, wall + 1.1, L2, 6.0)
		if f.has("stair"):
			var st2: Dictionary = f["stair"]
			var td: float = st2["t"]
			var dir: float = st2["dir"]
			var yl := L2 + STAIR_RISE
			_floor_f(face, td - 3.0, td + 3.0, wall - 0.5, wall + 3.4, yl)
			var pa := w3(face, td + dir * (3.0 + 5.4), wall + 1.1, L2)
			var pb := w3(face, td + dir * 3.0, wall + 1.1, yl)
			b.solid_ramp(pa, pb, 2.2, 0.5)
			_wall_f(face, td - 3.0, td + 3.0, wall + 3.3, wall + 3.5, yl)
			_wall_f(face, td - 3.0 - 0.2 if dir > 0 else td + 3.0, td - 3.0 if dir > 0 else td + 3.2, wall - 0.5, wall + 3.4, yl)
			_wall_f(face, td - 3.0, td + 3.0, wall - 1.5, wall - 0.3, yl, 4.0)
			# the stair's open side: a blocker beside it, from the walk up
			var ta := td + dir * 3.0
			var tb := td + dir * (3.0 + 5.4)
			_wall_f(face, minf(ta, tb), maxf(ta, tb), wall + 2.2, wall + 2.4, L2, STAIR_RISE + RAIL_H)
	for c in S.get("corners", []):
		var sx: float = c[0]
		var sd: float = c[1]
		var x0 := minf(sx * O0, sx * O1)
		var x1 := maxf(sx * O0, sx * O1)
		var d0 := minf(sd * O0, sd * O1)
		var d1 := maxf(sd * O0, sd * O1)
		_floor_w(x0, x1, d0, d1, L2)
		var xo := sx * O1
		var do_ := sd * O1
		_wall_w(minf(xo, xo - sx * 0.5), maxf(xo, xo - sx * 0.5), d0, d1, L2)
		_wall_w(x0, x1, minf(do_, do_ - sd * 0.5), maxf(do_, do_ - sd * 0.5), L2)
	for bl in S.get("blockers", []):
		_wall_w(bl[0], bl[1], bl[2], bl[3], L2, 4.0)
	for d: Dictionary in S.get("doors", []):
		if not d.has("ledge"):
			continue
		var face: int = d["face"]
		var lg: Array = d["ledge"]
		var o: float = d["o"]
		var y: float = d["y"]
		_floor_f(face, lg[0], lg[1], o - 0.5, o + float(lg[2]), y)
		_wall_f(face, lg[0], lg[1], o + float(lg[2]) - 0.5, o + float(lg[2]), y)
		_wall_f(face, lg[0], float(lg[0]) + 0.5, o - 0.5, o + float(lg[2]), y)
		_wall_f(face, float(lg[1]) - 0.5, lg[1], o - 0.5, o + float(lg[2]), y)
		_wall_f(face, lg[0], lg[1], o - 1.5, o - 0.5, y, 4.0)
	if S.has("lift"):
		var l: Dictionary = S["lift"]
		var face: int = l["face"]
		var tc: float = l["t"]
		var of_: float = l["front"]
		# the housing blocks the walk where it stands; its slot is the cab's (blocked until a cab runs)
		_wall_f(face, tc - LIFT_HW, tc + LIFT_HW, float(l["back"]), of_, L2, 6.0)
		for y in l.get("ledges", []):
			var ys := float(y)
			var tl := tc - LIFT_HW - 3.0
			var tr := tc + LIFT_HW + 3.0
			_floor_f(face, tl, tr, of_ - 0.3, of_ + 4.2, ys)
			_wall_f(face, tl, tr, of_ + 3.7, of_ + 4.2, ys)
			_wall_f(face, tl, tl + 0.5, of_ - 0.3, of_ + 4.2, ys)
			_wall_f(face, tr - 0.5, tr, of_ - 0.3, of_ + 4.2, ys)
			_wall_f(face, tl, tr, of_ - 1.3, of_ - 0.3, ys, 4.0)


# =============================================================================================
# figures (the game's own rig; dark coats; placed last)
# =============================================================================================

func _figures() -> void:
	var figs: Array = S.get("figures", [])
	if figs.is_empty() or OS.get_cmdline_user_args().has("--no-figures") or b.mats.is_empty():
		return
	var shim = WorldShim.new()
	shim.name = "foot_world"
	shim.mats = b.mats
	b.root.add_child(shim)
	var i := 0
	for m in figs:
		var rig = PersonRig.new()
		rig.name = "foot_figure_%d" % i
		rig.setup(shim, {"coat": "#15191c", "trousers": "#121518", "shoes": "#0b0a09"})
		rig.position = w3(int(m[0]), float(m[1]), float(m[2]), float(m[3]))
		rig.rotation.y = deg_to_rad(float(m[4]))
		b.root.add_child(rig)
		i += 1
