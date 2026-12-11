extends RefCounted
## THE GARDENS' stairs kit (gardens/DESIGN.md 4.1, role STAIRS). Statics only, pure, safe inside a
## worker step:   const Flight = preload("res://gardens/kit/flight.gd")
##
## corner(b, ctx, cf) dresses one corner flight block (a corner_flights item): the broad stair by
## which the street climbs from one lap to the next round a corner of the mountain. The shell
## (regions/shell.gd item 5) already draws the sloped band 0.06 m under the stair line, the planter
## block with its stepped top and the outer wall; game.barriers holds the side walls. This kit adds
## what a walker and the city see on it, all from the data:
## - treads and risers over every flight (prim.step_run: each inner corner on the stair line, so
##   the band never shows through; the steps run INTO the cut wall and the side wall) and a paving
##   slab on every landing with its top on the landing's height (prim's last tread lies on the line,
##   0.06 m over the bare band: the slab closes that step);
## - a coping on the side wall and on the planter's outer edge, piece by piece, so the block's top
##   reads as one stepped pale line;
## - a central handrail (one bar on posts) on every flight of a stair at least RAIL_MIN_W wide,
##   splitting it into two lanes; it reaches a little onto the landings and is open across them;
## - lamps at varied spacing (DESIGN 4.4: never an even row): a lantern on a newel pier at the foot
##   and at the head of the side wall, and at a few landings chosen by seed round the middle one a
##   bracket lantern on the cut wall or a short lantern on the side wall; each with a small halo, a
##   wash on its wall and a pool across its landing (the head and foot pools lie on the streets);
## - planting in the block's planter (flora.clump in sections, the soil stepping with the stair
##   line), vine curtains over the outer wall, uplit lips, and a pair of tall palms at the head;
## - blockers for the central rail, the newels and the side-wall lantern posts; figure spots on
##   the landings and a few on the treads.
## From the city the flight reads as one pale masonry diagonal with a few warm pools; the lamps
## are five or so over a 90 m run, never an even row of dots.
##
## band(b, ctx, seg) and well(b, ctx, hall) wait for the model round (MODEL-1, MODEL-3): empty.
##
## Figure spots: {p: model point on the floor, yaw: radians about +y (0 faces +z), kind:
## "stand" (a landing, the head or the foot) or "stair" (on a tread, facing up or down the flight)}.

const Plan = preload("res://gardens/plan.gd")
const Prim = preload("res://gardens/kit/prim.gd")
const Light = preload("res://gardens/kit/light.gd")
const Flora = preload("res://gardens/flora.gd")

const INTO := 0.05             ## steps and slabs run this far into the walls beside them
const PAVE_TH := 0.14          ## landing paving slab thickness (its top on the landing height)
const FALLBACK_RAISE := 1.2    ## planter top and side wall above the line when the data has neither

const RAIL_MIN_W := 10.0       ## a central handrail only on stairs at least this wide
const RAIL_H := 1.0            ## rail top above the stair line
const RAIL_BAR := 0.07         ## rail bar section
const RAIL_POST := 0.06        ## rail post section
const RAIL_NEWEL := 0.1        ## the end posts on the landings
const RAIL_STEP := 3.2         ## at most this far between two posts along a flight
const RAIL_OVER := 0.4         ## the rail runs this far onto the landing at both ends

const NEWEL_W := 0.95          ## newel pier at the side wall's foot and head (along a)
const NEWEL_OUT := 0.12        ## proud of the side wall on both faces
const NEWEL_H := 1.55          ## above the floor beside it
const NEWEL_LAMP_H := 0.95     ## the lantern post on top of a newel
const WALL_LAMP_H := 1.15      ## a lantern post on the side wall's coping
const BRACKET_Y := 2.7         ## a bracket lantern's fixing point above the landing
const HALO_R := [0.36, 0.48]   ## halo radius range (small: DESIGN 4.4)
const HALO_K := 0.55
const POOL_K := 0.42           ## a landing pool
const END_POOL_K := 0.34       ## the pools at the head and the foot
const WASH_K := 0.18
const LAMP_GAP := [2, 3]       ## landings between two landing lamps (drawn by seed)

const SECTION_LEN := 22.0      ## the planter is planted in sections about this long
const MIX := {"fern": 3.0, "shrub": 2.0, "flowers": 1.4, "banana": 1.2, "palm_low": 0.6, "vine": 4.5}
const DENSITY := 2.0
const VINE_DROP := 4.5         ## the longest vine over the outer wall
const HEAD_PALM_H := [12.5, 16.0]

const COPING_TH := 0.12        ## coping height (prim.planter_lip th)
const EDGE_COPING_W := 0.42    ## the coping on the planter's outer edge, measured in from the edge
const EDGE_OVER := 0.03        ## its overhang (the vines hang 0.04 m out, so they clear it)
const SOIL_TH := 0.07          ## the moss band over the shell's soil: its top 0.03 m above it

