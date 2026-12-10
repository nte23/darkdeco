extends "res://opera/part.gd"
## THE ORPHEON, part "front" (seams and contents: opera/plan.gd PARTS): the add-ons at L4 on the
## street face. Shared helpers, colours and the painted light sources are in opera/part.gd.
##
## Pass 3, THE RICH DOOR, THE LANDING AND THE NAME:
##   - the CARRIAGE TERRACE (48 x 12) with its two arms to the arch's outer jambs, on two quadrant
##     consoles; floor grids lit by the open doors and the two door lamps; a dark runner on the axis
##     from THE PROMENADE's opening to the doors; the car bay's dark outline (Plan.car_bay());
##     the west end filled by a programme pillar and a stone bench (no bare deck).
##   - RAILINGS on every open edge, derived from the walkable outline (nav.gd blocks the same runs):
##     the terrace's south edge with the 14 m opening for THE PROMENADE, its two short ends, the
##     arms' south edges and their ends at the front pylons (joined to the pylon's face).
##   - THE MARQUEE across the arch's foot, its ends resting on the two portals' inner jambs and two
##     pairs of tie rods up into the outer reveal: ORPHEON (9 m) and one dot line under it; a lit
##     soffit (the doors light it) with a lit front edge.
##   - THE DOOR SCREEN in the arch's foot under the marquee: dark bronze, seven doors 6 x 12; the
##     middle three stand open (the lit lobby), the outer four shut (dark leaves, a lit seam).
##   - THE DOOR LAMPS: a pair of 9 m lamp standards either side of the walk on the terrace's inner
##     edge, under the marquee's front edge; small halos.
##   - THE TWO PORTALS: EAST the lift's door at L4 (a lit surround round the slot's mouth, a call
##     lamp, a LIFT plate 1 m); WEST the BOX OFFICE (a lit window over a counter, a plate 0.9 m).
##   - the figures' painted floor shadows (the figures: opera/actors/entry_people.gd, FIGURES here).

## The figures on the porch and the terrace: [x, d, yaw (rad, 0 = facing south / the canyon)].
## Never behind glass: all stand in front of the door screen (d < -46.2).
const FIGURES := [
	[-1.2, -48.4, PI],          # walking in through the middle door
	[4.6, -50.5, 1.9],          # two talking on the porch, east of the runner
	[6.2, -51.6, -1.25],
	[-11.6, -61.6, 0.35],       # at the west door lamp, looking out over the canyon
	[3.75, -47.0, -0.45, 3.2],    # pass 5, lore: the DOORMAN on the post beside the middle door (scale: 1.8 m
]                               # against the 4.4 m leaves); fix round 1: turned three-quarters toward the
                                # middle door, his key from that door (4th value: the key's x), so its
                                # light draws a rim down his west shoulder and coat


func _part() -> void:
	_terrace()
	_rails()
	_marquee()
	_door_screen()
	_portals()
	_furniture()
	_shadows()


# ---- the terrace, its arms and consoles, floor painting -------------------------------------

func _terrace() -> void:
	var y4 := Plan.door_y()
	var h := Plan.HALF
	var th := Plan.TERRACE_HALF
	var d_out := -h - Plan.TERRACE_OUT
	var pc := Callable(self, "pier_col")
	var ax := Plan.arm_x1()
	var arm := -h - Plan.ARM_OUT
	box(-th, th, y4 - Plan.TERRACE_SLAB, y4, d_out, -h, pc, false, true)
	_floor_grid(-th, th, d_out, -h, y4, 24, 6)
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * th, sx * ax)
		var xb: float = maxf(sx * th, sx * ax)
		box(xa, xb, y4 - Plan.TERRACE_SLAB, y4, arm, -h, pc, false, true)
		_floor_grid(xa, xb, arm, -h, y4, 8, 2)
	# the two giant QUADRANT CONSOLES under the terrace (a quarter ellipse: the arch's curve)
	var bw := Plan.BRACKET_W * 0.5
	var yt := y4 - Plan.TERRACE_SLAB
	var back := -Plan.PODIUM_CORE
	var cl := Callable(self, "low_col")
	for sx in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(back, yt)])
		var n := 10
		for i in n + 1:
			var a := PI * 0.5 * float(i) / n
			pts.append(Vector2(back - Plan.CONSOLE_OUT * cos(a), yt - Plan.CONSOLE_H * sin(a)))
		pts.remove_at(pts.size() - 1)
		pts.append(Vector2(back, yt - Plan.CONSOLE_H))
		b.prism_x(pts, sx * Plan.BRACKET_X - bw, sx * Plan.BRACKET_X + bw, cl)
	# the runner: a darker strip on the axis from the terrace's edge (THE PROMENADE) to the doors
	var ry := y4 + Plan.PORCH_LIFT + 0.03
	var rz0 := -d_out
	var rz1 := -(Plan.GLASS_D - Plan.SCREEN_T)
	var rcol := Callable(self, "runner_col")
	var steps := 14
	for i in steps:
		var za := lerpf(rz0, rz1, float(i) / steps)
		var zb := lerpf(rz0, rz1, float(i + 1) / steps)
		b.quad(Vector3(-2.4, ry, za), Vector3(2.4, ry, za), Vector3(2.4, ry, zb), Vector3(-2.4, ry, zb), rcol, Vector3.UP)
	# the car bay: a dark outline on the floor (never red), nothing else in it
	var cb := Plan.car_bay()
	var lw := 0.3
	var oy := y4 + 0.03
	var mk := Callable(self, "mark_col")
	_flat(cb.position.x, cb.end.x, cb.position.y, cb.position.y + lw, oy, mk)
	_flat(cb.position.x, cb.end.x, cb.end.y - lw, cb.end.y, oy, mk)
	_flat(cb.position.x, cb.position.x + lw, cb.position.y, cb.end.y, oy, mk)
	_flat(cb.end.x - lw, cb.end.x, cb.position.y, cb.end.y, oy, mk)


