extends RefCounted
## HALL SET (getaway): THE GREAT WINDOW at the end of the hall's axis, in the central recess of
## the far zone (casino/regions/arch.gd: recess x -6.09..7.21, back wall D_B 165). It is the
## casino tower's real front window (tower/regions/portal.gd) seen from inside: its shape comes
## from getaway/window_plan.gd (the glass owner's data, window space = hall (0, 0, -165)).
##
## What this file builds (the glass owner draws every pane and glazing bar, at d 164.95):
##   * the window wall: a new wall face across the recess, d WALL_D, floor to Y_TOP, the
##     recess's own height ramp and warm haze (arch.gd BACK_RAMP / _warm_ramp), so the hall
##     reads as before around it;
##   * three stepped round-arched rings around the glass, stilted like the tower's inner rings
##     (RINGS), each one step back and one tone lighter toward the glass: the tower's nested
##     arch, in the hall's stone; their reveals (jambs dark, soffits #10181d);
##   * a flat pier on the right (x 6.09..7.21): the recess is not centred on the axis, the
##     window is; the pier takes the extra width, so the rings sit centred between equal margins;
##   * near-black slabs over the recess's own side walls (the match frame S15: nothing grey and
##     flat beside the window);
##   * the night seen through the glass is getaway/hall/night_city.gd (layers 28-250 m out). The
##     old single card (_card below) is no longer built: kept for reference only.
## The door leaves' furniture is in window_doors.gd (its own node, so the glass can drop it).
## Colors are final (K.begin: no fog, no light). Notes for the other owners: see the report.

const K = preload("res://casino/regions/kit.gd")
const A = preload("res://casino/regions/arch.gd")
const WP = preload("res://getaway/window_plan.gd")

const X_L := -6.09          ## recess side wall (arch.gd cl1 = K.xu(957.5, 143.2))
const X_R := 7.21           ## recess side wall (cr0)
const X_PIER := 6.09        ## the right pier takes x 6.09..7.21 (mirror of the left margin)
const Y_TOP := 34.0         ## arch.gd Y_FAR
const OLD_D := 165.0        ## the recess's old back wall (arch.gd D_B), left in place behind
const CARD_D := 164.985     ## the night card
const GLASS_D := 164.95     ## the glass owner's panes and bars (window z -0.05)
const REV_BACK := 164.99    ## the innermost reveal runs back to here (hides the card's edges)
const WALL_D := 162.45      ## the new wall face
const PIER_D := 161.95      ## the right pier's face

## openings, inside out: [half width, spring y, face depth of the band OUTSIDE this opening]
## O0 is the glass itself (window_plan.gd HALF_W 3.5, SPRING_Y 7.5).
const RINGS := [
	[3.5, 7.5, 164.25],     ## O0 the glass; frame band F0 at d 164.25 (0.74 deep reveal)
	[4.25, 8.6, 163.65],    ## O1, crown 12.85; band F1 at 163.65
	[5.0, 9.8, 163.05],     ## O2, crown 14.8;  band F2 at 163.05
	[5.75, 11.0, WALL_D],   ## O3, crown 16.75; outside it: the wall face
]
## tone of each band relative to the wall's ramp. The match frame (window owner, 2026-12-10):
## the window is the bright shape in a DARK wall, so the steps grow DARKER toward the glass and
## the wall itself is held down (WALL_K); the reveals are near-black
const BAND_K := [0.66, 0.57, 0.49]
const WALL_K := 1.0                 ## the wall outside the rings keeps the recess's own tone (S08)
const PIER_K := -1.0                ## < 0: by height, PIER_LO up to the match frame's top, PIER_HI above
const PIER_LO := 0.36
const PIER_HI := 0.88
const COOL := 0.85                  ## how far a held-down tone turns from the warm haze to slate (round 3: 0.45 left the rings a little brown)
const JAMB := Color("#111a1f")      ## reveal faces looking sideways
const SOFFIT := Color("#0b1216")    ## reveal faces looking down (every face that looks down)
## flat near-black slabs over the recess's own side walls (casino arch.gd, x -6.09 / 7.21), so
## nothing grey and flat stands beside the window in S15: [x, facing +1 right / -1 left, d0, d1]
const SIDE_SLABS := [[-6.07, 1.0, 143.3, WALL_D], [7.19, -1.0, 143.3, PIER_D]]
## the slabs run the recess's full height (round 3: a slab ending at 15 m showed its top edge
## as a diagonal "wing" from S13 and S08); near-black low, one breath lighter at the head where
## they meet the recess's own dark top (arch.gd BACK_RAMP #131b22 at 30 m)
const SLAB_TOP := Y_TOP
const SLAB_RAMP := [[0.0, "#161d22"], [3.0, "#11181d"], [10.0, "#0d141a"], [20.0, "#0e151b"], [SLAB_TOP, "#10171d"]]
const N_ARC := 48

