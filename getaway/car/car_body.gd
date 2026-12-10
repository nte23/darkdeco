extends RefCounted
## HERO CAR: THE BODY (owner: car; getaway/DESIGN.md sections 4, 7; notes: getaway/notes/car.md).
## Round 2, after the art review of car_01..03: the judge's pick (B, the teardrop coupe) turned
## into a car of the 1930s, a teardrop ROADSTER (Figoni / Talbot-Lago): the three masses of a car
## (a long narrow hood with the grille in the middle of its nose, the cockpit with an upright
## framed windscreen and the hood folded behind the seats, a short rounded tail), and teardrop
## fenders that are separate shapes but JOINED to the body (no floor seen between them): the
## front ones carry the head lamps either side of the grille and sweep down and back into the
## door; the rear ones end in upright amber tail lenses. From behind: one centre hull and two
## rear fenders. Tones are a smooth ramp by the height on each cross-section (belly, flank,
## shoulder, top), never by a light direction; form comes from a few drawn cool sweeps; ONE thin
## warm chrome spear per side (A's line: high on the front fender, dipping into the door, rising
## over the rear fender).
##
## MODEL SPACE = the speeder assembly's (d.car_mount / vehicle.assembly): origin on the floor
## line, nose at -X, +Y up, +Z = the car's LEFT; BODY_PIVOT (0.3428, 0.93, 0). Everything solid
## stays inside the route's hull box (getaway/path.gd HX 1.30, HY0 -0.93, HY1 0.67, HZ 3.35
## around the pivot: x -3.007..3.693, y 0..1.60, |z| <= 1.30), except the skids at rest on the
## plinth (they fold up into the belly as the car lifts: car_state.gd).
##
## build(world, parent, fogw) -> Node3D "HeroCar". The light lives in named nodes the states
## drive (car_state.gd). This file draws; it keeps no state.

const Glow = preload("res://getaway/car/car_glow.gd")

# ---- tones (sRGB). Body sampled from the cars of tower/reference/concept_exterior.png
# (#101617..#121a1c) and concept_service_dock.png (#132326..#17282b); highlights from the dock
# car's sweep (#30484e..#395157).
const DEEP := Color("#0a1013")         ## belly: every face that looks down
const FLANK_LO := Color("#0c1316")     ## flank at the sill
const FLANK_HI := Color("#132126")     ## flank under the shoulder
const SHOULDER := Color("#1a2b31")     ## the shoulder (one cool step)
const TOP := Color("#16272c")          ## faces that look up
const POD_LO := Color("#0d1518")
const POD_HI := Color("#16272c")
const POD_SHOULDER := Color("#1e3238")
const FABRIC := Color("#0d1417")       ## the folded hood
const FABRIC_TOP := Color("#16242a")
const WELL := Color("#090e11")         ## the open cockpit, the door cuts
const SWEEP := Color("#344d53")        ## the drawn highlight sweeps
const SEAM := Color("#24393f")
const FRAME := Color("#22343a")        ## windscreen frame, wheel
const GLASS := Color("#4f6c76")        ## the windscreen's additive tint
const GRILLE_BACK := Color("#0b1114")
const GRILLE_BAR := Color("#3b555c")
const GRILLE_RIM := Color("#4b666e")   ## cool: the grille's rim is no chrome
const GRILLE_FLAT := Color("#1b2c32")  ## round 3: the grille is ONE flat tone with three dark bars
const PLATE := Color("#2e464c")        ## the skid plates: a lighter rim line under each fender
const KEEL := Color("#24393f")         ## the keel down the belly's centre
const BLADE := Color("#2c4349")        ## the rear bumper blade (cool steel; the warm line is the spear)
const LIFT_RIM := Color("#2a4046")     ## the lift pods' equator (draws their outline from below)
const TAIL_DEEP := Color("#b0663a")    ## the tail lamps' halo: deeper than the head lamps
const CHROME := Color("#8b6a45")       ## warm chrome: the ONE warm line; never lit, never white
const SKID := Color("#0e161a")
const LENS_OFF := Color("#1a2529")     ## a dark lens
const BEZEL := Color("#2e3a3c")        ## its faint rim (cool)
const TAIL_OFF := Color("#201a16")     ## a dark amber tail lens
const SCRATCH := Color("#4a6168")      ## damage: short slate scratches
const DENT := Color("#10181d")         ## damage: the dented panel
# light
const LENS_CORE := Color("#ffecb6")
const LENS_RIM := Color("#dd933e")
const LAMP_GLOW := Color("#f6c27a")
const LAMP_HOT := Color("#ffd08a")     ## the hot core (over-exposed amber, never white)
const BEAM_NEAR := Color("#d7a56b")
const BEAM_FAR := Color("#636a66")
const TAIL := Color("#d08e4d")
const LIFT := Color("#d08e4d")
const LIFT_HOT := Color("#f2a04e")

const SEG := 48           ## ring segments of a loft (smooth from behind: no facet steps)
const EX := 3.0           ## superellipse exponent of the hull's sections

## hull keys: x, y_bottom, y_top, half width. The first ring is the flat prow the grille sits
## on; a long narrow hood rises to the cowl (x 0.32), the top dips into the open cockpit
## (0.62..1.62), rises to the rear deck and rounds off in a short tail.
const HULL := [
	[-2.985, 0.42, 0.86, 0.17], [-2.95, 0.38, 0.89, 0.27], [-2.82, 0.36, 0.92, 0.35],
	[-2.40, 0.35, 0.95, 0.41], [-1.60, 0.34, 0.99, 0.47], [-0.60, 0.33, 1.04, 0.56],
	[0.10, 0.33, 1.07, 0.64], [0.40, 0.33, 1.06, 0.69], [0.66, 0.33, 0.95, 0.73],
	[1.00, 0.33, 0.92, 0.74], [1.55, 0.34, 0.94, 0.74], [1.95, 0.35, 0.99, 0.72],
	[2.50, 0.37, 0.98, 0.66], [2.95, 0.40, 0.93, 0.58], [3.22, 0.45, 0.86, 0.46],
	[3.36, 0.50, 0.79, 0.32], [3.43, 0.55, 0.73, 0.17], [3.455, 0.59, 0.69, 0.04]]
