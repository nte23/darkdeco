extends RefCounted
## THE ORPHEON: the SHARED BASE of the four part regions (opera/regions/foot.gd, house.gd, fly.gd,
## front.gd). Not a region itself: each part extends this file and builds only its own section
## (_part()), between the seams named in opera/plan.gd PARTS; every solid closes its own top and
## bottom. Here: the helpers (box, pylons, edges), the colours and the painted light sources that
## more than one part uses (the arch light, the fly slit, the marquee edge, the statue's rim).
##
## SECTIONS:  FOOT (trunk, podium, recesses, the L1 / L2 ledges and the dock deck) | HOUSE (screen
## + arch rings + glass, the drum and its slits, drum flanks, front pylons above L4, the screen's
## side windows) | FLY (fly tower, stage wings and their windows, roof gear, statue) | FRONT (the
## add-ons at L4: terrace + consoles, marquee + letters, the two portals).
##
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://opera/plan.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Paint = preload("res://tower/paint.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud ...
const EDGE_MIX := 0.4        ## ... and how far their colour leans toward Plan.EDGE
const ARC_SEGS := 24         ## segments of the arch's half circle
const DRUM_SEGS := 14        ## segments of each of the drum's two arcs

var b
var cuts: Array = []         ## y levels where tall faces are cut (gradient stops, light zones)
var srcs: Array = []         ## the painted light sources (Light.area)
var srcs_low: Array = []     ## the same without the ones at L4 (they must not light the podium below)
var y_cut := 0.0             ## below this the L4 sources are off
var slit_spill: Array = []   ## the fly slit's glow on the face round it (tower/paint.gd segment, with
                             ## wrap: a source flush with a face cannot light it by Lambert alone)


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_setup()
	_part()


## Overridden by each part region: builds its one section.
func _part() -> void:
	pass


func _setup() -> void:
	var y4 := Plan.door_y()
	y_cut = y4 - Plan.TERRACE_SLAB - 0.2
	# every face is cut exactly where the L4 sources switch off (y_cut) and at the slab's foot,
	# so no quad interpolates the arch light down over the unlit podium below
	cuts = [Plan.ground_y(), Plan.buttress_step_y(), Plan.layer_y(0) - Plan.TRUNK_HEAD_H, Plan.layer_y(0),
		Plan.stage_door_y(), Plan.layer_y(2), y_cut, y4 - Plan.TERRACE_SLAB, y4]
	for t in [6.0, 14.0, 24.0, 36.0, 50.0, 66.0, 84.0]:
		cuts.append(y4 + t)
	cuts += [Plan.spring_y(), Plan.layer_y(4), Plan.stage_eave_y(), Plan.screen_top_y(), Plan.drum_top_y(),
		Plan.slit_y0(), Plan.fly_top_y()]
	cuts.sort()
	cuts += [y4 + 1.2, y4 + 12.0, y4 + 16.0]
	cuts.sort()
	var gz := -Plan.GLASS_D + 0.05
	srcs = [
		# the arch glass's lit lower third ABOVE the marquee (pass 3: below it stands the dark door
		# screen), shining south onto the reveals; dimmer than in pass 2 (lit share)
		Light.area(Vector3(0, y4 + 42.0, gz), Vector3(0, 0, 1), Vector3(Plan.ARCH_HALF, 0, 0),
			Vector3(0, 12.0, 0), 1.0, 13.0, Vector2(0.7, 0.4), 0.3),
		# the fly slit's lit back panel (1.5 m inside the face), onto its jambs and the south face
		# round it: the source plane is behind the face plane, so the face is in front of it
		Light.area(Vector3(0, (Plan.slit_y0() + Plan.slit_y1()) * 0.5, -(Plan.FLY_D0 + Plan.SLIT_DEEP - 0.1)),
			Vector3(0, 0, 1), Vector3(Plan.SLIT_HALF, 0, 0), Vector3(0, (Plan.slit_y1() - Plan.slit_y0()) * 0.5, 0), 0.9, 9.0, Vector2(0.0, 1.0)),
		# the marquee's lit underside edge, down onto the terrace
		Light.area(Vector3(0, Plan.marquee_y0() - 0.1, Plan.HALF + Plan.MARQUEE_OUT - 1.0), Vector3(0, -1, 0),
			Vector3(Plan.MARQUEE_HALF, 0, 0), Vector3(0, 0, 0.8), 0.8, 12.0, Vector2(0.8, 0.0)),
		# the statue's rim light: a slim glow in the parapet in front of the plinth
		Light.area(Vector3(0, Plan.fly_top_y() + Plan.PARAPET_H, -(Plan.FLY_D0 - 1.0)),
			Vector3(0, 0.6, -0.8), Vector3(8, 0, 0), Vector3(0, 0, 0.4), 1.6, 14.0, Vector2(0.6, 0.0), 0.4),
	]
	srcs_low = [srcs[1], srcs[3]]
	# pass 3, THE RICH DOOR: the three open doors (the lobby's light falls out onto the porch floor,
	# the terrace, the posts' sides and the marquee's soffit), the two door lamps (down onto the
	# floor round them), the box office window, the lift portal's lit mouth
	var sz := -(Plan.GLASS_D - 0.3)
	for k in Plan.DOORS_OPEN:
		srcs.append(Light.area(Vector3(Plan.door_x(k), y4 + 5.5, sz), Vector3(0, 0, 1), Vector3(Plan.DOOR_W * 0.5, 0, 0),
			Vector3(0, 5.5, 0), 0.85, 6.5, Vector2(0.3, 0.2), 0.7))
	for sx in [-1.0, 1.0]:
		srcs.append(Light.area(Vector3(sx * Plan.DOOR_LAMP_X, y4 + Plan.DOOR_LAMP_H - 1.6, -Plan.DOOR_LAMP_D), Vector3(0, -1, 0),
			Vector3(0.6, 0, 0), Vector3(0, 0, 0.6), 0.9, 3.2, Vector2.ZERO, 0.6))
	var nb := -Plan.HALF + Plan.LIFT_DEPTH     # the niche's back (d -52)
	srcs.append(Light.area(Vector3(-Plan.LIFT_X, y4 + 2.5, -nb + 0.1), Vector3(0, 0, 1), Vector3(2.4, 0, 0),
		Vector3(0, 1.2, 0), 1.1, 3.5))
	srcs.append(Light.area(Vector3(Plan.LIFT_X, y4 + 3.0, Plan.HALF - 0.6), Vector3(0, 0, 1), Vector3(Plan.LIFT_HW - 0.4, 0, 0),
		Vector3(0, 3.0, 0), 0.45, 3.5))
	var s0 := Plan.slit_y0()
	var fz := -Plan.FLY_D0 + 0.6
	slit_spill = [Paint.segment(Vector3(0, s0 + 2.0, fz), Vector3(0, Plan.slit_y1() - 4.0, fz), 12.0, 1.4, Plan.LIT, 0.7)]


# =============================================================================================
# FOOT: ground_y() .. door_y(): trunk, podium, the stage-door, dock and lift recesses
# =============================================================================================

