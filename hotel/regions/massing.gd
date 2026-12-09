extends RefCounted
## HOTEL VESPER, pass 1 (plan and massing): the real silhouette from the ground to the tank house,
## from hotel/plan.gd. Closed solids only (overlapping closed boxes are fine), explicit outward
## normals, painted stone from the first frame (Plan.stone_col: the height ramp, DEEP on every face
## looking up or down), thin lighter strips on the main vertical corners, and the two signature
## lights placed roughly: the Starlight Room's glass and glowing soffit (lighting the hole's
## reveals and floor) and VESPER on the cap and down the blade's local-west end.
## Nothing small yet: no windows, no ornament, no rails, no figures.
##
## SPLITTING (pass 2): the marked sections below are the parts of plan.gd (PODIUM / FRONT / BLOCK /
## BLADE / TOP). Move each into its own region file with the helpers at the bottom, list the files
## in scene.gd REGIONS instead of "massing", and delete this file.
##
## How recesses are made: a mass is a CORE box inset on the faces that carry recesses, plus SKIN
## layers in front of those faces: each layer (o0..o1 measured inward from the face) is cut into
## boxes round its SLOTS [t0, t1, y0, y1, arched]. An arched slot gets a round head of radius
## (t1 - t0) / 2 whose crown is y1 (a spandrel piece closes the corners). Nested reveals = several
## layers with narrower slots. t is x on the south / north faces and d on the east / west faces.
##
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://hotel/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.45       ## ... and how far their colour leans toward Plan.EDGE
const ARC_SEGS := 14

var b
var cuts: Array = []
var soffit: Array = []
var cap_src: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	cuts.append(Plan.hole_y0())
	cuts.append(Plan.hole_y1())
	soffit = [Plan.soffit_source()]
	_podium()
	_front()
	_block()
	_blade()
	_top()