## Colours of my own (sRGB; toned with ctx.c): landing paving a shade lighter than the treads so
## the landings read as bands across the diagonal; newel and coping stone from prim.
const LANDING := Color("#55514c")


# -------------------------------------------------------------------------------------------
# entry points

## One corner flight block, the FULL pass. b is the mid builder (900 m), ctx.near the near one.
static func corner(b, ctx, cf: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var g := _geom(ctx, cf)
	if g.is_empty():
		ctx.note("flight: a corner flight without a, y or stair_r was skipped")
		return
	var nb = ctx.near if ctx.near != null else b
	var v0 := _verts(b) + (_verts(nb) if nb != b else 0)
	var col := Prim.colours(ctx)
	col["moss"] = ctx.c(Flora.G_LOW)
	var saved_face: String = ctx.face
	ctx.face = String(g["f"])      # light.uplight reads ctx.face; restored below
	var nst := _steps(b, g, col)
	_landings(b, ctx, g)
	_copings(b, g, col)
	var nrail := _rails(nb, ctx, g, col)
	var lamps := _lamps(b, nb, ctx, g, col)
	var nplants := _planting(b, ctx, g)
	var nspots := _spots(ctx, g, lamps)
	ctx.face = saved_face
	var v1 := _verts(b) + (_verts(nb) if nb != b else 0)
	var fl: Array = g["flights"]
	var ld: Array = g["lands"]
	var where := PackedStringArray()
	for l in lamps:
		where.append(String(l["where"]))
	ctx.note("flight %s: %d flights, %d risers (rise %.3f, tread %.3f m), %d landings, rails on %d flights, %d lamps (%s), %d plants, %d spots, %d verts, %.1f ms" % [
		String(g["id"]), fl.size(), nst, float(g["rise"]), float(g["tread"]), ld.size(), nrail, lamps.size(),
		", ".join(where), nplants, nspots, v1 - v0, float(Time.get_ticks_usec() - t0) / 1000.0])


## Band flights (MODEL-1): waits for the model round's stair-band tables. Empty on purpose.
static func band(_b, _ctx, _band_seg) -> void:
	pass


## Palm-well flights (MODEL-3): waits for the model round's well tables. Empty on purpose.
static func well(_b, _ctx, _hall) -> void:
	pass


# -------------------------------------------------------------------------------------------
# the block's geometry from the data

## Everything the parts need, worked out once: face frame, r ranges, the stair line as segments
## sorted by a (each {a0, a1, y0, y1, n, flight}), flights and landings ordered from the foot to
## the head, the foot and head ends, the inner wall's batter above the cut. {} if the item is short.
static func _geom(ctx, cf: Dictionary) -> Dictionary:
	var d: Dictionary = ctx.data
	var sr = cf.get("stair_r", null)
	var ar = cf.get("a", null)
	var yr = cf.get("y", null)
	if not (sr is Array and ar is Array and yr is Array and sr.size() == 2 and ar.size() == 2 and yr.size() == 2):
		return {}
	var f := Plan.face_key(cf.get("face", ctx.face))
	var fr := Prim.frame(ctx, f)
	var segs: Array = []
	for fl in cf.get("flights", []):
		if fl is Dictionary and fl.get("a", null) is Array and fl.get("y", null) is Array:
			segs.append(_seg(float(fl["a"][0]), float(fl["a"][1]), float(fl["y"][0]), float(fl["y"][1]), int(fl.get("risers", 0)), true))
	for ld in cf.get("landings", []):
		if ld is Dictionary and ld.get("a", null) is Array:
			var ly: float = float(ld.get("y", yr[0]))
			segs.append(_seg(float(ld["a"][0]), float(ld["a"][1]), ly, ly, 0, false))
	if segs.is_empty():
		segs.append(_seg(float(ar[0]), float(ar[1]), float(yr[0]), float(yr[1]), 0, true))
	segs.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["a0"]) < float(q["a0"]))
	var first: Dictionary = segs[0]
	var last: Dictionary = segs[segs.size() - 1]
	var a_lo: float = float(first["a0"])
	var a_hi: float = float(last["a1"])
	var y_lo: float = float(first["y0"])
	var y_hi: float = float(last["y1"])
	# the foot is the low end of the climb, the head the high end; s is the climb's sign along a
	var up_a := y_hi >= y_lo
	var s := 1.0 if up_a else -1.0
	var flights: Array = []
	var lands: Array = []
	for sg in segs:
		if bool(sg["flight"]):
			flights.append(sg)
		else:
			lands.append(sg)
	if not up_a:
		flights.reverse()
		lands.reverse()
	var mass: Dictionary = Plan.table_d(d, "massing")
	var fb = mass.get("flight_block", {})
	if not (fb is Dictionary):
		fb = {}
	var rules: Dictionary = Plan.table_d(d, "surface_rules")
	var raise := float(fb.get("planter_raise", rules.get("planter_raise", FALLBACK_RAISE)))
	var wall_h := float(fb.get("side_wall_h", raise))
	var r_in := float(sr[0])
	var r_st := float(sr[1])
	var sw = cf.get("side_wall_r", null)
	var has_wall: bool = sw is Array and sw.size() == 2
	var rw0: float = float(sw[0]) if has_wall else r_st
	var rw1: float = float(sw[1]) if has_wall else r_st
	var pr = cf.get("planter_r", null)
	var rp0: float = float(pr[0]) if pr is Array and pr.size() == 2 else rw1
	var rp1: float = float(pr[1]) if pr is Array and pr.size() == 2 else rw1
	var r_out: float = float(cf.get("r_out", rp1)) if cf.get("r_out", null) != null else rp1
	var planted := rp1 - rp0 > 0.5 and r_out > rp0 + 0.5
	# the cut wall is vertical up to the block's top; above it the riser of the street's tier
	# leans back (its foot on the same r), so brackets above the top follow that batter
	var lean := 0.0
	var mr = cf.get("m", null)
	if mr is Array and mr.size() == 2:
		var mh := int(mr[1])
		var rf := Plan.foot_d(d, f, mh)
		var re := Plan.edge_d(d, f, mh + 1)
		var dy := Plan.lv_d(d, mh + 1) - Plan.lv_d(d, mh)
		if not is_nan(rf) and not is_nan(re) and dy > 0.1 and absf(rf - r_in) < 0.5:
			lean = maxf((rf - re) / dy, 0.0)
	var rise := 0.0
	var tread := 0.0
	if not flights.is_empty():
		var f0: Dictionary = flights[0]
		var nr := maxi(int(f0["n"]), 1)
		rise = absf(float(f0["y1"]) - float(f0["y0"])) / float(nr)
		tread = absf(float(f0["a1"]) - float(f0["a0"])) / float(nr)
	var id := String(cf.get("strip", "%s%s" % [f, str(cf.get("k", "?"))]))
	return {
		"id": id, "f": f, "fr": fr, "d": d, "segs": segs, "flights": flights, "lands": lands,
		"s": s, "a_foot": a_lo if up_a else a_hi, "a_head": a_hi if up_a else a_lo,
		"y_foot": minf(y_lo, y_hi), "y_head": maxf(y_lo, y_hi), "y_base": float(yr[0]) if float(yr[0]) < float(yr[1]) else float(yr[1]),
		"r_in": r_in, "r_st": r_st, "has_wall": has_wall, "rw0": rw0, "rw1": rw1, "rp0": rp0, "rp1": rp1,
		"r_out": r_out, "planted": planted, "raise": raise, "wall_h": wall_h, "lean": lean,
		"rise": rise, "tread": tread, "seed_id": "flight:" + id,
	}