func _foot() -> void:
	var g := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var y4 := Plan.door_y()
	var h := Plan.HALF
	var hb := Plan.TRUNK_HEAD_H
	# ---- trunk: core, heavy head band, five buttresses a face (corners = the corner pylons)
	box(-Plan.TRUNK_CORE, Plan.TRUNK_CORE, g, y1 - hb, -Plan.TRUNK_CORE, Plan.TRUNK_CORE, Callable(self, "wall_col"))
	box(-Plan.TRUNK_HEAD, Plan.TRUNK_HEAD, y1 - hb, y1, -Plan.TRUNK_HEAD, Plan.TRUNK_HEAD, Callable(self, "pier_col"))
	for face in 4:
		for t in (Plan.BUTTRESS_SN if face < 2 else Plan.BUTTRESS_EW):
			var hw := Plan.BUTTRESS_W * 0.5
			_face_box(face, t - hw, t + hw, Plan.TRUNK_CORE - 0.5, h, g, Plan.buttress_step_y())
			_face_box(face, t - hw + 1.0, t + hw - 1.0, Plan.TRUNK_CORE - 0.5, h - 2.0, Plan.buttress_step_y(), y1 - hb)
	# ---- podium: inner core (the dark backs of the recesses) + outer slabs round the recesses
	var pc := Plan.PODIUM_CORE
	var pi := Plan.PODIUM_INNER
	var rc := Callable(self, "recess_col")
	var wc := Callable(self, "wall_col")
	box(-pi, pi, y1, y4, -pi, pi, rc)
	box(-pc, pc, y1, y4, pi, pc, wc)
	# south slab round the stage-door recess and the lift slot (x LIFT_X +- 4, open L1 .. L4)
	var sy0 := Plan.stage_door_y()
	var sy1 := sy0 + Plan.STAGE_DOOR_H
	var sh := Plan.STAGE_DOOR_HALF
	var lx0 := Plan.LIFT_X - Plan.LIFT_HW
	var lx1 := Plan.LIFT_X + Plan.LIFT_HW
	box(-pc, -sh, y1, y4, -pc, -pi, wc)
	box(sh, lx0, y1, y4, -pc, -pi, wc)
	box(lx1, pc, y1, y4, -pc, -pi, wc)
	box(-sh, sh, y1, sy0, -pc, -pi, wc)
	box(-sh, sh, sy1, y4, -pc, -pi, wc)
	# the lift slot's two side walls stand out to the face plane (the pier line), so the slot
	# reads as one clean 6 m deep cut from L1 to the portal
	var pj := Plan.PORTAL_JAMB
	box(lx0 - pj, lx0, y1, y4, -h, -pc, Callable(self, "pier_col"))
	box(lx1, lx1 + pj, y1, y4, -h, -pc, Callable(self, "pier_col"))
	# west slab round the scenery dock
	var dy1 := y1 + Plan.DOCK_H
	box(-pc, -pi, y1, y4, -pi, Plan.DOCK_D0, wc)
	box(-pc, -pi, y1, y4, Plan.DOCK_D1, pc, wc)
	box(-pc, -pi, dy1, y4, Plan.DOCK_D0, Plan.DOCK_D1, wc)
	# east slab: plain (the drum flank composition above it is pass 2's)
	box(pi, pc, y1, y4, -pi, pc, wc)
	# ---- podium piers (to the face plane HALF), the big rhythm of every face
	for x in Plan.PIERS_SN:
		_face_box(1, x - Plan.PIER_W * 0.5, x + Plan.PIER_W * 0.5, pc - 0.5, h, y1, y4)
		_face_box(0, x - Plan.PIER_W * 0.5, x + Plan.PIER_W * 0.5, pc - 0.5, h, y1, y4)
	for face in [2, 3]:
		for dd in Plan.PIERS_EW:
			_face_box_d(face, dd - Plan.PIER_W * 0.5, dd + Plan.PIER_W * 0.5, pc - 0.5, h, y1, y4)
	# east: two back piers over the buttresses; west: the dock between two piers
	for dd in Plan.PIERS_E_BACK:
		_face_box_d(2, dd - Plan.PIER_W * 0.5, dd + Plan.PIER_W * 0.5, pc - 0.5, h, y1, y4)
	_face_box_d(3, Plan.DOCK_D0 - Plan.PIER_W, Plan.DOCK_D0, pc - 0.5, h, y1, y4)
	_face_box_d(3, Plan.DOCK_D1, h - Plan.CORNER_W, pc - 0.5, h, y1, y4)
	# ---- the corner pylons: the two front ones run from the ground to above the screen (house
	# owns the part above L4), the back ones to the stage wings' eave (fly owns above L4)
	var cw := Plan.CORNER_W
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * (h - cw), sx * h)
		var xb: float = maxf(sx * (h - cw), sx * h)
		_pylon(xa, xb, g, y4, -h - Plan.PROUD, -h + cw)
		_pylon(xa, xb, g, y4, h - cw, h)
	# ---- the ledges below L4 (furniture: pass 4): the stage-door ledge at L2 and the 4 m walk
	# east to the lift, the porters' landing at L1 at the slot's foot, the dock's steel deck at L1
	var pcol := Callable(self, "pier_col")
	var sy := Plan.stage_door_y()
	box(-Plan.LEDGE_HALF, Plan.LEDGE_HALF, sy - 2.0, sy, -h - Plan.LEDGE_OUT, -Plan.PODIUM_CORE, pcol)
	box(Plan.LEDGE_HALF, lx1 + Plan.PORTAL_JAMB, sy - 2.0, sy, -h - Plan.WALK_OUT, -h, pcol)
	box(Plan.LIFT_X - Plan.LANDING_HW, Plan.LIFT_X + Plan.LANDING_HW, y1 - 2.0, y1, -h - Plan.LANDING_OUT, -Plan.TRUNK_HEAD, pcol)
	box(-h - Plan.DOCK_OUT, -Plan.TRUNK_HEAD, y1 - 2.5, y1, Plan.DOCK_D0, Plan.DOCK_D1, pcol)


# =============================================================================================
# HOUSE: door_y() .. screen: the screen with the GREAT ARCH, the glass, the drum, its flanks
# =============================================================================================

