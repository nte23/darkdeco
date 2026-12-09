extends "res://auction/kit.gd"
## Part "front" of ESTREL & CIE: the named add-ons outside the parts' tiers. Plan: auction/plan.gd.
##
## FORM: the terrace's parapets on every open edge at L4 (an opening on the axis for the car; pass 3
##   turns them into rails per AGENTS.md); the two VITRINES against the body's front, 12 x 12 x 16
##   cases with stone sides and a stone lid, their glass DARK with a low warm glow deep inside on the
##   canyon side only; the shop ledge at L2; the dock deck and hood at L1 (pass 4 builds them out).
##   No sign here: no large name on this building (the letters rule; the small ESTREL & CIE on the
##   door frame is pass 3).
## LIGHT: the warm floor in front of the door (overlay); the vitrines' low glow (sources in kit.gd).
## KEEP-OUTS: landing_rect() stays clear; the bridge socket's 4 m of the east short edge.

func build(p_b) -> void:
	setup(p_b)
	_terrace()
	_vitrines()
	_shop_ledge()
	_dock()


func _terrace() -> void:
	var y := Plan.entry_y()
	var sq := Plan.box_outline()
	var shd := sh("pier")
	var hx := Plan.HALF_BOX - Plan.CHAMF_BOX
	# the canyon edge, with the car's opening on the axis
	box(-hx, -Plan.OPENING_HW, y, y + Plan.PARAPET_H, -Plan.HALF_BOX, -Plan.HALF_BOX + Plan.PARAPET_T, shd, true, false)
	box(Plan.OPENING_HW, hx, y, y + Plan.PARAPET_H, -Plan.HALF_BOX, -Plan.HALF_BOX + Plan.PARAPET_T, shd, true, false)
	# the two front chamfer edges and the two short side edges (east: the bridge socket's rail)
	var dz := Plan.BODY_D0 + Plan.CHAMF_BODY
	for fr in [frame(sq[1], sq[2]), frame(sq[7], sq[0]),
			frame(Vector2(Plan.HALF_BOX, sq[2].y), Vector2(Plan.HALF_BOX, dz)),
			frame(Vector2(-Plan.HALF_BOX, dz), Vector2(-Plan.HALF_BOX, sq[7].y))]:
		fbox(fr, 0.0, fr[3], -Plan.PARAPET_T, 0.0, y, y + Plan.PARAPET_H, shd, true, false)
	# the warm floor in front of the door (painted: the big terrace cap carries no falloff)
	var z0 := -Plan.BODY_D0
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.26)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var hw := Plan.FRAME_W * 0.5
	var yy := y + 0.05
	b.view_origin = Vector3(0, y + 100.0, z0 + 5.0)
	b.overlay_poly(PackedVector3Array([Vector3(-hw, yy, z0), Vector3(hw, yy, z0), Vector3(hw + 6.0, yy, z0 + 11.0), Vector3(-hw - 6.0, yy, z0 + 11.0)]), [warm, warm, clear, clear], 1.0, 0.0)


## Two 12 x 12 glass cases against the body's front, stone sides and lid; dark glass, the canyon
## side's glow low and deep inside.
func _vitrines() -> void:
	var y0 := Plan.entry_y()
	var y1 := y0 + Plan.VITRINE_H
	var d0 := Plan.VITRINE_D0
	var d1 := Plan.BODY_D0
	var glow := {"color": Plan.LIT, "cols": 2, "rows": 1, "bar": 0.03, "intensity": 0.5, "bottom_boost": 0.6, "top_dim": 0.85, "mullion": 0.3}
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.VITRINE_X0
		var xb: float = s * Plan.VITRINE_X1
		var x0 := minf(xa, xb)
		var x1 := maxf(xa, xb)
		box(x0, x1, y0, y1, d0, d1 + 0.5, sh("pier"), false, false)
		# the canyon face: dark glass, a low glow at its foot
		var zf := -d0 + 0.05
		rect(Vector3(0, 0, zf), Vector3(1, 0, 0), UP, x0 + 0.8, x1 - 0.8, y0, y1, Vector3(0, 0, 1), sh("glass"))
		wquad(Vector3(x0 + 0.8, y0, zf + 0.03), Vector3(x1 - 0.8, y0, zf + 0.03), Vector3(x1 - 0.8, y0 + 3.2, zf + 0.03), Vector3(x0 + 0.8, y0 + 3.2, zf + 0.03), Vector3(0, 0, 1), glow)
		# the axis face: dark glass
		var xi: float = xa - s * 0.05
		var n := Vector3(-s, 0, 0)
		var za := -d0 - 0.8
		var zb := -d1 + 0.8
		rect(Vector3(xi, 0, za), Vector3(0, 0, -1), UP, 0.0, za - zb, y0, y1, n, sh("glass"))
		box(x0 - 0.5, x1 + 0.5, y1, y1 + Plan.VITRINE_LID, d0 - 0.5, d1 + 0.5, sh("pier"))


func _shop_ledge() -> void:
	var y := Plan.shop_y()
	var hw := Plan.LEDGE_W * 0.5
	box(-hw, hw, y - Plan.LEDGE_SLAB, y, -Plan.HALF_STEM - Plan.LEDGE_OUT, -Plan.HALF_STEM + 0.2, sh("pier"))


func _dock() -> void:
	var y := Plan.dock_y()
	var x := -Plan.HALF_STEM
	box(x - Plan.DECK_OUT, x + 0.2, y - Plan.DECK_SLAB, y, -Plan.DECK_W * 0.5, Plan.DECK_W * 0.5, sh("pier"))
	var hy := y + Plan.MOUTH_H
	box(x - Plan.HOOD_OUT, x + 0.2, hy, hy + Plan.HOOD_H, -Plan.HOOD_W * 0.5, Plan.HOOD_W * 0.5, sh("pier"))
