extends RefCounted
## BLUNT TOPS of the generated towers (lot towers, the main canyon's free towers, the outer city,
## the far skyline). The owner rejected the pointed and toothed roofs (2026-12-04: a sharp spire
## with a needle was "too pointy", a stone pyramid with a needle over toothed setbacks looked
## "too much like a castle"), so no generated tower carries a needle, a pyramid or a stack of many
## small setbacks any more. Instead each tower gets ONE top from a small family of blunt forms,
## each a closed solid of a few big pieces, all taken from forms in this repo that were not
## objected to (backdrop/buildings/*.gd, tower/regions/):
##   attic   a flat head with a short recessed attic (backdrop slab / octagon heads)
##   sealed  a plain sealed block on a head band (ziggurat's vault block)
##   tiers   two or three big telescoping blunt tiers
##   stair   a slab whose roof climbs in three big steps along its long axis (THE CENTRAL EXCHANGE)
##   fin     a single thick fin standing on the roof (a flat bar: at least 0.28 x the roof's width
##           thick; lot towers only)
##   drum    a short attic with a blunt octagonal beacon drum on it (THE BEACON TOWER)
##   hall    a round hall roof (a barrel vault along the long axis; only on broad roofs, WIDE_W,
##           at most one in any HALL_SPACING; no stacks: short stacks read as ears / teeth)
##   gear    working roof gear sized to the building: a plant house with a dish and a short,
##           thick antenna group (never a lone rod, never a mast with a crossarm)
## FAR AND DECO TOWERS (outer city, far skyline, free towers; everything seen against the sky)
## carry only blunt mass forms (DECO_BAN: no gear, fin or hall there), except a broad roof below
## the top layer seen from above (WEIGHTS "wide").
## Weights per district (a district reads as one family); callers keep neighbours apart (pick()
## avoids the forms in `avoid`). A top never rises above the old top (crown + spire) it replaces.
## Everything here draws from the rng it is given: callers pass a SEPARATE generator seeded from
## the tower's own seed, never one that feeds the layout.
## Axes: x east, d depth north (world z = -d), y up. Footprints f = [x0, x1, d0, d1].