func _house() -> void:
	var y4 := Plan.door_y()
	var top := Plan.screen_top_y()
	var sp := Plan.spring_y()
	var h := Plan.HALF
	var wc := Callable(self, "wall_col")
	# ---- the rings of the arch (k = 0 the face .. REVEALS the screen body round the glass)
	for k in Plan.REVEALS + 1:
		var w := Plan.ring_half(k)
		var dr := Plan.ring_d(k)
		var rtop: float = top if k < Plan.REVEALS else top - Plan.SCREEN_PITCH
		for sx in [-1.0, 1.0]:
			# the visible 4 m step of the jamb, then the rest of the jamb to the face
			box(minf(sx * w, sx * (w + Plan.REVEAL)), maxf(sx * w, sx * (w + Plan.REVEAL)), y4, sp, dr.x, dr.y,
				Callable(self, "ring_col").bind(k))
			box(minf(sx * (w + Plan.REVEAL), sx * h), maxf(sx * (w + Plan.REVEAL), sx * h), y4, sp, dr.x, dr.y, wc)
		_ring(w, w + Plan.REVEAL, sp, dr.x, dr.y, Callable(self, "ring_col").bind(k))
		_spandrel(w + Plan.REVEAL, sp, rtop, dr.x, dr.y)
	# the screen's back: flat behind the parapet to d -40, then a steep (61 deg) stone slope down
	# to 390 at the drum (stone colour: it is seen from the hotel's upper floors)
	var d3 := Plan.ring_d(Plan.REVEALS)
	var pb := top - Plan.SCREEN_PITCH
	b.prism_x(PackedVector2Array([Vector2(d3.x, pb), Vector2(d3.y, pb),
		Vector2(d3.y - Plan.SCREEN_PITCH_D, top), Vector2(d3.x, top)]), -h, h, wc)
	# the threshold floor in the arch's foot (closes the podium bays under the opening; the walk
	# from the terrace to the doors and the arms); open over the lift slot
	var fc := Callable(self, "floor_col")
	var r0 := Plan.ring_half(0)
	var lx0 := Plan.LIFT_X - Plan.LIFT_HW
	var lx1 := Plan.LIFT_X + Plan.LIFT_HW
	var slot_back := -h + Plan.LIFT_DEPTH
	# (pass 3: the tops are fine grids, so the lobby's light falls out onto the floor in pools)
	box(-r0, lx0, y4 - 6.0, y4, -h, Plan.GLASS_D, fc, false, true, 4)
	box(lx1, r0, y4 - 6.0, y4, -h, Plan.GLASS_D, fc, false)
	box(lx0, lx1, y4 - 6.0, y4, slot_back, Plan.GLASS_D, fc, false)
	var dsc := Plan.GLASS_D - Plan.SCREEN_T     # the door screen's face: the lit floor ends there
	_floor_grid(-r0, lx0, -h, dsc, y4, 36, 8)
	_floor_grid(lx1, r0, -h, dsc, y4, 3, 8)
	_floor_grid(lx0, lx1, slot_back, dsc, y4, 4, 4)
	_floor_grid(-r0, r0, dsc, Plan.GLASS_D, y4, 1, 1)
	# ---- the glass: a dark solid behind, the lit lower third painted on its face
	var gd := Plan.GLASS_D
	box(-Plan.ARCH_HALF, Plan.ARCH_HALF, y4, sp, gd, d3.y, Callable(self, "recess_col"))
	b.prism_z(_half_disc(Plan.ARCH_HALF, sp), gd, d3.y, Callable(self, "recess_col"))
	_glass(gd - 0.05)
	_bars(gd)
	# ---- the front pylons above L4 (the foot built them to L4)
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * (h - Plan.CORNER_W), sx * h)
		var xb: float = maxf(sx * (h - Plan.CORNER_W), sx * h)
		_pylon(xa, xb, y4, Plan.pylon_top_y(), -h - Plan.PROUD, -h + Plan.CORNER_W)
	# ---- the drum, bulging out between the screen and the fly tower
	_drum()
	# ---- the drum-flank taluses (x 34 .. 58): a low wall, then a steep battered slope to the drum
	for sx in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(sx * Plan.FLY_HALF, y4), Vector2(sx * h, y4),
			Vector2(sx * h, y4 + Plan.FLANK_OUT_H), Vector2(sx * Plan.FLY_HALF, y4 + Plan.FLANK_IN_H)])
		b.prism_z(pts, Plan.SCREEN_D1, Plan.FLY_D0, wc)
	# ---- the screen's two side faces (behind the front pylons): one tall window run each, the
	# foyer stair, in a channel between two proud piers; one stretch of it lit
	for sx in [-1.0, 1.0]:
		for pr in Plan.SIDE_PIERS:
			var xa: float = minf(sx * (h - 0.5), sx * (h + 1.2))
			var xb: float = maxf(sx * (h - 0.5), sx * (h + 1.2))
			_pylon(xa, xb, y4 + float(Plan.SIDE_RUN_Y[0]) - 8.0, y4 + float(Plan.SIDE_RUN_Y[1]) + 8.0, float(pr[0]), float(pr[1]))
		var sl: Array = Plan.SIDE_LIT[int(sx)]
		_run_on(Vector3(sx * h, 0, -Plan.SIDE_RUN_D), Vector3(0, 0, -1), Vector3(sx, 0, 0), Plan.SIDE_RUN_W,
			y4 + float(Plan.SIDE_RUN_Y[0]), y4 + float(Plan.SIDE_RUN_Y[1]), [[y4 + float(sl[0]), y4 + float(sl[1])]], 2.6)


## One reveal ring above the springing: the annulus r0 .. r1, d0 .. d1.
func _ring(r0: float, r1: float, sp: float, d0: float, d1: float, sh: Callable) -> void:
	var pts := PackedVector2Array()
	for i in ARC_SEGS + 1:
		var a := PI * float(i) / ARC_SEGS
		pts.append(Vector2(r1 * cos(a), sp + r1 * sin(a)))
	for i in range(ARC_SEGS, -1, -1):
		var a := PI * float(i) / ARC_SEGS
		pts.append(Vector2(r0 * cos(a), sp + r0 * sin(a)))
	b.prism_z(pts, d0, d1, sh)


## The stone above the springing outside radius r, to the top, x -HALF .. HALF.
func _spandrel(r: float, sp: float, top: float, d0: float, d1: float) -> void:
	var h := Plan.HALF
	var pts := PackedVector2Array([Vector2(r, sp), Vector2(h, sp), Vector2(h, top), Vector2(-h, top),
		Vector2(-h, sp), Vector2(-r, sp)])
	for i in range(ARC_SEGS - 1, 0, -1):
		var a := PI * float(i) / ARC_SEGS
		pts.append(Vector2(r * cos(a), sp + r * sin(a)))
	b.prism_z(pts, d0, d1, Callable(self, "wall_col"))


func _half_disc(r: float, sp: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in ARC_SEGS + 1:
		var a := PI * float(i) / ARC_SEGS
		pts.append(Vector2(r * cos(a), sp + r * sin(a)))
	return pts


## The glass of the arch, in horizontal strips so the lit lower third has its gradient.
func _glass(d: float) -> void:
	var y4 := Plan.door_y()
	var sp := Plan.spring_y()
	var r := Plan.ARCH_HALF
	var z := -d
	var ys: Array = [y4, y4 + 6.0, y4 + 14.0, y4 + 24.0, y4 + 34.0, y4 + 40.0, y4 + 48.0, y4 + 56.0, y4 + 72.0, y4 + 88.0, sp]
	var n := Vector3(0, 0, 1)
	var gc := Callable(self, "glass_shade")
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(-r, ya, z), Vector3(r, ya, z), Vector3(r, yb, z), Vector3(-r, yb, z), gc, n)
	var steps := 10
	for i in steps:
		var a0 := PI * 0.5 * float(i) / steps
		var a1 := PI * 0.5 * float(i + 1) / steps
		var ya := sp + r * sin(a0)
		var yb := sp + r * sin(a1)
		var xa := r * cos(a0)
		var xb := r * cos(a1)
		b.quad(Vector3(-xa, ya, z), Vector3(xa, ya, z), Vector3(xb, yb, z), Vector3(-xb, yb, z), gc, n)


