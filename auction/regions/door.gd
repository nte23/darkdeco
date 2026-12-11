extends "res://auction/kit.gd"
## Part "door" of ESTREL & CIE (pass 3): THE RICH DOOR, THE LANDING and THE NAME at L4 on the front
## (local south, world west), inside the stepped frame body.gd cuts (Plan.entry_clear()), and the lit
## surround of the lift's L4 stop on local east (world south). Plan: auction/plan.gd.
##
## FORM (all at entry_y(); the door plane is the frame's back, d BODY_D0 + 3 reveals = -36):
##   - THE DOORWAY: DOOR_W x DOOR_H (gate fix: 6 x 4.6, walk-through scale), a vestibule DOOR_DEEP
##     deep with the lobby glass at its back (mullions, transom; body.gd); its two dark bronze
##     leaves stand open outward (65 degrees), their inner faces catch the lobby light.
##   - THE STEPPED GRILLE over the doorway (gate fix): a bronze field, five lights stepping up to
##     the axis, two transoms; it carries the stepped frame's motif up to the name.
##   - THE NAME: a dark bronze plate over the doorway (NAME_PLATE) with ESTREL (NAME_H, the
##     building's tallest letter) over "& CIE" (NAME_H2) in lit capitals (press/letters.gd; the
##     ampersand is drawn here, letters.gd has none). No other name on the building.
##   - THE CANOPY: a bronze slab from the door plane CANOPY_OUT out of the front face, its soffit
##     lit, a thin lit line under its fascia, CARRIED by two bronze tie rods from its front corners
##     up to the stone beside the salon window (anchor plates at L4 + ROD_TOP).
##   - THE SALON WINDOW's two thin bars (SALON_BAR_X).
##   - (pass 5) TWO DOOR VITRINES before the frame on the pass-3 lamp spots (LAMP_X, LAMP_D): the
##     jeweller's case, a dark glass case, one object lit low and deep; THE SALE EASEL on the
##     threshold (EASEL: tonight's sale, small lit letters); the figures' painted floor shadows.
##   - (pass 5) THE GRILLE: one warm depth behind dark bronze bars in a stepped opening.
##   - THE LANDING: the paving from the door to the canyon edge (lit by the doorway, the canopy's
##     soffit and the lamps: painted light model A, kit.rect()), two newels with marker lamps at
##     the car opening's ends (the parapet runs into them), two planters filling the deck between
##     the landing and the vitrines.
##   - THE LIFT'S L4 STOP: on the two lighter cheeks flanking the slot, a bronze head plate with
##     a lit line under it and a small lamp each, at the floor of L4 (the slot itself, the cab, its
##     gates and call lamp are the shared module's: openworld/lift/lift.gd, pass 4).
## KEEP-OUTS: landing_rect() stays clear (the newels stand outside it); the slot stays clear; the
##   footbridge door patch (local x -20..-24, L4 + 19.5..23) stays plain.

const Letters = preload("res://press/letters.gd")

const LEAF_OPEN := 65.0        ## degrees the leaves stand open (outward)
const LEAF_T := 0.3
const ROD_W := 0.26
## the ampersand on the letters' grid (height 1; press/letters.gd primitive format)
## (pass-5 fix round 2) redrawn: an open top loop (its counter reads at 1.2 m), a down stroke into an
## open bowl, one straight leg to the foot, a short tail; was a closed pinhole loop
const AMP := [0.74,
	["a", 0.27, 0.77, 0.2, 0.21, -50.0, 230.0],
	["l", 0.399, 0.609, 0.11, 0.39],
	["a", 0.31, 0.26, 0.27, 0.25, 145.0, 380.0],
	["l", 0.141, 0.609, 0.74, 0.0],
	["l", 0.56, 0.345, 0.74, 0.43]]

var ey := 0.0
var zb := 0.0                  ## the door plane (world z = -d)


func build(p_b) -> void:
	setup(p_b)
	ey = Plan.entry_y()
	zb = -Plan.BODY_D0 - Plan.REVEAL * Plan.REVEALS
	_floor()
	_leaves()
	_grille()
	_name()
	_canopy()
	_salon_bars()
	for s in [-1.0, 1.0]:
		_case(s)
		_newel(s)
		_planter(s)
	# (pass 5) the low kerb across the car's opening, between the newels (the walker is held by it)
	box(-Plan.OPENING_HW, Plan.OPENING_HW, ey, ey + Plan.KERB_H, -Plan.HALF_BOX, -Plan.HALF_BOX + Plan.PARAPET_T, sh("pier"), true, false)
	_easel()
	_figure_shadows()
	_lift_stop()
	# (pass-5 gate fix round 1) the landing's structure: joints, bollards with small pools, hand rails
	_joints()
	for s in [-1.0, 1.0]:
		for d in Plan.BOLLARD_D:
			_bollard(s * Plan.BOLLARD_X, float(d))
	_rails()


