extends RefCounted
## PART FILE "street" of the foot kit (foot/foot.gd; the part interface is in its header): what stands
## on and over the L2 walk, refined from direction B ARCADE STREET (footB/c4_on_walk.png).
## Kinds: "street/<type>" (or the core's aliases shop, stair, stub, overhang, coves, sign).
## Every number is in the face frame (t along, o out, y world height); y defaults to the walk (k.WY).
##
## shop     a lit shop front: one clean pane with a few bars, a dimmer door, a sloped awning carried on
##          two brackets, a gooseneck lamp, a small fascia name; warm light on the deck and soffit.
##          {t, wall? (f.wall), y?, w 6.0 (pane width), h 3.1 (pane height), bars 3, door true,
##           awning true (false under a canopy), lamp true, name "" (fascia text), name_h 0.8
##           (capped at 1.6), reach 1.9 (the pane light's reach), ep 1.0 (its spread: higher = less
##           light thrown sideways, for a shop beside a housing or pier), glow 1.0, figures 0 (1..3 rig
##           figures in its light, added to the spec's "figures")}
## stair    a one-storey stair along the wall to a landing with a lit door in a stepped surround.
##          {t, dir 1 (the side the stair runs to), wall?, y?, reach 2.4, figures 0}
## lamps    lamp posts along a walk face: a post at the rail, a small lantern, a small halo, light
##          painted on the floor under it. THE 30 M RULE: with "every" the part fills
##          every stretch of the face's walk that has no light on its floor (shops, stair doors,
##          trunk doors at the walk, lifts, explicit lamps) so no dark stretch is longer than
##          "every" (default 28, under the kit's 30 m); the [foot] line notes the longest dark
##          stretch. Put ONE "lamps" part on every walk face.
##          {every 28.0, t [] (explicit lamp t's, added to the auto ones), auto true, h 3.6,
##           o? (o1 - 0.55: inside the rail), side "rail" | "wall", reach 1.9, avoid [[t0, t1]]}
## canopy   the cover: a flat gallery roof about one storey above the deck, on coves at the host's
##          pier lines, with a thin fascia; it leaves out stair doors, lifts, shops with their own
##          awning, bridges' arches, keep-outs and any "skip" stretch (in front of lit windows).
##          {t0?, t1? (the walk), y? (WY + 4.8), out? (o1 - 1.0: its front edge), th 0.45 (slab),
##           fascia 0.7, piers [] (cove lines; default every 8 m), cove 1.8, skip [[t0, t1], ..]}
##          on a corner face (walk corners' parts): covers the corner rect (joins both faces' runs)
## paving   thin lighter joints across the dark walk (never a bright top face). {every 2.4, w 0.06}
## bridge   a footbridge at the walk's level from the walk's outer edge across a canyon (20-35 m):
##          a thin deck band on ONE flat arch, rails on both sides joined to the walk's rails, an
##          opening in the walk's rail exactly the bridge's width, floor and rail blockers through
##          the core's outline, at most one lamp.
##          {t, len 28.0 (from the walk's edge; or "to": Vector2 plan point: len = its o - o1),
##           w 3.4 (clear width between rails), deck 0.7, band 0.9 (side bands below the floor),
##           spring 4.2 (the arch's springing below the floor at both ends), end "open" | "gate" |
##           "join", lamp true (one, at mid span on the -t side), land? {w, d, pier true} a small
##           railed landing at the far end (a stand-in for the far side, e.g. on the bench)}
## stub     (B's) a stub of an arched footbridge with a gate at its end. {t, len}
## overhang (B's) the heavy overhang slab above the walk. {y, t0?, t1?, wall?}  Prefer canopy: at
##          21 m up B's overhang read as a cornice.
## coves    coves under the deck either side of every pier. {t: [..], r?, back?}
## sign     small lit capitals. {t, y, o, text, h (<= 1.6)}
##
## Figures: Street.figures_at(face_name, f_o, t, y, n, side) -> rows for the spec's "figures" (a
## static helper), or "figures": n on a shop / stair (the part adds them itself).
## Cheap mode (k.cheap): no paving, no figures; everything else is drawn in flat tones by the core.

const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const PIER_W := 5.0          ## the cove piers along t (as trunk.gd)
const HAUNCH_R := 7.0
const HAUNCH_MIN := 2.5
const OVER_T := 4.6
const OVER_LIP := 1.4
const OVER_IN := 1.6
const STAIR_RISE := 3.6      ## the stair door's landing: one storey
const STAIR_STEPS := 11
const STAIR_RUN := 5.4
const STUB_HW := 2.2
const SHOP_LIT := Color("#e0a060")
const DOOR_LIT := Color("#eda44c")
const RAIL := Color("#0c1417")
const LANTERN := Color("#1a1410")
const LANTERN_LIT := Color("#f0b46e")   ## the lantern cell: warm, not the hottest (no dot rows from afar)
const LIFT_HW := 6.0         ## a lift housing's half width (+ a margin) for the canopy and lamps
const STAIR_HW := 4.4        ## a stair door's surround half width for the canopy
const STEP := 0.5            ## = the core's outline step (the rail opening snaps to it)


