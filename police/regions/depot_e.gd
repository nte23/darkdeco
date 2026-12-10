extends RefCounted
## Scene "police", part "depot_e": THE HOLDING HOUSE, the east flank of the depot: the big lock-up,
## the quartermaster's stores and the armoury, a walled exercise yard on the roof.
## Plan: police/plan.gd (THE DEPOT block). Ownership: this file and police/actors/depot_e_people.gd.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).
##
## FORM (x = distance from the axis; this flank is all x > 0)
##   ROOT      x 90..210, ground .. L1: blind and plain (the ducts and outfall of _root_plant() on
##             the east face are switched off: on lots H1-H3 a viaduct of the open world landed on that wall).
##   LOCK-UP   x 90..210, L1 .. L3 (the plinth): blind stone, the cell slits in groups of five with
##             one hood and one sill slab per group, in long horizontal RANKS (south one, east two,
##             north one, canyon face one); two shadow joints (L1, L2).
##             SOUTH: THE INTAKE DOCK at L1, the flank's composition: a deep bay (BAY) cut into the
##             face, at its back the low wide lit GATE under a cantilevered HOOD slab, the apron
##             (the bay's floor) with the house railing and an opening at the face, two lamp
##             standards at the opening, a guard cabin, bollards, a bench, a prisoner wagon; the
##             name HOLDING in unlit block letters over the bay.
##             WEST (the canyon face): THE INTAKE, a deep recess with a heavy drop beam under the
##             lid, receiving the tower's prisoner bridge (continued from x 67.6 with the same
##             9 x 8 m section, broad collars, three dim slits a side as on the tower's stub).
##   LID       x 56..90, portal_y() .. L3: closes the side canyon; a heavy portal beam on its south
##             and north faces (the covered police street runs under it).
##   ARMOURY   x 56..126, d -28..40, L3 .. L4: THE VAULT. Blind slab walls, one shadow joint under
##             the roof, two high louvre panels and the loading dock with a hoist beam on the south
##             face (over the loading court on the L3 roof). Set to the north: it is not the repair
##             hall's long symmetric block. Its roof (L4) meets the wing's police door: THE TERRACE,
##             the house railing round its edges, a plant block with two stacks, a goods-lift head,
##             call box, bench, bollards.
##   STORES    x 126..172, d -44..44, L3 .. 204, roof pitched up toward the armoury (to 222): the
##             house steps DOWN toward its outer end.
##   YARD      x 178..210, d -42..42 on the plinth's roof (L3): the exercise yard inside 15 m blind
##             walls (flat tops), one watch box set into the outer wall, one small lamp at it.
##   L3 ROOF   the loading court (south, with a wagon), plant (north), the house railing on the
##             long south and north edges (one opening at the court).
## LIGHT (painted, tower/light.gd): the gate (bay floor, cheeks, hood soffit, wagon), the two lamps
##   at the apron opening, the guard cabin's pane, the bridge's slits (dim), one dim cell slit on the
##   south and one on the east, the watch box lamp. North face: nothing.

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")
const Props = preload("res://police/props.gd")

const SIDE := "e"

## ---- the lock-up's cell slits --------------------------------------------------------------
const SLIT_W := 1.2
const SLIT_PITCH := 3.2
const SLIT_N := 5
const SLIT_H := 22.0
const SLIT_DEEP := 3.0
## ranks: [face, group centres along the face, sill height above L1]
const RANKS := [
	["s", [102.0, 126.0, 150.0, 174.0, 198.0], 96.0],
	["e", [-36.0, -12.0, 12.0, 36.0], 24.0],
	["e", [-36.0, -12.0, 12.0, 36.0], 96.0],
	["n", [102.0, 126.0, 150.0, 174.0, 198.0], 96.0],
	["w", [-40.0, -24.0, 24.0, 40.0], 24.0]]
## the dim ones: [face, a of the slit, sill above L1]
const DIM_SLITS := [["s", 177.2, 96.0], ["e", -15.2, 24.0]]
const JOINT_YS := [0.0, 80.0]           ## shadow joints round the plinth, above L1

## ---- THE INTAKE DOCK (south face, L1) -----------------------------------------------------------
const BAY := [122.0, 178.0]             ## the bay cut into the face (x) ...
const BAY_H := 26.0
const BAY_DEEP := 16.0
const GATE := [132.0, 168.0]            ## the gate at the bay's back
const GATE_H := 10.0
const GATE_DEEP := 1.5
const HOOD := [128.0, 172.0]            ## the hood slab over the gate: x ...
const HOOD_Y := 12.5                    ## ... underside above L1, thickness, cantilever
const HOOD_T := 3.5
const HOOD_OUT := 8.0
const OPEN := [141.0, 159.0]            ## the opening in the apron's railing at the face
const PARAPET_T := 0.6
const LAMPS := [[139.6, -56.6], [160.4, -56.6]]   ## lamp standards (x, d) at the opening
const LAMP_Y := 4.6
const CABIN := [123.0, 127.4, -51.0, -47.4]       ## guard cabin [x0, x1, d0, d1]
const CABIN_H := 3.4
const BOLLARDS := [[142.6, -56.0], [157.4, -56.0], [133.5, -44.2], [166.5, -44.2]]
const WAGON := [157.0, -49.0, 180.0]    ## the prisoner wagon on the apron: x, d, yaw (nose south)
const LETTER_H := 10.0                  ## HOLDING over the bay
const LETTER_Y := 30.5

## ---- THE INTAKE (canyon face) and the bridge ----------------------------------------------------
const INTAKE := [-10.0, 10.0, 92.0, 113.0]   ## the recess: d0, d1, y0, y1
const INTAKE_DEEP := 8.0
const INTAKE_BEAM_X := 82.0                  ## the drop beam under the lid reaches out to here ...
const INTAKE_BEAM_HALF := 13.0               ## ... and is this wide (half, in d)
const BRIDGE_X0 := 67.6                      ## the tower's stub ends (with its end plate) here
const BRIDGE_SLITS := [72.0, 75.0, 81.6, 84.6]
const COLLARS := [[67.6, 69.2, 1.0], [77.6, 78.8, 0.5], [88.4, 90.0, 1.0]]   ## [x0, x1, how proud]

## ---- the upper house ------------------------------------------------------------------------
const AR := [56.0, 126.0, -28.0, 40.0]       ## THE ARMOURY: x0, x1, d0, d1 (L3 .. L4)
const AR_JOINT := 12.0                       ## its shadow joint, below the roof
const AR_DOCK := [98.0, 114.0, 10.0, 4.0]    ## loading dock: x0, x1, height, depth
const AR_LOUVRES := [[66.0, 82.0], [100.0, 116.0]]
const AR_LOUVRE_Y := [62.0, 80.0]            ## above L3
const HOIST_X := 106.0
const HOIST_OUT := 12.0
const ST := [126.0, 172.0, -44.0, 44.0]      ## THE STORES: x0, x1, d0, d1
const ST_EAVE := 60.0                        ## above L3 (the outer end) ...
const ST_RIDGE := 78.0                       ## ... and against the armoury
const YD := [178.0, 210.0, -42.0, 42.0]      ## THE YARD: x0, x1, d0, d1 (walls inside)
const YD_T := 2.0
const YD_H := 15.0
const WB := [205.0, 211.5, -3.5, 3.5, 3.0, 19.0]   ## the watch box: x0, x1, d0, d1, y0, y1 above L3
## the terrace on the armoury's roof (L4)
const PLANT := [77.0, 122.0, -14.0, 32.0, 12.0]     ## plant block: x0, x1, d0, d1, height
const STACKS := [[96.0, 24.0, 2.5, 34.0], [108.0, 24.0, 2.5, 30.0]]   ## [x, d, half, height above L4]
const LIFT := [61.0, 72.0, 26.0, 36.0, 6.0]         ## goods-lift head
const CALLBOX := Vector2(59.6, -15.0)
const T_BOLLARDS := [[58.8, -8.2], [58.8, 8.2], [62.8, -8.2], [62.8, 8.2]]
## the L3 roof
const COURT_OPEN := [94.0, 120.0]            ## the opening in the court's railing (x)
const WAGON2 := [104.0, -46.0, 270.0]        ## the second wagon in the court
const N_PLANT := [70.0, 118.0, 46.0, 55.0, 7.0]

