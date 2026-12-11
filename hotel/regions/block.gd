extends "res://hotel/solids.gd"
## Part "block" of HOTEL VESPER: L4 .. L6 (seams podium | block at Plan.door_y(), block | blade at
## Plan.block_y1()), plus the wedge roof up to L7 behind the blade. Plan: hotel/plan.gd.
##
## FORM
##   BASE BLOCK (x +-56, d -46 .. 56, L4 .. base_y1() 340), closed top at 340:
##   - front (local south, world north): the DOOR ARCH in three nested round-headed reveals and the
##     glass column's slot above it (two layers deep); the door itself is pass 3.
##   - local west (world east, toward the start): the lift slot, and ONE composition over the dock's
##     axis: a tall ARCHED PANEL (28 x 60 m, 1.5 m deep, crown 336) holding three deep slots (5 m,
##     3 m deep) with window runs, the middle one lit in one group.
##   - local east (world west): the one channel (d -31) with its window runs and one lit group.
##   - back (local north, world south): four pilasters on the podium's lines, calm stone.
##   WINGS (x +-24 .. +-56, d -58 .. -46, L4 .. 340), flat-topped: on each front the ARCADE (three
##     round-headed openings 4 x 22 m at L4, lit: the bar and the restaurant), above it one channel
##     (x +-40) with dark runs; a lighter strip on the court corner; a 2.5 m parapet round the top
##     and a low pitched skylight on it.
##   NECK (x +-46, d -46 .. -16, 340 .. L6) under the blade's cantilever: the glass column runs up
##     its front; the 10 m slits of sky beside it stay open.
##   WEDGE ROOF: one slope from (d 56, 340) to (d -16, L7) over x +-46, painted dark, with heavy
##     ribs (2 m proud, every 18.4 m) down the slope. Beside it on the base block's 10 m side strips (x +-46 ..
##     +-56, d -16 .. 56) a lean-to roof falls outward to a parapet: no flat deck left at 340.
##   WEST GALLERY at L4 (lift stop 2) on its corbel course.
## LIGHT: the arcades (warm glass, brighter low, a falloff on their reveals and the stone under
##   them); the lit groups of the west panel's middle slot and the east channel. Painted overlays,
##   no engine lights.
## KEEP-OUTS: Plan.arch_clear() and Plan.court_rect() (pass 3 builds the door there), the
##   lift_face_clear() strip, Plan.rail_keep_high() on the west face (the proposed high line's portal
##   and lift-stop gallery, y 262 .. 275, d -16 .. 11: nothing proud there), the slits of sky.

const ARC_W := 4.0           ## the arcade openings ...
const ARC_H := 22.0          ## ... from L4
const ARC_DEEP := 2.0
const ARC_T := [31.0, 40.0, 49.0]   ## their axes (|x|) on each wing front
const WING_CH := 40.0        ## the wing front's channel (|x|) above the arcade
const PANEL := [-12.0, 16.0, 276.0, 336.0]   ## the west arched panel: d0, d1, y0, crown (y at 244 + ...)
const PANEL_SLOTS := [-6.0, 2.0, 10.0]
const PANEL_DEEP := 1.5
const SLOT_W := 5.0
const PARAPET_H := 2.5
const PARAPET_T := 1.0
const SEAM_STEP := 18.4      ## heavy ribs on the wedge roof (gate 3: the 0.7 m seams did not register)
const SEAM_W := 1.6
const SEAM_H := 2.0
const LEAN_RISE := 9.0       ## the side lean-to roofs rise this much toward the wedge

var arc_src: Array = []


