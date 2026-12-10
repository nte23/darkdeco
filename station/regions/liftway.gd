extends "res://station/kit.gd"
## Part "liftway" of scene "station": the static half of THE LIFT between STATION WEST (the terrace
## at L2) and MERIDIAN's plaza (L4): the slot's lining on the west tower's front (the shared
## module's Lift.draw_slot; regions/body.gd leaves the slot's volume out of the tower) and THE LIFT
## PORTAL round the slot's mouth at each stop. The cab, the gates, the call lamp and every light
## that moves are the actor (station/actors/lift.gd, openworld/lift/lift.gd).
## Plan: station/plan.gd (LIFT_*, lift_spec()).
##
## FORM (one giant composition per stop, at the tower's scale, no big letters): three nested
##   stepped layers (S.LIFT_FRAME) in the arcade's portal vocabulary, each proud of the one behind:
##   the inner jambs with a lintel over the slot's head, the middle layer up to S.LIFT_HEADS[1] with
##   its own head, the outer pylons up to about the store's arch springing with a head band and a
##   crown block on top (S.LIFT_CROWN). The slot runs on up the face above the lower portal (the cab
##   is seen sliding in it between the stops); above the upper portal the tower's slim slot does.
## LIGHT (painted): a tall narrow lit strip on the shaft line between the middle layer's jambs
##   (S.LIFT_STRIP) - the lift's mark from afar, a warm accent beside the store's arches - lights
##   the middle layer's reveals and the inner lintel; the doorway's light (S.LIFT_DOOR_LIGHT,
##   S.LIFT_SPILL) lights the inner reveals and spills a little onto the inner layer's front,
##   graded: strongest right beside the door, stone again ~4 m up and ~2-3 m to the side; the
##   outer layers stay stone (brighter at L4, where the cab waits; round 6: no broad wash, the
##   portal leads as a compact bright doorway); a small dot-matrix
##   plate on the inner lintel says where the lift goes (S.LIFT_PLATES), with a chevron. Both stay
##   lit when the cab is away, so the way back up is found from the terrace.
## Axes: x east, d north (world z = -d), o = -d out of the front, y up.

const Lift = preload("res://openworld/lift/lift.gd")
const Letters = preload("res://press/letters.gd")

const STRIP_COL := Color("#f2b56c")
const PLATE_OFF := Color("#2a2420")

var _dsrcs: Array = []
var _dlow: Array = []
var _dhigh: Array = []
var _wsrcs: Array = []


func build(p_b) -> void:
	start(p_b, 5521)
	c = Vector2.ZERO
	var spec := S.lift_spec()
	_dsrcs = []
	var face := S.lift_face_o()
	var st_w: float = S.LIFT_STRIP[0]
	for st in spec["stops"]:
		var y: float = st["y"]
		var upper := y > S.deck_y() + 100.0
		var si := 1 if upper else 0
		# the doorway (the cab's glow and the gates' slit behind it): on the inner reveals right
		# beside the door, falling off within ~2 m (S.LIFT_DOOR_LIGHT)
		var dl: Array = S.LIFT_DOOR_LIGHT[si]
		_dsrcs.append(Light.area(Vector3(S.LIFT_X, y + float(dl[2]), face + 0.05), Vector3(0, 0, 1),
			Vector3(float(dl[4]), 0, 0), Vector3(0, float(dl[3]), 0), float(dl[0]), float(dl[1]), Vector2(0.9, 0.3), 0.5))
		# the strip on the shaft line (at L4 a little wider and hotter, LIFT_STRIP_L4): its light
		# stays on the reveals next to it (short reach: it no longer reaches down onto the door's
		# reveals)
		var ya: float = y + float(S.LIFT_STRIP[1])
		var yb: float = y + float(S.LIFT_STRIP[2])
		var sw: float = float(S.LIFT_STRIP_L4[0]) if upper else st_w
		_dsrcs.append(Light.area(Vector3(S.LIFT_X, (ya + yb) * 0.5, face + 0.08), Vector3(0, 0, 1),
			Vector3(sw * 0.5, 0, 0), Vector3(0, (yb - ya) * 0.5, 0), float(S.LIFT_STRIP_L4[1]) if upper else 0.85,
			float(S.LIFT_STRIP_L4[2]) if upper else 3.0, Vector2(0.5, 0.85), 0.5))
		# the door's light spilling out sideways onto the inner layer's front: one small source per
		# side in front of the door's edge, facing the wall (S.LIFT_SPILL); the middle layer takes a
		# little, the outer layer stays stone. The portal leads as a compact bright doorway whose
		# light comes out of the door, not as lit area (round 6: the broad wash read as giant panels)
		var sp: Array = S.LIFT_SPILL[si]
		for sx in [-1.0, 1.0]:
			_dsrcs.append(Light.area(Vector3(S.LIFT_X + sx * float(sp[0]), y + float(sp[1]), face + float(sp[2])), Vector3(0, 0, -1),
				Vector3(float(sp[3]), 0, 0), Vector3(0, float(sp[4]), 0), float(sp[5]), float(sp[6]), Vector2(0.5, 0.5), 0.5))
	_dlow = []
	_dhigh = []
	for src in _dsrcs:
		if float(src["c"].y) < (S.plat_y() + S.store_y()) * 0.5:
			_dlow.append(src)
		else:
			_dhigh.append(src)
	Lift.draw_slot(b, spec, Callable(self, "cheek_col"))
	_mouth_seal(spec)
	var i := 0
	for st in spec["stops"]:
		_portal(float(st["y"]), String(S.LIFT_PLATES[i]), i == 0)
		i += 1
	if S.waymark_on():
		_waymark()
	nofly_finish()
	print("[station liftway] slot x %.2f, y %.1f..%.1f, portals at y %s" % [S.LIFT_X, float(spec["bottom"]), float(spec["top"]),
		str(spec["stops"].map(func(s): return float(s["y"])))])