## heights where the colour ramps have stops (bands and wall are sliced there)
const CUTS := [1.2, 3.73, 6.27, 10.08, 12.6, 15.16, 20.23, 25.31, 30.39]

var _xs: Array = []          ## shared column edges (dense at every ring's springs)
var _ramps: Dictionary = {}  ## x (mm) -> the wall's height ramp there (cache)


func build(b) -> void:
	K.begin(b)
	_columns()
	_reveals(b)
	for i in RINGS.size() - 1:
		_band(b, i, float(RINGS[i][2]), float(BAND_K[i]))
	_wall(b)
	_pier(b)
	_side_slabs(b)


# =====================================================================================
# geometry of the openings
# =====================================================================================

## top of opening i at x (0 outside its jambs: there the band starts at the floor)
func _top(i: int, x: float) -> float:
	var hw: float = RINGS[i][0]
	var ys: float = RINGS[i][1]
	if absf(x) >= hw - 0.00001:
		return ys if absf(x) <= hw + 0.00001 else 0.0
	return ys + sqrt(maxf(hw * hw - x * x, 0.0))


func _columns() -> void:
	var xs: Array = [X_L, X_PIER]
	for r in RINGS:
		var hw: float = r[0]
		for k in N_ARC + 1:
			xs.append(hw * cos(PI * float(k) / N_ARC))
	# the plain wall outside the rings: a few more edges for the haze's x gradient
	var x := X_L
	while x < X_PIER:
		xs.append(x)
		x += 0.5
	xs.sort()
	_xs.clear()
	for v in xs:
		if v < X_L - 0.0001 or v > X_PIER + 0.0001:
			continue
		if _xs.is_empty() or float(v) - float(_xs[_xs.size() - 1]) > 0.0005:
			_xs.append(float(v))


## the recess's wall colour at world x, height y, scaled by k (arch.gd's ramp with its warm haze)
func _col(x: float, y: float, k: float) -> Color:
	var key: int = int(round(x * 1000.0))
	if not _ramps.has(key):
		_ramps[key] = A._warm_ramp(A.BACK_RAMP, x)
	if k < 0.0:
		# the right pier: near-black where the match frame S15 sees it (below about 13 m), back
		# to its old tone above, where only the far views (S08, S13) see it
		k = lerpf(PIER_LO, PIER_HI, smoothstep(13.0, 20.0, y))
	var c: Color = K.ramp(y, _ramps[key]) * k
	if k < 0.99:
		# held down: the recess's warm haze would go muddy brown, so turn it toward cool slate
		var l: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
		c = c.lerp(Color(l * 0.74, l * 1.09, l * 1.24), COOL)     # the hue of the stone #1e2c32 at this luma
	c.a = 1.0
	return c


## a frontal column x0..x1 at depth d, bottom edge y0a/y0b, top edge y1a/y1b (at x0 / x1),
## sliced at the ramp heights; colour from _col
func _column(b, x0: float, x1: float, y0a: float, y0b: float, y1a: float, y1b: float, d: float, k: float) -> void:
	if x1 - x0 < 0.0005:
		return
	var sh := func(p: Vector3, _n: Vector3) -> Color: return _col(p.x, p.y, k)
	# the cut heights that lie fully inside the column (above both bottoms, below both tops)
	var lo: float = maxf(y0a, y0b)
	var hi: float = minf(y1a, y1b)
	var ys: Array = []
	for c in CUTS:
		if float(c) > lo + 0.02 and float(c) < hi - 0.02:
			ys.append(float(c))
	var pa: float = y0a
	var pb: float = y0b
	for c in ys:
		b.quad(Vector3(x0, pa, -d), Vector3(x1, pb, -d), Vector3(x1, c, -d), Vector3(x0, c, -d), sh, Vector3(0, 0, 1))
		pa = c
		pb = c
	if y1a - pa > 0.0005 or y1b - pb > 0.0005:
		b.quad(Vector3(x0, pa, -d), Vector3(x1, pb, -d), Vector3(x1, y1b, -d), Vector3(x0, y1a, -d), sh, Vector3(0, 0, 1))