## The glass's stout bars: MULLIONS mullions up to the arch's curve, TRANSOMS across.
func _bars(gd: float) -> void:
	var r := Plan.ARCH_HALF
	var sp := Plan.spring_y()
	var y4 := Plan.door_y()
	var bw := Plan.BAR_W * 0.5
	var mc := Callable(self, "pier_col")
	for i in range(1, Plan.MULLIONS + 1):
		var x := -r + 2.0 * r * float(i) / (Plan.MULLIONS + 1)
		var yt := sp + sqrt(maxf(r * r - (absf(x) + bw) * (absf(x) + bw), 0.0))
		box(x - bw, x + bw, y4, yt, gd - 0.7, gd, mc)
	for t in Plan.TRANSOMS:
		var y: float = y4 + float(t)
		var hw := r if y <= sp else sqrt(maxf(r * r - (y - sp) * (y - sp), 0.0))
		box(-hw, hw, y - bw, y + bw, gd - 0.7, gd, mc)


## The drum (auditorium), two closed solids:
##   LOWER: L4 .. the upper drum's foot, the circle clipped at the screen's back (SCREEN_D1) and the
##          fly tower (FLY_D0): it stays behind the arch's glass, hidden by the screen.
##   UPPER: from inside the solid screen top (DRUM_UPPER_FROM) to drum_top_y(), the circle clipped
##          only by the fly tower: its front bulges out over the screen's roof, so the curved wall
##          rises CLEAR of the screen (28 m from the front, more from the corners) and fills the
##          screen's roof; a proud cornice band and a lid pitched up to the fly tower (DEEP).
## Box-corridor slits round each flank (Plan.DRUM_SLITS), the middle one of each side lit.
func _drum() -> void:
	var y4 := Plan.door_y()
	var yu := y4 + Plan.DRUM_UPPER_FROM
	var dc := Callable(self, "drum_col")
	# lower drum (hidden behind the screen and the taluses)
	# (banded: its flanks show above the taluses, where the slits stand at x +-40, d -7)
	var lo := _drum_plan(Plan.DRUM_R, true)
	var flank: Array = [y4, y4 + Plan.FLANK_IN_H - 8.0, y4 + float(Plan.DRUM_SLIT_Y[0]) - 6.0, y4 + 116.0, yu]
	var lo_rings: Array = []
	for lv in flank:
		lo_rings.append(_drum_ring(lo, lv, false))
	for i in lo_rings.size() - 1:
		b.loft(lo_rings[i + 1], lo_rings[i], dc, false)
	b.poly(lo_rings[lo_rings.size() - 1], Plan.DEEP, Vector3.UP)
	b.poly(lo_rings[0], Plan.DEEP, Vector3.DOWN)
	# upper drum, banded for the gradient and the slits' light
	var up := _drum_plan(Plan.DRUM_R, false)
	var levels: Array = [yu, Plan.screen_top_y() - 6.0, Plan.screen_top_y() + 4.0, Plan.screen_top_y() + 16.0]
	var rings: Array = []
	for lv in levels:
		rings.append(_drum_ring(up, lv, false))
	var lid := _drum_ring(up, 0.0, true)
	rings.append(lid)
	for i in rings.size() - 1:
		b.loft(rings[i + 1], rings[i], dc, false)
	b.poly(lid, Callable(self, "lid_col"), _up(lid))
	b.poly(rings[0], Plan.DEEP, Vector3.DOWN)
	# the cornice band: proud of the wall, following the lid; its dark underside draws the curve
	# (no caps: a full top cap would cover the lid as a black disc; its top and underside are
	# annuli between the drum's wall and the band's face, flush with the lid's edge)
	var cp := _drum_plan(Plan.DRUM_R + Plan.DRUM_CORNICE_OUT, false)
	var c_top := _drum_ring(cp, 0.0, true)
	var c_bot := _drum_ring(cp, -Plan.DRUM_CORNICE_H, true)
	b.loft(c_top, c_bot, Callable(self, "pier_col"), false)
	var i_top := _drum_ring(up, 0.0, true)
	var i_bot := _drum_ring(up, -Plan.DRUM_CORNICE_H, true)
	for i in c_top.size() - 1:
		b.quad(i_top[i], c_top[i], c_top[i + 1], i_top[i + 1], Callable(self, "lid_col"), Vector3.UP)
		b.quad(i_bot[i], c_bot[i], c_bot[i + 1], i_bot[i + 1], Plan.DEEP, Vector3.DOWN)
	_drum_slits()


## The slits on both flanks: a run of glass between two proud piers, tangent to the curve.
func _drum_slits() -> void:
	var y4 := Plan.door_y()
	var ya := y4 + float(Plan.DRUM_SLIT_Y[0])
	var yb := y4 + float(Plan.DRUM_SLIT_Y[1])
	var r := Plan.DRUM_R
	var pc := Callable(self, "pier_col")
	for sx in [-1.0, 1.0]:
		for deg in Plan.DRUM_SLITS:
			var a := deg_to_rad(float(deg))
			var n := Vector3(sx * cos(a), 0.0, -sin(a))      # outward normal (world z = -d)
			var t := Vector3(-n.z, 0.0, n.x)                   # along the face, horizontal
			var c := Vector3(sx * r * cos(a), 0.0, -(Plan.DRUM_C_D + r * sin(a)))
			var hw := Plan.DRUM_SLIT_W * 0.5
			var pw := Plan.DRUM_SLIT_PIER
			for s in [-1.0, 1.0]:
				var q0: Vector3 = c + t * s * hw - n * 0.6
				var q1: Vector3 = c + t * s * (hw + pw) + n * Plan.DRUM_SLIT_PIER_OUT
				_tbox(q0, q1, t, n, ya - 4.0, yb + 4.0, pc)
			var lit: bool = absf(float(deg)) < 0.1
			_run_on(c, t, n, Plan.DRUM_SLIT_W, ya, yb, [[ya + 6.0, ya + 46.0]] if lit else [], 0.0, Plan.DRUM_SLIT_PIER_OUT)


