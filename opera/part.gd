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

const EDGE_W := 1.2          ## the lighter corner strips: width on each face (m) (pass 5: 1.2, was 0.9) ...
const EDGE_O := 0.08         ## ... how far they stand proud ...
const EDGE_MIX := 0.55       ## ... and how far their colour leans toward Plan.EDGE (pass 5: 0.55, was 0.4)
const ARC_SEGS := 24         ## segments of the arch's half circle
const DRUM_SEGS := 14        ## segments of each of the drum's two arcs

var b
var cuts: Array = []         ## y levels where tall faces are cut (gradient stops, light zones)
var srcs: Array = []         ## the painted light sources (Light.area)
var srcs_low: Array = []     ## the same without the ones at L4 (they must not light the podium below)
var srcs_porch: Array = []   ## pass 5: under the marquee and on the terrace only the near sources (the doors,
                             ## the lamps, the box office, the lift, the marquee's edge): the arch light 30 m
                             ## up is shaded by the marquee, and its far tail painted the porch one even orange
var srcs_mid: Array = []     ## pass 5 fix round 1: above L4 + 40 (the arch light, the slit, the statue's rim)
var srcs_high: Array = []    ## ... above L4 + 104 (the slit, the statue's rim)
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
		# (pass 5 fix round 1: the glow over the marquee ends at L4 + 46, so the source sits lower)
		Light.area(Vector3(0, y4 + 37.0, gz), Vector3(0, 0, 1), Vector3(Plan.ARCH_HALF, 0, 0),
			Vector3(0, 7.0, 0), 0.9, 13.0, Vector2(0.7, 0.4), 0.3),
		# the fly slit's lit back panel (1.5 m inside the face), onto its jambs and the south face
		# round it: the source plane is behind the face plane, so the face is in front of it
		Light.area(Vector3(0, (Plan.slit_y0() + Plan.slit_y1()) * 0.5, -(Plan.FLY_D0 + Plan.SLIT_DEEP - 0.1)),
			Vector3(0, 0, 1), Vector3(Plan.SLIT_HALF, 0, 0), Vector3(0, (Plan.slit_y1() - Plan.slit_y0()) * 0.5, 0), 0.9, 9.0, Vector2(0.0, 1.0)),
		# the marquee's lit underside edge, down onto the terrace
		# (pass 5: 0.8 / reach 12 lit the whole terrace evenly; now a narrow warm band under the edge)
		Light.area(Vector3(0, Plan.marquee_y0() - 0.1, Plan.HALF + Plan.MARQUEE_OUT - 1.0), Vector3(0, -1, 0),
			Vector3(Plan.MARQUEE_HALF - 4.0, 0, 0), Vector3(0, 0, 0.8), 0.35, 4.5, Vector2(0.8, 0.0)),
		# the statue's rim light: a slim glow in the parapet in front of the plinth
		# (fix round: a shorter strip, dimmer: the plinth read as a lit pedestal)
		Light.area(Vector3(0, Plan.fly_top_y() + Plan.PARAPET_H, -(Plan.FLY_D0 - 1.0)),
			Vector3(0, 0.6, -0.8), Vector3(5, 0, 0), Vector3(0, 0, 0.4), 1.0, 14.0, Vector2(0.6, 0.0), 0.4),
	]
	srcs_low = [srcs[1], srcs[3]]
	# pass 3, THE RICH DOOR: the three open doors (the lobby's light falls out onto the porch floor,
	# the terrace, the posts' sides and the marquee's soffit), the two door lamps (down onto the
	# floor round them), the box office window, the lift portal's lit mouth
	var sz := -(Plan.GLASS_D - 0.3)
	for k in Plan.DOORS_OPEN:
		# pass 5: the leaves' height (4.4 m) and a short reach: hottest at the threshold and on the
		# jambs, gone 8-12 m out on the floor (was 0.85 / reach 6.5 over 11 m)
		srcs.append(Light.area(Vector3(Plan.door_x(k), y4 + 3.0, sz), Vector3(0, 0, 1), Vector3(Plan.DOOR_W * 0.5, 0, 0),
			Vector3(0, 3.0, 0), 1.0, 3.4, Vector2(0.3, 0.2), 0.7))
	for sx in [-1.0, 1.0]:
		srcs.append(Light.area(Vector3(sx * Plan.DOOR_LAMP_X, y4 + Plan.DOOR_LAMP_H - 1.6, -Plan.DOOR_LAMP_D), Vector3(0, -1, 0),
			Vector3(0.6, 0, 0), Vector3(0, 0, 0.6), 1.0, 4.2, Vector2.ZERO, 0.6))
	var nb := -Plan.HALF + Plan.LIFT_DEPTH     # the niche's back (d -52)
	srcs.append(Light.area(Vector3(-Plan.LIFT_X, y4 + 2.5, -nb + 0.1), Vector3(0, 0, 1), Vector3(2.4, 0, 0),
		Vector3(0, 1.2, 0), 1.1, 3.5))
	srcs.append(Light.area(Vector3(Plan.LIFT_X, y4 + 3.0, Plan.HALF - 0.6), Vector3(0, 0, 1), Vector3(Plan.LIFT_HW - 0.4, 0, 0),
		Vector3(0, 3.0, 0), 0.45, 3.5))
	srcs_porch = [srcs[2]] + srcs.slice(4)
	# pass 5 fix round 1 (build time): the near sources at L4 have reaches of 3.4 .. 4.5 m, so their
	# light is exactly 0 beyond 4.5 x reach (Light.CUT_B): above L4 + 40 no vertex needs them; above
	# L4 + 104 the arch light is gone too. Same values, fewer sources evaluated per vertex.
	srcs_mid = [srcs[0], srcs[1], srcs[3]]
	srcs_high = [srcs[1], srcs[3]]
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
			if k < Plan.REVEALS:
				box(minf(sx * (w + Plan.REVEAL), sx * h), maxf(sx * (w + Plan.REVEAL), sx * h), y4, sp, dr.x, dr.y, wc)
			else:
				var keep: Array = cuts
				cuts = _side_cuts()
				_side_channel_block(sx, w + Plan.REVEAL, y4, sp, dr)
				cuts = keep
		_ring(w, w + Plan.REVEAL, sp, dr.x, dr.y, Callable(self, "ring_col").bind(k))
		if k < Plan.REVEALS:
			_spandrel(w + Plan.REVEAL, sp, rtop, dr.x, dr.y)
		else:
			_spandrel(w + Plan.REVEAL, sp, rtop, dr.x, dr.y, h - Plan.SIDE_CH_DEEP)
			var keep2: Array = cuts
			cuts = _side_cuts()
			for sx in [-1.0, 1.0]:
				_side_channel_block(sx, h - Plan.SIDE_CH_DEEP, sp, rtop, dr, false)
			cuts = keep2
	# the screen's back: flat behind the parapet to d -40, then a steep (61 deg) stone slope down
	# to 390 at the drum (stone colour: it is seen from the hotel's upper floors)
	var d3 := Plan.ring_d(Plan.REVEALS)
	var pb := top - Plan.SCREEN_PITCH
	b.prism_x(PackedVector2Array([Vector2(d3.x, pb), Vector2(d3.y, pb),
		Vector2(d3.y - Plan.SCREEN_PITCH_D, top), Vector2(d3.x, top)]), -h, h, wc)
	# fix round after the public-face gate: the flat screen top (d -58 .. -40) read as a black band
	# from the air. A proud PARAPET with a coping along the front, and behind it a low pitched slate
	# roof rising to the drum (it runs into the drum's wall; beside the drum it ends in a stone step)
	var ax := Plan.ring_half(0)
	var pd0 := Plan.SCREEN_D0
	var pd1 := pd0 + Plan.SCREEN_PARAPET_T
	box(-ax, ax, top, top + Plan.SCREEN_PARAPET_H, pd0, pd1, Callable(self, "pier_col"), false)
	box(-ax, ax, top + Plan.SCREEN_PARAPET_H, top + Plan.SCREEN_PARAPET_H + 0.6, pd0 - 0.4, pd1 + 0.3, Callable(self, "edge_col"))
	var rb := d3.y - Plan.SCREEN_PITCH_D
	b.prism_x(PackedVector2Array([Vector2(pd1, top), Vector2(rb, top), Vector2(rb, top + Plan.SCREEN_ROOF_RISE),
		Vector2(pd1, top + Plan.SCREEN_PARAPET_H - 0.6)]), -ax, ax, Callable(self, "screen_roof_col"))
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
	# fix round after the public-face gate: the 36 x 8 grid, lit by sources standing in the door
	# screen, showed jagged black patches along the screen's foot (the floor right at a source's
	# plane gets almost no light, and 2.3 m cells interpolate that into triangles). The porch is
	# now a fine grid (~0.9 x 0.8 m) with a painted POOL fanning out of each open door (porch_col)
	# (and the black patches were really Z-FIGHTING: the podium's top faces (foot.gd) lie exactly at
	# L4 under the porch; the porch floor now lies PORCH_LIFT above them)
	var pc2 := Callable(self, "porch_col")
	var py := y4 + Plan.PORCH_LIFT
	_porch_grid(-r0, lx0, -h, dsc, py, pc2)
	_floor_grid(lx1, r0, -h, dsc, py, 4, 14, pc2)
	_floor_grid(lx0, lx1, slot_back, dsc, py, 8, 6, pc2)
	_floor_grid(-r0, r0, dsc, Plan.GLASS_D, py, 1, 1)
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
	# (pass 5 fix round 1: the run now stands on the back of a 6 m deep CHANNEL between two broad
	# full-height piers: the side face's one big form)
	# (build time: these full-height pieces take only the side faces' few gradient rows, _side_cuts():
	# no painted source reaches them, so the light zones' cuts round L4 are not needed here)
	var keep_cuts: Array = cuts
	cuts = _side_cuts()
	for sx in [-1.0, 1.0]:
		_side_channel_back(sx, y4 + Plan.SIDE_CH_SILL, top - Plan.SCREEN_PITCH)
		for pr in Plan.SIDE_PIERS:
			var xa: float = minf(sx * (h - 0.5), sx * (h + 1.2))
			var xb: float = maxf(sx * (h - 0.5), sx * (h + 1.2))
			_pylon(xa, xb, y4, top - 2.0, float(pr[0]), float(pr[1]))
	cuts = keep_cuts
	for sx in [-1.0, 1.0]:
		var sl: Array = Plan.SIDE_LIT[int(sx)]
		_run_on(Vector3(sx * (h - Plan.SIDE_CH_DEEP), 0, -Plan.SIDE_RUN_D), Vector3(0, 0, -1), Vector3(sx, 0, 0), Plan.SIDE_RUN_W,
			y4 + float(Plan.SIDE_RUN_Y[0]), y4 + float(Plan.SIDE_RUN_Y[1]), [[y4 + float(sl[0]), y4 + float(sl[1])]], 1.0)


