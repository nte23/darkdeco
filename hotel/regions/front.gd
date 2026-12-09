extends "res://hotel/solids.gd"
## Part "front" of HOTEL VESPER: the add-ons in front of the door at L4. Plan: hotel/plan.gd.
##
## FORM: the LANDING DECK (x +-15, d DECK_D0 .. -58, its outer edge at world d -33 where THE
##   PROMENADE from the opera meets it) on two three-step brackets; the PORTE-COCHERE CANOPY (x +-28,
##   d CANOPY_D0 .. the block front, underside L4 + 16) with a fascia up-stand on its three open
##   edges, CARRIED: a heavy stepped corbel under each end (x +-24.5 .. +-28, from the wing / podium
##   face out to the canopy's front edge, four steps down to L4 - 30) and two hanger rods a side from
##   the canopy's front edge up to the wing fronts.
## LIGHT: none yet (the canopy's lit soffit edge, the pylons and the deck lamps are pass 3).
## KEEP-OUTS: Plan.landing_clear() (the deck's clear bay), the promenade opening Plan.promenade_gap()
##   in the deck's outer edge (rails in pass 5 end in posts each side of it).

const HANGER_W := 0.8

func build(p_b) -> void:
	setup(p_b, 4102)
	var l4 := Plan.door_y()
	var wsh := Callable(self, "wall_col")
	var hp := Plan.HALF_PODIUM
	# the deck and its two stepped brackets
	box(-Plan.DECK_HALF, Plan.DECK_HALF, l4 - Plan.DECK_T, l4, Plan.DECK_D0, -hp + 0.5, wsh)
	for s in [-1.0, 1.0]:
		var x: float = s * Plan.BRACKET_X
		box(x - 2.0, x + 2.0, l4 - 12.0, l4 - Plan.DECK_T, Plan.DECK_D0 + 2.0, -hp + 0.5, wsh)
		box(x - 2.0, x + 2.0, l4 - 24.0, l4 - 12.0, Plan.DECK_D0 + 6.0, -hp + 0.5, wsh)
		box(x - 2.0, x + 2.0, l4 - 40.0, l4 - 24.0, Plan.DECK_D0 + 9.0, -hp + 0.5, wsh)
	# the canopy slab and its fascia up-stand (front and both ends)
	var cy := l4 + Plan.CANOPY_Y
	var cy1 := cy + Plan.CANOPY_T
	var ch := Plan.CANOPY_HALF
	var c0 := Plan.CANOPY_D0
	var psh := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	box(-ch, ch, cy, cy1, c0, Plan.CANOPY_D1, psh)
	box(-ch, ch, cy1, cy1 + Plan.CANOPY_FASCIA, c0, c0 + 1.0, psh)
	for s in [-1.0, 1.0]:
		var xo: float = s * ch
		box(minf(xo, xo - s * 1.0), maxf(xo, xo - s * 1.0), cy1, cy1 + Plan.CANOPY_FASCIA, c0 + 1.0, -hp, psh)
	# the corbels under its ends: four steps out from the wing / podium face (d -58)
	var face := -hp
	var steps := [[cy - 7.0, cy, c0 + 1.0], [cy - 16.0, cy - 7.0, c0 + 5.0], [cy - 30.0, cy - 16.0, c0 + 8.5], [cy - 46.0, cy - 30.0, c0 + 11.0]]
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.CORBEL_X0
		var xb: float = s * ch
		for st in steps:
			box(minf(xa, xb), maxf(xa, xb), float(st[0]), float(st[1]), float(st[2]), face + 0.5, psh)
		_corner(xb, c0 + 1.0, s, -1.0, cy - 7.0, cy)
	# two hanger rods a side: from the canopy's front edge up to the wing front
	for s in [-1.0, 1.0]:
		for xh in Plan.HANGER_X:
			var x: float = s * float(xh)
			var pa := Vector3(x - HANGER_W * 0.5, cy1, -(c0 + 1.5))
			var base := PackedVector3Array([pa, pa + Vector3(0, 1.2, 0),
				Vector3(pa.x, Plan.hanger_y() + 1.2, -face), Vector3(pa.x, Plan.hanger_y(), -face)])
			prism(base, Vector3(HANGER_W, 0, 0), psh)