## the house railing (police_detail_pass.md)
const PARAPET_H := 1.1
const RAIL_LIFT := 0.4
const RAIL_T := 0.25
const RAIL_W := 0.35
const RAIL_GAP := 4.0

## Figures for police/actors/depot_e_people.gd: [x, y (absolute), d, yaw (rad), light x, y, d]
const FIGURES := [
	[145.2, 0.0, -47.5, 2.6, 150.0, 4.0, -41.0],
	[143.4, 0.0, -49.2, -0.4, 150.0, 4.0, -41.0],
	[139.0, 0.0, -53.8, 0.9, 139.6, 4.6, -56.6],
	[60.4, 244.0, -2.6, 1.9, 51.5, 247.0, 0.0]]

enum {K_WALL, K_PIER, K_DEEP, K_GLASS, K_EDGE, K_DUCT, K_RAIL, K_LETTER}

var b
var k
var srcs: Array = []
var cuts: Array = []
var duct_n := Vector3.ZERO


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	k = PKit.new(b)
	if not Plan.flank_on(SIDE):
		return
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	_sources()
	_plinth()
	_slits()
	_dock()
	_letters()
	_lid()
	_intake()
	_armoury()
	_stores()
	_yard()
	_l3_roof()
	_terrace()
	# _root_plant() is not built: in the open world (front west, rows 1-3 east of the grid) this
	# flank's outer end stands on the main canyon line; on lots H1-H3 (until 2026-12-09) a city
	# viaduct landed on it, so the end wall stays one plain closed face at x = DEPOT_X1 from the
	# ground up to L1.


# ---------------------------------------------------------------------------------------------
# light sources (all defined before any geometry: colours are computed when a face is emitted)

func _sources() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.DEPOT_HALF_D
	var ns := Plan.side_n("s")
	var gc: float = (GATE[0] + GATE[1]) * 0.5
	var gw: float = (GATE[1] - GATE[0]) * 0.5
	var ob := h - BAY_DEEP                    # the bay's back wall (o)
	# the gate: its glowing back, and the glow leaving its mouth
	srcs.append(Light.area(_W(gc, y1 + GATE_H * 0.5, -(ob - GATE_DEEP + 0.1)), ns, Vector3(gw, 0, 0), Vector3(0, GATE_H * 0.5, 0), 1.5, 8.0))
	srcs.append(Light.area(_W(gc, y1 + GATE_H * 0.45, -ob), ns, Vector3(gw, 0, 0), Vector3(0, GATE_H * 0.45, 0), 0.8, 7.0, Vector2(0.6, 0.3), 0.35))
	# the two lamp standards at the apron's opening
	for lp in LAMPS:
		srcs.append(Light.area(_W(lp[0], y1 + LAMP_Y, lp[1]), Vector3(0, -1, 0), Vector3(0.35, 0, 0), Vector3(0, 0, 0.35), 0.8, 2.4, Vector2.ZERO, 0.15))
	# the bridge's slits (dim), both sides
	var by := Plan.lab_y() + 20.0
	for sd in [-1.0, 1.0]:
		for x in BRIDGE_SLITS:
			srcs.append(Light.area(_W(x, by + 4.0, sd * Plan.PBRIDGE_W * 0.5), Vector3(0, 0, -sd), Vector3(0.45, 0, 0), Vector3(0, 2.5, 0), 0.4, 1.6))
	# the dim cell slits
	for dl in DIM_SLITS:
		var side: String = dl[0]
		srcs.append(Light.area(_p(side, _face_o(side) - SLIT_DEEP + 0.1, dl[1], y1 + float(dl[2]) + SLIT_H * 0.5), Plan.side_n(side), _t(side) * 0.15, Vector3(0, SLIT_H * 0.5, 0), 0.5, 1.4, Vector2(1.0, 1.0)))
	# the watch box lamp (on its yard side, shining down)
	var y3 := Plan.podium_y()
	srcs.append(Light.area(_W(WB[0] - 0.75, y3 + 11.0, 0.0), Vector3(0, -1, 0), Vector3(0.3, 0, 0), Vector3(0, 0, 0.3), 0.8, 3.0, Vector2.ZERO, 0.2))


## The face plane (o) of the plinth's faces.
func _face_o(side: String) -> float:
	match side:
		"e":
			return Plan.DEPOT_X1
		"w":
			return -Plan.DEPOT_X0
	return Plan.DEPOT_HALF_D


# ---------------------------------------------------------------------------------------------
# THE LOCK-UP: root + plinth, one closed block with holes (slits, bay, intake)

func _slit_list() -> Array:
	var out: Array = []
	for r in RANKS:
		for gc in r[1]:
			for i in SLIT_N:
				var a: float = float(gc) + (float(i) - (SLIT_N - 1) * 0.5) * SLIT_PITCH
				out.append([r[0], a, Plan.custody_y() + float(r[2])])
	return out


func _plinth() -> void:
	var g := Plan.ground_y()
	var y1 := Plan.custody_y()
	var y3 := Plan.podium_y()
	var yp := Plan.portal_y()
	var x0 := Plan.DEPOT_X0
	var x1 := Plan.DEPOT_X1
	var h := Plan.DEPOT_HALF_D
	var holes := {"s": [], "n": [], "e": [], "w": []}
	for sl in _slit_list():
		var a: float = sl[1]
		var y0: float = sl[2]
		(holes[sl[0]] as Array).append([a - SLIT_W * 0.5, a + SLIT_W * 0.5, y0, y0 + SLIT_H])
	(holes["s"] as Array).append([BAY[0], BAY[1], y1, y1 + BAY_H])
	(holes["w"] as Array).append([INTAKE[0], INTAKE[1], INTAKE[2], INTAKE[3]])
	_wall("s", h, x0, x1, g, y3, holes["s"])
	_wall("n", h, x0, x1, g, y3, holes["n"])
	_wall("e", x1, -h, h, g, y3, holes["e"])
	_wall("w", -x0, -h, h, g, yp, holes["w"])       # above the portal's head the lid stands against it
	_grid(_W(x0, y3, -h), _W(x1, y3, -h), _W(x1, y3, h), _W(x0, y3, h), Kit.N_UP, K_DEEP)
	_grid(_W(x0, g, -h), _W(x1, g, -h), _W(x1, g, h), _W(x0, g, h), Kit.N_DOWN, K_DEEP)
	# the lighter corner strips (the inner ones stop under the lid)
	for c in [[x0, -1.0, yp], [x1, 1.0, y3]]:
		for sd in [-1.0, 1.0]:
			_corner(c[0], c[1], sd * h, sd, g, c[2])
	# the shadow joints at L1 and L2 (not across the bay)
	for jy0 in JOINT_YS:
		var jy: float = y1 + float(jy0)
		for side in ["s", "n", "e", "w"]:
			var o := _face_o(side)
			var a0 := x0 if side == "s" or side == "n" else -h
			var a1 := x1 if side == "s" or side == "n" else h
			if side == "s" and absf(jy - y1) < 0.5:
				_vrect(side, o + 0.02, a0, BAY[0], jy - 0.15, jy + 0.15, K_DEEP)
				_vrect(side, o + 0.02, BAY[1], a1, jy - 0.15, jy + 0.15, K_DEEP)
			else:
				_vrect(side, o + 0.02, a0, a1, jy - 0.15, jy + 0.15, K_DEEP)


## A lighter edge strip on a vertical corner at (cx, cd); sx, sd = the outward signs there.
func _corner(cx: float, sx: float, cd: float, sd: float, y0: float, y1: float) -> void:
	var xa: float = cx - sx * PKit.EDGE_W
	var xb: float = cx + sx * PKit.EDGE_O
	var da: float = cd - sd * PKit.EDGE_W
	var db: float = cd + sd * PKit.EDGE_O
	_box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), K_EDGE)


