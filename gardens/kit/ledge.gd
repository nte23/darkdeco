extends RefCounted
## THE GARDENS' LEDGE kit: the hanging gardens (gardens/DESIGN.md 4.1, 5.2). One garden ledge per
## call, built in a worker step. Statics only, pure, safe inside a worker:
##   const Ledge = preload("res://gardens/kit/ledge.gd")
##
## Entry points (called by gardens/detail/pieces.gd, one step per owned ledge):
##   build(b, ctx, ledge, plan)   FULL pass: the riser above the ledge, bay by bay, and the ledge
##                                itself (planter, plants, vines, lamps, terrace furniture)
##   lit(b, ctx, ledge, plan)     LIGHT pass: the lit windows of the lit bays and the soft glow on
##                                their reveals, nothing else
## ledge: a `ledges` item of the data. plan: what kit/patterns.gd plan() returns for it (bays with
## the words G, L, B, V, lit and door flags, the composition spans), with the composer's index, id
## and private merged in. Without a plan (no patterns kit) the ledge is planted and left plain.
##
## On the riser above the ledge, per bay (only where the riser really stands: inside the ledge's
## own a range, outside every cut of that tier, and under a tread of the level above):
##   G  a flat's front: a door (public ledges) and ONE tall window in a deep reveal, dark unless
##      lit; a lit flat with a door gets its porch lamp (a lantern, a small halo, a pool on the walk)
##   L  a loggia: a recess frame above head height with a parapet, a French window at its back
##      (lit in the LIGHT pass when the bay is lit), a potted low palm or fern inside
##   B  calm blank stone
##   V  a heavy vine curtain hanging from the planter of the level above over this riser, in
##      panels with gaps
## On the ledge: copings and soil on the planter wall (the wall itself is the shell's barrier box),
## the planting of the composition band through flora.clump() (gardens/flora.gd), vines spilling
## over the lip down the riser below, a palm group where the plan says, with an uplight (a wash on
## the riser behind and a lit planter lip), maroon flower beds. A public ledge keeps its walk clear:
## nothing stands on its floor. A private ledge is a planted terrace: big pots, deck chairs as flat
## shapes and pergola runs stand on it (its parapets are the shell's barrier boxes).
##
## Ranges (DESIGN 3.2): b is the MID builder (900 m): copings, soil, window reveals, loggias,
## pergolas, washes, pools. ctx.near (350 m): doors, lanterns, loggia contents, pots, chairs.
## Plants go to ctx.flora (one entry per kind and range for the whole job: the rows of every ledge
## step are appended to it, so a piece gets one MultiMesh per kind), halos to ctx.halos (likewise
## one entry). The far read past 350 m is flora's own far kinds (far_mass, far_vine).
## Every number is from the data through gardens/plan.gd *_d forms or a named constant here.
## One note per job, rewritten by every ledge step: "ledge: N steps, V verts ..., X ms".

const Plan = preload("res://gardens/plan.gd")
const Prim = preload("res://gardens/kit/prim.gd")
const Light = preload("res://gardens/kit/light.gd")
const Flora = preload("res://gardens/flora.gd")

# --- openings on the riser (m)
const EDGE_MARGIN := 1.2        ## an opening stays this far inside the riser's ends and cuts
const DOOR_W := 1.8
const DOOR_H := 3.0
const DOOR_DEPTH := 0.22        ## the door surround stands this far out (wall relief on the walk)
const WIN_W := 1.4              ## a flat's tall window
const WIN_SILL := 0.9
const WIN_H_MAX := 5.2
const WIN_HEAD_ROOM := 2.0      ## at least this much riser over the window's head
const WIN_DEPTH_PUBLIC := 0.3   ## reveal depth beside a walk (the walk keeps its width)
const WIN_DEPTH_PRIVATE := 0.45 ## the deep reveal where nobody walks
const LOG_W := 2.6              ## loggia opening (taller than wide: no square frames)
const LOG_FLOOR := 2.8          ## loggia floor above the ledge: above head height, the walk stays clear
const LOG_H_MAX := 6.0
const LOG_H_MIN := 3.0
const LOG_TOP_ROOM := 1.0
const LOG_DEPTH := 0.75         ## the cheeks stand this far out: a recess frame, not a box on the wall
const LOG_PARAPET := 1.0
const LOG_SLAB := 0.3
const FRENCH_W := 1.5           ## the French window at a loggia's back
const FRENCH_H := 2.8
const MIN_RISER := 4.0          ## no openings on a lower riser (cornices)

# --- the planter (the barrier box is the shell's; these sit on and round its top)
const COPE_OUT_W := 0.3         ## the outer coping: the lip the lamps light
const COPE_IN_W := 0.26
const COPE_OVER := 0.06
const COPE_UP := 0.1            ## coping top above the soil line
const COPE_DOWN := 0.06         ## and its foot below it, inside the wall
const SOIL_UP := 0.03

# --- planting per composition band (kind weights for flora.clump) and density
const MIX := {
	"gallery": {"fern": 3.0, "shrub": 1.5, "flowers": 1.2, "banana": 0.35},
	"loggia": {"shrub": 3.0, "fern": 1.0, "flowers": 0.4, "banana": 0.25},
	"hanging_garden": {"fern": 2.0, "shrub": 1.0, "flowers": 1.8, "banana": 0.6},
	"cornice_balconies": {"shrub": 2.0, "fern": 1.0, "flowers": 0.3},
	"cornice": {"shrub": 2.0, "fern": 0.6},
}
const DENSITY := {"gallery": 1.8, "loggia": 1.6, "hanging_garden": 2.0, "cornice_balconies": 1.5, "cornice": 1.3}
## vines spilling over the planter's lip: density of the vine-only clump (2 = lush curtains)
const VINE_DENSITY := {"gallery": 1.0, "loggia": 1.3, "hanging_garden": 1.6, "cornice_balconies": 1.2, "cornice": 1.0}
const VINE_DROP_SHARE := 0.7    ## of the riser below (half read as short fringes from the city)
const VINE_DROP_MAX := 7.5
const ARCADE_CLEAR := 0.5       ## vines over a street stop this far over its shop fronts
const UPLIT_IN_GROUP := 0.3     ## share of clumps with an uplight inside a lit group ...
const UPLIT_OUT := 0.08         ## ... and outside one (a few warm spots, no ribbon)

