extends "res://hotel/solids.gd"
## Part "door" of HOTEL VESPER (pass 3): THE RICH DOOR at L4 inside the arch, its light, and the
## lift's lit door at its L4 stop. Plan: hotel/plan.gd (door_d(), DOOR_*, DRUM_*, COURT_LAMPS,
## l4_floors()). The arch itself (three nested round-headed reveals) and the glass column's slot are
## cut by regions/block.gd; this part puts what stands IN them.
##
## FORM
##   DOOR GROUP on the back plane of the innermost reveal (d door_d() = -37), x +-DOOR_HALF:
##     a stone frame in TWO STEPS (the inner jambs and head, DOOR_FRAME proud; an outer step
##     DOOR_STEP wider round door and fan-light), in it three lit revolving drums (half cylinders,
##     dark leaf edges, a dark canopy ring), dark bronze door leaves in the outer bays, a transom of
##     seven lights between heavy bronze bars.
##   THE FAN-LIGHT (gate-3 fix, the door's ONE ornamental composition): on the inner head a half
##     disc of lit glass (FAN_R) with FAN_RAYS bronze rays from a hot hub, a bronze rim, inside the
##     outer step: the hotel's evening star rising over its door.
##   LOBBY SLOT over it: a narrow light (x +-LOBBY_HALF) between stone fins, heavy bronze transoms
##     every 5.5 m, bright low and falling to dark glass high (stone above): no tall flat lit pane.
##     With the glass column above the arch and the centre channel it keeps the axis.
##   COURT LAMPS: two bronze lamp standards at the arch's jambs (COURT_LAMPS): a stepped bronze
##     base, a slim shaft, a lit lantern under a three-step deco cap, small crossed halos.
##   LIFT DOOR (L4 stop, local west face x -56): two proud jambs with a lit strip each and a hood
##     over the gates (the slot stays open above it; the cab runs behind the hood).
## LIGHT (painted, tower/paint.gd model B): sources = the door (a segment along the transom), the
##   lobby slot, the two lamps, the canopy's lit soffit edge and the pylon lanterns (front.gd
##   draws them; the sources are listed here once, door_sources()). The FLOOR of deck, court and
##   arch is a lit paving grid (warm wedges from the door, pools at the lamps, the canopy edge's
##   line); the reveals, the back plane round the door, the wings' court faces, the block front
##   beside the arch and the canopy's soffit take additive spill grids.
## KEEP-OUTS: the promenade opening and landing_clear() stay free (nothing stands on the deck but
##   the pylons at its outer corners and the rails, front.gd); rail_keep_high() (y 258 ..) above the
##   lift door.

const Paint = preload("res://tower/paint.gd")
const EntryPeople = preload("res://hotel/actors/entry_people.gd")

const BRONZE := Color("#1a1613")
const BRONZE_EDGE := Color("#3a2c1e")
const FLOOR := Color("#243139")   ## fix round 1: slate, not near-black, where no source reaches
const GLASS_HOT := Color("#f6c27a")
const SPILL_FOG := 0.55
const LIFT_GLASS := Color("#d08e4d")

var srcs: Array = []
var floor_srcs: Array = []
var arch_srcs: Array = []


## The painted sources of the door place (local coordinates: x, y, z = -d).
static func door_sources() -> Array:
	var l4 := Plan.door_y()
	var dz := -Plan.door_d() + 0.6
	var cz := -Plan.CANOPY_D0 - 1.0
	# pass 5 (LIGHT AT EYE HEIGHT): every source's reach cut so its light is gone within ~10 m on the
	# floor and ~4 m on a wall; the threshold and the jambs stay hot (higher strength, short core).
	var out: Array = [
		Paint.segment(Vector3(-Plan.DOOR_HALF, l4 + 2.0, dz), Vector3(Plan.DOOR_HALF, l4 + 2.0, dz), 14.0, 2.4, Plan.LIT),
		Paint.point(Vector3(0, l4 + Plan.DOOR_H + 3.0, dz), 10.0, 1.0, Plan.LIT),
		Paint.segment(Vector3(0, fan_top() + 4.0, dz - 0.4), Vector3(0, fan_top() + 24.0, dz - 0.4), 12.0, 0.55, Plan.LIT),
		Paint.segment(Vector3(-Plan.CANOPY_HALF + 2.0, l4 + Plan.CANOPY_Y - 0.4, cz), Vector3(Plan.CANOPY_HALF - 2.0, l4 + Plan.CANOPY_Y - 0.4, cz), 8.0, 0.9, Plan.LIT),
	]
	for lp in Plan.COURT_LAMPS:
		var v: Vector2 = lp
		out.append(Paint.point(Vector3(v.x, l4 + Plan.COURT_LAMP_H - 0.6, -v.y), 8.0, 1.5, Plan.LIT))
	for s in [-1.0, 1.0]:
		var px: float = s * (float(Plan.PYLON_X[0]) + float(Plan.PYLON_X[1])) * 0.5
		out.append(Paint.point(Vector3(px, l4 + Plan.PYLON_TOP - 3.5, -(Plan.DECK_D0 + Plan.PYLON_D * 0.5)), 9.0, 1.1, Plan.LIT))
	return out


