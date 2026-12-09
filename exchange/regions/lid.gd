extends "res://exchange/solid.gd"
## Part "lid" of BOURSE: block_y1() (412) .. the ridge vent (~496). THE STRONGBOX'S LID.
## Plan: exchange/plan.gd.
##
## FORM (read from 600 m as one stepped cap, no spire, no dome, no teeth):
##   a dark SHADOW JOINT (412 .. 420, the box stepped in to +-50: a notch at every corner); a heavy
##   dark RIM band (420 .. 432, +-59); a steep DEEP SKIRT (432 .. 452) up to the attic, with broad
##   STANDING SEAMS (five on the long faces, four on the short, lighter sides catching the haze);
##   the lettered ATTIC block (+-42 x, +-36 d) to L7 = 480, lighter edge strips at its corners; on
##   the attic THE ROOF: a low hipped lid (ridge 12 m above the eaves along x, seams on every
##   slope) with ONE long ridge vent on the ridge, the board's machine plant, sized to the block:
##   seen from the flying car a pitched roof, never a flat deck.
## LETTERS: BOURSE, 10 m (Plan.LID_LETTER), on the attic's SOUTH (front) and WEST faces only, lit,
##   with a warm falloff painted on the attic stone above and below the line.
## KEEP-OUTS: nothing on the skirt (no lift head, no boxes); nothing above the ridge vent.

const SEAM_W := 1.6           ## standing seams on the skirt and the roof: width ...
const SEAM_H := 0.9           ## ... and height above the slope
const ROOF_RISE := 12.0       ## the hipped roof: ridge this far above the attic top ...
const RIDGE_HX := 10.0        ## ... running x +-10 at d 0
const VENT_HX := 16.0         ## the ridge vent: x +-16, d +-3, 7 m high from the ridge
const VENT_HD := 3.0
const VENT_H := 7.0
const GLOW_REACH := 4.0       ## the letters' painted falloff on the attic: reach (m) ...
const GLOW_K := 0.32          ## ... and strength at the letters' edge


func build(p_b) -> void:
	_setup(p_b)
	cuts = [Plan.block_y1(), Plan.rim_y0(), Plan.rim_y1(), Plan.skirt_y1(), Plan.attic_y1()]
	_lid()
	_seams()
	_roof()
	_letters()


func _lid() -> void:
	var y0 := Plan.block_y1()
	var hr := Plan.HALF_REVEAL
	var hm := Plan.HALF_RIM
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	box(-hr, hr, y0, Plan.rim_y0(), -hr, hr, _sh("slot_col"))
	box(-hm, hm, Plan.rim_y0(), Plan.rim_y1(), -hm, hm, _sh("rim_col"))
	frustum(Plan.rim_y1(), hm, hm, Plan.skirt_y1(), ax, ad, Plan.DEEP)
	box(-ax, ax, Plan.rim_y1(), Plan.attic_y1(), -ad, ad, _sh("attic_col"), false, true)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_edge_post(sx * ax, sd * ad, sx, sd, Plan.skirt_y1(), Plan.attic_y1(), EDGE_MIX)


## The attic: pier stone, a step lighter toward the top (it stands against the sky).
func attic_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.TEAL, 0.12)


## Standing seams on the skirt: ribs following the slope from the rim to the attic's foot.
func _seams() -> void:
	var y0 := Plan.rim_y1()
	var y1 := Plan.skirt_y1()
	var hm := Plan.HALF_RIM
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	# along x on the south / north skirt (5 seams), along d on the east / west skirt (4 seams)
	for f in [0.0, 0.5, -0.5, 0.9, -0.9]:
		for sd in [-1.0, 1.0]:
			_rib(Vector3(f * hm, y0, -sd * hm), Vector3(f * ax, y1, -sd * ad), Vector3(1, 0, 0))
	for f in [0.3, -0.3, 0.85, -0.85]:
		for sx in [-1.0, 1.0]:
			_rib(Vector3(sx * hm, y0, -f * hm), Vector3(sx * ax, y1, -f * ad), Vector3(0, 0, 1))


## A rib from a (low, world coords) to c (high) on a sloped face, w wide along `across`, standing
## SEAM_H off the slope: a closed hexahedron.
func _rib(a: Vector3, c: Vector3, across: Vector3) -> void:
	var along := (c - a).normalized()
	var up := across.cross(along).normalized()
	if up.y < 0.0:
		up = -up
	var hw := across * SEAM_W * 0.5
	var lift := up * SEAM_H
	var sink := -up * 0.4
	hexa([a - hw + sink, a + hw + sink, c + hw + sink, c - hw + sink,
		a - hw + lift, a + hw + lift, c + hw + lift, c - hw + lift], _sh("seam_col"))


## Seams: their sides catch a little haze light; their crowns stay near DEEP.
func seam_col(p: Vector3, n: Vector3) -> Color:
	var side := Plan.stone_col(Plan.PIER, p, Vector3(n.x, 0.0, n.z).normalized() if absf(n.y) < 0.99 else Vector3(0, 0, 1))
	return side.lerp(Plan.DEEP, clampf(0.35 + 0.6 * absf(n.y), 0.0, 0.92))