## The few y levels of the side faces' height gradient (pass 5 fix round 1, build time).
func _side_cuts() -> Array:
	var y4 := Plan.door_y()
	return [y4 + Plan.SIDE_CH_SILL, y4 + 40.0, y4 + 72.0, Plan.spring_y(), y4 + 130.0, Plan.screen_top_y() - Plan.SCREEN_PITCH]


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


## Pass 5 fix round 1: the screen body's outer block on one side (sx), x from xi to the face,
## y0 .. y1, d dr: the inner part to the channel's back (HALF - SIDE_CH_DEEP) full depth, the outer
## part only either side of the channel (and under it the sill, when inner_part). The channel's
## back and walls are painted dark (side_ch_col).
func _side_channel_block(sx: float, xi: float, y0: float, y1: float, dr: Vector2, inner_part := true) -> void:
	var h := Plan.HALF
	var xb := h - Plan.SIDE_CH_DEEP
	var wc := Callable(self, "wall_col")
	var cc := Callable(self, "side_ch_col")
	var c0: float = Plan.SIDE_CH[0]
	var c1: float = Plan.SIDE_CH[1]
	var ox0: float = minf(sx * xb, sx * h)
	var ox1: float = maxf(sx * xb, sx * h)
	if inner_part:
		box(minf(sx * xi, sx * xb), maxf(sx * xi, sx * xb), y0, y1, dr.x, dr.y, wc)
		var ys := y0 + Plan.SIDE_CH_SILL
		box(ox0, ox1, y0, ys, c0, c1, wc)
		box(ox0, ox1, ys, y1, dr.x, c0, cc)
		box(ox0, ox1, ys, y1, c1, dr.y, cc)
	else:
		box(ox0, ox1, y0, y1, dr.x, c0, cc)
		box(ox0, ox1, y0, y1, c1, dr.y, cc)


