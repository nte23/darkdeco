extends RefCounted
## FRONT of scene "press" (THE COURIER): three add-ons that sit ON the body (press/regions/body.gd):
##   entrance  on the south face at Plan.entry_y(), inside Plan.entry_clear(): a doorstep ledge on two
##             stepped corbels with a rail round its open edge; three tall doors with a revolving
##             drum in the middle; the streamlined MARQUEE with THE COURIER in lit letters on its
##             fascia, a row of bulbs, and a field of lit squares under it; two stepped pylons with
##             a lit strip each; a tall lit lobby window above the marquee; a newsstand kiosk.
##             All light is painted: the doorstep floor (fine grid, vertex colours) carries the
##             door wedges, the canopy light and the figures' shadows; additive washes warm the
##             wall round the doors (press/actors/entry_people.gd stands the figures).
##   ticker    a dark housing TICKER_H tall round all four faces of tier B with rounded corners,
##             carrying the headline in dot-matrix letters (press/letters.gd); a faint warm wash
##             above and below it on the wall.
##   blades    vertical fins on the south-west and north-east corners, projecting diagonally,
##             COURIER top to bottom on both faces, a stepped head and foot, a thin lit outline.
## Flat final colours (the scene has no fog). No colliders.
##
## Frames: world x east, y up, z south (d = -z). The south face plane of tier A is z = +HALF_BODY_A;
## on the entrance, s = x and o = z - HALF_BODY_A (out from the wall).

const Plan = preload("res://press/plan.gd")
const Letters = preload("res://press/letters.gd")

# ---- entrance dimensions (m, relative to the face plane and Plan.entry_y()) --------------------
const STEP_T := 1.4          ## doorstep slab thickness
const RAIL_H := 1.05
const RAIL_MID := 0.55
const RAIL_T := 0.07
const RAIL_W := 0.07
const POST_W := 0.08
const POST_GAP := 2.0
const RAIL_IN := 0.3
const CORBEL_S := 9.0        ## corbel centres at s = +-CORBEL_S
const CORBEL_HW := 1.8
## corbel steps under the slab: [o out, depth of the step below the slab's underside]
const CORBEL_STEPS := [[7.0, 1.6], [5.2, 3.4], [3.4, 5.6], [1.8, 8.2]]
const DOOR_H := 5.2          ## doors (top of the glass)
const LINTEL_H := 0.9
const DOOR_L := [-7.2, -3.4] ## the left door's s range (the right one mirrors it)
const DRUM_R := 2.4          ## revolving door drum radius
const DRUM_SEGS := 24
const PYLON := [9.2, 12.8]   ## pylon s range (both sides)
const PYLON_H := 24.0
const PYLON_O := 2.4
const LOBBY_HW := 7.0        ## the tall lobby window above the marquee
const LOBBY_Y0 := 11.0
const LOBBY_Y1 := 21.5
const FASCIA_H := 2.8
const MARQ_R := 3.2          ## rounded front corners
const KIOSK := [10.4, 14.0, 3.0, 6.2]   ## s0, s1, o0, o1
const KIOSK_H := 2.5

# ---- ticker ------------------------------------------------------------------------------------
const TICK_PITCH := 0.5
const TICK_DOT := 0.7        ## dot size as a fraction of the pitch
## The headline loop, read south -> east -> north -> west round the band (at offset 0 the south
## face shows the first 27 characters). Longer than the band (656 columns), so no headline shows
## twice at once.
const TICK_LOOP := " * MURDER AT THE CASINO *  POLICE BAFFLED * RAIN TONIGHT * DOCK STRIKE ENDS * WITNESS VANISHES * EXTRA! * THE COURIER * NIGHT FINAL *  "

# ---- blade signs ---------------------------------------------------------------------------------
const BLADE_T := 1.2         ## fin thickness
const BLADE_IN := 1.5        ## the fin runs this far into the corner
const BLADE_WIDE := 0.9
const BLADE_GAP := 1.6
const BLADE_FOOT := 5.0
const BLADE_PAD := 1.6       ## panel margin above / below the letters

# ---- colours (final) -----------------------------------------------------------------------------
const WALL := Plan.WALL
const WALL_X := Plan.WALL_X
const PIER := Plan.PIER
const DEEP := Plan.DEEP
const LIT := Plan.LIT
const LIT_HOT := Plan.LIT_HOT
const STONE_LO := Color("#24343b")     ## unlit stone of the add-ons, teal, readable
const STONE_SIDE := Color("#1b2a30")
const FLOOR := Color("#2c3c42")
const SOFFIT_DARK := Color("#1a2328")
const WASH_HOT := Color("#f2b465")
const WASH_MID := Color("#b97f45")
const WASH_FAR := Color("#634a34")
const SHADOW := Color("#1d2226")
const RAIL_COL := Color("#7a6142")
const RAIL_FAR := Color("#4a4a42")
const GLASS_HOT := Color("#f6c27a")
const GLASS_MID := Color("#d8944c")
const GLASS_TOP := Color("#8a5a30")
const MULLION := Color("#2a1f15")
const FASCIA := Color("#18242a")
const SOFFIT_LIT := Color("#b47a40")
const SOFFIT_EDGE := Color("#6a4a2e")
const PAPER := Color("#d9c49a")
const PAPER_SHADE := Color("#9c8762")
const INK := Color("#3a2c20")
const KIOSK_COL := Color("#1f3036")
const TICK_HOUSE := Color("#1a252b")
const TICK_LIP := Color("#34464e")
const TICK_PANEL := Color("#0e1418")
const TICK_OFF := Color("#211a14")
const BLADE_PANEL := Color("#152027")
const BLADE_EDGE := Color("#2a3b43")

## figures on the doorstep (press/actors/entry_people.gd reads this): [s, o, yaw]
const FIGURES := [[-5.0, 1.5, 0.12], [-10.9, 5.0, 1.25], [-9.5, 5.5, -1.95], [8.9, 4.7, 1.5708]]

var b
var H := 48.0
var Y := 244.0
var HB := 42.0


func build(p_b) -> void:
	b = p_b
	b.light = 0.0
	b.fog = 1.0
	H = Plan.HALF_BODY_A
	HB = Plan.HALF_BODY_B
	Y = Plan.entry_y()
	_doorstep()
	_shadows()
	_corbels()
	_rail()
	_doors()
	_pylons()
	_lobby_window()
	_marquee()
	_kiosk()
	_wall_wash()
	_ticker()
	_blade(Vector3(-HB, 0.0, HB), Vector3(-1, 0, 1).normalized())
	_blade(Vector3(HB, 0.0, -HB), Vector3(1, 0, -1).normalized())


# =====================================================================================
# helpers
# =====================================================================================

## Point on the entrance frame (south face of tier A).
func W(s: float, o: float, y: float) -> Vector3:
	return Vector3(s, y, H + o)


## Closed axis-aligned box in world x / y / z. cols: "s" (+z face), "n", "e", "w", "top", "bot";
## each a Color or a shade Callable; a missing key falls back to "side" / "all".
func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, cols: Dictionary) -> void:
	var all = cols.get("all", STONE_LO)
	var side = cols.get("side", all)
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), cols.get("s", all), Vector3(0, 0, 1))
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), cols.get("n", all), Vector3(0, 0, -1))
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), cols.get("e", side), Vector3(1, 0, 0))
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), cols.get("w", side), Vector3(-1, 0, 0))
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), cols.get("top", DEEP), Vector3.UP)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), cols.get("bot", DEEP), Vector3.DOWN)


## Box on the entrance frame: s, o (out from the wall, the back face sits in the wall), y.
func _ebox(s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, cols: Dictionary) -> void:
	_box(s0, s1, y0, y1, H + o0, H + o1, cols)


## A flat quad on the entrance frame facing out (+z), s0..s1, y0..y1 at o.
func _eface(s0: float, s1: float, y0: float, y1: float, o: float, col) -> void:
	b.quad(W(s0, o, y0), W(s1, o, y0), W(s1, o, y1), W(s0, o, y1), col, Vector3(0, 0, 1))


