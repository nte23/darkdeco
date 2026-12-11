extends RefCounted
## THE MONTFORT, part TOWER: layer_y(L5) .. layer_y(L8), seams L5 (its foot stands inside the
## block and its attic, regions/block.gd) and L8 (regions/crown.gd above).
## FORM: one slim tower +-24 x 42 (d -40..0), sheer on every side.
##   - SOUTH (the composition of the whole house): FIVE canted ORIELS (Plan.oriel_outline), 6 proud
##     of the stone between them, which is painted near DEEP (Parts.core_col), from the cornice to
##     L8; 1.5 m corner piers with lighter edges. Each oriel's front carries ONE tall dark glass run
##     broken only by two stone transoms (at L6 and L7); each cant one narrow dark slit.
##   - WEST: the SERVANTS' STAIR: two proud piers framing a channel (d -24..-16) holding a stack of
##     tall deep slots, one of them dim. One composition, calm stone either side.
##   - EAST: the spine (regions/spine.gd) with its slot and galleries, a dark run south of it and,
##     north of it, ONE canted EAST ORIEL (8 wide, 4 proud, attic .. L8) echoing the front, its
##     glass lit at 14B's floor (the corridor to the flat). Not THE QUORUM's single blind slot.
##   - NORTH: the light well (8 wide, 3 deep) from the attic up, a tall run either side (x +-14),
##     one stretch dim-lit.
## LIGHT: THE ONE WINDOW (oriel 3, L7 + 12, hot, its shade a quarter down, a halo and its falloff
##   on the oriel's stone) is the tower's light. Everything else dark or dim: the stair column in
##   the centre oriel (L5 + 14 .. L5 + 50, dim), two dim panes in oriels 0 and 4, the slots and runs
##   above. The tower's stone stays at or under the haze teal (Plan.stone_col).
## KEEP-OUTS: x 24..32, d -28..-12 (the spine); the galleries (Plan.gallery_rects()).

const Plan = preload("res://apartments/plan.gd")
const Parts = preload("res://apartments/parts.gd")

const RUN_W := 2.4
const SLIT_W := 0.8
const STAIR_D := Vector2(-24.0, -16.0)   ## the servants' stair channel on the west face
const STAIR_PIER := Vector2(3.0, 2.5)    ## its framing piers: width (d), proud (x)
const EAST_RUN := -35.8                  ## d of the dark run south of the spine
const EAST_ORIEL := Vector2(-10.0, -2.0) ## the east oriel north of the spine: d range on the face
const EAST_ORIEL_OUT := 4.0
const BACK_RUNS := [-14.0, 14.0]         ## x of the two back runs

var k


func build(b) -> void:
	k = Parts.new(b)
	_shaft()
	_oriels()
	_west()
	_east()
	_back()


func _shaft() -> void:
	var l5 := Plan.layer_y(Plan.L5)
	var l8 := Plan.layer_y(Plan.L8)
	var wall := Callable(k, "wall_col")
	var pier := Callable(k, "pier_col")
	var deep := Callable(k, "deep_col")
	var garden := Callable(k, "garden_col")
	var hw := Plan.WELL_W * 0.5
	var outer := Plan.oriel_x(Plan.ORIEL_N - 1) + Plan.ORIEL_W * 0.5
	var h := Plan.HALF_TOWER
	k.box(-h, -hw, l5, l8, Plan.TOWER_CORE, Plan.TOWER_BACK, wall, true, true, garden)
	k.box(hw, h, l5, l8, Plan.TOWER_CORE, Plan.TOWER_BACK, wall, true, true, garden)
	# the light well on the back starts above the attic (its foot is the lower piece's top)
	var ym := Plan.attic_top()
	k.box(-hw, hw, l5, ym, Plan.TOWER_CORE, Plan.TOWER_BACK, wall, true, true)
	k.box(-hw, hw, ym, l8, Plan.TOWER_CORE, Plan.TOWER_BACK - Plan.WELL_D, wall, true, false, garden)
	k.rect_box_x(-hw, hw, ym, l8, Plan.TOWER_BACK - Plan.WELL_D, Plan.TOWER_BACK, deep)
	# the stone between the oriels in deep shadow (a sheet 1 cm in front of the core)
	k.face_quad(1, -outer, outer, -Plan.TOWER_CORE + 0.01, l5, l8, Callable(k, "core_col"))
	# the front corner piers beside the outer oriels, with lighter edges; the back corners' edges
	k.box(-h, -outer, l5, l8, Plan.TOWER_FRONT, Plan.TOWER_CORE, pier, true, true)
	k.box(outer, h, l5, l8, Plan.TOWER_FRONT, Plan.TOWER_CORE, pier, true, true)
	for sx in [-1.0, 1.0]:
		k.edges(-h if sx < 0.0 else outer, -outer if sx < 0.0 else h, Plan.TOWER_FRONT, Plan.TOWER_CORE, l5, l8, sx, -1.0)
		k.edges(-h if sx < 0.0 else h - 1.0, -h + 1.0 if sx < 0.0 else h, Plan.TOWER_BACK - 1.0, Plan.TOWER_BACK, ym, l8, sx, 1.0)


