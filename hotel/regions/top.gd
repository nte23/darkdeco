extends "res://hotel/solids.gd"
## Part "top" of HOTEL VESPER: hole_y1() .. the roof gear (inside the hole's x range from the room's
## floor, everywhere from room_y1() up). Plan: hotel/plan.gd.
##
## FORM
##   THE STARLIGHT ROOM (x +-24, d -46 .. -16, 628 .. 652), the glass bridge across the hole of sky:
##     a dark core, on each long face FIVE TALL LIGHTS between six HEAVY MULLIONS (Plan.ROOM_PIER_W)
##     under a stone lintel; its glowing soffit hangs over the hole.
##   THE CAP (652 .. 668, 1 m proud all round): a cornice line; VESPER in 11 m capitals on its front
##     (the building's one large name), painted falloff round the letters.
##   THE END CLOCKS (gate-3 fix: the end faces are what the far, sky and side views see): a glowing
##     dial (Plan.DIAL_R) on each end face of the cap, in a chamfered stone plaque with a bronze
##     ring, twelve bars, two hands, a small halo; no letters. The local-west one sits over the end
##     channel's tall lit strip (blade.gd), so the world-east end reads strip rising into a clock.
##   THE ROOF (108 x 34 m, seen from the flying car), filled with gear sized to the building:
##     - a 2.2 m parapet all round;
##     - the LANTERN over the room: a long pitched glass roof (44 x 14 m, ridge along x), lit dimly
##       from the room below, on heavy DEEP ribs;
##     - the MACHINE HOUSE on the back half (84 x 9 x 9 m) with a set-back lift motor room on it
##       (52 x 5 x 5), dark louvre slots on its front;
##     - two COOLING HOUSES (16 x 14 x 9 m) at the front ends, louvred.
##   No mast, needle, globe, statue or toothed setbacks.
## LIGHT: the room's glass (brighter low, darker high, one warm room), its soffit (lights the hole
##   via Plan.soffit_source()), VESPER and its falloff, the lantern's dim glow, the two clock dials.
## KEEP-OUTS: none above (the flying car's view); the room's glass faces stay clear of figures
##   (silhouettes only in front of the glass, pass 5).

const LINTEL := 4.0          ## stone lintel over the room's glass
const PARAPET_H := 2.2
const PARAPET_T := 1.0
const LANTERN := [22.0, -41.0, -27.0, 6.0]   ## half x, d0, d1, rise
const LANTERN_RIB := 5.5
const MH := [42.0, -25.0, -16.0, 9.0]        ## machine house: half x, d0, d1, height
const MOTOR := [26.0, -23.0, -18.0, 5.0]     ## the motor room on it
const COOL := [36.0, 52.0, -43.0, -29.0, 9.0]   ## cooling houses: |x| 36 .. 52, d, height
const LANTERN_GLOW := Color("#7a5a3c")
const INK := Color("#14100c")
const DIAL_RING := Color("#2a2620")

var cap_src: Array = []


func build(p_b) -> void:
	setup(p_b, 4105)
	_room()
	_cap()
	_roof()
	_dial(-1.0, Plan.END_CH_D)
	_dial(1.0, Plan.EAST_CHANNEL_D)


