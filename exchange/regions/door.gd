extends "res://exchange/solid.gd"
## Part "door" of BOURSE (pass 3): THE RICH DOOR at L4 in the front recess, from the recess floor
## (entry_y) to THE BOARD's foot (board_y0), between the recess's side walls (x +-32), d -48 .. -40.
## Plan: exchange/plan.gd (PORTAL_*, STEP_*, DOOR_*, CANOPY_*, GLASS_*, LAMP_*).
##
## FORM, one giant composition on the axis:
##   the recess's BACK WALL (d -44) below the board, round the portal and the column;
##   THE PORTAL: a square opening 22 x 42 (doors at d -40) framed by FOUR STEPPED REVEALS, each 2 m
##     wide and 1 m prouder than the next inner one (the outer step x +-19, head L4 + 50, d -48);
##   THREE BRONZE DOORS 6 x 10: the middle one stands open (its two dark leaves swung out flat
##     against the reveal, the lobby's warm light in the opening), the two side doors shut (dark
##     leaves, a thin lit slit where they meet, a lit transom over each);
##   THE CANOPY over the doors, out to d -51, carried by two bronze posts at its front corners, a
##     warm soffit with three lit strips, BOURSE in 1.5 m letters on its fascia (the small name);
##   THE GLASS COLUMN: one lit pane 10 m wide on the axis, from the canopy's top up through the
##     portal and the stepped heads into THE BOARD's frame (L4 + 14.4 .. + 70), a few bars;
##   a dark bronze SCREEN in the portal either side of the column, two fins each side;
##   TWO LAMP PYLONS 20 m at the recess mouth (x +-29, d -57), a lit lantern and a small halo each;
##   THE LIFT'S DOOR at L4: a lit surround on the east jamb round the slot's mouth (pass 4 wires
##     the lift itself: openworld/lift/lift.gd draws the gate leaves, 8 x 4.35, and the call lamp
##     0.55 m right of the slot, which the surround leaves clear).
## LIGHT (painted, tower/light.gd model A): area sources for the open door, the transoms, the
##   column, the canopy's soffit, the lanterns and the lift's lintel. Solids here take Light.lit()
##   per vertex (the region cuts its boxes every 2 m in height so the falloff shows); the big flat
##   faces round it (back wall, the jambs' inner and front faces, the floor of the recess, apron
##   and dock) take additive wash grids of the same sources (_wash).
## FIGURES: exchange/actors/door_people.gd stands them at FIGURES.

const DOOR_DARK := Color("#161b1e")     ## the bronze leaves and the screen: near-black, a little warm
const BRONZE := Color("#2a2a27")        ## frames, posts, fins (dark, lit by the sources)
const FASCIA := Color("#18242a")
const SOFFIT_LIT := Color("#b47a40")
const SOFFIT_EDGE := Color("#5a4330")
const GLASS_HOT := Color("#f6c27a")
const GLASS_MID := Color("#d8944c")
const GLASS_TOP := Color("#8a5a30")
const LANTERN_LO := Color("#f6c27a")
const LANTERN_HI := Color("#d08e4d")
const WASH := Color("#f2a04e")
const WASH_FOG := 0.5

## figures at the door and on the landing: [x, d, yaw] (yaw 0 faces south, out of the door)
const FIGURES := [[-1.2, -41.6, 0.15], [-8.2, -47.6, 1.25], [-6.9, -48.4, -1.85], [10.8, -66.4, 0.0]]

var Y := 244.0
var srcs: Array = []


func build(p_b) -> void:
	_setup(p_b)
	Y = Plan.entry_y()
	var by := Plan.board_y0()
	var yy := Y
	while yy < by + 1.0:
		cuts.append(yy)
		yy += 2.0
	_sources()
	_back_wall()
	_steps()
	_doors()
	_screen()
	_column()
	_canopy()
	for s in [-1.0, 1.0]:
		_lamp_pylon(s * Plan.LAMP_X, -Plan.LAMP_D)
	_lift_door()
	_washes()


