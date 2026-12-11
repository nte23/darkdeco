extends "res://hotel/solids.gd"
## Part "front" of HOTEL VESPER: the add-ons in front of the door at L4. Plan: hotel/plan.gd.
##
## FORM: the LANDING DECK (x +-15, d DECK_D0 .. -58, its outer edge at world d -33 where THE
##   PROMENADE from the opera meets it) on two three-step brackets; the PORTE-COCHERE CANOPY (x +-28,
##   d CANOPY_D0 .. the block front, underside L4 + 16) with a fascia up-stand on its three open
##   edges, CARRIED: at the front by the two LAMP PYLONS standing on the deck's outer corners (pass 3:
##   stepped stone piers through the canopy, a lit lantern on top, a lit strip on the face), at its
##   ends by a heavy stepped corbel under each end (x +-24.5 .. +-28, from the wing / podium face
##   out to the canopy's front edge, three big steps down to L4 - 30, a light edge on each step's
##   front corner); a stone COLLAR round each pylon where the canopy bears on it. The deck stands
##   on two broad two-step brackets (6 m wide). The WEST corbel is pierced at the walk by the
##   gallery's passage (Plan.CORBEL_PASS: the route from the lift's L4 stop to the court runs
##   through it). The RAILS of the L4 walk (Plan.l4_rails(): posts, two flat rails, the ends die in
##   walls, pylons or the corbel; free ends only at the promenade opening, with a heavier post).
##   The small name HOTEL VESPER (Plan.SMALL_NAME_H, 1.5 m) on the canopy's front fascia.
## LIGHT: the canopy's soffit edge (a lit strip under its front and end edges), the COFFERED
##   SOFFIT (unlit bronze coffers round ONE LAYLIGHT along the axis, hottest toward the door), the pylon lanterns (halos), the pylons' lit strips, the name. The floor and soffit light is regions/door.gd's.
## KEEP-OUTS: Plan.landing_clear() (the deck's clear bay: nothing stands there), the promenade
##   opening Plan.promenade_gap() in the deck's outer edge.

const Paint = preload("res://tower/paint.gd")

const COFFER_PITCH := 2.4    ## the coffered soffit: lit squares on this pitch ...
const COFFER_SQ := 0.5       ## ... half size
const RAIL_COL := Color("#2a2620")
const POST_W := 0.12
const POST_GAP := 2.2
const BAR_T := 0.1
const BAR_W := 0.08
const STRIP := 0.45          ## the canopy's lit soffit edge strip
const LAY_HALF := 2.0        ## the soffit's one LAYLIGHT along the axis (fix round 1): half width
const BRONZE_D := Color("#1a1613")

var door_srcs: Array = []


func build(p_b) -> void:
	setup(p_b, 4102)
	door_srcs = preload("res://hotel/regions/door.gd").door_sources()
	var l4 := Plan.door_y()
	var wsh := Callable(self, "wall_col")
	var hp := Plan.HALF_PODIUM
	# the deck and its two stepped brackets
	box(-Plan.DECK_HALF, Plan.DECK_HALF, l4 - Plan.DECK_T, l4, Plan.DECK_D0, -hp + 0.5, wsh)
	var psh0 := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	for s in [-1.0, 1.0]:
		var x: float = s * Plan.BRACKET_X
		box(x - 3.0, x + 3.0, l4 - 16.0, l4 - Plan.DECK_T, Plan.DECK_D0 + 1.5, -hp + 0.5, psh0)
		box(x - 3.0, x + 3.0, l4 - 40.0, l4 - 16.0, Plan.DECK_D0 + 7.0, -hp + 0.5, psh0)
		for xe in [x - 3.0, x + 3.0]:
			_corner(xe, Plan.DECK_D0 + 1.5, signf(xe - x), -1.0, l4 - 16.0, l4 - Plan.DECK_T, true)
			_corner(xe, Plan.DECK_D0 + 7.0, signf(xe - x), -1.0, l4 - 40.0, l4 - 16.0, true)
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
	_soffit_edge(cy, ch, c0, -hp)
	# the corbels under its ends: four steps out from the wing / podium face (d -58); the west one
	# pierced by the gallery's passage at the walk
	var face := -hp
	var steps := [[cy - 7.0, cy, c0 + 1.0], [cy - 22.0, cy - 7.0, c0 + 5.5], [cy - 46.0, cy - 22.0, c0 + 10.0]]
	var pd: float = Plan.CORBEL_PASS[0]
	var ph: float = l4 + float(Plan.CORBEL_PASS[1])
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.CORBEL_X0
		var xb: float = s * ch
		for st in steps:
			var y0: float = st[0]
			var y1: float = st[1]
			var dout: float = st[2]
			if s < 0.0 and y0 <= l4 + 0.01 and y1 > l4:
				# the passage: the outer post, the lintel over the walk
				box(minf(xa, xb), maxf(xa, xb), y0, y1, dout, pd, psh)
				box(minf(xa, xb), maxf(xa, xb), ph, y1, pd, face + 0.5, psh)
			else:
				box(minf(xa, xb), maxf(xa, xb), y0, y1, dout, face + 0.5, psh)
			_corner(xb, dout, s, -1.0, y0, y1, true)
	_corbel_spill(l4, cy, ch, face, steps, pd, ph)
	_fascia_step(cy1, ch, c0)
	_coffers(cy, ch, c0)
	_pylons(l4, cy1)
	_rails(l4)
	_name(cy1, c0)


