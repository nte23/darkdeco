extends RefCounted
## ESTREL & CIE, PASS 1: THE MASSING. The real silhouette of the whole building, ground to lid, from
## auction/plan.gd: the chamfered trunk on its buttresses, the chamfered podium with its giant pier
## rhythm and dark chamfer channels, the body set back for the west terrace, the rim skirts, the
## lead roofs pitched up to the octagonal lantern, the lift tower with its dark slot, the door's
## stepped frame as plain nested recesses, the four chamfer slits, the jeweller's shop recess, the
## armoured dock mouth, the terrace with its parapet and the two vitrines, ESTREL on the sign band.
## Painted stone from the first frame (Plan.stone_col: the shared gradient, DEEP on faces looking
## up or down, thin lighter edges on every convex corner) and painted light (tower/light.gd area
## sources) from the few big lit things. No windows, ornament or figures yet.
##
## SPLITTING (pass 2 on): the sections below are marked PODIUM / BODY / ROOF / FRONT (plan.gd
## DESIGN "parts and seams"). Move each into its own region file with a copy of the helpers at the
## bottom, list the files in scene.gd REGIONS instead of "massing", and delete this file. The light
## sources (_lights) are shared: every part that paints stone near a source needs the same list.
##
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://auction/plan.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.06         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.42       ## ... and how far their colour leans toward Plan.EDGE
const MAX_CELLS := 260       ## a lit face is cut into at most this many cells
const UP := Vector3.UP

var b
var cuts: Array = []         ## y levels where vertical faces are cut, so the gradient is exact
var srcs: Array = []         ## painted light sources (Light.area)
var _near: Array = []        ## the sources near the face being emitted (set by rect())


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	_lights()

	# ---- PODIUM: ground_y() .. entry_y()  (regions/podium.gd) ---------------------------------
	_trunk()
	_podium()

	# ---- BODY: entry_y() .. top_y()  (regions/body.gd) ----------------------------------------
	_body()
	_skirts()
	_lift_tower()

	# ---- ROOF: top_y() .. lid_y1()  (regions/roof.gd) -----------------------------------------
	_roof()
	_lantern()

	# ---- FRONT: the add-ons  (regions/front.gd) -----------------------------------------------
	_terrace()
	_vitrines()
	_shop_ledge()
	_dock()
	_sign()


# ===========================================================================================
# light sources