## One piece of the stair line, with a0 < a1 (the heights swapped with it).
static func _seg(a0: float, a1: float, y0: float, y1: float, n: int, flight: bool) -> Dictionary:
	if a0 > a1:
		return {"a0": a1, "a1": a0, "y0": y1, "y1": y0, "n": n, "flight": flight}
	return {"a0": a0, "a1": a1, "y0": y0, "y1": y1, "n": n, "flight": flight}


## The stair line's height at a (flat beyond both ends).
static func _line_y(g: Dictionary, a: float) -> float:
	var segs: Array = g["segs"]
	var first: Dictionary = segs[0]
	if a <= float(first["a0"]):
		return float(first["y0"])
	for sg in segs:
		var q: Dictionary = sg
		var q0: float = float(q["a0"])
		var q1: float = float(q["a1"])
		if a <= q1:
			var t := clampf((a - q0) / maxf(q1 - q0, 1e-6), 0.0, 1.0)
			return lerpf(float(q["y0"]), float(q["y1"]), t)
	var last: Dictionary = segs[segs.size() - 1]
	return float(last["y1"])


## The planter's soil top at a: the stair line plus the raise, piece by piece as the shell draws it.
static func _soil_y(g: Dictionary, a: float) -> float:
	return _line_y(g, a) + float(g["raise"])


## The top of the tread a walker stands on at a, on flight fl (prim.step_run's steps: tread i
## spans [a0 + i run, a0 + (i + 1) run] from the flight's foot, at the foot's height + (i + 1) rise).
static func _tread_y(fl: Dictionary, s: float, a: float) -> float:
	var n := maxi(int(fl["n"]), 1)
	var af: float = float(fl["a0"]) if s > 0.0 else float(fl["a1"])
	var yf: float = minf(float(fl["y0"]), float(fl["y1"]))
	var run := absf(float(fl["a1"]) - float(fl["a0"])) / float(n)
	var rise := absf(float(fl["y1"]) - float(fl["y0"])) / float(n)
	var i := clampi(int(floor(absf(a - af) / maxf(run, 1e-6))), 0, n - 1)
	return yf + float(i + 1) * rise


