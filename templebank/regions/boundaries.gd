extends RefCounted
## Solid stone parapets follow the real lower-tier roofs. Continuous mitered coping
## joins every corner; matching convex collision spans follow the same outlines.
## Nothing crosses the arcade or its side exits into the supported terrace rings.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
func build(b) -> void:
	b.fog=1.0
	var terraces := Plan.terraces()
	for i in terraces.size():
		var terrace: Dictionary=terraces[i]
		var y: float=terrace.y
		var path := PackedVector3Array()
		if i==0:
			for point in Plan.base_outline(0.35):
				path.append(Vector3(point.x,y,point.y))
			path.append(path[0])
		else:
			var hx: float=terrace.hx-0.35
			var hz: float=terrace.hz-0.35
			path=PackedVector3Array([Vector3(-hx,y,hz),Vector3(hx,y,hz),Vector3(hx,y,-hz),Vector3(-hx,y,-hz),Vector3(-hx,y,hz)])
		_parapet(b,path,0.65,0.8)


func _parapet(b,path: PackedVector3Array,wall_w: float,cap_w: float) -> void:
	var y := path[0].y
	var wall := _ring(path,wall_w*0.5)
	var cap := _ring(path,cap_w*0.5)
	_band(b,wall,y,y+1.13,Kit.pier)
	_band(b,cap,y+1.13,y+1.35,Kit.edge)
	# Broad shallow stone pilasters give a quiet rhythm, without metal bars or spikes.
	var outer: PackedVector2Array=wall[0]
	for i in outer.size():
		var j := (i+1)%outer.size()
		var edge := outer[j]-outer[i]
		var length := edge.length()
		if length<5.0:
			continue
		var tangent := Vector3(edge.x,0,edge.y).normalized()
		var n := Vector3(edge.y,0,-edge.x).normalized()
		var count := maxi(1,roundi(length/8.0))
		for k in count:
			var p := outer[i].lerp(outer[j],(float(k)+0.5)/float(count))
			var centre := Vector3(p.x,y+0.62,p.y)+n*0.03
			_pilaster(b,centre,tangent,n)


func _pilaster(b,centre: Vector3,tangent: Vector3,n: Vector3) -> void:
	Kit.beam(b,centre-tangent*0.45,centre+tangent*0.45,0.08,0.72,Kit.edge)
	var hull := PackedVector3Array()
	for along in [-0.45,0.45]:
		for out in [-0.04,0.04]:
			for up in [-0.36,0.36]:
				hull.append(centre+tangent*along+n*out+Vector3.UP*up)
	Kit.convex(b,hull)


## Both boundary paths are closed convex polygons. Shared miter vertices keep the
## rounded lower parapet and rectangular upper one continuous, without doubled ends.
func _ring(path: PackedVector3Array,half_w: float) -> Array:
	var pts := PackedVector2Array()
	for i in path.size()-1:
		pts.append(Vector2(path[i].x,path[i].z))
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i+1)%pts.size()])
	if area<0:
		pts.reverse()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in pts.size():
		var before := (pts[i]-pts[posmod(i-1,pts.size())]).normalized()
		var after := (pts[(i+1)%pts.size()]-pts[i]).normalized()
		var n0 := Vector2(before.y,-before.x)
		var n1 := Vector2(after.y,-after.x)
		var bisector := (n0+n1).normalized()
		var offset := bisector*(half_w/maxf(0.001,bisector.dot(n1)))
		outer.append(pts[i]+offset)
		inner.append(pts[i]-offset)
	return [outer,inner]


## A closed stone annulus. Top/underside stay dark; each collision span uses the
## same four plan vertices as its visible top, including the widened miter ends.
func _band(b,ring: Array,y0: float,y1: float,shade) -> void:
	var outer: PackedVector2Array=ring[0]
	var inner: PackedVector2Array=ring[1]
	for i in outer.size():
		var j := (i+1)%outer.size()
		var edge := outer[j]-outer[i]
		var n := Vector3(edge.y,0,-edge.x).normalized()
		var a := Vector3(outer[i].x,y0,outer[i].y)
		var c := Vector3(outer[j].x,y0,outer[j].y)
		var d := Vector3(inner[j].x,y0,inner[j].y)
		var e := Vector3(inner[i].x,y0,inner[i].y)
		var rise := Vector3.UP*(y1-y0)
		b.quad(a,c,c+rise,a+rise,shade,n)
		b.quad(d,e,e+rise,d+rise,shade,-n)
		b.quad(a+rise,c+rise,d+rise,e+rise,Plan.DEEP,Vector3.UP)
		b.quad(a,c,d,e,Plan.DEEP,Vector3.DOWN)
		Kit.convex(b,PackedVector3Array([a,c,d,e,a+rise,c+rise,d+rise,e+rise]))
