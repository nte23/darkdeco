extends RefCounted
## Shared helpers of the decoration-only emitters (backdrop_*.gd): fast closed boxes written
## straight into a Builder's buffers (per-face mask, vertical colour ramps in WORLD y, the
## fog weight carried in the colour alpha), pyramids, arch fillets, pilasters, lit window runs
## and a cheap art-deco tower (shaft, setbacks, crown, spire).
## Axes: x east, d depth north (world z = -d), y up. Faces: 0 north (+d), 1 south, 2 east, 3 west.
## Palettes ("pal") are Arrays [ns_lo, ns_hi, ew_lo, ew_hi, top, y_lo, y_hi]: the colour of the
## faces looking north/south and east/west at y_lo and y_hi (linear in y between, clamped),
## and the roof colour. Colour alpha = fog weight (1 = full fog).

const Plan = preload("res://openworld/plan.gd")

const PROUD := 0.06        # lit panes stand this far off their wall
const EMBED := 0.2         # pilasters and crossings reach this far into their wall

# face mask bits
const F_N := 1
const F_S := 2
const F_E := 4
const F_W := 8
const F_TOP := 16
const F_BOT := 32
const F_SIDES := 15
const F_STD := 31          # sides + top (nothing is seen from straight below a tower)
const F_ALL := 63

const N_NORTH := Vector3(0, 0, -1)
const N_SOUTH := Vector3(0, 0, 1)
const N_EAST := Vector3(1, 0, 0)
const N_WEST := Vector3(-1, 0, 0)
const N_UP := Vector3(0, 1, 0)
const N_DOWN := Vector3(0, -1, 0)

# Base colours (sRGB, before fog). Wall values as gen/kit.gd (MASS / MASS_X / ROOF).
const WALL := Color("#0b1116")
const WALL_X := Color("#0d151a")
const ROOF := Color("#0b1116")
const PIL := Color("#111a20")        # pilaster fronts (before fog: as dark as the wall)
const PIL_X := Color("#131d24")
const SLOT := Color("#06090c")       # pilaster flanks: the dark slot between ribs
## FOG WEIGHTS of the facade (colour alpha): near the camera walls, piers and slots are one
## near-black slab (the painting's near fronts, flat within 2/255); with distance the piers take
## the full aerial perspective while walls lag a little and slots more, so mid and far facades
## read as light pilasters with dark slots (painting #334247 / #10171d at d 50, fins far away).
const FW_WALL := 0.8
const FW_PIL := 1.0
const FW_SLOT := 0.55
const UNDER := Color("#1c2b33")      # bridge and viaduct undersides
const FASCIA := Color("#141f26")
const TIP := Color("#53343a")        # maroon-violet crown tips (style bible: #4a2e34..#56353a)

# Lit pane colours (before fog): mostly pale cool, some warm grey, a few warm.
const WIN_COOL := Color("#71848f")
const WIN_COOL2 := Color("#83949c")
const WIN_GREY := Color("#97877a")
const WIN_WARM := Color("#d08e4d")
## CALM FACES (style "calm"): a window column is one continuous run of dark glass (DARK_RUN at the
## slots' fog weight), no lit panes; the few lit strips are placed apart (lot towers:
## backdrop_depth.gd _lit_group; big outer / far towers: lit_strips()).
const DARK_RUN := Color("#05080b")
static var dark_runs := 0
## STRIP LOG (gen/paint.gd strips_spill): the warm panes lit_strips() drew, [face, plane, t0, t1,
## y0, y1] each (a record only: what lit_strips draws is unchanged).
static var strip_log: Array = []


static func c_fw(c: Color, fw: float) -> Color:
	return Color(c.r, c.g, c.b, fw)


## Palette with a flat colour per orientation (no ramp).
static func pal(ns: Color, ew: Color, top: Color, fw := 1.0) -> Array:
	var a := c_fw(ns, fw)
	var e := c_fw(ew, fw)
	return [a, a, e, e, c_fw(top, fw), -1.0e9, 1.0e9]


## The facade palettes: walls, piers on north/south faces, piers on east/west faces.
static func wall_pal() -> Array:
	return pal(WALL, WALL_X, ROOF, FW_WALL)


static func pier_pal_n() -> Array:
	var a := c_fw(PIL, FW_PIL)
	var e := c_fw(SLOT, FW_SLOT)
	return [a, a, e, e, c_fw(ROOF, FW_WALL), -1.0e9, 1.0e9]


static func pier_pal_e() -> Array:
	var a := c_fw(SLOT, FW_SLOT)
	var e := c_fw(PIL_X, FW_PIL)
	return [a, a, e, e, c_fw(ROOF, FW_WALL), -1.0e9, 1.0e9]


## Palette with a vertical ramp: lo colours at y_lo, hi colours at y_hi.
static func pal_ramp(ns_lo: Color, ns_hi: Color, ew_lo: Color, ew_hi: Color, top: Color, y_lo: float, y_hi: float) -> Array:
	return [ns_lo, ns_hi, ew_lo, ew_hi, top, y_lo, y_hi]


static func _ramp_t(p: Array, y: float) -> float:
	var y0: float = p[5]
	var y1: float = p[6]
	if y1 - y0 > 1.0e8:
		return 0.0
	return clampf((y - y0) / (y1 - y0), 0.0, 1.0)


# ---------------------------------------------------------------------------------------------
# Raw primitives