# --- V bays: the heavy curtain from the planter above
const CURTAIN_DROP := [0.55, 0.95]  ## of the riser
const CURTAIN_RUN := [3, 7]         ## panels side by side, then a gap
const CURTAIN_GAP := [1.0, 2.6]

# --- light
const PALM_K_IN := 0.24          ## uplight strength at a palm group inside a lit group
const PALM_K_OUT := 0.12        ## and elsewhere
const CLUMP_K := 0.14
const PORCH_HALO_R := 0.45
const PORCH_HALO_K := 0.55
const PORCH_POOL := Vector2(2.2, 0.7)   ## half axes along and across the walk
const PORCH_POOL_K := 0.32
const SPILL_K := 0.16
const SPILL_K_DIM := 0.1

# --- private terraces
const PERGOLA_P := 0.25         ## share of blank bays on a private ledge under a pergola
const PERGOLA_H := 2.7
const PERGOLA_STEP := [2.8, 3.6]
const POT_P := 0.5
const CHAIR_P := 0.5
const POT := Color("#34302c")
const DARK_PANE := Color("#2a3134")   ## an unlit window or French window (the shell's shade grey #2c3337, a step darker)


# ===========================================================================================
# entry points
# ===========================================================================================

## FULL pass: one ledge of ctx.piece (clipped to the piece's a range).
static func build(b, ctx, ledge: Dictionary, plan: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var near = ctx.near if ctx.near != null else b
	b.light = 0.0
	near.light = 0.0
	var v0 := _verts(b) + _verts(near)
	var saved: String = ctx.face
	ctx.face = String(ledge.get("face", saved))
	var g := _geo(ctx, ledge, plan)
	var plants := 0
	var halos := 0
	var plant_us := 0
	if not g.is_empty():
		var acc := {}       # kind name -> rows, this step
		var lamps := PackedVector3Array()
		var lamp_floor := PackedFloat32Array()
		var col := Prim.colours(ctx)
		col["pot"] = ctx.c(POT)
		# unlit tall windows a dark slate, not near-black: on the light concrete near-black panes
		# read from the city as an even sprinkle of small dark holes (composer's roof_sw frames)
		col["glass"] = ctx.c(DARK_PANE)
		var deep := _deep(col)
		_planter(b, ctx, g, col)
		var tp := Time.get_ticks_usec()
		_plant(b, ctx, g, plan, acc)
		plant_us += Time.get_ticks_usec() - tp
		for bay in plan.get("bays", []):
			var mid := float(bay.get("mid", NAN))
			if is_nan(mid) or mid < g["ca"].x or mid >= g["ca"].y:
				continue
			_bay(b, near, ctx, g, bay, deep, acc, lamps, lamp_floor)
			if bool(g["private"]):
				_terrace(b, near, ctx, g, bay, col, acc)
		tp = Time.get_ticks_usec()
		plants = _flush_flora(ctx, acc)
		plant_us += Time.get_ticks_usec() - tp
		halos = lamps.size()
		if halos > 0:
			Light.halo_rows(ctx, lamps, PORCH_HALO_R, ctx.palette.get("warm", Plan.WARM), PORCH_HALO_K, {"floor": lamp_floor, "range": "mid"})
			_merge_halos(ctx)
	ctx.face = saved
	_stat(ctx, "full", _verts(b) + _verts(near) - v0, plants, halos, Time.get_ticks_usec() - t0, String(plan.get("id", "?")), plant_us)


## LIGHT pass: the lit windows of the lit bays of one ledge, with the glow on their reveals.
static func lit(b, ctx, ledge: Dictionary, plan: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	b.light = 0.0
	var v0 := _verts(b)
	var saved: String = ctx.face
	ctx.face = String(ledge.get("face", saved))
	var g := _geo(ctx, ledge, plan)
	var n_lit := 0
	if not g.is_empty() and not g["rs"].is_empty():
		var n: Vector3 = g["rs"]["n"]
		for bay in plan.get("bays", []):
			if not bool(bay.get("lit", false)):
				continue
			var mid := float(bay.get("mid", NAN))
			if is_nan(mid) or mid < g["ca"].x or mid >= g["ca"].y:
				continue
			var word := String(bay.get("word", ""))
			var dim := int(bay.get("seed", 0)) % 3 == 0
			if word == "G":
				var wa := float(bay.get("window_a", NAN))
				var wd := _win_dims(g)
				if not is_nan(wa) and not wd.is_empty() and _wall_ok(g, wa - WIN_W, wa + WIN_W):
					var q := _win_quad(g, wa, wd)
					if Light.lit_window(b, q, n, "dim" if dim else "flat"):
						Light.spill(b, q, n, SPILL_K_DIM if dim else SPILL_K)
						n_lit += 1
				var da := float(bay.get("door_a", NAN))
				if bool(bay.get("door", false)) and not g["private"] and not is_nan(da) and _wall_ok(g, da - DOOR_W, da + DOOR_W):
					Light.lit_window(b, _transom_quad(g, da), n, "transom")
			elif word == "L":
				var la := float(bay.get("window_a", NAN))
				var ld := _log_dims(g)
				if not is_nan(la) and not ld.is_empty() and _wall_ok(g, la - LOG_W * 0.5 - 0.5, la + LOG_W * 0.5 + 0.5):
					var fq := _french_quad(g, la, 0.1)
					if Light.lit_window(b, fq, n, "dim"):
						Light.spill(b, fq, n, SPILL_K_DIM)
						n_lit += 1
	ctx.face = saved
	_stat(ctx, "light", _verts(b) - v0, n_lit, 0, Time.get_ticks_usec() - t0, String(plan.get("id", "?")))


# ===========================================================================================
# the ledge's frame
# ===========================================================================================

## Everything a ledge step needs, from the data: {} when the ledge has nothing in this piece.
static func _geo(ctx, ledge: Dictionary, plan: Dictionary) -> Dictionary:
	var d: Dictionary = ctx.data
	var f := String(ctx.face)
	if f == "":
		return {}
	var la = ledge.get("a", null)
	if not (la is Array) or la.size() < 2:
		return {}
	var a0 := minf(float(la[0]), float(la[1]))
	var a1 := maxf(float(la[0]), float(la[1]))
	var ca: Vector2 = ctx.clip_a(a0, a1)
	if ca.y - ca.x < 0.05:
		return {}
	var m := int(ledge.get("m", -1))
	var y := float(ledge.get("y", Plan.lv_d(d, m)))
	var r_out := float(ledge.get("r", Plan.edge_d(d, f, m)))
	var depth := float(ledge.get("depth", r_out - Plan.foot_d(d, f, m)))
	var pw := float(ledge.get("planter_w", 0.0))
	var raise := float(Plan.table_d(d, "surface_rules").get("planter_raise", 0.0))
	var rs := Prim.riser(ctx, m)
	var riser_h := float(rs["y1"]) - float(rs["y0"]) if not rs.is_empty() else 0.0
	var priv := bool(plan.get("private", ctx.is_private(int(plan.get("index", -1)))))
	# the riser below the ledge (the vines' drop) and what stands at its foot
	var y_below := Plan.lv_d(d, m - 1) if m > 0 else y
	var drop_room := y + raise - y_below
	if m > 0 and Plan.is_street_d(d, f, m - 1):
		var shop_h := float(Plan.table_d(d, "constants").get("shop_h", 0.0))
		drop_room = y + raise - (y_below + shop_h + ARCADE_CLEAR)
	return {
		"d": d, "f": f, "m": m, "y": y, "a0": a0, "a1": a1, "ca": ca,
		"r_out": r_out, "r_foot": r_out - depth, "pw": pw, "soil": y + raise, "raise": raise,
		"rs": rs, "riser_h": riser_h, "private": priv,
		"fr": Prim.frame(ctx), "n_out": Plan.out_n_d(d, f),
		"drop_room": maxf(drop_room, 0.0),
		"cover": _cover(ctx, f, m), "id": String(plan.get("id", "?")),
		"groups": plan.get("groups", []),
	}


## Where the riser of tier m really stands, per (face, m), kept for the job: the a ranges of the
## treads of level m + 1 on this face (ledges and street strips) and the cuts through tier m.
static func _cover(ctx, f: String, m: int) -> Dictionary:
	var key := "ledge_cover_%s_%d" % [f, m]
	if ctx.has_meta(key):
		return ctx.get_meta(key)
	var d: Dictionary = ctx.data
	var tops: Array = []
	for l in Plan.items_d(d, "ledges"):
		if String(l.get("face", "")) == f and int(l.get("m", -1)) == m + 1:
			var a = l.get("a", [0.0, 0.0])
			tops.append(Vector2(minf(float(a[0]), float(a[1])), maxf(float(a[0]), float(a[1]))))
	for s in Plan.items_d(d, "strips"):
		if String(s.get("face", "")) == f and int(s.get("m", -1)) == m + 1:
			var a2 = s.get("a", [0.0, 0.0])
			tops.append(Vector2(minf(float(a2[0]), float(a2[1])), maxf(float(a2[0]), float(a2[1]))))
	var cuts: Array = []
	for c in Plan.items_d(d, "cuts"):
		if String(c.get("face", "")) == f and int(c.get("m0", 99)) <= m and int(c.get("m1", -1)) >= m:
			cuts.append(Vector2(minf(float(c["a0"]), float(c["a1"])), maxf(float(c["a0"]), float(c["a1"]))))
	# the hanging height over the riser: the planter of the tread above (a ledge's or a street's)
	var hang := float(Plan.table_d(d, "surface_rules").get("planter_raise", 0.0))
	if Plan.is_street_d(d, f, m + 1):
		var sp := Plan.items_d(d, "street_planters")
		if not sp.is_empty() and sp[0].get("y", null) is Array:
			hang = float(sp[0]["y"][1]) - float(sp[0]["y"][0])
	var out := {"tops": tops, "cuts": cuts, "hang": hang}
	ctx.set_meta(key, out)
	return out


## True when [lo, hi] lies on standing riser: inside the ledge's a range, under a tread of the
## level above, clear of every cut of the tier.
static func _wall_ok(g: Dictionary, lo: float, hi: float) -> bool:
	if g["rs"].is_empty():
		return false
	if lo < float(g["a0"]) + EDGE_MARGIN or hi > float(g["a1"]) - EDGE_MARGIN:
		return false
	var cv: Dictionary = g["cover"]
	for c in cv["cuts"]:
		if hi > c.x - EDGE_MARGIN and lo < c.y + EDGE_MARGIN:
			return false
	for t in cv["tops"]:
		if lo >= t.x + EDGE_MARGIN and hi <= t.y - EDGE_MARGIN:
			return true
	return false


## [lo, hi] clipped to the tops (for the vine curtains): the longest covered part, or empty.
static func _top_span(g: Dictionary, lo: float, hi: float) -> Vector2:
	var best := Vector2(0.0, 0.0)
	for t in g["cover"]["tops"]:
		var s := Vector2(maxf(lo, t.x + 0.3), minf(hi, t.y - 0.3))
		if s.y - s.x > best.y - best.x:
			best = s
	for c in g["cover"]["cuts"]:
		if best.y > c.x and best.x < c.y:
			return Vector2(0.0, 0.0)
	return best


static func _in_group(g: Dictionary, a: float) -> bool:
	for gr in g["groups"]:
		var ga = gr.get("a", [0.0, 0.0])
		if a >= float(ga[0]) - 6.0 and a <= float(ga[1]) + 6.0:
			return true
	return false


# ===========================================================================================
# the riser, bay by bay
# ===========================================================================================

## The tall window's size on this riser: {sill, h, depth} or {} when the riser is too low.
static func _win_dims(g: Dictionary) -> Dictionary:
	var rh := float(g["riser_h"])
	if rh < MIN_RISER:
		return {}
	var h := minf(WIN_H_MAX, rh - WIN_SILL - WIN_HEAD_ROOM)
	if h < 2.0:
		return {}
	return {"sill": WIN_SILL, "h": h, "depth": WIN_DEPTH_PRIVATE if g["private"] else WIN_DEPTH_PUBLIC}


## The loggia's size on this riser: {floor, h} or {}.
static func _log_dims(g: Dictionary) -> Dictionary:
	var rh := float(g["riser_h"])
	var h := minf(LOG_H_MAX, rh - LOG_FLOOR - LOG_TOP_ROOM - 0.6)
	if rh < MIN_RISER or h < LOG_H_MIN:
		return {}
	return {"floor": LOG_FLOOR, "h": h}


## A wall basis on the riser at a, dy above its foot.
static func _wall(g: Dictionary, a: float, dy: float) -> Prim.Wall:
	var c := Prim.on_riser(g["fr"], g["rs"], a, dy, 0.0)
	return Prim.wall(c, g["fr"].t, g["rs"]["n"])


## The tall window's pane quad (the one Prim.tall_window returns), for the LIGHT pass.
static func _win_quad(g: Dictionary, a: float, wd: Dictionary) -> Array:
	var W: Prim.Wall = _wall(g, a, float(wd["sill"]))
	var hw := WIN_W * 0.5
	var h := float(wd["h"])
	return [W.on(-hw, 0.0, 0.08), W.on(hw, 0.0, 0.08), W.on(hw, h, 0.08), W.on(-hw, h, 0.08)]


## The door's transom quad (the one Prim.door_leaf returns).
static func _transom_quad(g: Dictionary, a: float) -> Array:
	var W: Prim.Wall = _wall(g, a, 0.0)
	var hw := DOOR_W * 0.5
	var lh := DOOR_H - 0.65
	return [W.on(-hw, lh + 0.05, 0.08), W.on(hw, lh + 0.05, 0.08), W.on(hw, DOOR_H - 0.05, 0.08), W.on(-hw, DOOR_H - 0.05, 0.08)]


## The French window at a loggia's back, z out from the riser face.
static func _french_quad(g: Dictionary, a: float, z: float) -> Array:
	var W: Prim.Wall = _wall(g, a, LOG_FLOOR)
	var hw := FRENCH_W * 0.5
	return [W.on(-hw, 0.0, z), W.on(hw, 0.0, z), W.on(hw, FRENCH_H, z), W.on(-hw, FRENCH_H, z)]


static func _bay(b, near, ctx, g: Dictionary, bay: Dictionary, col: Dictionary, acc: Dictionary, lamps: PackedVector3Array, lamp_floor: PackedFloat32Array) -> void:
	var word := String(bay.get("word", "B"))
	var lit_bay := bool(bay.get("lit", false))
	var rs: Dictionary = g["rs"]
	var fr: Prim.Fr = g["fr"]
	if not rs.is_empty():
		var n: Vector3 = rs["n"]
		if word == "G":
			var da := float(bay.get("door_a", NAN))
			if bool(bay.get("door", false)) and not g["private"] and not is_nan(da) and _wall_ok(g, da - DOOR_W, da + DOOR_W):
				var dl := Prim.door_leaf(near, Prim.on_riser(fr, rs, da, 0.0), fr.t, n, DOOR_W, DOOR_H, col, DOOR_DEPTH)
				if bool(bay.get("porch", false)):
					var lc := Prim.lantern_wall(near, dl["lamp"], n, col)
					lamps.append(lc)
					lamp_floor.append(float(g["y"]))
					var foot: Vector3 = dl["front"]
					var pc := fr.p(da, float(g["r_foot"]) + 1.0, float(g["y"]))
					Light.pool(b, Vector3(pc.x, float(g["y"]), pc.z), fr.t * PORCH_POOL.x, fr.n * PORCH_POOL.y, ctx.palette.get("warm", Plan.WARM), PORCH_POOL_K)
					ctx.spots.append({"p": Vector3(foot.x, float(g["y"]), foot.z), "yaw": _yaw(g["n_out"]), "kind": "stand"})
			var wa := float(bay.get("window_a", NAN))
			var wd := _win_dims(g)
			if not is_nan(wa) and not wd.is_empty() and _wall_ok(g, wa - WIN_W, wa + WIN_W):
				Prim.tall_window(b, Prim.on_riser(fr, rs, wa, float(wd["sill"])), fr.t, n, WIN_W, float(wd["h"]), col, float(wd["depth"]), not lit_bay)
		elif word == "L":
			var la := float(bay.get("window_a", NAN))
			var ld := _log_dims(g)
			if not is_nan(la) and not ld.is_empty() and _wall_ok(g, la - LOG_W * 0.5 - 0.5, la + LOG_W * 0.5 + 0.5):
				_loggia(b, near, ctx, g, la, ld, bay, col, acc)
		elif word == "V":
			_curtain(ctx, g, bay, acc)
	# the bed in the planter: flowers on quiet bays, a palm group where the plan puts one
	if bool(bay.get("flowers", false)):
		_flower_bed(ctx, g, bay, acc)
	if bool(bay.get("palm", false)):
		_palm_group(b, ctx, g, bay, acc)


## A loggia: the frame, a floor slab under it, a dark French window at the back (the LIGHT pass
## lights it on a lit bay), and a potted plant inside.
static func _loggia(b, near, _ctx, g: Dictionary, a: float, ld: Dictionary, bay: Dictionary, col: Dictionary, acc: Dictionary) -> void:
	var fr: Prim.Fr = g["fr"]
	var rs: Dictionary = g["rs"]
	var n: Vector3 = rs["n"]
	var h := float(ld["h"])
	var c := Prim.on_riser(fr, rs, a, float(ld["floor"]))
	# the back a shadow of the stone, not near-black: black backs read as a grid of dark squares
	# from the city roofs (composer's place frames)
	var lc := col.duplicate()
	lc["recess"] = col.get("recess_side", col["stone_side"])
	Prim.loggia(b, c, fr.t, n, lc, LOG_W, h, LOG_DEPTH, LOG_PARAPET)
	var W: Prim.Wall = Prim.wall(c, fr.t, n)
	var hw := LOG_W * 0.5 + 0.45
	var zb: float = W.back(-LOG_SLAB, 0.0)
	_wbox(b, W, -hw, hw, -LOG_SLAB, 0.0, zb, LOG_DEPTH + 0.05, Prim.stone(col))
	if not bool(bay.get("lit", false)):
		var fq := _french_quad(g, a, 0.1)
		Prim.two_sided(near, fq[0], fq[1], fq[2], fq[3], col["glass"])
	# inside: between the back (0.06 out) and the parapet (LOG_DEPTH - 0.25)
	var sd := int(bay.get("seed", 0))
	var side := -1.0 if sd % 2 == 0 else 1.0
	var inner: Vector3 = W.q(side * (LOG_W * 0.5 - 0.75), 0.0, (LOG_DEPTH - 0.25) * 0.5 + 0.03)
	# a pot with a plant: a low palm or a fern rising over the parapet
	_pot(near, inner, 0.45, 0.2, col)
	var kind := "palm_low" if (sd >> 1) % 2 == 0 else "fern"
	var hh := 2.6 if kind == "palm_low" else 1.3
	_add(acc, Flora.rows(kind, PackedVector3Array([inner + Vector3(0.0, 0.45, 0.0)]), PackedFloat32Array([hh]),
		{"seed": sd, "lit": 0.05, "max_w": LOG_W - 0.6}))


## A heavy vine curtain over this riser, hanging from the planter of the level above: panels side
## by side in runs, gaps between, the drop varied; one far_vine band per run for the far read.
static func _curtain(_ctx, g: Dictionary, bay: Dictionary, acc: Dictionary) -> void:
	var rs: Dictionary = g["rs"]
	if rs.is_empty():
		return
	var ba = bay.get("a", [0.0, 0.0])
	var span := _top_span(g, float(ba[0]) + 0.3, float(ba[1]) - 0.3)
	span.x = maxf(span.x, float(g["a0"]) + 0.5)
	span.y = minf(span.y, float(g["a1"]) - 0.5)
	if span.y - span.x < 1.5:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(bay.get("seed", 0)) + 17
	var fr: Prim.Fr = g["fr"]
	var rh := float(g["riser_h"])
	var lean := float(rs["lean"])
	var y_top := float(rs["y1"]) + float(g["cover"]["hang"]) + 0.06
	var o: Vector3 = g["n_out"]
	var pos := PackedVector3Array()
	var hs := PackedFloat32Array()
	var ws := PackedFloat32Array()
	var fp := PackedVector3Array()
	var fh := PackedFloat32Array()
	var fw := PackedFloat32Array()
	var t := span.x + rng.randf_range(0.0, 0.8)
	while t < span.y - 0.6:
		var np := rng.randi_range(CURTAIN_RUN[0], CURTAIN_RUN[1])
		var t0 := t
		var dmax := 0.0
		var q := 0
		while q < np and t < span.y - 0.5:
			var w := minf(rng.randf_range(0.9, 1.5), (span.y - t) * 2.0)
			# every panel its own length (no even comb), the ends of a run shorter
			var drop := rh * lerpf(CURTAIN_DROP[0], CURTAIN_DROP[1], pow(rng.randf(), 0.7)) * (0.6 if q == 0 or q == np - 1 else 1.0)
			# the riser leans back: hang the panel out by half its lean, so its tip only grazes the wall
			var r := float(rs["r1"]) + 0.05 + lean * drop * 0.5
			pos.append(fr.p(t + w * 0.5, r, y_top))
			hs.append(drop)
			ws.append(w)
			dmax = maxf(dmax, drop)
			t += w * 0.62
			q += 1
		if t > t0:
			var r2 := float(rs["r1"]) + 0.05 + lean * dmax * 0.5
			fp.append(fr.p((t0 + t) * 0.5 + 0.2, r2, y_top))
			fh.append(dmax * 0.9)
			fw.append(t - t0 + 0.4)
		t += rng.randf_range(CURTAIN_GAP[0], CURTAIN_GAP[1])
	if pos.is_empty():
		return
	_add(acc, Flora.rows("vine", pos, hs, {"seed": rng.randi(), "w": ws, "out": o, "lit": 0.04, "lit_jitter": 0.03}))
	_add(acc, Flora.rows("far_vine", fp, fh, {"seed": rng.randi(), "w": fw, "out": o, "lit": 0.04, "lit_jitter": 0.02}))


# ===========================================================================================
# the ledge: planter, planting, light
# ===========================================================================================

## Copings on the planter wall's two edges and the soil between, moss green (DESIGN 17.3: a
## near-black soil read as a black ribbon between the clumps), clipped to the piece; the
## copings reach past the wall only at the ledge's real ends.
static func _planter(b, ctx, g: Dictionary, col: Dictionary) -> void:
	var pw := float(g["pw"])
	if pw <= 0.0:
		return
	var fr: Prim.Fr = g["fr"]
	var ca: Vector2 = g["ca"]
	var lo := ca.x - (COPE_OVER if ca.x <= float(g["a0"]) + 0.01 else 0.0)
	var hi := ca.y + (COPE_OVER if ca.y >= float(g["a1"]) - 0.01 else 0.0)
	var ro := float(g["r_out"])
	var ri := ro - pw
	var s := float(g["soil"])
	var sp := Prim.stone(col)
	Prim.lbox(b, fr, lo, hi, ro - COPE_OUT_W, ro + COPE_OVER, s - COPE_DOWN, s + COPE_UP, sp)
	Prim.lbox(b, fr, lo, hi, ri - COPE_OVER, ri + COPE_IN_W, s - COPE_DOWN, s + COPE_UP, sp)
	Prim.lbox(b, fr, ca.x, ca.y, ri + COPE_IN_W - 0.02, ro - COPE_OUT_W + 0.02, s - COPE_DOWN, s + SOIL_UP, ctx.c(Flora.G_LOW))


## The planter's planting: per composition band one clump of low plants (palms come from the
## plan's palm bays) and one vine-only clump whose curtains spill over the outer lip down the
## riser below. Uplights at the lit clumps.
static func _plant(b, ctx, g: Dictionary, plan: Dictionary, acc: Dictionary) -> void:
	var pw := float(g["pw"])
	if pw <= 0.0:
		return
	var fr: Prim.Fr = g["fr"]
	var ca: Vector2 = g["ca"]
	var ro := float(g["r_out"])
	var rc := ro - pw * 0.5
	var s := float(g["soil"])
	var o: Vector3 = g["n_out"]
	var spans: Array = plan.get("spans", [])
	if spans.is_empty():
		spans = [[g["a0"], g["a1"], "gallery"]]
	var drop := minf(float(g["drop_room"]) * VINE_DROP_SHARE * 2.0, VINE_DROP_MAX)
	var warm: Color = ctx.palette.get("warm", Plan.WARM)
	for sp in spans:
		var s0 := maxf(float(sp[0]), ca.x)
		var s1 := minf(float(sp[1]), ca.y)
		if s1 - s0 < 1.0:
			continue
		var pat := String(sp[2])
		var mix: Dictionary = MIX.get(pat, MIX["gallery"])
		var in_group := _in_group(g, (s0 + s1) * 0.5)
		var rng := RandomNumberGenerator.new()
		rng.seed = Plan.seed_d(g["d"], "%s@%d" % [String(g["id"]), roundi(s0)], "plant")
		var w_in := maxf(pw - COPE_OUT_W - COPE_IN_W - 0.1, 0.3)
		var res := Flora.clump(mix, {"line": [fr.p(s0, rc, s), fr.p(s1, rc, s)], "w": w_in, "max_w": w_in, "out": o,
			"walk": not g["private"], "palms": 0, "uplit": UPLIT_IN_GROUP if in_group else UPLIT_OUT}, rng, float(DENSITY.get(pat, 1.3)))
		_add_all(acc, res["rows"])
		for lp in res["lamps"]:
			Light.uplight(b, ctx, lp, warm, {"k": CLUMP_K})
		if drop >= 0.8:
			var vr := Flora.clump({"vine": 1.0}, {"line": [fr.p(s0, ro + 0.04, s + 0.06), fr.p(s1, ro + 0.04, s + 0.06)], "w": 0.0,
				"out": o, "uplit": 0.0, "drop": drop, "riser": drop / 0.6}, rng, float(VINE_DENSITY.get(pat, 0.8)))
			_add_all(acc, vr["rows"])


## A palm group of 2 or 3 at a palm bay, on the planter, with its uplight: a wash on the riser
## behind and a lit lip on the planter's face (light.uplight). On a walkable ledge only tall palms
## (crowns above the walker); a private terrace mixes in low palms. A figure spot at the planter.
static func _palm_group(b, ctx, g: Dictionary, bay: Dictionary, acc: Dictionary) -> void:
	var pw := float(g["pw"])
	if pw <= 0.0:
		return
	var ba = bay.get("a", [0.0, 0.0])
	var lo := maxf(float(ba[0]) + 1.0, g["ca"].x + 0.8)
	var hi := minf(float(ba[1]) - 1.0, g["ca"].y - 0.8)
	if hi - lo < 1.5:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(bay.get("seed", 0)) + 101
	var fr: Prim.Fr = g["fr"]
	var c := rng.randf_range(lo + 0.8, maxf(hi - 0.8, lo + 0.8))
	var rc := float(g["r_out"]) - pw * 0.5
	var s := float(g["soil"])
	var lit_k := PALM_K_IN if (bool(bay.get("lit", false)) or _in_group(g, c)) else PALM_K_OUT
	var up := Light.uplight(b, ctx, fr.p(c, rc, s), ctx.palette.get("warm", Plan.WARM), {"k": lit_k})
	var lamp := float(up.get("lit", 0.85)) * (1.0 if lit_k >= PALM_K_IN else 0.7)
	var ng := rng.randi_range(2, 3)
	var tall_pos := PackedVector3Array()
	var tall_h := PackedFloat32Array()
	var low_pos := PackedVector3Array()
	var low_h := PackedFloat32Array()
	var walk_h: Array = Flora.WALK_PALM_H
	var low_r: Array = Flora.H_RANGE["palm_low"]
	for k in ng:
		var a := c + (float(k) - float(ng - 1) * 0.5) * rng.randf_range(1.3, 2.0)
		var p := fr.p(a, rc + rng.randf_range(-0.15, 0.15) * pw, s)
		if g["private"] and k > 0 and rng.randf() < 0.6:
			low_pos.append(p)
			low_h.append(rng.randf_range(float(low_r[0]), float(low_r[1])))
		else:
			tall_pos.append(p)
			tall_h.append(rng.randf_range(float(walk_h[0]), float(walk_h[1])))
	if not tall_pos.is_empty():
		_add(acc, Flora.rows("palm_tall", tall_pos, tall_h, {"seed": rng.randi(), "lit": lamp, "lit_jitter": 0.08}))
	if not low_pos.is_empty():
		_add(acc, Flora.rows("palm_low", low_pos, low_h, {"seed": rng.randi(), "lit": lamp, "lit_jitter": 0.08}))
	# a few ferns at the palms' feet, lit by the same lamp
	var fp := PackedVector3Array()
	var fh := PackedFloat32Array()
	for k in rng.randi_range(2, 4):
		fp.append(fr.p(c + rng.randf_range(-1.6, 1.6), rc + rng.randf_range(-0.2, 0.2) * pw, s))
		fh.append(rng.randf_range(0.8, 1.2))
	_add(acc, Flora.rows("fern", fp, fh, {"seed": rng.randi(), "lit": lamp * 0.9, "max_w": maxf(pw - 0.6, 0.4)}))
	if not g["private"]:
		var sp := fr.p(c + rng.randf_range(-1.5, 1.5), float(g["r_out"]) - pw - 0.45, float(g["y"]))
		ctx.spots.append({"p": sp, "yaw": _yaw(g["n_out"]), "kind": "lean"})


## A bed of 3-5 maroon flowers in the planter at a quiet bay.
static func _flower_bed(_ctx, g: Dictionary, bay: Dictionary, acc: Dictionary) -> void:
	var pw := float(g["pw"])
	if pw <= 0.0:
		return
	var ba = bay.get("a", [0.0, 0.0])
	var lo := maxf(float(ba[0]) + 0.6, g["ca"].x + 0.4)
	var hi := minf(float(ba[1]) - 0.6, g["ca"].y - 0.4)
	if hi - lo < 1.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(bay.get("seed", 0)) + 211
	var fr: Prim.Fr = g["fr"]
	var c := rng.randf_range(lo, hi)
	var rc := float(g["r_out"]) - pw * 0.5
	var pos := PackedVector3Array()
	var hs := PackedFloat32Array()
	for k in rng.randi_range(3, 5):
		pos.append(fr.p(clampf(c + rng.randf_range(-1.2, 1.2), lo, hi), rc + rng.randf_range(-0.18, 0.18) * pw, float(g["soil"])))
		hs.append(rng.randf_range(0.5, 0.8))
	_add(acc, Flora.rows("flowers", pos, hs, {"seed": rng.randi(), "lit": 0.06, "max_w": maxf(pw - 0.6, 0.4)}))


# ===========================================================================================
# private terraces
# ===========================================================================================

## The furniture of a private terrace at one bay: a pergola run over blank bays, a big pot with a
## low palm or a banana beside a flat, deck chairs as flat shapes. All on the terrace floor between
## the riser and the planter.
static func _terrace(b, near, ctx, g: Dictionary, bay: Dictionary, col: Dictionary, acc: Dictionary) -> void:
	var rs: Dictionary = g["rs"]
	if rs.is_empty():
		return
	var ba = bay.get("a", [0.0, 0.0])
	var lo := maxf(float(ba[0]), float(g["a0"]) + 1.0)
	var hi := minf(float(ba[1]), float(g["a1"]) - 1.0)
	if hi - lo < 3.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(bay.get("seed", 0)) + 307
	var word := String(bay.get("word", "B"))
	var fr: Prim.Fr = g["fr"]
	var y := float(g["y"])
	var rf := float(g["r_foot"])
	var ri := float(g["r_out"]) - float(g["pw"])
	if word == "B" or word == "V":
		if bool(bay.get("pergola", false)) or rng.randf() < PERGOLA_P:
			_pergola(b, ctx, g, lo + 0.8, hi - 0.8, rng, col, acc)
		elif rng.randf() < CHAIR_P:
			var nc := rng.randi_range(1, 2)
			var a := rng.randf_range(lo + 1.0, hi - 1.0 - float(nc - 1) * 1.0)
			for k in nc:
				_deck_chair(near, fr, a + float(k) * 1.0, (rf + ri) * 0.5, y, rng.randf() < 0.5, col)
	elif rng.randf() < POT_P:
		# a big pot against the wall beside the flat's window, a low palm or a banana in it
		var wa := float(bay.get("window_a", float(bay.get("mid", lo))))
		var pa := clampf(wa + (2.0 if rng.randf() < 0.5 else -2.0), lo + 0.8, hi - 0.8)
		var pp := fr.p(pa, rf + 0.65, y)
		_pot(near, pp, 0.85, 0.42, col)
		var kind := "palm_low" if rng.randf() < 0.55 else "banana"
		var hh := rng.randf_range(3.2, 4.5) if kind == "palm_low" else rng.randf_range(2.4, 3.2)
		_add(acc, Flora.rows(kind, PackedVector3Array([pp + Vector3(0.0, 0.8, 0.0)]), PackedFloat32Array([hh]),
			{"seed": rng.randi(), "lit": 0.05}))


## A concrete pergola run: posts by the planter, a beam along them, cross beams back into the
## riser (sunk in it); short vines hang from the beam.
static func _pergola(b, ctx, g: Dictionary, lo: float, hi: float, rng: RandomNumberGenerator, col: Dictionary, acc: Dictionary) -> void:
	if hi - lo < 2.5:
		return
	var fr: Prim.Fr = g["fr"]
	var rs: Dictionary = g["rs"]
	var y := float(g["y"])
	var ri := float(g["r_out"]) - float(g["pw"])
	var rp := ri - 0.3
	var top := y + PERGOLA_H
	var wall_r := float(rs["r0"]) - float(rs["lean"]) * PERGOLA_H - 0.1
	var sp := {"front": col["stone"], "side": col["stone_side"], "top": col["stone_top"], "bottom": col["stone_under"]}
	var n := maxi(1, int(ceil((hi - lo) / rng.randf_range(PERGOLA_STEP[0], PERGOLA_STEP[1]))))
	for k in n + 1:
		var a := lerpf(lo, hi, float(k) / float(n))
		Prim.lbox(b, fr, a - 0.12, a + 0.12, rp - 0.12, rp + 0.12, y - Prim.SINK, top, sp, false)
		Prim.lbox(b, fr, a - 0.1, a + 0.1, wall_r, rp + 0.25, top, top + 0.28, sp)
	Prim.lbox(b, fr, lo - 0.25, hi + 0.25, rp - 0.14, rp + 0.14, top - 0.02, top + 0.3, sp)
	var vp := PackedVector3Array()
	var vh := PackedFloat32Array()
	var t := lo + rng.randf_range(0.2, 1.0)
	while t < hi - 0.5:
		if rng.randf() < 0.6:
			vp.append(fr.p(t, rp + 0.18, top + 0.3))
			vh.append(rng.randf_range(0.8, 1.6))
		t += rng.randf_range(0.8, 1.6)
	if not vp.is_empty():
		_add(acc, Flora.rows("vine", vp, vh, {"seed": rng.randi(), "out": g["n_out"], "lit": 0.05}))


## A deck chair as flat shapes: a reclined seat panel on two leg bars, its back raised toward
## `head` (true: higher a). Along the ledge.
static func _deck_chair(near, fr: Prim.Fr, a: float, r: float, y: float, head: bool, col: Dictionary) -> void:
	var sg := 1.0 if head else -1.0
	var hw := 0.3
	var f0 := fr.p(a - sg * 0.8, r, y + 0.32)
	var f1 := fr.p(a + sg * 0.35, r, y + 0.4)
	var h1 := fr.p(a + sg * 0.8, r, y + 0.95)
	var s: Vector3 = fr.n * hw
	var seat: Color = col["seat"]
	Prim.two_sided(near, f0 - s, f1 - s, f1 + s, f0 + s, seat)
	Prim.two_sided(near, f1 - s, h1 - s, h1 + s, f1 + s, seat)
	var iron: Color = col["iron"]
	for q in [f0, f1]:
		Prim.bar(near, Vector3(q.x, y - Prim.SINK, q.z), q, 0.05, 0.05, iron)


## A big tapered pot standing on the floor at p: h tall, r the half width of its rim.
static func _pot(near, p: Vector3, h: float, r: float, col: Dictionary) -> void:
	var rb := r * 0.72
	var y0 := p.y - Prim.SINK
	var y1 := p.y + h
	var c := [Vector3(p.x - rb, y0, p.z - rb), Vector3(p.x + rb, y0, p.z - rb), Vector3(p.x + rb, y0, p.z + rb), Vector3(p.x - rb, y0, p.z + rb),
		Vector3(p.x - r, y1, p.z - r), Vector3(p.x + r, y1, p.z - r), Vector3(p.x + r, y1, p.z + r), Vector3(p.x - r, y1, p.z + r)]
	var pc: Color = col.get("pot", POT)
	Prim.hexa(near, c, {"front": pc, "side": pc.darkened(0.12), "top": col["soil"], "bottom": pc.darkened(0.3)}, Vector3.ZERO, false)


# ===========================================================================================
# helpers
# ===========================================================================================

## A box in a wall basis W: x0..x1 along, y0..y1 up, z0..z1 out from the vertical plane through
## its point (Prim's own _wbox, kept here so the kit calls only Prim's public shapes).
static func _wbox(b, W: Prim.Wall, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, pal) -> void:
	Prim.hexa(b, [W.q(x0, y0, z0), W.q(x1, y0, z0), W.q(x1, y0, z1), W.q(x0, y0, z1),
		W.q(x0, y1, z0), W.q(x1, y1, z0), W.q(x1, y1, z1), W.q(x0, y1, z1)], pal, W.h)


## The opening palette: reveals, cheeks and surrounds a shade darker than the riser, so they read
## as depth (shadowed reveals) and not as light frames standing on the wall.
static func _deep(col: Dictionary) -> Dictionary:
	var dc := col.duplicate()
	dc["stone"] = col["stone_side"]
	dc["stone_top"] = col["stone_side"]    # no lit tops: from below and from the city they read as light frames
	dc["stone_side"] = col["recess_side"]
	dc["recess"] = col["recess_side"]   # a loggia's back: dark, but not a black hole
	return dc


## The yaw (radians about +y, 0 faces +z) of a horizontal direction: the convention of flora rows.
static func _yaw(v: Vector3) -> float:
	return atan2(v.x, v.z)


static func _verts(b) -> int:
	if b == null:
		return 0
	return b.surf.size() + b.win.size() + b.glowbuf.size() + b.over.size()


## Add rows of one kind to this step's collection (kind name -> rows).
static func _add(acc: Dictionary, rows: Dictionary) -> void:
	if int(rows.get("n", 0)) <= 0:
		return
	var nm: String = Flora.KIND_NAMES[int(rows["kind"])]
	acc[nm] = Flora.append(acc.get(nm, {}), rows)


static func _add_all(acc: Dictionary, rows_by_kind: Dictionary) -> void:
	for nm in rows_by_kind:
		_add(acc, rows_by_kind[nm])


## This step's plants into ctx.flora: one entry per kind and range for the whole job (the index
## of each entry is kept in the ctx's metadata), so a piece makes one MultiMesh per kind and not
## one per ledge. Returns the plants added.
static func _flush_flora(ctx, acc: Dictionary) -> int:
	var idx: Dictionary = ctx.get_meta("ledge_flora_ix", {})
	var n := 0
	for nm in acc:
		var rows: Dictionary = acc[nm]
		var cnt := int(rows.get("n", 0))
		if cnt <= 0:
			continue
		n += cnt
		var rk := Flora.range_key(nm)
		var key := "%s|%s" % [nm, rk]
		if idx.has(key) and int(idx[key]) < ctx.flora.size():
			var e: Array = ctx.flora[int(idx[key])]
			e[2] = Flora.append(e[2], rows)
		else:
			idx[key] = ctx.flora.size()
			ctx.flora.append([nm, rk, rows])
	ctx.set_meta("ledge_flora_ix", idx)
	return n


## light.halo_rows appended one entry to ctx.halos; fold it into this job's ledge halo entry.
static func _merge_halos(ctx) -> void:
	if ctx.halos.is_empty():
		return
	var last: Array = ctx.halos[ctx.halos.size() - 1]
	if ctx.has_meta("ledge_halo_ix"):
		var i := int(ctx.get_meta("ledge_halo_ix"))
		if i < ctx.halos.size() - 1 and String(ctx.halos[i][0]) == String(last[0]):
			ctx.halos.pop_back()
			var e: Array = ctx.halos[i]
			e[1] = Flora.append(e[1], last[1])
			return
	ctx.set_meta("ledge_halo_ix", ctx.halos.size() - 1)


## One note per job and pass, rewritten by every ledge step: steps, vertices, plants, halos and
## worker time in all, and the slowest ledge.
static func _stat(ctx, pass_: String, verts: int, plants: int, halos: int, us: int, id: String, plant_us := 0) -> void:
	var key := "ledge_stat_" + pass_
	var st: Dictionary = ctx.get_meta(key, {"n": 0, "v": 0, "p": 0, "h": 0, "us": 0, "worst": 0, "worst_id": "", "note": -1})
	st["n"] = int(st["n"]) + 1
	st["v"] = int(st["v"]) + verts
	st["p"] = int(st["p"]) + plants
	st["h"] = int(st["h"]) + halos
	st["us"] = int(st["us"]) + us
	st["pl_us"] = int(st.get("pl_us", 0)) + plant_us
	if us > int(st["worst"]):
		st["worst"] = us
		st["worst_id"] = id
	var what := "plants" if pass_ == "full" else "lit windows"
	var line := "ledge %s: %d ledge steps, %d verts, %d %s, %d porch halos, %.1f ms in all, %.0f verts and %.2f ms per ledge, worst %.2f ms (%s); planters and their planting %.1f ms" % [
		pass_, int(st["n"]), int(st["v"]), int(st["p"]), what, int(st["h"]), float(st["us"]) / 1000.0,
		float(st["v"]) / float(st["n"]), float(st["us"]) / 1000.0 / float(st["n"]), float(st["worst"]) / 1000.0, String(st["worst_id"]), float(st["pl_us"]) / 1000.0]
	var ni := int(st["note"])
	if ni >= 0 and ni < ctx.notes.size():
		ctx.notes[ni] = line
	else:
		st["note"] = ctx.notes.size()
		ctx.notes.append(line)
	ctx.set_meta(key, st)
