extends RefCounted
## THE MONTFORT, pass 1: the PLAN AND THE MASSING, the whole building in one region file with one
## marked section per part of apartments/plan.gd (BASE / BLOCK / TOWER / CROWN / FRONT). Split it
## into regions/base.gd, block.gd, tower.gd, crown.gd, front.gd in a later pass (copy the helpers
## at the bottom into each part and list the parts in scene.gd REGIONS).
##
## FORM: the real silhouette only: the trunk with stepped buttress piers into the haze, the base
##   to L4 with corner pylons and two piers a face, the garage mouth (west, L1), the L2 tradesmen's
##   door (front), the drop-off terrace at L4 with its edge fascia, the block L4..L5 with the rich
##   door's 30 x 66 hole and three nested reveals, the cornice, the two-pitch mansard, the tower A
##   (+-35) to L6 and B (+-30) to L8 with the light-well slot on the back, the five canted oriels
##   with their dark glass, the lift court cut into the east side with the spine and its dark slot,
##   the pergola crown (posts, lintels, beams, parapet, tank house), the canopy with MONTFORT.
## LIGHT (rough, painted, no engine lights): the murder pane (hot) with a crossed halo, the lit
##   glass stair column in the centre oriel, the door at the back of the reveals lighting them, the
##   canopy's underside lighting the terrace floor, the garden's glow lighting the inner faces of
##   the crown. Everything else is the plan's stone gradient (Plan.stone_col).
## NOT YET (later passes): windows other than the oriel glass, panes and bars, ornament, rails,
##   terrace furniture, the ledge's corbels and stair, the garage's bays and office, the apron's
##   trusses, the lift stops and cab, figures.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://apartments/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const EDGE_W := 0.9
const EDGE_O := 0.08
const EDGE_MIX := 0.42

var b
var cuts: Array = []
var src_door: Array = []
var src_canopy: Array = []
var src_garden: Array = []
var src_terrace: Array = []
var src_soffit: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_setup()
	_base()
	_block()
	_tower()
	_crown()
	_front()


func _setup() -> void:
	cuts = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	var l4 := Plan.entry_y()
	for dy in [2.0, 5.0, 9.0, 14.0, 20.0, 28.0, 40.0, 54.0]:
		cuts.append(l4 + dy)
	for y in [Plan.layer_y(Plan.L5), Plan.cornice_top(), Plan.layer_y(Plan.L6), Plan.layer_y(Plan.L8), Plan.lid_y0()]:
		cuts.append(y)
	cuts.append(Plan.mansard_top())
	var l8 := Plan.layer_y(Plan.L8)
	for dy in [1.0, 3.0, 6.0, 10.0, 15.0, 20.0]:
		cuts.append(l8 + dy)
	cuts.sort()
	var dz := -(Plan.block_front() + Plan.DOOR_HOLE_D) + 0.2
	src_door = [Light.area(Vector3(0, l4 + Plan.DOOR.y * 0.5, dz), Vector3(0, 0, 1),
		Vector3(Plan.DOOR.x * 0.5, 0, 0), Vector3(0, Plan.DOOR.y * 0.5, 0), 1.3, 12.0)]
	var cz := -Plan.block_front() + Plan.CANOPY.y * 0.5
	src_canopy = [Light.area(Vector3(0, l4 + Plan.CANOPY_Y - 0.1, cz), Vector3(0, -1, 0),
		Vector3(Plan.CANOPY.x * 0.5 - 2.0, 0, 0), Vector3(0, 0, Plan.CANOPY.y * 0.5 - 1.0), 0.7, 9.0)]
	src_terrace = src_canopy + src_door
	src_garden = [Light.area(Vector3(0, l8 + 0.4, 22.0), Vector3(0, 1, 0),
		Vector3(19, 0, 0), Vector3(0, 0, 16), 0.9, 14.0)]
	src_soffit = [Light.area(Vector3(0, l8 + 1.0, 22.0), Vector3(0, 1, 0),
		Vector3(19, 0, 0), Vector3(0, 0, 16), 1.2, 24.0)]


# ===========================================================================================
# ---- BASE: ground .. L4 (move to regions/base.gd)