func _oriels() -> void:
	var l6 := Plan.layer_y(Plan.L6)
	var l7 := Plan.layer_y(Plan.L7)
	var l8 := Plan.layer_y(Plan.L8)
	var oc := Callable(k, "oriel_col")
	for i in Plan.ORIEL_N:
		k.prism(Plan.oriel_outline(Plan.oriel_x(i)), Plan.oriel_y0(), l8, oc, true, true)
	# the glass: one tall run on each front face, two stone transoms (L6, L7); a slit on each cant
	var o := -(Plan.TOWER_FRONT - Plan.ORIEL_OUT) + 0.04
	var g0 := Plan.oriel_y0() + 8.0
	var g1 := l8 - 6.0
	var gw := Plan.ORIEL_FACE_W * 0.5 - 0.7
	var tr := 2.0
	var segs := [[g0, l6 - tr], [l6 + tr, l7 - tr], [l7 + tr, g1]]
	for i in Plan.ORIEL_N:
		var x := Plan.oriel_x(i)
		for sg in segs:
			var ya: float = sg[0]
			var yb: float = sg[1]
			if i * 2 == Plan.ORIEL_N - 1 and ya < l6:
				# the stair column over the door: DARK glass with its transoms (pass-5 gate fix: the
				# "low warm depth" read as a brown board; 14B is the tower's only light)
				k.dark_glass(1, x - gw, x + gw, o, ya, yb, 4)
			else:
				k.glass(1, x - gw, x + gw, o, ya, yb)
		_slits(x, g0, g1)
		_arrises(x)
	# (pass-5 gate fix: the two dim panes in oriels 0 and 4 are gone; they read as rust patches)
	var pw := Plan.MURDER_PANE.x * 0.5
	# THE ONE WINDOW: flat 14B, oriel 3, hot, its shade drawn a quarter down
	var mx := Plan.oriel_x(Plan.MURDER_ORIEL)
	var my := Plan.murder_y()
	var ph := Plan.MURDER_PANE.y
	k.lit_pane(1, mx - pw, mx + pw, o + 0.02, my, my + ph * 0.75, Plan.LIT_HOT, 1.0, 2, 1.0)
	k.lit_quad_s(mx - pw, mx + pw, my + ph * 0.75, my + ph, -(o + 0.06), Plan.LIT, 0.4)
	# its warm falloff on the oriel's stone round it and on the cants (overlays, fading out)
	var warm := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.42)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oo := o + 0.05
	var hf := Plan.ORIEL_FACE_W * 0.5
	var inner := [Vector3(mx - pw, my, oo), Vector3(mx + pw, my, oo), Vector3(mx + pw, my + ph, oo), Vector3(mx - pw, my + ph, oo)]
	var outer := [Vector3(mx - hf, my - 9.0, oo), Vector3(mx + hf, my - 9.0, oo), Vector3(mx + hf, my + ph + 3.0, oo), Vector3(mx - hf, my + ph + 3.0, oo)]
	for i in 4:
		var j := (i + 1) % 4
		k.b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	# a SMALL front-facing halo only (gate 3: the old 12 m crossed halo stuck out past the tower's
	# edge from the east and read as a floating ball): it stays inside the oriel's outline
	k.b.glow(Vector3(mx, my + ph * 0.45, o + 0.6), 4.2, Plan.LIT_HOT, 0.28, 2.2, 0.6, 1.0, 1.3)
	# the glow's source seen from the east: a narrow lit slit on the oriel's east cant
	_cant_slit(mx, my, my + ph * 0.75)


