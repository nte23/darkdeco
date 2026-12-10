extends RefCounted
## PART FILE "trunk" of the foot kit (foot/foot.gd; the part interface is in its header): what a
## building does between L1 (y 0) and the ground (y -450), and the working dock at L1.
## KIT_BRIEF rule 4: giant forms into the haze, as MASS (deep reveals, proud piers, a battered base),
## two or three tiers at most; no rows of small hoods, no thin outline rims, no dot rows.
##
## Types (part dict "kind": the alias or "trunk/<type>"; "tiers" and "dock" are aliases too since fix
## round 1; numbers in the face frame: t along, o out, y world height).
## Every key has a default (the values after "="), EXCEPT the required ones the core checks
## (foot/foot.gd REQUIRED: piers {t}, recess {piers}, band {y}, slits {t}, door {t}, dock {t}).
## Example (a 100 m face with pier lines every 24 m, the dock over the middle bay):
##   {"side": "south", "o": 50.0, "t0": -50.0, "t1": 50.0, "parts": [
##       {"kind": "trunk/tiers", "piers": [-36.0, -12.0, 12.0, 36.0], "ext1": 17.5},
##       {"kind": "trunk/dock", "t": 0.0, "o": 52.6},
##       {"kind": "slits", "t": -24.0, "y0": -250.0, "y1": -180.0, "o": 50.3, "panel": false}]}
##
##   tiers   THE DEEP TRUNK: tiers of giant round-headed arches between buttress piers, falling into
##           the haze, and a battered base down to the ground. Each tier: the piers stand proud of an
##           arched screen wall; each arch has one nested reveal (darker) and a DEEP back. Lower tiers
##           step out (the piers get heavier and deeper going down), a sloped set-off on each step.
##     piers   = evenly every ~24 m      the host's pier lines (t): the tier piers stand on them
##     t0, t1  = the face's               the extent along t
##     ext0, ext1 = 0                     carry the tiers this far past t0 / t1 (a corner: the face whose
##                                        end meets the other face's plane wraps it; only ONE of the two)
##     end_piers = true                   a pier at each end (the corners)
##     top     = L1 - 2                   the first tier's top
##     heights = [130, 150]               tier heights, top down (80..150 each; at most 3 tiers)
##     base    = true                     a battered base from the last tier down to the ground
##     batter  = 9                        how far the base spreads out at the ground (m)
##     root    = the face's root          the host's surface below L1 (the reveals' back plane)
##     pier_w  = 7, pier_grow = 2         pier width (t) on the first tier, wider per tier down
##     proud   = 6, step = 2.5            pier front out of root; each lower tier steps out this much
##     screen  = 2.6                      the arched screen wall's front out of root
##     reveal  = 2.2                      the nested reveal's inset (each side and at the crown)
##     head    = 10, sill = 12            solid wall above the crowns / below the openings, per tier
##     segs    = 18                       segments of a quarter arch (smooth heads)
##
##   dock    THE L1 DOCK: a deck on ONE heavy truss bracket (or a corbel), a lit door in a stepped
##           surround, a rail with a gap for a flying car, one lamp; floor, rails and blockers from the
##           core's outline (k.outline).
##     t       = 0                        the deck's centre along t
##     w       = 14, out = 7              the deck's length (t) and depth (o)
##     o       = the face's root          the wall the dock stands against (a tiers screen: root + screen)
##     y       = L1                       the deck's top
##     door_t  = t, door_w = 3.6, door_h = 5.0   the door (a lit pane with one mullion)
##     surround = 16                      the stepped surround's height above the deck (3 steps)
##     bracket = "truss" | "corbel"       ("truss") one heavy bracket under the deck's middle
##     below   = 12                       how far the bracket reaches under the deck
##     gap     = [t + w/2 - 8.5, t + w/2 - 1.5]   the rail gap on the outer edge (a flying car)
##     lamp    = true, lamp_t = t - w/2 + 1.2     one lamp on a post at the outer edge
##     reach   = true                     floor colliders (a walk); false: drawn and railed only
##
##   slits   {t, y0, y1, o?, w?, bars?, panel?, inten?}  ONE clean tall dim slit (a glowing pane, at most
##           three bars) in a shallow panel; at most two per face (KIT_BRIEF rule 5).
##           o = the face's root (the plane it stands on); w = 1.6; bars = 2 (0..3, transoms);
##           panel = true (a shallow panel round it; false in an arch's back); inten = 0.55
##
##   piers   {t: [..], back?, y0?, y1?, low_top?, low_front?}   the walk's piers from under the deck down
##           to y0 (default the ground, with a stepped foot; above tiers: y0 = the tiers' top)
##   corner_pier  {}                      (a corner's parts) the pier under a corner rect, to the ground
##   recess  {top, piers: [..], root?}    dark recesses between the piers below L1
##   band    {y, piers: [..], back?, front?, arches = false}  a plain tie band (top y); arches: true gives
##           back B's small round arches under it (the judges' "row of small hoods": off by default)
##   door    {t, y, o, h?, ledge: [t0, t1, out]?, reach?}  a lit service door in a giant stepped surround
##
## THE DEFAULT FOOT OF A PLAIN BOX (a generated tower; not wired into the generator yet):
##   const Trunk = preload("res://foot/parts/trunk.gd")
##   Foot.new().build(b, Trunk.box_spec(Rect2(x0, d0, w, d), ["south", "east"], seed, pal))
## tiers on the canyon faces, at most one further part (one dim slit), cheap (flat fogged tones).