func build(p_b) -> void:
	setup(p_b, 4103)
	var l4 := Plan.door_y()
	var l6 := Plan.block_y1()
	var by1 := Plan.base_y1()
	var hb := Plan.HALF_BLOCK
	var hn := Plan.HALF_NECK
	var ls := Plan.lift_span()
	var gc: Array = Plan.glass_col()
	var gw := Plan.GLASS_COL_W * 0.5
	var cw := Plan.CHANNEL_W * 0.5
	var dy := l4 - 244.0
	# ---- the BASE BLOCK
	var front_layers: Array = []
	for i in Plan.ARCH_REVEALS:
		var r: Array = Plan.arch_reveal(i)
		var slots: Array = [[-float(r[0]), float(r[0]), l4, float(r[1]), true]]
		if Plan.ARCH_STEP * (i + 1) <= Plan.GLASS_COL_DEEP + 0.01:
			slots.append([-gw, gw, float(gc[0]), by1, false])
		front_layers.append([Plan.ARCH_STEP * i, Plan.ARCH_STEP * (i + 1), slots])
	var ec := Plan.EAST_CHANNEL_D
	var p0: float = PANEL[0]
	var p1: float = PANEL[1]
	var py0: float = float(PANEL[2]) + dy
	var pyc: float = float(PANEL[3]) + dy
	var sy0 := py0 + 8.0
	var sy1 := pyc - (p1 - p0) * 0.5 - 4.0
	var pslots: Array = [[ls.x, ls.y, l4, by1, false]]
	for t in PANEL_SLOTS:
		pslots.append([float(t) - SLOT_W * 0.5, float(t) + SLOT_W * 0.5, sy0, sy1, false])
	_mass(-hb, hb, l4, by1, Plan.BLOCK_D0, Plan.BLOCK_D1, {
		"S": front_layers,
		"W": [[0.0, PANEL_DEEP, [[ls.x, ls.y, l4, by1, false], [p0, p1, py0, pyc, true]]],
			[PANEL_DEEP, PANEL_DEEP + 3.0, pslots],
			[PANEL_DEEP + 3.0, hb - Plan.LIFT_BACK, [[ls.x, ls.y, l4, by1, false]]]],
		"E": [[0.0, Plan.CHANNEL_DEEP, [[ec - cw, ec + cw, l4 + 10.0, by1, false]]]],
	}, true, false)
	_edges(-hb, hb, Plan.WING_D0, Plan.BLOCK_D1, l4, by1)
	# west panel: runs in the three slots (the middle one lit), east channel runs (one lit group)
	var fw := _frame("W", -hb, hb, Plan.BLOCK_D0, Plan.BLOCK_D1)
	# lighter stone strips framing the lift slot's edges (as on the blade)
	_piece(fw, ls.x - 0.45, ls.x, -0.08, 0.2, l4 + Plan.LIFT_SURROUND_H, by1, Callable(self, "edge_col"))
	_piece(fw, ls.y, ls.y + 0.45, -0.08, 0.2, l4 + Plan.LIFT_SURROUND_H, by1, Callable(self, "edge_col"))
	for i in PANEL_SLOTS.size():
		var lit: Array = [[sy0 + 26.0 * (1.0 if i == 1 else 0.0), 12.0]] if i == 1 else []
		channel_runs(fw, float(PANEL_SLOTS[i]), PANEL_DEEP + 3.0, SLOT_W, sy0, sy1, lit)
	var fe := _frame("E", -hb, hb, Plan.BLOCK_D0, Plan.BLOCK_D1)
	channel_runs(fe, ec, Plan.CHANNEL_DEEP, Plan.CHANNEL_W, l4 + 10.0, by1 - 4.0, [[l4 + 58.0, 11.0]])
	# back: four pilasters on the podium's lines
	var fn := _frame("N", -hb, hb, Plan.BLOCK_D0, Plan.BLOCK_D1)
	for t in Plan.BUTTRESS_T:
		var tt: float = t
		_piece(fn, tt - Plan.BUTTRESS_W * 0.5, tt + Plan.BUTTRESS_W * 0.5, -Plan.PILASTER_OUT, 0.5, l4, by1 - PARAPET_H, Callable(self, "pier_col").bind(Kit.N_NORTH))
	# ---- the WINGS
	for s in [-1.0, 1.0]:
		_wing(s, l4, by1)
	# ---- the NECK
	_mass(-hn, hn, by1, l6, Plan.BLOCK_D0, Plan.BLADE_D1, {
		"S": [[0.0, Plan.GLASS_COL_DEEP, [[-gw, gw, by1, l6, false]]]],
		"W": [[0.0, hn - Plan.LIFT_BACK, [[ls.x, ls.y, by1, l6, false]]]],
	}, false, false)
	for s in [-1.0, 1.0]:
		_corner(s * hn, Plan.BLOCK_D0, s, -1.0, by1, l6)
	# ---- the WEDGE ROOF and its standing seams
	var wy1 := Plan.back_roof_y1()
	prism(PackedVector3Array([Vector3(-hn, by1, -Plan.BLOCK_D1), Vector3(-hn, by1, -Plan.BLADE_D1),
		Vector3(-hn, wy1, -Plan.BLADE_D1)]), Vector3(2.0 * hn, 0, 0), Callable(self, "wedge_col"))
	# fix round 1 (pass-5 gate, SIDE FACES): a lighter COPING line along the wedge's sloped edge on
	# both end faces: from the canyon's side poses the wedge's profile reads as one drawn line over a
	# face that darkens toward its foot, not one flat dark plane
	for s in [-1.0, 1.0]:
		var xf: float = s * (hn + 0.1)
		var cn := Vector3(s, 0, 0)
		var ta := Vector3(xf, by1, -Plan.BLOCK_D1)
		var tb := Vector3(xf, wy1, -Plan.BLADE_D1)
		var dn := Vector3(0, -1.6, 0)
		b.view_origin = (ta + tb) * 0.5 + cn * 1000.0
		if s < 0.0:
			b.quad(ta + dn, tb + dn, tb, ta, Callable(self, "edge_col"), cn)
		else:
			b.quad(tb + dn, ta + dn, ta, tb, Callable(self, "edge_col"), cn)
	var sl := Vector2(Plan.BLADE_D1 - Plan.BLOCK_D1, wy1 - by1)
	var nrm := Vector2(-sl.y, sl.x).normalized()   # (d, y) normal of the slope, pointing up
	if nrm.y < 0.0:
		nrm = -nrm
	var x := -hn + SEAM_STEP * 0.5
	while x < hn - 1.0:
		var a := Vector2(Plan.BLOCK_D1, by1)
		var c := Vector2(Plan.BLADE_D1, wy1)
		var up := nrm * SEAM_H
		prism(PackedVector3Array([Vector3(x - SEAM_W * 0.5, a.y, -a.x), Vector3(x - SEAM_W * 0.5, c.y, -c.x),
			Vector3(x - SEAM_W * 0.5, c.y + up.y, -(c.x + up.x)), Vector3(x - SEAM_W * 0.5, a.y + up.y, -(a.x + up.x))]),
			Vector3(SEAM_W, 0, 0), Callable(self, "seam_col"))
		x += SEAM_STEP
	# ---- the side strips: lean-to roofs falling outward to the parapet
	for s in [-1.0, 1.0]:
		var xi: float = s * hn
		var xo: float = s * (hb - PARAPET_T)
		var base := PackedVector3Array([Vector3(xi, by1, -Plan.BLADE_D1), Vector3(xo, by1, -Plan.BLADE_D1),
			Vector3(xo, by1 + 1.5, -Plan.BLADE_D1), Vector3(xi, by1 + LEAN_RISE, -Plan.BLADE_D1)])
		prism(base, Vector3(0, 0, -(Plan.BLOCK_D1 - PARAPET_T - Plan.BLADE_D1)), Callable(self, "roof_col"))
		# parapet along the outer edge (from the wing's back to the back corner) and the back edge
		box(minf(s * hb, xo), maxf(s * hb, xo), by1, by1 + PARAPET_H, Plan.BLOCK_D0, Plan.BLOCK_D1, Callable(self, "pier_col").bind(Vector3(s, 0, 0)), true, false)
	box(-hb, hb, by1, by1 + PARAPET_H, Plan.BLOCK_D1 - PARAPET_T, Plan.BLOCK_D1, Callable(self, "pier_col").bind(Kit.N_NORTH), true, false)
	# ---- the WEST GALLERY at L4 (lift stop 2)
	var gr: Array = Plan.gallery_rects()
	_landing(gr[0], l4, true)
	_landing(gr[1], l4, false)


