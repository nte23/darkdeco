extends RefCounted
## PART FILE "arch" of the foot kit (foot/foot.gd; the part interface is in its header).
## THE GREAT ARCH (KIT_BRIEF rule 2): the ONE giant composition of a canyon face, readable from
## 300 m in the fog. A deep DARK mouth, 24-40 m wide, three nested reveals stepping back into a
## proud surround of mass, a smooth round or flat-arched head. A low warm glow at its back, near the
## floor, grades upward and lights the reveals and the sill (painted light: one Light.area source
## at the back, so every reveal, the sill, the lip and any foot part nearby take it); the upper two
## thirds stay dark. From far it reads as depth with a warm floor, never as a lit pane.
## No letters, no pane grid, no outline rims: the reveals are mass.
##
## Kinds: "arch", "great_arch" (alias), "arch/cut" (default) or "arch/host" (or "mode": "host").
##
## KEYS (face frame of the face it stands on: t along, o out, y = world height; every key optional)
##   t         0       the arch's centre along the face
##   w         32      the clear width of the mouth (the outermost reveal's opening; 24-40 reads)
##   h         1.4 w   the clear height, sill to the outer crown
##   sill      L1 - h - frame_top - 4   the mouth's floor (world y)
##   head      "flat"  "flat" (a segmental, flat arch: the default, the machine hall's mouth) or
##                     "round" (a half circle)
##   flat      0.34    rise / half width of a "flat" head
##   reveals   3       nested reveals (1-4)
##   step      0.065 w how much each reveal steps in from the one before
##   frame     0.17 w  the surround's mass beside the outer opening (each side)
##   frame_top 0.2 w   the surround's mass above the outer crown
##   o         face root below L1, wall above   the face plane the surround stands on
##   proud     8       how far the surround's front stands out of the face plane (the getaway's rule
##                     on the casino south face: <= 6 above y 80)
##   back      0.4     where the dark back sits, relative to o (negative: the host has a void)
##   rd        0.2 x (proud - back)   how far each reveal steps back; the rest is the dark tunnel
##   plinth    0.22 h  the corbel under the sill (a wedge back into the face; 0: none)
##   base      (sill)  the block runs down to this y (a buttress of the host, no corbel): use it when
##                     the block stands proud of the host's piers, so it never reads as a framed niche
##   glow      1.0     strength of the low warm glow at the back (0: a dark mouth)
##   glow_h    0.36    the share of the clear height the glow climbs before it is gone
##   glow_fog  0.38    fog weight of the lit back (0 = no fog; lower reads further)
##   fog_in    0.8     fog weight of the mouth's inside (below 1: the mouth reads darker than the
##                     surround in the haze, i.e. as depth)
##   inside    ""      silhouettes, dark against the glow: "gantry" (beam, legs, hook), "nose"
##                     (a parked machine's nose), "reels" (a stack of paper reels), "pipes"; a
##                     String or an Array of at most two
##   lip       0       a loading lip in front of the sill, this many metres out (0: none); railed on
##                     its open sides, with floor and rail colliders
##   gap       [0, 9]  the lip's car gap in its front rail: [offset from t, width] ([]: no gap)
## HOST MODE ("arch/host" or "mode": "host"): the host already has the great opening; the part adds
## ONLY the lit back, the lit reveals (additive light on the host's jambs and sill) and the
## silhouettes, inside the given rectangle; no masonry.
##   rect      [t0, t1, y0, y1]  the host's clear opening (y0 = its sill)       REQUIRED
##   front     face o   the plane of the opening's front edge
##   back      front - 6        the plane of the opening's back (the lit back sits just in front)
##   head      "rect"   "rect", "round" or "flat" (the back plate's head follows the host's)
##   glow, glow_h, glow_fog, inside: as above; reveal_glow 0.5 (the additive light on the host's
##   jambs and sill)
## CHEAP (spec "cheap"): no light subdivision; the reveals take an analytic warm tint (flat tones),
## 12 head segments instead of 28.
##
## Example (a canyon face of a hand-built host, below L1):
##   {"kind": "arch", "t": -10.0, "w": 34.0, "sill": -95.0, "proud": 9.0, "inside": "reels", "lip": 6.0}
## Host mode (the casino's root arcade bay):
##   {"kind": "arch/host", "rect": [-14.0, 14.0, 6.0, 52.0], "front": 61.0, "back": 55.0, "head": "round",
##    "inside": "gantry"}

