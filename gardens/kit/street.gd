extends RefCounted
## THE GARDENS' street kit (gardens/DESIGN.md 4.1, 5.3): the shopping street of a lap piece. The
## composer (gardens/detail/pieces.gd) calls it; statics only, pure, safe inside a worker step:
##   const Street = preload("res://gardens/kit/street.gd")
##
## ENTRY POINTS (b: the MID range builder, 900 m; ctx.near: the NEAR one, 350 m):
##   build(b, ctx)        the arcade over every shop cluster (piers, back pilasters, a roof slab
##                        with a dark soffit at SOFFIT_H, a fascia that holds the roof's planted
##                        bed), the planted beds against the riser in the garden runs between the
##                        clusters, the edge planters' coping, plants and uplights, and one warm
##                        floor pool in front of each cluster
##   shop(b, ctx, s)      one shop front in the arcade's back wall (the riser): front type wide,
##                        double, kiosk or cafe from patterns.gd; lit panes with spill, a frame,
##                        mullions, dark shapes of goods or people inside, a door with a lit
##                        transom, the name in upper case on the fascia above, a maroon awning
##                        hung from the fascia when the plan gives one
##   furniture(b, ctx)    street lamps with halos and pools, lanterns on the piers, benches, cafe
##                        tables under cream umbrellas, one kiosk and one post clock per piece,
##                        and the figure spots
##   lit(b, ctx)          LIGHT pass: one soft warm shape per shop cluster (a wash on the back
##                        wall and a glow under the soffit) that reads from the city
## What it appends to ctx: flora rows (Flora.merge), halos (Light.halo_rows), blockers in the face
## frame {f, a, r, y} (piers, beds, table groups, benches, lamp posts, the kiosk, the clock, shop
## fronts) and figure spots {p, yaw, kind} (yaw 0 faces +z, the rig's convention: kinds window,
## sit, stroll, talk, lean, stand; gardens/actors/figures.gd).
##
## Layout (all from the data and patterns.gd, the same in every piece of a street):
## - The level part of the street (patterns level_a) holds the shop CLUSTERS (shops whose fronts
##   touch) and between them GARDEN RUNS. The riser behind the street is missing where a cut opens
##   it (a hall front, a light court, a stair band's groove): nothing stands there.
## - An arcade only along the clusters (calm stone between the events, the owner's rule): piers at
##   every shop boundary on the arcade line (r_in + params.arcade), so a cluster that crosses a
##   piece boundary is drawn by both pieces, each to its clip (the slabs overlap 2 x SEAM).
## - Garden runs get planted beds along the riser foot, uplit low (a wash on the riser, a lit lip).
## - Beds, the kiosk and the clock are placed on the whole street, then each piece draws those
##   whose middle lies in its clip range.
## Near and mid: what reads from a city roof 150 m away (arcade, fronts, panes, awnings, names,
## umbrellas, lamp posts, palms, glow) goes into b; door leaves, mullions, tables, benches, pier
## lanterns and the low plants go into ctx.near (flora's own range keys).

const Plan = preload("res://gardens/plan.gd")
const Prim = preload("res://gardens/kit/prim.gd")
const Light = preload("res://gardens/kit/light.gd")
const Patterns = preload("res://gardens/kit/patterns.gd")
const Flora = preload("res://gardens/flora.gd")
const Letters = preload("res://press/letters.gd")

## the arcade (DESIGN 4.1: soffit 5.5 m for the play camera, BRIEF 137)
const SOFFIT_H := 5.5          ## underside of the arcade roof above the street
const ROOF_TOP := 6.4          ## top of the roof slab (its planted soil)
const FASCIA_TOP := 7.2        ## the fascia stands above the roof: the lip of its planted bed
const FASCIA_IN := 0.45        ## fascia from this far behind the arcade line ...
const FASCIA_OUT := 0.15       ## ... to this far in front of it
const PIER_W := 0.8
const PIER_D := 0.8
const PIER_BASE := 0.45
const END_PAST := 0.45         ## the roof runs this far past a cluster's end piers
const SEAM := 0.25             ## slabs run this far past a piece's clip, so two pieces overlap 0.5 m
const CLUSTER_TOL := 0.5       ## shops closer than this are one cluster
const PILASTER_W := 0.6        ## back pilasters on the riser at every shop boundary
const PILASTER_OUT := 0.3
## shop fronts (heights above the street; the riser is the back wall)
const WIN_SILL := 0.6
const CAFE_SILL := 0.35
const WIN_HEAD := 4.0
const LEDGE_Y := [4.12, 4.4]   ## the stone transom ledge over the fronts
const DOOR_H := 3.1
const FRAME_W := 0.16          ## window frame bars
const FRAME_OUT := 0.06
const PANE_OUT := 0.08         ## the lit pane (prim.tall_window's pane distance)
const INSIDE_OUT := 0.12       ## dark shapes of goods and people, between pane and mullions
const MULL_OUT := 0.17
const MULL_STEP := 1.35        ## about this far between mullions
const NAME_H := 0.62           ## letters on the fascia
const NAME_Y := 6.04           ## their baseline above the street
const AWNING_TOP := 5.62       ## an awning's top edge on the fascia front
const AWNING_DROP := 0.9
const AWNING_REACH := 1.8
const KIOSK_W := 2.8           ## the kiosk front's booth
const KIOSK_D := 1.1
const KIOSK_H := 2.9
## garden runs
const RUN_MARGIN := 2.0        ## bare floor between a cluster's arcade and the first bed
const GAP_MARGIN := 1.5        ## kept clear beside a cut in the riser
const BED_D := 2.0             ## a riser bed's depth from the riser foot
const BED_H := 0.8
const BED_LEN := [9.0, 18.0]
const BED_GAP := [3.0, 6.5]
const BED_MIN := 5.0
## furniture
const LAMP_H := 3.8
const PIER_LAMP_Y := 3.3
const PIER_LAMP_P := 0.4       ## share of inner piers with a lantern (ends always have one)
const KIOSK_R := 3.8           ## a free kiosk's centre this far out from the riser foot
const KIOSK_MIN_RUN := 14.0
const CLOCK_H := 3.9
const CLOCK_KEEP := 4.0        ## m from a lamp, a bench, an umbrella or a mouth
const ISLAND_H := 0.75         ## a palm island's bed above the street
const ISLAND_INTO := 0.3       ## it reaches this far into the edge planter's wall
const SPOTS_MAX := 40
## the edge planter (street_planters)
const EDGE_RISER_MIN := 2.0    ## vines over the edge hang at most 60 % of the riser below

## colours (sRGB; toned per job with ctx.c)
const SIGN := Color("#f4c987")         ## lit letters (the lab's sign colour)
const INSIDE := Color("#2a1d14")       ## shapes against a lit pane
const DIAL := Color("#f6c27a")         ## the clock's lit dial (LIT_HOT of the style skill)
const KIOSK_BODY := Color("#2f2d2b")

const KIOSK_NAMES := ["NEWS", "TOBACCO", "FLOWERS", "TICKETS", "PAPERS", "SWEETS"]


# -------------------------------------------------------------------------------------------
# the layout of a whole street (worked out once per job, the same in every piece)