# Opaque geometry is batched here (position, normal, colour only) and handed to the Builder's
# surface buffer by flush(): far fewer appends per vertex than GeoBuffer.add_vertex. Call
# flush(bld) before anything else writes into bld.surf, and once at the end.
static var _ly := PackedFloat32Array()   # walkable layer heights, cached by begin()
static var _depth := 450.0
static var _floor := -1.0e9     # dressing stops here (the deep cloud deck's centre)
## The piers dressed on the lot towers this build, per lot key (style "key"):
## [[face, plane, t0, t1, y0, y1, proud], ...]. The lot-name labels (emit_labels.gd) stand in front.
static var piers := {}
## LAYOUT LOG (gen/emit_backdrop.gd --bg-dump): every tower() call's inputs and the stacked parts
## it returned, in call order, so a dump can prove the layout unchanged. Off unless log_on.
static var log_on := false
static var tower_log: Array = []
static var _v := PackedVector3Array()
static var _n := PackedVector3Array()
static var _c := PackedColorArray()
# lit panes, batched the same way for bld.win
static var _wv := PackedVector3Array()
static var _wn := PackedVector3Array()
static var _wc := PackedColorArray()
static var _wu := PackedVector2Array()
static var _w0 := PackedFloat32Array()
static var _w1 := PackedFloat32Array()
static var _UV_STD := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
static var _UV_FLIP := PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)])
# CUSTOM1 of every pane: bottom boost, frame, top dim, mullion brightness (x 6 vertices)
static var _CU1 := PackedFloat32Array([0.25, 0.0, 0.15, 0.12, 0.25, 0.0, 0.15, 0.12, 0.25, 0.0, 0.15, 0.12,
	0.25, 0.0, 0.15, 0.12, 0.25, 0.0, 0.15, 0.12, 0.25, 0.0, 0.15, 0.12])


## Call once before emitting: caches the plan's layer heights.
static func begin() -> void:
	_ly = PackedFloat32Array()
	for i in Plan.LAYER_COUNT:
		_ly.append(Plan.layer_y(i))
	_depth = maxf(float(Plan.tune["depth"]), 1.0)
	_floor = Plan.bank(0).x
	piers = {}
	tower_log = []
	dark_runs = 0
	strip_log = []


## Move the batched geometry into bld.surf (UV zero, UV2 = (bld.light, 0), CUSTOM zero).
static func flush(bld) -> void:
	_flush_win(bld)
	var k := _v.size()
	if k == 0:
		return
	var buf = bld.surf
	var n0: int = buf.verts.size()
	buf.verts.append_array(_v)
	buf.normals.append_array(_n)
	buf.colors.append_array(_c)
	buf.uvs.resize(n0 + k)
	var u2 := PackedVector2Array()
	u2.resize(k)
	u2.fill(Vector2(float(bld.light), 0.0))
	buf.uv2s.append_array(u2)
	buf.c0.resize((n0 + k) * 4)
	buf.c1.resize((n0 + k) * 4)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()


static func _flush_win(bld) -> void:
	var k := _wv.size()
	if k == 0:
		return
	var buf = bld.win
	var n0: int = buf.verts.size()
	buf.verts.append_array(_wv)
	buf.normals.append_array(_wn)
	buf.colors.append_array(_wc)
	buf.uvs.append_array(_wu)
	buf.uv2s.resize(n0 + k)
	buf.c0.append_array(_w0)
	buf.c1.append_array(_w1)
	_wv = PackedVector3Array()
	_wn = PackedVector3Array()
	_wc = PackedColorArray()
	_wu = PackedVector2Array()
	_w0 = PackedFloat32Array()
	_w1 = PackedFloat32Array()


static func pending_win() -> int:
	return _wv.size()


static func pending() -> int:
	return _v.size()


## Quad a-b-c-d with one outward normal and a colour per vertex (batched, see flush()).
static func quad(_buf, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, _lw: float) -> void:
	# the same winding rule as Builder._tri (FRONT_CW)
	if ((b - a).cross(c - a)).dot(n) > 0.0:
		_v.append(a); _v.append(c); _v.append(b); _v.append(a); _v.append(d); _v.append(c)
		_c.append(ca); _c.append(cc); _c.append(cb); _c.append(ca); _c.append(cd); _c.append(cc)
	else:
		_v.append(a); _v.append(b); _v.append(c); _v.append(a); _v.append(c); _v.append(d)
		_c.append(ca); _c.append(cb); _c.append(cc); _c.append(ca); _c.append(cc); _c.append(cd)
	_n.append(n); _n.append(n); _n.append(n); _n.append(n); _n.append(n); _n.append(n)


static func tri(_buf, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color, _lw: float) -> void:
	if ((b - a).cross(c - a)).dot(n) > 0.0:
		_v.append_array([a, c, b])
		_c.append_array([ca, cc, cb])
	else:
		_v.append_array([a, b, c])
		_c.append_array([ca, cb, cc])
	_n.append_array([n, n, n])


## Axis-aligned box (x0 < x1, y0 < y1, d0 < d1) with the faces in `mask`.
static func box(bld, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, p: Array, mask := F_STD) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01 or d1 - d0 < 0.01:
		return
	# a SPLIT ramp (8th palette entry true) that starts or ends inside the box: split the sides
	# there, so the ramp is exact (vertex colours alone spread it over the whole box height)
	var ylo: float = p[5]
	var yhi: float = p[6]
	if p.size() > 7 and bool(p[7]) and mask & F_SIDES:
		var ys := [y0]
		if ylo > y0 + 0.5 and ylo < y1 - 0.5:
			ys.append(ylo)
		if yhi > y0 + 0.5 and yhi < y1 - 0.5:
			ys.append(yhi)
		if ys.size() > 1:
			ys.append(y1)
			var last := ys.size() - 2
			for i in last + 1:
				var m := mask & F_SIDES
				if i == 0:
					m |= mask & F_BOT
				if i == last:
					m |= mask & F_TOP
				_box1(bld, x0, x1, ys[i], ys[i + 1], d0, d1, p, m)
			return
	_box1(bld, x0, x1, y0, y1, d0, d1, p, mask)


static func _box1(bld, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, p: Array, mask: int) -> void:
	var buf = bld.surf
	var lw: float = bld.light
	var t0 := _ramp_t(p, y0)
	var t1 := _ramp_t(p, y1)
	var nl: Color = (p[0] as Color).lerp(p[1], t0)
	var nh: Color = (p[0] as Color).lerp(p[1], t1)
	var el: Color = (p[2] as Color).lerp(p[3], t0)
	var eh: Color = (p[2] as Color).lerp(p[3], t1)
	var tc: Color = p[4]
	var z0 := -d0
	var z1 := -d1
	if mask & F_N:
		quad(buf, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), N_NORTH, nl, nl, nh, nh, lw)
	if mask & F_S:
		quad(buf, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), N_SOUTH, nl, nl, nh, nh, lw)
	if mask & F_E:
		quad(buf, Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), N_EAST, el, el, eh, eh, lw)
	if mask & F_W:
		quad(buf, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), N_WEST, el, el, eh, eh, lw)
	if mask & F_TOP:
		quad(buf, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), N_UP, tc, tc, tc, tc, lw)
	if mask & F_BOT:
		quad(buf, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), N_DOWN, tc, tc, tc, tc, lw)


