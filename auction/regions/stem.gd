extends "res://auction/kit.gd"
## Part "stem" of ESTREL & CIE: ground_y() .. box_y0() (seam stem | box). Plan: auction/plan.gd.
##
## FORM: the narrower chamfered shaft (+-HALF_STEM, chamfers CHAMF_STEM) on two giant piers per
##   main face (on local east clear of the lift spine) and a buttress on each chamfer face, into
##   the haze. The lift spine on local east: a lighter "frame" pier from the ground to the box with
##   the slot cut in from L1. The jeweller's shop recess at L2 (local south) and the armoured dock's
##   mouth at L1 (local west) as massed: their doors, hood and furniture are pass 4.
## LIGHT: the shopfront and the dock mouth's back wall (sources in kit.gd), falloff on the reveals.
## KEEP-OUTS: the shop recess and its ledge (front.gd), the dock mouth, deck and hood (front.gd),
##   the slot (the shared lift module's cab), nothing above box_y0().

func build(p_b) -> void:
	setup(p_b)
	_stem()
	_spine()


func _stem() -> void:
	var g := Plan.ground_y()
	var y1 := Plan.box_y0()
	var o := Plan.stem_outline()
	var holes := {}
	var sy := Plan.shop_y()
	_add_hole(holes, o, Vector2(0, -1), {"tc": 0.0, "w": Plan.SHOP_RECESS_W, "y0": sy, "y1": sy + Plan.SHOP_RECESS_H,
		"dep": Plan.SHOP_RECESS_DEEP, "floor_lift": 0.03,
		"panes": [[0.0, Plan.SHOP_W, sy + 1.0, sy + 1.0 + Plan.SHOP_H, {"color": Plan.LIT, "cols": 4, "rows": 1, "bar": 0.02, "intensity": 0.9, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.3}]]})
	var dy := Plan.dock_y()
	_add_hole(holes, o, Vector2(-1, 0), {"tc": 0.0, "w": Plan.MOUTH_W, "y0": dy, "y1": dy + Plan.MOUTH_H,
		"dep": Plan.MOUTH_DEEP, "floor_lift": 0.03,
		"panes": [[0.0, Plan.MOUTH_W - 2.0, dy + 0.5, dy + Plan.MOUTH_H - 1.5, {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.6, "top_dim": 0.5, "mullion": 0.0}]]})
	prism(o, g, y1, sh("wall"), holes, true, true, true)
	# the giant piers: two per main face, ground to the box (on local east clear of the spine)
	for e in [0, 2, 4, 6]:
		var fr := frame(o[e], o[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		var pt: float = Plan.STEM_PIER_T_EAST if e == 2 else Plan.PIER_T
		for s in [-1.0, 1.0]:
			var t: float = tc + s * pt
			fbox(fr, t - Plan.STEM_PIER_W * 0.5, t + Plan.STEM_PIER_W * 0.5, -0.5, Plan.STEM_PIER_OUT, g, y1, sh("pier"), false, true)
	# a buttress on each chamfer face
	for e in [1, 3, 5, 7]:
		var fr := frame(o[e], o[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		fbox(fr, tc - Plan.CHAMF_BUTT_W * 0.5, tc + Plan.CHAMF_BUTT_W * 0.5, -0.5, Plan.CHAMF_BUTT_OUT, g, y1, sh("pier"), false, true)


## The lift spine: a lighter pier on local east from the ground to the box, flush with the box's
## face; the slot is cut into it from L1 up.
func _spine() -> void:
	var r := Plan.lift_spine_rect()
	var o := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
	var g := Plan.ground_y()
	var y1 := Plan.dock_y()
	prism(o, g, y1, sh("frame"), {}, true, true, true)
	prism(Plan.with_lift_notch(o, Plan.HALF_BOX), y1, Plan.box_y0(), sh("frame"), {}, false, false, true)
	# the slot's back painted deep from L1 to the box (box.gd and body.gd go on with it)
	var xb := Plan.HALF_BOX - Plan.LIFT_DEEP + 0.05
	rect(Vector3(xb, 0, 0), Vector3(0, 0, -1), UP, -Plan.LIFT_W * 0.5, Plan.LIFT_W * 0.5, y1, Plan.box_y0(), Vector3(1, 0, 0), sh("deep"))
