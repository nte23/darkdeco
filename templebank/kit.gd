extends RefCounted
## Local closed geometry and painted details. Shared framework stays untouched.
const Plan = preload("res://templebank/plan.gd")
const Paint = preload("res://tower/paint.gd")

static func stone(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)

static func pier(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)

static func edge(p: Vector3, n: Vector3) -> Color:
	return Plan.DEEP if absf(n.y) > 0.5 else Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.22)

static func extrude(b, pts: PackedVector2Array, y0: float, y1: float, shade = null, step := 20.0) -> void:
	var sh = stone if shade == null else shade
	var count := maxi(1, ceili((y1 - y0) / step))
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for p in pts:
		top.append(Vector3(p.x, y1, p.y))
		bot.append(Vector3(p.x, y0, p.y))
	b.poly(top, Plan.DEEP, Vector3.UP)
	b.poly(bot, Plan.DEEP, Vector3.DOWN)
	for k in pts.size():
		var a := pts[k]
		var c := pts[(k + 1) % pts.size()]
		var n := Vector3(c.y - a.y, 0, a.x - c.x).normalized()
		for j in count:
			var ya := lerpf(y0, y1, float(j) / count)
			var yb := lerpf(y0, y1, float(j + 1) / count)
			b.quad(Vector3(a.x, ya, a.y), Vector3(c.x, ya, c.y), Vector3(c.x, yb, c.y), Vector3(a.x, yb, a.y), sh, n)

static func box(b, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, shade = null, step := 16.0) -> void:
	extrude(b, PackedVector2Array([Vector2(x1,z1), Vector2(x0,z1), Vector2(x0,z0), Vector2(x1,z0)]), y0, y1, shade, step)

static func column(b, x: float, z: float, y0: float, y1: float, r: float, shade = null) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * float(k) / 16.0
		pts.append(Vector2(x + cos(a)*r, z + sin(a)*r))
	extrude(b, pts, y0, y1, shade, 4.0)

static func face(b, origin: Vector3, u: Vector3, v: Vector3, normal: Vector3, shade) -> void:
	b.quad(origin, origin + u, origin + u + v, origin + v, shade, normal)

## One pane with clean transoms, plus a tapered warm spill onto its surrounding stone.
static func window(b, origin: Vector3, normal: Vector3, width: float, height: float, lit := true, rows := 3, spread := 3.0) -> void:
	var u := Vector3(normal.z, 0, -normal.x)
	var o := origin - u * width * 0.5
	b.view_origin = origin + normal * 1000.0
	if not lit:
		face(b, o, u*width, Vector3.UP*height, normal, Plan.GLASS)
		return
	b.window(o, o + u*width, o + u*width + Vector3.UP*height, o + Vector3.UP*height,
		{"color": Plan.LIT, "cols": 1, "rows": rows, "bar": 0.018, "intensity": 1.0,
		"bottom_boost": 0.2, "top_dim": 0.24, "mullion": 0.18, "fog": 1.0})
	var warm := Color(0.82, 0.48, 0.21, 0.24)
	var clear := Color(0.82, 0.48, 0.21, 0.0)
	for sign_side in [-1.0, 1.0]:
		var a: Vector3 = origin + u*width*0.5*sign_side + normal*0.025
		var c: Vector3 = a + u*spread*sign_side
		b.overlay_poly(PackedVector3Array([a,a+Vector3.UP*height,c+Vector3.UP*height,c]), [warm,warm,clear,clear], 1.0, 1.0)
	var low := o + normal*0.03
	b.overlay_poly(PackedVector3Array([low,low+u*width,low+u*(width+spread*0.5)-Vector3.UP*spread,low-u*spread*0.5-Vector3.UP*spread]), [warm,warm,clear,clear], 1.0, 1.0)

## Grid for local painted light; no ambient illumination is applied to an entire deck.
static func spill(b, origin: Vector3, u: Vector3, v: Vector3, n: Vector3, sources: Array) -> void:
	Paint.spill(b, origin, u, v, maxi(2, ceili(u.length()/1.5)), maxi(2, ceili(v.length()/1.5)), n, sources, 0.055)

## One boundary definition drives both visible rails and their blocking colliders.
static func rail(b, path: PackedVector3Array) -> void:
	for i in path.size()-1:
		var a := path[i]
		var c := path[i+1]
		beam(b,a+Vector3.UP*1.25,c+Vector3.UP*1.25,0.10,0.08,Plan.PIER)
		beam(b,a+Vector3.UP*0.60,c+Vector3.UP*0.60,0.07,0.055,Plan.PIER)
		var steps := maxi(1,ceili(a.distance_to(c)/3.0))
		for k in steps:
			var p := a.lerp(c,float(k)/steps)
			beam(b,p,p+Vector3.UP*1.25,0.11,0.11,Plan.PIER)
	if not path[0].is_equal_approx(path[path.size()-1]):
		beam(b,path[path.size()-1],path[path.size()-1]+Vector3.UP*1.25,0.11,0.11,Plan.PIER)
	for i in path.size()-1:
		var a := path[i]
		var c := path[i+1]
		var delta := c-a
		if delta.length() < 0.01:
			continue
		# Vertical blocking prism follows the same endpoints as the handrail. A
		# sheared BoxShape basis would not represent sloping stair boundaries.
		var side := delta.cross(Vector3.UP).normalized() * 0.08
		var vertices := PackedVector3Array()
		for p in [a, c]:
			for offset in [-side, side]:
				vertices.append(p + offset)
				vertices.append(p + offset + Vector3.UP * 1.3)
		convex(b, vertices)

## Explicit six-sided bars avoid triangulating tiny end caps at city-scale heights.
static func beam(b, a: Vector3, c: Vector3, w: float, h: float, shade) -> void:
	var n := (c-a).normalized()
	var u := n.cross(Vector3.UP)
	if u.length_squared()<0.001:
		u = n.cross(Vector3.BACK)
	u = u.normalized()
	var v := u.cross(n).normalized()
	var q := [a-u*w*0.5-v*h*0.5,a+u*w*0.5-v*h*0.5,a+u*w*0.5+v*h*0.5,a-u*w*0.5+v*h*0.5]
	var r := [c-u*w*0.5-v*h*0.5,c+u*w*0.5-v*h*0.5,c+u*w*0.5+v*h*0.5,c-u*w*0.5+v*h*0.5]
	b.quad(q[0],q[1],q[2],q[3],shade,-n)
	b.quad(r[0],r[1],r[2],r[3],shade,n)
	var normals := [-v,u,v,-u]
	for k in 4:
		var j := (k+1)%4
		b.quad(q[k],q[j],r[j],r[k],shade,normals[k])

## A closed collision hull in world coordinates, including slopes and triangular roofs.
static func convex(b, vertices: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = vertices
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	b.root.add_child(body)