static func box_f(bld, f: Array, y0: float, y1: float, p: Array, mask := F_STD) -> void:
	box(bld, f[0], f[1], y0, y1, f[2], f[3], p, mask)


## Square pyramid (no base face) centred on (x, d), base half width hw at y0, apex at y1.
## Colours follow the palette ramp, so a ramp ending in TIP gives a maroon tip.
static func pyramid(bld, x: float, d: float, y0: float, hw: float, y1: float, p: Array) -> void:
	var buf = bld.surf
	var lw: float = bld.light
	var z := -d
	var apex := Vector3(x, y1, z)
	var t0 := _ramp_t(p, y0)
	var t1 := _ramp_t(p, y1)
	var cs := [Vector3(x - hw, y0, z + hw), Vector3(x + hw, y0, z + hw), Vector3(x + hw, y0, z - hw), Vector3(x - hw, y0, z - hw)]
	for i in 4:
		var a: Vector3 = cs[i]
		var b: Vector3 = cs[(i + 1) % 4]
		var n := (b - a).cross(apex - a).normalized()
		var mid := (a + b) * 0.5
		if n.dot(Vector3(mid.x - x, 0.0, mid.z - z)) < 0.0:
			n = -n
		var ns := absf(n.z) > absf(n.x)
		var lo: Color = (p[0] as Color).lerp(p[1], t0) if ns else (p[2] as Color).lerp(p[3], t0)
		var hi: Color = (p[0] as Color).lerp(p[1], t1) if ns else (p[2] as Color).lerp(p[3], t1)
		tri(buf, a, b, apex, n, lo, lo, hi, lw)


## Quarter-round haunch in the upper corner of an arch opening, extruded along x from x0 to x1.
## The opening's side is the plane d = dc, its crown (flat soffit) is y = yc; dir = +1 when the
## opening lies toward +d of dc, -1 toward -d. Only the front, back and curved faces are made
## (the flat faces lie against the pier and the soffit).
static func fillet_x(bld, x0: float, x1: float, dc: float, yc: float, r: float, dir: float, p: Array, segs := 5) -> void:
	var buf = bld.surf
	var lw: float = bld.light
	var cn: Color = (p[0] as Color).lerp(p[1], _ramp_t(p, yc))
	var ce: Color = (p[2] as Color).lerp(p[3], _ramp_t(p, yc))
	var cu: Color = p[4]
	var cx_d := dc + dir * r       # arc centre
	var cy := yc - r
	var corner := Vector2(dc, yc)
	var pts: Array = []
	for i in segs + 1:
		var a := float(i) / float(segs) * PI * 0.5
		# from (dc, yc - r) on the pier to (dc + dir r, yc) on the soffit
		pts.append(Vector2(cx_d - dir * r * cos(a), cy + r * sin(a)))
	for i in segs:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		# front (x0, looking west) and back (x1, looking east)
		tri(buf, Vector3(x0, corner.y, -corner.x), Vector3(x0, p0.y, -p0.x), Vector3(x0, p1.y, -p1.x), N_WEST, ce, ce, ce, lw)
		tri(buf, Vector3(x1, corner.y, -corner.x), Vector3(x1, p0.y, -p0.x), Vector3(x1, p1.y, -p1.x), N_EAST, ce, ce, ce, lw)
		# curved face, normal toward the arc centre
		var m := (p0 + p1) * 0.5
		var nn := Vector2(cx_d - m.x, cy - m.y).normalized()
		var n := Vector3(0.0, nn.y, -nn.x)
		var col: Color = cu if nn.y < -0.6 else cn
		quad(buf, Vector3(x0, p0.y, -p0.x), Vector3(x1, p0.y, -p0.x), Vector3(x1, p1.y, -p1.x), Vector3(x0, p1.y, -p1.x), n, col, col, col, col, lw)


## The same haunch for a span along x (an opening side at x = xc, extruded along d from d0 to d1).
static func fillet_d(bld, d0: float, d1: float, xc: float, yc: float, r: float, dir: float, p: Array, segs := 5) -> void:
	var buf = bld.surf
	var lw: float = bld.light
	var cn: Color = (p[0] as Color).lerp(p[1], _ramp_t(p, yc))
	var cu: Color = p[4]
	var ce: Color = (p[2] as Color).lerp(p[3], _ramp_t(p, yc))
	var cx := xc + dir * r
	var cy := yc - r
	var pts: Array = []
	for i in segs + 1:
		var a := float(i) / float(segs) * PI * 0.5
		pts.append(Vector2(cx - dir * r * cos(a), cy + r * sin(a)))
	for i in segs:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		tri(buf, Vector3(xc, yc, -d0), Vector3(p0.x, p0.y, -d0), Vector3(p1.x, p1.y, -d0), N_SOUTH, cn, cn, cn, lw)
		tri(buf, Vector3(xc, yc, -d1), Vector3(p0.x, p0.y, -d1), Vector3(p1.x, p1.y, -d1), N_NORTH, cn, cn, cn, lw)
		var m := (p0 + p1) * 0.5
		var nn := Vector2(cx - m.x, cy - m.y).normalized()
		var n := Vector3(nn.x, nn.y, 0.0)
		var col: Color = cu if nn.y < -0.6 else ce
		quad(buf, Vector3(p0.x, p0.y, -d0), Vector3(p0.x, p0.y, -d1), Vector3(p1.x, p1.y, -d1), Vector3(p1.x, p1.y, -d0), n, col, col, col, col, lw)


# ---------------------------------------------------------------------------------------------
# Facade details