const Light = preload("res://tower/light.gd")

const SIL := Color("#06090b")       ## silhouettes inside the mouth (near-black, flat)
const DARK := Color("#06090b")      ## the mouth's unlit back
const GLOW_LO := Color("#de924e")   ## the glow at the floor (LIT family, painting's #dd9250)
const GLOW_HOT := Color("#f0b070")  ## its heart, a thin band at the very floor
const SEG := 28
const SEG_CHEAP := 12


# =============================================================================================
# geometry (shared by sources() and build())
# =============================================================================================

func _g(k, f: Dictionary, p: Dictionary) -> Dictionary:
	var g := {}
	var host := String(p.get("mode", p.get("type", "cut"))) == "host"
	g["host"] = host
	g["glow"] = float(p.get("glow", 1.0))
	g["glow_h"] = float(p.get("glow_h", 0.36))
	g["glow_fog"] = float(p.get("glow_fog", 0.38))
	g["fog_in"] = float(p.get("fog_in", 0.8))
	g["reveal_glow"] = float(p.get("reveal_glow", 0.5))
	g["seg"] = SEG_CHEAP if k.cheap else SEG
	var ins = p.get("inside", "")
	g["inside"] = ([ins] if String(ins) != "" else []) if ins is String else (ins as Array).slice(0, 2)
	if host:
		var r: Array = p["rect"]
		var t0 := float(r[0])
		var t1 := float(r[1])
		g["tc"] = (t0 + t1) * 0.5
		g["hw"] = [(t1 - t0) * 0.5]
		g["sill"] = float(r[2])
		var top := float(r[3])
		var head := String(p.get("head", "rect"))
		var hw0 := (t1 - t0) * 0.5
		var rise := 0.0
		if head == "round":
			rise = hw0
		elif head == "flat":
			rise = hw0 * float(p.get("flat", 0.34))
		g["rise"] = [rise]
		g["sp"] = top - rise
		g["h"] = top - float(r[2])
		g["front"] = float(p.get("front", f["o"]))
		g["o_back"] = float(p.get("back", float(g["front"]) - 6.0)) + 0.15
		return g
	var w := float(p.get("w", 32.0))
	var h := float(p.get("h", w * 1.4))
	var frame := float(p.get("frame", w * 0.17))
	var frame_top := float(p.get("frame_top", w * 0.2))
	var sill := float(p.get("sill", k.L1 - h - frame_top - 4.0))
	var head := String(p.get("head", "flat"))   # fix round 2: the lead's default, the wide flat-headed mouth
	var n := clampi(int(p.get("reveals", 3)), 1, 4)
	var step := float(p.get("step", w * 0.065))
	var hw0 := w * 0.5
	var flat := float(p.get("flat", 0.34))
	var rise0 := hw0 if head == "round" else hw0 * flat
	var sp := sill + h - rise0
	var o := float(p.get("o", f["root"] if sill + h <= k.L1 else f["wall"]))
	var proud := float(p.get("proud", 8.0))
	var back_rel := float(p.get("back", 0.4))
	var rd := float(p.get("rd", 0.2 * (proud - back_rel)))
	var hws: Array = []
	var rises: Array = []
	var ofs: Array = []
	for i in n:
		var hwi := hw0 - step * i
		hws.append(hwi)
		rises.append(hwi if head == "round" else hwi * flat)
		ofs.append(o + proud - rd * i)
	g["tc"] = float(p.get("t", 0.0))
	g["w"] = w
	g["h"] = h
	g["sill"] = sill
	g["sp"] = sp
	g["hw"] = hws
	g["rise"] = rises
	g["of"] = ofs
	g["o"] = o
	g["front"] = o + proud
	g["o_back"] = minf(o + back_rel, float(ofs[n - 1]) - 0.5)
	g["HB"] = hw0 + frame
	g["top"] = sp + rise0 + frame_top
	g["plinth"] = float(p.get("plinth", h * 0.22))
	g["base"] = float(p.get("base", sill))
	g["lip"] = float(p.get("lip", 0.0))
	g["gap"] = p.get("gap", [0.0, 9.0])
	return g