func build(p_b) -> void:
	setup(p_b, 4105)
	srcs = door_sources()
	# the floor also takes the coffered soffit's light and the door's wedge along the axis
	var l4 := Plan.door_y()
	# the door's wedge along the axis: hot at the threshold, gone ~12 m out (pass 5: the coffers' two
	# 70 m sources that washed the whole floor one even orange are removed)
	# fix round 1 (pass-5 gate): the wedge was cut to 9 m and the court between player and door read
	# as one dead plane; now a 12 m wedge with a smooth fall (2 m hot, 6 m warm, 12 m faint, slate
	# from ~16 m), and a visible POOL under each court lamp and each pylon lantern (~4-5 m)
	var wedge = Paint.segment(Vector3(0, l4 + 1.0, -Plan.door_d() + 0.5), Vector3(0, l4 + 1.0, -(Plan.door_d() - 12.0)), 11.0, 0.9, Plan.LIT)
	wedge.sb = 0.22
	floor_srcs = srcs + [wedge]
	for lp in Plan.COURT_LAMPS:
		var v: Vector2 = lp
		floor_srcs.append(Paint.point(Vector3(v.x, l4 + 1.5, -v.y), 10.0, 0.8, Plan.LIT))
	for s in [-1.0, 1.0]:
		var px: float = s * (float(Plan.PYLON_X[0]) + float(Plan.PYLON_X[1])) * 0.5
		floor_srcs.append(Paint.point(Vector3(px * 0.9, l4 + 1.5, -(Plan.DECK_D0 + Plan.PYLON_D + 1.2)), 9.0, 0.6, Plan.LIT))
	# the laylight in the canopy's soffit (front.gd) washes the floor under it weakly along the axis
	floor_srcs.append(Paint.segment(Vector3(0, l4 + 4.0, -(Plan.CANOPY_D0 + 3.0)), Vector3(0, l4 + 4.0, -(Plan.CANOPY_D1 - 2.0)), 9.0, 0.14, Plan.LIT))
	# THE PORTAL's light (fix round 1): the arch's back plane hot just above the fan-light, falling to
	# slate about a third of the arch up (~24 m); a warm fall up the reveals' jambs from the court,
	# 10-15 m above the canopy. Used by the arch spills only (not the floor, not the figures).
	var ft := fan_top()
	var z0 := -Plan.door_d() + 0.8
	arch_srcs = srcs + [Paint.segment(Vector3(-Plan.DOOR_HALF - 2.0, ft + 2.0, z0), Vector3(Plan.DOOR_HALF + 2.0, ft + 2.0, z0), 36.0, 1.3, Plan.LIT, 0.6)]
	var cy1 := l4 + Plan.CANOPY_Y + Plan.CANOPY_T
	for s in [-1.0, 1.0]:
		var hx: float = float(Plan.arch_reveal(0)[0]) - 2.5
		arch_srcs.append(Paint.segment(Vector3(s * hx, cy1 - 2.0, -Plan.BLOCK_D0), Vector3(s * hx, cy1 - 2.0, -Plan.door_d()), 40.0, 1.2, Plan.LIT, 0.6))
	_door_group()
	_portal()
	_lobby_slot()
	_glass_column()
	_lamps()
	_floor()
	_figure_shadows()
	_lore()
	_spills()
	_lift_door()


# -------------------------------------------------------------------------------------------
# the door group

func _door_group() -> void:
	var l4 := Plan.door_y()
	var z := -Plan.door_d()          # the back plane (z = 37), the door faces +z (local south)
	var h := Plan.DOOR_HALF
	var top := l4 + Plan.DOOR_H
	var fr := Plan.DOOR_FRAME
	var fsh := Callable(self, "frame_col")
	# the frame: jambs and a head, proud of the back plane
	for s in [-1.0, 1.0]:
		var xa: float = s * h
		var xb: float = s * (h + 1.6)
		box(minf(xa, xb), maxf(xa, xb), l4, top + 1.8, -z - fr, -z, fsh)
	box(-h, h, top, top + 1.8, -z - fr, -z, fsh)
	# the outer step: jambs and a head round door AND fan-light, less proud
	var st := Plan.DOOR_STEP
	var ft := fan_top()
	for s in [-1.0, 1.0]:
		var xa: float = s * (h + 1.6)
		var xb: float = s * (h + 1.6 + st)
		box(minf(xa, xb), maxf(xa, xb), l4, ft + 1.2 + st, -z - fr * 0.55, -z, fsh)
	box(-h - 1.6, h + 1.6, ft + 1.2, ft + 1.2 + st, -z - fr * 0.55, -z, fsh)
	# the warm glass behind everything: bright low, darker toward the transom
	b.view_origin = Vector3(0, l4 + 3.0, z + 1000.0)
	b.window(Vector3(-h, l4, z + 0.03), Vector3(h, l4, z + 0.03), Vector3(h, top - 2.2, z + 0.03), Vector3(-h, top - 2.2, z + 0.03), {
		"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 1.0,
		"bottom_boost": 0.55, "top_dim": 0.5, "mullion": 0.0, "fog": 0.0})
	# the transom: seven lights between heavy bronze bars (real boxes), a bronze sill under it
	b.window(Vector3(-h, top - 2.0, z + 0.03), Vector3(h, top - 2.0, z + 0.03), Vector3(h, top, z + 0.03), Vector3(-h, top, z + 0.03), {
		"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.9,
		"bottom_boost": 0.3, "top_dim": 0.35, "mullion": 0.0, "fog": 0.0})
	box(-h, h, top - 2.4, top - 2.0, -z - 0.45, -z, BRONZE)
	for i in range(1, 7):
		var xb := -h + 2.0 * h * float(i) / 7.0
		box(xb - 0.22, xb + 0.22, top - 2.0, top, -z - 0.35, -z, BRONZE)
	_fan(z, top + 1.8)
	# three revolving drums: half cylinders of lit glass, dark leaf edges, a dark canopy ring
	for xc in Plan.DRUM_X:
		_drum(float(xc), z, l4)
	# dark bronze door leaves in the outer bays (LEAF_H, human scale), a push bar on each; the
	# local-east bay's outer leaf stands OPEN (swung out square to the plane) beside the doorman
	var lh := Plan.LEAF_H
	for s in [-1.0, 1.0]:
		var x0: float = s * (Plan.DRUM_R + absf(float(Plan.DRUM_X[2])) + 0.25)
		var x1: float = s * (h - 0.1)
		var xm := (x0 + x1) * 0.5
		box(minf(x0, xm) + 0.03, maxf(x0, xm) - 0.03, l4, l4 + lh, -z - 0.25, -z - 0.05, BRONZE)
		if s < 0.0:
			box(minf(xm, x1) + 0.03, maxf(xm, x1) - 0.03, l4, l4 + lh, -z - 0.25, -z - 0.05, BRONZE)
		else:
			# open leaf: hinged at x1, swung out toward the court (its face toward the axis)
			var lw := absf(x1 - xm) - 0.06
			box(x1 - 0.2, x1, l4, l4 + lh, -z - 0.05 - lw, -z - 0.05, BRONZE)
			box(x1 - 0.32, x1 - 0.2, l4 + Plan.PUSH_Y - 0.05, l4 + Plan.PUSH_Y + 0.05, -z - 0.05 - lw + 0.3, -z - 0.05 - 0.3, BRONZE_EDGE)
		# push bars (lighter bronze) across each closed leaf at PUSH_Y
		var bars: Array = [[minf(x0, xm) + 0.3, maxf(x0, xm) - 0.3]]
		if s < 0.0:
			bars.append([minf(xm, x1) + 0.3, maxf(xm, x1) - 0.3])
		for bx in bars:
			box(float(bx[0]), float(bx[1]), l4 + Plan.PUSH_Y - 0.05, l4 + Plan.PUSH_Y + 0.05, -z - 0.4, -z - 0.25, BRONZE_EDGE)
	# a heavy bronze head beam over leaves and drums: the walked door ends here, the glass above
	# it is the portal's transom zone
	box(-h, h, l4 + lh, l4 + lh + 0.45, -z - 0.5, -z, BRONZE)
	# slim bronze piers between the drums
	for xp in [-2.4, 2.4]:
		box(xp - 0.3, xp + 0.3, l4, top - 2.2, -z - 0.5, -z, BRONZE)


