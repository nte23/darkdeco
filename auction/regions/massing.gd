extends RefCounted
## ESTREL & CIE, PASS 1: THE MASSING. The real silhouette of the whole building, ground to lid, from
## auction/plan.gd: THE STEM (ground .. box_y0) on its giant piers and chamfer buttresses with the
## lift spine, the shop recess (L2) and the dock mouth (L1); THE BOX, the widest mass, from its sill
## to the cornice at L5, its front set back above L4 for the terrace (the door's stepped frame as
## plain nested recesses, the four chamfer slits, ESTREL), the lift slot as a notch between two
## lighter cheeks; the lead roofs pitched up to the broad octagonal glass pavilion and its lid; the
## terrace's parapets, the two vitrines, the shop ledge, the dock deck and hood.
## Painted stone from the first frame (Plan.stone_col: the shared gradient, DEEP on faces looking
## up or down, thin lighter edges on every convex corner) and painted light (tower/light.gd area
## sources) from the few big lit things. No windows, ornament or figures yet.
##
## SPLITTING (pass 2 on): the sections below are marked STEM / BOX / ROOF / FRONT (plan.gd DESIGN
## "parts and seams"). Move each into its own region file with a copy of the helpers at the bottom,
## list the files in scene.gd REGIONS instead of "massing", and delete this file. The light sources
## (_lights) are shared: every part that paints stone near a source needs the same list.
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

	# ---- STEM: ground_y() .. box_y0()  (regions/stem.gd) --------------------------------------
	_stem()
	_spine()

	# ---- BOX: box_y0() .. top_y()  (regions/box.gd) -------------------------------------------
	_box()
	_body()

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
	# the four chamfer slits: at the back of their reveals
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
	srcs.append(Light.area(Vector3(0, sy + 1.0 + Plan.SHOP_H * 0.5, Plan.HALF_STEM - Plan.SHOP_RECESS_DEEP + 0.05), Vector3(0, 0, 1), Vector3(Plan.SHOP_W * 0.5, 0, 0), Vector3(0, Plan.SHOP_H * 0.5, 0), 1.0, 6.0, Vector2(0.5, 0.3)))
	# the dock mouth's glowing back wall
	var dy := Plan.dock_y()
	srcs.append(Light.area(Vector3(-Plan.HALF_STEM + Plan.MOUTH_DEEP - 0.05, dy + Plan.MOUTH_H * 0.45, 0), Vector3(-1, 0, 0), Vector3(0, 0, Plan.MOUTH_W * 0.5 - 1.0), Vector3(0, Plan.MOUTH_H * 0.4, 0), 0.75, 9.0, Vector2(0.5, 0.3)))
	# the pavilion's eight glass faces
	var lo := Plan.oct_outline(Plan.LANTERN_HALF)
	var ly := Plan.lantern_y0() + Plan.LANTERN_H * 0.5
	for i in 8:
		var fr := frame(lo[i], lo[(i + 1) % 8])
		var c: Vector3 = fr[0] + fr[1] * (fr[3] * 0.5) + UP * ly
		srcs.append(Light.area(c, fr[2], fr[1] * (fr[3] * 0.5 - Plan.LANTERN_PIER * 0.5), UP * (Plan.LANTERN_H * 0.5 - Plan.LANTERN_SILL), 1.0, 7.0, Vector2(0.3, 0.3)))
	# the vitrines: their canyon glass only, dimmer than the salon window
	for sx in [-1.0, 1.0]:
		var xm: float = sx * (Plan.VITRINE_X0 + Plan.VITRINE_X1) * 0.5
		srcs.append(Light.area(Vector3(xm, ey + Plan.VITRINE_H * 0.35, -Plan.VITRINE_D0 + 0.05), Vector3(0, 0, 1), Vector3((Plan.VITRINE_X1 - Plan.VITRINE_X0) * 0.5, 0, 0), Vector3(0, Plan.VITRINE_H * 0.35, 0), 0.35, 4.0, Vector2(0.4, 0.4)))


# ===========================================================================================
# STEM: the shaft from the ground to the box's underside, its piers and buttresses, the shop
# recess (L2), the dock mouth (L1); the lift spine on local east