## Pass 5: warm spill on the corbels' OUTER faces (the face the canyon sees), thrown by the wing's
## nearest lit arcade opening beside it and by the canopy's lit end edge above; strongest at the
## top step under the canopy, gone two steps down. The west corbel's passage is left open.
func _corbel_spill(l4: float, cy: float, ch: float, face: float, steps: Array, pd: float, ph: float) -> void:
	for s in [-1.0, 1.0]:
		var ax: float = s * 31.0
		# fix round 1 (pass-5 gate): the canopy end and the corbels read as the hottest, most even warm
		# faces from the canyon (a lit copper slab). Only the arcade's spill is left, short (gone within
		# ~5 m of the wing's inner edge) and weak: never hotter than the court; the canopy end's own
		# soffit strip faces down and throws nothing onto the end face.
		var srcs: Array = [
			Paint.segment(Vector3(ax, l4 + 2.0, -(Plan.WING_D0 - 0.6)), Vector3(ax, l4 + 16.0, -(Plan.WING_D0 - 0.6)), 7.0, 0.32, Plan.LIT, 0.6),
		]
		var x: float = s * ch
		var nrm := Vector3(s, 0, 0)
		Paint.spill(b, Vector3(x, cy, -Plan.CANOPY_D0), Vector3(0, 0, -(face - Plan.CANOPY_D0)), Vector3(0, Plan.CANOPY_T + Plan.CANOPY_FASCIA, 0), 8, 2, nrm, srcs, 0.05, 0.55, 0.8)
		for st in steps:
			var y0: float = st[0]
			var y1: float = st[1]
			var dout: float = st[2]
			if s < 0.0 and y0 <= l4 + 0.01 and y1 > l4:
				Paint.spill(b, Vector3(x, y0, -dout), Vector3(0, 0, -(pd - dout)), Vector3(0, y1 - y0, 0), 3, 10, nrm, srcs, 0.05, 0.55, 0.8)
				Paint.spill(b, Vector3(x, ph, -pd), Vector3(0, 0, -(face - pd)), Vector3(0, y1 - ph, 0), 3, 6, nrm, srcs, 0.05, 0.55, 0.8)
			else:
				Paint.spill(b, Vector3(x, y0, -dout), Vector3(0, 0, -(face - dout)), Vector3(0, y1 - y0, 0), 4, 10, nrm, srcs, 0.05, 0.55, 0.8)