## The channel's back: a dark painted skin 3 cm proud of the inner block and the spandrel (one
## strip per side, cut at the building's y levels for the gradient), from the sill to the roof.
func _side_channel_back(sx: float, y0: float, y1: float) -> void:
	var x := sx * (Plan.HALF - Plan.SIDE_CH_DEEP + 0.03)
	var za := -float(Plan.SIDE_CH[0])
	var zb := -float(Plan.SIDE_CH[1])
	var nn: Vector3 = Kit.N_EAST if sx > 0.0 else Kit.N_WEST
	var bc := Callable(self, "side_back_col")
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		if sx > 0.0:
			b.quad(Vector3(x, ya, za), Vector3(x, ya, zb), Vector3(x, yb, zb), Vector3(x, yb, za), bc, nn)
		else:
			b.quad(Vector3(x, ya, zb), Vector3(x, ya, za), Vector3(x, yb, za), Vector3(x, yb, zb), bc, nn)


## The channel's back: the stone pulled hard toward DEEP (a deep reveal that stays dark).
func side_back_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.WALL_X, p, n).lerp(Plan.DEEP, 0.72)


## The channel's two walls dark; every other face of the outer blocks is the wall's stone.
func side_ch_col(p: Vector3, n: Vector3) -> Color:
	var d := -p.z
	var in_ch: bool = d > float(Plan.SIDE_CH[0]) - 0.05 and d < float(Plan.SIDE_CH[1]) + 0.05
	if absf(n.z) > 0.5 and in_ch:
		return Plan.stone_col(Plan.WALL, p, n).lerp(Plan.DEEP, 0.5)
	return wall_col(p, n)


## The stone above the springing outside radius r, to the top, x -HALF .. HALF (or -xo .. xo).
func _spandrel(r: float, sp: float, top: float, d0: float, d1: float, xo := -1.0) -> void:
	var h := Plan.HALF if xo < 0.0 else xo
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
	var ys: Array = [y4, y4 + 6.0, y4 + 14.0, y4 + 24.0, y4 + 30.0, y4 + 34.0, y4 + 40.0, y4 + 46.0, y4 + 50.0,
		y4 + 52.0, y4 + 58.0, y4 + 72.0, y4 + 88.0, sp]
	var n := Vector3(0, 0, 1)
	var gc := Callable(self, "glass_shade")
	# pass 5: columns too, so the warm depth falls off toward the jambs (one glow on the axis)
	var xs: Array = [-r, -28.0, -20.0, -13.0, -7.0, 0.0, 7.0, 13.0, 20.0, 28.0, r]
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		for j in xs.size() - 1:
			var xa: float = xs[j]
			var xb: float = xs[j + 1]
			b.quad(Vector3(xa, ya, z), Vector3(xb, ya, z), Vector3(xb, yb, z), Vector3(xa, yb, z), gc, n)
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
	var mc := Callable(self, "bar_col")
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
##   UPPER: from inside the solid screen top (drum_upper_y()) to drum_top_y(), the circle clipped
##          only by the fly tower: its front bulges out over the screen's roof, so the curved wall
##          rises CLEAR of the screen (28 m from the front, more from the corners) and fills the
##          screen's roof; a proud cornice band and a lid pitched up to the fly tower (DEEP).
## Box-corridor slits round each flank (Plan.DRUM_SLITS), the middle one of each side lit.
func _drum() -> void:
	var y4 := Plan.door_y()
	var yu := Plan.drum_upper_y()
	var dc := Callable(self, "drum_col")
	# lower drum (hidden behind the screen and the taluses)
	# (banded: its flanks show above the taluses, where the slits stand at x +-40, d -7)
	var lo := _drum_plan(Plan.DRUM_R, true)
	var sy := Plan.drum_slit_y()
	var flank: Array = [y4, y4 + Plan.FLANK_IN_H - 8.0, sy.x - 6.0, sy.x + 22.0, yu]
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
	_drum_lid(lid)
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


