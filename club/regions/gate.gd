extends "res://club/stone.gd"
## THE QUORUM, part GATE (pass 3): THE RICH DOOR at L4 and THE LANDING. Owner: this file.
## Everything here is an add-on standing on the block's faces (regions/block.gd cuts the portal,
## the court and the apron slab):
##   THE MEMBERS' DOOR on the court's back wall (court_d1()): two dark bronze leaves 6 x 8.4 under a
##     lit transom, two narrow lit sidelights, a stepped stone frame (an inner step 0.8 proud, outer
##     pilasters 1.6 proud, to gate + 50) with a three-step head; a stone lintel; THE GLASS COLUMN
##     6 x 30 above it (b.window, a few bars, brighter low); the MEMBERS' CANOPY over the threshold
##     (bronze fascia with a lit lower lip, a lit soffit) carried by two tie rods to the pilasters;
##     a PAIR OF DOOR LAMPS (bronze standards, lanterns, small crossed halos).
##   THE FOLDED GRILLES: two bronze grille leaves 11 x 24 standing open against the court's side
##     walls, thin bars before a low warm glow (the grille "lit from behind").
##   THE LANDING: the court floor's clear bay (court_bay(), 16 x 10) and the apron (44 x 8): the
##     lobby's light falls out of the door across both as one painted fan (additive wash grid). The
##     apron's RAILS follow its walkable edge: both side edges from the pylons' faces, round the
##     corners, along the front edge to the two MARKER LAMPS at |x| 14; between them only a low kerb
##     (the car's way in). Two TORCHERES 14 m on the apron's front corners.
##   THE Q MEDALLION: a bronze disc 10.4 m on the band course over the gate, a raised rim, the
##     building's only letter (Q, 5.6 m, gilt), uplit from a hidden lamp under it.
##   THE LIFT'S DOOR at L4 (east face): a stone surround round the slot's mouth (jambs, a lintel
##     with a lit fanlight), rails on the L4 landing's three open edges.
## Colliders: regions/nav.gd (the same lines as the rails drawn here).
## Axes: x east, d north (world z = -d), y up; the front is the south face (d -50).

const Letters = preload("res://press/letters.gd")
const Car = preload("res://plaza/car.gd")   ## the game's one car (read only; the plaza's file)

const POST_W := 0.16
const POST_GAP := 2.4
const RAIL_T := 0.12
const RAIL_MID := 0.55
const HALO := Color("#f2a04e")
const BRASS := Color("#6b5235")       ## pass 5 fix round: the push bars (lighter than the leaves' bronze)
const BRASS_TOP := Color("#c08a50")   ## ... their warm top edge
const KICK := Color("#3a3024")        ## ... the kick plates, a faint brass
const COLUMN_LIT := 4.5    ## gate fix round: the glass column is lit only this high over its sill (pass 5 fix round 11 -> 4.5: one pane row)


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_sources()
	_reveal_edges()
	_door()
	_canopy()
	_lamps()
	_grilles()
	_wash()
	_figure_shadows()
	_apron_rails()
	_torcheres()
	_medallion()
	_lift_door()
	_lore()


# =====================================================================================
# helpers
# =====================================================================================

static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


func _m(mat: int) -> Callable:
	return Callable(self, "col").bind(mat)


## A closed axis-aligned box (x, y, d); faces subdivided into tiles of about `tile` m (0 = none)
## so painted light shows on them. sh: a Color or a shade Callable(p, n).
func _box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, tile := 0.0, top = null) -> void:
	var tp = sh if top == null else top
	# +z (looking out of the front, d0 side), -z (d1 side), +x, -x, up, down
	_face(W(x0, y0, d0), W(x1, y0, d0), W(x1, y1, d0), W(x0, y1, d0), sh, Vector3(0, 0, 1), tile)
	_face(W(x1, y0, d1), W(x0, y0, d1), W(x0, y1, d1), W(x1, y1, d1), sh, Vector3(0, 0, -1), tile)
	_face(W(x1, y0, d0), W(x1, y0, d1), W(x1, y1, d1), W(x1, y1, d0), sh, Vector3(1, 0, 0), tile)
	_face(W(x0, y0, d1), W(x0, y0, d0), W(x0, y1, d0), W(x0, y1, d1), sh, Vector3(-1, 0, 0), tile)
	_face(W(x0, y1, d0), W(x1, y1, d0), W(x1, y1, d1), W(x0, y1, d1), tp, Vector3.UP, tile)
	_face(W(x0, y0, d1), W(x1, y0, d1), W(x1, y0, d0), W(x0, y0, d0), Plan.DEEP, Vector3.DOWN, 0.0)


## A quad a-b-c-d split into tiles (bilinear) when tile > 0.
func _face(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, sh, n: Vector3, tile: float) -> void:
	var nu := 1
	var nv := 1
	if tile > 0.0:
		nu = maxi(1, int(ceil(a.distance_to(bb) / tile)))
		nv = maxi(1, int(ceil(a.distance_to(d) / tile)))
	# pass 5 (build time): a tiled face's shared corners are shaded once
	if sh is Callable and nu * nv > 1:
		sh = Callable(self, "_memo_g").bind({}, sh)
	for i in nu:
		var u0 := float(i) / nu
		var u1 := float(i + 1) / nu
		for j in nv:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			b.quad(_bl(a, bb, c, d, u0, v0), _bl(a, bb, c, d, u1, v0), _bl(a, bb, c, d, u1, v1), _bl(a, bb, c, d, u0, v1), sh, n)


static func _bl(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, u: float, v: float) -> Vector3:
	return a.lerp(bb, u).lerp(d.lerp(c, u), v)


