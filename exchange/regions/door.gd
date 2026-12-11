extends "res://exchange/solid.gd"
## Part "door" of BOURSE (pass 3): THE RICH DOOR at L4 in the front recess, from the recess floor
## (entry_y) to THE BOARD's foot (board_y0), between the recess's side walls (x +-32), d -48 .. -40.
## Plan: exchange/plan.gd (PORTAL_*, STEP_*, DOOR_*, LEAF_*, LINTEL_*, TORCH_*, GLASS_*, LAMP_*).
##
## FORM, one giant composition on the axis:
##   the recess's BACK WALL (d -44) below the board, round the portal and the column;
##   THE PORTAL: a square opening 22 x 42 (doors at d -40) framed by FOUR STEPPED REVEALS, each 2 m
##     wide and 1 m prouder than the next inner one (the outer step x +-19, head L4 + 50, d -48);
##   THREE BRONZE DOOR BAYS 6 x 10 (pass 5: at human scale inside): each two LEAVES 2.4 x 4.4 with a
##     push bar at 1.05 m, a bronze TRANSOM over them and a lit GRILLE (fan light behind bronze bars)
##     up to the bay's head; the middle bay stands open (its leaves swung out, the lobby's warm light
##     in the 4.4 m opening, a doorman beside it), the side bays shut but lit through their glass;
##   THE STONE LINTEL over the bays (pass 5, replacing the flat lettered canopy: the row's three doors
##     must not share one formula): a heavy beam across the opening, L4 + 12 .. + 18, 1.5 m proud of
##     the inner step, the small BOURSE (1.5 m) on a bronze plate on its face;
##   TWO BRONZE TORCH BRACKETS on the outer step's fronts (x +-18), the door's lamps (no lantern posts);
##   THE CLOSING SLATE (pass 5 lore): an easel by the open door with the day's closing prices chalked;
##   THE GLASS COLUMN: one lit pane 10 m wide on the axis, from the lintel's top up through the
##     portal and the stepped heads into THE BOARD's frame (L4 + 18 .. + 70), a few bars;
##   a dark bronze SCREEN in the portal either side of the column, two fins each side;
##   ONE TALL LIT SLOT on each jamb's inner face (framed, its falloff
##     painted on the jamb), the recess's two strong verticals beside the glass column;
##   THE LIFT'S DOOR at L4: a lit surround on the east jamb round the slot's mouth (pass 4 wires
##     the lift itself: openworld/lift/lift.gd draws the gate leaves, 8 x 4.35, and the call lamp
##     0.55 m right of the slot, which the surround leaves clear).
## LIGHT (painted, tower/light.gd model A): area sources for the open door, the grilles, the
##   column, the torches, the lanterns and the lift's lintel. BUILD TIME (pass 5, as police/regions/
##   foot.gd): every box and wash grid is shaded only with the sources that reach it (box() below
##   culls them by distance), and a box is cut every 2 m only where a source reaches it. Solids here take Light.lit()
##   per vertex (the region cuts its boxes every 2 m in height so the falloff shows); the big flat
##   faces round it (back wall, the jambs' inner and front faces, the floor of the recess, apron
##   and dock) take additive wash grids of the same sources (_wash).
## FIGURES: exchange/actors/door_people.gd stands them at FIGURES.

const DOOR_DARK := Color("#161b1e")     ## the bronze leaves and the screen: near-black, a little warm
const BRONZE := Color("#2a2a27")        ## frames, posts, fins (dark, lit by the sources)
const FASCIA := Color("#18242a")
const SOFFIT_LIT := Color("#b47a40")
const SOFFIT_EDGE := Color("#5a4330")
const GLASS_HOT := Color("#f6c27a")
const GLASS_MID := Color("#d8944c")
const GLASS_TOP := Color("#8a5a30")
const LANTERN_LO := Color("#f6c27a")
const LANTERN_HI := Color("#d08e4d")
const WASH := Color("#f2a04e")
const WASH_FOG := 0.5
## gate fix (2026-12-10): THE JAMB SLOTS, one tall lit slot on each jamb's inner face (x +-32, facing
## into the recess), from over the lamp pylons up to the board's foot (heights above L4), framed by
## two stone fins, a sill and a head standing proud into the recess. Seen from the canyon and the start
## place (south-west) the east one stands full height beside the door; from the east the west one.
const SLOT_D := 49.75
const SLOT_HW := 1.6
const SLOT_Y0 := 23.0
const SLOT_Y1 := 66.0
const SLOT_FIN := 0.7         ## the fins' width along d ...
const SLOT_PROUD := 0.8       ## ... and how far they stand into the recess
const SLOT_GLOW_REACH := 5.0  ## the slot's painted falloff on the jamb face round it (fix round: 3.2 -> 5, it
const SLOT_GLOW_K := 0.75     ##   carries at 600 m as one tall warm mark, the front's lit share)
## the side doors' lit glass (shut, but lit through: warm panes, bronze bars), dimmer than the open door
const SIDE_GLASS_LO := Color("#8a5a32")   ## fix round: the shut bays lit only near the threshold,
const SIDE_GLASS_HI := Color("#3a2a1e")   ##   dark above, so the open door stays the one focal point
## the torch brackets (pass 5): a bronze back plate on the outer step's front, an arm, a lit bowl
const TORCH_BOWL_HALF := 0.55
const TORCH_BOWL_H := 1.5
const TORCH_ARM := 1.3
## the floor washes fall off from the open door (dist m where they are half way down), edges darker
## (pass 5: the edge factor 0.4 made the whole floor one even orange; now the light is gone in ~10 m)
const FLOOR_FOCUS_R := 7.0
const FLOOR_EDGE := 0.0
## the wall grazers' troughs: x +-GRAZE_X (half length GRAZE_HW) at the back wall's foot
const GRAZE_X := 25.5
const GRAZE_HW := 5.8
const CHALK := Color("#9c9a8e")
const SLATE := Color("#141b1f")
## the closing slate: [x, d] of the easel's foot (by the open door, west of the axis, out of the route)
const SLATE_AT := Vector2(-6.2, -43.2)