## A box between two corner points q0, q1 given in a local frame (t along, n out) at y0 .. y1:
## the min / max of their t and n coordinates. Closed, explicit normals.
func _tbox(q0: Vector3, q1: Vector3, t: Vector3, n: Vector3, y0: float, y1: float, sh) -> void:
	var t0 := minf(q0.dot(t), q1.dot(t))
	var t1 := maxf(q0.dot(t), q1.dot(t))
	var n0 := minf(q0.dot(n), q1.dot(n))
	var n1 := maxf(q0.dot(n), q1.dot(n))
	var p := func(tt: float, nn: float, y: float) -> Vector3:
		return t * tt + n * nn + Vector3(0, y, 0)
	var ys: Array = [y0]
	for cy in cuts:
		if cy > y0 + 0.05 and cy < y1 - 0.05:
			ys.append(cy)
	ys.append(y1)
	for i in ys.size() - 1:
		var a: float = ys[i]
		var c: float = ys[i + 1]
		b.quad(p.call(t0, n1, a), p.call(t1, n1, a), p.call(t1, n1, c), p.call(t0, n1, c), sh, n)
		b.quad(p.call(t1, n0, a), p.call(t0, n0, a), p.call(t0, n0, c), p.call(t1, n0, c), sh, -n)
		b.quad(p.call(t1, n1, a), p.call(t1, n0, a), p.call(t1, n0, c), p.call(t1, n1, c), sh, t)
		b.quad(p.call(t0, n0, a), p.call(t0, n1, a), p.call(t0, n1, c), p.call(t0, n0, c), sh, -t)
	b.quad(p.call(t0, n0, y1), p.call(t1, n0, y1), p.call(t1, n1, y1), p.call(t0, n1, y1), sh, Vector3.UP)
	b.quad(p.call(t0, n0, y0), p.call(t1, n0, y0), p.call(t1, n1, y0), p.call(t0, n1, y0), sh, Vector3.DOWN)


## A tall window run on a face: dark glass from y0 to y1, centred on c (on the face plane, y
## ignored), t along the face, n out of it, w wide; the stretches in lit ([[ya, yb], ...]) glow,
## brighter at the bottom, with their warm falloff painted on the face round them (the sill
## deepest), as press/regions/body.gd _lit(). spread: how far the falloff reaches sideways (m).
## jamb > 0: the run stands in a channel between piers that far proud; their inner sides take a
## warm falloff too (warm at the back, fading toward the front).
func _run_on(c: Vector3, t: Vector3, n: Vector3, w: float, y0: float, y1: float, lit: Array, spread := 2.0, jamb := 0.0) -> void:
	var base := Vector3(c.x, 0.0, c.z) + n * 0.06
	var hw := w * 0.5
	var bl := base - t * hw
	var br := base + t * hw
	var up := Vector3.UP
	b.view_origin = base + n * 1000.0 + up * ((y0 + y1) * 0.5)
	var ys: Array = [y0]
	for st in lit:
		ys.append(float(st[0]))
		ys.append(float(st[1]))
	ys.append(y1)
	# dark glass between the lit stretches
	for i in range(0, ys.size() - 1, 2):
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		if yb - ya > 0.1:
			b.quad(bl + up * ya, br + up * ya, br + up * yb, bl + up * yb, Plan.GLASS_DARK, n)
	for st in lit:
		var la: float = st[0]
		var lb: float = st[1]
		b.window(bl + up * la, br + up * la, br + up * lb, bl + up * lb, {
			"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.02,
			"intensity": 1.0, "bottom_boost": 0.3, "top_dim": 0.25, "mullion": 0.25, "fog": 0.0})
		var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.5)
		var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
		var o := n * 0.03
		var inner := [bl + up * la + o, br + up * la + o, br + up * lb + o, bl + up * lb + o]
		var outer := [bl - t * spread + up * (la - 6.0) + o, br + t * spread + up * (la - 6.0) + o,
			br + t * spread + up * (lb + 2.0) + o, bl - t * spread + up * (lb + 2.0) + o]
		for i in 4:
			var j := (i + 1) % 4
			b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
		if jamb > 0.0:
			var w2 := Color(warm.r, warm.g, warm.b, 0.55)
			var w3 := Color(warm.r, warm.g, warm.b, 0.1)
			for s in [-1.0, 1.0]:
				var e: Vector3 = base + t * s * (hw - 0.02)
				b.view_origin = e - t * s * 100.0
				b.overlay_poly(PackedVector3Array([e + up * (la - 2.0), e + up * (lb + 1.0),
					e + n * jamb + up * (lb + 1.0), e + n * jamb + up * (la - 2.0)]), [w2, w2, w3, w3], 1.0, 0.0)
			b.view_origin = base + n * 1000.0 + up * ((y0 + y1) * 0.5)


## The drum's plan outline at radius r, counter-clockwise in (x, d). clip_front: clipped at the
## screen's back (SCREEN_D1) as well as at the fly tower (FLY_D0); else only at the fly tower.
func _drum_plan(r: float, clip_front: bool) -> Array:
	var cd := Plan.DRUM_C_D
	var amax := asin((Plan.FLY_D0 - cd) / r)
	var pts: Array = []
	if clip_front:
		var amin := asin((Plan.SCREEN_D1 - cd) / r)
		for i in DRUM_SEGS + 1:
			var a := lerpf(amin, amax, float(i) / DRUM_SEGS)
			pts.append(Vector2(r * cos(a), cd + r * sin(a)))
		for i in DRUM_SEGS + 1:
			var a := PI - lerpf(amax, amin, float(i) / DRUM_SEGS)
			pts.append(Vector2(r * cos(a), cd + r * sin(a)))
		return pts
	var n := DRUM_SEGS * 4
	for i in n + 1:
		var a := lerpf(-PI - amax, amax, float(i) / n)
		pts.append(Vector2(r * cos(a), cd + r * sin(a)))
	return pts


## A ring of the drum: at height y, or (on_lid) at the lid's height plus y.
func _drum_ring(pts: Array, y: float, on_lid: bool) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for q: Vector2 in pts:
		ring.append(Vector3(q.x, (Plan.drum_lid_y(q.y) + y) if on_lid else y, -q.y))
	return ring


func _up(pts: PackedVector3Array) -> Vector3:
	var nl: Vector3 = b.newell(pts)
	if nl.y < 0.0:
		nl = -nl
	return nl.normalized()


# =============================================================================================
# FLY: the fly tower, the stage-house wings (with the lift slot), the roof house, the statue
# =============================================================================================