## Additive grid over a rectangle on a plane: origin + u * (0..lu) + v * (0..lv), n cells, the
## strength (alpha) per vertex from k.call(point) (0..1), colour col.
func _wash_grid(origin: Vector3, u: Vector3, v: Vector3, lu: float, lv: float, nu: int, nv: int, col: Color, k: Callable, inten := 1.0) -> void:
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := origin + u * (lu * float(i) / float(nu)) + v * (lv * float(j) / float(nv))
			row.append([p, clampf(float(k.call(p)), 0.0, 1.0)])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.004:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(col.r, col.g, col.b, float(e[1])))
			b.glow_poly(pts, cs, inten, 0.0)


static func _smooth(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# =====================================================================================
# painted light of the entrance
# =====================================================================================

## Light on the doorstep floor (0..1) at (s, o): the canopy's soft light plus three wedges from the
## doors, the figures' shadows cut out of it.
func _floor_k(s: float, o: float) -> float:
	var mw := Plan.MARQUEE_W * 0.5
	var can := 0.42 * _smooth((mw + 1.0 - absf(s)) / 6.0) * _smooth((Plan.MARQUEE_OUT + 1.0 - o) / 4.0)
	var door := 0.0
	for src in [[(DOOR_L[0] + DOOR_L[1]) * 0.5, (DOOR_L[1] - DOOR_L[0]) * 0.5], [0.0, DRUM_R], [-(DOOR_L[0] + DOOR_L[1]) * 0.5, (DOOR_L[1] - DOOR_L[0]) * 0.5]]:
		var sx: float = src[0]
		var hw: float = src[1]
		var spread := hw + o * 0.45
		var lat := absf(s - sx) / spread
		var a := _smooth((1.0 - lat) / 0.35)
		var r := pow(clampf(1.0 - o / 9.0, 0.0, 1.0), 1.3)
		door = maxf(door, a * r)
	# the kiosk's open side throws a small pool to the west
	var kd := Vector2((s - KIOSK[0]) / 3.0, (o - (KIOSK[2] + KIOSK[3]) * 0.5) / 2.2).length()
	var kio := 0.45 * _smooth(1.0 - kd) if s < KIOSK[0] + 0.1 else 0.0
	return clampf(can + 0.85 * door + kio, 0.0, 1.0)


## The figures' shadows: crisp tapered streaks on the floor, thrown away from the door behind
## each figure, darkest at the feet and fading toward the end.
func _shadows() -> void:
	for f in FIGURES:
		var fs: float = f[0]
		var fo: float = f[1]
		var src := Vector2(clampf(fs, -6.0, 6.0), -0.5)
		var dir := (Vector2(fs, fo) - src).normalized()
		var side := Vector2(-dir.y, dir.x)
		var ln := 2.2 + 0.35 * Vector2(fs, fo).distance_to(src)
		var base := Vector2(fs, fo)
		# the streak ends at the doorstep's edge and at the kiosk (it stays on the floor)
		var tc := 0.0
		while tc < ln:
			var q := base + dir * tc
			var in_kiosk := q.x > KIOSK[0] - 0.05 and q.x < KIOSK[1] and q.y > KIOSK[2] and q.y < KIOSK[3]
			if absf(q.x) > Plan.DOORSTEP_W * 0.5 - 0.35 or q.y > Plan.DOORSTEP_OUT - 0.35 or in_kiosk:
				break
			tc += 0.05
		ln = maxf(tc, 0.5)
		var n := 10
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var ts: Array = []
		for i in n + 1:
			var t := float(i) / float(n)
			# two legs read as one streak: wide at the feet, the shoulders a little wider, the
			# hat a small round end
			var w := 0.2 + 0.08 * sin(PI * clampf(t * 1.25, 0.0, 1.0))
			if t > 0.82:
				w = 0.13 * sqrt(maxf(0.0, 1.0 - pow((t - 0.82) / 0.18, 2.0))) + 0.02
			var c := base + dir * (t * ln - 0.12)
			left.append(c + side * w)
			right.append(c - side * w)
			ts.append(t)
		var y := Y + 0.012
		for i in n:
			var a0: Vector2 = left[i]
			var a1: Vector2 = left[i + 1]
			var b1: Vector2 = right[i + 1]
			var b0: Vector2 = right[i]
			var col := func(p: Vector3, _n: Vector3) -> Color:
				var t := clampf((Vector2(p.x, p.z - H) - base).dot(dir) / ln, 0.0, 1.0)
				var k := _floor_k(p.x, p.z - H)
				return _ramp(k).lerp(SHADOW, lerpf(0.85, 0.45, t))
			b.quad(W(a0.x, a0.y, y), W(a1.x, a1.y, y), W(b1.x, b1.y, y), W(b0.x, b0.y, y), col, Vector3.UP)


func _ramp(k: float) -> Color:
	if k < 0.35:
		return FLOOR.lerp(WASH_FAR, k / 0.35)
	if k < 0.7:
		return WASH_FAR.lerp(WASH_MID, (k - 0.35) / 0.35)
	return WASH_MID.lerp(WASH_HOT, (k - 0.7) / 0.3)


func _floor_col(p: Vector3, _n: Vector3) -> Color:
	var s := p.x
	var o := p.z - H
	return _ramp(_floor_k(s, o))


## Light on a solid of the entrance (pylons, corbel tops, kiosk sides) at p with normal n: the
## doors (low, behind) and the canopy (above, in front of the wall).
func _lit(base: Color, gain := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		var k := _solid_k(p, n) * gain
		return _ramp_from(base, k)


func _ramp_from(base: Color, k: float) -> Color:
	k = clampf(k, 0.0, 1.0)
	if k < 0.5:
		return base.lerp(WASH_FAR, k / 0.5)
	return WASH_FAR.lerp(WASH_MID, (k - 0.5) / 0.5)


func _solid_k(p: Vector3, n: Vector3) -> float:
	var y := p.y - Y
	var o := p.z - H
	var mw := Plan.MARQUEE_W * 0.5
	var k := 0.0
	# under the canopy: lit from the soffit above and the doors behind
	if y < Plan.MARQUEE_Y:
		var src := Vector3(clampf(p.x, -mw, mw), Y + Plan.MARQUEE_Y, H + Plan.MARQUEE_OUT * 0.5)
		var v := src - p
		var face := clampf(n.dot(v.normalized()), 0.0, 1.0)
		k = (0.12 + 0.6 * face) * _smooth(1.0 - (absf(p.x) - mw) / 4.0)
		var dv := Vector3(0.0, Y + 2.5, H) - p
		var dk := _smooth(1.0 - dv.length() / 13.0) * clampf(n.dot(dv.normalized()) * 1.2, 0.0, 1.0)
		k = maxf(k * 0.75, dk)
	else:
		# above the canopy: the lobby window and the marquee top's uplight
		var up := _smooth(1.0 - (y - Plan.MARQUEE_Y - FASCIA_H) / 7.0) * 0.5
		var wv := Vector3(0.0, Y + (LOBBY_Y0 + LOBBY_Y1) * 0.5, H) - p
		var win := _smooth(1.0 - (absf(p.x) - LOBBY_HW) / 6.0) * _smooth(1.0 - (absf(wv.y) - 5.0) / 5.0) * 0.55
		k = maxf(up, win * clampf(n.dot(wv.normalized()) + 0.4, 0.0, 1.0))
	if o < -0.01:
		k = 0.0
	return k


# =====================================================================================
# doorstep, corbels, rail
# =====================================================================================

func _doorstep() -> void:
	var hw := Plan.DOORSTEP_W * 0.5
	var out := Plan.DOORSTEP_OUT
	var yb := Y - STEP_T
	# top: a fine grid so the vertex colours carry the light and the shadows
	var ns := int(ceil(hw * 2.0 / 0.25))
	var no := int(ceil(out / 0.25))
	var fc := Callable(self, "_floor_col")
	for i in ns:
		for j in no:
			var s0 := -hw + hw * 2.0 * float(i) / float(ns)
			var s1 := -hw + hw * 2.0 * float(i + 1) / float(ns)
			var o0 := out * float(j) / float(no)
			var o1 := out * float(j + 1) / float(no)
			b.quad(W(s0, o0, Y), W(s1, o0, Y), W(s1, o1, Y), W(s0, o1, Y), fc, Vector3.UP)
	# fascia: a warm lit lip on top (it catches the canopy), the band below in stone, lit on top
	var lip := 0.18
	var fas := func(p: Vector3, _n: Vector3) -> Color:
		var k := _smooth(1.0 - absf(p.x) / (hw + 4.0)) * 0.55 * clampf((p.y - yb) / STEP_T, 0.0, 1.0)
		return _ramp_from(STONE_LO, k)
	_eface(-hw, hw, Y - lip, Y, out, WASH_MID)
	_eface(-hw, hw, yb, Y - lip, out, fas)
	for sg in [-1.0, 1.0]:
		var sx: float = hw * sg
		b.quad(W(sx, 0.0, yb), W(sx, out, yb), W(sx, out, Y), W(sx, 0.0, Y), STONE_SIDE, Vector3(sg, 0, 0))
	b.quad(W(-hw, 0.0, yb), W(hw, 0.0, yb), W(hw, out, yb), W(-hw, out, yb), SOFFIT_DARK, Vector3.DOWN)
	# back face (in the wall: closes the shell)
	b.quad(W(-hw, 0.0, yb), W(hw, 0.0, yb), W(hw, 0.0, Y), W(-hw, 0.0, Y), DEEP, Vector3(0, 0, -1))


func _corbels() -> void:
	var yb := Y - STEP_T
	for sg in [-1.0, 1.0]:
		var cs: float = CORBEL_S * sg
		var prev := 0.0
		for k in CORBEL_STEPS.size():
			var st: Array = CORBEL_STEPS[k]
			var o1: float = st[0]
			var drop: float = st[1]
			var w := CORBEL_HW + 0.25 * float(k)
			var front := func(p: Vector3, _n: Vector3) -> Color:
				# the steps fade into shadow downward; the top one keeps a breath of the canopy light
				var t := clampf((yb - p.y) / 11.0, 0.0, 1.0)
				return PIER.lerp(STONE_SIDE, t)
			_ebox(cs - w, cs + w, 0.0, o1, yb - drop, yb - prev, {"s": front, "side": STONE_SIDE, "top": STONE_LO, "bot": DEEP, "n": DEEP})
			prev = drop


func _rail() -> void:
	var hw := Plan.DOORSTEP_W * 0.5 - RAIL_IN
	var ro := Plan.DOORSTEP_OUT - RAIL_IN
	var pts := [W(-hw, -0.05, Y), W(-hw, ro, Y), W(hw, ro, Y), W(hw, -0.05, Y)]
	# in the open world the store's bridge (station/plan.gd BRIDGE_HW 7.5, its rails 0.15 in) lands
	# here: the front run opens over the bridge's walkable width, with a post at each side
	# the west side opens next to the wall: the foot's gallery from the lift joins the doorstep there
	# (press/regions/foot_shared.gd, Plan.FOOT_GALLERY_OUT)
	var wo := W(-hw, Plan.FOOT_GALLERY_OUT, Y)
	var runs: Array = [[wo, pts[1], pts[2], pts[3]]]
	var feet: Array = [wo, pts[1], pts[2]]
	if preload("res://scripts/sim.gd").scene == "openworld":
		var gap := 7.35
		runs = [[wo, pts[1], W(-gap, ro, Y)], [W(gap, ro, Y), pts[2], pts[3]]]
		feet.append_array([W(-gap, ro, Y), W(gap, ro, Y)])
	for run: Array in runs:
		for h in [RAIL_H, RAIL_MID]:
			for i in run.size() - 1:
				_bar(run[i], run[i + 1], Y + h - RAIL_T, Y + h)
		for i in run.size() - 1:
			var p: Vector3 = run[i]
			var q: Vector3 = run[i + 1]
			var m := int(floor(p.distance_to(q) / POST_GAP))
			for k in range(1, m + 1):
				feet.append(p.lerp(q, float(k) / float(m + 1)))
	for c: Vector3 in feet:
		var rc := _rail_col(c)
		_box(c.x - POST_W * 0.5, c.x + POST_W * 0.5, Y, Y + RAIL_H - RAIL_T, c.z - POST_W * 0.5, c.z + POST_W * 0.5, {"all": rc, "top": rc, "bot": rc})


func _rail_col(p: Vector3) -> Color:
	var k := _smooth(1.0 - (absf(p.x) - 4.0) / 12.0)
	return RAIL_FAR.lerp(RAIL_COL, k)


## A thin straight horizontal bar from p to q, heights ya..yb, closed.
func _bar(p: Vector3, q: Vector3, ya: float, yb: float) -> void:
	var d := Vector3(q.x - p.x, 0.0, q.z - p.z)
	if d.length() < 0.001:
		return
	d = d.normalized()
	var nn := Vector3(-d.z, 0.0, d.x) * (RAIL_W * 0.5)
	var ext := d * (RAIL_W * 0.5)
	var a := Vector3(p.x, 0.0, p.z) - ext
	var c := Vector3(q.x, 0.0, q.z) + ext
	var up := Vector3.UP
	var P := [a + nn, c + nn, c - nn, a - nn]
	var nd := nn.normalized()
	var col := func(pp: Vector3, _n: Vector3) -> Color:
		return _rail_col(pp)
	b.quad(P[0] + up * ya, P[1] + up * ya, P[1] + up * yb, P[0] + up * yb, col, nd)
	b.quad(P[3] + up * ya, P[2] + up * ya, P[2] + up * yb, P[3] + up * yb, col, -nd)
	b.quad(P[0] + up * yb, P[1] + up * yb, P[2] + up * yb, P[3] + up * yb, col, Vector3.UP)
	b.quad(P[0] + up * ya, P[1] + up * ya, P[2] + up * ya, P[3] + up * ya, col, Vector3.DOWN)
	b.quad(P[1] + up * ya, P[2] + up * ya, P[2] + up * yb, P[1] + up * yb, col, d)
	b.quad(P[0] + up * ya, P[3] + up * ya, P[3] + up * yb, P[0] + up * yb, col, -d)


# =====================================================================================
# doors: two double doors and the revolving drum, under a lintel
# =====================================================================================

func _glass_col(y0: float, y1: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
		if t < 0.45:
			return GLASS_HOT.lerp(GLASS_MID, t / 0.45)
		return GLASS_MID.lerp(GLASS_TOP, (t - 0.45) / 0.55)


func _doors() -> void:
	var y1 := Y + DOOR_H
	var gl := _glass_col(Y, y1 + 0.6)
	var jamb := _lit(STONE_LO, 1.1)
	# lintel over all three openings, and the jambs between them
	var s_out := -DOOR_L[0] + 0.9
	_ebox(-s_out, s_out, 0.0, 0.5, y1, y1 + LINTEL_H, {"s": jamb, "side": jamb, "top": STONE_LO, "bot": WASH_FAR})
	for sg in [-1.0, 1.0]:
		var sa: float = DOOR_L[0] * sg
		var sb: float = DOOR_L[1] * sg
		# outer jamb, inner jamb (to the drum)
		_ebox(minf(sa, sa - 0.9 * sg), maxf(sa, sa - 0.9 * sg), 0.0, 0.5, Y, y1, {"s": jamb, "side": WASH_MID, "top": STONE_LO})
		_ebox(minf(sb, -DRUM_R * sg), maxf(sb, -DRUM_R * sg), 0.0, 0.5, Y, y1, {"s": jamb, "side": WASH_MID, "top": STONE_LO})
		# the glass, recessed in the jambs
		var s0 := minf(sa, sb)
		var s1 := maxf(sa, sb)
		_eface(s0, s1, Y, y1, 0.08, gl)
		# leaves: frame, centre stile, push rail, a transom bar
		var sm := (s0 + s1) * 0.5
		_mull(Vector2(sm, Y), Vector2(sm, y1), 0.16)
		_mull(Vector2(s0 + 0.08, Y), Vector2(s0 + 0.08, y1), 0.16)
		_mull(Vector2(s1 - 0.08, Y), Vector2(s1 - 0.08, y1), 0.16)
		_mull(Vector2(s0, Y + 0.12), Vector2(s1, Y + 0.12), 0.22)
		_mull(Vector2(s0, Y + 1.05), Vector2(s1, Y + 1.05), 0.08)
		_mull(Vector2(s0, Y + 3.7), Vector2(s1, Y + 3.7), 0.12)
		_mull(Vector2(s0, y1 - 0.08), Vector2(s1, y1 - 0.08), 0.16)
	_drum(y1)


func _mull(p: Vector2, q: Vector2, w: float) -> void:
	var o := 0.12
	var d := (q - p).normalized()
	var nn := Vector2(-d.y, d.x) * w * 0.5
	b.quad(W(p.x - nn.x, o, p.y - nn.y), W(q.x - nn.x, o, q.y - nn.y), W(q.x + nn.x, o, q.y + nn.y), W(p.x + nn.x, o, p.y + nn.y), MULLION, Vector3(0, 0, 1))


## The revolving door: a half drum of glass out of the wall, a dark canopy disc over it, the frame
## posts and one wing seen through the glass.
func _drum(y1: float) -> void:
	var r := DRUM_R
	var gl := _glass_col(Y, y1 + 0.6)
	var n := DRUM_SEGS
	for i in n:
		var a0 := PI * float(i) / float(n)
		var a1 := PI * float(i + 1) / float(n)
		var am := (a0 + a1) * 0.5
		var p0 := W(r * cos(a0), r * sin(a0), Y)
		var p1 := W(r * cos(a1), r * sin(a1), Y)
		b.quad(p0, p1, p1 + Vector3.UP * DOOR_H, p0 + Vector3.UP * DOOR_H, gl, Vector3(cos(am), 0, sin(am)))
	# the wing (a dark plane through the axis, seen through the glass) and the frame posts
	var wa := deg_to_rad(62.0)
	for a in [0.0, deg_to_rad(45.0), PI * 0.5, deg_to_rad(135.0), PI]:
		var cc := W((r + 0.02) * cos(a), (r + 0.02) * sin(a), Y)
		var t := Vector3(-sin(a), 0, cos(a)) * 0.09
		var nrm := Vector3(cos(a), 0, sin(a))
		b.quad(cc - t, cc + t, cc + t + Vector3.UP * DOOR_H, cc - t + Vector3.UP * DOOR_H, MULLION, nrm)
	var wc := W(0.0, 0.0, Y)
	var we := W(r * cos(wa) * 0.97, r * sin(wa) * 0.97, Y)
	var wn := Vector3(-sin(wa), 0, cos(wa))
	b.quad(wc, we, we + Vector3.UP * DOOR_H, wc + Vector3.UP * DOOR_H, Color("#4a3320"), wn if wn.z > 0.0 else -wn)
	# canopy disc: a closed half cylinder slab, its rim lit a little by the soffit
	var rc := r + 0.35
	var ya := y1
	var yb := y1 + 0.55
	for i in n:
		var a0 := PI * float(i) / float(n)
		var a1 := PI * float(i + 1) / float(n)
		var am := (a0 + a1) * 0.5
		var p0 := W(rc * cos(a0), rc * sin(a0), ya)
		var p1 := W(rc * cos(a1), rc * sin(a1), ya)
		b.quad(p0, p1, p1 + Vector3.UP * (yb - ya), p0 + Vector3.UP * (yb - ya), WASH_FAR, Vector3(cos(am), 0, sin(am)))
		b.tri(W(0, 0, yb), W(rc * cos(a0), rc * sin(a0), yb), W(rc * cos(a1), rc * sin(a1), yb), STONE_LO, Vector3.UP)
		b.tri(W(0, 0, ya), W(rc * cos(a0), rc * sin(a0), ya), W(rc * cos(a1), rc * sin(a1), ya), DEEP, Vector3.DOWN)
	# the glass drum's floor ring and roof inside are hidden by the slab and the disc


# =====================================================================================
# pylons and the lobby window
# =====================================================================================

func _pylons() -> void:
	for sg in [-1.0, 1.0]:
		var s0: float = minf(PYLON[0] * sg, PYLON[1] * sg)
		var s1: float = maxf(PYLON[0] * sg, PYLON[1] * sg)
		var sm := (s0 + s1) * 0.5
		var hw := (s1 - s0) * 0.5
		var lit := _lit(PIER, 1.0)
		var lit_side := _lit(STONE_SIDE, 1.1)
		# three stepped stages: full, then narrower and shallower toward the top
		var stages := [[hw, PYLON_O, 0.0, PYLON_H - 4.0], [hw - 0.5, PYLON_O - 0.6, PYLON_H - 4.0, PYLON_H - 1.8], [hw - 1.0, PYLON_O - 1.2, PYLON_H - 1.8, PYLON_H]]
		for st in stages:
			var w: float = st[0]
			_ebox(sm - w, sm + w, 0.0, float(st[1]), Y + float(st[2]), Y + float(st[3]), {"s": lit, "side": lit_side, "top": STONE_LO, "bot": DEEP, "n": DEEP})
		# the vertical lit strip in a dark slot on the front, running up through every stage
		var sy0 := Y + 1.2
		var sy1 := Y + PYLON_H - 0.8
		var strip := func(p: Vector3, _n: Vector3) -> Color:
			var t := clampf((p.y - sy0) / (sy1 - sy0), 0.0, 1.0)
			return LIT_HOT.lerp(LIT, t * 0.6)
		for k in stages.size():
			var st: Array = stages[k]
			var ya: float = maxf(Y + float(st[2]), sy0)
			var yb: float = minf(Y + float(st[3]), sy1)
			if yb <= ya:
				continue
			_eface(sm - 0.55, sm + 0.55, ya, yb, float(st[1]) + 0.02, DEEP)
			_eface(sm - 0.3, sm + 0.3, ya, yb, float(st[1]) + 0.04, strip)


func _lobby_window() -> void:
	var y0 := Y + LOBBY_Y0
	var y1 := Y + LOBBY_Y1
	var hw := LOBBY_HW
	# stepped top: the glass outline
	var outline := PackedVector2Array([Vector2(-hw, y0), Vector2(hw, y0), Vector2(hw, y1 - 2.4), Vector2(hw - 1.6, y1 - 2.4),
		Vector2(hw - 1.6, y1 - 1.2), Vector2(hw - 3.2, y1 - 1.2), Vector2(hw - 3.2, y1), Vector2(-hw + 3.2, y1),
		Vector2(-hw + 3.2, y1 - 1.2), Vector2(-hw + 1.6, y1 - 1.2), Vector2(-hw + 1.6, y1 - 2.4), Vector2(-hw, y1 - 2.4)])
	# surround: a dark frame 0.5 proud, one step wider than the glass, closed
	var fr := 0.6
	var frame := PackedVector2Array()
	for v in [Vector2(-hw - fr, y0 - fr), Vector2(hw + fr, y0 - fr), Vector2(hw + fr, y1 - 2.4 + fr), Vector2(hw - 1.6 + fr, y1 - 2.4 + fr),
		Vector2(hw - 1.6 + fr, y1 - 1.2 + fr), Vector2(hw - 3.2 + fr, y1 - 1.2 + fr), Vector2(hw - 3.2 + fr, y1 + fr), Vector2(-hw + 3.2 - fr, y1 + fr),
		Vector2(-hw + 3.2 - fr, y1 - 1.2 + fr), Vector2(-hw + 1.6 - fr, y1 - 1.2 + fr), Vector2(-hw + 1.6 - fr, y1 - 2.4 + fr), Vector2(-hw - fr, y1 - 2.4 + fr)]:
		frame.append(v)
	_prism_s(frame, 0.0, 0.35, _lit(STONE_LO, 1.2), STONE_SIDE)
	var gl := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
		var c := GLASS_MID.lerp(GLASS_TOP, pow(t, 0.8))
		return c.lerp(GLASS_HOT, _smooth(1.0 - t / 0.25) * 0.6)
	var pts := PackedVector3Array()
	for v in outline:
		pts.append(W(v.x, 0.38, v.y))
	b.poly(pts, gl, Vector3(0, 0, 1))
	# mullions: verticals every 1.75 m, horizontals every 2.1 m, a heavier centre post
	var ox := 0.4
	var x := -hw + 1.75
	while x < hw - 0.1:
		var top := y1 if absf(x) < hw - 3.2 else (y1 - 1.2 if absf(x) < hw - 1.6 else y1 - 2.4)
		_mullw(Vector2(x, y0), Vector2(x, top), 0.22 if absf(x) < 0.1 else 0.12, ox)
		x += 1.75
	var y := y0 + 2.1
	while y < y1 - 0.2:
		var lim := hw if y < y1 - 2.4 else (hw - 1.6 if y < y1 - 1.2 else hw - 3.2)
		_mullw(Vector2(-lim, y), Vector2(lim, y), 0.12, ox)
		y += 2.1


func _mullw(p: Vector2, q: Vector2, w: float, o: float) -> void:
	var d := (q - p).normalized()
	var nn := Vector2(-d.y, d.x) * w * 0.5
	b.quad(W(p.x - nn.x, o, p.y - nn.y), W(q.x - nn.x, o, q.y - nn.y), W(q.x + nn.x, o, q.y + nn.y), W(p.x + nn.x, o, p.y + nn.y), MULLION, Vector3(0, 0, 1))


## Prism of a polygon (s, y) on the entrance frame, from o0 to o1, front cap at o1, sides (no back).
func _prism_s(poly: PackedVector2Array, o0: float, o1: float, front, side) -> void:
	var n := poly.size()
	var area := 0.0
	for i in n:
		area += poly[i].x * poly[(i + 1) % n].y - poly[(i + 1) % n].x * poly[i].y
	var sgn := 1.0 if area > 0.0 else -1.0
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		var dv := p1 - p0
		if dv.length() < 1e-5:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized() * sgn
		var c = side
		if n2.y > 0.7:
			c = STONE_LO
		b.quad(W(p0.x, o0, p0.y), W(p1.x, o0, p1.y), W(p1.x, o1, p1.y), W(p0.x, o1, p0.y), c, Vector3(n2.x, n2.y, 0))
	var pts := PackedVector3Array()
	for v in poly:
		pts.append(W(v.x, o1, v.y))
	b.poly(pts, front, Vector3(0, 0, 1))


# =====================================================================================
# the marquee
# =====================================================================================

## The canopy's plan outline (s, o), from the wall at the west round the front to the wall east.
func _marq_outline(inset: float) -> PackedVector2Array:
	var hw := Plan.MARQUEE_W * 0.5 - inset
	var out := Plan.MARQUEE_OUT - inset
	var r := MARQ_R
	var pts := PackedVector2Array([Vector2(-hw, 0.0)])
	var n := 12
	for i in n + 1:
		var a := PI - PI * 0.5 * float(i) / float(n)
		pts.append(Vector2(-hw + r + r * cos(a), out - r + r * sin(a)))
	for i in n + 1:
		var a := PI * 0.5 - PI * 0.5 * float(i) / float(n)
		pts.append(Vector2(hw - r + r * cos(a), out - r + r * sin(a)))
	pts.append(Vector2(hw, 0.0))
	return pts


func _marquee() -> void:
	var y0 := Y + Plan.MARQUEE_Y
	var y1 := y0 + FASCIA_H
	var ol := _marq_outline(0.0)
	# fascia band round the open edge
	var fas := func(p: Vector3, _n: Vector3) -> Color:
		return FASCIA.lerp(Color("#22323a"), clampf((p.y - y0) / FASCIA_H, 0.0, 1.0))
	for i in ol.size() - 1:
		var p0: Vector2 = ol[i]
		var p1: Vector2 = ol[i + 1]
		var dv := p1 - p0
		var n2 := Vector2(dv.y, -dv.x).normalized()
		if n2.y < 0.0:
			n2 = -n2
		if absf(dv.y) > 0.99 * dv.length():
			n2 = Vector2(-1.0 if p0.x < 0.0 else 1.0, 0.0)
		b.quad(W(p0.x, p0.y, y0), W(p1.x, p1.y, y0), W(p1.x, p1.y, y1), W(p0.x, p0.y, y1), fas, Vector3(n2.x, 0, n2.y))
	# top (a flat roof in shadow) and a lower stepped crest on it, set back
	var top := PackedVector3Array()
	for v in ol:
		top.append(W(v.x, v.y, y1))
	b.poly(top, STONE_LO, Vector3.UP)
	var crest := _marq_outline(1.4)
	for i in crest.size() - 1:
		var p0: Vector2 = crest[i]
		var p1: Vector2 = crest[i + 1]
		var dv := p1 - p0
		var n2 := Vector2(dv.y, -dv.x).normalized()
		if n2.y < 0.0:
			n2 = -n2
		if absf(dv.y) > 0.99 * dv.length():
			n2 = Vector2(-1.0 if p0.x < 0.0 else 1.0, 0.0)
		b.quad(W(p0.x, p0.y, y1), W(p1.x, p1.y, y1), W(p1.x, p1.y, y1 + 0.9), W(p0.x, p0.y, y1 + 0.9), PIER, Vector3(n2.x, 0, n2.y))
	var ct := PackedVector3Array()
	for v in crest:
		ct.append(W(v.x, v.y, y1 + 0.9))
	b.poly(ct, STONE_LO, Vector3.UP)
	# soffit: a warm field brightest in the middle, the lit squares on it
	var hw := Plan.MARQUEE_W * 0.5
	var out := Plan.MARQUEE_OUT
	var sof := func(p: Vector3, _n: Vector3) -> Color:
		var u := Vector2(p.x / hw, (p.z - H - out * 0.45) / (out * 0.6)).length()
		return SOFFIT_LIT.lerp(SOFFIT_EDGE, _smooth(u - 0.25))
	var bot := PackedVector3Array()
	for v in ol:
		bot.append(W(v.x, v.y, y0))
	# a fine fan from the middle so the gradient shows
	var cen := W(0.0, out * 0.45, y0)
	for i in bot.size():
		var pa: Vector3 = bot[i]
		var pb: Vector3 = bot[(i + 1) % bot.size()]
		for k in 4:
			var t0 := float(k) / 4.0
			var t1 := float(k + 1) / 4.0
			if k == 0:
				b.tri(cen, cen.lerp(pa, t1), cen.lerp(pb, t1), sof, Vector3.DOWN)
			else:
				b.quad(cen.lerp(pa, t0), cen.lerp(pb, t0), cen.lerp(pb, t1), cen.lerp(pa, t1), sof, Vector3.DOWN)
	var pitch := 1.5
	var sq := 0.36
	var s := -hw + 1.3
	while s <= hw - 1.2:
		var o := 0.9
		while o <= out - 1.0:
			var inside := absf(s) < hw - MARQ_R or o < out - MARQ_R or Vector2(absf(s) - (hw - MARQ_R), o - (out - MARQ_R)).length() < MARQ_R - 0.9
			if inside:
				var yy := y0 - 0.03
				b.quad(W(s - sq, o - sq, yy), W(s + sq, o - sq, yy), W(s + sq, o + sq, yy), W(s - sq, o + sq, yy), LIT_HOT, Vector3.DOWN)
			o += pitch
		s += pitch
	# the name on the fascia, lit, and two rows of bulbs along the front and round the corners
	Letters.emit(b, Plan.NAME, W(0.0, out + 0.03, y0 + 0.55), Vector3(0, 0, 1), FASCIA_H - 1.1, LIT_HOT, {"wide": 1.15, "track": 0.22})
	for by in [y0 + 0.2, y1 - 0.2]:
		var bulbs := _along(ol, 0.9)
		for bp in bulbs:
			var q: Vector2 = bp[0]
			var nn: Vector2 = bp[1]
			var c := W(q.x + nn.x * 0.03, q.y + nn.y * 0.03, by)
			var t := Vector3(nn.y, 0, -nn.x) * 0.12
			b.quad(c - t - Vector3.UP * 0.12, c + t - Vector3.UP * 0.12, c + t + Vector3.UP * 0.12, c - t + Vector3.UP * 0.12, LIT_HOT, Vector3(nn.x, 0, nn.y))


## Points every step along the open part of a canopy outline (skips the wall ends), with the
## outward normal: [[point, normal], ...].
func _along(ol: PackedVector2Array, step: float) -> Array:
	var out: Array = []
	var carry := step * 0.5
	for i in range(1, ol.size() - 2):
		var p0: Vector2 = ol[i]
		var p1: Vector2 = ol[i + 1]
		var dv := p1 - p0
		var ln := dv.length()
		if ln < 1e-5:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized()
		if n2.y < 0.0:
			n2 = -n2
		var t := carry
		while t < ln:
			out.append([p0 + dv / ln * t, n2])
			t += step
		carry = t - ln
	return out


# =====================================================================================
# the newsstand kiosk
# =====================================================================================

func _kiosk() -> void:
	var s0: float = KIOSK[0]
	var s1: float = KIOSK[1]
	var o0: float = KIOSK[2]
	var o1: float = KIOSK[3]
	var y1 := Y + KIOSK_H
	var body := _lit(KIOSK_COL, 1.0)
	_ebox(s0, s1, 0.0 + o0, o1, Y, y1, {"s": body, "side": body, "n": body, "top": STONE_LO, "bot": DEEP})
	# roof slab overhanging, a sign band on it
	_ebox(s0 - 0.45, s1 + 0.35, o0 - 0.35, o1 + 0.45, y1, y1 + 0.3, {"all": STONE_SIDE, "s": WASH_FAR, "w": WASH_FAR, "top": STONE_LO, "bot": WASH_MID})
	_ebox(s0 + 0.2, s1 - 0.2, o0 + 0.3, o1 - 0.3, y1 + 0.3, y1 + 1.0, {"all": DEEP, "top": STONE_LO})
	Letters.emit(b, "NEWS", W((s0 + s1) * 0.5, o1 - 0.28, y1 + 0.42), Vector3(0, 0, 1), 0.46, LIT_HOT, {"wide": 1.1})
	Letters.emit(b, "NEWS", Vector3(s0 + 0.18, y1 + 0.42, H + (o0 + o1) * 0.5), Vector3(-1, 0, 0), 0.46, LIT_HOT, {"wide": 1.1})
	# the open side toward the doors (west): a lit opening with a counter and stacked papers
	var ya := Y + 0.95
	var yb := Y + 2.2
	var oa := o0 + 0.35
	var ob := o1 - 0.35
	var hot := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - ya) / (yb - ya), 0.0, 1.0)
		return GLASS_HOT.lerp(GLASS_MID, t)
	var sx := s0 - 0.02
	b.quad(Vector3(sx, ya, H + oa), Vector3(sx, ya, H + ob), Vector3(sx, yb, H + ob), Vector3(sx, yb, H + oa), hot, Vector3(-1, 0, 0))
	# counter ledge with paper stacks on it
	_box(s0 - 0.45, s0, ya - 0.12, ya, H + oa - 0.1, H + ob + 0.1, {"all": WASH_FAR, "top": WASH_MID, "bot": DEEP})
	var stacks := [[oa + 0.15, 0.55, 0.22], [oa + 0.85, 0.5, 0.32], [oa + 1.55, 0.55, 0.18], [oa + 2.1, 0.4, 0.26]]
	for st in stacks:
		var so: float = st[0]
		var w: float = st[1]
		var h: float = st[2]
		if so + w > ob:
			continue
		_box(s0 - 0.4, s0 - 0.05, ya, ya + h, H + so, H + so + w, {"all": PAPER_SHADE, "w": PAPER, "top": PAPER, "bot": DEEP})
		_box(s0 - 0.41, s0 - 0.04, ya + h * 0.45, ya + h * 0.55, H + so - 0.01, H + so + w + 0.01, {"all": INK, "top": INK, "bot": INK})
	# the south face: a rack of the day's papers, lit from the roof's underside, and bundles below
	var rk := func(p: Vector3, _n: Vector3) -> Color:
		return PAPER.lerp(PAPER_SHADE, clampf((y1 - p.y) / 1.6, 0.0, 1.0))
	var cols := 3
	var pw := (s1 - s0 - 0.6) / float(cols)
	for c in cols:
		for r in 2:
			var ps0 := s0 + 0.3 + float(c) * pw + 0.08
			var ps1 := ps0 + pw - 0.16
			var py1 := y1 - 0.25 - float(r) * 0.75
			var py0 := py1 - 0.62
			# a closed sheet 3 cm thick on the face, its headline bar and photo block on it
			_ebox(ps0, ps1, o1, o1 + 0.03, py0, py1, {"s": rk, "side": PAPER_SHADE, "top": PAPER, "bot": PAPER_SHADE, "n": PAPER_SHADE})
			_eface(ps0 + 0.05, ps1 - 0.05, py1 - 0.14, py1 - 0.06, o1 + 0.035, INK)
			_eface(ps0 + 0.06, ps0 + (ps1 - ps0) * 0.45, py0 + 0.1, py1 - 0.22, o1 + 0.035, PAPER_SHADE.lerp(INK, 0.4))
	# bundles of papers on the floor at the kiosk's foot (west side, tied with a dark band)
	for bd in [[o1 - 0.2, 0.0], [o1 - 0.2, 0.32], [o1 - 0.95, 0.0]]:
		var bo: float = bd[0]
		var by: float = Y + float(bd[1])
		_box(s0 - 1.05, s0 - 0.3, by, by + 0.3, H + bo - 0.55, H + bo, {"all": PAPER_SHADE, "s": PAPER, "w": PAPER, "top": PAPER, "bot": DEEP})
		_box(s0 - 0.72, s0 - 0.62, by - 0.001, by + 0.302, H + bo - 0.551, H + bo + 0.001, {"all": INK, "top": INK, "bot": INK})


# =====================================================================================
# washes on the body's wall (additive, so they blend with whatever the body paints)
# =====================================================================================

func _wall_wash() -> void:
	var mw := Plan.MARQUEE_W * 0.5
	var k := func(p: Vector3) -> float:
		var s := p.x
		var y := p.y - Y
		var v := 0.0
		if y < Plan.MARQUEE_Y:
			# under the canopy: the door light and the soffit, strongest round the doors
			var d := Vector2(s / 13.0, (y - 2.5) / 7.0).length()
			v = 0.75 * _smooth(1.0 - d) + 0.25 * _smooth((mw + 2.0 - absf(s)) / 5.0)
		else:
			# above: the marquee's uplight, and a halo round the lobby window
			var up := _smooth(1.0 - (y - Plan.MARQUEE_Y - FASCIA_H) / 6.0) * _smooth((mw + 1.0 - absf(s)) / 5.0) * 0.45
			var dx := maxf(absf(s) - LOBBY_HW, 0.0)
			var dy := maxf(maxf(LOBBY_Y0 - y, y - LOBBY_Y1), 0.0)
			var win := _smooth(1.0 - Vector2(dx, dy).length() / 6.0) * 0.4
			v = maxf(up, win)
		return v
	_wash_grid(W(-mw - 6.0, 0.06, Y), Vector3(1, 0, 0), Vector3.UP, Plan.MARQUEE_W + 12.0, Plan.ENTRY_CLEAR_H, 46, 32, LIT, k, 0.6)


# =====================================================================================
# the ticker
# =====================================================================================

## Rounded-square outline round tier B at radius r out of the wall: [[x, z, nx, nz], ...] CCW
## from above starting at the south-east corner's south end.
func _tick_outline(r: float, segs: int) -> Array:
	var out: Array = []
	var corners := [[HB, HB, 90.0], [HB, -HB, 0.0], [-HB, -HB, -90.0], [-HB, HB, -180.0]]
	for c in corners:
		for i in segs + 1:
			var a := deg_to_rad(float(c[2]) - 90.0 * float(i) / float(segs))
			out.append([float(c[0]) + r * cos(a), float(c[1]) + r * sin(a), cos(a), sin(a), Vector2(float(c[0]), float(c[1]))])
	return out


func _ticker() -> void:
	var y0 := Plan.ticker_y0()
	var y1 := y0 + Plan.TICKER_H
	var r := Plan.TICKER_OUT
	var ol := _tick_outline(r, 6)
	var n := ol.size()
	var lip := 0.5
	for i in n:
		var a: Array = ol[i]
		var c: Array = ol[(i + 1) % n]
		var pa := Vector3(a[0], 0, a[1])
		var pc := Vector3(c[0], 0, c[1])
		var nm := Vector3(float(a[2]) + float(c[2]), 0, float(a[3]) + float(c[3])).normalized()
		if (pc - pa).length() > 5.0:
			nm = Vector3(-(pc - pa).z, 0, (pc - pa).x).normalized()
			if nm.dot(pa) < 0.0:
				nm = -nm
		var up := Vector3.UP
		# lips top and bottom, the housing between (the display panel goes on top of it)
		b.quad(pa + up * y0, pc + up * y0, pc + up * (y0 + lip), pa + up * (y0 + lip), TICK_LIP, nm)
		b.quad(pa + up * (y1 - lip), pc + up * (y1 - lip), pc + up * y1, pa + up * y1, TICK_LIP, nm)
		b.quad(pa + up * (y0 + lip), pc + up * (y0 + lip), pc + up * (y1 - lip), pa + up * (y1 - lip), TICK_HOUSE, nm)
		# top and bottom rings back to the wall (into the corner for the arc points)
		var ia: Vector2 = a[4] * 0.995 if (pc - pa).length() < 5.0 else _foot(a)
		var ic: Vector2 = c[4] * 0.995 if (pc - pa).length() < 5.0 else _foot(c)
		var qa := Vector3(ia.x, 0, ia.y)
		var qc := Vector3(ic.x, 0, ic.y)
		b.quad(qa + up * y1, pa + up * y1, pc + up * y1, qc + up * y1, STONE_LO, Vector3.UP)
		b.quad(qa + up * y0, pa + up * y0, pc + up * y0, qc + up * y0, DEEP, Vector3.DOWN)
	# a thin lit line under the top lip on every face
	for f in 4:
		var fr := _face_frame(f)
		var e: Vector3 = fr[0]
		var rt: Vector3 = fr[1]
		var nn: Vector3 = fr[2]
		var c0 := e + nn * (r + 0.015) - rt * HB + Vector3.UP * (y1 - lip - 0.12)
		var c1 := e + nn * (r + 0.015) + rt * HB + Vector3.UP * (y1 - lip - 0.12)
		b.quad(c0, c1, c1 + Vector3.UP * 0.08, c0 + Vector3.UP * 0.08, LIT, nn)
		var d0 := e + nn * (r + 0.015) - rt * HB + Vector3.UP * (y0 + lip + 0.04)
		var d1 := e + nn * (r + 0.015) + rt * HB + Vector3.UP * (y0 + lip + 0.04)
		b.quad(d0, d1, d1 + Vector3.UP * 0.08, d0 + Vector3.UP * 0.08, LIT, nn)
		# the dark display panel and the dots
		var ph := 7.0 * TICK_PITCH + 0.3
		var py0 := (y0 + y1) * 0.5 - ph * 0.5
		var pw := HB - 0.6
		var p0 := e + nn * (r + 0.02) - rt * pw + Vector3.UP * py0
		var p1 := e + nn * (r + 0.02) + rt * pw + Vector3.UP * py0
		b.quad(p0, p1, p1 + Vector3.UP * ph, p0 + Vector3.UP * ph, TICK_PANEL, nn)
		# warm wash on the wall just above and below the band
		var hot := Color(LIT.r, LIT.g, LIT.b)
		var wa := e + nn * 0.05 - rt * HB
		_wash_grid(wa + Vector3.UP * y1, rt, Vector3.UP, HB * 2.0, 3.0, 12, 4, hot, func(p: Vector3) -> float:
			return 0.13 * pow(1.0 - clampf((p.y - y1) / 3.0, 0.0, 1.0), 2.0) * _smooth((HB - absf((p - e).dot(rt))) / 6.0), 1.0)
		_wash_grid(wa + Vector3.UP * (y0 - 2.5), rt, Vector3.UP, HB * 2.0, 2.5, 12, 3, hot, func(p: Vector3) -> float:
			return 0.1 * pow(1.0 - clampf((y0 - p.y) / 2.5, 0.0, 1.0), 2.0) * _smooth((HB - absf((p - e).dot(rt))) / 6.0), 1.0)
	# the dots: every dot in the unlit tone, the lit ones (the loop text at offset 0) on top in
	# their own mesh, which the moving ticker (press/actors/ticker.gd) hides and replaces
	var lay := tick_layout()
	var hd := TICK_PITCH * TICK_DOT * 0.5
	for fl in lay:
		_dot_grid(fl, hd, 0.04, func(_g: int, _r: int) -> bool: return true, TICK_OFF)
	var mat: Material = (b.mats.get("surface") as Material).duplicate()
	mat.set_meta("press_ticker_static", true)
	b.target = b.custom_buffer(mat)
	var cols_total := tick_loop_cols()
	for fl in lay:
		_dot_grid(fl, hd, 0.06, func(g: int, r: int) -> bool: return Letters.dot_on(TICK_LOOP, posmod(g, cols_total), r), LIT_HOT)
	b.target = b.surf


func _dot_grid(fl: Array, hd: float, o: float, on: Callable, col: Color) -> void:
	var org: Vector3 = fl[0]
	var rt: Vector3 = fl[1]
	var nn: Vector3 = fl[2]
	var nc: int = fl[3]
	var g0: int = fl[4]
	for c in nc:
		for r in 7:
			if not bool(on.call(g0 + c, r)):
				continue
			var p := org + rt * (float(c) * TICK_PITCH) + Vector3.UP * (float(6 - r) * TICK_PITCH) + nn * o
			b.quad(p - rt * hd - Vector3.UP * hd, p + rt * hd - Vector3.UP * hd, p + rt * hd + Vector3.UP * hd, p - rt * hd + Vector3.UP * hd, col, nn)


## The ticker's dot fields, one per face in reading order (south, east, north, west):
## [centre of the bottom-left dot (on the housing front), reading right, outward normal, columns,
## global column index of the first column]. Shared with press/actors/ticker.gd.
static func tick_layout() -> Array:
	var hb := Plan.HALF_BODY_B
	var y0 := Plan.ticker_y0()
	var y1 := y0 + Plan.TICKER_H
	var ph := 7.0 * TICK_PITCH + 0.3
	var py0 := (y0 + y1) * 0.5 - ph * 0.5
	var pw := hb - 0.6
	var nc := int(floor(pw * 2.0 / TICK_PITCH)) - 1
	var out: Array = []
	var frames := [[Vector3(0, 0, hb), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(hb, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)],
		[Vector3(0, 0, -hb), Vector3(-1, 0, 0), Vector3(0, 0, -1)], [Vector3(-hb, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]]
	for f in 4:
		var e: Vector3 = frames[f][0]
		var rt: Vector3 = frames[f][1]
		var nn: Vector3 = frames[f][2]
		var org := e + nn * Plan.TICKER_OUT - rt * (float(nc - 1) * TICK_PITCH * 0.5) + Vector3.UP * (py0 + 0.15 + TICK_PITCH * 0.5)
		out.append([org, rt, nn, nc, f * nc])
	return out


## Columns of the loop text (6 per character, the gap column included).
static func tick_loop_cols() -> int:
	return TICK_LOOP.length() * 6


## The wall foot of a straight-run outline point (onto the wall plane).
func _foot(a: Array) -> Vector2:
	var x: float = a[0]
	var z: float = a[1]
	var nx: float = a[2]
	var nz: float = a[3]
	return Vector2(x - nx * (Plan.TICKER_OUT + 0.2), z - nz * (Plan.TICKER_OUT + 0.2))


## Face f (0 south, 1 east, 2 north, 3 west, the ticker's reading order): [centre on the wall
## plane (y 0), reading right, outward normal].
func _face_frame(f: int) -> Array:
	match f:
		0: return [Vector3(0, 0, HB), Vector3(1, 0, 0), Vector3(0, 0, 1)]
		1: return [Vector3(HB, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)]
		2: return [Vector3(0, 0, -HB), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	return [Vector3(-HB, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]


# =====================================================================================
# the blade signs
# =====================================================================================

## A blade sign on the body corner c (y ignored), projecting along u (diagonal, horizontal).
func _blade(c: Vector3, u: Vector3) -> void:
	var nrm := Vector3(-u.z, 0, u.x)   # one face normal; the other is -nrm
	var out := Plan.BLADE_OUT
	var t := BLADE_T * 0.5
	var lh := Plan.BLADE_LETTER
	var nl := Plan.NAME_SHORT.length()
	var letters_h := float(nl) * lh + float(nl - 1) * BLADE_GAP
	var yf := Plan.layer_y(Plan.TICKER_LAYER) + Plan.BLADE_Y0       # foot bottom
	var ya := yf + BLADE_FOOT                                         # panel bottom
	var yb := ya + letters_h + BLADE_PAD * 2.0                        # panel top
	var u0 := -BLADE_IN
	# the panel: a closed slab
	_lbox(c, u, nrm, u0, out, -t, t, ya, yb, BLADE_PANEL, BLADE_EDGE, STONE_LO, DEEP)
	# the head: three steps, each shorter and thinner, a lit lip on each
	var steps := [[out + 0.5, t + 0.25, 2.2], [out - 1.6, t + 0.05, 2.0], [out - 3.6, t - 0.15, 1.8], [out - 5.4, t - 0.3, 3.2]]
	var y := yb
	for st in steps:
		var so: float = st[0]
		var th: float = st[1]
		var hh: float = st[2]
		_lbox(c, u, nrm, u0, so, -th, th, y, y + hh, PIER, BLADE_EDGE, STONE_LO, DEEP)
		_lface(c, u, nrm, u0 + BLADE_IN, so - 0.2, y + hh - 0.25, y + hh - 0.12, th + 0.01, LIT)
		_lface(c, u, -nrm, u0 + BLADE_IN, so - 0.2, y + hh - 0.25, y + hh - 0.12, th + 0.01, LIT)
		y += hh
	# the foot: the mirror, stepping down toward the corner
	y = ya
	var fsteps := [[out + 0.5, t + 0.25, 1.4], [out - 2.0, t + 0.05, 1.6], [out - 4.5, t - 0.2, 2.0]]
	for st in fsteps:
		var so: float = st[0]
		var th: float = st[1]
		var hh: float = st[2]
		_lbox(c, u, nrm, u0, so, -th, th, y - hh, y, PIER, BLADE_EDGE, STONE_LO, DEEP)
		_lface(c, u, nrm, u0 + BLADE_IN, so - 0.2, y - hh + 0.12, y - hh + 0.25, th + 0.01, LIT)
		_lface(c, u, -nrm, u0 + BLADE_IN, so - 0.2, y - hh + 0.12, y - hh + 0.25, th + 0.01, LIT)
		y -= hh
	# outline, letters and the lit edge on both faces
	var cu := out * 0.5 + 0.35
	for side in [1.0, -1.0]:
		var nn: Vector3 = nrm * side
		var o := t + 0.01
		var ins := 0.45
		var lw := 0.22
		var ua := 0.9
		var ub := out - ins
		_lface(c, u, nn, ua, ub, ya + ins, ya + ins + lw, o, LIT)
		_lface(c, u, nn, ua, ub, yb - ins - lw, yb - ins, o, LIT)
		_lface(c, u, nn, ua, ua + lw, ya + ins, yb - ins, o, LIT)
		_lface(c, u, nn, ub - lw, ub, ya + ins, yb - ins, o, LIT)
		var top := c + u * cu + nn * (t + 0.02) + Vector3.UP * (yb - BLADE_PAD)
		top.y = yb - BLADE_PAD
		Letters.emit_column(b, Plan.NAME_SHORT, top, nn, lh, LIT_HOT, {"wide": BLADE_WIDE, "gap": BLADE_GAP})
	# the edge: a lit neon strip down the outer narrow face
	var ec := c + u * (out + 0.01)
	ec.y = 0.0
	var tt := nrm * 0.22
	b.quad(ec - tt + Vector3.UP * ya, ec + tt + Vector3.UP * ya, ec + tt + Vector3.UP * yb, ec - tt + Vector3.UP * yb, LIT, u)
	# a faint warm wash on the two walls beside the corner
	var wy0 := ya - 4.0
	var wy1 := yb + 4.0
	var cc := Vector3(c.x, 0, c.z)
	for wd in [Vector3(-signf(c.x), 0, 0), Vector3(0, 0, -signf(c.z))]:
		var wn := Vector3(signf(c.x), 0, 0) if wd.x == 0.0 else Vector3(0, 0, signf(c.z))
		var org := cc + wn * 0.06 + Vector3.UP * wy0
		var kf := func(p: Vector3) -> float:
			var dist := Vector2(p.x - cc.x, p.z - cc.z).length()
			var vy := _smooth((p.y - wy0) / 6.0) * _smooth((wy1 - p.y) / 6.0)
			return 0.16 * pow(_smooth(1.0 - dist / 10.0), 1.5) * vy
		_wash_grid(org, wd, Vector3.UP, 14.0, wy1 - wy0, 7, 20, LIT, kf, 1.0)


## Closed box in a corner frame: c + u * (u0..u1) + n * (n0..n1), y0..y1.
func _lbox(c: Vector3, u: Vector3, n: Vector3, u0: float, u1: float, n0: float, n1: float, y0: float, y1: float, face, edge, top, bot) -> void:
	var cc := Vector3(c.x, 0, c.z)
	var P := func(uu: float, nn: float, yy: float) -> Vector3:
		return cc + u * uu + n * nn + Vector3.UP * yy
	b.quad(P.call(u0, n1, y0), P.call(u1, n1, y0), P.call(u1, n1, y1), P.call(u0, n1, y1), face, n)
	b.quad(P.call(u0, n0, y0), P.call(u1, n0, y0), P.call(u1, n0, y1), P.call(u0, n0, y1), face, -n)
	b.quad(P.call(u1, n0, y0), P.call(u1, n1, y0), P.call(u1, n1, y1), P.call(u1, n0, y1), edge, u)
	b.quad(P.call(u0, n0, y0), P.call(u0, n1, y0), P.call(u0, n1, y1), P.call(u0, n0, y1), DEEP, -u)
	b.quad(P.call(u0, n0, y1), P.call(u1, n0, y1), P.call(u1, n1, y1), P.call(u0, n1, y1), top, Vector3.UP)
	b.quad(P.call(u0, n0, y0), P.call(u1, n0, y0), P.call(u1, n1, y0), P.call(u0, n1, y0), bot, Vector3.DOWN)


## A flat quad on a corner-frame face (normal n), u0..u1, y0..y1, at o along n.
func _lface(c: Vector3, u: Vector3, n: Vector3, u0: float, u1: float, y0: float, y1: float, o: float, col) -> void:
	var cc := Vector3(c.x, 0, c.z) + n * o
	b.quad(cc + u * u0 + Vector3.UP * y0, cc + u * u1 + Vector3.UP * y0, cc + u * u1 + Vector3.UP * y1, cc + u * u0 + Vector3.UP * y1, col, n)