# -------------------------------------------------------------------------------------------
## The paving of the threshold and the landing, painted by the doorway, the canopy and the lamps
## (it lies 4 cm over the terrace's cap), and a soft pool of the lobby's light out of the doorway.
func _floor() -> void:
	var y := ey + 0.04
	var fx := Vector3(1, 0, 0)
	var fz := Vector3(0, 0, 1)
	var o := Vector3(0, y, 0)
	# inside the frame: each reveal's floor at its own width
	for k in Plan.REVEALS:
		var hw := Plan.FRAME_W * 0.5 - Plan.REVEAL * k
		var z1 := -Plan.BODY_D0 - Plan.REVEAL * k
		rect(o, fx, fz, -hw + 0.02, hw - 0.02, z1 - Plan.REVEAL, z1, UP, sh("floor"))
	# before the frame, to the canyon edge, between the planters
	rect(o, fx, fz, -Plan.PLANTER[0], Plan.PLANTER[0], -Plan.BODY_D0, Plan.HALF_BOX - Plan.PARAPET_T, UP, sh("floor"))
	# the lobby's light falling out of the doorway (painted, fades out on the landing)
	var hot := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.2)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var hw := Plan.DOOR_W * 0.5
	var yy := ey + 0.08
	b.view_origin = Vector3(0, ey + 100.0, zb + 6.0)
	b.overlay_poly(PackedVector3Array([Vector3(-hw, yy, zb + 0.05), Vector3(hw, yy, zb + 0.05), Vector3(hw + 2.5, yy, zb + 7.5), Vector3(-hw - 2.5, yy, zb + 7.5)]), [hot, hot, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
## The two bronze leaves, standing open outward from their hinges at the doorway's sides.
func _leaves() -> void:
	var a := deg_to_rad(LEAF_OPEN)
	var lw := Plan.DOOR_W * 0.5
	for s in [-1.0, 1.0]:
		var hinge := Vector3(s * lw, 0.0, zb)
		var t := Vector3(s * cos(a), 0.0, sin(a))
		var fr := [hinge, t, t.cross(UP), lw]
		# the leaf: its face toward the doorway catches the lobby light (kit.rect)
		var o0 := 0.0 if s > 0.0 else -LEAF_T
		var lh := Plan.DOOR_H - 0.4
		fbox(fr, 0.0, lw, o0, o0 + LEAF_T, ey, ey + lh, sh("bronze"))
		# a raised bronze rail across each leaf at hand height and a frame bead at its free edge
		fbox(fr, 0.2, lw - 0.2, o0 - 0.06, o0 + LEAF_T + 0.06, ey + 1.0, ey + 1.22, sh("bronze"))
		fbox(fr, lw - 0.2, lw, o0 - 0.05, o0 + LEAF_T + 0.05, ey, ey + lh, sh("bronze"))
	# the threshold's bronze sill across the doorway
	box(-lw - 0.3, lw + 0.3, ey, ey + 0.12, -(zb + 0.8), -zb, sh("bronze"), true, false)


# -------------------------------------------------------------------------------------------
## THE STEPPED GRILLE between the doorway and the name plate (pass 5 redesign): a dark bronze field
## with ONE stepped opening (its head steps up to the axis: the frame's own motif, rising to the
## name); behind it, GRILLE_RECESS deep, ONE warm depth, brightest low and fading upward; in front
## of it GRILLE_BARS dark bronze bars standing proud of the field, capped where the steps meet them.
## No separate lit panes: the bars are dark in front of one light.
func _grille() -> void:
	var hw: float = Plan.GRILLE[0]
	var gy0: float = ey + float(Plan.GRILLE[1])
	var gy1: float = ey + float(Plan.GRILLE[2])
	var fy := ey + Plan.GRILLE_FOOT
	var zw := zb + 0.06                    ## the warm depth, just before the frame's back wall ...
	var zf := zw + Plan.GRILLE_RECESS      ## ... and the bronze field's front plane in front of it
	var steps: Array = Plan.GRILLE_STEPS
	var ow: float = steps[0][0]
	var top: float = ey + float(steps[steps.size() - 1][1])
	# the field: a bronze slab with the stepped opening cut through it (slabs round the opening)
	var shd := sh("bronze_field")
	box(-hw, hw, gy0, fy, -zf, -zw - 0.05, shd)                       # under the opening
	box(-hw, -ow, fy, gy1, -zf, -zw - 0.05, shd)                      # the two sides
	box(ow, hw, fy, gy1, -zf, -zw - 0.05, shd)
	for k in steps.size():
		var x0: float = float(steps[k][0])
		var x1: float = float(steps[k + 1][0]) if k + 1 < steps.size() else 0.0
		var ty: float = ey + float(steps[k][1])
		# above step k, between its half width and the next (narrower) step's: bronze to the head
		if x1 > 0.0:
			box(-x0, -x1, ty, gy1, -zf, -zw - 0.05, shd)
		if x1 > 0.0:
			box(x1, x0, ty, gy1, -zf, -zw - 0.05, shd)
		else:
			box(-x0, x0, ty, gy1, -zf, -zw - 0.05, shd)
	# the opening's dark reveal sides are the slabs' faces; at its back the warm depth: one pane,
	# brightest at the foot, fading out toward the stepped head
	var st := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.6, "top_dim": 0.95, "mullion": 0.0}
	var n := Vector3(0, 0, 1)
	wquad(Vector3(-ow, fy, zw), Vector3(ow, fy, zw), Vector3(ow, top, zw), Vector3(-ow, top, zw), n, st)
	# the bars: dark bronze, proud of the field, from the foot to the step above them
	var bw := Plan.GRILLE_BAR_W * 0.5
	var nb := Plan.GRILLE_BARS
	for i in nb:
		var x := lerpf(-ow, ow, (float(i) + 0.5) / float(nb))
		# (pass-5 fix round 2) every bar runs the field's full height, over the stepped head too: one
		# bronze screen in front of one light, not slots capped at their own heights (organ pipes)
		box(x - bw, x + bw, fy, gy1, -(zf + 0.18), -(zw + 0.02), sh("bronze"))
	# a stone bead round the bronze field (it frames the field off the reveal's back wall)
	var sb := sh("reveal")
	box(-hw - 0.25, hw + 0.25, gy0 - 0.25, gy0, -(zf + 0.1), -zb, sb)
	box(-hw - 0.25, -hw, gy0, gy1, -(zf + 0.1), -zb, sb)
	box(hw, hw + 0.25, gy0, gy1, -(zf + 0.1), -zb, sb)
	# no transoms: crossing bars made a lit grid (the row judge's note)


# -------------------------------------------------------------------------------------------
## ESTREL & CIE on a bronze plate over the doorway.
func _name() -> void:
	var py0: float = ey + float(Plan.NAME_PLATE[0])
	var py1: float = ey + float(Plan.NAME_PLATE[1])
	var hw := Plan.NAME_PLATE_W * 0.5
	box(-hw, hw, py0, py1, -(zb + 0.3), -zb, sh("bronze"))
	# a thin lit line framing the plate's foot (it reads as the plate's edge light)
	var z := zb + 0.32
	var n := Vector3(0, 0, 1)
	var line := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.7, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0}
	# (gate fix round 1) the line sits under "& CIE" (it crossed the letters' feet)
	wquad(Vector3(-hw + 0.3, py0 + 0.12, z), Vector3(hw - 0.3, py0 + 0.12, z), Vector3(hw - 0.3, py0 + 0.22, z), Vector3(-hw + 0.3, py0 + 0.22, z), n, line)
	var col := Plan.LIT_HOT
	var opts := {"o": 0.0}
	var big_base := py1 - 0.55 - Plan.NAME_H
	Letters.emit(b, "ESTREL", Vector3(0, big_base, z), n, Plan.NAME_H, col, opts)
	# "& CIE": the ampersand (drawn here) and CIE, centred together under ESTREL
	var h2 := Plan.NAME_H2
	var tr := Letters.TRACK * h2
	var aw := _amp_width(h2)
	var cw := Letters.width("CIE", h2)
	var gap := 0.42 * h2 + tr
	var total := aw + gap + cw
	var base2 := big_base - 0.3 - h2
	var polys: Array = []
	for poly: PackedVector2Array in _amp_shapes(h2):
		var moved := PackedVector2Array()
		for v in poly:
			moved.append(v + Vector2(-total * 0.5, 0.0))
		polys.append(moved)
	Letters._draw(b, polys, Vector3(0, base2, z), n, col, opts)
	Letters.emit(b, "CIE", Vector3(-total * 0.5 + aw + gap, base2, z), n, h2, col, {"o": 0.0, "align": "left"})