## Face geometry of footprint f = [x0, x1, d0, d1]: [plane coordinate, along_lo, along_hi].
static func face_of(f: Array, face: int) -> Array:
	match face:
		0:
			return [f[3], f[0], f[1]]
		1:
			return [f[2], f[0], f[1]]
		2:
			return [f[1], f[2], f[3]]
		_:
			return [f[0], f[2], f[3]]


static func face_normal(face: int) -> Vector3:
	return [N_NORTH, N_SOUTH, N_EAST, N_WEST][face]


## A shallow rib on a face (plane coordinate `plane`) from along-coordinate t0 to t1.
## pn = palette for ribs on north/south faces, pe for ribs on east/west faces.
static func pilaster(bld, face: int, plane: float, t0: float, t1: float, y0: float, y1: float, proud: float, pn: Array, pe: Array, bottom: bool, top := true) -> void:
	var m := F_SIDES | (F_BOT if bottom else 0) | (F_TOP if top else 0)
	match face:
		0:
			box(bld, t0, t1, y0, y1, plane - EMBED, plane + proud, pn, m & ~F_S)
		1:
			box(bld, t0, t1, y0, y1, plane - proud, plane + EMBED, pn, m & ~F_N)
		2:
			box(bld, plane - EMBED, plane + proud, y0, y1, t0, t1, pe, m & ~F_W)
		_:
			box(bld, plane - proud, plane + EMBED, y0, y1, t0, t1, pe, m & ~F_E)


## One lit pane (or a stacked run of `rows` panes, cols side by side) on a face, PROUD off the
## plane, from along-coordinate t0 to t1, y0 to y1. col.a = fog weight. Writes into bld.win.
static func pane(bld, face: int, plane: float, t0: float, t1: float, y0: float, y1: float, col: Color, rows: int, cols: int, bar_hw: float, intensity: float) -> void:
	var a: Vector3
	var c: Vector3
	var n: Vector3
	match face:
		0:
			var z := -(plane + PROUD)
			a = Vector3(t1, 0, z)
			c = Vector3(t0, 0, z)
			n = N_NORTH
		1:
			var z := -(plane - PROUD)
			a = Vector3(t0, 0, z)
			c = Vector3(t1, 0, z)
			n = N_SOUTH
		2:
			var x := plane + PROUD
			a = Vector3(x, 0, -t0)
			c = Vector3(x, 0, -t1)
			n = N_EAST
		_:
			var x := plane - PROUD
			a = Vector3(x, 0, -t1)
			c = Vector3(x, 0, -t0)
			n = N_WEST
	# window shader: CUSTOM0 = (cols, rows, bar half width, intensity), CUSTOM1 = (bottom boost,
	# frame, top dim, mullion brightness); UV (0,0) bottom-left .. (1,1) top-right
	var bl := Vector3(a.x, y0, a.z)
	var br := Vector3(c.x, y0, c.z)
	var tr := Vector3(c.x, y1, c.z)
	var tl := Vector3(a.x, y1, a.z)
	if ((br - bl).cross(tr - bl)).dot(n) > 0.0:
		_wv.append(bl); _wv.append(tr); _wv.append(br); _wv.append(bl); _wv.append(tl); _wv.append(tr)
		_wu.append_array(_UV_FLIP)
	else:
		_wv.append(bl); _wv.append(br); _wv.append(tr); _wv.append(bl); _wv.append(tr); _wv.append(tl)
		_wu.append_array(_UV_STD)
	_wn.append(n); _wn.append(n); _wn.append(n); _wn.append(n); _wn.append(n); _wn.append(n)
	_wc.append(col); _wc.append(col); _wc.append(col); _wc.append(col); _wc.append(col); _wc.append(col)
	var q := PackedFloat32Array([float(cols), float(rows), bar_hw, intensity])
	_w0.append_array(q); _w0.append_array(q); _w0.append_array(q)
	_w0.append_array(q); _w0.append_array(q); _w0.append_array(q)
	_w1.append_array(_CU1)


## A column of lit panes up a face, from ya to yb: lit runs and dark gaps alternate (sampled as
## run lengths, so the cost is per run, not per storey). gap_mean(y) = mean dark storeys at y.
## st = {"t0", "w", "storey", "pane_h", "cols", "colors": [Color..], "fw", "dense": Callable or null}
## Layer clear zones are skipped by the caller (pass one ya..yb segment at a time).
static func window_column(bld, rng: RandomNumberGenerator, face: int, plane: float, ya: float, yb: float, st: Dictionary) -> int:
	var storey: float = st["storey"]
	var ph: float = st["pane_h"]
	var t0: float = st["t0"]
	var w: float = st["w"]
	var cols: int = st.get("cols", 1)
	var gap_k: float = st.get("gap", 1.0)
	var colors: Array = st["colors"]
	var dry: bool = st.get("dry", false)   # draw nothing, only make the same random draws
	var sill := (storey - ph) * 0.5
	# storeys on a global grid, so neighbouring columns line up
	var k := int(ceil((ya - sill) / storey))
	var k_end := int(floor((yb - sill - ph) / storey))
	var made := 0
	# start somewhere in a gap
	k += rng.randi_range(0, 4)
	while k <= k_end:
		var y := k * storey + sill
		var run := 1 + int(floor(-log(1.0 - rng.randf() * 0.999) * 1.3))
		run = mini(run, mini(7, k_end - k + 1))
		var col: Color = colors[rng.randi_range(0, colors.size() - 1)]
		var y_top := (k + run - 1) * storey + sill + ph
		var bar := (storey - ph) * 0.5 / maxf(y_top - y, 0.1)
		if not dry:
			pane(bld, face, plane, t0, t0 + w, y, y_top, col, run, cols, bar, 1.0)
		made += 1
		k += run
		# dark gap: mostly short, sometimes a long break
		var mean := _gap_mean(y) * gap_k
		var g := 1 + int(floor(-log(1.0 - rng.randf() * 0.999) * mean))
		if rng.randf() < 0.1:
			g += rng.randi_range(10, 40)
		k += g
	return made