func _base() -> void:
	var g := Plan.ground_y()
	var l1 := Plan.layer_y(Plan.L1)
	var l2 := Plan.layer_y(Plan.L2)
	var l4 := Plan.entry_y()
	var hb := Plan.HALF_BASE
	var ht := Plan.HALF_TRUNK
	var wall := Callable(self, "wall_col")
	var pier := Callable(self, "pier_col")
	var deep := Callable(self, "deep_col")

	# the trunk: a plain core and three stepped buttress piers a face, into the haze
	box(-ht, ht, g, l1, -ht, ht, wall, true, false)
	var y_step: float = l1 + Plan.BUTTRESS_STEP_Y
	for face in 4:
		for t in Plan.BUTTRESS_T:
			for k in 2:
				var out: float = Plan.BUTTRESS_OUT[k]
				var ya: float = g if k == 0 else y_step
				var yb: float = y_step if k == 0 else l1
				var w: float = Plan.BUTTRESS_W * (1.0 if k == 0 else 0.8)
				_face_box(face, float(t) - w * 0.5, float(t) + w * 0.5, ht - 1.0, ht + out, ya, yb, pier)

	# the base L1..L4: the west strip with the garage mouth, the centre with the L2 door, the two
	# east pieces either side of the lift court
	var gd := Plan.GARAGE.x * 0.5
	box_hole_w(-hb, Plan.GARAGE_STRIP_X, l1, l4, -hb, hb, -gd, gd, l1, l1 + Plan.GARAGE.y, Plan.GARAGE_D, wall, deep)
	var dx0 := Plan.L2_DOOR_X - Plan.L2_DOOR.x * 0.5
	var dx1 := Plan.L2_DOOR_X + Plan.L2_DOOR.x * 0.5
	var s: Array = Plan.lift_slot()
	var sb: float = s[0]
	box_hole_s(Plan.GARAGE_STRIP_X, sb, l1, l4, -hb, hb, dx0, dx1, l2, l2 + Plan.L2_DOOR.y, Plan.L2_DOOR_D, wall, deep)
	# the strip between the slot's back and the court's back wall, the slot cut out of it
	box(sb, Plan.COURT_X0, l1, l4, -hb, s[2], wall, false, true)
	box(sb, Plan.COURT_X0, l1, l4, s[3], hb, wall, false, true)
	# the L2 door's inner step (a second, narrower reveal) and the door
	var rv := Plan.L2_REVEAL
	box(dx0, dx0 + rv, l2, l2 + Plan.L2_DOOR.y - rv, -hb + 1.5, -hb + Plan.L2_DOOR_D, pier, true, false)
	box(dx1 - rv, dx1, l2, l2 + Plan.L2_DOOR.y - rv, -hb + 1.5, -hb + Plan.L2_DOOR_D, pier, true, false)
	box(dx0, dx1, l2 + Plan.L2_DOOR.y - rv, l2 + Plan.L2_DOOR.y, -hb + 1.5, -hb + Plan.L2_DOOR_D, pier, false, true)
	_lit_quad_s(Plan.L2_DOOR_X - 2.0, Plan.L2_DOOR_X + 2.0, l2, l2 + 8.0, -hb + Plan.L2_DOOR_D - 0.05, Plan.LIT, 0.75)
	box(Plan.COURT_X0, hb, l1, l4, -hb, Plan.COURT_D.x, wall, false, true)
	box(Plan.COURT_X0, hb, l1, l4, Plan.COURT_D.y, hb, wall, false, true)
	# the court's floor at L1 (the trunk is narrower than the base)
	box(Plan.COURT_X0, hb, l1 - 2.0, l1, Plan.COURT_D.x, Plan.COURT_D.y, pier)

	# the base's piers: corner pylons wrapping each corner, two piers on the front and the back
	var po := Plan.PYLON_OUT
	var top := l4 - 3.0
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (hb - Plan.PYLON_W)
			var xb: float = sx * (hb + po)
			var da: float = sd * (hb - Plan.PYLON_W)
			var db: float = sd * (hb + po)
			var yt: float = top if sd < 0.0 else l4
			box(minf(xa, xb), maxf(xa, xb), l1, yt, minf(da, db), maxf(da, db), pier, sd < 0.0, true)
			_edges(minf(xa, xb), maxf(xa, xb), minf(da, db), maxf(da, db), l1, yt, sx, sd)
	var w := Plan.BASE_PIER_W * 0.5
	var l5 := Plan.layer_y(Plan.L5)
	for t in Plan.BASE_PIER_T:
		box(float(t) - w, float(t) + w, l1, top, -hb - Plan.BASE_PIER_OUT, -hb, pier)
	# the side and back piers run on up through the block to the cornice: L1..L5 unbroken
	for t in Plan.BASE_PIER_T:
		box(float(t) - w, float(t) + w, l1, l5, hb, hb + Plan.BASE_PIER_OUT, pier, false, true)
	for t in Plan.SIDE_PIER_D_WEST:
		box(-hb - Plan.BASE_PIER_OUT, -hb, l1, l5, float(t) - w, float(t) + w, pier, false, true)
	for t in Plan.SIDE_PIER_D_EAST:
		box(hb, hb + Plan.BASE_PIER_OUT, l1, l5, float(t) - w, float(t) + w, pier, false, true)

	# the terrace's edge: a fascia band along the front, the deck's lip
	box(-hb - po, hb + po, l4 - 3.0, l4, -hb - po, -hb, pier)
	# the garage: hood slab over the mouth, the apron below it
	box(-hb - Plan.GARAGE_HOOD.x, -hb, l1 + Plan.GARAGE.y, l1 + Plan.GARAGE.y + Plan.GARAGE_HOOD.y, -gd - 4.0, gd + 4.0, pier)
	box(-hb - Plan.APRON.y, -hb, l1 - 1.5, l1, -Plan.APRON.x * 0.5, Plan.APRON.x * 0.5, pier)
	# the L2 tradesmen's ledge
	box(Plan.L2_DOOR_X - Plan.L2_LEDGE.x * 0.5, Plan.L2_DOOR_X + Plan.L2_LEDGE.x * 0.5, l2 - 1.5, l2,
		-hb - Plan.L2_LEDGE.y, -hb, pier)

	# the lift spine: L1 .. L8 + head, the slot open to the east
	var sx0: float = Plan.SPINE_X.x
	var sx1: float = Plan.SPINE_X.y
	var st := Plan.slot_top()
	var yh := Plan.layer_y(Plan.L8) + Plan.SPINE_HEAD
	box(sx0, sx1, l1, yh, Plan.SPINE_D.x, s[2], pier)
	box(sx0, sx1, l1, yh, s[3], Plan.SPINE_D.y, pier)
	box(sx0, s[0], l1, st, s[2], s[3], Plan.DEEP)
	box(sx0, sx1, st, yh, s[2], s[3], pier)
	_court_shadow()
	_edges(sx0, sx1, Plan.SPINE_D.x, Plan.SPINE_D.y, l1, yh, 1.0, -1.0)
	_edges(sx0, sx1, Plan.SPINE_D.x, Plan.SPINE_D.y, l1, yh, 1.0, 1.0)

	# the terrace floor (and the door hole's floor), a grid so the canopy's light falls on it
	_floor(-hb, hb, -hb, Plan.block_front(), l4, 28, 4)
	_floor(-Plan.DOOR_FRAME.x * 0.5, Plan.DOOR_FRAME.x * 0.5, Plan.block_front(), Plan.block_front() + Plan.DOOR_HOLE_D, l4, 6, 2)


