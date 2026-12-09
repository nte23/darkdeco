extends "res://opera/part.gd"
## THE ORPHEON, part "promenade" (pass 3): THE PROMENADE, the footbridge at L4 on the street's axis
## from the carriage terrace's outer edge (local d -70, world d 35) to HOTEL VESPER's landing deck
## edge (hotel/NOTES.md: world d -33 = local d Plan.PROM_D1 -138), 14 m wide (x +-7, the terrace's
## rail opening and the hotel deck's, world x -232 .. -218).
## A THIN BAND (a 2.2 m deck) on ONE FLAT ARCH: a 10 m rib springing from the two faces 34 m under
## L4 (the opera's podium bay at d -55, the hotel's face at d -152) and meeting the deck at the
## middle; three slim cross walls a side between rib and deck. Railings on both sides, joined to the
## terrace's south rail at x +-6.85 (front.gd rail_runs()) and ending on the hotel deck's posts
## (x +-7). Four lamp standards (two a side) light the deck. Walk colliders and rail blockers:
## opera/regions/nav.gd.

const SEGS := 28


func _part() -> void:
	var y4 := Plan.door_y()
	var hw := Plan.PROMENADE_HALF
	var d0 := -Plan.HALF - Plan.TERRACE_OUT      # -70, the terrace's edge
	var d1 := Plan.PROM_D1                       # -138, the hotel's deck edge
	var pc := Callable(self, "pier_col")
	# the lamps light the deck (sources of this region only)
	for dd in Plan.PROM_LAMPS:
		for sx in [-1.0, 1.0]:
			srcs.append(Light.area(Vector3(sx * (hw - 1.0), y4 + 6.0, -float(dd)), Vector3(0, -1, 0),
				Vector3(0.5, 0, 0), Vector3(0, 0, 0.5), 0.8, 3.4, Vector2.ZERO, 0.6))
	# ---- the deck: a thin band, its top a floor grid
	box(-hw, hw, y4 - Plan.PROM_SLAB, y4, d1, d0, pc, false, true)
	_floor_grid(-hw, hw, d1, d0, y4, 4, 34)
	# ---- the arch: one rib, a circular segment from face to face
	var rh := Plan.PROM_RIB_HALF
	var da := -Plan.PODIUM_CORE                  # into the podium bay (d -55)
	var db := Plan.PROM_HOTEL_FACE - 2.0         # a little into the hotel's face
	var pts := PackedVector2Array()
	for i in SEGS + 1:
		var d := lerpf(da, db, float(i) / SEGS)
		pts.append(Vector2(d, Plan.prom_arch_y(d)))
	for i in range(SEGS, -1, -1):
		var d := lerpf(da, db, float(i) / SEGS)
		pts.append(Vector2(d, minf(Plan.prom_arch_y(d) + Plan.PROM_RIB_T, y4 - Plan.PROM_SLAB)))
	b.prism_x(pts, -rh, rh, Callable(self, "low_col"))
	# ---- three slim cross walls a side between the rib and the deck (the spandrel, open)
	var dm := (-Plan.HALF + Plan.PROM_HOTEL_FACE) * 0.5
	for off in [14.0, 26.0, 38.0]:
		for s in [-1.0, 1.0]:
			var d: float = dm + s * off
			var yb := Plan.prom_arch_y(d) + Plan.PROM_RIB_T - 0.5
			box(-rh, rh, yb, y4 - Plan.PROM_SLAB + 0.1, d - 0.7, d + 0.7, Callable(self, "low_col"))
	# ---- railings on both sides, joined to the terrace's south rail and to the hotel's posts
	var rx := hw - 0.15
	for sx in [-1.0, 1.0]:
		_rail(sx * rx, d0 + 0.15, sx * rx, d1, y4)
	# ---- four lamp standards, two a side
	for dd in Plan.PROM_LAMPS:
		for sx in [-1.0, 1.0]:
			_lamp(sx * (hw - 1.0), float(dd), y4, 7.0)
