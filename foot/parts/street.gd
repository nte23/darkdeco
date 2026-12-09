extends RefCounted
## PART FILE "street" of the foot kit (foot/foot.gd; the part interface is in its header): the walk's
## furniture at L2, direction B ARCADE STREET (the right-hand building of reference/concept.jpg).
## Types (part dict "kind": the alias or "street/<type>"; numbers in the face frame):
##   shop      {t, wall?, y?}       a lit shop front against the wall: window, door, sloped awning,
##                                  gooseneck lamp; a blocker in front of it
##   stair     {t, dir, wall?, y?}  a one-storey stair along the wall up to a landing with a lit door
##                                  in a stepped surround; landing floor, ramp and blockers
##   stub      {t, len}             a stub of an arched footbridge out from the walk's edge; its floor
##                                  joins the walk outline (rails and colliders follow), a gate at its end
##   overhang  {y, t0?, t1?, wall?} the heavy overhang above the walk, cut round the keep-outs
##   coves     {t: [..], r?, back?} coves under the deck either side of every pier (shrink before a
##                                  keep-out, skipped below HAUNCH_MIN)
##   sign      {t, y, o, text, h}   small lit capitals (KIT_BRIEF rule 6: letters at most 1.6 m)
## y defaults to the walk's level (k.WY, else L2).

const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const PIER_W := 5.0          ## the cove piers along t (as trunk.gd)
const HAUNCH_R := 7.0
const HAUNCH_MIN := 2.5
const OVER_T := 4.6          ## the overhang slab ...
const OVER_LIP := 1.4        ## ... its projecting upper lip
const OVER_IN := 1.6         ## the overhang stops this far inside the deck's edge
const STAIR_RISE := 3.6      ## the stair door's landing: one storey
const STAIR_STEPS := 11
const STAIR_RUN := 5.4
const STUB_HW := 2.2
const SHOP_LIT := Color("#e0a060")
const DOOR_LIT := Color("#eda44c")
const RAIL := Color("#0c1417")


func _y(k, p: Dictionary) -> float:
	return float(p.get("y", k.WY))


func _wall(f: Dictionary, p: Dictionary) -> float:
	return float(p.get("wall", f["wall"]))


