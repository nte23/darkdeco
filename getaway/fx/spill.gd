extends RefCounted
## THE LAMPS' LIGHT ON WHAT THE CAR PASSES outside (owner: fx outside; getaway/DESIGN.md section
## 7, painted light: a light falls on what stands next to it and ends within a few metres).
##
## v2 (after the art review of fxout_02): no soft airbrushed column any more. Per lamp (k.lamp_l,
## k.lamp_r; the left one dies at the T2 miss), flat additive paint a hand's width off the stone:
##   - the tower's south face beside the lamp: ONE short painted fan (a trapezoid, crisp side
##     edges, fading only along its length) that starts at the lens's foot on the face and opens
##     the way the beam points (the beam's own angle on the wall), 3.2 m long, #d08e4d cooling to
##     #636a66; on whichever face stands there (ring-2 fronts d 45.9, ring-1 d 55.7, the core d 65;
##     a fan crossing a pier head breaks at its edge), strength by the lamp's distance to that face,
##     nothing beyond 9 m;
##   - the top of a pier head the lamps come down onto (y 400, y 304): no lit oval, a thin lit line
##     (2 px) along its front edge, as on the ledge of the reference painting;
##   - the viaduct's face the beam meets (outside the openings only): the same kind of short fan;
##   - inside opening 2: the soffit above and the two jambs, flat patches with a crisp rim.
## Never brighter than the lamps (peak alpha 0.35 additive). Pure in (c.car, c.car_k): no state.
## Span: story s 25.9 (the tip-over) to 35.2 (through the viaduct); hidden outside, off the city.

const Lines = preload("res://getaway/fx/streaks_lines.gd")
const Geo = preload("res://getaway/fx/streaks_geo.gd")

const S0 := 25.9
const S1 := 35.2
const AMBER := Color("#d08e4d")
const COOL := Color("#636a66")
## the head lamp lenses in the pivot frame: getaway/car/car_body.gd LAMP (-2.905, 0.80, +-0.60)
## in the mount's model space (nose -X), through director.gd's mount (Y -90 deg, BODY_PIVOT)
const LAMPS := [["lamp_l", Vector3(-0.60, -0.13, -3.248)], ["lamp_r", Vector3(0.60, -0.13, -3.248)]]
const PEAK := 0.3
const REACH := 9.0          ## no light on stone farther than this from the lamp
const FAN_LEN := 2.8        ## the fan on the stone, along the beam
const FAN_W0 := 0.12        ## half width at the lens's foot ...
const FAN_W1 := 0.95        ## ... and at its far end
const OUT := 0.25          ## in front of the stone (the faces are modelled to about 0.2 m)
## along the fan: [u, share of the warm colour, share of the peak]
const FAN_STOPS := [[0.0, 1.0, 0.0], [0.1, 1.0, 1.0], [0.38, 1.0, 0.85], [0.66, 0.45, 0.5], [0.86, 0.0, 0.2], [1.0, 0.0, 0.0]]

var d
var lines: Lines


func setup(p_d) -> void:
	d = p_d
	lines = Lines.new(d.stage.fx_world, true, "fx_spill")
	lines.fog = 1.0


func update(c) -> void:
	if c.set_id != "city" or c.s < S0 or c.s > S1 or c.free_flight:
		lines.hide()
		return
	var xf: Transform3D = c.car
	var k: Dictionary = c.car_k
	var fwd: Vector3 = -xf.basis.z.normalized()
	lines.begin()
	for lp in LAMPS:
		# squared: a lamp that dies (lamp_l at the T2 miss) leaves its light at once, as the car's
		# own lens and beam do (car_state.gd: the beam goes with lamp^1.5)
		var amt := pow(clampf(float(k.get(lp[0], k.get("lamps", 0.0))), 0.0, 1.0), 2.0)
		if amt <= 0.01:
			continue
		var p: Vector3 = xf * (lp[1] as Vector3)
		_wall(p, fwd, amt)
		_heads(p, fwd, amt)
		_viaduct(p, fwd, amt)
		_opening(p, fwd, amt)
	lines.end()


# ---------------------------------------------------------------------------------------------

func _stop_col(i: int, a: float) -> Color:
	var col := COOL.lerp(AMBER, float(FAN_STOPS[i][1]))
	col.a = clampf(a * float(FAN_STOPS[i][2]), 0.0, 1.0)
	return col