func _lights() -> void:
	srcs = []
	var ey := Plan.entry_y()
	# the four chamfer slits: at the back of their reveals, long slots (each point lights its own
	# stretch of the reveal)
	var bo := Plan.body_outline()
	for i in [1, 3, 5, 7]:
		var fr := frame(bo[i], bo[(i + 1) % 8])
		var tc: float = fr[3] * 0.5
		var o := -(Plan.SLIT_REVEAL_DEEP + Plan.SLIT_DEEP) + 0.05
		var c: Vector3 = fr[0] + fr[1] * tc + fr[2] * o + UP * (ey + (Plan.SLIT_Y0 + Plan.SLIT_Y1) * 0.5)
		srcs.append(Light.area(c, fr[2], fr[1] * Plan.SLIT_W * 0.5, UP * (Plan.SLIT_Y1 - Plan.SLIT_Y0) * 0.5, 1.25, 4.5, Vector2(0.3, 1.0)))
	# the salon window and the door at the back of the stepped frame
	var zb := -Plan.BODY_D0 - Plan.REVEAL * Plan.REVEALS + 0.05
	srcs.append(Light.area(Vector3(0, ey + Plan.SALON_Y0 + Plan.SALON_H * 0.5, zb), Vector3(0, 0, 1), Vector3(Plan.SALON_W * 0.5, 0, 0), Vector3(0, Plan.SALON_H * 0.5, 0), 1.1, 8.0, Vector2(0.4, 0.4)))
	srcs.append(Light.area(Vector3(0, ey + Plan.DOOR_H * 0.5, zb), Vector3(0, 0, 1), Vector3(Plan.DOOR_W * 0.5, 0, 0), Vector3(0, Plan.DOOR_H * 0.5, 0), 0.9, 7.0, Vector2(0.3, 0.3)))
	# the sign band round ESTREL
	var sw := Letters.width(Plan.NAME, Plan.SIGN_LETTER)
	srcs.append(Light.area(Vector3(0, Plan.sign_y0() + Plan.SIGN_LETTER * 0.5, -Plan.BODY_D0 + 0.3), Vector3(0, 0, 1), Vector3(sw * 0.5, 0, 0), Vector3(0, Plan.SIGN_LETTER * 0.5, 0), 0.45, 4.0, Vector2(1.0, 0.5)))
	# the jeweller's shopfront
	var sy := Plan.shop_y()
	srcs.append(Light.area(Vector3(0, sy + 1.0 + Plan.SHOP_H * 0.5, Plan.HALF_PODIUM - Plan.SHOP_RECESS_DEEP + 0.05), Vector3(0, 0, 1), Vector3(Plan.SHOP_W * 0.5, 0, 0), Vector3(0, Plan.SHOP_H * 0.5, 0), 1.0, 6.0, Vector2(0.5, 0.3)))
	# the dock mouth's glowing back wall
	var dy := Plan.dock_y()
	srcs.append(Light.area(Vector3(-Plan.HALF_PODIUM + Plan.MOUTH_DEEP - 0.05, dy + Plan.MOUTH_H * 0.45, 0), Vector3(-1, 0, 0), Vector3(0, 0, Plan.MOUTH_W * 0.5 - 1.0), Vector3(0, Plan.MOUTH_H * 0.4, 0), 0.75, 9.0, Vector2(0.5, 0.3)))
	# the lantern's eight glass faces
	var lo := Plan.oct_outline(Plan.LANTERN_HALF)
	var ly := Plan.lantern_y0() + Plan.LANTERN_H * 0.5
	for i in 8:
		var fr := frame(lo[i], lo[(i + 1) % 8])
		var c: Vector3 = fr[0] + fr[1] * (fr[3] * 0.5) + UP * ly
		srcs.append(Light.area(c, fr[2], fr[1] * (fr[3] * 0.5 - Plan.LANTERN_PIER * 0.5), UP * (Plan.LANTERN_H * 0.5 - Plan.LANTERN_SILL), 1.0, 7.0, Vector2(0.3, 0.3)))
	# the vitrines: their front and inner glass faces
	for sx in [-1.0, 1.0]:
		var xi: float = sx * Plan.VITRINE_X0
		var xm: float = sx * (Plan.VITRINE_X0 + Plan.VITRINE_X1) * 0.5
		var dm := -Plan.HALF_PODIUM + Plan.TERRACE_D * 0.5
		var hy := ey + Plan.VITRINE_H * 0.5
		srcs.append(Light.area(Vector3(xm, hy, Plan.HALF_PODIUM), Vector3(0, 0, 1), Vector3((Plan.VITRINE_X1 - Plan.VITRINE_X0) * 0.5, 0, 0), Vector3(0, Plan.VITRINE_H * 0.5, 0), 0.8, 5.0, Vector2(0.4, 0.4)))
		srcs.append(Light.area(Vector3(xi, hy, -dm), Vector3(-sx, 0, 0), Vector3(0, 0, Plan.TERRACE_D * 0.5), Vector3(0, Plan.VITRINE_H * 0.5, 0), 0.8, 5.0, Vector2(0.4, 0.4)))


# ===========================================================================================
# PODIUM: trunk, podium, shop recess, dock mouth, lower lift slot