# ---- PODIUM: ground .. L4 (move to regions/podium.gd) -----------------------------------------
func _podium() -> void:
	var g := Plan.ground_y()
	var l1 := Plan.dock_y()
	var l4 := Plan.door_y()
	var ht := Plan.HALF_TRUNK
	var hp := Plan.HALF_PODIUM
	var wsh := Callable(self, "wall_col")
	# the trunk: core, four buttress piers a face, the cove under the base course
	box(-ht, ht, g, l1, -ht, ht, wsh, true, true)
	for f in ["S", "N", "E", "W"]:
		var fr := _frame(f, -hp, hp, -hp, hp)
		for t in Plan.BUTTRESS_T:
			var tt: float = t
			_piece(fr, tt - Plan.BUTTRESS_W * 0.5, tt + Plan.BUTTRESS_W * 0.5, 0.0, 6.0, g, l1, Callable(self, "pier_col").bind(fr["n"]))
	_cove(ht, hp, l1 - Plan.COVE_H, l1)
	# the base course at L1 (1 m proud; open where the lift slot and the dock bay reach L1)
	var ls := Plan.lift_span()
	var lift := [ls.x, ls.y]
	var bay := [Plan.DOCK_D - Plan.DOCK_BAY.x * 0.5, Plan.DOCK_D + Plan.DOCK_BAY.x * 0.5]
	for f in ["S", "N", "E", "W"]:
		var fr := _frame(f, -hp, hp, -hp, hp)
		var gaps: Array = []
		if f == "W":
			gaps = [lift, bay]
		for span in _complement(-hp - 1.0, hp + 1.0, gaps):
			_piece(fr, span[0], span[1], -1.0, 2.0, l1, l1 + Plan.BASE_COURSE, Callable(self, "pier_col").bind(fr["n"]))
	# the podium: staff door surround on the front, lift slot and dock bay on the local west face
	var sx := Plan.STAFF_X
	var ss := Plan.STAFF_SURROUND
	var sy := Plan.staff_y()
	var lift_deep := hp - Plan.LIFT_BACK
	_mass(-hp, hp, l1, l4, -hp, hp, {
		"S": [[0.0, 3.0, [[sx - ss.x * 0.5, sx + ss.x * 0.5, sy, sy + ss.y, false]]]],
		"W": [[0.0, 3.0, [[lift[0], lift[1], l1, l4, false], [bay[0], bay[1], l1, l1 + Plan.DOCK_BAY.y, true]]],
			[3.0, lift_deep, [[lift[0], lift[1], l1, l4, false]]]],
	}, true, false)
	_edges(-hp, hp, -hp, hp, l1 + Plan.BASE_COURSE, l4)
	# pilasters on the front, back and local east faces, on the buttress lines
	for f in ["S", "N", "E"]:
		var fr := _frame(f, -hp, hp, -hp, hp)
		for t in Plan.BUTTRESS_T:
			var tt: float = t
			_piece(fr, tt - Plan.BUTTRESS_W * 0.5, tt + Plan.BUTTRESS_W * 0.5, -Plan.PILASTER_OUT, 0.5, l1 + Plan.BASE_COURSE, l4, Callable(self, "pier_col").bind(fr["n"]))
	# the two steam vent ducts, proud of the local west face from L1 to L3, hooded heads
	var vy := Plan.vent_y1()
	var vw := Plan.VENT_W
	for vd in Plan.VENT_D:
		var d: float = vd
		box(-hp - vw, -hp + 0.5, l1, vy, d - vw * 0.5, d + vw * 0.5, Callable(self, "pier_col").bind(Kit.N_WEST))
		box(-hp - vw - 1.2, -hp + 0.5, vy, vy + 5.0, d - vw * 0.5 - 1.2, d + vw * 0.5 + 1.2, Callable(self, "pier_col").bind(Kit.N_WEST))
	# the dock apron at L1 (lift stop 0): from the lift slot to the bay's end, on stepped brackets
	var ao := Plan.DOCK_APRON_OUT
	var a0 := Plan.DOCK_APRON_D0
	var a1 := Plan.DOCK_APRON_D1
	box(-hp - ao, -hp + 1.0, l1 - 1.5, l1, a0, a1, Callable(self, "wall_col"))
	for dc in [a0 + 2.0, (a0 + a1) * 0.5, a1 - 2.0]:
		var dcf: float = dc
		box(-hp - ao + 2.0, -hp + 1.0, l1 - 7.0, l1 - 1.5, dcf - 1.5, dcf + 1.5, Callable(self, "wall_col"))
		box(-hp - ao * 0.5, -hp + 1.0, l1 - 14.0, l1 - 7.0, dcf - 1.5, dcf + 1.5, Callable(self, "wall_col"))
	# the staff ledge at L2 on ONE stepped corbel course its full width (one shape with the surround)
	var sl := Plan.STAFF_LEDGE
	var sh2 := sl.x * 0.5
	box(sx - sh2, sx + sh2, sy - 2.0, sy, -hp - sl.y, -hp + 1.0, Callable(self, "wall_col"))
	box(sx - sh2, sx + sh2, sy - 6.0, sy - 2.0, -hp - sl.y * 0.6, -hp + 1.0, Callable(self, "wall_col"))
	box(sx - sh2 + 2.0, sx + sh2 - 2.0, sy - 11.0, sy - 6.0, -hp - sl.y * 0.3, -hp + 1.0, Callable(self, "wall_col"))
	# the staff landing at L2 (lift stop 1) on the west face, on a stepped corbel course
	_landing(Plan.lift_stop_rect(1), sy, true)
	# sill floors in the podium's 2 m deeper slot mouth at the L1, L2 and L4 stops (x -58 .. -56)
	var sr := Plan.lift_sill_rect()
	for yy in [l1, sy, l4]:
		var yf: float = yy
		box(sr.position.x, sr.end.x, yf - Plan.SLAB_T, yf, sr.position.y, sr.end.y, Callable(self, "wall_col"))


# ---- FRONT add-ons: the landing deck, its brackets, the canopy (move to regions/front.gd) ------
func _front() -> void:
	var l4 := Plan.door_y()
	var wsh := Callable(self, "wall_col")
	var hp := Plan.HALF_PODIUM
	box(-Plan.DECK_HALF, Plan.DECK_HALF, l4 - Plan.DECK_T, l4, Plan.DECK_D0, -hp + 0.5, wsh)
	for s in [-1.0, 1.0]:
		var x: float = s * Plan.BRACKET_X
		box(x - 2.0, x + 2.0, l4 - 12.0, l4 - Plan.DECK_T, Plan.DECK_D0 + 2.0, -hp + 0.5, wsh)
		box(x - 2.0, x + 2.0, l4 - 24.0, l4 - 12.0, Plan.DECK_D0 + 6.0, -hp + 0.5, wsh)
		box(x - 2.0, x + 2.0, l4 - 40.0, l4 - 24.0, Plan.DECK_D0 + 9.0, -hp + 0.5, wsh)
	var cy := l4 + Plan.CANOPY_Y
	box(-Plan.CANOPY_HALF, Plan.CANOPY_HALF, cy, cy + Plan.CANOPY_T, Plan.CANOPY_D0, Plan.CANOPY_D1, Callable(self, "pier_col").bind(Kit.N_SOUTH))