func _drum(xc: float, z: float, l4: float) -> void:
	var r := Plan.DRUM_R
	var hh := Plan.DRUM_H
	var segs := 10
	var zc := z + 0.02
	for k in segs:
		var a0 := PI * float(k) / segs
		var a1 := PI * float(k + 1) / segs
		var p0 := Vector3(xc + r * cos(a0), l4, zc + r * sin(a0))
		var p1 := Vector3(xc + r * cos(a1), l4, zc + r * sin(a1))
		var am := (a0 + a1) * 0.5
		var nn := Vector3(cos(am), 0, sin(am))
		var fac := 0.75 + 0.25 * sin(am)
		var lo := Plan.LIT.lerp(GLASS_HOT, 0.55 * fac)
		var hi := Plan.LIT.lerp(Plan.DEEP, 0.25)
		b.quad(p0, p1, p1 + Vector3(0, hh, 0), p0 + Vector3(0, hh, 0), Callable(self, "_ramp_col").bind(l4, hh, lo, hi), nn)
	# the leaf edges seen through the glass (two dark verticals) and the centre post
	for a in [PI * 0.3, PI * 0.7]:
		var p := Vector3(xc + r * cos(a), l4, zc + r * sin(a))
		var nn := Vector3(cos(a), 0, sin(a))
		var t := Vector3(-sin(a), 0, cos(a)) * 0.09
		b.quad(p - t + nn * 0.02, p + t + nn * 0.02, p + t + nn * 0.02 + Vector3(0, hh, 0), p - t + nn * 0.02 + Vector3(0, hh, 0), BRONZE, nn)
	# the canopy ring on top and the floor ring: dark, 0.5 m
	var ring := PackedVector3Array()
	for k in segs + 1:
		var a := PI * float(k) / segs
		ring.append(Vector3(xc + (r + 0.15) * cos(a), 0, zc + (r + 0.15) * sin(a)))
	for k in segs:
		var a: Vector3 = ring[k]
		var c: Vector3 = ring[k + 1]
		var am := PI * (float(k) + 0.5) / segs
		var nn := Vector3(cos(am), 0, sin(am))
		for yy in [[l4 + hh, l4 + hh + 0.55], [l4, l4 + 0.18]]:
			b.quad(a + Vector3(0, yy[0], 0), c + Vector3(0, yy[0], 0), c + Vector3(0, yy[1], 0), a + Vector3(0, yy[1], 0), BRONZE, nn)
		# the floor ring's top: an annulus between the shell and the ring (no gap to look into)
		var ia := Vector3(xc + r * cos(PI * float(k) / segs), l4 + 0.18, zc + r * sin(PI * float(k) / segs))
		var ic := Vector3(xc + r * cos(PI * float(k + 1) / segs), l4 + 0.18, zc + r * sin(PI * float(k + 1) / segs))
		b.quad(ia, ic, c + Vector3(0, l4 + 0.18, 0), a + Vector3(0, l4 + 0.18, 0), BRONZE, Vector3.UP)
		var cen := Vector3(xc, l4 + hh + 0.55, zc)
		b.tri(cen, c + Vector3(0, l4 + hh + 0.55, 0), a + Vector3(0, l4 + hh + 0.55, 0), Plan.DEEP, Vector3.UP)
		var cen2 := Vector3(xc, l4 + hh, zc)
		b.tri(cen2, a + Vector3(0, l4 + hh, 0), c + Vector3(0, l4 + hh, 0), BRONZE, Vector3.DOWN)


func _ramp_col(p: Vector3, _n: Vector3, y0: float, hh: float, lo: Color, hi: Color) -> Color:
	return lo.lerp(hi, clampf((p.y - y0) / hh, 0.0, 1.0))


## The door frame: pier stone lit by the door's own light (model B shade).
func frame_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var base := Plan.stone_col(Plan.PIER, p, n)
	return Paint.shade(base, 1.0, srcs, p, n)


# -------------------------------------------------------------------------------------------
# THE PORTAL (pass 5): the court between the wings becomes ONE giant portal, L4 .. base_y1()
# (96 m), the arch's own form: a stepped head closing the court over the arch crown (two big
# steps out of each wing's inner face, light edges on their corners), and a thin lit bronze RIM
# round the outer arch (hot low where the court's light is, dimming toward the crown). The
# canopy, the lamps and the small name sit inside it.

