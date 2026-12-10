extends RefCounted
## CELL SOLIDS for scene "club": a building part described as ordered axis-aligned boxes painted
## into a grid of cells (a material id each; 0 = air), whose OUTER skin is emitted as closed quads
## with explicit outward normals. Later boxes overwrite earlier ones, so a recess is a box of air
## and a pier inside it a box of stone again. Faces appear only between stone and air, so the
## result is always a closed solid (the inside check stays 0) however the boxes overlap.
## KEEP (id 255) marks cells another builder fills (an arch's curved spandrels): they count as
## solid for their neighbours and emit nothing themselves.
##
##   var s := Solid.new()
##   s.add(x0, x1, y0, y1, d0, d1, mat)      # d = north, world z = -d
##   s.cut_y(y)                              # an extra horizontal cut (gradient stops)
##   s.light_zone(aabb_min, aabb_max, tile)  # faces in here are split into tiles of `tile` m
##   s.emit(b, shade)                        # shade: Callable(p, n, mat) -> Color
##
## Faces of the same material in a row along the face are merged where no light zone splits them,
## so a big blind wall stays a few tall quads (cut only at the y breaks the gradient needs).

const KEEP := 255

var _ops: Array = []
var _xs := {}
var _ys := {}
var _ds := {}
var _zones: Array = []
var _cuts: Array = []
## pass 5 fix round: an optional per-face FOG WEIGHT, Callable(centre_world, n, mat) -> float (the
## builder's b.fog for that face). Deep shadowed recesses keep their dark through the city's haze
## (the casino paints its light with a fog weight 0.45 the same way); unset = b.fog.
var fog_fn := Callable()


func add(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, mat: int) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001 or d1 - d0 < 0.001:
		return
	_ops.append([x0, x1, y0, y1, d0, d1, mat])
	_xs[snappedf(x0, 0.001)] = true
	_xs[snappedf(x1, 0.001)] = true
	_ys[snappedf(y0, 0.001)] = true
	_ys[snappedf(y1, 0.001)] = true
	_ds[snappedf(d0, 0.001)] = true
	_ds[snappedf(d1, 0.001)] = true


func cut_y(y: float) -> void:
	_ys[snappedf(y, 0.001)] = true
	_cuts.append(y)


## A copy holding only what lies in d0 .. d1 (every box clipped to it; light zones and cuts kept).
## Emitting a part as a few such slabs keeps each cell grid small (the grid is the product of ALL
## the part's x, y and d breaks): a slab's faces on the cut planes lie inside the stone and never show.
func clipped_d(d0: float, d1: float):
	var o = get_script().new()
	for op in _ops:
		var a := maxf(float(op[4]), d0)
		var c := minf(float(op[5]), d1)
		if c - a < 0.001:
			continue
		o.add(op[0], op[1], op[2], op[3], a, c, op[6])
	for y in _cuts:
		o.cut_y(y)
	o._zones = _zones
	o.fog_fn = fog_fn
	return o


## Faces whose centre lies inside min..max (x, y, d) are split into tiles about `tile` m.
func light_zone(mn: Vector3, mx: Vector3, tile: float) -> void:
	_zones.append([mn, mx, tile])


func _tile_for(c: Vector3) -> float:
	var t := 0.0
	for z in _zones:
		var mn: Vector3 = z[0]
		var mx: Vector3 = z[1]
		if c.x >= mn.x and c.x <= mx.x and c.y >= mn.y and c.y <= mx.y and c.z >= mn.z and c.z <= mx.z:
			t = float(z[2]) if t == 0.0 else minf(t, float(z[2]))
	return t


static func _sorted(dict: Dictionary) -> PackedFloat64Array:
	var a := PackedFloat64Array(dict.keys())
	a.sort()
	return a


static func _idx(arr: PackedFloat64Array, v: float) -> int:
	return arr.bsearch(snappedf(v, 0.001))


func emit(b, shade: Callable) -> void:
	var xs := _sorted(_xs)
	var ys := _sorted(_ys)
	var ds := _sorted(_ds)
	var nx := xs.size() - 1
	var ny := ys.size() - 1
	var nd := ds.size() - 1
	if nx < 1 or ny < 1 or nd < 1:
		return
	var cells := PackedByteArray()
	cells.resize(nx * ny * nd)
	cells.fill(0)
	for o in _ops:
		var i0 := _idx(xs, o[0])
		var i1 := _idx(xs, o[1])
		var j0 := _idx(ys, o[2])
		var j1 := _idx(ys, o[3])
		var k0 := _idx(ds, o[4])
		var k1 := _idx(ds, o[5])
		var m: int = o[6]
		for j in range(j0, j1):
			for k in range(k0, k1):
				var base := (j * nd + k) * nx
				for i in range(i0, i1):
					cells[base + i] = m
	# pass 5 (build time): the faces are found in one flat scan with integer strides (no arrays
	# per cell), then emitted; the shade of a corner shared by neighbouring tiles is computed once
	var runs: Array = []
	for dir in 6:
		var axis := dir >> 1
		var sgn := 1 if (dir & 1) == 0 else -1
		_scan_dir(cells, xs, ys, ds, nx, ny, nd, axis, sgn, runs)
	for r in runs:
		_face(b, shade, xs, ys, ds, r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8])