## A square bar of width w from p to q (world points), closed.
func _beam(p: Vector3, q: Vector3, w: float, sh) -> void:
	var ax := (q - p).normalized()
	var s1 := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized() * (w * 0.5)
	var s2 := ax.cross(s1).normalized() * (w * 0.5)
	var cs := [s1 + s2, s1 - s2, -s1 - s2, -s1 + s2]
	for i in 4:
		var e0: Vector3 = cs[i]
		var e1: Vector3 = cs[(i + 1) % 4]
		var nn := (e0 + e1).normalized()
		b.quad(p + e0, p + e1, q + e1, q + e0, sh, nn)
	b.quad(p + cs[0], p + cs[1], p + cs[2], p + cs[3], sh, -ax)
	b.quad(q + cs[0], q + cs[1], q + cs[2], q + cs[3], sh, ax)


## A halo crossed in two planes (shows from the front and from the side), as tower/regions/crown.gd.
func _halo(pos: Vector3, radius: float, inten: float) -> void:
	b.glow(pos, radius, HALO, inten, 2.2, 0.6, 1.0, 1.0)
	var c := HALO
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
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


## A lit pane on a plane facing n (world): b.window with the view origin set outside it.
func _glass(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	b.view_origin = (bl + tr) * 0.5 + n * 1000.0
	b.window(bl, br, tr, tl, style)


## A lantern: a lit glass box (brighter low) under a dark stepped cap, with a crossed halo.
func _lantern(c: Vector3, hw: float, hh: float, halo_r: float) -> void:
	var lc := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - (c.y - hh)) / (2.0 * hh), 0.0, 1.0)
		return Plan.LIT_HOT.lerp(Plan.LIT, 0.15 + 0.6 * t)
	_box(c.x - hw, c.x + hw, c.y - hh, c.y + hh, -c.z - hw, -c.z + hw, lc, 0.0, Plan.LIT)
	# four thin dark corner bars and the cap
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x: float = c.x + sx * hw
			var d: float = -c.z + sd * hw
			_box(x - 0.07, x + 0.07, c.y - hh, c.y + hh, d - 0.07, d + 0.07, _m(BRONZE))
	_box(c.x - hw - 0.15, c.x + hw + 0.15, c.y + hh, c.y + hh + 0.22, -c.z - hw - 0.15, -c.z + hw + 0.15, _m(BRONZE))
	_box(c.x - hw * 0.6, c.x + hw * 0.6, c.y + hh + 0.22, c.y + hh + 0.45, -c.z - hw * 0.6, -c.z + hw * 0.6, _m(BRONZE))
	_box(c.x - hw - 0.1, c.x + hw + 0.1, c.y - hh - 0.18, c.y - hh, -c.z - hw - 0.1, -c.z + hw + 0.1, _m(BRONZE))
	_halo(c, halo_r, 0.55)


# =====================================================================================
# THE MEMBERS' DOOR
# =====================================================================================

## Thin light edge strips on the outer corners of the two square reveals (so the nesting reads):
## plates 0.08 proud of each reveal's front, down both jambs and along the head.
func _reveal_edges() -> void:
	var g := Plan.gate_y()
	var ew := EDGE_W
	for k in 2:
		var rk: Array = Plan.reveal(k)
		var hw: float = rk[0]
		var d: float = rk[1]
		var yt := Plan.reveal_head_y(k)
		for sx in [-1.0, 1.0]:
			# pass 5: reveal 0's strips stop UNDER the L5 band course (they ran through it)
			_box(minf(sx * hw, sx * (hw + ew)), maxf(sx * hw, sx * (hw + ew)), g, yt + (ew if k > 0 else 0.0), d - EDGE_O, d, _m(EDGE), 4.0)
		if k > 0:
			_box(-hw - ew, hw + ew, yt, yt + ew, d - EDGE_O, d, _m(EDGE), 4.0)