## The opening's outline in (t, y): left jamb foot, the head from left to right, right jamb foot.
static func _open_pts(tc: float, hw: float, sill: float, sp: float, rise: float, segs: int) -> Array:
	var pts: Array = [Vector2(tc - hw, sill)]
	if rise < 0.05:
		pts.append(Vector2(tc - hw, sp))
		pts.append(Vector2(tc + hw, sp))
	else:
		var R := (hw * hw + rise * rise) / (2.0 * rise)
		var cy := sp + rise - R
		var phi := asin(clampf(hw / R, -1.0, 1.0))
		for i in segs + 1:
			var th := PI * 0.5 + phi - 2.0 * phi * float(i) / float(segs)
			pts.append(Vector2(tc + R * cos(th), cy + R * sin(th)))
		pts[1] = Vector2(tc - hw, sp)
		pts[pts.size() - 1] = Vector2(tc + hw, sp)
	pts.append(Vector2(tc + hw, sill))
	return pts


# =============================================================================================
# the part interface
# =============================================================================================

func sources(k, f: Dictionary, p: Dictionary) -> Array:
	var g := _g(k, f, p)
	if float(g["glow"]) <= 0.01:
		return []
	var hw: float = (g["hw"] as Array)[(g["hw"] as Array).size() - 1]
	var gh: float = float(g["glow_h"]) * float(g["h"])
	var yc: float = float(g["sill"]) + gh * 0.22
	var c: Vector3 = k.w3(f, g["tc"], float(g["o_back"]) + 0.3, yc)
	var reach := clampf(float(g["h"]) * 0.24, 6.0, 12.0)   # fix round 2: the glow grades further up the reveals
	return [Light.area(c, k.n3(f), k.t3(f) * hw * 0.85, Vector3(0, gh * 0.22, 0), 0.9 * float(g["glow"]), reach, Vector2(0.6, 0.0))]


func build(k, f: Dictionary, p: Dictionary):
	var g := _g(k, f, p)
	if bool(g["host"]):
		return _build_host(k, f, g)
	var tc: float = g["tc"]
	var HB: float = g["HB"]
	var base_y: float = float(g["sill"]) - float(g["plinth"])
	if k.in_keepout(f, tc - HB, tc + HB, base_y, g["top"], "arch"):
		return null
	var fog0: float = k.b.fog
	_surround(k, f, g)
	k.b.fog = float(g["fog_in"])
	_reveals(k, f, g)
	_back(k, f, g)
	k.b.fog = _sil_fog(g)
	_inside(k, f, g)
	k.b.fog = fog0
	if float(g["lip"]) > 0.0:
		_lip(k, f, g)
	return {"note": "arch %s t%.0f w%.0f sill %.0f%s" % [f["name"], tc, g["w"], g["sill"], (" " + str(g["inside"])) if not (g["inside"] as Array).is_empty() else ""]}


# =============================================================================================
# the surround (mass): the block's sides and top, the outer ring with its spandrels, the corbel
# =============================================================================================

