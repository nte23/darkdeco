extends RefCounted
## THE MONTFORT, part FRONT: THE RICH DOOR's place at L4 (pass 3), in front of and inside the
## block's 30 x 66 hole (regions/block.gd draws the hole and its three nested reveals).
## FORM:
##   - THE DOOR at the back of the hole (d block_front() + DOOR_HOLE_D): a doorway 6 x 14 full of the
##     lobby's light, two dark bronze LEAVES just parted (a lit glass slit in each), a bronze
##     surround with a lit transom over it, two dim side lights, a stone threshold step; over it in
##     the same opening the GLASS COLUMN: two tall dim strips (2.4 x 34, a few transoms): the stair hall.
##   - THE CANOPY (48 x 10, 2 thick, underside 14 m up) visibly CARRIED on four thin bronze columns
##     (x -22, -9, 9, 22 at its outer edge) with plinths and capitals; its underside dark with two
##     long lit strips; THE MONTFORT (1.6 m) on its front fascia, the only letters of the building.
##   - THE LANDING (the drop-off terrace, Plan.terrace_rect(), 112 x 14): the clear PAD (pad_rect(),
##     16 x 10) marked by a thin line and four small amber corner lamps; the rest filled: the lamp
##     pair at the hole's mouth, the doorman's box, the parked car (crooked), two square planters with
##     blunt square tree masses; the stone PARAPET on the south edge and both ends (joined corners,
##     each end running on into the block's corner pylon: Plan.terrace_parapets()).
##   - THE WAY TO THE LIFT: the passage through the east wing (Plan.PASS, cut in block.gd, lit in
##     spine.gd) to the L4 lift gallery; the gallery's bronze RAIL on its two open edges
##     (Plan.gallery_rails()). The lift door's lit surround: spine.gd _surround().
## LETTERS (the street's rule for this house): no large name anywhere; THE MONTFORT once, small
##   (Plan.SIGN_H 1.6 m, at most 2 m), on the canopy's front edge only.
## LIGHT: painted only: the lobby (Parts.src_door, src_terrace: the hole's mouth), the canopy strips
##   and the two lanterns (Parts.src_lamps, tower/paint.gd), spills on the block front round the door.
## Colliders: regions/nav.gd, from the same Plan numbers.

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Letters = preload("res://press/letters.gd")
const Paint = preload("res://tower/paint.gd")
const Car = preload("res://plaza/car.gd")
const Light = preload("res://tower/light.gd")

const FOLIAGE := Color("#141f20")      ## the tree masses: near-black teal, flat-topped boxes

var k
var b


func build(p_b) -> void:
	b = p_b
	k = Parts.new(b)
	_canopy()
	_door()
	_lamps()
	_terrace()
	_parapets()
	_gallery_rail()
	_spills()


func _canopy() -> void:
	var l4 := Plan.entry_y()
	var bf := Plan.block_front()
	var cw := Plan.CANOPY.x * 0.5
	var y0 := l4 + Plan.CANOPY_Y
	var y1 := y0 + Plan.CANOPY.z
	var d0 := bf - Plan.CANOPY.y
	var br := Callable(k, "bronze_col")
	k.box(-cw, cw, y0, y1, d0, bf, Callable(k, "pier_col"), true, false)
	# the underside: dark, warmed by its own two lit strips
	b.quad(Vector3(-cw, y0 - 0.02, -d0), Vector3(cw, y0 - 0.02, -d0), Vector3(cw, y0 - 0.02, -bf),
		Vector3(-cw, y0 - 0.02, -bf), Plan.DEEP.lerp(Plan.LIT, 0.22), Kit.N_DOWN)
	for dd in [-49.0, -45.0]:
		b.quad(Vector3(-cw + 2.0, y0 - 0.06, -(dd - 0.35)), Vector3(cw - 2.0, y0 - 0.06, -(dd - 0.35)),
			Vector3(cw - 2.0, y0 - 0.06, -(dd + 0.35)), Vector3(-cw + 2.0, y0 - 0.06, -(dd + 0.35)), Plan.LIT_HOT, Kit.N_DOWN)
	# a thin bronze lip under the fascia
	k.box(-cw - 0.2, cw + 0.2, y0 - 0.35, y0, d0 - 0.2, d0 + 0.6, br, false, true)
	# the four columns: plinth, shaft, capital
	var cd := Plan.CANOPY_COL_D
	var h := Plan.CANOPY_COL_W * 0.5
	for x in Plan.CANOPY_COLS:
		var cx: float = x
		k.box(cx - 0.8, cx + 0.8, l4, l4 + 0.9, cd - 0.8, cd + 0.8, Callable(k, "terrace_stone"))
		k.box(cx - h, cx + h, l4 + 0.9, y0 - 0.9, cd - h, cd + h, br, false, false)
		k.box(cx - 0.65, cx + 0.65, y0 - 0.9, y0 - 0.35, cd - 0.65, cd + 0.65, br, false, true)
	# THE MONTFORT on the canopy's front edge, small (the fascia is 2 m; the letters 1.6 m)
	var side := Plan.DEEP.lerp(Plan.LIT, 0.2)
	var base := Vector3(0, y0 + (Plan.CANOPY.z - Plan.SIGN_H) * 0.5, -d0 + 0.02)
	Letters.emit(b, Plan.SIGN_TEXT, base, Vector3(0, 0, 1), Plan.SIGN_H, Plan.LIT_HOT, {"depth": 0.15, "side": side})
	k.halo(Vector3(0, y0 + Plan.CANOPY.z * 0.5, -d0 + 1.0), 12.0, Plan.LIT, 0.07, 1.6, 0.3)