# ---- BLOCK: L4 .. L6 (move to regions/block.gd) ----------------------------------------------
func _block() -> void:
	var l4 := Plan.door_y()
	var l6 := Plan.block_y1()
	var by1 := Plan.base_y1()
	var hb := Plan.HALF_BLOCK
	var hn := Plan.HALF_NECK
	var ls := Plan.lift_span()
	var gc: Array = Plan.glass_col()
	var gw := Plan.GLASS_COL_W * 0.5
	# the BASE BLOCK L4 .. 340: the door arch in three nested reveals, the glass column slot (two
	# layers deep), the lift slot, the local-east channel
	var front_layers: Array = []
	for i in Plan.ARCH_REVEALS:
		var r: Array = Plan.arch_reveal(i)
		var slots: Array = [[-float(r[0]), float(r[0]), l4, float(r[1]), true]]
		if Plan.ARCH_STEP * (i + 1) <= Plan.GLASS_COL_DEEP + 0.01:
			slots.append([-gw, gw, float(gc[0]), by1, false])
		front_layers.append([Plan.ARCH_STEP * i, Plan.ARCH_STEP * (i + 1), slots])
	var ec := Plan.EAST_CHANNEL_D
	_mass(-hb, hb, l4, by1, Plan.BLOCK_D0, Plan.BLOCK_D1, {
		"S": front_layers,
		"W": [[0.0, hb - Plan.LIFT_BACK, [[ls.x, ls.y, l4, by1, false]]]],
		"E": [[0.0, Plan.CHANNEL_DEEP, [[ec - Plan.CHANNEL_W * 0.5, ec + Plan.CHANNEL_W * 0.5, l4 + 10.0, by1, false]]]],
	}, true, false)
	_edges(-hb, hb, Plan.WING_D0, Plan.BLOCK_D1, l4, by1)
	# the two forward wings: flat-topped at 340, one level cornice with the base block
	for s in [-1.0, 1.0]:
		var xa: float = s * Plan.WING_X0
		var xb: float = s * hb
		box(minf(xa, xb), maxf(xa, xb), l4, by1, Plan.WING_D0, Plan.BLOCK_D0 + 0.5, Callable(self, "wall_col"), true, false)
		_corner(xa, Plan.WING_D0, -s, -1.0, l4, by1)
	# the NECK 340 .. L6 (+-46, under the blade's cantilever): the glass column runs up its front
	_mass(-hn, hn, by1, l6, Plan.BLOCK_D0, Plan.BLADE_D1, {
		"S": [[0.0, Plan.GLASS_COL_DEEP, [[-gw, gw, by1, l6, false]]]],
		"W": [[0.0, hn - Plan.LIFT_BACK, [[ls.x, ls.y, by1, l6, false]]]],
	}, false, false)
	for s in [-1.0, 1.0]:
		_corner(s * hn, Plan.BLOCK_D0, s, -1.0, by1, l6)
	# the WEDGE ROOF: one long slope from the base block's back edge (340) up to the blade's back
	# face at L7 (480); from along the canyon the hotel is a knife edge on a deep block
	prism(PackedVector3Array([Vector3(-hn, by1, -Plan.BLOCK_D1), Vector3(-hn, by1, -Plan.BLADE_D1),
		Vector3(-hn, Plan.back_roof_y1(), -Plan.BLADE_D1)]), Vector3(2.0 * hn, 0, 0), Callable(self, "roof_col"))
	# the WEST GALLERY at L4 (lift stop 2): along the west face and round the west wing's corner
	var gr: Array = Plan.gallery_rects()
	_landing(gr[0], l4, true)
	_landing(gr[1], l4, false)