## the tower's south face: one fan from the lens's foot along the beam's direction on the face;
## every vertex sits on the face in front of it (a triangle whose corners stand on different
## faces would bridge the air at a pier head: it is left out, so the fan breaks at the edge)
func _wall(p: Vector3, fwd: Vector3, amt: float) -> void:
	if p.x < Geo.LOT_X0 - 2.0 or p.x > Geo.LOT_X1 + 2.0:
		return
	var fp := Vector2(fwd.x, fwd.y)
	if fp.length() < 0.3:
		return
	fp = fp.normalized()
	var side := Vector2(-fp.y, fp.x)
	var o := Vector2(p.x, p.y) + fp * 0.3
	var pd := -p.z
	var rows := []
	for i in FAN_STOPS.size():
		var u: float = FAN_STOPS[i][0]
		var cen := o + fp * (FAN_LEN * u)
		var hw := lerpf(FAN_W0, FAN_W1, u)
		var row := []
		for sg in [-1.0, 1.0]:
			var q: Vector2 = cen + side * (hw * sg)
			var fd := Geo.front_d(q.x, q.y)
			if fd < -999.0 or fd < pd - 0.05:
				row.append(null)
				continue
			var near := 1.0 - smoothstep(2.0, REACH, fd - pd)
			row.append([Vector3(q.x, q.y, -fd + OUT), _stop_col(i, PEAK * amt * near), fd])
		rows.append(row)
	for i in rows.size() - 1:
		var a = rows[i][0]
		var b = rows[i][1]
		var cc = rows[i + 1][1]
		var dd = rows[i + 1][0]
		_tri_same(a, b, cc)
		_tri_same(a, cc, dd)


func _tri_same(a, b, cc) -> void:
	if a == null or b == null or cc == null:
		return
	if absf(float(a[2]) - float(b[2])) > 0.01 or absf(float(a[2]) - float(cc[2])) > 0.01:
		return
	if (a[1] as Color).a + (b[1] as Color).a + (cc[1] as Color).a < 0.004:
		return
	lines.tri(a[0], b[0], cc[0], a[1], b[1], cc[1])


## the pier heads below the lamp: a thin lit line along the front edge of the head's top (the
## lamps come down onto it), tapered at both ends, brighter as the car comes down on it
func _heads(p: Vector3, fwd: Vector3, amt: float) -> void:
	if fwd.y > -0.5 or p.x < Geo.LOT_X0 or p.x > Geo.LOT_X1:
		return
	var pd := -p.z
	for st in Geo.steps(p.x, p.y - 30.0, p.y):
		var hy: float = st[0]
		var d_lo: float = st[1]
		var d_hi: float = st[2]
		if d_hi - d_lo < 1.0 or pd > d_lo:
			continue
		var a := (1.0 - smoothstep(3.0, 24.0, p.y - hy)) * (1.0 - smoothstep(2.5, REACH, d_lo - pd))
		if a <= 0.01:
			continue
		# on the top of the head's cornice (getaway/ext/ext_world.gd: its upper band's top lies
		# HEAD_R 4.41 under the crest and 0.75 m out from the pier's front), near its front edge
		var y := hy - 4.41 + 0.03
		var z := -(d_lo - 0.70)
		var col := AMBER
		col.a = clampf(0.7 * amt * a, 0.0, 1.0)
		var c0 := Color(col.r, col.g, col.b, 0.0)
		var hw := 1.8
		lines.seg(Vector3(p.x - hw, y, z), Vector3(p.x, y, z), c0, col, 2.0)
		lines.seg(Vector3(p.x, y, z), Vector3(p.x + hw, y, z), col, c0, 2.0)


## the viaduct's face where the beam meets it, outside the openings only: a short fan from the
## beam's hit point, along the beam's direction on the face (down the face if it comes head-on)
func _viaduct(p: Vector3, fwd: Vector3, amt: float) -> void:
	var l := Geo.via_local(p)
	var dn := Vector2(fwd.x, -fwd.z).dot(Geo.VIA_N)
	if l.x < -40.0 or l.x > 60.0:
		return
	# the face the car comes at: the front (south-east) from the south, the back from the north
	var face := 0.0
	var dist := 0.0
	if l.y < -0.2 and dn > 0.15:
		dist = -l.y / dn
	elif l.y > Geo.VIA_W + 0.2 and dn < -0.15:
		face = Geo.VIA_W
		dist = (l.y - Geo.VIA_W) / -dn
	else:
		return
	if dist > 18.0:
		return
	var h := p + fwd * dist
	var hl := Geo.via_local(h)
	var amp := PEAK * amt * (1.0 - smoothstep(4.0, 18.0, dist))
	# the beam's direction in the face's (along, y) plane
	var bd := Vector2(Vector2(fwd.x, -fwd.z).dot(Geo.VIA_U), fwd.y)
	if bd.length() < 0.25:
		bd = Vector2(0.0, -1.0)
	bd = bd.normalized()
	var sd := Vector2(-bd.y, bd.x)
	var o := Vector2(hl.x, h.y) - bd * 0.4
	var per := Geo.VIA_SPAN + Geo.VIA_PIER
	var off := OUT if face == 0.0 else -face - OUT
	var rows := []
	for i in FAN_STOPS.size():
		var u: float = FAN_STOPS[i][0]
		var cen := o + bd * (FAN_LEN * u)
		var hw := lerpf(FAN_W0 + 0.3, FAN_W1 + 0.3, u)
		var row := []
		for sg in [-1.0, 1.0]:
			var q: Vector2 = cen + sd * (hw * sg)
			var am := fposmod(q.x, per)
			var in_open := am > 0.0 and am < Geo.VIA_SPAN and q.y < Geo.VIA_SOFFIT
			if q.y > Geo.VIA_DECK or in_open:
				row.append(null)
			else:
				row.append([Geo.via_point(q.x, q.y, off), _stop_col(i, amp), 0.0])
		rows.append(row)
	for i in rows.size() - 1:
		_tri_same(rows[i][0], rows[i][1], rows[i + 1][1])
		_tri_same(rows[i][0], rows[i + 1][1], rows[i + 1][0])