## figures at the door and on the landing: [x, d, yaw] (yaw 0 faces south, out of the door)
## pass 5: [0] a broker stepping out of the open door; [1] [2] two brokers talking by the west torch;
## [3] on the dock by the east standard; [4] THE DOORMAN beside the open bay (east leaf), facing out.
const FIGURES := [[-1.2, -41.6, 0.15], [-15.2, -49.6, 1.25], [-13.9, -50.4, -1.85], [10.8, -66.4, 0.0], [3.9, -42.4, 0.0]]

var Y := 244.0
var srcs: Array = []
var srcs_now: Array = []      ## the sources that reach the box being built (box() sets it)
var fine_cuts: Array = []     ## the 2 m cuts, used only where a source reaches


func build(p_b) -> void:
	_setup(p_b)
	Y = Plan.entry_y()
	var by := Plan.board_y0()
	var yy := Y
	while yy < by + 1.0:
		fine_cuts.append(yy)
		yy += 2.0
	_sources()
	srcs_now = srcs
	_back_wall()
	_steps()
	_doors()
	_screen()
	_column()
	_lintel()
	_torches()
	_slate()
	_grazers()
	_floors()
	_lift_door()
	_jamb_slots()
	_washes()


## Point at (x, y, d) in node space (world z = -d).
static func P(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


# ===========================================================================================
# light

func _sources() -> void:
	srcs = []
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH   # the doors' plane, d -40
	var s := Vector3(0, 0, 1)
	var lh := Plan.LEAF_H
	var gy := lh + Plan.TRANSOM_H
	var gh := Plan.DOOR_H - gy
	# the open middle bay: the lobby's light through the 4.4 m opening (hot, short reach) and its grille
	srcs.append(Light.area(P(0.0, Y + lh * 0.5, od - 0.1), s, Vector3(2.4, 0, 0), Vector3(0, lh * 0.5, 0), 1.5, 5.5))
	srcs.append(Light.area(P(0.0, Y + gy + gh * 0.5, od - 0.1), s, Vector3(2.6, 0, 0), Vector3(0, gh * 0.5, 0), 0.45, 4.0))
	# the shut side bays: lit through their glass, dimmer, and their grilles
	for x in [-7.0, 7.0]:
		srcs.append(Light.area(P(x, Y + gy + gh * 0.5, od - 0.1), s, Vector3(2.6, 0, 0), Vector3(0, gh * 0.5, 0), 0.3, 3.5))
		srcs.append(Light.area(P(x, Y + lh * 0.5, od - 0.1), s, Vector3(2.4, 0, 0), Vector3(0, lh * 0.5, 0), 0.6, 4.0))
	# the two jamb slots (long slots: each point lights its own neighbourhood), shining into the recess
	for sx in [-1.0, 1.0]:
		srcs.append(Light.area(P(sx * (Plan.RECESS_HW - 0.05), Y + 0.5 * (SLOT_Y0 + SLOT_Y1), -SLOT_D), Vector3(-sx, 0, 0),
			Vector3(0, 0, SLOT_HW), Vector3(0, 0.5 * (SLOT_Y1 - SLOT_Y0), 0), 0.85, 5.0, Vector2(0, 1), 0.35))
	# the two torch brackets on the outer step's fronts (the door's lamps)
	for sx in [-1.0, 1.0]:
		_lantern_srcs(_torch_c(sx), TORCH_BOWL_HALF, TORCH_BOWL_H * 0.5, 0.9, 4.0)
	# the glass column (a long slot: each point lights its own neighbourhood)
	var gy0 := Y + Plan.GLASS_Y0
	var gy1 := Plan.board_y0()
	srcs.append(Light.area(P(0.0, 0.5 * (gy0 + gy1), -Plan.GLASS_D - 0.1), s, Vector3(Plan.GLASS_HW, 0, 0),
		Vector3(0, 0.5 * (gy1 - gy0), 0), 1.0, 9.0, Vector2(0, 1)))
	# the dock's two lamp standards: four faces each (fix round: the two 20 m lamp pylons at the recess
	# mouth went; the torch brackets are the door's lamps, the standards the landing's)
	for sx in [-1.0, 1.0]:
		_lantern_srcs(P(sx * Plan.STANDARD_X, Y + Plan.STANDARD_H - 1.5, -Plan.STANDARD_D), 0.7, 1.0, 0.6, 3.5)
	# the WALL GRAZERS (pass 5): a lamp trough at the foot of the recess's back wall either side of the
	# portal, throwing a warm wash up the low wall that is gone within a few metres
	for sx in [-1.0, 1.0]:
		srcs.append(Light.area(P(sx * GRAZE_X, Y + 0.5, -Plan.RECESS_BACK - 0.7), Vector3(0, 0.9, 0.44), Vector3(GRAZE_HW, 0, 0),
			Vector3(0, 0, 0.25), 1.1, 6.5))
	# the quotation kiosk on the dock (pass 5): four lit glass faces
	_lantern_srcs(P(Plan.KIOSK_X, Y + 1.85, -Plan.KIOSK_D), Plan.KIOSK_HALF, 0.85, 0.7, 3.5)
	# the lift's lit lintel, shining down on its threshold
	srcs.append(Light.area(P(Plan.LIFT_X, Y + 4.3, -Plan.HALF_PIER - 0.5), Vector3.DOWN, Vector3(Plan.LIFT_HW, 0, 0),
		Vector3(0, 0, 0.3), 0.55, 3.5))


## The torch bowl's centre (node space) on side sx.
func _torch_c(sx: float) -> Vector3:
	return P(sx * Plan.TORCH_X, Y + Plan.TORCH_Y + TORCH_BOWL_H * 0.5, -48.0 - TORCH_ARM - TORCH_BOWL_HALF)


## How far source s can reach (its extent plus the falloff's cut).
static func _src_reach(s: Dictionary) -> float:
	return (s["u"] as Vector3).length() + (s["v"] as Vector3).length() + Light.CUT_B * float(s["r"])


## The sources whose cut sphere touches the box lo..hi (node space).
func _srcs_for(lo: Vector3, hi: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in srcs:
		var c: Vector3 = s["c"]
		var q := Vector3(clampf(c.x, lo.x, hi.x), clampf(c.y, lo.y, hi.y), clampf(c.z, lo.z, hi.z))
		if (q - c).length() < _src_reach(s):
			out.append(s)
	return out


## BUILD TIME (pass 5): the box takes only the sources that reach it, and the fine 2 m cuts only
## where one does (a box no source reaches keeps the stone's few height cuts).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var lo := Vector3(minf(x0, x1), minf(y0, y1), minf(-d0, -d1))
	var hi := Vector3(maxf(x0, x1), maxf(y0, y1), maxf(-d0, -d1))
	srcs_now = _srcs_for(lo, hi)
	var keep := cuts
	if not srcs_now.is_empty():
		# fine cuts only over the height band the sources reach
		var ya := INF
		var yb := -INF
		for s: Dictionary in srcs_now:
			var r := _src_reach(s)
			ya = minf(ya, (s["c"] as Vector3).y - r)
			yb = maxf(yb, (s["c"] as Vector3).y + r)
		var cc: Array = cuts.duplicate()
		for c in fine_cuts:
			if c >= ya and c <= yb:
				cc.append(c)
		cuts = cc
	super.box(x0, x1, y0, y1, d0, d1, sh, top, bottom)
	cuts = keep
	srcs_now = srcs


func _lantern_srcs(c: Vector3, half: float, half_h: float, inten: float, reach: float) -> void:
	for dir in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var u := Vector3(dir.z, 0, -dir.x) * half
		srcs.append(Light.area(c + dir * half, dir, u, Vector3(0, half_h, 0), inten, reach))


## Shade: base f lit by the door's sources.
func _lit(f: String, gain := 1.0) -> Callable:
	return Callable(self, "lit_col").bind(f, gain)


func lit_col(p: Vector3, n: Vector3, f: String, gain: float) -> Color:
	return Light.lit(call(f, p, n), p, n, srcs_now, gain)


func bronze_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return BRONZE


func door_col(_p: Vector3, _n: Vector3) -> Color:
	return DOOR_DARK


func fascia_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Plan.DEEP
	return FASCIA


## Additive wash of the sources on a flat face: origin + u * [0..1] + v * [0..1], nu x nv cells,
## 6 cm in front of the face (normal n).
func _wash(origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, n: Vector3, gain := 1.0, focus := false) -> void:
	var lift := 0.06
	var grid: Array = []
	var foot := P(0.0, Y, -Plan.RECESS_BACK + Plan.PORTAL_DEPTH)
	var ext := origin + u + v
	var ss := _srcs_for(Vector3(minf(origin.x, ext.x), minf(origin.y, ext.y), minf(origin.z, ext.z)), Vector3(maxf(origin.x, ext.x), maxf(origin.y, ext.y), maxf(origin.z, ext.z)))
	if ss.is_empty():
		return
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := origin + u * (float(i) / nu) + v * (float(j) / nv)
			var g := gain
			if focus:
				# the floor's light falls off from the open door and the torches' feet; beyond, slate
				var fd := (p - foot).length() / FLOOR_FOCUS_R
				var gg := 1.15 / (1.0 + fd * fd)
				for sx in [-1.0, 1.0]:
					var tf := P(sx * Plan.TORCH_X, Y, -49.0)
					var td := (p - tf).length() / 4.5
					gg = maxf(gg, 1.0 / (1.0 + td * td))
				g *= FLOOR_EDGE + (1.0 - FLOOR_EDGE) * minf(gg, 1.15)
			var k := Light.k_at(ss, p, n) * g
			if focus:
				k += _pool_k(p)
			k = clampf(k, 0.0, 1.0)
			row.append([p + n * lift, k])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.01:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(WASH.r, WASH.g, WASH.b, float(e[1])))
			b.glow_poly(pts, cs, 1.0, WASH_FOG)


## fix round: the landing's own small light pools on the floor (radius ~4-5 m), so the walk from the car
## bay to the door goes through light: the two dock standards and the quotation kiosk ([x, d, strength,
## radius]); painted directly, the lanterns hang too high for their area sources to reach the deck.
const POOLS := [[-14.0, -68.0, 0.42, 3.6], [14.0, -68.0, 0.42, 3.6], [-12.5, -64.1, 0.5, 3.0]]


func _pool_k(p: Vector3) -> float:
	var k := 0.0
	for q in POOLS:
		var dd := Vector2(p.x - float(q[0]), p.z + float(q[1])).length()
		var r: float = q[3]
		var att := 1.0 / (1.0 + (dd / r) * (dd / r))
		k += float(q[2]) * att * att * (1.0 - smoothstep(2.2 * r, 3.2 * r, dd))
	return k


## fix round: THE FLOORS' SLATE (the judges: beyond the door's light the landing read as a near-black void).
## An opaque skin 2 cm over the recess, portal, apron and dock decks: the recess wall's slate, a step
## darker toward the rail line, so the stone beyond the light stays slate, never black and never warm.
const FLOOR_RAIL_DARK := 0.25


func floor_col(p: Vector3, _n: Vector3) -> Color:
	var line: Array = Plan.rail_line()
	var q := Vector2(p.x, -p.z)
	var dmin := INF
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i + 1]
		var ab := c - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		dmin = minf(dmin, (a + ab * t).distance_to(q))
	var base := Plan.recess_col(Vector3(p.x, p.y + 1.0, p.z), Vector3(0, 0, 1)).lerp(Plan.TEAL, 0.5)
	return base.lerp(Plan.DEEP, FLOOR_RAIL_DARK * (1.0 - smoothstep(0.0, 3.0, dmin)))