# ---- BLADE: L6 .. the room's top, the hole left open (move to regions/blade.gd) ----------------
func _blade() -> void:
	var l6 := Plan.block_y1()
	var y1 := Plan.room_y1()
	var hb := Plan.HALF_BLADE
	var hh := Plan.HOLE_HALF
	var d0 := Plan.BLADE_D0
	var d1 := Plan.BLADE_D1
	var c0 := Plan.channel_y0()
	var c1 := Plan.channel_y1()
	var cw := Plan.CHANNEL_W * 0.5
	var ls := Plan.lift_span()
	var lift := [ls.x, ls.y]
	var ec := Plan.EAST_CHANNEL_D
	var lt := Plan.lift_top()
	var cd := Plan.CHANNEL_DEEP
	# the side pieces, full height: front channels, the lift slot (west), the east channel
	var fl: Array = []
	var fr_: Array = []
	for x in Plan.FRONT_CHANNELS:
		var xx: float = x
		if xx < -hh:
			fl.append([xx - cw, xx + cw, c0, c1, false])
		elif xx > hh:
			fr_.append([xx - cw, xx + cw, c0, c1, false])
	_mass(-hb, -hh, l6, y1, d0, d1, {
		"S": [[0.0, cd, fl]],
		"W": [[0.0, hb - Plan.LIFT_BACK, [[lift[0], lift[1], l6, lt, false]]]],
	}, false, true)
	_mass(hh, hb, l6, y1, d0, d1, {
		"S": [[0.0, cd, fr_]],
		"E": [[0.0, cd, [[ec - cw, ec + cw, l6, lt, false]]]],
	}, false, true)
	# the centre piece under the hole: the centre channel from L6, the back's three channels
	var back: Array = []
	for x in Plan.BACK_CHANNELS:
		var xx: float = x
		back.append([xx - cw, xx + cw, Plan.back_roof_y1() + 10.0, Plan.centre_channel_y1(), false])
	_mass(-hh, hh, l6, Plan.hole_y0(), d0, d1, {
		"S": [[0.0, cd, [[-cw, cw, l6, Plan.centre_channel_y1(), false]]]],
		"N": [[0.0, cd, back]],
	}, true, true)
	_edges(-hb, hb, d0, d1, l6, y1)
	# the hole: its reveals and floor lit by the room's soffit (opaque grids 3 cm in front)
	var hy0 := Plan.hole_y0()
	var hy1 := Plan.hole_y1()
	var lsh := Callable(self, "hole_col")
	for s in [-1.0, 1.0]:
		var x: float = s * (hh - 0.03)
		var n := Vector3(-s, 0, 0)
		quad_grid(Vector3(x, hy0, -d0), Vector3(0, 0, -(d1 - d0)), Vector3(0, hy1 - hy0, 0), 8, 10, lsh, n)
	quad_grid(Vector3(-hh, hy0 + 0.03, -d0), Vector3(2.0 * hh, 0, 0), Vector3(0, 0, -(d1 - d0)), 10, 8, lsh, Kit.N_UP)
	# the SKY BALCONY at the Starlight Room's floor (lift stop 3), on the blade's west end
	_landing(Plan.lift_stop_rect(3), Plan.hole_y1(), true)
	# the VESPER column on the local west end (world east), toward the start along the canyon
	var top := Plan.channel_y1() - 20.0
	Letters.emit_column(b, Plan.NAME, Vector3(-hb - 0.05, top, -Plan.COLUMN_D), Kit.N_WEST, Plan.COLUMN_LETTER, Plan.LIT_HOT,
		{"gap": Plan.COLUMN_GAP, "depth": 0.5, "side": Plan.LIT})