func _door() -> void:
	var g := Plan.gate_y()
	var w := Plan.court_d1()           # the back wall's plane (d)
	var fr := Plan.DOOR_FRAME
	var fo := Plan.FRAME_OUT
	var top := g + fr.w
	var pier := _m(PIER)
	# the stepped frame: inner step, outer pilasters, a three-step head over both
	for sx in [-1.0, 1.0]:
		_box(minf(sx * fr.x, sx * fr.y), maxf(sx * fr.x, sx * fr.y), g, top - 1.5, w - fo.x, w, pier, 1.5)
		_box(minf(sx * fr.y, sx * fr.z), maxf(sx * fr.y, sx * fr.z), g, top, w - fo.y, w, pier, 1.5)
	_box(-fr.z, fr.z, top, top + 2.5, w - fo.y, w, pier, 1.5)
	_box(-fr.z + 1.5, fr.z - 1.5, top + 2.5, top + 4.5, w - fo.y + 0.6, w, pier, 1.5)
	_box(-fr.z + 3.5, fr.z - 3.5, top + 4.5, top + 6.0, w - fo.y + 1.0, w, pier, 1.5)
	# inside the frame, between the inner steps (x +-4.3) the wall plane carries: the leaves, the
	# transom, the sidelights, the lintel, the glass column. A thin bronze surround of the door.
	var hx := Plan.DOOR.x * 0.5
	var dh := Plan.DOOR.y
	var lh := Plan.LEAF_H
	var tr := Plan.TRANSOM
	var sl := Plan.SIDELIGHT
	var bronze := _m(BRONZE)
	_box(-fr.x, fr.x, g + dh, g + dh + 1.2, w - fo.x, w, pier, 1.0)            # the lintel (proud)
	_box(-fr.x, fr.x, g + Plan.column_y0() - g - 0.5, g + Plan.column_y0() - g, w - 0.5, w, pier, 1.0)   # the column's sill
	for x in [-hx - 0.3, hx, -sl.y + 0.0, sl.y - 0.3]:
		var xx: float = x
		_box(xx, xx + 0.3, g, g + dh, w - 0.25, w, bronze)
	# gate fix round: the leaves at human height (4.2 m), a heavy bronze transom bar over them, the
	# sidelights only to the leaves' height and DARK BRONZE panels above them; over the leaves THE FAN:
	# bronze rays over dim glass (the club's own sunburst, smaller and darker than the casino's)
	_box(-fr.x, fr.x, g + lh, g + tr.x, w - 0.32, w, bronze)
	for sx in [-1.0, 1.0]:
		var pa: float = sx * sl.x
		var pb: float = sx * (sl.y - 0.3)
		_box(minf(pa, pb), maxf(pa, pb), g + tr.x, g + dh, w - 0.2, w, bronze, 1.0)
		# two thin raised fillets on each panel (a stepped bronze relief, unlit)
		for yy in [g + tr.x + 1.6, g + tr.x + 3.4]:
			var y: float = yy
			_box(minf(pa, pb) + 0.15, maxf(pa, pb) - 0.15, y, y + 0.18, w - 0.3, w - 0.2, bronze)
	# the leaves: two dark bronze slabs, a centre seam, two push bars, a kick plate. Pass 5 fix
	# round: the RIGHT leaf stands ajar, swung into the lit lobby (the doorman in its doorway)
	_leaf_ajar(hx, g, lh, w, bronze)
	for sx in [-1.0]:
		var x0: float = 0.04 * sx
		var x1: float = hx * sx
		_box(minf(x0, x1), maxf(x0, x1), g, g + lh, w - 0.18, w, bronze, 1.2)
		# pass 5: a horizontal PUSH BAR at 1.05 m across each leaf on two short standoffs
		var xa: float = sx * 0.45
		var xb: float = sx * (hx - 0.45)
		# pass 5 fix round: the bar and its standoffs a LIGHTER BRASS with a warm top edge (the fan's light
		# catching it), the kick plate a faint brass: the leaves read as doors at eye height
		_box(minf(xa, xb), maxf(xa, xb), g + 0.98, g + 1.12, w - 0.36, w - 0.28, BRASS, 0.0, BRASS_TOP)
		for xs in [xa, xb]:
			var xq: float = xs
			_box(xq - 0.05, xq + 0.05, g + 1.0, g + 1.1, w - 0.28, w - 0.18, BRASS)
		_box(minf(x0, x1), maxf(x0, x1), g + 0.3, g + 0.9, w - 0.24, w - 0.18, KICK, 0.0, BRASS)
	# the lit glass: the fan's dim glass, the sidelights (the lobby's light), the column
	var n := Vector3(0, 0, 1)
	var z := -(w - 0.06)
	var st := {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.75,
		"bottom_boost": 0.45, "top_dim": 0.55, "mullion": 0.0}
	_glass(Vector3(-hx, g + tr.x, z), Vector3(hx, g + tr.x, z), Vector3(hx, g + tr.y, z), Vector3(-hx, g + tr.y, z), n, st)
	_fan(Vector3(0, g + tr.x, -(w - 0.16)), hx, tr.y - tr.x, bronze)
	var ss := {"color": Plan.LIT, "cols": 1, "rows": 2, "bar": 0.03, "intensity": 0.85,
		"bottom_boost": 0.4, "top_dim": 0.25, "mullion": 0.2}
	for sx in [-1.0, 1.0]:
		var xa: float = sx * sl.x
		var xb: float = sx * (sl.y - 0.3)
		_glass(Vector3(minf(xa, xb), g, z), Vector3(maxf(xa, xb), g, z), Vector3(maxf(xa, xb), g + lh, z),
			Vector3(minf(xa, xb), g + lh, z), n, ss)
	var cy := Plan.column_y0()
	var ch := Plan.COLUMN.y
	var cx := Plan.COLUMN.x * 0.5
	# the glass column: lit low, fading into the frame upward (it read as one giant bright window)
	# only its lower COLUMN_LIT m lit; the rest dark glass behind the same bars (a lit column of
	# glass, not a giant window)
	var cl := COLUMN_LIT
	_glass(Vector3(-cx, cy, z), Vector3(cx, cy, z), Vector3(cx, cy + cl, z), Vector3(-cx, cy + cl, z), n,
		{"color": Plan.LIT, "cols": 2, "rows": 1, "bar": 0.03, "intensity": 0.75, "bottom_boost": 0.5,
		"top_dim": 0.75, "mullion": 0.22})
	_box(-cx, cx, cy + cl, cy + ch, w - 0.08, w, Plan.GLASS_DARK)
	_box(-0.15, 0.15, cy + cl, cy + ch, w - 0.26, w - 0.08, bronze)
	var yb := cy + cl
	while yb < cy + ch - 1.0:
		_box(-cx, cx, yb, yb + 0.3, w - 0.26, w - 0.08, bronze)
		yb += 5.0
	# the column's frame: two thin bronze stiles and a head
	for sx in [-1.0, 1.0]:
		var xs: float = sx * cx
		_box(minf(xs, xs + 0.35 * sx), maxf(xs, xs + 0.35 * sx), cy, cy + ch, w - 0.3, w, bronze)
	_box(-cx - 0.35, cx + 0.35, cy + ch, cy + ch + 0.5, w - 0.3, w, bronze)