## A flat quad on the floor x0..x1, d0..d1 at y (normal up).
func _flat(x0: float, x1: float, d0: float, d1: float, y: float, sh) -> void:
	b.quad(Vector3(x0, y, -d0), Vector3(x1, y, -d0), Vector3(x1, y, -d1), Vector3(x0, y, -d1), sh, Vector3.UP)


# ---- railings: the walkable outline's open edges ---------------------------------------------

## The rail runs (x0, d0, x1, d1), centred 0.15 m inside the edge; nav.gd blocks the same runs.
static func rail_runs() -> Array:
	var h := Plan.HALF
	var th := Plan.TERRACE_HALF - 0.15
	var de := -h - Plan.TERRACE_OUT + 0.15
	var da := -h - Plan.ARM_OUT + 0.15
	var ax := Plan.arm_x1() - 0.15
	var ph := Plan.PROMENADE_HALF - 0.15
	var dp := -h - Plan.PROUD       # the front pylons' south face: the arms' rails end on it
	return [
		[-th, de, -ph, de], [ph, de, th, de],        # the terrace's south edge, the 14 m opening
		[-th, de, -th, da], [th, de, th, da],        # its two short ends
		[-ax, da, -th, da], [th, da, ax, da],        # the arms' south edges
		[-ax, da, -ax, dp], [ax, da, ax, dp],        # the arms' ends, on the front pylons
	]


func _rails() -> void:
	var y4 := Plan.door_y()
	for r in rail_runs():
		_rail(float(r[0]), float(r[1]), float(r[2]), float(r[3]), y4)


# ---- the marquee, the name, the dot line ---------------------------------------------------