## The street's layout: {} when ctx.piece has no street. Keys: st (patterns.street(ctx): the
## piece's own shops, lamps, benches, umbrellas), sid, face, m, y, r_in, r_out, r_af (the arcade
## line), lvl (the level part's a range), clip (lvl inside the piece), rs (the riser behind),
## fr (the face frame), gaps and mouths (Vector2 a ranges), clusters [{a0, a1, bounds, id}],
## runs [Vector2], beds [{a0, a1, id}], col (prim colours), pal (palettes).
static func _layout(ctx) -> Dictionary:
	var key := StringName("street_layout_" + String(ctx.piece.get("id", "")))
	if ctx.has_meta(key):
		return ctx.get_meta(key)
	var L := {}
	ctx.set_meta(key, L)
	var st: Dictionary = Patterns.street(ctx)
	if st.is_empty() or String(ctx.face) == "":
		return L
	var d: Dictionary = ctx.data
	var face := String(st["face"])
	var sid := String(st["strip"])
	var strip := Plan.by_id_d(d, "strips", sid)
	var m := int(strip.get("m", -1))
	var rs := Prim.riser(ctx, m)
	if m < 0 or rs.is_empty():
		return L
	var y := float(st["y"])
	var r_in := float(st["r"][0])
	var r_out := float(st["r"][1])
	var prm := Plan.table_d(d, "params")
	var r_af := r_in + float(prm.get("arcade", 5.0))
	var lvl := Vector2(float(st["level_a"][0]), float(st["level_a"][1]))
	var clip: Vector2 = ctx.clip_a(lvl.x, lvl.y)
	var gaps := _gaps(d, face, m, y, r_in)
	var mouths := _mouths(d, face, sid)
	var clusters := _clusters(d, face, sid)
	# garden runs: the level part minus the arcades (with a margin) and the cuts
	var blocked: Array = gaps.duplicate()
	for c in clusters:
		blocked.append(Vector2(float(c["a0"]) - END_PAST - RUN_MARGIN, float(c["a1"]) + END_PAST + RUN_MARGIN))
	var runs := _minus(Vector2(lvl.x + 1.0, lvl.y - 1.0), blocked)
	var beds: Array = []
	for rn in runs:
		beds.append_array(_beds(d, sid, rn))
	var col := Prim.colours(ctx)
	var pl: Dictionary = ctx.palette
	var lit: Color = pl.get("conc_lit", Plan.CONC_LIT)
	L.merge({
		"st": st, "sid": sid, "face": face, "m": m, "y": y, "r_in": r_in, "r_out": r_out, "r_af": r_af,
		"lvl": lvl, "clip": clip, "rs": rs, "fr": Prim.frame(ctx), "gaps": gaps, "mouths": mouths,
		"clusters": clusters, "runs": runs, "beds": beds, "col": col,
		"pier": {"front": lit, "side": col["stone_side"], "top": col["stone_top"], "bottom": col["stone_under"], "back": col["stone_side"]},
		"roof": {"front": lit, "side": col["stone_side"], "top": col["soil"], "bottom": col["stone_under"], "back": col["stone_side"]},
		"fascia": {"front": lit, "side": col["stone_side"], "top": col["stone_top"], "bottom": col["stone_under"], "back": col["stone"]},
		"bed": {"front": col["stone"], "side": col["stone_side"], "top": col["soil"], "bottom": col["stone_under"], "back": col["stone_side"]},
		"stone": Prim.stone(col),
		"warm": pl.get("warm", Plan.WARM), "shop_c": pl.get("shop", Plan.SHOP),
		"inside": ctx.c(INSIDE), "sign": SIGN,
	})
	return L


## The a ranges where the riser behind the street is open (cuts that reach behind the street's
## inner edge on this tier, and the hall fronts standing on the street), each widened by
## GAP_MARGIN and merged.
static func _gaps(d: Dictionary, face: String, m: int, y: float, r_in: float) -> Array:
	var out: Array = []
	for c in Plan.items_d(d, "cuts"):
		if String(c.get("face", "")) != face or int(c.get("m0", 0)) > m or int(c.get("m1", -1)) < m:
			continue
		var dist := r_in
		for e in c.get("dist_by_m", []):
			if e is Array and e.size() >= 3 and int(e[0]) == m:
				dist = minf(float(e[1]), float(e[2]))
		if dist < r_in - 0.1:
			var a0 := float(c.get("a0", 0.0))
			var a1 := float(c.get("a1", 0.0))
			out.append(Vector2(minf(a0, a1) - GAP_MARGIN, maxf(a0, a1) + GAP_MARGIN))
	for h in Plan.items_d(d, "halls"):
		if absf(float(h.get("y0", -1e9)) - y) > 0.5:
			continue
		var xr = h.get("x", null)
		if not (xr is Array) or xr.size() < 2:
			continue
		var zf := float(h.get("z_front", 0.0))
		var q0 := Plan.AR_d(d, face, Vector2(float(xr[0]), zf))
		var q1 := Plan.AR_d(d, face, Vector2(float(xr[1]), zf))
		if absf(q0.y - r_in) > 3.0:
			continue
		out.append(Vector2(minf(q0.x, q1.x) - GAP_MARGIN, maxf(q0.x, q1.x) + GAP_MARGIN))
	return _merge(out)


## Where a stair band or a bridge meets the street (nothing free-standing goes there).
static func _mouths(d: Dictionary, face: String, sid: String) -> Array:
	var out: Array = []
	var bands := Plan.table_d(d, "bands")
	var bw := float(bands.get("width", 0.0)) * 0.5 + 1.0
	for run in bands.get("runs", []):
		if String(run.get("face", "")) == face and (run.get("stops", []) as Array).has(sid):
			out.append(Vector2(float(run["a"]) - bw, float(run["a"]) + bw))
	for br in Plan.items_d(d, "bridges"):
		if String(br.get("to", "")) != sid and String(br.get("from", "")) != sid:
			continue
		var rc = br.get("rect", null)
		if rc is Array and rc.size() >= 4:
			var q0 := Plan.AR_d(d, face, Vector2(float(rc[0]), float(rc[2])))
			var q1 := Plan.AR_d(d, face, Vector2(float(rc[1]), float(rc[3])))
			out.append(Vector2(minf(q0.x, q1.x) - 1.0, maxf(q0.x, q1.x) + 1.0))
	return _merge(out)


## Shop clusters of the whole street, from every shop front on it (not only the piece's): runs of
## fronts that touch. {a0, a1, bounds: [a of every boundary], id}.
static func _clusters(d: Dictionary, face: String, sid: String) -> Array:
	var fronts: Array = []
	for sh in Plan.items_d(d, "shops"):
		if String(sh.get("floor", "")) != sid or not (sh.get("p0", null) is Array) or not (sh.get("p1", null) is Array):
			continue
		var q0 := Plan.AR_d(d, face, Vector2(float(sh["p0"][0]), float(sh["p0"][2])))
		var q1 := Plan.AR_d(d, face, Vector2(float(sh["p1"][0]), float(sh["p1"][2])))
		fronts.append(Vector2(minf(q0.x, q1.x), maxf(q0.x, q1.x)))
	fronts.sort_custom(func(p, q): return p.x < q.x)
	var out: Array = []
	for f in fronts:
		var fv: Vector2 = f
		if not out.is_empty() and fv.x - float(out[-1]["a1"]) < CLUSTER_TOL:
			out[-1]["a1"] = maxf(float(out[-1]["a1"]), fv.y)
			(out[-1]["bounds"] as Array).append(fv.y)
		else:
			out.append({"a0": fv.x, "a1": fv.y, "bounds": [fv.x, fv.y]})
	for c in out:
		c["id"] = "%s cluster %d" % [sid, roundi(float(c["a0"]))]
	return out


## The beds of one garden run: lengths and gaps by seed, from the run's start.
static func _beds(d: Dictionary, sid: String, rn: Vector2) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.seed_d(d, "%s beds %d" % [sid, roundi(rn.x)], 0)
	var a := rn.x + rng.randf_range(0.0, 2.0)
	while a < rn.y - BED_MIN:
		var a1 := minf(a + rng.randf_range(float(BED_LEN[0]), float(BED_LEN[1])), rn.y)
		if a1 - a >= BED_MIN:
			out.append({"a0": a, "a1": a1, "id": "%s bed %d" % [sid, roundi(a)]})
		a = a1 + rng.randf_range(float(BED_GAP[0]), float(BED_GAP[1]))
	return out


static func _merge(rs: Array) -> Array:
	rs.sort_custom(func(p, q): return p.x < q.x)
	var out: Array = []
	for r in rs:
		var v: Vector2 = r
		if not out.is_empty() and v.x <= (out[-1] as Vector2).y:
			out[-1] = Vector2((out[-1] as Vector2).x, maxf((out[-1] as Vector2).y, v.y))
		else:
			out.append(v)
	return out


## The range rn minus every range in cut (merged), as a list of ranges.
static func _minus(rn: Vector2, cut: Array) -> Array:
	var out: Array = []
	var a := rn.x
	for c in _merge(cut.duplicate()):
		var v: Vector2 = c
		if v.y <= a:
			continue
		if v.x >= rn.y:
			break
		if v.x > a:
			out.append(Vector2(a, v.x))
		a = maxf(a, v.y)
	if a < rn.y:
		out.append(Vector2(a, rn.y))
	return out