## The door at the back of the hole, and the glass column over it.
func _door() -> void:
	var l4 := Plan.entry_y()
	var back := Plan.block_front() + Plan.DOOR_HOLE_D      # the hole's back plane (d)
	var dw := Plan.DOOR.x * 0.5
	var dh := Plan.DOOR.y
	var jw := Plan.DOOR_BACK_FRAME.x
	var jh := Plan.DOOR_BACK_FRAME.y
	var br := Callable(k, "bronze_col")
	var fd := back - 0.6
	# the doorway, full of the lobby's light
	k.lit_quad_s(-dw, dw, l4, l4 + dh, back - 0.04, Plan.LIT_HOT, 1.0)
	# the bronze surround: jambs, head, the transom light, the top bar
	k.box(-dw - jw, -dw, l4, l4 + dh + jh, fd, back, br, true, false)
	k.box(dw, dw + jw, l4, l4 + dh + jh, fd, back, br, true, false)
	k.box(-dw - jw, dw + jw, l4 + dh, l4 + dh + jh, fd, back, br, false, true)
	var ty0 := l4 + dh + jh
	var ty1 := ty0 + 3.2
	k.lit_pane(1, -dw, dw, -(back - 0.03), ty0, ty1, Plan.LIT, 0.8, 1, 1.2, 0.55)
	k.box(-dw - jw, -dw, ty0, ty1, fd, back, br, false, false)
	k.box(dw, dw + jw, ty0, ty1, fd, back, br, false, false)
	k.box(-dw - jw, dw + jw, ty1, ty1 + 1.0, fd, back, br, true, true)
	# the two leaves, just parted, a lit glass slit in each
	for sx in [-1.0, 1.0]:
		var xa: float = sx * 0.3
		var xb: float = sx * (dw - 0.05)
		k.box(minf(xa, xb), maxf(xa, xb), l4 + 0.25, l4 + dh - 0.3, back - 0.35, back - 0.1, br)
		var xm: float = sx * (0.3 + (dw - 0.35) * 0.5)
		k.lit_quad_s(xm - 0.35, xm + 0.35, l4 + 2.2, l4 + dh - 2.2, back - 0.37, Plan.LIT_HOT, 0.85)
	# two dim side lights between the surround and the inner reveal
	var inner := Plan.DOOR_FRAME.x * 0.5 - Plan.DOOR_REVEAL_STEP * Plan.DOOR_REVEALS
	for sx in [-1.0, 1.0]:
		var xm2: float = sx * (dw + jw + inner) * 0.5
		k.lit_quad_s(xm2 - 0.8, xm2 + 0.8, l4 + 1.0, l4 + dh - 1.0, back - 0.04, Plan.LIT, 0.3)
	# the threshold step
	k.box(-dw - jw - 0.6, dw + jw + 0.6, l4, l4 + 0.3, back - 2.2, back - 0.6, Callable(k, "terrace_stone"), true, false)
	# THE GLASS COLUMN over the door (the stair hall): two tall dim strips, a few transoms, a
	# bronze sill band under them
	var gc := Plan.GLASS_COL
	for sx in [-1.0, 1.0]:
		var xm: float = sx * Plan.GLASS_COL_X
		k.lit_pane(1, xm - gc.x * 0.5, xm + gc.x * 0.5, -(back - 0.05), l4 + gc.y, l4 + gc.z, Plan.LIT, 0.38, 6, 2.0)
	k.box(-Plan.GLASS_COL_X - gc.x * 0.5 - 0.6, Plan.GLASS_COL_X + gc.x * 0.5 + 0.6, l4 + gc.y - 0.9, l4 + gc.y, back - 0.5, back, br, true, true)