func _room() -> void:
	var hy1 := Plan.hole_y1()
	var ry1 := Plan.room_y1()
	var hh := Plan.HOLE_HALF
	var d0 := Plan.BLADE_D0
	var d1 := Plan.BLADE_D1
	var gi := Plan.ROOM_GLASS_IN
	var gy1 := ry1 - LINTEL
	# the room: a dark core behind the glass, closed; its soffit glows over the hole
	box(-hh, hh, hy1, ry1, d0 + gi, d1 - gi, Plan.DEEP, false, false)
	quad_grid(Vector3(-hh, hy1, -d0), Vector3(2.0 * hh, 0, 0), Vector3(0, 0, -(d1 - d0)), 10, 6, Callable(self, "soffit_col"), Kit.N_DOWN)
	# five tall lights between six heavy mullions on each long face, a stone lintel over them
	var pw := Plan.ROOM_PIER_W
	var n_p := Plan.ROOM_PIERS
	var step := (2.0 * hh - pw) / float(n_p - 1)
	for side in [[d0, Kit.N_SOUTH, 1.0], [d1, Kit.N_NORTH, -1.0]]:
		var dface: float = side[0]
		var n: Vector3 = side[1]
		var inward: float = side[2]
		var dl := minf(dface, dface + inward * (gi + 0.5))
		var dr := maxf(dface, dface + inward * (gi + 0.5))
		box(-hh, hh, gy1, ry1, dl, dr, Callable(self, "pier_col").bind(n), false, false)
		for i in n_p:
			var xa := -hh + step * i
			box(xa, xa + pw, hy1, gy1, dl, dr, Callable(self, "pier_col").bind(n), false, false)
			if i == n_p - 1:
				continue
			var ga := xa + pw
			var gb := xa + step
			var dg := dface + inward * gi
			var bl := Vector3(ga, hy1, -dg)
			var br := Vector3(gb, hy1, -dg)
			var up := Vector3(0, gy1 - hy1, 0)
			b.view_origin = (bl + br) * 0.5 + n * 1000.0
			b.window(bl, br, br + up, bl + up, {
				"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 1.0,
				"bottom_boost": 0.7, "top_dim": 0.6, "mullion": 0.0, "fog": 0.0})
		# the ledge between the blade's face and the glass: closed on top (seen from the flying car)
		b.quad(Vector3(-hh, hy1, -dface), Vector3(hh, hy1, -dface), Vector3(hh, hy1, -(dface + inward * gi)), Vector3(-hh, hy1, -(dface + inward * gi)), Plan.DEEP, Kit.N_UP)
		# a dark rail line across the lights, 1.2 m over the floor
		box(-hh, hh, hy1 + 1.0, hy1 + 1.5, dface + inward * (gi - 0.15) - 0.1, dface + inward * (gi - 0.15) + 0.1, Plan.DEEP)
		# the glow falls on the mullions' sides and the lintel's underside
		var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.45)
		var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
		for i in n_p:
			var xa := -hh + step * i
			for e in [[xa, -1.0], [xa + pw, 1.0]]:
				var x: float = float(e[0]) + float(e[1]) * 0.03
				if (i == 0 and e[1] < 0) or (i == n_p - 1 and e[1] > 0):
					continue
				var pa := Vector3(x, hy1, -(dface + inward * gi))
				var pb := Vector3(x, gy1, -(dface + inward * gi))
				var qa := Vector3(x, hy1, -dface)
				var qb := Vector3(x, gy1, -dface)
				b.view_origin = (pa + pb) * 0.5 + Vector3(float(e[1]) * 100.0, 0, 0)
				b.overlay_poly(PackedVector3Array([pa, pb, qb, qa]), [warm, Color(warm, 0.15), Color(clear), clear], 1.0, 0.0)


func _cap() -> void:
	var ry1 := Plan.room_y1()
	var d0 := Plan.BLADE_D0
	var d1 := Plan.BLADE_D1
	var cy1 := Plan.cap_y1()
	var co := Plan.CAP_OUT
	var hb := Plan.HALF_BLADE + co
	box(-hb, hb, ry1, cy1, d0 - co, d1 + co, Callable(self, "wall_col"), true, true)
	_edges(-hb, hb, d0 - co, d1 + co, ry1, cy1)
	var lh := Plan.CAP_LETTER
	var ly := ry1 + (Plan.CAP_H - lh) * 0.5
	var lw := Letters.width(Plan.NAME, lh, {})
	cap_src = [Light.area(Vector3(0, ly + lh * 0.5, -(d0 - co) - 0.5), Kit.N_SOUTH, Vector3(lw * 0.5, 0, 0), Vector3(0, lh * 0.5, 0), 1.3, 10.0, Vector2(1, 1))]
	quad_grid(Vector3(-hb, ry1, -(d0 - co) + 0.03), Vector3(2.0 * hb, 0, 0), Vector3(0, Plan.CAP_H, 0), 40, 6, Callable(self, "cap_col"), Kit.N_SOUTH)
	Letters.emit(b, Plan.NAME, Vector3(0, ly, -(d0 - co) + 0.1), Kit.N_SOUTH, lh, Plan.LIT_HOT.lerp(Plan.LIT, 0.12), {"depth": 0.5, "side": Plan.LIT})
	# pass 5: VESPER read pale in the fog: hotter letters, a stronger painted fall onto the cap, and a
	# low wide glow behind the word that the fog dims less (one glow, not a halo per letter)
	b.glow(Vector3(0, ly + lh * 0.5, -(d0 - co) + 0.8), lw * 0.62, Plan.LIT, 0.32, 2.4, 0.35, 1.0, 0.42)