func _portal() -> void:
	var l4 := Plan.door_y()
	var dy := l4 - 244.0
	var by1 := Plan.base_y1()
	var y0 := l4 + Plan.CANOPY_Y + Plan.CANOPY_T
	var psh := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	var gap := Plan.GLASS_COL_W * 0.5 + 1.0
	# two nested frames (outer to inner), each a pair of jambs from the canopy's top and a head
	# split by the glass column (it rises through a notch in both heads)
	var xo := Plan.WING_X0
	var top := by1
	var si := 0
	for st in Plan.PORTAL_STEPS:
		var xi: float = st[0]
		var hy: float = float(st[1]) + dy
		var dfront: float = st[2]
		# fix round 1: a clear value step between the nested frames: the outer one lighter, the inner
		# darker (they barely stepped from the wall round them)
		psh = Callable(self, "portal_col").bind(0.22 if si == 0 else -0.28)
		si += 1
		for s in [-1.0, 1.0]:
			var xa: float = s * xi
			var xb: float = s * xo
			box(minf(xa, xb), maxf(xa, xb), y0, top, dfront, Plan.BLOCK_D0 + 0.5, psh, true, true)
			var xg: float = s * gap
			box(minf(xg, xa), maxf(xg, xa), hy, top, dfront, Plan.BLOCK_D0 + 0.5, psh, true, true)
			_corner(xa, dfront, -s, -1.0, y0, hy, true)
			_corner(xg, dfront, s, -1.0, hy, top, true)
		_edge_line(-xi, xi, gap, hy, dfront)
		xo = xi
		top = hy
	_arch_rim(l4)
	# a soft warm air under the canopy over the court (the canyon sees the court as a warm room
	# under its roof, not a dark gap); one flat glow, low, dimmed less by the fog
	b.glow(Vector3(0, l4 + 5.5, -(Plan.WING_D0 + 2.0)), 15.0, Plan.LIT, 0.22, 2.2, 0.4, 1.4, 0.3)


## A portal frame's stone: pier stone stepped lighter (toward EDGE, k > 0) or darker (toward DEEP).
func portal_col(p: Vector3, n: Vector3, k: float) -> Color:
	var c := pier_col(p, n, Kit.N_SOUTH)
	if absf(n.y) > 0.5:
		return c
	return c.lerp(Plan.EDGE, k) if k > 0.0 else c.lerp(Plan.DEEP, -k)


## A lighter stone line along a portal head's lower front edge (both halves, beside the notch).
func _edge_line(x0: float, x1: float, gap: float, y: float, d: float) -> void:
	box(x0, -gap, y, y + 0.45, d - 0.08, d + 0.4, Callable(self, "edge_col"), true, true)
	box(gap, x1, y, y + 0.45, d - 0.08, d + 0.4, Callable(self, "edge_col"), true, true)