static func _amp_width(h: float) -> float:
	var s := Letters.SOLID_STROKE * h
	return float(AMP[0]) * (h - s) + s


## The ampersand as convex polygons (as press/letters.gd glyph_shapes, on its own grid).
static func _amp_shapes(h: float) -> Array:
	var s := Letters.SOLID_STROKE * h
	var sc := h - s
	var out: Array = []
	for i in range(1, AMP.size()):
		var pr: Array = AMP[i]
		if String(pr[0]) == "l":
			var p := Vector2(s * 0.5 + float(pr[1]) * sc, s * 0.5 + float(pr[2]) * sc)
			var q := Vector2(s * 0.5 + float(pr[3]) * sc, s * 0.5 + float(pr[4]) * sc)
			out.append(Letters._line_poly(p, q, s, h, float(pr[2]), float(pr[4])))
		else:
			var c := Vector2(s * 0.5 + float(pr[1]) * sc, s * 0.5 + float(pr[2]) * sc)
			var r := Vector2(float(pr[3]) * sc, float(pr[4]) * sc)
			var a0 := deg_to_rad(float(pr[5]))
			var a1 := deg_to_rad(float(pr[6]))
			var nseg := maxi(4, int(ceil(float(Letters.ARC_SEGS) * absf(a1 - a0) / TAU * 2.0)))
			var pts: Array = []
			var nrm: Array = []
			for j in nseg + 1:
				var t := lerpf(a0, a1, float(j) / float(nseg))
				pts.append(c + Vector2(r.x * cos(t), r.y * sin(t)))
				nrm.append(Vector2(r.y * cos(t), r.x * sin(t)).normalized())
			for j in nseg:
				var o0: Vector2 = pts[j] + nrm[j] * s * 0.5
				var o1: Vector2 = pts[j + 1] + nrm[j + 1] * s * 0.5
				var i1: Vector2 = pts[j + 1] - nrm[j + 1] * s * 0.5
				var i0: Vector2 = pts[j] - nrm[j] * s * 0.5
				out.append(PackedVector2Array([i0, o0, o1, i1]))
	return out