## The lamp pair at the hole's mouth: plinth, bronze post, a lit lantern, a cap, a small halo.
func _lamps() -> void:
	var l4 := Plan.entry_y()
	var br := Callable(k, "bronze_col")
	for lp in Plan.LAMPS:
		var x: float = lp.x
		var d: float = lp.y
		k.box(x - 0.7, x + 0.7, l4, l4 + 0.9, d - 0.7, d + 0.7, Callable(k, "terrace_stone"))
		k.box(x - 0.22, x + 0.22, l4 + 0.9, l4 + Plan.LAMP_H, d - 0.22, d + 0.22, br, false, false)
		var y0 := l4 + Plan.LAMP_H
		var y1 := y0 + 1.9
		var lo := Plan.LIT_HOT
		var hi := Plan.LIT.lerp(Plan.LIT_HOT, 0.4)
		k.box(x - 0.6, x + 0.6, y0, y1, d - 0.6, d + 0.6, Callable(k, "_grad").bind(y0, y1, lo, hi), false, true)
		k.box(x - 0.8, x + 0.8, y1, y1 + 0.3, d - 0.8, d + 0.8, br)
		k.halo(Vector3(x, y0 + 0.95, -d), 2.4, Plan.LIT, 0.22)


## The landing: the pad's marks, the doorman's box, the parked car, the planters and their trees.
func _terrace() -> void:
	var l4 := Plan.entry_y()
	var br := Callable(k, "bronze_col")
	var st := Callable(k, "terrace_stone")
	# the pad: a thin line round it and four small amber corner lamps
	var pr := Plan.pad_rect()
	var line := Plan.DEEP.lerp(Plan.EDGE, 0.3)
	var y := l4 + 0.03
	var w := 0.3
	for r in [[pr.position.x, pr.end.x, pr.position.y, pr.position.y + w], [pr.position.x, pr.end.x, pr.end.y - w, pr.end.y],
			[pr.position.x, pr.position.x + w, pr.position.y, pr.end.y], [pr.end.x - w, pr.end.x, pr.position.y, pr.end.y]]:
		b.quad(Vector3(r[0], y, -r[2]), Vector3(r[1], y, -r[2]), Vector3(r[1], y, -r[3]), Vector3(r[0], y, -r[3]), line, Kit.N_UP)
	for cx in [pr.position.x + 0.6, pr.end.x - 0.6]:
		for cd in [pr.position.y + 0.6, pr.end.y - 0.6]:
			b.quad(Vector3(cx - 0.3, l4 + 0.05, -(cd - 0.3)), Vector3(cx + 0.3, l4 + 0.05, -(cd - 0.3)),
				Vector3(cx + 0.3, l4 + 0.05, -(cd + 0.3)), Vector3(cx - 0.3, l4 + 0.05, -(cd + 0.3)), Plan.LIT_HOT, Kit.N_UP)
			k.halo(Vector3(cx, l4 + 0.25, -cd), 0.8, Plan.LIT, 0.16)
	# the doorman's box: bronze, a roof slab, one lit window toward the street
	var kx: float = Plan.KIOSK.x
	var kd: float = Plan.KIOSK.y
	var ks := Plan.KIOSK_S
	k.box(kx - ks.x * 0.5, kx + ks.x * 0.5, l4, l4 + ks.z, kd - ks.y * 0.5, kd + ks.y * 0.5, br, false, false)
	k.box(kx - ks.x * 0.5 - 0.35, kx + ks.x * 0.5 + 0.35, l4 + ks.z, l4 + ks.z + 0.35, kd - ks.y * 0.5 - 0.35, kd + ks.y * 0.5 + 0.35, br)
	k.lit_pane(1, kx - 0.8, kx + 0.8, -(kd - ks.y * 0.5) + 0.01, l4 + 1.4, l4 + 2.7, Plan.LIT, 0.65, 1, 0.8)
	# the car, parked crooked west of the canopy, its lamps off
	Car.build(b, Vector3(Plan.CAR.x, l4, -Plan.CAR.y), deg_to_rad(Plan.CAR.z), 1, 0.0, Vector3(0.6, 0.3, -0.75).normalized(), 0.0)
	# the planters: square stone tubs, each with a blunt clipped square mass (flat top, no trunk)
	var pl := Plan.PLANTER
	var tr := Plan.TREE
	for pc in Plan.PLANTERS:
		var x: float = pc.x
		var d: float = pc.y
		k.box(x - pl.x * 0.5, x + pl.x * 0.5, l4, l4 + pl.z, d - pl.y * 0.5, d + pl.y * 0.5, st)
		var ty := l4 + pl.z
		k.box(x - tr.x * 0.5, x + tr.x * 0.5, ty, ty + tr.z, d - tr.y * 0.5, d + tr.y * 0.5, Callable(self, "foliage_col"), true, false)