func _surround(k, f: Dictionary, g: Dictionary) -> void:
	var tc: float = g["tc"]
	var HB: float = g["HB"]
	var sill: float = g["sill"]
	var top: float = g["top"]
	var o: float = g["o"]
	var of0: float = (g["of"] as Array)[0]
	var N: Vector3 = k.n3(f)
	var T: Vector3 = k.t3(f)
	var P := func(t: float, oo: float, y: float) -> Vector3: return k.w3(f, t, oo, y)
	# sides and top of the block (the back against the host's face is hidden but closed); with "base"
	# the block runs on down to it (a buttress of the host, not a framed niche) and needs no corbel
	var lo: float = minf(float(g["base"]), sill)
	for s: float in [-1.0, 1.0]:
		var tt := tc + s * HB
		k.q(P.call(tt, o, lo), P.call(tt, of0, lo), P.call(tt, of0, top), P.call(tt, o, top), k.SH_PIER, T * s)
	k.q(P.call(tc - HB, o, top), P.call(tc + HB, o, top), P.call(tc + HB, of0, top), P.call(tc - HB, of0, top), k.SH_WALL, Vector3.UP)
	k.q(P.call(tc + HB, o, lo), P.call(tc - HB, o, lo), P.call(tc - HB, o, top), P.call(tc + HB, o, top), k.SH_WALL, -N)
	var pl: float = g["plinth"]
	var pts: Array
	if lo < sill - 0.5:
		k.q(P.call(tc - HB, of0, lo), P.call(tc + HB, of0, lo), P.call(tc + HB, of0, sill), P.call(tc - HB, of0, sill), k.SH_PIER, N)
		k.q(P.call(tc - HB, o, lo), P.call(tc - HB, of0, lo), P.call(tc + HB, of0, lo), P.call(tc + HB, o, lo), k.SH_UNDER, Vector3.DOWN)
		pl = -1.0
	# the corbel under the sill: a wedge back into the face; its top is the mouth's floor
	if pl < 0.0:
		pass
	elif pl > 0.5:
		pts = [Vector2(o, sill), Vector2(of0, sill), Vector2(of0, sill - pl * 0.35), Vector2(o, sill - pl)]
	else:
		pts = [Vector2(o, sill), Vector2(of0, sill), Vector2(of0, sill - 1.5), Vector2(o, sill - 1.5)]
	if pl >= 0.0:
		k.prism(k.w3(f, 0.0, 0.0, 0.0), N, T, pts, tc - HB, tc + HB, k.SH_PIER)
	# the outer ring at the front: jamb strips and two spandrel fans from the top corners
	var hw0: float = (g["hw"] as Array)[0]
	var op := _open_pts(tc, hw0, sill, g["sp"], (g["rise"] as Array)[0], g["seg"])
	var sh: Callable = k.SH_PIER
	var F := func(v: Vector2) -> Vector3: return k.w3(f, v.x, of0, v.y)
	var last := op.size() - 1
	_poly(k, [F.call(Vector2(tc - HB, sill)), F.call(op[0]), F.call(op[1]), F.call(Vector2(tc - HB, op[1].y))], sh, N)
	_poly(k, [F.call(op[last]), F.call(Vector2(tc + HB, sill)), F.call(Vector2(tc + HB, op[last - 1].y)), F.call(op[last - 1])], sh, N)
	var CL: Vector3 = F.call(Vector2(tc - HB, top))
	var CR: Vector3 = F.call(Vector2(tc + HB, top))
	var CM: Vector3 = F.call(Vector2(tc, top))
	var head: Array = op.slice(1, last)       # the head's points, left to right
	var mid := int(head.size() / 2.0)
	k.b.tri(CL, F.call(Vector2(tc - HB, (head[0] as Vector2).y)), F.call(head[0]), sh, N)
	for i in mid:
		k.b.tri(CL, F.call(head[i]), F.call(head[i + 1]), sh, N)
	k.b.tri(CL, F.call(head[mid]), CM, sh, N)
	k.b.tri(CR, CM, F.call(head[mid]), sh, N)
	for i in range(mid, head.size() - 1):
		k.b.tri(CR, F.call(head[i]), F.call(head[i + 1]), sh, N)
	k.b.tri(CR, F.call(head[head.size() - 1]), F.call(Vector2(tc + HB, (head[head.size() - 1] as Vector2).y)), sh, N)


## A planar polygon (convex, fan from its first point) with the painted light of the sources near it.
func _poly(k, pts: Array, sh: Callable, n: Vector3) -> void:
	var lo: Vector3 = pts[0]
	var hi: Vector3 = pts[0]
	for v: Vector3 in pts:
		lo = lo.min(v)
		hi = hi.max(v)
	k._near = k._reach(lo, hi)
	for i in range(1, pts.size() - 1):
		k.b.tri(pts[0], pts[i], pts[i + 1], sh, n)
	k._near = []


# =============================================================================================
# the reveals: each layer's ring (between the opening before it and its own) and its intrados
# =============================================================================================