func _stem() -> void:
	var g := Plan.ground_y()
	var y1 := Plan.box_y0()
	var o := Plan.stem_outline()
	var holes := {}
	var sy := Plan.shop_y()
	_add_hole(holes, o, Vector2(0, -1), {"tc": 0.0, "w": Plan.SHOP_RECESS_W, "y0": sy, "y1": sy + Plan.SHOP_RECESS_H,
		"dep": Plan.SHOP_RECESS_DEEP, "floor_lift": 0.03,
		"panes": [[0.0, Plan.SHOP_W, sy + 1.0, sy + 1.0 + Plan.SHOP_H, {"color": Plan.LIT, "cols": 4, "rows": 1, "bar": 0.02, "intensity": 0.9, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.3}]]})
	var dy := Plan.dock_y()
	_add_hole(holes, o, Vector2(-1, 0), {"tc": 0.0, "w": Plan.MOUTH_W, "y0": dy, "y1": dy + Plan.MOUTH_H,
		"dep": Plan.MOUTH_DEEP, "floor_lift": 0.03,
		"panes": [[0.0, Plan.MOUTH_W - 2.0, dy + 0.5, dy + Plan.MOUTH_H - 1.5, {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.6, "top_dim": 0.5, "mullion": 0.0}]]})
	prism(o, g, y1, sh("wall"), holes, false, true, true)
	# the giant piers: two per main face, ground to the box (on local east clear of the spine)
	for e in [0, 2, 4, 6]:
		var fr := frame(o[e], o[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		var pt: float = Plan.STEM_PIER_T_EAST if e == 2 else Plan.PIER_T
		for s in [-1.0, 1.0]:
			var t: float = tc + s * pt
			fbox(fr, t - Plan.STEM_PIER_W * 0.5, t + Plan.STEM_PIER_W * 0.5, -0.5, Plan.STEM_PIER_OUT, g, y1, sh("pier"), false, true)
	# a buttress on each chamfer face
	for e in [1, 3, 5, 7]:
		var fr := frame(o[e], o[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		fbox(fr, tc - Plan.CHAMF_BUTT_W * 0.5, tc + Plan.CHAMF_BUTT_W * 0.5, -0.5, Plan.CHAMF_BUTT_OUT, g, y1, sh("pier"), false, true)


## The lift spine: a lighter pier on local east from the ground to the box, flush with the box's
## face; the slot is cut into it from L1 up.
func _spine() -> void:
	var r := Plan.lift_spine_rect()
	var o := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
	var g := Plan.ground_y()
	var y1 := Plan.dock_y()
	prism(o, g, y1, sh("frame"), {}, true, true, true)
	prism(Plan.with_lift_notch(o, Plan.HALF_BOX), y1, Plan.box_y0(), sh("frame"), {}, false, false, true)
	# the slot's back painted deep, L1 to the slot's head, so the dark slot reads against its frame
	var xb := Plan.HALF_BOX - Plan.LIFT_DEEP + 0.05
	rect(Vector3(xb, 0, 0), Vector3(0, 0, -1), UP, -Plan.LIFT_W * 0.5, Plan.LIFT_W * 0.5, y1, Plan.lift_slot_y1(), Vector3(1, 0, 0), sh("deep"))


# ===========================================================================================
# BOX: the sill, the box to L4 (flush on three sides), the body above L4 (the front set back),
# the door frame, the slits, the lift cheeks, the cornice

func _box() -> void:
	var y0 := Plan.box_y0()
	var ys := y0 + Plan.SILL_H
	var y1 := Plan.entry_y()
	var sq := Plan.box_outline()
	var o := Plan.with_lift_notch(sq, Plan.HALF_BOX)
	# the sill: a heavy band at the box's foot, proud, its underside the one shadow line
	var sill := Plan.grow(sq, Plan.SILL_OUT)
	prism(Plan.with_lift_notch(sill, sill[2].x), y0, ys, sh("pier"), {}, true, true, true)
	var holes := {}
	for nd in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		_add_hole(holes, o, nd.normalized(), {"tc": 0.0, "w": Plan.CHANNEL_W, "y0": ys + Plan.CHANNEL_Y0, "y1": y1 - Plan.CHANNEL_Y1, "dep": Plan.CHANNEL_DEEP})
	prism(o, ys, y1, sh("wall"), holes, true, false, true)
	# piers: two on the front (below the terrace), north and west faces (these run on to the cornice)
	var yc := Plan.top_y() - Plan.CORNICE_H
	for e in [0, 4, 6]:
		var fr := frame(sq[e], sq[(e + 1) % 8])
		var tc: float = fr[3] * 0.5
		var pt: float = y1 if e == 0 else yc
		for s in [-1.0, 1.0]:
			var t: float = tc + s * Plan.PIER_T
			fbox(fr, t - Plan.PIER_W * 0.5, t + Plan.PIER_W * 0.5, -0.3, Plan.PIER_OUT, ys, pt, sh("pier"), true, false)
	# the lift's two lighter cheeks on the east face, sill to cornice
	var fe := frame(sq[2], sq[3])
	for s in [-1.0, 1.0]:
		var t: float = fe[3] * 0.5 + s * (Plan.LIFT_W * 0.5 + Plan.LIFT_CHEEK_W * 0.5)
		fbox(fe, t - Plan.LIFT_CHEEK_W * 0.5, t + Plan.LIFT_CHEEK_W * 0.5, -0.3, Plan.LIFT_CHEEK_OUT, ys, yc, sh("frame"), true, false)


func _body() -> void:
	var y0 := Plan.entry_y()
	var yc := Plan.top_y() - Plan.CORNICE_H
	var bo := Plan.body_outline()
	var o := Plan.with_lift_notch(bo, Plan.HALF_BOX)
	var holes := {}
	# THE RICH DOOR: three nested reveals; at the back the door and the salon window
	var back_panes := [
		[0.0, Plan.DOOR_W, y0, y0 + Plan.DOOR_H, {"color": Plan.LIT, "cols": 2, "rows": 3, "bar": 0.03, "intensity": 0.75, "bottom_boost": 0.4, "top_dim": 0.2, "mullion": 0.2}],
		[0.0, Plan.SALON_W, y0 + Plan.SALON_Y0, y0 + Plan.SALON_Y0 + Plan.SALON_H, {"color": Plan.LIT, "cols": 3, "rows": 1, "bar": 0.012, "intensity": 1.0, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.25}],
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
	# the four chamfer slits in their deep, wide reveals
	for nd in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		var slit := {"tc": 0.0, "w": Plan.SLIT_W, "y0": y0 + Plan.SLIT_Y0, "y1": y0 + Plan.SLIT_Y1, "dep": Plan.SLIT_DEEP,
			"panes": [[0.0, Plan.SLIT_W, y0 + Plan.SLIT_Y0, y0 + Plan.SLIT_Y1, {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 1.05, "bottom_boost": 0.3, "top_dim": 0.15, "mullion": 0.3}]]}
		_add_hole(holes, o, nd.normalized(), {"tc": 0.0, "w": Plan.SLIT_REVEAL_W, "y0": y0 + Plan.SLIT_Y0 - 3.0, "y1": y0 + Plan.SLIT_Y1 + 3.0,
			"dep": Plan.SLIT_REVEAL_DEEP, "sub": [slit], "back_kind": "deep"})
	prism(o, y0, yc, sh("wall"), holes, true, false, true)
	# the slot's head: stone from lift_slot_y1() to the cornice
	box(Plan.HALF_BOX - Plan.LIFT_DEEP - 0.2, Plan.HALF_BOX, Plan.lift_slot_y1(), yc, -Plan.LIFT_W * 0.5 - 0.2, Plan.LIFT_W * 0.5 + 0.2, sh("wall"))
	# the front pylons flanking the frame (they die into the sign band)
	var py1 := Plan.sign_y0() - 2.0
	var f0 := frame(bo[0], bo[1])
	for s in [-1.0, 1.0]:
		var t0: float = f0[3] * 0.5 + s * Plan.BODY_PIER_T
		fbox(f0, t0 - Plan.BODY_PIER_W * 0.5, t0 + Plan.BODY_PIER_W * 0.5, -0.3, Plan.BODY_PIER_OUT, y0, py1, sh("pier"), true, false)
	# the cornice band under the eaves, round the body
	prism(Plan.grow(bo, Plan.CORNICE_OUT), yc, Plan.top_y(), sh("pier"), {}, true, true, true)


# ===========================================================================================
# ROOF: the lead roofs, the plinth, the pavilion, the lid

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
			"panes": [[0.0, fr[3] - Plan.LANTERN_PIER, y0 + Plan.LANTERN_SILL, y1 - Plan.LANTERN_SILL, {"color": Plan.LIT_HOT, "cols": 2, "rows": 1, "bar": 0.008, "intensity": 0.8, "bottom_boost": 0.3, "top_dim": 0.4, "mullion": 0.45}]]})]
	prism(lo, y0, y1, sh("pier"), holes, true, true, false)
	prism(Plan.oct_outline(Plan.LID_HALF), y1, Plan.lid_y1(), sh("pier"), {}, true, true, true)
	# a soft halo hugging the glass: its top edge at the lid's underside, so the sky stays clear
	var r := Plan.LANTERN_HALF * 1.35
	halo(Vector3(0, y1 - r, -Plan.BODY_DC), r, Plan.LIT, 0.2, 2.4)


# ===========================================================================================
# FRONT: terrace parapets, vitrines, shop ledge, dock deck and hood, the sign

func _terrace() -> void:
	var y := Plan.entry_y()
	var sq := Plan.box_outline()
	var shd := sh("pier")
	var hx := Plan.HALF_BOX - Plan.CHAMF_BOX
	# the canyon edge, with the car's opening on the axis
	var f0 := frame(sq[0], sq[1])
	box(-hx, -Plan.OPENING_HW, y, y + Plan.PARAPET_H, -Plan.HALF_BOX, -Plan.HALF_BOX + Plan.PARAPET_T, shd, true, false)
	box(Plan.OPENING_HW, hx, y, y + Plan.PARAPET_H, -Plan.HALF_BOX, -Plan.HALF_BOX + Plan.PARAPET_T, shd, true, false)
	# the two front chamfer edges and the two short side edges (east: the bridge socket's rail)
	var dz := Plan.BODY_D0 + Plan.CHAMF_BODY
	for fr in [frame(sq[1], sq[2]), frame(sq[7], sq[0]),
			frame(Vector2(Plan.HALF_BOX, sq[2].y), Vector2(Plan.HALF_BOX, dz)),
			frame(Vector2(-Plan.HALF_BOX, dz), Vector2(-Plan.HALF_BOX, sq[7].y))]:
		fbox(fr, 0.0, fr[3], -Plan.PARAPET_T, 0.0, y, y + Plan.PARAPET_H, shd, true, false)
	# the warm floor in front of the door (painted: the big terrace cap carries no falloff)
	var z0 := -Plan.BODY_D0
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.3)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var hw := Plan.FRAME_W * 0.5
	var yy := y + 0.05
	b.view_origin = Vector3(0, y + 100.0, z0 + 5.0)
	b.overlay_poly(PackedVector3Array([Vector3(-hw, yy, z0), Vector3(hw, yy, z0), Vector3(hw + 6.0, yy, z0 + 11.0), Vector3(-hw - 6.0, yy, z0 + 11.0)]), [warm, warm, clear, clear], 1.0, 0.0)


## Two 12 x 12 glass cases against the body's front, stone sides and lid; only the canyon face lit.
func _vitrines() -> void:
	var y0 := Plan.entry_y()
	var y1 := y0 + Plan.VITRINE_H
	var d0 := Plan.VITRINE_D0
	var d1 := Plan.BODY_D0
	var lit := {"color": Plan.LIT, "cols": 2, "rows": 1, "bar": 0.01, "intensity": 0.3, "bottom_boost": 0.5, "top_dim": 0.7, "mullion": 0.3}
	var dark := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.1, "bottom_boost": 0.9, "top_dim": 0.95, "mullion": 0.0}
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.VITRINE_X0
		var xb: float = s * Plan.VITRINE_X1
		var x0 := minf(xa, xb)
		var x1 := maxf(xa, xb)
		box(x0, x1, y0, y1, d0, d1 + 0.5, sh("pier"), false, false)
		var zf := -d0 + 0.05
		wquad(Vector3(x0 + 0.8, y0, zf), Vector3(x1 - 0.8, y0, zf), Vector3(x1 - 0.8, y1, zf), Vector3(x0 + 0.8, y1, zf), Vector3(0, 0, 1), lit)
		var xi: float = xa - s * 0.05
		var n := Vector3(-s, 0, 0)
		var za := -d0 - 0.8
		var zb := -d1 + 0.8
		if s > 0.0:
			wquad(Vector3(xi, y0, za), Vector3(xi, y0, zb), Vector3(xi, y1, zb), Vector3(xi, y1, za), n, dark)
		else:
			wquad(Vector3(xi, y0, zb), Vector3(xi, y0, za), Vector3(xi, y1, za), Vector3(xi, y1, zb), n, dark)
		box(x0 - 0.5, x1 + 0.5, y1, y1 + Plan.VITRINE_LID, d0 - 0.5, d1 + 0.5, sh("pier"))


func _shop_ledge() -> void:
	var y := Plan.shop_y()
	var hw := Plan.LEDGE_W * 0.5
	box(-hw, hw, y - Plan.LEDGE_SLAB, y, -Plan.HALF_STEM - Plan.LEDGE_OUT, -Plan.HALF_STEM + 0.2, sh("pier"))


func _dock() -> void:
	var y := Plan.dock_y()
	var x := -Plan.HALF_STEM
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
		"frame":
			c = Plan.stone_col(Plan.FRAME, p, n)
		"deep":
			c = Plan.DEEP.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.12)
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
	wall(fr, t0, t1, y0, y1, od, h.get("sub", []), sh(String(h.get("back_kind", "back"))))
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