## The right leaf ajar: a bronze slab hinged at its outer edge (x hx, on the wall plane w), swung
## Plan.LEAF_AJAR into the lobby; its push bar on the court face.
func _leaf_ajar(hx: float, g: float, lh: float, w: float, bronze) -> void:
	var a := Plan.LEAF_AJAR
	var t := 0.18
	var lw := hx - 0.04
	var u := Vector3(-cos(a), 0.0, -sin(a))          # along the leaf from the hinge (world; +d = -z)
	var nf := Vector3(-sin(a), 0.0, cos(a))          # its court-facing side
	var h0 := W(hx, g, w)
	var c := [h0, h0 + u * lw, h0 + u * lw - nf * t, h0 - nf * t]
	var up := Vector3(0, lh, 0)
	for i in 4:
		var p: Vector3 = c[i]
		var q: Vector3 = c[(i + 1) % 4]
		var nn := ((p + q) * 0.5 - (h0 + u * lw * 0.5 - nf * t * 0.5)).normalized()
		b.quad(p, q, q + up, p + up, bronze, nn)
	b.quad(c[0] + up, c[1] + up, c[2] + up, c[3] + up, bronze, Vector3.UP)
	b.quad(c[3], c[2], c[1], c[0], Plan.DEEP, Vector3.DOWN)
	# the push bar on its court face, catching the lobby's light
	var pa: Vector3 = h0 + u * 0.45 + nf * 0.08 + Vector3(0, 1.05, 0)
	var pb: Vector3 = h0 + u * (lw - 0.45) + nf * 0.08 + Vector3(0, 1.05, 0)
	_beam(pa, pb, 0.12, BRASS)


## THE FAN over the leaves: a stepped bronze boss on the transom bar and seven heavy rays to the
## transom's edges, standing just in front of the dim glass (hub: world point, hx: half width, th: height).
func _fan(hub: Vector3, hx: float, th: float, bronze) -> void:
	var nr := 7
	for i in nr:
		var a := lerpf(deg_to_rad(18.0), deg_to_rad(162.0), float(i) / (nr - 1))
		var dv := Vector3(cos(a), sin(a), 0)
		var t := minf(hx / maxf(absf(dv.x), 1e-3), th / maxf(dv.y, 1e-3)) - 0.1
		_beam(hub + dv * 0.9, hub + dv * t, 0.26, bronze)
	# the boss: a stepped half-round in three blocks, and the fan's outer frame bar under the lintel
	var d: float = -hub.z
	_box(-1.3, 1.3, hub.y, hub.y + 0.55, d - 0.2, d + 0.16, bronze)
	_box(-0.9, 0.9, hub.y + 0.55, hub.y + 1.0, d - 0.2, d + 0.16, bronze)
	_box(-0.45, 0.45, hub.y + 1.0, hub.y + 1.35, d - 0.2, d + 0.16, bronze)
	_box(-hx, hx, hub.y + th - 0.35, hub.y + th, d - 0.2, d + 0.16, bronze)


## The members' canopy over the threshold, hung from the pilasters on two tie rods.
func _canopy() -> void:
	var g := Plan.gate_y()
	var w := Plan.court_d1()
	var cp := Plan.CANOPY
	var y0 := g + cp.z
	var y1 := y0 + Plan.CANOPY_T
	var d0 := w - cp.y
	var bronze := _m(BRONZE)
	# the slab: bronze sides, a COFFERED soffit (gate fix round: it was one flat lit panel, the
	# brightest thing in the door view): a dark bronze ground with three rows of small lit cells,
	# brighter toward the door, as THE COURIER's marquee soffit but fewer and calmer; a thin lit lip
	_face(W(-cp.x, y0, w), W(cp.x, y0, w), W(cp.x, y0, d0), W(-cp.x, y0, d0), bronze, Vector3.DOWN, 1.0)
	var ncx := 8
	var ncd := 3
	var cs := 0.32
	for j in ncd:
		var dc := lerpf(d0 + 0.9, w - 0.9, float(j) / (ncd - 1))
		var cc := Plan.LIT.lerp(Plan.LIT_HOT, 0.2 + 0.35 * float(j) / (ncd - 1))
		for i in ncx:
			var xc := lerpf(-cp.x + 0.9, cp.x - 0.9, float(i) / (ncx - 1))
			var yc := y0 - 0.03
			_face(W(xc - cs, yc, dc + cs), W(xc + cs, yc, dc + cs), W(xc + cs, yc, dc - cs), W(xc - cs, yc, dc - cs), cc, Vector3.DOWN, 0.0)
	_face(W(-cp.x, y1, d0), W(cp.x, y1, d0), W(cp.x, y1, w), W(-cp.x, y1, w), Plan.DEEP, Vector3.UP, 0.0)
	_face(W(-cp.x, y0 + 0.14, d0), W(cp.x, y0 + 0.14, d0), W(cp.x, y1, d0), W(-cp.x, y1, d0), bronze, Vector3(0, 0, 1), 1.0)
	_face(W(-cp.x, y0, d0), W(cp.x, y0, d0), W(cp.x, y0 + 0.14, d0), W(-cp.x, y0 + 0.14, d0), Plan.LIT_HOT, Vector3(0, 0, 1), 0.0)
	for sx in [-1.0, 1.0]:
		var x: float = sx * cp.x
		_face(W(x, y0, w if sx > 0 else d0), W(x, y0, d0 if sx > 0 else w), W(x, y1, d0 if sx > 0 else w), W(x, y1, w if sx > 0 else d0), bronze, Vector3(sx, 0, 0), 0.0)
	# the tie rods: from the fascia's corners up to the pilasters' fronts, a rosette at each end
	for sx in [-1.0, 1.0]:
		var p := W(sx * (cp.x - 0.4), y1 - 0.1, d0 + 0.35)
		var q := W(sx * (cp.x - 0.4), y1 + 7.5, w - Plan.FRAME_OUT.y)
		_beam(p, q, 0.22, bronze)
		var rx: float = sx * (cp.x - 0.4)
		_box(rx - 0.45, rx + 0.45, y1 + 7.05, y1 + 7.95, w - Plan.FRAME_OUT.y - 0.25, w - Plan.FRAME_OUT.y, bronze)