## The lit bronze rim round the outer arch reveal (on the block front, just outside the opening):
## the jambs from the canopy's top to the springing, the half ring over the crown.
func _arch_rim(l4: float) -> void:
	var r0: Array = Plan.arch_reveal(0)
	var half: float = r0[0]
	var crown: float = r0[1]
	var ys := crown - half
	var z := -Plan.BLOCK_D0 + 0.06
	var ya := l4 + Plan.CANOPY_Y + Plan.CANOPY_T + Plan.CANOPY_FASCIA
	var ri := half + 0.25
	var ro := half + 0.95
	var lo := Plan.LIT.lerp(Plan.LIT_HOT, 0.35)
	var hi := Plan.LIT.lerp(Plan.DEEP, 0.35)
	var rsh := Callable(self, "_ramp_col").bind(ya, crown - ya, lo, hi)
	b.view_origin = Vector3(0, ys, z + 1000.0)
	for s in [-1.0, 1.0]:
		var xa: float = s * ri
		var xb: float = s * ro
		var x0 := minf(xa, xb)
		var x1 := maxf(xa, xb)
		b.quad(Vector3(x0, ya, z), Vector3(x1, ya, z), Vector3(x1, ys, z), Vector3(x0, ys, z), rsh, Kit.N_SOUTH)
	var segs := 28
	for k in segs:
		var a0 := PI * float(k) / segs
		var a1 := PI * float(k + 1) / segs
		b.quad(Vector3(ro * cos(a0), ys + ro * sin(a0), z), Vector3(ri * cos(a0), ys + ri * sin(a0), z),
			Vector3(ri * cos(a1), ys + ri * sin(a1), z), Vector3(ro * cos(a1), ys + ro * sin(a1), z), rsh, Kit.N_SOUTH)
	# a soft warm falloff on the stone just outside the rim (two metres, fading out)
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.35)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	for s in [-1.0, 1.0]:
		var xa: float = s * ro
		var xb: float = s * (ro + 2.5)
		b.view_origin = Vector3(xa, (ya + ys) * 0.5, z + 1000.0)
		b.overlay_poly(PackedVector3Array([Vector3(xa, ya, z), Vector3(xb, ya, z), Vector3(xb, ys - 20.0, z), Vector3(xa, ys - 20.0, z)]),
			[warm, clear, clear, Color(warm.r, warm.g, warm.b, 0.0)], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# the lobby slot in the arch, the glass column above it

## Top of the fan-light (its crown): the inner head's top plus FAN_R.
static func fan_top() -> float:
	return Plan.door_y() + Plan.DOOR_H + 1.8 + Plan.FAN_R


## THE FAN-LIGHT on the inner head (y0): a half disc of lit glass, hot at the hub and warm at the
## rim, FAN_RAYS bronze rays from a hot hub, a bronze rim. All on the back plane, in front of it.
func _fan(z: float, y0: float) -> void:
	var r := Plan.FAN_R
	var segs := 24
	var c := Vector3(0, y0, z + 0.05)
	var fsh := Callable(self, "_fan_col").bind(c, r)
	b.view_origin = c + Vector3(0, 0, 1000.0)
	for k in segs:
		var a0 := PI * float(k) / segs
		var a1 := PI * float(k + 1) / segs
		for ring in [[0.0, 0.45], [0.45, 1.0]]:
			var ra: float = float(ring[0]) * r
			var rb: float = float(ring[1]) * r
			var p00 := c + Vector3(ra * cos(a0), ra * sin(a0), 0)
			var p01 := c + Vector3(ra * cos(a1), ra * sin(a1), 0)
			var p10 := c + Vector3(rb * cos(a0), rb * sin(a0), 0)
			var p11 := c + Vector3(rb * cos(a1), rb * sin(a1), 0)
			if ra < 0.01:
				b.tri(c, p10, p11, fsh, Kit.N_SOUTH)
			else:
				b.quad(p00, p10, p11, p01, fsh, Kit.N_SOUTH)
	# the rays: tapering bronze bars from the hub to the rim (a little proud of the glass)
	var zr := z + 0.18
	for i in Plan.FAN_RAYS:
		var a := PI * float(i + 1) / float(Plan.FAN_RAYS + 1)
		var dv := Vector3(cos(a), sin(a), 0)
		var pv := Vector3(-sin(a), cos(a), 0)
		var r0 := 1.9
		var p0 := Vector3(0, y0, zr) + dv * r0
		var p1 := Vector3(0, y0, zr) + dv * (r - 0.1)
		b.quad(p0 - pv * 0.09, p1 - pv * 0.16, p1 + pv * 0.16, p0 + pv * 0.09, BRONZE, Kit.N_SOUTH)
	# the hub ring and the outer rim: bronze half rings; the hub itself the hottest glass
	for rr in [[1.6, 1.95], [r - 0.15, r + 0.35]]:
		for k in segs:
			var a0 := PI * float(k) / segs
			var a1 := PI * float(k + 1) / segs
			var ri: float = rr[0]
			var ro: float = rr[1]
			b.quad(Vector3(ri * cos(a0), y0 + ri * sin(a0), zr), Vector3(ro * cos(a0), y0 + ro * sin(a0), zr),
				Vector3(ro * cos(a1), y0 + ro * sin(a1), zr), Vector3(ri * cos(a1), y0 + ri * sin(a1), zr), BRONZE, Kit.N_SOUTH)
	# the base bar the fan stands on
	box(-r - 0.35, r + 0.35, y0, y0 + 0.35, -z - 0.3, -z, BRONZE)
	halo(Vector3(0, y0 + 1.2, z + 0.4), 3.2, Plan.LIT, 0.45)


func _fan_col(p: Vector3, _n: Vector3, c: Vector3, r: float) -> Color:
	var u := clampf((p - c).length() / r, 0.0, 1.0)
	return GLASS_HOT.lerp(Plan.LIT, smoothstep(0.1, 0.7, u)).lerp(Plan.LIT.lerp(Plan.DEEP, 0.3), smoothstep(0.7, 1.0, u))


## The narrow lobby slot over the fan-light: a light between stone fins, heavy bronze transoms
## every 5.5 m (real boxes), bright low, falling to dark glass high.
func _lobby_slot() -> void:
	var z := -Plan.door_d()
	var w := Plan.LOBBY_HALF
	var y0 := fan_top() + 1.2 + Plan.DOOR_STEP + 2.5
	var y1 := y0 + 27.5
	var fsh := Callable(self, "frame_col")
	for s in [-1.0, 1.0]:
		var xa: float = s * w
		var xb: float = s * (w + 1.0)
		box(minf(xa, xb), maxf(xa, xb), y0 - 1.0, y1 + 1.0, -z - 1.0, -z, fsh)
	box(-w - 1.0, w + 1.0, y0 - 1.0, y0, -z - 1.2, -z, fsh)
	box(-w - 1.0, w + 1.0, y1, y1 + 1.0, -z - 1.0, -z, fsh)
	b.view_origin = Vector3(0, (y0 + y1) * 0.5, z + 1000.0)
	b.window(Vector3(-w, y0, z + 0.03), Vector3(w, y0, z + 0.03), Vector3(w, y1, z + 0.03), Vector3(-w, y1, z + 0.03), {
		"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.9,
		"bottom_boost": 0.6, "top_dim": 0.9, "mullion": 0.0, "fog": 0.0})
	# fix round 1: ONE tall light with two transoms, no centre mullion (it read as a grid of panes)
	for t in [0.38, 0.7]:
		var y: float = lerpf(y0, y1, t)
		box(-w, w, y - 0.3, y + 0.3, -z - 0.5, -z, BRONZE)


func _glass_column() -> void:
	var gc: Array = Plan.glass_col()
	var w := Plan.GLASS_COL_W * 0.5
	var z := -Plan.BLOCK_D0 - Plan.GLASS_COL_DEEP      # the slot's back plane (d -40)
	var y0: float = float(gc[0]) + 1.5
	var y1: float = float(gc[1]) - 1.5
	b.view_origin = Vector3(0, (y0 + y1) * 0.5, z + 1000.0)
	b.window(Vector3(-w + 0.6, y0, z + 0.03), Vector3(w - 0.6, y0, z + 0.03), Vector3(w - 0.6, y1, z + 0.03), Vector3(-w + 0.6, y1, z + 0.03), {
		"color": Plan.LIT, "cols": 3, "rows": 5, "bar": 0.01, "intensity": 0.85,
		"bottom_boost": 0.5, "top_dim": 0.6, "mullion": 0.1, "fog": 0.0})
	# its falloff on the slot's two cheeks (warm at the back, fading toward the face)
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.6)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	for s in [-1.0, 1.0]:
		var x: float = s * (w - 0.03)
		b.view_origin = Vector3(x - s * 100.0, (y0 + y1) * 0.5, z - 3.0)
		b.overlay_poly(PackedVector3Array([Vector3(x, y0, z), Vector3(x, y1, z), Vector3(x, y1, z + Plan.GLASS_COL_DEEP), Vector3(x, y0, z + Plan.GLASS_COL_DEEP)]),
			[warm, Color(warm.r, warm.g, warm.b, 0.25), clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# lamps

func _lamps() -> void:
	var l4 := Plan.door_y()
	var bsh := Callable(self, "bronze_col")
	for lp in Plan.COURT_LAMPS:
		var v: Vector2 = lp
		var hgt := Plan.COURT_LAMP_H
		# a stepped bronze base, a slim shaft with a collar, the lantern, a three-step deco cap
		box(v.x - 0.8, v.x + 0.8, l4, l4 + 0.5, v.y - 0.8, v.y + 0.8, bsh)
		box(v.x - 0.55, v.x + 0.55, l4 + 0.5, l4 + 1.3, v.y - 0.55, v.y + 0.55, bsh)
		box(v.x - 0.18, v.x + 0.18, l4 + 1.3, l4 + hgt - 1.9, v.y - 0.18, v.y + 0.18, bsh)
		box(v.x - 0.32, v.x + 0.32, l4 + hgt - 2.6, l4 + hgt - 2.3, v.y - 0.32, v.y + 0.32, bsh)
		box(v.x - 0.6, v.x + 0.6, l4 + hgt - 1.9, l4 + hgt - 1.75, v.y - 0.6, v.y + 0.6, bsh)
		_lantern(Vector3(v.x, l4 + hgt - 1.75, -v.y), 0.5, 1.5)
		var cy := l4 + hgt - 0.25
		for st in [[0.7, 0.2], [0.5, 0.25], [0.3, 0.3], [0.1, 0.45]]:
			var hw: float = st[0]
			box(v.x - hw, v.x + hw, cy, cy + float(st[1]), v.y - hw, v.y + hw, bsh)
			cy += float(st[1])
		halo(Vector3(v.x, l4 + hgt - 1.0, -v.y), 2.6, Plan.LIT, 0.6)


## The cart's brass: lighter bronze, lit warm by the door (fix round 1: it read pale grey).
func rim_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Color("#6a4a2a"), 1.0, srcs, p, n)


func trunk_col(p: Vector3, n: Vector3) -> Color:
	var base := Color("#2a1d16") if absf(n.y) < 0.5 else Color("#1c1511")
	return Paint.shade(base, 1.0, srcs, p, n)


func bronze_col(p: Vector3, n: Vector3) -> Color:
	var base := BRONZE_EDGE if absf(n.y) < 0.5 else BRONZE
	return Paint.shade(base.lerp(BRONZE, 0.4), 1.0, srcs, p, n)


## A lit lantern box: base centre c, half width hw, height hh; four lit sides, brighter low.
func _lantern(c: Vector3, hw: float, hh: float) -> void:
	var lo := GLASS_HOT
	var hi := Plan.LIT
	var sh := Callable(self, "_ramp_col").bind(c.y, hh, lo, hi)
	box(c.x - hw, c.x + hw, c.y, c.y + hh, -c.z - hw, -c.z + hw, sh, false, false)


## A small halo crossed in two planes (shows from the side too), as tower/regions/crown.gd _halo.
func halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, SPILL_FOG, 1.0, 1.0)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, SPILL_FOG)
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