# -------------------------------------------------------------------------------------------
## The bronze canopy: slab, fascia, lit soffit, a lit line under the fascia, two tie rods.
func _canopy() -> void:
	var hw := Plan.CANOPY_W * 0.5
	var y0 := ey + Plan.CANOPY_Y
	var y1 := y0 + Plan.CANOPY_T
	var z1 := -Plan.BODY_D0 + Plan.CANOPY_OUT
	box(-hw, hw, y0, y1, -z1, -zb, sh("bronze"), true, true)
	# the fascia: deeper than the slab, a step proud of it all round the front
	var fy0 := y0 - 0.2
	var fy1 := fy0 + Plan.CANOPY_FASCIA
	box(-hw - 0.15, hw + 0.15, fy0, fy1, -(z1 + 0.15), -(z1 - 0.6), sh("bronze"))
	for s in [-1.0, 1.0]:
		var xa: float = s * (hw + 0.15)
		box(minf(xa, xa - s * 0.6), maxf(xa, xa - s * 0.6), fy0, fy1, -(z1 - 0.6), -(zb + 0.4), sh("bronze"))
	# the soffit: lit glass in three bays, brighter toward the door
	var sy := y0 - 0.03
	var soff := {"color": Plan.LIT, "cols": 3, "rows": 2, "bar": 0.05, "intensity": 0.62, "bottom_boost": 0.35, "top_dim": 0.35, "mullion": 0.35}
	wquad(Vector3(-hw + 0.7, sy, zb + 0.5), Vector3(hw - 0.7, sy, zb + 0.5), Vector3(hw - 0.7, sy, z1 - 0.7), Vector3(-hw + 0.7, sy, z1 - 0.7), Vector3.DOWN, soff)
	# the lit line under the fascia's front edge
	var lz := z1 + 0.17
	var line := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.75, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0}
	wquad(Vector3(-hw, fy0 + 0.1, lz), Vector3(hw, fy0 + 0.1, lz), Vector3(hw, fy0 + 0.3, lz), Vector3(-hw, fy0 + 0.3, lz), Vector3(0, 0, 1), line)
	# the two tie rods: from the fascia's top corners up and back to anchor plates beside the salon
	var ry := ey + Plan.ROD_TOP
	for s in [-1.0, 1.0]:
		var x: float = s * (hw - 0.5)
		beam(Vector3(x, fy1 - 0.2, z1 - 0.4), Vector3(x, ry, zb + 0.35), ROD_W, sh("bronze"))
		box(x - 0.55, x + 0.55, ry - 0.9, ry + 0.7, -(zb + 0.4), -zb, sh("bronze"))
		box(x - 0.45, x + 0.45, fy1, fy1 + 0.35, -(z1 - 0.1), -(z1 - 0.8), sh("bronze"))


## Two thin bronze bars over the salon window's whole height.
func _salon_bars() -> void:
	var y0 := ey + Plan.SALON_Y0
	var y1 := y0 + Plan.SALON_H
	for s in [-1.0, 1.0]:
		var x: float = s * Plan.SALON_BAR_X
		box(x - Plan.SALON_BAR_W * 0.5, x + Plan.SALON_BAR_W * 0.5, y0, y1, -(zb + 0.25), -(zb + 0.02), sh("bronze"))