## The pair of door lamps: bronze standards on stepped bases, lanterns with small halos.
func _lamps() -> void:
	var g := Plan.gate_y()
	var w := Plan.court_d1()
	var dl := Plan.DOOR_LAMP
	var bronze := _m(BRONZE)
	for sx in [-1.0, 1.0]:
		var x: float = sx * dl.x
		var d: float = w - dl.y
		_box(x - 0.6, x + 0.6, g, g + 0.5, d - 0.6, d + 0.6, _m(PIER), 0.6)
		_box(x - 0.4, x + 0.4, g + 0.5, g + 1.0, d - 0.4, d + 0.4, bronze)
		_box(x - 0.14, x + 0.14, g + 1.0, g + dl.z - 0.18, d - 0.14, d + 0.14, bronze)
		_lantern(W(x, g + dl.z + 0.8, d), 0.42, 0.8, 2.4)


# =====================================================================================
# THE FOLDED GRILLES
# =====================================================================================

func _grilles() -> void:
	var g := Plan.gate_y()
	var gr := Plan.GRILLE
	var cw := Plan.COURT_W * 0.5
	var d0 := Plan.court_d0() + gr.x
	var d1 := Plan.court_d0() + gr.y
	var hh := gr.z
	var bronze := _m(BRONZE)
	for sx in [-1.0, 1.0]:
		var wall: float = sx * cw
		var nx := Vector3(-sx, 0, 0)
		# the glow behind the bars: a warm wash low on the wall only (gate fix round: it spread a
		# broad brown over the court's side walls), gone into dark stone by 9 m
		# pass 5 fix round: warmth only at the grille's FOOT, half as strong, gone to dark stone by
		# 5 m (it ran 12 m up the wall: a tall lit barred window, a cage beside the members' door)
		var gc := func(p: Vector3, _n: Vector3) -> Color:
			var t := clampf((p.y - g) / 4.0, 0.0, 4.0)
			var c := Plan.LIT.lerp(Plan.GLOW_DARK, 0.6 + 0.3 * minf(t, 1.0))
			return c.lerp(Plan.DEEP, smoothstep(0.35, 1.25, t))
		var xg: float = wall - sx * 0.03
		var pa := W(xg, g, d0 if sx > 0 else d1)
		var pb := W(xg, g, d1 if sx > 0 else d0)
		_face(pa, pb, pb + Vector3(0, 6.0, 0), pa + Vector3(0, 6.0, 0), gc, nx, 1.5)
		# THE LEAF (gate fix round: it read as a cell door): heavy stiles, bars grouped in threes, a
		# chevron band with a stepped boss at mid height, a stepped crest rising to the leaf's middle,
		# a warm lit edge on the free stile (it reads as bronze, not iron)
		var xo: float = wall - sx * gr.w
		var xi: float = wall - sx * (gr.w + 0.35)
		var xa := minf(xo, xi)
		var xb := maxf(xo, xi)
		_box(xa, xb, g, g + hh, d0, d0 + 0.7, bronze)
		_box(xa, xb, g, g + hh, d1 - 0.7, d1, bronze)
		_box(xa, xb, g, g + 0.8, d0 + 0.7, d1 - 0.7, bronze)
		_box(xa, xb, g + hh - 0.7, g + hh, d0 + 0.7, d1 - 0.7, bronze)
		var ym := g + hh * 0.42
		_box(xa, xb, ym - 0.5, ym + 0.5, d0 + 0.7, d1 - 0.7, bronze)
		var dm := (d0 + d1) * 0.5
		# the boss on the band: three stepped blocks, a diamond read from the court
		for k in 3:
			var hw := 1.5 - 0.5 * k
			var hv := 0.9 + 0.7 * (2 - k)
			var xin: float = xi - sx * (0.12 * (k + 1))
			_box(minf(xin, xi), maxf(xin, xi), ym - hv, ym + hv, dm - hw, dm + hw, bronze)
		# bars in three groups of two (fix round: wider gaps between the groups, ornamental bronze
		# rather than a cell's bars)
		var inner := (d1 - 0.7) - (d0 + 0.7)
		for gi in 3:
			var gcn := d0 + 0.7 + inner * (float(gi) + 0.5) / 3.0
			for bi in [-0.3, 0.3]:
				var dd: float = gcn + float(bi)
				for seg in [[g + 0.8, ym - 0.5], [ym + 0.5, g + hh - 0.7]]:
					_box(xa + 0.06, xb - 0.06, float(seg[0]), float(seg[1]), dd - 0.1, dd + 0.1, bronze)
		# the stepped crest over the leaf's middle
		_box(xa, xb, g + hh, g + hh + 1.0, dm - inner * 0.3, dm + inner * 0.3, bronze)
		_box(xa, xb, g + hh + 1.0, g + hh + 1.8, dm - inner * 0.14, dm + inner * 0.14, bronze)
		# the lit edge on the free stile's court-facing side
		var xe: float = xi - sx * 0.02
		# (fix round: only its lowest 4 m, where the glow behind reaches it; was the whole leaf)
		_box(minf(xe, xi), maxf(xe, xi), g + 0.8, g + 4.8, d0 + 0.08, d0 + 0.2, Plan.LIT.lerp(BRONZE_COL, 0.5))
		# the leaf's hinge side stands off the wall on two brackets
		for yb in [g + 2.0, g + hh - 2.0]:
			var y: float = yb
			_box(minf(wall, xo), maxf(wall, xo), y, y + 0.4, d1 - 0.4, d1, bronze)


# =====================================================================================
# THE LANDING: the lobby's light on the floor, rails, kerb, marker lamps, torcheres
# =====================================================================================