## The inner (cut) wall at height y: r of its face and its outward normal.
static func _inner_wall(g: Dictionary, y: float) -> Array:
	var fr: Prim.Fr = g["fr"]
	var lean: float = float(g["lean"])
	var top: float = float(g["y_head"])
	if y <= top or lean <= 0.0:
		return [float(g["r_in"]), fr.n]
	return [float(g["r_in"]) - lean * (y - top), (fr.n + Vector3(0.0, lean, 0.0)).normalized()]


# -------------------------------------------------------------------------------------------
# masonry

## Treads and risers over every flight, the steps running INTO both walls (no cheeks: the cut wall
## and the side wall close the sides, the landing slabs the heads). Returns the risers drawn.
static func _steps(b, g: Dictionary, col: Dictionary) -> int:
	var fr: Prim.Fr = g["fr"]
	var r0: float = float(g["r_in"]) - INTO
	var r1: float = float(g["r_st"]) + (INTO if bool(g["has_wall"]) else 0.0)
	var cheeks := not bool(g["has_wall"])
	var n := 0
	for fl in g["flights"]:
		var q: Dictionary = fl
		var nr := int(q["n"])
		if nr <= 0:
			# no riser count in the data: the stair's own pitch (rise about 0.15 m)
			nr = maxi(1, int(round(absf(float(q["y1"]) - float(q["y0"])) / 0.15)))
		# climb from the low end
		if float(q["y0"]) <= float(q["y1"]):
			Prim.step_run(b, fr, float(q["a0"]), float(q["a1"]), float(q["y0"]), float(q["y1"]), r0, r1, nr, col, cheeks)
		else:
			Prim.step_run(b, fr, float(q["a1"]), float(q["a0"]), float(q["y1"]), float(q["y0"]), r0, r1, nr, col, cheeks)
		n += nr
	return n


## A paving slab on every landing, its top on the landing height (0.06 m over the shell's band),
## running into both walls.
static func _landings(b, ctx, g: Dictionary) -> void:
	var fr: Prim.Fr = g["fr"]
	var top: Color = ctx.c(LANDING)
	var pal := {"front": ctx.c(Prim.STONE_SIDE), "side": ctx.c(Prim.STONE_SIDE), "top": top, "bottom": ctx.c(Prim.STONE_UNDER)}
	var r0: float = float(g["r_in"]) - INTO
	var r1: float = float(g["r_st"]) + (INTO if bool(g["has_wall"]) else 0.0)
	for ld in g["lands"]:
		var q: Dictionary = ld
		var y: float = float(q["y0"])
		Prim.lbox(b, fr, float(q["a0"]), float(q["a1"]), r0, r1, y - PAVE_TH, y, pal)


## The copings: on the side wall's top (wall_h over the line) and along the planter's outer edge
## (the soil top), one sloped or flat band per piece of the stair line, so the block's top edge
## reads as one stepped pale line.
static func _copings(b, g: Dictionary, col: Dictionary) -> void:
	var fr: Prim.Fr = g["fr"]
	var pal := Prim.stone(col)
	var wall_h: float = float(g["wall_h"])
	var rwc := (float(g["rw0"]) + float(g["rw1"])) * 0.5
	var ww := float(g["rw1"]) - float(g["rw0"])
	var rec: float = float(g["r_out"]) - EDGE_COPING_W * 0.5 + EDGE_OVER * 0.5
	var mc: Color = col.get("moss", col["soil"])
	var moss := {"front": col["stone_side"], "side": col["stone_side"], "top": mc, "bottom": col["stone_under"], "back": col["stone_side"]}
	for sg in g["segs"]:
		var q: Dictionary = sg
		var a0: float = float(q["a0"])
		var a1: float = float(q["a1"])
		if bool(g["has_wall"]) and ww > 0.2:
			Prim.planter_lip(b, fr.p(a0, rwc, float(q["y0"]) + wall_h), fr.p(a1, rwc, float(q["y1"]) + wall_h), ww, pal, COPING_TH)
		if bool(g["planted"]):
			var ra: float = float(g["raise"])
			Prim.planter_lip(b, fr.p(a0, rec, float(q["y0"]) + ra), fr.p(a1, rec, float(q["y1"]) + ra), EDGE_COPING_W - EDGE_OVER, pal, COPING_TH, EDGE_OVER)
			# moss over the shell's near-black soil, so the gaps between clumps read as ground cover
			# from the city and not as a black ribbon (DESIGN 17.3; the composer's place frames)
			var s0: float = float(g["rp0"])
			var s1: float = rec - (EDGE_COPING_W - EDGE_OVER) * 0.5
			if s1 - s0 > 0.3:
				Prim.planter_lip(b, fr.p(a0, (s0 + s1) * 0.5, float(q["y0"]) + ra), fr.p(a1, (s0 + s1) * 0.5, float(q["y1"]) + ra), s1 - s0, moss, SOIL_TH, 0.0)