const Plan = preload("res://openworld/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Paint = preload("res://openworld/gen/paint.gd")

## How far (x the top's short side) a form may rise above the old flat roof into the budget the
## old spire left (never above the old spire's tip).
const RISE := {"attic": 0.08, "sealed": 0.14, "tiers": 0.18, "stair": 0.3, "fin": 0.5, "drum": 0.45, "hall": 0.4, "gear": 0.9}

## District families (weights). Quarters of the grid: north / south of the main canyon, west / east
## of the D|E canyon; the named districts have their own; "canyon" = the slim free towers standing
## in the main canyon; "far" = the far skyline's big silhouettes.
const WEIGHTS := {
	"nw": {"attic": 3.0, "tiers": 3.0, "stair": 2.0, "fin": 1.0, "drum": 1.0, "hall": 0.4, "sealed": 1.5, "gear": 0.6},
	"ne": {"attic": 2.0, "tiers": 2.0, "stair": 1.0, "fin": 2.5, "drum": 2.0, "hall": 0.4, "sealed": 1.0, "gear": 0.6},
	"sw": {"attic": 2.0, "tiers": 2.0, "stair": 1.0, "fin": 0.6, "drum": 0.6, "hall": 2.0, "sealed": 2.5, "gear": 0.8},
	"se": {"attic": 2.5, "tiers": 3.0, "stair": 2.5, "fin": 1.0, "drum": 1.0, "hall": 1.0, "sealed": 1.0, "gear": 0.8},
	"Kasino": {"attic": 2.0, "tiers": 3.0, "drum": 3.0, "fin": 1.0, "sealed": 1.0},
	"Maschinenhalle": {"hall": 4.0, "sealed": 2.0, "attic": 1.0, "gear": 1.0},
	"Hangar": {"gear": 3.0, "stair": 2.0, "sealed": 1.5, "attic": 1.0},
	"Mordhaus": {"sealed": 3.0, "attic": 2.0, "tiers": 1.0},
	"Kreuzung": {"tiers": 2.0, "attic": 2.0, "stair": 1.5, "sealed": 1.0},
	"canyon": {"attic": 3.0, "sealed": 2.0, "tiers": 2.5, "drum": 1.5},
	# (judging round 2: slim far towers had all become plain sticks: more tiers and stair heads)
	"far": {"attic": 2.0, "tiers": 2.5, "stair": 1.5, "drum": 0.4, "sealed": 2.0},
	# broad low roofs seen from above (outer city, footprint >= WIDE_W): the top fills the plan,
	# no big empty deck (the owner: "too open and empty"); neighbours differ, few vaults
	"wide": {"hall": 1.0, "attic": 1.8, "gear": 1.0, "sealed": 1.4},
}

## STEP LIMIT (judging round 1: long telescoping stacks read as the rejected stepped pyramid /
## "castle"): the visible steps of a tower above layer 0 (its own setbacks, the crown tiers drawn,
## and the top's steps) are at most STEP_LIMIT. Over 2 setbacks a top is one piece.
const STEP_LIMIT := 3
## A footprint at least this wide (short side, m) counts as a broad roof (WEIGHTS "wide").
const WIDE_W := 40.0
## Working gear only on roofs at least this wide (short side, m): on a slender tower one mast
## reads as the rejected needle.
const GEAR_MIN_W := 25.0
## Forms never on deco towers (outer, far, free; their tops stand against the sky), except on a
## broad low roof (WEIGHTS "wide"): seen edge-on or from afar a fin or a mast reads as a needle.
const DECO_BAN := ["gear", "fin", "hall"]
## At most one hall vault within this distance (m, between centres): a row of vaults read as a
## heap of loaves (judging round 2).
const HALL_SPACING := 320.0
## Vault segments (a painted curve, no visible facets near the camera).
const VAULT_SEGS := 20
## Stair top only on a slab: long side at least this, and this many times the short side.
const STAIR_MIN_L := 40.0
const STAIR_RATIO := 1.4


## Steps a form adds above the roof it stands on, seen from the side.
static func steps_of(form: String, steps_below := 0) -> int:
	match form:
		"tiers":
			return 2
		"stair":
			return 3
		"drum":
			return 1 if steps_below >= 2 else 2
	return 1


## May `form` stand on footprint f over a stack with steps_below setbacks?
## deco: a deco tower (DECO_BAN applies unless it is a broad low roof).
static func legal(form: String, f: Array, steps_below: int, wide := false, deco := false) -> bool:
	var wx: float = f[1] - f[0]
	var wd: float = f[3] - f[2]
	var w := minf(wx, wd)
	var L := maxf(wx, wd)
	var broad := wide and w >= WIDE_W
	if broad and not (WEIGHTS["wide"] as Dictionary).has(form):
		return false
	if deco and not broad and DECO_BAN.has(form):
		return false
	if steps_below + steps_of(form, steps_below) > STEP_LIMIT and form != "attic" and form != "sealed" and form != "fin":
		return false
	match form:
		"stair":
			return steps_below == 0 and L >= STAIR_MIN_L and L >= STAIR_RATIO * w
		"gear":
			return w >= GEAR_MIN_W
		"hall":
			return w >= WIDE_W and not _hall_near(f)
	return true


## Centres of the hall vaults drawn in this build (reset with counts, gen/emit_towers.gd).
static var halls: Array = []


static func _hall_near(f: Array) -> bool:
	var c := Vector2((f[0] + f[1]) * 0.5, (f[2] + f[3]) * 0.5)
	for h: Vector2 in halls:
		if h.distance_to(c) < HALL_SPACING:
			return true
	return false


## Note what was drawn on footprint f (a hall keeps the next ones away).
static func drawn(form: String, f: Array) -> void:
	if form == "hall":
		halls.append(Vector2((f[0] + f[1]) * 0.5, (f[2] + f[3]) * 0.5))


## `form` if it is legal here, else a legal one from table (weighted, not in avoid); attic last.
static func fit(rng: RandomNumberGenerator, form: String, table: Dictionary, avoid: Array, f: Array, steps_below: int, wide := false, deco := false) -> String:
	var broad := wide and minf(f[1] - f[0], f[3] - f[2]) >= WIDE_W
	if broad:
		table = WEIGHTS["wide"]
	if legal(form, f, steps_below, wide, deco) and not (broad and avoid.has(form)):
		return form
	var t2 := {}
	for k in table:
		if legal(String(k), f, steps_below, wide, deco):
			t2[k] = table[k]
	if t2.is_empty():
		for k in ["sealed", "attic"]:
			t2[k] = 1.0
	return pick(rng, t2, avoid + [form])


## The family of a cell (c, r) on the grid's pitch (grid lots and the outer city's lots alike).
static func table_for(c: int, r: int, district := "") -> Dictionary:
	if district != "" and WEIGHTS.has(district):
		return WEIGHTS[district]
	var north := r < Plan.MAIN_AFTER_ROW
	var west := c < Plan.COLS / 2
	return WEIGHTS[("n" if north else "s") + ("w" if west else "e")]


## A weighted pick from table, never one of the forms in avoid (unless nothing else is left).
static func pick(rng: RandomNumberGenerator, table: Dictionary, avoid: Array) -> String:
	var tot := 0.0
	for k in table:
		if not avoid.has(k):
			tot += float(table[k])
	if tot <= 0.0:
		return pick(rng, table, []) if not avoid.is_empty() else String(table.keys()[0])
	var u := rng.randf() * tot
	for k in table:
		if avoid.has(k):
			continue
		u -= float(table[k])
		if u <= 0.0:
			return String(k)
	for k in table:
		if not avoid.has(k):
			return String(k)
	return "attic"


## A fresh generator for a tower's dressing, from its own seed (never a layout generator).
static func rng_of(seed: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = seed
	return g


static func _inset(f: Array, kx: float, kd: float) -> Array:
	var w: float = f[1] - f[0]
	var dd: float = f[3] - f[2]
	return [f[0] + w * kx, f[1] - w * kx, f[2] + dd * kd, f[3] - dd * kd]


static func _box(f: Array, y0: float, y1: float) -> Dictionary:
	return {"t": "box", "f": f, "y0": y0, "y1": y1}


## The pieces of one top on footprint f: it starts at y0 (the bottom of the solid it replaces, so
## the old flat roof y_roof keeps its place within it) and may rise up to y_lim (>= y_roof).
## Returns [{"t": "box", "f", "y0", "y1"} | {"t": "oct", "x", "d", "r", "y0", "y1"} |
## {"t": "vault", "f", "y0", "r", "ax"}], bottom up; [] if nothing fits (then draw the plain solid).
## steps_below: how many setbacks the stack already has under it (the tiers then take fewer steps,
## so no stack piles up into the "castle" the owner rejected).
## wide: a broad roof seen from above (WIDE_W): the attic covers most of the deck.
## (Callers pick the form with fit() first: plan() draws what it is given.)
static func plan(form: String, f: Array, y0: float, y_roof: float, y_lim: float, rng: RandomNumberGenerator, steps_below := 0, wide := false) -> Array:
	var wx: float = f[1] - f[0]
	var wd: float = f[3] - f[2]
	var w := minf(wx, wd)
	if w < 6.0 or y_roof - y0 < 4.0:
		return []
	var budget := maxf(y_lim - y_roof, 0.0)
	if form == "gear" and (w < GEAR_MIN_W or y_roof - y0 < 6.0):
		form = "attic"
	if form == "stair" and steps_below > 0:
		form = "sealed"
	var y1 := y_roof + minf(budget, float(RISE.get(form, 0.1)) * w)
	var H := y1 - y0
	var along_x := wx >= wd
	var out: Array = []
	match form:
		"attic":
			if wide and w >= WIDE_W:
				# a broad roof: a low head and a recessed attic over most of the deck
				var a := clampf(0.14 * w, 5.0, 0.4 * H)
				out.append(_box(f, y0, y1 - a))
				out.append(_box(_inset(f, rng.randf_range(0.05, 0.08), rng.randf_range(0.05, 0.08)), y1 - a, y1))
			else:
				var a := clampf(0.2 * w, 5.0, 0.35 * H)
				out.append(_box(f, y0, y1 - a))
				out.append(_box(_inset(f, rng.randf_range(0.1, 0.16), rng.randf_range(0.1, 0.16)), y1 - a, y1))
		"sealed":
			var s := clampf(0.45 * H, 8.0, 0.6 * H)
			var band := clampf(0.04 * w, 1.5, 3.0)
			out.append(_box(f, y0, y1 - s - band))
			out.append(_box(_inset(f, 0.03, 0.03), y1 - s - band, y1 - s))
			out.append(_box(_inset(f, rng.randf_range(0.14, 0.2), rng.randf_range(0.14, 0.2)), y1 - s, y1))
		"tiers":
			var n := 3 if (H > 0.9 * w and rng.randf() < 0.5 and steps_below == 0) else 2
			var fr: Array = [0.58, 0.42] if n == 2 else [0.46, 0.32, 0.22]
			var cur: Array = f
			var y := y0
			for i in n:
				var th: float = H * float(fr[i])
				out.append(_box(cur, y, y + th if i < n - 1 else y1))
				y += th
				# (pass 3, item 4) each tier steps in TIER_IN metres, not 11-16 % of its width: seen from
				# above the old insets were wide bare decks stacked into a cake; the same draws
				var k := rng.randf_range(0.11, 0.16)
				var kd := rng.randf_range(0.8, 1.2)
				var m := lerpf(TIER_IN.x, TIER_IN.y, (k - 0.11) / 0.05)
				cur = _inset(cur, m / maxf(cur[1] - cur[0], 1.0), m * kd / maxf(cur[3] - cur[2], 1.0))
				if cur[1] - cur[0] < 5.0 or cur[3] - cur[2] < 5.0:
					break
		"stair":
			var base_top := y0 + H * 0.45
			out.append(_box(f, y0, base_top))
			var dir := 1.0 if rng.randf() < 0.5 else -1.0
			var lo: float = f[0] if along_x else f[2]
			var hi: float = f[1] if along_x else f[3]
			var L := hi - lo
			var y := base_top
			for i in 3:
				var frac := 1.0 - 0.3 * float(i)
				var a := lo if dir > 0.0 else hi - L * frac
				var b := lo + L * frac if dir > 0.0 else hi
				var yn := base_top + (y1 - base_top) * float(i + 1) / 3.0
				var g: Array = [a, b, f[2], f[3]] if along_x else [f[0], f[1], a, b]
				if i > 0:
					var ins := (wd if along_x else wx) * 0.06
					g = [g[0], g[1], g[2] + ins, g[3] - ins] if along_x else [g[0] + ins, g[1] - ins, g[2], g[3]]
				out.append(_box(g, y, yn))
				y = yn
		"fin":
			var fh := clampf(0.55 * H, 8.0, 0.8 * H)
			var base_top := y1 - fh
			out.append(_box(f, y0, base_top))
			# a flat bar, never a blade: thick enough that edge-on it is a block, not a rod
			var t := maxf(0.28 * w, 3.0)
			fh = minf(fh, 2.2 * t)
			base_top = y1 - fh
			out[0] = _box(f, y0, base_top)
			var L := (wx if along_x else wd) * rng.randf_range(0.45, 0.6)
			var cx: float = (f[0] + f[1]) * 0.5
			var cd: float = (f[2] + f[3]) * 0.5
			var g: Array = [cx - L * 0.5, cx + L * 0.5, cd - t * 0.5, cd + t * 0.5] if along_x else [cx - t * 0.5, cx + t * 0.5, cd - L * 0.5, cd + L * 0.5]
			out.append(_box(g, base_top, y1))
		"drum":
			var dh := clampf(0.55 * H, 8.0, 0.7 * w)
			dh = minf(dh, 0.8 * H)
			var base_top := y1 - dh
			out.append(_box(f, y0, base_top))
			# (pass 3, item 4: a small drum on a big bare plate, or on an attic on a plate, read as a
			# cake) the drum always stands straight on the roof and fills it: across its flats
			# DRUM_FILL of the roof on BOTH axes (an elongated octagon on a slab), so the plate round
			# it is a narrow ledge, never wider than about 1.5 x the drum; the same draws
			var u := (rng.randf_range(0.6, 0.8) - 0.6) / 0.2
			var s := lerpf(DRUM_FILL.x, DRUM_FILL.y, u) / (2.0 * cos(PI / 8.0))
			out.append({"t": "oct", "x": (f[0] + f[1]) * 0.5, "d": (f[2] + f[3]) * 0.5, "r": s * w, "rx": s * wx, "rd": s * wd, "y0": base_top, "y1": y1})
		"hall":
			var r := 0.5 * w * 0.86
			r = minf(r, 0.5 * H)
			if r < 4.0:
				return plan("attic", f, y0, y_roof, y_lim, rng, steps_below, wide)
			var base_top := y1 - r * 1.35
			out.append(_box(f, y0, base_top))
			var ins := 0.5 * (w - 2.0 * r)
			var L := (wx if along_x else wd)
			var vf: Array = [f[0] + L * 0.08, f[1] - L * 0.08, f[2] + ins, f[3] - ins] if along_x else [f[0] + ins, f[1] - ins, f[2] + L * 0.08, f[3] - L * 0.08]
			out.append({"t": "vault", "f": vf, "y0": base_top, "r": r, "ax": 0 if along_x else 1})
		"gear":
			# WORKING ROOF GEAR sized to the building (only on broad roofs, GEAR_MIN_W): the old flat
			# roof stays; on it a plant house (the dominant piece), on that a dish on a short
			# pedestal, and beside it a short, thick antenna group (judging round 2: a lone mast or a
			# mast with a crossarm read as the rejected needle from afar and as a cross from near):
			# masts 2.5 m to 0.15 x the roof's short side thick, the group at most twice as tall as
			# it is wide, no crossarm.
			var ph := clampf(0.12 * w, 3.5, 7.0)
			if budget < ph + 3.0:
				return plan("attic", f, y0, y_roof, y_lim, rng, steps_below, wide)
			out.append(_box(f, y0, y_roof))
			var ex := clampf(0.17 * (wx if along_x else wd), 5.0, 14.0)
			var ed := clampf(0.13 * (wd if along_x else wx), 4.0, 10.0)
			if not along_x:
				var tmp := ex
				ex = ed
				ed = tmp
			var cx: float = (f[0] + f[1]) * 0.5 + wx * rng.randf_range(-0.12, 0.12)
			var cd: float = (f[2] + f[3]) * 0.5 + wd * rng.randf_range(-0.12, 0.12)
			out.append(_box([cx - ex, cx + ex, cd - ed, cd + ed], y_roof, y_roof + ph))
			var yb := y_roof + ph
			var room := minf(budget - ph, 0.5 * w)
			var e := 1.0 if rng.randf() < 0.5 else -1.0
			# the dish: a broad disc on a pedestal at one end of the plant house
			var dr := clampf(0.1 * w, 3.0, 6.5)
			dr = minf(dr, 0.9 * minf(ex, ed))
			var dx := cx + (e * (ex - dr) if along_x else 0.0)
			var dd := cd + (0.0 if along_x else e * (ed - dr))
			var pd := minf(1.6, room * 0.3)
			out.append({"t": "oct", "x": dx, "d": dd, "r": dr * 0.4, "y0": yb, "y1": yb + pd})
			out.append({"t": "oct", "x": dx, "d": dd, "r": dr, "y0": yb + pd, "y1": yb + pd + minf(2.0, room * 0.3), "bottom": true})
			# the antenna group at the other end: 2-3 thick masts, height <= 2 x the group's width
			var mt := clampf(0.06 * w, 2.5, 0.15 * w)
			var n := rng.randi_range(2, 3)
			var gw := n * mt + (n - 1) * 0.6 * mt
			var mh := minf(2.0 * gw, room)
			if mh >= 4.0:
				var ax := cx - (e * (ex - gw * 0.5) if along_x else 0.0)
				var ad := cd - (0.0 if along_x else e * (ed - gw * 0.5))
				for k in n:
					var off := -gw * 0.5 + mt * 0.5 + float(k) * 1.6 * mt
					var hh := mh * (1.0 if k == 0 else rng.randf_range(0.6, 0.85))
					var x := ax + (off if along_x else 0.0)
					var d := ad + (0.0 if along_x else off)
					out.append(_box([x - mt * 0.5, x + mt * 0.5, d - mt * 0.5, d + mt * 0.5], yb, yb + hh))
		_:
			return []
	return out


## Top of a planned top (its highest piece).
static func top_of(prims: Array) -> float:
	var t := -INF
	for pr in prims:
		match String(pr["t"]):
			"vault":
				t = maxf(t, float(pr["y0"]) + float(pr["r"]))
			"hip":
				t = maxf(t, float(pr["y1"]))
			_:
				t = maxf(t, float(pr["y1"]))
	return t


# ---------------------------------------------------------------------------------------------
# Drawing: into a Builder with Kit colours (the lot towers, emit_towers.gd) ...

static func emit_kit(b, prims: Array) -> void:
	# (fix round 2) the slot up a top of stacked boxes on the lot towers too
	var nb := 0
	for pr in prims:
		nb += 1 if String(pr["t"]) == "box" else 100
	if nb >= 2 and nb < 100:
		for pr in prims:
			slot_b(b, pr["f"], float(pr["y0"]), float(pr["y1"]))
	for pr in prims:
		match String(pr["t"]):
			"box":
				var f: Array = pr["f"]
				Paint.box_b(b, f[0], f[1], pr["y0"], pr["y1"], f[2], f[3])
			"oct":
				_oct(pr, func(a, bb, c, d, n): b.quad(a, bb, c, d, _kit_col(n, a.y), n), func(a, bb, c, n): b.tri(a, bb, c, _kit_col(n, a.y), n))
			"vault":
				_vault(pr, func(a, bb, c, d, n): b.quad(a, bb, c, d, _kit_col(n, a.y), n), func(a, bb, c, n): b.tri(a, bb, c, _kit_col(n, a.y), n))
			"hip":
				var f: Array = pr["f"]
				Paint.box_b(b, f[0], f[1], pr["y0"], pr["ye"], f[2], f[3])
				_hip(pr, func(a, bb, c, d, n): b.quad(a, bb, c, d, _hip_col(n, (a.y + c.y) * 0.5), n), func(a, bb, c, n): b.tri(a, bb, c, _hip_col(n, (a.y + c.y) * 0.5), n))


## THE CAPPED ROOF (pass 3, item 2): a lot tower that Plan.LAYER_CAPS cuts below its rolled height
## (gen/massing.gd _cap_top) is a low block seen from above by flying players; a blunt top of boxes
## there was a big bare flat plate (the owner's "too open and empty"). It gets one low HIPPED
## attic mass instead: the footprint's walls up to the eave at HIP_EAVE of the height, then four
## roof planes up to a ridge along the long side (the end hips run HIP_END x the short side in, so
## the ridge stays long: a hipped roof, never a pyramid). One closed solid, no small pieces; never
## higher than the top it replaces (y1). The planes are painted a quarter of the way from the wall they
## face and DEEP, so the hips read as planes, not as one dark plate.
const HIP_EAVE := 0.4
const HIP_END := 0.275
const HIP_DEEP := 0.25


static func hip(f: Array, y0: float, y1: float) -> Array:
	if y1 - y0 < 4.0 or minf(f[1] - f[0], f[3] - f[2]) < 6.0:
		return []
	return [{"t": "hip", "f": f, "y0": y0, "ye": y0 + HIP_EAVE * (y1 - y0), "y1": y1}]


static func _hip_col(n: Vector3, y: float) -> Color:
	var h := Vector3(n.x, 0.0, n.z).normalized()
	var o := Paint.stone("wall", y, h).lerp(Paint.stone("deep", y, Vector3.UP), HIP_DEEP)
	o.a = Paint.FW
	return o


## The four roof planes of a hip prim (closed over its walls' top).
static func _hip(pr: Dictionary, q: Callable, t: Callable) -> void:
	var f: Array = pr["f"]
	var ye: float = pr["ye"]
	var y1: float = pr["y1"]
	var along_d: bool = (f[3] - f[2]) > (f[1] - f[0])
	var u0: float = f[2] if along_d else f[0]
	var u1: float = f[3] if along_d else f[1]
	var v0: float = f[0] if along_d else f[2]
	var v1: float = f[1] if along_d else f[3]
	var vc := (v0 + v1) * 0.5
	var e := HIP_END * (v1 - v0)
	var P := func(u: float, v: float, y: float) -> Vector3:
		return Vector3(v, y, -u) if along_d else Vector3(u, y, -v)
	var c: Vector3 = (P.call(u0, v0, ye) + P.call(u1, v1, ye)) * 0.5
	var r0: Vector3 = P.call(u0 + e, vc, y1)
	var r1: Vector3 = P.call(u1 - e, vc, y1)
	var outn := func(pts: Array) -> Vector3:
		var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		var m: Vector3 = Vector3.ZERO
		for p in pts:
			m += p
		m /= float(pts.size())
		return -n if n.dot(m - c) < 0.0 else n
	for side in [v0, v1]:
		var pts := [P.call(u0, side, ye), P.call(u1, side, ye), r1, r0]
		q.call(pts[0], pts[1], pts[2], pts[3], outn.call(pts))
	for ends in [[u0, r0], [u1, r1]]:
		var pts := [P.call(ends[0], v0, ye), P.call(ends[0], v1, ye), ends[1]]
		t.call(pts[0], pts[1], pts[2], outn.call(pts))


static func _kit_col(n: Vector3, y := 0.0) -> Color:
	return Paint.stone("wall", y, n)


## ... or into deco_kit's batch with a palette p (backdrop towers). tip: ignored. DK.tower's
## maroon tip sat on the top metres of a needle; on a blunt top it became a maroon lid over a
## roof or a drum, which reads as red stone (red belongs to the sky), so the tops carry none.
static func emit_dk(bld, prims: Array, p: Array, _tip := false) -> void:
	_slot_dk(bld, prims)
	for pr in prims:
		var pp := p
		match String(pr["t"]):
			"box":
				var f: Array = pr["f"]
				DK.box(bld, f[0], f[1], pr["y0"], pr["y1"], f[2], f[3], pp)
			"oct":
				_oct(pr, func(a, bb, c, d, n): DK.quad(null, a, bb, c, d, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), _dk_col(pp, n, d.y), 0.0),
					func(a, bb, c, n): DK.tri(null, a, bb, c, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), 0.0))
			"vault":
				_vault(pr, func(a, bb, c, d, n): DK.quad(null, a, bb, c, d, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), _dk_col(pp, n, d.y), 0.0),
					func(a, bb, c, n): DK.tri(null, a, bb, c, n, _dk_col(pp, n, a.y), _dk_col(pp, n, bb.y), _dk_col(pp, n, c.y), 0.0))