func door_k(p: Vector3, n: Vector3) -> float:
	if absf(p.x - S.LIFT_X) > 9.0:
		return 0.0
	# each stop's two sources (door, strip) only light its own portal
	return Light.k_at(_dlow if p.y < (S.plat_y() + S.store_y()) * 0.5 else _dhigh, p, n)


## The portal's stone: faces looking up stay dark (no lit tops), the rest takes the painted light.
func frame_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = super.pier_col(p, n)
	var k := door_k(p, n)
	if n.y > 0.5:
		k *= 0.25
	return Light.add(base, k) if k > 0.0005 else base


## The recessed panel behind the strip: deep stone that takes the strip's light.
func panel_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = Plan.DEEP.lerp(Plan.WALL, 0.45)
	var k := door_k(p, n) * 0.8
	return Light.add(base, k) if k > 0.0005 else base


## The waymark's stone: its strips light its own faces; tops stay dark.
func waymark_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = super.pier_col(p, n)
	if n.y > 0.5:
		return base.lerp(Plan.DEEP, 0.5)
	var k := Light.k_at(_wsrcs, p, n)
	return Light.add(base, k) if k > 0.0005 else base


func cheek_col(p: Vector3, n: Vector3) -> Color:
	return super.wall_col(p, n).lerp(Plan.DEEP, 0.35)


func strip_col(p: Vector3, _n: Vector3) -> Color:
	return STRIP_COL


## The slot's void (S.lift_void()) is a few cm larger than the module's lining, so its cheeks and
## soffit stand in front of the tower's own cut faces; close that gap on the face plane with thin
## stone strips facing out (else one looks past the cheek's edge at its back).
func _mouth_seal(spec: Dictionary) -> void:
	var v: Array = S.lift_void()
	var hw: float = (spec["slot"] as Vector2).x * 0.5
	var x := S.LIFT_X
	var o: float = float(v[5]) + 0.004
	var sh := Callable(self, "frame_col")
	var y0: float = v[2]
	var y1: float = v[3]
	var top: float = spec["top"]
	var bot: float = spec["bottom"]
	for sd in [-1.0, 1.0]:
		var xa: float = x + sd * (hw - 0.01)
		var xb: float = x + sd * (hw + 0.05)
		b.quad(Vector3(minf(xa, xb), y0, o), Vector3(maxf(xa, xb), y0, o), Vector3(maxf(xa, xb), y1, o),
			Vector3(minf(xa, xb), y1, o), sh, Vector3(0, 0, 1))
	for yy in [[top - 0.01, y1 + 0.02], [y0 - 0.02, bot + 0.01]]:
		b.quad(Vector3(x - hw - 0.05, yy[0], o), Vector3(x + hw + 0.05, yy[0], o), Vector3(x + hw + 0.05, yy[1], o),
			Vector3(x - hw - 0.05, yy[1], o), sh, Vector3(0, 0, 1))


