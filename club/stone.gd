extends RefCounted
## THE QUORUM: the shared paint of every part (regions/foot.gd, block.gd, top.gd extend this).
## The material ids of the cell solids (club/solid.gd), the painted-light sources (all of them,
## so a source near a seam lights both parts the same), the stone colour, the cornice's painted
## shadow, the recess darkening and two helpers (_edges, _fbox). Pass 2 split it out of the old
## regions/massing.gd.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z; installed
## facing world EAST).

const Plan = preload("res://club/plan.gd")
const Solid = preload("res://club/solid.gd")
const Light = preload("res://tower/light.gd")

## material ids of the cell grids
const STONE := 1
const PIER := 2
const EDGE := 3
const DARK := 4
const GLOW := 5        ## the loggia's back wall: warm LOW, falling to dark at the top
const HOT := 6         ## the court's door and glass column
const SKY_GLASS := 7   ## the roof lantern's glass, dim
const ROOF_A := 8      ## the roof planes facing north / south (DEEP) ...
const ROOF_B := 9      ## ... and east / west (a step lighter)
const HIP := 10        ## the hip lines
const GLASS := 11      ## dark window glass (the library runs)
const LIT_GLASS := 12  ## the one dimly lit stretch of a library run
const SHOP := 13       ## the tobacconist's lit back wall (L2)
const GALLERY := 14    ## the loggia's unlit inner stone (soffit, end walls): DEEP, lit by the glow
const COLUMN := 15     ## the loggia's columns: dark silhouettes before the glow
const LIP := 16        ## the cornice's top lip: the thin light line that draws the cap

const EDGE_W := 0.9
const EDGE_O := 0.08
const EDGE_MIX := 0.45
const SHADOW_H := 24.0   ## the cornice's painted shadow on the wall under it

var b
var srcs: Array = []


## Every painted source of the building (cheap: a handful of rectangles).
func _sources() -> void:
	srcs = []
	var y0 := Plan.loggia_floor_y()
	var back := -Plan.HALF_A + Plan.LOGGIA_DEPTH
	var gh := Plan.LOGGIA_GLOW_H
	# THE LOGGIA: its back walls glow LOW (a band GLOW_H tall over the floor), so the floor, the
	# columns' backs, the piers' jambs and the gallery's lower end walls take the light; the
	# soffit and the upper back wall stay dark: a shadowed gallery with a warm depth.
	for f in Plan.loggia_lit_spans():
		var sp: Array = f
		if sp[0] == "front":
			srcs.append(Light.area(Vector3((float(sp[1]) + float(sp[2])) * 0.5, y0 + gh * 0.5, -back), Vector3(0, 0, 1),
				Vector3((float(sp[2]) - float(sp[1])) * 0.5, 0, 0), Vector3(0, gh * 0.5, 0), 1.5, 7.0, Vector2(1, 0)))
		else:
			srcs.append(Light.area(Vector3(back, y0 + gh * 0.5, -(float(sp[1]) + float(sp[2])) * 0.5), Vector3(-1, 0, 0),
				Vector3(0, 0, (float(sp[2]) - float(sp[1])) * 0.5), Vector3(0, gh * 0.5, 0), 1.5, 7.0, Vector2(1, 0)))
	# the court: the members' door (6 x 12) and, above it, the glass column (6 x 30)
	var g := Plan.gate_y()
	var cd1 := Plan.court_d1()
	srcs.append(Light.area(Vector3(0, g + Plan.DOOR.y * 0.5, -cd1), Vector3(0, 0, 1),
		Vector3(Plan.DOOR.x * 0.5, 0, 0), Vector3(0, Plan.DOOR.y * 0.5, 0), 0.5, 9.0))
	var cy := Plan.column_y0()
	srcs.append(Light.area(Vector3(0, cy + Plan.COLUMN.y * 0.5, -cd1), Vector3(0, 0, 1),
		Vector3(Plan.COLUMN.x * 0.5, 0, 0), Vector3(0, Plan.COLUMN.y * 0.5, 0), 1.4, 12.0, Vector2(0, 0.6)))
	# the tobacconist's lit shop front (L2)
	var s := Plan.shop_y()
	srcs.append(Light.area(Vector3((Plan.SHOP_X.x + Plan.SHOP_X.y) * 0.5, s + Plan.SHOP_H * 0.5, Plan.HALF_A - Plan.SHOP_DEPTH),
		Vector3(0, 0, 1), Vector3((Plan.SHOP_X.y - Plan.SHOP_X.x) * 0.5, 0, 0), Vector3(0, Plan.SHOP_H * 0.5, 0), 1.0, 5.0))
	# the library's one lit stretch (east face, dim)
	var lr: Rect2 = Plan.library_lit()
	var o := Plan.HALF_A - Plan.LIB_DEPTH
	srcs.append(Light.area(Vector3(o, lr.position.y + lr.size.y * 0.5, -(lr.position.x + lr.size.x * 0.5)), Vector3(1, 0, 0),
		Vector3(0, 0, lr.size.x * 0.5), Vector3(0, lr.size.y * 0.5, 0), 0.8, 4.0, Vector2(0, 1)))


## Edge strips on the four corners of a square of half width h.
func _edges(s, h: float, y0: float, y1: float) -> void:
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (h - EDGE_W)
			var xb: float = sx * (h + EDGE_O)
			var da: float = sd * (h - EDGE_W)
			var db: float = sd * (h + EDGE_O)
			s.add(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), EDGE)