## The drum's lid (fix round after the public-face gate: an 80 m oval of plain slate read as an
## empty flat disc from the air). Now a roof at the whole drum's scale: LID_SEGS lean-to segments
## fanned from the fly tower's face, every other one a step lighter, a broad standing seam between
## each two; at the fly tower's face the auditorium's VENT HOUSE, a low blunt half drum with dark
## louvres, from which the lit fly slit rises (the axis: arch, marquee, drum, vents, slit, statue).
func _drum_lid(lid: PackedVector3Array) -> void:
	var cd := Plan.FLY_D0
	var cy := Plan.drum_lid_y(cd)
	var c := Vector3(0.0, cy, -cd)
	var n := lid.size() - 1
	var segs := Plan.LID_SEGS
	var up := _up(lid)
	for k in segs:
		var i0 := int(round(float(n) * k / segs))
		var i1 := int(round(float(n) * (k + 1) / segs))
		var wedge := PackedVector3Array([c])
		for i in range(i0, i1 + 1):
			wedge.append(lid[i])
		b.poly(wedge, Callable(self, "lid_col").bind(0.05 if k % 2 == 0 else -0.05), up)
	# the seams: broad ribs along the wedge borders, from the vent house to the cornice
	var vr := Plan.VENT_R
	var sc := Callable(self, "seam_col")
	for k in range(1, segs):
		var q: Vector3 = lid[int(round(float(n) * k / segs))]
		var dir := Vector2(q.x, -q.z - cd)
		var ln := dir.length()
		if ln < vr + 2.0:
			continue
		dir /= ln
		var a2 := Vector2(0.0, cd) + dir * (vr - 0.5)
		var e2 := Vector2(0.0, cd) + dir * (ln - 0.6)
		var a := Vector3(a2.x, Plan.drum_lid_y(a2.y) + 0.55, -a2.y)
		var e := Vector3(e2.x, Plan.drum_lid_y(e2.y) + 0.55, -e2.y)
		b.beam(a, e, 1.6, 1.4, sc)
	# the vent house: a half drum r VENT_R against the fly tower's face, VENT_H over the lid there
	var vy0 := Plan.drum_lid_y(cd - vr) - 1.0
	var vy1 := cy + Plan.VENT_H
	var plan := PackedVector2Array()
	var vs := 16
	for i in vs + 1:
		var ang := PI * float(i) / vs
		plan.append(Vector2(vr * cos(ang), cd - vr * sin(ang)))
	b.prism_y(plan, vy0, vy1, Callable(self, "vent_col"), false)
	# a coping band proud of it, and its louvres: dark vertical slots round the curve
	var cplan := PackedVector2Array()
	for i in vs + 1:
		var ang := PI * float(i) / vs
		cplan.append(Vector2((vr + 0.8) * cos(ang), cd - (vr + 0.8) * sin(ang)))
	var cy1 := vy1 + 0.05
	b.prism_y(cplan, vy1 - 1.6, cy1, Callable(self, "pier_col"), false)
	# its slate top over the whole half drum, and the coping's underside ring (closed shell)
	var vtop := PackedVector3Array()
	for q in cplan:
		vtop.append(Vector3(q.x, cy1, -q.y))
	b.poly(vtop, Callable(self, "lid_col").bind(0.12), Vector3.UP)
	for i in vs:
		var a0: Vector2 = plan[i]
		var a1: Vector2 = plan[i + 1]
		var c0: Vector2 = cplan[i]
		var c1: Vector2 = cplan[i + 1]
		var yb := vy1 - 1.6
		b.quad(Vector3(a0.x, yb, -a0.y), Vector3(c0.x, yb, -c0.y), Vector3(c1.x, yb, -c1.y), Vector3(a1.x, yb, -a1.y), Plan.DEEP, Vector3.DOWN)
	for i in range(1, vs, 2):
		var ang := PI * (float(i) + 0.5) / vs
		var ang2 := PI * (float(i) - 0.5) / vs
		var am := (ang + ang2) * 0.5
		var hw := 0.32
		var pa := Vector2(vr * cos(lerpf(am, ang, hw)), cd - vr * sin(lerpf(am, ang, hw))) * 1.0
		var pb := Vector2(vr * cos(lerpf(am, ang2, hw)), cd - vr * sin(lerpf(am, ang2, hw)))
		var nn := Vector3(cos(am), 0.0, sin(am)) * 0.06
		var ya := Plan.drum_lid_y(cd - vr * sin(am)) + 1.0
		var yb := vy1 - 2.4
		if yb - ya < 1.0:
			continue
		b.quad(Vector3(pa.x, ya, -pa.y) + nn, Vector3(pb.x, ya, -pb.y) + nn, Vector3(pb.x, yb, -pb.y) + nn,
			Vector3(pa.x, yb, -pa.y) + nn, Plan.RECESS, nn.normalized())


## The slits on both flanks: a run of glass between two proud piers, tangent to the curve.
func _drum_slits() -> void:
	var y4 := Plan.door_y()
	var ya := Plan.drum_slit_y().x
	var yb := Plan.drum_slit_y().y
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
	_fly_face_piers(y4, hb)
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