# ---- TOP: the Starlight Room, the cap, VESPER, the tank house (move to regions/top.gd) ---------
func _top() -> void:
	var hy1 := Plan.hole_y1()
	var ry1 := Plan.room_y1()
	var hh := Plan.HOLE_HALF
	var d0 := Plan.BLADE_D0
	var d1 := Plan.BLADE_D1
	var gi := Plan.ROOM_GLASS_IN
	# the room: a dark core behind the glass, closed; its soffit glows over the hole
	box(-hh, hh, hy1, ry1, d0 + gi, d1 - gi, Plan.DEEP, false, false)
	quad_grid(Vector3(-hh, hy1, -d0), Vector3(2.0 * hh, 0, 0), Vector3(0, 0, -(d1 - d0)), 10, 6, Callable(self, "soffit_col"), Kit.N_DOWN)
	# glass between six stone piers on each long face
	var pw := Plan.ROOM_PIER_W
	var n_p := Plan.ROOM_PIERS
	var step := (2.0 * hh - pw) / float(n_p - 1)
	for side in [[d0, Kit.N_SOUTH, 1.0], [d1, Kit.N_NORTH, -1.0]]:
		var dface: float = side[0]
		var n: Vector3 = side[1]
		var inward: float = side[2]
		for i in n_p:
			var xa := -hh + step * i
			box(xa, xa + pw, hy1, ry1, minf(dface, dface + inward * (gi + 1.0)), maxf(dface, dface + inward * (gi + 1.0)), Callable(self, "pier_col").bind(n))
			if i == n_p - 1:
				continue
			var ga := xa + pw
			var gb := xa + step
			var dg := dface + inward * gi
			var bl := Vector3(ga, hy1, -dg)
			var br := Vector3(gb, hy1, -dg)
			b.view_origin = (bl + br) * 0.5 + n * 1000.0
			b.window(bl, br, br + Vector3(0, ry1 - hy1, 0), bl + Vector3(0, ry1 - hy1, 0), {
				"color": Plan.LIT, "cols": 1, "rows": 3, "bar": 0.03, "intensity": 1.0,
				"bottom_boost": 0.35, "top_dim": 0.2, "mullion": 0.2, "fog": 0.0})
	# the cap: a cornice line 1 m proud, its front lit round the letters
	var cy1 := Plan.cap_y1()
	var co := Plan.CAP_OUT
	var hb := Plan.HALF_BLADE + co
	box(-hb, hb, ry1, cy1, d0 - co, d1 + co, Callable(self, "wall_col"), true, true)
	_edges(-hb, hb, d0 - co, d1 + co, ry1, cy1)
	var lh := Plan.CAP_LETTER
	var ly := ry1 + (Plan.CAP_H - lh) * 0.5
	var lw := Letters.width(Plan.NAME, lh, {})
	cap_src = [Light.area(Vector3(0, ly + lh * 0.5, -(d0 - co) - 0.5), Kit.N_SOUTH, Vector3(lw * 0.5, 0, 0), Vector3(0, lh * 0.5, 0), 0.55, 5.0, Vector2(1, 1))]
	quad_grid(Vector3(-hb, ry1, -(d0 - co) + 0.03), Vector3(2.0 * hb, 0, 0), Vector3(0, Plan.CAP_H, 0), 24, 4, Callable(self, "cap_col"), Kit.N_SOUTH)
	Letters.emit(b, Plan.NAME, Vector3(0, ly, -(d0 - co) + 0.1), Kit.N_SOUTH, lh, Plan.LIT_HOT, {"depth": 0.5, "side": Plan.LIT})
	# the tank house on the back half
	box(-Plan.TANK_HALF_X, Plan.TANK_HALF_X, cy1, Plan.tank_y1(), Plan.TANK_D0, d1, Callable(self, "wall_col"), true, false)


# -------------------------------------------------------------------------------------------
# colours

func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


## Pier and skin fronts (facing `out`): PIER stone, darker the deeper the layer sits behind the
## face (o metres; nested reveals step darker inward); their sides (in slots): wall stone darker.
func pier_col(p: Vector3, n: Vector3, out: Vector3, o := 0.0) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if n.dot(out) > 0.5:
		return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.DEEP, _depth_dark(o))
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.3 + _depth_dark(o) * 0.5)


func _depth_dark(o: float) -> float:
	return clampf(o * Plan.LAYER_DARK, 0.0, 0.6)


## The core of a mass: wall stone, darkened on the faces that sit `ins` metres behind skins.
func core_col(p: Vector3, n: Vector3, ins: Dictionary) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var f := "W"
	if n.z > 0.5:
		f = "S"
	elif n.z < -0.5:
		f = "N"
	elif n.x > 0.5:
		f = "E"
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, _depth_dark(float(ins[f])))