## The painted fan of the lobby's light out of the door across the court floor and the apron
## (additive), strongest at the threshold, ending on the apron.
func _wash() -> void:
	var g := Plan.gate_y() + 0.03
	var w := Plan.court_d1()
	var cw := Plan.COURT_W * 0.5
	var ao := -Plan.HALF_A - Plan.APRON_OUT
	# the court (inside the inner arch) and the apron in front of the portal
	_wash_rect(-cw, cw, Plan.court_d0() - Plan.REVEAL_STEP * Plan.REVEALS, w - 0.2, g, 1.0)
	_wash_rect(-Plan.APRON_W * 0.5, Plan.APRON_W * 0.5, ao, -Plan.HALF_A, g, 1.0)


func _wash_k(x: float, d: float) -> float:
	var w := Plan.court_d1()
	var o := w - d                           # out from the door
	# gate fix round: the fan ends by about 20 m from the door with a steep lateral edge (it was a
	# flat orange floor from the door to the apron); the apron takes only the torcheres and lamps
	var spread := 2.8 + o * 0.3
	var lat := absf(x) / spread
	var a := smoothstep(1.0, 0.7, lat)
	# pass 5: the fan is gone by 12 m (was 21: the floor read warm edge to edge at eye height)
	var r := pow(clampf(1.0 - o / 12.0, 0.0, 1.0), 1.6)
	# under the canopy: its soffit adds a soft band at the threshold
	var cp := Plan.CANOPY
	var can := 0.35 * smoothstep(cp.x + 1.5, cp.x - 1.0, absf(x)) * smoothstep(cp.y + 2.0, cp.y - 1.0, o)
	return clampf(0.6 * a * r + can * 0.7, 0.0, 1.0)


func _wash_rect(x0: float, x1: float, d0: float, d1: float, y: float, cell: float) -> void:
	var nx := maxi(1, int(ceil((x1 - x0) / cell)))
	var nd := maxi(1, int(ceil((d1 - d0) / cell)))
	var col := Plan.LIT
	var grid: Array = []
	for j in nd + 1:
		var row: Array = []
		for i in nx + 1:
			var x := lerpf(x0, x1, float(i) / nx)
			var d := lerpf(d0, d1, float(j) / nd)
			row.append([W(x, y, d), _wash_k(x, d)])
		grid.append(row)
	b.view_origin = W((x0 + x1) * 0.5, y + 1000.0, (d0 + d1) * 0.5)
	for j in nd:
		for i in nx:
			var q: Array = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.01:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(col.r, col.g, col.b, float(e[1]) * 0.45))
			b.glow_poly(pts, cs, 1.0, 0.0)


## The figures' painted floor shadows (actors/gate_people.gd stands them at Plan.FIGURES): a dark
## tapering strip from the feet away from the light behind each (the door, or the nearer torchere).
func _figure_shadows() -> void:
	var g := Plan.gate_y() + 0.06
	var sh := Plan.DEEP.darkened(0.25)
	for f in Plan.FIGURES:
		var x: float = f[0]
		var d: float = f[1]
		var src := Vector2(clampf(x, -3.0, 3.0), Plan.court_d1())
		if d < -Plan.HALF_A:
			src = Vector2(signf(x) * Plan.TORCH.x, -Plan.HALF_A - Plan.APRON_OUT + Plan.TORCH.y)
		elif d > Plan.court_d1() - 0.3:
			src = Vector2(x, Plan.court_d1() + Plan.LOBBY_D)   # the doorman: lit from the lobby behind
		var dv := (Vector2(x, d) - src).normalized()
		var pv := Vector2(-dv.y, dv.x)
		var a := Vector2(x, d) + pv * 0.32
		var bb := Vector2(x, d) - pv * 0.32
		var c := Vector2(x, d) + dv * 3.2 - pv * 0.12
		var e := Vector2(x, d) + dv * 3.2 + pv * 0.12
		b.view_origin = W(x, g + 1000.0, d)
		b.poly(PackedVector3Array([W(a.x, g, a.y), W(bb.x, g, bb.y), W(c.x, g, c.y), W(e.x, g, e.y)]), sh, Vector3.UP)


## The apron's rails on its walkable edge: from each pylon's face along the side edge, round the
## front corner, along the front edge to the marker lamp at |x| MARKER_X. Between the two marker
## lamps only a low kerb (the car's way in). Posts, a top and a middle rail, dark bronze.
func _apron_rails() -> void:
	var g := Plan.gate_y()
	var ri := Plan.RAIL_IN
	var aw := Plan.APRON_W * 0.5 - ri
	var ao := -Plan.HALF_A - Plan.APRON_OUT + ri
	var pf := -Plan.HALF_A - Plan.PYLON_OUT      # the pylon's front face: the side rail ends on it
	var mx := Plan.MARKER_X
	for sx in [-1.0, 1.0]:
		var run := [W(sx * aw, g, pf), W(sx * aw, g, ao), W(sx * (mx + 0.55), g, ao)]
		_rail(run, g, true, false)
		# the marker lamp: a stone bollard with a lit lens and a small halo
		var x: float = sx * mx
		_box(x - 0.55, x + 0.55, g, g + 0.95, ao - 0.4, ao + 0.7, _m(PIER), 0.5)
		_box(x - 0.4, x + 0.4, g + 0.95, g + 1.35, ao - 0.25, ao + 0.55, Plan.LIT_HOT, 0.0, Plan.LIT_HOT)
		_box(x - 0.5, x + 0.5, g + 1.35, g + 1.5, ao - 0.35, ao + 0.65, _m(BRONZE))
		_halo(W(x, g + 1.15, ao + 0.15), 1.1, 0.5)
	# the kerb between the marker lamps
	_box(-mx + 0.55, mx - 0.55, g, g + Plan.KERB_H, ao - ri, ao + 0.45, _m(PIER), 2.0)