## inside opening 2: the soffit above and the two jambs (the piers' faces), only as deep as the
## wall (4.6 m); the lamps reach them from the middle of the opening (6.75 m to a jamb, 8 m to
## the soffit), so the reach here is a little longer than on the tower
func _opening(p: Vector3, fwd: Vector3, amt: float) -> void:
	var l := Geo.via_local(p)
	if l.x < -6.0 or l.x > Geo.VIA_SPAN + 6.0 or l.y < -14.0 or l.y > Geo.VIA_W + 14.0 or p.y > Geo.VIA_SOFFIT:
		return
	var ahead := Geo.via_local(p + fwd * 3.0)
	var hy := p.y + fwd.y * 3.0
	var near_slab := 1.0 - smoothstep(2.0, 12.0, maxf(-ahead.y, ahead.y - Geo.VIA_W))
	if near_slab <= 0.0:
		return
	var reach := 11.0
	# soffit: s = along, t = across, at y soffit - OUT
	var a_s := 0.26 * amt * near_slab * (1.0 - smoothstep(2.0, reach, Geo.VIA_SOFFIT - p.y))
	_via_patch(func(sv: float, tv: float) -> Vector3: return Geo.via_point(sv, Geo.VIA_SOFFIT - OUT, -tv),
		Rect2(0.0, 0.0, Geo.VIA_SPAN, Geo.VIA_W), Vector2(ahead.x, ahead.y), Vector2(3.0, 2.6), a_s)
	# the jambs: s = across, t = y
	var top := Geo.VIA_SOFFIT - 4.0
	var a0 := 0.26 * amt * near_slab * (1.0 - smoothstep(2.0, reach, l.x))
	_via_patch(func(sv: float, tv: float) -> Vector3: return Geo.via_point(OUT, tv, -sv),
		Rect2(0.0, hy - 12.0, Geo.VIA_W, top - (hy - 12.0)), Vector2(ahead.y, hy), Vector2(2.6, 3.0), a0)
	var a1 := 0.26 * amt * near_slab * (1.0 - smoothstep(2.0, reach, Geo.VIA_SPAN - l.x))
	_via_patch(func(sv: float, tv: float) -> Vector3: return Geo.via_point(Geo.VIA_SPAN - OUT, tv, -sv),
		Rect2(0.0, hy - 12.0, Geo.VIA_W, top - (hy - 12.0)), Vector2(ahead.y, hy), Vector2(2.6, 3.0), a1)


## a flat patch (centre cen, half axes hax) on a plane rectangle rect, mapped to world by
## at(s, t): one tone with a narrow rim, no airbrushed falloff; grid 8 x 8 over the part of the
## ellipse inside the rectangle
func _via_patch(at: Callable, rect: Rect2, cen: Vector2, hax: Vector2, amp: float) -> void:
	if amp <= 0.01 or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var bb := Rect2(cen - hax, hax * 2.0).intersection(rect)
	if bb.size.x <= 0.05 or bb.size.y <= 0.05:
		return
	var n := 10
	var grid := []
	for i in n + 1:
		var row := []
		for j in n + 1:
			var sv := bb.position.x + bb.size.x * float(j) / float(n)
			var tv := bb.position.y + bb.size.y * float(i) / float(n)
			var e := ((Vector2(sv, tv) - cen) / hax).length()
			var prof := 1.0 - smoothstep(0.78, 1.0, e)
			row.append([at.call(sv, tv), amp * prof])
		grid.append(row)
	for i in n:
		for j in n:
			var a = grid[i][j]
			var b = grid[i][j + 1]
			var cc = grid[i + 1][j + 1]
			var dd = grid[i + 1][j]
			if float(a[1]) + float(b[1]) + float(cc[1]) + float(dd[1]) < 0.004:
				continue
			lines.tri(a[0], b[0], cc[0], _col(a[1]), _col(b[1]), _col(cc[1]))
			lines.tri(a[0], cc[0], dd[0], _col(a[1]), _col(cc[1]), _col(dd[1]))


func _col(a: float) -> Color:
	return Color(AMBER.r, AMBER.g, AMBER.b, clampf(a, 0.0, 1.0))