const Light = preload("res://tower/light.gd")

const PIER_W := 5.0
const FOOT_H := 36.0         ## the walk piers' stepped foot at the ground
const BAND_H := 7.0          ## the tie band
const ARCH_MAX := 13.0       ## band arches: radius cap
const DOOR_LIT := Color("#eda44c")
const SLIT_LIT := Color("#c98848")
const STEEL := Color("#0d1418")
const PIER_FRONT_LIFT := 0.1   ## tier pier fronts: lighter than the core's walk-pier front
const BACK_DARK := 0.3         ## the arches' backs: DEEP, darkened this much


# =============================================================================================
# the part interface
# =============================================================================================

func sources(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = []
	match String(p["type"]):
		"slits":
			var o: float = float(p.get("o", p.get("root", f["root"]))) + (1.25 if bool(p.get("panel", true)) else 0.4)
			var ym := (float(p["y0"]) + float(p["y1"])) * 0.5
			var hw := float(p.get("w", 1.6)) * 0.5
			r.append(Light.area(k.w3(f, float(p["t"]), o, ym), k.n3(f), k.t3(f) * hw,
				Vector3(0, (float(p["y1"]) - float(p["y0"])) * 0.5, 0), 0.7 * float(p.get("inten", 0.55)) / 0.55, 3.0, Vector2(0.0, 1.0)))
		"door":
			r.append(Light.area(k.w3(f, float(p["t"]), float(p["o"]) + 0.1, float(p["y"]) + 1.6), k.n3(f), k.t3(f) * 1.2, Vector3(0, 1.6, 0), 1.15, 3.5))
		"dock":
			var d := _dock_p(k, f, p)
			r.append(Light.area(k.w3(f, d["door_t"], d["o"] + 0.1, d["y"] + d["door_h"] * 0.5), k.n3(f),
				k.t3(f) * (d["door_w"] * 0.5), Vector3(0, d["door_h"] * 0.5, 0), 1.1, 4.0))
			if d["lamp"]:
				var lp: Vector3 = k.w3(f, d["lamp_t"], d["o"] + d["out"] - 0.6, d["y"] + 4.2)
				var ln: Vector3 = (Vector3.DOWN * 1.0 - k.n3(f) * 0.6).normalized()
				r.append(Light.area(lp, ln, k.t3(f) * 0.25, Vector3(0, 0.25, 0), 0.9, 4.5))
	return r


func build(k, f: Dictionary, p: Dictionary):
	match String(p["type"]):
		"tiers":
			return _tiers(k, f, p)
		"dock":
			_dock(k, f, p)
		"piers":
			for tp in p.get("t", []):
				_pier(k, f, float(tp), float(p.get("back", f["back"])), float(p.get("y1", k.WY)), p)
		"corner_pier":
			_corner_pier(k, f)
		"recess":
			_recess(k, f, p)
		"band":
			_band(k, f, p)
		"slits":
			_slits(k, f, p)
		"door":
			_door(k, f, p)
		_:
			k.note("trunk: unknown type %s" % p["type"])
	return null


# =============================================================================================
# THE DEEP TRUNK: tiers
# =============================================================================================

func _tiers(k, f: Dictionary, p: Dictionary):
	var t0: float = float(p.get("t0", f["t0"])) - float(p.get("ext0", 0.0))
	var t1: float = float(p.get("t1", f["t1"])) + float(p.get("ext1", 0.0))
	var root: float = float(p.get("root", f["root"]))
	var ytop: float = float(p.get("top", k.L1 - 2.0))
	var hs: Array = (p.get("heights", [130.0, 150.0]) as Array).slice(0, 3)
	var pw0: float = float(p.get("pier_w", 7.0))
	var pgrow: float = float(p.get("pier_grow", 2.0))
	var proud: float = float(p.get("proud", 6.0))
	var step: float = float(p.get("step", 2.5))
	var scr: float = float(p.get("screen", 2.6))
	var rev: float = float(p.get("reveal", 2.2))
	var head: float = float(p.get("head", 10.0))
	var sill: float = float(p.get("sill", 12.0))
	var segs: int = int(p.get("segs", 18))
	var gy: float = k.gy
	var back := root - 0.6            # every solid reaches into the host: no open seam
	var lines: Array = []
	if p.has("piers"):
		for tp in p["piers"]:
			if float(tp) > t0 + 1.0 and float(tp) < t1 - 1.0:
				lines.append(float(tp))
	else:
		var n := maxi(1, int(round((t1 - t0) / 24.0)) - 1)
		for i in n:
			lines.append(lerpf(t0, t1, float(i + 1) / float(n + 1)))
	lines.sort()
	var sh_rev := func(pp: Vector3, nn: Vector3) -> Color:
		return k.SH_RECESS.call(pp, nn).lerp(Color(k.pal["DEEP"]), 0.6)
	var sh_back := func(_pp: Vector3, _nn: Vector3) -> Color:
		return Color(k.pal["DEEP"]).darkened(BACK_DARK)
	var yt := ytop
	var made := 0
	for i in hs.size():
		var th: float = clampf(float(hs[i]), 40.0, 160.0)
		var yb := maxf(yt - th, gy)
		if yt - yb < 30.0:
			break
		var pw := pw0 + pgrow * float(i)
		var po := root + proud + step * float(i)
		var so := root + scr + step * float(i)
		var mid := root + (scr + step * float(i)) * 0.45
		# the pier positions of this tier (end piers sit inside the ends)
		var ps: Array = lines.duplicate()
		var bounds: Array = []      # the bays: [a, c] between pier faces
		var e0 := t0
		var e1 := t1
		if bool(p.get("end_piers", true)):
			e0 = t0 + pw
			e1 = t1 - pw
			_tier_pier(k, f, t0, t0 + pw, back, po, yb, yt, i, step, segs)
			_tier_pier(k, f, t1 - pw, t1, back, po, yb, yt, i, step, segs)
		var a := e0
		for tp: float in ps:
			if tp - pw * 0.5 < e0 + 2.0 or tp + pw * 0.5 > e1 - 2.0:
				continue
			bounds.append([a, tp - pw * 0.5])
			_tier_pier(k, f, tp - pw * 0.5, tp + pw * 0.5, back, po, yb, yt, i, step, segs)
			a = tp + pw * 0.5
		bounds.append([a, e1])
		for bd in bounds:
			_bay(k, f, float(bd[0]), float(bd[1]), back, mid, so, yb, yt, head, sill, rev, segs, sh_rev, sh_back)
		made += 1
		yt = yb
		if yt <= gy + 0.5:
			break
	# the battered base: the last tier's screen and piers spread out to the ground
	if bool(p.get("base", true)) and yt > gy + 1.0 and made > 0:
		var i := made - 1
		var bat: float = float(p.get("batter", 9.0))
		var so := root + scr + step * float(i) + step
		var pw := pw0 + pgrow * float(i)
		var po := root + proud + step * float(i)
		var U: Vector3 = k.n3(f)
		var W: Vector3 = k.t3(f)
		var org: Vector3 = k.w3(f, 0.0, 0.0, 0.0)
		# the skirt (between the piers), a short vertical lip on top, then the slope
		_prism(k, org, U, W, [Vector2(back, yt), Vector2(so, yt), Vector2(so, yt - 6.0), Vector2(so + bat * 0.8, gy), Vector2(back, gy)], t0, t1, k.SH_WALL)
		# the piers run on down, heavier, their fronts battered
		var pl: Array = [[t0, t0 + pw]] if bool(p.get("end_piers", true)) else []
		for tp: float in lines:
			if tp - pw * 0.5 >= t0 + pw + 2.0 and tp + pw * 0.5 <= t1 - pw - 2.0:
				pl.append([tp - pw * 0.5 - 1.0, tp + pw * 0.5 + 1.0])
		if bool(p.get("end_piers", true)):
			pl.append([t1 - pw, t1])
		for pr in pl:
			_prism(k, org, U, W, [Vector2(back, yt), Vector2(po, yt), Vector2(po + bat, gy), Vector2(back, gy)],
				float(pr[0]), float(pr[1]), k.SH_PIER)
	return {"note": "tiers %s: %d tiers, %d pier lines%s" % [f["name"], made, lines.size(), " (cheap)" if k.cheap else ""]}


## One tier pier: a closed box from yb to yt standing proud to po; on the lower tiers a sloped set-off
## on top (the step out from the tier above). Fronts in the host's pier stone.
func _tier_pier(k, f: Dictionary, a: float, c: float, back: float, po: float, yb: float, yt: float, i: int, step: float, _segs: int) -> void:
	# the core's walk-pier shading (front a step lighter, sides in shadow) plus a further lift on the
	# front, so the piers stand out of the haze against the DEEP bays
	k.pface = f
	var nf: Vector3 = k.n3(f)
	var shp := func(pp: Vector3, nn: Vector3) -> Color:
		var col: Color = k.SH_PIER.call(pp, nn)
		return col.lightened(PIER_FRONT_LIFT) if nn.dot(nf) > 0.5 else col
	_fbox(k, f, a, c, back, po, yb, yt, shp, i == 0, false)
	k.pface = null
	if not k.cheap:
		# thin lighter edges on the front corners (the stone's light edge; no rims round the arches)
		for e: float in [a, c - 0.6]:
			k.fbox(f, e, e + 0.6, po - 0.02, po + 0.06, yb, yt, k.SH_EDGE, false, false)
	if i > 0:
		var U: Vector3 = k.n3(f)
		var W: Vector3 = k.t3(f)
		var top_prev := po - step
		_prism(k, k.w3(f, 0.0, 0.0, 0.0), U, W, [Vector2(back, yt), Vector2(po, yt), Vector2(top_prev, yt + step * 2.2), Vector2(back, yt + step * 2.2)], a, c, k.SH_PIER)


## One arched bay between pier faces a..c: the screen ring (front so) with a round head springing
## from the piers, the nested reveal ring behind it (front mid, a reveal narrower), the DEEP back.
func _bay(k, f: Dictionary, a: float, c: float, back: float, mid: float, so: float, yb: float, yt: float,
		head: float, sill: float, rev: float, segs: int, sh_rev: Callable, sh_back: Callable) -> void:
	var w := c - a
	if w < 2.0:
		return
	var ys := yt - head                  # the crown
	var r1 := w * 0.5
	var spring := ys - r1
	var y0 := yb + sill                  # the opening's sill
	var shw: Callable = k.SH_WALL
	if k.cheap:
		# cheap (a generated tower's near-black palette): the screen's front a step lighter, else
		# the arch heads vanish against the DEEP backs
		var nf: Vector3 = k.n3(f)
		shw = func(pp: Vector3, nn: Vector3) -> Color:
			var col: Color = k.SH_WALL.call(pp, nn)
			return col.lightened(PIER_FRONT_LIFT) if nn.dot(nf) > 0.5 else col
	if w < 2.0 * rev + 3.0 or spring < y0 + 6.0:
		# too narrow (or too short) for an arch: plain screen wall
		_fbox(k, f, a, c, back, so, yb, yt, shw, true, false)
		return
	var U: Vector3 = k.t3(f)
	var W: Vector3 = k.n3(f)
	# the screen ring: sill, head band, two quarter spandrels from the piers
	_fbox(k, f, a, c, back, so, yb, y0, shw, true, false)
	_fbox(k, f, a, c, back, so, ys, yt, shw, true, false)
	for s: float in [-1.0, 1.0]:
		var e := a if s > 0.0 else c
		_prism(k, k.w3(f, e, 0.0, 0.0), U * s, W, Foot_cove(0.0, ys, r1, r1, segs), back if k.cheap else mid, so, shw, false)
	if k.cheap:
		# cheap: no nested reveal (it does not read in the fog at a generated tower's distance)
		_fbox(k, f, a, c, back, back + 0.9, y0, ys, sh_back, false, false)
		return
	# the nested reveal: jambs, its own round head (a reveal lower), the band above it
	var r2 := r1 - rev
	var ys2 := spring + r2
	for s: float in [-1.0, 1.0]:
		var e := a if s > 0.0 else c
		_fbox(k, f, minf(e, e + s * rev), maxf(e, e + s * rev), back, mid, y0, ys2, sh_rev, false, false)
		_prism(k, k.w3(f, e + s * rev, 0.0, 0.0), U * s, W, Foot_cove(0.0, ys2, r2, r2, segs), back, mid, sh_rev)
	_fbox(k, f, a, c, back, mid, ys2, ys, sh_rev, false, false)
	# the DEEP back (just in front of the host's face)
	_fbox(k, f, a + rev, c - rev, back, back + 0.9, y0, ys2, sh_back, false, false)



# ---- drawing: through the core (painted light, gradient cuts), or in CHEAP mode straight into the
# builder with ONE flat colour per quad (the shade asked once, at the quad's middle): no cuts, no
# light, a few ms per tower.

func _Q(k, a: Vector3, bb: Vector3, c: Vector3, d: Vector3, sh: Callable, n: Vector3) -> void:
	if k.cheap:
		k.b.quad(a, bb, c, d, sh.call((a + c) * 0.5, n), n)
	else:
		k.q(a, bb, c, d, sh, n)


func _fbox(k, f, t0: float, t1: float, o0: float, o1_: float, y0: float, y1: float, sh: Callable, top := true, bottom := true) -> void:
	var dv: Vector2 = f["dir"]
	if not k.cheap or not (absf(dv.x) > 0.999 or absf(dv.y) > 0.999):
		k.fbox(f, t0, t1, o0, o1_, y0, y1, sh, top, bottom)
		return
	var r: Array = k.plan_rect(f, t0, t1, o0, o1_)
	var x0: float = r[0]
	var x1: float = r[1]
	var z0: float = -float(r[2])
	var z1: float = -float(r[3])
	_Q(k, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3(0, 0, -1))
	_Q(k, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), sh, Vector3(0, 0, 1))
	_Q(k, Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), sh, Vector3(1, 0, 0))
	_Q(k, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), sh, Vector3(-1, 0, 0))
	if top:
		_Q(k, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3.UP)
	if bottom:
		_Q(k, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), sh, Vector3.DOWN)