func _reveals(k, f: Dictionary, g: Dictionary) -> void:
	var tc: float = g["tc"]
	var sill: float = g["sill"]
	var sp: float = g["sp"]
	var hws: Array = g["hw"]
	var rises: Array = g["rise"]
	var ofs: Array = g["of"]
	var n := hws.size()
	var N: Vector3 = k.n3(f)
	var T: Vector3 = k.t3(f)
	var shades: Array = [k.SH_PIER, k.SH_WALL, k.SH_RECESS, k.SH_RECESS]
	var prev: Array = []
	for i in n:
		var op := _open_pts(tc, hws[i], sill, sp, rises[i], g["seg"])
		var ofr: float = ofs[i]
		var ob: float = ofs[i + 1] if i + 1 < n else float(g["o_back"])
		# the ring between the opening before and this one, at this layer's front plane
		if i > 0:
			var sh: Callable = shades[mini(i, 3)]
			for j in op.size() - 1:
				var a: Vector2 = prev[j]
				var c: Vector2 = prev[j + 1]
				var d: Vector2 = op[j + 1]
				var e: Vector2 = op[j]
				_poly(k, [k.w3(f, a.x, ofr, a.y), k.w3(f, c.x, ofr, c.y), k.w3(f, d.x, ofr, d.y), k.w3(f, e.x, ofr, e.y)], sh, N)
		# the intrados: the opening's sides and head from this front plane back to the next
		var shi: Callable = _reveal_shade(k, g) if k.cheap else k.SH_RECESS
		for j in op.size() - 1:
			var a: Vector2 = op[j]
			var c: Vector2 = op[j + 1]
			var e := c - a
			var n2 := Vector2(e.y, -e.x).normalized()
			var nn := (T * n2.x + Vector3(0, n2.y, 0)).normalized()
			k.q(k.w3(f, a.x, ofr, a.y), k.w3(f, c.x, ofr, c.y), k.w3(f, c.x, ob, c.y), k.w3(f, a.x, ob, a.y), shi, nn)
		prev = op


## Cheap mode: the reveals take an analytic warm tint (low near the back, gone by glow_h).
## The Callable must not hold the core (k keeps the last shade: a cycle would leak the builder).
func _reveal_shade(k, g: Dictionary) -> Callable:
	var st: Callable = k.stone_fn
	var wall: Color = k.pal["WALL"]
	var wall_x: Color = k.pal["WALL_X"]
	var warm: Color = Color(k.pal["LIT"]).darkened(0.25)
	var glow: float = g["glow"]
	var sill: float = g["sill"]
	var gh: float = maxf(float(g["glow_h"]) * float(g["h"]), 1.0)
	return func(p: Vector3, n: Vector3) -> Color:
		var base: Color = st.call(wall_x if absf(n.x) > absf(n.z) else wall, p, n).darkened(0.32)
		if glow <= 0.01:
			return base
		var u := clampf((p.y - sill) / gh, 0.0, 1.0)
		return base.lerp(warm, glow * pow(1.0 - u, 2.0) * 0.45)


# =============================================================================================
# the back: the innermost opening closed by a plate whose low part glows and grades up into dark
# =============================================================================================

func _back(k, f: Dictionary, g: Dictionary) -> void:
	var hws: Array = g["hw"]
	var hw: float = hws[hws.size() - 1]
	var rise: float = (g["rise"] as Array)[hws.size() - 1]
	_plate(k, f, g, g["tc"], hw, g["sill"], g["sp"], rise, g["o_back"])