## Point at (x, y, d) in node space (world z = -d).
static func P(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


# ===========================================================================================
# light

func _sources() -> void:
	srcs = []
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH   # the doors' plane, d -40
	var s := Vector3(0, 0, 1)
	# the open middle door: the lobby's light
	srcs.append(Light.area(P(0.0, Y + 5.0, od - 0.1), s, Vector3(3.0, 0, 0), Vector3(0, 5.0, 0), 1.5, 9.0))
	# the two transoms and the lit slits of the shut doors
	for x in [-7.0, 7.0]:
		srcs.append(Light.area(P(x, Y + 11.0, od - 0.1), s, Vector3(2.7, 0, 0), Vector3(0, 0.6, 0), 0.5, 5.0))
		srcs.append(Light.area(P(x, Y + 5.0, od - 0.1), s, Vector3(0.1, 0, 0), Vector3(0, 4.7, 0), 0.25, 4.0, Vector2(0, 1)))
	# the glass column (a long slot: each point lights its own neighbourhood)
	var gy0 := Y + Plan.GLASS_Y0
	var gy1 := Plan.board_y0()
	srcs.append(Light.area(P(0.0, 0.5 * (gy0 + gy1), -Plan.GLASS_D - 0.1), s, Vector3(Plan.GLASS_HW, 0, 0),
		Vector3(0, 0.5 * (gy1 - gy0), 0), 1.0, 6.0, Vector2(0, 1)))
	# the canopy's soffit, shining down
	var cd0 := od
	var cd1 := -Plan.CANOPY_D
	srcs.append(Light.area(P(0.0, Y + Plan.CANOPY_Y - 0.1, 0.5 * (cd0 + cd1)), Vector3.DOWN, Vector3(Plan.CANOPY_HW - 1.0, 0, 0),
		Vector3(0, 0, 0.5 * (cd0 - cd1) - 0.5), 0.75, 5.5))
	# the lanterns: four faces each (pylons at the mouth, standards on the dock)
	for sx in [-1.0, 1.0]:
		_lantern_srcs(P(sx * Plan.LAMP_X, Y + 16.5, -Plan.LAMP_D), 1.3, 2.0, 0.8, 5.0)
		_lantern_srcs(P(sx * Plan.STANDARD_X, Y + Plan.STANDARD_H - 1.5, -Plan.STANDARD_D), 0.7, 1.0, 0.6, 3.5)
	# the lift's lit lintel, shining down on its threshold
	srcs.append(Light.area(P(Plan.LIFT_X, Y + 4.3, -Plan.HALF_PIER - 0.5), Vector3.DOWN, Vector3(Plan.LIFT_HW, 0, 0),
		Vector3(0, 0, 0.3), 0.55, 3.5))


func _lantern_srcs(c: Vector3, half: float, half_h: float, inten: float, reach: float) -> void:
	for dir in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var u := Vector3(dir.z, 0, -dir.x) * half
		srcs.append(Light.area(c + dir * half, dir, u, Vector3(0, half_h, 0), inten, reach))


## Shade: base f lit by the door's sources.
func _lit(f: String, gain := 1.0) -> Callable:
	return Callable(self, "lit_col").bind(f, gain)


func lit_col(p: Vector3, n: Vector3, f: String, gain: float) -> Color:
	return Light.lit(call(f, p, n), p, n, srcs, gain)


func bronze_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return BRONZE


func door_col(_p: Vector3, _n: Vector3) -> Color:
	return DOOR_DARK


func fascia_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Plan.DEEP
	return FASCIA


## Additive wash of the sources on a flat face: origin + u * [0..1] + v * [0..1], nu x nv cells,
## 6 cm in front of the face (normal n).
func _wash(origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, n: Vector3, gain := 1.0) -> void:
	var lift := 0.06
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := origin + u * (float(i) / nu) + v * (float(j) / nv)
			var k := clampf(Light.k_at(srcs, p, n) * gain, 0.0, 1.0)
			row.append([p + n * lift, k])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.01:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(WASH.r, WASH.g, WASH.b, float(e[1])))
			b.glow_poly(pts, cs, 1.0, WASH_FOG)


