extends "res://exchange/solid.gd"
## Part "lid" of BOURSE: block_y1() (412) .. the ridge vent (~496). THE STRONGBOX'S LID.
## Plan: exchange/plan.gd.
##
## FORM (read from 600 m as one stepped cap, no spire, no dome, no teeth):
##   a dark SHADOW JOINT (412 .. 415, the box stepped in to +-50: a notch at every corner); a heavy
##   dark RIM course (415 .. 432, +-58); a short DEEP CHAMFER (432 .. 438, pass 5 fix round: the 20 m
##   sloped skirt read as a hat's eaves) up to the ATTIC block (+-52 x, +-50 d) to L7 = 480, lighter
##   edge strips at its corners, ending in a LOW PARAPET (3 m); behind it THE ROOF: a low hipped lid
##   (ridge 7 m above the eaves along x, seams on every slope, hidden from the street and the side)
##   with ONE long ridge vent, the board's machine plant: from the flying car a pitched roof, never a
##   flat deck; from the street two stacked blocks, rim and attic.
## LETTERS: BOURSE, 10 m (Plan.LID_LETTER), on the attic's SOUTH (front) and WEST faces only, lit,
##   with a warm falloff painted on the attic stone above and below the line.
## KEEP-OUTS: nothing on the skirt (no lift head, no boxes); nothing above the ridge vent.

const SEAM_W := 1.6           ## standing seams on the skirt and the roof: width ...
const SEAM_H := 0.9           ## ... and height above the slope
const ROOF_RISE := 7.0        ## the hipped roof behind the parapet: ridge this far above the attic top (fix round:
                              ##   12 -> 7, hidden behind the parapet from the street and the side) ...
const ROOF_IN := 1.4          ## ... its eaves this far inside the attic's faces (the parapet's thickness) ...
const RIDGE_HX := 10.0        ## ... the ridge running x +-10 at d 0
const VENT_HX := 16.0         ## the ridge vent: x +-16, d +-3, 5 m high from the ridge
const VENT_HD := 3.0
const VENT_H := 5.0
const GLOW_REACH := 4.0       ## the letters' painted falloff on the attic: reach (m) ...
const GLOW_K := 0.32          ## ... and strength at the letters' edge
const ATTIC_BACK_DARK := 0.18 ## the unlettered attic faces (east, north): pier stone this far to DEEP
## THE UNLETTERED ATTIC FACES (gate fix): east and north each carry ONE calm framed panel (a proud
## stone frame round a darker field); the EAST one holds two tall lit slits, the building's warm
## mark from the east (the sky view down the main canyon), its falloff painted on the field.
const PANEL_INSET := 5.0      ## the frame's outer edge this far in from the attic's corners ...
const PANEL_FRAME := 1.6      ## ... the frame band's width ...
const PANEL_PROUD := 0.7      ## ... and how far it stands proud of the attic face
const PANEL_Y0 := 2.5         ## the frame's foot above the skirt's top, its head below the eaves
const PANEL_Y1 := 2.5
const FIELD_DARK := 0.4       ## the field: the attic's back stone this far toward DEEP
const ATTIC_SLIT_D := [-8.0, 8.0]   ## the east slits' centres (d) ...
const ATTIC_SLIT_HW := 1.6    ## ... half width ...
const ATTIC_SLIT_PAD := 1.6   ## ... and their margin inside the field (top and bottom)
const SLIT_GLOW_REACH := 3.0  ## the slits' painted falloff on the field
const SLIT_GLOW_K := 0.55