## Pass 5: the fly tower's faces, one composition each: broad piers proud of the face between deep
## channels whose backs stay dark, all running up into the heavy head band. North: from L4 (the
## sheer back); east / west: from just under the wings' slope; south: from just under the drum's
## lid (the slit in the middle, the piers take its glow). No small relief, no lit band.
func _fly_face_piers(y4: float, hb: float) -> void:
	var fh := Plan.FLY_HALF
	var o := Plan.FLY_FACE_OUT
	var d0 := Plan.FLY_D0
	var d1 := Plan.FLY_D1
	var y_ew := Plan.stage_eave_y() + Plan.STAGE_RISE - 12.0
	var y_s := Plan.drum_lid_y(d0) - 6.0
	var fc := Callable(self, "fly_face_col")
	var pc := Callable(self, "pier_col")
	var cc := Callable(self, "channel_col")
	# spans: piers; channels are the gaps between them and the corner piers (and the N channel / slit)
	for sx in [-1.0, 1.0]:
		for sp in Plan.FLY_PIERS_SN:
			var xa: float = minf(sx * float(sp[0]), sx * float(sp[1]))
			var xb: float = maxf(sx * float(sp[0]), sx * float(sp[1]))
			box(xa, xb, y4, hb, d1, d1 + o, pc, false, true)                  # north
			box(xa, xb, y_s, hb, d0 - o, d0, fc, false, true)                # south
		for sp in Plan.FLY_PIERS_EW:
			var e0: float = minf(sx * fh, sx * (fh + o))
			var e1: float = maxf(sx * fh, sx * (fh + o))
			box(e0, e1, y_ew, hb, float(sp[0]), float(sp[1]), pc, false, true)
	# the channels' backs: dark painted strips on the body's face between the piers
	var gaps_sn: Array = [[14.5, 17.5], [26.0, fh - Plan.FLY_PIER_W]]
	var gaps_ew: Array = [[d0 + Plan.FLY_PIER_W, 22.0], [33.5, 36.5], [50.0, d1 - Plan.FLY_PIER_W]]
	var e := 0.03
	for sx in [-1.0, 1.0]:
		for g in gaps_sn:
			var xa: float = minf(sx * float(g[0]), sx * float(g[1]))
			var xb: float = maxf(sx * float(g[0]), sx * float(g[1]))
			b.quad(Vector3(xb, y4, -(d1 + e)), Vector3(xa, y4, -(d1 + e)), Vector3(xa, hb, -(d1 + e)), Vector3(xb, hb, -(d1 + e)), cc, Kit.N_NORTH)
			b.quad(Vector3(xa, y_s, -(d0 - e)), Vector3(xb, y_s, -(d0 - e)), Vector3(xb, hb, -(d0 - e)), Vector3(xa, hb, -(d0 - e)), cc, Kit.N_SOUTH)
		for g in gaps_ew:
			var x: float = sx * (fh + e)
			var za: float = -float(g[0])
			var zb: float = -float(g[1])
			var nn: Vector3 = Kit.N_EAST if sx > 0.0 else Kit.N_WEST
			if sx > 0.0:
				b.quad(Vector3(x, y_ew, za), Vector3(x, y_ew, zb), Vector3(x, hb, zb), Vector3(x, hb, za), cc, nn)
			else:
				b.quad(Vector3(x, y_ew, zb), Vector3(x, y_ew, za), Vector3(x, hb, za), Vector3(x, hb, zb), cc, nn)


## A channel's back: the face's stone pulled toward DEEP (a deep reveal that stays dark), lighter high.
func channel_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.6)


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