func _floors() -> void:
	var y := Y + 0.02
	var sh := Callable(self, "floor_col")
	var rects := [[-Plan.RECESS_HW, Plan.RECESS_HW, -Plan.HALF_CORE, -Plan.RECESS_BACK, 32, 5],
		[-Plan.PORTAL_HW, Plan.PORTAL_HW, -Plan.RECESS_BACK, -Plan.RECESS_BACK + Plan.PORTAL_DEPTH, 11, 2],
		[-Plan.APRON_HW, Plan.APRON_HW, -Plan.APRON_D, -Plan.HALF_CORE, 44, 4],
		[-Plan.DOCK_HW, Plan.DOCK_HW, -Plan.DOCK_D, -Plan.APRON_D, 16, 4]]
	for r in rects:
		var x0: float = r[0]
		var x1: float = r[1]
		var d0: float = r[2]
		var d1: float = r[3]
		_quad_grid(P(x0, y, d0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -(d1 - d0)), int(r[4]), int(r[5]), sh, Vector3.UP, true)


func _washes() -> void:
	var ey := Y + 0.0
	var rb := Plan.RECESS_BACK
	var rhw := Plan.RECESS_HW
	var hp := Plan.HALF_PIER
	var by := Plan.board_y0()
	# the floor: recess and portal (fine), the apron and the dock
	_wash(P(-rhw, ey, -rb), Vector3(2.0 * rhw, 0, 0), Vector3(0, 0, Plan.HALF_CORE - rb), 64, 10, Vector3.UP, 1.0, true)
	_wash(P(-Plan.PORTAL_HW, ey, -rb + Plan.PORTAL_DEPTH), Vector3(2.0 * Plan.PORTAL_HW, 0, 0), Vector3(0, 0, Plan.PORTAL_DEPTH), 22, 4, Vector3.UP, 1.0, true)
	_wash(P(-Plan.APRON_HW, ey, -Plan.HALF_CORE), Vector3(2.0 * Plan.APRON_HW, 0, 0), Vector3(0, 0, Plan.APRON_D - Plan.HALF_CORE), 72, 7, Vector3.UP, 1.0, true)
	_wash(P(-Plan.DOCK_HW, ey, -Plan.APRON_D), Vector3(2.0 * Plan.DOCK_HW, 0, 0), Vector3(0, 0, Plan.DOCK_D - Plan.APRON_D), 26, 7, Vector3.UP, 1.0, true)
	# the back wall either side of the steps, up to the board
	var wo: float = Plan.portal_step(0)[1]
	for s in [-1.0, 1.0]:
		var x0: float = minf(s * wo, s * rhw)
		_wash(P(x0, ey, -rb), Vector3(rhw - wo, 0, 0), Vector3(0, by - ey, 0), 13, 35, Vector3(0, 0, 1))
	# the back wall over the outer step's head, either side of the column
	var ho: float = Plan.portal_step(0)[3]
	for s in [-1.0, 1.0]:
		var x0: float = minf(s * Plan.GLASS_HW, s * wo)
		_wash(P(x0, ey + ho, -rb), Vector3(wo - Plan.GLASS_HW, 0, 0), Vector3(0, by - ey - ho, 0), 14, 10, Vector3(0, 0, 1))
	# the jambs' inner faces (x +-32) and their fronts (d -55.5)
	for s in [-1.0, 1.0]:
		# (gate fix: up to the board's foot, so the recess slots' light reaches the jambs' inner faces)
		_wash(P(s * rhw, ey, -hp), Vector3(0, 0, -(hp - rb)), Vector3(0, by - ey, 0), 12, 35, Vector3(-s, 0, 0))
		var jx0: float = minf(s * Plan.JAMB_X0, s * Plan.JAMB_X1)
		_wash(P(jx0, ey, -hp), Vector3(Plan.JAMB_X1 - Plan.JAMB_X0, 0, 0), Vector3(0, 24.0, 0), 13, 12, Vector3(0, 0, 1))