## Pass 5: THE STEPPED FASCIA: a second, set-back course on the canopy's front fascia (the canyon
## reads two steps, not one band), its top edge a lighter stone line; the pylon lanterns' light
## paints both courses near the pylons (spill), none in the middle.
func _fascia_step(cy1: float, ch: float, c0: float) -> void:
	var psh := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	var y0 := cy1 + Plan.CANOPY_FASCIA
	box(-ch + 1.2, ch - 1.2, y0, y0 + 1.4, c0 + 0.6, c0 + 2.2, psh)
	box(-ch + 1.2, ch - 1.2, y0 + 1.4, y0 + 1.6, c0 + 0.5, c0 + 2.2, Callable(self, "edge_col"))
	box(-ch, ch, cy1 - 0.4, cy1, c0 - 0.35, c0 + 0.6, Callable(self, "edge_col"))
	var lan: Array = []
	for s in [-1.0, 1.0]:
		var px: float = s * (float(Plan.PYLON_X[0]) + float(Plan.PYLON_X[1])) * 0.5
		lan.append(Paint.point(Vector3(px, Plan.door_y() + Plan.PYLON_TOP - 3.3, -(Plan.DECK_D0 - 0.2)), 10.0, 1.0, Plan.LIT))
	Paint.spill(b, Vector3(-ch, cy1 - Plan.CANOPY_T, -c0), Vector3(2.0 * ch, 0, 0), Vector3(0, Plan.CANOPY_T + Plan.CANOPY_FASCIA, 0), 28, 3, Kit.N_SOUTH, lan, 0.06, 0.55, 1.1)
	Paint.spill(b, Vector3(-ch + 1.2, y0, -(c0 + 0.6)), Vector3(2.0 * ch - 2.4, 0, 0), Vector3(0, 1.4, 0), 26, 1, Kit.N_SOUTH, lan, 0.06, 0.55, 1.1)


## The canopy's lit soffit edge: a warm strip under its front edge and its two end edges, and the
## soffit's own underside (DEEP) left to door.gd's spill.
func _soffit_edge(cy: float, ch: float, c0: float, d1: float) -> void:
	var y := cy - 0.03
	var hot := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 1.0)
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 1.0)
	b.view_origin = Vector3(0, y - 1000.0, -c0)
	b.quad(Vector3(-ch + STRIP, y, -(c0 + 0.2)), Vector3(ch - STRIP, y, -(c0 + 0.2)), Vector3(ch - STRIP, y, -(c0 + 0.2 + STRIP)), Vector3(-ch + STRIP, y, -(c0 + 0.2 + STRIP)), hot, Vector3.DOWN)
	for s in [-1.0, 1.0]:
		var xo: float = s * (ch - 0.2)
		var xi: float = s * (ch - 0.2 - STRIP)
		b.quad(Vector3(minf(xo, xi), y, -(c0 + 0.2)), Vector3(maxf(xo, xi), y, -(c0 + 0.2)), Vector3(maxf(xo, xi), y, -(d1 - 0.5)), Vector3(minf(xo, xi), y, -(d1 - 0.5)), warm, Vector3.DOWN)
	# a thin lit lip on the fascia's lower edge (seen from the canyon), front only
	var lip := Plan.LIT.lerp(Plan.LIT_HOT, 0.4)
	b.quad(Vector3(-ch, cy + 0.15, -c0 + 0.03), Vector3(ch, cy + 0.15, -c0 + 0.03), Vector3(ch, cy + 0.45, -c0 + 0.03), Vector3(-ch, cy + 0.45, -c0 + 0.03), lip, Kit.N_SOUTH)