## The cell slits: dark glass in deep recesses, a hood and a sill slab per group, two dim slits.
func _slits() -> void:
	for sl in _slit_list():
		var side: String = sl[0]
		var a: float = sl[1]
		var y0: float = sl[2]
		var o := _face_o(side)
		_recess(side, o, a - SLIT_W * 0.5, a + SLIT_W * 0.5, y0, y0 + SLIT_H, SLIT_DEEP, K_GLASS)
		for dl in DIM_SLITS:
			if dl[0] == side and absf(float(dl[1]) - a) < 0.01 and absf(Plan.custody_y() + float(dl[2]) - y0) < 0.01:
				var c := _p(side, o - SLIT_DEEP + 0.06, a, y0 + 3.0)
				var t := _t(side)
				var n := Plan.side_n(side)
				var pa := c - t * 0.15
				var pb := c + t * 0.15
				if (pb - pa).cross(Vector3.UP).dot(n) < 0.0:
					var tmp := pa
					pa = pb
					pb = tmp
				_lit_pane(pa, pb, SLIT_H - 6.0, n, {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.3, "top_dim": 0.4, "mullion": 0.2, "fog": 0.0})
	var gh: float = (SLIT_N - 1) * 0.5 * SLIT_PITCH + SLIT_W * 0.5
	for r in RANKS:
		var side: String = r[0]
		var o := _face_o(side)
		var y0: float = Plan.custody_y() + float(r[2])
		for gc in r[1]:
			var c: float = gc
			_fb(side, c - gh - 1.6, c + gh + 1.6, y0 + SLIT_H + 0.8, y0 + SLIT_H + 2.4, o, o + 1.6, K_WALL)
			_fb(side, c - gh - 1.2, c + gh + 1.2, y0 - 2.0, y0 - 0.8, o, o + 1.2, K_WALL)


# ---------------------------------------------------------------------------------------------
# THE INTAKE DOCK: bay, gate, hood, apron railing, lamps, cabin, bollards, bench, crates, wagon