# ===========================================================================================
# the back wall and the portal's stepped reveals

func _back_wall() -> void:
	var rb := Plan.RECESS_BACK
	var back := Plan.RECESS_BACK - Plan.PORTAL_DEPTH    # 40
	var rhw := Plan.RECESS_HW
	var by := Plan.board_y0()
	var st0: Array = Plan.portal_step(0)
	var wo: float = st0[1]
	var ho: float = st0[3]
	var phw := Plan.PORTAL_HW
	var gh := Plan.GLASS_HW
	var sh := _lit("recess_col")
	for s in [-1.0, 1.0]:
		# beside the steps, floor to the board
		box(minf(s * wo, s * rhw), maxf(s * wo, s * rhw), Y, by, -rb, -back, sh)
		# behind the steps (their reveals into the portal: the opening's sides at x +-11)
		box(minf(s * phw, s * wo), maxf(s * phw, s * wo), Y, Y + ho, -rb, -back, sh)
		# over the opening and the steps' heads, either side of the column's slot
		box(minf(s * gh, s * phw), maxf(s * gh, s * phw), Y + Plan.PORTAL_H, Y + ho, -rb, -back, sh)
		box(minf(s * gh, s * wo), maxf(s * gh, s * wo), Y + ho, by, -rb, -back, sh)