## [s0, s1] clipped to the piece, extended by SEAM where the clip cut it; x >= y when empty.
static func _seg(ctx, s0: float, s1: float) -> Vector2:
	var c: Vector2 = ctx.clip_a(s0, s1)
	if c.x >= c.y:
		return c
	return Vector2(c.x - (SEAM if c.x > s0 + 0.01 else 0.0), c.y + (SEAM if c.y < s1 - 0.01 else 0.0))


static func _in_clip(ctx, a: float) -> bool:
	return a >= float(ctx.a_clip.x) and a < float(ctx.a_clip.y)


static func _block(ctx, L: Dictionary, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float) -> void:
	ctx.blockers.append({"f": String(L["face"]), "a": [minf(a0, a1), maxf(a0, a1)], "r": [minf(r0, r1), maxf(r0, r1)], "y": [y0, y1]})


## A closed slab on the battered riser rs between a0..a1, dy0..dy1 above its foot and out0..out1
## in front of its face (out0 < 0 sinks it into the wall). Follows the batter.
static func _wslab(b, L: Dictionary, a0: float, a1: float, dy0: float, dy1: float, out0: float, out1: float, pal) -> void:
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	Prim.hexa(b, [Prim.on_riser(fr, rs, a0, dy0, out0), Prim.on_riser(fr, rs, a1, dy0, out0), Prim.on_riser(fr, rs, a1, dy0, out1), Prim.on_riser(fr, rs, a0, dy0, out1),
		Prim.on_riser(fr, rs, a0, dy1, out0), Prim.on_riser(fr, rs, a1, dy1, out0), Prim.on_riser(fr, rs, a1, dy1, out1), Prim.on_riser(fr, rs, a0, dy1, out1)],
		pal, rs["n"], dy0 > 0.01)


## A flat panel on the riser (a0..a1, dy0..dy1, `out` in front of the face), facing out. Only for
## shapes inside a lit window: the pane and the riser stand right behind them, so their back can
## never be seen (one quad instead of prim.two_sided's closed slab, a sixth of the vertices).
static func _wpanel(b, L: Dictionary, a0: float, a1: float, dy0: float, dy1: float, out: float, col: Color) -> void:
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	b.quad(Prim.on_riser(fr, rs, a0, dy0, out), Prim.on_riser(fr, rs, a1, dy0, out),
		Prim.on_riser(fr, rs, a1, dy1, out), Prim.on_riser(fr, rs, a0, dy1, out), col, rs["n"])


static func _yaw(v: Vector3) -> float:
	return atan2(v.x, v.z)


static func _spot(ctx, p: Vector3, dir: Vector3, kind: String) -> void:
	if ctx.spots.size() >= SPOTS_MAX:
		return
	ctx.spots.append({"p": p, "yaw": _yaw(dir), "kind": kind})


static func _rng(ctx, id: String, salt) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.seed_d(ctx.data, id, salt)
	return rng


static func _stat(ctx, k: String, v: float) -> void:
	var key := StringName("street_stats")
	var s: Dictionary = ctx.get_meta(key) if ctx.has_meta(key) else {}
	s[k] = float(s.get(k, 0.0)) + v
	ctx.set_meta(key, s)


static func _verts(b) -> int:
	if b == null:
		return 0
	return b.surf.size() + b.win.size() + b.glowbuf.size() + b.over.size()


# -------------------------------------------------------------------------------------------
# build: arcade, beds, edge planters, cluster pools

static func build(b, ctx) -> void:
	var t0 := Time.get_ticks_usec()
	var v0 := _verts(b) + _verts(ctx.near)
	var L := _layout(ctx)
	if L.is_empty():
		return
	var fr: Prim.Fr = L["fr"]
	var y := float(L["y"])
	var r_in := float(L["r_in"])
	var r_af := float(L["r_af"])
	var rs: Dictionary = L["rs"]
	var lean := float(rs["lean"])
	var halo_p := PackedVector3Array()
	var halo_r := PackedFloat32Array()
	var halo_f := PackedFloat32Array()
	var n_piers := 0
	var n_plants := 0
	for cl in L["clusters"]:
		var c0 := float(cl["a0"])
		var c1 := float(cl["a1"])
		var sg := _seg(ctx, c0 - END_PAST, c1 + END_PAST)
		if sg.x >= sg.y:
			continue
		# the roof slab: from inside the riser out to the fascia, its underside the soffit
		var r_back := r_in - lean * ROOF_TOP - 0.25
		Prim.lbox(b, fr, sg.x, sg.y, r_back, r_af - FASCIA_IN + 0.05, y + SOFFIT_H, y + ROOF_TOP, L["roof"])
		# the fascia: the band that carries the names, standing above the roof as its bed's lip
		var sf := _seg(ctx, c0 - END_PAST - 0.1, c1 + END_PAST + 0.1)
		Prim.lbox(b, fr, sf.x, sf.y, r_af - FASCIA_IN, r_af + FASCIA_OUT, y + SOFFIT_H, y + FASCIA_TOP, L["fascia"])
		Prim.planter_lip(b, fr.p(sf.x, r_af - (FASCIA_IN - FASCIA_OUT) * 0.5, y + FASCIA_TOP), fr.p(sf.y, r_af - (FASCIA_IN - FASCIA_OUT) * 0.5, y + FASCIA_TOP),
			FASCIA_IN + FASCIA_OUT, L["fascia"], 0.1, 0.05)
		# the return walls closing the fascia's planted bed at the cluster's ends
		for e in [[c0 - END_PAST - 0.1, sf.x], [c1 + END_PAST + 0.1, sf.y]]:
			if absf(float(e[0]) - float(e[1])) < 0.02:
				var ea := float(e[0])
				var sgn := 1.0 if ea < (c0 + c1) * 0.5 else -1.0
				Prim.lbox(b, fr, ea, ea + sgn * 0.35, r_back + 0.2, r_af - FASCIA_IN + 0.05, y + ROOF_TOP - 0.05, y + FASCIA_TOP - 0.1, L["fascia"])
		# piers on the arcade line at every shop boundary, pilasters on the riser behind them
		for ba in cl["bounds"]:
			var a := float(ba)
			if not _in_clip(ctx, a):
				continue
			Prim.pier(b, fr, a, r_af, y, y + SOFFIT_H + 0.1, L["pier"], PIER_W, PIER_D, PIER_BASE)
			_wslab(b, L, a - PILASTER_W * 0.5, a + PILASTER_W * 0.5, 0.0, SOFFIT_H + 0.1, -0.05, PILASTER_OUT, L["stone"])
			_block(ctx, L, a - PIER_W * 0.62, a + PIER_W * 0.62, r_af - PIER_D - 0.1, r_af + 0.1, y, y + SOFFIT_H)
			n_piers += 1
		# the planted roof: a bed behind the fascia, low plants and a few low palms
		var pc: Vector2 = ctx.clip_a(c0 - END_PAST + 0.4, c1 + END_PAST - 0.4)
		if pc.y - pc.x > 1.5:
			var r_lo := r_in - lean * (ROOF_TOP + 0.4) + 0.3
			var r_hi := r_af - FASCIA_IN - 0.15
			var rc := (r_lo + r_hi) * 0.5
			var rng := _rng(ctx, "%s roof %d" % [String(cl["id"]), roundi(pc.x)], 1)
			var res := Flora.clump({"fern": 3, "shrub": 2, "flowers": 1, "palm_low": 1.0, "banana": 1.2},
				{"line": [fr.p(pc.x, rc, y + ROOF_TOP), fr.p(pc.y, rc, y + ROOF_TOP)], "w": r_hi - r_lo, "out": fr.n, "uplit": 0.3}, rng, 1.8)
			Flora.merge(ctx.flora, res["rows"])
			n_plants += int(res["n"])
			for lp in res["lamps"]:
				Light.uplight(b, ctx, lp, L["warm"], {"wall_r": r_in, "lip_r": r_af + FASCIA_OUT, "lip_y": y + FASCIA_TOP, "k": 0.16})
				halo_p.append(lp + Vector3(0.0, 0.2, 0.0))
				halo_r.append(0.3)
				halo_f.append(lp.y)
		# one warm pool on the walk in front of the cluster, stretched along it
		var mid := (c0 + c1) * 0.5
		if _in_clip(ctx, mid):
			var half := (c1 - c0) * 0.5 + 1.5
			Light.pool(b, fr.p(mid, r_af + 2.2, y), fr.t * half, fr.n * 2.6, L["shop_c"], 0.3)
	# the garden runs: beds against the riser foot, planted in clumps, uplit low
	var n_beds := 0
	for bd in L["beds"]:
		var a0 := float(bd["a0"])
		var a1 := float(bd["a1"])
		if not _in_clip(ctx, (a0 + a1) * 0.5):
			continue
		n_beds += 1
		Prim.lbox(b, fr, a0, a1, r_in - 0.35, r_in + BED_D, y - Prim.SINK, y + BED_H, L["bed"], false)
		Prim.planter_lip(b, fr.p(a0, r_in + BED_D - 0.14, y + BED_H), fr.p(a1, r_in + BED_D - 0.14, y + BED_H), 0.28, L["fascia"])
		_block(ctx, L, a0, a1, r_in, r_in + BED_D + 0.1, y, y + 1.3)
		var rng2 := _rng(ctx, String(bd["id"]), 1)
		var rb := r_in + BED_D * 0.5 + 0.1
		var res2 := Flora.clump({"fern": 3, "shrub": 2, "banana": 1.5, "palm_tall": 0.8, "flowers": 1.0},
			{"line": [fr.p(a0 + 0.4, rb, y + BED_H), fr.p(a1 - 0.4, rb, y + BED_H)], "w": BED_D - 0.5, "out": fr.n, "uplit": 0.5}, rng2, 1.3)
		Flora.merge(ctx.flora, res2["rows"])
		n_plants += int(res2["n"])
		for lp in res2["lamps"]:
			Light.uplight(b, ctx, lp, L["warm"], {"wall_r": r_in, "lip_r": r_in + BED_D, "lip_y": y + BED_H})
			halo_p.append(lp + Vector3(0.0, 0.2, 0.0))
			halo_r.append(0.3)
			halo_f.append(lp.y)
	# the edge planters: coping on both walls, clumps with palms and curtains of vines over the edge
	var n_edge := _edge_planters(b, ctx, L, halo_p, halo_r, halo_f)
	n_plants += int(n_edge)
	if not halo_p.is_empty():
		Light.halo_rows(ctx, halo_p, halo_r, L["warm"], 0.5, {"floor": halo_f})
	_stat(ctx, "build_ms", (Time.get_ticks_usec() - t0) / 1000.0)
	_stat(ctx, "verts", float(_verts(b) + _verts(ctx.near) - v0))
	_stat(ctx, "piers", n_piers)
	_stat(ctx, "beds", n_beds)
	_stat(ctx, "plants", n_plants)