## The central handrail: one bar RAIL_H over the stair line on every flight of a wide stair, bent
## flat RAIL_OVER onto the landing at both ends, with a newel post at each end and posts on the
## treads between (at most RAIL_STEP apart). A blocker per flight. Returns the flights railed.
static func _rails(nb, ctx, g: Dictionary, col: Dictionary) -> int:
	var w := float(g["r_st"]) - float(g["r_in"])
	if w < RAIL_MIN_W:
		return 0
	var fr: Prim.Fr = g["fr"]
	var rc := (float(g["r_st"]) + float(g["r_in"])) * 0.5
	var iron: Color = col["iron"]
	var s: float = float(g["s"])
	var n := 0
	for fl in g["flights"]:
		var q: Dictionary = fl
		# the flight from its foot (fa, fy) to its head (ha, hy)
		var fa: float = float(q["a0"]) if s > 0.0 else float(q["a1"])
		var ha: float = float(q["a1"]) if s > 0.0 else float(q["a0"])
		var fy: float = minf(float(q["y0"]), float(q["y1"]))
		var hy: float = maxf(float(q["y0"]), float(q["y1"]))
		var ea := fa - s * RAIL_OVER
		var eh := ha + s * RAIL_OVER
		var p_e0 := fr.p(ea, rc, fy + RAIL_H)
		var p_f := fr.p(fa, rc, fy + RAIL_H)
		var p_h := fr.p(ha, rc, hy + RAIL_H)
		var p_e1 := fr.p(eh, rc, hy + RAIL_H)
		Prim.bar(nb, p_e0 - (p_f - p_e0).normalized() * (RAIL_NEWEL * 0.5), p_f, RAIL_BAR, RAIL_BAR, iron)
		Prim.bar(nb, p_f, p_h, RAIL_BAR, RAIL_BAR, iron)
		Prim.bar(nb, p_h, p_e1 + (p_e1 - p_h).normalized() * (RAIL_NEWEL * 0.5), RAIL_BAR, RAIL_BAR, iron)
		# newel posts on the landings (or the street), from under the floor up to the bar
		Prim.bar(nb, fr.p(ea, rc, fy - Prim.SINK), fr.p(ea, rc, fy + RAIL_H), RAIL_NEWEL, RAIL_NEWEL, iron)
		Prim.bar(nb, fr.p(eh, rc, hy - Prim.SINK), fr.p(eh, rc, hy + RAIL_H), RAIL_NEWEL, RAIL_NEWEL, iron)
		# posts between, each on the middle of a tread
		var L := absf(ha - fa)
		var np := maxi(1, int(ceil(L / RAIL_STEP)))
		var nr := maxi(int(q["n"]), 1)
		var run := L / float(nr)
		for k in range(1, np):
			var i := clampi(int(round(float(k) * float(nr) / float(np))), 0, nr - 1)
			var a := fa + s * (float(i) + 0.5) * run
			var ty := _tread_y(q, s, a)
			Prim.bar(nb, fr.p(a, rc, ty - Prim.SINK), fr.p(a, rc, _line_y(g, a) + RAIL_H), RAIL_POST, RAIL_POST, iron)
		ctx.blockers.append({"f": String(g["f"]), "a": [minf(ea, eh), maxf(ea, eh)], "r": [rc - 0.12, rc + 0.12],
			"y": [fy - 0.2, hy + RAIL_H + 0.1]})
		n += 1
	return n


# -------------------------------------------------------------------------------------------
# lamps and painted light