## Dress one face of footprint f between ya and yb (ya rests on something: ground, a base or a
## lower tier): maybe a group of ribs, then lit window columns (in the slots between the ribs,
## or loose on a plain face). Ribs and window columns are interrupted only by s["bands"]
## ([face, plane, t0, t1, y0, y1]: what actually stands on the face, e.g. a walkway run or a stair
## door; panes keep 0.5 m more), and run on unbroken elsewhere; every rib piece is capped.
## s = {"ribbed": bool, "storey", "pane_h", "colors", "cols": [lo, hi] loose columns, "slot_p",
## "pn", "pe", "gap", "pair_p", "bands"}.
## Returns [ribs, pane quads].
static func dress_face(bld, rng: RandomNumberGenerator, face: int, f: Array, ya: float, yb: float, s: Dictionary) -> Array:
	var fo := face_of(f, face)
	var plane: float = fo[0]
	var lo: float = fo[1]
	var hi: float = fo[2]
	var L := hi - lo
	var ribs := 0
	var panes := 0
	if L < 8.0 or yb - ya < 8.0:
		return [0, 0]
	var slots: Array = []
	var rib_lo := maxf(ya, _floor)
	if bool(s.get("ribbed", false)) and L >= 18.0 and yb - rib_lo > 8.0 and rng.randf() < float(s.get("rib_face_p", 0.5)):
		var n := rng.randi_range(2, 4)
		var wp := rng.randf_range(1.5, 3.0)
		var sl := rng.randf_range(4.0, 8.0)
		var proud := rng.randf_range(0.4, 0.8)
		if s.has("piers"):
			# broad piers with dark slots over most of the face (the painting's mid facades:
			# pilasters 1.2-2 m at d 50, far towers' facets; seen from 100-300 m they read as
			# separate shafts): {"w": [lo, hi], "slot": [lo, hi], "proud": [lo, hi], "cover": [lo, hi]}
			var pp: Dictionary = s["piers"]
			wp = rng.randf_range(pp["w"][0], pp["w"][1])
			sl = rng.randf_range(pp["slot"][0], pp["slot"][1])
			proud = rng.randf_range(pp["proud"][0], pp["proud"][1])
			var cover := rng.randf_range(pp["cover"][0], pp["cover"][1])
			n = maxi(2, int(floor(((L - 6.0) * cover + sl) / (wp + sl))))
		while n > 2 and n * wp + (n - 1) * sl > L - 6.0:
			n -= 1
		var G := n * wp + (n - 1) * sl
		if G <= L - 6.0:
			var t := lo + 3.0 + (L - 6.0 - G) * (0.5 if rng.randf() < 0.5 else rng.randf_range(0.0, 1.0))
			# BANDS: what actually stands on this face ([face, plane, t0, t1, y0, y1]: walkway runs,
			# stair doors, doorways, lift shafts, docks, shops): a pier is interrupted only there and
			# runs on unbroken everywhere else; every piece is a closed box (capped top and bottom)
			var bands: Array = s.get("bands", [])
			for i in n:
				var segs := _cut(rib_lo, yb - 1.5, _blocked(bands, face, plane, t - 0.5, t + wp + 0.5, 0.0))
				for sg in segs:
					if sg[1] - sg[0] < 4.0:
						continue
					pilaster(bld, face, plane, t, t + wp, sg[0], sg[1], proud, s["pn"], s["pe"], true, true)
					if s.has("key"):
						if not piers.has(s["key"]):
							piers[s["key"]] = []
						piers[s["key"]].append([face, plane, t, t + wp, sg[0], sg[1], proud])
					ribs += 1
				if i < n - 1:
					slots.append([t + wp, t + wp + sl])
					if s.has("slots_out"):
						(s["slots_out"] as Array).append([face, plane, t + wp, t + wp + sl, rib_lo, yb - 1.5])
				t += wp + sl
	var cols: Array = []   # [t0, w, ncols]
	if not slots.is_empty():
		for sl2 in slots:
			if rng.randf() < float(s.get("slot_p", 0.45)):
				var sw: float = float(sl2[1]) - float(sl2[0])
				var w := minf(rng.randf_range(0.5, 1.0), sw - 2.0)
				cols.append([(float(sl2[0]) + float(sl2[1]) - w) * 0.5, w, 1, sw])
	else:
		var rr: Array = s.get("cols", [1, 3])
		var nc := rng.randi_range(int(rr[0]), int(rr[1]))
		for i in nc:
			var pair := rng.randf() < float(s.get("pair_p", 0.3))
			var w := rng.randf_range(1.2, 2.0) if pair else rng.randf_range(0.35, 0.9)
			if L < w + 8.0:
				continue
			cols.append([rng.randf_range(lo + 4.0, hi - 4.0 - w), w, 2 if pair else 1])
	if cols.is_empty():
		return [ribs, 0]
	var wlo := maxf(ya + 1.0, _floor)
	var wbands: Array = s.get("bands", [])
	var calm: bool = s.get("calm", false)
	for c in cols:
		var st := {"t0": c[0], "w": c[1], "cols": c[2], "storey": s["storey"], "pane_h": s["pane_h"] * rng.randf_range(0.85, 1.1),
			"colors": s["colors"], "gap": float(s.get("gap", 1.0)) * rng.randf_range(0.7, 1.4), "dry": calm}
		var segs2 := _cut(wlo, yb - 3.0, _blocked(wbands, face, plane, float(c[0]) - 0.5, float(c[0]) + float(c[1]) + 0.5, 0.5))
		if calm:
			# one dark glass run per unbroken stretch: at least 1 m wide (in a slot: the slot less 0.6 m
			# each side), centred where the lit column was
			var mid := float(c[0]) + float(c[1]) * 0.5
			var dw := maxf(float(c[1]), 1.0 if int(c[2]) == 1 else 2.0)
			if c.size() > 3:
				dw = clampf(float(c[3]) - 1.2, 0.8, 2.4)
			for sg in segs2:
				if float(sg[1]) - float(sg[0]) >= 8.0:
					dark_run(bld, face, plane, mid - dw * 0.5, mid + dw * 0.5, sg[0], sg[1])
		if bool(s.get("layers", true)):
			# a fresh start at every layer height (no gap there): the lit runs cluster round the
			# layers as before, the column itself is not interrupted
			segs2 = _split_at(segs2, _ly)
		for sg in segs2:
			if sg[1] - sg[0] < float(s["storey"]) * 1.5:
				continue
			var made := window_column(bld, rng, face, plane, sg[0], sg[1], st)
			if not calm:
				panes += made
	return [ribs, panes]


