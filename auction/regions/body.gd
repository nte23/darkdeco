extends "res://auction/kit.gd"
## Part "body" of ESTREL & CIE: entry_y() (L4) .. top_y() (L5) (seams box | body at L4, body | roof
## at L5). Plan: auction/plan.gd. The box above L4: flush with box.gd's faces on three sides, the
## front set back to BODY_D0 for the terrace.
##
## FORM: ONE composition per face, calm stone between, giant scale:
##   - the FRONT (local south, world west): THE RICH DOOR's stepped frame (three nested reveals,
##     FRAME_W x FRAME_H, kept clear: Plan.entry_clear(); the door leaves, canopy and the small name
##     are pass 3) between two tall pylons that run from L4 into the cornice; the salon window at the
##     back of the frame is dark glass with its light low and deep inside.
##   - the four CHAMFER faces: the slits, "four gems at the corners", in their deep DEEP-toned reveals.
##   - local north (world east): THE CUTTERS' PANEL goes on from box.gd: the field between the two
##     piers with the three upper window runs, one lit stretch high on the middle run.
##   - local west (world north): THE VAULT FACE goes on from box.gd, blind.
##   - local east (world south): the lift's cheeks, the slot to lift_slot_y1() and its stone head.
##   Under the eaves a profiled cornice in two steps (the upper one prouder). No sign band: no large
##   name on this building (the letters rule).
## LIGHT: the slits (Plan.SLIT_LIGHT) paint their reveals; the door and the salon's low glow paint
##   the frame's reveals and the pylons' inner sides; the cutters' lit stretch with its overlay.
## KEEP-OUTS: entry_clear() (the door composition, pass 3); the footbridge door reserved by the rail
##   plan (front face, local x -20..-24, L4 + 19.5 .. L4 + 23; NOTES.md) stays plain stone; the
##   slot; nothing above top_y().

