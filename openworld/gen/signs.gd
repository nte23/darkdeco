extends RefCounted
## SIGNS of the generated towers: along the main canyon and beside the hand-built lots only, a
## handful of towers carry ONE thing that says what the house is (the owner liked signs, tickers
## and clock dials; "make them big", but no bigger than THE COURIER's own vertical sign):
##   blade  a vertical blade standing off one of the tower's faces near a corner (seen in profile
##          along the canyon it stands in), the house's name in lit block capitals (press/letters.gd)
##          stacked top to bottom on both sides; letters at most BLADE_H_MAX (THE COURIER: 8 m, a
##          66 m stack: press/plan.gd BLADE_LETTER, press/regions/front.gd _blade), the stack at
##          most STACK_MAX
##   clock  a round lit dial with dark hands on a plain attic under the tower's head
## Each lights the stone round it (gen/paint.gd): the blade a soft glow on its panel round the
## letters, a tight halo and a warm wash on the wall at its root (as THE COURIER's); the clock a
## halo, a warm falloff on its surround and frame and a wash down the attic onto the cornice that
## caps the order below it. Decoration only (ctx.decor); placed from the spec, the deck bands and
## the composed faces, never from a layout random draw.
##
## THE NAMES: every name of the city's generated houses is in HOUSES below (lot, kind, name, the
## face it stands on, what the house is). Invented houses of this world; no real brands and none
## of the hand-built buildings' names (COURIER, MERIDIAN, VALMONT, AUREL RESERVE, CENTRAL,
## STATION WEST, PLAZA). Change a name here; a lot that is not a generated tower (hand-built,
## plaza) is skipped.
## face: "main" = the face looking onto the main canyon (or toward it, off the canyon's rows);
##       "middle" = the face looking toward the grid's middle (the D|E canyon the start view looks up).
## WHERE (judging fix round 2: "place 6-8 signs where the player looks"; none on a lot beside the
## casino (D3) or THE COURIER (F3)): two blades at mid distance on the main canyon's walls (B3 on
## the north wall, C4 on the south wall: the canyon view from its west end sees both, the flight
## down the canyon from the east sees them deep in the canyon), STRATOS at the canyon's east end,
## HALCYON behind VALMONT, VOLTA behind MERIDIAN; the clocks on B4 (the canyon's west end, high
## under its head) and D1 (high on the head of the D|E canyon, over D2, in the start view's depth).
## (A blade on a face looking into the D|E canyon stood behind the casino from the start view: the
## "middle" face is kept for later use.)
## THE JOINED CITY (2026-12-10, branch city-join; the session lead's call, the owner not asked yet):
## no blade and no clock on a lot that is hand-built or capped below L5. SENTINEL (B3: capped at L4
## so THE MONTFORT on B2 stands clear behind it) and TRITON (C4: HOTEL VESPER) are taken out of the
## table, not moved: three blades and two clocks remain.
const HOUSES := [
	{"lot": "H4", "kind": "blade", "face": "main", "name": "STRATOS", "what": "an air freight line (the canyon's east end)"},
	{"lot": "E1", "kind": "blade", "face": "main", "name": "HALCYON", "what": "an air line (behind VALMONT)"},
	{"lot": "F5", "kind": "blade", "face": "main", "name": "VOLTA", "what": "the power utility (behind MERIDIAN)"},
	{"lot": "B4", "kind": "clock", "face": "main", "name": "", "y": 366.0, "what": "the canyon's clock (in the giant order's bay, at the canyon views' height)"},
	{"lot": "D1", "kind": "clock", "face": "main", "name": "", "y": 225.0, "what": "a trust's clock, at the head of the D|E canyon the start view looks up"},
]