## = k.prism (the profile pts (u, y) in the plane through org spanned by U, extruded along W from w0
## to w1; star-shaped from pts[0]); cheap: flat colours, one per face; back_cap false: no cap at w0
## (an arch spandrel's back against the host, never seen).
func _prism(k, org: Vector3, U: Vector3, W: Vector3, pts: Array, w0: float, w1: float, sh: Callable, back_cap := true) -> void:
	if not k.cheap:
		k.prism(org, U, W, pts, w0, w1, sh)
		return
	var area := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		area += p.x * r.y - r.x * p.y
	var ccw := area > 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		var e := r - p
		var n2 := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)
		var n := (U * n2.x + Vector3(0, n2.y, 0)).normalized()
		var pa: Vector3 = org + U * p.x + Vector3(0, p.y, 0)
		var pr: Vector3 = org + U * r.x + Vector3(0, r.y, 0)
		_Q(k, pa + W * w0, pr + W * w0, pr + W * w1, pa + W * w1, sh, n)
	var nb := -W.normalized() if w1 > w0 else W.normalized()
	var caps: Array = [[w0, nb], [w1, -nb]] if back_cap else [[w1, -nb]]
	for cap in caps:
		var nc: Vector3 = cap[1]
		var p0: Vector3 = org + U * (pts[0] as Vector2).x + Vector3(0, (pts[0] as Vector2).y, 0) + W * float(cap[0])
		var col: Color = sh.call(p0, nc)
		for i in range(1, pts.size() - 1):
			var p1: Vector3 = org + U * (pts[i] as Vector2).x + Vector3(0, (pts[i] as Vector2).y, 0) + W * float(cap[0])
			var p2: Vector3 = org + U * (pts[i + 1] as Vector2).x + Vector3(0, (pts[i + 1] as Vector2).y, 0) + W * float(cap[0])
			k.b.tri(p0, p1, p2, col, nc)