## A run of dark glass on a face (an opaque quad PROUD off the plane, like a pane, but unlit):
## the calm faces' window runs.
static func dark_run(bld, face: int, plane: float, t0: float, t1: float, y0: float, y1: float) -> void:
	var col := c_fw(DARK_RUN, FW_SLOT)
	var n := face_normal(face)
	var a: Vector3
	var c: Vector3
	match face:
		0:
			a = Vector3(t0, 0, -(plane + PROUD))
			c = Vector3(t1, 0, -(plane + PROUD))
		1:
			a = Vector3(t0, 0, -(plane - PROUD))
			c = Vector3(t1, 0, -(plane - PROUD))
		2:
			a = Vector3(plane + PROUD, 0, -t0)
			c = Vector3(plane + PROUD, 0, -t1)
		_:
			a = Vector3(plane - PROUD, 0, -t0)
			c = Vector3(plane - PROUD, 0, -t1)
	quad(null, Vector3(a.x, y0, a.z), Vector3(c.x, y0, c.z), Vector3(c.x, y1, c.z), Vector3(a.x, y1, a.z), n, col, col, col, col, 0.0)
	dark_runs += 1


## A random lit-pane colour list (alpha = fog weight): mostly pale cool, some warm grey, a few warm.
static func pane_colors(rng: RandomNumberGenerator, fw: float, warm_p := 0.08) -> Array:
	var out: Array = []
	for i in 12:
		var r := rng.randf()
		var c: Color = WIN_COOL if r < 0.55 else (WIN_COOL2 if r < 0.8 else WIN_GREY)
		if rng.randf() < warm_p:
			c = WIN_WARM
		out.append(c_fw(c, fw))
	return out


## Mean dark storeys between lit runs at height y: short near the walkable layers, longer
## between them, growing slowly with depth below layer 0 (but never stopping).
static func _gap_mean(y: float) -> float:
	var near := 1.0e9
	for ly in _ly:
		near = minf(near, absf(y - ly))
	var m := 5.0
	if near < 30.0:
		m = lerpf(2.0, 5.0, near / 30.0)
	if y < 0.0:
		m += minf(-y / _depth, 1.0) * 5.0
	return m


## The y intervals [y0 - m, y1 + m] of the bands on face `face`, plane `plane` that overlap t0..t1.
static func _blocked(bands: Array, face: int, plane: float, t0: float, t1: float, m: float) -> Array:
	var out: Array = []
	for o in bands:
		if int(o[0]) == face and absf(float(o[1]) - plane) < 0.05 and t1 > float(o[2]) and t0 < float(o[3]):
			out.append([float(o[4]) - m, float(o[5]) + m])
	return out


## The segments split at every height in ys that falls inside one.
static func _split_at(segs: Array, ys) -> Array:
	var out: Array = segs
	for yv in ys:
		var y := float(yv)
		var nx: Array = []
		for sg in out:
			if y > float(sg[0]) and y < float(sg[1]):
				nx.append([sg[0], y])
				nx.append([y, sg[1]])
			else:
				nx.append(sg)
		out = nx
	return out


## ya..yb minus the intervals ivs, as [y0, y1] segments.
static func _cut(ya: float, yb: float, ivs: Array) -> Array:
	var segs: Array = [[ya, yb]]
	for iv in ivs:
		var lo: float = iv[0]
		var hi: float = iv[1]
		var out: Array = []
		for s in segs:
			var a: float = s[0]
			var b: float = s[1]
			if hi <= a or lo >= b:
				out.append(s)
				continue
			if lo > a:
				out.append([a, lo])
			if hi < b:
				out.append([hi, b])
		segs = out
	return segs


## [y0, y1] segments of ya..yb that keep `below` m under and `above` m over every walkable layer.
static func layer_free(ya: float, yb: float, below: float, above: float) -> Array:
	return free_of(_ly, ya, yb, below, above)


## The same for an explicit list of heights (e.g. only the layers a lot carries).
static func free_of(levels, ya: float, yb: float, below: float, above: float) -> Array:
	var segs: Array = [[ya, yb]]
	for lv in levels:
		var ly := float(lv)
		if ly + above <= ya or ly - below >= yb:
			continue
		var lo := ly - below
		var hi := ly + above
		var out: Array = []
		for s in segs:
			var a: float = s[0]
			var b: float = s[1]
			if hi <= a or lo >= b:
				out.append(s)
				continue
			if lo > a:
				out.append([a, lo])
			if hi < b:
				out.append([hi, b])
		segs = out
	return segs


## True when no walkable layer lies within `margin` of the band y0..y1.
static func clear_of_layers(y0: float, y1: float, margin: float) -> bool:
	for ly in _ly:
		if ly > y0 - margin and ly < y1 + margin:
			return false
	return true


# ---------------------------------------------------------------------------------------------
# A cheap art-deco tower

