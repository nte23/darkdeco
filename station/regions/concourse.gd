extends "res://station/kit.gd"
## Part "concourse" of scene "station": THE CONCOURSE, STATION WEST reaching out at L2 (deck_y())
## from the colonnade under THE BRIDGE (user decision 2026-12-01), so that looking down through
## the bridge's opening one sees the station. An add-on outside the lot. Plan: station/plan.gd
## (CONC_*, conc_outline()).
##
## FORM (one calm form on the axis, closed solids, right from every side)
##   deck      one slab CONC_T thick under deck_y(), from the colonnade's parapet to the prow's
##             tip, CONC_LIP wider than the hall all round (the same chamfered prow, grown).
##   forecourt the open deck before the colonnade (to CONC_FORE): the colonnade's light spills
##             out onto it from the five openings.
##   hall      one long stone mass CONC_HALL_H high from CONC_FORE to the head, under a long
##             glowing GLASS ROOF on a low lantern (CONC_GLASS): clean glass, a few thin bars,
##             hottest toward the head, where the rays through the opening land.
##   head      the stepped stone HEAD (CONC_HEAD) from CONC_HEAD_O to the prow: its plan is the
##             chamfered prow (45 deg, CONC_PROW), each step inset; its top plain dark stone.
##   support   a stepped bracket off the store's foot under the forecourt (CONC_BRACKET), and two
##             pairs of slim piers (CONC_PIERS) down into the haze to the ground.
## LIGHT (painted, no engine lights): the glass roof glows upward (LIT_HOT, never white); stone
## faces looking up stay DEEP and take only a painted warm edge round the glass; the forecourt takes the colonnade's light (tower/light.gd area sources at the
## openings). No red, no small light grids.
## No colliders (nobody walks there yet). In this design scene the prow simply ends in the air;
## in the open world the canyon under it is kept clear (openworld/plan.gd TOWER_KEEP_CLEAR).
## Axes: x east, o = -d out of the front (local z), y up.

const GLASS_FOG := 0.12         ## the glass roof's

var yd := 0.0
var _osrcs: Array = []


func build(p_b) -> void:
	yd = S.deck_y()
	start(p_b, 6106, [yd - S.CONC_T, yd + S.CONC_HALL_H])
	c = Vector2.ZERO
	_open_light()
	_deck()
	_hall()
	_head()
	_supports()
	_glass()


# -------------------------------------------------------------------------------------------
# colours and light

## The colonnade's five openings as sources for the forecourt (they shine out of the front).
func _open_light() -> void:
	var y0 := S.sill_y()
	var y1 := S.head_y()
	for o: Vector2 in S.openings():
		_osrcs.append(Light.area(Vector3((o.x + o.y) * 0.5, (y0 + y1) * 0.5, -S.FRONT_PIER), Vector3(0, 0, 1),
			Vector3((o.y - o.x) * 0.5, 0, 0), Vector3(0, (y1 - y0) * 0.5, 0), 0.75, 8.0, Vector2(0.4, 0.2), 0.7))


## Faces looking up stay DEEP; the deck near the colonnade takes the openings' spill.
func deck_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		var base := Plan.DEEP.lerp(Plan.WALL, 0.25)
		if p.z < S.CONC_FORE + 6.0:
			return Light.add(base, Light.k_at(_osrcs, p, n))
		return base
	return super.pier_col(p, n)


func hall_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Plan.DEEP.lerp(Plan.WALL, 0.2)
	return super.wall_col(p, n)


# -------------------------------------------------------------------------------------------
# the solids

## A closed prism over the plan outline grown by `grow`, cut to o0 .. the tip, y0..y1
## (prism() takes plan points (x, d)).
func _outline_prism(grow: float, o0: float, y0: float, y1: float, sh) -> void:
	var pts: Array = []
	for q: Vector2 in S.conc_outline(grow):
		pts.append(Vector2(q.x, -maxf(q.y, o0)))
	# drop repeated corners (the cut at o0 may fold the rear ones together)
	var clean: Array = []
	for q: Vector2 in pts:
		if clean.is_empty() or (q - (clean[clean.size() - 1] as Vector2)).length() > 0.01:
			clean.append(q)
	if (clean[0] as Vector2 - (clean[clean.size() - 1] as Vector2)).length() < 0.01:
		clean.pop_back()
	prism(clean, y0, y1, sh)