## = Foot.cove (a concave quarter: corner (u0, ys), the arc from (u0, ys - rv) to (u0 + ru, ys)).
static func Foot_cove(u0: float, ys: float, ru: float, rv: float, segs := 8) -> Array:
	var pts: Array = [Vector2(u0, ys)]
	for j in segs + 1:
		var ang := PI * 0.5 * float(j) / float(segs)
		pts.append(Vector2(u0 + ru - ru * cos(ang), ys - rv + rv * sin(ang)))
	return pts


# =============================================================================================
# THE L1 DOCK
# =============================================================================================

func _dock_p(k, f: Dictionary, p: Dictionary) -> Dictionary:
	var t: float = float(p.get("t", 0.0))
	var w: float = float(p.get("w", 14.0))
	var d := {
		"t": t, "w": w, "out": float(p.get("out", 7.0)), "o": float(p.get("o", f["root"])),
		"y": float(p.get("y", k.L1)), "door_t": float(p.get("door_t", t)), "door_w": float(p.get("door_w", 3.6)),
		"door_h": float(p.get("door_h", 5.0)), "surround": float(p.get("surround", 16.0)),
		"bracket": String(p.get("bracket", "truss")), "below": float(p.get("below", 12.0)),
		"gap": p.get("gap", [t + w * 0.5 - 8.5, t + w * 0.5 - 1.5]), "lamp": bool(p.get("lamp", true)),
		"lamp_t": float(p.get("lamp_t", t - w * 0.5 + 1.2)), "reach": bool(p.get("reach", true)),
	}
	return d


