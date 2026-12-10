extends RefCounted
## SIGNS of the generated towers: along the main canyon and beside the hand-built lots only, a
## handful of towers carry ONE thing that says what the house is (the owner liked signs, tickers
## and clock dials; "make them big", but no bigger than THE COURIER's own vertical sign):
##   blade  a vertical blade standing off the tower's canyon face near a corner (seen in profile
##          down the canyon), the house's name in lit block capitals (press/letters.gd) stacked top
##          to bottom on both sides; letters at most BLADE_H_MAX (THE COURIER: 8 m, a 66 m stack:
##          press/plan.gd BLADE_LETTER, press/regions/front.gd _blade), the stack at most STACK_MAX
##   clock  a round lit dial with dark hands under the tower's head
## Each lights the stone round it (gen/paint.gd: the blade's panel round the letters, a spill on
## the wall it stands on). Decoration only (ctx.decor); placed from the spec and the deck bands,
## never from a layout random draw.
##
## THE NAMES: every name of the city's generated houses is in HOUSES below (lot, kind, name, what
## the house is). Invented houses of this world; no real brands and none of the hand-built
## buildings' names (COURIER, MERIDIAN, VALMONT, AUREL RESERVE, CENTRAL, STATION WEST, PLAZA).
## Change a name here; a lot that is not a generated tower (hand-built, plaza) is skipped.
## WHERE (judging fix round 1): no more than one generated sign in any canyon view, and none
## beside a hero's own sign: at least one lot away from THE COURIER (F3) and the casino (D3).
## The main canyon carries ONE blade, at its far east end (H4: smaller on screen than THE COURIER
## from the west, behind the camera in the views from the bridge and the flying car); the other
## two stand beside hand-built lots off the canyon (F5 behind MERIDIAN, E1 behind VALMONT); the
## clocks stand on B4 (the canyon's west end, high under its head) and D5 (behind the Kreuzung).
const HOUSES := [
	{"lot": "H4", "kind": "blade", "name": "STRATOS", "what": "an air freight line (the canyon's east end)"},
	{"lot": "F5", "kind": "blade", "name": "VOLTA", "what": "the power utility (behind MERIDIAN)"},
	{"lot": "E1", "kind": "blade", "name": "HALCYON", "what": "an air line (behind VALMONT)"},
	{"lot": "B4", "kind": "clock", "name": "", "what": "the canyon's clock"},
	{"lot": "D5", "kind": "clock", "name": "", "what": "a trust's clock, behind the Kreuzung"},
]