## All faces looking along (axis, sgn), merged along the face's horizontal axis (x for faces
## looking along d, d for faces looking along x, x for faces looking up or down); appends
## [axis, sgn, a, o, oa, ma, m0, m1, mat] to runs.
func _scan_dir(cells: PackedByteArray, xs, ys, ds, nx: int, ny: int, nd: int, axis: int, sgn: int, runs: Array) -> void:
	var dims := [nx, ny, nd]
	var strides := [1, nd * nx, nx]     # index = j * nd * nx + k * nx + i
	var ma: int = 2 if axis == 0 else 0
	var oa: int = 3 - axis - ma
	var na: int = dims[axis]
	var nm: int = dims[ma]
	var no: int = dims[oa]
	var sa: int = strides[axis]
	var sm: int = strides[ma]
	var so: int = strides[oa]
	var nb_off: int = sgn * sa
	var zones := not _zones.is_empty()
	for a in na:
		var edge := (a + sgn < 0) or (a + sgn >= na)
		for o in no:
			var base := a * sa + o * so
			var run_m := -1
			var run_s := 0
			for m in nm + 1:
				var cur := 0
				if m < nm:
					var idx := base + m * sm
					cur = cells[idx]
					if cur == KEEP:
						cur = 0
					elif cur != 0 and not edge and cells[idx + nb_off] != 0:
						cur = 0
				var split := false
				if cur != 0 and cur == run_m and zones:
					split = _tile_for(_centre(xs, ys, ds, axis, sgn, a, o, oa, ma, m, m + 1)) > 0.0
				if cur != run_m or split:
					if run_m > 0:
						runs.append([axis, sgn, a, o, oa, ma, run_s, m, run_m])
					run_m = cur
					run_s = m


func _bounds(arr, i0: int, i1: int) -> Vector2:
	return Vector2(arr[i0], arr[i1])


func _centre(xs, ys, ds, axis: int, sgn: int, a: int, o: int, oa: int, ma: int, m0: int, m1: int) -> Vector3:
	var lo := [0.0, 0.0, 0.0]
	var hi := [0.0, 0.0, 0.0]
	var arrs := [xs, ys, ds]
	var plane: float = arrs[axis][a + 1] if sgn > 0 else arrs[axis][a]
	lo[axis] = plane
	hi[axis] = plane
	lo[oa] = arrs[oa][o]
	hi[oa] = arrs[oa][o + 1]
	lo[ma] = arrs[ma][m0]
	hi[ma] = arrs[ma][m1]
	return Vector3((lo[0] + hi[0]) * 0.5, (lo[1] + hi[1]) * 0.5, (lo[2] + hi[2]) * 0.5)


func _face(b, shade: Callable, xs, ys, ds, axis: int, sgn: int, a: int, o: int, oa: int, ma: int, m0: int, m1: int, mat: int) -> void:
	var n: Vector3
	match axis:
		0: n = Vector3(sgn, 0, 0)
		1: n = Vector3(0, sgn, 0)
		_: n = Vector3(0, 0, -sgn)    # +d is world -z
	var arrs := [xs, ys, ds]
	var plane: float = arrs[axis][a + 1] if sgn > 0 else arrs[axis][a]
	var o0: float = arrs[oa][o]
	var o1: float = arrs[oa][o + 1]
	var u0: float = arrs[ma][m0]
	var u1: float = arrs[ma][m1]
	var c := _centre(xs, ys, ds, axis, sgn, a, o, oa, ma, m0, m1)
	var tile := _tile_for(c) if not _zones.is_empty() else 0.0
	var nu := 1
	var no := 1
	if tile > 0.0:
		nu = maxi(1, int(ceil((u1 - u0) / tile)))
		no = maxi(1, int(ceil((o1 - o0) / tile)))
	var cache := {}
	var sh := Callable(self, "_memo").bind(cache, shade, mat)
	var f0: float = b.fog
	if fog_fn.is_valid():
		b.fog = float(fog_fn.call(Vector3(c.x, c.y, -c.z), n, mat))
	for iu in nu:
		var ua := lerpf(u0, u1, float(iu) / nu)
		var ub := lerpf(u0, u1, float(iu + 1) / nu)
		for io in no:
			var oa0 := lerpf(o0, o1, float(io) / no)
			var oa1 := lerpf(o0, o1, float(io + 1) / no)
			b.quad(_pt(axis, oa, ma, plane, oa0, ua), _pt(axis, oa, ma, plane, oa0, ub),
					_pt(axis, oa, ma, plane, oa1, ub), _pt(axis, oa, ma, plane, oa1, ua), sh, n)
	b.fog = f0


## The shade of a point, computed once per face (corners shared by tiles, and each quad's two
## triangles, ask for the same points).
static func _memo(p: Vector3, n: Vector3, cache: Dictionary, shade: Callable, mat: int) -> Color:
	var c = cache.get(p)
	if c == null:
		c = shade.call(p, n, mat)
		cache[p] = c
	return c


## A world point from (axis value, other value, merge value): (x, y, d) -> world (x, y, -d).
static func _pt(axis: int, oa: int, ma: int, av: float, ov: float, mv: float) -> Vector3:
	var v := [0.0, 0.0, 0.0]
	v[axis] = av
	v[oa] = ov
	v[ma] = mv
	return Vector3(v[0], v[1], -v[2])