## A narrow LIT slit on the east cant of the oriel at x (flat 14B's lamp seen from the east).
func _cant_slit(x: float, y0: float, y1: float) -> void:
	var pts := Plan.oriel_outline(x)
	var a: Vector2 = pts[3]
	var e: Vector2 = pts[4]
	var mid := (a + e) * 0.5
	var dir := (e - a).normalized()
	var nrm := Vector2(dir.y, -dir.x)
	if nrm.x < 0.0:
		nrm = -nrm
	var p0 := mid - dir * 0.45 + nrm * 0.06
	var p1 := mid + dir * 0.45 + nrm * 0.06
	var n3 := Vector3(nrm.x, 0.0, -nrm.y)
	var lo := Plan.LIT_HOT
	var hi := Plan.LIT
	k.b.quad(Vector3(p0.x, y0, -p0.y), Vector3(p1.x, y0, -p1.y), Vector3(p1.x, y1, -p1.y), Vector3(p0.x, y1, -p0.y),
		Callable(k, "_grad").bind(y0, y1, lo, hi), n3)


static func l5_y() -> float:
	return Plan.layer_y(Plan.L5)


## Pass-5 gate fix: a lighter EDGE strip down the two outer arrises of the oriel at x (where its
## front meets its cants), the oriel's full height: the oriels read as lit-edged verticals in the
## fog, as the casino's fluted piers do. Only on the oriels; the stone between stays calm.
func _arrises(x: float) -> void:
	var o := -(Plan.TOWER_FRONT - Plan.ORIEL_OUT) + 0.03
	var hf := Plan.ORIEL_FACE_W * 0.5
	var w := 0.55
	var ed := Callable(k, "edge_col")
	for s in [[x - hf, x - hf + w], [x + hf - w, x + hf]]:
		k.face_quad(1, s[0], s[1], o, Plan.oriel_y0(), Plan.layer_y(Plan.L8), ed)


## A narrow dark slit on each cant face of the oriel at x.
func _slits(x: float, y0: float, y1: float) -> void:
	var pts := Plan.oriel_outline(x)
	for c in [[pts[1], pts[2]], [pts[3], pts[4]]]:
		var a: Vector2 = c[0]
		var e: Vector2 = c[1]
		var mid := (a + e) * 0.5
		var dir := (e - a).normalized()
		var nrm := Vector2(dir.y, -dir.x)
		if nrm.y > 0.0:
			nrm = -nrm          # outward = toward the south (d smaller)
		var p0 := mid - dir * SLIT_W * 0.5 + nrm * 0.04
		var p1 := mid + dir * SLIT_W * 0.5 + nrm * 0.04
		var n3 := Vector3(nrm.x, 0.0, -nrm.y)
		k.b.quad(Vector3(p0.x, y0, -p0.y), Vector3(p1.x, y0, -p1.y), Vector3(p1.x, y1, -p1.y), Vector3(p0.x, y1, -p0.y),
			Callable(k, "glass_col"), n3)


## West: the servants' stair, two piers framing a channel with a stack of tall slots.
func _west() -> void:
	var l8 := Plan.layer_y(Plan.L8)
	var h := Plan.HALF_TOWER
	var y0 := Plan.attic_top()
	var pier := Callable(k, "pier_col")
	var pw := STAIR_PIER.x
	var po := STAIR_PIER.y
	k.box(-h - po, -h, y0 - 2.0, l8, STAIR_D.x - pw, STAIR_D.x, pier, true, false)
	k.box(-h - po, -h, y0 - 2.0, l8, STAIR_D.y, STAIR_D.y + pw, pier, true, false)
	k.edges(-h - po, -h, STAIR_D.x - pw, STAIR_D.x, y0, l8, -1.0, -1.0)
	# the channel's floor in shadow (a sheet on the tower's west face) and the slots in it
	k.face_quad(3, STAIR_D.x, STAIR_D.y, h + 0.01, y0, l8, Callable(k, "deep_col"))
	var tc := (STAIR_D.x + STAIR_D.y) * 0.5
	var y := y0 + 8.0
	var n := 0
	while y + 16.0 < l8 - 4.0:
		k.glass(3, tc - RUN_W * 0.5, tc + RUN_W * 0.5, h + 0.03, y, y + 16.0)
		if n == 3:
			k.lit_pane(3, tc - RUN_W * 0.5, tc + RUN_W * 0.5, h + 0.04, y + 2.0, y + 13.0, Plan.LIT, 0.4, 2, 1.5)
		y += 22.0
		n += 1