const Plan = preload("res://openworld/plan.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Paint = preload("res://openworld/gen/paint.gd")
const Letters = preload("res://press/letters.gd")

const BLADE_H_MAX := 6.5      ## letter height (m), at most (THE COURIER: 8)
const STACK_MAX := 52.0       ## letters' stack (m), at most (THE COURIER: about 66)
const BLADE_T := 1.4          ## blade thickness
const BLADE_PAD := 1.8        ## panel margin round the letters
const BLADE_GAP := 1.4        ## between letters
const BLADE_WIDE := 0.9
const BLADE_INSET := 9.0      ## blade's root from the face's corner (clear of corner piers)
## the letters: the warm strips' LIT, a step under the heroes' LIT_HOT #f6c27a (background stays quieter)
const LIT_HOT := Color("#d99a56")
const DIAL := Color("#e8b06a")
const CLOCK_R := 7.5

static var stats := {}


static func emit(b, specs: Array, lit_faces: Dictionary) -> void:
	stats = {"blades": 0, "clocks": 0, "skipped": []}
	var by := {}
	for sp in specs:
		by[String(sp["name"])] = sp
	for hs in HOUSES:
		var sp: Dictionary = by.get(String(hs["lot"]), {})
		if sp.is_empty() or (sp["solids"] as Array).is_empty():
			stats["skipped"].append(hs["lot"])
			continue
		var ok := false
		if String(hs["kind"]) == "clock":
			ok = _clock(b, sp)
		else:
			ok = _blade(b, sp, String(hs["name"]), int(lit_faces.get(String(sp["name"]), -1)))
		if ok:
			stats["blades" if String(hs["kind"]) == "blade" else "clocks"] += 1
		else:
			stats["skipped"].append(hs["lot"])


## The face of lot spec sp that looks onto the main canyon (or toward it, off the canyon's rows).
static func _main_face(sp: Dictionary) -> int:
	return 1 if int(sp["r"]) < Plan.MAIN_AFTER_ROW else 0


## The widest solid whose face `face` stands over y0..y1.
static func _solid(sp: Dictionary, face: int, y0: float, y1: float) -> Dictionary:
	var best := {}
	for s in sp["solids"]:
		if float(s["y0"]) <= y0 and float(s["y1"]) >= y1:
			var L := float(s["x1"]) - float(s["x0"]) if face < 2 else float(s["d1"]) - float(s["d0"])
			var bl := 0.0
			if not best.is_empty():
				bl = float(best["x1"]) - float(best["x0"]) if face < 2 else float(best["d1"]) - float(best["d0"])
			if best.is_empty() or L > bl:
				best = s
	return best


## True when nothing on the face (deck bands, stair doors, lifts) is near t0..t1, y0..y1.
static func _clear(_sp: Dictionary, face: int, plane: float, t0: float, t1: float, y0: float, y1: float, bands: Array) -> bool:
	for bd in bands:
		if int(bd[0]) == face and absf(float(bd[1]) - plane) < 0.5 and float(bd[4]) < y1 + 4.0 and float(bd[5]) > y0 - 4.0 \
				and t1 + 3.0 > float(bd[2]) and t0 - 3.0 < float(bd[3]):
			return false
	return true


static var bands_of := {}   # lot name -> the bands on its faces (backdrop_depth.gd sets it)
static var zones_of := {}   # lot name -> its composed faces' open bays [face, plane, t0, t1, y0, y1, solid] (backdrop_depth.gd)


static func _blade(b, sp: Dictionary, name: String, lit_face: int) -> bool:
	var face := _main_face(sp)
	var n := name.length()
	var h := minf(BLADE_H_MAX, (STACK_MAX - (n - 1) * BLADE_GAP) / float(n))
	var stack := n * h + (n - 1) * BLADE_GAP
	var lw := 0.0
	for i in n:
		lw = maxf(lw, Letters.width(name[i], h, {"wide": BLADE_WIDE}))
	var out := lw + 2.0 * BLADE_PAD
	var H := stack + 2.0 * BLADE_PAD
	var bands: Array = bands_of.get(String(sp["name"]), [])
	# a layer gap the player's canyon views see (L3..L6 first), clear of everything on the face
	for k in [3, 4, 2, 5]:
		var ya := Plan.layer_y(k) + 16.0
		var yb := Plan.layer_y(k + 1) - 10.0
		if yb - ya < H:
			continue
		var y0 := ya + (yb - ya - H) * 0.5
		var y1 := y0 + H
		var s := _solid(sp, face, y0 - 4.0, y1 + 6.0)
		if s.is_empty():
			continue
		var f := [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])]
		var fo := DK.face_of(f, face)
		var plane: float = fo[0]
		# the corner away from the lit group's side face (west group: east corner)
		var t := float(fo[2]) - BLADE_INSET if lit_face == 3 else float(fo[1]) + BLADE_INSET
		if not _clear(sp, face, plane, t - BLADE_T, t + BLADE_T, y0 - 3.0, y1 + 6.0, bands):
			t = float(fo[1]) + BLADE_INSET if lit_face == 3 else float(fo[2]) - BLADE_INSET
			if not _clear(sp, face, plane, t - BLADE_T, t + BLADE_T, y0 - 3.0, y1 + 6.0, bands):
				continue
		_draw_blade(b, face, plane, t, y0, y1, out, name, h)
		return true
	return false


## The blade (judging fix round 1: a brown lit panel with no head read as the cheap copy of THE
## COURIER's): a slab across the face at along-coordinate t, from the plane out `out` m, y0..y1,
## at a smaller scale of THE COURIER's (press/regions/front.gd _blade): the panel DEEP stone
## (teal-black, unlit: the letters' light stays on the letters and a thin lit outline), a stepped
## head of three steps and a stepped foot of two, each a little thinner and shorter toward the
## wall, a thin lit lip on each step and a lit edge down the blade's outer narrow face; the
## letters on both broad sides. A faint wash on the wall at its root, close in.
const STEPS_HEAD := [[0.5, 0.3, 1.8], [-1.0, 0.12, 1.5], [-2.4, -0.05, 2.2]]   # [out offset, extra half thickness, height]
const STEPS_FOOT := [[0.5, 0.3, 1.3], [-1.4, 0.1, 1.6]]
const LINE_W := 0.22
const LINE_IN := 0.45


