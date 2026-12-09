extends RefCounted
## THE MONTFORT, part FRONT: the add-ons in front of the block at L4.
## FORM: the doorman's CANOPY (48 x 10, 2 thick, its underside 14 m above the terrace); pass 3
##   adds its four thin columns, the door, the terrace furniture and the rails.
## LETTERS (the street's rule for this house): no large name anywhere; THE MONTFORT once, small
##   (Plan.SIGN_H 1.6 m, at most 2 m), on the canopy's front edge only.
## LIGHT: the canopy's lit underside (Parts.src_canopy lights the terrace floor in base.gd), the
##   letters lit, a small halo.
## KEEP-OUTS: pad_rect() stays clear; canopy columns (pass 3) only at |x| <= 24, d -52..-42.

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Letters = preload("res://press/letters.gd")

var k


func build(b) -> void:
	k = Parts.new(b)
	var l4 := Plan.entry_y()
	var bf := Plan.block_front()
	var cw := Plan.CANOPY.x * 0.5
	var y0 := l4 + Plan.CANOPY_Y
	var y1 := y0 + Plan.CANOPY.z
	var d0 := bf - Plan.CANOPY.y
	k.box(-cw, cw, y0, y1, d0, bf, Callable(k, "pier_col"), true, false)
	# the lit underside
	b.quad(Vector3(-cw, y0 - 0.02, -d0), Vector3(cw, y0 - 0.02, -d0), Vector3(cw, y0 - 0.02, -bf),
		Vector3(-cw, y0 - 0.02, -bf), Plan.LIT.darkened(0.25), Kit.N_DOWN)
	# THE MONTFORT on the canopy's front edge, small (the fascia is 2 m; the letters 1.6 m)
	var side := Plan.DEEP.lerp(Plan.LIT, 0.2)
	var base := Vector3(0, y0 + (Plan.CANOPY.z - Plan.SIGN_H) * 0.5, -d0 + 0.02)
	Letters.emit(b, Plan.SIGN_TEXT, base, Vector3(0, 0, 1), Plan.SIGN_H, Plan.LIT_HOT, {"depth": 0.15, "side": side})
	k.halo(Vector3(0, y0 + Plan.CANOPY.z * 0.5, -d0 + 1.0), 12.0, Plan.LIT, 0.08, 1.6, 0.3)