## bottom edge of a column x0..x1 cut by opening i: the arc inside it, the floor outside it
func _bot(i: int, x0: float, x1: float) -> Array:
	if absf((x0 + x1) * 0.5) < float(RINGS[i][0]):
		return [_top(i, x0), _top(i, x1)]
	return [0.0, 0.0]


## band i: between opening i and opening i + 1, at depth d
func _band(b, i: int, d: float, k: float) -> void:
	var hw_o: float = RINGS[i + 1][0]
	for j in _xs.size() - 1:
		var x0: float = _xs[j]
		var x1: float = _xs[j + 1]
		if x1 <= -hw_o + 0.0001 or x0 >= hw_o - 0.0001:
			continue
		var lo: Array = _bot(i, x0, x1)
		_column(b, x0, x1, lo[0], lo[1], _top(i + 1, x0), _top(i + 1, x1), d, k)


## the wall face: outside the last opening, floor (or the arch) to Y_TOP, x X_L..X_PIER
func _wall(b) -> void:
	var o: int = RINGS.size() - 1
	for j in _xs.size() - 1:
		var x0: float = _xs[j]
		var x1: float = _xs[j + 1]
		var lo: Array = _bot(o, x0, x1)
		_column(b, x0, x1, lo[0], lo[1], Y_TOP, Y_TOP, WALL_D, WALL_K)


## the right pier: x X_PIER..X_R, proud of the wall, a little darker; its left side face
func _pier(b) -> void:
	var xs: Array = [X_PIER, X_PIER + 0.56, X_R]
	for j in 2:
		_column(b, xs[j], xs[j + 1], 0.0, 0.0, Y_TOP, Y_TOP, PIER_D, PIER_K)
	var side := func(p: Vector3, _n: Vector3) -> Color: return _col(p.x, p.y, PIER_K).darkened(0.2)
	var ys: Array = [0.0]
	ys.append_array(CUTS)
	ys.append(Y_TOP)
	for j in ys.size() - 1:
		b.quad(Vector3(X_PIER, ys[j], -PIER_D), Vector3(X_PIER, ys[j], -WALL_D), Vector3(X_PIER, ys[j + 1], -WALL_D), Vector3(X_PIER, ys[j + 1], -PIER_D), side, Vector3(-1, 0, 0))


## the side slabs: one flat near-black face each, a soft ramp lighter at the foot only
func _side_slabs(b) -> void:
	var sh := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(p.y, SLAB_RAMP)
	var ys: Array = []
	for r in SLAB_RAMP:
		ys.append(float(r[0]))
	for sl in SIDE_SLABS:
		var x: float = sl[0]
		var f: float = sl[1]
		var d0: float = sl[2]
		var d1: float = sl[3]
		for j in ys.size() - 1:
			b.quad(Vector3(x, ys[j], -d0), Vector3(x, ys[j], -d1), Vector3(x, ys[j + 1], -d1), Vector3(x, ys[j + 1], -d0), sh, Vector3(f, 0, 0))


## the reveals: the inner faces of every opening, from its band back to the next band (the
## glass's own back to REV_BACK). One flat tone per face: jambs JAMB, soffits SOFFIT.
func _reveals(b) -> void:
	# opening i is the inner edge of band i (depth RINGS[i][2]); its reveal runs back to band
	# i - 1 (the glass's own to REV_BACK, just in front of the old wall)
	for i in RINGS.size():
		_reveal(b, i, float(RINGS[i][2]), REV_BACK if i == 0 else float(RINGS[i - 1][2]))


## the inner face of opening i (its outline: up the left jamb, over the arch, down the right
## jamb), from depth d0 (front) back to d1
func _reveal(b, i: int, d0: float, d1: float) -> void:
	var hw: float = RINGS[i][0]
	var ys: float = RINGS[i][1]
	var pts: Array = [Vector2(-hw, 0.0)]
	for c in CUTS:
		if float(c) < ys - 0.05:
			pts.append(Vector2(-hw, float(c)))
	pts.append(Vector2(-hw, ys))
	for x in _xs:
		if float(x) > -hw + 0.0001 and float(x) < hw - 0.0001:
			pts.append(Vector2(float(x), _top(i, float(x))))
	pts.append(Vector2(hw, ys))
	var down: Array = []
	for c in CUTS:
		if float(c) < ys - 0.05:
			down.append(Vector2(hw, float(c)))
	down.reverse()
	pts.append_array(down)
	pts.append(Vector2(hw, 0.0))
	for j in pts.size() - 1:
		var p: Vector2 = pts[j]
		var q: Vector2 = pts[j + 1]
		var tg: Vector2 = q - p
		if tg.length() < 0.0005:
			continue
		var nrm := Vector3(tg.y, -tg.x, 0.0).normalized()      # toward the opening's middle
		var rc: Color = JAMB.lerp(SOFFIT, clampf(-nrm.y, 0.0, 1.0))
		b.quad(Vector3(p.x, p.y, -d0), Vector3(q.x, q.y, -d0), Vector3(q.x, q.y, -d1), Vector3(p.x, p.y, -d1), K.S(rc), nrm)