func _roof() -> void:
	var y := Plan.cap_y1()
	var co := Plan.CAP_OUT
	var hb := Plan.HALF_BLADE + co
	var d0 := Plan.BLADE_D0 - co
	var d1 := Plan.BLADE_D1 + co
	var psh := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	# parapet ring
	box(-hb, hb, y, y + PARAPET_H, d0, d0 + PARAPET_T, psh, true, false)
	box(-hb, hb, y, y + PARAPET_H, d1 - PARAPET_T, d1, psh, true, false)
	box(-hb, -hb + PARAPET_T, y, y + PARAPET_H, d0 + PARAPET_T, d1 - PARAPET_T, psh, true, false)
	box(hb - PARAPET_T, hb, y, y + PARAPET_H, d0 + PARAPET_T, d1 - PARAPET_T, psh, true, false)
	# the lantern: a pitched glass roof on a low curb, ribs over it
	var lx: float = LANTERN[0]
	var la: float = LANTERN[1]
	var lb: float = LANTERN[2]
	var rise: float = LANTERN[3]
	var curb := 1.5
	box(-lx, lx, y, y + curb, la, lb, Callable(self, "wall_col"), false, false)
	var yc := y + curb
	var mid := (la + lb) * 0.5
	prism(PackedVector3Array([Vector3(-lx, yc, -la), Vector3(-lx, yc, -lb), Vector3(-lx, yc + rise, -mid)]),
		Vector3(2.0 * lx, 0, 0), Callable(self, "lantern_col"))
	var x := -lx
	while x <= lx + 0.01:
		var w := 0.9
		prism(PackedVector3Array([Vector3(x - w * 0.5, yc, -(la - 0.3)), Vector3(x - w * 0.5, yc, -(lb + 0.3)),
			Vector3(x - w * 0.5, yc + rise + 0.5, -mid)]), Vector3(w, 0, 0), Plan.DEEP)
		x += LANTERN_RIB
	# the machine house and the motor room on it
	var mx: float = MH[0]
	var my1: float = y + float(MH[3])
	box(-mx, mx, y, my1, float(MH[1]), float(MH[2]), Callable(self, "wall_col"), true, false)
	_edges(-mx, mx, float(MH[1]), float(MH[2]), y, my1)
	box(-float(MOTOR[0]), float(MOTOR[0]), my1, my1 + float(MOTOR[3]), float(MOTOR[1]), float(MOTOR[2]), Callable(self, "wall_col"), true, false)
	var lv := -mx + 6.0
	while lv < mx - 4.0:
		_louvre(lv, float(MH[1]), y + 2.0, my1 - 2.0)
		lv += 7.0
	# the two cooling houses at the front ends
	for s in [-1.0, 1.0]:
		var xa: float = s * float(COOL[0])
		var xb: float = s * float(COOL[1])
		var cy1 := y + float(COOL[4])
		box(minf(xa, xb), maxf(xa, xb), y, cy1, float(COOL[2]), float(COOL[3]), Callable(self, "wall_col"), true, false)
		var xm := (xa + xb) * 0.5
		for k in [-1.0, 0.0, 1.0]:
			_louvre(xm + k * 4.5, float(COOL[2]), y + 1.5, cy1 - 1.5)


## A dark vertical louvre slot (1.6 m wide) on a front face at d, y0 .. y1.
func _louvre(x: float, d: float, y0: float, y1: float) -> void:
	var z := -d + 0.04
	b.quad(Vector3(x - 0.8, y0, z), Vector3(x + 0.8, y0, z), Vector3(x + 0.8, y1, z), Vector3(x - 0.8, y1, z), Plan.DEEP, Kit.N_SOUTH)


func cap_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.WALL, p, n), p, n, cap_src)


## The lantern's glass: a dim warm glow from the room below, stronger low on the slope.
func lantern_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) < 0.2:
		return wall_col(p, n)
	var k := clampf((p.y - Plan.cap_y1() - 1.5) / float(LANTERN[3]), 0.0, 1.0)
	return LANTERN_GLOW.lerp(Plan.DEEP, 0.25 + 0.5 * k)


# -------------------------------------------------------------------------------------------
# the end clocks

## A point on the cap's end face sx (-1 local west, +1 local east): t along d, o proud, y.
func _ep(sx: float, t: float, o: float, y: float) -> Vector3:
	return Vector3(sx * (Plan.HALF_BLADE + Plan.CAP_OUT + o), y, -t)


