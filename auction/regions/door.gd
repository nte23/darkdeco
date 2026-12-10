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
##   - TWO LAMP STANDARDS before the frame (LAMP_X, LAMP_D): plinth, post, lantern, small halo.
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
const AMP := [0.66,
	["a", 0.25, 0.77, 0.15, 0.2, -60.0, 240.0],
	["l", 0.325, 0.587, 0.07, 0.36],
	["a", 0.26, 0.25, 0.24, 0.25, 150.0, 380.0],
	["l", 0.175, 0.587, 0.62, 0.0],
	["l", 0.49, 0.335, 0.66, 0.335]]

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
		_lamp(s)
		_newel(s)
		_planter(s)
	_lift_stop()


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
## (gate fix) THE STEPPED GRILLE between the doorway and the name plate: a dark bronze field with
## five tall lights whose tops step up to the axis (the stepped frame's motif, rising to the name),
## crossed by two bronze transoms.
func _grille() -> void:
	var hw: float = Plan.GRILLE[0]
	var gy0: float = ey + float(Plan.GRILLE[1])
	var gy1: float = ey + float(Plan.GRILLE[2])
	box(-hw, hw, gy0, gy1, -(zb + 0.2), -zb, sh("bronze"))
	var z := zb + 0.22
	var n := Vector3(0, 0, 1)
	var st := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.62, "bottom_boost": -0.3, "top_dim": -0.15, "mullion": 0.1}
	var lw := Plan.GRILLE_LIGHT_W * 0.5
	var fy := ey + Plan.GRILLE_FOOT
	for l in Plan.GRILLE_LIGHTS:
		var x: float = l[0]
		var ty: float = ey + float(l[1])
		wquad(Vector3(x - lw, fy, z), Vector3(x + lw, fy, z), Vector3(x + lw, ty, z), Vector3(x - lw, ty, z), n, st)
		# a bronze cap over each light, stepping with it
		box(x - lw - 0.15, x + lw + 0.15, ty, ty + 0.3, -(zb + 0.38), -(zb + 0.18), sh("bronze"))
	for ty in [ey + 6.9, ey + 8.1]:
		box(-hw + 0.4, hw - 0.4, ty, ty + 0.22, -(zb + 0.36), -(zb + 0.18), sh("bronze"))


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
	wquad(Vector3(-hw + 0.3, py0 + 0.25, z), Vector3(hw - 0.3, py0 + 0.25, z), Vector3(hw - 0.3, py0 + 0.37, z), Vector3(-hw + 0.3, py0 + 0.37, z), n, line)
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
	var base2 := big_base - 0.45 - h2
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
## A lamp standard: stone plinth, bronze post, a lantern of four lit panes, cap, small halo.
func _lamp(s: float) -> void:
	var x := s * Plan.LAMP_X
	var z := -Plan.LAMP_D
	var d := Plan.LAMP_D
	box(x - 0.8, x + 0.8, ey, ey + 1.1, d - 0.8, d + 0.8, sh("pier"), true, false)
	box(x - 0.95, x + 0.95, ey + 1.1, ey + 1.35, d - 0.95, d + 0.95, sh("pier"))
	var ly := ey + Plan.LAMP_H
	box(x - 0.16, x + 0.16, ey + 1.35, ly - 0.95, d - 0.16, d + 0.16, sh("bronze"))
	box(x - 0.55, x + 0.55, ly - 0.95, ly - 0.8, d - 0.55, d + 0.55, sh("bronze"))
	box(x - 0.62, x + 0.62, ly + 0.8, ly + 1.05, d - 0.62, d + 0.62, sh("bronze"))
	box(x - 0.3, x + 0.3, ly + 1.05, ly + 1.35, d - 0.3, d + 0.3, sh("bronze"))
	var pane := {"color": Plan.LIT_HOT, "cols": 1, "rows": 2, "bar": 0.05, "intensity": 0.95, "bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.3}
	var h := 0.45
	var y0 := ly - 0.8
	var y1 := ly + 0.8
	for f in [[Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1)]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var c := Vector3(x, 0, z) + n * h
		wquad(c - u * h + UP * y0, c + u * h + UP * y0, c + u * h + UP * y1, c - u * h + UP * y1, n, pane)
	halo(Vector3(x, ly, z), 2.4, Plan.LIT, 0.32, 2.4)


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