## the apron under the grille that joins the two front fenders (x, y_bottom, y_top, half width)
const APRON := [
	[-2.90, 0.44, 0.58, 0.50], [-2.84, 0.40, 0.62, 0.62], [-2.60, 0.38, 0.62, 0.66],
	[-2.20, 0.37, 0.58, 0.62], [-1.80, 0.37, 0.50, 0.48], [-1.50, 0.38, 0.44, 0.30]]
## the hood folded behind the seats: one low roll across the cockpit (x, y_bottom, y_top, half w)
const FOLD := [
	[1.58, 0.86, 0.92, 0.46], [1.63, 0.85, 1.05, 0.62], [1.74, 0.85, 1.12, 0.66],
	[1.92, 0.86, 1.12, 0.66], [2.08, 0.88, 1.06, 0.60], [2.18, 0.92, 0.99, 0.46]]
## fenders: x, y_centre, half height, half width, z of the axis (the LEFT one; mirrored)
const POD_F := [
	[-2.905, 0.80, 0.115, 0.115, 0.60], [-2.86, 0.80, 0.17, 0.165, 0.60], [-2.68, 0.80, 0.25, 0.235, 0.61],
	[-2.30, 0.78, 0.29, 0.27, 0.62], [-1.80, 0.74, 0.30, 0.28, 0.63], [-1.25, 0.67, 0.27, 0.26, 0.64],
	[-0.65, 0.59, 0.21, 0.21, 0.65], [-0.05, 0.53, 0.14, 0.15, 0.66], [0.45, 0.49, 0.07, 0.08, 0.67],
	[0.72, 0.47, 0.015, 0.02, 0.67]]
const POD_R := [
	[0.88, 0.52, 0.015, 0.02, 0.64], [1.15, 0.57, 0.15, 0.13, 0.64], [1.55, 0.64, 0.25, 0.23, 0.64],
	[2.10, 0.69, 0.29, 0.27, 0.64], [2.65, 0.71, 0.26, 0.24, 0.64], [3.02, 0.72, 0.20, 0.17, 0.63],
	[3.20, 0.73, 0.13, 0.105, 0.62], [3.24, 0.73, 0.115, 0.09, 0.62]]

## lamps: the head lamp lens on the front fender's flat nose; the tail lens on the rear
## fender's flat end (an upright oval)
const LAMP := Vector3(-2.905, 0.80, 0.60)
const LENS_R := 0.076
const TAIL_P := Vector3(3.24, 0.73, 0.62)
const TAIL_R := 0.032
const TAIL_SY := 2.1      ## the tail lens is that much taller than wide
## lift pads under the fenders (x, z of the fender)
const PADS := [[-1.75, 0.63], [2.05, 0.64]]
## round 3: the lift pods (what carries it in the air): one flat closed pod under each fender,
## half length, half height, half width; it hangs POD_DROP below the fender's duct
const POD_HL := 0.48
const POD_HH := 0.075
const POD_HW := 0.17
const POD_DROP := 0.05

## hard points for the cast (speeder/driver.gd, scaled by the speeder's 0.8): the rig, the grips
const DRV_POS := Vector3(1.17, 0.368, 0.44)
const GRIPS := [Vector3(0.784, 1.216, 0.216), Vector3(0.784, 1.216, 0.664)]
const WHEEL_C := Vector3(0.784, 1.216, 0.44)
## the cockpit opening (an ellipse on the hull's top): centre x, half length, half width
const WELL_C := 1.12
const WELL_RX := 0.50
const WELL_RZ := 0.62

## names of the light nodes (car_state.gd drives them): per side "L" (+Z) / "R" (-Z)
const LIGHTS := ["lens_core", "lens_rim", "halo_core", "halo_soft", "flare", "beam", "tail_core", "tail_halo", "tail_soft"]


