extends RefCounted
## THE OUTER CITY (decoration only, into ctx.decor): RINGS rings of lots on the grid's pitch
## around the 8 x 6 grid, each with cheap deco massing (shaft, setbacks, crown, sometimes a
## spire): single towers, twin slabs, clusters of slim towers, a low block with a slim tower.
## Heights run from well below layer 0 to giants that out-top the grid. The main canyon line
## continues east and west (lot_rect keeps its 90 m gap for every column); out in rings 4-6 a
## few slim towers stand in it, so the long canyon view ends in layered towers, not a wall.
## The three lots of the police headquarters (Plan.police_lot, east of column H) stay empty.

const Plan = preload("res://openworld/plan.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Tops = preload("res://openworld/gen/tops.gd")
const Paint = preload("res://openworld/gen/paint.gd")

const RINGS := 6

static var stats := {}
static var _forms := {}   # Vector2i(c, r) -> the blunt tops drawn on that lot (neighbours differ)


## Half extents (x, d) of everything this file builds, for the far skyline to stay outside.
static func half_extent() -> Vector2:
	return Vector2(-Plan.X0 + RINGS * Plan.PITCH, Plan.D_TOP + RINGS * Plan.PITCH)


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	stats = {"lots": 0, "towers": 0, "panes": 0, "ribs": 0, "strips": 0}
	_forms = {}
	var H := Plan.top_y()
	var dep := maxf(float(Plan.tune["depth"]), 50.0)
	var gy := Plan.ground_y()
	for r in range(-RINGS, Plan.ROWS + RINGS):
		for c in range(-RINGS, Plan.COLS + RINGS):
			if c >= 0 and c < Plan.COLS and r >= 0 and r < Plan.ROWS:
				continue
			var ring := maxi(maxi(-c, c - Plan.COLS + 1), maxi(-r, r - Plan.ROWS + 1))
			var rng := RandomNumberGenerator.new()
			rng.seed = Plan.lot_seed(c, r) ^ 0x68E31DA4
			if rng.randf() < 0.05:
				continue
			if Plan.gardens_lot(c, r):   # THE GARDENS stand here (Plan.GARDENS_RECT)
				continue
			# the police headquarters stands there (Plan.police_lot). Every lot has its own seed, so
			# no other lot's massing re-rolls; but a skipped lot never enters _forms, so the top
			# families of its east and south neighbours (whose avoid lists read it) can differ from a
			# city without the police
			if Plan.police_lot(c, r):
				continue
			stats["lots"] += 1
			# the lot's top family: the grid quarter it lies off, never one its west, north-west, north
			# or north-east neighbour carries (judging round 2: a row of like vaults)
			var trng := Tops.rng_of(Plan.lot_seed(c, r) ^ 0x70B5EED1)
			var avoid: Array = []
			for nb in [Vector2i(c - 1, r), Vector2i(c - 1, r - 1), Vector2i(c, r - 1), Vector2i(c + 1, r - 1)]:
				avoid.append_array(_forms.get(nb, []))
			var form := Tops.pick(trng, Tops.table_for(c, r), avoid)
			var got := {"all": []}
			# lots flanking the main canyon's line out to ring 3 carry the canyon's lit groups on
			# (corner groups, gen/backdrop_depth.gd): +-1 = east / west of the grid, *2 on the south row
			var canyon := 0
			if ring <= 3 and (r == Plan.MAIN_AFTER_ROW - 1 or r == Plan.MAIN_AFTER_ROW):
				canyon = (1 if c >= Plan.COLS else -1) * (2 if r == Plan.MAIN_AFTER_ROW else 1)
			_lot(b, rng, Plan.lot_rect(c, r), ring, H, dep, gy, form, trng, Tops.table_for(c, r), avoid, got, canyon)
			_forms[Vector2i(c, r)] = got["all"]
	_canyon_ends(b, H, dep, gy)


## Roof height of one outer tower: low ones well below layer 0, most in the grid's range,
## some giants above it.
static func _height(rng: RandomNumberGenerator, ring: int, H: float, dep: float) -> float:
	var k := rng.randf()
	var low_p := 0.14 + 0.025 * ring
	var giant_p := 0.1 + 0.015 * ring
	if k < low_p:
		return -dep * rng.randf_range(0.05, 0.6)
	if k < low_p + giant_p:
		return H * rng.randf_range(1.12, 1.6)
	var lo := 0.35 if ring <= 2 else 0.05
	return H * rng.randf_range(lo, 1.08)


static func _style(rng: RandomNumberGenerator, ring: int) -> Dictionary:
	# silhouettes: broad ribs only on the first ring (within ~400 m of the grid)
	var ribbed := ring <= 1 and rng.randf() < 0.3
	return {"ribbed": ribbed, "storey": rng.randf_range(3.5, 4.0), "pane_h": rng.randf_range(1.7, 2.6),
		"colors": DK.pane_colors(rng, 0.85, 0.03), "cols": [0, 2] if ring <= 1 else ([0, 1] if ring <= 3 else [0, 0]),
		"slot_p": 0.35, "pair_p": 0.3, "gap": 1.0 + ring * 0.25, "layers": false,
		"pn": sky_pal(Paint.dk_flat("pier", "flank", PAINT_Y, PAINT_FW), Plan.top_y()), "pe": sky_pal(Paint.dk_flat("flank", "pier", PAINT_Y, PAINT_FW), Plan.top_y()), "calm": true}


## form / trng / table / avoid: the lot's blunt top (gen/tops.gd), fitted per tower to its stack
## (Tops.fit); got receives the form drawn ("all": every form drawn on the lot; the lot's own
## towers avoid each other's too). A broad roof below the top layer (seen from above) gets a top
## that fills it (Tops WEIGHTS "wide").
static func _lot(b, rng: RandomNumberGenerator, rc: Rect2, ring: int, H: float, dep: float, gy: float, form := "attic", trng: RandomNumberGenerator = null,
		table := {}, avoid := [], got := {}, canyon := 0) -> void:
	var p := Paint.dk_flat("wall", "wall", PAINT_Y, PAINT_FW)
	var gpal := sky_pal(p, H)
	var f := [rc.position.x + rng.randf_range(4.0, 14.0), rc.end.x - rng.randf_range(4.0, 14.0),
		rc.position.y + rng.randf_range(4.0, 14.0), rc.end.y - rng.randf_range(4.0, 14.0)]
	var st := _style(rng, ring)
	var feet: Array = []   # [footprint, y0, top]
	var kind := rng.randf()
	if kind < 0.5:
		# single tower, sometimes slimmer than the lot
		if rng.randf() < 0.35:
			f = _shrink(rng, f, rng.randf_range(0.45, 0.75))
		feet.append([f, gy, _height(rng, ring, H, dep)])
	elif kind < 0.7:
		# twin slabs
		var gp := rng.randf_range(14.0, 26.0) * 0.5
		var h := _height(rng, ring, H, dep)
		var h2 := h * rng.randf_range(0.8, 1.0) if h > 0.0 else h
		if rng.randf() < 0.5:
			var m: float = (f[0] + f[1]) * 0.5
			feet.append([[f[0], m - gp, f[2], f[3]], gy, h])
			feet.append([[m + gp, f[1], f[2], f[3]], gy, h2])
		else:
			var m: float = (f[2] + f[3]) * 0.5
			feet.append([[f[0], f[1], f[2], m - gp], gy, h])
			feet.append([[f[0], f[1], m + gp, f[3]], gy, h2])
	elif kind < 0.88:
		# a cluster of 2-4 slim towers on a 2 x 2 grid
		var gx := rng.randf_range(10.0, 22.0) * 0.5
		var gd := rng.randf_range(10.0, 22.0) * 0.5
		var mx: float = (f[0] + f[1]) * 0.5 + rng.randf_range(-10.0, 10.0)
		var md: float = (f[2] + f[3]) * 0.5 + rng.randf_range(-10.0, 10.0)
		var quads := [[f[0], mx - gx, f[2], md - gd], [mx + gx, f[1], f[2], md - gd],
			[f[0], mx - gx, md + gd, f[3]], [mx + gx, f[1], md + gd, f[3]]]
		for q in quads:
			if rng.randf() < 0.2:
				continue
			var qf: Array = q
			if qf[1] - qf[0] < 12.0 or qf[3] - qf[2] < 12.0:
				continue
			feet.append([_shrink(rng, qf, rng.randf_range(0.6, 1.0)), gy, _height(rng, ring, H, dep)])
	else:
		# a low block with a slim tower on it
		var bt := -dep * rng.randf_range(0.05, 0.45)
		DK.box_f(b, f, gy, bt, p)
		_dress(b, rng, f, gy, bt, st)
		var sf := _shrink(rng, f, rng.randf_range(0.35, 0.55))
		feet.append([sf, bt, maxf(_height(rng, ring, H, dep), bt + 80.0)])
	for ft in feet:
		var top: float = ft[2]
		var y0: float = ft[1]
		if top - y0 < 20.0:
			continue
		# GIANTS (out-topping the grid): where they stand against the red sky they are dark
		# silhouettes (little fog weight above the top layer, the painting's #1e2831..#283641),
		# with the maroon tip on their highest piece and sometimes tall lit strips
		var giant := top > H * 1.1
		var av: Array = avoid + (got.get("all", []) as Array)
		# (pass 3, item 7) no slot of the top's own (Tops.slot_pal stays empty): the faces' composition
		# runs on up through the top's base box instead (base_top below)
		got.erase("base_top")
		# (pass 3, item 5) blunt: one real setback at most, one attic step over it
		Tops.blunt = true
		var parts := DK.tower(b, rng, ft[0], y0, top, {"pal": gpal, "tip": giant, "blunt": true,
			"spire_p": 0.6 if giant else (0.45 if top > 0.0 else 0.6), "setback_p": 0.75 if giant else 0.55, "tiers_min": 2 if giant else 1,
			"top": Tops.dk_top(b, form, gpal, trng if trng != null else Tops.rng_of(0), table, av, top < H, got)})
		Tops.blunt = false
		var base_top := float(got.get("base_top", -INF))
		if got.has("all") and got.has("form"):
			(got["all"] as Array).append(String(got["form"]))
		stats["towers"] += 1
		var gst := st
		if giant:
			gst = st.duplicate()
			gst["ribbed"] = false
			if rng.randf() < 0.4:
				# (no spill: far slits stay clean, fix round 1)
				# (pass 3, item 8) one or two tall strips of different heights, the same draws
				stats["strips"] += tall_strips(b, rng, parts, 0.3, 40.0, 100.0, 1, true)
		# THE FACES (fix round 2): one plan per tower (own generator: the layout's draws stay as they
		# were), its bays and channels at the same place on every stacked part, so the setbacks read
		# as telescoping tiers of one composition
		var crng := Tops.rng_of(Plan.lot_seed(int(rc.position.x), int(rc.position.y)) ^ 0x2C0B5E11 ^ stats["towers"])
		var fplan := _face_plan(crng, parts, ring)
		for pp in parts:
			var composed := ring <= COMPOSE_RINGS and float(pp[2]) - maxf(float(pp[1]), DK._floor) >= COMPOSE_H
			if composed:
				# the rib field and slits of the old dressing give way to the composition; the
				# dressing still makes its random draws (the layout generator), into nothing
				_dress_discard(b, rng, pp[0], pp[1], pp[2], gst)
			else:
				_dress(b, rng, pp[0], pp[1], pp[2], gst)
			if ring <= EDGE_RINGS:
				Paint.edges_dk(pp[0], maxf(float(pp[1]), DK._floor), minf(float(pp[2]), H * 0.75))
			# THE COMPOSITION THROUGH THE TOP'S BASE (pass 3, item 7: the top's base box, which carries
			# on the shaft's footprint, was a blank band over the composed shaft with a lone 2.4-4.5 m
			# slot of its own up its middle; from the ring views that slot read as a crack starting
			# partway up a blank face): the top part's piers, bays and slot run on up to the head of
			# that box, and the top draws no slot of its own (the generator's draws are unchanged)
			var cy1: float = maxf(float(pp[2]), base_top) if pp == parts[parts.size() - 1] else float(pp[2])
			_compose_part(b, pp[0], pp[1], cy1, fplan, composed)
			if composed and ring <= RING_LIT_RINGS:
				_ring_group(b, crng, pp, fplan)
		if canyon != 0 and not parts.is_empty():
			_canyon_group(b, Tops.rng_of(Plan.lot_seed(int(rc.position.x), int(rc.position.y)) ^ 0x3A7C11F5 ^ stats["towers"]), parts, canyon, fplan, ring)


## TALL STRIPS of the giants and the far skyline (pass 3, item 8: DK.lit_strips() drew a stamp of
## two or three equal short bars, the same glyph on every tower, not the few tall strips the owner
## liked). The same random draws as DK.lit_strips(), in the same order and with the same early
## returns (the outer city's and the far ring's generators place the next towers with them), but:
##  * ONE strip, or TWO where DK.lit_strips() would have drawn three (n_less 1: half of them);
##  * the stretch TALL_H times as tall as drawn, up to TALL_PART of the part it stands on;
##  * the group is at least TALL_K times as tall as it is wide: else one strip, else a narrower
##    one (not under TALL_MIN_W m), else none;
##  * the second strip is shorter, its foot higher by 0.2-0.45 of the lit stretch (a generator of
##    its own, seeded from where the group stands): two tall slits of different heights;
##  * dark glass runs on above each lit stretch to under the head (cap_dark), as before.
const TALL_K := 3.4
const TALL_MIN_W := 2.0
const TALL_H := 1.8
const TALL_PART := 0.75


static func tall_strips(bld, rng: RandomNumberGenerator, parts: Array, fw: float, h_lo: float, h_hi: float, n_less := 0, cap_dark := false) -> int:
	if parts.is_empty():
		return 0
	var sh: Array = parts[parts.size() - 1]
	var sf: Array = sh[0]
	var hraw := rng.randf_range(h_lo, h_hi)
	var hh := minf(hraw, (float(sh[2]) - float(sh[1])) * 0.6)
	if hh < 20.0:
		return 0
	var face := rng.randi_range(0, 3)
	var fo := DK.face_of(sf, face)
	var L: float = float(fo[2]) - float(fo[1])
	var n := rng.randi_range(3, 4)
	var sw := clampf(L * 0.05, 2.5, 6.0)
	var sp := sw * rng.randf_range(0.6, 1.2)
	var total := n * sw + (n - 1) * sp
	if total > L - 8.0:
		return 0
	var wk := rng.randf_range(0.25, 0.35)
	# (the draws end here, as in DK.lit_strips; everything below is drawing only)
	# the stretch TALL_H times the drawn one (up to TALL_PART of the part): slits running a good
	# part of a giant's height, not a short stamp near its head
	hh = minf(hraw * TALL_H, (float(sh[2]) - maxf(float(sh[1]), DK._floor)) * TALL_PART)
	var y1: float = float(sh[2]) - 6.0
	var yw := y1 - hh * wk
	var foot := y1 - hh
	var m := 2 if n - n_less >= 3 else 1
	# too short for its width: the stretch first runs further down the part (to 4 m over its foot),
	# then one strip, then a narrower one
	var y_lo := maxf(float(sh[1]), DK._floor) + 4.0
	if yw - foot < TALL_K * (m * sw + (m - 1) * sp):
		foot = minf(foot, maxf(y_lo, yw - TALL_K * (m * sw + (m - 1) * sp)))
	if m == 2 and yw - foot < TALL_K * (2.0 * sw + sp):
		m = 1
	if m == 1 and yw - foot < TALL_K * sw:
		sw = (yw - foot) / TALL_K
		if sw < TALL_MIN_W:
			return 0
	var lit_h := yw - foot
	hh = y1 - foot
	var gw := m * sw + (m - 1) * sp
	if gw > L - 8.0:
		return 0
	var t0: float = float(fo[1]) + (L - gw) * 0.5
	var crng := Tops.rng_of(hash(Vector3i(face, int(float(fo[0]) * 10.0), int(t0 * 10.0))) ^ 0x51A7C0DE)
	var lift := crng.randf_range(0.2, 0.45) * lit_h
	var side := crng.randi_range(0, 1)
	var cool := DK.c_fw(Color("#8a9aa3"), fw)
	var warm := DK.c_fw(Color("#c0905e"), fw)
	for i in m:
		var a := t0 + i * (sw + sp)
		var y0 := y1 - hh + (lift if (m == 2 and i == side) else 0.0)
		if cap_dark:
			DK.dark_run(bld, face, fo[0], a, a + sw, yw + 0.6, y1)
		else:
			DK.pane(bld, face, fo[0], a, a + sw, yw + 0.6, y1, cool, 1, 1, 0.0, 1.0)
		# dark glass under a raised foot, so the strip's channel still runs down to the group's foot
		if y0 > y1 - hh + 0.5:
			DK.dark_run(bld, face, fo[0], a, a + sw, y1 - hh, y0 - 0.6)
		DK.pane(bld, face, fo[0], a, a + sw, y0, yw, warm, 1, 1, 0.0, 1.0)
	DK.strip_log.append([face, fo[0], t0, t0 + gw, y1 - hh, yw])
	return m


## The outer canyon flank's lit group (canyon: +-1 east / west of the grid, x2 on the south row):
## ONE small group of two or three tall strips on the face looking along the canyon toward the
## grid, at its corner next to the canyon, somewhere between layers 2 and 5, at CANYON_LIT_P.
const CANYON_LIT_P := 0.7
const LIT_COL := Color("#d08e4d")


static func _canyon_group(b, rng: RandomNumberGenerator, parts: Array, canyon: int, fplan := [], ring := 9) -> void:
	if rng.randf() > CANYON_LIT_P:
		return
	var face := 3 if canyon > 0 else 2
	var north_row := absi(canyon) == 1
	var n := rng.randi_range(1, 2)
	var hh := rng.randf_range(16.0, 26.0)
	var yc := rng.randf_range(Plan.layer_y(2), Plan.layer_y(5))
	for pt in parts:
		var f: Array = pt[0]
		if float(pt[1]) > yc - hh * 0.5 - 4.0 or float(pt[2]) < yc + hh * 0.5 + 6.0:
			continue
		var fo := DK.face_of(f, face)
		var sw := rng.randf_range(1.0, 1.3)
		var gap := sw * rng.randf_range(0.8, 1.1)
		var tot := n * sw + (n - 1) * gap
		if float(fo[2]) - float(fo[1]) < tot + 10.0:
			return
		var inset := rng.randf_range(1.2, 2.0) + Paint.CH_PAD + Paint.FRAME_W + 0.3
		var t0: float = float(fo[1]) + inset if north_row else float(fo[2]) - inset - tot
		# (fix round 2) the face's composition may cover the corner with a pier or a mass: the group
		# then stands on that stone's front, kept inside it
		var cov := _corner_cover(fplan, face, f, north_row, ring <= COMPOSE_RINGS and float(pt[2]) - maxf(float(pt[1]), DK._floor) >= COMPOSE_H)
		if not cov.is_empty():
			var fw := Paint.CH_PAD + Paint.FRAME_W + 0.3
			if float(cov[2]) - float(cov[1]) < tot + 2.0 * fw + 0.6:
				n = 1
				tot = sw
			if float(cov[2]) - float(cov[1]) < tot + 2.0 * fw + 0.6:
				return
			t0 = clampf(t0, float(cov[1]) + fw + 0.3, float(cov[2]) - fw - 0.3 - tot)
			fo[0] = float(fo[0]) + (1.0 if face == 2 else -1.0) * float(cov[0])
		var strips: Array = []
		for k in n:
			var a := t0 + k * (sw + gap)
			strips.append([a, a + sw])
		var gs := Paint.group_src(face, float(fo[0]), t0, t0 + tot, yc - hh * 0.5, yc + hh * 0.5)
		gs["cy0"] = maxf(yc - hh * 0.5 - Paint.CH_BELOW, float(pt[1]) + 2.0)
		gs["cy1"] = minf(yc + hh * 0.5 + Paint.CH_ABOVE, float(pt[2]) - 2.0)
		Paint.group(b, gs, strips, DK.c_fw(LIT_COL, Paint.LIT_FW))
		stats["canyon_groups"] = int(stats.get("canyon_groups", 0)) + 1
		return


## THE NEAR RINGS' FEW WARM MARKS (fix round 2: "the near ring towers have no warm light at all";
## the painting keeps a few warm windows at every depth): a composed part of rings 1..RING_LIT_RINGS
## takes, at RING_LIT_P, one group of one or two tall strips in the bay or channel of one of its
## fronts, somewhere between layers 2 and 5, standing on the bay's DEEP panel (own generator).
const RING_LIT_RINGS := 2
const RING_LIT_P := 0.3


static func _ring_group(b, rng: RandomNumberGenerator, pp: Array, fplan: Array) -> void:
	if rng.randf() > RING_LIT_P:
		return
	var f: Array = pp[0]
	var fronts: Array = []
	for face in 4:
		var m := String(fplan[face]["motif"])
		if m == "order" or m == "channel":
			fronts.append(face)
	if fronts.is_empty():
		return
	var face: int = fronts[rng.randi_range(0, fronts.size() - 1)]
	var fp: Dictionary = fplan[face]
	var fo := DK.face_of(f, face)
	var lo: float = fo[1]
	var hi: float = fo[2]
	var L := hi - lo
	if L < 30.0:
		return
	var tc := clampf(float(fp["tc"]), lo + 4.0, hi - 4.0)
	var n := rng.randi_range(1, 2)
	var sw := rng.randf_range(1.2, 1.6)
	var gap := sw * rng.randf_range(0.8, 1.1)
	var tot := n * sw + (n - 1) * gap
	var hh := rng.randf_range(20.0, 34.0)
	var yc := rng.randf_range(Plan.layer_y(2), Plan.layer_y(5))
	var ya := maxf(float(pp[1]), DK._floor) + 1.0
	var yb := float(pp[2]) - 4.5
	if yc - hh * 0.5 - Paint.CH_BELOW < ya or yc + hh * 0.5 + Paint.CH_ABOVE > yb:
		return
	var t0 := tc - tot * 0.5
	var strips: Array = []
	for k in n:
		strips.append([t0 + k * (sw + gap), t0 + k * (sw + gap) + sw])
	var plane: float = float(fo[0]) + (1.0 if (face == 0 or face == 2) else -1.0) * 0.3
	var gs := Paint.group_src(face, plane, t0, t0 + tot, yc - hh * 0.5, yc + hh * 0.5)
	Paint.group(b, gs, strips, DK.c_fw(LIT_COL, Paint.LIT_FW))
	stats["ring_groups"] = int(stats.get("ring_groups", 0)) + 1


## What stands on the corner of face `face` of footprint f (at its low end when at_lo): [proud, t0,
## t1] of the pier or mass of the face plan there, or [] when the wall is bare at the corner.
static func _corner_cover(fplan: Array, face: int, f: Array, at_lo: bool, composed: bool) -> Array:
	if fplan.is_empty() or not composed:
		return []
	var fp: Dictionary = fplan[face]
	var fo := DK.face_of(f, face)
	var lo: float = fo[1]
	var hi: float = fo[2]
	var L := hi - lo
	if L < 30.0:
		return []
	var tc := clampf(float(fp["tc"]), lo + 4.0, hi - 4.0)
	var wp: float = minf(float(fp["wp"]), L * 0.14)
	match String(fp["motif"]):
		"order":
			return [float(fp["pr"]), lo, lo + wp] if at_lo else [float(fp["pr"]), hi - wp, hi]
		"channel":
			var cw: float = minf(float(fp["cw"]), L * 0.3)
			return [float(fp["pr"]), lo, tc - cw * 0.5] if at_lo else [float(fp["pr"]), tc + cw * 0.5, hi]
		"fin":
			return []
	var wc := clampf(L * 0.08, 3.5, 5.5)
	return [1.4, lo, lo + wc] if at_lo else [1.4, hi - wc, hi]


## SKY RAMP of the outer city: a flat palette p (walls, piers) as it is up to 0.75 of the top
## layer height, ramping to SKY_TOP (before fog; with SKY_FW about #222e37) at 1.15 of it, so
## whatever stands against the red sky from the upper layers reads as a dark silhouette (the
## painting's #1e2831..#283641), not as pale haze.
## THE PAINT of the outer city (gen/paint.gd): the stone as it is at PAINT_Y (the ramp of the
## sky palette above takes the upper part), at the old outer fog weight PAINT_FW (judging the
## first render: at fog weight 1 the ring went pale and flat and stood forward of the grid; it
## stays darker than the lot towers, which are nearer); light edges on rings 1..EDGE_RINGS.
const PAINT_Y := -150.0
const PAINT_FW := 0.72   # (fix round 1: 0.8 -> 0.72, the near ring sits behind the heroes)
const EDGE_RINGS := 2
const SKY_TOP := Color("#1b2129")
const SKY_TOP_X := Color("#1e242c")
const SKY_FW := 0.15
const SKY_DEEP := -0.45
const SKY_PIER := 0.1


static func sky_pal(p: Array, H: float, step := 0.0) -> Array:
	# step (fix round 2): the composition's slots and bays (< 0: darker) and piers (> 0: lighter)
	# keep their value step against the sky, where every face ramps to SKY_TOP (else a slot up a
	# giant's tiers vanished and the tiers read as bare boxes)
	var top := SKY_TOP
	var top_x := SKY_TOP_X
	if step < 0.0:
		top = top.darkened(-step)
		top_x = top_x.darkened(-step)
	elif step > 0.0:
		top = top.lightened(step)
		top_x = top_x.lightened(step)
	return [p[0], DK.c_fw(top, SKY_FW), p[2], DK.c_fw(top_x, SKY_FW), p[4], H * 0.75, H * 1.15, true]


static func _dress(b, rng: RandomNumberGenerator, f: Array, y0: float, y1: float, st: Dictionary) -> void:
	for face in 4:
		var res := DK.dress_face(b, rng, face, f, y0, y1, st)
		stats["ribs"] += int(res[0])
		stats["panes"] += int(res[1])


## THE NEAR RINGS' FACES (judging fix round 1: from 300 m the calm faces read as grey boxes with
## hairline slits): light pier / dark bay / light pier, as the concept painting's background
## towers. On every face COMPOSE_MIN wide: three broad pier fronts (the light PIER stone, proud),
## a DEEP recess channel in one bay and a tall dark glass channel in the other.
## (fix round 2: "fewer, bigger moves with a real value step in the paint": piers on PIER, the bay
## on DEEP, three to four piers a face, the recessed bay at least a third of the face wide, one
## face in four a blank wall with a single fin; the thin repeated rib field is gone from these
## faces.) The two faces of one axis (north / south or east / west, by the tower's generator)
## are the FRONTS and carry a motif; the other two are calm: two corner piers and one DEEP slot.
## Every stacked part draws the same plan at the same place (the slot and the bay run up through
## the setbacks): a stack of tiers reads as one telescoping tower, not as boxes set on boxes.
## Rings beyond COMPOSE_RINGS (and parts lower than COMPOSE_H) keep their old dressing and get
## only the plan's slot / bay, so the far towers stay quiet.
const COMPOSE_RINGS := 3
const COMPOSE_H := 40.0
const FACE_MOTIFS := {"order": 0.45, "channel": 0.3, "fin": 0.25}
## NO CRACKS (pass 3, item 7: lone dark runs of 2-4 m read as hairline cracks in the ring views):
## the dark glass run in each side bay of an "order" front is BAY_RUN_K of the bay wide (BAY_RUN_W m),
## the calm face's slot CALM_SLOT_K of the face (CALM_SLOT_W m). Nothing random is drawn for them.
const BAY_RUN_K := 0.3
const BAY_RUN_W := Vector2(3.0, 4.5)
const CALM_SLOT_K := 0.18
const CALM_SLOT_W := Vector2(5.0, 8.0)


static func _face_plan(rng: RandomNumberGenerator, parts: Array, ring: int) -> Array:
	var out: Array = []
	if parts.is_empty():
		return out
	var f0: Array = parts[0][0]
	var ft: Array = parts[parts.size() - 1][0]
	var front_ns := rng.randf() < 0.5
	for face in 4:
		var fo := DK.face_of(f0, face)
		var lo: float = fo[1]
		var hi: float = fo[2]
		var L := hi - lo
		var fot := DK.face_of(ft, face)
		var front := (face < 2) == front_ns
		var motif := String(Tops.pick(rng, FACE_MOTIFS, [])) if front else "calm"
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		# the centre line of the top part's face: the slot a tiers top carries on (gen/tops.gd) runs on
		var tc := (float(fot[1]) + float(fot[2])) * 0.5
		if motif == "fin":
			tc = lo + L * (0.5 + side * rng.randf_range(0.12, 0.2))
		out.append({"motif": motif, "tc": tc, "L": L,
			"cb": clampf(L * rng.randf_range(0.34, 0.4), 8.0, 40.0),
			"cw": clampf(L * rng.randf_range(0.16, 0.22), 4.0, 14.0),
			"slot": Tops.slot_width(float(fot[2]) - float(fot[1])),
			"wp": clampf(L * rng.randf_range(0.08, 0.11), 4.0, 9.0),
			"pr": rng.randf_range(1.8, 2.6), "fp": rng.randf_range(3.8, 5.2)})
	return out


static func _compose_part(b, f: Array, y0: float, y1: float, fplan: Array, composed: bool) -> void:
	if fplan.is_empty():
		return
	var ya := maxf(y0, DK._floor) + 1.0
	var yb := y1 - 1.5
	if yb - ya < 12.0:
		return
	var deep := _slot_pal()
	var pn := sky_pal(Paint.dk_flat("pier", "flank", PAINT_Y, Paint.FW_PIER), Plan.top_y(), SKY_PIER)
	var pe := sky_pal(Paint.dk_flat("flank", "pier", PAINT_Y, Paint.FW_PIER), Plan.top_y(), SKY_PIER)
	for face in 4:
		var fp: Dictionary = fplan[face]
		if fp.get("skip", false):
			continue
		var fo := DK.face_of(f, face)
		var plane: float = fo[0]
		var lo: float = fo[1]
		var hi: float = fo[2]
		var L := hi - lo
		if L < 12.0:
			continue
		var tc := clampf(float(fp["tc"]), lo + 4.0, hi - 4.0)
		var motif := String(fp["motif"])
		var wp: float = minf(float(fp["wp"]), L * 0.14)
		var pr: float = fp["pr"]
		if not composed or L < 30.0:
			# quiet: the plan's slot (or bay) alone, running up through the tiers
			var sw: float = minf(float(fp["slot"]) if motif == "calm" or motif == "fin" else float(fp["cw"]), L * 0.3)
			DK.pilaster(b, face, plane, tc - sw * 0.5, tc + sw * 0.5, ya, yb - 2.0, 0.3, deep, deep, true, true)
			continue
		match motif:
			"order":
				var cb := minf(float(fp["cb"]), L - 4.0 * wp - 4.0)
				if cb < 6.0:
					cb = minf(float(fp["cw"]), L * 0.3)
				var xs := [lo, tc - cb * 0.5 - wp, tc + cb * 0.5, hi - wp]
				for x0: float in xs:
					DK.pilaster(b, face, plane, x0, x0 + wp, ya, yb, pr, pn, pe, true, true)
					stats["ribs"] += 1
				DK.pilaster(b, face, plane, tc - cb * 0.5, tc + cb * 0.5, ya, yb - 3.0, 0.3, deep, deep, true, true)
				for bb: Array in [[lo + wp, tc - cb * 0.5 - wp], [tc + cb * 0.5 + wp, hi - wp]]:
					var bw: float = float(bb[1]) - float(bb[0])
					if bw >= 6.0:
						var mid := (float(bb[0]) + float(bb[1])) * 0.5
						var gw := clampf(bw * BAY_RUN_K, BAY_RUN_W.x, BAY_RUN_W.y)
						DK.dark_run(b, face, plane, mid - gw * 0.5, mid + gw * 0.5, ya + 2.0, yb - 4.0)
			"channel":
				var cw: float = minf(float(fp["cw"]), L * 0.3)
				DK.pilaster(b, face, plane, lo, tc - cw * 0.5, ya, yb, pr, pn, pe, true, true)
				DK.pilaster(b, face, plane, tc + cw * 0.5, hi, ya, yb, pr, pn, pe, true, true)
				DK.pilaster(b, face, plane, tc - cw * 0.5, tc + cw * 0.5, ya, yb - 3.0, 0.3, deep, deep, true, true)
				stats["ribs"] += 2
			"fin":
				var fw := 3.0
				DK.pilaster(b, face, plane, tc - fw * 0.5, tc + fw * 0.5, ya, yb, float(fp["fp"]), pn, pe, true, true)
				stats["ribs"] += 1
			_:
				# calm: two corner piers and the slot (pass 3, item 7: a channel CALM_SLOT wide; the
				# 2.4-4.5 m slot, seen along the face from the fronts' side, read as a crack)
				var wc := clampf(L * 0.08, 3.5, 5.5)
				DK.pilaster(b, face, plane, lo, lo + wc, ya, yb, 1.4, pn, pe, true, true)
				DK.pilaster(b, face, plane, hi - wc, hi, ya, yb, 1.4, pn, pe, true, true)
				var sw: float = minf(clampf(L * CALM_SLOT_K, CALM_SLOT_W.x, CALM_SLOT_W.y), L * 0.25)
				DK.pilaster(b, face, plane, tc - sw * 0.5, tc + sw * 0.5, ya, yb - 2.0, 0.3, deep, deep, true, true)
				stats["ribs"] += 2


## The DEEP palette of the slots and bays (as the outer city's paint).
static func _slot_pal() -> Array:
	return sky_pal(Paint.dk_flat("deep", "deep", PAINT_Y, Paint.FW_DEEP), Plan.top_y(), SKY_DEEP)


## _dress() into nothing: the same random draws from the layout generator, the geometry cut back
## (deco_kit batches into its pending arrays until flush()).
static func _dress_discard(b, rng: RandomNumberGenerator, f: Array, y0: float, y1: float, st: Dictionary) -> void:
	# (flush first: the pending arrays then hold only this dressing, dropped whole, no copying)
	DK.flush(b)
	_dress(b, rng, f, y0, y1, st)
	DK._v = PackedVector3Array()
	DK._n = PackedVector3Array()
	DK._c = PackedColorArray()
	DK._wv = PackedVector3Array()
	DK._wn = PackedVector3Array()
	DK._wc = PackedColorArray()
	DK._wu = PackedVector2Array()
	DK._w0 = PackedFloat32Array()
	DK._w1 = PackedFloat32Array()


## f shrunk about a random point so its width becomes k of the original (both axes).
static func _shrink(rng: RandomNumberGenerator, f: Array, k: float) -> Array:
	var w: float = f[1] - f[0]
	var dd: float = f[3] - f[2]
	var nw := maxf(w * k, 10.0)
	var nd := maxf(dd * rng.randf_range(k, 1.0), 10.0)
	var x0: float = f[0] + (w - nw) * rng.randf()
	var d0: float = f[2] + (dd - nd) * rng.randf()
	return [x0, x0 + nw, d0, d0 + nd]


## Slim towers standing in the main canyon line out in rings 4-6, east and west: the long
## canyon view ends in layered towers. Rings 1-3 stay open.
static func _canyon_ends(b, H: float, dep: float, gy: float) -> void:
	var p := sky_pal(Paint.dk_flat("wall", "wall", PAINT_Y, PAINT_FW), H)
	var main_mid := Plan.D_TOP - Plan.MAIN_AFTER_ROW * Plan.PITCH + Plan.SIDE - Plan.MAIN * 0.5
	for side in [-1, 1]:
		var rng := RandomNumberGenerator.new()
		rng.seed = Plan.lot_seed(side * 100, 3) ^ 0x0C0FFEE5
		var trng := Tops.rng_of(Plan.lot_seed(side * 100, 3) ^ 0x70B5EED1)
		var last := ""
		for ring in [4, 5, 6]:
			if rng.randf() < 0.25:
				continue
			var c: int = -ring if side < 0 else Plan.COLS - 1 + ring
			var rc := Plan.lot_rect(c, 0)
			var xc := rc.position.x + rc.size.x * rng.randf_range(0.2, 0.8)
			var w := rng.randf_range(18.0, 34.0)
			var wd := rng.randf_range(16.0, 30.0)
			var dc := main_mid + rng.randf_range(-12.0, 12.0)
			var f := [xc - w * 0.5, xc + w * 0.5, dc - wd * 0.5, dc + wd * 0.5]
			var top := H * rng.randf_range(0.2, 1.3)
			var form := Tops.pick(trng, Tops.WEIGHTS["canyon"], [last])
			var got := {}
			Tops.slot_pal = _slot_pal()
			var parts := DK.tower(b, rng, f, gy, top, {"pal": p, "spire_p": 0.6, "top": Tops.dk_top(b, form, p, trng, Tops.WEIGHTS["canyon"], [last], false, got)})
			Tops.slot_pal = []
			last = String(got.get("form", form))
			var st := _style(rng, ring)
			# (fix round 2) the plan's slot runs up through the tiers (own generator)
			var fplan := _face_plan(Tops.rng_of(Plan.lot_seed(side * 100, ring) ^ 0x2C0B5E11), parts, ring)
			for pp in parts:
				_dress(b, rng, pp[0], pp[1], pp[2], st)
				_compose_part(b, pp[0], pp[1], pp[2], fplan, false)
			stats["towers"] += 1