## The two lamp pylons on the deck's outer corners: a stone pier from the first bracket step
## through the canopy, a stepped head, a lit lantern, a cap; a lit strip on its front face.
func _pylons(l4: float, cy1: float) -> void:
	var x0: float = Plan.PYLON_X[0]
	var x1: float = Plan.PYLON_X[1]
	var d0 := Plan.DECK_D0
	var d1 := Plan.DECK_D0 + Plan.PYLON_D
	var top := l4 + Plan.PYLON_TOP
	var lan0 := top - 5.0
	var lan1 := top - 1.6
	var sh := Callable(self, "pylon_col")
	for s in [-1.0, 1.0]:
		var xa: float = s * x0
		var xb: float = s * x1
		var lo := minf(xa, xb)
		var hi := maxf(xa, xb)
		var xc := (lo + hi) * 0.5
		var dc := (d0 + d1) * 0.5
		box(lo, hi, l4 - 12.0, lan0 - 1.2, d0, d1, sh)
		# the stepped head: a wider course, then the lantern, then the cap
		box(lo - 0.35, hi + 0.35, lan0 - 1.2, lan0, d0 - 0.35, d1 + 0.35, sh)
		var lh := 1.0
		box(xc - lh, xc + lh, lan0, lan1, dc - lh, dc + lh, Callable(self, "_lantern_col").bind(lan0, lan1 - lan0), false, false)
		box(lo - 0.25, hi + 0.25, lan1, lan1 + 0.6, d0 - 0.25, d1 + 0.25, sh)
		box(xc - 0.7, xc + 0.7, lan1 + 0.6, top, dc - 0.7, dc + 0.7, sh)
		# the collar where the canopy bears on the pylon: a heavier stone course round it
		box(lo - 0.6, hi + 0.6, cy1 - Plan.CANOPY_T - 1.6, cy1 + Plan.CANOPY_FASCIA + 0.3, d0 - 0.6, d1 + 0.6, sh)
		halo(Vector3(xc, (lan0 + lan1) * 0.5, -dc), 5.0, Plan.LIT, 0.55)
		# the lit strip on the front face, from the deck to under the canopy
		var z := -d0 + 0.03
		b.view_origin = Vector3(xc, l4 + 6.0, z + 1000.0)
		b.window(Vector3(xc - 0.25, l4 + 1.5, z), Vector3(xc + 0.25, l4 + 1.5, z), Vector3(xc + 0.25, cy1 - 4.5, z), Vector3(xc - 0.25, cy1 - 4.5, z), {
			"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.95,
			"bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.0, "fog": 0.0})
		_corner(lo if s < 0.0 else hi, d0, s, -1.0, l4, lan0 - 1.2)


## The coffered soffit (fix round 1 of the pass-5 gate: the lit squares read as rows of lit dots):
## the coffers are UNLIT relief now (dark bronze squares on the soffit's warm spill), and the light
## is ONE LAYLIGHT along the axis: a long panel of warm glass in a bronze frame from the door court
## to the canopy's front, brightest toward the door and falling dim toward the canyon.
func _coffers(cy: float, ch: float, c0: float) -> void:
	var y := cy - 0.04
	var hx := Plan.CORBEL_X0 - 1.6
	var d1 := Plan.CANOPY_D1 - 1.2
	b.view_origin = Vector3(0, y - 1000.0, -(c0 + d1) * 0.5)
	var nx := int(floor(2.0 * hx / COFFER_PITCH))
	var x0 := -float(nx) * COFFER_PITCH * 0.5
	var dark := BRONZE_D.lerp(Plan.DEEP, 0.35)
	var d := c0 + 1.8
	while d <= d1:
		for i in nx + 1:
			var x := x0 + COFFER_PITCH * i
			if absf(x) < LAY_HALF + 1.0:
				continue
			if d < Plan.DECK_D0 + Plan.PYLON_D + 0.8 and absf(x) > float(Plan.PYLON_X[0]) - 0.8 and absf(x) < float(Plan.PYLON_X[1]) + 0.8:
				continue
			var q := COFFER_SQ
			b.quad(Vector3(x - q, y, -(d - q)), Vector3(x + q, y, -(d - q)), Vector3(x + q, y, -(d + q)), Vector3(x - q, y, -(d + q)), dark, Vector3.DOWN)
		d += COFFER_PITCH
	# the laylight: a bronze frame and the warm glass in it, cut in a few long quads so the ramp shows
	var la := c0 + 2.2
	var lb := d1
	var yl := cy - 0.06
	var fr := 0.35
	b.quad(Vector3(-LAY_HALF - fr, y, -la + fr), Vector3(LAY_HALF + fr, y, -la + fr), Vector3(LAY_HALF + fr, y, -lb - fr), Vector3(-LAY_HALF - fr, y, -lb - fr), BRONZE_D, Vector3.DOWN)
	var n := 8
	var lsh := Callable(self, "_laylight_col").bind(la, lb)
	for k in n:
		var da := lerpf(la, lb, float(k) / n)
		var db := lerpf(la, lb, float(k + 1) / n)
		b.quad(Vector3(-LAY_HALF, yl, -da), Vector3(LAY_HALF, yl, -da), Vector3(LAY_HALF, yl, -db), Vector3(-LAY_HALF, yl, -db), lsh, Vector3.DOWN)
	# two bronze cross bars only (no lattice)
	for t in [0.36, 0.68]:
		var dc := lerpf(la, lb, t)
		b.quad(Vector3(-LAY_HALF, yl - 0.02, -(dc - 0.18)), Vector3(LAY_HALF, yl - 0.02, -(dc - 0.18)), Vector3(LAY_HALF, yl - 0.02, -(dc + 0.18)), Vector3(-LAY_HALF, yl - 0.02, -(dc + 0.18)), BRONZE_D, Vector3.DOWN)


## The laylight's glass: hot toward the door (d lb), dim warm toward the canopy's front (d la).
func _laylight_col(p: Vector3, _n: Vector3, la: float, lb: float) -> Color:
	var t := clampf((-p.z - la) / (lb - la), 0.0, 1.0)
	return Plan.LIT.lerp(Plan.DEEP, 0.55).lerp(Plan.LIT, smoothstep(0.0, 0.6, t)).lerp(Plan.LIT_HOT, smoothstep(0.6, 1.0, t) * 0.45)


func pylon_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Paint.shade(Plan.stone_col(Plan.PIER, p, n), 1.0, door_srcs, p, n)


func _lantern_col(p: Vector3, _n: Vector3, y0: float, hh: float) -> Color:
	return Plan.LIT_HOT.lerp(Plan.LIT, clampf((p.y - y0) / hh, 0.0, 1.0))


func halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.55, 1.0, 1.0)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.55)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)