# -------------------------------------------------------------------------------------------
## (pass 5) A DOOR VITRINE (the jeweller's case, in place of the pass-3 lamp standard): a stone
## plinth, a dark glass case in a thin bronze frame under a bronze cap, and inside it ONE object on
## a small plinth (a jewel on a bust), lit low and deep: a warm glow at the object, the glass dark.
func _case(s: float) -> void:
	var x := s * Plan.LAMP_X
	var d := Plan.LAMP_D
	var hx := Plan.CASE_HW
	var hd := Plan.CASE_HD
	var y0 := ey + Plan.CASE_PLINTH
	var y1 := y0 + Plan.CASE_GLASS
	box(x - hx - 0.1, x + hx + 0.1, ey, y0, d - hd - 0.1, d + hd + 0.1, sh("pier"), true, false)
	# the glass: dark on all four sides (glass shade), set 0.06 in from the frame
	var g := sh("glass")
	rect(Vector3(0, 0, -(d - hd)), Vector3(1, 0, 0), UP, x - hx, x + hx, y0, y1, Vector3(0, 0, 1), g)
	rect(Vector3(0, 0, -(d + hd)), Vector3(-1, 0, 0), UP, -(x + hx), -(x - hx), y0, y1, Vector3(0, 0, -1), g)
	_case_side(x + hx, d, hd, y0, y1, Vector3(1, 0, 0), g)
	_case_side(x - hx, d, hd, y0, y1, Vector3(-1, 0, 0), g)
	# the inner object (gate fix round 1: a silhouette, no glowing cube): ONE jewel on a dark bust on
	# a tall plinth, seen against a small dim glow deep in the case (painted on the glass's inside:
	# the glow pane, then the bust's dark shapes in front of it, then the jewel's bright facet)
	var z := -(d - hd) + 0.03
	var n := Vector3(0, 0, 1)
	var glow := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.5, "bottom_boost": 0.0, "top_dim": 0.85, "mullion": 0.0}
	wquad(Vector3(x - 0.42, y0 + 0.75, z), Vector3(x + 0.42, y0 + 0.75, z), Vector3(x + 0.42, y0 + 1.75, z), Vector3(x - 0.42, y0 + 1.75, z), n, glow)
	var dk := sh("deep")
	var zs := z + 0.02
	b.poly(PackedVector3Array([Vector3(x - 0.17, y0, zs), Vector3(x + 0.17, y0, zs), Vector3(x + 0.17, y0 + 0.86, zs), Vector3(x - 0.17, y0 + 0.86, zs)]), dk, n)
	b.poly(PackedVector3Array([Vector3(x - 0.36, y0 + 0.86, zs), Vector3(x + 0.36, y0 + 0.86, zs), Vector3(x + 0.22, y0 + 1.13, zs), Vector3(x - 0.22, y0 + 1.13, zs)]), dk, n)
	b.poly(PackedVector3Array([Vector3(x - 0.06, y0 + 1.12, zs), Vector3(x + 0.06, y0 + 1.12, zs), Vector3(x + 0.06, y0 + 1.24, zs), Vector3(x - 0.06, y0 + 1.24, zs)]), dk, n)
	var head := PackedVector3Array()
	for k in 8:
		var t := TAU * (float(k) + 0.5) / 8.0
		head.append(Vector3(x + cos(t) * 0.11, y0 + 1.36 + sin(t) * 0.14, zs))
	b.poly(head, dk, n)
	var jy := y0 + 1.0
	var jw := 0.07
	var jewel := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 1.0, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0}
	b._wtri(Vector3(x, jy - jw, zs + 0.02), Vector3(x + jw, jy, zs + 0.02), Vector3(x, jy + jw, zs + 0.02), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n,
		Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.0), Color(1, 1, 0, 1), Color(0, 0, 0, 0))
	b._wtri(Vector3(x, jy - jw, zs + 0.02), Vector3(x, jy + jw, zs + 0.02), Vector3(x - jw, jy, zs + 0.02), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n,
		Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.0), Color(1, 1, 0, 1), Color(0, 0, 0, 0))
	halo(Vector3(x, jy, zs + 0.1), 0.32, Plan.LIT_HOT, 0.35, 2.4)
	# the bronze frame: four corner posts, a base band and the cap
	var bz := sh("bronze")
	for cx in [x - hx, x + hx]:
		for cd in [d - hd, d + hd]:
			box(cx - 0.06, cx + 0.06, y0, y1, cd - 0.06, cd + 0.06, bz, false, false)
	box(x - hx - 0.08, x + hx + 0.08, y0 - 0.02, y0 + 0.14, d - hd - 0.08, d + hd + 0.08, bz, true, false)
	box(x - hx - 0.18, x + hx + 0.18, y1, y1 + Plan.CASE_CAP, d - hd - 0.18, d + hd + 0.18, bz)