func _trunk() -> void:
	var g := Plan.ground_y()
	var y1 := Plan.dock_y()
	var o := Plan.trunk_outline()
	prism(o, g, y1, sh("wall"), {}, true, true, true)
	# two shallow buttress piers per main face, under the podium's piers
	for e in [0, 2, 4, 6]:
		var fr := frame(o[e], o[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		for s in [-1.0, 1.0]:
			var t: float = tc + s * Plan.PIER_T
			fbox(fr, t - Plan.TRUNK_PIER_W * 0.5, t + Plan.TRUNK_PIER_W * 0.5, -0.5, Plan.TRUNK_PIER_OUT, g, y1, sh("pier"), true, true)
	# a heavy buttress on each chamfer face, its head sloping back into the podium's underside
	var gap := ((2.0 * Plan.HALF_PODIUM - Plan.CHAMF_PODIUM) - (2.0 * Plan.HALF_TRUNK - Plan.CHAMF_TRUNK)) / sqrt(2.0)
	for e in [1, 3, 5, 7]:
		var fr := frame(o[e], o[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		var prof := PackedVector2Array([Vector2(-0.5, g), Vector2(Plan.CHAMF_BUTT_OUT, g),
			Vector2(Plan.CHAMF_BUTT_OUT, y1 - Plan.CHAMF_BUTT_HEAD), Vector2(gap - 0.2, y1), Vector2(-0.5, y1)])
		fprism(fr, tc - Plan.CHAMF_BUTT_W * 0.5, tc + Plan.CHAMF_BUTT_W * 0.5, prof, sh("pier"))


func _podium() -> void:
	var y0 := Plan.dock_y()
	var y1 := Plan.entry_y()
	var sq := Plan.podium_outline()
	var o := Plan.with_lift_notch(sq, Plan.HALF_PODIUM)
	var holes := {}
	# the jeweller's shop recess (front, L2), the shopfront glass at its back
	var sy := Plan.shop_y()
	_add_hole(holes, o, Vector2(0, -1), {"tc": 0.0, "w": Plan.SHOP_RECESS_W, "y0": sy, "y1": sy + Plan.SHOP_RECESS_H,
		"dep": Plan.SHOP_RECESS_DEEP, "floor_lift": 0.03,
		"panes": [[0.0, Plan.SHOP_W, sy + 1.0, sy + 1.0 + Plan.SHOP_H, {"color": Plan.LIT, "cols": 4, "rows": 2, "bar": 0.02, "intensity": 1.0, "bottom_boost": 0.35, "top_dim": 0.2, "mullion": 0.3}]]})
	# the armoured dock's mouth (local west, L1), glowing at the back
	var dy := Plan.dock_y()
	_add_hole(holes, o, Vector2(-1, 0), {"tc": 0.0, "w": Plan.MOUTH_W, "y0": dy, "y1": dy + Plan.MOUTH_H,
		"dep": Plan.MOUTH_DEEP, "floor_lift": 0.03,
		"panes": [[0.0, Plan.MOUTH_W - 2.0, dy + 0.5, dy + Plan.MOUTH_H - 1.5, {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.6, "top_dim": 0.5, "mullion": 0.0}]]})
	# the dark channels on the four chamfer faces, leading up to the slits
	for nd in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		_add_hole(holes, o, nd.normalized(), {"tc": 0.0, "w": Plan.CHANNEL_W, "y0": y0 + Plan.CHANNEL_Y0, "y1": y1 - Plan.CHANNEL_Y1, "dep": Plan.CHANNEL_DEEP})
	prism(o, y0, y1, sh("wall"), holes, true, true, true)
	# the slot's floor at L1 (the trunk is narrower than the podium)
	box(Plan.HALF_PODIUM - Plan.LIFT_DEEP, Plan.HALF_PODIUM, y0 - 2.0, y0, -Plan.LIFT_W * 0.5, Plan.LIFT_W * 0.5, sh("wall"))
	# the giant piers: two on each main face
	for e in [0, 2, 4, 6]:
		var fr := frame(sq[e], sq[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		for s in [-1.0, 1.0]:
			var t: float = tc + s * Plan.PIER_T
			fbox(fr, t - Plan.PIER_W * 0.5, t + Plan.PIER_W * 0.5, -0.3, Plan.PIER_OUT, y0, y1, sh("pier"), true, true)


# ===========================================================================================
# BODY: the chamfered body, door frame, slits; rim skirts; the lift tower

func _body() -> void:
	var y0 := Plan.entry_y()
	var y1 := Plan.top_y()
	var o := Plan.body_outline()
	var holes := {}
	# THE RICH DOOR: three nested reveals; at the back the door and the salon window
	var back_panes := [
		[0.0, Plan.DOOR_W, y0, y0 + Plan.DOOR_H, {"color": Plan.LIT, "cols": 2, "rows": 3, "bar": 0.03, "intensity": 0.75, "bottom_boost": 0.4, "top_dim": 0.2, "mullion": 0.2}],
		[0.0, Plan.SALON_W, y0 + Plan.SALON_Y0, y0 + Plan.SALON_Y0 + Plan.SALON_H, {"color": Plan.LIT, "cols": 3, "rows": 2, "bar": 0.012, "intensity": 1.0, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.25}],
	]
	var h: Dictionary = {}
	for k in range(Plan.REVEALS - 1, -1, -1):
		var w := Plan.FRAME_W - 2.0 * Plan.REVEAL * k
		var hh := Plan.FRAME_H - Plan.REVEAL_TOP * k
		var nh := {"tc": 0.0, "w": w, "y0": y0, "y1": y0 + hh, "dep": Plan.REVEAL, "floor_lift": 0.03}
		if k == Plan.REVEALS - 1:
			nh["panes"] = back_panes
		else:
			nh["sub"] = [h]
		h = nh
	_add_hole(holes, o, Vector2(0, -1), h)
	# the four chamfer slits in their reveals
	for nd in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		var slit := {"tc": 0.0, "w": Plan.SLIT_W, "y0": y0 + Plan.SLIT_Y0, "y1": y0 + Plan.SLIT_Y1, "dep": Plan.SLIT_DEEP,
			"panes": [[0.0, Plan.SLIT_W, y0 + Plan.SLIT_Y0, y0 + Plan.SLIT_Y1, {"color": Plan.LIT_HOT, "cols": 1, "rows": 9, "bar": 0.006, "intensity": 1.05, "bottom_boost": 0.3, "top_dim": 0.15, "mullion": 0.3}]]}
		_add_hole(holes, o, nd.normalized(), {"tc": 0.0, "w": Plan.SLIT_REVEAL_W, "y0": y0 + Plan.SLIT_Y0 - 2.0, "y1": y0 + Plan.SLIT_Y1 + 2.0,
			"dep": Plan.SLIT_REVEAL_DEEP, "sub": [slit]})
	prism(o, y0, y1, sh("wall"), holes, true, true, true)
	# the piers: two pylons flanking the frame (they die into the sign band), two on the north,
	# two on each side face
	var py1 := Plan.sign_y0() - 2.0
	var f0 := frame(o[0], o[1])
	var f4 := frame(o[4], o[5])
	for s in [-1.0, 1.0]:
		var t0: float = f0[3] * 0.5 + s * Plan.BODY_PIER_T
		fbox(f0, t0 - Plan.BODY_PIER_W * 0.5, t0 + Plan.BODY_PIER_W * 0.5, -0.3, Plan.BODY_PIER_OUT, y0, py1, sh("pier"), true, true)
		var t4: float = f4[3] * 0.5 + s * Plan.BODY_PIER_T
		fbox(f4, t4 - Plan.BODY_PIER_W * 0.5, t4 + Plan.BODY_PIER_W * 0.5, -0.3, Plan.BODY_PIER_OUT, y0, y1, sh("pier"), true, true)
		for e in [2, 6]:
			var fr := frame(o[e], o[(e + 1) % 8])
			var t: float = fr[3] * 0.5 + s * Plan.BODY_SIDE_PIER_T
			fbox(fr, t - Plan.BODY_PIER_W * 0.5, t + Plan.BODY_PIER_W * 0.5, -0.3, Plan.BODY_PIER_OUT, y0, y1, sh("pier"), true, true)


## The rim skirts: lead lean-tos from the podium's edge at L4 up against the body, round the
## sides and the back; they end in vertical gables at the terrace and inside the lift tower.
func _skirts() -> void:
	var p := Plan.body_outline()
	var q := Plan.podium_outline()
	var ty := Plan.lift_tower_rect()
	var split := ty.position.y + 1.0          # d -9: the chains end inside the lift tower
	var b_chain := [[q[1], p[1]], [q[2], p[2]], [Vector2(q[2].x, split), Vector2(p[2].x, split)]]
	var a_chain := [[Vector2(q[3].x, -split), Vector2(p[3].x, -split)], [q[3], p[3]], [q[4], p[4]], [q[5], p[5]], [q[6], p[6]], [q[7], p[7]], [q[0], p[0]]]
	for ch in [b_chain, a_chain]:
		_skirt_chain(ch, Plan.entry_y(), Plan.SKIRT_RISE)


func _skirt_chain(ch: Array, y: float, rise: float) -> void:
	var shd := sh("lead")
	for i in ch.size() - 1:
		var oa := _v3(ch[i][0], y)
		var ob := _v3(ch[i + 1][0], y)
		var ia := _v3(ch[i][1], y + rise)
		var ib := _v3(ch[i + 1][1], y + rise)
		var n := (ob - oa).cross(ia - oa).normalized()
		if n.y < 0.0:
			n = -n
		b.quad(oa, ob, ib, ia, shd, n)
	for end in [0, ch.size() - 1]:
		var nb: int = 1 if end == 0 else ch.size() - 2
		var o3 := _v3(ch[end][0], y)
		var i3 := _v3(ch[end][1], y)
		var it := _v3(ch[end][1], y + rise)
		var n := (i3 - o3).cross(UP).normalized()
		var toward := _v3(ch[nb][0], y) - o3
		if n.dot(toward) > 0.0:
			n = -n
		_near = _near_srcs([o3, i3, it])
		b.tri(o3, i3, it, sh("wall"), n)
		_near = []


## The lift tower: fills the east setback from L4, carries the slot up to lift_slot_y1() and a
## solid head above it (the head house of the roof-walk stop).
func _lift_tower() -> void:
	var r := Plan.lift_tower_rect()
	var o := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
	var on := Plan.with_lift_notch(o, Plan.HALF_PODIUM)
	prism(on, Plan.entry_y(), Plan.lift_slot_y1(), sh("pier"), {}, true, true, true)
	box(r.position.x, r.end.x, Plan.lift_slot_y1(), Plan.lift_head_y1(), r.position.y, r.end.y, sh("pier"))
	_edge_strips(o, Plan.lift_slot_y1(), Plan.lift_head_y1())


# ===========================================================================================
# ROOF: the lead roofs, the plinth, the lantern, the lid

func _roof() -> void:
	var outer := Plan.body_outline()
	var inner := Plan.oct_outline(Plan.PLINTH_HALF)
	var y0 := Plan.top_y()
	var y1 := Plan.roof_top_y()
	var shd := sh("lead")
	for i in 8:
		var j := (i + 1) % 8
		var a := _v3(outer[i], y0)
		var bq := _v3(outer[j], y0)
		var c := _v3(inner[j], y1)
		var d := _v3(inner[i], y1)
		var n := (bq - a).cross(d - a).normalized()
		if n.y < 0.0:
			n = -n
		b.quad(a, bq, c, d, shd, n)
	b.poly(_ring(outer, y0), Plan.DEEP, Vector3.DOWN)
	b.poly(_ring(inner, y1), Plan.DEEP, Vector3.UP)


func _lantern() -> void:
	var ry := Plan.roof_top_y()
	prism(Plan.oct_outline(Plan.PLINTH_HALF), ry - Plan.PLINTH_BELOW, ry + Plan.PLINTH_H, sh("pier"), {}, true, true, true)
	var lo := Plan.oct_outline(Plan.LANTERN_HALF)
	var y0 := Plan.lantern_y0()
	var y1 := Plan.lid_y0()
	var holes := {}
	for i in 8:
		var fr := frame(lo[i], lo[(i + 1) % 8])
		holes[i] = [_hole_at(fr, {"tc": 0.0, "w": fr[3] - Plan.LANTERN_PIER, "y0": y0 + Plan.LANTERN_SILL, "y1": y1 - Plan.LANTERN_SILL, "dep": 0.6,
			"panes": [[0.0, fr[3] - Plan.LANTERN_PIER, y0 + Plan.LANTERN_SILL, y1 - Plan.LANTERN_SILL, {"color": Plan.LIT_HOT, "cols": 3, "rows": 4, "bar": 0.015, "intensity": 1.0, "bottom_boost": 0.3, "top_dim": 0.1, "mullion": 0.35}]]})]
	prism(lo, y0, y1, sh("pier"), holes, true, true, false)
	prism(Plan.oct_outline(Plan.LID_HALF), y1, Plan.lid_y1(), sh("pier"), {}, true, true, true)
	# a soft halo round the lantern so it reads from 600 m (crossed planes: seen from every side)
	var c := Vector3(0, y0 + Plan.LANTERN_H * 0.5, -Plan.BODY_DC)
	halo(c, Plan.LANTERN_HALF * 2.6, Plan.LIT, 0.22, 2.4)


# ===========================================================================================
# FRONT: terrace parapet, vitrines, shop ledge, dock deck and hood, the sign

func _terrace() -> void:
	var y := Plan.entry_y()
	var d0 := -Plan.HALF_PODIUM
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.OPENING_HW
		var xb: float = s * Plan.VITRINE_X0
		box(minf(xa, xb), maxf(xa, xb), y, y + Plan.PARAPET_H, d0, d0 + Plan.PARAPET_T, sh("pier"))
	# the warm floor in front of the door (painted: the big terrace cap carries no falloff)
	var z0 := -Plan.BODY_D0
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.42)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var hw := Plan.FRAME_W * 0.5
	var yy := y + 0.05
	b.view_origin = Vector3(0, y + 100.0, z0 + 5.0)
	b.overlay_poly(PackedVector3Array([Vector3(-hw, yy, z0), Vector3(hw, yy, z0), Vector3(hw + 6.0, yy, z0 + 11.0), Vector3(-hw - 6.0, yy, z0 + 11.0)]), [warm, warm, clear, clear], 1.0, 0.0)


func _vitrines() -> void:
	var y0 := Plan.entry_y()
	var y1 := y0 + Plan.VITRINE_H
	var d0 := -Plan.HALF_PODIUM
	var d1 := Plan.BODY_D0
	var style := {"color": Plan.LIT, "cols": 2, "rows": 2, "bar": 0.01, "intensity": 0.72, "bottom_boost": 0.45, "top_dim": 0.2, "mullion": 0.3}
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.VITRINE_X0
		var xb: float = s * Plan.VITRINE_X1
		var x0 := minf(xa, xb)
		var x1 := maxf(xa, xb)
		box(x0, x1, y0, y1, d0, d1, Plan.DEEP)
		# glass: the canyon face and the face toward the axis
		var zf := -d0 + 0.05
		wquad(Vector3(x0, y0, zf), Vector3(x1, y0, zf), Vector3(x1, y1, zf), Vector3(x0, y1, zf), Vector3(0, 0, 1), style)
		var xi: float = xa - s * 0.05
		var n := Vector3(-s, 0, 0)
		wquad(Vector3(xi, y0, -d0), Vector3(xi, y0, -d1), Vector3(xi, y1, -d1), Vector3(xi, y1, -d0), n, style)
		# the stone lid
		box(x0 - 0.5, x1 + 0.5, y1, y1 + Plan.VITRINE_LID, d0 - 0.5, d1, sh("pier"))


func _shop_ledge() -> void:
	var y := Plan.shop_y()
	var hw := Plan.LEDGE_W * 0.5
	box(-hw, hw, y - Plan.LEDGE_SLAB, y, -Plan.HALF_PODIUM - Plan.LEDGE_OUT, -Plan.HALF_PODIUM + 0.2, sh("pier"))


func _dock() -> void:
	var y := Plan.dock_y()
	var x := -Plan.HALF_PODIUM
	box(x - Plan.DECK_OUT, x + 0.2, y - Plan.DECK_SLAB, y, -Plan.DECK_W * 0.5, Plan.DECK_W * 0.5, sh("pier"))
	var hy := y + Plan.MOUTH_H
	box(x - Plan.HOOD_OUT, x + 0.2, hy, hy + Plan.HOOD_H, -Plan.HOOD_W * 0.5, Plan.HOOD_W * 0.5, sh("pier"))


func _sign() -> void:
	var y := Plan.sign_y0()
	var z := -Plan.BODY_D0
	Letters.emit(b, Plan.NAME, Vector3(0, y, z + 0.05), Vector3(0, 0, 1), Plan.SIGN_LETTER, Plan.LIT_HOT,
		{"depth": 0.45, "side": Plan.LIT.lerp(Plan.DEEP, 0.35)})


# ===========================================================================================
# colour

func sh(kind: String) -> Callable:
	return Callable(self, "_col").bind(kind)


func _col(p: Vector3, n: Vector3, kind: String) -> Color:
	var c: Color
	match kind:
		"pier":
			c = Plan.stone_col(Plan.PIER, p, n)
		"reveal":
			c = Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.45)
		"back":
			c = Plan.DEEP.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.3)
		"edge":
			c = Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)
		"lead":
			c = Plan.DEEP
		_:
			c = Plan.stone_col(Plan.wall_base(n), p, n)
	if _near.is_empty():
		return c
	return Light.lit(c, p, n, _near)


# ===========================================================================================
# geometry helpers (copy them into each part file)

static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, -p.y)


static func _ring(o: PackedVector2Array, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in o:
		out.append(_v3(p, y))
	return out


## The frame of a plan edge a -> b (CCW outline): [origin (y 0), unit along, unit outward, length].
static func frame(a: Vector2, bq: Vector2) -> Array:
	var A := _v3(a, 0.0)
	var B := _v3(bq, 0.0)
	var T := (B - A).normalized()
	return [A, T, T.cross(Vector3.UP), (B - A).length()]


## The sources whose light can reach a patch spanned by pts (and that it is in front of).
func _near_srcs(pts: Array) -> Array:
	var out: Array = []
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var r := 0.0
	for p in pts:
		r = maxf(r, (p - c).length())
	for s: Dictionary in srcs:
		var sc: Vector3 = s["c"]
		var ext: float = (s["u"] as Vector3).length() + (s["v"] as Vector3).length()
		if (c - sc).length() - r - ext > Light.CUT_B * float(s["r"]):
			continue
		var front := false
		for p in pts:
			if (p - sc).dot(s["n"]) > 0.0:
				front = true
				break
		if front:
			out.append(s)
	return out


## A rectangle p0 + U u + V v (u0..u1, v0..v1) with outward normal n. Vertical rectangles (V = UP,
## p0 at y 0) are cut at the gradient stops; any rectangle a light source can reach is cut into
## cells so the painted falloff shows.
func rect(p0: Vector3, U: Vector3, V: Vector3, u0: float, u1: float, v0: float, v1: float, n: Vector3, shd) -> void:
	if u1 - u0 < 0.01 or v1 - v0 < 0.01:
		return
	_near = []
	for s: Dictionary in srcs:
		var sc: Vector3 = s["c"]
		var q := sc - p0
		var cp := p0 + U * clampf(q.dot(U), u0, u1) + V * clampf(q.dot(V), v0, v1)
		var ext: float = Vector2((s["u"] as Vector3).length(), (s["v"] as Vector3).length()).length()
		if (cp - sc).length() - ext > Light.CUT_B * float(s["r"]):
			continue
		var sn: Vector3 = s["n"]
		var front := false
		for p in [p0 + U * u0 + V * v0, p0 + U * u1 + V * v0, p0 + U * u1 + V * v1, p0 + U * u0 + V * v1]:
			if (p - sc).dot(sn) > 0.0:
				front = true
				break
		if front:
			_near.append(s)
	var us: Array = [u0, u1]
	var vs: Array = [v0, v1]
	if not _near.is_empty():
		var cell := 5.0
		for s: Dictionary in _near:
			cell = minf(cell, clampf(float(s["r"]) * 0.6, 1.6, 5.0))
		var nu := maxi(1, int(ceil((u1 - u0) / cell)))
		var nv := maxi(1, int(ceil((v1 - v0) / cell)))
		while nu * nv > MAX_CELLS:
			nu = maxi(1, int(ceil(nu * 0.75)))
			nv = maxi(1, int(ceil(nv * 0.75)))
		us = []
		for i in nu + 1:
			us.append(lerpf(u0, u1, float(i) / nu))
		vs = []
		for i in nv + 1:
			vs.append(lerpf(v0, v1, float(i) / nv))
	if V.y > 0.99:
		for c in cuts:
			if c > v0 + 0.05 and c < v1 - 0.05:
				vs.append(c)
		vs.sort()
	for i in us.size() - 1:
		for j in vs.size() - 1:
			if vs[j + 1] - vs[j] < 0.01:
				continue
			var a := p0 + U * float(us[i]) + V * float(vs[j])
			var bq := p0 + U * float(us[i + 1]) + V * float(vs[j])
			var c2 := p0 + U * float(us[i + 1]) + V * float(vs[j + 1])
			var d := p0 + U * float(us[i]) + V * float(vs[j + 1])
			b.quad(a, bq, c2, d, shd, n)
	_near = []


## A closed box in a face frame: t0..t1 along, o0..o1 out, y0..y1.
func fbox(fr: Array, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, shd, top := true, bottom := true) -> void:
	var A: Vector3 = fr[0]
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	rect(A + N * o1, T, UP, t0, t1, y0, y1, N, shd)
	rect(A + N * o0, T, UP, t0, t1, y0, y1, -N, shd)
	rect(A + T * t0, N, UP, o0, o1, y0, y1, -T, shd)
	rect(A + T * t1, N, UP, o0, o1, y0, y1, T, shd)
	if top:
		rect(A + UP * y1, T, N, t0, t1, o0, o1, UP, shd)
	if bottom:
		rect(A + UP * y0, T, N, t0, t1, o0, o1, -UP, shd)


## A closed axis box x0..x1, y0..y1, d0..d1.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shd, top := true, bottom := true) -> void:
	fbox([Vector3(x0, 0, -d0), Vector3(1, 0, 0), Vector3(0, 0, 1), x1 - x0], 0.0, x1 - x0, -(d1 - d0), 0.0, y0, y1, shd, top, bottom)


## A closed prism of a profile (o, y) on a face frame, from t0 to t1.
func fprism(fr: Array, t0: float, t1: float, prof: PackedVector2Array, shd) -> void:
	var A: Vector3 = fr[0]
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	var ca := PackedVector3Array()
	var cb := PackedVector3Array()
	for p in prof:
		ca.append(A + T * t1 + N * p.x + UP * p.y)
		cb.append(A + T * t0 + N * p.x + UP * p.y)
	b.loft(ca, cb, shd)


## A hole dict given by its centre offset tc from the edge's middle and width w -> t0 / t1.
static func _hole_at(fr: Array, h: Dictionary) -> Dictionary:
	var out := h.duplicate()
	var tc: float = float(fr[3]) * 0.5 + float(h["tc"])
	out["t0"] = tc - float(h["w"]) * 0.5
	out["t1"] = tc + float(h["w"]) * 0.5
	var subs: Array = []
	for s in h.get("sub", []):
		subs.append(_hole_at(fr, s))
	out["sub"] = subs
	return out


## Adds a hole to the edge of outline o whose outward normal is nd (the longest such edge).
func _add_hole(holes: Dictionary, o: PackedVector2Array, nd: Vector2, h: Dictionary) -> void:
	var best := -1
	var bl := 0.0
	for i in o.size():
		var e := o[(i + 1) % o.size()] - o[i]
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot(nd) > 0.99 and e.length() > bl:
			best = i
			bl = e.length()
	if best < 0:
		push_warning("[auction massing] no edge with normal %s" % nd)
		return
	var fr := frame(o[best], o[(best + 1) % o.size()])
	if not holes.has(best):
		holes[best] = []
	holes[best].append(_hole_at(fr, h))


## A closed vertical prism over a CCW outline (concave allowed), y0..y1, with recessed holes per
## edge index, caps, and lighter strips on the convex corners.
func prism(o: PackedVector2Array, y0: float, y1: float, shd, holes: Dictionary, top := true, bottom := true, edges := true) -> void:
	for i in o.size():
		var fr := frame(o[i], o[(i + 1) % o.size()])
		wall(fr, 0.0, fr[3], y0, y1, 0.0, holes.get(i, []), shd)
	if top:
		b.poly(_ring(o, y1), shd, Vector3.UP)
	if bottom:
		b.poly(_ring(o, y0), shd, Vector3.DOWN)
	if edges:
		_edge_strips(o, y0, y1)


func _edge_strips(o: PackedVector2Array, y0: float, y1: float) -> void:
	var m := o.size()
	for i in m:
		var a := o[(i + m - 1) % m]
		var v := o[i]
		var c := o[(i + 1) % m]
		var e0 := v - a
		var e1 := c - v
		if e0.cross(e1) <= 0.0:
			continue
		if e0.length() > EDGE_W * 2.5:
			var f0 := frame(a, v)
			fbox(f0, f0[3] - EDGE_W, f0[3], -0.05, EDGE_O, y0, y1, sh("edge"), true, true)
		if e1.length() > EDGE_W * 2.5:
			var f1 := frame(v, c)
			fbox(f1, 0.0, EDGE_W, -0.05, EDGE_O, y0, y1, sh("edge"), true, true)


## A face (frame fr, t ta..tb, y y0..y1) at offset o along its normal, with recessed holes.
func wall(fr: Array, ta: float, tb: float, y0: float, y1: float, o: float, holes: Array, shd) -> void:
	var A: Vector3 = fr[0] + fr[2] * o
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	var ts: Array = [ta, tb]
	var ys: Array = [y0, y1]
	for h in holes:
		ts.append(clampf(h["t0"], ta, tb))
		ts.append(clampf(h["t1"], ta, tb))
		ys.append(clampf(h["y0"], y0, y1))
		ys.append(clampf(h["y1"], y0, y1))
	ts.sort()
	ys.sort()
	for i in ts.size() - 1:
		if ts[i + 1] - ts[i] < 0.01:
			continue
		for j in ys.size() - 1:
			if ys[j + 1] - ys[j] < 0.01:
				continue
			var tc: float = (ts[i] + ts[i + 1]) * 0.5
			var yc: float = (ys[j] + ys[j + 1]) * 0.5
			var inside := false
			for h in holes:
				if tc > h["t0"] and tc < h["t1"] and yc > h["y0"] and yc < h["y1"]:
					inside = true
					break
			if not inside:
				rect(A, T, UP, ts[i], ts[i + 1], ys[j], ys[j + 1], N, shd)
	for h in holes:
		_pocket(fr, o, h)


## The recess behind a hole: two reveal sides, floor, head, and the back wall (with its own holes
## and lit panes).
func _pocket(fr: Array, o: float, h: Dictionary) -> void:
	var A: Vector3 = fr[0]
	var T: Vector3 = fr[1]
	var N: Vector3 = fr[2]
	var od: float = o - float(h["dep"])
	var t0: float = h["t0"]
	var t1: float = h["t1"]
	var y0: float = h["y0"]
	var y1: float = h["y1"]
	var rs := sh("reveal")
	rect(A + T * t0, N, UP, od, o, y0, y1, T, rs)
	rect(A + T * t1, N, UP, od, o, y0, y1, -T, rs)
	rect(A + T * t0 + UP * (y0 + float(h.get("floor_lift", 0.0))), T, N, 0.0, t1 - t0, od, o, UP, rs)
	rect(A + T * t0 + UP * y1, T, N, 0.0, t1 - t0, od, o, -UP, rs)
	wall(fr, t0, t1, y0, y1, od, h.get("sub", []), sh("back"))
	var tm := (t0 + t1) * 0.5
	for pn in h.get("panes", []):
		var pc: float = tm + float(pn[0])
		var pw: float = float(pn[1]) * 0.5
		var oo := od + 0.04
		var bl: Vector3 = A + T * (pc - pw) + N * oo + UP * float(pn[2])
		var br: Vector3 = A + T * (pc + pw) + N * oo + UP * float(pn[2])
		var tr: Vector3 = A + T * (pc + pw) + N * oo + UP * float(pn[3])
		var tl: Vector3 = A + T * (pc - pw) + N * oo + UP * float(pn[3])
		var st: Dictionary = pn[4]
		wquad(bl, br, tr, tl, N, st)


## Lit quad (window shader) with an explicit outward normal (press/regions/top.gd).
func wquad(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	var col: Color = Color(style.get("color", Plan.LIT))
	col.a = float(style.get("fog", 0.0))
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.15)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.1)), float(style.get("mullion", 0.12)))
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, col, cu0, cu1)
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, col, cu0, cu1)


## A soft additive halo in two crossed vertical planes (seen from every side).
func halo(pos: Vector3, r: float, col: Color, inten: float, falloff := 2.2) -> void:
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, 0.6)
	for ax in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var n: Vector3 = Vector3(0, 0, 1) if ax.x > 0.5 else Vector3(1, 0, 0)
		var qa: Vector3 = pos - ax * r - UP * r
		var qb: Vector3 = pos + ax * r - UP * r
		var qc: Vector3 = pos + ax * r + UP * r
		var qd: Vector3 = pos - ax * r + UP * r
		for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
			b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)
