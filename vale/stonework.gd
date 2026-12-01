extends RefCounted
## Closed cut stone; the same facade coordinates work on all four elevations.
const P = preload("res://vale/plan.gd")
const Palette = preload("res://tower/plan.gd")
const Paint = preload("res://tower/paint.gd")
const Cool := Color("#59717b")
const Glass := Color("#14222a")
const Metal := Color("#42535a")
var b
var low: float
var high: float

func _init(builder) -> void:
	b = builder
	b.fog = 1.0
	low = P.ground()
	high = P.summit()

func shade(p: Vector3, n: Vector3, color: Color) -> Color:
	if absf(n.y) > 0.72:
		return Palette.DEEP
	var t := clampf(inverse_lerp(low, high, p.y), 0.0, 1.0)
	var sky := n.dot(Vector3(0.65, 0.1, 0.68))
	return color.darkened(0.28 * (1.0 - t)).lerp(Cool, 0.16 * t + 0.09 * maxf(sky, 0.0))

func wall(p: Vector3, n: Vector3) -> Color:
	return shade(p, n, Palette.WALL_X if absf(n.x) > 0.5 else Palette.WALL)

func pier(p: Vector3, n: Vector3) -> Color:
	return shade(p, n, Palette.PIER)

func trim(p: Vector3, n: Vector3) -> Color:
	return shade(p, n, Metal)

## Clipped corners catch a thin band of sky along each side of the silhouette.
func tier(w: float, d: float, cut: float, y0: float, y1: float, material: Callable) -> void:
	var outline := PackedVector2Array([Vector2(-w + cut,-d), Vector2(w - cut,-d),
		Vector2(w,-d + cut), Vector2(w,d - cut), Vector2(w - cut,d), Vector2(-w + cut,d),
		Vector2(-w,d - cut), Vector2(-w,-d + cut)])
	b.prism_y(outline, y0, y1, material)

static func point(n: Vector3, u: float, y: float, s: float) -> Vector3:
	return Vector3.UP.cross(n) * u + Vector3.UP * y + n * s

func profile(n: Vector3, origin: Vector2, uv: PackedVector2Array, back: float, front: float, material) -> void:
	var f := PackedVector3Array()
	var r := PackedVector3Array()
	for q in uv:
		f.append(point(n, origin.x + q.x, origin.y + q.y, front))
		r.append(point(n, origin.x + q.x, origin.y + q.y, back))
	b.loft(f, r, material)

func panel(n: Vector3, u: float, y: float, width: float, height: float, s: float, depth: float, material) -> void:
	var w := width * 0.5
	profile(n, Vector2(u,y), [Vector2(-w,0),Vector2(w,0),Vector2(w,height),Vector2(-w,height)], s, s + depth, material)

## A lintel with clipped shoulders, and a bevel on the otherwise broad pier.
func blade(n: Vector3, u: float, y: float, w: float, h: float, s: float, depth: float) -> void:
	var bevel := minf(0.24 * w, 1.5)
	profile(n, Vector2(u,y), [Vector2(-w/2,0),Vector2(w/2,0),Vector2(w/2,h-bevel*2),
		Vector2(w/2-bevel,h),Vector2(-w/2+bevel,h),Vector2(-w/2,h-bevel*2)],s-0.1,s+depth,pier)
	panel(n,u-w/2+bevel/2,y+0.12,bevel*0.52,h-bevel*2.2,s+depth,0.1,trim)

func arch(n: Vector3, u: float, y: float, w: float, h: float, s: float, depth: float, material) -> void:
	var uv := PackedVector2Array([Vector2(-w/2,0), Vector2(w/2,0)])
	for j in 25:
		var a := PI * j / 24.0
		uv.append(Vector2(cos(a)*w/2,h-w/2+sin(a)*w/2))
	profile(n, Vector2(u,y), uv, s, s+depth, material)

## Dark jamb, metal reveal and sill enclose an arched pane. Only a few bays glow.
func bay(n: Vector3, u: float, y: float, w: float, h: float, s: float, lit: bool, warmth := 1.0) -> void:
	var reveal_y := maxf(low,y-0.8)
	arch(n,u,reveal_y,w+2.6,y+h+2.0-reveal_y,s-0.05,0.72,pier)
	var jamb_y := maxf(low,y-0.34)
	arch(n,u,jamb_y,w+1.15,y+h+0.76-jamb_y,s+0.65,0.19,Palette.DEEP)
	var color := func(p: Vector3, _normal: Vector3) -> Color:
		var t := clampf((p.y-y)/h, 0, 1)
		return Palette.LIT_HOT.lerp(Palette.LIT.darkened(0.26), t).darkened(1.0-warmth)
	if lit:
		arch(n,u,y,w,h,s+0.82,0.18,color)
		var src := Paint.segment(point(n,u,y+1,s+2.1),point(n,u,y+h-w/2,s+2.1),maxf(5,w*1.6),0.9*warmth,Palette.LIT,0.85)
		var reach := maxf(5,w*1.6)
		Paint.spill(b,point(n,u-w/2-reach,y-reach,s+0.05),Vector3.UP.cross(n)*(w+2*reach),
			Vector3.UP*(h+2*reach),20,26,n,[src])
	else:
		arch(n,u,y,w,h,s+0.82,0.18,Glass)
	var bar := clampf(w*0.025,0.10,0.30)
	var spring := h - w/2
	panel(n,u,y,bar,spring,s+1.0,0.11,Metal)
	for elevation in [spring, minf(spring*0.48,5.2)]:
		panel(n,u,y+elevation,w,bar,s+1.0,0.12,Metal)
	# The fanlight spokes stop exactly at the curve of the glass.
	for deg in [44,90,136]:
		var a := deg_to_rad(deg)
		b.beam(point(n,u,y+spring,s+1.1),point(n,u+cos(a)*w/2,y+spring+sin(a)*w/2,s+1.1),bar,bar,Metal)
	var sill_y := maxf(low,y-0.65)
	panel(n,u,sill_y,w+2.2,y-0.05-sill_y,s+0.05,1.3,trim)

func v_inlay(n: Vector3, u: float, y: float, w: float, h: float, thick: float, s: float, material) -> void:
	profile(n,Vector2(u,y),[Vector2(-w/2,h),Vector2(-w/2,h+thick),Vector2(0,thick),
		Vector2(w/2,h+thick),Vector2(w/2,h),Vector2(0,0)],s-0.12,s+0.12,material)