func _marquee() -> void:
	var y4 := Plan.door_y()
	var h := Plan.HALF
	var mh := Plan.MARQUEE_HALF
	var m0 := Plan.marquee_y0()
	var m1 := Plan.marquee_y1()
	var md := -h - Plan.MARQUEE_OUT
	var pc := Callable(self, "pier_col")
	box(-mh, mh, m0, m1, md, Plan.GLASS_D - 0.2, pc, true, false)
	# the soffit: a dark ceiling (lit a little by the open doors below it) with COFFERS (fix round
	# after the public-face gate, as press/: it read as a plain flat ceiling): lit squares between
	# dark ribs, hottest over the open doors, fading toward the marquee's ends
	# pass 5 fix round 1 (judge: from the door the soffit read as a lit GRID of ~28 warm squares):
	# the coffers are DARK sunken squares, a step darker than the ribs; the only light on the
	# soffit is one soft warm WASH straight over each open door, gone within ~3-4 m (soffit_col).
	# The ribs' grid is fine (1.5 x 1.5 m) only where a wash reaches, coarse elsewhere.
	var sc := Callable(self, "soffit_col")
	var nx := 22
	var nd := 5
	var reach_x := Plan.door_x(1) + Plan.DOOR_W * 0.5 + SOFFIT_WASH_X + 0.5
	var d_scr := Plan.GLASS_D - 0.2
	for i in nx:
		for j in nd:
			var xa := lerpf(-mh, mh, float(i) / nx)
			var xb := lerpf(-mh, mh, float(i + 1) / nx)
			var da := lerpf(md, d_scr, float(j) / nd)
			var db := lerpf(md, d_scr, float(j + 1) / nd)
			var sub := 2 if (minf(absf(xa), absf(xb)) < reach_x and db > d_scr - SOFFIT_WASH_D - 3.0) else 1
			for si in sub:
				for sj in sub:
					var xa2 := lerpf(xa, xb, float(si) / sub)
					var xb2 := lerpf(xa, xb, float(si + 1) / sub)
					var za := -lerpf(da, db, float(sj) / sub)
					var zb := -lerpf(da, db, float(sj + 1) / sub)
					b.quad(Vector3(xa2, m0, za), Vector3(xb2, m0, za), Vector3(xb2, m0, zb), Vector3(xa2, m0, zb), sc, Vector3.DOWN)
			var cx := (xa + xb) * 0.5
			var cz := -(da + db) * 0.5
			var hs := Plan.COFFER * 0.5
			b.quad(Vector3(cx - hs, m0 - 0.04, cz - hs), Vector3(cx + hs, m0 - 0.04, cz - hs), Vector3(cx + hs, m0 - 0.04, cz + hs),
				Vector3(cx - hs, m0 - 0.04, cz + hs), Callable(self, "coffer_col"), Vector3.DOWN)
	# its lit underside edge (the front 1.6 m)
	var uy := m0 - 0.05
	b.quad(Vector3(-mh, uy, -md), Vector3(mh, uy, -md), Vector3(mh, uy, -md - 1.6), Vector3(-mh, uy, -md - 1.6),
		Plan.LIT, Vector3.DOWN)
	# a stepped top fascia set back on the marquee, and ONE thin lit rim: along that step's face
	# over the name and down both ends of the front face (the lit underside edge closes it below):
	# painted light, no letters
	box(-mh + 1.2, mh - 1.2, m1, m1 + 1.4, md + 0.9, Plan.GLASS_D - 0.2, pc, true, false)
	var rz := -md + 0.06
	var rw := 0.28
	var tz := -(md + 0.9) + 0.05
	b.quad(Vector3(-mh + 1.2, m1 + 0.55, tz), Vector3(mh - 1.2, m1 + 0.55, tz), Vector3(mh - 1.2, m1 + 0.55 + rw, tz),
		Vector3(-mh + 1.2, m1 + 0.55 + rw, tz), Plan.LIT, Vector3(0, 0, 1))
	for sx in [-1.0, 1.0]:
		var ex: float = sx * (mh - 0.3)
		var ix: float = sx * (mh - 0.3 - rw)
		b.quad(Vector3(minf(ex, ix), m0 + 0.3, rz), Vector3(maxf(ex, ix), m0 + 0.3, rz), Vector3(maxf(ex, ix), m1 - 0.3, rz),
			Vector3(minf(ex, ix), m1 - 0.3, rz), Plan.LIT, Vector3(0, 0, 1))
	# THE NAME, once, large (9 m), and ONE dot line under it
	var fz := -md + 0.05
	Letters.emit(b, Plan.SIGN, Vector3(0, m0 + Plan.LETTER_Y, fz), Vector3(0, 0, 1), Plan.LETTER_H, Plan.LIT_HOT,
		{"depth": 0.35, "side": Plan.LIT})
	Letters.dots(b, Plan.DOTS, Vector3(0, m0 + 1.0, fz + 0.02), Vector3(0, 0, 1), Plan.DOT_PITCH, Plan.LIT,
		{"align": "center"})
	# two pairs of TIE RODS from the marquee's top edge up into the outer reveal's inner side: it is
	# visibly carried (its ends also rest on the two portals' inner jambs)
	var rc := Callable(self, "rod_col")
	var anchor_x := Plan.ring_half(0) - 0.1
	for sx in [-1.0, 1.0]:
		var top := Vector3(sx * anchor_x, m1 + 30.0, h - 1.5)
		for x in [21.0, 30.0]:
			b.beam(Vector3(sx * x, m1 - 0.3, -md - 0.6), top, 0.32, 0.32, rc)
		box(minf(sx * (anchor_x - 1.2), sx * anchor_x), maxf(sx * (anchor_x - 1.2), sx * anchor_x),
			m1 + 28.5, m1 + 31.5, -h + 0.2, -h + 2.8, rc)


# ---- the door screen ----------------------------------------------------------------------