## THE SLOT THROUGH THE TIERS (fix round 2: a tiers top over a plain shaft read as three bare boxes
## set on each other, "toy blocks or a wedding cake"): while SLOT_PAL is set (by the canyon's free
## towers and the outer canyon ends; since pass 3 not by the outer city's lots, whose face
## composition runs up through the top's base box instead; never by the far skyline or the lot
## towers), a top built of two or
## more boxes gets a DEEP slot up the middle of every face of each box broad and tall enough, the
## same slot the composition (gen/backdrop_outer.gd _face_plan) runs up the shaft below: the
## setbacks read as the telescoping tiers of one tower. Draws nothing random.
static var slot_pal: Array = []
const SLOT_K := 0.12
const SLOT_W := Vector2(2.4, 4.5)
const SLOT_O := 0.3
## NO NOTCHES (pass 3, item 6: on a short box under a lip the slot was a short black square cut
## into the cornice, close to the rejected teeth along a roof edge): a top box or crown tier carries
## its slot only when the slot is at least SLOT_TALL times as tall as it is wide (one tall channel
## that ends below the cornice); a shorter box carries none.
const SLOT_TALL := 3.0
## (pass 3, item 4) a tiers top steps in TIER_IN m (min, max) per tier; a drum fills DRUM_FILL of
## its roof across the flats.
const TIER_IN := Vector2(1.0, 2.0)
const DRUM_FILL := Vector2(0.8, 0.9)