func _dock(k, f: Dictionary, p: Dictionary) -> void:
	var d := _dock_p(k, f, p)
	var t: float = d["t"]
	var hw: float = d["w"] * 0.5
	var o: float = d["o"]
	var out: float = d["out"]
	var y: float = d["y"]
	if k.in_keepout(f, t - hw, t + hw, y - d["below"], y + d["surround"], "dock"):
		return
	var shp: Callable = k.SH_PIER
	var o1 := o + out
	# --- the deck, its rails and colliders: the core's outline (host side solid, the car gap open)
	var rect: Array = k.plan_rect(f, t - hw, t + hw, o, o1)
	var host: Array = k.plan_rect(f, t - hw - 1.0, t + hw + 1.0, o - 1.5, o)
	var g: Array = d["gap"]
	var opens: Array = [k.plan_rect(f, float(g[0]), float(g[1]), o1, o1 + 1.0)]
	k.outline(y, [rect], opens, [], [host], d["reach"], 1.4, [k.plan_rect(f, t - hw, t + hw, o - 0.6, o1)], 2.2)
	# two short bollards mark the car gap
	for gt in g:
		k.fbox(f, float(gt) - 0.3, float(gt) + 0.3, o1 - 0.9, o1 - 0.3, y, y + 1.3, k.SH_EDGE, true, false)
	# --- the bracket: ONE heavy truss (or a corbel) under the deck's middle
	var U: Vector3 = k.n3(f)
	var Wt: Vector3 = k.t3(f)
	var org: Vector3 = k.w3(f, 0.0, 0.0, 0.0)
	var yb: float = y - 1.4
	var below: float = d["below"]
	if d["bracket"] == "corbel":
		k.prism(org, U, Wt, Foot_corbel(o - 0.6, yb, out - 0.4, below), t - 2.2, t + 2.2, shp)
	else:
		var bw := 2.4      # each member's width along t
		# the top chord under the deck (a deep beam), the wall post, the main strut, one web
		_member(k, org, U, Wt, t, bw + 0.8, Vector2(o - 0.6, yb - 1.6), Vector2(o1 - 0.4, yb - 1.6), 2.4)
		_member(k, org, U, Wt, t, bw + 0.8, Vector2(o + 0.4, yb - below), Vector2(o + 0.4, yb), 2.6)
		_member(k, org, U, Wt, t, bw, Vector2(o + 0.9, yb - below + 1.4), Vector2(o1 - 1.0, yb - 2.2), 2.0)
		_member(k, org, U, Wt, t, bw * 0.7, Vector2(o + 0.5 * out, yb - 2.2), Vector2(o + 1.2, yb - below * 0.5), 1.2)
		# the shoe on the wall
		k.fbox(f, t - bw - 0.6, t + bw + 0.6, o - 0.6, o + 1.2, yb - below - 2.0, yb - below + 1.0, shp, true, true)
		# a cross beam under the deck's outer edge (the deck spans it)
		k.fbox(f, t - hw + 0.4, t + hw - 0.4, o1 - 1.6, o1 - 0.4, yb - 1.4, yb, k.SH_UNDER, false, true)
	# --- the lit door in a stepped surround (three steps, smooth and plain)
	var dt: float = d["door_t"]
	var dw: float = d["door_w"] * 0.5
	var dh: float = d["door_h"]
	var su: float = d["surround"]
	for j in 3:
		var jw := dw + 0.9 + 1.5 * float(j)
		var top := y + dh + 1.2 + (su - dh - 1.2) * (0.42 + 0.29 * float(j))
		var oo := o + 1.4 - 0.45 * float(j)
		for s: float in [-1.0, 1.0]:
			k.fbox(f, minf(dt + s * (jw - 0.9), dt + s * jw), maxf(dt + s * (jw - 0.9), dt + s * jw), o - 0.6, oo, y, top, shp)
		k.fbox(f, dt - jw, dt + jw, o - 0.6, oo, top - 1.3, top, shp)
	# the door's reveal (dark), the door pane (one mullion), one dim transom
	k.fbox(f, dt - dw - 0.9, dt + dw + 0.9, o - 0.6, o + 0.02, y, y + dh + 1.2, k.SH_RECESS, false, false)
	k.pane(f, dt - dw, dt + dw, o + 0.05, y, y + dh, DOOR_LIT, 1.0, 2, 1)
	k.pane(f, dt - dw, dt + dw, o + 0.05, y + dh + 0.5, y + dh + 2.4, Color(k.pal["LIT"]), 0.45, 1, 1)
	k.halo(f, dt, o + 0.1, y + dh * 0.5, dw, dh * 0.5, 2.5, 0.35)
	# --- the one lamp: a post at the outer edge with an arm toward the deck
	if d["lamp"]:
		var lt: float = d["lamp_t"]
		k.fbox(f, lt - 0.14, lt + 0.14, o1 - 0.75, o1 - 0.45, y, y + 4.6, k.SH_SLOT, true, false)
		k.fbox(f, lt - 0.1, lt + 0.1, o1 - 1.5, o1 - 0.45, y + 4.45, y + 4.65, k.SH_SLOT, true, true)
		k.bulb(k.w3(f, lt, o1 - 0.6, y + 4.2), 0.2)


