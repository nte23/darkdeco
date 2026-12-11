extends RefCounted
## Towers: every spec's solids as closed boxes, each tower finished with ONE blunt top from the
## family in gen/tops.gd (no needles, pyramids or stepped spires: the owner rejected them). Only
## the grid's own (walkable) towers: everything that is only there to be looked at (outer city,
## far skyline, depth dressing) is gen/emit_backdrop.gd. The few lit strips of the lot towers are
## dressed with the facades (gen/backdrop_depth.gd _lit_group), where the pier slots are known.
##
## TOPS: a stack's top solid (the highest crown tier, with or without the old spire on it) is drawn
## as the top's pieces instead: they keep the footprint they stand on, and rise at most to the old
## spire's tip (or the solid's own roof if it had none). The spec data (solids, spires, layers) is
## NOT changed, so the layout and everything planned from it stay as they were; emit() only notes
## on the spec what it drew there ("top_form", "top_cut": {solid index: y up to which the solid's
## own faces stand}) for the facade dressing.
## STEP LIMIT (Tops.STEP_LIMIT, judging round 1: a stack of many setbacks under a top read as the
## rejected "castle"): the stack's own setbacks above layer 0 + the crown tiers drawn + the top's
## steps are at most 3. Crown tiers over that are drawn MERGED into the solid under them (the top
## then stands on that wider footprint, from the merged tier's bottom up); the form is fitted to
## the stack (Tops.fit: over two setbacks a single-piece top).

const Kit = preload("res://openworld/gen/kit.gd")
const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Tops = preload("res://openworld/gen/tops.gd")
const Paint = preload("res://openworld/gen/paint.gd")

static var stats := {}


static func emit(ctx: Dictionary) -> void:
	var b = ctx["b"]
	var fw0: float = b.fog
	b.fog = Paint.FW   # the hand-built buildings' stone and fog weight (gen/paint.gd)
	stats = {"tops": {}, "flat": 0, "steps": {}, "merged": 0}
	Tops.counts = {}
	Tops.halls = []
	var forms := {}   # Vector2i(c, r) -> form of that lot
	for spec in ctx["specs"]:
		var res := _tops(spec, forms)
		var plans: Dictionary = res[0]
		var skip: Dictionary = res[1]
		var si := -1
		for s in spec["solids"]:
			si += 1
			if skip.has(si):
				continue
			# (pass 3, item 3) the near stone, with the head band under each face's head
			Paint.near_on(Paint.face_heads(spec["solids"], si))
			Paint.box_b(b, s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"])
			# (fix round 2) a kept crown tier carries the slot up the middle of its faces, as the top
			# over it (gen/tops.gd slot_b): the tiers read as one telescoping tower, not stacked boxes
			if String(s.get("role", "")) == "crown":
				Tops.slot_b(b, [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])], float(s["y0"]), float(s["y1"]))
		Paint.near_on([NAN, NAN, NAN, NAN])
		for k in plans:
			Tops.emit_kit(b, plans[k])
		Paint.near_off()
	b.fog = fw0