func _fly() -> void:
	var y4 := Plan.door_y()
	var ft := Plan.fly_top_y()
	var fh := Plan.FLY_HALF
	var h := Plan.HALF
	var d0 := Plan.FLY_D0
	var d1 := Plan.FLY_D1
	var wc := Callable(self, "wall_col")
	var pc := Callable(self, "pier_col")
	# ---- the tower: main body, a north skin round the one deep channel
	var ch := Plan.CHANNEL_HALF
	var dn := d1 - Plan.CHANNEL_DEEP
	box(-fh, fh, y4, ft, d0, dn, wc, true, true, 0, [1])
	_fly_south_face(y4, ft)
	box(-fh, -ch, y4, ft, dn, d1, wc)
	box(ch, fh, y4, ft, dn, d1, wc)
	box(-ch, ch, ft - 10.0, ft, dn, d1, wc)
	# ---- the four corner piers (the tower's strong verticals, 5 m, 1.2 m proud on both faces)
	# and the head band that ties them under the parapet
	var pw := Plan.FLY_PIER_W
	var po := Plan.FLY_PIER_OUT
	var hb := ft - Plan.FLY_HEAD_H
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * (fh - pw), sx * (fh + po))
		var xb: float = maxf(sx * (fh - pw), sx * (fh + po))
		_pylon(xa, xb, y4, hb, d0 - po, d0 + pw)
		_pylon(xa, xb, y4, hb, d1 - pw, d1 + po)
	var ho := Plan.FLY_HEAD_OUT
	box(-fh - ho, fh + ho, hb, ft, d0 - ho, d1 + ho, pc)
	_edges(-fh - ho, fh + ho, d0 - ho, d1 + ho, hb, ft)
	# parapet: blunt, flat-topped
	var p := 1.5
	var pt := ft + Plan.PARAPET_H
	box(-fh, fh, ft, pt, d0, d0 + p, pc)
	box(-fh, fh, ft, pt, d1 - p, d1, pc)
	box(-fh, -fh + p, ft, pt, d0 + p, d1 - p, pc)
	box(fh - p, fh, ft, pt, d0 + p, d1 - p, pc)
	# ---- the roof gear, sized to the tower: the grid's winch house (low, broad, flat) and the
	# stage's two smoke hatches beside it (long pitched boxes, DEEP slopes)
	var rh: Array = Plan.ROOF_HOUSE
	box(-float(rh[0]), float(rh[0]), ft, ft + float(rh[3]), float(rh[1]), float(rh[2]), wc)
	box(-float(rh[0]) + 3.0, float(rh[0]) - 3.0, ft + float(rh[3]), ft + float(rh[3]) + 3.0, float(rh[1]) + 4.0, float(rh[2]) - 4.0, pc)
	var ha: Array = Plan.HATCHES
	for sx in [-1.0, 1.0]:
		var x0: float = sx * float(ha[0])
		var x1: float = sx * float(ha[1])
		var xc := (x0 + x1) * 0.5
		var pts := PackedVector2Array([Vector2(minf(x0, x1), ft), Vector2(maxf(x0, x1), ft),
			Vector2(maxf(x0, x1), ft + float(ha[4])), Vector2(xc, ft + float(ha[5])), Vector2(minf(x0, x1), ft + float(ha[4]))])
		b.prism_z(pts, float(ha[2]), float(ha[3]), wc)
	# ---- the lit fly slit: a real 1.5 m recess, the lit panel on its back plane (brighter at
	# the bottom), its jambs and the face round it lit by it; sill and head DEEP
	var z0 := -d0
	var sz := -(d0 + Plan.SLIT_DEEP)
	var s0 := Plan.slit_y0()
	var s1 := Plan.slit_y1()
	var sh := Plan.SLIT_HALF
	var slit_ys: Array = [s0, s0 + 6.0, s0 + 16.0, s0 + 32.0, s1]
	for i in slit_ys.size() - 1:
		var ya: float = slit_ys[i]
		var yb: float = slit_ys[i + 1]
		b.quad(Vector3(-sh, ya, sz), Vector3(sh, ya, sz), Vector3(sh, yb, sz), Vector3(-sh, yb, sz),
			Callable(self, "slit_shade"), Vector3(0, 0, 1))
		b.quad(Vector3(-sh, ya, z0), Vector3(-sh, ya, sz), Vector3(-sh, yb, sz), Vector3(-sh, yb, z0), Callable(self, "fly_face_col"), Kit.N_EAST)
		b.quad(Vector3(sh, ya, sz), Vector3(sh, ya, z0), Vector3(sh, yb, z0), Vector3(sh, yb, sz), Callable(self, "fly_face_col"), Kit.N_WEST)
	b.quad(Vector3(-sh, s0, z0), Vector3(sh, s0, z0), Vector3(sh, s0, sz), Vector3(-sh, s0, sz), Plan.DEEP, Kit.N_UP)
	b.quad(Vector3(-sh, s1, z0), Vector3(sh, s1, z0), Vector3(sh, s1, sz), Vector3(-sh, s1, sz), Plan.DEEP, Kit.N_DOWN)
	# ---- the stage-house wings: a wall to the eave, then a steep (61 deg) stone slope to the
	# tower; steep enough to read as battered stone from the canyons, never as a dark lid
	var ey := Plan.stage_eave_y()
	var ry := ey + Plan.STAGE_RISE
	for sx in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(sx * fh, y4), Vector2(sx * h, y4), Vector2(sx * h, ey), Vector2(sx * fh, ry)])
		b.prism_z(pts, d0, d1, wc)
	# the back corner pylons above L4, to just above the eave
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * (h - Plan.CORNER_W), sx * h)
		var xb: float = maxf(sx * (h - Plan.CORNER_W), sx * h)
		_pylon(xa, xb, y4, ey + 4.0, h - Plan.CORNER_W, h)
	# ---- the wings' side walls: two tall runs each (the dressing rooms), one stretch lit
	for sx in [-1.0, 1.0]:
		var lit: Array = Plan.WING_LIT[int(sx)]
		for dd in Plan.WING_RUNS:
			var st: Array = [[y4 + float(lit[2]), y4 + float(lit[3])]] if absf(float(dd) - float(lit[0])) < 0.1 else []
			_run_on(Vector3(sx * h, 0, -float(dd)), Vector3(0, 0, -1), Vector3(sx, 0, 0), 2.4,
				y4 + float(Plan.WING_RUN_Y[0]), y4 + float(Plan.WING_RUN_Y[1]), st, 2.2)
	_statue(ft)


## The fly tower's south face as a grid where the slit lights it; plain below the drum lid.
func _fly_south_face(y4: float, ft: float) -> void:
	var fh := Plan.FLY_HALF
	var z := -Plan.FLY_D0
	var n := Vector3(0, 0, 1)
	var y_lo := Plan.drum_lid_y(Plan.FLY_D0) - 4.0
	var wc := Callable(self, "fly_face_col")
	b.quad(Vector3(-fh, y4, z), Vector3(fh, y4, z), Vector3(fh, y_lo, z), Vector3(-fh, y_lo, z), wc, n)
	var xs: Array = [-fh, -16.0, -8.0, -4.0, -Plan.SLIT_HALF, Plan.SLIT_HALF, 4.0, 8.0, 16.0, fh]
	var s0 := Plan.slit_y0()
	var s1 := Plan.slit_y1()
	var ys: Array = [y_lo, s0, s1]
	var y := y_lo
	while y < ft - 0.1:
		y = minf(y + 8.0, ft)
		if absf(y - s0) > 1.0 and absf(y - s1) > 1.0:
			ys.append(y)
	ys.sort()
	for j in ys.size() - 1:
		for i in xs.size() - 1:
			var xa: float = xs[i]
			var xb: float = xs[i + 1]
			var ya: float = ys[j]
			var yb: float = ys[j + 1]
			if i == 4 and ya >= s0 - 0.01 and yb <= s1 + 0.01:
				continue    # the slit's opening
			b.quad(Vector3(xa, ya, z), Vector3(xb, ya, z), Vector3(xb, yb, z), Vector3(xa, yb, z), wc, n)


