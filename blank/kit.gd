extends RefCounted
## Local kit: closed solids, sampled stone gradients and painted window spill.
## Facade coordinates: u horizontal, y height, s outward distance. No engine lights.
const Plan = preload("res://blank/plan.gd")
const Paint = preload("res://tower/paint.gd")
var b

func _init(builder) -> void:
	b = builder
	b.fog = 1.0

static func point(n: Vector3, u: float, y: float, s: float) -> Vector3:
	return Vector3.UP.cross(n) * u + Vector3.UP * y + n * s

func stone(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)

func pier(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)

func edge(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.24)

## Boxes close their own six faces, even where they meet another region.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shade = null) -> void:
	var sh = Callable(self, "stone") if shade == null else shade
	var ys: Array[float] = [y0]
	for stop in Plan.stone_lift():
		if float(stop[0]) > y0 and float(stop[0]) < y1:
			ys.append(float(stop[0]))
	ys.append(y1)
	for i in ys.size() - 1:
		var lo := ys[i]
		var hi := ys[i + 1]
		b.quad(Vector3(x0, lo, -d0), Vector3(x1, lo, -d0), Vector3(x1, hi, -d0), Vector3(x0, hi, -d0), sh, Vector3.BACK)
		b.quad(Vector3(x0, lo, -d1), Vector3(x1, lo, -d1), Vector3(x1, hi, -d1), Vector3(x0, hi, -d1), sh, Vector3.FORWARD)
		b.quad(Vector3(x0, lo, -d0), Vector3(x0, lo, -d1), Vector3(x0, hi, -d1), Vector3(x0, hi, -d0), sh, Vector3.LEFT)
		b.quad(Vector3(x1, lo, -d0), Vector3(x1, lo, -d1), Vector3(x1, hi, -d1), Vector3(x1, hi, -d0), sh, Vector3.RIGHT)
	b.quad(Vector3(x0, y0, -d0), Vector3(x1, y0, -d0), Vector3(x1, y0, -d1), Vector3(x0, y0, -d1), Plan.DEEP, Vector3.DOWN)
	b.quad(Vector3(x0, y1, -d0), Vector3(x1, y1, -d0), Vector3(x1, y1, -d1), Vector3(x0, y1, -d1), Plan.DEEP, Vector3.UP)

## Closed profile extruded normal to any of the four building faces.
func profile(n: Vector3, uv: PackedVector2Array, s0: float, s1: float, shade) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for q in uv:
		front.append(point(n, q.x, q.y, s1))
		back.append(point(n, q.x, q.y, s0))
	b.loft(front, back, shade)

func slab(n: Vector3, u0: float, u1: float, y0: float, y1: float, s0: float, s1: float, shade) -> void:
	profile(n, PackedVector2Array([Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1)]), s0, s1, shade)

func arch_panel(n: Vector3, y: float, w: float, h: float, s: float, shade) -> void:
	var r := w * 0.5
	var uv := PackedVector2Array([Vector2(-r, y), Vector2(r, y)])
	for i in 33:
		var a := PI * float(i) / 32.0
		uv.append(Vector2(cos(a) * r, y + h - r + sin(a) * r))
	profile(n, uv, s - 0.1, s, shade)

func tier(hw: float, hd: float, y0: float, y1: float) -> void:
	box(-hw, hw, y0, y1, -hd, hd)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			box(sx * hw - 0.34, sx * hw + 0.34, y0, y1, sd * hd - 0.34, sd * hd + 0.34, Callable(self, "edge"))

## Tall dark glass; only the supplied group is illuminated.
func window_run(n: Vector3, u: float, y0: float, y1: float, s: float, width: float, lit_y := 0.0, lit_h := 0.0) -> void:
	slab(n, u - width * 0.5 - 0.7, u + width * 0.5 + 0.7, y0 - 1.0, y1 + 1.0, s - 0.02, s + 0.12, Plan.DEEP)
	slab(n, u - width * 0.5, u + width * 0.5, y0, y1, s + 0.13, s + 0.18, Plan.GLASS)
	if lit_h > 0.0:
		pane(n, u, lit_y, lit_h, width, s + 0.24, 3)

func pane(n: Vector3, u: float, y: float, h: float, w: float, s: float, rows := 2) -> void:
	var bl := point(n, u - w * 0.5, y, s)
	var br := point(n, u + w * 0.5, y, s)
	b.view_origin = bl + n * 1000.0
	b.window(bl, br, br + Vector3.UP * h, bl + Vector3.UP * h,
		{"color": Plan.LIT, "cols": 1, "rows": rows, "bar": 0.012, "intensity": 1.0,
		"bottom_boost": 0.3, "top_dim": 0.24, "mullion": 0.22, "fog": 1.0})
	spill(n, u, y, h, w, s - 0.08)

func spill(n: Vector3, u: float, y: float, h: float, w: float, s: float, strength := 0.65) -> void:
	var reach := maxf(4.0, w * 1.8)
	var src := Paint.segment(point(n, u, y, s + 0.8), point(n, u, y + h, s + 0.8), reach, strength, Plan.LIT, 0.8)
	Paint.spill(b, point(n, u - w * 0.5 - reach, y - reach, s), Vector3.UP.cross(n) * (w + 2.0 * reach),
		Vector3.UP * (h + 2.0 * reach), 16, 24, n, [src])

## Nested arch ring: closed curved sectors and jambs.
func arch(n: Vector3, base_y: float, width: float, height: float, thick: float, s: float, depth: float, shade) -> void:
	var r := width * 0.5
	var spring := base_y + height - r
	slab(n, -r, -r + thick, base_y, spring, s, s + depth, shade)
	slab(n, r - thick, r, base_y, spring, s, s + depth, shade)
	for i in 32:
		var a := PI * float(i) / 32.0
		var z := PI * float(i + 1) / 32.0
		var uv := PackedVector2Array([Vector2(cos(a) * r, spring + sin(a) * r),
			Vector2(cos(z) * r, spring + sin(z) * r),
			Vector2(cos(z) * (r - thick), spring + sin(z) * (r - thick)),
			Vector2(cos(a) * (r - thick), spring + sin(a) * (r - thick))])
		profile(n, uv, s, s + depth, shade)