## The wedge roof: the slope painted dark (a roof, standing seams later), its ends wall stone.
func roof_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.2:
		return Plan.stone_col(Plan.WALL, p, Vector3(n.x, 0.0, n.z).normalized()).lerp(Plan.DEEP, 0.55)
	return wall_col(p, n)


## Arch intrados and the cove: stone darkening toward DEEP as the face turns down.
func reveal_col(p: Vector3, n: Vector3) -> Color:
	var c := Light.stone(Plan.wall_base(n), n, p.y, Plan.stone_lift(), 1.0)
	return c.lerp(Plan.DEEP, clampf(0.35 + absf(n.y) * 0.6, 0.0, 1.0))


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## The hole's reveals and floor: stone (DEEP on the floor) lit by the room's soffit.
func hole_col(p: Vector3, n: Vector3) -> Color:
	var base := Plan.DEEP.lerp(Plan.WALL, 0.4) if absf(n.y) > 0.5 else Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(base, p, n, soffit)


## The glowing soffit of the room: hot in the middle, warm toward the edges.
func soffit_col(p: Vector3, _n: Vector3) -> Color:
	var dc := -(Plan.BLADE_D0 + Plan.BLADE_D1) * 0.5
	var u := absf(p.x) / Plan.HOLE_HALF
	var v := absf(p.z - dc) / ((Plan.BLADE_D1 - Plan.BLADE_D0) * 0.5)
	var k := clampf(1.0 - maxf(u, v), 0.0, 1.0)
	return Plan.LIT.lerp(Plan.LIT_HOT, k)


func cap_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.WALL, p, n), p, n, cap_src)


# -------------------------------------------------------------------------------------------
# solids

## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; sides cut at `cuts`.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.sort()
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A closed prism: the convex polygon `base` (world points) swept along `ext`.
func prism(base: PackedVector3Array, ext: Vector3, sh) -> void:
	var cen := Vector3.ZERO
	for p in base:
		cen += p
	cen /= float(base.size())
	var en := ext.normalized()
	var top := PackedVector3Array()
	for p in base:
		top.append(p + ext)
	b.poly(base, sh, -en)
	b.poly(top, sh, en)
	for i in base.size():
		var a: Vector3 = base[i]
		var c: Vector3 = base[(i + 1) % base.size()]
		var n := (c - a).cross(en).normalized()
		if n.dot((a + c) * 0.5 - cen) < 0.0:
			n = -n
		b.quad(a, c, c + ext, a + ext, sh, n)


## A flat grid of quads p0 + u * i / nu + v * j / nv, facing n (for faces that take painted light).
func quad_grid(p0: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, sh, n: Vector3) -> void:
	for i in nu:
		for j in nv:
			var a := p0 + u * (float(i) / nu) + v * (float(j) / nv)
			var du := u / float(nu)
			var dv := v / float(nv)
			b.quad(a, a + du, a + du + dv, a + dv, sh, n)