func build(p_b) -> void:
	setup(p_b)
	var y0 := Plan.entry_y()
	var yc := Plan.top_y() - Plan.CORNICE_H
	var bo := Plan.body_outline()
	var o := Plan.with_lift_notch(bo, Plan.HALF_BOX)
	var holes := {}
	_add_hole(holes, o, Vector2(0, -1), _door_frame(y0))
	for nd in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		var slit := {"tc": 0.0, "w": Plan.SLIT_W, "y0": y0 + Plan.SLIT_Y0, "y1": y0 + Plan.SLIT_Y1, "dep": Plan.SLIT_DEEP,
			"panes": [[0.0, Plan.SLIT_W, y0 + Plan.SLIT_Y0, y0 + Plan.SLIT_Y1, {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.95, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.3}]]}
		_add_hole(holes, o, nd.normalized(), {"tc": 0.0, "w": Plan.SLIT_REVEAL_W, "y0": y0 + Plan.SLIT_Y0 - 3.0, "y1": y0 + Plan.SLIT_Y1 + 3.0,
			"dep": Plan.SLIT_REVEAL_DEEP, "sub": [slit], "back_kind": "deep"})
	var clip := Vector2(y0 - 0.15, yc)   ## overlap box.gd's half by 15 cm: no hairline at the seam
	_add_hole(holes, o, Vector2(0, 1), cutters_panel(), clip)
	# the west edge of the body runs d -24..40 (the front is set back): centre the field on d 0
	var vf := vault_face()
	vf["tc"] = Plan.BODY_DC
	for sub in vf["sub"]:
		sub["tc"] = Plan.BODY_DC
	_add_hole(holes, o, Vector2(-1, 0), vf, clip)
	prism(o, y0, yc, sh("wall"), holes, true, false, true)
	# the slot's back (deep) and its stone head under the cornice
	var xb := Plan.HALF_BOX - Plan.LIFT_DEEP + 0.05
	rect(Vector3(xb, 0, 0), Vector3(0, 0, -1), UP, -Plan.LIFT_W * 0.5, Plan.LIFT_W * 0.5, y0, Plan.lift_slot_y1(), Vector3(1, 0, 0), sh("deep"))
	box(Plan.HALF_BOX - Plan.LIFT_DEEP - 0.2, Plan.HALF_BOX, Plan.lift_slot_y1(), yc, -Plan.LIFT_W * 0.5 - 0.2, Plan.LIFT_W * 0.5 + 0.2, sh("wall"))
	# the front pylons flanking the frame, L4 into the cornice
	var f0 := frame(bo[0], bo[1])
	for s in [-1.0, 1.0]:
		var t0: float = f0[3] * 0.5 + s * Plan.BODY_PIER_T
		fbox(f0, t0 - Plan.BODY_PIER_W * 0.5, t0 + Plan.BODY_PIER_W * 0.5, -0.3, Plan.BODY_PIER_OUT, y0, yc, sh("pier"), true, false)
	# the piers of the north and west faces and the lift's cheeks go on from box.gd
	var sq := Plan.box_outline()
	for e in [4, 6]:
		var fr := frame(sq[e], sq[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		for s in [-1.0, 1.0]:
			var t: float = tc + s * Plan.PIER_T
			fbox(fr, t - Plan.PIER_W * 0.5, t + Plan.PIER_W * 0.5, -0.3, Plan.PIER_OUT, y0, yc, sh("pier"), true, false)
	var fe := frame(sq[2], sq[3])
	for s in [-1.0, 1.0]:
		var t: float = fe[3] * 0.5 + s * (Plan.LIFT_W * 0.5 + Plan.LIFT_CHEEK_W * 0.5)
		fbox(fe, t - Plan.LIFT_CHEEK_W * 0.5, t + Plan.LIFT_CHEEK_W * 0.5, -0.3, Plan.LIFT_CHEEK_OUT, y0, yc, sh("frame"), true, false)
	# the cutters' upper window runs
	cutter_runs(o, y0, yc)
	# the cornice: two steps under the eaves, the upper one prouder
	var lo := Plan.grow(bo, Plan.CORNICE_OUT * 0.5)
	prism(lo, yc, yc + Plan.CORNICE_STEP, sh("pier"), {}, false, true, true)
	prism(Plan.grow(bo, Plan.CORNICE_OUT), yc + Plan.CORNICE_STEP, Plan.top_y(), sh("pier"), {}, true, true, true)


## THE RICH DOOR's frame: three nested reveals; at the back the door (lit, pass 3 builds its
## leaves) and the salon window: dark glass, its light only low and deep inside.
func _door_frame(y0: float) -> Dictionary:
	var sy0 := y0 + Plan.SALON_Y0
	var back_panes := [
		# (pass 3) the doorway: the lobby's warm light, brighter low; the leaves stand open (door.gd)
		[0.0, Plan.DOOR_W, y0, y0 + Plan.DOOR_H, {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.72, "bottom_boost": 0.55, "top_dim": 0.65, "mullion": 0.0}],
		[0.0, Plan.SALON_W, sy0, sy0 + Plan.SALON_H, {"dark": true}],
		[0.0, Plan.SALON_W, sy0, sy0 + 5.0, {"color": Plan.LIT, "cols": 3, "rows": 1, "bar": 0.02, "intensity": 0.6, "bottom_boost": 0.5, "top_dim": 0.85, "mullion": 0.25}],
	]
	var h: Dictionary = {}
	for k in range(Plan.REVEALS - 1, -1, -1):
		var w := Plan.FRAME_W - 2.0 * Plan.REVEAL * k
		var hh := Plan.FRAME_H - Plan.REVEAL_TOP * k
		var nh := {"tc": 0.0, "w": w, "y0": y0, "y1": y0 + hh, "dep": Plan.REVEAL, "floor_lift": 0.03}
		if k == Plan.REVEALS - 1:
			nh["panes"] = back_panes
		else:
			nh["sub"] = [h]
		h = nh
	return h
