extends "res://station/kit.gd"
## Part "terrace" of scene "station": THE TERRACE at L2, a narrow stone ledge at the platform's
## height (S.plat_y()) along the west tower's foot, the colonnade's west pylon and its westmost
## opening (S.GATE), from the lift's lower door to the gate into the hall. Plan: station/plan.gd
## (TERRACE_*, LIFT_*). Colliders: regions/nav_l2.gd.
##
## FORM: one slab TERRACE_T thick, in pieces fitted to the faces behind it (S.TERRACE_PIECES: the
##   tower's front, the notch between tower and pylon, the pylon, the opening and its east pier), out
##   to TERRACE_OUT; three corbel steps under its front (the plaza brackets' language, small); a
##   solid stone PARAPET on its three open edges, joined at the corners, with a lighter top. The
##   back edges are walls (no rail); the openings are the lift's door and the gate.
## LIGHT (painted, no engine lights): ONE lantern (S.TERRACE_LANTERN) with a warm band on the floor
##   stretched along the terrace,
##   its plinth and the parapet round it; the hall's light falling out of the gate over the threshold and onto
##   the floor near it (weak: nothing glows up toward THE BRIDGE's opening); the lift's lit door
##   (the actor's spill). Everything else dark stone.
## Axes: x east, o = -d out of the front (local z), y up.

const BENCH_COL := Color("#151c20")
const LAMP_HOT := Color("#f6c27a")

var ys := 0.0
var _tsrcs: Array = []


func build(p_b) -> void:
	ys = S.plat_y()
	start(p_b, 6613, [ys - S.TERRACE_T, ys + float(S.TERRACE_PARAPET[0])])
	c = Vector2.ZERO
	_light()
	_slab()
	_parapet()
	_lantern(float(S.TERRACE_LANTERN[0]), float(S.TERRACE_LANTERN[1]))
	_bench()
	nofly_finish()
	print("[station terrace] x %.1f..%.1f, o ..%.1f at y %.2f" % [float(S.TERRACE_PIECES[0][0]),
		float(S.TERRACE_PIECES[S.TERRACE_PIECES.size() - 1][1]), S.TERRACE_OUT, ys])


## A closed box in front coordinates: x0..x1, y0..y1, out o0..o1.
func obox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, step := 2.0) -> void:
	sbox(x0, x1, y0, y1, -o1, -o0, sh, step)


func _light() -> void:
	_tsrcs = []
	# the lantern head: a small soft pool
	var lx: float = S.TERRACE_LANTERN[0]
	var lo: float = S.TERRACE_LANTERN[1]
	# the lantern: a warm pool on the floor, the parapet and its own plinth (rule 5: the light reaches
	# the stone round it), from its head down and out on all four sides
	# the floor light is a band stretched along the terrace (x), not a round pool
	_tsrcs.append(Light.area(Vector3(lx, ys + S.TERRACE_LANTERN_H - 0.9, lo - 0.3), Vector3(0, -1, 0), Vector3(2.2, 0, 0), Vector3(0, 0, 0.3),
		0.34, 3.0, Vector2(1.0, 0.0), 0.5))
	for nn in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		_tsrcs.append(Light.area(Vector3(lx, ys + S.TERRACE_LANTERN_H - 0.9, lo) + nn * 0.3, nn, Vector3(nn.z, 0, nn.x) * 0.26,
			Vector3(0, 0.4, 0), 0.3, 2.6, Vector2.ZERO, 0.6))
	# the hall's light falling out of the gate (low and weak)
	var g: Vector2 = S.openings()[S.GATE]
	_tsrcs.append(Light.area(Vector3((g.x + g.y) * 0.5, ys + 2.5, -S.FRONT_PIER - 0.2), Vector3(0, 0, 1),
		Vector3((g.y - g.x) * 0.5 - 0.6, 0, 0), Vector3(0, 2.5, 0), 0.2, 3.5, Vector2(0.5, 0.4), 0.5))


func terrace_k(p: Vector3, n: Vector3) -> float:
	if p.y < ys - 12.0 or p.y > ys + 8.0:
		return 0.0
	var k := Light.k_at(_tsrcs, p, n)
	if n.y > 0.5:
		k *= 0.6
	return k