func _dock() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.DEPOT_HALF_D
	var ob := h - BAY_DEEP
	var ns := Plan.side_n("s")
	# the bay, with the gate's opening in its back wall
	_recess("s", h, BAY[0], BAY[1], y1, y1 + BAY_H, BAY_DEEP, K_DEEP, 0.0, true, [[GATE[0], GATE[1], y1, y1 + GATE_H]])
	# the gate: a shallow reveal, the lit glass at its back
	_recess("s", ob, GATE[0], GATE[1], y1, y1 + GATE_H, GATE_DEEP, K_DEEP)
	var dg := -(ob - GATE_DEEP + 0.06)
	_lit_pane(_W(GATE[0], y1, dg), _W(GATE[1], y1, dg), GATE_H, ns,
		{"color": Plan.LIT, "cols": 4, "rows": 1, "bar": 0.006, "intensity": 1.05, "bottom_boost": 0.45, "top_dim": 0.25, "mullion": 0.35, "fog": 0.0})
	# the hood slab, cantilevered from the back wall over the gate, and its stepped bracket ends
	_box(HOOD[0], HOOD[1], y1 + HOOD_Y, y1 + HOOD_Y + HOOD_T, -(ob + HOOD_OUT), -ob, K_WALL)
	for xe in [[HOOD[0], HOOD[0] + 1.6], [HOOD[1] - 1.6, HOOD[1]]]:
		_box(xe[0], xe[1], y1 + HOOD_Y + HOOD_T, y1 + HOOD_Y + HOOD_T + 2.0, -(ob + 3.0), -ob, K_WALL)
	# the apron's parapet at the face, with the opening; the house rail on it; post blocks
	var dp := -h
	var pt := y1 + PARAPET_H
	for seg in [[BAY[0], OPEN[0]], [OPEN[1], BAY[1]]]:
		_box(seg[0], seg[1], y1, pt, dp, dp + PARAPET_T, K_WALL)
		_rail([Vector2(seg[0], dp + PARAPET_T * 0.5), Vector2(seg[1], dp + PARAPET_T * 0.5)], pt)
	for xo in [[OPEN[0] - 0.7, OPEN[0]], [OPEN[1], OPEN[1] + 0.7]]:
		_box(xo[0], xo[1], y1, pt + RAIL_LIFT + RAIL_T + 0.15, dp, dp + 0.7, K_PIER)
	# the lamp standards at the opening
	for lp in LAMPS:
		var lx: float = lp[0]
		var ld: float = lp[1]
		_box(lx - 0.25, lx + 0.25, y1, y1 + LAMP_Y, ld - 0.25, ld + 0.25, K_PIER)
		_box(lx - 0.3, lx + 0.3, y1 + LAMP_Y, y1 + LAMP_Y + 0.7, ld - 0.3, ld + 0.3, K_DEEP)
		_lamp(lx - 0.33, lx + 0.33, y1 + LAMP_Y, y1 + LAMP_Y + 0.7, ld - 0.33, ld + 0.33, 1.4)
		_box(lx - 0.45, lx + 0.45, y1 + LAMP_Y + 0.7, y1 + LAMP_Y + 1.0, ld - 0.45, ld + 0.45, K_PIER)
	# the guard cabin against the west cheek: a blunt box, a dark glass slot toward the gate, one
	# small lit pane toward the opening
	var cx0: float = CABIN[0]
	var cx1: float = CABIN[1]
	var cd0: float = CABIN[2]
	var cd1: float = CABIN[3]
	_box(cx0, cx1, y1, y1 + CABIN_H, cd0, cd1, K_WALL)
	_box(cx0 - 0.3, cx1 + 0.35, y1 + CABIN_H, y1 + CABIN_H + 0.45, cd0 - 0.35, cd1 + 0.3, K_PIER)
	_grid(_W(cx1 + 0.03, y1 + 1.9, cd0 + 0.4), _W(cx1 + 0.03, y1 + 1.9, cd1 - 0.4), _W(cx1 + 0.03, y1 + 2.6, cd1 - 0.4), _W(cx1 + 0.03, y1 + 2.6, cd0 + 0.4), Kit.N_EAST, K_GLASS)
	_lit_pane(_W(cx0 + 1.0, y1 + 1.3, cd0 - 0.03), _W(cx0 + 2.4, y1 + 1.3, cd0 - 0.03), 0.9, ns,
		{"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.55, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.2, "fog": 0.0})
	# crates by the cabin
	for cr in [[123.4, 124.7, -45.8, -44.5, 0.0, 1.3], [124.9, 126.2, -45.8, -44.5, 0.0, 1.3], [124.0, 125.3, -45.6, -44.4, 1.3, 2.5]]:
		_box(cr[0], cr[1], y1 + float(cr[4]), y1 + float(cr[5]), cr[2], cr[3], K_PIER)
	# bollards
	for bo in BOLLARDS:
		var bx: float = bo[0]
		var bd: float = bo[1]
		_box(bx - 0.35, bx + 0.35, y1, y1 + 1.0, bd - 0.35, bd + 0.35, K_PIER)
		_box(bx - 0.42, bx + 0.42, y1 + 1.0, y1 + 1.18, bd - 0.42, bd + 0.42, K_WALL)
	# a bench against the east cheek
	_box(176.0, 176.9, y1, y1 + 0.45, -53.4, -53.0, K_WALL)
	_box(176.0, 176.9, y1, y1 + 0.45, -49.4, -49.0, K_WALL)
	_box(175.8, 177.4, y1 + 0.45, y1 + 0.65, -54.0, -48.4, K_PIER)
	_box(177.2, 177.6, y1 + 0.65, y1 + 1.4, -54.0, -48.4, K_WALL)
	# the prisoner wagon, nose toward the opening
	_wagon(WAGON[0], y1, WAGON[1], WAGON[2])


## HOLDING in unlit block letters over the bay (relief a step lighter than the stone).
func _letters() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.DEPOT_HALF_D
	var cx: float = (BAY[0] + BAY[1]) * 0.5
	Letters.emit(b, "HOLDING", _W(cx, y1 + LETTER_Y, -h), Plan.side_n("s"), LETTER_H, Callable(self, "_col").bind(K_LETTER), {"depth": 0.6})


# ---------------------------------------------------------------------------------------------
# THE LID over the side canyon, and its portal beams

func _lid() -> void:
	var yp := Plan.portal_y()
	var y3 := Plan.podium_y()
	var xa := Plan.HALF_LAB
	var xb := Plan.DEPOT_X0
	var h := Plan.DEPOT_HALF_D
	_box(xa, xb, yp, y3, -h, h, K_WALL)
	for sd in [-1.0, 1.0]:
		var da: float = sd * h
		var db: float = sd * (h + 2.0)
		_box(Plan.HALF_CUSTODY, xb, yp - 3.0, yp + 7.0, minf(da, db), maxf(da, db), K_PIER)
		# one shadow joint on the lid's face above the beam
		var side := "s" if sd < 0.0 else "n"
		_vrect(side, h + 0.02, xa, xb, yp + 15.0 - 0.15, yp + 15.0 + 0.15, K_DEEP)


# ---------------------------------------------------------------------------------------------
# THE INTAKE on the canyon face, and the prisoner bridge from the tower's stub

func _intake() -> void:
	var x0 := Plan.DEPOT_X0
	var yp := Plan.portal_y()
	_recess("w", -x0, INTAKE[0], INTAKE[1], INTAKE[2], INTAKE[3], INTAKE_DEEP, K_DEEP)
	# the heavy drop beam under the lid, over the recess
	_box(INTAKE_BEAM_X, x0, INTAKE[3], yp, -INTAKE_BEAM_HALF, INTAKE_BEAM_HALF, K_WALL)
	# the bridge: the tower stub's section, from its end plate into the recess's back
	var by0 := Plan.lab_y() + 20.0
	var by1 := by0 + Plan.PBRIDGE_H
	var bw := Plan.PBRIDGE_W * 0.5
	_box(BRIDGE_X0, x0 + INTAKE_DEEP, by0, by1, -bw, bw, K_WALL)
	for cl in COLLARS:
		var pr: float = cl[2]
		_box(cl[0], cl[1], by0 - pr, by1 + pr, -bw - pr, bw + pr, K_PIER)
	# the stepped bracket under the bridge where it enters the face
	_box(x0 - 4.0, x0, by0 - 4.0, by0, -bw - 0.5, bw + 0.5, K_WALL)
	_box(x0 - 2.0, x0, by0 - 10.0, by0 - 4.0, -bw - 0.5, bw + 0.5, K_WALL)
	# the slits in its sides
	for sd in [-1.0, 1.0]:
		var n := Vector3(0, 0, -sd)
		for x in BRIDGE_SLITS:
			var d: float = sd * (bw + 0.04)
			var xa: float = x - 0.45
			var xb: float = x + 0.45
			var pa := _W(xa if sd > 0 else xb, by0 + 1.5, d)
			var pb := _W(xb if sd > 0 else xa, by0 + 1.5, d)
			_lit_pane(pa, pb, 5.0, n, {"color": Plan.LIT, "cols": 1, "rows": 2, "bar": 0.03, "intensity": 0.45, "bottom_boost": 0.2, "top_dim": 0.2, "mullion": 0.3, "fog": 0.0})


# ---------------------------------------------------------------------------------------------
# THE ARMOURY (the vault), L3 .. L4

func _armoury() -> void:
	var y3 := Plan.podium_y()
	var y4 := Plan.depot_y()
	var x0: float = AR[0]
	var x1: float = AR[1]
	var d0: float = AR[2]
	var d1: float = AR[3]
	var south: Array = [[AR_DOCK[0], AR_DOCK[1], y3, y3 + float(AR_DOCK[2])]]
	for lv in AR_LOUVRES:
		south.append([lv[0], lv[1], y3 + float(AR_LOUVRE_Y[0]), y3 + float(AR_LOUVRE_Y[1])])
	_wall("s", -d0, x0, x1, y3, y4, south)
	_wall("n", d1, x0, x1, y3, y4, [])
	_wall("e", x1, d0, d1, y3, y4, [])
	_wall("w", -x0, d0, d1, y3, y4, [])
	_grid(_W(x0, y4, d0), _W(x1, y4, d0), _W(x1, y4, d1), _W(x0, y4, d1), Kit.N_UP, K_DEEP)
	_grid(_W(x0, y3, d0), _W(x1, y3, d0), _W(x1, y3, d1), _W(x0, y3, d1), Kit.N_DOWN, K_DEEP)
	# corner strips: the outer two full, the two at the tower only on their own faces
	_corner(x1, 1.0, d0, -1.0, y3, y4)
	_corner(x1, 1.0, d1, 1.0, y3, y4)
	for cd in [[d0, -1.0], [d1, 1.0]]:
		_box(x0, x0 + PKit.EDGE_W, y3, y4, minf(cd[0], cd[0] + cd[1] * PKit.EDGE_O), maxf(cd[0], cd[0] + cd[1] * PKit.EDGE_O), K_EDGE)
	# the one shadow joint, below the roof, on every open face
	var jy := y4 - AR_JOINT
	_vrect("s", -d0 + 0.02, x0, x1, jy - 0.15, jy + 0.15, K_DEEP)
	_vrect("n", d1 + 0.02, x0, x1, jy - 0.15, jy + 0.15, K_DEEP)
	_vrect("e", x1 + 0.02, d0, d1, jy - 0.15, jy + 0.15, K_DEEP)
	var ww := Plan.WING_HALF_W
	_vrect("w", -x0 + 0.02, d0, -ww, jy - 0.15, jy + 0.15, K_DEEP)
	_vrect("w", -x0 + 0.02, ww, d1, jy - 0.15, jy + 0.15, K_DEEP)
	# the loading dock: a dark mouth, a hoist beam over the court with its block, a bracket
	var o := -d0
	_recess("s", o, AR_DOCK[0], AR_DOCK[1], y3, y3 + float(AR_DOCK[2]), AR_DOCK[3], K_DEEP)
	_box(AR_DOCK[0] - 1.5, AR_DOCK[1] + 1.5, y3 + float(AR_DOCK[2]), y3 + float(AR_DOCK[2]) + 2.0, d0 - 2.5, d0, K_WALL)
	var hy := y3 + float(AR_DOCK[2]) + 6.0
	_box(HOIST_X - 2.0, HOIST_X + 2.0, hy - 2.5, hy + 4.0, d0 - 1.5, d0, K_WALL)
	_box(HOIST_X - 1.0, HOIST_X + 1.0, hy, hy + 2.4, d0 - HOIST_OUT, d0 - 1.5, K_PIER)
	_box(HOIST_X - 1.4, HOIST_X + 1.4, hy - 3.0, hy, d0 - HOIST_OUT + 0.6, d0 - HOIST_OUT + 3.0, K_WALL)
	_box(HOIST_X - 0.9, HOIST_X + 0.9, hy + 2.4, hy + 2.9, d0 - HOIST_OUT, d0 - HOIST_OUT + 1.8, K_PIER)
	# the louvre panels, high on the face
	for lv in AR_LOUVRES:
		_louvre("s", o, lv[0], lv[1], y3 + float(AR_LOUVRE_Y[0]), y3 + float(AR_LOUVRE_Y[1]))
	# the slot plug: the wing's slot from L3 up to the police door's ledge (the body's)
	var hs := Plan.SLOT_W * 0.5
	_box(Plan.WING_OUT - Plan.SLOT_DEPTH, Plan.WING_OUT, y3, y4 - 1.4, -hs, hs, K_WALL)


# ---------------------------------------------------------------------------------------------
# THE STORES: lower, wider, the roof pitched up toward the armoury

func _stores() -> void:
	var y3 := Plan.podium_y()
	var x0: float = ST[0]
	var x1: float = ST[1]
	var d0: float = ST[2]
	var d1: float = ST[3]
	var ye := y3 + ST_EAVE
	var yr := y3 + ST_RIDGE
	_wall("s", -d0, x0, x1, y3, ye, [])
	_wall("n", d1, x0, x1, y3, ye, [])
	_wall("e", x1, d0, d1, y3, ye, [])
	_wall("w", -x0, d0, d1, y3, yr, [])
	var sh := Callable(self, "_col").bind(K_WALL)
	b.poly(PackedVector3Array([_W(x0, ye, d0), _W(x1, ye, d0), _W(x0, yr, d0)]), sh, Kit.N_SOUTH)
	b.poly(PackedVector3Array([_W(x0, ye, d1), _W(x1, ye, d1), _W(x0, yr, d1)]), sh, Kit.N_NORTH)
	var top_n := Vector3(yr - ye, x1 - x0, 0).normalized()
	_grid(_W(x0, yr, d0), _W(x1, ye, d0), _W(x1, ye, d1), _W(x0, yr, d1), top_n, K_DEEP)
	_grid(_W(x0, y3, d0), _W(x1, y3, d0), _W(x1, y3, d1), _W(x0, y3, d1), Kit.N_DOWN, K_DEEP)
	_corner(x1, 1.0, d0, -1.0, y3, ye)
	_corner(x1, 1.0, d1, 1.0, y3, ye)
	# the roof's verge: a heavy flat coping along the slope's lower edge
	_box(x1 - 1.2, x1 + 0.6, ye - 1.6, ye + 0.6, d0 - 0.6, d1 + 0.6, K_PIER)


# ---------------------------------------------------------------------------------------------
# THE YARD: four blind walls on the plinth's roof, the watch box set into the outer one

func _yard() -> void:
	var y3 := Plan.podium_y()
	var yt := y3 + YD_H
	var x0: float = YD[0]
	var x1: float = YD[1]
	var d0: float = YD[2]
	var d1: float = YD[3]
	_box(x0, x1, y3, yt, d0, d0 + YD_T, K_WALL)
	_box(x0, x1, y3, yt, d1 - YD_T, d1, K_WALL)
	_box(x0, x0 + YD_T, y3, yt, d0 + YD_T, d1 - YD_T, K_WALL)
	_box(x1 - YD_T, x1, y3, yt, d0 + YD_T, d1 - YD_T, K_WALL)
	_corner(x1, 1.0, d0, -1.0, y3, yt)
	_corner(x1, 1.0, d1, 1.0, y3, yt)
	_corner(x0, -1.0, d0, -1.0, y3, yt)
	_corner(x0, -1.0, d1, 1.0, y3, yt)
	# the watch box: a blunt block in the outer wall, a dark glass slot each way, a flat cap
	var wx0: float = WB[0]
	var wx1: float = WB[1]
	var wd0: float = WB[2]
	var wd1: float = WB[3]
	var wy0: float = y3 + float(WB[4])
	var wy1: float = y3 + float(WB[5])
	_box(wx0, wx1, wy0, wy1, wd0, wd1, K_PIER)
	_box(wx0 - 0.4, wx1 + 0.4, wy1, wy1 + 0.8, wd0 - 0.4, wd1 + 0.4, K_WALL)
	var gy0 := wy1 - 5.0
	var gy1 := wy1 - 2.6
	_grid(_W(wx0 - 0.03, gy0, wd0 + 0.6), _W(wx0 - 0.03, gy0, wd1 - 0.6), _W(wx0 - 0.03, gy1, wd1 - 0.6), _W(wx0 - 0.03, gy1, wd0 + 0.6), Kit.N_WEST, K_GLASS)
	_grid(_W(wx1 + 0.03, gy0, wd0 + 0.6), _W(wx1 + 0.03, gy0, wd1 - 0.6), _W(wx1 + 0.03, gy1, wd1 - 0.6), _W(wx1 + 0.03, gy1, wd0 + 0.6), Kit.N_EAST, K_GLASS)
	# the small lamp on its yard side: a bracket and a lit block
	var ly := y3 + 11.0
	_box(wx0 - 0.6, wx0, ly + 0.7, ly + 1.0, -0.35, 0.35, K_PIER)
	_lamp(wx0 - 1.08, wx0 - 0.42, ly, ly + 0.7, -0.33, 0.33, 1.4)


# ---------------------------------------------------------------------------------------------
# THE L3 ROOF: parapets and the house rail on the long edges, the loading court, plant

func _l3_roof() -> void:
	var y3 := Plan.podium_y()
	var h := Plan.DEPOT_HALF_D
	var xa := Plan.HALF_LAB
	var xe := Plan.DEPOT_X1
	var pt := y3 + PARAPET_H
	var pc := h - PARAPET_T * 0.5
	var xc := xe - PARAPET_T * 0.5
	# south: two runs either side of the court's opening, the east one turning to the yard wall
	_box(xa, COURT_OPEN[0], y3, pt, -h, -h + PARAPET_T, K_WALL)
	_box(COURT_OPEN[1], xe, y3, pt, -h, -h + PARAPET_T, K_WALL)
	_box(xe - PARAPET_T, xe, y3, pt, -h + PARAPET_T, YD[2], K_WALL)
	_rail([Vector2(xa + 0.3, -pc), Vector2(COURT_OPEN[0], -pc)], pt)
	_rail([Vector2(COURT_OPEN[1], -pc), Vector2(xc, -pc), Vector2(xc, YD[2])], pt)
	for xo in [[COURT_OPEN[0] - 0.7, COURT_OPEN[0]], [COURT_OPEN[1], COURT_OPEN[1] + 0.7]]:
		_box(xo[0], xo[1], y3, pt + RAIL_LIFT + RAIL_T + 0.15, -h, -h + 0.7, K_PIER)
	# north: one run, turning to the yard wall
	_box(xa, xe, y3, pt, h - PARAPET_T, h, K_WALL)
	_box(xe - PARAPET_T, xe, y3, pt, YD[3], h - PARAPET_T, K_WALL)
	_rail([Vector2(xa + 0.3, pc), Vector2(xc, pc), Vector2(xc, YD[3])], pt)
	# the loading court: the second wagon, crates by the dock, bollards at the opening
	_wagon(WAGON2[0], y3, WAGON2[1], WAGON2[2])
	for cr in [[115.6, 117.0, -31.6, -30.2, 0.0, 1.4], [117.2, 118.6, -31.6, -30.2, 0.0, 1.4], [116.2, 117.6, -31.4, -30.0, 1.4, 2.8], [115.6, 117.0, -33.6, -32.2, 0.0, 1.4]]:
		_box(cr[0], cr[1], y3 + float(cr[4]), y3 + float(cr[5]), cr[2], cr[3], K_PIER)
	for bx in [COURT_OPEN[0] + 1.6, COURT_OPEN[1] - 1.6]:
		_box(bx - 0.35, bx + 0.35, y3, y3 + 1.0, -h + 1.6, -h + 2.3, K_PIER)
		_box(bx - 0.42, bx + 0.42, y3 + 1.0, y3 + 1.18, -h + 1.53, -h + 2.37, K_WALL)
	# plant on the north strip: a long blind housing with three square vent heads
	var nx0: float = N_PLANT[0]
	var nx1: float = N_PLANT[1]
	var nd0: float = N_PLANT[2]
	var nd1: float = N_PLANT[3]
	var ny := y3 + float(N_PLANT[4])
	_box(nx0, nx1, y3, ny, nd0, nd1, K_WALL)
	_box(nx0 - 0.4, nx1 + 0.4, ny, ny + 0.6, nd0 - 0.4, nd1 + 0.4, K_PIER)
	for vx in [80.0, 94.0, 108.0]:
		_box(vx - 2.0, vx + 2.0, ny + 0.6, ny + 5.0, 48.5, 52.5, K_PIER)
		_box(vx - 2.5, vx + 2.5, ny + 5.0, ny + 5.8, 48.0, 53.0, K_WALL)
	# two vent cowls on the south strip in front of the stores
	for cw in [[140.0, -51.0], [160.0, -51.0]]:
		_box(cw[0] - 1.4, cw[0] + 1.4, y3, y3 + 4.0, cw[1] - 1.4, cw[1] + 1.4, K_PIER)
		_box(cw[0] - 1.8, cw[0] + 1.8, y3 + 4.0, y3 + 4.7, cw[1] - 1.8, cw[1] + 1.8, K_WALL)


# ---------------------------------------------------------------------------------------------
# THE TERRACE on the armoury's roof (L4), in front of the wing's police door

func _terrace() -> void:
	var y4 := Plan.depot_y()
	var x0: float = AR[0]
	var x1: float = AR[1]
	var d0: float = AR[2]
	var d1: float = AR[3]
	var ww := Plan.WING_HALF_W
	var pt := y4 + PARAPET_H
	var hp := PARAPET_T * 0.5
	# the parapet round the open edges (the wing's end face closes the middle of the west edge)
	_box(x0, x0 + PARAPET_T, y4, pt, d0, -ww, K_WALL)
	_box(x0 + PARAPET_T, x1, y4, pt, d0, d0 + PARAPET_T, K_WALL)
	_box(x1 - PARAPET_T, x1, y4, pt, d0 + PARAPET_T, d1 - PARAPET_T, K_WALL)
	_box(x0 + PARAPET_T, x1, y4, pt, d1 - PARAPET_T, d1, K_WALL)
	_box(x0, x0 + PARAPET_T, y4, pt, ww, d1, K_WALL)
	_rail([Vector2(x0 + hp, -ww), Vector2(x0 + hp, d0 + hp), Vector2(x1 - hp, d0 + hp), Vector2(x1 - hp, d1 - hp), Vector2(x0 + hp, d1 - hp), Vector2(x0 + hp, ww)], pt)
	# the plant block: blind, a louvre panel on its south face, a flat coping, two stacks
	var px0: float = PLANT[0]
	var px1: float = PLANT[1]
	var pd0: float = PLANT[2]
	var pd1: float = PLANT[3]
	var py := y4 + float(PLANT[4])
	var lv0 := py - 9.0
	var lv1 := py - 2.5
	_wall("s", -pd0, px0, px1, y4, py, [[px0 + 6.0, px1 - 6.0, lv0, lv1]])
	_wall("n", pd1, px0, px1, y4, py, [])
	_wall("e", px1, pd0, pd1, y4, py, [])
	_wall("w", -px0, pd0, pd1, y4, py, [])
	_grid(_W(px0, py, pd0), _W(px1, py, pd0), _W(px1, py, pd1), _W(px0, py, pd1), Kit.N_UP, K_DEEP)
	_louvre("s", -pd0, px0 + 6.0, px1 - 6.0, lv0, lv1)
	_box(px0 - 0.5, px1 + 0.5, py, py + 0.8, pd0 - 0.5, pd1 + 0.5, K_PIER)
	for s in STACKS:
		var sx: float = s[0]
		var sd: float = s[1]
		var r: float = s[2]
		var top: float = y4 + float(s[3])
		_box(sx - r, sx + r, py + 0.8, top, sd - r, sd + r, K_PIER)
		var cy := (py + top) * 0.5
		_box(sx - r - 0.6, sx + r + 0.6, cy - 1.0, cy + 1.0, sd - r - 0.6, sd + r + 0.6, K_PIER)
		_box(sx - r - 0.45, sx + r + 0.45, top, top + 1.3, sd - r - 0.45, sd + r + 0.45, K_PIER)
		_box(sx - r + 0.4, sx + r - 0.4, top + 1.3, top + 2.0, sd - r + 0.4, sd + r - 0.4, K_WALL)
	# the goods-lift head with its dark door
	var lx0: float = LIFT[0]
	var lx1: float = LIFT[1]
	var ld0: float = LIFT[2]
	var ld1: float = LIFT[3]
	var lyt := y4 + float(LIFT[4])
	_box(lx0, lx1, y4, lyt, ld0, ld1, K_WALL)
	_box(lx0 - 0.4, lx1 + 0.4, lyt, lyt + 0.6, ld0 - 0.4, ld1 + 0.4, K_PIER)
	_vrect("s", -ld0 + 0.03, lx0 + 4.0, lx1 - 4.0, y4, y4 + 4.4, K_DEEP)
	# the police call box: a tall narrow cabin, one small lit pane, a lamp block on top
	var cbx := CALLBOX.x
	var cbd := CALLBOX.y
	_box(cbx - 0.6, cbx + 0.6, y4, y4 + 2.6, cbd - 0.6, cbd + 0.6, K_PIER)
	_box(cbx - 0.72, cbx + 0.72, y4 + 2.6, y4 + 2.9, cbd - 0.72, cbd + 0.72, K_WALL)
	_lamp(cbx - 0.25, cbx + 0.25, y4 + 2.9, y4 + 3.35, cbd - 0.25, cbd + 0.25, 0.9)
	_box(cbx - 0.35, cbx + 0.35, y4 + 3.35, y4 + 3.55, cbd - 0.35, cbd + 0.35, K_WALL)
	_lit_pane(_W(cbx + 0.63, y4 + 1.5, cbd - 0.3), _W(cbx + 0.63, y4 + 1.5, cbd + 0.3), 0.6, Kit.N_EAST,
		{"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.2, "fog": 0.0})
	# bollards either side of the door's way
	for bo in T_BOLLARDS:
		var bx: float = bo[0]
		var bd: float = bo[1]
		_box(bx - 0.35, bx + 0.35, y4, y4 + 1.0, bd - 0.35, bd + 0.35, K_PIER)
		_box(bx - 0.42, bx + 0.42, y4 + 1.0, y4 + 1.18, bd - 0.42, bd + 0.42, K_WALL)
	# a bench against the south parapet
	var bd0 := d0 + PARAPET_T
	_box(66.4, 66.8, y4, y4 + 0.45, bd0 + 0.1, bd0 + 1.0, K_WALL)
	_box(71.2, 71.6, y4, y4 + 0.45, bd0 + 0.1, bd0 + 1.0, K_WALL)
	_box(66.0, 72.0, y4 + 0.45, y4 + 0.65, bd0, bd0 + 1.2, K_PIER)


# ---------------------------------------------------------------------------------------------
# THE ROOT's plant: three square ducts and one outfall on the east face (nothing else down there)

func _root_plant() -> void:
	var x1 := Plan.DEPOT_X1
	var g := Plan.ground_y()
	duct_n = Plan.side_n("e")
	for dc in [[-22.0, -19.4, -30.0], [-18.8, -16.2, -44.0], [-15.6, -13.0, -22.0]]:
		var a0: float = dc[0]
		var a1: float = dc[1]
		var y1: float = dc[2]
		var o1 := x1 + 1.5
		_fb("e", a0, a1, g, y1, x1, o1, K_DUCT)
		_fb("e", a0, a0 + 0.3, g, y1, o1, o1 + 0.05, K_EDGE)
		_fb("e", a1 - 0.3, a1, g, y1, o1, o1 + 0.05, K_EDGE)
		for cy in [-80.0, -160.0, -240.0, -320.0]:
			if cy < y1 - 4.0:
				_fb("e", a0 - 0.4, a1 + 0.4, cy - 1.2, cy + 1.2, x1, o1 + 0.4, K_DUCT)
		_fb("e", a0 - 0.4, a1 + 0.4, y1, y1 + 1.6, x1, o1 + 0.4, K_DUCT)
		_fb("e", a0, a1, y1 + 1.6, y1 + 2.2, x1, o1, K_DUCT)
	# the outfall: a dark mouth in a raised frame under a heavy hood
	var oy := -150.0
	_fb("e", 13.0, 29.0, oy - 7.0, oy, x1, x1 + 0.6, K_WALL)
	_vrect("e", x1 + 0.62, 14.2, 27.8, oy - 5.8, oy - 1.0, K_DEEP)
	_fb("e", 12.0, 30.0, oy, oy + 3.0, x1, x1 + 2.0, K_DUCT)
	_fb("e", 12.6, 29.4, oy + 3.0, oy + 4.0, x1, x1 + 1.2, K_DUCT)


## A prisoner wagon. Props.wagon (police/props.gd, the depot_w agent's) when USE_PROPS is on;
## otherwise a plain closed box of its size (11 x 3.2 x 3.4 m), yaw 0/180 = long along d.
const USE_PROPS := true

func _wagon(x: float, y: float, d: float, yaw: float) -> void:
	if USE_PROPS:
		Props.wagon(b, k, _W(x, y, d), yaw)
		return
	var along_d := absf(fposmod(yaw, 180.0)) < 45.0
	var hl := 5.5
	var hw := 1.6
	if along_d:
		_box(x - hw, x + hw, y + 0.35, y + 3.4, d - hl, d + hl, K_DEEP)
		_box(x - hw + 0.5, x + hw - 0.5, y, y + 0.35, d - hl + 0.6, d + hl - 0.6, K_GLASS)
	else:
		_box(x - hl, x + hl, y + 0.35, y + 3.4, d - hw, d + hw, K_DEEP)
		_box(x - hl + 0.6, x + hl - 0.6, y, y + 0.35, d - hw + 0.5, d + hw - 0.5, K_GLASS)


# ---------------------------------------------------------------------------------------------
# details shared above: louvres, lamps, the house rail

## A recessed louvre panel in an existing hole of a face: deep slats in a plain raised frame.
func _louvre(side: String, o: float, a0: float, a1: float, y0: float, y1: float) -> void:
	var deep := 2.0
	var ob := o - deep
	_recess(side, o, a0, a1, y0, y1, deep, K_DEEP)
	var y := y0 + 1.3
	while y + 1.1 < y1:
		_fb(side, a0, a1, y, y + 1.1, ob + 0.25, o - 0.2, K_PIER)
		y += 2.6
	var f := 1.4
	_fb(side, a0 - f, a1 + f, y1, y1 + f, o, o + 0.6, K_WALL)
	_fb(side, a0 - f, a1 + f, y0 - f, y0, o, o + 0.6, K_WALL)
	_fb(side, a0 - f, a0, y0, y1, o, o + 0.6, K_WALL)
	_fb(side, a1, a1 + f, y0, y1, o, o + 0.6, K_WALL)


## A lamp head: lit panes on its four sides and a crossed halo.
func _lamp(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, halo := 3.2) -> void:
	var st := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.02, "intensity": 1.0, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.2, "fog": 0.0}
	var hgt := y1 - y0
	_lit_pane(_W(x0, y0, d1 + 0.02), _W(x1, y0, d1 + 0.02), hgt, Kit.N_NORTH, st)
	_lit_pane(_W(x1, y0, d0 - 0.02), _W(x0, y0, d0 - 0.02), hgt, Kit.N_SOUTH, st)
	_lit_pane(_W(x1 + 0.02, y0, d1), _W(x1 + 0.02, y0, d0), hgt, Kit.N_EAST, st)
	_lit_pane(_W(x0 - 0.02, y0, d0), _W(x0 - 0.02, y0, d1), hgt, Kit.N_WEST, st)
	var c := _W((x0 + x1) * 0.5, (y0 + y1) * 0.5, (d0 + d1) * 0.5)
	b.glow(c, halo, Plan.LIT_HOT, 0.45, 2.0, 1.0)


## The house railing: a rail on blocks above a parapet whose centre line runs along pts (x, d).
func _rail(pts: Array, ytop: float) -> void:
	var ya := ytop + RAIL_LIFT
	var yb := ya + RAIL_T
	var n := pts.size()
	for i in n - 1:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		var L := p.distance_to(q)
		var dir := (q - p) / L
		var e0 := p - dir * (RAIL_W * 0.5 if i > 0 else 0.0)
		var e1 := q + dir * (RAIL_W * 0.5 if i < n - 2 else 0.0)
		_pbox(e0, e1, RAIL_W, ya, yb, K_RAIL)
		var m := maxi(1, int(round(L / RAIL_GAP)))
		for j in m + 1:
			if j == 0 and i > 0:
				continue
			var s := clampf(L * float(j) / m, 0.25, L - 0.25)
			var c := p + dir * s
			_pbox(c - dir * 0.25, c + dir * 0.25, 0.4, ytop, ya, K_WALL)


## An axis-aligned bar from e0 to e1 in plan, w wide.
func _pbox(e0: Vector2, e1: Vector2, w: float, y0: float, y1: float, kind: int) -> void:
	if absf(e1.x - e0.x) >= absf(e1.y - e0.y):
		_box(minf(e0.x, e1.x), maxf(e0.x, e1.x), y0, y1, e0.y - w * 0.5, e0.y + w * 0.5, kind)
	else:
		_box(e0.x - w * 0.5, e0.x + w * 0.5, y0, y1, minf(e0.y, e1.y), maxf(e0.y, e1.y), kind)


# ---------------------------------------------------------------------------------------------
# helpers (as police/regions/foot.gd)

static func _W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## A point on the face plane of `side` at o (x for e / w as x = o / -o, d for n / s as d = o / -o),
## at a (x for n / s, d for e / w).
static func _p(side: String, o: float, a: float, y: float) -> Vector3:
	match side:
		"n":
			return _W(a, y, o)
		"s":
			return _W(a, y, -o)
		"e":
			return _W(o, y, a)
	return _W(-o, y, a)


## The world direction of increasing a on a face.
static func _t(side: String) -> Vector3:
	if side == "n" or side == "s":
		return Vector3(1, 0, 0)
	return Vector3(0, 0, -1)


## The colour of a face point: the shared stone (DEEP looking up / down) plus the painted light.
## ss: the sources to shade with (null = all of them).
func _col(p: Vector3, n: Vector3, kind: int, ss = null) -> Color:
	var c: Color
	if kind == K_RAIL:
		var nh := Vector3(n.x, 0.0, n.z)
		if nh.length() < 0.1:
			nh = Vector3(0, 0, 1)
		c = Plan.stone_col(Plan.PIER, p, nh.normalized()).lerp(Plan.EDGE, PKit.EDGE_MIX)
	elif absf(n.y) > 0.5:
		c = Plan.DEEP
	else:
		match kind:
			K_PIER:
				c = Plan.stone_col(Plan.PIER, p, n)
			K_DEEP:
				c = Plan.stone_col(Plan.DEEP, p, n)
			K_GLASS:
				c = Plan.GLASS_DARK
			K_EDGE:
				c = k.edge_col(p, n)
			K_DUCT:
				c = Plan.stone_col(Plan.PIER if n.dot(duct_n) > 0.9 else Plan.wall_base(n), p, n)
			K_LETTER:
				c = Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.22)
			_:
				c = Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(c, p, n, srcs if ss == null else ss)


## The sources whose light can reach a planar patch (centre c, radius rad, normal n), tested
## against each source's rectangle as Light.k_at measures it; conservative, so shading a patch
## with this list equals shading it with all sources. Returns [list, fine]: fine = the smallest
## reach among the sources within CUT_A reaches (where the falloff needs a fine grid), -1 if none.
func _reach(c: Vector3, rad: float, n: Vector3) -> Array:
	var list: Array = []
	var fine := -1.0
	for s: Dictionary in srcs:
		var r: float = s["r"]
		var sc: Vector3 = s["c"]
		var hu: Vector3 = s["u"]
		var hv: Vector3 = s["v"]
		var lu := hu.length()
		var lv := hv.length()
		var ext := lu + lv
		var dist := (sc - c).length()
		if dist >= rad + ext + Light.CUT_B * r:
			continue
		if (c - sc).dot(s["n"] as Vector3) < -rad:
			continue     # the whole patch lies behind the source's plane
		if (sc - c).dot(n) + ext < -Light.WRAP * (dist + rad + ext):
			continue     # the source lies behind the patch's plane: no point of it faces the light
		var q := sc
		if lu > 1e-6:
			q += hu / lu * clampf((c - sc).dot(hu / lu), -lu, lu)
		if lv > 1e-6:
			q += hv / lv * clampf((c - sc).dot(hv / lv), -lv, lv)
		var dq := (q - c).length() - rad
		if dq >= Light.CUT_B * r:
			continue
		list.append(s)
		if dq < Light.CUT_A * r:
			fine = r if fine < 0.0 else minf(fine, r)
	return [list, fine]


const GRID_PIECE := 8.0   ## a face is cut in pieces of at most this size ...
const GRID_SPLIT := 3.0   ## ... and a piece a light reaches is halved again down to this size


## A planar quad p00 p10 p11 p01, cut in pieces; only the pieces a light source reaches are
## subdivided finely, and each piece is shaded with just the sources that reach it.
func _grid(p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, n: Vector3, kind: int) -> void:
	var lu := maxf((p10 - p00).length(), (p11 - p01).length())
	var lv := maxf((p01 - p00).length(), (p11 - p10).length())
	var mu := maxi(1, int(ceil(lu / GRID_PIECE)))
	var mv := maxi(1, int(ceil(lv / GRID_PIECE)))
	for J in mv:
		for I in mu:
			_piece(_bl(p00, p10, p11, p01, float(I) / mu, float(J) / mv),
					_bl(p00, p10, p11, p01, float(I + 1) / mu, float(J) / mv),
					_bl(p00, p10, p11, p01, float(I + 1) / mu, float(J + 1) / mv),
					_bl(p00, p10, p11, p01, float(I) / mu, float(J + 1) / mv), n, kind)


func _piece(q00: Vector3, q10: Vector3, q11: Vector3, q01: Vector3, n: Vector3, kind: int) -> void:
	var c := (q00 + q10 + q11 + q01) * 0.25
	var rad := maxf(maxf((q00 - c).length(), (q10 - c).length()), maxf((q11 - c).length(), (q01 - c).length()))
	var rr := _reach(c, rad, n)
	var list: Array = rr[0]
	var r: float = rr[1]
	var sh := Callable(self, "_col").bind(kind, list)
	if r <= 0.0:
		b.quad(q00, q10, q11, q01, sh, n)
		return
	var lu := maxf((q10 - q00).length(), (q11 - q01).length())
	var lv := maxf((q01 - q00).length(), (q11 - q10).length())
	var su := 2 if lu > GRID_SPLIT else 1
	var sv := 2 if lv > GRID_SPLIT else 1
	if su * sv > 1:
		for j in sv:
			for i in su:
				_piece(_bl(q00, q10, q11, q01, float(i) / su, float(j) / sv),
						_bl(q00, q10, q11, q01, float(i + 1) / su, float(j) / sv),
						_bl(q00, q10, q11, q01, float(i + 1) / su, float(j + 1) / sv),
						_bl(q00, q10, q11, q01, float(i) / su, float(j + 1) / sv), n, kind)
		return
	var cell := clampf(r * 0.4, 0.6, 2.5)
	var nu := clampi(int(ceil(lu / cell)), 1, 64)
	var nv := clampi(int(ceil(lv / cell)), 1, 64)
	for j in nv:
		for i in nu:
			b.quad(_bl(q00, q10, q11, q01, float(i) / nu, float(j) / nv),
					_bl(q00, q10, q11, q01, float(i + 1) / nu, float(j) / nv),
					_bl(q00, q10, q11, q01, float(i + 1) / nu, float(j + 1) / nv),
					_bl(q00, q10, q11, q01, float(i) / nu, float(j + 1) / nv), sh, n)


static func _bl(p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, u: float, v: float) -> Vector3:
	return p00.lerp(p10, u).lerp(p01.lerp(p11, u), v)


## A vertical rectangle on the face plane of `side` (o from the axis), cut at the gradient stops.
func _vrect(side: String, o: float, a0: float, a1: float, y0: float, y1: float, kind: int) -> void:
	if a1 - a0 < 0.001 or y1 - y0 < 0.001:
		return
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	var n := Plan.side_n(side)
	for i in ys.size() - 1:
		_grid(_p(side, o, a0, ys[i]), _p(side, o, a1, ys[i]), _p(side, o, a1, ys[i + 1]), _p(side, o, a0, ys[i + 1]), n, kind)


## A face of `side` with rectangular holes [a0, a1, y0, y1] (holes must not overlap).
func _wall(side: String, o: float, a0: float, a1: float, y0: float, y1: float, holes: Array, kind := K_WALL) -> void:
	var ys: Array = [y0, y1]
	for hh in holes:
		for v in [float(hh[2]), float(hh[3])]:
			if v > y0 and v < y1 and not ys.has(v):
				ys.append(v)
	ys.sort()
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		var cover: Array = []
		for hh in holes:
			if float(hh[2]) <= ya + 0.001 and float(hh[3]) >= yb - 0.001:
				cover.append([float(hh[0]), float(hh[1])])
		cover.sort_custom(func(p, q): return p[0] < q[0])
		var a := a0
		for cv in cover:
			_vrect(side, o, a, cv[0], ya, yb, kind)
			a = maxf(a, cv[1])
		_vrect(side, o, a, a1, ya, yb, kind)


## A recess cut into the face of `side`: the opening a0..a1 x y0..y1 at the back (o - depth),
## widened by `splay` at the face; cheeks, sill and head, and a back wall of `back_kind`.
func _recess(side: String, o: float, a0: float, a1: float, y0: float, y1: float, depth: float, back_kind: int, splay := 0.0, sill := true, back_holes := []) -> void:
	var ob := o - depth
	var t := _t(side)
	var bk := [_p(side, ob, a0, y0), _p(side, ob, a1, y0), _p(side, ob, a1, y1), _p(side, ob, a0, y1)]
	var fr := [_p(side, o, a0 - splay, y0 - splay), _p(side, o, a1 + splay, y0 - splay), _p(side, o, a1 + splay, y1 + splay), _p(side, o, a0 - splay, y1 + splay)]
	if back_holes.is_empty():
		_grid(bk[0], bk[1], bk[2], bk[3], Plan.side_n(side), back_kind)
	else:
		_wall(side, ob, a0, a1, y0, y1, back_holes, back_kind)
	var parts := [[0, 3, t], [1, 2, -t], [0, 1, Vector3.UP], [3, 2, Vector3.DOWN]]
	for pp in parts:
		var i0: int = pp[0]
		var i1: int = pp[1]
		var hint: Vector3 = pp[2]
		if hint == Vector3.UP and not sill:
			continue
		var f0: Vector3 = fr[i0]
		var f1: Vector3 = fr[i1]
		var b0: Vector3 = bk[i0]
		var b1: Vector3 = bk[i1]
		var n := (f0 - b0).cross(b1 - b0).normalized()
		if n.dot(hint) < 0.0:
			n = -n
		_grid(b0, b1, f1, f0, n, K_DEEP)


## A lit pane: bottom edge bl -> br (left to right seen from outside), height h, facing n.
func _lit_pane(bl: Vector3, br: Vector3, h: float, n: Vector3, style: Dictionary) -> void:
	b.view_origin = (bl + br) * 0.5 + n * 1000.0
	var up := Vector3(0, h, 0)
	b.window(bl, br, br + up, bl + up, style)


## Closed box (explicit normals) through the subdividing, lit faces.
func _box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, kind: int) -> void:
	_vrect("n", d1, x0, x1, y0, y1, kind)
	_vrect("s", -d0, x0, x1, y0, y1, kind)
	_vrect("e", x1, d0, d1, y0, y1, kind)
	_vrect("w", -x0, d0, d1, y0, y1, kind)
	_grid(_W(x0, y1, d0), _W(x1, y1, d0), _W(x1, y1, d1), _W(x0, y1, d1), Kit.N_UP, kind)
	_grid(_W(x0, y0, d0), _W(x1, y0, d0), _W(x1, y0, d1), _W(x0, y0, d1), Kit.N_DOWN, kind)


## A box in a face's frame: a0..a1 along the face, y0..y1, o0..o1 = the face-plane coordinate.
func _fb(side: String, a0: float, a1: float, y0: float, y1: float, o0: float, o1: float, kind: int) -> void:
	var p0 := _p(side, o0, a0, y0)
	var p1 := _p(side, o1, a1, y1)
	_box(minf(p0.x, p1.x), maxf(p0.x, p1.x), y0, y1, minf(-p0.z, -p1.z), maxf(-p0.z, -p1.z), kind)