# =====================================================================================
# the night card: what is seen through the glass (window space x, y; world z -CARD_D)
# =====================================================================================

const CW := 3.62            ## the card's half width (the reveal hides its edges)
const CH := 11.15           ## its top
## the sky: dark at the head (as the far windows' tint), teal haze low (outside.gd SKY)
const SKY := [[0.0, "#3a5360"], [2.4, "#3e5763"], [3.6, "#3a5260"], [5.2, "#304654"], [7.0, "#26394a"],
	[9.0, "#1d2d3b"], [11.15, "#17232f"]]
const HAZE := Color("#3d5663")
## the towers across the canyon: [x centre, half width, top, colour, crown steps, fade [lo, hi]]
## far layer (lighter), middle, near masses at both sides (the window's own proscenium)
const TOWERS := [
	[-1.55, 0.42, 6.1, "#304754", 2, [2.6, 5.0]],
	[0.55, 0.55, 6.6, "#304754", 2, [2.6, 5.0]],
	[1.75, 0.34, 5.5, "#304754", 1, [2.6, 4.6]],
	[-0.55, 0.38, 5.2, "#2a3f4c", 1, [2.4, 4.4]],
	[-2.35, 0.6, 7.4, "#243743", 3, [2.2, 4.8]],
	[1.15, 0.5, 4.8, "#263946", 1, [2.2, 4.0]],
	[2.6, 0.45, 6.3, "#22343f", 2, [2.0, 4.4]],
	[-3.45, 0.75, 9.6, "#1a2832", 3, [1.6, 3.6]],
	[3.5, 0.85, 8.4, "#1a2832", 2, [1.6, 3.6]],
]
const SLITS := [[-3.2, 6.6], [-3.2, 6.05], [3.3, 5.6], [0.62, 5.0]]
const SLIT := Color("#8f7a60")
const RAIL := Color("#141d22")
const TERRACE_NEAR := Color("#141c21")
const TERRACE_FAR := Color("#1c272d")
const PALM := Color("#0c100f")
const Y_RAIL_FOOT := 1.55
const Y_RAIL_MID := 1.86
const Y_RAIL_TOP := 2.17


static func _cp(x: float, y: float, dz: float = 0.0) -> Vector3:
	return Vector3(x, y, -(CARD_D - dz))


## a frontal quad on the card at layer offset dz (m toward the glass, < 0.03)
func _cq(b, x0: float, y0: float, x1: float, y1: float, dz: float, shade) -> void:
	b.quad(_cp(x0, y0, dz), _cp(x1, y0, dz), _cp(x1, y1, dz), _cp(x0, y1, dz), shade, Vector3(0, 0, 1))


func _card(b) -> void:
	# the sky, sliced at its stops
	var sky := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(p.y, SKY)
	for j in SKY.size() - 1:
		_cq(b, -CW, float(SKY[j][0]), CW, float(SKY[j + 1][0]), 0.0, sky)
	# the towers, far to near (each a little nearer the glass, so they overlap in order)
	var k := 0
	for t in TOWERS:
		_tower(b, float(t[0]), float(t[1]), float(t[2]), Color(String(t[3])), int(t[4]), t[5], 0.001 + 0.0008 * k)
		k += 1
	for s in SLITS:
		_cq(b, float(s[0]) - 0.025, float(s[1]), float(s[0]) + 0.025, float(s[1]) + 0.3, 0.0095, K.S(SLIT))
	# the canyon's haze rising in front of the towers' feet: a veil, strong low, gone by 3.4
	var veil := PackedVector3Array([_cp(-CW, 0.0, 0.010), _cp(CW, 0.0, 0.010), _cp(CW, 3.4, 0.010), _cp(-CW, 3.4, 0.010)])
	b.overlay_poly(veil, [Color(HAZE, 0.9), Color(HAZE, 0.9), Color(HAZE, 0.0), Color(HAZE, 0.0)], 1.0, 0.0)
	# the terrace floor (seen from the hall it lies below the balustrade's foot)
	var ter := func(p: Vector3, _n: Vector3) -> Color: return TERRACE_NEAR.lerp(TERRACE_FAR, clampf(p.y / Y_RAIL_FOOT, 0.0, 1.0))
	_cq(b, -CW, 0.0, CW, Y_RAIL_FOOT, 0.012, ter)
	# the balustrade: two flat rails on slim posts
	var rail: Dictionary = K.S(RAIL)
	_cq(b, -CW, Y_RAIL_TOP - 0.045, CW, Y_RAIL_TOP, 0.014, rail)
	_cq(b, -CW, Y_RAIL_MID - 0.03, CW, Y_RAIL_MID, 0.014, rail)
	var x := -CW + 0.2
	while x < CW:
		_cq(b, x - 0.022, Y_RAIL_FOOT - 0.02, x + 0.022, Y_RAIL_TOP, 0.014, rail)
		x += 0.62
	# the palm beside the door (portal.gd: 0.74 m outside the glass, fronds to 2.5 m), at the
	# window's right as seen from inside
	_palm(b, 2.75)


