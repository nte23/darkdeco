extends RefCounted
## THE MONTFORT, part CROWN: layer_y(L8) .. top_y() + TANK_UP (seam L8 with regions/tower.gd).
## FORM: the open BELVEDERE: the oriel heads run on above the garden (0, 2, 4 as the three
##   full-width posts up to the lid, 1 and 3 as stubs to the parapet's height), the parapet on the
##   front and in the sides' open front bays, closed side walls behind those bays and a closed back
##   wall (the lantern opens to the front only), the LID: one flat slab overhanging 2 m all round.
##   On the lid, so it is no bare flat roof from the flying car: the TANK HOUSE rising through it
##   at the back (16 x 14, TANK_UP above the lid, a cap and lighter edges) and a low glazed ROOF
##   LANTERN (24 x 12 x 4) in front of it, its glass glowing dim with the garden below.
## LIGHT: the garden glow on the lid's soffit (a grid, Parts.soffit_col) and on the crown's inner
##   faces (Parts.garden_col), a wide crossed halo in the open band, the roof lantern's dim glass.
## KEEP-OUTS: the spine's machine head (regions/spine.gd, x 24..32) beside the east wall.

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")

var k


func build(b) -> void:
	k = Parts.new(b)
	var l8 := Plan.layer_y(Plan.L8)
	var p := Plan.PARAPET_H
	var y0 := Plan.lid_y0()
	var y1 := Plan.top_y()
	var c := Callable(k, "garden_col")
	var pier := Callable(k, "pier_col")
	var h := Plan.HALF_TOWER
	var wt := Plan.WALL_T
	var core := Plan.TOWER_CORE
	var bay := core + Plan.SIDE_OPEN_D
	# the oriel heads: posts to the lid, stubs to the parapet's height
	for i in Plan.ORIEL_N:
		var yt := y0 if i in Plan.POST_ORIELS else l8 + p
		k.prism(Plan.oriel_outline(Plan.oriel_x(i)), l8, yt, Callable(k, "oriel_col"), not (i in Plan.POST_ORIELS), true)
	# the parapet on the front (between the oriel posts) and in the sides' open front bays
	k.box(-h, h, l8, l8 + p, Plan.TOWER_FRONT, core, c, true, true)
	k.box(-h, -h + wt, l8, l8 + p, core, bay, c, true, true)
	k.box(h - wt, h, l8, l8 + p, core, bay, c, true, true)
	# the closed side walls behind the open bays and the closed back wall
	# pass-5 gate fix: the side walls take the garden's light only weakly (seen through the open side
	# bay from the east their inner face read as a dull brown block)
	var cs := Callable(self, "side_wall_col")
	k.box(-h, -h + wt, l8, y0, bay, Plan.TOWER_BACK - wt, cs, false, true)
	k.box(h - wt, h, l8, y0, bay, Plan.TOWER_BACK - wt, cs, false, true)
	k.box(-h, h, l8, y0, Plan.TOWER_BACK - wt, Plan.TOWER_BACK, c, false, true)
	for sx in [-1.0, 1.0]:
		k.edges(-h if sx < 0.0 else h - 1.0, -h + 1.0 if sx < 0.0 else h, Plan.TOWER_BACK - 1.0, Plan.TOWER_BACK, l8, y0, sx, 1.0)
	# the tank house against the back wall, up through the lid
	var tw := Plan.TANK.x * 0.5
	var td0 := Plan.TOWER_BACK - wt - Plan.TANK.y
	var td1 := Plan.TOWER_BACK - wt
	var tt := y1 + Plan.TANK_UP
	k.box(-tw, tw, l8, tt, td0, td1, pier, false, true)
	k.box(-tw - 0.8, tw + 0.8, tt, tt + 1.2, td0 - 0.8, td1 + 0.8, pier)
	for sx in [-1.0, 1.0]:
		k.edges(-tw if sx < 0.0 else tw - 1.0, -tw + 1.0 if sx < 0.0 else tw, td0, td0 + 1.0, y1, tt, sx, -1.0)
	# the LID: one continuous flat slab over the whole tower, overhanging all round
	var lo := Plan.LID_OVER
	var dfr := Plan.TOWER_FRONT - Plan.ORIEL_OUT
	# pass-5 gate fix: the lid's fascia in a lighter fog-edge stone, so the blunt lid line separates
	# even where a darker tower stands behind it
	k.box(-h - lo, h + lo, y0, y1, dfr - lo, Plan.TOWER_BACK + lo, Callable(self, "lid_col"))
	for sx in [-1.0, 1.0]:
		k.edges(-h - lo if sx < 0.0 else h + lo - 1.0, -h - lo + 1.0 if sx < 0.0 else h + lo, dfr - lo, dfr - lo + 1.0, y0, y1, sx, -1.0)
	# its warm soffit (the garden's glow) and the garden floor, gridded so the light falls off
	k.grid(-h + wt, h - wt, dfr, Plan.TOWER_BACK - wt, y0 - 0.03, 10, 8, Callable(k, "soffit_col"), Kit.N_DOWN)
	k.grid(-h + wt, h - wt, core, Plan.TOWER_BACK - wt, l8 + 0.03, 8, 6, c, Kit.N_UP)
	# the glow in the open band, seen from the front
	# pass 5: front plane only (its crossed side plane showed as a dim warm block in the side bay from the east)
	b.glow(Vector3(0, l8 + p + Plan.OPEN_H * 0.45, -core + 1.0), 18.0, Plan.LIT, 0.11, 2.2, 0.6, 1.3, 0.5)   # pass-5 gate fix: a little up (0.09)
	# pass-5 gate fix: the lit edge strips run on up the three posts to the lid
	var o := -(Plan.TOWER_FRONT - Plan.ORIEL_OUT) + 0.03
	var hf := Plan.ORIEL_FACE_W * 0.5
	for i in Plan.POST_ORIELS:
		var x := Plan.oriel_x(i)
		for s in [[x - hf, x - hf + 0.55], [x + hf - 0.55, x + hf]]:
			k.face_quad(1, s[0], s[1], o, l8, y0, Callable(k, "edge_col"))
	_trees()
	_lantern(y1)