## Builds a tower on footprint f = [x0, x1, d0, d1] from y0 to roof `top` (spire above that):
## 0-2 mid-shaft setbacks, 1-3 crown tiers, maybe a spire. o = {"spire_p", "max_y" (nothing
## above), "tip": bool (maroon tip on the top 5-20 m of the highest piece), "pal", "setback_p",
## "tiers_min" (crown tiers at least), "top": Callable(f, y0, y_roof, y_lim, tip, steps_below) -> bool}.
## TOP (o.top, gen/tops.gd): the crown tiers and spire are still rolled (the same random draws, so
## every later draw of the caller's generator is unchanged) but not drawn; instead the callable
## draws one blunt top on the shaft's footprint from the shaft top (y0) with the old flat roof at
## y_roof (the crown's top) and the old spire's tip as its ceiling y_lim; if it returns false, the
## crown tiers are drawn as before (without a spire).
## Returns the stacked parts [[f, y0, y1], ...] (bottom up) for facade dressing.
static func tower(bld, rng: RandomNumberGenerator, f: Array, y0: float, top: float, o: Dictionary) -> Array:
	var p: Array = o["pal"]
	var parts: Array = []
	var w: float = minf(f[1] - f[0], f[3] - f[2])
	var h := top - y0
	if h < 4.0 or w < 3.0:
		if log_on:
			tower_log.append([f, y0, top, o.get("max_y", 1.0e9), parts])
		return parts
	var max_y: float = o.get("max_y", 1.0e9)
	top = minf(top, max_y)
	h = top - y0
	# crown tiers
	var n := 1 + int(rng.randf() < 0.6) + int(rng.randf() < 0.35)
	n = maxi(n, int(o.get("tiers_min", 1)))
	var crown_h := 0.0
	for i in n:
		crown_h += 0.45 * w * pow(0.8, i)
	crown_h = minf(crown_h, h * 0.3)
	var shaft_top := top - crown_h
	var cur: Array = f.duplicate()
	var y := y0
	# mid-shaft setbacks on tall shafts
	# BLUNT (o.blunt, pass 3 item 5; the outer city and the far skyline): at most ONE setback, and a
	# real one (BLUNT_IN of the width per side, from the same draws), never a ladder of 5-13 %
	# nibbles that read as the rejected stepped pyramid. Every draw and every decision that feeds a
	# later draw (the crown tiers' fit, the spire, the steps the top is told) follows the stack as it
	# would have been (cur_raw, y_raw, raw_steps), so the caller's generator runs on unchanged.
	var blunt: bool = o.get("blunt", false)
	var cur_raw: Array = cur
	var y_raw := y
	var raw_steps := 0
	if h > 3.0 * w and rng.randf() < float(o.get("setback_p", 0.55)):
		var ns := 1 + int(rng.randf() < 0.4)
		for i in ns:
			var ys := lerpf(y_raw, shaft_top, rng.randf_range(0.45, 0.8))
			var two := _inset_k(rng, cur_raw, 0.05, 0.13, BLUNT_IN.x, BLUNT_IN.y)
			var nf: Array = two[1]
			if nf[1] - nf[0] < 6.0 or nf[3] - nf[2] < 6.0 or ys - y_raw < 10.0:
				break
			raw_steps += 1
			cur_raw = nf
			y_raw = ys
			if blunt:
				var bf: Array = _inset_k_apply(cur, two[2])
				if i > 0 or bf[1] - bf[0] < 6.0 or bf[3] - bf[2] < 6.0:
					continue
				nf = bf
			box_f(bld, cur, y, ys, p)
			parts.append([cur, y, ys])
			cur = nf
			y = ys
	box_f(bld, cur, y, shaft_top, p)
	parts.append([cur, y, shaft_top])
	y = shaft_top
	var top_cb = o.get("top", null)
	var cur_shaft: Array = cur
	cur = cur_raw
	if o.has("raw_top"):
		# the top part as the stack would have been (callers whose later draws depend on it)
		(o["raw_top"] as Array).append_array([cur_raw, y_raw, shaft_top])
	# TIP (o.tip): the maroon-violet tip (TIP, almost unfogged) on the top TIP_LEN of the highest
	# piece only: the spire if there is one, else the last crown tier (split so the ramp covers
	# only its top). The crown tiers are collected first and emitted once that is known.
	var tip: bool = o.get("tip", false)
	var cw: float = minf(cur[1] - cur[0], cur[3] - cur[2])
	var th_total := crown_h
	var tiers: Array = []   # [footprint, y0, y1]
	for i in n:
		var nf := _inset(rng, cur, 0.08, 0.2)
		if nf[1] - nf[0] < 3.0 or nf[3] - nf[2] < 3.0:
			break
		var th := th_total * (0.45 * pow(0.8, i)) / maxf(_crown_sum(n), 0.01)
		tiers.append([nf, y, y + th])
		cur = nf
		y += th
	var spire := rng.randf() < float(o.get("spire_p", 0.5)) and y < max_y - 6.0
	if top_cb != null:
		var apex := y
		if spire:
			var sh2 := minf(cw * rng.randf_range(0.35, 1.3), max_y - y)
			var k2 := rng.randf()
			if k2 < 0.5:
				rng.randf_range(0.08, 0.15)
			elif k2 < 0.8:
				rng.randf_range(0.11, 0.17)
			apex = y + sh2
		if not bool((top_cb as Callable).call(cur_shaft, shaft_top, y, minf(maxf(apex, y), max_y), tip, raw_steps)) and not blunt:
			for tr in tiers:
				box_f(bld, tr[0], tr[1], tr[2], p)
		if log_on:
			tower_log.append([f, y0, top, max_y, parts])
		return parts
	for i in tiers.size():
		var tr: Array = tiers[i]
		if tip and not spire and i == tiers.size() - 1:
			var L := clampf((float(tr[2]) - float(tr[1])) * 0.6, TIP_LEN.x, TIP_LEN.y)
			var ys := maxf(float(tr[1]), float(tr[2]) - L)
			box_f(bld, tr[0], tr[1], ys, p, F_SIDES)
			box_f(bld, tr[0], ys, tr[2], _tip_pal(p, ys, tr[2]))
		else:
			box_f(bld, tr[0], tr[1], tr[2], p)
	# spire
	if spire:
		var tw: float = minf(cur[1] - cur[0], cur[3] - cur[2])
		var sh := minf(cw * rng.randf_range(0.35, 1.3), max_y - y)
		var cx: float = (cur[0] + cur[1]) * 0.5
		var cd: float = (cur[2] + cur[3]) * 0.5
		var apex := y + sh
		var k := rng.randf()
		if k < 0.5:
			pyramid(bld, cx, cd, y, tw * rng.randf_range(0.08, 0.15), apex, _tip_pal(p, maxf(y, apex - TIP_LEN.y), apex) if tip else p)
		elif k < 0.8:
			var hw := tw * rng.randf_range(0.11, 0.17)
			var yy := y
			for i in 3:
				var t := sh * (0.12 - i * 0.02)
				box(bld, cx - hw, cx + hw, yy, yy + t, cd - hw, cd + hw, p)
				yy += t
				hw *= 0.72
			pyramid(bld, cx, cd, yy, hw, apex, _tip_pal(p, maxf(yy, apex - TIP_LEN.y), apex) if tip else p)
		else:
			var mw := clampf(tw * 0.04, 1.0, 2.5)
			var ym := y + sh * 0.85
			box(bld, cx - mw * 2.5, cx + mw * 2.5, y, y + minf(6.0, sh * 0.1), cd - mw * 2.5, cd + mw * 2.5, p)
			box(bld, cx - mw, cx + mw, y, ym, cd - mw, cd + mw, p)
			pyramid(bld, cx, cd, ym, mw, apex, _tip_pal(p, maxf(ym, apex - TIP_LEN.y), apex) if tip else p)
	if log_on:
		tower_log.append([f, y0, top, max_y, parts])
	return parts