func _steps() -> void:
	var rb := Plan.RECESS_BACK
	var gh := Plan.GLASS_HW
	var sh := _lit("pier_col")
	for k in Plan.STEP_N:
		var st: Array = Plan.portal_step(k)
		var wi: float = st[0]
		var wo: float = st[1]
		var hi: float = st[2]
		var ho: float = st[3]
		var df: float = st[4]
		for s in [-1.0, 1.0]:
			box(minf(s * wi, s * wo), maxf(s * wi, s * wo), Y, Y + ho, df, -rb, sh)
			box(minf(s * gh, s * wi), maxf(s * gh, s * wi), Y + hi, Y + ho, df, -rb, sh)
		_edge_post(wo, df, 1.0, -1.0, Y, Y + ho, EDGE_MIX * 0.6)
		_edge_post(-wo, df, -1.0, -1.0, Y, Y + ho, EDGE_MIX * 0.6)


# ===========================================================================================
# the jamb slots (gate fix)

func _jamb_slots() -> void:
	var rhw := Plan.RECESS_HW
	var y0 := Y + SLOT_Y0
	var y1 := Y + SLOT_Y1
	var d0 := SLOT_D - SLOT_HW
	var d1 := SLOT_D + SLOT_HW
	var fsh := _lit("pier_col")
	for s in [-1.0, 1.0]:
		var xf: float = s * rhw
		var xo: float = s * (rhw - SLOT_PROUD)
		var xa := minf(xf, xo) - (0.2 if s < 0.0 else 0.0)
		var xb := maxf(xf, xo) + (0.2 if s > 0.0 else 0.0)
		# the two fins, the sill and the head (each runs 0.2 m into the jamb, closed)
		box(xa, xb, y0 - 1.0, y1 + 1.0, -d1 - SLOT_FIN, -d1, fsh)
		box(xa, xb, y0 - 1.0, y1 + 1.0, -d0, -d0 + SLOT_FIN, fsh)
		box(xa, xb, y0 - 1.0, y0, -d1, -d0, fsh)
		box(xa, xb, y1, y1 + 1.0, -d1, -d0, fsh)
		# the glass on the jamb face, a few bars
		var gx: float = xf - s * 0.06
		var bl := Vector3(gx, y0, SLOT_D + SLOT_HW * s)
		var br := Vector3(gx, y0, SLOT_D - SLOT_HW * s)
		var up := Vector3(0, y1 - y0, 0)
		b.view_origin = bl + Vector3(-s * 1000.0, 0, 0)
		b.window(bl, br, br + up, bl + up, {
			"color": Plan.LIT, "cols": 1, "rows": 6, "bar": 0.008, "intensity": 0.9,
			"bottom_boost": 0.35, "top_dim": 0.3, "mullion": 0.25, "fog": 0.0})
		# the slot's falloff on the jamb face round it (in the face's plane; additive, as _wash)
		_slot_glow(s)


## The jamb slot's warm falloff on the jamb's inner face, measured in the face's plane.
func _slot_glow(s: float) -> void:
	var rhw := Plan.RECESS_HW
	var hp := Plan.HALF_PIER
	var rb := Plan.RECESS_BACK
	var ya := Y + SLOT_Y0 - 12.0
	var yb := Plan.board_y0()
	var nu := 24
	var nv := 50
	var x: float = s * (rhw - 0.07)
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var d := lerpf(rb, hp, float(i) / nu)
			var y := lerpf(ya, yb, float(j) / nv)
			var du := maxf(absf(d - SLOT_D) - SLOT_HW - SLOT_FIN, 0.0)
			var dv := maxf(maxf(Y + SLOT_Y0 - 1.0 - y, y - Y - SLOT_Y1 - 1.0), 0.0)
			var dist := sqrt(du * du + dv * dv)
			var r := SLOT_GLOW_REACH
			var att := 1.0 / (1.0 + (dist / r) * (dist / r))
			var k := SLOT_GLOW_K * att * att * (1.0 - smoothstep(2.5 * r, 4.5 * r, dist))
			row.append([Vector3(x, y, d), k])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.01:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(WASH.r, WASH.g, WASH.b, float(e[1])))
			b.glow_poly(pts, cs, 1.0, WASH_FOG)


# ===========================================================================================
# the doors and the screen in the portal