static func _draw_blade(b, face: int, plane: float, t: float, y0: float, y1: float, out: float, name: String, h: float) -> void:
	var os := 1.0 if (face == 0 or face == 2) else -1.0
	var hw := BLADE_T * 0.5
	var P := func(tt: float, o: float, y: float) -> Vector3:
		var pl := plane + os * o
		return Vector3(tt, y, -pl) if face < 2 else Vector3(pl, y, -tt)
	var BX := func(o0: float, o1: float, th: float, ya: float, yb: float, kind: String) -> void:
		var pa := plane + os * o0
		var pb := plane + os * o1
		if face < 2:
			Paint.box_dk(t - th, t + th, ya, yb, minf(pa, pb), maxf(pa, pb), kind, DK.F_ALL)
		else:
			Paint.box_dk(minf(pa, pb), maxf(pa, pb), ya, yb, t - th, t + th, kind, DK.F_ALL)
	# the panel
	BX.call(-DK.EMBED, out, hw, y0, y1, "deep")
	# head and foot steps: [o1, th, y0, y1]
	var steps: Array = []
	var y := y1
	for st in STEPS_HEAD:
		steps.append([out + float(st[0]), hw + float(st[1]), y, y + float(st[2]), true])
		y += float(st[2])
	y = y0
	for st in STEPS_FOOT:
		steps.append([out + float(st[0]), hw + float(st[1]), y - float(st[2]), y, false])
		y -= float(st[2])
	for st in steps:
		BX.call(-DK.EMBED, float(st[0]), float(st[1]), float(st[2]), float(st[3]), "pier")
	DK.flush(b)
	var fw0: float = b.fog
	b.fog = 0.8
	var side_n: Array = [DK.N_EAST, DK.N_WEST] if face < 2 else [DK.N_NORTH, DK.N_SOUTH]
	var side_s := [1.0, -1.0]   # along-axis sign of each side normal (east = +x, north = +d)
	for i in 2:
		var nrm: Vector3 = side_n[i]
		var sg: float = side_s[i]
		# the lit lips: a thin line near the top of each head step, near the bottom of each foot step
		for st in steps:
			var th: float = float(st[1]) + 0.02
			var ly0: float = float(st[3]) - 0.32 if bool(st[4]) else float(st[2]) + 0.12
			var tt := t + sg * th
			b.quad(P.call(tt, 0.4, ly0), P.call(tt, float(st[0]) - 0.2, ly0), P.call(tt, float(st[0]) - 0.2, ly0 + 0.2), P.call(tt, 0.4, ly0 + 0.2), LIT_HOT, nrm)
		# the outline on the panel
		var tl := t + sg * (hw + 0.02)
		var oa := 0.9
		var ob := out - LINE_IN
		var ya := y0 + LINE_IN
		var yb := y1 - LINE_IN
		for r in [[oa, ob, ya, ya + LINE_W], [oa, ob, yb - LINE_W, yb], [oa, oa + LINE_W, ya, yb], [ob - LINE_W, ob, ya, yb]]:
			b.quad(P.call(tl, r[0], r[2]), P.call(tl, r[1], r[2]), P.call(tl, r[1], r[3]), P.call(tl, r[0], r[3]), LIT_HOT, nrm)
		# the letters
		var anchor: Vector3 = P.call(t + sg * (hw + 0.04), out * 0.5 + 0.35, y1 - BLADE_PAD)
		Letters.emit_column(b, name, anchor, nrm, h, LIT_HOT, {"wide": BLADE_WIDE, "gap": BLADE_GAP})
	# the lit edge down the outer narrow face
	var en := DK.face_normal(face)
	var eo := out + 0.02
	b.quad(P.call(t - 0.22, eo, y0), P.call(t + 0.22, eo, y0), P.call(t + 0.22, eo, y1), P.call(t - 0.22, eo, y1), LIT_HOT, en)
	b.fog = fw0
	# a faint wash on the wall at the root, close in and falling down (no halo)
	Paint.spill(b, Paint.src(face, plane, t - hw, t + hw, y0, y1, 0.18, 1.4, 0.35, 3.0, 1.2))
	stats["at"] = (stats.get("at", []) as Array) + [[name, P.call(t, out, (y0 + y1) * 0.5)]]