## APOLLO on a 6 m plinth 20 m wide on the fly tower's front edge. Pass 5 (from the east the raised
## arm and the lyre's horn read as two fingers of a raised hand): the arm is LOWERED. He stands as
## one robed mass, a CLOAK falling from the shoulders to the plinth behind him (from the east the
## body reads as a broad robed trapezoid), and holds a big KITHARA upright against his left side,
## its plane facing south: from the south its U and the sky through it stand clear beside the body;
## from the east it lies edge-on inside the body's outline. His right forearm crosses to the strings.
## A silhouette, not a model: bronze-dark, rim-lit.
func _statue(ft: float) -> void:
	var sc := Callable(self, "statue_col")
	var d := Plan.STATUE_D
	var y0 := ft + Plan.PLINTH_H
	var ph := Plan.PLINTH_HALF
	var plc := Callable(self, "plinth_col")
	# plinth: a broad block with a step
	box(-ph, ph, ft, y0 - 2.0, Plan.FLY_D0 + 0.5, Plan.FLY_D0 + 14.0, plc)
	box(-ph + 2.0, ph - 2.0, y0 - 2.0, y0, Plan.FLY_D0 + 2.0, Plan.FLY_D0 + 12.5, plc)
	# pass 5 fix round 1, THE FAR FOCAL: one compact hot glow in the plinth's face over the parapet,
	# on the axis over the fly slit (the slit and it make one warm line up to the statue's feet)
	var pg := Plan.PLINTH_GLOW
	var pz := -(Plan.FLY_D0 + 0.5) + 0.04
	b.view_origin = Vector3(0, ft, pz + 1000.0)
	b.quad(Vector3(-pg[0], ft + pg[1], pz), Vector3(pg[0], ft + pg[1], pz), Vector3(pg[0], ft + pg[2], pz),
		Vector3(-pg[0], ft + pg[2], pz), Callable(self, "plinth_glow_col").bind(ft + pg[1], ft + pg[2]), Vector3(0, 0, 1))
	_halo(Vector3(0, ft + (pg[1] + pg[2]) * 0.5, pz + 0.3), 4.5, Plan.LIT, 0.55)
	var q := func(x0: float, x1: float, y: float, da: float, db: float) -> PackedVector3Array:
		return PackedVector3Array([Vector3(x0, y, -(d + da)), Vector3(x1, y, -(d + da)), Vector3(x1, y, -(d + db)), Vector3(x0, y, -(d + db))])
	# the robe: wide at the hem, tapering to the waist
	var lo: PackedVector3Array = q.call(-6.6, 6.6, y0, -4.0, 3.0)
	var hi: PackedVector3Array = q.call(-5.0, 5.0, y0 + 18.0, -2.8, 2.6)
	b.loft(hi, lo, sc, true)
	# the torso to the shoulders, 15.6 m across
	var sh: PackedVector3Array = q.call(-7.8, 7.8, y0 + 27.0, -2.8, 2.8)
	b.loft(sh, hi, sc, true)
	# the CLOAK: one broad TRAPEZOID from the shoulders' back down onto the plinth's lower step
	# (fix round 1: wider at the foot, so from any side the body is one robed mass)
	var cl0: PackedVector3Array = q.call(-9.8, 9.8, y0 - 2.0, 0.5, 6.5)
	var cl1: PackedVector3Array = q.call(-7.6, 7.6, y0 + 26.5, 1.2, 3.6)
	b.loft(cl1, cl0, sc, true)
	# the HEAD (fix round 1: it read as a cube): a short neck, then a chamfered octagon tapering
	# to the crown and leaning a little forward; blunt and faceless, large enough for 600 m
	box(-1.7, 1.7, y0 + 26.5, y0 + 28.6, d - 1.5, d + 1.5, sc)
	var oct := func(cx: float, cdd: float, y: float, hx: float, hd: float, ch: float) -> PackedVector3Array:
		var o := PackedVector3Array()
		for pt in [Vector2(-hx + ch, -hd), Vector2(hx - ch, -hd), Vector2(hx, -hd + ch), Vector2(hx, hd - ch),
				Vector2(hx - ch, hd), Vector2(-hx + ch, hd), Vector2(-hx, hd - ch), Vector2(-hx, -hd + ch)]:
			o.append(Vector3(cx + pt.x, y, -(cdd + pt.y)))
		return o
	var h0: PackedVector3Array = oct.call(0.0, d + 0.2, y0 + 28.4, 2.3, 2.5, 0.9)
	var h1: PackedVector3Array = oct.call(0.0, d - 0.3, y0 + 32.0, 2.4, 2.6, 1.0)
	var h2: PackedVector3Array = oct.call(0.0, d - 0.7, y0 + 34.6, 1.7, 2.0, 0.8)
	b.loft(h1, h0, sc, true)
	b.loft(h2, h1, sc, true)
	# the KITHARA (fix round 1: it read as a ladder / a rectangle, and edge-on from the east): drawn
	# as a LYRE, a broad sound box with a dipping top, two horns bowing OUT and flaring at the tips,
	# a yoke between them, so the sky shows through a U; its plane turned to face SOUTH-EAST (the
	# city's views of him come from the south-east, 35 .. 55 deg off his axis), held out at his
	# left side so the U clears the body's outline
	_lyre(sc)
	var ly: Array = Plan.APOLLO_LYRE
	var lo3 := Vector3(float(ly[0]), y0 + float(ly[2]), -(d + float(ly[1])))
	var lu := Vector3(cos(float(ly[3])), 0, -sin(float(ly[3])))     # along the lyre (east and north)
	# the left arm from the shoulder down to the lyre's near horn (it holds it at his side)
	b.beam(Vector3(6.6, y0 + 25.5, -d), lo3 + lu * -5.6 + Vector3(0, 10.0, 0), 3.0, 3.0, sc)
	# the right arm: down the side, the forearm across the body to the strings
	var elbow := Vector3(-6.4, y0 + 15.5, -(d - 1.0))
	b.beam(Vector3(-6.4, y0 + 25.5, -d), elbow, 3.0, 3.0, sc)
	b.beam(elbow, lo3 + lu * -3.0 + Vector3(0, 6.0, 0), 2.6, 2.6, sc)
	# the parapet glow strip that rim-lights him
	var gy := ft + Plan.PARAPET_H + 0.06
	var gz0 := -(Plan.FLY_D0 + 0.3)
	var gz1 := -(Plan.FLY_D0 + 1.2)
	b.quad(Vector3(-5, gy, gz0), Vector3(5, gy, gz0), Vector3(5, gy, gz1), Vector3(-5, gy, gz1), Plan.LIT, Vector3.UP)


## APOLLO's lyre (pass 5 fix round 1): flat pieces in the lyre's own plane (s along it, v up),
## each a closed prism LYRE_T thick: the sound box (a dipping top: the U's round foot), two horns
## (bands bowing out, flaring at the tips), the yoke between the horns. Placed by Plan.APOLLO_LYRE.
const LYRE_T := 1.8
const LYRE_BOX := [Vector2(-4.4, 0.0), Vector2(4.4, 0.0), Vector2(5.4, 0.9), Vector2(5.7, 3.7), Vector2(3.0, 3.1),
	Vector2(0.0, 2.7), Vector2(-3.0, 3.1), Vector2(-5.7, 3.7), Vector2(-5.4, 0.9)]