## Coping, plants and uplights of the piece's own edge planters (street_planters: closed boxes in
## the shell). Returns the plant count.
static func _edge_planters(b, ctx, L: Dictionary, halo_p: PackedVector3Array, halo_r: PackedFloat32Array, halo_f: PackedFloat32Array) -> int:
	var d: Dictionary = ctx.data
	var fr: Prim.Fr = L["fr"]
	var face := String(L["face"])
	var m := int(L["m"])
	var below := float(L["y"]) - Plan.lv_d(d, m - 1)
	var n := 0
	for sp in Plan.owned_d(d, ctx.piece, "street_planters"):
		var xs = sp.get("x", null)
		var zs = sp.get("z", null)
		var ys = sp.get("y", null)
		if not (xs is Array and zs is Array and ys is Array):
			continue
		var q0: Vector2 = ctx.AR(Vector2(float(xs[0]), float(zs[0])))
		var q1: Vector2 = ctx.AR(Vector2(float(xs[1]), float(zs[1])))
		var a0 := minf(q0.x, q1.x)
		var a1 := maxf(q0.x, q1.x)
		var r0 := minf(q0.y, q1.y)
		var r1 := maxf(q0.y, q1.y)
		var top := float(ys[1])
		if a1 - a0 < 1.0:
			continue
		# coping on the walk side and on the drop side
		Prim.planter_lip(b, fr.p(a0, r0 + 0.15, top), fr.p(a1, r0 + 0.15, top), 0.3, L["fascia"])
		Prim.planter_lip(b, fr.p(a0, r1 - 0.15, top), fr.p(a1, r1 - 0.15, top), 0.3, L["fascia"])
		var rng := _rng(ctx, "%s edge %d" % [String(L["sid"]), roundi(a0)], 1)
		var rc := (r0 + r1) * 0.5
		var where := {"line": [fr.p(a0 + 0.3, rc, top), fr.p(a1 - 0.3, rc, top)], "w": r1 - r0 - 0.4, "out": Plan.out_n_d(d, face),
			"uplit": 0.4, "drop": 4.5}
		if below > EDGE_RISER_MIN:
			where["riser"] = below
		var res := Flora.clump({"fern": 3, "shrub": 2, "flowers": 1.2, "banana": 1.0, "palm_tall": 0.7, "vine": 2.5}, where, rng, 1.5)
		Flora.merge(ctx.flora, res["rows"])
		n += int(res["n"])
		for lp in res["lamps"]:
			Light.uplight(b, ctx, lp, L["warm"], {"lip_y": top})
			halo_p.append(lp + Vector3(0.0, 0.2, 0.0))
			halo_r.append(0.3)
			halo_f.append(lp.y)
	return n


# -------------------------------------------------------------------------------------------
# shop: one front in the arcade's back wall