func build(p_b) -> void:
	_setup(p_b)
	cuts = [Plan.block_y1(), Plan.rim_y0(), Plan.rim_y1(), Plan.skirt_y1(), Plan.attic_y1()]
	_lid()
	_roof()
	_letters()
	_attic_panels()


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
	# fix round: the attic ends in a LOW PARAPET (the roof sits behind it), so the top reads as a
	# heavy block on the rim, not as a pitched hat
	var py0 := Plan.attic_y1()
	var py1 := py0 + Plan.PARAPET_H
	var t := ROOF_IN
	var psh := _sh("attic_col")
	box(-ax, ax, py0, py1, ad - t, ad, psh, true, false)
	box(-ax, ax, py0, py1, -ad, -ad + t, psh, true, false)
	box(-ax, -ax + t, py0, py1, -ad + t, ad - t, psh, true, false)
	box(ax - t, ax, py0, py1, -ad + t, ad - t, psh, true, false)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_edge_post(sx * ax, sd * ad, sx, sd, Plan.skirt_y1(), py1, EDGE_MIX)


## The attic: pier stone. Only the LETTERED face (south, pass 5: the west BOURSE went) leans toward
## the haze teal (it stands against the sky as the name's ground); the unlettered east, west and north
## faces stay a darker stone, so they read as stone with a framed panel, not as a blank sign.
func attic_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if n.z > 0.5:
		return pier_col(p, n).lerp(Plan.TEAL, 0.12)
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.DEEP, ATTIC_BACK_DARK)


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
	var ax := Plan.ATTIC_HX - ROOF_IN
	var ad := Plan.ATTIC_HD - ROOF_IN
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
	# the letters' warm falloff on the attic stone: an opaque skin 6 cm in front of the face,
	# subdivided and shaded with an area source on the letter line (vertex colours, so the
	# open world fogs it like the stone round it)
	var w := Letters.width(Plan.NAME, h) * 0.5
	var y0 := Plan.skirt_y1()
	var y1 := Plan.attic_y1()
	for face in [[Vector3(0, 0, ad + 0.06), Vector3(1, 0, 0), Vector3(0, 0, 1), ax]]:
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
# the unlettered attic faces: one framed panel each, two lit slits on the east one

func _attic_panels() -> void:
	var ax := Plan.ATTIC_HX
	var ad := Plan.ATTIC_HD
	var fy0 := Plan.skirt_y1() + PANEL_Y0
	var fy1 := Plan.attic_y1() - PANEL_Y1
	var fw := PANEL_FRAME
	var fo := PANEL_PROUD
	# [face, outer half length of the frame along the face]
	# pass 5: the west face lost its large BOURSE (one large name only, on the south) and takes a calm
	# framed panel like the east one, without letters and without slits
	for face in [["east", ad - PANEL_INSET], ["north", ax - PANEL_INSET], ["west", ad - PANEL_INSET]]:
		var nm: String = face[0]
		var hl: float = face[1]
		var east: String = nm
		var slits: Array = []
		if east == "east":
			for dc: float in ATTIC_SLIT_D:
				slits.append([dc, fy0 + fw + ATTIC_SLIT_PAD, fy1 - fw - ATTIC_SLIT_PAD])
		var fsh := Callable(self, "attic_frame_col")
		# the frame: two posts and a head and a sill, proud of the face
		_face_box(east, -hl, -hl + fw, fy0, fy1, 0.0, fo, fsh)
		_face_box(east, hl - fw, hl, fy0, fy1, 0.0, fo, fsh)
		_face_box(east, -hl + fw, hl - fw, fy0, fy0 + fw, 0.0, fo, fsh)
		_face_box(east, -hl + fw, hl - fw, fy1 - fw, fy1, 0.0, fo, fsh)
		# the field: an opaque skin 6 cm off the face, cut fine so the slits' falloff shows
		var gsh := Callable(self, "field_col").bind(east, slits)
		var u0 := -hl + fw
		var u1 := hl - fw
		var v0 := fy0 + fw
		var v1 := fy1 - fw
		var nu := 28 if east == "east" else 8
		var nv := 8 if east == "east" else 2
		for i in nu:
			for k in nv:
				var ua := lerpf(u0, u1, float(i) / nu)
				var ub := lerpf(u0, u1, float(i + 1) / nu)
				var va := lerpf(v0, v1, float(k) / nv)
				var vb := lerpf(v0, v1, float(k + 1) / nv)
				_face_quad(east, ua, ub, va, vb, 0.06, gsh)
		# the slits: lit glass with a few bars, in front of the field
		for s: Array in slits:
			var dc: float = s[0]
			var sy0: float = s[1]
			var sy1: float = s[2]
			var bl := Vector3(ax + 0.14, sy0, -(dc - ATTIC_SLIT_HW))
			var br := Vector3(ax + 0.14, sy0, -(dc + ATTIC_SLIT_HW))
			b.view_origin = bl + Vector3(1000.0, 0, 0)
			b.window(bl, br, br + Vector3(0, sy1 - sy0, 0), bl + Vector3(0, sy1 - sy0, 0), {
				"color": Plan.LIT, "cols": 1, "rows": 3, "bar": 0.012, "intensity": 0.95,
				"bottom_boost": 0.3, "top_dim": 0.15, "mullion": 0.25, "fog": 0.0})