func sources(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = []
	var y := _y(k, p)
	var wall := _wall(f, p)
	match String(p["type"]):
		"shop":
			var ts: float = p["t"]
			r.append(Light.area(k.w3(f, ts - 1.6, wall + 1.1, y + 2.45), k.n3(f), k.t3(f) * 3.0, Vector3(0, 1.55, 0), 1.15, 3.6))
			r.append(Light.area(k.w3(f, ts + 3.3, wall + 1.7, y + 5.0), (k.n3(f) * 0.5 + Vector3.DOWN).normalized(), k.t3(f) * 0.25, k.n3(f) * 0.25, 1.0, 3.0))
		"stair":
			var td: float = p["t"]
			r.append(Light.area(k.w3(f, td, wall + 0.1, y + STAIR_RISE + 1.5), k.n3(f), k.t3(f) * 1.15, Vector3(0, 1.5, 0), 1.1, 3.2))
	return r


func plan(k, f: Dictionary, p: Dictionary) -> void:
	if String(p["type"]) != "stub":
		return
	var tc: float = p["t"]
	var ln: float = p["len"]
	var o1: float = k.o1(f)
	k.add_floor(k.plan_rect(f, tc - STUB_HW, tc + STUB_HW, o1, o1 + ln))
	k.add_gate(k.plan_rect(f, tc - STUB_HW, tc + STUB_HW, o1 + ln, o1 + ln + 1.0))


func build(k, f: Dictionary, p: Dictionary):
	match String(p["type"]):
		"shop":
			_shop(k, f, float(p["t"]), _wall(f, p), _y(k, p))
		"stair":
			_stair(k, f, float(p["t"]), float(p.get("dir", 1.0)), _wall(f, p), _y(k, p))
		"stub":
			_stub(k, f, float(p["t"]), float(p["len"]), _y(k, p))
		"overhang":
			_overhang(k, f, p)
		"coves":
			_coves(k, f, p)
		"sign":
			_sign(k, f, p)
		_:
			k.note("street: unknown type %s" % p["type"])
	return null


## The lit shop front against the wall (window, door, awning, gooseneck lamp) and its blocker.
func _shop(k, f: Dictionary, ts: float, wall: float, y: float) -> void:
	var shw: Callable = k.SH_WALL
	var shp: Callable = k.SH_PIER
	k.fbox(f, ts - 6.2, ts + 6.2, wall - 0.5, wall + 0.6, y, y + 6.4, shp)
	k.fbox(f, ts - 5.0, ts + 1.8, wall + 0.6, wall + 1.05, y, y + 0.85, shw)            # the sill
	k.pane(f, ts - 4.6, ts + 1.4, wall + 1.07, y + 0.9, y + 4.0, SHOP_LIT, 1.0, 3, 1)
	k.pane(f, ts + 2.4, ts + 4.2, wall + 0.62, y, y + 3.0, Color(k.pal["LIT"]).darkened(0.35), 0.7, 1, 2)
	# the awning: a sloped slab over the window and the door
	var a0: Vector3 = k.w3(f, ts - 5.6, wall + 0.6, y + 5.0)
	var a1: Vector3 = k.w3(f, ts + 5.6, wall + 0.6, y + 5.0)
	var out: Vector3 = k.n3(f) * 2.6 + Vector3(0, -0.9, 0)
	var thick := Vector3(0, 0.3, 0)
	var sha: Callable = k.SH_AWNING
	var nn := out.cross(a1 - a0).normalized()
	if nn.y < 0.0:
		nn = -nn
	k.q(a0 + thick, a1 + thick, a1 + out + thick, a0 + out + thick, sha, nn)
	k.q(a0, a1, a1 + out, a0 + out, sha, -nn)
	k.q(a0 + out, a1 + out, a1 + out + thick, a0 + out + thick, sha, (out.normalized() + Vector3(0, -0.2, 0)).normalized())
	for s: float in [-1.0, 1.0]:
		var e := a0 if s < 0.0 else a1
		var T: Vector3 = k.t3(f) * s
		k.b.quad(e, e + out, e + out + thick, e + thick, sha, T)
	# the gooseneck lamp over the door
	var arm0: Vector3 = k.w3(f, ts + 3.3, wall + 0.6, y + 6.0)
	var bulb: Vector3 = k.w3(f, ts + 3.3, wall + 1.7, y + 5.25)
	k.b.beam(arm0, arm0 + k.n3(f) * 1.1 + Vector3(0, 0.15, 0), 0.12, 0.12, RAIL)
	k.b.beam(arm0 + k.n3(f) * 1.1 + Vector3(0, 0.15, 0), bulb + Vector3(0, 0.25, 0), 0.12, 0.12, RAIL)
	k.bulb(bulb, 0.22)
	k.halo(f, ts - 1.6, wall + 0.62, y + 2.6, 3.6, 2.0, 4.0, 0.45)
	k.wall_f(f, ts - 6.2, ts + 6.2, wall - 0.5, wall + 1.1, y, 6.0)


## A one-storey stair along the wall up to a landing with a lit door in a stepped surround.
func _stair(k, f: Dictionary, td: float, dir: float, wall: float, y: float) -> void:
	var shw: Callable = k.SH_WALL
	var shp: Callable = k.SH_PIER
	var yl := y + STAIR_RISE
	k.fbox(f, td - 3.0, td + 3.0, wall - 0.5, wall + 3.4, y, yl, shp)
	for i in STAIR_STEPS:
		var ya := y + STAIR_RISE * float(i + 1) / float(STAIR_STEPS + 1)
		var ta := td + dir * (3.0 + STAIR_RUN * float(STAIR_STEPS - i - 1) / float(STAIR_STEPS))
		var tb := td + dir * (3.0 + STAIR_RUN * float(STAIR_STEPS - i) / float(STAIR_STEPS))
		k.fbox(f, minf(ta, tb), maxf(ta, tb), wall - 0.5, wall + 2.2, y, ya, shw)
	k.pane(f, td - 1.15, td + 1.15, wall + 0.08, yl, yl + 3.1, DOOR_LIT, 1.0, 2, 1)
	for j in 2:
		var w := 2.2 + 1.3 * j
		var hgt := 4.4 + 3.2 * j
		var oo := wall + 0.06 - 0.03 * j
		for s: float in [-1.0, 1.0]:
			k.fbox(f, minf(td + s * (w - 0.8), td + s * w), maxf(td + s * (w - 0.8), td + s * w), wall - 0.4, oo + 0.6 - 0.25 * j, yl, yl + hgt, shp)
		k.fbox(f, td - w, td + w, wall - 0.4, oo + 0.6 - 0.25 * j, yl + hgt - 0.9, yl + hgt, shp)
	k.bulb(k.w3(f, td + 2.9, wall + 0.6, yl + 3.6), 0.2)
	k.halo(f, td, wall + 0.7, yl + 1.8, 1.4, 1.6, 3.2, 0.4)
	var t_lo := td + dir * (3.0 + STAIR_RUN)
	k.rail(k.w3(f, td - dir * 3.0, wall + 3.3, yl), k.w3(f, td + dir * 3.0, wall + 3.3, yl))
	k.rail(k.w3(f, td + dir * 3.0, wall + 2.1, yl), k.w3(f, t_lo, wall + 2.1, y), false, true)
	k.rail(k.w3(f, td - dir * 3.0, wall, yl), k.w3(f, td - dir * 3.0, wall + 3.3, yl))
	# colliders: the landing, the ramp, the landing's rails, the stair's open side
	k.floor_f(f, td - 3.0, td + 3.0, wall - 0.5, wall + 3.4, yl)
	k.ramp(k.w3(f, td + dir * (3.0 + STAIR_RUN), wall + 1.1, y), k.w3(f, td + dir * 3.0, wall + 1.1, yl), 2.2, 0.5)
	k.wall_f(f, td - 3.0, td + 3.0, wall + 3.3, wall + 3.5, yl)
	k.wall_f(f, td - 3.0 - 0.2 if dir > 0 else td + 3.0, td - 3.0 if dir > 0 else td + 3.2, wall - 0.5, wall + 3.4, yl)
	k.wall_f(f, td - 3.0, td + 3.0, wall - 1.5, wall - 0.3, yl, 4.0)
	var ta2 := td + dir * 3.0
	var tb2 := td + dir * (3.0 + STAIR_RUN)
	k.wall_f(f, minf(ta2, tb2), maxf(ta2, tb2), wall + 2.2, wall + 2.4, y, STAIR_RISE + 1.1)


## The stub's half arch under its floor (the floor, rails, gate and colliders come from the outline).
func _stub(k, f: Dictionary, tc: float, ln: float, y: float) -> void:
	var yb: float = y - k.DECK_T
	var o1: float = k.o1(f)
	k.prism(k.w3(f, tc, o1 - 0.6, 0.0), k.n3(f), k.t3(f), k.cove(0.0, yb, ln + 0.6, (ln + 0.6) * 1.15, 10), -2.0, 2.0, k.SH_WALL)


## The overhang above the walk, cut into runs round the keep-outs.
func _overhang(k, f: Dictionary, p: Dictionary) -> void:
	var wt: Array = k.walk_t(f)
	var t0: float = float(p.get("t0", wt[0] if not wt.is_empty() else f["t0"]))
	var t1: float = float(p.get("t1", wt[1] if not wt.is_empty() else f["t1"]))
	var yo: float = p["y"]
	var wall := _wall(f, p)
	var o1: float = k.o1(f)
	for run in k.runs(f, t0, t1, yo - 0.5, yo + OVER_T + 0.5, "overhang"):
		k.fbox(f, run[0], run[1], wall - 0.8, o1 - OVER_IN - 1.0, yo, yo + OVER_T - OVER_LIP, k.SH_WALL)
		k.fbox(f, run[0], run[1], wall - 0.8, o1 - OVER_IN, yo + OVER_T - OVER_LIP, yo + OVER_T, k.SH_WALL)


## Coves under the deck either side of every pier (shortened before a keep-out).
func _coves(k, f: Dictionary, p: Dictionary) -> void:
	var wt: Array = k.walk_t(f)
	var t0: float = float(wt[0]) if not wt.is_empty() else float(f["t0"])
	var t1: float = float(wt[1]) if not wt.is_empty() else float(f["t1"])
	var yb: float = _y(k, p) - k.DECK_T
	var back: float = float(p.get("back", f["back"]))
	var o1: float = k.o1(f)
	var r0: float = float(p.get("r", HAUNCH_R))
	for tp in p.get("t", []):
		for s: float in [-1.0, 1.0]:
			var e: float = float(tp) + s * PIER_W * 0.5
			var r := r0
			while r >= HAUNCH_MIN and k.in_keepout(f, minf(e, e + s * r), maxf(e, e + s * r), yb - r, yb):
				r -= 0.5
			if r < r0 - 0.01:
				if r < HAUNCH_MIN:
					k.report_skip("cove %s t%.0f" % [f["name"], e])
				else:
					k.report_clip("cove %s t%.0f r%.1f" % [f["name"], e, r])
			if r < HAUNCH_MIN or (s < 0.0 and e + s * r < t0 - 0.1) or (s > 0.0 and e + s * r > t1 + 0.1):
				continue
			k.prism(k.w3(f, e, 0.0, 0.0), k.t3(f) * s, k.n3(f), k.cove(0.0, yb, r, r * 0.9), back, o1 - 0.6, k.SH_PIER)


func _sign(k, f: Dictionary, p: Dictionary) -> void:
	var h := minf(float(p.get("h", 1.6)), 1.6)
	if float(p.get("h", 1.6)) > 1.6:
		k.note("sign %s: letters capped at 1.6 m (KIT_BRIEF rule 6)" % String(p["text"]))
	var pt: Vector3 = k.w3(f, float(p["t"]), float(p["o"]), float(p["y"]))
	k.b.view_origin = pt + k.n3(f) * 1000.0
	Letters.emit(k.b, String(p["text"]), pt, k.n3(f), h, Color(k.pal["LIT_HOT"]), {"depth": 0.2, "side": Color(k.pal["LIT"]).darkened(0.4)})
	k.halo(f, float(p["t"]), float(p["o"]) - 0.02, float(p["y"]) + h * 0.5, Letters.width(String(p["text"]), h) * 0.5, h * 0.5, 1.6, 0.25)