func _washes() -> void:
	var ey := Y + 0.0
	var rb := Plan.RECESS_BACK
	var rhw := Plan.RECESS_HW
	var hp := Plan.HALF_PIER
	var by := Plan.board_y0()
	# the floor: recess and portal (fine), the apron and the dock
	_wash(P(-rhw, ey, -rb), Vector3(2.0 * rhw, 0, 0), Vector3(0, 0, Plan.HALF_CORE - rb), 64, 10, Vector3.UP)
	_wash(P(-Plan.PORTAL_HW, ey, -rb + Plan.PORTAL_DEPTH), Vector3(2.0 * Plan.PORTAL_HW, 0, 0), Vector3(0, 0, Plan.PORTAL_DEPTH), 22, 4, Vector3.UP)
	_wash(P(-Plan.APRON_HW, ey, -Plan.HALF_CORE), Vector3(2.0 * Plan.APRON_HW, 0, 0), Vector3(0, 0, Plan.APRON_D - Plan.HALF_CORE), 72, 7, Vector3.UP)
	_wash(P(-Plan.DOCK_HW, ey, -Plan.APRON_D), Vector3(2.0 * Plan.DOCK_HW, 0, 0), Vector3(0, 0, Plan.DOCK_D - Plan.APRON_D), 26, 7, Vector3.UP)
	# the back wall either side of the steps, up to the board
	var wo: float = Plan.portal_step(0)[1]
	for s in [-1.0, 1.0]:
		var x0: float = minf(s * wo, s * rhw)
		_wash(P(x0, ey, -rb), Vector3(rhw - wo, 0, 0), Vector3(0, by - ey, 0), 13, 35, Vector3(0, 0, 1))
	# the back wall over the outer step's head, either side of the column
	var ho: float = Plan.portal_step(0)[3]
	for s in [-1.0, 1.0]:
		var x0: float = minf(s * Plan.GLASS_HW, s * wo)
		_wash(P(x0, ey + ho, -rb), Vector3(wo - Plan.GLASS_HW, 0, 0), Vector3(0, by - ey - ho, 0), 14, 10, Vector3(0, 0, 1))
	# the jambs' inner faces (x +-32) and their fronts (d -55.5)
	for s in [-1.0, 1.0]:
		_wash(P(s * rhw, ey, -hp), Vector3(0, 0, -(hp - rb)), Vector3(0, 30.0, 0), 12, 15, Vector3(-s, 0, 0))
		var jx0: float = minf(s * Plan.JAMB_X0, s * Plan.JAMB_X1)
		_wash(P(jx0, ey, -hp), Vector3(Plan.JAMB_X1 - Plan.JAMB_X0, 0, 0), Vector3(0, 24.0, 0), 13, 12, Vector3(0, 0, 1))


# ===========================================================================================
# the back wall and the portal's stepped reveals

func _back_wall() -> void:
	var rb := Plan.RECESS_BACK
	var back := Plan.RECESS_BACK - Plan.PORTAL_DEPTH    # 40
	var rhw := Plan.RECESS_HW
	var by := Plan.board_y0()
	var st0: Array = Plan.portal_step(0)
	var wo: float = st0[1]
	var ho: float = st0[3]
	var phw := Plan.PORTAL_HW
	var gh := Plan.GLASS_HW
	var sh := _lit("recess_col")
	for s in [-1.0, 1.0]:
		# beside the steps, floor to the board
		box(minf(s * wo, s * rhw), maxf(s * wo, s * rhw), Y, by, -rb, -back, sh)
		# behind the steps (their reveals into the portal: the opening's sides at x +-11)
		box(minf(s * phw, s * wo), maxf(s * phw, s * wo), Y, Y + ho, -rb, -back, sh)
		# over the opening and the steps' heads, either side of the column's slot
		box(minf(s * gh, s * phw), maxf(s * gh, s * phw), Y + Plan.PORTAL_H, Y + ho, -rb, -back, sh)
		box(minf(s * gh, s * wo), maxf(s * gh, s * wo), Y + ho, by, -rb, -back, sh)