## The lamps: a newel lantern at the foot and at the head of the side wall, and at the landings
## _lamp_landings() picks a bracket lantern on the cut wall or a short lantern on the side wall,
## alternating. Each gets a small halo, a wash on its wall and a pool (landing pools lie across the
## landing, the head and foot pools along the streets). Returns [{p, where, floor}] per lamp.
static func _lamps(b, nb, ctx, g: Dictionary, col: Dictionary) -> Array:
	var fr: Prim.Fr = g["fr"]
	var warm: Color = ctx.palette.get("warm", Plan.WARM)
	var s: float = float(g["s"])
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.seed_d(g["d"], String(g["seed_id"]), 1)
	var out: Array = []
	var pal := Prim.stone(col)
	var rwc := (float(g["rw0"]) + float(g["rw1"])) * 0.5
	var wall_h: float = float(g["wall_h"])
	var r_in: float = float(g["r_in"])
	var r_st: float = float(g["r_st"])
	var rc := (r_in + r_st) * 0.5
	# the newels at the side wall's two ends, a lantern on each
	if bool(g["has_wall"]):
		for end in [["foot", float(g["a_foot"]), float(g["y_foot"]), 1.0], ["head", float(g["a_head"]), float(g["y_head"]), -1.0]]:
			var ea: float = end[1]
			var ey: float = end[2]
			var into: float = float(end[3]) * s       # toward the block from this end
			var a0 := ea - into * 0.15
			var a1 := ea + into * (NEWEL_W - 0.15)
			var r0 := float(g["rw0"]) - NEWEL_OUT
			var r1 := float(g["rw1"]) + NEWEL_OUT
			var top := ey + NEWEL_H
			Prim.lbox(b, fr, a0, a1, r0, r1, ey - 0.6, top - 0.14, pal, false)
			Prim.lbox(b, fr, a0 - into * 0.06, a1 + into * 0.06, r0 - 0.06, r1 + 0.06, top - 0.14, top, pal)
			var lc := Prim.lantern(nb, fr.p((a0 + a1) * 0.5, rwc, top), col, NEWEL_LAMP_H)
			out.append({"p": lc, "where": String(end[0]), "floor": ey})
			ctx.blockers.append({"f": String(g["f"]), "a": [minf(a0, a1), maxf(a0, a1)], "r": [r0, r1], "y": [ey - 0.6, top + NEWEL_LAMP_H]})
			# the wash on the newel's inner face side of the side wall, and the pool on the street
			var pa := ea - into * 4.2
			Light.pool(b, fr.p(pa, rc, ey), fr.t * 4.0, fr.n * 2.4, warm, END_POOL_K)
	# a bracket lantern on the cut wall just above the foot, opposite the foot newel: the two frame
	# the way in, and the tall wall gets its one wash where the climb starts
	var fa: float = float(g["a_foot"]) + s * 1.4
	var fwy := _line_y(g, fa) + BRACKET_Y
	var fwl: Array = _inner_wall(g, fwy)
	var lcf := Prim.lantern_wall(nb, fr.p(fa, float(fwl[0]), fwy), fwl[1], col)
	out.append({"p": lcf, "where": "foot wall", "floor": float(g["y_foot"])})
	var fw0 := fa - s * 2.6
	var fw1 := fa + s * 3.4
	Light.wash(b, fr.p(fw0, r_in, _line_y(g, fw0)), fr.p(fw1, r_in, _line_y(g, fw1)), fr.n, 1.9, warm, WASH_K)
	# landing lamps, alternating between the cut wall and the side wall from a seeded start
	var lands: Array = g["lands"]
	var picks := _lamp_landings(lands.size(), rng)
	var on_inner := rng.randf() < 0.5 or not bool(g["has_wall"])
	for li in picks:
		var q: Dictionary = lands[int(li)]
		var ly: float = float(q["y0"])
		var la0: float = float(q["a0"])
		var la1: float = float(q["a1"])
		var am := (la0 + la1) * 0.5 + rng.randf_range(-0.5, 0.5)
		var half_l := (la1 - la0) * 0.5
		if on_inner:
			var wy := ly + BRACKET_Y
			var wl: Array = _inner_wall(g, wy)
			var wn: Vector3 = wl[1]
			var lc2 := Prim.lantern_wall(nb, fr.p(am, float(wl[0]), wy), wn, col)
			out.append({"p": lc2, "where": "landing %d wall" % int(li), "floor": ly})
			# a wash on the cut wall round the lamp, its foot on the stair line
			var w0 := am - 2.8
			var w1 := am + 2.8
			Light.wash(b, fr.p(w0, r_in, _line_y(g, w0)), fr.p(w1, r_in, _line_y(g, w1)), fr.n, 1.8, warm, WASH_K)
			Light.pool(b, fr.p(am, r_in + 4.6, ly), fr.n * 4.2, fr.t * minf(half_l - 0.15, 1.6), warm, POOL_K)
		else:
			var p := fr.p(am, rwc, ly + wall_h + COPING_TH - 0.04)
			var lc3 := Prim.lantern(nb, p, col, WALL_LAMP_H)
			out.append({"p": lc3, "where": "landing %d side" % int(li), "floor": ly})
			ctx.blockers.append({"f": String(g["f"]), "a": [am - 0.2, am + 0.2], "r": [rwc - 0.2, rwc + 0.2], "y": [ly, ly + wall_h + WALL_LAMP_H]})
			# a wash on the side wall's inner face, and the pool from the lamp's side
			var v0 := am - 2.4
			var v1 := am + 2.4
			Light.wash(b, fr.p(v0, float(g["rw0"]), _line_y(g, v0)), fr.p(v1, float(g["rw0"]), _line_y(g, v1)), -fr.n, 0.8, warm, WASH_K)
			Light.pool(b, fr.p(am, r_st - 4.6, ly), fr.n * 4.2, fr.t * minf(half_l - 0.15, 1.6), warm, POOL_K)
		on_inner = not on_inner or not bool(g["has_wall"])
	# the halos, small and each a little different
	if not out.is_empty():
		var pos := PackedVector3Array()
		var rr := PackedFloat32Array()
		for l in out:
			pos.append(l["p"])
			rr.append(rng.randf_range(float(HALO_R[0]), float(HALO_R[1])))
		Light.halo_rows(ctx, pos, rr, warm, HALO_K, {"range": "mid"})
	return out


