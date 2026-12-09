extends RefCounted
## HALL SET (getaway), a TEST AID only: honours the game argument --hide=a,b for the hall's
## regions in the getaway scene (scripts/world.gd does it for --scene=casino; getaway/stage.gd
## builds the hall itself and ignores it). Without it the hole test of DESIGN.md section 10
## (--gap-color=#ff00ff --hide=backstop) shows no magenta in any hall frame, because the dark
## backstop shell catches every view. Built last (file order), it hides the named region nodes
## (casino names, e.g. "backstop", or the getaway's "gw_<file>") and builds nothing. Does
## nothing without --hide. To retire once stage.gd honours --hide itself.


func build(b) -> void:
	var names: PackedStringArray = PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--hide="):
			names = String(a).substr(7).split(",", false)
	if names.is_empty() or b.root == null:
		return
	var regions: Node = b.root.get_parent()
	if regions == null:
		return
	for nm in names:
		var n := regions.get_node_or_null(NodePath(String(nm))) as Node3D
		if n != null:
			n.visible = false
			n.set_deferred("visible", false)   # stage.place_hall() shows backstop and outside again
			print("[getaway] hall: --hide %s" % nm)