func _steps() -> void:
	var rb := Plan.RECESS_BACK
	var gh := Plan.GLASS_HW
	var sh := _lit("pier_col")
	for k in Plan.STEP_N:
		var st: Array = Plan.portal_step(k)
		var wi: float = st[0]
		var wo: float = st[1]
		var hi: float = st[2]
		var ho: float = st[3]
		var df: float = st[4]
		for s in [-1.0, 1.0]:
			box(minf(s * wi, s * wo), maxf(s * wi, s * wo), Y, Y + ho, df, -rb, sh)
			box(minf(s * gh, s * wi), maxf(s * gh, s * wi), Y + hi, Y + ho, df, -rb, sh)
		_edge_post(wo, df, 1.0, -1.0, Y, Y + ho, EDGE_MIX * 0.6)
		_edge_post(-wo, df, -1.0, -1.0, Y, Y + ho, EDGE_MIX * 0.6)


# ===========================================================================================
# the doors and the screen in the portal

func _doors() -> void:
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH   # -40
	var phw := Plan.PORTAL_HW
	var dh := Plan.DOOR_H
	var hw := Plan.DOOR_W * 0.5
	# the portal's back: a dark bronze slab the doors are set in (d -40 .. -39)
	box(-phw, phw, Y, Y + Plan.PORTAL_H, od, od + 1.0, _lit("door_col", 0.6))
	var f := od - 0.05
	for x: float in Plan.DOOR_XS:
		if absf(x) < 0.1:
			# the open door: the lobby's warm light, brighter low
			var gl := func(p: Vector3, _n: Vector3) -> Color:
				var t := clampf((p.y - Y) / dh, 0.0, 1.0)
				return GLASS_HOT.lerp(GLASS_MID, t).lerp(GLASS_TOP, maxf(0.0, t - 0.6))
			_quad_grid(P(x - hw, Y, f), Vector3(2.0 * hw, 0, 0), Vector3(0, dh, 0), 1, 5, gl, Vector3(0, 0, 1))
			# its two leaves swung out flat against the opening's sides
			for s in [-1.0, 1.0]:
				var lx: float = x + s * hw
				box(minf(lx, lx - s * 0.25), maxf(lx, lx - s * 0.25), Y, Y + dh, od - 3.0, od, _lit("door_col", 1.3))
		else:
			# a shut door: two dark leaves (the slab), the lit slit where they meet, a lit transom
			var slit := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b).darkened(0.25)
			b.quad(P(x - 0.1, Y + 0.3, f), P(x + 0.1, Y + 0.3, f), P(x + 0.1, Y + dh - 0.3, f), P(x - 0.1, Y + dh - 0.3, f), slit, Vector3(0, 0, 1))
			var tr := func(p: Vector3, _n: Vector3) -> Color:
				return GLASS_MID.lerp(GLASS_TOP, clampf((p.y - Y - dh) / 2.0, 0.0, 1.0))
			b.quad(P(x - hw + 0.3, Y + dh + 0.35, f), P(x + hw - 0.3, Y + dh + 0.35, f), P(x + hw - 0.3, Y + dh + 1.65, f),
				P(x - hw + 0.3, Y + dh + 1.65, f), tr, Vector3(0, 0, 1))
		# the door's bronze frame: two jamb strips and a head, 0.3 proud
		for s in [-1.0, 1.0]:
			var jx: float = x + s * hw
			box(minf(jx, jx + s * 0.6), maxf(jx, jx + s * 0.6), Y, Y + dh + 2.0, od - 0.3, od, _lit("bronze_col"))
		box(x - hw, x + hw, Y + dh, Y + dh + 0.35, od - 0.3, od, _lit("bronze_col"))


func _screen() -> void:
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH
	var y0 := Y + Plan.GLASS_Y0
	var y1 := Y + Plan.PORTAL_H
	# two bronze fins each side of the column on the dark screen
	for s in [-1.0, 1.0]:
		for x in [7.0, 9.4]:
			var fx: float = s * x
			box(fx - 0.25, fx + 0.25, y0, y1, od - 0.6, od, _lit("bronze_col"))


