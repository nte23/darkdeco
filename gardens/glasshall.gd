extends RefCounted
## THE GARDENS: a glass PALM HALL, drawn with the game's own shaders (statics only).
##   const GHall = preload("res://gardens/glasshall.gd")
##
## Nothing in the game is see-through: surfaces and window panes are opaque, overlays are alpha
## sheets (one unsorted mesh per buffer), glows are additive. So the "glass" of a palm hall is drawn
## in one of three ways (MODE_*), and everything else (stone base, steel ribs, the garden inside,
## the warm lamps and haze) is the same in all three:
##   MODE_OPEN   open ribs: no glass surface at all; the warm interior (lit beds, palms, additive
##               haze cards) shows between the ribs, and from inside one looks out at the sky
##   MODE_SHEEN  open ribs plus a faint alpha sheen card per glass bay, every hall face in its own
##               buffer (overlay material) so the engine can sort the faces against each other
##   MODE_PANES  opaque lit panes (window buffer), brighter low and dimmer high, dark palm
##               silhouettes laid just outside them; inside, dark night-glass panes face inward
##
## Usage:
##   var s := GHall.spec(x_centre, floor_y, d_front)        # 60 x 80 m, walls 20 m, vault r 30
##   var stats := GHall.build(b, s, GHall.MODE_PANES)       # returns vertex counts per buffer
## Axes as in gardens/plan.gd: x east, d north (world z = -d), y up; d_front is the south gable.
## Every face gets an explicit normal (no dependence on b.view_origin). Plants are both-sided.

const Plan = preload("res://gardens/plan.gd")
const GKit = preload("res://gardens/kit.gd")

const MODE_OPEN := "open"
const MODE_SHEEN := "sheen"
const MODE_PANES := "panes"

# ---- the hall (defaults of spec(); every one is a parameter) ----
const W := 60.0            ## width (m); the vault is a half circle of radius W / 2
const DEPTH := 80.0        ## gable to gable (m)
const WALL := 20.0         ## straight glass side wall up to the spring line (m)
const DADO := 4.4          ## stone base course round the hall (m); the glass starts on it
const DADO_T := 1.2        ## its thickness (m)
const DOOR_W := 4.0        ## door openings in the stone base (m)
const DOOR_H := 3.6
const PODIUM := 1.5        ## the stone podium the hall stands on reaches this far out (m)
const BAY := 6.0           ## main ribs about every BAY m (along the nave and across the gables)
const TRANSOM := 12.0      ## a thin horizontal bar this high above the floor (side walls, gables)
const ARC_SEGS := 20       ## facets of the vault and of the gable arch (rays of the fan every 2)
const PURLINS := [4, 10, 16]  ## thin bars along the vault at these facet boundaries
const HUB_R := 4.0         ## the solid half-disc hub of the south fan
const RING_R := 13.0       ## the thin ring of the south fan

const RIB_W := 0.45        ## main rib width and depth (m)
const RIB_T := 0.7
const BAR_W := 0.16        ## thin bars
const BAR_T := 0.3

# ---- colours ----
const STEEL := Color("#12181b")          ## steel seen from outside (against the glow)
const STEEL_IN_LO := Color("#5e4631")    ## steel seen from inside, low: lamp-washed bronze
const STEEL_IN_HI := Color("#1c1d1d")    ## the same up in the vault
const STONE := Color("#2c3337")          ## the stone base outside (Plan.CONC_SHADE)
const STONE_IN := Color("#5a4c42")       ## the stone base inside, lamp-washed
const PODIUM_TOP := Color("#1a2125")
const FLOOR := Color("#221f1c")
const PATH := Color("#4a3f35")
const KERB := Color("#4d4239")
const SOIL := Color("#171b14")
const TRUNK := Color("#2c241d")
const TRUNK_LIT := Color("#5b4430")
const PANE_LO := Color("#eaa556")        ## lit glass low
const PANE_HI := Color("#7a5636")        ## lit glass high in the vault
const NIGHT_GLASS := Color("#16222a")    ## the inner face of the panes (seen from inside)
const SHEEN_LO := Color(0.80, 0.56, 0.32, 0.24)   ## sheen card colour and opacity, low ...
const SHEEN_HI := Color(0.40, 0.50, 0.56, 0.20)   ## ... and high (a cool sky reflection)
const SILHOUETTE := Color("#1f2219")     ## palm shapes painted on the outside of lit panes (mixed with the pane)


## The hall's numbers. xc: centre x; fy: floor y; d0: the south gable's plane (plan d).
static func spec(xc: float, fy: float, d0: float, opts: Dictionary = {}) -> Dictionary:
	var w: float = opts.get("w", W)
	var depth: float = opts.get("depth", DEPTH)
	var wall: float = opts.get("wall", WALL)
	var nb := maxi(1, int(round(depth / BAY)))
	return {"xc": xc, "y": fy, "d0": d0, "d1": d0 + depth, "w": w, "r": w * 0.5,
		"x0": xc - w * 0.5, "x1": xc + w * 0.5, "spring": fy + wall, "top": fy + wall + w * 0.5,
		"g0": fy + DADO, "bays": nb, "seed": int(opts.get("seed", 7))}