## Lengths (m) of the maroon tip: min, max.
const TIP_LEN := Vector2(5.0, 20.0)
## Fog weight of the tip: almost none, so it keeps the style bible's #4a2e34..#56353a at any distance.
const TIP_FW := 0.08


## A ramp from palette p's colours at y0 to the maroon TIP at y1.
static func _tip_pal(p: Array, y0: float, y1: float) -> Array:
	var t := _ramp_t(p, y0)
	var tc := c_fw(TIP, TIP_FW)
	return [(p[0] as Color).lerp(p[1], t), tc, (p[2] as Color).lerp(p[3], t), tc, p[4], y0, maxf(y1, y0 + 0.5)]


## A group of 3-4 tall lit strips high on the top shaft of a big tower: cool above, warm at the
## feet (each strip a cool pane over a shorter warm one). parts = DK.tower()'s result.
## Returns the number of strips.
## n_less: that many strips fewer per group (the same random draws).
## cap_dark: the strip's upper part is dark glass (dark_run) instead of the pale cool pane (the
## two-tone gave the generated strips away beside the heroes'); the same random draws.
static func lit_strips(bld, rng: RandomNumberGenerator, parts: Array, fw: float, h_lo: float, h_hi: float, n_less := 0, cap_dark := false) -> int:
	if parts.is_empty():
		return 0
	var sh: Array = parts[parts.size() - 1]
	var sf: Array = sh[0]
	var y1: float = float(sh[2]) - 6.0
	var hh := minf(rng.randf_range(h_lo, h_hi), (float(sh[2]) - float(sh[1])) * 0.6)
	if hh < 20.0:
		return 0
	var face := rng.randi_range(0, 3)
	var fo := face_of(sf, face)
	var L: float = float(fo[2]) - float(fo[1])
	var n := rng.randi_range(3, 4)
	var sw := clampf(L * 0.05, 2.5, 6.0)
	var sp := sw * rng.randf_range(0.6, 1.2)
	var total := n * sw + (n - 1) * sp
	if total > L - 8.0:
		return 0
	var t0: float = float(fo[1]) + (L - total) * 0.5
	if n_less > 0:
		# fewer strips, centred where the full group was (the fit test above stays the full group's)
		n = maxi(n - n_less, 1)
		t0 += (total - (n * sw + (n - 1) * sp)) * 0.5
	var cool := c_fw(Color("#8a9aa3"), fw)
	var warm := c_fw(Color("#c0905e"), fw)
	var yw := y1 - hh * rng.randf_range(0.25, 0.35)
	for i in n:
		var a := t0 + i * (sw + sp)
		if cap_dark:
			dark_run(bld, face, fo[0], a, a + sw, yw + 0.6, y1)
		else:
			pane(bld, face, fo[0], a, a + sw, yw + 0.6, y1, cool, 1, 1, 0.0, 1.0)
		pane(bld, face, fo[0], a, a + sw, y1 - hh, yw, warm, 1, 1, 0.0, 1.0)
	strip_log.append([face, fo[0], t0, t0 + n * sw + (n - 1) * sp, y1 - hh, yw])
	return n


static func _crown_sum(n: int) -> float:
	var s := 0.0
	for i in n:
		s += 0.45 * pow(0.8, i)
	return s


## A blunt tower's one setback steps in this share of the width per side (min, max).
const BLUNT_IN := Vector2(0.15, 0.21)


## _inset() with the same random draws: [the shares drawn, _inset()'s footprint, the shares mapped
## from lo..hi onto k_lo..k_hi] (apply those with _inset_k_apply()).
static func _inset_k(rng: RandomNumberGenerator, f: Array, lo: float, hi: float, k_lo: float, k_hi: float) -> Array:
	var a := rng.randf_range(lo, hi)
	var sym := rng.randf() < 0.55
	var b := rng.randf_range(lo, hi)
	var a2 := a if sym else rng.randf_range(lo, hi)
	var b2 := b if sym else rng.randf_range(lo, hi)
	var ks := [a, a2, b, b2]
	var km: Array = ks.map(func(v): return k_lo + (float(v) - lo) / (hi - lo) * (k_hi - k_lo))
	return [ks, _inset_k_apply(f, ks), km]


static func _inset_k_apply(f: Array, k: Array) -> Array:
	var w: float = f[1] - f[0]
	var dd: float = f[3] - f[2]
	return [f[0] + w * float(k[0]), f[1] - w * float(k[1]), f[2] + dd * float(k[2]), f[3] - dd * float(k[3])]


static func _inset(rng: RandomNumberGenerator, f: Array, lo: float, hi: float) -> Array:
	var w: float = f[1] - f[0]
	var dd: float = f[3] - f[2]
	var a := rng.randf_range(lo, hi)
	var sym := rng.randf() < 0.55
	var b := rng.randf_range(lo, hi)
	return [f[0] + w * a, f[1] - w * (a if sym else rng.randf_range(lo, hi)),
		f[2] + dd * b, f[3] - dd * (b if sym else rng.randf_range(lo, hi))]
