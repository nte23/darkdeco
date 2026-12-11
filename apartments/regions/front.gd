extends RefCounted
## THE MONTFORT, part FRONT: THE RICH DOOR's place at L4 (pass 3), in front of and inside the
## block's 30 x 66 hole (regions/block.gd draws the hole and its three nested reveals).
## FORM:
##   - THE DOOR at the back of the hole (d block_front() + DOOR_HOLE_D): a 6 x 14 bronze portal;
##     in it two dark bronze LEAVES 4.2 m high just parted (the lobby's light in the gap, a lit slit
##     in each), over them a bronze FAN (lit hub, three lit cells, rays, a grille), a stepped crest
##     on the surround, two dim side lights door high, a stone threshold step; over it in
##     the same opening the GLASS COLUMN: two tall dim strips (2.4 x 34, a few transoms): the stair hall.
##   - THE CANOPY (48 x 10, 2 thick, underside 14 m up) visibly CARRIED on four thin bronze columns
##     (x -23.2, -9, 9, 23.2 at its outer edge) with plinths and capitals; its underside COFFERED
##     (a bronze rib grid, four lit cells over the way to the door); THE MONTFORT (1.6 m) on its front fascia, the only letters of the building.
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
const DoorPeople = preload("res://apartments/actors/door_people.gd")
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
	_lore()
	_terrace()
	_parapets()
	_gallery_rail()
	_spills()
	_portal_spill()
	_shadows()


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
	_coffers(-cw, cw, d0, bf, y0)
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