## Which landings get a lamp (indexes from the foot): the middle one, then every 2 or 3 landings
## (drawn by seed) down and up from it, never the first or last landing (the newels light those).
static func _lamp_landings(n: int, rng: RandomNumberGenerator) -> Array:
	if n <= 0:
		return []
	var mid := floori(float(n) * 0.5)
	var out: Array = [mid]
	var i := mid - rng.randi_range(int(LAMP_GAP[0]), int(LAMP_GAP[1]))
	while i >= 1:
		out.append(i)
		i -= rng.randi_range(int(LAMP_GAP[0]), int(LAMP_GAP[1]))
	i = mid + rng.randi_range(int(LAMP_GAP[0]), int(LAMP_GAP[1]))
	while i <= n - 2:
		out.append(i)
		i += rng.randi_range(int(LAMP_GAP[0]), int(LAMP_GAP[1]))
	out.sort()
	return out


# -------------------------------------------------------------------------------------------
# planting

## The block's planter: flora.clump along its centre line in sections of about SECTION_LEN (each
## with its own seed, its vines capped by the outer wall below it), the rows lifted onto the
## stepped soil; an uplit lip on the outer wall at each lit clump; a pair of tall palms at the
## head. Returns the plants added.
static func _planting(b, ctx, g: Dictionary) -> int:
	if not bool(g["planted"]):
		return 0
	var fr: Prim.Fr = g["fr"]
	var d: Dictionary = g["d"]
	var warm: Color = ctx.palette.get("warm", Plan.WARM)
	var s: float = float(g["s"])
	var rp0: float = float(g["rp0"])
	var r_out: float = float(g["r_out"])
	var pw := r_out - rp0
	var rpc := (rp0 + r_out) * 0.5
	var af: float = float(g["a_foot"])
	var ah: float = float(g["a_head"])
	var L := absf(ah - af)
	var nsec := maxi(1, int(round(L / SECTION_LEN)))
	var y_base: float = float(g["y_base"])
	var n := 0
	for k in nsec:
		var sa := af + s * L * float(k) / float(nsec)
		var sb := af + s * L * float(k + 1) / float(nsec)
		var rng := RandomNumberGenerator.new()
		rng.seed = Plan.seed_d(d, String(g["seed_id"]), 10 + k)
		var riser := maxf(minf(_soil_y(g, sa), _soil_y(g, sb)) - y_base, 0.5)
		# the clump on a flat line at y 0; every row is lifted onto the soil afterwards
		var where := {"line": [fr.p(sa, rpc, 0.0), fr.p(sb, rpc, 0.0)], "w": pw, "out": fr.n, "walk": false,
			"drop": VINE_DROP, "riser": riser, "lip": COPING_TH - 0.04, "uplit": 0.5}
		if k == nsec - 1:
			where["palms"] = 0          # the head section has its own pair
		var res := Flora.clump(MIX, where, rng, DENSITY)
		var rows: Dictionary = res["rows"]
		for nm in rows:
			rows[nm] = _lift(g, rows[nm])
		Flora.merge(ctx.flora, rows)
		n += int(res.get("n", 0))
		for lp in res["lamps"]:
			var p: Vector3 = lp
			var a := Plan.AR_d(d, String(g["f"]), p).x
			var sy := _soil_y(g, a)
			Light.uplight(b, ctx, Vector3(p.x, sy, p.z), warm, {"lip_r": r_out, "lip_y": sy, "wall_r": -1.0e6})
	# the pair of tall palms at the head, lit from below
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = Plan.seed_d(d, String(g["seed_id"]), 2)
	var pos := PackedVector3Array()
	var hh := PackedFloat32Array()
	var lit := PackedFloat32Array()
	for j in 2:
		var a := ah - s * (2.2 + 3.6 * float(j) + rng2.randf_range(-0.4, 0.4))
		var r := rp0 + pw * (0.3 + 0.38 * float(j))
		var p := fr.p(a, r, _soil_y(g, a))
		pos.append(p)
		hh.append(rng2.randf_range(float(HEAD_PALM_H[0]), float(HEAD_PALM_H[1])))
		lit.append(0.85 if j == 0 else 0.6)
	Flora.merge(ctx.flora, Flora.rows("palm_tall", pos, hh, {"seed": rng2.randi(), "lit": lit}))
	var pa := Plan.AR_d(d, String(g["f"]), pos[0]).x
	Light.uplight(b, ctx, pos[0], warm, {"lip_r": r_out, "lip_y": _soil_y(g, pa), "wall_r": -1.0e6, "along": 1.3})
	return n + 2