## A straight member between (o, y) points a and c in the face's o-y plane, w wide along t (centred on
## tc) and h thick: a closed prism.
func _member(k, org: Vector3, U: Vector3, Wt: Vector3, tc: float, w: float, a: Vector2, c: Vector2, h: float) -> void:
	var ax := (c - a).normalized()
	var nn := Vector2(-ax.y, ax.x) * h * 0.5
	k.prism(org, U, Wt, [a - nn, c - nn, c + nn, a + nn], tc - w * 0.5, tc + w * 0.5, k.SH_PIER)


## A corbel profile (o, y): flat top under the deck, a concave cove down to the wall.
static func Foot_corbel(o0: float, ytop: float, depth: float, h: float) -> Array:
	var pts: Array = [Vector2(o0, ytop)]
	var segs := 12
	for j in segs + 1:
		var ang := PI * 0.5 * float(j) / float(segs)
		pts.append(Vector2(o0 + depth * cos(ang), ytop - h + h * (1.0 - sin(ang))))
	return pts


# =============================================================================================
# the walk's piers, recesses, band, slits, door (direction B, cleaned)
# =============================================================================================

func _pier(k, f: Dictionary, tp: float, back: float, ytop: float, p: Dictionary) -> void:
	k.pface = f
	var yb: float = ytop - k.DECK_T
	var gy: float = float(p.get("y0", k.gy))
	var on_ground: bool = gy <= float(k.gy) + 0.5
	var o1: float = k.o1(f)
	var lt: float = float(p.get("low_top", gy))
	var lf: float = float(p.get("low_front", o1 - 0.6))
	var shp: Callable = k.SH_PIER
	var hw := PIER_W * 0.5
	var segs: Array = [[gy, yb, o1 - 0.6]]
	if lt > gy + 1.0 and lt < yb - 1.0:
		segs = [[gy, lt, lf], [lt, yb, o1 - 0.6]]
	for sg in segs:
		k.fbox(f, tp - hw, tp + hw, back, sg[2], sg[0], sg[1], shp, sg[1] < yb - 0.1, not on_ground and sg[0] == gy)
	var ff: float = float(segs[0][2]) + 0.6
	var e_lo := gy
	if on_ground:
		k.fbox(f, tp - hw - 1.2, tp + hw + 1.2, back, ff + 0.6, gy, gy + FOOT_H, shp, true, false)
		k.fbox(f, tp - hw - 0.6, tp + hw + 0.6, back, ff, gy + FOOT_H, gy + FOOT_H + 14.0, shp, true, false)
		e_lo = gy + FOOT_H + 14.0
	var she: Callable = k.SH_EDGE
	for sg in segs:
		var e0: float = maxf(float(sg[0]), e_lo)
		if e0 >= float(sg[1]):
			continue
		var fo: float = float(sg[2])
		for s: float in [-1.0, 1.0]:
			var e := tp + s * hw
			k.fbox(f, minf(e, e - s * 0.5), maxf(e, e - s * 0.5), fo - 0.02, fo + 0.05, e0, sg[1], she, false, false)
	k.pface = null