const LYRE_HORN := [Vector2(4.5, 2.6), Vector2(6.0, 7.5), Vector2(6.7, 12.0), Vector2(6.1, 15.8), Vector2(7.0, 19.6)]
const LYRE_HORN_HW := 1.05
const LYRE_YOKE := [-6.3, 6.3, 15.6, 17.3]
func _lyre(sc: Callable) -> void:
	var ly: Array = Plan.APOLLO_LYRE
	var y0 := Plan.fly_top_y() + Plan.PLINTH_H
	var o := Vector3(float(ly[0]), y0 + float(ly[2]), -(Plan.STATUE_D + float(ly[1])))
	var a := float(ly[3])
	var u := Vector3(cos(a), 0, -sin(a))
	var n := Vector3(sin(a), 0, cos(a))
	var put := func(pts: Array) -> void:
		var f := PackedVector3Array()
		var bk := PackedVector3Array()
		for q: Vector2 in pts:
			var p: Vector3 = o + u * q.x + Vector3(0, q.y, 0)
			f.append(p + n * (LYRE_T * 0.5))
			bk.append(p - n * (LYRE_T * 0.5))
		b.loft(f, bk, sc, true)
	put.call(LYRE_BOX)
	for s in [-1.0, 1.0]:
		var band: Array = []
		for c: Vector2 in LYRE_HORN:
			band.append(Vector2(s * c.x + LYRE_HORN_HW, c.y))
		for i in range(LYRE_HORN.size() - 1, -1, -1):
			var c: Vector2 = LYRE_HORN[i]
			band.append(Vector2(s * c.x - LYRE_HORN_HW, c.y))
		put.call(band)
	put.call([Vector2(LYRE_YOKE[0], LYRE_YOKE[2]), Vector2(LYRE_YOKE[1], LYRE_YOKE[2]), Vector2(LYRE_YOKE[1], LYRE_YOKE[3]),
		Vector2(LYRE_YOKE[0], LYRE_YOKE[3])])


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
## Fix round after the public-face gate: the stone base read as a pale floating panel and the
## lantern as a glowing cube. Now all dark bronze: a stepped foot, a slim shaft, a collar, a slim
## lantern, a cap that overhangs and a short finial.
func _lamp(x: float, d: float, y: float, h: float) -> void:
	var z := -d
	var rc := Callable(self, "rail_col")
	box(x - 0.62, x + 0.62, y, y + 0.32, d - 0.62, d + 0.62, rc)
	box(x - 0.42, x + 0.42, y + 0.32, y + 1.1, d - 0.42, d + 0.42, rc)
	box(x - 0.26, x + 0.26, y + 1.1, y + 1.5, d - 0.26, d + 0.26, rc)
	var lb := y + h - 2.7
	var lt := y + h - 0.75
	box(x - 0.15, x + 0.15, y + 1.5, lb, d - 0.15, d + 0.15, rc)
	box(x - 0.34, x + 0.34, lb - 0.25, lb, d - 0.34, d + 0.34, rc)
	var lc := Callable(self, "lantern_col").bind(lb, lt)
	box(x - 0.27, x + 0.27, lb, lt, d - 0.27, d + 0.27, lc)
	box(x - 0.5, x + 0.5, lt, lt + 0.22, d - 0.5, d + 0.5, rc)
	box(x - 0.3, x + 0.3, lt + 0.22, lt + 0.48, d - 0.3, d + 0.3, rc)
	box(x - 0.07, x + 0.07, lt + 0.48, y + h, d - 0.07, d + 0.07, rc)
	_halo(Vector3(x, (lb + lt) * 0.5, z), 1.7, Plan.LIT, 0.5)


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


## Pass 5 fix round 1 (build time, as police/regions/foot.gd): the porch floor is cut fine (~0.9 x
## 0.85 m, the old 92 x 14 grid's cells) only where a source reaches it: the open doors' pools
## (|x| < 17) and the box office (x -39 +- 6); elsewhere 3 m columns in 4 rows (it is dark there).
func _porch_grid(x0: float, x1: float, d0: float, d1: float, y: float, fc: Callable) -> void:
	var fine_cw := (x1 - x0) / 92.0
	var spans: Array = [[x0, -45.0, false], [-45.0, -33.0, true], [-33.0, -17.0, false], [-17.0, 17.0, true], [17.0, x1, false]]
	for s in spans:
		var a: float = maxf(float(s[0]), x0)
		var e: float = minf(float(s[1]), x1)
		if e - a < 0.05:
			continue
		if bool(s[2]):
			_floor_grid(a, e, d0, d1, y, maxi(1, int(round((e - a) / fine_cw))), 14, fc)
		else:
			_floor_grid(a, e, d0, d1, y, maxi(1, int(round((e - a) / 3.0))), 4, fc)


## A floor at y as a lit grid (the warm light of the sources falls on it), DEEP where unlit.
func _floor_grid(x0: float, x1: float, d0: float, d1: float, y: float, nx: int, nd: int, fc: Callable = Callable()) -> void:
	if not fc.is_valid():
		fc = Callable(self, "floor_col")
	for i in nx:
		for j in nd:
			var xa := lerpf(x0, x1, float(i) / nx)
			var xb := lerpf(x0, x1, float(i + 1) / nx)
			var za := -lerpf(d0, d1, float(j) / nd)
			var zb := -lerpf(d0, d1, float(j + 1) / nd)
			b.quad(Vector3(xa, y, za), Vector3(xb, y, za), Vector3(xb, y, zb), Vector3(xa, y, zb), fc, Vector3.UP)


# ---- colours ----------------------------------------------------------------------------------