## A closed box in front coordinates: x0..x1, y0..y1, out o0..o1.
func obox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, step := 1.0) -> void:
	sbox(x0, x1, y0, y1, -o1, -o0, sh, step)


## THE PORTAL round the slot's mouth at a stop's floor y; plate: the dot-matrix text on the lintel;
## up: the chevron points up (the lower stop) or down.
func _portal(y: float, plate: String, up: bool) -> void:
	var sh := Callable(self, "frame_col")
	var face := S.lift_face_o()
	var x := S.LIFT_X
	var y0 := y - 0.2
	var n_l := S.LIFT_FRAME.size()
	for i in n_l:
		var fr: Array = S.LIFT_FRAME[i]
		var a: float = fr[0]
		var e: float = fr[1]
		var proud: float = fr[2]
		var top: float = y + float(fr[3])
		var step := 0.5 if i == 0 else (0.7 if i == 1 else 1.2)   # fine: the graded door light lives on the vertices
		for sx in [-1.0, 1.0]:
			var xa: float = x + sx * a
			var xe: float = x + sx * e
			obox(minf(xa, xe), maxf(xa, xe), y0, top, face - 0.05, face + proud, sh, step)
			# a lighter edge on each layer's inner front corner: the steps read from afar
			var xi: float = xa + sx * 0.3
			obox(minf(xa, xi), maxf(xa, xi), y0, top, face + proud, face + proud + 0.04, Callable(self, "edge_col"), 50.0)
		# the layer's head between its jambs
		var hd: Array = S.LIFT_HEADS[i]
		var lb: float = y + S.LIFT_SLOT_TOP if float(hd[0]) <= 0.0 else y + float(hd[0])
		obox(x - a, x + a, lb, y + float(hd[1]), face - 0.05, face + proud, sh, step)
	# the crown block over the outer head band
	var cr: Array = S.LIFT_CROWN
	var y_band: float = y + float(S.LIFT_FRAME[n_l - 1][3])
	obox(x - float(cr[0]), x + float(cr[0]), y_band, y_band + float(cr[1]), face - 0.05, face + float(cr[2]), sh, 2.0)
	# the strip: a lit slit on the axis in a shallow dark recess panel between the middle jambs
	# (at L4 wider and hot: S.LIFT_STRIP_L4)
	var st_w: float = S.LIFT_STRIP[0] if up else S.LIFT_STRIP_L4[0]
	var ya: float = y + float(S.LIFT_STRIP[1])
	var yb: float = y + float(S.LIFT_STRIP[2])
	var pa: float = S.LIFT_FRAME[1][0]
	var inner_top: float = y + float(S.LIFT_HEADS[0][1])
	var mid_foot: float = y + float(S.LIFT_HEADS[1][0])
	obox(x - pa, x + pa, inner_top, mid_foot, face - 0.05, face + 0.12, Callable(self, "panel_col"), 1.0)
	var zs := face + 0.14
	b.view_origin = Vector3(x, (ya + yb) * 0.5, zs + 1000.0)
	b.window(Vector3(x - st_w * 0.5, ya, zs), Vector3(x + st_w * 0.5, ya, zs), Vector3(x + st_w * 0.5, yb, zs),
		Vector3(x - st_w * 0.5, yb, zs), {"color": Plan.LIT if up else STRIP_COL, "cols": 1, "rows": 1, "bar": 0.0,
		"intensity": 1.0 if up else 1.25, "bottom_boost": 0.6, "top_dim": 0.3 if up else 0.12, "mullion": 0.0, "fog": 0.0})
	# a soft warm glow on the panel round the strip
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.28 if up else 0.42)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var zg := zs - 0.01
	var m := minf(1.4, pa - st_w * 0.5 - 0.05)
	for sd in [-1.0, 1.0]:
		var xi: float = x + sd * st_w * 0.5
		var xo: float = x + sd * (st_w * 0.5 + m)
		b.overlay_poly(PackedVector3Array([Vector3(xi, ya, zg), Vector3(xo, ya, zg), Vector3(xo, yb, zg), Vector3(xi, yb, zg)]),
			[warm, clear, clear, warm], 1.0, 0.0)
	# the plate on the inner lintel: the destination in small dot-matrix, a chevron beside it
	var lint_o: float = face + float(S.LIFT_FRAME[0][2]) + 0.03
	var pitch: float = S.LIFT_PLATE_PITCH
	var ly0: float = y + S.LIFT_SLOT_TOP
	var ly1: float = y + float(S.LIFT_HEADS[0][1])
	var base_y := (ly0 + ly1) * 0.5 - pitch * 3.5
	var w := Letters.dots_width(plate, pitch)
	var chev := pitch * 7.0
	var gap := pitch * 4.0
	var x_text := x - (w + gap + chev) * 0.5
	b.view_origin = Vector3(x, base_y, lint_o + 1000.0)
	Letters.dots(b, plate, Vector3(x_text, base_y, lint_o), Vector3(0, 0, 1), pitch, Plan.LIT_HOT,
		{"align": "left", "off": PLATE_OFF})
	var cx := x_text + w + gap + chev * 0.5
	var t := pitch * 0.9
	var tip := base_y + (pitch * 7.0 if up else 0.0)
	var wing := base_y + (0.0 if up else pitch * 7.0)
	for sd in [-1.0, 1.0]:
		var p0 := Vector3(cx, tip, lint_o)
		var p1 := Vector3(cx + sd * chev * 0.5, wing, lint_o)
		var dv := (p1 - p0).normalized()
		var nv := Vector3(-dv.y, dv.x, 0.0) * t * 0.5
		b.quad(p0 - nv, p1 - nv, p1 + nv, p0 + nv, Plan.LIT_HOT, Vector3(0, 0, 1))
	b.view_origin = Vector3(x, y, face + 1000.0)