func _doors() -> void:
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH   # -40
	var phw := Plan.PORTAL_HW
	var dh := Plan.DOOR_H
	var hw := Plan.DOOR_W * 0.5
	var lh := Plan.LEAF_H
	var lw := Plan.LEAF_W
	var gy := lh + Plan.TRANSOM_H
	# the portal's back: a dark bronze slab the doors are set in (d -40 .. -39)
	box(-phw, phw, Y, Y + Plan.PORTAL_H, od, od + 1.0, _lit("door_col", 0.6))
	var f := od - 0.05
	var bz0 := od - 0.22
	var bz1 := od - 0.06
	var bsh := _lit("bronze_col", 0.8)
	for x: float in Plan.DOOR_XS:
		var open := absf(x) < 0.1
		# THE LEAVES (pass 5: 2.4 x 4.4, human scale; the giant part is the portal round them)
		if open:
			# the open bay: the lobby's warm light in the 4.4 m opening, brighter low
			var gl := func(p: Vector3, _n: Vector3) -> Color:
				var t := clampf((p.y - Y) / lh, 0.0, 1.0)
				return GLASS_HOT.lerp(GLASS_MID, t)
			_quad_grid(P(x - hw + 0.6, Y, f), Vector3(2.0 * hw - 1.2, 0, 0), Vector3(0, lh, 0), 1, 3, gl, Vector3(0, 0, 1))
			# its two leaves swung out, each 2.4 x 4.4 (bronze, a push bar at 1.05 m)
			for sd in [-1.0, 1.0]:
				var lx: float = x + sd * (hw - 0.6)
				box(minf(lx, lx + sd * 0.12), maxf(lx, lx + sd * 0.12), Y, Y + lh, od - lw, od, _lit("door_col", 1.3))
				box(minf(lx + sd * 0.12, lx + sd * 0.2), maxf(lx + sd * 0.12, lx + sd * 0.2), Y + Plan.PUSH_BAR_Y - 0.05, Y + Plan.PUSH_BAR_Y + 0.05,
					od - lw + 0.3, od - 0.3, _lit("bronze_col", 1.3))
			# the bronze side panels either side of the opening
			for sd in [-1.0, 1.0]:
				var px0: float = x + sd * hw
				var px1: float = x + sd * (hw - 0.6)
				box(minf(px0, px1), maxf(px0, px1), Y, Y + lh, bz0, bz1, bsh)
		else:
			# a shut bay, lit through: two leaves of warm glass in bronze stiles, a meeting stile, a push
			# bar at 1.05 m, a kick plate; bronze side panels fill the bay beside them
			var gl := func(p: Vector3, _n: Vector3) -> Color:
				var t := clampf((p.y - Y) / lh, 0.0, 1.0)
				return SIDE_GLASS_LO.lerp(SIDE_GLASS_HI, t)
			_quad_grid(P(x - lw, Y, f), Vector3(2.0 * lw, 0, 0), Vector3(0, lh, 0), 1, 3, gl, Vector3(0, 0, 1))
			box(x - 0.12, x + 0.12, Y, Y + lh, bz0, bz1, bsh)                    # meeting stile
			for sd in [-1.0, 1.0]:
				var ex: float = x + sd * lw
				box(minf(ex, ex - sd * 0.22), maxf(ex, ex - sd * 0.22), Y, Y + lh, bz0, bz1, bsh)   # outer stiles
				var px0: float = x + sd * hw
				box(minf(px0, ex), maxf(px0, ex), Y, Y + lh, bz0, bz1, bsh)        # side panel
			box(x - lw, x + lw, Y, Y + 0.45, bz0, bz1, bsh)                      # kick plate
			box(x - lw, x + lw, Y + Plan.PUSH_BAR_Y - 0.06, Y + Plan.PUSH_BAR_Y + 0.06, bz0 - 0.15, bz1, bsh)   # push bar
		# THE TRANSOM: a solid bronze band over the leaves (4.4 .. 5.1)
		box(x - hw, x + hw, Y + lh, Y + gy, od - 0.35, od, _lit("bronze_col"))
		# THE GRILLE over it, up to the bay's head: lit glass behind bronze bars (a fan light)
		var gk := 1.0 if open else 0.5
		var tr := func(p: Vector3, _n: Vector3) -> Color:
			var t := clampf((p.y - Y - gy) / (dh - gy), 0.0, 1.0)
			return GLASS_MID.lerp(GLASS_TOP, t).darkened(1.0 - gk)
		_quad_grid(P(x - hw + 0.3, Y + gy, f), Vector3(2.0 * hw - 0.6, 0, 0), Vector3(0, dh - gy, 0), 1, 3, tr, Vector3(0, 0, 1))
		if open:
			# the open bay's grille is a FAN: bronze rays from a half hub on the transom
			_fan(x, Y + gy, hw - 0.3, dh - gy, od - 0.12)
		else:
			# the shut bays' grilles: upright bronze bars only (no cross bars: never a grid of panes)
			for gx in [-1.8, -0.9, 0.0, 0.9, 1.8]:
				var bx: float = x + float(gx)
				box(bx - 0.1, bx + 0.1, Y + gy, Y + dh, bz0, bz1, bsh)
		# the bay's bronze frame: two jamb strips and a head, 0.3 proud
		for sd in [-1.0, 1.0]:
			var jx: float = x + sd * hw
			box(minf(jx, jx + sd * 0.5), maxf(jx, jx + sd * 0.5), Y, Y + dh + 0.4, od - 0.3, od, _lit("bronze_col"))
		box(x - hw, x + hw, Y + dh, Y + dh + 0.4, od - 0.3, od, _lit("bronze_col"))


## A bronze fan in the plane d = fd: N rays from (x, y0) to the rectangle x +-hw, y0 .. y0 + h, and a
## half hub. Thin quads facing south (the grille's glass is behind them).
func _fan(x: float, y0: float, hw: float, h: float, fd: float) -> void:
	var sh := _lit("bronze_col", 0.9)
	var n := Vector3(0, 0, 1)
	var rays := 9
	for i in rays:
		var a := PI * (float(i) + 0.5) / float(rays)
		var dir := Vector2(cos(a), sin(a))
		var t := INF
		if absf(dir.x) > 1e-4:
			t = minf(t, hw / absf(dir.x))
		if dir.y > 1e-4:
			t = minf(t, h / dir.y)
		var side := Vector2(-dir.y, dir.x) * 0.07
		var p0 := Vector2(x, y0) + dir * 0.9
		var p1 := Vector2(x, y0) + dir * t
		b.quad(P(p0.x - side.x, p0.y - side.y, fd), P(p0.x + side.x, p0.y + side.y, fd), P(p1.x + side.x, p1.y + side.y, fd),
			P(p1.x - side.x, p1.y - side.y, fd), sh, n)
	var hub := PackedVector3Array()
	var seg := 10
	for k in range(seg, -1, -1):
		var a2 := PI * float(seg - k) / float(seg)
		hub.append(P(x + 1.1 * cos(a2), y0 + 1.1 * sin(a2), fd))
	b.poly(hub, sh, n)
	# the fan's frame: a bronze line along the grille's head
	b.quad(P(x - hw, y0 + h - 0.18, fd), P(x + hw, y0 + h - 0.18, fd), P(x + hw, y0 + h, fd), P(x - hw, y0 + h, fd), sh, n)