## A rail along a polyline of world points at floor y: posts at the ends and every POST_GAP, a top
## and a middle rail. open_a / open_b: leave out the end post (the run ends on a wall or a newel).
func _rail(run: Array, y: float, post_a := true, post_b := true) -> void:
	var bronze := _m(BRONZE)
	var rh := Plan.RAIL_H
	for hr in [rh, RAIL_MID]:
		var h: float = hr
		for i in run.size() - 1:
			var p: Vector3 = run[i]
			var q: Vector3 = run[i + 1]
			_bar(p, q, y + h - RAIL_T, y + h, bronze)
	var feet: Array = []
	for i in run.size():
		if (i == 0 and not post_a) or (i == run.size() - 1 and not post_b):
			continue
		feet.append(run[i])
	for i in run.size() - 1:
		var p: Vector3 = run[i]
		var q: Vector3 = run[i + 1]
		var m := int(floor(p.distance_to(q) / POST_GAP))
		for k in range(1, m + 1):
			feet.append(p.lerp(q, float(k) / float(m + 1)))
	for f in feet:
		var c: Vector3 = f
		_box(c.x - POST_W * 0.5, c.x + POST_W * 0.5, y, y + rh - RAIL_T, -c.z - POST_W * 0.5, -c.z + POST_W * 0.5, bronze)


## A thin horizontal bar from p to q (world), heights ya..yb, closed (extended by half its width
## at both ends so corners join).
func _bar(p: Vector3, q: Vector3, ya: float, yb: float, sh) -> void:
	var dv := Vector3(q.x - p.x, 0.0, q.z - p.z)
	if dv.length() < 0.001:
		return
	dv = dv.normalized()
	var hw := RAIL_T * 0.5
	var a := Vector3(p.x, 0.0, p.z) - dv * hw
	var c := Vector3(q.x, 0.0, q.z) + dv * hw
	var x0 := minf(a.x, c.x) - (hw if absf(dv.x) < 0.5 else 0.0)
	var x1 := maxf(a.x, c.x) + (hw if absf(dv.x) < 0.5 else 0.0)
	var z0 := minf(a.z, c.z) - (hw if absf(dv.z) < 0.5 else 0.0)
	var z1 := maxf(a.z, c.z) + (hw if absf(dv.z) < 0.5 else 0.0)
	_box(x0, x1, ya, yb, -z1, -z0, sh)


## The two torcheres on the apron's front corners: stepped stone bases, bronze shafts, tall
## lanterns, crossed halos (their light: stone.gd _sources()).
func _torcheres() -> void:
	var g := Plan.gate_y()
	var tc := Plan.TORCH
	var ao := -Plan.HALF_A - Plan.APRON_OUT
	var bronze := _m(BRONZE)
	for sx in [-1.0, 1.0]:
		var x: float = sx * tc.x
		var d: float = ao + tc.y
		_box(x - 1.0, x + 1.0, g, g + 1.2, d - 1.0, d + 1.0, _m(PIER), 0.7)
		_box(x - 0.7, x + 0.7, g + 1.2, g + 2.4, d - 0.7, d + 0.7, _m(PIER), 0.7)
		_box(x - 0.3, x + 0.3, g + 2.4, g + tc.z - 0.6, d - 0.3, d + 0.3, bronze, 1.0)
		_box(x - 0.5, x + 0.5, g + tc.z - 0.6, g + tc.z - 0.2, d - 0.5, d + 0.5, bronze)
		_lantern(W(x, g + tc.z + 1.3, d), 0.6, 1.3, 4.2)


# =====================================================================================
# THE Q MEDALLION (the building's only letter)
# =====================================================================================

func _medallion() -> void:
	var y := (Plan.band_y0() + Plan.band_y1()) * 0.5
	var d0 := -Plan.HALF_A - Plan.BAND_OUT            # the band's face
	var d1 := d0 - Plan.MEDALLION_T                    # the disc's face
	var r := Plan.MEDALLION_R
	var bronze := _m(BRONZE)
	var segs := 32
	var c0 := W(0, y, d0 + 0.2)
	var c1 := W(0, y, d1)
	# the disc: a closed short cylinder along z
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for i in segs:
		var t0 := TAU * float(i) / segs
		var t1 := TAU * float(i + 1) / segs
		var a0 := Vector3(cos(t0) * r, sin(t0) * r, 0)
		var a1 := Vector3(cos(t1) * r, sin(t1) * r, 0)
		var nm := Vector3(cos((t0 + t1) * 0.5), sin((t0 + t1) * 0.5), 0)
		b.quad(c0 + a0, c0 + a1, c1 + a1, c1 + a0, bronze, nm)
		front.append(c1 + a0)
		back.append(c0 + a0)
	b.poly(front, _medal_face(), Vector3(0, 0, 1))
	b.poly(back, Plan.DEEP, Vector3(0, 0, -1))
	# the raised rim (an annulus 0.35 proud) and the gilt Q
	var ri := r - 0.7
	var rz := Vector3(0, 0, 0.35)
	for i in segs:
		var t0 := TAU * float(i) / segs
		var t1 := TAU * float(i + 1) / segs
		var o0 := Vector3(cos(t0) * r, sin(t0) * r, 0)
		var o1 := Vector3(cos(t1) * r, sin(t1) * r, 0)
		var i0 := Vector3(cos(t0) * ri, sin(t0) * ri, 0)
		var i1 := Vector3(cos(t1) * ri, sin(t1) * ri, 0)
		var nm := Vector3(cos((t0 + t1) * 0.5), sin((t0 + t1) * 0.5), 0)
		b.quad(c1 + o0 + rz, c1 + o1 + rz, c1 + i1 + rz, c1 + i0 + rz, _rim_col(), Vector3(0, 0, 1))
		b.quad(c1 + o0, c1 + o1, c1 + o1 + rz, c1 + o0 + rz, bronze, nm)
		b.quad(c1 + i1, c1 + i0, c1 + i0 + rz, c1 + i1 + rz, bronze, -nm)
	Letters.emit(b, "Q", W(0, y - Plan.Q_H * 0.5, d1), Vector3(0, 0, 1), Plan.Q_H, _gilt(), {"depth": 0.3, "side": bronze})
	# the uplight's soft glow under the disc
	_halo(W(0, Plan.band_y0() - 2.4, d1 - 1.2), 2.2, 0.35)