func _door_screen() -> void:
	var y4 := Plan.door_y()
	var sh := Plan.door_screen_half()
	var d1 := Plan.GLASS_D - 0.1
	var d0 := Plan.GLASS_D - Plan.SCREEN_T
	var top := Plan.marquee_y0()
	var dh := y4 + Plan.DOOR_H
	var hw := Plan.DOOR_W * 0.5
	var bc := Callable(self, "screen_col")
	# posts and the two end blocks
	var edges: Array = [-sh]
	for k in range(-3, 4):
		edges.append(Plan.door_x(k) - hw)
		edges.append(Plan.door_x(k) + hw)
	edges.append(sh)
	# pass 5 fix round 1: the posts beside the open doors take the doors' light on their FRONT
	# face (screen_col: JAMB_REACH across, gone ~5 m over the leaves): those posts are cut finer
	# (columns across, rows at the leaves' height) so the falloff shows; the rest stay coarse
	var keep_cuts: Array = cuts.duplicate()
	var fine: Array = cuts.duplicate()
	for t in [2.4, Plan.LEAF_H, Plan.LEAF_H + 2.5, Plan.FAN_FROM]:
		fine.append(y4 + t)
	fine.sort()
	var open_edges: Array = []
	for k in Plan.DOORS_OPEN:
		open_edges.append(Plan.door_x(k) - hw)
		open_edges.append(Plan.door_x(k) + hw)
	for i in range(0, edges.size(), 2):
		var xa: float = edges[i]
		var xb: float = edges[i + 1]
		var near := false
		for e in open_edges:
			if absf(float(e) - xa) < 0.01 or absf(float(e) - xb) < 0.01:
				near = true
		if near:
			cuts = fine
			box(xa, xb, y4, top, d0, d1, bc, true, true, 4)
			cuts = keep_cuts
		else:
			box(xa, xb, y4, top, d0, d1, bc)
	# the head band over the doors (over the three open doors it starts higher: their fan
	# transoms rise into it)
	var ft := y4 + Plan.FAN_TOP
	for k in range(-3, 4):
		var hb0: float = ft if k in Plan.DOORS_OPEN else dh
		box(Plan.door_x(k) - hw, Plan.door_x(k) + hw, hb0, top, d0, d1, bc, false, true)
	# the doors
	var lz := -(Plan.GLASS_D - 0.3)          # the lit lobby behind the open doors
	var sz := -(d0 + 0.5)                     # the shut leaves, 0.5 m inside the screen's face
	for k in range(-3, 4):
		var x := Plan.door_x(k)
		if k in Plan.DOORS_OPEN:
			var lh := y4 + Plan.LEAF_H
			var ys: Array = [y4, y4 + 1.5, lh, lh + Plan.LEAF_TRANSOM, y4 + Plan.FAN_FROM, ft]
			for j in ys.size() - 1:
				b.quad(Vector3(x - hw, ys[j], lz), Vector3(x + hw, ys[j], lz), Vector3(x + hw, ys[j + 1], lz),
					Vector3(x - hw, ys[j + 1], lz), Callable(self, "lobby_col"), Vector3(0, 0, 1))
			_open_door(x, y4, ft, lz)
		else:
			b.quad(Vector3(x - hw, y4, sz), Vector3(x + hw, y4, sz), Vector3(x + hw, dh, sz), Vector3(x - hw, dh, sz),
				Callable(self, "leaf_col"), Vector3(0, 0, 1))
			# pass 5: two shut LEAVES 4.4 m tall (the old 12 m leaves read four figures tall): the lit
			# seam between them only to the leaves' top, a bronze transom bar, push rails at 1.05 m;
			# above the transom the panel is dark glass
			var lh := y4 + Plan.LEAF_H
			var s := 0.09
			b.quad(Vector3(x - s, y4 + 0.15, sz + 0.02), Vector3(x + s, y4 + 0.15, sz + 0.02), Vector3(x + s, lh - 0.1, sz + 0.02),
				Vector3(x - s, lh - 0.1, sz + 0.02), Plan.LIT_LOW, Vector3(0, 0, 1))
			box(x - hw, x + hw, lh, lh + Plan.LEAF_TRANSOM, -sz - 0.25, -sz, bc)
			for sx in [-1.0, 1.0]:
				box(x + sx * 0.45 - (0.9 if sx < 0.0 else 0.0), x + sx * 0.45 + (0.9 if sx > 0.0 else 0.0),
					y4 + Plan.PUSH_Y - 0.05, y4 + Plan.PUSH_Y + 0.05, -sz - 0.12, -sz, bc)


## One open door's bronze (fix round after the public-face gate: the open doors read as blank light
## boxes): a slim frame, a centre mullion so it reads as two leaves, a push rail, a transom, and
## over it THE DOOR'S ONE MOTIF, a lit SUNBURST FAN: dark rays from a hot half hub out to the frame.
func _open_door(x: float, y4: float, ft: float, lz: float) -> void:
	var bc := Callable(self, "screen_col")
	var hw := Plan.DOOR_W * 0.5
	var f := 0.35
	var z0 := -lz - 0.45
	var z1 := -lz - 0.05
	var t0 := y4 + Plan.FAN_FROM - 0.5
	var t1 := y4 + Plan.FAN_FROM
	box(x - hw, x - hw + f, y4, ft, z0, z1, bc)
	box(x + hw - f, x + hw, y4, ft, z0, z1, bc)
	# pass 5, DOOR SCALE: two LEAVES 4.4 m tall (centre mullion), a push rail across each at 1.05 m,
	# a heavy bronze transom bar over them; above it a glass column with two slim bars up to the
	# fan's transom (the giant part is the portal, not the leaves)
	var lh := y4 + Plan.LEAF_H
	box(x - 0.17, x + 0.17, y4, lh, z0, z1, bc)
	for sx in [-1.0, 1.0]:
		var pa: float = x + sx * 0.6
		var pb: float = x + sx * (hw - f - 0.5)
		box(minf(pa, pb), maxf(pa, pb), y4 + Plan.PUSH_Y - 0.06, y4 + Plan.PUSH_Y + 0.06, z0 - 0.15, z1, bc)
	box(x - hw, x + hw, lh, lh + Plan.LEAF_TRANSOM, z0 - 0.1, z1, bc)
	for sx in [-1.0, 1.0]:
		var bx: float = x + sx * (hw - f) / 3.0
		box(bx - 0.08, bx + 0.08, lh + Plan.LEAF_TRANSOM, t0, z0, z1, bc)
	box(x - hw, x + hw, t0, t1, z0, z1, bc)
	# the fan: in the transom x +-(hw - f), t1 .. ft
	var z := lz + 0.12
	var n := Vector3(0, 0, 1)
	var hi := hw - f
	var hh := ft - t1
	var hub := 1.15
	b.view_origin = Vector3(x, y4 + 6.0, lz + 1000.0)
	var disc := PackedVector3Array()
	var ring := PackedVector3Array()
	var segs := 12
	for i in segs + 1:
		var a := PI * float(i) / segs
		disc.append(Vector3(x + hub * cos(a), t1 + hub * sin(a), z + 0.02))
	b.poly(disc, Plan.LIT_HOT, n)
	for i in segs:
		var a0 := PI * float(i) / segs
		var a1 := PI * float(i + 1) / segs
		var r0 := hub
		var r1 := hub + 0.22
		b.quad(Vector3(x + r0 * cos(a0), t1 + r0 * sin(a0), z + 0.03), Vector3(x + r1 * cos(a0), t1 + r1 * sin(a0), z + 0.03),
			Vector3(x + r1 * cos(a1), t1 + r1 * sin(a1), z + 0.03), Vector3(x + r0 * cos(a1), t1 + r0 * sin(a1), z + 0.03), bc, n)
	for i in range(1, Plan.FAN_RAYS + 1):
		var a := PI * float(i) / (Plan.FAN_RAYS + 1)
		var dv := Vector2(cos(a), sin(a))
		var tt := hh / dv.y
		if absf(dv.x) > 1e-4:
			tt = minf(tt, hi / absf(dv.x))
		var p0 := Vector2(x, t1) + dv * (hub + 0.15)
		var p1 := Vector2(x, t1) + dv * tt
		var sd := Vector2(-dv.y, dv.x) * 0.09
		b.quad(Vector3(p0.x - sd.x, p0.y - sd.y, z), Vector3(p0.x + sd.x, p0.y + sd.y, z), Vector3(p1.x + sd.x, p1.y + sd.y, z),
			Vector3(p1.x - sd.x, p1.y - sd.y, z), bc, n)