func _column() -> void:
	var gh := Plan.GLASS_HW
	var gd := Plan.GLASS_D
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH
	var y0 := Y + Plan.GLASS_Y0
	var y1 := Plan.board_y0()
	# the column's body: its front is the glass (d -45), its sides lit glass where they show (in the
	# portal and 1 m proud of the back wall above the steps)
	var side := func(p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return Plan.DEEP
		var t := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
		return GLASS_MID.lerp(GLASS_TOP, t).darkened(0.35)
	box(-gh + 0.02, gh - 0.02, y0, y1, -gd, od, side)
	var bl := P(-gh, y0, -gd - 0.06)
	b.view_origin = bl + Vector3(0, 0, 1000.0)
	b.window(bl, P(gh, y0, -gd - 0.06), P(gh, y1, -gd - 0.06), P(-gh, y1, -gd - 0.06), {
		"color": Plan.LIT, "cols": 2, "rows": 7, "bar": 0.01, "intensity": 1.0,
		"bottom_boost": 0.45, "top_dim": 0.4, "mullion": 0.3, "fog": 0.0})


# ===========================================================================================
# the canopy

func _canopy() -> void:
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH
	var cd := -Plan.CANOPY_D
	var hw := Plan.CANOPY_HW
	var y0 := Y + Plan.CANOPY_Y
	var y1 := y0 + Plan.CANOPY_H
	box(-hw, hw, y0 + 0.6, y1, cd, od, _lit("fascia_col"), true, false)
	# the soffit: a warm field, brightest near the doors, with three lit strips along the face
	var sof := func(p: Vector3, _n: Vector3) -> Color:
		var u := Vector2(p.x / hw, (-p.z - od) / (cd - od)).length()
		return SOFFIT_LIT.lerp(SOFFIT_EDGE, clampf(u, 0.0, 1.0))
	b.quad(P(-hw, y0 + 0.6, cd), P(hw, y0 + 0.6, cd), P(hw, y0 + 0.6, od), P(-hw, y0 + 0.6, od), Plan.DEEP, Vector3.DOWN)
	# a fascia lip 0.6 deep round the open edge, the soffit inside it
	box(-hw, hw, y0, y0 + 0.6, cd, cd + 0.6, _lit("fascia_col"))
	for s in [-1.0, 1.0]:
		box(minf(s * hw, s * (hw - 0.6)), maxf(s * hw, s * (hw - 0.6)), y0, y0 + 0.6, cd + 0.6, od, _lit("fascia_col"))
	_quad_grid(P(-hw + 0.6, y0 + 0.58, od), Vector3(2.0 * hw - 1.2, 0, 0), Vector3(0, 0, -(cd + 0.6 - od)), 8, 4, sof, Vector3.DOWN, true)
	for dd in [od - 2.5, 0.5 * (od + cd), cd + 2.5]:
		var dz: float = dd
		b.quad(P(-hw + 2.0, y0 + 0.56, dz - 0.3), P(hw - 2.0, y0 + 0.56, dz - 0.3), P(hw - 2.0, y0 + 0.56, dz + 0.3),
			P(-hw + 2.0, y0 + 0.56, dz + 0.3), Plan.LIT_HOT, Vector3.DOWN)
	# a low stepped crest on its top, set back
	box(-hw + 1.2, hw - 1.2, y1, y1 + 0.8, cd + 1.2, od, _lit("fascia_col"))
	# the name, small, on the fascia
	Letters.emit(b, Plan.NAME, P(0.0, y0 + (Plan.CANOPY_H - Plan.DOOR_LETTER) * 0.5, cd - 0.04), Vector3(0, 0, 1),
		Plan.DOOR_LETTER, Plan.LIT_HOT, {"wide": 1.2, "track": 0.3})
	# the two bronze posts that carry it, on plinths
	for s in [-1.0, 1.0]:
		var px: float = s * Plan.CANOPY_POST_X
		var pd := -Plan.CANOPY_POST_D
		box(px - 0.75, px + 0.75, Y, Y + 1.2, pd - 0.75, pd + 0.75, _lit("pier_col"))
		box(px - 0.4, px + 0.4, Y + 1.2, y0, pd - 0.4, pd + 0.4, _lit("bronze_col", 1.2))


## A flat face cut into nu x nv quads (origin + u * i / nu + v * j / nv) so a shade's gradient shows.
func _quad_grid(o: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, shade, n: Vector3, flip := false) -> void:
	for j in nv:
		for i in nu:
			var a := o + u * (float(i) / nu) + v * (float(j) / nv)
			var bb := o + u * (float(i + 1) / nu) + v * (float(j) / nv)
			var c := o + u * (float(i + 1) / nu) + v * (float(j + 1) / nv)
			var d := o + u * (float(i) / nu) + v * (float(j + 1) / nv)
			if flip:
				b.quad(a, d, c, bb, shade, n)
			else:
				b.quad(a, bb, c, d, shade, n)


# ===========================================================================================
# the lamps

func _lamp_pylon(x: float, d: float) -> void:
	var h := Plan.LAMP_PYLON_H
	var bh := Plan.LAMP_BASE * 0.5
	var sh := _lit("pier_col")
	box(x - bh - 0.2, x + bh + 0.2, Y, Y + 1.2, d - bh - 0.2, d + bh + 0.2, sh)
	box(x - bh, x + bh, Y + 1.2, Y + 2.6, d - bh, d + bh, sh)
	box(x - 1.0, x + 1.0, Y + 2.6, Y + 14.5, d - 1.0, d + 1.0, sh)
	_lantern(Vector3(x, Y + 14.5, -d), 1.3, 4.0)
	box(x - 1.6, x + 1.6, Y + 18.5, Y + 19.3, d - 1.6, d + 1.6, _lit("bronze_col"))
	box(x - 0.9, x + 0.9, Y + 19.3, Y + h, d - 0.9, d + 0.9, _lit("bronze_col"))
	_halo(Vector3(x, Y + 16.5, -d), 4.5, Plan.LIT, 0.32)


func _lantern(base: Vector3, half: float, h: float) -> void:
	var col := func(p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return Plan.DEEP
		return LANTERN_LO.lerp(LANTERN_HI, clampf((p.y - base.y) / h, 0.0, 1.0))
	var x := base.x
	var d := -base.z
	box(x - half, x + half, base.y, base.y + h, d - half, d + half, col)
	# dark corner posts so it reads as a lantern, not a lit cube
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var px: float = x + cx * half
			var pz: float = d + cz * half
			box(px - 0.15, px + 0.15, base.y, base.y + h, pz - 0.15, pz + 0.15, BRONZE)


func _halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, 1.0, 1.0)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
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


# ===========================================================================================
# the lift's door at L4 (the slot is front.gd's, the gates and the cab are the lift module's)

func _lift_door() -> void:
	var lx := Plan.LIFT_X
	var lhw := Plan.LIFT_HW
	var f := -Plan.HALF_PIER
	var dh := 4.35          # the module's gate height (cab 4 + header 0.35)
	var sh := _lit("bronze_col", 1.2)
	# jamb strips (the east one narrow: the module's call lamp sits 0.55 m right of the slot)
	box(lx - lhw - 0.7, lx - lhw, Y, Y + dh + 2.0, f - 0.4, f, sh)
	box(lx + lhw, lx + lhw + 0.35, Y, Y + dh + 2.0, f - 0.4, f, sh)
	# the head: a bronze band with a lit underside strip and LIFT in small letters
	box(lx - lhw - 0.9, lx + lhw + 0.9, Y + dh, Y + dh + 2.0, f - 0.6, f, sh)
	b.quad(P(lx - lhw + 0.2, Y + dh - 0.02, f - 0.5), P(lx + lhw - 0.2, Y + dh - 0.02, f - 0.5), P(lx + lhw - 0.2, Y + dh - 0.02, f - 0.1),
		P(lx - lhw + 0.2, Y + dh - 0.02, f - 0.1), Plan.LIT_HOT, Vector3.DOWN)
	Letters.emit(b, "LIFT", P(lx, Y + dh + 0.55, f - 0.64), Vector3(0, 0, 1), 0.9, Plan.LIT_HOT, {"wide": 1.1, "track": 0.3})