## The planned tops of one spec: [{top solid index: prims}, {solid index drawn by a top: true}].
## Sets spec "top_form" and "top_cut".
static func _tops(spec: Dictionary, forms: Dictionary) -> Array:
	var out := {}
	var skip := {}
	var solids: Array = spec["solids"]
	if solids.is_empty() or String(spec["type"]) in ["short", "plaza", "handbuilt"]:
		return [out, skip]
	var c := int(spec["c"])
	var r := int(spec["r"])
	var rng := Tops.rng_of(Plan.lot_seed(c, r) ^ 0x70B5EED1)
	var avoid: Array = []
	for nb in [Vector2i(c - 1, r), Vector2i(c, r - 1), Vector2i(c + 1, r - 1), Vector2i(c - 1, r - 1)]:
		if forms.has(nb):
			avoid.append(forms[nb])
	var table := Tops.table_for(c, r, String(spec.get("district", "")))
	var form := Tops.pick(rng, table, avoid)
	var cut := {}
	var drawn := ""
	for i in solids.size():
		var s: Dictionary = solids[i]
		if String(s.get("role", "")) != "crown" or _covered(solids, i):
			continue
		# the stack under this top: its crown tiers (bottom up, ending with i) and the body under them
		var crowns: Array = [i]
		var j := _under(solids, i)
		while j >= 0 and String(solids[j].get("role", "")) == "crown":
			crowns.push_front(j)
			j = _under(solids, j)
		var body := j
		var body_steps := _body_steps(solids, body)
		# the old spire standing on the top solid (its tip is the ceiling of the new top)
		var y_lim := float(s["y1"])
		for sp in spec.get("spires", []):
			if absf(float(sp["y0"]) - float(s["y1"])) < 0.01 and float(sp["x"]) > float(s["x0"]) and float(sp["x"]) < float(s["x1"]) \
					and float(sp["d"]) > float(s["d0"]) and float(sp["d"]) < float(s["d1"]):
				y_lim = maxf(y_lim, float(sp["y1"]))
		# fit the form to the stack, then keep as many crown tiers as the limit leaves
		var base_f := _fp(solids[body]) if body >= 0 else _fp(solids[crowns[0]])
		var fm := Tops.fit(rng, form, table, avoid, base_f, body_steps)
		var top_steps := Tops.steps_of(fm, body_steps)
		var keep := clampi(Tops.STEP_LIMIT - body_steps - top_steps, 0, crowns.size() - 1)
		# the top stands on the last kept tier (or the body) from the first merged tier's bottom
		var k0: int = crowns[keep]
		var f: Array = _fp(solids[crowns[keep - 1]]) if keep > 0 else base_f
		var prims := Tops.plan(fm, f, float(solids[k0]["y0"]), float(s["y1"]), y_lim, rng, body_steps + keep)
		if prims.is_empty():
			stats["flat"] += 1
			continue
		out[i] = prims
		Tops.drawn(fm, f)
		# (pass 3, item 2) a tower cut by Plan.LAYER_CAPS below its rolled height: the top planned
		# above is still planned (the same draws, the same form noted for the neighbours and the
		# dressing), but drawn as one low hipped attic mass on the same footprint and heights
		if _capped(spec, float(solids[k0]["y0"])):
			var hp := Tops.hip(f, float(solids[k0]["y0"]), Tops.top_of(prims))
			if not hp.is_empty():
				out[i] = hp
				stats["hip"] = int(stats.get("hip", 0)) + 1
		for q in range(keep, crowns.size()):
			var ci: int = crowns[q]
			skip[ci] = true
			cut[ci] = float(solids[ci]["y0"])   # its own faces are gone (merged into the top)
		stats["merged"] += crowns.size() - 1 - keep
		drawn = fm
		var tot := body_steps + keep + top_steps
		stats["tops"][fm] = int(stats["tops"].get(fm, 0)) + 1
		stats["steps"][tot] = int(stats["steps"].get(tot, 0)) + 1
		if tot > int(stats.get("max_steps", 0)):
			stats["max_steps"] = tot
			stats["max_at"] = String(spec["name"])
	forms[Vector2i(c, r)] = drawn if drawn != "" else form
	spec["top_form"] = drawn if drawn != "" else form
	spec["top_cut"] = cut
	return [out, skip]


## True when the lot is capped (Plan.LAYER_CAPS) and its top starts at the cap's cut (gen/massing.gd
## _cap_top: the tower was cut below its rolled height there).
static func _capped(spec: Dictionary, y0: float) -> bool:
	var cap := Plan.layer_cap(int(spec["c"]), int(spec["r"]))
	if cap >= Plan.LAYER_COUNT - 1:
		return false
	var cut := Plan.layer_y(cap) + (Plan.layer_y(cap + 1) - Plan.layer_y(cap)) * 0.45
	return absf(y0 - cut) < 0.05


static func _fp(s: Dictionary) -> Array:
	return [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])]


## The solid that solid i stands on (its top at i's bottom, overlapping in plan), or -1.
static func _under(solids: Array, i: int) -> int:
	var s: Dictionary = solids[i]
	for j in solids.size():
		if j == i:
			continue
		var o: Dictionary = solids[j]
		if absf(float(o["y1"]) - float(s["y0"])) < 0.01 and float(o["x0"]) < float(s["x1"]) and float(o["x1"]) > float(s["x0"]) \
				and float(o["d0"]) < float(s["d1"]) and float(o["d1"]) > float(s["d0"]):
			return j
	return -1


## Visible setbacks in the body stack ending in solid j: every solid of the chain starting above
## layer 0 on a wider one under it.
static func _body_steps(solids: Array, j: int) -> int:
	var n := 0
	while j >= 0:
		var u := _under(solids, j)
		if u < 0:
			break
		if float(solids[j]["y0"]) > Plan.layer_y(0) + 0.5 and _fp(solids[j]) != _fp(solids[u]):
			n += 1
		j = u
	return n


## True when another solid of the spec stands on solid i (it is not the top of its stack).
static func _covered(solids: Array, i: int) -> bool:
	var s: Dictionary = solids[i]
	for j in solids.size():
		if j == i:
			continue
		var o: Dictionary = solids[j]
		if absf(float(o["y0"]) - float(s["y1"])) < 0.01 and float(o["x0"]) < float(s["x1"]) and float(o["x1"]) > float(s["x0"]) \
				and float(o["d0"]) < float(s["d1"]) and float(o["d1"]) > float(s["d0"]):
			return true
	return false