func _plate(k, f: Dictionary, g: Dictionary, tc: float, hw: float, sill: float, sp: float, rise: float, ob: float) -> void:
	var N: Vector3 = k.n3(f)
	var gh: float = maxf(float(g["glow_h"]) * float(g["h"]), 1.0)
	var glow: float = g["glow"]
	var col := func(t: float, y: float) -> Color:
		if glow <= 0.01:
			return DARK
		var u := clampf((y - sill) / gh, 0.0, 1.0)
		var s := clampf(absf(t - tc) / maxf(hw, 0.1), 0.0, 1.0)
		var a := glow * pow(1.0 - u, 1.7) * (1.0 - 0.55 * smoothstep(0.45, 1.0, s))
		var c := DARK.lerp(GLOW_LO, clampf(a, 0.0, 1.0))
		if u < 0.16:
			c = c.lerp(GLOW_HOT, clampf(glow * (1.0 - u / 0.16) * 0.6 * (1.0 - s * 0.6), 0.0, 1.0))
		return c
	var fog0: float = k.b.fog
	k.b.fog = float(g["glow_fog"]) if glow > 0.01 else float(g["fog_in"])
	# the rectangle sill..sp in a grid (rows crowd near the floor, where the glow changes)
	var cols := 4 if k.cheap else 10
	var rows_y: Array = [sill]
	var yk := [0.04, 0.12, 0.25, 0.45, 0.7, 1.0, 1.4]
	for v: float in yk:
		var y := sill + gh * v
		if y < sp - 0.2:
			rows_y.append(y)
	rows_y.append(sp)
	for i in cols:
		var t0 := tc - hw + 2.0 * hw * float(i) / cols
		var t1 := tc - hw + 2.0 * hw * float(i + 1) / cols
		for j in rows_y.size() - 1:
			var y0: float = rows_y[j]
			var y1: float = rows_y[j + 1]
			var cs := [col.call(t0, y0), col.call(t1, y0), col.call(t1, y1), col.call(t0, y1)]
			var ps := [k.w3(f, t0, ob, y0), k.w3(f, t1, ob, y0), k.w3(f, t1, ob, y1), k.w3(f, t0, ob, y1)]
			var shp := func(p: Vector3, _n: Vector3) -> Color:
				var best := 0
				var bd := INF
				for m in 4:
					var dd: float = (p - (ps[m] as Vector3)).length_squared()
					if dd < bd:
						bd = dd
						best = m
				return cs[best]
			k.b.quad(ps[0], ps[1], ps[2], ps[3], shp, N)
	# the head (a fan from the springing line's middle), dark
	if rise > 0.05:
		var op := _open_pts(tc, hw, sill, sp, rise, g["seg"])
		var head: Array = op.slice(1, op.size() - 1)
		var c0: Vector3 = k.w3(f, tc, ob, sp)
		var shd := func(p: Vector3, _n: Vector3) -> Color: return col.call(tc, p.y)
		for i in head.size() - 1:
			var a: Vector2 = head[i]
			var c: Vector2 = head[i + 1]
			k.b.tri(c0, k.w3(f, a.x, ob, a.y), k.w3(f, c.x, ob, c.y), shd, N)
	k.b.fog = fog0


## The silhouettes' fog weight: near the lit back's, so they sit dark on the glow and melt into the
## dark above it (no bars or letters drawn against the upper dark).
static func _sil_fog(g: Dictionary) -> float:
	if float(g["glow"]) <= 0.01:
		return float(g["fog_in"])
	return float(g["glow_fog"])


# =============================================================================================
# silhouettes inside, dark against the glow (one or two, big)
# =============================================================================================