## World point from plan coordinates.
static func P(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## Builds one hall; mode MODE_OPEN / MODE_SHEEN / MODE_PANES. Returns
## {ms, surf, win, glow, over, custom, panels} (vertex counts added by this call).
static func build(b, s: Dictionary, mode: String) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var v_s: int = b.surf.size()
	var v_w: int = b.win.size()
	var v_g: int = b.glowbuf.size()
	var v_o: int = b.over.size()
	_stone(b, s)
	_ribs(b, s)
	_garden(b, s)
	var pl := panels(s)
	var custom := 0
	if mode == MODE_SHEEN:
		custom = _sheen(b, pl)
	elif mode == MODE_PANES:
		_panes(b, s, pl)
	return {"ms": float(Time.get_ticks_usec() - t0) / 1000.0, "surf": b.surf.size() - v_s,
		"win": b.win.size() - v_w, "glow": b.glowbuf.size() - v_g, "over": b.over.size() - v_o,
		"custom": custom, "panels": pl.size()}


# -------------------------------------------------------------------------------------------
# STONE: podium, base course with door openings

static func _stone(b, s: Dictionary) -> void:
	var y: float = s.y
	var x0: float = s.x0
	var x1: float = s.x1
	var d0: float = s.d0
	var d1: float = s.d1
	var pod := [STONE, STONE, STONE, STONE, PODIUM_TOP]
	GKit.box(b, x0 - PODIUM, x1 + PODIUM, y - 2.0, y, d0 - PODIUM, d1 + PODIUM, pod, true, false)
	var t := DADO_T
	var hw := DOOR_W * 0.5
	var mx: float = s.xc
	var md := (d0 + d1) * 0.5
	# outside faces STONE, inside faces lamp-washed; [S, E, N, W, top]
	# south and north courses (along x), a door in the middle of each
	for side in [[d0 - t * 0.5, d0 + t * 0.5, true], [d1 - t * 0.5, d1 + t * 0.5, false]]:
		var da: float = side[0]
		var db: float = side[1]
		var south: bool = side[2]
		var cols := [STONE, STONE_IN, STONE_IN, STONE_IN, PODIUM_TOP] if south else [STONE_IN, STONE_IN, STONE, STONE_IN, PODIUM_TOP]
		GKit.box(b, x0 - t * 0.5, mx - hw, y, s.g0, da, db, cols, true, false)
		GKit.box(b, mx + hw, x1 + t * 0.5, y, s.g0, da, db, cols, true, false)
		GKit.box(b, mx - hw, mx + hw, y + DOOR_H, s.g0, da, db, cols, false, true)
	# east and west courses (along d), a door in the middle of each
	for side in [[x0 - t * 0.5, x0 + t * 0.5, true], [x1 - t * 0.5, x1 + t * 0.5, false]]:
		var xa: float = side[0]
		var xb: float = side[1]
		var west: bool = side[2]
		var cols := [STONE_IN, STONE_IN, STONE_IN, STONE, PODIUM_TOP] if west else [STONE_IN, STONE, STONE_IN, STONE_IN, PODIUM_TOP]
		GKit.box(b, xa, xb, y, s.g0, d0 + t * 0.5, md - hw, cols, true, false)
		GKit.box(b, xa, xb, y, s.g0, md + hw, d1 - t * 0.5, cols, true, false)
		GKit.box(b, xa, xb, y + DOOR_H, s.g0, md - hw, md + hw, cols, false, true)
	# a warm light in each doorway (painted, crossed discs)
	for p in [P(mx, y + 2.2, d0), P(mx, y + 2.2, d1), P(x0, y + 2.2, md), P(x1, y + 2.2, md)]:
		GKit.halo(b, p, 2.6, Plan.WARM, 0.55)


# -------------------------------------------------------------------------------------------
# RIBS: one steel bar between two points; nrm = the glass's outward normal there

static func bar(b, a: Vector3, c: Vector3, nrm: Vector3, w: float, t: float, fy: float) -> void:
	var f := (c - a).normalized()
	var n := (nrm - f * nrm.dot(f)).normalized()
	var sd := f.cross(n).normalized()
	var hw := sd * (w * 0.5)
	var ht := n * (t * 0.5)
	var a2 := a - f * (w * 0.5)
	var c2 := c + f * (w * 0.5)
	var o0 := a2 + ht - hw
	var o1 := a2 + ht + hw
	var o2 := c2 + ht + hw
	var o3 := c2 + ht - hw
	var i0 := a2 - ht - hw
	var i1 := a2 - ht + hw
	var i2 := c2 - ht + hw
	var i3 := c2 - ht - hw
	var hm := clampf(((a.y + c.y) * 0.5 - fy) / 46.0, 0.0, 1.0)
	var cin := STEEL_IN_LO.lerp(STEEL_IN_HI, pow(hm, 0.7))
	var cside := STEEL.lerp(cin, 0.45)
	b.quad(o0, o1, o2, o3, STEEL, n)
	b.quad(i0, i1, i2, i3, cin, -n)
	b.quad(o1, o2, i2, i1, cside, sd)
	b.quad(o0, o3, i3, i0, cside, -sd)
	b.quad(o0, o1, i1, i0, STEEL, -f)
	b.quad(o3, o2, i2, i3, STEEL, f)


## A point on the arch / vault: angle a (0 east .. PI west) at plan depth d.
static func _arc(s: Dictionary, a: float, d: float, r: float = -1.0) -> Vector3:
	var rr: float = s.r if r < 0.0 else r
	return P(s.xc + cos(a) * rr, s.spring + sin(a) * rr, d)


static func _ribs(b, s: Dictionary) -> void:
	var fy: float = s.y
	var nb: int = s.bays
	var dl: float = (s.d1 - s.d0) / float(nb)
	var east := Vector3(1, 0, 0)
	var west := Vector3(-1, 0, 0)
	# main ribs across the nave: posts on both side walls and the arch over the vault
	for k in nb + 1:
		var d: float = s.d0 + dl * float(k)
		var end := k == 0 or k == nb
		var w := RIB_W * (1.8 if end else 1.0)
		var t := RIB_T * (1.3 if end else 1.0)
		bar(b, P(s.x1, s.g0, d), P(s.x1, s.spring, d), east, w, t, fy)
		bar(b, P(s.x0, s.g0, d), P(s.x0, s.spring, d), west, w, t, fy)
		for j in ARC_SEGS:
			var a0 := PI * float(j) / float(ARC_SEGS)
			var a1 := PI * float(j + 1) / float(ARC_SEGS)
			var am := (a0 + a1) * 0.5
			bar(b, _arc(s, a0, d), _arc(s, a1, d), Vector3(cos(am), sin(am), 0), w, t, fy)
	# long bars: eaves (thick), the transom on the side walls, the vault purlins (thin)
	for xs in [[s.x1, east], [s.x0, west]]:
		bar(b, P(xs[0], s.spring, s.d0), P(xs[0], s.spring, s.d1), xs[1], RIB_W * 1.4, RIB_T, fy)
		bar(b, P(xs[0], fy + TRANSOM, s.d0), P(xs[0], fy + TRANSOM, s.d1), xs[1], BAR_W, BAR_T, fy)
		bar(b, P(xs[0], s.g0, s.d0), P(xs[0], s.g0, s.d1), xs[1], RIB_W, RIB_T * 0.8, fy)
	for j in PURLINS:
		var a := PI * float(j) / float(ARC_SEGS)
		bar(b, _arc(s, a, s.d0), _arc(s, a, s.d1), Vector3(cos(a), sin(a), 0), BAR_W, BAR_T, fy)
	_gable_south(b, s)
	_gable_north(b, s)


## The show face: mullions every BAY m below the spring line, an art-deco fan above it (rays from
## a solid hub, every second arch facet), one thin ring and the transoms.
static func _gable_south(b, s: Dictionary) -> void:
	var fy: float = s.y
	var d: float = s.d0
	var n := Vector3(0, 0, 1)
	var cols := int(round((s.x1 - s.x0) / BAY))
	var cw: float = (s.x1 - s.x0) / float(cols)
	for k in range(1, cols):
		var x: float = s.x0 + cw * float(k)
		var wk := RIB_W * (1.2 if k % 2 == 0 else 0.7)
		bar(b, P(x, s.g0, d), P(x, s.spring, d), n, wk, RIB_T, fy)
	bar(b, P(s.x0, fy + TRANSOM, d), P(s.x1, fy + TRANSOM, d), n, BAR_W, BAR_T, fy)
	bar(b, P(s.x0, s.spring, d), P(s.x1, s.spring, d), n, RIB_W * 1.3, RIB_T, fy)
	# rays of the fan
	for j in range(2, ARC_SEGS, 2):
		var a := PI * float(j) / float(ARC_SEGS)
		bar(b, _arc(s, a, d, HUB_R), _arc(s, a, d), n, RIB_W * (1.0 if j % 4 == 0 else 0.6), RIB_T, fy)
	# the thin ring and the hub's rim
	for j in ARC_SEGS:
		var a0 := PI * float(j) / float(ARC_SEGS)
		var a1 := PI * float(j + 1) / float(ARC_SEGS)
		bar(b, _arc(s, a0, d, RING_R), _arc(s, a1, d, RING_R), n, BAR_W, BAR_T, fy)
	# the hub: a solid half disc, both sides
	var c := P(s.xc, s.spring, d)
	for j in ARC_SEGS:
		var a0 := PI * float(j) / float(ARC_SEGS)
		var a1 := PI * float(j + 1) / float(ARC_SEGS)
		var p0 := _arc(s, a0, d, HUB_R)
		var p1 := _arc(s, a1, d, HUB_R)
		b.tri(c + n * 0.36, p0 + n * 0.36, p1 + n * 0.36, STEEL, n)
		b.tri(c - n * 0.36, p0 - n * 0.36, p1 - n * 0.36, STEEL_IN_LO.lerp(STEEL_IN_HI, 0.5), -n)


## The back face: plain mullions every BAY m up to the arch, one transom at the spring line.
static func _gable_north(b, s: Dictionary) -> void:
	var fy: float = s.y
	var d: float = s.d1
	var n := Vector3(0, 0, -1)
	var cols := int(round((s.x1 - s.x0) / BAY))
	var cw: float = (s.x1 - s.x0) / float(cols)
	for k in range(1, cols):
		var x: float = s.x0 + cw * float(k)
		var dx: float = x - s.xc
		var top: float = s.spring + sqrt(maxf(s.r * s.r - dx * dx, 0.0))
		bar(b, P(x, s.g0, d), P(x, top, d), n, RIB_W * 0.8, RIB_T, fy)
	bar(b, P(s.x0, s.spring, d), P(s.x1, s.spring, d), n, RIB_W * 1.3, RIB_T, fy)


# -------------------------------------------------------------------------------------------
# GLASS PANELS: one list for the sheen cards and the panes
#   {pts: [bl, br, tr, tl], n: outward normal, f: height fraction 0 floor .. 1 crown, face: key}

static func panels(s: Dictionary) -> Array:
	var out: Array = []
	var fy: float = s.y
	var hh: float = s.top - fy
	var nb: int = s.bays
	var dl: float = (s.d1 - s.d0) / float(nb)
	var rows := [[s.g0, fy + TRANSOM], [fy + TRANSOM, s.spring]]
	for k in nb:
		var da: float = s.d0 + dl * float(k)
		var db: float = da + dl
		for r in rows:
			var ym := (float(r[0]) + float(r[1])) * 0.5
			out.append({"pts": [P(s.x1, r[0], da), P(s.x1, r[0], db), P(s.x1, r[1], db), P(s.x1, r[1], da)],
				"n": Vector3(1, 0, 0), "f": (ym - fy) / hh, "face": "E"})
			out.append({"pts": [P(s.x0, r[0], db), P(s.x0, r[0], da), P(s.x0, r[1], da), P(s.x0, r[1], db)],
				"n": Vector3(-1, 0, 0), "f": (ym - fy) / hh, "face": "W"})
		for j in ARC_SEGS:
			var a0 := PI * float(j) / float(ARC_SEGS)
			var a1 := PI * float(j + 1) / float(ARC_SEGS)
			var am := (a0 + a1) * 0.5
			var pa := _arc(s, a0, da)
			var pb := _arc(s, a0, db)
			var pc := _arc(s, a1, db)
			var pd := _arc(s, a1, da)
			out.append({"pts": [pa, pb, pc, pd], "n": Vector3(cos(am), sin(am), 0),
				"f": (s.spring + sin(am) * s.r - fy) / hh, "face": "V%d" % int(float(j) * 6.0 / float(ARC_SEGS))})
	# gables: the rectangle below the spring line, in BAY columns and the two rows
	var cols := int(round((s.x1 - s.x0) / BAY))
	var cw: float = (s.x1 - s.x0) / float(cols)
	for g in [[s.d0, Vector3(0, 0, 1), "S"], [s.d1, Vector3(0, 0, -1), "N"]]:
		var d: float = g[0]
		for k in cols:
			var xa: float = s.x0 + cw * float(k)
			var xb := xa + cw
			for r in rows:
				var ym := (float(r[0]) + float(r[1])) * 0.5
				out.append({"pts": [P(xa, r[0], d), P(xb, r[0], d), P(xb, r[1], d), P(xa, r[1], d)],
					"n": g[1], "f": (ym - fy) / hh, "face": g[2]})
	# south arch: the fan's sectors between hub, ring and arch
	for j in ARC_SEGS:
		var a0 := PI * float(j) / float(ARC_SEGS)
		var a1 := PI * float(j + 1) / float(ARC_SEGS)
		for band in [[HUB_R, RING_R], [RING_R, s.r]]:
			var p0 := _arc(s, a0, s.d0, band[0])
			var p1 := _arc(s, a1, s.d0, band[0])
			var p2 := _arc(s, a1, s.d0, band[1])
			var p3 := _arc(s, a0, s.d0, band[1])
			out.append({"pts": [p0, p1, p2, p3], "n": Vector3(0, 0, 1),
				"f": ((p0.y + p2.y) * 0.5 - fy) / hh, "face": "S"})
	# north arch: vertical strips 1.5 m wide up to the arch
	var nx := int(ceil((s.x1 - s.x0) / 1.5))
	var sw: float = (s.x1 - s.x0) / float(nx)
	for k in nx:
		var xa: float = s.x0 + sw * float(k)
		var xb := xa + sw
		var ta: float = s.spring + sqrt(maxf(s.r * s.r - pow(xa - s.xc, 2.0), 0.0))
		var tb: float = s.spring + sqrt(maxf(s.r * s.r - pow(xb - s.xc, 2.0), 0.0))
		out.append({"pts": [P(xa, s.spring, s.d1), P(xb, s.spring, s.d1), P(xb, tb, s.d1), P(xa, ta, s.d1)],
			"n": Vector3(0, 0, -1), "f": ((s.spring + maxf(ta, tb)) * 0.5 - fy) / hh, "face": "N"})
	return out


## MODE_SHEEN: an alpha card per panel, each hall face (S, N, E, W, six vault strips) in its own
## buffer with the overlay material. Returns the vertices written into those buffers.
static func _sheen(b, pl: Array) -> int:
	var bufs := {}
	var keep = b.over
	var n0 := 0
	for p in pl:
		var key: String = p.face
		if not bufs.has(key):
			bufs[key] = b.custom_buffer(b.mats["overlay"])
		b.over = bufs[key]
		var f: float = clampf(p.f, 0.0, 1.0)
		var c := SHEEN_LO.lerp(SHEEN_HI, f)
		var pts: Array = p.pts
		var lo := c
		var hi := SHEEN_LO.lerp(SHEEN_HI, clampf(f + 0.12, 0.0, 1.0))
		b.overlay_poly(PackedVector3Array(pts), [lo, lo, hi, hi], 1.0, 1.0)
	b.over = keep
	for k in bufs:
		n0 += (bufs[k]).size()
	return n0


## MODE_PANES: a lit pane per panel (outside, brighter low, dimmer high), a dark night-glass pane
## facing inward, and dark palm silhouettes just outside the lit panes of the south gable and the
## side walls where palms stand behind them.
static func _panes(b, s: Dictionary, pl: Array) -> void:
	for p in pl:
		var pts: Array = p.pts
		var n: Vector3 = p.n
		var f: float = clampf(p.f, 0.0, 1.0)
		var col := PANE_LO.lerp(PANE_HI, pow(f, 0.65))
		var face: String = p.face
		if face == "N":
			col = col.lerp(PANE_HI, 0.5)
		elif face.begins_with("V"):
			col = col.lerp(PANE_HI, 0.35)
		var st := {"color": col, "intensity": 1.0, "bottom_boost": 0.12, "top_dim": 0.12, "mullion": 0.3}
		GKit.pane(b, pts[0], pts[1], pts[2], pts[3], n, st)
		var io := -n * 0.04
		GKit.pane(b, pts[0] + io, pts[1] + io, pts[2] + io, pts[3] + io, -n,
			{"color": NIGHT_GLASS.lerp(Color("#2a2a26"), 1.0 - f), "intensity": 1.0, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.5})
	# silhouettes of the palms behind the south gable and the side walls
	for palm in palms(s):
		var foot: Vector3 = palm.foot
		var h: float = palm.h
		# onto the nearest side wall (crown kept under the spring line), and onto the south gable
		# for the front half
		var u: float = foot.x - s.xc
		if absf(u) > 4.0:
			var xw: float = s.x1 if u > 0.0 else s.x0
			var nw := Vector3(signf(u), 0, 0)
			var hw: float = minf(h, s.spring - foot.y - palm.span * 0.3)
			_flat_palm(b, Vector3(xw, foot.y, foot.z) + nw * 0.1, nw, Vector3(0, 0, 1), hw, palm.span * 0.9, s, false)
		if -foot.z - s.d0 < 30.0:
			var ng := Vector3(0, 0, 1)
			_flat_palm(b, Vector3(foot.x, foot.y, -s.d0) + ng * 0.1, ng, Vector3(1, 0, 0), h, palm.span, s, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s.seed) + 3
	_flat_ferns(b, P(s.x0, s.y, s.d0), P(s.x1, s.y, s.d0), Vector3(0, 0, 1), s, rng)
	_flat_ferns(b, P(s.x1, s.y, s.d0), P(s.x1, s.y, s.d1), Vector3(1, 0, 0), s, rng)
	_flat_ferns(b, P(s.x0, s.y, s.d1), P(s.x0, s.y, s.d0), Vector3(-1, 0, 0), s, rng)


## A flat palm shape lying in a glass plane (normal n, u the in-plane horizontal), seen only from
## outside: a trunk and a fan of drooping fronds. Clipped to the glass above the stone base.
static func _flat_palm(b, foot: Vector3, n: Vector3, u: Vector3, h: float, span: float, s: Dictionary, gable: bool) -> void:
	var up := Vector3(0, 1, 0)
	var y0: float = s.g0 + 0.2
	var crown := foot + up * h + u * (h * 0.04)
	var tb := maxf(y0 - foot.y, 0.0)
	var dark := _sil(crown.y, s)
	b.quad(foot + up * tb - u * 0.4, foot + up * tb + u * 0.4, crown + u * 0.22, crown - u * 0.22, dark, n)
	var nf := 13
	for k in nf:
		var a := lerpf(-0.35, PI + 0.35, (float(k) + 0.5) / float(nf))
		var dir := u * cos(a) + up * sin(a) * 0.6
		var l := span * (0.8 + 0.3 * absf(sin(a * 1.7)))
		var droop := 0.55 * absf(cos(a)) + 0.12
		var sp := [crown, crown + dir * l * 0.4 + up * l * 0.12, crown + dir * l * 0.75 - up * l * droop * 0.35,
			crown + dir * l - up * l * droop]
		var wid := [0.03, 0.09, 0.07, 0.0]
		var pts: Array = []
		for q in sp:
			pts.append(q)
		var ok := true
		for q in pts:
			if q.y < y0:
				ok = false
			elif not gable and q.y > s.spring - 0.3:
				ok = false
			elif gable and q.y > s.spring and Vector2(q.x - s.xc, q.y - s.spring).length() > s.r - 0.5:
				ok = false
		if not ok:
			continue
		for j in 3:
			var p0: Vector3 = sp[j]
			var p1: Vector3 = sp[j + 1]
			var t := (p1 - p0).normalized()
			var sd := t.cross(n).normalized()
			var w0 := l * float(wid[j])
			var w1 := l * float(wid[j + 1])
			b.quad(p0 - sd * w0, p1 - sd * w1, p1 + sd * w1, p0 + sd * w0, dark, n)


## The silhouette's colour at height y: the pane colour there, darkened toward the leaves.
static func _sil(y: float, s: Dictionary) -> Color:
	var f := clampf((y - float(s.y)) / (float(s.top) - float(s.y)), 0.0, 1.0)
	return PANE_LO.lerp(PANE_HI, pow(f, 0.65)).lerp(SILHOUETTE, 0.62)


## A low band of fern shapes along the foot of a lit glass face (seen from outside only).
static func _flat_ferns(b, a: Vector3, c: Vector3, n: Vector3, s: Dictionary, rng: RandomNumberGenerator) -> void:
	var up := Vector3(0, 1, 0)
	var u := (c - a).normalized()
	var length := (c - a).length()
	var dark := _sil(float(s.g0), s)
	var x := rng.randf_range(0.5, 2.0)
	while x < length - 0.5:
		var base := a + u * x + up * (float(s.g0) - a.y) + n * 0.1
		var sz := rng.randf_range(1.6, 3.4)
		for k in 6:
			var ang := lerpf(0.35, PI - 0.35, (float(k) + 0.5) / 6.0)
			var dir := (u * cos(ang) + up * sin(ang)).normalized()
			var tip := base + dir * sz * rng.randf_range(0.7, 1.0)
			var sd := dir.cross(n).normalized() * sz * 0.1
			var mid := base + (tip - base) * 0.5
			b.quad(base, mid - sd, tip, mid + sd, dark, n)
		x += rng.randf_range(2.0, 4.5)


# -------------------------------------------------------------------------------------------
# THE GARDEN inside: paths, beds, palms, ferns, flowers, low warm lamps, haze cards

## Palm positions of the hall (deterministic): [{foot, h, span}]
static func palms(s: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s.seed)
	var spots := [[0.0, 40.0, 28.0], [-12.0, 12.0, 0.0], [13.0, 15.0, 0.0], [-20.0, 27.0, 0.0], [21.0, 29.0, 0.0],
		[-13.0, 56.0, 0.0], [14.0, 53.0, 0.0], [-21.0, 68.0, 0.0], [20.0, 70.0, 0.0], [-8.0, 72.0, 0.0], [8.0, 25.0, 0.0]]
	var out: Array = []
	var sc: float = (s.d1 - s.d0) / DEPTH
	for sp in spots:
		var h: float = sp[2] if sp[2] > 0.0 else rng.randf_range(20.0, 26.0)
		out.append({"foot": P(s.xc + sp[0], s.y + 0.6, s.d0 + sp[1] * sc), "h": h, "span": rng.randf_range(6.5, 8.5) * h / 24.0})
	return out


static func _garden(b, s: Dictionary) -> void:
	var y: float = s.y
	var xc: float = s.xc
	var d0: float = s.d0
	var d1: float = s.d1
	var md := (d0 + d1) * 0.5
	var ins := DADO_T * 0.5
	# the floor inside (the podium top shows outside), paths a little proud
	b.quad(P(s.x0 + ins, y + 0.02, d0 + ins), P(s.x1 - ins, y + 0.02, d0 + ins), P(s.x1 - ins, y + 0.02, d1 - ins), P(s.x0 + ins, y + 0.02, d1 - ins), FLOOR, GKit.N_UP)
	b.quad(P(xc - 3.0, y + 0.05, d0 + ins), P(xc + 3.0, y + 0.05, d0 + ins), P(xc + 3.0, y + 0.05, d1 - ins), P(xc - 3.0, y + 0.05, d1 - ins), PATH, GKit.N_UP)
	b.quad(P(s.x0 + ins, y + 0.05, md - 3.0), P(s.x1 - ins, y + 0.05, md - 3.0), P(s.x1 - ins, y + 0.05, md + 3.0), P(s.x0 + ins, y + 0.05, md + 3.0), PATH, GKit.N_UP)
	# beds: four quadrants and a round bed at the crossing
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s.seed) + 11
	var kerb := [KERB, KERB, KERB, KERB, SOIL]
	var beds := [[xc - 26.0, xc - 5.0, d0 + 4.0, md - 5.0], [xc + 5.0, xc + 26.0, d0 + 4.0, md - 5.0],
		[xc - 26.0, xc - 5.0, md + 5.0, d1 - 4.0], [xc + 5.0, xc + 26.0, md + 5.0, d1 - 4.0]]
	for r in beds:
		GKit.box(b, r[0], r[1], y, y + 0.6, r[2], r[3], kerb, true, false)
		for i in 16:
			var fx := rng.randf_range(r[0] + 1.0, r[1] - 1.0)
			var fd := rng.randf_range(r[2] + 1.0, r[3] - 1.0)
			fern(b, P(fx, y + 0.6, fd), rng.randf_range(1.4, 3.2), rng.randf() * TAU, 7)
		for i in 5:
			var fx := rng.randf_range(r[0] + 0.8, r[1] - 0.8)
			var fd: float = r[2] + 0.8 if rng.randf() < 0.5 else r[3] - 0.8
			_flowers(b, P(fx, y + 0.6, fd), rng)
	_round_bed(b, P(xc, y, md), 5.5, 0.6)
	# palms with a low warm lamp at each foot and a soft uplight under the crown
	for palm in palms(s):
		var foot: Vector3 = palm.foot
		palm_tree(b, foot, palm.h, palm.span, rng)
		var lamp := foot + Vector3(1.4, 0.0, 0.9)
		GKit.box(b, lamp.x - 0.12, lamp.x + 0.12, lamp.y, lamp.y + 0.7, -lamp.z - 0.12, -lamp.z + 0.12, Color("#1a1d1e"), true, false)
		GKit.halo(b, lamp + Vector3(0, 0.75, 0), 1.6, Plan.HOT_CORE, 1.1)
		pool(b, foot + Vector3(0, 0.08, 0), 6.0, Plan.WARM, 0.55)
		GKit.halo(b, foot + Vector3(0, palm.h - 2.5, 0), palm.span * 1.1, Plan.WARM, 0.22, 1.6)
	# lanterns along the central path, every 12 m on both sides
	var dd := d0 + 6.0
	while dd < d1 - 3.0:
		for sx in [-3.6, 3.6]:
			var p := P(xc + sx, y, dd)
			GKit.box(b, p.x - 0.1, p.x + 0.1, y, y + 3.4, dd - 0.1, dd + 0.1, Color("#15191b"), true, false)
			GKit.halo(b, p + Vector3(0, 3.5, 0), 1.3, Plan.HOT, 1.0)
			pool(b, p + Vector3(0, 0.08, 0), 4.0, Plan.WARM, 0.45)
		dd += 12.0
	_haze(b, s)