func _deck() -> void:
	_outline_prism(S.CONC_LIP, float(S.CONC_O[0]), yd - S.CONC_T, yd, Callable(self, "deck_col"))


func _hall() -> void:
	var sh := Callable(self, "hall_col")
	sbox(-S.CONC_HW, S.CONC_HW, yd, yd + S.CONC_HALL_H, -S.CONC_HEAD_O, -S.CONC_FORE, sh, 4.0)
	# the glass roof's lantern
	var gw: float = S.CONC_GLASS[0]
	var gr: float = S.CONC_GLASS[1]
	var gi: float = S.CONC_GLASS[2]
	var yt := yd + S.CONC_HALL_H
	sbox(-gw, gw, yt, yt + gr, -(S.CONC_HEAD_O - gi), -(S.CONC_FORE + gi), sh, 4.0)


func _head() -> void:
	var sh := Callable(self, "hall_col")
	var y := yd
	for st in S.CONC_HEAD:
		var hh: float = st[0]
		var inset: float = st[1]
		_outline_prism(-inset, S.CONC_HEAD_O + inset, y, y + hh, sh)
		y += hh


func _supports() -> void:
	var sh := Callable(self, "hall_col")
	var yb := yd - S.CONC_T
	# the stepped bracket off the store's foot, under the forecourt (into the store's face)
	var ob := S.core_d() - 1.0
	for st in S.CONC_BRACKET:
		var oo: float = st[0]
		var dep: float = st[1]
		sbox(-S.CONC_HW + 2.0, S.CONC_HW - 2.0, yd - S.CONC_T - dep, yb, -oo, -ob, sh, 4.0, false, true)
	# the slim piers into the haze
	var w := S.CONC_PIER_W * 0.5
	for pr in S.CONC_PIERS:
		for sx in [-1.0, 1.0]:
			var x: float = sx * float(pr[0])
			var o: float = pr[1]
			box(x - w, x + w, S.ground_y(), yb, -o - w, -o + w, sh, false, false)


# -------------------------------------------------------------------------------------------
# the light

## The glass roof on the lantern: one long pane, a few thin bars, hottest toward the head.
func _glass() -> void:
	var lw: float = S.CONC_GLASS[0]
	var li: float = S.CONC_GLASS[2]
	var gw := lw - 0.8
	var gi := li + 0.8
	var y := yd + S.CONC_HALL_H + float(S.CONC_GLASS[1]) + 0.03
	var o0 := S.CONC_FORE + gi
	var o1 := S.CONC_HEAD_O - gi
	b.view_origin = Vector3(0, y + 1000.0, (o0 + o1) * 0.5)
	# "bottom" of the pane = the head end (o1): the window's bottom boost makes it hottest there
	b.window(Vector3(-gw, y, o1), Vector3(gw, y, o1), Vector3(gw, y, o0), Vector3(-gw, y, o0), {
		"color": Plan.LIT_HOT, "cols": 2, "rows": 3, "bar": 0.006, "intensity": 1.0,
		"bottom_boost": 0.7, "top_dim": 0.35, "mullion": 0.1, "fog": GLASS_FOG})
	# a warm painted edge on the stone round the lantern and the glass (looking up: DEEP + light)
	var yt := yd + S.CONC_HALL_H + 0.02
	_flat_ring(-lw, lw, S.CONC_FORE + li, S.CONC_HEAD_O - li, yt, li - 0.2, 0.32)
	b.view_origin = Vector3(0, y + 1000.0, 0)


## A warm painted ring on a plane looking up (y) round x0..x1, o0..o1, fading out over m;
## fill: the inside too.
func _flat_ring(x0: float, x1: float, o0: float, o1: float, y: float, m: float, alpha: float, fill := false) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, alpha)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	b.view_origin = Vector3((x0 + x1) * 0.5, y + 1000.0, (o0 + o1) * 0.5)
	var i0 := [Vector3(x0, y, o0), Vector3(x1, y, o0), Vector3(x1, y, o1), Vector3(x0, y, o1)]
	var e0 := [Vector3(x0 - m, y, o0 - m), Vector3(x1 + m, y, o0 - m), Vector3(x1 + m, y, o1 + m), Vector3(x0 - m, y, o1 + m)]
	if fill:
		b.overlay_poly(PackedVector3Array(i0), [warm, warm, warm, warm], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([i0[i], i0[j], e0[j], e0[i]]), [warm, warm, clear, clear], 1.0, 0.0)