func _case_side(x: float, d: float, hd: float, y0: float, y1: float, n: Vector3, g) -> void:
	var p0 := Vector3(x, 0, -(d + hd))
	if n.x > 0.0:
		rect(Vector3(x, 0, -(d - hd)), Vector3(0, 0, -1), UP, 0.0, 2.0 * hd, y0, y1, n, g)
	else:
		rect(p0, Vector3(0, 0, 1), UP, 0.0, 2.0 * hd, y0, y1, n, g)


# -------------------------------------------------------------------------------------------
## (pass 5) THE SALE EASEL on the threshold (lore): a bronze easel holding a dark board with
## tonight's sale in small lit letters: "TONIGHT / LOT 14 / MIDNIGHT" (the sapphire's lot).
func _easel() -> void:
	var x: float = Plan.EASEL[0]
	var d: float = Plan.EASEL[1]
	var hw := Plan.EASEL_W * 0.5
	var bz := sh("bronze")
	var yb := ey + 0.75
	var yt := ey + 2.55
	# two front legs and a back leg (slanted rods), a ledge for the board
	for sx in [-1.0, 1.0]:
		beam(Vector3(x + sx * (hw + 0.06), ey, -(d - 0.15)), Vector3(x + sx * (hw - 0.02), yt + 0.15, -(d + 0.12)), 0.08, bz)   # (fix round 2) at the board's edges, clear of the letters
	beam(Vector3(x, ey, -(d + 0.75)), Vector3(x, yt, -(d + 0.18)), 0.08, bz)
	box(x - hw, x + hw, yb - 0.08, yb, d - 0.12, d + 0.04, bz)
	# the board: dark, a thin bronze frame, tilted back a little (kept vertical: a flat face)
	box(x - hw + 0.05, x + hw - 0.05, yb, yt, d - 0.02, d + 0.06, sh("deep"))
	var z := -d + 0.03
	var n := Vector3(0, 0, 1)
	var col := Plan.LIT
	var h := Plan.EASEL_LETTER
	Letters.emit(b, "TONIGHT", Vector3(x, yt - 0.2 - h, z), n, h, col, {"o": 0.0})
	Letters.emit(b, "LOT 14", Vector3(x, yt - 0.75 - h * 1.4, z), n, h * 1.4, col, {"o": 0.0})
	Letters.emit(b, "MIDNIGHT", Vector3(x, yt - 1.45 - h, z), n, h, col, {"o": 0.0})
	halo(Vector3(x, (yb + yt) * 0.5, z + 0.3), 1.1, Plan.LIT, 0.12, 2.4)


# -------------------------------------------------------------------------------------------
## (pass 5) The figures' painted floor shadows (actors/door_people.gd stands them at Plan.FIGURES):
## a dark tapering strip from the feet away from the doorway behind them (as club/regions/gate.gd).
func _figure_shadows() -> void:
	var y := ey + 0.1
	var col := Plan.DEEP.darkened(0.3)
	for f in Plan.FIGURES:
		var x: float = f[0]
		var d: float = f[1]
		var src := Vector2(clampf(x, -2.5, 2.5), Plan.BODY_D0 + Plan.REVEAL * Plan.REVEALS + Plan.DOOR_DEEP)
		var dv := (Vector2(x, d) - src).normalized()
		var pv := Vector2(-dv.y, dv.x)
		var a := Vector2(x, d) + pv * 0.3
		var bb := Vector2(x, d) - pv * 0.3
		var c := Vector2(x, d) + dv * Plan.FIG_SHADOW - pv * 0.1
		var e := Vector2(x, d) + dv * Plan.FIG_SHADOW + pv * 0.1
		# (gate fix round 1) a soft painted shadow: dark at the feet, fading out toward its far end
		b.view_origin = Vector3(x, y + 1000.0, -d)
		var c0 := Color(col.r, col.g, col.b, 0.85)
		var c1 := Color(col.r, col.g, col.b, 0.0)
		b.overlay_poly(PackedVector3Array([Vector3(a.x, y, -a.y), Vector3(bb.x, y, -bb.y), Vector3(c.x, y, -c.y), Vector3(e.x, y, -e.y)]), [c0, c0, c1, c1], 1.0, 0.0)