func _corner_pier(k, f: Dictionary) -> void:
	var r: Array = f["rect"]
	var yb: float = k.WY - k.DECK_T
	var shp: Callable = k.SH_PIER
	k.box(r[0], r[1], k.gy, yb, r[2], r[3], shp, false, false)
	k.box(float(r[0]) - 1.2, float(r[1]) + 1.2, k.gy, k.gy + FOOT_H, float(r[2]) - 1.2, float(r[3]) + 1.2, shp, true, false)


func _sorted_piers(p: Dictionary) -> Array:
	var ps: Array = (p.get("piers", []) as Array).duplicate()
	ps.sort()
	return ps


func _recess(k, f: Dictionary, p: Dictionary) -> void:
	var wt: Array = k.walk_t(f)
	var t0: float = float(p.get("t0", wt[0] if not wt.is_empty() else f["t0"]))
	var t1: float = float(p.get("t1", wt[1] if not wt.is_empty() else f["t1"]))
	var rtop: float = float(p.get("top", k.L1 - 8.0))
	var ro: float = float(p.get("root", f["root"]))
	var edges: Array = [t0]
	for tp in _sorted_piers(p):
		edges.append(float(tp) - PIER_W * 0.5)
		edges.append(float(tp) + PIER_W * 0.5)
	edges.append(t1)
	for i in range(0, edges.size() - 1, 2):
		if float(edges[i + 1]) - float(edges[i]) > 1.0:
			k.fbox(f, edges[i], edges[i + 1], ro - 0.5, ro + 0.6, k.gy + FOOT_H, rtop, k.SH_RECESS, false, false)


func _band(k, f: Dictionary, p: Dictionary) -> void:
	var wt: Array = k.walk_t(f)
	var t0: float = float(p.get("t0", wt[0] if not wt.is_empty() else f["t0"]))
	var t1: float = float(p.get("t1", wt[1] if not wt.is_empty() else f["t1"]))
	var yt: float = p["y"]
	var back: float = float(p.get("back", f["back"]))
	var bf: float = float(p.get("front", k.o1(f) - 1.2))
	k.fbox(f, t0, t1, back, bf, yt - BAND_H, yt, k.SH_WALL)
	if not bool(p.get("arches", false)):
		return
	var ps := _sorted_piers(p)
	for i in ps.size() - 1:
		var a: float = float(ps[i]) + PIER_W * 0.5
		var c: float = float(ps[i + 1]) - PIER_W * 0.5
		var rr := minf((c - a) * 0.5, ARCH_MAX)
		for s: float in [-1.0, 1.0]:
			var e := a if s > 0.0 else c
			k.prism(k.w3(f, e, 0.0, 0.0), k.t3(f) * s, k.n3(f), k.cove(0.0, yt - BAND_H, rr, rr), back, bf - 0.4, k.SH_WALL)


## ONE clean tall dim slit (a glowing pane with at most three bars) in an optional shallow panel.
func _slits(k, f: Dictionary, p: Dictionary) -> void:
	var tc: float = p["t"]
	var y0: float = p["y0"]
	var y1: float = p["y1"]
	var ro: float = float(p.get("o", p.get("root", f["root"])))
	var hw: float = float(p.get("w", 1.6)) * 0.5
	var bars: int = clampi(int(p.get("bars", 2)), 0, 3)
	var panel := bool(p.get("panel", true))
	if k.in_keepout(f, tc - hw - 2.0, tc + hw + 2.0, y0 - 4.0, y1 + 4.0, "slits"):
		return
	var po := ro + 0.4
	if panel:
		k.fbox(f, tc - hw - 2.0, tc + hw + 2.0, ro - 0.5, ro + 1.2, y0 - 5.0, y1 + 5.0, k.SH_PIER)
		po = ro + 1.25
	# a dark reveal round the pane, then the pane (bars = transoms)
	k.fbox(f, tc - hw - 0.35, tc + hw + 0.35, po - 0.6, po - 0.02, y0 - 0.35, y1 + 0.35, k.SH_SLOT, false, false)
	k.pane(f, tc - hw, tc + hw, po, y0, y1, SLIT_LIT, float(p.get("inten", 0.55)), 1, bars + 1)
	k.halo(f, tc, po + 0.02, (y0 + y1) * 0.5, hw + 0.4, (y1 - y0) * 0.5, 2.5, 0.25)