# ---- the two portals: the lift's door (east) and the box office (west) ----------------------

func _portals() -> void:
	var y4 := Plan.door_y()
	var h := Plan.HALF
	var lx0 := Plan.LIFT_X - Plan.LIFT_HW
	var lx1 := Plan.LIFT_X + Plan.LIFT_HW
	var pj := Plan.PORTAL_JAMB
	var pt := Plan.portal_top_y()
	var lin := pt - 4.0
	var pd1 := -h + Plan.LIFT_DEPTH
	var rc := Callable(self, "recess_col")
	var pc := Callable(self, "pier_col")
	for sx in [-1.0, 1.0]:
		var ia: float = minf(sx * lx0, sx * lx1)
		var ib: float = maxf(sx * lx0, sx * lx1)
		var oa: float = minf(sx * (lx0 - pj), sx * (lx1 + pj))
		var ob: float = maxf(sx * (lx0 - pj), sx * (lx1 + pj))
		_pylon(oa, ia, y4, lin, -h, pd1 + Plan.PORTAL_BACK)
		_pylon(ib, ob, y4, lin, -h, pd1 + Plan.PORTAL_BACK)
		box(oa, ob, lin, pt, -h, pd1 + Plan.PORTAL_BACK, pc)
		box(ia, ib, y4, lin, pd1, pd1 + Plan.PORTAL_BACK, rc)
	# EAST: the lift's door at L4. A lit surround (a slim warm frame on the portal's face round
	# the slot's mouth, its glow on the jambs), a call lamp, the LIFT plate on the lintel. The slot,
	# the cab and the gates are the shared lift module's (pass 4).
	var z := h + Plan.PROUD * 0.0 + EDGE_O + 0.06    # in front of the jambs' edge strips
	var fw := 0.6
	var lit := Plan.LIT_HOT
	b.quad(Vector3(lx0 - fw, y4, z), Vector3(lx0, y4, z), Vector3(lx0, lin, z), Vector3(lx0 - fw, lin, z), lit, Vector3(0, 0, 1))
	b.quad(Vector3(lx1, y4, z), Vector3(lx1 + fw, y4, z), Vector3(lx1 + fw, lin, z), Vector3(lx1, lin, z), lit, Vector3(0, 0, 1))
	b.quad(Vector3(lx0 - fw, lin - fw, z), Vector3(lx1 + fw, lin - fw, z), Vector3(lx1 + fw, lin, z), Vector3(lx0 - fw, lin, z), lit, Vector3(0, 0, 1))
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.6)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oz := z + 0.02
	b.view_origin = Vector3(Plan.LIFT_X, y4 + 10.0, h + 1000.0)
	for s in [-1.0, 1.0]:
		var e: float = lx0 - fw if s < 0.0 else lx1 + fw
		var o: float = e + s * (pj - fw)
		b.overlay_poly(PackedVector3Array([Vector3(e, y4, oz), Vector3(o, y4, oz), Vector3(o, lin, oz), Vector3(e, lin, oz)]),
			[warm, clear, clear, warm], 1.0, 0.0)
	b.overlay_poly(PackedVector3Array([Vector3(lx0 - fw, lin, oz), Vector3(lx1 + fw, lin, oz), Vector3(lx1 + pj, pt, oz), Vector3(lx0 - pj, pt, oz)]),
		[warm, warm, clear, clear], 1.0, 0.0)
	# pass 5 fix round 1 (door scale): the lift's GATE at L4, two shut bronze leaves 4.4 m tall with
	# a lit seam and push rails, a transom bar over them, just inside the slot's mouth: the giant
	# part is the lit portal round it (the shared lift module's cab and gates replace it later)
	var gd0 := -h + 0.55          # the gate's front face (d)
	var gd1 := -h + 0.75
	var lh := y4 + Plan.LEAF_H
	var bc := Callable(self, "screen_col")
	box(lx0, lx1, y4, lh, gd0, gd1, bc)
	box(lx0, lx1, lh, lh + Plan.LEAF_TRANSOM, gd0 - 0.1, gd1 + 0.1, bc)
	var gz := -gd0 + 0.02
	b.quad(Vector3(Plan.LIFT_X - 0.08, y4 + 0.15, gz), Vector3(Plan.LIFT_X + 0.08, y4 + 0.15, gz),
		Vector3(Plan.LIFT_X + 0.08, lh - 0.1, gz), Vector3(Plan.LIFT_X - 0.08, lh - 0.1, gz), Plan.LIT_LOW, Vector3(0, 0, 1))
	for sx in [-1.0, 1.0]:
		var pa: float = Plan.LIFT_X + sx * 0.5
		var pb: float = Plan.LIFT_X + sx * (Plan.LIFT_HW - 0.6)
		box(minf(pa, pb), maxf(pa, pb), y4 + Plan.PUSH_Y - 0.05, y4 + Plan.PUSH_Y + 0.05, gd0 - 0.12, gd0, bc)
	# the call lamp on the east jamb
	var cx := lx1 + pj * 0.5
	b.quad(Vector3(cx - 0.3, y4 + 1.3, z + 0.03), Vector3(cx + 0.3, y4 + 1.3, z + 0.03), Vector3(cx + 0.3, y4 + 1.9, z + 0.03),
		Vector3(cx - 0.3, y4 + 1.9, z + 0.03), Plan.LIT_HOT, Vector3(0, 0, 1))
	_halo(Vector3(cx, y4 + 1.6, z + 0.2), 0.9, Plan.LIT, 0.45)
	Letters.emit(b, "LIFT", Vector3(Plan.LIFT_X, lin + 1.4, z + 0.02), Vector3(0, 0, 1), 1.0, Plan.LIT_HOT, {"depth": 0.1})
	# WEST: the BOX OFFICE in the twin niche: a lit window over a dark counter on the niche's back
	var nb := -pd1 + 0.04
	var wx := -Plan.LIFT_X
	b.view_origin = Vector3(wx, y4 + 2.0, nb + 1000.0)
	b.window(Vector3(wx - 2.4, y4 + 1.3, nb), Vector3(wx + 2.4, y4 + 1.3, nb), Vector3(wx + 2.4, y4 + 3.7, nb),
		Vector3(wx - 2.4, y4 + 3.7, nb), {"color": Plan.LIT, "cols": 2, "rows": 1, "bar": 0.04, "intensity": 1.0,
		"bottom_boost": 0.3, "top_dim": 0.25, "mullion": 0.25, "fog": 0.0})
	box(wx - 3.0, wx + 3.0, y4, y4 + 1.2, pd1, pd1 + 0.9, Callable(self, "rail_col"))
	Letters.emit(b, "BOX OFFICE", Vector3(wx, lin + 1.5, z + 0.02), Vector3(0, 0, 1), 0.9, Plan.LIT_HOT, {"depth": 0.1})
	# pass 5, LORE: the box office's easel on the west arm: a dark board on two legs, SOLD OUT /
	# TUTTO ESAURITO in small warm letters (0.36 / 0.22 m): first nights at the Orpheon sell out
	var ex: float = Plan.EASEL[0]
	var ed: float = Plan.EASEL[1]
	var rcol := Callable(self, "rail_col")
	for lx in [-0.55, 0.55]:
		box(ex + lx - 0.05, ex + lx + 0.05, y4, y4 + 2.1, ed - 0.05, ed + 0.05, rcol)
	box(ex - 0.06, ex + 0.06, y4, y4 + 1.9, ed + 0.05, ed + 0.6, rcol)
	box(ex - 0.72, ex + 0.72, y4 + 0.95, y4 + 2.05, ed - 0.12, ed - 0.04, Callable(self, "board_col"))
	var ez := -(ed - 0.12) + 0.01
	Letters.emit(b, "SOLD OUT", Vector3(ex, y4 + 1.55, ez), Vector3(0, 0, 1), 0.36, Plan.LIT, {"depth": 0.02})
	Letters.emit(b, "TUTTO ESAURITO", Vector3(ex, y4 + 1.15, ez), Vector3(0, 0, 1), 0.2, Plan.LIT_LOW, {"depth": 0.02})


