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
const BRONZE := 17     ## pass 3: dark bronze (door leaves, grilles, rails, lamp standards, the medallion)
const FLOOR := 18      ## pass 3: the court's and the apron's floor (faces looking up)
const LOBBY := 19      ## pass 5 fix round: the lit lobby pocket behind the ajar leaf
const LPIER := 20      ## pass 5 fix round 2: the loggia's piers between the openings (shadowed, one dark band with the slots)
const BRONZE_COL := Color("#1a1815")
const FLOOR_COL := Color("#1b262c")   ## pass 5: the walked L4 floors' unlit slate (between DEEP and WALL)

const EDGE_W := 1.3          ## pass 5: 0.9 -> 1.3 (the corners' light line reads at 400 m)
const EDGE_O := 0.08
const EDGE_MIX := 0.55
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
		var gk: float = 1.9 * float(sp[3])
		if sp[0] == "front":
			srcs.append(Light.area(Vector3((float(sp[1]) + float(sp[2])) * 0.5, y0 + gh * 0.5, -back), Vector3(0, 0, 1),
				Vector3((float(sp[2]) - float(sp[1])) * 0.5, 0, 0), Vector3(0, gh * 0.5, 0), gk, 8.0, Vector2(1, 0)))
		else:
			srcs.append(Light.area(Vector3(back, y0 + gh * 0.5, -(float(sp[1]) + float(sp[2])) * 0.5), Vector3(-1, 0, 0),
				Vector3(0, 0, (float(sp[2]) - float(sp[1])) * 0.5), Vector3(0, gh * 0.5, 0), gk, 8.0, Vector2(1, 0)))
	# THE RICH DOOR (pass 3, regions/gate.gd): the lobby's light through the transom and the two
	# sidelights (the leaves are dark), the canopy's lit soffit over the threshold, the pair of
	# door lamps, the glass column above; the grilles' glow on the court's side walls; the two
	# torcheres on the apron; the medallion's uplight; the lift door's fanlight at L4.
	var g := Plan.gate_y()
	var cd1 := Plan.court_d1()
	var tr := Plan.TRANSOM
	srcs.append(Light.area(Vector3(0, g + (tr.x + tr.y) * 0.5, -(cd1 - 0.1)), Vector3(0, 0, 1),
		Vector3(Plan.DOOR.x * 0.5, 0, 0), Vector3(0, (tr.y - tr.x) * 0.5, 0), 0.45, 4.5, Vector2.ZERO, 1.6))
	for sx in [-1.0, 1.0]:
		var sl := Plan.SIDELIGHT
		srcs.append(Light.area(Vector3(sx * (sl.x + sl.y) * 0.5, g + Plan.LEAF_H * 0.5, -(cd1 - 0.1)), Vector3(0, 0, 1),
			Vector3((sl.y - sl.x) * 0.5, 0, 0), Vector3(0, Plan.LEAF_H * 0.5, 0), 0.8, 4.5, Vector2(0, 0.7), 2.0))
		srcs.append(Light.area(Vector3(sx * Plan.DOOR_LAMP.x, g + Plan.DOOR_LAMP.z + 0.8, -(cd1 - Plan.DOOR_LAMP.y)), Vector3(0, 0, 1),
			Vector3(0.45, 0, 0), Vector3(0, 0.8, 0), 0.7, 2.8, Vector2.ZERO, 0.15))
		# the grille's glow behind the bars on the court's side wall (it shines across the court)
		var gr := Plan.GRILLE
		var cw := Plan.COURT_W * 0.5
		# pass 5 fix round: only the grille's foot (y + 0.5 .. 4.5), half as strong (it read as a lit cage)
		srcs.append(Light.area(Vector3(sx * (cw - 0.1), g + 2.5, -(Plan.court_d0() + (gr.x + gr.y) * 0.5)), Vector3(-sx, 0, 0),
			Vector3(0, 0, (gr.y - gr.x) * 0.5), Vector3(0, 2.0, 0), 0.1, 3.0, Vector2(0.6, 0)))
		# the torchere on the apron's front corner, shining back onto the portal and the apron
		var tc := Plan.TORCH
		srcs.append(Light.area(Vector3(sx * tc.x, g + tc.z + 1.3, -(-Plan.HALF_A - Plan.APRON_OUT + tc.y)), Vector3(0, 0, -1),
			Vector3(0.7, 0, 0), Vector3(0, 1.3, 0), 1.0, 7.0, Vector2.ZERO, 0.12))
	var cp := Plan.CANOPY
	srcs.append(Light.area(Vector3(0, g + cp.z - 0.05, -(cd1 - cp.y * 0.5)), Vector3(0, -1, 0),
		Vector3(cp.x - 0.5, 0, 0), Vector3(0, 0, cp.y * 0.5 - 0.4), 0.55, 5.0))
	var cy := Plan.column_y0()
	srcs.append(Light.area(Vector3(0, cy + 2.25, -(cd1 - 0.1)), Vector3(0, 0, 1),
		Vector3(Plan.COLUMN.x * 0.5, 0, 0), Vector3(0, 2.25, 0), 0.45, 5.0, Vector2(0, 0.6), 2.6))
	# the medallion's uplight: a small hidden lamp on the band's lower edge, shining up
	srcs.append(Light.area(Vector3(0, Plan.band_y0() - 2.6, -(-Plan.HALF_A - Plan.BAND_OUT - Plan.MEDALLION_T - 1.2)), Vector3(0, 1, 0),
		Vector3(2.0, 0, 0), Vector3(0, 0, 0.6), 0.9, 5.0, Vector2.ZERO, 0.3))
	# the lift's door at L4 (east face): its fanlight under the lintel
	var dc := (Plan.LIFT_D.x + Plan.LIFT_D.y) * 0.5
	srcs.append(Light.area(Vector3(Plan.HALF_A + Plan.LIFT_FRAME.y + 0.1, g + Plan.LIFT_FRAME.z - 1.4, -dc), Vector3(1, 0, 0),
		Vector3(0, 0, (Plan.LIFT_D.y - Plan.LIFT_D.x) * 0.5 - 1.0), Vector3(0, 0.6, 0), 0.8, 4.5))
	# the tobacconist's lit shop front (L2)
	var s := Plan.shop_y()
	srcs.append(Light.area(Vector3((Plan.SHOP_X.x + Plan.SHOP_X.y) * 0.5, s + Plan.SHOP_H * 0.5, Plan.HALF_A - Plan.SHOP_DEPTH),
		Vector3(0, 0, 1), Vector3((Plan.SHOP_X.y - Plan.SHOP_X.x) * 0.5, 0, 0), Vector3(0, Plan.SHOP_H * 0.5, 0), 1.0, 5.0))
	# the library's one lit stretch (east face, dim)
	var lr: Rect2 = Plan.library_lit()
	var o := Plan.HALF_A - Plan.LIB_DEPTH
	srcs.append(Light.area(Vector3(o, lr.position.y + lr.size.y * 0.5, -(lr.position.x + lr.size.x * 0.5)), Vector3(1, 0, 0),
		Vector3(0, 0, lr.size.x * 0.5), Vector3(0, lr.size.y * 0.5, 0), 0.8, 4.0, Vector2(0, 1)))
	# cull spheres: a source's light ends by Light.CUT_B reaches from its nearest point
	_sc = []
	_sr2 = []
	for sd: Dictionary in srcs:
		var hu: Vector3 = sd["u"]
		var hv: Vector3 = sd["v"]
		var r: float = TCUT_B * float(sd["r"]) + hu.length() + hv.length()
		_sc.append(sd["c"])
		_sr2.append(r * r)