# ===========================================================================================
# ---- BLOCK: L4 .. mansard_top() (move to regions/block.gd)

func _block() -> void:
	var l4 := Plan.entry_y()
	var l5 := Plan.layer_y(Plan.L5)
	var hb := Plan.HALF_BASE
	var bf := Plan.block_front()
	var wall := Callable(self, "wall_col")
	var pier := Callable(self, "pier_col")
	var dr := Plan.door_rect()
	var hx := dr.size.x * 0.5
	var hy1 := dr.end.y
	var back := bf + Plan.DOOR_HOLE_D

	var s: Array = Plan.lift_slot()
	var sb: float = s[0]
	box_hole_s(-hb, sb, l4, l5, bf, hb, -hx, hx, l4, hy1, Plan.DOOR_HOLE_D, wall, Callable(self, "door_col"), false, false)
	box(sb, Plan.COURT_X0, l4, l5, bf, s[2], wall, false, false)
	box(sb, Plan.COURT_X0, l4, l5, s[3], hb, wall, false, false)
	box(Plan.COURT_X0, hb, l4, l5, bf, Plan.COURT_D.x, wall, false, false)
	box(Plan.COURT_X0, hb, l4, l5, Plan.COURT_D.y, hb, wall, false, false)

	# the block's corner pylons (front wings and back)
	var po := Plan.PYLON_OUT
	for sx in [-1.0, 1.0]:
		for c in [[bf - po, bf + Plan.PYLON_W], [hb - Plan.PYLON_W, hb + po]]:
			var xa: float = sx * (hb - Plan.PYLON_W)
			var xb: float = sx * (hb + po)
			box(minf(xa, xb), maxf(xa, xb), l4, l5, c[0], c[1], pier, true, false)
			_edges(minf(xa, xb), maxf(xa, xb), c[0], c[1], l4, l5, sx, -1.0 if c[0] < 0.0 else 1.0)

	# the door's three nested reveals, stepping in toward the door at the back
	var dcol := Callable(self, "door_col")
	for k in Plan.DOOR_REVEALS:
		var st := Plan.DOOR_REVEAL_STEP
		var o := hx - st * k
		var i := o - st
		var h_o := hy1 - st * k
		var h_i := h_o - st
		var d0 := bf + 2.0 * (k + 1)
		box(-o, -i, l4, h_o, d0, back, dcol, false, false)
		box(i, o, l4, h_o, d0, back, dcol, false, false)
		box(-i, i, h_i, h_o, d0, back, dcol, false, true)
	# the door at the back, and a tall dim glass panel above it filling the inner opening
	var inner := hx - Plan.DOOR_REVEAL_STEP * Plan.DOOR_REVEALS
	var top_in := hy1 - Plan.DOOR_REVEAL_STEP * Plan.DOOR_REVEALS
	_lit_quad_s(-Plan.DOOR.x * 0.5, Plan.DOOR.x * 0.5, l4, l4 + Plan.DOOR.y, back - 0.06, Plan.LIT_HOT, 1.0)
	_lit_quad_s(-inner + 1.0, inner - 1.0, l4 + Plan.DOOR.y + 3.0, top_in - 2.0, back - 0.05, Plan.LIT, 0.35)

	# the cornice: a slab over the block, the court and the slot left open
	var co := Plan.CORNICE_OUT
	var cy := Plan.cornice_top()
	box(-hb - co, sb, l5, cy, bf - co, hb + co, pier, false, true)
	box(sb, Plan.COURT_X0, l5, cy, bf - co, s[2], pier, false, true)
	box(sb, Plan.COURT_X0, l5, cy, s[3], hb + co, pier, false, true)
	box(Plan.COURT_X0, hb + co, l5, cy, bf - co, Plan.COURT_D.x, pier, false, true)
	box(Plan.COURT_X0, hb + co, l5, cy, Plan.COURT_D.y, hb + co, pier, false, true)
	# the cornice's ledge in front of the shoulders (between its edge and the mansard's front)
	box(-hb - co, hb + co, cy - 0.01, cy, bf - co, Plan.MANSARD_FRONT, pier, true, false)

	# the MANSARD: one steep pitch from the eaves up against the tower's flanks (x +-HALF_TOWER at
	# mansard_top()), the fronts vertical behind the oriels, a hip behind the tower leaning on its
	# back wall. Every piece is a slice of the same planes, so the slopes run on across the seams;
	# the east shoulder is cut by the lift court and the slot. No flat top anywhere.
	var slate := Callable(self, "slate_col")
	var y1 := Plan.mansard_top()
	var ht := Plan.HALF_TOWER
	var x0 := -hb - co
	var x1 := hb + co
	var mf := Plan.MANSARD_FRONT
	var run := x1 - ht
	frustum(x0, -ht, mf, 0.0, cy, y1, [run, 0.0, 0.0, 0.0], slate)
	frustum(ht, x1, mf, Plan.COURT_D.x, cy, y1, [0.0, run, 0.0, 0.0], slate)
	frustum(ht, x1, Plan.COURT_D.y, 0.0, cy, y1, [0.0, run, 0.0, 0.0], slate)
	# the court's back wall above the cornice (steeper, it rises to the tower beside the spine)
	frustum(ht, Plan.COURT_X0, Plan.COURT_D.x, s[2], cy, y1, [0.0, Plan.COURT_X0 - ht, 0.0, 0.0], slate)
	frustum(ht, Plan.COURT_X0, s[3], Plan.COURT_D.y, cy, y1, [0.0, Plan.COURT_X0 - ht, 0.0, 0.0], slate)
	# the hip behind the tower: its ridge is the tower's back wall at mansard_top()
	frustum(x0, x1, 0.0, hb + co, cy, y1, [run, run, 0.0, hb + co], slate)