# ---- the door lamps, the programme pillar, the bench ---------------------------------------

func _furniture() -> void:
	var y4 := Plan.door_y()
	for sx in [-1.0, 1.0]:
		_lamp(sx * Plan.DOOR_LAMP_X, Plan.DOOR_LAMP_D, y4, Plan.DOOR_LAMP_H)
	# the programme pillar on the west terrace: a stone drum, a lit poster band, a dark cap
	var pl: Array = Plan.PILLAR
	var px: float = pl[0]
	var pd: float = pl[1]
	var r: float = pl[2]
	var ph: float = pl[3]
	var segs := 12
	var ring := func(rr: float, y: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in segs + 1:
			var a := TAU * float(i) / segs
			out.append(Vector3(px + rr * cos(a), y, -pd + rr * sin(a)))
		return out
	var pc := Callable(self, "pier_col")
	var r0: PackedVector3Array = ring.call(r + 0.3, y4)
	var r1: PackedVector3Array = ring.call(r + 0.3, y4 + 0.8)
	var r2: PackedVector3Array = ring.call(r, y4 + 0.8)
	var r3: PackedVector3Array = ring.call(r, y4 + 2.4)
	var r4: PackedVector3Array = ring.call(r, y4 + 5.2)
	var r5: PackedVector3Array = ring.call(r, y4 + ph - 0.8)
	var r6: PackedVector3Array = ring.call(r + 0.35, y4 + ph - 0.8)
	var r7: PackedVector3Array = ring.call(r + 0.35, y4 + ph)
	b.loft(r1, r0, pc, false)
	b.poly(r1, Plan.DEEP, Vector3.UP)
	b.loft(r3, r2, pc, false)
	b.loft(r4, r3, Callable(self, "poster_col").bind(y4 + 2.4, y4 + 5.2), false)
	b.loft(r5, r4, pc, false)
	b.loft(r7, r6, Callable(self, "rail_col"), false)
	b.poly(r6, Plan.DEEP, Vector3.DOWN)
	b.poly(r7, Plan.DEEP, Vector3.UP)
	# the bench along the west end
	var bn: Array = Plan.BENCH
	box(float(bn[0]), float(bn[1]), y4, y4 + 0.5, float(bn[2]), float(bn[3]), pc)


## The figures' painted floor shadows: a soft dark streak from the feet, away from the doors (fix
## round: soft edges both sides, the dark only along its middle, so no hard-edged polygons).
func _shadows() -> void:
	var y := Plan.door_y() + Plan.PORCH_LIFT + 0.05
	var dark := Color(0.03, 0.04, 0.05, 0.5)
	var clear := Color(0.03, 0.04, 0.05, 0.0)
	b.view_origin = Vector3(0, y + 1000.0, 60.0)
	for f in FIGURES:
		var fx: float = f[0]
		var fd: float = f[1]
		var src := Vector2(clampf(fx, -9.0, 9.0), Plan.GLASS_D)
		var dir := (Vector2(fx, fd) - src).normalized()
		var side := Vector2(-dir.y, dir.x)
		var ln := 3.4
		var o := Vector2(fx, fd)
		var e := o + dir * ln
		var v := func(q: Vector2) -> Vector3:
			return Vector3(q.x, y, -q.y)
		for s in [-1.0, 1.0]:
			b.overlay_poly(PackedVector3Array([v.call(o - dir * 0.15), v.call(o + side * s * 0.45),
				v.call(e + side * s * 0.3), v.call(e + dir * 0.4)]), [dark, clear, clear, Color(0.03, 0.04, 0.05, 0.12)], 1.0, 0.0)


# ---- colours of this part -----------------------------------------------------------------

## The runner: a deep red-brown carpet; the middle door's pool lies on it too (pass 5 fix round 1:
## it read as a black wedge cut into the lit floor), warm at the threshold (~#6a3a28), dark within
## ~10 m, the same falloff as the porch's pools (part.gd porch_col).
const RUNNER_WARM := Color("#ff8b5d")
func runner_col(p: Vector3, n: Vector3) -> Color:
	var base := Light.lit(Color("#0d0f12"), p, n, _s(p), 0.75)
	var out := maxf((Plan.GLASS_D - Plan.SCREEN_T) - (-p.z), 0.0)
	var pool := pow(1.0 - smoothstep(0.0, 1.0, out / 10.0), 1.4)
	return Light.add(base, 0.15 * pool, RUNNER_WARM)


func mark_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Color("#1c272d"), p, n, _s(p), 0.9)