## The disc's face: dark bronze, warmed from below by the hidden uplight.
func _medal_face() -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return _lit(BRONZE_COL.lerp(Plan.PIER, 0.25), p, n, 1.4)


func _rim_col() -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		var y0 := Plan.band_y0() - Plan.MEDALLION_R
		var t := clampf((p.y - ((Plan.band_y0() + Plan.band_y1()) * 0.5 - Plan.MEDALLION_R)) / (2.0 * Plan.MEDALLION_R), 0.0, 1.0)
		return Plan.LIT.lerp(Plan.GLOW_DARK, 0.25 + 0.5 * t) if y0 > -1e9 else Plan.LIT


## The gilt Q: warm gold, brightest low (the uplight).
func _gilt() -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var yc := (Plan.band_y0() + Plan.band_y1()) * 0.5
		var t := clampf((p.y - (yc - Plan.Q_H * 0.5)) / Plan.Q_H, 0.0, 1.0)
		return Plan.LIT_HOT.lerp(Plan.LIT, 0.1 + 0.55 * t)


# =====================================================================================
# THE LIFT'S DOOR at L4 (east face)
# =====================================================================================

## The surround round the slot's mouth at L4 (the slot, its gates, the cab and the call lamp are the
## lift module's: openworld/lift/lift.gd): two stone jambs, a lintel, a lit fanlight under it;
## rails on the L4 landing's three open edges.
func _lift_door() -> void:
	var g := Plan.gate_y()
	var h := Plan.HALF_A
	var lf := Plan.LIFT_FRAME
	var ld := Plan.LIFT_D
	var pier := _m(PIER)
	for dd in [[ld.x - lf.x, ld.x], [ld.y, ld.y + lf.x]]:
		_box(h, h + lf.y, g, g + lf.z, float(dd[0]), float(dd[1]), pier, 1.0)
	_box(h, h + lf.y + 0.4, g + lf.z, g + lf.z + 1.4, ld.x - lf.x - 0.4, ld.y + lf.x + 0.4, pier, 1.0)
	# the fanlight: a lit pane in the lintel's soffit zone, over the slot's mouth
	var x := h + lf.y + 0.05
	var y0 := g + lf.z - 2.0
	var y1 := g + lf.z - 0.8
	_box(h, h + lf.y, y1, g + lf.z, ld.x, ld.y, pier, 1.0)
	_box(h, h + lf.y, y0 - 0.3, y0, ld.x, ld.y, pier, 1.0)
	_glass(Vector3(x, y0, -(ld.x + 0.6)), Vector3(x, y0, -(ld.y - 0.6)), Vector3(x, y1, -(ld.y - 0.6)), Vector3(x, y1, -(ld.x + 0.6)),
		Vector3(1, 0, 0), {"color": Plan.LIT, "cols": 4, "rows": 1, "bar": 0.03, "intensity": 0.9, "bottom_boost": 0.3, "top_dim": 0.1, "mullion": 0.2})
	# the landing's rails: its three open edges, joined at the corners, both ends on the wall
	var dc := (ld.x + ld.y) * 0.5
	var ll := Plan.LIFT_LANDING
	var ri := Plan.RAIL_IN
	var xo := h + ll.y - ri
	var da := dc - ll.x * 0.5 + ri
	var db := dc + ll.x * 0.5 - ri
	_rail([W(h, g, da), W(xo, g, da), W(xo, g, db), W(h, g, db)], g, false, false)


## PASS 5, LORE AT THE DOOR (Plan.CAR, Plan.CARD_PLATE): a member's car parked in the court, nose to
## the door, its chauffeur waiting by it (actors/gate_people.gd): "cars drive in through the gate so
## nobody sees who arrives"; and the card slot on the door frame: a small dark bronze plate with a
## thin lit slit (members only; the detective will need a member's card). No letters.
func _lore() -> void:
	var g := Plan.gate_y()
	var w := Plan.court_d1()
	var c := Plan.CAR
	Car.build(b, W(c.x, g, c.y), c.z, 0, 0.0, Vector3(-0.3, 0.45, -0.85), 0.12)
	var cp := Plan.CARD_PLATE
	var fo := Plan.FRAME_OUT
	var fd := w - fo.x                                      # the inner step's front plane
	var bronze := _m(BRONZE)
	_box(cp.x - 0.2, cp.x + 0.2, g + cp.y - 0.3, g + cp.y + 0.3, fd - 0.06, fd, bronze)
	_box(cp.x - 0.11, cp.x + 0.11, g + cp.y + 0.08, g + cp.y + 0.12, fd - 0.08, fd - 0.06, Plan.LIT_HOT)
	_halo(W(cp.x, g + cp.y + 0.1, fd - 0.15), 0.35, 0.25)


## The shade of a point of one tiled face, computed once (corners shared by tiles).
func _memo_g(p: Vector3, n: Vector3, cache: Dictionary, sh: Callable) -> Color:
	var c = cache.get(p)
	if c == null:
		c = sh.call(p, n)
		cache[p] = c
	return c