static func slot_width(L: float) -> float:
	return clampf(L * SLOT_K, SLOT_W.x, SLOT_W.y)


static func _slot_dk(bld, prims: Array) -> void:
	if slot_pal.is_empty():
		return
	# boxes slot up the middle of their faces; an oct (a drum, fix round 2: a drum on its base read
	# as a three-box cake) up its four faces square to the axes; vaults keep their curve
	var boxes: Array = []
	for pr in prims:
		var t := String(pr["t"])
		if t == "box":
			boxes.append([pr["f"], float(pr["y0"]), float(pr["y1"]), -1.0])
		elif t == "oct":
			var r: float = pr["r"]
			var ax: float = float(pr.get("rx", r)) * cos(PI / 8.0)
			var ad: float = float(pr.get("rd", r)) * cos(PI / 8.0)
			var x: float = pr["x"]
			var d: float = pr["d"]
			boxes.append([[x - ax, x + ax, d - ad, d + ad], float(pr["y0"]), float(pr["y1"]), 2.0 * r * sin(PI / 8.0)])
	if boxes.is_empty() or (boxes.size() < 2 and float(boxes[0][2]) - float(boxes[0][1]) < 14.0):
		return
	for bx: Array in boxes:
		var f: Array = bx[0]
		var ya := float(bx[1]) + 0.5
		var yb := float(bx[2]) - 1.5
		if yb - ya < 4.0:
			continue
		for face in 4:
			var fo := DK.face_of(f, face)
			var L: float = float(fo[2]) - float(fo[1]) if float(bx[3]) < 0.0 else float(bx[3])
			if L < 8.0:
				continue
			var c: float = (float(fo[1]) + float(fo[2])) * 0.5
			var w := minf(slot_width(L), L * 0.3)
			if yb - ya < SLOT_TALL * w:
				continue
			DK.pilaster(bld, face, float(fo[0]), c - w * 0.5, c + w * 0.5, ya, yb, SLOT_O, slot_pal, slot_pal, true, true)