var _sc: Array = []
var _sr2: Array = []


## Light.lit with only the sources whose light can reach p (the rest cost nothing).
func _lit(base: Color, p: Vector3, n: Vector3, gain := 1.0) -> Color:
	var near: Array = []
	for i in _sc.size():
		if p.distance_squared_to(_sc[i]) < float(_sr2[i]):
			near.append(srcs[i])
	if near.is_empty():
		return base
	return Light.add(base, _k(near, p, n) * gain)


## pass 5: painted light that really ENDS near its source (Light.k_at's shape, but cut between
## TCUT_A and TCUT_B reaches instead of 2.5 .. 4.5): hottest at the threshold and inside the lamps'
## halos, gone within ~8-12 m on a floor and a few metres on a wall; stone beyond stays slate.
const TCUT_A := 1.2
const TCUT_B := 2.3


static func _k(near: Array, p: Vector3, n: Vector3) -> float:
	var k := 0.0
	for s: Dictionary in near:
		var c: Vector3 = s["c"]
		var sn: Vector3 = s["n"]
		var d := p - c
		if d.dot(sn) <= 0.0:
			continue
		var hu: Vector3 = s["u"]
		var hv: Vector3 = s["v"]
		var lu := hu.length()
		var lv := hv.length()
		var au := Vector3.ZERO if lu < 1e-6 else hu / lu
		var av := Vector3.ZERO if lv < 1e-6 else hv / lv
		var a := clampf(d.dot(au), -lu, lu)
		var bb := clampf(d.dot(av), -lv, lv)
		var q := c + au * a + av * bb
		var core: Vector2 = s["core"]
		var qd := c + au * (a * core.x) + av * (bb * core.y)
		var dist := maxf((q - p).length(), 0.05)
		var l := qd - p
		var ll := l.length()
		if ll < 1e-4:
			continue
		l /= ll
		var em := clampf(-l.dot(sn), 0.0, 1.0)
		if em <= 0.0:
			continue
		var facing := clampf((n.dot(l) + Light.WRAP) / (1.0 + Light.WRAP), 0.0, 1.0)
		if facing <= 0.0:
			continue
		var r: float = s["r"]
		var att := 1.0 / (1.0 + (dist / r) * (dist / r))
		att *= att * (1.0 - smoothstep(TCUT_A * r, TCUT_B * r, dist))
		k += float(s["i"]) * facing * pow(em, float(s["ep"])) * att
	return k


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
			# gate fix round: a SOFT rise over the lowest quarter of the opening, no hard top edge,
			# near-black above (the openings read as deep slots), and each opening at its own
			# strength (Plan.loggia_lit_spans) so the row is one warm depth, not equal dots
			var t := clampf((p.y - Plan.loggia_floor_y()) / Plan.LOGGIA_GLOW_H, 0.0, 4.0)
			var black := Plan.DEEP.darkened(0.3)
			var c := Plan.LIT_HOT.lerp(Plan.LIT, 0.3 + 0.5 * minf(t, 1.0))
			# fix round 2: the warm base holds over the lowest ~6.5 m (0.3 -> 0.6), so it clears the sill
			# seen from below at 375 m as one soft low band per opening, not a glint at its foot
			c = c.lerp(Plan.GLOW_DARK, smoothstep(0.6, 1.6, t))
			c = c.lerp(black, smoothstep(1.3, 2.0, t))   # fix round: near-black by ~21 m (was 29)
			return c.lerp(black, (1.0 - _glow_k(p)) * 0.8)
		SHOP:
			var ts := clampf((p.y - Plan.shop_y()) / Plan.SHOP_H, 0.0, 1.0)
			return Plan.LIT_HOT.lerp(Plan.LIT, 0.35 + 0.5 * ts)
		HOT:
			return Plan.LIT_HOT
		LOBBY:
			# the lobby seen through the ajar leaf: warm, hottest low and at the back, dimmer up the jambs
			var tl := clampf((p.y - Plan.gate_y()) / Plan.LEAF_H, 0.0, 1.0)
			var c := Plan.LIT_HOT.lerp(Plan.LIT, 0.25 + 0.45 * tl)
			if n.y < -0.5:
				return Plan.LIT.lerp(Plan.GLOW_DARK, 0.55)
			if absf(n.x) > 0.5:
				c = c.lerp(Plan.GLOW_DARK, 0.35)
			return c
		SKY_GLASS:
			return Plan.DEEP.lerp(Plan.LIT, 0.14 if n.y > 0.5 else 0.34)
		ROOF_A:
			return Plan.DEEP
		ROOF_B:
			return Plan.DEEP.lerp(Plan.TEAL, 0.12)
		HIP:
			return Plan.DEEP.lerp(Plan.EDGE, 0.2)   # pass 5 fix round: 0.06 -> 0.2, the hips read from above
		GLASS:
			return Plan.GLASS_DARK
		LIT_GLASS:
			var tg := clampf((p.y - Plan.library_lit().position.y) / Plan.library_lit().size.y, 0.0, 1.0)
			return Plan.LIT.lerp(Plan.GLASS_DARK, 0.15 + 0.55 * tg)
		GALLERY:
			return _lit(Plan.DEEP.darkened(0.2), p, n, 0.8)
		COLUMN:
			return _lit(Plan.DEEP.lerp(Plan.PIER, 0.1), p, n, 0.35)
		BRONZE:
			# dark bronze: near-black, a breath warmer than the stone; it shows only where light falls
			return _lit(BRONZE_COL, p, n, 1.15)
		FLOOR:
			# the walked floors of the court and the apron: DEEP, lit by the door, lamps, torcheres
			return _lit(Plan.DEEP.lerp(Plan.WALL, 0.35), p, n, 1.1)
		PIER:
			return _lit(_shadow(Plan.stone_col(Plan.PIER, p, n), p, n, 0.9), p, n)
		LPIER:
			# fix round 2: the piers between the loggia's openings stand in the cornice's shadow over
			# their whole height (they read as a row of pale columns, a temple front, at 375 m): about
			# half the wall's value, still a clear step over the slots, so the gallery is ONE dark band
			var cl := Plan.stone_col(Plan.PIER, p, n)
			cl = cl.lerp(Plan.DEEP, 0.5 + 0.2 * smoothstep(Plan.loggia_floor_y(), Plan.cornice_y0(), p.y))
			return _lit(cl, p, n)
		_:
			# pass 5: the walked floors at L4 (court, reveals, apron) are dark SLATE, not DEEP: where no
			# source reaches they read as stone at eye height, not as a black hole
			if n.y > 0.8 and absf(p.y - Plan.gate_y()) < 0.05 and -p.z < Plan.court_d1() + 0.1 and absf(p.x) < Plan.APRON_W * 0.5 + 0.1:
				return _lit(FLOOR_COL, p, n, 1.1)
			return _lit(_shadow(_recess(Plan.stone_col(Plan.wall_base(n), p, n), p, n), p, n, 0.95), p, n)


