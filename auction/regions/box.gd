extends "res://auction/kit.gd"
## Part "box" of ESTREL & CIE: box_y0() .. entry_y() (seams stem | box below, box | body at L4).
## Plan: auction/plan.gd. The box is the widest mass; above L4 body.gd goes on with it.
##
## FORM: the profiled SILL at the box's foot (two steps, the lower one prouder: one heavy shadow
##   line over the stem), then the chamfered box (+-HALF_BOX, chamfers CHAMF_BOX) flush on all four
##   sides up to L4, where its top is the terrace in front of the body. Per face ONE composition,
##   calm stone between, continued by body.gd above L4:
##   - local south (the FRONT, world west): two piers framing the axis (the entrance composition
##     above L4 starts on them); no windows.
##   - local north (world east): THE CUTTERS' PANEL, a recessed field between the two piers with
##     three tall dark window runs (one lit stretch low on the west run).
##   - local west (world north, over the dock): THE VAULT FACE, the same field blind, a deeper field
##     nested in it.
##   - local east (world south): the lift slot between its two lighter cheeks.
##   - the four chamfer faces: one deep dark channel each, leading up to the lit slit above L4.
## LIGHT: the cutters' lit stretch with its falloff on the panel (overlay); the slits' and
##   vitrines' sources reach the terrace edge.
## KEEP-OUTS: the terrace floor (the box's top in front of the body) stays flat and DEEP for
##   front.gd; the slot (the lift module's cab); the dock hood's place under the sill (pass 4).

func build(p_b) -> void:
	setup(p_b)
	_sill()
	_box()


func _sill() -> void:
	var y0 := Plan.box_y0()
	var sq := Plan.box_outline()
	var lo := Plan.grow(sq, Plan.SILL_OUT)
	prism(Plan.with_lift_notch(lo, lo[2].x), y0, y0 + Plan.SILL_STEP, sh("pier"), {}, true, true, true)
	var hi := Plan.grow(sq, Plan.SILL_OUT * 0.5)
	prism(Plan.with_lift_notch(hi, hi[2].x), y0 + Plan.SILL_STEP, y0 + Plan.SILL_H, sh("pier"), {}, true, false, true)


func _box() -> void:
	var ys := Plan.box_y0() + Plan.SILL_H
	var y1 := Plan.entry_y()
	var clip := Vector2(ys, y1)
	var sq := Plan.box_outline()
	var o := Plan.with_lift_notch(sq, Plan.HALF_BOX)
	var holes := {}
	# the chamfer channels
	for nd in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		_add_hole(holes, o, nd.normalized(), {"tc": 0.0, "w": Plan.CHANNEL_W, "y0": ys + Plan.CHANNEL_Y0, "y1": y1 - Plan.CHANNEL_Y1, "dep": Plan.CHANNEL_DEEP})
	# (gate fix) the fluted fields on the front, outside its two piers
	for s in [-1.0, 1.0]:
		for fx in Plan.FLUTE_X:
			_add_hole(holes, o, Vector2(0, -1), {"tc": s * float(fx), "w": Plan.FLUTE_W, "y0": ys + Plan.CHANNEL_Y0, "y1": y1 - Plan.CHANNEL_Y1,
				"dep": Plan.FLUTE_DEEP, "back_kind": "panel"})
	# the north and west fields (they run on above L4 in body.gd)
	_add_hole(holes, o, Vector2(0, 1), cutters_panel(), clip)
	_add_hole(holes, o, Vector2(-1, 0), vault_face(), clip)
	prism(o, ys, y1, sh("wall"), holes, true, false, true)
	# piers on the front, north and west faces (north and west run on above L4 in body.gd); (pass 5)
	# and on the east face: two giant piers framing the lift's cheeks (a value step on the world-
	# south face the side view sees, which was one flat plane)
	for e in [0, 2, 4, 6]:
		var fr := frame(sq[e], sq[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		for s in [-1.0, 1.0]:
			var t: float = tc + s * Plan.PIER_T
			fbox(fr, t - Plan.PIER_W * 0.5, t + Plan.PIER_W * 0.5, -0.3, Plan.PIER_OUT, ys, y1, sh("pier"), true, true)
	# (gate fix) two giant piers framing each chamfer channel, sill to L4
	for e in [1, 3, 5, 7]:
		var fc := frame(sq[e], sq[(e + 1) % 8])
		var tcc: float = fc[3] * 0.5
		for s in [-1.0, 1.0]:
			var t: float = tcc + s * Plan.CHANNEL_PIER_T
			fbox(fc, t - Plan.CHANNEL_PIER_W * 0.5, t + Plan.CHANNEL_PIER_W * 0.5, -0.3, Plan.CHANNEL_PIER_OUT, ys, y1, sh("pier"), true, true)
	# the lift's two lighter cheeks on the east face
	var fe := frame(sq[2], sq[3])
	for s in [-1.0, 1.0]:
		var t: float = fe[3] * 0.5 + s * (Plan.LIFT_W * 0.5 + Plan.LIFT_CHEEK_W * 0.5)
		fbox(fe, t - Plan.LIFT_CHEEK_W * 0.5, t + Plan.LIFT_CHEEK_W * 0.5, -0.3, Plan.LIFT_CHEEK_OUT, ys, y1, sh("frame"), true, true)
	# the slot's back, painted deep
	var xb := Plan.HALF_BOX - Plan.LIFT_DEEP + 0.05
	rect(Vector3(xb, 0, 0), Vector3(0, 0, -1), UP, -Plan.LIFT_W * 0.5, Plan.LIFT_W * 0.5, Plan.box_y0(), y1, Vector3(1, 0, 0), sh("deep"))
	# the cutters' window runs (the lower ones)
	cutter_runs(o, ys, y1)