## THE WAYMARK (S.WAYMARK) on the plaza at L4, by the front rail, in the right-middle third of
## the open world's start frame: ONE broad stone pylon on a plinth with a stepped blunt crown. On
## the two faces one sees first (west: the start frame, nearly square on; north: from the bridge
## and the forecourt) one broad lit strip and, at eye height under it, one large lit CHEVRON (a
## shape, no letters) pointing along the face toward the lift's door; a small STATION / WEST
## dot plate under the chevron. Each lit face lights its own stone and the plinth (painted
## sources), and a warm footprint stretched toward the rail is painted on the paving.
## The start camera only shows ~7 m above the floor at this distance: the strip runs out of the
## frame's top there, the crown reads from further off.
func _waymark() -> void:
	var wm: Array = S.WAYMARK
	var x: float = wm[0]
	var o: float = wm[1]
	var hw: float = wm[2]
	var hd: float = wm[3]
	var h: float = wm[4]
	var y := S.store_y()
	var pm := float(S.WAYMARK_PLINTH)
	# the lift door's direction from here (local x, o): the chevrons point along it
	var to_lift := Vector2(S.LIFT_X - x, S.lift_face_o() - o)
	# the lit faces: [normal, centre on the face plane, along-face unit (toward the lift)]
	var faces := [
		[Vector3(1, 0, 0), Vector3(x + hw + 0.02, 0, o), Vector3(0, 0, signf(to_lift.y))],
		[Vector3(0, 0, 1), Vector3(x, 0, o + hd + 0.02), Vector3(signf(to_lift.x), 0, 0)]]
	var sa: float = S.WAYMARK_STRIP[0]
	var ya := y + float(S.WAYMARK_STRIP[1])
	var yb := y + h - float(S.WAYMARK_STRIP[2])
	var ch: Array = S.WAYMARK_CHEVRON   # [centre y above the floor, half height, half depth, thickness]
	var cy := y + float(ch[0])
	_wsrcs = []
	for f in faces:
		var n: Vector3 = f[0]
		var fc: Vector3 = f[1]
		var u := Vector3(0, 0, 1) if absf(n.x) > 0.5 else Vector3(1, 0, 0)
		_wsrcs.append(Light.area(Vector3(fc.x, (ya + yb) * 0.5, fc.z) + n * 0.03, n, u * sa * 0.5,
			Vector3(0, (yb - ya) * 0.5, 0), 0.6, 3.2, Vector2(0.5, 0.85), 0.5))
		_wsrcs.append(Light.area(Vector3(fc.x, cy, fc.z) + n * 0.03, n, u * float(ch[2]),
			Vector3(0, float(ch[1]), 0), 0.5, 2.6, Vector2(0.3, 0.3), 0.5))
	var sh := Callable(self, "waymark_col")
	# plinth, shaft, the crown in two blunt steps
	# the plinth runs out to the rail's inner side (no sliver behind it); low: no flight copy, so
	# the walking camera passes over it (kit.gd NO FLIGHT COPY)
	var pl: Array = S.waymark_plinth()
	nofly_begin()
	obox(pl[0], pl[1], y - 0.05, y + 0.7, pl[2], pl[3], sh, 0.6)
	nofly_end()
	obox(x - hw, x + hw, y + 0.7, y + h, o - hd, o + hd, sh, 0.7)
	obox(x - hw - 0.2, x + hw + 0.2, y + h, y + h + 0.55, o - hd - 0.2, o + hd + 0.2, sh, 1.2)
	obox(x - hw * 0.62, x + hw * 0.62, y + h + 0.55, y + h + 1.5, o - hd * 0.62, o + hd * 0.62, sh, 1.2)
	var pitch := 0.034
	for f in faces:
		var n: Vector3 = f[0]
		var fc: Vector3 = f[1]
		var dirv: Vector3 = f[2]
		var u := Vector3(0, 0, 1) if absf(n.x) > 0.5 else Vector3(1, 0, 0)
		var at := Vector3(fc.x, 0, fc.z)
		# the strip
		b.view_origin = at + Vector3(0, (ya + yb) * 0.5, 0) + n * 1000.0
		b.window(at + Vector3(0, ya, 0) - u * sa * 0.5, at + Vector3(0, ya, 0) + u * sa * 0.5,
			at + Vector3(0, yb, 0) + u * sa * 0.5, at + Vector3(0, yb, 0) - u * sa * 0.5,
			{"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 1.0, "bottom_boost": 0.5,
			"top_dim": 0.3, "mullion": 0.0, "fog": 0.0})
		# the chevron: tip toward the lift, wings back and up / down
		var t: float = ch[3]
		var tip := at + Vector3(0, cy, 0) + dirv * float(ch[2])
		for sv in [-1.0, 1.0]:
			var wing := at + Vector3(0, cy + sv * float(ch[1]), 0) - dirv * float(ch[2])
			var dv := (wing - tip).normalized()
			var nv := n.cross(dv).normalized() * t * 0.5
			b.quad(tip - nv, wing - nv, wing + nv, tip + nv, Plan.LIT_HOT, n)
		# the plate under it: STATION over WEST
		var y2 := y + 1.12
		var y1 := y2 + pitch * 9.5
		for ln in [["STATION", y1], ["WEST", y2]]:
			Letters.dots(b, String(ln[0]), at + Vector3(0, float(ln[1]), 0), n, pitch, Plan.LIT_HOT, {"align": "center"})
	# the warm footprint on the paving, stretched out from the lit faces toward the rail
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.26)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var yf := y + 0.025
	var ox0 := x - hw - pm
	var ox1 := x + hw + pm
	var oo0 := o - hd - pm
	var oo1: float = S.waymark_plinth()[3]
	var m_n := maxf(0.5, S.PLAZA_OUT - 0.1 - oo1)   # north: up to the rail's foot
	var ri := [Vector3(ox0, yf, oo0), Vector3(ox1, yf, oo0), Vector3(ox1, yf, oo1), Vector3(ox0, yf, oo1)]
	var ro := [Vector3(ox0 - 1.6, yf, oo0 - 1.6), Vector3(ox1 + 3.8, yf, oo0 - 1.6),
		Vector3(ox1 + 3.8, yf, oo1 + m_n), Vector3(ox0 - 1.6, yf, oo1 + m_n)]
	b.view_origin = Vector3(x, y + 1000.0, o)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([ri[i], ri[j], ro[j], ro[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	b.view_origin = Vector3(x, y, o + 1000.0)