func _tlit(base: Color, p: Vector3, n: Vector3) -> Color:
	var k := terrace_k(p, n)
	return Light.add(base, k) if k > 0.0005 else base


func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _tlit(Plan.DEEP.lerp(Plan.WALL, 0.3), p, n)
	return _tlit(super.pier_col(p, n), p, n)


func stone_col(p: Vector3, n: Vector3) -> Color:
	return _tlit(super.pier_col(p, n), p, n)


func top_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _tlit(super.pier_col(p, n).lerp(Plan.EDGE, 0.3), p, n)
	return _tlit(super.edge_col(p, n), p, n)


## The recessed band's back and its soffit: deep stone in the coping's shadow.
func recess_col(p: Vector3, n: Vector3) -> Color:
	return _tlit(Plan.DEEP.lerp(Plan.WALL, 0.2), p, n)


func bench_col(p: Vector3, n: Vector3) -> Color:
	return _tlit(BENCH_COL, p, n)


func lamp_col(_p: Vector3, _n: Vector3) -> Color:
	return LAMP_HOT


# -------------------------------------------------------------------------------------------

func _slab() -> void:
	var fl := Callable(self, "floor_col")
	var st := Callable(self, "stone_col")
	var out := S.TERRACE_OUT
	var y0 := ys - S.TERRACE_T
	for pc in S.TERRACE_PIECES:
		var x0: float = pc[0]
		var x1: float = pc[1]
		var back: float = pc[2]
		# the slab's canyon face carries ONE recessed band (S.TERRACE_RECESS) between a fascia under
		# the parapet and the first corbel: a deep shadow line the ride's arrival view shows (round 6:
		# the broad plain slab); closed at both ends of the terrace by full-depth end blocks
		var rc: Array = S.TERRACE_RECESS
		var r_top: float = ys - float(rc[0])
		var r_bot: float = ys - float(rc[1])
		obox(x0, x1, r_top, ys, back - 0.05, out, fl, 3.0)
		obox(x0, x1, r_bot, r_top, back - 0.05, out - float(rc[2]), Callable(self, "recess_col"), 3.0)
		obox(x0, x1, y0, r_bot, back - 0.05, out, fl, 3.0)
		# the corbels under the front: columns of the stepped profile, outermost first
		var cs: Array = S.TERRACE_CORBELS
		for i in cs.size():
			var o1: float = cs[i][0]
			var o0: float = back - 0.05 if i == cs.size() - 1 else float(cs[i + 1][0])
			var dep: float = cs[i][1]
			if o1 - o0 < 0.05:
				continue
			obox(x0, x1, ys - dep, y0, o0, o1, st, 3.0)
	# a lighter nose on each corbel step's front, along the whole terrace
	var xa: float = S.TERRACE_PIECES[0][0]
	var xb: float = S.TERRACE_PIECES[S.TERRACE_PIECES.size() - 1][1]
	# the recessed band's end blocks (the band stops short of the terrace's two ends)
	var rc2: Array = S.TERRACE_RECESS
	for ex in [[xa, xa + float(rc2[3])], [xb - float(rc2[3]), xb]]:
		obox(ex[0], ex[1], ys - float(rc2[1]), ys - float(rc2[0]), out - float(rc2[2]) - 0.02, out, fl, 3.0)
	for cb in S.TERRACE_CORBELS:
		var o1: float = cb[0]
		var dep: float = cb[1]
		obox(xa - 0.04, xb + 0.04, ys - dep, ys - dep + 0.4, o1 - 0.1, o1 + 0.05, Callable(self, "edge_col"), 6.0)


