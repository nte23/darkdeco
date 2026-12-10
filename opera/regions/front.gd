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
]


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
	var ry := y4 + 0.03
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
	# the soffit: a fine grid, lit by the open doors below it (a warm field fading outward)
	var sc := Callable(self, "soffit_col")
	var nx := 22
	var nd := 5
	for i in nx:
		for j in nd:
			var xa := lerpf(-mh, mh, float(i) / nx)
			var xb := lerpf(-mh, mh, float(i + 1) / nx)
			var za := -lerpf(md, Plan.GLASS_D - 0.2, float(j) / nd)
			var zb := -lerpf(md, Plan.GLASS_D - 0.2, float(j + 1) / nd)
			b.quad(Vector3(xa, m0, za), Vector3(xb, m0, za), Vector3(xb, m0, zb), Vector3(xa, m0, zb), sc, Vector3.DOWN)
	# its lit underside edge (the front 1.6 m)
	var uy := m0 - 0.05
	b.quad(Vector3(-mh, uy, -md), Vector3(mh, uy, -md), Vector3(mh, uy, -md - 1.6), Vector3(-mh, uy, -md - 1.6),
		Plan.LIT, Vector3.DOWN)
	# THE NAME, once, large (9 m), and ONE dot line under it
	var fz := -md + 0.05
	Letters.emit(b, Plan.SIGN, Vector3(0, m0 + Plan.LETTER_Y, fz), Vector3(0, 0, 1), Plan.LETTER_H, Plan.LIT_HOT,
		{"depth": 0.35, "side": Plan.LIT})
	Letters.dots(b, Plan.DOTS, Vector3(0, m0 + 1.0, fz + 0.02), Vector3(0, 0, 1), Plan.DOT_PITCH, Plan.LIT,
		{"align": "center"})
	# two pairs of TIE RODS from the marquee's top edge up into the outer reveal's inner side: it is
	# visibly carried (its ends also rest on the two portals' inner jambs)
	var rc := Callable(self, "rail_col")
	var anchor_x := Plan.ring_half(0) - 0.1
	for sx in [-1.0, 1.0]:
		var top := Vector3(sx * anchor_x, m1 + 30.0, h - 1.5)
		for x in [21.0, 30.0]:
			b.beam(Vector3(sx * x, m1 - 0.3, -md - 0.6), top, 0.55, 0.55, rc)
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
	for i in range(0, edges.size(), 2):
		box(float(edges[i]), float(edges[i + 1]), y4, top, d0, d1, bc)
	# the head band over the doors
	for k in range(-3, 4):
		box(Plan.door_x(k) - hw, Plan.door_x(k) + hw, dh, top, d0, d1, bc, false, true)
	# the doors
	var lz := -(Plan.GLASS_D - 0.3)          # the lit lobby behind the open doors
	var sz := -(d0 + 0.5)                     # the shut leaves, 0.5 m inside the screen's face
	for k in range(-3, 4):
		var x := Plan.door_x(k)
		if k in Plan.DOORS_OPEN:
			var ys: Array = [y4, y4 + 1.5, y4 + 4.0, y4 + 8.0, dh]
			for j in ys.size() - 1:
				b.quad(Vector3(x - hw, ys[j], lz), Vector3(x + hw, ys[j], lz), Vector3(x + hw, ys[j + 1], lz),
					Vector3(x - hw, ys[j + 1], lz), Callable(self, "lobby_col"), Vector3(0, 0, 1))
			# a slim transom bar
			box(x - hw, x + hw, y4 + 9.2, y4 + 9.6, -lz - 0.4, -lz - 0.05, bc)
		else:
			b.quad(Vector3(x - hw, y4, sz), Vector3(x + hw, y4, sz), Vector3(x + hw, dh, sz), Vector3(x - hw, dh, sz),
				Callable(self, "leaf_col"), Vector3(0, 0, 1))
			# the lit seam between the two leaves
			var s := 0.11
			b.quad(Vector3(x - s, y4 + 0.3, sz + 0.02), Vector3(x + s, y4 + 0.3, sz + 0.02), Vector3(x + s, dh - 0.6, sz + 0.02),
				Vector3(x - s, dh - 0.6, sz + 0.02), Plan.LIT, Vector3(0, 0, 1))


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


## The figures' painted floor shadows: a soft dark streak from the feet, away from the doors.
func _shadows() -> void:
	var y := Plan.door_y() + 0.05
	var dark := Color(0.03, 0.04, 0.05, 0.55)
	var clear := Color(0.03, 0.04, 0.05, 0.0)
	b.view_origin = Vector3(0, y + 1000.0, 60.0)
	for f in FIGURES:
		var fx: float = f[0]
		var fd: float = f[1]
		var src := Vector2(clampf(fx, -9.0, 9.0), Plan.GLASS_D)
		var dir := (Vector2(fx, fd) - src).normalized()
		var side := Vector2(-dir.y, dir.x)
		var ln := 3.2
		var a := Vector2(fx, fd) + side * 0.35
		var c := Vector2(fx, fd) - side * 0.35
		var e := Vector2(fx, fd) + dir * ln
		b.overlay_poly(PackedVector3Array([Vector3(a.x, y, -a.y), Vector3(c.x, y, -c.y), Vector3(e.x - side.x * 0.25, y, -(e.y - side.y * 0.25)),
			Vector3(e.x + side.x * 0.25, y, -(e.y + side.y * 0.25))]), [dark, dark, clear, clear], 1.0, 0.0)


# ---- colours of this part -----------------------------------------------------------------

func runner_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Color("#0a1014"), p, n, _s(p), 0.75)


func mark_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Color("#1c272d"), p, n, _s(p), 0.9)


func soffit_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Color("#141d22"), p, n, _s(p), 0.8)


## The door screen: dark bronze; its posts' sides take the open doors' light.
func screen_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.BRONZE
	if n.y < -0.5:
		c = Plan.DEEP
	return Light.lit(c, p, n, _s(p))


## The lit lobby seen through an open door: hot at the floor, warm above (painted, nothing in it).
func lobby_col(p: Vector3, _n: Vector3) -> Color:
	var t := clampf((p.y - Plan.door_y()) / Plan.DOOR_H, 0.0, 1.0)
	return Plan.LIT_HOT.lerp(Plan.LIT, smoothstep(0.0, 1.0, t))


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