## A newel at one end of the car's opening in the canyon parapet, with a small marker lamp.
func _newel(s: float) -> void:
	var xa := s * Plan.OPENING_HW
	var xb := s * (Plan.OPENING_HW + Plan.NEWEL_W)
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var d0 := -Plan.HALF_BOX
	var d1 := d0 + Plan.NEWEL_W
	box(x0, x1, ey, ey + Plan.NEWEL_H, d0, d1, sh("pier"), true, false)
	var xm := (x0 + x1) * 0.5
	var dm := (d0 + d1) * 0.5
	var y0 := ey + Plan.NEWEL_H
	var y1 := y0 + 0.45
	var pane := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.9, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.0}
	var h := 0.32
	for f in [[Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1)]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var c := Vector3(xm, 0, -dm) + n * h
		wquad(c - u * h + UP * y0, c + u * h + UP * y0, c + u * h + UP * y1, c - u * h + UP * y1, n, pane)
	box(xm - 0.45, xm + 0.45, y1, y1 + 0.18, dm - 0.45, dm + 0.45, sh("bronze"))
	halo(Vector3(xm, (y0 + y1) * 0.5, -dm), 1.2, Plan.LIT, 0.35, 2.4)


## A stone planter with a dark clipped mass, filling the deck between the landing and a vitrine.
func _planter(s: float) -> void:
	var xa: float = s * float(Plan.PLANTER[0])
	var xb: float = s * float(Plan.PLANTER[1])
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var d0: float = Plan.PLANTER[2]
	var d1: float = Plan.PLANTER[3]
	box(x0, x1, ey, ey + Plan.PLANTER_H, d0, d1, sh("pier"), true, false)
	box(x0 - 0.15, x1 + 0.15, ey + Plan.PLANTER_H - 0.25, ey + Plan.PLANTER_H, d0 - 0.15, d1 + 0.15, sh("pier"))
	box(x0 + 0.5, x1 - 0.5, ey + Plan.PLANTER_H, ey + Plan.HEDGE_H, d0 + 0.5, d1 - 0.5, sh("deep"), true, false)


# -------------------------------------------------------------------------------------------
## The lift's L4 stop: a bronze head plate with a lit line under it and a small lamp on each cheek.
func _lift_stop() -> void:
	var xf := Plan.HALF_BOX + Plan.LIFT_CHEEK_OUT
	var hy := ey + Plan.LIFT_DOOR_H
	var lamp := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.85, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.0}
	var line := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.7, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0}
	var n := Vector3(1, 0, 0)
	for sd in [-1.0, 1.0]:
		var da: float = sd * Plan.LIFT_W * 0.5
		var db: float = sd * (Plan.LIFT_W * 0.5 + Plan.LIFT_CHEEK_W)
		var d0 := minf(da, db)
		var d1 := maxf(da, db)
		box(xf - 0.05, xf + 0.25, hy, hy + 0.7, d0, d1, sh("bronze"))
		var x := xf + 0.27
		wquad(Vector3(x, hy - 0.16, -d0), Vector3(x, hy - 0.16, -d1), Vector3(x, hy - 0.02, -d1), Vector3(x, hy - 0.02, -d0), n, line)
		var dc := (d0 + d1) * 0.5
		box(xf - 0.05, xf + 0.1, ey + 1.6, ey + 3.2, dc - 0.5, dc + 0.5, sh("bronze"))
		var x2 := xf + 0.12
		wquad(Vector3(x2, ey + 1.85, -(dc - 0.3)), Vector3(x2, ey + 1.85, -(dc + 0.3)), Vector3(x2, ey + 2.95, -(dc + 0.3)), Vector3(x2, ey + 2.95, -(dc - 0.3)), n, lamp)


# -------------------------------------------------------------------------------------------
## (pass-5 gate fix round 1) THE PAVING JOINTS: thin lines of a lighter slate running along the axis
## from the canyon edge to the door plane (inside each reveal only where its floor reaches), so the
## landing reads as paving leading to the door even where no light falls. Lit like the floor.
func _joints() -> void:
	var y := ey + 0.07
	var o := Vector3(0, y, 0)
	var fx := Vector3(1, 0, 0)
	var fz := Vector3(0, 0, 1)
	var hw := Plan.JOINT_W * 0.5
	var zp := Plan.HALF_BOX - Plan.PARAPET_T
	for jx in Plan.JOINT_X:
		for sx in [-1.0, 1.0]:
			var x: float = sx * float(jx)
			if absf(x) < float(Plan.PLANTER[0]) - 0.1:
				rect(o, fx, fz, x - hw, x + hw, -Plan.BODY_D0, zp, UP, sh("joint"))
			for k in Plan.REVEALS:
				var rw := Plan.FRAME_W * 0.5 - Plan.REVEAL * k
				if absf(x) < rw - 0.1:
					var z1 := -Plan.BODY_D0 - Plan.REVEAL * k
					rect(o, fx, fz, x - hw, x + hw, z1 - Plan.REVEAL, z1, UP, sh("joint"))
	# the frame's front edge: one lighter stone line across the paving (the threshold's step)
	rect(o, fx, fz, -float(Plan.PLANTER[0]), float(Plan.PLANTER[0]), -Plan.BODY_D0 + 0.05, -Plan.BODY_D0 + 0.35, UP, sh("joint"))
	# (pass-5 fix round 2) cross joints every JOINT_CROSS m: the landing reads as laid slabs in
	# perspective from eye height, not one dark slab (no light added)
	var xw := float(Plan.PLANTER[0]) - 0.1
	var z := -Plan.BODY_D0 + Plan.JOINT_CROSS
	while z < zp - 0.6:
		rect(o, fx, fz, -xw, xw, z - hw, z + hw, UP, sh("joint"))
		z += Plan.JOINT_CROSS