## The parapet: the front run and both ends, one closed solid per run, the corners shared.
func _parapet() -> void:
	var st := Callable(self, "stone_col")
	var tp := Callable(self, "top_col")
	var h: float = S.TERRACE_PARAPET[0]
	var t: float = S.TERRACE_PARAPET[1]
	var out := S.TERRACE_OUT
	var xa: float = S.TERRACE_PIECES[0][0]
	var xb: float = S.TERRACE_PIECES[S.TERRACE_PIECES.size() - 1][1]
	var back_w: float = S.TERRACE_PIECES[0][2]
	var back_e: float = S.TERRACE_PIECES[S.TERRACE_PIECES.size() - 1][2]
	var yt := ys + h
	var ym := ys + NOFLY_Y
	# the body (stone) and the lighter coping on top. Only the body's foot (to NOFLY_Y) keeps a
	# flight-layer copy: above it the walking camera's sweep must pass (kit.gd NO FLIGHT COPY).
	# The two parts share the cut at ym (the foot has no top, the upper part no bottom).
	for run in [[xa, xb, out - t, out], [xa, xa + t, back_w - 0.05, out - t], [xb - t, xb, back_e - 0.05, out - t]]:
		sbox(run[0], run[1], ys - 0.05, ym, -run[3], -run[2], st, 2.0, false, true)
	nofly_begin()
	for run in [[xa, xb, out - t, out], [xa, xa + t, back_w - 0.05, out - t], [xb - t, xb, back_e - 0.05, out - t]]:
		sbox(run[0], run[1], ym, yt - 0.12, -run[3], -run[2], st, 2.0, true, false)
	var ch: float = S.TERRACE_COPING[0]
	var cp: float = S.TERRACE_COPING[1]
	obox(xa - cp, xb + cp, yt - ch, yt, out - t - 0.05, out + cp, tp, 4.0)
	obox(xa - cp, xa + t + 0.05, yt - 0.12, yt, back_w - 0.05, out - t - 0.05, tp, 4.0)
	obox(xb - t - 0.05, xb + cp, yt - 0.12, yt, back_e - 0.05, out - t - 0.05, tp, 4.0)
	nofly_end()
	# a lighter string course along the slab's front at the floor line (seen from the canyon and
	# the ride: the parapet and the slab read as a drawn band, not one blank slab)
	obox(xa - 0.06, xb + 0.06, ys - 0.42, ys - 0.12, out - 0.05, out + 0.06, Callable(self, "edge_col"), 6.0)


## A plain stone bench along the parapet, past the lantern (blocker: nav_l2.gd).
func _bench() -> void:
	var x0: float = S.TERRACE_BENCH[0]
	var x1: float = S.TERRACE_BENCH[1]
	var om: float = S.TERRACE_BENCH[2]
	var hd: float = S.TERRACE_BENCH_D * 0.5
	var st := Callable(self, "stone_col")
	for xs in [x0 + 0.15, x1 - 0.65]:
		obox(xs, xs + 0.5, ys, ys + 0.38, om - hd + 0.1, om + hd - 0.1, st, 1.0)
	obox(x0, x1, ys + 0.38, ys + 0.5, om - hd, om + hd, Callable(self, "top_col"), 1.0)


## A tall lantern on a stepped plinth (as regions/plaza.gd), its head lit.
## Shorter than the plaza's (S.TERRACE_LANTERN_H): its lit head stays inside the step-out view.
func _lantern(x: float, o: float) -> void:
	var psh := Callable(self, "stone_col")
	var bsh := Callable(self, "bench_col")
	var h := S.TERRACE_LANTERN_H
	obox(x - 0.55, x + 0.55, ys, ys + 0.8, o - 0.55, o + 0.55, psh, 0.4)
	obox(x - 0.4, x + 0.4, ys + 0.8, ys + 1.25, o - 0.4, o + 0.4, psh, 0.4)
	obox(x - 0.13, x + 0.13, ys + 1.25, ys + h - 1.45, o - 0.13, o + 0.13, bsh, 50.0)
	obox(x - 0.24, x + 0.24, ys + h - 1.45, ys + h - 1.3, o - 0.24, o + 0.24, bsh, 50.0)
	obox(x - 0.26, x + 0.26, ys + h - 1.3, ys + h - 0.42, o - 0.26, o + 0.26, Callable(self, "lamp_col"), 50.0)
	obox(x - 0.38, x + 0.38, ys + h - 0.42, ys + h - 0.2, o - 0.38, o + 0.38, bsh, 50.0)
	obox(x - 0.1, x + 0.1, ys + h - 0.2, ys + h, o - 0.1, o + 0.1, bsh, 50.0)