## A rows Dictionary with every instance lifted by the soil height at its a (the clump was made on
## a flat line at y 0, the soil steps with the stair line).
static func _lift(g: Dictionary, r: Dictionary) -> Dictionary:
	var cnt := int(r.get("n", 0))
	if cnt <= 0 or not r.has("x"):
		return r
	var d: Dictionary = g["d"]
	var f := String(g["f"])
	var x: PackedFloat32Array = r["x"]
	for i in cnt:
		var o := i * 16
		var a := Plan.AR_d(d, f, Vector2(x[o + 3], x[o + 11])).x
		x[o + 7] = x[o + 7] + _soil_y(g, a)
	var out := r.duplicate()
	out["x"] = x
	return out


# -------------------------------------------------------------------------------------------
# figure spots

## Spots for the figures actor: one or two on every lit landing (in its light), one on about half
## of the other landings, three or four on treads facing up or down the flight, one at the head
## and one at the foot (both in their pools). Returns the spots added.
static func _spots(ctx, g: Dictionary, lamps: Array) -> int:
	var fr: Prim.Fr = g["fr"]
	var s: float = float(g["s"])
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.seed_d(g["d"], String(g["seed_id"]), 3)
	var r_in: float = float(g["r_in"])
	var r_st: float = float(g["r_st"])
	var up := fr.t * s
	var yaw_up := atan2(up.x, up.z)
	var yaw_down := atan2(-up.x, -up.z)
	var yaw_out := atan2(fr.n.x, fr.n.z)
	var lit := {}
	for l in lamps:
		var w := String(l["where"])
		if w.begins_with("landing "):
			lit[int(w.split(" ")[1])] = true
	var n := 0
	var lands: Array = g["lands"]
	for i in lands.size():
		var q: Dictionary = lands[i]
		var k := 2 if lit.has(i) else (1 if rng.randf() < 0.5 else 0)
		for j in k:
			var a := lerpf(float(q["a0"]), float(q["a1"]), rng.randf_range(0.25, 0.75))
			var r := lerpf(r_in + 1.2, r_st - 1.2, rng.randf())
			var yaw: float = [yaw_up, yaw_down, yaw_out][rng.randi_range(0, 2)]
			ctx.spots.append({"p": fr.p(a, r, float(q["y0"])), "yaw": yaw + rng.randf_range(-0.4, 0.4), "kind": "stand"})
			n += 1
	var fls: Array = g["flights"]
	if not fls.is_empty():
		var want := mini(fls.size(), 3 + rng.randi_range(0, 1))
		var taken := {}
		for j in want:
			var fi := rng.randi_range(0, fls.size() - 1)
			if taken.has(fi):
				continue
			taken[fi] = true
			var q2: Dictionary = fls[fi]
			var a2 := lerpf(float(q2["a0"]), float(q2["a1"]), rng.randf_range(0.3, 0.7))
			# keep off the central rail: one lane or the other
			var lane := rng.randf() < 0.5
			var r2 := lerpf(r_in + 1.0, (r_in + r_st) * 0.5 - 1.0, rng.randf()) if lane else lerpf((r_in + r_st) * 0.5 + 1.0, r_st - 1.0, rng.randf())
			ctx.spots.append({"p": fr.p(a2, r2, _tread_y(q2, s, a2)), "yaw": yaw_up if rng.randf() < 0.5 else yaw_down, "kind": "stair"})
			n += 1
	var rc := (r_in + r_st) * 0.5
	ctx.spots.append({"p": fr.p(float(g["a_head"]) + s * 3.5, rc + rng.randf_range(-3.0, 3.0), float(g["y_head"])), "yaw": yaw_down, "kind": "stand"})
	ctx.spots.append({"p": fr.p(float(g["a_foot"]) - s * 3.5, rc + rng.randf_range(-3.0, 3.0), float(g["y_foot"])), "yaw": yaw_up, "kind": "stand"})
	return n + 2


# -------------------------------------------------------------------------------------------

## Vertices in a builder's buffers (as gardens/detail/jobs.gd counts them).
static func _verts(b) -> int:
	if b == null:
		return 0
	return b.surf.size() + b.win.size() + b.glowbuf.size() + b.over.size()
