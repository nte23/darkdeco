extends RefCounted
## The director's "fx" module (getaway/DESIGN.md sections 5 and 8): ONLY a dispatcher. Each name
## in EFFECTS is a file getaway/fx/<name>.gd with func setup(d), func update(c) and optionally
## func release(d) / restart(d); each is loaded defensively (a missing file, one that does not
## compile or one without update is skipped with one log line, the others still run). An effect
## that extends Node is added as a child of the director (fx_<name>).
## Owners: "glass" is the glass owner's; the fx owner adds "cards", "sparks", "streaks", ...
## EARLY (director, DESIGN.md section 5): setup needs no city, so fx is set up before real play's
## opening picture; an effect that needs the city does that part in its own city_ready(d), which
## city_ready below forwards once the city set exists.

const EFFECTS := ["glass", "cards", "sparks", "streaks", "spill"]
const DIR := "res://getaway/fx/"
const EARLY := true

var fx: Array = []   ## [{"id", "inst"}]


func setup(d) -> void:
	for id in EFFECTS:
		var p: String = DIR + String(id) + ".gd"
		if not FileAccess.file_exists(p):
			print("[getaway] fx %s skipped: %s not present" % [id, p])
			continue
		var scr = load(p)
		if scr == null or not (scr is GDScript) or not (scr as GDScript).can_instantiate():
			print("[getaway] fx %s skipped: %s does not load (parse error?)" % [id, p])
			continue
		var inst = (scr as GDScript).new()
		if inst == null or not inst.has_method("update"):
			print("[getaway] fx %s skipped: no func update(c)" % id)
			if inst is Node:
				inst.free()
			continue
		if inst is Node:
			(inst as Node).name = "fx_" + String(id)
			d.add_child(inst)
		if inst.has_method("setup"):
			inst.setup(d)
		fx.append({"id": String(id), "inst": inst})
		print("[getaway] fx %s loaded" % id)


func update(c) -> void:
	for e in fx:
		e["inst"].update(c)


func city_ready(d) -> void:
	for e in fx:
		if e["inst"].has_method("city_ready"):
			e["inst"].city_ready(d)


func release(d) -> void:
	for e in fx:
		if e["inst"].has_method("release"):
			e["inst"].release(d)


func restart(d) -> void:
	for e in fx:
		if e["inst"].has_method("restart"):
			e["inst"].restart(d)