## The rails of the walk at L4 (Plan.l4_rails()): posts every POST_GAP, a top rail and a mid
## rail; a heavier post where a rail ends free (the promenade opening).
func _rails(l4: float) -> void:
	var rh := Plan.RAIL_H
	var rsh := Callable(self, "rail_col")
	for seg in Plan.l4_rails():
		var a: Vector2 = seg[0]
		var c: Vector2 = seg[1]
		var ln := a.distance_to(c)
		if ln < 0.2:
			continue
		var n := maxi(1, int(ceil(ln / POST_GAP)))
		for i in n + 1:
			var p := a.lerp(c, float(i) / n)
			box(p.x - POST_W * 0.5, p.x + POST_W * 0.5, l4, l4 + rh, p.y - POST_W * 0.5, p.y + POST_W * 0.5, rsh, true, false)
		for yy in [[rh - BAR_T, rh], [0.55 - BAR_T * 0.5, 0.55 + BAR_T * 0.5]]:
			var xa := minf(a.x, c.x) - BAR_W * 0.5
			var xb := maxf(a.x, c.x) + BAR_W * 0.5
			var da := minf(a.y, c.y) - BAR_W * 0.5
			var db := maxf(a.y, c.y) + BAR_W * 0.5
			box(xa, xb, l4 + float(yy[0]), l4 + float(yy[1]), da, db, rsh)
	for p in Plan.l4_rail_posts():
		var v: Vector2 = p
		box(v.x - 0.3, v.x + 0.3, l4, l4 + rh + 0.35, v.y - 0.3, v.y + 0.3, Callable(self, "pylon_col"))
		box(v.x - 0.38, v.x + 0.38, l4 + rh + 0.35, l4 + rh + 0.5, v.y - 0.38, v.y + 0.38, Callable(self, "pylon_col"))


func rail_col(p: Vector3, n: Vector3) -> Color:
	var base := RAIL_COL if absf(n.y) < 0.5 else RAIL_COL.lerp(Plan.DEEP, 0.3)
	return Paint.shade(base, 1.0, door_srcs, p, n)


## HOTEL VESPER, small, on the canopy's front fascia (the street's letters rule: <= 1.6 m).
func _name(cy1: float, c0: float) -> void:
	var h := Plan.SMALL_NAME_H
	var y := cy1 + (Plan.CANOPY_FASCIA - h) * 0.5
	Letters.emit(b, Plan.SMALL_NAME, Vector3(0, y, -c0 + 0.02), Kit.N_SOUTH, h, Plan.LIT_HOT, {"depth": 0.12, "side": Plan.LIT, "track": 0.3})