## A box in a face's frame (face 0 north, 1 south, 2 east, 3 west): t along the face (x for
## north / south, d for east / west), o out from the centre.
func _fbox(s, face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, mat: int) -> void:
	match face:
		0: s.add(t0, t1, y0, y1, o0, o1, mat)
		1: s.add(t0, t1, y0, y1, -o1, -o0, mat)
		2: s.add(o0, o1, y0, y1, t0, t1, mat)
		_: s.add(-o1, -o0, y0, y1, t0, t1, mat)


## The flue channel between y0 and y1: three broad flutes (two grooves), shared with part TOP.
func _flue(s, h: float, y0: float, y1: float) -> void:
	var fw := Plan.FLUE_W * 0.5
	s.add(-fw, fw, y0, y1, h - 0.5, h + Plan.FLUE_OUT, PIER)
	for gx in Plan.flue_grooves():
		var x: float = gx
		s.add(x - Plan.FLUE_GROOVE * 0.5, x + Plan.FLUE_GROOVE * 0.5, y0, y1, h + Plan.FLUE_OUT - Plan.FLUE_GROOVE_D, h + Plan.FLUE_OUT + 0.1, 0)


## The colour of a material at point p with outward normal n (no fog in the design scene).
func col(p: Vector3, n: Vector3, mat: int) -> Color:
	match mat:
		EDGE:
			if absf(n.y) > 0.8:
				return Plan.DEEP
			return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)
		LIP:
			if absf(n.y) > 0.8:
				return Plan.DEEP
			return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.6)
		DARK:
			return Plan.DEEP.darkened(0.15)
		GLOW:
			# warm at the floor, through amber to a dark warm brown at the top of the gallery
			var t := clampf((p.y - Plan.loggia_floor_y()) / Plan.LOGGIA_GLOW_H, 0.0, 3.0)
			if t <= 1.0:
				return Plan.LIT_HOT.lerp(Plan.LIT, 0.25 + 0.6 * t)
			return Plan.LIT.lerp(Plan.GLOW_DARK, smoothstep(1.0, 1.7, t))
		SHOP:
			var ts := clampf((p.y - Plan.shop_y()) / Plan.SHOP_H, 0.0, 1.0)
			return Plan.LIT_HOT.lerp(Plan.LIT, 0.35 + 0.5 * ts)
		HOT:
			return Plan.LIT_HOT
		SKY_GLASS:
			return Plan.DEEP.lerp(Plan.LIT, 0.14 if n.y > 0.5 else 0.34)
		ROOF_A:
			return Plan.DEEP
		ROOF_B:
			return Plan.DEEP.lerp(Plan.TEAL, 0.12)
		HIP:
			return Plan.DEEP.lerp(Plan.EDGE, 0.22)
		GLASS:
			return Plan.GLASS_DARK
		LIT_GLASS:
			var tg := clampf((p.y - Plan.library_lit().position.y) / Plan.library_lit().size.y, 0.0, 1.0)
			return Plan.LIT.lerp(Plan.GLASS_DARK, 0.15 + 0.55 * tg)
		GALLERY:
			return Light.lit(Plan.DEEP.lerp(Plan.WALL, 0.25), p, n, srcs)
		COLUMN:
			return Light.lit(Plan.DEEP.lerp(Plan.PIER, 0.35), p, n, srcs, 0.6)
		PIER:
			return Light.lit(_shadow(Plan.stone_col(Plan.PIER, p, n), p, n, 0.6), p, n, srcs)
		_:
			return Light.lit(_shadow(_recess(Plan.stone_col(Plan.wall_base(n), p, n), p, n), p, n, 0.85), p, n, srcs)


## The cornice's painted shadow: the stone just under the cornice darkens toward it, so the
## overhang reads as one giant shadow line from every side (k: how dark at the top).
func _shadow(c: Color, p: Vector3, n: Vector3, k: float) -> Color:
	if absf(n.y) > 0.5:
		return c
	var y1 := Plan.cornice_y0()
	if p.y > y1 + 0.01:
		return c
	var t := smoothstep(y1 - SHADOW_H, y1, p.y)
	return c.lerp(Plan.DEEP, k * t) if t > 0.0 else c


## Stone that stands back from the block's face (the reveals, the court, the galleries, the
## slots, the niche) is a step darker, deeper behind, so a recess reads as a recess before any light.
func _recess(c: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return c
	if p.y < Plan.foot_y1() - 0.01:
		return c
	var h := Plan.HALF_A
	var back := 0.0
	if absf(n.z) > 0.5:
		back = h - absf(p.z) if signf(p.z) == signf(n.z) else 0.0
	elif absf(n.x) > 0.5:
		back = h - absf(p.x) if signf(p.x) == signf(n.x) else 0.0
	if back <= 0.3:
		# faces looking across a recess (jambs, gallery ends): judge by how deep in they are
		var dz := h - absf(p.z)
		var dx := h - absf(p.x)
		back = minf(dz, dx) if absf(n.x) > 0.5 and dz < 30.0 else back
		back = minf(dz, dx) if absf(n.z) > 0.5 and dx < 30.0 and back <= 0.3 else back
		if back <= 0.3:
			return c
	return c.lerp(Plan.DEEP, clampf(0.18 + back * 0.025, 0.0, 0.45))