const SOFFIT_WASH_X := 2.0     ## the soffit's warm wash over an open door: gone this far past its jambs ...
const SOFFIT_WASH_D := 4.0     ## ... and this far out from the door screen
const JAMB_REACH := 1.1        ## an open door's light on the door screen's FRONT face beside it (m across)
const JAMB_K := 0.13           ## ... its strength at the door's edge (about #5e4430 before fog)


## The soffit's warm wash: k (0..1) straight over the open doors, fading within ~3 m to the sides
## and ~4 m out from the screen. Over the shut doors and the marquee's front half: none.
func soffit_wash(p: Vector3) -> float:
	var out := maxf((Plan.GLASS_D - Plan.SCREEN_T) - (-p.z), 0.0)
	var wd := 1.0 - smoothstep(0.0, SOFFIT_WASH_D, out)
	if wd <= 0.0:
		return 0.0
	var hw := Plan.DOOR_W * 0.5
	var w := 0.0
	for k in Plan.DOORS_OPEN:
		var ax := absf(p.x - Plan.door_x(k))
		w = maxf(w, 1.0 - smoothstep(hw - 1.0, hw + SOFFIT_WASH_X, ax))
	return w * wd


func soffit_col(p: Vector3, n: Vector3) -> Color:
	var k := Light.k_at(_s(p), p, n) * 0.45 + 0.55 * soffit_wash(p)
	return Light.add(Color("#10171b"), k)