## APOLLO: 32 m on a 6 m plinth 20 m wide on the fly tower's front edge, right arm raised, a lyre
## held out in the left. Pass 2 (the gate called the first sketch spindly): BROAD SIMPLE MASSES
## that read at 600 m: shoulders and cloak 13 m, a 3.6 m arm, the lyre 8 x 10 m with 2.5 m horns
## held clear of the body at chest height (its gap shows against the sky). A silhouette, not a
## model: bronze-dark, rim-lit by the parapet glow.
func _statue(ft: float) -> void:
	var sc := Callable(self, "statue_col")
	var d := Plan.STATUE_D
	var y0 := ft + Plan.PLINTH_H
	var ph := Plan.PLINTH_HALF
	# plinth: a broad block with a step
	box(-ph, ph, ft, y0 - 2.0, Plan.FLY_D0 + 0.5, Plan.FLY_D0 + 14.0, Callable(self, "pier_col"))
	box(-ph + 2.0, ph - 2.0, y0 - 2.0, y0, Plan.FLY_D0 + 2.0, Plan.FLY_D0 + 12.5, Callable(self, "pier_col"))
	# the robe and cloak: one broad tapering block, wide at the hem, the cloak's fall behind
	var lo := PackedVector3Array([Vector3(-6.0, y0, -(d - 4.0)), Vector3(6.0, y0, -(d - 4.0)),
		Vector3(6.0, y0, -(d + 4.2)), Vector3(-6.0, y0, -(d + 4.2))])
	var hi := PackedVector3Array([Vector3(-4.6, y0 + 16.0, -(d - 2.8)), Vector3(4.6, y0 + 16.0, -(d - 2.8)),
		Vector3(4.6, y0 + 16.0, -(d + 3.2)), Vector3(-4.6, y0 + 16.0, -(d + 3.2))])
	b.loft(hi, lo, sc, true)
	# the torso and cloak to the shoulders, 13 m across
	var sh := PackedVector3Array([Vector3(-6.5, y0 + 24.0, -(d - 2.6)), Vector3(6.5, y0 + 24.0, -(d - 2.6)),
		Vector3(6.5, y0 + 24.0, -(d + 3.0)), Vector3(-6.5, y0 + 24.0, -(d + 3.0))])
	b.loft(sh, hi, sc, true)
	# the head (blunt, faceless)
	box(-2.0, 2.0, y0 + 24.0, y0 + 29.0, d - 2.0, d + 2.0, sc)
	# the raised right arm (the figure faces south, its right hand is toward -x): one thick beam
	# from the shoulder, and the hand as a block
	b.beam(Vector3(-4.8, y0 + 22.5, -d), Vector3(-10.0, y0 + 36.0, -d), 3.6, 3.6, sc)
	box(-11.4, -8.6, y0 + 35.0, y0 + 38.5, d - 1.4, d + 1.4, sc)
	# the left arm out and down to the lyre, held clear of the body at chest height
	b.beam(Vector3(5.0, y0 + 22.5, -d), Vector3(9.5, y0 + 16.5, -d), 3.2, 3.2, sc)
	# the lyre, 8 x 10 m: a base, two horns 2.5 m wide flaring out, a crossbar; the gap between
	# the horns (3 m) is open sky
	var lx0 := 8.0
	var lx1 := 16.0
	var ly0 := y0 + 9.0
	var ly1 := ly0 + 10.0
	box(lx0, lx1, ly0, ly0 + 2.0, d - 1.0, d + 1.0, sc)
	b.beam(Vector3(lx0 + 1.25, ly0 + 1.0, -d), Vector3(lx0 + 0.4, ly1, -d), 2.5, 2.0, sc)
	b.beam(Vector3(lx1 - 1.25, ly0 + 1.0, -d), Vector3(lx1 - 0.4, ly1, -d), 2.5, 2.0, sc)
	box(lx0 + 0.5, lx1 - 0.5, ly1 - 2.6, ly1 - 1.4, d - 0.6, d + 0.6, sc)
	# the parapet glow strip that rim-lights him
	var gy := ft + Plan.PARAPET_H + 0.06
	var gz0 := -(Plan.FLY_D0 + 0.3)
	var gz1 := -(Plan.FLY_D0 + 1.2)
	b.quad(Vector3(-12, gy, gz0), Vector3(12, gy, gz0), Vector3(12, gy, gz1), Vector3(-12, gy, gz1), Plan.LIT, Vector3.UP)


# =============================================================================================
# SHARED BY FRONT AND PROMENADE (pass 3): railings, lamp standards, halos
# =============================================================================================

## A railing on a straight run (x0, d0) -> (x1, d1) at floor height y, centred on that line: a low
## kerb, a slim top rail at RAIL_H and posts at both ends and at most POST_STEP apart. Ends that
## meet another run's end share the post (joined corners). Dark bronze, lit by the sources near it.
const POST_STEP := 3.0
func _rail(x0: float, d0: float, x1: float, d1: float, y: float) -> void:
	var rc := Callable(self, "rail_col")
	var a := Vector2(x0, d0)
	var e := Vector2(x1, d1)
	var ln := a.distance_to(e)
	if ln < 0.05:
		return
	var hw := 0.14
	var top := y + Plan.RAIL_H
	# kerb and top rail as boxes along the run (axis-aligned runs only)
	var xa := minf(x0, x1) - hw
	var xb := maxf(x0, x1) + hw
	var da := minf(d0, d1) - hw
	var db := maxf(d0, d1) + hw
	box(xa, xb, y, y + 0.3, da, db, rc)
	box(xa - 0.04, xb + 0.04, top - 0.16, top, da - 0.04, db + 0.04, rc)
	var n := maxi(1, int(ceil(ln / POST_STEP)))
	for i in n + 1:
		var q := a.lerp(e, float(i) / n)
		box(q.x - 0.11, q.x + 0.11, y + 0.3, top - 0.16, q.y - 0.11, q.y + 0.11, rc)
	# a thin middle rail
	box(xa + 0.04, xb - 0.04, y + 0.62, y + 0.7, da + 0.04, db - 0.04, rc)


## A lamp standard on the floor at (x, d), y: a stone base, a slim dark shaft, a glowing lantern
## (LIT_HOT, brighter low) under a dark cap, and a small halo crossed in two planes.
func _lamp(x: float, d: float, y: float, h: float) -> void:
	var z := -d
	var pc := Callable(self, "pier_col")
	box(x - 0.7, x + 0.7, y, y + 1.0, d - 0.7, d + 0.7, pc)
	box(x - 0.24, x + 0.24, y + 1.0, y + h - 2.4, d - 0.24, d + 0.24, Callable(self, "rail_col"))
	var lb := y + h - 2.4
	var lt := y + h - 0.5
	var lc := Callable(self, "lantern_col").bind(lb, lt)
	box(x - 0.4, x + 0.4, lb + 0.5, lt, d - 0.4, d + 0.4, lc)
	box(x - 0.6, x + 0.6, lt, y + h, d - 0.6, d + 0.6, Callable(self, "rail_col"))
	_halo(Vector3(x, (lb + lt) * 0.5, z), 2.2, Plan.LIT, 0.5)


## A halo crossed in two planes (as tower/regions/crown.gd): b.glow alone faces south only.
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


# =============================================================================================
# helpers
# =============================================================================================