func _screen() -> void:
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH
	var y0 := Y + Plan.GLASS_Y0
	var y1 := Y + Plan.PORTAL_H
	# two bronze fins each side of the column on the dark screen
	for s in [-1.0, 1.0]:
		for x in [7.0, 9.4]:
			var fx: float = s * x
			box(fx - 0.25, fx + 0.25, y0, y1, od - 0.6, od, _lit("bronze_col"))


func _column() -> void:
	var gh := Plan.GLASS_HW
	var gd := Plan.GLASS_D
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH
	var y0 := Y + Plan.GLASS_Y0
	var y1 := Plan.board_y0()
	# the column's body: its front is the glass (d -45), its sides lit glass where they show (in the
	# portal and 1 m proud of the back wall above the steps)
	var side := func(p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return Plan.DEEP
		var t := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
		return GLASS_MID.lerp(GLASS_TOP, t).darkened(0.35)
	box(-gh + 0.02, gh - 0.02, y0, y1, -gd, od, side)
	var bl := P(-gh, y0, -gd - 0.06)
	b.view_origin = bl + Vector3(0, 0, 1000.0)
	b.window(bl, P(gh, y0, -gd - 0.06), P(gh, y1, -gd - 0.06), P(-gh, y1, -gd - 0.06), {
		"color": Plan.LIT, "cols": 2, "rows": 3, "bar": 0.01, "intensity": 1.0,
		"bottom_boost": 0.5, "top_dim": 0.55, "mullion": 0.3, "fog": 0.0})


# ===========================================================================================
# the stone lintel, the torch brackets and the closing slate (pass 5: THE STONE PORTAL)

func _lintel() -> void:
	var od := -Plan.RECESS_BACK + Plan.PORTAL_DEPTH        # -40
	var phw := Plan.PORTAL_HW
	var y0 := Y + Plan.LINTEL_Y0
	var y1 := Y + Plan.LINTEL_Y1
	var inner: Array = Plan.portal_step(Plan.STEP_N - 1)   # the inner step: x +-(11 .. 13), front d -45
	var ifr: float = inner[4]
	var sh := _lit("lintel_col")
	# the beam in the opening (x +-11, from the doors to the inner step's front) ...
	box(-phw, phw, y0, y1, ifr, od, sh)
	# ... and its face (fix round: one calm STEPPED profile, two setbacks, a tone toward DEEP, so the
	# bronze plate and the fan are the focus, not a plain pale slab): the lower course 1.5 m proud
	# carries the plate, the middle course 1.0 m, the top course 0.5 m
	var iw: float = inner[1]
	var yb := y0 + 4.4
	var yc := y1 - 1.0
	box(-iw, iw, y0 - 0.6, yb, -Plan.LINTEL_D, ifr, sh)
	box(-iw + 0.5, iw - 0.5, yb, yc, -Plan.LINTEL_D + 0.5, ifr, sh)
	box(-iw + 1.0, iw - 1.0, yc, y1, -Plan.LINTEL_D + 1.0, ifr, sh)
	# a lighter edge on the lower course's outer arrises
	_edge_post(-iw, -Plan.LINTEL_D, -1.0, -1.0, y0 - 0.6, yb, EDGE_MIX * 0.5)
	_edge_post(iw, -Plan.LINTEL_D, 1.0, -1.0, y0 - 0.6, yb, EDGE_MIX * 0.5)
	# the small name on a bronze plate on the lintel's face (letters 1.5 m: the door's one name)
	var pw := Letters.width(Plan.NAME, Plan.DOOR_LETTER, {"wide": 1.2, "track": 0.3}) * 0.5 + 1.2
	var py0 := y0 + 0.9
	var py1 := py0 + Plan.DOOR_LETTER + 1.4
	box(-pw, pw, py0, py1, -Plan.LINTEL_D - 0.25, -Plan.LINTEL_D + 0.2, _lit("bronze_col", 1.2))
	Letters.emit(b, Plan.NAME, P(0.0, py0 + 0.7, -Plan.LINTEL_D - 0.29), Vector3(0, 0, 1),
		Plan.DOOR_LETTER, Plan.LIT_HOT, {"wide": 1.2, "track": 0.3})


func _torches() -> void:
	for sx in [-1.0, 1.0]:
		var x: float = sx * Plan.TORCH_X
		var face := -48.0
		var ty := Y + Plan.TORCH_Y
		var sh := _lit("bronze_col", 1.2)
		# the back plate on the step's front, a stepped bracket arm under the bowl
		box(x - 0.7, x + 0.7, ty - 2.6, ty + 0.6, face - 0.3, face + 0.1, sh)
		box(x - 0.3, x + 0.3, ty - 0.9, ty - 0.2, face - TORCH_ARM - 0.3, face - 0.3, sh)
		box(x - 0.2, x + 0.2, ty - 2.0, ty - 0.9, face - 0.9, face - 0.3, sh)
		# the bowl: a lit lantern with dark posts, a bronze foot and cap, a small halo
		var c := _torch_c(sx)
		var h := TORCH_BOWL_HALF
		_lantern(Vector3(c.x, ty, c.z), h, TORCH_BOWL_H)
		box(x - h - 0.2, x + h + 0.2, ty - 0.25, ty, -c.z - h - 0.2, -c.z + h + 0.2, sh)
		box(x - h - 0.15, x + h + 0.15, ty + TORCH_BOWL_H, ty + TORCH_BOWL_H + 0.3, -c.z - h - 0.15, -c.z + h + 0.15, sh)
		_halo(c, 2.2, Plan.LIT, 0.3)


## THE CLOSING SLATE (lore): a dark slate on a bronze easel by the open door, the day's closing prices
## chalked on it (letters 0.42 m). The exchange posts the close for the street before the presses run.
func _slate() -> void:
	var x := SLATE_AT.x
	var d := SLATE_AT.y
	var sh := _lit("bronze_col", 1.3)
	# two legs and a back strut
	for sx in [-0.75, 0.75]:
		box(x + sx - 0.06, x + sx + 0.06, Y, Y + 2.4, d - 0.06, d + 0.06, sh)
	box(x - 0.06, x + 0.06, Y, Y + 2.2, d + 0.5, d + 0.62, sh)
	# the slate: 1.9 x 1.4, its frame
	box(x - 0.95, x + 0.95, Y + 0.95, Y + 2.35, d - 0.14, d - 0.06, _lit("slate_col", 0.6))
	var lines := ["CLOSE", "GOLD 112", "AUREL 41", "STEEL 9"]
	var hh := [0.26, 0.2, 0.2, 0.2]
	var yy := Y + 2.0
	for i in lines.size():
		Letters.emit(b, lines[i], P(x, yy, d - 0.16), Vector3(0, 0, 1), hh[i], CHALK, {"wide": 1.0, "track": 0.25})
		yy -= 0.3


## The wall grazers' bronze troughs (their light: _sources()) with a thin lit lip.
func _grazers() -> void:
	for sx in [-1.0, 1.0]:
		var x: float = sx * GRAZE_X
		var d0 := -Plan.RECESS_BACK - 1.2
		box(x - GRAZE_HW, x + GRAZE_HW, Y, Y + 0.7, d0, -Plan.RECESS_BACK, _lit("bronze_col"))
		b.quad(P(x - GRAZE_HW + 0.2, Y + 0.72, d0 + 0.85), P(x + GRAZE_HW - 0.2, Y + 0.72, d0 + 0.85), P(x + GRAZE_HW - 0.2, Y + 0.72, -Plan.RECESS_BACK - 0.05),
			P(x - GRAZE_HW + 0.2, Y + 0.72, -Plan.RECESS_BACK - 0.05), Plan.LIT_HOT, Vector3.UP)


## The lintel: pier stone a step toward DEEP (fix round: it was the lightest stone at the door).
func lintel_col(p: Vector3, n: Vector3) -> Color:
	return pier_col(p, n).lerp(Plan.DEEP, 0.3)


func slate_col(_p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return SLATE


## A flat face cut into nu x nv quads (origin + u * i / nu + v * j / nv) so a shade's gradient shows.
func _quad_grid(o: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, shade, n: Vector3, flip := false) -> void:
	for j in nv:
		for i in nu:
			var a := o + u * (float(i) / nu) + v * (float(j) / nv)
			var bb := o + u * (float(i + 1) / nu) + v * (float(j) / nv)
			var c := o + u * (float(i + 1) / nu) + v * (float(j + 1) / nv)
			var d := o + u * (float(i) / nu) + v * (float(j + 1) / nv)
			if flip:
				b.quad(a, d, c, bb, shade, n)
			else:
				b.quad(a, bb, c, d, shade, n)


# ===========================================================================================
# the lamps

func _lantern(base: Vector3, half: float, h: float) -> void:
	var col := func(p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return Plan.DEEP
		return LANTERN_LO.lerp(LANTERN_HI, clampf((p.y - base.y) / h, 0.0, 1.0))
	var x := base.x
	var d := -base.z
	box(x - half, x + half, base.y, base.y + h, d - half, d + half, col)
	# dark corner posts so it reads as a lantern, not a lit cube
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var px: float = x + cx * half
			var pz: float = d + cz * half
			box(px - 0.15, px + 0.15, base.y, base.y + h, pz - 0.15, pz + 0.15, BRONZE)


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


# ===========================================================================================
# the lift's door at L4 (the slot is front.gd's, the gates and the cab are the lift module's)

func _lift_door() -> void:
	var lx := Plan.LIFT_X
	var lhw := Plan.LIFT_HW
	var f := -Plan.HALF_PIER
	var dh := 4.35          # the module's gate height (cab 4 + header 0.35)
	var sh := _lit("bronze_col", 1.2)
	# jamb strips (the east one narrow: the module's call lamp sits 0.55 m right of the slot)
	box(lx - lhw - 0.7, lx - lhw, Y, Y + dh + 2.0, f - 0.4, f, sh)
	box(lx + lhw, lx + lhw + 0.35, Y, Y + dh + 2.0, f - 0.4, f, sh)
	# the head: a bronze band with a lit underside strip and LIFT in small letters
	box(lx - lhw - 0.9, lx + lhw + 0.9, Y + dh, Y + dh + 2.0, f - 0.6, f, sh)
	b.quad(P(lx - lhw + 0.2, Y + dh - 0.02, f - 0.5), P(lx + lhw - 0.2, Y + dh - 0.02, f - 0.5), P(lx + lhw - 0.2, Y + dh - 0.02, f - 0.1),
		P(lx - lhw + 0.2, Y + dh - 0.02, f - 0.1), Plan.LIT_HOT, Vector3.DOWN)
	Letters.emit(b, "LIFT", P(lx, Y + dh + 0.55, f - 0.64), Vector3(0, 0, 1), 0.9, Plan.LIT_HOT, {"wide": 1.1, "track": 0.3})