## The same slot into a Builder (the lot towers' tops and crown tiers, gen/emit_towers.gd): a DEEP
## box SLOT_O proud up the middle of each face of footprint f broad enough, y0..y1.
static func slot_b(b, f: Array, y0: float, y1: float) -> void:
	var ya := y0 + 0.5
	var yb := y1 - 1.5
	if yb - ya < 4.0:
		return
	var e := DK.EMBED
	var cx: float = (float(f[0]) + float(f[1])) * 0.5
	var cd: float = (float(f[2]) + float(f[3])) * 0.5
	var wx: float = float(f[1]) - float(f[0])
	var wd: float = float(f[3]) - float(f[2])
	if wx >= 8.0 and yb - ya >= SLOT_TALL * minf(slot_width(wx), wx * 0.3):
		var w := minf(slot_width(wx), wx * 0.3) * 0.5
		Paint.box_b(b, cx - w, cx + w, ya, yb, float(f[3]) - e, float(f[3]) + SLOT_O, "deep")
		Paint.box_b(b, cx - w, cx + w, ya, yb, float(f[2]) - SLOT_O, float(f[2]) + e, "deep")
	if wd >= 8.0 and yb - ya >= SLOT_TALL * minf(slot_width(wd), wd * 0.3):
		var w := minf(slot_width(wd), wd * 0.3) * 0.5
		Paint.box_b(b, float(f[1]) - e, float(f[1]) + SLOT_O, ya, yb, cd - w, cd + w, "deep")
		Paint.box_b(b, float(f[0]) - SLOT_O, float(f[0]) + e, ya, yb, cd - w, cd + w, "deep")