# -------------------------------------------------------------------------------------------
# pass 5: the figures' painted floor shadows and the lore at the door

## A dark tapering strip on the floor from each figure's feet away from the door's light (the
## figures stand at actors/entry_people.gd FIGURES), as club/regions/gate.gd.
func _figure_shadows() -> void:
	var g := Plan.door_y() + 0.07
	var sh := Plan.DEEP.darkened(0.3)
	for f in EntryPeople.FIGURES:
		var x: float = f[0]
		var d: float = f[1]
		var src := Vector2(clampf(x, -Plan.DOOR_HALF, Plan.DOOR_HALF), Plan.door_d())
		var dv := (Vector2(x, d) - src).normalized()
		var pv := Vector2(-dv.y, dv.x)
		var a := Vector2(x, d) + pv * 0.3
		var bb := Vector2(x, d) - pv * 0.3
		var c := Vector2(x, d) + dv * 3.4 - pv * 0.1
		var e := Vector2(x, d) + dv * 3.4 + pv * 0.1
		b.view_origin = Vector3(x, g + 1000.0, -d)
		b.quad(Vector3(a.x, g, -a.y), Vector3(bb.x, g, -bb.y), Vector3(c.x, g, -c.y), Vector3(e.x, g, -e.y), sh, Vector3.UP)


## LORE (pass 5), two small things that say what the place is:
##   THE CAB RANK: a bronze post with a small lit plate TAXIS (0.5 m letters) at the deck's east
##     side, beside the car rectangle: visiting money arrives and leaves by car, at any hour.
##   THE LUGGAGE CART: a brass porter's cart with three dark trunks by the open door leaf: guests
##     who come to stay, with their trunks (the hotel of shipping heirs, envoys and film people).
func _lore() -> void:
	var l4 := Plan.door_y()
	var bsh := Callable(self, "bronze_col")
	# the cab-rank post (x 12.6, d -65.5), plate facing the axis (local -x) and the court
	var px := 12.6
	var pd := -65.5
	box(px - 0.3, px + 0.3, l4, l4 + 0.25, pd - 0.3, pd + 0.3, bsh)
	box(px - 0.08, px + 0.08, l4 + 0.25, l4 + 2.6, pd - 0.08, pd + 0.08, bsh)
	# fix round 1: the plate now faces the axis approach from the canyon (local south), so the
	# player walking from the car to the door reads it
	box(px - 1.05, px + 1.05, l4 + 2.0, l4 + 2.9, pd - 0.12, pd + 0.12, bsh)
	var plate := Plan.LIT.lerp(Plan.LIT_HOT, 0.25)
	var zp := -pd + 0.13
	b.view_origin = Vector3(px, l4 + 2.45, zp + 1000.0)
	b.quad(Vector3(px - 0.95, l4 + 2.08, zp), Vector3(px + 0.95, l4 + 2.08, zp),
		Vector3(px + 0.95, l4 + 2.82, zp), Vector3(px - 0.95, l4 + 2.82, zp), plate, Kit.N_SOUTH)
	Letters.emit(b, "TAXIS", Vector3(px, l4 + 2.2, zp + 0.02), Kit.N_SOUTH, 0.5, Plan.DEEP, {"depth": 0.0})
	halo(Vector3(px, l4 + 2.45, zp + 0.4), 1.1, Plan.LIT, 0.35)
	# the luggage cart (x 10.6, d -40.5): a brass frame on four small wheels, three trunks, a bar
	var cx := 10.6
	var cd := -40.6
	box(cx - 0.9, cx + 0.9, l4 + 0.3, l4 + 0.42, cd - 0.55, cd + 0.55, bsh)
	for wx in [-0.7, 0.7]:
		for wd in [-0.42, 0.42]:
			box(cx + wx - 0.1, cx + wx + 0.1, l4, l4 + 0.3, cd + wd - 0.1, cd + wd + 0.1, BRONZE)
	for sx in [-0.85, 0.85]:
		box(cx + sx - 0.05, cx + sx + 0.05, l4 + 0.42, l4 + 2.0, cd - 0.05, cd + 0.05, Callable(self, "rim_col"))
	box(cx - 0.9, cx + 0.9, l4 + 1.95, l4 + 2.08, cd - 0.06, cd + 0.06, Callable(self, "rim_col"))
	# fix round 1: dark leather trunks (not pale stone), each with one lighter brass edge band; the
	# cart's frame takes the door's light as a warm bronze rim
	var trunk := Callable(self, "trunk_col")
	var tb := Callable(self, "rim_col")
	for t in [[cx - 0.75, cx + 0.35, l4 + 0.42, l4 + 1.05, cd - 0.45, cd + 0.4], [cx - 0.6, cx + 0.2, l4 + 1.05, l4 + 1.5, cd - 0.35, cd + 0.3], [cx + 0.4, cx + 0.8, l4 + 0.42, l4 + 1.25, cd - 0.3, cd + 0.3]]:
		box(float(t[0]), float(t[1]), float(t[2]), float(t[3]), float(t[4]), float(t[5]), trunk)
		box(float(t[0]) - 0.02, float(t[1]) + 0.02, float(t[3]) - 0.12, float(t[3]) - 0.04, float(t[4]) - 0.02, float(t[5]) + 0.02, tb)