func foliage_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP if absf(n.y) > 0.5 else Light.stone(FOLIAGE, n, p.y, Plan.stone_lift(), 1.0)
	return Paint.shade(c, 1.0, k.src_lamps, p, n)


## The terrace's stone parapet with a lighter cap (Plan.terrace_parapets()).
func _parapets() -> void:
	var l4 := Plan.entry_y()
	var h := Plan.PARAPET.y
	var st := Callable(k, "terrace_stone")
	var cap := Callable(self, "cap_col")
	for r in Plan.terrace_parapets():
		k.box(r[0], r[1], l4, l4 + h - 0.2, r[2], r[3], st, false, false)
		k.box(float(r[0]) - 0.1, float(r[1]) + 0.1, l4 + h - 0.2, l4 + h, float(r[2]) - 0.1, float(r[3]) + 0.1, cap)


func cap_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var c := Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.35)
	return Paint.shade(Light.lit(c, p, n, k.src_terrace, 0.8), 1.0, k.src_lamps, p, n)


## The L4 lift gallery's bronze rail: a top rail, a mid rail and posts, on its two open edges.
func _gallery_rail() -> void:
	var g: Dictionary = Plan.gallery_at(Plan.entry_y())
	var y: float = g["y"]
	var br := Callable(self, "rail_col")
	var t := Plan.RAIL_T
	var h := Plan.RAIL_H
	for r in Plan.gallery_rails(g):
		var x0: float = r[0]
		var x1: float = r[1]
		var d0: float = r[2]
		var d1: float = r[3]
		k.box(x0, x1, y + h - t, y + h, d0, d1, br)
		k.box(x0 + 0.04, x1 - 0.04, y + h * 0.5 - 0.06, y + h * 0.5 + 0.06, d0 + 0.04, d1 - 0.04, br)
		var along_x := (x1 - x0) > (d1 - d0)
		var n := int(ceil(((x1 - x0) if along_x else (d1 - d0)) / 2.4))
		for i in n + 1:
			var f := float(i) / float(n)
			var px: float = lerpf(x0 + t * 0.5, x1 - t * 0.5, f) if along_x else (x0 + x1) * 0.5
			var pd: float = (d0 + d1) * 0.5 if along_x else lerpf(d0 + t * 0.5, d1 - t * 0.5, f)
			k.box(px - 0.08, px + 0.08, y, y + h - t, pd - 0.08, pd + 0.08, br, false, false)


func rail_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP.lerp(Plan.EDGE, 0.18) if absf(n.y) < 0.5 else Plan.DEEP
	return c


## Painted light on the block's front round the door and the lamps (model B spill, no subdivision).
func _spills() -> void:
	var l4 := Plan.entry_y()
	var bf := Plan.block_front()
	var hx := Plan.DOOR_FRAME.x * 0.5
	var srcs: Array = k.src_lamps
	for sx in [-1.0, 1.0]:
		var x0: float = sx * hx
		var x1: float = sx * 27.0
		b.view_origin = Vector3((x0 + x1) * 0.5, l4 + 10.0, 1000.0)
		Paint.spill(b, Vector3(minf(x0, x1), l4, -bf), Vector3(absf(x1 - x0), 0, 0), Vector3(0, 22.0, 0), 12, 11, Vector3(0, 0, 1), srcs, 0.06)