## The callable DK.tower's o.top wants: plans `form` with trng and draws it with palette p.
## The form is first fitted to the stack (fit(): the STEP LIMIT over DK.tower's setbacks, gear
## only on broad roofs, stair only on slabs; a replacement comes from `table`, never one in
## `avoid`); wide: a broad roof seen from above gets a top that fills it (WEIGHTS "wide").
## got (optional): receives "form" (what was drawn) and "steps" (setbacks + the top's steps).
## Every deco tower is "deco" for legal(): no gear, fin or hall unless it is a broad low roof.
static func dk_top(b, form: String, p: Array, trng: RandomNumberGenerator, table := {}, avoid := [], wide := false, got := {}) -> Callable:
	return func(f: Array, y0: float, y_roof: float, y_lim: float, tip: bool, steps := 0) -> bool:
		var fm := fit(trng, form, table if not table.is_empty() else {"attic": 1.0, "sealed": 1.0}, avoid, f, steps, wide, true)
		var pr := plan(fm, f, y0, y_roof, y_lim, trng, steps, wide)
		if blunt and steps >= 1 and not pr.is_empty():
			# BLUNT (pass 3, item 5): over the stack's setback the top is ONE more real step, a
			# plain attic set in BLUNT_ATTIC of the width per side (its own generator; the planned
			# form's draws are made as before and it stays the form noted for the neighbours)
			pr = _blunt_attic(f, y0, top_of(pr), rng_of(int(f[0] * 131.0) ^ int(f[2] * 977.0) ^ 0x5B1D7A11))
		got["form"] = fm
		# the head of the top's base box when it carries on the shaft's footprint (pass 3: the outer
		# city composes the shaft's faces on up to there), else the shaft top
		got["base_top"] = y0
		if not pr.is_empty() and String(pr[0]["t"]) == "box" and pr[0]["f"] == f:
			got["base_top"] = float(pr[0]["y1"])
		if not pr.is_empty():
			drawn(fm, f)
		got["steps"] = steps + steps_of(fm, steps)
		_count(fm, steps + steps_of(fm, steps))
		if pr.is_empty():
			return false
		emit_dk(b, pr, p, tip)
		return true