## East: the spine (spine.gd) flanked by a dark run on the south and, on the north, ONE canted
## EAST ORIEL like the front's (8 wide, 4 proud), its glass lit at 14B's floor (the corridor).
func _east() -> void:
	var l8 := Plan.layer_y(Plan.L8)
	var h := Plan.HALF_TOWER
	var y0 := Plan.attic_top() + 6.0
	var y1 := l8 - 6.0
	var d := EAST_RUN
	k.face_quad(2, d - RUN_W * 0.5 - 0.8, d + RUN_W * 0.5 + 0.8, h + 0.01, y0 - 1.0, y1 + 1.0, Callable(k, "deep_col"))
	k.glass(2, d - RUN_W * 0.5, d + RUN_W * 0.5, h + 0.03, y0, y1)
	# the east oriel: from the attic to L8, closed top and bottom
	var a := EAST_ORIEL.x
	var e := EAST_ORIEL.y
	var o := EAST_ORIEL_OUT
	var pts := PackedVector2Array([Vector2(h - 0.5, a), Vector2(h + o - 2.0, a), Vector2(h + o, a + 1.6),
		Vector2(h + o, e - 1.6), Vector2(h + o - 2.0, e), Vector2(h - 0.5, e)])
	var ya := Plan.attic_top() - 2.0
	# pass-5 gate fix: the east face's ONE big form: the east oriel a step LIGHTER than the face
	# behind it, with a lit edge down both of its front arrises
	k.prism(pts, ya, l8, Callable(self, "east_oriel_col"), true, true)
	k.edges(h, h + o, a, a + 1.6, ya, l8, 1.0, -1.0)
	k.edges(h, h + o, e - 1.6, e, ya, l8, 1.0, 1.0)
	var dc := (a + e) * 0.5
	var my := Plan.murder_y()
	k.glass(2, dc - RUN_W * 0.5, dc + RUN_W * 0.5, h + o + 0.03, y0, my - 3.0)
	k.lit_pane(2, dc - RUN_W * 0.5, dc + RUN_W * 0.5, h + o + 0.03, my - 1.0, my + 11.0, Plan.LIT, 0.7, 2, 1.0)
	k.glass(2, dc - RUN_W * 0.5, dc + RUN_W * 0.5, h + o + 0.03, my + 13.0, y1)


func east_oriel_col(p: Vector3, n: Vector3) -> Color:
	var c: Color = k.pier_col(p, n)
	return c if absf(n.y) > 0.5 else c.lerp(Plan.EDGE, 0.22)


## North: a tall run either side of the light well, one stretch dim.
func _back() -> void:
	var l8 := Plan.layer_y(Plan.L8)
	var y0 := Plan.attic_top() + 6.0
	var y1 := l8 - 6.0
	for x in BACK_RUNS:
		# face 0 (north): t runs along x
		k.face_quad(0, float(x) - RUN_W * 0.5 - 0.8, float(x) + RUN_W * 0.5 + 0.8, Plan.TOWER_BACK + 0.01, y0 - 1.0, y1 + 1.0, Callable(k, "deep_col"))
		k.glass(0, float(x) - RUN_W * 0.5, float(x) + RUN_W * 0.5, Plan.TOWER_BACK + 0.03, y0, y1)
	var xw: float = BACK_RUNS[0]
	k.lit_pane(0, xw - RUN_W * 0.5, xw + RUN_W * 0.5, Plan.TOWER_BACK + 0.04, Plan.layer_y(Plan.L6) + 10.0, Plan.layer_y(Plan.L6) + 24.0, Plan.LIT, 0.45, 2, 1.6)