static func shop(b, ctx, s: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var v0 := _verts(b) + _verts(ctx.near)
	var L := _layout(ctx)
	if L.is_empty():
		return
	var e: Dictionary = Patterns.shop_front(ctx, s)
	if e.is_empty():
		return
	var near = ctx.near if ctx.near != null else b
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	var nw: Vector3 = rs["n"]
	var y := float(L["y"])
	var r_af := float(L["r_af"])
	var col: Dictionary = L["col"]
	var a0 := float(e["a"][0])
	var a1 := float(e["a"][1])
	var am := (a0 + a1) * 0.5
	var front := String(e.get("front", "wide"))
	var kind := String(e.get("kind", ""))
	var doors: Array = e.get("doors", [])
	var dw := float(e.get("door_w", 1.4))
	var rng := _rng(ctx, "%s shop %d" % [String(L["sid"]), roundi(a0)], "front")
	var inten := rng.randf_range(0.68, 0.92)
	# the stone transom ledge over the front, between the pilasters
	_wslab(b, L, a0 + PILASTER_W * 0.5 - 0.05, a1 - PILASTER_W * 0.5 + 0.05, float(LEDGE_Y[0]), float(LEDGE_Y[1]), -0.05, 0.26, L["stone"])
	# the doors
	var door_spans: Array = []
	for da in doors:
		var a := float(da)
		var dl := Prim.door_leaf(near, Prim.on_riser(fr, rs, a, 0.0), fr.t, nw, dw, DOOR_H, col, 0.3)
		Light.lit_window(b, dl["transom"], nw, "transom")
		door_spans.append(Vector2(a - dw * 0.5 - 0.3, a + dw * 0.5 + 0.3))
	# the windows: the wall between the pilasters and the door surrounds
	var w0 := a0 + PILASTER_W * 0.5 + 0.25
	var w1 := a1 - PILASTER_W * 0.5 - 0.25
	var sill := CAFE_SILL if front == "cafe" else WIN_SILL
	var spans: Array = []
	if front == "kiosk":
		spans = _kiosk_front(b, near, ctx, L, a0, a1, doors, inten)
	else:
		for sp in _minus(Vector2(w0, w1), door_spans):
			var v: Vector2 = sp
			if v.y - v.x >= 0.9:
				spans.append(Vector2(v.x + 0.15, v.y - 0.15))
	for sp in spans:
		var v2: Vector2 = sp
		if front == "kiosk":
			continue
		_glazing(b, near, L, v2.x, v2.y, sill, WIN_HEAD, inten, front == "cafe")
		# the stall under the window
		_wslab(b, L, v2.x - 0.1, v2.y + 0.1, 0.0, sill, -0.05, 0.22, L["stone"])
		_interior(b, ctx, L, rng, kind, front, v2.x, v2.y, sill)
	# the name over the front, on the fascia
	var nm := String(e.get("name", ""))
	if nm != "":
		var room := (a1 - a0) - 1.6
		var wl := Letters.width(nm, NAME_H, {})
		var wide := minf(1.0, room / maxf(wl, 0.01))
		var tl := Time.get_ticks_usec()
		_name(b, ctx, nm, fr.p(am, r_af + FASCIA_OUT + 0.02, y + NAME_Y), fr.n, NAME_H, L["sign"], wide)
		_stat(ctx, "letters_ms", (Time.get_ticks_usec() - tl) / 1000.0)
	# a maroon awning hung from the fascia between the piers
	if bool(e.get("awning", false)):
		Prim.awning(b, fr.p(am, r_af + FASCIA_OUT, y + AWNING_TOP), fr.t, fr.n, (a1 - a0) - PIER_W - 0.3, col, AWNING_DROP, AWNING_REACH, 0.38)
	# the front stands out of the riser: keep the walker off it
	_block(ctx, L, a0, a1, float(L["r_in"]), float(L["r_in"]) + (KIOSK_D + 0.1 if front == "kiosk" else 0.35), y, y + 3.5)
	_stat(ctx, "shop_ms", (Time.get_ticks_usec() - t0) / 1000.0)
	_stat(ctx, "verts", float(_verts(b) + _verts(ctx.near) - v0))
	_stat(ctx, "shops", 1.0)
	_stat(ctx, "front_" + front, 1.0)


## Upper-case letters as press/letters.gd draws them (one flat front face, the anchor the baseline
## centre), with each glyph's shapes kept per job: the names of a piece share most of their
## letters, and building the arcs is what costs. `wide` is rounded down to 1/20.
static func _name(b, ctx, text: String, anchor: Vector3, n: Vector3, h: float, col: Color, wide: float) -> void:
	var key := StringName("street_glyphs")
	var cache: Dictionary = ctx.get_meta(key) if ctx.has_meta(key) else {}
	if not ctx.has_meta(key):
		ctx.set_meta(key, cache)
	var k := clampf(floorf(wide * 20.0 + 0.001) / 20.0, 0.3, 1.0)
	var opts := {"wide": k}
	var tr := float(Letters.TRACK) * h
	var w := Letters.width(text, h, opts)
	var right := Vector3.UP.cross(n).normalized()
	var up := n.cross(right).normalized()
	var x := -w * 0.5
	for i in text.length():
		var ch := text[i]
		var gk := "%s|%.2f|%.2f" % [ch, h, k]
		if not cache.has(gk):
			cache[gk] = [_coarse(Letters.glyph_shapes(ch, h, opts)), Letters.width(ch, h, opts)]
		var g: Array = cache[gk]
		var o := anchor + right * x
		for poly: PackedVector2Array in g[0]:
			if poly.size() == 4:
				b.quad(o + right * poly[0].x + up * poly[0].y, o + right * poly[1].x + up * poly[1].y,
					o + right * poly[2].x + up * poly[2].y, o + right * poly[3].x + up * poly[3].y, col, n)
			else:
				var pts := PackedVector3Array()
				for v in poly:
					pts.append(o + right * v.x + up * v.y)
				b.poly(pts, col, n)
		x += float(g[1]) + tr


## Glyph shapes with the arcs' segments joined in threes: letters.gd draws a bowl as 40 quads, more
## than a 0.6 m letter needs; a run of quads that share an edge becomes one quad per three.
static func _coarse(polys: Array) -> Array:
	var out: Array = []
	var run := 0
	for poly: PackedVector2Array in polys:
		if poly.size() == 4 and not out.is_empty() and run < 3:
			var prev: PackedVector2Array = out[-1]
			if prev.size() == 4 and prev[3].distance_to(poly[0]) < 1e-4 and prev[2].distance_to(poly[1]) < 1e-4:
				prev[2] = poly[2]
				prev[3] = poly[3]
				out[-1] = prev
				run += 1
				continue
		out.append(poly)
		run = 1
	return out


## A lit shop window from a0 to a1 (a), sill dy0 to head dy1 above the street, on the riser: the
## warm pane in the window buffer and its spill (mid), the frame (mid), mullions and a transom
## bar (near).
static func _glazing(b, near, L: Dictionary, a0: float, a1: float, dy0: float, dy1: float, inten: float, cafe: bool) -> void:
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	var nw: Vector3 = rs["n"]
	var col: Dictionary = L["col"]
	var w := a1 - a0
	var cols := maxi(1, roundi(w / MULL_STEP))
	var quad := [Prim.on_riser(fr, rs, a0, dy0, PANE_OUT), Prim.on_riser(fr, rs, a1, dy0, PANE_OUT),
		Prim.on_riser(fr, rs, a1, dy1, PANE_OUT), Prim.on_riser(fr, rs, a0, dy1, PANE_OUT)]
	Light.lit_window(b, quad, nw, {"wide": true, "color": L["shop_c"], "cols": cols, "rows": 2, "bar": 0.022,
		"intensity": inten + (0.06 if cafe else 0.0), "bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.1})
	Light.spill(b, quad, nw, 0.12)
	# the frame: four closed bars round the opening, corners overlapping
	var hf := FRAME_W * 0.5
	var iron: Color = col["iron"]
	Prim.bar(b, Prim.on_riser(fr, rs, a0 - hf, dy0 - hf, FRAME_OUT), Prim.on_riser(fr, rs, a0 - hf, dy1 + hf, FRAME_OUT), FRAME_W, FRAME_W, iron)
	Prim.bar(b, Prim.on_riser(fr, rs, a1 + hf, dy0 - hf, FRAME_OUT), Prim.on_riser(fr, rs, a1 + hf, dy1 + hf, FRAME_OUT), FRAME_W, FRAME_W, iron)
	Prim.bar(b, Prim.on_riser(fr, rs, a0 - FRAME_W, dy1 + hf, FRAME_OUT), Prim.on_riser(fr, rs, a1 + FRAME_W, dy1 + hf, FRAME_OUT), FRAME_W, FRAME_W, iron)
	Prim.bar(b, Prim.on_riser(fr, rs, a0 - FRAME_W, dy0 - hf, FRAME_OUT), Prim.on_riser(fr, rs, a1 + FRAME_W, dy0 - hf, FRAME_OUT), FRAME_W, FRAME_W, iron)
	# mullions and one transom bar (near)
	for k in range(1, cols):
		var a := a0 + w * float(k) / float(cols)
		Prim.bar(near, Prim.on_riser(fr, rs, a, dy0, MULL_OUT), Prim.on_riser(fr, rs, a, dy1, MULL_OUT), 0.06, 0.06, iron)
	var ty := dy0 + (dy1 - dy0) * 0.74
	Prim.bar(near, Prim.on_riser(fr, rs, a0, ty, MULL_OUT), Prim.on_riser(fr, rs, a1, ty, MULL_OUT), 0.06, 0.06, iron)


## Two or three dark shapes inside a lit window (goods or people), drawn as thin two-sided panels
## between the pane and the mullions; a cafe gets seated guests and hanging lamps.
static func _interior(b, ctx, L: Dictionary, rng: RandomNumberGenerator, kind: String, front: String, a0: float, a1: float, sill: float) -> void:
	var dark: Color = L["inside"]
	var w := a1 - a0
	if front == "cafe":
		var n := maxi(1, floori(w / 1.9))
		for g in n:
			var gu := a0 + (float(g) + 0.5) * w / float(n) + rng.randf_range(-0.25, 0.25)
			if rng.randf() < 0.75:
				# a seated guest: shoulders and head, and the table's edge beside
				_trap(b, L, gu, 0.62, 0.48, sill, 1.35, dark)
				_wpanel(b, L, gu - 0.12, gu + 0.12, 1.4, 1.66, INSIDE_OUT, dark)
			_wpanel(b, L, gu + 0.42, gu + 1.05, sill, 1.0, INSIDE_OUT, dark)
		var hot: Color = ctx.palette.get("hot_core", Plan.HOT_CORE)
		var nl := maxi(1, floori(w / 2.4))
		for g in nl:
			var lu := a0 + (float(g) + 0.5) * w / float(nl)
			_trap(b, L, lu, 0.5, 0.2, 3.15, 3.4, hot)
		return
	var n2 := 2 if w < 2.6 else rng.randi_range(2, 3)
	var people := kind in ["hatter", "glover", "haberdasher", "shoe shop", "photographer", "optician", "tailor"]
	for g in n2:
		var gu := a0 + (float(g) + 0.5) * w / float(n2) + rng.randf_range(-0.2, 0.2) * w / float(n2)
		var pick := rng.randf()
		if pick < (0.55 if people else 0.3):
			# a figure or a dressed stand: body and head
			var hh := rng.randf_range(0.85, 1.05)
			_trap(b, L, gu, 0.56, 0.38, sill, sill + hh, dark)
			_wpanel(b, L, gu - 0.12, gu + 0.12, sill + hh + 0.05, sill + hh + 0.31, INSIDE_OUT, dark)
		elif pick < 0.8:
			# a shelf of goods: a tall block with a notch of light between its two parts
			var sw := rng.randf_range(0.7, 1.1)
			var sh := rng.randf_range(1.2, 2.2)
			_wpanel(b, L, gu - sw * 0.5, gu + sw * 0.5, sill, sill + sh * 0.55, INSIDE_OUT, dark)
			_wpanel(b, L, gu - sw * 0.5, gu + sw * 0.5, sill + sh * 0.65, sill + sh, INSIDE_OUT, dark)
		else:
			# a low display case with one tall thing on it
			_wpanel(b, L, gu - 0.7, gu + 0.7, sill, sill + 0.45, INSIDE_OUT, dark)
			_trap(b, L, gu + rng.randf_range(-0.3, 0.3), 0.3, 0.1, sill + 0.45, sill + rng.randf_range(0.9, 1.4), dark)


## A trapezoid panel inside a window: bottom width wb, top width wt, from dy0 to dy1, centred on a.
static func _trap(b, L: Dictionary, a: float, wb: float, wt: float, dy0: float, dy1: float, col: Color) -> void:
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	b.quad(Prim.on_riser(fr, rs, a - wb * 0.5, dy0, INSIDE_OUT), Prim.on_riser(fr, rs, a + wb * 0.5, dy0, INSIDE_OUT),
		Prim.on_riser(fr, rs, a + wt * 0.5, dy1, INSIDE_OUT), Prim.on_riser(fr, rs, a - wt * 0.5, dy1, INSIDE_OUT), col, rs["n"])


## The kiosk front: a booth standing out of the wall on the side away from the door, with a lit
## counter window and a little roof; the rest of the bay stays plain stone. Returns [].
static func _kiosk_front(b, near, ctx, L: Dictionary, a0: float, a1: float, doors: Array, inten: float) -> Array:
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	var y := float(L["y"])
	var r_in := float(L["r_in"])
	var col: Dictionary = L["col"]
	var da := float(doors[0]) if not doors.is_empty() else a0
	# the booth on the half of the bay away from the door
	var bc := (da + a1) * 0.5 + 0.4 if da < (a0 + a1) * 0.5 else (a0 + da) * 0.5 - 0.4
	var hw := KIOSK_W * 0.5
	var body := {"front": ctx.c(KIOSK_BODY), "side": col["stone_side"], "top": col["stone_top"], "bottom": col["stone_under"], "back": col["stone_side"]}
	var r_b := r_in - 0.3
	Prim.lbox(b, fr, bc - hw, bc + hw, r_b, r_in + KIOSK_D, y - Prim.SINK, y + KIOSK_H, body, false)
	Prim.lbox(b, fr, bc - hw - 0.25, bc + hw + 0.25, r_b, r_in + KIOSK_D + 0.4, y + KIOSK_H, y + KIOSK_H + 0.22, L["fascia"])
	var rf := r_in + KIOSK_D + 0.02
	var q := [fr.p(bc - hw + 0.35, rf, y + 1.05), fr.p(bc + hw - 0.35, rf, y + 1.05), fr.p(bc + hw - 0.35, rf, y + 2.15), fr.p(bc - hw + 0.35, rf, y + 2.15)]
	Light.lit_window(b, q, fr.n, {"wide": true, "color": L["shop_c"], "cols": 2, "rows": 1, "bar": 0.03, "intensity": inten, "bottom_boost": 0.3, "top_dim": 0.1})
	Light.spill(b, q, fr.n, 0.14, {"floor_y": y})
	# the counter shelf under the window
	Prim.lbox(near, fr, bc - hw + 0.25, bc + hw - 0.25, r_in + KIOSK_D - 0.05, r_in + KIOSK_D + 0.3, y + 0.98, y + 1.06, L["stone"])
	return []


# -------------------------------------------------------------------------------------------
# furniture: lamps, pier lanterns, benches, cafe terraces, kiosk, clock, figure spots

static func furniture(b, ctx) -> void:
	var t0 := Time.get_ticks_usec()
	var v0 := _verts(b) + _verts(ctx.near)
	var L := _layout(ctx)
	if L.is_empty():
		return
	var near = ctx.near if ctx.near != null else b
	var st: Dictionary = L["st"]
	var fr: Prim.Fr = L["fr"]
	var y := float(L["y"])
	var r_in := float(L["r_in"])
	var r_af := float(L["r_af"])
	var col: Dictionary = L["col"]
	var warm: Color = L["warm"]
	var halo_p := PackedVector3Array()
	var halo_r := PackedFloat32Array()
	var halo_f := PackedFloat32Array()
	var keep: Array = []        # a positions of things the clock keeps away from
	# street lamps by the edge planter (patterns: runs of 3-6, about 15 m apart, then a dark gap)
	for lm in st.get("lamps", []):
		var p: Vector3 = lm["p"]
		var a := float(lm["a"])
		var r := float(lm["r"])
		var c := Prim.lantern(b, p, col, LAMP_H)
		halo_p.append(c)
		halo_r.append(0.5)
		halo_f.append(y)
		Light.pool(b, p, fr.t * 4.2, fr.n * 1.9, warm, 0.26)
		_block(ctx, L, a - 0.25, a + 0.25, r - 0.25, r + 0.25, y, y + LAMP_H)
		keep.append(a)
	# lanterns on the arcade piers: both ends of a cluster, some of the piers between
	for cl in L["clusters"]:
		var bounds: Array = cl["bounds"]
		for i in bounds.size():
			var a := float(bounds[i])
			if not _in_clip(ctx, a):
				continue
			var ends := i == 0 or i == bounds.size() - 1
			var rng := _rng(ctx, "%s pier %d" % [String(L["sid"]), roundi(a * 10.0)], 0)
			if not ends and rng.randf() >= PIER_LAMP_P:
				continue
			var lc := Prim.lantern_wall(near, fr.p(a, r_af, y + PIER_LAMP_Y), fr.n, col, 0.35)
			halo_p.append(lc)
			halo_r.append(0.36)
			halo_f.append(y)
	# benches against the edge planter, facing the shops
	var n_bench := 0
	for bn in st.get("benches", []):
		var p: Vector3 = bn["p"]
		var a := float(bn["a"])
		var r := float(bn["r"])
		Prim.bench(near, p, fr.t, col, 2.0)
		_block(ctx, L, a - 1.05, a + 1.05, r - 0.3, r + 0.3, y, y + 0.6)
		keep.append(a)
		n_bench += 1
	# palm islands in the dark gaps between lamp runs (patterns), against the edge planter
	for isl in st.get("islands", []):
		_island(b, ctx, L, isl)
		keep.append(float(isl["a"]))
	# cafe terraces: a table with two chairs under each cream umbrella
	var n_tab := 0
	for um in st.get("umbrellas", []):
		var p: Vector3 = um["p"]
		var a := float(um["a"])
		var r := float(um["r"])
		Prim.umbrella(b, p, col)
		Prim.table_set(near, p, fr.t, col, 2)
		_block(ctx, L, a - 0.45, a + 0.45, r - 0.45, r + 0.45, y, y + 1.0)
		keep.append(a)
		n_tab += 1
		var rng := _rng(ctx, "%s table %d" % [String(L["sid"]), roundi(a * 10.0)], 0)
		for sg in [-1.0, 1.0]:
			if rng.randf() < 0.7:
				_spot(ctx, p + fr.t * (0.78 * float(sg)), -fr.t * float(sg), "sit")
	for mo in L["mouths"]:
		keep.append((mo as Vector2).x)
		keep.append((mo as Vector2).y)
	# one free kiosk and one post clock per piece
	var n_kiosk := _free_kiosk(b, near, ctx, L)
	var n_clock := _clock(b, ctx, L, keep, halo_p, halo_r, halo_f)
	if not halo_p.is_empty():
		Light.halo_rows(ctx, halo_p, halo_r, warm, 0.6, {"floor": halo_f})
	_spots(ctx, L)
	_stat(ctx, "furn_ms", (Time.get_ticks_usec() - t0) / 1000.0)
	_stat(ctx, "verts", float(_verts(b) + _verts(ctx.near) - v0))
	var s: Dictionary = ctx.get_meta(StringName("street_stats")) if ctx.has_meta(StringName("street_stats")) else {}
	ctx.note("street %s: %d shops (wide %d, double %d, kiosk %d, cafe %d), %d piers, %d beds, %d plants, %d lamps, %d palm islands, %d benches, %d tables, %d kiosk, %d clock, %d blockers, %d spots; %d verts; build %.1f ms, shops %.1f ms (letters %.1f), furniture %.1f ms" % [
		String(L["sid"]), int(s.get("shops", 0)), int(s.get("front_wide", 0)), int(s.get("front_double", 0)), int(s.get("front_kiosk", 0)), int(s.get("front_cafe", 0)),
		int(s.get("piers", 0)), int(s.get("beds", 0)), int(s.get("plants", 0)), (st.get("lamps", []) as Array).size(), int(s.get("islands", 0)), n_bench, n_tab, n_kiosk, n_clock,
		ctx.blockers.size(), ctx.spots.size(), int(s.get("verts", 0)), float(s.get("build_ms", 0)), float(s.get("shop_ms", 0)), float(s.get("letters_ms", 0)), float(s.get("furn_ms", 0))])


## One palm island (patterns: a, r its centre, len along, depth across): a raised bed flush with
## the edge planter's inner face, two tall palms with ferns and a few flowers at their feet, lit
## from below (a low wash on the bed's walk face, a pool on the floor in front), a blocker.
static func _island(b, ctx, L: Dictionary, isl: Dictionary) -> void:
	var fr: Prim.Fr = L["fr"]
	var col: Dictionary = L["col"]
	var y := float(L["y"])
	var a := float(isl["a"])
	var r := float(isl["r"])
	var hl := float(isl.get("len", 3.2)) * 0.5
	var hd := float(isl.get("depth", 1.6)) * 0.5
	var top := y + ISLAND_H
	var warm: Color = L["warm"]
	var pal := {"front": col["stone"], "side": col["stone_side"], "top": ctx.c(Flora.G_LOW), "bottom": col["stone_under"], "back": col["stone_side"]}
	# the body reaches ISLAND_INTO into the edge planter's wall (meeting solids overlap)
	Prim.lbox(b, fr, a - hl, a + hl, r - hd, r + hd + ISLAND_INTO, y - Prim.SINK, top, pal, false)
	Prim.lbox(b, fr, a - hl - 0.06, a + hl + 0.06, r - hd - 0.04, r - hd + 0.24, top - 0.06, top + 0.1, L["stone"])
	var rng := _rng(ctx, "%s island %d" % [String(L["sid"]), roundi(a * 10.0)], 0)
	var palms := PackedVector3Array()
	var ph := PackedFloat32Array()
	for sg in [-1.0, 1.0]:
		palms.append(fr.p(a + float(sg) * rng.randf_range(0.45, 0.8), r + rng.randf_range(-0.2, 0.2), top))
		ph.append(rng.randf_range(10.5, 13.5))
	Flora.merge(ctx.flora, Flora.rows("palm_tall", palms, ph, {"seed": rng.randi(), "lit": 0.75, "lit_jitter": 0.08}))
	var fp := PackedVector3Array()
	var fh := PackedFloat32Array()
	for k in rng.randi_range(4, 6):
		fp.append(fr.p(a + rng.randf_range(-hl + 0.4, hl - 0.4), r + rng.randf_range(-hd + 0.3, hd - 0.3), top))
		fh.append(rng.randf_range(0.8, 1.3))
	Flora.merge(ctx.flora, Flora.rows("fern", fp, fh, {"seed": rng.randi(), "lit": 0.6, "max_w": hd * 2.0 - 0.4}))
	var flp := PackedVector3Array()
	var flh := PackedFloat32Array()
	for k in rng.randi_range(2, 3):
		flp.append(fr.p(a + rng.randf_range(-hl + 0.4, hl - 0.4), r - hd + 0.35, top))
		flh.append(rng.randf_range(0.5, 0.75))
	Flora.merge(ctx.flora, Flora.rows("flowers", flp, flh, {"seed": rng.randi(), "lit": 0.35, "max_w": 0.8}))
	Light.wash(b, fr.p(a - hl, r - hd - 0.04, y), fr.p(a + hl, r - hd - 0.04, y), -fr.n, ISLAND_H, warm, 0.18)
	Light.pool(b, fr.p(a, r - hd - 1.3, y), fr.t * 2.4, fr.n * 1.0, warm, 0.16)
	_block(ctx, L, a - hl, a + hl, r - hd, r + hd, y, top)
	_stat(ctx, "islands", 1.0)


## The piece's free kiosk: in its longest garden run (at least KIOSK_MIN_RUN inside the clip), in
## front of the beds, its lit hatch toward the walk. Returns 1 if built.
static func _free_kiosk(b, near, ctx, L: Dictionary) -> int:
	var best := Vector2(0.0, -1.0)
	for rn in L["runs"]:
		var c: Vector2 = ctx.clip_a((rn as Vector2).x, (rn as Vector2).y)
		if c.y - c.x > best.y - best.x:
			best = c
	if best.y - best.x < KIOSK_MIN_RUN:
		return 0
	var fr: Prim.Fr = L["fr"]
	var y := float(L["y"])
	var col: Dictionary = L["col"]
	var rng := _rng(ctx, "%s kiosk %d" % [String(L["sid"]), roundi(best.x)], 0)
	var a := best.x + rng.randf_range(5.0, best.y - best.x - 5.0)
	var r := float(L["r_in"]) + KIOSK_R
	var hw := 1.3
	var hd := 0.9
	var body := {"front": ctx.c(KIOSK_BODY), "side": ctx.c(KIOSK_BODY).darkened(0.15), "top": col["stone_top"], "bottom": col["stone_under"], "back": ctx.c(KIOSK_BODY).darkened(0.1)}
	Prim.lbox(b, fr, a - hw, a + hw, r - hd, r + hd, y - Prim.SINK, y + 2.45, body, false)
	Prim.lbox(b, fr, a - hw - 0.3, a + hw + 0.3, r - hd - 0.3, r + hd + 0.45, y + 2.45, y + 2.72, L["fascia"])
	var rf := r + hd + 0.02
	var q := [fr.p(a - 0.9, rf, y + 1.0), fr.p(a + 0.9, rf, y + 1.0), fr.p(a + 0.9, rf, y + 1.95), fr.p(a - 0.9, rf, y + 1.95)]
	Light.lit_window(b, q, fr.n, {"wide": true, "color": L["shop_c"], "cols": 2, "rows": 1, "bar": 0.03, "intensity": 0.8, "bottom_boost": 0.3, "top_dim": 0.1})
	Light.spill(b, q, fr.n, 0.14, {"floor_y": y})
	Prim.awning(b, fr.p(a, rf - 0.02, y + 2.4), fr.t, fr.n, 2.3, col, 0.35, 0.7, 0.2)
	Prim.lbox(near, fr, a - 1.0, a + 1.0, rf - 0.05, rf + 0.28, y + 0.93, y + 1.0, L["stone"])
	var nm := String(KIOSK_NAMES[rng.randi_range(0, KIOSK_NAMES.size() - 1)])
	var wl := Letters.width(nm, 0.2, {})
	_name(b, ctx, nm, fr.p(a, r + hd + 0.47, y + 2.49), fr.n, 0.2, L["sign"], minf(1.0, 2.6 / maxf(wl, 0.01)))
	_block(ctx, L, a - hw - 0.1, a + hw + 0.1, r - hd - 0.1, r + hd + 0.1, y, y + 2.7)
	_spot(ctx, fr.p(a + rng.randf_range(-0.5, 0.5), r + hd + 0.75, y), -fr.n, "stand")
	return 1


## One post clock per piece: a dark post by the edge planter with a lit dial on four sides, kept
## CLOCK_KEEP m from lamps, benches, umbrellas, the mouths and every door. Returns 1 if built.
static func _clock(b, ctx, L: Dictionary, keep: Array, halo_p: PackedVector3Array, halo_r: PackedFloat32Array, halo_f: PackedFloat32Array) -> int:
	var lvl: Vector2 = L["clip"]
	if lvl.y - lvl.x < 2.0 * CLOCK_KEEP:
		return 0
	var st: Dictionary = L["st"]
	var avoid: Array = keep.duplicate()
	for sh in st.get("shops", []):
		avoid.append_array(sh.get("doors", []))
	var mid := (lvl.x + lvl.y) * 0.5
	var best := NAN
	var a := lvl.x + CLOCK_KEEP
	while a < lvl.y - CLOCK_KEEP:
		var ok := true
		for k in avoid:
			if absf(float(k) - a) < CLOCK_KEEP:
				ok = false
				break
		if ok:
			for mo in L["mouths"]:
				if a > (mo as Vector2).x - 1.0 and a < (mo as Vector2).y + 1.0:
					ok = false
					break
		if ok and (is_nan(best) or absf(a - mid) < absf(best - mid)):
			best = a
		a += 2.0
	if is_nan(best):
		return 0
	var fr: Prim.Fr = L["fr"]
	var y := float(L["y"])
	var col: Dictionary = L["col"]
	var r := float(st.get("lamp_r", float(L["r_out"]) - 4.1))
	var p := fr.p(best, r, y)
	var iron: Color = col["iron"]
	Prim.box(b, p + Vector3(-0.3, -Prim.SINK, -0.3), p + Vector3(0.3, 0.5, 0.3), iron, false)
	Prim.bar(b, p, p + Vector3(0.0, CLOCK_H, 0.0), 0.18, 0.18, iron)
	var hc := p + Vector3(0.0, CLOCK_H + 0.45, 0.0)
	Prim.box(b, hc - Vector3(0.45, 0.45, 0.45), hc + Vector3(0.45, 0.45, 0.45), iron)
	Prim.hexa(b, [hc + Vector3(-0.52, 0.45, -0.52), hc + Vector3(0.52, 0.45, -0.52), hc + Vector3(0.52, 0.45, 0.52), hc + Vector3(-0.52, 0.45, 0.52),
		hc + Vector3(-0.12, 0.72, -0.12), hc + Vector3(0.12, 0.72, -0.12), hc + Vector3(0.12, 0.72, 0.12), hc + Vector3(-0.12, 0.72, 0.12)], iron)
	var dial: Color = ctx.c(DIAL)
	var rng := _rng(ctx, "%s clock %d" % [String(L["sid"]), roundi(best)], 0)
	var hr := rng.randf() * TAU
	var mn := rng.randf() * TAU
	for dir in [fr.n, -fr.n, fr.t, -fr.t]:
		var dv: Vector3 = dir
		var side := Vector3.UP.cross(dv).normalized()
		var c := hc + dv * 0.47
		# the dial: a flat fan 2 cm proud of the head (the head closes it from behind)
		for i in 10:
			var t0 := TAU * float(i) / 10.0
			var t1 := TAU * float(i + 1) / 10.0
			b.tri(c, c + (side * cos(t0) + Vector3.UP * sin(t0)) * 0.37, c + (side * cos(t1) + Vector3.UP * sin(t1)) * 0.37, dial, dv)
		var hc2 := c + dv * 0.02
		Prim.bar(b, hc2, hc2 + (side * sin(hr) + Vector3.UP * cos(hr)) * 0.2, 0.04, 0.02, iron)
		Prim.bar(b, hc2, hc2 + (side * sin(mn) + Vector3.UP * cos(mn)) * 0.31, 0.03, 0.02, iron)
	halo_p.append(hc)
	halo_r.append(0.75)
	halo_f.append(y)
	_block(ctx, L, best - 0.3, best + 0.3, r - 0.3, r + 0.3, y, y + CLOCK_H)
	_spot(ctx, fr.p(best + 1.2, r - 1.0, y), fr.t, "stand")
	return 1


## Figure spots: a window shopper at most shop fronts, strolling pairs and talking couples on the
## clear walk, people leaning on the edge planter looking out. Cafe sitters come with the tables.
static func _spots(ctx, L: Dictionary) -> void:
	var st: Dictionary = L["st"]
	var fr: Prim.Fr = L["fr"]
	var y := float(L["y"])
	var r_in := float(L["r_in"])
	var r_af := float(L["r_af"])
	var r_out := float(L["r_out"])
	var prm := Plan.table_d(ctx.data, "params")
	var r_edge := r_out - float(prm.get("edge_planter", 3.5))
	var rng := _rng(ctx, "%s spots %s" % [String(L["sid"]), String(ctx.piece.get("id", ""))], 0)
	for sh in st.get("shops", []):
		if String(sh.get("front", "")) == "cafe":
			continue
		var a0 := float(sh["a"][0])
		var a1 := float(sh["a"][1])
		var n := 1 if rng.randf() < 0.65 else 2
		for k in n:
			var a := lerpf(a0 + 1.2, a1 - 1.2, rng.randf())
			_spot(ctx, fr.p(a, r_in + rng.randf_range(1.1, 1.6), y), -fr.n, "window")
	var clip: Vector2 = L["clip"]
	var span := clip.y - clip.x
	if span <= 4.0:
		return
	var walk0 := r_af + 1.5
	var walk1 := r_edge - 1.6
	var n_pairs := clampi(roundi(span / 28.0), 1, 6)
	for k in n_pairs:
		var a := clip.x + span * (float(k) + rng.randf_range(0.2, 0.8)) / float(n_pairs)
		var r := rng.randf_range(walk0, walk1)
		var dir := fr.t if rng.randf() < 0.5 else -fr.t
		_spot(ctx, fr.p(a, r, y), dir, "stroll" if rng.randf() < 0.7 else "talk")
	var n_lean := clampi(roundi(span / 45.0), 1, 4)
	for k in n_lean:
		var a := clip.x + span * (float(k) + rng.randf_range(0.25, 0.75)) / float(n_lean)
		_spot(ctx, fr.p(a, r_edge - 0.4, y), fr.n.rotated(Vector3.UP, rng.randf_range(-0.4, 0.4)), "lean")


# -------------------------------------------------------------------------------------------
# LIGHT pass: the shop glow, merged per cluster

static func lit(b, ctx) -> void:
	var L := _layout(ctx)
	if L.is_empty():
		return
	var fr: Prim.Fr = L["fr"]
	var rs: Dictionary = L["rs"]
	var y := float(L["y"])
	var r_in := float(L["r_in"])
	var r_af := float(L["r_af"])
	var shop_c: Color = L["shop_c"]
	var n := 0
	for cl in L["clusters"]:
		var c0 := float(cl["a0"])
		var c1 := float(cl["a1"])
		var mid := (c0 + c1) * 0.5
		if not _in_clip(ctx, mid):
			continue
		var length := c1 - c0
		# a soft warm wash on the back wall over the whole cluster (the fronts seen as one)
		Light.wash(b, Prim.on_riser(fr, rs, c0 + 0.3, 0.3), Prim.on_riser(fr, rs, c1 - 0.3, 0.3), rs["n"], minf(4.6, length / 3.0), shop_c, 0.16)
		# and the glow on the soffit above the walk
		Light.pool(b, fr.p(mid, (r_in + r_af) * 0.5, y + SOFFIT_H), fr.t * (length * 0.5), fr.n * 2.2, shop_c, 0.22, Vector3.DOWN)
		n += 1
	if n > 0:
		ctx.note("street lit %s: %d cluster glows" % [String(L["sid"]), n])