## BLUNT tops (pass 3, item 5): set by the outer city and the far skyline around their DK.tower
## calls (with o.blunt): a top over a setback is one plain attic step (_blunt_attic).
static var blunt := false
const BLUNT_ATTIC := Vector2(0.16, 0.22)


static func _blunt_attic(f: Array, y0: float, y1: float, rng: RandomNumberGenerator) -> Array:
	var w := minf(f[1] - f[0], f[3] - f[2])
	var H := y1 - y0
	var a := clampf(0.2 * w, 5.0, 0.4 * H)
	var k := rng.randf_range(BLUNT_ATTIC.x, BLUNT_ATTIC.y)
	return [_box(f, y0, y1 - a), _box(_inset(f, k, k * rng.randf_range(0.9, 1.1)), y1 - a, y1)]


## Top statistics of the build (forms and visible step counts), for the log.
static var counts := {}


static func _count(form: String, steps: int) -> void:
	counts[form] = int(counts.get(form, 0)) + 1
	var k := "steps%d" % steps
	counts[k] = int(counts.get(k, 0)) + 1


static func _dk_col(p: Array, n: Vector3, y: float) -> Color:
	if n.y > 0.55:
		return p[4]
	var t := DK._ramp_t(p, y)
	if absf(n.z) >= absf(n.x):
		return (p[0] as Color).lerp(p[1], t)
	return (p[2] as Color).lerp(p[3], t)