## One wing (s = -1 local west, +1 local east): the arcade on its front, the channel above it,
## the parapet and a skylight on its flat top.
func _wing(s: float, l4: float, by1: float) -> void:
	var xa: float = s * Plan.WING_X0
	var xb: float = s * Plan.HALF_BLOCK
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var d0 := Plan.WING_D0
	var d1 := Plan.BLOCK_D0 + 0.5
	var cw := Plan.CHANNEL_W * 0.5
	var tc := s * WING_CH
	var ch_y0 := l4 + ARC_H + 14.0
	var ch_y1 := by1 - 8.0
	var arcs: Array = []
	for t in ARC_T:
		var ta: float = s * float(t)
		arcs.append([ta - ARC_W * 0.5, ta + ARC_W * 0.5, l4, l4 + ARC_H, true])
	var l0: Array = arcs.duplicate()
	l0.append([tc - cw, tc + cw, ch_y0, ch_y1, false])
	_mass(x0, x1, l4, by1, d0, d1, {
		"S": [[0.0, ARC_DEEP, l0], [ARC_DEEP, Plan.CHANNEL_DEEP, [[tc - cw, tc + cw, ch_y0, ch_y1, false]]]],
	}, true, false)
	_corner(xa, d0, -s, -1.0, l4, by1)
	_corner(xb, d0, s, -1.0, l4, by1)
	var fs := _frame("S", x0, x1, d0, d1)
	channel_runs(fs, tc, Plan.CHANNEL_DEEP, Plan.CHANNEL_W, ch_y0, ch_y1, [])
	for a in arcs:
		_arcade(fs, float(a[0]), float(a[1]), l4, l4 + ARC_H)
	# parapet round the top (front, outer side, court side), a low pitched skylight on it
	var psh := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	box(x0, x1, by1, by1 + PARAPET_H, d0, d0 + PARAPET_T, psh, true, false)
	box(x0, x0 + PARAPET_T, by1, by1 + PARAPET_H, d0, Plan.BLOCK_D0, psh, true, false)
	box(x1 - PARAPET_T, x1, by1, by1 + PARAPET_H, d0, Plan.BLOCK_D0, psh, true, false)
	var sc := (x0 + x1) * 0.5
	prism(PackedVector3Array([Vector3(sc - 9.0, by1, -(d0 + 3.0)), Vector3(sc - 9.0, by1, -(Plan.BLOCK_D0 - 1.0)),
		Vector3(sc - 9.0, by1 + 3.5, -((d0 + Plan.BLOCK_D0) * 0.5 + 1.0))]), Vector3(18.0, 0, 0), Callable(self, "roof_col"))