## A lit service door in a giant stepped surround (three nested steps), an optional railed ledge.
func _door(k, f: Dictionary, p: Dictionary) -> void:
	var tc: float = p["t"]
	var y: float = p["y"]
	var o: float = p["o"]
	var hh: float = float(p.get("h", 24.0))
	var shp: Callable = k.SH_PIER
	for j in 3:
		var w := 2.2 + 1.8 * float(j)
		var top := y + hh * (0.45 + 0.27 * float(j))
		var oo := o + 1.2 - 0.4 * float(j)
		for s: float in [-1.0, 1.0]:
			k.fbox(f, minf(tc + s * (w - 1.0), tc + s * w), maxf(tc + s * (w - 1.0), tc + s * w), o - 0.5, oo, y, top, shp)
		k.fbox(f, tc - w, tc + w, o - 0.5, oo, top - 1.4, top, shp)
	k.pane(f, tc - 1.2, tc + 1.2, o + 0.05, y, y + 3.3, DOOR_LIT, 1.0, 2, 1)
	k.pane(f, tc - 1.2, tc + 1.2, o + 0.05, y + 4.0, y + hh * 0.45 - 2.4, Color(k.pal["LIT"]), 0.5, 1, 2)
	k.halo(f, tc, o + 0.1, y + 3.0, 1.4, 3.0, 4.0, 0.4)
	k.bulb(k.w3(f, tc, o + 1.0, y + 4.1), 0.22)
	if p.has("ledge"):
		var lg: Array = p["ledge"]
		var out: float = lg[2]
		# two stepped corbels under it
		for tt in [float(lg[0]) + 1.5, float(lg[1]) - 1.5]:
			k.prism(k.w3(f, tt - 0.8, o, 0.0), k.n3(f), k.t3(f), k.cove(0.0, y - 1.4, out - 0.3, out * 1.2), 0.0, 1.6, shp)
		# the ledge: its own outline (rails on the free edges); nothing leads to it yet: no floor
		var rect: Array = k.plan_rect(f, lg[0], lg[1], o, o + out)
		var host: Array = k.plan_rect(f, float(lg[0]) - 1.0, float(lg[1]) + 1.0, o - 1.5, o)
		k.outline(y, [rect], [], [], [host], bool(p.get("reach", false)), 1.4, [k.plan_rect(f, lg[0], lg[1], o - 0.5, o + out)], 1.4)


# =============================================================================================
# THE DEFAULT FOOT OF A PLAIN BOX (a generated tower)
# =============================================================================================

## A calm default foot spec for a plain box tower: tiers on the canyon faces, at most one further part
## (one dim slit in an arch's back, chosen by the seed), cheap (flat fogged tones, no light
## subdivision). rect: the box's plan in the host's local frame (x, d, width, depth); canyon: the
## faces on a canyon ("north", "south", "east", "west"); seed: any int; pal: the tower's palette
## (Foot.PAL keys; empty = the shared palette). Use: Foot.new().build(b, box_spec(...)).
static func box_spec(rect: Rect2, canyon: Array, sd: int, pal: Dictionary = {}, l1 := 0.0) -> Dictionary:
	var x0 := rect.position.x
	var x1 := rect.end.x
	var d0 := rect.position.y
	var d1 := rect.end.y
	var segs := {
		"north": [Vector2(x0, d1), Vector2(x1, d1)], "east": [Vector2(x1, d1), Vector2(x1, d0)],
		"south": [Vector2(x1, d0), Vector2(x0, d0)], "west": [Vector2(x0, d0), Vector2(x0, d1)],
	}
	var ring := ["north", "east", "south", "west"]
	var h := absi(hash(sd))
	var top1 := 110.0 + float(h % 31)              # 110..140
	var top2 := 130.0 + float((h >> 5) % 21)       # 130..150
	var spacing := 22.0 + float((h >> 10) % 7)     # 22..28 m between pier lines
	var faces: Array = []
	var slit_done := (h % 3) == 0                  # a third of the towers get no slit
	for i in ring.size():
		var side: String = ring[i]
		if not canyon.has(side):
			continue
		var sg: Array = segs[side]
		var L: float = (sg[0] as Vector2).distance_to(sg[1])
		var n := maxi(1, int(round(L / spacing)) - 1)
		var lines: Array = []
		for j in n:
			lines.append(L * float(j + 1) / float(n + 1))
		var nxt: String = ring[(i + 1) % 4]
		var tiers := {"kind": "trunk/tiers", "piers": lines, "top": l1 - 2.0, "heights": [top1, top2],
			"ext1": 6.0 + 2.5 + 9.0 if canyon.has(nxt) else 0.0, "segs": 6}
		var parts: Array = [tiers]
		if not slit_done and lines.size() >= 2:
			# one dim slit in the back of the first tier's middle bay
			var mid_i := lines.size() >> 1
			var tc := (float(lines[mid_i - 1]) + float(lines[mid_i])) * 0.5
			var yb := l1 - 2.0 - top1 + 12.0
			parts.append({"kind": "slits", "t": tc, "y0": yb + 10.0, "y1": yb + 58.0, "o": 0.3, "panel": false, "bars": 2, "inten": 0.5})
			slit_done = true
		faces.append({"name": side, "seg": sg, "parts": parts})
	var spec := {"name": "box foot %d" % sd, "cheap": true, "faces": faces}
	if not pal.is_empty():
		spec["pal"] = pal
	return spec