## A coffer: a DARK sunken square, a step darker than its ribs; under a door's wash it takes a
## little of it (so the wash reads as one soft glow over the door, not as lit squares).
func coffer_col(p: Vector3, _n: Vector3) -> Color:
	return Light.add(Color("#0b1115"), 0.3 * soffit_wash(p))


## The marquee's tie rods: slim and dark against the arch glass.
func rod_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.DEEP, p, n, _s(p), 0.35)


## The door screen: dark bronze; its posts' sides take the open doors' light.
## Pass 5 fix round 1 (judge: the posts beside the open doors were flat black from the floor up):
## the FRONT face of the screen takes each open door's light within JAMB_REACH of its edge,
## hottest at the leaves' height, gone ~5 m over them; the middle of a post stays slate. And the
## door lamps throw a faint broad glow onto the screen behind them.
func screen_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.BRONZE
	if n.y < -0.5:
		c = Plan.DEEP
	var k := Light.k_at(_s(p), p, n)
	if n.z > 0.5:
		k += jamb_k(p) + lamp_spill(p)
	return Light.add(c, k)


## An open door's light on the screen's front face beside it (k).
func jamb_k(p: Vector3) -> float:
	var h := p.y - Plan.door_y()
	var wy := 1.0 - smoothstep(Plan.LEAF_H - 0.5, Plan.LEAF_H + 5.0, h)
	if wy <= 0.0:
		return 0.0
	var hw := Plan.DOOR_W * 0.5
	var w := 0.0
	for k in Plan.DOORS_OPEN:
		var dx := absf(p.x - Plan.door_x(k)) - hw
		if dx > -0.05:
			w = maxf(w, 1.0 - smoothstep(0.0, JAMB_REACH, dx))
	return JAMB_K * w * wy * (0.8 + 0.2 * smoothstep(0.0, 2.0, h))


## The door lamps' faint glow on the door screen 13 m behind them (k): broad, weak, round the
## lamp's x at the lantern's height, gone ~4 m to the sides.
func lamp_spill(p: Vector3) -> float:
	var h := p.y - Plan.door_y()
	var ly := Plan.DOOR_LAMP_H - 1.6
	var w := 0.0
	for sx in [-1.0, 1.0]:
		var dx: float = absf(p.x - sx * Plan.DOOR_LAMP_X)
		var r := sqrt(dx * dx + (h - ly) * (h - ly) * 0.5)
		w = maxf(w, 1.0 - smoothstep(0.0, 4.5, r))
	return 0.07 * w


## The lit lobby seen through an open door: hot at the floor, warm above (painted, nothing in it).
## Pass 5: hottest at the threshold, warm at the leaves' top, the glass column over the transom a
## step dimmer, the fan warm again (the door's one motif).
func lobby_col(p: Vector3, _n: Vector3) -> Color:
	var h := p.y - Plan.door_y()
	if h <= Plan.LEAF_H + 0.01:
		return Plan.LIT_HOT.lerp(Plan.LIT, smoothstep(0.0, 1.0, h / Plan.LEAF_H) * 0.7)
	if h <= Plan.FAN_FROM + 0.01:
		var t := clampf((h - Plan.LEAF_H) / (Plan.FAN_FROM - Plan.LEAF_H), 0.0, 1.0)
		return Plan.LIT.lerp(Plan.LIT_LOW, 0.35 + 0.35 * t)
	return Plan.LIT


## The easel's board: a dark slate face lit by the box office window beside it.
func board_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Color("#141b1f"), p, n, _s(p), 0.6)


func leaf_col(p: Vector3, _n: Vector3) -> Color:
	var t := clampf((p.y - Plan.door_y()) / Plan.DOOR_H, 0.0, 1.0)
	return Color("#161e23").lerp(Color("#10171b"), t)


## The pillar's poster band: a warm lit panel, brighter low.
func poster_col(p: Vector3, n: Vector3, y0: float, y1: float) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var t := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
	# only the half turned to the canyon is a lit poster; the back half is a dark board
	if n.z < -0.2:
		return Light.lit(Plan.PIER, p, n, _s(p))
	return Plan.LIT_LOW.lerp(Plan.LIT, 0.5 - 0.5 * t).lerp(Plan.GLASS_DARK, t * 0.4)