func side_wall_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP if absf(n.y) > 0.5 else Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(c, p, n, k.src_garden, 0.35)


func lid_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.5)


## The roof garden's blunt clipped tree masses, one big and one small in each open bay, standing
## dark against the lid's warm soffit: from far the crown reads as a garden under a lid.
func _trees() -> void:
	var l8 := Plan.layer_y(Plan.L8)
	var fol := Callable(self, "foliage_col")
	# [x0, x1, d0, d1, height]
	for t in [[-14.5, -6.0, -37.0, -29.0, 13.0], [-6.0, -2.0, -33.0, -27.0, 8.0],
			[5.0, 14.5, -36.0, -27.0, 11.0], [2.0, 6.0, -31.0, -26.0, 7.0]]:
		k.box(t[0], t[1], l8, l8 + float(t[4]), t[2], t[3], fol, true, false)


func foliage_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Plan.DEEP
	return Light.lit(Color("#121b1c"), p, n, k.src_garden, 0.6)


## The low glazed roof lantern on the lid: dim warm glass on four sides, a dark flat cap.
func _lantern(y: float) -> void:
	var lw := Plan.LANTERN.x * 0.5
	var dc := -30.0
	var ld := Plan.LANTERN.y * 0.5
	var lh := Plan.LANTERN.z
	var pier := Callable(k, "pier_col")
	# a stone kerb, the glass band, the cap
	k.box(-lw, lw, y, y + 1.0, dc - ld, dc + ld, pier, false, false)
	k.box(-lw - 0.6, lw + 0.6, y + lh, y + lh + 0.8, dc - ld - 0.6, dc + ld + 0.6, pier)
	var g0 := y + 1.0
	var g1 := y + lh
	k.lit_quad(1, -lw, lw, -(dc - ld), g0, g1, Plan.LIT, 0.3)
	k.lit_quad(0, -lw, lw, dc + ld, g0, g1, Plan.LIT, 0.2)
	k.lit_quad(2, dc - ld, dc + ld, lw, g0, g1, Plan.LIT, 0.25)
	k.lit_quad(3, dc - ld, dc + ld, lw, g0, g1, Plan.LIT, 0.25)
	# its glass bars: a few thin stone mullions on the long faces
	for i in 5:
		var x := lerpf(-lw, lw, float(i + 1) / 6.0)
		k.box(x - 0.3, x + 0.3, g0, g1, dc - ld - 0.1, dc - ld + 0.3, pier, false, false)
	k.halo(Vector3(0, y + lh * 0.5, -(dc - ld) + 1.0), 9.0, Plan.LIT, 0.08, 1.6, 0.4)