# -------------------------------------------------------------------------------------------
# the lit floor and the spill on the stone round the door

## The paving of deck, court and arch floor: a fine grid lifted 4 cm, lit by the door's sources.
func _floor() -> void:
	var l4 := Plan.door_y() + 0.04
	var fl: Array = Plan.l4_floors()
	var fsh := Callable(self, "floor_col")
	for i in 3:
		var r: Rect2 = fl[i]
		var nu := maxi(2, int(ceil(r.size.x / 1.5)))
		var nv := maxi(2, int(ceil(r.size.y / 1.5)))
		quad_grid(Vector3(r.position.x, l4, -r.position.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, -r.size.y), nu, nv, fsh, Vector3.UP)


func floor_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(FLOOR, 1.0, floor_srcs, p, n)


## Additive spill grids on the stone round the door (no subdivision of the solids needed).
func _spills() -> void:
	var l4 := Plan.door_y()
	var z := -Plan.door_d()
	var top := l4 + 52.0
	# fix round 1: each arch spill in two bands: up to the canopy's top the door's short-reach light
	# only (eye height: hot at the threshold, gone within a few metres), above it THE PORTAL's light
	# too (arch_srcs: the back plane warm over the fan-light, the jambs' fall), which the canyon sees
	var ym := l4 + Plan.CANOPY_Y + Plan.CANOPY_T
	var bands: Array = [[l4, ym, srcs, 1.0, 6], [ym, top, arch_srcs, 1.8, 20]]
	# the back plane round the door, between the innermost reveal's jambs
	var r2: Array = Plan.arch_reveal(Plan.ARCH_REVEALS - 1)
	var hw: float = r2[0]
	for bd in bands:
		Paint.spill(b, Vector3(-hw, float(bd[0]), z), Vector3(2.0 * hw, 0, 0), Vector3(0, float(bd[1]) - float(bd[0]), 0), 16, int(bd[4]), Vector3(0, 0, 1), bd[2], 0.05, SPILL_FOG, float(bd[3]))
	# the reveals' inner sides (each reveal's jamb faces the axis) and the steps' fronts
	for i in Plan.ARCH_REVEALS:
		var r: Array = Plan.arch_reveal(i)
		var half: float = r[0]
		var o0: float = Plan.ARCH_STEP * i
		var o1: float = Plan.ARCH_STEP * (i + 1)
		for s in [-1.0, 1.0]:
			var x: float = s * half
			for bd in bands:
				var ya: float = bd[0]
				var yb: float = bd[1]
				Paint.spill(b, Vector3(x, ya, -Plan.BLOCK_D0 - o0), Vector3(0, 0, -(o1 - o0)), Vector3(0, yb - ya, 0), 3, int(bd[4]), Vector3(-s, 0, 0), bd[2], 0.05, SPILL_FOG, float(bd[3]))
				if i > 0:
					var xo: float = s * (half + Plan.ARCH_STEP)
					Paint.spill(b, Vector3(minf(x, xo), ya, -Plan.BLOCK_D0 - o0), Vector3(absf(xo - x), 0, 0), Vector3(0, yb - ya, 0), 3, int(bd[4]), Vector3(0, 0, 1), bd[2], 0.05, SPILL_FOG, float(bd[3]))
	# the block front beside the arch and the wings' court faces; pass 5: a low WASH along the court's
	# back wall and the wings' court faces (the court's floor light thrown up the stone), hottest at
	# the foot and gone ~5 m up: the warmth the canyon sees under the canopy
	var ax := Plan.ARCH_W * 0.5
	var wash: Array = [Paint.segment(Vector3(-Plan.WING_X0, l4 + 0.4, -Plan.BLOCK_D0 + 0.8), Vector3(Plan.WING_X0, l4 + 0.4, -Plan.BLOCK_D0 + 0.8), 5.5, 0.9, Plan.LIT)]
	for s in [-1.0, 1.0]:
		wash.append(Paint.segment(Vector3(s * (Plan.WING_X0 - 0.8), l4 + 0.4, -Plan.WING_D0), Vector3(s * (Plan.WING_X0 - 0.8), l4 + 0.4, -Plan.BLOCK_D0), 5.5, 0.7, Plan.LIT))
	for s in [-1.0, 1.0]:
		var xa: float = s * ax
		var xb: float = s * Plan.WING_X0
		# fix round 1: the wash is clamped to ~5 m above the floor (it read as an even warm band to the
		# frame's top); the court lamps add their own small pool on the stone near them
		var lampw: Array = wash + [Paint.point(Vector3(s * 20.5, l4 + Plan.COURT_LAMP_H - 1.0, 49.0), 5.0, 0.6, Plan.LIT)]
		Paint.spill(b, Vector3(minf(xa, xb), l4, -Plan.BLOCK_D0), Vector3(absf(xb - xa), 0, 0), Vector3(0, 8.0, 0), 6, 8, Vector3(0, 0, 1), lampw, 0.05, SPILL_FOG, 1.2)
		Paint.spill(b, Vector3(s * Plan.WING_X0, l4, -Plan.BLOCK_D0), Vector3(0, 0, Plan.BLOCK_D0 - Plan.WING_D0), Vector3(0, 8.0, 0), 8, 8, Vector3(-s, 0, 0), lampw, 0.05, SPILL_FOG, 1.2)
	# the canopy's soffit, lit from below
	var cy := l4 + Plan.CANOPY_Y
	var ch := Plan.CANOPY_HALF
	Paint.spill(b, Vector3(-ch, cy, -Plan.CANOPY_D1), Vector3(2.0 * ch, 0, 0), Vector3(0, 0, Plan.CANOPY_D1 - Plan.CANOPY_D0), 28, 13, Vector3.DOWN, floor_srcs, 0.05, SPILL_FOG, 1.3)