## a tower silhouette: a body and stepped crown tiers, blunt flat tops (no needles); its tone
## fades into the haze toward its foot (fd: [all haze below, own tone above])
func _tower(b, xc: float, hw: float, top: float, col: Color, tiers: int, fd: Array, dz: float) -> void:
	var lo: float = fd[0]
	var hi: float = fd[1]
	var sh := func(p: Vector3, _n: Vector3) -> Color: return HAZE.lerp(col, clampf((p.y - lo) / (hi - lo), 0.0, 1.0))
	var crown: float = (top - hi) * 0.28
	var body: float = top - crown
	var ys: Array = [0.0]
	for c in [lo, hi]:
		if float(c) > 0.05 and float(c) < body - 0.05:
			ys.append(float(c))
	ys.append(body)
	for j in ys.size() - 1:
		_cq(b, xc - hw, ys[j], xc + hw, ys[j + 1], dz, sh)
	var w: float = hw
	var y: float = body
	var step: float = crown / float(maxi(tiers, 1))
	for i in tiers:
		w *= 0.7
		_cq(b, xc - w, y, xc + w, y + step, dz, sh)
		y += step
	# a slim flat-topped mast on the tallest (a blunt finial, not a needle)
	if tiers >= 3:
		_cq(b, xc - w * 0.3, y, xc + w * 0.3, y + 0.35, dz, sh)


func _palm(b, xc: float) -> void:
	var dz := 0.016
	var sh: Dictionary = K.S(PALM)
	# the pot and the trunk
	b.poly(PackedVector3Array([_cp(xc - 0.26, 0.0, dz), _cp(xc + 0.26, 0.0, dz), _cp(xc + 0.31, 0.55, dz), _cp(xc - 0.31, 0.55, dz)]), sh, Vector3(0, 0, 1))
	b.poly(PackedVector3Array([_cp(xc - 0.05, 0.55, dz), _cp(xc + 0.05, 0.55, dz), _cp(xc + 0.03, 1.75, dz), _cp(xc - 0.03, 1.75, dz)]), sh, Vector3(0, 0, 1))
	# the fronds: slim blades from the crown, each rising and then drooping (3 straight pieces)
	var crown := Vector2(xc, 1.75)
	for f in [[168.0, 0.95], [142.0, 1.05], [112.0, 0.85], [84.0, 0.75], [58.0, 1.0], [30.0, 1.05], [6.0, 0.9], [196.0, 0.7], [-16.0, 0.65]]:
		var a: float = deg_to_rad(float(f[0]))
		var ln: float = float(f[1]) / 3.0
		var dir := Vector2(cos(a), sin(a))
		var p := crown
		var wid := 0.075
		for sgm in 3:
			var q: Vector2 = p + dir * ln
			var w1: float = 0.075 * (1.0 - float(sgm + 1) / 3.0) + 0.008
			var nrm := Vector2(-dir.y, dir.x)
			b.poly(PackedVector3Array([_cp(p.x - nrm.x * wid, p.y - nrm.y * wid, dz), _cp(q.x - nrm.x * w1, q.y - nrm.y * w1, dz), _cp(q.x + nrm.x * w1, q.y + nrm.y * w1, dz), _cp(p.x + nrm.x * wid, p.y + nrm.y * wid, dz)]), sh, Vector3(0, 0, 1))
			p = q
			wid = w1
			dir = (dir + Vector2(0.0, -0.45)).normalized()