## How strongly the loggia's back wall glows at p (the strength of the lit span it stands in; 0 if none).
func _glow_k(p: Vector3) -> float:
	var back := -Plan.HALF_A + Plan.LOGGIA_DEPTH
	for f in Plan.loggia_lit_spans():
		var sp: Array = f
		if sp[0] == "front":
			if absf(-p.z - back) < 1.0 and p.x >= float(sp[1]) - 0.01 and p.x <= float(sp[2]) + 0.01:
				return float(sp[3])
		elif absf(p.x - back) < 1.0 and -p.z >= float(sp[1]) - 0.01 and -p.z <= float(sp[2]) + 0.01:
			return float(sp[3])
	return 0.0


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


## How deep a face stands back from the block's face (0 on the face itself; faces looking up or
## down and the trunk below L1 count 0): the reveals, the court, the galleries, the niche.
func _depth(p: Vector3, n: Vector3) -> float:
	if absf(n.y) > 0.5:
		return 0.0
	if p.y < Plan.foot_y1() - 0.01:
		return 0.0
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
	return back if back > 0.3 else 0.0


## Stone that stands back from the block's face (the reveals, the court, the galleries, the
## slots, the niche) is a step darker, deeper behind, so a recess reads as a recess before any light.
func _recess(c: Color, p: Vector3, n: Vector3) -> Color:
	var back := _depth(p, n)
	if back <= 0.0:
		return c
	# pass 5: deep reveals stay dark (they read as cuts at 400 m in the fog): 3 m in ~0.4, 9 m ~0.6
	return c.lerp(Plan.DEEP, clampf(0.3 + back * 0.035, 0.0, 0.68))


## pass 5 fix round: the FOG WEIGHT of a cell-solid face (Solid.fog_fn; p = its centre, world).
## The city's haze lifted the loggia's dark gallery to within a few levels of its piers at 375 m
## and the blind portal's steps to the wall's value at 210 m: the shadowed depths now keep their
## dark through the haze (the casino's painted light uses fog 0.45 the same way). The gallery and
## its columns 0.5, the glow 0.4, stone set back from the face less fogged the deeper it lies
## (1 m: FOG_STONE .. 9 m and deeper: 0.55). The block's own stone (L1 .. the roof) takes
## FOG_STONE: at 375 m the haze alone lifted even near-black stone to the casino's value (it stands
## 70 m nearer the far pose), so THE QUORUM, the dark one of the row, is a little less hazed.
const FOG_STONE := 0.8


func _fogw(p: Vector3, n: Vector3, mat: int) -> float:
	match mat:
		GLOW:
			return 0.4
		GALLERY, COLUMN:
			return 0.5
		LPIER:
			return 0.62
		STONE:
			var back := _depth(p, n)
			if back > 1.0:
				return lerpf(FOG_STONE, 0.55, clampf((back - 1.0) / 8.0, 0.0, 1.0))
	return FOG_STONE