# -------------------------------------------------------------------------------------------
# the lift's lit doors: at its L4 stop (the west gallery) and, because the world-east end face
# needs its warm accent near the top (pass 2's open point), at the sky balcony (628); the L1 and L2
# stops' surrounds are pass 4.

func _lift_door() -> void:
	var gx0: float = (Plan.gallery_rects()[0] as Rect2).position.x
	var s := Plan.lift_span()
	_lift_surround(Plan.door_y(), Rect2(gx0, s.x - 8.0, Plan.lift_face_x() - Plan.LIFT_JAMB_OUT - gx0, Plan.GALLERY_D1 - s.x + 8.0))
	var bal: Rect2 = Plan.lift_stop_rect(3)
	_lift_surround(float(Plan.lift_stops()[3]), Rect2(bal.position.x, bal.position.y, bal.size.x - Plan.LIFT_JAMB_OUT, bal.size.y))
	_balcony_rails(float(Plan.lift_stops()[3]))


## Pass 5: the sky balcony's rails (Plan.balcony_rails()), as the L4 rails in front.gd: posts every
## 2.2 m, a top and a middle rail, dark bronze; nav.gd blocks the same lines.
func _balcony_rails(y: float) -> void:
	var rh := Plan.RAIL_H
	var rsh := Callable(self, "bronze_col")
	for seg in Plan.balcony_rails():
		var a: Vector2 = seg[0]
		var c: Vector2 = seg[1]
		var ln := a.distance_to(c)
		if ln < 0.2:
			continue
		var n := maxi(1, int(ceil(ln / 2.2)))
		for i in n + 1:
			var p := a.lerp(c, float(i) / n)
			box(p.x - 0.06, p.x + 0.06, y, y + rh, p.y - 0.06, p.y + 0.06, rsh, true, false)
		for yy in [[rh - 0.1, rh], [0.5, 0.6]]:
			box(minf(a.x, c.x) - 0.04, maxf(a.x, c.x) + 0.04, y + float(yy[0]), y + float(yy[1]), minf(a.y, c.y) - 0.04, maxf(a.y, c.y) + 0.04, rsh)


## One lit surround at stop height y: two proud jambs with a lit strip each, a hood over the gates
## (in front of the face: the cab passes behind it), the warm light on the floor rect fl (plan).
func _lift_surround(y: float, fl: Rect2) -> void:
	var s := Plan.lift_span()
	var fx := Plan.lift_face_x()
	var jo := Plan.LIFT_JAMB_OUT
	var jw := Plan.LIFT_JAMB
	var hgt := Plan.LIFT_SURROUND_H
	var fsh := Callable(self, "lift_col").bind(y)
	var g := Plan.LIFT_JAMB_GAP
	for dr in [[s.x - g - jw, s.x - g], [s.y + g, s.y + g + jw]]:
		box(fx - jo, fx, y, y + hgt, float(dr[0]), float(dr[1]), fsh)
		var dm := (float(dr[0]) + float(dr[1])) * 0.5
		var x := fx - jo - 0.03
		b.view_origin = Vector3(x - 1000.0, y + 4.0, -dm)
		b.window(Vector3(x, y + 1.2, -(dm - 0.3)), Vector3(x, y + 1.2, -(dm + 0.3)), Vector3(x, y + hgt - 2.6, -(dm + 0.3)), Vector3(x, y + hgt - 2.6, -(dm - 0.3)), {
			"color": LIFT_GLASS, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 1.0,
			"bottom_boost": 0.4, "top_dim": 0.3, "mullion": 0.0, "fog": 0.0})
	box(fx - jo - 0.4, fx, y + hgt - 2.2, y + hgt, s.x - g - jw - 0.4, s.y + g + jw + 0.4, fsh)
	var hl := Plan.LIT.lerp(Plan.LIT_HOT, 0.3)
	b.view_origin = Vector3(fx - 1000.0, y + hgt - 2.5, -(s.x + s.y) * 0.5)
	b.quad(Vector3(fx - jo - 0.43, y + hgt - 2.2, -(s.x - g - jw)), Vector3(fx - jo - 0.43, y + hgt - 2.2, -(s.y + g + jw)),
		Vector3(fx - jo - 0.43, y + hgt - 1.9, -(s.y + g + jw)), Vector3(fx - jo - 0.43, y + hgt - 1.9, -(s.x - g - jw)), hl, Kit.N_WEST)
	var ls: Array = [Paint.segment(Vector3(fx - jo - 0.5, y + 3.0, -(s.x - jw * 0.5)), Vector3(fx - jo - 0.5, y + 3.0, -(s.y + jw * 0.5)), 9.0, 0.9, LIFT_GLASS)]
	Paint.spill(b, Vector3(fl.position.x, y + 0.04, -fl.position.y), Vector3(fl.size.x, 0, 0), Vector3(0, 0, -fl.size.y), 8, 12, Vector3.UP, ls, 0.0, SPILL_FOG)


func lift_col(p: Vector3, n: Vector3, y: float) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var s := Plan.lift_span()
	var fx := Plan.lift_face_x()
	var ls: Array = [Paint.segment(Vector3(fx - 1.4, y + 4.0, -(s.x - 1.0)), Vector3(fx - 1.4, y + 4.0, -(s.y + 1.0)), 6.0, 0.7, LIFT_GLASS)]
	return Paint.shade(Plan.stone_col(Plan.PIER, p, n), 1.0, ls, p, n)