func _inside(k, f: Dictionary, g: Dictionary) -> void:
	var hws: Array = g["hw"]
	var hw: float = hws[hws.size() - 1]
	var tc: float = g["tc"]
	var sill: float = g["sill"]
	var h: float = g["h"]
	var ob: float = g["o_back"]
	var kinds: Array = g["inside"]
	var N: Vector3 = k.n3(f)
	var T: Vector3 = k.t3(f)
	var sh := func(_p: Vector3, _n: Vector3) -> Color: return SIL
	var org: Vector3 = k.w3(f, 0.0, 0.0, 0.0)
	for idx in kinds.size():
		var kind := String(kinds[idx])
		# two silhouettes: the first a little left, the second a little right, at different depths
		var off := 0.0 if kinds.size() == 1 else (-0.28 if idx == 0 else 0.3) * hw
		var o0 := ob + 0.8 + 1.5 * idx
		match kind:
			"gantry":
				# a travelling crane: two legs up out of the glow, the beam high in the dark, one cable
				# and a big hook hanging down into the glow
				var yb := sill + h * 0.56
				var bh := maxf(h * 0.04, 1.4)
				var lx := hw * 0.8
				var lw := maxf(hw * 0.05, 0.8)
				k.fbox(f, tc - lx - lw, tc + lx + lw, o0, o0 + 1.8, yb, yb + bh, sh)
				for s: float in [-1.0, 1.0]:
					var lc := tc + s * lx
					k.prism(org, T, N, [Vector2(lc - lw * 2.6, sill), Vector2(lc + lw * 2.6, sill), Vector2(lc + lw, yb), Vector2(lc - lw, yb)], o0, o0 + 1.8, sh)
				var hs := maxf(h / 26.0, 1.0)
				var hx := tc + off + hw * 0.12
				var hy := sill + h * 0.14
				k.fbox(f, hx - 0.15 * hs, hx + 0.15 * hs, o0 + 0.7, o0 + 1.1, hy + 2.6 * hs, yb, sh, false, false)   # the cable
				var blk: Array = []
				for i in 10:
					var th := TAU * float(i) / 10.0
					blk.append(Vector2(hx + 0.75 * hs * cos(th), hy + 2.2 * hs + 0.95 * hs * sin(th)))
				k.prism(org, T, N, blk, o0 + 0.4, o0 + 1.4, sh)                                              # the block
				k.fbox(f, hx - 0.28 * hs, hx + 0.28 * hs, o0 + 0.5, o0 + 1.3, hy - 0.2 * hs, hy + 1.4 * hs, sh)   # the shank
				k.fbox(f, hx - 0.28 * hs, hx + 1.5 * hs, o0 + 0.5, o0 + 1.3, hy - 0.75 * hs, hy - 0.2 * hs, sh)   # the bow
				k.fbox(f, hx + 0.98 * hs, hx + 1.5 * hs, o0 + 0.5, o0 + 1.3, hy - 0.2 * hs, hy + 0.55 * hs, sh)   # the tip
			"nose":
				var a := hw * 0.5
				var ht := h * 0.2
				var pts: Array = [Vector2(tc + off, sill)]
				for i in 13:
					var th := PI * float(i) / 12.0
					var c := cos(th)
					var s := sin(th)
					pts.append(Vector2(tc + off - a * signf(c) * pow(absf(c), 0.6), sill + ht * pow(s, 0.45)))
				k.prism(org, T, N, pts, o0, o0 + 9.0, sh)
				var ca := a * 0.38
				k.fbox(f, tc + off - ca, tc + off + ca, o0 + 1.0, o0 + 5.0, sill + ht * 0.9, sill + ht * 1.28, sh)
			"reels":
				var r := hw * 0.21
				var cs: Array = [Vector2(-2.0, 0.0), Vector2(0.0, 0.0), Vector2(2.0, 0.0), Vector2(-1.0, 1.732), Vector2(1.0, 1.732), Vector2(0.0, 3.464)]
				for c: Vector2 in cs:
					var cx := tc + off + c.x * r * 1.01
					var cy := sill + r + c.y * r
					var pts: Array = []
					for i in 16:
						var th := TAU * float(i) / 16.0
						pts.append(Vector2(cx + r * 0.97 * cos(th), cy + r * 0.97 * sin(th)))
					k.prism(org, T, N, pts, o0, o0 + r * 1.6, sh)
			"pipes":
				# two big pipes rising out of the glow, each turning across the mouth high in the dark
				var r := maxf(h * 0.04, 1.1)
				for m in 2:
					var sg := -1.0 if m == 0 else 1.0
					var vx := tc + off + hw * (-0.3 if m == 0 else 0.22)
					var rr := r * (1.0 if m == 0 else 0.75)
					var oc := o0 + 1.6 + 3.2 * m
					var yr := sill + h * (0.5 if m == 0 else 0.62)
					k.fbox(f, vx - rr, vx + rr, oc - rr, oc + rr, sill, yr + rr, sh, true, true)
					var tend := tc + sg * (hw + 0.5)
					var pts: Array = []
					for i in 12:
						var th := TAU * float(i) / 12.0
						pts.append(Vector2(oc + rr * cos(th), yr + rr * sin(th)))
					k.prism(org, N, T, pts, minf(vx, tend), maxf(vx, tend), sh)
					k.fbox(f, vx - rr * 1.5, vx + rr * 1.5, oc - rr * 1.5, oc + rr * 1.5, sill, sill + rr * 1.2, sh, true, false)   # its foot
			_:
				k.note("arch: unknown inside kind %s" % kind)


# =============================================================================================
# the loading lip: a slab in front of the sill, railed on its open sides with a car gap
# =============================================================================================