const Plan = preload("res://openworld/plan.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Paint = preload("res://openworld/gen/paint.gd")
const Letters = preload("res://press/letters.gd")

const BLADE_H_MAX := 7.0      ## letter height (m), at most (THE COURIER: 8)
const STACK_MAX := 56.0       ## letters' stack (m), at most (THE COURIER: about 66)
const BLADE_T := 1.4          ## blade thickness
const BLADE_PAD := 1.8        ## panel margin round the letters
const BLADE_GAP := 1.4        ## between letters
const BLADE_WIDE := 0.9
const BLADE_INSET := 9.0      ## blade's root from the face's corner
## the letters: the warm strips' LIT, a step under the heroes' LIT_HOT #f6c27a (background stays quieter)
const LIT_HOT := Color("#d99a56")
## the dial (fix round 2: the saturated amber disc read as a sticker and was the brightest thing in
## its frame): a warm cream a step lower in value; dark thin ticks and hands
const DIAL := Color("#c49e70")
const DIAL_INK := Color("#1c2226")
const DIAL_SEGS := 56
const CLOCK_R := 7.5
## halos (b.glowbuf, as builder.glow): intensity, falloff, fog attenuation
const HALO_FOG := 0.65

static var stats := {}


static func emit(b, specs: Array, lit_faces: Dictionary) -> void:
	stats = {"blades": 0, "clocks": 0, "skipped": [], "at": []}
	var by := {}
	for sp in specs:
		by[String(sp["name"])] = sp
	for hs in HOUSES:
		var sp: Dictionary = by.get(String(hs["lot"]), {})
		if sp.is_empty() or (sp["solids"] as Array).is_empty():
			stats["skipped"].append(hs["lot"])
			continue
		var ok := false
		var face := _face_of(sp, String(hs.get("face", "main")))
		if String(hs["kind"]) == "clock":
			ok = _clock(b, sp, face, float(hs.get("y", NAN)))
		else:
			ok = _blade(b, sp, String(hs["name"]), int(lit_faces.get(String(sp["name"]), -1)), face)
		if ok:
			stats["blades" if String(hs["kind"]) == "blade" else "clocks"] += 1
		else:
			stats["skipped"].append(hs["lot"])


## The face of lot spec sp that looks onto the main canyon (or toward it, off the canyon's rows).
static func _main_face(sp: Dictionary) -> int:
	return 1 if int(sp["r"]) < Plan.MAIN_AFTER_ROW else 0


static func _face_of(sp: Dictionary, which: String) -> int:
	if which == "middle":
		return 2 if int(sp["c"]) < Plan.COLS / 2 else 3
	return _main_face(sp)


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


## True when nothing on the face (deck bands, stair doors, lifts, lit groups) is near t0..t1, y0..y1.
static func _clear(_sp: Dictionary, face: int, plane: float, t0: float, t1: float, y0: float, y1: float, bands: Array) -> bool:
	for bd in bands:
		if int(bd[0]) == face and absf(float(bd[1]) - plane) < 0.5 and float(bd[4]) < y1 + 4.0 and float(bd[5]) > y0 - 4.0 \
				and t1 + 3.0 > float(bd[2]) and t0 - 3.0 < float(bd[3]):
			return false
	return true


static var bands_of := {}   # lot name -> the bands on its faces (backdrop_depth.gd sets it)
static var zones_of := {}   # lot name -> its composed faces' open bays [face, plane, t0, t1, y0, y1, solid] (backdrop_depth.gd)


## The pier of the face composition (DK.piers) the blade's root at t would stand in, over y0..y1:
## [t0, t1, proud] or [] (fix round 2: the blade's root cut through a corner pier).
static func _pier_at(sp: Dictionary, face: int, plane: float, t: float, y0: float, y1: float) -> Array:
	var key := Vector2i(int(sp["c"]), int(sp["r"]))
	for pe in DK.piers.get(key, []):
		if int(pe[0]) != face or absf(float(pe[1]) - plane) > 0.5:
			continue
		if float(pe[4]) > y0 or float(pe[5]) < y1:
			continue
		if t + BLADE_T > float(pe[2]) and t - BLADE_T < float(pe[3]):
			return [float(pe[2]), float(pe[3]), float(pe[6])]
	return []


static func _blade(b, sp: Dictionary, name: String, lit_face: int, face: int) -> bool:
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
		# the corner away from the lit group's side face (west group: east corner); a blade on the
		# middle-facing face stands at its end toward the main canyon (nearer the start view)
		var first_hi := lit_face == 3
		if face >= 2:
			first_hi = int(sp["r"]) >= Plan.MAIN_AFTER_ROW
		for attempt in 2:
			var hi_end := first_hi if attempt == 0 else not first_hi
			var t := float(fo[2]) - BLADE_INSET if hi_end else float(fo[1]) + BLADE_INSET
			var root := 0.0
			var pr := _pier_at(sp, face, plane, t, y0 - 6.0, y1 + 9.0)
			if not pr.is_empty():
				# stand on the pier's front, inside its width when it is broad enough
				if float(pr[1]) - float(pr[0]) >= BLADE_T + 1.2:
					t = clampf(t, float(pr[0]) + BLADE_T * 0.5 + 0.6, float(pr[1]) - BLADE_T * 0.5 - 0.6)
					root = float(pr[2])
				else:
					continue
			if not _clear(sp, face, plane, t - BLADE_T, t + BLADE_T, y0 - 3.0, y1 + 6.0, bands):
				continue
			var os := 1.0 if (face == 0 or face == 2) else -1.0
			_draw_blade(b, face, plane + os * root, t, y0, y1, out, name, h)
			return true
	return false


## The blade (as THE COURIER's, press/regions/front.gd _blade, smaller): a slab across the face at
## along-coordinate t, from the plane out `out` m, y0..y1: the panel dark stone, a stepped head of
## three steps and a stepped foot of two, each a little thinner and shorter toward the wall, a thin
## lit lip on each step, a thin lit outline and a lit edge down the outer narrow face; the letters
## on both broad sides.
## ITS LIGHT (fix round 2: "lit shapes on dead stone"): the panel's broad faces take the letters'
## light as vertex colours (a soft glow on the dark stone round the letters, cut at a few heights);
## a tight halo along the letters on each side (crossed with the panel: it shows from the side);
## a warm wash on the wall at the root reaching 2-4 m (as THE COURIER's wash beside its corner).
const STEPS_HEAD := [[0.5, 0.3, 1.8], [-1.0, 0.12, 1.5], [-2.4, -0.05, 2.2]]   # [out offset, extra half thickness, height]
const STEPS_FOOT := [[0.5, 0.3, 1.3], [-1.4, 0.1, 1.6]]
const LINE_W := 0.22
const LINE_IN := 0.45
const PANEL_GLOW := Vector2(0.1, 1.6)    # the letters' light on the panel: strength, reach (a slight inner glow; more turned the panel brown)
const WALL_WASH := Vector3(0.24, 2.2, 0.45)   # the root wash: strength, reach, down factor
const LETTER_HALO := 0.045
## fog weight of the letters and lit lips (0.8 in round 1: deep in the canyon the names drowned)
const LETTER_FOG := 0.66


static func _draw_blade(b, face: int, plane: float, t: float, y0: float, y1: float, out: float, name: String, h: float) -> void:
	var os := 1.0 if (face == 0 or face == 2) else -1.0
	var hw := BLADE_T * 0.5
	var P := func(tt: float, o: float, y: float) -> Vector3:
		var pl := plane + os * o
		return Vector3(tt, y, -pl) if face < 2 else Vector3(pl, y, -tt)
	# the letters' light on the panel's two broad faces: a source on each (side faces of the blade)
	var lo_o := out * 0.5 + 0.35 - out * 0.3
	var hi_o := out * 0.5 + 0.35 + out * 0.3
	var srcs: Array = []
	var side_face: Array = [2, 3] if face < 2 else [0, 1]
	for i in 2:
		var sf: int = side_face[i]
		var sg := 1.0 if i == 0 else -1.0
		# side plane coordinate (along t), the source's along-coordinate is the blade's out direction
		var spl := t + sg * hw
		var a0 := plane + os * lo_o
		var a1 := plane + os * hi_o
		# (a blade off a north / south face: its sides look east / west, their plane coordinate is x
		# and their along-coordinate d, the blade's out direction; off an east / west face the other
		# way round: Paint._tp)
		srcs.append(Paint.src(sf, spl, minf(a0, a1), maxf(a0, a1), y0 + BLADE_PAD, y1 - BLADE_PAD, PANEL_GLOW.x, PANEL_GLOW.y, 0.6, 0.9, 1.0))
	var cuts: Array = [y0 + BLADE_PAD, y1 - BLADE_PAD, (y0 + y1) * 0.5]
	var BX := func(o0: float, o1: float, th: float, ya: float, yb: float, kind: String, ss: Array) -> void:
		var pa := plane + os * o0
		var pb := plane + os * o1
		if face < 2:
			Paint.box_dk(t - th, t + th, ya, yb, minf(pa, pb), maxf(pa, pb), kind, DK.F_ALL, ss, cuts)
		else:
			Paint.box_dk(minf(pa, pb), maxf(pa, pb), ya, yb, t - th, t + th, kind, DK.F_ALL, ss, cuts)
	# the panel (lit round the letters)
	BX.call(-DK.EMBED, out, hw, y0, y1, "deep", srcs)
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
		BX.call(-DK.EMBED, float(st[0]), float(st[1]), float(st[2]), float(st[3]), "pier", [])
	DK.flush(b)
	var fw0: float = b.fog
	b.fog = LETTER_FOG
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
		# a tight halo round each letter, just off the panel (one big halo over the panel turned it brown)
		for li in name.length():
			var ly := y1 - BLADE_PAD - h * 0.5 - float(li) * (h + BLADE_GAP)
			halo(b, P.call(t + sg * (hw + 0.12), out * 0.5 + 0.35, ly), nrm, h * 0.62, h * 0.72, LETTER_HALO, 2.6)
	# the lit edge down the outer narrow face
	var en := DK.face_normal(face)
	var eo := out + 0.02
	b.quad(P.call(t - 0.22, eo, y0), P.call(t + 0.22, eo, y0), P.call(t + 0.22, eo, y1), P.call(t - 0.22, eo, y1), LIT_HOT, en)
	b.fog = fw0
	# the warm wash on the wall at the root, falling down a little further than it rises
	Paint.spill(b, Paint.src(face, plane, t - hw - 0.3, t + hw + 0.3, y0, y1, WALL_WASH.x, WALL_WASH.y, WALL_WASH.z, 2.4, 1.0), 0.03, Paint.WASH_FOG)
	stats["at"].append([name, P.call(t, out, (y0 + y1) * 0.5)])


## A tight additive halo (as builder.glow, but in the plane facing normal n, so it shows on a face
## that does not look north or south): centre c, half sizes rw (across) and rh (up).
static func halo(b, c: Vector3, n: Vector3, rw: float, rh: float, inten: float, falloff := 2.2) -> void:
	var right := n.cross(Vector3.UP).normalized() * rw
	var up := Vector3(0.0, rh, 0.0)
	var col := LIT_HOT
	col.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, HALO_FOG)
	var qa := c - right - up
	var qb := c + right - up
	var qc := c + right + up
	var qd := c - right + up
	for tr in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(tr[0], n, col, tr[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(tr[1], n, col, tr[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(tr[2], n, col, tr[5], Vector2.ZERO, cu0)


## A clock dial on face `face` under the tower's head (the top solid that is tall enough).
## y (optional, fix round 2): the dial's centre height. Under the head (round 1) a dial stood
## 300 m over the canyon views and no player saw it: with y it goes into the bay of the solid that
## stands there, at that height.
static func _clock(b, sp: Dictionary, face: int, want_y := NAN) -> bool:
	if not is_nan(want_y):
		return _clock_at(b, sp, face, want_y)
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
	# the dial sits in the face composition's open bay (the clock zone, an attic over the order's
	# cornice, first), sized to fit between the piers
	var zs: Array = []
	for z in zones_of.get(String(sp["name"]), []):
		if int(z[0]) == face and int(z[6]) == bsi:
			if (z as Array).size() > 7:
				zs.push_front(z)
			else:
				zs.append(z)
	var attic_y0 := -INF
	if not zs.is_empty():
		var z: Array = zs[0]
		tc = (float(z[2]) + float(z[3])) * 0.5
		R = minf(CLOCK_R, (float(z[3]) - float(z[2])) * 0.5 - 3.4 - 0.4)
		if z.size() > 7:
			attic_y0 = float(z[4])
	if R < 4.0:
		return false
	var yc := by1 - R - 9.0
	if not _clear(sp, face, plane, tc - R - 2.0, tc + R + 2.0, yc - R - 2.0, yc + R + 2.0, bands):
		return false
	_draw_clock(b, sp, face, plane, tc, yc, R, attic_y0)
	return true


static func _clock_at(b, sp: Dictionary, face: int, want_y: float) -> bool:
	# the wanted height first, then the nearest heights round it that are clear of the walkways,
	# stairs, lifts and lit groups on the face
	var ys: Array = []
	for k in 13:
		ys.append(want_y + float((k + 1) / 2) * 8.0 * (1.0 if k % 2 == 1 else -1.0))
	for yc: float in ys:
		if _clock_try(b, sp, face, yc):
			return true
	return false


static func _clock_try(b, sp: Dictionary, face: int, yc: float) -> bool:
	var bands: Array = bands_of.get(String(sp["name"]), [])
	var si := -1
	for s in sp["solids"]:
		si += 1
		if float(s["y0"]) > yc - CLOCK_R - 8.0 or float(s["y1"]) < yc + CLOCK_R + 8.0:
			continue
		var f := [float(s["x0"]), float(s["x1"]), float(s["d0"]), float(s["d1"])]
		var fo := DK.face_of(f, face)
		var plane: float = fo[0]
		for z in zones_of.get(String(sp["name"]), []):
			if int(z[0]) != face or int(z[6]) != si or (z as Array).size() > 7:
				continue
			if float(z[4]) > yc - CLOCK_R - 5.0 or float(z[5]) < yc + CLOCK_R + 5.0:
				continue
			var tc := (float(z[2]) + float(z[3])) * 0.5
			var R := minf(CLOCK_R, (float(z[3]) - float(z[2])) * 0.5 - 3.4 - 0.4)
			if R < 4.0:
				continue
			if not _clear(sp, face, plane, tc - R - 2.0, tc + R + 2.0, yc - R - 2.0, yc + R + 2.0, bands):
				continue
			_draw_clock(b, sp, face, plane, tc, yc, R)
			return true
	return false


## The clock (fix round 2: "a sticker, not a painted lit dial"): a cream dial (DIAL) a little proud
## of a square surround of dark stone in a stepped pier frame; twelve thin dark bar ticks, two
## tapering dark hands (no mark thinner than about half a metre); a tight halo; the dial's light as
## vertex colours on the surround and the frame, a wash on the attic face round and below it, and
## on the front of the cornice that caps the order under the attic.
static func _draw_clock(b, sp: Dictionary, face: int, plane: float, tc: float, yc: float, R := CLOCK_R, attic_y0 := -INF) -> void:
	var os := 1.0 if (face == 0 or face == 2) else -1.0
	var n := DK.face_normal(face)
	var P := func(t: float, y: float, o: float) -> Vector3:
		var pl := plane + os * o
		return Vector3(t, y, -pl) if face < 2 else Vector3(pl, y, -t)
	var dial := Paint.src(face, plane, tc - R, tc + R, yc - R, yc + R, 0.24, 1.7, 0.5, 1.4, 1.0)
	var ex := [yc - R - 1.1, yc, yc + R + 1.1]
	Paint.fbox(face, plane, tc - R - 2.2, tc + R + 2.2, -DK.EMBED, 0.9, yc - R - 2.2, yc + R + 2.2, "flank", [dial], ex)
	Paint.fbox(face, plane, tc - R - 3.4, tc + R + 3.4, -DK.EMBED, 0.5, yc - R - 3.4, yc + R + 3.4, "pier", [dial], ex)
	DK.flush(b)
	# the wash on the attic face round the frame and down to the cornice
	Paint.spill(b, Paint.src(face, plane, tc - R - 3.4, tc + R + 3.4, yc - R - 3.4, yc + R + 3.4, 0.11, 2.4, 0.42, 2.4, 1.0), 0.03, Paint.WASH_FOG)
	# the cornice capping the order under the attic (a pier piece of the composition): its front
	if attic_y0 > -INF:
		var key := Vector2i(int(sp["c"]), int(sp["r"]))
		for pe in DK.piers.get(key, []):
			if int(pe[0]) == face and absf(float(pe[1]) - plane) < 0.5 and absf(float(pe[5]) - (attic_y0 + 0.6)) < 1.0 and float(pe[3]) - float(pe[2]) > 2.0 * R:
				var cpl := plane + os * float(pe[6])
				Paint.spill(b, Paint.src(face, cpl, tc - R - 3.0, tc + R + 3.0, float(pe[5]) + 2.0, float(pe[5]) + 6.0, 0.3, 2.6, 0.5, 2.0, 1.0), 0.03, Paint.WASH_FOG)
				break
	var fw0: float = b.fog
	b.fog = 0.75
	# the dial: a lit disc a little proud of the panel
	var pts := PackedVector3Array()
	for i in DIAL_SEGS:
		var a := TAU * float(i) / float(DIAL_SEGS)
		pts.append(P.call(tc + R * cos(a), yc + R * sin(a), 0.98))
	b.poly(pts, DIAL, n)
	# twelve thin bar ticks, the four quarters a little longer
	for k in 12:
		var a := TAU * float(k) / 12.0
		var ln := 1.6 if k % 3 == 0 else 1.0
		_bar(b, P, tc, yc, a, R * 0.9, 0.5, 1.03, -(R * 0.9 - ln), DIAL_INK, n)
	# the hands: hour toward ten past (short), minute toward two
	_bar(b, P, tc, yc, -1.05, R * 0.56, 0.75, 1.05, 1.2, DIAL_INK, n)
	_bar(b, P, tc, yc, 1.05, R * 0.82, 0.55, 1.07, 1.6, DIAL_INK, n)
	b.fog = fw0
	# a tight halo over the dial
	halo(b, P.call(tc, yc, 1.3), n, R * 1.2, R * 1.2, 0.08, 2.8)
	stats["at"].append(["clock", P.call(tc, yc, 1.0)])


## A bar from the dial's centre at angle a (radians from 12 o'clock, clockwise) out to `length`,
## width w (m), o m proud; tail: how far it runs back past the centre (negative: it starts that far
## out from the centre, a tick).
static func _bar(b, P: Callable, tc: float, yc: float, a: float, length: float, w: float, o: float, tail: float, col: Color, n: Vector3) -> void:
	var dir := Vector2(sin(a), cos(a))
	var nr := Vector2(-dir.y, dir.x) * w * 0.5
	var p0 := Vector2(tc, yc) - dir * tail
	var p1 := Vector2(tc, yc) + dir * length
	b.quad(P.call(p0.x - nr.x, p0.y - nr.y, o), P.call(p1.x - nr.x, p1.y - nr.y, o), P.call(p1.x + nr.x, p1.y + nr.y, o), P.call(p0.x + nr.x, p0.y + nr.y, o), col, n)