# ===========================================================================================
# ---- TOWER: L5 .. L8 (move to regions/tower.gd)

func _tower() -> void:
	var l5 := Plan.layer_y(Plan.L5)
	var l6 := Plan.layer_y(Plan.L6)
	var l8 := Plan.layer_y(Plan.L8)
	var wall := Callable(self, "wall_col")
	var pier := Callable(self, "pier_col")
	var deep := Callable(self, "deep_col")
	var garden := Callable(self, "garden_col")
	var hw := Plan.WELL_W * 0.5
	var outer := Plan.oriel_x(Plan.ORIEL_N - 1) + Plan.ORIEL_W * 0.5
	var h := Plan.HALF_TOWER
	box(-h, -hw, l5, l8, Plan.TOWER_CORE, Plan.TOWER_BACK, wall, true, false, garden)
	box(hw, h, l5, l8, Plan.TOWER_CORE, Plan.TOWER_BACK, wall, true, false, garden)
	# the light well on the back starts above the mansard's hip (its foot is the lower piece's top)
	var ym := Plan.mansard_top()
	box(-hw, hw, l5, ym, Plan.TOWER_CORE, Plan.TOWER_BACK, wall, true, false)
	box(-hw, hw, ym, l8, Plan.TOWER_CORE, Plan.TOWER_BACK - Plan.WELL_D, wall, true, false, garden)
	# the stone between the oriels in deep shadow (a sheet 1 cm in front of the core)
	_core_shadow(-outer, outer, l5, l8)
	_rect_box_x(-hw, hw, ym, l8, Plan.TOWER_BACK - Plan.WELL_D, Plan.TOWER_BACK, deep)
	# the front corner piers beside the outer oriels
	box(-h, -outer, l5, l8, Plan.TOWER_FRONT, Plan.TOWER_CORE, pier, true, false)
	box(outer, h, l5, l8, Plan.TOWER_FRONT, Plan.TOWER_CORE, pier, true, false)
	for sx in [-1.0, 1.0]:
		_edges(-h if sx < 0.0 else outer, -outer if sx < 0.0 else h, Plan.TOWER_FRONT, Plan.TOWER_CORE, l5, l8, sx, -1.0)
		_edges(-h if sx < 0.0 else h - 1.0, -h + 1.0 if sx < 0.0 else h, Plan.TOWER_BACK - 1.0, Plan.TOWER_BACK, l5, l8, sx, 1.0)

	# the five oriels from the cornice; POST_ORIELS run on through the garden as the belvedere's
	# posts up to the lid, the others end on the parapet
	var oc := Callable(self, "oriel_col")
	for i in Plan.ORIEL_N:
		var yt := Plan.lid_y0() if i in Plan.POST_ORIELS else l8 + Plan.PARAPET_H
		prism(Plan.oriel_outline(Plan.oriel_x(i)), Plan.oriel_y0(), yt, oc)

	# the lift's landing galleries (slabs; rails and colliders in a later pass) and their doorways
	for g in Plan.gallery_rects():
		var gy: float = g["y"]
		for r in g["rects"]:
			box(r.position.x, r.end.x, gy - Plan.GALLERY_T, gy, r.position.y, r.end.y, pier)
		if gy < l8 - 1.0:
			var dr: Rect2 = g["door"]
			_lit_quad_e(dr.end.x + 0.03, dr.position.y, dr.end.y, gy, gy + 5.0, Plan.LIT, 0.5)

	# their glass: one tall dark run on each front face; the centre one lit as the stair column
	# from L5 to L6; the murder pane in oriel MURDER_ORIEL
	var df := Plan.TOWER_FRONT - Plan.ORIEL_OUT - 0.05
	var g0 := Plan.oriel_y0() + 8.0
	var g1 := l8 - 6.0
	var gw := Plan.ORIEL_FACE_W * 0.5 - 0.7
	for i in Plan.ORIEL_N:
		var x := Plan.oriel_x(i)
		if i * 2 == Plan.ORIEL_N - 1:
			_lit_quad_s(x - gw, x + gw, g0, l6 - 4.0, df - 0.02, Plan.LIT, 0.8)
			_glass_s(x - gw, x + gw, l6 + 4.0, g1, df)
			_halo(Vector3(x, (g0 + l6) * 0.5, -df + 1.5), 9.0, Plan.LIT, 0.22, 1.0, 4.0)
		else:
			_glass_s(x - gw, x + gw, g0, g1, df)
	var mx := Plan.oriel_x(Plan.MURDER_ORIEL)
	var my := Plan.murder_y()
	var pw := Plan.MURDER_PANE.x * 0.5
	var ph := Plan.MURDER_PANE.y
	_lit_quad_s(mx - pw, mx + pw, my, my + ph * 0.75, df - 0.04, Plan.LIT_HOT, 1.0)
	_lit_quad_s(mx - pw, mx + pw, my + ph * 0.75, my + ph, df - 0.04, Plan.LIT, 0.45)
	_halo(Vector3(mx, my + ph * 0.45, -df + 1.0), 11.0, Plan.LIT_HOT, 0.42, 1.0, 1.4)