## (pass-5 gate fix round 1) A low marker BOLLARD beside the landing: a stone post, a small lamp
## head of four lit panes under a bronze cap, a small halo, and a small warm pool on the paving
## round its foot (painted, BOLLARD_POOL m; the paving between the pools stays slate).
func _bollard(x: float, d: float) -> void:
	var hw := Plan.BOLLARD_W * 0.5
	var y1 := ey + Plan.BOLLARD_H
	box(x - hw, x + hw, ey, y1, d - hw, d + hw, sh("bronze"), true, false)
	var pane := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.85, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.0}
	var ly0 := y1 + 0.02
	var ly1 := y1 + 0.24
	var h := 0.17
	for f in [[Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1)]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var c := Vector3(x, 0, -d) + n * h
		wquad(c - u * h + UP * ly0, c + u * h + UP * ly0, c + u * h + UP * ly1, c - u * h + UP * ly1, n, pane)
	box(x - 0.22, x + 0.22, ly1, ly1 + 0.09, d - 0.22, d + 0.22, sh("bronze"))
	halo(Vector3(x, (ly0 + ly1) * 0.5, -d), 0.55, Plan.LIT, 0.3, 2.4)
	# the pool: a fan, warm at the post, clear at BOLLARD_POOL
	var py := ey + 0.09
	var hot := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.26)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	b.view_origin = Vector3(x, py + 1000.0, -d)
	var r := Plan.BOLLARD_POOL
	var seg := 16
	for k in seg:
		var a0 := TAU * float(k) / float(seg)
		var a1 := TAU * float(k + 1) / float(seg)
		b.overlay_poly(PackedVector3Array([Vector3(x, py, -d), Vector3(x + cos(a0) * r, py, -d + sin(a0) * r), Vector3(x + cos(a1) * r, py, -d + sin(a1) * r)]),
			[hot, clear, clear], 1.0, 0.0)


## (pass-5 gate fix round 1) A bronze hand rail on every terrace parapet (the same plan line as the
## parapets and their blockers): a rail RAIL_UP above the stone on short posts, joined at the corners,
## ending in the newels at the car's opening.
func _rails() -> void:
	var y0 := ey + Plan.PARAPET_H
	var y1 := y0 + Plan.RAIL_UP
	var hb := Plan.HALF_BOX
	var hx := hb - Plan.CHAMF_BOX
	var c := Plan.PARAPET_T * 0.5
	var dz := Plan.BODY_D0 + Plan.CHAMF_BODY
	var k := c * (sqrt(2.0) - 1.0)          ## the inset corner of two centre lines meeting at 135 deg
	var runs: Array = []
	for s in [-1.0, 1.0]:
		var xo: float = s * (Plan.OPENING_HW + Plan.NEWEL_W)
		var xc: float = s * (hx - k)
		var xs: float = s * (hb - c)
		runs.append([Vector2(xo, -hb + c), Vector2(xc, -hb + c)])                       # canyon edge
		runs.append([Vector2(xc, -hb + c), Vector2(xs, -hb + Plan.CHAMF_BOX + k)])      # chamfer
		runs.append([Vector2(xs, -hb + Plan.CHAMF_BOX + k), Vector2(xs, dz)])           # short side
	var bz := sh("bronze")
	for r in runs:
		var a: Vector2 = r[0]
		var e: Vector2 = r[1]
		var pa := Vector3(a.x, y1, -a.y)
		var pe := Vector3(e.x, y1, -e.y)
		beam(pa, pe, 0.09, bz)
		var l := (pe - pa).length()
		var np := maxi(1, int(round(l / Plan.RAIL_POST)))
		for i in np + 1:
			var p := pa.lerp(pe, float(i) / float(np))
			beam(Vector3(p.x, y0 - 0.02, p.z), Vector3(p.x, y1, p.z), 0.06, bz)