## A clock dial on the main face under the tower's head (the top solid that is tall enough).
static func _clock(b, sp: Dictionary) -> bool:
	var face := _main_face(sp)
	var cut: Dictionary = sp.get("top_cut", {})
	var bands: Array = bands_of.get(String(sp["name"]), [])
	# the highest solid face that holds the dial with room above and below
	var best := {}
	var by1 := -INF
	var bsi := -1
	var si := -1
	for s in sp["solids"]:
		si += 1
		var y1 := float(s["y1"])
		if cut.has(si):
			y1 = minf(y1, float(cut[si]))
		var L := float(s["x1"]) - float(s["x0"]) if face < 2 else float(s["d1"]) - float(s["d0"])
		if L < CLOCK_R * 2.0 + 16.0 or y1 - float(s["y0"]) < CLOCK_R * 2.0 + 20.0:
			continue
		if y1 > by1:
			by1 = y1
			best = s
			bsi = si
	if best.is_empty():
		return false
	var f := [float(best["x0"]), float(best["x1"]), float(best["d0"]), float(best["d1"])]
	var fo := DK.face_of(f, face)
	var plane: float = fo[0]
	var tc := (float(fo[1]) + float(fo[2])) * 0.5
	var R := CLOCK_R
	# the dial sits in the face composition's open bay (fix round 1: the giant order's piers cut it),
	# sized to fit between the piers
	var zs: Array = []
	for z in zones_of.get(String(sp["name"]), []):
		if int(z[0]) == face and int(z[6]) == bsi:
			if (z as Array).size() > 7:
				zs.push_front(z)
			else:
				zs.append(z)
	if not zs.is_empty():
		var z: Array = zs[0]
		tc = (float(z[2]) + float(z[3])) * 0.5
		R = minf(CLOCK_R, (float(z[3]) - float(z[2])) * 0.5 - 3.4 - 0.4)
	if R < 4.0:
		return false
	var yc := by1 - R - 9.0
	if not _clear(sp, face, plane, tc - R - 2.0, tc + R + 2.0, yc - R - 2.0, yc + R + 2.0, bands):
		return false
	_draw_clock(b, face, plane, tc, yc, R)
	return true


static func _draw_clock(b, face: int, plane: float, tc: float, yc: float, R := CLOCK_R) -> void:
	var os := 1.0 if (face == 0 or face == 2) else -1.0
	var n := DK.face_normal(face)
	var segs := 28
	var P := func(t: float, y: float, o: float) -> Vector3:
		var pl := plane + os * o
		return Vector3(t, y, -pl) if face < 2 else Vector3(pl, y, -t)
	# the surround: a square DEEP stone panel 1 m proud (fix round 1: no warm wash on unlit stone),
	# a stepped pier frame round it
	Paint.fbox(face, plane, tc - R - 2.2, tc + R + 2.2, -DK.EMBED, 0.9, yc - R - 2.2, yc + R + 2.2, "deep", [], [yc - R, yc + R])
	Paint.fbox(face, plane, tc - R - 3.4, tc + R + 3.4, -DK.EMBED, 0.5, yc - R - 3.4, yc + R + 3.4, "pier", [], [yc - R, yc + R])
	DK.flush(b)
	var fw0: float = b.fog
	b.fog = 0.8
	# the dial: a lit disc a little proud of the panel
	var pts := PackedVector3Array()
	for i in segs:
		var a := TAU * float(i) / float(segs)
		pts.append(P.call(tc + R * cos(a), yc + R * sin(a), 0.98))
	b.poly(pts, DIAL, n)
	# the hands and the twelve marks (dark, broad: nothing thinner than 1 m)
	var dark := Color("#141b20")
	_bar(b, P, tc, yc, 0.0, R * 0.62, 1.0, 1.05, 2.1, dark, n)        # hour hand toward 12 (up)
	_bar(b, P, tc, yc, -2.2, R * 0.86, 0.75, 1.05, 2.1, dark, n)      # minute hand
	for k in 4:
		var a := PI * 0.5 * float(k)
		var c := Vector2(cos(a), sin(a)) * R * 0.82
		var w := 1.1
		var q := [Vector2(-w, -w), Vector2(w, -w), Vector2(w, w), Vector2(-w, w)]
		b.quad(P.call(tc + c.x + q[0].x, yc + c.y + q[0].y, 1.05), P.call(tc + c.x + q[1].x, yc + c.y + q[1].y, 1.05),
			P.call(tc + c.x + q[2].x, yc + c.y + q[2].y, 1.05), P.call(tc + c.x + q[3].x, yc + c.y + q[3].y, 1.05), dark, n)
	b.fog = fw0
	stats["at"] = (stats.get("at", []) as Array) + [["clock", P.call(tc, yc, 1.0)]]


## A hand: a bar from the dial's centre at angle a (radians from 12 o'clock, clockwise) of length
## len and width w (m), o m proud.
static func _bar(b, P: Callable, tc: float, yc: float, a: float, length: float, w: float, o: float, tail: float, col: Color, n: Vector3) -> void:
	var dir := Vector2(sin(a), cos(a))
	var nr := Vector2(-dir.y, dir.x) * w * 0.5
	var p0 := Vector2(tc, yc) - dir * tail
	var p1 := Vector2(tc, yc) + dir * length
	b.quad(P.call(p0.x - nr.x, p0.y - nr.y, o), P.call(p1.x - nr.x, p1.y - nr.y, o), P.call(p1.x + nr.x, p1.y + nr.y, o), P.call(p0.x + nr.x, p0.y + nr.y, o), col, n)