# ===========================================================================================
# ---- CROWN: L8 .. top_y() (move to regions/crown.gd)

func _crown() -> void:
	var l8 := Plan.layer_y(Plan.L8)
	var p := Plan.PARAPET_H
	var y0 := Plan.lid_y0()
	var y1 := Plan.top_y()
	var c := Callable(self, "garden_col")
	var h := Plan.HALF_TOWER
	var wt := Plan.WALL_T
	var core := Plan.TOWER_CORE
	var bay := core + Plan.SIDE_OPEN_D
	# the parapet on the front (between the oriel posts) and in the sides' open front bays
	box(-h, h, l8, l8 + p, Plan.TOWER_FRONT, core, c, true, true)
	box(-h, -h + wt, l8, l8 + p, core, bay, c, true, false)
	box(h - wt, h, l8, l8 + p, core, bay, c, true, false)
	# the closed side walls behind the open bays and the closed back wall: the lantern opens to the
	# front only
	box(-h, -h + wt, l8, y0, bay, Plan.TOWER_BACK - wt, c, false, false)
	box(h - wt, h, l8, y0, bay, Plan.TOWER_BACK - wt, c, false, false)
	box(-h, h, l8, y0, Plan.TOWER_BACK - wt, Plan.TOWER_BACK, c, false, false)
	# the tank house against the back wall, up to the lid
	var tw := Plan.TANK.x * 0.5
	box(-tw, tw, l8, y0, Plan.TOWER_BACK - wt - Plan.TANK.y, Plan.TOWER_BACK - wt, c, false, false)
	# the LID: one continuous flat slab over the whole tower, overhanging all round
	var lo := Plan.LID_OVER
	var dfr := Plan.TOWER_FRONT - Plan.ORIEL_OUT
	box(-h - lo, h + lo, y0, y1, dfr - lo, Plan.TOWER_BACK + lo, Callable(self, "pier_col"))
	for sx in [-1.0, 1.0]:
		_edges(-h - lo if sx < 0.0 else h + lo - 1.0, -h - lo + 1.0 if sx < 0.0 else h + lo, dfr - lo, dfr - lo + 1.0, y0, y1, sx, -1.0)
	# its warm soffit (the garden's glow) and the garden floor, gridded so the light falls off
	_grid(-h + wt, h - wt, dfr, Plan.TOWER_BACK - wt, y0 - 0.03, 10, 8, Callable(self, "soffit_col"), Kit.N_DOWN)
	_grid(-h + wt, h - wt, core, Plan.TOWER_BACK - wt, l8 + 0.03, 8, 6, c, Kit.N_UP)
	# the glow in the open band, seen from the front
	_halo(Vector3(0, l8 + p + Plan.OPEN_H * 0.45, -core + 1.0), 26.0, Plan.LIT, 0.2, 1.3, 0.55)


# ===========================================================================================
# ---- FRONT: add-ons (move to regions/front.gd)

func _front() -> void:
	var l4 := Plan.entry_y()
	var bf := Plan.block_front()
	var cw := Plan.CANOPY.x * 0.5
	var y0 := l4 + Plan.CANOPY_Y
	var y1 := y0 + Plan.CANOPY.z
	var d0 := bf - Plan.CANOPY.y
	box(-cw, cw, y0, y1, d0, bf, Callable(self, "pier_col"), true, false)
	# the lit underside
	var a := Vector3(-cw, y0 - 0.02, -d0)
	var bb := Vector3(cw, y0 - 0.02, -d0)
	var cc := Vector3(cw, y0 - 0.02, -bf)
	var dd := Vector3(-cw, y0 - 0.02, -bf)
	b.quad(a, bb, cc, dd, Plan.LIT.darkened(0.25), Kit.N_DOWN)
	# MONTFORT on the canopy's front edge
	var side := Plan.DEEP.lerp(Plan.LIT, 0.2)
	Letters.emit(b, Plan.NAME, Vector3(0, y1, -(d0 + 0.6)), Vector3(0, 0, 1), Plan.SIGN_H, Plan.LIT_HOT, {"depth": 0.4, "side": side})
	# the letters stand free on the canopy: a thin dark board behind them closes their backs
	var lw := Letters.width(Plan.NAME, Plan.SIGN_H, {}) * 0.5 + 0.6
	box(-lw, lw, y1, y1 + Plan.SIGN_H + 0.6, d0 + 0.6, d0 + 1.0, Plan.DEEP)
	_halo(Vector3(0, y1 + Plan.SIGN_H * 0.5, -d0 + 1.0), 26.0, Plan.LIT, 0.12, 1.0, 0.35)


# ===========================================================================================
# colour

func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