## The hipped roof on the attic: four slopes from the eaves (+-42 / +-36 at 480) to a ridge along
## x (+-10 at d 0), seams on each slope, one long ridge vent.
func _roof() -> void:
	var y0 := Plan.attic_y1()
	var yr := y0 + ROOF_RISE
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	var e := [Vector3(-ax, y0, ad), Vector3(ax, y0, ad), Vector3(ax, y0, -ad), Vector3(-ax, y0, -ad)]
	var r0 := Vector3(-RIDGE_HX, yr, 0.0)
	var r1 := Vector3(RIDGE_HX, yr, 0.0)
	var sh := _sh("roof_col")
	# south slope (z > 0), north slope, east hip, west hip, and the closing bottom
	_face([e[0], e[1], r1, r0], sh)
	_face([e[2], e[3], r0, r1], sh)
	_face([e[1], e[2], r1], sh)
	_face([e[3], e[0], r0], sh)
	b.quad(e[0], e[1], e[2], e[3], Plan.DEEP, Vector3.DOWN)
	# seams down the long slopes
	for f in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		for s in [-1.0, 1.0]:
			var lo := Vector3(f * ax, y0, s * ad)
			var hi := Vector3(f * RIDGE_HX, yr, 0.0)
			_rib(lo, lo.lerp(hi, 0.96), Vector3(1, 0, 0))
	# the ridge vent: a long blunt louvred box on the ridge
	box(-VENT_HX, VENT_HX, yr - 2.0, yr + VENT_H, -VENT_HD, VENT_HD, _sh("vent_col"))
	box(-VENT_HX - 1.0, VENT_HX + 1.0, yr + VENT_H, yr + VENT_H + 1.2, -VENT_HD - 1.0, VENT_HD + 1.0, _sh("rim_col"))


func roof_col(p: Vector3, n: Vector3) -> Color:
	return Plan.DEEP.lerp(Plan.stone_col(Plan.WALL, p, Vector3(n.x, 0, n.z).normalized()), 0.12)


## The vent's long faces carry dark louvre bands (painted, not modelled).
func vent_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.DEEP, 0.25)


func _letters() -> void:
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	var h := Plan.LID_LETTER
	var ly := Plan.skirt_y1() + 0.5 * (Plan.attic_y1() - Plan.skirt_y1()) - h * 0.5
	var o := 0.15
	Letters.emit(b, Plan.NAME, Vector3(0.0, ly, ad + o), Vector3(0, 0, 1), h, Plan.LIT_HOT)
	Letters.emit(b, Plan.NAME, Vector3(-ax - o, ly, 0.0), Vector3(-1, 0, 0), h, Plan.LIT_HOT)
	# the letters' warm falloff on the attic stone: an opaque skin 6 cm in front of the face,
	# subdivided and shaded with an area source on the letter line (vertex colours, so the
	# open world fogs it like the stone round it)
	var w := Letters.width(Plan.NAME, h) * 0.5
	var y0 := Plan.skirt_y1()
	var y1 := Plan.attic_y1()
	for face in [[Vector3(0, 0, ad + 0.06), Vector3(1, 0, 0), Vector3(0, 0, 1), ax], [Vector3(-ax - 0.06, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), ad]]:
		var c: Vector3 = face[0]
		var t: Vector3 = face[1]
		var n: Vector3 = face[2]
		var half: float = face[3] - EDGE_W
		var sh := Callable(self, "glow_col").bind(c + Vector3(0, ly + h * 0.5, 0), t, w, h * 0.5)
		var nu := 16
		var nv := 6
		for i in nu:
			for k in nv:
				var u0 := -half + 2.0 * half * float(i) / nu
				var u1 := -half + 2.0 * half * float(i + 1) / nu
				var v0 := lerpf(y0, y1, float(k) / nv)
				var v1 := lerpf(y0, y1, float(k + 1) / nv)
				b.quad(c + t * u0 + Vector3(0, v0, 0), c + t * u1 + Vector3(0, v0, 0), c + t * u1 + Vector3(0, v1, 0), c + t * u0 + Vector3(0, v1, 0), sh, n)


## The attic stone with the letters' warm falloff: k from the distance (in the face's plane) to
## the letter band's rectangle (centre c, along t half width hw, half height hh).
func glow_col(p: Vector3, n: Vector3, c: Vector3, t: Vector3, hw: float, hh: float) -> Color:
	var q := p - c
	var du := maxf(absf(q.dot(t)) - hw, 0.0)
	var dv := maxf(absf(q.y) - hh, 0.0)
	var d := sqrt(du * du + dv * dv)
	var r := GLOW_REACH
	var att := 1.0 / (1.0 + (d / r) * (d / r))
	att *= att * (1.0 - smoothstep(2.5 * r, 4.5 * r, d))
	return Light.add(attic_col(p, n), GLOW_K * att)


# ===========================================================================================
# helpers

## A flat convex face (3 or 4 points) with its outward normal from the lid's centre.
func _face(pts: Array, sh) -> void:
	var a: Vector3 = pts[0]
	var p1: Vector3 = pts[1]
	var p2: Vector3 = pts[2]
	var n := (p1 - a).cross(p2 - a).normalized()
	var cen := Vector3.ZERO
	for q in pts:
		cen += q
	cen /= float(pts.size())
	if n.dot(cen - Vector3(0, Plan.attic_y1(), 0)) < 0.0:
		n = -n
	if pts.size() == 4:
		b.quad(pts[0], pts[1], pts[2], pts[3], sh, n)
	else:
		b.poly(PackedVector3Array(pts), sh, n)


## A closed hexahedron from 8 corners: 0..3 the bottom ring, 4..7 the top ring above them.
func hexa(p: Array, sh) -> void:
	var cen := Vector3.ZERO
	for q in p:
		cen += q
	cen /= 8.0
	var faces := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	for f in faces:
		var a: Vector3 = p[f[0]]
		var bb: Vector3 = p[f[1]]
		var c: Vector3 = p[f[2]]
		var d: Vector3 = p[f[3]]
		var n := (bb - a).cross(d - a).normalized()
		if n.dot((a + c) * 0.5 - cen) < 0.0:
			n = -n
		b.quad(a, bb, c, d, sh, n)
