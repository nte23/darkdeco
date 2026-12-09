extends RefCounted
## Decoration-only buildings (never walkable): everything goes into ctx.decor (see gen/city_gen.gd),
## which the player can show, hide or highlight (Plan.tune.decor).
##  * gen/backdrop_depth.gd: depth dressing inside the grid (bases, ribs, window columns,
##    free-standing towers, viaducts and crossings below and between the layers),
##  * gen/backdrop_outer.gd: the outer city, six rings of lots around the grid,
##  * gen/backdrop_far.gd:   the far skyline, three rings of big silhouettes 1.5-4.5 km out.

const Depth = preload("res://openworld/gen/backdrop_depth.gd")
const Outer = preload("res://openworld/gen/backdrop_outer.gd")
const Far = preload("res://openworld/gen/backdrop_far.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const EmitDecks = preload("res://openworld/gen/emit_decks.gd")
const EmitTowers = preload("res://openworld/gen/emit_towers.gd")
const Tops = preload("res://openworld/gen/tops.gd")
const Paint = preload("res://openworld/gen/paint.gd")


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	var t0 := Time.get_ticks_usec()
	DK.begin()
	Paint.begin()
	DK.log_on = (ctx["opts"] as Dictionary).has("bg-dump")
	Depth.emit(ctx)
	var t1 := Time.get_ticks_usec()
	var v1: int = DK.pending()
	var w1: int = (b.win.size() + DK.pending_win())
	Outer.emit(ctx)
	var t2 := Time.get_ticks_usec()
	var v2: int = DK.pending()
	var w2: int = (b.win.size() + DK.pending_win())
	Far.emit(ctx)
	var v3: int = DK.pending()
	DK.flush(b)
	var t3 := Time.get_ticks_usec()
	print("[backdrop] depth %d ms (%d verts, %d win verts) %s | outer %d ms (%d, %d) %s | far %d ms (%d, %d) %s" % [
		_ms(t0, t1), v1, w1, str(Depth.stats), _ms(t1, t2), v2 - v1, w2 - w1, str(Outer.stats),
		_ms(t2, t3), v3 - v2, (b.win.size() + DK.pending_win()) - w2, str(Far.stats)])
	print("[backdrop] lot tower tops %s, dark window runs %d" % [str(EmitTowers.stats), DK.dark_runs])
	print("[backdrop] painted light %s" % str(Paint.stats))
	print("[backdrop] deco tower tops (forms; visible steps: setbacks + top) %s" % str(Tops.counts))
	if DK.log_on:
		_dump(ctx)


## LAYOUT DUMP (--bg-dump[=path]): md5 of every generated tower's spec (footprints, heights, kind,
## carried layers, stairs, lifts; the spires apart, they are the form of the top), the deck layout,
## the main canyon's viaducts and free towers, and every deco tower's inputs and stacked parts
## (outer city, far skyline, free towers). With a path, the full text goes there too.
static func _dump(ctx: Dictionary) -> void:
	var core: Array = []
	var spires: Array = []
	for sp in ctx["specs"]:
		var s2: Dictionary = (sp as Dictionary).duplicate(true)
		spires.append([s2["name"], s2.get("spires", [])])
		s2.erase("spires")
		s2.erase("spire")
		s2.erase("top_form")
		s2.erase("top_cut")
		if s2.has("gen"):
			(s2["gen"] as Dictionary).erase("spires")
			(s2["gen"] as Dictionary).erase("spire")
		core.append(s2)
	var dl: Dictionary = EmitDecks.pre_layout
	# specs_core writes each spec as its name only (a spec inside an array is a reference for
	# _ser); specs_full has every spec's own contents (solids, layers, stairs, lifts, the "gen" twin)
	var full: PackedStringArray = []
	for s2 in core:
		full.append(_ser(s2, 0))
	var parts := {"specs_core": _ser(core, 0), "specs_full": "\n".join(full), "spires": _ser(spires, 0),
		"decks": _ser(dl.get("runs", []), 0) + _ser(dl.get("bridges", []), 0) + _ser(dl.get("docks", []), 0),
		"depth": _ser(Depth.last_vias, 0) + _ser(Depth.last_free, 0), "dk_towers": _ser(DK.tower_log, 0)}
	var line := "[bgdump]"
	for k in parts:
		line += " %s %s" % [k, String(parts[k]).md5_text()]
	print(line, " (dk towers %d)" % DK.tower_log.size())
	var path := String((ctx["opts"] as Dictionary).get("bg-dump", "1"))
	if path != "1" and path != "":
		var fa := FileAccess.open(path, FileAccess.WRITE)
		if fa != null:
			for k in parts:
				fa.store_line("== " + k)
				fa.store_line(String(parts[k]))
			fa.close()


static func _ms(a: int, b: int) -> int:
	return roundi(float(b - a) / 1000.0)


## Plain text of a value for the dump: a dictionary that is a lot spec (has "solids") inside
## another structure is written as its name only (the deck layout refers to specs).
static func _ser(v, depth: int) -> String:
	if depth > 7:
		return "<deep>"
	match typeof(v):
		TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			var parts: PackedStringArray = []
			for e in v:
				parts.append(_ser(e, depth + 1))
			return "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			if depth > 0 and (v as Dictionary).has("solids") and (v as Dictionary).has("name"):
				return "<spec %s>" % v["name"]
			var ks: Array = (v as Dictionary).keys()
			ks.sort_custom(func(a, b): return str(a) < str(b))
			var parts: PackedStringArray = []
			for k in ks:
				parts.append(str(k) + ":" + _ser(v[k], depth + 1))
			return "{" + ",".join(parts) + "}"
		TYPE_OBJECT, TYPE_CALLABLE:
			return "<obj>"
	return str(v)