func _s(p: Vector3) -> Array:
	if p.y <= y_cut + 0.01:
		return srcs_low
	if p.y > Plan.door_y() + 104.0:
		return srcs_high
	if p.y > Plan.door_y() + 40.0:
		return srcs_mid
	var d := -p.z
	if p.y < Plan.marquee_y0() - 0.05 and d < Plan.GLASS_D + 0.05 and d > -Plan.HALF - Plan.TERRACE_OUT - 0.5 \
			and absf(p.x) < Plan.ring_half(0) + 0.5:
		return srcs_porch
	return srcs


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
func lid_col(p: Vector3, n: Vector3, tone := 0.0) -> Color:
	var d0 := Plan.DRUM_C_D - Plan.DRUM_R
	var t := clampf((-p.z - d0) / (Plan.FLY_D0 - d0), 0.0, 1.0)
	var stone := Plan.WALL.lerp(Plan.TEAL, Light._ramp(Plan.teal_ramp(), p.y))
	var c := stone.lerp(Plan.DEEP, clampf(0.45 - 0.25 * t - tone, 0.0, 1.0))
	return Light.lit(c, p, n, _s(p))


## The lid's standing seams: the wall's stone, a step lighter than the slate, so they draw the fan.
func seam_col(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return Plan.DEEP
	var stone := Plan.PIER.lerp(Plan.TEAL, Light._ramp(Plan.teal_ramp(), p.y))
	return Light.lit(stone.lerp(Plan.EDGE, 0.12 if n.y > 0.5 else 0.0), p, n, _s(p))


## The vent house: pier stone on its curve, a slate top (never a black lid).
func vent_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return lid_col(p, n, 0.1)
	return pier_col(p, n)


## The screen's roof behind its parapet: slate on the slope (seen from the air), stone elsewhere.
func screen_roof_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		var stone := Plan.WALL.lerp(Plan.TEAL, Light._ramp(Plan.teal_ramp(), p.y))
		return Light.lit(stone.lerp(Plan.DEEP, 0.32), p, n, _s(p))
	return wall_col(p, n)


## Apollo's plinth: stone, only a little of the rim light (it read as a lit pedestal).
func plinth_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return Light.lit(Plan.stone_col(base, p, n), p, n, _s(p), 0.3)


## The arch glass's bars: stone where the lit glass lights them, dark on dark above it.
func bar_col(p: Vector3, n: Vector3) -> Color:
	var c := pier_col(p, n)
	var t := smoothstep(Plan.door_y() + 46.0, Plan.door_y() + 66.0, p.y)
	c = c.lerp(Plan.GLASS_DARK.lerp(Plan.PIER, 0.25), t * 0.9)
	# pass 5: in the warm depth over the marquee the bars take the glow (warm-edged, low contrast),
	# so the glass reads as one warm depth, not a row of tall lit panes between dark bars
	var w := 1.0 - smoothstep(Plan.door_y() + 34.0, Plan.door_y() + 46.0, p.y)
	return c.lerp(Plan.LIT_LOW.darkened(0.3), w * 0.75)


## The fly tower's south face (and the slit's jambs): stone plus the slit's glow round it.
func fly_face_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(wall_col(p, n), 1.0, slit_spill, p, n)


func recess_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.RECESS


## The porch floor in the arch's foot: the sources' light plus a soft painted pool out of each
## open door, widening as it leaves the door screen (smooth: no light-box edges on the floor).
func porch_col(p: Vector3, n: Vector3) -> Color:
	if n.y <= 0.5:
		return pier_col(p, n)
	var face := Plan.GLASS_D - Plan.SCREEN_T
	var out := maxf(face - (-p.z), 0.0)
	var pool := 0.0
	for k in Plan.DOORS_OPEN:
		# pass 5: a narrower fan that dies within ~9 m, so the stone between the pools stays dark
		var w := Plan.DOOR_W * 0.5 + 0.2 + out * 0.22
		var ax := absf(p.x - Plan.door_x(k)) / w
		pool += 1.1 * pow(1.0 - smoothstep(0.0, 1.0, out / 10.0), 1.4) * (1.0 - smoothstep(0.5, 1.0, ax))
	return Light.add(Plan.DEEP, Light.k_at(_s(p), p, n) + minf(pool, 1.0))


func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Light.lit(Plan.DEEP, p, n, _s(p))
	return pier_col(p, n)


func glass_shade(p: Vector3, _n: Vector3) -> Color:
	return Plan.glass_col(p.y, p.x)


## Pass 5 fix round 1: hotter (the far focal high on the axis): hot over its lower half, warm above.
func slit_shade(p: Vector3, _n: Vector3) -> Color:
	var t := clampf((p.y - Plan.slit_y0()) / (Plan.slit_y1() - Plan.slit_y0()), 0.0, 1.0)
	return Plan.LIT_HOT.lerp(Plan.LIT, smoothstep(0.35, 0.8, t)).lerp(Plan.LIT_LOW, smoothstep(0.85, 1.0, t) * 0.5)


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


## Pass 5 fix round 1 (head pose: the statue merged with a fog-lit tower behind it): the darkest
## mass on the skyline, DEEP-bronze, with only a thin cool lift on the faces turned to the sky
## light (its edges against the sky) and the warm rim from the parapet glow low on the front.
func statue_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.BRONZE.lerp(Plan.DEEP, 0.45)
	if n.y < -0.5:
		c = Plan.DEEP
	elif n.y < 0.5:
		c = Light.stone(c, n, p.y, [], 1.0, 0.9)
	# fix round: a rim, not a lit front (the robe's lit front read as a goblet on a pedestal)
	return Light.lit(c, p, n, _s(p), 0.22, 0.2)


## The plinth's glow panel: hot at the foot, warm at the top.
func plinth_glow_col(p: Vector3, _n: Vector3, y0: float, y1: float) -> Color:
	return Plan.LIT_HOT.lerp(Plan.LIT, clampf((p.y - y0) / (y1 - y0), 0.0, 1.0))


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