func _lip(k, f: Dictionary, g: Dictionary) -> void:
	var tc: float = g["tc"]
	var hw0: float = (g["hw"] as Array)[0]
	var sill: float = g["sill"]
	var of0: float = g["front"]
	var lip: float = g["lip"]
	var t0 := tc - hw0 - 1.0
	var t1 := tc + hw0 + 1.0
	var o1 := of0 + lip
	k.fbox(f, t0, t1, of0 - 0.3, o1, sill - 1.4, sill, k.SH_DECK)
	var ri := 0.3
	var gap: Array = g["gap"]
	var segs: Array = [[t0 + ri, t1 - ri]]
	if gap.size() == 2 and float(gap[1]) > 0.5:
		var gc := tc + float(gap[0])
		segs = [[t0 + ri, gc - float(gap[1]) * 0.5], [gc + float(gap[1]) * 0.5, t1 - ri]]
	var yr := sill
	for sgm in segs:
		if float(sgm[1]) - float(sgm[0]) < 0.5:
			continue
		k.rail(k.w3(f, sgm[0], o1 - ri, yr), k.w3(f, sgm[1], o1 - ri, yr))
		k.wall_f(f, sgm[0], sgm[1], o1 - 0.35, o1, yr)
	for s: float in [-1.0, 1.0]:
		var te := t0 + ri if s < 0.0 else t1 - ri
		k.rail(k.w3(f, te, of0, yr), k.w3(f, te, o1 - ri, yr))
		var tb := t0 if s < 0.0 else t1 - 0.35
		k.wall_f(f, tb, tb + 0.35, of0, o1, yr)
	# floors: the lip and the mouth (to the back), blockers on the mouth's jambs and back
	k.floor_f(f, t0, t1, of0 - 0.3, o1, sill)
	var hws: Array = g["hw"]
	var ofs: Array = g["of"]
	for i in hws.size():
		var hwi: float = hws[i]
		var oa: float = ofs[i + 1] if i + 1 < hws.size() else float(g["o_back"])
		k.floor_f(f, tc - hwi, tc + hwi, oa, ofs[i], sill)
		for s: float in [-1.0, 1.0]:
			var tj := tc + s * hwi
			k.wall_f(f, minf(tj, tj + s * 0.6), maxf(tj, tj + s * 0.6), oa, ofs[i], sill, 6.0)
	var hl: float = hws[hws.size() - 1]
	k.wall_f(f, tc - hl, tc + hl, float(g["o_back"]) - 0.6, g["o_back"], sill, 6.0)


# =============================================================================================
# host mode: the host's own opening, lit at the back (no masonry)
# =============================================================================================

func _build_host(k, f: Dictionary, g: Dictionary):
	var tc: float = g["tc"]
	var hw: float = (g["hw"] as Array)[0]
	var sill: float = g["sill"]
	var sp: float = g["sp"]
	var rise: float = (g["rise"] as Array)[0]
	var ob: float = g["o_back"]
	var fr: float = g["front"]
	var fog0: float = k.b.fog
	_plate(k, f, g, tc, hw, sill, sp, rise, ob)
	k.b.fog = _sil_fog(g)
	_inside(k, f, g)
	k.b.fog = fog0
	# the host's jambs and sill catch the glow: additive light laid just in front of them
	var gl: float = float(g["glow"]) * float(g["reveal_glow"])
	if gl > 0.01 and not k.cheap:
		var gh: float = maxf(float(g["glow_h"]) * float(g["h"]), 1.0)
		var T: Vector3 = k.t3(f)
		var N: Vector3 = k.n3(f)
		var hot := Color(GLOW_LO.r, GLOW_LO.g, GLOW_LO.b, 0.8)
		var mid := Color(GLOW_LO.r, GLOW_LO.g, GLOW_LO.b, 0.35)
		var cold := Color(GLOW_LO.r, GLOW_LO.g, GLOW_LO.b, 0.0)
		for s: float in [-1.0, 1.0]:
			var tj := tc + s * (hw - 0.06)
			var pa: Vector3 = k.w3(f, tj, ob, sill)
			k.b.view_origin = pa - T * s * 1000.0
			k.b.glow_poly(PackedVector3Array([k.w3(f, tj, ob, sill), k.w3(f, tj, fr, sill), k.w3(f, tj, fr, sill + gh * 0.5), k.w3(f, tj, ob, sill + gh * 1.1)]),
				[hot, mid, cold, cold], gl, 0.6)
		var py: float = sill + 0.06
		k.b.view_origin = k.w3(f, tc, ob, py) + Vector3.UP * 1000.0
		k.b.glow_poly(PackedVector3Array([k.w3(f, tc - hw, ob, py), k.w3(f, tc + hw, ob, py), k.w3(f, tc + hw, fr, py), k.w3(f, tc - hw, fr, py)]),
			[hot, hot, mid, mid], gl, 0.6)
		k.b.view_origin = k.w3(f, tc, fr, sill) + N * 1000.0
	return {"note": "arch host %s t%.0f w%.0f%s" % [f["name"], tc, hw * 2.0, (" " + str(g["inside"])) if not (g["inside"] as Array).is_empty() else ""]}