## Recess walls and slot sides: the stone half way to DEEP.
func deep_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.55)


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## The rich door's hole and reveals: recess stone lit by the door.
func door_col(p: Vector3, n: Vector3) -> Color:
	var c := deep_col(p, n) if absf(n.y) < 0.5 else Plan.DEEP
	return Light.lit(c, p, n, src_door)


## The mansard's slate: darker than any wall, its gradient kept; near-flat tops DEEP.
func slate_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.85 or n.y < -0.5:
		return Plan.DEEP
	return Light.stone(Plan.SLATE, n, p.y, Plan.stone_lift(), 1.0)


## The oriels: front faces the lightest stone (PIER), straight sides a wall, cants between.
func oriel_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var c: Color
	if n.z > 0.95:
		c = Plan.stone_col(Plan.PIER, p, n)
	elif absf(n.x) > 0.95:
		c = Plan.stone_col(Plan.WALL_X, p, n).lerp(Plan.DEEP, 0.25)
	else:
		c = Plan.stone_col(Plan.PIER, p, n)
	return Light.lit(c, p, n, src_garden)


## Crown faces: stone, lit from below by the garden.
func garden_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.DEEP if absf(n.y) > 0.5 else Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(c, p, n, src_garden)


## The belvedere lid's underside: lit warm by the garden below.
func soffit_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.DEEP.lerp(Plan.LIT, 0.08), p, n, src_soffit, 1.3)


## The recessed stone between the oriels: near DEEP, so the oriels read as the strongest verticals.
func core_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.78)


func terrace_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.DEEP, p, n, src_terrace, 0.8)


# ===========================================================================================
# helpers

## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; sides cut at `cuts`.
## top_sh: an optional shade for the top face (default DEEP).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true, top_sh = null) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP if top_sh == null else top_sh, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A box whose SOUTH face (d0) has a rectangular hole x hx0..hx1, y hy0..hy1, hd deep.
## The hole's sides take `hsh`.
func box_hole_s(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, hx0: float, hx1: float, hy0: float, hy1: float, hd: float, sh, hsh, top := false, bottom := true) -> void:
	box(x0, hx0, y0, y1, d0, d1, sh, top, bottom)
	box(hx1, x1, y0, y1, d0, d1, sh, top, bottom)
	if hy0 > y0 + 0.05:
		box(hx0, hx1, y0, hy0, d0, d1, sh, true, bottom)
	if hy1 < y1 - 0.05:
		box(hx0, hx1, hy1, y1, d0, d1, sh, top, true)
	box(hx0, hx1, hy0, hy1, d0 + hd, d1, sh, false, false)
	# the hole's inner sides in the recess colour (drawn over the pieces' coincident faces)
	_rect_box_d(hx0, hx1, hy0, hy1, d0, d0 + hd, hsh)


## A box whose WEST face (x0) has a hole d hd0..hd1, y hy0..hy1, hx deep.
func box_hole_w(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, hd0: float, hd1: float, hy0: float, hy1: float, hx: float, sh, hsh, top := false, bottom := true) -> void:
	box(x0, x1, y0, y1, d0, hd0, sh, top, bottom)
	box(x0, x1, y0, y1, hd1, d1, sh, top, bottom)
	if hy0 > y0 + 0.05:
		box(x0, x1, y0, hy0, hd0, hd1, sh, true, bottom)
	if hy1 < y1 - 0.05:
		box(x0, x1, hy1, y1, hd0, hd1, sh, top, true)
	box(x0 + hx, x1, hy0, hy1, hd0, hd1, sh, false, false)
	# the inner faces of the mouth, 1 cm inside, in the recess colour
	var e := 0.01
	var z0 := -hd0
	var z1 := -hd1
	var xa := x0
	var xb := x0 + hx
	b.quad(Vector3(xb - e, hy0, z0), Vector3(xb - e, hy0, z1), Vector3(xb - e, hy1, z1), Vector3(xb - e, hy1, z0), hsh, Kit.N_WEST)
	b.quad(Vector3(xa, hy0, z0 - e), Vector3(xb, hy0, z0 - e), Vector3(xb, hy1, z0 - e), Vector3(xa, hy1, z0 - e), hsh, Kit.N_NORTH)
	b.quad(Vector3(xa, hy0, z1 + e), Vector3(xb, hy0, z1 + e), Vector3(xb, hy1, z1 + e), Vector3(xa, hy1, z1 + e), hsh, Kit.N_SOUTH)
	b.quad(Vector3(xa, hy1 - e, z0), Vector3(xb, hy1 - e, z0), Vector3(xb, hy1 - e, z1), Vector3(xa, hy1 - e, z1), Plan.DEEP, Kit.N_DOWN)
	b.quad(Vector3(xa, hy0 + e, z0), Vector3(xb, hy0 + e, z0), Vector3(xb, hy0 + e, z1), Vector3(xa, hy0 + e, z1), Plan.DEEP, Kit.N_UP)


## The inside of a hole cut into a south face: its two sides, head and back, 1 cm inside.
func _rect_box_d(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh) -> void:
	var e := 0.01
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0 + e, ya, -d0), Vector3(x0 + e, ya, -d1), Vector3(x0 + e, yb, -d1), Vector3(x0 + e, yb, -d0), sh, Kit.N_EAST)
		b.quad(Vector3(x1 - e, ya, -d0), Vector3(x1 - e, ya, -d1), Vector3(x1 - e, yb, -d1), Vector3(x1 - e, yb, -d0), sh, Kit.N_WEST)
		b.quad(Vector3(x0, ya, -d1 + e), Vector3(x1, ya, -d1 + e), Vector3(x1, yb, -d1 + e), Vector3(x0, yb, -d1 + e), sh, Kit.N_SOUTH)
	b.quad(Vector3(x0, y1 - e, -d0), Vector3(x1, y1 - e, -d0), Vector3(x1, y1 - e, -d1), Vector3(x0, y1 - e, -d1), Plan.DEEP, Kit.N_DOWN)