## One clock on the cap's end face sx, centred at d dc: plaque, ring, glowing dial, bars, hands.
func _dial(sx: float, dc: float) -> void:
	var r := Plan.DIAL_R
	var yc := Plan.room_y1() + Plan.CAP_H * 0.5
	var nn := Vector3(sx, 0, 0)
	var rt := Vector3(0, 0, -sx)          # the viewer's right on this face (world, building-local)
	b.view_origin = _ep(sx, dc, 1000.0, yc)
	# the plaque: a chamfered square, 0.4 m proud
	var pl := r + 1.2
	var ch := 2.4
	var oct := PackedVector3Array()
	for v in [Vector2(-pl + ch, -pl), Vector2(pl - ch, -pl), Vector2(pl, -pl + ch), Vector2(pl, pl - ch), Vector2(pl - ch, pl), Vector2(-pl + ch, pl), Vector2(-pl, pl - ch), Vector2(-pl, -pl + ch)]:
		var q: Vector2 = v
		oct.append(_ep(sx, dc, -0.02, yc + q.y) + rt * q.x)
	prism(oct, nn * 0.42, Callable(self, "pier_col").bind(nn))
	var c := _ep(sx, dc, 0.5, yc)
	var segs := 40
	# the dial: radial ramp, hottest in the middle
	var dsh := Callable(self, "_dial_col").bind(c, r)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		for ring in [[0.0, 0.5], [0.5, 1.0]]:
			var ra: float = float(ring[0]) * r
			var rb: float = float(ring[1]) * r
			var p00 := c + rt * (ra * sin(a0)) + Vector3.UP * (ra * cos(a0))
			var p01 := c + rt * (ra * sin(a1)) + Vector3.UP * (ra * cos(a1))
			var p10 := c + rt * (rb * sin(a0)) + Vector3.UP * (rb * cos(a0))
			var p11 := c + rt * (rb * sin(a1)) + Vector3.UP * (rb * cos(a1))
			if ra < 0.01:
				b.tri(c, p10, p11, dsh, nn)
			else:
				b.quad(p00, p10, p11, p01, dsh, nn)
	# the bronze ring round it
	var c2 := c + nn * 0.08
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var ri := r - 0.1
		var ro := r + 0.7
		b.quad(c2 + rt * (ri * sin(a0)) + Vector3.UP * (ri * cos(a0)), c2 + rt * (ro * sin(a0)) + Vector3.UP * (ro * cos(a0)),
			c2 + rt * (ro * sin(a1)) + Vector3.UP * (ro * cos(a1)), c2 + rt * (ri * sin(a1)) + Vector3.UP * (ri * cos(a1)), DIAL_RING, nn)
	# twelve bars, the hands at twenty past eleven, the boss
	for hr in 12:
		var main := hr % 3 == 0
		_bar(c + nn * 0.1, rt, TAU * hr / 12.0, r * (0.66 if main else 0.76), r * 0.92, 0.32 if main else 0.18, 0.32 if main else 0.18, nn)
	_bar(c + nn * 0.14, rt, TAU * (11.0 + 20.0 / 60.0) / 12.0, -0.9, r * 0.52, 0.42, 0.18, nn)
	_bar(c + nn * 0.18, rt, TAU * 20.0 / 60.0, -1.2, r * 0.84, 0.3, 0.1, nn)
	var boss := PackedVector3Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		boss.append(c + nn * 0.22 + rt * (0.5 * sin(a)) + Vector3.UP * (0.5 * cos(a)))
	b.poly(boss, INK, nn)
	_halo_x(c + nn * 0.6, r * 1.8, Plan.LIT, 0.6)


## A tapering bar along clock angle ang (0 = twelve, clockwise seen from outside) from r0 to r1.
func _bar(c: Vector3, rt: Vector3, ang: float, r0: float, r1: float, w0: float, w1: float, nn: Vector3) -> void:
	var dv := rt * sin(ang) + Vector3.UP * cos(ang)
	var pv := rt * cos(ang) - Vector3.UP * sin(ang)
	b.quad(c + dv * r0 - pv * w0, c + dv * r0 + pv * w0, c + dv * r1 + pv * w1, c + dv * r1 - pv * w1, INK, nn)


func _dial_col(p: Vector3, _n: Vector3, c: Vector3, r: float) -> Color:
	var u := clampf((p - c).length() / r, 0.0, 1.0)
	return Plan.LIT_HOT.lerp(Plan.LIT, smoothstep(0.05, 0.75, u)).lerp(Plan.DEEP, 0.15 * u)


## A small halo facing local x only (the end faces), as door.gd halo()'s second plane (the builder's
## own glow faces z: it showed as a stray orb beside the cap in the front views).
func _halo_x(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	var cc := col
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.55)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, cc, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, cc, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, cc, t[5], Vector2.ZERO, cu0)
