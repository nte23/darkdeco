extends RefCounted
## Towers: every spec's solids as closed boxes, each tower finished with ONE blunt top from the
## family in gen/tops.gd (no needles, pyramids or stepped spires: the owner rejected them). Only
## the grid's own (walkable) towers: everything that is only there to be looked at (outer city,
## far skyline, depth dressing) is gen/emit_backdrop.gd. The few lit strips of the lot towers are
## dressed with the facades (gen/backdrop_depth.gd _lit_group), where the pier slots are known.
##
## TOPS: a stack's top solid (the highest crown tier, with or without the old spire on it) is drawn
## as the top's pieces instead: they start at the solid's bottom, keep its footprint, and rise at
## most to the old spire's tip (or the solid's own roof if it had none). The spec data (solids,
## spires, layers) is NOT changed, so the layout and everything planned from it stay as they were;
## emit() only notes on the spec what it drew there ("top_form", "top_cut": {solid index: y up to
## which the solid's own faces stand}) for the facade dressing.

const Kit = preload("res://openworld/gen/kit.gd")
const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Tops = preload("res://openworld/gen/tops.gd")

static var stats := {}


static func emit(ctx: Dictionary) -> void:
	var b = ctx["b"]
	var fw0: float = b.fog
	b.fog = DK.FW_WALL   # the walls lag the aerial perspective a little (deco_kit.gd FOG WEIGHTS)
	stats = {"tops": {}, "flat": 0}
	var forms := {}   # Vector2i(c, r) -> form of that lot
	for spec in ctx["specs"]:
		var plans := _tops(spec, forms)
		var skip := {}
		for si in plans:
			skip[si] = true
		var si := -1
		for s in spec["solids"]:
			si += 1
			if skip.has(si):
				continue
			Kit.box(b, s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"], Kit.MASS, null, Kit.MASS_X)
		for k in plans:
			Tops.emit_kit(b, plans[k])
	b.fog = fw0


## The planned tops of one spec: {solid index: prims}. Sets spec "top_form" and "top_cut".
static func _tops(spec: Dictionary, forms: Dictionary) -> Dictionary:
	var out := {}
	var solids: Array = spec["solids"]
	if solids.is_empty() or String(spec["type"]) in ["short", "plaza", "handbuilt"]:
		return out
	var c := int(spec["c"])
	var r := int(spec["r"])
	var rng := Tops.rng_of(Plan.lot_seed(c, r) ^ 0x70B5EED1)
	var avoid: Array = []
	for nb in [Vector2i(c - 1, r), Vector2i(c, r - 1), Vector2i(c + 1, r - 1), Vector2i(c - 1, r - 1)]:
		if forms.has(nb):
			avoid.append(forms[nb])
	var form := Tops.pick(rng, Tops.table_for(c, r, String(spec.get("district", ""))), avoid)
	forms[Vector2i(c, r)] = form
	spec["top_form"] = form
	var cut := {}
	for i in solids.size():
		var s: Dictionary = solids[i]
		if String(s.get("role", "")) != "crown" or _covered(solids, i):
			continue
		# the old spire standing on this solid (its tip is the ceiling of the new top)
		var y_lim := float(s["y1"])
		for sp in spec.get("spires", []):
			if absf(float(sp["y0"]) - float(s["y1"])) < 0.01 and float(sp["x"]) > float(s["x0"]) and float(sp["x"]) < float(s["x1"]) \
					and float(sp["d"]) > float(s["d0"]) and float(sp["d"]) < float(s["d1"]):
				y_lim = maxf(y_lim, float(sp["y1"]))
		var f := [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])]
		var prims := Tops.plan(form, f, float(s["y0"]), float(s["y1"]), y_lim, rng, _steps_below(solids, i))
		if prims.is_empty():
			stats["flat"] += 1
			continue
		out[i] = prims
		cut[i] = float(prims[0]["y1"]) if String(prims[0]["t"]) == "box" and prims[0]["f"] == f else float(s["y0"])
		stats["tops"][form] = int(stats["tops"].get(form, 0)) + 1
	spec["top_cut"] = cut
	return out


## Setbacks already under solid i in its stack (solids under it in plan, above layer 0).
static func _steps_below(solids: Array, i: int) -> int:
	var s: Dictionary = solids[i]
	var n := 0
	for o in solids:
		if float(o["y1"]) <= float(s["y0"]) + 0.01 and float(o["y0"]) > Plan.layer_y(0) and float(o["x0"]) < float(s["x1"]) \
				and float(o["x1"]) > float(s["x0"]) and float(o["d0"]) < float(s["d1"]) and float(o["d1"]) > float(s["d0"]):
			n += 1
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