## The door at the back of the hole, and the glass column over it. Gate 3: the leaves are at human
## scale (DOOR_LEAF_H 4.2); the 14 m portal keeps its bronze surround and the ~9 m above the leaves
## is a dark bronze FAN: a stepped sunburst with a lit hub and a few small lit cells.
func _door() -> void:
	var l4 := Plan.entry_y()
	var back := Plan.block_front() + Plan.DOOR_HOLE_D      # the hole's back plane (d)
	var dw := Plan.DOOR.x * 0.5
	var dh := Plan.DOOR.y
	var lh := Plan.DOOR_LEAF_H
	var jw := Plan.DOOR_BACK_FRAME.x
	var jh := Plan.DOOR_BACK_FRAME.y
	var br := Callable(k, "bronze_col")
	var fd := back - 0.6
	# the doorway behind the leaves, full of the lobby's light (to the leaves' head only)
	k.lit_quad_s(-dw, dw, l4, l4 + lh, back - 0.04, Plan.LIT_HOT, 1.0)
	# the bronze surround of the 14 m portal: jambs, head, a stepped crest over it
	k.box(-dw - jw, -dw, l4, l4 + dh + jh, fd, back, br, true, false)
	k.box(dw, dw + jw, l4, l4 + dh + jh, fd, back, br, true, false)
	k.box(-dw - jw, dw + jw, l4 + dh, l4 + dh + jh, fd, back, br, false, true)
	k.box(-dw - jw - 0.6, dw + jw + 0.6, l4 + dh + jh, l4 + dh + jh + 0.8, fd - 0.2, back, br, true, true)
	k.box(-dw + 0.6, dw - 0.6, l4 + dh + jh + 0.8, l4 + dh + jh + 1.8, fd, back, br, true, false)
	# the transom bar over the leaves and the fan above it
	var yb := l4 + lh
	k.box(-dw, dw, yb, yb + 0.5, back - 0.5, back, br, true, true)
	_fan(-dw, dw, yb + 0.5, l4 + dh, back)
	# the two leaves, just parted, a lit glass slit (2.3 m) in each
	for sx in [-1.0, 1.0]:
		var xa: float = sx * 0.3
		var xb: float = sx * (dw - 0.05)
		k.box(minf(xa, xb), maxf(xa, xb), l4 + 0.2, yb - 0.05, back - 0.35, back - 0.1, br)
		var xm: float = sx * (0.3 + (dw - 0.35) * 0.5)
		k.lit_quad_s(xm - 0.3, xm + 0.3, l4 + 1.2, l4 + 3.5, back - 0.37, Plan.LIT_HOT, 0.8)
		# a bronze push bar across each leaf
		k.box(minf(xa, xb) + 0.3, maxf(xa, xb) - 0.3, l4 + 1.0, l4 + 1.12, back - 0.45, back - 0.35, br, true, true)
	# two dim side lights between the surround and the inner reveal, door high; dark bronze over them
	var inner := Plan.DOOR_FRAME.x * 0.5 - Plan.DOOR_REVEAL_STEP * Plan.DOOR_REVEALS
	for sx in [-1.0, 1.0]:
		var xm2: float = sx * (dw + jw + inner) * 0.5
		# pass-5 gate fix: glass in the doorway's falloff (warm at the edge near the leaves, dark
		# glass at the outer edge) with glazing bars, not a flat brown board
		var xi: float = xm2 - sx * 0.8
		var xo: float = xm2 + sx * 0.8
		var sl := Callable(self, "side_light_col").bind(xi, xo, l4 + 0.6, yb)
		b.quad(Vector3(xm2 - 0.8, l4 + 0.6, -(back - 0.04)), Vector3(xm2 + 0.8, l4 + 0.6, -(back - 0.04)),
			Vector3(xm2 + 0.8, yb, -(back - 0.04)), Vector3(xm2 - 0.8, yb, -(back - 0.04)), sl, Kit.N_SOUTH)
		_side_light_bars(xm2, l4 + 0.6, yb, back - 0.08)
		k.box(xm2 - 1.0, xm2 + 1.0, yb, yb + 0.4, back - 0.3, back, br, true, true)
	# the threshold step: built in eight pieces along x so the door's falloff shows on its front
	# (pass-5 gate fix: one piece read as a cool lighter slab)
	var sx0 := -dw - jw - 0.6
	var sx1 := dw + jw + 0.6
	var stc := Callable(k, "step_col")
	for i in 8:
		var xa := lerpf(sx0, sx1, float(i) / 8.0)
		var xb := lerpf(sx0, sx1, float(i + 1) / 8.0)
		k.box(xa, xb, l4, l4 + 0.3, back - 2.2, back - 0.6, stc, true, false, stc)
	# THE GLASS COLUMN over the door (the stair hall): two tall dim strips, a few transoms, a
	# bronze sill band under them
	var gc := Plan.GLASS_COL
	for sx in [-1.0, 1.0]:
		var xm: float = sx * Plan.GLASS_COL_X
		# pass-5 gate fix: dark glass (was a brown "warm depth"); round 2: the glass takes a cool SHEEN of
		# the sky, darkest at the foot, so the stair hall reads as glass against the stone (unlit), and
		# its three lights are parted by near-DEEP bars (six light bars read as a ladder)
		var o := -(back - 0.05)
		k.face_quad(1, xm - gc.x * 0.5, xm + gc.x * 0.5, o, l4 + gc.y, l4 + gc.z,
			Callable(self, "sheen_col").bind(l4 + gc.y, l4 + gc.z))
		k.dark_glass_bars(1, xm - gc.x * 0.5, xm + gc.x * 0.5, o, l4 + gc.y, l4 + gc.z, 3, 0.04)
	k.box(-Plan.GLASS_COL_X - gc.x * 0.5 - 0.6, Plan.GLASS_COL_X + gc.x * 0.5 + 0.6, l4 + gc.y - 0.9, l4 + gc.y, back - 0.5, back, br, true, true)