## Lighter strips on the four vertical corners of a box.
func _edges(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var esh := Callable(self, "edge_col")
	for cx in [[x0 - EDGE_O, x0 + EDGE_W], [x1 - EDGE_W, x1 + EDGE_O]]:
		for cd in [[d0 - EDGE_O, d0 + EDGE_W], [d1 - EDGE_W, d1 + EDGE_O]]:
			box(cx[0], cx[1], y0, y1, cd[0], cd[1], esh, false, false)


## One lighter strip on the vertical corner at (x, d) whose faces look toward sx (x) and sd (d).
func _corner(x: float, d: float, sx: float, sd: float, y0: float, y1: float) -> void:
	var xr := [x - EDGE_W, x + EDGE_O] if sx > 0.0 else [x - EDGE_O, x + EDGE_W]
	var dr := [d - EDGE_W, d + EDGE_O] if sd > 0.0 else [d - EDGE_O, d + EDGE_W]
	box(xr[0], xr[1], y0, y1, dr[0], dr[1], Callable(self, "edge_col"), false, false)


## A walkable slab (plan rect at walking height y) standing out from a face, on a stepped corbel
## course along that face: the face is the rect's +x side (west-face landings) or, with
## on_west false, its +d side (the front face).
func _landing(r: Rect2, y: float, on_west: bool) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var d0 := r.position.y
	var d1 := r.end.y
	var t := Plan.SLAB_T
	var wsh := Callable(self, "wall_col")
	box(x0, x1, y - t, y, d0, d1 + (0.0 if on_west else 0.5), wsh)
	if on_west:
		var w := x1 - x0
		box(x1 - w * 0.55, x1, y - t - 5.0, y - t, d0, d1, wsh)
		box(x1 - w * 0.25, x1, y - t - 10.0, y - t - 5.0, d0, d1, wsh)
	else:
		var w := d1 - d0
		box(x0, x1, y - t - 5.0, y - t, d1 - w * 0.55, d1 + 0.5, wsh)
		box(x0, x1, y - t - 10.0, y - t - 5.0, d1 - w * 0.25, d1 + 0.5, wsh)


## The cove under the L1 base course: four sloped faces from half width h0 at y0 to h1 at y1.
func _cove(h0: float, h1: float, y0: float, y1: float) -> void:
	var sh := Callable(self, "reveal_col")
	var dy := y1 - y0
	var dh := h1 - h0
	var ln := sqrt(dy * dy + dh * dh)
	var ou := dy / ln
	var dn := -dh / ln
	b.quad(Vector3(-h0, y0, h0), Vector3(h0, y0, h0), Vector3(h1, y1, h1), Vector3(-h1, y1, h1), sh, Vector3(0, dn, ou))
	b.quad(Vector3(-h0, y0, -h0), Vector3(h0, y0, -h0), Vector3(h1, y1, -h1), Vector3(-h1, y1, -h1), sh, Vector3(0, dn, -ou))
	b.quad(Vector3(h0, y0, -h0), Vector3(h0, y0, h0), Vector3(h1, y1, h1), Vector3(h1, y1, -h1), sh, Vector3(ou, dn, 0))
	b.quad(Vector3(-h0, y0, -h0), Vector3(-h0, y0, h0), Vector3(-h1, y1, h1), Vector3(-h1, y1, -h1), sh, Vector3(-ou, dn, 0))


# -------------------------------------------------------------------------------------------
# masses with recessed faces

## A face frame of the box x0..x1, d0..d1: side, plane, outward normal, world t direction.
func _frame(f: String, x0: float, x1: float, d0: float, d1: float) -> Dictionary:
	match f:
		"S": return {"f": f, "plane": d0, "n": Kit.N_SOUTH, "t": Vector3(1, 0, 0), "t0": x0, "t1": x1}
		"N": return {"f": f, "plane": d1, "n": Kit.N_NORTH, "t": Vector3(1, 0, 0), "t0": x0, "t1": x1}
		"E": return {"f": f, "plane": x1, "n": Kit.N_EAST, "t": Vector3(0, 0, -1), "t0": d0, "t1": d1}
		_: return {"f": f, "plane": x0, "n": Kit.N_WEST, "t": Vector3(0, 0, -1), "t0": d0, "t1": d1}


## World point of a face frame at (t along, o inward from the face plane, y).
func _fp(fr: Dictionary, t: float, o: float, y: float) -> Vector3:
	var pl: float = fr["plane"]
	match String(fr["f"]):
		"S": return Vector3(t, y, -(pl + o))
		"N": return Vector3(t, y, -(pl - o))
		"E": return Vector3(pl - o, y, -t)
		_: return Vector3(pl + o, y, -t)


## A closed box in a face frame (t0..t1, o0..o1 inward, y0..y1).
func _piece(fr: Dictionary, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh) -> void:
	if t1 - t0 < 0.01 or o1 - o0 < 0.01 or y1 - y0 < 0.01:
		return
	var a := _fp(fr, t0, o0, y0)
	var c := _fp(fr, t1, o1, y1)
	box(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(-a.z, -c.z), maxf(-a.z, -c.z), sh)


## The spans of lo..hi not covered by the [a, b] gaps.
func _complement(lo: float, hi: float, gaps: Array) -> Array:
	var gs := gaps.duplicate()
	gs.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	var out: Array = []
	var x := lo
	for g in gs:
		if float(g[0]) > x + 0.01:
			out.append([x, minf(float(g[0]), hi)])
		x = maxf(x, float(g[1]))
	if hi > x + 0.01:
		out.append([x, hi])
	return out


## A mass x0..x1, y0..y1, d0..d1: a core inset on every face listed in `skins`, plus the skin
## layers {face: [[o0, o1, [[t0, t1, sy0, sy1, arched], ...]], ...]} cut round their slots.
func _mass(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, skins: Dictionary, top := true, bottom := true) -> void:
	var ins := {"S": 0.0, "N": 0.0, "E": 0.0, "W": 0.0}
	for f in skins:
		for layer in skins[f]:
			ins[f] = maxf(float(ins[f]), float(layer[1]))
	box(x0 + float(ins["W"]), x1 - float(ins["E"]), y0, y1, d0 + float(ins["S"]), d1 - float(ins["N"]), Callable(self, "core_col").bind(ins), top, bottom)
	for f in skins:
		var fr := _frame(f, x0, x1, d0, d1)
		for layer in skins[f]:
			var o0: float = layer[0]
			var o1: float = layer[1]
			var psh := Callable(self, "pier_col").bind(fr["n"], o0)
			var slots: Array = layer[2]
			var ys: Array = [y0, y1]
			for s in slots:
				for yy in [float(s[2]), float(s[3])]:
					if yy > y0 + 0.01 and yy < y1 - 0.01 and not ys.has(yy):
						ys.append(yy)
			ys.sort()
			for i in ys.size() - 1:
				var ya: float = ys[i]
				var yb: float = ys[i + 1]
				var gaps: Array = []
				for s in slots:
					if float(s[2]) <= ya + 0.01 and float(s[3]) >= yb - 0.01:
						gaps.append([float(s[0]), float(s[1])])
				for span in _complement(float(fr["t0"]), float(fr["t1"]), gaps):
					_piece(fr, span[0], span[1], o0, o1, ya, yb, psh)
			for s in slots:
				if s[4]:
					_spandrel(fr, float(s[0]), float(s[1]), float(s[3]), o0, o1, psh)


## The round head of an arched slot t0..t1 with its crown at yc, in the layer o0..o1: the solid
## between the semicircle and the square above the springing line, closed.
func _spandrel(fr: Dictionary, t0: float, t1: float, yc: float, o0: float, o1: float, sh) -> void:
	var r := (t1 - t0) * 0.5
	var tc := (t0 + t1) * 0.5
	var ys := yc - r
	var n_out: Vector3 = fr["n"]
	var tw: Vector3 = fr["t"]
	var rsh := Callable(self, "reveal_col")
	for k in ARC_SEGS:
		var a0 := PI - PI * float(k) / ARC_SEGS
		var a1 := PI - PI * float(k + 1) / ARC_SEGS
		var ta := tc + r * cos(a0)
		var tb := tc + r * cos(a1)
		var ya := ys + r * sin(a0)
		var yb := ys + r * sin(a1)
		for side in [[o0, n_out], [o1, -n_out]]:
			var o: float = side[0]
			var nn: Vector3 = side[1]
			var pa := _fp(fr, ta, o, ya)
			var pb := _fp(fr, tb, o, yb)
			var qa := _fp(fr, ta, o, yc)
			var qb := _fp(fr, tb, o, yc)
			if yc - ya > 0.01 or yc - yb > 0.01:
				if yc - ya < 0.01:
					b.tri(pa, pb, qb, sh, nn)
				elif yc - yb < 0.01:
					b.tri(pa, pb, qa, sh, nn)
				else:
					b.quad(pa, pb, qb, qa, sh, nn)
		var am := (a0 + a1) * 0.5
		var n_in := (-tw * cos(am) - Vector3.UP * sin(am)).normalized()
		b.quad(_fp(fr, ta, o0, ya), _fp(fr, tb, o0, yb), _fp(fr, tb, o1, yb), _fp(fr, ta, o1, ya), rsh, n_in)
	# the sides at t0 / t1 and the top (inside neighbouring pieces, but closed all the same)
	b.quad(_fp(fr, t0, o0, ys), _fp(fr, t0, o1, ys), _fp(fr, t0, o1, yc), _fp(fr, t0, o0, yc), sh, -tw)
	b.quad(_fp(fr, t1, o0, ys), _fp(fr, t1, o1, ys), _fp(fr, t1, o1, yc), _fp(fr, t1, o0, yc), sh, tw)
	b.quad(_fp(fr, t0, o0, yc), _fp(fr, t1, o0, yc), _fp(fr, t1, o1, yc), _fp(fr, t0, o1, yc), Plan.DEEP, Vector3.UP)