## The inside of a slot cut into a NORTH face (the light well): sides and back, 1 cm inside.
func _rect_box_x(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh) -> void:
	var e := 0.01
	b.quad(Vector3(x0 + e, y0, -d0), Vector3(x0 + e, y0, -d1), Vector3(x0 + e, y1, -d1), Vector3(x0 + e, y1, -d0), sh, Kit.N_EAST)
	b.quad(Vector3(x1 - e, y0, -d0), Vector3(x1 - e, y0, -d1), Vector3(x1 - e, y1, -d1), Vector3(x1 - e, y1, -d0), sh, Kit.N_WEST)
	b.quad(Vector3(x0, y0, -d0 - e), Vector3(x1, y0, -d0 - e), Vector3(x1, y1, -d0 - e), Vector3(x0, y1, -d0 - e), sh, Kit.N_NORTH)


## A box on one face of the trunk: t0..t1 along the face, o0..o1 outward from the axis.
## face 0 north, 1 south, 2 east, 3 west.
func _face_box(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh) -> void:
	match face:
		0: box(t0, t1, y0, y1, o0, o1, sh)
		1: box(t0, t1, y0, y1, -o1, -o0, sh)
		2: box(o0, o1, y0, y1, t0, t1, sh)
		_: box(-o1, -o0, y0, y1, t0, t1, sh)


## The lighter strip on one vertical corner (sx, sd: which corner) of the rect x0..x1, d0..d1.
func _edges(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float, sx: float, sd: float) -> void:
	var cx := x1 if sx > 0.0 else x0
	var cd := d1 if sd > 0.0 else d0
	var xa := cx - sx * EDGE_W
	var xb := cx + sx * EDGE_O
	var da := cd - sd * EDGE_W
	var db := cd + sd * EDGE_O
	box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), Callable(self, "edge_col"))


## A closed prism over a plan outline (x, d), y0..y1, sides cut at `cuts`.
func prism(pts: PackedVector2Array, y0: float, y1: float, sh) -> void:
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= float(pts.size())
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	var m := pts.size()
	for i in m:
		var a: Vector2 = pts[i]
		var c2: Vector2 = pts[(i + 1) % m]
		var e := c2 - a
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot((a + c2) * 0.5 - cen) < 0.0:
			n2 = -n2
		var n3 := Vector3(n2.x, 0.0, -n2.y)
		for k in ys.size() - 1:
			var ya: float = ys[k]
			var yb: float = ys[k + 1]
			b.quad(Vector3(a.x, ya, -a.y), Vector3(c2.x, ya, -c2.y), Vector3(c2.x, yb, -c2.y), Vector3(a.x, yb, -a.y), sh, n3)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for p in pts:
		top.append(Vector3(p.x, y1, -p.y))
		bot.append(Vector3(p.x, y0, -p.y))
	b.poly(top, Plan.DEEP, Kit.N_UP)
	b.poly(bot, Plan.DEEP, Kit.N_DOWN)


## A closed frustum: the rect x0..x1, d0..d1 at y0, its top at y1 inset by ins = [west, east,
## south, north] (0 = a vertical side). An inset must stay below the piece's depth / width.
func frustum(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float, ins: Array, sh) -> void:
	var bl := [Vector3(x0, y0, -d0), Vector3(x1, y0, -d0), Vector3(x1, y0, -d1), Vector3(x0, y0, -d1)]
	var tx0: float = x0 + float(ins[0])
	var tx1: float = x1 - float(ins[1])
	var td0: float = d0 + float(ins[2])
	var td1: float = d1 - float(ins[3])
	var tl := [Vector3(tx0, y1, -td0), Vector3(tx1, y1, -td0), Vector3(tx1, y1, -td1), Vector3(tx0, y1, -td1)]
	for i in 4:
		var j := (i + 1) % 4
		var pa: Vector3 = bl[i]
		var pb: Vector3 = bl[j]
		var pc: Vector3 = tl[j]
		var pd: Vector3 = tl[i]
		var n := (pb - pa).cross(pd - pa).normalized()
		var outward: Vector3 = [Kit.N_SOUTH, Kit.N_EAST, Kit.N_NORTH, Kit.N_WEST][i]
		if n.dot(outward) < 0.0:
			n = -n
		b.quad(pa, pb, pc, pd, sh, n)
	b.quad(tl[0], tl[1], tl[2], tl[3], Plan.DEEP, Kit.N_UP)
	b.quad(bl[0], bl[1], bl[2], bl[3], Plan.DEEP, Kit.N_DOWN)


## A walkable floor x0..x1, d0..d1 at y, as an nx x nd grid so painted light falls on it.
func _floor(x0: float, x1: float, d0: float, d1: float, y: float, nx: int, nd: int) -> void:
	_grid(x0, x1, d0, d1, y, nx, nd, Callable(self, "terrace_col"), Kit.N_UP)