## The stair hall's glass column (round 2): unlit glass with the sky's cool sheen, a dark foot
## rising to a pale-teal head; never warm.
func sheen_col(p: Vector3, _n: Vector3, y0: float, y1: float) -> Color:
	var t := clampf((p.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0)
	return Plan.GLASS_DARK.lerp(Plan.EDGE, lerpf(0.05, 0.38, t * t))


func side_light_col(p: Vector3, _n: Vector3, xi: float, xo: float, y0: float, y1: float) -> Color:
	var t := clampf((p.x - xi) / (xo - xi), 0.0, 1.0)
	var v := clampf((p.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0)
	var warm := Plan.LIT.lerp(Plan.DEEP, 0.35 + 0.2 * v)
	return warm.lerp(Plan.GLASS_DARK, smoothstep(0.0, 1.0, t))


## The side light's glazing bars: a mullion and two transoms, bronze.
func _side_light_bars(xm: float, y0: float, y1: float, d: float) -> void:
	var bar := Plan.DEEP.lerp(Plan.EDGE, 0.2)
	var z := -d
	b.quad(Vector3(xm - 0.07, y0, z), Vector3(xm + 0.07, y0, z), Vector3(xm + 0.07, y1, z), Vector3(xm - 0.07, y1, z), bar, Kit.N_SOUTH)
	for f in [0.36, 0.7]:
		var y := lerpf(y0, y1, f)
		b.quad(Vector3(xm - 0.8, y - 0.07, z), Vector3(xm + 0.8, y - 0.07, z), Vector3(xm + 0.8, y + 0.07, z), Vector3(xm - 0.8, y + 0.07, z), bar, Kit.N_SOUTH)


## The bronze FAN in the portal over the leaves (x0..x1, y0..y1, on the plane d): a dark bronze
## ground, a lit half-disc hub on the transom bar, a ring of seven cells of which three are lit
## (small, warm), nine bronze rays out to the frame, a bronze arc closing the ring.
func _fan(x0: float, x1: float, y0: float, y1: float, d: float) -> void:
	var z := -d
	var xc := (x0 + x1) * 0.5
	b.quad(Vector3(x0, y0, z + 0.05), Vector3(x1, y0, z + 0.05), Vector3(x1, y1, z + 0.05), Vector3(x0, y1, z + 0.05),
		Callable(k, "bronze_col"), Kit.N_SOUTH)
	var r_hub := 1.2
	var r_in := 1.6
	var r_out := 2.9
	var hub := PackedVector3Array()
	for i in 13:
		var a := PI * float(i) / 12.0
		hub.append(Vector3(xc + cos(a) * r_hub, y0 + sin(a) * r_hub, z + 0.1))
	b.poly(hub, Plan.LIT_HOT.lerp(Plan.LIT, 0.35), Kit.N_SOUTH)
	var cells := 7
	for i in cells:
		var a0 := PI * float(i) / cells + 0.05
		var a1 := PI * float(i + 1) / cells - 0.05
		var lit := i == 1 or i == 3 or i == 5
		var col := Plan.LIT.lerp(Plan.DEEP, 0.3) if lit else Plan.DEEP.lerp(Plan.LIT, 0.12)
		b.quad(Vector3(xc + cos(a0) * r_in, y0 + sin(a0) * r_in, z + 0.1), Vector3(xc + cos(a1) * r_in, y0 + sin(a1) * r_in, z + 0.1),
			Vector3(xc + cos(a1) * r_out, y0 + sin(a1) * r_out, z + 0.1), Vector3(xc + cos(a0) * r_out, y0 + sin(a0) * r_out, z + 0.1), col, Kit.N_SOUTH)
	# the rays: from the ring out to the portal's frame, bronze with a cold sheen
	var ray := Plan.DEEP.lerp(Plan.EDGE, 0.32)
	var hw := (x1 - x0) * 0.5
	var h := y1 - y0
	for i in cells + 1:
		var a := PI * float(i) / cells
		var dir := Vector2(cos(a), sin(a))
		var t_max := minf(minf(hw / maxf(absf(dir.x), 0.001), h / maxf(dir.y, 0.001)), r_out + 0.2)
		var side := Vector2(-dir.y, dir.x) * 0.09
		var p0 := dir * r_hub
		var p1 := dir * t_max
		b.quad(Vector3(xc + p0.x - side.x, y0 + p0.y - side.y, z + 0.15), Vector3(xc + p1.x - side.x, y0 + p1.y - side.y, z + 0.15),
			Vector3(xc + p1.x + side.x, y0 + p1.y + side.y, z + 0.15), Vector3(xc + p0.x + side.x, y0 + p0.y + side.y, z + 0.15), ray, Kit.N_SOUTH)
	# the arc closing the cells, and a stepped bronze band near the top of the portal
	for i in 12:
		var a0 := PI * float(i) / 12.0
		var a1 := PI * float(i + 1) / 12.0
		var ra := r_out
		var rb := r_out + 0.22
		b.quad(Vector3(xc + cos(a0) * ra, y0 + sin(a0) * ra, z + 0.15), Vector3(xc + cos(a1) * ra, y0 + sin(a1) * ra, z + 0.15),
			Vector3(xc + cos(a1) * rb, y0 + sin(a1) * rb, z + 0.15), Vector3(xc + cos(a0) * rb, y0 + sin(a0) * rb, z + 0.15), ray, Kit.N_SOUTH)
	# over the fan a bronze GRILLE: three vertical bars rising from the arc to a stepped head band
	var yr := y0 + r_out + 0.22
	for xb in [-1.5, 0.0, 1.5]:
		var ys := y0 + sqrt(maxf(0.0, pow(r_out + 0.2, 2.0) - xb * xb))
		b.quad(Vector3(xc + xb - 0.1, ys, z + 0.15), Vector3(xc + xb + 0.1, ys, z + 0.15),
			Vector3(xc + xb + 0.1, y1 - 1.2, z + 0.15), Vector3(xc + xb - 0.1, y1 - 1.2, z + 0.15), ray, Kit.N_SOUTH)
	for st in [[0.0, y1 - 1.2], [0.0, yr + 1.6], [1.0, y1 - 2.6]]:
		var inset: float = st[0]
		var yy: float = st[1]
		b.quad(Vector3(x0 + inset, yy, z + 0.18), Vector3(x1 - inset, yy, z + 0.18),
			Vector3(x1 - inset, yy + 0.3, z + 0.18), Vector3(x0 + inset, yy + 0.3, z + 0.18), ray, Kit.N_SOUTH)
	# two small lit lights in the grille's top band (the fan's last lights)
	for xl in [-0.75, 0.75]:
		b.quad(Vector3(xc + xl - 0.45, y1 - 2.2, z + 0.12), Vector3(xc + xl + 0.45, y1 - 2.2, z + 0.12),
			Vector3(xc + xl + 0.45, y1 - 1.35, z + 0.12), Vector3(xc + xl - 0.45, y1 - 1.35, z + 0.12), Plan.LIT.lerp(Plan.DEEP, 0.4), Kit.N_SOUTH)
	k.halo(Vector3(xc, y0 + 0.8, z + 0.6), 3.2, Plan.LIT, 0.14)


## The canopy's underside (gate 3): COFFERED: a bronze rib grid 8 x 2 under a dark-warm soffit,
## the four cells over the way to the door lit (a warm light in each), the rest dark.
func _coffers(x0: float, x1: float, d0: float, d1: float, y: float) -> void:
	b.quad(Vector3(x0, y - 0.02, -d0), Vector3(x1, y - 0.02, -d0), Vector3(x1, y - 0.02, -d1),
		Vector3(x0, y - 0.02, -d1), Callable(self, "soffit_col"), Kit.N_DOWN)
	# pass-5 gate fix: a finer grid (12 x 3, cells 4 x 3.3 m), EVERY cell a light, in a falloff from
	# the door's axis: hot on the axis, dimming outward, the outermost cells only a dark-warm glass;
	# the floor pool under them is Parts.src_pool (terrace_col)
	var nx := 12
	var nd := 3
	var br := Callable(k, "bronze_col")
	for i in range(1, nx):
		var x := lerpf(x0, x1, float(i) / nx)
		k.box(x - 0.14, x + 0.14, y - 0.45, y - 0.02, d0 + 0.3, d1, br, false, true)
	for j in range(1, nd):
		var d := lerpf(d0, d1, float(j) / nd)
		k.box(x0 + 0.3, x1 - 0.3, y - 0.45, y - 0.02, d - 0.14, d + 0.14, br, false, true)
	var hot := Plan.LIT.lerp(Plan.LIT_HOT, 0.3)
	var hw := (x1 - x0) * 0.5
	for i in nx:
		for j in nd:
			var xm := lerpf(x0, x1, (float(i) + 0.5) / nx)
			var dm := lerpf(d0, d1, (float(j) + 0.5) / nd)
			var f := pow(clampf(1.0 - absf(xm) / hw, 0.0, 1.0), 1.4)
			var col := Plan.DEEP.lerp(Plan.LIT, 0.1).lerp(hot, clampf(0.12 + 0.95 * f, 0.0, 1.0))
			var cx := (x1 - x0) / nx * 0.5 - 0.55
			var cz := (d1 - d0) / nd * 0.5 - 0.5
			b.quad(Vector3(xm - cx, y - 0.06, -(dm - cz)), Vector3(xm + cx, y - 0.06, -(dm - cz)),
				Vector3(xm + cx, y - 0.06, -(dm + cz)), Vector3(xm - cx, y - 0.06, -(dm + cz)), col, Kit.N_DOWN)


func soffit_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Plan.DEEP.lerp(Plan.LIT, 0.06), 1.0, k.src_lamps, p, n)


## Painted floor shadows of the door's figures (actors/door_people.gd FIGURES): a soft dark streak
## from the feet away from the nearest light (the doorway or a lantern), fading with length.
func _shadows() -> void:
	var l4 := Plan.entry_y()
	var door := Vector2(0.0, Plan.block_front() + Plan.DOOR_HOLE_D)
	for f in DoorPeople.FIGURES:
		var base := Vector2(float(f[0]), float(f[1]))
		var src := door
		var h_src := 2.4
		for lp in Plan.LAMPS:
			if base.distance_to(lp) < base.distance_to(src):
				src = lp
				h_src = Plan.LAMP_H
		var dir := (base - src).normalized()
		var side := Vector2(-dir.y, dir.x)
		var ln := clampf(1.6 + 0.35 * base.distance_to(src) * 2.4 / h_src, 1.8, 6.0)
		var n := 8
		var left: Array = []
		var right: Array = []
		for i in n + 1:
			var t := float(i) / float(n)
			var w := 0.22 + 0.06 * sin(PI * clampf(t * 1.25, 0.0, 1.0))
			if t > 0.82:
				w = 0.14 * sqrt(maxf(0.0, 1.0 - pow((t - 0.82) / 0.18, 2.0))) + 0.02
			var c := base + dir * (t * ln - 0.1)
			left.append(c + side * w)
			right.append(c - side * w)
		var y := l4 + 0.015
		var col := Callable(self, "shadow_col").bind(base, dir, ln)
		for i in n:
			var a0: Vector2 = left[i]
			var a1: Vector2 = left[i + 1]
			var b1: Vector2 = right[i + 1]
			var b0: Vector2 = right[i]
			b.quad(Vector3(a0.x, y, -a0.y), Vector3(a1.x, y, -a1.y), Vector3(b1.x, y, -b1.y), Vector3(b0.x, y, -b0.y), col, Kit.N_UP)


func shadow_col(p: Vector3, n: Vector3, base: Vector2, dir: Vector2, ln: float) -> Color:
	var t := clampf((Vector2(p.x, -p.z) - base).dot(dir) / ln, 0.0, 1.0)
	return k.terrace_col(p, n).lerp(Plan.DEEP, lerpf(0.8, 0.35, t))


## Pass 5: the two bronze WALL LANTERNS on the portal's jambs (Plan.LAMPS, on the block front just
## outside the hole's mouth): a bracket from the wall, a lantern 0.9 x 1.5 (hot low, warm high), a
## stepped cap, a small halo. The lantern posts are gone (the row judge: "the same door as BOURSE
## and ESTREL"); with the soft light under the canopy's soffit they light the door's place.
func _lamps() -> void:
	var l4 := Plan.entry_y()
	var br := Callable(k, "bronze_col")
	var bf := Plan.block_front()
	for lp in Plan.LAMPS:
		var x: float = lp.x
		var d: float = lp.y
		var ym := l4 + Plan.LAMP_H
		# the back plate on the wall and the bracket arm out to the lantern
		k.box(x - 0.35, x + 0.35, ym - 1.6, ym + 1.4, bf - 0.12, bf, br, true, true)
		k.box(x - 0.09, x + 0.09, ym + 0.9, ym + 1.05, d - 0.1, bf - 0.12, br, true, true)
		var y0 := ym - 0.75
		var y1 := ym + 0.75
		var lo := Plan.LIT_HOT
		var hi := Plan.LIT.lerp(Plan.LIT_HOT, 0.35)
		k.box(x - 0.45, x + 0.45, y0, y1, d - 0.45, d + 0.45, Callable(k, "_grad").bind(y0, y1, lo, hi), false, false)
		k.box(x - 0.6, x + 0.6, y1, y1 + 0.22, d - 0.6, d + 0.6, br)
		k.box(x - 0.3, x + 0.3, y1 + 0.22, y1 + 0.45, d - 0.3, d + 0.3, br)
		k.box(x - 0.55, x + 0.55, y0 - 0.18, y0, d - 0.55, d + 0.55, br)
		k.halo(Vector3(x, ym, -(d - 0.6)), 1.9, Plan.LIT, 0.2)


## Pass 5, LORE: the doorman's LECTERN with the callers' book (a small warm page light on its
## sloped top) and the POLICE trestle against the block front by the way to the lift (a dark
## board on two splayed legs, POLICE in 0.4 m letters, dim). Plan.LECTERN, Plan.BARRIER.
func _lore() -> void:
	var l4 := Plan.entry_y()
	var br := Callable(k, "bronze_col")
	var lx: float = Plan.LECTERN.x
	var ld: float = Plan.LECTERN.y
	k.box(lx - 0.35, lx + 0.35, l4, l4 + 0.12, ld - 0.3, ld + 0.3, br, true, false)
	k.box(lx - 0.08, lx + 0.08, l4 + 0.12, l4 + 1.05, ld - 0.08, ld + 0.08, br, false, false)
	k.box(lx - 0.42, lx + 0.42, l4 + 1.05, l4 + 1.16, ld - 0.3, ld + 0.3, br, true, true)
	# the open book: a warm page on the top, a hint of light under it
	b.quad(Vector3(lx - 0.32, l4 + 1.17, -(ld - 0.22)), Vector3(lx + 0.32, l4 + 1.17, -(ld - 0.22)),
		Vector3(lx + 0.32, l4 + 1.17, -(ld + 0.22)), Vector3(lx - 0.32, l4 + 1.17, -(ld + 0.22)), Plan.LIT.lerp(Plan.LIT_HOT, 0.4), Kit.N_UP)
	k.halo(Vector3(lx, l4 + 1.35, -ld), 0.7, Plan.LIT, 0.12)
	# the police trestle
	var bx: float = Plan.BARRIER.x
	var bd: float = Plan.BARRIER.y
	var dark := Callable(self, "rail_col")
	for sx in [-1.1, 1.1]:
		var xl: float = bx + sx
		k.box(xl - 0.07, xl + 0.07, l4, l4 + 1.0, bd - 0.35, bd - 0.2, dark, true, false)
		k.box(xl - 0.07, xl + 0.07, l4, l4 + 1.0, bd + 0.2, bd + 0.35, dark, true, false)
	k.box(bx - 1.3, bx + 1.3, l4 + 0.7, l4 + 1.15, bd - 0.06, bd + 0.06, dark)
	Letters.emit(b, "POLICE", Vector3(bx, l4 + 0.73, -(bd - 0.07)), Vector3(0, 0, 1), 0.4, Plan.LIT.lerp(Plan.DEEP, 0.35), {"depth": 0.02})
	# pass-5 gate fix: a small dim warm lamp on the trestle's top bar (a police post by the passage,
	# it reads from across the street): a hood, a lit box, a small halo
	var ly := l4 + 1.15
	k.box(bx + 0.75, bx + 1.05, ly, ly + 0.34, bd - 0.15, bd + 0.15, Callable(k, "_grad").bind(ly, ly + 0.34, Plan.LIT_HOT, Plan.LIT), true, false)
	k.box(bx + 0.7, bx + 1.1, ly + 0.34, ly + 0.42, bd - 0.2, bd + 0.2, dark)
	k.halo(Vector3(bx + 0.9, ly + 0.2, -(bd - 0.4)), 0.9, Plan.LIT, 0.16)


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


## Pass-5 gate fix: the doorway's light on the PORTAL STONE (Parts.src_portal, two short sources just
## in front of the leaves' jambs): additive spill grids on the hole's back wall either side of the
## bronze surround and on the three nested reveals' fronts and inner sides, so the stone is hot at
## the jamb and slate again within ~5 m. Only where the light reaches (the grids stop at ~16 m up).
func _portal_spill() -> void:
	var l4 := Plan.entry_y()
	var bf := Plan.block_front()
	var back := bf + Plan.DOOR_HOLE_D
	var hx := Plan.DOOR_FRAME.x * 0.5
	var st := Plan.DOOR_REVEAL_STEP
	var src: Array = k.src_portal
	var jx := Plan.DOOR.x * 0.5 + Plan.DOOR_BACK_FRAME.x
	var inner := hx - st * Plan.DOOR_REVEALS
	var hh := 16.0
	for sx in [-1.0, 1.0]:
		# the back wall between the surround and the innermost reveal
		var xa: float = minf(sx * jx, sx * inner)
		b.view_origin = Vector3(sx * 6.0, l4 + 6.0, 1000.0)
		Paint.spill(b, Vector3(xa, l4, -back), Vector3(absf(inner - jx), 0, 0), Vector3(0, hh, 0), 8, 10, Vector3(0, 0, 1), src, 0.07)
		for i in Plan.DOOR_REVEALS:
			var o := hx - st * i
			var ii := o - st
			var d0 := bf + 2.0 * (i + 1)
			var d_vis := minf(d0 + 2.0, back) if i < Plan.DOOR_REVEALS - 1 else back
			# the reveal's front (south) face, x ii..o
			var xr: float = minf(sx * ii, sx * o)
			b.view_origin = Vector3(sx * (ii + o) * 0.5, l4 + 6.0, 1000.0)
			Paint.spill(b, Vector3(xr, l4, -d0), Vector3(st, 0, 0), Vector3(0, hh, 0), 3, 10, Vector3(0, 0, 1), src, 0.05)
			# its inner side (facing the axis), from its front back to where the next reveal covers it
			var nn := Vector3(-sx, 0, 0)
			b.view_origin = Vector3(0, l4 + 6.0, -(d0 - 20.0))
			Paint.spill(b, Vector3(sx * ii, l4, -d0), Vector3(0, 0, -(d_vis - d0)), Vector3(0, hh, 0), 3, 10, nn, src, 0.05)


## Painted light on the block's front round the door and the lamps (model B spill, no subdivision).
func _spills() -> void:
	var l4 := Plan.entry_y()
	var bf := Plan.block_front()
	var hx := Plan.DOOR_FRAME.x * 0.5
	var srcs: Array = k.src_lamps
	for sx in [-1.0, 1.0]:
		var x0: float = sx * hx
		var x1: float = sx * 23.0
		b.view_origin = Vector3((x0 + x1) * 0.5, l4 + 10.0, 1000.0)
		Paint.spill(b, Vector3(minf(x0, x1), l4, -bf), Vector3(absf(x1 - x0), 0, 0), Vector3(0, 22.0, 0), 12, 11, Vector3(0, 0, 1), srcs, 0.06)