## One lit arcade opening t0..t1 (on the front frame fs), y0 .. crown: warm glass at its back
## (brighter low, dimmer under the round head), the head a warm half disc, and a painted falloff
## on its two reveals and on the stone under its sill.
func _arcade(fs: Dictionary, t0: float, t1: float, y0: float, yc: float) -> void:
	var r := (t1 - t0) * 0.5
	var tc := (t0 + t1) * 0.5
	var ys := yc - r
	var o := ARC_DEEP - 0.04
	var n: Vector3 = fs["n"]
	b.view_origin = _fp(fs, tc, o, (y0 + ys) * 0.5) + n * 1000.0
	b.window(_fp(fs, t0, o, y0), _fp(fs, t1, o, y0), _fp(fs, t1, o, ys), _fp(fs, t0, o, ys), {
		"color": Plan.LIT, "cols": 2, "rows": 3, "bar": 0.04, "intensity": 0.95,
		"bottom_boost": 0.45, "top_dim": 0.75, "mullion": 0.18, "fog": 0.0})
	var fan := PackedVector3Array([_fp(fs, tc, o, ys)])
	for k in ARC_SEGS + 1:
		var a := PI * float(k) / ARC_SEGS
		fan.append(_fp(fs, tc + r * cos(a), o, ys + r * sin(a)))
	var head := Plan.LIT.lerp(Plan.DEEP, 0.72)
	for k in ARC_SEGS:
		b.tri(fan[0], fan[k + 1], fan[k + 2], head, n)
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.55)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var tw: Vector3 = fs["t"]
	for sd in [-1.0, 1.0]:
		var t: float = tc + sd * (r - 0.03)
		var ba := _fp(fs, t, ARC_DEEP, y0)
		var bb := _fp(fs, t, ARC_DEEP, ys)
		var fa := _fp(fs, t, 0.0, y0)
		var fb := _fp(fs, t, 0.0, ys)
		b.view_origin = (ba + bb) * 0.5 - tw * sd * 100.0
		b.overlay_poly(PackedVector3Array([ba, bb, fb, fa]), [warm, warm, clear, clear], 1.0, 0.0)


## The wedge: its slope as roof_col; its two triangular END faces darken toward their foot (deep
## low, lighter high) so the side poses read a gradient, not one flat plane (fix round 1).
func wedge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.x) < 0.5:
		return roof_col(p, n)
	var t := clampf((p.y - Plan.base_y1()) / (Plan.back_roof_y1() - Plan.base_y1()), 0.0, 1.0)
	return wall_col(p, n).lerp(Plan.DEEP, lerpf(0.4, 0.0, t))


## The wedge roof's ribs: a step lighter than the roof, their top edge lighter still.
func seam_col(p: Vector3, n: Vector3) -> Color:
	var c := roof_col(p, n)
	return c.lerp(Plan.EDGE, 0.34 if n.y > 0.2 else 0.16)