func _y(k, p: Dictionary) -> float:
	return float(p.get("y", k.WY))


func _wall(f: Dictionary, p: Dictionary) -> float:
	return float(p.get("wall", f["wall"]))


func _type(p) -> String:
	if not (p is Dictionary):
		return ""
	var kind := String(p.get("kind", ""))
	if kind.contains("/"):
		return kind.get_slice("/", 1)
	return kind


# =============================================================================================
# sources
# =============================================================================================

func sources(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = []
	var y := _y(k, p)
	var wall := _wall(f, p)
	match String(p["type"]):
		"shop":
			if _shop_out(k, f, p, ""):
				return r
			var g := _shop_geo(f, p, wall)
			var pw: float = g["p1"] - g["p0"]
			var ph: float = float(p.get("h", 3.1))
			var gl: float = float(p.get("glow", 1.0))
			# ep 1.0: the pane throws its light out of its front, little sideways (a housing or pier beside
			# the shop stays slate beyond a metre or two)
			# "side" (the core's side cut): beyond the pane's ends along the face the light dies within
			# 1.2 m, so a housing, pier or jamb beside the shop stays slate (fix round 2)
			var ps := Light.area(k.w3(f, (g["p0"] + g["p1"]) * 0.5, wall + 1.12, y + 0.9 + ph * 0.5), k.n3(f), k.t3(f) * pw * 0.5,
				Vector3(0, ph * 0.5, 0), 0.95 * gl, float(p.get("reach", 1.9)), Vector2.ZERO, float(p.get("ep", 1.0)))
			ps["side"] = float(p.get("side", 1.2))
			r.append(ps)
			if bool(p.get("lamp", true)):
				r.append(Light.area(k.w3(f, g["d0"] + 0.9, wall + 1.7, y + 5.0), (k.n3(f) * 0.4 + Vector3.DOWN).normalized(),
					k.t3(f) * 0.2, k.n3(f) * 0.2, 0.7 * gl, 1.8))
		"stair":
			var td: float = p["t"]
			r.append(Light.area(k.w3(f, td, wall + 0.1, y + STAIR_RISE + 1.5), k.n3(f), k.t3(f) * 1.15, Vector3(0, 1.5, 0), 1.0,
				float(p.get("reach", 2.4))))
		"lamps":
			for t: float in _lamp_ts(k, f, p):
				var lp := _lamp_pos(k, f, p, t)
				r.append(Light.area(lp - Vector3(0, 0.3, 0), Vector3.DOWN, k.t3(f) * 0.18, k.n3(f) * 0.18, 1.0,
					float(p.get("reach", 1.9)), Vector2.ZERO, 0.35))
		"bridge":
			if bool(p.get("lamp", true)):
				var bg := _bridge_geo(k, f, p)
				var lp: Vector3 = k.w3(f, bg["ta"] + 0.35, (bg["o0"] + bg["o1"]) * 0.5, y + 3.3)
				r.append(Light.area(lp, Vector3.DOWN, k.t3(f) * 0.15, k.n3(f) * 0.15, 0.9, 1.7, Vector2.ZERO, 0.35))
	return r


# =============================================================================================
# plan (walk outline pieces)
# =============================================================================================

func plan(k, f: Dictionary, p: Dictionary) -> void:
	match String(p["type"]):
		"stub":
			var tc: float = p["t"]
			var ln: float = p["len"]
			var o1: float = k.o1(f)
			k.add_floor(k.plan_rect(f, tc - STUB_HW, tc + STUB_HW, o1, o1 + ln))
			k.add_gate(k.plan_rect(f, tc - STUB_HW, tc + STUB_HW, o1 + ln, o1 + ln + 1.0))
		"bridge":
			# only the opening in the walk's rail: the bridge draws its own (thin) outline in build()
			var g := _bridge_geo(k, f, p)
			k.add_open(k.plan_rect(f, g["ta"], g["tb"], g["o0"], g["o0"] + 1.0))


# =============================================================================================
# build
# =============================================================================================

func build(k, f: Dictionary, p: Dictionary):
	match String(p["type"]):
		"shop":
			if not _shop_out(k, f, p, "shop"):
				_shop(k, f, p)
		"stair":
			_stair(k, f, p)
		"lamps":
			return _lamps(k, f, p)
		"canopy":
			_canopy(k, f, p)
		"paving":
			_paving(k, f, p)
		"bridge":
			_bridge(k, f, p)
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


# =============================================================================================
# the shop
# =============================================================================================

## A shop whose surround would stand on a host keep-out (a great window, a dock bay) is skipped,
## light and all; the skip is reported in the [foot] line (who != "").
func _shop_out(k, f: Dictionary, p: Dictionary, who: String) -> bool:
	var g := _shop_geo(f, p, _wall(f, p))
	var y := _y(k, p)
	return k.in_keepout(f, float(g["s0"]), float(g["s1"]), y, y + float(p.get("h", 3.1)) + 2.6, who)


## t ranges of a shop: pane p0..p1, door d0..d1, surround s0..s1.
func _shop_geo(_f: Dictionary, p: Dictionary, _wall_o: float) -> Dictionary:
	var ts: float = p["t"]
	var w: float = float(p.get("w", 6.0))
	var door := bool(p.get("door", true))
	var p0 := ts - w * 0.5 - (1.3 if door else 0.0)
	var p1 := p0 + w
	var d0 := p1 + 0.8
	var d1 := d0 + 1.8
	var s1 := (d1 if door else p1) + 1.0
	return {"p0": p0, "p1": p1, "d0": d0, "d1": d1, "s0": p0 - 1.0, "s1": s1}


func _shop(k, f: Dictionary, p: Dictionary) -> void:
	var wall := _wall(f, p)
	var y := _y(k, p)
	var g := _shop_geo(f, p, wall)
	var ph: float = float(p.get("h", 3.1))
	var shw: Callable = k.SH_WALL
	var shp: Callable = k.SH_PIER
	var s0: float = g["s0"]
	var s1: float = g["s1"]
	var p0: float = g["p0"]
	var p1: float = g["p1"]
	var top := y + ph + 2.6
	# the surround: a shallow pier-stone frame that the light falls on
	k.fbox(f, s0, s1, wall - 0.5, wall + 0.6, y, top, shp)
	k.fbox(f, p0 - 0.3, p1 + 0.3, wall + 0.6, wall + 1.05, y, y + 0.85, shw)          # the sill
	k.pane(f, p0, p1, wall + 1.07, y + 0.9, y + 0.9 + ph, SHOP_LIT, 1.0, int(p.get("bars", 3)), 1)
	if bool(p.get("door", true)):
		k.pane(f, g["d0"], g["d1"], wall + 0.62, y, y + 2.9, Color(k.pal["LIT"]).darkened(0.35), 0.7, 1, 2)
	var ya := y + ph + 1.75                                                              # the awning's root
	if bool(p.get("awning", true)):
		var a0: Vector3 = k.w3(f, s0 + 0.4, wall + 0.6, ya)
		var a1: Vector3 = k.w3(f, s1 - 0.4, wall + 0.6, ya)
		var out: Vector3 = k.n3(f) * 2.4 + Vector3(0, -0.7, 0)
		var thick := Vector3(0, 0.28, 0)
		var sha: Callable = k.SH_AWNING
		var nn := out.cross(a1 - a0).normalized()
		if nn.y < 0.0:
			nn = -nn
		k.q(a0 + thick, a1 + thick, a1 + out + thick, a0 + out + thick, sha, nn)
		k.q(a0, a1, a1 + out, a0 + out, sha, -nn)
		k.q(a0 + out, a1 + out, a1 + out + thick, a0 + out + thick, sha, (out.normalized() + Vector3(0, -0.2, 0)).normalized())
		for s: float in [-1.0, 1.0]:
			var e := a0 if s < 0.0 else a1
			k.b.quad(e, e + out, e + out + thick, e + thick, sha, k.t3(f) * s)
		# carried: two brackets from the surround up to the awning's outer edge
		for tb: float in [s0 + 1.0, s1 - 1.0]:
			var w0: Vector3 = k.w3(f, tb, wall + 0.6, ya - 1.5)
			var w1: Vector3 = k.w3(f, tb, wall + 0.6 + 2.1, ya - 0.62)
			k.b.beam(w0, w1, 0.14, 0.14, RAIL)
	# the gooseneck lamp over the door
	if bool(p.get("lamp", true)):
		var tl: float = float(g["d0"]) + 0.9
		var arm0: Vector3 = k.w3(f, tl, wall + 0.6, y + 5.7)
		var bulb: Vector3 = k.w3(f, tl, wall + 1.7, y + 5.05)
		k.b.beam(arm0, arm0 + k.n3(f) * 1.1 + Vector3(0, 0.15, 0), 0.1, 0.1, RAIL)
		k.b.beam(arm0 + k.n3(f) * 1.1 + Vector3(0, 0.15, 0), bulb + Vector3(0, 0.22, 0), 0.1, 0.1, RAIL)
		k.bulb(bulb, 0.16)
	# the fascia name: small capitals on the surround above the awning
	var nm := String(p.get("name", ""))
	if nm != "":
		var hh := minf(float(p.get("name_h", 0.8)), 1.6)
		if float(p.get("name_h", 0.8)) > 1.6:
			k.note("shop %s: letters capped at 1.6 m (KIT_BRIEF rule 6)" % nm)
		var pt: Vector3 = k.w3(f, (s0 + s1) * 0.5, wall + 0.62, ya + 0.45)
		Letters.emit(k.b, nm, pt, k.n3(f), hh, Color(k.pal["LIT_HOT"]), {"depth": 0.08, "side": Color(k.pal["LIT"]).darkened(0.4)})
	k.wall_f(f, s0, s1, wall - 0.5, wall + 1.1, y, 6.0)
	if k.cheap:
		_floor_glow(k, f, (p0 + p1) * 0.5, wall + 2.6, y, (p1 - p0) * 0.5 + 1.5, 1.9, 0.45)
	_add_figures(k, f, p, (p0 + p1) * 0.5, wall)


## Cheap mode only (no light subdivision there): a soft additive patch of light on the floor,
## hot at (t, o), fading to nothing at +-ht along the face and +-ho out of it.
func _floor_glow(k, f: Dictionary, t: float, o: float, y: float, ht: float, ho: float, inten: float) -> void:
	var c: Vector3 = k.w3(f, t, o, y + 0.04)
	var T: Vector3 = k.t3(f) * ht
	var N: Vector3 = k.n3(f) * ho
	var hot := Color(k.GLOW.r, k.GLOW.g, k.GLOW.b, 0.5)
	var mid := Color(k.GLOW.r, k.GLOW.g, k.GLOW.b, 0.14)
	var cold := Color(k.GLOW.r, k.GLOW.g, k.GLOW.b, 0.0)
	k.b.view_origin = c + Vector3(0, 1000, 0)
	var n := 10
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var e0: Vector3 = T * cos(a0) + N * sin(a0)
		var e1: Vector3 = T * cos(a1) + N * sin(a1)
		k.b.glow_poly(PackedVector3Array([c, c + e0 * 0.4, c + e1 * 0.4]), [hot, mid, mid], inten, 1.0)
		k.b.glow_poly(PackedVector3Array([c + e0 * 0.4, c + e0, c + e1, c + e1 * 0.4]), [mid, cold, cold, mid], inten, 1.0)


# =============================================================================================
# the stair door
# =============================================================================================

func _stair(k, f: Dictionary, p: Dictionary) -> void:
	var td: float = p["t"]
	var dir: float = float(p.get("dir", 1.0))
	var wall := _wall(f, p)
	var y := _y(k, p)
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
	k.bulb(k.w3(f, td + 2.9, wall + 0.6, yl + 3.6), 0.16)
	k.halo(f, td, wall + 0.7, yl + 1.6, 1.2, 1.6, 1.2, 0.22)
	var t_lo := td + dir * (3.0 + STAIR_RUN)
	k.rail(k.w3(f, td - dir * 3.0, wall + 3.3, yl), k.w3(f, td + dir * 3.0, wall + 3.3, yl))
	k.rail(k.w3(f, td + dir * 3.0, wall + 2.1, yl), k.w3(f, t_lo, wall + 2.1, y), false, true)
	k.rail(k.w3(f, td - dir * 3.0, wall, yl), k.w3(f, td - dir * 3.0, wall + 3.3, yl))
	k.floor_f(f, td - 3.0, td + 3.0, wall - 0.5, wall + 3.4, yl)
	k.ramp(k.w3(f, td + dir * (3.0 + STAIR_RUN), wall + 1.1, y), k.w3(f, td + dir * 3.0, wall + 1.1, yl), 2.2, 0.5)
	k.wall_f(f, td - 3.0, td + 3.0, wall + 3.3, wall + 3.5, yl)
	k.wall_f(f, td - 3.0 - 0.2 if dir > 0 else td + 3.0, td - 3.0 if dir > 0 else td + 3.2, wall - 0.5, wall + 3.4, yl)
	k.wall_f(f, td - 3.0, td + 3.0, wall - 1.5, wall - 0.3, yl, 4.0)
	var ta2 := td + dir * 3.0
	var tb2 := td + dir * (3.0 + STAIR_RUN)
	k.wall_f(f, minf(ta2, tb2), maxf(ta2, tb2), wall + 2.2, wall + 2.4, y, STAIR_RISE + 1.1)
	_add_figures(k, f, p, td + dir * 4.5, wall + 1.0)


# =============================================================================================
# lamps and the 30 m rule
# =============================================================================================

## The t's of the face's lit things at the walk (what already puts light on its floor).
func _lit_ts(k, f: Dictionary) -> Array:
	var r: Array = []
	for q in f.get("parts", []):
		var ty := _type(q)
		match ty:
			"shop", "stair":
				r.append(float(q["t"]))
			"lift":
				if float(q.get("y0", 1e9)) <= k.WY and float(q.get("top", -1e9)) >= k.WY:
					r.append(float(q["t"]))
			"door":
				if absf(float(q.get("y", -1e9)) - k.WY) < 1.0:
					r.append(float(q["t"]))
	return r


## The t's of the HOST's own sources (spec "sources": its lit windows) that light this face's walk:
## facing out of the face, within 12 m of the walk's level and 6 m of the walk's inner edge. They
## count for the dark-stretch check only (lamp placement is the part's own).
func _host_lit_ts(k, f: Dictionary) -> Array:
	var r: Array = []
	var fr: Dictionary = f
	var at: Vector2 = fr["at"]
	var dir: Vector2 = fr["dir"]
	var nn: Vector2 = fr["n"]
	for s0 in k.S.get("sources", []):
		var s: Dictionary = s0
		var c: Vector3 = s["c"]
		var sn: Vector3 = s["n"]
		if Vector2(sn.x, -sn.z).dot(nn) < 0.7 or absf(c.y - k.WY) > 12.0:
			continue
		var q := Vector2(c.x, -c.z) - at
		if absf(q.dot(nn) - float(f["o"])) > 6.0:
			continue
		var tc := q.dot(dir)
		var hu := (s["u"] as Vector3).length()
		r.append(tc - hu)
		r.append(tc)
		r.append(tc + hu)
	return r


## Spans the lamps must keep clear of (bridge mouths, lift fronts, stair runs, shop fronts).
func _busy(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = (p.get("avoid", []) as Array).duplicate()
	for q in f.get("parts", []):
		match _type(q):
			"bridge":
				var g := _bridge_geo(k, f, q)
				r.append([float(g["ta"]) - 1.5, float(g["tb"]) + 1.5])
			"stub":
				r.append([float(q["t"]) - STUB_HW - 1.5, float(q["t"]) + STUB_HW + 1.5])
			"lift":
				r.append([float(q["t"]) - LIFT_HW, float(q["t"]) + LIFT_HW])
	return r


func _lamp_ts(k, f: Dictionary, p: Dictionary) -> Array:
	var out: Array = []
	for t in p.get("t", []):
		out.append(float(t))
	var wt: Array = k.walk_t(f)
	if not bool(p.get("auto", true)) or wt.is_empty():
		return out
	var every: float = float(p.get("every", 28.0))
	var t0: float = minf(float(wt[0]), float(wt[1]))
	var t1: float = maxf(float(wt[0]), float(wt[1]))
	var lit: Array = _lit_ts(k, f) + out
	lit.sort()
	# the walk's ends count as half a stretch: a lamp within every / 2 of each end
	var pts: Array = [t0 - every * 0.5]
	for t in lit:
		if float(t) > t0 - 1.0 and float(t) < t1 + 1.0:
			pts.append(float(t))
	pts.append(t1 + every * 0.5)
	var busy := _busy(k, f, p)
	for i in pts.size() - 1:
		var a: float = pts[i]
		var c: float = pts[i + 1]
		var n := int(ceilf((c - a) / every - 1e-3)) - 1
		for j in n:
			var t := a + (c - a) * float(j + 1) / float(n + 1)
			t = clampf(t, t0 + 2.0, t1 - 2.0)
			for bz in busy:
				if t > float(bz[0]) and t < float(bz[1]):
					t = float(bz[0]) if t - float(bz[0]) < float(bz[1]) - t else float(bz[1])
			out.append(t)
	return out


## [the post's o, the arm (o step to the lantern)] of a lamps part.
func _lamp_o(k, f: Dictionary, p: Dictionary) -> Array:
	if String(p.get("side", "rail")) == "wall":
		return [float(f["wall"]) + 0.3, 0.6]
	return [float(p.get("o", k.o1(f) - 0.55)), -0.75]


## The lantern's glowing cell (the source sits just under it).
func _lamp_pos(k, f: Dictionary, p: Dictionary, t: float) -> Vector3:
	var oa := _lamp_o(k, f, p)
	return k.w3(f, t, float(oa[0]) + float(oa[1]), _y(k, p) + float(p.get("h", 3.6)))


func _lamps(k, f: Dictionary, p: Dictionary):
	var ts := _lamp_ts(k, f, p)
	var y := _y(k, p)
	var h: float = float(p.get("h", 3.6))
	var oa := _lamp_o(k, f, p)
	var o: float = oa[0]
	var arm: float = oa[1]
	for t: float in ts:
		var base: Vector3 = k.w3(f, t, o, y)
		k.b.box(base - Vector3(0.18, 0.0, 0.18), base + Vector3(0.18, 0.35, 0.18), RAIL)
		k.b.box(base - Vector3(0.06, 0.0, 0.06), base + Vector3(0.06, h, 0.06), RAIL)
		var head: Vector3 = base + Vector3(0, h, 0)
		var lan: Vector3 = head + k.n3(f) * arm
		k.b.beam(head, lan, 0.07, 0.07, RAIL)
		# the lantern: a small dark hood over a glowing cell
		k.b.box(lan - Vector3(0.2, 0.12, 0.2) + Vector3(0, -0.02, 0), lan + Vector3(0.2, 0.1, 0.2), LANTERN)
		k.b.box(lan + Vector3(-0.09, -0.46, -0.09), lan + Vector3(0.09, -0.12, 0.09), LANTERN_LIT)
		if not k.cheap:
			k.b.view_origin = lan + Vector3(0, 0, 1000)
			k.b.glow(lan + Vector3(0, -0.3, 0), 0.6, k.GLOW, 0.4, 2.4, 1.0)
		else:
			_floor_glow(k, f, t, o + arm * 0.6, y, 4.0, 2.6, 0.3)
		k.wall_f(f, t - 0.25, t + 0.25, o - 0.25, o + 0.25, y, h)
	# the rule's check: the longest stretch of the walk without light on its floor
	var wt: Array = k.walk_t(f)
	if wt.is_empty():
		return null
	var all: Array = _lit_ts(k, f) + ts + _host_lit_ts(k, f)
	all.sort()
	var t0: float = minf(float(wt[0]), float(wt[1]))
	var t1: float = maxf(float(wt[0]), float(wt[1]))
	var last := t0
	var gap := 0.0
	for t in all:
		gap = maxf(gap, float(t) - last)
		last = float(t)
	gap = maxf(gap, t1 - last)
	return {"note": "lamps %s: %d (longest dark stretch %.0f m)" % [f["name"], ts.size(), gap]}


# =============================================================================================
# the cover (canopy / gallery roof)
# =============================================================================================

## t spans the canopy leaves out on face f.
func _canopy_gaps(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = (p.get("skip", []) as Array).duplicate()
	for q in f.get("parts", []):
		match _type(q):
			"stair":
				var td := float(q["t"])
				r.append([td - STAIR_HW, td + STAIR_HW])
			"lift":
				r.append([float(q["t"]) - LIFT_HW, float(q["t"]) + LIFT_HW])
			"shop":
				if bool(q.get("awning", true)):
					var g := _shop_geo(f, q, _wall(f, q))
					r.append([float(g["s0"]) - 0.5, float(g["s1"]) + 0.5])
	return r


func _canopy(k, f: Dictionary, p: Dictionary) -> void:
	var y := float(p.get("y", k.WY + 4.8))
	var th := float(p.get("th", 0.45))
	var fh := float(p.get("fascia", 0.7))
	var sh: Callable = k.SH_AWNING
	if f.get("corner", false):
		var r: Array = f["rect"]
		k.box(float(r[0]), float(r[1]), y, y + th, float(r[2]), float(r[3]), sh)
		return
	var wall: float = f["wall"]
	var out := float(p.get("out", k.o1(f) - 1.0))
	var wt: Array = k.walk_t(f)
	var t0 := float(p.get("t0", wt[0] if not wt.is_empty() else f["t0"]))
	var t1 := float(p.get("t1", wt[1] if not wt.is_empty() else f["t1"]))
	if t1 < t0:
		var tt := t0
		t0 = t1
		t1 = tt
	var gaps := _canopy_gaps(k, f, p)
	for kr in f.get("keepout", []):
		var rr: Rect2 = kr
		if y + th > rr.position.y and y - 2.0 < rr.end.y:
			gaps.append([rr.position.x, rr.end.x])
	var runs: Array = k.minus(t0, t1, gaps)
	var piers: Array = p.get("piers", [])
	if piers.is_empty():
		var t := t0 + 4.0
		while t < t1 - 2.0:
			piers.append(t)
			t += 8.0
	var cv := float(p.get("cove", 1.8))
	for run in runs:
		var a: float = run[0]
		var c: float = run[1]
		if c - a < 3.0:
			continue
		# the slab, then a thin fascia at its front (a step down, dark)
		k.fbox(f, a, c, wall - 0.3, out, y, y + th, sh)
		k.fbox(f, a, c, out - 0.25, out, y - fh + th, y, sh, false, true)
		# carried: a cove at each pier line inside the run, and at both ends of the run
		var lines: Array = []
		for tp in piers:
			if float(tp) > a + 0.6 and float(tp) < c - 0.6:
				lines.append(float(tp))
		if lines.is_empty() or float(lines[0]) - a > 4.0:
			lines.push_front(a + 0.6)
		if c - float(lines[lines.size() - 1]) > 4.0:
			lines.append(c - 0.6)
		for tl: float in lines:
			k.prism(k.w3(f, tl, wall, 0.0), k.n3(f), k.t3(f), k.cove(0.0, y, cv, cv * 1.25, 6), -0.3, 0.3, k.SH_PIER)


# =============================================================================================
# paving joints
# =============================================================================================

func _paving(k, f: Dictionary, p: Dictionary) -> void:
	if k.cheap or f.get("corner", false):
		return
	var wt: Array = k.walk_t(f)
	if wt.is_empty():
		return
	var y := _y(k, p) + 0.025
	var every := float(p.get("every", 2.4))
	var w := float(p.get("w", 0.06)) * 0.5
	var t0: float = minf(float(wt[0]), float(wt[1]))
	var t1: float = maxf(float(wt[0]), float(wt[1]))
	var oa: float = float(f["wall"]) + 0.1
	var ob: float = k.o1(f) - 0.75
	var edge := Color(k.pal["EDGE"])
	var sh := func(pp: Vector3, n: Vector3) -> Color: return (k.sh_deck(pp, n) as Color).lerp(edge, 0.16)
	var busy: Array = []
	for q in f.get("parts", []):
		match _type(q):
			"stair":
				busy.append([float(q["t"]) - 3.2, float(q["t"]) + 3.2])
			"shop":
				var g := _shop_geo(f, q, _wall(f, q))
				busy.append([float(g["s0"]), float(g["s1"])])
	var t := t0 + every
	while t < t1 - 0.5:
		var o_in := oa
		for bz in busy:
			if t > float(bz[0]) and t < float(bz[1]):
				o_in = float(f["wall"]) + (3.5 if _type_at(f, t) == "stair" else 1.2)
		k.q(k.w3(f, t - w, o_in, y), k.w3(f, t + w, o_in, y), k.w3(f, t + w, ob, y), k.w3(f, t - w, ob, y), sh, Vector3.UP)
		t += every
	# one joint along the curb
	k.q(k.w3(f, t0, ob - w, y), k.w3(f, t1, ob - w, y), k.w3(f, t1, ob + w, y), k.w3(f, t0, ob + w, y), sh, Vector3.UP)


func _type_at(f: Dictionary, t: float) -> String:
	for q in f.get("parts", []):
		if _type(q) == "stair" and absf(float(q["t"]) - t) < 3.2:
			return "stair"
	return ""


# =============================================================================================
# the footbridge
# =============================================================================================

## The bridge's numbers: ta..tb the opening (snapped to the walk outline's step), o0 the walk's
## edge, o1 the far end, cw the clear width.
func _bridge_geo(k, f: Dictionary, p: Dictionary) -> Dictionary:
	var tc: float = float(p.get("t", 0.0))
	var w := float(p.get("w", 3.4))
	var o0: float = k.o1(f)
	var ln := float(p.get("len", 28.0))
	if p.has("to"):
		var to: Vector2 = p["to"]
		var rel: Vector2 = to - (f["at"] as Vector2)
		ln = rel.dot(f["n"] as Vector2) - o0
		tc = rel.dot(f["dir"] as Vector2)
	var ta := tc - w * 0.5
	var tb := tc + w * 0.5
	var wt: Array = k.walk_t(f)
	if not wt.is_empty():
		var w0 := float(wt[0])
		var w1 := float(wt[1])
		var m := maxi(1, int(round(absf(w1 - w0) / STEP)))
		var st := (w1 - w0) / float(m)
		ta = w0 + round((ta - w0) / st) * st
		tb = w0 + round((tb - w0) / st) * st
		if tb < ta:
			var tt := ta
			ta = tb
			tb = tt
	return {"ta": ta, "tb": tb, "o0": o0, "o1": o0 + ln, "len": ln}


func _bridge(k, f: Dictionary, p: Dictionary) -> void:
	var g := _bridge_geo(k, f, p)
	var y := _y(k, p)
	var ta: float = g["ta"]
	var tb: float = g["tb"]
	var o0: float = g["o0"]
	var oe: float = g["o1"]
	var ln: float = g["len"]
	if ln < 4.0:
		k.note("bridge %s t%.0f: too short (%.1f m)" % [f["name"], ta, ln])
		return
	if ln > 36.0:
		k.note("bridge %s t%.0f: %.0f m is longer than the kit's 35 m" % [f["name"], ta, ln])
	var deck := float(p.get("deck", 0.7))
	var band := float(p.get("band", 0.9))
	var spring := float(p.get("spring", k.FASCIA_H))
	var R: float = k.RAIL_IN
	# the walk's front band continues under the opening (the floor is open, the band below is not)
	k.fbox(f, ta, tb, o0 - k.FASCIA_T, o0, y - k.FASCIA_H, y - k.DECK_T, k.SH_WALL)
	# the floor, its side bands, rails, blockers: one outline over the bridge rect. The rect reaches
	# RAIL_IN into the walk and RAIL_IN past the opening on both sides, so its rails start exactly
	# where the walk's rail stops (joined corners) and the clear width is ta..tb.
	var end := String(p.get("end", "open"))
	var land: Dictionary = p.get("land", {})
	# "join": the far side's floor and rail are there (another walk, a landing): reach RAIL_IN into it too
	var oj := oe + (R if end == "join" and land.is_empty() else 0.0)
	var rect: Array = k.plan_rect(f, ta - R, tb + R, o0 - R, oj)
	var opens: Array = [k.plan_rect(f, ta - R - 1.0, tb + R + 1.0, o0 - R - 1.0, o0 - R)]
	var gates: Array = []
	var rects: Array = [rect]
	if not land.is_empty():
		var lw := float(land.get("w", 9.0)) * 0.5
		var ld := float(land.get("d", 6.0))
		var tc := (ta + tb) * 0.5
		rects.append(k.plan_rect(f, tc - lw, tc + lw, oe, oe + ld))
		var lo := float(land.get("open", 0.0)) * 0.5
		if lo > 0.0:
			opens.append(k.plan_rect(f, tc - lo, tc + lo, oe + ld, oe + ld + 1.0))
	elif end == "gate":
		gates.append(k.plan_rect(f, ta - R - 1.0, tb + R + 1.0, oj, oj + 1.0))
	else:
		opens.append(k.plan_rect(f, ta - R - 1.0, tb + R + 1.0, oj, oj + 1.0))
	k.outline(y, rects, opens, gates, [], true, deck, [], band)
	# the flat arch under the deck: a solid between the deck's underside and a shallow segment,
	# springing `spring` below the floor at both ends; set back from the bands
	var yd := y - deck
	var yc := y - band - 0.35                      # the crown, just under the side bands
	var ys := y - spring
	var n := 16
	var half := ln * 0.5
	var sag := yc - ys
	var rad := (half * half + sag * sag) / (2.0 * sag)
	var ia := ta + 0.35
	var ib := tb - 0.35
	var shw: Callable = k.SH_WALL
	var shu: Callable = k.SH_UNDER
	var T: Vector3 = k.t3(f)
	var prev_o := o0
	var prev_y := ys
	for i in range(1, n + 1):
		var o := o0 + ln * float(i) / float(n)
		var u := o - (o0 + half)
		var yi := yc - (rad - sqrt(maxf(rad * rad - u * u, 0.0)))
		# underside
		var a0: Vector3 = k.w3(f, ia, prev_o, prev_y)
		var a1: Vector3 = k.w3(f, ib, prev_o, prev_y)
		var c0: Vector3 = k.w3(f, ia, o, yi)
		var c1: Vector3 = k.w3(f, ib, o, yi)
		var nd := (c0 - a0).cross(a1 - a0).normalized()
		if nd.y > 0.0:
			nd = -nd
		k.b.quad(a0, a1, c1, c0, shu, nd)
		# the two sides (trapezoids up to the deck's underside)
		k.b.quad(k.w3(f, ia, prev_o, yd), k.w3(f, ia, o, yd), c0, a0, shw, -T)
		k.b.quad(k.w3(f, ib, o, yd), k.w3(f, ib, prev_o, yd), a1, c1, shw, T)
		prev_o = o
		prev_y = yi
	# the end faces (against the walk band and at the far end)
	k.b.quad(k.w3(f, ib, o0, ys), k.w3(f, ia, o0, ys), k.w3(f, ia, o0, yd), k.w3(f, ib, o0, yd), shw, -k.n3(f))
	k.b.quad(k.w3(f, ia, oe, ys), k.w3(f, ib, oe, ys), k.w3(f, ib, oe, yd), k.w3(f, ia, oe, yd), shw, k.n3(f))
	# the landing's pier (a stand-in for the far side)
	if not land.is_empty() and bool(land.get("pier", true)):
		var tc2 := (ta + tb) * 0.5
		var ld2 := float(land.get("d", 6.0))
		k.fbox(f, tc2 - 1.8, tc2 + 1.8, oe + ld2 * 0.5 - 1.8, oe + ld2 * 0.5 + 1.8, k.gy, y - deck, k.SH_PIER)
	# one lamp at mid span on the -t side, standing on the band
	if bool(p.get("lamp", true)):
		var om := (o0 + oe) * 0.5
		var base: Vector3 = k.w3(f, ta - 0.05, om, y + k.CURB)
		k.b.box(base - Vector3(0.06, 0.0, 0.06), base + Vector3(0.06, 3.3, 0.06), RAIL)
		var lan: Vector3 = k.w3(f, ta + 0.35, om, y + 3.3)
		k.b.beam(base + Vector3(0, 3.3, 0), lan + Vector3(0, 0.1, 0), 0.07, 0.07, RAIL)
		k.b.box(lan - Vector3(0.18, 0.0, 0.18), lan + Vector3(0.18, 0.18, 0.18), LANTERN)
		k.b.box(lan + Vector3(-0.09, -0.36, -0.09), lan + Vector3(0.09, 0.0, 0.09), LANTERN_LIT)
		if not k.cheap:
			k.b.view_origin = lan + Vector3(0, 0, 1000)
			k.b.glow(lan + Vector3(0, -0.18, 0), 0.6, k.GLOW, 0.4, 2.4, 1.0)


# =============================================================================================
# figures
# =============================================================================================

## Rows for a spec's "figures": n (1..3) rig figures in front of a lit thing at t on face
## `face_name` (o = the wall / face surface there), standing in its light: the first faces the light,
## the others stand or walk along the walk. side: +1 / -1 which way the second one looks.
static func figures_at(face_name, side_idx: int, f_o: float, t: float, y: float, n := 1, side := 1.0) -> Array:
	# yaw (deg, rotation.y; the rig faces +Z): toward the wall and along t for an axis face
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]   # = Foot.SIDE_DIR
	var dv: Vector2 = dirs[clampi(side_idx, 0, 3)]
	var nv := Vector2(-dv.y, dv.x)
	var to_wall := Vector3(-nv.x, 0.0, nv.y)
	var along := Vector3(dv.x, 0.0, -dv.y) * side
	var yw_wall := rad_to_deg(atan2(to_wall.x, to_wall.z))
	var yw_along := rad_to_deg(atan2(along.x, along.z))
	var rows: Array = [[face_name, t, f_o + 2.0, y, yw_wall + 12.0]]
	if n >= 2:
		rows.append([face_name, t + side * 2.6, f_o + 3.2, y, yw_along])
	if n >= 3:
		rows.append([face_name, t - side * 2.2, f_o + 1.7, y, yw_wall - 20.0])
	return rows


func _add_figures(k, f: Dictionary, p: Dictionary, t: float, o: float) -> void:
	var n := int(p.get("figures", 0))
	if n <= 0 or k.cheap or int(f.get("side", -1)) < 0:
		return
	if not k.S.has("figures"):
		k.S["figures"] = []
	(k.S["figures"] as Array).append_array(figures_at(f["name"], int(f["side"]), o, t, _y(k, p), mini(n, 3), float(p.get("dir", 1.0))))


# =============================================================================================
# B's parts (unchanged in behaviour)
# =============================================================================================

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