## Closed octagonal prism (sides, top; no bottom: it always stands on a roof).
static func _oct(pr: Dictionary, q: Callable, t: Callable) -> void:
	var x: float = pr["x"]
	var z: float = -float(pr["d"])
	var r: float = pr["r"]
	var rx: float = pr.get("rx", r)
	var rz: float = pr.get("rd", r)
	var y0: float = pr["y0"]
	var y1: float = pr["y1"]
	var pts: Array = []
	for i in 8:
		var a := (float(i) + 0.5) * TAU / 8.0
		pts.append(Vector2(x + rx * cos(a), z + rz * sin(a)))
	var top_c := Vector3(x, y1, z)
	var bot_c := Vector3(x, y0, z)
	var bottom: bool = pr.get("bottom", false)   # a platform free of the roof is closed below too
	for i in 8:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % 8]
		var m := (p0 + p1) * 0.5
		var n := Vector3(m.x - x, 0.0, m.y - z).normalized()
		q.call(Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(p1.x, y1, p1.y), Vector3(p0.x, y1, p0.y), n)
		t.call(top_c, Vector3(p0.x, y1, p0.y), Vector3(p1.x, y1, p1.y), Vector3.UP)
		if bottom:
			t.call(bot_c, Vector3(p1.x, y0, p1.y), Vector3(p0.x, y0, p0.y), Vector3.DOWN)


## Closed barrel vault: a half cylinder of radius r springing at y0 across the short side of f,
## run along x (ax 0) or d (ax 1); curved face, two end caps (fans), no bottom (it stands on a roof).
static func _vault(pr: Dictionary, q: Callable, t: Callable) -> void:
	var f: Array = pr["f"]
	var y0: float = pr["y0"]
	var r: float = pr["r"]
	var ax: int = pr["ax"]
	var segs := VAULT_SEGS
	# cross-section points (u across the short side from its centre, v up), from one side over the top
	var cs: Array = []
	for i in segs + 1:
		var a := PI * float(i) / float(segs)
		cs.append(Vector2(-r * cos(a), r * sin(a)))
	var cu: float = (f[2] + f[3]) * 0.5 if ax == 0 else (f[0] + f[1]) * 0.5
	var a0: float = f[0] if ax == 0 else f[2]
	var a1: float = f[1] if ax == 0 else f[3]
	var P := func(along: float, u: float, v: float) -> Vector3:
		if ax == 0:
			return Vector3(along, y0 + v, -(cu + u))
		return Vector3(cu + u, y0 + v, -along)
	for i in segs:
		var c0: Vector2 = cs[i]
		var c1: Vector2 = cs[i + 1]
		var m := (c0 + c1) * 0.5
		var nn := m.normalized()
		var n := Vector3(0.0, nn.y, -nn.x) if ax == 0 else Vector3(nn.x, nn.y, 0.0)
		q.call(P.call(a0, c0.x, c0.y), P.call(a1, c0.x, c0.y), P.call(a1, c1.x, c1.y), P.call(a0, c1.x, c1.y), n)
		# end caps (fan from the springing line's centre)
		var n0 := Vector3(-1, 0, 0) if ax == 0 else Vector3(0, 0, 1)
		var n1 := -n0
		t.call(P.call(a0, 0.0, 0.0), P.call(a0, c0.x, c0.y), P.call(a0, c1.x, c1.y), n0)
		t.call(P.call(a1, 0.0, 0.0), P.call(a1, c0.x, c0.y), P.call(a1, c1.x, c1.y), n1)