## A horizontal grid x0..x1, d0..d1 at y facing n (up or down), shaded by sh.
func _grid(x0: float, x1: float, d0: float, d1: float, y: float, nx: int, nd: int, sh, n: Vector3) -> void:
	for i in nx:
		for j in nd:
			var xa := lerpf(x0, x1, float(i) / nx)
			var xb := lerpf(x0, x1, float(i + 1) / nx)
			var da := lerpf(d0, d1, float(j) / nd)
			var db := lerpf(d0, d1, float(j + 1) / nd)
			b.quad(Vector3(xa, y, -da), Vector3(xb, y, -da), Vector3(xb, y, -db), Vector3(xa, y, -db), sh, n)


## The lift court in shadow: its two side walls and its back wall (beside the spine) in the
## recess colour, sheets 1 cm inside the court, L1 up to the cornice's top; the slot's
## jambs inside likewise.
func _court_shadow() -> void:
	var e := 0.01
	var sh := Callable(self, "deep_col")
	var y0 := Plan.layer_y(Plan.L1)
	var y1 := Plan.cornice_top()      # above it the mansard pieces' own faces close the court
	var xa := Plan.COURT_X0
	var xb := Plan.HALF_BASE
	var da := Plan.COURT_D.x
	var db := Plan.COURT_D.y
	var s: Array = Plan.lift_slot()
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(xa, ya, -da - e), Vector3(xb, ya, -da - e), Vector3(xb, yb, -da - e), Vector3(xa, yb, -da - e), sh, Kit.N_NORTH)
		b.quad(Vector3(xa, ya, -db + e), Vector3(xb, ya, -db + e), Vector3(xb, yb, -db + e), Vector3(xa, yb, -db + e), sh, Kit.N_SOUTH)
		for seg in [[da, Plan.SPINE_D.x], [Plan.SPINE_D.y, db]]:
			b.quad(Vector3(xa + e, ya, -seg[0]), Vector3(xa + e, ya, -seg[1]), Vector3(xa + e, yb, -seg[1]), Vector3(xa + e, yb, -seg[0]), sh, Kit.N_EAST)
	var y8 := Plan.slot_top()
	b.quad(Vector3(s[0], y0, -s[2] - e), Vector3(s[1], y0, -s[2] - e), Vector3(s[1], y8, -s[2] - e), Vector3(s[0], y8, -s[2] - e), sh, Kit.N_NORTH)
	b.quad(Vector3(s[0], y0, -s[3] + e), Vector3(s[1], y0, -s[3] + e), Vector3(s[1], y8, -s[3] + e), Vector3(s[0], y8, -s[3] + e), sh, Kit.N_SOUTH)


## The recessed stone between the oriels: the core's front in the recess colour, 1 cm proud.
func _core_shadow(x0: float, x1: float, y0: float, y1: float) -> void:
	var d := Plan.TOWER_CORE - 0.01
	var sh := Callable(self, "core_col")
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		b.quad(Vector3(x0, ys[i], -d), Vector3(x1, ys[i], -d), Vector3(x1, ys[i + 1], -d), Vector3(x0, ys[i + 1], -d), sh, Kit.N_SOUTH)


## A glowing rectangle on a south-looking plane at d: brighter at the bottom.
func _lit_quad_s(x0: float, x1: float, y0: float, y1: float, d: float, col: Color, k: float) -> void:
	var lo := col.lerp(Plan.LIT_HOT, 0.25 * k)
	var hi := col.darkened(0.35 * k)
	lo = Plan.DEEP.lerp(lo, clampf(0.35 + 0.65 * k, 0.0, 1.0))
	hi = Plan.DEEP.lerp(hi, clampf(0.35 + 0.65 * k, 0.0, 1.0))
	b.quad(Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), Vector3(x0, y1, -d), Callable(self, "_grad").bind(y0, y1, lo, hi), Kit.N_SOUTH)


## A glowing rectangle on an east-looking plane at x (d d0..d1, y y0..y1).
func _lit_quad_e(x: float, d0: float, d1: float, y0: float, y1: float, col: Color, k: float) -> void:
	var lo := Plan.DEEP.lerp(col.lerp(Plan.LIT_HOT, 0.25 * k), clampf(0.35 + 0.65 * k, 0.0, 1.0))
	var hi := Plan.DEEP.lerp(col.darkened(0.35 * k), clampf(0.35 + 0.65 * k, 0.0, 1.0))
	b.quad(Vector3(x, y0, -d0), Vector3(x, y0, -d1), Vector3(x, y1, -d1), Vector3(x, y1, -d0), Callable(self, "_grad").bind(y0, y1, lo, hi), Kit.N_EAST)


func _grad(p: Vector3, _n: Vector3, y0: float, y1: float, lo: Color, hi: Color) -> Color:
	return lo.lerp(hi, clampf((p.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0))


## A tall dark glass run on a south-looking plane: a faint gradient toward the teal with height.
func _glass_s(x0: float, x1: float, y0: float, y1: float, d: float) -> void:
	var lo := Plan.GLASS_DARK
	var hi := Plan.GLASS_DARK.lerp(Plan.TEAL, 0.28)
	b.quad(Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), Vector3(x0, y1, -d), Callable(self, "_grad").bind(y0, y1, lo, hi), Kit.N_SOUTH)


## A halo crossed in two planes (shows from the front and the side); sx / sy stretch it.
func _halo(pos: Vector3, radius: float, col: Color, inten: float, sx := 1.0, sy := 1.0) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, sx, sy)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius * sx)
	var up := Vector3(0, radius * sy, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)