static func build(world, parent: Node3D, fogw := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "HeroCar"
	parent.add_child(root)

	var b = _builder(world, _node(root, "Body"), "car_body", fogw)
	_body(b)
	b.commit()

	var bc = _builder(world, _node(root, "Chrome"), "car_chrome", fogw)
	_chrome(bc)
	bc.commit()

	var sk := _node(root, "Skids")
	sk.position = Vector3(0.0, 0.34, 0.0)
	var bs = _builder(world, sk, "car_skids", fogw)
	_skids(bs)
	bs.commit()

	for id in ["T1", "T2", "T3", "T4"]:
		var n := _node(root, "Scratch_" + id)
		n.visible = false
		var bd = _builder(world, n, "car_scratch_" + id, fogw)
		_scratches(bd, id)
		bd.commit()

	_glass(root)
	_lights(root)
	return root


static func _node(parent: Node3D, nm: String) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	parent.add_child(n)
	return n


static func _builder(world, node: Node3D, nm: String, fogw: float):
	var b = world.new_builder(node, nm)
	b.fog = fogw
	b.light = 0.0
	b.view_origin = Vector3(-20.0, 4.0, 12.0)
	return b


# ---------------------------------------------------------------------------------------------
# the solids: hull, apron, folded hood, two front and two rear fenders (7 closed lofts, 5 shapes)

static func _body(b) -> void:
	_loft(b, HULL, "hull", 80)
	_loft(b, APRON, "apron", 16)
	_loft(b, FOLD, "fold", 18)
	for s: float in [-1.0, 1.0]:
		_loft(b, POD_F, "pod", 44, s)
		_loft(b, POD_R, "pod", 36, s)
	_well(b)
	_grille(b)
	_wheel(b)
	_frame(b)
	_seam(b, -2.93, 0.30)
	_seam(b, 2.22, 3.44, SWEEP, 0.03)
	_fold_lines(b)
	_keel(b)
	_bumper(b)
	for s: float in [-1.0, 1.0]:
		for pi in 2:
			_loft(b, lift_keys(pi, s), "lift", 14, s)
		_pod_band(b, POD_F, s, -2.70, 0.35, -34.0, 7.0, PLATE)
		_pod_band(b, POD_R, s, 1.05, 3.18, -34.0, 7.0, PLATE)
		_pod_sweep(b, POD_F, s, -2.75, 0.20, 36.0)
		_pod_sweep(b, POD_R, s, 1.15, 3.12, 36.0)
		_door_cut(b, 0.60, s)
		_door_cut(b, 1.64, s)
		_duct(b, PADS[0][0], POD_F, s)
		_duct(b, PADS[1][0], POD_R, s)
		_lens(b, Vector3(LAMP.x, LAMP.y, s * LAMP.z), Vector3.LEFT, LENS_R, 1.0, LENS_OFF, BEZEL)
		_lens(b, Vector3(TAIL_P.x, TAIL_P.y, s * TAIL_P.z), Vector3.RIGHT, TAIL_R, TAIL_SY, TAIL_OFF, TAIL_OFF)


## the colour at height v (-1 bottom .. 1 top) on a section of a part: one smooth ramp
static func ramp(part: String, v: float) -> Color:
	var st: Array
	match part:
		"hull":
			st = [[-1.0, DEEP], [-0.55, DEEP], [-0.2, FLANK_LO], [0.45, FLANK_HI], [0.78, SHOULDER], [1.0, TOP]]
		"pod":
			st = [[-1.0, DEEP], [-0.5, DEEP], [-0.15, POD_LO], [0.5, POD_HI], [0.82, POD_SHOULDER], [1.0, POD_HI]]
		"fold":
			st = [[-1.0, DEEP], [-0.2, FABRIC], [0.7, FABRIC_TOP], [1.0, FABRIC_TOP]]
		"lift":
			st = [[-1.0, DEEP], [-0.45, POD_LO], [0.0, LIFT_RIM], [0.45, POD_LO], [1.0, DEEP]]
		_:
			st = [[-1.0, DEEP], [0.2, DEEP], [1.0, FLANK_LO]]
	if v <= float(st[0][0]):
		return st[0][1]
	for i in st.size() - 1:
		var v1: float = st[i + 1][0]
		if v <= v1:
			var v0: float = st[i][0]
			var u := (v - v0) / maxf(v1 - v0, 1e-6)
			u = u * u * (3.0 - 2.0 * u)
			return (st[i][1] as Color).lerp(st[i + 1][1], u)
	return st[st.size() - 1][1]


## centre y, half height, half width, centre z of a key row
static func _sec(part: String, k: Array, side: float) -> Array:
	if part == "pod" or part == "lift":
		return [float(k[1]), float(k[2]), float(k[3]), side * float(k[4])]
	return [0.5 * (float(k[1]) + float(k[2])), 0.5 * (float(k[2]) - float(k[1])), float(k[3]), 0.0]


## A closed loft of superellipse sections along X. Colour per vertex by its height on the
## section (interpolated between the two rings of a quad, so the ramp runs smoothly over the
## whole solid and no facet or band triangle shows at the tapering ends).
static func _loft(b, keys: Array, part: String, n: int, side := 1.0) -> void:
	var ex := 2.0 if part == "pod" or part == "lift" else EX
	var rows := _sample(keys, n)
	var rings: Array = []
	var secs: Array = []
	for k in rows:
		var sc := _sec(part, k, side)
		var ring := PackedVector3Array()
		for i in SEG:
			var a := TAU * float(i) / SEG
			var c := cos(a)
			var s := sin(a)
			var y: float = sc[0] + sc[1] * signf(s) * pow(absf(s), 2.0 / ex)
			var z: float = sc[3] + sc[2] * signf(c) * pow(absf(c), 2.0 / ex)
			ring.append(Vector3(k[0], y, z))
		rings.append(ring)
		secs.append(sc)
	# the caps (flat: the prow the grille sits on, the fender noses and ends the lenses sit on)
	for e in [0, rings.size() - 1]:
		var sc0: Array = secs[e]
		var capf := func(p: Vector3, _n: Vector3) -> Color: return ramp(part, (p.y - float(sc0[0])) / maxf(float(sc0[1]), 1e-4))
		b.poly(rings[e], capf, Vector3.LEFT if e == 0 else Vector3.RIGHT)
	for r in rings.size() - 1:
		var r0: PackedVector3Array = rings[r]
		var r1: PackedVector3Array = rings[r + 1]
		var x0: float = r0[0].x
		var x1: float = r1[0].x
		var ya: float = secs[r][0]
		var ha: float = secs[r][1]
		var yb: float = secs[r + 1][0]
		var hb: float = secs[r + 1][1]
		var tone := func(p: Vector3, _n: Vector3) -> Color:
			var u := clampf((p.x - x0) / maxf(x1 - x0, 1e-6), 0.0, 1.0)
			return ramp(part, (p.y - lerpf(ya, yb, u)) / maxf(lerpf(ha, hb, u), 1e-4))
		var mid := Vector3(0.5 * (x0 + x1), 0.5 * (ya + yb), 0.5 * (float(secs[r][3]) + float(secs[r + 1][3])))
		for i in SEG:
			var j := (i + 1) % SEG
			var nn: Vector3 = (r1[i] - r0[i]).cross(r0[j] - r0[i])
			if nn.length_squared() < 1e-12:
				nn = (r1[j] - r0[j]).cross(r1[i] - r1[j])
			nn = nn.normalized()
			var cen := (r0[i] + r1[i] + r1[j] + r0[j]) * 0.25
			var radial := cen - mid
			radial.x = 0.0
			if nn.dot(radial) < 0.0:
				nn = -nn
			b.quad(r0[i], r1[i], r1[j], r0[j], tone, nn)


## Catmull-Rom resampling of keyed sections (by key index), n samples; x linear between keys.
static func _sample(keys: Array, n: int) -> Array:
	var out: Array = []
	var m := keys.size()
	for i in n:
		var t := float(i) / float(n - 1) * float(m - 1)
		var k := mini(int(floor(t)), m - 2)
		var u := t - float(k)
		var p0: Array = keys[maxi(k - 1, 0)]
		var p1: Array = keys[k]
		var p2: Array = keys[k + 1]
		var p3: Array = keys[mini(k + 2, m - 1)]
		var row: Array = []
		for c in p1.size():
			var a0: float = p0[c]
			var a1: float = p1[c]
			var a2: float = p2[c]
			var a3: float = p3[c]
			row.append(0.5 * ((2.0 * a1) + (-a0 + a2) * u
				+ (2.0 * a0 - 5.0 * a1 + 4.0 * a2 - a3) * u * u
				+ (-a0 + 3.0 * a1 - 3.0 * a2 + a3) * u * u * u))
		row[0] = lerpf(p1[0], p2[0], u)
		out.append(row)
	return out


static var _cache: Dictionary = {}


## The section of keys at x (linear between dense Catmull-Rom samples).
static func at(keys: Array, x: float) -> Array:
	var id := keys.hash()
	if not _cache.has(id):
		_cache[id] = _sample(keys, 120)
	var s: Array = _cache[id]
	if x <= float(s[0][0]):
		return s[0]
	for i in s.size() - 1:
		if x <= float(s[i + 1][0]):
			var u: float = (x - float(s[i][0])) / maxf(float(s[i + 1][0]) - float(s[i][0]), 1e-6)
			var row: Array = []
			for c in s[i].size():
				row.append(lerpf(float(s[i][c]), float(s[i + 1][c]), u))
			return row
	return s[s.size() - 1]


## the hull's top surface height at (x, z) (the superellipse), or its bottom if below = true
static func hull_y(x: float, z: float, below := false) -> float:
	var k := at(HULL, x)
	var yc: float = 0.5 * (float(k[1]) + float(k[2]))
	var hh: float = 0.5 * (float(k[2]) - float(k[1]))
	var w: float = clampf(absf(z) / maxf(float(k[3]), 1e-4), 0.0, 1.0)
	var e := pow(maxf(0.0, 1.0 - pow(w, EX)), 1.0 / EX)
	return yc - hh * e if below else yc + hh * e


## the hull's half width at (x, y)
static func hull_half(x: float, y: float) -> float:
	var k := at(HULL, x)
	var yc: float = 0.5 * (float(k[1]) + float(k[2]))
	var hh: float = 0.5 * (float(k[2]) - float(k[1]))
	var v := clampf(absf(y - yc) / maxf(hh, 1e-4), 0.0, 1.0)
	return float(k[3]) * pow(maxf(0.0, 1.0 - pow(v, EX)), 1.0 / EX)


## the outer z of a fender's surface at (x, y) (left side), or 0 where the fender is not
static func pod_z(keys: Array, x: float, y: float) -> float:
	if x < float(keys[0][0]) or x > float(keys[keys.size() - 1][0]):
		return 0.0
	var k := at(keys, x)
	var v: float = (y - float(k[1])) / maxf(float(k[2]), 1e-4)
	if absf(v) >= 1.0:
		return 0.0
	return float(k[4]) + float(k[3]) * sqrt(1.0 - v * v)


## the outermost surface of the body's left side at (x, y): hull or fenders
static func side_z(x: float, y: float) -> float:
	return maxf(hull_half(x, y), maxf(pod_z(POD_F, x, y), pod_z(POD_R, x, y)))


## a point on a fender's surface: angle 0 = straight out to the side, 90 = straight up
static func _pod_pt(keys: Array, x: float, side: float, a: float, grow: float) -> Vector3:
	var k := at(keys, x)
	return Vector3(x, float(k[1]) + float(k[2]) * grow * sin(a), side * (float(k[4]) + float(k[3]) * grow * cos(a)))


# ---------------------------------------------------------------------------------------------
# details on the solids

## the open cockpit: a dark well laid on the hull's top round the seats (both)
static func _well(b) -> void:
	var nr := 4
	var na := 32
	for j in nr:
		for i in na:
			var pts := PackedVector3Array()
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(q[0]) / na
				var r := float(q[1]) / nr
				var ex := cos(a)
				var ez := sin(a)
				var x := WELL_C + WELL_RX * r * signf(ex) * pow(absf(ex), 0.6)
				var z := WELL_RZ * r * signf(ez) * pow(absf(ez), 0.6)
				pts.append(Vector3(x, hull_y(x, z) + 0.006, z))
			b.quad(pts[0], pts[1], pts[2], pts[3], WELL, Vector3.UP)


## the face: a narrow upright grille in the middle of the hood's nose (about 1.6 : 1), dark, with
## five slim bars and a cool rim; the head lamps sit either side of it in the fender noses
static func _grille(b) -> void:
	var x := -2.989
	var sh := _shield(x)
	var pts := PackedVector3Array()
	for p in sh:
		pts.append(p)
	# round 3: ONE flat tone for the grille and three thin dark bars (no rim, no lit bars: close
	# up the five light bars and the cool rim read as a model)
	b.poly(pts, GRILLE_FLAT, Vector3.LEFT)
	for i in 3:
		var z := lerpf(-0.05, 0.05, float(i) / 2.0)
		var top := 0.785 - 0.05 * pow(absf(z) / 0.09, 2.0)
		b.box(Vector3(x - 0.004, 0.49, z - 0.006), Vector3(x - 0.001, top, z + 0.006), GRILLE_BACK)


## the grille's outline in the prow's plane: an upright shield, round on top
static func _shield(x: float) -> Array:
	var out: Array = []
	var hw := 0.10
	out.append(Vector3(x, 0.46, -hw * 0.75))
	out.append(Vector3(x, 0.46, hw * 0.75))
	for i in 9:
		var a := PI * float(i) / 8.0
		out.append(Vector3(x, 0.74 + 0.07 * sin(a), hw * cos(a)))
	return out


## the wheel: a thin dark rim through the driver's two grips, tilted toward him, and its column
static func _wheel(b) -> void:
	var r := 0.224
	var tilt := deg_to_rad(28.0)
	var up := Vector3(-sin(tilt), cos(tilt), 0.0)
	var side := Vector3(0, 0, 1)
	var n := 16
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		b.beam(WHEEL_C + side * (r * cos(a0)) + up * (r * sin(a0)), WHEEL_C + side * (r * cos(a1)) + up * (r * sin(a1)), 0.028, 0.028, FRAME)
	b.beam(WHEEL_C - Vector3(0.02, 0.0, 0.0), Vector3(0.52, 1.02, 0.44), 0.035, 0.035, FRAME)


## a highlight sweep on a fender's upper outer quarter, tapering to both ends (a drawn line)
static func _pod_sweep(b, keys: Array, side: float, x0: float, x1: float, a_deg: float) -> void:
	var n := 30
	for i in n:
		var xa := lerpf(x0, x1, float(i) / n)
		var xb := lerpf(x0, x1, float(i + 1) / n)
		var wa := sin(PI * float(i) / n)
		var wb := sin(PI * float(i + 1) / n)
		var a0 := deg_to_rad(a_deg)
		var p0 := _pod_pt(keys, xa, side, a0, 1.012)
		var p1 := _pod_pt(keys, xb, side, a0, 1.012)
		var p2 := _pod_pt(keys, xb, side, deg_to_rad(a_deg + 22.0 * wb), 1.012)
		var p3 := _pod_pt(keys, xa, side, deg_to_rad(a_deg + 22.0 * wa), 1.012)
		var k := at(keys, xa)
		var nn := (p0 - Vector3(xa, float(k[1]), side * float(k[4]))).normalized()
		b.quad(p0, p1, p2, p3, SWEEP, nn)


## the raised seam down the hull's centre line (a thin bar), x0..x1
static func _seam(b, x0: float, x1: float, col := SEAM, w := 0.022) -> void:
	var n := 28
	var prev := Vector3.ZERO
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		var p := Vector3(x, hull_y(x, 0.0) + 0.01, 0.0)
		if i > 0:
			b.beam(prev, p, w, 0.018, col)
		prev = p


## round 3: the keel, a thin fin down the belly's centre (a lighter line that splits the belly
## into hull and fenders when the car is seen from below)
static func _keel(b) -> void:
	var n := 24
	var prev := Vector3.ZERO
	for i in n + 1:
		var x := lerpf(-2.55, 3.15, float(i) / n)
		var p := Vector3(x, hull_y(x, 0.0, true) - 0.012, 0.0)
		if i > 0:
			b.beam(prev, p, 0.045, 0.05, KEEL)
		prev = p


## round 3: the rear bumper blade, one slim cool blade wrapped round the tail at the rear
## fenders' foot (what a 1930s roadster shows from behind)
static func _bumper(b) -> void:
	var n := 20
	var prev := Vector3.ZERO
	for i in n + 1:
		var z := lerpf(-0.70, 0.70, float(i) / n)
		var p := Vector3(3.49 - 0.24 * pow(absf(z) / 0.70, 2.0), 0.615, z)
		if i > 0:
			b.beam(prev, p, 0.026, 0.036, BLADE)
		prev = p


## the lift pod under a fender (pi 0 front, 1 rear): keys in the fenders' format, left side
static func lift_keys(pi: int, _side := 1.0) -> Array:
	var keys: Array = POD_F if pi == 0 else POD_R
	var x: float = PADS[pi][0]
	var z: float = float(at(keys, x)[4])
	var yc: float = duct_y(keys, x) - POD_DROP
	var out: Array = []
	for r in [[-1.0, 0.16, 0.18], [-0.83, 0.66, 0.65], [-0.45, 1.0, 0.97], [0.38, 1.0, 1.0], [0.79, 0.72, 0.70], [1.0, 0.16, 0.18]]:
		out.append([x + POD_HL * float(r[0]), yc, POD_HH * float(r[1]), POD_HW * float(r[2]), z])
	return out


## the lift pod's bottom (y) under a fender
static func lift_bottom(pi: int) -> float:
	var keys: Array = POD_F if pi == 0 else POD_R
	return duct_y(keys, float(PADS[pi][0])) - POD_DROP - POD_HH


## a narrow band of even width laid on a fender at angle a_deg (0 out, -90 down), w_deg wide,
## its ends tapered (the skid plates: a lighter rim line that draws the fender's lower outline)
static func _pod_band(b, keys: Array, side: float, x0: float, x1: float, a_deg: float, w_deg: float, col: Color) -> void:
	var n := 28
	for i in n:
		var xa := lerpf(x0, x1, float(i) / n)
		var xb := lerpf(x0, x1, float(i + 1) / n)
		var wa := minf(1.0, sin(PI * float(i) / n) * 3.0)
		var wb := minf(1.0, sin(PI * float(i + 1) / n) * 3.0)
		var p0 := _pod_pt(keys, xa, side, deg_to_rad(a_deg), 1.012)
		var p1 := _pod_pt(keys, xb, side, deg_to_rad(a_deg), 1.012)
		var p2 := _pod_pt(keys, xb, side, deg_to_rad(a_deg + w_deg * wb), 1.012)
		var p3 := _pod_pt(keys, xa, side, deg_to_rad(a_deg + w_deg * wa), 1.012)
		var k := at(keys, xa)
		var nn := (p0 - Vector3(xa, float(k[1]), side * float(k[4]))).normalized()
		b.quad(p0, p1, p2, p3, col, nn)


## the door's cut: a thin dark line down the hull's flank from the cockpit's rim to the sill
static func _door_cut(b, x: float, side: float) -> void:
	var prev := Vector3.ZERO
	var y0 := hull_y(x, WELL_RZ) - 0.02
	for i in 9:
		var y := lerpf(y0, 0.46, float(i) / 8.0)
		var xx := x + 0.05 * float(i) / 8.0
		var p := Vector3(xx, y, side * (side_z(xx, y) + 0.006))
		if i > 0:
			b.beam(prev, p, 0.012, 0.012, WELL)
		prev = p


## two drawn folds across the folded hood
static func _fold_lines(b) -> void:
	for x: float in [1.78, 1.97]:
		var k := at(FOLD, x)
		var yc: float = 0.5 * (float(k[1]) + float(k[2]))
		var hh: float = 0.5 * (float(k[2]) - float(k[1]))
		var hw: float = float(k[3])
		var prev := Vector3.ZERO
		for i in 17:
			var a := PI * (0.12 + 0.76 * float(i) / 16.0)
			var c := cos(a)
			var s := sin(a)
			var p := Vector3(x, yc + hh * 1.01 * pow(s, 2.0 / EX), hw * 1.01 * signf(c) * pow(absf(c), 2.0 / EX))
			if i > 0:
				b.beam(prev, p, 0.012, 0.012, DEEP)
			prev = p


## the dark flat underside disc of a fender (the lift duct), a hair below it
static func _duct(b, x: float, keys: Array, side: float) -> void:
	var k := at(keys, x)
	var y: float = duct_y(keys, x)
	var pts := PackedVector3Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(Vector3(x + 0.34 * cos(a), y, side * float(k[4]) + float(k[3]) * 0.6 * sin(a)))
	b.poly(pts, DEEP, Vector3.DOWN)


static func duct_y(keys: Array, x: float) -> float:
	var k := at(keys, x)
	return float(k[1]) - float(k[2]) * 0.82


## a flat lens: the dark glass and a faint bezel ring (the lit lens is additive, over it)
static func _lens(b, c: Vector3, f: Vector3, r: float, sy: float, glass: Color, rim: Color) -> void:
	_disc(b, c + f * 0.003, f, r * 1.18, sy, rim)
	_disc(b, c + f * 0.006, f, r, sy, glass)


static func _disc(b, c: Vector3, f: Vector3, r: float, sy: float, col: Color) -> void:
	var u := f.cross(Vector3.UP).normalized()
	var v := u.cross(f).normalized()
	var pts := PackedVector3Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(c + u * (r * cos(a)) + v * (r * sy * sin(a)))
	b.poly(pts, col, f)


# ---------------------------------------------------------------------------------------------
# chrome: ONE thin warm spear per side (A's line: high on the front fender, sweeping down its
# trailing edge into the door, low along the door, rising again over the rear fender)

const SPEAR := [[-2.62, 0.69], [-1.90, 0.60], [-1.20, 0.535], [-0.45, 0.48], [0.40, 0.47],
	[1.15, 0.49], [1.70, 0.525], [2.15, 0.545]]
const SPEAR_X := [-2.62, 2.15]


static func spear_y(x: float) -> float:
	var k := at(SPEAR, x)
	return float(k[1])


static func _chrome(b) -> void:
	for s: float in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		var n := 64
		for i in n + 1:
			var u := float(i) / n
			var x := lerpf(float(SPEAR_X[0]), float(SPEAR_X[1]), u)
			var y := spear_y(x)
			var p := Vector3(x, y, s * (side_z(x, y) + 0.010))
			if i > 0:
				var w := 0.02 * minf(1.0, (1.0 - u) * 8.0 + 0.25)
				b.beam(prev, p, w, w, CHROME)
			prev = p


# ---------------------------------------------------------------------------------------------
# skids: two runners under the belly the car rests on at the plinth, each a runner on one flat
# keel plate set in under the body (no struts, no rungs: it reads as the car's shadow). Their node "Skids" stands at y 0.34; car_state.gd folds it
# up into the belly as the car lifts. Drawn in that node's space.

static func _skids(b) -> void:
	for s: float in [-1.0, 1.0]:
		var z := s * 0.30
		b.box(Vector3(-1.10, -0.46, z - 0.03), Vector3(1.25, -0.43, z + 0.03), SKID)
		var a := Vector3(-0.95, -0.44, z)
		var bb := Vector3(1.10, -0.44, z)
		var c := Vector3(0.80, 0.04, z)
		var dd := Vector3(-0.65, 0.04, z)
		b.quad(a, bb, c, dd, DEEP, Vector3(0, 0, 1))
		b.quad(a, bb, c, dd, DEEP, Vector3(0, 0, -1))


# ---------------------------------------------------------------------------------------------
# damage: a few short scratches at varied angles, gathered where each miss touched
# (getaway/notes/path.md: T1 the belly and the front fenders' lower flanks on the chairs and the
# table rim; T2 the left front fender and door on the y-400 pier head, with a dented darker
# panel; T3 the left rear fender on the y-304 pier head; T4 the deck and the folded hood under
# the viaduct's soffit). Each id's marks are in node "Scratch_<id>".

static func _scratches(b, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) & 0x7fffffff
	match id:
		"T1":
			for i in 4:
				var x0 := rng.randf_range(-1.5, 0.0)
				var z0 := rng.randf_range(-0.3, 0.3)
				var ang := rng.randf_range(-0.6, 0.6)
				var ln := rng.randf_range(0.18, 0.34)
				_line_under(b, x0, x0 + ln * cos(ang), z0, z0 + ln * sin(ang))
			for s: float in [-1.0, 1.0]:
				for i in 2:
					_scratch_side(b, rng, Vector2(-1.4, 0.55), Vector2(0.35, 0.05), s)
		"T2":
			_dent(b, Vector2(-1.05, 0.74), Vector2(0.42, 0.13), -0.22, 1.0)
			for i in 5:
				_scratch_side(b, rng, Vector2(-0.95, 0.74), Vector2(0.55, 0.12), 1.0)
			# round 3: the dent also over the fender's crest, so that it reads from above
			_dent_pod(b, POD_F, -1.55, -0.70, 18.0, 96.0, 1.0)
		"T3":
			for i in 4:
				_scratch_side(b, rng, Vector2(2.0, 0.74), Vector2(0.45, 0.11), 1.0)
		"T4":
			for i in 3:
				var x0 := rng.randf_range(2.3, 2.8)
				var z0 := rng.randf_range(-0.25, 0.25)
				var ang := rng.randf_range(-0.7, 0.7)
				var ln := rng.randf_range(0.18, 0.32)
				_line_top(b, x0, x0 + ln * cos(ang), z0, z0 + ln * sin(ang))
			for i in 2:
				var x1 := rng.randf_range(1.80, 1.95)
				var z1 := rng.randf_range(-0.4, 0.4)
				_line_top(b, x1, x1 + 0.06, z1, z1 + rng.randf_range(0.15, 0.25) * (1.0 if i == 0 else -1.0), FOLD)


## one short scratch on the side at a random place inside an ellipse (centre (x, y), half axes),
## at a random angle (-40..+40 degrees)
static func _scratch_side(b, rng: RandomNumberGenerator, c: Vector2, half: Vector2, s: float) -> void:
	var a := rng.randf() * TAU
	var r := sqrt(rng.randf())
	var p0 := c + Vector2(half.x * r * cos(a), half.y * r * sin(a))
	var ang := deg_to_rad(rng.randf_range(-40.0, 40.0))
	var ln := rng.randf_range(0.14, 0.32)
	var p1 := p0 + Vector2(cos(ang), sin(ang)) * ln
	_line_side(b, p0.x, p1.x, p0.y, p1.y, s)


static func _line_side(b, x0: float, x1: float, y0: float, y1: float, s: float) -> void:
	var prev := Vector3.ZERO
	for i in 6:
		var u := float(i) / 5.0
		var x := lerpf(x0, x1, u)
		var y := lerpf(y0, y1, u)
		var p := Vector3(x, y, s * (side_z(x, y) + 0.007))
		if i > 0:
			b.beam(prev, p, 0.012, 0.012, SCRATCH)
		prev = p


## a dented panel: a darker patch laid on the side (an ellipse, centre c, half axes h, turned by
## rot radians), a hair over the surface
static func _dent(b, c: Vector2, h: Vector2, rot: float, s: float) -> void:
	var n := 14
	var m := 4
	for j in m:
		for i in n:
			var pts := PackedVector3Array()
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(q[0]) / n
				var r := float(q[1]) / m
				var e := Vector2(h.x * r * cos(a), h.y * r * sin(a) * (1.0 + 0.25 * sin(3.0 * a)))
				var p2 := c + e.rotated(rot)
				pts.append(Vector3(p2.x, p2.y, s * (side_z(p2.x, p2.y) + 0.004)))
			b.quad(pts[0], pts[1], pts[2], pts[3], DENT, Vector3(0, 0, s))


## a dent pushed into a fender's crest: a darker patch between angles a0..a1 (degrees) and x0..x1
## with a bent edge (one lighter crease along its front and its top)
static func _dent_pod(b, keys: Array, x0: float, x1: float, a0: float, a1: float, s: float) -> void:
	var n := 10
	var m := 5
	for i in n:
		for j in m:
			var pts := PackedVector3Array()
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u := float(q[0]) / n
				var v := float(q[1]) / m
				# a ragged outline: the patch narrows toward both ends
				var pinch := 0.25 + 0.75 * sin(PI * u)
				var am := lerpf(a0, a1, 0.5)
				var a := am + (lerpf(a0, a1, v) - am) * pinch
				pts.append(_pod_pt(keys, lerpf(x0, x1, u), s, deg_to_rad(a), 1.006))
			var k := at(keys, pts[0].x)
			var nn := (pts[0] - Vector3(pts[0].x, float(k[1]), s * float(k[4]))).normalized()
			b.quad(pts[0], pts[1], pts[2], pts[3], DENT, nn)
	var prev := Vector3.ZERO
	for i in n + 1:
		var u := float(i) / n
		var pinch := 0.25 + 0.75 * sin(PI * u)
		var am := lerpf(a0, a1, 0.5)
		var p := _pod_pt(keys, lerpf(x0, x1, u), s, deg_to_rad(am + (a1 - am) * pinch), 1.012)
		if i > 0:
			b.beam(prev, p, 0.014, 0.014, SCRATCH)
		prev = p


static func _line_under(b, x0: float, x1: float, z0: float, z1: float) -> void:
	var prev := Vector3.ZERO
	for i in 6:
		var u := float(i) / 5.0
		var x := lerpf(x0, x1, u)
		var z := lerpf(z0, z1, u)
		var p := Vector3(x, hull_y(x, z, true) - 0.005, z)
		if i > 0:
			b.beam(prev, p, 0.013, 0.013, SCRATCH)
		prev = p


static func _line_top(b, x0: float, x1: float, z0: float, z1: float, keys: Array = []) -> void:
	var prev := Vector3.ZERO
	for i in 6:
		var u := float(i) / 5.0
		var x := lerpf(x0, x1, u)
		var z := lerpf(z0, z1, u)
		var y := hull_y(x, z) + 0.006
		if not keys.is_empty():
			var k := at(keys, x)
			var yc: float = 0.5 * (float(k[1]) + float(k[2]))
			var hh: float = 0.5 * (float(k[2]) - float(k[1]))
			var w: float = clampf(absf(z) / maxf(float(k[3]), 1e-4), 0.0, 1.0)
			y = yc + hh * pow(maxf(0.0, 1.0 - pow(w, EX)), 1.0 / EX) + 0.006
		var p := Vector3(x, y, z)
		if i > 0:
			b.beam(prev, p, 0.012, 0.012, SCRATCH)
		prev = p


# ---------------------------------------------------------------------------------------------
# the windscreen: an upright framed screen on the cowl (V in plan, two panes), the glass an
# additive cool tint so the driver shows through it; its frame drawn

static func _glass(root: Node3D) -> void:
	var gl := _node(root, "Glass")
	for s: float in [-1.0, 1.0]:
		var bl := Vector3(0.34, hull_y(0.34, 0.0) - 0.01, 0.0)
		var br := Vector3(0.44, hull_y(0.44, 0.60) - 0.01, 0.60 * s)
		var tr := Vector3(0.58, 1.38, 0.57 * s)
		var tl := Vector3(0.50, 1.43, 0.0)
		var pts := PackedVector3Array([(bl + br) * 0.5, (tl + tr) * 0.5])
		var half := PackedVector3Array([(br - bl) * 0.5, (tr - tl) * 0.5])
		var mi := Glow.strip(gl, "pane_" + ("L" if s > 0.0 else "R"), pts, half, GLASS, 0.0, 0.0)
		Glow.set_gain(mi, 0.10)


static func _frame(b) -> void:
	for s: float in [-1.0, 1.0]:
		var f := frame_pts(s)
		b.beam(f[1], f[2], 0.028, 0.028, FRAME)
		b.beam(f[2], f[3], 0.028, 0.028, FRAME)
	var f0 := frame_pts(1.0)
	b.beam(f0[0], f0[3], 0.03, 0.03, FRAME)


static func frame_pts(s: float) -> Array:
	return [Vector3(0.34, hull_y(0.34, 0.0) - 0.01, 0.0), Vector3(0.44, hull_y(0.44, 0.60) - 0.01, 0.60 * s),
		Vector3(0.58, 1.38, 0.57 * s), Vector3(0.50, 1.43, 0.0)]


# ---------------------------------------------------------------------------------------------
# the light (additive, each its own material; car_state.gd sets the strengths)

static func _lights(root: Node3D) -> void:
	var lt := _node(root, "Light")
	for s: float in [-1.0, 1.0]:
		var sd := "L" if s > 0.0 else "R"
		var lc := Vector3(LAMP.x, LAMP.y, s * LAMP.z)
		Glow.disc(lt, "lens_rim_" + sd, lc + Vector3(-0.012, 0, 0), Vector3.LEFT, LENS_R * 1.12, LENS_RIM, 0.2)
		Glow.disc(lt, "lens_core_" + sd, lc + Vector3(-0.014, 0, 0), Vector3.LEFT, LENS_R * 0.9, LENS_CORE, 0.15)
		# round 3: the bloom small and tight; a hot core for the dive; the light seen from behind
		Glow.halo(lt, "halo_core_" + sd, lc + Vector3(-0.09, 0, 0), 0.10, LAMP_GLOW, 2.4)
		Glow.halo(lt, "halo_soft_" + sd, lc + Vector3(-0.12, 0, 0), 0.20, LENS_RIM, 2.4)
		Glow.halo(lt, "hot_" + sd, lc + Vector3(-0.05, 0, 0), 0.06, LAMP_HOT, 1.2)
		Glow.halo(lt, "flare_" + sd, lc + Vector3(-0.15, 0, 0), 0.55, LAMP_GLOW, 3.0)
		# the lamp's light spilling past the nose, lit only where the lens is turned away from the
		# camera (seen from behind, above or below), so the warm point stays in every dive frame
		var back := Glow.halo(lt, "back_" + sd, lc + Vector3(-0.62, 0, 0), 0.58, LAMP_GLOW, 2.4)
		Glow.face_gate(back, Vector3.LEFT, 0.62, 0.86)
		var back_core := Glow.halo(lt, "back_core_" + sd, lc + Vector3(-0.32, 0, 0), 0.16, LAMP_HOT, 1.6)
		Glow.face_gate(back_core, Vector3.LEFT, 0.62, 0.86)
		Glow.beam(lt, "beam_" + sd, lc + Vector3(-0.03, 0, 0), Vector3(-1.0, -0.035, 0.0), 15.0, 0.05, 1.7, BEAM_NEAR, BEAM_FAR, 1.8, 1.6)
		var tc := Vector3(TAIL_P.x, TAIL_P.y, s * TAIL_P.z)
		Glow.disc(lt, "tail_core_" + sd, tc + Vector3(0.012, 0, 0), Vector3.RIGHT, TAIL_R * 0.95, TAIL_DEEP, 0.25, TAIL_SY)
		Glow.halo(lt, "tail_halo_" + sd, tc + Vector3(0.05, 0, 0), 0.07, TAIL_DEEP, 2.6)
		Glow.halo(lt, "tail_soft_" + sd, tc + Vector3(0.06, 0, 0), 0.14, TAIL_DEEP, 2.8)
		# the skid plates glowing where a missed tap scrapes the stone (T2 the left front
		# fender, T3 the left rear one): the sparks' root
		if s > 0.0:
			for spec in [["T2", POD_F, -1.60, -0.40], ["T3", POD_R, 1.45, 2.75]]:
				var pts := PackedVector3Array()
				var half := PackedVector3Array()
				for i in 17:
					var x := lerpf(float(spec[2]), float(spec[3]), float(i) / 16.0)
					var p := _pod_pt(spec[1], x, s, deg_to_rad(-34.0), 1.02)
					var q := _pod_pt(spec[1], x, s, deg_to_rad(-27.0), 1.02)
					pts.append((p + q) * 0.5)
					half.append((q - p) * 0.5)
				Glow.strip(lt, "plate_" + String(spec[0]), pts, half, LIFT_HOT, 0.8, 0.6)
		# lift: a flat lit disc on the fender's underside and a short halo just below it
		for pi in 2:
			var keys: Array = POD_F if pi == 0 else POD_R
			var px: float = PADS[pi][0]
			var k := at(keys, px)
			var pz: float = s * float(k[4])
			var y := lift_bottom(pi)
			var pid := ("F" if pi == 0 else "R") + sd
			Glow.flat(lt, "pad_" + pid, Vector3(px, y - 0.006, pz), Vector3.RIGHT, Vector3.BACK, POD_HL * 0.62, POD_HW * 0.62, LIFT, 1.4)
			Glow.beam(lt, "wash_" + pid, Vector3(px, y - 0.012, pz), Vector3.DOWN, 0.12, 0.26, 0.14, LIFT_HOT, LIFT, 1.4, 1.6)
	# on display in the hall: one tight warm wash from above that ends on the car, and the lit
	# share it leaves on the upward-facing rims (the fender crests, the hood's shoulders)
	Glow.beam(lt, "display_cone", Vector3(0.30, 4.9, 0.0), Vector3.DOWN, 3.9, 0.18, 1.9, LAMP_GLOW, LENS_RIM, 1.3, 1.4)
	var ci := 0
	for s: float in [-1.0, 1.0]:
		for spec in [[POD_F, -2.75, 0.0], [POD_R, 1.25, 3.10]]:
			var pts := PackedVector3Array()
			var half := PackedVector3Array()
			for i in 21:
				var x := lerpf(float(spec[1]), float(spec[2]), float(i) / 20.0)
				var p := _pod_pt(spec[0], x, s, deg_to_rad(78.0), 1.02)
				var q := _pod_pt(spec[0], x, s, deg_to_rad(64.0), 1.02)
				pts.append((p + q) * 0.5)
				half.append((q - p) * 0.5)
			Glow.strip(lt, "crest_%d" % ci, pts, half, LAMP_GLOW, 0.7, 1.2)
			ci += 1
		var hp := PackedVector3Array()
		var hh := PackedVector3Array()
		for i in 21:
			var x := lerpf(-2.80, 0.25, float(i) / 20.0)
			var k := at(HULL, x)
			var z := s * float(k[3]) * 0.55
			hp.append(Vector3(x, hull_y(x, z) + 0.01, z))
			hh.append(Vector3(0.0, 0.0, float(k[3]) * 0.12))
		Glow.strip(lt, "crest_%d" % ci, hp, hh, LAMP_GLOW, 0.7, 1.2)
		ci += 1