## A box proud of the east (x = +ATTIC_HX), west (x = -ATTIC_HX) or north (d = +ATTIC_HD) attic face:
## u along the face (d on the east / west faces, x on the north face), o0 .. o1 out from the face.
func _face_box(east: String, u0: float, u1: float, y0: float, y1: float, o0: float, o1: float, sh) -> void:
	if east == "east":
		box(Plan.ATTIC_HX + o0 - 0.3, Plan.ATTIC_HX + o1, y0, y1, u0, u1, sh)
	elif east == "west":
		box(-Plan.ATTIC_HX - o1, -Plan.ATTIC_HX - o0 + 0.3, y0, y1, u0, u1, sh)
	else:
		box(u0, u1, y0, y1, Plan.ATTIC_HD + o0 - 0.3, Plan.ATTIC_HD + o1, sh)


## A flat quad o metres off the east, west or north attic face, facing out.
func _face_quad(east: String, u0: float, u1: float, y0: float, y1: float, o: float, sh) -> void:
	if east == "east":
		var x := Plan.ATTIC_HX + o
		b.quad(Vector3(x, y0, -u0), Vector3(x, y0, -u1), Vector3(x, y1, -u1), Vector3(x, y1, -u0), sh, Vector3(1, 0, 0))
	elif east == "west":
		var xw := -Plan.ATTIC_HX - o
		b.quad(Vector3(xw, y0, -u1), Vector3(xw, y0, -u0), Vector3(xw, y1, -u0), Vector3(xw, y1, -u1), sh, Vector3(-1, 0, 0))
	else:
		var d := Plan.ATTIC_HD + o
		b.quad(Vector3(u1, y0, -d), Vector3(u0, y0, -d), Vector3(u0, y1, -d), Vector3(u1, y1, -d), sh, Vector3(0, 0, -1))


func attic_frame_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return attic_col(p, n).lerp(Plan.EDGE, 0.22)


## The panel's darker field with the slits' warm falloff (in the face's plane, as glow_col).
func field_col(p: Vector3, n: Vector3, east: String, slits: Array) -> Color:
	var base := attic_col(p, n).lerp(Plan.DEEP, FIELD_DARK)
	var u := -p.z if east != "north" else p.x
	var k := 0.0
	for s: Array in slits:
		var du := maxf(absf(u - float(s[0])) - ATTIC_SLIT_HW, 0.0)
		var dv := maxf(maxf(float(s[1]) - p.y, p.y - float(s[2])), 0.0)
		var d := sqrt(du * du + dv * dv)
		var r := SLIT_GLOW_REACH
		var att := 1.0 / (1.0 + (d / r) * (d / r))
		k += SLIT_GLOW_K * att * att * (1.0 - smoothstep(2.5 * r, 4.5 * r, d))
	return Light.add(base, k)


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