## A shallow round bed (kerb ring and soil), r m, h m tall.
static func _round_bed(b, c: Vector3, r: float, h: float) -> void:
	var nseg := 16
	for i in nseg:
		var a0 := TAU * float(i) / float(nseg)
		var a1 := TAU * float(i + 1) / float(nseg)
		var p0 := c + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var am := (a0 + a1) * 0.5
		b.quad(p0, p1, p1 + Vector3(0, h, 0), p0 + Vector3(0, h, 0), KERB, Vector3(cos(am), 0, sin(am)))
		b.tri(c + Vector3(0, h, 0), p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), SOIL, GKit.N_UP)


## An additive warm pool on the floor (a flat disc, bright centre, soft edge).
static func pool(b, c: Vector3, r: float, col: Color, inten: float) -> void:
	var cu0 := Color(inten, 0.0, 1.0, 0.6)
	var cc := col
	cc.a = 1.0
	var ce := col
	ce.a = 0.0
	var nseg := 14
	var n := Vector3(0, 1, 0)
	for i in nseg:
		var a0 := TAU * float(i) / float(nseg)
		var a1 := TAU * float(i + 1) / float(nseg)
		b.glowbuf.add_vertex(c, n, cc, Vector2.ZERO, Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(c + Vector3(cos(a0) * r, 0, sin(a0) * r), n, ce, Vector2.ZERO, Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(c + Vector3(cos(a1) * r, 0, sin(a1) * r), n, ce, Vector2.ZERO, Vector2.ZERO, cu0)


## Additive haze cards: three across the nave in the arch's outline and one along it, bright low,
## fading upward and toward the walls (the glow of the hall's air).
static func _haze(b, s: Dictionary) -> void:
	var fy: float = s.y
	var cu0 := Color(0.35, 0.0, 1.0, 0.6)   # inside, the cards stack along the view: keep them faint
	var col := Plan.WARM
	var nx := 12
	for f in [0.22, 0.5, 0.78]:
		var d: float = lerpf(s.d0, s.d1, f)
		for i in nx:
			var xa: float = lerpf(s.x0 + 1.0, s.x1 - 1.0, float(i) / float(nx))
			var xb: float = lerpf(s.x0 + 1.0, s.x1 - 1.0, float(i + 1) / float(nx))
			var ta: float = s.spring + sqrt(maxf(s.r * s.r - pow(xa - s.xc, 2.0), 0.0)) - 1.5
			var tb: float = s.spring + sqrt(maxf(s.r * s.r - pow(xb - s.xc, 2.0), 0.0)) - 1.5
			var ea: float = 1.0 - pow(absf(xa - s.xc) / s.r, 3.0)
			var eb: float = 1.0 - pow(absf(xb - s.xc) / s.r, 3.0)
			_hz_quad(b, P(xa, fy, d), P(xb, fy, d), P(xb, tb, d), P(xa, ta, d), col, [0.10 * ea, 0.10 * eb, 0.0, 0.0], cu0)
	# one along the nave
	var nd := 10
	for i in nd:
		var da: float = lerpf(s.d0 + 1.0, s.d1 - 1.0, float(i) / float(nd))
		var db: float = lerpf(s.d0 + 1.0, s.d1 - 1.0, float(i + 1) / float(nd))
		_hz_quad(b, P(s.xc, fy, da), P(s.xc, fy, db), P(s.xc, s.top - 2.0, db), P(s.xc, s.top - 2.0, da), col, [0.07, 0.07, 0.0, 0.0], cu0)


static func _hz_quad(b, a: Vector3, c1: Vector3, c2: Vector3, c3: Vector3, col: Color, al: Array, cu0: Color) -> void:
	var pts := [a, c1, c2, c3]
	var n := (c1 - a).cross(c3 - a).normalized()
	for t in [[0, 1, 2], [0, 2, 3]]:
		for i in t:
			var c := col
			c.a = float(al[i])
			b.glowbuf.add_vertex(pts[i], n, c, Vector2.ZERO, Vector2.ZERO, cu0)


# -------------------------------------------------------------------------------------------
# PLANTS (simple stand-ins of this file; gardens/flora.gd may replace them)

## A both-sided quad: front colour along n, back colour along -n.
static func quad2(b, a: Vector3, c1: Vector3, c2: Vector3, c3: Vector3, n: Vector3, front: Color, back: Color) -> void:
	b.quad(a, c1, c2, c3, front, n)
	b.quad(a, c1, c2, c3, back, -n)


## A palm: a slightly leaning, tapering trunk and a crown of drooping fronds, each frond two
## blades folded in a shallow V (it reads from the side and from above). Undersides lamp-lit.
static func palm_tree(b, foot: Vector3, h: float, span: float, rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)).normalized() * h * 0.06
	var up := Vector3(0, 1, 0)
	var segs := 4
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var c0 := foot + up * h * t0 + lean * t0 * t0
		var c1 := foot + up * h * t1 + lean * t1 * t1
		var r0 := lerpf(0.55, 0.32, t0)
		var r1 := lerpf(0.55, 0.32, t1)
		var col := TRUNK_LIT.lerp(TRUNK, t0)
		for f in 4:
			var a0 := TAU * float(f) / 4.0 + PI * 0.25
			var a1 := a0 + TAU / 4.0
			var o0 := Vector3(cos(a0), 0, sin(a0))
			var o1 := Vector3(cos(a1), 0, sin(a1))
			var nn := (o0 + o1).normalized()
			b.quad(c0 + o0 * r0, c0 + o1 * r0, c1 + o1 * r1, c1 + o0 * r1, col, nn)
	var crown := foot + up * h + lean
	var nf := 10
	var a_off := rng.randf() * TAU
	for k in nf:
		var a := a_off + TAU * float(k) / float(nf) + rng.randf_range(-0.15, 0.15)
		var dir := Vector3(cos(a), 0, sin(a))
		var l := span * rng.randf_range(0.8, 1.1)
		var lift := rng.randf_range(0.05, 0.35)
		var spine := [crown, crown + dir * l * 0.35 + up * l * lift,
			crown + dir * l * 0.7 + up * l * (lift - 0.18), crown + dir * l - up * l * 0.45]
		var wid := [0.05, 0.16, 0.13, 0.0]
		var side := dir.cross(up).normalized()
		for v in [-1.0, 1.0]:
			# the blade on one side of the spine, folded up 30 degrees
			var wv: Vector3 = (side * v * 0.87 + up * 0.5).normalized()
			for j in 3:
				var p0: Vector3 = spine[j]
				var p1: Vector3 = spine[j + 1]
				var e0: Vector3 = p0 + wv * l * float(wid[j])
				var e1: Vector3 = p1 + wv * l * float(wid[j + 1])
				var n := (p1 - p0).cross(e0 - p0).normalized()
				if n.y < 0.0:
					n = -n
				var tt := float(j) / 3.0
				quad2(b, p0, p1, e1, e0, n, Plan.LEAF_MID.lerp(Plan.LEAF_SHADOW, tt), Plan.LEAF_UP_2.lerp(Plan.LEAF_HI, 0.3 * (1.0 - tt)))


## A fern or low plant: blades rising from a point at random angles, both-sided.
static func fern(b, c: Vector3, size: float, a0: float, n_blades: int) -> void:
	var up := Vector3(0, 1, 0)
	for k in n_blades:
		var a := a0 + TAU * float(k) / float(n_blades)
		var dir := Vector3(cos(a), 0, sin(a))
		var rise := 0.55 + 0.35 * float(k % 3) / 2.0
		var tip := c + dir * size * 0.9 + up * size * rise
		var mid := c + dir * size * 0.5 + up * size * rise * 0.75
		var side := dir.cross(up).normalized() * size * 0.16
		var n := (tip - c).cross(side).normalized()
		if n.y < 0.0:
			n = -n
		b.tri(c, mid - side, tip, Plan.LEAF_SHADOW_2, n)
		b.tri(c, tip, mid + side, Plan.LEAF_SHADOW_2, n)
		b.tri(c, mid - side, tip, Plan.LEAF_UP, -n)
		b.tri(c, tip, mid + side, Plan.LEAF_UP, -n)


## A few maroon flower heads (small boxes) on short stems.
static func _flowers(b, c: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 4:
		var p := c + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(0.4, 0.9), rng.randf_range(-0.5, 0.5))
		var col := Plan.FLOWER if i % 2 == 0 else Plan.FLOWER_DIM
		GKit.box(b, p.x - 0.22, p.x + 0.22, p.y - 0.18, p.y + 0.18, -p.z - 0.22, -p.z + 0.22, col)