## A box on one face: t0..t1 along the face, out o0..o1 from the axis, y0..y1.
## Faces: 0 north, 1 south, 2 east, 3 west. For faces 0 / 1, t is x; for 2 / 3 use _face_box_d.
func _face_box(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float) -> void:
	var pc := Callable(self, "pier_col")
	match face:
		0: box(t0, t1, y0, y1, o0, o1, pc)
		1: box(t0, t1, y0, y1, -o1, -o0, pc)
		2: box(o0, o1, y0, y1, t0, t1, pc)
		_: box(-o1, -o0, y0, y1, t0, t1, pc)


## The same for the east / west faces with t = d (identical mapping, named for clarity).
func _face_box_d(face: int, d0: float, d1: float, o0: float, o1: float, y0: float, y1: float) -> void:
	_face_box(face, d0, d1, o0, o1, y0, y1)


## A corner pylon with its lighter edge strips.
func _pylon(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> void:
	box(x0, x1, y0, y1, d0, d1, Callable(self, "pier_col"))
	_edges(x0, x1, d0, d1, y0, y1)


## Thin lighter strips on the four vertical corners of a box.
func _edges(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var ec := Callable(self, "edge_col")
	for xs in [[x0, -1.0], [x1, 1.0]]:
		for ds in [[d0, -1.0], [d1, 1.0]]:
			var xe: float = xs[0]
			var sx: float = xs[1]
			var de: float = ds[0]
			var sd: float = ds[1]
			var xa := xe - sx * EDGE_W
			var xb := xe + sx * EDGE_O
			var da := de - sd * EDGE_W
			var db := de + sd * EDGE_O
			box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), ec)


## A floor at y as a lit grid (the warm light of the sources falls on it), DEEP where unlit.
func _floor_grid(x0: float, x1: float, d0: float, d1: float, y: float, nx: int, nd: int) -> void:
	var fc := Callable(self, "floor_col")
	for i in nx:
		for j in nd:
			var xa := lerpf(x0, x1, float(i) / nx)
			var xb := lerpf(x0, x1, float(i + 1) / nx)
			var za := -lerpf(d0, d1, float(j) / nd)
			var zb := -lerpf(d0, d1, float(j + 1) / nd)
			b.quad(Vector3(xa, y, za), Vector3(xb, y, za), Vector3(xb, y, zb), Vector3(xa, y, zb), fc, Vector3.UP)


# ---- colours ----------------------------------------------------------------------------------

func _s(p: Vector3) -> Array:
	return srcs if p.y > y_cut + 0.01 else srcs_low


func wall_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.wall_base(n), p, n), p, n, _s(p))


## The reveals: each ring's face a step darker than the one in front of it (the arch reads as
## nested from far away); their sides and soffits take the glass's light.
func ring_col(p: Vector3, n: Vector3, k: int) -> Color:
	var c := Plan.stone_col(Plan.wall_base(n), p, n)
	if n.z > 0.5:
		c = c.lerp(Plan.DEEP, Plan.RING_DARKEN * float(k))
	return Light.lit(c, p, n, _s(p))


## Stone under the terrace: never the L4 sources (a single polygon cannot be cut at y_cut).
func low_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return Light.lit(Plan.stone_col(base, p, n), p, n, srcs_low)


func pier_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return Light.lit(Plan.stone_col(base, p, n), p, n, _s(p))


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Light.lit(Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX), p, n, _s(p))


## The drum: the stone with a stronger turn toward the sky side, so the curve reads.
func drum_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.stone_col(Plan.wall_base(n), p, n)
	c = Light.stone(c, n, p.y, [], 1.0, 0.55)
	if n.dot(Vector3(0, 0, -1)) > 0.2:
		c = c.lerp(Plan.DEEP, 0.15)
	return Light.lit(c, p, n, _s(p))


## The drum's lid, seen from the flying car: a slate roof tone between DEEP and the wall stone,
## lighter toward the fly tower, never a black lid (the gate's finding on the massing).
func lid_col(p: Vector3, n: Vector3) -> Color:
	var d0 := Plan.DRUM_C_D - Plan.DRUM_R
	var t := clampf((-p.z - d0) / (Plan.FLY_D0 - d0), 0.0, 1.0)
	var stone := Plan.WALL.lerp(Plan.TEAL, Light._ramp(Plan.teal_ramp(), p.y))
	var c := stone.lerp(Plan.DEEP, 0.45 - 0.25 * t)
	return Light.lit(c, p, n, _s(p))


## The fly tower's south face (and the slit's jambs): stone plus the slit's glow round it.
func fly_face_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(wall_col(p, n), 1.0, slit_spill, p, n)


func recess_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.RECESS


func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Light.lit(Plan.DEEP, p, n, _s(p))
	return pier_col(p, n)


func glass_shade(p: Vector3, _n: Vector3) -> Color:
	return Plan.glass_col(p.y)


func slit_shade(p: Vector3, _n: Vector3) -> Color:
	var t := clampf((p.y - Plan.slit_y0()) / (Plan.slit_y1() - Plan.slit_y0()), 0.0, 1.0)
	return Plan.LIT_HOT.lerp(Plan.LIT, smoothstep(0.0, 0.3, t)).lerp(Plan.LIT_LOW, smoothstep(0.55, 1.0, t))


## Railings, lamp shafts, the door screen: dark bronze, lit by the sources near them.
func rail_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.BRONZE.lerp(Plan.DEEP, 0.2)
	if n.y < -0.5:
		c = Plan.DEEP
	return Light.lit(c, p, n, _s(p), 0.8)


## A lantern's glass between lb and lt: hot at the bottom, warm at the top.
func lantern_col(p: Vector3, n: Vector3, lb: float, lt: float) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP if n.y > 0.0 else Plan.LIT
	return Plan.LIT_HOT.lerp(Plan.LIT, clampf((p.y - lb) / (lt - lb), 0.0, 1.0))


func statue_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.BRONZE
	if n.y < -0.5:
		c = Plan.DEEP
	return Light.lit(c, p, n, _s(p), 1.0, 0.2)


## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; its sides are cut at the
## y levels in `cuts` (gradient stops, light zones). nx > 0 also cuts the north / south faces into
## nx columns (for light falling across them). skip: faces not drawn (0 N, 1 S, 2 E, 3 W).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true, nx := 0, skip := []) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	var xs: Array = [x0]
	for i in range(1, nx):
		xs.append(lerpf(x0, x1, float(i) / nx))
	xs.append(x1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		for j in xs.size() - 1:
			var xa: float = xs[j]
			var xb: float = xs[j + 1]
			if not 0 in skip:
				b.quad(Vector3(xa, ya, z1), Vector3(xb, ya, z1), Vector3(xb, yb, z1), Vector3(xa, yb, z1), sh, Kit.N_NORTH)
			if not 1 in skip:
				b.quad(Vector3(xa, ya, z0), Vector3(xb, ya, z0), Vector3(xb, yb, z0), Vector3(xa, yb, z0), sh, Kit.N_SOUTH)
		if not 2 in skip:
			b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		if not 3 in skip:
			b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), sh, Kit.N_DOWN)
